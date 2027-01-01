#' Write a Salmon Data Package from preassembled metadata
#'
#' Advanced/manual writer for cases where you already have the canonical Salmon
#' Data Package (SDP) metadata tables assembled. It writes the SDP CSV metadata
#' files under `metadata/` (`dataset.csv`, `tables.csv`,
#' `column_dictionary.csv`, and optional `codes.csv`) plus the data resource
#' files themselves under `data/`. For interoperability with Frictionless-style
#' tooling, the function also emits a derived `datapackage.json` descriptor at
#' the package root.
#'
#' The SDP CSV files remain the canonical package metadata. `datapackage.json`
#' is a convenience export, not the source of truth.
#'
#' The write is transactional: every output is fully rendered before anything on
#' disk is deleted or replaced, and a failure while installing the rendered files
#' restores the previous package. An error partway through therefore leaves an
#' existing package intact rather than destroyed. That includes `prune = TRUE`,
#' which deletes the old files only when the new package is in place. If R itself
#' is killed while it swaps the two, the old files are in the folder `old`, inside
#' a folder of the package whose name starts with `.sdp-prune-`.
#'
#' macOS and Windows take `data/Sub` and `data/sub` for one folder. There a folder
#' under `data/` keeps the name that it has on disk, and `tables.csv` gets that
#' name, with a message, so that the package can also be read on Linux. With
#' `prune = TRUE` no old folder stays, so the first table in `resources` with the
#' folder gives its name.
#'
#' @section Data files that were not read:
#' A rewrite does not know the rows of a data file that
#' [read_salmon_datapackage()] did not give you. That is a file:
#'
#' * that `tables.csv` lists in a row with no `table_id`, or that a resource
#'   with no `name` lists, where the package is read from `datapackage.json`;
#' * whose `file_name` the reader does not find, such as `data\b.csv` on Linux
#'   and macOS;
#' * whose rows a later row with the same `table_id` replaced;
#' * that is not UTF-8, or that a `tables.csv` that is not UTF-8 lists,
#'   because the reader stops for both;
#' * that `tables.csv` lists and `datapackage.json` does not, where the
#'   package is read from `datapackage.json`.
#'
#' The package is read from `datapackage.json` where `dataset.csv`,
#' `tables.csv` or `column_dictionary.csv` is missing.
#'
#' With `prune = FALSE`, such a file stays on disk, and a message names it
#' where the new `tables.csv` does not list it. Each file is tested by itself:
#' where the reader stops for one data file, the other files of the package do
#' not count as files that were not read.
#'
#' With `prune = FALSE`, the function also stops, and changes no file, where
#' it would write a table over such a file at a path that you did not give.
#' The writer chooses the path for a `file_name` that is blank or outside
#' `data/`, and for one whose text is not the path of the file on this system,
#' such as `data\b.csv` on Linux and macOS. To replace the file, take its row
#' out of `table_meta` and give its path as the `file_name`. For
#' [create_sdp()], the name of a table gives the path `data/<name>.csv`, so a
#' table with the name of such a file replaces it.
#'
#' With `prune = TRUE`, the function stops, and changes no file, for a file
#' whose row or resource has no id, and for the files of a `tables.csv` that
#' is not UTF-8. It does not stop for a file that this call writes at a path
#' that you gave. It deletes the others, as each file that this call does not
#' write, and it writes a table over them also at a path that you did not
#' give.
#'
#' @param resources Named list of data frames/tibbles (one per resource). The
#'   name of each is its `table_id`. Each column must hold one value in each
#'   row: the function stops for a list column, and for others that a CSV file
#'   cannot hold. A time (POSIXct) is written with whole seconds, and the
#'   function warns where that cuts a fraction of a second. The data files of a
#'   package are UTF-8: the function stops, and changes no file, where a column
#'   of text, a factor or a column name has text that is not valid UTF-8, and
#'   it names the table, the column and the row. Text that R marks as latin1
#'   is valid, and is written as UTF-8.
#' @param dataset_meta Tibble with dataset-level metadata (one row)
#' @param table_meta Tibble with table-level metadata (one row per table). The
#'   function stops where a table in `resources` has more than one row here.
#' @param dict Dictionary tibble with column definitions
#' @param codes Optional tibble with code lists. A dictionary with a
#'   `categorical` column needs one: [validate_salmon_datapackage()] refuses a
#'   package that has such a column and no `metadata/codes.csv`.
#' @param path Character; directory path where package will be written
#' @param format Character; resource format: `"csv"` (default, only format supported)
#' @param overwrite Logical; if `FALSE` (default), errors when `path` is a
#'   directory that already holds something. An existing but *completely empty*
#'   directory is written into without `overwrite` — there is nothing there to
#'   destroy — while a dot-file, a stale `.sdp-package` ownership sentinel, or an
#'   empty `data/` subdirectory all count as content and still require it. If
#'   `TRUE`, the package is updated in place — see `prune`. Replacement is only
#'   allowed for a directory recognised as a package: one holding the shared
#'   `.sdp-package` ownership sentinel, or its SDP metadata. An older
#'   `.metasalmon-package` sentinel on its own is not recognised.
#' @param write_datapackage Logical; if `TRUE` (default), write a root
#'   `datapackage.json` descriptor declaring the SDP Frictionless profile after
#'   package validation passes. Use `FALSE` for draft authoring output.
#' @param prune Logical; if `FALSE` (default), only files this writer owns are
#'   replaced or removed: the `metadata/` SDP CSVs, the `data/` resources
#'   declared in `tables.csv`, `datapackage.json`, and the ownership sentinel.
#'   The file of a table that a previous write declared and this one does not
#'   is removed. A table that
#'   `table_meta` lists and `resources` has no data for keeps its own file, and
#'   the writer stops where its `file_name` is another one. Everything else is
#'   preserved — reviewed SSSOM mappings and measurement decompositions under
#'   `metadata/semantic/`, EML and EDH XML, `eml-mapping.yml`, review notes, and
#'   `publication/` artifacts. The new `datapackage.json` still declares the
#'   observation structures under `metadata/structure/`, and keeps the top-level
#'   keys you added to the old one (such as `sources`), unless `dataset_meta`
#'   has a value in a column of that name. Keys added to the descriptor of
#'   another dataset are left out with a warning. So is a `resources` entry you
#'   added that is not a table, because the SDP profile accepts only
#'   tables there. If `TRUE`, every entry in the directory that this call does
#'   not write is deleted, after the new package is in place. Requires
#'   `overwrite = TRUE`. The section on data files that were not read has the
#'   exceptions to both.
#'
#' @return Invisibly returns the path to the created package
#'
#' @export
#'
#' @examples
#' # Create a simple package
#' resources <- list(main_table = mtcars)
#' dataset_meta <- tibble::tibble(
#'   dataset_id = "test-1",
#'   title = "Test Dataset",
#'   description = "A test dataset"
#' )
#' table_meta <- tibble::tibble(
#'   dataset_id = "test-1",
#'   table_id = "main_table",
#'   file_name = "data/main_table.csv",
#'   table_label = "Main Table"
#' )
#' dict <- infer_dictionary(mtcars, dataset_id = "test-1", table_id = "main_table")
#' write_salmon_datapackage(
#'   resources, dataset_meta, table_meta, dict,
#'   path = tempfile("sdp-example-")
#' )
write_salmon_datapackage <- function(
    resources,
    dataset_meta,
    table_meta,
    dict,
    codes = NULL,
    path,
    format = "csv",
    overwrite = FALSE,
    write_datapackage = TRUE,
    prune = FALSE
) {
  if (!identical(format, "csv")) {
    cli::cli_abort("Only CSV format is supported. Use {.code format = 'csv'}")
  }

  # Validate inputs
  if (!inherits(dataset_meta, "data.frame") || nrow(dataset_meta) != 1) {
    cli::cli_abort("{.arg dataset_meta} must be a single-row tibble")
  }

  if (!inherits(table_meta, "data.frame") || nrow(table_meta) == 0) {
    cli::cli_abort("{.arg table_meta} must be a non-empty tibble")
  }

  if (!is.list(resources) || length(resources) == 0) {
    cli::cli_abort("{.arg resources} must be a named list of data frames")
  }

  if (is.null(names(resources)) || any(!nzchar(names(resources)))) {
    cli::cli_abort("{.arg resources} must be a named list")
  }

  # Before anything reads the text: `trimws()` stops on such text with a bare
  # error, and what gets past it goes to `datapackage.json` (B-543).
  .ms_abort_invalid_utf8_arg(dataset_meta, "dataset_meta")
  .ms_abort_invalid_utf8_arg(table_meta, "table_meta")
  .ms_abort_invalid_utf8_arg(dict, "dict")
  .ms_abort_invalid_utf8_arg(codes, "codes")

  # Validate dictionary (also normalizes optional columns)
  dict <- validate_dictionary(dict, require_iris = FALSE)

  dataset_meta <- .ms_fill_review_placeholders_dataset_meta(.ms_normalize_dataset_meta(dataset_meta))
  # The rows as the caller gave them, for the rule of B-538 below. The reader
  # compares the rows as the file has them, so a blank field is not to count
  # here as the text that the next line puts in it.
  given_table_meta <- .ms_normalize_table_meta(table_meta)
  table_meta <- .ms_fill_review_placeholders_table_meta(given_table_meta)
  dict <- .ms_fill_review_placeholders_dictionary(.ms_normalize_dictionary(dict))
  codes <- .ms_normalize_codes(codes)

  dataset_id <- dataset_meta$dataset_id[1]
  # `target_dataset_id` exists because `dict` has a `dataset_id` column: a local
  # of the same name is shadowed by the dplyr data mask, which would turn the
  # scoping filter below into a no-op and leak other datasets' columns.
  target_dataset_id <- dataset_id

  # Resolve every resource file name BEFORE preparing the directory, so the set
  # of paths this call will write is exactly the set it is allowed to delete.
  # Resolving inside the write loop instead would let the two drift apart.
  # A name that is missing or blank is the id of no table, so a row of
  # `table_meta` with no `table_id` does not take its data (B-542).
  resource_names <- names(resources)
  nameless <- .ms_blank_text(resource_names)
  if (any(nameless)) {
    cli::cli_warn(c(
      "{sum(nameless)} table{?s} in {.arg resources} {?has/have} no name, skipping",
      "i" = "The name of a table in {.arg resources} is its {.field table_id}."
    ))
  }
  writable_resources <- intersect(resource_names[!nameless], table_meta$table_id)
  skipped_resources <- setdiff(resource_names[!nameless], writable_resources)
  for (resource_name in skipped_resources) {
    cli::cli_warn(
      "No table metadata found for resource {.val {resource_name}}, skipping"
    )
  }

  .ms_assert_writable_columns(resources[writable_resources])
  # The data files of a package are UTF-8, as its metadata files are.
  .ms_abort_invalid_utf8_tables(resources[writable_resources])

  # A factor cannot take a path that is not one of its levels.
  table_meta$file_name <- as.character(table_meta$file_name)
  # One table of data cannot go to two rows (B-538). The ids as the file has
  # them, because `a` and `a ` are one id to a reader.
  written_ids <- .ms_ids_as_written(table_meta$table_id)
  repeated <- written_ids %in% written_ids[duplicated(written_ids)]
  repeated <- unique(written_ids[repeated & table_meta$table_id %in% writable_resources])
  if (length(repeated) > 0) {
    rows <- which(written_ids == repeated[[1]])
    twice <- table_meta$file_name[rows]
    named <- !is.na(twice) & nzchar(trimws(twice))
    # The file that each row names, as the row gives it: one spelling for one
    # path, and not the place in `data/` that the loop below gives to it. A file
    # at `a.csv` and one at `data/a.csv` are two files, and both can be there. A
    # name that is refused stands for itself.
    files <- rep(NA_character_, length(rows))
    files[named] <- vapply(twice[named], function(file) {
      tryCatch(
        .ms_one_spelling(.ms_normalize_resource_file_name(file)),
        error = function(error) file
      )
    }, character(1))
    found <- .ms_rows_of_one_id(given_table_meta[rows, , drop = FALSE], files)
    # Each file once, as its first row spells it.
    twice[!named] <- "(no file_name)"
    twice <- twice[!duplicated(ifelse(named, files, twice))]
    differ <- found$columns
    cli::cli_abort(c(
      paste0(
        "{.arg table_meta} has {length(rows)} rows with the {.field table_id} {.val {repeated[[1]]}}, and {.arg resources} has data for that id. One id is one table with one file",
        if (found$kind == "files") ", so the data of one row would be lost.",
        if (found$kind != "files") "."
      ),
      "i" = if (found$kind == "copies") {
        "These rows all name one file, {.file {twice[[1]]}}, and they are equal in every other column, so they are copies of one row."
      } else if (found$kind == "differ") {
        "These rows all name one file, {.file {twice[[1]]}}, and they differ in {.field {differ}}, so they are not copies of one row."
      } else {
        "The {.field file_name} of these rows: {.file {twice}}."
      },
      "!" = if (found$kind == "differ") {
        "{.pkg metasalmon} 0.6.3 and the releases before it left a package like this after they lost a data file: two tables had one id, and the file of one of them is gone. Compare the package with a backup before you delete a row."
      } else if (found$kind == "copies") {
        # Equal rows are left by that loss too, where the copied row had only
        # another `file_name`. Nothing in the package tells the two apart.
        "{.pkg metasalmon} 0.6.3 or an earlier release can leave equal rows like these after it lost a data file, so compare the package with a backup before you delete a row."
      },
      "i" = if (found$kind == "copies") {
        "Keep one of these rows, and delete the rest. Where the rows come from {.file metadata/tables.csv}, delete them there, then read the package again."
      } else if (found$kind == "differ") {
        "Then keep one row for {.file {twice[[1]]}}, and give each other table a {.field table_id} and a {.field file_name} of its own. Where the rows come from {.file metadata/tables.csv}, change it there, then read the package again."
      } else {
        "Give each row its own {.field table_id}. Where the rows come from {.file metadata/tables.csv}, change it there, then read the package again."
      },
      "i" = "No file was changed."
    ))
  }
  resolved_file_names <- character()
  # The tables whose path the caller did not give, by their ids, each with the
  # reason: the `file_name` is "blank", it is "outside" `data/`, or it is
  # "other" text than a path to the file. The last is added below.
  path_not_given <- character()
  # The `file_name` of each table as the caller gave it.
  given_texts <- character()
  for (resource_name in writable_resources) {
    # `which()`, because a row with no `table_id` compares as NA and not as
    # FALSE, and an NA first would stand for a table with no path (B-542).
    rows <- which(table_meta$table_id == resource_name)
    given <- table_meta$file_name[rows][1]
    if (is.na(given) || given == "") {
      file_name <- file.path("data", paste0(resource_name, ".", format))
      path_not_given[[resource_name]] <- "blank"
    } else {
      file_name <- given
    }
    given_texts[[resource_name]] <- given
    normalized <- .ms_normalize_resource_file_name(file_name)
    file_name <- .ms_force_data_subdir(normalized)
    if (.ms_one_spelling(file_name) != .ms_one_spelling(normalized)) {
      path_not_given[[resource_name]] <- "outside"
    }
    table_meta$file_name[rows] <- file_name
    resolved_file_names[[resource_name]] <- file_name
  }

  # Containment BEFORE reading anything. `.ms_package_managed_paths()` parses the
  # previous `tables.csv`, so a `metadata/` or `metadata/tables.csv` symlinked to
  # a FIFO or an enormous external file would be read before the guard ran. The
  # metadata paths are known without reading, so they can be checked first.
  metadata_names <- c("dataset.csv", "tables.csv", "column_dictionary.csv", "codes.csv")
  .ms_assert_managed_path_contained(
    path,
    c(
      .ms_metadata_path(path, metadata_names),
      # The legacy root-level shadows too: `.ms_locate_metadata_file()` accepts
      # them, so `.ms_previous_declared_data_paths()` will read a root
      # `tables.csv` when `metadata/tables.csv` is absent. Checking only the
      # `metadata/` copies left that path unguarded.
      file.path(path, metadata_names),
      file.path(path, "datapackage.json"),
      .ms_package_sentinel_file(path)
    )
  )
  managed_paths <- .ms_package_managed_paths(path, data_file_names = resolved_file_names)
  previous_tables <- .ms_previous_tables(path)
  # The files of the old `tables.csv`, each as the path that the reader opens.
  previous <- unique(.ms_read_path(path, unname(previous_tables)))
  # The files that `tables.csv` lists, by the id of the table.
  listed <- .ms_listed_file(path, previous_tables, previous_tables)

  # Non-destructive preflight only. Nothing on disk is deleted or replaced
  # until every input-dependent computation below has succeeded: the old
  # ordering unlinked the managed paths here and wrote replacements afterwards,
  # so ANY abort in between -- a typed metadata column, a broken schema bundle,
  # a serialization error -- destroyed the caller's package (backlog #96). The
  # entire write set is rendered to bytes first and every deletion/replacement
  # happens in one place, `.ms_commit_package_write()`, at the end.
  .ms_check_package_write_dir(path, overwrite = overwrite, prune = prune)

  # Before a data file is read below, as `.ms_commit_package_write()` does before
  # it writes one: never through a link that leads outside the package.
  .ms_assert_managed_path_contained(path, managed_paths)

  # Tables that this call lists and has no data for keep their files (B-492).
  keep <- character()
  kept_rows <- integer()
  table_ids <- .ms_ids_as_written(table_meta$table_id)
  has_data <- table_meta$table_id %in% writable_resources
  # New tables with no data and no file.
  empty_rows <- integer()
  if (!isTRUE(prune)) {
    for (row in which(!has_data)) {
      table_meta$file_name[row] <- .ms_kept_file(path, table_meta, row, previous_tables)
      file <- .ms_named_paths(table_meta$file_name[row], table_ids[row])
      keep <- c(keep, file, listed[names(listed) == table_ids[row]])
      if (length(file) > 0 && .ms_is_file(file.path(path, file))) {
        # Not where the call writes the data of another table to a file of both.
        shared <- .ms_other_owners(path, table_meta, row, previous_tables, file)$stay
        if (nzchar(table_ids[row]) && !any(shared %in% table_ids[has_data])) {
          kept_rows <- c(kept_rows, row)
        }
      } else if (!table_ids[row] %in% c("", names(listed))) {
        empty_rows <- c(empty_rows, row)
      }
    }
  }

  # The folders as they are on disk (B-495). `prune = TRUE` leaves none of them.
  # First the tables with data, whose folders this call makes, then the others.
  given_names <- resolved_file_names
  named <- names(.ms_named_paths(table_meta$file_name, seq_len(nrow(table_meta))))
  named <- setdiff(as.integer(named), which(has_data))
  given <- c(given_names, as.character(table_meta$file_name[named]))
  spelled <- .ms_spell_folders(path, given, on_disk = !isTRUE(prune))
  resolved_file_names <- spelled[seq_along(given_names)]
  for (resource_name in names(resolved_file_names)) {
    rows <- which(table_meta$table_id == resource_name)
    table_meta$file_name[rows] <- resolved_file_names[[resource_name]]
  }
  table_meta$file_name[named] <- utils::tail(spelled, length(named))
  spelled <- stats::setNames(spelled, given)

  # The caller also did not give the path where the text of `file_name` does
  # not lead to the file that this call would replace. The writer takes
  # `data\b.csv` for `data/b.csv`. On Linux and macOS that text is no path to
  # the file, and on Windows it is. Only the file system knows, so it is asked.
  for (resource_name in setdiff(names(resolved_file_names), names(path_not_given))) {
    target <- .ms_file_inside(path, resolved_file_names[[resource_name]])
    if (is.na(target)) {
      next
    }
    leads_to <- .ms_file_inside(path, given_texts[[resource_name]])
    if (is.na(leads_to) || is.na(.ms_match_file(path, leads_to, target))) {
      path_not_given[[resource_name]] <- "other"
    }
  }

  # What the reader does with the data files of the package on disk.
  on_disk <- if (!isTRUE(prune)) .ms_reader_files(path)
  # A file whose rows the reader does not hold stays on disk, unless this call
  # writes it (B-542). That is a file of a row with no id, and also one of a
  # row with an id whose file the reader does not find, or whose rows a later
  # row with the same id replaced (B-652): the caller did not get its rows, so
  # a `table_meta` without the row does not ask for the file to be removed.
  # `unlisted` is those that no row of the new `tables.csv` lists.
  unlisted <- character()
  if (!isTRUE(prune)) {
    unread <- c(on_disk$listed, on_disk$not_asked)
    unread <- unread[!.ms_is_held_file(path, unread, on_disk$held)]
    unread <- unname(.ms_each_file_once(path, unread))
    unread <- unread[is.na(.ms_match_file(path, unread, resolved_file_names))]
    keep <- c(keep, unread)
    rows <- .ms_named_paths(table_meta$file_name[!has_data], read_at = path)
    rows <- .ms_listed_file(path, rows, previous_tables)
    unlisted <- unread[is.na(.ms_match_file(path, unread, rows))]
  }

  orphaned <- previous[
    file.exists(file.path(path, previous)) &
      is.na(.ms_match_file(path, previous, c(resolved_file_names, keep)))
  ]
  # The reader stops for a data file that is not UTF-8, so it gave the rows
  # of no such file, and the file stays too (B-652). Only a file that would be
  # removed is tested, because the test reads all of it.
  not_text <- character()
  if (!isTRUE(prune)) {
    not_text <- orphaned[vapply(file.path(path, orphaned), function(file) {
      .ms_is_file(file) && isFALSE(.ms_file_is_utf8(file))
    }, logical(1))]
    orphaned <- setdiff(orphaned, not_text)
    keep <- c(keep, not_text)
  }
  # A new id for a table, with no data and another path, looks like one table that
  # is gone and one that is new. The rows would be deleted.
  gone <- listed[!names(listed) %in% c("", table_ids) & .ms_is_file(file.path(path, listed))]
  gone <- gone[is.na(.ms_match_file(path, gone, c(resolved_file_names, keep)))]
  if (length(empty_rows) > 0 && length(gone) > 0) {
    cli::cli_abort(c(
      "This call has no data and no file for the new table {.val {table_ids[empty_rows[[1]]]}}, and it would delete {.file {gone[[1]]}}, the file of table {.val {names(gone)[[1]]}}, which {.arg table_meta} no longer lists.",
      "i" = "If this is one table with a new id, give {.file {gone[[1]]}} as its {.field file_name}, or give its data with the new id.",
      "i" = "If not, take table {.val {table_ids[empty_rows[[1]]]}} out of {.arg table_meta} until you have its data.",
      "i" = "No file was changed."
    ))
  }
  if (isTRUE(prune)) {
    # A file that the call writes is not lost, but only where the caller gave
    # its path. Where the writer chose the path, the caller did not ask for
    # that file to be replaced.
    chosen <- names(resolved_file_names) %in% names(path_not_given)
    .ms_abort_pruning_unread_files(
      path,
      written = resolved_file_names[!chosen], chosen = resolved_file_names[chosen]
    )
  }
  # The first table that is written to the file of each.
  first_at <- .ms_match_file(path, resolved_file_names, resolved_file_names)

  # The dictionary rows of one table. Without the spaces that a reader trims
  # from the ids, so that this write and a rewrite of the package list the same
  # columns.
  table_dict_of <- function(resource_name) {
    dict %>%
      dplyr::filter(
        trimws(.data$dataset_id) == trimws(.env$target_dataset_id),
        trimws(.data$table_id) == trimws(.env$resource_name) |
          .ms_ids_as_written(.data$table_id) == trimws(.env$resource_name)
      )
  }

  # Render resources to bytes and build the derived datapackage descriptor.
  # `writes` is keyed by absolute target path.
  writes <- list()
  resource_list <- list()
  # The time columns of each table that lose a part of a second in the file.
  cut_seconds <- list()
  for (resource_name in writable_resources) {
    resource_df <- resources[[resource_name]]
    file_name <- resolved_file_names[[resource_name]]

    file_path <- file.path(path, file_name)
    # Rendered to bytes now, installed later by `.ms_commit_package_write()`.
    # `na = ""` on both sides of the round trip, matching the metadata writers
    # below. readr's default writes a missing value as the two characters `NA`,
    # which is a real fisheries code -- so a literal "NA" and a genuinely
    # missing value produced *identical bytes* and the distinction was destroyed
    # at write time, where no reader could recover it.
    # Date columns are rendered here rather than by readr, which reaches
    # `as.character.Date` and emits an unpadded year below 1000 -- text this
    # package's own reader parses as NA. Date only; readr's POSIXct output is
    # already correct and coercing it would change bytes. See
    # `.ms_iso_date_columns()`.
    # A number that readr would give a text that this package does not take
    # back gets its text here too. See `.ms_resource_number_text()`.
    table_types <- table_dict_of(resource_name)
    bytes <- .ms_sdp_extension_csv_bytes(
      .ms_resource_number_text(
        .ms_iso_date_columns(resource_df),
        text_columns = trimws(as.character(table_types$column_name))[
          !table_types$value_type %in% setdiff(.ms_value_types(), "string")
        ]
      ),
      na = .ms_csv_na_token()
    )
    one_file <- .ms_one_spelling(given_names[[resource_name]])
    first <- first_at[match(resource_name, writable_resources)]
    first_file <- .ms_one_spelling(given_names[[first]])
    first_bytes <- writes[[file.path(path, resolved_file_names[[first]])]]
    # Nothing is lost where the two hold the same data.
    if (!is.null(first_bytes) && !identical(first_bytes, bytes)) {
      cli::cli_abort(c(
        "Tables {.val {writable_resources[[first]]}} and {.val {resource_name}} would both be written to {.file {one_file}}, so the data of one would be lost.",
        "i" = if (first_file != one_file) {
          "This file system takes {.file {first_file}} and {.file {one_file}} for one file, or the writer could not test that in {.path {path}}."
        },
        "i" = "The writer puts a {.field file_name} outside {.file data/} into {.file data/} without its folder.",
        "i" = "Give each table its own {.field file_name} under {.file data/}, such as {.file data/2019/sites.csv}.",
        "i" = "No file was changed."
      ))
    }
    owner <- .ms_match_file(path, one_file, keep)
    table_id <- table_ids[match(resource_name, table_meta$table_id)]
    if (!is.na(owner) && .ms_would_replace(file_path, bytes) &&
        is.na(.ms_match_file(path, one_file, listed[names(listed) == table_id]))) {
      # The table that keeps the file. A file also stays with no table, for a
      # row of `table_meta` with no `table_id`: the file that the row lists,
      # and each file that `tables.csv` on disk lists in a row with no id.
      keeper <- names(keep)[owner]
      if (is.na(keeper) || !nzchar(keeper)) {
        cli::cli_abort(c(
          "Table {.val {resource_name}} would be written to {.file {one_file}}, and this call keeps that file as it is, because a row of {.arg table_meta} has no {.field table_id}.",
          "i" = "Give that row a {.field table_id}, or take it out of {.arg table_meta}. Or give table {.val {resource_name}} another {.field file_name} under {.file data/}.",
          "i" = "No file was changed."
        ))
      }
      cli::cli_abort(c(
        "Table {.val {resource_name}} would be written to {.file {one_file}}, and that is the file of table {.val {keeper}}, which this call lists and has no data for.",
        "i" = "Give table {.val {resource_name}} another {.field file_name} under {.file data/}, or give the data of table {.val {keeper}} too, with a path of its own.",
        "i" = "No file was changed."
      ))
    }
    # A file whose rows the reader does not hold is not this call's to replace,
    # unless the caller names it, or asks with `prune = TRUE` to delete what is
    # there. A file that `tables.csv` lists is not held where its row has no
    # id, where the reader finds no file at the text of the row, and where a
    # later row with the same id replaces its rows (B-588).
    #
    # A file that `tables.csv` on disk does not list is not this call's to
    # replace either, also where the reader holds it: the reader can take the
    # tables from `datapackage.json`.
    #
    # The reader also stops for a data file that is not UTF-8, so it gave
    # the rows of no such file (B-633). Only the file that would be replaced
    # is tested, because the test reads all of it.
    chosen_over <- resource_name %in% names(path_not_given) && !isTRUE(prune) &&
      .ms_would_replace(file_path, bytes)
    held <- chosen_over && .ms_is_held_file(path, one_file, on_disk$held)
    not_listed <- chosen_over && is.na(.ms_match_file(path, one_file, listed))
    refused <- held && !not_listed && isFALSE(.ms_file_is_utf8(file_path))
    if (chosen_over && (!held || not_listed || refused)) {
      # The reader holds the file where `tables.csv` on disk does not list it
      # by the path of this call: the reader takes `datapackage.json`, or the
      # `file_name` there is a text that the writer does not take for a path.
      source <- if (held) "tables.csv" else on_disk$source
      # The rows of the source that list a file that is not held, by their ids.
      lists <- !held & !is.na(.ms_match_file(path, on_disk$listed, one_file))
      owners <- names(on_disk$listed)[lists]
      owners <- unique(owners[nzchar(owners)])
      no_id <- any(lists) && length(owners) == 0L
      not_utf8 <- no_id && source == "tables.csv" && .ms_previous_not_utf8(path)
      why <- path_not_given[[resource_name]]
      given <- given_texts[[resource_name]]
      cli::cli_abort(c(
        "Table {.val {resource_name}} would be written to {.file {one_file}}, and that would replace a file that is there.",
        "i" = if (refused) {
          "The file there has bytes that are not valid UTF-8, so {.fn read_salmon_datapackage} stops for it."
        } else if (length(owners) > 0L) {
          "The {.file {source}} on disk lists that file for table {.val {owners}}, and {.fn read_salmon_datapackage} does not hold its rows: it finds no file at the path as it is written there, or it holds another file for that id."
        } else if (not_utf8) {
          "The {.file tables.csv} on disk lists that file, and it has text that is not UTF-8. {.fn read_salmon_datapackage} stops for such a {.file tables.csv}, so it reads no file that it lists."
        } else if (no_id && source == "tables.csv") {
          "The {.file tables.csv} on disk lists that file in a row with no {.field table_id}, so {.fn read_salmon_datapackage} does not read it."
        } else if (no_id) {
          "The {.file datapackage.json} on disk lists that file in a resource with no {.field name}, so {.fn read_salmon_datapackage} does not read it."
        } else {
          "The {.file {source}} on disk does not list that file by this path, or cannot be read."
        },
        "i" = if (why == "blank") {
          "The writer chose this path, because the {.field file_name} of the table is blank."
        } else if (why == "outside") {
          "The writer chose this path, because the {.field file_name} of the table, {.code {given}}, is outside {.file data/}."
        } else {
          "The writer made this path from the {.field file_name} {.code {given}}, which is not the path of that file on this system."
        },
        "i" = "Give the table a {.field file_name} under {.file data/} that is free, or move the other file. To replace the file, give {.code {one_file}} as the {.field file_name}.",
        "i" = "No file was changed."
      ))
    }

    writes[[file_path]] <- bytes
    cut_seconds[[resource_name]] <- .ms_cut_seconds_columns(resource_df)
  }

  # A table that keeps its file is described too.
  written_rows <- match(writable_resources, table_meta$table_id)
  for (row in c(written_rows, kept_rows)) {
    resource_name <- if (row %in% kept_rows) table_ids[row] else as.character(table_meta$table_id[row])
    table_info <- table_meta[row, ]

    table_dict <- table_dict_of(resource_name)

    fields <- purrr::map(
      seq_len(nrow(table_dict)),
      function(i) .ms_descriptor_field_entry(table_dict[i, , drop = FALSE])
    )

    resource_entry <- list(
      name = resource_name,
      path = table_info$file_name,
      profile = "tabular-data-resource",
      schema = list(fields = fields)
    )
    resource_entry <- .ms_descriptor_apply_resource_meta(resource_entry, table_info)

    resource_list[[length(resource_list) + 1]] <- resource_entry
  }

  metadata_resource_list <- .ms_sdp_metadata_resource_entries(include_codes = !is.null(codes))
  resource_list <- c(metadata_resource_list, resource_list)
  sdp_schema <- .ms_load_sdp_schema(quiet = TRUE)

  declared_spec_version <- dataset_meta$spec_version[1]
  if (!is.na(declared_spec_version) && nzchar(trimws(declared_spec_version)) &&
      !identical(trimws(declared_spec_version), sdp_schema$version)) {
    if (.ms_sdp_same_minor_version(trimws(declared_spec_version), sdp_schema$version)) {
      # A patch release keeps the profile, so this is a note, not a problem:
      # every package written before a patch re-vendor would otherwise warn.
      cli::cli_inform(c(
        "i" = "{.file dataset.csv} declares {.val {declared_spec_version}}; the loaded SDP schema is {.val {sdp_schema$version}}, a patch release of the same profile.",
        " " = "The package will carry both values. Clear {.field spec_version} to adopt the loaded schema version."
      ))
    } else {
      cli::cli_warn(c(
        "{.file dataset.csv} declares {.val {declared_spec_version}} but the loaded SDP schema is {.val {sdp_schema$version}}.",
        "i" = "The package will carry both values. Clear {.field spec_version} to adopt the loaded schema version."
      ))
    }
  }

  # Every URI written here comes from the one loaded, self-consistent bundle,
  # so the descriptor can never declare a profile the bundle disagrees with.
  datapackage <- list(
    profile = sdp_schema$profile_uri,
    name = .ms_datapackage_name(dataset_id),
    id = dataset_id,
    title = dataset_meta$title[1],
    description = dataset_meta$description[1],
    sdp = list(
      specVersion = sdp_schema$version,
      profile = sdp_schema$profile_uri,
      rules = sdp_schema$rules_uri,
      metadata = list(
        dataset = "metadata/dataset.csv",
        tables = "metadata/tables.csv",
        columnDictionary = "metadata/column_dictionary.csv",
        codes = if (!is.null(codes)) "metadata/codes.csv" else NULL
      )
    ),
    resources = resource_list
  )

  if (isTRUE(write_datapackage) && !isTRUE(prune)) {
    datapackage <- .ms_descriptor_keep_unowned(datapackage, path, dataset_meta)
  }
  datapackage <- .ms_descriptor_apply_dataset_meta(datapackage, dataset_meta)

  # Render canonical SDP metadata after any file_name defaults were resolved.
  writes[[.ms_metadata_path(path, "dataset.csv")]] <- .ms_sdp_extension_csv_bytes(dataset_meta)
  writes[[.ms_metadata_path(path, "tables.csv")]] <- .ms_sdp_extension_csv_bytes(table_meta)
  writes[[.ms_metadata_path(path, "column_dictionary.csv")]] <- .ms_sdp_extension_csv_bytes(dict)
  if (!is.null(codes)) {
    writes[[.ms_metadata_path(path, "codes.csv")]] <- .ms_sdp_extension_csv_bytes(
      .ms_codes_number_text(codes)
    )
  }

  if (isTRUE(write_datapackage)) {
    writes[[file.path(path, "datapackage.json")]] <- .ms_datapackage_json_bytes(datapackage)
  }
  writes[[.ms_package_sentinel_file(path)]] <- .ms_package_ownership_bytes()

  # The single destructive step: everything above this line is pure
  # computation over the caller's inputs, everything below it is filesystem
  # installation of already-final bytes.
  installed <- .ms_commit_package_write(
    path,
    writes,
    managed_paths = managed_paths,
    keep = keep,
    prune = prune
  )
  # A relative path from a folder that `prune` has deleted leads nowhere.
  if (!dir.exists(path)) {
    path <- installed
  }

  # `.ms_commit_package_write()` names one that it could not remove.
  orphaned <- orphaned[!file.exists(file.path(path, orphaned))]
  if (!isTRUE(prune) && length(orphaned) > 0) {
    cli::cli_alert_info(
      "Removed data resource{?s} no longer declared in {.file tables.csv}: {.file {orphaned}}"
    )
  }

  if (length(unlisted) > 0) {
    cli::cli_alert_info(c(
      "{length(unlisted)} data file{?s} stay{?s/} on disk, and the new {.file tables.csv} does not list {?it/them}: {.file {unlisted}}. ",
      "{.fn read_salmon_datapackage} does not give the rows of {?this file/these files}, so this call did not have them. ",
      "To read {?it/such a file}, add a row with a {.field table_id} of its own and this {.field file_name} to {.file tables.csv}, then read the package again."
    ))
  }

  if (length(not_text) > 0) {
    cli::cli_alert_info(c(
      "{length(not_text)} data file{?s} stay{?s/} on disk, and the new {.file tables.csv} does not list {?it/them}: {.file {not_text}}. ",
      "{?It has/They have} text that is not UTF-8, so {.fn read_salmon_datapackage} stops for {?it/them}, and this call did not have {?its/their} rows. ",
      "To read {?it/such a file}, save it as UTF-8 and add a row with a {.field table_id} of its own and this {.field file_name} to {.file tables.csv}, then read the package again."
    ))
  }

  for (given in unique(names(spelled)[names(spelled) != spelled])) {
    cli::cli_alert_info(c(
      "This file system takes {.file {given}} and {.file {spelled[[given]]}} for one file, so {.file tables.csv} has {.file {spelled[[given]]}}, as the folder is spelled on disk. ",
      "To use another name, give it in the {.field file_name} of every table in the folder, and rename the folder if it is there already."
    ))
  }

  for (row in kept_rows) {
    cli::cli_alert_info(
      "This call has no data for table {.val {table_ids[row]}}, so {.file {table_meta$file_name[row]}} stays as before."
    )
  }

  .ms_warn_cut_seconds(cut_seconds)

  cli::cli_alert_success("Created Salmon Data Package at {.path {path}}")
  invisible(path)
}

# Why the values of a column cannot go to a CSV file, or NA where they can
# (B-545). Measured with readr 2.2.0, which wrote these and reported nothing: a
# list, a complex number and a raw byte as an empty cell, a `vctrs::list_of` as
# the name of the type of its values, and a list with a class and no text form
# of its own as R code, such as `c(1, 2)`. On a column that is a table or a
# matrix, and on a record that has no text form, readr stops by itself, with
# no name of the table or the column. It stops the same way on every column
# that has a `dim` when it comes to readr: a matrix with one column, and an
# array with one dimension, such as a result of `table()` or `tapply()`.
#
# A Date does not come to readr: `.ms_iso_date_columns()` makes it text first,
# and that text has no `dim`. So a Date with a `dim` and one value for each row
# is written as its ISO dates, as it was before this test was here. Such a
# column is what `as.Date(tapply(dates, group, max))` gives.
#
# The repair for the others is `dim(x) <- NULL`, and not `as.vector()`, which
# makes a number of a time and of a Date. Measured for a result of `table()`
# and of `tapply()`, and for a POSIXct and a factor with a `dim`: each keeps
# its class and its values, and is then written.
#
# A vector that R keeps in a list and that has a text form is written as before:
# POSIXlt and `numeric_version` are such vectors.
#
# A column of a table with no rows has no cell that can be written wrong: the
# file gets its header, and nothing is lost. So there only the columns that stop
# readr are refused.
.ms_unwritable_column <- function(x) {
  dims <- if (is.data.frame(x)) NULL else dim(x)
  one_column <- length(dims) == 2L && dims[[2L]] == 1L
  # One value for each row, whatever the number of dimensions: `c(n, 1, 1)`
  # too, and a matrix with no rows, which has no value to write.
  if (inherits(x, "Date") && !is.null(dims) && length(x) == NROW(x)) {
    return(NA_character_)
  }
  if (is.data.frame(x) || (length(dims) > 1L && !one_column)) {
    return("each row of it is a table, or a row of a matrix")
  }
  if (one_column) {
    return("it is a matrix with one column. Take its dimensions away with dim(x) <- NULL, which keeps the class of the values")
  }
  if (!is.null(dims)) {
    return("it is an array with one dimension, such as a result of table() or tapply(). Take the dimension away with dim(x) <- NULL, which keeps the class of the values")
  }
  no_cells <- length(x) == 0L
  if (is.complex(x) || is.raw(x)) {
    return(if (no_cells) NA_character_ else "complex numbers and raw bytes are written as empty cells")
  }
  if (!is.list(x)) {
    return(NA_character_)
  }
  if (!is.object(x) || inherits(x, "vctrs_list_of")) {
    return(if (no_cells) {
      NA_character_
    } else {
      "a list is written as empty cells, or as the name of the type of its values"
    })
  }
  # readr writes what `as.character()` gives for a vector with a class.
  classes <- setdiff(class(x), c("AsIs", "list"))
  own_text <- vapply(classes, function(class) {
    !is.null(utils::getS3method("as.character", class, optional = TRUE))
  }, logical(1))
  if (any(own_text)) {
    has_text <- tryCatch(is.character(as.character(x)), error = function(error) FALSE)
    return(if (has_text) NA_character_ else "its values have no text form")
  }
  # With no text form of its own, each row is written as the R code of its
  # value. That is the value itself only where the row holds one value.
  one_value <- vapply(unclass(x), function(value) {
    is.atomic(value) && length(value) == 1L
  }, logical(1))
  if (all(one_value)) {
    return(NA_character_)
  }
  "a row of it holds more than one value, which is written as R code"
}

# Stop for the first table with such a column, before a file is written.
.ms_assert_writable_columns <- function(resources) {
  if (!is.list(resources) || inherits(resources, "data.frame")) {
    return(invisible(resources))
  }
  for (at in seq_along(resources)) {
    table <- resources[[at]]
    if (!inherits(table, "data.frame") || ncol(table) == 0L) {
      next
    }
    reasons <- vapply(
      seq_along(table), function(column) .ms_unwritable_column(table[[column]]), character(1)
    )
    refused <- !is.na(reasons)
    if (!any(refused)) {
      next
    }
    # A name can have a byte that is not UTF-8, and cli stops on one.
    columns <- .ms_shown_text(names(table)[refused])
    table_id <- .ms_shown_text(names(resources)[[at]] %||% as.character(at))
    cli::cli_abort(c(
      "Table {.val {table_id}} has {sum(refused)} column{?s} that cannot be written to a CSV file: {.field {columns}}.",
      .ms_cli_bullets(paste0(columns, ": ", reasons[refused], "."), "x"),
      "i" = "Give each row of such a column one value, such as text that you make with {.fn paste} or {.fn format}. Or put the values in a table of their own, with one row for each value.",
      "i" = "No file was changed."
    ))
  }
  invisible(resources)
}

# The codes as `metadata/codes.csv` has them: a `code_value` column of numbers
# has the plain text of each number. readr writes 1e15 as `1e15`, 0.0001 as
# `1e-4` and 1.4748 as `1.4748000000000001`, and a reader of the file gets
# that text back. So the column was no text of its codes in the data, and
# `write_sdp_observation_structures()` refused the package (hub B-575).
#
# Only for the bytes of the file, and only that column. The frame in memory
# keeps the column that the caller gave, so `infer_salmon_datapackage_artifacts()`
# returns a `code_value` of numbers as numbers. A whole number (`integer`) and
# `integer64` stay with readr, which writes each of their digits. A column
# with a dimension (a matrix) stays with readr too, which refuses it, as it
# always did: it has no one text for each row.
.ms_codes_number_text <- function(codes) {
  code_value <- codes[["code_value"]]
  if (is.double(code_value) && .ms_is_plain_number(code_value) && is.null(dim(code_value))) {
    codes[["code_value"]] <- .ms_number_tokens(as.numeric(code_value))
  }
  codes
}

# The table with a text in place of each number that readr writes in a way
# that this package does not take back. Each other column goes to readr as it
# is, so a table with no such number keeps its bytes.
#
# - A column of numbers that the dictionary declares as text (`text_columns`:
#   `string`, or no type of the vocabulary). The reader gives the text of the
#   file back, and readr writes 0.0001 as `1e-4` and 1.4748 as
#   `1.4748000000000001`. The column gets the text of `.ms_number_tokens()`,
#   which is the text of a numeric `code_value` in `metadata/codes.csv`
#   (hub B-575).
# - A whole number from 2^53. readr 2.2.0 writes 268991614435799424 as
#   `268991614435799420`, which is not each digit of that number, although it
#   reads back as it, so the check refused the package that the writer wrote
#   (hub B-594). Such a number gets the text of `.ms_shortest_round_trip()`:
#   each of its digits, or an exponent. The other cells of the column keep the
#   text that readr gives them, so readr is asked for it. *Retires when:* readr
#   writes each whole number from 2^53 as each of its digits or with an
#   exponent, the two texts that `.ms_numeric_tokens_lossy()` accepts, or that
#   check accepts the shortest digits with zeros after them.
.ms_resource_number_text <- function(table, text_columns = character()) {
  for (at in seq_along(table)) {
    col <- table[[at]]
    # A column with a dimension does not come here: the writer refuses it
    # before it renders a file (`.ms_assert_writable_columns()`).
    if (!is.double(col) || !.ms_is_plain_number(col)) {
      next
    }
    if (names(table)[[at]] %in% text_columns) {
      table[[at]] <- .ms_number_tokens(as.numeric(col))
      next
    }
    large <- which(is.finite(col) & abs(col) >= 2^53)
    if (length(large) == 0L) {
      next
    }
    # "NA" is no text of a number, so it marks the missing cells.
    text <- strsplit(
      rawToChar(.ms_sdp_extension_csv_bytes(tibble::tibble(x = col), na = "NA")),
      "\n",
      fixed = TRUE
    )[[1L]][-1L]
    text[text == "NA"] <- NA_character_
    text[large] <- .ms_shortest_round_trip(as.numeric(col[large]))
    table[[at]] <- text
  }
  table
}

# The time columns of a table whose values are not whole seconds, and are
# written as if they were (B-546).
#
# readr writes a time with `%OS`, so with the R option `digits.secs` unset it
# cuts the fraction: 10:00:10.75 is written as `10:00:10`. It does not round,
# also before 1970. The bytes stay as they are, because `.ms_iso_date_columns()`
# leaves a time to readr by a recorded decision, so the writer warns. Measured
# with readr 2.2.0.
#
# A double near the year 2024 holds a time to about 2.4e-7 of a second, so a
# time up to a millionth above a whole second counts as that second. One that
# is just below a whole second does not: it is written as the second before.
#
# The file is asked what it holds only where a value has a fraction, because
# `digits.secs` changes what readr writes, and a fraction that is written in
# full is not lost.
.ms_cut_seconds_columns <- function(df) {
  tolerance <- 1e-6
  is_time <- vapply(df, function(col) inherits(col, "POSIXt"), logical(1))
  cut <- vapply(df[is_time], function(col) {
    col <- as.POSIXct(col)
    seconds <- as.numeric(col)
    has_fraction <- is.finite(seconds) & seconds - floor(seconds) > tolerance
    if (!any(has_fraction)) {
      return(FALSE)
    }
    # The fraction that the file gets is taken from the text, with no parse of
    # the time. The digits of a year before 1000 depend on the system: readr
    # writes the year 999 as `999` on Linux and as `0999` on macOS, and a text
    # with three digits does not parse back. On each system the text has a
    # point only before a fraction. The pattern takes every text, so `digits`
    # is a point with digits after it or nothing, and a text with no such part
    # counts as a time with no fraction.
    text <- .ms_readr_instant_character(col[has_fraction])
    digits <- sub("^[^.]*(\\.[0-9]+)?.*$", "\\1", text)
    written <- as.numeric(paste0("0", digits))
    fraction <- seconds[has_fraction] - floor(seconds[has_fraction])
    any(abs(fraction - written) > tolerance)
  }, logical(1))
  names(df)[is_time][cut]
}

# One warning for a call, with each table and its columns.
.ms_warn_cut_seconds <- function(cut_seconds) {
  cut_seconds <- cut_seconds[lengths(cut_seconds) > 0L]
  if (length(cut_seconds) == 0L) {
    return(invisible(NULL))
  }
  # The write is done here, so a name that cli cannot show must not stop the
  # call: a byte that is not UTF-8 is shown as its code.
  columns <- vapply(cut_seconds, function(columns) {
    paste(.ms_shown_text(columns), collapse = ", ")
  }, character(1))
  tables <- .ms_shown_text(names(cut_seconds))
  digits <- getOption("digits.secs")
  whole <- is.null(digits) || isTRUE(digits <= 0)
  cli::cli_warn(c(
    if (whole) {
      "Some times have a fraction of a second, and their seconds are written without the fraction."
    } else {
      "Some times have a longer fraction of a second than is written: the R option {.code digits.secs} is {digits}, and the digits after that are cut."
    },
    .ms_cli_bullets(paste0("Table ", tables, ": ", columns, "."), "x"),
    "i" = if (whole) {
      "A time of 10:00:10.75 is written as 10:00:10. The fraction is cut, and the seconds are not rounded."
    },
    "i" = "To keep the fraction, give it in a column of its own, as text or as a number."
  ))
}

# Presence test for a single descriptor metadata field that must tolerate
# typed columns. `x != ""` looks safe and is not: comparing a Date with ""
# coerces "" to `NA_Date_` (so the test is NA and `if` aborts), and comparing a
# POSIXct with "" throws outright. Backlog #96 -- the abort landed after
# `write_salmon_datapackage()` had unlinked the managed paths and before it
# wrote any replacement, so it destroyed the package on disk, triggered by
# nothing more exotic than `readr::read_csv()` type-guessing the ISO date this
# package itself wrote into `metadata/dataset.csv`. Render to character first
# so every column type answers the same question.
.ms_meta_scalar_present <- function(x) {
  value <- x[1]
  if (length(value) == 0 || is.na(value)) {
    return(FALSE)
  }
  nzchar(trimws(as.character(value)))
}

# The package-ownership sentinel: one file name and one content line, shared by
# metasalmon and metasalmonpy (hub item B-113; Brett's Q14 ruling, 2026-08-24).
# Neither names an implementation, because what owns the directory is the SDP
# tooling rather than one language's copy of it. Both values are recorded in
# `knowledge/parity-deviations.md` row 51, and metasalmonpy's half (hub item
# B-127) takes them from there, so they are a cross-repository contract that
# `test-package-ownership-sentinel.R` pins.
#
# The per-language `.metasalmon-package` this replaced is no longer written,
# managed or recognised. Q14 accepted that break, and a package that still has
# its SDP metadata is recognised by that. Nothing removes or renames an old
# sentinel: Q14 rules out either writer removing the other's file, and no
# migration is owed.
.ms_package_sentinel_file <- function(path) {
  file.path(path, ".sdp-package")
}

# A fixed ASCII line ending in LF, so it has one byte encoding on every platform
# and in either language.
.ms_package_ownership_bytes <- function() {
  charToRaw("sdp-owned\n")
}

# Render the descriptor with the exact writer -- and therefore the exact bytes
# -- `write_salmon_datapackage()` has always used; the file itself is
# installed later by `.ms_commit_package_write()`. Deliberately NOT
# `.ms_sdp_extension_json_bytes()`: that helper goes through `toJSON()` with
# `na = "null"` and a trailing newline, neither of which `write_json()` emits,
# and changing the descriptor's bytes is an observable behaviour change this fix
# must not smuggle in.
#
# `digits = NA` moves none of the bytes this package writes, which hold no
# number. It is for the numbers a person added, such as a bounding box: the
# default rounds them to four decimal places.
.ms_datapackage_json_bytes <- function(datapackage) {
  bytes <- .ms_rendered_bytes(function(con) {
    jsonlite::write_json(
      datapackage,
      con,
      pretty = TRUE,
      auto_unbox = TRUE,
      null = "null",
      digits = NA
    )
  })
  # The last check, for text that no reader or argument check has seen: JSON is
  # UTF-8, and a file with another byte is one that no JSON reader takes (B-543).
  if (!validUTF8(rawToChar(bytes))) {
    cli::cli_abort(
      c(
        "The text for {.file datapackage.json} is not valid UTF-8, so no JSON reader could take the file.",
        "i" = "Some text of the package metadata is in another encoding, such as Windows-1252. Give it as UTF-8."
      ),
      class = "metasalmon_invalid_utf8"
    )
  }
  bytes
}

.ms_dir_entries <- function(path) {
  list.files(path, all.files = TRUE, no.. = TRUE, full.names = TRUE)
}

# Every path `write_salmon_datapackage()` is authoritative for on this call,
# whether or not this call will actually write it. Anything absent from this
# list survives a rewrite: reviewed SSSOM mappings, ordered measurement
# decompositions, EML/EDH XML, `eml-mapping.yml`, review notes, `publication/`.
#
# Deliberately NOT `.ms_knb_sdp_artifact_paths()`: that helper answers "what
# gets published", aborts when a reviewed sidecar is absent, and is documented
# as the single source of truth for the KNB inventory. This one answers "what
# this call owns", and must degrade rather than abort.
.ms_package_managed_paths <- function(path, data_file_names = character()) {
  metadata_names <- c("dataset.csv", "tables.csv", "column_dictionary.csv", "codes.csv")

  managed <- c(
    file.path(path, "datapackage.json"),
    .ms_metadata_path(path, metadata_names),
    # Legacy root-level shadows, which `.ms_locate_metadata_file()` still accepts.
    file.path(path, metadata_names),
    .ms_package_sentinel_file(path)
  )

  data_file_names <- data_file_names[!is.na(data_file_names) & nzchar(data_file_names)]
  previous <- .ms_previous_declared_data_paths(path)
  # Also the file that the reader opens for each: `data/b.csv` for `b.csv`.
  previous <- c(previous, .ms_read_path(path, previous))
  all_data <- unique(c(data_file_names, previous))
  if (length(all_data) > 0) {
    managed <- c(managed, file.path(path, all_data))
  }

  unique(managed)
}

# Windows accepts `\` as a path separator, so the trailing-`.`, trailing-`..`,
# and containment checks below must see it as one -- otherwise `C:\pkg-link\.`
# is a single opaque component and walks straight past them.
#
# Gated on the platform on purpose: a backslash is a legal character in a POSIX
# filename, and rewriting it there would split one directory name into two
# components.
#
# This does not make the symbolic-link check itself work on Windows.
# `Sys.readlink()` is documented to return "" for every path on platforms
# without the `readlink` system call, so that check is inert there and Windows
# junctions are invisible to it. The `..` and containment checks are what these
# normalizations restore.
.ms_path_separators_to_slash <- function(x) {
  if (identical(.Platform$OS.type, "windows")) {
    gsub("\\", "/", x, fixed = TRUE)
  } else {
    x
  }
}

# A directory path whose final component is a real name, so `Sys.readlink()`
# inspects the directory itself. Trailing `/` and `/.` spellings are the ones
# that matter: `Sys.readlink("link/.")` reads the `.` entry inside the resolved
# target and returns "", so a symlinked root spelled `pkg-link/.` was accepted.
#
# Deliberately not `normalizePath()`: that resolves the final component too, so
# a symlinked root would come back as its target and pass the check it exists
# to fail.
.ms_lexical_dir <- function(path) {
  root <- .ms_path_separators_to_slash(path)
  repeat {
    # Keep at least one character, so "/" and "." survive as themselves.
    stripped <- sub("(?<=.)/+$", "", root, perl = TRUE)
    stripped <- sub("(?<=.)/+\\.$", "", stripped, perl = TRUE)
    if (identical(stripped, root)) {
      return(root)
    }
    root <- stripped
  }
}

# A trailing `..` is the one spelling no lexical check can make safe. readlink(2)
# resolves every component but the last, so `a/../link` correctly inspects
# `link` -- but `link/..` resolves `link` as an intermediate component and then
# reads `..` inside the target, which is a directory, so the check sees nothing.
# The root then denotes the *target's parent*, which can be an unrelated
# package. Collapsing `..` lexically instead would be wrong precisely when an
# earlier component is a symlink, and resolving it would follow the link this
# check exists to reject. Refusing the spelling is the only sound option, and it
# costs the user nothing: `a/../b` and every other `..` position still works.
.ms_root_ends_in_parent_ref <- function(root) {
  parts <- strsplit(.ms_path_separators_to_slash(root), "/", fixed = TRUE)[[1]]
  parts <- parts[nzchar(parts) & parts != "."]
  length(parts) > 0L && identical(parts[[length(parts)]], "..")
}

# Refuse to delete through a symbolic link. `file.exists()` follows links, so a
# `data/` or `metadata/` replaced by a symlink would make every managed child
# resolve outside the package and `unlink()` delete the target. The KNB archive
# already fails closed on symlinked path components
# (`.ms_knb_sdp_archive_assert_no_symlink()`); the writer must do the same
# before it removes anything.
.ms_assert_managed_path_contained <- function(path, managed_paths) {
  root <- .ms_lexical_dir(path)

  # The root itself, before any child: the per-component walk below starts at
  # `path` and so never inspects it, which let a symlinked package root through
  # with every child appearing contained. `prune = TRUE` would then empty the
  # link's target. Only `path` is checked, never its ancestors -- on macOS
  # `/tmp` is a link to `/private/tmp`, so walking ancestors would reject every
  # ordinary tempdir write.
  if (.ms_root_ends_in_parent_ref(root)) {
    cli::cli_abort(c(
      "Refusing to update {.path {path}}: the package root ends in {.code ..}.",
      "i" = "Which directory that names depends on whether an earlier component is a symbolic link.",
      "i" = "Write to the directory itself instead."
    ))
  }
  root_link <- Sys.readlink(root)
  if (length(root_link) == 1L && !is.na(root_link) && nzchar(root_link)) {
    cli::cli_abort(c(
      "Refusing to update {.path {path}}: the package root is a symbolic link.",
      "i" = "Write to the directory the link points at, or replace the link with a real directory."
    ))
  }

  # Both sides are compared with separators normalised: `path` may be spelled
  # with `\\` while `managed_paths` are built by `file.path()`, which always
  # joins with `/`. Comparing the raw strings made every candidate fail the
  # prefix test and silently skip the check -- failing open, which is the worst
  # outcome for a guard.
  prefix <- paste0(root, "/")

  for (candidate in managed_paths) {
    normalized <- .ms_path_separators_to_slash(candidate)
    relative <- if (startsWith(normalized, prefix)) {
      substring(normalized, nchar(prefix) + 1L)
    } else {
      next
    }
    current <- root
    parts <- strsplit(relative, "/", fixed = TRUE)[[1]]
    # `.` and empty parts come from the caller's spelling, not from a real
    # directory entry; walking them would readlink the resolved target instead
    # of the component.
    for (part in parts[nzchar(parts) & parts != "."]) {
      current <- file.path(current, part)
      link <- Sys.readlink(current)
      if (length(link) == 1L && !is.na(link) && nzchar(link)) {
        cli::cli_abort(c(
          "Refusing to update {.path {path}}: {.file {relative}} contains a symbolic-link path component.",
          "i" = "Replace the link with a real directory or file, or write to a new directory."
        ))
      }
      if (!file.exists(current)) {
        break
      }
    }
  }

  invisible(managed_paths)
}

# Data resources declared by a previous write. Retaining an orphan would leave
# undeclared data in `data/` that validation never looks at but a hand-made ZIP
# would carry. Degrades to nothing if the previous tables.csv is absent or
# unreadable — a corrupt file must never widen the deletion set.
.ms_previous_declared_data_paths <- function(path) {
  unname(.ms_previous_tables(path))
}

# The same paths, each with the id of its table as its name. `as_read` and
# `held` are for `.ms_unread_files()`: with `held`, the answer is that of
# `.ms_held_files()` for the rows of `tables.csv`.
.ms_previous_tables <- function(path, as_read = FALSE, held = FALSE) {
  tables_path <- tryCatch(.ms_locate_metadata_file(path, "tables.csv"), error = function(e) NA_character_)
  if (length(tables_path) != 1L || is.na(tables_path) || !file.exists(tables_path)) {
    return(character())
  }

  tryCatch(
    {
      # Lenient: the rewrite from good R objects is the repair of this file.
      previous <- .ms_read_metadata_csv(tables_path, valid_utf8 = FALSE)
      if (!"file_name" %in% names(previous)) {
        return(character())
      }
      # Normalize (which rejects `..` and absolute paths) but do NOT force into
      # `data/`: a previous write may legitimately have declared `exports/x.csv`.
      # Relocating it would leave the real orphan behind and delete an unrelated
      # `data/x.csv` that this write does not own.
      ids <- previous[["table_id"]] %||% rep("", nrow(previous))
      # The reader stops for a `tables.csv` with text that is not UTF-8, in
      # any column. So it read the file of no row, and no row has an id
      # here (B-588).
      if (!is.null(.ms_first_invalid_utf8(previous))) {
        ids[] <- NA
      }
      if (isTRUE(held)) {
        return(.ms_held_files(path, ids, previous$file_name))
      }
      .ms_named_paths(previous$file_name, .ms_ids_as_written(ids), read_at = if (as_read) path)
    },
    error = function(e) character()
  )
}

# Whether `tables.csv` on disk has text that is not UTF-8, so that the reader
# stops for it.
.ms_previous_not_utf8 <- function(path) {
  tryCatch(
    {
      tables_path <- .ms_locate_metadata_file(path, "tables.csv")
      previous <- .ms_read_metadata_csv(tables_path, valid_utf8 = FALSE)
      !is.null(.ms_first_invalid_utf8(previous))
    },
    error = function(error) FALSE
  )
}

# Each `file_name` of `tables.csv` on disk that is not UTF-8 and names a file
# that is there, as the reader finds it. The text is as a message shows it.
.ms_previous_files_not_utf8 <- function(path) {
  tryCatch(
    {
      tables_path <- .ms_locate_metadata_file(path, "tables.csv")
      previous <- .ms_read_metadata_csv(tables_path, valid_utf8 = FALSE)
      files <- as.character(previous[["file_name"]])
      files <- files[.ms_not_utf8(files)]
      there <- .ms_is_file(file.path(path, .ms_read_path(path, files)))
      .ms_shown_text(files[there])
    },
    error = function(error) character()
  )
}

# The ids as a reader of their CSV gives them. R spells the number 100000 as
# `1e+05`, and the file has `100000`. A missing id is an empty cell.
.ms_ids_as_written <- function(ids) {
  written <- trimws(as.character(ids))
  if (is.numeric(ids) && !all(is.na(ids))) {
    bytes <- .ms_sdp_extension_csv_bytes(tibble::tibble(id = ids[!is.na(ids)]))
    written[!is.na(ids)] <- strsplit(rawToChar(bytes), "\n", fixed = TRUE)[[1]][-1]
  }
  written[is.na(written)] <- ""
  written
}

.ms_is_file <- function(files) {
  file.exists(files) & !dir.exists(files)
}

# Where the files of listed paths are, with `on_disk` as the paths in `tables.csv`
# on disk. Both packages read `sites.csv` from `data/sites.csv` where the package
# has no `sites.csv` beside `metadata/` (`.ms_read_path()`), so a path with no
# file stands for the one there, unless `tables.csv` lists that one itself.
.ms_listed_file <- function(path, file_names, on_disk) {
  in_data <- file_names
  in_data[] <- file.path("data", file_names)
  moved <- !.ms_is_file(file.path(path, file_names)) &
    is.na(.ms_match_file(path, in_data, on_disk))
  file_names[moved] <- in_data[moved]
  file_names
}

# The ids of the other tables of `table_meta` that have `file` in `tables.csv` on
# disk: those that `stay` there in this call, and those that `left` it.
.ms_other_owners <- function(path, table_meta, row, on_disk, file) {
  table_ids <- .ms_ids_as_written(table_meta$table_id)
  listed <- .ms_listed_file(path, on_disk, on_disk)
  owners <- names(listed)[!is.na(.ms_match_file(path, listed, file))]
  others <- which(table_ids %in% setdiff(owners, table_ids[row]))
  stays <- vapply(others, function(other) {
    now <- .ms_listed_file(path, .ms_named_paths(table_meta$file_name[other]), on_disk)
    length(now) == 0 || !is.na(.ms_match_file(path, now, file))
  }, logical(1))
  list(stay = table_ids[others[stays]], left = table_ids[others[!stays]])
}

# The `file_name` of a table that `table_meta` lists and the call has no data for.
# The writer has nothing to put at another path, and the file there can hold the
# rows of another table. So it stops where the path is not that of the table's own
# file, which is one that no other table has too.
.ms_kept_file <- function(path, table_meta, row, on_disk) {
  given <- table_meta$file_name[row]
  table_id <- .ms_ids_as_written(table_meta$table_id)[row]
  others <- function(file) .ms_other_owners(path, table_meta, row, on_disk, file)
  listed <- .ms_listed_file(path, on_disk, on_disk)
  here <- unname(listed[names(listed) == table_id & .ms_is_file(file.path(path, listed))])
  own <- here[vapply(here, function(file) length(others(file)$stay) == 0, logical(1))]
  if (is.na(given) || !nzchar(trimws(given))) {
    return(if (length(here) > 0) .ms_one_spelling(c(own, here)[[1]]) else given)
  }
  file <- .ms_listed_file(path, .ms_named_paths(given), on_disk)
  if (length(own) > 0 && (length(file) == 0 || all(is.na(.ms_match_file(path, own, file))))) {
    cli::cli_abort(c(
      "This call has no data for table {.val {table_id}}, so its {.field file_name} cannot change from {.file {own[[1]]}} to {.file {given}}.",
      "i" = "Give the data of the table too, or leave its {.field file_name} as it is.",
      "i" = "No file was changed."
    ))
  }
  if (length(file) == 0 || !.ms_is_file(file.path(path, file))) {
    return(given)
  }
  if (length(own) == 0 && length(others(file)$stay) == 0 && length(others(file)$left) > 0) {
    cli::cli_abort(c(
      "This call has no data for table {.val {table_id}}, and its {.field file_name}, {.file {file}}, has the data of table {.val {others(file)$left[[1]]}}.",
      "i" = "Give the data of table {.val {table_id}} too, or another {.field file_name}, or take it out of {.arg table_meta}.",
      "i" = "No file was changed."
    ))
  }
  # As `tables.csv` on disk spells it: no file gets another name here.
  .ms_one_spelling(c(here[!is.na(.ms_match_file(path, here, file))], unname(file))[[1]])
}

# `file_names` in one form, named by `table_ids`, without those that are blank or
# refused. One that is refused says nothing about the others.
#
# A reader opens the text of `file_name` as `.ms_read_path()` says, so it also
# takes a path that the rule of the writer refuses, such as `/data/b.csv`,
# `.//data/b.csv` or `data/sub/../b.csv`. With `read_at`, the folder of the package, such a
# path is the file that it leads to, where that is a file inside the package.
.ms_named_paths <- function(file_names, table_ids = NULL, read_at = NULL) {
  paths <- vapply(
    as.character(file_names),
    function(n) {
      tryCatch(
        .ms_normalize_resource_file_name(n),
        error = function(e) if (is.null(read_at)) NA_character_ else .ms_file_inside(read_at, n)
      )
    },
    character(1),
    USE.NAMES = FALSE
  )
  names(paths) <- table_ids
  paths[!is.na(paths)]
}

# The file that `file.path(path, file_name)` leads to, as a path inside the
# package at `path`. NA where that is no file, or a file outside the package.
.ms_file_inside <- function(path, file_name) {
  tryCatch(
    {
      full <- file.path(path, file_name)
      if (is.na(file_name) || !.ms_is_file(full)) {
        return(NA_character_)
      }
      root <- paste0(normalizePath(path, winslash = "/"), "/")
      real <- normalizePath(full, winslash = "/")
      if (startsWith(real, root)) substring(real, nchar(root) + 1L) else NA_character_
    },
    error = function(error) NA_character_
  )
}

.ms_is_metasalmon_package_dir <- function(path) {
  if (!dir.exists(path)) {
    return(FALSE)
  }

  if (file.exists(.ms_package_sentinel_file(path))) {
    return(TRUE)
  }

  has_sdp_csvs <- all(file.exists(c(
    .ms_metadata_path(path, "dataset.csv"),
    .ms_metadata_path(path, "tables.csv"),
    .ms_metadata_path(path, "column_dictionary.csv")
  )))
  if (has_sdp_csvs) {
    return(TRUE)
  }

  file.exists(file.path(path, "datapackage.json")) &&
    dir.exists(file.path(path, "data")) &&
    dir.exists(.ms_metadata_dir(path))
}

# Non-destructive preflight for a package write: create a missing directory,
# and refuse the calls that must not proceed (missing `overwrite`, `prune`
# without `overwrite`, a non-metasalmon target). Deliberately performs NO
# deletion -- that is `.ms_commit_package_write()`'s job, and only after the
# entire write set has been rendered. Keeping deletion out of this function is
# the fix for backlog #96's second half: its predecessor
# (`.ms_prepare_package_write_dir()`) unlinked the managed paths here, before
# the descriptor build and metadata rendering, so every abort in between
# destroyed the caller's package.
#
# GUARD ORDER IS THE BEHAVIOUR. An existing directory with nothing in it is
# not a reason to abort: `overwrite` exists to authorize destroying something,
# and an empty directory has nothing to destroy. Demanding it there trains
# callers to pass `overwrite = TRUE` habitually for the ordinary
# `dir.create()`-then-write shape, which is the flag's whole value gone.
# So the emptiness test runs BEFORE the `overwrite` gate, not after it.
#
# "Empty" means `.ms_dir_entries()` returns nothing -- `list.files(all.files =
# TRUE, no.. = TRUE)`, so a dot-file, a stale `.sdp-package` sentinel,
# or an empty `data/` subdirectory each make the directory NON-empty and the
# `overwrite` gate applies as before. Only a directory with literally zero
# entries is written into. That is deliberately the strictest reading: every
# one of those three is evidence that something already used this path, and
# the guard should not have to judge which of them is safe to walk over.
#
# This is the metasalmonpy order, adopted here on Brett's Q15 ruling
# (2026-08-24, "Go with the python implementation") -- `parity-deviations.md`
# row 54, which the ruling retires. The two implementations already computed
# the identical notion of "empty" (`list(target.iterdir())` is the same
# predicate); only its POSITION relative to the `overwrite` gate differed,
# silently, since before the 0.1.6 parity claim. Pinned on both sides now:
# `test-package-helpers.R` "an existing EMPTY directory is written into
# without overwrite" and metasalmonpy's
# `test_writer_writes_into_an_existing_empty_directory_without_overwrite`.
.ms_check_package_write_dir <- function(path,
                                        overwrite = FALSE,
                                        prune = FALSE) {
  if (isTRUE(prune) && !isTRUE(overwrite)) {
    cli::cli_abort("{.arg prune} requires {.arg overwrite = TRUE}.")
  }

  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
    return(invisible(path))
  }

  existing_files <- .ms_dir_entries(path)
  if (length(existing_files) == 0) {
    return(invisible(path))
  }

  if (!isTRUE(overwrite)) {
    cli::cli_abort(
      "Directory {.path {path}} already exists. Set {.code overwrite = TRUE} to replace."
    )
  }

  if (!.ms_is_metasalmon_package_dir(path)) {
    cli::cli_abort(c(
      "Refusing to overwrite non-metasalmon directory {.path {path}}.",
      "i" = "Use a new/empty directory, or manually clean this directory first."
    ))
  }

  invisible(path)
}

# The single destructive step of a package write. `writes` is the complete,
# already-rendered write set (raw vectors keyed by absolute target path), so
# nothing user-input-dependent can abort past this point.
#
# Non-prune: install through `.ms_sdp_extension_atomic_write_set()` -- each
# replacement is fully staged as a same-directory sibling before any current
# file moves, every replaced file is renamed aside first, and a failure
# mid-install restores the originals -- then unlink the managed paths this
# call did not rewrite (orphaned data resources, legacy root-level metadata
# shadows, a stale codes.csv). An abort anywhere leaves the previous package
# intact.
#
# Prune: `.ms_replace_dir_entries()`, which has the same guarantee.

# The data files of the package at `path` that `read_salmon_datapackage()` does
# not read, for each file that lists them: `datapackage.json` first, where the
# reader takes it, then `tables.csv`. A caller cannot know of such a file, so
# a rewrite does not delete it (B-542): `prune = TRUE` stops for one that has
# no id. `prune = FALSE` leaves each of them on disk and says so, and also
# each other file that is listed and not held: the writer asks
# `.ms_reader_files()` for those.
#
# Where the package is read from its metadata CSVs, a row of `tables.csv` with
# no `table_id` lists such a file. Where it is read from `datapackage.json`, a
# resource with a `path` and no `name` lists one, and so does each row of a
# `tables.csv` that is still there, because that file is not read at all. With
# neither source the reader stops, and `tables.csv` is asked as if it was read.
#
# A file is read only where the reader holds its rows: it is a file of
# `.ms_held_files()`. Another row or resource that has an id and names the
# file does not make it read. The reader opens the text of a path as its file
# has it, and holds one file for each id.
#
# Each file is a path inside the package, and is on disk. Its name is the id of
# its row, which is empty where the row or the resource has none.
.ms_unread_files <- function(path) {
  files <- .ms_reader_files(path)
  no_id <- files$listed[names(files$listed) == ""]
  unread <- if (files$source == "datapackage.json") {
    list("datapackage.json" = no_id, "tables.csv" = files$not_asked)
  } else {
    list("tables.csv" = no_id)
  }
  lapply(unread, function(listed) listed[!.ms_is_held_file(path, listed, files$held)])
}

# What the reader does with the data files of the package at `path`.
#
#   source:    the file that it takes the tables from, `tables.csv` or
#              `datapackage.json`.
#   listed:    the files on disk that the source lists, each with the id of
#              its row or resource as its name.
#   held:      the files whose rows the reader holds (`.ms_held_files()`).
#   not_asked: the files on disk that a `tables.csv` lists that the reader
#              does not ask, because it takes `datapackage.json`.
.ms_reader_files <- function(path) {
  on_disk <- function(files) files[.ms_is_file(file.path(path, files))]
  listed <- function(tables) on_disk(.ms_listed_file(path, tables, tables))
  tables <- .ms_previous_tables(path, as_read = TRUE)
  from_descriptor <- !.ms_has_metadata_csvs(path) &&
    .ms_is_file(file.path(path, "datapackage.json"))
  if (from_descriptor) {
    return(list(
      source = "datapackage.json",
      listed = listed(.ms_descriptor_tables(path, as_read = TRUE)),
      held = .ms_descriptor_tables(path, held = TRUE),
      not_asked = listed(tables)
    ))
  }
  list(
    source = "tables.csv", listed = listed(tables),
    held = .ms_previous_tables(path, held = TRUE), not_asked = character()
  )
}

# Whether each of `files` is one of `held`, the files that the reader holds.
# One file by its path, or by where the path leads: `data/sub/../b.csv`, and
# a link inside the package, lead to a file with another path.
.ms_is_held_file <- function(path, files, held) {
  leads_to <- function(files) {
    vapply(files, function(file) .ms_file_inside(path, file), character(1), USE.NAMES = FALSE)
  }
  !is.na(.ms_match_file(path, files, held)) |
    !is.na(.ms_match_file(path, leads_to(files), leads_to(held)))
}

# The path that the reader opens for each of `file_names`, inside the package
# at `path` (B-580). It is the text as it is where a file is there, or where
# the text starts with `data/`. Else it is the file of that name in `data/`,
# where the writer puts it, if one is there. This is the rule of metasalmonpy,
# but for the texts of the next paragraph, which metasalmonpy also reads from
# `data/`.
#
# A folder is no file here. A text with a `..` part, or one that starts at the
# root of the file system, stays as it is: `data/../../x.csv` is not the file
# that `../../x.csv` names.
.ms_read_path <- function(path, file_names) {
  file_names <- as.character(file_names)
  in_data <- file.path("data", file_names)
  slashes <- gsub("\\", "/", file_names, fixed = TRUE, useBytes = TRUE)
  as_it_is <- startsWith(file_names, "data/") |
    grepl("^([A-Za-z]:|/)|(^|/)\\.\\.(/|$)", slashes, useBytes = TRUE)
  moved <- !is.na(file_names) & nzchar(file_names) &
    !file.exists(file.path(path, file_names)) &
    !as_it_is &
    .ms_is_file(file.path(path, in_data))
  file_names[moved] <- in_data[moved]
  file_names
}

# What `read_salmon_datapackage()` does with each row of the table metadata.
# `table_ids` and `file_names` are those of the rows, as the file that lists
# them has them. The reader and `.ms_unread_files()` ask this one rule.
#
#   "no file":  the row names no file.
#   "no id":    the row has no id, so its file is not read.
#   "missing":  the path that the reader opens, `.ms_read_path()`, is no
#               file: nothing is there, or a folder. The reader opens the
#               text as it is, or the file of that name in `data/`, and the
#               system says where that leads.
#               On Linux and macOS, `data\b.csv` is no file in `data/`, and
#               `data/b.csv ` with a space at its end is not `data/b.csv`.
#   "replaced": the file is read, and a later row with the same id replaces
#               its rows, because `resources` has one table for each id.
#   "held":     the file is read, and the reader holds its rows.
.ms_rows_as_read <- function(path, table_ids, file_names) {
  reading <- rep("held", length(file_names))
  reading[!.ms_is_file(file.path(path, .ms_read_path(path, file_names)))] <- "missing"
  reading[.ms_blank_text(table_ids)] <- "no id"
  reading[is.na(file_names) | file_names == ""] <- "no file"
  read <- which(reading == "held")
  reading[read[duplicated(as.character(table_ids[read]), fromLast = TRUE)]] <- "replaced"
  reading
}

# The files whose rows the reader holds, each as the path that it opened:
# the callers compare them with the paths of files on disk.
.ms_held_files <- function(path, table_ids, file_names) {
  held <- .ms_rows_as_read(path, table_ids, file_names) == "held"
  .ms_read_path(path, file_names[held])
}

# `files` without those that name a file that an earlier one names.
.ms_each_file_once <- function(path, files) {
  files[.ms_match_file(path, files, files) == seq_along(files)]
}

# `prune = TRUE` deletes each file that the call does not write, so it stops
# for a file of `.ms_unread_files()` that has no id. One with an id, in a
# `tables.csv` that was not read, does not stop it: that option deletes what
# the call does not write.
#
# A file that the call writes itself, at a path that the caller gave, is not
# lost: `written` is those data files of this call. `chosen` is its other data
# files, at the paths that the writer chose. The caller did not name them, so
# such a file is replaced with rows that nobody put there on purpose.
#
# The message names one source and its files: the one that the reader takes,
# then the other. The repair is in that source, and a second stop names what
# is left in the other one.
.ms_abort_pruning_unread_files <- function(path, written, chosen = character()) {
  # A `file_name` that is not UTF-8 cannot be compared with the paths of this
  # call, so its file is not among those of `.ms_unread_files()`. The reader
  # stops for that `tables.csv`, so the file was not read.
  not_text <- .ms_previous_files_not_utf8(path)
  if (length(not_text) > 0L) {
    cli::cli_abort(c(
      "{.code prune = TRUE} would delete {length(not_text)} data file{?s} that {.file tables.csv} on disk lists with a {.field file_name} that is not UTF-8: {.val {not_text}}.",
      "i" = "{.fn read_salmon_datapackage} stops for a {.file tables.csv} that is not UTF-8, so this call does not have the rows of such a file.",
      "i" = "To keep the rows, save {.file tables.csv} as UTF-8, then read the package again.",
      "i" = "If you do not want the rows, delete the file.",
      "i" = "No file was changed."
    ))
  }
  unread <- .ms_unread_files(path)
  from_descriptor <- "datapackage.json" %in% names(unread)
  unread <- lapply(unread, function(files) {
    files <- unique(unname(files[names(files) == ""]))
    files[is.na(.ms_match_file(path, files, written))]
  })
  unread <- unread[lengths(unread) > 0L]
  if (length(unread) == 0L) {
    return(invisible(NULL))
  }
  source <- names(unread)[[1L]]
  unread <- unread[[1L]]
  # No row of a `tables.csv` that is not UTF-8 counts as one with an id: the
  # reader stops for that file.
  tables_not_utf8 <- source == "tables.csv" && .ms_previous_not_utf8(path)
  # What the reader does: it stops for that file only where it reads it.
  not_utf8 <- tables_not_utf8 && !from_descriptor
  # The call deletes such a file, or writes another table to it.
  loss <- if (all(is.na(.ms_match_file(path, unread, chosen)))) "delete" else "delete or replace"
  # A reader stops on a `datapackage.json` that is no JSON, so a name there
  # helps only after its repair.
  no_json <- from_descriptor && source == "tables.csv" && tryCatch(
    {
      jsonlite::read_json(file.path(path, "datapackage.json"))
      FALSE
    },
    error = function(error) TRUE
  )
  cli::cli_abort(c(
    if (source == "datapackage.json") {
      "{.code prune = TRUE} would {loss} {length(unread)} data file{?s} that {.file datapackage.json} lists in a resource with no {.field name}: {.file {unread}}."
    } else if (tables_not_utf8) {
      "{.code prune = TRUE} would {loss} {length(unread)} data file{?s} that {.file tables.csv} on disk lists, and that file has text that is not UTF-8: {.file {unread}}."
    } else {
      "{.code prune = TRUE} would {loss} {length(unread)} data file{?s} that {.file tables.csv} on disk lists in a row with no {.field table_id}: {.file {unread}}."
    },
    "i" = if (not_utf8) {
      "{.fn read_salmon_datapackage} stops for a {.file tables.csv} that is not UTF-8, so it reads no file that it lists. So this call does not have the rows of such a file."
    } else if (source == "tables.csv" && from_descriptor) {
      "{.fn read_salmon_datapackage} takes the tables of this package from {.file datapackage.json}, because a metadata CSV is missing. So it does not read {.file tables.csv}, and this call does not have the rows of such a file."
    } else {
      "{.fn read_salmon_datapackage} does not read such a file, so this call does not have its rows."
    },
    "i" = if (source == "datapackage.json") {
      "To keep the rows, give the resource a {.field name} in {.file datapackage.json}, then read the package again."
    } else if (no_json) {
      "To keep the rows, put the missing metadata CSV back, or repair {.file datapackage.json}, which is not valid JSON. Then read the package again."
    } else if (from_descriptor) {
      "To keep the rows, list the file in {.file datapackage.json} as a resource with a {.field name}, then read the package again."
    } else if (not_utf8) {
      "To keep the rows, save {.file tables.csv} as UTF-8 and give each row a {.field table_id}, then read the package again."
    } else {
      "To keep the rows, give the row a {.field table_id} in {.file tables.csv}, then read the package again."
    },
    "i" = if (source == "datapackage.json") {
      "If you do not want the rows, delete the resource from {.file datapackage.json}, or delete the file."
    } else {
      "If you do not want the rows, delete the row from {.file tables.csv}, or delete the file."
    },
    "i" = "No file was changed."
  ))
}

# Whether a reader takes the tables of the package at `path` from its metadata
# CSVs. It does where the three that each package has are there. Where one is
# not, `read_salmon_datapackage()` takes everything from `datapackage.json`.
.ms_has_metadata_csvs <- function(path) {
  files <- c("dataset.csv", "tables.csv", "column_dictionary.csv")
  !anyNA(vapply(files, function(file) .ms_locate_metadata_file(path, file), character(1)))
}

# The data files that `datapackage.json` lists, each with the name of its
# resource as its name, and an empty name for a resource that has none. This
# is what `.ms_previous_tables()` gives for `tables.csv`. Nothing where the
# file is not there or cannot be read: a reader has no table then either, and
# a broken file must not stop the rewrite that repairs it.
#
# The keys are read with `[[`. `$` on a list also takes a key that only starts
# with the name, so a resource with `nameOld` and no `name` would have a name.
#
# With `held`, the answer is that of `.ms_held_files()` for the resources.
.ms_descriptor_tables <- function(path, as_read = FALSE, held = FALSE) {
  json_path <- file.path(path, "datapackage.json")
  if (!.ms_is_file(json_path)) {
    return(character())
  }
  tryCatch(
    {
      descriptor <- jsonlite::read_json(json_path, simplifyVector = FALSE)
      resources <- if (is.list(descriptor)) descriptor[["resources"]] else NULL
      files <- character()
      ids <- character()
      for (resource in resources) {
        file <- if (is.list(resource)) resource[["path"]] else NULL
        # As the reader: a metadata CSV is no table, and nor is a resource with
        # no path.
        if (!is.character(file) || length(file) != 1L || startsWith(file, "metadata/")) {
          next
        }
        name <- resource[["name"]]
        one_value <- is.atomic(name) && length(name) == 1L
        files <- c(files, file)
        ids <- c(ids, if (one_value) as.character(name) else NA_character_)
      }
      if (isTRUE(held)) {
        return(.ms_held_files(path, ids, files))
      }
      .ms_named_paths(files, .ms_ids_as_written(ids), read_at = if (as_read) path)
    },
    error = function(error) character()
  )
}

# `prune = TRUE` deletes everything that this call does not write, and
# `semantic_suggestions.csv` is not among the files a rewrite produces unless
# semantics were seeded again. When it holds recorded review decisions, that
# wipe destroys the audit trail this package exists to keep -- silently, and
# after the point where anything could be recovered. It is not an error (a
# caller may genuinely want a clean rebuild), but it must never be invisible.
#
# The same holds for a file that cannot be read in full, because nobody knows
# that it has no decision, and for each copy that `.ms_install_suggestions()`
# saved of a file with decisions (issue #371). This function serves each
# writer that prunes: `write_salmon_datapackage()`, and `create_sdp()` through
# it.
#
# Retires when the write path preserves `semantic_suggestions.csv`, its saved
# copies and a `review/` record across a prune, at which point there is nothing
# left to warn about.
.ms_warn_pruning_recorded_decisions <- function(path, writes) {
  # A semantic review session under `review/` is a record too (hub item
  # B-326): the packet, the harness's answers and the ingested assessments.
  # `prune = TRUE` would delete it just as silently. It is asked first and on
  # its own, because it does not depend on the shortlist file: a packet that
  # held only blank slots with no candidates leaves a record and no
  # `semantic_suggestions.csv`, and the return for a missing shortlist used to
  # come first, so a prune deleted that record without a word (hub item B-424).
  review_record <- .ms_semantic_review_file(file.path(path, "review"), "record")
  has_review_record <- file.exists(review_record) && !dir.exists(review_record)
  suggestions_path <- file.path(path, "semantic_suggestions.csv")
  decisions <- if (!file.exists(suggestions_path) || dir.exists(suggestions_path) ||
      suggestions_path %in% names(writes)) {
    character()
  } else {
    # `NULL` is a file that cannot be read in full. It gets a line of its own
    # below: before issue #371 it was taken for a file with no decision.
    .ms_recorded_decisions(suggestions_path)
  }
  in_doubt <- is.null(decisions)

  # The copies that an earlier call saved: `semantic_suggestions-reviewed.csv`,
  # then `-reviewed-2.csv` and so on, which are the names that
  # `.ms_install_suggestions()` gives and no others. They do not depend on the
  # shortlist file, so a package with none is asked too. A folder or a link
  # with such a name is no saved copy. A prune keeps only what this call
  # writes, so a name in `writes` is a file of this call and is not named. C
  # order, so that the lines are the same on each machine.
  saved <- sort(
    list.files(path, pattern = "^semantic_suggestions-reviewed(-([2-9]|[1-9][0-9]+))?\\.csv$"),
    method = "radix"
  )
  saved_paths <- file.path(path, saved)
  saved <- saved[
    file.exists(saved_paths) & !dir.exists(saved_paths) &
      !vapply(saved_paths, .ms_sdp_extension_is_symlink, logical(1)) &
      !saved_paths %in% names(writes)
  ]

  if (length(decisions) == 0L && !in_doubt && length(saved) == 0L && !has_review_record) {
    return(invisible(NULL))
  }
  cli::cli_warn(c(
    if (length(decisions) > 0L) {
      "{.code prune = TRUE} is about to delete {.file semantic_suggestions.csv}, which records {length(decisions)} review decision{?s}."
    },
    if (in_doubt) {
      "{.code prune = TRUE} is about to delete {.file semantic_suggestions.csv}, which could not be read in full and can hold review decisions."
    },
    # One line for each copy. The names are those of the expression above, so
    # no text of a person is in the template; the escape is there for the rule
    # that a computed text never goes to cli as it is.
    if (length(saved) > 0L) {
      paste0(
        "{.code prune = TRUE} is about to delete {.file ", .ms_cli_escape(saved),
        "}, saved by an earlier call because of its review decisions."
      )
    },
    if (has_review_record) {
      "{.code prune = TRUE} is about to delete {.file review/}, which holds an ingested semantic review record."
    },
    "i" = "Copy it first if you want to keep the record of what was accepted and why."
  ))
  invisible(NULL)
}

.ms_commit_package_write <- function(path,
                                     writes,
                                     managed_paths = character(),
                                     keep = character(),
                                     prune = FALSE) {
  # Containment before anything destructive: refuse to delete or replace
  # through a symbolic link.
  .ms_assert_managed_path_contained(path, managed_paths)

  if (isTRUE(prune)) {
    .ms_warn_pruning_recorded_decisions(path, writes)
    return(.ms_replace_dir_entries(path, writes))
  }

  for (target_dir in unique(dirname(names(writes)))) {
    dir.create(target_dir, recursive = TRUE, showWarnings = FALSE)
  }

  .ms_sdp_extension_atomic_write_set(writes)

  # By the file a path names, and not by its text: a table that was at
  # `data//a.csv` and is now written to `data/a.csv` is not stale.
  inside <- function(file) substring(file, nchar(path) + 2L)
  stale <- managed_paths[file.exists(managed_paths)]
  stale <- stale[is.na(.ms_match_file(path, inside(stale), c(inside(names(writes)), keep)))]
  # No `recursive =`: if a managed path ever resolves to a directory, unlink()
  # is a no-op rather than a recursive wipe.
  .ms_unlink(stale, force = TRUE)
  left <- stale[file.exists(stale) & !dir.exists(stale)]
  if (length(left) > 0) {
    cli::cli_warn(
      "The package is written, but {cli::qty(left)}{?this old file/these old files} could not be removed: {.file {inside(left)}}."
    )
  }

  invisible(path)
}

# Put `writes` in the place of everything in the folder `path` (hub item B-494).
# The new package is first written to a folder of its own, where a full disk, or a
# path that this disk cannot hold, changes nothing. Then each old entry moves out,
# and each new one moves in. Those are renames, and a failure moves them all back.
# Nothing is deleted before the new package is in place.
.ms_replace_dir_entries <- function(path, writes) {
  entries <- function(folder) list.files(folder, all.files = TRUE, no.. = TRUE)
  move <- function(entry, from, to) {
    problem <- .ms_move_entry(entry, from, to)
    # An old entry that another program has deleted since is no failure.
    if (nzchar(problem) && (from != path || entry %in% entries(from))) {
      # A file name is bytes, and cli stops on text that is not valid in the
      # session's encoding before it shows anything. Such a byte is shown as
      # `<xx>`; the reason R gives names the same file, so it needs the same.
      shown <- iconv(entry, "", "UTF-8", sub = "byte")
      problem <- iconv(problem, "", "UTF-8", sub = "byte")
      cli::cli_abort(c(
        "Could not move {.file {shown}}, so {.code prune = TRUE} deleted nothing.",
        "x" = "{problem}",
        "i" = "Close the programs that use it and make sure that you can change it, or write the package to a new folder."
      ))
    }
  }

  names(writes) <- substring(names(writes), nchar(file.path(path, "")) + 1L)
  # The working folder of R can be in the package, and then it moves too.
  path <- normalizePath(path, winslash = "/")
  before <- entries(path)
  work <- tempfile(".sdp-prune-", tmpdir = path)
  new <- file.path(work, "new")
  old <- file.path(work, "old")
  staged <- character()
  done <- FALSE
  on.exit({
    if (!done) {
      # The new entries first, because the old ones have the same names.
      for (entry in setdiff(staged, entries(new))) .ms_move_entry(entry, path, new)
      for (entry in entries(old)) .ms_move_entry(entry, old, path)
    }
    if (done || length(entries(old)) == 0) {
      .ms_delete_folder(work)
      if (dir.exists(work)) {
        cli::cli_warn("Could not delete the folder {.file {work}}. The package does not need it.")
      }
    } else {
      cli::cli_warn(
        "Not every file of the old package could be moved back. The others are in {.file {old}}."
      )
    }
  }, add = TRUE)

  names(writes) <- file.path(new, names(writes))
  tryCatch(
    {
      for (folder in unique(c(old, dirname(names(writes))))) {
        tryCatch(
          if (!dir.exists(folder)) dir.create(folder, recursive = TRUE),
          warning = function(warning) cli::cli_abort("{conditionMessage(warning)}")
        )
      }
      .ms_sdp_extension_atomic_write_set(writes)
    },
    error = function(error) {
      cli::cli_abort(
        "The new files could not be written, so {.code prune = TRUE} deleted nothing.",
        parent = error
      )
    }
  )

  staged <- entries(new)
  for (entry in before) {
    move(entry, path, old)
  }
  for (entry in staged) {
    move(entry, new, path)
  }
  done <- TRUE
  invisible(path)
}

# Moves `entry`, and gives the reason where it cannot, or "".
.ms_move_entry <- function(entry, from, to) {
  tryCatch(
    if (file.rename(file.path(from, entry), file.path(to, entry))) "" else "Unknown reason.",
    warning = conditionMessage
  )
}

#' Infer Salmon Data Package artifacts from resource tables
#'
#' Infers column dictionaries, table metadata, candidate code lists, and
#' dataset-level metadata in a single step from one or more raw data tables.
#'
#' This is a convenience helper for biologists who want to get from raw
#' data frames to package-ready metadata artifacts with one call.
#'
#' @param resources Either a named list of data frames (one per resource table)
#'   or a single data frame (converted internally to a one-table list).
#' @param dataset_id Dataset identifier applied to all inferred metadata.
#' @param table_id Name used when `resources` is a single data frame.
#' @param guess_types Logical; if `TRUE` (default), infer `value_type` for each
#'   dictionary column.
#' @param seed_semantics Logical; if `TRUE`, run
#'   `suggest_semantics()` and attach semantic suggestions to the returned
#'   dictionary.
#' @param semantic_sources Vector of vocabulary sources passed to
#'   `suggest_semantics()`. When omitted, role-aware defaults are used. When
#'   supplied explicitly, the vector is a strict allowlist for initial and
#'   retry retrieval.
#' @param semantic_max_per_role Maximum number of suggestions retained per I-ADOPT
#'   role.
#' @param seed_verbose Logical; if TRUE, emit progress messages while seeding
#'   semantic suggestions.
#' @param seed_codes Optional `codes.csv`-style seed metadata.
#' @param seed_table_meta Optional `tables.csv`-style seed metadata. Use
#'   `TRUE` (default) to infer starter table metadata from `resources`.
#' @param seed_dataset_meta Optional `dataset.csv`-style seed metadata. Use
#'   `TRUE` (default) to infer starter dataset metadata from `resources`.
#' @param semantic_code_scope Character string controlling which `codes.csv`
#'   rows are sent through `suggest_semantics()` during one-shot seeding.
#'   `"factor"` (default) analyzes codes sourced from factor columns and
#'   low-cardinality character columns in the original data frame(s); `"all"`
#'   analyzes all inferred or supplied code rows; `"none"` skips code-level
#'   semantic suggestions.
#' @param llm_assess Logical; if `TRUE`, run the optional LLM shortlist
#'   assessment inside `suggest_semantics()`. Measurement columns are reviewed
#'   as six-slot bundles; other targets keep their existing per-target path.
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
#' @return A named list with the following components:
#'   - `resources`: Named list of input tables
#'   - `dict`: Inferred dictionary tibble
#'   - `table_meta`: Inferred table metadata tibble
#'   - `codes`: Inferred candidate codes tibble
#'   - `dataset_meta`: Inferred dataset metadata one-row tibble
#'   - `semantic_suggestions`: Semantic suggestion tibble (or `NULL`)
#'   - `semantic_llm_assessments`: Target-level LLM review summary tibble (or `NULL`)
#' @export
#'
#' @examples
#' resources <- list(
#'   catches = data.frame(
#'     station_id = c("A", "B"),
#'     species = c("Coho", "Chinook"),
#'     count = c(10L, 20L),
#'     sample_date = as.Date(c("2024-01-01", "2024-01-02"))
#'   ),
#'   stations = data.frame(
#'     station_id = c("A", "B"),
#'     latitude = c(49.8, 49.9),
#'     longitude = c(-124.4, -124.5)
#'   )
#' )
#'
#' artifacts <- infer_salmon_datapackage_artifacts(
#'   resources,
#'   dataset_id = "demo-1",
#'   seed_semantics = FALSE,
#'   seed_verbose = FALSE
#' )
#'
#' dict <- artifacts$dict
#' table_meta <- artifacts$table_meta
#' codes <- artifacts$codes
#' dataset_meta <- artifacts$dataset_meta
infer_salmon_datapackage_artifacts <- function(
    resources,
    dataset_id = "dataset-1",
    table_id = "table_1",
    guess_types = TRUE,
    seed_semantics = TRUE,
    semantic_sources = c("smn", "gcdfo", "ols", "nvs"),
    semantic_max_per_role = 1,
    seed_verbose = TRUE,
    seed_codes = NULL,
    seed_table_meta = TRUE,
    seed_dataset_meta = TRUE,
    semantic_code_scope = c("factor", "all", "none"),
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
    llm_request_fn = NULL
) {
  # The in-package model call is deprecated (S16 step 1); one warning per
  # top-level call, after the opt-in warnings. See R/semantic-review-deprecation.R.
  llm_deprecation_depth <- .ms_llm_deprecation_enter()
  llm_deprecation_triggered <- .ms_llm_deprecation_triggered(environment())
  on.exit(
    .ms_llm_deprecation_exit(llm_deprecation_depth, "infer_salmon_datapackage_artifacts", llm_deprecation_triggered),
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

  if (inherits(resources, "data.frame")) {
    resources <- list(resources)
    names(resources) <- table_id
  }

  if (!is.list(resources) || is.null(names(resources)) || any(!nzchar(names(resources)))) {
    cli::cli_abort("{.arg resources} must be a data frame or a named list of data frames")
  }
  if (anyDuplicated(names(resources)) > 0) {
    cli::cli_abort("{.arg resources} names must be unique")
  }
  if (length(resources) == 0) {
    cli::cli_abort("{.arg resources} cannot be empty")
  }

  bad_rows <- which(vapply(resources, function(x) !inherits(x, "data.frame"), logical(1L)))
  if (length(bad_rows) > 0) {
    cli::cli_abort("All entries in {.arg resources} must be data frames. Invalid entries at: {.val {bad_rows}}")
  }

  dict <- .ms_infer_resource_dictionary(
    resources = resources,
    guess_types = guess_types,
    dataset_id = dataset_id,
    semantic_sources = semantic_sources,
    semantic_max_per_role = semantic_max_per_role,
    seed_verbose = seed_verbose
  )

  artifact_context <- .ms_infer_resource_artifact_context(
    resources = resources,
    dataset_id = dataset_id,
    seed_codes = seed_codes,
    seed_table_meta = seed_table_meta,
    seed_dataset_meta = seed_dataset_meta,
    mode = "package",
    dict = dict,
    semantic_code_scope = semantic_code_scope
  )
  table_meta <- artifact_context$table_meta
  codes <- artifact_context$codes
  dataset_meta <- artifact_context$dataset_meta
  semantic_codes <- artifact_context$semantic_codes

  semantic_suggestions <- NULL
  semantic_llm_assessments <- NULL
  if (isTRUE(seed_semantics)) {
    if (seed_verbose) {
      cli::cli_alert_info("Seeding semantic suggestions during infer_salmon_datapackage_artifacts().")
    }

    suggest_args <- list(
      df = resources,
      dict = dict,
      sources = semantic_sources,
      max_per_role = llm_review$semantic_max_per_role,
      include_dwc = FALSE,
      codes = semantic_codes,
      table_meta = table_meta,
      dataset_meta = dataset_meta
    )
    suggest_args <- c(suggest_args, llm_review$suggest_args)
    dict <- do.call(suggest_semantics, suggest_args)

    semantic_suggestions <- .ms_mark_crosswalk_suggestions(
      attr(dict, "semantic_suggestions", exact = TRUE),
      artifact_context$crosswalk_prefills
    )
    attr(dict, "semantic_suggestions") <- semantic_suggestions
    semantic_llm_assessments <- attr(dict, "semantic_llm_assessments", exact = TRUE)
  }

  dict <- .ms_fill_review_placeholders_dictionary(dict)
  table_meta <- .ms_fill_review_placeholders_table_meta(table_meta)
  dataset_meta <- .ms_fill_review_placeholders_dataset_meta(dataset_meta)

  list(
    resources = resources,
    dataset_id = dataset_id,
    dict = dict,
    table_meta = table_meta,
    codes = codes,
    dataset_meta = dataset_meta,
    semantic_suggestions = semantic_suggestions,
    semantic_llm_assessments = semantic_llm_assessments
  )
}

#' Create a Salmon Data Package directly from raw tables
#'
#' Primary one-shot wrapper: infer dictionary/table metadata/codes/dataset
#' metadata from raw data tables and immediately write a review-ready Salmon
#' Data Package.
#'
#' @param resources Either a named list of data frames (one per resource table)
#'   or a single data frame (converted internally to a one-table list). The
#'   data files of a package are UTF-8: the function stops before it infers or
#'   writes anything where a column of text, a factor or a column name has
#'   text that is not valid UTF-8, and it names the table, the column and the
#'   row. Text that R marks as latin1 is valid, and is written as UTF-8.
#' @param path Character; directory path where package will be written. If
#'   omitted, defaults to `file.path(getwd(), paste0(<dataset_id>-sdp))` using
#'   a filesystem-safe dataset id slug.
#' @param dataset_id Dataset identifier applied to all inferred metadata rows.
#' @param table_id Fallback table identifier when `resources` is a single data frame.
#' @param guess_types Logical; if `TRUE` (default), infer `value_type` for each
#'   dictionary column.
#' @param seed_semantics Logical; if `TRUE` (default), seed semantic suggestions
#'   during inference.
#' @param semantic_sources Vector of vocabulary sources passed to
#'   `suggest_semantics()`. When omitted, role-aware defaults are used. When
#'   supplied explicitly, the vector is a strict allowlist for initial and
#'   retry retrieval.
#' @param semantic_max_per_role Maximum number of suggestions retained per
#'   I-ADOPT role.
#' @param seed_verbose Logical; if TRUE, emit progress messages while seeding
#'   semantic suggestions.
#' @param seed_codes Optional `codes.csv`-style seed metadata.
#' @param seed_table_meta Optional `tables.csv`-style seed metadata. Use
#'   `TRUE` (default) to infer starter table metadata from `resources`.
#' @param seed_dataset_meta Optional `dataset.csv`-style seed metadata. Use
#'   `TRUE` (default) to infer starter dataset metadata from `resources`.
#' @param semantic_code_scope Character string controlling which `codes.csv`
#'   rows are sent through `suggest_semantics()` during one-shot seeding.
#'   `"factor"` (default) analyzes codes sourced from factor columns and
#'   low-cardinality character columns in the original data frame(s); `"all"`
#'   analyzes all inferred or supplied code rows; `"none"` skips code-level
#'   semantic suggestions.
#' @param llm_assess Logical; if `TRUE`, run the optional LLM shortlist
#'   assessment inside `suggest_semantics()`. Measurement columns are reviewed
#'   as six-slot bundles; other targets keep their existing per-target path.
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
#' @param check_updates Logical; if `TRUE`, run a short, non-fatal
#'   [check_for_updates()] call after writing the package and mention newer
#'   releases only when one is available. Defaults to `interactive()`.
#' @param format Character; resource format: `"csv"` (default, only format supported)
#' @param overwrite Logical; if `FALSE` (default), errors when `path` is a
#'   directory that already holds something. An existing but *completely empty*
#'   directory is written into without `overwrite` — there is nothing there to
#'   destroy — while a dot-file, a stale `.sdp-package` ownership sentinel, or an
#'   empty `data/` subdirectory all count as content and still require it. If
#'   `TRUE`, the package is updated in place — see `prune`. Replacement is only
#'   allowed for a directory recognised as a package: one holding the shared
#'   `.sdp-package` ownership sentinel, or its SDP metadata. An older
#'   `.metasalmon-package` sentinel on its own is not recognised.
#' @param prune Logical; if `FALSE` (default), reviewed sidecars in an existing
#'   package directory are preserved and only files this writer owns are
#'   replaced. If `TRUE`, everything else is deleted, after the new package is
#'   in place. Requires `overwrite = TRUE`. See [write_salmon_datapackage()],
#'   also for the data files that [read_salmon_datapackage()] did not read.
#'   Details says what each value does to a `semantic_suggestions.csv` that
#'   records review decisions.
#' @param include_edh_xml Logical; when `TRUE`, writes an HNAP-aware EDH XML
#'   metadata file to `metadata/metadata-edh-hnap.xml` using
#'   `edh_build_hnap_xml()`. The default is `FALSE`. Because `create_sdp()`
#'   produces review-ready metadata, this create-time XML is treated as a
#'   **draft**: if `REVIEW:`/`MISSING` markers remain it is still written but a
#'   warning recommends rebuilding a clean file with `write_edh_xml_from_sdp()`
#'   after the metadata is finalized.
#' @param ... Deprecated legacy EDH arguments accepted for backwards
#'   compatibility: `edh_profile`, `EDH_Profile`, and `EDH_profile` all enable
#'   EDH XML export and must be `"dfo_edh_hnap"` when supplied.
#'   `edh_xml_path` is ignored with a warning because XML now always writes to
#'   the default metadata path. All four will be removed in metasalmon 0.7.0;
#'   use `include_edh_xml = TRUE`. Any other extra arguments error.
#'
#' @return Invisibly returns the package path.
#'
#' @details This one-shot helper creates a review-ready package by default:
#' semantic suggestions are seeded and the top-ranked column-level suggestions
#' are auto-applied only into missing dictionary IRI fields. Table-level
#' observation-unit suggestions stay enabled, and `create_sdp()` can
#' auto-apply them into missing `tables.csv$observation_unit_iri` values when
#' the suggestion still looks lexically compatible with the available table
#' context (prefer `observation_unit`/`description`, otherwise fall back to
#' `table_label`/`table_id`); compatible suggestions can also backfill
#' `tables.csv$observation_unit` labels when missing. To reduce review
#' noise conservatively, code-level suggestions default to factor and
#' low-cardinality character source columns only; set
#' `semantic_code_scope = "all"` to broaden that or `"none"` to disable it.
#' The package root contains `README-review.txt`,
#' `semantic_suggestions.csv` (when available), `datapackage.json`,
#' `metadata/`, and `data/`. Review the prefilled values already written into
#' `metadata/tables.csv` and `metadata/column_dictionary.csv` first; use
#' `semantic_suggestions.csv` as a fallback shortlist when you want more
#' context or a better match. To keep that review file usable,
#' `semantic_suggestions.csv` trims code-level suggestions that do not have
#' enough human-readable context to review safely. When `llm_assess = TRUE`,
#' the same review file also carries `llm_*` columns so the bundled LLM
#' judgments, retry rejections, escalation origins, and validator downgrades
#' stay explicit and reviewable. Only accepted variable, property, entity, and
#' unit selections are eligible for column auto-prefill; constraint and method
#' assessments always remain manual. Any auto-applied column/table IRI
#' draft is written back into the metadata CSVs as a `REVIEW:`-prefixed value
#' for manual confirmation there. Required-field review placeholders are also
#' inserted into the inferred metadata files. In
#' interactive use, `create_sdp()` can also mention an available package update;
#' set `check_updates = FALSE` to skip that network check. The package bundles
#' two Fraser coho examples: `nuseds-fraser-coho-sample.csv` (30 rows across
#' 1996-2024) for the quickest demo, and `nuseds-fraser-coho-2023-2024.csv`
#' (173 rows from the official Open Government Canada Fraser and BC Interior
#' workbook) for a fuller multi-year example. The bundled
#' `system.file("extdata", "example-data-README.md", package = "metasalmon")`
#' note points to the upstream record/resource URLs, licensing, and the
#' repository `data-raw/` script used to derive the fuller example.
#'
#' The temporal coverage written to `metadata/dataset.csv` (`temporal_start`
#' and `temporal_end`) is inferred from the columns whose name suggests a date
#' or a time, leaving out administrative dates such as `process_date`. A
#' `Date` or date-time column contributes its dates. A text column contributes
#' the values spelled `2001-05-06`, `05/06/2001` (month first), `2001/05/06`,
#' `06-May-2001` or `06-May-01`, with or without a time after the date; a
#' day-first `25/12/2001` is not read, because `03/04/2001` could not be told
#' from a month-first date. A table with no date to read falls back on its
#' year columns: 1 January of the earliest year to 31 December of the latest.
#' A year column has a name that says year (`year`, `brood_year`,
#' `RETURN_YR`), values that are all whole numbers from 1800 to 2500, and the
#' role `temporal`. Any other column of numbers contributes nothing. Correct
#' the two fields with [set_sdp_dataset()].
#'
#' A `semantic_suggestions.csv` that records review decisions is not lost with
#' `overwrite = TRUE`, and a warning says where it is. Without new suggestions
#' it stays as it is: `review_semantics(pkg_path, include_filled = TRUE)` shows
#' its decisions, and [apply_sdp_semantics()] writes them to the new metadata
#' again. With new ones, a copy of it is saved as
#' `semantic_suggestions-reviewed.csv` (or `-reviewed-2.csv`, and so on). A
#' file that cannot be read in full is kept in the same way, because it can
#' hold decisions. `prune = TRUE` deletes the file and each saved copy, after a
#' warning that names them.
#'
#' @export
#'
#' @examples
#' data_path <- system.file("extdata", "nuseds-fraser-coho-sample.csv", package = "metasalmon")
#' fraser_coho <- readr::read_csv(data_path, show_col_types = FALSE)
#'
#' pkg <- create_sdp(
#'   fraser_coho,
#'   path = tempfile("fraser-coho-sdp-"),
#'   dataset_id = "fraser-coho-2024",
#'   table_id = "escapement",
#'   seed_semantics = FALSE,
#'   seed_verbose = FALSE,
#'   check_updates = FALSE
#' )
create_sdp <- function(
    resources,
    path = NULL,
    dataset_id = "dataset-1",
    table_id = "table_1",
    guess_types = TRUE,
    seed_semantics = TRUE,
    semantic_sources = c("smn", "gcdfo", "ols", "nvs"),
    semantic_max_per_role = 1,
    seed_verbose = TRUE,
    seed_codes = NULL,
    seed_table_meta = TRUE,
    seed_dataset_meta = TRUE,
    semantic_code_scope = c("factor", "all", "none"),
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
    llm_request_fn = NULL,
    check_updates = interactive(),
    format = "csv",
    overwrite = FALSE,
    include_edh_xml = FALSE,
    prune = FALSE,
    ...
) {
  # The in-package model call is deprecated (S16 step 1); one warning per
  # top-level call, after the opt-in warnings. See R/semantic-review-deprecation.R.
  llm_deprecation_depth <- .ms_llm_deprecation_enter()
  llm_deprecation_triggered <- .ms_llm_deprecation_triggered(environment())
  on.exit(
    .ms_llm_deprecation_exit(llm_deprecation_depth, "create_sdp", llm_deprecation_triggered),
    add = TRUE
  )
  semantic_sources <- .ms_forward_semantic_sources(
    semantic_sources,
    omitted = missing(semantic_sources)
  )
  dots <- list(...)
  dot_names <- names(dots)
  if (is.null(dot_names)) {
    dot_names <- rep("", length(dots))
  }

  legacy_profile_names <- intersect(c("edh_profile", "EDH_Profile", "EDH_profile"), dot_names)
  legacy_path_names <- intersect("edh_xml_path", dot_names)
  legacy_requested_xml <- FALSE
  # Read by the two warnings below (hub item B-624).
  release <- .ms_legacy_removal_release()

  if (length(legacy_profile_names) > 1L) {
    cli::cli_abort(
      "Use only one legacy EDH profile argument; choose {.code edh_profile}, {.code EDH_Profile}, or {.code EDH_profile}."
    )
  }

  if (length(legacy_profile_names) == 1L) {
    legacy_name <- legacy_profile_names[[1]]
    legacy_value <- dots[[legacy_name]]
    legacy_value_chr <- trimws(as.character(legacy_value[[1]]))

    if (length(legacy_value) != 1L || is.na(legacy_value_chr) || !nzchar(legacy_value_chr)) {
      cli::cli_abort(
        "Legacy argument {.code {legacy_name}} must be a single non-empty string."
      )
    }
    if (!identical(legacy_value_chr, "dfo_edh_hnap")) {
      cli::cli_abort(
        "Only {.code \"dfo_edh_hnap\"} is supported for legacy argument {.code {legacy_name}}."
      )
    }

    legacy_requested_xml <- TRUE
    cli::cli_warn(c(
      "Argument {.code {legacy_name}} is deprecated and will be removed in metasalmon {release}.",
      "i" = "Use {.code include_edh_xml = TRUE}; the DFO EDH HNAP XML is now the only supported export."
    ))
  }

  if (length(legacy_path_names) > 0L) {
    legacy_requested_xml <- TRUE
    cli::cli_warn(c(
      "Argument {.code edh_xml_path} is deprecated and ignored, and will be removed in metasalmon {release}.",
      "i" = "EDH XML now always writes to {.file metadata/metadata-edh-hnap.xml}."
    ))
  }

  unused_named <- setdiff(
    dot_names[nzchar(dot_names)],
    c("edh_profile", "EDH_Profile", "EDH_profile", "edh_xml_path")
  )
  unnamed_count <- sum(!nzchar(dot_names))
  if (length(unused_named) > 0L || unnamed_count > 0L) {
    pieces <- c(unused_named, rep("<unnamed>", unnamed_count))
    cli::cli_abort(
      "Unused argument{?s}: {.code {pieces}}"
    )
  }

  if (!isTRUE(include_edh_xml) && legacy_requested_xml) {
    include_edh_xml <- TRUE
    cli::cli_inform(c(
      "Assuming {.code include_edh_xml = TRUE} because a legacy EDH argument was supplied.",
      "i" = "EDH XML now always writes {.file metadata/metadata-edh-hnap.xml} using the DFO EDH HNAP profile."
    ))
  }

  if (is.null(path) || !nzchar(trimws(path))) {
    path <- file.path(getwd(), paste0(.ms_safe_path_slug(dataset_id), "-sdp"))
  }

  # `create_sdp()`'s own copy of the write-directory gate, deliberately kept
  # rather than deferred to `.ms_check_package_write_dir()`: this one runs
  # BEFORE inference, so a doomed call never reaches `suggest_semantics()` and
  # never spends an LLM request or a network round trip on output it will
  # refuse to write. `test-package-helpers.R` "create_sdp requires
  # overwrite=TRUE to write into an existing directory" pins that by asserting
  # the mocked `suggest_semantics()` was called zero times.
  #
  # The emptiness test has to be repeated here for the same reason the gate is
  # (parity-deviations row 54, Brett's Q15 ruling): without it, this early copy
  # would abort on an empty directory that the writer would happily accept, and
  # the coarser guard would silently win. Same definition of "empty" as
  # `.ms_check_package_write_dir()` -- `.ms_dir_entries()`, dot-files included.
  # metasalmonpy has no early guard at all here and reaches the same decision
  # at write time; that difference is parity-deviations row 60.
  if (!isTRUE(overwrite) && dir.exists(path) && length(.ms_dir_entries(path)) > 0L) {
    cli::cli_abort(
      "Directory {.path {path}} already exists. Set {.code overwrite = TRUE} to replace."
    )
  }

  # Before inference, as the gate above: a column that the writer refuses costs
  # no search first (B-545).
  given_tables <- if (inherits(resources, "data.frame")) {
    stats::setNames(list(resources), table_id)
  } else {
    resources
  }
  .ms_assert_writable_columns(given_tables)
  # Text that is not UTF-8 stops the writer, so it stops here too (B-633).
  .ms_abort_invalid_utf8_tables(given_tables)

  semantic_code_scope <- match.arg(semantic_code_scope)

  seed_note <- .ms_create_sdp_seed_note(
    seed_semantics = seed_semantics,
    seed_verbose = seed_verbose,
    semantic_code_scope = semantic_code_scope
  )
  if (!is.null(seed_note)) {
    cli::cli_alert_info(seed_note)
  }

  artifacts <- infer_salmon_datapackage_artifacts(
    resources = resources,
    dataset_id = dataset_id,
    table_id = table_id,
    guess_types = guess_types,
    seed_semantics = seed_semantics,
    semantic_sources = semantic_sources,
    semantic_max_per_role = semantic_max_per_role,
    seed_verbose = seed_verbose,
    seed_codes = seed_codes,
    seed_table_meta = seed_table_meta,
    seed_dataset_meta = seed_dataset_meta,
    semantic_code_scope = semantic_code_scope,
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

  suggestions <- artifacts$semantic_suggestions
  if (is.null(suggestions)) {
    suggestions <- attr(artifacts$dict, "semantic_suggestions", exact = TRUE)
  }
  if (!is.null(suggestions) && nrow(suggestions) > 0) {
    if (isTRUE(llm_assess) && "llm_selected" %in% names(suggestions)) {
      auto_apply_suggestions <- .ms_prepare_llm_auto_apply_suggestions(artifacts$dict, suggestions)
      apply_strategy <- "llm"
      min_llm_confidence <- NULL
    } else {
      auto_apply_suggestions <- .ms_filter_auto_apply_suggestions(artifacts$dict, suggestions)
      apply_strategy <- "top"
      min_llm_confidence <- NULL
    }
    dict_before_apply <- artifacts$dict
    artifacts$dict <- apply_semantic_suggestions(
      artifacts$dict,
      suggestions = auto_apply_suggestions,
      strategy = apply_strategy,
      min_llm_confidence = min_llm_confidence,
      overwrite = FALSE,
      verbose = FALSE
    )
    artifacts$dict <- .ms_mark_reviewed_dictionary_iris(
      artifacts$dict,
      dict_before_apply,
      auto_apply_suggestions,
      strategy = apply_strategy
    )
    artifacts$table_meta <- .ms_apply_table_semantic_suggestions(
      artifacts$table_meta,
      suggestions = suggestions,
      strategy = apply_strategy,
      min_llm_confidence = min_llm_confidence,
      overwrite = FALSE,
      mark_review = TRUE
    )
  }

  pkg_path <- local({
    old_validation_message_mode <- getOption("metasalmon.validation_message_mode")
    old_validation_semantics_seeded <- getOption("metasalmon.validation_semantics_seeded")
    on.exit({
      options(metasalmon.validation_message_mode = old_validation_message_mode)
      options(metasalmon.validation_semantics_seeded = old_validation_semantics_seeded)
    }, add = TRUE)

    options(
      metasalmon.validation_message_mode = "review_ready",
      metasalmon.validation_semantics_seeded = isTRUE(seed_semantics)
    )

    write_salmon_datapackage(
      resources = artifacts$resources,
      dataset_meta = artifacts$dataset_meta,
      table_meta = artifacts$table_meta,
      dict = artifacts$dict,
      codes = artifacts$codes,
      path = path,
      format = format,
      overwrite = overwrite,
      prune = prune
    )
  })

  # `create_sdp()` writes these itself, after the generic writer has run, so they
  # are deliberately absent from `managed_paths` (that is what preserves them on
  # a rewrite). They still need the same containment check: without it a
  # symlinked `README-review.txt` is followed and an external file is truncated.
  #
  # Each of the three is rendered to bytes and then installed by
  # `.ms_sdp_extension_atomic_write()`, so an abort during a render leaves the
  # previous file byte-intact (backlog #111). They are three separate
  # transactions rather than one set: they are independent files written at
  # different points in this function, the harm the fix removes is a DESTROYED
  # file rather than a partially-updated group, and `.ms_install_suggestions()`
  # can also delete rather than write, which an atomic write set cannot express.
  # Pinned by tests/testthat/test-create-sdp-sidecar-atomicity.R.
  .ms_assert_managed_path_contained(
    pkg_path,
    file.path(pkg_path, c(
      "README-review.txt",
      "semantic_suggestions.csv",
      file.path("metadata", "metadata-edh-hnap.xml")
    ))
  )

  review_suggestions <- .ms_prepare_review_suggestions(suggestions)

  # `create_sdp()` owns this file, so it replaces its own stale copy. The
  # generic writer's managed-path inventory deliberately does not know about it.
  #
  # `na = ""` matches the `readr::write_csv()` call this replaced, so the bytes
  # are unchanged (backlog #111). They are rendered before anything on disk is
  # touched. Before the README, which says whether the package has the file: an
  # old file with review decisions stays where this call has no shortlist
  # (issue #371, `.ms_install_suggestions()`).
  has_suggestions <- .ms_install_suggestions(
    file.path(pkg_path, "semantic_suggestions.csv"),
    if (!is.null(review_suggestions) && nrow(review_suggestions) > 0) {
      .ms_sdp_extension_csv_bytes(review_suggestions, na = "")
    }
  )

  .ms_write_sdp_review_readme(
    pkg_path = pkg_path,
    dataset_id = dataset_id,
    has_suggestions = has_suggestions,
    has_codes = is.data.frame(artifacts$codes) && nrow(artifacts$codes) > 0,
    has_review_prefill = any(vapply(
      list(artifacts$dict, artifacts$table_meta),
      function(x) {
        if (!is.data.frame(x)) {
          return(FALSE)
        }
        iri_cols <- grep("_iri$", names(x), value = TRUE)
        if (length(iri_cols) == 0) {
          return(FALSE)
        }
        any(vapply(
          x[iri_cols],
          function(col) any(.ms_is_review_iri(col)),
          logical(1)
        ))
      },
      logical(1)
    ))
  )

  if (isTRUE(include_edh_xml)) {
    edh_xml_path <- .ms_metadata_path(pkg_path, "metadata-edh-hnap.xml")
    # `edh_build_hnap_xml()` created this directory itself when it wrote here
    # directly; the render now goes to a staging file, so the target directory
    # has to exist before the atomic install, which refuses to create one.
    dir.create(dirname(edh_xml_path), recursive = TRUE, showWarnings = FALSE)
    .ms_sdp_extension_atomic_write(
      .ms_edh_hnap_xml_bytes(artifacts$dataset_meta),
      edh_xml_path
    )

    # create_sdp() emits review-ready metadata, so this create-time XML is often
    # built from dataset/table metadata that still holds REVIEW:/MISSING markers.
    # write_edh_xml_from_sdp() refuses to rebuild from such packages; flag the
    # create-time output as a DRAFT (reusing the same review-state detection) so a
    # user does not ship it believing it cleared the rebuild guard.
    edh_review_issues <- .ms_collect_edh_review_state_issues(list(
      dataset = artifacts$dataset_meta,
      tables = artifacts$table_meta,
      dictionary = artifacts$dict,
      codes = artifacts$codes
    ))
    if (nrow(edh_review_issues) > 0) {
      cli::cli_warn(c(
        "Wrote a DRAFT EDH metadata XML at {.path {edh_xml_path}}.",
        "i" = "It was built from review-ready metadata that still contains {.val REVIEW:} IRIs or {.val MISSING} placeholders.",
        "i" = "Finalize the metadata CSVs, then rebuild a clean XML with {.code write_edh_xml_from_sdp()}."
      ))
    } else {
      cli::cli_alert_success("Wrote EDH metadata XML at {.path {edh_xml_path}}")
    }
  }

  review_targets <- if (!is.null(review_suggestions) && nrow(review_suggestions) > 0) {
    "Review the seeded IRIs with {.code review <- review_semantics(pkg_path)}, then paste the printed decision calls and finish with {.code apply_sdp_semantics(pkg_path, review)}."
  } else {
    "No shortlist was seeded, so set any IRI you already know with {.fn set_sdp_column}."
  }
  update_note <- .ms_create_sdp_update_note(check_updates = check_updates)

  info_lines <- c(
    "Created review-ready one-shot package with {.fn create_sdp}.",
    "i" = "Prefilled semantic values were written directly into the metadata CSVs only where target fields were blank. Compatible table observation-unit drafts can be auto-applied using observation-unit/description first and otherwise table label/id fallback. Any {.val REVIEW:} entries already live in the metadata CSVs and must be confirmed or edited there.",
    "i" = review_targets,
    "i" = "Then run {.code review_metadata(pkg_path)} for the free-text fields and any required IRI nothing was suggested for; it prints the {.fn set_sdp_dataset} / {.fn set_sdp_table} / {.fn set_sdp_column} call that fills each one.",
    "i" = "Finish with {.code validate_salmon_datapackage(pkg_path, require_iris = TRUE)}, rebuilding the EDH XML first if you need it. {.file README-review.txt} has the same checklist."
  )
  if (!is.null(update_note)) {
    info_lines <- c(info_lines, "i" = update_note)
  }

  cli::cli_inform(info_lines)

  invisible(pkg_path)
}

#' Read a Salmon Data Package
#'
#' Loads a Salmon Data Package from disk. When canonical SDP CSV metadata files
#' are present, those are treated as the source of truth. If they are missing,
#' the function falls back to reconstructing metadata from `datapackage.json`
#' for backwards compatibility with older `metasalmon` outputs.
#'
#' The metadata CSV files and the data files must be UTF-8. The function stops
#' on text that is not, and names the file, the column and the row. Save the
#' file as UTF-8: in Excel, that is the file type "CSV UTF-8 (Comma delimited)".
#'
#' A data file is read from the path that its `file_name` gives. Where no file
#' is there and the `file_name` does not start with `data/`, has no `..` part
#' and is not an absolute path, the file of that
#' name in `data/` is read, where [write_salmon_datapackage()] puts it: the
#' `file_name` `sites.csv` is read from `data/sites.csv`. Where both files are
#' there, the one that `file_name` names is read. [validate_salmon_datapackage()]
#' still refuses a package whose `file_name` does not give the path of the
#' file. A read and a write of the package repair it.
#'
#' `resources` has one table for each `table_id`. The function warns where
#' `tables.csv` has more than one row with one `table_id`: the table then holds
#' the rows of the last of their files, and not those of the others. It also
#' warns where a row has a `file_name` and no `table_id`: that file is not
#' read. `validate_salmon_datapackage()` refuses both. The function stops where
#' `tables.csv` has rows and no `table_id` column, or no `file_name` column.
#'
#' In a data file with one column, each line below the header is a row, and an
#' empty line is a row with a missing value. That is also true for an empty
#' line at the end of the file.
#'
#' The last line of a data file or of a metadata CSV file is a row, also where
#' the line has no line end and fewer cells than the header. The cells that it
#' does not have are missing values, and the function warns as for each other
#' row with too few cells. Such a line is still left out, with no warning, in
#' a packed file such as `.csv.gz`, in a file whose size is a multiple of
#' 131,071 bytes, and in a file with a name in the header that has a line
#' break in it or white space beside its quotes. A file with a quote in the
#' header that is open or in the middle of a name is also read as before. In a
#' file with old Mac line ends (a carriage return alone) and one line feed at
#' its end, the last line is left out even when it has all its cells.
#'
#' @param path Character; path to directory containing Salmon Data Package files
#'
#' @return A list with components:
#'   - `dataset`: Dataset metadata tibble
#'   - `tables`: Table metadata tibble
#'   - `dictionary`: Dictionary tibble
#'   - `codes`: Codes tibble (if available)
#'   - `resources`: Named list of data tibbles
#'
#' @export
#'
#' @examples
#' # Read the bundled example package without a network call.
#' example_path <- system.file("extdata", package = "metasalmon")
#' pkg <- read_salmon_datapackage(example_path)
#' names(pkg$resources)
read_salmon_datapackage <- function(path) {
  if (!dir.exists(path)) {
    cli::cli_abort("Directory {.path {path}} does not exist")
  }

  dataset_path <- .ms_locate_metadata_file(path, "dataset.csv")
  tables_path <- .ms_locate_metadata_file(path, "tables.csv")
  dict_path <- .ms_locate_metadata_file(path, "column_dictionary.csv")
  codes_path <- .ms_locate_metadata_file(path, "codes.csv")
  json_path <- file.path(path, "datapackage.json")

  has_canonical <- .ms_has_metadata_csvs(path)

  if (has_canonical) {
    dataset_meta <- .ms_read_metadata_csv(dataset_path)
    table_meta <- .ms_read_metadata_csv(tables_path)
    dictionary <- .ms_read_metadata_csv(dict_path)
    dictionary <- .ms_normalize_dictionary(dictionary)
    if ("required" %in% names(dictionary)) {
      dictionary$required <- .ms_parse_logical(dictionary$required)
    }
  } else {
    if (!file.exists(json_path)) {
      cli::cli_abort(
        "No Salmon Data Package metadata found in {.path {path}} (expected canonical CSV metadata or {.file datapackage.json})."
      )
    }

    datapackage <- jsonlite::read_json(json_path, simplifyVector = FALSE)

    # EVERY KEY OF THE PARSED DESCRIPTOR IS READ BY ITS WHOLE NAME, with `[[`:
    # the keys of the descriptor, of the first entry of `licenses`, of
    # `temporal`, of a contributor (`.ms_descriptor_provenance()`), of a
    # resource, of its schema and of a field. `$` on a list also answers for the
    # one longer name that starts with the text. It read `licenses` for
    # `license`, so an empty `licenses` left the dataset with no row, and
    # `temporalCoverage` for `temporal`, so the schema.org text "1990/2020"
    # there stopped the read. In the same way `titleX` was read as the title,
    # `resourcesX` as the tables and, inside `temporal`, `startDate` as `start`
    # (hub item B-526). `[[` on a list gives NULL for a name that is not there,
    # as `$` does.
    package_id <- datapackage[["id"]] %||% datapackage[["name"]] %||% NA_character_
    package_license <- datapackage[["license"]] %||% NA_character_
    licenses <- datapackage[["licenses"]]
    if (!is.null(licenses) && length(licenses) > 0) {
      first_license <- licenses[[1]]
      package_license <- first_license[["name"]] %||%
        first_license[["title"]] %||%
        first_license[["path"]] %||%
        package_license
    }
    # A `temporal` that is not a JSON object, such as the text "1990/2020",
    # stops the read, and the message says which key it is. R's own message
    # was "$ operator is invalid for atomic vectors". metasalmonpy stops there
    # too, with these words, so the two agree. An array has no `start` and no
    # `end` in either package, and gives no temporal dates.
    temporal <- datapackage[["temporal"]]
    if (!is.null(temporal) && !is.list(temporal)) {
      cli::cli_abort(
        "{.file datapackage.json} has {.field temporal} that is not a JSON object."
      )
    }
    provenance <- .ms_descriptor_provenance(datapackage)

    dataset_meta <- tibble::tibble(
      dataset_id = package_id,
      title = datapackage[["title"]] %||% NA_character_,
      description = datapackage[["description"]] %||% NA_character_,
      creator = provenance$creator %||% datapackage[["creator"]] %||% NA_character_,
      contact_name = provenance$contact_name %||% NA_character_,
      contact_email = provenance$contact_email %||% NA_character_,
      license = package_license,
      temporal_start = temporal[["start"]] %||% NA_character_,
      temporal_end = temporal[["end"]] %||% NA_character_
    )
    dataset_meta <- .ms_normalize_dataset_meta(dataset_meta)

    table_meta_rows <- list()
    dict_rows <- list()

    resources_json <- purrr::keep(datapackage[["resources"]] %||% list(), function(resource) {
      resource_path <- resource[["path"]] %||% ""
      !startsWith(resource_path, "metadata/")
    })
    for (resource in resources_json) {
      resource_name <- resource[["name"]]
      file_name <- resource[["path"]] %||% NA_character_
      schema <- resource[["schema"]]
      primary_key <- schema[["primaryKey"]]

      table_meta_rows[[length(table_meta_rows) + 1]] <- list(
        dataset_id = package_id,
        table_id = resource_name,
        file_name = file_name,
        table_label = resource[["title"]] %||% resource_name,
        description = resource[["description"]] %||% NA_character_,
        observation_unit = NA_character_,
        observation_unit_iri = NA_character_,
        primary_key = if (!is.null(primary_key)) paste(unlist(primary_key), collapse = ",") else NA_character_
      )

      if (!is.null(schema) && !is.null(schema[["fields"]])) {
        for (field in schema[["fields"]]) {
          required <- NA
          constraints <- field[["constraints"]]
          if (!is.null(constraints) && !is.null(constraints[["required"]])) {
            required <- isTRUE(constraints[["required"]])
          }
          custom <- field[["custom"]] %||% list()

          dict_rows[[length(dict_rows) + 1]] <- list(
            dataset_id = package_id,
            table_id = resource_name,
            column_name = field[["name"]] %||% NA_character_,
            column_label = field[["title"]] %||% field[["name"]] %||% NA_character_,
            column_description = field[["description"]] %||% NA_character_,
            column_role = custom[["sdp:columnRole"]] %||% field[["column_role"]] %||% NA_character_,
            value_type = field[["type"]] %||% "string",
            unit_label = custom[["sdp:unitLabel"]] %||% field[["unit_label"]] %||% NA_character_,
            unit_iri = custom[["sdp:unitIri"]] %||% field[["unit_iri"]] %||% NA_character_,
            term_iri = custom[["sdp:termIri"]] %||% field[["term_iri"]] %||% NA_character_,
            term_type = custom[["sdp:termType"]] %||% field[["term_type"]] %||% NA_character_,
            required = required,
            property_iri = custom[["iAdopt:propertyIri"]] %||% field[["property_iri"]] %||% NA_character_,
            entity_iri = custom[["iAdopt:entityIri"]] %||% field[["entity_iri"]] %||% NA_character_,
            constraint_iri = custom[["iAdopt:constraintIri"]] %||% field[["constraint_iri"]] %||% NA_character_,
            # The legacy iAdopt:methodIri key is deliberately NOT read here:
            # migrate_sdp_methods() reads old descriptors directly, so a
            # descriptor-only sdp-0.2.0 package keeps its method binding
            # until migration relocates it to tables.csv.
            statistical_modifier_iri = custom[["iAdopt:statisticalModifierIri"]] %||% field[["statistical_modifier_iri"]] %||% NA_character_
          )
        }
      }
    }

    table_meta <- dplyr::bind_rows(table_meta_rows)
    table_meta <- .ms_normalize_table_meta(table_meta)
    dictionary <- dplyr::bind_rows(dict_rows)
    dictionary <- .ms_normalize_dictionary(dictionary)
    if ("required" %in% names(dictionary)) {
      dictionary$required <- .ms_parse_logical(dictionary$required)
    }
  }

  codes <- NULL
  if (!is.na(codes_path) && file.exists(codes_path)) {
    codes <- .ms_read_metadata_csv(codes_path)
    codes <- .ms_normalize_codes(codes)
  }

  resources <- list()
  # The file that each row of the table metadata gave to its resource: as the
  # row names it, and as the one file on disk that the name leads to.
  read_from <- rep(NA_character_, nrow(table_meta))
  read_file <- read_from
  # The files of the rows that have no id.
  no_id <- character()
  tables_source <- if (has_canonical) "metadata/tables.csv" else "datapackage.json"
  # The loop finds each table by these two columns. Without one of them it
  # stopped with a bare R error, such as `missing value where TRUE/FALSE needed`.
  missing_columns <- setdiff(c("table_id", "file_name"), names(table_meta))
  if (nrow(table_meta) > 0 && length(missing_columns) > 0) {
    cli::cli_abort(c(
      "{.file {tables_source}} has no {.field {missing_columns}} column{?s}, so the tables of the package cannot be read.",
      "i" = "Each row of the file needs the {.field table_id} of its table and the {.field file_name} of its data file.",
      "i" = "Add what is missing to {.file {tables_source}}, then read the package again."
    ))
  }
  if (nrow(table_meta) > 0) {
    reading <- .ms_rows_as_read(path, table_meta$table_id, table_meta$file_name)
    for (i in which(reading != "no file")) {
      resource_name <- table_meta$table_id[i]
      file_name <- table_meta$file_name[i]
      # A resource has the id of its table as its name, so a row with no id
      # gives none. It gave one with the name NA (B-542).
      if (reading[i] == "no id") {
        no_id <- c(no_id, file_name)
        next
      }

      if (reading[i] == "missing") {
        # The path as the row gives it.
        cli::cli_warn("Resource file {.path {file.path(path, file_name)}} not found, skipping")
        next
      }
      # The file of a bare name can be in `data/` (B-580).
      file_path <- file.path(path, .ms_read_path(path, file_name))

      # `which()`: a dictionary row with no `table_id` is a column of no table.
      table_dict <- dictionary[which(dictionary$table_id == resource_name), , drop = FALSE]
      resources[[resource_name]] <- .ms_read_resource_csv(file_path, table_dict)
      read_from[i] <- file_name
      read_file[i] <- normalizePath(file_path, winslash = "/", mustWork = FALSE)
    }
  }
  if (length(no_id) > 0) {
    cli::cli_warn(c(
      "{.file {tables_source}} has {length(no_id)} row{?s} with a {.field file_name} and no {.field table_id}, so {.file {no_id}} {?was/were} not read.",
      "i" = "Give each of these rows a {.field table_id} in {.file {tables_source}}, then read the package again."
    ))
  }
  .ms_warn_repeated_table_ids(table_meta, read_from, read_file, source = tables_source)

  result <- list(
    dataset = dataset_meta,
    tables = table_meta,
    dictionary = dictionary,
    codes = codes,
    resources = resources
  )

  cli::cli_alert_success("Loaded Salmon Data Package from {.path {path}}")
  result
}

# `resources` has one table per id, so of two rows with one `table_id` the file
# of the later row replaces that of the earlier one (B-538). The return value
# stays as it was, and this says which rows it does not hold.
#
# `read_from` is the `file_name` of each row whose file was read, and
# `read_file` is that file as it is on disk, so that `./data/a.csv` and
# `data/a.csv` are one file here, as they are to the writer.
.ms_warn_repeated_table_ids <- function(table_meta, read_from, read_file, source) {
  # `[[`: a `tables.csv` with no rows and no columns has no ids, and `$` warns.
  table_ids <- as.character(table_meta[["table_id"]])
  repeated <- unique(table_ids[duplicated(table_ids) & !is.na(table_ids)])
  for (id in repeated) {
    rows <- which(table_ids == id)
    was_read <- !is.na(read_file[rows])
    held <- utils::tail(read_from[rows][was_read], 1L)
    other <- was_read & !read_file[rows] %in% utils::tail(read_file[rows][was_read], 1L)
    # Each file that is left out once, as its first row names it.
    left_out <- read_from[rows][other][!duplicated(read_file[rows][other])]
    found <- .ms_rows_of_one_id(table_meta[rows, , drop = FALSE], read_file[rows])
    differ <- found$columns
    cli::cli_warn(c(
      "{.file {source}} has {length(rows)} rows with the {.field table_id} {.val {id}}, and {.field resources} has one table for each id.",
      "!" = if (length(left_out) > 0) {
        "The resource {.val {id}} holds the rows of {.file {held}}, and not those of {.file {left_out}}."
      } else if (length(held) > 0) {
        "The resource {.val {id}} holds the rows of {.file {held}}."
      } else {
        "No file of these rows was read."
      },
      "i" = if (found$kind == "copies") {
        "All of these rows name that file, and they are equal in every other column, so they are copies of one row."
      } else if (found$kind == "differ") {
        "All of these rows name that file, and they differ in {.field {differ}}, so they are not copies of one row."
      } else {
        "Give each row its own {.field table_id} in {.file {source}}, then read the package again."
      },
      "!" = if (found$kind == "differ") {
        "{.pkg metasalmon} 0.6.3 and the releases before it left a package like this after they lost a data file: two tables had one id, and the file of one of them is gone. Compare the package with a backup before you delete a row."
      } else if (found$kind == "copies") {
        # The same sentence as the writer has, before the advice to delete.
        "{.pkg metasalmon} 0.6.3 or an earlier release can leave equal rows like these after it lost a data file, so compare the package with a backup before you delete a row."
      },
      "i" = if (found$kind == "differ") {
        "Then keep one row for {.file {held}} in {.file {source}}, give each other table a {.field table_id} and a {.field file_name} of its own, and read the package again."
      } else if (found$kind == "copies") {
        "Keep one of them in {.file {source}}, and delete the rest."
      }
    ))
  }
  invisible(repeated)
}

# What the rows of the table metadata with one `table_id` are to each other
# (B-538). The writer and the reader ask this one rule, so that they do not
# give opposite advice for one package. `rows` is those rows, and `files` is
# the file that each of them names, in one spelling for one file, or NA where
# a row names none.
#
#   "files":   the rows name two files or more. One table has one file, so the
#              data of a row is left out, or would be lost.
#   "unnamed": the rows name one file at most, and a row names none.
#   "copies":  the rows name one file, and are equal in every other column.
#              One of them can go. Release 0.6.3 left this too after it lost
#              a data file, where the copied row had only another `file_name`,
#              so the text for it names a backup as well.
#   "differ":  the rows name one file, and differ in `columns`. So they are the
#              rows of two tables. Release 0.6.3 left exactly this after it
#              lost a data file: it wrote the rows of the later table to the
#              file of the earlier one, gave that file to both rows, and
#              removed the other file. A row is not to be deleted on that.
#
# The `table_id` is not compared, because the caller has put the rows together
# by it, and nor is the `file_name`, because `files` stands for it.
.ms_rows_of_one_id <- function(rows, files) {
  named <- !is.na(files)
  if (length(unique(files[named])) > 1L) {
    return(list(kind = "files", columns = character()))
  }
  if (!all(named)) {
    return(list(kind = "unnamed", columns = character()))
  }
  others <- setdiff(names(rows), c("table_id", "file_name"))
  differ <- vapply(others, function(column) {
    # A missing value and an empty text are one empty cell in `tables.csv`.
    cells <- as.character(rows[[column]])
    cells[is.na(cells)] <- ""
    length(unique(cells)) > 1L
  }, logical(1))
  list(kind = if (any(differ)) "differ" else "copies", columns = others[differ])
}

.ms_collect_review_iri_issues <- function(df, source_name) {
  if (!is.data.frame(df) || nrow(df) == 0) {
    return(tibble::tibble())
  }

  iri_cols <- grep("_iri$", names(df), value = TRUE)
  if (length(iri_cols) == 0) {
    return(tibble::tibble())
  }

  issues <- purrr::map_dfr(iri_cols, function(field) {
    vals <- as.character(df[[field]])
    rows <- which(.ms_is_review_iri(vals))
    if (length(rows) == 0) {
      return(tibble::tibble())
    }
    tibble::tibble(
      message = sprintf(
        "%s row %s field %s still contains a REVIEW-prefixed IRI (%s). Remove the REVIEW prefix only after final manual validation.",
        source_name,
        rows,
        field,
        vals[rows]
      )
    )
  })

  issues
}

# The strict package gate follows the REVIEW-marker collector's *_iri sweep.
# The historical table caller excludes method/protocol placements because
# their unconditional check already owns malformed values. Dataset and codes
# callers state their own placement exclusions, keeping one issue per bad
# cell. A blank or recognized marker stays with its existing reporting path.
.ms_collect_malformed_table_iri_issues <- function(
    df, source_name, excluded_fields = c("method_iri", "protocol_iri")) {
  if (!is.data.frame(df) || nrow(df) == 0) {
    return(tibble::tibble())
  }

  iri_cols <- setdiff(grep("_iri$", names(df), value = TRUE), excluded_fields)
  purrr::map_dfr(iri_cols, function(field) {
    vals <- as.character(df[[field]])
    # Exact empty values belong to existing missing-field checks. Parsed
    # whitespace-only text in an optional extension IRI is populated but
    # malformed and must not disappear through trimws().
    populated <- !is.na(vals) & vals != ""
    marker <- .ms_is_review_iri(vals)
    rows <- which(populated & !marker & !.ms_absolute_iri_shape(vals))
    if (length(rows) == 0) {
      return(tibble::tibble())
    }
    tibble::tibble(
      message = sprintf(
        "%s row %s field %s is not an absolute IRI.",
        source_name, rows, field
      )
    )
  })
}

.ms_validation_row_context <- function(df, row, id_fields = character()) {
  id_fields <- intersect(id_fields, names(df))
  if (length(id_fields) == 0) {
    return(sprintf("row %s", row))
  }

  bits <- vapply(id_fields, function(field) {
    value <- .ms_scalar_text(df[[field]][[row]])
    if (!nzchar(value)) {
      return("")
    }
    sprintf("%s=%s", field, value)
  }, character(1))
  bits <- bits[nzchar(bits)]

  if (length(bits) == 0) {
    return(sprintf("row %s", row))
  }

  sprintf("row %s (%s)", row, paste(bits, collapse = ", "))
}

.ms_collect_review_placeholder_issues <- function(df, source_name, id_fields = character()) {
  if (!is.data.frame(df) || nrow(df) == 0) {
    return(tibble::tibble())
  }

  fields <- names(df)
  if (length(fields) == 0) {
    return(tibble::tibble())
  }

  purrr::map_dfr(fields, function(field) {
    vals <- as.character(df[[field]])
    rows <- which(!is.na(vals) & vapply(vals, .ms_is_review_placeholder, logical(1)))
    if (length(rows) == 0) {
      return(tibble::tibble())
    }

    tibble::tibble(
      message = vapply(rows, function(row) {
        sprintf(
          "%s %s field %s still contains an unresolved review placeholder (%s). Replace it before final validation.",
          source_name,
          .ms_validation_row_context(df, row, id_fields = id_fields),
          field,
          vals[[row]]
        )
      }, character(1))
    )
  })
}

.ms_collect_missing_table_observation_unit_iri_issues <- function(table_meta, source_name = "metadata/tables.csv") {
  if (!is.data.frame(table_meta) || nrow(table_meta) == 0) {
    return(tibble::tibble())
  }

  # A tables.csv without the column is blank in every row, the rule
  # `.ms_collect_blank_required_metadata_fields()` applies to the
  # schema-required fields: this used to return nothing for an absent column,
  # so strict validation refused a blank IRI and passed a file that never
  # declared the field (found making that rule one rule, Codex review of #111).
  vals <- if ("observation_unit_iri" %in% names(table_meta)) {
    as.character(table_meta$observation_unit_iri)
  } else {
    rep(NA_character_, nrow(table_meta))
  }
  rows <- which(is.na(vals) | !nzchar(trimws(vals)))
  if (length(rows) == 0) {
    return(tibble::tibble())
  }

  tibble::tibble(
    message = vapply(rows, function(row) {
      sprintf(
        "%s %s field observation_unit_iri is blank. Final validation requires a resolved table observation-unit IRI.",
        source_name,
        .ms_validation_row_context(table_meta, row, id_fields = c("table_id", "file_name"))
      )
    }, character(1))
  )
}

# sdp-0.3.0 moved methods and protocols onto tables.csv and dataset.csv, so
# those fields need the same absolute-IRI check the dictionary's IRI columns
# get. Without it a table could claim `methods/weir-count` and validate
# cleanly: the base schema accepts any string, and the observation-structure
# validator that does check IRI shape only runs when the optional structure
# sidecars exist.
.ms_collect_placement_iri_issues <- function(meta, source_name, id_fields,
                                             fields = c("method_iri", "protocol_iri")) {
  if (!is.data.frame(meta) || nrow(meta) == 0) {
    return(tibble::tibble())
  }
  present <- intersect(fields, names(meta))
  if (length(present) == 0) {
    return(tibble::tibble())
  }

  messages <- character()
  for (field in present) {
    vals <- as.character(meta[[field]])
    populated <- !is.na(vals) & nzchar(trimws(vals))
    # The marker collector owns every spelling it currently recognizes. Keep
    # this exclusion aligned so a placement is not reported once as a marker
    # and again as a malformed IRI.
    invalid <- which(
      populated &
        !.ms_is_review_iri(vals) &
        !.ms_sdp_extension_is_absolute_iri(vals)
    )
    for (row in invalid) {
      messages <- c(messages, sprintf(
        "%s %s field %s is not an absolute IRI: '%s'.",
        source_name,
        .ms_validation_row_context(meta, row, id_fields = id_fields),
        field,
        trimws(vals[[row]])
      ))
    }
  }
  if (length(messages) == 0) {
    return(tibble::tibble())
  }
  tibble::tibble(message = messages)
}

# The four metadata frames a loaded package carries, keyed by schema file
# name, with the issue category, the source name validation messages use, and
# the fields that identify a row in that file. One spelling, shared by the #49
# collectors, so a message and its issue row cannot name different files.
.ms_package_metadata_frames <- function(pkg) {
  list(
    "dataset.csv" = list(
      frame = pkg$dataset, issue_type = "dataset",
      source = "metadata/dataset.csv", id_fields = "dataset_id"
    ),
    "tables.csv" = list(
      frame = pkg$tables, issue_type = "tables",
      source = "metadata/tables.csv", id_fields = c("table_id", "file_name")
    ),
    "column_dictionary.csv" = list(
      frame = pkg$dictionary, issue_type = "dictionary",
      source = "metadata/column_dictionary.csv", id_fields = c("table_id", "column_name")
    ),
    "codes.csv" = list(
      frame = pkg$codes, issue_type = "codes",
      source = "metadata/codes.csv", id_fields = c("table_id", "column_name", "code_value")
    )
  )
}

# Rows whose schema-required fields are blank (#49). `keys = TRUE` scans the
# fields that address a row (`.ms_metadata_key_fields()`); `FALSE` scans the
# other `constraints.required` fields -- the same set `review_metadata()`
# reports, read from the same schema parse, so the two cannot disagree about
# which fields block. Blank means NA or whitespace: a `MISSING ...:`
# placeholder is not blank and has its own collector, so no field is reported
# twice. Rows come back in schema order, then file order; nothing here sorts.
.ms_collect_blank_required_metadata_fields <- function(pkg, keys = FALSE) {
  found <- list()
  frames <- .ms_package_metadata_frames(pkg)
  for (file_name in names(frames)) {
    spec <- frames[[file_name]]
    df <- spec$frame
    if (!is.data.frame(df) || nrow(df) == 0L) {
      next
    }
    row_text <- function(field, row) {
      if (!field %in% names(df)) {
        return(NA_character_)
      }
      text <- .ms_scalar_text(df[[field]][[row]])
      if (nzchar(text)) text else NA_character_
    }
    key_fields <- .ms_metadata_key_fields(file_name)
    required <- .ms_schema_required_metadata_fields(file_name)
    fields <- if (isTRUE(keys)) {
      intersect(required, key_fields)
    } else {
      setdiff(required, key_fields)
    }
    for (field in fields) {
      # A column the file does not have is blank in every row. The canonical
      # reader adds a missing column as NA for the dictionary and codes
      # (`.ms_align_cols()`) and reads dataset.csv and tables.csv as written,
      # so scanning `intersect(fields, names(df))` reported an absent required
      # column in two files and passed it in the other two (Codex review of
      # #111). One rule for all four, and the same rule `review_metadata()`
      # applies by aligning each frame before it scans.
      vals <- if (field %in% names(df)) {
        as.character(df[[field]])
      } else {
        rep(NA_character_, nrow(df))
      }
      for (row in which(is.na(vals) | !nzchar(trimws(vals)))) {
        found[[length(found) + 1L]] <- tibble::tibble(
          file = file_name,
          issue_type = spec$issue_type,
          field = field,
          table_id = row_text("table_id", row),
          column_name = row_text("column_name", row),
          message = sprintf(
            "%s %s field %s is required by the SDP schema and blank. %s",
            spec$source,
            .ms_validation_row_context(df, row, id_fields = spec$id_fields),
            field,
            if (isTRUE(keys)) {
              "A row without its key cannot be addressed."
            } else {
              "Fill it before final validation."
            }
          )
        )
      }
    }
  }
  if (length(found) == 0L) {
    return(tibble::tibble(
      file = character(), issue_type = character(), field = character(),
      table_id = character(), column_name = character(), message = character()
    ))
  }
  dplyr::bind_rows(found)
}

# The optional artifacts under metadata/semantic/: SSSOM mapping sets and
# ordered measurement decompositions. Each has had its own validator since it
# shipped, and until #49 only the KNB publication and archive paths called
# them -- the end-to-end validator reported success over a manifest whose
# SHA-256 no longer matched its bytes. Presence is detected as those two paths
# detect it, by the managed file names and never by scanning the directory,
# so an editor backup or an unapproved draft there stays local and unread. A
# dangling symlink counts as present, as it does for observation structures:
# a package that points at an artifact it cannot read is refused, not passed.
.ms_validate_optional_sdp_semantic_artifacts <- function(path) {
  present <- function(relative) {
    candidate <- file.path(path, relative)
    file.exists(candidate) || .ms_sdp_extension_is_symlink(candidate)
  }
  if (present("metadata/semantic/mapping-sets.json")) {
    validate_sdp_sssom(path)
  }
  if (present(.ms_sdp_decomposition_manifest_path) ||
      present(.ms_sdp_decomposition_csv_path)) {
    validate_sdp_measurement_decompositions(path)
  }
  invisible(TRUE)
}

#' Validate a Salmon Data Package end to end
#'
#' Reads a package from disk and checks, in order: that `dataset.csv`,
#' `tables.csv`, `column_dictionary.csv` and `codes.csv` stay aligned with each
#' other and with the data files, and that no schema-required key field is
#' blank; that a declared primary key identifies each row and that a column
#' the dictionary declares `required` has no missing values; that coded values
#' appear in `codes.csv` when present; that the optional observation-structure,
#' SSSOM mapping-set and measurement-decomposition artifacts validate when
#' present; and then runs [validate_dictionary()] plus [validate_semantics()].
#' It checks every rule the Salmon Data Package specification declares in
#' `sdp.rules.yaml`, and an error from one names the rule's id, in its message
#' or in its `sdp_rule_ids` field.
#' Under `require_iris = TRUE` it additionally refuses `REVIEW:` markers,
#' unresolved `MISSING ...:` placeholders, blank schema-required metadata
#' fields, blank table `observation_unit_iri` values (a column a metadata
#' file does not have counts as blank in every row) and an `smn` or `gcdfo`
#' IRI that names no term; in the default mode those are reported as
#' warnings. This is the pre-flight check before sharing a package-first
#' submission.
#'
#' @section Rules that read a published vocabulary:
#' A table's `method_iri`, and the `term_iri` of each code in a
#' `sosa:usedProcedure` column, must reach a resource typed `sosa:Procedure` by
#' zero or more `skos:broader` steps in the published `smn` or `gcdfo`
#' vocabulary. A `protocol_iri` in either vocabulary must do the same, and a
#' `statistical_modifier_iri` in either must reach an
#' `iop:StatisticalModifier`. Validation reads those vocabularies from w3id.org,
#' once per session and only when a package names such a term. If one cannot be
#' read, the next validation tries again; an address that does not answer is
#' given ten seconds.
#'
#' An IRI its vocabulary does not declare, and one that reaches nothing of the
#' right type, are errors. An IRI that could not be checked, because its
#' vocabulary could not be read or is neither of the two, is a warning, and an
#' error under `require_iris = TRUE`. The exception is a `protocol_iri` or a
#' `statistical_modifier_iri` outside the two: it is reported as not checked and
#' accepted in both modes.
#'
#' A `method_iri` value in `column_dictionary.csv`, where sdp-0.2.0 recorded a
#' method, is an error: nothing reads it there. [migrate_sdp_methods()] moves it.
#'
#' @section Terms that smn and gcdfo do not have:
#' `https://w3id.org/smn/<name>` and `https://w3id.org/gcdfo/salmon#<name>`
#' answer for any name, so an address that answers does not show that a term
#' exists. Validation therefore compares every selected semantic IRI of the
#' package with a list of the terms of the two vocabularies that metasalmon
#' ships, and makes no request to do it. The IRIs are the ones
#' [verify_sdp_semantic_iris()] requests: the `*_iri` fields of the metadata
#' CSVs, the accepted rows of the reviewed-selections ledger and the IRIs of
#' the reviewed SSSOM mapping sets. A short name (CURIE) in a mapping set, such
#' as `smn:Stock`, is compared too, although [verify_sdp_semantic_iris()] does
#' not request it. Validation reads it as the address that the `curie_map` of
#' its set, or a built-in prefix of SSSOM, gives it, and the message shows
#' both.
#'
#' An `smn` or `gcdfo` IRI that names no term in the list is a warning, and an
#' error under `require_iris = TRUE`. The message names the cell, the IRI and
#' the version of the vocabulary that the list was built from. Another
#' spelling of a real term is treated the same, such as `http://` for
#' `https://`, another letter case, `gcdfo#ConservationUnit` for
#' `gcdfo/salmon#ConservationUnit` or the CURIE `smn:Stock` in a metadata CSV,
#' and its message gives the exact IRI to write. A term that its vocabulary has
#' deprecated or removed is a warning in both modes, because it was a term when
#' the package was written.
#'
#' Where the `curie_map` of a mapping set gives a prefix another spelling of
#' the address of a vocabulary's terms, such as `http://w3id.org/smn/`, or
#' that address without its last character, such as `https://w3id.org/smn`,
#' validation reports the prefix once, with the address to write, and not each
#' short name. That is a warning, and an error under `require_iris = TRUE`. A
#' `predicate_id` in the SKOS namespace that is not a property of SKOS, such as
#' `skos:totallySameMatch`, is a warning in both modes.
#'
#' The fields of the section above are the exception: a table's `method_iri`,
#' the `term_iri` of a code in a `sosa:usedProcedure` column, and a
#' `protocol_iri` or a `statistical_modifier_iri` in either vocabulary. The
#' published vocabulary decides those when it can be read, and an IRI that it
#' does not declare is an error in both modes, whether the term is invented or
#' retired. That message ends with what the list says: the version of the
#' list, that the term is retired, or the exact IRI to write.
#'
#' Not compared: the address of an ontology itself, of a version of it (three
#' numbers, such as `https://w3id.org/smn/0.0.5`) or of a path below its
#' namespace (such as `https://w3id.org/smn/modules/01-entity-systematics`),
#' and a row of an SSSOM mapping set with the `predicate_modifier` `Not`. The
#' reviewed-selections ledger and `metadata/semantic_vocabulary.csv` are not
#' compared when they cannot be read, and a warning says so.
#'
#' The list is a snapshot, and
#' `system.file("extdata", "shared-vocabulary-terms.json", package = "metasalmon")`
#' names the version of each vocabulary, the files it was built from and their
#' SHA-256 values. A term that a vocabulary gains later is refused until
#' metasalmon ships a new list. [find_terms()] reads both vocabularies as they
#' are published on the day, so it can offer such a term before the list has
#' it.
#'
#' @section Editing the metadata CSVs by hand:
#' `datapackage.json` repeats part of the CSV metadata. When the two disagree,
#' validation warns, and `require_iris = TRUE` refuses the package. The CSVs are
#' canonical: read the package with [read_salmon_datapackage()] and write it
#' back to the same path with [write_salmon_datapackage()] and
#' `overwrite = TRUE`. That keeps the declared observation structures and
#' every file the writer does not own.
#'
#' A field entry of `datapackage.json` can also have a key that the
#' specification does not permit there, such as `note`. Validation reports it
#' in the same way. The rewrite leaves out such a key, and also a `unit_label`
#' or a `column_role` that you added to the entry: the dictionary has both.
#'
#' @param path Character; directory containing the Salmon Data Package.
#' @param require_iris Logical; if `TRUE`, require non-empty semantic IRIs for
#'   measurement fields (`term_iri`, `property_iri`, `entity_iri`, and
#'   `unit_iri`), and refuse a package that is not ready to publish.
#'
#' @return Invisibly returns a list with components:
#'   - `package`: loaded package list from [read_salmon_datapackage()].
#'   - `semantic_validation`: result from [validate_semantics()].
#'   - `issues`: package-structure issue tibble (empty when validation passes).
#' @export
#'
#' @examples
#' \donttest{
#' # `path` is explicit: without it `create_sdp()` writes `<dataset_id>-sdp/`
#' # into the working directory, which an example must never do.
#' pkg_path <- create_sdp(
#'   mtcars,
#'   path = file.path(tempdir(), "demo-1-sdp"),
#'   dataset_id = "demo-1",
#'   table_id = "counts",
#'   overwrite = TRUE
#' )
#' validate_salmon_datapackage(pkg_path, require_iris = FALSE)
#' }
validate_salmon_datapackage <- function(path, require_iris = FALSE) {
  pkg <- read_salmon_datapackage(path)
  .ms_report_unchecked_sdp_rules(require_iris)

  .ms_validate_dataset_id_alignment(
    pkg$dataset,
    pkg$tables,
    pkg$dictionary,
    pkg$codes
  )

  issues <- .ms_collect_package_validation_issues(pkg, path = path, require_iris = require_iris)
  if (nrow(issues) > 0) {
    .ms_abort_package_validation_issues(issues)
  }

  # SDP procedure and observation-structure resources are optional. Their
  # absence preserves the historic validation path; when present, validate the
  # canonical files and their data-level bindings before semantic checks.
  structures <- .ms_validate_optional_sdp_observation_metadata(path)
  .ms_validate_optional_sdp_semantic_artifacts(path)

  final_review_issues <- if (isTRUE(require_iris)) {
    dplyr::bind_rows(
      .ms_collect_review_placeholder_issues(pkg$dataset, "metadata/dataset.csv", id_fields = "dataset_id"),
      .ms_collect_review_placeholder_issues(pkg$tables, "metadata/tables.csv", id_fields = c("table_id", "file_name")),
      .ms_collect_missing_table_observation_unit_iri_issues(pkg$tables),
      .ms_collect_malformed_table_iri_issues(pkg$tables, "metadata/tables.csv"),
      # B177 also sweeps dataset/codes for markers. Q63-excluded spellings
      # must therefore reach the same absolute-IRI owner in those files.
      # Dataset protocol has an unconditional placement owner; codes has none.
      .ms_collect_malformed_table_iri_issues(
        pkg$dataset, "metadata/dataset.csv", excluded_fields = "protocol_iri"
      ),
      .ms_collect_malformed_table_iri_issues(
        pkg$codes, "metadata/codes.csv", excluded_fields = character()
      ),
      .ms_collect_review_placeholder_issues(pkg$dictionary, "metadata/column_dictionary.csv", id_fields = c("table_id", "column_name")),
      .ms_collect_review_placeholder_issues(pkg$codes, "metadata/codes.csv", id_fields = c("table_id", "column_name", "code_value")),
      # #49: a blank schema-required field is the placeholder state minus the
      # marker, so it is refused here and only here; keys are structural above.
      .ms_collect_blank_required_metadata_fields(pkg)["message"]
    )
  } else {
    tibble::tibble()
  }

  dict <- validate_dictionary(pkg$dictionary, require_iris = require_iris)
  semantic_validation <- validate_semantics(dict, require_iris = require_iris)
  # The dictionary validator has its own fixed IRI-field sweep. The other
  # three metadata files use the same *_iri sweep as the EDH rebuild gate, so
  # a draft marker cannot pass strict validation in one path and fail in the
  # other. Keep these issues visible in non-strict validation as well.
  metadata_review_issues <- dplyr::bind_rows(
    .ms_collect_review_iri_issues(pkg$dataset, source_name = "metadata/dataset.csv"),
    .ms_collect_review_iri_issues(pkg$tables, source_name = "metadata/tables.csv"),
    .ms_collect_review_iri_issues(pkg$codes, source_name = "metadata/codes.csv")
  )
  if (nrow(metadata_review_issues) > 0) {
    semantic_validation$issues <- dplyr::bind_rows(semantic_validation$issues, metadata_review_issues)
  }
  rule_findings <- dplyr::bind_rows(
    tibble::tibble(
      message = character(), level = character(), outcome = character(),
      sdp_rule_id = character()
    ),
    .ms_run_sdp_rule_checks("metadata", list(
      package = pkg,
      path = path,
      components = structures$components,
      reader = .ms_vocabulary_reader()
    ))
  )
  # Unconditional: a method or protocol placement that is not an absolute IRI
  # is malformed in every validation mode, not only under `require_iris`. It is
  # reported with the semantic issues, which the result returns.
  malformed <- rule_findings$outcome == "malformed"
  placement_issues <- rule_findings[malformed, c("message", "sdp_rule_id")]
  rule_findings <- rule_findings[!malformed, , drop = FALSE]
  if (nrow(placement_issues) > 0) {
    semantic_validation$issues <- dplyr::bind_rows(
      semantic_validation$issues, placement_issues["message"]
    )
  }

  # An smn or gcdfo IRI that names no term (hub item B-461). The term list that
  # ships with the package answers, so this makes no request. It is reported
  # with the semantic issues in every mode, as a REVIEW: marker is, and strict
  # validation refuses it. A retired term is reported and not refused HERE. In
  # a field that a rule above holds to the published vocabulary (a method, a
  # protocol, a statistical modifier, the code of a procedure column), a term
  # that the vocabulary no longer declares is already in `rule_findings` as
  # absent, refused in every mode, with what the list says at the end of its
  # message; `.ms_shared_term_findings()` does not report that cell again.
  term_findings <- .ms_shared_term_findings(path, pkg, rule_findings)
  semantic_validation$issues <- dplyr::bind_rows(
    semantic_validation$issues, term_findings["message"]
  )

  if (isTRUE(require_iris)) {
    # A malformed placement IRI is worse than an unreviewed one: strict
    # validation must block it, exactly as it blocks a REVIEW: marker.
    refused <- rule_findings$level != "warning"
    final_review_issues <- dplyr::bind_rows(
      final_review_issues,
      metadata_review_issues,
      placement_issues,
      rule_findings[refused, c("message", "sdp_rule_id")],
      term_findings[term_findings$level == "strict", "message"]
    )
  }
  .ms_report_sdp_rule_findings(rule_findings, require_iris)

  if (isTRUE(require_iris) && nrow(final_review_issues) > 0) {
    rule_ids <- .ms_issue_rule_ids(final_review_issues)
    preview <- utils::head(unique(final_review_issues$message), 10)
    abort_lines <- c(
      sprintf(
        "Final validation failed with %d unresolved review issue%s.",
        nrow(final_review_issues),
        ifelse(nrow(final_review_issues) == 1, "", "s")
      ),
      .ms_cli_bullets(preview, "x"),
      "i" = "Resolve placeholder metadata, blank schema-required fields, blank table IRIs, malformed metadata IRIs, any REVIEW-prefixed IRIs, every smn or gcdfo IRI that names no term, and every SDP rule finding before strict validation."
    )
    if (nrow(final_review_issues) > length(preview)) {
      abort_lines <- c(
        abort_lines,
        "i" = sprintf(
          "%d more unresolved review issue%s not shown.",
          nrow(final_review_issues) - length(preview),
          ifelse(nrow(final_review_issues) - length(preview) == 1, "", "s")
        )
      )
    }
    abort_lines <- c(
      abort_lines,
      .ms_cli_bullets(.ms_rule_hint(rule_ids), "i"),
      .ms_cli_bullets(.ms_rule_id_line(rule_ids), "i")
    )
    cli::cli_abort(abort_lines, sdp_rule_ids = rule_ids)
  }

  if (nrow(semantic_validation$issues) > 0) {
    preview <- utils::head(unique(semantic_validation$issues$message), 3)
    warn_lines <- c(
      sprintf(
        "Package structure is valid, but validate_semantics() reported %d semantic issue%s.",
        nrow(semantic_validation$issues),
        ifelse(nrow(semantic_validation$issues) == 1, "", "s")
      ),
      paste0("- ", .ms_cli_escape(preview))
    )
    if (nrow(semantic_validation$issues) > length(preview)) {
      warn_lines <- c(
        warn_lines,
        sprintf(
          "%d more semantic issue%s returned in the result.",
          nrow(semantic_validation$issues) - length(preview),
          ifelse(nrow(semantic_validation$issues) - length(preview) == 1, "", "s")
        )
      )
    }
    cli::cli_warn(paste(warn_lines, collapse = "\n"))
  }

  cli::cli_alert_success("Salmon Data Package validation passed")
  invisible(list(
    package = pkg,
    semantic_validation = semantic_validation,
    issues = issues
  ))
}

.ms_dataset_meta_cols <- function() {
  .ms_sdp_schema_field_names("dataset")
}

.ms_table_meta_cols <- function() {
  .ms_sdp_schema_field_names("tables")
}

.ms_dictionary_cols <- function() {
  .ms_sdp_schema_field_names("column_dictionary")
}

.ms_codes_cols <- function() {
  .ms_sdp_schema_field_names("codes")
}

.ms_align_cols <- function(df, cols) {
  if (is.null(df)) {
    return(NULL)
  }

  df <- tibble::as_tibble(df)
  # SDP metadata frames are text contracts. A caller-supplied Date column
  # otherwise reaches readr::write_csv() -- whose as.character.Date rendering
  # drops the year padding below 1000 -- and the EML calendarDate renderer
  # intact; the on-disk path was safe only because .ms_read_metadata_csv()
  # pins col_character (backlog #93 item 2). Date ONLY, by measurement:
  # readr's POSIXct output is already correct and coercing it would change
  # bytes. See .ms_iso_date_columns().
  df <- .ms_iso_date_columns(df)
  missing_cols <- setdiff(cols, names(df))
  for (col in missing_cols) {
    df[[col]] <- NA_character_
  }

  ordered_cols <- c(cols, setdiff(names(df), cols))
  df[, ordered_cols, drop = FALSE]
}

.ms_normalize_dataset_meta <- function(dataset_meta) {
  .ms_align_cols(dataset_meta, .ms_dataset_meta_cols())
}

.ms_normalize_table_meta <- function(table_meta) {
  .ms_align_cols(table_meta, .ms_table_meta_cols())
}

.ms_normalize_dictionary <- function(dict) {
  dict <- .ms_align_cols(dict, .ms_dictionary_cols())
  if (!"required" %in% names(dict)) {
    dict$required <- NA
  }
  dict
}

.ms_normalize_codes <- function(codes) {
  if (is.null(codes)) {
    return(NULL)
  }
  .ms_align_cols(codes, .ms_codes_cols())
}

# Shared engine for the legacy NuSEDS code-term prefills. A codes.csv row gets
# its term_iri filled from `crosswalk` when (a) its column's name -- or its
# dictionary name/label/description -- contains every word in
# `required_words`, (b) the row has no explicit term_iri, and (c) the code
# value has a crosswalk row with a non-missing ontology term. Explicit values
# always win; crosswalk rows that map to NA (recorded non-mappings, e.g.
# "NO SURVEY THIS YEAR") never fill anything.
.ms_prefill_legacy_code_terms <- function(codes, dict, required_words, crosswalk) {
  codes <- .ms_normalize_codes(codes)
  if (is.null(codes) || nrow(codes) == 0) {
    return(codes)
  }

  normalize_text <- function(x) {
    out <- trimws(as.character(x))
    out[is.na(out) | !nzchar(out)] <- NA_character_
    tolower(out)
  }
  expand_gcdfo_term <- function(x) {
    out <- trimws(as.character(x))
    out[is.na(out) | !nzchar(out)] <- NA_character_
    is_curie <- !is.na(out) & grepl("^gcdfo:", out)
    out[is_curie] <- sub("^gcdfo:", "https://w3id.org/gcdfo/salmon#", out[is_curie])
    out
  }
  column_flag <- function(column_name, column_label = NULL, column_description = NULL) {
    column_name <- if (is.null(column_name)) "" else dplyr::coalesce(as.character(column_name), "")
    column_label <- if (is.null(column_label)) rep("", length(column_name)) else dplyr::coalesce(as.character(column_label), "")
    column_description <- if (is.null(column_description)) rep("", length(column_name)) else dplyr::coalesce(as.character(column_description), "")
    text <- normalize_text(gsub("[^[:alnum:]]+", " ", paste(column_name, column_label, column_description)))
    flags <- !is.na(text)
    for (word in required_words) {
      flags <- flags & grepl(paste0("\\b", word, "\\b"), text, perl = TRUE)
    }
    flags
  }

  target_rows <- column_flag(codes$column_name)
  if (!is.null(dict) && nrow(dict) > 0) {
    dict <- .ms_normalize_dictionary(dict)
    dict_flags <- column_flag(dict$column_name, dict$column_label, dict$column_description)
    dict_keys <- paste(
      dplyr::coalesce(as.character(dict$dataset_id), ""),
      dplyr::coalesce(as.character(dict$table_id), ""),
      dplyr::coalesce(as.character(dict$column_name), ""),
      sep = "\r"
    )
    flag_lookup <- stats::setNames(dict_flags, dict_keys)
    code_keys <- paste(
      dplyr::coalesce(as.character(codes$dataset_id), ""),
      dplyr::coalesce(as.character(codes$table_id), ""),
      dplyr::coalesce(as.character(codes$column_name), ""),
      sep = "\r"
    )
    lookup_flags <- unname(flag_lookup[code_keys])
    lookup_flags[is.na(lookup_flags)] <- FALSE
    target_rows <- target_rows | lookup_flags
  }

  crosswalk_lookup <- stats::setNames(
    expand_gcdfo_term(crosswalk$ontology_term),
    normalize_text(crosswalk$nuseds_value)
  )
  mapped_terms <- unname(crosswalk_lookup[normalize_text(codes$code_value)])
  existing_terms <- trimws(as.character(codes$term_iri))
  missing_terms <- is.na(existing_terms) | !nzchar(existing_terms)
  fill_rows <- target_rows & missing_terms & !is.na(mapped_terms) & nzchar(mapped_terms)

  if (any(fill_rows)) {
    codes$term_iri[fill_rows] <- mapped_terms[fill_rows]
  }

  codes
}

.ms_prefill_legacy_estimate_method_code_terms <- function(codes, dict = NULL) {
  .ms_prefill_legacy_code_terms(
    codes,
    dict,
    required_words = c("estimate", "method"),
    crosswalk = nuseds_estimate_method_crosswalk()
  )
}

.ms_prefill_legacy_estimate_classification_code_terms <- function(codes, dict = NULL) {
  .ms_prefill_legacy_code_terms(
    codes,
    dict,
    required_words = c("estimate", "classification"),
    crosswalk = nuseds_estimate_classification_crosswalk()
  )
}

# "enumeration" alone, not c("enumeration", "method"): NuSEDS names the column
# ENUMERATION_METHODS (plural), and the engine's \bword\b test would never
# match "methods" with the singular. The single word is specific enough --
# crosswalk keys ("Fence", "Bank Walk", ...) gate what actually fills.
.ms_prefill_legacy_enumeration_method_code_terms <- function(codes, dict = NULL) {
  .ms_prefill_legacy_code_terms(
    codes,
    dict,
    required_words = "enumeration",
    crosswalk = nuseds_enumeration_method_crosswalk()
  )
}

.ms_parse_logical <- function(x) {
  if (is.logical(x)) {
    return(x)
  }

  values <- trimws(as.character(x))
  out <- rep(NA, length(values))
  out[toupper(values) == "TRUE"] <- TRUE
  out[toupper(values) == "FALSE"] <- FALSE
  as.logical(out)
}

.ms_dictionary_from_input <- function(dict, normalize = TRUE) {
  if (inherits(dict, "data.frame")) {
    dict <- tibble::as_tibble(dict)
    if (isTRUE(normalize)) {
      dict <- .ms_normalize_dictionary(dict)
      if ("required" %in% names(dict)) {
        dict$required <- .ms_parse_logical(dict$required)
      }
    }
    return(dict)
  }

  if (is.character(dict) && length(dict) == 1 && !is.na(dict) && nzchar(trimws(dict))) {
    dict_path <- trimws(dict)

    if (dir.exists(dict_path)) {
      located <- .ms_locate_metadata_file(dict_path, "column_dictionary.csv")
      if (is.na(located)) {
        cli::cli_abort(
          "Directory {.path {dict_path}} does not contain {.file column_dictionary.csv}."
        )
      }
      dict_path <- located
    } else if (!file.exists(dict_path)) {
      cli::cli_abort(
        "{.arg dict} must be a data frame, package directory, or path to {.file column_dictionary.csv}."
      )
    }

    dict <- .ms_read_metadata_csv(dict_path)
    if (isTRUE(normalize)) {
      dict <- .ms_normalize_dictionary(dict)
      if ("required" %in% names(dict)) {
        dict$required <- .ms_parse_logical(dict$required)
      }
    }
    return(dict)
  }

  cli::cli_abort(
    "{.arg dict} must be a data frame, package directory, or path to {.file column_dictionary.csv}."
  )
}

.ms_validate_dataset_id_alignment <- function(dataset_meta, table_meta, dict, codes = NULL) {
  dataset_id <- dataset_meta$dataset_id[1]
  # A blank root id has nothing to align against. Comparing the other files'
  # ids with an NA root made `all()` return NA and this check die with
  # "missing value where TRUE/FALSE needed" before
  # `.ms_collect_blank_required_metadata_fields(keys = TRUE)` could name the
  # blank key (Codex review of #111). It stands aside here so that structural
  # issue is the diagnostic the user sees; an absent `dataset_id` column
  # (NULL) is the same case.
  if (is.null(dataset_id) || is.na(dataset_id) || !nzchar(trimws(dataset_id))) {
    return(invisible(NULL))
  }

  check_ids <- function(values, source_name) {
    values <- unique(values[!is.na(values) & values != ""])
    if (length(values) == 0) {
      return(invisible(NULL))
    }
    if (!all(values == dataset_id)) {
      cli::cli_abort(
        "{.arg {source_name}} contains dataset_id values that do not match {.field dataset_meta$dataset_id}."
      )
    }
    invisible(NULL)
  }

  check_ids(table_meta$dataset_id, "table_meta")
  check_ids(dict$dataset_id, "dict")
  if (!is.null(codes)) {
    check_ids(codes$dataset_id, "codes")
  }

  invisible(NULL)
}

.ms_collect_package_validation_issues <- function(pkg, path = NULL, require_iris = FALSE) {
  issues <- list()

  add_issue <- function(issue_type, message, table_id = NA_character_, column_name = NA_character_, value = NA_character_) {
    issues[[length(issues) + 1]] <<- tibble::tibble(
      issue_type = issue_type,
      table_id = table_id,
      column_name = column_name,
      value = value,
      message = message
    )
    invisible(NULL)
  }

  trimmed_unique <- function(x) {
    x <- trimws(as.character(x))
    x <- unique(x[!is.na(x) & nzchar(x)])
    x
  }

  # The `trimmed_unique()` tail, for values already canonicalized by type.
  drop_blank <- function(x) {
    unique(x[!is.na(x) & nzchar(x)])
  }

  if (nrow(pkg$dataset) != 1) {
    add_issue(
      "dataset",
      sprintf("dataset.csv should contain exactly one row; found %s.", nrow(pkg$dataset))
    )
  }
  if (nrow(pkg$tables) == 0) {
    add_issue("tables", "No rows found in tables.csv.")
  }

  # Tidy check 3: surface `MISSING METADATA:` markers in the *default* mode.
  #
  # `.ms_collect_review_placeholder_issues()` already reports these as errors
  # under `require_iris = TRUE`, so this adds only the missing half — an
  # ordinary `validate_salmon_datapackage()` call previously returned zero
  # issues and said nothing, letting a package look clean while stating in its
  # own metadata that its metadata is missing. No issue is raised here; the
  # strict path stays the single error channel.
  if (!isTRUE(require_iris)) {
    placeholder_fields <- .ms_collect_unresolved_placeholders(pkg)
    if (length(placeholder_fields) > 0L) {
      cli::cli_warn(c(
        "{length(placeholder_fields)} metadata field{?s} still hold{?s/} a placeholder.",
        "x" = paste(utils::head(.ms_cli_escape(placeholder_fields), 6L), collapse = ", "),
        "i" = "Replace them before publication; {.code require_iris = TRUE} reports these as errors."
      ))
    }
  }
  # #49: schema-required metadata fields. A blank *key* field is structural in
  # every mode -- the row cannot be addressed, and the per-table loop below
  # skipped a tables.csv row with no `table_id` rather than naming it. A blank
  # *non-key* required field is the same state as a `MISSING ...:` placeholder
  # minus the marker, so it takes the placeholder channel above: a warning
  # here, an error under `require_iris = TRUE`, and a freshly created package
  # stays valid until the user asks for the strict answer.
  blank_keys <- .ms_collect_blank_required_metadata_fields(pkg, keys = TRUE)
  for (row in seq_len(nrow(blank_keys))) {
    add_issue(
      blank_keys$issue_type[[row]],
      blank_keys$message[[row]],
      table_id = blank_keys$table_id[[row]],
      column_name = blank_keys$column_name[[row]]
    )
  }
  if (!isTRUE(require_iris)) {
    blank_required <- .ms_collect_blank_required_metadata_fields(pkg)
    if (nrow(blank_required) > 0L) {
      field_refs <- sort(
        unique(paste0(blank_required$file, "$", blank_required$field)),
        method = "radix"
      )
      cli::cli_warn(c(
        "{nrow(blank_required)} schema-required metadata field{?s} {?is/are} blank.",
        "x" = paste(utils::head(.ms_cli_escape(field_refs), 6L), collapse = ", "),
        "i" = "Fill {cli::qty(nrow(blank_required))}{?it/them} before publication; {.code require_iris = TRUE} reports {?it/these} as {?an error/errors}."
      ))
    }
  }
  if (nrow(pkg$dictionary) == 0) {
    add_issue("dictionary", "No rows found in column_dictionary.csv.")
  }

  dup_tables <- unique(pkg$tables$table_id[duplicated(pkg$tables$table_id)])
  dup_tables <- dup_tables[!is.na(dup_tables) & nzchar(trimws(dup_tables))]
  if (length(dup_tables) > 0) {
    add_issue(
      "tables",
      sprintf("Duplicate table_id values in tables.csv: %s.", paste(dup_tables, collapse = ", "))
    )
  }

  table_ids <- trimmed_unique(pkg$tables$table_id)
  dict_table_ids <- trimmed_unique(pkg$dictionary$table_id)
  extra_dict_tables <- setdiff(dict_table_ids, table_ids)
  if (length(extra_dict_tables) > 0) {
    add_issue(
      "dictionary",
      sprintf(
        "column_dictionary.csv references table_id values not present in tables.csv: %s.",
        paste(extra_dict_tables, collapse = ", ")
      )
    )
  }

  if (!is.null(pkg$codes) && nrow(pkg$codes) > 0) {
    code_table_ids <- trimmed_unique(pkg$codes$table_id)
    extra_code_tables <- setdiff(code_table_ids, table_ids)
    if (length(extra_code_tables) > 0) {
      add_issue(
        "codes",
        sprintf(
          "codes.csv references table_id values not present in tables.csv: %s.",
          paste(extra_code_tables, collapse = ", ")
        )
      )
    }
  }

  # The `sdp.rules.yaml` rules about the package's files. The checks below this
  # line are metasalmon's own, and skip a table those rules already refused.
  issues <- c(issues, list(.ms_run_sdp_rule_checks(
    "package", list(package = pkg, path = path)
  )))

  for (i in seq_len(nrow(pkg$tables))) {
    table_row <- pkg$tables[i, , drop = FALSE]
    table_id <- .ms_scalar_text(table_row$table_id)
    if (!table_id %in% names(pkg$resources)) {
      next
    }

    table_dict <- pkg$dictionary[pkg$dictionary$table_id == table_id, , drop = FALSE]
    dict_cols <- trimmed_unique(table_dict$column_name)
    if (length(dict_cols) == 0) {
      next
    }

    data_df <- pkg$resources[[table_id]]
    data_cols <- names(data_df)

    # Tidy check 1: a declared primary key must actually identify a row. The
    # field was declared in tables.csv and read by nothing that tested it, so a
    # table could claim a key and ship duplicates.
    table_row <- pkg$tables[pkg$tables$table_id == table_id, , drop = FALSE]
    if (nrow(table_row) == 1L && "primary_key" %in% names(table_row)) {
      key_cols <- trimws(strsplit(.ms_scalar_text(table_row$primary_key), "[,;|]")[[1]])
      key_cols <- key_cols[nzchar(key_cols)]
      present <- intersect(key_cols, data_cols)
      if (length(key_cols) > 0L && length(present) == length(key_cols)) {
        # A missing component is as fatal as a duplicate: the row has no
        # identity at all. Checked separately because `paste()` turns NA into
        # the string "NA", which is unlikely to collide and so would pass the
        # duplicate test while identifying nothing.
        missing_key <- vapply(
          data_df[present],
          function(column) any(is.na(column) | !nzchar(trimws(as.character(column)))),
          logical(1)
        )
        if (any(missing_key)) {
          add_issue(
            "tables",
            sprintf(
              "Table '%s' declares primary key '%s' but column%s %s contain%s missing values.",
              table_id,
              paste(key_cols, collapse = ", "),
              ifelse(sum(missing_key) == 1, "", "s"),
              paste(present[missing_key], collapse = ", "),
              ifelse(sum(missing_key) == 1, "s", "")
            ),
            table_id = table_id
          )
        }

        key_values <- do.call(paste, c(lapply(data_df[present], as.character), sep = "\r"))
        duplicated_keys <- unique(key_values[duplicated(key_values)])
        if (length(duplicated_keys) > 0L) {
          add_issue(
            "tables",
            sprintf(
              "Table '%s' declares primary key '%s' but %d row%s repeat%s it.",
              table_id,
              paste(key_cols, collapse = ", "),
              length(duplicated_keys),
              ifelse(length(duplicated_keys) == 1, "", "s"),
              ifelse(length(duplicated_keys) == 1, "s", "")
            ),
            table_id = table_id
          )
        }
      }
    }

    # Tidy check 2: column names that look like values. A warning, never an
    # issue -- the SDP accepts untidy data, it just stops implying it checked.
    wide_cols <- .ms_detect_wide_columns(data_cols)
    if (length(wide_cols) > 0L) {
      cli::cli_warn(c(
        "Table {.val {table_id}} may not be tidy: {length(wide_cols)} column name{?s} look{?s/} like data values.",
        "x" = paste(utils::head(.ms_cli_escape(wide_cols), 6L), collapse = ", "),
        "i" = "Tidy data puts each variable in a column and each observation in a row.",
        "i" = "Consider {.code tidyr::pivot_longer()} before packaging."
      ))
    }

    # Values that do not satisfy their declared `value_type`. The reader keeps
    # the raw token rather than NA-ing it, so the code-value check below still
    # sees the offending value; this reports the declaration mismatch itself.
    for (mismatch in attr(data_df, "ms_value_type_mismatches") %||% list()) {
      add_issue(
        "columns",
        sprintf(
          "Table '%s' column '%s' declares value_type '%s' but %d value%s did not satisfy it (%s): %s.",
          table_id,
          mismatch$column,
          mismatch$declared,
          mismatch$count,
          if (mismatch$count == 1) "" else "s",
          mismatch$reason,
          paste(mismatch$examples, collapse = ", ")
        ),
        table_id = table_id,
        column_name = mismatch$column,
        value = paste(mismatch$examples, collapse = ", ")
      )
    }

    # Tidy check 4 (#49): a column the dictionary declares `required` must not
    # ship missing values. The flag was inferred, written, parsed back to
    # logical and exported as Frictionless `constraints.required`, and read by
    # nothing that compared it to the data. Only columns present in the data
    # are checked; an absent one is already reported above. Blank means NA or
    # whitespace, exactly as the primary-key check reads it.
    required_flags <- if ("required" %in% names(table_dict)) {
      .ms_parse_logical(table_dict$required)
    } else {
      rep(NA, nrow(table_dict))
    }
    required_cols <- trimws(as.character(table_dict$column_name))[
      !is.na(required_flags) & required_flags
    ]
    for (column_name in intersect(unique(required_cols), data_cols)) {
      column <- data_df[[column_name]]
      missing_n <- sum(is.na(column) | !nzchar(trimws(as.character(column))))
      if (missing_n > 0L) {
        add_issue(
          "columns",
          sprintf(
            "Table '%s' column '%s' is declared required in column_dictionary.csv but %d row%s missing a value.",
            table_id,
            column_name,
            missing_n,
            ifelse(missing_n == 1, " is", "s are")
          ),
          table_id = table_id,
          column_name = column_name
        )
      }
    }

    primary_key <- .ms_scalar_text(table_row$primary_key)
    if (nzchar(primary_key)) {
      pk_cols <- trimws(unlist(strsplit(primary_key, ",", fixed = TRUE)))
      pk_cols <- pk_cols[nzchar(pk_cols)]
      missing_pk <- setdiff(pk_cols, data_cols)
      if (length(missing_pk) > 0) {
        add_issue(
          "primary_key",
          sprintf(
            "Table '%s' primary_key references columns not present in data: %s.",
            table_id,
            paste(missing_pk, collapse = ", ")
          ),
          table_id = table_id,
          column_name = paste(missing_pk, collapse = ", ")
        )
      }
    }

    if (!is.null(pkg$codes) && nrow(pkg$codes) > 0) {
      table_codes <- pkg$codes[pkg$codes$table_id == table_id, , drop = FALSE]
      code_columns <- trimmed_unique(table_codes$column_name)

      for (column_name in code_columns) {
        if (!column_name %in% dict_cols) {
          add_issue(
            "codes",
            sprintf(
              "codes.csv references table '%s' column '%s', but that column is not in column_dictionary.csv.",
              table_id,
              column_name
            ),
            table_id = table_id,
            column_name = column_name
          )
        }

        if (!column_name %in% data_cols) {
          add_issue(
            "codes",
            sprintf(
              "codes.csv references table '%s' column '%s', but that column is not present in data.",
              table_id,
              column_name
            ),
            table_id = table_id,
            column_name = column_name
          )
          next
        }

        # Canonicalize both sides through the declared type. The data column is
        # a parsed vector and `code_value` is always raw CSV text, so comparing
        # `as.character()` of each made a package fail against its own codes.
        column_value_type <- table_dict$value_type[
          match(column_name, trimws(as.character(table_dict$column_name)))
        ]
        raw_code_values <- table_codes$code_value[table_codes$column_name == column_name]
        # The data resource is fidelity-checked when it is read, but code values
        # are raw text that never passes through that path. Without the same
        # check, a code token carrying more precision than its declared type can
        # hold canonicalizes onto a different data value and the comparison
        # silently succeeds.
        code_outcome <- .ms_convert_declared_tokens(raw_code_values, column_value_type)
        if (!is.null(code_outcome$reason)) {
          add_issue(
            "codes",
            sprintf(
              "Table '%s' column '%s' declares value_type '%s' but %d codes.csv value%s did not satisfy it (%s): %s.",
              table_id,
              column_name,
              column_value_type,
              length(code_outcome$offenders),
              if (length(code_outcome$offenders) == 1) "" else "s",
              code_outcome$reason,
              paste(utils::head(unique(as.character(code_outcome$offenders)), 3L), collapse = ", ")
            ),
            table_id = table_id,
            column_name = column_name
          )
        }
        data_values <- drop_blank(
          .ms_canonical_value_tokens(data_df[[column_name]], column_value_type)
        )
        code_values <- drop_blank(
          .ms_canonical_value_tokens(raw_code_values, column_value_type)
        )
        missing_code_values <- setdiff(data_values, code_values)
        if (length(missing_code_values) > 0) {
          # The comparison is on the value. The message shows the text that
          # the data file has for it, so that a search of the file finds it.
          missing_code_values <- .ms_file_number_texts(
            missing_code_values,
            path = path,
            file_name = table_row$file_name,
            column_name = column_name,
            value_type = column_value_type
          )
          add_issue(
            "codes",
            sprintf(
              "Table '%s' column '%s' has data values not listed in codes.csv: %s.",
              table_id,
              column_name,
              paste(missing_code_values, collapse = ", ")
            ),
            table_id = table_id,
            column_name = column_name,
            value = paste(missing_code_values, collapse = ", ")
          )
        }
      }
    }
  }

  composite_hints <- .ms_collect_composite_hint_values(
    dataset_meta = pkg$dataset,
    table_meta = pkg$tables,
    datapackage_path = if (!is.null(path)) file.path(path, "datapackage.json") else NA_character_,
    hint_fields = c("route", "route_key", "upload_route", "data_level"),
    optional_hint_fields = "source_name"
  )

  if (.ms_values_indicate_composite_intent(composite_hints$value)) {
    wsp_signal <- .ms_detect_wsp_composite_signal(pkg$resources)
    if (!wsp_signal$any_populated) {
      hint_fields_detected <- paste(unique(composite_hints$field), collapse = ", ")
      hint_values_detected <- paste(unique(composite_hints$value), collapse = ", ")
      add_issue(
        "composite_intent",
        sprintf(
          "Explicit composite route intent detected in %s (%s), but no populated WSP composite signal columns were found in cu_timeseries. Populate at least one of: %s.",
          hint_fields_detected,
          hint_values_detected,
          paste(wsp_signal$required_columns, collapse = ", ")
        ),
        table_id = "cu_timeseries",
        column_name = paste(wsp_signal$required_columns, collapse = ", "),
        value = hint_values_detected
      )
    }
  }

  issues <- dplyr::bind_rows(issues)
  if (nrow(issues) == 0L) {
    return(tibble::tibble(
      issue_type = character(),
      table_id = character(),
      column_name = character(),
      value = character(),
      message = character()
    ))
  }

  issues
}

# The texts that the data file has for the numbers with the canonical keys
# `keys` (hub B-592). A file can write one number in more than one way:
# `1.4748000000000001` is the 17 digits of 1.4748, and the key of both is
# `1.4748`. Each text of the file is given, in the order of the file.
#
# The keys come back as they are where there is no file (a package in memory),
# where the column is no number column, and where the file does not have the
# column or cannot be read again. The file is read only for a message.
.ms_file_number_texts <- function(keys, path, file_name, column_name, value_type) {
  if (is.null(path) || length(file_name) != 1L || is.na(file_name) ||
      !isTRUE(value_type %in% c("integer", "number"))) {
    return(keys)
  }
  raw <- tryCatch(
    suppressWarnings(suppressMessages(.ms_read_resource_csv(
      file.path(path, .ms_read_path(path, file_name)),
      NULL
    ))),
    error = function(error) NULL
  )
  if (is.null(raw) || !column_name %in% names(raw)) {
    return(keys)
  }
  texts <- unique(trimws(raw[[column_name]]))
  texts <- texts[!is.na(texts) & nzchar(texts)]
  text_keys <- .ms_canonical_value_tokens(texts, value_type)
  # One pass over the texts of the file, and not one for each key: `split()`
  # keeps the order of the file within a key, and drops a text of no key.
  distinct <- unique(keys)
  group <- factor(match(text_keys, distinct), levels = seq_along(distinct))
  found <- unname(split(texts, group))[match(keys, distinct)]
  # A key with no text in the file is shown as it is.
  absent <- lengths(found) == 0L
  found[absent] <- as.list(keys[absent])
  unlist(found, use.names = FALSE)
}

.ms_abort_package_validation_issues <- function(issues) {
  preview_n <- min(10, nrow(issues))
  messages <- issues$message[seq_len(preview_n)]
  cli_lines <- c(
    sprintf(
      "Salmon Data Package validation failed with %d structural issue%s.",
      nrow(issues),
      ifelse(nrow(issues) == 1, "", "s")
    ),
    .ms_cli_bullets(messages, "x")
  )

  if (nrow(issues) > preview_n) {
    cli_lines <- c(
      cli_lines,
      "i" = sprintf(
        "%d more issue%s not shown.",
        nrow(issues) - preview_n,
        ifelse(nrow(issues) - preview_n == 1, "", "s")
      )
    )
  }
  rule_ids <- .ms_issue_rule_ids(issues)
  cli_lines <- c(cli_lines, .ms_cli_bullets(.ms_rule_id_line(rule_ids), "i"))

  cli::cli_abort(cli_lines, sdp_rule_ids = rule_ids)
}

# The one missing-value token, used by every canonical read and write.
#
# It exists as a function rather than a literal because the contract is only
# sound if both sides agree, and the two sides live in different files. readr's
# defaults do not agree with each other: it *writes* `NA` and *reads*
# `c("", "NA")`, so a value that is literally the string "NA" -- a real
# fisheries gear code -- was written indistinguishably from a missing value and
# read back as missing.
#
# The residual ambiguity is deliberate and unchanged from the metadata writers:
# an empty string and a missing value share the empty field. CSV cannot
# distinguish them without quoting conventions readers disagree about, and the
# dictionary already treats blank as absent.
.ms_csv_na_token <- function() {
  ""
}

# `valid_utf8 = FALSE` is for a file whose text only passes through: a review
# file, where a byte in a label or a reason may stay, and the `tables.csv` that
# a rewrite replaces. Elsewhere the text goes to `datapackage.json`, and JSON
# with a byte that is not UTF-8 is a file that no reader takes (B-543).
.ms_read_metadata_csv <- function(path, valid_utf8 = TRUE) {
  input <- .ms_csv_input(path)
  read <- function(...) {
    readr::read_csv(
      input,
      col_types = readr::cols(.default = readr::col_character()),
      na = .ms_csv_na_token(),
      show_col_types = FALSE,
      ...
    )
  }
  if (isTRUE(valid_utf8)) {
    # The column names first, as the file has them and with no row. readr cannot
    # repair a name that is not valid UTF-8, such as one that is there twice: it
    # stops with `input string 1 is invalid UTF-8`, after three warnings of base
    # R. Say which file and column before that.
    .ms_abort_invalid_utf8_file(read(name_repair = "minimal", n_max = 0), path)
  }
  rows <- read()
  if (isTRUE(valid_utf8)) {
    .ms_abort_invalid_utf8_file(rows, path)
  }
  rows
}

# The first text of `frame` that is not valid UTF-8, or NULL: a column name
# (`row` is 0), or else a cell. Text that R marks as latin1 is valid text.
.ms_first_invalid_utf8 <- function(frame) {
  invalid <- function(x) which(.ms_not_utf8(x))
  shown <- .ms_shown_part
  columns <- shown(names(frame))
  in_header <- invalid(names(frame))
  if (length(in_header) > 0L) {
    at <- in_header[[1L]]
    return(list(column = at, name = columns[[at]], row = 0L, text = columns[[at]]))
  }
  for (at in seq_along(frame)) {
    if (!is.character(frame[[at]]) && !is.factor(frame[[at]])) {
      next
    }
    rows <- invalid(frame[[at]])
    if (length(rows) > 0L) {
      return(list(
        column = at, name = columns[[at]], row = rows[[1L]],
        text = shown(frame[[at]][rows[[1L]]])
      ))
    }
  }
  NULL
}

# Whether each text has a byte that is not UTF-8. `validUTF8()` looks at the
# bytes only, and text in another encoding can be valid text: text that R
# marks as latin1, and text with no mark in a session whose encoding is not
# UTF-8 and has those bytes. Only the text whose bytes are not UTF-8 as they
# are is looked at again, so a column of a million values with no such text
# has one pass. A missing value is valid.
#
# `enc2utf8()` does not say this. In the C locale it writes a byte that the
# locale does not have as the four characters `<e8>`, which are valid.
.ms_not_utf8 <- function(x) {
  x <- as.character(x)
  not_utf8 <- !validUTF8(x)
  if (any(not_utf8)) {
    text <- x[not_utf8]
    marks <- Encoding(text)
    in_session <- marks == "unknown" & !isTRUE(l10n_info()[["UTF-8"]])
    valid <- marks == "latin1"
    valid[in_session] <- !is.na(iconv(text[in_session], "", "UTF-8"))
    not_utf8[not_utf8] <- !valid
  }
  not_utf8
}

# Text with `<e8>` for a byte that is no UTF-8, so that a message can show it:
# cli and `gsub()` stop on such a byte. `iconv()` lets some bytes pass that
# are not UTF-8, such as `f4 90 80 80`, and `substr()` stops on them. Such
# text gets the code of each of its bytes above 7f.
.ms_shown_text <- function(x) {
  shown <- iconv(enc2utf8(as.character(x)), "UTF-8", "UTF-8", sub = "byte")
  left <- !is.na(shown) & !validUTF8(shown)
  shown[left] <- iconv(shown[left], "latin1", "ASCII", sub = "byte")
  shown
}

# The part of each text that a message shows: 80 characters, from 40 before
# the first byte that is not UTF-8, so that a long cell shows that byte. A
# byte that is shown as its code is one character here. metasalmonpy shows
# the same part.
.ms_shown_part <- function(x) {
  vapply(.ms_shown_text(x), function(text) {
    if (is.na(text)) {
      return(text)
    }
    parts <- regmatches(text, gregexpr("(?s)<[0-9a-f]{2}>|.", text, perl = TRUE))[[1L]]
    code <- which(nchar(parts) == 4L)
    start <- if (length(code) > 0L) max(1L, code[[1L]] - 40L) else 1L
    paste(parts[seq(start, length.out = min(80L, length(parts) - start + 1L))], collapse = "")
  }, character(1), USE.NAMES = FALSE)
}

.ms_abort_invalid_utf8_file <- function(rows, path) {
  found <- .ms_first_invalid_utf8(rows)
  if (is.null(found)) {
    return(invisible(rows))
  }
  cli::cli_abort(
    c(
      "{.file {path}} has text that is not valid UTF-8, so it cannot be read.",
      "x" = if (found$row == 0L) {
        "The name of column {found$column} is {.val {found$text}}."
      } else {
        "Column {.field {found$name}}, row {found$row} below the header, has {.val {found$text}}."
      },
      "i" = "A byte that is not UTF-8 is shown as its code, such as {.code <e8>}. The file is probably in another encoding, such as Windows-1252.",
      "i" = "Save the file as UTF-8, then try again. In Excel, that is the file type {.emph CSV UTF-8 (Comma delimited)}."
    ),
    class = "metasalmon_invalid_utf8"
  )
}

# The same for a data file with such a byte in no cell that the reader takes
# (B-633): readr leaves out the text of a cell after a NUL byte.
.ms_abort_invalid_utf8_bytes <- function(path) {
  cli::cli_abort(
    c(
      "{.file {path}} has bytes that are not valid UTF-8, so it cannot be read.",
      "x" = "No cell of the table holds them. They are in a part of the file that the reader leaves out, such as the text of a cell after a NUL byte.",
      "i" = "The file is probably in another encoding, such as Windows-1252.",
      "i" = "Save the file as UTF-8, then try again. In Excel, that is the file type {.emph CSV UTF-8 (Comma delimited)}."
    ),
    class = "metasalmon_invalid_utf8"
  )
}

# Whether the bytes of the file at `file` are valid UTF-8. NA where the bytes
# do not say: the file is one that readr unpacks first, or it is too long for
# one vector. A NUL byte is valid UTF-8, and stringi says that it is not, so a
# file with one is tested with a line feed in its place.
.ms_file_is_utf8 <- function(file) {
  bytes <- .ms_plain_file_bytes(file)
  if (is.null(bytes)) {
    return(NA)
  }
  if (stringi::stri_enc_isutf8(list(bytes))) {
    return(TRUE)
  }
  bytes[bytes == as.raw(0x00)] <- as.raw(0x0a)
  stringi::stri_enc_isutf8(list(bytes))
}

# Stop for the first table of `tables`, a named list, that has text that is
# not UTF-8 in a column of text, in a factor or in a column name (B-633). The
# data files of a package are UTF-8, and readr writes the bytes as they are.
.ms_abort_invalid_utf8_tables <- function(tables) {
  if (!is.list(tables) || inherits(tables, "data.frame")) {
    return(invisible(tables))
  }
  # A list with no names has the place of each table as its id.
  table_ids <- .ms_shown_text(names(tables) %||% seq_along(tables))
  for (at in seq_along(tables)) {
    .ms_abort_invalid_utf8_arg(tables[[at]], "resources", table = table_ids[[at]])
  }
  invisible(tables)
}

# The same for what a caller passes as R objects, such as a table that
# `read.csv()` read from a Windows-1252 file with no `fileEncoding`: the
# metadata in `arg`, or the data of `table`, a table of the list in `arg`.
.ms_abort_invalid_utf8_arg <- function(rows, arg, table = NULL) {
  found <- if (is.data.frame(rows)) .ms_first_invalid_utf8(rows) else NULL
  if (is.null(found)) {
    return(invisible(rows))
  }
  cli::cli_abort(
    c(
      if (is.null(table)) {
        "{.arg {arg}} has text that is not valid UTF-8. The metadata files of a package are UTF-8, and {.file datapackage.json} with such text is a file that no JSON reader takes."
      } else {
        "Table {.val {table}} in {.arg {arg}} has text that is not valid UTF-8. The data files of a package are UTF-8."
      },
      "x" = if (found$row == 0L) {
        "The name of column {found$column} is {.val {found$text}}."
      } else {
        "Column {.field {found$name}}, row {found$row}, has {.val {found$text}}."
      },
      "i" = "A byte that is not UTF-8 is shown as its code, such as {.code <e8>}. The text is probably in another encoding, such as Windows-1252.",
      "i" = "Read the file that the text came from with its encoding, such as {.code read.csv(fileEncoding = \"windows-1252\")}, or convert the text with {.fn iconv}.",
      "i" = "No file was changed."
    ),
    class = "metasalmon_invalid_utf8"
  )
}

# Read a data resource with the types its dictionary declares. The dictionary is
# the sole type authority: anything it does not declare reads as character
# rather than being guessed, which is what makes the write -> read round trip
# lossless.
# Convert one declared column's raw tokens, or explain why it cannot be done
# faithfully. Returns `values` when the conversion is exact, otherwise `reason`
# and the offending tokens.
#
# The token is the ground truth. Every collector in this package is lossy in
# some direction -- `col_double()` collapses anything past 15 significant
# digits, `col_datetime()` collapses sub-resolution instants -- and no amount of
# careful formatting downstream can recover what the collector discarded. So the
# column is read as text and converted here, where the original is still
# available to check against.
.ms_convert_declared_tokens <- function(tokens, value_type) {
  present <- !is.na(tokens) & nzchar(trimws(tokens))
  parser <- switch(
    value_type,
    integer  = .ms_read_number_text,
    number   = .ms_read_number_text,
    boolean  = readr::parse_logical,
    date     = readr::parse_date,
    datetime = readr::parse_datetime,
    NULL
  )
  if (is.null(parser)) {
    return(list(values = tokens, reason = NULL))
  }

  values <- suppressWarnings(parser(tokens))

  unparseable <- present & is.na(values)
  if (any(unparseable)) {
    return(list(reason = "unparseable as that type", offenders = tokens[unparseable]))
  }

  if (value_type %in% c("integer", "number")) {
    # Decided by an actual round trip -- token versus the texts of the double
    # it produced -- not by digit or exponent thresholds, which misclassify in
    # both directions at the boundaries.
    lossy <- .ms_numeric_tokens_lossy(tokens, tokens, present)
    if (any(lossy)) {
      return(list(reason = "beyond exact numeric precision", offenders = tokens[lossy]))
    }
    if (identical(value_type, "integer")) {
      fractional <- present & is.finite(values) & values != trunc(values)
      if (any(fractional)) {
        return(list(reason = "not a whole number", offenders = tokens[fractional]))
      }
    }
  }

  if (identical(value_type, "datetime")) {
    # Six fractional digits are not uniformly safe: POSIXct is a double, so the
    # spacing between representable instants grows with the epoch magnitude and
    # already exceeds a microsecond around year 2243.
    precision <- .ms_datetime_token_precision(tokens)
    seconds <- suppressWarnings(as.numeric(values))
    too_fine <- present & (
      precision > 6L |
        (precision > 0L & is.finite(seconds) &
           10^(-precision) < .ms_double_spacing(seconds))
    )
    if (any(too_fine)) {
      return(list(
        reason = "finer than the datetime representation can hold",
        offenders = tokens[too_fine]
      ))
    }
  }

  list(values = values, reason = NULL)
}

# Read a data resource with the types its dictionary declares. The dictionary is
# the sole type authority: anything it does not declare stays character rather
# than being guessed, which is what makes the write/read round trip lossless.
#
# One text read, then in-memory conversion -- rather than a typed read plus a
# re-read when something looks wrong. That keeps the original token available
# for every fidelity check, and it is one pass over the file instead of two.
.ms_read_resource_csv <- function(file_path, table_dict) {
  input <- .ms_csv_input(file_path)
  read <- function(...) {
    readr::read_csv(
      input,
      col_types = list(.default = readr::col_character()),
      na = .ms_csv_na_token(),
      show_col_types = FALSE,
      ...
    )
  }
  # The bytes of the file say fast that all of it is UTF-8. Where they do not,
  # the cells say where the text is: first the column names, as the file has
  # them and with no row, because readr cannot repair a name that is not valid
  # UTF-8 (`.ms_read_metadata_csv()`).
  is_utf8 <- .ms_file_is_utf8(file_path)
  if (!isTRUE(is_utf8)) {
    .ms_abort_invalid_utf8_file(read(name_repair = "minimal", n_max = 0), file_path)
  }
  raw <- .ms_one_column_rows(read(), read, file_path)
  if (!isTRUE(is_utf8)) {
    # After the rows that readr skips are back, so that the row of the message
    # is a row of the table that the reader returns.
    .ms_abort_invalid_utf8_file(raw, file_path)
    if (isFALSE(is_utf8)) {
      .ms_abort_invalid_utf8_bytes(file_path)
    }
  }
  header <- names(raw)

  declared_types <- list()
  if (is.data.frame(table_dict) && nrow(table_dict) > 0 &&
      all(c("column_name", "value_type") %in% names(table_dict))) {
    dict_names <- trimws(as.character(table_dict$column_name))
    for (nm in intersect(header, dict_names)) {
      declared_types[[nm]] <- as.character(table_dict$value_type[match(nm, dict_names)])
    }
  }

  parsed <- raw
  mismatches <- list()
  for (nm in names(declared_types)) {
    value_type <- declared_types[[nm]]
    if (!isTRUE(value_type %in% .ms_value_types()) || identical(value_type, "string")) {
      next
    }
    outcome <- .ms_convert_declared_tokens(raw[[nm]], value_type)
    if (is.null(outcome$reason)) {
      parsed[[nm]] <- outcome$values
      next
    }
    # The declared type is not satisfied: keep the exact token so the code-value
    # check still sees it, and report the declaration as wrong.
    mismatches[[length(mismatches) + 1L]] <- list(
      column = nm,
      declared = value_type,
      reason = outcome$reason,
      count = length(outcome$offenders),
      examples = utils::head(unique(as.character(outcome$offenders)), 3L)
    )
  }

  if (length(mismatches) > 0) {
    attr(parsed, "ms_value_type_mismatches") <- mismatches
  }
  parsed
}

# The rows of a table with one column, with those that readr skips (B-540).
#
# A row with a missing value in such a table is an empty line, and readr skips
# empty lines, so the row was lost when the package was read. `first` is the
# usual read of the file. `read` reads it again with the same options and the
# arguments given here, so that each line is a row and the header is one too.
#
# An empty line at the end of the file is a row as well: the writer writes
# exactly that for a missing value in the last row, and no line at all for a
# table with no rows. A file with two or more columns is not read again, and
# nor is a file with one column that has no empty line.
.ms_one_column_rows <- function(first, read, file) {
  if (ncol(first) != 1L || .ms_one_line_per_row(file, nrow(first))) {
    return(first)
  }
  again <- read(col_names = FALSE, skip_empty_rows = FALSE)
  if (ncol(again) != 1L) {
    return(first)
  }
  # What the first read skips: a line with nothing, or with spaces only.
  blank <- .ms_blank_text
  values <- again[[1L]]
  # The header is the first line that is not blank, whatever its text is: a
  # value below it can have the same text, and a line above it is no row.
  header_at <- which(!blank(values))[1L]
  if (is.na(header_at)) {
    return(first)
  }
  rows <- values[-seq_len(header_at)]
  # Both reads must agree on every value that is not blank. They do not where
  # the header itself is blank: then the place of the header is not known, and
  # the first read stands.
  kept <- first[[1L]]
  if (!identical(rows[!blank(rows)], kept[!blank(kept)]) || length(rows) == length(kept)) {
    return(first)
  }
  tibble::new_tibble(stats::setNames(list(rows), names(first)), nrow = length(rows))
}

# Whether the file at `file` has a header and `rows` rows on one line each, so
# that it has no empty line and the second read of `.ms_one_column_rows()` would
# give the rows of the first. That read is the slower of the two: a file of a
# million rows took 0.9 to 1.5 s with it and 0.2 to 0.4 s without, and this test
# 0.05 s (measured 2026-12-25, readr 2.2.0, on a computer under load).
#
# TRUE only where the bytes leave no doubt: the file ends with a line feed, it
# has `rows + 1` line feeds, and each carriage return is before a line feed. A
# row takes one line or more, so with as many lines as the header and the rows,
# no line is left to be empty. A value in quotes with a line break in it gives
# more lines than rows, and a file with carriage returns only gives none: both
# are read again.
.ms_one_line_per_row <- function(file, rows) {
  bytes <- .ms_plain_file_bytes(file)
  !is.null(bytes) && length(bytes) > 0L && bytes[[length(bytes)]] == as.raw(0x0a) &&
    length(grepRaw("\n", bytes, fixed = TRUE, all = TRUE)) == rows + 1L &&
    length(grepRaw("\r[^\n]", bytes)) == 0L
}

# What readr is to read for the CSV file at `file`: the path, or the bytes of
# the file with a line end after them (B-649). readr 2.2.0 leaves out a last
# line that has no line end and fewer cells than the header, and says nothing.
# With a line end, that line is a row with missing values, and readr warns as
# for each other short row.
#
# The rule: readr counts the rows of the bytes as they are, with a line feed
# after them, and with a carriage return after them. The first input with more
# rows than the file as it is, is read. So no rule of readr is written here
# again, and no file gets fewer rows than with the path. A file that ends with
# a line feed costs one look at its last byte. Another one costs up to three
# passes that read no cell, and its bytes three times in memory in each pass:
# 1.5 s and 650 MB for a file of 63 MB, against 0.9 s and 540 MB with the path
# (2026-12-31).
#
# The path is given, and such a line is still left out, for a packed file, for
# one that is too long for one vector, and for one whose first line with text
# is no plain list of cells: text with no quote and no comma, or text in quotes
# where each quote inside is there twice. readr 2.2.0 with vroom 1.7.1 ends the
# R session for some files with another quote in that line, and for more of them
# with a line end after the file. With this test, no file of about 44,000 ended
# R that does not do so with the path (2026-12-31). The test can go when readr
# stops with an error for such a file.
#
# Queue item B-663 owns the files that still lose a line. One of them is a file
# whose size is a multiple of 131,071 bytes, the block of readr: the added line
# end is then the first byte of a block. All of this can go when readr gives
# that last line as a row by itself.
.ms_csv_input <- function(file) {
  size <- file.size(file)
  if (is.na(size) || size == 0 || dir.exists(file)) {
    return(file)
  }
  connection <- file(file, open = "rb")
  on.exit(close(connection))
  seek(connection, size - 1)
  if (identical(readBin(connection, "raw", 1L), as.raw(0x0a))) {
    return(file)
  }
  bytes <- .ms_plain_file_bytes(file)
  if (is.null(bytes)) {
    return(file)
  }
  # The first line with text must be a plain list of cells, or readr gets the
  # file and no other input.
  first_line <- .ms_csv_first_line(bytes)
  if (is.null(first_line) || !.ms_csv_plain_cells(first_line$line)) {
    return(file)
  }
  # The rows that readr finds in `input`. A lazy read finds the lines and
  # reads no cell. It gets the bytes and never the path: then R holds no
  # connection open, and the temporary file that readr makes of the bytes
  # goes at the next garbage collection. An input that readr cannot read
  # counts as no input, so that the caller's read of the path gives the error.
  rows <- function(input) {
    tryCatch(
      suppressMessages(suppressWarnings(nrow(readr::read_csv(
        input,
        col_types = readr::cols(.default = readr::col_character()),
        name_repair = "minimal",
        show_col_types = FALSE,
        progress = FALSE,
        lazy = TRUE
      )))),
      error = function(error) -1L
    )
  }
  as_it_is <- rows(bytes)
  # One input at a time, so that this function holds the bytes and one input.
  # readr makes one more copy of the input that it counts. A carriage return
  # after a carriage return would be an empty line, and no line of the file.
  line_ends <- as.raw(if (bytes[[length(bytes)]] == as.raw(0x0d)) 0x0a else c(0x0a, 0x0d))
  for (line_end in line_ends) {
    # The input before this one goes first, so that R can take its memory back
    # for the next one.
    input <- NULL
    input <- c(bytes, line_end)
    if (rows(input) > as_it_is) {
      return(input)
    }
  }
  file
}

# The first line with text of `bytes`, the bytes of a CSV file, as readr finds
# it: `start` is the place of its first byte, and `line` is its bytes with no
# line end. NULL where no line has text. `.ms_csv_input()` and
# `.ms_recorded_decisions()` ask, so that both judge the same line.
#
# readr 2.2.0 drops these five byte order marks (measured 2026-12-31). The long
# ones are first, because FF FE starts one of them. Each other byte is text,
# also a NUL and a part of a mark: if the line started later here than in
# readr, `.ms_csv_plain_cells()` would judge another line, and R can end. The
# list can go with that test. The offset is there because the bytes without the
# mark would be one more copy.
.ms_csv_first_line <- function(bytes) {
  marks <- list(
    c(0x00, 0x00, 0xfe, 0xff), c(0xff, 0xfe, 0x00, 0x00), c(0xef, 0xbb, 0xbf),
    c(0xfe, 0xff), c(0xff, 0xfe)
  )
  mark <- 0L
  for (mark_bytes in marks) {
    at_start <- seq_along(mark_bytes)
    if (length(bytes) >= length(mark_bytes) && all(bytes[at_start] == as.raw(mark_bytes))) {
      mark <- length(mark_bytes)
      break
    }
  }
  # A file that is a mark and nothing else has no such line: an offset after
  # the last byte finds nothing. The same expression gives the place and the
  # bytes, so the two are of one line.
  with_text <- "[^\r\n]*[^ \t\r\n][^\r\n]*"
  start <- grepRaw(with_text, bytes, offset = mark + 1L)
  if (length(start) == 0L) {
    return(NULL)
  }
  list(start = start, line = grepRaw(with_text, bytes, offset = mark + 1L, value = TRUE))
}

# Whether `line`, the first line with text of a CSV file, is a plain list of
# cells: text with no quote and no comma, or text in quotes where each quote
# inside is there twice. White space beside a cell in quotes makes it no such
# list, and so does a NUL byte, which would end the text for the expression.
# readr 2.2.0 with vroom 1.7.1 ends the R session for some files whose first
# line is no such list (`.ms_csv_input()`).
.ms_csv_plain_cells <- function(line) {
  cell <- "([^\",]*|\"([^\"]|\"\")*\")"
  cells <- paste0("^", cell, "(,", cell, ")*$")
  !any(line == as.raw(0x00)) && length(grepRaw(cells, line)) > 0L
}

# The bytes of the file at `file`, where they are the text that readr reads.
# NULL where they are not, or where that is in doubt.
.ms_plain_file_bytes <- function(file) {
  size <- file.size(file)
  # In doubt: a file that is too long for one vector of bytes, and one that
  # readr unpacks first, because its bytes are not its lines. readr knows a
  # packed file by its extension, and also by its first bytes: it unpacks a gzip
  # file with the name `plain.csv` (read in vroom 1.7.1, `connection_or_filepath()`
  # and `detect_compression()`, and measured with readr 2.2.0). So both are
  # tested here. The extensions are those of that function, in any case. Both
  # lists can go when readr keeps an empty line of a file with one column as a
  # row, stops by itself for a file that is not UTF-8, and gives a last line
  # with no line end as a row (`.ms_csv_input()`): then no caller asks for
  # the bytes.
  packed_name <- paste0(
    "\\.(gz|bz2|xz|zip|z|zst|lzma|7z|cpio|iso|mtree|warc|jar|",
    "tar|tgz|taz|tbz|tbz2|tz2|tlz|txz|tzo|tz)$"
  )
  if (is.na(size) || size > .Machine$integer.max ||
      grepl(packed_name, file, ignore.case = TRUE, useBytes = TRUE)) {
    return(NULL)
  }
  bytes <- readBin(file, "raw", size)
  # gzip, bzip2, xz, and the three ways that a ZIP file starts.
  packed_start <- list(
    c(0x1f, 0x8b), c(0x42, 0x5a, 0x68), c(0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00),
    c(0x50, 0x4b, 0x03, 0x04), c(0x50, 0x4b, 0x05, 0x06), c(0x50, 0x4b, 0x07, 0x08)
  )
  for (start in packed_start) {
    if (length(bytes) >= length(start) && all(bytes[seq_along(start)] == as.raw(start))) {
      return(NULL)
    }
  }
  bytes
}

# Whether each text is missing, empty or white space only. It looks at the
# bytes: `trimws()` stops with a bare error on a byte that is not UTF-8, and a
# data file or a name in R can have one, such as the `<e8>` of Windows-1252.
# The white space is that of `trimws()`.
.ms_blank_text <- function(x) {
  is.na(x) | !grepl("[^ \t\r\n]", x, useBytes = TRUE)
}

.ms_datapackage_name <- function(dataset_id) {
  name <- tolower(dataset_id %||% "")
  name <- gsub("[^a-z0-9._-]+", "-", name)
  name <- gsub("^-+|-+$", "", name)
  if (!nzchar(name)) {
    return("salmon-data-package")
  }
  name
}

.ms_license_descriptor <- function(license) {
  if (identical(license, "Open Government Licence - Canada")) {
    return(list(
      name = "OGL-Canada-2.0",
      title = "Open Government Licence - Canada",
      path = "https://open.canada.ca/en/open-government-licence-canada"
    ))
  }
  if (identical(license, "CC-BY-4.0")) {
    return(list(
      name = "CC-BY-4.0",
      title = "Creative Commons Attribution 4.0 International",
      path = "https://creativecommons.org/licenses/by/4.0/"
    ))
  }
  if (identical(license, "MIT")) {
    return(list(
      name = "MIT",
      title = "MIT License",
      path = "https://opensource.org/license/mit"
    ))
  }

  license_text <- trimws(as.character(license[[1]]))
  parsed_url <- tryCatch(
    httr2::url_parse(license_text),
    error = function(cnd) NULL
  )
  valid_url <- !is.null(parsed_url) &&
    parsed_url$scheme %in% c("http", "https") &&
    !is.null(parsed_url$hostname) &&
    nzchar(parsed_url$hostname) &&
    identical(
      tryCatch(httr2::url_build(parsed_url), error = function(cnd) NA_character_),
      license_text
    )
  if (valid_url) {
    return(list(path = license_text))
  }

  accepted <- .ms_writable_licenses()
  cli::cli_abort(c(
    "Unknown SDP publication license: {.val {license}}.",
    "i" = "In {.file dataset.csv}, use {accepted}."
  ))
}

# What `.ms_license_descriptor()` can write, for a person who typed another.
.ms_writable_licenses <- function() {
  "CC-BY-4.0, MIT, Open Government Licence - Canada, or the URL of the license text"
}

# The creator and the contact of a parsed descriptor. Each key is read by its
# whole name, with `[[`, as in `read_salmon_datapackage()`.
.ms_descriptor_provenance <- function(datapackage) {
  contributors <- datapackage[["contributors"]] %||% list()
  creator <- NULL
  contact_name <- NULL
  contact_email <- NULL

  for (contributor in contributors) {
    role <- contributor[["role"]] %||% NA_character_
    if (identical(role, "creator") && is.null(creator)) {
      creator <- contributor[["title"]] %||% contributor[["name"]] %||% NULL
    }
    if (identical(role, "contact") && is.null(contact_name)) {
      contact_name <- contributor[["title"]] %||% contributor[["name"]] %||% NULL
      contact_email <- contributor[["email"]] %||% NULL
    }
  }

  list(
    creator = creator,
    contact_name = contact_name,
    contact_email = contact_email
  )
}

.ms_safe_path_slug <- function(x) {
  slug <- as.character(x)[1]
  if (is.na(slug) || !nzchar(trimws(slug))) {
    slug <- "dataset"
  }
  slug <- tolower(trimws(slug))
  slug <- gsub("[^a-z0-9._-]+", "-", slug)
  slug <- gsub("(^[-._]+|[-._]+$)", "", slug)
  if (!nzchar(slug)) {
    slug <- "dataset"
  }
  slug
}

.ms_metadata_dir <- function(path) {
  file.path(path, "metadata")
}

.ms_metadata_path <- function(path, file_name) {
  file.path(.ms_metadata_dir(path), file_name)
}

.ms_locate_metadata_file <- function(path, file_name) {
  candidates <- c(.ms_metadata_path(path, file_name), file.path(path, file_name))
  hits <- candidates[file.exists(candidates)]
  if (length(hits) == 0) {
    return(NA_character_)
  }
  hits[[1]]
}

.ms_collect_composite_hint_values <- function(
    dataset_meta,
    table_meta,
    datapackage_path,
    hint_fields,
    optional_hint_fields = character()
) {
  all_fields <- unique(c(hint_fields, optional_hint_fields))

  collect_from_df <- function(df, source_label) {
    if (is.null(df) || nrow(df) == 0) {
      return(tibble::tibble(source = character(), field = character(), value = character()))
    }

    present <- intersect(names(df), all_fields)
    if (length(present) == 0) {
      return(tibble::tibble(source = character(), field = character(), value = character()))
    }

    purrr::map_dfr(present, function(field_name) {
      values <- .ms_nonempty_text_values(df[[field_name]])
      if (length(values) == 0) {
        return(tibble::tibble(source = character(), field = character(), value = character()))
      }

      tibble::tibble(
        source = source_label,
        field = field_name,
        value = values
      )
    })
  }

  collect_from_json <- function(path) {
    if (!is.character(path) || length(path) != 1 || is.na(path) || !nzchar(path) || !file.exists(path)) {
      return(tibble::tibble(source = character(), field = character(), value = character()))
    }

    datapackage <- tryCatch(
      jsonlite::read_json(path, simplifyVector = FALSE),
      error = function(e) NULL
    )
    if (is.null(datapackage)) {
      return(tibble::tibble(source = character(), field = character(), value = character()))
    }

    top_values <- purrr::map_dfr(all_fields, function(field_name) {
      if (is.null(datapackage[[field_name]])) {
        return(tibble::tibble(source = character(), field = character(), value = character()))
      }

      values <- .ms_nonempty_text_values(datapackage[[field_name]])
      if (length(values) == 0) {
        return(tibble::tibble(source = character(), field = character(), value = character()))
      }

      tibble::tibble(
        source = "datapackage",
        field = field_name,
        value = values
      )
    })

    # `datapackage` is the parsed file, so `resources` and the `name` of an
    # entry are read by their whole names, with `[[`, as the hint fields are
    # (hub item B-526). With `$`, the entries of a `resourcesNote` that a
    # person added were searched for route hints.
    resource_values <- purrr::map_dfr(datapackage[["resources"]] %||% list(), function(resource) {
      resource_name <- resource[["name"]] %||% "<unnamed_resource>"
      purrr::map_dfr(all_fields, function(field_name) {
        if (is.null(resource[[field_name]])) {
          return(tibble::tibble(source = character(), field = character(), value = character()))
        }

        values <- .ms_nonempty_text_values(resource[[field_name]])
        if (length(values) == 0) {
          return(tibble::tibble(source = character(), field = character(), value = character()))
        }

        tibble::tibble(
          source = paste0("datapackage_resource:", resource_name),
          field = field_name,
          value = values
        )
      })
    })

    dplyr::bind_rows(top_values, resource_values)
  }

  dplyr::bind_rows(
    collect_from_df(dataset_meta, "dataset.csv"),
    collect_from_df(table_meta, "tables.csv"),
    collect_from_json(datapackage_path)
  ) %>%
    dplyr::distinct()
}

.ms_nonempty_text_values <- function(x) {
  values <- as.character(unlist(x, use.names = FALSE))
  values <- trimws(values)
  values <- values[!is.na(values) & nzchar(values)]
  unique(values)
}

.ms_values_indicate_composite_intent <- function(values) {
  if (length(values) == 0) {
    return(FALSE)
  }

  any(grepl("composite", values, ignore.case = TRUE))
}

.ms_column_has_populated_values <- function(x) {
  values <- x[!is.na(x)]
  if (length(values) == 0) {
    return(FALSE)
  }

  if (inherits(values, "factor") || is.character(values)) {
    values <- trimws(as.character(values))
    return(any(nzchar(values)))
  }

  TRUE
}

.ms_detect_wsp_composite_signal <- function(resources) {
  required_columns <- c("SPN_ABD_WILD", "SPN_TREND_WILD", "RAPID_STATUS")
  resource_names <- names(resources %||% list())
  idx <- which(tolower(resource_names) == "cu_timeseries")

  if (length(idx) == 0) {
    return(list(
      cu_timeseries_present = FALSE,
      required_columns = required_columns,
      populated_columns = character(),
      any_populated = FALSE
    ))
  }

  cu_tbl <- resources[[idx[[1]]]]
  present_columns <- intersect(required_columns, names(cu_tbl))
  populated_columns <- present_columns[vapply(present_columns, function(col_name) {
    .ms_column_has_populated_values(cu_tbl[[col_name]])
  }, logical(1))]

  list(
    cu_timeseries_present = TRUE,
    required_columns = required_columns,
    populated_columns = populated_columns,
    any_populated = length(populated_columns) > 0
  )
}

.ms_scalar_text <- function(value) {
  text <- as.character(value[[1]] %||% "")
  if (is.na(text)) {
    return("")
  }
  trimws(text)
}

.ms_code_target_has_review_context <- function(row) {
  code_value <- .ms_scalar_text(row$code_value)
  code_label <- .ms_scalar_text(row$code_label)
  code_description <- .ms_scalar_text(row$code_description)

  nzchar(code_description) || (nzchar(code_label) && (!nzchar(code_value) || !identical(tolower(code_label), tolower(code_value))))
}

.ms_prepare_review_suggestions <- function(suggestions) {
  if (is.null(suggestions)) {
    return(NULL)
  }

  suggestions <- tibble::as_tibble(suggestions)
  if (nrow(suggestions) == 0) {
    return(suggestions)
  }

  if (!all(c("target_scope", "code_value", "code_label", "code_description") %in% names(suggestions))) {
    return(suggestions)
  }

  keep <- vapply(seq_len(nrow(suggestions)), function(i) {
    row <- suggestions[i, , drop = FALSE]
    scope <- row$target_scope[[1]] %||% NA_character_
    if (!identical(scope, "code")) {
      return(TRUE)
    }
    # A crosswalk-filled slot is a deliberate review target even when the raw
    # code has no description beyond its own value. The prefill provenance is
    # narrower than the ordinary context heuristic below.
    if ("prefill_origin" %in% names(row) &&
        identical(.ms_scalar_text(row$prefill_origin), "nuseds_crosswalk")) {
      return(TRUE)
    }
    .ms_code_target_has_review_context(row)
  }, logical(1))

  suggestions[keep, , drop = FALSE]
}

.ms_is_text_like_field_name <- function(x) {
  name_lower <- tolower(trimws(as.character(x %||% "")))
  if (!nzchar(name_lower)) {
    return(FALSE)
  }
  grepl("comment|note|remark|description|details?|memo|narrative|summary|reason|explanation|text", name_lower)
}

.ms_values_look_code_like <- function(values) {
  values <- as.character(values)
  values <- trimws(values[!is.na(values)])
  values <- values[nzchar(values)]
  if (length(values) == 0) {
    return(FALSE)
  }

  short_enough <- all(nchar(values) <= 24)
  single_token <- all(!grepl("\\s", values))
  code_chars <- all(grepl("^[[:alnum:]_./-]+$", values))

  short_enough && (single_token || code_chars)
}

.ms_column_is_semantic_code_candidate <- function(col_name, col) {
  if (!inherits(col, c("factor", "character"))) {
    return(FALSE)
  }
  if (.ms_is_text_like_field_name(col_name)) {
    return(FALSE)
  }

  vals <- as.character(col)
  vals <- trimws(vals[!is.na(vals)])
  vals <- vals[nzchar(vals)]
  if (length(vals) == 0) {
    return(FALSE)
  }

  unique_vals <- unique(vals)
  n_unique <- length(unique_vals)
  cardinality_ratio <- n_unique / length(vals)
  if (n_unique > 30) {
    return(FALSE)
  }

  if (cardinality_ratio <= 0.5) {
    return(TRUE)
  }

  n_unique <= 5 && .ms_values_look_code_like(unique_vals)
}

.ms_factor_code_keys <- function(resources, dataset_id = NULL) {
  if (is.null(resources) || length(resources) == 0) {
    return(tibble::tibble(table_id = character(), column_name = character()))
  }

  keys <- purrr::map_dfr(names(resources), function(tab_id) {
    df <- resources[[tab_id]]
    candidate_cols <- names(df)[vapply(names(df), function(col_name) {
      .ms_column_is_semantic_code_candidate(col_name, df[[col_name]])
    }, logical(1))]

    if (length(candidate_cols) == 0) {
      return(tibble::tibble(table_id = character(), column_name = character()))
    }

    tibble::tibble(
      table_id = tab_id,
      column_name = candidate_cols
    )
  })

  # Stamp the dataset_id when known so factor-scope selection can key on it and
  # not cross-match codes from a different dataset that share a table_id/column.
  if (!is.null(dataset_id) && nrow(keys) > 0) {
    keys$dataset_id <- as.character(dataset_id)[[1]]
    keys <- keys[, c("dataset_id", "table_id", "column_name"), drop = FALSE]
  }

  keys
}

.ms_non_measurement_target_tokens <- function(...) {
  text <- paste(unlist(list(...)), collapse = " ")
  text <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", text)
  text <- tolower(text)
  text <- gsub("[^a-z0-9]+", " ", text)
  tokens <- unlist(strsplit(text, "\\s+"))
  tokens <- tokens[nzchar(tokens)]
  stop_words <- c(
    "the", "and", "for", "with", "from", "into", "column", "field", "data", "dataset", "table",
    "metadata", "missing", "review", "required", "code", "codes", "value", "values", "record",
    "records", "attribute", "attributes", "category", "categories", "variable", "variables",
    "measurement", "measurements", "type"
  )
  tokens[!(tokens %in% stop_words) & nchar(tokens) >= 3]
}

.ms_non_measurement_suggestion_is_compatible <- function(suggestion, dict_row) {
  role <- tolower(as.character(dict_row$column_role[[1]] %||% ""))
  if (!role %in% c("attribute", "categorical")) {
    return(TRUE)
  }

  label <- .ms_scalar_text(suggestion$label)
  if (!nzchar(label) || .ms_is_review_placeholder(label)) {
    return(FALSE)
  }

  role_hint_status <- if ("role_hint_status" %in% names(suggestion)) {
    tolower(.ms_scalar_text(suggestion$role_hint_status))
  } else {
    ""
  }
  if (role_hint_status %in% c("mismatch_property", "mismatch_variable")) {
    return(FALSE)
  }

  match_type <- if ("match_type" %in% names(suggestion)) {
    tolower(.ms_scalar_text(suggestion$match_type))
  } else {
    ""
  }
  if (nzchar(match_type) && !grepl("label", match_type)) {
    return(FALSE)
  }

  if ("score" %in% names(suggestion)) {
    score <- suppressWarnings(as.numeric(suggestion$score[[1]]))
    if (!is.na(score) && score < 0.75) {
      return(FALSE)
    }
  }

  query_tokens <- unique(.ms_non_measurement_target_tokens(
    if ("search_query" %in% names(suggestion)) suggestion$search_query else "",
    if ("target_label" %in% names(suggestion)) suggestion$target_label else "",
    if ("column_label" %in% names(suggestion)) suggestion$column_label else "",
    if ("column_name" %in% names(suggestion)) suggestion$column_name else ""
  ))
  label_tokens <- unique(.ms_non_measurement_target_tokens(label))
  if (length(query_tokens) == 0 || length(label_tokens) == 0) {
    return(FALSE)
  }

  length(intersect(query_tokens, label_tokens)) > 0
}

.ms_measurement_query_looks_physical <- function(...) {
  text <- paste(unlist(list(...)), collapse = " ")
  text <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", text, perl = TRUE)
  text <- tolower(text)
  grepl(
    "\\b(water|level|discharge|flow|temperature|temp|rain|rainfall|snow|snowfall|precip|gust|wind|speed|depth|width|height|meter|metre|celsius)\\b",
    text,
    perl = TRUE
  )
}

.ms_normalize_measurement_unit_text <- function(x) {
  text <- tolower(.ms_scalar_text(x))
  text <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", text, perl = TRUE)
  text <- gsub("\u00e2", "", text, fixed = TRUE)
  text <- gsub("\u00b0", " degree ", text, fixed = TRUE)
  text <- gsub("\u00b3", "3", text, fixed = TRUE)
  text <- gsub("[^a-z0-9/ ]+", " ", text)
  text <- trimws(gsub("\\s+", " ", text))
  if (!nzchar(text)) {
    return("")
  }

  if (grepl("^(cubic meter per second|cubic metre per second|m3/s|cms|cumec|cumecs)$", text)) return("cubic meter per second")
  if (grepl("^(degree celsius|degrees celsius|deg c|celsius)$", text)) return("degree celsius")
  if (grepl("^(kilometer per hour|kilometre per hour|km/h|kph)$", text)) return("kilometer per hour")
  if (grepl("^(square meter|square metre|square meters|square metres|sq m|m2)$", text)) return("square meter")
  if (grepl("^millimet(er|re)s?$", text)) return("millimeter")
  if (grepl("^centimet(er|re)s?$", text)) return("centimeter")
  if (grepl("^met(er|re)s?$", text)) return("meter")

  text
}

.ms_measurement_has_paired_unit_column <- function(dict_row, dict) {
  col_name <- .ms_scalar_text(dict_row$column_name)
  if (!nzchar(col_name) || !grepl("value$", col_name, ignore.case = TRUE)) {
    return(FALSE)
  }

  table_matches <- rep(TRUE, nrow(dict))
  for (key in intersect(c("dataset_id", "table_id"), names(dict_row))) {
    row_value <- .ms_scalar_text(dict_row[[key]])
    if (nzchar(row_value) && key %in% names(dict)) {
      table_matches <- table_matches & !is.na(dict[[key]]) & as.character(dict[[key]]) == row_value
    }
  }

  sibling_name <- paste0(sub("value$", "", col_name, ignore.case = TRUE), "unit")
  any(table_matches & !is.na(dict$column_name) & tolower(as.character(dict$column_name)) == tolower(sibling_name))
}

.ms_measurement_supports_constraint_slot <- function(suggestion, dict_row) {
  text <- tolower(paste(
    if ("search_query" %in% names(suggestion)) .ms_scalar_text(suggestion$search_query) else "",
    if ("target_label" %in% names(suggestion)) .ms_scalar_text(suggestion$target_label) else "",
    if ("target_description" %in% names(suggestion)) .ms_scalar_text(suggestion$target_description) else "",
    if ("column_label" %in% names(dict_row)) .ms_scalar_text(dict_row$column_label) else "",
    if ("column_description" %in% names(dict_row)) .ms_scalar_text(dict_row$column_description) else "",
    if ("column_name" %in% names(dict_row)) .ms_scalar_text(dict_row$column_name) else ""
  ))

  grepl(
    "\\b(origin|life[ -]?stage|stage|run|season|age|sex|maturity|status|class|type|phase|terminal|ocean|freshwater|wild|hatchery|population|stock|species group|reporting unit|benchmark)\\b",
    text,
    perl = TRUE
  )
}

.ms_measurement_supports_statistical_modifier_slot <- function(suggestion, dict_row) {
  text <- tolower(paste(
    if ("search_query" %in% names(suggestion)) .ms_scalar_text(suggestion$search_query) else "",
    if ("target_label" %in% names(suggestion)) .ms_scalar_text(suggestion$target_label) else "",
    if ("target_description" %in% names(suggestion)) .ms_scalar_text(suggestion$target_description) else "",
    if ("column_label" %in% names(dict_row)) .ms_scalar_text(dict_row$column_label) else "",
    if ("column_description" %in% names(dict_row)) .ms_scalar_text(dict_row$column_description) else "",
    if ("column_name" %in% names(dict_row)) .ms_scalar_text(dict_row$column_name) else ""
  ))

  grepl(
    "\\b(mean|average|max(imum)?|min(imum)?|total|cumulative|sum|peak|median|aggregate|aggregated|index)\\b",
    text,
    perl = TRUE
  )
}

.ms_measurement_suggestion_is_compatible <- function(suggestion, dict_row, dict = NULL) {
  role <- tolower(as.character(dict_row$column_role[[1]] %||% ""))
  if (!identical(role, "measurement")) {
    return(TRUE)
  }

  query_text <- paste(
    if ("search_query" %in% names(suggestion)) .ms_scalar_text(suggestion$search_query) else "",
    if ("target_label" %in% names(suggestion)) .ms_scalar_text(suggestion$target_label) else "",
    if ("column_label" %in% names(suggestion)) .ms_scalar_text(suggestion$column_label) else "",
    if ("column_name" %in% names(suggestion)) .ms_scalar_text(suggestion$column_name) else ""
  )

  target_field <- if ("target_sdp_field" %in% names(suggestion)) {
    .ms_scalar_text(suggestion$target_sdp_field)
  } else {
    ""
  }
  if (!is.null(dict) && !identical(target_field, "unit_iri") && .ms_measurement_has_paired_unit_column(dict_row, dict)) {
    return(FALSE)
  }
  if (identical(target_field, "constraint_iri") && !.ms_measurement_supports_constraint_slot(suggestion, dict_row)) {
    return(FALSE)
  }
  if (identical(target_field, "statistical_modifier_iri") && !.ms_measurement_supports_statistical_modifier_slot(suggestion, dict_row)) {
    return(FALSE)
  }

  if (!.ms_measurement_query_looks_physical(query_text)) {
    return(TRUE)
  }

  label <- .ms_scalar_text(suggestion$label)
  if (!nzchar(label) || .ms_is_review_placeholder(label)) {
    return(FALSE)
  }

  target_field <- if ("target_sdp_field" %in% names(suggestion)) {
    .ms_scalar_text(suggestion$target_sdp_field)
  } else {
    ""
  }

  match_type <- if ("match_type" %in% names(suggestion)) {
    tolower(.ms_scalar_text(suggestion$match_type))
  } else {
    ""
  }

  if (identical(target_field, "unit_iri")) {
    query_unit <- .ms_normalize_measurement_unit_text(
      if ("search_query" %in% names(suggestion)) suggestion$search_query else ""
    )
    label_unit <- .ms_normalize_measurement_unit_text(label)
    if (!nzchar(query_unit) || !nzchar(label_unit) || !identical(query_unit, label_unit)) {
      return(FALSE)
    }
    if ("score" %in% names(suggestion)) {
      score <- suppressWarnings(as.numeric(suggestion$score[[1]]))
      if (!is.na(score) && score < 0.75) {
        return(FALSE)
      }
    }
    return(TRUE)
  }

  suggestion_iri <- tolower(.ms_scalar_text(suggestion$iri))
  suggestion_ontology <- tolower(.ms_scalar_text(suggestion$ontology))
  suggestion_source <- tolower(.ms_scalar_text(suggestion$source))
  if (grepl("rs\\.tdwg\\.org/dwc/terms/", suggestion_iri) ||
      suggestion_ontology %in% c("dwc", "darwin core") ||
      suggestion_source %in% c("dwc", "tdwg")) {
    return(FALSE)
  }

  if (nzchar(match_type) && !grepl("label|unit", match_type)) {
    return(FALSE)
  }

  if ("score" %in% names(suggestion)) {
    score <- suppressWarnings(as.numeric(suggestion$score[[1]]))
    if (!is.na(score) && score < 0.75) {
      return(FALSE)
    }
  }

  query_tokens <- unique(.ms_non_measurement_target_tokens(query_text))
  label_tokens <- unique(.ms_non_measurement_target_tokens(label))
  if (length(query_tokens) == 0 || length(label_tokens) == 0) {
    return(FALSE)
  }

  length(intersect(query_tokens, label_tokens)) > 0
}

.ms_create_sdp_llm_auto_apply_roles <- function() {
  c("variable", "property", "entity", "unit")
}

.ms_prepare_llm_auto_apply_suggestions <- function(dict,
                                                   suggestions,
                                                   allowed_roles = .ms_create_sdp_llm_auto_apply_roles()) {
  suggestions <- tibble::as_tibble(suggestions)
  if (nrow(suggestions) == 0 || !"llm_selected" %in% names(suggestions)) {
    return(suggestions[0, , drop = FALSE])
  }

  suggestions <- suggestions %>%
    dplyr::filter(
      !is.na(.data$llm_selected) & .data$llm_selected,
      .data$dictionary_role %in% allowed_roles
    )
  if ("llm_decision" %in% names(suggestions)) {
    suggestions <- dplyr::filter(
      suggestions,
      !is.na(.data$llm_decision) & .data$llm_decision == "accept"
    )
  }

  .ms_filter_auto_apply_suggestions(dict, suggestions)
}

.ms_filter_auto_apply_suggestions <- function(dict, suggestions) {
  if (is.null(suggestions) || nrow(suggestions) == 0) {
    return(suggestions)
  }

  suggestions[vapply(seq_len(nrow(suggestions)), function(i) {
    suggestion <- suggestions[i, , drop = FALSE]
    target_field <- if ("target_sdp_field" %in% names(suggestion)) {
      .ms_scalar_text(suggestion$target_sdp_field)
    } else {
      ""
    }
    if (!nzchar(target_field)) {
      return(TRUE)
    }

    matches <- dict$column_name == suggestion$column_name[[1]]
    for (key in intersect(c("dataset_id", "table_id"), names(dict))) {
      if (key %in% names(suggestion)) {
        key_value <- .ms_scalar_text(suggestion[[key]])
        if (nzchar(key_value)) {
          matches <- matches & !is.na(dict[[key]]) & as.character(dict[[key]]) == key_value
        }
      }
    }

    row_ids <- which(matches)
    if (length(row_ids) == 0) {
      return(FALSE)
    }

    any(vapply(row_ids, function(row_id) {
      dict_row <- dict[row_id, , drop = FALSE]
      role <- tolower(as.character(dict_row$column_role[[1]] %||% ""))
      if (role %in% c("identifier", "temporal")) {
        return(FALSE)
      }
      if (identical(role, "measurement")) {
        return(.ms_measurement_suggestion_is_compatible(suggestion, dict_row, dict = dict))
      }
      .ms_non_measurement_suggestion_is_compatible(suggestion, dict_row)
    }, logical(1)))
  }, logical(1)), , drop = FALSE]
}

.ms_select_semantic_seed_codes <- function(codes, resources, scope = c("factor", "all", "none"), dataset_id = NULL) {
  scope <- match.arg(scope)
  codes <- .ms_normalize_codes(codes)

  if (is.null(codes) || nrow(codes) == 0) {
    return(codes)
  }
  if (identical(scope, "all")) {
    return(codes)
  }
  if (identical(scope, "none")) {
    return(codes[0, , drop = FALSE])
  }

  factor_keys <- .ms_factor_code_keys(resources, dataset_id = dataset_id)
  if (nrow(factor_keys) == 0) {
    return(codes[0, , drop = FALSE])
  }

  # Include dataset_id in the join key when it is present on both sides so
  # multi-dataset seed_codes cannot cross-match on a shared table_id/column_name.
  join_cols <- intersect(
    c("dataset_id", "table_id", "column_name"),
    intersect(names(codes), names(factor_keys))
  )
  if (!all(c("table_id", "column_name") %in% join_cols)) {
    join_cols <- c("table_id", "column_name")
  }

  dplyr::semi_join(codes, factor_keys, by = join_cols)
}

.ms_create_sdp_seed_note <- function(seed_semantics = TRUE,
                                     seed_verbose = TRUE,
                                     semantic_code_scope = c("factor", "all", "none")) {
  if (!isTRUE(seed_semantics) || !isTRUE(seed_verbose)) {
    return(NULL)
  }

  semantic_code_scope <- match.arg(semantic_code_scope)
  scope_note <- switch(
    semantic_code_scope,
    factor = "Code-level semantic suggestions are limited to factor and low-cardinality character columns for this first pass.",
    all = "Code-level semantic suggestions are enabled for all inferred code lists in this run.",
    none = "Code-level semantic suggestions are skipped for this run."
  )

  paste(
    "Seeding semantic suggestions from online vocabularies.",
    "This may take a few minutes for wider tables.",
    scope_note,
    "Use {.code seed_semantics = FALSE} for the fastest first pass."
  )
}

.ms_create_sdp_update_note <- function(check_updates = interactive()) {
  if (!isTRUE(check_updates)) {
    return(NULL)
  }

  result <- tryCatch(
    check_for_updates(quiet = TRUE),
    error = function(e) NULL
  )

  if (is.null(result) || !inherits(result, "metasalmon_update_check")) {
    return(NULL)
  }
  if (!identical(result$status, "update_available") || !isTRUE(result$update_available)) {
    return(NULL)
  }

  latest_version <- result$latest_version %||% NA_character_
  install_command <- result$install_command %||% "remotes::install_github('salmon-data-mobilization/metasalmon')"
  if (is.na(latest_version) || !nzchar(latest_version)) {
    latest_version <- "newer"
  }

  # `latest_version` derives from the GitHub release tag and `install_command`
  # can come from the same payload, so both are remote-controlled and this
  # sprintf() result becomes a cli template downstream.
  sprintf(
    "A newer {.pkg metasalmon} release (%s) is available. Update later with {.code %s} if you want.",
    .ms_cli_escape(latest_version),
    .ms_cli_escape(install_command)
  )
}

.ms_normalize_resource_file_name <- function(file_name) {
  normalized <- gsub("\\\\", "/", trimws(as.character(file_name)[1]))
  normalized <- sub("^\\./", "", normalized)

  if (!nzchar(normalized)) {
    cli::cli_abort("{.field file_name} cannot be blank after normalization.")
  }
  if (grepl("^([A-Za-z]:)?/", normalized)) {
    cli::cli_abort("{.field file_name} must be a relative path inside the package, not an absolute path.")
  }
  if (grepl("(^|/)\\.\\.(/|$)", normalized)) {
    cli::cli_abort("{.field file_name} must not contain '..' path segments.")
  }
  if (grepl("(^|/)\\.?$", normalized)) {
    cli::cli_abort("{.field file_name} must name a file, and {.val {normalized}} names a folder.")
  }

  normalized
}

# One spelling for every path that names one file. The writer compares paths with
# it, and `tables.csv` keeps the spelling that it was given.
.ms_one_spelling <- function(file_name) {
  sub("^(\\./)+", "", gsub("/(\\./|/)+", "/", file_name))
}

# Delete these paths and no others. `unlink()` reads `[`, `*` and `?` as
# wildcards, so `data/s[1].csv` would delete `data/s1.csv` (hub item B-490).
.ms_unlink <- function(paths, recursive = FALSE, force = FALSE) {
  # `force` only on Windows. Elsewhere a file needs no mode of its own to be
  # deleted, and `force` gives mode 0777 to what a link points to, also outside
  # the package. `expand = FALSE` also turns off the expansion of `~`.
  force <- force && .Platform$OS.type == "windows"
  unlink(path.expand(paths), recursive = recursive, force = force, expand = FALSE)
}

# Delete a folder with everything in it, read-only folders too.
.ms_delete_folder <- function(folder) {
  .ms_unlink(folder, recursive = TRUE, force = TRUE)
  todo <- if (.Platform$OS.type == "windows") character() else folder[dir.exists(folder)]
  while (length(todo) > 0) {
    Sys.chmod(todo, "0700", use_umask = FALSE)
    inside <- list.files(todo, all.files = TRUE, full.names = TRUE, no.. = TRUE)
    # Not what a link points to, which can be outside the package.
    todo <- inside[dir.exists(inside) & !nzchar(Sys.readlink(inside))]
  }
  .ms_unlink(folder, recursive = TRUE, force = TRUE)
}

# Whether two paths inside the package at `path` name one file. macOS and Windows
# ignore case by default, so `data/A.csv` is `data/a.csv` there, and macOS also
# ignores how an accent is stored. Only the file system knows, so two paths that
# differ in nothing else are tried in a temporary folder. If that fails, the
# answer is TRUE, so that nothing is lost on a guess. `exists` is for tests.
.ms_same_file <- function(path, first, second, exists = file.exists) {
  first <- .ms_one_spelling(first)
  second <- .ms_one_spelling(second)
  if (identical(first, second)) {
    return(TRUE)
  }
  if (!identical(.ms_folded_path(first), .ms_folded_path(second))) {
    return(FALSE)
  }

  probe <- tempfile(".sdp-same-file-", tmpdir = path)
  on.exit(.ms_unlink(probe, recursive = TRUE, force = TRUE), add = TRUE)
  tried <- file.path(probe, first)
  dir.create(dirname(tried), recursive = TRUE, showWarnings = FALSE)
  if (!suppressWarnings(file.create(tried))) {
    return(TRUE)
  }
  exists(file.path(probe, second))
}

.ms_folded_path <- function(file) {
  stringi::stri_trans_casefold(stringi::stri_trans_nfc(.ms_one_spelling(file)))
}

# `files` with the name that each folder has on disk, or in an earlier one of
# `files`, where the file system takes the two for one folder (hub item B-495).
# With another name in `tables.csv`, a copy of the package cannot be read on Linux.
# `data` stays, because the writer and the readers use that name.
.ms_spell_folders <- function(path, files, on_disk = TRUE) {
  seen <- character()
  for (i in seq_along(files)) {
    parts <- strsplit(files[[i]], "/", fixed = TRUE)[[1]]
    for (end in seq_len(length(parts) - 1L)) {
      folder <- paste(parts[seq_len(end)], collapse = "/")
      if (parts[[end]] %in% c("", ".") || .ms_one_spelling(folder) == "data") {
        next
      }
      parent <- paste(c(parts[seq_len(end - 1L)], ""), collapse = "/")
      there <- if (on_disk) list.files(file.path(path, parent), all.files = TRUE, no.. = TRUE)
      # A name that is not text, such as one from an old ZIP file, is no match.
      there <- there[validUTF8(enc2utf8(as.character(there)))]
      if (parts[[end]] %in% there) {
        next
      }
      known <- c(paste0(rep(parent, length(there)), there), seen)
      at <- .ms_match_file(path, folder, known)
      if (is.na(at)) {
        seen <- c(seen, folder)
      } else {
        parts[[end]] <- basename(known[[at]])
      }
    }
    files[[i]] <- paste(parts, collapse = "/")
  }
  files
}

# `match()` for paths inside the package at `path`, by the file that each names.
.ms_match_file <- function(path, files, others) {
  folded <- .ms_folded_path(files)
  others_folded <- .ms_folded_path(others)
  vapply(seq_along(files), function(i) {
    for (j in which(others_folded == folded[[i]])) {
      if (.ms_same_file(path, others[[j]], files[[i]])) {
        return(j)
      }
    }
    NA_integer_
  }, 1L)
}

.ms_would_replace <- function(file, bytes) {
  file.exists(file) && !dir.exists(file) && !(
    file.size(file) == length(bytes) &&
      identical(readBin(file, "raw", length(bytes)), bytes)
  )
}

.ms_force_data_subdir <- function(file_name) {
  normalized <- gsub("\\\\", "/", file_name)
  normalized <- sub("^\\./", "", normalized)

  if (startsWith(normalized, "data/")) {
    return(normalized)
  }

  file.path("data", basename(normalized))
}

.ms_review_iri_prefix <- function() {
  "REVIEW: "
}

# Q63's ASCII-only marker is shared by each IRI reader. The explicit letter
# pairs and literal space/tab avoid locale-dependent case and whitespace rules.
.ms_review_iri_pattern <- function() {
  "^[ \t]*[Rr][Ee][Vv][Ii][Ee][Ww][ \t]*:"
}

.ms_is_review_iri <- function(x) {
  if (length(x) == 0L) {
    return(logical())
  }
  text <- as.character(x)
  !is.na(text) & grepl(.ms_review_iri_pattern(), text, perl = TRUE)
}

.ms_strip_review_iri <- function(x) {
  if (length(x) == 0) {
    return(x)
  }
  out <- as.character(x)
  marked <- .ms_is_review_iri(out)
  out[marked] <- sub(
    paste0(.ms_review_iri_pattern(), "[ \t]*"),
    "", out[marked], perl = TRUE
  )
  out
}

# Inspect decoded values only where the EML/ORE emitters put IRIs. Scanning
# every text node would mistake an abstract beginning "Review:" for an IRI;
# scanning every attribute would do the same to a term label. The serializer
# escapes an attribute tab as `&#9;`, so the decoded pass is still necessary.
# Keep the inherited exact `REVIEW:` whole-document check for older markers.
.ms_document_has_review_iri <- function(document, profile = c("eml", "ore")) {
  profile <- match.arg(profile)
  if (identical(profile, "eml")) {
    text_xpath <- paste(c(
      "//*[local-name()='annotation']/*[local-name()='propertyURI' or local-name()='valueURI']",
      "//*[local-name()='codeDefinition']/*[local-name()='source']",
      "//*[local-name()='distribution']/*[local-name()='online']/*[local-name()='url']",
      "//*[local-name()='userId'][@directory='https://orcid.org']",
      "//*[local-name()='otherEntity']/*[local-name()='alternateIdentifier'][@system='DataONE']"
    ), collapse = " | ")
    attribute_xpath <- paste(c(
      "/*[local-name()='eml']/@packageId",
      "/*[local-name()='eml']/@xsi:schemaLocation",
      "//*[local-name()='userId']/@directory"
    ), collapse = " | ")
    text_values <- xml2::xml_text(xml2::xml_find_all(document, text_xpath))
    attribute_values <- xml2::xml_text(xml2::xml_find_all(
      document, attribute_xpath,
      ns = c(xsi = "http://www.w3.org/2001/XMLSchema-instance")
    ))
    # schemaLocation is one namespace URI followed by its schema URI. Check
    # the second URI without trimming a leading newline or non-ASCII space
    # into Q63's narrower ASCII marker spelling.
    schema_location <- xml2::xml_attr(xml2::xml_root(document), "schemaLocation")
    if (!is.na(schema_location)) {
      second_uri <- sub("^[ \t]*[^ \t]+[ \t]", "", schema_location, perl = TRUE)
      if (!identical(second_uri, schema_location)) {
        text_values <- c(text_values, second_uri)
      }
    }
  } else {
    attribute_values <- xml2::xml_text(xml2::xml_find_all(
      document,
      "//@rdf:about | //@rdf:resource | //@rdf:datatype",
      ns = c(rdf = "http://www.w3.org/1999/02/22-rdf-syntax-ns#")
    ))
    text_values <- character()
  }
  any(.ms_is_review_iri(c(text_values, attribute_values))) ||
    grepl("REVIEW:", as.character(document), fixed = TRUE)
}

.ms_mark_reviewed_dictionary_iris <- function(dict, original_dict, suggestions, strategy = c("top", "llm")) {
  dict <- tibble::as_tibble(dict)
  original_dict <- tibble::as_tibble(original_dict)
  suggestions <- tibble::as_tibble(suggestions)
  strategy <- match.arg(strategy)

  if (nrow(dict) == 0 || nrow(suggestions) == 0) {
    return(dict)
  }

  iri_fields <- intersect(
    c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri", "statistical_modifier_iri"),
    names(dict)
  )
  if (length(iri_fields) == 0) {
    return(dict)
  }

  review_rows <- suggestions %>%
    dplyr::filter(
      .data$target_scope == "column",
      .data$target_sdp_file == "column_dictionary.csv",
      .data$target_sdp_field %in% iri_fields,
      !is.na(.data$iri),
      .data$iri != ""
    )

  if (identical(strategy, "llm")) {
    if (!"llm_selected" %in% names(review_rows)) {
      return(dict)
    }
    review_rows <- dplyr::filter(review_rows, !is.na(.data$llm_selected) & .data$llm_selected)
  }

  if (nrow(review_rows) == 0) {
    return(dict)
  }

  for (i in seq_len(nrow(review_rows))) {
    field <- review_rows$target_sdp_field[[i]]
    row_idx <- which(
      as.character(dict$dataset_id) == as.character(review_rows$dataset_id[[i]]) &
        as.character(dict$table_id) == as.character(review_rows$table_id[[i]]) &
        as.character(dict$column_name) == as.character(review_rows$column_name[[i]])
    )
    if (length(row_idx) != 1L) {
      next
    }

    old_value <- .ms_scalar_text(original_dict[[field]][row_idx])
    new_value <- .ms_scalar_text(dict[[field]][row_idx])
    expected <- .ms_scalar_text(review_rows$iri[[i]])

    if (!nzchar(expected) || !identical(new_value, expected)) {
      next
    }
    if (nzchar(old_value)) {
      next
    }

    dict[[field]][row_idx] <- paste0(.ms_review_iri_prefix(), expected)
  }

  dict
}

.ms_write_sdp_review_readme <- function(
  pkg_path,
  dataset_id,
  has_suggestions = TRUE,
  has_codes = FALSE,
  has_review_prefill = FALSE
) {
  review_issue_urls <- c(
    "- Shared cross-organization/domain term request (salmon-domain): https://github.com/salmon-data-mobilization/salmon-domain-ontology/issues/new/choose",
    "- DFO-specific policy/operations term request (gcdfo / DFO salmon ontology): https://github.com/dfo-pacific-science/dfo-salmon-ontology/issues/new/choose"
  )

  checklist <- c(
    if (isTRUE(has_suggestions)) {
      paste(
        "Decide the semantic IRIs:  review <- review_semantics(pkg_path)",
        "Print `review` to see each unfilled slot with its ranked candidates and their definitions.",
        "Each candidate prints the exact accept_suggestion() call that takes it -- paste the one you want.",
        "If no candidate fits, use the printed reject_suggestion(..., reason = \"...\") call; the reason is recorded in the package."
      )
    } else {
      paste(
        "No semantic_suggestions.csv was written for this package, so there is no shortlist to review.",
        "Set an IRI you already know with set_sdp_column(pkg_path, \"<column>\", term_iri = \"...\"),",
        "or request a new term rather than forcing a bad match."
      )
    },
    if (isTRUE(has_suggestions)) {
      "Write those decisions into the package:  apply_sdp_semantics(pkg_path, review)"
    },
    paste(
      "Fill in the free text and any remaining gaps:  review_metadata(pkg_path)",
      "It lists every field that still blocks validation -- placeholders, blank required fields,",
      "and required IRIs no candidate was ever found for -- and prints the set_sdp_*() call that fills each one.",
      "Replace the <...> in the printed call with the real value and paste it."
    ),
    if (isTRUE(has_codes)) {
      "If metadata/codes.csv exists, confirm the coded values with set_sdp_code(pkg_path, \"<column>\", \"<code>\", ...)."
    },
    "Validate:  validate_salmon_datapackage(pkg_path, require_iris = TRUE). It passes only once every placeholder and REVIEW marker is gone.",
    "If you need EDH XML after review, rebuild it from the finalized package with write_edh_xml_from_sdp(pkg_path).",
    "Share the whole package folder (or a zip of the whole folder) so the metadata and data stay together."
  )
  checklist <- checklist[nzchar(trimws(checklist))]
  checklist_lines <- paste0("[ ] ", seq_along(checklist), ". ", checklist)

  lines <- c(
    "Salmon Data Package Review Checklist",
    "",
    sprintf("Dataset ID: %s", dataset_id),
    "",
    "Do this review in R. Every step below prints the exact call for the next one,",
    "so pasting those calls into a script leaves a record of what you decided and why --",
    "which is the one thing editing the CSVs in a spreadsheet cannot give you.",
    "",
    "Throughout, pkg_path is the folder this file is in:",
    "  pkg_path <- \"<path to this folder>\"",
    "",
    "Checklist:",
    checklist_lines,
    "",
    "If you need a new ontology term, route it here:",
    review_issue_urls,
    "",
    if (isTRUE(has_review_prefill)) {
      "Any IRI beginning with 'REVIEW:' is a draft this package wrote for you; accepting it in review_semantics() removes the prefix."
    },
    "The authoritative files are metadata/column_dictionary.csv and metadata/tables.csv; semantic_suggestions.csv is the evidence trail, including the decision and reason once you apply them.",
    "",
    "Editing metadata/*.csv in a spreadsheet still works and is still supported. It is the fallback,",
    "not the recommended path: a spreadsheet edit leaves no record of why a term was chosen.",
    "If you do use one, save the files back as CSV, then rewrite the package before validating it,",
    "so that datapackage.json agrees with them:",
    "  pkg <- read_salmon_datapackage(pkg_path)",
    "  write_salmon_datapackage(pkg$resources, pkg$dataset, pkg$tables, pkg$dictionary,",
    "                           codes = pkg$codes, path = pkg_path, overwrite = TRUE)",
    "Guide: https://salmon-data-mobilization.github.io/metasalmon/articles/post-review-package-publication.html"
  )
  # Rendered to bytes before anything on disk is touched, then installed by
  # staged-sibling rename (backlog #111). An annotated copy of this file is not
  # reproducible by re-running `create_sdp()`, so an abort mid-rewrite used to
  # destroy the one artifact here a user can have edited.
  .ms_sdp_extension_atomic_write(
    .ms_sdp_extension_text_bytes(lines),
    file.path(pkg_path, "README-review.txt")
  )
}

# Metadata fields still holding a `MISSING METADATA:` / `MISSING DESCRIPTION:`
# marker. Reported as "file.field" so a user can go straight to the cell.
.ms_collect_unresolved_placeholders <- function(pkg) {
  found <- character()
  targets <- list(
    dataset.csv = pkg$dataset,
    tables.csv = pkg$tables,
    column_dictionary.csv = pkg$dictionary,
    # The strict path scans codes for the same markers, so omitting it here
    # would have left part of the default-mode behaviour silently conditional
    # on `require_iris`.
    codes.csv = pkg$codes
  )
  for (file_name in names(targets)) {
    tbl <- targets[[file_name]]
    if (is.null(tbl) || nrow(tbl) == 0L) {
      next
    }
    for (column in names(tbl)) {
      hits <- vapply(tbl[[column]], .ms_is_review_placeholder, logical(1), USE.NAMES = FALSE)
      if (any(hits)) {
        found <- c(found, sprintf("%s$%s", file_name, column))
      }
    }
  }
  sort(unique(found), method = "radix")
}

# Column names that look like data values rather than variable names.
#
# Tidy data puts each variable in a column; a spreadsheet habit puts each *year*
# in a column. The SDP's four metadata levels describe columns and rows, so a
# table shaped like a matrix has nothing for them to describe — but the package
# accepted it silently, which is worse than rejecting it.
#
# A heuristic, and deliberately a warning rather than an error: the SDP may
# accept untidy data, it must simply stop implying it checked. Two shapes, both
# needing at least three columns so an ordinary `x2`/`x3` pair is not flagged:
# bare year-like names, and a shared prefix with numeric suffixes.
.ms_detect_wide_columns <- function(column_names) {
  names_chr <- trimws(as.character(column_names))
  names_chr <- names_chr[!is.na(names_chr) & nzchar(names_chr)]
  if (length(names_chr) < 3L) {
    return(character())
  }

  year_like <- names_chr[grepl("^[Xx]?(19|20)[0-9]{2}$", names_chr)]
  if (length(year_like) >= 3L) {
    return(sort(year_like, method = "radix"))
  }

  # A shared stem with numeric tails: count_1998, count_1999, count_2000.
  stems <- sub("[_.-]?[0-9]+$", "", names_chr)
  numeric_tail <- stems != names_chr
  if (!any(numeric_tail)) {
    return(character())
  }
  tally <- table(stems[numeric_tail])
  repeated <- names(tally)[tally >= 3L]
  if (length(repeated) == 0L) {
    return(character())
  }
  sort(names_chr[numeric_tail & stems %in% repeated], method = "radix")
}

.ms_is_review_placeholder <- function(x) {
  text <- .ms_scalar_text(x)
  nzchar(text) && grepl("^\\s*(MISSING METADATA|MISSING DESCRIPTION|REVIEW REQUIRED)\\s*:", text, ignore.case = TRUE)
}

.ms_table_target_query_context <- function(row) {
  parts <- c(
    observation_unit = if ("observation_unit" %in% names(row) && !.ms_is_review_placeholder(row$observation_unit)) .ms_scalar_text(row$observation_unit) else "",
    description = if ("description" %in% names(row) && !.ms_is_review_placeholder(row$description)) .ms_scalar_text(row$description) else "",
    table_label = if ("table_label" %in% names(row)) .ms_scalar_text(row$table_label) else "",
    table_id = if ("table_id" %in% names(row)) .ms_scalar_text(row$table_id) else ""
  )

  basis <- names(parts)[match(TRUE, nzchar(parts), nomatch = 0)]
  if (length(basis) == 0 || identical(basis, 0L)) {
    basis <- ""
  }

  list(
    basis = basis,
    context = trimws(paste(parts[nzchar(parts)], collapse = " "))
  )
}

.ms_table_text_tokens <- function(x) {
  text <- tolower(.ms_scalar_text(x))
  text <- gsub("[^a-z0-9]+", " ", text)
  tokens <- unlist(strsplit(text, "\\s+"))
  tokens <- tokens[nzchar(tokens)]
  stop_words <- c(
    "the", "and", "for", "with", "from", "into", "table", "tables", "data", "dataset",
    "metadata", "missing", "review", "required", "describe", "what", "each", "row", "rows",
    "main", "records", "record", "values", "value", "observation", "unit", "identifier", "code", "field"
  )
  tokens[!(tokens %in% stop_words) & (nchar(tokens) >= 3 | tokens %in% c("cu", "id"))]
}

.ms_table_suggestion_is_compatible <- function(suggestion, table_row, strategy = c("top", "llm")) {
  strategy <- match.arg(strategy)
  query_basis <- if ("target_query_basis" %in% names(suggestion)) .ms_scalar_text(suggestion$target_query_basis) else ""
  query_context <- if ("target_query_context" %in% names(suggestion)) .ms_scalar_text(suggestion$target_query_context) else ""

  if (!nzchar(query_basis) || !nzchar(query_context)) {
    derived <- .ms_table_target_query_context(table_row)
    if (!nzchar(query_basis)) {
      query_basis <- derived$basis
    }
    if (!nzchar(query_context)) {
      query_context <- derived$context
    }
  }

  allowed_bases <- c("observation_unit", "description", "table_label", "table_id")
  if (!query_basis %in% allowed_bases) {
    return(FALSE)
  }

  label <- .ms_scalar_text(suggestion$label)
  if (!nzchar(label) || .ms_is_review_placeholder(label) || grepl("\\b(missing|metadata|review required)\\b", label, ignore.case = TRUE)) {
    return(FALSE)
  }

  match_type <- tolower(.ms_scalar_text(suggestion$match_type))
  if (!nzchar(match_type) || !grepl("^label", match_type)) {
    return(FALSE)
  }

  if ("score" %in% names(suggestion)) {
    score <- suppressWarnings(as.numeric(suggestion$score[[1]]))
    if (!is.na(score) && score < 0.75) {
      return(FALSE)
    }
  }

  context_tokens <- unique(.ms_table_text_tokens(query_context))
  label_tokens <- unique(.ms_table_text_tokens(label))
  if (length(context_tokens) == 0 || length(label_tokens) == 0) {
    return(FALSE)
  }

  length(intersect(context_tokens, label_tokens)) > 0
}

.ms_apply_table_semantic_suggestions <- function(table_meta,
                                               suggestions,
                                               strategy = c("top", "llm"),
                                               min_llm_confidence = NULL,
                                               overwrite = FALSE,
                                               mark_review = FALSE) {
  table_meta <- .ms_normalize_table_meta(table_meta)
  suggestions <- tibble::as_tibble(suggestions)
  strategy <- match.arg(strategy)

  if (nrow(table_meta) == 0 || nrow(suggestions) == 0) {
    return(table_meta)
  }

  required_cols <- c("target_scope", "target_sdp_file", "target_sdp_field", "iri")
  if (!all(required_cols %in% names(suggestions))) {
    return(table_meta)
  }

  table_suggestions <- suggestions %>%
    dplyr::mutate(.row_id = dplyr::row_number()) %>%
    dplyr::filter(
      .data$target_scope == "table",
      .data$target_sdp_file == "tables.csv",
      .data$target_sdp_field == "observation_unit_iri",
      !is.na(.data$iri),
      .data$iri != ""
    ) %>%
    dplyr::arrange(.data$.row_id)

  if (identical(strategy, "llm")) {
    if (!"llm_selected" %in% names(table_suggestions)) {
      return(table_meta)
    }
    table_suggestions <- dplyr::filter(table_suggestions, !is.na(.data$llm_selected) & .data$llm_selected)
    if (!is.null(min_llm_confidence)) {
      table_suggestions <- dplyr::filter(
        table_suggestions,
        !is.na(.data$llm_confidence) & .data$llm_confidence >= min_llm_confidence
      )
    }
  }

  if (nrow(table_suggestions) == 0) {
    return(table_meta)
  }

  key_cols <- intersect(c("dataset_id", "table_id"), names(table_suggestions))
  if (length(key_cols) == 0) {
    return(table_meta)
  }

  out <- table_meta
  for (row_id in seq_len(nrow(out))) {
    existing_iri <- .ms_scalar_text(out$observation_unit_iri[row_id])
    if (!isTRUE(overwrite) && nzchar(existing_iri)) {
      next
    }

    matches <- rep(TRUE, nrow(table_suggestions))
    for (key in key_cols) {
      row_value <- out[[key]][row_id]
      if (!is.na(row_value) && nzchar(as.character(row_value))) {
        matches <- matches & !is.na(table_suggestions[[key]]) & as.character(table_suggestions[[key]]) == as.character(row_value)
      }
    }

    candidate_rows <- which(matches)
    if (length(candidate_rows) == 0) {
      next
    }

    candidate_rows <- candidate_rows[vapply(candidate_rows, function(i) {
      .ms_table_suggestion_is_compatible(
        table_suggestions[i, , drop = FALSE],
        out[row_id, , drop = FALSE],
        strategy = strategy
      )
    }, logical(1))]
    if (length(candidate_rows) == 0) {
      next
    }

    suggestion <- table_suggestions[candidate_rows[[1]], , drop = FALSE]
    observation_unit_iri <- suggestion$iri[[1]]
    if (isTRUE(mark_review)) {
      observation_unit_iri <- paste0(.ms_review_iri_prefix(), observation_unit_iri)
    }
    out$observation_unit_iri[row_id] <- observation_unit_iri
    if ("observation_unit" %in% names(out) && "label" %in% names(suggestion)) {
      suggestion_label <- as.character(suggestion$label[[1]] %||% "")
      if (!is.na(suggestion_label) && nzchar(trimws(suggestion_label))) {
        existing_label <- as.character(out$observation_unit[row_id] %||% "")
        missing_label <- is.na(existing_label) | trimws(existing_label) == "" |
          grepl("^\\s*(MISSING METADATA|MISSING DESCRIPTION|REVIEW REQUIRED)\\s*:", existing_label, ignore.case = TRUE)
        if (isTRUE(missing_label)) {
          out$observation_unit[row_id] <- trimws(suggestion_label)
        }
      }
    }
  }

  out
}
