# The review decisions of a `semantic_suggestions.csv`, and how `create_sdp()`
# puts a new shortlist in the place of an old one without the loss of them
# (issue #371). metasalmonpy has the same rule in `_recorded_decisions()` and
# `_install_suggestions()` (metasalmonpy issue #166): the file names are the
# same, and so are the texts of the warnings.

# The review decisions in the `semantic_suggestions.csv` at `suggestions_path`:
# one text for each row with a decision. `character()` is a file with no
# decision, and `NULL` is a file that cannot be read, so nobody knows.
#
# `not_selected` marks a row beside the one that was accepted, so it is no
# decision of its own.
.ms_recorded_decisions <- function(suggestions_path) {
  # readr does not stop for each damaged file. For a quote that does not close,
  # it gives the rest of the file as one cell, with a warning, and the rows with
  # the decisions are then in that cell and not in the column (measured with
  # readr 2.2.0). So a warning puts the read in doubt. The warning stops here:
  # the caller says in its own words what the doubt does to the file.
  in_doubt <- FALSE
  decisions <- tryCatch(
    withCallingHandlers(
      {
        # `valid_utf8 = FALSE`: a byte that is not UTF-8 in a label or a reason
        # is no cause to count the file as one with no decision.
        rows <- .ms_read_metadata_csv(suggestions_path, valid_utf8 = FALSE)
        # A second question to readr, in case it has a problem and gave no
        # warning for it.
        in_doubt <- in_doubt || nrow(readr::problems(rows)) > 0L
        if (!"decision" %in% names(rows)) {
          # Also an empty file: it has no column.
          character()
        } else {
          values <- trimws(as.character(rows$decision))
          values[!is.na(values) & nzchar(values) & values != "not_selected"]
        }
      },
      warning = function(warning) {
        in_doubt <<- TRUE
        invokeRestart("muffleWarning")
      }
    ),
    error = function(error) NULL
  )
  # The decisions that were read are decisions, with or without a doubt. A
  # doubt and no decision is a file that can hide one.
  if (in_doubt && length(decisions) == 0L) {
    return(NULL)
  }
  decisions
}

# Put the shortlist of this call in the place of the last one. `suggestions` is
# the bytes of the new file, or `NULL` where this call has no shortlist. The
# answer is whether the package has a `semantic_suggestions.csv` afterwards.
#
# An old shortlist with no decision goes, because it is out of date after the
# rewrite. A file with review decisions is the work of a person, so it stays,
# or a copy of it does where a new file takes its name. A file that cannot be
# read can hold decisions too, so it is kept in the same way.
#
# `prune = TRUE` is not a matter for this function: the writer has deleted the
# old file by then, after the warning of `.ms_warn_pruning_recorded_decisions()`.
.ms_install_suggestions <- function(path, suggestions = NULL) {
  # A folder with this name is no review file. It is left to the two branches
  # below, as before: the writer refuses it, and the delete does nothing.
  decisions <- if (file.exists(path) && !dir.exists(path)) {
    .ms_recorded_decisions(path)
  } else {
    character()
  }

  if (!is.null(decisions) && length(decisions) == 0L) {
    # Nothing to keep. This is the behaviour of each release before the repair.
    if (!is.null(suggestions)) {
      .ms_sdp_extension_atomic_write(suggestions, path)
    } else if (file.exists(path)) {
      # A delete is atomic for one file, and the atomic writer has no delete.
      .ms_unlink(path, force = TRUE)
    }
    return(!is.null(suggestions))
  }

  # What the old file holds, as a part of a cli template. No text from the file
  # or from an error is in it: only the number of the decisions.
  holds <- if (is.null(decisions)) {
    "could not be read, so it can hold review decisions"
  } else {
    "records {length(decisions)} review decision{?s}"
  }

  if (is.null(suggestions)) {
    # No new file wants the name, so the old file stays as it is.
    cli::cli_warn(c(
      paste0("{.file semantic_suggestions.csv} ", holds, ", so it stays in the package."),
      "i" = "This call made no new suggestions, and the file is from before it.",
      "i" = "Delete the file if you do not need it."
    ))
    return(TRUE)
  }

  # The first name that no file has: `-reviewed.csv`, then `-reviewed-2.csv`,
  # and so on. A saved copy is never replaced. A link that points to nothing
  # has the name too, and `file.exists()` does not see it.
  number <- 1L
  repeat {
    saved <- if (number == 1L) {
      "semantic_suggestions-reviewed.csv"
    } else {
      sprintf("semantic_suggestions-reviewed-%d.csv", number)
    }
    saved_path <- file.path(dirname(path), saved)
    if (!file.exists(saved_path) && !.ms_sdp_extension_is_symlink(saved_path)) {
      break
    }
    number <- number + 1L
  }

  # The copy first: where it cannot be written, the call stops here and the old
  # file is still there. Only then does the new file take the name.
  .ms_sdp_extension_atomic_write(readBin(path, "raw", file.size(path)), saved_path)
  .ms_sdp_extension_atomic_write(suggestions, path)
  cli::cli_warn(c(
    paste0("The {.file semantic_suggestions.csv} of before this call ", holds, "."),
    "i" = "It is now {.file {saved}}, and {.file semantic_suggestions.csv} has the new suggestions.",
    "i" = "The new metadata does not have the decisions: record them again where they still hold."
  ))
  TRUE
}
