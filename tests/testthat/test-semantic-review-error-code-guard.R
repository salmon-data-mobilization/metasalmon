# Static guard: a file-level refusal of the semantic review ingest carries a
# code from `.ms_semantic_review_file_error_codes()`, and every code in that
# list is carried by a refusal.
#
# The list is the stable set of codes that a harness, and metasalmonpy's
# `FILE_ERROR_CODES`, can rely on. Before this guard nothing compared a raised
# code with it, so a refusal could carry a new code that the list did not
# name, or the list could keep a code that no refusal used, and no test
# failed.
#
# This walks the installed namespace rather than reading R/, for the reason
# `test-cli-safety-guard.R` gives: under `R CMD check` the tests run against
# the installed package, which has no source files.
#
# LIMITS: it reads the `code` argument of each call to
# `.ms_semantic_review_abort()` and requires a string literal there, so a code
# held in a variable fails the guard instead of passing unread. It does not
# see a condition signalled with the same class by another route; there is
# none today.

semantic_review_abort_codes <- function() {
  ns <- asNamespace("metasalmon")
  abort_formals <- names(formals(get(".ms_semantic_review_abort", envir = ns)))
  found <- list()

  walk <- function(node, owner) {
    if (is.call(node)) {
      head <- node[[1]]
      if (is.name(head) && identical(as.character(head), ".ms_semantic_review_abort")) {
        args <- as.list(node)[-1]
        arg_names <- names(args)
        if (is.null(arg_names)) {
          arg_names <- rep("", length(args))
        }
        code <- if ("code" %in% arg_names) {
          args[[which(arg_names == "code")[[1]]]]
        } else {
          # `code` is the first formal, so it is the first unnamed argument.
          stopifnot(identical(abort_formals[[1]], "code"))
          unnamed <- which(!nzchar(arg_names))
          if (length(unnamed) > 0L) args[[unnamed[[1]]]] else NULL
        }
        found[[length(found) + 1L]] <<- list(owner = owner, code = code)
      }
    }
    if (is.call(node) || is.pairlist(node) || is.expression(node)) {
      for (part in as.list(node)) {
        if (!missing(part) && (is.call(part) || is.pairlist(part) || is.expression(part))) {
          walk(part, owner)
        }
      }
    }
    invisible(NULL)
  }

  for (name in ls(ns, all.names = TRUE)) {
    # The wrapper's own body forwards `code` to cli; it holds no call to
    # itself, so it needs no exemption.
    object <- get(name, envir = ns)
    if (is.function(object) && !is.primitive(object)) {
      walk(body(object), name)
      walk(formals(object), name)
    }
  }
  found
}

test_that("every file-level refusal of the ingest carries a listed code", {
  listed <- .ms_semantic_review_file_error_codes()
  expect_identical(anyDuplicated(listed), 0L)

  sites <- semantic_review_abort_codes()
  # Positive control: the walk reaches the refusals. One that found none
  # would pass the first check below for the wrong reason.
  expect_gt(length(sites), 0L)

  is_literal <- vapply(
    sites,
    function(site) is.character(site$code) && length(site$code) == 1L && !is.na(site$code),
    logical(1)
  )
  not_literal <- unique(vapply(sites[!is_literal], function(site) site$owner, character(1)))
  expect_identical(
    not_literal, character(),
    info = "Give .ms_semantic_review_abort() its code as a string, so this guard can read it."
  )

  used <- unique(vapply(sites[is_literal], function(site) site$code, character(1)))
  expect_identical(
    setdiff(used, listed), character(),
    info = "A refusal carries a code that .ms_semantic_review_file_error_codes() does not list."
  )
  expect_identical(
    setdiff(listed, used), character(),
    info = "A listed code is carried by no refusal: remove it from the list, here and in metasalmonpy."
  )
})

test_that("a raised refusal carries its code as a field and as a class", {
  # One refusal, raised for real, so the static walk above is tied to what a
  # caller sees: the code of the condition is one of the listed codes.
  err <- tryCatch(
    .ms_semantic_review_abort("header", "A refusal raised by the guard."),
    error = function(e) e
  )
  expect_s3_class(err, "metasalmon_semantic_review_error")
  expect_s3_class(err, "metasalmon_semantic_review_header")
  expect_true(err$code %in% .ms_semantic_review_file_error_codes())
})
