# The packages that every SDP validator runs (hub stream S-01).
#
# The specification keeps one package that meets every rule and at least one
# broken package for each rule in `sdp.rules.yaml`, with the verdict each must
# get. Its own validator, metasalmon and metasalmonpy all run them, so that a
# rule means the same thing in the three. `test-sdp-rule-dispatch.R` holds the
# checks of this package to the declared rules with packages written here; this
# file holds the verdicts to the ones the specification expects.
#
# `fixtures/sdp-conformance/` is a copy, and its manifest names the commit it
# was copied from. Do not edit it: change the set in smn-data-pkg.
#
# The broken packages that validation does not refuse yet, by case id. An entry
# says why and names the item that retires it, and the test fails when
# validation refuses its package, so the entry goes in the same change that
# closes the gap. A gap here that metasalmonpy does not have is a parity
# deviation and needs its row in both registers.
#
# Hub item B-514 asks for these two, and B-515 for the same two in metasalmonpy.
conformance_known_gaps <- list(
  datapackage_consistent_with_csv_metadata__unit_label = paste(
    "A field entry of datapackage.json is compared on the keys that",
    "write_salmon_datapackage() writes, and it does not write unit_label or",
    "column_role. Retires with B-514: a carried one must equal its dictionary cell."
  ),
  datapackage_consistent_with_csv_metadata__unknown_field_key = paste(
    "A key of a field entry that is no column of the dictionary is ignored.",
    "Retires with B-514, which refuses it, as SPECIFICATION.md asks."
  )
)

conformance_path <- function(name) {
  testthat::test_path("fixtures", "sdp-conformance", name)
}

read_conformance_set <- function() {
  jsonlite::read_json(conformance_path("sdp-conformance.json"), simplifyVector = FALSE)
}

# A folder with the files of the good package, changed as one case says.
write_conformance_package <- function(conformance, case = NULL, env = parent.frame()) {
  files <- conformance$good$files
  changed <- case$changed_files
  # A deleted file is a JSON null. Assigning a NULL with `[<-` keeps the entry.
  files[names(changed)] <- changed
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  for (path in names(files)) {
    if (is.null(files[[path]])) {
      next
    }
    target <- file.path(root, path)
    dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
    text <- paste0(paste(unlist(files[[path]]), collapse = "\n"), "\n")
    writeBin(charToRaw(enc2utf8(text)), target)
  }
  root
}

conformance_refusal <- function(root) {
  tryCatch(
    {
      suppressMessages(suppressWarnings(
        validate_salmon_datapackage(root, require_iris = TRUE)
      ))
      NULL
    },
    error = function(cnd) cnd
  )
}

# Where strict validation and the expected verdicts disagree, one text each.
conformance_problems <- function(conformance, gaps = conformance_known_gaps) {
  env <- environment()
  # `helper-shared-vocabularies.R` fills the vocabulary cache, so nothing here
  # reads the network, and a fetch must not be a slow pass. The error of the
  # mock does not make it a failure: validation takes that error for an outage
  # and reports the term as not checked, under the rule that asked, and that can
  # be the verdict a case expects. So each fetch is recorded here and reported
  # below as a problem of its own.
  fetched <- character()
  testthat::local_mocked_bindings(
    .ms_fetch_vocabulary_rdfxml = function(vocabulary, ...) {
      fetched <<- c(fetched, vocabulary)
      stop("the conformance test tried to fetch a vocabulary")
    },
    .env = env
  )
  good <- conformance_refusal(write_conformance_package(conformance, env = env))
  problems <- if (!is.null(good)) {
    paste("good: refused, and it must pass:", conditionMessage(good))
  }
  for (case in conformance$cases) {
    refusal <- conformance_refusal(write_conformance_package(conformance, case, env = env))
    problem <- if (case$id %in% names(gaps)) {
      if (!is.null(refusal)) "refused now, so remove its known gap"
    } else if (is.null(refusal)) {
      paste("passed, and it breaks", case$rule)
    } else if (!identical(refusal$sdp_rule_ids, case$rule)) {
      # The final review gives an empty vector when no finding names a rule,
      # which `%||%` does not replace, so the length is asked.
      named <- refusal$sdp_rule_ids
      paste0(
        "refused under ", paste(if (length(named) > 0L) named else "no rule", collapse = ", "),
        ", not ", case$rule, ": ", conditionMessage(refusal)
      )
    }
    if (!is.null(problem)) {
      problems <- c(problems, paste0(case$id, ": ", problem))
    }
  }
  ids <- vapply(conformance$cases, function(case) case$id, character(1))
  unknown <- setdiff(names(gaps), ids)
  if (length(unknown) > 0L) {
    problems <- c(problems, paste0(unknown, ": a known gap, and not a case"))
  }
  # One text for a vocabulary, however many packages asked for it.
  if (length(fetched) > 0L) {
    problems <- c(
      problems, paste0(unique(fetched), ": fetched, and the suite reads its extract")
    )
  }
  problems %||% character()
}

conformance_case <- function(conformance, id) {
  ids <- vapply(conformance$cases, function(case) case$id, character(1))
  which(ids == id)
}

test_that("the conformance set is the one its manifest names", {
  manifest <- jsonlite::read_json(conformance_path("manifest.json"))
  expect_identical(names(manifest$files), "conformance/sdp-conformance.json")
  expect_identical(
    digest::digest(
      file = conformance_path("sdp-conformance.json"), algo = "sha256", serialize = FALSE
    ),
    manifest$files[["conformance/sdp-conformance.json"]]
  )
  # The commit is checked by its shape only. That the copy is the file at that
  # commit needs the network, so whoever renews the copy compares the bytes.
  expect_match(manifest$commit, "^[0-9a-f]{40}$")
  expect_match(manifest$source, "^https://github\\.com/")
  expect_identical(read_conformance_set()$source, manifest$source)
})

test_that("the conformance set covers the rules this package vendors", {
  conformance <- read_conformance_set()
  schema <- .ms_vendored_sdp_schema()
  declared <- .ms_sdp_rule_ids(schema)
  expect_true("methods_are_sosa_procedures" %in% declared)
  expect_identical(conformance$spec_version, schema$version)
  expect_identical(unlist(conformance$rules), declared)
  expect_setequal(
    vapply(conformance$cases, function(case) case$rule, character(1)), declared
  )
  # The comparison below reads every case as one that must be refused.
  expect_identical(conformance$good$verdict, "accept")
  expect_identical(
    unique(vapply(conformance$cases, function(case) case$verdict, character(1))), "refuse"
  )
})

test_that("strict validation gives the verdicts the specification expects", {
  expect_identical(conformance_problems(read_conformance_set()), character())
})

# The rest shows that the comparison can fail.

test_that("a broken package that passes is reported", {
  conformance <- read_conformance_set()
  expect_gt(length(conformance$cases), 0L)
  for (i in seq_along(conformance$cases)) {
    conformance$cases[[i]]$changed_files <- list()
  }
  expect_identical(
    conformance_problems(conformance, gaps = list()),
    vapply(
      conformance$cases,
      function(case) paste0(case$id, ": passed, and it breaks ", case$rule),
      character(1)
    )
  )
})

test_that("a refused good package, another rule and a refusal without a rule are reported", {
  conformance <- read_conformance_set()
  broken_good <- conformance
  broken_good$good$files[["metadata/codes.csv"]] <- NULL
  # Only the good package and the one changed case are needed here, so no known
  # gap is a case.
  broken_good$cases <- list()
  expect_match(conformance_problems(broken_good, gaps = list()), "^good: refused")

  order <- conformance_case(conformance, "observation_component_order")
  paths <- conformance_case(conformance, "table_file_paths_exist")
  another <- conformance
  another$cases[[order]]$changed_files <- conformance$cases[[paths]]$changed_files
  another$cases <- another$cases[order]
  expect_match(
    conformance_problems(another, gaps = list()),
    "^observation_component_order: refused under table_file_paths_exist"
  )

  no_rule <- conformance
  no_rule$cases[[order]]$changed_files <- list(
    "metadata/tables.csv" = lapply(
      conformance$good$files[["metadata/tables.csv"]],
      function(line) sub(",survey_id,", ",no_such_column,", line, fixed = TRUE)
    )
  )
  no_rule$cases <- no_rule$cases[order]
  expect_match(
    conformance_problems(no_rule, gaps = list()),
    "^observation_component_order: refused under no rule"
  )
})

test_that("a known gap that has closed, or that is not a case, is reported", {
  conformance <- read_conformance_set()
  expect_identical(
    conformance_problems(conformance, gaps = c(conformance_known_gaps, list(
      table_file_paths_exist = "a reason, and the item that retires it",
      no_such_case = "a reason, and the item that retires it"
    ))),
    c(
      "table_file_paths_exist: refused now, so remove its known gap",
      "no_such_case: a known gap, and not a case"
    )
  )
})

test_that("a refusal under one rule more, and a final review refusal under none, are reported", {
  conformance <- read_conformance_set()
  methods <- conformance_case(conformance, "methods_are_sosa_procedures")
  title <- conformance_case(conformance, "datapackage_consistent_with_csv_metadata")
  # The first package has the files of the method case and of the title case, so
  # its refusal names both rules, and the expected rule with one more is not the
  # expected verdict.
  both <- conformance
  both$cases[[methods]]$changed_files <- c(
    conformance$cases[[methods]]$changed_files, conformance$cases[[title]]$changed_files
  )
  both$cases <- both$cases[methods]
  expect_match(
    conformance_problems(both, gaps = list()),
    paste0(
      "^methods_are_sosa_procedures: refused under ",
      "datapackage_consistent_with_csv_metadata, methods_are_sosa_procedures, not "
    )
  )

  # The second has a blank observation_unit_iri, which only the final review
  # refuses, and under no rule: its refusal carries an empty vector of rule ids.
  # The structural refusal of the unknown primary-key column, in the test before
  # this one, carries none at all (NULL).
  blank_unit <- conformance
  blank_unit$cases[[methods]]$changed_files <- list(
    "metadata/tables.csv" = lapply(
      conformance$good$files[["metadata/tables.csv"]],
      function(line) {
        sub(",https://w3id.org/smn/Stock,survey_id,", ",,survey_id,", line, fixed = TRUE)
      }
    )
  )
  blank_unit$cases <- blank_unit$cases[methods]
  expect_match(
    conformance_problems(blank_unit, gaps = list()),
    "^methods_are_sosa_procedures: refused under no rule, not "
  )
})

test_that("a fetch of a vocabulary is reported", {
  # The smn cache without its extract, for this test only. Every test file that
  # runs in this process reads the same cache, so the way back is registered
  # before the extract is taken out, and it runs when the test ends, whether the
  # test passed, failed or stopped. A cache that was empty stays empty.
  cache <- .ms_vocabulary_graph_caches[["smn"]]
  kept <- as.list(cache, all.names = TRUE)
  withr::defer(list2env(kept, envir = cache))
  rm(list = ls(cache, all.names = TRUE), envir = cache)
  # This case alone, because its refusal hides the fetch: validation cannot read
  # smn, reports the modifier as not checked under the rule that asked, and that
  # rule is the one the case expects. Only the record of the fetch shows it.
  conformance <- read_conformance_set()
  modifier <- conformance_case(conformance, "statistical_modifier_is_variable_identity")
  # The case twice: two packages ask for smn, and one text is given.
  conformance$cases <- conformance$cases[c(modifier, modifier)]
  expect_identical(
    conformance_problems(conformance, gaps = list()),
    "smn: fetched, and the suite reads its extract"
  )
})
