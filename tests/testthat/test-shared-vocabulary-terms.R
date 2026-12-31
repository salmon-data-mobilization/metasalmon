# The smn and gcdfo terms that validation knows without a network (hub item
# B-461).
#
# https://w3id.org/smn/<anything> and https://w3id.org/gcdfo/salmon#<anything>
# answer HTTP 200, so `verify_sdp_semantic_iris()` cannot tell a term from an
# invented one, and until this item strict validation accepted both. The package
# now ships a list (`inst/extdata/shared-vocabulary-terms.csv`, with its
# manifest) and `validate_salmon_datapackage()` asks it.
#
# WHAT THESE TESTS HOLD
#   1. The list is the one the manifest describes, and a changed copy is
#      refused.
#   2. Which spellings are judged: an exact term passes, any other spelling of
#      an smn or gcdfo term position is refused, and an IRI that is not a term
#      position (an ontology document, a version, a path below the namespace)
#      is not judged at all.
#   3. Validation refuses an invented term and passes the Fraser coho example,
#      with every HTTP(S) request sent to a socket that answers nothing.
#   4. Every file that `verify_sdp_semantic_iris()` reads an IRI from is asked
#      about, and the message names the file, the row and the field.
#   5. The collectors that the dereference report shares read only the IRI
#      columns, so that report is written for every package it was written for
#      before this item.
#   6. A cell that a rule of hub item B-48 and the list both refuse is one
#      issue, and it says what the list says.
#   7. A short name in an SSSOM mapping set is judged as the address that the
#      `curie_map` of its set gives it, and a `predicate_id` in the SKOS
#      namespace must be a SKOS property (hub item B-554). Each of those tests
#      has at least one finding that validation did not report before that
#      item, so each fails without it.
#
# The first test compares the terms file with the manifest. `scripts/tests/
# test_build_shared_vocabulary_terms.py` compares the manifest with the pins of
# the script that builds both. Neither rebuilds the list: the script's `--check`
# does that, and it needs the sources.
#
# Retires when: the package stops shipping the list. The comment at the head of
# R/shared-vocabulary-terms.R says when that is.

smn_term <- function(name) paste0("https://w3id.org/smn/", name)
gcdfo_term <- function(name) paste0("https://w3id.org/gcdfo/salmon#", name)

shipped_term_manifest <- function() {
  path <- system.file("extdata", "shared-vocabulary-terms.json", package = "metasalmon")
  list(path = path, manifest = jsonlite::read_json(path))
}

# The text that names a list in a message: "smn 0.0.5". Read from the manifest,
# so that a test does not hold a second copy of a version.
shipped_term_version <- function(vocabulary) {
  paste(vocabulary, shipped_term_manifest()$manifest$vocabularies[[vocabulary]]$version)
}

term_problem <- function(iri) {
  as.list(.ms_shared_term_problems(iri))
}

test_that("the shipped list is the one its manifest describes", {
  shipped <- shipped_term_manifest()
  manifest <- shipped$manifest
  terms_path <- file.path(dirname(shipped$path), manifest$terms_file)
  bytes <- readBin(terms_path, "raw", file.size(terms_path))

  expect_identical(
    digest::digest(bytes, algo = "sha256", serialize = FALSE),
    manifest$terms_sha256
  )
  # LF only: a checkout that rewrote the line endings would change the hash.
  expect_false(any(bytes == as.raw(13L)))

  terms <- readr::read_csv(
    bytes, col_types = "cccc", na = character(), progress = FALSE
  )
  expect_named(terms, c("iri", "label", "kind", "retired"))
  expect_false(anyDuplicated(terms$iri) > 0L)
  # C collation, as AGENTS.md asks of anything that is hashed.
  expect_identical(terms$iri, sort(terms$iri, method = "radix"))
  expect_true(all(nzchar(trimws(terms$label))))
  expect_setequal(terms$retired, c("TRUE", "FALSE"))
  expect_in(terms$kind, c(
    "class", "object_property", "datatype_property", "annotation_property",
    "concept_scheme", "concept"
  ))

  expect_named(manifest$vocabularies, c("smn", "gcdfo"))
  claimed <- 0L
  for (vocabulary in names(manifest$vocabularies)) {
    described <- manifest$vocabularies[[vocabulary]]
    own <- terms[startsWith(terms$iri, described$namespace), , drop = FALSE]
    name <- substring(own$iri, nchar(described$namespace) + 1L)
    expect_identical(nrow(own), described$terms, info = vocabulary)
    expect_identical(sum(own$retired == "TRUE"), described$retired, info = vocabulary)
    claimed <- claimed + nrow(own)

    # One name after the namespace, and never one that the reader takes for
    # something else: a path, a version or an ontology document.
    expect_true(all(grepl("^[A-Za-z][A-Za-z0-9_.-]*$", name)), info = vocabulary)
    expect_false(any(basename(unlist(described$ontology_iris)) %in% name), info = vocabulary)
    # Another letter case of a name is reported as a respelling of the term, so
    # two terms must never differ by case alone.
    expect_false(anyDuplicated(tolower(name)) > 0L, info = vocabulary)

    expect_true(nzchar(described$version), info = vocabulary)
    sources <- described$sources
    expect_identical(sources[[1]]$role, "current", info = vocabulary)
    for (source in sources) {
      expect_in(source$role, c("current", "module", "ontology", "earlier"))
      expect_match(source$commit, "^[0-9a-f]{40}$")
      expect_match(source$sha256, "^[0-9a-f]{64}$")
      expect_true(nzchar(source$path))
    }
  }
  # Every row belongs to one of the two vocabularies.
  expect_identical(claimed, nrow(terms))

  # gcdfo's address serves its main branch and not a release, so the version
  # must say which commit of main the list was built from.
  gcdfo <- manifest$vocabularies$gcdfo
  expect_match(gcdfo$version, "^[0-9]+\\.[0-9]+\\.[0-9]+\\+main\\.[0-9a-f]{7}$")
  expect_identical(
    sub("^.*\\+main\\.", "", gcdfo$version),
    substr(gcdfo$sources[[1]]$commit, 1L, 7L)
  )
})

test_that("the reader gives each vocabulary its version and its terms", {
  list_read <- .ms_shared_term_list()
  manifest <- shipped_term_manifest()$manifest
  expect_named(list_read, c("smn", "gcdfo"))
  for (vocabulary in names(list_read)) {
    described <- manifest$vocabularies[[vocabulary]]
    expect_identical(list_read[[vocabulary]]$version, described$version)
    expect_identical(nrow(list_read[[vocabulary]]$terms), described$terms)
    expect_type(list_read[[vocabulary]]$terms$retired, "logical")
    expect_identical(sum(list_read[[vocabulary]]$terms$retired), described$retired)
  }
  # POSITIVE CONTROLS for the tables below: terms that are known to be real.
  expect_in(smn_term("Stock"), list_read$smn$terms$iri)
  expect_in(gcdfo_term("SpawnerAbundance"), list_read$gcdfo$terms$iri)
  expect_false(smn_term("SpawnerAbundance") %in% list_read$smn$terms$iri)
})

test_that("a terms file that is not the shipped one is refused", {
  shipped <- shipped_term_manifest()
  copy <- withr::local_tempdir()
  terms_file <- shipped$manifest$terms_file
  file.copy(shipped$path, copy)
  file.copy(file.path(dirname(shipped$path), terms_file), copy)
  manifest_copy <- file.path(copy, basename(shipped$path))

  # POSITIVE CONTROL: the copy reads before it is changed.
  expect_named(.ms_read_shared_term_list(manifest_copy), c("smn", "gcdfo"))

  # One term invented, which is the edit the hash exists to refuse.
  terms_copy <- file.path(copy, terms_file)
  bytes <- readBin(terms_copy, "raw", file.size(terms_copy))
  added <- charToRaw("https://w3id.org/smn/SpawnerAbundance,Spawner abundance,class,FALSE\n")
  writeBin(c(bytes, added), terms_copy)
  refusal <- expect_error(.ms_read_shared_term_list(manifest_copy))
  message <- cli::ansi_strip(conditionMessage(refusal))
  expect_match(message, "is not the one metasalmon shipped", fixed = TRUE)
  expect_match(message, shipped$manifest$terms_sha256, fixed = TRUE)
  expect_match(
    message, digest::digest(c(bytes, added), algo = "sha256", serialize = FALSE),
    fixed = TRUE
  )
  expect_match(message, "Install metasalmon again", fixed = TRUE)

  # One byte changed and none added.
  flipped <- bytes
  at <- length(flipped) - 2L
  flipped[[at]] <- if (flipped[[at]] == as.raw(83L)) as.raw(84L) else as.raw(83L)
  writeBin(flipped, terms_copy)
  expect_error(.ms_read_shared_term_list(manifest_copy), "is not the one metasalmon shipped")
})

test_that("a term in the list is accepted exactly as the list spells it", {
  listed <- c(
    smn_term("Stock"),
    gcdfo_term("SpawnerAbundance"),
    gcdfo_term("ConservationUnit"),
    # Declared only in a module that the served file does not import.
    gcdfo_term("PacificFisheryManagementSubarea1-1"),
    smn_term("hasFeatureOfInterest")
  )
  found <- .ms_shared_term_problems(listed)
  expect_identical(found$outcome, rep(NA_character_, length(listed)))
  expect_identical(found$detail, rep(NA_character_, length(listed)))
  # Space around a value is not part of it: every collector trims a cell.
  expect_identical(term_problem(paste0("  ", smn_term("Stock"), " "))$outcome, NA_character_)
})

test_that("another spelling of a real term is refused, and the message gives the IRI", {
  stock <- smn_term("Stock")
  unit <- gcdfo_term("ConservationUnit")
  respelled <- list(
    # scheme, host and letter case
    list("http://w3id.org/smn/Stock", stock),
    list("https://www.w3id.org/smn/Stock", stock),
    list("HTTPS://W3ID.ORG/smn/Stock", stock),
    list("https://w3id.org:443/smn/Stock", stock),
    # One slash after the scheme, none, or three: an absolute IRI to
    # `.ms_absolute_iri_shape()`, and the curl command requests the real
    # address for the one-slash form (it answered 200 on 2026-12-24).
    list("https:/w3id.org/smn/Stock", stock),
    list("https:w3id.org/smn/Stock", stock),
    list("https:///w3id.org/smn/Stock", stock),
    list("http:/w3id.org/gcdfo/salmon#ConservationUnit", unit),
    # A user part, and a dot after the host: both are still w3id.org.
    list("https://user@w3id.org/smn/Stock", stock),
    list("https://user:secret@w3id.org/smn/Stock", stock),
    list("https://w3id.org./smn/Stock", stock),
    list("https://w3id.org/smn/stock", stock),
    list("https://w3id.org/SMN/Stock", stock),
    list("http://w3id.org/gcdfo/salmon#ConservationUnit", unit),
    list("https://w3id.org/gcdfo/Salmon#conservationunit", unit),
    # a trailing slash, a query, a fragment, a doubled slash
    list("https://w3id.org/smn/Stock/", stock),
    list("https://w3id.org/smn/Stock?x=1", stock),
    list("https://w3id.org/smn/Stock#a", stock),
    list("https://w3id.org/smn/Stock#", stock),
    list("https://w3id.org/smn//Stock", stock),
    list("https://w3id.org//smn/Stock", stock),
    list("https://w3id.org/gcdfo/salmon?v=2#ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon#ConservationUnit?x=1", unit),
    list("https://w3id.org/gcdfo//salmon#ConservationUnit", unit),
    # percent-encoding, once and twice
    list("https://w3id.org/smn/St%6Fck", stock),
    list("https://w3id.org/smn/St%6fck", stock),
    list("https://w3id.org/smn%2FStock", stock),
    list("https://w3id.org/gcdfo/salmon%23ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon%2523ConservationUnit", unit),
    # the other vocabulary's separator
    list("https://w3id.org/smn#Stock", stock),
    list("https://w3id.org/smn/#Stock", stock),
    list("https://w3id.org/gcdfo/salmon/ConservationUnit", unit),
    list("https://w3id.org/gcdfo/salmon/#ConservationUnit", unit),
    # gcdfo with `salmon` left out, which is the prefix expanded by hand.
    # https://w3id.org/gcdfo answers 200, so no request refuses these.
    list("https://w3id.org/gcdfo#ConservationUnit", unit),
    list("https://w3id.org/gcdfo/#ConservationUnit", unit),
    list("http://W3ID.org/GCDFO#conservationunit", unit),
    # a CURIE, which `.ms_absolute_iri_shape()` takes for an absolute IRI
    list("smn:Stock", stock),
    list("gcdfo:ConservationUnit", unit),
    list("SMN:stock", stock)
  )
  for (case in respelled) {
    found <- term_problem(case[[1]])
    expect_identical(found$outcome, "respelled", info = case[[1]])
    expect_match(
      found$detail, paste0("Write it as ", case[[2]], "."),
      fixed = TRUE, info = case[[1]]
    )
  }
  expect_match(
    term_problem("http://w3id.org/smn/Stock")$detail,
    sprintf("(%s)", shipped_term_version("smn")), fixed = TRUE
  )
})

test_that("a name that the list does not hold is refused, whatever surrounds it", {
  unlisted <- list(
    smn = c(
      smn_term("SpawnerAbundance"),
      "http://w3id.org/smn/NoSuchTerm",
      "smn:NoSuchTerm",
      "https://w3id.org/smn/./NoSuchTerm",
      "https://w3id.org/smn/NoSuchTerm/",
      "https://w3id.org/smn#NoSuchTerm",
      "https:/w3id.org/smn/NoSuchTerm",
      "https://user@w3id.org/smn/NoSuchTerm",
      "https://w3id.org./smn/NoSuchTerm",
      # A version with a fragment is not a version IRI.
      "https://w3id.org/smn/0.0.5#NoSuchTerm",
      # Only three numbers are a version. The site sends each of these where
      # it sends a term name, and answers 200 (probed 2026-12-24).
      "https://w3id.org/smn/2024", "https://w3id.org/smn/v2",
      "https://w3id.org/smn/0.0", "https://w3id.org/smn/v0.0.5",
      # No term is a fragment of an ontology document. The site answers 200 for
      # this as it does for the document.
      "https://w3id.org/smn/research#NoSuchTerm",
      # Two IRIs in a field that holds one are one value, and it names no term.
      paste0(smn_term("Stock"), ";", smn_term("NoSuchTerm")),
      paste0(smn_term("Stock"), ";", smn_term("Population")),
      "https://w3id.org/smn/No Such",
      "https://w3id.org/smn/Stock.",
      "https://w3id.org/smn/%4EoSuchTerm"
    ),
    gcdfo = c(
      gcdfo_term("NaturalSpawnerCount"),
      "gcdfo:NoSuchTerm",
      "https://w3id.org/gcdfo/salmon/0.0.9#NoSuchTerm",
      # A fragment is one name, so a slash in it is not a path below the
      # namespace.
      "https://w3id.org/gcdfo/salmon#a/b",
      "https://w3id.org/gcdfo/salmon/NoSuchTerm",
      "https://w3id.org/gcdfo/salmon/shapes#NoSuchTerm",
      # `salmon` left out. A reader takes these for gcdfo terms, and
      # https://w3id.org/gcdfo answers 200 whatever the fragment is.
      "https://w3id.org/gcdfo#NoSuchTerm",
      "https://w3id.org/gcdfo/#NoSuchTerm",
      "https://w3id.org/gcdfo#SpawnerAbundence"
    )
  )
  for (vocabulary in names(unlisted)) {
    found <- .ms_shared_term_problems(unlisted[[vocabulary]])
    expect_identical(
      stats::setNames(found$outcome, unlisted[[vocabulary]]),
      stats::setNames(rep("unlisted", nrow(found)), unlisted[[vocabulary]])
    )
    expect_true(all(grepl("Correct the spelling, or choose a term with `find_terms()`", found$detail, fixed = TRUE)))
    expect_true(all(grepl("If the term is newer than the list, update metasalmon.", found$detail, fixed = TRUE)))
    expect_true(all(grepl(
      sprintf(
        "is not in the list of %s terms that metasalmon ships (%s).",
        vocabulary, shipped_term_version(vocabulary)
      ),
      found$detail, fixed = TRUE
    )), info = vocabulary)
  }

  # The README's own example until this item: a real name in the wrong
  # vocabulary. The message says where the term is.
  expect_match(
    term_problem(smn_term("SpawnerAbundance"))$detail,
    paste0("gcdfo has a term of that name: ", gcdfo_term("SpawnerAbundance"), "."),
    fixed = TRUE
  )
  expect_no_match(term_problem(smn_term("NoSuchTerm"))$detail, "has a term of that name")
  # A name that the other vocabulary has only as a RETIRED term is not offered:
  # the reader would exchange one message for another.
  retired_there <- "CensusByManualCountAtFixedSite"
  expect_identical(term_problem(gcdfo_term(retired_there))$outcome, "retired")
  expect_identical(term_problem(smn_term(retired_there))$outcome, "unlisted")
  expect_no_match(term_problem(smn_term(retired_there))$detail, "has a term of that name")
})

test_that("an IRI that is not a term position is not judged", {
  passes <- c(
    # The ontologies themselves, which `vocabulary_iri` may name.
    "https://w3id.org/smn", "https://w3id.org/smn/", "https://w3id.org/smn#",
    "https://w3id.org/gcdfo/salmon", "https://w3id.org/gcdfo/salmon#",
    "https://w3id.org/gcdfo/salmon/",
    # The address above gcdfo's ontology, with no name after it.
    "https://w3id.org/gcdfo", "https://w3id.org/gcdfo/", "https://w3id.org/gcdfo#",
    # Versions: three numbers.
    "https://w3id.org/smn/0.0.5", "https://w3id.org/smn/0.0.5/",
    "https://w3id.org/smn/0.0.5#", "https://w3id.org/gcdfo/salmon/0.0.9",
    # Paths below the namespace: profiles, modules, views, examples. They are
    # not terms of the shared vocabulary and they change on their own schedule.
    "https://w3id.org/smn/profile/hakai/SomeProfileTerm",
    "https://w3id.org/smn/profile/integration-harness/NoSuchTerm",
    "https://w3id.org/smn/modules/07-controlled-vocabularies",
    "https://w3id.org/smn/views/salmon-data-metamodel#Thing",
    "https://w3id.org/smn/example/fraser-stock-recruit",
    "https://w3id.org/gcdfo/salmon/views/wsp-composite-escapement",
    # Ontology documents that sit where a term name would.
    "https://w3id.org/smn/research", "https://w3id.org/smn/rda-case-study",
    "https://w3id.org/smn/research#", "https://w3id.org/gcdfo/salmon/shapes",
    # Other namespaces whose names start the same way.
    "https://w3id.org/smn-data-graph/Thing", "https://w3id.org/smnx/Stock",
    "https://w3id.org/gcdfo/salmonids#Stock", "https://w3id.org/salmon/Stock",
    "https://w3id.org/gcdfox#Stock",
    "urn:smn:intake:x", "https://example.org/smn/NoSuchTerm",
    # Other hosts: `w3id.org` here is a user part, or the end of another name.
    "https://w3id.org@example.org/smn/NoSuchTerm", "https://notw3id.org/smn/NoSuchTerm",
    "https://w3id.org.example.org/smn/NoSuchTerm",
    "https://example.org/?see=https://w3id.org/smn/NoSuchTerm",
    "http://rs.tdwg.org/dwc/terms/waterBody",
    # Other checks own these: a marker, free text, a blank.
    "REVIEW: https://w3id.org/smn/NoSuchTerm", "see smn:NoSuchTerm", "", NA
  )
  found <- .ms_shared_term_problems(passes)
  expect_identical(found$outcome, rep(NA_character_, length(passes)))

  # KNOWN LIMITS, pinned so that a change to any of them is a decision. Each
  # address was requested on 2026-12-24.
  #
  # A REQUEST REFUSES THESE. Each answered 404, so `verify_sdp_semantic_iris()`
  # reports it: a path below a real term, which is taken for a path below the
  # namespace; a path below gcdfo/ that is not gcdfo/salmon, which may be
  # another ontology (only the PATH: `gcdfo#NoSuchTerm` answers 200, and the
  # list refuses it above); and a release that does not exist.
  refused_by_a_request <- c(
    "https://w3id.org/smn/Stock/extra", "https://w3id.org/gcdfo/NoSuchTerm",
    "https://w3id.org/smn/9.9.9"
  )
  # NOTHING REFUSES THESE. Each answered 200. The paths below the namespace are
  # not the list's to judge, with or without a fragment; and a name that is
  # written as a query is dropped with the query, which leaves the ontology.
  refused_by_nothing <- c(
    "https://w3id.org/smn/modules/07-controlled-vocabularies#NoSuchTerm",
    "https://w3id.org/smn/?NoSuchTerm"
  )
  limits <- c(refused_by_a_request, refused_by_nothing)
  expect_identical(
    stats::setNames(.ms_shared_term_problems(limits)$outcome, limits),
    stats::setNames(rep(NA_character_, length(limits)), limits)
  )
})

test_that("no verdict follows the locale", {
  # In a Turkish locale `tolower("I")` is not "i", and `ignore.case = TRUE`
  # follows the locale in the same way: `HTTPS://W3ID.ORG/smn/NoSuchTerm` was
  # then "not an smn IRI", and passed. The site is recognized in lower case
  # after `.ms_ascii_lower()`, which maps the 26 letters in every locale.
  asked <- c(
    "HTTPS://W3ID.ORG/smn/Stock", "HTTPS://W3ID.ORG/smn/NoSuchTerm",
    "https://W3ID.org/gcdfo/salmon#NoSuchTerm", "https://w3id.org/smn/HASFEATUREOFINTEREST",
    "GCDFO:CONSERVATIONUNIT"
  )
  expected <- c("respelled", "unlisted", "unlisted", "respelled", "respelled")
  expect_identical(.ms_shared_term_problems(asked)$outcome, expected)

  # THE GUARD THAT RUNS EVERYWHERE: the code that recognizes a term uses no
  # folding that follows the locale. It reads the code, because the Turkish
  # locale is not installed where CI runs.
  recognizers <- list(
    .ms_shared_term_problems, .ms_shared_term_elsewhere, .ms_shared_term_note,
    .ms_percent_decode, .ms_ascii_lower,
    # B-554: the address of a prefix, and a predicate of SKOS.
    .ms_shared_term_respelled_place, .ms_skos_predicate_problems
  )
  code <- unlist(lapply(recognizers, deparse))
  expect_false(any(grepl("ignore.case|tolower|toupper|casefold", code)))
  # POSITIVE CONTROL: the scan reads the recognizer, and would see a folding.
  expect_true(any(grepl(".ms_ascii_lower", code, fixed = TRUE)))
  expect_true(any(grepl("tolower", deparse(function(x) tolower(x)))))
  expect_false(any(grepl("[A-Z]", c(.ms_shared_term_forms, .ms_shared_term_open_places))))
})

test_that("the verdicts are the same in a Turkish locale", {
  # The test above reads the code. This one runs it where the locale exists,
  # which is every macOS and few Linux machines.
  # THE SKIP RETIRES WHEN the machines that run the suite have tr_TR.UTF-8.
  turkish <- tryCatch(
    withr::with_locale(c(LC_CTYPE = "tr_TR.UTF-8"), tolower("I")),
    warning = function(cnd) NA_character_, error = function(cnd) NA_character_
  )
  testthat::skip_if(
    is.na(turkish) || identical(turkish, "i"),
    "the tr_TR.UTF-8 locale is not installed; the test before this one reads the code instead"
  )
  withr::local_locale(c(LC_CTYPE = "tr_TR.UTF-8"))
  # POSITIVE CONTROL: this locale is the one that folds "I" another way.
  expect_false(identical(tolower("I"), "i"))
  expect_identical(
    .ms_shared_term_problems(c(
      "HTTPS://W3ID.ORG/smn/Stock", "HTTPS://W3ID.ORG/smn/NoSuchTerm",
      "https://W3ID.org/gcdfo/salmon#NoSuchTerm", "https://w3id.org/smn/HASFEATUREOFINTEREST",
      "GCDFO:CONSERVATIONUNIT", "https://w3id.org/smn/IRI"
    ))$outcome,
    c("respelled", "unlisted", "unlisted", "respelled", "respelled", "unlisted")
  )
})

test_that("a retired term is reported as retired and is not refused", {
  retired <- gcdfo_term("EscapementMeasurement")
  expect_true(with(
    .ms_shared_term_list()$gcdfo$terms,
    retired[iri == gcdfo_term("EscapementMeasurement")]
  ))
  found <- term_problem(retired)
  expect_identical(found$outcome, "retired")
  expect_match(
    found$detail,
    sprintf("is a retired term: %s has deprecated or removed it.", shipped_term_version("gcdfo")),
    fixed = TRUE
  )
  expect_match(found$detail, "Choose a current term with `find_terms()`.", fixed = TRUE)

  # A term that moved to smn: the message says where it is now.
  expect_match(
    term_problem(gcdfo_term("Stock"))$detail,
    paste0("smn has a term of that name: ", smn_term("Stock"), "."),
    fixed = TRUE
  )
  # Renamed in smn 0.0.3, and one that only a commit between two releases
  # published: both were real, so both are retired and neither is "unlisted".
  expect_identical(
    .ms_shared_term_problems(c(
      smn_term("EscapementMeasurement"), smn_term("LowerBiologicalBenchmark"),
      gcdfo_term("CensusByManualCountAtFixedSite")
    ))$outcome,
    rep("retired", 3L)
  )
  # Deprecated in the file that is served now.
  expect_identical(term_problem(gcdfo_term("IntegratedStatusBinary"))$outcome, "retired")
})

test_that("another spelling of a retired term says that the term is retired", {
  # "Write it as <the retired IRI>" would only move the reader to the retired
  # warning on the next run. 22 gcdfo terms moved to smn, so `gcdfo:Stock` is a
  # likely thing to write.
  for (spelling in c("gcdfo:Stock", "http://w3id.org/gcdfo/salmon#Stock", "https://w3id.org/gcdfo/salmon#stock")) {
    found <- term_problem(spelling)
    # Still refused: it is not the IRI of any term.
    expect_identical(found$outcome, "respelled", info = spelling)
    expect_match(
      found$detail,
      sprintf(
        "is another spelling of %s, which is a retired term: %s has deprecated or removed it.",
        gcdfo_term("Stock"), shipped_term_version("gcdfo")
      ),
      fixed = TRUE, info = spelling
    )
    expect_match(found$detail, "Choose a current term with `find_terms()`.", fixed = TRUE, info = spelling)
    # Where the term is now, found by the name as the list spells it.
    expect_match(
      found$detail, paste0("smn has a term of that name: ", smn_term("Stock"), "."),
      fixed = TRUE, info = spelling
    )
    expect_no_match(found$detail, "Write it as", fixed = TRUE, info = spelling)
  }
  # Renamed in smn, and gcdfo's term of the old name is retired too: nothing
  # is offered.
  renamed <- term_problem("smn:EscapementMeasurement")
  expect_identical(renamed$outcome, "respelled")
  expect_match(renamed$detail, "which is a retired term", fixed = TRUE)
  expect_no_match(renamed$detail, "has a term of that name", fixed = TRUE)
  expect_no_match(
    term_problem(smn_term("EscapementMeasurement"))$detail, "has a term of that name",
    fixed = TRUE
  )
})

test_that("the answers do not depend on the order or the number of IRIs asked", {
  asked <- c(
    smn_term("Stock"), smn_term("NoSuchTerm"), NA, "http://w3id.org/smn/Stock",
    gcdfo_term("EscapementMeasurement"), "https://example.org/x", gcdfo_term("NoSuchTerm")
  )
  together <- .ms_shared_term_problems(asked)
  expect_identical(
    together$outcome,
    c(NA, "unlisted", NA, "respelled", "retired", NA, "unlisted")
  )
  one_by_one <- dplyr::bind_rows(lapply(asked, .ms_shared_term_problems))
  expect_identical(together, one_by_one)
  expect_identical(.ms_shared_term_problems(rev(asked))$outcome, rev(together$outcome))
  expect_identical(nrow(.ms_shared_term_problems(character())), 0L)
})

# --------------------------------------------------------------------------
# Validation of a package
# --------------------------------------------------------------------------

# A copy of the Fraser coho gold standard that a test may edit.
gold_standard_copy <- function(env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), "fraser-coho")
  dir.create(path)
  shipped <- example_extdata_path("nuseds-fraser-coho-2023-2024-sdp")
  file.copy(list.files(shipped, full.names = TRUE), path, recursive = TRUE)
  path
}

# Every warning of one call, and its value or its error.
validation_outcome <- function(path, require_iris) {
  warnings <- character()
  error <- NULL
  result <- withCallingHandlers(
    tryCatch(
      suppressMessages(validate_salmon_datapackage(path, require_iris = require_iris)),
      error = function(cnd) {
        error <<- gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd)))
        NULL
      }
    ),
    warning = function(cnd) {
      warnings <<- c(warnings, gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd))))
      invokeRestart("muffleWarning")
    }
  )
  list(result = result, error = error, warnings = warnings)
}

test_that("validation refuses an invented smn term and passes the Fraser coho example, with no request", {
  good <- gold_standard_copy()
  bad <- gold_standard_copy()
  invented <- smn_term("SpawnerAbundance")
  # With the setter and not a CSV edit, so that `datapackage.json` stays in
  # step and the term is the only thing wrong with the package.
  set_sdp_column(bad, "WATERBODY", table = "escapement", term_iri = invented, quiet = TRUE)

  # TWO INSTRUMENTS, as tests/testthat/test-review-metadata-offline.R uses: a
  # count of the package's own reads of a published vocabulary, and a socket
  # that is named as every HTTP(S) proxy and answers nothing.
  graph_reads <- 0L
  local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) {
    graph_reads <<- graph_reads + 1L
    stop("B-461 sentinel: a published vocabulary was read")
  })
  connections <- local_proxy_listener()

  # KNOWN GOOD. Every term of the example is in the list.
  passed <- validation_outcome(good, require_iris = TRUE)
  expect_null(passed$error)
  expect_identical(passed$warnings, character())
  expect_identical(nrow(passed$result$issues), 0L)
  expect_identical(nrow(passed$result$semantic_validation$issues), 0L)

  # KNOWN BAD, strict: refused, and the message says what, where, against
  # which list, and what to do.
  refused <- validation_outcome(bad, require_iris = TRUE)
  expect_match(refused$error, "Final validation failed with 1 unresolved review issue", fixed = TRUE)
  expect_match(
    refused$error,
    paste0(
      "metadata/column_dictionary.csv row [0-9]+ \\(table_id=escapement, column_name=WATERBODY\\) ",
      "field term_iri: https://w3id\\.org/smn/SpawnerAbundance is not in the list of smn terms"
    )
  )
  expect_match(refused$error, sprintf("(%s)", shipped_term_version("smn")), fixed = TRUE)
  expect_match(refused$error, "Correct the spelling, or choose a term with `find_terms()`", fixed = TRUE)
  expect_match(refused$error, "If the term is newer than the list, update metasalmon.", fixed = TRUE)
  expect_match(
    refused$error,
    paste0("gcdfo has a term of that name: ", gcdfo_term("SpawnerAbundance"), "."),
    fixed = TRUE
  )
  expect_match(refused$error, "every smn or gcdfo IRI that names no term", fixed = TRUE)

  # KNOWN BAD, default mode: one warning and one issue, and no refusal.
  warned <- validation_outcome(bad, require_iris = FALSE)
  expect_null(warned$error)
  expect_length(warned$warnings, 1L)
  expect_match(warned$warnings, "reported 1 semantic issue", fixed = TRUE)
  expect_match(warned$warnings, "SpawnerAbundance is not in the list of smn terms", fixed = TRUE)
  issues <- warned$result$semantic_validation$issues
  expect_identical(nrow(issues), 1L)
  expect_match(issues$message, "field term_iri: https://w3id.org/smn/SpawnerAbundance is not in the list", fixed = TRUE)

  # None of the five validations made a request.
  expect_identical(graph_reads, 0L)
  expect_identical(connections(), 0L)

  # POSITIVE CONTROLS: each instrument hears what it is there to hear. The
  # reader turns the sentinel's error into its own, so the count is the proof.
  .ms_vocabulary_reader()$read("smn")
  expect_identical(graph_reads, 1L)
  try(
    .ms_fetch_remote_sdp_schema(.ms_default_sdp_schema_base_url(), timeout = 0.25),
    silent = TRUE
  )
  expect_gte(connections(), 1L)
})

test_that("another spelling of a real term is refused by strict validation with the IRI to write", {
  pkg <- gold_standard_copy()
  set_sdp_column(
    pkg, "ANALYSIS_YR", table = "escapement",
    term_iri = "http://w3id.org/smn/returnYear", quiet = TRUE
  )
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(
    refused$error,
    "field term_iri: http://w3id.org/smn/returnYear is not the exact IRI of a term in the list",
    fixed = TRUE
  )
  expect_match(refused$error, "Write it as https://w3id.org/smn/returnYear.", fixed = TRUE)
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_true(any(grepl("Write it as https://w3id.org/smn/returnYear.", warned$warnings, fixed = TRUE)))

  # Two spellings that passed strict validation AND answer 200, so that
  # nothing refused them: gcdfo with `salmon` left out, and one slash after
  # the scheme.
  for (spelling in c("https://w3id.org/gcdfo#SpawnerAbundence", "https:/w3id.org/smn/NoSuchTerm")) {
    pkg <- gold_standard_copy()
    set_sdp_column(pkg, "WATERBODY", table = "escapement", term_iri = spelling, quiet = TRUE)
    refused <- validation_outcome(pkg, require_iris = TRUE)
    expect_match(
      refused$error, paste0("field term_iri: ", spelling, " is not in the list of "),
      fixed = TRUE, info = spelling
    )
    expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE, info = spelling)
    # `review_metadata()` lists what strict validation refuses.
    expect_identical(review_metadata(pkg)$reason, "unlisted", info = spelling)
  }
})

test_that("a retired term is a warning in both modes and never a refusal", {
  pkg <- gold_standard_copy()
  retired <- gcdfo_term("EscapementMeasurement")
  set_sdp_table(pkg, "escapement", observation_unit_iri = retired, quiet = TRUE)

  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = require_iris)
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      paste0(
        "metadata/tables.csv row 1 (table_id=escapement, file_name=data/escapement.csv) ",
        "field observation_unit_iri: ", retired, " is a retired term"
      ),
      fixed = TRUE, info = require_iris
    )
    expect_identical(nrow(outcome$result$semantic_validation$issues), 1L, info = require_iris)
  }
  # Strict validation does not refuse it, so `review_metadata()` does not list it.
  expect_identical(nrow(review_metadata(pkg)), 0L)
})

# A package with only the files that the collectors read, one bad IRI in each.
write_term_fixture_csv <- function(root, relative_path, ...) {
  target <- file.path(root, relative_path)
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(tibble::tibble(...), target, na = "")
  invisible(target)
}

test_that("every file that holds a selected semantic IRI is asked about, and named", {
  root <- withr::local_tempdir()
  no_such <- function(name) smn_term(paste0("NoSuch", name))
  write_term_fixture_csv(
    root, "metadata/dataset.csv",
    dataset_id = "term-test", protocol_iri = no_such("DatasetProtocol")
  )
  write_term_fixture_csv(
    root, "metadata/tables.csv",
    dataset_id = "term-test", table_id = "observations",
    # A real term beside the bad one: only the bad one is reported.
    observation_unit_iri = smn_term("Observation"),
    method_iri = gcdfo_term("NoSuchTableMethod")
  )
  write_term_fixture_csv(
    root, "metadata/column_dictionary.csv",
    dataset_id = "term-test", table_id = "observations", column_name = "value",
    term_iri = gcdfo_term("SpawnerAbundance"),
    # A list field: the second item is the bad one.
    constraint_iri = paste0(smn_term("Stock"), "; ", no_such("Constraint"))
  )
  write_term_fixture_csv(
    root, "metadata/codes.csv",
    dataset_id = "term-test", table_id = "observations", column_name = "value",
    code_value = "a", term_iri = gcdfo_term("NoSuchCode"),
    # The ontology itself is a legitimate vocabulary_iri.
    vocabulary_iri = "https://w3id.org/gcdfo/salmon"
  )
  write_term_fixture_csv(root, "metadata/methods.csv", method_iri = no_such("Method"))
  write_term_fixture_csv(
    root, "metadata/semantic/measurement-decompositions.csv",
    component_iri = no_such("Component")
  )
  write_term_fixture_csv(
    root, "metadata/structure/observation_components.csv",
    component_relation_iri = no_such("Relation")
  )
  write_term_fixture_csv(
    root, "metadata/semantic_vocabulary.csv",
    iri = no_such("VocabularyTerm"), source_url = no_such("SourceDocument")
  )
  write_term_fixture_csv(
    root, "reviewed_semantic_selections.csv",
    iri = c(no_such("Accepted"), no_such("Rejected")),
    decision = c("accepted", "rejected")
  )
  # Candidates are not selections.
  write_term_fixture_csv(root, "semantic_suggestions.csv", iri = no_such("Candidate"))

  source <- file.path(root, "source.sssom.tsv")
  mapping <- function(subject, modifier, object) {
    paste(c(subject, "skos:closeMatch", modifier, object, "semapv:ManualMappingCuration"), collapse = "\t")
  }
  writeLines(c(
    "# sssom_version: 1.1",
    "# mapping_set_id: https://example.org/mappings/term-test",
    "# mapping_set_version: v0",
    "# license: https://creativecommons.org/licenses/by/4.0/",
    "# subject_source: https://example.org/subject/",
    "# subject_source_version: v0",
    "# object_source: https://w3id.org/smn/",
    "# object_source_version: v0",
    "# curie_map:",
    "#   smn: https://w3id.org/smn/",
    paste(c(
      "subject_id", "predicate_id", "predicate_modifier", "object_id", "mapping_justification"
    ), collapse = "\t"),
    mapping("https://example.org/subject/S-0001", "", no_such("Mapped")),
    # A rejected candidate, and a short name, which is judged as the address
    # that the `curie_map` gives it (hub item B-554).
    mapping("https://example.org/subject/S-0002", "Not", no_such("Negated")),
    mapping("https://example.org/subject/S-0003", "", "smn:NoSuchCurie")
  ), source, useBytes = TRUE)
  write_sdp_sssom(root, mapping_sets = source)
  mapping_set <- jsonlite::read_json(
    file.path(root, "metadata/semantic/mapping-sets.json")
  )$mapping_sets[[1]]$path

  findings <- .ms_shared_term_findings(root)
  expected <- c(
    paste0("metadata/dataset.csv row 1 (dataset_id=term-test) field protocol_iri: ", no_such("DatasetProtocol")),
    paste0("metadata/tables.csv row 1 (table_id=observations) field method_iri: ", gcdfo_term("NoSuchTableMethod")),
    paste0(
      "metadata/column_dictionary.csv row 1 (table_id=observations, column_name=value) ",
      "field constraint_iri: ", no_such("Constraint")
    ),
    paste0(
      "metadata/codes.csv row 1 (table_id=observations, column_name=value, code_value=a) ",
      "field term_iri: ", gcdfo_term("NoSuchCode")
    ),
    paste0("metadata/methods.csv row 1 field method_iri: ", no_such("Method")),
    paste0("metadata/semantic/measurement-decompositions.csv row 1 field component_iri: ", no_such("Component")),
    paste0(
      "metadata/structure/observation_components.csv row 1 field component_relation_iri: ",
      no_such("Relation")
    ),
    paste0("metadata/semantic_vocabulary.csv row 1 field iri: ", no_such("VocabularyTerm")),
    paste0(mapping_set, " row 1 field object_id: ", no_such("Mapped")),
    paste0("reviewed_semantic_selections.csv row 1 field iri: ", no_such("Accepted"))
  )
  # The short name is shown as the file has it, with its address after it.
  short_name <- paste0(
    mapping_set, " row 3 field object_id: smn:NoSuchCurie (", no_such("Curie"), ")"
  )
  expect_setequal(
    sub(" is not in the list of .*$", "", findings$message), c(expected, short_name)
  )
  expect_identical(nrow(findings), length(expected) + 1L)
  expect_identical(unique(findings$outcome), "unlisted")
  expect_identical(unique(findings$level), "strict")

  # The same package through the collector that `verify_sdp_semantic_iris()`
  # reads: every full IRI reported above is one that it selects, so the two
  # checks agree about which full IRIs a package selects. It requests no short
  # name and no address that a short name stands for.
  selected <- .ms_selected_sdp_semantic_iris(root)
  expect_in(sub("^.*: ", "", expected), selected)
  expect_false(any(grepl("Rejected|Negated|Candidate|SourceDocument|NoSuchCurie", selected)))
})

# --------------------------------------------------------------------------
# A short name in an SSSOM mapping set (hub item B-554)
# --------------------------------------------------------------------------

# Writes a reviewed mapping set into the package at `root`, as
# `write_sdp_sssom()` writes it, and returns its path in the package. Each of
# `rows` is the predicate, the modifier and the object of one mapping, and the
# subject of row n is https://example.org/subject/S-000n. The writer sorts the
# mappings, and a finding names the row of the file in the package, so the
# subjects are numbered to sort in the order given. `skos`, `semapv` and
# `sssom` are built-in prefixes, so no set declares them. With `write = FALSE`
# the set is not put into the package, and the path of its source is returned:
# a test that needs two sets writes both in one call.
write_term_fixture_mappings <- function(root, rows,
                                        curie_map = c(
                                          smn = "https://w3id.org/smn/",
                                          gcdfo = "https://w3id.org/gcdfo/salmon#"
                                        ),
                                        name = "term-test", write = TRUE,
                                        env = parent.frame()) {
  source <- file.path(
    withr::local_tempdir(.local_envir = env), paste0(name, ".sssom.tsv")
  )
  mappings <- vapply(seq_along(rows), function(at) {
    row <- rows[[at]]
    gap <- identical(row[[3]], "sssom:NoTermFound")
    paste(c(
      sprintf("https://example.org/subject/S-%04d", at), row,
      "semapv:ManualMappingCuration", if (gap) "1:0" else ""
    ), collapse = "\t")
  }, character(1))
  writeLines(c(
    "# sssom_version: 1.1",
    paste0("# mapping_set_id: https://example.org/mappings/", name),
    "# mapping_set_version: v0",
    "# license: https://creativecommons.org/licenses/by/4.0/",
    "# subject_source: https://example.org/subject/",
    "# subject_source_version: v0",
    "# object_source: https://example.org/object/",
    "# object_source_version: v0",
    "# curie_map:",
    sprintf("#   %s: %s", names(curie_map), curie_map),
    paste(c(
      "subject_id", "predicate_id", "predicate_modifier", "object_id",
      "mapping_justification", "mapping_cardinality"
    ), collapse = "\t"),
    mappings
  ), source, useBytes = TRUE)
  if (!write) {
    return(source)
  }
  write_sdp_sssom(root, mapping_sets = source)
  jsonlite::read_json(
    file.path(root, "metadata/semantic/mapping-sets.json")
  )$mapping_sets[[1]]$path
}

# The message of each semantic issue of a validation that did not refuse.
semantic_issue_messages <- function(outcome) {
  outcome$result$semantic_validation$issues$message
}

unlisted_detail <- function(vocabulary) {
  sprintf(
    paste(
      "is not in the list of %s terms that metasalmon ships (%s). Correct the spelling,",
      "or choose a term with `find_terms()`. If the term is newer than the list, update metasalmon."
    ),
    vocabulary, shipped_term_version(vocabulary)
  )
}

# The finding for a prefix of `mapping_set` whose address is another spelling
# of the place of a vocabulary's terms.
prefix_finding <- function(mapping_set, prefix, address, vocabulary) {
  sprintf(
    paste(
      "%s curie_map prefix %s: %s is not the exact address of the %s terms.",
      "Write it as %s. The short names with this prefix were compared with",
      "the list that metasalmon ships (%s) as that address gives them."
    ),
    mapping_set, prefix, address, vocabulary,
    c(smn = smn_term(""), gcdfo = gcdfo_term(""))[[vocabulary]],
    shipped_term_version(vocabulary)
  )
}

skos_mapping_properties <- paste(
  "The mapping properties of SKOS are skos:exactMatch, skos:closeMatch,",
  "skos:broadMatch, skos:narrowMatch and skos:relatedMatch."
)

test_that("a short name is expanded by the whole name of its prefix, and an address is never expanded", {
  curie_map <- list(
    smn = "https://w3id.org/smn/", other = "https://example.org/other/",
    urn = "https://w3id.org/smn/"
  )
  expanded <- .ms_sssom_expand_references(
    c(
      "smn:Stock", "other:a:b", "skos:exactMatch",
      # `sm` and `smnx` are not `smn`: `$` would answer for the first.
      "sm:Stock", "smnx:Stock",
      # An address stays as it is, also where its scheme is a declared prefix.
      "https://w3id.org/smn/Stock", "urn:Stock",
      "no prefix", NA
    ),
    curie_map
  )
  expect_identical(expanded$address, c(
    "https://w3id.org/smn/Stock", "https://example.org/other/a:b",
    "http://www.w3.org/2004/02/skos/core#exactMatch", NA, NA,
    "https://w3id.org/smn/Stock", "urn:Stock", NA, NA
  ))
  expect_identical(expanded$prefix, c("smn", "other", "skos", rep(NA_character_, 6L)))
  expect_identical(expanded$expansion, c(
    "https://w3id.org/smn/", "https://example.org/other/",
    "http://www.w3.org/2004/02/skos/core#", rep(NA_character_, 6L)
  ))
  # A prefix that the set declares is read from the set, and not from the
  # built-in ones.
  expect_identical(
    .ms_sssom_expand_references("skos:a", list(skos = "https://example.org/skos/"))$address,
    "https://example.org/skos/a"
  )
  expect_identical(nrow(.ms_sssom_expand_references(character(), list())), 0L)
})

test_that("an invented smn or gcdfo term that a mapping set writes as a short name is refused", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg,
    list(
      c("skos:closeMatch", "", "smn:NoSuchTerm"),
      c("skos:closeMatch", "", "gcdfo:NoSuchTerm"),
      # KNOWN GOOD: a term of each list, and one through a prefix of another
      # name. A term that passes is not named in any message.
      c("skos:exactMatch", "", "smn:Stock"),
      c("skos:exactMatch", "", "gcdfo:SpawnerAbundance"),
      c("skos:exactMatch", "", "term:returnYear"),
      # The address of a prefix decides, and not its name. The braces are
      # text from a file: cli must show them and not evaluate them.
      c("skos:closeMatch", "", "term:NoSuch{OtherName}"),
      # A rejected candidate is not a selection, and a gap is not a term.
      c("skos:exactMatch", "Not", "smn:NoSuchNegated"),
      c("skos:exactMatch", "", "sssom:NoTermFound"),
      # A prefix name may have a dot. The reader takes it, and it is judged.
      c("skos:closeMatch", "", "smn.v1:NoSuchDotted"),
      # KNOWN LIMITS of a mapping set, pinned so that a change to either is a
      # decision. SSSOM reads both as an address and not as a short name
      # (`.ms_sssom_is_unambiguous_uri()`): a value with `://`, and a value
      # whose prefix is named urn, mailto, doi, tag or data, also where the set
      # declares that prefix as the place of the smn terms. Neither is
      # expanded, so the list is not asked.
      c("skos:closeMatch", "", "smn://NoSuchLimit"),
      c("skos:closeMatch", "", "data:NoSuchLimit"),
      c("skos:closeMatch", "", "doi:NoSuchLimit")
    ),
    curie_map = c(
      smn = "https://w3id.org/smn/", gcdfo = "https://w3id.org/gcdfo/salmon#",
      term = "https://w3id.org/smn/", smn.v1 = "https://w3id.org/smn/",
      data = "https://w3id.org/smn/", doi = "https://w3id.org/smn/"
    )
  )
  expected <- c(
    paste0(
      mapping_set, " row 1 field object_id: smn:NoSuchTerm (", smn_term("NoSuchTerm"), ") ",
      unlisted_detail("smn")
    ),
    paste0(
      mapping_set, " row 2 field object_id: gcdfo:NoSuchTerm (", gcdfo_term("NoSuchTerm"), ") ",
      unlisted_detail("gcdfo")
    ),
    paste0(
      mapping_set, " row 6 field object_id: term:NoSuch{OtherName} (",
      smn_term("NoSuch{OtherName}"), ") ", unlisted_detail("smn")
    ),
    paste0(
      mapping_set, " row 9 field object_id: smn.v1:NoSuchDotted (", smn_term("NoSuchDotted"), ") ",
      unlisted_detail("smn")
    )
  )

  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "Final validation failed with 4 unresolved review issues", fixed = TRUE)
  for (message in expected) {
    expect_match(refused$error, message, fixed = TRUE)
  }
  expect_no_match(
    refused$error, "Stock|SpawnerAbundance|returnYear|NoSuchNegated|NoTermFound|NoSuchLimit"
  )

  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_length(warned$warnings, 1L)
  expect_match(warned$warnings, "reported 4 semantic issues", fixed = TRUE)
  expect_identical(semantic_issue_messages(warned), expected)
})

test_that("a retired term that a mapping set writes as a short name is a warning in both modes", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg, list(c("skos:exactMatch", "", "gcdfo:EscapementMeasurement"))
  )
  expect_identical(term_problem(gcdfo_term("EscapementMeasurement"))$outcome, "retired")
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = paste("require_iris =", require_iris))
    expect_length(outcome$warnings, 1L)
    expect_identical(
      semantic_issue_messages(outcome),
      paste0(
        mapping_set, " row 1 field object_id: gcdfo:EscapementMeasurement (",
        gcdfo_term("EscapementMeasurement"), ") is a retired term: ",
        shipped_term_version("gcdfo"),
        " has deprecated or removed it. Choose a current term with `find_terms()`."
      ),
      info = paste("require_iris =", require_iris)
    )
  }
})

test_that("a prefix named smn that the set declares as another address is not asked about", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg,
    list(
      # Not smn terms: this set says that `smn:` is another place.
      c("skos:exactMatch", "", "smn:NoSuchTerm"),
      c("skos:exactMatch", "", "smn:stock"),
      # POSITIVE CONTROL, and what fails without the change: the same name
      # through a prefix that the set declares as the place of the smn terms.
      c("skos:exactMatch", "", "term:NoSuchTerm")
    ),
    curie_map = c(smn = "https://example.org/vocabulary/", term = "https://w3id.org/smn/")
  )
  # The text `smn:NoSuchTerm` alone is an unlisted smn term to the list, so
  # the list must be asked about the address.
  expect_identical(term_problem("smn:NoSuchTerm")$outcome, "unlisted")
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    found <- if (require_iris) outcome$error else semantic_issue_messages(outcome)
    expect_match(
      found,
      paste0(mapping_set, " row 3 field object_id: term:NoSuchTerm (", smn_term("NoSuchTerm"), ")"),
      fixed = TRUE, info = paste("require_iris =", require_iris)
    )
    expect_no_match(found, "smn:NoSuchTerm", fixed = TRUE, info = paste("require_iris =", require_iris))
    expect_no_match(found, "smn:stock", fixed = TRUE, info = paste("require_iris =", require_iris))
    expect_no_match(found, "row [12] ", info = paste("require_iris =", require_iris))
  }
  expect_match(
    validation_outcome(pkg, require_iris = TRUE)$error,
    "failed with 1 unresolved review issue", fixed = TRUE
  )
})

test_that("a prefix whose address is another spelling of a namespace is one finding, whatever the number of rows", {
  pkg <- gold_standard_copy()
  good_rows <- 40L
  mapping_set <- write_term_fixture_mappings(
    pkg,
    c(
      rep(list(c("skos:exactMatch", "", "smn:Stock")), good_rows),
      list(
        # After the correction of the prefix these two are still wrong.
        c("skos:closeMatch", "", "smn:NoSuchTerm"),
        c("skos:exactMatch", "", "gcdfo:EscapementMeasurement"),
        c("skos:exactMatch", "", "gcdfo:SpawnerAbundance"),
        # A prefix with the exact address, beside them, is not reported. Nor
        # is one whose address goes on below the exact address: `type:6` is
        # gcdfo's term Type6, as the list spells it.
        c("skos:exactMatch", "", "term:returnYear"),
        c("skos:exactMatch", "", "type:6")
      )
    ),
    curie_map = c(
      smn = "http://w3id.org/smn/", gcdfo = "https://w3id.org/gcdfo#",
      term = "https://w3id.org/smn/", type = "https://w3id.org/gcdfo/salmon#Type"
    )
  )
  expect_identical(term_problem(gcdfo_term("Type6"))$outcome, NA_character_)
  strict <- c(
    prefix_finding(mapping_set, "smn", "http://w3id.org/smn/", "smn"),
    prefix_finding(mapping_set, "gcdfo", "https://w3id.org/gcdfo#", "gcdfo"),
    paste0(
      mapping_set, " row ", good_rows + 1L,
      " field object_id: smn:NoSuchTerm (http://w3id.org/smn/NoSuchTerm) ", unlisted_detail("smn")
    )
  )
  retired <- paste0(
    mapping_set, " row ", good_rows + 2L,
    " field object_id: gcdfo:EscapementMeasurement (https://w3id.org/gcdfo#EscapementMeasurement)",
    " is a retired term: ", shipped_term_version("gcdfo"),
    " has deprecated or removed it. Choose a current term with `find_terms()`."
  )

  findings <- .ms_shared_term_findings(pkg)
  expect_identical(findings$message, c(strict, retired))
  expect_identical(findings$level, c("strict", "strict", "strict", "warning"))
  expect_identical(findings$outcome, c("respelled", "respelled", "unlisted", "retired"))

  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "Final validation failed with 3 unresolved review issues", fixed = TRUE)
  for (message in strict) {
    expect_match(refused$error, message, fixed = TRUE)
  }
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_identical(semantic_issue_messages(warned), c(strict, retired))

  # The same address written in full in each row is still one finding for
  # each row: only a prefix is one line to correct.
  expect_identical(term_problem("http://w3id.org/smn/Stock")$outcome, "respelled")
})

test_that("a prefix whose address lacks only the separator is one finding, and a name that brings the separator is judged as it is", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg,
    list(
      # WHAT PASSED BEFORE: `smn:NoSuchTerm` is https://w3id.org/smnNoSuchTerm
      # here, which is no place that the list is asked about.
      c("skos:closeMatch", "", "smn:NoSuchTerm"),
      c("skos:exactMatch", "", "smn:EscapementMeasurement"),
      c("skos:exactMatch", "", "smn:Stock"),
      c("skos:closeMatch", "", "gcdfo:NoSuchTerm"),
      c("skos:exactMatch", "", "gcdfo:EscapementMeasurement"),
      c("skos:exactMatch", "", "gcdfo:SpawnerAbundance"),
      # The site in another spelling.
      c("skos:exactMatch", "", "loud:Stock"),
      # THE SAME ADDRESSES, USED CORRECTLY: the short name brings the
      # separator, so the set gives the exact address. No prefix is reported,
      # and each name is judged as that address.
      c("skos:closeMatch", "", "root:/NoSuchTerm"),
      c("skos:exactMatch", "", "root:/Stock"),
      c("skos:exactMatch", "", "dfo:#EscapementMeasurement"),
      c("skos:exactMatch", "", "dfo:#SpawnerAbundance"),
      # One prefix used in both ways: this name is right.
      c("skos:exactMatch", "", "smn:/Stock"),
      # `gcdfo` alone is not the place of gcdfo's terms without its separator.
      c("skos:exactMatch", "", "above:NoSuchTerm"),
      # A separator that is percent-encoded is a separator, so this name is
      # judged as it is, as before: another spelling of a term. And a query
      # leaves the ontology, which is not a term position.
      c("skos:exactMatch", "", "root:%2FStock"),
      c("skos:exactMatch", "", "root:?v=1"),
      # An address that goes on after `smn` is not that place.
      c("skos:exactMatch", "", "profile:SomeProfileTerm")
    ),
    curie_map = c(
      smn = "https://w3id.org/smn", gcdfo = "https://w3id.org/gcdfo/salmon",
      loud = "HTTP://W3ID.ORG/SMN", root = "https://w3id.org/smn",
      dfo = "https://w3id.org/gcdfo/salmon", above = "https://w3id.org/gcdfo",
      profile = "https://w3id.org/smn/profile/hakai/"
    )
  )
  cell <- function(row, value) sprintf("%s row %d field object_id: %s", mapping_set, row, value)
  retired <- function(vocabulary) {
    sprintf(
      "is a retired term: %s has deprecated or removed it. Choose a current term with `find_terms()`.",
      shipped_term_version(vocabulary)
    )
  }
  # The message shows the address that the set gives, and the list was asked
  # about the corrected one: no corrected address has two separators.
  expected <- c(
    prefix_finding(mapping_set, "smn", "https://w3id.org/smn", "smn"),
    prefix_finding(mapping_set, "gcdfo", "https://w3id.org/gcdfo/salmon", "gcdfo"),
    prefix_finding(mapping_set, "loud", "HTTP://W3ID.ORG/SMN", "smn"),
    paste(cell(1L, "smn:NoSuchTerm (https://w3id.org/smnNoSuchTerm)"), unlisted_detail("smn")),
    paste(
      cell(2L, "smn:EscapementMeasurement (https://w3id.org/smnEscapementMeasurement)"),
      retired("smn")
    ),
    paste(
      cell(4L, "gcdfo:NoSuchTerm (https://w3id.org/gcdfo/salmonNoSuchTerm)"),
      unlisted_detail("gcdfo")
    ),
    paste(
      cell(5L, "gcdfo:EscapementMeasurement (https://w3id.org/gcdfo/salmonEscapementMeasurement)"),
      retired("gcdfo")
    ),
    paste(cell(8L, paste0("root:/NoSuchTerm (", smn_term("NoSuchTerm"), ")")), unlisted_detail("smn")),
    paste(
      cell(10L, paste0("dfo:#EscapementMeasurement (", gcdfo_term("EscapementMeasurement"), ")")),
      retired("gcdfo")
    ),
    paste0(
      cell(14L, "root:%2FStock (https://w3id.org/smn%2FStock)"),
      " is not the exact IRI of a term in the list that metasalmon ships (",
      shipped_term_version("smn"), "). Write it as ", smn_term("Stock"), "."
    )
  )
  levels <- c(
    "strict", "strict", "strict", "strict", "warning", "strict", "warning", "strict", "warning",
    "strict"
  )

  findings <- .ms_shared_term_findings(pkg)
  expect_identical(findings$message, expected)
  expect_identical(findings$level, levels)
  expect_identical(
    findings$outcome,
    c(
      rep("respelled", 3L), "unlisted", "retired", "unlisted", "retired", "unlisted", "retired",
      "respelled"
    )
  )

  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "Final validation failed with 7 unresolved review issues", fixed = TRUE)
  for (message in expected[levels == "strict"]) {
    expect_match(refused$error, message, fixed = TRUE)
  }
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_identical(semantic_issue_messages(warned), expected)
})

test_that("each set of a package gets its own finding for a prefix, in any spelling of its address", {
  pkg <- gold_standard_copy()
  # Capitals, and a percent-encoded letter: each is still the place of the smn
  # terms to a reader.
  curie_map <- c(smn = "HTTPS://W3ID.ORG/SMN/", enc = "https://w3id.org/sm%6E/")
  rows <- list(c("skos:exactMatch", "", "smn:Stock"), c("skos:exactMatch", "", "enc:Stock"))
  sources <- c(
    write_term_fixture_mappings(pkg, rows, curie_map, name = "term-test-a", write = FALSE),
    write_term_fixture_mappings(pkg, rows, curie_map, name = "term-test-b", write = FALSE)
  )
  write_sdp_sssom(pkg, mapping_sets = sources)
  sets <- vapply(
    jsonlite::read_json(file.path(pkg, "metadata/semantic/mapping-sets.json"))$mapping_sets,
    function(entry) entry$path, character(1)
  )
  expect_identical(basename(sets), basename(sources))
  expected <- c(
    prefix_finding(sets[[1]], "smn", "HTTPS://W3ID.ORG/SMN/", "smn"),
    prefix_finding(sets[[1]], "enc", "https://w3id.org/sm%6E/", "smn"),
    prefix_finding(sets[[2]], "smn", "HTTPS://W3ID.ORG/SMN/", "smn"),
    prefix_finding(sets[[2]], "enc", "https://w3id.org/sm%6E/", "smn")
  )
  expect_match(
    validation_outcome(pkg, require_iris = TRUE)$error,
    "failed with 4 unresolved review issues", fixed = TRUE
  )
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_identical(semantic_issue_messages(warned), expected)
})

test_that("each short name of a list in one cell is judged", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg, list(c("skos:exactMatch", "", "smn:Stock|smn:NoSuchListed|gcdfo:NoSuchListed"))
  )
  expected <- c(
    paste0(
      mapping_set, " row 1 field object_id: smn:NoSuchListed (", smn_term("NoSuchListed"), ") ",
      unlisted_detail("smn")
    ),
    paste0(
      mapping_set, " row 1 field object_id: gcdfo:NoSuchListed (", gcdfo_term("NoSuchListed"), ") ",
      unlisted_detail("gcdfo")
    )
  )
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "failed with 2 unresolved review issues", fixed = TRUE)
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_null(warned$error)
  expect_identical(semantic_issue_messages(warned), expected)
})

test_that("a predicate in the SKOS namespace that is not a SKOS property is a warning in both modes", {
  skos <- "http://www.w3.org/2004/02/skos/core#"
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg,
    list(
      c("skos:totallySameMatch", "", "smn:Stock"),
      c(paste0(skos, "totallySameMatch"), "", "smn:Stock"),
      # A class of SKOS is not a property.
      c("skos:Concept", "", "smn:Stock"),
      # A real property in another letter case, and with `https://`.
      c("skos:exactmatch", "", "smn:Stock"),
      c("https://www.w3.org/2004/02/skos/core#closeMatch", "", "smn:Stock"),
      c("skos:broadMatch|skos:nearlyMatch", "", "smn:Stock"),
      c("http://www.w3.org/2004/02/SKOS/core#exactMatch", "", "smn:Stock"),
      # KNOWN GOOD. No set here declares `skos`: it is a built-in prefix. A
      # property of SKOS that is not a mapping property is still a property.
      c("skos:exactMatch", "", "smn:Stock"),
      c(paste0(skos, "narrowMatch"), "", "smn:Stock"),
      c("skos:related", "", "smn:Stock"),
      # Not asked about: a predicate of another vocabulary, and a row that
      # records a rejected candidate.
      c("https://example.org/predicate/totallySameMatch", "", "smn:Stock"),
      c("skos:noSuchNegated", "Not", "smn:Stock"),
      # Only a predicate is asked about. A class of SKOS is a right object,
      # and no list here says which names SKOS has outside its properties.
      c("skos:exactMatch", "", "skos:Concept"),
      c("skos:exactMatch", "", "skos:noSuchName")
    )
  )
  cell <- function(row, value) sprintf("%s row %d field predicate_id: %s", mapping_set, row, value)
  none <- paste("is not a SKOS property: SKOS has no property of that name.", skos_mapping_properties)
  respelled <- function(exact) {
    sprintf(
      "is not a SKOS property as SKOS writes it. Write it as %s. %s",
      exact, skos_mapping_properties
    )
  }
  expected <- c(
    paste(cell(1L, paste0("skos:totallySameMatch (", skos, "totallySameMatch)")), none),
    paste(cell(2L, paste0(skos, "totallySameMatch")), none),
    paste(cell(3L, paste0("skos:Concept (", skos, "Concept)")), none),
    paste(cell(4L, paste0("skos:exactmatch (", skos, "exactmatch)")), respelled("skos:exactMatch")),
    paste(
      cell(5L, "https://www.w3.org/2004/02/skos/core#closeMatch"),
      respelled(paste0(skos, "closeMatch"))
    ),
    paste(cell(6L, paste0("skos:nearlyMatch (", skos, "nearlyMatch)")), none),
    paste(
      cell(7L, "http://www.w3.org/2004/02/SKOS/core#exactMatch"),
      respelled(paste0(skos, "exactMatch"))
    )
  )
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = paste("require_iris =", require_iris))
    expect_length(outcome$warnings, 1L)
    expect_match(outcome$warnings, "reported 7 semantic issues", fixed = TRUE, info = paste("require_iris =", require_iris))
    expect_identical(semantic_issue_messages(outcome), expected, info = paste("require_iris =", require_iris))
  }
  findings <- .ms_shared_term_findings(pkg)
  expect_identical(unique(findings$level), "warning")
  expect_identical(
    findings$outcome,
    c("unlisted", "unlisted", "unlisted", "respelled", "respelled", "unlisted", "respelled")
  )

  # The list is the 28 properties of SKOS, name by name, and the five that a
  # message names are among them.
  expect_identical(.ms_skos_properties, c(
    "altLabel", "broadMatch", "broader", "broaderTransitive", "changeNote",
    "closeMatch", "definition", "editorialNote", "exactMatch", "example",
    "hasTopConcept", "hiddenLabel", "historyNote", "inScheme", "mappingRelation",
    "member", "memberList", "narrowMatch", "narrower", "narrowerTransitive",
    "notation", "note", "prefLabel", "related", "relatedMatch", "scopeNote",
    "semanticRelation", "topConceptOf"
  ))
  expect_in(
    c("exactMatch", "closeMatch", "broadMatch", "narrowMatch", "relatedMatch"),
    .ms_skos_properties
  )
})

test_that("validation changes no byte of a package that has a mapping set, and the dereference report requests no short name", {
  pkg <- gold_standard_copy()
  mapping_set <- write_term_fixture_mappings(
    pkg,
    list(
      c("skos:totallySameMatch", "", "smn:NoSuchShortName"),
      c("skos:exactMatch", "", smn_term("NoSuchFullAddress")),
      c("skos:exactMatch", "", "old:Stock")
    ),
    curie_map = c(smn = "https://w3id.org/smn/", old = "http://w3id.org/smn/")
  )
  files <- function() {
    paths <- list.files(pkg, recursive = TRUE, all.files = TRUE, full.names = TRUE)
    stats::setNames(unname(tools::md5sum(paths)), paths)
  }
  before <- files()
  expect_in(file.path(pkg, mapping_set), names(before))
  expect_in(file.path(pkg, "metadata/semantic/mapping-sets.json"), names(before))

  # The check ran, and found the three things that it reads short names for.
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "failed with 3 unresolved review issues", fixed = TRUE)
  expect_match(refused$error, "smn:NoSuchShortName (", fixed = TRUE)
  expect_match(refused$error, "curie_map prefix old: http://w3id.org/smn/", fixed = TRUE)
  warned <- validation_outcome(pkg, require_iris = FALSE)
  expect_length(semantic_issue_messages(warned), 4L)
  expect_identical(files(), before)

  # `verify_sdp_semantic_iris()` requests the full addresses of the set and
  # nothing else of it: no short name, and no address that one stands for.
  requested_of <- function(path) {
    requested <- character()
    report <- file.path(withr::local_tempdir(), "dereference.csv")
    verify_sdp_semantic_iris(
      path, report_path = report, sleep_fn = function(seconds) NULL,
      requester = function(iri) {
        requested <<- c(requested, iri)
        list(status = 200L, final_url = iri)
      }
    )
    requested
  }
  without_set <- requested_of(gold_standard_copy())
  expect_gt(length(without_set), 10L)
  requested <- requested_of(pkg)
  expect_setequal(
    setdiff(requested, without_set),
    c(
      "https://example.org/subject/S-0001", "https://example.org/subject/S-0002",
      "https://example.org/subject/S-0003", smn_term("NoSuchFullAddress")
    )
  )
  expect_in(without_set, requested)
  expect_false(any(grepl("NoSuchShortName|totallySameMatch|skos|w3id.org/smn/Stock", requested)))
  expect_identical(files(), before)
})

test_that("a ledger in another form is reported as not checked, and is never a refusal", {
  # The specification's own mixed-grain example writes these column names.
  pkg <- gold_standard_copy()
  write_term_fixture_csv(
    pkg, "reviewed_semantic_selections.csv",
    selected_iri = smn_term("NoSuchTerm"), review_status = "accepted"
  )
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = paste("require_iris =", require_iris))
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      "The reviewed semantic selections were not checked against the smn and gcdfo term lists: Reviewed semantic selections need",
      fixed = TRUE, info = paste("require_iris =", require_iris)
    )
    # The reason is the reader's own, with no wrapper in front of it.
    expect_match(outcome$warnings, "decision.* and .*iri.* in ", info = paste("require_iris =", require_iris))
    expect_no_match(outcome$warnings, "In index", fixed = TRUE)
  }
  # The dereference report keeps its own behaviour for the same file: it stops.
  expect_error(.ms_selected_sdp_semantic_iris(pkg), "Reviewed semantic selections need")

  # In the form the collector reads, an accepted row is judged and a rejected
  # row is not.
  write_term_fixture_csv(
    pkg, "reviewed_semantic_selections.csv",
    table_id = "escapement", column_name = c("WATERBODY", "SPECIES"),
    iri = c(smn_term("NoSuchRejected"), smn_term("NoSuchAccepted")),
    decision = c("rejected", "accepted")
  )
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(
    refused$error,
    paste0(
      "reviewed_semantic_selections.csv row 2 (table_id=escapement, column_name=SPECIES) ",
      "field iri: ", smn_term("NoSuchAccepted"), " is not in the list of smn terms"
    ),
    fixed = TRUE
  )
  expect_no_match(refused$error, "NoSuchRejected", fixed = TRUE)
  expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE)
})

test_that("a cell that the published vocabulary and the list both refuse is one issue, and says what the list says", {
  # A table's method is held to the published vocabulary (hub item B-48). The
  # suite reads the extracts in fixtures/shared-vocabularies/, which do not
  # declare the invented term, so that rule reports the cell as absent, and
  # refuses it in both modes. That message alone has no list version and no
  # advice, so it ends with what the list says.
  pkg <- gold_standard_copy()
  invented <- smn_term("NoSuchMethod")
  set_sdp_table(pkg, "escapement", method_iri = invented, quiet = TRUE)
  cell <- paste0("field method_iri: ", invented)
  said <- paste0(
    cell, " is absent: the smn vocabulary was read and does not declare it. ",
    "It is not in the list of smn terms that metasalmon ships (", shipped_term_version("smn"), "). ",
    "Correct the spelling, or choose a term with `find_terms()`."
  )

  both_read <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(both_read$error, said, fixed = TRUE)
  expect_match(both_read$error, "failed with 1 unresolved review issue", fixed = TRUE)
  # The cell is named once.
  expect_identical(lengths(gregexpr(cell, both_read$error, fixed = TRUE)), 1L)
  # The vocabulary was read and does not declare the term, so the term is not
  # one that is newer than the list.
  expect_no_match(both_read$error, "newer than the list", fixed = TRUE)
  default_mode <- validation_outcome(pkg, require_iris = FALSE)
  expect_match(default_mode$error, "1 metadata value breaks an SDP rule", fixed = TRUE)
  expect_match(default_mode$error, said, fixed = TRUE)
  expect_identical(default_mode$warnings, character())

  # Without a network the rule cannot decide, and the list still can: the two
  # messages say different things, and both are given.
  local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) stop("no route to host"))
  list_only <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(list_only$error, paste(cell, "was not checked"), fixed = TRUE)
  expect_match(list_only$error, paste(cell, "is not in the list of smn terms"), fixed = TRUE)
  expect_match(list_only$error, "If the term is newer than the list, update metasalmon.", fixed = TRUE)
  expect_match(list_only$error, "failed with 2 unresolved review issues", fixed = TRUE)
})

test_that("another spelling in a field that the published vocabulary decides is one issue with the IRI to write", {
  # The vocabulary says only that it does not declare the IRI as written. The
  # list says which IRI to write.
  pkg <- gold_standard_copy()
  spelling <- "http://w3id.org/gcdfo/salmon#AreaUnderTheCurve"
  set_sdp_table(pkg, "escapement", method_iri = spelling, quiet = TRUE)
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(
    refused$error,
    paste0(
      "field method_iri: ", spelling, " is absent: the gcdfo vocabulary was read and does not declare it. ",
      "It is not the exact IRI of a term in the list that metasalmon ships (", shipped_term_version("gcdfo"), "). ",
      "Write it as ", gcdfo_term("AreaUnderTheCurve"), "."
    ),
    fixed = TRUE
  )
  expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE)
})

test_that("a retired term in a field that the published vocabulary decides is refused, and the message says retired", {
  # A retired term is a warning everywhere else. A method, a protocol, a
  # statistical modifier and the code of a procedure column are also held to
  # the published vocabulary (hub item B-48), which no longer declares a term
  # that was removed, and refuses it in both modes. The reader must still
  # learn that the term was real once.
  pkg <- gold_standard_copy()
  retired <- gcdfo_term("CensusByManualCountAtFixedSite")
  # POSITIVE CONTROL: the list holds it as retired, and elsewhere it only warns.
  expect_identical(term_problem(retired)$outcome, "retired")
  set_sdp_table(pkg, "escapement", observation_unit_iri = retired, quiet = TRUE)
  expect_null(validation_outcome(pkg, require_iris = TRUE)$error)

  pkg <- gold_standard_copy()
  set_sdp_table(pkg, "escapement", method_iri = retired, quiet = TRUE)
  said <- paste0(
    "field method_iri: ", retired, " is absent: the gcdfo vocabulary was read and does not declare it. ",
    "It is a retired term: ", shipped_term_version("gcdfo"), " has deprecated or removed it. ",
    "Choose a current term with `find_terms()`."
  )
  strict <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(strict$error, said, fixed = TRUE)
  expect_match(strict$error, "failed with 1 unresolved review issue", fixed = TRUE)
  # One issue: the retired warning is not given beside the refusal.
  expect_identical(strict$warnings, character())
  default_mode <- validation_outcome(pkg, require_iris = FALSE)
  expect_match(default_mode$error, "1 metadata value breaks an SDP rule", fixed = TRUE)
  expect_match(default_mode$error, said, fixed = TRUE)
  expect_identical(default_mode$warnings, character())
})

test_that("a code term that both refuse is one issue, named by its row in codes.csv", {
  # The rule of hub item B-48 for the codes of a procedure column looked at a
  # part of codes.csv and numbered the rows of the part. The list numbers the
  # rows of the file. With a code of another column first in the file the two
  # named one cell by two rows, and it was two issues.
  root <- file.path(withr::local_tempdir(), "package")
  suppressMessages(suppressWarnings({
    make_structure_test_sdp(root)
    set_sdp_dataset(
      root,
      creator = "Example Salmon Program", contact_name = "Data Unit",
      contact_email = "data@example.org", license = "CC-BY-4.0"
    )
    set_sdp_table(
      root, "stock_recruit",
      observation_unit = "Stock and brood year", observation_unit_iri = smn_term("Stock")
    )
    write_sdp_observation_structures(root, structure_test_rows(), component_test_rows())
  }))
  # POSITIVE CONTROL: the fixture passes before it is changed.
  expect_null(validation_outcome(root, require_iris = TRUE)$error)

  codes_path <- file.path(root, "metadata", "codes.csv")
  codes <- .ms_read_metadata_csv(codes_path)
  invented <- smn_term("NoSuchMethod")
  codes$term_iri[codes$code_value == "expanded_count"] <- invented
  # A code of a column that nothing binds as a procedure, first in the file.
  # Its term is a real one that is not a procedure: the B-48 rule is for the
  # codes of the procedure columns only, and must not judge this one.
  other <- codes[1L, , drop = FALSE]
  other$column_name <- "stock_id"
  other$code_value <- other$code_label <- "fraser"
  other$code_description <- "Fraser stock"
  other$term_iri <- smn_term("Stock")
  readr::write_csv(dplyr::bind_rows(other, codes), codes_path, na = "")
  written <- .ms_read_metadata_csv(codes_path)
  expect_identical(which(written$term_iri %in% invented), 3L)

  refused <- validation_outcome(root, require_iris = TRUE)
  expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE)
  expect_match(
    refused$error,
    paste0(
      "metadata/codes.csv row 3 (table_id=stock_recruit, column_name=estimate_method, ",
      "code_value=expanded_count) field term_iri: ", invented,
      " is absent: the smn vocabulary was read and does not declare it. ",
      "It is not in the list of smn terms that metasalmon ships (", shipped_term_version("smn"), ")."
    ),
    fixed = TRUE
  )
  expect_identical(lengths(gregexpr(invented, refused$error, fixed = TRUE)), 1L)
  # The code of `stock_id` is not reported.
  expect_no_match(refused$error, "code_value=fraser", fixed = TRUE)
})

# --------------------------------------------------------------------------
# The collectors that the dereference report shares
# --------------------------------------------------------------------------

# Replace the byte after the start of `text` in a file with one that is not
# valid UTF-8, as a file saved in Windows-1252 has.
write_stray_byte <- function(path, text, offset = 1L) {
  bytes <- readBin(path, "raw", file.size(path))
  at <- regexpr(text, rawToChar(bytes), fixed = TRUE, useBytes = TRUE)
  stopifnot(at > 0L)
  bytes[[at + offset]] <- as.raw(0xc9)
  writeBin(bytes, path)
}

test_that("the dereference report is still written where a column that identifies a row is not UTF-8", {
  # `verify_sdp_semantic_iris()` reads the IRI columns. To say WHERE an IRI
  # is, the collectors it shares with validation read `table_id` and
  # `column_name` too, and R stops on text there that is not UTF-8: the report
  # was not written for a package that it had always been written for.
  answers <- function(iri) list(status = 200L, final_url = iri)
  report_of <- function(pkg) {
    report <- file.path(withr::local_tempdir(), "dereference.csv")
    rows <- verify_sdp_semantic_iris(
      pkg, report_path = report, requester = answers, sleep_fn = function(seconds) NULL
    )
    expect_true(file.exists(report))
    rows
  }
  expected <- report_of(gold_standard_copy())
  expect_gt(nrow(expected), 10L)

  in_dictionary <- gold_standard_copy()
  write_stray_byte(file.path(in_dictionary, "metadata", "column_dictionary.csv"), "ANALYSIS_YR")
  # POSITIVE CONTROL: the byte is there, and R does stop on it.
  # Read as the report reads it: the reader of a package stops on this file (B-543).
  dictionary <- .ms_read_metadata_csv(
    file.path(in_dictionary, "metadata", "column_dictionary.csv"),
    valid_utf8 = FALSE
  )
  expect_error(trimws(dictionary$column_name), "invalid")
  expect_identical(report_of(in_dictionary)$iri, expected$iri)

  in_ledger <- gold_standard_copy()
  ledger <- file.path(in_ledger, "reviewed_semantic_selections.csv")
  writeLines(
    c("table_id,column_name,iri,decision", paste0("escapement,annee,", smn_term("returnYear"), ",accepted")),
    ledger
  )
  write_stray_byte(ledger, "annee", offset = 2L)
  expect_identical(report_of(in_ledger)$iri, expected$iri)
})

test_that("a byte that is not UTF-8 in the IRI of a row that is left out does not stop the rows that count", {
  # Hub item B-522. The collector trimmed the IRI of every row before it left
  # out the rows that select nothing, and `trimws()` stops on text that is not
  # UTF-8. One such byte in the IRI of a REJECTED ledger row stopped the
  # dereference report, and strict validation reported "not checked" as a
  # warning and compared no accepted row of that ledger with the term lists.
  answers <- function(iri) list(status = 200L, final_url = iri)
  report_of <- function(pkg) {
    report <- file.path(withr::local_tempdir(), "dereference.csv")
    rows <- verify_sdp_semantic_iris(
      pkg, report_path = report, requester = answers, sleep_fn = function(seconds) NULL
    )
    expect_true(file.exists(report))
    rows
  }
  write_ledger <- function(pkg, accepted) {
    ledger <- file.path(pkg, "reviewed_semantic_selections.csv")
    writeLines(
      c(
        "table_id,column_name,iri,decision",
        paste0("escapement,WATERBODY,", smn_term("refuse"), ",rejected"),
        paste0("escapement,SPECIES,", accepted, ",accepted")
      ),
      ledger
    )
    write_stray_byte(ledger, "refuse", offset = 2L)
    ledger
  }
  expected <- report_of(gold_standard_copy())

  # KNOWN GOOD: the accepted row holds a term of the list. The rejected row is
  # not judged, so nothing is reported, and the report is the one of the
  # package without a ledger (`returnYear` is in the example already).
  good <- gold_standard_copy()
  ledger <- write_ledger(good, smn_term("returnYear"))
  # POSITIVE CONTROL: the byte is there, in the rejected row, and R does stop
  # on it. The ledger is read as the collector reads it.
  rows <- .ms_read_metadata_csv(ledger, valid_utf8 = FALSE)
  expect_identical(validUTF8(rows$iri), c(FALSE, TRUE))
  expect_identical(rows$decision, c("rejected", "accepted"))
  expect_error(trimws(rows$iri), "invalid")
  expect_identical(report_of(good)$iri, expected$iri)
  for (require_iris in c(FALSE, TRUE)) {
    passed <- validation_outcome(good, require_iris = require_iris)
    expect_null(passed$error, info = require_iris)
    expect_identical(passed$warnings, character(), info = require_iris)
  }

  # KNOWN BAD: the accepted row holds an invented term. The report requests
  # it, and strict validation names it.
  bad <- gold_standard_copy()
  invented <- smn_term("NoSuchAccepted")
  write_ledger(bad, invented)
  expect_identical(
    report_of(bad)$iri,
    sort(c(expected$iri, invented), method = "radix")
  )
  refused <- validation_outcome(bad, require_iris = TRUE)
  expect_match(
    refused$error,
    paste0(
      "reviewed_semantic_selections.csv row 2 (table_id=escapement, column_name=SPECIES) ",
      "field iri: ", invented, " is not in the list of smn terms"
    ),
    fixed = TRUE
  )
  expect_match(refused$error, "failed with 1 unresolved review issue", fixed = TRUE)
  expect_no_match(refused$error, "not checked against", fixed = TRUE)
  warned <- validation_outcome(bad, require_iris = FALSE)
  expect_null(warned$error)
  expect_length(warned$warnings, 1L)
  expect_match(warned$warnings, "NoSuchAccepted is not in the list of smn terms", fixed = TRUE)
  expect_no_match(warned$warnings, "not checked against", fixed = TRUE)

  # The collector itself, for every caller that leaves rows out (the negated
  # rows of an SSSOM mapping set are the other one): a row that is left out is
  # counted and not read.
  stray <- rawToChar(as.raw(c(0x68, 0x74, 0x74, 0x70, 0x3a, 0x2f, 0x2f, 0x78, 0x2f, 0xc9)))
  cells <- .ms_semantic_iri_cells(
    tibble::tibble(iri = c(stray, " https://example.org/a ", NA, "https://example.org/b")),
    "iri", "ledger.csv", separator = NULL, id_fields = character(),
    keep = c(FALSE, TRUE, TRUE, TRUE)
  )
  expect_identical(cells$iri, c("https://example.org/a", "https://example.org/b"))
  expect_identical(cells$row, c(2L, 4L))
})

test_that("a byte that is not UTF-8 in the IRI of a row that counts is named by the row of the file", {
  # Hub item B-522. Such a byte in an ACCEPTED row still stops the collection.
  # The message was R's own, "input string 1 is invalid UTF-8": it had no file
  # and no column, and after the change above its number counted in the
  # accepted rows, so it was 1 for the second row of the file.
  pkg <- gold_standard_copy()
  ledger <- file.path(pkg, "reviewed_semantic_selections.csv")
  writeLines(
    c(
      "table_id,column_name,iri,decision",
      paste0("escapement,WATERBODY,", smn_term("refuse"), ",rejected"),
      paste0("escapement,SPECIES,", smn_term("retxrnYear"), ",accepted")
    ),
    ledger
  )
  write_stray_byte(ledger, "retxrnYear", offset = 2L)
  # POSITIVE CONTROL: the byte is in the accepted row, the second of the file.
  # The ledger is read as the collector reads it.
  rows <- .ms_read_metadata_csv(ledger, valid_utf8 = FALSE)
  expect_identical(validUTF8(rows$iri), c(TRUE, FALSE))
  expect_identical(rows$decision, c("rejected", "accepted"))
  named <- paste0(
    "1 IRI cell holds text that is not UTF-8, so it cannot be read. ",
    "x reviewed_semantic_selections.csv row 2 (table_id=escapement, column_name=SPECIES) field iri"
  )
  flat <- function(cnd) gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd)))

  # The dereference report still stops, and is not written.
  report <- file.path(withr::local_tempdir(), "dereference.csv")
  stopped <- tryCatch(
    verify_sdp_semantic_iris(
      pkg, report_path = report,
      requester = function(iri) list(status = 200L, final_url = iri),
      sleep_fn = function(seconds) NULL
    ),
    error = function(cnd) cnd
  )
  expect_s3_class(stopped, "error")
  expect_match(flat(stopped), named, fixed = TRUE)
  expect_no_match(flat(stopped), "input string", fixed = TRUE)
  expect_false(file.exists(report))

  # Validation still gives its warning, in both modes, and does not refuse the
  # package for the form of this file (`.ms_shared_term_findings()` says why).
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = paste("require_iris =", require_iris))
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      paste0(
        "The reviewed semantic selections were not checked against the smn and ",
        "gcdfo term lists: ", named
      ),
      fixed = TRUE, info = paste("require_iris =", require_iris)
    )
  }

  # `review_metadata()` does not come to the collector with such a cell. It
  # reads each metadata CSV with the reader of a package, and that reader
  # stops on text that is not UTF-8 (B-543). Its stop names the file, the
  # column and the row.
  listed <- gold_standard_copy()
  dictionary <- file.path(listed, "metadata", "column_dictionary.csv")
  write_stray_byte(dictionary, "returnYear", offset = 2L)
  # POSITIVE CONTROL: the byte is in `term_iri` of the fifth row, and in no
  # other cell.
  rows <- .ms_read_metadata_csv(dictionary, valid_utf8 = FALSE)
  expect_identical(which(!validUTF8(rows$term_iri)), 5L)
  expect_identical(c(rows$table_id[[5]], rows$column_name[[5]]), c("escapement", "ANALYSIS_YR"))
  reviewed <- tryCatch(review_metadata(listed), error = function(cnd) cnd)
  expect_s3_class(reviewed, "metasalmon_invalid_utf8")
  expect_match(flat(reviewed), "column_dictionary.csv' has text that is not valid UTF-8", fixed = TRUE)
  expect_match(flat(reviewed), "Column term_iri, row 5 below the header", fixed = TRUE)
  expect_no_match(flat(reviewed), "IRI cell", fixed = TRUE)

  # The collector itself. Every such cell of the kept rows is named, by the row
  # of the file. A row that is left out is not, and neither is a kept cell with
  # no value.
  stray <- rawToChar(as.raw(c(0x68, 0x74, 0x74, 0x70, 0x3a, 0x2f, 0x2f, 0x78, 0x2f, 0xc9)))
  Encoding(stray) <- "UTF-8"
  frame <- tibble::tibble(
    table_id = c("a", "b{c", "d", "e", "f"),
    iri = c(stray, stray, "https://example.org/a", NA, stray)
  )
  collect <- function(keep, rows = frame) {
    .ms_semantic_iri_cells(
      rows, "iri", "ledger.csv", separator = NULL, id_fields = "table_id", keep = keep
    )
  }
  several <- tryCatch(collect(c(FALSE, TRUE, TRUE, TRUE, TRUE)), error = function(cnd) cnd)
  expect_s3_class(several, "error")
  # The brace of the user's text is printed, and is not read as cli code.
  expect_match(
    flat(several),
    paste0(
      "2 IRI cells hold text that is not UTF-8, so they cannot be read. ",
      "x ledger.csv row 2 (table_id=b{c) field iri ",
      "x ledger.csv row 5 (table_id=f) field iri"
    ),
    fixed = TRUE
  )
  expect_no_match(flat(several), "row 1", fixed = TRUE)
  # Where the column that identifies the row has such a byte too, the row is
  # named by its number alone.
  frame$table_id[[5]] <- stray
  alone <- tryCatch(collect(c(FALSE, FALSE, TRUE, TRUE, TRUE)), error = function(cnd) cnd)
  expect_match(flat(alone), "x ledger.csv row 5 field iri", fixed = TRUE)
  # Text that is marked as Latin-1 is not such a byte: R translates it, and the
  # collection did not stop on it before.
  latin1 <- "https://example.org/caf\xe9"
  Encoding(latin1) <- "latin1"
  expect_identical(
    collect(TRUE, tibble::tibble(table_id = "a", iri = latin1))$iri,
    "https://example.org/caf\u00e9"
  )
})

test_that("a row is named only where a finding reports its cell", {
  # The collectors return each IRI with a function that names its row, and do
  # not call it. A package with nothing wrong pays for no name, and neither
  # does the dereference report.
  named <- 0L
  name_row <- .ms_validation_row_context
  local_mocked_bindings(.ms_validation_row_context = function(...) {
    named <<- named + 1L
    name_row(...)
  })
  good <- gold_standard_copy()
  expect_gt(length(.ms_selected_sdp_semantic_iris(good)), 10L)
  expect_identical(nrow(.ms_shared_term_findings(good)), 0L)
  expect_identical(named, 0L)

  # POSITIVE CONTROL: the count hears a name, once for the one cell reported.
  bad <- gold_standard_copy()
  set_sdp_column(bad, "WATERBODY", table = "escapement", term_iri = smn_term("NoSuchTerm"), quiet = TRUE)
  findings <- .ms_shared_term_findings(bad)
  expect_identical(nrow(findings), 1L)
  expect_match(findings$message, "(table_id=escapement, column_name=WATERBODY) field term_iri", fixed = TRUE)
  expect_identical(named, 1L)
})

test_that("a vocabulary evidence file that cannot be read is reported as not checked, and is never a refusal", {
  # Nothing else in validation reads metadata/semantic_vocabulary.csv, so a
  # package with one that R cannot process passed before this item. It still
  # does, and the warning names the file.
  pkg <- gold_standard_copy()
  evidence <- file.path(pkg, "metadata", "semantic_vocabulary.csv")
  writeLines(c("iri,label", "https://example.org/cafe,Coffee"), evidence)
  # POSITIVE CONTROL: the file is read, and it is judged when it can be.
  expect_identical(nrow(.ms_shared_term_findings(pkg)), 0L)
  writeLines(c("iri,label", paste0(smn_term("NoSuchTerm"), ",Invented")), evidence)
  expect_match(
    validation_outcome(pkg, require_iris = TRUE)$error,
    paste0("metadata/semantic_vocabulary.csv row 1 field iri: ", smn_term("NoSuchTerm"), " is not in the list"),
    fixed = TRUE
  )

  writeLines(c("iri,label", "https://example.org/cafe,Coffee"), evidence)
  write_stray_byte(evidence, "cafe", offset = 3L)
  for (require_iris in c(FALSE, TRUE)) {
    outcome <- validation_outcome(pkg, require_iris = require_iris)
    expect_null(outcome$error, info = paste("require_iris =", require_iris))
    expect_length(outcome$warnings, 1L)
    expect_match(
      outcome$warnings,
      "metadata/semantic_vocabulary.csv was not checked against the smn and gcdfo term lists: ",
      fixed = TRUE, info = paste("require_iris =", require_iris)
    )
  }
  # The other sources are still judged.
  set_sdp_column(pkg, "WATERBODY", table = "escapement", term_iri = smn_term("NoSuchTerm"), quiet = TRUE)
  refused <- validation_outcome(pkg, require_iris = TRUE)
  expect_match(refused$error, "field term_iri: https://w3id.org/smn/NoSuchTerm is not in the list", fixed = TRUE)
  # The dereference report keeps its own behaviour for the same file: it
  # stops, and names the cell.
  expect_error(
    .ms_selected_sdp_semantic_iris(pkg),
    "metadata/semantic_vocabulary.csv row 1 field iri", fixed = TRUE
  )
})

# --------------------------------------------------------------------------
# What the package itself shows a reader
# --------------------------------------------------------------------------

test_that("the documentation names only terms that are in the list", {
  # Until this item the README showed https://w3id.org/smn/SpawnerAbundance,
  # which no release of smn has held. A term in an example is copied into
  # packages, so every full smn or gcdfo IRI in the text a user reads must be
  # one that validation accepts.
  root <- testthat::test_path("..", "..")
  testthat::skip_if_not(
    file.exists(file.path(root, "README.md")) && dir.exists(file.path(root, "vignettes")),
    "README.md and vignettes/ are not in a built package; this runs in a source checkout"
  )
  files <- c(
    file.path(root, "README.md"),
    list.files(file.path(root, "vignettes"), pattern = "[.](Rmd|qmd|md)$", full.names = TRUE),
    list.files(file.path(root, "R"), pattern = "[.]R$", full.names = TRUE),
    list.files(file.path(root, "man"), pattern = "[.]Rd$", full.names = TRUE)
  )
  # NEWS.md is left out: an entry is the record of a release and may name a
  # term as it was then.
  text <- unlist(lapply(files, function(file) {
    lines <- readLines(file, warn = FALSE, encoding = "UTF-8")
    stats::setNames(lines, sprintf("%s:%d", basename(file), seq_along(lines)))
  }))
  pattern <- "https?://w3id[.]org/(smn|gcdfo/salmon)[/#][A-Za-z0-9._~/#%-]*[A-Za-z0-9_]"
  found <- regmatches(text, gregexpr(pattern, text))
  cited <- tibble::tibble(
    at = rep(names(text), lengths(found)),
    iri = unlist(found, use.names = FALSE)
  )
  # POSITIVE CONTROL: the scan reads the README's example.
  expect_true(any(startsWith(cited$at, "README.md:") & cited$iri == gcdfo_term("SpawnerAbundance")))
  expect_gt(nrow(cited), 20L)

  problems <- .ms_shared_term_problems(cited$iri)
  wrong <- !is.na(problems$outcome)
  # One address in the package's own code is the start of other addresses and
  # not a term a reader copies: R/term_search_smn.R joins a module's name to
  # https://w3id.org/smn/modules. Standing alone it has no further segment, so
  # the list judges it as a name and does not find it.
  # RETIRES WHEN: R/term_search_smn.R stops building the module addresses from
  # that string.
  explained <- startsWith(cited$at, "term_search_smn.R:") & cited$iri == "https://w3id.org/smn/modules"
  # POSITIVE CONTROL: the allowance still has something to allow, so it cannot
  # outlive its reason unnoticed.
  expect_true(any(explained))
  expect_identical(
    sprintf("%s %s (%s)", cited$at, cited$iri, problems$outcome)[wrong & !explained],
    character()
  )
})
