test_that("write_eml_from_sdp creates valid deterministic annotated EML 2.2.0", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  output_path <- file.path(package_path, "metadata", "eml.xml")

  result <- write_eml_from_sdp(package_path, output_path = output_path)

  expect_true(file.exists(output_path))
  expect_true(isTRUE(emld::eml_validate(output_path)))
  expect_equal(result$eml_version, "2.2.0")
  expect_equal(result$path, normalizePath(output_path, mustWork = TRUE))
  expect_match(result$package_id, "^urn:uuid:")
  expect_match(result$series_id, "^urn:uuid:")
  expect_true(result$public)
  expect_equal(result$data_objects$format_id, "text/csv")
  expect_match(result$data_objects$checksum, "^[0-9a-f]{64}$")

  doc <- xml2::read_xml(output_path)
  root <- xml2::xml_root(doc)
  expect_equal(
    xml2::xml_ns(root)[["eml"]],
    "https://eml.ecoinformatics.org/eml-2.2.0"
  )
  expect_equal(xml2::xml_attr(root, "system"), "knb")
  expect_equal(xml2::xml_attr(root, "packageId"), result$package_id)
  expect_equal(
    xml2::xml_attr(root, "schemaLocation"),
    paste(
      "https://eml.ecoinformatics.org/eml-2.2.0",
      "https://eml.ecoinformatics.org/eml-2.2.0/eml.xsd"
    )
  )

  count_attribute <- xml2::xml_find_first(
    doc,
    ".//*[local-name()='attribute'][*[local-name()='attributeName' and text()='count']]"
  )
  expect_false(inherits(count_attribute, "xml_missing"))
  expect_match(xml2::xml_attr(count_attribute, "id"), "^attribute-")
  expect_equal(
    xml2::xml_text(
      xml2::xml_find_first(
        count_attribute,
        ".//*[local-name()='ratio']/*[local-name()='unit']/*[local-name()='standardUnit']"
      )
    ),
    "number"
  )
  expect_equal(
    xml2::xml_text(
      xml2::xml_find_first(
        count_attribute,
        ".//*[local-name()='numericDomain']/*[local-name()='numberType']"
      )
    ),
    "whole"
  )

  annotations <- xml2::xml_find_all(
    count_attribute,
    "./*[local-name()='annotation']"
  )
  expect_equal(length(annotations), 2L)
  expect_equal(
    xml2::xml_text(xml2::xml_find_all(annotations, "./*[local-name()='propertyURI']")),
    c(
      "http://purl.org/dc/terms/subject",
      "http://qudt.org/schema/qudt/hasUnit"
    )
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_all(annotations, "./*[local-name()='valueURI']")),
    c(
      "https://w3id.org/smn/ObservedRateOrAbundance",
      "http://qudt.org/vocab/unit/COUNT"
    )
  )
  expect_false(any(grepl("usedProcedure", as.character(doc), fixed = TRUE)))
  expect_false(any(grepl(
    "http://qudt.org/vocab/quantitykind/Count",
    as.character(doc),
    fixed = TRUE
  )))
  expect_false(any(grepl(
    "https://w3id.org/smn/Stock",
    as.character(doc),
    fixed = TRUE
  )))

  ids <- xml2::xml_attr(xml2::xml_find_all(doc, "//*[@id]"), "id")
  expect_equal(anyDuplicated(ids), 0L)
  references <- xml2::xml_text(xml2::xml_find_all(
    doc,
    "//*[local-name()='attributeReference']"
  ))
  expect_true(all(references %in% ids))
  not_null_references <- xml2::xml_text(xml2::xml_find_all(
    doc,
    "//*[local-name()='notNullConstraint']//*[local-name()='attributeReference']"
  ))
  expect_setequal(
    not_null_references,
    xml2::xml_attr(
      xml2::xml_find_all(
        doc,
        ".//*[local-name()='attribute'][*[local-name()='attributeName' and (text()='record_id' or text()='year' or text()='count')]]"
      ),
      "id"
    )
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_all(
      doc,
      "//*[local-name()='textFormat']//*[local-name()='fieldDelimiter']"
    )),
    ","
  )

  # Both an R `NA` and an empty string are written as an empty field since
  # 0.2.4, so neither carries a missing-value code. This previously asserted
  # `code = "NA"` for `literal_missing`, which described bytes that were
  # indistinguishable from the literal fisheries code "NA".
  literal_missing_attribute <- xml2::xml_find_first(
    doc,
    ".//*[local-name()='attribute'][*[local-name()='attributeName' and text()='literal_missing']]"
  )
  expect_length(
    xml2::xml_find_all(
      literal_missing_attribute,
      "./*[local-name()='missingValueCode']"
    ),
    0L
  )
  blank_only_attribute <- xml2::xml_find_first(
    doc,
    ".//*[local-name()='attribute'][*[local-name()='attributeName' and text()='blank_only']]"
  )
  expect_length(
    xml2::xml_find_all(
      blank_only_attribute,
      "./*[local-name()='missingValueCode']"
    ),
    0L
  )

  additional_info <- xml2::xml_text(xml2::xml_find_all(
    doc,
    "//*[local-name()='dataset']/*[local-name()='additionalInfo']//*[local-name()='para']"
  ))
  expect_true(any(grepl(
    "Source citation: Example Salmon Program. 2026. Demonstration counts.",
    additional_info,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "Provenance note: Counts were compiled from a documented monitoring program.",
    additional_info,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "Supporting document citation: Example Salmon Program. 2026. Demonstration count documentation.",
    additional_info,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    "Supporting document URL: https://example.org/demonstration-count-documentation.pdf",
    additional_info,
    fixed = TRUE
  )))
  expect_true(any(grepl(
    paste0("Supporting document SHA-256: ", paste(rep("4", 64), collapse = "")),
    additional_info,
    fixed = TRUE
  )))
})

test_that("the bundled EML sidecar template is a safe schema-valid draft", {
  skip_if_not_installed("jsonvalidate")

  template_path <- system.file(
    "extdata",
    "eml-mapping-template.yml",
    package = "metasalmon"
  )
  expect_true(nzchar(template_path))
  mapping <- yaml::read_yaml(template_path)

  expect_silent(.ms_eml_validate_mapping_schema(mapping))
  expect_identical(mapping$status, "draft")
  expect_false(mapping$publication$public)
  expect_identical(mapping$rights_authorization$status, "unconfirmed")
  expect_null(mapping$publication$revision_key)
})

test_that("the default EML profile is unchanged without supplementary objects", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  default <- write_eml_from_sdp(package_path)
  explicit <- write_eml_from_sdp(
    package_path,
    output_path = file.path(package_path, "metadata", "eml-explicit.xml"),
    supplementary_objects = NULL
  )

  expect_identical(default$package_id, explicit$package_id)
  expect_identical(default$series_id, explicit$series_id)
  expect_true(is.na(default$revision_key))
  expect_equal(nrow(default$supplementary_objects), 0L)
  expect_identical(
    readBin(default$path, "raw", n = file.info(default$path)$size),
    readBin(explicit$path, "raw", n = file.info(explicit$path)$size)
  )
})

test_that("KNB object URLs retain raw UUID URNs for MetacatUI matching", {
  pid <- "urn:uuid:9bedbe72-e58c-52e7-a24c-599e5d4575a2"
  production <- .ms_knb_config("production")
  object_url <- .ms_eml_knb_object_url(pid, production$object_endpoint)

  # MetacatUI associates an EML distribution with its DataONE object by
  # looking for the literal PID inside the URL. Percent-encoding the colons
  # makes this otherwise valid URL fail that substring match.
  metacatui_matches_pid <- function(url, identifier) {
    grepl(identifier, url, fixed = TRUE)
  }

  expect_true(metacatui_matches_pid(object_url, pid))
  expect_false(grepl("urn%3Auuid%3A", object_url, fixed = TRUE))
  expect_identical(
    object_url,
    paste0(
      "https://knb.ecoinformatics.org/knb/d1/mn/v2/object/",
      pid
    )
  )

  # The same literal-PID property has to hold for the test member node, whose
  # object endpoint is a different host.
  test_url <- .ms_eml_knb_object_url(pid, .ms_knb_config("test")$object_endpoint)
  expect_true(metacatui_matches_pid(test_url, pid))
  expect_identical(
    test_url,
    paste0("https://dev.nceas.ucsb.edu/knb/d1/mn/v2/object/", pid)
  )
})

test_that("canonical SDP archives are valid deterministic EML otherEntity objects", {
  skip_if_not_installed("emld")

  root <- withr::local_tempdir()
  first_path <- make_eml_test_sdp(file.path(root, "first"))
  second_path <- make_eml_test_sdp(file.path(root, "second"))
  archive_path <- file.path(root, "demo-salmon-data-package.zip")
  writeBin(charToRaw("PK canonical SDP archive test fixture"), archive_path)
  archive_copy <- file.path(root, "archive-copy.zip")
  expect_true(file.copy(archive_path, archive_copy))
  checksum <- digest::digest(
    file = archive_path,
    algo = "sha256",
    serialize = FALSE
  )
  pid <- "urn:uuid:9bedbe72-e58c-52e7-a24c-599e5d4575a2"
  object_plan <- function(path) {
    tibble::tibble(
      path = path,
      pid = pid,
      format_id = "application/zip",
      checksum = checksum,
      size = unname(file.info(path)$size),
      object_name = "demo-salmon-data-package.zip",
      entity_name = "Canonical Salmon Data Package",
      description = paste(
        "A canonical Salmon Data Package archive containing the data,",
        "metadata tables, reviewed semantics, and reproducibility records."
      )
    )
  }

  first <- write_eml_from_sdp(
    first_path,
    supplementary_objects = object_plan(archive_path)
  )
  second <- write_eml_from_sdp(
    second_path,
    supplementary_objects = object_plan(archive_copy)
  )

  expect_true(isTRUE(emld::eml_validate(first$path)))
  expect_equal(first$supplementary_objects$pid, pid)
  expect_equal(first$supplementary_objects$format_id, "application/zip")
  expect_equal(first$supplementary_objects$checksum_algorithm, "SHA-256")
  expect_equal(first$supplementary_objects$checksum, checksum)
  expect_equal(
    first$supplementary_objects$size,
    unname(file.info(archive_path)$size)
  )
  expect_identical(first$package_id, second$package_id)
  expect_identical(first$series_id, second$series_id)
  expect_identical(
    readBin(first$path, "raw", n = file.info(first$path)$size),
    readBin(second$path, "raw", n = file.info(second$path)$size)
  )

  document <- xml2::read_xml(first$path)
  other_entity <- xml2::xml_find_first(
    document,
    "//*[local-name()='otherEntity']"
  )
  expect_false(inherits(other_entity, "xml_missing"))
  expect_match(xml2::xml_attr(other_entity, "id"), "^other-entity-")
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      "./*[local-name()='alternateIdentifier']"
    )),
    pid
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      "./*[local-name()='entityName']"
    )),
    "Canonical Salmon Data Package"
  )
  physical <- xml2::xml_find_first(
    other_entity,
    "./*[local-name()='physical']"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      physical,
      "./*[local-name()='objectName']"
    )),
    "demo-salmon-data-package.zip"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      physical,
      "./*[local-name()='size']"
    )),
    as.character(file.info(archive_path)$size)
  )
  authentication <- xml2::xml_find_first(
    physical,
    "./*[local-name()='authentication']"
  )
  expect_equal(xml2::xml_text(authentication), checksum)
  expect_equal(xml2::xml_attr(authentication, "method"), "SHA-256")
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      physical,
      ".//*[local-name()='formatName']"
    )),
    "application/zip"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      physical,
      ".//*[local-name()='url']"
    )),
    paste0(
      "https://knb.ecoinformatics.org/knb/d1/mn/v2/object/",
      pid
    )
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      "./*[local-name()='entityType']"
    )),
    "Salmon Data Package archive"
  )
  expect_identical(
    xml2::xml_attr(other_entity, "id"),
    xml2::xml_attr(
      xml2::xml_find_first(
        xml2::read_xml(second$path),
        "//*[local-name()='otherEntity']"
      ),
      "id"
    )
  )
})

test_that("EML method steps come from tables.csv and dataset.csv placements", {
  # sdp-0.3.0: the methods registry is gone. A table-constant procedure and
  # its protocol live on tables.csv; a dataset-wide protocol lives on
  # dataset.csv. Labels and descriptions belong to the shared vocabulary, so
  # the method steps carry IRIs and citations only.
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  tables_path <- file.path(package_path, "metadata", "tables.csv")
  tables <- readr::read_csv(
    tables_path,
    col_types = readr::cols(.default = readr::col_character()),
    na = "",
    show_col_types = FALSE
  )
  tables$method_iri <- "https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram"
  tables$protocol_iri <- "https://example.org/protocols/mark-recapture"
  tables$protocol_citation <-
    "Example Salmon Program. 2026. Mark-recapture protocol."
  readr::write_csv(tables, tables_path, na = "")
  # The emitted method IRI must be inside the review/vocabulary closure;
  # the protocol IRIs are citations and deliberately are not.
  add_table_method_to_review_closure(
    package_path,
    "https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram",
    "Mark-recapture"
  )
  dataset_path <- file.path(package_path, "metadata", "dataset.csv")
  dataset <- readr::read_csv(
    dataset_path,
    col_types = readr::cols(.default = readr::col_character()),
    na = "",
    show_col_types = FALSE
  )
  dataset$protocol_iri <- "https://example.org/protocols/monitoring-program"
  dataset$protocol_citation <-
    "Example Salmon Program. 2026. Monitoring program protocol."
  readr::write_csv(dataset, dataset_path, na = "")

  result <- write_eml_from_sdp(package_path)
  expect_true(isTRUE(emld::eml_validate(result$path)))
  document <- xml2::read_xml(result$path)
  steps <- xml2::xml_find_all(
    document,
    "//*[local-name()='methods']/*[local-name()='methodStep']"
  )
  # One mapping-supplied narrative step, one table placement, one dataset
  # placement.
  expect_length(steps, 3L)
  table_text <- paste(xml2::xml_text(steps[[2]]), collapse = " ")
  expect_match(table_text, "table 'counts'", fixed = TRUE)
  expect_match(
    table_text,
    "https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram",
    fixed = TRUE
  )
  expect_match(
    table_text,
    "https://example.org/protocols/mark-recapture",
    fixed = TRUE
  )
  expect_match(table_text, "Mark-recapture protocol", fixed = TRUE)
  dataset_text <- paste(xml2::xml_text(steps[[3]]), collapse = " ")
  expect_match(dataset_text, "Dataset-level protocol.", fixed = TRUE)
  expect_match(
    dataset_text,
    "https://example.org/protocols/monitoring-program",
    fixed = TRUE
  )
  expect_match(dataset_text, "Monitoring program protocol", fixed = TRUE)

  # The return value carries the placements tibble and the (empty) set of
  # row-varying procedures.
  expect_identical(
    names(result$methods),
    c("scope", "method_iri", "protocol_iri", "protocol_citation")
  )
  expect_identical(result$methods$scope, c("counts", "dataset"))
  expect_identical(
    result$methods$method_iri,
    c("https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram", NA_character_)
  )
  expect_identical(result$used_methods, character(0))
})

test_that("EML export aborts on a leftover sdp-0.2.0 methods registry", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  readr::write_csv(
    tibble::tibble(
      dataset_id = "demo-salmon-2026",
      method_iri = "https://example.org/methods/mark-recapture",
      method_label = "Mark-recapture estimate",
      method_description = "A legacy registry row.",
      method_version = NA_character_,
      protocol_iri = NA_character_,
      citation = NA_character_
    ),
    file.path(package_path, "metadata", "methods.csv"),
    na = ""
  )

  expect_error(
    write_eml_from_sdp(package_path),
    "Run.*migrate_sdp_methods"
  )
})

test_that("EML asserts only row-varying procedures actually observed", {
  # Replaces the registry-era "only procedures actually used" tests: the
  # used-procedure list now comes from enumerated sosa:usedProcedure code
  # columns resolved through codes.csv term_iri, restricted to code values
  # observed alongside a populated measure. An enumerated-but-unobserved code
  # must not be asserted as performed.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  codes_path <- file.path(root, "metadata", "codes.csv")
  codes <- readr::read_csv(codes_path, show_col_types = FALSE)
  codes <- dplyr::bind_rows(
    codes,
    tibble::tibble(
      dataset_id = "structure-test",
      table_id = "stock_recruit",
      column_name = "estimate_method",
      code_value = "unobserved_method",
      code_label = "Unobserved method",
      code_description = "Enumerated but absent from current data rows",
      vocabulary_iri = NA_character_,
      term_iri = "https://example.org/methods/unobserved",
      term_type = "owl_named_individual"
    )
  )
  readr::write_csv(codes, codes_path, na = "")

  pkg <- suppressMessages(
    validate_salmon_datapackage(root, require_iris = FALSE)
  )$package
  used <- .ms_eml_used_procedures(root, pkg)

  expect_setequal(
    used,
    c(
      "https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram",
      "https://w3id.org/gcdfo/salmon#VisualGroundCount"
    )
  )
  expect_false("https://example.org/methods/unobserved" %in% used)
})

test_that("EML lists the methods of numeric procedure codes", {
  # The data column is typed, so the code 100000 is the double 100000.
  # `as.character()` of it is "1e+05", which matched no code in codes.csv, and
  # the export left both methods out without a message.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  structure_test_numeric_codes(
    root,
    observed = c("100000", "200000", "200000"),
    registered = c("100000", "200000"),
    value_type = "number"
  )
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  pkg <- suppressMessages(
    validate_salmon_datapackage(root, require_iris = FALSE)
  )$package
  expect_identical(
    pkg$resources$stock_recruit$estimate_method,
    c(100000, 200000, 200000)
  )
  expect_identical(
    .ms_eml_used_procedures(root, pkg),
    c(
      "https://w3id.org/gcdfo/salmon#MarkRecaptureFieldProgram",
      "https://w3id.org/gcdfo/salmon#VisualGroundCount"
    )
  )
})

test_that("expanded SDP artifacts are valid path-preserving EML otherEntity objects", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  artifact_path <- file.path(package_path, "metadata", "dataset.csv")
  checksum <- digest::digest(
    file = artifact_path,
    algo = "sha256",
    serialize = FALSE
  )
  pid <- "urn:uuid:25b20b2b-d7dd-55f9-b4a3-203c9db9d46c"

  result <- write_eml_from_sdp(
    package_path,
    supplementary_objects = tibble::tibble(
      path = artifact_path,
      pid = pid,
      format_id = "text/csv",
      checksum = checksum,
      size = unname(file.info(artifact_path)$size),
      object_name = "metadata/dataset.csv",
      entity_name = "Salmon Data Package artifact: metadata/dataset.csv",
      description = "Canonical SDP dataset metadata.",
      entity_type = "Salmon Data Package artifact"
    )
  )

  expect_true(isTRUE(emld::eml_validate(result$path)))
  document <- xml2::read_xml(result$path)
  other_entity <- xml2::xml_find_first(
    document,
    "//*[local-name()='otherEntity']"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      ".//*[local-name()='objectName']"
    )),
    "metadata/dataset.csv"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      ".//*[local-name()='formatName']"
    )),
    "text/csv"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      other_entity,
      "./*[local-name()='entityType']"
    )),
    "Salmon Data Package artifact"
  )
  expect_length(
    xml2::xml_find_all(
      other_entity,
      ".//*[local-name()='compressionMethod']"
    ),
    0L
  )
})

test_that("reviewed revision keys change package IDs but preserve series IDs", {
  skip_if_not_installed("emld")

  root <- withr::local_tempdir()
  baseline_path <- make_eml_test_sdp(file.path(root, "baseline"))
  revision_path <- make_eml_test_sdp(file.path(root, "revision"))
  repeated_path <- make_eml_test_sdp(file.path(root, "repeated"))

  baseline <- write_eml_from_sdp(baseline_path)
  expect_error(
    write_eml_from_sdp(
      baseline_path,
      output_path = file.path(baseline_path, "metadata", "revision.xml"),
      require_revision_key = TRUE
    ),
    "revision_key"
  )

  for (package_path in c(revision_path, repeated_path)) {
    mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
    mapping <- yaml::read_yaml(mapping_path)
    mapping$publication$revision_key <- "private-review-2"
    yaml::write_yaml(mapping, mapping_path)
  }
  revision <- write_eml_from_sdp(
    revision_path,
    require_revision_key = TRUE
  )
  repeated <- write_eml_from_sdp(
    repeated_path,
    require_revision_key = TRUE
  )

  expect_identical(revision$revision_key, "private-review-2")
  expect_false(identical(revision$package_id, baseline$package_id))
  expect_identical(revision$series_id, baseline$series_id)
  expect_identical(revision$package_id, repeated$package_id)
  expect_identical(revision$series_id, repeated$series_id)
  expect_identical(
    readBin(revision$path, "raw", n = file.info(revision$path)$size),
    readBin(repeated$path, "raw", n = file.info(repeated$path)$size)
  )
})

test_that("SKOS compound variables use a topic predicate instead of OBOE MeasurementType", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(
    withr::local_tempdir(),
    measurement_term_iri =
      "https://w3id.org/psc/vocab/concept/PSC-CV-000035",
    measurement_term_label = "Effective female spawner abundance",
    measurement_term_type = "skos_concept",
    measurement_native_type = "skos:Concept",
    measurement_type_iris =
      "http://www.w3.org/2004/02/skos/core#Concept",
    measurement_resource_kind = "Concept",
    measurement_source = "psc",
    measurement_source_url = "https://w3id.org/psc/vocab/"
  )

  result <- write_eml_from_sdp(package_path)
  document <- xml2::read_xml(result$path)
  attribute <- xml2::xml_find_first(
    document,
    ".//*[local-name()='attribute'][*[local-name()='attributeName' and text()='count']]"
  )
  annotations <- xml2::xml_find_all(
    attribute,
    "./*[local-name()='annotation']"
  )

  expect_equal(
    xml2::xml_text(xml2::xml_find_all(
      annotations,
      "./*[local-name()='propertyURI']"
    )),
    c(
      "http://purl.org/dc/terms/subject",
      "http://qudt.org/schema/qudt/hasUnit"
    )
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(
      annotations[[1]],
      "./*[local-name()='propertyURI']"
    )),
    "http://purl.org/dc/terms/subject"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(
      annotations[[1]],
      "./*[local-name()='propertyURI']"
    ), "label"),
    "Subject"
  )
  expect_false(grepl(
    "containsMeasurementsOfType",
    as.character(document),
    fixed = TRUE
  ))
})

test_that("EML bytes and identifiers do not depend on the absolute SDP path", {
  skip_if_not_installed("emld")

  first_path <- file.path(withr::local_tempdir(), "first")
  second_path <- file.path(withr::local_tempdir(), "second")
  make_eml_test_sdp(first_path)
  make_eml_test_sdp(second_path)

  first <- write_eml_from_sdp(first_path)
  second <- write_eml_from_sdp(second_path)

  expect_identical(
    readBin(first$path, "raw", n = file.info(first$path)$size),
    readBin(second$path, "raw", n = file.info(second$path)$size)
  )
  expect_identical(first$package_id, second$package_id)
  expect_identical(first$series_id, second$series_id)
  expect_identical(first$data_objects$pid, second$data_objects$pid)
})

test_that("raw-object identifiers bind the immutable DataONE filename", {
  first_path <- withr::local_tempdir()
  second_path <- withr::local_tempdir()
  dir.create(file.path(first_path, "data"))
  dir.create(file.path(second_path, "data"))
  writeBin(charToRaw("same bytes\n"), file.path(first_path, "data", "counts.csv"))
  writeBin(charToRaw("same bytes\n"), file.path(second_path, "data", "renamed.csv"))

  first <- .ms_eml_data_objects(
    first_path,
    list(tables = tibble::tibble(
      table_id = "counts",
      file_name = "data/counts.csv"
    )),
    list(dataset_id = "demo-salmon-2026"),
    .ms_knb_config("production")
  )
  second <- .ms_eml_data_objects(
    second_path,
    list(tables = tibble::tibble(
      table_id = "counts",
      file_name = "data/renamed.csv"
    )),
    list(dataset_id = "demo-salmon-2026"),
    .ms_knb_config("production")
  )

  expect_false(identical(first$pid, second$pid))
})

test_that("EML mapping uses one canonical sidecar and exact table-qualified columns", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  yml_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  yaml_path <- file.path(package_path, "metadata", "eml-mapping.yaml")
  file.copy(yml_path, yaml_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "Both.*eml-mapping.yml.*eml-mapping.yaml"
  )

  unlink(yaml_path)
  mapping <- yaml::read_yaml(yml_path)
  mapping$tables$counts$attributes$year <- NULL
  yaml::write_yaml(mapping, yml_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "exactly the SDP columns"
  )
})

test_that("EML export rejects unreviewed unit crosswalks and vocabulary drift", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$eml_unit <- "count"
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "eml_unit.*must be.*number"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  vocabulary_path <- file.path(
    package_path,
    "metadata",
    "semantic_vocabulary.csv"
  )
  write("\n", file = vocabulary_path, append = TRUE)

  expect_error(
    write_eml_from_sdp(package_path),
    "SHA-256 does not match"
  )
})

test_that("EML units require an exact reviewed canonical-IRI crosswalk", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  dictionary_path <- file.path(
    package_path,
    "metadata",
    "column_dictionary.csv"
  )
  dictionary <- readr::read_csv(
    dictionary_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  dictionary$unit_iri[dictionary$column_name == "count"] <-
    "http://qudt.org/vocab/unit/M"
  readr::write_csv(dictionary, dictionary_path, na = "")
  rewrite_edited_package(package_path)

  vocabulary_path <- file.path(
    package_path,
    "metadata",
    "semantic_vocabulary.csv"
  )
  vocabulary <- readr::read_csv(
    vocabulary_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  vocabulary$iri[
    vocabulary$iri == "http://qudt.org/vocab/unit/COUNT"
  ] <- "http://qudt.org/vocab/unit/M"
  readr::write_csv(vocabulary, vocabulary_path, na = "")

  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_vocabulary$sha256 <- digest::digest(
    file = vocabulary_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "No reviewed EML standard-unit mapping.*unit/M"
  )
})

test_that("QUDT Individual abundance units map to the EML number unit", {
  skip_if_not_installed("emld")

  for (unit_iri in c(
    "http://qudt.org/vocab/unit/INDIV",
    "https://qudt.org/vocab/unit/INDIV"
  )) {
    package_path <- make_eml_test_sdp(
      withr::local_tempdir(),
      measurement_unit_iri = unit_iri,
      measurement_unit_label = "Individual"
    )

    result <- write_eml_from_sdp(package_path)
    expect_true(isTRUE(emld::eml_validate(result$path)))
    document <- xml2::read_xml(result$path)
    count_attribute <- xml2::xml_find_first(
      document,
      ".//*[local-name()='attribute'][*[local-name()='attributeName' and text()='count']]"
    )
    expect_equal(
      xml2::xml_text(xml2::xml_find_first(
        count_attribute,
        ".//*[local-name()='ratio']/*[local-name()='unit']/*[local-name()='standardUnit']"
      )),
      "number",
      info = unit_iri
    )
  }
})

test_that("EML missing-value declarations are checked against raw CSV tokens", {
  skip_if_not_installed("emld")

  # Declaring a code the bytes do not contain still aborts. The fixture no
  # longer ships a `missing_values` block to patch, so this supplies a complete
  # entry rather than editing one field of an existing one.
  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$literal_missing$missing_values <- list(
    list(code = "MISSING", explanation = "Declared but never written.")
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "declares missing-value code.*MISSING.*does not occur"
  )

  # The "undeclared non-empty missing token" guard is now unreachable through
  # the canonical writer rather than merely unexercised, so it is asserted as an
  # invariant instead of as a failure. It fired when the writer emitted the
  # two characters `NA` for a missing value; the canonical writer emits an empty
  # field, so no non-empty token parses to missing and EML represents the
  # absence directly. Dropping the declaration must therefore now *succeed*.
  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$literal_missing$missing_values <- NULL
  yaml::write_yaml(mapping, mapping_path)

  expect_no_error(write_eml_from_sdp(package_path))

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$missing_values <- list(
    list(code = "0", explanation = "Incorrectly declared zero as missing.")
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "missing-value code.*0.*parsed value is not missing"
  )
})

test_that("EML enumerated domains preserve exact raw categorical tokens", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  data_path <- file.path(package_path, "data", "counts.csv")
  lines <- readLines(data_path, warn = FALSE)
  data_row <- grep(",observed,", lines, fixed = TRUE)
  expect_length(data_row, 1L)
  lines[[data_row]] <- sub(
    ",observed,",
    '," observed ",',
    lines[[data_row]],
    fixed = TRUE
  )
  writeLines(lines, data_path, useBytes = TRUE)

  codes <- tibble::tibble(
    dataset_id = "demo-salmon-2026",
    table_id = "counts",
    column_name = "literal_missing",
    code_value = "observed",
    code_label = "Observed",
    code_description = "An observed categorical value.",
    vocabulary_iri = NA_character_,
    term_iri = NA_character_,
    term_type = NA_character_
  )
  readr::write_csv(
    codes,
    file.path(package_path, "metadata", "codes.csv"),
    na = ""
  )

  expect_error(
    write_eml_from_sdp(package_path),
    "enumerated domain.*exact raw CSV token.* observed "
  )
})

test_that("EML export is gated by an exact hashed semantic-review ledger", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  review_path <- file.path(
    package_path,
    "reviewed_semantic_selections.csv"
  )
  review <- readr::read_csv(
    review_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  review <- review[
    !(review$target_scope == "column" &
        review$target_sdp_field == "unit_iri"),
    ,
    drop = FALSE
  ]
  readr::write_csv(review, review_path, na = "")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_review$sha256 <- digest::digest(
    file = review_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "semantic-review ledger.*exactly one accepted row.*unit_iri"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  review_path <- file.path(
    package_path,
    "reviewed_semantic_selections.csv"
  )
  review <- readr::read_csv(
    review_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  review$decision[
    review$target_scope == "column" &
      review$target_sdp_field == "term_iri"
  ] <- "pending_user_confirmation"
  readr::write_csv(review, review_path, na = "")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_review$sha256 <- digest::digest(
    file = review_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "semantic-review ledger.*pending_user_confirmation.*term_iri"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  review_path <- file.path(
    package_path,
    "reviewed_semantic_selections.csv"
  )
  write("\n", file = review_path, append = TRUE)
  expect_error(
    write_eml_from_sdp(package_path),
    "semantic-review ledger SHA-256 does not match"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  review_path <- file.path(
    package_path,
    "reviewed_semantic_selections.csv"
  )
  review <- readr::read_csv(
    review_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  extra <- review[review$target_sdp_field == "term_iri", , drop = FALSE]
  extra$iri <- "https://example.org/unexpected-semantic"
  review <- dplyr::bind_rows(review, extra)
  readr::write_csv(review, review_path, na = "")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_review$sha256 <- digest::digest(
    file = review_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "final semantic-review ledger must equal.*exactly"
  )
})

test_that("review and draft sidecars are valid states but cannot be exported", {
  skip_if_not_installed("emld")

  for (status in c("review", "draft")) {
    package_path <- make_eml_test_sdp(
      withr::local_tempdir(),
      mapping_status = status
    )
    mapping <- yaml::read_yaml(
      file.path(package_path, "metadata", "eml-mapping.yml")
    )
    expect_silent(.ms_eml_validate_mapping_schema(mapping))
    expect_error(
      write_eml_from_sdp(package_path),
      "status.*must be.*final.*before export"
    )
  }
})

test_that("numeric EML domains are compatible with SDP types and observed values", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(
    withr::local_tempdir(),
    count_values = c("0", "12"),
    count_value_type = "string"
  )
  expect_error(
    write_eml_from_sdp(package_path),
    "ratio.*requires SDP value_type.*integer.*number"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$minimum <- 13
  mapping$tables$counts$attributes$count$maximum <- 12
  yaml::write_yaml(mapping, mapping_path)
  expect_error(
    write_eml_from_sdp(package_path),
    "minimum.*must not exceed.*maximum"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$maximum <- 10
  yaml::write_yaml(mapping, mapping_path)
  expect_error(
    write_eml_from_sdp(package_path),
    "observed value.*12.*maximum.*10"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$maximum <- 12
  mapping$tables$counts$attributes$count$maximum_exclusive <- TRUE
  yaml::write_yaml(mapping, mapping_path)
  expect_error(
    write_eml_from_sdp(package_path),
    "observed value.*12.*exclusive maximum.*12"
  )

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$number_type <- "natural"
  yaml::write_yaml(mapping, mapping_path)
  expect_error(
    write_eml_from_sdp(package_path),
    "natural.*strictly positive.*0"
  )

  package_path <- make_eml_test_sdp(
    withr::local_tempdir(),
    count_values = c(0, 12.5)
  )
  expect_error(
    write_eml_from_sdp(package_path),
    "whole.*integer-valued.*12.5"
  )
})

test_that("dateTime EML formats are checked against actual calendar values", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(
    withr::local_tempdir(),
    year_values = c(2024.5, 2025)
  )
  expect_error(
    write_eml_from_sdp(package_path),
    "format_string.*YYYY.*2024.5"
  )

  package_path <- make_eml_test_sdp(
    withr::local_tempdir(),
    year_values = c("2024-02-28", "2025-01-01"),
    year_value_type = "string"
  )
  data_path <- file.path(package_path, "data", "counts.csv")
  data_lines <- readLines(data_path, warn = FALSE)
  data_lines <- sub(
    "2024-02-28",
    "2024-02-30",
    data_lines,
    fixed = TRUE
  )
  writeLines(data_lines, data_path, useBytes = TRUE)
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$year$format_string <- "YYYY-MM-DD"
  yaml::write_yaml(mapping, mapping_path)
  expect_error(
    suppressWarnings(write_eml_from_sdp(package_path)),
    "format_string.*YYYY-MM-DD.*2024-02-30"
  )
})

test_that("source-document provenance is exact and bound to SDP metadata", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$source_provenance$source_citation <- "Different citation."
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "source_provenance.source_citation.*does not match SDP"
  )
})

test_that("EML output is idempotent and different bytes require overwrite", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  first <- write_eml_from_sdp(package_path)
  first_bytes <- readBin(first$path, "raw", n = file.info(first$path)$size)

  second <- write_eml_from_sdp(package_path)
  expect_identical(
    first_bytes,
    readBin(second$path, "raw", n = file.info(second$path)$size)
  )

  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$intellectual_rights$paragraphs[[1]] <- "Updated reviewed rights."
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "already exists with different bytes"
  )
  expect_identical(
    first_bytes,
    readBin(first$path, "raw", n = file.info(first$path)$size)
  )

  replaced <- write_eml_from_sdp(package_path, overwrite = TRUE)
  expect_false(identical(
    first_bytes,
    readBin(replaced$path, "raw", n = file.info(replaced$path)$size)
  ))
  expect_true(isTRUE(emld::eml_validate(replaced$path)))
})

test_that("UUIDv5 construction follows the URL namespace standard", {
  expect_identical(
    .ms_eml_uuid5("demo"),
    "966aaed4-cfe6-5120-89f0-64d6c459770b"
  )
})

test_that("write_eml_from_sdp refuses unresolved canonical measurement semantics", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  dictionary_path <- file.path(
    package_path,
    "metadata",
    "column_dictionary.csv"
  )
  dictionary <- readr::read_csv(dictionary_path, show_col_types = FALSE)
  dictionary$term_iri[dictionary$column_name == "count"] <- NA_character_
  readr::write_csv(dictionary, dictionary_path, na = "")

  expect_error(
    write_eml_from_sdp(package_path),
    "term_iri"
  )
})

test_that("write_eml_from_sdp requires vocabulary labels for the exact canonical IRI set", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  vocabulary_path <- file.path(
    package_path,
    "metadata",
    "semantic_vocabulary.csv"
  )
  vocabulary <- readr::read_csv(
    vocabulary_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  vocabulary <- vocabulary[
    vocabulary$iri != "http://qudt.org/vocab/unit/COUNT",
    ,
    drop = FALSE
  ]
  readr::write_csv(vocabulary, vocabulary_path, na = "")
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_vocabulary$sha256 <- digest::digest(
    file = vocabulary_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "semantic_vocabulary.*exactly"
  )
})

test_that("write_eml_from_sdp verifies reviewed vocabulary row snapshots", {
  skip_if_not_installed("emld")

  package_path <- make_eml_test_sdp(withr::local_tempdir())
  vocabulary_path <- file.path(
    package_path,
    "metadata",
    "semantic_vocabulary.csv"
  )
  vocabulary <- readr::read_csv(
    vocabulary_path,
    col_types = readr::cols(.default = readr::col_character()),
    show_col_types = FALSE
  )
  vocabulary$definition[[1]] <- paste(
    vocabulary$definition[[1]],
    "Unreviewed change."
  )
  readr::write_csv(vocabulary, vocabulary_path, na = "")

  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$semantic_vocabulary$sha256 <- digest::digest(
    file = vocabulary_path,
    algo = "sha256",
    serialize = FALSE
  )
  yaml::write_yaml(mapping, mapping_path)

  expect_error(
    write_eml_from_sdp(package_path),
    "reviewed vocabulary snapshot hash"
  )
})

test_that("B-591: the numbers of an EML document do not follow the session", {
  skip_if_not_installed("emld")
  text_of <- function(value) {
    root <- xml2::xml_new_root("r")
    .ms_eml_add_text(root, "v", value)
    xml2::xml_text(xml2::xml_find_first(root, "v"))
  }
  # The text of a session with the default options, which the document always
  # had in such a session: "1e+05" for a file of 100000 bytes.
  expect_identical(text_of(100000), "1e+05")
  expect_identical(text_of(0.00001), "1e-05")
  expect_identical(text_of(-123.456789), "-123.456789")
  expect_identical(text_of(148 / 3), "49.3333333333333")
  expect_identical(text_of(90L), "90")
  expect_identical(text_of("1e+05"), "1e+05")

  package_path <- make_eml_test_sdp(withr::local_tempdir(), count_values = c(100000, 12))
  # A precision and a maximum that are numbers in the mapping, and one more
  # object, whose size is a number too.
  mapping_path <- file.path(package_path, "metadata", "eml-mapping.yml")
  mapping <- yaml::read_yaml(mapping_path)
  mapping$tables$counts$attributes$count$precision <- 0.5
  mapping$tables$counts$attributes$count$maximum <- 100000
  yaml::write_yaml(mapping, mapping_path)
  cat(
    "geographic_coverage:\n  description: Lower Fraser\n  west: -123.456789\n",
    "  east: -122.25\n  south: 49.25\n  north: 50.5\n",
    sep = "",
    file = mapping_path,
    append = TRUE
  )
  archive_path <- file.path(withr::local_tempdir(), "archive.zip")
  writeBin(charToRaw(strrep("PK archive ", 10L)), archive_path)
  archive <- tibble::tibble(
    path = archive_path,
    pid = "urn:uuid:9bedbe72-e58c-52e7-a24c-599e5d4575a2",
    format_id = "application/zip",
    checksum = digest::digest(file = archive_path, algo = "sha256", serialize = FALSE),
    object_name = "archive.zip",
    entity_name = "Archive",
    description = "An archive of the package, as one more object."
  )
  output_path <- file.path(package_path, "metadata", "eml.xml")
  written <- function() {
    write_eml_from_sdp(
      package_path,
      output_path = output_path,
      overwrite = TRUE,
      supplementary_objects = archive
    )
    readBin(output_path, "raw", file.size(output_path))
  }
  # `as.character()` gave "5e-01", "1e+05" and "1,1e+02" for these three under
  # the options below. The maximum is "1e+05" under the default ones, and it
  # stays that text.
  numbers <- c(
    "<precision>0.5</precision>",
    "<maximum exclusive=\"false\">1e+05</maximum>",
    "<size unit=\"byte\">110</size>"
  )
  default <- written()
  expect_match(rawToChar(default), "<westBoundingCoordinate>-123.456789</westBoundingCoordinate>", fixed = TRUE)
  expect_match(rawToChar(default), "<size unit=\"byte\">[0-9]+</size>")
  for (number in numbers) {
    expect_match(rawToChar(default), number, fixed = TRUE)
  }
  # Under these options the size was "9e+01", and the bound
  # "-1,23456789e+02", which is no valid EML. `as.character()` of a number
  # follows `scipen` and `OutDec`.
  withr::local_options(OutDec = ",", scipen = -9)
  expect_identical(text_of(100000), "1e+05")
  expect_identical(text_of(0.5), "0.5")
  expect_identical(text_of(90L), "90")
  other <- written()
  for (number in numbers) {
    expect_match(rawToChar(other), number, fixed = TRUE)
  }
  expect_identical(other, default)
})
