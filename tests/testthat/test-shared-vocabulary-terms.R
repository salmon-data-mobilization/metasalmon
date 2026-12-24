# The smn and gcdfo terms that validation knows without a network (hub item
# B-461).
#
# https://w3id.org/smn/<anything> and https://w3id.org/gcdfo/salmon#<anything>
# answer HTTP 200, so `verify_sdp_semantic_iris()` cannot tell a term from an
# invented one, and until this item strict validation accepted both. The package
# now ships a list (`inst/extdata/shared-vocabulary-terms.csv`, with its
# manifest) and `validate_salmon_datapackage()` asks it.
#
# WHAT THESE TESTS HOLD
#   1. The list is the one the manifest describes, and a changed copy is
#      refused.
#   2. Which spellings are judged: an exact term passes, any other spelling of
#      an smn or gcdfo term position is refused, and an IRI that is not a term
#      position (an ontology document, a version, a path below the namespace)
#      is not judged at all.
#   3. Validation refuses an invented term and passes the Fraser coho example,
#      with every HTTP(S) request sent to a socket that answers nothing.
#   4. Every file that `verify_sdp_semantic_iris()` reads an IRI from is asked
#      about, and the message names the file, the row and the field.
#
# The first test compares the terms file with the manifest. `scripts/tests/
# test_build_shared_vocabulary_terms.py` compares the manifest with the pins of
# the script that builds both. Neither rebuilds the list: the script's `--check`
# does that, and it needs the sources.
#
# Retires when: the package stops shipping the list. The comment at the head of
# R/shared-vocabulary-terms.R says when that is.

smn_term <- function(name) paste0("https://w3id.org/smn/", name)
gcdfo_term <- function(name) paste0("https://w3id.org/gcdfo/salmon#", name)

shipped_term_manifest <- function() {
  path <- system.file("extdata", "shared-vocabulary-terms.json", package = "metasalmon")
  list(path = path, manifest = jsonlite::read_json(path))
}

# The text that names a list in a message: "smn 0.0.5". Read from the manifest,
# so that a test does not hold a second copy of a version.
shipped_term_version <- function(vocabulary) {
  paste(vocabulary, shipped_term_manifest()$manifest$vocabularies[[vocabulary]]$version)
}

term_problem <- function(iri) {
  as.list(.ms_shared_term_problems(iri))
}

test_that("the shipped list is the one its manifest describes", {
  shipped <- shipped_term_manifest()
  manifest <- shipped$manifest
  terms_path <- file.path(dirname(shipped$path), manifest$terms_file)
  bytes <- readBin(terms_path, "raw", file.size(terms_path))

  expect_identical(
    digest::digest(bytes, algo = "sha256", serialize = FALSE),
    manifest$terms_sha256
  )
  # LF only: a checkout that rewrote the line endings would change the hash.
  expect_false(any(bytes == as.raw(13L)))

  terms <- readr::read_csv(
    bytes, col_types = "cccc", na = character(), progress = FALSE
  )
  expect_named(terms, c("iri", "label", "kind", "retired"))
  expect_false(anyDuplicated(terms$iri) > 0L)
  # C collation, as AGENTS.md asks of anything that is hashed.
  expect_identical(terms$iri, sort(terms$iri, method = "radix"))
  expect_true(all(nzchar(trimws(terms$label))))
  expect_setequal(terms$retired, c("TRUE", "FALSE"))
  expect_in(terms$kind, c(
    "class", "object_property", "datatype_property", "annotation_property",
    "concept_scheme", "concept"
  ))

  expect_named(manifest$vocabularies, c("smn", "gcdfo"))
  claimed <- 0L
  for (vocabulary in names(manifest$vocabularies)) {
    described <- manifest$vocabularies[[vocabulary]]
    own <- terms[startsWith(terms$iri, described$namespace), , drop = FALSE]
    name <- substring(own$iri, nchar(described$namespace) + 1L)
    expect_identical(nrow(own), described$terms, info = vocabulary)
    expect_identical(sum(own$retired == "TRUE"), described$retired, info = vocabulary)
    claimed <- claimed + nrow(own)

    # One name after the namespace, and never one that the reader takes for
    # something else: a path, a version or an ontology document.
    expect_true(all(grepl("^[A-Za-z][A-Za-z0-9_.-]*$", name)), info = vocabulary)
    expect_false(any(basename(unlist(described$ontology_iris)) %in% name), info = vocabulary)
    # Another letter case of a name is reported as a respelling of the term, so
    # two terms must never differ by case alone.
    expect_false(anyDuplicated(tolower(name)) > 0L, info = vocabulary)

    expect_true(nzchar(described$version), info = vocabulary)
    sources <- described$sources
    expect_identical(sources[[1]]$role, "current", info = vocabulary)
    for (source in sources) {
      expect_in(source$role, c("current", "module", "ontology", "earlier"))
      expect_match(source$commit, "^[0-9a-f]{40}$")
      expect_match(source$sha256, "^[0-9a-f]{64}$")
      expect_true(nzchar(source$path))
    }
  }
  # Every row belongs to one of the two vocabularies.
  expect_identical(claimed, nrow(terms))

  # gcdfo's address serves its main branch and not a release, so the version
  # must say which commit of main the list was built from.
  gcdfo <- manifest$vocabularies$gcdfo
  expect_match(gcdfo$version, "^[0-9]+\\.[0-9]+\\.[0-9]+\\+main\\.[0-9a-f]{7}$")
  expect_identical(
    sub("^.*\\+main\\.", "", gcdfo$version),
    substr(gcdfo$sources[[1]]$commit, 1L, 7L)
  )
})

test_that("the reader gives each vocabulary its version and its terms", {
  list_read <- .ms_shared_term_list()
  manifest <- shipped_term_manifest()$manifest
  expect_named(list_read, c("smn", "gcdfo"))
  for (vocabulary in names(list_read)) {
    described <- manifest$vocabularies[[vocabulary]]
    expect_identical(list_read[[vocabulary]]$version, described$version)
    expect_identical(nrow(list_read[[vocabulary]]$terms), described$terms)
    expect_type(list_read[[vocabulary]]$terms$retired, "logical")
    expect_identical(sum(list_read[[vocabulary]]$terms$retired), described$retired)
  }
  # POSITIVE CONTROLS for the tables below: terms that are known to be real.
  expect_in(smn_term("Stock"), list_read$smn$terms$iri)
  expect_in(gcdfo_term("SpawnerAbundance"), list_read$gcdfo$terms$iri)
  expect_false(smn_term("SpawnerAbundance") %in% list_read$smn$terms$iri)
})

test_that("a terms file that is not the shipped one is refused", {
  shipped <- shipped_term_manifest()
  copy <- withr::local_tempdir()
  terms_file <- shipped$manifest$terms_file
  file.copy(shipped$path, copy)
  file.copy(file.path(dirname(shipped$path), terms_file), copy)
  manifest_copy <- file.path(copy, basename(shipped$path))

  # POSITIVE CONTROL: the copy reads before it is changed.
  expect_named(.ms_read_shared_term_list(manifest_copy), c("smn", "gcdfo"))

  # One term invented, which is the edit the hash exists to refuse.
  terms_copy <- file.path(copy, terms_file)
  bytes <- readBin(terms_copy, "raw", file.size(terms_copy))
  added <- charToRaw("https://w3id.org/smn/SpawnerAbundance,Spawner abundance,class,FALSE\n")
  writeBin(c(bytes, added), terms_copy)
  refusal <- expect_error(.ms_read_shared_term_list(manifest_copy))
  message <- cli::ansi_strip(conditionMessage(refusal))
  expect_match(message, "is not the one metasalmon shipped", fixed = TRUE)
  expect_match(message, shipped$manifest$terms_sha256, fixed = TRUE)
  expect_match(
    message, digest::digest(c(bytes, added), algo = "sha256", serialize = FALSE),
    fixed = TRUE
  )
  expect_match(message, "Install metasalmon again", fixed = TRUE)

  # One byte changed and none added.
  flipped <- bytes
  at <- length(flipped) - 2L
  flipped[[at]] <- if (flipped[[at]] == as.raw(83L)) as.raw(84L) else as.raw(83L)
  writeBin(flipped, terms_copy)
  expect_error(.ms_read_shared_term_list(manifest_copy), "is not the one metasalmon shipped")
})

test_that("a term in the list is accepted exactly as the list spells it", {
  listed <- c(
    smn_term("Stock"),
    gcdfo_term("SpawnerAbundance"),
    gcdfo_term("ConservationUnit"),
    # Declared only in a module that the served file does not import.
    gcdfo_term("PacificFisheryManagementSubarea1-1"),
    smn_term("hasFeatureOfInterest")
  )
  found <- .ms_shared_term_problems(listed)
  expect_identical(found$outcome, rep(NA_character_, length(listed)))
  expect_identical(found$detail, rep(NA_character_, length(listed)))
  # Space around a value is not part of it: every collector trims a cell.
  expect_identical(term_problem(paste0("  ", smn_term("Stock"), " "))$outcome, NA_character_)
})

test_that("another spelling of a real term is refused, and the message gives the IRI", {
  stock <- smn_term("Stock")
  unit <- gcdfo_term("ConservationUnit")
  respelled <- list(
    # scheme, host and letter case
    list("http://w3id.org/smn/Stock", stock),
    list("https://www.w3id.org/smn/Stock", stock),
    list("HTTPS://W3ID.ORG/smn/Stock", stock),
    list("https://w3id.org:443/smn/Stock", stock),
    list("https://w3id.org/smn/stock", stock),
    list("https://w3id.org/SMN/Stock", stock),
    list("http://w3id.org/gcdfo/salmon#ConservationUnit", unit),
    list("https://w3id.org/gcdfo/Salmon#conservationunit", unit),
    # a trailing slash, a query, a fragment, a doubled slash
    list("https://w3id.org/smn/Stock/", stock),
    list("https://w3id.org/smn/Stock?x=1", stock),
    list("https://w3id.org/smn/Stock#a", stock),
    list("https://w3id.org/smn/Stock#", stock),
    list("https://w3id.org/smn//Stock", stock),
    list("https://w3id.org//smn/Stock", stock),
    list("https://w3id.org/gcdfo/salmon?v=2#ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon#ConservationUnit?x=1", unit),
    list("https://w3id.org/gcdfo//salmon#ConservationUnit", unit),
    # percent-encoding, once and twice
    list("https://w3id.org/smn/St%6Fck", stock),
    list("https://w3id.org/smn/St%6fck", stock),
    list("https://w3id.org/smn%2FStock", stock),
    list("https://w3id.org/gcdfo/salmon%23ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon%2523ConservationUnit", unit),
    # the other vocabulary's separator
    list("https://w3id.org/smn#Stock", stock),
    list("https://w3id.org/smn/#Stock", stock),
    list("https://w3id.org/gcdfo/salmon/ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon/#ConservationUnit", unit),
    # a CURIE, which `.ms_absolute_iri_shape()` takes for an absolute IRI
    list("smn:Stock", stock),
    list("gcdfo:ConservationUnit", unit),
    list("SMN:stock", stock)
  )
  for (case in respelled) {
    found <- term_problem(case[[1]])
    expect_identical(found$outcome, "respelled", info = case[[1]])
    expect_match(
      found$detail, paste0("Write it as ", case[[2]], "."),
      fixed = TRUE, info = case[[1]]
    )
  }
  expect_match(
    term_problem("http://w3id.org/smn/Stock")$detail,
    sprintf("(%s)", shipped_term_version("smn")), fixed = TRUE
  )
})

test_that("a name that the list does not hold is refused, whatever surrounds it", {
  unlisted <- c(
    smn_term("SpawnerAbundance"),
    gcdfo_term("NaturalSpawnerCount"),
    "http://w3id.org/smn/NoSuchTerm",
    "smn:NoSuchTerm",
    "gcdfo:NoSuchTerm",
    "https://w3id.org/smn/./NoSuchTerm",
    "https://w3id.org/smn/NoSuchTerm/",
    "https://w3id.org/smn#NoSuchTerm",
    # A version with a fragment is not a version IRI.
    "https://w3id.org/smn/0.0.5#NoSuchTerm",
    "https://w3id.org/gcdfo/salmon/0.0.9#NoSuchTerm",
    # A fragment is one name, so a slash in it is not a path below the namespace.
    "https://w3id.org/gcdfo/salmon#a/b",
    "https://w3id.org/gcdfo/salmon/NoSuchTerm",
    # Two IRIs in a field that holds one are one value, and it names no term.
    paste0(smn_term("Stock"), ";", smn_term("NoSuchTerm")),
    paste0(smn_term("Stock"), ";", smn_term("Population")),
    "https://w3id.org/smn/No Such",
    "https://w3id.org/smn/Stock.",
    "https://w3id.org/smn/%4EoSuchTerm"
  )
  found <- .ms_shared_term_problems(unlisted)
  expect_identical(found$outcome, rep("unlisted", length(unlisted)))
  expect_true(all(grepl("Correct the spelling, or choose a term with `find_terms()`", found$detail, fixed = TRUE)))
  expect_true(all(grepl("If the term is newer than the list, update metasalmon.", found$detail, fixed = TRUE)))
  smn <- startsWith(tolower(unlisted), "https://w3id.org/smn") | startsWith(unlisted, "smn:") |
    startsWith(unlisted, "http://w3id.org/smn")
  expect_true(all(grepl(
    sprintf("is not in the list of smn terms that metasalmon ships (%s).", shipped_term_version("smn")),
    found$detail[smn], fixed = TRUE
  )))
  expect_true(all(grepl(
    sprintf("is not in the list of gcdfo terms that metasalmon ships (%s).", shipped_term_version("gcdfo")),
    found$detail[!smn], fixed = TRUE
  )))

  # The README's own example until this item: a real name in the wrong
  # vocabulary. The message says where the term is.
  expect_match(
    term_problem(smn_term("SpawnerAbundance"))$detail,
    paste0("gcdfo has a term of that name: ", gcdfo_term("SpawnerAbundance"), "."),
    fixed = TRUE
  )
  expect_no_match(term_problem(smn_term("NoSuchTerm"))$detail, "has a term of that name")
})

test_that("an IRI that is not a term position is not judged", {
  passes <- c(
    # The ontologies themselves, which `vocabulary_iri` may name.
    "https://w3id.org/smn", "https://w3id.org/smn/", "https://w3id.org/smn#",
    "https://w3id.org/gcdfo/salmon", "https://w3id.org/gcdfo/salmon#",
    "https://w3id.org/gcdfo/salmon/",
    # Versions.
    "https://w3id.org/smn/0.0.5", "https://w3id.org/smn/0.0.5/",
    "https://w3id.org/gcdfo/salmon/0.0.9",
    # Paths below the namespace: profiles, modules, views, examples. They are
    # not terms of the shared vocabulary and they change on their own schedule.
    "https://w3id.org/smn/profile/hakai/SomeProfileTerm",
    "https://w3id.org/smn/profile/integration-harness/NoSuchTerm",
    "https://w3id.org/smn/modules/07-controlled-vocabularies",
    "https://w3id.org/smn/views/salmon-data-metamodel#Thing",
    "https://w3id.org/smn/example/fraser-stock-recruit",
    "https://w3id.org/gcdfo/salmon/views/wsp-composite-escapement",
    # Ontology documents that sit where a term name would.
    "https://w3id.org/smn/research", "https://w3id.org/smn/rda-case-study",
    "https://w3id.org/gcdfo/salmon/shapes",
    # Other namespaces whose names start the same way.
    "https://w3id.org/smn-data-graph/Thing", "https://w3id.org/smnx/Stock",
    "https://w3id.org/gcdfo/salmonids#Stock", "https://w3id.org/salmon/Stock",
    "urn:smn:intake:x", "https://example.org/smn/NoSuchTerm",
    "https://example.org/?see=https://w3id.org/smn/NoSuchTerm",
    "http://rs.tdwg.org/dwc/terms/waterBody",
    # Other checks own these: a marker, free text, a blank.
    "REVIEW: https://w3id.org/smn/NoSuchTerm", "see smn:NoSuchTerm", "", NA
  )
  found <- .ms_shared_term_problems(passes)
  expect_identical(found$outcome, rep(NA_character_, length(passes)))

  # KNOWN LIMITS, pinned so that a change to either is a decision. A path below
  # a real term is taken for a path below the namespace, and an IRI under
  # gcdfo/ that is not under gcdfo/salmon is outside both namespaces. When they
  # were probed on 2026-12-24, an invented smn/profile path and gcdfo/Stock
  # answered 404, so `verify_sdp_semantic_iris()` catches both.
  limits <- c("https://w3id.org/smn/Stock/extra", "https://w3id.org/gcdfo/NoSuchTerm")
  expect_identical(.ms_shared_term_problems(limits)$outcome, rep(NA_character_, 2L))
})

test_that("a retired term is reported as retired and is not refused", {
  retired <- gcdfo_term("EscapementMeasurement")
  expect_true(with(
    .ms_shared_term_list()$gcdfo$terms,
    retired[iri == gcdfo_term("EscapementMeasurement")]
  ))
  found <- term_problem(retired)
  expect_identical(found$outcome, "retired")
  expect_match(
    found$detail,
    sprintf("is a retired term: %s has deprecated or removed it.", shipped_term_version("gcdfo")),
    fixed = TRUE
  )
  expect_match(found$detail, "Choose a current term with `find_terms()`.", fixed = TRUE)

  # A term that moved to smn: the message says where it is now.
  expect_match(
    term_problem(gcdfo_term("Stock"))$detail,
    paste0("smn has a term of that name: ", smn_term("Stock"), "."),
    fixed = TRUE
  )
  # Renamed in smn 0.0.3, and one that only a commit between two releases
  # published: both were real, so both are retired and neither is "unlisted".
  expect_identical(
    .ms_shared_term_problems(c(
      smn_term("EscapementMeasurement"), smn_term("LowerBiologicalBenchmark"),
      gcdfo_term("CensusByManualCountAtFixedSite")
    ))$outcome,
    rep("retired", 3L)
  )
  # Deprecated in the file that is served now.
  expect_identical(term_problem(gcdfo_term("IntegratedStatusBinary"))$outcome, "retired")
})

test_that("the answers do not depend on the order or the number of IRIs asked", {
  asked <- c(
    smn_term("Stock"), smn_term("NoSuchTerm"), NA, "http://w3id.org/smn/Stock",
    gcdfo_term("EscapementMeasurement"), "https://example.org/x", gcdfo_term("NoSuchTerm")
  )
  together <- .ms_shared_term_problems(asked)
  expect_identical(
    together$outcome,
    c(NA, "unlisted", NA, "respelled", "retired", NA, "unlisted")
  )
  one_by_one <- dplyr::bind_rows(lapply(asked, .ms_shared_term_problems))
  expect_identical(together, one_by_one)
  expect_identical(.ms_shared_term_problems(rev(asked))$outcome, rev(together$outcome))
  expect_identical(nrow(.ms_shared_term_problems(character())), 0L)
})

# --------------------------------------------------------------------------
# Validation of a package
# --------------------------------------------------------------------------

# A copy of the Fraser coho gold standard that a test may edit.
gold_standard_copy <- function(env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), "fraser-coho")
  dir.create(path)
  shipped <- example_extdata_path("nuseds-fraser-coho-2023-2024-sdp")
  file.copy(list.files(shipped, full.names = TRUE), path, recursive = TRUE)
  path
}

# Every warning of one call, and its value or its error.
validation_outcome <- function(path, require_iris) {
  warnings <- character()
  error <- NULL
  result <- withCallingHandlers(
    tryCatch(
      suppressMessages(validate_salmon_datapackage(path, require_iris = require_iris)),
      error = function(cnd) {
        error <<- gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd)))
        NULL
      }
    ),
    warning = function(cnd) {
      warnings <<- c(warnings, gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd))))
      invokeRestart("muffleWarning")
    }
  )
  list(result = result, error = error, warnings = warnings)
}

test_that("validation refuses an invented smn term and passes the Fraser coho example, with no request", {
  good <- gold_standard_copy()
  bad <- gold_standard_copy()
  invented <- smn_term("SpawnerAbundance")
  # With the setter and not a CSV edit, so that `datapackage.json` stays in
  # step and the term is the only thing wrong with the package.
  set_sdp_column(bad, "WATERBODY", table = "escapement", term_iri = invented, quiet = TRUE)

  # TWO INSTRUMENTS, as tests/testthat/test-review-metadata-offline.R uses: a
  # count of the package's own reads of a published vocabulary, and a socket
  # that is named as every HTTP(S) proxy and answers nothing.
  graph_reads <- 0L
  local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) {
    graph_reads <<- graph_reads + 1L
    stop("B-461 sentinel: a published vocabulary was read")
  })
  connections <- local_proxy_listener()

  # KNOWN GOOD. Every term of the example is in the list.
  passed <- validation_outcome(good, require_iris = TRUE)
  expect_null(passed$error)
  expect_identical(passed$warnings, character())
  expect_identical(nrow(passed$result$issues), 0L)
  expect_identical(nrow(passed$result$semantic_validation$issues), 0L)

  # KNOWN BAD, strict: refused, and the message says what, where, against
  # which list, and what to do.
  refused <- validation_outcome(bad, require_iris = TRUE)
  expect_match(refused$error, "Final validation failed with 1 unresolved review issue", fixed = TRUE)
  expect_match(
    refused$error,
    paste0(
      "metadata/column_dictionary.csv row [0-9]+ \\(table_id=escapement, column_name=WATERBODY\\) ",
      "field term_iri: https://w3id\\.org/smn/SpawnerAbundance is not in the list of smn terms"
    )
  )
  expect_match(refused$error, sprintf("(%s)", shipped_term_version("smn")), fixed = TRUE)
  expect_match(refused$error, "Correct the spelling, or choose a term with `find_terms()`", fixed = TRUE)
  expect_match(refused$error, "If the term is newer than the list, update metasalmon.", fixed = TRUE)
  expect_match(
    refused$error,
    paste0("gcdfo has a term of that name: ", gcdfo_term("SpawnerAbundance"), "."),
    fixed = TRUE
  )
  expect_match(refused$error, "every smn or gcdfo IRI that names no term", fixed = TRUE)

  # KNOWN BAD, default mode: one warning and one issue, and no refusal.
  warned <- validation_outcome(bad, require_iris = FALSE)
  expect_null(warned$error)
  expect_length(warned$warnings, 1L)
  expect_match(warned$warnings, "reported 1 semantic issue", fixed = TRUE)
  expect_match(warned$warnings, "SpawnerAbundance is not in the list of smn terms", fixed = TRUE)
  issues <- warned$result$semantic_validation$issues
  expect_identical(nrow(issues), 1L)
  expect_match(issues$message, "field term_iri: https://w3id.org/smn/SpawnerAbundance is not in the list", fixed = TRUE)

  # None of the five validations made a request.
  expect_identical(graph_reads, 0L)
  expect_identical(connections(), 0L)

  # POSITIVE CONTROLS: each instrument hears what it is there to hear. The
  # reader turns the sentinel's error into its own, so the count is the proof.
  .ms_vocabulary_reader()$read("smn")
  expect_identical(graph_reads, 1L)
  try(
    .ms_fetch_remote_sdp_schema(.ms_default_sdp_schema_base_url(), timeout = 0.25),
    silent = TRUE
  )
  expect_gte(connections(), 1L)
})

test_that("another spelling of a real term is refused by strict validation with the IRI to write", {
  pkg <- gold_standard_copy()
  set_sdp_column(
    pkg, "ANALYSIS_YR", table = "escapement",
    term_iri = "http://w3id.org/smn/returnYear", quiet = TRUE
  )
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(
    refused$error,
    "field term_iri: http://w3id.org/smn/returnYear is not the exact IRI of a term in the list",
    fixed = TRUE
  )
  expect_match(refused$error, "Write it as https://w3id.org/smn/returnYear.", fixed = TRUE)
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_true(any(grepl("Write it as https://w3id.org/smn/returnYear.", warned$warnings, fixed = TRUE)))
})

test_that("a retired term is a warning in both modes and never a refusal", {
  pkg <- gold_standard_copy()
  retired <- gcdfo_term("EscapementMeasurement")
  set_sdp_table(pkg, "escapement", observation_unit_iri = retired, quiet = TRUE)

  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = require_iris)
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      paste0(
        "metadata/tables.csv row 1 (table_id=escapement, file_name=data/escapement.csv) ",
        "field observation_unit_iri: ", retired, " is a retired term"
      ),
      fixed = TRUE, info = require_iris
    )
    expect_identical(nrow(outcome$result$semantic_validation$issues), 1L, info = require_iris)
  }
  # Strict validation does not refuse it, so `review_metadata()` does not list it.
  expect_identical(nrow(review_metadata(pkg)), 0L)
})

# A package with only the files that the collectors read, one bad IRI in each.
write_term_fixture_csv <- function(root, relative_path, ...) {
  target <- file.path(root, relative_path)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(tibble::tibble(...), target, na = "")
  invisible(target)
}

test_that("every file that holds a selected semantic IRI is asked about, and named", {
  root <- withr::local_tempdir()
  no_such <- function(name) smn_term(paste0("NoSuch", name))
  write_term_fixture_csv(
    root, "metadata/dataset.csv",
    dataset_id = "term-test", protocol_iri = no_such("DatasetProtocol")
  )
  write_term_fixture_csv(
    root, "metadata/tables.csv",
    dataset_id = "term-test", table_id = "observations",
    # A real term beside the bad one: only the bad one is reported.
    observation_unit_iri = smn_term("Observation"),
    method_iri = gcdfo_term("NoSuchTableMethod")
  )
  write_term_fixture_csv(
    root, "metadata/column_dictionary.csv",
    dataset_id = "term-test", table_id = "observations", column_name = "value",
    term_iri = gcdfo_term("SpawnerAbundance"),
    # A list field: the second item is the bad one.
    constraint_iri = paste0(smn_term("Stock"), "; ", no_such("Constraint"))
  )
  write_term_fixture_csv(
    root, "metadata/codes.csv",
    dataset_id = "term-test", table_id = "observations", column_name = "value",
    code_value = "a", term_iri = gcdfo_term("NoSuchCode"),
    # The ontology itself is a legitimate vocabulary_iri.
    vocabulary_iri = "https://w3id.org/gcdfo/salmon"
  )
  write_term_fixture_csv(root, "metadata/methods.csv", method_iri = no_such("Method"))
  write_term_fixture_csv(
    root, "metadata/semantic/measurement-decompositions.csv",
    component_iri = no_such("Component")
  )
  write_term_fixture_csv(
    root, "metadata/structure/observation_components.csv",
    component_relation_iri = no_such("Relation")
  )
  write_term_fixture_csv(
    root, "metadata/semantic_vocabulary.csv",
    iri = no_such("VocabularyTerm"), source_url = no_such("SourceDocument")
  )
  write_term_fixture_csv(
    root, "reviewed_semantic_selections.csv",
    iri = c(no_such("Accepted"), no_such("Rejected")),
    decision = c("accepted", "rejected")
  )
  # Candidates are not selections.
  write_term_fixture_csv(root, "semantic_suggestions.csv", iri = no_such("Candidate"))

  source <- file.path(root, "source.sssom.tsv")
  mapping <- function(subject, modifier, object) {
    paste(c(subject, "skos:closeMatch", modifier, object, "semapv:ManualMappingCuration"), collapse = "\t")
  }
  writeLines(c(
    "# sssom_version: 1.1",
    "# mapping_set_id: https://example.org/mappings/term-test",
    "# mapping_set_version: v0",
    "# license: https://creativecommons.org/licenses/by/4.0/",
    "# subject_source: https://example.org/subject/",
    "# subject_source_version: v0",
    "# object_source: https://w3id.org/smn/",
    "# object_source_version: v0",
    "# curie_map:",
    "#   smn: https://w3id.org/smn/",
    paste(c(
      "subject_id", "predicate_id", "predicate_modifier", "object_id", "mapping_justification"
    ), collapse = "\t"),
    mapping("https://example.org/subject/S-0001", "", no_such("Mapped")),
    # A rejected candidate, and a CURIE, which is SSSOM's own notation.
    mapping("https://example.org/subject/S-0002", "Not", no_such("Negated")),
    mapping("https://example.org/subject/S-0003", "", "smn:NoSuchCurie")
  ), source, useBytes = TRUE)
  write_sdp_sssom(root, mapping_sets = source)
  mapping_set <- jsonlite::read_json(
    file.path(root, "metadata/semantic/mapping-sets.json")
  )$mapping_sets[[1]]$path

  findings <- .ms_shared_term_findings(root)
  expected <- c(
    paste0("metadata/dataset.csv row 1 (dataset_id=term-test) field protocol_iri: ", no_such("DatasetProtocol")),
    paste0("metadata/tables.csv row 1 (table_id=observations) field method_iri: ", gcdfo_term("NoSuchTableMethod")),
    paste0(
      "metadata/column_dictionary.csv row 1 (table_id=observations, column_name=value) ",
      "field constraint_iri: ", no_such("Constraint")
    ),
    paste0(
      "metadata/codes.csv row 1 (table_id=observations, column_name=value, code_value=a) ",
      "field term_iri: ", gcdfo_term("NoSuchCode")
    ),
    paste0("metadata/methods.csv row 1 field method_iri: ", no_such("Method")),
    paste0("metadata/semantic/measurement-decompositions.csv row 1 field component_iri: ", no_such("Component")),
    paste0(
      "metadata/structure/observation_components.csv row 1 field component_relation_iri: ",
      no_such("Relation")
    ),
    paste0("metadata/semantic_vocabulary.csv row 1 field iri: ", no_such("VocabularyTerm")),
    paste0(mapping_set, " row 1 field object_id: ", no_such("Mapped")),
    paste0("reviewed_semantic_selections.csv row 1 field iri: ", no_such("Accepted"))
  )
  expect_setequal(sub(" is not in the list of .*$", "", findings$message), expected)
  expect_identical(nrow(findings), length(expected))
  expect_identical(unique(findings$outcome), "unlisted")
  expect_identical(unique(findings$level), "strict")

  # The same package through the collector that `verify_sdp_semantic_iris()`
  # reads: every IRI reported above is one that it selects, so the two checks
  # agree about what a package selects.
  selected <- .ms_selected_sdp_semantic_iris(root)
  expect_in(sub("^.*: ", "", expected), selected)
  expect_false(any(grepl("Rejected|Negated|Candidate|SourceDocument|NoSuchCurie", selected)))
})

test_that("a ledger in another form is reported as not checked, and is never a refusal", {
  # The specification's own mixed-grain example writes these column names.
  pkg <- gold_standard_copy()
  write_term_fixture_csv(
    pkg, "reviewed_semantic_selections.csv",
    selected_iri = smn_term("NoSuchTerm"), review_status = "accepted"
  )
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = require_iris)
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      "The reviewed semantic selections were not checked against the smn and gcdfo term lists: Reviewed semantic selections need",
      fixed = TRUE, info = require_iris
    )
    # The reason is the reader's own, with no wrapper in front of it.
    expect_match(outcome$warnings, "decision.* and .*iri.* in ", info = require_iris)
    expect_no_match(outcome$warnings, "In index", fixed = TRUE)
  }
  # The dereference report keeps its own behaviour for the same file: it stops.
  expect_error(.ms_selected_sdp_semantic_iris(pkg), "Reviewed semantic selections need")

  # In the form the collector reads, an accepted row is judged and a rejected
  # row is not.
  write_term_fixture_csv(
    pkg, "reviewed_semantic_selections.csv",
    table_id = "escapement", column_name = c("WATERBODY", "SPECIES"),
    iri = c(smn_term("NoSuchRejected"), smn_term("NoSuchAccepted")),
    decision = c("rejected", "accepted")
  )
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(
    refused$error,
    paste0(
      "reviewed_semantic_selections.csv row 2 (table_id=escapement, column_name=SPECIES) ",
      "field iri: ", smn_term("NoSuchAccepted"), " is not in the list of smn terms"
    ),
    fixed = TRUE
  )
  expect_no_match(refused$error, "NoSuchRejected", fixed = TRUE)
  expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE)
})

test_that("a cell that the published vocabulary and the list both refuse is one issue", {
  # A table's method is held to the published vocabulary (hub item B-48). The
  # suite reads the extracts in fixtures/shared-vocabularies/, which do not
  # declare the invented term, so that rule reports the cell as absent.
  pkg <- gold_standard_copy()
  invented <- smn_term("NoSuchMethod")
  set_sdp_table(pkg, "escapement", method_iri = invented, quiet = TRUE)
  cell <- paste0("field method_iri: ", invented)

  both_read <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(both_read$error, paste(cell, "is absent"), fixed = TRUE)
  expect_no_match(both_read$error, "is not in the list of smn terms", fixed = TRUE)
  expect_match(both_read$error, "failed with 1 unresolved review issue", fixed = TRUE)

  # Without a network the rule cannot decide, and the list still can: the two
  # messages say different things, and both are given.
  local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) stop("no route to host"))
  list_only <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(list_only$error, paste(cell, "was not checked"), fixed = TRUE)
  expect_match(list_only$error, paste(cell, "is not in the list of smn terms"), fixed = TRUE)
  expect_match(list_only$error, "failed with 2 unresolved review issues", fixed = TRUE)
})

test_that("another spelling keeps its message beside the published vocabulary's", {
  # The vocabulary says only that it does not declare the IRI as written. The
  # list says which IRI to write, so that message is never dropped.
  pkg <- gold_standard_copy()
  set_sdp_table(pkg, "escapement", method_iri = "http://w3id.org/gcdfo/salmon#AreaUnderTheCurve", quiet = TRUE)
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "is absent", fixed = TRUE)
  expect_match(
    refused$error, paste0("Write it as ", gcdfo_term("AreaUnderTheCurve"), "."),
    fixed = TRUE
  )
})

# --------------------------------------------------------------------------
# What the package itself shows a reader
# --------------------------------------------------------------------------

test_that("the documentation names only terms that are in the list", {
  # Until this item the README showed https://w3id.org/smn/SpawnerAbundance,
  # which no release of smn has held. A term in an example is copied into
  # packages, so every full smn or gcdfo IRI in the text a user reads must be
  # one that validation accepts.
  root <- testthat::test_path("..", "..")
  testthat::skip_if_not(
    file.exists(file.path(root, "README.md")) && dir.exists(file.path(root, "vignettes")),
    "README.md and vignettes/ are not in a built package; this runs in a source checkout"
  )
  files <- c(
    file.path(root, "README.md"),
    list.files(file.path(root, "vignettes"), pattern = "[.](Rmd|qmd|md)$", full.names = TRUE),
    list.files(file.path(root, "R"), pattern = "[.]R$", full.names = TRUE),
    list.files(file.path(root, "man"), pattern = "[.]Rd$", full.names = TRUE)
  )
  # NEWS.md is left out: an entry is the record of a release and may name a
  # term as it was then.
  text <- unlist(lapply(files, function(file) {
    lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
    stats::setNames(lines, sprintf("%s:%d", basename(file), seq_along(lines)))
  }))
  pattern <- "https?://w3id[.]org/(smn|gcdfo/salmon)[/#][A-Za-z0-9._~/#%-]*[A-Za-z0-9_]"
  found <- regmatches(text, gregexpr(pattern, text))
  cited <- tibble::tibble(
    at = rep(names(text), lengths(found)),
    iri = unlist(found, use.names = FALSE)
  )
  # POSITIVE CONTROL: the scan reads the README's example.
  expect_true(any(startsWith(cited$at, "README.md:") & cited$iri == gcdfo_term("SpawnerAbundance")))
  expect_gt(nrow(cited), 20L)

  problems <- .ms_shared_term_problems(cited$iri)
  wrong <- !is.na(problems$outcome)
  # One address in the package's own code is the start of other addresses and
  # not a term a reader copies: R/term_search_smn.R joins a module's name to
  # https://w3id.org/smn/modules. Standing alone it has no further segment, so
  # the list judges it as a name and does not find it.
  # RETIRES WHEN: R/term_search_smn.R stops building the module addresses from
  # that string.
  explained <- startsWith(cited$at, "term_search_smn.R:") & cited$iri == "https://w3id.org/smn/modules"
  # POSITIVE CONTROL: the allowance still has something to allow, so it cannot
  # outlive its reason unnoticed.
  expect_true(any(explained))
  expect_identical(
    sprintf("%s %s (%s)", cited$at, cited$iri, problems$outcome)[wrong & !explained],
    character()
  )
})
