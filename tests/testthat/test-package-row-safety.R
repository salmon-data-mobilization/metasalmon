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
