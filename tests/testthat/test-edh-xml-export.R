test_that("edh_build_hnap_xml writes the HNAP-aware EDH export", {
  dataset_meta <- tibble::tibble(
    dataset_id = "fraser-coho-2024",
    title = "Fraser River Coho Escapement Data",
    description = "Sample escapement monitoring data for coho salmon in PFMA 29",
    creator = "DFO Pacific Science",
    contact_name = "Your Name",
    contact_email = "your.email@dfo-mpo.gc.ca",
    contact_org = "Fisheries and Oceans Canada",
    contact_position = "Fishery and Assessment Data Section",
    license = "Open Government Licence - Canada",
    temporal_start = "2001",
    temporal_end = "2024",
    spatial_extent = "PFMA 29, Fraser River watershed",
    topic_categories = "biota;inlandWaters",
    keywords = "coho;escapement;Fraser River",
    update_frequency = "annually",
    security_classification = "unclassified",
    source_citation = "NuSEDS export"
  )

  out <- tempfile(fileext = ".xml")
  result <- edh_build_hnap_xml(
    dataset_meta,
    output_path = out,
    date_stamp = as.Date("2026-03-03")
  )

  expect_true(file.exists(out))
  expect_type(result, "list")
  expect_true("xml" %in% names(result))

  xml <- xml2::read_xml(out)
  ns <- xml2::xml_ns(xml)

  expect_match(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:fileIdentifier/gco:CharacterString", ns)),
    "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:dataSetURI/gco:CharacterString", ns)),
    "fraser-coho-2024"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:CI_Citation/gmd:title/gco:CharacterString", ns)),
    "Fraser River Coho Escapement Data"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:abstract/gco:CharacterString", ns)),
    "Sample escapement monitoring data for coho salmon in PFMA 29"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:hierarchyLevel/*", ns)),
    "nonGeographicDataset"
  )
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:topicCategory", ns)) == 2)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:locale/gmd:PT_Locale", ns)) == 2)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:EX_GeographicDescription", ns)) == 0)
  expect_true(length(xml2::xml_find_all(xml, ".//gml:TimePeriod", ns)) == 1)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:resourceMaintenance", ns)) == 1)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:classification", ns)) == 1)
})

test_that("edh_build_hnap_xml defaults to HNAP-aware EDH structure", {
  dataset_meta <- tibble::tibble(
    dataset_id = "pacific-marine-habitat-classes",
    title = "Pacific Marine Habitat Classes",
    title_fr = "Catégories d'habitat marin du Pacifique",
    description = "Marine habitat class polygons for Pacific waters.",
    description_fr = "Polygones des catégories d'habitat marin pour les eaux du Pacifique.",
    creator = "Government of Canada; Fisheries and Oceans Canada; Pacific Science; Marine Spatial Planning",
    contact_name = "Marine Spatial Planning Team",
    contact_org = "Fisheries and Oceans Canada; Pacific Science; Marine Spatial Planning",
    contact_position = "Research Scientist",
    contact_position_fr = "Chercheur scientifique",
    contact_email = "habitat@dfo-mpo.gc.ca",
    contact_phone = "250-363-3001",
    contact_address = "9860 W Saanich Rd",
    contact_city = "Sidney",
    contact_admin_area = "British Columbia",
    contact_country = "Canada",
    contact_postal_code = "V8L 5T5",
    contact_url = "https://www.gis-hub.ca/dataset/marine-habitat-classes",
    license = "Open Government Licence - Canada",
    source_citation = "Pacific Marine Habitat Classes source package",
    created = "2020-03-31",
    modified = "2022-11-10T12:34:56",
    temporal_start = "2010-01-01",
    temporal_end = "2022-12-31",
    spatial_extent = "Pacific Region marine waters",
    bbox_west = -137.4,
    bbox_east = -122.1,
    bbox_south = 48.1,
    bbox_north = 54.9,
    dataset_type = "habitat",
    topic_categories = "oceans;biota;oceans",
    keywords = "habitat;marine;Pacific;marine",
    update_frequency = "annual",
    security_classification = "public",
    provenance_note = "Compiled from marine habitat interpretation workflows.",
    reference_system = "EPSG:3005",
    distribution_url = "https://www.gis-hub.ca/dataset/marine-habitat-classes/download",
    distribution_name = "GeoPackage download",
    distribution_description = "Primary downloadable distribution",
    status = "completed"
  )

  out <- tempfile(fileext = ".xml")
  edh_build_hnap_xml(
    dataset_meta,
    output_path = out
  )

  xml <- xml2::read_xml(out)
  ns <- xml2::xml_ns(xml)

  file_identifier <- xml2::xml_text(
    xml2::xml_find_first(xml, ".//gmd:fileIdentifier/gco:CharacterString", ns)
  )
  expect_match(
    file_identifier,
    "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"
  )

  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:dataSetURI/gco:CharacterString", ns)),
    "pacific-marine-habitat-classes"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:metadataStandardVersion/gco:CharacterString", ns)),
    "CAN/CGSB-171.100-2009"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:hierarchyLevel/*", ns)),
    "nonGeographicDataset"
  )
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:locale/gmd:PT_Locale", ns)) == 2)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:PT_FreeText", ns)) >= 3)
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:status/*", ns)),
    "completed"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:maintenanceAndUpdateFrequency/*", ns)),
    "annually"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:classification/*", ns)),
    "unclassified"
  )
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:EX_GeographicBoundingBox", ns)) == 1)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:referenceSystemInfo", ns)) == 1)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:distributionInfo//gmd:CI_OnlineResource", ns)) == 1)
  expect_true(length(xml2::xml_find_all(xml, ".//gmd:citedResponsibleParty", ns)) == 1)

  keyword_values <- xml2::xml_text(xml2::xml_find_all(xml, ".//gmd:descriptiveKeywords//gmd:keyword/gco:CharacterString", ns))
  expect_setequal(keyword_values, c("habitat", "marine", "Pacific"))
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(xml, ".//gmd:descriptiveKeywords//gmd:type/gmd:MD_KeywordTypeCode", ns), "codeListValue"),
    "theme"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(xml, ".//gmd:citedResponsibleParty//gmd:electronicMailAddress", ns), "nilReason"),
    "missing"
  )

  expect_match(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:supplementalInformation/gco:CharacterString", ns)),
    "spatial_extent=Pacific Region marine waters",
    fixed = TRUE
  )
})

test_that("edh_build_hnap_xml emits comprehensive placeholders for GeoNetwork editing", {
  dataset_meta <- tibble::tibble(
    dataset_id = "coho-placeholder-test",
    title = "Coho Placeholder Test",
    description = "Checks GeoNetwork-friendly placeholder nodes.",
    creator = "DFO Pacific Science",
    keywords = "coho;escapement",
    keyword_thesaurus_title = "Local free keywords",
    keyword_thesaurus_date = "2026-03-26"
  )

  out <- tempfile(fileext = ".xml")
  edh_build_hnap_xml(dataset_meta, output_path = out)

  xml <- xml2::read_xml(out)
  ns <- xml2::xml_ns(xml)

  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(xml, ".//gmd:topicCategory", ns), "nilReason"),
    "missing"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:descriptiveKeywords//gmd:thesaurusName//gmd:title/gco:CharacterString", ns)),
    "Local free keywords"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:descriptiveKeywords//gmd:thesaurusName//gmd:date/gmd:CI_Date/gmd:date/gco:Date", ns)),
    "2026-03-26"
  )
})

test_that("edh_build_hnap_xml validates required columns", {
  bad_meta <- tibble::tibble(
    dataset_id = "x",
    title = "Missing description"
  )

  expect_error(
    edh_build_hnap_xml(bad_meta),
    "missing required"
  )
})

test_that("edh_build_iso19139_xml remains a deprecated compatibility alias", {
  dataset_meta <- tibble::tibble(
    dataset_id = "alias-check",
    title = "Alias Check",
    description = "Deprecated helper should still write XML."
  )

  out <- tempfile(fileext = ".xml")
  expect_warning(
    edh_build_iso19139_xml(dataset_meta, output_path = out),
    paste0("deprecated and will be removed in metasalmon ", .ms_legacy_removal_release()),
    fixed = TRUE
  )
  expect_true(file.exists(out))
})

.ms_mark_edh_package_reviewed_for_test <- function(pkg_path,
                                              title = "Reviewed Fraser Coho Metadata",
                                              description = "Reviewed description from Excel workflow") {
  dataset_path <- file.path(pkg_path, "metadata", "dataset.csv")
  dataset_meta <- readr::read_csv(dataset_path, show_col_types = FALSE)
  dataset_meta$title <- title
  dataset_meta$description <- description
  dataset_meta$creator <- "DFO Pacific Science"
  dataset_meta$contact_name <- "Metadata Reviewer"
  dataset_meta$contact_email <- "reviewer@example.org"
  dataset_meta$license <- "Open Government Licence - Canada"
  readr::write_csv(dataset_meta, dataset_path, na = "")

  tables_path <- file.path(pkg_path, "metadata", "tables.csv")
  table_meta <- readr::read_csv(tables_path, show_col_types = FALSE)
  table_meta$description <- "Reviewed table description"
  table_meta$observation_unit <- "Escapement observation"
  readr::write_csv(table_meta, tables_path, na = "")

  invisible(pkg_path)
}

test_that("write_edh_xml_from_sdp rebuilds XML from edited dataset metadata", {
  pkg_dir <- withr::local_tempdir()
  resources <- list(main = tibble::tibble(species = c("Coho"), count = c(1L, 2L)))
  pkg_path <- create_sdp(
    resources,
    path = file.path(pkg_dir, "pkg"),
    dataset_id = "edh-rebuild-demo",
    table_id = "main",
    seed_semantics = FALSE,
    check_updates = FALSE,
    overwrite = TRUE
  )

  .ms_mark_edh_package_reviewed_for_test(pkg_path)

  xml_path <- file.path(pkg_path, "exports", "edh", "metadata-edh-hnap.xml")
  expect_false(file.exists(xml_path))

  result <- expect_no_warning(write_edh_xml_from_sdp(pkg_path, output_path = xml_path))

  expect_true(file.exists(xml_path))
  expect_true(is.list(result))
  xml <- xml2::read_xml(xml_path)
  ns <- xml2::xml_ns(xml)
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:CI_Citation/gmd:title/gco:CharacterString", ns)),
    "Reviewed Fraser Coho Metadata"
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_first(xml, ".//gmd:abstract/gco:CharacterString", ns)),
    "Reviewed description from Excel workflow"
  )
})

test_that("write_edh_xml_from_sdp refuses rebuild while review markers remain", {
  pkg_dir <- withr::local_tempdir()
  resources <- list(main = tibble::tibble(species = c("Coho"), count = c(1L)))
  pkg_path <- create_sdp(
    resources,
    path = file.path(pkg_dir, "pkg-review-guard"),
    dataset_id = "edh-review-guard",
    table_id = "main",
    seed_semantics = FALSE,
    check_updates = FALSE,
    overwrite = TRUE
  )

  expect_error(
    write_edh_xml_from_sdp(pkg_path),
    "review-state markers"
  )

  .ms_mark_edh_package_reviewed_for_test(pkg_path)
  dict_path <- file.path(pkg_path, "metadata", "column_dictionary.csv")
  dict <- readr::read_csv(dict_path, show_col_types = FALSE)
  dict$term_iri[dict$column_name == "count"] <- "REVIEW: https://example.org/count"
  readr::write_csv(dict, dict_path, na = "")

  expect_error(
    write_edh_xml_from_sdp(pkg_path),
    "review-state markers"
  )
})

test_that("write_edh_xml_from_sdp respects overwrite flag", {
  pkg_dir <- withr::local_tempdir()
  resources <- list(main = tibble::tibble(species = c("Coho"), count = c(1L)))
  pkg_path <- create_sdp(
    resources,
    path = file.path(pkg_dir, "pkg-overwrite"),
    dataset_id = "edh-rebuild-overwrite",
    table_id = "main",
    seed_semantics = FALSE,
    check_updates = FALSE,
    overwrite = TRUE
  )

  .ms_mark_edh_package_reviewed_for_test(pkg_path)

  xml_path <- file.path(pkg_path, "metadata", "metadata-edh-hnap.xml")
  write_edh_xml_from_sdp(pkg_path)
  expect_true(file.exists(xml_path))

  expect_error(
    write_edh_xml_from_sdp(pkg_path, overwrite = FALSE),
    "overwrite = TRUE"
  )
})

test_that("B-591: a dataset_id that is a number has one file identifier in each session", {
  record <- function(dataset_id, title = "Bounds") {
    out <- withr::local_tempfile(fileext = ".xml")
    suppressWarnings(suppressMessages(edh_build_hnap_xml(
      tibble::tibble(
        dataset_id = dataset_id,
        title = title,
        description = "A record whose id is a number",
        creator = "DFO Science",
        contact_name = "Data Steward",
        contact_email = "steward@example.org"
      ),
      output_path = out,
      date_stamp = as.Date("2026-03-03")
    )))
    xml <- xml2::read_xml(out)
    text_at <- function(xpath) {
      xml2::xml_text(xml2::xml_find_first(xml, xpath, xml2::xml_ns(xml)))
    }
    c(
      file_identifier = text_at(".//gmd:fileIdentifier/gco:CharacterString"),
      title = text_at(".//gmd:citation//gmd:title/gco:CharacterString")
    )
  }
  # The identifier is made of the text that R has for the id with the default
  # options, "1e+05". The two values were measured on main (e6505e21) with the
  # default options, and they must not change: the plain text "100000" gives
  # another identifier.
  numbered <- record(100000, title = 100000)
  expect_identical(numbered[["file_identifier"]], "bbe2dab2-fbea-5a5b-a845-0661d657d230")
  expect_identical(record("1e+05")[["file_identifier"]], numbered[["file_identifier"]])
  expect_false(identical(record("100000")[["file_identifier"]], numbered[["file_identifier"]]))
  expect_identical(numbered[["title"]], "1e+05")
  half <- record(0.5, title = 0.5)
  expect_identical(half[["file_identifier"]], "b6cd923e-3b9f-501a-b14b-c69acc4568a8")
  expect_identical(half[["title"]], "0.5")
  # Each session gives that identifier and that title. Under `scipen = 100`
  # the id and the title were "100000", so the record of one dataset had the
  # identifier 63a98316-f78c-5127-a702-db8fbea612a6 there; and under a decimal
  # comma the id 0.5 was "0,5".
  withr::with_options(list(scipen = 100), {
    expect_identical(record(100000, title = 100000), numbered)
  })
  withr::with_options(list(OutDec = ","), {
    expect_identical(record(100000, title = 100000), numbered)
    expect_identical(record(0.5, title = 0.5), half)
  })
  withr::with_options(list(scipen = -9, OutDec = ","), {
    expect_identical(record(100000, title = 100000), numbered)
    expect_identical(record(0.5, title = 0.5), half)
  })
})

test_that("B-591: the bounding box does not follow the session", {
  dataset_meta <- tibble::tibble(
    dataset_id = "bounds-1",
    title = "Bounds",
    description = "A bounding box with a decimal part",
    creator = "DFO Science",
    contact_name = "Data Steward",
    contact_email = "steward@example.org",
    bbox_west = -123.456789,
    bbox_east = -122.25,
    bbox_south = 49.25,
    bbox_north = 50.5
  )
  bounds <- function() {
    out <- withr::local_tempfile(fileext = ".xml")
    suppressWarnings(suppressMessages(edh_build_hnap_xml(
      dataset_meta,
      output_path = out,
      date_stamp = as.Date("2026-03-03"),
      file_identifier = "11111111-2222-3333-4444-555555555555"
    )))
    xml <- xml2::read_xml(out)
    xml2::xml_text(xml2::xml_find_all(xml, ".//gmd:EX_GeographicBoundingBox//gco:Decimal", xml2::xml_ns(xml)))
  }
  # Seven digits, as `format()` gives them with the default options.
  default <- bounds()
  expect_identical(default, c("-123.4568", "-122.25", "49.25", "50.5"))
  # Bounds that are text have the same box.
  as_text <- c("bbox_west", "bbox_east", "bbox_south", "bbox_north")
  numbers <- dataset_meta
  dataset_meta[as_text] <- lapply(dataset_meta[as_text], as.character)
  expect_identical(bounds(), default)
  # Under a decimal comma, the box was left out with no message for bounds
  # that are numbers: their text ("-123,456789") was no number. For bounds that
  # are text the first was "-123,4568", and with three digits "-123".
  withr::local_options(OutDec = ",", digits = 3L, scipen = -9)
  expect_identical(bounds(), default)
  dataset_meta <- numbers
  expect_identical(bounds(), default)
})
