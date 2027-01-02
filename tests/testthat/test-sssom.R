sssom_test_text <- function(
    mapping_set_id = "https://example.org/mappings/psc-to-gcdfo",
    mapping_set_version = "2026-07-31",
    object_source = "https://w3id.org/gcdfo/salmon",
    object_source_version = "0.0.8",
    rows = NULL,
    extra_prefixes = character(),
    extra_metadata = character()) {
  if (is.null(rows)) {
    rows <- paste(
      "psc:PSC-CV-000001",
      "Net",
      "skos:exactMatch",
      "gcdfo:FixedSiteCensusManual",
      "Fixed Site Census (Manual)",
      "semapv:ManualMappingCuration",
      sep = "\t"
    )
  }

  prefixes <- c(
    "#   psc: https://w3id.org/psc/vocab/concept/",
    "#   gcdfo: https://w3id.org/gcdfo/salmon#",
    "#   skos: http://www.w3.org/2004/02/skos/core#",
    "#   semapv: https://w3id.org/semapv/vocab/",
    "#   sssom: https://w3id.org/sssom/",
    extra_prefixes
  )

  paste0(
    paste(
      c(
        "# sssom_version: 1.1",
        paste0("# mapping_set_id: ", mapping_set_id),
        paste0("# mapping_set_version: ", mapping_set_version),
        "# license: https://creativecommons.org/licenses/by/4.0/",
        "# subject_source: https://w3id.org/psc/vocab/",
        "# subject_source_version: v0.2.0",
        paste0("# object_source: ", object_source),
        paste0("# object_source_version: ", object_source_version),
        extra_metadata,
        "# curie_map:",
        prefixes,
        paste(
          "subject_id",
          "subject_label",
          "predicate_id",
          "object_id",
          "object_label",
          "mapping_justification",
          sep = "\t"
        ),
        rows
      ),
      collapse = "\n"
    ),
    "\n"
  )
}

sssom_test_write_raw <- function(path, text) {
  writeBin(charToRaw(enc2utf8(text)), path)
  invisible(path)
}

sssom_test_manifest <- function(path) {
  jsonlite::read_json(path, simplifyVector = FALSE)
}

# sssom_test_text()'s mapping set, written in the canonical SSSOM/TSV form
# (https://mapping-commons.github.io/sssom/1.0/spec-formats-tsv/#canonical-sssomtsv-format):
# no space between `#` and the YAML, slots in the order of the MappingSet
# "Slots" table (so `curie_map` second), plain scalars except `sssom_version`,
# which plain style would read back as a number, and a CURIE map holding only
# the prefixes the set uses, sorted, with no built-in prefix in it, because a
# canonical writer "MUST NOT include in the CURIE map the prefix names that are
# considered 'built-in'". So `skos` and `semapv` are used and never declared.
sssom_test_canonical_text <- function(
    curie_map = c(
      "#  gcdfo: https://w3id.org/gcdfo/salmon#",
      "#  psc: https://w3id.org/psc/vocab/concept/"
    ),
    predicate_id = "skos:exactMatch") {
  paste0(
    paste(
      c(
        "#sssom_version: \"1.1\"",
        "#curie_map:",
        curie_map,
        "#mapping_set_id: https://example.org/mappings/psc-to-gcdfo",
        "#mapping_set_version: 2026-07-31",
        "#license: https://creativecommons.org/licenses/by/4.0/",
        "#subject_source: https://w3id.org/psc/vocab/",
        "#subject_source_version: v0.2.0",
        "#object_source: https://w3id.org/gcdfo/salmon",
        "#object_source_version: 0.0.8",
        paste(
          "subject_id",
          "subject_label",
          "predicate_id",
          "object_id",
          "object_label",
          "mapping_justification",
          sep = "\t"
        ),
        paste(
          "psc:PSC-CV-000001",
          "Net",
          predicate_id,
          "gcdfo:FixedSiteCensusManual",
          "Fixed Site Census (Manual)",
          "semapv:ManualMappingCuration",
          sep = "\t"
        )
      ),
      collapse = "\n"
    ),
    "\n"
  )
}

test_that("read_sssom_mapping_set reads and validates SSSOM 1.1 embedded TSV", {
  root <- withr::local_tempdir()
  path <- file.path(root, "psc-to-gcdfo.sssom.tsv")
  sssom_test_write_raw(path, sssom_test_text())

  result <- read_sssom_mapping_set(path)

  expect_s3_class(result, "metasalmon_sssom_mapping_set")
  expect_identical(result$metadata$sssom_version, "1.1")
  expect_identical(
    result$metadata$curie_map$psc,
    "https://w3id.org/psc/vocab/concept/"
  )
  expect_s3_class(result$mappings, "tbl_df")
  expect_identical(nrow(result$mappings), 1L)
  expect_identical(result$mappings$predicate_id, "skos:exactMatch")
  expect_true(isTRUE(validate_sdp_sssom(path)))
})

test_that("SSSOM validation supports an explicit 1:0 no-match record", {
  root <- withr::local_tempdir()
  path <- file.path(root, "psc-to-sdo-gaps.sssom.tsv")
  row <- paste(
    "psc:PSC-CV-000101",
    "Effective female spawner abundance",
    "skos:relatedMatch",
    "sssom:NoTermFound",
    "",
    "semapv:ManualMappingCuration",
    "1:0",
    sep = "\t"
  )
  text <- sssom_test_text(
    mapping_set_id = "https://example.org/mappings/psc-to-sdo-gaps",
    object_source = "https://w3id.org/smn/",
    object_source_version = "2026-07-31",
    rows = row
  )
  text <- sub(
    "mapping_justification\n",
    "mapping_justification\tmapping_cardinality\n",
    text,
    fixed = TRUE
  )
  sssom_test_write_raw(path, text)

  result <- read_sssom_mapping_set(path)

  expect_identical(result$mappings$object_id, "sssom:NoTermFound")
  expect_identical(result$mappings$mapping_cardinality, "1:0")

  invalid_path <- file.path(root, "invalid-gap.sssom.tsv")
  sssom_test_write_raw(invalid_path, sub("\t1:0\n", "\t1:1\n", text, fixed = TRUE))
  expect_error(
    read_sssom_mapping_set(invalid_path),
    "NoTermFound.*1:0|1:0.*NoTermFound"
  )
})

test_that("NoTermFound is scoped, versioned, and cannot contradict a match", {
  root <- withr::local_tempdir()

  missing_version_path <- file.path(root, "missing-object-version.sssom.tsv")
  missing_version <- sub(
    "# object_source_version: 0.0.8\n",
    "",
    sssom_test_text(),
    fixed = TRUE
  )
  sssom_test_write_raw(missing_version_path, missing_version)
  expect_error(
    read_sssom_mapping_set(missing_version_path),
    "object_source_version"
  )

  misplaced_path <- file.path(root, "misplaced-sentinel.sssom.tsv")
  misplaced <- sub(
    "skos:exactMatch",
    "sssom:NoTermFound",
    sssom_test_text(),
    fixed = TRUE
  )
  sssom_test_write_raw(misplaced_path, misplaced)
  expect_error(
    read_sssom_mapping_set(misplaced_path),
    "NoTermFound.*subject_id.*object_id|subject_id.*object_id.*NoTermFound"
  )

  contradiction_path <- file.path(root, "contradictory-gap.sssom.tsv")
  positive <- paste(
    "psc:PSC-CV-000001",
    "Net",
    "skos:exactMatch",
    "gcdfo:FixedSiteCensusManual",
    "Fixed Site Census (Manual)",
    "semapv:ManualMappingCuration",
    "1:1",
    sep = "\t"
  )
  gap <- paste(
    "psc:PSC-CV-000001",
    "Net",
    "skos:relatedMatch",
    "sssom:NoTermFound",
    "",
    "semapv:ManualMappingCuration",
    "1:0",
    sep = "\t"
  )
  contradiction <- sssom_test_text(rows = paste(positive, gap, sep = "\n"))
  contradiction <- sub(
    "mapping_justification\n",
    "mapping_justification\tmapping_cardinality\n",
    contradiction,
    fixed = TRUE
  )
  sssom_test_write_raw(contradiction_path, contradiction)
  expect_error(
    read_sssom_mapping_set(contradiction_path),
    "NoTermFound.*positive|positive.*NoTermFound|contradict"
  )
})

test_that("SSSOM validation refuses invalid byte and delimiter formats", {
  root <- withr::local_tempdir()
  valid <- sssom_test_text()

  bom_path <- file.path(root, "bom.sssom.tsv")
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw(valid)), bom_path)
  expect_error(read_sssom_mapping_set(bom_path), "BOM")

  crlf_path <- file.path(root, "crlf.sssom.tsv")
  sssom_test_write_raw(crlf_path, gsub("\n", "\r\n", valid, fixed = TRUE))
  expect_error(read_sssom_mapping_set(crlf_path), "LF|carriage")

  comma_path <- file.path(root, "comma.sssom.tsv")
  sssom_test_write_raw(comma_path, gsub("\t", ",", valid, fixed = TRUE))
  expect_error(read_sssom_mapping_set(comma_path), "tab")
})

test_that("SSSOM validation refuses unknown prefixes and missing required fields", {
  root <- withr::local_tempdir()

  unknown_path <- file.path(root, "unknown-prefix.sssom.tsv")
  unknown <- sub(
    "gcdfo:FixedSiteCensusManual",
    "mystery:Term",
    sssom_test_text(),
    fixed = TRUE
  )
  sssom_test_write_raw(unknown_path, unknown)
  expect_error(read_sssom_mapping_set(unknown_path), "unknown CURIE prefix.*mystery")

  missing_path <- file.path(root, "missing-required.sssom.tsv")
  missing <- gsub("\tmapping_justification", "", sssom_test_text(), fixed = TRUE)
  missing <- gsub("\tsemapv:ManualMappingCuration", "", missing, fixed = TRUE)
  sssom_test_write_raw(missing_path, missing)
  expect_error(read_sssom_mapping_set(missing_path), "mapping_justification")
})

# Hub B-233. The SSSOM model lets a mapping set omit the built-in prefixes from
# its curie_map and requires any it declares to keep the built-in IRI prefix:
# "By exception, prefix names listed in the table found in the IRI prefixes
# section are considered 'built-in'. As such, they MAY be omitted from the
# curie_map. If they are not omitted, they MUST point to the same IRI prefixes
# as in the aforementioned table."
# (https://mapping-commons.github.io/sssom/1.0/spec-model/#identifiers; the same
# words on the 1.1 draft at https://mapping-commons.github.io/sssom/dev/spec-model/).
# The reader used to demand every prefix in the curie_map, so it refused every
# canonical file, which never declares `skos` or `semapv`.
test_that("read_sssom_mapping_set reads a canonical SSSOM/TSV file that omits the built-in prefixes", {
  root <- withr::local_tempdir()
  path <- file.path(root, "psc-to-gcdfo.sssom.tsv")
  sssom_test_write_raw(path, sssom_test_canonical_text())

  result <- read_sssom_mapping_set(path)

  expect_identical(names(result$metadata$curie_map), c("gcdfo", "psc"))
  expect_identical(result$mappings$predicate_id, "skos:exactMatch")
  expect_identical(
    result$mappings$mapping_justification,
    "semapv:ManualMappingCuration"
  )
  expect_true(isTRUE(validate_sdp_sssom(path)))
})

test_that("each SSSOM built-in prefix may be omitted from the curie_map", {
  # The table in the IRI prefixes section of the specification, in its order
  # (https://mapping-commons.github.io/sssom/1.0/spec-intro/#iri-prefixes,
  # unchanged on the 1.1 draft).
  builtin <- c(
    owl = "http://www.w3.org/2002/07/owl#",
    rdf = "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
    rdfs = "http://www.w3.org/2000/01/rdf-schema#",
    semapv = "https://w3id.org/semapv/vocab/",
    skos = "http://www.w3.org/2004/02/skos/core#",
    sssom = "https://w3id.org/sssom/",
    xsd = "http://www.w3.org/2001/XMLSchema#",
    linkml = "https://w3id.org/linkml/"
  )

  # The local name is a placeholder that nothing dereferences: the reader
  # checks that a prefix resolves, not what a term means.
  root <- withr::local_tempdir()
  for (prefix in names(builtin)) {
    path <- file.path(root, paste0(prefix, ".sssom.tsv"))
    sssom_test_write_raw(
      path,
      sssom_test_canonical_text(predicate_id = paste0(prefix, ":placeholder"))
    )
    expect_no_error(read_sssom_mapping_set(path))
  }

  # Pinned because the reader's table is copied from the specification rather
  # than derived from anything.
  expect_identical(metasalmon:::.ms_sssom_builtin_prefixes, builtin)
})

test_that("an undeclared prefix that is not a built-in is still refused", {
  # SSSOM/TSV: "parsers MUST reject a file with undeclared, non-built-in prefix
  # names". `dcterms` is in the SSSOM LinkML schema's own `prefixes:` block and
  # is not built-in, which is the distinction this pins; `SKOS` differs from a
  # built-in only in case, and prefix names are case-sensitive.
  root <- withr::local_tempdir()
  for (prefix in c("dcterms", "SKOS")) {
    path <- file.path(root, paste0(prefix, ".sssom.tsv"))
    sssom_test_write_raw(
      path,
      sssom_test_canonical_text(predicate_id = paste0(prefix, ":placeholder"))
    )
    expect_error(
      read_sssom_mapping_set(path),
      paste0("unknown CURIE prefix.*", prefix)
    )
  }

  undeclared_path <- file.path(root, "undeclared-subject.sssom.tsv")
  sssom_test_write_raw(
    undeclared_path,
    sssom_test_canonical_text(
      curie_map = "#  gcdfo: https://w3id.org/gcdfo/salmon#"
    )
  )
  expect_error(
    read_sssom_mapping_set(undeclared_path),
    "unknown CURIE prefix.*psc"
  )
})

test_that("a curie_map entry may repeat a built-in prefix but not redefine it", {
  # Every prefix the set uses is declared in each file below, so the reader
  # before hub B-233, which knew no built-ins, accepted all three: the two
  # redefinitions were read as ordinary declarations.
  root <- withr::local_tempdir()
  declared <- c(
    "#  gcdfo: https://w3id.org/gcdfo/salmon#",
    "#  psc: https://w3id.org/psc/vocab/concept/",
    "#  semapv: https://w3id.org/semapv/vocab/"
  )

  repeated_path <- file.path(root, "repeated.sssom.tsv")
  sssom_test_write_raw(
    repeated_path,
    sssom_test_canonical_text(curie_map = c(
      declared,
      "#  skos: http://www.w3.org/2004/02/skos/core#"
    ))
  )
  expect_identical(
    read_sssom_mapping_set(repeated_path)$metadata$curie_map$skos,
    "http://www.w3.org/2004/02/skos/core#"
  )

  # The scheme alone is enough to make a different IRI prefix.
  https_path <- file.path(root, "https-skos.sssom.tsv")
  sssom_test_write_raw(
    https_path,
    sssom_test_canonical_text(curie_map = c(
      declared,
      "#  skos: https://www.w3.org/2004/02/skos/core#"
    ))
  )
  expect_error(
    read_sssom_mapping_set(https_path),
    "redefines built-in prefix.*skos"
  )

  # The rule is on the declaration, so it holds for a prefix nothing uses.
  unused_path <- file.path(root, "unused-owl.sssom.tsv")
  sssom_test_write_raw(
    unused_path,
    sssom_test_canonical_text(curie_map = c(
      declared,
      "#  owl: https://example.org/owl#",
      "#  skos: http://www.w3.org/2004/02/skos/core#"
    ))
  )
  expect_error(
    read_sssom_mapping_set(unused_path),
    "redefines built-in prefix.*owl"
  )
})

test_that("write_sdp_sssom packages a canonical mapping set", {
  source <- file.path(withr::local_tempdir(), "psc-to-gcdfo.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_canonical_text())

  sdp <- withr::local_tempdir()
  write_sdp_sssom(sdp, mapping_sets = source)

  expect_true(isTRUE(validate_sdp_sssom(sdp)))
  written <- read_sssom_mapping_set(
    file.path(sdp, "metadata", "semantic", "psc-to-gcdfo.sssom.tsv")
  )
  expect_identical(names(written$metadata$curie_map), c("gcdfo", "psc"))
})

test_that("write_sdp_sssom refuses an in-memory set that redefines a built-in prefix", {
  # A parsed set handed to the writer never passes back through the file
  # parser, so the rule has to hold on the in-memory path as well, and before
  # anything is written.
  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())
  redefined <- read_sssom_mapping_set(source)
  redefined$metadata$curie_map$skos <- "https://example.org/skos#"

  sdp <- withr::local_tempdir()
  expect_error(
    write_sdp_sssom(sdp, mapping_sets = redefined),
    "redefines built-in prefix.*skos"
  )
  expect_false(file.exists(file.path(sdp, "metadata", "semantic")))
})

test_that("SSSOM mapping sets cannot carry decompositions or literal assignments", {
  root <- withr::local_tempdir()

  decomposition_path <- file.path(root, "decomposition.sssom.tsv")
  decomposition <- sub(
    "mapping_justification\n",
    "mapping_justification\tcomponent_id\n",
    sssom_test_text(),
    fixed = TRUE
  )
  decomposition <- sub(
    "semapv:ManualMappingCuration\n",
    "semapv:ManualMappingCuration\tsmn:SpawnerStageContext\n",
    decomposition,
    fixed = TRUE
  )
  sssom_test_write_raw(decomposition_path, decomposition)
  expect_error(read_sssom_mapping_set(decomposition_path), "decomposition|component_id")

  literal_path <- file.path(root, "literal.sssom.tsv")
  literal <- sub(
    "mapping_justification\n",
    "mapping_justification\tobject_type\n",
    sssom_test_text(extra_prefixes =
      "#   rdfs: http://www.w3.org/2000/01/rdf-schema#"),
    fixed = TRUE
  )
  literal <- sub(
    "semapv:ManualMappingCuration\n",
    "semapv:ManualMappingCuration\trdfs literal\n",
    literal,
    fixed = TRUE
  )
  sssom_test_write_raw(literal_path, literal)
  expect_error(read_sssom_mapping_set(literal_path), "literal")
})

test_that("write_sdp_sssom writes deterministic mapping sets and manifest provenance", {
  source_root <- withr::local_tempdir()
  first_source <- file.path(source_root, "z-gaps.sssom.tsv")
  second_source <- file.path(source_root, "a-approved.sssom.tsv")
  sssom_test_write_raw(
    first_source,
    sssom_test_text(
      mapping_set_id = "https://example.org/mappings/z-gaps",
      object_source = "https://w3id.org/smn/",
      object_source_version = "2026-07-31"
    )
  )
  sssom_test_write_raw(
    second_source,
    sssom_test_text(
      mapping_set_id = "https://example.org/mappings/a-approved"
    )
  )

  first_sdp <- withr::local_tempdir()
  second_sdp <- withr::local_tempdir()
  first_manifest_path <- write_sdp_sssom(
    first_sdp,
    mapping_sets = c(first_source, second_source)
  )
  second_manifest_path <- write_sdp_sssom(
    second_sdp,
    mapping_sets = c(second_source, first_source)
  )

  expect_identical(
    first_manifest_path,
    file.path(
      normalizePath(first_sdp, winslash = "/", mustWork = TRUE),
      "metadata",
      "semantic",
      "mapping-sets.json"
    )
  )
  first_files <- sort(list.files(
    file.path(first_sdp, "metadata", "semantic"),
    full.names = FALSE
  ))
  second_files <- sort(list.files(
    file.path(second_sdp, "metadata", "semantic"),
    full.names = FALSE
  ))
  expect_identical(first_files, second_files)
  for (file in first_files) {
    expect_identical(
      readBin(
        file.path(first_sdp, "metadata", "semantic", file),
        what = "raw",
        n = file.info(file.path(first_sdp, "metadata", "semantic", file))$size
      ),
      readBin(
        file.path(second_sdp, "metadata", "semantic", file),
        what = "raw",
        n = file.info(file.path(second_sdp, "metadata", "semantic", file))$size
      )
    )
  }

  manifest <- sssom_test_manifest(first_manifest_path)
  expect_identical(manifest$schema_version, "1.0")
  expect_identical(manifest$sssom_version, "1.1")
  expect_identical(
    vapply(manifest$mapping_sets, `[[`, character(1), "mapping_set_id"),
    sort(vapply(manifest$mapping_sets, `[[`, character(1), "mapping_set_id"))
  )
  expect_true(all(vapply(
    manifest$mapping_sets,
    function(entry) grepl(
      "^metadata/semantic/[A-Za-z0-9._-]+\\.sssom\\.tsv$",
      entry$path
    ),
    logical(1)
  )))
  expect_true(all(vapply(
    manifest$mapping_sets,
    function(entry) grepl("^[0-9a-f]{64}$", entry$sha256),
    logical(1)
  )))
  expect_true(all(vapply(
    manifest$mapping_sets,
    function(entry) identical(entry$row_count, 1L),
    logical(1)
  )))
  expect_identical(
    manifest$provenance$generated_by,
    "metasalmon::write_sdp_sssom"
  )
  expect_false(grepl(source_root, paste(readLines(first_manifest_path), collapse = ""), fixed = TRUE))
  expect_true(isTRUE(validate_sdp_sssom(first_sdp)))
})

test_that("write_sdp_sssom is explicit, non-inventive, and overwrite-safe", {
  sdp <- withr::local_tempdir()

  expect_null(write_sdp_sssom(sdp, mapping_sets = NULL))
  expect_false(file.exists(file.path(sdp, "metadata", "semantic")))

  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())
  manifest_path <- write_sdp_sssom(sdp, mapping_sets = source)
  before <- readBin(manifest_path, "raw", n = file.info(manifest_path)$size)

  expect_error(
    write_sdp_sssom(sdp, mapping_sets = source),
    "already exists|overwrite"
  )
  expect_identical(
    write_sdp_sssom(sdp, mapping_sets = source, overwrite = TRUE),
    manifest_path
  )
  after <- readBin(manifest_path, "raw", n = file.info(manifest_path)$size)
  expect_identical(after, before)
})

test_that("validate_sdp_sssom detects unsafe paths and manifest drift", {
  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())

  unsafe_sdp <- withr::local_tempdir()
  unsafe_manifest_path <- write_sdp_sssom(unsafe_sdp, mapping_sets = source)
  unsafe_manifest <- sssom_test_manifest(unsafe_manifest_path)
  unsafe_manifest$mapping_sets[[1]]$path <- "metadata/semantic/../outside.sssom.tsv"
  writeLines(
    jsonlite::toJSON(unsafe_manifest, auto_unbox = TRUE, pretty = TRUE),
    unsafe_manifest_path,
    useBytes = TRUE
  )
  expect_error(validate_sdp_sssom(unsafe_sdp), "safe relative|unsafe")

  drift_sdp <- withr::local_tempdir()
  drift_manifest_path <- write_sdp_sssom(drift_sdp, mapping_sets = source)
  drift_manifest <- sssom_test_manifest(drift_manifest_path)
  drift_manifest$mapping_sets[[1]]$sha256 <- paste(rep("0", 64L), collapse = "")
  writeLines(
    jsonlite::toJSON(drift_manifest, auto_unbox = TRUE, pretty = TRUE),
    drift_manifest_path,
    useBytes = TRUE
  )
  expect_error(validate_sdp_sssom(drift_sdp), "SHA-256|hash")
})

test_that("SSSOM public entry points are exported", {
  expect_true("read_sssom_mapping_set" %in% getNamespaceExports("metasalmon"))
  expect_true("write_sdp_sssom" %in% getNamespaceExports("metasalmon"))
  expect_true("validate_sdp_sssom" %in% getNamespaceExports("metasalmon"))
})

test_that("the validator accepts a metasalmonpy-written manifest provenance", {
  # Parity-deviations register row 11: the Python mirror writes
  # byte-identical mapping-set artifacts and honestly names itself in the
  # manifest provenance. Rejecting that provenance would make every
  # Python-written SDP fail R validation for no data reason.
  sdp <- withr::local_tempdir()
  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())
  write_sdp_sssom(sdp, mapping_sets = source, overwrite = TRUE)

  manifest_path <- file.path(sdp, "metadata", "semantic", "mapping-sets.json")
  manifest <- jsonlite::read_json(manifest_path, simplifyVector = FALSE)
  manifest$provenance <- list(
    generated_by = "metasalmonpy.write_sdp_sssom",
    metasalmonpy_version = "0.1.7"
  )
  writeLines(
    jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    manifest_path
  )

  expect_true(isTRUE(validate_sdp_sssom(sdp)))

  # An unknown generator, or a known one missing its version, stays rejected.
  manifest$provenance <- list(generated_by = "someone-else", version = "1")
  writeLines(
    jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    manifest_path
  )
  expect_error(validate_sdp_sssom(sdp), "provenance is incomplete")
  manifest$provenance <- list(generated_by = "metasalmonpy.write_sdp_sssom")
  writeLines(
    jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    manifest_path
  )
  expect_error(validate_sdp_sssom(sdp), "provenance is incomplete")
})

test_that("validate_salmon_datapackage refuses a corrupt SSSOM artifact", {
  # #49 (hub B-49). The end-to-end validator reported success over a
  # mapping-set manifest whose SHA-256 no longer matched its bytes; only the
  # KNB publication and archive paths ran validate_sdp_sssom(). Presence is
  # detected the way those two paths detect it -- by the manifest, never by
  # scanning metadata/semantic -- so an unapproved draft there stays local.
  root <- withr::local_tempdir()
  make_eml_test_sdp(root)
  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())
  manifest_path <- write_sdp_sssom(root, mapping_sets = source)
  expect_no_error(
    suppressWarnings(suppressMessages(validate_salmon_datapackage(root)))
  )

  manifest <- sssom_test_manifest(manifest_path)
  manifest$mapping_sets[[1]]$sha256 <- paste(rep("0", 64L), collapse = "")
  writeLines(
    jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE),
    manifest_path,
    useBytes = TRUE
  )
  expect_error(
    suppressWarnings(suppressMessages(validate_salmon_datapackage(root))),
    "SHA-256|hash"
  )
})

test_that("validate_salmon_datapackage never evaluates an !expr tag in SSSOM metadata", {
  # Codex security review of #111 (P1 advisory). Because the validator now
  # reaches the SSSOM reader during routine validation of a collaborator's
  # package, the reader's `yaml::yaml.load()` on the embedded metadata block
  # must never evaluate R: `mapping_set_title: !expr system("...")` would run
  # before any field or hash check, and none of those checks authenticates
  # the file's author. yaml's own default is `getOption("yaml.eval.expr",
  # FALSE)`, so the worst case is a session that turned the option on; the
  # reader passes `eval.expr = FALSE` explicitly so that option cannot reach
  # it. The tag is installed by patching the bytes the manifest already
  # binds (and its SHA-256) so the only reader that meets it is the
  # validator's. The reader must refuse the tag rather than return its
  # unevaluated payload as a metadata value.
  root <- withr::local_tempdir()
  make_eml_test_sdp(root)
  source <- file.path(withr::local_tempdir(), "approved.sssom.tsv")
  sssom_test_write_raw(
    source,
    sssom_test_text(extra_metadata = "# mapping_set_title: Approved mappings")
  )
  manifest_path <- write_sdp_sssom(root, mapping_sets = source)
  manifest <- sssom_test_manifest(manifest_path)
  installed <- file.path(root, manifest$mapping_sets[[1]]$path)

  sentinel <- file.path(withr::local_tempdir(), "evaluated")
  expression_title <- sprintf("file.create(\"%s\")", sentinel)
  # The canonical writer renders this scalar plain, with no space after `#`
  # (B-350); the patch replaces that line.
  text <- rawToChar(readBin(installed, "raw", file.info(installed)$size))
  benign_line <- "#mapping_set_title: Approved mappings"
  expect_match(text, benign_line, fixed = TRUE)
  text <- sub(
    benign_line,
    paste0("#mapping_set_title: !expr ", expression_title),
    text,
    fixed = TRUE
  )
  sssom_test_write_raw(installed, text)
  manifest$mapping_sets[[1]]$sha256 <- digest::digest(
    charToRaw(enc2utf8(text)),
    algo = "sha256",
    serialize = FALSE
  )
  writeLines(
    jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE),
    manifest_path,
    useBytes = TRUE
  )

  withr::local_options(yaml.eval.expr = TRUE)
  expect_error(
    suppressWarnings(suppressMessages(validate_salmon_datapackage(root))),
    "explicit YAML tags"
  )
  expect_false(file.exists(sentinel))
  expect_error(
    suppressWarnings(read_sssom_mapping_set(installed)),
    paste0(basename(installed), ".*explicit YAML tags")
  )
  expect_false(file.exists(sentinel))
})

test_that("SSSOM metadata refuses YAML node tags and keeps exclamation text", {
  root <- withr::local_tempdir()
  tagged <- c(
    "! X",
    "!!! X",
    "!foo X",
    "!foo'bar X",
    "!f%6fo X",
    "!!str X",
    "&a !foo X",
    "!<tag:yaml.org,2002:str> X",
    "!<tag:yaml.org,2002:%73tr> X",
    "!<tag:example.org,2026:foo'bar> X",
    "!<tag:example.org,2026:f%6fo> X",
    "[!foo X]",
    "[!foo'bar X]",
    '["!foo", !foo\'bar X]',
    "{item: !foo X}",
    "{item: !foo'bar X}",
    "{'x !a': ', !b', k: !foo X}",
    "[&a !foo X]",
    '{"item":!foo X}',
    "{? !foo x: y}",
    "[? !foo x: y]",
    "{? &a !foo x: y}"
  )
  for (i in seq_along(tagged)) {
    path <- file.path(root, sprintf("tagged-%02d.sssom.tsv", i))
    sssom_test_write_raw(
      path,
      sssom_test_text(extra_metadata = paste0("# mapping_set_title: ", tagged[[i]]))
    )
    expect_error(
      read_sssom_mapping_set(path),
      paste0(basename(path), ".*explicit YAML tags"),
      info = tagged[[i]]
    )
  }

  nested <- sub(
    "#   psc: https://w3id.org/psc/vocab/concept/",
    "#   psc: !foo https://w3id.org/psc/vocab/concept/",
    sssom_test_text(),
    fixed = TRUE
  )
  nested_path <- file.path(root, "nested-tag.sssom.tsv")
  sssom_test_write_raw(nested_path, nested)
  expect_error(
    read_sssom_mapping_set(nested_path),
    paste0(basename(nested_path), ".*explicit YAML tags")
  )

  multiline <- list(
    c("# mapping_set_title: [", "#   Good,", "#   !foo X", "# ]"),
    c("# mapping_set_title: {", "#   item: !foo X", "# }")
  )
  for (i in seq_along(multiline)) {
    path <- file.path(root, sprintf("multiline-%02d.sssom.tsv", i))
    sssom_test_write_raw(path, sssom_test_text(extra_metadata = multiline[[i]]))
    expect_error(
      read_sssom_mapping_set(path),
      paste0(basename(path), ".*explicit YAML tags")
    )
  }

  ordinary <- c(
    '"!foo X"' = "!foo X",
    '"!f%6fo X"' = "!f%6fo X",
    "\"!foo'bar X\"" = "!foo'bar X",
    "'!!str X'" = "!!str X",
    "'!<tag:yaml.org,2002:%73tr> X'" = "!<tag:yaml.org,2002:%73tr> X",
    "'!<tag:example.org,2026:f%6fo> X'" = "!<tag:example.org,2026:f%6fo> X",
    "'? !foo X'" = "? !foo X",
    '["!foo X"]' = "!foo X",
    "[\"!foo'bar X\"]" = "!foo'bar X",
    "Good !foo title" = "Good !foo title",
    "Good [!foo] title" = "Good [!foo] title",
    "[https:!text]" = "https:!text",
    "[Good ? !foo]" = "Good ? !foo"
  )
  for (i in seq_along(ordinary)) {
    path <- file.path(root, sprintf("ordinary-%02d.sssom.tsv", i))
    sssom_test_write_raw(
      path,
      sssom_test_text(extra_metadata = paste0("# mapping_set_title: ", names(ordinary)[[i]]))
    )
    expect_identical(
      read_sssom_mapping_set(path)$metadata$mapping_set_title,
      unname(ordinary[[i]])
    )
  }

  # Multiple quoted bangs in one flow mapping must not create a tag when the
  # disposable bulk replacement realigns the quote boundaries.
  quoted_flow_path <- file.path(root, "quoted-flow-bangs.sssom.tsv")
  sssom_test_write_raw(
    quoted_flow_path,
    sssom_test_text(
      extra_metadata = "# mapping_set_title: {'x !a': ', !b', k: v}"
    )
  )
  # The read still stops, because a text field holds no map (hub item B-629;
  # this was read as `, !b|v`), but for that reason and not for a tag.
  quoted_flow_message <- tryCatch(
    {
      read_sssom_mapping_set(quoted_flow_path)
      ""
    },
    error = function(error) gsub("[[:space:]]+", " ", conditionMessage(error))
  )
  expect_false(grepl("explicit YAML tags", quoted_flow_message, fixed = TRUE))
  expect_true(grepl(
    "YAML read \"x !a\" as the name of a value",
    quoted_flow_message,
    fixed = TRUE
  ))

  block_path <- file.path(root, "block-text.sssom.tsv")
  sssom_test_write_raw(
    block_path,
    sssom_test_text(extra_metadata = c("# mapping_set_title: |", "#   !foo X"))
  )
  expect_identical(
    read_sssom_mapping_set(block_path)$metadata$mapping_set_title,
    "!foo X"
  )

  # Quoting may span physical YAML lines. A leading exclamation mark on the
  # next line is still part of the quoted scalar, not a node tag.
  for (quote in c('"', "'")) {
    path <- file.path(root, paste0("multiline-quoted-", charToRaw(quote), ".sssom.tsv"))
    sssom_test_write_raw(
      path,
      sssom_test_text(extra_metadata = c(
        paste0("# mapping_set_title: ", quote),
        paste0("#   !foo X", quote)
      ))
    )
    expect_identical(
      read_sssom_mapping_set(path)$metadata$mapping_set_title,
      "!foo X"
    )
  }

  # A quote or tag-looking token inside earlier plain text, a YAML comment,
  # or a block scalar cannot hide a real tag or become one itself.
  preceding_values <- c("a:'", 'a:"', "Good # note:'", '"!foo"', "'!foo'")
  for (i in seq_along(preceding_values)) {
    preceding <- preceding_values[[i]]
    path <- file.path(root, sprintf("tag-after-text-%02d.sssom.tsv", i))
    sssom_test_write_raw(
      path,
      sssom_test_text(extra_metadata = c(
        paste0("# mapping_set_description: ", preceding),
        "# mapping_set_title: !foo X"
      ))
    )
    expect_error(read_sssom_mapping_set(path), "explicit YAML tags")
  }

  explicit_key_path <- file.path(root, "explicit-mapping-key-tag.sssom.tsv")
  explicit_key <- sub(
    "#   psc: https://w3id.org/psc/vocab/concept/",
    paste("#   ? psc", "#   : !foo https://w3id.org/psc/vocab/concept/", sep = "\n"),
    sssom_test_text(),
    fixed = TRUE
  )
  sssom_test_write_raw(explicit_key_path, explicit_key)
  expect_error(read_sssom_mapping_set(explicit_key_path), "explicit YAML tags")

  tag_directive_path <- file.path(root, "primary-tag-directive.sssom.tsv")
  sssom_test_write_raw(
    tag_directive_path,
    paste0(
      "# %TAG ! tag:example.org,2026:\n",
      "# ---\n",
      sssom_test_text(extra_metadata = "# mapping_set_title: !foo X")
    )
  )
  expect_error(read_sssom_mapping_set(tag_directive_path), "explicit YAML tags")

  custom_handle_path <- file.path(root, "custom-tag-directive.sssom.tsv")
  sssom_test_write_raw(
    custom_handle_path,
    paste0(
      "# %TAG !e! tag:example.org,2026:\n",
      "# ---\n",
      sssom_test_text(extra_metadata = "# mapping_set_title: !e!foo X")
    )
  )
  expect_error(read_sssom_mapping_set(custom_handle_path), "explicit YAML tags")

  # A verbatim-tag-looking literal must not consume a later real tag in the
  # disposable probe, even when YAML has no whitespace around a flow comma.
  verbatim_literal_cases <- list(
    c('# mapping_set_description: "!<text" # > later',
      "# mapping_set_title: !foo X"),
    '# mapping_set_title: ["!<text", !foo X>]',
    '# mapping_set_title: [Good !<text,!foo,more>]'
  )
  for (i in seq_along(verbatim_literal_cases)) {
    path <- file.path(root, sprintf("verbatim-looking-text-%02d.sssom.tsv", i))
    sssom_test_write_raw(
      path,
      sssom_test_text(extra_metadata = verbatim_literal_cases[[i]])
    )
    expect_error(read_sssom_mapping_set(path), "explicit YAML tags")
  }

  literal_bang_key_path <- file.path(root, "literal-bang-key-tag.sssom.tsv")
  sssom_test_write_raw(
    literal_bang_key_path,
    sssom_test_text(extra_metadata = "# mapping_set_title: {a!text: !foo X}")
  )
  expect_error(read_sssom_mapping_set(literal_bang_key_path), "explicit YAML tags")

  continuations <- list(
    c("# mapping_set_title: Good", "#   !foo"),
    c("# mapping_set_title: Good", "#   - !foo")
  )
  for (i in seq_along(continuations)) {
    path <- file.path(root, sprintf("plain-continuation-%02d.sssom.tsv", i))
    sssom_test_write_raw(path, sssom_test_text(extra_metadata = continuations[[i]]))
    expect_identical(
      read_sssom_mapping_set(path)$metadata$mapping_set_title,
      c("Good !foo", "Good - !foo")[[i]]
    )
  }

  flow_text_path <- file.path(root, "flow-text.sssom.tsv")
  sssom_test_write_raw(
    flow_text_path,
    sssom_test_text(extra_metadata = '# mapping_set_title: [Good "text":!foo]')
  )
  expect_identical(
    read_sssom_mapping_set(flow_text_path)$metadata$mapping_set_title,
    'Good "text":!foo'
  )

  sequence_block_path <- file.path(root, "sequence-block-text.sssom.tsv")
  sssom_test_write_raw(
    sequence_block_path,
    sssom_test_text(extra_metadata = c("# creator_label:", "#   - |", "#     !foo"))
  )
  expect_identical(
    read_sssom_mapping_set(sequence_block_path)$metadata$creator_label,
    "!foo"
  )
})

test_that("an explicit YAML tag after a document boundary is still refused", {
  root <- withr::local_tempdir()
  two_documents <- function(second_title) {
    sub(
      "\nsubject_id\t",
      paste0("\n# ---\n# mapping_set_title: ", second_title, "\nsubject_id\t"),
      sssom_test_text(),
      fixed = TRUE
    )
  }

  plain_path <- file.path(root, "plain-second-document.sssom.tsv")
  sssom_test_write_raw(plain_path, two_documents("Plain title"))
  expect_identical(
    read_sssom_mapping_set(plain_path)$metadata$mapping_set_id,
    "https://example.org/mappings/psc-to-gcdfo"
  )

  tagged_path <- file.path(root, "tagged-second-document.sssom.tsv")
  sssom_test_write_raw(tagged_path, two_documents("!foo X"))
  expect_error(
    read_sssom_mapping_set(tagged_path),
    paste0(basename(tagged_path), ".*explicit YAML tags")
  )
})

test_that("ordinary SSSOM exclamation text does not reparse metadata per bang", {
  root <- withr::local_tempdir()
  bangs <- paste(rep("!", 80L), collapse = "")
  original_yaml_load <- yaml::yaml.load

  ordinary <- list(
    quoted = paste0('# mapping_set_title: "', bangs, '"'),
    comment = c(paste0("# # ", bangs), "# mapping_set_title: Plain"),
    block = c("# mapping_set_title: |", paste0("#   ", bangs)),
    plain = paste0("# mapping_set_title: Plain ", bangs),
    flow = paste0("# mapping_set_title: ['", bangs, "']"),
    multiline = c('# mapping_set_title: "first', paste0("#   ", bangs, '"')),
    single_quote_bang = "# mapping_set_title: '!'",
    flow_single_quote_bang = "# mapping_set_title: ['!']"
  )
  for (case in names(ordinary)) {
    path <- file.path(root, paste0(case, "-many-bangs.sssom.tsv"))
    sssom_test_write_raw(path, sssom_test_text(extra_metadata = ordinary[[case]]))
    parse_calls <- 0L
    parsed <- testthat::with_mocked_bindings(
      read_sssom_mapping_set(path),
      yaml.load = function(...) {
        parse_calls <<- parse_calls + 1L
        original_yaml_load(...)
      },
      .package = "yaml"
    )
    expected <- switch(case,
      comment = "Plain",
      plain = paste0("Plain ", bangs),
      multiline = paste("first", bangs),
      single_quote_bang = "!",
      flow_single_quote_bang = "!",
      bangs
    )
    expect_identical(parsed$metadata$mapping_set_title, expected, info = case)
    # The public reader also parses the unmodified metadata once. A bounded
    # number of probe parses keeps literal text linear in its own length.
    expect_lte(parse_calls, 3L)
  }

  # Masking a literal line must leave a later real tag visible after each
  # syntax class, without reparsing the whole document 80 times.
  before_tag <- list(
    quoted = paste0('# mapping_set_description: "', bangs, '"'),
    comment = paste0("# # ", bangs),
    block = c("# mapping_set_description: |", paste0("#   ", bangs)),
    plain = paste0("# mapping_set_description: Plain ", bangs),
    flow = paste0("# mapping_set_description: ['", bangs, "']"),
    multiline = c('# mapping_set_description: "first', paste0("#   ", bangs, '"')),
    single_quote_bang = "# mapping_set_description: '!'",
    flow_single_quote_bang = "# mapping_set_description: ['!']"
  )
  for (case in names(before_tag)) {
    path <- file.path(root, paste0(case, "-bangs-then-tag.sssom.tsv"))
    sssom_test_write_raw(path, sssom_test_text(extra_metadata = c(
      before_tag[[case]], "# mapping_set_title: !foo X"
    )))
    parse_calls <- 0L
    testthat::with_mocked_bindings(
      expect_error(read_sssom_mapping_set(path), "explicit YAML tags"),
      yaml.load = function(...) {
        parse_calls <<- parse_calls + 1L
        original_yaml_load(...)
      },
      .package = "yaml"
    )
    expect_lte(parse_calls, 3L)
  }
})

# B-269: schema ranges are distinct. These optional fields are not CURIEs.
sssom_test_optional_slots <- function(values) {
  lines <- strsplit(sssom_test_text(), "\n", fixed = TRUE)[[1]]
  header <- which(startsWith(lines, "subject_id\t"))
  lines[[header]] <- paste(lines[[header]], paste(names(values), collapse = "\t"), sep = "\t")
  lines[[header + 1L]] <- paste(lines[[header + 1L]], paste(values, collapse = "\t"), sep = "\t")
  paste0(paste(lines, collapse = "\n"), "\n")
}

test_that("SSSOM optional fields use their enum or string schema ranges", {
  root <- withr::local_tempdir()
  values <- c(
    predicate_type = "owl annotation property",
    subject_category = "fishing gear",
    object_category = "sampling method",
    similarity_measure = "Levenshtein distance"
  )
  for (field in names(values)) {
    path <- file.path(root, paste0(field, ".sssom.tsv"))
    sssom_test_write_raw(path, sssom_test_optional_slots(values[field]))
    result <- tryCatch(read_sssom_mapping_set(path), error = identity)
    expect_false(inherits(result, "error"), info = field)
    if (!inherits(result, "error")) {
      expect_identical(result$mappings[[field]], unname(values[[field]]), info = field)
      expect_true(isTRUE(validate_sdp_sssom(path)), info = field)
    }
  }

  # An identifier-shaped free-text value needs no prefix declaration.
  path <- file.path(root, "free-text.sssom.tsv")
  sssom_test_write_raw(path, sssom_test_optional_slots(c(subject_category = "undeclared:category")))
  expect_no_error(read_sssom_mapping_set(path))
  # The ordinary entity-reference slots keep their existing rejection.
  sssom_test_write_raw(path, sssom_test_optional_slots(c(mapping_tool_id = "plain tool name")))
  expect_error(read_sssom_mapping_set(path), "mapping_tool_id.*absolute URI or compact CURIE")
})

test_that("SSSOM predicate types reject values the specification forbids", {
  path <- file.path(withr::local_tempdir(), "types.sssom.tsv")
  for (value in c("not an entity type", "owl:Class", "rdfs literal", "composed entity expression")) {
    sssom_test_write_raw(path, sssom_test_optional_slots(c(predicate_type = value)))
    expect_error(read_sssom_mapping_set(path), "predicate_type.*entity_type_enum", info = value)
  }
})

test_that("SSSOM packages round-trip the four correctly typed optional fields", {
  path <- file.path(withr::local_tempdir(), "optional.sssom.tsv")
  values <- c(predicate_type = "owl annotation property", subject_category = "fishing gear",
              object_category = "sampling method", similarity_measure = "Levenshtein distance")
  sssom_test_write_raw(path, sssom_test_optional_slots(values))
  sdp <- withr::local_tempdir()
  expect_no_error(write_sdp_sssom(sdp, mapping_sets = path))
  expect_true(isTRUE(validate_sdp_sssom(sdp)))
  written <- read_sssom_mapping_set(file.path(sdp, "metadata", "semantic", "optional.sssom.tsv"))
  for (field in names(values)) {
    expect_identical(written$mappings[[field]], unname(values[[field]]), info = field)
  }
})

test_that("SSSOM predicate_type has the same schema range in metadata and mappings", {
  path <- file.path(withr::local_tempdir(), "predicate-types.sssom.tsv")
  # All predicate-legal entity_type_enum spellings from the source snapshot.
  for (value in c("owl class", "owl object property", "owl data property",
                  "owl annotation property", "owl named individual", "skos concept",
                  "rdfs resource", "rdfs class", "rdfs datatype", "rdf property")) {
    sssom_test_write_raw(path, sssom_test_optional_slots(c(predicate_type = value)))
    expect_no_error(read_sssom_mapping_set(path))
    sssom_test_write_raw(path, sssom_test_text(extra_metadata = paste0("# predicate_type: ", value)))
    expect_no_error(read_sssom_mapping_set(path))
  }
  sssom_test_write_raw(path, sssom_test_text(extra_metadata = "# predicate_type: not an entity type"))
  expect_error(read_sssom_mapping_set(path), "predicate_type.*entity_type_enum")
})

# Hub B-432. The direct reference parser (`.ms_sssom_validate_reference()` and
# `.ms_sssom_is_unambiguous_uri()`) used its own `[[:space:]]`, which TRE
# resolves as ASCII-only under LC_CTYPE=C, so a reference containing U+3000
# IDEOGRAPHIC SPACE was refused in a UTF-8 locale and accepted under C. It now
# builds its class from `R/iri-predicates.R`, as the shared predicate does.
# Characters are built with `intToUtf8()` so nothing invisible sits in this file.
sssom_test_reference_cases <- function() {
  ideographic <- intToUtf8(0x3000L)
  nbsp <- intToUtf8(0x00A0L)
  list(
    metadata_uri = list(
      text = sub(
        "# subject_source: https://w3id.org/psc/vocab/",
        paste0("# subject_source: https://w3id.org/psc/vo", ideographic, "cab/"),
        sssom_test_text(),
        fixed = TRUE
      ),
      field = "subject_source"
    ),
    mapping_curie = list(
      text = sub(
        "gcdfo:FixedSiteCensusManual",
        paste0("gcdfo:FixedSite", ideographic, "CensusManual"),
        sssom_test_text(),
        fixed = TRUE
      ),
      field = "object_id"
    ),
    mapping_urn = list(
      text = sub(
        "gcdfo:FixedSiteCensusManual",
        paste0("urn:example:fixed", ideographic, "site"),
        sssom_test_text(),
        fixed = TRUE
      ),
      field = "object_id"
    ),
    # Controls for the existing contract: ASCII space is refused and U+00A0,
    # which is not in the class, is accepted, in either locale.
    ascii_space = list(
      text = sub(
        "gcdfo:FixedSiteCensusManual",
        "gcdfo:FixedSite CensusManual",
        sssom_test_text(),
        fixed = TRUE
      ),
      field = "object_id"
    ),
    nbsp = list(
      text = sub(
        "gcdfo:FixedSiteCensusManual",
        paste0("gcdfo:FixedSite", nbsp, "CensusManual"),
        sssom_test_text(),
        fixed = TRUE
      ),
      field = NULL
    )
  )
}

sssom_test_reference_verdicts <- function() {
  root <- withr::local_tempdir()
  cases <- sssom_test_reference_cases()
  for (case in names(cases)) {
    path <- file.path(root, paste0(case, ".sssom.tsv"))
    sssom_test_write_raw(path, cases[[case]]$text)
    field <- cases[[case]]$field
    if (is.null(field)) {
      expect_no_error(read_sssom_mapping_set(path), message = case)
    } else {
      expect_error(
        read_sssom_mapping_set(path),
        paste0(field, ".*absolute URI or compact CURIE"),
        info = case
      )
    }
  }
}

test_that("SSSOM references refuse Unicode whitespace in a UTF-8 locale", {
  skip_if_not(l10n_info()[["UTF-8"]], "needs a UTF-8 session")
  sssom_test_reference_verdicts()
})

test_that("SSSOM references refuse Unicode whitespace in the C locale", {
  withr::local_locale(c(LC_CTYPE = "C"))
  sssom_test_reference_verdicts()
})

# Hub B-350. Canonical SSSOM/TSV, one test per rule of the specification's
# "Canonical SSSOM/TSV format" section that applies to what write_sdp_sssom()
# writes (src/docs/spec-formats-tsv.md in mapping-commons/sssom at
# 667d3c579d92ad2e1a480503625eeef1e6af8e6d). Condensation and the
# extension-slot rules are not applied; R/sssom.R says why.
sssom_test_written_text <- function(text = sssom_test_text(), ...) {
  source <- file.path(withr::local_tempdir(.local_envir = parent.frame()), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  sdp <- withr::local_tempdir(.local_envir = parent.frame())
  write_sdp_sssom(sdp, mapping_sets = source, ...)
  written <- list.files(
    file.path(sdp, "metadata", "semantic"),
    pattern = "\\.sssom\\.tsv$",
    full.names = TRUE
  )
  list(
    sdp = sdp,
    path = written,
    text = rawToChar(readBin(written, what = "raw", n = file.info(written)$size))
  )
}

sssom_test_metadata_lines <- function(text) {
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  lines[startsWith(lines, "#")]
}

test_that("canonical SSSOM/TSV round-trips the canonical example byte for byte", {
  written <- sssom_test_written_text(sssom_test_canonical_text())
  expect_identical(written$text, sssom_test_canonical_text())
  # And the legacy form of the same set is rewritten into exactly those bytes.
  expect_identical(sssom_test_written_text()$text, sssom_test_canonical_text())
  # In either locale: the YAML style decisions and the sort are not locale's.
  withr::local_locale(c(LC_CTYPE = "C", LC_COLLATE = "C"))
  expect_identical(sssom_test_written_text()$text, sssom_test_canonical_text())
})

test_that("canonical SSSOM/TSV puts no space between # and the YAML", {
  lines <- sssom_test_metadata_lines(sssom_test_written_text()$text)
  expect_true(length(lines) > 0L)
  # A top-level slot starts right after `#`; only YAML's own two-space
  # indentation of a nested line may follow it.
  expect_false(any(grepl("^# [^ ]", lines)))
  expect_true(all(grepl("^#([^ ]|  [^ ])", lines)))
})

test_that("canonical SSSOM/TSV writes curie_map in its MappingSet slot position", {
  lines <- sssom_test_metadata_lines(sssom_test_written_text()$text)
  keys <- sub(":.*$", "", lines[!startsWith(lines, "#  ")])
  expect_identical(
    keys,
    c(
      "#sssom_version", "#curie_map", "#mapping_set_id", "#mapping_set_version",
      "#license", "#subject_source", "#subject_source_version",
      "#object_source", "#object_source_version"
    )
  )
})

test_that("canonical SSSOM/TSV keeps no built-in and no unused prefix in curie_map", {
  text <- sssom_test_text(extra_prefixes = c(
    "#   unused: https://example.org/unused/",
    "#   owl: http://www.w3.org/2002/07/owl#"
  ))
  written <- sssom_test_written_text(text)
  lines <- sssom_test_metadata_lines(written$text)
  prefixes <- sub("^#  ([^:]+):.*$", "\\1", lines[startsWith(lines, "#  ")])
  expect_identical(prefixes, c("gcdfo", "psc"))
  expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
})

test_that("canonical SSSOM/TSV leaves out curie_map when a set uses only built-in prefixes", {
  text <- sssom_test_text(rows = paste(
    "owl:Thing", "Thing", "skos:exactMatch", "rdfs:Resource", "Resource",
    "semapv:ManualMappingCuration",
    sep = "\t"
  ))
  written <- sssom_test_written_text(text)
  expect_false(any(startsWith(sssom_test_metadata_lines(written$text), "#curie_map")))
  reread <- read_sssom_mapping_set(written$path)
  expect_length(reread$metadata$curie_map, 0L)
  expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
})

test_that("canonical SSSOM/TSV writes scalars plain when YAML would read them back unchanged", {
  text <- sssom_test_text(extra_metadata = c(
    "# mapping_set_title: \"Gear: census methods\"",
    "# mapping_set_description: \"yes\"",
    "# comment: \"Plain text, no indicators\""
  ))
  written <- sssom_test_written_text(text)
  lines <- sssom_test_metadata_lines(written$text)
  expect_true("#sssom_version: \"1.1\"" %in% lines)
  expect_true("#mapping_set_version: 2026-07-31" %in% lines)
  expect_true("#object_source_version: 0.0.8" %in% lines)
  expect_true("#mapping_set_title: \"Gear: census methods\"" %in% lines)
  expect_true("#mapping_set_description: \"yes\"" %in% lines)
  expect_true("#comment: Plain text, no indicators" %in% lines)
  reread <- read_sssom_mapping_set(written$path)
  expect_identical(reread$metadata$mapping_set_title, "Gear: census methods")
  expect_identical(reread$metadata$mapping_set_description, "yes")
})

test_that("every value the canonical writer writes plain reads back as the same string", {
  values <- c(
    "2026-07-31", "0.0.8", "v0.2.0", "1.1", "1", "-1", "+1", "1_000", "1,2",
    "0x1F", "0o17", "017", "0b101", "1:20", ".inf", "-.5", "1e3", "1.0e+3",
    "yes", "No", "on", "OFF", "y", "~", "null", "<<", "=", "true",
    "https://w3id.org/gcdfo/salmon#", "a #b", "a: b", "a:", "-x", "?x",
    "[x]", "x, y", "caf\u00e9", "tab\there"
  )
  for (value in values) {
    rendered <- .ms_sssom_yaml_scalar(value)
    reread <- yaml::yaml.load(paste0("k: ", rendered), eval.expr = FALSE)$k
    expect_identical(reread, value, info = value)
  }
  expect_identical(.ms_sssom_yaml_scalar("0.0.8"), "0.0.8")
  expect_identical(.ms_sssom_yaml_scalar("1.1"), "\"1.1\"")
})

test_that("canonical SSSOM/TSV writes a multivalued metadata slot as a block sequence", {
  text <- sssom_test_text(extra_metadata = c(
    "# creator_id:",
    "#   - psc:PSC-CV-000001",
    "# see_also: https://example.org/one"
  ))
  written <- sssom_test_written_text(text)
  lines <- strsplit(written$text, "\n", fixed = TRUE)[[1]]
  at <- match("#creator_id:", lines)
  expect_false(is.na(at))
  expect_identical(lines[[at + 1L]], "#  - psc:PSC-CV-000001")
  at <- match("#see_also:", lines)
  expect_false(is.na(at))
  expect_identical(lines[[at + 1L]], "#  - https://example.org/one")
  reread <- read_sssom_mapping_set(written$path)
  expect_identical(reread$metadata$creator_id, "psc:PSC-CV-000001")
  expect_identical(reread$metadata$see_also, "https://example.org/one")
})

# Hub B-475. Every slot of the metadata block is text. yaml read an unquoted
# `1.10` as the number 1.1, so the package wrote back another version than the
# one its author gave.
test_that("an unquoted version number in SSSOM metadata is read and written as its text", {
  for (version in c("1.10", "2026.10")) {
    text <- sssom_test_text(mapping_set_version = version)
    source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
    sssom_test_write_raw(source, text)
    expect_identical(
      read_sssom_mapping_set(source)$metadata$mapping_set_version,
      version,
      info = version
    )

    written <- sssom_test_written_text(text)
    lines <- sssom_test_metadata_lines(written$text)
    # Quoted, because plain style would read back as a number.
    expect_true(
      paste0("#mapping_set_version: \"", version, "\"") %in% lines,
      info = version
    )
    manifest <- sssom_test_manifest(
      file.path(written$sdp, "metadata", "semantic", "mapping-sets.json")
    )
    expect_identical(
      manifest$mapping_sets[[1]]$mapping_set_version,
      version,
      info = version
    )
    expect_identical(
      read_sssom_mapping_set(written$path)$metadata$mapping_set_version,
      version,
      info = version
    )
    expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
  }
})

test_that("a boolean-looking title and a sequence of numbers in SSSOM metadata keep their text", {
  text <- sssom_test_text(extra_metadata = c(
    "# mapping_set_title: yes",
    "# creator_label:",
    "#   - 1.10",
    "#   - 007",
    "#   - no",
    "# see_also:",
    "#   - 2026.10"
  ))
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  metadata <- read_sssom_mapping_set(source)$metadata
  expect_identical(metadata$mapping_set_title, "yes")
  expect_identical(metadata$creator_label, "1.10|007|no")
  # A sequence with one number is one value, and it is text too.
  expect_identical(metadata$see_also, "2026.10")

  written <- sssom_test_written_text(text)
  lines <- strsplit(written$text, "\n", fixed = TRUE)[[1]]
  expect_true("#mapping_set_title: \"yes\"" %in% lines)
  at <- match("#creator_label:", lines)
  expect_false(is.na(at))
  expect_identical(
    lines[at + 1:3],
    c("#  - \"1.10\"", "#  - \"007\"", "#  - \"no\"")
  )
  at <- match("#see_also:", lines)
  expect_false(is.na(at))
  expect_identical(lines[[at + 1L]], "#  - \"2026.10\"")
  reread <- read_sssom_mapping_set(written$path)$metadata
  expect_identical(reread$mapping_set_title, "yes")
  expect_identical(reread$creator_label, "1.10|007|no")
  expect_identical(reread$see_also, "2026.10")
})

test_that("a curie_map prefix that YAML reads as a boolean keeps its name", {
  # `no:` was read as the key FALSE, so the set's own `no:` CURIEs had no
  # declared prefix. The canonical writer quotes such a prefix, and the quoted
  # form reads as before.
  rows <- paste(
    c("no:Thing", "y:Thing"), "A thing", "skos:exactMatch",
    "gcdfo:FixedSiteCensusManual", "Fixed Site Census (Manual)",
    "semapv:ManualMappingCuration",
    sep = "\t"
  )
  text <- sssom_test_text(
    rows = rows,
    extra_prefixes = c(
      "#   no: https://example.org/no/",
      "#   \"y\": https://example.org/y/"
    )
  )
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  curie_map <- read_sssom_mapping_set(source)$metadata$curie_map
  expect_true(all(c("no", "y") %in% names(curie_map)))
  expect_identical(curie_map[["no"]], "https://example.org/no/")
  expect_false("FALSE" %in% names(curie_map))

  written <- sssom_test_written_text(text)
  lines <- sssom_test_metadata_lines(written$text)
  expect_true("#  \"no\": https://example.org/no/" %in% lines)
  expect_true("#  \"y\": https://example.org/y/" %in% lines)
  expect_identical(
    names(read_sssom_mapping_set(written$path)$metadata$curie_map),
    c("gcdfo", "no", "y")
  )
})

test_that("an unquoted sssom_version of 1.10 is not version 1.1", {
  text <- sub(
    "# sssom_version: 1.1\n", "# sssom_version: 1.10\n",
    sssom_test_text(),
    fixed = TRUE
  )
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  expect_error(read_sssom_mapping_set(source), "sssom_version")
  # The unquoted form of the supported version still reads.
  sssom_test_write_raw(source, sssom_test_text())
  expect_identical(read_sssom_mapping_set(source)$metadata$sssom_version, "1.1")
})

# The guard for `.ms_sssom_yaml_text_types`: one plain scalar for each implicit
# type the `yaml` package knows, converted or not. A yaml release that starts
# to convert one more of them fails here, and the type then joins that list.
# *Retires when:* the metadata block is read by a parser that has no implicit
# types.
test_that("plain scalars in SSSOM metadata keep their source text", {
  values <- c(
    "1.10", "2026.10", "1", "007", "010", "+1", "-0", "0x1F", "0o17", "0b101",
    "1.", ".5", "-1.5", "1.5e+3", "1e3", ".inf", "-.inf", ".nan",
    ".na", ".na.integer", ".na.real", ".na.character", "NA",
    "yes", "No", "on", "OFF", "y", "n", "true", "False",
    "12345678901234567890", "1,000", "1_000", "a_b",
    "1:30", "1:30.5", "2026-07-31", "2026-07-31T10:00:00Z",
    "2026-07-31 10:00:00",
    # yaml decides the type from the start of a plain scalar when a character
    # outside ASCII follows: these were FALSE, TRUE, Inf and "no value" twice.
    "No\u00ebl Dupont", "On\u00e9sime", ".inf\u00e9", "~\u00e9tude", "null\u00e9",
    # yaml's merge key, which came back as "_yaml.merge_".
    "<<"
  )
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  for (value in values) {
    sssom_test_write_raw(source, sssom_test_text(mapping_set_version = value))
    metadata <- NULL
    expect_no_warning(metadata <- read_sssom_mapping_set(source)$metadata)
    expect_identical(metadata$mapping_set_version, value, info = value)
    # The same value as an item of a list.
    sssom_test_write_raw(source, sssom_test_text(extra_metadata = c(
      "# creator_label:", paste0("#   - ", value), "#   - plain"
    )))
    expect_no_warning(metadata <- read_sssom_mapping_set(source)$metadata)
    expect_identical(
      metadata$creator_label,
      paste0(value, "|plain"),
      info = value
    )
  }
  # A quoted value is unchanged, and "no value" is still no value.
  sssom_test_write_raw(source, sssom_test_text(mapping_set_version = "\"1.10\""))
  expect_identical(
    read_sssom_mapping_set(source)$metadata$mapping_set_version,
    "1.10"
  )
  for (value in c("~", "null", "Null", "NULL", "")) {
    sssom_test_write_raw(source, sssom_test_text(mapping_set_version = value))
    expect_error(
      read_sssom_mapping_set(source),
      "must contain one non-empty value",
      info = value
    )
    # A list whose only item is "no value" is an empty value too. It stopped
    # with R's "missing value where TRUE/FALSE needed".
    sssom_test_write_raw(source, sssom_test_text(extra_metadata = c(
      "# creator_label:", paste0("#   - ", value)
    )))
    expect_error(
      read_sssom_mapping_set(source),
      "creator_label.*must contain one non-empty value",
      info = value
    )
    # Beside other items it is left out, as before.
    sssom_test_write_raw(source, sssom_test_text(extra_metadata = c(
      "# creator_label:", paste0("#   - ", value), "#   - plain"
    )))
    expect_identical(
      read_sssom_mapping_set(source)$metadata$creator_label,
      "plain",
      info = value
    )
  }
  # In quotes each of them is text.
  sssom_test_write_raw(source, sssom_test_text(extra_metadata = c(
    "# mapping_set_title: \"~\"",
    "# creator_label: ['null', \"<<\", \"\"]"
  )))
  metadata <- read_sssom_mapping_set(source)$metadata
  expect_identical(metadata$mapping_set_title, "~")
  expect_identical(metadata$creator_label, "null|<<|")
})

test_that("a value that yaml reads by its first characters is written back as text", {
  text <- sssom_test_text(extra_metadata = c(
    "# mapping_set_title: No\u00ebl Dupont",
    "# creator_label:",
    "#   - On\u00e9sime",
    "#   - ~\u00e9tude",
    "#   - <<"
  ))
  written <- sssom_test_written_text(text)
  reread <- read_sssom_mapping_set(written$path)$metadata
  expect_identical(reread$mapping_set_title, "No\u00ebl Dupont")
  expect_identical(reread$creator_label, "On\u00e9sime|~\u00e9tude|<<")
  expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
})

# The message of the error that reading `extra_metadata` stops with, on one
# line: cli wraps a message at the width of the console, so a phrase is
# looked for after each run of white space becomes one space. No error gives
# "", so each expectation on the text fails.
sssom_test_metadata_error <- function(extra_metadata) {
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text(extra_metadata = extra_metadata))
  message <- tryCatch(
    {
      read_sssom_mapping_set(source)
      ""
    },
    error = function(error) conditionMessage(error)
  )
  gsub("[[:space:]]+", " ", message)
}

# What the message for a name and a value in a text field must say (hub item
# B-629): the file, the field, the name that YAML found, why YAML found a
# name, and the remedy with an example made from that name. `name` and
# `example` are given as the message shows them. `no_value` says that nothing
# follows the name in the file: YAML then does not say which text the file
# had, and the example is given as a condition.
expect_sssom_map_name_error <- function(extra_metadata, field, name, example,
                                        no_value = FALSE) {
  message <- sssom_test_metadata_error(extra_metadata)
  info <- paste(extra_metadata, collapse = " / ")
  expect_true(grepl("set.sssom.tsv", message, fixed = TRUE), info = info)
  expect_true(
    grepl(paste0("field ", field, " in "), message, fixed = TRUE),
    info = info
  )
  expect_true(
    grepl(
      paste0("holds text only, but YAML read \"", name, "\" as the name of a value"),
      message,
      fixed = TRUE
    ),
    info = info
  )
  expect_true(
    grepl(
      "YAML reads text that has a colon and a space in it, or a colon at its end, as a name and a value.",
      message,
      fixed = TRUE
    ),
    info = info
  )
  remedy <- if (no_value) {
    "Put the whole text of the entry in quotes. If it was this name with a colon at its end, write `"
  } else {
    "Put the text in quotes, for example `"
  }
  expect_true(
    grepl(paste0(remedy, example, "`."), message, fixed = TRUE),
    info = info
  )
  invisible(message)
}

test_that("an item of a list with a colon and a space in it is not read without its name", {
  # The first form of hub item B-629: this was read as `Pacific Region`.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - DFO: Pacific Region"),
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("a later item of a list with a colon and a space in it stops the read", {
  # This was read as `Ann|Pacific Region`.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - Ann", "#   - DFO: Pacific Region"),
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("an indented value with a colon and a space in it is not read without its name", {
  # The second form of hub item B-629: this was read as `Pacific Region`.
  expect_sssom_map_name_error(
    c("# comment:", "#   DFO: Pacific Region"),
    field = "comment", name = "DFO", example = "\"DFO: ...\""
  )
  # Two such lines were read as `Pacific Region|Vancouver`.
  expect_sssom_map_name_error(
    c("# comment:", "#   DFO: Pacific Region", "#   PSC: Vancouver"),
    field = "comment", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("an item of a list with a colon at its end says what is wrong", {
  # This stopped with "must contain one non-empty value", which did not say
  # that YAML read the text as a name.
  message <- expect_sssom_map_name_error(
    c("# creator_label:", "#   - Smith:"),
    field = "creator_label", name = "Smith", example = "\"Smith:\"",
    no_value = TRUE
  )
  expect_false(grepl("must contain one non-empty value", message, fixed = TRUE))
  # YAML gives the same map for other text with no colon at its end, so the
  # message does not say that the file had `Ann:` or `a:b:`.
  expect_sssom_map_name_error(
    "# creator_label: {Ann, Bob}",
    field = "creator_label", name = "Ann", example = "\"Ann:\"",
    no_value = TRUE
  )
  expect_sssom_map_name_error(
    "# creator_label: {a:b}",
    field = "creator_label", name = "a:b", example = "\"a:b:\"",
    no_value = TRUE
  )
})

test_that("a flow map in a text field of SSSOM metadata stops the read", {
  # Each of these was read as `Pacific Region`.
  expect_sssom_map_name_error(
    "# creator_label: {DFO: Pacific Region}",
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
  expect_sssom_map_name_error(
    "# creator_label: [DFO: Pacific Region]",
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("a map in a list in a list of SSSOM metadata stops the read", {
  # This was read as `Ann|Pacific Region`.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - - Ann", "#     - DFO: Pacific Region"),
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("a name with a list or a map as its value in SSSOM metadata stops the read", {
  # A map is a map whatever its values are. These were read as
  # `Pacific Region` and as `c`.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - DFO:", "#       - Pacific Region"),
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
  expect_sssom_map_name_error(
    c("# comment:", "#   a:", "#     b: c"),
    field = "comment", name = "a", example = "\"a: ...\""
  )
})

test_that("an empty name in SSSOM metadata stops the read", {
  # A map is a map whatever its names are. This was read as `x`.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - \"\": x"),
    field = "creator_label", name = "", example = "\": ...\""
  )
})

test_that("a name outside ASCII in SSSOM metadata stops the read", {
  # This was read as `R\u00e9gion du Pacifique`. The read stops in each
  # session. The name is looked for in a UTF-8 session only: in another one
  # cli shows a character outside ASCII as its code (`<U+00EA>`), which is a
  # property of the session and not of the reader.
  french <- c(
    "# creator_label:",
    "#   - P\u00eaches et Oc\u00e9ans Canada: R\u00e9gion du Pacifique"
  )
  for (extra in list(
    french,
    c("# creator_label:", "#   - yes\u00e9: x"),
    c("# creator_label:", "#   - ~\u00e9: x")
  )) {
    expect_true(
      grepl(
        "field creator_label in .* holds text only, but YAML read ",
        sssom_test_metadata_error(extra)
      ),
      info = paste(extra, collapse = " / ")
    )
  }
  skip_if_not(l10n_info()[["UTF-8"]], "needs a UTF-8 session")
  expect_sssom_map_name_error(
    french,
    field = "creator_label",
    name = "P\u00eaches et Oc\u00e9ans Canada",
    example = "\"P\u00eaches et Oc\u00e9ans Canada: ...\""
  )
  # yaml decides the type of a name from its first characters, so a name that
  # starts as a boolean or as "no value" is looked at too.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - yes\u00e9: x"),
    field = "creator_label", name = "yes\u00e9", example = "\"yes\u00e9: ...\""
  )
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - ~\u00e9: x"),
    field = "creator_label", name = "~\u00e9", example = "\"~\u00e9: ...\""
  )
})

test_that("the first of two names in a list of SSSOM metadata is the one reported", {
  # The search goes in the order of the file, so the message names the entry
  # that the author meets first.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - PSC: Vancouver", "#   - DFO: Pacific Region"),
    field = "creator_label", name = "PSC", example = "\"PSC: ...\""
  )
  # An item of a list in a list comes before the item after that list.
  expect_sssom_map_name_error(
    c(
      "# creator_label:", "#   - - Ann", "#     - PSC: Vancouver",
      "#   - DFO: Pacific Region"
    ),
    field = "creator_label", name = "PSC", example = "\"PSC: ...\""
  )
})

test_that("a name after a list in a list, or as a third item, of SSSOM metadata stops the read", {
  # The search goes on after a list in a list, and past the second item.
  for (extra in list(
    c("# creator_label:", "#   - [Ann, Bob]", "#   - DFO: Pacific Region"),
    c("# creator_label:", "#   - [Ann]", "#   - [DFO: Pacific Region]"),
    c("# creator_label:", "#   - Ann", "#   - Bob", "#   - DFO: Pacific Region")
  )) {
    expect_sssom_map_name_error(
      extra,
      field = "creator_label", name = "DFO", example = "\"DFO: ...\""
    )
  }
})

test_that("a name in a required field of SSSOM metadata stops the read", {
  # This was read as the address alone.
  text <- sub(
    "# license: https://creativecommons.org/licenses/by/4.0/",
    "# license:\n#   CC BY: https://creativecommons.org/licenses/by/4.0/",
    sssom_test_text(),
    fixed = TRUE
  )
  expect_true(grepl("#   CC BY: ", text, fixed = TRUE))
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  expect_error(read_sssom_mapping_set(source), "license.*holds text only")
})

test_that("the first name of a map in SSSOM metadata decides the remedy", {
  expect_sssom_map_name_error(
    c("# comment:", "#   a: b", "#   c:"),
    field = "comment", name = "a", example = "\"a: ...\""
  )
  expect_sssom_map_name_error(
    c("# comment:", "#   a:", "#   b: c"),
    field = "comment", name = "a", example = "\"a:\"", no_value = TRUE
  )
})

test_that("the example for a name with a quote or a backslash is valid quoted text", {
  # The example is quoted as the writer quotes a value, so text that is
  # copied from the message reads back as the text that the author meant.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - \"say \\\"hi\\\"\": y"),
    field = "creator_label",
    name = "say \\\"hi\\\"", example = "\"say \\\"hi\\\": ...\""
  )
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - 'back\\slash': y"),
    field = "creator_label",
    name = "back\\\\slash", example = "\"back\\\\slash: ...\""
  )
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text(extra_metadata = c(
    "# creator_label:", "#   - \"say \\\"hi\\\": ...\""
  )))
  expect_identical(
    read_sssom_mapping_set(source)$metadata$creator_label,
    "say \"hi\": ..."
  )
})

test_that("a control character in a name of SSSOM metadata does not reach the console", {
  # A terminal obeys ESC, DEL and the C1 control characters (U+009B starts a
  # control sequence as ESC and `[` do), so the message holds none of them:
  # the name and the example show each one as an escape.
  for (name in c("\\x9b31mred", "a\\x7fb", "\\e[31mred", "a\\x85b", "a\\x9fb")) {
    message <- sssom_test_metadata_error(
      c("# creator_label:", paste0("#   - \"", name, "\": y"))
    )
    codes <- utf8ToInt(message)
    expect_true(
      grepl("as the name of a value", message, fixed = TRUE),
      info = name
    )
    expect_false(any(codes < 32L | (codes >= 127L & codes <= 159L)), info = name)
  }
  message <- sssom_test_metadata_error(
    c("# creator_label:", "#   - \"\\x9b31mred\": y")
  )
  expect_true(
    grepl("for example `\"\\u009b31mred: ...\"`.", message, fixed = TRUE)
  )
})

test_that("a long name in SSSOM metadata is cut in the message", {
  # 60 characters are shown as they are.
  at_limit <- strrep("abcdef", 10)
  expect_sssom_map_name_error(
    c("# creator_label:", paste0("#   - ", at_limit, ": y")),
    field = "creator_label",
    name = at_limit, example = paste0("\"", at_limit, ": ...\"")
  )
  # A longer name is cut to 60 characters and `...`, in both places.
  cut <- paste0(at_limit, "...")
  message <- expect_sssom_map_name_error(
    c("# creator_label:", paste0("#   - ? ", at_limit, strrep("ghijklmnop", 600)), "#     : y"),
    field = "creator_label",
    name = cut, example = paste0("\"", cut, ": ...\"")
  )
  expect_false(grepl("ghijklmnop", message, fixed = TRUE))

  # The limit counts characters and not bytes: 60 characters of two bytes
  # each are not cut. A session that is not UTF-8 shows them as codes.
  skip_if_not(l10n_info()[["UTF-8"]], "needs a UTF-8 session")
  two_bytes <- strrep("\u00e9", 60)
  expect_sssom_map_name_error(
    c("# creator_label:", paste0("#   - ", two_bytes, ": y")),
    field = "creator_label",
    name = two_bytes, example = paste0("\"", two_bytes, ": ...\"")
  )
})

test_that("a list nested thousands deep in SSSOM metadata reads as before", {
  # The search for a name does not call itself for each level: with one R
  # call a level this stopped with the base R error "node stack overflow".
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  depth <- 4000L
  sssom_test_write_raw(source, sssom_test_text(extra_metadata = paste0(
    "# creator_label: ", strrep("[", depth), "Ann", strrep("]", depth)
  )))
  expect_identical(read_sssom_mapping_set(source)$metadata$creator_label, "Ann")
  # A name at that depth is still found.
  expect_sssom_map_name_error(
    paste0("# creator_label: ", strrep("[", depth), "DFO: Pacific Region", strrep("]", depth)),
    field = "creator_label", name = "DFO", example = "\"DFO: ...\""
  )
})

test_that("a name with braces in SSSOM metadata is shown and not evaluated", {
  # The name is text from the file of another person. cli evaluates braces in
  # a template as R code, so the name must reach it as data.
  withr::local_envvar(METASALMON_B629_PROBE = "evaluated-by-cli")
  name <- "{Sys.getenv('METASALMON_B629_PROBE')}"
  message <- expect_sssom_map_name_error(
    c("# creator_label:", paste0("#   - \"", name, "\": y")),
    field = "creator_label", name = name, example = paste0("\"", name, ": ...\"")
  )
  expect_false(grepl("evaluated-by-cli", message, fixed = TRUE))
  # A brace with no partner is a parse error in a cli template.
  expect_sssom_map_name_error(
    c("# creator_label:", "#   - \"rate{pct\": y"),
    field = "creator_label", name = "rate{pct", example = "\"rate{pct: ...\""
  )
})

test_that("quoted text with a colon in SSSOM metadata is read as written", {
  text <- sssom_test_text(extra_metadata = c(
    "# comment: \"DFO: Pacific Region\"",
    "# creator_label:",
    "#   - \"DFO: Pacific Region\"",
    "#   - 'PSC: Vancouver'",
    "#   - \"Smith:\"",
    # A colon with no space after it, and not at the end, is plain text.
    "#   - a:b",
    "#   - 12:30"
  ))
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  metadata <- read_sssom_mapping_set(source)$metadata
  expect_identical(metadata$comment, "DFO: Pacific Region")
  expect_identical(
    metadata$creator_label,
    "DFO: Pacific Region|PSC: Vancouver|Smith:|a:b|12:30"
  )

  # The writer puts each value that YAML would read as a name in quotes, so
  # the set that it writes reads back equal.
  written <- sssom_test_written_text(text)
  lines <- strsplit(written$text, "\n", fixed = TRUE)[[1]]
  expect_true("#comment: \"DFO: Pacific Region\"" %in% lines)
  at <- match("#creator_label:", lines)
  expect_false(is.na(at))
  expect_identical(
    lines[at + 1:5],
    c(
      "#  - \"DFO: Pacific Region\"", "#  - \"PSC: Vancouver\"",
      "#  - \"Smith:\"", "#  - a:b", "#  - \"12:30\""
    )
  )
  reread <- read_sssom_mapping_set(written$path)$metadata
  expect_identical(reread$comment, metadata$comment)
  expect_identical(reread$creator_label, metadata$creator_label)
  expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
})

test_that("a list in a list and an empty collection in SSSOM metadata read as before", {
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  # A list in a list has no name to lose: its items are the values.
  for (extra in list(
    c("# creator_label:", "#   - [Ann, Bob]"),
    c("# creator_label:", "#   - - Ann", "#     - Bob")
  )) {
    sssom_test_write_raw(source, sssom_test_text(extra_metadata = extra))
    expect_identical(
      read_sssom_mapping_set(source)$metadata$creator_label,
      "Ann|Bob",
      info = paste(extra, collapse = " / ")
    )
  }
  # An empty map or list has no name to report: it is an empty value.
  for (extra in list(
    "# creator_label: {}",
    "# creator_label: []",
    c("# creator_label:", "#   - {}")
  )) {
    sssom_test_write_raw(source, sssom_test_text(extra_metadata = extra))
    expect_error(
      read_sssom_mapping_set(source),
      "creator_label.*must contain one non-empty value",
      info = paste(extra, collapse = " / ")
    )
  }
})

test_that("a curie_map prefix named null keeps its name", {
  # yaml read the key `null` as "no value": the prefix had an empty name, the
  # read stopped with "curie_map must not be empty", and R warned about the
  # empty name.
  prefixes <- c("null", "Null", "NULL")
  rows <- paste(
    paste0(prefixes, ":Thing"), "A thing", "skos:exactMatch",
    "gcdfo:FixedSiteCensusManual", "Fixed Site Census (Manual)",
    "semapv:ManualMappingCuration",
    sep = "\t"
  )
  text <- sssom_test_text(
    rows = rows,
    extra_prefixes = sprintf("#   %s: https://example.org/%s/", prefixes, prefixes)
  )
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, text)
  curie_map <- NULL
  expect_no_warning(
    curie_map <- read_sssom_mapping_set(source)$metadata$curie_map
  )
  expect_true(all(prefixes %in% names(curie_map)))
  expect_identical(curie_map[["null"]], "https://example.org/null/")

  written <- sssom_test_written_text(text)
  lines <- sssom_test_metadata_lines(written$text)
  expect_true("#  \"null\": https://example.org/null/" %in% lines)
  expect_identical(
    names(read_sssom_mapping_set(written$path)$metadata$curie_map),
    c("NULL", "Null", "gcdfo", "null")
  )

  # "No value" for the map, or for one prefix, is still an absent entry.
  sssom_test_write_raw(source, sssom_test_text(
    extra_prefixes = c("#   unused: ~", "#   empty:")
  ))
  curie_map <- read_sssom_mapping_set(source)$metadata$curie_map
  expect_false(any(c("unused", "empty") %in% names(curie_map)))
  expect_true("gcdfo" %in% names(curie_map))
})

test_that("canonical SSSOM/TSV quotes a mapping cell only when it must", {
  row <- paste(
    "psc:PSC-CV-000001", "Net \"gill\"", "skos:exactMatch",
    "gcdfo:FixedSiteCensusManual", "Fixed Site Census (Manual)",
    "semapv:ManualMappingCuration",
    sep = "\t"
  )
  written <- sssom_test_written_text(sssom_test_text(rows = row))
  lines <- strsplit(written$text, "\n", fixed = TRUE)[[1]]
  data_line <- lines[[length(lines)]]
  expect_identical(
    strsplit(data_line, "\t", fixed = TRUE)[[1]][[2]],
    "\"Net \"\"gill\"\"\""
  )
  # Every other cell is written bare.
  expect_identical(strsplit(data_line, "\t", fixed = TRUE)[[1]][[1]], "psc:PSC-CV-000001")
  reread <- read_sssom_mapping_set(written$path)
  expect_identical(reread$mappings$subject_label, "Net \"gill\"")
  # A legacy cell with a bare inner quote still reads byte for byte.
  expect_identical(.ms_sssom_unquote_cell("Net \"gill\""), "Net \"gill\"")
  expect_identical(.ms_sssom_unquote_cell("\"a\"b\""), "\"a\"b\"")
})

test_that("canonical SSSOM/TSV rounds a double slot to at most three decimals", {
  expect_identical(
    .ms_sssom_canonical_double(c(
      "0.95000", "1.0", "0.0005", "0.0004", "0.9995", "0.12345", "1", "high", NA
    )),
    c("0.95", "1", "0.001", "0", "1", "0.123", "1", "high", NA)
  )
  header <- paste(
    "subject_id", "subject_label", "predicate_id", "object_id",
    "object_label", "mapping_justification", "confidence",
    sep = "\t"
  )
  row <- paste(
    "psc:PSC-CV-000001", "Net", "skos:exactMatch",
    "gcdfo:FixedSiteCensusManual", "Fixed Site Census (Manual)",
    "semapv:ManualMappingCuration", "0.95000",
    sep = "\t"
  )
  text <- sub(
    paste(
      "subject_id", "subject_label", "predicate_id", "object_id",
      "object_label", "mapping_justification",
      sep = "\t"
    ),
    header,
    sssom_test_text(rows = row),
    fixed = TRUE
  )
  written <- sssom_test_written_text(text)
  lines <- strsplit(written$text, "\n", fixed = TRUE)[[1]]
  expect_true(endsWith(lines[[length(lines)]], "\t0.95"))
})

test_that("canonical SSSOM/TSV sorts mappings with a missing value first", {
  mapping_set <- read_sssom_mapping_set({
    path <- file.path(withr::local_tempdir(), "set.sssom.tsv")
    sssom_test_write_raw(path, sssom_test_text(rows = c(
      paste(
        "psc:PSC-CV-000001", "Net", "skos:exactMatch",
        "gcdfo:FixedSiteCensusManual", "Fixed Site Census (Manual)",
        "semapv:ManualMappingCuration",
        sep = "\t"
      ),
      paste(
        "psc:PSC-CV-000001", "", "skos:exactMatch",
        "gcdfo:FixedSiteCensusAutomated", "Fixed Site Census (Automated)",
        "semapv:ManualMappingCuration",
        sep = "\t"
      )
    )))
    path
  })
  mapping_set$mappings$subject_label[mapping_set$mappings$subject_label == ""] <- NA
  lines <- strsplit(rawToChar(.ms_sssom_canonical_bytes(mapping_set)), "\n", fixed = TRUE)[[1]]
  data <- lines[!startsWith(lines, "#")][-1]
  expect_identical(
    vapply(strsplit(data, "\t", fixed = TRUE), `[[`, character(1), 2L),
    c("", "Net")
  )
})

test_that("validate_sdp_sssom still accepts a package in the pre-canonical byte form", {
  written <- sssom_test_written_text()
  legacy <- charToRaw(enc2utf8(sssom_test_text()))
  writeBin(legacy, written$path)
  manifest_path <- file.path(written$sdp, "metadata", "semantic", "mapping-sets.json")
  manifest <- jsonlite::read_json(manifest_path, simplifyVector = FALSE)
  manifest$mapping_sets[[1]]$sha256 <- digest::digest(legacy, algo = "sha256", serialize = FALSE)
  jsonlite::write_json(manifest, manifest_path, auto_unbox = TRUE, pretty = TRUE)
  expect_true(isTRUE(validate_sdp_sssom(written$sdp)))
})


test_that("AgentBasedMatching round-trips with its exact justification", {
  root <- withr::local_tempdir()
  source <- file.path(root, "agent.sssom.tsv")
  text <- gsub(
    "semapv:ManualMappingCuration", "semapv:AgentBasedMatching",
    sssom_test_text(), fixed = TRUE
  )
  sssom_test_write_raw(source, text)
  parsed <- read_sssom_mapping_set(source)
  expect_identical(
    parsed$mappings$mapping_justification, "semapv:AgentBasedMatching"
  )

  sdp <- file.path(root, "sdp-agent")
  dir.create(sdp)
  write_sdp_sssom(sdp, mapping_sets = parsed)
  expect_true(isTRUE(validate_sdp_sssom(sdp)))
  manifest <- sssom_test_manifest(
    file.path(sdp, "metadata", "semantic", "mapping-sets.json")
  )
  written <- read_sssom_mapping_set(
    file.path(sdp, manifest$mapping_sets[[1]]$path)
  )
  expect_identical(
    written$mappings$mapping_justification, "semapv:AgentBasedMatching"
  )
})

test_that("agent matching support still refuses unknown justifications", {
  root <- withr::local_tempdir()
  for (justification in c(
    "semapv:UnknownMatchingProcess", "semapv:AgentBasedMatchingTypo"
  )) {
    source <- file.path(root, "unknown-agent.sssom.tsv")
    text <- gsub(
      "semapv:ManualMappingCuration", justification,
      sssom_test_text(), fixed = TRUE
    )
    sssom_test_write_raw(source, text)
    expect_error(read_sssom_mapping_set(source), "mapping_justification")

    # In-memory writer inputs must pass the same closed validation gate.
    valid <- file.path(root, "valid.sssom.tsv")
    sssom_test_write_raw(valid, sssom_test_text())
    parsed <- read_sssom_mapping_set(valid)
    parsed$mappings$mapping_justification <- justification
    sdp <- file.path(root, paste0("sdp-", basename(tempfile())))
    dir.create(sdp)
    expect_error(
      write_sdp_sssom(sdp, mapping_sets = parsed), "mapping_justification"
    )
  }
})

# SSSOM predicate_modifier (hub B-450) ------------------------------------------
#
# psc-salmon-vocabularies MR !23 (merged as 3c8f1c0) lets a released PSC mapping
# set record a reviewed non-match: the column `predicate_modifier`, directly
# after `predicate_id`, with the value `Not`, which negates the predicate
# (`predicate_modifier_enum` in sssom_schema.yaml at mapping-commons/sssom
# 667d3c5, whose only permissible value is `Not`). Every file below is
# synthetic, with example.org identifiers only, so no row states a real
# non-match between real terms.

# A synthetic set shaped like the MR's example, with one positive row and one
# `Not` row. `rows` and `cardinality` let a test vary it.
sssom_test_modifier_text <- function(rows = NULL, cardinality = FALSE) {
  if (is.null(rows)) {
    rows <- c(
      paste(
        "https://example.org/subject/S-0001", "Example subject 1",
        "skos:closeMatch", "", "https://example.org/object/O-0001",
        "Example object 1", "semapv:ManualMappingCuration", "2026-07-31",
        sep = "\t"
      ),
      paste(
        "https://example.org/subject/S-0017",
        "Example subject 17", "skos:closeMatch", "Not",
        "https://example.org/object/O-0001", "Example object 1",
        "semapv:ManualMappingCuration", "2026-11-23",
        sep = "\t"
      )
    )
  }
  columns <- c(
    "subject_id", "subject_label", "predicate_id", "predicate_modifier",
    "object_id", "object_label", "mapping_justification", "mapping_date",
    if (isTRUE(cardinality)) "mapping_cardinality"
  )
  paste0(
    paste(
      c(
        "# sssom_version: \"1.1\"",
        "# mapping_set_id: https://example.org/mappings/negation-test",
        "# mapping_set_version: v1",
        "# license: https://creativecommons.org/licenses/by/4.0/",
        "# subject_source: https://example.org/subject/",
        "# subject_source_version: v1",
        "# object_source: https://example.org/object/",
        "# object_source_version: v1",
        "# curie_map:",
        "#   skos: http://www.w3.org/2004/02/skos/core#",
        "#   semapv: https://w3id.org/semapv/vocab/",
        paste(columns, collapse = "\t"),
        rows
      ),
      collapse = "\n"
    ),
    "\n"
  )
}

# One row of the modifier fixture, with a mapping_cardinality cell.
sssom_test_modifier_row <- function(subject = "S-0017",
                                    predicate = "skos:closeMatch",
                                    modifier = "",
                                    object = "https://example.org/object/O-0001",
                                    cardinality = "") {
  if (!startsWith(subject, "sssom:")) {
    subject <- paste0("https://example.org/subject/", subject)
  }
  paste(
    subject, "Label", predicate, modifier, object, "Object label",
    "semapv:ManualMappingCuration", "2026-11-23", cardinality,
    sep = "\t"
  )
}

sssom_test_read_modifier <- function(rows, cardinality = TRUE) {
  path <- withr::local_tempfile(
    fileext = ".sssom.tsv",
    .local_envir = parent.frame()
  )
  sssom_test_write_raw(path, sssom_test_modifier_text(rows, cardinality))
  read_sssom_mapping_set(path)
}

test_that("a set with predicate_modifier keeps empty and Not and writes the column after predicate_id", {
  root <- withr::local_tempdir()
  source <- file.path(root, "negation-test.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_modifier_text())

  result <- read_sssom_mapping_set(source)
  expect_identical(result$mappings$predicate_modifier, c("", "Not"))

  sdp <- file.path(root, "sdp")
  dir.create(sdp)
  write_sdp_sssom(sdp, source)
  written <- file.path(sdp, "metadata", "semantic", "negation-test.sssom.tsv")
  lines <- readLines(written, encoding = "UTF-8")
  header <- strsplit(lines[!startsWith(lines, "#")][[1]], "\t", fixed = TRUE)[[1]]
  expect_identical(
    header[seq_len(5L)],
    c("subject_id", "subject_label", "predicate_id", "predicate_modifier", "object_id")
  )
  expect_identical(
    read_sssom_mapping_set(written)$mappings$predicate_modifier,
    c("", "Not")
  )
  expect_true(isTRUE(validate_sdp_sssom(sdp)))
})

test_that("predicate_modifier is empty or exactly Not, the one value SSSOM defines", {
  for (value in c("not", "NOT", "Yes", "true", " Not", "Not ", "sssom:NegatedPredicate")) {
    expect_error(
      sssom_test_read_modifier(sssom_test_modifier_row(modifier = value)),
      "predicate_modifier.*Not",
      info = value
    )
  }

  # A missing value in memory is an empty one, as for predicate_type.
  parsed <- sssom_test_read_modifier(sssom_test_modifier_row(modifier = "Not"))
  parsed$mappings$predicate_modifier <- NA_character_
  sdp <- withr::local_tempdir()
  expect_no_error(write_sdp_sssom(sdp, parsed))

  parsed$mappings$predicate_modifier <- "Maybe"
  other <- withr::local_tempdir()
  expect_error(write_sdp_sssom(other, parsed), "predicate_modifier.*Not")
  expect_false(dir.exists(file.path(other, "metadata")))
})

test_that("a Not row is not a positive mapping beside sssom:NoTermFound", {
  rejected_and_gap <- c(
    sssom_test_modifier_row(modifier = "Not"),
    sssom_test_modifier_row(
      predicate = "skos:exactMatch",
      object = "sssom:NoTermFound",
      cardinality = "1:0"
    )
  )
  result <- sssom_test_read_modifier(rejected_and_gap)
  expect_identical(result$mappings$predicate_modifier, c("Not", ""))

  # Control: the same rows with the negation removed still contradict.
  matched_and_gap <- c(
    sssom_test_modifier_row(),
    sssom_test_modifier_row(
      predicate = "skos:exactMatch",
      object = "sssom:NoTermFound",
      cardinality = "1:0"
    )
  )
  expect_error(sssom_test_read_modifier(matched_and_gap), "contradict")
})

test_that("Not cannot negate a sssom:NoTermFound row", {
  negated_object_gap <- sssom_test_modifier_row(
    modifier = "Not",
    object = "sssom:NoTermFound",
    cardinality = "1:0"
  )
  expect_error(
    sssom_test_read_modifier(negated_object_gap),
    "predicate_modifier.*NoTermFound"
  )

  negated_subject_gap <- sssom_test_modifier_row(
    subject = "sssom:NoTermFound",
    modifier = "Not",
    cardinality = "0:1"
  )
  expect_error(
    sssom_test_read_modifier(negated_subject_gap),
    "predicate_modifier.*NoTermFound"
  )

  # Control: the same gaps without the modifier are read.
  expect_no_error(sssom_test_read_modifier(c(
    sssom_test_modifier_row(object = "sssom:NoTermFound", cardinality = "1:0"),
    sssom_test_modifier_row(subject = "sssom:NoTermFound", cardinality = "0:1")
  )))
})

test_that("a mapping both asserted and negated is a contradiction, not a duplicate", {
  asserted_and_negated <- c(
    sssom_test_modifier_row(),
    sssom_test_modifier_row(modifier = "Not")
  )
  error <- expect_error(sssom_test_read_modifier(asserted_and_negated))
  expect_match(conditionMessage(error), "asserts and negates")
  expect_no_match(conditionMessage(error), "duplicate")

  # The same quadruple twice is still a duplicate, negated or not.
  for (modifier in c("", "Not")) {
    expect_error(
      sssom_test_read_modifier(rep(sssom_test_modifier_row(modifier = modifier), 2L)),
      "duplicate",
      info = modifier
    )
  }

  # A negation of a different predicate is a different mapping.
  expect_no_error(sssom_test_read_modifier(c(
    sssom_test_modifier_row(predicate = "skos:closeMatch"),
    sssom_test_modifier_row(predicate = "skos:exactMatch", modifier = "Not")
  )))
})

# An optional column that no mapping fills (hub B-452) ---------------------------
#
# "There SHOULD be no empty columns. If none of the mappings in a set has a value
# for a given slot, that slot SHOULD be skipped when writing the header line and
# the individual mappings" (Mappings block, src/docs/spec-formats-tsv.md in
# mapping-commons/sssom at 667d3c579d92ad2e1a480503625eeef1e6af8e6d).

# The SDP in fixtures/sssom/v0.6.3-sdp/ was written by write_sdp_sssom() at
# metasalmon b5d4cf01, whose R/sssom.R is the 0.6.3 release's, before this rule
# was applied. Its table carries `record_id`, `predicate_modifier` and
# `confidence`, which no row fills. Never regenerate it with a later writer: the
# bytes of the old form are what it is for. *Retires when:* the package stops
# reading mapping sets written by 0.6.3 or earlier.
sssom_test_old_form_sdp <- function(envir = parent.frame()) {
  sdp <- withr::local_tempdir(.local_envir = envir)
  file.copy(
    testthat::test_path("fixtures", "sssom", "v0.6.3-sdp", "metadata"),
    sdp,
    recursive = TRUE
  )
  list(
    sdp = sdp,
    path = file.path(sdp, "metadata", "semantic", "empty-columns.sssom.tsv"),
    manifest = file.path(sdp, "metadata", "semantic", "mapping-sets.json")
  )
}

sssom_test_sha256 <- function(mapping_set) {
  digest::digest(
    .ms_sssom_canonical_bytes(mapping_set),
    algo = "sha256",
    serialize = FALSE
  )
}

# The header and the rows as written, each split into its fields.
sssom_test_canonical_table <- function(mapping_set) {
  text <- rawToChar(.ms_sssom_canonical_bytes(mapping_set))
  lines <- strsplit(text, "\n", fixed = TRUE)[[1]]
  lapply(lines[!startsWith(lines, "#")], .ms_sssom_split_tabs)
}

test_that("canonical SSSOM/TSV leaves out an optional column that no row fills", {
  old <- sssom_test_old_form_sdp()
  with_empty <- read_sssom_mapping_set(old$path)
  empty <- c("record_id", "predicate_modifier", "confidence")
  expect_true(all(empty %in% names(with_empty$mappings)))

  without_empty <- with_empty
  without_empty$mappings <- with_empty$mappings[setdiff(names(with_empty$mappings), empty)]
  expect_identical(sssom_test_sha256(with_empty), sssom_test_sha256(without_empty))

  # The manifest records the same SHA-256 for both, and `object_label`, which
  # one of the two rows fills, is kept.
  written <- lapply(list(with_empty, without_empty), function(mapping_set) {
    sdp <- withr::local_tempdir()
    manifest <- sssom_test_manifest(write_sdp_sssom(sdp, mapping_set))
    manifest$mapping_sets[[1]]$sha256
  })
  expect_identical(written[[1]], written[[2]])
  expect_identical(
    sssom_test_canonical_table(with_empty),
    list(
      c(
        "subject_id", "subject_label", "predicate_id", "object_id",
        "object_label", "mapping_justification", "mapping_date", "comment"
      ),
      c(
        "exs:S-0001", "Example subject 1", "skos:exactMatch", "exo:O-0001",
        "Example object 1", "semapv:ManualMappingCuration", "2026-07-31",
        "Reviewed once"
      ),
      c(
        "exs:S-0002", "Example subject 2", "skos:closeMatch", "exo:O-0002",
        "", "semapv:ManualMappingCuration", "2026-07-31", "Reviewed twice"
      )
    )
  )
})

test_that("every optional column is left out however its missing values are held", {
  base <- read_sssom_mapping_set(sssom_test_old_form_sdp()$path)
  base$mappings <- base$mappings[.ms_sssom_required_columns]
  expected <- sssom_test_sha256(base)

  # One rendering decides: these all reach the bytes as the empty string.
  missing_values <- list(
    empty = c("", ""),
    character = c(NA_character_, NA_character_),
    mixed = c("", NA),
    logical = c(NA, NA),
    number = c(NA_real_, NA_real_),
    date = as.Date(c(NA, NA)),
    factor = factor(c(NA, ""))
  )
  optional <- setdiff(.ms_sssom_column_order, .ms_sssom_required_columns)
  expect_true(length(optional) > 0L)
  moved <- character()
  for (column in optional) {
    for (held_as in names(missing_values)) {
      mapping_set <- base
      mapping_set$mappings[[column]] <- missing_values[[held_as]]
      if (!identical(sssom_test_sha256(mapping_set), expected)) {
        moved <- c(moved, paste(column, held_as))
      }
    }
  }
  expect_identical(moved, character())
  # All of them at once.
  mapping_set <- base
  mapping_set$mappings[optional] <- ""
  expect_identical(sssom_test_sha256(mapping_set), expected)
})

test_that("a column whose rendering is not empty is kept, whatever the value", {
  base <- read_sssom_mapping_set(sssom_test_old_form_sdp()$path)
  base$mappings <- base$mappings[.ms_sssom_required_columns]
  # Values another reading of the raw cells could take for missing. `NA` as text
  # is a value, a space is text, and zero and FALSE are not blank.
  values <- list(
    text_na = list(cell = c("", "NA"), written = "NA"),
    space = list(cell = c("", " "), written = " "),
    zero = list(cell = c(NA, 0), written = "0"),
    false = list(cell = c(NA, FALSE), written = "FALSE")
  )
  for (case in names(values)) {
    mapping_set <- base
    mapping_set$mappings$comment <- values[[case]]$cell
    table <- sssom_test_canonical_table(mapping_set)
    expect_identical(table[[1]], c(.ms_sssom_required_columns, "comment"), info = case)
    expect_identical(
      vapply(table[-1], `[[`, character(1), 5L),
      c("", values[[case]]$written),
      info = case
    )
  }
})

test_that("a required column is written whatever it holds", {
  # Validation refuses a blank required value, so only a direct call gets here.
  base <- read_sssom_mapping_set(sssom_test_old_form_sdp()$path)
  base$mappings <- base$mappings[.ms_sssom_required_columns]
  for (column in .ms_sssom_required_columns) {
    mapping_set <- base
    mapping_set$mappings[[column]] <- NA_character_
    table <- sssom_test_canonical_table(mapping_set)
    expect_identical(table[[1]], .ms_sssom_required_columns, info = column)
    expect_true(all(lengths(table) == length(.ms_sssom_required_columns)), info = column)
  }
})

test_that("a set with no mappings is written with the required columns only", {
  parsed <- read_sssom_mapping_set(sssom_test_old_form_sdp()$path)
  parsed$mappings <- parsed$mappings[0L, ]
  required_only <- parsed
  required_only$mappings <- parsed$mappings[.ms_sssom_required_columns]
  expect_identical(sssom_test_canonical_table(parsed), list(.ms_sssom_required_columns))
  expect_identical(sssom_test_sha256(parsed), sssom_test_sha256(required_only))

  sdp <- withr::local_tempdir()
  manifest <- sssom_test_manifest(write_sdp_sssom(sdp, parsed))
  expect_identical(manifest$mapping_sets[[1]]$row_count, 0L)
  reread <- read_sssom_mapping_set(file.path(sdp, manifest$mapping_sets[[1]]$path))
  expect_identical(names(reread$mappings), .ms_sssom_required_columns)
  expect_identical(nrow(reread$mappings), 0L)
  expect_true(isTRUE(validate_sdp_sssom(sdp)))
})

test_that("leaving out empty columns does not move the rows", {
  parsed <- read_sssom_mapping_set(sssom_test_old_form_sdp()$path)
  # Rows out of order, with an empty column before and between the slots that
  # decide the order: subject_id ties, so predicate_id and then object_id do.
  parsed$mappings <- tibble::tibble(
    object_id = c("exo:O-0002", "exo:O-0001", "exo:O-0001", "exo:O-0009"),
    record_id = "",
    predicate_modifier = NA_character_,
    subject_id = c("exs:S-0002", "exs:S-0002", "exs:S-0001", "exs:S-0002"),
    object_label = c("b", "", "", "a"),
    predicate_id = c(
      "skos:exactMatch", "skos:exactMatch", "skos:exactMatch", "skos:closeMatch"
    ),
    subject_label = "",
    mapping_justification = "semapv:ManualMappingCuration"
  )
  table <- sssom_test_canonical_table(parsed)
  expect_identical(
    table[[1]],
    c("subject_id", "predicate_id", "object_id", "object_label", "mapping_justification")
  )
  expect_identical(
    vapply(table[-1], function(fields) paste(fields[1:3], collapse = " "), character(1)),
    c(
      "exs:S-0001 skos:exactMatch exo:O-0001",
      "exs:S-0002 skos:closeMatch exo:O-0009",
      "exs:S-0002 skos:exactMatch exo:O-0001",
      "exs:S-0002 skos:exactMatch exo:O-0002"
    )
  )
  permuted <- parsed
  permuted$mappings <- parsed$mappings[c(3L, 1L, 4L, 2L), ]
  expect_identical(sssom_test_sha256(permuted), sssom_test_sha256(parsed))
})

test_that("read_sssom_mapping_set reads the set back without the empty columns", {
  old <- sssom_test_old_form_sdp()
  parsed <- read_sssom_mapping_set(old$path)
  sdp <- withr::local_tempdir()
  write_sdp_sssom(sdp, old$path)
  written <- file.path(sdp, "metadata", "semantic", "empty-columns.sssom.tsv")

  reread <- read_sssom_mapping_set(written)
  empty <- c("record_id", "predicate_modifier", "confidence")
  expect_identical(
    reread$mappings,
    parsed$mappings[setdiff(names(parsed$mappings), empty)]
  )
  expect_identical(reread$metadata, parsed$metadata)
  # Writing what was read gives the same bytes again.
  expect_identical(
    sssom_test_sha256(reread),
    sssom_test_manifest(
      file.path(sdp, "metadata", "semantic", "mapping-sets.json")
    )$mapping_sets[[1]]$sha256
  )
})

test_that("validate_sdp_sssom still accepts a package that carries empty columns", {
  old <- sssom_test_old_form_sdp()
  bytes <- readBin(old$path, what = "raw", n = file.info(old$path)$size)
  # The 0.6.3 writer's own bytes, bound by its own manifest.
  old_sha256 <- "feb2fc70666c4bf4a5147c4bb6678616dd31c5555f7d1e601047abe2dad1eabe"
  expect_identical(digest::digest(bytes, algo = "sha256", serialize = FALSE), old_sha256)
  expect_identical(sssom_test_manifest(old$manifest)$mapping_sets[[1]]$sha256, old_sha256)

  expect_true(isTRUE(validate_sdp_sssom(old$sdp)))
  expect_true(isTRUE(validate_sdp_sssom(old$path)))

  # Writing it again in place moves the bytes and the hash, and the package
  # still validates.
  write_sdp_sssom(old$sdp, old$path, overwrite = TRUE)
  expect_identical(
    sssom_test_manifest(old$manifest)$mapping_sets[[1]]$sha256,
    "a43fa501132217e6627e8f6d42970c93fa024228059a233dd591fd15c5a7cfce"
  )
  expect_true(isTRUE(validate_sdp_sssom(old$sdp)))
})

# Hub B-661. A person may change a parsed set in memory, or build one, and give
# it to write_sdp_sssom(). Such a set never passes through the file parser, so
# the writer gives each value the meaning the parser gives it in a file, and
# refuses the others before it changes a file.
sssom_test_in_memory_set <- function(envir = parent.frame()) {
  source <- file.path(withr::local_tempdir(.local_envir = envir), "set.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text())
  read_sssom_mapping_set(source)
}

# A copy of a set with one header field, or one column, set to a value.
sssom_test_with_field <- function(mapping_set, field, value) {
  mapping_set$metadata[field] <- list(value)
  mapping_set
}

# The list column that `tidyr::chop()` gives for one row: a `vctrs::list_of`,
# which is a list with a class.
sssom_test_chopped <- function(values) {
  tidyr::chop(tibble::tibble(row = 1L, value = values), "value")$value
}

sssom_test_with_column <- function(mapping_set, column, value) {
  mapping_set$mappings[[column]] <- value
  mapping_set
}

# What write_sdp_sssom() writes for one set: the bytes of the mapping file and
# the set as it reads back.
sssom_test_in_memory_written <- function(mapping_set) {
  sdp <- withr::local_tempdir()
  write_sdp_sssom(sdp, mapping_sets = mapping_set)
  written <- list.files(file.path(sdp, "metadata", "semantic"), "tsv$", full.names = TRUE)
  bytes <- readBin(written, what = "raw", n = file.info(written)$size)
  list(bytes = bytes, text = rawToChar(bytes), reread = read_sssom_mapping_set(written))
}

# Every file and directory under a package, with a hash of the bytes of each file.
sssom_test_package_state <- function(sdp) {
  entries <- sort(list.files(sdp, recursive = TRUE, all.files = TRUE, include.dirs = TRUE), method = "radix")
  files <- entries[!dir.exists(file.path(sdp, entries))]
  list(entries = entries, hashes = tools::md5sum(file.path(sdp, files)))
}

# The call stops with a message that matches `pattern`, and the package is as
# it was: once for a package with no mapping set, and once with
# `overwrite = TRUE` over a set that is there. cli wraps a long message, so the
# line breaks are taken out before the match. The message is returned.
sssom_test_expect_stop_unchanged <- function(mapping_set, pattern, info = NULL) {
  base <- sssom_test_in_memory_set()
  for (existing in c(FALSE, TRUE)) {
    sdp <- withr::local_tempdir()
    if (existing) {
      write_sdp_sssom(sdp, mapping_sets = base)
    }
    before <- sssom_test_package_state(sdp)
    label <- paste(c(info, if (existing) "over a set" else "new package"), collapse = ", ")
    error <- tryCatch(write_sdp_sssom(sdp, mapping_set, overwrite = existing), error = function(error) error)
    testthat::expect_s3_class(error, "rlang_error")
    message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
    testthat::expect_match(message, pattern, info = label)
    # A file of the package that the message names is under the root of this
    # package, and not in the temporary copy or under other text.
    if (grepl("/metadata/semantic/", message, fixed = TRUE)) {
      in_package <- paste0(normalizePath(sdp, winslash = "/"), "/metadata/semantic/")
      testthat::expect_match(message, in_package, fixed = TRUE, info = label)
    }
    testthat::expect_identical(sssom_test_package_state(sdp), before, info = label)
  }
  invisible(message)
}

test_that("a value in a header field is written as the text the reader gives for a file (B-661)", {
  base <- sssom_test_in_memory_set()
  time <- as.POSIXct("2026-01-02 03:04:05", tz = "UTC")
  # field, the value in memory, and the text that it means.
  cases <- list(
    list("creator_label", c("Ann", "Bob"), "Ann|Bob"),
    list("creator_label", list("Ann", "Bob"), "Ann|Bob"),
    list("creator_label", I(list("Ann", list("Bob"))), "Ann|Bob"),
    list("creator_label", factor(c("Ann", "Bob"), levels = c("Bob", "Ann")), "Ann|Bob"),
    list("creator_label", c(person("Ann", "Lee"), person("Bo", "Cy")), "Ann Lee|Bo Cy"),
    list("creator_label", list(person("Ann", "Lee"), "Bo Cy"), "Ann Lee|Bo Cy"),
    # A missing value beside a value is left out.
    list("creator_label", list(NA, "Ann", NULL), "Ann"),
    list("mapping_set_title", c(NA, "One"), "One"),
    # `|` separates values only in a field that takes several.
    list("mapping_set_title", "One|Two", "One|Two"),
    list("mapping_set_title", "  A title\t", "A title"),
    list("mapping_set_version", " 2026 ", "2026"),
    list("mapping_set_version", 1.1, "1.1"),
    list("mapping_set_version", 100000, "100000"),
    list("mapping_set_version", 0.0005, "0.0005"),
    list("mapping_set_version", numeric_version("1.2.3"), "1.2.3"),
    list("mapping_date", as.Date("0999-01-02"), "0999-01-02"),
    list("comment", time, "2026-01-02 03:04:05"),
    list("comment", as.POSIXlt(time), "2026-01-02 03:04:05")
  )
  if (requireNamespace("clock", quietly = TRUE)) {
    cases <- c(cases, list(list("mapping_date", clock::year_month_day(2026, 1, 2), "2026-01-02")))
  }
  if (requireNamespace("tidyr", quietly = TRUE)) {
    cases <- c(cases, list(list("creator_label", sssom_test_chopped(c("Ann", "Bob")), "Ann|Bob")))
  }
  for (index in seq_along(cases)) {
    case <- cases[[index]]
    expected <- sssom_test_in_memory_written(sssom_test_with_field(base, case[[1]], case[[3]]))
    written <- sssom_test_in_memory_written(sssom_test_with_field(base, case[[1]], case[[2]]))
    expect_identical(written$bytes, expected$bytes, info = index)
    expect_identical(written$reread$metadata[[case[[1]]]], case[[3]], info = index)
  }
  # An optional field that holds `NULL` is a field that is not there.
  expect_identical(
    sssom_test_in_memory_written(sssom_test_with_field(base, "comment", NULL))$bytes,
    sssom_test_in_memory_written(base)$bytes
  )
})

test_that("a number in a set in memory has one text, with a class and in each session (B-591)", {
  base <- sssom_test_in_memory_set()
  # The text that the file has for a header field and for a column.
  version <- function(value) {
    written <- sssom_test_in_memory_written(sssom_test_with_field(base, "mapping_set_version", value))
    written$reread$metadata$mapping_set_version
  }
  other <- function(value) {
    written <- sssom_test_in_memory_written(sssom_test_with_column(base, "other", value))
    unique(written$reread$mappings$other)
  }
  texts <- function() {
    c(
      # `I()` gives a number a class, and `as.character()` made the text of
      # such a number: "1e+05", and "0,5" under a decimal comma.
      version(I(100000)), other(I(100000)), version(I(0.5)), other(I(0.5)),
      version(100000), other(0.5), other(100000L), other(I(3L)),
      # A class with a text of its own keeps that text.
      version(as.hexmode(255L)), other(as.hexmode(255L)),
      other(list(I(100000)))
    )
  }
  expected <- c(
    "100000", "100000", "0.5", "0.5", "100000", "0.5", "100000", "3", "ff", "ff", "100000"
  )
  expect_identical(texts(), expected)
  withr::with_options(list(OutDec = ","), expect_identical(texts(), expected))
  withr::with_options(list(OutDec = ",", scipen = -9), expect_identical(texts(), expected))
  withr::with_options(list(scipen = 100), expect_identical(texts(), expected))
  # An S4 number is an object of an S4 class that contains "numeric". The class
  # is in the environment of this test and is removed after it, so the session
  # does not keep it.
  s4_home <- environment()
  methods::setClass("sssom_test_s4_number", contains = "numeric", where = s4_home)
  withr::defer(methods::removeClass("sssom_test_s4_number", where = s4_home))
  s4_number <- methods::new("sssom_test_s4_number", 1)
  expect_true(isS4(s4_number) && is.numeric(s4_number))
  expect_identical(
    vapply(
      list(
        1, 1L, I(1), I(1L), matrix(1), as.hexmode(1L), as.roman(1), "1", TRUE, as.Date("2026-01-02"), factor("a"),
        s4_number
      ),
      .ms_sssom_is_number, logical(1)
    ),
    c(TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE)
  )

  skip_if_not_installed("bit64")
  # 9007199254740993 is 2^53 + 1, which no double holds. Only the method of
  # bit64 knows the digits of an `integer64`.
  tag <- bit64::as.integer64("9007199254740993")
  expect_false(.ms_sssom_is_number(tag))
  expect_identical(version(tag), "9007199254740993")
  expect_identical(other(tag), "9007199254740993")
})

test_that("a header field that the reader refuses in a file stops before a file changes (B-661)", {
  base <- sssom_test_in_memory_set()
  no_value <- " must contain one non-empty value"
  one_value <- " takes one value, but .* gives it 2\\. .* several values in these fields only: .*creator_label"
  no_text <- " must hold text, numbers or dates"
  # field, the value in memory, and the message after the name of the field.
  cases <- list(
    list("creator_label", NA, no_value),
    list("creator_label", list(NA, NA), no_value),
    list("creator_label", character(), no_value),
    list("creator_label", "", no_value),
    list("mapping_set_title", NA_character_, no_value),
    list("mapping_set_title", " ", no_value),
    list("mapping_set_version", NA_real_, no_value),
    list("mapping_set_title", list("One", "Two"), one_value),
    list("license", c("https://example.org/a", "https://example.org/b"), one_value),
    list("mapping_date", as.Date(c("2026-01-02", "2026-01-03")), one_value),
    list("mapping_set_title", new.env(), no_text),
    list("mapping_set_title", quote(title), no_text),
    list("creator_label", data.frame(name = c("Ann", "Bob")), no_text),
    # The text has the UTF-8 mark: with no mark it is text of the session,
    # which is valid in a latin1 session.
    list("mapping_set_title", `Encoding<-`(rawToChar(as.raw(c(0x63, 0xe9))), "UTF-8"), " holds text that is not valid UTF-8"),
    list("foo", "x", "^Embedded metadata in .* contains unsupported SSSOM fields: foo"),
    list("license", NULL, "^Embedded metadata in .* is missing required fields: license")
  )
  for (index in seq_along(cases)) {
    case <- cases[[index]]
    pattern <- if (startsWith(case[[3]], "^")) case[[3]] else paste0("metadata field ", case[[1]], case[[3]])
    sssom_test_expect_stop_unchanged(sssom_test_with_field(base, case[[1]], case[[2]]), pattern, index)
  }
})

test_that("metadata is a named list that has each field once, or a data frame with one row (B-661)", {
  base <- sssom_test_in_memory_set()
  # No prefix of the map is used, so the set needs no `curie_map`.
  base$mappings$subject_id <- "https://w3id.org/psc/vocab/concept/PSC-CV-000001"
  base$mappings$object_id <- "https://w3id.org/gcdfo/salmon#FixedSiteCensusManual"
  base$metadata$curie_map <- NULL
  expected <- sssom_test_in_memory_written(base)
  for (frame in list(as.data.frame(base$metadata), tibble::as_tibble(base$metadata))) {
    mapping_set <- base
    mapping_set$metadata <- frame
    expect_identical(sssom_test_in_memory_written(mapping_set)$bytes, expected$bytes)
  }
  # A map with no prefix is the same as no map.
  for (empty in list(list(), character(), list(zzz = NULL, yyy = NA))) {
    mapping_set <- sssom_test_with_field(base, "curie_map", empty)
    expect_identical(sssom_test_in_memory_written(mapping_set)$bytes, expected$bytes)
  }

  shapes <- list(
    vector = unlist(base$metadata),
    unnamed = unname(base$metadata),
    twice = c(base$metadata, list(comment = "one"), list(comment = "two"))
  )
  for (case in names(shapes)) {
    mapping_set <- base
    mapping_set$metadata <- shapes[[case]]
    sssom_test_expect_stop_unchanged(mapping_set, "must be a named list that has each field once", case)
  }
})

test_that("an expansion of curie_map in memory follows the rule of a header value (B-661)", {
  base <- sssom_test_in_memory_set()
  expected <- sssom_test_in_memory_written(base)
  map <- base$metadata$curie_map
  prefixes <- unlist(map)
  change <- function(prefix, expansion) utils::modifyList(map, stats::setNames(list(expansion), prefix))
  same_map <- list(
    character_vector = prefixes,
    expansion_with_a_name = change("psc", prefixes["psc"]),
    expansion_in_a_list = change("psc", list(uri = prefixes[["psc"]])),
    factor_among_text = change("psc", factor(prefixes[["psc"]])),
    # A prefix with no expansion is a prefix that is not there, as `zzz: ~` is
    # in a file.
    no_expansion = c(map, list(zzz = NULL, yyy = character(), xxx = NA)),
    # The map is sorted by prefix, and the spaces at the ends are taken off.
    not_sorted = change("psc", paste0("  ", prefixes[["psc"]], " "))[rev(names(map))]
  )
  for (case in names(same_map)) {
    mapping_set <- sssom_test_with_field(base, "curie_map", same_map[[case]])
    expect_identical(sssom_test_in_memory_written(mapping_set)$bytes, expected$bytes, info = case)
  }

  refused <- list(
    list(c(map, list(psc = "https://example.org/other/")), "curie_map contains duplicate prefixes"),
    list(c(map, list(`1 x` = "https://example.org/x/")), "curie_map contains an invalid prefix name"),
    list(c(map, list(ex = "not a URI")), "curie_map expansion must be an absolute URI"),
    list(c(map, list(ex = c("https://a.org/", "https://b.org/"))), "one expansion for each prefix; .* \"ex\""),
    list(c(map, list(ex = function() "x")), "metadata field curie_map must hold text, numbers or dates"),
    list(function() "x", "curie_map must be a prefix mapping")
  )
  for (index in seq_along(refused)) {
    mapping_set <- sssom_test_with_field(base, "curie_map", refused[[index]][[1]])
    sssom_test_expect_stop_unchanged(mapping_set, refused[[index]][[2]], index)
  }
})

test_that("a mapping column in memory is written as the text of its values (B-661)", {
  base <- sssom_test_in_memory_set()
  time <- as.POSIXct("2026-01-02 03:04:05", tz = "UTC")
  # column, the column in memory, and the text that it means.
  cases <- list(
    list("subject_id", factor(base$mappings$subject_id), base$mappings$subject_id),
    list("mapping_date", as.Date("0999-12-31"), "0999-12-31"),
    list("comment", as.POSIXlt(time), "2026-01-02 03:04:05"),
    list("comment", TRUE, "TRUE"),
    list("other", 3L, "3"),
    list("other", 100000, "100000"),
    list("other", numeric_version("1.2.3"), "1.2.3"),
    list("comment", NA, NA_character_),
    # `tapply()` gives a 1-d array. A matrix with one column is the same values.
    list("comment", tapply("x", "group", identity), "x"),
    list("comment", matrix("x", nrow = 1L, ncol = 1L), "x"),
    # A list column with one value in each cell is the column of those values.
    list("author_label", list(person("Ann", "Lee")), "Ann Lee"),
    list("mapping_date", list(as.Date("2026-01-02")), "2026-01-02"),
    list("author_label", list(NULL), NA_character_),
    list("author_label", list(character()), NA_character_),
    list("author_label", list(NA), NA_character_),
    # A number is rounded as the text of that number is: the last case.
    list("confidence", 0.0005, "0.0005")
  )
  if (requireNamespace("tidyr", quietly = TRUE)) {
    cases <- c(list(list("author_label", sssom_test_chopped("Ann Lee"), "Ann Lee")), cases)
  }
  for (index in seq_along(cases)) {
    case <- cases[[index]]
    expected <- sssom_test_in_memory_written(sssom_test_with_column(base, case[[1]], case[[3]]))
    written <- sssom_test_in_memory_written(sssom_test_with_column(base, case[[1]], case[[2]]))
    expect_identical(written$bytes, expected$bytes, info = index)
  }
  expect_identical(written$reread$mappings$confidence, "0.001")

  # The table as a data frame, or as a list of columns.
  expected <- sssom_test_in_memory_written(base)
  for (table in list(as.data.frame(base$mappings), as.list(base$mappings))) {
    mapping_set <- base
    mapping_set$mappings <- table
    expect_identical(sssom_test_in_memory_written(mapping_set)$bytes, expected$bytes)
  }
  # A set that is built from nothing, with no path, is the same set.
  scratch <- list(
    metadata = c(
      as.list(unlist(base$metadata[names(base$metadata) != "curie_map"])),
      list(curie_map = unlist(base$metadata$curie_map))
    ),
    mappings = as.data.frame(base$mappings, stringsAsFactors = TRUE)
  )
  written <- sssom_test_in_memory_written(scratch)
  expect_identical(written$bytes, expected$bytes)
  expect_identical(basename(written$reread$path), "psc-to-gcdfo.sssom.tsv")
})

test_that("a mapping table that the reader refuses in a file stops before a file changes (B-661)", {
  base <- sssom_test_in_memory_set()
  second <- sssom_test_with_column(base, "subject_id", "psc:PSC-CV-000002")
  base$mappings <- rbind(base$mappings, second$mappings)
  # A fault of the table names the set in memory too, and not the file.
  in_memory <- " '<mapping set in memory, read from [^>]*/set.sssom.tsv>' "
  one_for_each_row <- paste0("mapping column comment of", in_memory, "must be a vector with one value for each row")
  cases <- list(
    list("author_label", list("Ann", c("Ann", "Bob")), paste0("column author_label of", in_memory, "holds more than one value in row 2;")),
    list("object_id", list(c("gcdfo:A", "gcdfo:B"), list("gcdfo:C", "gcdfo:D")), "object_id of .* in rows 1 and 2;"),
    list("comment", tibble::tibble(note = c("x", "y")), one_for_each_row),
    list("comment", matrix("x", nrow = 2L, ncol = 2L), one_for_each_row),
    list("comment", list(quote(x), "y"), "mapping column comment must hold text, numbers or dates"),
    list("comment", c("x", `Encoding<-`(rawToChar(as.raw(c(0x63, 0xe9))), "UTF-8")), "column comment holds text that is not valid UTF-8"),
    # The writer left such a column out and said nothing.
    list("component_id", "smn:SpawnerStageContext", paste0("mapping table in", in_memory, "contains unsupported columns: component_id")),
    list("predicate_id", NULL, "missing required columns: predicate_id")
  )
  for (index in seq_along(cases)) {
    case <- cases[[index]]
    sssom_test_expect_stop_unchanged(sssom_test_with_column(base, case[[1]], case[[2]]), case[[3]], index)
  }
})

# Each place of a set that takes a value, as a function that puts a text there.
# The places are one at a time: R joins text marked latin1 with text marked
# UTF-8 correctly, so one place would hide another.
sssom_test_text_places <- function(base) {
  list(
    one_value = function(text) sssom_test_with_field(base, "mapping_set_title", text),
    several_values = function(text) sssom_test_with_field(base, "creator_label", c(text, "Bob")),
    text_column = function(text) sssom_test_with_column(base, "subject_label", text),
    factor_column = function(text) sssom_test_with_column(base, "subject_label", factor(text)),
    list_cell = function(text) sssom_test_with_column(base, "author_label", list(text)),
    expansion = function(text) {
      mapping_set <- sssom_test_with_column(base, "see_also", "ex:1")
      mapping_set$metadata$curie_map$ex <- text
      mapping_set
    }
  )
}

test_that("text marked latin1, or with no mark, in memory is written as UTF-8 in a C locale (B-661)", {
  withr::local_locale(c(LC_CTYPE = "C"))
  utf8 <- "https://example.org/Ren\u00e9/"
  latin1 <- iconv(utf8, from = "UTF-8", to = "latin1")
  expect_identical(Encoding(latin1), "latin1")
  # The UTF-8 bytes with no mark, as `readLines()` gives them in this locale.
  no_mark <- `Encoding<-`(utf8, "unknown")
  places <- sssom_test_text_places(sssom_test_in_memory_set())
  for (place in names(places)) {
    expected <- sssom_test_in_memory_written(places[[place]](utf8))$bytes
    for (text in c(latin1, no_mark)) {
      written <- sssom_test_in_memory_written(places[[place]](text))
      expect_identical(written$bytes, expected, info = place)
      # The UTF-8 bytes of the text, and no `<e9>` or `<c3><a9>` escape.
      expect_true(grepl("Ren\xc3\xa9", written$text, fixed = TRUE, useBytes = TRUE), info = place)
    }
    # Text that is not UTF-8 stops in this locale too.
    not_utf8 <- places[[place]](rawToChar(as.raw(c(0x63, 0xe9))))
    sssom_test_expect_stop_unchanged(not_utf8, "holds text that is not valid UTF-8", place)
  }
})

test_that("text with no mark in a latin1 or CP1252 session is written as UTF-8 (B-661)", {
  # Such a locale is not on each computer, and its name is not the same on
  # each: the first name that the system takes is used.
  # Where there is none, the test skips, as on the computers of CI today. The
  # skip retires when CI installs one of these locales.
  previous <- Sys.getlocale("LC_CTYPE")
  withr::defer(Sys.setlocale("LC_CTYPE", previous))
  locales <- c("en_US.ISO-8859-1", "en_US.ISO8859-1", "en_US.iso88591", "en_US.CP1252", "English_United States.1252")
  for (locale in locales) {
    if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", locale)))) {
      break
    }
  }
  # The text `Ren<e9>` of the session with no mark, as `read.csv()` gives it.
  native <- rawToChar(as.raw(c(0x52, 0x65, 0x6e, 0xe9)))
  utf8 <- "Ren\u00e9"
  skip_if_not(
    identical(charToRaw(enc2utf8(native)), charToRaw(utf8)),
    "a session with a latin1 or CP1252 locale"
  )
  expect_identical(Encoding(native), "unknown")
  # In an expansion the text is a part of an IRI.
  iri <- function(text) paste0("https://example.org/", text, "/")
  places <- sssom_test_text_places(sssom_test_in_memory_set())
  for (place in names(places)) {
    expected <- sssom_test_in_memory_written(places[[place]](iri(utf8)))
    written <- expect_no_error(sssom_test_in_memory_written(places[[place]](iri(native))))
    expect_identical(written$bytes, expected$bytes, info = place)
    expect_true(grepl("Ren\xc3\xa9", written$text, fixed = TRUE, useBytes = TRUE), info = place)
  }
})

test_that("write_sdp_sssom reads the new files back before it changes a file (B-661)", {
  base <- sssom_test_in_memory_set()
  # A file that the reader takes, but that is written as a set with no creator.
  blank_items <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(blank_items, sssom_test_text(extra_metadata = '# creator_label: ["", ""]'))
  expect_true(validate_sdp_sssom(blank_items))
  no_creator <- "no file was changed\\. .* creator_label must contain one non-empty value"
  cases <- list(
    list(sssom_test_with_field(base, "creator_label", c("", "")), no_creator),
    list(sssom_test_with_field(base, "creator_label", "|"), no_creator),
    list(blank_items, no_creator),
    # A control character that the YAML reader refuses.
    list(sssom_test_with_field(base, "mapping_set_title", "O\u0092Neil"), "no file was changed\\. .* not valid YAML"),
    list(sssom_test_with_field(base, "creator_label", c("Ann", "A\x7fB")), "no file was changed\\. .* not valid YAML")
  )
  for (index in seq_along(cases)) {
    message <- sssom_test_expect_stop_unchanged(cases[[index]][[1]], cases[[index]][[2]], info = index)
    # The message names the place in the package, and not the temporary copy.
    expect_no_match(message, "sssom-stage-", fixed = TRUE)
  }
  expect_match(message, "/metadata/semantic/set.sssom.tsv' is not valid YAML", fixed = TRUE)
  # The stop shows the function that was called, and not the handler in it.
  sdp <- withr::local_tempdir()
  error <- expect_error(write_sdp_sssom(sdp, cases[[1]][[1]]), "no file was changed")
  expect_identical(rlang::call_name(conditionCall(error)), "write_sdp_sssom")
  # A temporary copy in a folder whose name has a space, as on Windows for a
  # profile folder such as `C:/Users/Ann Lee`: cli breaks a line at a space,
  # and the message still names the file in the package. `tempfile()` is
  # replaced in a copy of the function only. testthat sets the width of a
  # message to no limit, so the width of a usual session is set here.
  spaced <- file.path(withr::local_tempdir(), "Users", "Ann Lee", "sssom-stage-1")
  writer <- write_sdp_sssom
  environment(writer) <- rlang::env(environment(writer), tempfile = function(...) spaced)
  withr::local_options(cli.condition_width = 80)
  error <- expect_error(writer(sdp, cases[[4]][[1]]), "no file was changed")
  message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
  in_package <- paste0(normalizePath(sdp, winslash = "/"), "/metadata/semantic/set.sssom.tsv' is not valid YAML")
  expect_match(message, in_package, fixed = TRUE)
  expect_no_match(message, "sssom-stage-", fixed = TRUE)
  expect_identical(list.files(sdp), character())
  # Files that are there stop a call with `overwrite = FALSE` first.
  sdp <- withr::local_tempdir()
  write_sdp_sssom(sdp, mapping_sets = base)
  expect_error(write_sdp_sssom(sdp, cases[[1]][[1]]), "already exists")
  # The temporary copy is taken away.
  expect_identical(list.files(tempdir(), pattern = "^sssom-stage-"), character())
})

test_that("a message names a set in memory as the object, and the reader names the file (B-661)", {
  two_titles <- sssom_test_with_field(sssom_test_in_memory_set(), "mapping_set_title", c("One", "Two"))
  bad_license <- sssom_test_with_field(sssom_test_in_memory_set(), "license", "not a URI")
  # One stop of the check of the values, and one of the validation after it.
  for (mapping_set in list(two_titles, bad_license)) {
    expect_match(
      sssom_test_expect_stop_unchanged(mapping_set, "."),
      "'<mapping set in memory, read from [^>]*/set.sssom.tsv>'"
    )
    # `NA` is what the writer keeps for a set with no path. It is no file name.
    for (no_path in list(NULL, NA, NA_character_, "")) {
      mapping_set["path"] <- list(no_path)
      expect_match(sssom_test_expect_stop_unchanged(mapping_set, "."), "'<in-memory mapping set>'", fixed = TRUE)
    }
  }
  # The reader keeps the name of the file for a fault of the file.
  source <- file.path(withr::local_tempdir(), "set.sssom.tsv")
  sssom_test_write_raw(source, sssom_test_text(extra_metadata = "# foo: x"))
  error <- expect_error(read_sssom_mapping_set(source), "unsupported SSSOM fields")
  expect_no_match(conditionMessage(error), "in memory", fixed = TRUE)
  # So does a fault that the validation finds in the file.
  bad_file <- sub("license: https://creativecommons.org/licenses/by/4.0/", "license: not a URI", sssom_test_text(), fixed = TRUE)
  sssom_test_write_raw(source, bad_file)
  error <- expect_error(read_sssom_mapping_set(source), "must be an absolute URI")
  message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
  expect_match(message, paste0("'", normalizePath(source, winslash = "/"), "'"), fixed = TRUE)
})

# A package with the two sets `a-approved` and `z-gaps`, and the folder that
# has their source files.
sssom_test_two_set_sdp <- function(envir = parent.frame()) {
  source_root <- withr::local_tempdir(.local_envir = envir)
  sssom_test_write_raw(
    file.path(source_root, "a-approved.sssom.tsv"),
    sssom_test_text(mapping_set_id = "https://example.org/mappings/a-approved")
  )
  sssom_test_write_raw(
    file.path(source_root, "z-gaps.sssom.tsv"),
    sssom_test_text(mapping_set_id = "https://example.org/mappings/z-gaps")
  )
  sdp <- withr::local_tempdir(.local_envir = envir)
  write_sdp_sssom(sdp, list.files(source_root, full.names = TRUE))
  list(sdp = sdp, source_root = source_root, semantic = file.path(sdp, "metadata", "semantic"))
}

# The source of `z-gaps` with a second row, as a person corrects it.
sssom_test_correct_z_gaps <- function(source_root) {
  second_row <- paste(
    "psc:PSC-CV-000002", "Weir", "skos:exactMatch", "gcdfo:FixedSiteCensusManual",
    "Fixed Site Census (Manual)", "semapv:ManualMappingCuration",
    sep = "\t"
  )
  path <- file.path(source_root, "z-gaps.sssom.tsv")
  text <- sssom_test_text(mapping_set_id = "https://example.org/mappings/z-gaps")
  sssom_test_write_raw(path, paste0(text, second_row, "\n"))
}

sssom_test_manifest_ids <- function(semantic) {
  manifest <- sssom_test_manifest(file.path(semantic, "mapping-sets.json"))
  vapply(manifest$mapping_sets, `[[`, character(1), "mapping_set_id")
}

# The text of each message of a call, with no line breaks.
sssom_test_messages <- function(expr) {
  messages <- character()
  withCallingHandlers(expr, message = function(message) {
    messages <<- c(messages, gsub("\\s+", " ", cli::ansi_strip(conditionMessage(message))))
    invokeRestart("muffleMessage")
  })
  messages
}

test_that("write_sdp_sssom keeps the mapping sets that a call does not write again (B-589)", {
  package <- sssom_test_two_set_sdp()
  kept_file <- file.path(package$semantic, "a-approved.sssom.tsv")
  kept_before <- readBin(kept_file, "raw", n = file.info(kept_file)$size)
  corrected <- sssom_test_correct_z_gaps(package$source_root)

  messages <- sssom_test_messages(write_sdp_sssom(package$sdp, corrected, overwrite = TRUE))

  expect_identical(
    sssom_test_manifest_ids(package$semantic),
    c("https://example.org/mappings/a-approved", "https://example.org/mappings/z-gaps")
  )
  expect_identical(readBin(kept_file, "raw", n = file.info(kept_file)$size), kept_before)
  expect_true(validate_sdp_sssom(package$sdp))
  # One message names the set that stays, and says how a set is taken out.
  expect_length(messages, 1L)
  expect_match(messages, "https://example.org/mappings/a-approved", fixed = TRUE)
  expect_match(messages, "this call did not write", fixed = TRUE)
  expect_match(messages, "delete its file and .*mapping-sets\\.json")
  expect_no_match(messages, "z-gaps", fixed = TRUE)
  # The package is the one that a call with the two sets writes.
  whole <- withr::local_tempdir()
  write_sdp_sssom(whole, list.files(package$source_root, full.names = TRUE))
  files_of <- function(sdp) {
    state <- sssom_test_package_state(sdp)
    list(state$entries, unname(state$hashes))
  }
  expect_identical(files_of(package$sdp), files_of(whole))
  # A call that writes each set of the manifest has nothing to say.
  expect_no_message(
    write_sdp_sssom(package$sdp, list.files(package$source_root, full.names = TRUE), overwrite = TRUE)
  )
})

test_that("a mapping set is taken out by a delete of its file and of the manifest (B-589)", {
  package <- sssom_test_two_set_sdp()
  unlink(file.path(package$semantic, c("z-gaps.sssom.tsv", "mapping-sets.json")))
  expect_no_message(
    write_sdp_sssom(package$sdp, file.path(package$semantic, "a-approved.sssom.tsv"), overwrite = TRUE)
  )
  expect_identical(sssom_test_manifest_ids(package$semantic), "https://example.org/mappings/a-approved")
  expect_identical(
    sort(list.files(package$semantic)),
    c("a-approved.sssom.tsv", "mapping-sets.json")
  )
  expect_true(validate_sdp_sssom(package$sdp))
})

test_that("write_sdp_sssom stops and changes no file where it cannot keep a set (B-589)", {
  # `damage` changes the package, and the call then writes `z-gaps` again.
  expect_stop <- function(damage, pattern, write = "z-gaps.sssom.tsv") {
    package <- sssom_test_two_set_sdp()
    damage(package)
    before <- sssom_test_package_state(package$sdp)
    error <- expect_error(
      write_sdp_sssom(package$sdp, file.path(package$source_root, write), overwrite = TRUE)
    )
    message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
    expect_match(message, "no file was changed", fixed = TRUE)
    expect_match(message, pattern)
    expect_identical(sssom_test_package_state(package$sdp), before)
    expect_identical(rlang::call_name(conditionCall(error)), "write_sdp_sssom")
    message
  }
  edit_manifest <- function(package, edit) {
    path <- file.path(package$semantic, "mapping-sets.json")
    manifest <- edit(sssom_test_manifest(path))
    writeLines(jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE), path, useBytes = TRUE)
  }

  # The old manifest is not JSON.
  message <- expect_stop(
    function(package) writeLines("{ not json", file.path(package$semantic, "mapping-sets.json")),
    "mapping-sets\\.json' cannot be read.*is not valid JSON"
  )
  expect_match(message, "delete it and write each mapping set of the package in one call", fixed = TRUE)
  # It is from a later version of the manifest.
  expect_stop(
    function(package) edit_manifest(package, function(manifest) {
      manifest$schema_version <- "9.0"
      manifest
    }),
    "cannot be read.*unsupported schema"
  )
  # Its list of sets is no list.
  expect_stop(
    function(package) edit_manifest(package, function(manifest) {
      manifest$mapping_sets <- list(first = manifest$mapping_sets[[1]])
      manifest
    }),
    "cannot be read\\. Its mapping_sets is not a list of entries"
  )
  # An entry does not say which set it is.
  expect_stop(
    function(package) edit_manifest(package, function(manifest) {
      manifest$mapping_sets[[1]]$mapping_set_id <- NULL
      manifest
    }),
    "Entry 1 of .*mapping-sets\\.json' has no mapping_set_id"
  )
  # The file of the set that stays is not there.
  message <- expect_stop(
    function(package) unlink(file.path(package$semantic, "a-approved.sssom.tsv")),
    "Entry 1 of .*mapping-sets\\.json' is the mapping set https://example.org/mappings/a-approved.*missing file .*a-approved\\.sssom\\.tsv"
  )
  expect_match(message, "delete .*mapping-sets\\.json.* and write each mapping set that stays")
  # The file of the set that stays is not the one that the manifest records.
  expect_stop(
    function(package) {
      cat("\n", file = file.path(package$semantic, "a-approved.sssom.tsv"), append = TRUE)
    },
    "Entry 1 of .*a-approved.*does not match its manifest SHA-256 hash"
  )
  # The new set would go into the file of a set that stays.
  expect_stop(
    function(package) {
      sssom_test_write_raw(
        file.path(package$source_root, "a-approved.sssom.tsv"),
        sssom_test_text(mapping_set_id = "https://example.org/mappings/other")
      )
    },
    "a-approved\\.sssom\\.tsv' has the mapping set https://example.org/mappings/a-approved.*https://example.org/mappings/other.*same file",
    write = "a-approved.sssom.tsv"
  )
})

test_that("a wrong entry for a set that the call writes again does not stop the call (B-589)", {
  package <- sssom_test_two_set_sdp()
  # A correction in the file of the package makes its hash in the manifest wrong.
  in_package <- file.path(package$semantic, "z-gaps.sssom.tsv")
  file.copy(sssom_test_correct_z_gaps(package$source_root), in_package, overwrite = TRUE)
  expect_error(validate_sdp_sssom(package$sdp), "SHA-256")
  expect_message(write_sdp_sssom(package$sdp, in_package, overwrite = TRUE), "a-approved")
  expect_true(validate_sdp_sssom(package$sdp))
  expect_length(sssom_test_manifest_ids(package$semantic), 2L)
})

test_that("a manifest that names no known writer still keeps its sets (B-589)", {
  package <- sssom_test_two_set_sdp()
  path <- file.path(package$semantic, "mapping-sets.json")
  manifest <- sssom_test_manifest(path)
  manifest$provenance <- list(generated_by = "another tool")
  writeLines(jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE), path, useBytes = TRUE)
  expect_error(validate_sdp_sssom(package$sdp), "provenance is incomplete")
  expect_message(
    write_sdp_sssom(package$sdp, file.path(package$source_root, "z-gaps.sssom.tsv"), overwrite = TRUE),
    "a-approved"
  )
  expect_true(validate_sdp_sssom(package$sdp))
  expect_length(sssom_test_manifest_ids(package$semantic), 2L)
})

test_that("the text of a kept set's identifier is not a cli template (B-589)", {
  package <- sssom_test_two_set_sdp()
  braces <- file.path(package$source_root, "braces.sssom.tsv")
  sssom_test_write_raw(braces, sssom_test_text(mapping_set_id = "https://example.org/mappings/{stop('evaluated')}"))
  if (!isTRUE(tryCatch(validate_sdp_sssom(braces), error = function(error) FALSE))) {
    skip("the reader refuses braces in mapping_set_id")
  }
  write_sdp_sssom(package$sdp, list.files(package$source_root, full.names = TRUE), overwrite = TRUE)
  messages <- sssom_test_messages(
    write_sdp_sssom(package$sdp, file.path(package$source_root, "z-gaps.sssom.tsv"), overwrite = TRUE)
  )
  expect_match(messages, "{stop('evaluated')}", fixed = TRUE)
  # The stop for a set that cannot stay shows the text too.
  unlink(file.path(package$semantic, "braces.sssom.tsv"))
  expect_error(
    write_sdp_sssom(package$sdp, file.path(package$source_root, "z-gaps.sssom.tsv"), overwrite = TRUE),
    "is the mapping set https://example.org/mappings/{stop('evaluated')}, which",
    fixed = TRUE
  )
})

# A package whose set `gear` has the file `Gear.sssom.tsv`, and the folder
# with its source. A test that needs a source with the name `gear.sssom.tsv`
# puts it in a folder of its own: on a disk that ignores case, the two names
# are one file in one folder, and the second source would replace the first.
sssom_test_gear_sdp <- function(envir = parent.frame()) {
  source_root <- withr::local_tempdir(.local_envir = envir)
  sssom_test_write_raw(
    file.path(source_root, "Gear.sssom.tsv"),
    sssom_test_text(mapping_set_id = "https://example.org/mappings/gear")
  )
  sdp <- withr::local_tempdir(.local_envir = envir)
  write_sdp_sssom(sdp, file.path(source_root, "Gear.sssom.tsv"))
  list(sdp = sdp, source_root = source_root, semantic = file.path(sdp, "metadata", "semantic"))
}

# The call stops with "no file was changed" and a message that matches
# `pattern`, and the package is as it was. The message is returned.
sssom_test_expect_kept_stop <- function(sdp, mapping_sets, pattern, overwrite = TRUE) {
  before <- sssom_test_package_state(sdp)
  error <- tryCatch(write_sdp_sssom(sdp, mapping_sets, overwrite = overwrite), error = function(error) error)
  testthat::expect_s3_class(error, "rlang_error")
  message <- gsub("\\s+", " ", cli::ansi_strip(conditionMessage(error)))
  testthat::expect_match(message, pattern)
  testthat::expect_identical(sssom_test_package_state(sdp), before)
  invisible(message)
}

test_that("names that differ only in case are one file for a set that stays (B-589)", {
  # This runs on a disk that respects case, where the two names are two files.
  # On a disk that ignores case, the new set would replace the set that stays.
  package <- sssom_test_gear_sdp()
  other <- file.path(withr::local_tempdir(), "gear.sssom.tsv")
  sssom_test_write_raw(other, sssom_test_text(mapping_set_id = "https://example.org/mappings/other"))
  message <- sssom_test_expect_kept_stop(
    package$sdp, other,
    "no file was changed.*Gear\\.sssom\\.tsv' has the mapping set https://example.org/mappings/gear.*https://example.org/mappings/other to the same file.*differ only in case"
  )
  expect_match(message, "source file with another name", fixed = TRUE)
  expect_identical(sssom_test_manifest_ids(package$semantic), "https://example.org/mappings/gear")
})

test_that("two sets of one call cannot have names that differ only in case (B-589)", {
  # One folder for each source, so that a disk that ignores case has the two.
  sources <- c(
    file.path(withr::local_tempdir(), "Gear.sssom.tsv"),
    file.path(withr::local_tempdir(), "gear.sssom.tsv")
  )
  sssom_test_write_raw(sources[[1]], sssom_test_text(mapping_set_id = "https://example.org/mappings/gear"))
  sssom_test_write_raw(sources[[2]], sssom_test_text(mapping_set_id = "https://example.org/mappings/other"))
  sdp <- withr::local_tempdir()
  sssom_test_expect_kept_stop(
    sdp, sources,
    "duplicate output filenames.*differ only in case",
    overwrite = FALSE
  )
  expect_identical(list.files(sdp), character())
})

test_that("a set of the call replaces itself under a name that differs in case (B-589)", {
  package <- sssom_test_gear_sdp()
  renamed <- file.path(withr::local_tempdir(), "gear.sssom.tsv")
  file.copy(file.path(package$source_root, "Gear.sssom.tsv"), renamed)
  expect_no_message(write_sdp_sssom(package$sdp, renamed, overwrite = TRUE))
  manifest <- sssom_test_manifest(file.path(package$semantic, "mapping-sets.json"))
  expect_identical(manifest$mapping_sets[[1]]$path, "metadata/semantic/gear.sssom.tsv")
  expect_length(manifest$mapping_sets, 1L)
  expect_true(validate_sdp_sssom(package$sdp))
})

test_that("a set that stays as a link is not written over through the file of the link (B-589)", {
  skip_on_os("windows")
  package <- sssom_test_two_set_sdp()
  # The file of `a-approved` becomes a link to another file of the package.
  linked <- withr::with_dir(package$semantic, {
    file.rename("a-approved.sssom.tsv", "target.sssom.tsv")
    suppressWarnings(file.symlink("target.sssom.tsv", "a-approved.sssom.tsv"))
  })
  skip_if_not(linked, "this disk cannot hold a symbolic link")
  expect_true(validate_sdp_sssom(package$sdp))
  other <- file.path(package$source_root, "target.sssom.tsv")
  sssom_test_write_raw(other, sssom_test_text(mapping_set_id = "https://example.org/mappings/other"))
  sssom_test_expect_kept_stop(
    package$sdp, other,
    "no file was changed.*a-approved\\.sssom\\.tsv' has the mapping set https://example.org/mappings/a-approved.*https://example.org/mappings/other to the same file.*is a link to .*target\\.sssom\\.tsv"
  )
  expect_true(validate_sdp_sssom(package$sdp))
})

test_that("a set that stays and that the reader refuses gets the remedy for its content (B-589)", {
  package <- sssom_test_two_set_sdp()
  # The file is the one that the manifest records, and the reader refuses it.
  file <- file.path(package$semantic, "a-approved.sssom.tsv")
  bad <- sub("license: https://creativecommons.org/licenses/by/4.0/", "license: not a URI", readChar(file, file.info(file)$size, useBytes = TRUE), fixed = TRUE)
  sssom_test_write_raw(file, bad)
  manifest_path <- file.path(package$semantic, "mapping-sets.json")
  manifest <- sssom_test_manifest(manifest_path)
  manifest$mapping_sets[[1]]$sha256 <- digest::digest(file = file, algo = "sha256")
  writeLines(jsonlite::toJSON(manifest, auto_unbox = TRUE, pretty = TRUE), manifest_path, useBytes = TRUE)
  message <- sssom_test_expect_kept_stop(
    package$sdp, file.path(package$source_root, "z-gaps.sssom.tsv"),
    "no file was changed.*Entry 1 of .*a-approved.*must be an absolute URI.*Correct that mapping set and write it"
  )
  expect_no_match(message, "Put the file back", fixed = TRUE)
  expect_no_match(message, "in the same call", fixed = TRUE)
  expect_match(message, "To take a mapping set out of the package", fixed = TRUE)
})

test_that("the file names of mapping sets are compared without the case rule of the locale (B-589)", {
  # `tolower()` follows the locale: in a Turkish locale it does not map "I" to
  # "i", so `gear-I.sssom.tsv` and `gear-i.sssom.tsv` were two names, and on a
  # disk that ignores case the new set replaced the set that stays.
  # THE GUARD THAT RUNS EVERYWHERE reads the code, because the Turkish locale
  # is not installed where CI runs.
  comparers <- list(write_sdp_sssom, .ms_sssom_kept_entries)
  code <- unlist(lapply(comparers, deparse))
  expect_false(any(grepl("ignore.case|tolower|toupper|casefold", code)))
  # POSITIVE CONTROL: the scan reads the two comparisons, and would see a folding.
  expect_identical(vapply(comparers, function(fn) any(grepl(".ms_ascii_lower", deparse(fn), fixed = TRUE)), logical(1)), c(TRUE, TRUE))
  expect_true(any(grepl("tolower", deparse(function(x) tolower(x)))))
  expect_identical(.ms_ascii_lower("Gear-I.SSSOM.tsv"), "gear-i.sssom.tsv")
})

test_that("names that differ only in the case of I are one file in a Turkish locale (B-589)", {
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
  # One folder for each source, so that a disk that ignores case has the two.
  kept <- file.path(withr::local_tempdir(), "gear-I.sssom.tsv")
  other <- file.path(withr::local_tempdir(), "gear-i.sssom.tsv")
  sssom_test_write_raw(kept, sssom_test_text(mapping_set_id = "https://example.org/mappings/gear"))
  sssom_test_write_raw(other, sssom_test_text(mapping_set_id = "https://example.org/mappings/other"))
  sdp <- withr::local_tempdir()
  write_sdp_sssom(sdp, kept)
  sssom_test_expect_kept_stop(sdp, other, "no file was changed.*to the same file.*differ only in case")
  empty <- withr::local_tempdir()
  sssom_test_expect_kept_stop(empty, c(kept, other), "duplicate output filenames.*differ only in case", overwrite = FALSE)
})
