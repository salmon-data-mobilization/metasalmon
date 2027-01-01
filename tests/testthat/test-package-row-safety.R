# A read and a rewrite of a package keep its rows, or stop and say why. Each
# test here is one way that rows, or the text of a cell, were lost in silence in
# 0.6.3 (hub items B-538, B-540, B-542, B-543, B-545, B-546 and B-548).

# A package of the tables `a` and `b`, with one row each.
row_safety_package <- function(file_names = c("data/a.csv", "data/b.csv"),
                               env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables$file_name <- file_names
  suppressMessages(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = root, overwrite = TRUE
  ))
  root
}

row_safety_edit <- function(root, relative, change) {
  path <- file.path(root, relative)
  frame <- readr::read_csv(
    path,
    col_types = readr::cols(.default = readr::col_character()), na = ""
  )
  readr::write_csv(change(frame), path, na = "")
  root
}

row_safety_rewrite <- function(package, root, ...) {
  write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = root, overwrite = TRUE, ...
  )
}

# What a rewrite with `prune = TRUE` says when it stops, or "no stop".
row_safety_prune_stop <- function(package, root) {
  tryCatch(
    {
      suppressMessages(suppressWarnings(row_safety_rewrite(package, root, prune = TRUE)))
      "no stop"
    },
    error = conditionMessage
  )
}

# What a condition said, on one line.
row_safety_one_line <- function(said) {
  gsub("\\s+", " ", paste(said, collapse = " "))
}

# The bytes of every file under `root`, by its path.
row_safety_bytes <- function(root) {
  files <- sort(list.files(root, recursive = TRUE, all.files = TRUE))
  stats::setNames(lapply(file.path(root, files), readBin, "raw", 1e6), files)
}

# What the reader and the writer say of rows that are copies, before they say
# to delete a row: 0.6.3 left equal rows too after it lost a data file.
row_safety_backup_first <- "metasalmon 0.6.3 or an earlier release can leave equal rows like these after it lost a data file, so compare the package with a backup before you delete a row."

test_that("two rows of tables.csv with one table_id do not lose a file (B-538)", {
  root <- row_safety_package()
  # A copied row whose id was not changed.
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- "a"
    rows
  })
  before <- row_safety_bytes(root)

  # The reader returns what it did, and now says what the resource holds.
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 1L)
  expect_match(said, "2 rows with the table_id \"a\"")
  expect_match(said, "holds the rows of 'data/b.csv', and not those of 'data/a.csv'")
  expect_named(package$resources, "a")
  expect_equal(package$resources$a$n, 2)

  # The rewrite put the rows of `data/b.csv` in `data/a.csv` and removed `data/b.csv`.
  error <- expect_error(
    suppressMessages(row_safety_rewrite(package, root)),
    "2 rows with the table_id \"a\""
  )
  expect_match(conditionMessage(error), "'data/a.csv' and 'data/b.csv'")
  expect_match(conditionMessage(error), "data of one row would be lost")
  expect_match(conditionMessage(error), "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # Validation still refuses with its own message, and the warning comes once.
  said <- capture_warnings(expect_error(
    suppressMessages(validate_salmon_datapackage(root)),
    "Duplicate table_id values in tables.csv: a"
  ))
  expect_length(grep("rows with the table_id", said), 1L)
})

test_that("ids that differ only by a space are one id to the writer (B-538)", {
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  before <- row_safety_bytes(root)
  # `tables.csv` would have `a` and `a `, and a reader trims both to `a`.
  package$tables$table_id <- c("a", "a ")
  expect_error(
    suppressMessages(suppressWarnings(row_safety_rewrite(package, root))),
    "2 rows with the table_id \"a\""
  )
  expect_identical(row_safety_bytes(root), before)

  # Two rows of one file with nothing in the description: copies. The text
  # that the writer puts in a blank description has the id in it, with and
  # without the space, and that is no difference between the rows.
  copied <- package
  copied$tables <- copied$tables[c(1, 1, 2), ]
  copied$tables$table_id <- c("a", "a ", "b")
  copied$tables$description[1:2] <- NA
  copied$tables$observation_unit[1:2] <- NA
  error <- expect_error(
    suppressMessages(suppressWarnings(row_safety_rewrite(copied, root))),
    "2 rows with the table_id \"a\""
  )
  expect_match(conditionMessage(error), "they are equal in every other column, so they are copies of one row", fixed = TRUE)
  expect_no_match(conditionMessage(error), "they differ in")
  expect_identical(row_safety_bytes(root), before)

  # A row with no file_name is named as one.
  package$tables$file_name <- c("data/a.csv", NA)
  expect_error(
    suppressMessages(suppressWarnings(row_safety_rewrite(package, root))),
    "'data/a.csv' and '(no file_name)'",
    fixed = TRUE
  )
})

test_that("the writer says what rows with one table_id are to each other (B-538)", {
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  # A file at the root too: `a.csv` and `data/a.csv` are two files.
  writeLines(c("n", "9"), file.path(root, "a.csv"))
  before <- row_safety_bytes(root)
  stopped <- function(file_names, change = identity) {
    package$tables <- package$tables[c(rep(1, length(file_names)), 2), ]
    package$tables$file_name[seq_along(file_names)] <- file_names
    package$tables <- change(package$tables)
    error <- expect_error(
      suppressMessages(row_safety_rewrite(package, root)),
      paste(length(file_names), "rows with the table_id \"a\"")
    )
    expect_match(conditionMessage(error), "No file was changed.", fixed = TRUE)
    expect_identical(row_safety_bytes(root), before)
    conditionMessage(error)
  }

  # (a) Two files: the data of one of them would be lost.
  said <- stopped(c("data/a.csv", "data/other.csv"))
  expect_match(said, "so the data of one row would be lost")
  expect_match(said, "these rows: 'data/a.csv' and 'data/other.csv'.", fixed = TRUE)
  expect_match(said, "Give each row its own table_id")
  # Two names that the writer would put at one place in `data/` are two files
  # all the same, and here both are on disk. They are never called copies.
  for (other in c("a.csv", "exports/a.csv")) {
    said <- stopped(c("data/a.csv", other))
    expect_match(said, "so the data of one row would be lost", info = other)
    expect_match(said, paste0("these rows: 'data/a.csv' and '", other, "'."), fixed = TRUE, info = other)
    expect_no_match(said, "copies", info = other)
    expect_no_match(said, "delete the rest", info = other)
    expect_match(said, "Give each row its own table_id", info = other)
  }
  # Three rows, two files: each file is named once.
  said <- stopped(c("data/a.csv", "./data/a.csv", "data/other.csv"))
  expect_match(said, "these rows: 'data/a.csv' and 'data/other.csv'.", fixed = TRUE)
  expect_match(said, "would be lost")

  # (b) One file, and rows that are equal in every other column: copies. No
  # data would be lost, so the message does not say so. Two spellings of one
  # path are one file.
  for (file_names in list(
    c("data/a.csv", "data/a.csv"), c("data/a.csv", "./data/a.csv"),
    c("data/a.csv", "data//a.csv", "data/a.csv")
  )) {
    said <- stopped(file_names)
    expect_no_match(said, "would be lost")
    expect_match(
      said,
      "These rows all name one file, 'data/a.csv', and they are equal in every other column, so they are copies of one row.",
      fixed = TRUE
    )
    expect_no_match(said, "'data/a.csv' and")
    # A backup first, because 0.6.3 left equal rows too after it lost a file.
    expect_match(said, row_safety_backup_first, fixed = TRUE)
    expect_match(said, "before you delete a row\\.\n.*Keep one of these rows, and delete the rest\\.")
    expect_no_match(said, "Give each row its own table_id")
    expect_no_match(said, "left a package like this", fixed = TRUE)
  }
  # A missing value and an empty text are one empty cell in the file.
  said <- stopped(c("data/a.csv", "data/a.csv"), function(rows) {
    rows$primary_key[1:2] <- c(NA, "")
    rows
  })
  expect_match(said, "copies of one row")
  # The rows are compared as they are given. The writer puts a text in a blank
  # description, and that text is the one that the other row has here. The
  # reader says that these rows differ, so the writer does too.
  expect_match(package$tables$description[1], "^MISSING DESCRIPTION: ")
  said <- stopped(c("data/a.csv", "data/a.csv"), function(rows) {
    rows$description[1] <- NA
    rows
  })
  expect_match(said, "they differ in description, so they are not copies of one row", fixed = TRUE)
  expect_match(said, "Compare the package with a backup before you delete a row.", fixed = TRUE)
  expect_no_match(said, "delete the rest")

  # (c) One file, and rows that differ: two tables, and no row to delete.
  said <- stopped(c("data/a.csv", "data/a.csv"), function(rows) {
    rows$table_label[2] <- "Sites"
    rows$description[2] <- "One row for each site."
    rows
  })
  expect_no_match(said, "would be lost")
  expect_match(
    said,
    "These rows all name one file, 'data/a.csv', and they differ in table_label and description, so they are not copies of one row.",
    fixed = TRUE
  )
  expect_match(said, "metasalmon 0.6.3 and the releases before it left a package like this after they lost a data file", fixed = TRUE)
  expect_match(said, "Compare the package with a backup before you delete a row.", fixed = TRUE)
  expect_match(said, "keep one row for 'data/a.csv', and give each other table a table_id and a file_name of its own", fixed = TRUE)
  expect_no_match(said, "delete the rest")
  expect_no_match(said, "Keep one of these rows")

  # One file and a row with none: no file can be lost, and the rows are no copies.
  said <- stopped(c("data/a.csv", NA))
  expect_no_match(said, "would be lost")
  expect_no_match(said, "copies")
  expect_no_match(said, "0.6.3", fixed = TRUE)
  expect_match(said, "'data/a.csv' and '(no file_name)'", fixed = TRUE)
  expect_match(said, "Give each row its own table_id")
})

test_that("one rule says what rows with one table_id are to each other (B-538)", {
  rows <- data.frame(
    table_id = c("a", "a "), file_name = c("data/a.csv", "./data/a.csv"),
    table_label = c("A", "A"), description = c(NA, "")
  )
  kind <- function(files, rows) .ms_rows_of_one_id(rows, files)
  # The id and the file_name are not compared: the caller has done that.
  expect_identical(kind(c("x", "x"), rows), list(kind = "copies", columns = character()))
  expect_identical(kind(c("x", "y"), rows)$kind, "files")
  expect_identical(kind(c("x", "y", NA), rows[c(1, 1, 2), ])$kind, "files")
  expect_identical(kind(c("x", NA), rows)$kind, "unnamed")
  expect_identical(kind(c(NA_character_, NA), rows)$kind, "unnamed")
  rows$table_label[2] <- "B"
  rows$description[2] <- "text"
  expect_identical(
    kind(c("x", "x"), rows),
    list(kind = "differ", columns = c("table_label", "description"))
  )
  # Two files come first: rows that differ and name two files are no puzzle.
  expect_identical(kind(c("x", "y"), rows)$kind, "files")
})

test_that("a package that release 0.6.3 left after it lost a data file is not told to delete a row (B-538)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(catch = data.frame(n = 1:2), sites = data.frame(site = c("A", "B"))),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  # What 0.6.3 left of the rows `catch,data/catch.csv` and `catch,data/sites.csv`:
  # both rows name the file of the first table, that file has the rows of the
  # second one, and the file of the second one is gone.
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- "catch"
    rows$file_name <- "data/catch.csv"
    rows$table_label <- c("Catch", "Sites")
    rows
  })
  file.rename(file.path(root, "data", "sites.csv"), file.path(root, "data", "catch.csv"))
  before <- row_safety_bytes(root)
  expect_identical(list.files(file.path(root, "data")), "catch.csv")

  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 1L)
  expect_match(said, "2 rows with the table_id \"catch\"")
  expect_match(said, "holds the rows of 'data/catch.csv'.", fixed = TRUE)
  expect_match(said, "All of these rows name that file, and they differ in table_label", fixed = TRUE)
  expect_match(said, "so they are not copies of one row", fixed = TRUE)
  expect_match(said, "metasalmon 0.6.3 and the releases before it left a package like this after they lost a data file", fixed = TRUE)
  expect_match(said, "Compare the package with a backup before you delete a row.", fixed = TRUE)
  expect_match(said, "keep one row for 'data/catch.csv' in 'metadata/tables.csv', give each other table a table_id and a file_name of its own", fixed = TRUE)
  expect_no_match(said, "delete the rest")
  expect_named(package$resources, "catch")

  error <- expect_error(
    suppressMessages(row_safety_rewrite(package, root)),
    "2 rows with the table_id \"catch\""
  )
  expect_match(conditionMessage(error), "These rows all name one file, 'data/catch.csv', and they differ in table_label", fixed = TRUE)
  expect_match(conditionMessage(error), "after they lost a data file", fixed = TRUE)
  expect_match(conditionMessage(error), "Compare the package with a backup before you delete a row.", fixed = TRUE)
  expect_no_match(conditionMessage(error), "delete the rest")
  expect_no_match(conditionMessage(error), "would be lost")
  expect_identical(row_safety_bytes(root), before)
})

test_that("equal rows that release 0.6.3 left after it lost a data file are not deleted without a backup (B-538)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(catch = data.frame(n = 1:2), sites = data.frame(site = c("A", "B"))),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  # A copied row with only another `file_name`: `catch,data/catch.csv` and
  # `catch,data/sites.csv`. This is what a read and a rewrite with 0.6.3 left
  # of it: two equal rows, the rows of `sites` in the file of `catch`, and no
  # `data/sites.csv`. A package with a copied row and no loss looks the same.
  row_safety_edit(root, "metadata/tables.csv", function(rows) rows[c(1, 1), ])
  file.rename(file.path(root, "data", "sites.csv"), file.path(root, "data", "catch.csv"))
  before <- row_safety_bytes(root)
  expect_identical(list.files(file.path(root, "data")), "catch.csv")

  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 1L)
  expect_match(said, "2 rows with the table_id \"catch\"")
  expect_match(said, "so they are copies of one row", fixed = TRUE)
  expect_match(said, row_safety_backup_first, fixed = TRUE)
  expect_equal(package$resources$catch$site, c("A", "B"))

  said <- tryCatch(
    {
      suppressMessages(row_safety_rewrite(package, root))
      "no stop"
    },
    error = conditionMessage
  )
  expect_match(said, "2 rows with the table_id \"catch\"")
  expect_match(said, "so they are copies of one row", fixed = TRUE)
  # One wording in the reader and in the writer.
  expect_match(said, row_safety_backup_first, fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
})

test_that("each repeated id of tables.csv gets its own warning (B-538)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2), c = data.frame(n = 3), d = data.frame(n = 4)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- c("a", "a", "c", "c")
    rows
  })
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 2L)
  expect_match(said[[1]], "2 rows with the table_id \"a\"")
  expect_match(said[[1]], "holds the rows of 'data/b.csv', and not those of 'data/a.csv'")
  expect_match(said[[2]], "2 rows with the table_id \"c\"")
  expect_match(said[[2]], "holds the rows of 'data/d.csv', and not those of 'data/c.csv'")
  expect_named(package$resources, c("a", "c"))
})

test_that("a repeated id that the call has no data for is written as before (B-538)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2), c = data.frame(n = 3)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- c("a", "a", "c")
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  before <- row_safety_bytes(root)
  # Two rows with the id `a`, and data for table `c` only: no data can go to the
  # wrong row, so the writer does not stop, and the two files stay as they are.
  package$resources <- list(c = data.frame(n = 30))
  expect_no_error(suppressMessages(suppressWarnings(row_safety_rewrite(package, root))))
  after <- row_safety_bytes(root)
  expect_identical(rawToChar(after[["data/c.csv"]]), "n\n30\n")
  expect_identical(after[c("data/a.csv", "data/b.csv")], before[c("data/a.csv", "data/b.csv")])
  expect_identical(after[["metadata/tables.csv"]], before[["metadata/tables.csv"]])
})

test_that("the reader says what a repeated id holds in each case (B-538)", {
  root <- row_safety_package()
  # A file at the root too: `a.csv` and `data/a.csv` are two files.
  writeLines(c("n", "9"), file.path(root, "a.csv"))
  tables <- file.path(root, "metadata", "tables.csv")
  two_tables <- readBin(tables, "raw", 1e6)
  warned <- function(file_names, copy = TRUE) {
    writeBin(two_tables, tables)
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      # A row that was copied, or the rows of two tables.
      rows <- if (copy) rows[rep(1, length(file_names)), ] else rows
      rows$table_id <- "a"
      rows$file_name <- file_names
      rows
    })
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, "a")
    list(said = grep("rows with the table_id", said, value = TRUE), all = said, n = package$resources$a$n)
  }

  # (b) One file, and rows that are equal in every other column: copies. Two
  # spellings of one path are one file, as they are to the writer.
  for (file_names in list(
    c("data/a.csv", "data/a.csv"), c("./data/a.csv", "data/a.csv"),
    c("data/a.csv", "data//a.csv", "data/a.csv")
  )) {
    read <- warned(file_names)
    expect_length(read$all, 1L)
    said <- read$said
    expect_match(said, "holds the rows of 'data/a.csv'.", fixed = TRUE)
    expect_no_match(said, "not those of")
    expect_match(
      said,
      "All of these rows name that file, and they are equal in every other column, so they are copies of one row.",
      fixed = TRUE
    )
    # A backup first, because 0.6.3 left equal rows too after it lost a file.
    expect_match(said, row_safety_backup_first, fixed = TRUE)
    expect_match(said, "before you delete a row\\.\n.*Keep one of them in 'metadata/tables\\.csv', and delete the rest\\.")
    expect_no_match(said, "Give each row its own table_id")
    expect_no_match(said, "left a package like this", fixed = TRUE)
  }

  # (c) One file, and rows that differ.
  said <- warned(c("data/a.csv", "./data/a.csv"), copy = FALSE)$said
  expect_no_match(said, "not those of")
  expect_match(said, "All of these rows name that file, and they differ in table_label", fixed = TRUE)
  expect_match(said, "so they are not copies of one row", fixed = TRUE)
  expect_match(said, "Compare the package with a backup before you delete a row.", fixed = TRUE)
  expect_no_match(said, "delete the rest")

  # A blank description beside one with the text that the writer puts in a
  # blank one: the rows differ, as they do to the writer.
  writeBin(two_tables, tables)
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows <- rows[c(1, 1), ]
    rows$description[1] <- NA
    rows
  })
  said <- capture_warnings(suppressMessages(read_salmon_datapackage(root)))
  expect_match(said, "they differ in description, so they are not copies of one row", fixed = TRUE)

  # (a) Two files that are both there, with names that the writer would put at
  # one place: the rows of one are left out, and the rows are no copies.
  read <- warned(c("data/a.csv", "a.csv"))
  expect_equal(read$n, 9)
  expect_length(read$all, 1L)
  expect_match(read$said, "holds the rows of 'a.csv', and not those of 'data/a.csv'.", fixed = TRUE)
  expect_no_match(read$said, "copies")
  expect_match(read$said, "Give each row its own table_id")
  # Three rows, two files: the file that is left out is named once.
  said <- warned(c("data/a.csv", "./data/a.csv", "data/b.csv"))$said
  expect_match(said, "holds the rows of 'data/b.csv', and not those of 'data/a.csv'.", fixed = TRUE)

  # One row with no file, and one whose file is not there.
  said <- warned(c("data/b.csv", NA))$said
  expect_match(said, "holds the rows of 'data/b.csv'\\.")
  expect_no_match(said, "copies")
  expect_no_match(said, "0.6.3", fixed = TRUE)
  expect_match(said, "Give each row its own table_id")
  read <- warned(c("data/b.csv", "data/none.csv"))
  expect_length(read$all, 2L)
  expect_match(read$all[[1]], "not found, skipping")
  expect_match(read$said, "holds the rows of 'data/b.csv'\\.")
  expect_no_match(read$said, "copies")
  expect_match(read$said, "Give each row its own table_id")

  # A package with one row for each id says nothing.
  writeBin(two_tables, tables)
  expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
})

test_that("a row of tables.csv with no table_id does not move a data file (B-542)", {
  # A row with only a dataset_id, such as a spreadsheet leaves above the others.
  half_empty <- function(root, first = TRUE) {
    path <- file.path(root, "metadata", "tables.csv")
    lines <- readLines(path)
    blank <- paste0("d", strrep(",", lengths(strsplit(lines[[1]], ",")) - 1L))
    writeLines(if (first) c(lines[[1]], blank, lines[-1]) else c(lines, blank), path)
  }
  in_data <- function(root) sort(list.files(file.path(root, "data"), recursive = TRUE))
  for (first in c(TRUE, FALSE)) {
    root <- row_safety_package(c("data/sub/a.csv", "data/sub/b.csv"))
    half_empty(root, first)
    package <- suppressMessages(read_salmon_datapackage(root))
    expect_named(package$resources, c("a", "b"))
    # The match of an id with the blank one was NA, so table `a` had no path: it
    # went to `data/a.csv`, and `data/sub/a.csv` was removed.
    said <- capture_messages(row_safety_rewrite(package, root))
    expect_false(any(grepl("Removed", said)), info = first)
    expect_identical(in_data(root), c("sub/a.csv", "sub/b.csv"), info = first)
    paths <- suppressMessages(read_salmon_datapackage(root))$tables$file_name
    expect_setequal(paths, c(NA, "data/sub/a.csv", "data/sub/b.csv"))
  }

  # Nor does the writer stop for a file of the person that it would not touch.
  root <- row_safety_package(c("data/sub/a.csv", "data/sub/b.csv"))
  writeLines(c("my,own", "notes,here"), file.path(root, "data", "a.csv"))
  half_empty(root)
  package <- suppressMessages(read_salmon_datapackage(root))
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("my,own", "notes,here"))
  expect_identical(in_data(root), c("a.csv", "sub/a.csv", "sub/b.csv"))
})

test_that("a file whose row has no table_id is not read, and stays (B-542)", {
  root <- row_safety_package(c("data/sub/a.csv", "data/sub/b.csv"))
  for (blank in 1:2) {
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id <- replace(c("a", "b"), blank, NA)
      rows
    })
    file <- c("data/sub/a.csv", "data/sub/b.csv")[[blank]]
    before <- row_safety_bytes(root)[c("data/sub/a.csv", "data/sub/b.csv")]
    # It was a resource with the name NA, and the rewrite stopped with
    # `subscript out of bounds`.
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_length(said, 1L)
    expect_match(said, "1 row with a file_name and no table_id", info = blank)
    expect_match(said, paste0("'", file, "' was not read"), info = blank)
    expect_named(package$resources, c("a", "b")[-blank])
    expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
    expect_identical(
      row_safety_bytes(root)[c("data/sub/a.csv", "data/sub/b.csv")], before
    )
    # Validation still refuses the row, with its own message.
    expect_error(
      suppressWarnings(suppressMessages(validate_salmon_datapackage(root))),
      "field table_id is required by the SDP schema and blank"
    )
  }
})

test_that("prune = TRUE stops before it deletes a file that was not read (B-542)", {
  root <- row_safety_package()
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- NA
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  before <- row_safety_bytes(root)

  # The rewrite of what was read reported success, and `data/b.csv` was gone.
  error <- expect_error(
    suppressMessages(row_safety_rewrite(package, root, prune = TRUE)),
    "`prune = TRUE` would delete 1 data file that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'",
    fixed = TRUE
  )
  expect_match(conditionMessage(error), "give the row a table_id in 'tables.csv', then read the package again")
  expect_match(conditionMessage(error), "delete the row from 'tables.csv', or delete the file")
  expect_match(conditionMessage(error), "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
  # `create_sdp()` writes with the same code.
  expect_error(
    suppressMessages(suppressWarnings(create_sdp(
      list(a = data.frame(n = 1)),
      path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE, prune = TRUE
    ))),
    "`prune = TRUE` would delete 1 data file",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)

  # `prune = FALSE` is as before: the row and its file stay.
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]])

  # A call that writes the file itself has its rows, so it is not stopped.
  repaired <- package
  repaired$tables$table_id[2] <- "b"
  repaired$resources$b <- data.frame(n = 5)
  in_place <- file.path(withr::local_tempdir(), "package")
  file.copy(root, dirname(in_place), recursive = TRUE)
  expect_no_error(suppressMessages(row_safety_rewrite(repaired, in_place, prune = TRUE)))
  expect_identical(readLines(file.path(in_place, "data", "b.csv")), c("n", "5"))

  # With the file deleted, as the message says, there is nothing to lose.
  unlink(file.path(root, "data", "b.csv"))
  expect_no_error(suppressMessages(suppressWarnings(row_safety_rewrite(package, root, prune = TRUE))))
  expect_identical(list.files(file.path(root, "data")), "a.csv")
})

# A package of the tables `a` and `b` with `datapackage.json` and no metadata
# CSVs, in which the resource of `data/b.csv` has no name. `how` is what makes
# the folder a package to the writer. `name` and `path` are other spellings of
# that resource.
row_safety_descriptor_only <- function(how = c("sentinel", "metadata_folder"),
                                       name = NULL, path = "data/b.csv",
                                       env = parent.frame()) {
  how <- match.arg(how)
  root <- row_safety_package(env = env)
  unlink(file.path(root, "metadata"), recursive = TRUE)
  if (how == "metadata_folder") {
    unlink(file.path(root, ".sdp-package"))
    dir.create(file.path(root, "metadata"))
  }
  json <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(json)
  is_table <- vapply(descriptor[["resources"]], function(resource) {
    !startsWith(resource[["path"]], "metadata/")
  }, logical(1))
  descriptor[["resources"]] <- descriptor[["resources"]][is_table]
  descriptor[["sdp"]] <- NULL
  descriptor[["resources"]][[2]][["name"]] <- name
  descriptor[["resources"]][[2]][["path"]] <- path
  jsonlite::write_json(descriptor, json, auto_unbox = TRUE, pretty = TRUE)
  root
}

test_that("prune = TRUE stops for a file that datapackage.json lists with no name (B-542)", {
  for (how in c("sentinel", "metadata_folder")) {
    root <- row_safety_descriptor_only(how)
    expect_false(file.exists(file.path(root, "metadata", "tables.csv")), info = how)
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "'datapackage.json' has 1 row with a file_name and no table_id, so 'data/b.csv' was not read", info = how)
    expect_named(package$resources, "a")
    before <- row_safety_bytes(root)

    # The rewrite of what was read reported success, and `data/b.csv` was gone.
    error <- expect_error(
      suppressMessages(suppressWarnings(row_safety_rewrite(package, root, prune = TRUE))),
      "`prune = TRUE` would delete 1 data file that 'datapackage.json' lists in a resource with no name: 'data/b.csv'",
      fixed = TRUE, info = how
    )
    expect_match(conditionMessage(error), "give the resource a name in 'datapackage.json', then read the package again", info = how)
    expect_match(conditionMessage(error), "delete the resource from 'datapackage.json', or delete the file", info = how)
    expect_no_match(conditionMessage(error), "tables.csv", fixed = TRUE, info = how)
    expect_match(conditionMessage(error), "No file was changed.", fixed = TRUE, info = how)
    expect_identical(row_safety_bytes(root), before, info = how)
    # `create_sdp()` writes with the same code.
    expect_error(
      suppressMessages(suppressWarnings(create_sdp(
        list(a = data.frame(n = 1)),
        path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE, prune = TRUE
      ))),
      "that 'datapackage.json' lists in a resource with no name",
      fixed = TRUE, info = how
    )
    expect_identical(row_safety_bytes(root), before, info = how)

    # A call that writes the file itself has its rows, so it is not stopped.
    in_place <- file.path(withr::local_tempdir(), "package")
    file.copy(root, dirname(in_place), recursive = TRUE)
    repaired <- package
    repaired$tables$table_id[2] <- "b"
    repaired$resources$b <- data.frame(n = 5)
    expect_no_error(suppressMessages(suppressWarnings(row_safety_rewrite(repaired, in_place, prune = TRUE))))
    expect_identical(readLines(file.path(in_place, "data", "b.csv")), c("n", "5"))

    # `prune = FALSE` is as before: the file stays.
    expect_no_error(suppressMessages(suppressWarnings(row_safety_rewrite(package, root))))
    expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]], info = how)
    expect_identical(list.files(file.path(root, "data")), c("a.csv", "b.csv"), info = how)
  }

  # A name that is empty, or only spaces, is no name. And a bare `b.csv` with
  # no file at the root of the package is the file in `data/`.
  spellings <- list(
    "an empty name" = list(name = "", path = "data/b.csv"),
    "a name of one space" = list(name = " ", path = "data/b.csv"),
    "a bare path" = list(name = NULL, path = "b.csv")
  )
  for (spelling in names(spellings)) {
    root <- row_safety_descriptor_only(
      name = spellings[[spelling]]$name, path = spellings[[spelling]]$path
    )
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "no table_id, so '(data/)?b.csv' was not read", info = spelling)
    expect_named(package$resources, "a", info = spelling)
    before <- row_safety_bytes(root)
    expect_match(
      row_safety_prune_stop(package, root),
      "`prune = TRUE` would delete 1 data file that 'datapackage.json' lists in a resource with no name: 'data/b.csv'",
      fixed = TRUE, info = spelling
    )
    expect_identical(row_safety_bytes(root), before, info = spelling)
  }

  # With the file deleted, as the message says, there is nothing to lose.
  root <- row_safety_descriptor_only()
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  unlink(file.path(root, "data", "b.csv"))
  expect_no_error(suppressMessages(suppressWarnings(row_safety_rewrite(package, root, prune = TRUE))))
  expect_identical(list.files(file.path(root, "data")), "a.csv")
})

test_that("prune = TRUE stops where the writer chose the path of a file that was not read (B-542)", {
  # The row of `data/a.csv` has no id, and table `a` has a file outside `data/`.
  # The writer puts each table in `data/`, so it chose `data/a.csv` for it. The
  # call replaced the rows that were not read, and reported success.
  for (other in c("a.csv", "exports/a.csv")) {
    root <- row_safety_package()
    dir.create(dirname(file.path(root, other)), showWarnings = FALSE)
    writeLines(c("n", "55"), file.path(root, other))
    unlink(file.path(root, "data", "b.csv"))
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id <- c(NA, "a")
      rows$file_name[2] <- other
      rows
    })
    row_safety_edit(root, "metadata/column_dictionary.csv", function(rows) {
      rows[rows$table_id == "a", ]
    })
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "'data/a.csv' was not read", info = other)
    expect_equal(package$resources$a$n, 55, info = other)
    before <- row_safety_bytes(root)
    said <- row_safety_prune_stop(package, root)
    expect_match(
      said,
      "`prune = TRUE` would delete or replace 1 data file that 'tables.csv' on disk lists in a row with no table_id: 'data/a.csv'",
      fixed = TRUE, info = other
    )
    expect_match(said, "No file was changed.", fixed = TRUE, info = other)
    expect_identical(row_safety_bytes(root), before, info = other)
    expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "1"), info = other)
  }

  # The same in a package with only `datapackage.json`.
  root <- row_safety_descriptor_only()
  writeLines(c("n", "55"), file.path(root, "b.csv"))
  unlink(file.path(root, "data", "a.csv"))
  json <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(json)
  descriptor[["resources"]][[1]][["path"]] <- "b.csv"
  jsonlite::write_json(descriptor, json, auto_unbox = TRUE, pretty = TRUE)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_equal(package$resources$a$n, 55)
  before <- row_safety_bytes(root)
  expect_match(
    row_safety_prune_stop(package, root),
    "`prune = TRUE` would delete or replace 1 data file that 'datapackage.json' lists in a resource with no name: 'data/b.csv'",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)
})

test_that("prune = TRUE stops where a table with no file_name would take a file that was not read (B-542)", {
  # A new table with no `file_name` goes to `data/<table_id>.csv`, and that is
  # the file of the row with no id.
  root <- row_safety_package()
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- NA
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$tables <- package$tables[c(1, 2, 1), ]
  package$tables$table_id[3] <- "b"
  package$resources$b <- data.frame(n = 99)
  before <- row_safety_bytes(root)
  for (blank in c(NA, "")) {
    package$tables$file_name[3] <- blank
    said <- row_safety_prune_stop(package, root)
    expect_match(
      said,
      "`prune = TRUE` would delete or replace 1 data file that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'",
      fixed = TRUE, info = blank
    )
    expect_match(said, "No file was changed.", fixed = TRUE, info = blank)
    expect_identical(row_safety_bytes(root), before, info = blank)
  }
  # With that path as the `file_name` of the table, the caller asks for the
  # file to be replaced, and the call is not stopped.
  package$tables$file_name[3] <- "data/b.csv"
  package$tables <- package$tables[c(1, 3), ]
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "99"))
})

test_that("the prune stop asks the file that the reader takes its tables from (B-542)", {
  # `tables.csv` is there and `column_dictionary.csv` is not, so the reader
  # takes the tables from `datapackage.json`. The stop does the same.
  root <- row_safety_package()
  json <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(json)
  names <- vapply(descriptor[["resources"]], function(resource) resource[["name"]], character(1))
  descriptor[["resources"]][[which(names == "b")]][["name"]] <- NULL
  jsonlite::write_json(descriptor, json, auto_unbox = TRUE, pretty = TRUE)
  unlink(file.path(root, "metadata", "column_dictionary.csv"))
  expect_false(.ms_has_metadata_csvs(root))
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  before <- row_safety_bytes(root)
  expect_error(
    suppressMessages(suppressWarnings(row_safety_rewrite(package, root, prune = TRUE))),
    "that 'datapackage.json' lists in a resource with no name: 'data/b.csv'",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)

  # The keys of the file are read by their whole name. `$` on a list also takes
  # a key that only starts with the name.
  listed <- function(text) {
    folder <- withr::local_tempdir()
    writeLines(text, file.path(folder, "datapackage.json"))
    .ms_descriptor_tables(folder)
  }
  expect_identical(
    listed('{"resources": [{"name": "a", "path": "data/a.csv"}, {"nameOld": "b", "path": "./data/b.csv"}, {"name": "m", "path": "metadata/tables.csv"}, {"name": "none"}, {"name": 7, "path": "data/c.csv"}]}'),
    stats::setNames(c("data/a.csv", "data/b.csv", "data/c.csv"), c("a", "", "7"))
  )
  # A name is one value. An empty one, one of spaces, a list and an object are
  # no name, so the file of each is one that the reader does not read.
  expect_identical(
    listed('{"resources": [{"name": "", "path": "data/a.csv"}, {"name": " ", "path": "data/b.csv"}, {"name": ["c", "d"], "path": "data/c.csv"}, {"name": {"id": "d"}, "path": "data/d.csv"}, {"name": null, "path": "e.csv"}]}'),
    stats::setNames(c("data/a.csv", "data/b.csv", "data/c.csv", "data/d.csv", "e.csv"), rep("", 5L))
  )
  expect_length(listed('{"resourcesOld": [{"path": "data/b.csv"}]}'), 0L)
  expect_length(listed('{"resources": [{"pathOld": "data/b.csv"}]}'), 0L)
  # A file that is no JSON, or no file at all, lists nothing and does not stop.
  expect_length(listed("{not json"), 0L)
  expect_length(listed("[1, 2]"), 0L)
  expect_length(.ms_descriptor_tables(withr::local_tempdir()), 0L)
})

test_that("the prune stop asks tables.csv too where the reader takes datapackage.json (B-542)", {
  # `tables.csv` has a row with no id for `data/b.csv`, `column_dictionary.csv`
  # is not there, and `datapackage.json` lists only table `a`. The reader takes
  # `datapackage.json`, so `data/b.csv` is not read, and the rewrite deleted it.
  unread_tables_csv <- function(env = parent.frame()) {
    root <- row_safety_package(env = env)
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id[2] <- NA
      rows
    })
    unlink(file.path(root, "metadata", "column_dictionary.csv"))
    root
  }
  # The resource of `data/b.csv` in `datapackage.json`: none, one with no
  # name, or one with the name `b`.
  resource_b <- function(root, how) {
    json <- file.path(root, "datapackage.json")
    descriptor <- jsonlite::read_json(json)
    b <- vapply(descriptor[["resources"]], function(resource) {
      identical(resource[["path"]], "data/b.csv")
    }, logical(1))
    descriptor[["resources"]] <- c(
      descriptor[["resources"]][!b],
      switch(how,
        none = NULL,
        no_name = list(list(path = "data/b.csv")),
        named = list(list(name = "b", path = "data/b.csv"))
      )
    )
    jsonlite::write_json(descriptor, json, auto_unbox = TRUE, pretty = TRUE)
  }
  root <- unread_tables_csv()
  resource_b(root, "none")
  expect_false(.ms_has_metadata_csvs(root))
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  before <- row_safety_bytes(root)

  said <- row_safety_prune_stop(package, root)
  expect_match(
    said,
    "`prune = TRUE` would delete 1 data file that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'",
    fixed = TRUE
  )
  expect_match(said, "takes the tables of this package from 'datapackage.json', because a metadata CSV is missing", fixed = TRUE)
  expect_match(said, "it does not read 'tables.csv'", fixed = TRUE)
  # A `table_id` in a `tables.csv` that is not read does not keep the file.
  expect_no_match(said, "give the row a table_id")
  expect_match(said, "list the file in 'datapackage.json' as a resource with a name, then read the package again", fixed = TRUE)
  expect_match(said, "delete the row from 'tables.csv', or delete the file", fixed = TRUE)
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
  # `create_sdp()` writes with the same code.
  said <- tryCatch(
    suppressMessages(suppressWarnings(create_sdp(
      list(a = data.frame(n = 1)),
      path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE, prune = TRUE
    ))),
    error = conditionMessage
  )
  expect_match(said, "that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # What the message says to do keeps the rows: with a named resource the
  # reader has the table, and the call writes its file.
  resource_b(root, "named")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("a", "b"))
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]])

  # Where both sources list the file, the message names the one that the
  # reader takes, and its repair is enough for both.
  root <- unread_tables_csv()
  resource_b(root, "no_name")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  before <- row_safety_bytes(root)
  said <- row_safety_prune_stop(package, root)
  expect_match(said, "that 'datapackage.json' lists in a resource with no name: 'data/b.csv'", fixed = TRUE)
  expect_no_match(said, "tables.csv", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
  resource_b(root, "named")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]])
})

test_that("prune = TRUE stops for a file that was not read, however its path is spelled (B-542)", {
  # The writer refuses each of these paths as a `file_name`, and a reader opens
  # each of them: all four lead to `data/b.csv`. The stop did not see such a
  # row, so the rewrite of what was read deleted the file.
  spellings <- c("/data/b.csv", ".//data/b.csv", "data/sub/../b.csv", "exports/../data/b.csv")
  folders <- function(root) {
    dir.create(file.path(root, "data", "sub"))
    dir.create(file.path(root, "exports"))
    root
  }
  for (spelled in spellings) {
    expect_error(.ms_normalize_resource_file_name(spelled), info = spelled)

    # In a row of `tables.csv` with no id.
    root <- folders(row_safety_package())
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id[2] <- NA
      rows$file_name[2] <- spelled
      rows
    })
    expect_true(file.exists(file.path(root, spelled)), info = spelled)
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "was not read", info = spelled)
    expect_named(package$resources, "a", info = spelled)
    before <- row_safety_bytes(root)
    said <- row_safety_prune_stop(package, root)
    expect_match(
      said,
      "`prune = TRUE` would delete 1 data file that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'",
      fixed = TRUE, info = spelled
    )
    expect_match(said, "No file was changed.", fixed = TRUE, info = spelled)
    expect_identical(row_safety_bytes(root), before, info = spelled)
    # `prune = FALSE` is as before: the row and its file stay.
    said <- capture_messages(suppressWarnings(row_safety_rewrite(package, root)))
    expect_no_match(paste(said, collapse = " "), "on disk|Removed", info = spelled)
    expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]], info = spelled)
    tables <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))$tables
    expect_identical(tables$file_name[is.na(tables$table_id)], spelled, info = spelled)
    # The other callers of the list get it as before, without such a path.
    expect_identical(.ms_previous_tables(root), c(a = "data/a.csv"), info = spelled)
    expect_identical(
      .ms_previous_tables(root, as_read = TRUE),
      stats::setNames(c("data/a.csv", "data/b.csv"), c("a", "")),
      info = spelled
    )

    # In a resource of `datapackage.json` with no name.
    root <- folders(row_safety_descriptor_only(path = spelled))
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "was not read", info = spelled)
    expect_named(package$resources, "a", info = spelled)
    before <- row_safety_bytes(root)
    said <- row_safety_prune_stop(package, root)
    expect_match(
      said,
      "`prune = TRUE` would delete 1 data file that 'datapackage.json' lists in a resource with no name: 'data/b.csv'",
      fixed = TRUE, info = spelled
    )
    expect_match(said, "No file was changed.", fixed = TRUE, info = spelled)
    expect_identical(row_safety_bytes(root), before, info = spelled)
    said <- capture_messages(suppressWarnings(row_safety_rewrite(package, root)))
    expect_no_match(paste(said, collapse = " "), "on disk|Removed", info = spelled)
    expect_identical(row_safety_bytes(root)[["data/b.csv"]], before[["data/b.csv"]], info = spelled)
  }

  # Only a file inside the package counts.
  root <- folders(row_safety_package())
  writeLines(c("n", "9"), file.path(dirname(root), "outside.csv"))
  expect_identical(.ms_file_inside(root, "data/sub/../b.csv"), "data/b.csv")
  expect_identical(.ms_file_inside(root, "/data/b.csv"), "data/b.csv")
  expect_true(file.exists(file.path(root, "../outside.csv")))
  expect_identical(.ms_file_inside(root, "../outside.csv"), NA_character_)
  expect_identical(.ms_file_inside(root, "data/sub/.."), NA_character_)
  expect_identical(.ms_file_inside(root, "data/sub/../none.csv"), NA_character_)
  expect_identical(.ms_file_inside(root, NA_character_), NA_character_)
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- NA
    rows$file_name[2] <- "../outside.csv"
    rows
  })
  unlink(file.path(root, "data", "b.csv"))
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(readLines(file.path(dirname(root), "outside.csv")), c("n", "9"))
})

# The resources of `datapackage.json` that are tables, after `change`.
row_safety_edit_resources <- function(root, change) {
  json <- file.path(root, "datapackage.json")
  descriptor <- jsonlite::read_json(json)
  is_table <- vapply(descriptor[["resources"]], function(resource) {
    !startsWith(resource[["path"]], "metadata/")
  }, logical(1))
  descriptor[["resources"]] <- c(
    descriptor[["resources"]][!is_table], change(descriptor[["resources"]][is_table])
  )
  jsonlite::write_json(descriptor, json, auto_unbox = TRUE, pretty = TRUE)
  root
}

test_that("prune = TRUE does not stop for a file that the reader read (B-542)", {
  # The package is read from `datapackage.json`, which lists each file with a
  # name. A `tables.csv` that is not read has a row with no id for one of them.
  # The stop took that file for one that was not read.
  named_in_descriptor <- function(file = "data/b.csv", env = parent.frame()) {
    root <- row_safety_package(env = env)
    file.rename(file.path(root, "data", "b.csv"), file.path(root, file))
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id[2] <- NA
      rows$file_name[2] <- file
      rows
    })
    row_safety_edit_resources(root, function(resources) {
      resources[[2]][["path"]] <- file
      resources
    })
    unlink(file.path(root, "metadata", "column_dictionary.csv"))
    root
  }
  without_b <- function(package) {
    package$resources$b <- NULL
    package$tables <- package$tables[package$tables$table_id %in% "a", ]
    package$dictionary <- package$dictionary[package$dictionary$table_id %in% "a", ]
    package
  }

  # A rewrite of what was read: the file at the root goes to `data/`, with its
  # rows.
  root <- named_in_descriptor("b.csv")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("a", "b"))
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"))
  expect_false(file.exists(file.path(root, "b.csv")))

  # The caller had the rows of table `b`, and takes the table out.
  for (prune in c(TRUE, FALSE)) {
    root <- named_in_descriptor()
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"), info = prune)
    said <- capture_messages(suppressWarnings(row_safety_rewrite(without_b(package), root, prune = prune)))
    expect_identical(list.files(file.path(root, "data")), "a.csv", info = prune)
    expect_no_match(paste(said, collapse = " "), "on disk", info = prune)
  }

  # The same where `tables.csv` is read, and has a row with the id `b` and a
  # row with no id for one file.
  for (prune in c(TRUE, FALSE)) {
    root <- row_safety_package()
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows <- rows[c(2, 1, 2), ]
      rows$table_id[1] <- NA
      rows
    })
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"), info = prune)
    said <- capture_messages(suppressWarnings(row_safety_rewrite(without_b(package), root, prune = prune)))
    expect_identical(list.files(file.path(root, "data")), "a.csv", info = prune)
    expect_no_match(paste(said, collapse = " "), "on disk", info = prune)
  }
})

test_that("a file that the reader holds is read, however its row spells it (B-542)", {
  # One package, with the rows of table `b` at each of these paths.
  root <- row_safety_package()
  dir.create(file.path(root, "data", "sub"))
  others <- c("b.csv", "data/sub/b.csv", "data/my b.csv", "data/s[1].csv")
  file.copy(file.path(root, "data", "b.csv"), file.path(root, others))
  # The rows of `tables.csv` after that of table `a`: the `table_id` and the
  # `file_name` of each, as the file has them.
  spelled <- list(
    c("b,./data/b.csv", ",data/b.csv"),
    c(",./data/b.csv", "b,data/b.csv"),
    c("b,data//b.csv", ",data/b.csv"),
    c("b,data/sub/../b.csv", ",data/b.csv"),
    c("b,/data/b.csv", ",data/b.csv"),
    # readr cuts a space at the end of a cell, so the reader opens `data/b.csv`.
    c("b,data/b.csv ", ",data/b.csv"),
    c("b ,data/b.csv", ",data/b.csv"),
    c("b,b.csv", ",./b.csv"),
    c("b,data/sub/b.csv", ",data/sub/b.csv"),
    c("b,data/my b.csv", ",data/my b.csv"),
    c("b,data/s[1].csv", ",./data/s[1].csv"),
    # A repeated id with one file in two spellings, and one whose later file
    # is not there: the reader holds the rows of `data/b.csv`.
    c("b,data/b.csv", "b,./data/b.csv", ",data/b.csv"),
    c(",data//b.csv", "b,./data/b.csv", "b,data/b.csv"),
    c("b,data/b.csv", "b,data/none.csv", ",data/b.csv")
  )
  tables <- file.path(root, "metadata", "tables.csv")
  lines <- readLines(tables)
  expect_match(lines[[3]], "^d,b,data/b.csv,")
  rest <- substring(lines[[3]], nchar("d,b,data/b.csv") + 1L)
  for (rows in spelled) {
    info <- paste(rows, collapse = " ; ")
    writeLines(c(lines[1:2], paste0("d,", rows, rest)), tables)
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"), info = info)
    expect_equal(as.numeric(package$resources$b$n), 2, info = info)
    expect_identical(unname(lengths(.ms_unread_files(root))), 0L, info = info)
  }

  # A file system that ignores case opens `data/b.csv` for `data/B.csv`. Only
  # the file system knows, so `.ms_same_file()` asks it. Here the answer is
  # that of such a file system, and where case counts the two are two files
  # with the same rows.
  file.copy(file.path(root, "data", "b.csv"), file.path(root, "data", "B.csv"))
  writeLines(c(lines[1:2], paste0("d,", c("b,data/B.csv", ",data/b.csv"), rest)), tables)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_equal(as.numeric(package$resources$b$n), 2)
  with_mocked_bindings(
    expect_identical(unname(lengths(.ms_unread_files(root))), 0L),
    .ms_same_file = function(path, first, second, exists = file.exists) {
      identical(.ms_folded_path(first), .ms_folded_path(second))
    }
  )

  # The path as it is spelled is enough: a file is read too where the place
  # that its path leads to cannot be had, as for a link out of the package.
  writeLines(c(lines[1:2], paste0("d,", c("b,./data/b.csv", ",data//b.csv"), rest)), tables)
  with_mocked_bindings(
    expect_identical(unname(lengths(.ms_unread_files(root))), 0L),
    .ms_file_inside = function(path, file_name) NA_character_
  )

  # The same where the package is read from `datapackage.json`, and a
  # `tables.csv` that is not read has the file in a row with no id.
  writeLines(c(lines[1:2], paste0("d,,data/b.csv", rest)), tables)
  unlink(file.path(root, "metadata", "column_dictionary.csv"))
  for (path in c("./data/b.csv", "data//b.csv", "data/sub/../b.csv")) {
    row_safety_edit_resources(root, function(resources) {
      resources[[2]][["path"]] <- path
      resources
    })
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"), info = path)
    expect_identical(unname(lengths(.ms_unread_files(root))), c(0L, 0L), info = path)
  }
})

# `package` with the rows of `package$tables` that the caller of a rewrite
# keeps. "as read": all of them, with only the last row of a repeated id,
# because the writer stops for an id with data and two rows. "with data": only
# the rows of the tables that the reader gave data for, so the new `tables.csv`
# does not list a file that was not read.
row_safety_keep_rows <- function(package, kept = c("as read", "with data")) {
  kept <- match.arg(kept)
  ids <- package$tables$table_id
  keep <- is.na(ids) | !duplicated(ids, fromLast = TRUE)
  if (kept == "with data") {
    keep <- keep & ids %in% names(package$resources)
  }
  package$tables <- package$tables[keep, ]
  package
}

# `file` of the package that `make()` gives was not read, and a row of its
# `tables.csv` with no id lists it. A rewrite with `prune = TRUE` stops and
# changes no file. One with `prune = FALSE` leaves the file, and says so where
# the new `tables.csv` does not list it.
row_safety_expect_not_read <- function(make, file) {
  one_line <- function(said) gsub("\\s+", " ", paste(said, collapse = " "))
  for (kept in c("as read", "with data")) {
    root <- make()
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    package <- row_safety_keep_rows(package, kept)
    before <- row_safety_bytes(root)
    said <- row_safety_prune_stop(package, root)
    expect_match(
      said,
      paste0("`prune = TRUE` would delete 1 data file that 'tables.csv' on disk lists in a row with no table_id: '", file, "'"),
      fixed = TRUE, info = kept
    )
    expect_match(said, "No file was changed.", fixed = TRUE, info = kept)
    expect_identical(row_safety_bytes(root), before, info = kept)

    said <- capture_messages(suppressWarnings(row_safety_rewrite(package, root)))
    expect_identical(row_safety_bytes(root)[[file]], before[[file]], info = kept)
    expect_no_match(one_line(said), "Removed", info = kept)
    expect_identical(sum(grepl("on disk", said)), if (kept == "with data") 1L else 0L, info = kept)
    if (kept == "with data") {
      expect_match(
        one_line(said),
        paste0("1 data file stays on disk, and the new 'tables.csv' does not list it: '", file, "'. `read_salmon_datapackage()` does not give the rows of this file, so this call did not have them."),
        fixed = TRUE, info = kept
      )
    }
  }
}

test_that("a file is not read where the reader holds another file for its id (B-542)", {
  # Two rows with the id `b`, and a row with no id for the file of the first.
  # The reader holds the rows of `data/b.csv`, so those of `data/b1.csv` are
  # not read. The row with the id `b` for that file does not make it read.
  two_files <- function(env = parent.frame()) {
    root <- row_safety_package(env = env)
    writeLines(c("n", "7"), file.path(root, "data", "b1.csv"))
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows <- rows[c(1, 2, 2, 2), ]
      rows$file_name[c(2, 4)] <- "data/b1.csv"
      rows$table_id[4] <- NA
      rows
    })
  }
  root <- two_files()
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 2L)
  expect_match(said[[1]], "so 'data/b1.csv' was not read")
  expect_match(said[[2]], "holds the rows of 'data/b.csv', and not those of 'data/b1.csv'")
  expect_equal(as.numeric(package$resources$b$n), 2)
  expect_identical(.ms_unread_files(root), list("tables.csv" = stats::setNames("data/b1.csv", "")))
  row_safety_expect_not_read(two_files, "data/b1.csv")
})

test_that("a file is not read where datapackage.json names it with a space that the reader keeps (B-542)", {
  # The package is read from `datapackage.json`. The `path` of the resource `b`
  # has a space, and the reader opens the text as it is, so it finds no file.
  # A `tables.csv` that is not read has a row with no id for `data/b.csv`.
  # The path without the space is that file, and that does not make it read.
  with_path <- function(path) {
    function(env = parent.frame()) {
      root <- row_safety_package(env = env)
      row_safety_edit(root, "metadata/tables.csv", function(rows) {
        rows$table_id[2] <- NA
        rows
      })
      row_safety_edit_resources(root, function(resources) {
        resources[[2]][["path"]] <- path
        resources
      })
      unlink(file.path(root, "metadata", "column_dictionary.csv"))
      root
    }
  }
  not_read <- function(path) {
    root <- with_path(path)()
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    expect_match(said, "not found, skipping", info = path)
    expect_named(package$resources, "a", info = path)
    row_safety_expect_not_read(with_path(path), "data/b.csv")
  }
  # A space at the start is a part of the name on each system.
  not_read(" data/b.csv")

  # Windows takes a name with a space at its end for the name without it, so
  # the reader opens `data/b.csv` there, and has its rows. The skip goes with
  # the case: when the reader cuts the space on each system, as it does for a
  # cell of `tables.csv`, the file is read everywhere.
  root <- row_safety_package()
  skip_if(
    file.exists(file.path(root, "data/b.csv ")),
    "this system opens `data/b.csv` for `data/b.csv `, so the reader reads the file"
  )
  not_read("data/b.csv ")
})

test_that("a file is not read where its row with an id has a backslash that is no separator (B-542)", {
  # A row with no id for `data/b.csv`, and a row with the id `b` for
  # `data\b.csv`. The reader opens the text as it is, and finds no file. The
  # path with a slash is `data/b.csv`, and that does not make the file read.
  backslash <- function(env = parent.frame()) {
    root <- row_safety_package(env = env)
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows <- rows[c(1, 2, 2), ]
      rows$table_id[2] <- NA
      rows$file_name[3] <- "data\\b.csv"
      rows
    })
  }
  root <- backslash()
  # On Windows a backslash is a separator, so the reader opens `data/b.csv`
  # and has its rows: no file is left unread. The skip goes with the case:
  # when the reader takes a backslash for a separator on each system, as the
  # writer does, the file is read everywhere.
  skip_if(
    file.exists(file.path(root, "data\\b.csv")),
    "a backslash is a separator on this system, so the reader reads the file"
  )
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 2L)
  expect_match(said[[1]], "not found, skipping")
  expect_match(said[[2]], "so 'data/b.csv' was not read")
  expect_named(package$resources, "a")
  row_safety_expect_not_read(backslash, "data/b.csv")
})

test_that("prune = FALSE leaves a file that was not read on disk, and says so (B-542)", {
  # `data/b.csv` is not read in each of these packages.
  kinds <- list(
    # All metadata CSVs, and the row of `tables.csv` has no id.
    "row with no id" = function(root) {
      row_safety_edit(root, "metadata/tables.csv", function(rows) {
        rows$table_id[2] <- NA
        rows
      })
    },
    # `column_dictionary.csv` is missing, so `datapackage.json` is read, and it
    # lists only table `a`. The row of `tables.csv` has no id.
    "tables.csv not read, row with no id" = function(root) {
      row_safety_edit(root, "metadata/tables.csv", function(rows) {
        rows$table_id[2] <- NA
        rows
      })
      unlink(file.path(root, "metadata", "column_dictionary.csv"))
      row_safety_edit_resources(root, function(resources) resources[1])
    },
    # The same, and the row has the id `b`.
    "tables.csv not read, row with an id" = function(root) {
      unlink(file.path(root, "metadata", "column_dictionary.csv"))
      row_safety_edit_resources(root, function(resources) resources[1])
    },
    # The same, and `datapackage.json` has the file in a resource with no name.
    "resource with no name" = function(root) {
      unlink(file.path(root, "metadata", "column_dictionary.csv"))
      row_safety_edit_resources(root, function(resources) {
        resources[[2]][["name"]] <- NULL
        resources
      })
    }
  )
  calls <- list(
    "what was read" = function(package, root, ...) row_safety_rewrite(package, root, ...),
    "what was read, without the rows with no id" = function(package, root, ...) {
      package$tables <- package$tables[!is.na(package$tables$table_id), ]
      row_safety_rewrite(package, root, ...)
    },
    "create_sdp()" = function(package, root, ...) {
      create_sdp(
        list(a = data.frame(n = 1)),
        path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE, ...
      )
    }
  )
  stays <- "1 data file stays on disk, and the new 'tables.csv' does not list it: 'data/b.csv'. `read_salmon_datapackage()` does not give the rows of this file, so this call did not have them. To read it, add a row with a table_id of its own and this file_name to 'tables.csv', then read the package again."
  one_line <- function(said) gsub("\\s+", " ", paste(said, collapse = " "))
  for (kind in names(kinds)) {
    for (call in names(calls)) {
      info <- paste(kind, call, sep = ": ")
      root <- row_safety_package()
      kinds[[kind]](root)
      package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
      expect_named(package$resources, "a", info = info)
      before <- row_safety_bytes(root)[["data/b.csv"]]
      said <- capture_messages(suppressWarnings(calls[[call]](package, root)))
      # The file was removed as one that `tables.csv` no longer declared.
      expect_identical(row_safety_bytes(root)[["data/b.csv"]], before, info = info)
      expect_no_match(one_line(said), "Removed", info = info)
      # A row with no id that is still in `table_meta` keeps its file, as
      # before. The new `tables.csv` then lists the file, so nothing is said.
      row_stays <- call == "what was read" && kind %in% c("row with no id", "resource with no name")
      listed <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))$tables$file_name
      expect_identical("data/b.csv" %in% listed, row_stays, info = info)
      if (row_stays) {
        expect_no_match(one_line(said), "on disk", info = info)
      } else {
        expect_identical(sum(grepl("on disk", said)), 1L, info = info)
        expect_match(one_line(said), stays, fixed = TRUE, info = info)
      }
    }
  }
  root <- row_safety_package()
  kinds[["tables.csv not read, row with no id"]](root)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  said <- capture_messages(suppressWarnings(row_safety_rewrite(package, root)))
  expect_match(one_line(said), stays, fixed = TRUE)
  # What the message says to do gives the rows to the next read.
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows <- rows[c(1, 1), ]
    rows$table_id[2] <- "b"
    rows$file_name[2] <- "data/b.csv"
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("a", "b"))
  expect_equal(as.numeric(package$resources$b$n), 2)

  # `prune = TRUE` deletes what the call does not write. It stops for a row
  # with no id, and not for one with an id in a `tables.csv` that was not read.
  root <- row_safety_package()
  kinds[["tables.csv not read, row with an id"]](root)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(row_safety_prune_stop(package, root), "no stop")
  expect_identical(list.files(file.path(root, "data")), "a.csv")

  # One message for all the files.
  root <- row_safety_package()
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- NA
    rows
  })
  said <- capture_messages(suppressWarnings(create_sdp(
    list(c = data.frame(n = 3)),
    path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE
  )))
  expect_identical(sum(grepl("on disk", said)), 1L)
  expect_match(
    one_line(said),
    "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/a.csv' and 'data/b.csv'. `read_salmon_datapackage()` does not give the rows of these files, so this call did not have them. To read such a file, add a row",
    fixed = TRUE
  )
  expect_identical(list.files(file.path(root, "data")), c("a.csv", "b.csv", "c.csv"))

  # A call that writes another table to the file replaces it, as before.
  root <- row_safety_package()
  kinds[["row with no id"]](root)
  said <- capture_messages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 99)),
    path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE
  )))
  expect_no_match(one_line(said), "on disk")
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "99"))

  # A table with an id that the caller takes out of a package is removed, as
  # before, and nothing is said about a file that was not read.
  for (how in c("metadata CSVs", "datapackage.json")) {
    root <- row_safety_package()
    if (how == "datapackage.json") {
      unlink(file.path(root, "metadata", "column_dictionary.csv"))
    }
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"), info = how)
    package$resources$b <- NULL
    package$tables <- package$tables[1, ]
    package$dictionary <- package$dictionary[package$dictionary$table_id == "a", ]
    said <- capture_messages(suppressWarnings(row_safety_rewrite(package, root)))
    expect_match(one_line(said), "Removed data resource no longer declared in 'tables.csv': 'data/b.csv'", fixed = TRUE, info = how)
    expect_no_match(one_line(said), "on disk", info = how)
    expect_identical(list.files(file.path(root, "data")), "a.csv", info = how)
  }
})

test_that("the prune stop does not say to change a datapackage.json that is not valid JSON (B-542)", {
  root <- row_safety_package()
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- NA
    rows
  })
  unlink(file.path(root, "metadata", "column_dictionary.csv"))
  writeLines("{ not json", file.path(root, "datapackage.json"))
  expect_error(suppressMessages(read_salmon_datapackage(root)))
  before <- row_safety_bytes(root)
  said <- tryCatch(
    suppressMessages(suppressWarnings(create_sdp(
      list(a = data.frame(n = 1)),
      path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE, prune = TRUE
    ))),
    error = conditionMessage
  )
  expect_match(said, "that 'tables.csv' on disk lists in a row with no table_id: 'data/b.csv'", fixed = TRUE)
  # A name in that file cannot be read, so the old advice did not work.
  expect_no_match(said, "list the file in 'datapackage.json'", fixed = TRUE)
  expect_match(said, "put the missing metadata CSV back, or repair 'datapackage.json', which is not valid JSON. Then read the package again.", fixed = TRUE)
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
})

test_that("a tables.csv with no table_id or no file_name column stops the reader, and is named (B-542)", {
  for (column in c("table_id", "file_name")) {
    root <- row_safety_package()
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows[[column]] <- NULL
      rows
    })
    # It stopped with `missing value where TRUE/FALSE needed`, after a warning
    # of the tibble package.
    said <- capture_warnings(error <- expect_error(
      suppressMessages(read_salmon_datapackage(root)),
      paste0("'metadata/tables.csv' has no ", column, " column, so the tables of the package cannot be read"),
      fixed = TRUE
    ))
    expect_length(said, 0L)
    expect_match(conditionMessage(error), "Add what is missing to 'metadata/tables.csv'", fixed = TRUE)
    expect_error(
      suppressWarnings(suppressMessages(validate_salmon_datapackage(root))),
      paste0("has no ", column, " column")
    )
  }
  # A file with no rows and no columns lists no table, and is read as before.
  root <- row_safety_package()
  writeLines(character(), file.path(root, "metadata", "tables.csv"))
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_length(package$resources, 0L)
})

test_that("a table of data with no name is the table of no row (B-542)", {
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables$table_id[1] <- NA
  before <- row_safety_bytes(root)[c("data/a.csv", "data/b.csv")]
  for (name in list(NA_character_, " ")) {
    package$resources <- stats::setNames(
      list(data.frame(n = 9), data.frame(n = 2)), c(name, "b")
    )
    said <- capture_warnings(suppressMessages(row_safety_rewrite(package, root)))
    expect_match(said, "1 table in `resources` has no name, skipping", all = FALSE)
    expect_identical(row_safety_bytes(root)[c("data/a.csv", "data/b.csv")], before)
  }
})

test_that("a table with one column keeps its rows with a missing value (B-540)", {
  # Such a row is an empty line, and readr skips empty lines.
  tables <- list(
    text = data.frame(site = c("A", NA, "B", "", "C", NA)),
    number = data.frame(count = c(1.5, NA, 3, NA)),
    whole = data.frame(count = c(NA, 2L, NA)),
    nothing = data.frame(note = c(NA, NA, NA)),
    no_rows = data.frame(note = character())
  )
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    tables, path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  data_bytes <- function() {
    files <- row_safety_bytes(root)
    files[startsWith(names(files), "data/")]
  }
  written <- data_bytes()
  expect_identical(rawToChar(written[["data/text.csv"]]), "site\nA\n\nB\n\nC\n\n")
  expect_identical(rawToChar(written[["data/nothing.csv"]]), "note\n\n\n\n")
  expect_identical(rawToChar(written[["data/no_rows.csv"]]), "note\n")

  package <- suppressMessages(read_salmon_datapackage(root))
  expect_identical(
    vapply(package$resources[names(tables)], nrow, integer(1)),
    vapply(tables, nrow, integer(1))
  )
  # An empty string and a missing value are both an empty cell.
  expect_identical(package$resources$text$site, c("A", NA, "B", NA, "C", NA))
  expect_identical(package$resources$number$count, c(1.5, NA, 3, NA))
  expect_identical(package$resources$whole$count, c(NA, 2, NA))
  expect_true(all(is.na(package$resources$nothing$note)))

  # The one warning of this rewrite is for the two `count` columns, which have
  # no IRI. It says nothing about the rows.
  said <- capture_warnings(suppressMessages(row_safety_rewrite(package, root)))
  expect_length(said, 1L)
  expect_match(said, "Missing semantic fields for measurement columns")
  expect_identical(data_bytes(), written)
  # The raw tokens that the EML export compares with these rows, row by row.
  for (file in names(written)) {
    path <- file.path(root, file)
    expect_identical(
      nrow(.ms_eml_read_raw_csv_tokens(path, "t")),
      nrow(.ms_read_resource_csv(path, NULL)),
      info = file
    )
  }
})

test_that("a file with one column that a person made has the same header and rows (B-540)", {
  file <- withr::local_tempfile(fileext = ".csv")
  read_bytes <- function(bytes) {
    writeBin(if (is.character(bytes)) charToRaw(bytes) else bytes, file)
    suppressWarnings(suppressMessages(.ms_read_resource_csv(file, NULL)))
  }
  column <- function(bytes, name = "site") {
    table <- read_bytes(bytes)
    expect_named(table, name)
    table[[1]]
  }
  # A blank line above the header is no row, and the header stays the header.
  expect_identical(column("\n\nsite\nA\n\nB\n"), c("A", NA, "B"))
  expect_identical(column("  \nsite\nA\n"), "A")
  # A value with the text of the header is a value.
  expect_identical(column("site\nsite\n\nsite\n"), c("site", NA, "site"))
  # A header in quotes, with a comma or a line break in it.
  expect_identical(column("\"site, name\"\nA\n\nB\n", "site, name"), c("A", NA, "B"))
  expect_identical(column("\"site\nname\"\nA\n\nB\n", "site\nname"), c("A", NA, "B"))
  # A byte-order mark, and the line ends of Windows.
  bom <- as.raw(c(0xEF, 0xBB, 0xBF))
  expect_identical(column(c(bom, charToRaw("site\nA\n\nB\n"))), c("A", NA, "B"))
  expect_identical(column("site\r\nA\r\n\r\nB\r\n\r\n"), c("A", NA, "B", NA))
  # Spaces around a value are trimmed as before, and a line of spaces is a row.
  expect_identical(column(" site \n A \n   \nB\n"), c("A", NA, "B"))
  # A value in quotes that holds an empty line is one value.
  expect_identical(column("site\n\"A\n\nA2\"\n\nB\n"), c("A\n\nA2", NA, "B"))
  # An empty line at the end is a row: the writer writes it for a missing value.
  expect_identical(column("site\nA\n"), "A")
  expect_identical(column("site\nA\n\n"), c("A", NA))
  expect_identical(column("site\nA\n\nB"), c("A", NA, "B"))
  # A header only, and no file content at all.
  expect_identical(column("site\n"), character())
  expect_identical(column("site"), character())
  expect_identical(dim(read_bytes("")), c(0L, 0L))

  # A file with two or more columns is read as before: an empty line is no
  # row of it.
  two <- read_bytes("a,b\n1,2\n\n3,4\n\n")
  expect_identical(two$a, c("1", "3"))
  # A header that is blank is the header too: the reader now knows its place,
  # because the header is the first record that it reads (B-651).
  expect_identical(read_bytes("\"\"\nA\n\nB\n")[[1]], c("A", NA, "B"))
})

test_that("a packed file with one column keeps its empty lines as rows (B-540)", {
  # The bytes of a file that readr unpacks first are not its lines.
  packed <- withr::local_tempfile(fileext = ".csv.gz")
  connection <- gzfile(packed, "wb")
  writeBin(charToRaw("site\nA\n\nB\n"), connection)
  close(connection)
  expect_identical(
    suppressMessages(.ms_read_resource_csv(packed, NULL))[[1]], c("A", NA, "B")
  )
  # readr also knows a packed file by its first bytes, whatever its name is.
  plain_name <- withr::local_tempfile(fileext = ".csv")
  file.copy(packed, plain_name)
  expect_identical(readBin(plain_name, "raw", 2L), as.raw(c(0x1f, 0x8b)))
  expect_identical(
    suppressMessages(.ms_read_resource_csv(plain_name, NULL))[[1]], c("A", NA, "B")
  )
  # A header that starts with the letters PK is no ZIP file.
  writeBin(charToRaw("PK_id\nA\n\nB\n"), plain_name)
  expect_identical(
    suppressMessages(.ms_read_resource_csv(plain_name, NULL))[["PK_id"]], c("A", NA, "B")
  )

  # The read of the EML export has the same rows, with the token of each: an
  # empty line has no text.
  file <- withr::local_tempfile(fileext = ".csv")
  tokens <- function(text) {
    writeBin(charToRaw(text), file)
    .ms_eml_read_raw_csv_tokens(file, "t")[[1]]
  }
  expect_identical(tokens("site\nA\nB\n"), c("A", "B"))
  expect_identical(tokens("site\nA\n\nB\n"), c("A", "", "B"))
})

test_that("a data file with one column and a byte that is not UTF-8 stops the reader, and the row is counted with the empty lines (B-540, B-633)", {
  # `Rivi<e8>re`, as Excel saves it with the file type "CSV (Comma delimited)".
  # A read of a file with one column stopped on the byte with
  # `input string 2 is invalid UTF-8`. The reader now stops by itself, and
  # the row that it names is a row of the table that it would return: an empty
  # line above it is a row with a missing value.
  name <- c(charToRaw("Rivi"), as.raw(0xE8), charToRaw("re"))
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(sites = data.frame(site = c("A", "B"))),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  file <- file.path(root, "data", "sites.csv")
  cases <- list(
    no_empty_line = list(bytes = c(charToRaw("site\nB\n"), name, charToRaw("\n")), row = 2L),
    empty_line = list(bytes = c(charToRaw("site\nB\n\n"), name, charToRaw("\n")), row = 3L)
  )
  for (case in names(cases)) {
    writeBin(cases[[case]]$bytes, file)
    error <- expect_error(
      suppressMessages(read_salmon_datapackage(root)),
      class = "metasalmon_invalid_utf8"
    )
    expect_match(
      conditionMessage(error),
      paste0("Column site, row ", cases[[case]]$row, " below the header, has \"Rivi<e8>re\""),
      fixed = TRUE, info = case
    )
    # The rows of the file are still counted with the byte in it, and the EML
    # export counts the same rows.
    values <- .ms_read_metadata_csv(file, valid_utf8 = FALSE)[[1]]
    expect_identical(charToRaw(values[[cases[[case]]$row]]), name, info = case)
    expect_identical(is.na(values), if (case == "no_empty_line") c(FALSE, FALSE) else c(FALSE, TRUE, FALSE))
    expect_identical(nrow(.ms_eml_read_raw_csv_tokens(file, "sites")), length(values), info = case)
  }
})

test_that("a name with a byte that is not UTF-8 does not stop the writer with a bare error", {
  # Each of these stopped with `input string 1 is invalid`, from a line that
  # this file's items added. 0.6.3 skipped the table, and wrote the two columns.
  name <- rawToChar(c(charToRaw("Rivi"), as.raw(0xE8), charToRaw("re")))
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  before <- row_safety_bytes(root)

  # A table of data with such a name is the table of no row: skipped, as before.
  changed <- package
  changed$resources[[name]] <- data.frame(n = 3)
  said <- capture_warnings(suppressMessages(row_safety_rewrite(changed, root)))
  expect_match(said, "No table metadata found for resource", all = FALSE)
  expect_identical(row_safety_bytes(root), before)

  # A column that is refused is named, with the byte as its code (B-545).
  changed <- package
  changed$resources$b[[name]] <- I(list(1:2))
  expect_error(
    suppressMessages(row_safety_rewrite(changed, root)),
    "cannot be written to a CSV file: Rivi<e8>re",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)

  # A column that can be written and has such a name stops the writer with
  # its own message, and the name has the byte as its code (B-633).
  changed <- package
  changed$resources$b[[name]] <- as.POSIXct("2024-05-01 10:00:10", tz = "UTC") + 0.5
  error <- expect_error(
    suppressMessages(row_safety_rewrite(changed, root)),
    class = "metasalmon_invalid_utf8"
  )
  expect_match(conditionMessage(error), "The name of column 2 is \"Rivi<e8>re\"", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # A name that R marks as latin1 is valid text. The warning for a time comes
  # after the files are written, so it must come as a warning, and it shows
  # the name as text (B-546).
  latin1 <- name
  Encoding(latin1) <- "latin1"
  changed <- package
  changed$resources$b[[latin1]] <- as.POSIXct("2024-05-01 10:00:10", tz = "UTC") + 0.5
  expect_warning(
    suppressMessages(row_safety_rewrite(changed, root)),
    "Table b: Rivi\u00e8re.",
    fixed = TRUE
  )
  expect_identical(
    readBin(file.path(root, "data", "b.csv"), "raw", 100L),
    c(charToRaw("n,"), charToRaw(enc2utf8("Rivi\u00e8re")), charToRaw("\n2,2024-05-01T10:00:10Z\n"))
  )
})

# The file as Excel saves it with the file type "CSV (Comma delimited)".
row_safety_as_windows_1252 <- function(file) {
  text <- rawToChar(readBin(file, "raw", file.size(file)))
  Encoding(text) <- "UTF-8"
  writeBin(iconv(text, "UTF-8", "windows-1252", toRaw = TRUE)[[1]], file)
}

# The text as `read.csv()` gives it from such a file, with no `fileEncoding`.
row_safety_not_utf8 <- function(text) {
  bytes <- iconv(text, "UTF-8", "windows-1252")
  Encoding(bytes) <- "unknown"
  bytes
}

row_safety_descriptor <- function(root) {
  jsonlite::read_json(file.path(root, "datapackage.json"))
}

test_that("a metadata CSV that is not UTF-8 stops the reader, and names the cell (B-543)", {
  cells <- list(
    list(file = "dataset.csv", field = "title"),
    list(file = "tables.csv", field = "description"),
    list(file = "column_dictionary.csv", field = "column_label"),
    list(file = "codes.csv", field = "code_label")
  )
  for (cell in cells) {
    root <- file.path(withr::local_tempdir(), "package")
    suppressMessages(suppressWarnings(create_sdp(
      list(a = data.frame(n = 1, kind = factor("wild"))),
      path = root, dataset_id = "d", seed_semantics = FALSE
    )))
    relative <- file.path("metadata", cell$file)
    row_safety_edit(root, relative, function(rows) {
      rows[[cell$field]][1] <- "Rivi\u00e8re aux saumons"
      rows
    })
    row_safety_as_windows_1252(file.path(root, relative))
    before <- row_safety_bytes(root)
    # With the accent in `column_label`, the read and the rewrite gave no error,
    # and `datapackage.json` was a file that no JSON reader takes. In the other
    # files the call stopped with `input string 1 is invalid UTF-8`.
    error <- expect_error(
      suppressMessages(row_safety_rewrite(read_salmon_datapackage(root), root)),
      class = "metasalmon_invalid_utf8"
    )
    said <- conditionMessage(error)
    expect_match(said, paste0(cell$file, "' has text that is not valid UTF-8"), info = cell$file)
    expect_match(
      said, paste0("Column ", cell$field, ", row 1 below the header"), info = cell$file
    )
    expect_match(said, "Rivi<e8>re aux saumons", fixed = TRUE, info = cell$file)
    expect_match(said, "CSV UTF-8", fixed = TRUE, info = cell$file)
    expect_error(
      suppressMessages(validate_salmon_datapackage(root)),
      class = "metasalmon_invalid_utf8"
    )
    expect_identical(row_safety_bytes(root), before, info = cell$file)
  }
})

test_that("a column name that is not UTF-8 is named by its place (B-543)", {
  file <- withr::local_tempfile(fileext = ".csv")
  name <- iconv("num\u00e9ro", "UTF-8", "windows-1252", toRaw = TRUE)[[1]]
  # readr stops by itself where it has to repair such a name, as for these two.
  for (header in list(c(charToRaw("id,"), name), c(name, charToRaw(","), name))) {
    writeBin(c(header, charToRaw("\n1,2\n")), file)
    # The second header gave three warnings of base R before the stop, such as
    # `input string 1 is invalid`. The named stop comes alone.
    said <- capture_warnings(expect_error(
      .ms_read_metadata_csv(file),
      "The name of column [12] is \"num<e9>ro\"",
      class = "metasalmon_invalid_utf8"
    ))
    expect_length(said, 0L)
  }
  # A lenient read is left to readr, as before: it stops on the second header.
  error <- expect_error(
    suppressWarnings(.ms_read_metadata_csv(file, valid_utf8 = FALSE)),
    "invalid UTF-8"
  )
  expect_false(inherits(error, "metasalmon_invalid_utf8"))
  # A file that is UTF-8 is read as before, with its accents.
  writeBin(charToRaw(enc2utf8("id,num\u00e9ro\n1,Rivi\u00e8re\n")), file)
  expect_identical(.ms_read_metadata_csv(file)[["num\u00e9ro"]], "Rivi\u00e8re")
})

test_that("a setter does not write a package whose dictionary is not UTF-8 (B-543)", {
  # It changed the package and left the dictionary as it was, which is a file
  # that the reader of a package now refuses.
  root <- row_safety_package()
  row_safety_edit(root, "metadata/column_dictionary.csv", function(rows) {
    rows$column_label[1] <- "Rivi\u00e8re"
    rows
  })
  row_safety_as_windows_1252(file.path(root, "metadata", "column_dictionary.csv"))
  before <- row_safety_bytes(root)
  expect_error(
    suppressMessages(set_sdp_column(root, "n", table = "b", column_description = "A count")),
    class = "metasalmon_invalid_utf8"
  )
  expect_identical(row_safety_bytes(root), before)
})

test_that("metadata in R that is not UTF-8 stops the writer, and names the argument (B-543)", {
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$codes <- tibble::tibble(
    dataset_id = "d", table_id = "a", column_name = "n", code_value = "1",
    code_label = "one"
  )
  cells <- list(
    c("dataset", "dataset_meta", "title"), c("tables", "table_meta", "description"),
    c("dictionary", "dict", "column_label"), c("codes", "codes", "code_label")
  )
  for (cell in cells) {
    before <- row_safety_bytes(root)
    changed <- package
    changed[[cell[[1]]]][[cell[[3]]]][1] <- row_safety_not_utf8("Rivi\u00e8re")
    # With `column_label`, the writer reported success and wrote a
    # `datapackage.json` that no JSON reader takes.
    for (target in c(root, file.path(dirname(root), "new"))) {
      error <- expect_error(
        suppressMessages(row_safety_rewrite(changed, target)),
        class = "metasalmon_invalid_utf8"
      )
      said <- conditionMessage(error)
      expect_match(said, paste0("`", cell[[2]], "` has text that is not valid UTF-8"))
      expect_match(said, paste0("Column ", cell[[3]], ", row 1, has \"Rivi<e8>re\""))
      expect_match(said, "No file was changed.", fixed = TRUE)
    }
    expect_identical(row_safety_bytes(root), before, info = cell[[2]])
    expect_false(dir.exists(file.path(dirname(root), "new")), info = cell[[2]])

  }

  # A factor is checked by the text of its values.
  changed <- package
  changed$tables$description <- structure(
    1:2, levels = c(row_safety_not_utf8("Rivi\u00e8re"), "plain"), class = "factor"
  )
  error <- expect_error(
    suppressMessages(row_safety_rewrite(changed, root)),
    class = "metasalmon_invalid_utf8"
  )
  expect_match(conditionMessage(error), "`table_meta` has text that is not valid UTF-8")
  expect_match(conditionMessage(error), "Column description, row 1, has \"Rivi<e8>re\"")
  expect_identical(row_safety_bytes(root), before)

  # Text that R marks as latin1 is valid text: it is written as UTF-8.
  for (cell in cells) {
    package[[cell[[1]]]][[cell[[3]]]][1] <- iconv("Rivi\u00e8re", "UTF-8", "latin1")
  }
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  written <- suppressMessages(read_salmon_datapackage(root))
  for (cell in cells) {
    expect_identical(written[[cell[[1]]]][[cell[[3]]]][1], "Rivi\u00e8re", info = cell[[2]])
  }
  expect_identical(row_safety_descriptor(root)$title, "Rivi\u00e8re")

  # The last check, for text that comes another way than these arguments.
  expect_error(
    .ms_datapackage_json_bytes(list(title = row_safety_not_utf8("Rivi\u00e8re"))),
    class = "metasalmon_invalid_utf8"
  )
  expect_no_error(.ms_datapackage_json_bytes(list(title = iconv("Rivi\u00e8re", "UTF-8", "latin1"))))
})

test_that("a rewrite repairs a tables.csv that is not UTF-8, and review files are read as before (B-543)", {
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables$description <- c("Rivi\u00e8re", "plain")
  suppressMessages(row_safety_rewrite(package, root))
  tables <- file.path(root, "metadata", "tables.csv")
  row_safety_as_windows_1252(tables)
  expect_error(.ms_read_metadata_csv(tables), class = "metasalmon_invalid_utf8")
  # The writer still reads the old file for the paths that it lists. The
  # reader stops for that file, so no row of it counts as read (B-588): table
  # `b` moves, and its old file stays and is named.
  expect_identical(
    .ms_previous_tables(root),
    stats::setNames(c("data/a.csv", "data/b.csv"), c("", ""))
  )
  package$tables$file_name[2] <- "data/moved.csv"
  said <- capture_messages(row_safety_rewrite(package, root))
  expect_match(
    row_safety_one_line(said),
    "1 data file stays on disk, and the new 'tables.csv' does not list it: 'data/b.csv'.",
    fixed = TRUE
  )
  expect_identical(list.files(file.path(root, "data")), c("a.csv", "b.csv", "moved.csv"))
  expect_identical(
    suppressMessages(read_salmon_datapackage(root))$tables$description,
    c("Rivi\u00e8re", "plain")
  )

  # A label of a review file can hold such a byte. A stop there would be taken
  # for a file with no decisions, and `prune = TRUE` would delete it in silence.
  suggestions <- file.path(root, "semantic_suggestions.csv")
  writeLines(enc2utf8(c("iri,label,decision", "https://example.org/t,Rivi\u00e8re,accepted")),
    suggestions,
    useBytes = TRUE
  )
  row_safety_as_windows_1252(suggestions)
  expect_warning(
    .ms_warn_pruning_recorded_decisions(root, list()),
    "records 1 review decision"
  )
  expect_identical(semantic_suggestions(root)$decision, "accepted")
  cells <- .ms_semantic_iri_csv(suggestions, "semantic_suggestions.csv", fields = "iri")
  expect_identical(cells$iri, "https://example.org/t")
})

# A package with a `semantic_suggestions.csv`, from a search that needs no network.
row_safety_review_package <- function(env = parent.frame()) {
  hits <- function(query, role = NA_character_, sources = NULL, ...) {
    tibble::tibble(
      label = paste("Term", 1:2, "for", role),
      iri = paste0("https://example.org/candidates/", role, "/", 1:2),
      source = "smn", ontology = "smn", role = role,
      match_type = "label_exact", definition = "A term.", score = c(4.5, 3.5)
    )
  }
  path <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(with_mocked_bindings(
    find_terms = hits,
    create_sdp(
      list(catch = data.frame(catch_weight = c(12.5, 8.1))),
      path = path, dataset_id = "d", table_id = "catch", semantic_max_per_role = 2,
      seed_semantics = TRUE, seed_verbose = FALSE, check_updates = FALSE
    )
  ))
  list(path = path, hits = hits, suggestions = file.path(path, "semantic_suggestions.csv"))
}

# Write `rows` to `file`, with the bytes of `Rivi<e8>re` where a cell has `PLACE`.
row_safety_write_with_byte <- function(rows, file) {
  readr::write_csv(rows, file, na = "")
  text <- readChar(file, file.size(file), useBytes = TRUE)
  name <- rawToChar(c(charToRaw("Rivi"), as.raw(0xE8), charToRaw("re")))
  writeBin(charToRaw(gsub("PLACE", name, text, fixed = TRUE, useBytes = TRUE)), file)
}

# How often the byte `<e8>` is in a file.
row_safety_byte_count <- function(file) {
  sum(readBin(file, "raw", file.size(file)) == as.raw(0xE8))
}

test_that("the functions that read semantic_suggestions.csv take a byte that is not UTF-8, as before (B-543)", {
  # A definition or a label from an ontology can hold such a byte. These reads
  # are lenient: 0.6.3 read the file, and kept the byte in what it wrote.
  made <- row_safety_review_package()
  rows <- semantic_review_read_csv(made$suggestions)

  # `apply_sdp_semantics()` records the decision, and keeps the other cells.
  review <- suppressMessages(review_semantics(made$path))
  review <- accept_suggestion(review, "catch_weight", "variable", rank = 2)
  rows$definition[[1]] <- "PLACE"
  row_safety_write_with_byte(rows, made$suggestions)
  expect_identical(row_safety_byte_count(made$suggestions), 1L)
  expect_no_error(suppressMessages(apply_sdp_semantics(made$path, review)))
  expect_identical(row_safety_byte_count(made$suggestions), 1L)
  rows <- semantic_review_read_csv(made$suggestions)
  expect_identical(sum(rows$decision %in% "accepted"), 1L)

  # `review_metadata()` reads back why the candidates of a field were rejected.
  rejected <- rows$target_sdp_field == "property_iri"
  rows$decision[rejected] <- "rejected"
  rows$decision_reason[rejected] <- "none of these fits"
  rows$definition[[1]] <- "PLACE"
  row_safety_write_with_byte(rows, made$suggestions)
  row_safety_edit(made$path, "metadata/column_dictionary.csv", function(dictionary) {
    dictionary$property_iri <- NA
    dictionary
  })
  gaps <- review_metadata(made$path)
  expect_identical(
    gaps$note[gaps$field == "property_iri"],
    "you rejected every candidate here: none of these fits"
  )
})

test_that("ingest_semantic_assessments() keeps a row of semantic_suggestions.csv with a byte that is not UTF-8 (B-543)", {
  made <- row_safety_review_package()
  built <- write_semantic_review_packet(made$path, search_fn = made$hits, quiet = TRUE)
  slots <- .ms_semantic_review_slots(semantic_review_read_json(built$path))
  harness <- dplyr::bind_rows(lapply(slots, function(slot) {
    semantic_review_harness_row(
      slot$target, llm_decision = "review", llm_confidence = 0.5, llm_rationale = "Later."
    )
  }))
  # A row of a target that the packet does not hold, such as one that a person
  # added: the ingester writes the file again, and must keep the row as it is.
  rows <- semantic_review_read_csv(made$suggestions)
  extra <- rows[1, ]
  extra$column_name <- "elsewhere"
  extra$target_row_key <- "d/catch/elsewhere"
  extra$label <- "PLACE"
  extra$decision <- "accepted"
  row_safety_write_with_byte(dplyr::bind_rows(rows, extra), made$suggestions)
  expect_no_error(ingest_semantic_assessments(
    made$path, assessments = harness, packet_id = built$packet_id,
    search_fn = function(...) stop("no search"), quiet = TRUE
  ))
  expect_true(file.exists(file.path(made$path, "review", "semantic-llm-assessments.csv")))
  expect_identical(row_safety_byte_count(made$suggestions), 1L)
  expect_identical(nrow(semantic_review_read_csv(made$suggestions)), nrow(rows) + 1L)
})

test_that("a column whose values cannot go to a CSV file stops the writer (B-545)", {
  with_column <- function(column) {
    # A data frame of base R: a tibble takes no list with a class of its own.
    table <- data.frame(id = 1:2)
    table$held <- column
    table
  }
  # What readr 2.2.0 wrote for each, with no error and no warning.
  refused <- list(
    # Two empty cells.
    list = list(1, 2:3),
    text_list = list("a", "b"),
    complex = complex(real = 1:2, imaginary = 1),
    raw = as.raw(1:2),
    # `<dbl>` in each cell.
    list_of = vctrs::list_of(1, c(2, 3)),
    # R code: `2:3` and `c(1, 2)`.
    as_is = I(list(1, 2:3)),
    geometry = structure(list(c(1, 2), c(3, 4)), class = c("sfc_POINT", "sfc")),
    # readr stops on these by itself, and names neither the table nor the column.
    table = data.frame(x = 1:2),
    matrix = matrix(1:4, 2),
    one_column_matrix = matrix(1:2, 2, 1),
    # An array with one dimension: readr stops on each column that has a `dim`.
    array = array(1:2),
    counts = table(c("x", "y")),
    sums = tapply(c(1, 2), c("x", "y"), sum),
    record = vctrs::new_rcrd(list(a = 1:2, b = c("x", "y")), class = "row_safety_record")
  )
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  before <- row_safety_bytes(root)
  new <- file.path(dirname(root), "new")
  for (kind in names(refused)) {
    package$resources$b <- with_column(refused[[kind]])
    error <- expect_error(
      suppressMessages(row_safety_rewrite(package, root)),
      "Table \"b\" has 1 column that cannot be written to a CSV file: held",
      info = kind
    )
    expect_match(conditionMessage(error), "one value", info = kind)
    expect_match(conditionMessage(error), "a table of their own", info = kind)
    expect_match(conditionMessage(error), "No file was changed.", fixed = TRUE, info = kind)
    expect_identical(row_safety_bytes(root), before, info = kind)
    # `create_sdp()` gives the same stop, and makes no folder.
    expect_error(
      suppressMessages(suppressWarnings(create_sdp(
        list(a = data.frame(n = 1), b = with_column(refused[[kind]])),
        path = new, dataset_id = "d", seed_semantics = FALSE
      ))),
      "Table \"b\" has 1 column that cannot be written to a CSV file: held",
      info = kind
    )
    expect_false(dir.exists(new), info = kind)
  }
  # A table that is given alone has the id of the call.
  expect_error(
    suppressMessages(suppressWarnings(create_sdp(
      with_column(refused$list), path = new, dataset_id = "d", table_id = "catch",
      seed_semantics = FALSE
    ))),
    "Table \"catch\" has 1 column"
  )
  # Each column is named, with its reason.
  both <- with_column(refused$list)
  both$bytes <- as.raw(1:2)
  package$resources$b <- both
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "2 columns")
  expect_match(conditionMessage(error), "held: a list is written as empty cells")
  expect_match(conditionMessage(error), "bytes: complex numbers and raw bytes")
  # An array with one dimension and a matrix with one column have a repair of
  # their own. It is not `as.vector()`, which makes numbers of a time.
  times <- as.POSIXct(c("2020-03-01 10:00:00", "2021-05-02 11:00:00"), tz = "UTC")
  levels <- factor(c("u", "v"))
  with_dim <- function(x, dim) {
    dim(x) <- dim
    x
  }
  repaired <- list(
    list(refused$counts, "an array with one dimension", c("1", "1")),
    list(refused$sums, "an array with one dimension", c("1", "2")),
    list(with_dim(times, 2L), "an array with one dimension", c("2020-03-01T10:00:00Z", "2021-05-02T11:00:00Z")),
    list(with_dim(levels, 2L), "an array with one dimension", c("u", "v")),
    list(with_dim(times, c(2L, 1L)), "a matrix with one column", c("2020-03-01T10:00:00Z", "2021-05-02T11:00:00Z")),
    list(refused$one_column_matrix, "a matrix with one column", c("1", "2"))
  )
  for (case in repaired) {
    package$resources$b <- with_column(case[[1]])
    error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "1 column")
    expect_match(conditionMessage(error), paste0("held: it is ", case[[2]]), fixed = TRUE)
    expect_match(conditionMessage(error), "with dim(x) <- NULL, which keeps the class of the values.", fixed = TRUE)
    expect_no_match(conditionMessage(error), "as.vector", fixed = TRUE)
    dim(package$resources$b$held) <- NULL
    expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
    expect_identical(
      readLines(file.path(root, "data", "b.csv")),
      c("id,held", paste0(1:2, ",", case[[3]]))
    )
  }
  # A matrix with two columns has no such repair.
  package$resources$b <- with_column(refused$matrix)
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "1 column")
  expect_no_match(conditionMessage(error), "dim(x)", fixed = TRUE)
})

test_that("a Date column with a dim and one value for each row is written as before (B-545)", {
  dates <- as.Date(c("2020-03-01", "2021-05-02", "2020-07-03", "2021-01-04"))
  # The last date of each group: a Date with one dimension.
  last <- as.Date(tapply(dates, c("a", "b", "a", "b"), max))
  expect_s3_class(last, "Date")
  expect_identical(dim(last), 2L)
  one_column <- dates[1:2]
  dim(one_column) <- c(2L, 1L)
  none <- as.Date(character())
  dim(none) <- 0L
  # One value for each row with three dimensions, and a matrix with two
  # columns and no rows, which has no value at all.
  three_dims <- dates[1:2]
  dim(three_dims) <- c(2L, 1L, 1L)
  no_rows <- as.Date(character())
  dim(no_rows) <- c(0L, 2L)
  expect_identical(.ms_unwritable_column(last), NA_character_)
  expect_identical(.ms_unwritable_column(one_column), NA_character_)
  expect_identical(.ms_unwritable_column(none), NA_character_)
  expect_identical(.ms_unwritable_column(three_dims), NA_character_)
  expect_identical(.ms_unwritable_column(no_rows), NA_character_)

  # The bytes are those that release 0.6.3 wrote. The writer makes text of a
  # Date before readr has the column, and readr stops only on what it is given.
  with_dates <- function(column) {
    table <- data.frame(group = c("a", "b")[seq_along(column)])
    table$last <- column
    table
  }
  root <- file.path(withr::local_tempdir(), "package")
  file <- file.path(root, "data", "t.csv")
  written <- function(column) {
    suppressMessages(suppressWarnings(create_sdp(
      list(t = with_dates(column)),
      path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE
    )))
    rawToChar(readBin(file, "raw", 1000))
  }
  expect_identical(written(last), "group,last\na,2020-07-03\nb,2021-05-02\n")
  expect_identical(written(one_column), "group,last\na,2020-03-01\nb,2021-05-02\n")
  expect_identical(written(none), "group,last\n")
  expect_identical(written(three_dims), "group,last\na,2020-03-01\nb,2021-05-02\n")
  expect_identical(written(no_rows), "group,last\n")
  # The same from a tibble, and with the rewrite of a package that was read.
  suppressMessages(suppressWarnings(create_sdp(
    list(t = tibble::tibble(group = names(last), last = last)),
    path = root, dataset_id = "d", seed_semantics = FALSE, overwrite = TRUE
  )))
  expect_identical(readLines(file), c("group,last", "a,2020-07-03", "b,2021-05-02"))
  package <- suppressMessages(read_salmon_datapackage(root))
  package$resources$t$last <- one_column
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(readLines(file), c("group,last", "a,2020-03-01", "b,2021-05-02"))

  # A Date matrix with two columns has two values for a row, and stops. In a
  # data frame, 0.6.3 wrote its first column only and reported success.
  two_columns <- dates
  dim(two_columns) <- c(2L, 2L)
  package$resources$t$last <- two_columns
  expect_error(
    suppressMessages(row_safety_rewrite(package, root)),
    "last: each row of it is a table, or a row of a matrix"
  )
  # So does one with the same values in three dimensions.
  dim(two_columns) <- c(2L, 1L, 2L)
  expect_match(.ms_unwritable_column(two_columns), "each row of it is a table")
  # `as.vector()` is not the repair for a Date: it gives the numbers of the days.
  expect_identical(as.vector(last), c(18446, 18749))
  repaired <- last
  dim(repaired) <- NULL
  expect_identical(repaired, as.Date(c("2020-07-03", "2021-05-02")))
})

test_that("a table with no rows is written as before, whatever its columns hold (B-545)", {
  # No cell is written, so nothing is lost: the file has its header only.
  no_rows <- function(column) {
    table <- data.frame(id = integer())
    table$held <- column
    table
  }
  written <- list(
    list = list(),
    complex = complex(),
    raw = raw(),
    list_of = vctrs::list_of(.ptype = double()),
    as_is = I(list())
  )
  for (kind in names(written)) {
    expect_identical(.ms_unwritable_column(written[[kind]]), NA_character_, info = kind)
  }
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = tibble::tibble(id = integer(), held = list())),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  file <- file.path(root, "data", "b.csv")
  expect_identical(readLines(file), "id,held")
  package <- suppressMessages(read_salmon_datapackage(root))
  for (kind in names(written)) {
    package$resources$b <- no_rows(written[[kind]])
    expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
    expect_identical(readLines(file), "id,held", info = kind)
  }
  # With one row, the same list column stops the call.
  package$resources$b <- tibble::tibble(id = 1L, held = list(1:2))
  expect_error(suppressMessages(row_safety_rewrite(package, root)), "held: a list is written")

  # readr stops by itself on these with no rows too, so they keep the named stop.
  stopped <- list(
    table = data.frame(x = integer()),
    matrix = matrix(integer(), 0, 2),
    array = array(integer(), 0),
    record = vctrs::new_rcrd(list(a = integer()), class = "row_safety_record")
  )
  for (kind in names(stopped)) {
    package$resources$b <- no_rows(stopped[[kind]])
    expect_error(
      suppressMessages(row_safety_rewrite(package, root)),
      "Table \"b\" has 1 column that cannot be written to a CSV file: held",
      info = kind
    )
  }
  expect_identical(readLines(file), "id,held")
})

test_that("a column that R keeps in a list and that has a text form is written as before (B-545)", {
  kept <- list(
    time = as.POSIXlt(c("2024-05-01 10:00:00", "2024-05-02 11:30:00"), tz = "UTC"),
    version = numeric_version(c("1.2.3", "2.0")),
    single = I(list(1, "a")),
    level = factor(c("a", "b"))
  )
  written <- c(
    time = "2024-05-01T10:00:00Z,2024-05-02T11:30:00Z", version = "1.2.3,2.0",
    single = "1,a", level = "a,b"
  )
  for (kind in names(kept)) {
    expect_identical(.ms_unwritable_column(kept[[kind]]), NA_character_, info = kind)
    root <- file.path(withr::local_tempdir(), "package")
    table <- data.frame(id = 1:2)
    table$held <- kept[[kind]]
    suppressMessages(suppressWarnings(create_sdp(
      table, path = root, dataset_id = "d", table_id = "t", seed_semantics = FALSE
    )))
    lines <- readLines(file.path(root, "data", "t.csv"))
    expect_identical(
      paste(sub("^[12],", "", lines[-1]), collapse = ","), written[[kind]], info = kind
    )
  }
  # The reasons, where the writer does stop.
  expect_match(.ms_unwritable_column(list(1, 2)), "empty cells")
  expect_match(.ms_unwritable_column(I(list(1, NULL))), "more than one value")
})

test_that("a time with a fraction of a second is written as before, with a warning (B-546)", {
  time <- function(seconds) {
    as.POSIXct("2024-05-01 10:00:10", tz = "UTC") + seconds
  }
  folder <- withr::local_tempdir()
  write <- function(tables) {
    root <- tempfile("package-", tmpdir = folder)
    said <- capture_warnings(suppressMessages(create_sdp(
      tables, path = root, dataset_id = "d", seed_semantics = FALSE
    )))
    list(root = root, said = grep("fraction of a second", said, value = TRUE))
  }
  times_in <- function(written, table = "t") {
    readLines(file.path(written$root, "data", paste0(table, ".csv")))[-1]
  }

  # One warning for the call, with each table and column. The bytes are those of
  # 0.6.3: readr cuts the fraction, and does not round.
  written <- write(list(
    t = data.frame(seen = time(c(0.25, 0.75)), left = time(c(1, 2.5)), whole = time(1:2)),
    u = data.frame(day = as.Date("2024-05-01") + 0:1, at = time(c(NA, 0.5))),
    v = data.frame(at = time(1:2))
  ))
  expect_length(written$said, 1L)
  expect_match(written$said, "seconds are written without the fraction")
  expect_match(written$said, "Table t: seen, left.", fixed = TRUE)
  expect_match(written$said, "Table u: at.", fixed = TRUE)
  expect_no_match(written$said, "Table v")
  expect_match(written$said, "column of its own, as text or as a number")
  expect_identical(times_in(written), paste(
    c("2024-05-01T10:00:10Z", "2024-05-01T10:00:10Z"),
    c("2024-05-01T10:00:11Z", "2024-05-01T10:00:12Z"),
    c("2024-05-01T10:00:11Z", "2024-05-01T10:00:12Z"),
    sep = ","
  ))

  # A time just below a whole second is written as the second before, so it
  # warns. Before 1970 too, where the fraction is cut the same way.
  below <- write(list(t = data.frame(at = time(1 - 2.5e-7))))
  expect_length(below$said, 1L)
  expect_identical(times_in(below), "2024-05-01T10:00:10Z")
  early <- write(list(t = data.frame(at = as.POSIXct(-0.5, origin = "1970-01-01", tz = "UTC"))))
  expect_length(early$said, 1L)
  expect_identical(times_in(early), "1969-12-31T23:59:59Z")
  # So does a POSIXlt column.
  local <- data.frame(id = 1)
  local$at <- as.POSIXlt(time(0.5))
  expect_length(write(list(t = local))$said, 1L)

  # No warning for whole seconds, for a missing time, or for the noise of a
  # double: up to a millionth above the second is that second.
  quiet <- write(list(t = data.frame(at = time(c(0, 1, NA, 2.5e-7, 9e-7)))))
  expect_length(quiet$said, 0L)
  expect_identical(times_in(quiet)[c(4, 5)], rep("2024-05-01T10:00:10Z", 2))

  # Half a thousandth of a second is a fraction too, and it is cut.
  small <- write(list(t = data.frame(at = time(0.0005))))
  expect_length(small$said, 1L)
  expect_identical(times_in(small), "2024-05-01T10:00:10Z")

  # A time before the year 1000 warns as well. The digits of that year depend
  # on the system: readr writes `999` on Linux and `0999` on macOS. A text with
  # three digits does not parse back as a time.
  year_999 <- as.POSIXct("0999-06-05 13:45:30", tz = "UTC")
  ancient <- write(list(t = data.frame(at = year_999 + 0.5), u = data.frame(at = year_999)))
  expect_length(ancient$said, 1L)
  expect_match(ancient$said, "Table t: at.", fixed = TRUE)
  expect_no_match(ancient$said, "Table u")
  expect_match(times_in(ancient), "^0?999-06-05T13:45:30Z$")

  # A file that has the fraction keeps it when it is read, and loses it in the
  # rewrite.
  file <- file.path(quiet$root, "data", "t.csv")
  writeLines(c("at", "2024-05-01T10:00:10.250Z"), file)
  package <- suppressMessages(read_salmon_datapackage(quiet$root))
  expect_identical(as.numeric(package$resources$t$at) %% 1, 0.25)
  expect_warning(
    suppressMessages(row_safety_rewrite(package, quiet$root)),
    "Table t: at.",
    fixed = TRUE
  )
  expect_identical(readLines(file), c("at", "2024-05-01T10:00:10Z"))

  # `digits.secs` changes what readr writes. A fraction that is written in full
  # is not lost, and one that is cut after some digits is.
  withr::local_options(digits.secs = 6)
  expect_length(write(list(t = data.frame(at = time(0.25))))$said, 0L)
  expect_length(write(list(t = data.frame(at = year_999 + 0.5)))$said, 0L)
  withr::local_options(digits.secs = 1)
  longer <- write(list(t = data.frame(at = time(0.25))))
  expect_match(longer$said, "`digits.secs` is 1, and the digits after that are cut")
  expect_identical(times_in(longer), "2024-05-01T10:00:10.2Z")
})

test_that("a rewrite at a path that starts with a tilde removes the old files (B-548)", {
  # `unlink()` does not expand `~` with `expand = FALSE`, which `.ms_unlink()`
  # needs for the wildcards, so `.ms_unlink()` expands it by itself.
  home <- withr::local_tempdir()
  # R takes `~` from HOME on Linux and macOS, and from R_USER on Windows.
  withr::local_envvar(HOME = home, R_USER = home)
  # Never in the real home folder: some R sessions read HOME only once.
  # The skip can go when each R that runs this suite reads HOME at every call.
  skip_if_not(
    identical(normalizePath(path.expand("~")), normalizePath(home)),
    "this R session does not take `~` from HOME"
  )
  root <- "~/package"
  on_disk <- file.path(home, "package")
  files <- function() sort(list.files(on_disk, recursive = TRUE, all.files = TRUE))
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  before <- files()
  expect_true(all(c("data/a.csv", "data/b.csv") %in% before))

  # Table `a` moves, and table `b` is gone from the package.
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables <- package$tables[package$tables$table_id == "a", ]
  package$tables$file_name <- "data/moved/a.csv"
  package$dictionary <- package$dictionary[package$dictionary$table_id == "a", ]
  package$resources <- package$resources["a"]
  said <- capture_warnings(suppressMessages(row_safety_rewrite(package, root)))
  expect_length(grep("could not be removed", said), 0L)
  # Neither an old file nor a stage or a backup file of the write is left.
  expect_identical(
    files(), sort(c(setdiff(before, c("data/a.csv", "data/b.csv")), "data/moved/a.csv"))
  )

  # `prune = TRUE` deletes its working folder the same way.
  package$tables$file_name <- "data/a.csv"
  said <- capture_warnings(suppressMessages(row_safety_rewrite(package, root, prune = TRUE)))
  expect_length(grep("Could not delete the folder", said), 0L)
  expect_identical(files(), sort(c(
    ".sdp-package", "data/a.csv", "datapackage.json", "metadata/codes.csv",
    "metadata/column_dictionary.csv", "metadata/dataset.csv", "metadata/tables.csv"
  )))
})

# The rows of `tables.csv` of the package at `root`, changed as its text.
# `row_safety_edit()` cannot write a backslash path or a byte that is not UTF-8
# without a second rule of its own, so this changes the bytes of the file.
row_safety_edit_bytes <- function(root, relative, from, to) {
  file <- file.path(root, relative)
  as_raw <- function(x) if (is.raw(x)) x else charToRaw(x)
  bytes <- readBin(file, "raw", file.size(file))
  at <- grepRaw(as_raw(from), bytes, fixed = TRUE)
  stopifnot(length(at) == 1L)
  writeBin(
    c(bytes[seq_len(at - 1L)], as_raw(to), bytes[-seq_len(at - 1L + length(as_raw(from)))]),
    file
  )
  root
}

# `Rivi<e8>re`: the bytes of Windows-1252, which are not UTF-8.
row_safety_bad_bytes <- function() {
  c(charToRaw("Rivi"), as.raw(0xE8), charToRaw("re"))
}

# A cell of 118 characters with the apostrophe of Windows-1252 at character 93.
row_safety_long_cell <- function() {
  c(
    charToRaw("Counted from the left bank at the upper weir; water was high and turbid, so the crew couldn"),
    as.raw(0x92), charToRaw("t see the far side.")
  )
}

test_that("the reader finds data/b.csv for the file_name b.csv (B-580)", {
  # `tables.csv` gives the bare name, and the file is where the writer puts it.
  # The reader said "not found", and a rewrite with `prune = TRUE` deleted it.
  bare_name <- function(env = parent.frame()) {
    root <- row_safety_package(env = env)
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$file_name[2] <- "b.csv"
      rows
    })
  }
  root <- bare_name()
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("a", "b"))
  expect_equal(package$resources$b$n, 2)
  # The row is returned as the file has it.
  expect_identical(package$tables$file_name, c("data/a.csv", "b.csv"))
  # The rules for a file that was not read ask the path that was opened.
  expect_identical(
    .ms_held_files(root, c("a", "b"), c("data/a.csv", "b.csv")),
    c("data/a.csv", "data/b.csv")
  )
  expect_identical(.ms_read_path(root, c("data/a.csv", "b.csv", NA)), c("data/a.csv", "data/b.csv", NA))

  # The validator still refuses the package: the rule asks for the file at the
  # path that the table gives. The words are those of metasalmonpy.
  expect_error(
    suppressMessages(suppressWarnings(validate_salmon_datapackage(root))),
    "Table 'b' has file_name 'b.csv', but the file is at 'data/b.csv', and file_name must give that path.",
    fixed = TRUE
  )

  # A read and a rewrite keeps the file and its rows, and repairs the row.
  for (prune in c(TRUE, FALSE)) {
    root <- bare_name()
    package <- suppressMessages(read_salmon_datapackage(root))
    suppressMessages(row_safety_rewrite(package, root, prune = prune))
    expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"), info = prune)
    again <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
    expect_identical(again$tables$file_name, c("data/a.csv", "data/b.csv"), info = prune)
    expect_equal(again$resources$b$n, 2, info = prune)
    said <- tryCatch(
      {
        suppressMessages(suppressWarnings(validate_salmon_datapackage(root)))
        ""
      },
      error = conditionMessage
    )
    expect_no_match(said, "file_name", info = prune)
    expect_no_match(said, "could not be loaded", info = prune)
  }

  # The reader gave the table, so a caller that takes it out asks for its
  # file to be removed, also with `prune = FALSE`. The file stayed, and no
  # message named it.
  root <- bare_name()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$resources$b <- NULL
  package$tables <- package$tables[1, ]
  package$dictionary <- package$dictionary[package$dictionary$table_id == "a", ]
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(package, root)))
  expect_match(said, "Removed data resource no longer declared in 'tables.csv': 'data/b.csv'", fixed = TRUE)
  expect_identical(list.files(file.path(root, "data")), "a.csv")

  # A row that lists a folder: the reader warns and gives the other table.
  root <- row_safety_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,b,data/b.csv", "d,b,data/sub")
  dir.create(file.path(root, "data", "sub"))
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_match(row_safety_one_line(said), "package/data/sub' not found, skipping")
  expect_named(package$resources, "a")

  # The same where the reader takes its tables from `datapackage.json`.
  root <- row_safety_package()
  row_safety_edit_resources(root, function(resources) {
    resources[[2]][["path"]] <- "b.csv"
    resources
  })
  unlink(file.path(root, "metadata", "column_dictionary.csv"))
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_equal(as.numeric(package$resources$b$n), 2)
  expect_identical(unname(lengths(.ms_unread_files(root))), c(0L, 0L))

  # The rule asks for the file at the text that the reader opens. A path
  # that ends with a space names a file with that name, and the reader reads
  # it. The rule took the text without the space and refused the package.
  # Windows takes no file name that ends with a space.
  if (.Platform$OS.type != "windows") {
    root <- row_safety_descriptor_only(name = "b", path = "data/b.csv ")
    file.rename(file.path(root, "data", "b.csv"), file.path(root, "data", "b.csv "))
    package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
    expect_named(package$resources, c("a", "b"))
    expect_identical(nrow(.ms_check_table_file_paths(list(package = package, path = root))), 0L)
    writeLines(c("n", "2"), file.path(root, "data", "b.csv"))
    unlink(file.path(root, "data", "b.csv "))
    expect_identical(nrow(.ms_check_table_file_paths(list(package = package, path = root))), 1L)
  }

  # Where both files are there, the reader takes the one that `file_name`
  # names, and says nothing of the other.
  root <- bare_name()
  writeLines(c("n", "55"), file.path(root, "b.csv"))
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_equal(package$resources$b$n, 55)
  expect_identical(.ms_held_files(root, c("a", "b"), c("data/a.csv", "b.csv")), c("data/a.csv", "b.csv"))
  # The writer puts the table in `data/`, and the file there was not read.
  before <- row_safety_bytes(root)
  expect_error(
    suppressMessages(row_safety_rewrite(package, root)),
    "would replace a file that is there"
  )
  expect_identical(row_safety_bytes(root), before)

  # A name with no file in either place is not found, as before, and the
  # warning names the path that `tables.csv` gives.
  root <- bare_name()
  unlink(file.path(root, "data", "b.csv"))
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 1L)
  expect_match(row_safety_one_line(said), "package/b.csv' not found, skipping")
  expect_named(package$resources, "a")
  expect_error(
    suppressMessages(suppressWarnings(validate_salmon_datapackage(root))),
    "Table 'b' points to resource 'b.csv', but that file could not be loaded.",
    fixed = TRUE
  )

  # A folder in `data/` with that name is no file: the reader warns and
  # gives the other table, as before. It stopped with `cannot open the
  # connection`.
  root <- bare_name()
  unlink(file.path(root, "data", "b.csv"))
  dir.create(file.path(root, "data", "b.csv"))
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_length(said, 1L)
  expect_match(row_safety_one_line(said), "package/b.csv' not found, skipping")
  expect_named(package$resources, "a")
  expect_identical(.ms_read_path(root, "b.csv"), "b.csv")
  expect_identical(.ms_rows_as_read(root, c("a", "b"), c("data/a.csv", "b.csv")), c("held", "missing"))
  expect_error(
    suppressMessages(suppressWarnings(validate_salmon_datapackage(root))),
    "Salmon Data Package validation failed"
  )

  # A text with a `..` part is not looked for under `data/`: that would be
  # another file than the one that the text names.
  root <- bare_name()
  writeLines(c("n", "777"), file.path(dirname(root), "x.csv"))
  expect_true(file.exists(file.path(root, "data", "..", "..", "x.csv")))
  expect_identical(
    .ms_read_path(root, c("../../x.csv", "sub/../../../x.csv", "/x.csv")),
    c("../../x.csv", "sub/../../../x.csv", "/x.csv")
  )
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$file_name[2] <- "../../x.csv"
    rows
  })
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_match(row_safety_one_line(said), "x.csv' not found, skipping")
  expect_named(package$resources, "a")

  # A path that starts with `data/` is not looked for under `data/data/`.
  root <- row_safety_package()
  dir.create(file.path(root, "data", "data"))
  file.rename(file.path(root, "data", "b.csv"), file.path(root, "data", "data", "b.csv"))
  said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
  expect_match(row_safety_one_line(said), "data/b.csv' not found, skipping")
  expect_named(package$resources, "a")
})

# A package whose `data/b.csv` was not read, because its row has no id, and
# the tables that a read gives, with a new table `b` of other rows.
row_safety_new_table_b <- function(env = parent.frame()) {
  root <- row_safety_package(env = env)
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id[2] <- NA
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$tables <- package$tables[c(1, 1), ]
  package$tables$table_id[2] <- "b"
  package$resources$b <- data.frame(n = 99)
  list(root = root, package = package)
}

test_that("the writer replaces no data file that was not read, where it chose the path (B-588)", {
  # Each of these wrote the rows of the new table over `data/b.csv`, which
  # nobody read, and reported success.
  cases <- list(
    list(file_name = NA, why = "because the file_name of the table is blank"),
    list(file_name = "", why = "because the file_name of the table is blank"),
    list(file_name = "b.csv", why = "because the file_name of the table, `b.csv`, is outside 'data/'"),
    list(file_name = "exports/b.csv", why = "because the file_name of the table, `exports/b.csv`, is outside 'data/'")
  )
  # On Windows a backslash is a separator, so `data\b.csv` is the path that
  # the caller gave. The case goes when the reader takes a backslash for a
  # separator on each system, as the writer does.
  made <- row_safety_new_table_b()
  if (!file.exists(file.path(made$root, "data\\b.csv"))) {
    cases <- c(cases, list(list(
      file_name = "data\\b.csv",
      why = "The writer made this path from the file_name `data\\b.csv`, which is not the path of that file on this system."
    )))
  }
  for (case in cases) {
    made <- row_safety_new_table_b()
    made$package$tables$file_name[2] <- case$file_name
    before <- row_safety_bytes(made$root)
    said <- tryCatch(
      {
        suppressMessages(row_safety_rewrite(made$package, made$root))
        "no stop"
      },
      error = function(error) row_safety_one_line(conditionMessage(error))
    )
    info <- paste("file_name:", case$file_name)
    expect_match(
      said,
      "Table \"b\" would be written to 'data/b.csv', and that would replace a file that is there.",
      fixed = TRUE, info = info
    )
    expect_match(
      said,
      "The 'tables.csv' on disk lists that file in a row with no table_id, so `read_salmon_datapackage()` does not read it.",
      fixed = TRUE, info = info
    )
    expect_match(said, case$why, fixed = TRUE, info = info)
    expect_match(said, "No file was changed.", fixed = TRUE, info = info)
    expect_identical(row_safety_bytes(made$root), before, info = info)
  }

  # With that path as the `file_name`, the caller asks for the file to be
  # replaced, however the path is spelled.
  for (given in c("data/b.csv", "./data//b.csv")) {
    made <- row_safety_new_table_b()
    made$package$tables$file_name[2] <- given
    expect_no_error(suppressMessages(row_safety_rewrite(made$package, made$root)))
    expect_identical(readLines(file.path(made$root, "data", "b.csv")), c("n", "99"), info = given)
  }

  # A blank `file_name` for a table whose file the reader holds is no stop.
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables$file_name[2] <- NA
  package$resources$b <- data.frame(n = 99)
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "99"))
})

test_that("the writer asks whether the reader holds a file, and not whether tables.csv lists it (B-588)", {
  # The row of `data/b.csv` has the id `b`, and its `file_name` is `data\b.csv`.
  # The reader finds no file there, so it did not read `data/b.csv`.
  root <- row_safety_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,b,data/b.csv", "d,b,data\\b.csv")
  skip_if(
    file.exists(file.path(root, "data\\b.csv")),
    "a backslash is a separator on this system, so the reader reads the file"
  )
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  package$resources$b <- data.frame(n = 99)
  before <- row_safety_bytes(root)
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "would replace a file that is there")
  said <- row_safety_one_line(conditionMessage(error))
  expect_match(
    said,
    "The 'tables.csv' on disk lists that file for table \"b\", and `read_salmon_datapackage()` does not hold its rows: it finds no file at the path as it is written there, or it holds another file for that id.",
    fixed = TRUE
  )
  expect_match(said, "which is not the path of that file on this system", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # Two rows with the id `b`: the reader holds the rows of `data/b.csv`, and
  # not those of `data/b1.csv`. A new table `b1` with no `file_name` would
  # take that file.
  root <- row_safety_package()
  writeLines(c("n", "7"), file.path(root, "data", "b1.csv"))
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows <- rows[c(1, 2, 2), ]
    rows$file_name[2] <- "data/b1.csv"
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$tables <- package$tables[c(1, 3, 3), ]
  package$tables$table_id[3] <- "b1"
  package$tables$file_name[3] <- NA
  package$resources$b1 <- data.frame(n = 99)
  before <- row_safety_bytes(root)
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "would replace a file that is there")
  expect_match(row_safety_one_line(conditionMessage(error)), "lists that file for table \"b\", and", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # A file that `tables.csv` does not list at all, as before.
  root <- row_safety_package()
  row_safety_edit(root, "metadata/tables.csv", function(rows) rows[1, ])
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$tables <- package$tables[c(1, 1), ]
  package$tables$table_id[2] <- "b"
  package$tables$file_name[2] <- NA
  package$resources$b <- data.frame(n = 99)
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "would replace a file that is there")
  expect_match(
    row_safety_one_line(conditionMessage(error)),
    "The 'tables.csv' on disk does not list that file by this path, or cannot be read.",
    fixed = TRUE
  )
})

test_that("the writer does not choose the path of a file that tables.csv on disk does not list (B-588)", {
  # The package has only `datapackage.json`, and the reader holds the rows of
  # `data/b.csv`. No `tables.csv` lists that file, so 0.6.3 stopped here. Each
  # of these calls wrote other rows over the file.
  cases <- list(
    list(table = "b", file_name = NA, why = "because the file_name of the table is blank"),
    list(table = "b", file_name = "b.csv", why = "because the file_name of the table, `b.csv`, is outside 'data/'"),
    list(table = "z", file_name = "exports/b.csv", why = "because the file_name of the table, `exports/b.csv`, is outside 'data/'")
  )
  for (case in cases) {
    root <- row_safety_descriptor_only(name = "b")
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_identical(package$resources$b$n, 2)
    package$tables$table_id[2] <- case$table
    package$tables$file_name[2] <- case$file_name
    package$dictionary$table_id[package$dictionary$table_id == "b"] <- case$table
    package$resources <- list(a = package$resources$a, data.frame(n = 99))
    names(package$resources)[2] <- case$table
    before <- row_safety_bytes(root)
    said <- tryCatch(
      {
        suppressWarnings(suppressMessages(row_safety_rewrite(package, root)))
        "no stop"
      },
      error = function(error) row_safety_one_line(conditionMessage(error))
    )
    info <- paste("table:", case$table, "file_name:", case$file_name)
    expect_match(
      said,
      paste0("Table \"", case$table, "\" would be written to 'data/b.csv', and that would replace a file that is there."),
      fixed = TRUE, info = info
    )
    expect_match(said, "The 'tables.csv' on disk does not list that file by this path, or cannot be read.", fixed = TRUE, info = info)
    # The reader holds the rows, so the message does not say that it does not.
    expect_no_match(said, "does not hold its rows", fixed = TRUE, info = info)
    expect_match(said, case$why, fixed = TRUE, info = info)
    expect_match(said, "No file was changed.", fixed = TRUE, info = info)
    expect_identical(row_safety_bytes(root), before, info = info)
  }

  # With the path as the `file_name`, the caller asks for the file to be
  # replaced.
  root <- row_safety_descriptor_only(name = "b")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$resources$b <- data.frame(n = 99)
  expect_no_error(suppressWarnings(suppressMessages(row_safety_rewrite(package, root))))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "99"))

  # A `tables.csv` that lists the file with a text that the reader opens and
  # that the writer does not take for a path: it does not list it by this path.
  root <- row_safety_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,b,data/b.csv", "d,b,.//data/b.csv")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(package$resources$b$n, 2)
  package$tables$file_name[2] <- NA
  package$resources$b <- data.frame(n = 99)
  before <- row_safety_bytes(root)
  error <- expect_error(suppressMessages(row_safety_rewrite(package, root)), "would replace a file that is there")
  expect_match(
    row_safety_one_line(conditionMessage(error)),
    "The 'tables.csv' on disk does not list that file by this path, or cannot be read.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)
})

test_that("a stop for a file that stays names no table with an empty id (B-588)", {
  # The reader did not read `data/b.csv`, whose row has no `table_id`. The
  # caller keeps that row and gives the file to a new table `z` with data.
  made <- row_safety_new_table_b()
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(made$root)))
  expect_named(package$resources, "a")
  package$tables <- package$tables[c(1, 2, 1), ]
  package$tables$table_id[3] <- "z"
  package$tables$file_name[3] <- "data/b.csv"
  package$dictionary <- package$dictionary[c(1, 1), ]
  package$dictionary$table_id[2] <- "z"
  package$resources$z <- data.frame(n = 99)
  before <- row_safety_bytes(made$root)
  # One message for each case: the file stays because of that row.
  kept <- "Table \"z\" would be written to 'data/b.csv', and this call keeps that file as it is, because a row of `table_meta` has no table_id."
  repair <- "Give that row a table_id, or take it out of `table_meta`. Or give table \"z\" another file_name under 'data/'."
  error <- expect_error(suppressWarnings(suppressMessages(row_safety_rewrite(package, made$root))))
  said <- row_safety_one_line(conditionMessage(error))
  expect_no_match(said, "table \"\"", fixed = TRUE)
  expect_match(said, kept, fixed = TRUE)
  expect_match(said, repair, fixed = TRUE)
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(made$root), before)

  # The row with no `table_id` lists no file now. The file of the row with
  # none on disk stays too, and no row of `table_meta` lists it.
  package$tables$file_name[2] <- NA
  error <- expect_error(suppressWarnings(suppressMessages(row_safety_rewrite(package, made$root))))
  said <- row_safety_one_line(conditionMessage(error))
  expect_no_match(said, "table \"\"", fixed = TRUE)
  expect_match(said, kept, fixed = TRUE)
  expect_match(said, repair, fixed = TRUE)
  expect_identical(row_safety_bytes(made$root), before)

  # The reader takes `datapackage.json`, which names the file, so it holds the
  # rows. The `tables.csv` that it does not ask keeps the file for no table.
  other <- row_safety_new_table_b()
  unlink(file.path(other$root, "metadata", "column_dictionary.csv"))
  held <- suppressWarnings(suppressMessages(read_salmon_datapackage(other$root)))
  expect_identical(held$resources$b$n, 2)
  error <- expect_error(suppressWarnings(suppressMessages(row_safety_rewrite(package, other$root))))
  said <- row_safety_one_line(conditionMessage(error))
  expect_no_match(said, "did not read", fixed = TRUE)
  expect_match(said, kept, fixed = TRUE)
  expect_match(said, repair, fixed = TRUE)

  # With the row taken out, the caller names the file, and it is replaced.
  package$tables <- package$tables[c(1, 3), ]
  expect_no_error(suppressWarnings(suppressMessages(row_safety_rewrite(package, made$root))))
  expect_identical(readLines(file.path(made$root, "data", "b.csv")), c("n", "99"))
})

# A package of the tables `a`, `b` and `c`, with one row each. `from` in its
# `tables.csv` becomes `to`, as bytes.
row_safety_three_tables <- function(from = NULL, to = NULL, env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(a = data.frame(n = 1), b = data.frame(n = 2), c = data.frame(n = 3)),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  if (!is.null(from)) {
    row_safety_edit_bytes(root, "metadata/tables.csv", from, to)
  }
  root
}

# The tables of a good package: `a` as it is, and with `file_name`, a new
# table `z` of other rows with that `file_name`.
row_safety_fresh_tables <- function(file_name = NULL, env = parent.frame()) {
  good <- suppressMessages(read_salmon_datapackage(row_safety_package(env = env)))
  good$tables <- good$tables[1, ]
  good$resources <- good$resources["a"]
  good$dictionary <- good$dictionary[good$dictionary$table_id == "a", ]
  if (!is.null(file_name)) {
    good$tables <- good$tables[c(1, 1), ]
    good$tables$table_id[2] <- "z"
    good$tables$file_name[2] <- file_name
    good$dictionary <- good$dictionary[c(1, 1), ]
    good$dictionary$table_id[2] <- "z"
    good$resources$z <- data.frame(n = 99)
  }
  good
}

test_that("a table_id in tables.csv that is not UTF-8 does not turn the rules off (B-588)", {
  # Three tables. The row of `b` has no id, and the id of `c` has a byte that
  # is not UTF-8. The reader stops for that `tables.csv`, so no file that it
  # lists was read. The writer took the file for one that it could not
  # read at all: `prune = TRUE` deleted both files and said nothing.
  bad_id <- function(env = parent.frame()) {
    root <- row_safety_three_tables("d,b,data/b.csv", "d,,data/b.csv", env = env)
    row_safety_edit_bytes(
      root, "metadata/tables.csv", "d,c,data/c.csv",
      c(charToRaw("d,"), row_safety_bad_bytes(), charToRaw(",data/c.csv"))
    )
  }
  root <- bad_id()
  expect_error(suppressMessages(read_salmon_datapackage(root)), class = "metasalmon_invalid_utf8")
  expect_identical(
    .ms_previous_tables(root),
    stats::setNames(c("data/a.csv", "data/b.csv", "data/c.csv"), c("", "", ""))
  )
  good <- row_safety_fresh_tables()

  before <- row_safety_bytes(root)
  said <- row_safety_prune_stop(good, root)
  expect_match(
    row_safety_one_line(said),
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has text that is not UTF-8: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)

  # The same first line where the reader takes `datapackage.json`, because a
  # metadata CSV is missing. The rows of that `tables.csv` have ids, and the
  # stop said "in a row with no table_id".
  other <- row_safety_three_tables()
  row_safety_edit_bytes(
    other, "metadata/tables.csv", "d,c,data/c.csv",
    c(charToRaw("d,"), row_safety_bad_bytes(), charToRaw(",data/c.csv"))
  )
  unlink(file.path(other, "metadata", "column_dictionary.csv"))
  writeLines("{", file.path(other, "datapackage.json"))
  said <- row_safety_one_line(row_safety_prune_stop(good, other))
  expect_match(
    said,
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has text that is not UTF-8: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_match(said, "takes the tables of this package from 'datapackage.json', because a metadata CSV is missing.", fixed = TRUE)

  # `prune = FALSE` leaves both files, and names them. It repairs `tables.csv`.
  said <- capture_messages(row_safety_rewrite(good, root))
  expect_match(
    row_safety_one_line(said),
    "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")])
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a")

  # A call that writes both files at paths that the caller gave is not stopped.
  root <- bad_id()
  all_three <- suppressMessages(read_salmon_datapackage(row_safety_package()))
  all_three$tables <- all_three$tables[c(1, 2, 2), ]
  all_three$tables$table_id[3] <- "c"
  all_three$tables$file_name[3] <- "data/c.csv"
  all_three$resources$c <- data.frame(n = 3)
  all_three$dictionary <- all_three$dictionary[c(1, 2, 2), ]
  all_three$dictionary$table_id[3] <- "c"
  expect_identical(row_safety_prune_stop(all_three, root), "no stop")
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, c("a", "b", "c"))
})

test_that("no file of a tables.csv that is not UTF-8 counts as read (B-588)", {
  # The reader stops for the whole file, so it read the file of no row: not
  # that of `b` either, whose row has a good id. The text that is not UTF-8
  # is the id of `c`, or its description.
  not_utf8 <- list(
    "table_id" = list(
      from = "d,c,data/c.csv",
      to = c(charToRaw("d,c"), as.raw(0xE8), charToRaw(",data/c.csv"))
    ),
    "description" = list(
      from = "d,c,data/c.csv,c,",
      to = c(charToRaw("d,c,data/c.csv,c,"), row_safety_bad_bytes())
    )
  )
  listed_not_read <- "The 'tables.csv' on disk lists that file, and it has text that is not UTF-8. `read_salmon_datapackage()` stops for such a 'tables.csv', so it reads no file that it lists."
  for (case in names(not_utf8)) {
    damaged <- function(env = parent.frame()) {
      row_safety_three_tables(not_utf8[[case]]$from, not_utf8[[case]]$to, env = env)
    }
    root <- damaged()
    expect_error(suppressMessages(read_salmon_datapackage(root)), class = "metasalmon_invalid_utf8")
    expect_named(.ms_previous_tables(root), c("", "", ""), info = case)
    expect_identical(.ms_previous_tables(root, held = TRUE), character(), info = case)

    # A new table at a path that the writer chose, over the file of the row
    # with a good id and over that of the other row. Both were replaced.
    before <- row_safety_bytes(root)
    for (file_name in c("b.csv", "c.csv", NA)) {
      fresh <- row_safety_fresh_tables(file_name)
      if (is.na(file_name)) {
        fresh$tables$table_id[2] <- "c"
        fresh$dictionary$table_id[2] <- "c"
        names(fresh$resources)[2] <- "c"
      }
      error <- expect_error(suppressMessages(row_safety_rewrite(fresh, root)), info = paste(case, file_name))
      said <- row_safety_one_line(conditionMessage(error))
      expect_match(said, "would replace a file that is there", fixed = TRUE, info = paste(case, file_name))
      expect_match(said, listed_not_read, fixed = TRUE, info = paste(case, file_name))
      expect_match(said, "No file was changed.", fixed = TRUE, info = paste(case, file_name))
      expect_identical(row_safety_bytes(root), before, info = paste(case, file_name))
    }

    # A write of table `a` only keeps both other files, and names them. With
    # a good `tables.csv`, `prune = FALSE` removes a file that is no longer
    # listed, because the reader gave its rows.
    said <- capture_messages(row_safety_rewrite(row_safety_fresh_tables(), root))
    expect_match(
      row_safety_one_line(said),
      "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.",
      fixed = TRUE, info = case
    )
    expect_no_match(row_safety_one_line(said), "Removed data resource", info = case)
    expect_identical(
      row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")],
      info = case
    )
    expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a", info = case)

    # `prune = TRUE` stops, and a file at a path that the caller gave is
    # replaced as asked.
    root <- damaged()
    before <- row_safety_bytes(root)
    expect_match(
      row_safety_prune_stop(row_safety_fresh_tables(), root),
      "would delete 2 data files that", info = case
    )
    expect_identical(row_safety_bytes(root), before, info = case)
    suppressMessages(row_safety_rewrite(row_safety_fresh_tables("data/c.csv"), root))
    expect_identical(readLines(file.path(root, "data", "c.csv")), c("n", "99"), info = case)
    expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "2"), info = case)
  }
})

test_that("a file_name in tables.csv that is not UTF-8 does not stop the rewrite that repairs it (B-588)", {
  skip_on_os("windows") # A file name there is text, so no file has such a name.
  skip_on_os("mac") # APFS refuses a file name that is not UTF-8.
  # The file is there under that name. Each write stopped with `input string 3
  # is invalid`, so a rewrite from good tables could not repair the package.
  bad_name <- c(charToRaw("data/c"), as.raw(0xE8), charToRaw(".csv"))
  damaged <- function(env = parent.frame()) {
    root <- row_safety_three_tables("d,c,data/c.csv", c(charToRaw("d,c,"), bad_name), env = env)
    stopifnot(file.rename(file.path(root, "data", "c.csv"), file.path(root, rawToChar(bad_name))))
    root
  }
  root <- damaged()
  expect_error(suppressMessages(read_salmon_datapackage(root)), class = "metasalmon_invalid_utf8")
  # `prune = TRUE` would delete the file, and nobody read it.
  before <- list.files(file.path(root, "data"))
  said <- row_safety_prune_stop(row_safety_fresh_tables(), root)
  expect_match(
    row_safety_one_line(said),
    "`prune = TRUE` would delete 1 data file that 'tables.csv' on disk lists with a file_name that is not UTF-8: \"data/c<e8>.csv\".",
    fixed = TRUE
  )
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(list.files(file.path(root, "data")), before)
  expect_identical(readLines(file.path(root, "data", "a.csv")), c("n", "1"))

  # `prune = FALSE` repairs `tables.csv`, and the file stays.
  expect_no_error(suppressMessages(row_safety_rewrite(row_safety_fresh_tables(), root)))
  expect_identical(list.files(file.path(root, "data")), before)
  expect_identical(readLines(file.path(root, rawToChar(bad_name))), c("n", "3"))
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a")

  # Where no file has that name, nothing can be lost, and no call stops.
  root <- row_safety_three_tables("d,c,data/c.csv", c(charToRaw("d,c,"), bad_name))
  expect_identical(.ms_previous_files_not_utf8(root), character())
  unlink(file.path(root, "data", c("b.csv", "c.csv")))
  expect_identical(row_safety_prune_stop(row_safety_fresh_tables(), root), "no stop")
})

test_that("the writer does not choose the path of a data file that is not UTF-8 (B-588, B-633)", {
  # The reader stops for such a data file, so the call has the rows of no
  # file. A new table with a bare name was written over it.
  root <- row_safety_three_tables()
  writeBin(c(charToRaw("n\n"), row_safety_bad_bytes(), charToRaw("\n")), file.path(root, "data", "c.csv"))
  expect_error(suppressMessages(read_salmon_datapackage(root)), class = "metasalmon_invalid_utf8")
  before <- row_safety_bytes(root)
  error <- expect_error(suppressMessages(row_safety_rewrite(row_safety_fresh_tables("c.csv"), root)))
  said <- row_safety_one_line(conditionMessage(error))
  expect_match(said, "Table \"z\" would be written to 'data/c.csv', and that would replace a file that is there.", fixed = TRUE)
  expect_match(said, "The file there has text that is not UTF-8, so `read_salmon_datapackage()` stops for it.", fixed = TRUE)
  expect_match(said, "No file was changed.", fixed = TRUE)
  expect_identical(row_safety_bytes(root), before)
  # The file is replaced at a path that the caller gave. The file of a table
  # whose rows the reader holds is replaced as before.
  suppressMessages(row_safety_rewrite(row_safety_fresh_tables("data/c.csv"), root))
  expect_identical(readLines(file.path(root, "data", "c.csv")), c("n", "99"))
  root <- row_safety_three_tables()
  suppressMessages(row_safety_rewrite(row_safety_fresh_tables("b.csv"), root))
  expect_identical(readLines(file.path(root, "data", "b.csv")), c("n", "99"))
})

test_that("data that is not UTF-8 stops the writer before a file is changed (B-633)", {
  bad <- rawToChar(row_safety_bad_bytes())
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  before <- row_safety_bytes(root)
  cases <- list(
    # A column of text, and a factor, which becomes a categorical column.
    "attribute column" = list(
      change = function(table) {
        table$site <- c("A", bad)[seq_len(nrow(table)) %% 2L + 1L]
        table
      },
      where = "Column site, row 1, has \"Rivi<e8>re\"."
    ),
    "categorical column" = list(
      change = function(table) {
        table$site <- factor(rep(bad, nrow(table)))
        table
      },
      where = "Column site, row 1, has \"Rivi<e8>re\"."
    ),
    "column name" = list(
      change = function(table) {
        table[[bad]] <- "A"
        table
      },
      where = "The name of column 2 is \"Rivi<e8>re\"."
    ),
    # Bytes that `iconv()` lets pass and that are not UTF-8: a code above
    # U+10FFFF. The message was `invalid multibyte string, element 1`.
    "bytes that iconv() lets pass" = list(
      change = function(table) {
        table$site <- rawToChar(as.raw(c(0x61, 0xF4, 0x90, 0x80, 0x80)))
        table
      },
      where = "Column site, row 1, has \"a<f4><90><80><80>\"."
    ),
    # A long cell is shown from 40 characters before the byte.
    "long cell" = list(
      change = function(table) {
        table$site <- rawToChar(row_safety_long_cell())
        table
      },
      where = "Column site, row 1, has \" was high and turbid, so the crew couldn<92>t see the far side.\"."
    )
  )
  for (case in names(cases)) {
    changed <- package
    changed$resources$b <- cases[[case]]$change(changed$resources$b)
    for (target in c(root, file.path(dirname(root), "new"))) {
      error <- expect_error(
        suppressMessages(row_safety_rewrite(changed, target)),
        class = "metasalmon_invalid_utf8"
      )
      said <- row_safety_one_line(conditionMessage(error))
      expect_match(said, "Table \"b\" in `resources` has text that is not valid UTF-8", fixed = TRUE, info = case)
      expect_match(said, cases[[case]]$where, fixed = TRUE, info = case)
      expect_match(said, "No file was changed.", fixed = TRUE, info = case)
    }
    expect_identical(row_safety_bytes(root), before, info = case)
    expect_false(dir.exists(file.path(dirname(root), "new")), info = case)

    # `create_sdp()` stops too, before it infers anything, for a list of
    # tables and for one table.
    testthat::local_mocked_bindings(
      infer_salmon_datapackage_artifacts = function(...) stop("the inference ran")
    )
    new <- file.path(dirname(root), "created")
    table <- cases[[case]]$change(data.frame(n = 1:2))
    error <- expect_error(
      suppressMessages(create_sdp(list(catch = table), path = new, seed_semantics = FALSE)),
      class = "metasalmon_invalid_utf8"
    )
    expect_match(conditionMessage(error), "Table \"catch\" in `resources`", fixed = TRUE, info = case)
    error <- expect_error(
      suppressMessages(create_sdp(table, path = new, table_id = "one", seed_semantics = FALSE)),
      class = "metasalmon_invalid_utf8"
    )
    expect_match(conditionMessage(error), "Table \"one\" in `resources`", fixed = TRUE, info = case)
    expect_match(row_safety_one_line(conditionMessage(error)), cases[[case]]$where, fixed = TRUE, info = case)
    expect_false(dir.exists(new), info = case)
  }

  # The first table with such text is named, and a value with a missing value
  # before it has its own row.
  changed <- package
  changed$resources$b$site <- c(NA_character_)
  changed$resources$b <- rbind(changed$resources$b, changed$resources$b)
  changed$resources$b$site[2] <- bad
  error <- expect_error(
    suppressMessages(row_safety_rewrite(changed, root)),
    class = "metasalmon_invalid_utf8"
  )
  expect_match(conditionMessage(error), "Column site, row 2, has", fixed = TRUE)

  # A table of data that is the table of no row is skipped, as before, and
  # its text does not stop the call.
  changed <- package
  changed$resources$other <- data.frame(site = bad)
  said <- capture_warnings(suppressMessages(row_safety_rewrite(changed, root)))
  expect_match(said, "No table metadata found for resource", all = FALSE)
  expect_identical(row_safety_bytes(root), before)
})

test_that("text that is not UTF-8 is found in a session with the C locale (B-633)", {
  # `Rscript` under cron has this locale. `enc2utf8()` there writes the byte
  # as the four characters `<e8>`, which are valid, so the check saw nothing
  # and the data file got those characters.
  skip_on_os("windows") # The C locale there has a code page with each byte.
  bad <- rawToChar(row_safety_bad_bytes())
  latin1 <- iconv("Rivi\u00e8re", "UTF-8", "latin1")
  withr::local_locale(c(LC_CTYPE = "C"))
  skip_if(isTRUE(l10n_info()[["UTF-8"]]), "The C locale of this system is UTF-8.")
  expect_true(validUTF8(enc2utf8(bad)))
  expect_identical(
    .ms_not_utf8(c(bad, "plain", NA, latin1, "Rivi\u00e8re")),
    c(TRUE, FALSE, FALSE, FALSE, FALSE)
  )
  expect_identical(.ms_first_invalid_utf8(data.frame(n = c("ok", bad)))$row, 2L)
  root <- file.path(withr::local_tempdir(), "package")
  for (make in list(
    function(table) create_sdp(list(catch = table), path = root, seed_semantics = FALSE),
    function(table) create_sdp(table, path = root, table_id = "catch", seed_semantics = FALSE)
  )) {
    error <- expect_error(
      suppressMessages(suppressWarnings(make(data.frame(n = 1:2, site = c("A", bad))))),
      class = "metasalmon_invalid_utf8"
    )
    expect_match(
      row_safety_one_line(conditionMessage(error)),
      "Column site, row 2, has \"Rivi<e8>re\".",
      fixed = TRUE
    )
    expect_false(dir.exists(root))
  }
})

test_that("data that R marks as latin1 is written as UTF-8 (B-633)", {
  latin1 <- iconv("Rivi\u00e8re", "UTF-8", "latin1")
  expect_identical(Encoding(latin1), "latin1")
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$resources$b$site <- latin1
  package$resources$b$kind <- factor(latin1)
  package$resources$b[[latin1]] <- "A"
  expect_no_error(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(
    readBin(file.path(root, "data", "b.csv"), "raw", 100L),
    charToRaw(enc2utf8("n,site,kind,Rivi\u00e8re\n2,Rivi\u00e8re,Rivi\u00e8re,A\n"))
  )
  again <- expect_no_error(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(again$resources$b$site, "Rivi\u00e8re")
  expect_identical(names(again$resources$b)[4], "Rivi\u00e8re")
})

test_that("a data file that is not UTF-8 stops the reader and the validator, and the cell is named (B-633)", {
  bad <- row_safety_bad_bytes()
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(sites = data.frame(site = c("A", "B"), kind = factor(c("x", "y")), count = c(1.5, 2))),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  file <- file.path(root, "data", "sites.csv")
  good <- readBin(file, "raw", file.size(file))
  expect_identical(good, charToRaw("site,kind,count\nA,x,1.5\nB,y,2\n"))
  text <- function(...) do.call(c, lapply(list(...), function(x) if (is.raw(x)) x else charToRaw(x)))
  cases <- list(
    # A column of text with no code list.
    "attribute column" = list(
      bytes = text("site,kind,count\nA,x,1.5\n", bad, ",y,2\n"),
      where = "Column site, row 2 below the header, has \"Rivi<e8>re\"."
    ),
    # A column with a code list.
    "categorical column" = list(
      bytes = text("site,kind,count\nA,", bad, ",1.5\nB,y,2\n"),
      where = "Column kind, row 1 below the header, has \"Rivi<e8>re\"."
    ),
    # A column of numbers: the cell is no number, and that is not the report.
    "number column" = list(
      bytes = text("site,kind,count\nA,x,1.5\nB,y,", bad, "\n"),
      where = "Column count, row 2 below the header, has \"Rivi<e8>re\"."
    ),
    "column name" = list(
      bytes = text("site,", bad, ",count\nA,x,1.5\nB,y,2\n"),
      where = "The name of column 2 is \"Rivi<e8>re\"."
    ),
    # readr cannot repair a name that is there twice and is not UTF-8.
    "column name that is there twice" = list(
      bytes = text(bad, ",", bad, ",count\nA,x,1.5\nB,y,2\n"),
      where = "The name of column 1 is \"Rivi<e8>re\"."
    ),
    # Bytes that `iconv()` lets pass and that are not UTF-8. The message was
    # `invalid multibyte string, element 1`.
    "bytes that iconv() lets pass" = list(
      bytes = text("site,kind,count\nA,x,1.5\n", as.raw(c(0x61, 0xF4, 0x90, 0x80, 0x80)), ",y,2\n"),
      where = "Column site, row 2 below the header, has \"a<f4><90><80><80>\"."
    ),
    # A long cell is shown from 40 characters before the byte, as
    # metasalmonpy shows it. The first 80 characters do not have the byte.
    "long cell" = list(
      bytes = text("site,kind,count\n\"", row_safety_long_cell(), "\",x,1.5\nB,y,2\n"),
      where = "Column site, row 1 below the header, has \" was high and turbid, so the crew couldn<92>t see the far side.\"."
    )
  )
  for (case in names(cases)) {
    writeBin(cases[[case]]$bytes, file)
    for (stopped in list(read_salmon_datapackage, validate_salmon_datapackage)) {
      error <- expect_error(
        suppressMessages(suppressWarnings(stopped(root))),
        class = "metasalmon_invalid_utf8"
      )
      said <- row_safety_one_line(conditionMessage(error))
      expect_match(said, "data/sites.csv' has text that is not valid UTF-8, so it cannot be read.", fixed = TRUE, info = case)
      expect_match(said, cases[[case]]$where, fixed = TRUE, info = case)
    }
  }

  # A last line with no line end and too few cells is a row (B-649), so the
  # byte is in a cell.
  writeBin(text(good, bad), file)
  for (stopped in list(read_salmon_datapackage, validate_salmon_datapackage)) {
    error <- expect_error(
      suppressMessages(suppressWarnings(stopped(root))),
      class = "metasalmon_invalid_utf8"
    )
    expect_match(
      row_safety_one_line(conditionMessage(error)),
      "Column site, row 3 below the header, has \"Rivi<e8>re\".",
      fixed = TRUE
    )
  }

  # A byte after a NUL byte: readr leaves out the text of a cell after a NUL
  # byte, so no cell had the byte. The reader now stops for the NUL byte
  # itself (B-651).
  writeBin(text("site,kind,count\nA,x,1.5\nB", as.raw(0x00), bad, ",y,2\n"), file)
  for (stopped in list(read_salmon_datapackage, validate_salmon_datapackage)) {
    error <- expect_error(
      suppressMessages(suppressWarnings(stopped(root))),
      class = "metasalmon_damaged_csv"
    )
    said <- row_safety_one_line(conditionMessage(error))
    expect_match(said, "data/sites.csv' has a NUL byte, so it cannot be read", fixed = TRUE)
    expect_match(said, "Line 3 of the file has the first NUL byte.", fixed = TRUE)
  }
  # A byte in no cell is still found: in a cell with no column, where a
  # reader leaves such a cell out. The file is named, and no cell.
  writeBin(text("site,kind,count\nA,x,1.5\nB,y,2,", bad, "\n"), file)
  error <- expect_error(
    suppressWarnings(.ms_read_csv(file, valid_utf8 = TRUE, damage = "leave_out_extra")),
    class = "metasalmon_invalid_utf8"
  )
  said <- row_safety_one_line(conditionMessage(error))
  expect_match(said, "data/sites.csv' has bytes that are not valid UTF-8, so it cannot be read.", fixed = TRUE)
  expect_match(said, "No cell of the table holds them. They are in a part of the file that the reader leaves out, such as a cell with no column.", fixed = TRUE)

  # A file that readr unpacks first is tested by its cells.
  connection <- gzfile(file, "wb")
  writeBin(cases[["attribute column"]]$bytes, connection)
  close(connection)
  error <- expect_error(
    suppressMessages(suppressWarnings(read_salmon_datapackage(root))),
    class = "metasalmon_invalid_utf8"
  )
  expect_match(conditionMessage(error), "Column site, row 2 below the header", fixed = TRUE)

  # Text that is UTF-8 is read as before: with an accent, and with a byte
  # order mark.
  accent <- text("site,kind,count\nRivi", as.raw(c(0xC3, 0xA8)), "re,x,1.5\nB,y,2\n")
  writeBin(accent, file)
  expect_identical(
    suppressMessages(read_salmon_datapackage(root))$resources$sites$site, c("Rivi\u00e8re", "B")
  )
  writeBin(c(as.raw(c(0xEF, 0xBB, 0xBF)), accent), file)
  expect_identical(
    suppressMessages(read_salmon_datapackage(root))$resources$sites$site, c("Rivi\u00e8re", "B")
  )
})

# A package of the table `sites`, with three columns and two rows, and of the
# table `other`.
row_safety_sites_package <- function(env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(
      other = data.frame(n = 1),
      sites = data.frame(site = c("A", "B"), kind = c("x", "y"), count = c(1.5, 2))
    ),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  root
}

# The bytes of the file without its last line end, and without the cells of
# its last line after the first `cells`.
row_safety_cut_last_line <- function(file, cells) {
  lines <- readLines(file)
  last <- strsplit(lines[[length(lines)]], ",", fixed = TRUE)[[1]]
  stopifnot(length(last) > cells)
  lines[[length(lines)]] <- paste(last[seq_len(cells)], collapse = ",")
  writeBin(charToRaw(paste(lines, collapse = "\n")), file)
  file
}

test_that("the last row of a data file with no line end and too few cells is read (B-649)", {
  root <- row_safety_sites_package()
  file <- file.path(root, "data", "sites.csv")
  expect_identical(
    readBin(file, "raw", file.size(file)), charToRaw("site,kind,count\nA,x,1.5\nB,y,2\n")
  )
  read_sites <- function(text) {
    writeBin(charToRaw(text), file)
    said <- capture_warnings(package <- suppressMessages(read_salmon_datapackage(root)))
    list(rows = as.data.frame(package$resources$sites), warnings = length(said))
  }
  rows <- function(site, kind, count) data.frame(site = site, kind = kind, count = count)
  # readr left out each of these last lines, with no warning. The cells that
  # are not there are missing values.
  cases <- list(
    "more rows" = list(
      text = "site,kind,count\nA,x,1.5\nB,y",
      rows = rows(c("A", "B"), c("x", "y"), c(1.5, NA))
    ),
    "one row" = list(
      text = "site,kind,count\nB",
      rows = rows("B", NA_character_, NA_real_)
    ),
    "Windows line ends" = list(
      text = "site,kind,count\r\nA,x,1.5\r\nB,y",
      rows = rows(c("A", "B"), c("x", "y"), c(1.5, NA))
    ),
    "a carriage return and no line feed at the end" = list(
      text = "site,kind,count\r\nA,x,1.5\r\nB,y\r",
      rows = rows(c("A", "B"), c("x", "y"), c(1.5, NA))
    ),
    "a cell in quotes" = list(
      text = "site,kind,count\nA,x,1.5\nB,\"y\"",
      rows = rows(c("A", "B"), c("x", "y"), c(1.5, NA))
    )
  )
  for (case in names(cases)) {
    found <- read_sites(cases[[case]]$text)
    expect_identical(found$rows, cases[[case]]$rows, info = case)
    # The same rows and the same warning as for the file with a line end.
    with_end <- read_sites(paste0(cases[[case]]$text, "\n"))
    expect_identical(found, with_end, info = case)
    expect_identical(found$warnings, 1L, info = case)
  }

  # A file whose last line has all its cells is read as before, with no
  # warning, and so is a file with a line end.
  whole <- rows(c("A", "B"), c("x", "y"), c(1.5, 2))
  for (text in c(
    "site,kind,count\nA,x,1.5\nB,y,2", "site,kind,count\nA,x,1.5\nB,y,2\n",
    "site,kind,count\r\nA,x,1.5\r\nB,y,2", "site,kind,count\r\nA,x,1.5\r\nB,y,2\r\n"
  )) {
    expect_identical(read_sites(text), list(rows = whole, warnings = 0L), info = text)
  }
  # A file with carriage returns and no line feed: its last line is a row,
  # as before where it has all its cells, and now where it has too few. A
  # line feed after such a file made readr leave the last line out.
  short <- rows(c("A", "B"), c("x", "y"), c(1.5, NA))
  expect_identical(read_sites("site,kind,count\rA,x,1.5\rB,y,2"), list(rows = whole, warnings = 0L))
  expect_identical(read_sites("site,kind,count\rA,x,1.5\rB,y,2\r"), list(rows = whole, warnings = 0L))
  expect_identical(read_sites("site,kind,count\rA,x,1.5\rB,y"), list(rows = short, warnings = 1L))
  expect_identical(read_sites("site,kind,count\rA,x,1.5\rB,y\r"), list(rows = short, warnings = 1L))
  # A line feed in a quoted cell of such a file is no line end of the file.
  # The last line is a row, as before where it has all its cells: a line
  # feed after the file made readr leave it out, with no warning.
  in_cell <- function(count) rows(c("A", "B"), c("first\nsecond", "y"), count)
  expect_identical(
    read_sites("site,kind,count\rA,\"first\nsecond\",1.5\rB,y,2"),
    list(rows = in_cell(c(1.5, 2)), warnings = 0L)
  )
  expect_identical(
    read_sites("site,kind,count\rA,\"first\nsecond\",1.5\rB,y"),
    list(rows = in_cell(c(1.5, NA)), warnings = 1L)
  )
  # Also where the line feed is in the header, before each line end.
  header <- withr::local_tempfile(fileext = ".csv")
  writeBin(charToRaw("\"a\nb\",c\r1,2\r3,4"), header)
  expect_identical(.ms_read_resource_csv(header, NULL)$c, c("2", "4"))
  # A quote that is open at the end of the file, and a last line with too
  # many cells, now stop the reader (B-651): `test-damaged-csv.R`.
  # A quote character in the middle of a cell is text, and opens no quote.
  pipe <- function(count) rows(c("A", "B"), c("5\" pipe", "y"), count)
  expect_identical(
    read_sites("site,kind,count\nA,5\" pipe,1.5\nB,y"),
    list(rows = pipe(c(1.5, NA)), warnings = 1L)
  )
  # A header with names in quotes, as `utils::write.csv()` makes it: the
  # short last line is a row, in the reader of one file and in the package.
  as_written <- withr::local_tempfile(fileext = ".csv")
  utils::write.csv(whole, as_written, row.names = FALSE)
  expect_identical(readLines(as_written)[[1]], "\"site\",\"kind\",\"count\"")
  header <- paste0(readLines(as_written)[[1]], "\n")
  writeBin(charToRaw(paste0(header, "\"A\",\"x\",1.5\n\"B\",\"y\"")), as_written)
  expect_identical(
    as.data.frame(suppressWarnings(.ms_read_resource_csv(as_written, NULL))),
    rows(c("A", "B"), c("x", "y"), c("1.5", NA))
  )
  expect_identical(
    read_sites(paste0(header, "\"A\",\"x\",1.5\n\"B\",\"y\"")),
    list(rows = short, warnings = 1L)
  )
  expect_identical(read_sites("site,\"kind\",count\nB")$rows, rows("B", NA_character_, NA_real_))
  # A quote in the middle of a name is text of the name, and the short last
  # line below such a header is a row too (B-663). The dictionary has no
  # column of that name, so its values are text.
  expect_identical(
    read_sites("site,ki\"nd,count\nA,x,1.5\nB,y"),
    list(
      rows = data.frame(site = c("A", "B"), `ki"nd` = c("x", "y"), count = c(1.5, NA), check.names = FALSE),
      warnings = 1L
    )
  )
  expect_identical(read_sites("site,kind,count")$rows, whole[0, ])
  expect_identical(read_sites("site,kind,count\nA,x,1.5\nB,y,")$rows$count, c(1.5, NA))

  # A read and a rewrite keeps the row.
  writeBin(charToRaw("site,kind,count\nA,x,1.5\nB,y"), file)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  suppressWarnings(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(readLines(file), c("site,kind,count", "A,x,1.5", "B,y,"))
  again <- suppressMessages(read_salmon_datapackage(root))
  expect_identical(again$resources$sites, package$resources$sites)
})

test_that("a file with one column and no line end has the same rows (B-649)", {
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings(create_sdp(
    list(sites = data.frame(site = c("A", "B"))),
    path = root, dataset_id = "d", seed_semantics = FALSE
  )))
  file <- file.path(root, "data", "sites.csv")
  # The line end that the reader adds for itself adds no row and takes none:
  # an empty line is a row in such a file (B-540).
  cases <- list(
    "site\nA\nB" = c("A", "B"),
    "site\nA\n\nB" = c("A", NA, "B"),
    "site\nA\nB\n" = c("A", "B"),
    "site\nA\nB\n\n" = c("A", "B", NA),
    "site\nA\n " = c("A", NA),
    "site\r\nA\r\nB" = c("A", "B"),
    "site\r\nA\r\nB\r" = c("A", "B"),
    "site\rA\rB" = c("A", "B"),
    "site\rA\rB\r" = c("A", "B"),
    "site" = character()
  )
  for (text in names(cases)) {
    writeBin(charToRaw(text), file)
    package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
    expect_identical(package$resources$sites$site, cases[[text]], info = text)
    expect_identical(
      nrow(.ms_eml_read_raw_csv_tokens(file, "sites")), length(cases[[text]]),
      info = text
    )
  }
})

test_that("the last row of a metadata CSV with no line end and too few cells is read (B-649)", {
  # `tables.csv`: the row of table `sites` ends after its `file_name`. The
  # reader did not have the row, so it did not read the table.
  root <- row_safety_sites_package()
  whole <- suppressMessages(read_salmon_datapackage(root))
  expect_identical(whole$tables$table_id, c("other", "sites"))
  tables <- row_safety_cut_last_line(file.path(root, "metadata", "tables.csv"), 3L)
  expect_identical(utils::tail(readLines(tables, warn = FALSE), 1L), "d,sites,data/sites.csv")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("other", "sites"))
  expect_identical(package$tables$table_id, c("other", "sites"))
  expect_identical(package$tables$file_name, c("data/other.csv", "data/sites.csv"))
  expect_identical(package$resources$sites, whole$resources$sites)
  # A read and a rewrite keeps the row, and the file of its table.
  suppressWarnings(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(list.files(file.path(root, "data")), c("other.csv", "sites.csv"))
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, c("other", "sites"))

  # With Windows line ends too.
  root <- row_safety_sites_package()
  tables <- file.path(root, "metadata", "tables.csv")
  lines <- readLines(row_safety_cut_last_line(tables, 3L), warn = FALSE)
  writeBin(charToRaw(paste(lines, collapse = "\r\n")), tables)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("other", "sites"))

  # A `tables.csv` with carriage returns and no line feed, whose last line
  # has all its cells and no line end: the table is read, as before, and a
  # rewrite keeps its row and its file.
  root <- row_safety_sites_package()
  tables <- file.path(root, "metadata", "tables.csv")
  writeBin(charToRaw(paste(readLines(tables), collapse = "\r")), tables)
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("other", "sites"))
  suppressWarnings(suppressMessages(row_safety_rewrite(package, root)))
  expect_identical(list.files(file.path(root, "data")), c("other.csv", "sites.csv"))
  expect_identical(suppressMessages(read_salmon_datapackage(root))$tables$table_id, c("other", "sites"))
  # With too few cells in that line too.
  writeBin(charToRaw(paste(readLines(row_safety_cut_last_line(tables, 3L), warn = FALSE), collapse = "\r")), tables)
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, c("other", "sites"))

  # The same `tables.csv` with a line feed in a quoted cell of its first
  # row. The line feed is no line end of the file, so the last table is
  # read, as before, and a rewrite with `prune = TRUE` keeps its file.
  root <- row_safety_sites_package()
  tables <- file.path(root, "metadata", "tables.csv")
  lines <- sub(",Other,", ",\"first line\nsecond line\",", readLines(tables), fixed = TRUE)
  writeBin(charToRaw(paste(lines, collapse = "\r")), tables)
  package <- expect_no_warning(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(package$tables$table_label, c("first line\nsecond line", "Sites"))
  expect_named(package$resources, c("other", "sites"))
  suppressWarnings(suppressMessages(row_safety_rewrite(package, root, prune = TRUE)))
  expect_identical(list.files(file.path(root, "data")), c("other.csv", "sites.csv"))

  # The other metadata CSVs: the last row is there, and the cells that the
  # line does not have are missing values.
  root <- row_safety_sites_package()
  for (name in c("dataset.csv", "column_dictionary.csv", "codes.csv")) {
    file <- file.path(root, "metadata", name)
    if (name == "codes.csv") {
      writeLines(c("dataset_id,table_id,column_name,code_value,code_label", "d,sites,kind,x,X"), file)
    }
    before <- .ms_read_metadata_csv(file)
    row_safety_cut_last_line(file, 3L)
    found <- suppressWarnings(.ms_read_metadata_csv(file))
    expect_identical(nrow(found), nrow(before), info = name)
    last <- nrow(before)
    expect_identical(found[seq_len(last - 1L), ], before[seq_len(last - 1L), ], info = name)
    expect_identical(found[last, 1:3], before[last, 1:3], info = name)
    expect_true(all(is.na(found[last, -(1:3)])), info = name)
  }
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_identical(nrow(package$dataset), 1L)
  expect_identical(nrow(package$dictionary), nrow(whole$dictionary))
  expect_identical(nrow(package$codes), 1L)
})

test_that("the EML export counts the last row of a file with no line end (B-649)", {
  file <- withr::local_tempfile(fileext = ".csv")
  # The number of rows as a text, or what the stop says.
  tokens <- function(text) {
    writeBin(charToRaw(text), file)
    tryCatch(
      paste(suppressWarnings(nrow(.ms_eml_read_raw_csv_tokens(file, "sites"))), "rows"),
      error = function(error) row_safety_one_line(conditionMessage(error))
    )
  }
  # A last line with all its cells is a row, with a line end and without.
  expect_identical(tokens("site,kind\nA,x\nB,y\n"), "2 rows")
  expect_identical(tokens("site,kind\nA,x\nB,y"), "2 rows")
  expect_identical(tokens("site,kind\rA,x\rB,y"), "2 rows")
  # A line with too few cells stops the export, as it did where the line had
  # a line end. With no line end, the export compared one row less.
  stopped <- tokens("site,kind\nA,x\nB\n")
  expect_match(stopped, "Could not audit the exact CSV tokens for EML table \"sites\".", fixed = TRUE)
  expect_match(stopped, "has 1 row with fewer cells than the header.", fixed = TRUE)
  expect_match(stopped, "The numbers of the rows, counted from the first row below the header: 2.", fixed = TRUE)
  expect_identical(tokens("site,kind\nA,x\nB"), stopped)
  expect_identical(tokens("site,kind\r\nA,x\r\nB"), stopped)
  # Blank cells after the last column stop the export too, as before: it
  # compares each cell of the file. The reader leaves such cells out.
  expect_identical(suppressWarnings(nrow(.ms_read_csv(file))), 2L)
  stopped <- tokens("site,kind\nA,x\nB,y,\n")
  expect_match(stopped, "Could not audit the exact CSV tokens for EML table \"sites\".", fixed = TRUE)
  expect_match(stopped, paste0("'", file, "' has a row with more cells than the header"), fixed = TRUE)
  expect_match(stopped, "Row 2 below the header has 3 cells, and the header has 2.", fixed = TRUE)
  # The stop says what made the cell.
  expect_match(stopped, "A comma at the end of a row makes a cell too. Where no value is after it, take it out.", fixed = TRUE)
  expect_identical(tokens("site,kind\nA,x\nB,y,"), stopped)
  expect_identical(tokens("site,kind\r\nA,x\r\nB,y,\r\n"), stopped)
  expect_identical(tokens("site,kind\rA,x\rB,y,\r"), stopped)
  expect_match(tokens("site,kind\nA,x,\nB,y,\n"), "Row 1 below the header has 3 cells, and the header has 2.", fixed = TRUE)
})

test_that("the KNB guard reads the last row of semantic_vocabulary.csv with no line end (B-649)", {
  # The review candidate is in the last line, which has no line end and no
  # `ontology` cell. The guard did not have the row, and let the IRI pass.
  root <- row_safety_sites_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,sites,data/sites.csv,", "d,sites,data/sites.csv,https://example.org/cand ")
  vocabulary <- file.path(root, "metadata", "semantic_vocabulary.csv")
  rows <- "iri,source,ontology\nhttps://example.org/ok,reviewed,smn\nhttps://example.org/cand,review candidate"
  for (text in c(paste0(rows, ",smn\n"), paste0(rows, ",smn"), rows, gsub("\n", "\r", paste0(rows, ",smn"), fixed = TRUE))) {
    writeBin(charToRaw(text), vocabulary)
    expect_error(
      suppressWarnings(.ms_knb_reject_review_candidate_annotations(root)),
      "review-candidate vocabulary IRIs: <https://example.org/cand>",
      fixed = TRUE, info = text
    )
  }
})

test_that("prune = FALSE removes only a data file whose rows the reader holds (B-652)", {
  stays <- function(file) {
    paste0(
      "1 data file stays on disk, and the new 'tables.csv' does not list it: '", file,
      "'. `read_salmon_datapackage()` does not give the rows of this file, so this call did not have them. ",
      "To read it, add a row with a table_id of its own and this file_name to 'tables.csv', then read the package again."
    )
  }
  # The rows of the tables that the reader gave, and nothing of the others.
  as_given <- function(package) {
    package <- row_safety_keep_rows(package, "with data")
    package$dictionary <- package$dictionary[package$dictionary$table_id %in% names(package$resources), ]
    package
  }

  # Two rows with the id `b`. The reader holds the rows of `data/b.csv`, and
  # those of `data/b1.csv` are replaced. The caller keeps one row for the id,
  # and the file of the other row was removed.
  root <- row_safety_package()
  writeLines(c("n", "7"), file.path(root, "data", "b1.csv"))
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows <- rows[c(1, 2, 2), ]
    rows$file_name[2] <- "data/b1.csv"
    rows
  })
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_equal(as.numeric(package$resources$b$n), 2)
  before <- row_safety_bytes(root)
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(as_given(package), root)))
  expect_match(said, stays("data/b1.csv"), fixed = TRUE)
  expect_no_match(said, "Removed data resource")
  data_files <- c("data/a.csv", "data/b.csv", "data/b1.csv")
  expect_identical(row_safety_bytes(root)[data_files], before[data_files])
  # The new `tables.csv` has one row for each table that was read.
  again <- suppressMessages(read_salmon_datapackage(root))
  expect_identical(again$tables$file_name, c("data/a.csv", "data/b.csv"))
  # As the message says: with a row of its own, the file is read.
  again$tables <- again$tables[c(1, 2, 2), ]
  again$tables$table_id[3] <- "b1"
  again$tables$file_name[3] <- "data/b1.csv"
  again$dictionary <- again$dictionary[c(1, 2, 2), ]
  again$dictionary$table_id[3] <- "b1"
  suppressMessages(row_safety_rewrite(again, root))
  expect_equal(as.numeric(suppressMessages(read_salmon_datapackage(root))$resources$b1$n), 7)

  # A table that the reader gave and the caller takes out is removed, as
  # before. So is the old file of a table that the caller moves.
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$resources$b <- NULL
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(as_given(package), root)))
  expect_match(said, "Removed data resource no longer declared in 'tables.csv': 'data/b.csv'", fixed = TRUE)
  expect_no_match(said, "on disk")
  expect_identical(list.files(file.path(root, "data")), "a.csv")
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$tables$file_name[2] <- "data/moved.csv"
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(package, root)))
  expect_match(said, "Removed data resource no longer declared in 'tables.csv': 'data/b.csv'", fixed = TRUE)
  expect_identical(list.files(file.path(root, "data")), c("a.csv", "moved.csv"))

  # `data/b.csv` is not UTF-8, so the reader stops for the package and gave
  # the rows of no such file. A write of table `a` alone removed the file.
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  package$resources$b <- NULL
  file <- file.path(root, "data", "b.csv")
  writeBin(c(charToRaw("n\n"), row_safety_bad_bytes(), charToRaw("\n")), file)
  expect_error(suppressMessages(read_salmon_datapackage(root)), class = "metasalmon_invalid_utf8")
  before <- row_safety_bytes(root)
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(as_given(package), root)))
  expect_match(
    said,
    paste0(
      "1 data file stays on disk, and the new 'tables.csv' does not list it: 'data/b.csv'. ",
      "It has text that is not UTF-8, so `read_salmon_datapackage()` stops for it, and this call did not have its rows. ",
      "To read it, save it as UTF-8 and add a row with a table_id of its own and this file_name to 'tables.csv', then read the package again."
    ),
    fixed = TRUE
  )
  expect_no_match(said, "Removed data resource")
  expect_identical(row_safety_bytes(root)["data/b.csv"], before["data/b.csv"])
  expect_identical(suppressMessages(read_salmon_datapackage(root))$tables$table_id, "a")

  # The row of `data/b.csv` has the id `b`, and its `file_name` is
  # `data\b.csv`. The reader finds no file there. The caller leaves the row
  # of the table that it did not get out, and the file was removed.
  root <- row_safety_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,b,data/b.csv", "d,b,data\\b.csv")
  # On Windows a backslash is a separator, so the reader reads the file. The
  # skip goes with the case when the reader takes a backslash for a separator
  # on each system, as the writer does.
  skip_if(
    file.exists(file.path(root, "data\\b.csv")),
    "a backslash is a separator on this system, so the reader reads the file"
  )
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  expect_named(package$resources, "a")
  before <- row_safety_bytes(root)
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(as_given(package), root)))
  expect_match(said, stays("data/b.csv"), fixed = TRUE)
  expect_no_match(said, "Removed data resource")
  expect_identical(row_safety_bytes(root)[c("data/a.csv", "data/b.csv")], before[c("data/a.csv", "data/b.csv")])
  expect_identical(suppressMessages(read_salmon_datapackage(root))$tables$table_id, "a")

  # The same package, and the caller gives the row a new id `z`, with no data
  # and no file. The file of `b` stays, so the call does not stop for a file
  # that it would delete.
  root <- row_safety_package()
  row_safety_edit_bytes(root, "metadata/tables.csv", "d,b,data/b.csv", "d,b,data\\b.csv")
  package <- suppressWarnings(suppressMessages(read_salmon_datapackage(root)))
  package$tables$table_id[2] <- "z"
  package$tables$file_name[2] <- NA
  package$dictionary$table_id[package$dictionary$table_id == "b"] <- "z"
  before <- row_safety_bytes(root)
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(package, root)))
  expect_match(said, stays("data/b.csv"), fixed = TRUE)
  expect_identical(row_safety_bytes(root)["data/b.csv"], before["data/b.csv"])
})

test_that("a rewrite keeps a data file that the reader stops for (B-651)", {
  # The reader stops for a data file with a quote that does not close, with a
  # NUL byte and with a value that has no column, as it does for one that is
  # not UTF-8 (B-652). So it gave the rows of no such file, and a write of
  # table `a` alone removed the file.
  as_given <- function(package) {
    package <- row_safety_keep_rows(package, "with data")
    package$dictionary <- package$dictionary[package$dictionary$table_id %in% names(package$resources), ]
    package
  }
  damaged <- list(
    "a double quote that does not close" = charToRaw("n\n\"2\n"),
    "a NUL byte" = c(charToRaw("n\n2"), as.raw(0x00), charToRaw("\n")),
    "a row with more cells than the header" = charToRaw("n\n2,9\n"),
    # As Windows PowerShell 5 writes it. The repair of that file is to save
    # it as UTF-8, as for a file that is not UTF-8.
    "text in UTF-16" = c(as.raw(c(0xff, 0xfe)), as.vector(rbind(charToRaw("n\n2\n"), as.raw(0x00))))
  )
  for (reason in names(damaged)) {
    repair <- if (reason == "text in UTF-16") "save it as UTF-8" else "repair it"
    root <- row_safety_package()
    package <- suppressMessages(read_salmon_datapackage(root))
    package$resources$b <- NULL
    writeBin(damaged[[reason]], file.path(root, "data", "b.csv"))
    stopped <- tryCatch(suppressWarnings(suppressMessages(read_salmon_datapackage(root))), error = function(error) error)
    expect_s3_class(stopped, "metasalmon_damaged_csv")
    before <- row_safety_bytes(root)
    said <- row_safety_one_line(capture_messages(suppressWarnings(row_safety_rewrite(as_given(package), root))))
    expect_match(
      said,
      paste0(
        "1 data file stays on disk, and the new 'tables.csv' does not list it: 'data/b.csv'. ",
        "It has ", reason, ", so `read_salmon_datapackage()` stops for it, and this call did not have its rows. ",
        "To read it, ", repair, " and add a row with a table_id of its own and this file_name to 'tables.csv', then read the package again."
      ),
      fixed = TRUE, info = reason
    )
    expect_no_match(said, "Removed data resource")
    expect_identical(row_safety_bytes(root)["data/b.csv"], before["data/b.csv"], info = reason)

    # A new table with a bare name is not written over such a file either.
    root <- row_safety_three_tables()
    writeBin(damaged[[reason]], file.path(root, "data", "c.csv"))
    before <- row_safety_bytes(root)
    error <- tryCatch(
      suppressWarnings(suppressMessages(row_safety_rewrite(row_safety_fresh_tables("c.csv"), root))),
      error = function(error) error
    )
    expect_s3_class(error, "error")
    expect_match(
      row_safety_one_line(if (inherits(error, "error")) conditionMessage(error) else ""),
      paste0("The file there has ", reason, ", so `read_salmon_datapackage()` stops for it."),
      fixed = TRUE, info = reason
    )
    expect_identical(row_safety_bytes(root), before, info = reason)
  }
  # The reason is true also for a stop that is not about the text of the
  # file, such as for a file that the reader cannot open.
  local_mocked_bindings(.ms_read_csv = function(...) stop("cannot open the connection"))
  expect_identical(.ms_reader_refusal("data/b.csv"), "content that the reader could not read")
})

test_that("no file of a tables.csv with a value that has no column counts as read (B-651)", {
  # The reader stops for that `tables.csv`, so it read no file that it lists.
  # The rows of `b` and `c` have ids, so the writer took their files for
  # read: a rewrite of table `a` alone removed both.
  root <- row_safety_three_tables()
  tables <- file.path(root, "metadata", "tables.csv")
  lines <- readLines(tables)
  writeLines(c(lines[-length(lines)], paste0(lines[[length(lines)]], ",9")), tables)
  stopped <- tryCatch(suppressMessages(read_salmon_datapackage(root)), error = function(error) error)
  expect_s3_class(stopped, "metasalmon_damaged_csv")
  expect_named(.ms_previous_tables(root), c("", "", ""))
  expect_identical(.ms_previous_tables(root, held = TRUE), character())
  good <- row_safety_fresh_tables()

  before <- row_safety_bytes(root)
  said <- row_safety_prune_stop(good, root)
  expect_match(
    row_safety_one_line(said),
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has a row with more cells than the header: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  # Each row has an id, so the repair of the damage is all of the repair.
  expect_match(
    row_safety_one_line(said),
    "To keep the rows, repair 'tables.csv' (`read_salmon_datapackage()` says what is wrong with it), then read the package again.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)
  # A row with no id needs one too.
  other <- row_safety_three_tables("d,b,data/b.csv", "d,,data/b.csv")
  tables <- file.path(other, "metadata", "tables.csv")
  writeLines(sub("^(d,c,.*)$", "\\1,9", readLines(tables)), tables)
  expect_match(
    row_safety_one_line(row_safety_prune_stop(good, other)),
    "To keep the rows, repair 'tables.csv' (`read_salmon_datapackage()` says what is wrong with it) and give each row a table_id, then read the package again.",
    fixed = TRUE
  )

  # `prune = FALSE` leaves both files, and names them. It repairs `tables.csv`.
  said <- capture_messages(row_safety_rewrite(good, root))
  expect_match(
    row_safety_one_line(said),
    "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")])
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a")
})

test_that("no file of a tables.csv that hides its rows from the writer counts as read (B-651, B-663)", {
  # The reader stops for each of these `tables.csv` files, and the lenient
  # read of the writer does not find the rows of `b` and `c` in them: they are
  # in a value whose quote does not close, after a NUL byte, or in UTF-16. A
  # quote at the start of the file hides the header too. So `prune = TRUE`
  # deleted both files and said nothing, and `prune = FALSE` kept them and
  # did not name them. Each text of such a file that names a file of the
  # package now counts as a `file_name` with no id.
  hidden <- list(
    "a quote before a row" = list(
      reason = "a double quote that does not close",
      from = "d,b,data/b.csv", to = "\"d,b,data/b.csv"
    ),
    "a quote at the start of the file" = list(
      reason = "a double quote that does not close",
      from = "dataset_id,", to = "\"dataset_id,"
    ),
    "a NUL byte in a file_name" = list(
      reason = "a NUL byte",
      from = "d,b,data/b.csv", to = c(charToRaw("d,b,data/"), as.raw(0x00), charToRaw("b.csv"))
    ),
    # As Windows PowerShell 5 writes it.
    "UTF-16" = list(reason = "text in UTF-16")
  )
  good <- row_safety_fresh_tables()
  for (case in names(hidden)) {
    root <- row_safety_three_tables(hidden[[case]]$from, hidden[[case]]$to)
    if (case == "UTF-16") {
      tables <- file.path(root, "metadata", "tables.csv")
      bytes <- readBin(tables, "raw", file.size(tables))
      writeBin(c(as.raw(c(0xff, 0xfe)), as.vector(rbind(bytes, as.raw(0x00)))), tables)
    }
    stopped <- tryCatch(suppressMessages(read_salmon_datapackage(root)), error = function(error) error)
    expect_s3_class(stopped, "metasalmon_damaged_csv")
    listed <- suppressMessages(.ms_previous_tables(root))
    expect_identical(sort(unname(listed)), c("data/a.csv", "data/b.csv", "data/c.csv"), info = case)
    expect_identical(unique(names(listed)), "", info = case)
    expect_identical(suppressMessages(.ms_previous_tables(root, held = TRUE)), character(), info = case)

    before <- row_safety_bytes(root)
    said <- row_safety_one_line(row_safety_prune_stop(good, root))
    expect_match(
      said,
      paste0("`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has ", hidden[[case]]$reason, ": "),
      fixed = TRUE, info = case
    )
    expect_match(said, "'data/b.csv'", fixed = TRUE, info = case)
    expect_match(said, "'data/c.csv'", fixed = TRUE, info = case)
    expect_identical(row_safety_bytes(root), before, info = case)

    # `prune = FALSE` leaves both files, and names them. It repairs `tables.csv`.
    said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
    expect_match(said, "2 data files stay on disk, and the new 'tables.csv' does not list them: ", fixed = TRUE, info = case)
    expect_match(said, "'data/b.csv'", fixed = TRUE, info = case)
    expect_match(said, "'data/c.csv'", fixed = TRUE, info = case)
    expect_identical(row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")], info = case)
    expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a", info = case)
  }
})

test_that("each file that a tables.csv with unknown rows names is kept, whatever its name is (B-651, B-663)", {
  # The rows of such a file are not known, so the name of each file is looked
  # for in its text. A name with a comma, a quote or a letter that is not
  # ASCII, and a path with `\`, were not found: `prune = TRUE` deleted the
  # file and said nothing. `file` is the file on disk, and `text` is the cell.
  skip_on_os("windows")
  skip_if_not(l10n_info()[["UTF-8"]])
  names_of_b <- list(
    list(file = "data/b, 1.csv", text = "\"data/b, 1.csv\""),
    list(file = "data/b\"1.csv", text = "\"data/b\"\"1.csv\""),
    list(file = "data/rivi\u00e8re.csv", text = "data/rivi\u00e8re.csv"),
    list(file = "data/b.csv", text = "data\\b.csv"),
    list(file = "data/b.csv", text = "b.csv"),
    list(file = "exports/b.csv", text = "exports/b.csv")
  )
  damage <- list(
    "a NUL byte" = function(text) append(charToRaw(text), as.raw(0x00), after = nchar(text, "bytes") - 1L),
    "text in UTF-16" = function(text) {
      c(as.raw(c(0xff, 0xfe)), iconv(text, "UTF-8", "UTF-16LE", toRaw = TRUE)[[1]])
    },
    # A typing error in the header. The reader of a package stops for it too.
    "no file_name column" = function(text) charToRaw(sub("file_name", "filename", text, fixed = TRUE))
  )
  good <- row_safety_fresh_tables()
  for (name in names_of_b) {
    for (reason in names(damage)) {
      info <- paste(name$text, reason)
      root <- row_safety_three_tables("d,b,data/b.csv", paste0("d,b,", name$text))
      dir.create(file.path(root, dirname(name$file)), showWarnings = FALSE)
      file.rename(file.path(root, "data", "b.csv"), file.path(root, name$file))
      tables <- file.path(root, "metadata", "tables.csv")
      text <- paste0(paste(readLines(tables, encoding = "UTF-8"), collapse = "\n"), "\n")
      writeBin(damage[[reason]](text), tables)
      expect_error(suppressMessages(read_salmon_datapackage(root)), info = info)

      before <- row_safety_bytes(root)
      said <- row_safety_one_line(row_safety_prune_stop(good, root))
      expect_match(
        said,
        paste0("`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has ", reason, ": "),
        fixed = TRUE, info = info
      )
      expect_match(said, name$file, fixed = TRUE, info = info)
      expect_identical(row_safety_bytes(root), before, info = info)
      # `prune = FALSE` leaves the file, and names it.
      said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
      expect_match(said, name$file, fixed = TRUE, info = info)
      expect_identical(row_safety_bytes(root)[[name$file]], before[[name$file]], info = info)
    }
  }
})

test_that("a tables.csv in another encoding names its files, also with a letter that is not ASCII (B-651, B-663)", {
  # The name of a file was looked for in the text as UTF-8 has it. A
  # `tables.csv` in Windows-1252, or in UTF-16 with no byte order mark, has
  # other bytes for `\u00e8`, so `prune = TRUE` named the other file only, and
  # deleted this one in a call that writes the other. A NUL character in a
  # file with the mark stopped the search, which then found no file at all:
  # `prune = TRUE` deleted both files and said nothing.
  skip_on_os("windows")
  skip_if_not(l10n_info()[["UTF-8"]])
  utf16 <- function(text, encoding) iconv(text, "UTF-8", encoding, toRaw = TRUE)[[1]]
  encodings <- list(
    "Windows-1252" = list(
      reason = "text that is not UTF-8", files = "data/rivi\u00e8re.csv",
      bytes = function(text) iconv(text, "UTF-8", "CP1252", toRaw = TRUE)[[1]]
    ),
    "UTF-16LE with no mark" = list(
      reason = "a NUL byte", files = c("data/rivi\u00e8re.csv", "data/\u0142oso\u015b.csv"),
      bytes = function(text) utf16(text, "UTF-16LE")
    ),
    "UTF-16BE with no mark" = list(
      reason = "a NUL byte", files = c("data/rivi\u00e8re.csv", "data/\u0142oso\u015b.csv"),
      bytes = function(text) utf16(text, "UTF-16BE")
    ),
    # The character is the first one of the last line.
    "UTF-16 with a NUL character" = list(
      reason = "text in UTF-16", files = c("data/b.csv", "data/rivi\u00e8re.csv"),
      bytes = function(text) {
        c(as.raw(c(0xff, 0xfe)), utf16(sub("\nd,c,", "\n", text, fixed = TRUE), "UTF-16LE"), as.raw(c(0x00, 0x00)), utf16("d,c,data/c.csv\n", "UTF-16LE"))
      }
    )
  )
  good <- row_safety_fresh_tables()
  for (encoding in names(encodings)) {
    for (file in encodings[[encoding]]$files) {
      info <- paste(encoding, file)
      root <- row_safety_three_tables("d,b,data/b.csv", paste0("d,b,", file))
      file.rename(file.path(root, "data", "b.csv"), file.path(root, file))
      tables <- file.path(root, "metadata", "tables.csv")
      text <- paste0(paste(readLines(tables, encoding = "UTF-8"), collapse = "\n"), "\n")
      writeBin(encodings[[encoding]]$bytes(text), tables)
      expect_error(suppressMessages(read_salmon_datapackage(root)), info = info)

      before <- row_safety_bytes(root)
      said <- row_safety_one_line(row_safety_prune_stop(good, root))
      expect_match(
        said,
        paste0("`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has ", encodings[[encoding]]$reason, ": "),
        fixed = TRUE, info = info
      )
      expect_match(said, paste0("'", file, "'"), fixed = TRUE, info = info)
      expect_match(said, "'data/c.csv'", fixed = TRUE, info = info)
      expect_identical(row_safety_bytes(root), before, info = info)
      # `prune = FALSE` leaves the file, and names it.
      said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
      expect_match(said, paste0("'", file, "'"), fixed = TRUE, info = info)
      expect_identical(row_safety_bytes(root)[[file]], before[[file]], info = info)
    }
  }
})

# A package of three tables whose `tables.csv` lists `file` for table `b` and
# is in `encoding`, a name that `iconv()` knows: a rewrite of table `a` alone
# keeps that file and names it, and `reason` is why the reader stops for the
# `tables.csv`. The test is skipped where the file system cannot make the
# file, or `iconv()` cannot write the text.
row_safety_expect_kept_in_encoding <- function(encoding, file, reason) {
  skip_on_os("windows")
  skip_if_not(l10n_info()[["UTF-8"]])
  root <- row_safety_three_tables("d,b,data/b.csv", paste0("d,b,", file))
  made <- suppressWarnings(file.rename(file.path(root, "data", "b.csv"), file.path(root, file)))
  if (!made || !enc2utf8(file) %in% enc2utf8(list.files(root, recursive = TRUE))) {
    skip(paste0("The file system cannot make a file with the name of this test (", encoding, ")."))
  }
  tables <- file.path(root, "metadata", "tables.csv")
  text <- paste0(paste(readLines(tables, encoding = "UTF-8"), collapse = "\n"), "\n")
  bytes <- tryCatch(iconv(text, "UTF-8", encoding, toRaw = TRUE)[[1]], error = function(error) NULL)
  if (is.null(bytes)) {
    skip(paste0("`iconv()` cannot write text in ", encoding, " here."))
  }
  writeBin(bytes, tables)
  expect_error(suppressMessages(read_salmon_datapackage(root)), info = encoding)

  good <- row_safety_fresh_tables()
  before <- row_safety_bytes(root)
  said <- row_safety_one_line(row_safety_prune_stop(good, root))
  expect_match(
    said,
    paste0("`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has ", reason, ": "),
    fixed = TRUE, info = encoding
  )
  expect_match(said, paste0("'", file, "'"), fixed = TRUE, info = encoding)
  expect_match(said, "'data/c.csv'", fixed = TRUE, info = encoding)
  expect_identical(row_safety_bytes(root), before, info = encoding)
  # `prune = FALSE` leaves the file, and names it.
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
  expect_match(said, paste0("'", file, "'"), fixed = TRUE, info = encoding)
  expect_identical(row_safety_bytes(root)[[file]], before[[file]], info = encoding)
}

# The name of a file that is not ASCII was looked for in the text of such a
# `tables.csv` as UTF-8, Windows-1252 and UTF-16 have it. A person also saves
# the file in other encodings, and no list has them all. So `prune = TRUE`
# named the other file only, and deleted this one in a call that writes the
# other. Where the text has a NUL byte or is not UTF-8, each file with a name
# that is not ASCII now counts as one that it lists.
test_that("a tables.csv in Windows-1250 keeps a file with a name that is not ASCII (B-651)", {
  row_safety_expect_kept_in_encoding("CP1250", "data/\u0142oso\u015b.csv", "text that is not UTF-8")
})

test_that("a tables.csv in Shift JIS keeps a file with a name that is not ASCII (B-651)", {
  row_safety_expect_kept_in_encoding("CP932", "data/\u30b5\u30b1.csv", "text that is not UTF-8")
})

test_that("a tables.csv in UTF-16 with no mark keeps a file whose name has the byte of a backslash (B-651)", {
  # The character U+5C71 is the bytes 71 5C in UTF-16LE, and 5C is `\`, which
  # the search has as `/`. So the name was not in the text that was searched.
  row_safety_expect_kept_in_encoding("UTF-16LE", "data/\u5c71.csv", "a NUL byte")
})

test_that("a search of a tables.csv that stops with an error does not say that the file lists nothing (B-651)", {
  # The rows of a `tables.csv` that the reader stops for are not known, and an
  # error in the search of its text was taken for a file that lists nothing.
  # So `prune = TRUE` deleted each data file and said nothing. Each file of
  # `data/` now counts as one that it lists.
  root <- row_safety_three_tables("d,b,data/b.csv", "\"d,b,data/b.csv")
  dir.create(file.path(root, "exports"))
  writeLines("n", file.path(root, "exports", "x.csv"))
  good <- row_safety_fresh_tables()
  testthat::local_mocked_bindings(.ms_files_in_tables_text = function(...) stop("the search has an error"))
  listed <- suppressMessages(.ms_previous_tables(root))
  expect_identical(sort(unname(listed)), c("data/a.csv", "data/b.csv", "data/c.csv"))
  expect_identical(unique(names(listed)), "")

  before <- row_safety_bytes(root)
  said <- row_safety_one_line(row_safety_prune_stop(good, root))
  expect_match(
    said,
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has a double quote that does not close: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)
  # `prune = FALSE` leaves both files, and names them.
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
  expect_match(said, "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.", fixed = TRUE)
  expect_identical(row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")])
})

test_that("a tables.csv that the lenient read of the writer stops for too does not list nothing (B-651)", {
  # The writer reads `tables.csv` on disk with a read that allows damage. That
  # read stops too for a file in Windows-1252 whose header has two names the
  # same with a letter that is not ASCII: R cannot make such names unique.
  # The error was taken for a file that lists nothing, so `prune = TRUE`
  # deleted the data file of each other table and said nothing.
  root <- row_safety_three_tables()
  tables <- file.path(root, "metadata", "tables.csv")
  lines <- readLines(tables)
  # `#` is the byte E9, which is the letter e with an acute accent there.
  bytes <- charToRaw(paste0(c(paste0(lines[[1]], ",caf#,caf#"), paste0(lines[-1], ",x,y")), "\n", collapse = ""))
  bytes[bytes == charToRaw("#")] <- as.raw(0xe9)
  writeBin(bytes, tables)
  expect_error(suppressWarnings(suppressMessages(read_salmon_datapackage(root))))
  expect_error(suppressWarnings(.ms_read_metadata_csv(tables, valid_utf8 = FALSE, damage = "allow")))
  listed <- suppressWarnings(suppressMessages(.ms_previous_tables(root)))
  expect_identical(sort(unname(listed)), c("data/a.csv", "data/b.csv", "data/c.csv"))
  expect_identical(unique(names(listed)), "")
  expect_identical(suppressWarnings(suppressMessages(.ms_previous_tables(root, held = TRUE))), character())
  good <- row_safety_fresh_tables()

  before <- row_safety_bytes(root)
  said <- row_safety_one_line(row_safety_prune_stop(good, root))
  expect_match(
    said,
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has text that is not UTF-8: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  expect_identical(row_safety_bytes(root), before)
  # `prune = FALSE` leaves both files, and names them. It repairs `tables.csv`.
  said <- row_safety_one_line(capture_messages(suppressWarnings(row_safety_rewrite(good, root))))
  expect_match(said, "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.", fixed = TRUE)
  expect_identical(row_safety_bytes(root)[c("data/b.csv", "data/c.csv")], before[c("data/b.csv", "data/c.csv")])
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a")
})

test_that("a tables.csv with unknown rows does not list a file that each write owns (B-651)", {
  # The name of each file of the package is looked for in the text of such a
  # `tables.csv`. A description that names `datapackage.json` made that file
  # a data file with no id: `prune = TRUE` stopped for it, and `prune =
  # FALSE` said that it stays on disk, though each write replaces it.
  root <- row_safety_three_tables(
    "d,b,data/b.csv",
    "d,b,data/b.csv,\"see datapackage.json, metadata/tables.csv, metadata/dataset.csv and .sdp-package"
  )
  good <- row_safety_fresh_tables()
  listed <- suppressMessages(.ms_previous_tables(root))
  expect_identical(sort(unname(listed)), c("data/a.csv", "data/b.csv", "data/c.csv"))

  said <- row_safety_one_line(row_safety_prune_stop(good, root))
  expect_match(
    said,
    "`prune = TRUE` would delete 2 data files that 'tables.csv' on disk lists, and that file has a double quote that does not close: 'data/b.csv' and 'data/c.csv'.",
    fixed = TRUE
  )
  said <- row_safety_one_line(capture_messages(row_safety_rewrite(good, root)))
  expect_match(said, "2 data files stay on disk, and the new 'tables.csv' does not list them: 'data/b.csv' and 'data/c.csv'.", fixed = TRUE)
  expect_named(suppressMessages(read_salmon_datapackage(root))$resources, "a")
})

test_that("prune = TRUE still warns of decisions in a semantic_suggestions.csv that the reader stops for (B-651)", {
  # A stop of that read was taken for a file with no decisions, and the
  # warning that the decisions are about to be deleted would not come.
  root <- row_safety_package()
  package <- suppressMessages(read_salmon_datapackage(root))
  writeLines(
    c("table_id,column_name,iri,decision", "a,n,https://example.org/a,accepted", "b,n,https://example.org/b,rejected,9"),
    file.path(root, "semantic_suggestions.csv")
  )
  said <- capture_warnings(suppressMessages(row_safety_rewrite(package, root, prune = TRUE)))
  expect_match(
    row_safety_one_line(said),
    "`prune = TRUE` is about to delete 'semantic_suggestions.csv', which records 2 review decisions.",
    fixed = TRUE
  )
})
