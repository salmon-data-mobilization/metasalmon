# The checks behind the `sdp.rules.yaml` rules that read a package's own files.
# `.ms_sdp_rule_checks()` (`R/schema-helpers.R`) maps each to its rule id; the
# rest live beside what they read: `R/observation-structures.R`,
# `R/dictionary-helpers.R` and `R/vocabulary-graph.R`.

# --------------------------------------------------------------------------
# The package stage: structural errors in every mode
# --------------------------------------------------------------------------
#
# `context` is `list(package, path)`. `path` is NULL when the frames were never
# on disk, and a check then judges what the frames alone can show.

.ms_package_issue <- function(issue_type, message, table_id = NA_character_,
                              column_name = NA_character_,
                              value = NA_character_) {
  tibble::tibble(
    issue_type = issue_type,
    table_id = table_id,
    column_name = column_name,
    value = value,
    message = message
  )
}

.ms_check_codes_file_present <- function(context) {
  package <- context$package
  # `read_salmon_datapackage()` returns NULL codes when the file is absent, and
  # an empty frame when the file is there with no rows.
  if (!is.null(package$codes)) {
    return(NULL)
  }
  coded <- which(package$dictionary$column_role %in% "categorical")
  if (length(coded) == 0L) {
    return(NULL)
  }
  columns <- paste(
    package$dictionary$table_id[coded], package$dictionary$column_name[coded],
    sep = "."
  )
  .ms_package_issue(
    "codes",
    sprintf(
      "metadata/codes.csv is missing, and column_dictionary.csv declares %d categorical column%s: %s.",
      length(columns),
      ifelse(length(columns) == 1L, "", "s"),
      paste(columns, collapse = ", ")
    ),
    column_name = paste(columns, collapse = ", ")
  )
}

.ms_check_code_values_present <- function(context) {
  codes <- context$package$codes
  if (is.null(codes) || nrow(codes) == 0L) {
    return(NULL)
  }
  rows <- which(
    .ms_sdp_extension_is_blank(codes$code_value) &
      .ms_sdp_extension_is_blank(codes$vocabulary_iri)
  )
  purrr::map(rows, function(row) {
    .ms_package_issue(
      "codes",
      sprintf(
        "metadata/codes.csv %s has neither a code_value nor a vocabulary_iri. Fill one in, or delete the row.",
        .ms_validation_row_context(codes, row, c("table_id", "column_name"))
      ),
      table_id = as.character(codes$table_id[[row]]),
      column_name = as.character(codes$column_name[[row]])
    )
  }) |>
    dplyr::bind_rows()
}

# Why a `tables.csv` file name is not a safe relative path to a file in the
# package, or NULL. The conditions are those of `validate_safe_table_path()` in
# the specification's `scripts/validate_package.py`; a link is judged by where
# it leads, as there.
.ms_unsafe_table_path <- function(root, file_name) {
  if (grepl("://", file_name, fixed = TRUE) || startsWith(file_name, "//")) {
    return("is a URL or network path")
  }
  if (grepl("\\", file_name, fixed = TRUE)) {
    return("uses backslashes; use forward slashes")
  }
  if (grepl("^(/|~|[A-Za-z]:)", file_name)) {
    return("is an absolute path")
  }
  if (".." %in% strsplit(file_name, "/", fixed = TRUE)[[1]]) {
    return("contains a '..' segment")
  }
  if (is.null(root)) {
    return(NULL)
  }
  target <- file.path(root, file_name)
  if (file.exists(target)) {
    real_root <- normalizePath(root, winslash = "/", mustWork = TRUE)
    real_target <- normalizePath(target, winslash = "/", mustWork = TRUE)
    if (!startsWith(real_target, paste0(sub("/+$", "", real_root), "/"))) {
      return("leads outside the package")
    }
  }
  NULL
}

.ms_check_table_file_paths <- function(context) {
  tables <- context$package$tables
  purrr::map(seq_len(nrow(tables)), function(row) {
    table_id <- .ms_scalar_text(tables$table_id[[row]])
    file_name <- .ms_scalar_text(tables$file_name[[row]])
    if (!nzchar(table_id)) {
      return(NULL)
    }
    # A blank file_name is a blank key field, which has a report of its own.
    unsafe <- if (nzchar(file_name)) {
      .ms_unsafe_table_path(context$path, file_name)
    }
    if (!is.null(unsafe)) {
      return(.ms_package_issue(
        "resource",
        sprintf(
          "Table '%s' file_name '%s' is not a safe relative path: it %s.",
          table_id, file_name, unsafe
        ),
        table_id = table_id
      ))
    }
    # The reader also looks for a bare name under `data/`. The rule asks for
    # the file at the path that the table gives.
    in_package <- function(file) {
      !is.null(context$path) && file.exists(file.path(context$path, file))
    }
    # The path as the reader opens it: the text of the row with its spaces.
    as_read <- as.character(tables$file_name[[row]])
    elsewhere <- !is.null(context$path) && nzchar(file_name) && !in_package(as_read)
    if (!table_id %in% names(context$package$resources) || elsewhere) {
      return(.ms_package_issue(
        "resource",
        if (nzchar(file_name) && in_package(file.path("data", as_read))) {
          sprintf(
            "Table '%s' has file_name '%s', but the file is at 'data/%s', and file_name must give that path.",
            table_id, file_name, file_name
          )
        } else {
          sprintf(
            "Table '%s' points to resource '%s', but that file could not be loaded.",
            table_id, file_name
          )
        },
        table_id = table_id
      ))
    }
    NULL
  }) |>
    dplyr::bind_rows()
}

.ms_check_dictionary_headers <- function(context) {
  package <- context$package
  table_ids <- vapply(
    as.character(package$tables$table_id), .ms_scalar_text, character(1),
    USE.NAMES = FALSE
  )
  loaded <- intersect(table_ids[nzchar(table_ids)], names(package$resources))
  purrr::map(loaded, function(table_id) {
    named <- trimws(as.character(
      package$dictionary$column_name[package$dictionary$table_id %in% table_id]
    ))
    declared <- unique(named[!is.na(named) & nzchar(named)])
    if (length(declared) == 0L) {
      return(.ms_package_issue(
        "dictionary",
        sprintf("No dictionary rows found for table '%s'.", table_id),
        table_id = table_id
      ))
    }
    present <- names(package$resources[[table_id]])
    difference <- function(columns, text) {
      if (length(columns) == 0L) {
        return(NULL)
      }
      columns <- paste(columns, collapse = ", ")
      .ms_package_issue(
        "columns", sprintf(text, table_id, columns),
        table_id = table_id, column_name = columns
      )
    }
    dplyr::bind_rows(
      difference(
        setdiff(declared, present),
        "Table '%s' is missing dictionary columns in data: %s."
      ),
      difference(
        setdiff(present, declared),
        "Table '%s' has data columns not listed in column_dictionary.csv: %s."
      )
    )
  }) |>
    dplyr::bind_rows()
}

# --------------------------------------------------------------------------
# The metadata stage: findings
# --------------------------------------------------------------------------
#
# A finding has a level, which says what each validation mode does with it:
#
#   error    refused in every mode
#   strict   a warning, and refused under `require_iris = TRUE`: the state of a
#            package that is not finished
#   warning  a warning in every mode
#
# and an outcome, which says what was found.
.ms_sdp_rule_findings <- function(message, level, outcome) {
  tibble::tibble(message = message, level = level, outcome = outcome)
}

# At most ten messages are shown, and the rest are counted.
.ms_shown_findings <- function(findings) {
  utils::head(unique(findings$message), 10L)
}

.ms_hidden_findings <- function(findings) {
  hidden <- length(unique(findings$message)) - 10L
  if (hidden > 0L) sprintf("%d more not shown.", hidden)
}

# What to do about a refusal, where the messages alone do not say.
.ms_rule_hint <- function(rule_ids) {
  if ("datapackage_consistent_with_csv_metadata" %in% rule_ids) {
    paste(
      "The metadata CSVs are canonical, and `write_salmon_datapackage()` derives datapackage.json from them:",
      "after editing the CSVs by hand, read the package with `read_salmon_datapackage()`",
      "and write it back to the same path with `overwrite = TRUE`."
    )
  }
}

# Report the findings that validation does not already report by another route.
# Under `require_iris = TRUE` only the warnings are reported here: the rest join
# the final review issues, so one run names everything left to resolve.
.ms_report_sdp_rule_findings <- function(findings, require_iris = FALSE) {
  if (!isTRUE(require_iris)) {
    errors <- findings[findings$level == "error", , drop = FALSE]
    if (nrow(errors) > 0L) {
      rule_ids <- .ms_issue_rule_ids(errors)
      message <- c(
        "Salmon Data Package validation failed: {nrow(errors)} metadata value{?s} break{?s/} an SDP rule.",
        .ms_cli_bullets(.ms_shown_findings(errors), "x"),
        .ms_cli_bullets(.ms_hidden_findings(errors), "i"),
        .ms_cli_bullets(.ms_rule_id_line(rule_ids), "i")
      )
      cli::cli_abort(message, sdp_rule_ids = rule_ids)
    }
    open <- findings[findings$level == "strict", , drop = FALSE]
    if (nrow(open) > 0L) {
      rule_ids <- .ms_issue_rule_ids(open)
      message <- c(
        "{nrow(open)} SDP rule finding{?s} to resolve before publication.",
        .ms_cli_bullets(.ms_shown_findings(open), "x"),
        .ms_cli_bullets(.ms_hidden_findings(open), "i"),
        .ms_cli_bullets(.ms_rule_hint(rule_ids), "i"),
        .ms_cli_bullets(.ms_rule_id_line(rule_ids), "i"),
        "i" = "{.code require_iris = TRUE} reports {cli::qty(nrow(open))}{?it as an error/these as errors}."
      )
      cli::cli_warn(message)
    }
  }
  unchecked <- findings[findings$level == "warning", , drop = FALSE]
  if (nrow(unchecked) > 0L) {
    rule_ids <- .ms_issue_rule_ids(unchecked)
    message <- c(
      "{nrow(unchecked)} metadata value{?s} could not be checked against an SDP rule.",
      .ms_cli_bullets(.ms_shown_findings(unchecked), "x"),
      .ms_cli_bullets(.ms_hidden_findings(unchecked), "i"),
      .ms_cli_bullets(.ms_rule_id_line(rule_ids), "i")
    )
    cli::cli_warn(message)
  }
  invisible(findings)
}

# `datapackage.json` against the CSVs it is derived from.
#
# The expected values come from the builders that write the descriptor
# (`R/metadata-write.R`), so this compares the file with what a rewrite would
# put in it. A rewrite never writes `unit_label` or `column_role` into a field
# entry, and those are compared with their cells where a person put them there.
# It follows `validate_descriptor()` in the specification's
# `scripts/validate_package.py`: identity, license, contributors, one resource
# per metadata file and per table, and each table's key and fields. An optional
# annotation that a table or field entry leaves out is not a disagreement, and
# neither is a key that no CSV column holds, except in a field entry: the
# specification says which keys that one may have. A contact's organization that
# the descriptor leaves out is a disagreement, and so is a table that
# `tables.csv` does not declare: that script accepts both.
#
# A disagreement is a "strict" finding because the rule is about a PUBLISHED
# descriptor. The CSVs are canonical and documented as editable by hand, and
# between an edit and a rewrite the descriptor is stale by design.
#
# A KEY OF THE PARSED DESCRIPTOR IS READ BY ITS WHOLE NAME, with `[[`. `$` on a
# list also answers for a longer name when only one name starts with the text,
# so `descriptor$temporal` read the key `temporalCoverage`, which is how
# schema.org spells it and which a rewrite keeps as a key a person added. A
# package with no temporal dates was then refused for dates that
# `datapackage.json` does not have (hub item B-526). `[[` on a list gives NULL
# for a name that is not there, as `$` does. Values that the package builds
# itself, such as `expected` below, have known names and keep `$`.
.ms_check_descriptor_agreement <- function(context) {
  path <- context$path
  descriptor_path <- file.path(path, "datapackage.json")
  canonical <- c("dataset.csv", "tables.csv", "column_dictionary.csv")
  if (!file.exists(descriptor_path) ||
      # Without the CSVs the frames were read FROM the descriptor.
      anyNA(vapply(
        canonical, function(file) .ms_locate_metadata_file(path, file),
        character(1)
      ))) {
    return(NULL)
  }
  descriptor <- tryCatch(
    jsonlite::read_json(descriptor_path, simplifyVector = FALSE),
    error = function(cnd) NULL
  )
  if (!is.list(descriptor)) {
    return(.ms_sdp_rule_findings(
      "datapackage.json could not be parsed as a JSON object. A rewrite replaces it, so correct it first if you added anything to it by hand.",
      "strict", "disagrees"
    ))
  }

  package <- context$package
  tables <- .ms_normalize_table_meta(package$tables)
  resources <- purrr::keep(descriptor[["resources"]] %||% list(), is.list)
  messages <- c(
    .ms_descriptor_dataset_differences(
      descriptor, .ms_normalize_dataset_meta(package$dataset)
    ),
    .ms_descriptor_metadata_file_differences(resources, path),
    unlist(purrr::map(seq_len(nrow(tables)), function(row) {
      .ms_descriptor_table_differences(
        resources, tables[row, , drop = FALSE], package$dictionary
      )
    })),
    .ms_descriptor_undeclared_tables(resources, tables)
  )
  if (length(messages) == 0L) {
    return(NULL)
  }
  .ms_sdp_rule_findings(messages, "strict", "disagrees")
}

# One rendering for a value on either side. The CSV reader trims a cell and the
# descriptor does not, and an absent value is JSON null on one side and an empty
# cell on the other.
.ms_descriptor_text <- function(value) {
  if (is.null(value) || length(value) != 1L || is.list(value)) {
    return(if (length(value) == 0L) "" else NA_character_)
  }
  .ms_scalar_text(value)
}

# A value of the parsed descriptor that holds nothing: a null, or one text that
# is empty when the white space around it goes. An array or an object holds
# something, also when it is empty, as metasalmonpy reads it.
.ms_descriptor_blank <- function(value) {
  if (is.null(value)) {
    return(TRUE)
  }
  is.atomic(value) && length(value) == 1L &&
    (is.na(value) || !nzchar(trimws(as.character(value))))
}

.ms_descriptor_same <- function(actual, expected) {
  identical(.ms_descriptor_text(actual), .ms_descriptor_text(expected))
}

.ms_descriptor_dataset_differences <- function(descriptor, dataset) {
  license <- .ms_scalar_text(dataset$license[1])
  without_license <- dataset
  without_license$license <- NA_character_
  expected <- .ms_descriptor_apply_dataset_meta(
    list(id = dataset$dataset_id[1]), without_license
  )
  messages <- character()
  add <- function(key, field) {
    messages <<- c(messages, sprintf(
      "datapackage.json %s does not match metadata/dataset.csv %s.", key, field
    ))
  }
  for (key in c("id", "title", "description")) {
    if (!.ms_descriptor_same(descriptor[[key]], expected[[key]])) {
      add(key, if (key == "id") "dataset_id" else key)
    }
  }

  entries <- purrr::keep(descriptor[["licenses"]] %||% list(), is.list)
  if (nzchar(license) && !.ms_is_review_placeholder(license)) {
    known <- tryCatch(.ms_license_descriptor(license), error = function(cnd) NULL)
    carried <- purrr::some(entries, function(entry) {
      if (length(known) > 1L) {
        return(all(purrr::map_lgl(
          names(known), ~ .ms_descriptor_same(entry[[.x]], known[[.x]])
        )))
      }
      any(purrr::map_lgl(
        c("name", "title", "path"), ~ .ms_descriptor_same(entry[[.x]], license)
      ))
    })
    if (!carried) {
      add("licenses", "license")
      if (is.null(known)) {
        # A rewrite stops on this value, so the general advice leads nowhere.
        messages[[length(messages)]] <- sprintf(
          "%s `write_salmon_datapackage()` cannot write '%s' there. In dataset.csv, use %s.",
          messages[[length(messages)]], license, .ms_writable_licenses()
        )
      }
    }
  } else if (!nzchar(license) && length(entries) > 0L) {
    add("licenses", "license")
  }

  # The `dataset.csv` columns that an entry of `contributors` is built from
  # (`.ms_descriptor_apply_dataset_meta()`): the message names those, and
  # `dataset.csv` has no column called `contact`.
  contact_columns <- c(
    title = "contact_name", email = "contact_email", organization = "contact_org"
  )
  contributors <- purrr::keep(descriptor[["contributors"]] %||% list(), is.list)
  for (contributor in expected$contributors) {
    carried <- purrr::some(contributors, function(entry) {
      all(purrr::map_lgl(
        names(contributor), ~ .ms_descriptor_same(entry[[.x]], contributor[[.x]])
      ))
    })
    if (!carried) {
      columns <- if (identical(contributor$role, "creator")) {
        "creator"
      } else {
        unname(contact_columns[intersect(names(contact_columns), names(contributor))])
      }
      # "contact_name", or "contact_name, contact_email and contact_org".
      last <- length(columns)
      add("contributors", paste(
        c(if (last > 1L) paste(columns[-last], collapse = ", "), columns[[last]]),
        collapse = " and "
      ))
    }
  }

  # Carrying no temporal coverage is an omission; carrying another one is not.
  # Each bound is compared with its own cell and not with the builder's block,
  # which has no end where there is no start.
  temporal <- descriptor[["temporal"]]
  for (bound in intersect(names(temporal), c("start", "end"))) {
    cell <- paste0("temporal_", bound)
    if (!.ms_descriptor_same(
      temporal[[bound]], .ms_descriptor_temporal_text(dataset[[cell]][1])
    )) {
      add(paste0("temporal.", bound), cell)
    }
  }
  messages
}

.ms_descriptor_metadata_file_differences <- function(resources, path) {
  files <- paste0(
    "metadata/",
    c("dataset.csv", "tables.csv", "column_dictionary.csv", "codes.csv")
  )
  files <- files[file.exists(file.path(path, files))]
  listed <- purrr::map_chr(resources, ~ .ms_descriptor_text(.x[["path"]]))
  sprintf(
    "datapackage.json has no resource for %s.", setdiff(files, listed)
  )
}

.ms_descriptor_table_differences <- function(resources, table, dictionary) {
  table_id <- .ms_scalar_text(table$table_id)
  file_name <- .ms_scalar_text(table$file_name)
  if (!nzchar(table_id) || !nzchar(file_name)) {
    return(NULL)
  }
  there <- purrr::keep(resources, ~ .ms_descriptor_same(.x[["path"]], file_name))
  # Two tables with the same data can share a file, and each has its own entry.
  resource <- purrr::detect(there, ~ .ms_descriptor_same(.x[["name"]], table_id))
  if (is.null(resource) && length(there) > 0L) {
    resource <- there[[1]]
  }
  if (is.null(resource)) {
    return(sprintf(
      "datapackage.json has no resource for table '%s' at '%s', which metadata/tables.csv declares.",
      table_id, file_name
    ))
  }
  where <- sprintf("datapackage.json resource '%s'", table_id)
  messages <- character()
  add <- function(text, ...) {
    messages <<- c(messages, paste(where, sprintf(text, ...)))
  }

  expected <- .ms_descriptor_apply_resource_meta(list(schema = list()), table)
  if (!.ms_descriptor_same(resource[["name"]], table_id)) {
    add("is not named by its table_id.")
  }
  for (key in c("title", "description")) {
    if (!is.null(resource[[key]]) &&
        !.ms_descriptor_same(resource[[key]], expected[[key]])) {
      add(
        "%s does not match metadata/tables.csv %s.", key,
        if (key == "title") "table_label" else key
      )
    }
  }
  # Frictionless also allows a path or a URL here; the specification does not.
  schema <- resource[["schema"]]
  if (!is.list(schema)) {
    add("has no inline schema.")
    return(messages)
  }
  key_of <- function(value) as.character(unlist(value))
  if (!identical(
    key_of(schema[["primaryKey"]]), key_of(expected$schema$primaryKey)
  )) {
    add("primaryKey does not match metadata/tables.csv primary_key.")
  }

  rows <- dictionary[dictionary$table_id %in% table_id, , drop = FALSE]
  fields <- purrr::keep(schema[["fields"]] %||% list(), is.list)
  if (!identical(
    purrr::map_chr(fields, ~ .ms_descriptor_text(.x[["name"]])),
    vapply(rows$column_name, .ms_scalar_text, character(1), USE.NAMES = FALSE)
  )) {
    add("does not list the columns of metadata/column_dictionary.csv in its order.")
    return(messages)
  }
  core <- c("name", "title", "type", "description", "constraints")
  optional <- .ms_descriptor_optional_field_keys()
  for (index in seq_along(fields)) {
    field <- fields[[index]]
    row <- rows[index, , drop = FALSE]
    column <- .ms_scalar_text(rows$column_name[[index]])
    entry <- .ms_descriptor_field_entry(row)
    differs <- c(
      purrr::keep(
        c("title", "type", "description"),
        ~ !.ms_descriptor_same(field[[.x]], entry[[.x]])
      ),
      # A carried key holds the value of its cell, and a blank cell is carried
      # blank. A key with a null value is carried too.
      purrr::keep(
        intersect(optional, names(field)),
        ~ !.ms_descriptor_same(field[[.x]], .ms_meta_cell(row, .x))
      )
    )
    constraints <- field[["constraints"]]
    required <- is.list(constraints) && isTRUE(constraints[["required"]])
    if (!identical(required, isTRUE(entry$constraints$required))) {
      differs <- c(differs, "constraints.required")
    }
    if (length(differs) > 0L) {
      add(
        "field '%s' does not match metadata/column_dictionary.csv: %s.",
        column, paste(differs, collapse = ", ")
      )
    }
    unknown <- setdiff(names(field), c(core, optional))
    if (length(unknown) > 0L) {
      # The two places where sdp-0.2.0 had the method of a column. The rewrite
      # that every one of these findings advises drops both.
      custom <- field[["custom"]]
      methods <- list(
        field[["method_iri"]],
        if (is.list(custom)) custom[["iAdopt:methodIri"]]
      )
      # The keys are a person's text, so they are arguments and not the format.
      add(
        paste0(
          "field '%s' has a key that a field entry may not have: %s. ",
          "Besides %s, it may have only %s.%s"
        ),
        column, paste(unknown, collapse = ", "), paste(core, collapse = ", "),
        paste(optional, collapse = ", "),
        if (all(purrr::map_lgl(methods, .ms_descriptor_blank))) {
          ""
        } else {
          paste(
            " Run migrate_sdp_methods() before a rewrite, which would lose the",
            "method: it moves the method to metadata/tables.csv."
          )
        }
      )
    }
  }
  messages
}

# A table the CSVs no longer declare: a reader of the descriptor alone, which is
# what a Frictionless tool is, still sees it.
.ms_descriptor_undeclared_tables <- function(resources, tables) {
  declared <- vapply(
    as.character(tables$file_name), .ms_scalar_text, character(1),
    USE.NAMES = FALSE
  )
  listed <- purrr::map_chr(
    purrr::keep(resources, .ms_descriptor_is_data_table),
    ~ .ms_descriptor_text(.x[["path"]])
  )
  listed <- listed[!is.na(listed)]
  # Two tables can share a file, so the entries at a declared path are counted.
  surplus <- purrr::keep(
    unique(listed[listed %in% declared]), ~ sum(listed == .x) > sum(declared == .x)
  )
  c(
    sprintf(
      "datapackage.json lists a table at '%s', which metadata/tables.csv does not declare.",
      listed[!listed %in% declared]
    ),
    sprintf(
      "datapackage.json lists more tables at '%s' than metadata/tables.csv declares there.",
      surplus
    )
  )
}
