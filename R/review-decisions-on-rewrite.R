# The review decisions of a `semantic_suggestions.csv`, and how `create_sdp()`
# puts a new shortlist in the place of an old one without the loss of them
# (issue #371). metasalmonpy has the same rule in `_recorded_decisions()` and
# `_install_suggestions()` (metasalmonpy issue #166): the file names are the
# same, and so are the texts of the warnings.

# The review decisions in the `semantic_suggestions.csv` at `suggestions_path`:
# one text for each row with a decision. `character()` is a file with no
# decision, and `NULL` is a file that cannot be read in full, so nobody knows.
#
# A file counts as one with no decision only where its header proves it.
# `create_sdp()` writes a shortlist with the column `iri` and no column
# `decision`, and the review adds that column (`apply_sdp_semantics()`,
# `ingest_semantic_assessments()`). So a first line that is the header of a
# shortlist and does not have the word is the proof, and the rows of such a
# file are not read. A first line that is no such header proves nothing: it
# can be a title, a comment or `sep=,` above the header, or the first part of
# a header in two lines, and the column can be below it. A header that has the
# word and gives no decision is a proof only where the reader read each row
# with no warning and each column name is one that this package writes.
#
# `not_selected` marks a row beside the one that was accepted, so it is no
# decision of its own.
.ms_recorded_decisions <- function(suggestions_path) {
  # The bytes of the file, as the reader of a CSV file has them
  # (`.ms_csv_bytes()`). NULL is a file that R cannot read, and also a packed
  # one or one that is too long for one vector: the header of those is not
  # looked at. The warning of base R for a file that does not open stops here.
  unpacked <- tryCatch(
    suppressWarnings(suppressMessages(.ms_csv_bytes(suggestions_path))),
    error = function(error) NULL
  )
  if (is.null(unpacked$bytes) || unpacked$packed) {
    return(NULL)
  }

  # The header: the first line of the text, which is the line that the reader
  # takes for it (`.ms_csv_text()`).
  text <- .ms_csv_text(unpacked$bytes)
  if (length(text$bytes) == 0L) {
    # No line with text, so no column: an empty file is an old shortlist.
    return(character())
  }
  header <- grepRaw("^[^\r\n]*", text$bytes, value = TRUE)
  # The line must be a plain list of cells, with or without the word. A line
  # that is none does not say which columns the file has: with a quote that
  # does not close there, the header goes on in the next line, as in
  # `"dataset<line end>id",table_id,decision`, or it is damaged.
  if (!.ms_csv_plain_cells(header)) {
    return(NULL)
  }
  # The word is looked for in any case, so that `Decision` has it too. The
  # letters are spelled out: `ignore.case` follows the locale, and `I` is not
  # `i` in each of them.
  decision_word <- "[Dd][Ee][Cc][Ii][Ss][Ii][Oo][Nn]"
  if (length(grepRaw(decision_word, header)) == 0L) {
    # No such column in this line. That is an old shortlist only where the line
    # is the header of one: a cell of it is `iri`, with or without quotes and
    # white space at its ends. The cells before that one are whole cells, so
    # `iri` after a comma in a name in quotes is no such cell. Whatever the rows
    # look like, the file then has no decision. Each other line can be above
    # the header that has the column, so nobody knows.
    cell <- "([^\",]*|\"([^\"]|\"\")*\")"
    iri_cell <- "([ \t]*iri[ \t]*|\"[ \t]*iri[ \t]*\")"
    shortlist_header <- paste0("^(", cell, ",)*", iri_cell, "(,|$)")
    return(if (length(grepRaw(shortlist_header, header)) > 0L) character() else NULL)
  }
  # From here the header has the word, so the file can hold decisions.

  # Whether the file has text after the header. A read with no row is then a
  # read that lost the rows.
  text_after <- length(grepRaw("[^ \t\r\n]", text$bytes, offset = length(header) + 1L)) > 0L

  # The reader stops for a file whose rows it cannot tell apart, such as one
  # with a quote that does not close: nobody knows what such a file holds. For
  # a row with too few cells, with a value that has no column or with blank
  # cells that have none, it gives a warning and the rows, and a decision can
  # be in the wrong column or left out. So a warning puts the read in doubt.
  # The warning stops here: the caller says in its own words what the doubt
  # does to the file.
  in_doubt <- FALSE
  decisions <- tryCatch(
    withCallingHandlers(
      {
        # `valid_utf8 = FALSE`: a byte that is not UTF-8 in a label or a reason
        # is no cause to count the file as one with no decision.
        # `leave_out_extra`: a decision in a row with a value too many is
        # still read, with the warning.
        # `suppressMessages()`: the reader gives a message for a column name
        # that it changes, such as an empty one, and the caller has its own
        # words.
        rows <- suppressMessages(
          .ms_read_metadata_csv(suggestions_path, valid_utf8 = FALSE, damage = "leave_out_extra")
        )
        in_doubt <- in_doubt || (nrow(rows) == 0L && text_after)

        # The column names. The reader gives a name that is there twice as
        # `decision...5` and `decision...6`, so neither is `decision`. The
        # bytes are compared, because a name can be text that is not UTF-8.
        columns <- names(rows)
        has_word <- grepl(decision_word, columns, useBytes = TRUE)
        # The names with the word that this package writes to the file:
        # `llm_decision` comes with the suggestions of a model review, and the
        # review adds the other two. Another name with the word, such as
        # `Decision`, `decision...5` or a whole header that is one cell because
        # it has `;` between its names, can be the column of the decisions in a
        # form that this package does not read. So can a header with a reason
        # and no decision. A read that shows no name with the word did not
        # read the header that has it.
        in_doubt <- in_doubt || !any(has_word) ||
          any(has_word & !columns %in% c("decision", "decision_reason", "llm_decision")) ||
          ("decision_reason" %in% columns && !"decision" %in% columns)

        if (sum(columns == "decision") == 1L) {
          values <- trimws(as.character(rows[["decision"]]))
          values[!is.na(values) & nzchar(values) & values != "not_selected"]
        } else {
          character()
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
# read in full can hold decisions too, so it is kept in the same way.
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
    "could not be read in full and can hold review decisions"
  } else {
    "records {length(decisions)} review decision{?s}"
  }

  if (is.null(suggestions)) {
    # No new file wants the name, so the old file stays as it is.
    # Where decisions were read, the way back to them: the metadata of this
    # call is new, and the file still has what the person accepted. A file that
    # could not be read in full has no such way, so it gets no such line.
    cli::cli_warn(c(
      paste0("{.file semantic_suggestions.csv} ", holds, ", so it stays in the package."),
      "i" = "This call made no new suggestions, and the file is from before it.",
      if (!is.null(decisions)) {
        c("i" = "The new metadata does not have the decisions: {.code review_semantics(pkg_path, include_filled = TRUE)} shows them, and {.code apply_sdp_semantics()} writes them again.")
      },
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

# Whether `line`, the first line with text of a CSV file, is a plain list of
# cells: text with no quote and no comma, or text in quotes where each quote
# inside is there twice. White space beside a cell in quotes makes it no such
# list, and so does a NUL byte, which would end the text for the expression.
#
# `.ms_recorded_decisions()` asks, and it is stricter than the reader on
# purpose (`.ms_csv_quotes()`): the reader takes `5" pipe` for a name with a
# quote in it, and a name in quotes can go on in the next line there. A line
# that is no plain list is not known to be the whole header.
.ms_csv_plain_cells <- function(line) {
  cell <- "([^\",]*|\"([^\"]|\"\")*\")"
  cells <- paste0("^", cell, "(,", cell, ")*$")
  !any(line == as.raw(0x00)) && length(grepRaw(cells, line)) > 0L
}
