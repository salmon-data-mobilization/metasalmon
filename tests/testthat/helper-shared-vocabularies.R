# Validation reads the published smn and gcdfo vocabularies when a package
# names a method (hub item B-48). The suite reads the extracts under
# `fixtures/shared-vocabularies/` instead: they go into the session cache the
# published copies would fill, so no test reaches the network by validating a
# package, and a test that wants another vocabulary replaces the reader.
shared_vocabulary_extract <- function(vocabulary) {
  .ms_read_vocabulary_graph(testthat::test_path(
    "fixtures", "shared-vocabularies", paste0(vocabulary, ".owl")
  ))
}

for (vocabulary in names(.ms_vocabulary_graph_caches)) {
  assign(
    "index",
    shared_vocabulary_extract(vocabulary),
    envir = .ms_vocabulary_graph_caches[[vocabulary]]
  )
}
rm(vocabulary)

# Three documents that an address of `vocabulary` can answer with HTTP 200, and
# that are not the vocabulary (hub item B-524). Each is a file, named by what it
# is, and `restated` is the term of `vocabulary` that the third one holds:
#
#   only the ontology header  as smn published its release 0.0.0. The header
#                             is spread over two elements, as a serializer may
#                             write one.
#   a web page                well-formed XML, as a sign-in page can be
#   the other vocabulary      the extract of the other vocabulary, with one
#                             term of `vocabulary` restated in it, as the
#                             published smn restates one gcdfo term
answers_that_are_not <- function(vocabulary, env = parent.frame()) {
  other <- setdiff(names(.ms_vocabulary_graph_caches), vocabulary)
  header <- c(smn = "https://w3id.org/smn", gcdfo = "https://w3id.org/gcdfo/salmon")
  restated <- c(
    smn = "https://w3id.org/smn/EnumerationMethod",
    gcdfo = "https://w3id.org/gcdfo/salmon#AerialSurveyCount"
  )[[vocabulary]]
  dir <- withr::local_tempdir(.local_envir = env)
  written <- function(name, lines) {
    path <- file.path(dir, name)
    writeLines(lines, path)
    path
  }
  extract <- readLines(testthat::test_path(
    "fixtures", "shared-vocabularies", paste0(other, ".owl")
  ))
  list(
    restated = restated,
    files = list(
      "only the ontology header" = written("header.owl", c(
        '<?xml version="1.0"?>',
        '<rdf:RDF xmlns:owl="http://www.w3.org/2002/07/owl#"',
        ' xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"',
        ' xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#">',
        sprintf('<owl:Ontology rdf:about="%s">', header[[vocabulary]]),
        sprintf('<owl:versionIRI rdf:resource="%s/0.0.0"/>', header[[vocabulary]]),
        "</owl:Ontology>",
        sprintf('<rdf:Description rdf:about="%s">', header[[vocabulary]]),
        "<rdfs:label>Modular build</rdfs:label>",
        "</rdf:Description>",
        "</rdf:RDF>"
      )),
      "a web page" = written("page.xhtml", c(
        '<?xml version="1.0"?>',
        '<html xmlns="http://www.w3.org/1999/xhtml">',
        "<head><title>Sign in</title></head>",
        "<body><p>Sign in to use this network.</p></body>",
        "</html>"
      )),
      "the other vocabulary" = written("other.owl", append(
        extract,
        c(
          sprintf('<rdf:Description rdf:about="%s">', restated),
          '<rdf:type rdf:resource="http://www.w3.org/2004/02/skos/core#Concept"/>',
          "</rdf:Description>"
        ),
        after = length(extract) - 1L
      ))
    )
  )
}
