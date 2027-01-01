test_that("paired observation structures round-trip deterministically", {
  first <- withr::local_tempdir()
  second <- withr::local_tempdir()
  make_structure_test_sdp(first)
  make_structure_test_sdp(second)

  first_paths <- write_sdp_observation_structures(
    first,
    structure_test_rows()[2:1, ],
    component_test_rows()[nrow(component_test_rows()):1, ]
  )
  second_paths <- write_sdp_observation_structures(
    second,
    structure_test_rows(),
    component_test_rows()
  )

  expect_identical(names(first_paths), c("structures", "components"))
  expect_identical(
    lapply(first_paths, function(path) readBin(path, "raw", file.info(path)$size)),
    lapply(second_paths, function(path) readBin(path, "raw", file.info(path)$size))
  )
  expect_identical(
    read_sdp_observation_structures(first),
    read_sdp_observation_structures(second)
  )
  expect_true(isTRUE(validate_sdp_observation_structures(first)))

  descriptor <- jsonlite::read_json(
    file.path(first, "datapackage.json"),
    simplifyVector = FALSE
  )
  expect_identical(
    descriptor$sdp$metadata$observationStructures,
    "metadata/structure/observation_structures.csv"
  )
  expect_identical(
    descriptor$sdp$metadata$observationComponents,
    "metadata/structure/observation_components.csv"
  )
})

test_that("observation structures enforce bindings, order, and required dimensions", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)

  duplicate_order <- component_test_rows()
  duplicate_order$component_order[duplicate_order$observation_structure_id ==
    "recruits_by_age"] <- c(1L, 2L, 2L, 4L, 5L, 6L)
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      duplicate_order
    ),
    "component_order.*unique"
  )

  dictionary_path <- file.path(root, "metadata", "column_dictionary.csv")
  dictionary <- readr::read_csv(dictionary_path, show_col_types = FALSE)
  dictionary$column_role[dictionary$column_name == "recruits"] <- "attribute"
  readr::write_csv(dictionary, dictionary_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "measure component.*measurement"
  )
  dictionary$column_role[dictionary$column_name == "recruits"] <- "measurement"
  readr::write_csv(dictionary, dictionary_path, na = "")

  optional_dimension <- component_test_rows()
  optional_dimension$required_when_observed[
    optional_dimension$observation_structure_id == "recruits_by_age" &
      optional_dimension$column_name == "age"
  ] <- FALSE
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      optional_dimension
    ),
    "Measure and dimension.*required_when_observed"
  )

  no_dimensions <- component_test_rows()
  no_dimensions$component_role[
    no_dimensions$observation_structure_id == "total_spawners_by_brood" &
      no_dimensions$component_role == "dimension"
  ] <- "attribute"
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      no_dimensions
    ),
    "at least one dimension"
  )

  unknown_column <- component_test_rows()
  unknown_column$column_name[[1]] <- "another_table_column"
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      unknown_column
    ),
    "same declared table"
  )

  uncovered_components <- component_test_rows()[
    component_test_rows()$observation_structure_id == "recruits_by_age",
    ,
    drop = FALSE
  ]
  uncovered_structures <- structure_test_rows()[
    structure_test_rows()$observation_structure_id == "recruits_by_age",
    ,
    drop = FALSE
  ]
  expect_error(
    write_sdp_observation_structures(
      root,
      uncovered_structures,
      uncovered_components
    ),
    "every measurement column|not bound as a measure"
  )
})

test_that("table-level static procedures must be absolute shared-vocabulary IRIs", {
  # sdp-0.3.0 replaced the per-package registry with direct shared-vocabulary
  # references: a table-constant procedure in tables.csv$method_iri is
  # validated by IRI shape, not registry membership.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  tables_path <- file.path(root, "metadata", "tables.csv")
  tables <- readr::read_csv(tables_path, show_col_types = FALSE)
  tables$method_iri <- "methods/spawning-ground-survey"
  readr::write_csv(tables, tables_path, na = "")

  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "table-level.*method_iri.*absolute shared-vocabulary IRI"
  )
})

test_that("a leftover sdp-0.2.0 methods registry points at migrate_sdp_methods", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  readr::write_csv(
    tibble::tibble(
      dataset_id = "structure-test",
      method_iri = "https://example.org/methods/spawning-ground-survey",
      method_label = "Spawning-ground survey",
      method_description = "Estimates total spawner abundance.",
      method_version = NA_character_,
      protocol_iri = NA_character_,
      citation = NA_character_
    ),
    file.path(root, "metadata", "methods.csv"),
    na = ""
  )

  expect_error(
    metasalmon:::.ms_validate_optional_sdp_observation_metadata(root),
    "Run.*migrate_sdp_methods"
  )
  expect_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = FALSE)),
    "Run.*migrate_sdp_methods"
  )
})

test_that("observation structures reject conflicting repeated coarse-grain values", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root, inconsistent_spawners = TRUE)
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "dimension grain.*not invariant"
  )
})

test_that("required_when_observed is conditional on a populated measure", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(data_path, show_col_types = FALSE)
  data$age[[1]] <- NA_integer_
  readr::write_csv(data, data_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "required observation component is empty.*age"
  )

  data$recruits[[1]] <- NA_real_
  readr::write_csv(data, data_path, na = "")
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  ))
})

test_that("row-varying procedures resolve through codes to the shared vocabulary", {
  # sdp-0.3.0: an enumerated sosa:usedProcedure code resolves through
  # codes.csv$term_iri straight to the shared vocabulary, so the check is
  # absolute-IRI shape, not membership in a per-package registry.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  codes_path <- file.path(root, "metadata", "codes.csv")
  codes <- readr::read_csv(codes_path, show_col_types = FALSE)
  codes$term_iri[codes$code_value == "mark_recapture"] <-
    "methods/mark-recapture"
  readr::write_csv(codes, codes_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "must resolve to an absolute shared-vocabulary IRI"
  )

  codes$term_iri[codes$code_value == "mark_recapture"] <- NA_character_
  readr::write_csv(codes, codes_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "resolve through exactly one.*codes.csv"
  )
})

test_that("all enumerated procedure codes resolve even when currently unobserved", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  codes_path <- file.path(root, "metadata", "codes.csv")
  codes <- readr::read_csv(codes_path, show_col_types = FALSE)
  codes <- dplyr::bind_rows(
    codes,
    tibble::tibble(
      dataset_id = "structure-test",
      table_id = "stock_recruit",
      column_name = "estimate_method",
      code_value = "unused_method",
      code_label = "Unused method",
      code_description = "Enumerated but absent from current data rows",
      vocabulary_iri = NA_character_,
      # Relative reference: enumerated-but-unobserved codes must still carry
      # an absolute shared-vocabulary IRI under sdp-0.3.0.
      term_iri = "methods/not-a-shared-vocabulary-iri",
      term_type = "owl_named_individual"
    )
  )
  readr::write_csv(codes, codes_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "must resolve to an absolute shared-vocabulary IRI"
  )
})

test_that("grain and invariance comparisons honor dictionary value_type", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(data_path, show_col_types = FALSE)
  data$brood_year <- c("02019", "2019", "2020")
  data$total_spawners[[2]] <- 101
  readr::write_csv(data, data_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "dimension grain.*not invariant"
  )

  data$total_spawners[[2]] <- 100
  data$age <- c("03", "3", "4")
  readr::write_csv(data, data_path, na = "")
  components <- component_test_rows()
  components <- dplyr::bind_rows(
    components,
    tibble::tibble(
      dataset_id = "structure-test",
      table_id = "stock_recruit",
      observation_structure_id = "total_spawners_by_brood",
      component_order = 4L,
      column_name = "age",
      component_role = "attribute",
      component_relation_iri = NA_character_,
      required_when_observed = TRUE
    )
  )
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    components
  ))
  normalized <- extract_sdp_observations(
    root,
    observation_structure_id = "total_spawners_by_brood"
  )[[1]]
  expect_equal(nrow(normalized), 2L)
  expect_equal(normalized$brood_year, c(2019L, 2020L))
  expect_equal(normalized$age, c(3L, 4L))
})

test_that("normalized extraction preserves each declared grain", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )

  observations <- extract_sdp_observations(root)
  expect_identical(
    names(observations),
    c(
      "stock_recruit::recruits_by_age",
      "stock_recruit::total_spawners_by_brood"
    )
  )
  expect_identical(
    names(observations[["stock_recruit::recruits_by_age"]]),
    c(
      "stock_id", "brood_year", "return_year", "age", "recruits",
      "estimate_method"
    )
  )
  expect_equal(nrow(observations[["stock_recruit::recruits_by_age"]]), 3L)
  expect_identical(
    names(observations[["stock_recruit::total_spawners_by_brood"]]),
    c("stock_id", "brood_year", "total_spawners")
  )
  expect_equal(
    nrow(observations[["stock_recruit::total_spawners_by_brood"]]),
    2L
  )

  selected <- extract_sdp_observations(
    root,
    table_id = "stock_recruit",
    observation_structure_id = "total_spawners_by_brood"
  )
  expect_length(selected, 1L)
  expect_error(
    extract_sdp_observations(root, observation_structure_id = "not_here"),
    "No observation structure matches"
  )
})

test_that("observation-structure files are paired and symlink-safe", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "already exists.*overwrite"
  )

  components_path <- file.path(
    root,
    "metadata", "structure", "observation_components.csv"
  )
  unlink(components_path)
  expect_error(
    read_sdp_observation_structures(root),
    "must be present together"
  )

  outside <- tempfile(fileext = ".csv")
  writeLines("outside", outside)
  if (!file.symlink(outside, components_path)) {
    skip("Filesystem does not permit symlink creation")
  }
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows(),
      overwrite = TRUE
    ),
    "symlink"
  )
  expect_identical(readLines(outside), "outside")
})

test_that("failed observation-structure writes preserve the whole file set", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  paths <- write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  descriptor_path <- file.path(root, "datapackage.json")
  before_structures <- readBin(
    paths[["structures"]],
    "raw",
    n = file.info(paths[["structures"]])$size
  )
  before_components <- readBin(
    paths[["components"]],
    "raw",
    n = file.info(paths[["components"]])$size
  )

  writeLines("{ malformed descriptor", descriptor_path)
  before_descriptor <- readBin(
    descriptor_path,
    "raw",
    n = file.info(descriptor_path)$size
  )
  changed_structures <- structure_test_rows()
  changed_structures$structure_label[[1]] <- "Changed label"

  expect_error(
    write_sdp_observation_structures(
      root,
      changed_structures,
      component_test_rows(),
      overwrite = TRUE
    ),
    "Could not parse.*datapackage.json"
  )
  expect_identical(
    readBin(
      paths[["structures"]],
      "raw",
      n = file.info(paths[["structures"]])$size
    ),
    before_structures
  )
  expect_identical(
    readBin(
      paths[["components"]],
      "raw",
      n = file.info(paths[["components"]])$size
    ),
    before_components
  )
  expect_identical(
    readBin(descriptor_path, "raw", n = file.info(descriptor_path)$size),
    before_descriptor
  )

  linked <- withr::local_tempdir()
  make_structure_test_sdp(linked)
  linked_paths <- write_sdp_observation_structures(
    linked,
    structure_test_rows(),
    component_test_rows()
  )
  linked_descriptor <- file.path(linked, "datapackage.json")
  descriptor_target <- tempfile(fileext = ".json")
  expect_true(file.copy(linked_descriptor, descriptor_target))
  unlink(linked_descriptor)
  if (!file.symlink(descriptor_target, linked_descriptor)) {
    skip("Filesystem does not permit descriptor symlink creation")
  }
  before_linked <- lapply(linked_paths, function(path) {
    readBin(path, "raw", n = file.info(path)$size)
  })
  before_target <- readBin(
    descriptor_target,
    "raw",
    n = file.info(descriptor_target)$size
  )

  expect_error(
    write_sdp_observation_structures(
      linked,
      changed_structures,
      component_test_rows(),
      overwrite = TRUE
    ),
    "symlinked.*datapackage.json"
  )
  expect_identical(
    lapply(linked_paths, function(path) {
      readBin(path, "raw", n = file.info(path)$size)
    }),
    before_linked
  )
  expect_identical(
    readBin(
      descriptor_target,
      "raw",
      n = file.info(descriptor_target)$size
    ),
    before_target
  )
  expect_true(nzchar(Sys.readlink(linked_descriptor)))
})

test_that("whole-package validation includes optional methods and structures", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  expect_no_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = FALSE))
  )

  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(data_path, show_col_types = FALSE)
  data$total_spawners[[2]] <- 999
  readr::write_csv(data, data_path, na = "")
  expect_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = FALSE)),
    "dimension grain.*not invariant"
  )
})

test_that("a datetime-typed observation dimension is accepted", {
  # Regression: since 0.2.0 `.ms_sdp_observation_validate_data()` reads
  # resources through `read_salmon_datapackage()`, so a `datetime` dimension
  # arrives as POSIXct. `as.character()` of a POSIXct is "2024-01-31 10:00:00",
  # which the ISO-8601 pattern can never match, and every such package was
  # rejected.
  root <- withr::local_tempdir()
  make_datetime_dimension_sdp(root)

  expect_no_error(
    write_sdp_observation_structures(
      root,
      datetime_structure_rows(),
      datetime_component_rows()
    )
  )
  expect_true(isTRUE(validate_sdp_observation_structures(root)))
  expect_no_error(
    suppressMessages(validate_salmon_datapackage(root, require_iris = FALSE))
  )
})

test_that("datetime normalization is invariant to lexical form and to typing", {
  # The same instant, however it is spelled or typed, must normalize to one
  # grain key — otherwise repeated observations at one grain are missed.
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      as.POSIXct("2024-01-31 10:00:00", tz = "UTC"),
      "datetime",
      "observed_at"
    ),
    "2024-01-31T10:00:00Z"
  )
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      as.POSIXct("2024-01-31 02:00:00", tz = "America/Vancouver"),
      "datetime",
      "observed_at"
    ),
    .ms_sdp_observation_normalize_typed_values(
      "2024-01-31T10:00:00Z",
      "datetime",
      "observed_at"
    )
  )
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      as.POSIXct(c("2024-01-31 10:00:00", NA), tz = "UTC"),
      "datetime",
      "observed_at"
    ),
    c("2024-01-31T10:00:00Z", "")
  )
  # Text input keeps its time of day. `as.POSIXct()` has no ISO-8601 default
  # format and silently truncated a "T"-separated stamp to midnight, so two
  # distinct instants on one date collapsed into one grain key.
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      c("2024-01-31T10:00:00Z", "2024-01-31T23:45:01Z"),
      "datetime",
      "observed_at"
    ),
    c("2024-01-31T10:00:00Z", "2024-01-31T23:45:01Z")
  )
  # A zone offset folds into UTC rather than being discarded.
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      c("2024-01-31T02:00:00-08:00", "2024-01-31T17:00:00+07:00"),
      "datetime",
      "observed_at"
    ),
    c("2024-01-31T10:00:00Z", "2024-01-31T10:00:00Z")
  )
  # And the casting path returns the same instant it normalized.
  expect_identical(
    .ms_sdp_observation_cast_typed_values(
      "2024-01-31T10:00:00Z",
      "datetime",
      "observed_at"
    ),
    as.POSIXct("2024-01-31 10:00:00", tz = "UTC")
  )
  # An impossible instant is still rejected.
  expect_error(
    .ms_sdp_observation_normalize_typed_values(
      "2024-02-31T10:00:00Z",
      "datetime",
      "observed_at"
    ),
    "do not match their dictionary"
  )
  # A Date-typed column still normalizes, and malformed *text* still fails.
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      as.Date("2024-01-31"),
      "date",
      "observed_on"
    ),
    "2024-01-31"
  )
  expect_error(
    .ms_sdp_observation_normalize_typed_values(
      "2024-01-31 10:00:00",
      "datetime",
      "observed_at"
    ),
    "do not match their dictionary"
  )
})

# Hub B-477. A data column that the dictionary declares `integer` or `number`
# arrives as doubles, and `as.character()` of the double 100000 is "1e+05".

test_that("a sosa:usedProcedure column of numbers finds its codes in codes.csv", {
  for (value_type in c("number", "integer")) {
    root <- withr::local_tempdir()
    make_structure_test_sdp(root)
    structure_test_numeric_codes(
      root,
      observed = c("100000", "2019", "2019"),
      registered = c("100000", "2019"),
      value_type = value_type
    )
    # The column is what the fault needs: doubles, not text.
    expect_identical(
      suppressMessages(read_salmon_datapackage(root))$resources$stock_recruit$estimate_method,
      c(100000, 2019, 2019),
      info = value_type
    )
    expect_no_error(write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ))
    expect_true(isTRUE(validate_sdp_observation_structures(root)), info = value_type)
  }
})

test_that("an unregistered numeric procedure code is named as it is written", {
  for (value_type in c("number", "integer")) {
    root <- withr::local_tempdir()
    make_structure_test_sdp(root)
    structure_test_numeric_codes(
      root,
      observed = c("100000", "200000", "2019"),
      registered = c("100000", "2019"),
      value_type = value_type
    )
    refusal <- expect_error(
      write_sdp_observation_structures(
        root,
        structure_test_rows(),
        component_test_rows()
      ),
      "unregistered code",
      info = value_type
    )
    message <- cli::ansi_strip(conditionMessage(refusal))
    expect_match(message, "200000", fixed = TRUE, info = value_type)
    expect_no_match(message, "e+05", fixed = TRUE, info = value_type)
    # The registered codes are not reported.
    expect_no_match(message, "100000", fixed = TRUE, info = value_type)
    expect_no_match(message, "2019", fixed = TRUE, info = value_type)
  }
})

test_that("an integer observation component may hold 100000", {
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(data_path, show_col_types = FALSE)
  data$return_year <- c(100000, 2023, 2024)
  readr::write_csv(data, data_path, na = "")
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  ))
  recruits <- extract_sdp_observations(
    root,
    observation_structure_id = "recruits_by_age"
  )[[1]]
  expect_setequal(recruits$return_year, c(100000L, 2023L, 2024L))
})

test_that("a number component is compared and extracted as the double it holds", {
  # 0.1 + 0.2 is not 0.3. Rendered to 15 significant digits they were one
  # value, so two measures at one grain passed as invariant, and extraction
  # returned 0.3 for both.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(
    data_path,
    col_types = readr::cols(.default = readr::col_character())
  )
  data$total_spawners <- c("0.30000000000000004", "0.3", "120")
  readr::write_csv(data, data_path, na = "")
  expect_error(
    write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ),
    "dimension grain.*not invariant"
  )

  data$total_spawners <- c("0.30000000000000004", "0.30000000000000004", "120")
  readr::write_csv(data, data_path, na = "")
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  ))
  spawners <- extract_sdp_observations(
    root,
    observation_structure_id = "total_spawners_by_brood"
  )[[1]]
  expect_identical(spawners$total_spawners, c(0.1 + 0.2, 120))
})

test_that("a number with decimals is extracted under a decimal comma", {
  # `format()` follows `options(OutDec = ",")` unless it is told the decimal
  # mark, and "40,5" is no number: extraction would give `NA` for each number
  # that is not whole, with no message.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  data_path <- file.path(root, "data", "stock_recruit.csv")
  data <- readr::read_csv(
    data_path,
    col_types = readr::cols(.default = readr::col_character())
  )
  data$total_spawners <- c("100.5", "100.5", "120.75")
  data$recruits <- c("40.5", "55.25", "60")
  readr::write_csv(data, data_path, na = "")
  write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  )
  default <- .ms_sdp_observation_normalize_typed_values(
    c(40.5, 0.1 + 0.2, 100000, 1e-7),
    "number",
    "value"
  )

  # The option is set after the files are written. Under it
  # `vroom::vroom_write()` warns "NAs introduced by coercion" for every file:
  # it makes a text of its number of buffer lines and reads it back. The order
  # is free when vroom 1.7.1 has a successor that does not.
  withr::local_options(OutDec = ",")
  expect_no_warning(valid <- validate_sdp_observation_structures(root))
  expect_true(valid)
  expect_no_warning(observations <- extract_sdp_observations(root))
  expect_identical(
    observations[["stock_recruit::total_spawners_by_brood"]]$total_spawners,
    c(100.5, 120.75)
  )
  expect_identical(
    observations[["stock_recruit::recruits_by_age"]]$recruits,
    c(40.5, 55.25, 60)
  )
  # The grain key of a number is the same text in every session.
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(
      c(40.5, 0.1 + 0.2, 100000, 1e-7),
      "number",
      "value"
    ),
    default
  )
})

test_that("a typed number is rendered as its token, not in scientific notation", {
  typed <- .ms_sdp_observation_typed_character
  expect_identical(
    typed(c(100000, 2019, NA, 200000, 1e15, 1e22, 0.00001, 1.5, -0)),
    c(
      "100000", "2019", NA, "200000", "1000000000000000",
      "10000000000000000000000", "0.00001", "1.5", "0"
    )
  )
  expect_identical(typed(c(0.1 + 0.2, 0.3)), c("0.30000000000000004", "0.3"))
  expect_identical(typed(c(100000L, NA, 2019L)), c("100000", NA, "2019"))
  expect_identical(typed(c(a = 100000, b = 2)), c("100000", "2"))
  expect_identical(typed(numeric()), character())
  expect_identical(typed(integer()), character())
  expect_identical(typed(c(Inf, -Inf)), c("Inf", "-Inf"))
  # For these values the token is the one `.ms_format_number_token()` gives.
  values <- c(100000, 0.1 + 0.2, 123456.789, 2^53 + 2, 1e-7, -2.5e10)
  expect_identical(
    typed(rep(values, 3L)),
    rep(vapply(values, .ms_format_number_token, character(1)), 3L)
  )
  # It does not follow the session's number options.
  withr::local_options(OutDec = ",", scipen = -9)
  expect_identical(typed(c(100000, 0.5)), c("100000", "0.5"))
  # What is not a number is rendered as before.
  expect_identical(typed(c("1e+05", NA)), c("1e+05", NA))
  expect_identical(typed(factor(c("100000", "b"))), c("100000", "b"))
  expect_identical(typed(c(TRUE, NA)), c("TRUE", NA))
  expect_identical(typed(as.Date(c("2024-01-31", NA))), c("2024-01-31", NA))
})

test_that("a decimal procedure code is compared as codes.csv writes it", {
  # Base R reads "0.005754" as the double one step above the one readr gives.
  # The token was proved against base R, so the code was shown as
  # 0.0057539999999999996 and reported as unregistered.
  for (codes in list(c("0.005754", "0.611512"), c("36.595167", "0.00005"))) {
    root <- withr::local_tempdir()
    make_structure_test_sdp(root)
    structure_test_numeric_codes(
      root,
      observed = codes[c(1L, 2L, 2L)],
      registered = codes,
      value_type = "number"
    )
    expect_no_error(write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ))
    expect_true(isTRUE(validate_sdp_observation_structures(root)))
  }
})

test_that("a procedure code written with an exponent has its plain text", {
  # readr writes 0.000993686068803072 as 9.93686068803072e-4. The plain text
  # has more than 17 decimal places, and readr reads only the first 18 digit
  # characters of a plain number. So the token could not be the text that
  # readr reads back: the code was shown as 0.0009936860688030721 and reported
  # as unregistered.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  structure_test_numeric_codes(
    root,
    observed = c("9.93686068803072e-04", "2", "2"),
    registered = c("0.000993686068803072", "2"),
    value_type = "number"
  )
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  ))
  expect_true(isTRUE(validate_sdp_observation_structures(root)))
})

test_that("a number code of any length matches the same text in the data", {
  # Hub B-579. readr read 94458879.69341129 as 94458879.69341128, and it uses
  # only the first 18 digit characters of a plain number. So each of these
  # codes was reported as unregistered beside the same text in the data. The
  # first one was shown as 99999999999999991611392, which is every digit of
  # the double, and which a data file cannot hold as a number.
  codes <- c(
    "100000000000000000000000", "94458879.69341129", "0.000000035102254482",
    "0.000000000000000000000001", "90071992547409904"
  )
  for (code in codes) {
    root <- withr::local_tempdir()
    make_structure_test_sdp(root)
    structure_test_numeric_codes(
      root,
      observed = c(code, "2", "2"),
      registered = c(code, "2"),
      value_type = "number"
    )
    # The column is what the fault needs: doubles, not text.
    expect_type(
      suppressMessages(read_salmon_datapackage(root))$resources$stock_recruit$estimate_method,
      "double"
    )
    expect_no_error(write_sdp_observation_structures(
      root,
      structure_test_rows(),
      component_test_rows()
    ))
    expect_true(isTRUE(validate_sdp_observation_structures(root)), info = code)
  }
})

test_that("a number with more than 17 decimal places gets its shortest text", {
  tokens <- .ms_number_tokens
  typed <- .ms_sdp_observation_typed_character
  plain <- c(
    "0.000000000000000001", "0.0000000000000000015", "0.000993686068803072"
  )
  # These are the texts metasalmonpy gives.
  expect_identical(tokens(.ms_nearest_double(plain)), plain)
  # The same numbers as the reader gives them from a data file, with an
  # exponent and without one.
  expect_identical(
    typed(.ms_read_number_text(c("1e-18", "1.5e-18", "9.93686068803072e-04"))),
    plain
  )
  expect_identical(typed(.ms_read_number_text(plain)), plain)
  # The double beside such a number has 17 digits.
  beside <- .ms_nearest_double("1.5e-18") + .ms_double_spacing(1.5e-18)
  expect_identical(tokens(beside), "0.0000000000000000015000000000000001")
})

test_that("a number read from a plain text of up to 15 digits gets that text back", {
  typed <- .ms_sdp_observation_typed_character
  read <- .ms_read_number_text
  texts <- c(
    "0.005754", "0.611512", "36.595167", "14.800427", "820681.802463",
    "0.00005", "0.00000000000012345", "100000", "999999999999999",
    "1234567890123450", "-0.005754", "-2019", "0.000000035102254482",
    "0.000000000000000000000001", "94458879.69341129"
  )
  expect_identical(typed(read(texts)), texts)

  # Every value of six decimals. 256 of them failed when base R was the judge.
  six <- sprintf("0.%06d", 1:999999)
  six <- six[!endsWith(six, "0")]
  expect_identical(typed(read(six)), six)

  # Texts of 1 to 15 digits, from 30 decimal places up to 16 integer digits.
  withr::local_seed(475)
  count <- 20000L
  digits <- sample(1:15, count, replace = TRUE)
  figures <- vapply(digits, function(n) {
    figure <- sample(0:9, n, replace = TRUE)
    figure[c(1L, n)] <- sample(1:9, 2L, replace = TRUE)
    paste(figure, collapse = "")
  }, character(1))
  # `places` decimal places: the point goes that far from the right end.
  places <- vapply(digits, function(n) sample((n - 16L):30L, 1L), integer(1))
  padded <- paste0(
    strrep("0", pmax(places - digits + 1L, 0L)),
    figures,
    strrep("0", pmax(-places, 0L))
  )
  cut <- nchar(padded) - pmax(places, 0L)
  random <- ifelse(
    places > 0L,
    paste0(substr(padded, 1L, cut), ".", substring(padded, cut + 1L)),
    padded
  )
  expect_identical(typed(read(random)), random)
  expect_gt(length(unique(random)), 18000L)
})

test_that("two numbers that differ never get one token", {
  tokens <- .ms_number_tokens
  # The double `by` steps from a positive double, by its bit pattern.
  step <- function(numbers, by) {
    bytes <- matrix(
      as.integer(writeBin(numbers, raw(), endian = "little")),
      nrow = 8L
    )
    carry <- rep_len(by, ncol(bytes))
    for (index in seq_len(8L)) {
      sum <- bytes[index, ] + carry
      carry <- floor(sum / 256)
      bytes[index, ] <- sum - 256 * carry
    }
    readBin(
      as.raw(as.vector(bytes)),
      "double",
      n = ncol(bytes),
      endian = "little"
    )
  }
  expect_identical(step(c(1, 2), c(1, -1)), c(1 + 2^-52, 2 - 2^-52))

  withr::local_seed(477)
  count <- 4000L
  numbers <- c(
    runif(count) * 10^sample(-20:25, count, TRUE),
    runif(count) * 10^sample(-290:290, count, TRUE),
    round(runif(count) * 10^sample(0:6, count, TRUE), 3),
    sample(10000L, count, TRUE) / sample(10000L, count, TRUE),
    signif(runif(count), 15) * 10^sample(10:30, count, TRUE),
    10^(-30:30), 2^(-60:80), 9999999999999990 + 0:9, 1e16 + 2 * (0:20)
  )
  numbers <- unique(c(numbers, step(numbers, 1), step(numbers, -1)))
  expect_gt(length(numbers), 50000L)
  expect_no_warning(rendered <- tokens(numbers))
  # Each text reads back as its number, so no two numbers have one text.
  expect_identical(.ms_nearest_double(rendered), numbers)
  # Plain notation, and the same text with a sign for the negative number.
  expect_false(any(grepl("[^0-9.]", rendered)))
  expect_identical(tokens(-numbers), paste0("-", rendered))
  # A data file can hold each text as this number. One limit of the reader is
  # left out: an exponent beyond 290. A number just below a power of ten is
  # held too (hub B-592): the reader refused such a whole number from 2^53
  # (99999999999999984).
  exponent <- .ms_numeric_token_exponent(rendered)
  held <- abs(exponent) <= 290
  expect_gt(mean(held), 0.98)
  expect_false(any(
    .ms_numeric_tokens_lossy(rendered[held], rendered[held], rep(TRUE, sum(held)))
  ))

  # Below 1e16: the shortest text that reads back. 0.005754 is the double
  # below the one that base R reads from that text with `long double`.
  expect_identical(
    tokens(c(
      0.1 + 0.2, 0.3, 0x1.791819d2391d5p-8, 0x1.791819d2391d6p-8,
      1234567890123456, 2^53 + 2
    )),
    c(
      "0.30000000000000004", "0.3", "0.005754", "0.0057540000000000004",
      "1234567890123456", "9007199254740994"
    )
  )
  # From 1e16: the one text without an exponent that a data file can hold as
  # this number. That is every digit where R writes the number that way, and
  # the shortest digits with zeros where R writes an exponent.
  expect_identical(
    tokens(c(
      1e16, 36093979142606304, 2^70, 1e22, 1e23, -1e23, 6.2041335250251e22
    )),
    c(
      "10000000000000000", "36093979142606304", "1180591620717411303424",
      "10000000000000000000000", "100000000000000000000000",
      "-100000000000000000000000", "62041335250251000000000"
    )
  )
  expect_identical(
    tokens(c(NA, NaN, Inf, -Inf, 0, -0)),
    c(NA, NA, "Inf", "-Inf", "0", "0")
  )
  expect_identical(tokens(numeric()), character())
  # It does not follow the session's number options.
  withr::local_options(OutDec = ",", scipen = 999)
  expect_identical(tokens(numbers), rendered)
})

test_that("a number is written as plain decimal text at a number of digits", {
  plain <- .ms_plain_number
  expect_identical(
    plain(c(0.00005, 1e15, 123456.789, -2.5e-7, 0.1 + 0.2, 1e22), 15L),
    c(
      "0.00005", "1000000000000000", "123456.789", "-0.00000025", "0.3",
      "10000000000000000000000"
    )
  )
  expect_identical(plain(0.1 + 0.2, 17L), "0.30000000000000004")
  expect_identical(plain(1234567890123456, 15L), "1234567890123460")
  # It does not follow the session's number options.
  withr::local_options(OutDec = ",", scipen = -9)
  expect_identical(plain(c(100000, 0.5), 15L), c("100000", "0.5"))
})

test_that("typed numbers normalize under their declared type", {
  normalize <- .ms_sdp_observation_normalize_typed_values
  expect_identical(
    normalize(c(100000, 2019, NA, -0), "integer", "code"),
    c("100000", "2019", "", "0")
  )
  expect_identical(
    normalize(c(100000L, NA), "integer", "code"),
    c("100000", "")
  )
  # The same integer, typed or as text, is one grain key.
  expect_identical(
    normalize(100000, "integer", "code"),
    normalize("0100000", "integer", "code")
  )
  expect_error(normalize(c(1, 2.5), "integer", "code"), "do not match their dictionary")
  expect_error(normalize(c(1, Inf), "integer", "code"), "do not match their dictionary")
  expect_error(normalize(c(1, Inf), "number", "code"), "do not match their dictionary")
  # A typed number and its text are one key, and two doubles that differ are two.
  expect_identical(
    normalize(c(100000, 0.1), "number", "value"),
    normalize(c("1e5", "0.10"), "number", "value")
  )
  near <- normalize(c(0.1 + 0.2, 0.3), "number", "value")
  expect_false(near[[1]] == near[[2]])
  expect_identical(normalize(c(100000, NA), "string", "code"), c("100000", ""))
  expect_identical(normalize(numeric(), "number", "value"), character())
  expect_identical(normalize(c(NA_real_, NA_real_), "number", "value"), c("", ""))
  expect_identical(
    .ms_sdp_observation_cast_typed_values(c(0.1 + 0.2, NA, 100000), "number", "value"),
    c(0.1 + 0.2, NA, 100000)
  )
})

test_that("write_sdp_observation_structures() keeps what a person added to datapackage.json", {
  # Hub item B-526. The writer reads the file that is there, to add its two
  # entries and its two keys of `sdp.metadata`, and it read the keys with `$`.
  # `$` on a parsed JSON object also answers for the one longer name that
  # starts with the text. So an entry with a `pathNote` or a `nameNote` that
  # names one of the two files was taken for the old entry of that file and
  # left out, and with no `sdp` key a `sdpNote` was written a second time, as
  # `sdp`.
  structures_file <- "metadata/structure/observation_structures.csv"
  managed <- list(
    observationStructures = structures_file,
    observationComponents = "metadata/structure/observation_components.csv"
  )
  rename <- function(entry, key, to) {
    names(entry)[names(entry) == key] <- to
    entry
  }
  # The descriptor before and after the write, for one change made by hand.
  written <- function(change) {
    root <- withr::local_tempdir()
    make_structure_test_sdp(root)
    path <- file.path(root, "datapackage.json")
    before <- change(jsonlite::read_json(path, simplifyVector = FALSE))
    writeBin(.ms_datapackage_json_bytes(before), path)
    write_sdp_observation_structures(root, structure_test_rows(), component_test_rows())
    list(before = before, after = jsonlite::read_json(path, simplifyVector = FALSE))
  }
  names_of <- function(entries) {
    vapply(entries, function(entry) entry[["name"]] %||% NA_character_, character(1))
  }

  # POSITIVE CONTROL: the two entries and the two keys are added at the end,
  # and nothing else changes.
  control <- written(identity)
  expect_identical(names(control$after), names(control$before))
  expect_identical(
    control$after$resources[seq_along(control$before$resources)], control$before$resources
  )
  expect_identical(
    names_of(utils::tail(control$after$resources, 2L)),
    c("sdp_observation_structures", "sdp_observation_components")
  )
  expect_identical(control$after$sdp$metadata, c(control$before$sdp$metadata, managed))
  expect_identical(
    control$after$sdp[names(control$after$sdp) != "metadata"],
    control$before$sdp[names(control$before$sdp) != "metadata"]
  )

  # Two entries that a person added. Neither has the `name` or the `path` of
  # one of the two files.
  by_path <- list(name = "doc", pathNote = structures_file)
  by_name <- list(nameNote = "sdp_observation_structures", path = "docs/notes.pdf")
  added <- written(function(d) {
    d$resources <- c(d$resources, list(by_path, by_name))
    d
  })
  expect_identical(
    added$after$resources[seq_along(added$before$resources)], added$before$resources
  )
  expect_identical(utils::tail(added$before$resources, 2L), list(by_path, by_name))
  expect_length(added$after$resources, length(added$before$resources) + 2L)

  # `sdpNote` and no `sdp`: the note stays as it is, and `sdp` has only what
  # the writer adds.
  no_sdp <- written(function(d) rename(d, "sdp", "sdpNote"))
  expect_identical(no_sdp$after[["sdpNote"]], no_sdp$before[["sdpNote"]])
  expect_identical(no_sdp$after[["sdp"]], list(metadata = managed))
  # The same one level down, for `metadataNote` and no `metadata`.
  no_metadata <- written(function(d) {
    d$sdp <- rename(d$sdp, "metadata", "metadataNote")
    d
  })
  expect_identical(
    no_metadata$after$sdp[names(no_metadata$before$sdp)], no_metadata$before$sdp
  )
  expect_identical(no_metadata$after$sdp[["metadata"]], managed)
  # `resourcesNote` and no `resources`: the entries of the note are not
  # written a second time, as `resources`.
  no_resources <- written(function(d) rename(d, "resources", "resourcesNote"))
  expect_identical(no_resources$after[["resourcesNote"]], no_resources$before[["resourcesNote"]])
  expect_identical(
    names_of(no_resources$after[["resources"]]),
    c("sdp_observation_structures", "sdp_observation_components")
  )
})

test_that("a component_order that is too large for an integer of R is refused (B-651)", {
  # `readr::type_convert()` wraps such a number with no message: 4294967298
  # was read as 2, and the package passed.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  paths <- write_sdp_observation_structures(root, structure_test_rows(), component_test_rows())
  lines <- readLines(paths[["components"]])
  # The first row with the order 2, which is the fourth cell.
  second <- "^([^,]*,[^,]*,[^,]*),2,"
  at <- grep(second, lines)[[1L]]
  # The orders that the reader gives for that cell, or what its stop says.
  orders <- function(order) {
    changed <- lines
    changed[[at]] <- sub(second, paste0("\\1,", order, ","), lines[[at]])
    writeLines(changed, paths[["components"]])
    tryCatch(
      paste(read_sdp_observation_structures(root)$components$component_order, collapse = " "),
      error = function(error) conditionMessage(error)
    )
  }
  whole <- orders("2")
  expect_match(whole, "^[0-9 ]+$")
  # White space and a plus sign are read, as metasalmonpy reads them.
  expect_identical(orders(" 2"), whole)
  expect_identical(orders("+2"), whole)
  for (order in c("3000000000", "4294967298", "5000000000")) {
    expect_match(orders(order), "component_order must contain positive whole numbers", fixed = TRUE, info = order)
  }
})

test_that("a structure file that the reader stops for stops the read of the structures (B-651, B-663)", {
  # readr read such a file as it could, with a warning that named no file,
  # and the structures had the wrong values.
  for (kind in damaged_csv_kinds) {
    for (name in c("structures", "components")) {
      root <- withr::local_tempdir()
      make_structure_test_sdp(root)
      paths <- write_sdp_observation_structures(root, structure_test_rows(), component_test_rows())
      damage_csv_file(paths[[name]], kind)
      error <- tryCatch(
        suppressWarnings(read_sdp_observation_structures(root)),
        error = function(error) error
      )
      expect_s3_class(error, "error")
      said <- if (inherits(error, "error")) conditionMessage(error) else ""
      expect_match(
        said,
        paste0("Could not parse 'metadata/structure/observation_", name, ".csv'"),
        fixed = TRUE, info = paste(kind, name)
      )
      expect_match(said, "so it cannot be read", fixed = TRUE, info = paste(kind, name))
    }
  }
})

test_that("the carriage return of a line end is no part of a structure (B-651)", {
  # The files are read with no trim of white space. With CRLF line ends, one
  # row with a blank cell after its last column put a carriage return at the
  # end of the last value of each other row.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  paths <- write_sdp_observation_structures(root, structure_test_rows(), component_test_rows())
  whole <- read_sdp_observation_structures(root)
  lines <- readLines(paths[["structures"]])
  lines[[2L]] <- paste0(lines[[2L]], ",")
  writeBin(charToRaw(paste0(lines, "\r\n", collapse = "")), paths[["structures"]])
  # The blank cell is left out, and a warning names the file and the row.
  expect_warning(read <- read_sdp_observation_structures(root), class = "metasalmon_extra_cells")
  expect_identical(read, whole)
})

test_that("B-575: procedure codes with a numeric code_value pass after write_salmon_datapackage()", {
  # readr wrote the three as `1e-4`, `1e15` and `1.4748000000000001`, and
  # `write_sdp_observation_structures()` then reported each code of the data
  # as unregistered.
  root <- withr::local_tempdir()
  make_structure_test_sdp(root)
  pkg <- suppressMessages(read_salmon_datapackage(root))
  numbers <- c(0.0001, 1e15, 1.4748)
  pkg$resources$stock_recruit$estimate_method <- numbers
  pkg$dictionary$value_type[pkg$dictionary$column_name == "estimate_method"] <- "number"
  codes <- pkg$codes[c(1L, 2L, 2L), ]
  codes$code_value <- numbers
  suppressMessages(write_salmon_datapackage(
    pkg$resources, pkg$dataset, pkg$tables, pkg$dictionary, codes,
    path = root, overwrite = TRUE
  ))
  written <- readr::read_csv(
    file.path(root, "metadata", "codes.csv"),
    col_types = readr::cols(.default = readr::col_character())
  )
  expect_identical(written$code_value, c("0.0001", "1000000000000000", "1.4748"))
  expect_no_error(write_sdp_observation_structures(
    root,
    structure_test_rows(),
    component_test_rows()
  ))
  expect_true(isTRUE(validate_sdp_observation_structures(root)))
})

test_that("B-591: a component_order column of numbers does not follow the session", {
  order <- .ms_sdp_observation_parse_order
  numbers <- c(1, 2, 11, 12, 100000)
  expect_identical(order(numbers), c(1L, 2L, 11L, 12L, 100000L))
  default_root <- withr::local_tempdir()
  other_root <- withr::local_tempdir()
  make_structure_test_sdp(default_root)
  make_structure_test_sdp(other_root)
  components <- component_test_rows()
  components$component_order <- as.numeric(components$component_order)
  write_sdp_observation_structures(default_root, structure_test_rows(), components)
  integers <- .ms_sdp_observation_normalize_typed_values(c(40, 100000, 2^60), "integer", "v")

  # A number that differs from a whole number only after its 15 digits is
  # that whole number, as it always was: the text of 11 + 2^-49 is "11".
  expect_identical(as.character(11 + 2^-49), "11")
  expect_false(11 + 2^-49 == 11)
  near <- NULL
  expect_no_error(near <- order(c(1, 11 + 2^-49)))
  expect_identical(near, c(1L, 11L))

  # The text of 11 is "1,1e+01" here, which is no number.
  withr::local_options(OutDec = ",", scipen = -9)
  parsed <- NULL
  expect_no_error(parsed <- order(c(numbers, 11 + 2^-49)))
  expect_identical(parsed, c(1L, 2L, 11L, 12L, 100000L, 11L))
  expect_identical(order(c("1", "11")), c(1L, 11L))
  expect_error(order(c(1, 1.5)), "positive whole numbers")
  expect_error(order(c(0, 1)), "positive whole numbers")
  expect_error(order(c(1, NA)), "positive whole numbers")
  expect_no_warning(
    write_sdp_observation_structures(other_root, structure_test_rows(), components)
  )
  for (file in list.files(file.path(default_root, "metadata"), recursive = TRUE)) {
    expect_identical(
      readBin(file.path(other_root, "metadata", file), "raw", 1e6),
      readBin(file.path(default_root, "metadata", file), "raw", 1e6),
      info = file
    )
  }
  expect_identical(
    .ms_sdp_observation_normalize_typed_values(c(40, 100000, 2^60), "integer", "v"),
    integers
  )
})
