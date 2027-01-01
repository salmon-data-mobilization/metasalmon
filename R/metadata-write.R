# Surgical metadata write-back for the R-native review flow (stream S5).
#
# `write_salmon_datapackage()` rewrites a whole package from in-memory objects.
# A review decision is a much smaller edit: change the decided cells in the
# metadata CSVs and leave everything else -- above all the data CSV bytes --
# exactly as it was. That byte assertion is the point of "surgical", and it is
# the only one that fails if this ever regresses into a full rewrite.
#
# ATOMICITY IS CROSS-FILE, NOT PER-FILE. One `apply_sdp_semantics()` call can
# change `metadata/column_dictionary.csv`, `metadata/codes.csv`,
# `metadata/tables.csv`, `semantic_suggestions.csv` AND the field entries
# `datapackage.json` duplicates. Replacing each atomically still leaves a window
# where the CSV is new and the descriptor is old, which strict validation refuses
# (`datapackage_consistent_with_csv_metadata`). So every affected file
# is rendered to bytes first and installed as one set by
# `.ms_commit_package_write()`, which stages every replacement before moving any
# current file and restores the originals on failure.

# --------------------------------------------------------------------------
# The descriptor builders, shared by the full rebuild and the surgical patch
# --------------------------------------------------------------------------
#
# `datapackage.json` duplicates metadata that lives canonically in the CSVs, so
# there are two producers of the same JSON: `write_salmon_datapackage()`, which
# builds the whole descriptor, and the setters/write-back below, which change a
# few cells and must leave the descriptor in the state a rebuild would have
# produced. Two producers of one shape is the defect class `AGENTS.md` calls
# "one value, one rendering": they look correct separately and disagree.
#
# So the three builders below are the ONE spelling, and both producers call
# them, as does the check that compares a descriptor with its CSVs
# (`.ms_check_descriptor_agreement()`, `R/sdp-rule-checks.R`).
# `write_salmon_datapackage()` calls them on the frames it is about to
# write; the setters call them on the frames they just read and edited. That
# makes "the patch produces the shape a rebuild would" true by construction
# rather than by a test that has to imagine every field.

# Which descriptor field key mirrors a dictionary column. The ORDER is the
# writer's emission order, not alphabetical and not the schema's: a key that
# was absent and is now filled has to land where a rebuild would have put it.
.ms_descriptor_field_keys <- function() {
  c(
    unit_iri = "unit_iri",
    term_iri = "term_iri",
    term_type = "term_type",
    property_iri = "property_iri",
    entity_iri = "entity_iri",
    constraint_iri = "constraint_iri",
    statistical_modifier_iri = "statistical_modifier_iri"
  )
}

# The keys a field entry may have besides `name`, `title`, `type`,
# `description` and `constraints`: every other column of the dictionary, under
# the name of the column, in the schema's order. The writer writes some of them
# (`.ms_descriptor_field_keys()`); a person can add the rest, `column_role` and
# `unit_label`.
#
# The schema is read as the setters read it (`.ms_metadata_schema_fields()`),
# because they call this and must not reach a network under the default options.
.ms_descriptor_optional_field_keys <- function() {
  declared <- purrr::map_chr(
    .ms_metadata_schema_fields("column_dictionary.csv"), "name"
  )
  # A field entry has these under its core keys, or they name its table.
  core_columns <- c(
    "dataset_id", "table_id", "column_name", "column_label",
    "column_description", "value_type", "required"
  )
  # The writer's own keys stay permitted under a selected schema that lacks one.
  setdiff(union(declared, names(.ms_descriptor_field_keys())), core_columns)
}

# One cell of a one-row metadata frame, or `NA` when the frame has no such
# column. A package written by an older spec version legitimately lacks
# columns this one knows about, and a missing column must read as absent
# rather than abort the setter.
.ms_meta_cell <- function(row, name) {
  if (!name %in% names(row)) {
    return(NA)
  }
  row[[name]][[1]]
}

# `required` is logical on the writer's in-memory path and character on the
# read-from-CSV path. The reader's own parser answers both, because `as.logical()`
# takes `tRuE` for missing where the reader takes it for `TRUE`.
.ms_descriptor_required_flag <- function(value) {
  isTRUE(.ms_parse_logical(value))
}

# One `schema.fields[]` entry, built from one `column_dictionary.csv` row.
.ms_descriptor_field_entry <- function(row) {
  field <- list(
    name = .ms_meta_cell(row, "column_name"),
    title = .ms_meta_cell(row, "column_label"),
    type = .ms_meta_cell(row, "value_type"),
    description = .ms_meta_cell(row, "column_description")
  )
  if (.ms_descriptor_required_flag(.ms_meta_cell(row, "required"))) {
    field$constraints <- list(required = TRUE)
  }
  for (key in names(.ms_descriptor_field_keys())) {
    value <- .ms_meta_cell(row, key)
    if (!is.na(value) && value != "") {
      field[[.ms_descriptor_field_keys()[[key]]]] <- value
    }
  }
  field[!purrr::map_lgl(field, is.null)]
}

# The `tables.csv`-derived keys of one data resource entry. Each is dropped
# first and re-added in the writer's order, so a resource that gains a title it
# did not have ends up with the key order a rebuild would emit rather than
# whichever order the edits happened in.
#
# `resource` is a parsed entry of `datapackage.json` when a setter calls this,
# so `schema` is read by its whole name (see `.ms_descriptor_is_data_table()`).
# That holds for the nested assignments too: `resource$schema$primaryKey <- x`
# READS `resource$schema` first, and with no `schema` key that read answered
# for `schemaNote` and wrote a copy of it as `schema`.
.ms_descriptor_apply_resource_meta <- function(resource, table_info) {
  resource$title <- NULL
  resource$description <- NULL
  if (is.list(resource[["schema"]])) {
    resource[["schema"]]$primaryKey <- NULL
  }

  if (.ms_meta_scalar_present(table_info$table_label)) {
    resource$title <- table_info$table_label[1]
  }
  if (.ms_meta_scalar_present(table_info$description)) {
    resource$description <- table_info$description[1]
  }
  if (.ms_meta_scalar_present(table_info$primary_key)) {
    primary_key <- trimws(unlist(strsplit(as.character(table_info$primary_key[1]), ",")))
    # A one-column key is a JSON string, a composite key a JSON array —
    # `auto_unbox = TRUE` in the `write_json()` call does the unboxing.
    # This is not incidental: smn-data-pkg's strict publication validator
    # derives the expected value with `descriptor_primary_key()`, which
    # returns `parts[0]` for a single column, and reports
    # "primaryKey must be 'pop_id'; found ['pop_id']" for the array form.
    # Frictionless v1, which SDP targets via its top-level `profile` key,
    # permits either shape, so only the SDP validator settles it. Wrapping
    # this in `I()` to force an array would break publication.
    resource[["schema"]]$primaryKey <- primary_key
  }
  resource
}

# The `dataset.csv`-derived keys of the descriptor.
#
# Every presence test goes through `.ms_meta_scalar_present()`, never a bare
# `!= ""`: `readr::read_csv()` type-guesses `temporal_start` as a Date (it
# holds the ISO date this package wrote), and a Date-vs-"" comparison is NA --
# which aborted `write_salmon_datapackage()` after the unlink and before any
# replacement was written, destroying the package on disk (backlog #96). The
# sibling fields are guarded the same way because they fail the same way the
# moment a caller hands them a typed column.
#
# `title`/`description` are assigned unconditionally, and deliberately with
# `NA` rather than `NULL` for an absent value: `x$title <- NULL` *deletes* the
# key, and the writer emits it as JSON `null`.
.ms_descriptor_apply_dataset_meta <- function(datapackage, dataset_meta) {
  datapackage$title <- .ms_meta_cell(dataset_meta, "title")
  datapackage$description <- .ms_meta_cell(dataset_meta, "description")
  datapackage$contributors <- NULL
  datapackage$licenses <- NULL
  datapackage$temporal <- NULL

  if (.ms_meta_scalar_present(dataset_meta$creator)) {
    datapackage$contributors <- list(list(
      title = dataset_meta$creator[1],
      role = "creator"
    ))
  }
  if (.ms_meta_scalar_present(dataset_meta$contact_name)) {
    contact <- list(
      title = dataset_meta$contact_name[1],
      role = "contact"
    )
    if (.ms_meta_scalar_present(dataset_meta$contact_email)) {
      contact$email <- dataset_meta$contact_email[1]
    }
    if (.ms_meta_scalar_present(dataset_meta$contact_org)) {
      contact$organization <- dataset_meta$contact_org[1]
    }
    # Read by its whole name: `datapackage` holds the keys that a person added
    # to the old file, and with no creator there is no `contributors` key yet,
    # so `$` answered for a longer name such as `contributorsNote`.
    datapackage$contributors <- c(datapackage[["contributors"]] %||% list(), list(contact))
  }
  license_value <- dataset_meta$license[1]
  if (.ms_meta_scalar_present(license_value) && !.ms_is_review_placeholder(license_value)) {
    datapackage$licenses <- list(.ms_license_descriptor(license_value))
  }
  if (.ms_meta_scalar_present(dataset_meta$temporal_start)) {
    # One value, one rendering: `.ms_descriptor_temporal_text()` spells this
    # field the way `metadata/dataset.csv` spells it, so the two files cannot
    # disagree about it. That claim used to be made of `.ms_iso_character()`
    # alone, and it held only for the types that never reach here still typed;
    # see the dispatcher below for the one that broke it.
    datapackage$temporal <- list(
      start = .ms_descriptor_temporal_text(dataset_meta$temporal_start[1])
    )
    if (.ms_meta_scalar_present(dataset_meta$temporal_end)) {
      datapackage$temporal$end <-
        .ms_descriptor_temporal_text(dataset_meta$temporal_end[1])
    }
  }
  datapackage
}

# The top-level descriptor keys that belong to a rebuild. `creator` and `license`
# are the two `read_salmon_datapackage()` still reads as `dataset.csv` cells from
# a descriptor that predates `contributors` and `licenses`.
.ms_descriptor_rebuilt_keys <- function() {
  c(
    "profile", "name", "id", "title", "description", "sdp", "resources",
    "contributors", "licenses", "temporal", "creator", "license"
  )
}

# A resource that is a data table, which `tables.csv` alone declares.
#
# `resource` is a parsed entry of `datapackage.json`, so each key is read by
# its whole name, with `[[`. `$` on a list also answers for the one longer name
# that starts with the text: `resource$profile` read `profileNote`, and
# `resource$path` read `pathNote` (hub item B-526). The functions below that
# read the parsed file do the same.
.ms_descriptor_is_data_table <- function(resource) {
  identical(resource[["profile"]], "tabular-data-resource") &&
    !isTRUE(startsWith(.ms_descriptor_text(resource[["path"]]), "metadata/"))
}

# Complete a rebuilt descriptor with what an in-place rewrite leaves standing.
#
# `write_salmon_datapackage()` replaces only the files it owns, so the
# observation-structure files survive it, and a descriptor that stopped
# declaring them is one validation refuses. They are declared from what is on
# disk rather than copied from the previous descriptor, so a descriptor that
# lost them, or cannot be parsed, is repaired by the same rewrite.
#
# The rest is the top-level keys a person added, except one that names a
# `dataset.csv` column with a value: the CSV is canonical, so an older copy must
# not outlive it. They describe one dataset, so a package written over another
# dataset's does not take them, and the writer says so. An added RESOURCE is not
# kept. The SDP profile requires every
# resource to be a table with a schema, so keeping a document there would write a
# descriptor the profile refuses; the writer says what it left out instead.
#
# Called before `.ms_descriptor_apply_dataset_meta()`, which appends its keys, so
# that a setter's patch and a rebuild put the added keys in one place.
.ms_descriptor_keep_unowned <- function(datapackage, path, dataset_meta) {
  if (all(file.exists(unlist(.ms_sdp_observation_paths(path))))) {
    datapackage$resources <- c(
      datapackage$resources, .ms_sdp_observation_descriptor_resources()
    )
    datapackage$sdp$metadata <- c(
      datapackage$sdp$metadata, .ms_sdp_observation_descriptor_metadata()
    )
  }

  previous_path <- file.path(path, "datapackage.json")
  if (!file.exists(previous_path)) {
    return(datapackage)
  }
  previous <- tryCatch(
    jsonlite::read_json(previous_path, simplifyVector = FALSE),
    error = function(cnd) NULL
  )
  if (!is.list(previous) || is.null(names(previous))) {
    cli::cli_warn(
      "The old {.file datapackage.json} could not be read as a JSON object, so anything added to it by hand is not in the new one."
    )
    return(datapackage)
  }

  # `previous` is the parsed old file: each key of it, and of an entry of its
  # `resources`, is read by its whole name.
  left_out <- purrr::discard(
    purrr::keep(previous[["resources"]] %||% list(), is.list),
    function(resource) {
      identical(resource[["profile"]], "tabular-data-resource") ||
        .ms_descriptor_text(resource[["path"]]) %in%
          purrr::map_chr(datapackage$resources, "path")
    }
  )
  if (length(left_out) > 0L) {
    named <- purrr::map_chr(left_out, function(resource) {
      paste(
        unlist(resource[["path"]] %||% resource[["name"]] %||% "(no path)"),
        collapse = ", "
      )
    })
    cli::cli_warn(c(
      "The new {.file datapackage.json} leaves out {length(left_out)} entr{?y/ies} of {.field resources} that {?is not a table/are not tables}.",
      .ms_cli_bullets(named, "x"),
      "i" = "The SDP profile accepts only tables there. Describe a document under a top-level key of its own, such as {.field sources}, which a rewrite keeps."
    ))
  }

  stated <- names(dataset_meta)[
    purrr::map_lgl(dataset_meta, .ms_meta_scalar_present)
  ]
  added <- setdiff(names(previous), c(.ms_descriptor_rebuilt_keys(), stated))
  # `previous$id` answered for a key named `identifier`, so a package whose old
  # file had that key and no `id` was taken for another dataset.
  if (length(added) > 0L && !is.null(previous[["id"]]) &&
      !.ms_descriptor_same(previous[["id"]], datapackage$id)) {
    cli::cli_warn(c(
      "The old {.file datapackage.json} describes another dataset, so the new one leaves out what was added to it by hand.",
      .ms_cli_bullets(added, "x")
    ))
    return(datapackage)
  }
  c(datapackage, previous[added])
}

# The descriptor's spelling of one `dataset.csv` temporal cell.
#
# THE RENDERER IS CHOSEN BY TYPE because two baselines meet at this field, and
# which one applies depends on what upstream has already done to the value:
#
#   Date     never arrives typed. `.ms_align_cols()` renders every metadata
#            frame's Date columns to padded ISO text (backlog #93 item 2), so
#            both writers receive that one text and already agree.
#   POSIXct  arrives typed, deliberately: #93 item 1 ruled that
#            `.ms_iso_date_columns()` leaves instants alone, and that ruling
#            stands. So it reaches both writers, and each rendered it its own
#            way -- backlog #115. Brett ruled on 2026-09-14 that the descriptor
#            takes readr's ISO instant form, so this branch asks readr for the
#            very bytes `metadata/dataset.csv` will carry.
#
# Everything else stays on `.ms_iso_character()`, unchanged and deliberately so.
# A character cell in particular keeps today's behaviour exactly: widening this
# to "whatever readr would write" would move the descriptor for text input too,
# which is a different question from the one that was ruled.
.ms_descriptor_temporal_text <- function(value) {
  if (inherits(value, "POSIXt")) {
    return(.ms_readr_instant_character(value))
  }
  .ms_iso_character(value)
}

# Update one resource's schema fields from the (already updated) dictionary.
# Only touches the keys above and only for columns the review changed, so a
# descriptor a user hand-edited elsewhere survives untouched.
#
# `descriptor` is the parsed file, so its keys, and those of a resource, of a
# schema and of a field, are read by their whole names.
.ms_descriptor_sync_fields <- function(descriptor, dictionary, changed) {
  if (is.null(descriptor) || is.null(descriptor[["resources"]]) || nrow(changed) == 0L) {
    return(descriptor)
  }
  keys <- .ms_descriptor_field_keys()

  descriptor$resources <- lapply(descriptor[["resources"]], function(resource) {
    resource_name <- resource[["name"]] %||% ""
    schema <- resource[["schema"]]
    if (!is.list(schema) || is.null(schema[["fields"]])) {
      return(resource)
    }
    schema$fields <- lapply(schema[["fields"]], function(field) {
      column <- field[["name"]] %||% ""
      hit <- which(
        as.character(changed$table_id) == as.character(resource_name) &
          as.character(changed$column_name) == as.character(column)
      )
      if (length(hit) == 0L) {
        return(field)
      }
      dict_row <- which(
        as.character(dictionary$table_id) == as.character(resource_name) &
          as.character(dictionary$column_name) == as.character(column)
      )
      if (length(dict_row) != 1L) {
        return(field)
      }
      for (key in names(keys)) {
        if (!key %in% names(dictionary)) {
          next
        }
        value <- .ms_scalar_text(dictionary[[key]][[dict_row]])
        # Present when non-empty, absent when empty -- exactly the
        # `if (!is.na(...) && ... != "")` shape the writer uses.
        field[[keys[[key]]]] <- if (nzchar(value)) value else NULL
      }
      field
    })
    resource$schema <- schema
    resource
  })
  descriptor
}

# The columns that say WHICH metadata cell a suggestion row is about. A recorded
# hand-picked accept copies exactly these from the slot it decides, so
# `review_semantics()` addresses, filters and prints it the way it does a
# retrieved candidate: `target_sdp_file`, `target_row_key` and
# `target_sdp_field` make its slot id, `code_value` keeps a code-level slot
# resolvable, and `target_scope` keeps `apply_semantic_suggestions(strategy =
# "reviewed")` from dropping it as a non-column target. Everything else on a
# suggestion row describes the *candidate* -- its label, source, definition,
# score, retrieval trace -- and is left empty, because nothing is known about a
# term the reviewer typed.
#
# The same nine columns as metasalmonpy's `_SLOT_ADDRESS_COLUMNS`
# (`metadata_write.py`), so both implementations record the same row.
.ms_review_slot_address_cols <- function() {
  c(
    "dataset_id",
    "table_id",
    "column_name",
    "code_value",
    "dictionary_role",
    "target_scope",
    "target_sdp_file",
    "target_sdp_field",
    "target_row_key"
  )
}

# What `source` says on a recorded hand-picked accept. `source` otherwise names
# the vocabulary retrieval found a candidate in; left empty, the row would read
# as a candidate from an unnamed source rather than as a term the reviewer
# supplied. The value metasalmonpy writes (`_HAND_PICKED_SOURCE`).
.ms_review_hand_picked_source <- function() {
  "user"
}

# Which rows of a suggestion table are a recorded hand-picked accept -- the rows
# `.ms_review_with_hand_picked_accept()` writes -- rather than retrieval output.
# Read wherever retrieval evidence is weighed, so a reviewer's decision is never
# counted as something a search returned. `source` is compared trimmed and
# lower-cased, the way `detect_semantic_term_gaps()` normalises it.
.ms_review_is_hand_picked <- function(suggestions) {
  if (nrow(suggestions) == 0L || !"source" %in% names(suggestions)) {
    return(rep(FALSE, nrow(suggestions)))
  }
  source <- tolower(trimws(as.character(suggestions$source)))
  !is.na(source) & source == .ms_review_hand_picked_source()
}

# Record an accepted IRI that no candidate row in its slot carries -- the
# `accept_suggestion(iri = )` escape hatch for a term retrieval never surfaced.
#
# The slot gains a NEW row rather than an existing candidate being relabelled.
# Marking a candidate `accepted` when its own `iri` is not the one accepted would
# be a worse record than the missing one: its `label`, `source`, `ontology`,
# `definition` and `score` would all describe a term nobody chose. The shortlist
# rows are accurate as they stand -- none of them was selected -- and the thing
# with no row is the term the reviewer supplied, so it gets one.
#
# It is inserted at the HEAD of its slot, not appended to the file, because
# `review_semantics()` derives `rank` from file position and then drops every
# row past `max_candidates` (5 by default). Appended behind a full shortlist the
# record would rank 6 or lower and be filtered straight back out -- the same
# decision lost one layer further on. At the head it ranks 1, which is also what
# makes a replayed `accept_suggestion(..., rank = 1)` re-accept the term that
# was actually chosen. The retrieved candidates keep their relative order, so
# this is a position, not a re-ranking.
.ms_review_with_hand_picked_accept <- function(suggestions, in_slot, accepted_iri) {
  at <- which(in_slot)[[1]]
  record <- suggestions[at, , drop = FALSE]
  for (name in setdiff(names(record), .ms_review_slot_address_cols())) {
    # Indexing by `NA_integer_` gives one missing value of the column's own
    # type, so the row binds without coercing any column.
    record[[name]] <- record[[name]][NA_integer_]
  }
  record$iri <- accepted_iri
  if ("source" %in% names(record)) {
    record$source <- .ms_review_hand_picked_source()
  }
  record$decision <- "accepted"
  dplyr::bind_rows(
    suggestions[seq_len(at - 1L), , drop = FALSE],
    record,
    suggestions[seq.int(at, nrow(suggestions)), , drop = FALSE]
  )
}

#' Write semantic review decisions into a package
#'
#' Applies the decisions recorded by [accept_suggestion()] and
#' [reject_suggestion()] to a written Salmon Data Package. Accepted IRIs are
#' written with the `REVIEW:` prefix stripped; rejected slots are cleared;
#' every other field, and every data CSV byte, is left untouched.
#'
#' Safe to re-run: applying the same review twice produces identical bytes.
#' Only fields carrying a decision are written, so undecided slots keep their
#' `REVIEW:` markers.
#'
#' The metadata CSVs, `semantic_suggestions.csv` and `datapackage.json` are
#' installed as one transactional set -- the descriptor duplicates the
#' dictionary's IRI fields, and a half-applied edit would leave the package
#' quietly self-inconsistent.
#'
#' @param path Path to the package directory.
#' @param review An `ms_semantic_review` object carrying decisions.
#' @param quiet Logical; suppress the summary message.
#'
#' @return The package path, invisibly.
#' @seealso [review_semantics()], [accept_suggestion()]
#' @export
#'
#' @examples
#' \dontrun{
#' pkg <- create_sdp(resources, dataset_id = "demo-1")
#' review <- review_semantics(pkg)
#' review <- accept_suggestion(review, "spawner_count", "variable", rank = 1)
#' apply_sdp_semantics(pkg, review)
#' validate_salmon_datapackage(pkg, require_iris = TRUE)
#' }
apply_sdp_semantics <- function(path, review, quiet = FALSE) {
  .ms_review_assert_review(review)
  if (!is.character(path) || length(path) != 1L || is.na(path) || !dir.exists(path)) {
    cli::cli_abort("{.arg path} must be an existing Salmon Data Package directory.")
  }

  decisions <- .ms_review_decisions(review)
  if (nrow(decisions) == 0L) {
    if (!isTRUE(quiet)) {
      cli::cli_inform(c(
        "No decisions to apply.",
        "i" = "Record some with {.fn accept_suggestion} or {.fn reject_suggestion} first."
      ))
    }
    return(invisible(path))
  }

  unsupported <- setdiff(unique(decisions$target_file), .ms_review_writable_files())
  if (length(unsupported) > 0) {
    cli::cli_abort(c(
      "Cannot write decisions for these metadata files.",
      .ms_cli_bullets(unsupported, "x")
    ))
  }

  # Containment BEFORE any read or write, matching `write_salmon_datapackage()`:
  # a `metadata/` replaced by a symlink would otherwise be read, and then
  # written through, outside the package.
  managed <- c(
    .ms_metadata_path(path, .ms_review_writable_files()),
    file.path(path, "semantic_suggestions.csv"),
    file.path(path, "datapackage.json")
  )
  .ms_assert_managed_path_contained(path, managed)

  frames <- list()
  paths <- list()
  for (file_name in unique(decisions$target_file)) {
    located <- .ms_locate_metadata_file(path, file_name)
    if (length(located) != 1L || is.na(located) || dir.exists(located)) {
      cli::cli_abort(c(
        "Decisions target a metadata file the package does not have.",
        "x" = paste0("Missing: ", .ms_cli_escape(file_name))
      ))
    }
    frames[[file_name]] <- tibble::as_tibble(.ms_read_metadata_csv(located))
    paths[[file_name]] <- located
  }

  applied <- 0L
  changed_columns <- decisions[0, c("table_id", "column_name"), drop = FALSE]

  for (i in seq_len(nrow(decisions))) {
    row <- decisions[i, , drop = FALSE]
    file_name <- .ms_scalar_text(row$target_file)
    field <- .ms_scalar_text(row$target_field)
    frame <- frames[[file_name]]
    keys <- .ms_review_target_keys(file_name)

    if (!field %in% names(frame)) {
      frame[[field]] <- NA_character_
    }
    hits <- .ms_review_match_rows(frame, row, keys)
    if (length(hits) != 1L) {
      cli::cli_abort(c(
        "A decision does not address exactly one metadata row.",
        "x" = paste0(
          .ms_cli_escape(file_name), " \u00b7 ", .ms_cli_escape(.ms_scalar_text(row$target_row_key)),
          " matched ", length(hits), " rows."
        ),
        "i" = "Rebuild the review from the package you are writing to."
      ))
    }

    # A hand-edited accept can still have a missing decision IRI. Preserve the
    # earlier empty write value without trimming any actual decision bytes.
    decision_iri <- as.character(row$decision_iri[[1]])
    if (is.na(decision_iri)) {
      decision_iri <- ""
    }
    frame[[field]][[hits]] <- if (identical(row$decision[[1]], "accept")) {
      decision_iri
    } else {
      NA_character_
    }

    # `term_type` is the dictionary's declaration of what kind of thing
    # `term_iri` names. `apply_semantic_suggestions()` infers it whenever it
    # writes a `term_iri`; a reviewed write that skipped it would leave the two
    # disagreeing, and clearing the IRI without clearing the type would leave a
    # type describing nothing.
    if (identical(file_name, "column_dictionary.csv") && identical(field, "term_iri") &&
        "term_type" %in% names(frame)) {
      frame$term_type[[hits]] <- if (identical(row$decision[[1]], "accept")) {
        # `term_type` describes the candidate. When the decision is a
        # hand-supplied `iri =` rather than a shortlisted candidate, the
        # candidate row on which the decision was recorded describes a
        # *different* term, so its type is not evidence about this one. An
        # `iri =` that a shortlisted candidate carries is recorded on that
        # candidate's row (`accept_suggestion()`), so it takes the first branch,
        # exactly as the same candidate accepted by `rank =` does. The row's
        # IRI is read as a decision records it, without a `REVIEW:` marker,
        # the rendering `accept_suggestion()` selected the row by.
        if (identical(.ms_review_decision_iri(row$iri), decision_iri)) {
          .ms_scalar_text(row$term_type)
        } else {
          "skos_concept"
        }
      } else {
        NA_character_
      }
    }

    frames[[file_name]] <- frame
    applied <- applied + 1L
    if (identical(file_name, "column_dictionary.csv")) {
      changed_columns <- rbind(
        changed_columns,
        data.frame(
          table_id = .ms_scalar_text(row$table_id),
          column_name = .ms_scalar_text(row$column_name),
          stringsAsFactors = FALSE
        )
      )
    }
  }

  writes <- list()
  align <- list(
    "column_dictionary.csv" = .ms_dictionary_cols,
    "codes.csv" = .ms_codes_cols,
    "tables.csv" = .ms_table_meta_cols
  )
  for (file_name in names(frames)) {
    aligned <- .ms_align_cols(frames[[file_name]], align[[file_name]]())
    writes[[paths[[file_name]]]] <- .ms_sdp_extension_csv_bytes(aligned, na = .ms_csv_na_token())
  }

  # The descriptor duplicates the dictionary's IRI fields, so it is part of the
  # same logical edit. Patched surgically rather than rebuilt: a rebuild would
  # have to re-derive every resource entry from metadata this call did not
  # read, and would silently discard descriptor content a user added.
  descriptor_path <- file.path(path, "datapackage.json")
  if (file.exists(descriptor_path) && !dir.exists(descriptor_path) &&
      "column_dictionary.csv" %in% names(frames) && nrow(changed_columns) > 0L) {
    descriptor <- tryCatch(
      jsonlite::read_json(descriptor_path, simplifyVector = FALSE),
      error = function(error) {
        .ms_abort_external("Could not parse datapackage.json: ", conditionMessage(error))
      }
    )
    descriptor <- .ms_descriptor_sync_fields(
      descriptor,
      frames[["column_dictionary.csv"]],
      changed_columns
    )
    writes[[descriptor_path]] <- .ms_datapackage_json_bytes(descriptor)
  }

  # The decision record on disk. `apply_semantic_suggestions(strategy =
  # "reviewed")` has always filtered a `decision` column that nothing wrote --
  # this is that missing producer, and it is what makes the decision survive in
  # the package rather than only in the user's script.
  suggestions_path <- file.path(path, "semantic_suggestions.csv")
  if (file.exists(suggestions_path) && !dir.exists(suggestions_path)) {
    suggestions <- tibble::as_tibble(.ms_read_metadata_csv(suggestions_path, valid_utf8 = FALSE))
    if (all(c("target_sdp_file", "target_row_key", "target_sdp_field", "iri") %in% names(suggestions))) {
      # Existing decisions are PRESERVED, not reset. Blanking the column first
      # made the file a record of the last review object rather than of the
      # package: a reviewer who rejected four slots on Monday and accepted two
      # more on Tuesday lost Monday's four, because the Tuesday review object
      # did not carry them. Every slot this call decides is rewritten whole
      # (including the `not_selected` siblings), so preserving costs nothing
      # and only slots nobody touched keep their earlier answer.
      if (!"decision" %in% names(suggestions)) {
        suggestions$decision <- NA_character_
      }
      # `decision_reason` is the "why", and it is the field this feature's
      # whole thesis is about. It lived only on the in-memory review object and
      # printed to the console; the bare word `rejected` was all that reached
      # disk, so the one thing a later reader most needs -- why no candidate
      # fitted -- was the one thing not recorded.
      if (!"decision_reason" %in% names(suggestions)) {
        suggestions$decision_reason <- NA_character_
      }
      for (i in seq_len(nrow(decisions))) {
        row <- decisions[i, , drop = FALSE]
        # Recomputed for every decision rather than once before the loop: a
        # hand-picked accept INSERTS a row below, which shifts every later
        # position, so a slot vector computed up front would address the wrong
        # rows from the first insertion on.
        in_slot <- .ms_review_slot_id(suggestions) == row$slot_id[[1]]
        if (!any(in_slot)) {
          next
        }
        if (identical(row$decision[[1]], "reject")) {
          suggestions$decision[in_slot] <- "rejected"
          suggestions$decision_reason[in_slot] <- .ms_scalar_text(row$decision_reason)
          next
        }
        accepted_iri <- as.character(row$decision_iri[[1]])
        if (is.na(accepted_iri)) {
          accepted_iri <- ""
        }
        # `%in%`, not `==`: a candidate row with no IRI compares as `NA`, and
        # `any()` of a mask holding an `NA` and no `TRUE` is `NA`, not `FALSE`.
        # Each IRI is read through `.ms_review_decision_iri()`, as
        # `accept_suggestion()` and the `term_type` check above read it.
        # Stripped without the trim, a quoted IRI that kept a trailing newline
        # was missed here, and the IRI gained a hand-picked row (hub item B-221).
        accepted <- in_slot &
          .ms_review_decision_iri(suggestions$iri) %in% accepted_iri
        suggestions$decision[in_slot] <- "not_selected"
        suggestions$decision_reason[in_slot] <- NA_character_
        if (any(accepted)) {
          suggestions$decision[accepted] <- "accepted"
        } else {
          # A shortlist match was the only way an `accepted` row was ever
          # written, so an IRI supplied with `accept_suggestion(iri = )` left
          # this mask empty: every candidate became `not_selected`, nothing
          # became `accepted`, and the decision survived only in the user's
          # script -- while `column_dictionary.csv` carried it. Nothing in the
          # package could replay it, because `not_selected` is not a recorded
          # decision (`.ms_review_recorded_decisions()`), and the slot left the
          # next queue only because its field was now filled. Hub queue B-176.
          suggestions <- .ms_review_with_hand_picked_accept(suggestions, in_slot, accepted_iri)
        }
      }
      # `""` and `NA` share the empty CSV field, so a reason that was never
      # given round-trips as absent rather than as an empty string.
      blank_reason <- !is.na(suggestions$decision_reason) &
        !nzchar(trimws(suggestions$decision_reason))
      suggestions$decision_reason[blank_reason] <- NA_character_
      writes[[suggestions_path]] <- .ms_sdp_extension_csv_bytes(
        suggestions,
        na = .ms_csv_na_token()
      )
    }
  }

  .ms_commit_package_write(
    path,
    writes,
    managed_paths = names(writes),
    prune = FALSE
  )

  if (!isTRUE(quiet)) {
    cli::cli_alert_success(
      "Applied {applied} semantic review decision{?s} to {.path {path}}."
    )
    cli::cli_inform(c(
      "i" = "Check the result with {.code validate_salmon_datapackage(path, require_iris = TRUE)}."
    ))
  }
  invisible(path)
}
