# The reading of `methods_are_sosa_procedures` and
# `row_varying_procedures_use_codes` (hub item B-48): a method IRI reaches a
# resource typed sosa:Procedure by a skos:broader path of zero or more steps,
# an edge to an OWL class is refused, and the three ways to fall short -- absent,
# unreachable, unresolved -- are told apart.

procedure <- "http://www.w3.org/ns/sosa/Procedure"

# A vocabulary graph written the way a reader would build it, from RDF/XML in
# the publisher's shape, so these cases go through the parser as well.
vocabulary_graph <- function(body) {
  path <- withr::local_tempfile(fileext = ".owl")
  writeLines(c(
    '<?xml version="1.0"?>',
    '<rdf:RDF xmlns:owl="http://www.w3.org/2002/07/owl#"',
    ' xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"',
    ' xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"',
    ' xmlns:skos="http://www.w3.org/2004/02/skos/core#">',
    body,
    "</rdf:RDF>"
  ), path)
  .ms_read_vocabulary_graph(path)
}

concept <- function(iri, broader = character(), types = character(), more = character()) {
  c(
    sprintf('<owl:NamedIndividual rdf:about="%s">', iri),
    '<rdf:type rdf:resource="http://www.w3.org/2004/02/skos/core#Concept"/>',
    sprintf('<rdf:type rdf:resource="%s"/>', types),
    sprintf('<skos:broader rdf:resource="%s"/>', broader),
    more,
    "</owl:NamedIndividual>"
  )
}

# `graphs` answers for a vocabulary by name; a missing one cannot be read.
reach <- function(iri, graphs, target = procedure) {
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph = function(vocabulary) {
      graphs[[vocabulary]] %||% stop("no route to host {really}")
    }
  )
  .ms_vocabulary_reach(iri, target, .ms_vocabulary_reader())
}

smn <- function(name) paste0("https://w3id.org/smn/", name)
gcdfo <- function(name) paste0("https://w3id.org/gcdfo/salmon#", name)

test_that("a path of zero or more skos:broader steps reaches a typed Procedure", {
  graph <- vocabulary_graph(c(
    concept(smn("Typed"), types = procedure),
    concept(smn("One"), broader = smn("Typed")),
    concept(smn("Two"), broader = smn("One")),
    concept(smn("Forked"), broader = c(smn("DeadEnd"), smn("Two"))),
    concept(smn("DeadEnd"))
  ))
  for (name in c("Typed", "One", "Two", "Forked")) {
    expect_identical(
      reach(smn(name), list(smn = graph))$outcome, "reached", info = name
    )
  }
})

test_that("absent, unreachable and unresolved are three outcomes with three messages", {
  graph <- vocabulary_graph(c(
    concept(smn("Typed"), types = procedure),
    concept(smn("Untyped"), broader = smn("Top")),
    concept(smn("Top"))
  ))
  absent <- reach(smn("NotThere"), list(smn = graph))
  unreachable <- reach(smn("Untyped"), list(smn = graph))
  unread <- reach(smn("Typed"), list())
  elsewhere <- reach("https://example.org/methods/weir", list(smn = graph))

  expect_identical(absent$outcome, "absent")
  expect_identical(unreachable$outcome, "unreachable")
  expect_identical(unread$outcome, "unresolved")
  expect_identical(elsewhere$outcome, "unresolved")

  expect_match(absent$detail, "does not declare it")
  expect_match(unreachable$detail, "no skos:broader path")
  expect_match(unread$detail, "could not be read")
  expect_match(unread$detail, "no route to host")
  expect_match(elsewhere$detail, "not checked")
  expect_length(unique(c(absent$detail, unreachable$detail, unread$detail)), 3L)
})

test_that("an asserted edge to an OWL class is refused by name", {
  owl_class <- '<owl:Class rdf:about="%s"/>'
  graph <- vocabulary_graph(c(
    sprintf(owl_class, procedure),
    # A class that also carries the type: following the edge would pass.
    sprintf('<owl:Class rdf:about="%s">', smn("TypedClass")),
    sprintf('<rdf:type rdf:resource="%s"/>', procedure),
    "</owl:Class>",
    concept(smn("ToProcedure"), broader = procedure),
    concept(smn("ToClass"), broader = smn("TypedClass")),
    concept(smn("Matched"), more = sprintf(
      '<skos:broadMatch rdf:resource="%s"/>', procedure
    )),
    concept(smn("Typed"), types = procedure),
    concept(smn("Both"), broader = c(procedure, smn("Typed")))
  ))
  for (case in list(
    c("ToProcedure", "skos:broader"), c("ToClass", "skos:broader"),
    c("Matched", "skos:broadMatch")
  )) {
    result <- reach(smn(case[[1]]), list(smn = graph))
    expect_identical(result$outcome, "unreachable", info = case[[1]])
    expect_match(result$detail, "OWL class", info = case[[1]])
    expect_match(result$detail, case[[2]], fixed = TRUE, info = case[[1]])
  }
  # The edge is no way to satisfy the rule, and no way to fail it either.
  expect_identical(reach(smn("Both"), list(smn = graph))$outcome, "reached")

  # sosa:Procedure is a class whether or not the vocabulary restates it.
  bare <- vocabulary_graph(concept(smn("ToProcedure"), broader = procedure))
  expect_match(
    reach(smn("ToProcedure"), list(smn = bare))$detail, "OWL class"
  )
})

test_that("a path crosses vocabularies, and a hop that cannot be read is unresolved", {
  # The shape gcdfo 0.0.9 has: the qualifying ancestor is an smn term.
  dfo <- vocabulary_graph(concept(gcdfo("WeirCount"), broader = smn("EnumerationMethod")))
  domain <- vocabulary_graph(concept(smn("EnumerationMethod"), types = procedure))

  expect_identical(
    reach(gcdfo("WeirCount"), list(gcdfo = dfo, smn = domain))$outcome, "reached"
  )
  unread <- reach(gcdfo("WeirCount"), list(gcdfo = dfo))
  expect_identical(unread$outcome, "unresolved")
  expect_match(unread$detail, smn("EnumerationMethod"), fixed = TRUE)

  # Restated in the vocabulary already read, the type needs no second read.
  restated <- vocabulary_graph(c(
    concept(gcdfo("WeirCount"), broader = smn("EnumerationMethod")),
    sprintf('<rdf:Description rdf:about="%s">', smn("EnumerationMethod")),
    sprintf('<rdf:type rdf:resource="%s"/>', procedure),
    "</rdf:Description>"
  ))
  expect_identical(
    reach(gcdfo("WeirCount"), list(gcdfo = restated))$outcome, "reached"
  )
  # Restating a term is not declaring it.
  expect_identical(
    reach(smn("EnumerationMethod"), list(gcdfo = restated, smn = vocabulary_graph(
      concept(smn("Other"))
    )))$outcome,
    "absent"
  )
})

test_that("a Hyatt estimate type is not a method at any path length", {
  # The published types reach nothing typed. This one would, and still fails.
  graph <- vocabulary_graph(c(
    concept(gcdfo("EstimateType"), broader = gcdfo("EstimateMethod")),
    concept(gcdfo("EstimateMethod"), types = procedure),
    concept(gcdfo("Type1"), broader = gcdfo("EstimateType")),
    concept(gcdfo("Type2"), broader = gcdfo("EstimateType"), types = procedure)
  ))
  for (name in c("EstimateType", "Type1", "Type2")) {
    result <- reach(gcdfo(name), list(gcdfo = graph))
    expect_identical(result$outcome, "unreachable", info = name)
    expect_match(result$detail, "estimate type", info = name)
  }
})

test_that("a skos:broader cycle ends", {
  graph <- vocabulary_graph(c(
    concept(smn("A"), broader = smn("B")), concept(smn("B"), broader = smn("A"))
  ))
  expect_identical(reach(smn("A"), list(smn = graph))$outcome, "unreachable")
})

test_that("a document with no terms in it is unread, not a vocabulary of nothing", {
  # An empty parse would otherwise report every method as absent.
  path <- withr::local_tempfile(fileext = ".owl")
  writeLines("<html><body>Not RDF</body></html>", path)
  expect_error(.ms_read_vocabulary_graph(path), "no terms")
})

test_that("a document is the vocabulary by its terms and by the ontology it declares", {
  check <- function(lines, vocabulary) {
    path <- withr::local_tempfile(fileext = ".owl")
    writeLines(c(
      '<?xml version="1.0"?>',
      '<rdf:RDF xmlns:owl="http://www.w3.org/2002/07/owl#"',
      ' xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"',
      ' xmlns:skos="http://www.w3.org/2004/02/skos/core#">',
      lines,
      "</rdf:RDF>"
    ), path)
    .ms_read_vocabulary_graph(path, vocabulary = vocabulary)
  }
  header <- function(iri) sprintf('<owl:Ontology rdf:about="%s"/>', iri)
  typed_header <- function(iri) {
    c(
      sprintf('<rdf:Description rdf:about="%s">', iri),
      '<rdf:type rdf:resource="http://www.w3.org/2002/07/owl#Ontology"/>',
      "</rdf:Description>"
    )
  }
  untyped <- function(iri) sprintf('<rdf:Description rdf:about="%s"/>', iri)

  # Its own header and one term: read. A subject with no type counts, because
  # the question is whose document this is.
  expect_no_error(check(c(header("https://w3id.org/smn"), concept(smn("A"))), "smn"))
  expect_no_error(check(c(header("https://w3id.org/gcdfo/salmon"), untyped(gcdfo("A"))), "gcdfo"))
  # smn 0.0.1 and 0.0.2 declare a module of smn as their ontology.
  expect_no_error(check(
    c(header("https://w3id.org/smn/modules/01-entity-systematics"), concept(smn("A"))), "smn"
  ))
  # No header is no evidence of another ontology.
  expect_no_error(check(concept(gcdfo("A")), "gcdfo"))
  # The other vocabulary's terms beside its own do not refuse it: gcdfo
  # restates about forty smn terms.
  expect_no_error(check(
    c(header("https://w3id.org/gcdfo/salmon"), concept(gcdfo("A")), concept(smn("B")), concept(smn("C"))),
    "gcdfo"
  ))

  # Only terms of another namespace.
  expect_error(check(concept(smn("A")), "gcdfo"), "declares no term of the gcdfo vocabulary")
  # A header in either form is not a term, and neither is a second element
  # about it.
  for (form in list(header, typed_header)) {
    expect_error(
      check(c(form("https://w3id.org/smn"), untyped("https://w3id.org/smn")), "smn"),
      "declares no term of the smn vocabulary"
    )
    # Another ontology that restates a term.
    expect_error(
      check(c(form("https://w3id.org/gcdfo/salmon"), concept(gcdfo("A")), concept(smn("B"))), "smn"),
      "is another ontology (https://w3id.org/gcdfo/salmon), and not the smn vocabulary",
      fixed = TRUE
    )
  }
  # Without a vocabulary the reader asks nothing about whose document it is.
  expect_no_error(vocabulary_graph(concept("https://example.org/A")))
})

test_that("one unreadable vocabulary does not stop the verdicts of the other", {
  graph <- vocabulary_graph(c(
    concept(gcdfo("Reaches"), broader = gcdfo("Method")),
    concept(gcdfo("Method"), types = procedure),
    concept(gcdfo("Ends"))
  ))
  testthat::local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) {
    if (identical(vocabulary, "gcdfo")) graph else stop("offline")
  })
  # One reader serves a whole validation, and the unreadable one comes first.
  reader <- .ms_vocabulary_reader()
  outcomes <- vapply(
    c(smn("First"), gcdfo("Reaches"), gcdfo("Ends"), smn("Last")),
    function(iri) .ms_vocabulary_reach(iri, procedure, reader)$outcome,
    character(1), USE.NAMES = FALSE
  )
  expect_identical(outcomes, c("unresolved", "reached", "unreachable", "unresolved"))
})

test_that("an unreadable vocabulary is asked for once per validation", {
  calls <- 0L
  testthat::local_mocked_bindings(.ms_vocabulary_graph = function(vocabulary) {
    calls <<- calls + 1L
    stop("offline")
  })
  reader <- .ms_vocabulary_reader()
  for (name in c("One", "Two", "Three")) {
    expect_identical(
      .ms_vocabulary_reach(smn(name), procedure, reader)$outcome, "unresolved"
    )
  }
  expect_identical(calls, 1L)
})

# The same outcomes through the validator -----------------------------------

method_package <- function(method_iri = NA_character_, protocol_iri = NA_character_,
                           structures = FALSE, env = parent.frame()) {
  root <- file.path(withr::local_tempdir(.local_envir = env), "package")
  suppressMessages(suppressWarnings({
    make_structure_test_sdp(root)
    set_sdp_dataset(
      root,
      creator = "Example Salmon Program", contact_name = "Data Unit",
      contact_email = "data@example.org", license = "CC-BY-4.0"
    )
    set_sdp_table(
      root, "stock_recruit",
      observation_unit = "Stock and brood year",
      observation_unit_iri = "https://w3id.org/smn/Stock",
      method_iri = method_iri, protocol_iri = protocol_iri
    )
    if (structures) {
      write_sdp_observation_structures(
        root, structure_test_rows(), component_test_rows()
      )
    }
  }))
  root
}

validate_quietly <- function(root, require_iris = FALSE) {
  suppressMessages(validate_salmon_datapackage(root, require_iris = require_iris))
}

test_that("an absent or unreachable method is an error in both modes", {
  for (method in c(smn("NoSuchMethod"), smn("Stock"), gcdfo("Type1"))) {
    root <- method_package(method_iri = method)
    for (require_iris in c(FALSE, TRUE)) {
      expect_error(
        validate_quietly(root, require_iris), method,
        fixed = TRUE, info = paste(method, require_iris)
      )
    }
  }
})

test_that("an unresolved method is a warning, and an error under require_iris", {
  root <- method_package(method_iri = "https://example.org/methods/weir")
  expect_warning(validate_quietly(root), "not checked")
  expect_error(validate_quietly(root, TRUE), "not checked")

  # A vocabulary that cannot be read decides nothing about its own terms.
  root <- method_package(method_iri = gcdfo("MarkRecaptureFieldProgram"))
  expect_no_warning(validate_quietly(root, TRUE))
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph = function(vocabulary) stop("no route to {host}")
  )
  expect_warning(validate_quietly(root), "could not be read")
  expect_error(validate_quietly(root, TRUE), "could not be read")
})

test_that("a network that never answers does not hold up validation", {
  # Some proxies accept a connection and then send nothing, so every address
  # costs its whole timeout, on every validation.
  waited <- numeric()
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph_caches = list(
      smn = new.env(parent = emptyenv()), gcdfo = new.env(parent = emptyenv())
    ),
    fetch_salmon_ontology = function(url, fallback_urls, timeout_seconds = 30, ...) {
      waited <<- c(waited, timeout_seconds * length(c(url, fallback_urls)))
      stop("Timeout was reached")
    }
  )
  root <- method_package(method_iri = gcdfo("MarkRecaptureFieldProgram"))
  expect_warning(validate_quietly(root), "Timeout was reached")
  expect_length(waited, 1L)
  expect_lte(waited, 30)
})

test_that("an answer that holds no term of the vocabulary is unread, and the next validation asks again", {
  # Hub item B-524. The reader counted every subject, and the ontology header
  # is one. So the header alone was read as the vocabulary, a valid method
  # was refused as absent in both modes, and the empty graph stayed in the
  # session cache. The file of the other vocabulary was read the same way.
  method <- gcdfo("AerialSurveyCount")
  root <- method_package(method_iri = method)
  answers <- answers_that_are_not("gcdfo")
  good <- testthat::test_path("fixtures", "shared-vocabularies", "gcdfo.owl")
  served <- NULL
  asked <- 0L
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph_caches = list(
      smn = new.env(parent = emptyenv()), gcdfo = new.env(parent = emptyenv())
    ),
    fetch_salmon_ontology = function(url, ...) {
      stopifnot(identical(url, "https://w3id.org/gcdfo/salmon"))
      asked <<- asked + 1L
      served
    }
  )
  said <- c(
    "only the ontology header" = "the document that answered declares no term of the gcdfo vocabulary",
    "a web page" = "the document has no terms in it",
    "the other vocabulary" =
      "the document that answered is another ontology (https://w3id.org/smn), and not the gcdfo vocabulary"
  )
  expect_setequal(names(answers$files), names(said))
  for (answer in names(said)) {
    served <- answers$files[[answer]]
    before <- asked
    expect_warning(validate_quietly(root), "was not checked: the gcdfo vocabulary", info = answer)
    expect_warning(validate_quietly(root), said[[answer]], fixed = TRUE, info = answer)
    expect_error(validate_quietly(root, TRUE), said[[answer]], fixed = TRUE, info = answer)
    # The term is not called absent, in either mode.
    absent <- tryCatch(
      validate_quietly(root, TRUE), error = function(cnd) conditionMessage(cnd)
    )
    expect_no_match(absent, "is absent", fixed = TRUE, info = answer)
    # Nothing was cached: each of the four validations asked the address.
    expect_identical(asked - before, 4L, info = answer)
  }
  # The third answer does hold the term, so the header is what refused it.
  expect_identical(answers$restated, method)
  expect_true(any(grepl(method, readLines(answers$files[["the other vocabulary"]]), fixed = TRUE)))

  # POSITIVE CONTROL: the same address with the vocabulary. The term is
  # accepted, and the graph is cached, so the second validation does not ask.
  served <- good
  before <- asked
  expect_no_warning(validate_quietly(root, TRUE))
  expect_no_warning(validate_quietly(root, TRUE))
  expect_identical(asked - before, 1L)
})

test_that("a protocol IRI is held to the rule where a vocabulary declares it", {
  # A published protocol is a DOI or a stable URL, which no vocabulary
  # declares: reported as unchecked, and not refused for being a citation.
  root <- method_package(protocol_iri = "https://doi.org/10.1000/protocol")
  expect_warning(validate_quietly(root), "protocol_iri.*not checked")
  expect_warning(validate_quietly(root, TRUE), "protocol_iri.*not checked")

  # An IRI in a shared vocabulary's own namespace is a claim it can settle.
  root <- method_package(protocol_iri = smn("Stock"))
  expect_error(validate_quietly(root), "protocol_iri")
  root <- method_package(protocol_iri = smn("EnumerationMethod"))
  expect_no_warning(validate_quietly(root, TRUE))
})

test_that("a package that names no method reads no vocabulary", {
  root <- method_package()
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph = function(vocabulary) stop("the vocabulary was read")
  )
  expect_no_warning(validate_quietly(root, TRUE))

  # A marker and a malformed IRI have reports of their own.
  root <- method_package(method_iri = paste0("REVIEW: ", smn("Stock")))
  expect_error(validate_quietly(root, TRUE), "REVIEW")
})

test_that("a method recorded in column_dictionary.csv is refused, not ignored", {
  # Where sdp-0.2.0 put it. The rule: column_dictionary carries no method field.
  dictionary_method <- function(root, value) {
    path <- file.path(root, "metadata", "column_dictionary.csv")
    dictionary <- .ms_read_metadata_csv(path)
    dictionary$method_iri <- ifelse(
      dictionary$column_role == "measurement", value, NA_character_
    )
    readr::write_csv(dictionary, path, na = "")
    root
  }
  root <- dictionary_method(method_package(), gcdfo("MarkRecaptureFieldProgram"))
  for (require_iris in c(FALSE, TRUE)) {
    condition <- tryCatch(validate_quietly(root, require_iris), error = identity)
    expect_s3_class(condition, "error")
    expect_identical(condition$sdp_rule_ids, "methods_are_sosa_procedures")
    expect_match(conditionMessage(condition), "migrate_sdp_methods", fixed = TRUE)
  }
  # The remedy works.
  suppressMessages(migrate_sdp_methods(root))
  expect_no_warning(validate_quietly(root, TRUE))

  # An empty column records no method.
  root <- dictionary_method(method_package(), NA_character_)
  expect_no_warning(validate_quietly(root, TRUE))
})

test_that("only the codes of a column bound with sosa:usedProcedure are methods", {
  # NuSEDS estimate classifications carry Hyatt IRIs in codes.csv, on columns
  # nothing binds as a procedure.
  hyatt <- function(root) {
    path <- file.path(root, "metadata", "codes.csv")
    codes <- .ms_read_metadata_csv(path)
    codes$term_iri <- gcdfo("Type1")
    readr::write_csv(codes, path, na = "")
    root
  }
  expect_no_warning(validate_quietly(hyatt(method_package()), TRUE))
  expect_error(
    validate_quietly(hyatt(method_package(structures = TRUE))),
    "estimate type"
  )
})

test_that("a statistical modifier the vocabulary declares must be one", {
  test_env <- environment()
  with_modifier <- function(iri) {
    root <- method_package(env = test_env)
    suppressMessages(set_sdp_column(
      root, "recruits",
      table = "stock_recruit", statistical_modifier_iri = iri
    ))
    root
  }
  expect_no_warning(validate_quietly(with_modifier(smn("MeanStatisticalModifier")), TRUE))
  expect_error(
    validate_quietly(with_modifier(smn("EnumerationMethod"))), "StatisticalModifier"
  )
  # smn is the recommended vocabulary, not the required one.
  other <- with_modifier("https://example.org/statistics/mean")
  expect_warning(validate_quietly(other), "not checked")
  expect_warning(validate_quietly(other, TRUE), "not checked")

  # That leniency is for another vocabulary's term. One in smn's own namespace
  # that smn could not be asked about is not one that passed.
  invented <- with_modifier(smn("NoSuchModifier"))
  expect_error(validate_quietly(invented, TRUE), "is absent")
  testthat::local_mocked_bindings(
    .ms_vocabulary_graph = function(vocabulary) stop("no route to {host}")
  )
  expect_warning(validate_quietly(invented), "could not be read")
  expect_error(validate_quietly(invented, TRUE), "could not be read")
  expect_warning(validate_quietly(other, TRUE), "not checked")
})

test_that("the NuSEDS method crosswalks point at Procedures in the published gcdfo", {
  # The skips retire when a pinned snapshot of smn and gcdfo with each term's
  # types and its skos:broader ships: this then reads that. The term list of
  # hub item B-461 has neither, so it does not retire them.
  testthat::skip_if_offline("w3id.org")
  graphs <- tryCatch(
    lapply(
      c(gcdfo = "gcdfo", smn = "smn"),
      function(vocabulary) {
        .ms_read_vocabulary_graph(.ms_fetch_vocabulary_rdfxml(vocabulary))
      }
    ),
    error = function(cnd) {
      testthat::skip(paste("w3id.org did not serve a vocabulary:", conditionMessage(cnd)))
    }
  )
  targets <- unlist(lapply(
    list(nuseds_enumeration_method_crosswalk(), nuseds_estimate_method_crosswalk()),
    function(crosswalk) crosswalk$ontology_term
  ))
  targets <- sub("^gcdfo:", gcdfo(""), targets[!is.na(targets)])
  expect_length(targets, 46L)
  outcomes <- vapply(
    targets, function(iri) reach(iri, graphs)$outcome, character(1)
  )
  expect_identical(unname(outcomes), rep("reached", length(targets)))
})
