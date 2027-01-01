# Issue #371: `create_sdp(overwrite = TRUE)` deleted or replaced a
# `semantic_suggestions.csv` that records review decisions, and said nothing.
# `prune` was at its default, `FALSE`, whose help says that only the files of
# the writer are replaced.
#
# The rule (`.ms_install_suggestions()`, R/review-decisions-on-rewrite.R):
#   * no new suggestions: the file stays as it is, with a warning;
#   * new suggestions: the old file is first saved beside them, as
#     `semantic_suggestions-reviewed.csv`, then `-reviewed-2.csv`, and so on;
#   * a file that cannot be read in full can hold decisions, so it is kept in
#     the same way. A file counts as one with no decision only where its header
#     proves it: the first line is the header of a shortlist, with a cell `iri`,
#     and has no `decision` (`.ms_recorded_decisions()`);
#   * a file with no decision goes as before, and `prune = TRUE` deletes as
#     before, after a warning that names each file with decisions.
#
# These are the cases of metasalmonpy's `tests/test_create_sdp_review_decisions.py`
# (metasalmonpy issue #166), with the same file names and the same texts.
#
# Each test goes through `create_sdp()` and compares the bytes of the files, so
# that it fails on an expectation for the code of before the repair, and not on
# a function that is not there. No test uses the network: `find_terms()` is a
# stub, and `check_updates` is `FALSE`.

# The search of `test-create-sdp-sidecar-atomicity.R`, which a test file cannot
# read from there: one hit for each role, from no network.
review_decisions_search <- function(query, role = NA_character_,
                                    sources = c("smn", "gcdfo", "ols", "nvs"), ...) {
  hit <- function(label, iri, definition, score) {
    tibble::tibble(
      label = label, iri = iri, source = "smn", ontology = "smn", role = as.character(role),
      match_type = "label_exact", definition = definition, score = score
    )
  }
  switch(
    as.character(role),
    variable = hit(
      "Spawner Abundance", "https://w3id.org/smn/SpawnerAbundance",
      "Mature salmon returning to spawn in a stream reach.", 4.9
    ),
    property = hit("Abundance", "https://w3id.org/smn/Abundance", "A count property.", 4.1),
    entity = hit("Spawner", "https://w3id.org/smn/Spawner", "A mature salmon.", 4.0),
    unit = hit("Count", "http://qudt.org/vocab/unit/NUM", "A dimensionless count.", 3.9),
    tibble::tibble()
  )
}

# Write the package at `root`, with new suggestions (`seed = TRUE`) or without.
# The answer is each warning that names `semantic_suggestions.csv`, on one line
# and as cli shows it in a test: a file name in quotes, and `i` for a bullet.
# The attribute `all` has each warning of the call.
review_decisions_write <- function(root, seed = FALSE, ...) {
  said <- character()
  withCallingHandlers(
    suppressMessages(with_mocked_bindings(
      find_terms = review_decisions_search,
      create_sdp(
        list(counts = data.frame(site = c("A", "B"), fish = c(12, 20))),
        path = root,
        dataset_id = "demo",
        seed_semantics = seed,
        seed_verbose = FALSE,
        check_updates = FALSE,
        ...
      )
    )),
    warning = function(warning) {
      said <<- c(said, gsub("\\s+", " ", cli::ansi_strip(conditionMessage(warning))))
      invokeRestart("muffleWarning")
    }
  )
  structure(grep("semantic_suggestions.csv", said, fixed = TRUE, value = TRUE), all = said)
}

# A new package with no suggestions, in a folder that goes with the test.
review_decisions_package <- function(env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "pkg")
  first <- review_decisions_write(root)
  stopifnot(length(attr(first, "all")) == 0L, !file.exists(file.path(root, "semantic_suggestions.csv")))
  root
}

# The bytes of a text, and a file with those bytes. Bytes and not lines: the
# claim is that the file is the one that the person left.
review_decisions_bytes <- function(...) charToRaw(paste0(...))
review_decisions_put <- function(root, bytes, name = "semantic_suggestions.csv") {
  writeBin(bytes, file.path(root, name))
}

# Each file of the package whose name starts with `semantic_suggestions`, as
# its bytes. In C order, so that the order is the same on each machine. A link
# that points to nothing is no file, and has no bytes.
review_decisions_shortlists <- function(root) {
  files <- sort(list.files(root, pattern = "^semantic_suggestions"), method = "radix")
  files <- files[file.exists(file.path(root, files))]
  stats::setNames(
    lapply(file.path(root, files), function(file) readBin(file, "raw", file.size(file))),
    files
  )
}

# The files that a test expects, in the order of `review_decisions_shortlists()`.
review_decisions_files <- function(...) {
  files <- list(...)
  # `as.character()`: no file at all has no names, and that is no vector to sort.
  names <- sort(as.character(names(files)), method = "radix")
  stats::setNames(files[names], names)
}

review_decisions_header <- "dataset_id,table_id,column_name,iri,decision,decision_reason\n"
review_decisions_accepted <- review_decisions_bytes(
  review_decisions_header,
  "demo,counts,fish,https://example.org/x,accept,checked by a person\n"
)

# The texts after the first line of each warning of the repair. A file that
# stays has one more line where its decisions were read: the way back to them.
review_decisions_stays_in_doubt <- paste(
  "i This call made no new suggestions, and the file is from before it.",
  "i Delete the file if you do not need it."
)
review_decisions_stays <- paste(
  "i This call made no new suggestions, and the file is from before it.",
  "i The new metadata does not have the decisions:",
  "`review_semantics(pkg_path, include_filled = TRUE)` shows them, and",
  "`apply_sdp_semantics()` writes them again.",
  "i Delete the file if you do not need it."
)
# The first line for a file that cannot be read in full, and the last line of
# the warning of `prune = TRUE`.
review_decisions_in_doubt <- "could not be read in full and can hold review decisions"
review_decisions_copy_first <- "i Copy it first if you want to keep the record of what was accepted and why."

# The column `term_iri` of the dictionary of the package, by column name.
review_decisions_term_iris <- function(root) {
  dictionary <- readr::read_csv(
    file.path(root, "metadata", "column_dictionary.csv"),
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  stats::setNames(dictionary$term_iri, dictionary$column_name)
}

# Run `code`, and give how often readr was asked to read a file that starts
# with `bytes`: as a path, or as the bytes themselves. readr does not get such
# a file here: the call stops instead. readr 2.2.0 with vroom 1.7.1 ends the R
# session for some of these headers, and no test can report the end of R. So a
# regression is a number above 0, in a process that is still there.
review_decisions_readr_reads <- function(bytes, code) {
  read_csv <- readr::read_csv
  reads <- 0L
  starts_with <- function(input) {
    length(input) >= length(bytes) && identical(input[seq_along(bytes)], bytes)
  }
  with_mocked_bindings(
    read_csv = function(file, ...) {
      input <- if (is.raw(file)) {
        file
      } else if (is.character(file) && length(file) == 1L && file.exists(file) && !dir.exists(file)) {
        readBin(file, "raw", file.size(file))
      } else {
        raw()
      }
      if (starts_with(input)) {
        reads <<- reads + 1L
        stop("readr must not get this file")
      }
      read_csv(file, ...)
    },
    .package = "readr",
    code
  )
  reads
}
review_decisions_saved <- function(name) {
  paste0(
    "i It is now '", name, "', and 'semantic_suggestions.csv' has the new suggestions. ",
    "i The new metadata does not have the decisions: record them again where they still hold."
  )
}

test_that("a file with decisions stays where no new suggestions are made", {
  root <- review_decisions_package()
  review_decisions_put(root, review_decisions_accepted)

  # Two rewrites: the file that stayed must stay again.
  for (rewrite in 1:2) {
    said <- review_decisions_write(root, overwrite = TRUE)
    expect_identical(
      as.character(said),
      paste(
        "'semantic_suggestions.csv' records 1 review decision, so it stays in the package.",
        review_decisions_stays
      )
    )
    expect_identical(
      review_decisions_shortlists(root),
      review_decisions_files(semantic_suggestions.csv = review_decisions_accepted)
    )
  }

  # The README is about the package as it is: the file is there, so the review
  # steps are too. `review_semantics(pkg_path, include_filled = TRUE)` shows the
  # decisions of the file, and `apply_sdp_semantics()` writes them again.
  readme <- paste(readLines(file.path(root, "README-review.txt")), collapse = "\n")
  expect_false(grepl("No semantic_suggestions.csv was written", readme, fixed = TRUE))
  expect_true(grepl("review <- review_semantics(pkg_path)", readme, fixed = TRUE))
  expect_true(grepl("apply_sdp_semantics(pkg_path, review)", readme, fixed = TRUE))
})

test_that("a file with decisions is saved beside the new suggestions", {
  root <- review_decisions_package()
  expect_identical(as.character(review_decisions_write(root, seed = TRUE, overwrite = TRUE)), character())
  new <- review_decisions_shortlists(root)[["semantic_suggestions.csv"]]
  expect_true(length(new) > 0L)

  second <- c(
    review_decisions_accepted,
    review_decisions_bytes("demo,counts,site,https://example.org/z,reject,not this\n")
  )

  # The first file with decisions gets the plain name.
  review_decisions_put(root, review_decisions_accepted)
  expect_identical(
    as.character(review_decisions_write(root, seed = TRUE, overwrite = TRUE)),
    paste(
      "The 'semantic_suggestions.csv' of before this call records 1 review decision.",
      review_decisions_saved("semantic_suggestions-reviewed.csv")
    )
  )
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(
      semantic_suggestions.csv = new,
      `semantic_suggestions-reviewed.csv` = review_decisions_accepted
    )
  )

  # The second gets the next name, and the first copy is not replaced.
  review_decisions_put(root, second)
  expect_identical(
    as.character(review_decisions_write(root, seed = TRUE, overwrite = TRUE)),
    paste(
      "The 'semantic_suggestions.csv' of before this call records 2 review decisions.",
      review_decisions_saved("semantic_suggestions-reviewed-2.csv")
    )
  )
  kept <- review_decisions_files(
    semantic_suggestions.csv = new,
    `semantic_suggestions-reviewed.csv` = review_decisions_accepted,
    `semantic_suggestions-reviewed-2.csv` = second
  )
  expect_identical(review_decisions_shortlists(root), kept)

  # Another rewrite leaves the saved files, and says nothing: the new
  # suggestions have no decision.
  expect_identical(as.character(review_decisions_write(root, seed = TRUE, overwrite = TRUE)), character())
  expect_identical(review_decisions_shortlists(root), kept)
})

test_that("a saved name that a link has is not used", {
  skip_on_os("windows")
  root <- review_decisions_package()
  # A link that points to nothing has the name, and `file.exists()` does not
  # see it. The writer would refuse to replace it, and the decisions would stop
  # the call for each rewrite.
  link <- file.path(root, "semantic_suggestions-reviewed.csv")
  skip_if_not(file.symlink(file.path(root, "not-there.csv"), link))
  review_decisions_put(root, review_decisions_accepted)

  expect_identical(
    as.character(review_decisions_write(root, seed = TRUE, overwrite = TRUE)),
    paste(
      "The 'semantic_suggestions.csv' of before this call records 1 review decision.",
      review_decisions_saved("semantic_suggestions-reviewed-2.csv")
    )
  )
  expect_identical(Sys.readlink(link), file.path(root, "not-there.csv"))
  expect_identical(
    review_decisions_shortlists(root)[["semantic_suggestions-reviewed-2.csv"]],
    review_decisions_accepted
  )
})

test_that("an old shortlist with no decision goes as before", {
  # This is the behaviour of before the repair, and it must not change: such a
  # file is out of date after the rewrite, and nobody made it by hand.
  olds <- list(
    # An empty cell, and the mark of a row beside the accepted one.
    blank_and_not_selected = review_decisions_bytes(
      review_decisions_header,
      "demo,counts,fish,https://example.org/x,,\n",
      "demo,counts,fish,https://example.org/y,not_selected,\n"
    ),
    no_decision_column = review_decisions_bytes("column_name,iri\nfish,https://example.org/x\n"),
    empty_file = raw()
  )
  for (case in names(olds)) {
    root <- review_decisions_package()
    old <- olds[[case]]

    # No new suggestions: the file goes, with no warning.
    review_decisions_put(root, old)
    said <- review_decisions_write(root, overwrite = TRUE)
    expect_identical(attr(said, "all"), character(), info = case)
    expect_identical(review_decisions_shortlists(root), review_decisions_files(), info = case)

    # New suggestions: they replace the file, with no warning and no copy.
    review_decisions_put(root, old)
    said <- review_decisions_write(root, seed = TRUE, overwrite = TRUE)
    expect_identical(attr(said, "all"), character(), info = case)
    now <- review_decisions_shortlists(root)
    expect_identical(names(now), "semantic_suggestions.csv", info = case)
    expect_false(identical(now[[1]], old), info = case)
  }
})

test_that("a file that cannot be read in full can hold decisions", {
  # readr read each of these with a warning and no error, and gave one row
  # with no decision: the rest of the file is one cell. Before the repair such a
  # file was deleted. The reader of this package now stops for each of them
  # (`.ms_read_csv()`), and the check takes that stop for a doubt.
  damaged <- list(
    # The quote that does not close is before the decision of its own row.
    quote_before_the_decision = review_decisions_bytes(
      review_decisions_header,
      "demo,counts,fish,\"https://example.org/x,accept,checked\n"
    ),
    # The quote is in the last cell of a row with no decision, and the row
    # after it has one.
    quote_before_the_next_row = review_decisions_bytes(
      review_decisions_header,
      "demo,counts,fish,https://example.org/x,,\"not sure\n",
      "demo,counts,site,https://example.org/y,accept,checked\n"
    )
  )
  for (case in names(damaged)) {
    root <- review_decisions_package()
    old <- damaged[[case]]
    review_decisions_put(root, old)

    said <- review_decisions_write(root, overwrite = TRUE)
    expect_identical(
      as.character(said),
      paste0(
        "'semantic_suggestions.csv' ", review_decisions_in_doubt, ", so it stays in the package. ",
        review_decisions_stays_in_doubt
      ),
      info = case
    )
    # No warning of the reader passes the check: the one above is the only one.
    expect_identical(attr(said, "all"), as.character(said), info = case)
    expect_identical(
      review_decisions_shortlists(root),
      review_decisions_files(semantic_suggestions.csv = old),
      info = case
    )

    # With new suggestions, the file is saved as one with decisions is.
    said <- review_decisions_write(root, seed = TRUE, overwrite = TRUE)
    expect_identical(
      as.character(said),
      paste0(
        "The 'semantic_suggestions.csv' of before this call ", review_decisions_in_doubt, ". ",
        review_decisions_saved("semantic_suggestions-reviewed.csv")
      ),
      info = case
    )
    expect_identical(attr(said, "all"), as.character(said), info = case)
    expect_identical(
      review_decisions_shortlists(root)[["semantic_suggestions-reviewed.csv"]],
      old,
      info = case
    )
  }
})

test_that("the decisions of a damaged file that can be read are counted", {
  # A row with more cells than the header: the reader warns, and still gives
  # the decision. The file is one with decisions, and not one that cannot be
  # read.
  root <- review_decisions_package()
  old <- review_decisions_bytes(
    review_decisions_header,
    "demo,counts,fish,https://example.org/x,accept,checked,one cell,too many\n"
  )
  review_decisions_put(root, old)

  said <- review_decisions_write(root, overwrite = TRUE)
  expect_identical(
    as.character(said),
    paste(
      "'semantic_suggestions.csv' records 1 review decision, so it stays in the package.",
      review_decisions_stays
    )
  )
  expect_identical(attr(said, "all"), as.character(said))
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(semantic_suggestions.csv = old)
  )
})

test_that("the warning of the reader for blank cells with no column stops at the check (B-651)", {
  # A sheet writes commas at the end of each row, so each row has blank cells
  # with no column. The reader of this package leaves them out, with a warning
  # of its own that names the rows. The check takes that warning for a doubt,
  # as each other one, and the caller hears only what the file holds.
  root <- review_decisions_package()
  # The decision was read, so the file is one with decisions.
  old <- review_decisions_bytes(
    review_decisions_header,
    "demo,counts,fish,https://example.org/x,accept,checked,,\n"
  )
  review_decisions_put(root, old)
  said <- review_decisions_write(root, overwrite = TRUE)
  expect_identical(
    attr(said, "all"),
    paste(
      "'semantic_suggestions.csv' records 1 review decision, so it stays in the package.",
      review_decisions_stays
    )
  )
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(semantic_suggestions.csv = old)
  )

  # With no decision in a column, the doubt keeps the file.
  old <- review_decisions_bytes(
    review_decisions_header,
    "demo,counts,fish,https://example.org/x,,,,\n"
  )
  review_decisions_put(root, old)
  said <- review_decisions_write(root, overwrite = TRUE)
  expect_identical(
    attr(said, "all"),
    paste0(
      "'semantic_suggestions.csv' ", review_decisions_in_doubt, ", so it stays in the package. ",
      review_decisions_stays_in_doubt
    )
  )
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(semantic_suggestions.csv = old)
  )
})

test_that("a copy that cannot be written leaves the old file", {
  root <- review_decisions_package()
  review_decisions_put(root, review_decisions_accepted)

  # A full disk for the copy only. The copy is first, so the call stops before
  # the new file takes the name.
  real_write <- .ms_sdp_extension_atomic_write
  expect_error(
    with_mocked_bindings(
      .ms_sdp_extension_atomic_write = function(bytes, path) {
        if (grepl("reviewed", basename(path), fixed = TRUE)) {
          stop("No space left on device")
        }
        real_write(bytes, path)
      },
      review_decisions_write(root, seed = TRUE, overwrite = TRUE)
    ),
    "No space left on device"
  )
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(semantic_suggestions.csv = review_decisions_accepted)
  )
})

test_that("prune still deletes after its warning", {
  # As before the repair: `prune = TRUE` is a request for a clean folder, and
  # its warning comes before the delete. The warning names each file with
  # decisions that goes: the shortlist, and a copy that an earlier call saved.
  root <- review_decisions_package()
  review_decisions_put(root, review_decisions_accepted)
  review_decisions_put(root, review_decisions_accepted, "semantic_suggestions-reviewed.csv")

  said <- review_decisions_write(root, overwrite = TRUE, prune = TRUE)
  expect_identical(
    as.character(said),
    paste(
      "`prune = TRUE` is about to delete 'semantic_suggestions.csv', which records 1 review decision.",
      "`prune = TRUE` is about to delete 'semantic_suggestions-reviewed.csv',",
      "saved by an earlier call because of its review decisions.",
      review_decisions_copy_first
    )
  )
  expect_identical(attr(said, "all"), as.character(said))
  expect_identical(review_decisions_shortlists(root), review_decisions_files())
})

# The file shapes of the two reviews of the first repair. Each can have the
# decision of a person, and readr gives none as a value of a column `decision`.
# `readr = FALSE`: the header is no plain list of cells, so readr must not get
# the file. `quote_that_ended_r` ended the R session before this repair.
review_decisions_row <- "demo,counts,fish,https://example.org/x,accept,checked by a person\n"
review_decisions_shapes <- list(
  semicolons = list(bytes = review_decisions_bytes(
    gsub(",", ";", paste0(review_decisions_header, review_decisions_row), fixed = TRUE)
  )),
  tabs = list(bytes = review_decisions_bytes(
    gsub(",", "\t", paste0(review_decisions_header, review_decisions_row), fixed = TRUE)
  )),
  each_line_in_quotes = list(bytes = review_decisions_bytes(
    "\"dataset_id,table_id,column_name,iri,decision,decision_reason\"\n",
    "\"demo,counts,fish,https://example.org/x,accept,checked by a person\"\n"
  )),
  decision_with_a_capital = list(bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,Decision,decision_reason\n", review_decisions_row
  )),
  # No other name of this header has the word, so the capital alone must find
  # it. A search for `decision` in small letters would take this line for the
  # header of an old shortlist, and the file would go.
  decision_with_a_capital_alone = list(bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,Decision\n",
    "demo,counts,fish,https://example.org/x,accept\n"
  )),
  decision_twice = list(bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,decision,decision\n", review_decisions_row
  )),
  reason_and_no_decision = list(bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,verdict,decision_reason\n", review_decisions_row
  )),
  quote_at_the_end_of_the_header = list(readr = FALSE, bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,decision,decision_reason\"\n", review_decisions_row
  )),
  quote_inside_a_name = list(readr = FALSE, bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,deci\"sion,decision_reason\n", review_decisions_row
  )),
  quote_that_ended_r = list(readr = FALSE, bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,iri,\"decision,decision_reason\n", review_decisions_row
  )),
  # A name in quotes that goes over two lines. The first line has one quote and
  # not the word: the word is in the second line, which is header too. So the
  # line is tested as a plain list of cells before the word is looked for, and
  # a quote that does not close there makes it none.
  name_over_two_lines = list(readr = FALSE, bytes = review_decisions_bytes(
    "\"dataset\nid\",table_id,column_name,iri,decision,decision_reason\n", review_decisions_row
  )),
  # Each shape above with `readr = FALSE` has one quote in its first line, so
  # a count of the quotes would keep it from readr too. This one has two, and
  # the word. Only the test for a plain list of cells keeps it from readr:
  # `a"b` is a cell with a quote inside and none around it.
  two_quotes_and_no_plain_list = list(readr = FALSE, bytes = review_decisions_bytes(
    "a\"b,\"decision\nx,accept\n"
  )),
  # Two quotes and not the word. The line is no plain list of cells, so it is
  # not known to be the whole header, and the file can be no old shortlist.
  header_with_two_quotes = list(readr = FALSE, bytes = review_decisions_bytes(
    "column_name,i\"r\"i,label\nfish,https://example.org/x,Spawner\n"
  )),
  # `iri` after a comma in a name in quotes is a part of that name, and no
  # cell. So the line is not the header of a shortlist.
  iri_inside_a_name_in_quotes = list(bytes = review_decisions_bytes(
    "\"column_name,iri\",label\nfish,Spawner\n"
  )),
  # A line above the header. It has no `decision`, and the header below it has
  # the column. Such a line is the header of no shortlist, because no cell of
  # it is `iri`. Before the second repair each of these files went, and the
  # call said nothing.
  excel_hint_above_the_header = list(bytes = review_decisions_bytes(
    "sep=,\n", review_decisions_header, review_decisions_row
  )),
  title_above_the_header = list(bytes = review_decisions_bytes(
    "My review of the counts table\n", review_decisions_header, review_decisions_row
  )),
  comment_above_the_header = list(bytes = review_decisions_bytes(
    "# reviewed 2026-12-30\n", review_decisions_header, review_decisions_row
  )),
  # An empty row of a sheet.
  commas_above_the_header = list(bytes = review_decisions_bytes(
    ",,,,,\n", review_decisions_header, review_decisions_row
  )),
  # The first line is a part of the header, and `iri` is in the second part.
  header_in_two_lines = list(bytes = review_decisions_bytes(
    "dataset_id,table_id,column_name,\niri,decision,decision_reason\n", review_decisions_row
  )),
  # `iri` between two commas of a name in quotes is a part of that name too,
  # and no cell.
  iri_in_the_middle_of_a_name_in_quotes = list(bytes = review_decisions_bytes(
    "\"column_name,iri,label\",x\nfish,accept\n"
  )),
  # A name in quotes that goes on in the second line, where the word is. The
  # first line, `column_name,iri,"my`, has a cell `iri` and not the word. It is
  # no plain list of cells, so it is not the header of an old shortlist.
  decision_in_a_name_over_two_lines = list(readr = FALSE, bytes = review_decisions_bytes(
    "column_name,iri,\"my\ndecision\"\nfish,https://example.org/x,accept\n"
  )),
  # The header ends with a line feed, and each row with a carriage return, so
  # the rows are one line with eleven cells. readr gave no row for this file,
  # and the reader of this package gives one, with a warning for its values
  # with no column.
  mixed_line_ends = list(bytes = review_decisions_bytes(
    review_decisions_header,
    "demo,counts,site,https://example.org/y,,\r",
    "demo,counts,fish,https://example.org/x,accept,checked\r"
  )),
  # The decision is in a cell with no column, in a last line with no line end.
  # readr lost such a line in some files, and the reader of this package gives
  # it, with a warning for the value.
  last_line_with_no_end_and_a_cell_too_many = list(bytes = review_decisions_bytes(
    review_decisions_header, "demo,counts,fish,https://example.org/x,,,accept"
  ))
)

test_that("a file whose first line does not prove that it has no decision stays", {
  for (case in names(review_decisions_shapes)) {
    shape <- review_decisions_shapes[[case]]
    old <- shape$bytes
    # With no new suggestions, and then with them.
    for (seed in c(FALSE, TRUE)) {
      root <- review_decisions_package()
      review_decisions_put(root, old)
      info <- paste(case, if (seed) "with new suggestions" else "with no new suggestions")

      if (isFALSE(shape$readr)) {
        reads <- review_decisions_readr_reads(
          old,
          said <- review_decisions_write(root, seed = seed, overwrite = TRUE)
        )
        expect_identical(reads, 0L, info = info)
      } else {
        said <- review_decisions_write(root, seed = seed, overwrite = TRUE)
      }

      # One warning, and no warning of readr beside it. A message of readr is
      # not looked for: `review_decisions_write()` stops each message of the
      # call, so this test cannot see one.
      expect_identical(
        attr(said, "all"),
        if (seed) {
          paste0(
            "The 'semantic_suggestions.csv' of before this call ", review_decisions_in_doubt, ". ",
            review_decisions_saved("semantic_suggestions-reviewed.csv")
          )
        } else {
          paste0(
            "'semantic_suggestions.csv' ", review_decisions_in_doubt, ", so it stays in the package. ",
            review_decisions_stays_in_doubt
          )
        },
        info = info
      )
      # The bytes of the person, under the one name or under the other.
      kept <- if (seed) "semantic_suggestions-reviewed.csv" else "semantic_suggestions.csv"
      expect_identical(review_decisions_shortlists(root)[[kept]], old, info = info)
      expect_identical(
        names(review_decisions_shortlists(root)),
        if (seed) c("semantic_suggestions-reviewed.csv", "semantic_suggestions.csv") else kept,
        info = info
      )
    }
  }
})

test_that("a file whose header has no column of decisions goes, whatever its rows", {
  # `create_sdp()` writes a shortlist with the column `iri` and no column
  # `decision`: the review adds it. So a first line that is a plain list of
  # cells with a cell `iri` and no such name is the proof that nobody decided,
  # and a damaged row below it is no cause to keep the file. Before this repair
  # the warning of readr for the first of these kept it, with a warning.
  olds <- list(
    quote_that_does_not_close = list(bytes = review_decisions_bytes(
      "column_name,iri,label\n",
      "fish,\"https://example.org/x,Spawner\n",
      "site,https://example.org/y,Site\n"
    )),
    too_many_cells = list(bytes = review_decisions_bytes(
      "column_name,iri\nfish,https://example.org/x,one cell,too many\n"
    )),
    # The cell `iri` in quotes, with white space at its ends.
    iri_in_quotes = list(bytes = review_decisions_bytes(
      "\"column_name\",\" iri \",\"label\"\nfish,https://example.org/x,Spawner\n"
    )),
    # The decision of a model is no decision of a person, and the package
    # writes this column itself. This file went before the repair too.
    llm_decision_alone = list(bytes = review_decisions_bytes(
      "column_name,iri,llm_decision\nfish,https://example.org/x,accept\n"
    ))
  )
  for (case in names(olds)) {
    root <- review_decisions_package()
    old <- olds[[case]]$bytes
    review_decisions_put(root, old)

    said <- review_decisions_write(root, overwrite = TRUE)
    expect_identical(attr(said, "all"), character(), info = case)
    expect_identical(review_decisions_shortlists(root), review_decisions_files(), info = case)
  }
})

test_that("a damaged row below a header with llm_decision keeps the file, also with a lazy read", {
  # The header has the word, so the file is read, and the row has values with
  # no column. With `options(readr.read_lazy = TRUE)`, readr 2.2.0 gives its
  # warning only when a column is read, and this file has no column `decision`
  # to read. The reader of this package never reads lazily, whatever the
  # option is, and its own warning for the row is the doubt. A lazy read holds
  # the file open, and Windows then cannot replace or delete it.
  skip_on_os("windows")
  old <- review_decisions_bytes(
    "column_name,iri,llm_decision\nfish,https://example.org/x,accept,one cell,too many\n"
  )
  for (lazy in c(FALSE, TRUE)) {
    withr::local_options(readr.read_lazy = lazy)
    root <- review_decisions_package()
    review_decisions_put(root, old)
    said <- review_decisions_write(root, overwrite = TRUE)
    expect_identical(
      attr(said, "all"),
      paste0(
        "'semantic_suggestions.csv' ", review_decisions_in_doubt, ", so it stays in the package. ",
        review_decisions_stays_in_doubt
      ),
      info = paste("lazy:", lazy)
    )
    expect_identical(
      review_decisions_shortlists(root),
      review_decisions_files(semantic_suggestions.csv = old),
      info = paste("lazy:", lazy)
    )
  }
})

test_that("prune names a file that cannot be read in full, and each saved copy", {
  doubtful <- review_decisions_shapes$semicolons$bytes
  first_line <- function(file, what) {
    paste0("`prune = TRUE` is about to delete '", file, "', ", what)
  }
  saved_line <- function(file) {
    first_line(file, "saved by an earlier call because of its review decisions.")
  }
  # In C order: `-` is before `.`, and `1` is before `2`.
  saved <- c(
    "semantic_suggestions-reviewed-10.csv",
    "semantic_suggestions-reviewed-2.csv",
    "semantic_suggestions-reviewed.csv"
  )
  # No call saved a file with one of these names, so none is named. Each goes
  # with the prune all the same.
  not_saved <- c(
    "semantic_suggestions-reviewed-1.csv",
    "semantic_suggestions-reviewed-old.csv",
    "semantic_suggestions-reviewed.csv.bak"
  )

  # Through `create_sdp()`: the file in doubt, and the copies.
  root <- review_decisions_package()
  review_decisions_put(root, doubtful)
  for (file in c(saved, not_saved)) {
    review_decisions_put(root, review_decisions_accepted, file)
  }
  said <- review_decisions_write(root, overwrite = TRUE, prune = TRUE)
  expect_identical(
    attr(said, "all"),
    paste(
      first_line("semantic_suggestions.csv", paste0("which ", review_decisions_in_doubt, ".")),
      paste(saved_line(saved), collapse = " "),
      review_decisions_copy_first
    )
  )
  expect_identical(review_decisions_shortlists(root), review_decisions_files())

  # With no `semantic_suggestions.csv`: the copies alone. A prune with new
  # suggestions writes a new shortlist, and that file is not named.
  for (seed in c(FALSE, TRUE)) {
    root <- review_decisions_package()
    review_decisions_put(root, review_decisions_accepted, saved[[3]])
    said <- review_decisions_write(root, seed = seed, overwrite = TRUE, prune = TRUE)
    expect_identical(
      attr(said, "all"),
      paste(saved_line(saved[[3]]), review_decisions_copy_first),
      info = paste("seed:", seed)
    )
    expect_identical(
      names(review_decisions_shortlists(root)),
      if (seed) "semantic_suggestions.csv" else character(),
      info = paste("seed:", seed)
    )
  }

  # Through `write_salmon_datapackage()`, which the same function serves.
  root <- review_decisions_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  review_decisions_put(root, doubtful)
  review_decisions_put(root, review_decisions_accepted, saved[[2]])
  said <- character()
  withCallingHandlers(
    suppressMessages(write_salmon_datapackage(
      package$resources,
      dataset_meta = package$dataset,
      table_meta = package$tables,
      dict = package$dictionary,
      codes = package$codes,
      path = root,
      overwrite = TRUE,
      prune = TRUE
    )),
    warning = function(warning) {
      said <<- c(said, gsub("\\s+", " ", cli::ansi_strip(conditionMessage(warning))))
      invokeRestart("muffleWarning")
    }
  )
  expect_identical(
    said,
    paste(
      first_line("semantic_suggestions.csv", paste0("which ", review_decisions_in_doubt, ".")),
      saved_line(saved[[2]]),
      review_decisions_copy_first
    )
  )
  expect_identical(review_decisions_shortlists(root), review_decisions_files())

  # A file that the call writes stays, so it is not named: the shortlist, a
  # copy, or both. A folder with the name of a copy is no copy.
  root <- review_decisions_package()
  review_decisions_put(root, review_decisions_accepted)
  review_decisions_put(root, review_decisions_accepted, saved[[3]])
  dir.create(file.path(root, saved[[2]]))
  written <- function(...) stats::setNames(list(...), file.path(root, c(...)))
  warned <- function(writes) {
    said <- character()
    withCallingHandlers(
      .ms_warn_pruning_recorded_decisions(root, writes),
      warning = function(warning) {
        said <<- c(said, gsub("\\s+", " ", cli::ansi_strip(conditionMessage(warning))))
        invokeRestart("muffleWarning")
      }
    )
    said
  }
  decided_line <- first_line("semantic_suggestions.csv", "which records 1 review decision.")
  expect_identical(
    warned(list()),
    paste(decided_line, saved_line(saved[[3]]), review_decisions_copy_first)
  )
  expect_identical(
    warned(written("semantic_suggestions.csv")),
    paste(saved_line(saved[[3]]), review_decisions_copy_first)
  )
  expect_identical(
    warned(written(saved[[3]])),
    paste(decided_line, review_decisions_copy_first)
  )
  expect_identical(warned(written("semantic_suggestions.csv", saved[[3]])), character())
})

test_that("the decisions of a file that stays go back to the new metadata", {
  # The way that the warning names: accept, apply, rewrite, and then
  # `review_semantics(pkg_path, include_filled = TRUE)` and
  # `apply_sdp_semantics()`.
  root <- file.path(withr::local_tempdir(), "pkg")
  expect_identical(attr(review_decisions_write(root, seed = TRUE), "all"), character())
  expect_identical(unname(review_decisions_term_iris(root)[["site"]]), NA_character_)

  review <- suppressMessages(review_semantics(root, include_filled = TRUE))
  review <- suppressMessages(accept_suggestion(review, "site", role = "variable", rank = 1))
  suppressMessages(apply_sdp_semantics(root, review, quiet = TRUE))
  accepted <- review_decisions_term_iris(root)[["site"]]
  expect_match(accepted, "^https://")
  reviewed <- review_decisions_shortlists(root)[["semantic_suggestions.csv"]]

  # The rewrite makes new metadata, with no IRI, and leaves the file.
  said <- review_decisions_write(root, overwrite = TRUE)
  expect_identical(
    attr(said, "all"),
    paste(
      "'semantic_suggestions.csv' records 1 review decision, so it stays in the package.",
      review_decisions_stays
    )
  )
  expect_identical(unname(review_decisions_term_iris(root)[["site"]]), NA_character_)
  expect_identical(
    review_decisions_shortlists(root),
    review_decisions_files(semantic_suggestions.csv = reviewed)
  )

  # The two calls of the warning, and the IRI is back.
  review <- suppressMessages(review_semantics(root, include_filled = TRUE))
  suppressMessages(apply_sdp_semantics(root, review, quiet = TRUE))
  expect_identical(review_decisions_term_iris(root)[["site"]], accepted)
})
