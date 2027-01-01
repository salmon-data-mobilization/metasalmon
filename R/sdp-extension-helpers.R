# Shared SDP extension-file plumbing -----------------------------------------
#
# The `.ms_sdp_extension_*` family is the hardened I/O layer shared by every
# module that writes an SDP metadata extension resource (observation
# structures, KNB publication, reproducibility manifests, and the sdp-0.2.0
# methods migration): symlink-refusing path resolution, closed-schema CSV
# read/validation, and crash-safe atomic multi-file writes with rollback.
# It lived in sdp-methods.R until sdp-0.3.0 removed the methods registry;
# the helpers moved here unchanged because the other consumers remain.

.ms_sdp_extension_abort <- function(message, ..., .envir = parent.frame()) {
  cli::cli_abort(message, ..., .envir = .envir)
}

.ms_sdp_extension_root <- function(path) {
  if (length(path) != 1L || is.na(path) || !nzchar(path) || !dir.exists(path)) {
    .ms_sdp_extension_abort(
      "{.arg path} must name one existing Salmon Data Package directory."
    )
  }
  if (.ms_sdp_extension_is_symlink(path)) {
    .ms_sdp_extension_abort(
      "{.arg path} must not be a symlink; refusing an unsafe SDP root."
    )
  }
  normalizePath(path, winslash = "/", mustWork = TRUE)
}

.ms_sdp_extension_is_blank <- function(value) {
  is.na(value) | !nzchar(trimws(as.character(value)))
}

.ms_sdp_extension_is_absolute_iri <- function(value) {
  value <- as.character(value)
  valid <- !.ms_sdp_extension_is_blank(value) &
    .ms_absolute_iri_shape(value) &
    !.ms_is_review_iri(value)
  web <- valid & grepl("^https?:", value, ignore.case = TRUE)
  # No `perl = TRUE`: keep the same TRE engine as the shape check above. The
  # shared predicate already rejects the explicit Unicode whitespace that
  # TRE's POSIX class misses under LC_CTYPE=C, before this authority check runs.
  valid[web] <- grepl(
    "^https?://[^/[:space:]]+",
    value[web],
    ignore.case = TRUE
  )
  valid
}

.ms_sdp_extension_is_symlink <- function(path) {
  # `Sys.readlink("link/")` returns an empty value on macOS even when `link`
  # itself is a symbolic link. Strip only trailing directory separators so we
  # inspect the caller's package-root entry without rejecting harmless
  # symlinks elsewhere in the absolute path (for example /var -> /private/var).
  lexical <- path.expand(as.character(path))
  lexical <- sub("[/\\\\]+$", "", lexical, perl = TRUE)
  if (!nzchar(lexical)) {
    lexical <- .Platform$file.sep
  } else if (grepl("^[A-Za-z]:$", lexical)) {
    lexical <- paste0(lexical, "/")
  }
  target <- Sys.readlink(lexical)
  !is.na(target) && nzchar(target)
}

.ms_sdp_extension_assert_safe_directory <- function(root, relative_directory,
                                                     create = FALSE) {
  parts <- strsplit(relative_directory, "/", fixed = TRUE)[[1]]
  current <- root
  for (part in parts) {
    current <- file.path(current, part)
    if (.ms_sdp_extension_is_symlink(current)) {
      .ms_sdp_extension_abort(
        "Refusing an SDP metadata path that traverses symlink {.file {current}}."
      )
    }
    if (file.exists(current) && !dir.exists(current)) {
      .ms_sdp_extension_abort(
        "Expected SDP metadata directory but found a file at {.file {current}}."
      )
    }
    if (!dir.exists(current) && isTRUE(create)) {
      if (!dir.create(current, showWarnings = FALSE)) {
        .ms_sdp_extension_abort(
          "Could not create SDP metadata directory {.file {current}}."
        )
      }
    }
    if (dir.exists(current)) {
      normalized <- normalizePath(current, winslash = "/", mustWork = TRUE)
      if (!identical(normalized, root) &&
          !startsWith(normalized, paste0(root, "/"))) {
        .ms_sdp_extension_abort(
          "SDP metadata directory resolves outside the package root and is unsafe."
        )
      }
    }
  }
  invisible(current)
}

.ms_sdp_extension_assert_safe_file <- function(root, relative_path,
                                                must_exist = TRUE) {
  directory <- dirname(relative_path)
  .ms_sdp_extension_assert_safe_directory(
    root,
    directory,
    create = FALSE
  )
  path <- file.path(root, relative_path)
  if (.ms_sdp_extension_is_symlink(path)) {
    .ms_sdp_extension_abort(
      "Refusing SDP metadata symlink {.file {path}}."
    )
  }
  if (isTRUE(must_exist) && (!file.exists(path) || dir.exists(path))) {
    .ms_sdp_extension_abort(
      "Missing SDP metadata file {.file {relative_path}}."
    )
  }
  if (file.exists(path)) {
    normalized <- normalizePath(path, winslash = "/", mustWork = TRUE)
    if (!startsWith(normalized, paste0(root, "/"))) {
      .ms_sdp_extension_abort(
        "SDP metadata file resolves outside the package root and is unsafe."
      )
    }
  }
  path
}

.ms_sdp_extension_atomic_write_set <- function(writes, validate = NULL) {
  if (!is.list(writes) || length(writes) == 0L ||
      is.null(names(writes)) || any(!nzchar(names(writes))) ||
      anyDuplicated(names(writes))) {
    .ms_sdp_extension_abort(
      "Atomic SDP metadata writes require a named, non-empty set of files."
    )
  }
  if (!is.null(validate) && !is.function(validate)) {
    .ms_sdp_extension_abort("{.arg validate} must be a function or NULL.")
  }

  paths <- names(writes)
  stages <- backups <- rep(NA_character_, length(paths))
  installed <- rep(FALSE, length(paths))
  original_exists <- file.exists(paths)
  names(stages) <- names(backups) <- names(installed) <- paths

  cleanup <- function() {
    .ms_unlink(c(stages, backups)[!is.na(c(stages, backups))])
  }
  on.exit(cleanup(), add = TRUE)

  # Prepare every replacement before moving any current file out of the way.
  # A malformed descriptor, unwritable directory, or serialization error thus
  # cannot leave a partial methods/structure extension behind.
  for (index in seq_along(paths)) {
    path <- paths[[index]]
    if (!is.raw(writes[[index]])) {
      .ms_sdp_extension_abort(
        "Atomic SDP metadata content for {.file {path}} must be raw bytes."
      )
    }
    if (!dir.exists(dirname(path))) {
      .ms_sdp_extension_abort(
        "Atomic SDP metadata directory {.file {dirname(path)}} does not exist."
      )
    }
    if (.ms_sdp_extension_is_symlink(path)) {
      .ms_sdp_extension_abort(
        "Refusing to atomically replace SDP metadata symlink {.file {path}}."
      )
    }
    if (file.exists(path) && dir.exists(path)) {
      .ms_sdp_extension_abort(
        "Expected SDP metadata file but found a directory at {.file {path}}."
      )
    }
    # `tmpdir = dirname(path)`: the stage is a SIBLING of the target, so the
    # install below is a rename within one filesystem rather than a cross-device
    # copy. It is also why HARD links need no separate guard here, and why
    # `create_sdp()` could retire `.ms_replace_create_output()` -- that helper
    # unlinked first because `Sys.readlink()` does not see a hard link and
    # writing through one truncates a shared inode outside the package (backlog
    # #111). Nothing on this path ever opens the destination: the bytes go to a
    # fresh inode, and the install replaces a directory entry. An external hard
    # link keeps the original inode, with its original content.
    #
    # What the rename does NOT buy: `writeBin()` is not followed by an fsync,
    # because base R exposes none. This is atomic against an aborted call, which
    # is every abort point #111 and #96 enumerated, and not durable against a
    # machine crash, where a visible rename can outrun the staged data blocks.
    # Stated here rather than left implied by the word "atomic".
    # *Retires when:* the package can fsync a file, at which point the stage is
    # synced before the rename and this paragraph loses its second half.
    stages[[index]] <- tempfile(
      pattern = paste0(".", basename(path), "-stage-"),
      tmpdir = dirname(path)
    )
    tryCatch(
      .ms_write_bytes(writes[[index]], stages[[index]]),
      error = function(error) {
        .ms_sdp_extension_abort(
          "Could not stage SDP metadata file {.file {path}}: {conditionMessage(error)}"
        )
      }
    )
  }

  rollback <- function() {
    for (index in rev(seq_along(paths))) {
      path <- paths[[index]]
      if (isTRUE(installed[[index]]) && file.exists(path)) {
        .ms_unlink(path)
      }
      backup <- backups[[index]]
      if (!is.na(backup) && file.exists(backup)) {
        if (file.exists(path)) {
          .ms_unlink(path)
        }
        if (!file.rename(backup, path)) {
          # Detach the backup from the cleanup list and name it. `cleanup()`
          # unlinks every backup it still knows about, which would destroy the
          # only surviving copy of the original in exactly the case where the
          # restore already failed.
          backups[[index]] <<- NA_character_
          warning(
            sprintf(
              "Could not restore SDP metadata backup for '%s'; the original bytes are preserved at '%s'.",
              path,
              backup
            ),
            call. = FALSE
          )
        }
      }
    }
  }

  tryCatch(
    {
      for (index in seq_along(paths)) {
        path <- paths[[index]]
        if (isTRUE(original_exists[[index]])) {
          backups[[index]] <- tempfile(
            pattern = paste0(".", basename(path), "-backup-"),
            tmpdir = dirname(path)
          )
          if (!file.rename(path, backups[[index]])) {
            .ms_sdp_extension_abort(
              "Could not preserve existing SDP metadata file {.file {path}}."
            )
          }
        }
        if (!file.rename(stages[[index]], path)) {
          .ms_sdp_extension_abort(
            "Could not atomically install SDP metadata file {.file {path}}."
          )
        }
        installed[[index]] <- TRUE
        stages[[index]] <- NA_character_
      }
      if (!is.null(validate)) {
        validate()
      }
    },
    error = function(error) {
      rollback()
      stop(error)
    }
  )

  .ms_unlink(backups[!is.na(backups)])
  backups[] <- NA_character_
  invisible(paths)
}

.ms_sdp_extension_atomic_write <- function(bytes, path) {
  writes <- list(bytes)
  names(writes) <- path
  .ms_sdp_extension_atomic_write_set(writes)
  invisible(path)
}

# `na = ""` is the SDP metadata convention; the package writer's data
# resources pass `.ms_csv_na_token()` instead (see the round-trip rationale at
# its call site in `write_salmon_datapackage()`).
#
# With one thread, because `readr::write_csv()` is not safe with more. A thread
# that converts text marked as latin1 uses the memory of R at the same time as
# the others, and rows get the text of other rows without an error.
# *Retires when:* `vroom::vroom_write()` converts text before it starts threads.
#
# With `OutDec = "."` for the call. `vroom::vroom_write()` 1.7.1 makes a text
# of its number of buffer lines and reads it back, so under
# `options(OutDec = ",")` each file gave the warning "NAs introduced by
# coercion" (hub B-591). The numbers in the file do not follow the option.
# *Retires when:* `vroom::vroom_write()` gives no such warning under the option.
.ms_sdp_extension_csv_bytes <- function(rows, na = "") {
  .ms_rendered_bytes(function(con) {
    rlang::with_options(
      OutDec = ".",
      readr::write_csv(rows, con, na = na, num_threads = 1)
    )
  })
}

# The bytes that `write` gives to a connection. In memory, and not through a
# temporary file: on a full disk that file is cut short, and nobody says so.
.ms_rendered_bytes <- function(write) {
  con <- rawConnection(raw(), open = "wb")
  on.exit(close(con), add = TRUE)
  write(con)
  rawConnectionValue(con)
}

# `writeBin()` that fails on a full disk. By itself it gives a warning there, and
# leaves a file that is cut short, which would then replace a good one.
.ms_write_bytes <- function(bytes, file) {
  writeBin(bytes, file)
  if (!identical(file.size(file), as.double(length(bytes)))) {
    cli::cli_abort("Only a part of the file could be written. The disk may be full.")
  }
}

# Render a character vector to the bytes `writeLines(useBytes = TRUE)` would
# have written. Through the real writer rather than
# `charToRaw(paste(...))`, because the caller's lines can interpolate user text
# of unknown encoding and `paste()` would re-encode it: the guarantee wanted
# here is byte-identity with the writer these files used before the rewrite
# became atomic, and the only way to guarantee that is to use the writer.
# (`.ms_package_ownership_bytes()` in `R/package-helpers.R` can assert
# byte-identity in a comment instead, because its content is a fixed ASCII
# literal.)
.ms_sdp_extension_text_bytes <- function(lines) {
  .ms_rendered_bytes(function(con) writeLines(lines, con, useBytes = TRUE))
}

.ms_sdp_extension_json_bytes <- function(value) {
  json <- jsonlite::toJSON(
    value,
    auto_unbox = TRUE,
    pretty = TRUE,
    null = "null",
    na = "null",
    digits = NA
  )
  charToRaw(enc2utf8(paste0(json, "\n")))
}

.ms_sdp_extension_read_csv <- function(root, relative_path, columns,
                                       column_types) {
  path <- .ms_sdp_extension_assert_safe_file(root, relative_path)
  rows <- tryCatch(
    {
      # The cells as text first, as each reader of a package has them, and
      # then the types of `column_types`.
      text <- .ms_read_csv(path, trim_ws = FALSE)
      rows <- readr::type_convert(text, col_types = column_types, na = "", trim_ws = FALSE)
      # `readr::type_convert()` wraps a whole number that is too large for an
      # integer of R, with no message: 4294967298 becomes 2. Such a cell is a
      # missing value, which it is for `readr::read_csv()`, and the check of
      # the column then refuses it.
      for (name in names(rows)[vapply(rows, is.integer, logical(1))]) {
        same <- rows[[name]] == suppressWarnings(as.numeric(text[[name]]))
        rows[[name]][!same %in% TRUE] <- NA
      }
      rows
    },
    error = function(error) {
      .ms_sdp_extension_abort(
        "Could not parse {.file {relative_path}}: {conditionMessage(error)}"
      )
    }
  )
  rows <- tibble::as_tibble(rows)
  if (!identical(names(rows), columns)) {
    .ms_sdp_extension_abort(c(
      "{.file {relative_path}} does not have the exact SDP schema.",
      "x" = "Expected columns, in order: {.field {columns}}.",
      "x" = "Found columns: {.field {names(rows)}}."
    ))
  }
  rows
}

.ms_sdp_extension_validate_closed_rows <- function(rows, columns, label) {
  if (!inherits(rows, "data.frame")) {
    .ms_sdp_extension_abort("{.arg {label}} must be a data frame.")
  }
  missing <- setdiff(columns, names(rows))
  extra <- setdiff(names(rows), columns)
  if (length(missing) > 0L || length(extra) > 0L) {
    .ms_sdp_extension_abort(c(
      "{.arg {label}} must match the exact SDP schema.",
      "x" = if (length(missing) > 0L) "Missing: {.field {missing}}." else NULL,
      "x" = if (length(extra) > 0L) "Unexpected: {.field {extra}}." else NULL
    ))
  }
  tibble::as_tibble(rows[, columns, drop = FALSE])
}

.ms_sdp_extension_dataset_id <- function(root) {
  dataset_path <- .ms_sdp_extension_assert_safe_file(
    root,
    "metadata/dataset.csv"
  )
  dataset <- .ms_read_metadata_csv(dataset_path)
  if (!"dataset_id" %in% names(dataset) || nrow(dataset) != 1L ||
      .ms_sdp_extension_is_blank(dataset$dataset_id[[1]])) {
    .ms_sdp_extension_abort(
      "{.file metadata/dataset.csv} must contain one non-empty {.field dataset_id}."
    )
  }
  as.character(dataset$dataset_id[[1]])
}

.ms_sdp_extension_resource <- function(name, path, title, description,
                                       schema_file) {
  list(
    profile = "tabular-data-resource",
    name = name,
    path = path,
    title = title,
    description = description,
    schema = .ms_sdp_metadata_resource_schema(name, schema_file)
  )
}

.ms_sdp_extension_descriptor_bytes <- function(root, resources, metadata) {
  descriptor_path <- file.path(root, "datapackage.json")
  if (.ms_sdp_extension_is_symlink(descriptor_path)) {
    .ms_sdp_extension_abort(
      "Refusing to replace symlinked {.file datapackage.json}."
    )
  }
  if (!file.exists(descriptor_path)) {
    return(NULL)
  }
  descriptor <- tryCatch(
    jsonlite::read_json(descriptor_path, simplifyVector = FALSE),
    error = function(error) {
      .ms_sdp_extension_abort(
        "Could not parse {.file datapackage.json}: {conditionMessage(error)}"
      )
    }
  )
  # `descriptor` is the parsed file, so each of its keys, and the `name` and
  # the `path` of an entry of `resources`, is read by its whole name, with
  # `[[` (hub item B-526; see `.ms_descriptor_is_data_table()`). `$` on a list
  # also answers for the one longer name that starts with the text. So an
  # entry that a person added, with only a `pathNote` or a `nameNote` equal to
  # the path or the name of a file written here, was taken for the old entry
  # of that file and left out. That holds for the nested assignments too:
  # `descriptor$sdp$metadata[[field]] <- x` READS `descriptor$sdp` and then
  # `$metadata` first, so with no `sdp` key a `sdpNote` was written a second
  # time, as `sdp`, and with no `metadata` key in `sdp` a `metadataNote` was
  # written a second time, as `metadata`. `resources` and `metadata` are the
  # two arguments, which the package builds, and are not parsed JSON.
  existing <- descriptor[["resources"]] %||% list()
  managed_names <- purrr::map_chr(resources, ~ .x$name)
  managed_paths <- purrr::map_chr(resources, ~ .x$path)
  existing <- purrr::keep(existing, function(resource) {
    !(resource[["name"]] %||% "") %in% managed_names &&
      !(resource[["path"]] %||% "") %in% managed_paths
  })
  descriptor$resources <- c(existing, resources)
  descriptor$sdp <- descriptor[["sdp"]] %||% list()
  descriptor[["sdp"]]$metadata <- descriptor[["sdp"]][["metadata"]] %||% list()
  for (field in names(metadata)) {
    descriptor[["sdp"]][["metadata"]][[field]] <- metadata[[field]]
  }
  .ms_sdp_extension_json_bytes(descriptor)
}

# `descriptor` is the parsed file and `expected` is an entry that the package
# builds. The `resources` of the file and the `path` of each entry are read by
# their whole names (hub item B-526): with `$`, an added entry with only a
# `pathNote` equal to the path of the file was counted as a second entry for
# that file, and validation refused the package.
.ms_sdp_extension_validate_descriptor_resource <- function(descriptor,
                                                            expected) {
  resources <- descriptor[["resources"]] %||% list()
  matches <- purrr::keep(resources, function(resource) {
    identical(resource[["path"]] %||% NULL, expected$path)
  })
  if (length(matches) != 1L) {
    .ms_sdp_extension_abort(
      "{.file datapackage.json} must declare exactly one resource for {.file {expected$path}}."
    )
  }
  actual <- matches[[1]]
  for (field in c("name", "path", "profile", "schema")) {
    if (!identical(actual[[field]] %||% NULL, expected[[field]])) {
      .ms_sdp_extension_abort(
        "{.file datapackage.json} resource {.file {expected$path}} field {.field {field}} must be {.val {expected[[field]]}}."
      )
    }
  }
  invisible(TRUE)
}
