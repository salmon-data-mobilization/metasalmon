test_that("check_for_updates reports when a newer release is available", {
  local_mocked_bindings(
    ms_fetch_latest_release = function(repo, timeout = 2) {
      list(
        ok = TRUE,
        version = "0.0.14",
        tag_name = "v0.0.14",
        html_url = "https://github.com/salmon-data-mobilization/metasalmon/releases/tag/v0.0.14",
        message = "metasalmon 0.0.14"
      )
    },
    .package = "metasalmon"
  )
  result <- check_for_updates(current = "0.0.13", quiet = TRUE)

  expect_s3_class(result, "metasalmon_update_check")
  expect_identical(result$status, "update_available")
  expect_true(result$update_available)
  expect_identical(result$current_version, "0.0.13")
  expect_identical(result$latest_version, "0.0.14")
  expect_identical(result$repo, "salmon-data-mobilization/metasalmon")
  expect_identical(result$install_command, "remotes::install_github('salmon-data-mobilization/metasalmon')")
})

test_that("check_for_updates reports when installed version is current", {
  local_mocked_bindings(
    ms_fetch_latest_release = function(repo, timeout = 2) {
      list(
        ok = TRUE,
        version = "0.0.13",
        tag_name = "v0.0.13",
        html_url = "https://github.com/salmon-data-mobilization/metasalmon/releases/tag/v0.0.13",
        message = "metasalmon 0.0.13"
      )
    },
    .package = "metasalmon"
  )
  result <- check_for_updates(current = "0.0.13", quiet = TRUE)

  expect_identical(result$status, "up_to_date")
  expect_false(result$update_available)
})

test_that("check_for_updates reports when installed version is ahead of release", {
  local_mocked_bindings(
    ms_fetch_latest_release = function(repo, timeout = 2) {
      list(
        ok = TRUE,
        version = "0.0.13",
        tag_name = "v0.0.13",
        html_url = "https://github.com/salmon-data-mobilization/metasalmon/releases/tag/v0.0.13",
        message = "metasalmon 0.0.13"
      )
    },
    .package = "metasalmon"
  )
  result <- check_for_updates(current = "0.0.13.9000", quiet = TRUE)

  expect_identical(result$status, "development_ahead")
  expect_false(result$update_available)
})

test_that("check_for_updates returns unavailable result when release lookup fails", {
  local_mocked_bindings(
    ms_fetch_latest_release = function(repo, timeout = 2) {
      list(ok = FALSE, message = "GitHub API rate limit reached. Try again later.")
    },
    .package = "metasalmon"
  )
  result <- check_for_updates(current = "0.0.13", quiet = TRUE)

  expect_identical(result$status, "unavailable")
  expect_true(is.na(result$update_available))
  expect_true(is.na(result$latest_version))
  expect_match(result$message, "rate limit", ignore.case = TRUE)
})

test_that("version check helpers normalize release tags and validate inputs", {
  expect_identical(metasalmon:::ms_normalize_release_version("v0.0.13"), "0.0.13")
  expect_identical(metasalmon:::ms_normalize_release_version(" V0.0.14 "), "0.0.14")
  expect_identical(metasalmon:::ms_normalize_current_version(package_version("0.0.13")), "0.0.13")
  expect_error(check_for_updates(timeout = 0, quiet = TRUE), "positive number")
  expect_error(metasalmon:::ms_normalize_current_version(character()), "single package version")
})

test_that("attaching shows a startup reminder and does not reach the network", {
  # The mocks record the call and return, and do not stop(): a stop() is lost
  # where the call is in try() or tryCatch(), and the test then passes.
  fetch_called <- FALSE
  request_called <- FALSE
  local_mocked_bindings(
    ms_fetch_latest_release = function(...) {
      fetch_called <<- TRUE
      list(ok = FALSE, message = "mock")
    },
    .package = "metasalmon"
  )
  local_mocked_bindings(
    req_perform = function(...) {
      request_called <<- TRUE
      stop("mock: no network in this test")
    },
    .package = "httr2"
  )
  ns <- asNamespace("metasalmon")
  expect_true(exists(".onAttach", envir = ns, inherits = FALSE))
  on_attach <- get0(".onAttach", envir = ns, inherits = FALSE)

  libname <- dirname(getNamespaceInfo(ns, "path"))
  msg <- tryCatch(
    {
      on_attach(libname, "metasalmon")
      NULL
    },
    packageStartupMessage = function(m) m
  )

  expect_s3_class(msg, "packageStartupMessage")
  text <- conditionMessage(msg)
  installed <- as.character(utils::packageVersion("metasalmon"))
  expect_true(grepl(paste0("metasalmon ", installed), text, fixed = TRUE))
  expect_true(grepl("check_for_updates()", text, fixed = TRUE))
  expect_false(grepl("[^\\x01-\\x7F]", text, perl = TRUE))
  expect_silent(suppressPackageStartupMessages(on_attach(libname, "metasalmon")))
  expect_false(fetch_called)
  expect_false(request_called)
})
