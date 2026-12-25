# The smn and gcdfo terms that metasalmon knows without a network (hub item
# B-461).
#
# WHY A LIST: https://w3id.org/smn/<anything> and
# https://w3id.org/gcdfo/salmon#<anything> answer HTTP 200, because each site
# serves the whole ontology for any name. So `verify_sdp_semantic_iris()`, which
# asks only whether an address answers, cannot tell a term from an invented one
# (measured 2026-12-23; the package's own README showed an smn term that does
# not exist). Validation asks this list instead, and makes no request to do it.
#
# WHAT IS SHIPPED: `inst/extdata/shared-vocabulary-terms.csv` has one row for
# each term, with its IRI, its label, its kind and whether it is retired. The
# manifest beside it, `shared-vocabulary-terms.json`, names each vocabulary's
# version, the source files with their commits and SHA-256 values, and the
# SHA-256 of the CSV. `scripts/build-shared-vocabulary-terms.py` writes both from
# pinned sources, and says there which terms are in the list and why. Neither
# file is edited by hand: metasalmonpy's half (hub item B-462) reads the same
# bytes.
#
# WHAT THE LIST DOES NOT ANSWER: whether a term is the right KIND of thing for
# the field that names it. The list has no rdf:type and no skos:broader, so the
# rules that ask whether a method reaches a sosa:Procedure still read the
# published vocabulary (`R/vocabulary-graph.R`).
#
# A LIST GOES OUT OF DATE, and that is the cost of it. A term that a vocabulary
# gains after the list was built is refused by strict validation until
# metasalmon ships a new list, and the message says so. That can happen on any
# day, for both vocabularies, and `find_terms()` would then offer a term that
# validation refuses. gcdfo's address serves its main branch and not a release.
# `find_terms()` reads smn from its module addresses (`.smn_module_urls()`),
# and those redirect to the main branch of smn's repository and not to the
# release that the list names. Measured 2026-12-24, when both main branches
# were at the commits that the list was built from.
#
# *Retires when* both sites answer 404 for a name that the vocabulary does not
# declare. Validation can then ask them, and a term is never newer than the
# answer.

.ms_shared_term_list_cache <- new.env(parent = emptyenv())

# The list, read once in a session: for each vocabulary its version, its terms
# and the names of the ontology documents that sit where a term name would.
.ms_shared_term_list <- function() {
  .ms_cached_term_index(.ms_shared_term_list_cache, FALSE, function() {
    .ms_read_shared_term_list(system.file(
      "extdata", "shared-vocabulary-terms.json",
      package = "metasalmon", mustWork = TRUE
    ))
  })
}

# The hash is checked on every read, and not only by a test, because the list
# decides what strict validation refuses: a terms file with a row added would
# pass an invented term, and one with a row lost would refuse a real one, and
# neither would say why. A file that differs is not repaired or read in part.
.ms_read_shared_term_list <- function(manifest_path) {
  manifest <- jsonlite::read_json(manifest_path)
  path <- file.path(dirname(manifest_path), manifest$terms_file)
  bytes <- readBin(path, "raw", file.size(path))
  found <- digest::digest(bytes, algo = "sha256", serialize = FALSE)
  if (!identical(found, manifest$terms_sha256)) {
    cli::cli_abort(c(
      "The list of smn and gcdfo terms at {.path {path}} is not the one metasalmon shipped.",
      "x" = "Expected SHA-256 {.val {manifest$terms_sha256}}; the file has {.val {found}}.",
      "i" = "Install metasalmon again."
    ))
  }
  terms <- readr::read_csv(
    bytes, col_types = "cccl", na = character(), progress = FALSE
  )
  lapply(manifest$vocabularies, function(vocabulary) {
    own <- terms[startsWith(terms$iri, vocabulary$namespace), , drop = FALSE]
    own$name <- substring(own$iri, nchar(vocabulary$namespace) + 1L)
    list(
      version = vocabulary$version,
      terms = own,
      ontologies = basename(as.character(unlist(vocabulary$ontology_iris)))
    )
  })
}

# --------------------------------------------------------------------------
# Which IRIs the list is asked about
# --------------------------------------------------------------------------
#
# A term of smn is https://w3id.org/smn/<name>, and a term of gcdfo is
# https://w3id.org/gcdfo/salmon#<name>. An IRI spelled exactly so is looked up.
#
# THE RISK IS THE IRI THAT IS NEARLY SO. `http://` for `https://`, another
# letter case, `smn#Stock`, a trailing slash, `St%6Fck` and the CURIE
# `smn:Stock` all look like smn terms to a reader, and all would pass as "not an
# smn IRI" if only the exact namespace were recognized. So each pattern below
# takes the spellings of the place where a vocabulary's terms are that a reader
# takes for that place, and what follows it is then either a term spelled
# exactly, another spelling of a term (refused, and the message gives the exact
# IRI), or a name that the list does not hold (refused). The spellings that are
# known to pass are the "KNOWN LIMITS" of
# `tests/testthat/test-shared-vocabulary-terms.R`.
#
# A CURIE is here because `.ms_absolute_iri_shape()` takes `smn:Stock` for an
# absolute IRI, so no other check refuses one in an IRI field. A value with no
# scheme, such as `w3id.org/smn/Stock`, is not: that check refuses it.
#
# The site, in the spellings that still name it: one slash or none after the
# scheme (`https:/w3id.org/...` is an absolute IRI to that check, and the curl
# command requests the real address for it), a user part, `www.`, a dot after
# the host, a port. The patterns are lower case. They are matched against text
# that `.ms_ascii_lower()` has lowered and never with `ignore.case`, which
# follows the locale as `tolower()` does: in a Turkish locale `W3ID.ORG` did
# not match.
.ms_shared_term_site <- "^https?:/*([^/?#]*@)?(www[.])?w3id[.]org[.]?(:[0-9]+)?/+"

.ms_shared_term_forms <- c(
  smn = paste0("(", .ms_shared_term_site, "smn[/#]+|^smn:)"),
  # gcdfo's terms are below `gcdfo/salmon`. A fragment on `gcdfo` itself, with
  # `salmon` left out, is a term position too: https://w3id.org/gcdfo answers
  # 200, so no request refuses `gcdfo#NoSuchTerm`. A path below `gcdfo` that is not
  # `salmon` is not one. It may be another ontology of gcdfo's, and
  # https://w3id.org/gcdfo/<name> answered 404 on 2026-12-24.
  gcdfo = paste0("(", .ms_shared_term_site, "gcdfo(/+salmon[/#]+|/*#[/#]*)|^gcdfo:)")
)

# The sentence that tells the reader of an unlisted name what the list cannot
# know. `.ms_shared_term_note()` leaves it out where it cannot be true.
.ms_shared_term_newer <- "If the term is newer than the list, update metasalmon."

# Decode the percent-encoded printable ASCII characters of each value, so that
# `St%6Fck` is compared as `Stock` and `salmon%23Stock` as `salmon#Stock`. A
# value that was encoded twice is decoded twice: each pass makes it shorter, so
# the loop ends.
.ms_percent_decode <- function(x) {
  code <- "%(2[1-9A-Fa-f]|[3-6][0-9A-Fa-f]|7[0-9A-Ea-e])"
  while (length(encoded <- grep(code, x)) > 0L) {
    found <- gregexpr(code, x[encoded])
    regmatches(x[encoded], found) <- lapply(regmatches(x[encoded], found), function(codes) {
      rawToChar(as.raw(strtoi(substring(codes, 2L), 16L)), multiple = TRUE)
    })
  }
  x
}

# Names and the site are compared without regard to letter case, and
# `tolower()` follows the locale: in a Turkish locale it does not map "I" to
# "i". `chartr()` maps the 26 letters and nothing else, in every locale.
.ms_ascii_lower <- function(x) {
  chartr("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", x)
}

# What is wrong with each IRI, one row for each, in the order given:
#
#   outcome    NA          nothing: a term in the list as the list spells it,
#                          or an IRI the list is not asked about
#              "unlisted"  an smn or gcdfo term position, and the list has no
#                          term of that name
#              "respelled" another spelling of a term in the list, current or
#                          retired
#              "retired"   a term in the list that its vocabulary has deprecated
#                          or removed, spelled as the list spells it
#   detail     the rest of a sentence that begins with the IRI, or NA
#
# These are NOT asked about, although they are under a vocabulary's address:
# the ontology itself (`https://w3id.org/smn`, with or without the separator),
# a version of it (`.../smn/0.0.5`), a path below the namespace
# (`.../smn/profile/...`, `.../smn/modules/...`), and an ontology document that
# the manifest names (`.../smn/research`). None is a term of the shared
# vocabulary, the ones below the namespace change on their own schedule, and a
# `vocabulary_iri` may rightly name any of them.
.ms_shared_term_problems <- function(iri, vocabularies = .ms_shared_term_list()) {
  iri <- trimws(as.character(iri))
  outcome <- detail <- rep(NA_character_, length(iri))
  # The spellings are compared with a query dropped and the encoding undone.
  # The look-up of an exact term below uses the value as written, so neither
  # makes an IRI pass that the list does not hold.
  spelled <- sub("[?][^#]*", "", .ms_percent_decode(iri))
  # Lowering changes no length, so a place found in `lowered` is the same
  # place in `spelled`.
  lowered <- .ms_ascii_lower(spelled)

  for (vocabulary in names(vocabularies)) {
    known <- vocabularies[[vocabulary]]
    form <- .ms_shared_term_forms[[vocabulary]]
    at <- grep(form, lowered)
    if (length(at) == 0L) {
      next
    }
    root <- regmatches(lowered[at], regexpr(form, lowered[at]))
    rest <- substring(spelled[at], nchar(root) + 1L)
    name <- sub("/+$", "", sub("#.*$", "", rest))

    # Only a name that follows a slash can be a version, an ontology document
    # or the head of a path. After `#`, and in a CURIE, it is one name: a slash
    # in a fragment does not make a path.
    in_path <- endsWith(root, "/") & !grepl("#", root, fixed = TRUE)
    # The first segment of a path is a plain name. `Stock;https://...`, which
    # is two IRIs in a field that holds one, and `./Stock` are not paths below
    # the namespace, so they stay judged.
    below <- grepl("^[A-Za-z0-9][A-Za-z0-9._~-]*/", name)
    # A version is three numbers, as `.ms_check_release_version()` has it. Both
    # sites send only that form to a release, and answer 404 for a release
    # that does not exist. `smn/2024` and `smn/v2` go where a term name goes
    # and answer 200, so they are judged as names.
    version <- grepl("^[0-9]+[.][0-9]+[.][0-9]+$", name)
    # No term is a fragment of a version or of an ontology document, so with a
    # fragment after it neither is what the IRI names: `smn/research#NoSuch`
    # answers 200 as `smn/research` does.
    whole <- !grepl("#.", rest)
    not_a_term_position <- !nzchar(name) |
      (in_path & (below | (whole & (version | name %in% known$ontologies))))

    exact <- match(iri[at], known$terms$iri)
    near <- match(.ms_ascii_lower(name), .ms_ascii_lower(known$terms$name))
    found <- dplyr::case_when(
      !is.na(exact) & known$terms$retired[exact] ~ "retired",
      !is.na(exact) | not_a_term_position ~ NA_character_,
      !is.na(near) ~ "respelled",
      .default = "unlisted"
    )

    listed <- sprintf("%s %s", vocabulary, known$version)
    # Where the other vocabulary has the term is asked by the name as the list
    # spells it, so that `gcdfo:stock` learns of `smn:Stock`.
    elsewhere <- .ms_shared_term_elsewhere(
      dplyr::coalesce(known$terms$name[near], name),
      vocabularies[names(vocabularies) != vocabulary]
    )
    retired <- sprintf(
      "%s has deprecated or removed it. Choose a current term with `find_terms()`.%s",
      listed, elsewhere
    )
    outcome[at] <- found
    detail[at] <- dplyr::case_when(
      found == "retired" ~ paste("is a retired term:", retired),
      # The exact IRI of a retired term only moves the reader to the next
      # message, so this one says where that leads.
      found == "respelled" & known$terms$retired[near] ~ sprintf(
        "is another spelling of %s, which is a retired term: %s",
        known$terms$iri[near], retired
      ),
      found == "respelled" ~ sprintf(
        "is not the exact IRI of a term in the list that metasalmon ships (%s). Write it as %s.",
        listed, known$terms$iri[near]
      ),
      found == "unlisted" ~ sprintf(
        "is not in the list of %s terms that metasalmon ships (%s). Correct the spelling, or choose a term with `find_terms()`. %s%s",
        vocabulary, listed, .ms_shared_term_newer, elsewhere
      )
    )
  }
  tibble::tibble(outcome = outcome, detail = detail)
}

# What the list adds to a finding that the published vocabulary does not
# declare `iri`: a sentence that begins with "It", after a space, or "". The
# rules that read a published vocabulary (`.ms_vocabulary_findings()`) refuse
# such an IRI in every mode as absent. That message alone does not name the
# list's version, does not say that a term is retired and does not give the
# IRI to write, so it ends with what the list says. The cell is then one issue:
# `.ms_shared_term_findings()` leaves it out.
.ms_shared_term_note <- function(iri) {
  detail <- .ms_shared_term_problems(iri)$detail
  if (is.na(detail)) {
    return("")
  }
  # The vocabulary was read for this validation and does not declare the term,
  # so the term is not newer than the list.
  paste(" It", sub(paste0(" ", .ms_shared_term_newer), "", detail, fixed = TRUE))
}

# A sentence that says which other vocabulary has a current term of each name,
# or "". Terms have moved from gcdfo to smn, and a person who knows a term's
# name does not always know which of the two it is in.
.ms_shared_term_elsewhere <- function(name, others) {
  found <- character(length(name))
  for (other in names(others)) {
    current <- others[[other]]$terms
    current <- current[!current$retired, , drop = FALSE]
    at <- match(name, current$name)
    found[!is.na(at)] <- sprintf(
      " %s has a term of that name: %s.", other, current$iri[at[!is.na(at)]]
    )
  }
  found
}

# --------------------------------------------------------------------------
# The findings of one package
# --------------------------------------------------------------------------

# One cell of package metadata that holds an IRI, as a finding names it. The
# rules that read a published vocabulary (`.ms_vocabulary_findings()`) and the
# findings below both start a message with this text, which is how one cell
# that both report is known to be one cell. The text holds the row number, so
# both must count the rows of the file: `.ms_check_procedure_code_terms()`
# counted the rows of a part of `codes.csv`, and one cell was then two issues.
.ms_sdp_iri_cell_text <- function(place, field, iri) {
  sprintf("%s field %s: %s", place, field, iri)
}

# What the list says about every selected semantic IRI of the package at
# `path`: the cells that `verify_sdp_semantic_iris()` requests, read by the same
# collectors, so the two cannot disagree about which IRIs a package selects.
# Returns the findings as `.ms_sdp_rule_findings()` shapes them:
#
#   level "strict"   an unlisted or respelled IRI: a warning, and refused under
#                    `require_iris = TRUE`
#   level "warning"  a retired term, which was real when the package was
#                    written; and a file that could not be read (below)
#
# `package` is the package as `read_salmon_datapackage()` returned it, for a
# package that has only a descriptor; without it such a package is read again.
# `reported` is the findings of the SDP rule checks. A cell they report as
# absent from the published vocabulary is not reported again: that message
# already ends with what the list says (`.ms_shared_term_note()`), and a person
# corrects one cell.
#
# TWO FILES ARE READ HERE AND BY NOTHING ELSE IN VALIDATION: the
# reviewed-selections ledger and `metadata/semantic_vocabulary.csv`. A package
# can hold either in a form the collector does not read. The ledger's collector
# stops when the file has no `decision` and `iri` columns, and the
# specification's own mixed-grain example has neither; and both stop on text
# that is not UTF-8. For a dereference report that stop is right. Here it
# would refuse a package, with R's own message and no file name, for the form
# of a file that this check does not own. So the reason is reported as a
# warning, in both modes, and the other sources are still judged.
# *That exception retires when* validation itself checks the form of both
# files.
.ms_shared_term_findings <- function(path, package = NULL, reported = NULL) {
  absent <- as.character(reported$message[reported$outcome %in% "absent"])
  # The findings of the cells that `read()` returns. A cell is named only when
  # it has a finding: the collectors say why.
  judged <- function(read) {
    cells <- read()
    problems <- .ms_shared_term_problems(cells$iri)
    bad <- which(!is.na(problems$outcome))
    cell <- .ms_sdp_iri_cell_text(
      .ms_semantic_iri_cell_places(cells[bad, , drop = FALSE]),
      cells$field[bad], cells$iri[bad]
    )
    said <- vapply(
      cell, function(one) any(startsWith(absent, paste0(one, " "))), logical(1),
      USE.NAMES = FALSE
    )
    bad <- bad[!said]
    .ms_sdp_rule_findings(
      paste(cell[!said], problems$detail[bad]),
      # `if_else()`, because `ifelse()` returns a logical vector when nothing
      # was found, and the rows then do not bind.
      dplyr::if_else(problems$outcome[bad] == "retired", "warning", "strict"),
      problems$outcome[bad]
    )
  }
  judged_if_read <- function(read, unread) {
    tryCatch(judged(read), error = function(cnd) {
      reason <- gsub("[[:space:]]+", " ", cli::ansi_strip(conditionMessage(cnd)))
      .ms_sdp_rule_findings(
        sprintf(
          "%s not checked against the smn and gcdfo term lists: %s",
          unread, .ms_redact_secrets(reason)
        ),
        "warning", "unread"
      )
    })
  }
  dplyr::bind_rows(
    judged(function() .ms_sdp_metadata_iri_cells(path, package = package)),
    judged_if_read(
      function() .ms_sdp_vocabulary_iri_cells(path),
      "metadata/semantic_vocabulary.csv was"
    ),
    # `validate_salmon_datapackage()` has validated the mapping sets by now.
    judged(function() .ms_sdp_sssom_iri_cells(path, validate = FALSE)),
    judged_if_read(
      function() .ms_sdp_ledger_iri_cells(path),
      "The reviewed semantic selections were"
    )
  )
}
