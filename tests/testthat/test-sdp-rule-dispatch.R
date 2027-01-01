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

test_that("a codes row with no value says what to do about it", {
  # `create_sdp()` wrote such a row for blank text up to 0.6.3.
  root <- rule_violations$code_value_required_without_vocabulary_iri(conforming_package())
  condition <- validation_condition(root, require_iris = FALSE)
  expect_match(
    gsub("\\s+", " ", conditionMessage(condition)), "or delete the row", fixed = TRUE
  )
  edit_csv(root, "metadata/codes.csv", function(codes) codes[!is.na(codes$code_value), ])
  expect_null(validation_condition(root))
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
  # something the CSVs have no column for. A field entry is the exception, and
  # has its own tests below.
  agrees <- edit_descriptor(function(d, i) {
    d$resources[[i]]$schema$fields[[5]]$unit_iri <- NULL
    d$resources[[i]]$note <- "added by hand"
    d$keywords <- list("salmon")
    d
  })
  expect_null(validation_condition(agrees))

  # Each end of the temporal coverage is compared with its own cell. The writer
  # emits no `temporal` without a start, and an end alone is still not wrong.
  end_only <- function(end) {
    root <- edit_descriptor(function(d, i) {
      d$temporal <- list(end = end)
      d
    })
    edit_csv(root, "metadata/dataset.csv", function(dataset) {
      dataset$temporal_end <- "2003-01-01"
      dataset
    })
  }
  expect_null(validation_condition(end_only("2003-01-01")))
  expect_match(
    conditionMessage(validation_condition(end_only("2004-01-01"))), "temporal.end",
    fixed = TRUE
  )

  # No descriptor is nothing to disagree with.
  absent <- conforming_package(structures = FALSE)
  unlink(file.path(absent, "datapackage.json"))
  expect_null(validation_condition(absent))
})

# The documented way back from a hand edit ----------------------------------

edit_descriptor_file <- function(root, change) {
  path <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(path, simplifyVector = FALSE)
  writeBin(.ms_datapackage_json_bytes(change(descriptor)), path)
  root
}

# The entry of one column of `stock_recruit`, and the same entry changed.
field_entry <- function(root, column) {
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  resource <- purrr::detect(descriptor$resources, ~ identical(.x$name, "stock_recruit"))
  purrr::detect(resource$schema$fields, ~ identical(.x$name, column))
}

edit_field_entry <- function(root, column, change) {
  edit_descriptor_file(root, function(descriptor) {
    descriptor$resources <- lapply(descriptor$resources, function(resource) {
      if (identical(resource$name, "stock_recruit")) {
        resource$schema$fields <- lapply(resource$schema$fields, function(field) {
          if (identical(field$name, column)) change(field) else field
        })
      }
      resource
    })
    descriptor
  })
}

# `list(NULL)` keeps the key, with a null value.
carry_key <- function(root, column, key, value) {
  edit_field_entry(root, column, function(field) {
    field[key] <- list(value)
    field
  })
}

# The text of a refusal on one line, because cli breaks a long message. A
# package that is not refused fails the expectation here, and gives no text.
refusal_text <- function(root) {
  condition <- validation_condition(root)
  expect_s3_class(condition, "condition")
  if (is.null(condition)) {
    return("")
  }
  gsub("[[:space:]]+", " ", conditionMessage(condition))
}

test_that("a field entry may carry any other column of its dictionary row", {
  # The writer adds neither key, and the specification permits both.
  root <- conforming_package()
  held <- c(unit_label = "individual", column_role = "measurement")
  for (key in names(held)) {
    expect_null(
      validation_condition(carry_key(root, "total_spawners", key, held[[key]])),
      info = key
    )
    # Another value disagrees with the cell, and so does a null: the cell is
    # not blank.
    for (value in list("count", NULL)) {
      expect_match(
        refusal_text(carry_key(root, "total_spawners", key, value)),
        sprintf(
          "field 'total_spawners' does not match metadata/column_dictionary.csv: %s.",
          key
        ),
        fixed = TRUE, info = key
      )
    }
    carry_key(root, "total_spawners", key, held[[key]])
  }

  # `stock_id` has no unit, and an empty cell may be carried empty.
  expect_null(validation_condition(carry_key(root, "stock_id", "unit_label", "")))
  expect_null(validation_condition(carry_key(root, "stock_id", "unit_label", NULL)))
  expect_true("unit_label" %in% names(field_entry(root, "stock_id")))
  expect_match(
    refusal_text(carry_key(root, "stock_id", "unit_label", "count")),
    "field 'stock_id' does not match metadata/column_dictionary.csv: unit_label.",
    fixed = TRUE
  )
})

test_that("a field entry has no key of its own", {
  # The braces are for cli and the percent sign for `sprintf()`: the key is a
  # person's text. `required` and `column_label` are columns that the core keys
  # already express, and `method_iri` is a column of another file.
  keys <- c("note{1}", "100%", "format", "required", "column_label", "method_iri")
  for (key in keys) {
    root <- carry_key(conforming_package(), "total_spawners", key, "x")
    expect_identical(
      validation_condition(root)$sdp_rule_ids,
      "datapackage_consistent_with_csv_metadata",
      info = key
    )
    message <- refusal_text(root)
    expect_match(
      message,
      sprintf(
        "field 'total_spawners' has a key that a field entry may not have: %s.",
        key
      ),
      fixed = TRUE, info = key
    )
    expect_match(message, "column_role", fixed = TRUE, info = key)
    expect_match(message, "unit_label", fixed = TRUE, info = key)
    # The message sends to the migration only where the entry holds a method.
    expect_identical(
      grepl("migrate_sdp_methods", message, fixed = TRUE), key == "method_iri",
      info = key
    )
  }

  # A method key that holds nothing has no method to lose, and a `custom` that
  # is a text has no place for one. Each is still a key that the entry may not
  # have, and reading the text as an object would be an R error.
  no_method <- list(
    list(key = "method_iri", value = ""),
    list(key = "method_iri", value = " "),
    list(key = "custom", value = "not an object")
  )
  for (case in no_method) {
    info <- sprintf("%s = '%s'", case$key, case$value)
    root <- carry_key(conforming_package(), "total_spawners", case$key, case$value)
    expect_identical(
      validation_condition(root)$sdp_rule_ids,
      "datapackage_consistent_with_csv_metadata",
      info = info
    )
    message <- refusal_text(root)
    expect_match(
      message,
      sprintf(
        "field 'total_spawners' has a key that a field entry may not have: %s.",
        case$key
      ),
      fixed = TRUE, info = info
    )
    expect_false(grepl("migrate_sdp_methods", message, fixed = TRUE), info = info)
  }
})

test_that("a method that only the descriptor holds is not lost by the advice", {
  # sdp-0.2.0 had the method of a column in its field entry. The hint of the
  # rule asks for a rewrite, and a rewrite drops the key.
  method <- "https://w3id.org/gcdfo/salmon#FixedSiteCensusManual"
  legacy <- list(method_iri = method, custom = list(`iAdopt:methodIri` = method))
  for (key in names(legacy)) {
    root <- conforming_package()
    # Both measurement columns, because a method of one table is for all of them.
    for (column in c("total_spawners", "recruits")) {
      carry_key(root, column, key, legacy[[key]])
    }
    edit_csv(root, "metadata/tables.csv", function(tables) {
      tables$method_iri <- NA_character_
      tables
    })
    expect_match(
      refusal_text(root),
      paste(
        "Run migrate_sdp_methods() before a rewrite, which would lose the",
        "method: it moves the method to metadata/tables.csv."
      ),
      fixed = TRUE, info = key
    )
    suppressMessages(migrate_sdp_methods(root))
    tables <- readr::read_csv(
      file.path(root, "metadata", "tables.csv"),
      col_types = readr::cols(.default = readr::col_character())
    )
    expect_identical(tables$method_iri, method, info = key)
    expect_false(key %in% names(field_entry(root, "total_spawners")), info = key)
    expect_null(validation_condition(root, require_iris = TRUE), info = key)
  }
})

test_that("the keys of the writer are permitted under a schema that lacks one", {
  # The selected schema is the shipped one without `entity_iri`, built from the
  # raw documents as `licence_optional_bundle()` of the setter tests builds its.
  shipped <- .ms_load_vendored_sdp_schema()
  schemas <- shipped$metadata_schemas
  schemas$column_dictionary$fields <- purrr::discard(
    schemas$column_dictionary$fields, ~ identical(.x$name, "entity_iri")
  )
  bundle <- .ms_validate_sdp_schema(list(
    metadata_schemas = schemas, profile = shipped$profile, rules = shipped$rules
  ))
  bundle$source <- "remote"
  # The package is written under the shipped schema, and so has the key.
  root <- conforming_package()
  expect_true("entity_iri" %in% names(field_entry(root, "total_spawners")))

  # A source that is not the default sends every reader through the loader.
  withr::local_options(metasalmon.sdp_schema_source = "remote")
  local_mocked_bindings(.ms_load_sdp_schema = function(...) bundle)
  expect_false("entity_iri" %in% purrr::map_chr(
    .ms_metadata_schema_fields("column_dictionary.csv"), "name"
  ))
  expect_null(validation_condition(root))
})

test_that("a setter keeps the keys a person added in step", {
  # Without this, a package with `unit_label` in its descriptor is refused
  # after `set_sdp_column()`, which wrote the dictionary alone.
  root <- edit_field_entry(conforming_package(), "total_spawners", function(field) {
    c(field, list(unit_label = "individual", column_role = "measurement"))
  })
  set_sdp_column(root, "total_spawners", unit_label = "fish", quiet = TRUE)
  expect_identical(field_entry(root, "total_spawners")$unit_label, "fish")
  expect_null(validation_condition(root))
  set_sdp_column(root, "total_spawners", unit_label = NA, quiet = TRUE)
  expect_false("unit_label" %in% names(field_entry(root, "total_spawners")))
  expect_identical(field_entry(root, "total_spawners")$column_role, "measurement")
  expect_null(validation_condition(root))

  # An entry without the key gets none, and the file keeps its bytes: the
  # space at its end is not what a rewrite would put there.
  descriptor <- file.path(root, "datapackage.json")
  cat(" \n", file = descriptor, append = TRUE)
  written <- readBin(descriptor, "raw", file.size(descriptor))
  set_sdp_column(root, "recruits", unit_label = "fish", quiet = TRUE)
  expect_identical(readBin(descriptor, "raw", file.size(descriptor)), written)
})

test_that("a setter passes over an entry that is not an object", {
  # A string where a resource or a field must be: no writer of this package
  # makes it, and the walk of the setter stopped on it. It stopped also on an
  # object whose `name` is an empty array, which is `{"name": []}` in the file.
  nameless <- list(name = list())
  root <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor$resources <- lapply(descriptor$resources, function(resource) {
      if (identical(resource$name, "stock_recruit")) {
        resource$schema$fields <- c(
          resource$schema$fields, list("not a field", nameless)
        )
      }
      resource
    })
    descriptor$resources <- c(
      list("not a resource", nameless), descriptor$resources
    )
    descriptor
  })
  cell <- function(field) {
    dictionary <- readr::read_csv(
      file.path(root, "metadata", "column_dictionary.csv"),
      col_types = readr::cols(.default = readr::col_character())
    )
    dictionary[[field]][dictionary$column_name == "recruits"]
  }
  # The entry of `recruits`, read past the two strings.
  entry <- function() {
    descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
    fields <- purrr::keep(descriptor$resources, is.list) |>
      purrr::detect(~ identical(.x$name, "stock_recruit")) |>
      purrr::pluck("schema", "fields")
    purrr::detect(purrr::keep(fields, is.list), ~ identical(.x$name, "recruits"))
  }

  # A key that no entry carries, then one the entry carries, then a mirrored one.
  expect_no_error(set_sdp_column(root, "recruits", unit_label = "kg", quiet = TRUE))
  expect_identical(cell("unit_label"), "kg")
  carry_recruits <- function(descriptor) {
    at <- which(purrr::map_lgl(descriptor$resources, is.list))
    descriptor$resources[at] <- lapply(descriptor$resources[at], function(resource) {
      if (identical(resource$name, "stock_recruit")) {
        fields <- resource$schema$fields
        named <- which(purrr::map_lgl(fields, is.list))
        fields[named] <- lapply(fields[named], function(field) {
          if (identical(field$name, "recruits")) field$unit_label <- "kg"
          field
        })
        resource$schema$fields <- fields
      }
      resource
    })
    descriptor
  }
  edit_descriptor_file(root, carry_recruits)
  expect_no_error(set_sdp_column(root, "recruits", unit_label = "fish", quiet = TRUE))
  expect_identical(cell("unit_label"), "fish")
  expect_identical(entry()$unit_label, "fish")
  expect_no_error(
    set_sdp_column(root, "recruits", column_label = "Adult recruits", quiet = TRUE)
  )
  expect_identical(cell("column_label"), "Adult recruits")
  expect_identical(entry()$title, "Adult recruits")

  # The two strings, and the two objects with no name, are still where they
  # were.
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(descriptor$resources[[1]], "not a resource")
  expect_identical(descriptor$resources[[2]], nameless)
  fields <- purrr::detect(
    purrr::keep(descriptor$resources, is.list),
    ~ identical(.x$name, "stock_recruit")
  )$schema$fields
  expect_true(any(purrr::map_lgl(fields, ~ identical(.x, "not a field"))))
  expect_true(any(purrr::map_lgl(fields, ~ identical(.x, nameless))))

  # An entry whose name is an array of one text is not passed over. A person
  # who saves the descriptor with `jsonlite::write_json()` and its defaults gets
  # `"name": ["recruits"]`. A setter has always found that entry, and one that
  # does not leaves the descriptor behind the dictionary, with no message.
  boxed <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor$resources <- lapply(descriptor$resources, function(resource) {
      if (identical(resource$name, "stock_recruit")) {
        resource$name <- list("stock_recruit")
        resource$schema$fields <- lapply(resource$schema$fields, function(field) {
          if (identical(field$name, "recruits")) {
            field$name <- list("recruits")
            field$unit_label <- "individual"
          }
          field
        })
      }
      resource
    })
    descriptor
  })
  # Found by the two arrays, so the file has them, before and after.
  boxed_entry <- function() {
    jsonlite::read_json(file.path(boxed, "datapackage.json"))$resources |>
      purrr::detect(~ identical(.x$name, list("stock_recruit"))) |>
      purrr::pluck("schema", "fields") |>
      purrr::detect(~ identical(.x$name, list("recruits")))
  }
  expect_identical(boxed_entry()$unit_label, "individual")
  set_sdp_column(boxed, "recruits", column_label = "Adult recruits", quiet = TRUE)
  expect_identical(boxed_entry()$title, "Adult recruits")
  set_sdp_column(boxed, "recruits", unit_label = "fish", quiet = TRUE)
  expect_identical(boxed_entry()$unit_label, "fish")

  # The reading itself, form by form: the first element as text, and no name
  # (`NA`) for a value on which the old reading stopped.
  read_as <- list(
    "\"recruits\"" = "recruits",
    "\" recruits\\n\"" = "recruits",
    "5" = "5",
    "true" = "TRUE",
    "null" = "",
    "\"\"" = "",
    "[\"recruits\"]" = "recruits",
    "[\"recruits\", \"x\"]" = "recruits",
    "[5]" = "5",
    "[null]" = "",
    "[[\"recruits\"]]" = "recruits",
    "{\"a\": \"recruits\"}" = "recruits",
    "[]" = NA_character_,
    "{}" = NA_character_,
    "[[]]" = NA_character_,
    "[{}]" = NA_character_,
    "[[\"a\", \"b\"]]" = NA_character_
  )
  # Where the helper stops, the answer is its message, which equals no name.
  # So the expectation of that form fails, with the form in `info`, and the
  # forms after it are still read.
  entry_name <- function(value) {
    tryCatch(
      .ms_descriptor_entry_name(value),
      error = function(error) paste("stopped:", conditionMessage(error))
    )
  }
  for (form in names(read_as)) {
    expect_identical(
      entry_name(jsonlite::fromJSON(form, simplifyVector = FALSE)),
      read_as[[form]],
      info = form
    )
  }
  # Half of a surrogate pair, which `"a\udc00b"` in the file becomes: the bytes
  # are not valid UTF-8, and `trimws()` stops on them.
  half_pair <- "a\xed\xb0\x80b"
  Encoding(half_pair) <- "UTF-8"
  expect_identical(entry_name(half_pair), NA_character_, info = "\"a\\udc00b\"")
  expect_identical(entry_name(list(half_pair)), NA_character_, info = "[\"a\\udc00b\"]")
})

test_that("a setter leaves a descriptor that is not an object as it is", {
  # A number, a text or a boolean where the object of the package must be: the
  # file parses, and it has no resource and no field entry to change.
  for (top_level in c("5", "\"a text\"", "true")) {
    root <- conforming_package()
    descriptor <- file.path(root, "datapackage.json")
    # The space is not in the form of the writer, so a rewrite changes the bytes.
    writeLines(paste0(top_level, " "), descriptor)
    written <- readBin(descriptor, "raw", file.size(descriptor))
    # The two columns that a field entry carries only where a person added
    # them, and one that every entry mirrors. With the last one the setter has
    # a change for the descriptor, so the bytes show whether it wrote the file.
    values <- list(
      unit_label = "kg", column_role = "attribute", column_label = "Adult recruits"
    )
    for (field in names(values)) {
      info <- paste(top_level, field)
      expect_no_error(
        do.call(
          set_sdp_column,
          c(list(root, "recruits", quiet = TRUE), values[field])
        )
      )
      dictionary <- readr::read_csv(
        file.path(root, "metadata", "column_dictionary.csv"),
        col_types = readr::cols(.default = readr::col_character())
      )
      expect_identical(
        dictionary[[field]][dictionary$column_name == "recruits"],
        values[[field]],
        info = info
      )
      expect_identical(
        readBin(descriptor, "raw", file.size(descriptor)), written,
        info = info
      )
    }

    # The row of `dataset.csv` is the same. Here the old patch did not stop: R
    # made a list of the value, with the warning "Coercing LHS to a list", and
    # the setter wrote the file back as an object with the old value under the
    # key "1".
    info <- paste(top_level, "title")
    expect_no_warning(
      expect_no_error(set_sdp_dataset(root, title = "A new title", quiet = TRUE))
    )
    dataset <- readr::read_csv(
      file.path(root, "metadata", "dataset.csv"),
      col_types = readr::cols(.default = readr::col_character())
    )
    expect_identical(dataset$title, "A new title", info = info)
    expect_identical(
      readBin(descriptor, "raw", file.size(descriptor)), written,
      info = info
    )
  }

  # The same for `resources`, and for the `fields` of the table, in a package
  # that is an object: a number, a text or a boolean there holds no entry. The
  # walk made an array of it, so `"resources": 1` came back as
  # `"resources": [1]`. `column_label` is a column that every entry mirrors, so
  # the setter writes the file again, and the file is the same: the writer of
  # this package wrote it before, too.
  for (place in c("resources", "fields")) {
    for (value in list(1L, "a text", TRUE)) {
      info <- paste(place, "=", format(value))
      root <- edit_descriptor_file(conforming_package(), function(descriptor) {
        if (identical(place, "resources")) {
          descriptor$resources <- value
          return(descriptor)
        }
        descriptor$resources <- lapply(descriptor$resources, function(resource) {
          if (identical(resource$name, "stock_recruit")) {
            resource$schema$fields <- value
          }
          resource
        })
        descriptor
      })
      descriptor <- file.path(root, "datapackage.json")
      written <- readBin(descriptor, "raw", file.size(descriptor))
      expect_no_error(
        set_sdp_column(root, "recruits", column_label = "Adult recruits", quiet = TRUE)
      )
      dictionary <- readr::read_csv(
        file.path(root, "metadata", "column_dictionary.csv"),
        col_types = readr::cols(.default = readr::col_character())
      )
      expect_identical(
        dictionary$column_label[dictionary$column_name == "recruits"],
        "Adult recruits",
        info = info
      )
      expect_identical(
        readBin(descriptor, "raw", file.size(descriptor)), written,
        info = info
      )
    }
  }
})

resource_paths <- function(root) {
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  vapply(descriptor$resources, function(resource) resource$path, character(1))
}

test_that("the rewrite a refusal asks for keeps the observation structures", {
  root <- conforming_package()
  declared <- resource_paths(root)
  structures <- read_sdp_observation_structures(root)
  rule_violations$datapackage_consistent_with_csv_metadata(root)
  expect_match(
    gsub("\\s+", " ", conditionMessage(validation_condition(root))),
    "`write_salmon_datapackage()`", fixed = TRUE
  )

  rewrite_edited_package(root)
  expect_no_warning(suppressMessages(
    validate_salmon_datapackage(root, require_iris = TRUE)
  ))
  expect_identical(resource_paths(root), declared)
  expect_identical(read_sdp_observation_structures(root), structures)
})

test_that("a rewrite declares the structure files that are there, whatever the descriptor said", {
  # A descriptor that lost them, which every rewrite produced before B-48.
  root <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor$resources <- Filter(
      function(resource) !startsWith(resource$path, "metadata/structure/"),
      descriptor$resources
    )
    descriptor$sdp$metadata$observationStructures <- NULL
    descriptor$sdp$metadata$observationComponents <- NULL
    descriptor
  })
  expect_match(conditionMessage(validation_condition(root)), "exactly one resource")
  rewrite_edited_package(root)
  expect_null(validation_condition(root))

  # One that cannot be read at all.
  writeLines("{not json", file.path(root, "datapackage.json"))
  rewrite_edited_package(root)
  expect_null(validation_condition(root))

  # And none where the files are gone.
  unlink(file.path(root, "metadata", "structure"), recursive = TRUE)
  rewrite_edited_package(root)
  expect_false(any(startsWith(resource_paths(root), "metadata/structure/")))
  expect_null(validation_condition(root))
})

write_back <- function(root) {
  package <- suppressMessages(read_salmon_datapackage(root))
  suppressMessages(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = root, overwrite = TRUE
  ))
}

test_that("two tables are not written to one file", {
  # A path outside data/ loses its folder, so both of these become data/sites.csv.
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(y2019 = data.frame(n = 1), y2020 = data.frame(n = 2)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  for (year in c("2019", "2020")) {
    dir.create(file.path(root, year))
    file.rename(
      file.path(root, "data", paste0("y", year, ".csv")), file.path(root, year, "sites.csv")
    )
  }
  edit_csv(root, "metadata/tables.csv", function(rows) {
    rows$file_name <- c("2019/sites.csv", "2020/sites.csv")
    rows
  })
  contents <- function() {
    files <- list.files(root, recursive = TRUE, all.files = TRUE)
    stats::setNames(lapply(file.path(root, files), readBin, "raw", 1e6), files)
  }
  before <- contents()
  expect_error(write_back(root), "\"y2019\" and \"y2020\" would both be written")
  expect_identical(contents(), before)

  # Nor where the two spell the path differently.
  package <- suppressMessages(read_salmon_datapackage(root))
  rewrite <- function(file_names, resources = package$resources) {
    package$tables$file_name <- file_names
    suppressMessages(write_salmon_datapackage(
      resources, package$dataset, package$tables, package$dictionary,
      codes = package$codes, path = root, overwrite = TRUE
    ))
  }
  expect_error(rewrite(c("data//sites.csv", "data/./sites.csv")), "would both be written")
  expect_identical(contents(), before)

  # Nothing is lost where the two hold the same data, or have a file each.
  rewrite(
    c("2019/sites.csv", "2020/sites.csv"),
    list(y2019 = package$resources$y2019, y2020 = package$resources$y2019)
  )
  expect_identical(readLines(file.path(root, "data", "sites.csv")), c("n", "1"))
  # Each of the two is compared with its own entry of the descriptor.
  descriptor_warning <- function() {
    said <- capture_warnings(suppressMessages(validate_salmon_datapackage(root)))
    grep("datapackage.json", said, value = TRUE)
  }
  expect_length(descriptor_warning(), 0L)
  # So the entry of a table that is gone from the CSVs has to be counted.
  for (name in c("tables", "column_dictionary")) {
    edit_csv(root, file.path("metadata", paste0(name, ".csv")), function(rows) {
      rows[rows$table_id != "y2019", ]
    })
  }
  expect_match(
    descriptor_warning(), "lists more tables at 'data/sites.csv' than", fixed = TRUE
  )

  rewrite(c("data/2019/sites.csv", "data/2020/sites.csv"))
  expect_identical(readLines(file.path(root, "data", "2020", "sites.csv")), c("n", "2"))
})

test_that("a table whose path is only spelled differently is not deleted", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    data.frame(n = 1), path = root, dataset_id = "d", table_id = "t", seed_semantics = FALSE
  )))
  package <- suppressMessages(read_salmon_datapackage(root))
  spellings <- c("data//t.csv", "data/t.csv", "././data/t.csv", "data/./t.csv", "data/t.csv")
  for (spelling in spellings) {
    package$tables$file_name <- spelling
    said <- capture_messages(write_salmon_datapackage(
      package$resources, package$dataset, package$tables, package$dictionary,
      path = root, overwrite = TRUE
    ))
    expect_false(any(grepl("Removed", said)), info = spelling)
    expect_identical(list.files(file.path(root, "data")), "t.csv", info = spelling)
  }
})

two_table_package <- function(root) {
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  package <- suppressMessages(read_salmon_datapackage(root))
  function(file_names, resources = package$resources, path = root, prune = FALSE,
           table_ids = package$tables$table_id) {
    package$tables <- package$tables[rep_len(1:2, length(table_ids)), ]
    package$tables$file_name <- file_names
    package$tables$table_id <- table_ids
    capture_messages(write_salmon_datapackage(
      resources, package$dataset, package$tables, package$dictionary,
      codes = package$codes, path = path, overwrite = TRUE, prune = prune
    ))
  }
}

# The ids and paths of the data tables in datapackage.json.
data_resources <- function(root) {
  resources <- jsonlite::read_json(file.path(root, "datapackage.json"))$resources
  paths <- stats::setNames(
    vapply(resources, `[[`, "", "path"), vapply(resources, `[[`, "", "name")
  )
  paths[startsWith(paths, "data/")]
}

ignores_case <- function(directory) {
  file.create(file.path(directory, "case"))
  file.exists(file.path(directory, "CASE"))
}

test_that("two paths are one file where the file system says so (B-484)", {
  root <- normalizePath(withr::local_tempdir(), winslash = "/")
  asked <- character()
  # The answer of a file system that ignores case, whatever this one does.
  ignoring <- function(file) {
    file <- gsub("\\", "/", file, fixed = TRUE)
    asked <<- c(asked, file)
    there <- list.files(root, recursive = TRUE, all.files = TRUE, full.names = TRUE)
    tolower(file) %in% tolower(there)
  }
  one_file <- function(first, second, exists = ignoring, path = root) {
    .ms_same_file(path, first, second, exists = exists)
  }

  expect_true(one_file("data/a.csv", "data/A.csv"))
  expect_true(one_file("data/X/a.csv", "data/x/a.csv"))
  expect_true(one_file("A.csv", "a.csv"))
  # It is asked inside the package, and leaves nothing there.
  expect_length(asked, 3L)
  expect_true(all(startsWith(asked, paste0(root, "/"))))
  expect_length(list.files(root, all.files = TRUE, no.. = TRUE), 0L)
  # It is asked only where it can matter. One accent can be stored in two ways.
  expect_true(one_file("data//a.csv", "./data/a.csv", exists = stop))
  expect_false(one_file("data/a.csv", "data/b.csv", exists = stop))
  expect_true(one_file("data/\u00e9.csv", "data/e\u0301.csv", exists = function(file) TRUE))
  # With no answer, nothing is lost on a guess.
  file.create(file.path(root, "file"))
  expect_true(one_file("a.csv", "A.csv", path = file.path(root, "file")))
})

test_that("a file system that ignores case does not lose a table (B-484)", {
  # As macOS and Windows are by default, and as the `macos` job of CI runs it.
  # Elsewhere the answer of the file system is replaced, so that the test says
  # something there too, and the two spellings stay two files.
  directory <- withr::local_tempdir()
  real <- ignores_case(directory)
  if (!real) {
    testthat::local_mocked_bindings(
      .ms_same_file = function(path, first, second) {
        tolower(.ms_one_spelling(first)) == tolower(.ms_one_spelling(second))
      }
    )
  }
  root <- file.path(directory, "package")
  rewrite <- two_table_package(root)

  said <- rewrite(c("data/A.csv", "data/b.csv"))
  expect_false(any(grepl("Removed", said)))
  expect_identical(readLines(file.path(root, "data", "A.csv")), c("n", "1"))
  if (real) {
    expect_setequal(list.files(file.path(root, "data")), c("A.csv", "b.csv"))
    expect_no_error(suppressWarnings(suppressMessages(validate_salmon_datapackage(root))))
    # A table with no data has no file to give another name to (B-492).
    rewrite(c("data/A.csv", "data/B.csv"), list(a = data.frame(n = 1)))
    listed <- read.csv(file.path(root, "metadata", "tables.csv"))$file_name
    expect_identical(listed, c("data/A.csv", "data/b.csv"))
  }

  before <- tools::md5sum(list.files(root, recursive = TRUE, full.names = TRUE))
  fresh <- file.path(directory, "fresh")
  for (path in c(root, fresh)) {
    expect_error(
      rewrite(c("data/x.csv", "2020/X.csv"), path = path),
      "takes .*data/x\\.csv.* and .*data/X\\.csv.* for one file"
    )
  }
  expect_identical(tools::md5sum(names(before)), before)
  expect_length(list.files(fresh, all.files = TRUE, no.. = TRUE), 0L)
  # Nothing is lost where the two hold the same data.
  same <- list(a = data.frame(n = 1), b = data.frame(n = 1))
  for (time in 1:2) rewrite(c("data/x.csv", "data/X.csv"), same)
  expect_identical(readLines(file.path(root, "data", "x.csv")), c("n", "1"))
})

test_that("a file system that respects case keeps two spellings apart (B-484)", {
  directory <- withr::local_tempdir()
  skip_if(ignores_case(directory), "this file system ignores case")
  root <- file.path(directory, "package")
  rewrite <- two_table_package(root)

  expect_match(rewrite(c("data/A.csv", "data/b.csv")), "Removed.*data/a\\.csv", all = FALSE)
  expect_setequal(list.files(file.path(root, "data")), c("A.csv", "b.csv"))
  rewrite(c("data/x.csv", "data/X.csv"))
  expect_identical(readLines(file.path(root, "data", "x.csv")), c("n", "1"))
  expect_identical(readLines(file.path(root, "data", "X.csv")), c("n", "2"))
  rewrite(c("data/x/s.csv", "data/X/s.csv"))
  expect_identical(readLines(file.path(root, "data", "x", "s.csv")), c("n", "1"))
  expect_identical(readLines(file.path(root, "data", "X", "s.csv")), c("n", "2"))
  # The question leaves nothing behind.
  expect_setequal(
    list.files(root, all.files = TRUE, no.. = TRUE),
    c(".sdp-package", "README-review.txt", "data", "datapackage.json", "metadata")
  )
})

test_that("a folder has one name on a file system that ignores case (B-495)", {
  # On Linux, `tables.csv` with the other name is a table that cannot be read.
  directory <- withr::local_tempdir()
  real <- ignores_case(directory)
  if (!real) {
    testthat::local_mocked_bindings(
      .ms_same_file = function(path, first, second) {
        tolower(.ms_one_spelling(first)) == tolower(.ms_one_spelling(second))
      }
    )
  }
  root <- file.path(directory, "package")
  rewrite <- two_table_package(root)
  expect_paths <- function(expected) {
    expect_identical(read.csv(file.path(root, "metadata", "tables.csv"))$file_name, expected)
    expect_identical(unname(data_resources(root)[c("a", "b")]), expected)
    on_disk <- list.files(file.path(root, "data"), recursive = TRUE)
    expect_setequal(file.path("data", on_disk), gsub("//", "/", expected, fixed = TRUE))
    expect_identical(readLines(file.path(root, expected[[1]])), c("n", "1"))
    expect_identical(readLines(file.path(root, expected[[2]])), c("n", "2"))
  }

  said <- rewrite(c("data/Sub/a.csv", "data/b.csv"))
  expect_false(any(grepl("file system", said)))
  # A new name for the folder of a table, and for a folder of another table.
  said <- rewrite(c("data/sub/a.csv", "data/b.csv"))
  expect_match(said, "takes .*data/sub/a\\.csv.* has .*data/Sub/a\\.csv", all = FALSE)
  expect_false(any(grepl("Removed", said)))
  expect_paths(c("data/Sub/a.csv", "data/b.csv"))
  rewrite(c("data/Sub/a.csv", "data//sub/New/b.csv"))
  expect_paths(c("data/Sub/a.csv", "data//Sub/New/b.csv"))
  # No data for one table, whose folder has the other name in `tables.csv`.
  if (real) {
    edit_csv(root, "metadata/tables.csv", function(rows) {
      rows$file_name[rows$table_id == "a"] <- "data/sub/a.csv"
      rows
    })
    said <- rewrite(c("data/sub/a.csv", "data/b.csv"), list(b = data.frame(n = 2)))
    expect_match(said, "tables\\.csv.* has .*data/Sub/a\\.csv", all = FALSE)
    expect_paths(c("data/Sub/a.csv", "data/b.csv"))
  }
  # Two tables in one file: the message has the names that the caller gave.
  expect_error(
    rewrite(c("data/sub/x.csv", "data/Sub/x.csv")),
    "takes .*data/sub/x\\.csv.* and .*data/Sub/x\\.csv.* for one file"
  )
  # Two names in one call, with nothing on disk. `prune` leaves no old folder.
  said <- rewrite(c("data/sub/x/a.csv", "data/SUB/X/b.csv"), prune = TRUE)
  expect_match(said, "has .*data/sub/x/b\\.csv", all = FALSE)
  expect_paths(c("data/sub/x/a.csv", "data/sub/x/b.csv"))
  # A table that has no data and no file yet, with and without `prune`.
  for (prune in c(TRUE, FALSE)) {
    rewrite(c("data/sub/a.csv", "data/SUB/b.csv"), list(a = data.frame(n = 1)), prune = prune)
    expect_identical(
      read.csv(file.path(root, "metadata", "tables.csv"))$file_name,
      c("data/sub/a.csv", "data/sub/b.csv")
    )
  }
  # `data` keeps its name in `tables.csv`, because the readers use it.
  if (real) {
    file.rename(file.path(root, "data"), file.path(root, "DATA"))
    rewrite(c("data/sub/a.csv", "data/b.csv"))
    expect_identical(unname(data_resources(root)[c("a", "b")]), c("data/sub/a.csv", "data/b.csv"))
  }
})

test_that("a file whose name is not text does not stop the writer", {
  skip_on_os(c("mac", "windows"))
  skip_if_not(l10n_info()[["UTF-8"]])
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  # As an old ZIP file from Windows can hold.
  file.create(file.path(root, "data", rawToChar(as.raw(c(0x63, 0xe9)))))
  expect_no_warning(rewrite(c("data/Sub/a.csv", "data/b.csv")))
  expect_identical(readLines(file.path(root, "data", "Sub", "a.csv")), c("n", "1"))
})

everything_in <- function(root) {
  paths <- list.files(root, recursive = TRUE, all.files = TRUE, include.dirs = TRUE)
  files <- file.path(root, paths)
  hashes <- rep("folder", length(paths))
  hashes[!dir.exists(files)] <- tools::md5sum(files[!dir.exists(files)])
  stats::setNames(hashes, paths)
}

test_that("a full disk changes nothing, with and without prune (B-494)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  before <- everything_in(root)
  # On a full disk, `writeBin()` writes a part of the file and gives a warning.
  write <- writeBin
  testthat::local_mocked_bindings(
    writeBin = function(object, con, ...) {
      if (is.character(con)) {
        write(utils::head(object, 1), con, ...)
        warning("problem writing to connection")
      } else {
        write(object, con, ...)
      }
    },
    .package = "base"
  )
  for (prune in c(FALSE, TRUE)) {
    expect_error(
      suppressWarnings(rewrite(c("data/new.csv", "data/b.csv"), prune = prune)),
      "disk may be full"
    )
    expect_identical(everything_in(root), before)
  }
  # The other functions that put a new file in the place of an old one.
  for (replace in list(
    .ms_knb_atomic_write_raw, .ms_sssom_atomic_write, .ms_sdp_decomposition_atomic_write,
    .ms_sdp_reproducibility_atomic_write
  )) {
    expect_error(
      suppressWarnings(replace(charToRaw("new"), file.path(root, "data", "a.csv"))),
      "disk may be full"
    )
    expect_identical(everything_in(root), before)
  }
})

test_that("text that is marked as latin1 stays in its row (B-494)", {
  # With more than one thread, `readr::write_csv()` gives some rows the text of
  # other rows, or stops R, and not in each call.
  withr::local_envvar(VROOM_THREADS = "8")
  latin1 <- function(text) iconv(text, "UTF-8", "latin1")
  river <- paste("Rivi\u00e8re", 1:500)
  rows <- data.frame(1:500, latin1(river), factor(latin1(river)))
  names(rows) <- c(latin1("num\u00e9ro"), "text", "level")
  expect_identical(unique(Encoding(c(names(rows)[[1]], rows$text))), "latin1")
  lines <- c("num\u00e9ro,text,level", paste(1:500, river, river, sep = ","))
  expected <- charToRaw(enc2utf8(paste0(paste(lines, collapse = "\n"), "\n")))
  same <- replicate(30, identical(.ms_sdp_extension_csv_bytes(rows), expected))
  expect_true(all(same))
})

test_that("a file is written by a function that checks it (B-494)", {
  # `.ms_write_bytes()` stops on a full disk, and `.ms_sdp_extension_csv_bytes()`
  # keeps the text of each row. The others write markers of the ontology cache,
  # and dates, which have no accents.
  allowed <- list(
    writeBin = c(
      ".ms_write_bytes", ".ms_ontology_cache_invalidate", ".ms_ontology_store_validator",
      ".ms_materialize_release"
    ),
    write_csv = ".ms_sdp_extension_csv_bytes",
    format_csv = ".ms_readr_instant_character"
  )
  functions <- Filter(is.function, as.list(asNamespace("metasalmon"), all.names = TRUE))
  for (writer in names(allowed)) {
    uses <- Filter(function(code) writer %in% all.names(body(code)), functions)
    expect_setequal(names(uses), allowed[[writer]])
  }
})

test_that("what the writer renders does not go through a temporary file (B-494)", {
  # On a full disk such a file is cut short, and `write_csv()` does not say so.
  rows <- tibble::tibble(a = c("x,y", "caf\u00e9", NA), b = c(1 / 3, 1e5, NA))
  rendered <- testthat::with_mocked_bindings(
    list(
      .ms_sdp_extension_csv_bytes(rows),
      .ms_datapackage_json_bytes(list(a = 1)),
      .ms_sdp_extension_text_bytes(c("a", "b")),
      .ms_knb_xml_bytes(xml2::read_xml("<a><b/></a>"))
    ),
    tempfile = function(...) stop("a temporary file"),
    .package = "base"
  )
  expect_identical(
    lapply(rendered, function(bytes) enc2utf8(rawToChar(bytes))),
    list(
      "a,b\n\"x,y\",0.3333333333333333\ncaf\u00e9,100000\n,\n", "{\n  \"a\": 1\n}\n", "a\nb\n",
      "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<a>\n  <b/>\n</a>\n"
    )
  )
  dataset <- tibble::tibble(dataset_id = "d", title = "Caf\u00e9", description = "x")
  file <- withr::local_tempfile()
  edh_build_hnap_xml(dataset, output_path = file, date_stamp = as.Date("2026-01-01"))
  bytes <- testthat::with_mocked_bindings(
    .ms_edh_hnap_xml_bytes(dataset, date_stamp = as.Date("2026-01-01")),
    tempfile = function(...) stop("a temporary file"),
    .package = "base"
  )
  expect_identical(bytes, readBin(file, "raw", file.size(file)))
})

test_that("prune = TRUE changes nothing when the new files cannot be installed (B-494)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  dir.create(file.path(root, "notes"))
  writeLines("the person's own file", file.path(root, "notes", "mine.txt"))
  everything <- function() everything_in(root)
  before <- everything()

  # A file and a folder of one name, and a name that is too long for the disk.
  for (path in c("data/b.csv/a.csv", paste0("data/", strrep("a", 300), ".csv"))) {
    expect_error(
      suppressWarnings(rewrite(c(path, "data/b.csv"), prune = TRUE)), "could not be written"
    )
    expect_identical(everything(), before)
  }

  # A move that fails, whichever it is. A program on Windows can hold a file open.
  moves <- 0L
  fails <- function(move) FALSE
  vanishes <- function(move) FALSE
  move_entry <- .ms_move_entry
  testthat::local_mocked_bindings(
    .ms_move_entry = function(entry, from, to) {
      moves <<- moves + 1L
      if (vanishes(moves)) unlink(file.path(from, entry), recursive = TRUE)
      if (fails(moves)) "It is in use." else move_entry(entry, from, to)
    }
  )
  rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE)
  expect_false(dir.exists(file.path(root, "notes")))
  expect_false(any(grepl("sdp-prune", names(everything()))))
  # Six entries have moved out and four have moved in. Now it is four and four.
  expect_identical(moves, 10L)
  before <- everything()
  for (failing in 1:8) {
    moves <- 0L
    fails <- function(move) move == failing
    expect_error(
      rewrite(c("data/new.csv", "data/b.csv"), prune = TRUE), "deleted nothing.*It is in use",
      info = paste("move", failing)
    )
    expect_identical(everything(), before, info = paste("move", failing))
  }
  # If the old files cannot move back either, the message says where they are.
  moves <- 0L
  fails <- function(move) move > 4L
  expect_warning(
    expect_error(rewrite(c("data/new.csv", "data/b.csv"), prune = TRUE), "deleted nothing"),
    "are in .*sdp-prune-.*old"
  )
  now <- everything()
  old <- grepl("^\\.sdp-prune-[^/]*/old/", names(now))
  expect_identical(
    stats::setNames(now[old], sub("^[^/]*/old/", "", names(now)[old])), before
  )

  # An entry that is gone when it must move: an old one is no loss, a new one is.
  unlink(root, recursive = TRUE)
  rewrite <- two_table_package(root)
  before <- everything()
  fails <- function(move) FALSE
  vanishes <- function(move) move == 6L
  moves <- 0L
  expect_error(rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE), "deleted nothing")
  expect_identical(everything(), before)
  vanishes <- function(move) move == 1L
  moves <- 0L
  expect_no_error(rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE))
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "1"))

  # The old files that cannot be deleted are named, and the new package is in place.
  vanishes <- function(move) FALSE
  before <- everything()
  remove <- .ms_unlink
  keeps <- TRUE
  testthat::local_mocked_bindings(
    .ms_unlink = function(x, ...) if (!keeps || !any(grepl("sdp-prune", x))) remove(x, ...)
  )
  expect_warning(
    rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE), "Could not delete the folder"
  )
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "1"))
  keeps <- FALSE
  rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE)
  expect_identical(everything(), before)
})

test_that("prune = TRUE works from a folder inside the package (B-494)", {
  skip_on_os("windows")
  # That folder moves with the old package, and a relative path moves with it.
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  dir.create(file.path(root, "scripts"))
  withr::with_dir(file.path(root, "scripts"), {
    rewrite(c("data/new.csv", "data/b.csv"), path = "../../package", prune = TRUE)
  })
  expect_setequal(
    list.files(root, all.files = TRUE, no.. = TRUE),
    c(".sdp-package", "data", "datapackage.json", "metadata")
  )
  expect_identical(readLines(file.path(root, "data", "new.csv")), c("n", "1"))
  # A path that is still right comes back as it was given.
  package <- suppressMessages(read_salmon_datapackage(root))
  returned <- withr::with_dir(dirname(root), suppressMessages(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary, package$codes,
    path = "package", overwrite = TRUE, prune = TRUE
  )))
  expect_identical(returned, "package")
  # `create_sdp()` writes its own files after the swap.
  dir.create(file.path(root, "scripts"))
  withr::with_dir(file.path(root, "scripts"), {
    suppressMessages(suppressWarnings(create_sdp(
      list(a = data.frame(n = 1)), path = "../../package", dataset_id = "d",
      seed_semantics = FALSE, overwrite = TRUE, prune = TRUE
    )))
  })
  expect_setequal(
    list.files(root, all.files = TRUE, no.. = TRUE),
    c(".sdp-package", "README-review.txt", "data", "datapackage.json", "metadata")
  )
})

test_that("prune = TRUE deletes a read-only folder, and not what a link points to (B-494)", {
  skip_on_os("windows")
  directory <- withr::local_tempdir()
  root <- file.path(directory, "package")
  rewrite <- two_table_package(root)
  outside <- file.path(directory, c("folder", "file", "other"))
  dir.create(outside[[1]])
  for (file in c(file.path(outside[[1]], "mine.txt"), outside[2:3])) writeLines("mine", file)
  Sys.chmod(outside, c("0750", "0640", "0440"), use_umask = FALSE)
  for (mode in c("0555", "0000")) {
    inner <- file.path(root, "notes", "inner")
    dir.create(inner, recursive = TRUE)
    for (folder in c(root, inner)) {
      file.symlink(outside[1:2], file.path(folder, c("folder", "file")))
      file.link(outside[[3]], file.path(folder, "other"))
    }
    Sys.chmod(inner, mode)
    rewrite(c("data/a.csv", "data/b.csv"), prune = TRUE)
    expect_setequal(
      list.files(root, all.files = TRUE, no.. = TRUE),
      c(".sdp-package", "data", "datapackage.json", "metadata")
    )
    expect_identical(format(file.mode(outside)), c("750", "640", "440"))
    expect_identical(readLines(file.path(outside[[1]], "mine.txt")), "mine")
  }
})

test_that("prune = TRUE in a folder that is read-only says why it stops (B-494)", {
  skip_on_os("windows")
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  before <- everything_in(root)
  Sys.chmod(root, "0555")
  withr::defer(Sys.chmod(root, "0755"))
  skip_if(file.access(root, 2) == 0, "this user can write to each folder")
  error <- expect_error(rewrite(c("data/new.csv", "data/b.csv"), prune = TRUE), "deleted nothing")
  expect_match(conditionMessage(error$parent), "Permission denied")
  expect_identical(everything_in(root), before)
})

test_that("prune = TRUE names an old entry that cannot move when its name is not valid text", {
  # A file name is bytes. cli stopped on one that is not valid UTF-8, with
  # "input string 1 is invalid UTF-8" in place of this message.
  # Windows holds file names as UTF-16, and the file system of macOS refuses a
  # name that is not valid UTF-8, so neither can hold such a file. This skip and
  # the ones below can go when the system or the session that they name can hold
  # the file, or cannot write to the folder.
  skip_on_os(c("windows", "mac"))
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  held <- file.path(root, "bad\xff")
  skip_if_not(
    suppressWarnings(dir.create(held)),
    "this file system refuses a name that is not valid UTF-8"
  )
  writeLines("mine", file.path(held, "mine.txt"))
  # A folder that its owner cannot write to cannot move to another folder.
  Sys.chmod(held, "0555")
  withr::defer(Sys.chmod(held, "0755"))
  skip_if(file.access(held, 2) == 0, "this user can write to each folder")
  before <- everything_in(root)

  error <- expect_error(
    rewrite(c("data/new.csv", "data/b.csv"), prune = TRUE),
    "deleted nothing"
  )
  message <- cli::ansi_strip(conditionMessage(error))
  expect_match(message, "Could not move 'bad<ff>'", fixed = TRUE)
  # The reason R gives names the same file, and is shown too.
  expect_match(message, "Permission denied", fixed = TRUE)
  expect_identical(everything_in(root), before)

  # A name with an accent is shown as it is.
  Sys.chmod(held, "0755")
  unlink(held, recursive = TRUE)
  held <- file.path(root, "caf\u00e9")
  skip_if_not(l10n_info()[["UTF-8"]], "this session cannot name a file with an accent")
  dir.create(held)
  Sys.chmod(held, "0555")
  withr::defer(Sys.chmod(held, "0755"))
  error <- expect_error(
    rewrite(c("data/new.csv", "data/b.csv"), prune = TRUE),
    "deleted nothing"
  )
  expect_match(
    cli::ansi_strip(conditionMessage(error)),
    "Could not move 'caf\u00e9'",
    fixed = TRUE
  )
})

test_that("prune = TRUE puts a table where a folder was, and the reverse (B-494)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  for (paths in list(c("data/x/a.csv", "data/b.csv"), c("data/x", "data/b.csv/b.csv"))) {
    rewrite(paths, prune = TRUE)
    expect_setequal(
      list.files(root, recursive = TRUE, all.files = TRUE),
      c(".sdp-package", "datapackage.json", paths, file.path(
        "metadata", c("dataset.csv", "tables.csv", "column_dictionary.csv", "codes.csv")
      ))
    )
    expect_identical(readLines(file.path(root, paths[[1]])), c("n", "1"))
  }
})

test_that("a path that the writer refuses stays as it is where the table has no data (B-495)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  there <- list.files(root, all.files = TRUE)
  paths <- c("data/a.csv", "data/b.csv", "../Other/b.csv", "../OTHER/b.csv", "data/x/", NA)
  for (prune in c(FALSE, TRUE)) {
    rewrite(paths, table_ids = letters[1:6], prune = prune)
    listed <- read.csv(file.path(root, "metadata", "tables.csv"), na.strings = "")$file_name
    expect_identical(listed, paths)
    expect_true(all(list.files(root, all.files = TRUE) %in% there))
  }
})

test_that("a table that moves into data/ does not replace a file that no table lists (B-485)", {
  directory <- withr::local_tempdir()
  root <- file.path(directory, "package")
  rewrite <- two_table_package(root)
  own <- file.path(root, "data", "own.csv")
  writeLines("the person's own file", own)
  before <- tools::md5sum(list.files(root, recursive = TRUE, full.names = TRUE))

  for (given in c("raw/own.csv", "own.csv", "raw//own.csv")) {
    expect_error(
      rewrite(c(given, "data/b.csv")),
      "\"a\" would be written to .*data/own\\.csv.* does not list", info = given
    )
  }
  now <- list.files(root, recursive = TRUE, full.names = TRUE)
  expect_identical(tools::md5sum(now), before)

  # Nor is it a loss where tables.csv gives the table's file without `data/`.
  changed <- list(a = data.frame(n = 3), b = data.frame(n = 2))
  edit_csv(root, "metadata/tables.csv", function(rows) {
    rows$file_name[rows$table_id == "a"] <- "a.csv"
    rows
  })
  expect_no_error(rewrite(c("a.csv", "data/b.csv"), changed))
  # A free path, the table's own file, and the file of another table are no loss.
  rewrite(c("raw/a.csv", "data/b.csv"))
  rewrite(c("raw/b.csv", "raw/a.csv"))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "1"))
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "2"))
  expect_identical(readLines(own), "the person's own file")
  # The caller names the file, or asks for the deletion.
  for (given in c("data/own.csv", "./data/own.csv")) {
    rewrite(c("data/a.csv", "data/b.csv"))
    writeLines("the person's own file", own)
    rewrite(c(given, "data/b.csv"))
    expect_identical(readLines(own), c("n", "1"), info = given)
  }
  # `data\own.csv` names the file only where a backslash is a separator, and
  # the file system says whether it is (B-588).
  rewrite(c("data/a.csv", "data/b.csv"))
  writeLines("the person's own file", own)
  if (file.exists(file.path(root, "data\\own.csv"))) {
    rewrite(c("data\\own.csv", "data/b.csv"))
    expect_identical(readLines(own), c("n", "1"))
  } else {
    expect_error(
      rewrite(c("data\\own.csv", "data/b.csv")),
      "which is not the path of that file on this system"
    )
    expect_identical(readLines(own), "the person's own file")
  }
  writeLines("the person's own file", file.path(root, "data", "more.csv"))
  rewrite(c("raw/more.csv", "data/b.csv"), prune = TRUE)
  expect_identical(readLines(file.path(root, "data", "more.csv")), c("n", "1"))
})

test_that("a table read from outside data/ does not replace the person's file (B-485)", {
  # `folder` is where tables.csv on disk says that the table is.
  for (folder in c("raw/", "")) {
    root <- file.path(withr::local_tempdir(), "package")
    rewrite <- two_table_package(root)
    listed <- file.path(root, paste0(folder, "a.csv"))
    dir.create(dirname(listed), showWarnings = FALSE)
    file.rename(file.path(root, "data", "a.csv"), listed)
    edit_csv(root, "metadata/tables.csv", function(rows) {
      rows$file_name[rows$table_id == "a"] <- paste0(folder, "a.csv")
      rows
    })
    own <- file.path(root, "data", "a.csv")
    writeLines("the person's own file", own)

    # Read and written back, and with no path at all.
    expect_error(write_back(root), "would replace a file that is there", info = folder)
    expect_error(rewrite(c(NA, "data/b.csv")), "would replace a file that is there", info = folder)
    expect_identical(readLines(own), "the person's own file", info = folder)
    expect_identical(readLines(listed), c("n", "1"), info = folder)
    # A copy that already holds the same bytes is no loss.
    file.copy(listed, own, overwrite = TRUE)
    expect_no_error(write_back(root))
    expect_identical(readLines(own), c("n", "1"), info = folder)
  }

  # A tables.csv saved with semicolons has rows and no `file_name` column.
  # The reader stops for it, and the message says so (B-651).
  tables <- file.path(root, "metadata", "tables.csv")
  writeLines(gsub(",", ";", readLines(tables)), tables)
  stopped <- tryCatch(
    rewrite(c("raw/a.csv", "data/b.csv"), list(a = data.frame(n = 9), b = data.frame(n = 2))),
    error = function(error) conditionMessage(error)
  )
  expect_match(stopped, "would replace a file that is there", fixed = TRUE)
  expect_match(stopped, "has no file_name column", fixed = TRUE)
})

test_that("an old file that cannot be removed is named, and not called removed", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  rewrite(c("data/old/a.csv", "data/b.csv"))
  # In place of a folder that this user cannot change, which Windows and an
  # administrator do not have.
  delete <- .ms_unlink
  testthat::local_mocked_bindings(
    .ms_unlink = function(paths, ...) delete(paths[!endsWith(paths, "data/old/a.csv")], ...)
  )

  expect_warning(
    said <- rewrite(c("data/a.csv", "data/b.csv")), "could not be removed: .*data/old/a\\.csv"
  )
  expect_false(any(grepl("Removed", said)))
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "1"))
})

test_that("a file_name that names a folder is refused before anything changes (B-486)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  before <- tools::md5sum(list.files(root, recursive = TRUE, full.names = TRUE))

  for (given in c("data/a/", "raw/a/", "data/", "data/.", "raw/a/.", ".")) {
    for (prune in c(FALSE, TRUE)) {
      expect_error(
        rewrite(c(given, "data/b.csv"), prune = prune), "must name a file", info = given
      )
    }
  }
  now <- list.files(root, recursive = TRUE, full.names = TRUE)
  expect_identical(tools::md5sum(now), before)

  # A path that is refused, in the package on disk, does not hide the other tables.
  for (refused in c("data/a/", "../a.csv", "/a.csv")) {
    rewrite(c("data/a.csv", "data/b.csv"))
    edit_csv(root, "metadata/tables.csv", function(rows) {
      rows$file_name[rows$table_id == "a"] <- refused
      rows
    })
    said <- rewrite(c("data/a.csv", "data/c.csv"))
    expect_match(said, "Removed.*data/b\\.csv", all = FALSE, info = refused)
  }
})

test_that("a space around an id of the dictionary does not lose the columns (B-487)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    data.frame(n = 1), path = root, dataset_id = "d", table_id = "t", seed_semantics = FALSE
  )))
  package <- suppressMessages(read_salmon_datapackage(root))
  fields <- function(id = NULL, value = NULL, everywhere = FALSE) {
    if (!is.null(id)) package$dictionary[[id]] <- value
    if (everywhere) {
      for (frame in c("dataset", "tables")) {
        if (id %in% names(package[[frame]])) package[[frame]][[id]] <- value
      }
      if (id == "table_id") names(package$resources) <- value
    }
    suppressMessages(write_salmon_datapackage(
      package$resources, package$dataset, package$tables, package$dictionary,
      path = root, overwrite = TRUE
    ))
    resources <- jsonlite::read_json(file.path(root, "datapackage.json"))$resources
    resources[[which(trimws(vapply(resources, `[[`, "", "name")) == "t")]]$schema$fields
  }
  expected <- fields()
  expect_length(expected, 1L)
  for (space in c("%s ", " %s", "\t%s ")) {
    for (everywhere in c(FALSE, TRUE)) {
      expect_identical(fields("table_id", sprintf(space, "t"), everywhere), expected, info = space)
      expect_identical(fields("dataset_id", sprintf(space, "d"), everywhere), expected, info = space)
    }
  }
})

test_that("a bracket in a path does not delete the files of another one (B-490)", {
  directory <- withr::local_tempdir()
  root <- file.path(directory, "package[1]")
  rewrite <- two_table_package(root)
  # `package[1]`, read as a wildcard, is `package1`.
  beside <- file.path(directory, "package1")
  two_table_package(beside)
  before <- tools::md5sum(list.files(beside, recursive = TRUE, full.names = TRUE))
  files <- function() list.files(file.path(root, "data"))

  rewrite(c("data/c.csv", "data/b.csv"))
  expect_setequal(files(), c("b.csv", "c.csv"))
  rewrite(c("data/catch[1].csv", "data/b.csv"), prune = TRUE)
  expect_setequal(files(), c("b.csv", "catch[1].csv"))
  now <- list.files(beside, recursive = TRUE, full.names = TRUE)
  expect_identical(tools::md5sum(now), before)

  rewrite(c("data/catch1.csv", "data/b.csv"))
  expect_setequal(files(), c("b.csv", "catch1.csv"))

  # Nor does a write that fails and is undone.
  paths <- file.path(root, "data", c("b.csv", "catch1.csv"))
  writes <- stats::setNames(list(charToRaw("new"), charToRaw("new")), paths)
  expect_error(.ms_sdp_extension_atomic_write_set(writes, validate = function(...) stop("no")), "no")
  now <- list.files(beside, recursive = TRUE, full.names = TRUE)
  expect_identical(tools::md5sum(now), before)
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
})

test_that("a table that the call lists and has no data for keeps its file (B-492)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  paths <- c("data/a.csv", "data/b.csv")
  a <- data.frame(n = 3)
  b_is_kept <- function(said) {
    expect_false(any(grepl("Removed", said)))
    expect_match(said, "no data for table .*data/b\\.csv", all = FALSE)
    expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "3"))
    expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
    # The package still describes it.
    resources <- jsonlite::read_json(file.path(root, "datapackage.json"))$resources
    entry <- resources[[length(resources)]]
    expect_identical(entry[c("name", "path")], list(name = "b", path = "data/b.csv"))
    expect_length(entry$schema$fields, 1L)
  }

  b_is_kept(rewrite(paths, list(a = a)))
  # With no path given, the path is the one on disk.
  b_is_kept(rewrite(c("data/a.csv", NA), list(a = a)))
  # A space in the name of the resource, or in the id of the table, is why the two
  # do not match.
  both <- list(a = a, "b " = data.frame(n = 4))
  expect_warning(said <- rewrite(paths, both), "No table metadata found")
  b_is_kept(said)
  for (path in c("data/b.csv", NA)) {
    b_is_kept(rewrite(c("data/a.csv", path), list(a = a), table_ids = c("a", "b ")))
  }

  # Another spelling of the path is no other path, and a factor is text.
  b_is_kept(rewrite(factor(c("data/a.csv", "./data//b.csv")), list(a = a)))
  # R spells the number 200000 as 2e+05, and tables.csv has 200000. A table with no
  # id at all keeps its file too.
  for (ids in list(c(1e5, 2e5), c("a", NA))) {
    names <- as.character(ids)
    names[is.na(names)] <- "none"
    rewrite(paths, stats::setNames(list(a, data.frame(n = 2)), names), table_ids = names)
    edit_csv(root, "metadata/tables.csv", function(rows) {
      rows$table_id <- ifelse(is.na(ids), "", format(ids, scientific = FALSE))
      rows
    })
    only_a <- stats::setNames(list(a), names[[1]])
    said <- rewrite(c("data/a.csv", NA), only_a, table_ids = ids)
    expect_false(any(grepl("Removed", said)), info = names[[2]])
    expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"), info = names[[2]])
  }
  rewrite(paths)

  # A table that is no longer listed loses its file, and so does each with `prune`.
  expect_match(rewrite(c("data/a.csv", "data/c.csv")), "Removed.*data/b\\.csv", all = FALSE)
  rewrite(paths)
  rewrite(c("data/b.csv", "data/b.csv"), list(a = a), prune = TRUE)
  expect_identical(list.files(file.path(root, "data")), "b.csv")
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "3"))
})

test_that("a table with no data does not lose its file to another path or table (B-492)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  a <- list(a = data.frame(n = 3))
  stops <- function(file_names, message, table_ids = c("a", "b")) {
    files <- function() list.files(root, recursive = TRUE, full.names = TRUE)
    before <- tools::md5sum(files())
    expect_error(rewrite(file_names, a, table_ids = table_ids), message)
    expect_identical(tools::md5sum(files()), before)
  }

  # Another table is not written over it, but the same data is no loss.
  for (given in c("data/b.csv", "raw/b.csv")) {
    stops(c(given, "data/b.csv"), "is the file of table \"b\"")
    stops(c(given, NA), "is the file of table \"b\"")
  }
  expect_no_error(rewrite(c("data/b.csv", "data/b.csv"), list(a = data.frame(n = 2))))
  rewrite(c("data/a.csv", "data/b.csv"))
  # The file at its new path can hold the rows of another table, as `data/a.csv` does.
  for (given in c("data/a.csv", "data/moved.csv", "../b.csv")) {
    stops(c("data/c.csv", given), "so its .*file_name.* cannot change from .*data/b\\.csv")
  }
  # A table that has another id now is not another table.
  rewrite(c("data/a.csv", "data/b.csv"), a, table_ids = c("a", "renamed"))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
  stops(c("data/c.csv", "data/a.csv"), "has the data of table \"a\"", c("a", "new"))

  # The same where tables.csv gives its file without `data/`.
  rewrite(c("data/a.csv", "data/b.csv"))
  edit_csv(root, "metadata/tables.csv", function(rows) {
    rows$file_name[rows$table_id == "b"] <- "b.csv"
    rows
  })
  stops(c("raw/b.csv", "b.csv"), "is the file of table \"b\"")
  rewrite(c("data/a.csv", "b.csv"), a)
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
  expect_null(suppressMessages(validation_condition(root, require_iris = FALSE)))
})

test_that("the path of a table with no data can change where the file is not its own (B-492)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  changed <- list(a = data.frame(n = 3))
  listed <- function() {
    list(
      paths = unname(read.csv(file.path(root, "metadata", "tables.csv"))$file_name),
      described = vapply(
        jsonlite::read_json(file.path(root, "datapackage.json"))$resources, `[[`, "", "name"
      )
    )
  }
  # Both tables at one path: the file is that of `a`, which has the data.
  start <- function(b) {
    rewrite(c("data/a.csv", "data/b.csv"))
    unlink(file.path(root, "data", "b.csv"))
    edit_csv(root, "metadata/tables.csv", function(rows) {
      rows$file_name[rows$table_id == "b"] <- b
      rows
    })
  }
  # `a.csv` has no file either, and the one at `data/a.csv` is listed for `a`. A
  # folder is not the file of a table.
  dir.create(file.path(root, "data", "folder"))
  for (b in c("data/a.csv", "a.csv", "data/folder")) {
    start(b)
    said <- rewrite(c("data/a.csv", b), changed)
    expect_false(any(grepl("stays as before", said)), info = b)
    expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "3"), info = b)
    expect_identical(listed()$paths, c("data/a.csv", b), info = b)
    # So validation still reports that `b` has no file of its own.
    expect_false("b" %in% listed()$described, info = b)
    expect_no_error(rewrite(c("data/a.csv", "data/b.csv"), changed))
    expect_identical(listed()$paths, c("data/a.csv", "data/b.csv"), info = b)
  }
  # A new table at the path of a table that stays there does not take its file.
  rewrite(c("data/a.csv", "data/b.csv"))
  rewrite(c("data/b.csv", "data/b.csv"), list(new = data.frame(n = 2)), table_ids = c("new", "b"))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
  expect_true("b" %in% listed()$described)
  # Three tables at one path, and one of them moves away: the others can stay there.
  tables <- tibble::tibble(
    table_id = c("a", "b", "c"), file_name = c("data/b.csv", "data/b.csv", "data/c.csv")
  )
  on_disk <- c(a = "data/b.csv", b = "data/b.csv", c = "data/b.csv")
  expect_identical(.ms_kept_file(root, tables, 1L, on_disk), "data/b.csv")
})

test_that("a file that two tables share is not lost where neither has data (B-492)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  same <- list(a = data.frame(n = 1), b = data.frame(n = 1))
  shared <- file.path(root, "data", "a.csv")
  new <- list(c = data.frame(n = 5))
  for (path in c("data/a.csv", NA)) {
    rewrite(c("data/a.csv", "data/a.csv"), same)
    said <- rewrite(c(path, path, "data/c.csv"), new, table_ids = c("a", "b", "c"))
    expect_false(any(grepl("Removed", said)), info = path)
    expect_identical(readLines(shared), c("n", "1"), info = path)
    expect_identical(
      data_resources(root)[c("a", "b", "c")],
      c(a = "data/a.csv", b = "data/a.csv", c = "data/c.csv")
    )
  }
  # One moves away with its data, and the file is then that of the other.
  rewrite(c("data/a.csv", "data/a.csv"), same)
  rewrite(c("data/moved.csv", "data/a.csv"), list(a = data.frame(n = 3)))
  expect_identical(readLines(shared), c("n", "1"))
  # One id with two files, which validation refuses, loses neither.
  rewrite(c("data/a.csv", "data/b.csv"))
  edit_csv(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- "b"
    rows
  })
  rewrite(c(NA, NA, "data/c.csv"), new, table_ids = c("b", "b", "c"))
  expect_setequal(list.files(file.path(root, "data")), c("a.csv", "b.csv", "c.csv"))
})

test_that("a new id for a table with no data does not delete its rows (B-492)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  a <- list(a = data.frame(n = 3))
  old_id <- c(a, list(b = data.frame(n = 4)))
  before <- tools::md5sum(list.files(root, recursive = TRUE, full.names = TRUE))
  for (path in c("data/new.csv", NA)) {
    for (resources in list(a, old_id)) {
      expect_error(
        suppressWarnings(rewrite(c("data/a.csv", path), resources, table_ids = c("a", "new"))),
        "no file for the new table .*new.* would delete .*data/b\\.csv.*, the file of table .*b"
      )
    }
  }
  expect_identical(tools::md5sum(names(before)), before)
  # As the message says.
  rewrite(c("data/a.csv", "data/b.csv"), a, table_ids = c("a", "new"))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
  # A listed table that had no file before is no new id, so `new` can still be removed.
  unlink(file.path(root, "data", "a.csv"))
  rewrite(c("data/a.csv", "data/c.csv"), list(c = data.frame(n = 5)), table_ids = c("a", "c"))
  expect_identical(list.files(file.path(root, "data")), "c.csv")
})

test_that("the writer can fill in a file_name column that is not text (B-485)", {
  root <- file.path(withr::local_tempdir(), "package")
  rewrite <- two_table_package(root)
  for (file_names in list(factor(c("a.csv", "")), c(NA, NA), c(NA_real_, NA_real_))) {
    rewrite(file_names)
    paths <- c("data/a.csv", "data/b.csv")
    expect_identical(read.csv(file.path(root, "metadata", "tables.csv"))$file_name, paths)
    expect_identical(unname(data_resources(root)), paths)
  }
})

descriptor_bytes <- function(root) {
  readBin(file.path(root, "datapackage.json"), "raw", 1e6)
}

test_that("a package written over another dataset does not take that dataset's added keys", {
  root <- edit_descriptor_file(conforming_package(structures = FALSE), function(descriptor) {
    c(descriptor, list(homepage = "https://example.org/old", version = "2.1"))
  })
  package <- suppressMessages(read_salmon_datapackage(root))
  renamed <- lapply(package[c("dataset", "tables", "dictionary", "codes")], function(frame) {
    if (!is.null(frame)) frame$dataset_id <- "another-dataset"
    frame
  })
  expect_warning(
    suppressMessages(write_salmon_datapackage(
      package$resources, renamed$dataset, renamed$tables, renamed$dictionary,
      codes = renamed$codes, path = root, overwrite = TRUE
    )),
    "homepage"
  )
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(descriptor$id, "another-dataset")
  expect_false(any(c("homepage", "version") %in% names(descriptor)))
})

test_that("a rewrite keeps the top-level keys a person added to datapackage.json", {
  added <- list(
    keywords = list("coho", "Fraser"),
    sources = list(list(title = "Field notes")),
    # Numbers survive as they were typed.
    spatial = list(bbox = list(-123.123456, 49.987654)),
    tolerance = 0.00001234,
    homepage = NULL
  )
  root <- edit_descriptor_file(conforming_package(), function(descriptor) {
    c(descriptor, added)
  })
  expect_no_warning(write_back(root))
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(descriptor[names(added)], added)
  expect_null(validation_condition(root))

  # Nothing is carried twice, and the setters and the writer agree on the bytes.
  before <- descriptor_bytes(root)
  write_back(root)
  expect_identical(descriptor_bytes(root), before)
  suppressMessages(set_sdp_dataset(root, title = "Another title"))
  after_setter <- descriptor_bytes(root)
  write_back(root)
  expect_identical(descriptor_bytes(root), after_setter)

  # `dataset.csv` is canonical for its own columns, so a key that names one it
  # has filled in is not carried past it.
  edit_csv(root, "metadata/dataset.csv", function(dataset) {
    dataset$keywords <- "sockeye"
    dataset
  })
  write_back(root)
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(
    intersect(names(added), names(descriptor)), setdiff(names(added), "keywords")
  )

  # `prune = TRUE` starts from nothing, here as for the files.
  package <- read_salmon_datapackage(root)
  suppressMessages(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = root, overwrite = TRUE, prune = TRUE
  ))
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_false(any(names(added) %in% names(descriptor)))
  expect_identical(
    resource_paths(root),
    c(paste0("metadata/", c("dataset", "tables", "column_dictionary", "codes"), ".csv"), "data/stock_recruit.csv")
  )
})

test_that("a rewrite lists only the resources the SDP profile accepts", {
  profile <- jsonlite::read_json(system.file(
    "extdata", "profiles", "salmon-data-package", "v0.3", "profile.json",
    package = "metasalmon"
  ))$properties$resources$items
  accepted <- function(root) {
    descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
    all(vapply(descriptor$resources, function(resource) {
      all(unlist(profile$required) %in% names(resource)) &&
        identical(resource$profile, profile$properties$profile$const)
    }, logical(1)))
  }
  root <- conforming_package()
  declared <- resource_paths(root)
  edit_descriptor_file(root, function(descriptor) {
    # Tables the CSVs do not declare are the CSVs' to settle, and the sdp-0.2.0
    # method registry is one this package wrote.
    dropped <- Filter(
      function(resource) identical(resource$name, "stock_recruit"),
      descriptor$resources
    )[[1]]
    dropped$name <- "dropped_table"
    dropped$path <- "data/dropped_table.csv"
    registry <- descriptor$resources[[1]]
    registry$name <- "sdp_methods"
    registry$path <- "metadata/methods.csv"
    descriptor$resources <- c(descriptor$resources, list(dropped, registry))
    descriptor
  })
  expect_true(accepted(root))
  expect_no_warning(write_back(root))
  expect_identical(resource_paths(root), declared)

  # A document is not a table. The writer says that it leaves one out.
  edit_descriptor_file(root, function(descriptor) {
    descriptor$resources <- c(descriptor$resources, list(
      list(name = "field-report", path = "reports/field.pdf", mediatype = "application/pdf"),
      list(name = "protocol", path = "https://example.org/protocol{1}.pdf")
    ))
    descriptor
  })
  expect_false(accepted(root))
  expect_warning(write_back(root), "reports/field.pdf.*protocol\\{1\\}.pdf")
  expect_true(accepted(root))
  expect_identical(resource_paths(root), declared)
  expect_null(validation_condition(root))
})

test_that("a rewrite of a descriptor it cannot read says what is lost", {
  # With structure files, validation stops on the parse error itself.
  root <- edit_descriptor_file(conforming_package(structures = FALSE), function(descriptor) {
    c(descriptor, list(sources = list(list(title = "Field notes"))))
  })
  path <- file.path(root, "datapackage.json")
  writeLines(sub("\"sources\": [", "\"sources\": [,", readLines(path), fixed = TRUE), path)
  # Validation says it first, while the file can still be corrected.
  expect_warning(
    suppressMessages(validate_salmon_datapackage(root)), "correct it first"
  )
  expect_warning(write_back(root), "could not be read")
  expect_null(validation_condition(root))
})

test_that("a license the writer cannot write is refused with a way forward", {
  set_license <- function(root, license) {
    edit_csv(root, "metadata/dataset.csv", function(dataset) {
      dataset$license <- license
      dataset
    })
  }
  root <- set_license(conforming_package(), "CC0-1.0")
  condition <- validation_condition(root)
  expect_identical(condition$sdp_rule_ids, "datapackage_consistent_with_csv_metadata")
  message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(condition)))
  expect_match(message, "cannot write 'CC0-1.0'", fixed = TRUE)
  expect_match(message, "the URL of the license text", fixed = TRUE)
  # The rewrite stops on the same value, and says the same.
  expect_error(rewrite_edited_package(root), "the URL of the license text")

  set_license(root, "https://creativecommons.org/publicdomain/zero/1.0/")
  rewrite_edited_package(root)
  expect_null(validation_condition(root))

  # A license it can write needs no such advice.
  message <- conditionMessage(validation_condition(set_license(root, "MIT")))
  expect_match(message, "licenses does not match", fixed = TRUE)
  expect_false(grepl("cannot write", message, fixed = TRUE))
})

test_that("a key of datapackage.json is read by its whole name", {
  # Hub item B-526. `$` on a parsed JSON object also answers for a longer name
  # when only one name starts with the text. `descriptor$temporal` read the key
  # `temporalCoverage`, which is how schema.org spells it. So a package with no
  # temporal dates was refused under strict validation for dates that
  # `datapackage.json` does not have, and the rewrite that the message asks for
  # keeps the key, because a person added it.
  coverage <- list(start = "1990", end = "2020")
  root <- conforming_package()
  # The package has no temporal dates, in the CSV or in the descriptor.
  dataset <- .ms_read_metadata_csv(file.path(root, "metadata", "dataset.csv"))
  expect_true(all(is.na(c(dataset$temporal_start, dataset$temporal_end))))
  expect_null(jsonlite::read_json(file.path(root, "datapackage.json"))[["temporal"]])

  edit_descriptor_file(root, function(descriptor) {
    c(descriptor, list(temporalCoverage = coverage))
  })
  expect_null(validation_condition(root))
  expect_no_warning(suppressMessages(validate_salmon_datapackage(root)))
  # The rewrite keeps the key, and the package still passes.
  expect_no_warning(write_back(root))
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(descriptor[["temporalCoverage"]], coverage)
  expect_null(descriptor[["temporal"]])
  expect_null(validation_condition(root))

  # POSITIVE CONTROL: a real `temporal` block that differs from the CSV is
  # still refused, with or without the other key beside it.
  for (beside in list(list(), list(temporalCoverage = coverage))) {
    differs <- edit_descriptor_file(conforming_package(), function(descriptor) {
      c(descriptor, list(temporal = list(start = "1990", end = "2020")), beside)
    })
    condition <- validation_condition(differs)
    expect_identical(condition$sdp_rule_ids, "datapackage_consistent_with_csv_metadata")
    expect_match(
      conditionMessage(condition),
      "datapackage.json temporal.start does not match metadata/dataset.csv temporal_start.",
      fixed = TRUE
    )
    expect_match(conditionMessage(condition), "temporal.end", fixed = TRUE)
  }

  # The same for the other keys that the comparison reads: a longer name
  # stands for none of them. Each of these descriptors has the longer name in
  # the place of the real key, and the comparison reports the real key as not
  # there. With `$` each of them passed.
  longer <- function(change) {
    condition <- validation_condition(
      edit_descriptor_file(conforming_package(structures = FALSE), change)
    )
    if (is.null(condition)) NULL else gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(condition)))
  }
  table_at <- function(descriptor) {
    which(vapply(
      descriptor$resources, function(resource) identical(resource[["name"]], "stock_recruit"),
      logical(1)
    ))
  }
  rename <- function(entry, key, to) {
    names(entry)[names(entry) == key] <- to
    entry
  }
  expect_match(
    longer(function(d) rename(d, "licenses", "licensesNote")),
    "datapackage.json licenses does not match metadata/dataset.csv license.",
    fixed = TRUE
  )
  expect_match(
    longer(function(d) rename(d, "contributors", "contributorsNote")),
    "datapackage.json contributors does not match metadata/dataset.csv creator.",
    fixed = TRUE
  )
  expect_match(
    longer(function(d) {
      at <- table_at(d)
      d$resources[[at]] <- rename(d$resources[[at]], "schema", "schemaCopy")
      d
    }),
    "has no inline schema", fixed = TRUE
  )
  expect_match(
    longer(function(d) {
      at <- table_at(d)
      d$resources[[at]]$schema <- rename(d$resources[[at]]$schema, "fields", "fieldsMatch")
      d
    }),
    "does not list the columns", fixed = TRUE
  )
  expect_match(
    longer(function(d) {
      at <- table_at(d)
      d$resources[[at]]$schema$fields <- lapply(d$resources[[at]]$schema$fields, function(field) {
        if (isTRUE(field$constraints$required)) {
          field$constraints <- list(requiredNote = TRUE)
        }
        field
      })
      d
    }),
    "constraints.required", fixed = TRUE
  )

  # ONE CASE FOR EACH OTHER READ of the comparison, so that a `$` put back at
  # one place fails here. `in_table()` changes the entry of the data table, and
  # `added()` appends an entry.
  in_table <- function(change) {
    function(d) {
      at <- table_at(d)
      d$resources[[at]] <- change(d$resources[[at]])
      d
    }
  }
  added <- function(...) {
    function(d) {
      d$resources <- c(d$resources, list(list(...)))
      d
    }
  }
  # `resources` of the descriptor.
  expect_match(
    longer(function(d) rename(d, "resources", "resourcesNote")),
    "datapackage.json has no resource for metadata/dataset.csv.",
    fixed = TRUE
  )
  # `path` of the entry of a metadata file.
  expect_match(
    longer(function(d) {
      at <- which(vapply(
        d$resources, function(resource) identical(resource[["path"]], "metadata/dataset.csv"),
        logical(1)
      ))
      d$resources[[at]] <- rename(d$resources[[at]], "path", "pathNote")
      d
    }),
    "datapackage.json has no resource for metadata/dataset.csv.",
    fixed = TRUE
  )
  # `path` of the entry of a table that tables.csv declares.
  expect_match(
    longer(in_table(function(resource) rename(resource, "path", "pathNote"))),
    "datapackage.json has no resource for table 'stock_recruit' at 'data/stock_recruit.csv'",
    fixed = TRUE
  )
  # `path` of a table that tables.csv does not declare. The entry has no
  # `path`, so the message has no path in it. With `$` it named the text of
  # `pathNote`.
  undeclared <- longer(added(
    name = "notes", profile = "tabular-data-resource", pathNote = "data/notes.csv"
  ))
  expect_match(undeclared, "datapackage.json lists a table at '', which", fixed = TRUE)
  expect_no_match(undeclared, "data/notes.csv", fixed = TRUE)
  # `profile` and `path` in the test for a data table
  # (`.ms_descriptor_is_data_table()`). `profileNote` does not make an entry a
  # table: with `$` this package was refused for a table at 'data/notes.csv'.
  expect_null(longer(added(
    name = "notes", path = "data/notes.csv", profileNote = "tabular-data-resource"
  )))
  # POSITIVE CONTROL: with the real key, the entry is a table that tables.csv
  # does not declare.
  expect_match(
    longer(added(name = "notes", path = "data/notes.csv", profile = "tabular-data-resource")),
    "datapackage.json lists a table at 'data/notes.csv', which",
    fixed = TRUE
  )
  # `pathNote` does not put a table with no `path` among the metadata files:
  # with `$` this package passed.
  expect_match(
    longer(added(
      name = "notes", profile = "tabular-data-resource", pathNote = "metadata/notes.csv"
    )),
    "datapackage.json lists a table at '', which",
    fixed = TRUE
  )
  # `name` of the entry that is compared with the table.
  expect_match(
    longer(in_table(function(resource) rename(resource, "name", "nameNote"))),
    "datapackage.json resource 'stock_recruit' is not named by its table_id.",
    fixed = TRUE
  )
  # `name` in the choice between two entries at one path. The first has
  # `nameNote` and another title, the second is the entry as written. The
  # second is the one that is compared, so the only finding is that there are
  # two. With `$` the first was compared, and its name and title were reported.
  two <- longer(function(d) {
    at <- table_at(d)
    first <- rename(d$resources[[at]], "name", "nameNote")
    first$title <- "Another title"
    d$resources <- append(d$resources, list(first), after = at - 1L)
    d
  })
  expect_match(two, "lists more tables at 'data/stock_recruit.csv' than", fixed = TRUE)
  expect_no_match(two, "is not named by its table_id", fixed = TRUE)
  expect_no_match(two, "title does not match", fixed = TRUE)
  # `primaryKey` of the schema. tables.csv has no primary key here, and
  # `primaryKeyNote` is not one: with `$` this package was refused.
  expect_null(longer(in_table(function(resource) {
    resource$schema$primaryKeyNote <- list("stock_id")
    resource
  })))
  # POSITIVE CONTROL: a real `primaryKey` that tables.csv does not have is
  # refused.
  expect_match(
    longer(in_table(function(resource) {
      resource$schema$primaryKey <- "stock_id"
      resource
    })),
    "primaryKey does not match metadata/tables.csv primary_key.",
    fixed = TRUE
  )
  # `name` of a field.
  expect_match(
    longer(in_table(function(resource) {
      resource$schema$fields[[1]] <- rename(resource$schema$fields[[1]], "name", "nameNote")
      resource
    })),
    "does not list the columns", fixed = TRUE
  )
  # `constraints` of a field.
  expect_match(
    longer(in_table(function(resource) {
      resource$schema$fields <- lapply(
        resource$schema$fields, function(field) rename(field, "constraints", "constraintsNote")
      )
      resource
    })),
    "field 'stock_id' does not match metadata/column_dictionary.csv: constraints.required.",
    fixed = TRUE
  )
})

test_that("a rewrite reads a key of the old datapackage.json by its whole name", {
  # Hub item B-526, in `write_salmon_datapackage()`. The writer reads the old
  # file to keep what a person added to it, and it read the keys with `$`.
  # `previous$id` answered for a key named `identifier`. With no `id` in the
  # old file, the writer took the text of `identifier` for the id of another
  # dataset, and left out the keys that a person added.
  sources <- list(list(title = "Field notes"))
  root <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor <- c(descriptor, list(identifier = "doi:10.5555/another", sources = sources))
    descriptor[names(descriptor) != "id"]
  })
  expect_no_warning(write_back(root))
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  expect_identical(descriptor[["sources"]], sources)
  expect_identical(descriptor[["identifier"]], "doi:10.5555/another")
  # POSITIVE CONTROL: an old file with the `id` of another dataset still loses
  # them, and the writer says so.
  other <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor$id <- "another-dataset"
    c(descriptor, list(sources = sources))
  })
  expect_warning(write_back(other), "describes another dataset")
  expect_null(jsonlite::read_json(file.path(other, "datapackage.json"))[["sources"]])

  # The entries of `resources` that the new file leaves out. Each of these is
  # not a table, and the writer names it. With `$`, `profileNote` made the
  # first one a table and `pathNote` gave the second one the path of a table of
  # the package, so the writer left both out and did not say so.
  left_out <- function(...) {
    root <- edit_descriptor_file(conforming_package(), function(descriptor) {
      descriptor$resources <- c(descriptor$resources, list(list(...)))
      descriptor
    })
    warnings <- character()
    withCallingHandlers(
      write_back(root),
      warning = function(cnd) {
        warnings <<- c(warnings, gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd))))
        invokeRestart("muffleWarning")
      }
    )
    expect_null(validation_condition(root))
    paste(warnings, collapse = " ")
  }
  expect_match(
    left_out(name = "report", path = "reports/field.pdf", profileNote = "tabular-data-resource"),
    "leaves out 1 entry of resources that is not a table. x reports/field.pdf",
    fixed = TRUE
  )
  # It has no `path`, so it is named by its `name`. With `$` an entry was named
  # by the text of `pathNote`.
  expect_match(
    left_out(name = "report", pathNote = "data/stock_recruit.csv"),
    "leaves out 1 entry of resources that is not a table. x report ",
    fixed = TRUE
  )
  # It has neither, and `nameNote` is not its name.
  expect_match(
    left_out(nameNote = "report", mediatype = "application/pdf"),
    "leaves out 1 entry of resources that is not a table. x (no path)",
    fixed = TRUE
  )
  # An old file with no `resources` has no entry to leave out, and
  # `resourcesNote` is a key that a person added. With `$` the writer said that
  # it left out the document that the note lists, and then kept the note.
  note <- list(list(name = "report", path = "reports/field.pdf"))
  noted <- edit_descriptor_file(conforming_package(), function(descriptor) {
    c(descriptor[names(descriptor) != "resources"], list(resourcesNote = note))
  })
  expect_no_warning(write_back(noted))
  expect_identical(
    jsonlite::read_json(file.path(noted, "datapackage.json"))[["resourcesNote"]], note
  )
  expect_null(validation_condition(noted))
})

test_that("the builders of datapackage.json read a parsed key by its whole name", {
  # Hub item B-526. A setter gives these builders the parsed file, and the
  # writer gives one of them the keys that a person added to the old file.
  table_row <- tibble::tibble(
    table_id = "t", table_label = "T", description = "D", primary_key = "a"
  )
  # `resource$schema$primaryKey <- x` reads `resource$schema` first. With no
  # `schema` key that read answered for `schemaNote`, and its fields were
  # written a second time, as `schema`.
  noted <- .ms_descriptor_apply_resource_meta(
    list(name = "t", schemaNote = list(fields = list(list(name = "a")))), table_row
  )
  expect_identical(noted$schemaNote, list(fields = list(list(name = "a"))))
  expect_identical(noted[["schema"]], list(primaryKey = "a"))
  # POSITIVE CONTROL: a real schema keeps its place and its other keys.
  real <- .ms_descriptor_apply_resource_meta(
    list(name = "t", schema = list(fields = list(), primaryKey = "z"), title = "old"), table_row
  )
  expect_identical(names(real), c("name", "schema", "title", "description"))
  expect_identical(real$schema, list(fields = list(), primaryKey = "a"))

  # A contact and no creator: there is no `contributors` key when the contact
  # is added, and `$` answered for `contributorsNote`, so its entries were
  # written as contributors of the dataset.
  dataset <- tibble::tibble(
    dataset_id = "d", title = "T", description = "D", creator = NA_character_,
    contact_name = "Data Unit", contact_email = NA_character_,
    contact_org = NA_character_, license = NA_character_,
    temporal_start = NA_character_, temporal_end = NA_character_
  )
  note <- list(list(title = "Hand note"))
  built <- .ms_descriptor_apply_dataset_meta(list(id = "d", contributorsNote = note), dataset)
  expect_identical(built$contributors, list(list(title = "Data Unit", role = "contact")))
  expect_identical(built$contributorsNote, note)

  # The two patches of a field entry: `apply_sdp_semantics()` and a setter.
  dictionary <- tibble::tibble(
    table_id = "t", column_name = "a", column_label = "A", value_type = "string",
    column_description = "New text", term_iri = "https://example.org/x"
  )
  patched <- list(
    semantics = function(descriptor) {
      .ms_descriptor_sync_fields(descriptor, dictionary, dictionary)
    },
    setter = function(descriptor) {
      .ms_descriptor_sync_metadata_row(
        descriptor, "column_dictionary.csv", dictionary, 1L,
        c("column_description", "term_iri")
      )
    }
  )
  field <- list(name = "a", description = "Old text")
  as_written <- list(resources = list(list(name = "t", schema = list(fields = list(field)))))
  for (patch in patched) {
    # POSITIVE CONTROL: the field of the table is patched.
    expect_identical(
      patch(as_written)$resources[[1]]$schema$fields[[1]]$term_iri, "https://example.org/x"
    )
    # A longer name stands for none of the keys. With `$`, `resourcesNote` was
    # patched and written a second time as `resources`, a schema with
    # `fieldsNote` got an empty `fields`, and the three others had their field
    # patched.
    noted <- patch(list(resourcesNote = as_written$resources))
    expect_identical(noted$resourcesNote, as_written$resources)
    expect_length(noted[["resources"]], 0L)
    longer <- list(
      list(resources = list(list(nameNote = "t", schema = list(fields = list(field))))),
      list(resources = list(list(name = "t", schemaNote = list(fields = list(field))))),
      list(resources = list(list(name = "t", schema = list(fieldsNote = list(field))))),
      list(resources = list(list(name = "t", schema = list(fields = list(
        list(nameNote = "a", description = "Old text")
      )))))
    )
    for (descriptor in longer) {
      expect_identical(patch(descriptor), descriptor)
    }
  }
  # `apply_sdp_semantics()` leaves a file with no `resources` as it is. With
  # `$` it added an empty `resources` beside `resourcesNote`.
  only_a_note <- list(resourcesNote = as_written$resources)
  expect_identical(patched$semantics(only_a_note), only_a_note)
})

test_that("the check of the structure files reads a key of datapackage.json by its whole name", {
  # Hub item B-526, in the check that `datapackage.json` declares the two
  # observation-structure files. It read `resource$path`, which answered for a
  # `pathNote`. So an entry that a person added, with a note that names one of
  # the two files, was counted as a second entry for that file, and validation
  # refused a correct package in both modes.
  structures_file <- "metadata/structure/observation_structures.csv"
  add_entry <- function(...) {
    function(descriptor) {
      descriptor$resources <- c(descriptor$resources, list(list(...)))
      descriptor
    }
  }
  noted <- edit_descriptor_file(
    conforming_package(), add_entry(name = "doc", pathNote = structures_file)
  )
  for (require_iris in c(TRUE, FALSE)) {
    expect_null(
      validation_condition(noted, require_iris = require_iris),
      info = paste("require_iris =", require_iris)
    )
  }
  # POSITIVE CONTROL: a second entry with the real `path` of that file is
  # still refused.
  twice <- edit_descriptor_file(
    conforming_package(), add_entry(name = "doc", path = structures_file)
  )
  expect_match(
    conditionMessage(validation_condition(twice)),
    "must declare exactly one resource for", fixed = TRUE
  )

  # The other keys that the check reads. Each of these files has a longer name
  # in the place of the real key, so it does not declare the two files. With
  # `$` each of them passed.
  stopped <- function(change) {
    root <- edit_descriptor_file(conforming_package(), change)
    condition <- tryCatch(
      {
        suppressMessages(validate_sdp_observation_structures(root))
        NULL
      },
      error = function(cnd) cnd
    )
    if (is.null(condition)) "" else gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(condition)))
  }
  rename <- function(entry, key, to) {
    names(entry)[names(entry) == key] <- to
    entry
  }
  # POSITIVE CONTROL: the file as written passes.
  expect_identical(stopped(identity), "")
  expect_match(
    stopped(function(d) rename(d, "resources", "resourcesNote")),
    "must declare exactly one resource for", fixed = TRUE
  )
  not_both <- "must declare both paired observation-structure metadata resources"
  expect_match(stopped(function(d) rename(d, "sdp", "sdpNote")), not_both, fixed = TRUE)
  expect_match(
    stopped(function(d) {
      d$sdp <- rename(d$sdp, "metadata", "metadataNote")
      d
    }),
    not_both, fixed = TRUE
  )
  for (key in c("observationStructures", "observationComponents")) {
    expect_match(
      stopped(function(d) {
        d$sdp$metadata <- rename(d$sdp$metadata, key, paste0(key, "Note"))
        d
      }),
      not_both, fixed = TRUE, info = key
    )
  }
})

test_that("a difference in the contributors names the columns of dataset.csv", {
  # The message named `metadata/dataset.csv contact`, and dataset.csv has no
  # column of that name (hub item B-526).
  message_of <- function(root, change) {
    condition <- validation_condition(edit_descriptor_file(root, change))
    gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(condition)))
  }
  with_role <- function(role, change) {
    function(descriptor) {
      descriptor$contributors <- lapply(descriptor$contributors, function(entry) {
        if (identical(entry$role, role)) change(entry) else entry
      })
      descriptor
    }
  }
  another <- function(entry) {
    entry$title <- "Somebody else"
    entry
  }
  expect_match(
    message_of(conforming_package(), with_role("creator", another)),
    "datapackage.json contributors does not match metadata/dataset.csv creator.",
    fixed = TRUE
  )
  # The contact is built from the cells that are filled: here a name and an
  # email address.
  contact <- message_of(conforming_package(), with_role("contact", another))
  expect_match(
    contact,
    "datapackage.json contributors does not match metadata/dataset.csv contact_name and contact_email.",
    fixed = TRUE
  )
  expect_no_match(contact, "dataset.csv contact.", fixed = TRUE)
  # With an organization, the contact is built from three cells.
  root <- conforming_package()
  suppressMessages(set_sdp_dataset(root, contact_org = "Example Agency"))
  expect_null(validation_condition(root))
  expect_match(
    message_of(root, with_role("contact", function(entry) {
      entry$organization <- NULL
      entry
    })),
    "does not match metadata/dataset.csv contact_name, contact_email and contact_org.",
    fixed = TRUE
  )
  # Every column that a message names is one that dataset.csv has.
  dataset <- .ms_read_metadata_csv(file.path(root, "metadata", "dataset.csv"))
  expect_in(c("creator", "contact_name", "contact_email", "contact_org"), names(dataset))
  expect_false("contact" %in% names(dataset))
})

test_that("a package with only a descriptor is read by the whole names of its keys", {
  # Hub item B-526, in `read_salmon_datapackage()`. For a package with no
  # metadata CSVs it read `datapackage$license` and `datapackage$temporal`,
  # which answered for `licenses` and for `temporalCoverage`.
  descriptor_only <- function(change, env = parent.frame()) {
    root <- conforming_package(structures = FALSE, env = env)
    edit_descriptor_file(root, change)
    unlink(file.path(root, "metadata"), recursive = TRUE)
    root
  }
  dataset_of <- function(root) suppressMessages(read_salmon_datapackage(root))$dataset

  # POSITIVE CONTROL: the keys are read where the descriptor has them.
  as_written <- dataset_of(descriptor_only(function(d) {
    c(d, list(temporal = list(start = "1990-01-01", end = "2020-12-31")))
  }))
  expect_identical(as_written$license, "CC-BY-4.0")
  expect_identical(as_written$temporal_start, "1990-01-01")
  expect_identical(as_written$temporal_end, "2020-12-31")

  # schema.org writes the coverage as one text. The read stopped on it with
  # "$ operator is invalid for atomic vectors".
  text <- dataset_of(descriptor_only(function(d) c(d, list(temporalCoverage = "1990/2020"))))
  expect_identical(nrow(text), 1L)
  expect_true(is.na(text$temporal_start) && is.na(text$temporal_end))
  expect_identical(text$license, "CC-BY-4.0")
  # As an object it was read as the dates of the package.
  object <- dataset_of(descriptor_only(function(d) {
    c(d, list(temporalCoverage = list(start = "1990", end = "2020")))
  }))
  expect_true(is.na(object$temporal_start) && is.na(object$temporal_end))

  # `licenses` with no entry is no license. It left the dataset with no row.
  none <- dataset_of(descriptor_only(function(d) {
    d$licenses <- list()
    d
  }))
  expect_identical(nrow(none), 1L)
  expect_identical(none$license, NA_character_)
  # An entry with none of the keys that are read is no license either. It was
  # read as a list.
  other <- dataset_of(descriptor_only(function(d) {
    d$licenses <- list(list(url = "https://example.org/terms"))
    d
  }))
  expect_identical(other$license, NA_character_)

  # THE OTHER KEYS OF THAT READ. A longer name stands for none of them. With
  # `$` each of these was read as the real key.
  rename <- function(entry, key, to) {
    names(entry)[names(entry) == key] <- to
    entry
  }
  read_of <- function(change) {
    suppressMessages(read_salmon_datapackage(descriptor_only(change)))
  }
  in_table <- function(change) {
    function(d) {
      at <- which(vapply(
        d$resources, function(resource) identical(resource[["name"]], "stock_recruit"),
        logical(1)
      ))
      d$resources[[at]] <- change(d$resources[[at]])
      d
    }
  }
  # POSITIVE CONTROL: the descriptor as written gives all of them.
  control <- read_of(identity)
  expect_identical(control$dataset$dataset_id, "structure-test")
  expect_false(is.na(control$dataset$title))
  expect_identical(control$dataset$creator, "Example Salmon Program")
  expect_identical(control$dataset$contact_name, "Data Unit")
  expect_identical(control$tables$table_label, "Stock recruit")
  expect_identical(nrow(control$dictionary), 7L)
  expect_identical(control$dictionary$column_name[[1]], "stock_id")
  expect_true(all(control$dictionary$required))

  # The keys of the descriptor.
  expect_identical(
    read_of(function(d) rename(d, "licenses", "licensesX"))$dataset$license, NA_character_
  )
  expect_identical(
    read_of(function(d) {
      d$licenses <- list(list(nameNote = "MIT"))
      d
    })$dataset$license,
    NA_character_
  )
  expect_identical(
    read_of(function(d) rename(d, "title", "titleX"))$dataset$title, NA_character_
  )
  expect_identical(
    read_of(function(d) rename(d, "description", "descriptionX"))$dataset$description,
    NA_character_
  )
  expect_identical(
    read_of(function(d) rename(rename(d, "id", "idX"), "name", "nameX"))$dataset$dataset_id,
    NA_character_
  )
  no_people <- read_of(function(d) rename(d, "contributors", "contributorsX"))$dataset
  expect_identical(no_people$creator, NA_character_)
  expect_identical(no_people$contact_name, NA_character_)
  no_role <- read_of(function(d) {
    d$contributors <- lapply(d$contributors, function(entry) rename(entry, "role", "roleNote"))
    d
  })$dataset
  expect_identical(no_role$creator, NA_character_)
  expect_identical(no_role$contact_name, NA_character_)
  no_tables <- read_of(function(d) rename(d, "resources", "resourcesX"))
  expect_identical(nrow(no_tables$dataset), 1L)
  expect_identical(nrow(no_tables$tables), 0L)
  expect_identical(nrow(no_tables$dictionary), 0L)

  # The keys inside `temporal`: `startDate` is not `start`.
  dated <- read_of(function(d) {
    c(d, list(temporal = list(startDate = "1990-01-01", endDate = "2020-12-31")))
  })$dataset
  expect_true(is.na(dated$temporal_start) && is.na(dated$temporal_end))
  # A `temporal` that is text is not a JSON object. The read stops on it, as
  # it did and as metasalmonpy does, and the message now names the key: it was
  # R's own, "$ operator is invalid for atomic vectors".
  stopped <- tryCatch(
    read_of(function(d) c(d, list(temporal = "1990/2020"))),
    error = function(cnd) cnd
  )
  expect_s3_class(stopped, "error")
  expect_match(
    cli::ansi_strip(conditionMessage(stopped)),
    "datapackage.json.* has temporal that is not a JSON object"
  )
  expect_no_match(conditionMessage(stopped), "operator is invalid", fixed = TRUE)
  # An array there has no `start` and no `end`, and gives no dates.
  listed <- read_of(function(d) c(d, list(temporal = list("1990", "2020"))))$dataset
  expect_identical(nrow(listed), 1L)
  expect_true(is.na(listed$temporal_start) && is.na(listed$temporal_end))
  expect_identical(listed$license, "CC-BY-4.0")

  # The keys of a resource, of its schema and of a field.
  expect_identical(
    read_of(in_table(function(resource) rename(resource, "title", "titleNote")))$tables$table_label,
    "stock_recruit"
  )
  expect_identical(
    nrow(read_of(in_table(function(resource) rename(resource, "schema", "schemaCopy")))$dictionary),
    0L
  )
  expect_identical(
    nrow(read_of(in_table(function(resource) {
      resource$schema <- rename(resource$schema, "fields", "fieldsNote")
      resource
    }))$dictionary),
    0L
  )
  expect_identical(
    read_of(in_table(function(resource) {
      resource$schema$primaryKeyNote <- list("stock_id")
      resource
    }))$tables$primary_key,
    NA_character_
  )
  # POSITIVE CONTROL: a real `primaryKey` is read.
  expect_identical(
    read_of(in_table(function(resource) {
      resource$schema$primaryKey <- list("stock_id")
      resource
    }))$tables$primary_key,
    "stock_id"
  )
  expect_identical(
    read_of(in_table(function(resource) {
      resource$schema$fields[[1]] <- rename(resource$schema$fields[[1]], "name", "nameNote")
      resource
    }))$dictionary$column_name[[1]],
    NA_character_
  )
  expect_true(all(is.na(
    read_of(in_table(function(resource) {
      resource$schema$fields <- lapply(
        resource$schema$fields, function(field) rename(field, "constraints", "constraintsNote")
      )
      resource
    }))$dictionary$required
  )))

  # THE KEYS WITH NO CASE ABOVE, in one descriptor made by hand. Each of these
  # keys of a license, of the descriptor (`creator`), of a contributor, of a
  # resource, of a field, of its `constraints` and of its `custom` is there
  # only under a longer name. The read gives the id of the dataset, the
  # default type of the field, and no other value. With `$`, each note was
  # read as the real key.
  read_descriptor <- function(descriptor) {
    root <- withr::local_tempdir()
    writeBin(.ms_datapackage_json_bytes(descriptor), file.path(root, "datapackage.json"))
    suppressWarnings(suppressMessages(read_salmon_datapackage(root)))[
      c("dataset", "tables", "dictionary")
    ]
  }
  noted <- list(
    name = "d",
    licenses = list(list(titleNote = "License title", pathNote = "https://example.org/license")),
    creatorNote = "Top creator",
    contributors = list(
      list(role = "creator", titleNote = "Creator title", nameNote = "Creator name"),
      list(
        role = "contact", titleNote = "Contact title", nameNote = "Contact name",
        emailNote = "contact@example.org"
      )
    ),
    resources = list(list(
      # A resource with the real `path` of a metadata file is not a table.
      nameNote = "t", pathNote = "metadata/notes.csv", descriptionNote = "About t",
      schema = list(fields = list(list(
        nameNote = "a", titleNote = "A", descriptionNote = "About a", typeNote = "integer",
        column_roleNote = "measurement", unit_labelNote = "fish",
        unit_iriNote = "https://example.org/unit", term_iriNote = "https://example.org/term",
        term_typeNote = "skos_concept", property_iriNote = "https://example.org/property",
        entity_iriNote = "https://example.org/entity",
        constraint_iriNote = "https://example.org/constraint",
        statistical_modifier_iriNote = "https://example.org/modifier",
        constraints = list(requiredNote = TRUE),
        customNote = list("sdp:columnRole" = "identifier")
      )))
    ))
  )
  only <- function(frame, known) {
    expect_identical(nrow(frame), 1L)
    expect_identical(as.list(frame[names(known)]), known)
    others <- setdiff(names(frame), names(known))
    expect_identical(others[!vapply(frame[others], is.na, logical(1))], character())
  }
  with_notes <- read_descriptor(noted)
  only(with_notes$dataset, list(dataset_id = "d"))
  only(with_notes$tables, list(dataset_id = "d"))
  only(with_notes$dictionary, list(dataset_id = "d", value_type = "string"))

  # POSITIVE CONTROL: the same descriptor with the real names gives each of
  # the values. Three of them, because a key is read only where the key before
  # it has no value: `title` before `name`, `custom` before the field, a
  # contributor before `creator`.
  real_names <- function(entry) {
    if (!is.list(entry)) {
      return(entry)
    }
    if (!is.null(names(entry))) {
      names(entry) <- sub("Note$", "", names(entry))
    }
    lapply(entry, real_names)
  }
  real <- real_names(noted)
  real$resources[[1]]$path <- "data/t.csv"
  first <- read_descriptor(real)
  expect_identical(
    as.list(first$dataset[c("license", "creator", "contact_name", "contact_email")]),
    list(
      license = "License title", creator = "Creator title", contact_name = "Contact title",
      contact_email = "contact@example.org"
    )
  )
  expect_identical(
    as.list(first$tables[c("table_id", "file_name", "table_label", "description")]),
    list(table_id = "t", file_name = "data/t.csv", table_label = "t", description = "About t")
  )
  only(first$dictionary, list(
    dataset_id = "d", table_id = "t", column_name = "a", column_label = "A",
    column_description = "About a", column_role = "identifier", value_type = "integer",
    required = TRUE, unit_label = "fish", unit_iri = "https://example.org/unit",
    term_iri = "https://example.org/term", term_type = "skos_concept",
    property_iri = "https://example.org/property", entity_iri = "https://example.org/entity",
    constraint_iri = "https://example.org/constraint",
    statistical_modifier_iri = "https://example.org/modifier"
  ))
  real$licenses[[1]]$title <- NULL
  real$contributors <- lapply(real$contributors, function(entry) entry[names(entry) != "title"])
  real$resources[[1]]$schema$fields[[1]]$title <- NULL
  real$resources[[1]]$schema$fields[[1]]$custom <- NULL
  second <- read_descriptor(real)
  expect_identical(
    as.list(second$dataset[c("license", "creator", "contact_name")]),
    list(
      license = "https://example.org/license", creator = "Creator name",
      contact_name = "Contact name"
    )
  )
  expect_identical(
    as.list(second$dictionary[c("column_label", "column_role")]),
    list(column_label = "a", column_role = "measurement")
  )
  real$contributors <- real$contributors[2]
  expect_identical(read_descriptor(real)$dataset$creator, "Top creator")
})

test_that("no shape of datapackage.json turns the comparison into an R error", {
  root <- conforming_package(structures = FALSE)
  descriptor <- jsonlite::read_json(
    file.path(root, "datapackage.json"),
    simplifyVector = FALSE
  )
  # One metadata resource is every metadata resource, and two fields are all.
  is_data <- vapply(
    descriptor$resources,
    function(resource) identical(resource$name, "stock_recruit"),
    logical(1)
  )
  descriptor$resources <- c(descriptor$resources[!is_data][1], descriptor$resources[is_data])
  descriptor$resources[[2]]$schema$fields <- descriptor$resources[[2]]$schema$fields[1:2]
  package <- suppressMessages(read_salmon_datapackage(root))
  package$dictionary <- package$dictionary[1:2, ]

  nodes <- function(value, at = list()) {
    here <- if (length(at) > 0L) list(at)
    if (!is.list(value)) {
      return(here)
    }
    c(here, unlist(
      lapply(seq_along(value), function(i) nodes(value[[i]], c(at, i))),
      recursive = FALSE
    ))
  }
  compare <- function(descriptor) {
    writeBin(
      .ms_datapackage_json_bytes(descriptor), file.path(root, "datapackage.json")
    )
    tryCatch(
      {
        .ms_check_descriptor_agreement(list(package = package, path = root))
        NULL
      },
      error = function(cnd) conditionMessage(cnd)
    )
  }
  replacements <- list("text", 1L, list(), list("text"), list(a = list(b = "text")))
  # Unchanged, the two agree on the table, so the comparison reaches its fields.
  expect_identical(
    .ms_descriptor_table_differences(
      descriptor$resources, package$tables, package$dictionary
    ),
    character()
  )
  failures <- character()
  for (at in nodes(descriptor)) {
    for (replacement in replacements) {
      changed <- descriptor
      changed[[unlist(at)]] <- replacement
      failures <- c(failures, compare(changed))
    }
  }
  expect_identical(unique(failures), character())

  # Frictionless allows a schema by reference; the specification does not.
  by_reference <- edit_descriptor_file(conforming_package(), function(descriptor) {
    descriptor$resources <- lapply(descriptor$resources, function(resource) {
      if (identical(resource$name, "stock_recruit")) {
        resource$schema <- "schemas/stock_recruit.json"
      }
      resource
    })
    descriptor
  })
  expect_warning(
    suppressMessages(validate_salmon_datapackage(by_reference)),
    "inline schema"
  )
  expect_identical(
    validation_condition(by_reference)$sdp_rule_ids,
    "datapackage_consistent_with_csv_metadata"
  )
})
