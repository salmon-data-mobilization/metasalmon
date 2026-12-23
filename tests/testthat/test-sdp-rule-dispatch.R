# `sdp.rules.yaml` declares the rules a Salmon Data Package must meet, and
# `validate_salmon_datapackage()` runs the checks behind them. Hub item B-48:
# the two were not connected, so rules were loaded and never executed and
# nothing said so. These tests hold them together from both ends:
#
#   * every id the vendored file declares has a registered check, and every
#     registered check answers a declared id;
#   * every id has a package here that breaks it, and validation refuses that
#     package AND names that id -- so an entry that checks nothing fails too.
#
# A rule added to `sdp.rules.yaml` fails both until it has a check and a
# violating package. Do not silence either by removing an id from the file: it
# is vendored byte for byte from the specification.

declared_rule_ids <- function() {
  path <- system.file("extdata", .ms_sdp_rules_path(), package = "metasalmon")
  rules <- yaml::read_yaml(path, eval.expr = FALSE)$rules
  vapply(rules, function(rule) rule$id, character(1))
}

# A package that passes strict validation, with the paired structure files and
# a table method, so each test below changes one thing.
conforming_package <- function(structures = TRUE, env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings({
    make_structure_test_sdp(root)
    set_sdp_dataset(
      root,
      creator = "Example Salmon Program", contact_name = "Data Unit",
      contact_email = "data@example.org", license = "CC-BY-4.0"
    )
    set_sdp_table(
      root, "stock_recruit",
      observation_unit = "Stock and brood year",
      observation_unit_iri = "https://w3id.org/smn/Stock"
    )
    if (structures) {
      write_sdp_observation_structures(
        root, structure_test_rows(), component_test_rows()
      )
    }
  }))
  root
}

edit_csv <- function(root, relative, change) {
  path <- file.path(root, relative)
  frame <- readr::read_csv(
    path,
    col_types = readr::cols(.default = readr::col_character()),
    na = ""
  )
  readr::write_csv(change(frame), path, na = "")
  root
}

components_csv <- "metadata/structure/observation_components.csv"

set_component <- function(root, column, field, value) {
  edit_csv(root, components_csv, function(rows) {
    rows[[field]][rows$column_name == column] <- value
    rows
  })
}

# One package per declared rule, each breaking that rule and no other.
rule_violations <- list(
  codes_required_for_categorical_columns = function(root) {
    # Without the structure files, so the usedProcedure rule cannot answer
    # for this one.
    unlink(file.path(root, "metadata", "structure"), recursive = TRUE)
    unlink(file.path(root, "metadata", "codes.csv"))
    root
  },
  code_value_required_without_vocabulary_iri = function(root) {
    edit_csv(root, "metadata/codes.csv", function(codes) {
      blank <- codes[1, ]
      blank$code_value <- NA_character_
      rbind(codes, blank)
    })
  },
  measurement_columns_require_iadopt_fields = function(root) {
    edit_csv(root, "metadata/column_dictionary.csv", function(dictionary) {
      dictionary$entity_iri[dictionary$column_name == "recruits"] <- NA
      dictionary
    })
  },
  table_file_paths_exist = function(root) {
    file.copy(
      file.path(root, "data", "stock_recruit.csv"),
      file.path(dirname(root), "outside.csv")
    )
    edit_csv(root, "metadata/tables.csv", function(tables) {
      tables$file_name <- "../outside.csv"
      tables
    })
  },
  column_dictionary_matches_data_headers = function(root) {
    edit_csv(root, "data/stock_recruit.csv", function(data) {
      data$unlisted <- "x"
      data
    })
  },
  datapackage_consistent_with_csv_metadata = function(root) {
    edit_csv(root, "metadata/dataset.csv", function(dataset) {
      dataset$title <- "A title the descriptor does not carry"
      dataset
    })
  },
  observation_structure_files_are_paired = function(root) {
    unlink(file.path(root, components_csv))
    root
  },
  one_measure_per_observation_structure = function(root) {
    set_component(root, "age", "component_role", "measure")
  },
  observation_components_reference_columns = function(root) {
    set_component(root, "age", "column_name", "not_a_column")
  },
  observation_component_order = function(root) {
    set_component(root, "estimate_method", "component_order", "9")
  },
  dimensions_define_measure_grain = function(root) {
    edit_csv(root, "data/stock_recruit.csv", function(data) {
      data$total_spawners[2] <- "101"
      data
    })
  },
  methods_are_sosa_procedures = function(root) {
    edit_csv(root, "metadata/tables.csv", function(tables) {
      tables$method_iri <- "https://w3id.org/smn/Stock"
      tables
    })
  },
  statistical_modifier_is_variable_identity = function(root) {
    # A method where a modifier belongs: the mistake the rule names.
    edit_csv(root, "metadata/column_dictionary.csv", function(dictionary) {
      dictionary$statistical_modifier_iri <- NA_character_
      dictionary$statistical_modifier_iri[
        dictionary$column_name == "recruits"
      ] <- "https://w3id.org/smn/EnumerationMethod"
      dictionary
    })
  },
  row_varying_procedures_use_codes = function(root) {
    edit_csv(root, "metadata/codes.csv", function(codes) {
      codes$term_iri[codes$code_value == "mark_recapture"] <-
        "https://w3id.org/gcdfo/salmon#Type1"
      codes
    })
  }
)

validation_condition <- function(root, require_iris = TRUE) {
  tryCatch(
    {
      suppressMessages(suppressWarnings(
        validate_salmon_datapackage(root, require_iris = require_iris)
      ))
      NULL
    },
    error = function(cnd) cnd
  )
}

test_that("every declared SDP rule has a registered check, and no check is orphaned", {
  declared <- declared_rule_ids()
  # A positive control on the reader: the file is not empty and carries a rule
  # known to be in it.
  expect_true("methods_are_sosa_procedures" %in% declared)

  expect_identical(setdiff(declared, names(.ms_sdp_rule_checks())), character())
  expect_identical(setdiff(names(.ms_sdp_rule_checks()), declared), character())
  expect_identical(.ms_sdp_unchecked_rule_ids(), character())
  expect_true(all(vapply(
    .ms_sdp_rule_checks(),
    function(checks) length(checks) > 0L && all(vapply(checks, is.function, logical(1))),
    logical(1)
  )))
})

test_that("the package each rule violation starts from passes strict validation", {
  root <- conforming_package()
  expect_null(validation_condition(root, require_iris = TRUE))
  expect_no_warning(suppressMessages(
    validate_salmon_datapackage(root, require_iris = TRUE)
  ))
})

test_that("every declared SDP rule has a package that breaks it", {
  expect_setequal(names(rule_violations), declared_rule_ids())
})

for (rule_id in names(rule_violations)) {
  test_that(paste("strict validation refuses a package that breaks", rule_id), {
    root <- rule_violations[[rule_id]](conforming_package())
    condition <- validation_condition(root, require_iris = TRUE)
    expect_s3_class(condition, "error")
    expect_identical(condition$sdp_rule_ids, rule_id)
  })
}

test_that("a declared rule with no check is reported, never passed over", {
  # What an SDP release that adds a rule looks like to this version.
  schema <- .ms_vendored_sdp_schema()
  schema$rules$rules <- c(
    schema$rules$rules,
    list(list(
      id = "synthetic_rule_with_no_check",
      severity = "error",
      description = "Declared, and answered by nothing."
    ))
  )
  root <- conforming_package()
  testthat::local_mocked_bindings(.ms_sdp_contract_schema = function() schema)

  expect_identical(.ms_sdp_unchecked_rule_ids(), "synthetic_rule_with_no_check")
  expect_warning(
    suppressMessages(validate_salmon_datapackage(root)),
    "synthetic_rule_with_no_check"
  )
  expect_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = TRUE)),
    "synthetic_rule_with_no_check"
  )
})

test_that("the declared ids drive the dispatch", {
  # The registry alone runs nothing: a rule the schema does not declare is not
  # checked, and one it declares is.
  schema <- .ms_vendored_sdp_schema()
  keep <- vapply(
    schema$rules$rules,
    function(rule) rule$id != "codes_required_for_categorical_columns",
    logical(1)
  )
  schema$rules$rules <- schema$rules$rules[keep]
  root <- rule_violations$codes_required_for_categorical_columns(conforming_package())
  expect_identical(
    validation_condition(root)$sdp_rule_ids,
    "codes_required_for_categorical_columns"
  )
  testthat::local_mocked_bindings(.ms_sdp_contract_schema = function() schema)
  expect_null(validation_condition(root))
})

test_that("a schema that declares no rules is not a clean validation", {
  schema <- .ms_vendored_sdp_schema()
  schema$rules$rules <- NULL
  root <- conforming_package()
  testthat::local_mocked_bindings(.ms_sdp_contract_schema = function() schema)
  expect_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = TRUE)),
    "declares no rules"
  )
})

test_that("the file and code rules are refused in the default mode too", {
  for (rule_id in c(
    "codes_required_for_categorical_columns",
    "code_value_required_without_vocabulary_iri",
    "table_file_paths_exist"
  )) {
    condition <- validation_condition(
      rule_violations[[rule_id]](conforming_package()),
      require_iris = FALSE
    )
    expect_identical(condition$sdp_rule_ids, rule_id, info = rule_id)
  }
})

test_that("a blank code_value beside a vocabulary_iri is a vocabulary reference", {
  root <- edit_csv(conforming_package(), "metadata/codes.csv", function(codes) {
    reference <- codes[1, ]
    reference$code_value <- NA_character_
    reference$vocabulary_iri <- "https://w3id.org/gcdfo/salmon"
    rbind(codes, reference)
  })
  expect_null(validation_condition(root))
})

test_that("a table path must stay inside the package", {
  test_env <- environment()
  tables_path <- function(value) {
    conforming_package(structures = FALSE, env = test_env) |>
      edit_csv("metadata/tables.csv", function(tables) {
        tables$file_name <- value
        tables
      })
  }
  unsafe <- c(
    "https://example.org/data.csv", "//server/share/data.csv",
    "/etc/hostname", "C:/data/data.csv", "data\\stock_recruit.csv",
    "data/../../outside.csv"
  )
  for (value in unsafe) {
    condition <- validation_condition(tables_path(value))
    expect_identical(condition$sdp_rule_ids, "table_file_paths_exist", info = value)
  }
  # A directory is refused before any rule runs, when the table is read.
  expect_s3_class(validation_condition(tables_path("data")), "error")

  # A link is judged by where it leads.
  root <- tables_path("data/linked.csv")
  outside <- file.path(dirname(root), "outside.csv")
  file.copy(file.path(root, "data", "stock_recruit.csv"), outside)
  skip_if_not(
    suppressWarnings(file.symlink(outside, file.path(root, "data", "linked.csv"))),
    "Filesystem does not permit symlink creation"
  )
  expect_match(
    conditionMessage(validation_condition(root)),
    "outside the package", fixed = TRUE
  )
  unlink(file.path(root, "data", "linked.csv"))
  file.symlink(
    file.path(root, "data", "stock_recruit.csv"),
    file.path(root, "data", "linked.csv")
  )
  descriptor <- file.path(root, "datapackage.json")
  writeLines(
    gsub("data/stock_recruit.csv", "data/linked.csv", readLines(descriptor), fixed = TRUE),
    descriptor
  )
  expect_null(validation_condition(root))
})

test_that("a stale descriptor warns by default and is refused under strict validation", {
  # The CSVs are canonical and documented as editable, so a package between an
  # edit and a rewrite is unfinished rather than broken.
  root <- rule_violations$datapackage_consistent_with_csv_metadata(conforming_package())
  expect_warning(
    suppressMessages(validate_salmon_datapackage(root)),
    "title.*metadata/dataset.csv"
  )
  expect_match(
    conditionMessage(validation_condition(root)),
    "metadata/dataset.csv", fixed = TRUE
  )
})

test_that("descriptor drift is caught wherever the descriptor repeats the CSVs", {
  test_env <- environment()
  edit_descriptor <- function(change) {
    root <- conforming_package(env = test_env)
    path <- file.path(root, "datapackage.json")
    descriptor <- jsonlite::read_json(path, simplifyVector = FALSE)
    data <- which(vapply(
      descriptor$resources,
      function(resource) identical(resource$name, "stock_recruit"),
      logical(1)
    ))
    descriptor <- change(descriptor, data)
    writeBin(.ms_datapackage_json_bytes(descriptor), path)
    root
  }
  drifts <- list(
    id = function(d, i) { d$id <- "another-dataset"; d },
    license = function(d, i) { d$licenses[[1]]$name <- "MIT"; d },
    contributor = function(d, i) { d$contributors[[1]]$title <- "Somebody else"; d },
    resource = function(d, i) { d$resources[[i]] <- NULL; d },
    path = function(d, i) { d$resources[[i]]$path <- "data/other.csv"; d },
    metadata = function(d, i) {
      d$resources <- Filter(function(r) !identical(r$name, "sdp_codes"), d$resources)
      d
    },
    undeclared = function(d, i) {
      extra <- d$resources[[i]]
      extra$name <- "dropped_table"
      extra$path <- "data/dropped_table.csv"
      d$resources <- c(d$resources, list(extra))
      d
    },
    order = function(d, i) {
      d$resources[[i]]$schema$fields <- rev(d$resources[[i]]$schema$fields)
      d
    },
    type = function(d, i) { d$resources[[i]]$schema$fields[[2]]$type <- "string"; d },
    required = function(d, i) { d$resources[[i]]$schema$fields[[2]]$constraints <- NULL; d },
    unit = function(d, i) { d$resources[[i]]$schema$fields[[5]]$unit_iri <- "https://example.org/unit"; d }
  )
  for (drift in names(drifts)) {
    condition <- validation_condition(edit_descriptor(drifts[[drift]]))
    expect_identical(
      condition$sdp_rule_ids, "datapackage_consistent_with_csv_metadata",
      info = drift
    )
  }

  # Omitting an annotation is not contradicting it, and neither is carrying
  # something the CSVs have no column for.
  agrees <- edit_descriptor(function(d, i) {
    d$resources[[i]]$schema$fields[[5]]$unit_iri <- NULL
    d$resources[[i]]$schema$fields[[5]]$note <- "added by hand"
    d$keywords <- list("salmon")
    d
  })
  expect_null(validation_condition(agrees))

  # No descriptor is nothing to disagree with.
  absent <- conforming_package(structures = FALSE)
  unlink(file.path(absent, "datapackage.json"))
  expect_null(validation_condition(absent))
})
