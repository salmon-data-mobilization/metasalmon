# What a fuzz of both packages found on 2026-12-30, one section per hub item.
#
# The fuzz drove create_sdp(), infer_dictionary(), apply_salmon_dictionary(),
# suggest_semantics() and find_terms() with random tables and queries, and ran
# 1,300 of the tables through metasalmonpy as well. Every frame here is small
# and synthetic; none is a user's data. The twins of these tests are in
# metasalmonpy's `tests/test_fuzz_findings_2026_12.py`, in the same order.
#
# - B-607: temporal coverage never read an ISO date held as text, read a
#   day-first date as the year 25, and read a month name in the session's
#   locale (metasalmonpy: B-606, where a number was read as a date too).
# - B-615: a column of year numbers sets the start and the end date of a table
#   that has no date, by Brett's ruling of 2026-12-30 (metasalmonpy: B-622).
# - B-610: apply_salmon_dictionary() turned text that is no boolean into NA
#   without a condition (metasalmonpy: B-609).
# - B-612: a `search_fn` that leaves out a candidate column stopped in
#   `order()` (metasalmonpy: B-611).
# - B-614: find_terms() with a query that is not one value (metasalmonpy:
#   B-613).

fuzz_coverage <- function(df) {
  meta <- metasalmon:::infer_dataset_metadata_from_resources(list(t = df), "d")
  c(as.character(meta$temporal_start[[1]]), as.character(meta$temporal_end[[1]]))
}

fuzz_text_date <- function(text) {
  as.character(metasalmon:::.ms_temporal_coverage_text_dates(text))
}

# ---------------------------------------------------------------------------
# B-607. Temporal coverage reads dates, not numbers
# ---------------------------------------------------------------------------

test_that("a number in a column named like a date gives no temporal coverage", {
  # `survey_depth`, `survey_count` and `yearly_catch` match the name test for a
  # date column. metasalmonpy read 1200 fish as the year 1200 and stopped on a
  # negative number; here a number never parsed, and now it is never tried.
  none <- c(NA_character_, NA_character_)
  expect_identical(fuzz_coverage(tibble::tibble(survey_depth = c(-110.3, 5))), none)
  expect_identical(fuzz_coverage(tibble::tibble(survey_count = c(1200, 1500))), none)
  expect_identical(fuzz_coverage(tibble::tibble(yearly_catch = c(1500L, 2100L))), none)
  expect_identical(fuzz_coverage(tibble::tibble(survey = c(TRUE, FALSE))), none)
})

test_that("a time of day gives no temporal coverage", {
  expect_identical(
    fuzz_coverage(tibble::tibble(sample_time = c("12:30", "08:15"))),
    c(NA_character_, NA_character_)
  )
})

test_that("text with two UTC offsets gives the coverage of its dates", {
  df <- tibble::tibble(
    sample_time = c("2020-03-01T10:00:00-08:00", "2020-03-20T10:00:00-07:00")
  )
  expect_identical(fuzz_coverage(df), c("2020-03-01", "2020-03-20"))
})

test_that("the spellings of a date in text are read, and no other", {
  read <- c(
    "2001-05-06" = "2001-05-06",
    "2001-5-6" = "2001-05-06",
    "2001-05-06 12:00:00" = "2001-05-06",
    "2001-05-06T12:00:00Z" = "2001-05-06",
    "  2001-05-06" = "2001-05-06",
    "05/06/2001" = "2001-05-06",
    "2001/05/06" = "2001-05-06",
    "06-May-2001" = "2001-05-06",
    "6-MAY-2001" = "2001-05-06",
    "06-may-01" = "2001-05-06",
    "06-May-69" = "1969-05-06",
    "06-May-68" = "2068-05-06"
  )
  for (text in names(read)) {
    expect_identical(fuzz_text_date(text), read[[text]], info = text)
  }
  not_read <- c(
    # Day first: `%Y/%m/%d` read 25 as the year 25.
    "25/12/2001",
    # No real calendar day.
    "2020-02-30", "2020-13-01", "0000-01-01", "06-Xyz-2001",
    # Not a date at all.
    "12:30", "1999", "20010-05-06", "2001-05-061", "-110.3", ""
  )
  for (text in not_read) {
    expect_identical(fuzz_text_date(text), character(), info = text)
  }
  expect_identical(fuzz_text_date(c(NA, "2001-05-06", NA)), "2001-05-06")
  expect_identical(fuzz_text_date(character()), character())
  # The Date itself: `%Y` of the year 1 is "1" on Linux and "0001" on macOS
  # (R/platform-time.R), so a rendering of it cannot be compared here.
  expect_identical(
    metasalmon:::.ms_temporal_coverage_text_dates("0001-01-01"),
    as.Date("0001-01-01")
  )
})

test_that("a month name is read whatever the locale", {
  # `%b` is the month in the session's locale, so `06-May-2001` gave coverage
  # on one machine and none on another.
  # May is "mai" there. Skipped where the machine has no French locale: the
  # skip retires when CI installs one, and the test before this one reads the
  # same code with the English names in any case.
  old_locale <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", old_locale), add = TRUE)
  applied <- suppressWarnings(Sys.setlocale("LC_TIME", "fr_FR.UTF-8"))
  skip_if(!nzchar(applied), "no non-English LC_TIME available on this machine")
  expect_identical(fuzz_text_date("06-May-2001"), "2001-05-06")
  expect_identical(fuzz_text_date("06-May-01"), "2001-05-06")
})

test_that("an ISO date held as text gives temporal coverage", {
  # `as.Date(values, format = NULL)` raised for every input and the error was
  # swallowed, so this commonest spelling never gave any coverage.
  df <- tibble::tibble(obs_date = c("2003-01-02", "not a date", NA, "2001-05-06"))
  expect_identical(fuzz_coverage(df), c("2001-05-06", "2003-01-02"))
  as_factor <- tibble::tibble(obs_date = factor(c("2003-01-02", "2001-05-06")))
  expect_identical(fuzz_coverage(as_factor), c("2001-05-06", "2003-01-02"))
})

test_that("typed date columns give coverage as before", {
  df <- tibble::tibble(
    obs_date = as.Date(c("2001-05-06", NA, "2003-01-02")),
    sample_time = as.POSIXct(
      c("2000-12-31 23:00:00", "2002-01-01 00:00:00", NA),
      tz = "UTC"
    ),
    year = c(1990L, 1991L, 1992L)
  )
  expect_identical(fuzz_coverage(df), c("2000-12-31", "2003-01-02"))
})

test_that("create_sdp() writes the coverage of a text date column", {
  df <- tibble::tibble(
    obs_date = c("2001-05-06", "2003-01-02"),
    survey_count = c(1200L, 1500L)
  )
  pkg <- suppressWarnings(suppressMessages(create_sdp(
    df,
    path = withr::local_tempfile(),
    seed_semantics = FALSE,
    seed_verbose = FALSE,
    check_updates = FALSE
  )))
  dataset <- readr::read_csv(
    file.path(pkg, "metadata", "dataset.csv"),
    col_types = readr::cols(.default = "c")
  )
  expect_identical(dataset$temporal_start, "2001-05-06")
  expect_identical(dataset$temporal_end, "2003-01-02")
})

# ---------------------------------------------------------------------------
# B-615. A column of year numbers can set the start and the end date
# ---------------------------------------------------------------------------

fuzz_year_coverage <- function(name, values = c(1990L, 2010L)) {
  df <- tibble::tibble(x = values)
  names(df) <- name
  fuzz_coverage(df)
}

test_that("a year column gives the first day of its first year and the last day of its last", {
  # Brett, 2026-12-30: "a column of year numbers can set start and end date."
  for (name in c("year", "Year", "BROOD_YEAR", "brood_yr", "broodYear", "broodyear", "RETURN_YR", "years")) {
    expect_identical(fuzz_year_coverage(name), c("1990-01-01", "2010-12-31"), info = name)
  }
  expect_identical(fuzz_year_coverage("year", c(1999, NA, 2001)), c("1999-01-01", "2001-12-31"))
  expect_identical(fuzz_year_coverage("year", c("1999", "2001")), c("1999-01-01", "2001-12-31"))
})

test_that("a column that only looks like years gives no temporal coverage", {
  none <- c(NA_character_, NA_character_)
  # The name does not say year, says more than year, or is administrative.
  for (name in c("BY", "yearly_catch", "catch", "survey_count", "year_id", "process_year", "elevation_m")) {
    expect_identical(fuzz_year_coverage(name), none, info = name)
  }
  # The values are not all years.
  expect_identical(fuzz_year_coverage("year", c(1700L, 2001L)), none)
  expect_identical(fuzz_year_coverage("year", c(1999.5, 2001)), none)
  expect_identical(fuzz_year_coverage("year", c(NA_integer_, NA_integer_)), none)
})

test_that("a table with a date keeps the coverage of its dates", {
  # A year column beside dates can be a brood year that reaches outside them.
  df <- tibble::tibble(
    year = c(1990L, 2010L),
    obs_date = c("2001-05-06", "2003-01-02")
  )
  expect_identical(fuzz_coverage(df), c("2001-05-06", "2003-01-02"))
  # The fall-back is for each table: a second table with only years counts.
  meta <- metasalmon:::infer_dataset_metadata_from_resources(
    list(a = tibble::tibble(year = c(1990L, 2010L)), b = df["obs_date"]),
    "d"
  )
  expect_identical(
    c(as.character(meta$temporal_start[[1]]), as.character(meta$temporal_end[[1]])),
    c("1990-01-01", "2010-12-31")
  )
})

# ---------------------------------------------------------------------------
# B-610. apply_salmon_dictionary() reads a boolean, and says when it cannot
# ---------------------------------------------------------------------------

fuzz_boolean_dictionary <- function() {
  tibble::tibble(
    dataset_id = "d",
    table_id = "t",
    column_name = "is_wild",
    column_label = "is_wild",
    column_description = "Whether the fish is wild.",
    column_role = "attribute",
    value_type = "boolean",
    required = FALSE
  )
}

fuzz_applied <- function(values, strict = TRUE) {
  suppressMessages(apply_salmon_dictionary(
    tibble::tibble(is_wild = values),
    fuzz_boolean_dictionary(),
    strict = strict
  ))$is_wild
}

test_that("the spellings of a boolean in text are read", {
  expect_identical(
    fuzz_applied(c("TRUE", "FALSE", "false", "T", "f", "1", "0", " True ")),
    c(TRUE, FALSE, FALSE, TRUE, FALSE, TRUE, FALSE, TRUE)
  )
})

test_that("a missing boolean stays missing", {
  expect_identical(fuzz_applied(c(TRUE, NA, FALSE)), c(TRUE, NA, FALSE))
  expect_identical(fuzz_applied(c(1, NA, 0)), c(TRUE, NA, FALSE))
  expect_identical(fuzz_applied(c("TRUE", NA, "", "FALSE")), c(TRUE, NA, NA, FALSE))
  expect_identical(fuzz_applied(c(1L, 0L, 2L)), c(TRUE, FALSE, TRUE))
})

test_that("text that is no boolean is named and not turned into NA", {
  # `as.logical("yes")` is NA with no warning, so a column of "yes" and "no"
  # came back all missing, and `strict = TRUE` did not stop it.
  expect_error(
    fuzz_applied(c("yes", "no", "yes", "TRUE")),
    "2 values cannot be read as \"boolean\""
  )
  kept <- NULL
  expect_warning(
    kept <- fuzz_applied(c("yes", "no", "yes", "TRUE"), strict = FALSE),
    "keeping as character"
  )
  expect_identical(kept, c("yes", "no", "yes", "TRUE"))
})

# ---------------------------------------------------------------------------
# B-612. A search_fn that leaves out a candidate column
# ---------------------------------------------------------------------------

fuzz_candidates <- function(role) {
  tibble::tibble(
    label = c("Spawner count", "Other"),
    iri = c("https://w3id.org/smn/A", "https://w3id.org/smn/B"),
    source = "smn",
    ontology = "smn",
    role = role,
    match_type = "label_exact",
    definition = "A definition.",
    score = c(5, 3)
  )
}

fuzz_suggest <- function(search_fn) {
  df <- tibble::tibble(year = c(2001L, 2002L), spawner_count = c(10, 20))
  dict <- suppressMessages(infer_dictionary(df, dataset_id = "d", table_id = "t"))
  suppressWarnings(suppressMessages(suggest_semantics(df, dict, search_fn = search_fn)))
}

test_that("a search_fn without a candidate column is told which", {
  for (absent in c("source", "ontology", "label", "iri")) {
    search_fn <- function(query, role = NULL, sources = NULL, ...) {
      candidates <- fuzz_candidates(role)
      candidates[[absent]] <- NULL
      candidates
    }
    error <- tryCatch(fuzz_suggest(search_fn), error = function(e) e)
    expect_s3_class(error, "error")
    expect_match(
      paste(conditionMessage(error), conditionMessage(error$parent %||% error)),
      paste0("without the column .*", absent),
      info = absent
    )
  }
})

test_that("a search_fn without a score still works", {
  search_fn <- function(query, role = NULL, sources = NULL, ...) {
    candidates <- fuzz_candidates(role)
    candidates$score <- NULL
    candidates
  }
  suggestions <- attr(fuzz_suggest(search_fn), "semantic_suggestions")
  expect_gt(nrow(suggestions), 0)
})

# ---------------------------------------------------------------------------
# B-614. find_terms() with a query that is not one value
# ---------------------------------------------------------------------------

test_that("a missing query is no search", {
  expect_identical(nrow(find_terms(NULL, sources = "smn")), 0L)
  expect_identical(nrow(find_terms(NA, sources = "smn")), 0L)
  expect_identical(nrow(find_terms(NA_character_, sources = "smn")), 0L)
  expect_identical(nrow(find_terms("", sources = "smn")), 0L)
})

test_that("a query that is not one value is refused by name", {
  expect_error(find_terms(c("spawner", "catch"), sources = "smn"), "must be one text value")
  expect_error(find_terms(list("spawner"), sources = "smn"), "must be one text value")
  expect_error(find_terms(character(), sources = "smn"), "must be one text value")
})
