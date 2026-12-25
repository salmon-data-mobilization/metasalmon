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

# The bytes of every file under `root`, by its path.
row_safety_bytes <- function(root) {
  files <- sort(list.files(root, recursive = TRUE, all.files = TRUE))
  stats::setNames(lapply(file.path(root, files), readBin, "raw", 1e6), files)
}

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

  # A row with no file_name is named as one.
  package$tables$file_name <- c("data/a.csv", NA)
  expect_error(
    suppressMessages(suppressWarnings(row_safety_rewrite(package, root))),
    "'data/a.csv' and '(no file_name)'",
    fixed = TRUE
  )
})

test_that("the reader says what a repeated id holds in each case (B-538)", {
  root <- row_safety_package()
  warned <- function(file_names) {
    row_safety_edit(root, "metadata/tables.csv", function(rows) {
      rows$table_id <- "a"
      rows$file_name <- file_names
      rows
    })
    capture_warnings(suppressMessages(read_salmon_datapackage(root)))
  }
  # The same file twice: nothing is left out.
  said <- warned(c("data/a.csv", "data/a.csv"))
  expect_length(said, 1L)
  expect_match(said, "holds the rows of 'data/a.csv'\\.")
  expect_no_match(said, "not those of")
  # One row with no file.
  said <- warned(c("data/b.csv", NA))
  expect_match(said, "holds the rows of 'data/b.csv'\\.")
  # A package with one row for each id says nothing.
  row_safety_edit(root, "metadata/tables.csv", function(rows) {
    rows$table_id <- c("a", "b")
    rows$file_name <- c("data/a.csv", "data/b.csv")
    rows
  })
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
