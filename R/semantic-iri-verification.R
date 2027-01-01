# Verify the exact selected HTTP semantic identifiers of an SDP. The report is
# a publication artifact: keep selection, ordering, and bytes deterministic.

# --------------------------------------------------------------------------
# Which IRIs a package selects, and the cell that holds each
# --------------------------------------------------------------------------
#
# Two checks ask about the selected semantic IRIs of a package:
# `verify_sdp_semantic_iris()` requests each one, and
# `validate_salmon_datapackage()` asks the shipped term list about each one
# (`R/shared-vocabulary-terms.R`, hub item B-461). Both read the collectors
# below, so they cannot disagree about which IRIs a package selects. The
# validator's message must say where to correct an IRI, so a collector returns
# the cell with it: one row for each IRI, with
#
#   iri    the value, trimmed. Not only HTTP(S): a CURIE or other text in an
#          IRI field is a row too, and each consumer keeps what it judges.
#   field  the column
#   row    the row of the file, counted before any row is left out
#   named  a function that names a row of the file as validation messages do:
#          the file, the row and the values that identify it
#
# A COLLECTOR READS ONLY THE IRI COLUMNS. `named` is a function because the
# text needs the columns that identify a row (`table_id`, `column_name`). A
# collector that read those for every row stopped on text there that is not
# UTF-8, in a package whose IRIs `verify_sdp_semantic_iris()` had always
# requested, and it took most of the time of the collection. So the name is
# made by `.ms_semantic_iri_cell_places()`, for the cells that a finding
# reports and for no others.

.ms_no_semantic_iri_cells <- function() {
  tibble::tibble(
    iri = character(), field = character(), row = integer(), named = list()
  )
}

# The file and the row of each cell, as validation messages name them.
.ms_semantic_iri_cell_places <- function(cells) {
  vapply(seq_len(nrow(cells)), function(at) {
    cells$named[[at]](cells$row[[at]])
  }, character(1))
}

# The IRIs in `fields` of `rows`. A field holds a `separator`-separated list
# unless it is one of `scalar_fields` or `separator` is NULL. Rows where `keep`
# is FALSE are left out and still counted, so `row` is the row of the file.
.ms_semantic_iri_cells <- function(rows, fields, source, separator = ";",
                                   scalar_fields = character(),
                                   id_fields = c("table_id", "column_name", "code_value"),
                                   keep = NULL) {
  if (is.null(rows) || nrow(rows) == 0L) {
    return(.ms_no_semantic_iri_cells())
  }
  if (is.null(keep)) {
    keep <- rep(TRUE, nrow(rows))
  }
  cells <- lapply(intersect(fields, names(rows)), function(field) {
    values <- as.character(rows[[field]])
    # Only the kept rows are trimmed. `trimws()` stops on text that is not
    # UTF-8, so one such byte in the IRI of a rejected ledger row stopped the
    # collection, and the accepted rows of that ledger were not compared with
    # the term lists (hub item B-522).
    filled <- which(keep & !is.na(values))
    # A kept row with such a byte still stops the collection: an IRI that
    # cannot be read is not compared with anything. The stop names the cell.
    # R's own message, "input string 1 is invalid UTF-8", counts in the kept
    # rows and not in the rows of the file. `enc2utf8()` makes this the test
    # that `trimws()` applies: text that is marked as Latin-1 is translated
    # and not refused.
    not_utf8 <- filled[!validUTF8(enc2utf8(values[filled]))]
    if (length(not_utf8) > 0L) {
      .ms_stop_semantic_iri_not_utf8(rows, not_utf8, field, source, id_fields)
    }
    filled <- filled[nzchar(trimws(values[filled]))]
    parts <- if (is.null(separator) || field %in% scalar_fields) {
      as.list(values[filled])
    } else {
      strsplit(values[filled], separator, fixed = TRUE)
    }
    tibble::tibble(
      iri = trimws(as.character(unlist(parts, use.names = FALSE))),
      field = rep(field, sum(lengths(parts))),
      row = rep(filled, lengths(parts))
    )
  })
  cells <- dplyr::bind_rows(.ms_no_semantic_iri_cells()[c("iri", "field", "row")], cells)
  cells <- cells[nzchar(cells$iri), , drop = FALSE]
  named <- function(row) {
    paste(source, .ms_validation_row_context(rows, row, id_fields))
  }
  cells$named <- rep(list(named), nrow(cells))
  cells
}

# Stop on IRI cells whose text is not UTF-8. Each cell is named as the other
# validation messages name one: the file, the row of the file with the columns
# that identify it, and the field. A column that identifies the row can hold
# such a byte too, and then the row is named by its number alone. The text is
# the user's, so it is escaped for cli.
.ms_stop_semantic_iri_not_utf8 <- function(rows, at, field, source, id_fields) {
  places <- vapply(at, function(row) {
    place <- tryCatch(
      .ms_validation_row_context(rows, row, id_fields),
      error = function(cnd) NA_character_
    )
    if (is.na(place) || !validUTF8(place)) {
      place <- sprintf("row %s", row)
    }
    sprintf("%s %s field %s", source, place, field)
  }, character(1))
  cli::cli_abort(c(
    "{length(places)} IRI cell{?s} hold{?s/} text that is not UTF-8, so {?it/they} cannot be read.",
    .ms_cli_bullets(places, "x"),
    "i" = "Save the file as UTF-8, or correct the text of the cell."
  ))
}

# The IRIs of one CSV file, or no rows when the package does not have the file.
# `source` is the name that a message gives the file. With `accepted_only`, the
# file is a reviewed-selections ledger: only its accepted rows select an IRI.
.ms_semantic_iri_csv <- function(file, source, fields = NULL, accepted_only = FALSE,
                                 scalar_fields = character(),
                                 id_fields = c("table_id", "column_name", "code_value")) {
  if (!file.exists(file)) {
    return(.ms_no_semantic_iri_cells())
  }
  # A value with no column is left out with a warning that names its row, as
  # metasalmonpy does here: the comma that made it can stand before the IRI.
  rows <- .ms_read_metadata_csv(file, valid_utf8 = FALSE, damage = "leave_out_extra")
  if (accepted_only) {
    if (!all(c("decision", "iri") %in% names(rows))) {
      cli::cli_abort("Reviewed semantic selections need {.field decision} and {.field iri} in {.file {file}}.")
    }
    return(.ms_semantic_iri_cells(
      rows, "iri", source, separator = NULL, id_fields = id_fields,
      keep = !is.na(rows$decision) & rows$decision == "accepted"
    ))
  }
  separator <- if (identical(fields, "iri")) NULL else ";"
  if (is.null(fields)) {
    fields <- names(rows)[grepl("_iri$", names(rows))]
  }
  .ms_semantic_iri_cells(
    rows, fields, source, separator = separator,
    scalar_fields = scalar_fields, id_fields = id_fields
  )
}

# The canonical metadata schemas declare these owner-specific slots as scalar
# IRIs. A legal semicolon is part of each identifier. constraint_iri
# explicitly declares a list; unknown extension fields retain their existing
# handling rather than acquiring a new convention from their suffix.
# `review_metadata()` reads this list too, so that it splits a cell exactly as
# the validator does.
.ms_sdp_scalar_iri_fields <- list(
  "dataset.csv" = "protocol_iri",
  "tables.csv" = c("observation_unit_iri", "protocol_iri", "method_iri"),
  "column_dictionary.csv" = c(
    "unit_iri", "term_iri", "property_iri", "entity_iri", "statistical_modifier_iri"
  ),
  "codes.csv" = c("term_iri", "vocabulary_iri")
)

# The exact selected HTTP(S) IRIs, sorted. The four collectors run in this
# order because each can stop on a file it cannot read, and the first stop is
# the one a caller sees.
.ms_selected_sdp_semantic_iris <- function(path) {
  iris <- c(
    .ms_sdp_metadata_iri_cells(path)$iri,
    .ms_sdp_vocabulary_iri_cells(path)$iri,
    .ms_sdp_ledger_iri_cells(path)$iri,
    .ms_sdp_sssom_iri_cells(path)$iri
  )
  iris <- iris[grepl("^https?://", iris, ignore.case = TRUE)]
  sort(unique(iris), method = "radix")
}

# The IRIs of the metadata that a package's author writes: the four canonical
# files and the extension files below. `package` is the package as
# `read_salmon_datapackage()` returned it, when the caller has already read it.
.ms_sdp_metadata_iri_cells <- function(path, package = NULL) {
  # Canonical CSVs own these slots when present. The descriptor-only fallback
  # is for older SDPs; avoid reading their data resources for the usual path.
  files <- names(.ms_sdp_scalar_iri_fields)
  located <- vapply(files, function(file_name) {
    .ms_locate_metadata_file(path, file_name)
  }, character(1))
  # The source name and the fields that identify a row are the ones the other
  # validation messages use, so one cell is named one way.
  specs <- .ms_package_metadata_frames(list())
  has_canonical <- !anyNA(located[c("dataset.csv", "tables.csv", "column_dictionary.csv")])
  if (has_canonical) {
    cells <- lapply(files[!is.na(located)], function(file_name) {
      .ms_semantic_iri_csv(
        located[[file_name]], specs[[file_name]]$source,
        scalar_fields = .ms_sdp_scalar_iri_fields[[file_name]],
        id_fields = specs[[file_name]]$id_fields
      )
    })
  } else if (file.exists(file.path(path, "datapackage.json"))) {
    if (is.null(package)) {
      package <- suppressMessages(read_salmon_datapackage(path))
    }
    frames <- .ms_package_metadata_frames(package)
    cells <- lapply(files, function(file_name) {
      rows <- frames[[file_name]]$frame
      .ms_semantic_iri_cells(
        rows, names(rows)[grepl("_iri$", names(rows))], frames[[file_name]]$source,
        scalar_fields = .ms_sdp_scalar_iri_fields[[file_name]],
        id_fields = frames[[file_name]]$id_fields
      )
    })
  } else {
    cli::cli_abort(
      "An SDP needs complete canonical metadata CSVs or {.file datapackage.json} for semantic IRI verification."
    )
  }

  # These extensions are authored package metadata, rather than candidate
  # search results or arbitrary HTTP URLs in data and provenance records.
  # Retires when the SDP profile exposes one authoritative inventory of
  # selected semantic fields; this local file list can then read that instead.
  # Current decomposition/observation validators require single absolute IRIs.
  # The two methods slots retain that scalar contract from the sdp-0.2.0 schema
  # still read for migration. Only these declared fields bypass list splitting;
  # unknown extension slots keep their previous representation.
  extension_fields <- list(
    "metadata/methods.csv" = c("method_iri", "protocol_iri"),
    "metadata/semantic/measurement-decompositions.csv" = c(
      "measurement_concept_iri", "component_iri"
    ),
    "metadata/structure/observation_components.csv" = "component_relation_iri"
  )
  cells <- c(cells, lapply(names(extension_fields), function(relative) {
    .ms_semantic_iri_csv(
      file.path(path, relative), relative,
      scalar_fields = extension_fields[[relative]]
    )
  }))
  dplyr::bind_rows(.ms_no_semantic_iri_cells(), cells)
}

# The IRIs of the reviewed vocabulary evidence, `metadata/semantic_vocabulary.csv`.
# It has a collector of its own because nothing else in validation reads the
# file: the validator reports one that cannot be read and goes on
# (`.ms_shared_term_findings()`), where the dereference report stops.
.ms_sdp_vocabulary_iri_cells <- function(path) {
  vocabulary <- "metadata/semantic_vocabulary.csv"
  .ms_semantic_iri_csv(file.path(path, vocabulary), vocabulary, fields = "iri")
}

# The IRIs of the accepted rows of the reviewed-selections ledger.
.ms_sdp_ledger_iri_cells <- function(path) {
  # The reviewed EML sidecar chooses one authority when it explicitly names a
  # supported ledger. A compatibility copy must not add stale accepted terms.
  # Unqualified, absent and ordinary malformed sidecars retain the earlier
  # union; shared native YAML parsing still refuses Q62 tags without evaluation.
  # EML's checksum/target-completeness validation remains with that consumer.
  ledger_names <- c("reviewed_semantic_selections.csv",
                    "reproducibility/reviewed_semantic_selections.csv")
  ledger_paths <- file.path(path, ledger_names)
  mapping_file <- .ms_closure_mapping_file(path)
  if (!is.null(mapping_file)) {
    mapping <- tryCatch(.ms_eml_read_mapping_yaml(mapping_file), error = function(e) {
      if (inherits(e, "metasalmon_eml_mapping_tag")) stop(e)
      NULL
    })
    declared <- if (is.list(mapping) && is.list(mapping$semantic_review)) {
      mapping$semantic_review$path
    } else NULL
    if (is.character(declared) && length(declared) == 1L && !is.na(declared)) {
      # Keep the existing scalar getter/closure producer's path qualification.
      declared <- trimws(declared)
      if (declared %in% ledger_names) {
        # Resolve the selected file once with the existing existence/containment
        # guard. A missing or escaping authority cannot silently use its shadow.
        ledger_paths <- .ms_eml_resource_path(path, declared)
        ledger_names <- declared
      }
    }
  }
  # `Map()` and not a purrr map, which would put its own "In index: 1" in
  # front of the reason that a ledger could not be read. The validator reports
  # that reason to the person who must correct the file.
  dplyr::bind_rows(.ms_no_semantic_iri_cells(), unname(Map(
    function(ledger_path, ledger_name) {
      .ms_semantic_iri_csv(ledger_path, ledger_name, accepted_only = TRUE)
    },
    ledger_paths, ledger_names
  )))
}

# The literal HTTP(S) IRIs of the package's SSSOM mapping sets. `validate` is
# FALSE only for a caller that has just validated them. With `curies`, the
# CURIEs too, for the term check of validation (hub item B-554): each cell then
# has the address that its set gives it, the prefix and the address of the
# prefix (`.ms_sssom_expand_references()`), and `set`, the path of the set.
.ms_sdp_sssom_iri_cells <- function(path, validate = TRUE, curies = FALSE) {
  # A reviewed SSSOM set is package semantics too. Read only manifest-bound
  # files, verify their hashes, and retain literal HTTP values; CURIE expansion
  # would produce a different identifier from the one the package carries, so
  # the dereference report never asks for it.
  # The field list retires when the SSSOM profile exposes semantic-reference
  # roles directly; author, license and issue URLs are not term selections.
  manifest_path <- file.path(path, "metadata/semantic/mapping-sets.json")
  if (!file.exists(manifest_path)) {
    return(.ms_no_semantic_iri_cells())
  }
  if (validate) {
    validate_sdp_sssom(path)
  }
  manifest <- jsonlite::read_json(manifest_path, simplifyVector = FALSE)
  sssom_fields <- c(
    "subject_id", "subject_category", "predicate_id", "object_id",
    "object_category", "mapping_justification", "subject_type",
    "predicate_type", "object_type"
  )
  cells <- lapply(manifest$mapping_sets, function(entry) {
    mapping_set <- read_sssom_mapping_set(file.path(path, entry$path))
    mappings <- mapping_set$mappings
    # A `Not` row records a reviewed, rejected candidate, so the whole row is
    # skipped, as a non-accepted ledger row is; an IRI a positive row also
    # carries is still collected from that row (hub B-450).
    found <- .ms_semantic_iri_cells(
      mappings, sssom_fields, entry$path, separator = "|",
      id_fields = character(), keep = !.ms_sssom_negated_rows(mappings)
    )
    # A CURIE in these fields is SSSOM's own notation for an IRI that the set's
    # `curie_map` spells. It is not an address to request.
    literal <- grepl("^https?://", found$iri, ignore.case = TRUE)
    if (!curies) {
      return(found[literal, , drop = FALSE])
    }
    expanded <- .ms_sssom_expand_references(found$iri, mapping_set$metadata$curie_map)
    # An HTTP(S) value is judged as it is written, as before B-554.
    expanded$address[literal] <- found$iri[literal]
    found <- dplyr::bind_cols(found, expanded)
    found$set <- rep(entry$path, nrow(found))
    found[literal | !is.na(found$prefix), , drop = FALSE]
  })
  dplyr::bind_rows(.ms_no_semantic_iri_cells(), cells)
}

.ms_semantic_iri_final_headers <- function(response) {
  if (length(response$status_code) != 1L || is.na(response$status_code) ||
      response$status_code < 200L || length(response$headers) == 0L) {
    return(FALSE)
  }
  headers <- rawToChar(response$headers)
  if (!endsWith(headers, "\r\n\r\n")) return(FALSE)
  blocks <- strsplit(headers, "\r\n\r\n", fixed = TRUE)[[1]]
  block <- utils::tail(blocks[nzchar(blocks)], 1L)
  status_line <- strsplit(block, "\r\n", fixed = TRUE)[[1]][[1]]
  if (!grepl("^HTTP/[0-9.]+ [0-9]{3}($| )", status_line)) return(FALSE)
  status <- as.integer(sub("^HTTP/[0-9.]+ ([0-9]{3}).*$", "\\1", status_line))
  # A prior complete redirect block can remain visible while the next status
  # has arrived but its headers have not. Never treat that stale block as final.
  if (status != response$status_code) return(FALSE)
  location <- curl::parse_headers_list(block)$location
  !(status %in% c(301L, 302L, 303L, 307L, 308L) &&
      length(location) > 0L && any(nzchar(location)))
}

.ms_semantic_iri_request_timeout <- 30
.ms_semantic_iri_request <- function(iri) {
  handle <- curl::new_handle(
    url = iri, httpget = TRUE, followlocation = TRUE, maxredirs = 30L,
    suppress_connect_headers = TRUE,
    timeout_ms = as.integer(1000 * .ms_semantic_iri_request_timeout)
  )
  # Proxy CONNECT headers are not the requested HTTP resource's response.
  curl::handle_setheaders(handle, Accept = "*/*")
  pool <- curl::new_pool()
  failure <- NULL
  completed <- FALSE
  curl::multi_add(
    handle, done = function(response) completed <<- TRUE,
    fail = function(message) failure <<- message,
    data = function(chunk, final = FALSE) invisible(NULL), pool = pool
  )
  on.exit(curl::multi_cancel(handle), add = TRUE)
  deadline <- proc.time()[["elapsed"]] + .ms_semantic_iri_request_timeout
  repeat {
    remaining <- deadline - proc.time()[["elapsed"]]
    if (remaining <= 0) {
      stop(errorCondition("Semantic IRI request timed out.", class = "curl_error"))
    }
    # A zero-time poll exposes headers promptly. Even short blocking multi_run
    # calls waited for a body/timeout on some local responses in curl 7.1.0.
    # Retires when a shared header transport keeps this bound and failure proof.
    curl::multi_run(timeout = 0, pool = pool)
    # Ubuntu's libcurl 8.5.0-2ubuntu10.16 (its CVE-2026-94266 patch) cannot
    # read the effective URL of a handle whose URL it rejected, and reports
    # "Out of memory", which would hide a malformed URL behind a retry. When
    # the transfer has failed, its own reason is the evidence. Retires when
    # reading a rejected handle's data no longer errors on supported libcurl.
    response <- tryCatch(curl::handle_data(handle), error = identity)
    if (!inherits(response, "error") && .ms_semantic_iri_final_headers(response)) {
      return(list(status = as.integer(response$status_code), final_url = response$url))
    }
    if (!is.null(failure)) {
      # curl >= 6.2.1 supplies classed callback text. Preserve its public error
      # subclasses instead of erasing the two explicit permanent defaults.
      # Retires when a shared transport preserves these classes and attempts.
      classes <- setdiff(class(failure), "character")
      if (inherits(failure, c("curl_error_url_malformat", "curl_error_too_many_redirects"))) {
        classes <- c("metasalmon_semantic_iri_permanent_error", classes)
      }
      stop(errorCondition(as.character(failure), class = unique(c(classes, "curl_error"))))
    }
    if (inherits(response, "error")) {
      stop(response)
    }
    if (completed) {
      stop(errorCondition("Request completed without final HTTP headers.", class = "curl_error"))
    }
    Sys.sleep(min(0.01, remaining))
  }
}

.ms_semantic_iri_retry_delays <- c(0.1, 0.25)
# This local retry policy retires when dereference checks move to a shared
# verified transport that keeps the same bound and per-IRI failure evidence.
.ms_semantic_iri_transport_pattern <- paste0(
  "TLS|SSL|connect|connection reset|timed?[ -]?out|timeout|",
  "could not resolve|network is unreachable|empty reply|recv failure"
)

.ms_semantic_iri_transient_status <- function(status) {
  !is.na(status) && (status %in% c(408L, 429L) ||
                      (status >= 500L && status <= 599L))
}

.ms_semantic_iri_attempt <- function(iri, requester) {
  failure <- NULL
  response <- tryCatch(requester(iri), error = function(error) {
    failure <<- error
    NULL
  })
  if (!is.null(failure)) {
    # Some conditions carry a vector message; keep its complete evidence in one
    # row before scalar retry classification and capture-time redaction.
    message <- paste(conditionMessage(failure), collapse = "\n")
    return(list(
      status = NA_integer_, final_url = NA_character_,
      error = .ms_redact_secrets(message),
      transient = !inherits(failure, "metasalmon_semantic_iri_permanent_error") && (
        inherits(failure, c("httr2_failure", "curl_error")) ||
          grepl(.ms_semantic_iri_transport_pattern, message, ignore.case = TRUE)
      )
    ))
  }
  if (!is.list(response)) {
    response <- list(error = "Requester did not return a response list.")
  }
  error <- if (is.character(response$error) && length(response$error) == 1L) {
    response$error
  } else {
    NA_character_
  }
  raw_status <- response$status
  status_valid <- is.atomic(raw_status) && !is.factor(raw_status) &&
    length(raw_status) == 1L &&
    (is.na(raw_status) || grepl("^[1-5][0-9][0-9]$", as.character(raw_status)))
  status <- if (status_valid && !is.na(raw_status)) {
    as.integer(raw_status)
  } else {
    NA_integer_
  }
  raw_url <- response$final_url
  final_url <- if (is.character(raw_url) && length(raw_url) == 1L &&
                   !is.na(raw_url) && nzchar(raw_url)) raw_url else NA_character_
  malformed <- character()
  if (!is.null(raw_status) && !status_valid) {
    malformed <- c(malformed, "invalid status")
  }
  if (!is.na(status) && is.na(final_url)) {
    malformed <- c(malformed, "missing final URL")
  }
  if (!is.null(response$error) && is.na(error)) {
    malformed <- c(malformed, "invalid error field")
  }
  if (length(malformed) > 0L) {
    error <- paste0("Malformed requester response: ", paste(malformed, collapse = ", "), ".")
  } else if (is.na(status) && is.na(error)) {
    error <- "Requester returned neither an HTTP status nor an error."
  }
  transient <- if (is.na(status)) {
    length(malformed) == 0L && !is.na(error) && grepl(
      .ms_semantic_iri_transport_pattern, error, ignore.case = TRUE
    )
  } else {
    .ms_semantic_iri_transient_status(status)
  }
  list(
    status = status,
    # A redirect can put credentials in the effective URL even when no
    # credential header was sent. Remove only HTTP(S) authority userinfo at
    # capture, before this value enters a returned row or persistent CSV.
    # Stopping at /, ? or # preserves host/port and every path/query/fragment
    # byte, including at-signs; a greedy authority match takes its final @.
    final_url = .ms_redact_secrets(sub(
      "(?i)^(https?://)[^/?#]*@", "\\1", final_url, perl = TRUE
    )),
    error = .ms_redact_secrets(error),
    transient = transient
  )
}

#' Verify selected HTTP semantic IRIs in a Salmon Data Package
#'
#' Collects exact HTTP(S) identifiers from selected SDP semantic metadata,
#' including manifest-bound reviewed SSSOM mappings. Candidate suggestions,
#' arbitrary data URLs, and non-HTTP identifiers are excluded, and so is every
#' SSSOM row whose `predicate_modifier` is `Not`, a reviewed non-match; an IRI
#' a positive row also carries is still checked. GET requests
#' follow redirects and stop after complete final response headers, with a
#' 30-second timeout across connection and redirects. The final body is not
#' retained or required for HTTP resolution. Only HTTP 408,
#' 429, 5xx, and classified transient transport failures are retried, with at
#' most three attempts per IRI. All IRIs are checked before any failure aborts.
#'
#' The report is written even if verification fails. Its stable row order and
#' bytes allow a publication workflow to checksum the file. A successful
#' dereference proves HTTP resolution only, not that an ontology term is an
#' appropriate semantic choice. It does not prove that the term exists either:
#' the `smn` and `gcdfo` addresses answer for any name.
#' [validate_salmon_datapackage()] is what refuses an `smn` or `gcdfo` IRI
#' that names no term.
#'
#' @param path Existing Salmon Data Package directory.
#' @param report_path CSV output path. Defaults to
#'   `reproducibility/provenance/semantic-iri-dereference.csv` inside `path`.
#' @param requester GET function receiving one exact IRI and returning a list
#'   with integer `status` and character `final_url`. Intended for offline tests.
#' @param sleep_fn Delay function, receiving seconds. Intended for offline tests.
#'
#' @return Invisibly, a tibble with `iri`, `status`, `final_url`, `error`, and
#'   `attempts`, one row for each unique exact HTTP semantic IRI. On failure,
#'   the complete CSV is written before an aggregate error is raised.
#' @examples
#' \dontrun{
#' # This makes live HTTP requests to every selected semantic IRI.
#' verify_sdp_semantic_iris("path/to/package")
#' }
#' @export
verify_sdp_semantic_iris <- function(
    path,
    report_path = file.path(
      path, "reproducibility", "provenance", "semantic-iri-dereference.csv"
    ),
    requester = .ms_semantic_iri_request,
    sleep_fn = Sys.sleep) {
  root <- .ms_sdp_extension_root(path)
  if (length(report_path) != 1L || is.na(report_path) || !nzchar(report_path)) {
    cli::cli_abort("{.arg report_path} must be one non-empty file path.")
  }
  if (!is.function(requester) || !is.function(sleep_fn)) {
    cli::cli_abort("{.arg requester} and {.arg sleep_fn} must both be functions.")
  }
  iris <- .ms_selected_sdp_semantic_iris(root)
  if (length(iris) == 0L) {
    cli::cli_abort("At least one HTTP semantic IRI is required for dereference checking.")
  }
  rows <- lapply(iris, function(iri) {
    for (attempt in seq_len(length(.ms_semantic_iri_retry_delays) + 1L)) {
      final <- .ms_semantic_iri_attempt(iri, requester)
      succeeded <- !is.na(final$status) && final$status >= 200L &&
        final$status < 300L && !is.na(final$final_url) &&
        nzchar(final$final_url)
      if (succeeded || !final$transient ||
          attempt > length(.ms_semantic_iri_retry_delays)) {
        break
      }
      sleep_fn(.ms_semantic_iri_retry_delays[[attempt]])
    }
    tibble::tibble(
      iri = iri, status = final$status, final_url = final$final_url,
      error = final$error, attempts = as.integer(attempt)
    )
  })
  results <- dplyr::bind_rows(rows)
  default_relative <- "reproducibility/provenance/semantic-iri-dereference.csv"
  default_path <- file.path(path, default_relative)
  if (identical(report_path, default_path)) {
    .ms_sdp_extension_assert_safe_directory(
      root, "reproducibility/provenance", create = TRUE
    )
    report_path <- .ms_sdp_extension_assert_safe_file(
      root, default_relative, must_exist = FALSE
    )
  } else {
    directory <- dirname(report_path)
    if (!dir.exists(directory)) {
      dir.create(directory, recursive = TRUE, showWarnings = FALSE)
    }
  }
  .ms_sdp_extension_atomic_write(
    .ms_sdp_extension_csv_bytes(results), report_path
  )
  failed <- is.na(results$status) | results$status < 200L |
    results$status >= 300L | is.na(results$final_url) |
    !nzchar(results$final_url)
  if (any(failed)) {
    details <- paste0(
      .ms_redact_secrets(results$iri[failed]), " (status=",
      ifelse(is.na(results$status[failed]), "request-error", results$status[failed]),
      ")"
    )
    rlang::abort(paste0(
      "Semantic IRI(s) did not dereference successfully: ",
      paste(details, collapse = ", "), "."
    ))
  }
  invisible(results)
}
