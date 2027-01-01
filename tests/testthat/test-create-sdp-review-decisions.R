# Issue #371: `create_sdp(overwrite = TRUE)` deleted or replaced a
# `semantic_suggestions.csv` that records review decisions, and said nothing.
# `prune` was at its default, `FALSE`, whose help says that only the files of
# the writer are replaced.
#
# The rule (`.ms_install_suggestions()`, R/review-decisions-on-rewrite.R):
#   * no new suggestions: the file stays as it is, with a warning;
#   * new suggestions: the old file is first saved beside them, as
#     `semantic_suggestions-reviewed.csv`, then `-reviewed-2.csv`, and so on;
#   * a file that cannot be read can hold decisions, so it is kept in the same way;
#   * a file with no decision goes as before, and `prune = TRUE` deletes as before.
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

# The three texts after the first line of each warning of the repair.
review_decisions_stays <- paste(
  "i This call made no new suggestions, and the file is from before it.",
  "i Delete the file if you do not need it."
)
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

test_that("a file that cannot be read can hold decisions", {
  # readr reads each of these with a warning and no error, and gives one row
  # with no decision: the rest of the file is one cell. Before the repair such a
  # file was deleted.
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
      paste(
        "'semantic_suggestions.csv' could not be read, so it can hold review decisions,",
        "so it stays in the package.",
        review_decisions_stays
      ),
      info = case
    )
    # The warning of readr stops at the check: the one above is the only one.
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
      paste(
        "The 'semantic_suggestions.csv' of before this call could not be read,",
        "so it can hold review decisions.",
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
  # A row with more cells than the header: readr warns, and still gives the
  # decision. The file is one with decisions, and not one that cannot be read.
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
  # its warning comes before the delete.
  root <- review_decisions_package()
  review_decisions_put(root, review_decisions_accepted)
  review_decisions_put(root, review_decisions_accepted, "semantic_suggestions-reviewed.csv")

  said <- review_decisions_write(root, overwrite = TRUE, prune = TRUE)
  expect_identical(
    as.character(said),
    paste(
      "`prune = TRUE` is about to delete 'semantic_suggestions.csv', which records 1 review decision.",
      "i Copy it first if you want to keep the record of what was accepted and why."
    )
  )
  expect_identical(attr(said, "all"), as.character(said))
  expect_identical(review_decisions_shortlists(root), review_decisions_files())
})
