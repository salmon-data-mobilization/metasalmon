#' Infer a starter dictionary from a data frame
#'
#' Proposes a starter dictionary (column dictionary schema) from raw data by
#' guessing column types, roles, and basic metadata.
#'
#' @param df A data frame or tibble to analyze. Or, when provided as a named list of data frames,
#'   `infer_dictionary()` infers each table and returns a combined dictionary.
#' @param guess_types Logical; if `TRUE` (default), infer value types from data.
#' @param dataset_id Character; dataset identifier (default: "dataset-1").
#' @param table_id Character; table identifier (default: "table_1").
#' @param seed_semantics Logical; if `TRUE`, run `suggest_semantics()` and attach
#'   the resulting `semantic_suggestions` attribute to the returned dictionary.
#' @param semantic_sources Character vector of vocabulary sources passed to
#'   `suggest_semantics()` when `seed_semantics = TRUE`. Omitted values use
#'   role-aware defaults; explicitly supplied values are a strict allowlist for
#'   initial and retry retrieval.
#' @param semantic_max_per_role Maximum number of suggestions retained per I-ADOPT
#'   role when seeding suggestions. Default: `1`.
#' @param seed_verbose Logical; if TRUE, print a short progress message while
#'   seeding semantic suggestions.
#' @param seed_codes Optional `codes.csv`-style tibble forwarded to
#'   `suggest_semantics()` when `seed_semantics = TRUE`.
#' @param seed_table_meta Optional `tables.csv`-style tibble forwarded to
#'   `suggest_semantics()` when `seed_semantics = TRUE`.
#' @param seed_dataset_meta Optional `dataset.csv`-style tibble forwarded to
#'   `suggest_semantics()` when `seed_semantics = TRUE`.
#' @param llm_assess Logical; if `TRUE`, run the optional LLM shortlist
#'   assessment inside `suggest_semantics()`. The LLM and context options below
#'   take effect only when `seed_semantics = TRUE`; supplying them with
#'   `seed_semantics = FALSE` emits a warning and is otherwise ignored.
#' @param llm_provider LLM provider preset forwarded to `suggest_semantics()`.
#' @param llm_model Optional LLM model identifier forwarded to
#'   `suggest_semantics()`.
#' @param llm_api_key Optional API key override forwarded to
#'   `suggest_semantics()`.
#' @param llm_base_url Optional OpenAI-compatible base URL forwarded to
#'   `suggest_semantics()`.
#' @param llm_reasoning_effort Optional reasoning-effort hint forwarded to
#'   `suggest_semantics()` when using the OpenAI provider.
#' @param llm_top_n Maximum number of retrieved candidates sent to the LLM per
#'   target.
#' @param llm_context_files Optional character vector of local context file
#'   paths forwarded to `suggest_semantics()` when `llm_assess = TRUE`. Pass
#'   file paths, not parsed data frames, XML documents, or R Markdown objects.
#'   See `suggest_semantics()` for supported file types, including HTML, DOCX,
#'   `.R`, `.Rmd`, `.qmd`, PDF, and Excel context files.
#' @param llm_context_text Optional inline context snippets forwarded to
#'   `suggest_semantics()`.
#' @param llm_timeout_seconds Timeout for each LLM request in seconds.
#' @param llm_request_fn Advanced/test hook overriding the low-level
#'   OpenAI-compatible request function.
#'
#' @return A tibble with dictionary schema columns in canonical Salmon Data
#'   Package order: `dataset_id`, `table_id`, `column_name`, `column_label`,
#'   `column_description`, `term_iri`, `property_iri`, `entity_iri`,
#'   `constraint_iri`, `statistical_modifier_iri`, `unit_label`, `unit_iri`, `term_type`,
#'   `value_type`, `column_role`, `required`. With semantic seeding, suggestions
#'   are attached as `semantic_suggestions`; with explicit LLM review, the
#'   30-column target summaries are attached as `semantic_llm_assessments`.
#'
#' @export
#'
#' @examples
#' df <- data.frame(
#'   species = c("Coho", "Chinook"),
#'   count = c(100, 200),
#'   date = as.Date(c("2024-01-01", "2024-01-02"))
#' )
#' dict <- infer_dictionary(df)
#'
#' \dontrun{
#' # Optional: seed semantic suggestions from vocabulary services
#' # (SMN is queried first; GCDFO is a distinct DFO-specific source)
#' dict <- infer_dictionary(
#'   df,
#'   seed_semantics = TRUE,
#'   semantic_sources = c("smn", "gcdfo", "ols", "nvs")
#' )
#' suggestions <- attr(dict, "semantic_suggestions")
#' }
infer_dictionary <- function(df, guess_types = TRUE, dataset_id = "dataset-1", table_id = "table_1",
                            seed_semantics = FALSE, semantic_sources = c("smn", "gcdfo", "ols", "nvs"), semantic_max_per_role = 1,
                            seed_verbose = TRUE,
                            seed_codes = NULL,
                            seed_table_meta = NULL,
                            seed_dataset_meta = NULL,
                            llm_assess = FALSE,
                            llm_provider = c("openai", "openrouter", "openai_compatible", "chapi"),
                            llm_model = NULL,
                            llm_api_key = NULL,
                            llm_base_url = NULL,
                            llm_reasoning_effort = NULL,
                            llm_top_n = 5L,
                            llm_context_files = NULL,
                            llm_context_text = NULL,
                            llm_timeout_seconds = 60,
                            llm_request_fn = NULL) {
  # The in-package model call is deprecated (S16 step 1); one warning per
  # top-level call, after the opt-in warnings, and one even when
  # `seed_semantics = FALSE` leaves the options unused. See
  # R/semantic-review-deprecation.R.
  llm_deprecation_depth <- .ms_llm_deprecation_enter()
  llm_deprecation_triggered <- .ms_llm_deprecation_triggered(environment())
  on.exit(
    .ms_llm_deprecation_exit(llm_deprecation_depth, "infer_dictionary", llm_deprecation_triggered),
    add = TRUE
  )
  semantic_sources <- .ms_forward_semantic_sources(
    semantic_sources,
    omitted = missing(semantic_sources)
  )
  llm_review <- .ms_llm_review_plan(
    seed_semantics = seed_semantics,
    semantic_max_per_role = semantic_max_per_role,
    llm_assess = llm_assess,
    llm_provider = llm_provider,
    llm_model = llm_model,
    llm_api_key = llm_api_key,
    llm_base_url = llm_base_url,
    llm_reasoning_effort = llm_reasoning_effort,
    llm_top_n = llm_top_n,
    llm_context_files = llm_context_files,
    llm_context_text = llm_context_text,
    llm_timeout_seconds = llm_timeout_seconds,
    llm_request_fn = llm_request_fn
  )

  if (is.list(df) && !inherits(df, "data.frame")) {
    resources <- df
    if (length(resources) == 0) {
      cli::cli_abort("{.arg df} must be a non-empty list of data frames or a single data frame")
    }

    if (is.null(names(resources)) || any(names(resources) == "")) {
      cli::cli_abort("{.arg df} list inputs must be named by table_id")
    }

    bad_resource <- vapply(resources, function(x) !inherits(x, "data.frame"), logical(1))
    if (any(bad_resource)) {
      bad <- which(bad_resource)
      cli::cli_abort("All items in {.arg df} must be data frames. Invalid entries at: {.val {bad}}")
    }

    if (anyDuplicated(names(resources)) > 0) {
      cli::cli_abort("{.arg df} table_id names must be unique")
    }

    dict <- .ms_infer_resource_dictionary(
      resources = resources,
      guess_types = guess_types,
      dataset_id = dataset_id,
      semantic_sources = semantic_sources,
      # Preserve the widened shortlist if child seeding is ever enabled.
      semantic_max_per_role = llm_review$semantic_max_per_role,
      seed_verbose = seed_verbose
    )

    artifact_context <- .ms_infer_resource_artifact_context(
      resources = resources,
      dataset_id = dataset_id,
      seed_codes = seed_codes,
      seed_table_meta = seed_table_meta,
      seed_dataset_meta = seed_dataset_meta,
      mode = "dictionary"
    )
    table_meta <- artifact_context$table_meta
    codes <- artifact_context$codes
    dataset_meta <- artifact_context$dataset_meta

    if (isTRUE(seed_semantics)) {
      if (seed_verbose) {
        cli::cli_alert_info("Seeding semantic suggestions during infer_dictionary().")
      }
      suggest_args <- list(
        df = resources,
        dict = dict,
        sources = semantic_sources,
        max_per_role = llm_review$semantic_max_per_role,
        codes = codes,
        table_meta = table_meta,
        dataset_meta = dataset_meta
      )
      suggest_args <- c(suggest_args, llm_review$suggest_args)
      dict <- do.call(suggest_semantics, suggest_args)
      attr(dict, "inferred_table_meta") <- artifact_context$inferred_table_meta
      attr(dict, "inferred_codes") <- artifact_context$inferred_codes
      attr(dict, "inferred_dataset_meta") <- artifact_context$inferred_dataset_meta
      attr(dict, "inferred_resources") <- artifact_context$inferred_resources
    }

    dict <- .ms_fill_review_placeholders_dictionary(dict)
    dict
  } else {
    if (!inherits(df, "data.frame")) {
      cli::cli_abort("{.arg df} must be a data frame or tibble")
    }

    col_names <- names(df)
    n_cols <- length(col_names)

    # Initialize dictionary structure
    dict <- tibble::tibble(
      dataset_id = rep(dataset_id, n_cols),
      table_id = rep(table_id, n_cols),
      column_name = col_names,
      column_label = col_names,
      column_description = rep(NA_character_, n_cols),
      term_iri = rep(NA_character_, n_cols),
      property_iri = rep(NA_character_, n_cols),
      entity_iri = rep(NA_character_, n_cols),
      constraint_iri = rep(NA_character_, n_cols),
      statistical_modifier_iri = rep(NA_character_, n_cols),
      unit_label = rep(NA_character_, n_cols),
      unit_iri = rep(NA_character_, n_cols),
      term_type = rep(NA_character_, n_cols),
      value_type = rep(NA_character_, n_cols),
      column_role = rep(NA_character_, n_cols),
      required = rep(NA, n_cols)
    )

    if (guess_types) {
      # Infer value types from data
      for (i in seq_along(col_names)) {
        col <- df[[col_names[i]]]
        dict$value_type[i] <- infer_value_type(col)
        dict$column_role[i] <- infer_column_role(col_names[i], col)
        dict$required[i] <- .ms_infer_required_flag(col_names[i], col, dict$column_role[i])
      }
      dict <- .ms_promote_paired_value_unit_measurements(dict, df)
    }

    if (isTRUE(seed_semantics)) {
      if (seed_verbose) {
        cli::cli_alert_info("Seeding semantic suggestions during infer_dictionary().")
      }
      suggest_args <- list(
        df = df,
        dict = dict,
        sources = semantic_sources,
        max_per_role = llm_review$semantic_max_per_role,
        codes = seed_codes,
        table_meta = seed_table_meta,
        dataset_meta = seed_dataset_meta
      )
      suggest_args <- c(suggest_args, llm_review$suggest_args)
      dict <- do.call(suggest_semantics, suggest_args)
      if (!is.null(seed_table_meta)) {
        attr(dict, "seed_table_meta") <- seed_table_meta
      }
      if (!is.null(seed_codes)) {
        attr(dict, "seed_codes") <- seed_codes
      }
      if (!is.null(seed_dataset_meta)) {
        attr(dict, "seed_dataset_meta") <- seed_dataset_meta
      }
    }

    dict <- .ms_fill_review_placeholders_dictionary(dict)
    dict
  }
}

.ms_humanize_identifier <- function(x) {
  x <- gsub("[-_]+", " ", as.character(x))
  x <- gsub("\\s+", " ", x)
  trimws(x)
}

.ms_titleize_identifier <- function(x) {
  humanized <- .ms_humanize_identifier(x)
  ifelse(
    is.na(humanized) | humanized == "",
    humanized,
    tools::toTitleCase(humanized)
  )
}

.ms_fill_review_placeholders_dictionary <- function(dict) {
  dict <- tibble::as_tibble(dict)

  blank_desc <- is.na(dict$column_description) | trimws(dict$column_description) == ""
  if (any(blank_desc)) {
    dict$column_description[blank_desc] <- sprintf(
      "MISSING DESCRIPTION: define what '%s' means in table '%s'.",
      dict$column_name[blank_desc],
      dict$table_id[blank_desc]
    )
  }

  dict
}

.ms_fill_review_placeholders_table_meta <- function(table_meta) {
  table_meta <- tibble::as_tibble(table_meta)

  blank_label <- is.na(table_meta$table_label) | trimws(table_meta$table_label) == ""
  if (any(blank_label)) {
    table_meta$table_label[blank_label] <- .ms_titleize_identifier(table_meta$table_id[blank_label])
  }

  blank_desc <- is.na(table_meta$description) | trimws(table_meta$description) == ""
  if (any(blank_desc)) {
    table_meta$description[blank_desc] <- sprintf(
      "MISSING DESCRIPTION: describe what each row in table '%s' represents.",
      table_meta$table_id[blank_desc]
    )
  }

  if ("observation_unit" %in% names(table_meta)) {
    blank_obs <- is.na(table_meta$observation_unit) | trimws(table_meta$observation_unit) == ""
    if (any(blank_obs)) {
      table_meta$observation_unit[blank_obs] <- sprintf(
        "MISSING METADATA: describe the observation unit for table '%s'.",
        table_meta$table_id[blank_obs]
      )
    }
  }

  table_meta
}

.ms_fill_review_placeholders_dataset_meta <- function(dataset_meta) {
  dataset_meta <- tibble::as_tibble(dataset_meta)

  blank_title <- is.na(dataset_meta$title) | trimws(dataset_meta$title) == ""
  if (any(blank_title)) {
    dataset_meta$title[blank_title] <- .ms_titleize_identifier(dataset_meta$dataset_id[blank_title])
  }

  blank_description <- is.na(dataset_meta$description) | trimws(dataset_meta$description) == ""
  if (any(blank_description)) {
    dataset_meta$description[blank_description] <- sprintf(
      "MISSING DESCRIPTION: describe the contents and purpose of dataset '%s'.",
      dataset_meta$dataset_id[blank_description]
    )
  }

  blank_creator <- is.na(dataset_meta$creator) | trimws(dataset_meta$creator) == ""
  if (any(blank_creator)) {
    dataset_meta$creator[blank_creator] <- "MISSING METADATA: add creator, team, or originating program."
  }

  blank_contact_name <- is.na(dataset_meta$contact_name) | trimws(dataset_meta$contact_name) == ""
  if (any(blank_contact_name)) {
    dataset_meta$contact_name[blank_contact_name] <- "MISSING METADATA: add primary contact name or team."
  }

  blank_contact_email <- is.na(dataset_meta$contact_email) | trimws(dataset_meta$contact_email) == ""
  if (any(blank_contact_email)) {
    dataset_meta$contact_email[blank_contact_email] <- "MISSING METADATA: add primary contact email."
  }

  # No licence placeholder. The SDP specification makes `license` recommended
  # rather than required (smn-data-pkg pull request 12; Brett, 2026-09-26:
  # most datasets assign none), and only the rights holder can grant one, so a
  # blank licence is itself the statement that none was granted. A prompt there
  # would be text that strict validation refuses in a field that may stay
  # empty. Every prompt above fills a field the schema requires.

  blank_spec_version <- is.na(dataset_meta$spec_version) | trimws(dataset_meta$spec_version) == ""
  if (any(blank_spec_version)) {
    dataset_meta$spec_version[blank_spec_version] <- .ms_sdp_profile_version()
  }

  dataset_meta
}

.ms_promote_paired_value_unit_measurements <- function(dict, df) {
  if (!inherits(df, "data.frame") || nrow(dict) == 0) {
    return(dict)
  }

  out <- dict
  df_names <- names(df)
  if (length(df_names) == 0) {
    return(out)
  }

  for (i in seq_len(nrow(out))) {
    role <- tolower(as.character(out$column_role[[i]] %||% ""))
    if (!role %in% c("attribute", "categorical")) {
      next
    }

    col_name <- out$column_name[[i]]
    if (is.na(col_name) || !grepl("value$", col_name, ignore.case = TRUE)) {
      next
    }

    if (!col_name %in% df_names || !.ms_values_look_numericish(df[[col_name]])) {
      next
    }

    stem <- sub("value$", "", col_name, ignore.case = TRUE)
    sibling_hits <- df_names[tolower(df_names) == paste0(tolower(stem), "unit")]
    if (length(sibling_hits) == 0) {
      next
    }

    sibling_name <- sibling_hits[[1]]
    sibling_values <- as.character(df[[sibling_name]])
    sibling_values <- trimws(sibling_values[!is.na(sibling_values)])
    sibling_values <- sibling_values[nzchar(sibling_values)]
    if (length(sibling_values) == 0) {
      next
    }

    unique_units <- unique(sibling_values)
    if (length(unique_units) > 10) {
      next
    }

    out$column_role[[i]] <- "measurement"
  }

  out
}

infer_table_metadata_from_resources <- function(resources, dataset_id = "dataset-1") {
  table_meta <- purrr::map_dfr(names(resources), function(tab_id) {
    df <- resources[[tab_id]]
    col_names <- names(df)

    id_candidates <- col_names[grepl("(^|_)id$|_id$|^id_", tolower(col_names))]
    id_col <- id_candidates[vapply(id_candidates, function(column_name) {
      values <- df[[column_name]]
      text_values <- as.character(values)
      complete <- !any(is.na(values)) &&
        !any(is.na(text_values)) &&
        all(nzchar(trimws(text_values)))
      complete && !anyDuplicated(text_values)
    }, logical(1))]
    primary_key <- if (length(id_col) > 0) id_col[[1]] else NA_character_

    tibble::tibble(
      dataset_id = dataset_id,
      table_id = tab_id,
      file_name = file.path("data", paste0(tab_id, ".csv")),
      table_label = .ms_titleize_identifier(tab_id),
      description = NA_character_,
      observation_unit = NA_character_,
      observation_unit_iri = NA_character_,
      primary_key = primary_key
    )
  })

  .ms_fill_review_placeholders_table_meta(.ms_normalize_table_meta(table_meta))
}

infer_codes_from_resources <- function(resources, dataset_id = "dataset-1") {
  code_tables <- purrr::map_dfr(names(resources), function(tab_id) {
    df <- resources[[tab_id]]
    col_names <- names(df)

    cols <- col_names[vapply(df, function(v) {
      inherits(v, "factor") || inherits(v, "character")
    }, logical(1))]

    if (length(cols) == 0) {
      return(tibble::tibble())
    }

    codes <- purrr::map_dfr(cols, function(col_name) {
      # The one code-list decision this package makes; `infer_column_role()`
      # reads the same helper so the dictionary row it types and the code rows
      # seeded here cannot disagree (backlog #95).
      vals <- .ms_code_list_values(df[[col_name]])
      if (length(vals) == 0) {
        return(tibble::tibble())
      }

      tibble::tibble(
        dataset_id = dataset_id,
        table_id = tab_id,
        column_name = col_name,
        code_value = vals,
        code_label = vals,
        code_description = NA_character_,
        vocabulary_iri = NA_character_,
        term_iri = NA_character_,
        term_type = NA_character_
      )
    })

    .ms_normalize_codes(codes)
  })

  .ms_normalize_codes(code_tables)
}

# Is each column name an administrative date: when a row was processed,
# entered, created, modified, loaded or checked, rather than when the thing it
# describes was observed? Temporal coverage reads observation dates only
# (hub item B-440). Glued spellings count too: `DateCreated`, `processdate`,
# `lastmodified`, `CREATED_DTT`.
#
# `entry` and `entered` are administrative only on their own or as "data
# entry", because `river_entry_date` and `fw_entry_date` are when fish entered
# fresh water, which is an observation.
.ms_is_administrative_date_column <- function(column_names) {
  admin_words <- c(
    "process", "processed", "processing",
    "create", "created", "creation",
    "modify", "modified", "modification", "mod",
    "update", "updated",
    "edit", "edited",
    "load", "loaded",
    "import", "imported",
    "insert", "inserted",
    "upload", "uploaded",
    "submit", "submitted", "submission",
    "receive", "received", "receipt",
    "qc", "verify", "verified", "verification",
    "audit", "audited",
    "export", "exported"
  )
  entry_words <- c("entry", "entered")
  date_words <- c("date", "time", "timestamp", "datetime", "dt", "dtt", "on", "at", "day")
  # Strip the date part of a glued token, so `datecreated` reads `created`.
  strip_date_affix <- function(tokens) {
    tokens <- sub("^last", "", tokens)
    tokens <- sub("^(date|time|dt)", "", tokens)
    sub("(date|timestamp|time|dtt|dt|on|at)$", "", tokens)
  }

  vapply(as.character(column_names), function(name) {
    if (is.na(name)) {
      return(FALSE)
    }
    spaced <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", name, perl = TRUE)
    tokens <- strsplit(tolower(spaced), "[^a-z0-9]+")[[1]]
    tokens <- tokens[nzchar(tokens)]
    if (length(tokens) == 0) {
      return(FALSE)
    }
    cores <- strip_date_affix(tokens)

    if (any(tokens %in% admin_words | cores %in% admin_words)) {
      return(TRUE)
    }
    is_entry <- tokens %in% entry_words | cores %in% entry_words
    if (!any(is_entry)) {
      return(FALSE)
    }
    # Any other word qualifies the entry (`river`, `fw`), so it is a date
    # something was observed entering, not a data-entry date.
    is_filler <- tokens %in% c(date_words, "data", "last") | cores == ""
    all(is_entry | is_filler)
  }, logical(1), USE.NAMES = FALSE)
}

# Longitudes that are all positive inside the mirror image of the North
# American salmon range are the shape a dropped minus sign takes: British
# Columbia lakes read as lon=122..137, lat=48..60 land in Asia. The same
# numbers are right for data from Japan or the Russian Far East, so the sign is
# never flipped; the extent gets a review note the user must resolve
# (hub item B-440). The longitude floor of 50 keeps Europe east of Greenwich
# (Norway, the Baltic) out of the window.
#
# Retires when: the spatial extent is inferred from coordinates that declare
# their own sign convention (a geometry with a coordinate reference system, or
# an explicit hemisphere column), so a bare positive number is no longer the
# only evidence of where the data are.
.ms_longitude_sign_is_suspect <- function(lons, lats) {
  lon_window <- c(50, 180)
  lat_window <- c(30, 75)
  length(lons) > 0 && length(lats) > 0 &&
    min(lons) >= lon_window[[1]] && max(lons) <= lon_window[[2]] &&
    min(lats) >= lat_window[[1]] && max(lats) <= lat_window[[2]]
}

# The calendar dates the text values of one column start with, for temporal
# coverage. Five spellings are read, each anchored at the start of the value
# and each with a year that cannot be mistaken for a day: `2001-05-06`,
# `05/06/2001` (month first), `2001/05/06`, `06-May-2001` and `06-May-01`. A
# value in any other spelling, or one that names no real calendar day,
# contributes nothing, and what follows the date (a time, a zone) is ignored.
#
# This replaces three readings that were wrong (hub items B-606 and B-607):
# - `as.Date(values, format = NULL)` raises "invalid 'format' argument" for
#   every input, and the error was swallowed, so ISO dates held as text, the
#   commonest spelling there is, never gave any coverage;
# - `%Y/%m/%d` read the day-first `25/12/2001` as the year 25, because
#   `strptime()` takes "25" for a year and stops at the first two digits of
#   "2001"; a day-first date is now left alone, since `03/04/2001` cannot be
#   told from a month-first one;
# - `%d-%b-%y` read `5-jun-2001` as 2020, and `%b` is the month in the
#   session's locale, so the same file gave different coverage on two machines.
#
# Month names are matched against the twelve English abbreviations in any
# letter case, whatever the locale. A two-digit year is 1969 to 2068, the
# POSIX reading `%y` gave. metasalmonpy's `metadata._text_date()` is the same
# rule.
.ms_temporal_coverage_text_dates <- function(values) {
  none <- as.Date(character())
  values <- as.character(values)
  values <- values[!is.na(values)]
  if (length(values) == 0) {
    return(none)
  }
  values <- sub("^[ \t\r\n]+", "", values, useBytes = TRUE)
  month_names <- c(
    "jan", "feb", "mar", "apr", "may", "jun",
    "jul", "aug", "sep", "oct", "nov", "dec"
  )
  spellings <- list(
    list(pattern = "^([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})(?![0-9])", year = 1L, month = 2L, day = 3L),
    list(pattern = "^([0-9]{1,2})/([0-9]{1,2})/([0-9]{4})(?![0-9])", year = 3L, month = 1L, day = 2L),
    list(pattern = "^([0-9]{4})/([0-9]{1,2})/([0-9]{1,2})(?![0-9])", year = 1L, month = 2L, day = 3L),
    list(pattern = "^([0-9]{1,2})-([A-Za-z]{3})-([0-9]{4})(?![0-9])", year = 3L, month = 2L, day = 1L, month_name = TRUE),
    list(pattern = "^([0-9]{1,2})-([A-Za-z]{3})-([0-9]{2})(?![0-9])", year = 3L, month = 2L, day = 1L, month_name = TRUE, short_year = TRUE)
  )
  dates <- vector("list", length(spellings))
  for (i in seq_along(spellings)) {
    spelling <- spellings[[i]]
    found <- regmatches(
      values,
      regexec(spelling$pattern, values, perl = TRUE, useBytes = TRUE)
    )
    found <- found[lengths(found) == 4L]
    if (length(found) == 0) {
      next
    }
    parts <- do.call(rbind, found)
    year <- as.integer(parts[, spelling$year + 1L])
    if (isTRUE(spelling$short_year)) {
      year <- year + ifelse(year >= 69L, 1900L, 2000L)
    }
    month <- if (isTRUE(spelling$month_name)) {
      match(tolower(parts[, spelling$month + 1L]), month_names)
    } else {
      as.integer(parts[, spelling$month + 1L])
    }
    day <- as.integer(parts[, spelling$day + 1L])
    text <- rep(NA_character_, length(year))
    real <- !is.na(month) & year >= 1L
    text[real] <- sprintf("%04d-%02d-%02d", year[real], month[real], day[real])
    # A day that does not exist (30 February, month 13) parses to NA here.
    dates[[i]] <- as.Date(text, format = "%Y-%m-%d")
  }
  dates <- do.call(c, dates[!vapply(dates, is.null, logical(1))])
  if (is.null(dates)) {
    return(none)
  }
  dates[!is.na(dates)]
}

# The first and last day of the years in a column of year numbers. Brett ruled
# on 2026-12-30 that a column of year numbers can set the start and the end of
# the temporal coverage (hub item B-615). A year column meets three tests, the
# same three in metasalmonpy's `metadata._year_column_dates()`:
# - its name says year: a word of it is `year`, `years`, `yr` or `yrs`, or
#   ends in `year`, as in `brood_year`, `RETURN_YR` and `broodyear`.
#   `yearly_catch` does not say year;
# - every present value is year-shaped, a whole number from 1800 to 2500;
# - `infer_column_role()` types it `temporal`, which leaves out an identifier
#   such as `year_id`.
# The earliest year gives its 1 January and the latest its 31 December, because
# a year of data runs to the end of that year. An administrative column such as
# `process_year` gives nothing, as an administrative date gives nothing.
.ms_year_column_dates <- function(name, col) {
  none <- as.Date(character())
  if (is.null(col) || inherits(col, c("Date", "POSIXt"))) {
    return(none)
  }
  if (.ms_is_administrative_date_column(name)) {
    return(none)
  }
  words <- .ms_name_words(.ms_name_tokens(name))
  says_year <- words %in% c("year", "years", "yr", "yrs") | endsWith(words, "year")
  if (!any(says_year)) {
    return(none)
  }
  if (!.ms_values_look_yearish(col) ||
      !identical(infer_column_role(name, col), "temporal")) {
    return(none)
  }
  years <- as.integer(trimws(as.character(col[!is.na(col)])))
  years <- years[!is.na(years)]
  as.Date(c(
    sprintf("%04d-01-01", min(years)),
    sprintf("%04d-12-31", max(years))
  ))
}

infer_dataset_metadata_from_resources <- function(resources, dataset_id = "dataset-1") {
  # The dates one column contributes to temporal coverage. A date or date-time
  # column contributes its dates and a text column the dates its values are
  # spelled as. A column of numbers contributes no date, whatever it is called:
  # `survey_count` and `yearly_catch` match the name test below, and a number
  # is not a date (hub items B-606 and B-607). A column of year numbers is read
  # by `.ms_year_column_dates()`, for a table that has no date.
  parse_date_values <- function(x) {
    if (inherits(x, "Date")) {
      return(x)
    }
    if (inherits(x, "POSIXt")) {
      return(as.Date(x))
    }
    if (is.character(x) || is.factor(x)) {
      return(.ms_temporal_coverage_text_dates(x))
    }
    as.Date(character())
  }

  date_candidates <- unlist(
    purrr::map(resources, function(df) {
      date_cols <- names(df)[
        grepl("date|time|timestamp|dtt|obsdate|survey|year", tolower(names(df)))
      ]
      # Temporal coverage is when the data were observed, so a date that
      # records when a row was processed, entered or edited is left out: a
      # `process_date` from 2017 put `temporal_end` eighteen years after a
      # 1977-1999 survey stopped (hub item B-440). With only such dates there
      # is no coverage to infer, and the field stays blank for the user.
      date_cols <- date_cols[!.ms_is_administrative_date_column(date_cols)]
      dates <- unlist(
        lapply(
          date_cols,
          function(col) parse_date_values(df[[col]])
        )
      )
      dates <- dates[!is.na(dates)]
      if (length(dates) == 0) {
        # A table with no date to read falls back on its year columns (hub
        # item B-615). Dates come first where there are any: they say when the
        # observations were made, and a year column beside them may be a brood
        # year or a return year that reaches outside them.
        dates <- unlist(
          lapply(
            names(df),
            function(col) .ms_year_column_dates(col, df[[col]])
          )
        )
      }
      dates
    }),
    recursive = TRUE
  )
  if (length(date_candidates) > 0) {
    date_candidates <- as.Date(date_candidates, origin = "1970-01-01")
  }
  date_candidates <- date_candidates[!is.na(date_candidates)]
  temporal_start <- if (length(date_candidates) > 0) min(date_candidates) else as.Date(NA)
  temporal_end <- if (length(date_candidates) > 0) max(date_candidates) else as.Date(NA)

  lat_cols <- c()
  lon_cols <- c()
  for (df in resources) {
    nms <- tolower(names(df))
    lat_cols <- c(lat_cols, names(df)[grepl("(^|_)lat(itude)?($|_)", nms)])
    lon_cols <- c(lon_cols, names(df)[grepl("(^|_)lon|(^|_)long(itude)?($|_)", nms)])
  }

  lats <- unlist(lapply(resources, function(df) {
    values <- df[intersect(lat_cols, names(df))]
    as.numeric(unlist(values))
  }))
  lons <- unlist(lapply(resources, function(df) {
    values <- df[intersect(lon_cols, names(df))]
    as.numeric(unlist(values))
  }))
  lats <- lats[!is.na(lats)]
  lons <- lons[!is.na(lons)]

  spatial_extent <- if (length(lats) > 0 && length(lons) > 0) {
    # With the two options that the text of a number follows at their default.
    # Under `options(OutDec = ",")` the text was "lon=-123,5..-122,25", where
    # the comma also divides the two ranges, and under a negative `scipen` it
    # had exponents (hub B-591). So the text is the one of a session with the
    # default options, in each session: 15 significant digits, which is also
    # what metasalmonpy writes (`_extent_coordinate()` in its `metadata.py`).
    rlang::with_options(
      OutDec = ".",
      scipen = 0,
      glue::glue("lon={min(lons)}..{max(lons)}, lat={min(lats)}..{max(lats)}")
    )
  } else {
    NA_character_
  }
  # A `REVIEW REQUIRED:` note, not a warning, so it stays in dataset.csv where
  # strict validation, review_metadata() and the setters already find every
  # unresolved placeholder. The inferred extent stays in the note, unflipped.
  if (.ms_longitude_sign_is_suspect(lons, lats)) {
    spatial_extent <- sprintf(
      paste(
        "REVIEW REQUIRED: every longitude is positive (%s), which places the",
        "data in the eastern hemisphere. Western-hemisphere longitudes are",
        "negative, so check the sign in the source data, then replace this",
        "note with the confirmed extent."
      ),
      spatial_extent
    )
  }

  keywords <- unique(
    unlist(
      lapply(resources, function(df) {
        trimws(gsub("_", " ", names(df)))
      }),
      recursive = TRUE
    )
  )

  dataset_meta <- tibble::tibble(
    dataset_id = dataset_id,
    title = NA_character_,
    description = NA_character_,
    creator = NA_character_,
    contact_name = NA_character_,
    contact_email = NA_character_,
    license = NA_character_,
    contact_org = NA_character_,
    contact_position = NA_character_,
    # These are `Date` objects computed by `min()`/`max()` over dates parsed out
    # of the user's own columns, and they are written straight into
    # `metadata/dataset.csv` and from there into EML `calendarDate` and EDH
    # `gml:beginPosition`. Plain `as.character()` drops the year padding on
    # every platform (see R/platform-time.R), which would put `999-01-01` into
    # package bytes and an invalid `xs:date` into the XML.
    temporal_start = .ms_iso_character(temporal_start),
    temporal_end = .ms_iso_character(temporal_end),
    spatial_extent = spatial_extent,
    dataset_type = NA_character_,
    source_citation = NA_character_,
    update_frequency = NA_character_,
    topic_categories = NA_character_,
    keywords = paste(utils::head(keywords, 8L), collapse = "; "),
    security_classification = NA_character_,
    provenance_note = NA_character_,
    created = NA_character_,
    modified = NA_character_,
    spec_version = NA_character_
  )

  .ms_fill_review_placeholders_dataset_meta(dataset_meta)
}

#' Infer value type from a column
#'
#' @param col A column vector
#' @return Character string indicating the value type
#' @noRd
infer_value_type <- function(col) {
  # POSIXt first: it is the narrower test, and collapsing it to "date" meant
  # "datetime" was never inferred and timestamps round-tripped as dates.
  if (inherits(col, "POSIXt")) {
    return("datetime")
  }
  if (inherits(col, "Date")) {
    return("date")
  }
  if (inherits(col, "logical")) {
    return("boolean")
  }
  if (inherits(col, "integer")) {
    return("integer")
  }
  if (inherits(col, "numeric")) {
    return("number")
  }
  if (inherits(col, "factor")) {
    return("string")
  }
  if (inherits(col, "character")) {
    return("string")
  }
  "string"  # Default fallback
}

# The SDP `value_type` vocabulary, mirroring the enum in
# inst/extdata/schema/frictionless/metadata/column_dictionary.schema.json.
.ms_value_types <- function() {
  c("string", "integer", "number", "boolean", "date", "datetime")
}

# The double nearest to each decimal text, or `NA` for a text that is not a
# plain decimal number: an optional sign, digits with an optional decimal point
# (".5" and "5." too), and an optional exponent. Spaces around the text are
# ignored. A number too large for a double is `Inf`, and one too small is 0.
#
# Neither `readr::parse_double()` nor `as.numeric()` gives the nearest double
# for every text. readr 2.2.0 with vroom 1.7.1 uses only the first 18 digit
# characters of a plain number, and reads 13 in 100 of the ratios that it
# wrote itself as a double up to 44 steps away. `as.numeric()` rounds twice
# where it uses `long double`, and gives the double beside the nearest one for
# about 1 text in 7,500 of up to 15 digits.
#
# Two readers are exact, and each text goes to one of them:
# - Up to 15 digits, and a power of ten up to 22. The digits are a whole number
#   below 2^53 and the power of ten is exact, so one multiplication or one
#   division rounds once. Ordinary data stops here.
# - Every other text goes to `jsonlite::fromJSON()` as digits and an exponent.
#   That text has no decimal point, so `LC_NUMERIC` cannot change the result.
#   The size of the number is known before, so an exponent of any length does
#   not reach the parser.
#
# Retire this function when `readr::parse_double()` reads every digit of a
# number and rounds to the nearest double.
.ms_nearest_double <- function(text) {
  text <- trimws(as.character(text))
  distinct <- unique(text)
  # Possessive quantifiers ("++", "?+", "*+"): PCRE does not try a run of
  # digits again at each shorter length. Without them a cell of some thousand
  # digits and then a letter stops at the match limit of PCRE with a warning.
  distinct <- distinct[grepl(
    "^[+-]?(?:[0-9]++[.]?+[0-9]*+|[.][0-9]++)(?:[eE][+-]?[0-9]++)?$",
    distinct,
    perl = TRUE
  )]
  mantissa <- distinct
  exponent <- numeric(length(distinct))
  mark <- regexpr("[eE]", distinct)
  marked <- which(mark > 0L)
  mantissa[marked] <- substr(distinct[marked], 1L, mark[marked] - 1L)
  exponent[marked] <- as.numeric(
    substring(distinct[marked], mark[marked] + 1L)
  )
  point <- regexpr(".", mantissa, fixed = TRUE)
  exponent <- exponent - (point > 0L) * (nchar(mantissa) - point)
  figures <- gsub("[-+.]", "", mantissa, perl = TRUE)

  # `cumprod()` and not `10^(0:22)`: each product is exact, and `pow()` does
  # not promise that on every platform.
  tens <- cumprod(c(1, rep(10, 22L)))
  short <- nchar(figures) <= 15L & abs(exponent) <= 22
  move <- ifelse(short, exponent, 0)
  value <- as.numeric(figures) * tens[pmax(move, 0) + 1] /
    tens[pmax(-move, 0) + 1]

  long <- which(!short)
  if (length(long) > 0L) {
    figures <- sub("^0+", "", figures[long])
    # The number is below 10^size and not below 10^(size - 1). The largest
    # double is below 1e309, and half of the smallest one is above 1e-324.
    size <- nchar(figures) + exponent[long]
    value[long] <- ifelse(nzchar(figures) & size > 309, Inf, 0)
    inside <- which(nzchar(figures) & size <= 309 & size >= -324)
    json <- sprintf(
      "%se%d",
      figures[inside],
      as.integer(exponent[long][inside])
    )
    # In blocks, so that one string stays far below 2^31 bytes.
    blocks <- split(json, cumsum(nchar(json) + 1) %/% 1e8)
    value[long[inside]] <- unlist(lapply(blocks, function(block) {
      as.numeric(
        jsonlite::fromJSON(paste0("[", paste(block, collapse = ","), "]"))
      )
    }), use.names = FALSE)
  }
  negative <- startsWith(distinct, "-")
  value[negative] <- -value[negative]
  value[match(text, distinct)]
}

# The number of each text. `read` says which texts are numbers, so no text
# becomes a number or stops being one. The value is the nearest double wherever
# the text is a plain decimal number, and what `read` gave for the other text
# that readr accepts: a sign with no digits after the mark ("1e+").
#
# d, f, l or s as the exponent mark, in upper or lower case, is no number, as
# it is none to metasalmonpy. readr reads each of these eight marks: "1d5" is
# 100000 and "1d400" is about 1e307. `as.numeric()` reads none of them (R 4.6.2
# gives `NA` for "1d5"), so only readr's answer changes (hub B-592).
#
# The readr locale is given, so a session default with another decimal mark
# changes nothing.
.ms_read_number_text <- function(
    text,
    read = function(text) readr::parse_double(text, locale = readr::locale())) {
  values <- suppressWarnings(read(text))
  nearest <- .ms_nearest_double(text)
  exact <- !is.na(values) & !is.na(nearest)
  values[exact] <- nearest[exact]
  values[grepl("^\\s*[+-]?[0-9.]+[dDfFlLsS][+-]?[0-9]*\\s*$", text)] <- NA
  values
}

# Whether `x` is a column of numbers that `.ms_number_tokens()` renders.
# `integer64` is not: only bit64's own method knows what its bits mean.
.ms_is_plain_number <- function(x) {
  is.numeric(x) && !inherits(x, "integer64")
}

# The text that `as.character()` gives a number in a session with the default
# options of R, in each session. That text follows two options: 100000 is
# "1e+05", and "100000" under `scipen = 100`; 12 is "1.2e+01" under
# `scipen = -9`; and 0.5 is "0,5" under `OutDec = ","`. Where such a text goes
# to a file, the file differed from one session to the next (hub B-591).
#
# This is the text that the file had before in a session with the default
# options, so that file does not change. It has 15 significant digits and it
# can have an exponent. The one plain text of a number is another one:
# `.ms_number_tokens()`.
.ms_default_number_text <- function(numbers) {
  rlang::with_options(OutDec = ".", scipen = 0, as.character(numbers))
}

# `as.character()` of a value of any class, with the text of a number as
# `.ms_default_number_text()` gives it. For a place that made its text with
# `as.character()`: what it gets in a session with the default options is what
# it got before.
.ms_default_text <- function(value) {
  if (.ms_is_plain_number(value)) {
    return(.ms_default_number_text(value))
  }
  as.character(value)
}

# One canonical text key per value, so a parsed data column and a raw
# `codes.csv` token compare symmetrically. Without this, `"0.10"` read back as
# a double stringifies to `"0.1"` and `100000` to `"1e+05"`, and a package
# fails validation against its own codes list.
#
# Each value has its own text: `.ms_format_number_token()` renders the
# distinct values, and no value takes digits from its neighbours.
.ms_canonical_value_tokens <- function(x, value_type) {
  value_type <- tolower(trimws(as.character(value_type %||% "")))
  if (length(value_type) != 1L || is.na(value_type) || !nzchar(value_type)) {
    value_type <- "string"
  }

  # One render-time coercion, per type, at the top -- so the `string` return and
  # the unparseable fallback below key a `Date` the same way the `date` branch
  # does, and the same way `write_salmon_datapackage()` spells it on disk.
  # `as.character()` here keyed a `Date` column declared `value_type =
  # "string"` as "999-01-01" while the CSV written from that same column reads
  # back "0999-01-01", so an in-memory frame and its own written package
  # disagreed about whether a data value was listed in `codes.csv`
  # (backlog #93 item 5). Inert for character input, which is every on-disk
  # path. metasalmonpy has no such split: its `original` is `str(value)`, which
  # is pure Python and padded for both `date` and `datetime`.
  original <- trimws(.ms_canonical_character(x))
  if (identical(value_type, "string") || !value_type %in% .ms_value_types()) {
    # A number in a text column is compared by its plain text, which is the
    # text that the writer gives it in the file and in `codes.csv`.
    # `as.character()` made "1e+05" of 100000 (hub B-577). What has no plain
    # text (`NaN`) keeps the text that it had.
    if (.ms_is_plain_number(x)) {
      tokens <- .ms_number_tokens(as.numeric(x))
      tokens[is.na(tokens)] <- original[is.na(tokens)]
      return(tokens)
    }
    return(original)
  }

  parsed <- if (is.character(x)) {
    suppressWarnings(switch(
      value_type,
      integer  = .ms_read_number_text(original),
      number   = .ms_read_number_text(original),
      boolean  = readr::parse_logical(original),
      date     = readr::parse_date(original),
      datetime = readr::parse_datetime(original),
      original
    ))
  } else {
    x
  }

  # A column that is no number under a number type (a Date, a factor, a
  # logical) keeps the text that `format()` gives each of its values, as it
  # did when `.ms_format_number_token()` took one value of each class.
  number_key <- function(parsed) {
    if (.ms_is_plain_number(parsed)) {
      return(.ms_format_number_token(parsed))
    }
    vapply(parsed, function(value) {
      if (is.na(value)) {
        return(NA_character_)
      }
      if (!is.finite(value)) {
        return(as.character(value))
      }
      format(value, scientific = FALSE, trim = TRUE, digits = 17, decimal.mark = ".")
    }, character(1), USE.NAMES = FALSE)
  }
  rendered <- switch(
    value_type,
    integer  = number_key(parsed),
    number   = number_key(parsed),
    boolean  = ifelse(is.na(parsed), NA_character_, ifelse(parsed, "TRUE", "FALSE")),
    # `.ms_iso_date()` rather than `format(parsed, "%Y-%m-%d")`: glibc does not
    # zero-pad `%Y`, so year 1 keyed as "1-01-01" on Linux and "0001-01-01" on
    # macOS. See R/platform-time.R.
    date     = .ms_iso_date(parsed),
    # Microsecond ISO, widened only when that would lose information. %S alone
    # collapses distinct sub-second timestamps; %OS6 alone still collapses
    # anything finer than a microsecond. Appending the exact epoch value in that
    # case keeps the key injective while every realistic timestamp -- whole
    # seconds through microseconds -- keeps its readable form. Both sides run
    # through this function, so the padded form stays symmetric.
    datetime = vapply(parsed, .ms_format_datetime_token, character(1), USE.NAMES = FALSE),
    original
  )

  # Unparseable input keeps its original text rather than collapsing to NA, so a
  # genuine mismatch still reads as a mismatch.
  rendered <- as.character(rendered)
  unresolved <- is.na(rendered) & !is.na(original) & nzchar(original)
  rendered[unresolved] <- original[unresolved]
  rendered
}

# The significant decimal digits of a numeric token, without its sign, its
# leading zeros, its trailing zeros and its exponent. Two tokens are the same
# number exactly when they have the same sign, the same digits here and the
# same `.ms_numeric_token_exponent()`.
.ms_numeric_token_figures <- function(tokens) {
  digits <- sub("[eE].*$", "", trimws(as.character(tokens)))
  digits <- gsub("[^0-9]", "", digits)
  digits <- sub("^0+", "", digits)
  digits <- sub("0+$", "", digits)
  digits[is.na(tokens)] <- ""
  digits
}

# How many significant digits a numeric token carries. A double reliably
# round-trips 15 significant decimal digits, so a token carrying more may not
# survive the conversion -- "0.12345678901234567" and "0.12345678901234566" are
# the same double, and "9007199254740993" and "9007199254740992" are too.
.ms_numeric_token_precision <- function(tokens) {
  nchar(.ms_numeric_token_figures(tokens))
}

# Shortest decimal representation that reads back as exactly this double, for
# each of `values`, in the notation R chooses (the normalizer expands
# scientific form).
#
# Neither obvious shortcut works. `format(scientific = FALSE)` expands the exact
# binary value, so 1e308 renders as 100000000000000006097..., which differs from
# a token that round-trips perfectly. `as.character()` is not reliably shortest
# either -- it renders 1e-300 as "9.99999999999999e-301". Widening until the
# value round-trips is the only dependable way to get the canonical form.
#
# Two arguments of `format()` keep the session out of the answer:
# - `decimal.mark`, which defaults to `getOption("OutDec")`. Under
#   `options(OutDec = ",")` this rendered "1,5", which no reader and no
#   normalizer understands, so exact values were reported as beyond precision.
# - `scientific = 0L`, which is `scipen`. R writes a whole number from 2^53 with
#   all its digits (90071992547409904) or with an exponent (1e+23), by which is
#   shorter, and `scipen` moves that choice. The choice decides which text of
#   such a number `.ms_numeric_tokens_lossy()` accepts.
#
# `format()` is called for one value at a time: on a vector it gives every
# element the digits that the longest one needs.
.ms_shortest_round_trip <- function(values) {
  tokens <- as.character(values)
  rest <- which(is.finite(values))
  for (digits in 15:17) {
    if (length(rest) == 0L) {
      break
    }
    tokens[rest] <- vapply(
      values[rest],
      format,
      character(1),
      digits = digits,
      trim = TRUE,
      decimal.mark = ".",
      scientific = 0L,
      USE.NAMES = FALSE
    )
    rest <- rest[.ms_nearest_double(tokens[rest]) != values[rest]]
  }
  tokens
}

# Plain decimal text of finite numbers at `digits` significant digits.
#
# `sprintf()` rounds the binary value correctly and reads neither `OutDec` nor
# `scipen`. "%g" drops trailing zeros and writes an exponent for a number below
# 0.0001 or with more integer digits than `digits`; the exponent is taken away
# here by moving the decimal point in the text, so no arithmetic touches the
# digits.
.ms_plain_number <- function(numbers, digits) {
  text <- sprintf(paste0("%.", digits, "g"), numbers)
  scientific <- grepl("e", text, fixed = TRUE)
  if (!any(scientific)) {
    return(text)
  }
  mantissa <- sub("e.*$", "", text[scientific])
  exponent <- as.integer(sub("^.*e", "", text[scientific]))
  figures <- gsub("[-.]", "", mantissa)
  # "%g" writes a positive exponent only when it is at least `digits`, so all
  # the figures are in the integer part and the rest of it is zeros.
  body <- ifelse(
    exponent < 0L,
    paste0("0.", strrep("0", pmax(-exponent - 1L, 0L)), figures),
    paste0(figures, strrep("0", pmax(exponent - nchar(figures) + 1L, 0L)))
  )
  text[scientific] <- paste0(ifelse(startsWith(mantissa, "-"), "-", ""), body)
  text
}

# The one text of each number: what the package writes for a number that
# becomes text (a code in `metadata/codes.csv`, a number in a text column),
# what it compares such a text with, and what a message shows. No option of
# the session changes it.
#
# Below 1e16 it is the shortest plain decimal that reads back as this double:
# 15 significant digits, else 16, else 17. `.ms_nearest_double()` is the
# reader, as it is for the data file, and it reads one double from a text. So
# the token is the text that the data file held when that was the shortest
# one, and two doubles that differ never get one token. Ordinary data costs
# one rendering and one read.
#
# From 1e16 it is the one text without an exponent that the reader accepts for
# a whole number that large: the plain form of `.ms_shortest_round_trip()`
# (`.ms_numeric_tokens_lossy()`). That is every digit where R writes the
# number that way (2^70 is 1180591620717411303424), and the shortest digits
# with zeros where R writes an exponent (1e23 is 100000000000000000000000, and
# not 99999999999999991611392, which a data file cannot hold as a number).
# metasalmonpy gives every digit, up to 28.
#
# -0 and 0 are equal and are both "0". `NA` and `NaN` have no token.
#
# `.ms_format_number_token()` gives the same text below 1e16, and from there
# the text that the semantic review packet has always had.
.ms_number_tokens <- function(numbers) {
  tokens <- rep(NA_character_, length(numbers))
  known <- !is.na(numbers)
  tokens[known & numbers == Inf] <- "Inf"
  tokens[known & numbers == -Inf] <- "-Inf"
  tokens[known & numbers == 0] <- "0"
  finite <- is.finite(numbers) & numbers != 0
  large <- finite & abs(numbers) >= 1e16
  tokens[large] <- .ms_normalize_decimal_token(
    .ms_shortest_round_trip(numbers[large])
  )
  rows <- which(finite & !large)
  for (digits in 15:17) {
    if (length(rows) == 0L) {
      break
    }
    tokens[rows] <- .ms_plain_number(numbers[rows], digits)
    rows <- rows[.ms_nearest_double(tokens[rows]) != numbers[rows]]
  }
  tokens
}

# Canonical plain-decimal form of a numeric token, computed by string
# manipulation so it is exact at any magnitude: "1e5" -> "100000",
# "0.10" -> "0.1", "1e-400" -> "0.000...1". Used to compare a token against the
# shortest round-trip rendering of the double it parsed to, which is the only
# way to decide representability without proxies.
.ms_normalize_decimal_token <- function(tokens) {
  x <- trimws(as.character(tokens))
  x[is.na(x)] <- ""
  negative <- grepl("^-", x)
  x <- sub("^[+-]", "", x)

  has_exponent <- grepl("[eE]", x)
  exponent <- rep(0, length(x))
  exponent[has_exponent] <- suppressWarnings(as.numeric(
    sub("^.*[eE]([+-]?[0-9]+)$", "\\1", x[has_exponent])
  ))
  exponent[is.na(exponent)] <- 0

  mantissa <- sub("[eE].*$", "", x)
  integer_part <- sub("[.].*$", "", mantissa)
  fraction_part <- ifelse(grepl("[.]", mantissa), sub("^[^.]*[.]", "", mantissa), "")
  digits <- paste0(integer_part, fraction_part)
  point <- nchar(integer_part) + exponent

  vapply(seq_along(digits), function(i) {
    value <- digits[i]
    at <- point[i]
    if (!grepl("^[0-9]+$", value) || !nzchar(value)) {
      return(NA_character_)
    }
    # Refuse to materialise an unbounded expansion. `1e1000000000` would ask
    # `strrep()` for a billion zeros and take the process down; anything this
    # far outside the double range is decided by magnitude before it gets here,
    # and NA propagates as "not equal", so refusing is safe.
    if (!is.finite(at) || abs(at) > 1000L || nchar(value) + abs(at) > 2000L) {
      return(NA_character_)
    }
    if (at <= 0) {
      value <- paste0(strrep("0", 1L - at), value)
      at <- 1L
    }
    if (at > nchar(value)) {
      value <- paste0(value, strrep("0", at - nchar(value)))
    }
    whole <- sub("^0+(?=.)", "", substr(value, 1L, at), perl = TRUE)
    fraction <- sub("0+$", "", substr(value, at + 1L, nchar(value)))
    if (!nzchar(gsub("0", "", paste0(whole, fraction)))) {
      return("0")
    }
    out <- if (nzchar(fraction)) paste0(whole, ".", fraction) else whole
    if (negative[i]) paste0("-", out) else out
  }, character(1))
}

# Base-10 exponent of a numeric token, i.e. the `e` in `d.ddd x 10^e`. Returns
# NA for a zero or non-numeric token, where magnitude is not meaningful.
.ms_numeric_token_exponent <- function(tokens) {
  x <- trimws(as.character(tokens))
  x[is.na(x)] <- ""
  x <- sub("^[+-]", "", x)

  explicit <- suppressWarnings(as.numeric(
    ifelse(grepl("[eE]", x), sub("^.*[eE]([+-]?[0-9]+)$", "\\1", x), "0")
  ))
  explicit[is.na(explicit)] <- 0

  mantissa <- sub("[eE].*$", "", x)
  integer_part <- sub("[.].*$", "", mantissa)
  fraction_part <- ifelse(grepl("[.]", mantissa), sub("^[^.]*[.]", "", mantissa), "")

  integer_significant <- sub("^0+", "", integer_part)
  fraction_leading_zeros <- nchar(fraction_part) - nchar(sub("^0+", "", fraction_part))

  exponent <- ifelse(
    nzchar(integer_significant),
    nchar(integer_significant) - 1L,
    -(fraction_leading_zeros + 1L)
  ) + explicit

  # A token with no significant digit at all is zero; magnitude does not apply.
  exponent[!nzchar(gsub("[^1-9]", "", mantissa))] <- NA_real_
  exponent
}

# Which tokens do not survive conversion to a double, decided by comparing the
# token against the texts of the value it parsed to.
#
# Digit counts and exponent bounds were proxies and misclassified in both
# directions: `1234567890123456` has 16 digits but is below 2^53 and exactly
# representable, while `9e308` has exponent 308 and still overflows. Only the
# round trip settles it.
#
# The fast path exists because that comparison is string work. Fifteen
# significant digits inside a comfortable magnitude always round-trip, so
# ordinary data never reaches the exact comparison.
#
# `values` is the tokens again, or the number that each token was read as.
.ms_numeric_tokens_lossy <- function(tokens, values, present) {
  lossy <- rep(FALSE, length(tokens))
  figures <- .ms_numeric_token_figures(tokens)
  digits <- nchar(figures)
  exponent <- .ms_numeric_token_exponent(tokens)

  # Fifteen significant digits always round-trip, but only below the exact
  # integer range: `90071992547409900` has 15 significant digits once trailing
  # zeros are dropped and still parses to 90071992547409904. So the fast path is
  # bounded above by exponent 15 (|value| < 2^53) as well as below.
  certain <- present & digits <= 15L &
    (is.na(exponent) | (exponent <= 15L & exponent >= -290L))
  suspect <- which(present & !certain)
  if (length(suspect) == 0L) {
    return(lossy)
  }

  token <- tokens[suspect]
  parsed <- values[suspect]
  if (!is.numeric(parsed)) {
    # `as.numeric()` says which of these texts is a number, as it did when it
    # also gave the value.
    parsed <- .ms_read_number_text(parsed, as.numeric)
  }
  token_exponent <- exponent[suspect]

  # Magnitude decides overflow and underflow without touching the token text
  # -- which matters, because an exponent like 1e9 must never reach the decimal
  # normalizer.
  lost <- !is.finite(parsed) | (parsed == 0 & !is.na(token_exponent))

  # Beyond |exponent| 290 the token is treated as unrepresentable everywhere,
  # rather than asking this platform whether it can verify the round trip.
  #
  # That question does not have a portable answer: near the subnormal boundary
  # macOS cannot round-trip 1e-300 through any of 15..17 significant digits and
  # `readr::parse_double()` disagrees with `as.numeric()`, while on Linux both
  # agree and the value converts cleanly. Deciding per-platform would make the
  # same package validate in one place and fail in another -- the exact class of
  # defect this release exists to remove. A fixed band costs only that tokens
  # like 1e308, which no salmon dataset carries, keep their exact text.
  out_of_band <- !is.na(token_exponent) & abs(token_exponent) > 290L

  kept <- rep(FALSE, length(token))
  remaining <- which(!lost & !out_of_band)

  # A token is the number when it is what a writer of 15, 16 or 17 significant
  # digits makes of it. `readr::write_csv()` writes 1.4748 as
  # 1.4748000000000001, for 1 to 3 in 1,000 numbers of four to six decimals, so
  # a package that this package wrote was refused (hub item B-583). `sprintf()`
  # rounds the binary value correctly and reads no option.
  #
  # Not for a whole number from 2^53 without an exponent: that can be a tag
  # number or another identifier, where every digit counts, so it has to be the
  # one text of the second rule. 251479239496275140 is refused, and
  # 2.5147923949627514e17 is the same double written as a measurement.
  value <- abs(parsed)
  open <- remaining[
    value[remaining] < 2^53 | grepl("[eE]", token[remaining])
  ]
  for (places in 16:14) {
    text <- sprintf("%.*e", places, value[open])
    kept[open] <-
      sub("0*e.*$", "", sub(".", "", text, fixed = TRUE)) ==
        figures[suspect][open] &
      as.numeric(sub("^.*e", "", text)) == token_exponent[open]
    open <- open[!kept[open]]
  }

  # Every other token has to be the shortest rendering that reads back as the
  # same double. The two texts decide, and no power of ten of the number is
  # compared first. `floor(log10())` is one too large for the last doubles
  # below a power of ten, so the whole number 9999999999999998 was refused;
  # and the exact power of ten of a double is one below that of its shortest
  # text where that text rounds up, as 1e23 does (hub B-592).
  strict <- remaining[!kept[remaining]]
  kept[strict] <- .ms_decimal_tokens_equal(
    .ms_normalize_decimal_token(token[strict]),
    .ms_normalize_decimal_token(.ms_shortest_round_trip(parsed[strict]))
  )

  lossy[suspect] <- !kept
  lossy
}

# Element-wise decimal equality that treats NA as "not equal", so an
# unnormalizable token is reported rather than silently accepted.
.ms_decimal_tokens_equal <- function(left, right) {
  !is.na(left) & !is.na(right) & left == right
}

# Significant fractional-second digits carried by a raw datetime token, with
# trailing zeros ignored: "…00.100000000Z" carries 1, "…00.100000010Z" carries 8.
.ms_datetime_token_precision <- function(tokens) {
  tokens <- as.character(tokens)
  fraction <- sub("^[^.]*(\\.([0-9]+))?.*$", "\\2", tokens)
  fraction[is.na(tokens)] <- ""
  nchar(sub("0+$", "", fraction))
}

# A datetime token is lossy when it carries more fractional precision than the
# canonical key renders. POSIXct is a double, so the collector has already
# discarded those digits by the time any value-level check could run -- the
# token text is the only remaining evidence.
# Spacing between adjacent representable doubles at a given magnitude. Fractional
# seconds finer than this cannot survive, which is why a fixed digit threshold is
# not enough: at year 2243 the spacing already exceeds one microsecond.
.ms_double_spacing <- function(value) {
  magnitude <- pmax(abs(value), .Machine$double.xmin)
  2^(floor(log2(magnitude)) - 52L)
}

.ms_format_datetime_token <- function(value) {
  if (is.na(value)) {
    return(NA_character_)
  }
  # `.ms_iso_stamp()` keeps `%OS6` -- which truncates rather than rounds -- in
  # strftime's hands and replaces only the year, which glibc leaves unpadded.
  # See R/platform-time.R.
  token <- .ms_iso_stamp(value, "-%m-%dT%H:%M:%OS6Z", tz = "UTC")
  seconds <- as.numeric(value)
  if (identical(seconds, round(seconds, 6))) {
    return(token)
  }
  # Finer than the rendered precision: keep the readable prefix and disambiguate
  # with the exact epoch value so two distinct instants cannot share a key.
  paste0(token, "@", .ms_format_number_token(seconds))
}

# The canonical key of each number in `values`: the shortest plain decimal that
# reads back as the same double. A fixed 15 significant digits collapses
# doubles that differ beyond it (0.1 and 0.1 + 1e-17 both render as "0.1"),
# which would let an unlisted value match a listed one; a fixed 17 never
# collides but renders 0.1 as "0.10000000000000001" in every error message.
#
# Below 1e16 it is the text of `.ms_number_tokens()`, which Python reads as the
# same number. This function used to ask `as.numeric()` whether a text reads
# back, and that reader is not exact in the last digit: 0.031891434880507497
# got "0.0318914348805075", which is another double (hub B-592).
#
# From 1e16 the text is every digit of the whole number, as `format()` writes
# it. It stays that text, because the `packet_id` of the semantic review packet
# is a hash of it. `scientific = FALSE` and `decimal.mark = "."` keep the
# session out of it: this is a key, and no text for a person.
#
# The distinct values are rendered, so a long column of few values costs what
# a short one costs.
.ms_format_number_token <- function(values) {
  values <- as.numeric(values)
  distinct <- unique(values)
  # `.ms_number_tokens()` renders only the values that take its text. Its text
  # from 1e16 is another one, and takes up to three renderings, each with an
  # exact read.
  large <- is.finite(distinct) & abs(distinct) >= 1e16
  tokens <- rep(NA_character_, length(distinct))
  tokens[!large] <- .ms_number_tokens(distinct[!large])
  tokens[large] <- vapply(distinct[large], function(value) {
    for (digits in 15:17) {
      token <- format(value, scientific = FALSE, trim = TRUE, digits = digits, decimal.mark = ".")
      if (identical(suppressWarnings(as.numeric(token)), value)) {
        return(token)
      }
    }
    token
  }, character(1))
  tokens[match(values, distinct)]
}

# Helper: tokenize column names for lightweight role inference heuristics.
.ms_name_tokens <- function(x) {
  text <- as.character(x %||% "")
  text[is.na(text)] <- ""
  text <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", text)
  text <- gsub("[._-]+", " ", text)
  text <- tolower(text)
  tokens <- unlist(strsplit(text, "\\s+"))
  tokens[nzchar(tokens)]
}

.ms_values_look_yearish <- function(col) {
  values <- as.character(col)
  values <- trimws(values[!is.na(values)])
  values <- values[nzchar(values)]
  if (length(values) == 0) {
    return(FALSE)
  }
  if (!all(grepl("^[12][0-9]{3}$", values))) {
    return(FALSE)
  }
  years <- suppressWarnings(as.integer(values))
  all(!is.na(years) & years >= 1800 & years <= 2500)
}

.ms_values_look_numericish <- function(col, min_fraction = 0.8) {
  if (inherits(col, c("integer", "numeric"))) {
    return(TRUE)
  }

  values <- as.character(col)
  values <- trimws(values[!is.na(values)])
  values <- values[nzchar(values)]
  if (length(values) == 0) {
    return(FALSE)
  }

  lowered <- tolower(values)
  missing_like <- lowered %in% c("na", "n/a", "nd", "null", "nil", "missing")
  values <- values[!missing_like]
  if (length(values) == 0) {
    return(FALSE)
  }

  normalized <- gsub(",", "", values, fixed = TRUE)
  normalized <- gsub("%", "", normalized, fixed = TRUE)
  normalized <- gsub("^[<>]=?\\s*", "", normalized)
  normalized <- trimws(normalized)
  parsed <- suppressWarnings(as.numeric(normalized))
  mean(!is.na(parsed)) >= min_fraction
}

# One decision, two consumers (backlog #95; ruled Q29, 2026-09-05).
#
# `infer_codes_from_resources()` seeds one `codes.csv` row per distinct value
# of every column this returns values for, and the specification's
# `codes_required_for_categorical_columns` rule binds a code list to
# `column_role = "categorical"`: `scripts/validate_package.py` in
# `smn-data-pkg` rejects every code row whose column is anything else.
# `infer_column_role()` therefore reads the SAME predicate instead of
# re-deriving "enumerable" on its own. The ruling put the correction in role
# inference with the seeder downstream of it, so the seeder's criterion is the
# definition and this helper is its only home: the two cannot drift unless one
# of them stops calling it.
#
# The threshold is the seeder's original `code_limits`, unchanged, and the
# values come back exactly as the seeder has always written them -- the
# `as.character()` of the non-missing cells, in first-occurrence order --
# because the `code_value` bytes of shipped packages depend on them.
#
# Blank text is not one of the values. The data file is read back with a blank
# cell as missing, so no data value could match its code row, and the
# specification's `code_value_required_without_vocabulary_iri` rule refuses the
# row (hub item B-48).
.ms_code_list_limit <- function() {
  30L
}

# The readr test mirrored by Python's _text_reads_as_dates() (B-188 / B-310).
# A date guess is shape-only, including an invalid calendar date. Date-times
# must actually parse; guess_parser() alone also guesses invalid date-times.
# Trim/drop blank text only for this decision, preserving emitted code bytes.
.ms_text_reads_as_dates <- function(values) {
  present <- trimws(values)
  present <- present[nzchar(present)]
  if (length(present) == 0L) {
    return(FALSE)
  }
  if (all(grepl("^[0-9]{4}[-/][0-9]{2}[-/][0-9]{2}$", present))) {
    return(TRUE)
  }
  # Ordinary codes are expected to fail this parser, and mean FALSE here.
  # This warning suppression retires if readr supplies a quiet predicate with
  # parse_datetime()'s acceptance rules. Literal "NA" is a present code value.
  parsed <- suppressWarnings(readr::parse_datetime(present, na = character()))
  all(!is.na(parsed))
}

.ms_code_list_values <- function(col, code_limit = .ms_code_list_limit()) {
  if (!(inherits(col, "factor") || inherits(col, "character"))) {
    return(character())
  }
  vals <- unique(stats::na.omit(as.character(col)))
  vals <- vals[nzchar(trimws(vals))]
  if (length(vals) == 0 || length(vals) > code_limit) {
    return(character())
  }
  # A factor declares code-list intent and is exempt, like Python Categorical.
  # The date exclusion retires when intent is declared for every column rather
  # than inferred from text; factors already supply that declaration.
  if (!inherits(col, "factor") && .ms_text_reads_as_dates(vals)) {
    return(character())
  }
  vals
}

.ms_values_form_code_list <- function(col, code_limit = .ms_code_list_limit()) {
  length(.ms_code_list_values(col, code_limit = code_limit)) > 0
}

# The whole words that mark a column name as a measurement. One home, because
# two predicates read it: `.ms_name_has_measurement_hint()` below, and
# `.ms_name_has_measurement_word()`, which is the narrower test the
# year-shaped value check in `infer_column_role()` yields to.
.ms_measurement_name_tokens <- function() {
  c(
    "count", "counts", "total", "totals", "number", "numbers", "amount", "quantity",
    "measure", "measurement", "measurements", "abundance", "abundances", "spawner", "spawners",
    "recruit", "recruits", "escapement", "escapements", "biomass", "density", "densities",
    "rate", "rates", "ratio", "ratios", "proportion", "proportions", "percent", "percentage",
    "length", "lengths", "weight", "weights", "temperature", "temperatures", "temp",
    "depth", "depths", "width", "widths", "height", "heights", "level", "levels",
    "discharge", "flow", "flows", "mortality"
  )
}

.ms_name_has_measurement_hint <- function(name_lower, name_tokens) {
  has_token_hint <- any(name_tokens %in% .ms_measurement_name_tokens())
  has_regex_hint <- grepl(
    "count|total|number|amount|quantity|measure|temp|temperature|depth|width|height|level|discharge|flow|mortality",
    name_lower
  )
  has_unit_hint <- grepl(
    "\\([^)]*(%|\u2030|\u00b0c|deg\\s*c|cms|m3/s|mm|cm|\\bm\\b|kg|g|mg/l|ug/l)[^)]*\\)",
    name_lower,
    perl = TRUE
  )

  has_token_hint || has_regex_hint || has_unit_hint
}

.ms_name_looks_identifierish <- function(name_tokens) {
  number_tokens <- c("number", "numbers", "no", "num")
  identifier_context_tokens <- c(
    "reference", "facility", "station", "site", "sample", "licence", "license",
    "permit", "record", "report", "release", "tag"
  )

  any(name_tokens %in% number_tokens) && any(name_tokens %in% identifier_context_tokens)
}

.ms_name_has_sample_size_hint <- function(name_tokens) {
  size_tokens <- c("size", "sizes")
  sample_context_tokens <- c("sample", "samples", "partition", "partitions")

  any(name_tokens %in% size_tokens) && any(name_tokens %in% sample_context_tokens)
}

# The whole words that mark a column name as a date or time. One home, because
# `infer_column_role()` reads it twice: against the name's tokens, and, with
# the plurals added, against its words when deciding whether year-shaped values
# may be overridden.
.ms_temporal_name_tokens <- function() {
  c("date", "dates", "time", "times", "timestamp", "timestamps", "datetime", "dtt", "year", "yr", "month", "day")
}

# The words of a column name. `.ms_name_tokens()` splits only at spaces, `.`,
# `_`, `-` and case changes, so `Water depth(mm)` gives the token `depth(mm)`
# and `adult/count` stays one token. This splits those tokens again at every
# other ASCII punctuation character. The characters are spelled out as ranges
# rather than written `[[:punct:]]`, so the split cannot vary with the locale,
# and a non-ASCII letter is never a boundary.
.ms_name_words <- function(name_tokens) {
  pieces <- strsplit(as.character(name_tokens), "[!-/:-@\\[-`{-~]+", perl = TRUE)
  words <- as.character(unlist(pieces))
  words[!is.na(words) & nzchar(words)]
}

# Measurement evidence made of whole words only: a measurement word, or a
# sample or partition size. It deliberately leaves out the two pattern tests in
# `.ms_name_has_measurement_hint()`, because both match names that are not
# measurements: the substring pattern finds `temp` inside `temporal_start`, and
# the unit pattern accepts any parenthetical containing a `g`, such as
# `Cohort (Aug)`. Those are tolerable where the hint only chooses among
# non-temporal roles, and not where it overrides a temporal signal, which is
# the one job this predicate has (backlog #53).
.ms_name_has_measurement_word <- function(name_words) {
  any(name_words %in% .ms_measurement_name_tokens()) ||
    .ms_name_has_sample_size_hint(name_words)
}

#' Infer column role from name and data
#'
#' @param col_name Column name
#' @param col Column vector
#' @return Character string indicating the column role
#' @noRd
infer_column_role <- function(col_name, col) {
  name_lower <- tolower(col_name)
  name_tokens <- .ms_name_tokens(col_name)

  # An embedded ID token can describe what a qualifier is about rather than
  # making the qualifier itself an identifier. For example,
  # `stock_ID_quality` records the quality of a stock-identification result.
  # Resolve that meaning before applying the broad ID-name heuristics below.
  identifier_qualifier_tokens <- c(
    "quality", "confidence", "accuracy", "grade", "score"
  )
  identifier_positions <- which(name_tokens %in% c("id", "key"))
  qualifier_positions <- which(name_tokens %in% identifier_qualifier_tokens)
  identifier_is_qualified <- length(identifier_positions) > 0L &&
    length(qualifier_positions) > 0L &&
    max(qualifier_positions) > max(identifier_positions)
  if (identifier_is_qualified) {
    if (inherits(col, "factor") || .ms_values_form_code_list(col)) {
      return("categorical")
    }
    return("attribute")
  }

  # Check for common identifier patterns
  if (grepl("^id$|_id$|^id_", name_lower)) {
    return("identifier")
  }
  if (grepl("^key$|_key$|^key_", name_lower)) {
    return("identifier")
  }
  if (any(name_tokens %in% c("id", "key")) || .ms_name_looks_identifierish(name_tokens)) {
    return("identifier")
  }

  # Check for date/time patterns in the name or the column type.
  temporal_tokens <- .ms_temporal_name_tokens()
  if (grepl("date|time|dtt|timestamp", name_lower) ||
      inherits(col, "Date") || inherits(col, "POSIXt") ||
      any(name_tokens %in% temporal_tokens)) {
    return("temporal")
  }

  # Year-shaped values -- every value a four-digit number from 1800 to 2500 --
  # are the one temporal signal that reads nothing but the values, and a count
  # or escapement column whose values all fall in that range has exactly that
  # shape. Typed temporal, such a column was dropped from the whole semantic
  # pipeline (backlog #53). So the value shape decides unless the name's words
  # include a measurement word and no date or time word; then the column goes
  # through the same checks below that it would with any other values.
  #
  # Words, split at punctuation as well as spaces (`.ms_name_words()`), so that
  # `Water depth(mm)` and `adult/count` are measurement names -- and so that a
  # time word hidden by punctuation still counts, as in `Escapement (yr)` and
  # `count/year`, which the token check above does not see. The time words
  # here include the plurals that check leaves out, so `escapement_years` stays
  # temporal as it always was. The plurals are not added to that check itself,
  # which also sees values off the year range, where a column counting days or
  # years is not a date. Whole words, not `.ms_name_has_measurement_hint()`:
  # measured 2026-09-24 over the 1,271 columns in the CSVs of metasalmon,
  # metasalmonpy, smn-data-pkg and salmon-domain-ontology, the only year-shaped
  # columns that hint would have moved were 18 `temporal_start` /
  # `temporal_end` columns, all rightly temporal, and the word test moves none.
  #
  # The words decide only whether the year shape may decide. The checks below
  # keep the coarser tokens, so a column this lets through is typed exactly as
  # it would be with values off the year range. Letting those checks read the
  # words too was tried (Codex review of #152, rounds 3 and 4): it forces every
  # check that outranks the measurement check to read them as well, and there
  # the split breaks units and rates. `Discharge (m3/day)`, `Escapement
  # (fish/yr)` and `Rate (per day)` became temporal, and `Fish (no./site)` an
  # identifier. That is a question about all of role inference, not this one.
  if (.ms_values_look_yearish(col)) {
    name_words <- .ms_name_words(name_tokens)
    time_words <- c(temporal_tokens, "years", "yrs", "months", "days")
    measurement_named <- .ms_name_has_measurement_word(name_words) &&
      !any(name_words %in% time_words)
    if (!measurement_named) {
      return("temporal")
    }
  }

  # Preserve explicit factor/categorical intent from the source data.
  if (inherits(col, "factor")) {
    return("categorical")
  }

  # Method/protocol-like fields are metadata, not measurements, even when
  # their names contain count/measure substrings (for example counting_method).
  method_tokens <- c(
    "method", "methods", "protocol", "protocols", "procedure", "procedures",
    "technique", "techniques", "gear", "enumeration"
  )
  if (any(name_tokens %in% method_tokens)) {
    # A method column whose values enumerate (ESTIMATE_METHOD,
    # ENUMERATION_METHODS) is a code list, and its procedures resolve through
    # `codes.csv$term_iri`; a free-text method note stays an attribute.
    return(if (.ms_values_form_code_list(col)) "categorical" else "attribute")
  }

  # Explicit sample-size / partition-size count fields should stay in the
  # measurement lane even when they lack generic count/amount tokens.
  if (.ms_name_has_sample_size_hint(name_tokens) && .ms_values_look_numericish(col)) {
    return("measurement")
  }

  # Check for measurement/quantity patterns. Wide real-world tables often hide
  # measurements behind unit-bearing headers or percent-like strings.
  if (.ms_name_has_measurement_hint(name_lower, name_tokens) && .ms_values_look_numericish(col)) {
    return("measurement")
  }

  # A string column whose non-missing values enumerate is a code list: the
  # seeder writes one `codes.csv` row per value, and the specification then
  # requires the column to be categorical (backlog #95). The identifier,
  # temporal and measurement checks above deliberately run first, so a key, a
  # date, or a unit-bearing or percent-like text column keeps its role even
  # when its values happen to repeat.
  if (.ms_values_form_code_list(col)) {
    return("categorical")
  }

  # Default to attribute
  "attribute"
}

.ms_infer_required_flag <- function(col_name, col, column_role = NA_character_) {
  if (is.na(column_role) || !nzchar(trimws(column_role))) {
    return(NA)
  }
  if (identical(column_role, "identifier")) {
    text_values <- as.character(col)
    has_missing_value <- any(is.na(col)) ||
      any(!is.na(text_values) & !nzchar(trimws(text_values)))
    if (has_missing_value) {
      return(NA)
    }
    return(TRUE)
  }

  # Respect the resolved role. An ID token can occur inside the name of a
  # non-identifier qualifier (for example, `stock_ID_quality`).
  NA
}

# The `column_dictionary.csv` IRI fields that `validate_dictionary()` sweeps for
# a `REVIEW:` marker. The list is FIXED rather than read from the schema's
# declared `*_iri` fields. A schema selected through the options can declare
# more, and strict validation does not refuse a marker in the extra ones.
#
# This is the only copy of the list, and two functions read it: the validator,
# and `review_metadata()`'s marker branch (`R/sdp-field-setters.R`). Sharing it
# is what makes the scan list a dictionary marker exactly where strict
# validation refuses one. The list used to be written out inside
# `validate_dictionary()`, while the scan read the schema's fields instead; the
# Codex review of #144 found that, under such a schema, the scan listed a
# marker strict validation accepted. Copying the six into the scan would have
# left two lists free to drift apart.
#
# Retires when strict validation reads the dictionary's IRI fields from the
# schema. Both functions then take the schema's list, and this helper is
# deleted.
.ms_dictionary_iri_fields <- function() {
  c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri", "statistical_modifier_iri")
}

# Reviewed and LLM-reviewed measurements can write several constraint IRIs in
# one dictionary cell, separated by semicolons. Trim ASCII spaces only beside
# separators: the producer writes `; `, while outer whitespace still makes an
# IRI malformed. Keep empty components, including a trailing one, so strict
# validation cannot accept an incomplete list.
.ms_constraint_iri_components <- function(value) {
  value <- as.character(value)[[1]]
  if (is.na(value) || !nzchar(value)) {
    return(value)
  }
  components <- strsplit(value, ";", fixed = TRUE)[[1]]
  if (endsWith(value, ";")) {
    components <- c(components, "")
  }
  if (length(components) > 1L) {
    before_separator <- seq_len(length(components) - 1L)
    after_separator <- seq.int(2L, length(components))
    components[before_separator] <- sub(" *$", "", components[before_separator])
    components[after_separator] <- sub("^ *", "", components[after_separator])
  }
  components
}

.ms_constraint_iri_has_review_marker <- function(value) {
  if (is.na(value)) {
    return(FALSE)
  }
  any(.ms_is_review_iri(.ms_constraint_iri_components(value)))
}

# measurement_columns_require_iadopt_fields, in the dictionary stage of the rule
# dispatch (`.ms_sdp_rule_checks()`). A measurement column may go without its
# I-ADOPT identifiers until final validation, and says so loudly meanwhile.
.ms_check_measurement_iris <- function(context) {
  dict <- context$dictionary
  measurement_rows <- !is.na(dict$column_role) & dict$column_role == "measurement"
  fields <- c("term_iri", "property_iri", "entity_iri", "unit_iri")
  missing_fields <- lapply(fields, function(field) {
    which(measurement_rows & (is.na(dict[[field]]) | dict[[field]] == ""))
  })
  names(missing_fields) <- fields
  missing_fields <- missing_fields[lengths(missing_fields) > 0L]
  if (length(missing_fields) == 0L) {
    return(invisible(TRUE))
  }

  if (isTRUE(context$require_iris)) {
    field <- names(missing_fields)[[1]]
    bad_rows <- missing_fields[[1]]
    cli::cli_abort(
      "Measurement columns require {.field {field}}; missing in rows {bad_rows}.",
      call = context$call
    )
  }

  missing_summary <- vapply(names(missing_fields), function(field) {
    rows <- missing_fields[[field]]
    sprintf(
      "%s: %s", field,
      paste0(sprintf("%s (rows %s)", dict$column_name[rows], rows), collapse = ", ")
    )
  }, character(1), USE.NAMES = FALSE)

  if (identical(context$message_mode, "review_ready")) {
    missing_lines <- c(
      "Some measurement semantic IRI fields are still blank in this review-ready package.",
      "i" = "That does not block review-ready creation, but those gaps must be filled before final validation or publication.",
      " " = paste("  ", .ms_cli_escape(missing_summary), collapse = "\n"),
      "i" = "Review {.file metadata/column_dictionary.csv} first (and {.file metadata/tables.csv} if present), then fill the remaining gaps there."
    )
    if (isTRUE(context$semantics_seeded)) {
      missing_lines <- c(
        missing_lines,
        "i" = "Use {.file semantic_suggestions.csv} only as fallback context when you want more detail or a better match; there is no need to rerun {.fn suggest_semantics} before the initial review pass."
      )
    } else {
      missing_lines <- c(
        missing_lines,
        "i" = "If you want candidate IRIs later, run {.fn suggest_semantics} or recreate the package with {.code seed_semantics = TRUE} before final validation."
      )
    }
    cli::cli_inform(missing_lines)
  } else {
    cli::cli_warn(c(
      "Hey, you definitely should fill those out before publishing.",
      "x" = "Missing semantic fields for measurement columns:",
      " " = paste("  ", .ms_cli_escape(missing_summary), collapse = "\n"),
      "i" = "Next step: run {.fn suggest_semantics} to generate semantic candidates, then set term_iri, property_iri, entity_iri, and unit_iri for your measurement fields.",
      "i" = "See {.url https://salmon-data-mobilization.github.io/metasalmon/articles/reusing-standards-salmon-data-terms.html} for how to choose IRI values."
    ))
  }
  invisible(TRUE)
}

# statistical_modifier_is_variable_identity: the shape. Whether the vocabulary
# calls it a modifier is `.ms_check_modifier_concepts()`.
.ms_check_modifier_shape <- function(context) {
  if (isTRUE(context$require_iris)) {
    .ms_assert_dictionary_iri_shape(
      context$dictionary, "statistical_modifier_iri", context$call
    )
  }
  invisible(TRUE)
}

# The REVIEW and exact NA/empty checks own those states. Every other semantic
# IRI, including whitespace-only text and optional constraint/modifier slots,
# must have the same absolute-IRI shape used by the package's other IRI
# validators. Check the rendered value rather than a trimmed copy: leading
# whitespace is part of the malformed value, even when it is not ASCII.
.ms_assert_dictionary_iri_shape <- function(dict, field, call = parent.frame()) {
  vals <- as.character(dict[[field]])
  populated <- !is.na(vals) & vals != ""
  if (identical(field, "constraint_iri")) {
    marked <- vapply(
      vals, .ms_constraint_iri_has_review_marker, logical(1),
      USE.NAMES = FALSE
    )
    shape_ok <- vapply(vals, function(value) {
      if (is.na(value) || value == "") {
        return(FALSE)
      }
      all(.ms_absolute_iri_shape(.ms_constraint_iri_components(value)))
    }, logical(1), USE.NAMES = FALSE)
  } else {
    marked <- .ms_is_review_iri(vals)
    shape_ok <- .ms_absolute_iri_shape(vals)
  }
  malformed <- which(populated & !marked & !shape_ok)
  if (length(malformed) > 0L) {
    cli::cli_abort(
      "{.field {field}} is not an absolute IRI in rows {malformed}.",
      call = call
    )
  }
  invisible(TRUE)
}

#' Validate a salmon data dictionary
#'
#' Validates a dictionary tibble against the salmon data package schema.
#' Checks required columns, value types, required flags, and optionally
#' validates IRIs. Reports issues using `cli` messaging.
#'
#' @param dict A tibble/data.frame with dictionary schema columns, a package
#'   directory, or a path to `column_dictionary.csv`.
#' @param require_iris Logical; if `TRUE`, requires non-empty semantic IRIs for
#'   measurement columns (`term_iri`, `property_iri`, `entity_iri`, and `unit_iri`).
#'   With the default `FALSE`, those fields are optional; missing values emit a strong
#'   warning so validation stays unblocked while you finish semantic fill-in.
#'
#' @return Invisibly returns the normalized dictionary if valid; otherwise
#'   raises errors with clear messages
#'
#' @export
#'
#' @examples
#' dict <- infer_dictionary(mtcars)
#' validate_dictionary(dict)
validate_dictionary <- function(dict, require_iris = FALSE) {
  dict <- .ms_dictionary_from_input(dict, normalize = FALSE)

  validation_message_mode <- getOption("metasalmon.validation_message_mode", "default")
  if (is.null(validation_message_mode) || !validation_message_mode %in% c("default", "review_ready")) {
    validation_message_mode <- "default"
  }
  validation_semantics_seeded <- isTRUE(getOption("metasalmon.validation_semantics_seeded"))

  # Required columns
  required_cols <- c(
    "dataset_id", "table_id", "column_name", "column_label",
    "column_description", "column_role", "value_type", "required"
  )

  missing_cols <- setdiff(required_cols, names(dict))
  if (length(missing_cols) > 0) {
    cli::cli_abort(
      "Dictionary missing required columns: {.field {missing_cols}}"
    )
  }

  dict <- .ms_normalize_dictionary(dict)
  if ("required" %in% names(dict)) {
    dict$required <- .ms_parse_logical(dict$required)
  }

  # Ensure optional semantic columns exist (fill with NA if absent)
  semantic_cols <- c(
    "unit_label", "unit_iri", "term_iri", "term_type",
    "property_iri", "entity_iri", "constraint_iri", "statistical_modifier_iri"
  )
  for (col in semantic_cols) {
    if (!col %in% names(dict)) {
      dict[[col]] <- NA_character_
    }
  }

  # Validate value types
  valid_types <- .ms_value_types()
  invalid_types <- !dict$value_type %in% valid_types & !is.na(dict$value_type)
  if (any(invalid_types)) {
    bad_rows <- which(invalid_types)
    cli::cli_abort(
      "Invalid {.field value_type} in rows {bad_rows}: {dict$value_type[bad_rows]}. ",
      "Valid types: {.val {valid_types}}"
    )
  }

  # Validate column roles (optional but if present should be valid)
  valid_roles <- c("identifier", "attribute", "measurement", "temporal", "categorical")
  if ("column_role" %in% names(dict)) {
    invalid_roles <- !dict$column_role %in% valid_roles & !is.na(dict$column_role)
    if (any(invalid_roles)) {
      bad_rows <- which(invalid_roles)
      cli::cli_abort(
        "Invalid {.field column_role} in rows {bad_rows}: {dict$column_role[bad_rows]}. ",
        "Valid roles: {.val {valid_roles}}"
      )
    }
  }

  # Validate required flag is logical
  if (!is.logical(dict$required)) {
    cli::cli_abort("{.field required} must be logical (TRUE/FALSE)")
  }

  iri_fields <- intersect(.ms_dictionary_iri_fields(), names(dict))

  review_marker_rows <- lapply(iri_fields, function(field) {
    vals <- dict[[field]]
    if (identical(field, "constraint_iri")) {
      return(vapply(
        vals, .ms_constraint_iri_has_review_marker,
        logical(1), USE.NAMES = FALSE
      ))
    }
    .ms_is_review_iri(vals)
  })
  names(review_marker_rows) <- iri_fields

  has_review_markers <- length(review_marker_rows) > 0 && any(unlist(review_marker_rows), na.rm = TRUE)
  if (has_review_markers) {
    review_summary <- character(0)
    for (field in names(review_marker_rows)) {
      rows <- which(review_marker_rows[[field]])
      if (length(rows) == 0) {
        next
      }
      fields <- dict$column_name[rows]
      review_summary <- c(
        review_summary,
        sprintf("%s: %s", field, paste0(sprintf("%s (rows %s)", fields, rows), collapse = ", "))
      )
    }

    if (isTRUE(require_iris)) {
      cli::cli_abort(c(
        "Validation cannot pass while REVIEW-prefixed IRI values remain.",
        "x" = "Resolve these fields before final validation:",
        " " = paste("  ", .ms_cli_escape(review_summary), collapse = "\n")
      ))
    } else if (identical(validation_message_mode, "review_ready")) {
      review_lines <- c(
        "Review-ready metadata includes draft {.val REVIEW:} IRIs.",
        "i" = "That is expected at this stage; keep or edit those values in {.file metadata/column_dictionary.csv} (and {.file metadata/tables.csv} if present), then remove the prefix only once each IRI is final.",
        " " = paste("  ", .ms_cli_escape(review_summary), collapse = "\n")
      )
      if (isTRUE(validation_semantics_seeded)) {
        review_lines <- c(
          review_lines,
          "i" = "Semantic suggestions already ran in this workflow, and any safe draft IRIs were written directly into the metadata CSVs for review.",
          "i" = "Review the metadata CSVs first; use {.file semantic_suggestions.csv} only as fallback context when you want more detail or a better match."
        )
      }
      cli::cli_inform(review_lines)
    } else {
      cli::cli_warn(c(
        "REVIEW-prefixed IRI values were found.",
        "i" = "These are draft semantic assignments written for human review.",
        "x" = paste("  ", .ms_cli_escape(review_summary), collapse = "\n"),
        "i" = "Before final validation or publication, replace or confirm the IRI and remove the REVIEW prefix."
      ))
    }
  }

  .ms_run_sdp_rule_checks("dictionary", list(
    dictionary = dict,
    require_iris = require_iris,
    message_mode = validation_message_mode,
    semantics_seeded = validation_semantics_seeded,
    call = environment()
  ))

  if (require_iris) {
    # The modifier has a rule of its own, which checks its shape.
    for (field in setdiff(iri_fields, "statistical_modifier_iri")) {
      .ms_assert_dictionary_iri_shape(dict, field)
    }
  }

  # Check for duplicate column names within same table
  dupes <- dict %>%
    dplyr::group_by(dataset_id, table_id, column_name) %>%
    dplyr::summarise(n = dplyr::n(), .groups = "drop") %>%
    dplyr::filter(.data$n > 1)

  if (nrow(dupes) > 0) {
    cli::cli_abort(
      "Duplicate column names found in dictionary: {.field {dupes$column_name}}"
    )
  }

  cli::cli_alert_success("Dictionary validation passed")
  invisible(dict)
}

#' Apply a salmon dictionary to a data frame
#'
#' Renames columns, coerces types, applies factor levels from codes, and
#' reports mismatches. Returns a transformed tibble ready for analysis or
#' packaging.
#'
#' This writes nothing to a package, so it does not load definitions into
#' `metadata/column_dictionary.csv`: use [set_sdp_column()] for that.
#'
#' A value that is not in its column's code list has no factor level, so it
#' becomes `NA`. Each such value is named in a warning, whatever `strict` is.
#' Blank strings are treated as missing and are not reported.
#' A column backed by a vocabulary skips this codes step: any same-table
#' codes row with a nonblank `vocabulary_iri` and missing or blank `code_value`
#' marks the column as vocabulary-backed, even alongside explicit code rows.
#' Independent declared type coercion still applies.
#'
#' @param df A data frame or tibble to transform
#' @param dict An SDP column dictionary, with one row per column of the data and
#'   the fields `dataset_id`, `table_id`, `column_name`, `column_label`,
#'   `column_description`, `column_role`, `value_type` and `required`.
#'   [infer_dictionary()] makes one, and [create_sdp()] writes one. A table that
#'   has only terms and definitions is not one.
#' @param codes Optional tibble with code lists (columns: `dataset_id`,
#'   `table_id`, `column_name`, `code_value`, `code_label`, etc.)
#' @param strict Logical; if `TRUE` (default), errors on type coercion
#'   failures; if `FALSE`, warns and coerces to character. A coercion failure
#'   is one that R reports with a warning as well as one it reports with an
#'   error, so a column typed `integer` holding `"abc"` is a failure even
#'   though `as.integer("abc")` only warns and returns `NA`.
#'
#' @return A tibble with renamed columns, coerced types, and factor levels
#'   applied
#'
#' @export
#'
#' @examples
#' dict <- infer_dictionary(mtcars)
#' validate_dictionary(dict)
#' applied <- apply_salmon_dictionary(mtcars, dict)
apply_salmon_dictionary <- function(df, dict, codes = NULL, strict = TRUE) {
  if (!inherits(df, "data.frame")) {
    cli::cli_abort("{.arg df} must be a data frame or tibble")
  }

  # Validate dictionary first (also normalizes optional columns)
  dict <- validate_dictionary(dict, require_iris = FALSE)

  # Start with a copy
  result <- tibble::as_tibble(df)

  # Get unique table_id from dictionary (assume single table for now)
  table_ids <- unique(dict$table_id)
  if (length(table_ids) > 1) {
    cli::cli_warn(
      "Dictionary contains multiple tables; applying to first: {.val {table_ids[1]}}"
    )
  }
  # Named `target_table`, not `table_id`: a local sharing a column's name is
  # shadowed by the dplyr data mask, which silently turns the filter below into
  # `table_id == table_id` and applies every table's rules.
  target_table <- table_ids[1]

  # Filter dictionary for this table
  table_dict <- dict %>%
    dplyr::filter(.data$table_id == .env$target_table)

  # Rename columns
  # Only rename columns that exist in df
  existing_cols <- intersect(names(result), table_dict$column_name)
  if (length(existing_cols) > 0) {
    # dplyr::rename expects new_name = old_name, so names are new, values are old
    rename_map <- stats::setNames(
      existing_cols,
      table_dict$column_label[match(existing_cols, table_dict$column_name)]
    )
    result <- dplyr::rename(result, !!!rename_map)
  }

  # Coerce types and apply codes
  for (i in seq_len(nrow(table_dict))) {
    col_name <- table_dict$column_name[i]
    new_name <- table_dict$column_label[i]
    value_type <- table_dict$value_type[i]

    # Skip if column doesn't exist
    if (!col_name %in% names(df)) {
      next
    }

    # Get column (use original name)
    col <- df[[col_name]]

    # Coerce type.
    #
    # A coercion failure is a warning at least as often as it is an error:
    # `as.integer("abc")` and `as.numeric("1,5")` warn and return NA, and only
    # shapes such as `as.Date("abc")` error. This block used to handle `error`
    # alone, so under `strict = TRUE` the common failure returned NA beside R's
    # own warning and never reached the abort (backlog #55). Both handlers now
    # return the condition, so `coerced` is either the converted column or the
    # reason it could not be converted.
    if (!is.na(value_type)) {
      coerced <- tryCatch(
        .ms_apply_dictionary_coerce(col, value_type),
        warning = function(w) w,
        error = function(e) e
      )
      if (inherits(coerced, "condition")) {
        reason <- conditionMessage(coerced)
        failed <- .ms_apply_dictionary_failed_values(col, value_type)
        if (strict) {
          cli::cli_abort(c(
            "Failed to coerce column {.field {col_name}} to {.val {value_type}}: {reason}",
            "i" = if (length(failed) > 0) "{length(failed)} value{?s} cannot be read as {.val {value_type}}: {.val {failed}}"
          ))
        }
        cli::cli_warn(c(
          "Failed to coerce column {.field {col_name}} to {.val {value_type}}, keeping as character: {reason}",
          "i" = if (length(failed) > 0) "{length(failed)} value{?s} cannot be read as {.val {value_type}}: {.val {failed}}"
        ))
        coerced <- as.character(col)
      }
      result[[new_name]] <- coerced
    }

    # Apply factor levels from codes if available
    if (!is.null(codes) && col_name %in% codes$column_name) {
      col_codes <- codes %>%
        dplyr::filter(
          .data$table_id == .env$target_table,
          .data$column_name == col_name
        )

      # A vocabulary-only row denotes an open vocabulary, not a code list.
      # Brett ruled (2026-09-25, B-346) that any such row exempts this entire
      # column's codes step, including when explicit code rows are also present.
      # Determine this only after table/column filtering; another table's row
      # cannot exempt this column. Missing optional code_value is blank too.
      vocabulary_backed <- FALSE
      if ("vocabulary_iri" %in% names(col_codes)) {
        code_present <- if ("code_value" %in% names(col_codes)) {
          .ms_apply_dictionary_present(col_codes$code_value)
        } else {
          rep(FALSE, nrow(col_codes))
        }
        vocabulary_backed <- any(
          .ms_apply_dictionary_present(col_codes$vocabulary_iri) & !code_present
        )
      }

      if (nrow(col_codes) > 0 && !vocabulary_backed) {
        code_values <- col_codes$code_value
        code_labels <- col_codes$code_label

        # Convert to factor with levels from codes. A value the code list does
        # not name has no level, so factor() turns it into NA; that happened
        # silently until backlog #55. It is reported whatever `strict` is,
        # because `strict` governs type coercion, and the defect was the
        # silence rather than the conversion.
        if (inherits(result[[new_name]], "character") || inherits(result[[new_name]], "factor")) {
          # The text of each value, which `factor()` compared with the codes.
          given <- as.character(result[[new_name]])
          observed <- given
          # A number in a text column is compared by its plain text, which is
          # the text of its code in `metadata/codes.csv`. The text that the
          # column has here is "1e+05" for 100000 and "1e-04" for 0.0001, so
          # those values found no code and became missing (hub B-577).
          if (.ms_apply_dictionary_is_text_type(value_type) && .ms_is_plain_number(col)) {
            observed <- .ms_apply_dictionary_number_text(col)
            # The text that R has for the number is its second spelling, for a
            # value whose plain text is no code. A code list in memory can have
            # that text ("1e+05", "1e-04", or a factor of the numbers):
            # `factor()` compared the two, and the value had its label. A
            # `code_value` that is text is equal to itself only, and "1e5" is
            # the text of no number in R, so such a code is still reported and
            # missing.
            if (!.ms_is_plain_number(code_values)) {
              as_r <- !observed %in% code_values & given %in% code_values
              observed[as_r] <- given[as_r]
            }
          }
          # A `code_value` column of numbers has the same plain text, and that
          # is the first spelling of each code. The text that R has for such a
          # code is its second spelling. `factor()` compared that text with the
          # text of the value, so text such as "1e+05", which `as.character()`
          # and `factor()` make of 100000 in the data, has the label of the
          # number 100000, and each value that had the label of a number keeps
          # a label. Text in the data is compared with the two spellings of a
          # number only: text is no number, so "1e5" in the data finds no code
          # 100000.
          if (.ms_is_plain_number(code_values)) {
            second <- match(given, code_values)
            code_values <- .ms_apply_dictionary_number_text(code_values)
            second[observed %in% code_values] <- NA
            observed[!is.na(second)] <- code_values[second[!is.na(second)]]
          }
          unlisted <- unique(observed[
            .ms_apply_dictionary_present(observed) & !observed %in% code_values
          ])
          if (length(unlisted) > 0) {
            cli::cli_warn(c(
              "Column {.field {col_name}} has {length(unlisted)} value{?s} not in its code list; {?it becomes/they become} {.code NA}:",
              "i" = "{.val {unlisted}}"
            ))
          }
          # One level for each code, with its label. The names of the column
          # stay, and an ordered factor stays ordered, as `factor()` keeps
          # both for the column itself.
          result[[new_name]] <- factor(
            stats::setNames(observed, names(result[[new_name]])),
            levels = code_values,
            labels = code_labels,
            ordered = is.ordered(result[[new_name]])
          )
        }
      }
    }
  }

  # Report missing required columns
  required_cols <- table_dict %>%
    dplyr::filter(.data$required) %>%
    dplyr::pull(.data$column_name)

  missing_required <- setdiff(required_cols, names(df))
  if (length(missing_required) > 0) {
    cli::cli_warn(
      "Missing required columns in data: {.field {missing_required}}"
    )
  }

  result
}

# The conversion apply_salmon_dictionary() makes for one declared `value_type`.
# A function of its own so the caller can run it inside a handler that sees
# warnings as well as errors, and so the failure report below can run it again
# to find the values that did not convert.
.ms_apply_dictionary_coerce <- function(col, value_type) {
  if (value_type == "integer") {
    as.integer(col)
  } else if (value_type == "number") {
    as.numeric(col)
  } else if (value_type == "boolean") {
    .ms_apply_dictionary_boolean(col)
  } else if (value_type == "date") {
    if (inherits(col, "Date")) col else as.Date(col)
  } else if (value_type == "datetime") {
    if (inherits(col, "POSIXt")) col else as.POSIXct(col)
  } else {
    # string - keep as is or convert to character
    as.character(col)
  }
}

# Whether `apply_salmon_dictionary()` makes text of a column of this
# `value_type`: `string`, and each type that `.ms_apply_dictionary_coerce()`
# does not convert. A missing `value_type` is no text type here, although the
# coercer does not convert that column either.
.ms_apply_dictionary_is_text_type <- function(value_type) {
  !is.na(value_type) &&
    !value_type %in% c("integer", "number", "boolean", "date", "datetime")
}

# The text by which `apply_salmon_dictionary()` compares a number with a code:
# its plain text (`.ms_number_tokens()`). What has no such text (`NaN`) keeps
# the text of `as.character()`, and a missing value stays missing.
.ms_apply_dictionary_number_text <- function(numbers) {
  text <- .ms_number_tokens(as.numeric(numbers))
  no_token <- is.na(text)
  text[no_token] <- as.character(numbers)[no_token]
  text
}

# The `boolean` conversion. `as.logical()` reads eight spellings of text and
# turns every other value into NA without a condition, so a column of "yes"
# and "no" came back all missing, with no warning and no error under
# `strict = TRUE` (hub item B-610). Text is now read with the spellings
# `readr::parse_logical()` accepts, which this package's own reader accepts
# for a `boolean` column and which metasalmonpy reads (B-609). A present value
# that is none of them raises the warning `as.numeric()` raises for text that
# is no number, and the caller turns either into the same failure report.
.ms_apply_dictionary_boolean <- function(col) {
  if (!is.character(col) && !is.factor(col)) {
    return(as.logical(col))
  }
  text <- trimws(as.character(col))
  out <- rep(NA, length(text))
  out[text %in% c("T", "t", "TRUE", "true", "True", "1")] <- TRUE
  out[text %in% c("F", "f", "FALSE", "false", "False", "0")] <- FALSE
  if (any(.ms_apply_dictionary_present(text) & is.na(out))) {
    warning("NAs introduced by coercion", call. = FALSE)
  }
  out
}

# TRUE for a value that is present: not NA and not blank. A blank string is a
# missing value to every reader this package uses, so a coercion or a code list
# turning one into NA loses nothing and is not reported.
.ms_apply_dictionary_present <- function(text) {
  !is.na(text) & nzchar(trimws(text))
}

# The distinct values a failed coercion could not convert: present before, NA
# after. Empty when the coercion errors outright, because then there is no
# converted column to compare against and the condition message is the report.
.ms_apply_dictionary_failed_values <- function(col, value_type) {
  converted <- tryCatch(
    suppressWarnings(.ms_apply_dictionary_coerce(col, value_type)),
    error = function(e) NULL
  )
  if (is.null(converted) || length(converted) != length(col)) {
    return(character())
  }
  text <- as.character(col)
  unique(text[.ms_apply_dictionary_present(text) & is.na(converted)])
}
