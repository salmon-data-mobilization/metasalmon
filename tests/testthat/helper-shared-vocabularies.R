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
