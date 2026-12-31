# The rules that ask a shared vocabulary a question (hub item B-48).
#
# `methods_are_sosa_procedures` and `row_varying_procedures_use_codes` ask
# whether an IRI reaches a resource typed sosa:Procedure by a skos:broader path
# of zero or more steps. No IRI shape answers that; the vocabulary does. The
# rule text in `sdp.rules.yaml` is the authority for the reading, and
# `docs/adr/0002-sosa-procedure-reachability.md` in the specification's
# repository for its reasons.
#
# WHERE THE VOCABULARY IS READ FROM: the published smn and gcdfo, fetched as
# `find_terms()` fetches them and cached for the session. So a verdict is about
# the vocabulary as published on the day, and a run without a network cannot
# reach one, which it reports.
#
# The list of terms that ships in `inst/extdata` (hub item B-461,
# `R/shared-vocabulary-terms.R`) does not answer these rules. It says that a
# term exists and has neither its rdf:type nor its skos:broader, and a rule
# here needs both.
#
# *The "unresolved" outcome retires when* a pinned snapshot of smn and gcdfo
# that carries each term's types and its skos:broader ships in `inst/extdata`:
# every namespace is then either readable or outside the specification's
# knowledge. The term list is not that snapshot, and no hub item asks for one
# yet.

.ms_sosa_procedure <- "http://www.w3.org/ns/sosa/Procedure"
.ms_iop_statistical_modifier <- "https://w3id.org/iadopt/ont/StatisticalModifier"

# The Hyatt (1997) estimate types, which the rule names: they grade an estimate
# and say nothing about how it was made, so nothing under this concept is a
# method, whatever else it reaches.
.ms_estimate_type_concept <- "https://w3id.org/gcdfo/salmon#EstimateType"

# skos:semanticRelation and its sub-properties in SKOS. Each has domain and
# range skos:Concept, so an edge from one to an OWL class types the class as a
# concept and says nothing about a Procedure. Neither vocabulary declares a
# sub-property of its own; one that did would have to be read from it.
.ms_skos_semantic_relations <- c(
  "semanticRelation", "broader", "narrower", "related", "broaderTransitive",
  "narrowerTransitive", "mappingRelation", "closeMatch", "exactMatch",
  "broadMatch", "narrowMatch", "relatedMatch"
)

# --------------------------------------------------------------------------
# Reading a vocabulary
# --------------------------------------------------------------------------

.ms_vocabulary_graph_caches <- list(
  smn = new.env(parent = emptyenv()),
  gcdfo = new.env(parent = emptyenv())
)

# Stops unless `doc`, parsed RDF/XML, is the document of `vocabulary` (hub item
# B-524). An address can answer HTTP 200 with something else, and a document
# that is read as the vocabulary and holds none of its terms says that every
# term is absent: a real method was refused in both modes, and a search
# reported success with no result. Three such answers are known:
#
#   only the ontology header   smn published its release 0.0.0 so
#   a web page                 it can be well-formed XML, and it has no subject
#   the other vocabulary       each restates terms of the other
#
# TWO RULES, each measured on every `gcdfo.owl` and `smn.owl` that the two
# repositories hold (their main branches and all release files, 2026-12-25):
#
# 1. At least one subject other than an ontology header is in the namespace of
#    the vocabulary. One subject is not enough to tell the vocabularies apart:
#    smn has held one gcdfo subject since 0.0.3, and gcdfo holds about forty of
#    smn's.
# 2. When the document declares an ontology, one that it declares is in the
#    namespace of the vocabulary. Every published file declares exactly one,
#    its own. The share of subjects in each namespace would decide the same
#    files today, and would refuse a real gcdfo release once gcdfo restates
#    more smn terms than it keeps of its own.
#
# A document with no header at all passes the second rule: no header is no
# evidence that the document is another ontology, and no published file is
# without one.
#
# The search indexes (`.gcdfo_term_index()`, and the RDF/XML that
# `.smn_term_index()` falls back to) and the validator's graph below all ask
# this, so they cannot disagree about whether an answer is the vocabulary.
# The messages go into a search diagnostic and a validation finding as text.
.ms_require_vocabulary_document <- function(doc, vocabulary) {
  ns <- .ms_rdfxml_ns()
  pattern <- .ms_shared_vocabulary_sources()[[vocabulary]]$iri_pattern
  about <- function(xpath) {
    xml2::xml_attr(xml2::xml_find_all(doc, xpath, ns), "rdf:about", ns)
  }
  # A header is written as an `owl:Ontology` element, or as another element
  # with that type. A subject can be spread over several elements, so a subject
  # is a header when any element says so.
  ontologies <- unique(about(paste0(
    "/rdf:RDF/*[@rdf:about][self::owl:Ontology or ",
    "rdf:type/@rdf:resource = 'http://www.w3.org/2002/07/owl#Ontology']"
  )))
  terms <- setdiff(about("/rdf:RDF/*[@rdf:about]"), ontologies)
  if (!any(grepl(pattern, terms))) {
    stop(sprintf(
      "the document that answered declares no term of the %s vocabulary", vocabulary
    ))
  }
  if (length(ontologies) > 0L && !any(grepl(pattern, ontologies))) {
    stop(sprintf(
      "the document that answered is another ontology (%s), and not the %s vocabulary",
      paste(sort(ontologies, method = "radix"), collapse = ", "), vocabulary
    ))
  }
  invisible(doc)
}

# The parts of one vocabulary the rules ask about, from RDF/XML in the shape
# both ontologies publish: a flat list of subjects under `rdf:RDF`, every object
# an `rdf:resource`. `.parse_salmon_rdfxml()` reads the same files for search
# and cannot answer here: it joins broader and superclass parents, and drops a
# type written as the element's own name. With `vocabulary`, the document must
# be that vocabulary's (`.ms_require_vocabulary_document()`).
.ms_read_vocabulary_graph <- function(path, vocabulary = NULL) {
  doc <- xml2::read_xml(path)
  ns <- .ms_rdfxml_ns()
  subjects <- xml2::xml_find_all(doc, "/rdf:RDF/*[@rdf:about]", ns)
  if (length(subjects) == 0L) {
    stop("the document has no terms in it")
  }
  if (!is.null(vocabulary)) {
    .ms_require_vocabulary_document(doc, vocabulary)
  }
  about <- xml2::xml_attr(subjects, "rdf:about", ns)
  element <- xml2::xml_find_chr(
    subjects, "concat(namespace-uri(.), local-name(.))"
  )
  written <- element != paste0(ns[["rdf"]], "Description")

  resources <- function(xpath) {
    nodes <- xml2::xml_find_all(doc, xpath, ns)
    list(
      subject = xml2::xml_find_chr(nodes, "string(../@rdf:about)", ns),
      property = xml2::xml_name(nodes),
      object = xml2::xml_attr(nodes, "rdf:resource", ns)
    )
  }
  types <- resources("/rdf:RDF/*[@rdf:about]/rdf:type[@rdf:resource]")
  relations <- resources("/rdf:RDF/*[@rdf:about]/skos:*[@rdf:resource]")
  related <- relations$property %in% .ms_skos_semantic_relations

  list(
    types = split(c(element[written], types$object), c(about[written], types$subject)),
    relations = tibble::tibble(
      subject = relations$subject[related],
      property = relations$property[related],
      object = relations$object[related]
    )
  )
}

# Ten seconds for each address, where a search waits 30: a network that accepts a
# connection and then sends nothing costs the whole timeout at up to three
# addresses, on every validation, because only a success is cached. The larger
# file is 42 kB compressed, so a slow link still has time for it.
#
# An answer that is not the vocabulary stops the read, as an address that does
# not answer does. So nothing is cached, the next validation asks again, and
# the IRI is reported as not checked and not as absent.
.ms_vocabulary_graph <- function(vocabulary) {
  .ms_cached_term_index(.ms_vocabulary_graph_caches[[vocabulary]], FALSE, function() {
    .ms_read_vocabulary_graph(
      .ms_fetch_vocabulary_rdfxml(vocabulary, timeout_seconds = 10),
      vocabulary = vocabulary
    )
  })
}

# The shared vocabulary an IRI's namespace belongs to, or NA.
.ms_shared_vocabulary_of <- function(iri) {
  sources <- .ms_shared_vocabulary_sources()
  owns <- vapply(
    sources, function(source) grepl(source$iri_pattern, iri), logical(1)
  )
  if (any(owns)) names(sources)[owns][[1]] else NA_character_
}

# The vocabularies one validation reads. Each is read when an IRI first needs
# it, so a package that names no method reads none, and one that cannot be read
# is asked for once rather than once per IRI.
.ms_vocabulary_reader <- function() {
  graphs <- list()
  read <- function(vocabulary) {
    if (is.null(graphs[[vocabulary]])) {
      graphs[[vocabulary]] <<- tryCatch(
        .ms_vocabulary_graph(vocabulary),
        error = function(cnd) {
          list(error = .ms_redact_secrets(conditionMessage(cnd)))
        }
      )
    }
    graphs[[vocabulary]]
  }
  list(
    read = read,
    # What the vocabularies read so far say about a resource. Either one may
    # restate a term of the other's.
    types = function(iri) {
      unlist(purrr::map(graphs, ~ .x$types[[iri]]), use.names = FALSE)
    },
    relations = function(iri) {
      dplyr::bind_rows(purrr::map(graphs, function(graph) {
        graph$relations[graph$relations$subject == iri, , drop = FALSE]
      }))
    }
  )
}

# --------------------------------------------------------------------------
# The question
# --------------------------------------------------------------------------

.ms_is_class <- function(iri, reader) {
  identical(iri, .ms_sosa_procedure) || any(
    c(
      "http://www.w3.org/2002/07/owl#Class",
      "http://www.w3.org/2000/01/rdf-schema#Class"
    ) %in% reader$types(iri)
  )
}

# Whether `iri` reaches a resource typed `target` by zero or more skos:broader
# steps. Returns the outcome and, for anything but "reached", why:
#
#   absent       the vocabulary that owns the namespace does not declare the IRI,
#                or mentions it without a type, which neither does for its own
#   unreachable  it does, and no path ends at a typed resource
#   unresolved   a vocabulary that would have decided it could not be read
.ms_vocabulary_reach <- function(iri, target, reader) {
  outcome <- function(outcome, detail = NA_character_) {
    list(outcome = outcome, detail = detail)
  }
  unread <- function(node) {
    vocabulary <- .ms_shared_vocabulary_of(node)
    named <- if (identical(node, iri)) "it" else node
    if (is.na(vocabulary)) {
      return(sprintf(
        "was not checked: %s is not in a vocabulary metasalmon reads (%s).",
        named, paste(names(.ms_shared_vocabulary_sources()), collapse = ", ")
      ))
    }
    error <- reader$read(vocabulary)$error
    if (is.null(error)) {
      return(NULL)
    }
    sprintf(
      "was not checked: the %s vocabulary, which decides %s, could not be read (%s).",
      vocabulary, named, error
    )
  }

  blocked <- unread(iri)
  if (!is.null(blocked)) {
    return(outcome("unresolved", blocked))
  }
  home <- .ms_shared_vocabulary_of(iri)
  if (is.null(reader$read(home)$types[[iri]])) {
    return(outcome("absent", sprintf(
      "is absent: the %s vocabulary was read and does not declare it.", home
    )))
  }

  refused <- character()
  blocked <- NULL
  reached <- FALSE
  seen <- character()
  waiting <- iri
  while (length(waiting) > 0L) {
    node <- waiting[[1]]
    waiting <- waiting[-1]
    if (node %in% seen) {
      next
    }
    seen <- c(seen, node)
    if (identical(node, .ms_estimate_type_concept)) {
      # Ends the search, not the path: no other ancestor redeems it, and neither
      # does a type of its own.
      return(outcome(
        "unreachable",
        "is a Hyatt estimate type, which grades an estimate and does not say how it was made."
      ))
    }
    reached <- reached || target %in% reader$types(node)
    if (!reached) {
      reason <- unread(node)
      if (!is.null(reason)) {
        blocked <- blocked %||% reason
        next
      }
      # Asking read the vocabulary the node belongs to.
      reached <- target %in% reader$types(node)
    }
    # Once a typed resource is reached nothing more is read. The walk goes on
    # over what is already in hand, for the estimate types alone.
    relations <- reader$relations(node)
    to_class <- vapply(
      relations$object, .ms_is_class, logical(1),
      reader = reader, USE.NAMES = FALSE
    )
    refused <- c(refused, sprintf(
      "%s skos:%s %s", node, relations$property[to_class], relations$object[to_class]
    ))
    waiting <- c(
      waiting, relations$object[relations$property == "broader" & !to_class]
    )
  }

  if (reached) {
    return(outcome("reached"))
  }
  if (!is.null(blocked)) {
    return(outcome("unresolved", blocked))
  }
  outcome("unreachable", paste0(
    sprintf(
      "is unreachable: the %s vocabulary declares it, and no skos:broader path from it ends at a resource typed %s.",
      home, target
    ),
    if (length(refused) > 0L) {
      sprintf(
        " An edge to an OWL class does not count: %s.",
        paste(unique(refused), collapse = "; ")
      )
    }
  ))
}

# --------------------------------------------------------------------------
# The metadata-stage checks
# --------------------------------------------------------------------------
#
# `context` is `list(package, path, reader)`.

# One finding for each cell of `frame[[field]]` whose IRI falls short. Cells
# another check reports are left to it: a blank one, a REVIEW marker, and text
# that is not an absolute IRI (for a modifier, that check runs only under
# `require_iris = TRUE`). `unresolved` is the level of an IRI that could not be
# decided, given the IRI. `rows` limits the check to those rows of `frame`. It
# is not done by passing a part of the frame, because a finding names a row by
# its number in the file.
#
# An IRI that its vocabulary does not declare is refused in every mode, and
# the vocabulary cannot say more than that. The shipped term list can: which
# version it was built from, that a term is retired, or which IRI to write
# (hub item B-461). So an "absent" message ends with what the list says.
.ms_vocabulary_findings <- function(frame, field, source, id_fields, target,
                                    reader, unresolved = function(iri) "strict",
                                    rows = NULL) {
  if (!is.data.frame(frame) || !field %in% names(frame)) {
    return(NULL)
  }
  values <- as.character(frame[[field]])
  held <- which(.ms_sdp_extension_is_absolute_iri(values))
  if (!is.null(rows)) {
    held <- intersect(held, rows)
  }
  purrr::map(held, function(row) {
    iri <- values[[row]]
    result <- .ms_vocabulary_reach(iri, target, reader)
    if (identical(result$outcome, "reached")) {
      return(NULL)
    }
    listed <- if (identical(result$outcome, "absent")) .ms_shared_term_note(iri) else ""
    .ms_sdp_rule_findings(
      paste0(
        .ms_sdp_iri_cell_text(
          paste(source, .ms_validation_row_context(frame, row, id_fields)), field, iri
        ),
        " ", result$detail, listed
      ),
      if (identical(result$outcome, "unresolved")) unresolved(iri) else "error",
      result$outcome
    )
  }) |>
    dplyr::bind_rows()
}

# The level of an undecided IRI in a field whose value may come from outside the
# shared vocabularies: one from outside is reported and accepted. One in a
# vocabulary's own namespace is that vocabulary's to settle, so failing to read
# the vocabulary is not a pass.
.ms_unresolved_accepts_outside <- function(iri) {
  if (is.na(.ms_shared_vocabulary_of(iri))) "warning" else "strict"
}

# The rule leaves column_dictionary.csv no method field, and nothing reads one
# there, so a value in it is a method the package fails to record. An empty
# column, which a package written for sdp-0.2.0 can still have, records none.
.ms_check_dictionary_method <- function(dictionary) {
  if (!"method_iri" %in% names(dictionary)) {
    return(NULL)
  }
  rows <- which(!.ms_sdp_extension_is_blank(dictionary$method_iri))
  if (length(rows) == 0L) {
    return(NULL)
  }
  .ms_sdp_rule_findings(
    sprintf(
      "metadata/column_dictionary.csv records a method_iri for %s, a field sdp-0.3.0 removed. Run `migrate_sdp_methods()` to move it.",
      paste(
        dictionary$table_id[rows], dictionary$column_name[rows],
        sep = ".", collapse = ", "
      )
    ),
    "error", "misplaced"
  )
}

.ms_check_method_placements <- function(context) {
  package <- context$package
  tables <- list("metadata/tables.csv", c("table_id", "file_name"))
  dataset <- list("metadata/dataset.csv", "dataset_id")
  malformed <- dplyr::bind_rows(
    .ms_collect_placement_iri_issues(package$tables, tables[[1]], tables[[2]]),
    .ms_collect_placement_iri_issues(
      package$dataset, dataset[[1]], dataset[[2]],
      fields = "protocol_iri"
    )
  )
  # THE RULE AND THE FIELD DISAGREE ABOUT A PROTOCOL, and this follows both as
  # far as they agree. The rule holds "every method or protocol IRI" to a shared
  # vocabulary; the `protocol_iri` field is defined as "IRI (DOI or stable URL)
  # of the documented protocol", which no vocabulary declares. So a protocol in
  # a vocabulary's own namespace is held to the rule, and one outside is
  # reported as unchecked without being refused.
  # *Retires when* the specification says which of the two it means.
  check <- function(frame, place, field, ...) {
    .ms_vocabulary_findings(
      frame, field, place[[1]], place[[2]], .ms_sosa_procedure, context$reader, ...
    )
  }
  dplyr::bind_rows(
    if (nrow(malformed) > 0L) {
      .ms_sdp_rule_findings(malformed$message, "strict", "malformed")
    },
    .ms_check_dictionary_method(package$dictionary),
    check(package$tables, tables, "method_iri"),
    check(package$tables, tables, "protocol_iri", unresolved = .ms_unresolved_accepts_outside),
    check(package$dataset, dataset, "protocol_iri", unresolved = .ms_unresolved_accepts_outside)
  )
}

.ms_check_procedure_code_terms <- function(context) {
  codes <- context$package$codes
  components <- context$components
  if (is.null(codes) || is.null(components)) {
    return(NULL)
  }
  bound <- components[
    .ms_sdp_observation_uses_procedure(components), , drop = FALSE
  ]
  .ms_vocabulary_findings(
    codes, "term_iri", "metadata/codes.csv",
    c("table_id", "column_name", "code_value"),
    .ms_sosa_procedure, context$reader,
    rows = which(
      .ms_sdp_observation_column_key(codes) %in%
        .ms_sdp_observation_column_key(bound)
    )
  )
}

# smn holds the RECOMMENDED modifiers, so a modifier from another vocabulary is
# unchecked and allowed in every mode.
.ms_check_modifier_concepts <- function(context) {
  .ms_vocabulary_findings(
    context$package$dictionary, "statistical_modifier_iri",
    "metadata/column_dictionary.csv", c("table_id", "column_name"),
    .ms_iop_statistical_modifier, context$reader,
    unresolved = .ms_unresolved_accepts_outside
  )
}
