# The reader of the smn Turtle modules returns each quoted text whole.
#
# Until this change it split a term at every semicolon, also at one inside a
# text, so `smn:hasLifeHistory` lost the end of its comment. Mirrors
# metasalmonpy's `tests/test_turtle_quoted_text.py`, with the same excerpt.

quoted_text_index <- function() {
  path <- withr::local_tempfile(fileext = ".ttl", .local_envir = parent.frame())
  writeLines(r"---(@prefix smn: <https://w3id.org/smn/> .
@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
@prefix owl: <http://www.w3.org/2002/07/owl#> .
@prefix xsd: <http://www.w3.org/2001/XMLSchema#> .
@prefix iao: <http://purl.obolibrary.org/obo/IAO_> .
@prefix skos: <http://www.w3.org/2004/02/skos/core#> .

# A comment; with "a quote and a semicolon.

smn:OneLine a owl:Class ; # said "so; here
  rdfs:label "One; line"@en ;
  iao:0000115 "A length; a part of it, too. See #4 ; rdfs:label \"no label\"."@en ;
  rdfs:subClassOf smn:Parent .

smn:ThreeQuotes a owl:Class ;
  rdfs:label "Three quotes"@en ;
  iao:0000115 """The first part; the "second" part.

# Not a comment; caf\u00e9.

smn:NotATerm a owl:Class ."""@en ;
  rdfs:subClassOf smn:Parent .

smn:Old a owl:Class ;
  rdfs:label "Old"@en, ""@en ;
  owl:deprecated "true"^^xsd:boolean ;
  rdfs:comment "Retired."@en .
)---", path)
  .parse_smn_ttl_modules(
    stats::setNames(path, "https://w3id.org/smn/modules/02-observation-measurement")
  )
}

test_that("a text on one line is not cut at its punctuation", {
  index <- quoted_text_index()
  row <- index[index$iri == "https://w3id.org/smn/OneLine", ]
  expect_identical(row$label, "One; line")
  expect_identical(
    row$definition,
    "A length; a part of it, too. See #4 ; rdfs:label \"no label\"."
  )
  expect_identical(row$parent_iris, "https://w3id.org/smn/Parent")
  expect_identical(row$resource_kind, "Class")
})

test_that("a text in three quotes is not cut at a quote or a blank line", {
  index <- quoted_text_index()
  row <- index[index$iri == "https://w3id.org/smn/ThreeQuotes", ]
  expect_identical(
    row$definition,
    paste(
      "The first part; the \"second\" part. # Not a comment; caf\u00e9.",
      "smn:NotATerm a owl:Class ."
    )
  )
  expect_identical(row$parent_iris, "https://w3id.org/smn/Parent")
})

test_that("words inside a text are not read as terms", {
  expect_identical(
    quoted_text_index()$iri,
    paste0("https://w3id.org/smn/", c("OneLine", "ThreeQuotes", "Old"))
  )
})

test_that("a quoted boolean still retires a term", {
  index <- quoted_text_index()
  row <- index[index$iri == "https://w3id.org/smn/Old", ]
  expect_match(row$definition, "^RETIRED TERM:")
  expect_identical(row$label, "Old")
})
