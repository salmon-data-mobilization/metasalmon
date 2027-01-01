# Extracted from test-sdp-rule-dispatch.R:1698

# prequel ----------------------------------------------------------------------
declared_rule_ids <- function() {
  path <- system.file("extdata", .ms_sdp_rules_path(), package = "metasalmon")
  rules <- yaml::read_yaml(path, eval.expr = FALSE)$rules
  vapply(rules, function(rule) rule$id, character(1))
}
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
for (rule_id in names(rule_violations)) {
  test_that(paste("strict validation refuses a package that breaks", rule_id), {
    root <- rule_violations[[rule_id]](conforming_package())
    condition <- validation_condition(root, require_iris = TRUE)
    expect_s3_class(condition, "error")
    expect_identical(condition$sdp_rule_ids, rule_id)
  })
}
edit_descriptor_file <- function(root, change) {
  path <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(path, simplifyVector = FALSE)
  writeBin(.ms_datapackage_json_bytes(change(descriptor)), path)
  root
}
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
carry_key <- function(root, column, key, value) {
  edit_field_entry(root, column, function(field) {
    field[key] <- list(value)
    field
  })
}
refusal_text <- function(root) {
  condition <- validation_condition(root)
  expect_s3_class(condition, "condition")
  if (is.null(condition)) {
    return("")
  }
  gsub("[[:space:]]+", " ", conditionMessage(condition))
}
resource_paths <- function(root) {
  descriptor <- jsonlite::read_json(file.path(root, "datapackage.json"))
  vapply(descriptor$resources, function(resource) resource$path, character(1))
}
write_back <- function(root) {
  package <- suppressMessages(read_salmon_datapackage(root))
  suppressMessages(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = root, overwrite = TRUE
  ))
}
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
everything_in <- function(root) {
  paths <- list.files(root, recursive = TRUE, all.files = TRUE, include.dirs = TRUE)
  files <- file.path(root, paths)
  hashes <- rep("folder", length(paths))
  hashes[!dir.exists(files)] <- tools::md5sum(files[!dir.exists(files)])
  stats::setNames(hashes, paths)
}

# test -------------------------------------------------------------------------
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
tables <- file.path(root, "metadata", "tables.csv")
writeLines(gsub(",", ";", readLines(tables)), tables)
expect_error(
    rewrite(c("raw/a.csv", "data/b.csv"), list(a = data.frame(n = 9), b = data.frame(n = 2))),
    "or cannot be read"
  )
