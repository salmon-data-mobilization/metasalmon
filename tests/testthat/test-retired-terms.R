# A term that smn or gcdfo has deprecated is found last and says that it is
# retired. Until this change `find_terms("Integrated Status Three Category")`
# ranked the retired gcdfo:IntegratedStatusThreeCategory first, with nothing to
# say so, and `suggest_semantics()` offered it as the first candidate.

retired_gcdfo_index <- function() {
  doc <- xml2::read_xml('<?xml version="1.0"?>
    <rdf:RDF xmlns="https://w3id.org/gcdfo/salmon#"
      xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
      xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"
      xmlns:owl="http://www.w3.org/2002/07/owl#"
      xmlns:dcterms="http://purl.org/dc/terms/"
      xmlns:skos="http://www.w3.org/2004/02/skos/core#">
      <owl:NamedIndividual rdf:about="https://w3id.org/gcdfo/salmon#OldStatus">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <dcterms:isReplacedBy rdf:resource="https://w3id.org/gcdfo/salmon#Outlook"/>
        <skos:prefLabel xml:lang="en">Integrated status</skos:prefLabel>
        <skos:definition xml:lang="en">The status of a unit.</skos:definition>
      </owl:NamedIndividual>
      <owl:NamedIndividual rdf:about="https://w3id.org/gcdfo/salmon#OlderStatus">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <skos:prefLabel xml:lang="en">Integrated status code</skos:prefLabel>
        <skos:definition xml:lang="en">A code.</skos:definition>
      </owl:NamedIndividual>
      <owl:NamedIndividual rdf:about="https://w3id.org/gcdfo/salmon#Outlook">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">false</owl:deprecated>
        <skos:prefLabel xml:lang="en">Outlook</skos:prefLabel>
        <skos:definition xml:lang="en">What is expected, by status.</skos:definition>
      </owl:NamedIndividual>
      <owl:ObjectProperty rdf:about="https://w3id.org/gcdfo/salmon#hasTarget">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <rdfs:seeAlso rdf:resource="http://www.w3.org/ns/sosa/hasFeatureOfInterest"/>
        <rdfs:label xml:lang="en">has target</rdfs:label>
        <skos:definition xml:lang="en">Relates an event to its target.</skos:definition>
      </owl:ObjectProperty>
      <owl:NamedIndividual rdf:about="https://w3id.org/gcdfo/salmon#Alias">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <skos:exactMatch rdf:resource="https://w3id.org/gcdfo/salmon#Outlook"/>
        <skos:prefLabel xml:lang="en">Alias</skos:prefLabel>
        <skos:definition xml:lang="en">Another name.</skos:definition>
      </owl:NamedIndividual>
    </rdf:RDF>')
  .parse_salmon_rdfxml(doc, iri_pattern = "^https?://w3id\\.org/gcdfo/salmon(#|$)")
}

smn_module <- function(...) {
  path <- withr::local_tempfile(fileext = ".ttl", .local_envir = parent.frame())
  writeLines(c(
    "@prefix smn: <https://w3id.org/smn/> .",
    "@prefix owl: <http://www.w3.org/2002/07/owl#> .",
    "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .",
    "@prefix dcterms: <http://purl.org/dc/terms/> .",
    "@prefix iao: <http://purl.obolibrary.org/obo/IAO_> .",
    "@prefix skos: <http://www.w3.org/2004/02/skos/core#> .",
    "@prefix sosa: <http://www.w3.org/ns/sosa/> .",
    "", ...
  ), path)
  stats::setNames(path, "https://w3id.org/smn/modules/02-observation-measurement")
}

test_that("the RDF/XML reader puts the notice and the replacement in the definition only", {
  index <- retired_gcdfo_index()
  expect_identical(index$definition, c(
    "RETIRED TERM: use https://w3id.org/gcdfo/salmon#Outlook instead. The status of a unit.",
    "RETIRED TERM: no replacement was found in its vocabulary. A code.",
    # `owl:deprecated false` is a current term.
    "What is expected, by status.",
    "RETIRED TERM: its vocabulary names no term with the same meaning; see http://www.w3.org/ns/sosa/hasFeatureOfInterest. Relates an event to its target.",
    "RETIRED TERM: see https://w3id.org/gcdfo/salmon#Outlook (exact match). Another name."
  ))
  expect_false(any(grepl("retired|replacement", index$search_text)))
})

test_that("the notice gives what the vocabulary points to, and never denies it", {
  # In gcdfo, `hasFeatureOfInterest` has only `rdfs:seeAlso` to a W3C term, and
  # `IntegratedStatusFiveCategoryAlias` only `skos:exactMatch`. The notice said of
  # both that the vocabulary names no replacement.
  retired <- function(...) .ms_mark_retired_term("D.", deprecated = "true", ...)
  sosa <- "http://www.w3.org/ns/sosa/hasFeatureOfInterest"
  raw <- "https://w3id.org/gcdfo/salmon#IntegratedStatusRaw"
  expect_identical(
    retired(see_also = sosa),
    paste0("RETIRED TERM: its vocabulary names no term with the same meaning; see ", sosa, ". D.")
  )
  expect_identical(
    retired(exact_match = raw, see_also = sosa),
    paste0("RETIRED TERM: see ", raw, " (exact match). D.")
  )
  expect_identical(
    retired(replaced_by = c(raw, raw), exact_match = sosa, see_also = sosa),
    paste0("RETIRED TERM: use ", raw, " instead. D.")
  )
  # Text is not an address, so there is nothing to give.
  expect_identical(
    retired(see_also = c("a web page", "https://example.org/page\"@en")),
    "RETIRED TERM: no replacement was found in its vocabulary. D."
  )
  expect_identical(.ms_mark_retired_term("D.", deprecated = "false", see_also = sosa), "D.")
})

test_that("the smn module reader and the release reader write the same notice", {
  index <- .parse_smn_ttl_modules(smn_module(
    "smn:Replaced a owl:Class ;",
    "  rdfs:label \"Replaced\"@en ;",
    "  rdfs:comment \"Deprecated. Use Stock.\"@en ;",
    "  owl:deprecated true ;",
    "  dcterms:isReplacedBy smn:Stock .",
    "",
    "smn:Split a owl:Class ;",
    "  rdfs:label \"Split\"@en ;",
    "  iao:0000115 \"One of two.\"@en ;",
    "  rdfs:seeAlso <https://example.org/page> , smn:Stock , smn:SalmonGroup ;",
    "  owl:deprecated \"true\"^^<http://www.w3.org/2001/XMLSchema#boolean> .",
    "",
    "smn:Twin a owl:Class ;",
    "  rdfs:label \"Twin\"@en ;",
    "  iao:0000115 \"The same.\"@en ;",
    "  skos:exactMatch smn:Stock ;",
    "  owl:deprecated true .",
    "",
    "smn:Narrow a owl:Class ;",
    "  rdfs:label \"Narrow\"@en ;",
    "  iao:0000115 \"A narrower form.\"@en ;",
    "  rdfs:seeAlso sosa:Procedure ;",
    "  owl:deprecated true .",
    "",
    "smn:Current a owl:Class ;",
    "  rdfs:label \"Current\"@en ;",
    "  rdfs:seeAlso smn:Stock ;",
    "  owl:deprecated false ;",
    "  iao:0000115 \"Not retired.\"@en ."
  ))
  notices <- c(
    "RETIRED TERM: use https://w3id.org/smn/Stock instead. Deprecated. Use Stock.",
    "RETIRED TERM: its vocabulary names no term with the same meaning; see https://example.org/page and https://w3id.org/smn/Stock and https://w3id.org/smn/SalmonGroup. One of two.",
    "RETIRED TERM: see https://w3id.org/smn/Stock (exact match). The same.",
    "RETIRED TERM: its vocabulary names no term with the same meaning; see http://www.w3.org/ns/sosa/Procedure. A narrower form.",
    "Not retired."
  )
  expect_identical(index$definition, notices)

  release <- .smn_release_index(xml2::read_xml('<?xml version="1.0"?>
    <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
      xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"
      xmlns:owl="http://www.w3.org/2002/07/owl#"
      xmlns:obo="http://purl.obolibrary.org/obo/"
      xmlns:skos="http://www.w3.org/2004/02/skos/core#"
      xmlns:dcterms="http://purl.org/dc/terms/">
      <owl:Class rdf:about="https://w3id.org/smn/Replaced">
        <rdfs:label>Replaced</rdfs:label>
        <rdfs:comment>Deprecated. Use Stock.</rdfs:comment>
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <dcterms:isReplacedBy rdf:resource="https://w3id.org/smn/Stock"/>
      </owl:Class>
      <owl:Class rdf:about="https://w3id.org/smn/Split">
        <rdfs:label>Split</rdfs:label>
        <obo:IAO_0000115>One of two.</obo:IAO_0000115>
        <rdfs:seeAlso rdf:resource="https://example.org/page"/>
        <rdfs:seeAlso rdf:resource="https://w3id.org/smn/Stock"/>
        <rdfs:seeAlso rdf:resource="https://w3id.org/smn/SalmonGroup"/>
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
      </owl:Class>
      <owl:Class rdf:about="https://w3id.org/smn/Twin">
        <rdfs:label>Twin</rdfs:label>
        <obo:IAO_0000115>The same.</obo:IAO_0000115>
        <skos:exactMatch rdf:resource="https://w3id.org/smn/Stock"/>
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
      </owl:Class>
      <owl:Class rdf:about="https://w3id.org/smn/Narrow">
        <rdfs:label>Narrow</rdfs:label>
        <obo:IAO_0000115>A narrower form.</obo:IAO_0000115>
        <rdfs:seeAlso rdf:resource="http://www.w3.org/ns/sosa/Procedure"/>
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
      </owl:Class>
      <owl:Class rdf:about="https://w3id.org/smn/Current">
        <rdfs:label>Current</rdfs:label>
        <obo:IAO_0000115>Not retired.</obo:IAO_0000115>
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">false</owl:deprecated>
      </owl:Class>
    </rdf:RDF>'))
  expect_identical(release$definition, notices)
  expect_identical(release$role_hints, index$role_hints)
})

test_that("find_terms ranks a retired term below every current one, with its columns unchanged", {
  local_mocked_bindings(.gcdfo_term_index = function(refresh = FALSE) retired_gcdfo_index())
  found <- find_terms("Integrated status", sources = "gcdfo", expand_query = FALSE)

  # The exact label is the retired term's, and the current term matches one word
  # of its definition.
  expect_identical(found$iri, paste0(
    "https://w3id.org/gcdfo/salmon#", c("Outlook", "OldStatus", "OlderStatus")
  ))
  expect_true(all(found$score[2:3] < 0) && found$score[[1]] > 0)
  expect_identical(.ms_is_retired_term(found$definition), c(FALSE, TRUE, TRUE))
  expect_false(any(grepl("retired|deprecated|replaced", names(found))))
})

test_that("the note of a retired smn term does not bring it to the top", {
  # smn's note for `NCBITaxon_8018` has the words "chum salmon", so a search for
  # them gave the retired term first (hub item B-503).
  smn <- .parse_smn_ttl_modules(smn_module(
    "smn:NCBITaxon_8018 a owl:Class ;",
    "  rdfs:label \"Oncorhynchus keta proxy class\"@en ;",
    "  rdfs:comment \"Deprecated. Use obo:NCBITaxon_8018 (Oncorhynchus keta, chum salmon).\"@en ;",
    "  owl:deprecated true ;",
    "  dcterms:isReplacedBy <http://purl.obolibrary.org/obo/NCBITaxon_8018> .",
    "",
    "smn:SalmonGroup a owl:Class ;",
    "  rdfs:label \"Salmon group\"@en ;",
    "  iao:0000115 \"A group of salmon.\"@en ."
  ))
  local_mocked_bindings(.smn_term_index = function(refresh = FALSE) smn)
  found <- find_terms("chum salmon", role = "entity", sources = "smn", expand_query = FALSE)
  expect_identical(found$iri, paste0("https://w3id.org/smn/", c("SalmonGroup", "NCBITaxon_8018")))
  expect_true(startsWith(
    found$definition[[2]],
    "RETIRED TERM: use http://purl.obolibrary.org/obo/NCBITaxon_8018 instead."
  ))
})

test_that("a retired term does not stop the search of the other sources", {
  asked <- character()
  local_mocked_bindings(
    .gcdfo_term_index = function(refresh = FALSE) retired_gcdfo_index()[1:2, ],
    .search_ols = function(query, role) {
      asked <<- c(asked, "ols")
      .empty_terms(role)
    }
  )
  find_terms("Integrated status", sources = c("gcdfo", "ols"), expand_query = FALSE)
  expect_identical(asked, "ols")

  # The same match by a current term does stop it.
  asked <- character()
  current <- retired_gcdfo_index()[1:2, ]
  current$definition <- "The status of a unit."
  local_mocked_bindings(.gcdfo_term_index = function(refresh = FALSE) current)
  find_terms("Integrated status", sources = c("gcdfo", "ols"), expand_query = FALSE)
  expect_identical(asked, character())
})

test_that("a retired term is offered with its notice and is written only by a reviewed decision", {
  dict <- tibble::tibble(
    dataset_id = "d1", table_id = "t1", column_name = "status_index",
    column_label = "Integrated status", column_description = "Integrated status",
    column_role = "measurement", value_type = "number",
    unit_label = NA_character_, unit_iri = NA_character_, term_iri = NA_character_,
    property_iri = NA_character_, entity_iri = NA_character_,
    constraint_iri = NA_character_, statistical_modifier_iri = NA_character_
  )
  retired_only <- function(query, role, sources) {
    tibble::tibble(
      label = "Integrated status", iri = "https://w3id.org/gcdfo/salmon#OldStatus",
      source = "gcdfo", ontology = "gcdfo", role = role, match_type = "label_exact",
      definition = "RETIRED TERM: use https://w3id.org/gcdfo/salmon#Outlook instead. The status.",
      score = -80
    )
  }
  out <- suppressMessages(suggest_semantics(NULL, dict, search_fn = retired_only))
  suggestions <- attr(out, "semantic_suggestions")
  expect_true(nrow(suggestions) > 0L)
  expect_true(all(startsWith(suggestions$definition, "RETIRED TERM: use ")))

  expect_message(
    drafted <- apply_semantic_suggestions(dict, suggestions, roles = "variable"),
    "retired term"
  )
  expect_true(is.na(drafted$term_iri))

  suggestions$decision <- "accept"
  reviewed <- suppressMessages(apply_semantic_suggestions(
    dict, suggestions, strategy = "reviewed", roles = "variable"
  ))
  expect_identical(reviewed$term_iri, "https://w3id.org/gcdfo/salmon#OldStatus")
})

test_that("the notice comes off, and the definition of the vocabulary is left", {
  addresses <- c("https://w3id.org/smn/New", "http://www.w3.org/ns/sosa/Sample")
  definitions <- c("", "A status. It has two sentences.", "use this instead. A note.")
  for (definition in definitions) {
    for (count in 0:2) {
      for (pointer in c("replaced_by", "exact_match", "see_also")) {
        arguments <- list(definition, "true")
        arguments[[pointer]] <- addresses[seq_len(count)]
        marked <- do.call(.ms_mark_retired_term, arguments)
        expect_true(.ms_is_retired_term(marked))
        expect_identical(.ms_unmark_retired_term(marked), definition)
      }
    }
  }
  # A current term has no notice, and nothing is removed from it.
  expect_identical(
    .ms_unmark_retired_term(c("A status.", "", NA)),
    c("A status.", "", NA)
  )
})

test_that("a term written as more than one node has the notice on each of its rows", {
  # gcdfo writes a punned term as a class, an individual and a description, and
  # the annotations are on one of them.
  doc <- xml2::read_xml('<?xml version="1.0"?>
    <rdf:RDF xmlns="https://w3id.org/gcdfo/salmon#"
      xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
      xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"
      xmlns:owl="http://www.w3.org/2002/07/owl#"
      xmlns:dcterms="http://purl.org/dc/terms/"
      xmlns:skos="http://www.w3.org/2004/02/skos/core#">
      <owl:Class rdf:about="https://w3id.org/gcdfo/salmon#OldZone">
        <rdfs:label xml:lang="en">Old zone</rdfs:label>
        <skos:definition xml:lang="en">A zone.</skos:definition>
      </owl:Class>
      <owl:NamedIndividual rdf:about="https://w3id.org/gcdfo/salmon#OldZone">
        <owl:deprecated rdf:datatype="http://www.w3.org/2001/XMLSchema#boolean">true</owl:deprecated>
        <dcterms:isReplacedBy rdf:resource="https://w3id.org/gcdfo/salmon#Zone"/>
        <rdfs:seeAlso rdf:resource="https://example.org/zones"/>
      </owl:NamedIndividual>
      <owl:Class rdf:about="https://w3id.org/gcdfo/salmon#Zone">
        <rdfs:label xml:lang="en">Zone</rdfs:label>
        <skos:definition xml:lang="en">An old zone has this name now.</skos:definition>
      </owl:Class>
    </rdf:RDF>')
  index <- .parse_salmon_rdfxml(doc, iri_pattern = "^https?://w3id\\.org/gcdfo/salmon(#|$)")

  expect_identical(
    index$definition,
    c(
      "RETIRED TERM: use https://w3id.org/gcdfo/salmon#Zone instead. A zone.",
      "RETIRED TERM: use https://w3id.org/gcdfo/salmon#Zone instead.",
      "An old zone has this name now."
    )
  )

  local_mocked_bindings(.gcdfo_term_index = function(refresh = FALSE) index)
  found <- find_terms("Old zone", sources = "gcdfo", expand_query = FALSE)
  expect_identical(
    found$iri,
    paste0("https://w3id.org/gcdfo/salmon#", c("Zone", "OldZone"))
  )
  expect_identical(.ms_is_retired_term(found$definition), c(FALSE, TRUE))
})

test_that("a table with no definition column does not stop the short circuit", {
  results <- tibble::tibble(
    label = "Spawner abundance", iri = "https://w3id.org/gcdfo/salmon#SpawnerAbundance",
    match_type = "label_exact"
  )
  expect_true(.local_short_circuit_hit("spawner abundance", results))
})
