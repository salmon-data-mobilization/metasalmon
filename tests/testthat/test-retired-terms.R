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
    "", ...
  ), path)
  stats::setNames(path, "https://w3id.org/smn/modules/02-observation-measurement")
}

test_that("the RDF/XML reader puts the notice and the replacement in the definition only", {
  index <- retired_gcdfo_index()
  expect_identical(index$definition, c(
    "RETIRED TERM: use https://w3id.org/gcdfo/salmon#Outlook instead. The status of a unit.",
    "RETIRED TERM: its vocabulary names no replacement. A code.",
    # `owl:deprecated false` is a current term.
    "What is expected, by status."
  ))
  expect_false(any(grepl("retired|replacement", index$search_text)))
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
    "smn:Current a owl:Class ;",
    "  rdfs:label \"Current\"@en ;",
    "  rdfs:seeAlso smn:Stock ;",
    "  owl:deprecated false ;",
    "  iao:0000115 \"Not retired.\"@en ."
  ))
  notices <- c(
    "RETIRED TERM: use https://w3id.org/smn/Stock instead. Deprecated. Use Stock.",
    "RETIRED TERM: no term has the same meaning; see https://w3id.org/smn/Stock and https://w3id.org/smn/SalmonGroup. One of two.",
    "Not retired."
  )
  expect_identical(index$definition, notices)

  release <- .smn_release_index(xml2::read_xml('<?xml version="1.0"?>
    <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"
      xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"
      xmlns:owl="http://www.w3.org/2002/07/owl#"
      xmlns:obo="http://purl.obolibrary.org/obo/"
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
