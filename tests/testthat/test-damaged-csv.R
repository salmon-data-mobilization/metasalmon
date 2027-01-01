# A CSV file whose rows do not fit its header (hub items B-651 and B-663).
#
# readr 2.2.0 joined the text of a cell with no column to the last value, read
# the rest of a file after a quote that does not close as one value, left out
# the text of a value after a NUL byte, and lost the last line of some files,
# with a warning that named no file, or with none. Each test here is one such
# file. The reader now stops and names the file and the row or the line, or
# reads each row. `.ms_read_csv()` in `R/csv-read.R` says how.

damaged_csv_bytes <- function(bytes) {
  if (is.character(bytes)) charToRaw(bytes) else bytes
}

# What the reader of a data file does with a file of these bytes: `rows`, a
# data frame of text, or NULL where it stops; `warnings`, the conditions; and
# `error`, the condition of the stop, or NULL.
damaged_csv_read <- function(bytes,
                             read = function(file) .ms_read_resource_csv(file, NULL),
                             fileext = ".csv",
                             env = parent.frame()) {
  file <- withr::local_tempfile(fileext = fileext, .local_envir = env)
  writeBin(damaged_csv_bytes(bytes), file)
  warnings <- list()
  found <- tryCatch(
    withCallingHandlers(
      suppressMessages(read(file)),
      warning = function(warning) {
        warnings[[length(warnings) + 1L]] <<- warning
        invokeRestart("muffleWarning")
      }
    ),
    error = function(error) error
  )
  stopped <- inherits(found, "error")
  list(
    file = file,
    rows = if (!stopped) as.data.frame(found),
    warnings = warnings,
    error = if (stopped) found
  )
}

# What a stop or a warning said, on one line. Nothing for no condition.
damaged_csv_said <- function(condition) {
  if (is.null(condition)) {
    return("")
  }
  gsub("\\s+", " ", conditionMessage(condition))
}

# The class of each warning of a read, as `damaged_csv_read()` gives them.
damaged_csv_classes <- function(warnings) {
  vapply(warnings, function(warning) class(warning)[[1]], "")
}

# The text of a file with these lines, with `cells` after some of its rows.
damaged_csv_after_rows <- function(lines, where, cells) {
  rows <- switch(
    where,
    "each row" = seq_along(lines)[-1L],
    "one row" = 2L,
    length(lines)
  )
  lines[rows] <- paste0(lines[rows], cells)
  paste0(paste(lines, collapse = "\n"), if (where != "the last row, with no line end") "\n")
}

damaged_csv_places <- c("each row", "one row", "the last row", "the last row, with no line end")

# The bytes of a pack of `text`, which `open` writes: `gzfile()`, `bzfile()`
# or `xzfile()`.
damaged_csv_packed <- function(text, open) {
  file <- withr::local_tempfile(fileext = ".bin")
  connection <- open(file, "wb")
  writeBin(charToRaw(text), connection)
  close(connection)
  readBin(file, "raw", file.size(file))
}

# The bytes of a ZIP file of two files: `c.csv` with `text`, and `z.csv`.
damaged_csv_zip_of_two <- function(text) {
  folder <- withr::local_tempdir()
  writeBin(charToRaw(text), file.path(folder, "c.csv"))
  writeBin(charToRaw("q\n1\n"), file.path(folder, "z.csv"))
  zipped <- file.path(folder, "two.zip")
  zip::zip(zipped, c("c.csv", "z.csv"), root = folder)
  readBin(zipped, "raw", file.size(zipped))
}

# A package of the tables `sites` and `other`, and what the reader of a
# package does with it, as `damaged_csv_read()` gives it.
damaged_csv_package <- function(env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(
      other = data.frame(n = c(1, 2)),
      sites = data.frame(site = c("A", "B"), kind = c("x", "y"), count = c(1.5, 2))
    ),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  root
}

damaged_csv_read_package <- function(root) {
  warnings <- list()
  found <- tryCatch(
    withCallingHandlers(
      suppressMessages(read_salmon_datapackage(root)),
      warning = function(warning) {
        warnings[[length(warnings) + 1L]] <<- warning
        invokeRestart("muffleWarning")
      }
    ),
    error = function(error) error
  )
  stopped <- inherits(found, "error")
  list(package = if (!stopped) found, warnings = warnings, error = if (stopped) found)
}

test_that("blank cells with no column are left out, the last value is as the file has it, and one warning names the rows (B-651)", {
  # A spreadsheet with an empty column saves such a file. The comma was a
  # part of the last value: `5,`.
  whole <- data.frame(site = c("A", "B"), count = c("5", "6"))
  numbers <- c("each row" = "1, 2", "one row" = "1", "the last row" = "2", "the last row, with no line end" = "2")
  for (place in damaged_csv_places) {
    found <- damaged_csv_read(damaged_csv_after_rows(c("site,count", "A,5", "B,6"), place, ","))
    expect_identical(found$rows, whole, info = place)
    # One warning for the file. The batch left the cells out and said nothing.
    expect_identical(damaged_csv_classes(found$warnings), "metasalmon_extra_cells", info = place)
    said <- damaged_csv_said(found$warnings[1][[1]])
    rows <- if (place == "each row") "2 rows" else "1 row"
    expect_match(
      said,
      paste0(basename(found$file), "' has ", rows, " with more cells than the header. The cells with no column are blank, and they are left out."),
      fixed = TRUE, info = place
    )
    expect_match(
      said,
      paste0("The header has 2 cells. The numbers of the rows, counted from the first row below the header: ", numbers[[place]], "."),
      fixed = TRUE, info = place
    )
    expect_match(
      said,
      "Where a value of such a row has a comma and no double quotes, the values after it are in the wrong columns: put that value in double quotes. Else take the commas at the end of the row out.",
      fixed = TRUE, info = place
    )
  }
  # More than one such cell, and white space in one.
  found <- damaged_csv_read("site,count\nA,5,, \nB,6\n")
  expect_identical(found$rows, whole)
  expect_identical(damaged_csv_classes(found$warnings), "metasalmon_extra_cells")
  # The first five of the rows are named.
  found <- damaged_csv_read(paste0("a,b\n", strrep("1,2,\n", 7L)))
  expect_identical(nrow(found$rows), 7L)
  expect_match(
    damaged_csv_said(found$warnings[1][[1]]),
    "has 7 rows with more cells than the header. The cells with no column are blank, and they are left out. i The header has 2 cells. The numbers of the rows, counted from the first row below the header: 1, 2, 3, 4, 5, and more.",
    fixed = TRUE
  )
  # A table with one column, where an empty line is a row: readr gives the
  # problem of such a line the number of the row above it, and the warning
  # names the rows that have the cells.
  found <- damaged_csv_read("site\nA,\n\nB\nC,\n")
  expect_identical(found$rows, data.frame(site = c("A", NA, "B", "C")))
  expect_match(
    damaged_csv_said(found$warnings[1][[1]]),
    "The header has 1 cell. The numbers of the rows, counted from the first row below the header: 1, 4.",
    fixed = TRUE
  )
  # A header with a blank cell at its end has a column for that cell, as
  # before, and a file whose rows fit has no warning.
  found <- damaged_csv_read("site,count,\nA,5,\nB,6,\n")
  expect_identical(dim(found$rows), c(2L, 3L))
  expect_identical(found$rows[[2]], c("5", "6"))
  expect_length(found$warnings, 0L)
  # A caller that asks only what is in the file gets no message.
  found <- damaged_csv_read("site,count\nA,5,\n", read = function(file) .ms_read_csv(file, damage = "allow"))
  expect_identical(found$rows, whole[1, ])
  expect_length(found$warnings, 0L)
  # The reader that leaves out a value with no column names the rows of each
  # kind: those with a value, and those with blank cells only.
  found <- damaged_csv_read("a,b\n1,2,\n3,4,9\n5,6\n", read = function(file) .ms_read_csv(file, damage = "leave_out_extra"))
  expect_identical(found$rows, data.frame(a = c("1", "3", "5"), b = c("2", "4", "6")))
  expect_identical(damaged_csv_classes(found$warnings), rep("metasalmon_extra_cells", 2L))
  expect_match(damaged_csv_said(found$warnings[1][[1]]), "has 1 row with more cells than the header, and the values with no column are left out.", fixed = TRUE)
  expect_match(damaged_csv_said(found$warnings[2][[1]]), "The numbers of the rows, counted from the first row below the header: 1.", fixed = TRUE)

  # The same in the metadata of a package.
  root <- damaged_csv_package()
  whole <- suppressMessages(read_salmon_datapackage(root))
  for (name in c("tables.csv", "column_dictionary.csv")) {
    file <- file.path(root, "metadata", name)
    lines <- readLines(file)
    for (place in damaged_csv_places) {
      writeBin(charToRaw(damaged_csv_after_rows(lines, place, ",")), file)
      found <- damaged_csv_read_package(root)
      expect_identical(found$package$tables, whole$tables, info = paste(name, place))
      expect_identical(found$package$dictionary, whole$dictionary, info = paste(name, place))
      expect_identical(found$package$resources, whole$resources, info = paste(name, place))
      expect_identical(damaged_csv_classes(found$warnings), "metasalmon_extra_cells", info = paste(name, place))
      expect_match(damaged_csv_said(found$warnings[1][[1]]), paste0(name, "' has "), fixed = TRUE, info = paste(name, place))
    }
    writeLines(lines, file)
  }
})

test_that("a comma in a description of tables.csv that has no quotes gets a warning (B-651)", {
  # The most likely damage of all: a person edits `tables.csv` by hand, and
  # writes a description with a comma and no quotes. The last cells of the
  # row are blank, so the row has no value without a column, and each value
  # after the comma is one column to the right. readr gave a warning that
  # named no file, and the batch gave none.
  root <- damaged_csv_package()
  file <- file.path(root, "metadata", "tables.csv")
  lines <- readLines(file)
  before <- suppressMessages(read_salmon_datapackage(root))$tables
  described <- "Counts by site, and year"
  expect_identical(sum(grepl("MISSING DESCRIPTION[^,]*", lines)), 2L)
  lines[[2]] <- sub("MISSING DESCRIPTION[^,]*", described, lines[[2]])
  writeLines(lines, file)
  found <- damaged_csv_read_package(root)
  # The read goes on, and the values of the row are in the wrong columns.
  expect_null(found$error)
  expect_false(described %in% unlist(found$package$tables[1, ]))
  expect_true("Counts by site" %in% unlist(found$package$tables[1, ]))
  expect_identical(found$package$tables[2, ], before[2, ])
  # One warning names the file and the row, and says what the comma did.
  extra <- found$warnings[damaged_csv_classes(found$warnings) == "metasalmon_extra_cells"]
  expect_length(extra, 1L)
  said <- damaged_csv_said(extra[1][[1]])
  expect_match(said, "tables.csv' has 1 row with more cells than the header.", fixed = TRUE)
  expect_match(said, "counted from the first row below the header: 1.", fixed = TRUE)
  expect_match(said, "Where a value of such a row has a comma and no double quotes, the values after it are in the wrong columns", fixed = TRUE)
  # With quotes, the description is one value, and the read has no such warning.
  lines[[2]] <- sub(described, paste0("\"", described, "\""), lines[[2]], fixed = TRUE)
  writeLines(lines, file)
  found <- damaged_csv_read_package(root)
  expect_true(described %in% unlist(found$package$tables[1, ]))
  expect_false("metasalmon_extra_cells" %in% damaged_csv_classes(found$warnings))
})

test_that("a value with no column stops the reader, which names the file, the row and the value (B-651)", {
  for (place in damaged_csv_places) {
    found <- damaged_csv_read(damaged_csv_after_rows(c("site,count", "A,5", "B,6"), place, ",9"))
    expect_s3_class(found$error, "metasalmon_damaged_csv")
    said <- damaged_csv_said(found$error)
    expect_match(
      said,
      paste0(basename(found$file), "' has a row with more cells than the header, so it cannot be read"),
      fixed = TRUE, info = place
    )
    row <- if (startsWith(place, "the last row")) 2L else 1L
    expect_match(
      said,
      sprintf("Row %d below the header has 3 cells, the header has 2, and the value \"9\" has no column.", row),
      fixed = TRUE, info = place
    )
  }
  # A comma in a value with no quotes, which is how such a row is made. The
  # values of the row are in the wrong columns, and no rule says which.
  found <- damaged_csv_read("species,count\nChinook, adult,5\nCoho,6\n")
  expect_match(
    damaged_csv_said(found$error),
    "Row 1 below the header has 3 cells, the header has 2, and the value \"5\" has no column.",
    fixed = TRUE
  )
  # The value is text of the file, and no template of cli. A blank cell
  # before it does not hide it.
  found <- damaged_csv_read("site,count\nA,5\nB,6,,{x} {.val y}\n")
  expect_match(
    damaged_csv_said(found$error),
    "Row 2 below the header has 4 cells, the header has 2, and the value \"{x} {.val y}\" has no column.",
    fixed = TRUE
  )
  # With quotes, the same text is one value.
  found <- damaged_csv_read("species,count\n\"Chinook, adult\",5\nCoho,6\n")
  expect_identical(found$rows$species, c("Chinook, adult", "Coho"))
  # An empty line below the row, in a file with one column. readr gives the
  # problem of that line the number of the row above it, and the message had
  # the cells of the empty line: 1.
  found <- damaged_csv_read("site\nUpper, Fraser\n\nLower\n")
  expect_match(
    damaged_csv_said(found$error),
    "Row 1 below the header has 2 cells, the header has 1, and the value \"Fraser\" has no column.",
    fixed = TRUE
  )
  found <- damaged_csv_read("a\n1\n2,3,4\n\n5\n")
  expect_match(
    damaged_csv_said(found$error),
    "Row 2 below the header has 3 cells, the header has 1, and the value \"3\" has no column.",
    fixed = TRUE
  )

  # The same in the metadata of a package: the reader of the package stops.
  root <- damaged_csv_package()
  for (name in c("tables.csv", "column_dictionary.csv")) {
    file <- file.path(root, "metadata", name)
    lines <- readLines(file)
    for (place in damaged_csv_places) {
      writeBin(charToRaw(damaged_csv_after_rows(lines, place, ",9")), file)
      found <- damaged_csv_read_package(root)
      expect_s3_class(found$error, "metasalmon_damaged_csv")
      said <- damaged_csv_said(found$error)
      expect_match(said, paste0(name, "' has a row with more cells than the header"), fixed = TRUE, info = place)
      expect_match(said, "and the value \"9\" has no column.", fixed = TRUE, info = place)
    }
    writeLines(lines, file)
  }
  expect_null(damaged_csv_read_package(root)$error)
})

test_that("the IRI verification leaves out a value with no column, and names its row (B-651)", {
  # metasalmonpy leaves the cells out there. The comma that made the cell can
  # stand before the IRI, so the warning names the row.
  file <- withr::local_tempfile(fileext = ".csv")
  writeLines(
    c(
      "table_id,column_name,iri",
      "sites,kind,https://example.org/a",
      "sites,count,https://example.org/b,https://example.org/c"
    ),
    file
  )
  warnings <- list()
  cells <- withCallingHandlers(
    tryCatch(
      .ms_semantic_iri_csv(file, "semantic_suggestions.csv", fields = "iri"),
      error = function(error) error
    ),
    warning = function(warning) {
      warnings[[length(warnings) + 1L]] <<- warning
      invokeRestart("muffleWarning")
    }
  )
  expect_s3_class(cells, "data.frame")
  expect_identical(cells$iri, c("https://example.org/a", "https://example.org/b"))
  expect_length(warnings, 1L)
  expect_s3_class(warnings[1][[1]], "metasalmon_extra_cells")
  said <- damaged_csv_said(warnings[1][[1]])
  expect_match(said, "has 1 row with more cells than the header, and the values with no column are left out.", fixed = TRUE)
  expect_match(said, "Row 2 below the header has 4 cells, the header has 3, and the value \"https://example.org/c\" has no column.", fixed = TRUE)
})

test_that("a quote that does not close stops the reader, which names the line of the quote (B-651)", {
  # The rest of the file after the quote was one value, with a warning that
  # named no file.
  cases <- list(
    "a data row" = list(text = "site,count\nA,\"5\nB,6\nC,7\n", place = "Line 2 of the file"),
    "the last row" = list(text = "site,count\nA,5\nB,\"6\n", place = "Line 3 of the file"),
    "the last row, with no line end" = list(text = "site,count\nA,5\nB,\"6", place = "Line 3 of the file"),
    # The lines of the file are counted, with those above the header and
    # those in a value in quotes.
    "blank lines above" = list(text = "\n\nsite,count\n\"A\nA\",5\nB,\"6\n", place = "Line 6 of the file"),
    "a byte order mark" = list(text = "\ufeffsite,count\nA,5\nB, \"6\n", place = "Line 3 of the file")
  )
  for (case in names(cases)) {
    found <- damaged_csv_read(enc2utf8(cases[[case]]$text))
    expect_s3_class(found$error, "metasalmon_damaged_csv")
    expect_identical(found$error$reason, "a double quote that does not close", info = case)
    said <- damaged_csv_said(found$error)
    expect_match(
      said, paste0(basename(found$file), "' has a double quote that does not close, so it cannot be read"),
      fixed = TRUE, info = case
    )
    expect_match(
      said, paste(cases[[case]]$place, "has that quote. It opens a value, and no quote after it closes the value."),
      fixed = TRUE, info = case
    )
    # A caller that asks only what is in the file gets rows, and no message.
    found <- damaged_csv_read(enc2utf8(cases[[case]]$text), read = function(file) .ms_read_csv(file, damage = "allow"))
    expect_null(found$error)
    expect_identical(names(found$rows), c("site", "count"), info = case)
    expect_length(found$warnings, 0L)
  }
  # A quote character in the middle of a value is text, and opens no quote. A
  # value in quotes has each quote inside it twice.
  found <- damaged_csv_read("site,note\nA,5\" pipe\nB,\"a \"\"b\"\" c\"\nC,\"x")
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  found <- damaged_csv_read("site,note\nA,5\" pipe\nB,\"a \"\"b\"\" c\"\nC")
  expect_identical(found$rows$note, c("5\" pipe", "a \"b\" c", NA))
})

test_that("one rule says which quotes open and close a value (B-651, B-663)", {
  # The reader judged the quotes of a file in three places, each with a
  # guess, and where one quote of a file was not around a whole value the
  # guesses gave up: vroom then read wrong rows, and no message said so. Each
  # file here is one that a review found. `rows` is NULL for a stop.
  inner <- "a value in quotes with a quote that is not written twice"
  cases <- list(
    # One row, and the row between the two was lost. main did that too.
    list(text = "a\n\"x\" y\"\nlost\n\"x\" y\"\n", reason = inner, line = 2L),
    # A quote that is open joined the rows. main did that too.
    list(text = "a,b\n\"A,5\n\"x, y\",2\n", reason = inner, line = 3L),
    # One value was two rows.
    list(text = "a\n \"x\ny\"\n5\" x 6\"\n", rows = data.frame(a = c("x\ny", "5\" x 6\""))),
    # The values moved one column, with no message.
    list(text = "a,b\n5\" p,\n \"x, y\",\n", rows = data.frame(a = c("5\" p", "x, y"), b = NA_character_)),
    # A line feed was in the values. main read this one right.
    list(text = "a\r5\"\r\n6\r\n", rows = data.frame(a = c("5\"", "6"))),
    # A stop for a good file.
    list(text = "a\n \"x, y\"\n5\" x 6\"\n", rows = data.frame(a = c("x, y", "5\" x 6\""))),
    list(text = "a,b\n6\" net, \"x, y\"\n", rows = data.frame(a = "6\" net", b = "x, y")),
    # A tab before a quote, as a space: the value is in quotes.
    list(text = "a,b\n5,\t\"x\ny,z\"\n", rows = data.frame(a = "5", b = "x\ny,z")),
    # Text after the quote that closes a value. readr took the quotes out
    # and read `ab cd`, so this stop is new.
    list(text = "a,b\n1,\"ab\" cd\n", reason = inner, line = 2L),
    list(text = "a,b\n1,\"\"x\n", reason = inner, line = 2L),
    # An inch mark that is not written twice in a value in quotes. Written
    # twice, as the message says, the file is read.
    list(text = "a,b,c\n1,\"6\" net, small\",3\n", reason = inner, line = 2L),
    list(text = "a,b,c\n1,\"6\"\" net, small\",3\n", rows = data.frame(a = "1", b = "6\" net, small", c = "3")),
    # Two quotes are a whole value with no text, and four are one quote.
    list(text = "a,b\n\"\", \"\"\"\" \n", rows = data.frame(a = NA_character_, b = "\"")),
    # A carriage return with no line feed after it is text in a file whose
    # first line ends with a line feed. So a quote after it is text, and one
    # before it has text after it.
    list(text = "a\nx\r\"y\n", rows = data.frame(a = "x\r\"y")),
    list(text = "a,b\nx\r \"y,z\"\n", rows = data.frame(a = "x\r \"y", b = "z\"")),
    list(text = "a\n\"x\"\ry\n", reason = inner, line = 2L),
    # In a file with old Mac line ends it is a line break.
    list(text = "a\r\"x\"\r \"y\"\r", rows = data.frame(a = c("x", "y")))
  )
  for (case in cases) {
    info <- encodeString(case$text)
    found <- damaged_csv_read(case$text)
    expect_identical(found$rows, case$rows, info = info)
    expect_length(found$warnings, 0L)
    expect_identical(found$error$reason, case$reason, info = info)
    if (!is.null(case$reason)) {
      expect_s3_class(found$error, "metasalmon_damaged_csv")
      said <- damaged_csv_said(found$error)
      expect_match(
        said,
        paste0(basename(found$file), "' has a value in double quotes with a quote that is not written twice, so it cannot be read: no rule says where that value ends."),
        fixed = TRUE, info = info
      )
      expect_match(
        said,
        paste0("Line ", case$line, " of the file has that quote. It is in a value in quotes, and text is after it in the value. Or an earlier quote does not close, and this one is the first that shows it."),
        fixed = TRUE, info = info
      )
      expect_match(said, "Put a value that has a double quote in double quotes, and write each quote inside it twice, then try again.", fixed = TRUE, info = info)
      # The writer of a package asks why the reader stops for a file.
      expect_identical(.ms_reader_refusal(found$file), inner, info = info)
    }
  }
  # A file with many inch marks goes through its quotes one at a time, and a
  # file with none of them does not: both have the same rows.
  marks <- paste0("a,b\n", strrep("5\" pipe,\"x, \"\"y\"\"\"\n", 3000L))
  found <- damaged_csv_read(marks)
  expect_identical(unique(found$rows), data.frame(a = "5\" pipe", b = "x, \"y\""))
  expect_identical(nrow(found$rows), 3000L)
})

# Run `code` in another R process with the package as this process has it, and
# give what it printed. `read` there is `.ms_read_resource_csv()`.
damaged_csv_child <- function(code, env = parent.frame()) {
  root <- normalizePath(testthat::test_path("..", ".."), mustWork = TRUE)
  script <- withr::local_tempfile(fileext = ".R", .local_envir = env)
  writeLines(
    c(
      paste0("root <- ", paste(deparse(root), collapse = "")),
      # Development loads this checkout. In an installed check, `root` is the
      # library that holds the installed package.
      "if (file.exists(file.path(root, 'R', 'csv-read.R'))) {",
      "  suppressMessages(pkgload::load_all(root, quiet = TRUE, helpers = FALSE))",
      "} else {",
      "  library(metasalmon, lib.loc = root)",
      "}",
      "read <- get('.ms_read_resource_csv', asNamespace('metasalmon'))",
      code
    ),
    script
  )
  suppressWarnings(system2(
    file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script)),
    stdout = TRUE, stderr = FALSE
  ))
}

test_that("a header with a quote that does not close stops the reader, and R does not end (B-663)", {
  # readr 2.2.0 with vroom 1.7.1 ends the R session for these files, so
  # another process reads them. Each line that it prints is one file: the
  # class of the stop, or the number of rows.
  bytes <- function(text) as.integer(charToRaw(text))
  files <- list(
    bytes("a,b,\"c"), bytes("a,b,\"c\n1,2,3\n"), bytes("\"a"), bytes("\"a\r"), bytes("a,\"b\n1,2\n3"),
    bytes("\ra \"\ra,b ,\"\r"),
    # One quote inside the quotes of a name closes them, and the quote after
    # it does not close.
    bytes("\"a\"b\",c\n1,2\n3"),
    # A byte that readr keeps before the first name: a NUL, a NUL after a byte
    # order mark, and a part of a mark. readr reads that byte as text of the
    # first cell, so the quote after it is in the middle of a cell. In the
    # third one, a later name in quotes has text after the quote that closes
    # it.
    c(0x00, bytes("\",\"\"\"\nun\"")),
    c(0xef, 0xbb, 0xbf, 0x00, bytes("\",\"\"\"\nun\"")),
    c(0xbb, bytes("\"a,\",\"\"\",\",\"count\"\nx y,\"q\" ,2.5\n\"q,r\",\"q\"")),
    c(0xef, 0xbb, bytes("\"a\",b\n1,2\n3")),
    c(0xff, bytes("\"a\",b\n1,2\n3")),
    # Two marks: the second one is text of the first name.
    c(0xef, 0xbb, 0xbf, 0xef, 0xbb, 0xbf, bytes("\"a\",b\n1,2\n3")),
    # A quote in the middle of a name is text. The second name is in quotes,
    # and text is after the quote that closes it.
    bytes("a \",\"\r\nb\"b1,"),
    # A ZIP file with two files in it, of which readr reads the first. readr
    # got the path of such a file. The header of the first one has an inch
    # mark, and that of the second one a quote that does not close.
    as.integer(damaged_csv_zip_of_two("5\" pipe,d\n1,2\n")),
    as.integer(damaged_csv_zip_of_two("\"a,b\n1,2\n"))
  )
  printed <- damaged_csv_child(c(
    paste0("files <- ", paste(deparse(files), collapse = "")),
    "for (bytes in files) {",
    "  file <- tempfile(fileext = '.csv')",
    "  writeBin(as.raw(bytes), file)",
    "  found <- tryCatch(suppressWarnings(suppressMessages(read(file, NULL))), error = function(error) error)",
    "  cat(if (is.data.frame(found)) paste(nrow(found), 'rows') else class(found)[[1]], '\\n')",
    "}",
    "cat('R did not end\\n')"
  ))
  expect_identical(
    trimws(printed),
    c(
      rep("metasalmon_damaged_csv", 10L), rep("metasalmon_invalid_utf8", 2L), "2 rows", "metasalmon_damaged_csv",
      "1 rows", "metasalmon_damaged_csv",
      "R did not end"
    )
  )
})

test_that("a NUL byte stops the reader, and a file in UTF-16 is named as one (B-651)", {
  # readr left out the text of a value after the byte.
  nul <- as.raw(0x00)
  found <- damaged_csv_read(c(charToRaw("site,count\nA,5\nB,x"), nul, charToRaw("y\n")))
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  said <- damaged_csv_said(found$error)
  expect_match(said, paste0(basename(found$file), "' has a NUL byte, so it cannot be read"), fixed = TRUE)
  expect_match(said, "Line 3 of the file has the first NUL byte.", fixed = TRUE)
  expect_no_match(said, "byte order mark")

  found <- damaged_csv_read(c(charToRaw("si"), nul, charToRaw("te,count\nA,5\n")))
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_match(damaged_csv_said(found$error), "Line 1 of the file has the first NUL byte.", fixed = TRUE)

  # `Get-Content a.csv > b.csv` in Windows PowerShell 5 writes UTF-16 with a
  # byte order mark: FF FE, and a NUL byte after each ASCII character.
  text <- charToRaw("site,count\nA,5\n")
  utf16 <- list(
    "little endian" = c(as.raw(c(0xff, 0xfe)), as.vector(rbind(text, nul))),
    "big endian" = c(as.raw(c(0xfe, 0xff)), as.vector(rbind(nul, text)))
  )
  for (order in names(utf16)) {
    found <- damaged_csv_read(utf16[[order]])
    expect_s3_class(found$error, "metasalmon_damaged_csv")
    expect_match(
      damaged_csv_said(found$error),
      "The file starts with the byte order mark of UTF-16, which is what Windows PowerShell 5 writes. Save the file as UTF-8, then try again.",
      fixed = TRUE, info = order
    )
  }
})

test_that("a row with fewer cells than the header has missing values, and one warning names the file and the rows (B-651)", {
  found <- damaged_csv_read("site,kind,count\nA,x,1\nB\nC,z\nD,w,4\n")
  expect_identical(
    found$rows,
    data.frame(site = c("A", "B", "C", "D"), kind = c("x", NA, "z", "w"), count = c("1", NA, NA, "4"))
  )
  expect_length(found$warnings, 1L)
  expect_identical(
    if (length(found$warnings) == 1L) class(found$warnings[[1]])[[1]],
    "metasalmon_short_rows"
  )
  said <- damaged_csv_said(found$warnings[1][[1]])
  expect_match(said, paste0(basename(found$file), "' has 2 rows with fewer cells than the header."), fixed = TRUE)
  expect_match(said, "The header has 3 cells. The numbers of the rows, counted from the first row below the header: 2, 3.", fixed = TRUE)
  # The first five of the rows are named.
  found <- damaged_csv_read(paste0("a,b\n", strrep("1\n", 7L)))
  expect_identical(nrow(found$rows), 7L)
  expect_match(
    damaged_csv_said(found$warnings[1][[1]]),
    "has 7 rows with fewer cells than the header. The cells that are not there are read as missing values. i The header has 2 cells. The numbers of the rows, counted from the first row below the header: 1, 2, 3, 4, 5, and more.",
    fixed = TRUE
  )
  # A file whose rows all fit has no warning.
  expect_length(damaged_csv_read("site,kind\nA,x\nB,\n")$warnings, 0L)
})

test_that("the last row of a file is read (B-663)", {
  short <- data.frame(a = c("1", "4"), b = c("2", "5"), c = c("3", NA))
  last_row <- function(bytes, ...) {
    found <- damaged_csv_read(bytes, ...)
    list(rows = found$rows, warnings = vapply(found$warnings, function(w) class(w)[[1]], ""))
  }
  one_short_row <- function(rows) list(rows = rows, warnings = "metasalmon_short_rows")
  # A packed file, with the name that a person gives it.
  packed <- damaged_csv_packed
  expect_identical(last_row(packed("a,b,c\n1,2,3\n4,5", gzfile), fileext = ".csv.gz"), one_short_row(short))
  expect_identical(last_row(packed("a,b,c\n1,2,3\n4,5", bzfile), fileext = ".csv.bz2"), one_short_row(short))
  expect_identical(last_row(packed("a,b,c\n1,2,3\n4,5", xzfile), fileext = ".csv.xz"), one_short_row(short))
  # readr knows a gzip file by its first bytes, whatever its name is.
  expect_identical(last_row(packed("a,b,c\n1,2,3\n4,5", gzfile), fileext = ".csv"), one_short_row(short))
  # A ZIP file with one file in it.
  folder <- withr::local_tempdir()
  writeBin(charToRaw("a,b,c\n1,2,3\n4,5"), file.path(folder, "c.csv"))
  zipped <- file.path(folder, "c.csv.zip")
  zip::zip(zipped, "c.csv", root = folder)
  expect_identical(last_row(readBin(zipped, "raw", file.size(zipped)), fileext = ".csv.zip"), one_short_row(short))
  # A ZIP file with two files in it: readr reads the first one, and says so.
  # It got the path of such a file, and lost this last row. The reader says
  # what readr said, one time.
  two <- damaged_csv_read(damaged_csv_zip_of_two("a,b,c\n1,2,3\n4,5"), fileext = ".csv.zip", read = function(file) {
    said <- testthat::capture_messages(rows <- .ms_read_resource_csv(file, NULL))
    expect_identical(trimws(said), "Multiple files in zip: reading 'c.csv'")
    rows
  })
  expect_identical(two$rows, short)
  expect_identical(vapply(two$warnings, function(w) class(w)[[1]], ""), "metasalmon_short_rows")
  # A ZIP file whose first entry is a folder: readr reads that entry, which
  # has no text. The reader gives what readr gives, and says it one time.
  dir.create(file.path(folder, "d"))
  writeBin(charToRaw("a,b\n1,2\n"), file.path(folder, "d", "c.csv"))
  with_folder <- file.path(folder, "folder.zip")
  zip::zip(with_folder, "d", root = folder, mode = "mirror")
  said <- testthat::capture_messages(rows <- .ms_read_resource_csv(with_folder, NULL))
  expect_identical(trimws(said), "Multiple files in zip: reading 'd/'")
  expect_identical(dim(rows), c(0L, 0L))

  # A file of one block of readr, 131,071 bytes, and of two: the line end
  # that readr needs was the first byte of the next block.
  for (size in c(131071L, 262142L)) {
    start <- "site,kind,count\n"
    last <- "B,y"
    row <- "A,x,1.5\n"
    rows <- (size - nchar(start) - nchar(last)) %/% nchar(row) - 1L
    # The first row is as long as the size needs.
    long <- strrep("a", size - nchar(start) - nchar(last) - rows * nchar(row) - nchar(",x,1.5\n"))
    text <- paste0(start, long, ",x,1.5\n", strrep(row, rows), last)
    expect_identical(nchar(text), size)
    found <- damaged_csv_read(text)
    expect_identical(nrow(found$rows), rows + 2L, info = as.character(size))
    expect_identical(unlist(found$rows[rows + 2L, ], use.names = FALSE), c("B", "y", NA), info = as.character(size))
  }

  # A line break in a quoted name of the header, and white space beside the
  # quotes of a name.
  found <- last_row("a,\"b\nx\",c\n1,2,3\n4,5")
  expect_identical(found, one_short_row(stats::setNames(short, c("a", "b\nx", "c"))))
  expect_identical(last_row("a, \"b\" ,c\n1,2,3\n4,5"), one_short_row(short))
  # A quote character in the middle of a name.
  found <- last_row("n\"a,m\n1,2\n3")
  expect_identical(found, one_short_row(data.frame(`n"a` = c("1", "3"), m = c("2", NA), check.names = FALSE)))

  # The line ends of an old Mac, with one line feed at the end of the file,
  # and with none.
  whole <- data.frame(a = c("1", "3"), b = c("2", "4"))
  expect_identical(last_row("a,b\r1,2\r3,4\n"), list(rows = whole, warnings = character()))
  expect_identical(last_row("a,b\r1,2\r3,4"), list(rows = whole, warnings = character()))
  expect_identical(last_row("a,b\r1,2\r3,4\r"), list(rows = whole, warnings = character()))
  expect_identical(
    last_row("a,b\r1,2\r3"),
    one_short_row(data.frame(a = c("1", "3"), b = c("2", NA)))
  )
  # A line feed in a quoted value of such a file is no line end of the file,
  # also where it is in the header.
  expect_identical(last_row("a,b\r1,\"p\nq\"\r3,4")$rows, data.frame(a = c("1", "3"), b = c("p\nq", "4")))
  expect_identical(last_row("\"a\nb\",c\r1,2\r3,4")$rows$c, c("2", "4"))
  # A carriage return in a quoted name is no line end of a file with line
  # feeds.
  expect_identical(
    last_row("a,\"b\rx\",c\n1,2,3\n4,5,6")$rows,
    stats::setNames(data.frame(a = c("1", "4"), b = c("2", "5"), c = c("3", "6")), c("a", "b\rx", "c"))
  )
})

test_that("a packed file that is cut short stops the reader, which names the file (B-663)", {
  # Base R gives the text of such a file up to the cut, or no text, and no
  # error. So the rows after the cut were lost, and no message said so.
  text <- paste0("site,count\n", paste0("S", 1:3000, ",", 1:3000, collapse = "\n"), "\n")
  allow <- function(file) .ms_read_csv(file, damage = "allow")
  cut_short <- "packed content that is cut short, damaged or followed by other bytes"
  for (pack in c("gzip", "bzip2", "xz")) {
    open <- switch(pack, gzip = gzfile, bzip2 = bzfile, xz = xzfile)
    whole <- damaged_csv_packed(text, open)
    # One byte, some bytes and a half of the pack are not there.
    for (cut in c(1L, 20L, length(whole) %/% 2L)) {
      info <- paste(pack, "without its last", cut, "bytes")
      found <- damaged_csv_read(whole[seq_len(length(whole) - cut)], fileext = ".csv.gz")
      expect_s3_class(found$error, "metasalmon_damaged_csv")
      expect_identical(found$error$reason, cut_short, info = info)
      said <- damaged_csv_said(found$error)
      expect_match(
        said, paste0("'", found$file, "' has ", cut_short, ", so it cannot be read: rows of it could be lost."),
        fixed = TRUE, info = info
      )
      expect_match(said, "Copy or download the whole file again, or unpack it and pack it again, then try again.", fixed = TRUE, info = info)
      # The writer of a package asks why the reader stops for a file.
      expect_identical(.ms_reader_refusal(found$file), cut_short, info = info)
    }
    # A caller that asks only what is in the file gets the rows before the
    # cut. bzip2 gives no row of a block that is cut.
    found <- damaged_csv_read(whole[seq_len(length(whole) %/% 2L)], fileext = ".csv.gz", read = allow)
    expect_null(found$error)
    expect_lt(nrow(found$rows), 3000L)
    # The whole pack is read. So are two packs in one file, as `cat` joins
    # them, and a pack of no text.
    expect_identical(nrow(damaged_csv_read(whole, fileext = ".csv.gz")$rows), 3000L, info = pack)
    two <- c(whole, damaged_csv_packed("S3001,3001\nS3002,3002\n", open))
    expect_identical(nrow(damaged_csv_read(two, fileext = ".csv.gz")$rows), 3002L, info = pack)
    expect_identical(dim(damaged_csv_read(damaged_csv_packed("", open), fileext = ".csv.gz")$rows), c(0L, 0L), info = pack)
  }
  # Text that starts as a bzip2 file does is no pack.
  expect_identical(damaged_csv_read("BZh,b\n1,2\n")$rows, data.frame(BZh = "1", b = "2"))

  # A gzip file with NUL bytes after its end is whole: `tar` fills a block
  # with them. With other bytes there, the message names that too.
  whole <- damaged_csv_packed(text, gzfile)
  for (fill in c(1L, 4L, 8L, 512L)) {
    found <- damaged_csv_read(c(whole, raw(fill)), fileext = ".csv.gz")
    expect_identical(nrow(found$rows), 3000L, info = paste(fill, "NUL bytes"))
  }
  found <- damaged_csv_read(c(whole, charToRaw("\n")), fileext = ".csv.gz")
  expect_identical(found$error$reason, cut_short)
})

test_that("a gzip file that is cut short stops the reader where its last bytes are a length that fits (B-663)", {
  # The last four bytes of a gzip file are the length of its text. The
  # reader took a file for whole where the number there was not more than
  # the text that it read, and about one cut in 100 of a large file leaves
  # such a number. The four bytes before it are the CRC-32 of that text, and
  # the reader compares it too.
  #
  # This pack is made by hand, so that the cut leaves a known number. Its
  # text is in blocks with no compression, each after five bytes: 0 or 1 for
  # the last block, the length of the block, and that length with each bit
  # turned. A cut after those five bytes of a block of 65,535 bytes leaves
  # FF FF 00 00, which is the length 65,535.
  as_bytes <- function(number, count) as.raw(number %/% 256^(seq_len(count) - 1L) %% 256)
  block <- function(bytes, last) {
    c(as.raw(last), as_bytes(length(bytes), 2L), as_bytes(65535L - length(bytes), 2L), bytes)
  }
  row <- "S1,some text,1.5\n"
  rows <- 2L * 65535L %/% nchar(row)
  text <- charToRaw(paste0("site,note,count\n", strrep(row, rows)))
  first <- text[1:65535]
  second <- text[65536:131070]
  rest <- text[131071:length(text)]
  start <- as.raw(c(0x1f, 0x8b, 0x08, 0, 0, 0, 0, 0, 0, 0x03))
  # `digest()` can leave out a zero at the start of a sum.
  sum <- digest::digest(text, algo = "crc32", serialize = FALSE)
  sum <- strtoi(substring(paste0(strrep("0", 8L - nchar(sum)), sum), c(1L, 5L), c(4L, 8L)), 16L)
  end <- c(as_bytes(sum[[2]], 2L), as_bytes(sum[[1]], 2L), as_bytes(length(text), 4L))
  whole <- c(start, block(first, 0L), block(second, 0L), block(rest, 1L), end)
  found <- damaged_csv_read(whole, fileext = ".csv.gz")
  expect_null(found$error)
  expect_identical(nrow(found$rows), rows)

  # The cut is after the five bytes of the second block. Base R gives the
  # text of the first block and no error.
  cut <- c(start, block(first, 0L), block(second, 0L)[1:5])
  expect_identical(utils::tail(cut, 4L), as.raw(c(0xff, 0xff, 0x00, 0x00)))
  found <- damaged_csv_read(cut, fileext = ".csv.gz", read = function(file) .ms_read_csv(file, damage = "allow"))
  expect_lt(nrow(found$rows), rows)
  found <- damaged_csv_read(cut, fileext = ".csv.gz")
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_identical(found$error$reason, "packed content that is cut short, damaged or followed by other bytes")
})

test_that("every file that the old input rule knew is read to its last row (B-649, B-663)", {
  # The files of the tests of `.ms_csv_input()`, which is gone. A file with a
  # short last line has a row for that line. A file that the rule gave to
  # readr as it was, for the risk that R ends, is now read too.
  rows <- function(bytes) {
    found <- damaged_csv_read(bytes)
    if (is.null(found$rows)) class(found$error)[[1]] else nrow(found$rows)
  }
  two_rows <- c(
    "a,b\n1,2\n3", "a,b\r\n1,2\r\n3", "a,b\r\n1,2\r\n3\r", "a,b\r1,2\r3", "a,b\r1,\"p\nq\"\r3",
    "a,b\n5\" pipe,2\n3", "a,b\n1,2\n3,4", "a,b\n1,2\n3\n", "a,b\r1,2\r3,4", "a,b\r1,2\r3\r",
    # A first line that the rule took for no plain list of cells.
    "a,b\"\n1,2\n3", "a,5\" pipe\n1,2\n3", "\"a\" ,b\n1,2\n3", "a, \"b\"\n1,2\n3", " \"a\",b\n1,2\n3",
    "a\n1\n ", "a\n1\n2"
  )
  for (text in two_rows) {
    expect_identical(rows(text), 2L, info = text)
  }
  for (text in c("a,b\n\"1\"", "a,\"b\"\n1", "\n \n\"a\",b\n1", "\"a,b\",\"5\"\" pipe\",\"\"\r1")) {
    expect_identical(rows(text), 1L, info = text)
  }
  for (text in c("a,b", "a,b\r")) {
    expect_identical(rows(text), 0L, info = text)
  }
  # One quote character inside the quotes of a name closes them, and the
  # quote after it does not close.
  expect_identical(rows("\"a\"\"\"b\",c\n1,2\n3"), "metasalmon_damaged_csv")
  # A UTF-8 byte order mark is no part of the first name, with an empty line
  # below it too, and with the first name in quotes, as Excel can save it.
  mark <- as.raw(c(0xef, 0xbb, 0xbf))
  for (text in c("a,b\n1,2\n3", "\na,b\n1,2\n3", "\"a\",b\n1,2\n3", "a,b\n1,2\n3\n")) {
    found <- damaged_csv_read(c(mark, charToRaw(text)))
    expect_identical(names(found$rows), c("a", "b"), info = text)
    expect_identical(found$rows$a, c("1", "3"), info = text)
  }
  expect_identical(dim(damaged_csv_read(mark)$rows), c(0L, 0L))
  # A header line that is longer than the buffer of a connection of readr:
  # the reader stopped with `connection buffer`.
  wide <- paste0(paste(sprintf("c%05d", 1:20000), collapse = ","), "\n", strrep("1,", 19999), "1\n2,3")
  found <- damaged_csv_read(wide)
  expect_identical(dim(found$rows), c(2L, 20000L))
  expect_identical(unlist(found$rows[2, 1:3], use.names = FALSE), c("2", "3", NA))
  # The reader holds no file open, and leaves no file of its own.
  file <- withr::local_tempfile(fileext = ".csv")
  writeBin(charToRaw("a,b\n1,2\n3"), file)
  open_before <- nrow(showConnections(all = TRUE))
  files_before <- list.files(tempdir(), recursive = TRUE)
  expect_identical(nrow(suppressWarnings(.ms_read_resource_csv(file, NULL))), 2L)
  gc()
  expect_identical(nrow(showConnections(all = TRUE)), open_before)
  expect_identical(list.files(tempdir(), recursive = TRUE), files_before)
  expect_true(file.remove(file))
})

test_that("a carriage return in a value with no quotes does not move a row (B-651)", {
  # readr reads with several threads, and a thread can start at such a
  # carriage return. Then the text after it was the first value of a row, in
  # some of these 20,000 rows, with the right number of rows and nothing
  # reported.
  numbers <- as.character(seq_len(20000L))
  whole <- data.frame(site = paste0("S", numbers), note = "x\ry", n = numbers)
  found <- damaged_csv_read(paste0("site,note,n\n", paste0("S", numbers, ",x\ry,", numbers, "\n", collapse = "")))
  # The number of rows that are wrong, and no comparison of the two tables:
  # that one takes minutes where they differ.
  expect_identical(dim(found$rows), dim(whole))
  expect_identical(sum(!mapply(identical, as.list(found$rows), as.list(whole))), 0L)
  expect_length(found$warnings, 0L)

  # A computer with one core reads such a file right with any number of
  # threads, so the call is tested too: each read of readr has one thread.
  read_csv <- readr::read_csv
  threads <- list()
  local_mocked_bindings(
    read_csv = function(...) {
      threads[[length(threads) + 1L]] <<- list(...)[["num_threads"]]
      read_csv(...)
    },
    .package = "readr"
  )
  for (text in c("a,b\n1,2\n", "a,b\n1,2\n3", "a\n1\n\n2\n", "a,b\n1,2,\n")) {
    damaged_csv_read(text)
    damaged_csv_read(text, read = function(file) .ms_read_metadata_csv(file))
  }
  expect_gte(length(threads), 8L)
  expect_true(all(vapply(threads, identical, logical(1), 1)))
})

test_that("a full disk stops the reader, and no row is lost without a word (B-651)", {
  # A file with no line end at its end is read from a temporary copy. On a full
  # disk `writeBin()` writes a part of that copy and gives a warning only.
  file <- withr::local_tempfile(fileext = ".csv")
  writeBin(charToRaw("site,count\nA,1\nB,2"), file)
  write <- writeBin
  testthat::local_mocked_bindings(
    writeBin = function(object, con, ...) {
      if (is.character(con)) {
        write(utils::head(object, 12L), con, ...)
        warning("problem writing to connection")
      } else {
        write(object, con, ...)
      }
    },
    .package = "base"
  )
  expect_error(suppressWarnings(.ms_read_resource_csv(file, NULL)), "disk may be full")
})

test_that("the carriage return of a line end is no part of a value (B-651)", {
  # vroom takes the carriage return of a CRLF line end off the last cell of a
  # row only where that cell is in the last column that it reads. So a reader
  # that trims no white space had `x\r` for the last value of a row with too
  # few cells, and for that of each other row of a file where one row has a
  # blank cell after its last column.
  read <- function(file) .ms_read_csv(file, trim_ws = FALSE)
  found <- damaged_csv_read("a,b\r\n1,x\r\n3,y,\r\n5,z\r\n", read = read)
  expect_identical(found$rows, data.frame(a = c("1", "3", "5"), b = c("x", "y", "z")))
  expect_identical(damaged_csv_classes(found$warnings), "metasalmon_extra_cells")
  # A row with too few cells, in a file that readr reads from its path, and
  # in one with no line end at its end, which it reads from a copy.
  short <- data.frame(a = c("1", "3"), b = c("x", "y"), c = c(NA, "z"))
  expect_identical(damaged_csv_read("a,b,c\r\n1,x\r\n3,y,z\r\n", read = read)$rows, short)
  expect_identical(damaged_csv_read("a,b,c\r\n1,x\r\n3,y,z", read = read)$rows, short)
  # A cell with no text before the line end is a missing value.
  expect_identical(damaged_csv_read("a,b,c\r\n1,\r\n3,y,z\r\n", read = read)$rows$b, c(NA, "y"))
  # A carriage return in quotes is text of the value.
  expect_identical(damaged_csv_read("a,b,c\r\n1,\"x\r\"\r\n3,y,z\r\n", read = read)$rows$b, c("x\r", "y"))
  expect_identical(damaged_csv_read("a,b,c\n1,\"x\r\"\n3,y,z\n", read = read)$rows$b, c("x\r", "y"))
})

test_that("a carriage return before CRLF is a part of that line end (B-651)", {
  # Python on Windows writes CR CR LF for each line end of a file that it did
  # not open with `newline = ""`. The first of the three was read as a line
  # end of its own, so each row had an empty line after it. That line is a row
  # of missing values in a table with one column: `a` was NA, 1, NA, 2, NA.
  keep_ws <- function(file) .ms_read_csv(file, trim_ws = FALSE)
  for (read in list(function(file) .ms_read_resource_csv(file, NULL), keep_ws)) {
    expect_identical(damaged_csv_read("a\r\r\n1\r\r\n2\r\r\n", read = read)$rows, data.frame(a = c("1", "2")))
    # With no line end after the last row, and with each value in quotes.
    expect_identical(damaged_csv_read("a\r\r\n1\r\r\n2", read = read)$rows, data.frame(a = c("1", "2")))
    expect_identical(damaged_csv_read("a\r\r\n\"1\"\r\r\n\"2\"\r\r\n", read = read)$rows, data.frame(a = c("1", "2")))
    # A line with no text is still a row of such a table (B-540).
    expect_identical(damaged_csv_read("a\r\r\n1\r\r\n\r\r\n2\r\r\n", read = read)$rows$a, c("1", NA, "2"))
    # A table with two columns has no carriage return in its last value, also
    # in a read that trims no white space, and a short row has its warning.
    found <- damaged_csv_read("a,b\r\r\n1,x\r\r\n3\r\r\n5,z\r\r\n", read = read)
    expect_identical(found$rows, data.frame(a = c("1", "3", "5"), b = c("x", NA, "z")))
    expect_identical(damaged_csv_classes(found$warnings), "metasalmon_short_rows")
    # The three bytes in a value in quotes are text of the value.
    expect_identical(damaged_csv_read("a\r\r\n\"p\r\r\nq\"\r\r\n2\r\r\n", read = read)$rows$a, c("p\r\r\nq", "2"))
  }
  # A message counts the three bytes as one line end: it said line 5.
  open <- damaged_csv_read("a\r\r\n1\r\r\n\"x\r\r\n")
  expect_s3_class(open$error, "metasalmon_damaged_csv")
  expect_match(damaged_csv_said(open$error), "Line 3 of the file has that quote.", fixed = TRUE)
  nul <- damaged_csv_read(c(charToRaw("a\r\r\n1\r\r\n2"), as.raw(0x00), charToRaw("\r\r\n")))
  expect_match(damaged_csv_said(nul$error), "Line 3 of the file has the first NUL byte.", fixed = TRUE)
})

test_that("a carriage return before CRLF is a part of that line end after some rows only (B-651)", {
  # Only a file whose first line ends with CR CR LF had the rule of the test
  # above. Below a header that ends with CRLF or LF, the carriage return
  # before CRLF was text: after a value in quotes the reader stopped and said
  # that the value has a quote that is not written twice, and after another
  # value a read that trims no white space had it in the value.
  for (trim_ws in c(TRUE, FALSE)) {
    read <- function(file) .ms_read_csv(file, trim_ws = trim_ws)
    info <- paste("trim_ws", trim_ws)
    found <- damaged_csv_read("a,b\r\n1,\"x, y\"\r\r\n2,z\r\r\n", read = read)
    expect_null(found$error, info = info)
    expect_identical(found$rows, data.frame(a = c("1", "2"), b = c("x, y", "z")), info = info)
    expect_length(found$warnings, 0L)
    # A mixture of line ends: LF, CR CR LF after a value with no quotes and
    # after one in quotes, CRLF, and none after the last row.
    found <- damaged_csv_read("a,b\n1,x\r\r\n2,\"y, z\"\r\r\n3,w\r\n4,\"v\"\n5,u\r\r\n6,t", read = read)
    expect_null(found$error, info = info)
    expect_identical(
      found$rows,
      data.frame(a = c("1", "2", "3", "4", "5", "6"), b = c("x", "y, z", "w", "v", "u", "t")),
      info = info
    )
    expect_length(found$warnings, 0L)
    # The three bytes in a value in quotes are text of the value.
    found <- damaged_csv_read("a,b\r\n1,\"x\r\r\ny\"\r\r\n2,z\r\n", read = read)
    expect_identical(found$rows$b, c("x\r\r\ny", "z"), info = info)
    # A longer run of carriage returns before a line feed is one line end too,
    # also in a file with old Mac line ends: `a` was 1, NA, 2 there.
    expect_identical(damaged_csv_read("a\r\n1\r\r\r\n2\r\r\r\n", read = read)$rows, data.frame(a = c("1", "2")), info = info)
    expect_identical(damaged_csv_read("a\r1\r\r\r\n2\r", read = read)$rows, data.frame(a = c("1", "2")), info = info)
  }
  # A message counts such a run as one line end: it said line 4.
  open <- damaged_csv_read("a\r\n1\r\r\r\n\"x\r\r\r\n")
  expect_s3_class(open$error, "metasalmon_damaged_csv")
  expect_match(damaged_csv_said(open$error), "Line 3 of the file has that quote.", fixed = TRUE)
})

test_that("a header line of more than 64 KiB does not hide the line ends of a file (B-663)", {
  # The rule that finds the line end of a file looked at its first 64 KiB. A
  # file with old Mac line ends, a longer header line and a line feed in a
  # value had no row.
  found <- damaged_csv_read(paste0("site,", strrep("n", 70000L), "\rA,\"x\ny\"\rB,z\r"))
  expect_identical(dim(found$rows), c(2L, 2L))
  expect_identical(found$rows$site, c("A", "B"))
  expect_identical(found$rows[[2]], c("x\ny", "z"))
  # The carriage return of a CRLF line end after a header line of 65,535
  # bytes was the last byte of that part, and the line feed was not looked
  # at: the file had one row more, and a line feed at the start of each value.
  found <- damaged_csv_read(paste0(strrep("n", 65535L), "\r\nA\r\nB\r\n"))
  expect_identical(found$rows[[1]], c("A", "B"))
})

test_that("a file with old Mac line ends is read as one with line feeds (B-663)", {
  # vroom reads such a file through a connection, in parts of 131,071 bytes,
  # and lost a row with too few cells whose line end is at the end of a part.
  # The place of that line end in the file is 131,071 and `shift`.
  start <- "site,kind,count\r"
  row <- "A,x,1.5\r"
  short <- "Q,mid\r"
  wrong <- character()
  for (shift in -8:8) {
    size <- 131071L + shift
    rows <- (size - nchar(start) - nchar(short)) %/% nchar(row) - 1L
    # The first row is as long as the size needs.
    long <- strrep("a", size - nchar(start) - nchar(short) - rows * nchar(row) - nchar(",x,1.5\r"))
    text <- paste0(start, long, ",x,1.5\r", strrep(row, rows), short)
    found <- damaged_csv_read(paste0(text, strrep(row, 3L)))
    right <- nchar(text) == size && identical(nrow(found$rows), rows + 5L) &&
      identical(unlist(found$rows[rows + 2L, ], use.names = FALSE), c("Q", "mid", NA)) &&
      identical(unlist(found$rows[rows + 5L, ], use.names = FALSE), c("A", "x", "1.5"))
    wrong <- c(wrong, if (!right) as.character(shift))
  }
  expect_identical(wrong, character())

  # A blank line is no row of a table with two columns or more, as in a file
  # with line feeds, and the warning names the row with too few cells. It
  # named the row above the blank line.
  found <- damaged_csv_read("a,b,c\r1,2,3\r\r4,5\r")
  expect_identical(found$rows, data.frame(a = c("1", "4"), b = c("2", "5"), c = c("3", NA)))
  expect_match(
    damaged_csv_said(found$warnings[1][[1]]),
    "The numbers of the rows, counted from the first row below the header: 2.",
    fixed = TRUE
  )
  # In a table with one column it is a row with a missing value.
  expect_identical(damaged_csv_read("a\r1\r\r3\r")$rows$a, c("1", NA, "3"))
  # A carriage return in quotes is text of the value.
  expect_identical(damaged_csv_read("a,b\r1,\"p\rq\"\r3,4\r")$rows$b, c("p\rq", "4"))
  # A quote that is not around a whole value, such as an inch mark: the file
  # keeps its line ends, and each row is read.
  expect_identical(
    damaged_csv_read("a,b\r5\" pipe,2\r3,4\r")$rows,
    data.frame(a = c("5\" pipe", "3"), b = c("2", "4"))
  )
  # Such a file with line feeds too: the header ends with a carriage return,
  # and each row with CRLF. vroom with the line end of an old Mac left each
  # line feed in a cell, so the file had four rows, and the second was `\na2`.
  expect_identical(
    damaged_csv_read("n1\r5\" pipe\r\na2\r\na3\r\n")$rows,
    data.frame(n1 = c("5\" pipe", "a2", "a3"))
  )
  # A line feed in a value in quotes of such a file stays in its value, and
  # the carriage return after those quotes is a line end.
  expect_identical(
    damaged_csv_read("n1,n2\r5\" pipe,\"l1\nl2\"\ra2,b2\r")$rows,
    data.frame(n1 = c("5\" pipe", "a2"), n2 = c("l1\nl2", "b2"))
  )
})

test_that("white space before the quotes of a value does not split the value (B-651, B-663)", {
  # vroom opens a value in quotes only at its first byte, so `A, "x, y"` had
  # three cells, and the reader stopped with the hint to put the value in
  # quotes. metasalmonpy reads it.
  found <- damaged_csv_read("site,note\nA, \"x, y\"\nB,z\n")
  expect_identical(found$rows, data.frame(site = c("A", "B"), note = c("x, y", "z")))
  expect_length(found$warnings, 0L)
  # The same for a name of the header, and for a tab, and with white space
  # after the quotes too.
  found <- damaged_csv_read("\"a\", \"b,c\"\n1,2\n")
  expect_identical(found$rows, data.frame(a = "1", `b,c` = "2", check.names = FALSE))
  found <- damaged_csv_read("a,b\n  \"x, y\" ,\t\"z\"\n")
  expect_identical(found$rows, data.frame(a = "x, y", b = "z"))
  # The same for a file whose first line is a plain list of names and whose
  # last byte is a line feed. readr got the path of such a file, so the first
  # one here had two rows and no message, and the other two had a value in
  # the wrong column. Each is read as the file with no line feed at its end.
  for (end in c("\n", "")) {
    for (blank in c(" ", "\t", " \t ")) {
      found <- damaged_csv_read(paste0("a,b\n5,", blank, "\"x\ny,z\"", end))
      expect_identical(found$rows, data.frame(a = "5", b = "x\ny,z"), info = encodeString(paste0(blank, end)))
      expect_length(found$warnings, 0L)
    }
    found <- damaged_csv_read(paste0("a,b,c\n1, \"x, y\"", end))
    expect_identical(found$rows, data.frame(a = "1", b = "x, y", c = NA_character_), info = encodeString(end))
    expect_identical(vapply(found$warnings, function(w) class(w)[[1]], ""), "metasalmon_short_rows")
    found <- damaged_csv_read(paste0("a,b,c\na1, \"l1\nl2\",c1", end))
    expect_identical(found$rows, data.frame(a = "a1", b = "l1\nl2", c = "c1"), info = encodeString(end))
    expect_length(found$warnings, 0L)
  }
  # A reader that trims no white space has the text of such a value as readr
  # has it, which is with its quotes, as on main. The quote opens no value
  # there, so a comma in the value splits it, and the reader stops. The stop
  # says what to do about the quote.
  no_trim <- function(file) .ms_read_csv(file, trim_ws = FALSE)
  for (end in c("\n", "")) {
    found <- damaged_csv_read(paste0("a,b\n1, \"x\"", end), read = no_trim)
    expect_identical(found$rows, data.frame(a = "1", b = " \"x\""), info = encodeString(end))
  }
  hint <- paste(
    "Row 1 below the header has a double quote after a space or a tab.",
    "This read keeps white space, so that quote opens no value. Take the white space before the quote out."
  )
  found <- damaged_csv_read("a,b\nA, \"x, y\"\n", read = no_trim)
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_match(damaged_csv_said(found$error), hint, fixed = TRUE)
  # So does the reader that leaves out a value with no column, in its warning.
  leave_out <- function(file) .ms_read_csv(file, trim_ws = FALSE, damage = "leave_out_extra")
  found <- damaged_csv_read("a,b\nA,\t\"x, y\"\n", read = leave_out)
  expect_match(damaged_csv_said(found$warnings[1][[1]]), hint, fixed = TRUE)
  # A read that trims white space has no such hint, and nor has a row with
  # no such quote.
  found <- damaged_csv_read("a,b\nA, \"x, y\",9\n")
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_no_match(damaged_csv_said(found$error), "white space", fixed = TRUE)
  found <- damaged_csv_read("a,b\n1,2,3\n", read = no_trim)
  expect_no_match(damaged_csv_said(found$error), "white space", fixed = TRUE)
})

test_that("one row with thousands of cells stops the reader, and is not read at its width (B-651)", {
  # A read at the width of the widest row holds that many cells for each row.
  # One row of 8,000 cells in 20,000 rows took 1.2 GB and then stopped with
  # `std::bad_alloc`. This file is smaller, and has the same rule.
  rows <- paste0("S", 1:2000, ",x,", 1:2000)
  rows[[1000]] <- paste0(rows[[1000]], strrep(",", 1997L))
  text <- paste0("site,kind,count\n", paste(rows, collapse = "\n"), "\n")
  found <- damaged_csv_read(text)
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_match(
    damaged_csv_said(found$error),
    "Row 1000 below the header has 2000 cells, and the header has 3.",
    fixed = TRUE
  )
  # A caller that asks only what is in the file gets its rows.
  found <- damaged_csv_read(text, read = function(file) .ms_read_metadata_csv(file, damage = "allow"))
  expect_identical(dim(found$rows), c(2000L, 3L))
  # A file whose rows all have one blank cell more than the header is read at
  # that width: it has a byte for each cell.
  found <- damaged_csv_read(paste0("site,kind,count\n", paste0(rows[-1000], ",", collapse = "\n"), "\n"))
  expect_identical(dim(found$rows), c(1999L, 3L))
  expect_match(damaged_csv_said(found$warnings[1][[1]]), "has 1999 rows with more cells than the header.", fixed = TRUE)
})

test_that("a file with no damage is read by the rules of a data file (B-651)", {
  # These rules are not those of readr for the path of a file.
  metadata <- function(file) .ms_read_metadata_csv(file)
  # An empty line below the header of a file with one column is a row with a
  # missing value, in a metadata file as in a data file (B-540).
  expect_identical(damaged_csv_read("a\n\n1\n", read = metadata)$rows, data.frame(a = c(NA, "1")))
  # A file with no text has no column.
  for (text in c("", "\n\n", " \n")) {
    expect_identical(dim(damaged_csv_read(text, read = metadata)$rows), c(0L, 0L), info = encodeString(text))
  }
  # A cell with no column and the text `NA` is a value, also for a reader for
  # which `NA` is a missing value. metasalmonpy stops for it too: only a cell
  # with no text is missing there.
  with_na <- function(file) .ms_read_csv(file, na = c("", "NA"))
  found <- damaged_csv_read("a,b\n1,2,NA\n", read = with_na)
  expect_s3_class(found$error, "metasalmon_damaged_csv")
  expect_match(damaged_csv_said(found$error), "and the value \"NA\" has no column.", fixed = TRUE)
  # In a column of the header, that text is a missing value for that reader.
  expect_identical(damaged_csv_read("a,b\n1,NA,\n", read = with_na)$rows, data.frame(a = "1", b = NA_character_))
})
