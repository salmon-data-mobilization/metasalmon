# Every smn and gcdfo term that the package shows to a reader exists.
#
# WHY: people copy examples. Until B-461 the README, four help pages and two
# vignettes named `smn:SpawnerAbundance`, and two vignettes named
# `gcdfo:NaturalSpawnerCount`. Neither exists, and `test-example-iri-resolution.R`
# could not see it: both addresses answer 200 for any name. This compares each
# name with the term list that validation uses, and needs no network.
#
# WHAT ELSE READS THEM: `test-shared-vocabulary-terms.R` (B-461) checks the full
# IRIs in the README, the vignettes, R/ and man/ of a source checkout. It does not
# read short names (`gcdfo:SpawnerAbundance`), which is how the crosswalks and
# some of the prose write a term, nor `inst/extdata/`, nor an installed package.
#
# WHAT IS READ: the README, the help pages, the vignettes, every text file under
# `inst/extdata/`, and the three NuSEDS crosswalks. An installed package has no
# README, so without a source tree only its help pages and data are read.
#
# WHAT IS NOT: NEWS.md, which names wrong terms as history; the comments of R/,
# which discuss names that are not terms; and `docs/`, the site as it was built
# for the last release.
#
# A NEW TERM fails here until the list has it. That is the rule for examples: a
# reader who copies one is refused by strict validation until then.
# Retires when: validation reads these files itself.

# The smn and gcdfo names in `text`, one row for each different one, as `shown`
# and as the full IRI that it stands for.
example_terms_in <- function(text) {
  text <- paste(text, collapse = "\n")
  found <- function(pattern) {
    unique(regmatches(text, gregexpr(pattern, text, perl = TRUE))[[1]])
  }
  iris <- found("https?://w3id\\.org/(smn|gcdfo)[/#][^\\s\"'<>`|(){}\\[\\],;\\\\]*")
  iris <- unique(sub("[.:]+$", "", iris))
  curies <- found("(?<![A-Za-z0-9_:/#.-])(smn|gcdfo):[A-Za-z][A-Za-z0-9_-]*")
  spelled <- sub("^gcdfo:", "https://w3id.org/gcdfo/salmon#", curies)
  spelled <- sub("^smn:", "https://w3id.org/smn/", spelled)
  tibble::tibble(shown = c(iris, curies), iri = c(iris, spelled))
}

# One line for each name in `text` that is not a current term. `data` is TRUE for
# a file that is read as data, where another spelling of a real term is wrong too.
# In prose it is not: the help page of `validate_salmon_datapackage()` shows the
# spellings that validation refuses.
example_term_problems <- function(text, place, data = FALSE) {
  terms <- example_terms_in(text)
  outcome <- .ms_shared_term_problems(terms$iri)$outcome
  bad <- outcome %in% c("unlisted", "retired", if (data) "respelled")
  sprintf("%s: %s is %s", rep(place, sum(bad)), terms$shown[bad], outcome[bad])
}

# The source tree, or NULL. Under devtools::test() it is two levels above
# tests/testthat. Under R CMD check the unpacked tarball is in 00_pkg_src/, as
# test-vignette-purl-guard.R says.
example_source_root <- function() {
  for (root in c(
    testthat::test_path("..", ".."),
    testthat::test_path("..", "..", "00_pkg_src", "metasalmon")
  )) {
    if (all(file.exists(file.path(root, c("DESCRIPTION", "README.md", "man", "vignettes"))))) {
      return(normalizePath(root))
    }
  }
  NULL
}

test_that("a name that is not a term is found in prose, in a help page and in data", {
  readme <- "Use `smn:SpawnerAbundance`, or https://w3id.org/gcdfo/salmon#NaturalSpawnerCount."
  expect_identical(
    example_term_problems(readme, "README.md"),
    c(
      "README.md: https://w3id.org/gcdfo/salmon#NaturalSpawnerCount is unlisted",
      "README.md: smn:SpawnerAbundance is unlisted"
    )
  )
  expect_length(example_term_problems("\\verb{https://w3id.org/smn/SpawnerAbundance}", "x.Rd"), 1L)
  expect_match(
    example_term_problems("x,https://w3id.org/gcdfo/salmon#IntegratedStatusThreeCategory,y", "x.csv", data = TRUE),
    "is retired"
  )

  # Another spelling of a real term is refused in data and may be shown in prose.
  spelling <- "http://w3id.org/smn/Stock"
  expect_match(example_term_problems(spelling, "x.csv", data = TRUE), "is respelled")
  expect_length(example_term_problems(spelling, "x.md"), 0L)

  # Real terms, and addresses that are not the place of a term.
  expect_length(example_term_problems(c(
    "gcdfo:SpawnerAbundance, `smn:Abundance`; https://w3id.org/smn/Stock.",
    "https://w3id.org/smn/<name> https://w3id.org/smn/0.0.5 my_smn:thing",
    "https://w3id.org/smn/modules/01-entity-systematics"
  ), "x.md", data = TRUE), 0L)
})

test_that("the shipped data files name only smn and gcdfo terms that exist", {
  root <- system.file("extdata", package = "metasalmon", mustWork = TRUE)
  files <- list.files(root, recursive = TRUE, pattern = "[.](csv|json|md|txt|ya?ml)$")
  # The list itself, which has the retired terms.
  files <- files[!startsWith(files, "shared-vocabulary-terms.")]
  texts <- lapply(file.path(root, files), readLines, warn = FALSE, encoding = "UTF-8")

  # The files were found and their terms were read.
  shown <- unlist(lapply(texts, function(text) example_terms_in(text)$iri))
  expect_true("https://w3id.org/gcdfo/salmon#SpawnerAbundance" %in% shown)

  problems <- unlist(Map(example_term_problems, texts, files, data = !endsWith(files, ".md")))
  expect_identical(as.character(problems), character())
})

test_that("the README, the help pages and the vignettes name only terms that exist", {
  root <- example_source_root()
  if (is.null(root)) {
    pages <- lapply(tools::Rd_db("metasalmon"), as.character)
    pages <- lapply(pages, paste, collapse = "")
  } else {
    files <- c(
      "README.md",
      file.path("man", list.files(file.path(root, "man"), pattern = "[.]Rd$")),
      file.path("vignettes", list.files(file.path(root, "vignettes"), pattern = "[.]Rmd$"))
    )
    pages <- lapply(file.path(root, files), readLines, warn = FALSE, encoding = "UTF-8")
    names(pages) <- files
  }
  shown <- unlist(lapply(pages, function(text) example_terms_in(text)$iri))
  expect_true("https://w3id.org/gcdfo/salmon#SpawnerAbundance" %in% shown)

  problems <- unlist(Map(example_term_problems, pages, names(pages)))
  expect_identical(as.character(problems), character())
})

test_that("the NuSEDS crosswalks name only current terms, spelled as the list spells them", {
  crosswalks <- list(
    enumeration = nuseds_enumeration_method_crosswalk(),
    estimate = nuseds_estimate_method_crosswalk(),
    classification = nuseds_estimate_classification_crosswalk()
  )
  for (name in names(crosswalks)) {
    shown <- crosswalks[[name]]$ontology_term
    shown <- shown[!is.na(shown) & nzchar(shown)]
    expect_gt(length(shown), 5L)
    # Every value is read as a term, so none is passed over as text.
    expect_setequal(example_terms_in(shown)$shown, unique(shown))
    expect_identical(example_term_problems(shown, name, data = TRUE), character())
  }
})
