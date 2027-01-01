test_that("infer_dictionary creates valid structure", {
  df <- data.frame(
    species = c("Coho", "Chinook"),
    count = c(100L, 200L),
    date = as.Date(c("2024-01-01", "2024-01-02")),
    is_active = c(TRUE, FALSE)
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_s3_class(dict, "tbl_df")
  expect_equal(nrow(dict), 4)
  expect_equal(ncol(dict), 16)
  expect_equal(
    names(dict),
    c(
      "dataset_id", "table_id", "column_name", "column_label", "column_description",
      "term_iri", "property_iri", "entity_iri", "constraint_iri", "statistical_modifier_iri",
      "unit_label", "unit_iri", "term_type",
      "value_type", "column_role", "required"
    )
  )

  # Check required columns exist
  required_cols <- c(
    "dataset_id", "table_id", "column_name", "column_label",
    "column_description", "column_role", "value_type", "required"
  )
  expect_true(all(required_cols %in% names(dict)))
  expect_true(all(c("property_iri", "entity_iri", "constraint_iri", "statistical_modifier_iri") %in% names(dict)))

  # Check inferred types
  expect_equal(dict$value_type[dict$column_name == "count"], "integer")
  expect_equal(dict$value_type[dict$column_name == "species"], "string")
  expect_equal(dict$value_type[dict$column_name == "date"], "date")
  expect_equal(dict$value_type[dict$column_name == "is_active"], "boolean")
})

test_that("inferred dataset metadata uses the current SDP profile version", {
  artifacts <- infer_salmon_datapackage_artifacts(
    resources = list(main = tibble::tibble(id = "A")),
    dataset_id = "test-1",
    seed_semantics = FALSE,
    seed_verbose = FALSE
  )

  expect_equal(artifacts$dataset_meta$spec_version, "sdp-0.3.3")
})

test_that("infer_dictionary marks factor columns as categorical", {
  df <- data.frame(
    run = factor(c("early", "late")),
    count = c(100L, 200L)
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "run"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "count"], "measurement")
})

test_that("infer_dictionary marks obvious identifier columns as required", {
  df <- data.frame(
    station_id = c("A", "B"),
    species = c("Coho", "Chinook")
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")
  expect_true(isTRUE(dict$required[dict$column_name == "station_id"]))
  expect_true(is.na(dict$required[dict$column_name == "species"]))
})

test_that("infer_dictionary does not mistake ID quality fields for identifiers", {
  df <- tibble::tibble(
    stock_ID_quality = c(2, 3, NA_real_),
    run_ID_quality = factor(c("high", "medium", "low")),
    quality_control_id = c("A", "B", "C"),
    score_id = c("S1", "S2", "S3"),
    sample_confidence_id = c("C1", "C2", "C3"),
    id_score_id = c("I1", "I2", "I3"),
    stock_id_quality_record_id = c("R1", "R2", "R3"),
    stock_id = c("A", "B", "C")
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "stock_ID_quality"], "attribute")
  expect_true(is.na(dict$required[dict$column_name == "stock_ID_quality"]))
  expect_equal(dict$column_role[dict$column_name == "run_ID_quality"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "quality_control_id"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "score_id"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "sample_confidence_id"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "id_score_id"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "stock_id_quality_record_id"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "stock_id"], "identifier")
})

test_that("infer_dictionary does not mark nullable identifiers as required", {
  df <- tibble::tibble(
    complete_id = c("A", "B", "C"),
    missing_id = c("A", NA_character_, "C"),
    blank_id = c("A", "", "C")
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_true(isTRUE(dict$required[dict$column_name == "complete_id"]))
  expect_true(is.na(dict$required[dict$column_name == "missing_id"]))
  expect_true(is.na(dict$required[dict$column_name == "blank_id"]))
})

test_that("inferred table primary keys are complete and unique", {
  artifacts <- infer_salmon_datapackage_artifacts(
    resources = list(
      complete = tibble::tibble(record_id = c("A", "B", "C")),
      nullable = tibble::tibble(record_id = c("A", NA_character_, "C")),
      blank = tibble::tibble(record_id = c("A", "", "C")),
      duplicated = tibble::tibble(record_id = c("A", "A", "C"))
    ),
    dataset_id = "test-1",
    seed_semantics = FALSE,
    seed_verbose = FALSE
  )

  primary_keys <- stats::setNames(
    artifacts$table_meta$primary_key,
    artifacts$table_meta$table_id
  )

  expect_equal(primary_keys[["complete"]], "record_id")
  expect_true(is.na(primary_keys[["nullable"]]))
  expect_true(is.na(primary_keys[["blank"]]))
  expect_true(is.na(primary_keys[["duplicated"]]))
})

test_that("infer_dictionary better distinguishes temporal and measurement NuSEDS-style fields", {
  df <- tibble::tibble(
    ANALYSIS_YR = c("2023", "2024"),
    NATURAL_ADULT_SPAWNERS = c(12, 15),
    POP_ID = c("A", "B")
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "ANALYSIS_YR"], "temporal")
  expect_equal(dict$column_role[dict$column_name == "NATURAL_ADULT_SPAWNERS"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "POP_ID"], "identifier")
})

test_that("infer_dictionary keeps method-like count fields out of measurement role", {
  df <- tibble::tibble(
    counting_method = c("Visual", "Electronic"),
    measurement_method = c("Direct", "Estimated"),
    cwt_1st_mark_count = c(12, 15),
    avg_weight = c(0.3, 0.5)
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  # A method column whose values enumerate is a code list, so it is categorical
  # rather than attribute (backlog #95); the point of this test is that it is
  # never measurement.
  expect_equal(dict$column_role[dict$column_name == "counting_method"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "measurement_method"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "cwt_1st_mark_count"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "avg_weight"], "measurement")
})

test_that("infer_dictionary promotes explicit sample-size and partition-size counts without reopening nearby helper fields", {
  df <- tibble::tibble(
    mr_1st_sample_size = c(12, 15),
    mr_1st_partition_size = c(20, 24),
    sample_type = c("A", "B"),
    sample_reference_number = c("REF-1", "REF-2"),
    sample_date = as.Date(c("2024-01-01", "2024-01-02"))
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "mr_1st_sample_size"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "mr_1st_partition_size"], "measurement")
  # Two repeating text values form a code list (backlog #95): categorical.
  expect_equal(dict$column_role[dict$column_name == "sample_type"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "sample_reference_number"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "sample_date"], "temporal")
})

test_that("infer_dictionary promotes paired value/unit numeric columns into measurement role", {
  df <- tibble::tibble(
    sampleSizeValue = c(2046.33, 131340.85),
    sampleSizeUnit = c("square metre", "square metre"),
    eventType = c("deployment", "deployment"),
    commentValue = c("alpha", "beta"),
    commentUnit = c("note", "note")
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "sampleSizeValue"], "measurement")
  # Both are low-cardinality text, so both are code lists (backlog #95). The
  # assertion that matters here is that neither is promoted to measurement.
  expect_equal(dict$column_role[dict$column_name == "sampleSizeUnit"], "categorical")
  expect_equal(dict$column_role[dict$column_name == "commentValue"], "categorical")
})

test_that("infer_dictionary recognizes wide numeric and percent metrics without promoting QA or reference fields", {
  # Construct the accented header as UTF-8. A backtick name containing literal
  # non-ASCII bytes is escaped by R's parser under LC_CTYPE=C, so it no longer
  # matches the string used to select the resulting dictionary row.
  discharge_name <- paste0("Discharge / D", intToUtf8(0x00e9L), "bit (cms)")
  df <- tibble::tibble(
    `Facility Reference Number` = c(1001, 1002),
    `Environmental (%/month)` = c("0.00%", "4.56%"),
    `Water Level / Niveau d'eau (m)` = c(1.2, 1.4),
    discharge = c(10.5, 11.1),
    water_temp_c__temp_eau_c = c(12.3, 12.8),
    width_middle = c(4.2, 4.5),
    depth_1_lower = c(0.5, 0.7),
    `Grade...4` = c(10, 10),
    `QA/QC...6` = c("Approved", "Approved")
  )
  names(df)[names(df) == "discharge"] <- discharge_name

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_equal(dict$column_role[dict$column_name == "Facility Reference Number"], "identifier")
  expect_equal(dict$column_role[dict$column_name == "Environmental (%/month)"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "Water Level / Niveau d'eau (m)"], "measurement")
  expect_equal(dict$column_role[dict$column_name == discharge_name], "measurement")
  expect_equal(dict$column_role[dict$column_name == "water_temp_c__temp_eau_c"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "width_middle"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "depth_1_lower"], "measurement")
  expect_equal(dict$column_role[dict$column_name == "Grade...4"], "attribute")
  # A repeating text flag is a code list (backlog #95): categorical, not measurement.
  expect_equal(dict$column_role[dict$column_name == "QA/QC...6"], "categorical")
})

test_that("infer_dictionary can seed semantic suggestions", {
  fake_suggest <- function(df, dict, sources = c("ols", "nvs"), max_per_role = 1, include_dwc = FALSE,
                           codes = NULL, table_meta = NULL, dataset_meta = NULL, ...) {
    expect_equal(unname(as.character(sources)), c("ols", "nvs", "qudt"))
    expect_false(isTRUE(attr(
      sources,
      "metasalmon_sources_omitted",
      exact = TRUE
    )))
    expect_equal(max_per_role, 1)
    expect_null(codes)
    expect_null(table_meta)
    expect_null(dataset_meta)
    attr(dict, "semantic_suggestions") <- tibble::tibble(
      column_name = c("count"),
      dictionary_role = c("variable"),
      table_id = c("table-1"),
      dataset_id = c("dataset-1"),
      target_scope = c("column"),
      target_sdp_file = c("column_dictionary.csv"),
      target_sdp_field = c("term_iri"),
      search_query = c("count"),
      column_label = c("count"),
      column_description = c(NA_character_),
      label = c("Count"),
      iri = c("https://example.org/count"),
      source = c("ols"),
      ontology = c("demo"),
      definition = c(NA_character_)
    )
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      dict <- infer_dictionary(
        data.frame(count = c(1L, 2L), species = c("Coho", "Chinook")),
        seed_semantics = TRUE,
        semantic_sources = c("ols", "nvs", "qudt"),
        seed_verbose = FALSE
      )
      sugg <- attr(dict, "semantic_suggestions")
      expect_s3_class(sugg, "tbl_df")
      expect_equal(nrow(sugg), 1)
      expect_equal(sugg$iri, "https://example.org/count")
    }
  )
})

test_that("infer_dictionary marks omitted semantic sources for role defaults", {
  captured_sources <- NULL
  fake_suggest <- function(df, dict, sources, ...) {
    captured_sources <<- sources
    attr(dict, "semantic_suggestions") <- tibble::tibble()
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_dictionary(
        data.frame(count = c(1L, 2L)),
        seed_semantics = TRUE,
        seed_verbose = FALSE
      )
    }
  )

  expect_identical(
    unname(as.character(captured_sources)),
    c("smn", "gcdfo", "ols", "nvs")
  )
  expect_true(isTRUE(attr(
    captured_sources,
    "metasalmon_sources_omitted",
    exact = TRUE
  )))
})

test_that("artifact inference preserves an explicit semantic source allowlist", {
  captured_sources <- NULL
  fake_suggest <- function(df, dict, sources, ...) {
    captured_sources <<- sources
    attr(dict, "semantic_suggestions") <- tibble::tibble()
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_salmon_datapackage_artifacts(
        resources = list(catches = data.frame(count = c(1L, 2L))),
        seed_semantics = TRUE,
        semantic_sources = "smn",
        seed_verbose = FALSE
      )
    }
  )

  expect_identical(unname(as.character(captured_sources)), "smn")
  expect_false(isTRUE(attr(
    captured_sources,
    "metasalmon_sources_omitted",
    exact = TRUE
  )))
})

test_that("dictionary entry points pass strict sources through to retrieval", {
  source_calls <- list()
  fake_find_terms <- function(query, role, sources, ...) {
    source_calls[[length(source_calls) + 1L]] <<- sources
    tibble::tibble()
  }

  with_mocked_bindings(
    find_terms = fake_find_terms,
    {
      infer_dictionary(
        data.frame(count = c(1L, 2L)),
        seed_semantics = TRUE,
        semantic_sources = "smn",
        seed_verbose = FALSE
      )
      infer_salmon_datapackage_artifacts(
        resources = list(catches = data.frame(count = c(1L, 2L))),
        seed_semantics = TRUE,
        semantic_sources = "smn",
        seed_verbose = FALSE
      )
    }
  )

  expect_true(length(source_calls) > 0L)
  expect_true(all(vapply(
    source_calls,
    identical,
    logical(1),
    y = "smn"
  )))
})

test_that("multi-table semantic seeding runs once with the widened shortlist", {
  withr::local_options(metasalmon.llm_deprecation_quiet = TRUE)
  suggestion_widths <- integer()
  fake_suggest <- function(df, dict, max_per_role, ...) {
    suggestion_widths <<- c(suggestion_widths, max_per_role)
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_dictionary(
        list(catches = data.frame(count = 1:2), sites = data.frame(site = c("A", "B"))),
        seed_semantics = TRUE,
        semantic_max_per_role = 1L,
        llm_assess = TRUE,
        llm_top_n = 4L,
        seed_verbose = FALSE
      )
    }
  )

  expect_identical(suggestion_widths, 4L)
})

test_that("infer_dictionary single-table semantic seeding preserves seed metadata attributes", {
  seed_codes <- tibble::tibble(
    dataset_id = "dataset-1",
    table_id = "table-1",
    column_name = "species",
    code_value = "Coho",
    code_label = "Coho salmon",
    code_description = "Species code",
    term_iri = NA_character_
  )
  seed_table_meta <- tibble::tibble(
    dataset_id = "dataset-1",
    table_id = "table-1",
    table_label = "Survey table",
    description = "Survey observations",
    observation_unit = "survey observation",
    observation_unit_iri = NA_character_
  )
  seed_dataset_meta <- tibble::tibble(
    dataset_id = "dataset-1",
    title = "Survey dataset",
    description = "Survey dataset description",
    keywords = NA_character_
  )
  fake_suggest <- function(df, dict, sources = c("ols", "nvs"), max_per_role = 1,
                           include_dwc = FALSE, codes = NULL, table_meta = NULL,
                           dataset_meta = NULL, ...) {
    expect_s3_class(df, "data.frame")
    expect_identical(codes, seed_codes)
    expect_identical(table_meta, seed_table_meta)
    expect_identical(dataset_meta, seed_dataset_meta)
    attr(dict, "semantic_suggestions") <- tibble::tibble()
    dict
  }

  dict <- with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_dictionary(
        data.frame(count = c(1L, 2L), species = c("Coho", "Chinook")),
        dataset_id = "dataset-1",
        table_id = "table-1",
        seed_semantics = TRUE,
        seed_verbose = FALSE,
        seed_codes = seed_codes,
        seed_table_meta = seed_table_meta,
        seed_dataset_meta = seed_dataset_meta
      )
    }
  )

  expect_identical(attr(dict, "seed_codes", exact = TRUE), seed_codes)
  expect_identical(attr(dict, "seed_table_meta", exact = TRUE), seed_table_meta)
  expect_identical(attr(dict, "seed_dataset_meta", exact = TRUE), seed_dataset_meta)
  expect_null(attr(dict, "inferred_codes", exact = TRUE))
  expect_null(attr(dict, "inferred_table_meta", exact = TRUE))
  expect_null(attr(dict, "inferred_dataset_meta", exact = TRUE))
  expect_null(attr(dict, "inferred_resources", exact = TRUE))
})

test_that("infer_dictionary falls back to deterministic suggestions when LLM assessment fails", {
  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = c(paste(role, "best"), paste(role, "alt")),
      iri = c(
        paste0("https://example.org/", role, "/best"),
        paste0("https://example.org/", role, "/alt")
      ),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      role = c(role, role),
      match_type = c("label_partial", "label_partial"),
      definition = c("Best match from retrieved shortlist", "Alternative match from retrieved shortlist"),
      score = c(0.9, 0.5)
    )
  }

  failing_request <- function(messages, config) {
    stop("HTTP 402 Payment Required.")
  }

  dict <- with_mocked_bindings(
    find_terms = fake_search,
    {
      out <- NULL
      expect_warning(
        out <- infer_dictionary(
          data.frame(count = c(1L, 2L), species = c("Coho", "Chinook")),
          dataset_id = "dataset-1",
          table_id = "table-1",
          seed_semantics = TRUE,
          semantic_sources = "smn",
          semantic_max_per_role = 2,
          seed_verbose = FALSE,
          llm_assess = TRUE,
          llm_provider = "openrouter",
          llm_model = "openai/gpt-5.4-mini",
          llm_api_key = "dummy-key",
          llm_top_n = 2,
          llm_request_fn = failing_request
        ),
        "falling back to deterministic semantic suggestions only"
      )
      out
    }
  )

  suggestions <- attr(dict, "semantic_suggestions")
  assessments <- attr(dict, "semantic_llm_assessments")

  expect_s3_class(dict, "tbl_df")
  expect_gt(nrow(suggestions), 0)
  expect_false(any(startsWith(names(suggestions), "llm_")))
  expect_true(any(suggestions$iri == "https://example.org/variable/best"))
  expect_true(all(!is.na(assessments$llm_error) & nzchar(assessments$llm_error)))
})

test_that("infer_dictionary warns once when LLM options are ignored with semantic seeding disabled", {
  resources <- list(
    catches = data.frame(count = c(1L, 2L), species = c("Coho", "Chinook")),
    sites = data.frame(site_id = c("A", "B"), temperature = c(10.1, 10.5))
  )
  failing_request <- function(messages, config) {
    stop("LLM request should not be called")
  }

  warnings <- character()
  dict <- withCallingHandlers(
    infer_dictionary(
      resources,
      seed_semantics = FALSE,
      llm_assess = TRUE,
      llm_model = "test-model",
      llm_request_fn = failing_request
    ),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )

  expect_s3_class(dict, "tbl_df")
  expect_setequal(unique(dict$table_id), c("catches", "sites"))
  expect_length(grep("seed_semantics = FALSE", warnings, fixed = TRUE), 1)
  expect_match(
    warnings[[1]],
    "Enable `seed_semantics = TRUE` to generate semantic suggestions",
    fixed = TRUE
  )
})

test_that("infer_dictionary accepts named resource lists and can seed metadata-aware suggestions", {
  resources <- list(
    catches = data.frame(
      trawl_id = c(1L, 2L),
      species = c("Coho", "Chinook"),
      count = c(10L, 20L)
    ),
    environments = data.frame(
      station = c("A", "B"),
      temperature = c(10.2, 11.4),
      sample_date = as.Date(c("2024-01-01", "2024-01-02"))
    )
  )

  fake_suggest <- function(df, dict, sources = c("smn", "gcdfo", "ols", "nvs"), max_per_role = 1,
                            include_dwc = FALSE, codes = NULL, table_meta = NULL, dataset_meta = NULL, ...) {
    expect_type(df, "list")
    expect_equal(sort(names(df)), c("catches", "environments"))
    expect_true(all(c("catches", "environments") %in% table_meta$table_id))
    expect_equal(dataset_meta$dataset_id[[1]], "dataset-1")
    expect_true("keywords" %in% names(dataset_meta))
    expect_true(all(c("table_id", "column_name", "code_value") %in% names(codes)))

    attr(dict, "semantic_suggestions") <- tibble::tibble(
      column_name = c("count"),
      dictionary_role = c("variable"),
      table_id = c("catches"),
      dataset_id = c("dataset-1"),
      target_scope = c("column"),
      target_sdp_file = c("column_dictionary.csv"),
      target_sdp_field = c("term_iri"),
      search_query = c("count"),
      column_label = c("count"),
      column_description = c(NA_character_),
      label = c("Catch count"),
      iri = c("https://example.org/count"),
      source = c("smn"),
      ontology = c("demo"),
      definition = c(NA_character_)
    )
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      dict <- infer_dictionary(
        resources,
        seed_semantics = TRUE,
        seed_verbose = FALSE
      )
      expect_s3_class(dict, "tbl_df")
      expect_equal(nrow(dict), 6)
      expect_true(all(c("catches", "environments") %in% dict$table_id))
      # sdp-0.3.0 appended protocol_iri, protocol_citation, method_iri to
      # tables.csv: 8 columns became 11.
      expect_equal(ncol(attr(dict, "inferred_table_meta")), 11)
      expect_true(all(c("species", "station") %in% attr(dict, "inferred_codes")$column_name))
      expect_true(is.data.frame(attr(dict, "inferred_dataset_meta")))
      expect_true("dataset-1" %in% attr(dict, "inferred_dataset_meta")$dataset_id)
    }
  )
})

test_that("suggest_semantics attaches empty suggestions when sources disabled", {
  dict <- tibble::tibble(
    dataset_id = "test",
    table_id = "t1",
    column_name = "value",
    column_label = "Spawner abundance",
    column_description = "Spawner abundance estimate",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  res <- suggest_semantics(NULL, dict, sources = character(0))
  expect_equal(res$column_name, dict$column_name)
  suggestions <- attr(res, "semantic_suggestions")
  expect_s3_class(suggestions, "tbl_df")
  expect_equal(nrow(suggestions), 0)
})

test_that("suggest_semantics captures suggestions with dictionary_role and column_name", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "value",
    column_label = "Spawner abundance",
    column_description = "Spawner abundance estimate",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = c("Option A", "Option B"),
      iri = c("http://example.org/a", "http://example.org/b"),
      source = c("ols", "ols"),
      ontology = c("demo", "demo"),
      role = role,
      match_type = "",
      definition = ""
    )
  }

  res <- suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)
  suggestions <- attr(res, "semantic_suggestions")
  # sdp-0.3.0: the dictionary method slot is gone, and a statistical_modifier
  # target is emitted only when the column text names an aggregation — this
  # label does not, so the five base roles remain (includes the count-like
  # unit fallback query).
  expect_equal(nrow(suggestions), 5)
  expect_equal(names(suggestions)[1:4], c("column_name", "dictionary_role", "table_id", "dataset_id"))
  expect_true(all(c("target_scope", "target_sdp_file", "target_sdp_field", "search_query") %in% names(suggestions)))
  expect_true(all(suggestions$dictionary_role %in% c("variable", "property", "entity", "unit", "constraint", "statistical_modifier")))
  expect_true(all(suggestions$column_name == "value"))
  expect_true(all(suggestions$dataset_id == "d1"))
  expect_true(all(suggestions$table_id == "t1"))
  expect_true(all(suggestions$target_scope == "column"))
  expect_true(all(suggestions$target_sdp_file == "column_dictionary.csv"))
  expect_equal(suggestions$search_query[suggestions$dictionary_role == "variable"], "spawner abundance")
  expect_equal(suggestions$search_query[suggestions$dictionary_role == "unit"], "count")
  expect_equal(suggestions$search_query[suggestions$dictionary_role == "entity"], "population")
  expect_equal(
    unique(suggestions[, c("dictionary_role", "target_sdp_field")]),
    tibble::tibble(
      dictionary_role = c("variable", "property", "entity", "unit", "constraint"),
      target_sdp_field = c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri")
    )
  )

  # An aggregation token in the column text opens the statistical_modifier
  # slot (sdp-0.3.0 measurement identity), searched with the token itself.
  agg_dict <- dict
  agg_dict$column_label <- "Mean spawner abundance"
  agg_dict$column_description <- "Mean spawner abundance estimate"
  agg_res <- suggest_semantics(NULL, agg_dict, sources = "ols", max_per_role = 1, search_fn = fake_search)
  agg_suggestions <- attr(agg_res, "semantic_suggestions")
  modifier_rows <- agg_suggestions[agg_suggestions$dictionary_role == "statistical_modifier", , drop = FALSE]
  expect_equal(nrow(modifier_rows), 1)
  expect_equal(modifier_rows$target_sdp_field, "statistical_modifier_iri")
  expect_equal(modifier_rows$search_query, "mean")

  res_dwc <- suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search, include_dwc = TRUE)
  dwc_map <- attr(res_dwc, "dwc_mappings")
  expect_true(is.data.frame(dwc_map))
})

test_that("suggest_semantics reports that suggestions are stored for review", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "value",
    column_label = "Spawner abundance",
    column_description = "Spawner abundance estimate",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = "Spawner abundance",
      iri = "https://example.org/spawner-abundance",
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_exact",
      definition = "Spawner abundance"
    )
  }

  expect_message(
    suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search),
    regexp = "Semantic suggestions stored in attr\\('semantic_suggestions'\\) for downstream review."
  )
})

test_that("suggest_semantics strips review placeholders and applies role-aware column queries", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("NATURAL_SPAWNERS_TOTAL", "POPULATION"),
    column_label = c("NATURAL_SPAWNERS_TOTAL", "Population"),
    column_description = c(
      "MISSING DESCRIPTION: define what 'NATURAL_SPAWNERS_TOTAL' means in table 'escapement'.",
      "Population identifier"
    ),
    column_role = c("measurement", "categorical"),
    value_type = c("number", "string"),
    unit_label = c(NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "unit" & call_df$query == "count"))
  expect_true(any(call_df$role == "variable" & call_df$query == "spawner abundance"))
  expect_true(any(call_df$role == "property" & call_df$query == "spawner abundance"))
  expect_true(any(call_df$role == "constraint" & call_df$query == "natural origin"))
  expect_true(any(call_df$role == "entity" & call_df$query == "population"))
})

test_that("suggest_semantics uses count-like measurement queries for adult spawner and mark-count fields", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("NATURAL_ADULT_SPAWNERS", "cwt_1st_mark_count"),
    column_label = c("NATURAL_ADULT_SPAWNERS", "cwt_1st_mark_count"),
    column_description = c("Estimated natural-origin adult spawners", "First-mark coded-wire-tag count"),
    column_role = c("measurement", "measurement"),
    value_type = c("integer", "integer"),
    unit_label = c(NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "variable" & call_df$query == "adult spawner count"))
  expect_true(any(call_df$role == "property" & call_df$query == "spawner abundance"))
  expect_true(any(call_df$role == "variable" & call_df$query == "count"))
  expect_true(any(call_df$role == "property" & call_df$query == "count"))
  expect_true(any(call_df$role == "unit" & call_df$query == "count"))
})

test_that("suggest_semantics keeps biological qualifiers in count-like variable queries", {
  dict <- tibble::tibble(
    dataset_id = rep("d1", 8),
    table_id = rep("t1", 8),
    column_name = c(
      "num_recruits",
      "total_age1_smolt",
      "total_fry_estimate",
      "total_effective_female_spawners",
      "total_female_spawners",
      "total_effective_spawners",
      "total_smolts",
      "total_fry"
    ),
    column_label = c(
      "Age-specific recruit abundance",
      "Age-1 smolt abundance",
      "Fry abundance estimate",
      "Effective female spawners",
      "Female spawners",
      "Effective spawners",
      "Total smolts",
      "Total fry"
    ),
    column_description = c(
      "Estimated number of returning mature recruits",
      "Estimated abundance of downstream-migrating smolts",
      "Estimated fry abundance for the brood cohort",
      "Estimated female spawner abundance adjusted for eggs not spawned",
      "Estimated female spawner abundance",
      "Estimated effective abundance of spawners",
      NA_character_,
      NA_character_
    ),
    column_role = rep("measurement", 8),
    value_type = rep("number", 8),
    unit_label = rep(NA_character_, 8),
    unit_iri = rep(NA_character_, 8),
    term_iri = rep(NA_character_, 8),
    property_iri = rep(NA_character_, 8),
    entity_iri = rep(NA_character_, 8),
    constraint_iri = rep(NA_character_, 8),
    statistical_modifier_iri = rep(NA_character_, 8)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "smn",
      ontology = "smn",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 1,
    search_fn = fake_search
  )

  expected_queries <- c(
    "recruit abundance",
    "smolt abundance",
    "fry abundance",
    "effective female spawner abundance",
    "spawner abundance"
  )
  searched_queries <- purrr::map_dfr(calls, tibble::as_tibble) |>
    dplyr::filter(.data$role == "variable") |>
    dplyr::pull(.data$query)
  expect_setequal(searched_queries, expected_queries)

  # How many columns ask for each query is read from the targets rather than
  # from the search log, because a query two columns share is searched once
  # (backlog #56).
  targets <- attr(res, "semantic_targets")
  variable_queries <- trimws(targets$search_query[targets$search_role == "variable"])
  expect_setequal(variable_queries, expected_queries)
  expect_equal(sum(variable_queries == "effective female spawner abundance"), 1L)
  expect_equal(sum(variable_queries == "spawner abundance"), 2L)
  expect_equal(sum(variable_queries == "smolt abundance"), 2L)
  expect_equal(sum(variable_queries == "fry abundance"), 2L)
})

test_that("suggest_semantics normalizes wide measurement headers and header units", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("Water Level / Niveau d'eau (m)", "Max Temp (°C)", "Discharge / Débit (cms)", "temperature_degree_c"),
    column_label = c("Water Level / Niveau d'eau (m)", "Max Temp (°C)", "Discharge / Débit (cms)", "temperature_degree_c"),
    column_description = c(NA_character_, NA_character_, NA_character_, NA_character_),
    column_role = c("measurement", "measurement", "measurement", "measurement"),
    value_type = c("number", "number", "number", "number"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_, NA_character_)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "variable" & call_df$query == "water level"))
  expect_true(any(call_df$role == "unit" & call_df$query == "meter"))
  expect_true(any(call_df$role == "variable" & call_df$query == "maximum temperature"))
  expect_true(any(call_df$role == "unit" & call_df$query == "degree celsius"))
  expect_true(any(call_df$role == "variable" & call_df$query == "discharge"))
  expect_true(any(call_df$role == "unit" & call_df$query == "cubic meter per second"))
})

test_that("suggest_semantics treats explicitly supplied sources as an allowlist", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "Max Temp (°C)",
    column_label = "Max Temp (°C)",
    column_description = NA_character_,
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- tibble::tibble(
      query = query,
      role = role,
      sources = list(sources)
    )
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(
    NULL,
    dict,
    sources = c("smn", "gcdfo", "ols", "nvs"),
    max_per_role = 1,
    search_fn = fake_search
  )

  call_df <- dplyr::bind_rows(calls)
  unit_sources <- call_df$sources[call_df$role == "unit"][[1]]
  variable_sources <- call_df$sources[call_df$role == "variable"][[1]]

  expect_false("qudt" %in% unit_sources)
  expect_equal(unit_sources, c("smn", "gcdfo", "ols", "nvs"))
  expect_false("qudt" %in% variable_sources)
  expect_equal(variable_sources, c("smn", "gcdfo", "ols", "nvs"))
})

test_that("suggest_semantics ignores review placeholders when building table observation-unit queries", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "escapement",
    column_name = c("population", "count"),
    column_label = c("Population", "Spawner count"),
    column_description = c("Population identifier", "Spawner count estimate"),
    column_role = c("categorical", "measurement"),
    value_type = c("string", "number"),
    unit_label = c(NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_)
  )
  table_meta <- tibble::tibble(
    dataset_id = "d1",
    table_id = "escapement",
    table_label = "Escapement",
    description = "MISSING DESCRIPTION: describe what each row in table 'escapement' represents.",
    observation_unit = "MISSING METADATA: describe the observation unit for table 'escapement'.",
    observation_unit_iri = NA_character_
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    table_meta = table_meta
  )
  suggestions <- attr(res, "semantic_suggestions")
  table_suggestions <- suggestions[suggestions$target_scope == "table", , drop = FALSE]
  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))

  expect_true(any(call_df$role == "entity" & call_df$query == "Escapement"))
  expect_false(any(grepl("MISSING METADATA|describe the observation unit", table_suggestions$search_query, ignore.case = TRUE)))
  expect_equal(unique(table_suggestions$target_query_basis), "table_label")
  expect_equal(unique(table_suggestions$target_query_context), "Escapement escapement")
})

test_that("suggest_semantics adds lighter non-measurement term suggestions for categorical and controlled attributes", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("species", "origin", "record_id", "survey_comment"),
    column_label = c("Species", "Origin", "Record ID", "Survey comment"),
    column_description = c("Observed species", "Origin code", "Internal record id", "Free-text review note"),
    column_role = c("categorical", "attribute", "identifier", "attribute"),
    value_type = c("string", "string", "string", "string"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_, NA_character_)
  )
  codes <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1"),
    column_name = c("species", "origin", "survey_comment"),
    code_value = c("CO", "NAT", "looks odd"),
    code_label = c("Coho", "Natural", "looks odd"),
    code_description = c("Coho salmon", "Natural origin", "Free-text note"),
    vocabulary_iri = c(NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_)
  )

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role, "/", gsub("\\s+", "-", tolower(query))),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )
  suggestions <- attr(res, "semantic_suggestions")

  non_measurement <- suggestions[suggestions$target_scope == "column" & suggestions$target_sdp_field == "term_iri", , drop = FALSE]
  expect_true(any(non_measurement$column_name == "species"))
  expect_true(any(non_measurement$column_name == "origin"))
  expect_false(any(non_measurement$column_name == "record_id"))
  expect_false(any(non_measurement$column_name == "survey_comment"))
})

test_that("suggest_semantics keeps long-format observation helpers review-only", {
  fake_search <- local({
    calls <- list()
    list(
      fn = function(query, role, sources) {
        calls[[length(calls) + 1]] <<- list(query = query, role = role)
        tibble::tibble(
          label = paste("candidate", role),
          iri = paste0("https://example.org/", role, "/", gsub("\\s+", "-", tolower(query))),
          source = "ols",
          ontology = "demo",
          role = role,
          match_type = "label_partial",
          definition = ""
        )
      },
      calls = function() tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
    )
  })

  fraser_dict <- tibble::tibble(
    dataset_id = c(rep("d1", 8), "d1"),
    table_id = c(rep("water_quality", 8), "water_quality"),
    column_name = c(
      "value",
      "variable_name",
      "unit_code",
      "vmv_code",
      "flag",
      "status",
      "method_detect_limit",
      "station_name",
      "sample_type"
    ),
    column_label = c(
      "value",
      "variable_name",
      "unit_code",
      "vmv_code",
      "flag",
      "status",
      "method_detect_limit",
      "station_name",
      "sample_type"
    ),
    column_description = c(
      "Observed value",
      "Reported variable name",
      "Reported unit code",
      "Variable method code",
      "Quality flag",
      "Record status",
      "Method detection limit",
      "Station name",
      "Sample type"
    ),
    column_role = c(
      "attribute",
      "attribute",
      "attribute",
      "attribute",
      "attribute",
      "attribute",
      "attribute",
      "attribute",
      "attribute"
    ),
    value_type = c("number", "string", "string", "string", "string", "string", "string", "string", "string"),
    unit_label = rep(NA_character_, 9),
    unit_iri = rep(NA_character_, 9),
    term_iri = rep(NA_character_, 9),
    property_iri = rep(NA_character_, 9),
    entity_iri = rep(NA_character_, 9),
    constraint_iri = rep(NA_character_, 9),
    statistical_modifier_iri = rep(NA_character_, 9)
  )
  fraser_codes <- tibble::tibble(
    dataset_id = rep("d1", 7),
    table_id = rep("water_quality", 7),
    column_name = c("unit_code", "vmv_code", "flag", "status", "method_detect_limit", "station_name", "sample_type"),
    code_value = c("MG/L", "97998", "U", "A", "0.2", "Fraser River at Hansard", "Routine"),
    code_label = c("Milligrams per litre", "Aluminum total", "Unchecked", "Approved", "0.2", "Fraser River at Hansard", "Routine"),
    code_description = c(
      "Reported unit code",
      "Variable code",
      "Quality flag",
      "Status code",
      "Detection limit",
      "Monitoring station name",
      "Sample type"
    ),
    vocabulary_iri = rep(NA_character_, 7),
    term_iri = rep(NA_character_, 7),
    term_type = rep(NA_character_, 7)
  )

  fraser_res <- suggest_semantics(
    NULL,
    fraser_dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search$fn,
    codes = fraser_codes
  )

  fraser_suggestions <- attr(fraser_res, "semantic_suggestions")
  fraser_helper_cols <- c("unit_code", "vmv_code", "flag", "status", "method_detect_limit", "station_name")
  fraser_column_suggestions <- fraser_suggestions[fraser_suggestions$target_scope == "column" & fraser_suggestions$target_sdp_field == "term_iri", , drop = FALSE]

  expect_false(any(fraser_column_suggestions$column_name %in% fraser_helper_cols))
  expect_true(any(fraser_column_suggestions$column_name == "sample_type"))

  stage_dict <- tibble::tibble(
    dataset_id = rep("d2", 7),
    table_id = rep("stage_archive", 7),
    column_name = c("Location ID", "Location Name", "Date/Time(UTC)", "Parameter", "Value", "Unit", "Grade"),
    column_label = c("Location ID", "Location Name", "Date/Time(UTC)", "Parameter", "Value", "Unit", "Grade"),
    column_description = c(
      "Hydrometric station identifier",
      "Hydrometric station name",
      "Observation timestamp",
      "Reported parameter label",
      "Observed value",
      "Reported unit label",
      "Hydrometric QA grade"
    ),
    column_role = c("identifier", "attribute", "temporal", "attribute", "measurement", "attribute", "attribute"),
    value_type = c("string", "string", "date", "string", "number", "string", "string"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_, "Meter", NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, "http://qudt.org/vocab/unit/M", NA_character_, NA_character_),
    term_iri = rep(NA_character_, 7),
    property_iri = rep(NA_character_, 7),
    entity_iri = rep(NA_character_, 7),
    constraint_iri = rep(NA_character_, 7),
    statistical_modifier_iri = rep(NA_character_, 7)
  )
  stage_codes <- tibble::tibble(
    dataset_id = rep("d2", 4),
    table_id = rep("stage_archive", 4),
    column_name = c("Location Name", "Parameter", "Unit", "Grade"),
    code_value = c("Bear River at Glacier Hwy (37A) Bridge", "Stage", "m", "Undefined"),
    code_label = c("Bear River at Glacier Hwy (37A) Bridge", "Stage", "Meter", "Undefined"),
    code_description = c(
      "Hydrometric station name",
      "Reported parameter label",
      "Reported unit label",
      "Hydrometric QA grade"
    ),
    vocabulary_iri = rep(NA_character_, 4),
    term_iri = rep(NA_character_, 4),
    term_type = rep(NA_character_, 4)
  )

  stage_res <- suggest_semantics(
    NULL,
    stage_dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search$fn,
    codes = stage_codes
  )

  stage_suggestions <- attr(stage_res, "semantic_suggestions")
  stage_helper_cols <- c("Location Name", "Parameter", "Unit", "Grade")
  stage_column_suggestions <- stage_suggestions[stage_suggestions$target_scope == "column" & stage_suggestions$target_sdp_field == "term_iri", , drop = FALSE]

  expect_false(any(stage_column_suggestions$column_name %in% stage_helper_cols))
  expect_true(any(stage_suggestions$column_name == "Value" & stage_suggestions$target_sdp_field == "term_iri"))

  call_df <- fake_search$calls()
  expect_false(any(call_df$query %in% c("unit code", "vmv code", "flag", "status", "method detect limit", "station name", "parameter", "unit", "grade", "location name")))
  expect_true(any(call_df$query == "sample type"))
})

test_that("suggest_semantics uses role-aware search roles for controlled attribute term suggestions", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1", "t1"),
    column_name = c("RUN_TYPE", "ESTIMATE_METHOD", "CU_NAME", "WATERSHED_CDE", "SPECIES_QUALIFIED"),
    column_label = c("RUN_TYPE", "ESTIMATE_METHOD", "CU_NAME", "WATERSHED_CDE", "SPECIES_QUALIFIED"),
    column_description = c(
      "Run timing code",
      "Estimate method code",
      "Conservation unit name",
      "Watershed code",
      "Qualified species label"
    ),
    column_role = c("attribute", "attribute", "attribute", "attribute", "attribute"),
    value_type = c("string", "string", "string", "string", "string"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_)
  )
  codes <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1", "t1"),
    column_name = c("RUN_TYPE", "ESTIMATE_METHOD", "CU_NAME", "WATERSHED_CDE", "SPECIES_QUALIFIED"),
    code_value = c("EARLY", "VIS", "FRASER COHO SOUTH", "08MH", "COHO SALMON"),
    code_label = c("Early", "Visual", "Fraser Coho South", "08MH", "Coho salmon"),
    code_description = c("Early run timing", "Visual estimate", "Conservation unit", "Watershed code", "Species label"),
    vocabulary_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_, NA_character_, NA_character_)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role, "/", gsub("\\s+", "-", tolower(query))),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )

  suggestions <- attr(res, "semantic_suggestions")
  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  column_suggestions <- suggestions[suggestions$target_scope == "column", , drop = FALSE]

  expect_true(any(call_df$role == "constraint" & call_df$query == "run context"))
  expect_true(any(call_df$role == "method" & call_df$query == "estimate method"))
  expect_true(any(call_df$role == "entity" & call_df$query == "conservation unit"))
  expect_true(any(call_df$role == "entity" & call_df$query == "watershed"))
  expect_true(any(call_df$role == "entity" & call_df$query == "species"))
  expect_true(all(column_suggestions$dictionary_role == "variable"))
  expect_true(all(column_suggestions$target_sdp_field == "term_iri"))
})

test_that("suggest_semantics keeps site and management-unit attributes on entity-style queries and rewrites catch methods", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1"),
    column_name = c("site_type", "aquaculture_management_unit", "catch_method"),
    column_label = c("Site Type", "Aquaculture Management Unit", "Catch Method"),
    column_description = c(
      "Type of sampling site",
      "Aquaculture management unit name",
      "Method used to catch the fish"
    ),
    column_role = c("attribute", "attribute", "attribute"),
    value_type = c("string", "string", "string"),
    unit_label = c(NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_)
  )
  codes <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1"),
    column_name = c("site_type", "aquaculture_management_unit", "catch_method"),
    code_value = c("OPEN", "CLAYOQUOT", "TROLL"),
    code_label = c("Open", "Clayoquot Sound", "Trolling"),
    code_description = c("Open site", "Management unit", "Fishing capture method"),
    vocabulary_iri = c(NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_)
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role, "/", gsub("\\s+", "-", tolower(query))),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "entity" & call_df$query == "site"))
  expect_true(any(call_df$role == "entity" & call_df$query == "aquaculture management unit"))
  expect_true(any(call_df$role == "method" & call_df$query == "capture method"))
})

test_that("suggest_semantics seeds location-like attribute term suggestions without low-cardinality codes", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("WATERSHED_CDE", "release_location_code", "SYSTEM_SITE", "SPECIES_QUALIFIED"),
    column_label = c("WATERSHED_CDE", "release_location_code", "SYSTEM_SITE", "SPECIES_QUALIFIED"),
    column_description = c(
      "Watershed code",
      "Release location code",
      "System site label",
      "Qualified species label"
    ),
    column_role = c("attribute", "attribute", "attribute", "attribute"),
    value_type = c("string", "string", "string", "string"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_, NA_character_)
  )
  codes <- tibble::tibble()

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role, "/", gsub("\\s+", "-", tolower(query))),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )

  suggestions <- attr(res, "semantic_suggestions")
  column_suggestions <- suggestions[suggestions$target_scope == "column" & suggestions$target_sdp_field == "term_iri", , drop = FALSE]
  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))

  expect_true(any(column_suggestions$column_name == "WATERSHED_CDE"))
  expect_true(any(column_suggestions$column_name == "release_location_code"))
  expect_true(any(column_suggestions$column_name == "SYSTEM_SITE"))
  expect_false(any(column_suggestions$column_name == "SPECIES_QUALIFIED"))
  expect_true(any(call_df$role == "entity" & call_df$query == "watershed"))
  expect_true(any(call_df$role == "entity" & call_df$query == "site"))
})

test_that("suggest_semantics uses taxon-style entity queries for species confirmation attributes", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "confirmed_atlantic_salmon",
    column_label = "Confirmed Atlantic Salmon?",
    column_description = "Boolean confirmation that the capture was Atlantic salmon.",
    column_role = "attribute",
    value_type = "boolean",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_,
    term_type = NA_character_
  )
  codes <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "confirmed_atlantic_salmon",
    code_value = c("Yes", "No"),
    code_label = c("Yes", "No"),
    code_description = NA_character_,
    term_iri = NA_character_
  )

  calls <- list()
  fake_search <- function(query, role, ...) {
    calls[[length(calls) + 1L]] <<- list(query = query, role = role)
    tibble::tibble(
      label = "Atlantic salmon",
      iri = "http://purl.obolibrary.org/obo/NCBITaxon_8030",
      source = "ols",
      ontology = "mro",
      role = role,
      match_type = "class",
      definition = "Atlantic salmon taxon."
    )
  }

  suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "entity" & call_df$query == "atlantic salmon"))
})

test_that("suggest_semantics expands waterbody-style attribute queries for auto-apply compatibility", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "WATERBODY",
    column_label = "WATERBODY",
    column_description = "Waterbody code for the river system",
    column_role = "attribute",
    value_type = "string",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_,
    term_type = NA_character_
  )
  codes <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "WATERBODY",
    code_value = c("FRASER", "THOMPSON"),
    code_label = c("Fraser River", "Thompson River"),
    code_description = NA_character_,
    term_iri = NA_character_
  )

  calls <- list()
  fake_search <- function(query, role, ...) {
    calls[[length(calls) + 1L]] <<- list(query = query, role = role)
    tibble::tibble(
      label = "water body",
      iri = "http://purl.obolibrary.org/obo/ENVO_00000063",
      source = "ols",
      ontology = "envo",
      role = role,
      match_type = "class",
      definition = "A body of water."
    )
  }

  suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes
  )

  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_true(any(call_df$role == "entity" & call_df$query == "water body"))
})

test_that("a waterbody column is searched as a place without a word such as river (hub item B-599)", {
  # Discovery writes "waterbody" as "water body" before it looks for the words
  # of a place, and it looked for "waterbody", so only another word of a place
  # in the description made the column one.
  names <- c("waterbody", "WATERBODY", "waterBody")
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = rep(c("t1", "t2"), each = 5),
    column_name = rep(c(names, "waterbody_name", "tag_colour"), 2),
    column_label = column_name,
    column_description = rep(c(NA, NA, NA, "Name of the waterbody.", "Colour of the tag."), 2),
    column_role = rep(c("categorical", "attribute"), each = 5),
    value_type = "string",
    term_iri = NA_character_
  )
  searched <- character()
  fake_search <- function(query, role, ...) {
    searched <<- c(searched, paste(role, query, sep = ": "))
    tibble::tibble()
  }

  result <- suggest_semantics(NULL, dict, search_fn = fake_search)

  targets <- attr(result, "semantic_targets")
  expect_identical(targets$column_name, rep(c(names, "waterbody_name"), 2))
  expect_identical(targets$search_role, rep("entity", 8))
  expect_identical(targets$search_query, rep("water body", 8))
  expect_identical(unique(searched), "entity: water body")
})

test_that("apply_semantic_suggestions keeps compatible non-measurement term IRIs and skips bad fits", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("origin", "AREA", "year", "count"),
    column_label = c("Origin", "Area", "Year", "Count"),
    column_description = c("Origin code", "Area code", "Analysis year", "Spawner count"),
    column_role = c("attribute", "attribute", "temporal", "measurement"),
    value_type = c("string", "string", "string", "integer"),
    unit_label = c(NA_character_, NA_character_, NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    property_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_, NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_, NA_character_, NA_character_)
  )

  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("origin", "AREA", "year", "count"),
    dictionary_role = c("variable", "variable", "variable", "variable"),
    target_scope = c("column", "column", "column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("term_iri", "term_iri", "term_iri", "term_iri"),
    search_query = c("Origin", "Area", "Year", "Spawner abundance"),
    column_label = c("Origin", "Area", "Year", "Count"),
    label = c("Origin", "In River Mortality Rate", "Year", "Spawner abundance"),
    iri = c("https://example.org/origin", "https://example.org/in-river-mortality-rate", "https://example.org/year", "https://example.org/spawner-abundance"),
    match_type = c("label_exact", "label_exact", "label_exact", "label_exact"),
    score = c(0.95, 0.95, 0.95, 0.95)
  )

  out <- apply_semantic_suggestions(dict, suggestions = suggestions, verbose = FALSE)

  expect_equal(out$term_iri[out$column_name == "origin"], "https://example.org/origin")
  expect_true(is.na(out$term_iri[out$column_name == "AREA"]) || out$term_iri[out$column_name == "AREA"] == "")
  expect_true(is.na(out$term_iri[out$column_name == "year"]) || out$term_iri[out$column_name == "year"] == "")
  expect_equal(out$term_iri[out$column_name == "count"], "https://example.org/spawner-abundance")
})

test_that("suggest_semantics skips unit guesses when measurement has no unit clue", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "temperature",
    column_label = "Temperature",
    column_description = "Water temperature measurement",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  calls <- list()
  fake_search <- function(query, role, sources) {
    calls[[length(calls) + 1]] <<- list(query = query, role = role)
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)
  call_df <- tibble::as_tibble(purrr::map_dfr(calls, tibble::as_tibble))
  expect_false(any(call_df$role == "unit"))
})

test_that("apply_semantic_suggestions fills unit_label when applying unit_iri", {
  dict <- test_count_dictionary()

  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    dictionary_role = "unit",
    iri = "http://example.org/unit/count",
    label = "count"
  )

  out <- apply_semantic_suggestions(dict, suggestions = suggestions, verbose = FALSE)
  expect_equal(out$unit_iri, "http://example.org/unit/count")
  expect_equal(out$unit_label, "count")
})

test_that("count-like unit suggestions can be applied with unit_label backfill", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "NATURAL_SPAWNERS_TOTAL",
    column_label = "NATURAL_SPAWNERS_TOTAL",
    column_description = "Total natural spawners",
    column_role = "measurement",
    value_type = "integer",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  fake_search <- function(query, role, sources) {
    if (role == "unit") {
      return(tibble::tibble(
        label = "Count",
        iri = "https://qudt.org/vocab/unit/COUNT",
        source = "qudt",
        ontology = "qudt",
        role = role,
        match_type = "label_exact",
        definition = "Count unit"
      ))
    }
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      match_type = "label_partial",
      definition = ""
    )
  }

  suggested <- suggest_semantics(NULL, dict, sources = c("qudt", "ols"), max_per_role = 1, search_fn = fake_search)
  suggestions <- attr(suggested, "semantic_suggestions")
  unit_rows <- suggestions[suggestions$dictionary_role == "unit", , drop = FALSE]
  expect_true(nrow(unit_rows) > 0)
  expect_true(all(unit_rows$search_query == "count"))

  out <- apply_semantic_suggestions(dict, suggestions = suggestions, roles = "unit", verbose = FALSE)
  expect_equal(out$unit_iri, "https://qudt.org/vocab/unit/COUNT")
  expect_equal(out$unit_label, "Count")
})

test_that("suggest_semantics supports code, table, and dataset targets", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "species_code",
    column_label = "Species code",
    column_description = "Species code used in the counts table",
    column_role = "measurement",
    value_type = "string",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )
  codes <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "species_code",
    code_value = "CO",
    code_label = "Coho",
    code_description = "Coho salmon code",
    vocabulary_iri = NA_character_,
    term_iri = NA_character_,
    term_type = NA_character_
  )
  table_meta <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    file_name = "t1.csv",
    table_label = "Main table",
    description = "Fish observations",
    observation_unit = "salmon population",
    observation_unit_iri = NA_character_,
    primary_key = "species_code"
  )
  dataset_meta <- tibble::tibble(
    dataset_id = "d1",
    title = "Fraser salmon observations",
    description = "Monitoring dataset for salmon runs",
    keywords = NA_character_
  )

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = paste("candidate", role),
      iri = paste0("https://example.org/", role),
      source = "ols",
      ontology = "demo",
      role = role,
      role_hints = role,
      match_type = "label_partial",
      definition = "",
      score = 1
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "ols",
    max_per_role = 1,
    search_fn = fake_search,
    codes = codes,
    table_meta = table_meta,
    dataset_meta = dataset_meta
  )
  suggestions <- attr(res, "semantic_suggestions")

  expect_true(all(c("target_scope", "target_sdp_file", "target_sdp_field", "target_row_key") %in% names(suggestions)))
  expect_true(all(c("column", "code", "table", "dataset") %in% unique(suggestions$target_scope)))
  expect_true(all(c("column_dictionary.csv", "codes.csv", "tables.csv", "dataset.csv") %in% unique(suggestions$target_sdp_file)))
  expect_true(any(suggestions$target_scope == "code" & suggestions$target_sdp_field == "term_iri"))
  expect_true(any(suggestions$target_scope == "table" & suggestions$target_sdp_field == "observation_unit_iri"))
  expect_true(any(suggestions$target_scope == "dataset" & suggestions$target_sdp_field == "keywords"))
})

test_that("suggest_semantics marks variable vs property collisions with destination notes", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "value",
    column_label = "Spawner abundance",
    column_description = "Spawner abundance estimate",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = "Spawner abundance",
      iri = paste0("https://example.org/", role),
      source = "smn",
      ontology = "demo",
      role = role,
      role_hints = if (role == "variable") "variable|property" else if (role == "property") "variable|property" else role,
      match_type = "label_exact",
      definition = "",
      score = 1
    )
  }

  res <- suggest_semantics(NULL, dict, sources = "smn", max_per_role = 1, search_fn = fake_search)
  suggestions <- attr(res, "semantic_suggestions")
  vp <- suggestions[suggestions$dictionary_role %in% c("variable", "property"), , drop = FALSE]

  expect_true(all(vp$role_collision))
  expect_true(all(grepl("targets", vp$role_collision_note)))
})

test_that("suggest_semantics uses role-specific hints when available", {
  queries <- list()
  fake_search <- function(query, role, sources = NULL) {
    queries <<- append(queries, list(list(query = query, role = role)))
    tibble::tibble(
      label = "x",
      iri = "y",
      source = "ols",
      ontology = "",
      role = role,
      match_type = "",
      definition = ""
    )
  }

  dict <- tibble::tibble(
    dataset_id = "d",
    table_id = "t",
    column_name = "MEAS",
    column_label = "Spawner count",
    column_description = "Spawner count estimate",
    column_role = "measurement",
    value_type = "number",
    unit_label = "fish",
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  suggest_semantics(NULL, dict, sources = "ols", max_per_role = 1, search_fn = fake_search)
  unit_queries <- purrr::map_chr(queries, "query")
  expect_true(any(unit_queries == "fish"))
})

test_that("suggest_semantics deduplicates by source plus IRI without rewriting", {
  dict <- tibble::tibble(
    dataset_id = "d",
    table_id = "t",
    column_name = "MEAS",
    column_label = "Stock",
    column_description = "Stock count",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  fake_search <- function(query, role, sources = NULL) {
    role_suffix <- if (role == "entity") "entity" else role
    tibble::tibble(
      label = c("Stock", "Stock", "Stock"),
      iri = c(
        "https://w3id.org/smn/Stock",
        "http://w3id.org/salmon/Stock",
        "https://w3id.org/smn/Stock"
      ),
      source = c("smn", "smn", "smn"),
      ontology = c(role_suffix, role_suffix, role_suffix),
      role = role,
      match_type = "label",
      definition = "",
      score = c(10, 9, 8)
    )
  }

  res <- suggest_semantics(NULL, dict, sources = "smn", max_per_role = 2, search_fn = fake_search)
  suggestions <- attr(res, "semantic_suggestions")

  # Expect duplicate rows removed but no namespace rewriting.
  entity_rows <- suggestions[suggestions$dictionary_role == "entity", , drop = FALSE]
  var_rows <- suggestions[suggestions$dictionary_role == "variable", , drop = FALSE]
  expect_equal(nrow(entity_rows), 2)
  expect_equal(nrow(var_rows), 2)
  expect_true(all(c("https://w3id.org/smn/Stock", "http://w3id.org/salmon/Stock") %in% unique(entity_rows$iri)))
  expect_true(all(c("https://w3id.org/smn/Stock", "http://w3id.org/salmon/Stock") %in% unique(var_rows$iri)))
})

test_that("apply_semantic_suggestions preserves reviewed multiple constraints", {
  dict <- test_dictionary(
    column_name = "effective_female_spawners",
    column_label = "Effective female spawners",
    column_description = "Spawner abundance qualified by spawner stage and female sex"
  )

  spawner_stage <- "https://w3id.org/smn/SpawnerStageContext"
  female_sex <- "https://example.org/constraint/FemaleSex"
  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "effective_female_spawners",
    dictionary_role = "constraint",
    target_scope = "column",
    target_sdp_file = "column_dictionary.csv",
    target_sdp_field = "constraint_iri",
    search_query = c("spawner stage", "female sex", "spawner stage", "brood year"),
    iri = c(
      spawner_stage,
      female_sex,
      spawner_stage,
      "https://example.org/constraint/BroodYear"
    ),
    decision = c("accepted", "accepted", "accepted", "rejected"),
    llm_selected = c(TRUE, TRUE, TRUE, FALSE),
    llm_confidence = c(0.98, 0.97, 0.98, 0.94)
  )

  out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    strategy = "llm",
    verbose = FALSE
  )

  expect_identical(
    out$constraint_iri[[1]],
    paste(spawner_stage, female_sex, sep = "; ")
  )

  reviewed_out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    strategy = "reviewed",
    verbose = FALSE
  )
  expect_identical(
    reviewed_out$constraint_iri[[1]],
    paste(spawner_stage, female_sex, sep = "; ")
  )

  top_out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    strategy = "top",
    verbose = FALSE
  )
  expect_identical(top_out$constraint_iri[[1]], spawner_stage)
})

test_that("apply_semantic_suggestions matches by column_name and dictionary_role", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("count_a", "count_b"),
    column_label = c("Count A", "Count B"),
    column_description = c("Spawner count A", "Spawner count B"),
    column_role = c("measurement", "measurement"),
    value_type = c("number", "number"),
    unit_label = c(NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_),
    term_iri = c(NA_character_, NA_character_),
    term_type = c(NA_character_, NA_character_),
    required = c(FALSE, FALSE),
    property_iri = c(NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_),
    constraint_iri = c(NA_character_, NA_character_),
    statistical_modifier_iri = c(NA_character_, NA_character_)
  )

  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("count_b", "count_a", "count_b", "count_a"),
    dictionary_role = c("variable", "variable", "property", "property"),
    iri = c(
      "https://example.org/variable-b",
      "https://example.org/variable-a",
      "https://example.org/property-b",
      "https://example.org/property-a"
    ),
    score = c(10, 9, 8, 7)
  )

  out <- apply_semantic_suggestions(dict, suggestions = suggestions, verbose = FALSE)

  expect_equal(out$term_iri[out$column_name == "count_a"], "https://example.org/variable-a")
  expect_equal(out$term_iri[out$column_name == "count_b"], "https://example.org/variable-b")
  expect_equal(out$property_iri[out$column_name == "count_a"], "https://example.org/property-a")
  expect_equal(out$property_iri[out$column_name == "count_b"], "https://example.org/property-b")
})

test_that("apply_semantic_suggestions fills only missing fields unless overwrite is TRUE", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    column_label = "Count",
    column_description = "Spawner count",
    column_role = "measurement",
    value_type = "number",
    unit_label = NA_character_,
    unit_iri = NA_character_,
    term_iri = "https://example.org/existing-term",
    term_type = NA_character_,
    required = FALSE,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("count", "count"),
    dictionary_role = c("variable", "property"),
    iri = c("https://example.org/new-term", "https://example.org/property"),
    score = c(10, 9)
  )

  out_safe <- apply_semantic_suggestions(dict, suggestions = suggestions, verbose = FALSE)
  expect_equal(out_safe$term_iri, "https://example.org/existing-term")
  expect_true(is.na(out_safe$term_type))
  expect_equal(out_safe$property_iri, "https://example.org/property")

  out_overwrite <- apply_semantic_suggestions(dict, suggestions = suggestions, overwrite = TRUE, verbose = FALSE)
  expect_equal(out_overwrite$term_iri, "https://example.org/new-term")
  expect_equal(out_overwrite$term_type, "skos_concept")
  expect_equal(out_overwrite$property_iri, "https://example.org/property")
})

test_that("apply_semantic_suggestions preserves an OWL class candidate type", {
  dict <- test_count_dictionary(required = FALSE)
  dict$term_iri <- "https://example.org/OldConcept"
  dict$term_type <- "skos_concept"
  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    dictionary_role = "variable",
    iri = "https://example.org/CountObservation",
    resource_kind = "Class",
    type_iris = "http://www.w3.org/2002/07/owl#Class"
  )

  out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    overwrite = TRUE,
    verbose = FALSE
  )

  expect_equal(out$term_iri, "https://example.org/CountObservation")
  expect_equal(out$term_type, "owl_class")
})

test_that("apply_semantic_suggestions tolerates missing candidate type metadata", {
  dict <- test_count_dictionary(required = FALSE)
  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    dictionary_role = "variable",
    iri = "https://example.org/CountObservation",
    resource_kind = NA_character_,
    type_iris = NA_character_
  )

  out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    verbose = FALSE
  )

  expect_equal(out$term_type, "skos_concept")
})

test_that("apply_semantic_suggestions can filter by score when available", {
  dict <- test_count_dictionary(required = FALSE)

  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("count", "count"),
    dictionary_role = c("variable", "property"),
    iri = c("https://example.org/term", "https://example.org/property"),
    score = c(0.4, 0.9)
  )

  out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    min_score = 0.5,
    verbose = FALSE
  )

  expect_true(is.na(out$term_iri))
  expect_equal(out$property_iri, "https://example.org/property")
})

test_that("apply_semantic_suggestions ignores non-column targets", {
  dict <- test_count_dictionary(required = FALSE)

  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", NA_character_),
    column_name = c("count", NA_character_),
    dictionary_role = c("variable", "entity"),
    target_scope = c("column", "dataset"),
    target_sdp_file = c("column_dictionary.csv", "dataset.csv"),
    target_sdp_field = c("term_iri", "keywords"),
    iri = c("https://example.org/term", "https://example.org/dataset-keyword")
  )

  out <- apply_semantic_suggestions(dict, suggestions = suggestions, verbose = FALSE)
  expect_equal(out$term_iri, "https://example.org/term")
})

test_that("apply_semantic_suggestions errors when min_score is requested without score", {
  dict <- test_count_dictionary(required = FALSE)

  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    dictionary_role = "variable",
    iri = "https://example.org/term"
  )

  expect_error(
    apply_semantic_suggestions(dict, suggestions = suggestions, min_score = 0.5, verbose = FALSE),
    "min_score"
  )
})

test_that("validate_dictionary passes valid dictionary", {
  df <- data.frame(x = 1:5, y = letters[1:5])
  dict <- infer_dictionary(df)
  dict <- fill_measurement_components(dict)

  # Validation passes (may produce success messages)
  expect_invisible(validate_dictionary(dict))
  # Should return the dictionary
  result <- validate_dictionary(dict)
  expect_equal(result, metasalmon:::.ms_normalize_dictionary(dict))
})

test_that("validate_dictionary catches missing columns", {
  dict <- tibble::tibble(
    dataset_id = "test",
    column_name = "x"
  )

  expect_error(
    validate_dictionary(dict),
    "missing required columns"
  )
})

test_that("validate_dictionary catches invalid value types", {
  df <- data.frame(x = 1:5)
  dict <- infer_dictionary(df)
  dict$value_type[1] <- "invalid_type"

  expect_error(
    validate_dictionary(dict),
    "Invalid.*value_type"
  )
})

test_that("validate_dictionary catches duplicate column names", {
  df <- data.frame(x = 1:5)
  dict <- infer_dictionary(df)
  dict <- dplyr::bind_rows(dict, dict)  # Duplicate

  expect_error(
    validate_dictionary(dict),
    "Duplicate column names"
  )
})

test_that("validate_dictionary warns when measurement semantic fields are missing (non-strict)", {
  df <- data.frame(count = c(10L, 20L), species = c("Coho", "Chinook"))
  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")
  dict <- dplyr::mutate(
    dict,
    term_iri = "https://example.org/term",
    property_iri = "https://example.org/property",
    entity_iri = "https://example.org/entity",
    unit_iri = "https://example.org/unit"
  )

  # Make the known measurement field incomplete in all semantic columns
  dict$term_iri[dict$column_name == "count"] <- NA_character_
  dict$property_iri[dict$column_name == "count"] <- NA_character_
  dict$entity_iri[dict$column_name == "count"] <- NA_character_
  dict$unit_iri[dict$column_name == "count"] <- NA_character_

  expect_warning(
    expect_invisible(validate_dictionary(dict)),
    "Missing semantic fields for measurement columns",
    fixed = TRUE
  )
})

test_that("validate_dictionary can require semantic fields in strict mode", {
  df <- data.frame(count = c(10L, 20L), species = c("Coho", "Chinook"))
  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")

  expect_error(
    validate_dictionary(dict, require_iris = TRUE),
    "Measurement columns require"
  )
})

test_that("apply_salmon_dictionary renames columns", {
  df <- data.frame(
    species = c("Coho", "Chinook"),
    count = c(100L, 200L)
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")
  dict$column_label[dict$column_name == "species"] <- "Species Name"
  dict$column_label[dict$column_name == "count"] <- "Total Count"
  dict <- fill_measurement_components(dict)

  validate_dictionary(dict)
  result <- apply_salmon_dictionary(df, dict)

  expect_true("Species Name" %in% names(result))
  expect_true("Total Count" %in% names(result))
  expect_false("species" %in% names(result))
  expect_false("count" %in% names(result))
})

test_that("apply_salmon_dictionary coerces types", {
  df <- data.frame(
    count = c("100", "200"),  # Character, should become integer
    value = c("1.5", "2.5")   # Character, should become number
  )

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")
  dict$value_type[dict$column_name == "count"] <- "integer"
  dict$value_type[dict$column_name == "value"] <- "number"
  dict <- fill_measurement_components(dict)

  validate_dictionary(dict)
  result <- apply_salmon_dictionary(df, dict, strict = TRUE)

  expect_type(result[[dict$column_label[dict$column_name == "count"]]], "integer")
  expect_type(result[[dict$column_label[dict$column_name == "value"]]], "double")
})

test_that("apply_salmon_dictionary applies factor levels from codes", {
  df <- data.frame(species = c("Coho", "Chinook", "Coho"))

  dict <- infer_dictionary(df, dataset_id = "test-1", table_id = "table-1")
  dict <- fill_measurement_components(dict)
  validate_dictionary(dict)

  codes <- tibble::tibble(
    dataset_id = "test-1",
    table_id = "table-1",
    column_name = "species",
    code_value = c("Coho", "Chinook"),
    code_label = c("Coho Salmon", "Chinook Salmon"),
    vocabulary_iri = NA_character_,
    term_iri = NA_character_,
    term_type = NA_character_
  )

  result <- apply_salmon_dictionary(df, dict, codes = codes)

  expect_s3_class(result[[dict$column_label[1]]], "factor")
  expect_equal(levels(result[[dict$column_label[1]]]), c("Coho Salmon", "Chinook Salmon"))
})

test_that("infer_salmon_datapackage_artifacts infers multi-table SDP artifacts", {
  resources <- list(
    catches = tibble::tibble(
      station_id = c(1L, 2L),
      species = c("Coho", "Chinook"),
      count = c(10L, 20L),
      observation_date = as.Date(c("2024-01-01", "2024-01-02"))
    ),
    stations = tibble::tibble(
      station_id = c(1L, 2L),
      lat = c(50.12, 50.34),
      lon = c(-125.5, -125.6),
      habitat = c("estu", "river")
    )
  )

  fake_suggest <- function(df, dict, sources = c("smn", "gcdfo", "ols", "nvs"), max_per_role = 1,
                           include_dwc = FALSE, codes = NULL, table_meta = NULL, dataset_meta = NULL, ...) {
    expect_type(df, "list")
    expect_equal(sort(names(df)), c("catches", "stations"))
    expect_true(all(c("catches", "stations") %in% table_meta$table_id))
    expect_true("dataset_id" %in% names(dataset_meta))
    expect_true("keywords" %in% names(dataset_meta))
    expect_true(!is.null(codes))
    expect_equal(
      unname(as.character(sources)),
      c("smn", "gcdfo", "ols", "nvs")
    )
    expect_true(isTRUE(attr(
      sources,
      "metasalmon_sources_omitted",
      exact = TRUE
    )))

    attr(dict, "semantic_suggestions") <- tibble::tibble(
      column_name = c("count", "observation_date"),
      dictionary_role = c("variable", "property"),
      table_id = c("catches", "catches"),
      dataset_id = c("dataset-1", "dataset-1"),
      target_scope = c("column", "column"),
      target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv"),
      target_sdp_field = c("term_iri", "entity_iri"),
      target_row_key = as.character(NA),
      target_label = c("count", "observation_date"),
      target_description = c(NA_character_, NA_character_),
      search_query = c("count", "observation_date"),
      column_label = c("count", "observation_date"),
      column_description = c(NA_character_, NA_character_),
      code_value = as.character(NA),
      code_label = as.character(NA),
      code_description = as.character(NA),
      label = c("Catch count", "Observation date"),
      iri = c("https://example.org/count", "https://example.org/date"),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      definition = c(NA_character_, NA_character_)
    )

    dict
  }

  artifacts <- with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_salmon_datapackage_artifacts(
        resources,
        dataset_id = "dataset-1",
        seed_semantics = TRUE,
        seed_verbose = FALSE
      )
    }
  )

  expect_type(artifacts$resources, "list")
  expect_equal(sort(names(artifacts$resources)), c("catches", "stations"))
  expect_equal(artifacts$dataset_id, "dataset-1")
  expect_s3_class(artifacts$dict, "tbl_df")
  expect_s3_class(artifacts$table_meta, "tbl_df")
  expect_true(all(c("catches", "stations") %in% artifacts$table_meta$table_id))
  expect_true(nrow(artifacts$codes) > 0)
  expect_equal(artifacts$dataset_meta$dataset_id[[1]], "dataset-1")
  expect_true(is.null(artifacts$semantic_suggestions) || is.data.frame(artifacts$semantic_suggestions))
})

test_that("apply_salmon_dictionary applies only the first table of a multi-table dictionary", {
  # `dplyr::filter(.data$table_id == table_id)` with a local named `table_id`
  # is shadowed by the data mask, so every table's rules were applied while the
  # warning claimed otherwise.
  dict <- dplyr::bind_rows(
    test_dictionary(
      dataset_id = "d1", table_id = "t1",
      column_name = "count", column_label = "Spawner count",
      column_role = "measurement", value_type = "integer"
    ),
    test_dictionary(
      dataset_id = "d1", table_id = "t2",
      column_name = "site", column_label = "Other table site",
      column_role = "identifier", value_type = "string"
    )
  )

  df <- data.frame(count = c("1", "2"), site = c("a", "b"), stringsAsFactors = FALSE)

  expect_warning(
    result <- apply_salmon_dictionary(df, dict, strict = FALSE),
    "multiple tables"
  )

  # t1's rule applied: renamed and coerced.
  expect_true("Spawner count" %in% names(result))
  expect_type(result[["Spawner count"]], "integer")
  # t2's rule NOT applied: `site` keeps its original name.
  expect_true("site" %in% names(result))
  expect_false("Other table site" %in% names(result))
})

test_that("apply_salmon_dictionary does not apply another table's codes", {
  dict <- dplyr::bind_rows(
    test_dictionary(
      dataset_id = "d1", table_id = "t1",
      column_name = "status", column_label = "status",
      column_role = "categorical", value_type = "string"
    ),
    test_dictionary(
      dataset_id = "d1", table_id = "t2",
      column_name = "status", column_label = "status",
      column_role = "categorical", value_type = "string"
    )
  )

  codes <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t2"),
    column_name = c("status", "status"),
    code_value = c("live", "spawned"),
    code_label = c("Live", "Spawned"),
    code_description = c(NA_character_, NA_character_)
  )

  df <- data.frame(status = c("live", "live"), stringsAsFactors = FALSE)

  expect_warning(
    result <- apply_salmon_dictionary(df, dict, codes = codes, strict = FALSE),
    "multiple tables"
  )

  # Only t1's code value is a level; t2's "spawned" must not leak in.
  expect_s3_class(result$status, "factor")
  expect_equal(levels(result$status), "Live")
})

test_that("infer_value_type distinguishes date from datetime", {
  expect_identical(metasalmon:::infer_value_type(as.Date("2026-01-01")), "date")
  expect_identical(
    metasalmon:::infer_value_type(as.POSIXct("2026-01-01 10:00:00", tz = "UTC")),
    "datetime"
  )
})

test_that("canonical tokens keep distinct values distinct", {
  canon <- metasalmon:::.ms_canonical_value_tokens

  # A fixed 15 significant digits collapsed these onto "0.1".
  expect_false(identical(canon(0.1, "number"), canon(0.1 + 1e-17, "number")))
  # ...while ordinary values stay readable, and 100000 never becomes 1e+05.
  expect_identical(canon(0.1, "number"), "0.1")
  expect_identical(canon(100000, "number"), "100000")

  # Whole-second formatting collapsed distinct sub-second timestamps.
  early <- as.POSIXct("2026-01-01 00:00:00.100", tz = "UTC")
  late <- as.POSIXct("2026-01-01 00:00:00.900", tz = "UTC")
  expect_false(identical(canon(early, "datetime"), canon(late, "datetime")))

  # ...and %OS6 alone still collapsed anything finer than a microsecond.
  fine_a <- as.POSIXct("1970-01-01 00:00:00.1000001", tz = "UTC")
  fine_b <- as.POSIXct("1970-01-01 00:00:00.1000004", tz = "UTC")
  expect_false(identical(canon(fine_a, "datetime"), canon(fine_b, "datetime")))

  # Every realistic timestamp keeps its readable ISO form; only the
  # finer-than-rendered case is widened.
  expect_identical(
    canon(as.POSIXct("2026-01-01 08:30:45.123456", tz = "UTC"), "datetime"),
    "2026-01-01T08:30:45.123456Z"
  )

  # Both sides of the comparison must still agree for the same instant.
  expect_identical(
    canon("2026-01-01T08:30:00Z", "datetime"),
    canon(as.POSIXct("2026-01-01 08:30:00", tz = "UTC"), "datetime")
  )
})

test_that("canonical date and datetime keys zero-pad years below 1000", {
  # `format(..., "%Y")` hands the year to the platform's strftime unless R was
  # built with `--with-internal-tzcode` -- the default on macOS, not generally
  # on Linux. glibc does not zero-pad a year below 1000 where the BSD/macOS
  # implementation does, so `as.Date("0001-01-01")` can render as "1-01-01".
  # metasalmonpy shipped exactly that defect in 0.2.0: green on every macOS run,
  # red on Linux CI only. These keys decide whether a data column validates
  # against its own `codes.csv` *and* are written into package bytes, so an
  # unpadded year would be a platform-dependent canonical key -- the same class
  # of defect the C-collation contract governs, in the same function family.
  #
  # This test is the measurement. It runs on the Linux CI runner, which is the
  # platform in question; a green run there is the evidence that R's formatter
  # pads on glibc too, and the test then stays as the regression guard.
  # *Retires when:* nothing formats a year through `%Y` into a canonical key or
  # into written bytes -- i.e. the day these keys are built from explicit
  # calendar parts, which would make the platform's strftime irrelevant.
  canon <- metasalmon:::.ms_canonical_value_tokens

  # Year 1 is the extreme case: three padding digits.
  expect_identical(canon(as.Date("0001-01-01"), "date"), "0001-01-01")
  # 100-999 needs its own case. A fix that pads only what it recognises as
  # "very small", or a check written against year 1 alone, can still drop the
  # single leading zero here.
  expect_identical(canon(as.Date("0100-02-03"), "date"), "0100-02-03")
  expect_identical(canon(as.Date("0999-12-31"), "date"), "0999-12-31")

  # POSIXct is rendered by `.ms_format_datetime_token()` with its own format
  # string, so it needs its own assertions rather than inheriting the Date ones.
  expect_identical(
    canon(as.POSIXct("0001-01-01 00:00:00", tz = "UTC"), "datetime"),
    "0001-01-01T00:00:00.000000Z"
  )
  expect_identical(
    canon(as.POSIXct("0500-06-07 08:09:10", tz = "UTC"), "datetime"),
    "0500-06-07T08:09:10.000000Z"
  )

  # The character branch parses first and renders through the same formatter, so
  # a raw `codes.csv` token must land on the byte-identical key as the parsed
  # data column it is compared against.
  expect_identical(canon("0001-01-01", "date"), canon(as.Date("0001-01-01"), "date"))
  expect_identical(canon("0100-02-03", "date"), canon(as.Date("0100-02-03"), "date"))
  expect_identical(canon("0999-12-31", "date"), canon(as.Date("0999-12-31"), "date"))
  expect_identical(
    canon("0001-01-01T00:00:00Z", "datetime"),
    canon(as.POSIXct("0001-01-01 00:00:00", tz = "UTC"), "datetime")
  )
})

test_that("numeric canonical tokens ignore the OutDec option", {
  # `format()` defaults `decimal.mark` to `getOption("OutDec")`, so under a
  # comma the canonical key became "0,10000000000000001" and the round-trip
  # check never matched -- exact values were reported as beyond precision.
  withr::local_options(OutDec = ",")

  expect_identical(.ms_canonical_value_tokens(c("0.10", "1.5"), "number"), c("0.1", "1.5"))
  expect_identical(.ms_canonical_value_tokens("100000", "integer"), "100000")
  expect_identical(.ms_shortest_round_trip(1.5), "1.5")
  expect_false(.ms_numeric_tokens_lossy("1.0000000000000002", 1.0000000000000002, TRUE))

  # The datetime key appends an exact epoch through the same formatter.
  expect_false(grepl(",", .ms_canonical_value_tokens("2020-01-01T00:00:00.5Z", "datetime"), fixed = TRUE))
})

# Hub B-583. A number is read as the double nearest to its text, and a text
# that a writer of 15, 16 or 17 significant digits makes of a number is that
# number.

test_that("a number text is read as the nearest double", {
  near <- .ms_nearest_double
  # Each value is Python's `float(text).hex()`. The comment says which reader
  # gives another double for the text (R 4.6.2, readr 2.2.0, vroom 1.7.1).
  pairs <- list(
    list("0.005754", 0x1.791819d2391d5p-8), # as.numeric()
    list("36.031086982029219", 0x1.203faa88192cbp+5), # as.numeric()
    list("3075255.0005099962", 0x1.7765b8010b629p+21), # as.numeric()
    list("465698356816442e-39", 0x1.2040d9a63ee55p-81), # both
    list("0.000000000000073464143172288", 0x1.4ada63f68d841p-44), # both
    list("36.595167000000004", 0x1.24c2e6ea85448p+5), # readr
    list("0.000000035102254482", 0x1.2d86ac868f5b3p-25), # readr
    list("0.000000000000000000000001", 0x1.357c299a88ea7p-80), # readr
    list("94458879.69341129", 0x1.6854ffec60d9cp+26), # readr
    list("0.059496567505720827", 0x1.e76558752997cp-5), # readr
    list("1e23", 0x1.52d02c7e14af6p+76),
    list("100000000000000000000000", 0x1.52d02c7e14af6p+76),
    # Halfway between two doubles: the even one.
    list("9007199254740993", 0x1p+53),
    list("9007199254740995", 0x1.0000000000002p+53),
    list("1.7976931348623157e308", 0x1.fffffffffffffp+1023),
    # One multiplication and one division, without the JSON parser.
    list("123456789012345e22", 0x1.db89cafccd3a9p+119),
    list("123456789012345e-22", 0x1.a831bd731a26p-27),
    # The smallest double, and the largest one below the normal range: readr
    # gives another double for each.
    list("5e-324", 2^-1074),
    list("2.4703282292062328e-324", 2^-1074),
    list("2.2250738585072011e-308", 4503599627370495 * 2^-1074),
    list(".5", 0.5),
    list("5.", 5),
    list(" +1e2 ", 100),
    list("-1.5E-3", -0.0015)
  )
  text <- vapply(pairs, `[[`, character(1), 1L)
  expect_no_warning(read <- near(text))
  expect_identical(read, vapply(pairs, `[[`, numeric(1), 2L))
  # In a long vector with repeats, each text has the same value.
  expect_identical(near(rep(text, 3L)), rep(read, 3L))

  # Too large is `Inf` and too small is 0, whatever the length of the
  # exponent, and without a warning.
  expect_no_warning(
    limits <- near(c(
      "1e400", "-1e400", "1e-400", "1.7976931348623159e308",
      "2.4703282292062327e-324", "1e999999999999", "-1e999999999999",
      "1e-999999999999", paste0("1e", strrep("9", 400L)), "0e999999999999",
      paste0("0.", strrep("0", 500L), "1e501"), "-0.0"
    ))
  )
  expect_identical(limits, c(Inf, -Inf, 0, Inf, 0, Inf, -Inf, 0, Inf, 0, 1, 0))

  # Every other text is no number here, also the few that readr accepts
  # ("1d5", "1e+") and the ones that only `as.numeric()` accepts.
  expect_no_warning(
    other <- near(c(
      NA, "", ".", "-", "e5", "1e", "1e+", "1d5", "1,000", "1 000", "0x10",
      "Inf", "NaN", "NA", "1.2.3", "--1", "abc"
    ))
  )
  expect_true(all(is.na(other)))
  expect_identical(near(character()), numeric())
  expect_identical(near(c(1.5, NA)), c(1.5, NA))

  # A long cell does not reach the match limit of PCRE. 12,000 digits and a
  # letter are no number, and 12,000 digits are a number too large for a
  # double.
  digits <- strrep("7", 12000L)
  expect_no_warning(long <- near(c(paste0(digits, "x"), digits)))
  expect_identical(long, c(NA, Inf))

  # No option of the session changes a value.
  withr::local_options(OutDec = ",", scipen = 999)
  expect_identical(near(text), read)
})

test_that("readr says which text is a number, and the value is the nearest double", {
  read <- .ms_read_number_text
  # readr reads the first of these as 36.595166999999996, the second as
  # 0.00000003510225448 and the third as 0.
  expect_identical(
    read(c(
      "36.595167000000004", "0.000000035102254482",
      "0.000000000000000000000001", NA, ""
    )),
    c(0x1.24c2e6ea85448p+5, 0x1.2d86ac868f5b3p-25, 0x1.357c299a88ea7p-80, NA, NA)
  )
  # What readr accepts and the plain grammar does not keeps the value that
  # readr gives. d, f, l and s as the exponent mark are the exception: "1l5"
  # and "1S5" are 100000 to readr, and no number here (hub B-592).
  expect_identical(read(c("1e+", "1.5e-")), c(1, 1.5))
  expect_identical(read(c("1l5", "1S5")), c(NA_real_, NA_real_))
  # What readr refuses stays refused, also where the grammar or `as.numeric()`
  # would read it.
  expect_true(all(is.na(read(c("Inf", "NaN", "0x10", "1,000", "1e", "abc")))))
  # readr refuses a line end after the number. The grammar ignores the space
  # around a text, and a line end is space, so by itself it reads 1.5.
  expect_identical(.ms_nearest_double("1.5\n"), 1.5)
  expect_true(is.na(read("1.5\n")))
  # A canonical key has the digits of its text. readr reads each of these as
  # the double one step below, whose keys are 94458879.69341128 and
  # 1.1538461538461535.
  expect_identical(
    .ms_canonical_value_tokens(
      c("94458879.69341129", "1.1538461538461537"),
      "number"
    ),
    c("94458879.69341129", "1.1538461538461537")
  )
  # A session locale with a decimal comma does not change the reader.
  withr::local_options(readr.default_locale = readr::locale(decimal_mark = ","))
  expect_identical(read(c("1.5", "0.005754")), c(1.5, 0x1.791819d2391d5p-8))
  # The same texts as canonical keys.
  expect_identical(
    .ms_canonical_value_tokens(c("1d5", "1.50", "1e+"), "number"),
    c("1d5", "1.5", "1")
  )
})

test_that("B-592: d, f, l or s as the exponent mark is no number", {
  # readr reads each of these eight marks: "1d5", "1l5" and "1s5" as 100000,
  # "1d400", "1f400" and "1L400" as about 1e307, and "1d-400" and "1S-400" as
  # about 1e-307. `as.numeric()` reads none of them. metasalmonpy refuses each
  # of them.
  refused <- c(
    "1d5", "1D5", "1d400", "1f400", "1F5", "1d-400", " 1.5d+2 ", "-.5f3",
    "1l5", "1L5", "1s5", "1S5", "1L400", "1l400", "1S-400", "1s-400",
    " 1.5l+2 ", "-.5S3", "1l+"
  )
  # The control: each of them is a number to readr.
  expect_false(anyNA(readr::parse_double(refused, locale = readr::locale())))
  expect_true(all(is.na(.ms_read_number_text(refused))))
  expect_true(all(is.na(.ms_read_number_text(refused, as.numeric))))
  for (value_type in c("number", "integer")) {
    for (text in refused) {
      outcome <- .ms_convert_declared_tokens(c("2", text), value_type)
      expect_identical(outcome$reason, "unparseable as that type", info = text)
      expect_identical(outcome$offenders, text, info = text)
    }
  }
  # A number with e as the mark, and a text that has one of these letters and
  # was no number before, are as they were.
  expect_identical(.ms_read_number_text(c("1e5", "1E5", "15", "1.5")), c(100000, 100000, 15, 1.5))
  expect_true(all(is.na(.ms_read_number_text(c("Inf", "inf", "1df", "d5", "0xdf", "1L", "1s", "1ls", "s5")))))
  expect_identical(.ms_read_number_text("0x1f", as.numeric), 31)
})

test_that("B-592: the last whole numbers below a power of ten are numbers", {
  lossy <- function(tokens) {
    .ms_numeric_tokens_lossy(tokens, tokens, rep(TRUE, length(tokens)))
  }
  # R holds each of these exactly. `floor(log10())` of the number is one too
  # large for the five that are whole numbers with each of their digits, and
  # those five were refused for that. The other three were accepted before,
  # and they still are.
  accepted <- c(
    "9999999999999998", "9999999999999996", "99999999999999984",
    "999999999999999868928", "-9999999999999998",
    # Accepted before: the same number with an exponent, and the two texts of
    # 1e23, the shortest text of a double just below a power of ten, which
    # rounds up.
    "9.999999999999998e15", "100000000000000000000000", "1e23"
  )
  expect_identical(lossy(accepted), rep(FALSE, length(accepted)))
  expect_identical(.ms_nearest_double("9999999999999998"), 9999999999999998)
  for (value_type in c("number", "integer")) {
    outcome <- .ms_convert_declared_tokens(accepted, value_type)
    expect_null(outcome$reason, info = value_type)
  }
  # A text that is not the text of the number that R reads from it.
  refused <- c(
    "9007199254740993", "90071992547409900", "251479239496275140",
    "0.12345678901234567", "9999999999999999", "99999999999999990",
    "999999999999999900000"
  )
  expect_identical(lossy(refused), rep(TRUE, length(refused)))
})

test_that("B-592: the key of a number is a text that reads back as that number", {
  key <- .ms_format_number_token
  # `as.numeric()` reads "0.0318914348805075" as this double, and it is the
  # double below. Python reads the text as that other double.
  expect_identical(key(0.031891434880507497), "0.031891434880507497")
  expect_false(.ms_nearest_double("0.0318914348805075") == 0.031891434880507497)
  expect_identical(
    key(c(0.1, 0.1 + 0.2, 100000, 1e-7, 1e15, 1234567890123456, -2.5, NA, NaN, Inf, -Inf, -0)),
    c(
      "0.1", "0.30000000000000004", "100000", "0.0000001", "1000000000000000",
      "1234567890123456", "-2.5", NA, NA, "Inf", "-Inf", "0"
    )
  )
  expect_identical(key(numeric()), character())
  expect_identical(key(c(100000L, NA)), c("100000", NA))
  # Each key reads back as its number, and is the text of
  # `.ms_number_tokens()`.
  withr::local_seed(592)
  numbers <- c(runif(20000), sample(1e6, 20000, TRUE) / sample(1e6, 20000, TRUE))
  keys <- key(numbers)
  expect_identical(.ms_nearest_double(keys), numbers)
  expect_identical(keys, .ms_number_tokens(numbers))
  # One call for a column gives what one call for each value gives.
  expect_identical(keys[1:200], vapply(numbers[1:200], key, character(1)))
  # From 1e16 the key is every digit of the whole number, as it always was:
  # the `packet_id` of the semantic review packet is a hash of it.
  expect_identical(
    key(c(1e16, 2^70, 1e22, 1e23, -1e23)),
    c(
      "10000000000000000", "1180591620717411303424",
      "10000000000000000000000", "99999999999999991611392",
      "-99999999999999991611392"
    )
  )
  withr::local_options(OutDec = ",", scipen = -9, digits = 3L)
  expect_identical(key(numbers), keys)
  expect_identical(key(c(1e16, 1e23, 0.5)), c("10000000000000000", "99999999999999991611392", "0.5"))
})

test_that("B-577: a number in a text column is compared by its plain text", {
  df <- data.frame(gear = c(100000, 3000000, 0.0001, 2, NA), n = 1:5)
  dict <- suppressMessages(infer_dictionary(df, dataset_id = "d", table_id = "t"))
  dict$value_type[dict$column_name == "gear"] <- "string"
  codes <- tibble::tibble(
    dataset_id = "d", table_id = "t", column_name = "gear",
    code_value = c("100000", "3000000", "0.0001", "2"),
    code_label = c("seine", "gillnet", "troll", "trap")
  )
  # `as.character()` made "1e+05", "3e+06" and "1e-04" of the first three, so
  # they found no code and became missing.
  expect_no_warning(applied <- suppressMessages(apply_salmon_dictionary(df, dict, codes)))
  expect_identical(
    as.character(applied$gear),
    c("seine", "gillnet", "troll", "trap", NA)
  )
  # With no code list the column is the text that R has for each number, as
  # it always was. Only the comparison with a code is by the plain text.
  expect_identical(
    suppressMessages(apply_salmon_dictionary(df, dict))$gear,
    c("1e+05", "3e+06", "1e-04", "2", NA)
  )
  # A `code_value` column of numbers is compared by the same text.
  codes$code_value <- c(100000, 3000000, 0.0001, 2)
  expect_no_warning(applied <- suppressMessages(apply_salmon_dictionary(df, dict, codes)))
  expect_identical(
    as.character(applied$gear),
    c("seine", "gillnet", "troll", "trap", NA)
  )
  # A code that is written another way in the code list is still reported and
  # missing, and the message has the plain text.
  codes$code_value <- c("1e5", "3000000", "0.0001", "2")
  warned <- NULL
  applied <- withCallingHandlers(
    suppressMessages(apply_salmon_dictionary(df, dict, codes)),
    warning = function(w) {
      warned <<- cli::ansi_strip(conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_match(warned, "1 value not in its code list")
  expect_match(warned, "\"100000\"", fixed = TRUE)
  expect_no_match(warned, "e+05", fixed = TRUE)
  expect_identical(as.character(applied$gear), c(NA, "gillnet", "troll", "trap", NA))

  # The fallback "keeping as character" has the text of R too, as it always
  # had. 1e10 is too large for an integer.
  dict$value_type[dict$column_name == "gear"] <- "integer"
  kept <- suppressWarnings(suppressMessages(apply_salmon_dictionary(
    data.frame(gear = c(1e10, 100000), n = 1:2), dict, strict = FALSE
  )))
  expect_identical(kept$gear, c("1e+10", "1e+05"))

  # The validation of a package in memory compares the same text.
  canon <- .ms_canonical_value_tokens
  expect_identical(
    canon(c(100000, 3000000, 0.0001, 1.4748, 1e15, NA), "string"),
    c("100000", "3000000", "0.0001", "1.4748", "1000000000000000", NA)
  )
  expect_identical(canon(c(100000L, NA), "string"), c("100000", NA))
  expect_identical(canon(c("1e+05", " a "), "string"), c("1e+05", "a"))
  withr::local_options(OutDec = ",", scipen = -9)
  expect_identical(canon(c(100000, 0.5), "string"), c("100000", "0.5"))
})

test_that("B-577: the text that R has for a number finds a code_value of numbers", {
  # The column `gear` of one table, with a code list for it.
  labelled <- function(data, code_value, value_type = "string") {
    df <- data.frame(gear = data)
    dict <- suppressMessages(infer_dictionary(df, dataset_id = "d", table_id = "t"))
    dict$value_type[dict$column_name == "gear"] <- value_type
    codes <- tibble::tibble(
      dataset_id = "d", table_id = "t", column_name = "gear",
      code_value = code_value, code_label = paste("code", seq_along(code_value))
    )
    suppressMessages(apply_salmon_dictionary(df, dict, codes))$gear
  }
  numbers <- c(1, 100000, 0.0001, 1e15, 123456.7)
  labels <- paste("code", 1:5)
  # Text as `as.character()` makes it of the numbers: "1e+05", "1e-04" and
  # "1e+15". `factor()` compared it with the same text of the codes, so each
  # value had its label. With only the plain text for a code they were
  # missing.
  expect_identical(as.character(numbers), c("1", "1e+05", "1e-04", "1e+15", "123456.7"))
  expect_no_warning(applied <- labelled(as.character(numbers), numbers))
  expect_identical(as.character(applied), labels)
  # One level for each code.
  expect_identical(levels(applied), labels)
  # A factor of the numbers has that text as its levels, with a type and with
  # none.
  for (value_type in c("string", NA)) {
    expect_no_warning(applied <- labelled(factor(numbers[1:3]), numbers[1:3], value_type))
    expect_identical(as.character(applied), labels[1:3])
    expect_identical(levels(applied), labels[1:3])
  }
  # The text of R has 15 digits: "0.3" and "0.333333333333333" are the codes
  # 0.1 + 0.2 and 1/3, whose plain texts have 17 and 16 digits.
  thirds <- c(0.1 + 0.2, 1 / 3)
  expect_identical(as.character(thirds), c("0.3", "0.333333333333333"))
  expect_no_warning(applied <- labelled(as.character(thirds), thirds))
  expect_identical(as.character(applied), labels[1:2])
  # The numbers themselves in a text column, and a number that had the label
  # of a code because R has one text for the two.
  expect_no_warning(applied <- labelled(thirds, thirds))
  expect_identical(as.character(applied), labels[1:2])
  expect_no_warning(applied <- labelled(c(0.1 + 0.2, 0.3), 0.3))
  expect_identical(as.character(applied), labels[c(1, 1)])
  # The plain text is the first spelling: each of two codes with one text in R
  # is found by its own plain text.
  expect_no_warning(applied <- labelled(c(0.3, 0.1 + 0.2, NA), c(0.1 + 0.2, 0.3)))
  expect_identical(as.character(applied), c(labels[2:1], NA))
  # The plain text of a code that is a number finds it too.
  expect_no_warning(
    applied <- labelled(c("1", "100000", "0.0001", "1000000000000000", "123456.7"), numbers)
  )
  expect_identical(as.character(applied), labels)

  # Text in the data is the code that has the same text: "1e+05" is not the
  # code "100000".
  expect_warning(
    applied <- labelled(c("1e+05", "100000", "7"), c("100000", "7")),
    "1 value not in its code list"
  )
  expect_identical(as.character(applied), c(NA, labels[1:2]))
  # A number in the data has two spellings for a code list of text too: its
  # plain text, and then the text that R has for it. A code list in memory can
  # have that text, and the value had its label: "1e+05", "1e-04", "1e+15" and
  # the 15 digits "0.3" are the numbers 100000, 0.0001, 1e15 and 0.1 + 0.2.
  expect_no_warning(
    applied <- labelled(c(100000, 0.1 + 0.2, 7), c("1e+05", "0.3", "7"))
  )
  expect_identical(as.character(applied), labels[1:3])
  expect_no_warning(applied <- labelled(c(numbers, NA), as.character(numbers)))
  expect_identical(as.character(applied), c(labels, NA))
  expect_identical(levels(applied), labels)
  # A `code_value` that is a factor of the numbers has that text too.
  expect_identical(as.character(factor(numbers[1:3])), c("1", "1e+05", "1e-04"))
  expect_no_warning(applied <- labelled(numbers[1:3], factor(numbers[1:3])))
  expect_identical(as.character(applied), labels[1:3])
  # The plain text is the first spelling: 0.3 is the code "0.3", and 0.1 + 0.2
  # is the code "0.30000000000000004" where the list has it, and "0.3" where
  # it does not.
  expect_no_warning(
    applied <- labelled(c(0.1 + 0.2, 0.3), c("0.3", "0.30000000000000004"))
  )
  expect_identical(as.character(applied), labels[2:1])
  # "1e5" is the text of no number in R, so such a code is still reported and
  # missing.
  expect_warning(
    applied <- labelled(c(100000, 7), c("1e5", "7")),
    "1 value not in its code list"
  )
  expect_identical(as.character(applied), c(NA, labels[2]))
  # An ordered factor stays ordered.
  applied <- labelled(factor(c("b", "a"), levels = c("a", "b"), ordered = TRUE), c("a", "b"), NA)
  expect_true(is.ordered(applied))
  expect_identical(as.character(applied), labels[2:1])
  expect_false(is.ordered(labelled(factor(c("b", "a")), c("a", "b"), NA)))
  # The names of a column stay, as `factor()` keeps them. A column with no
  # type is not converted, so it has its names here; a data frame takes the
  # names of a column away, and a tibble does not.
  named <- function(data, code_value) {
    dict <- tibble::tibble(
      dataset_id = "d", table_id = "t", column_name = "gear", column_label = "gear",
      column_description = "Gear", column_role = "categorical",
      value_type = NA_character_, required = FALSE
    )
    codes <- tibble::tibble(
      dataset_id = "d", table_id = "t", column_name = "gear",
      code_value = code_value, code_label = paste("code", seq_along(code_value))
    )
    suppressMessages(apply_salmon_dictionary(tibble::tibble(gear = data), dict, codes))$gear
  }
  applied <- named(c(x = "b", y = "a"), c("a", "b"))
  expect_identical(names(applied), c("x", "y"))
  expect_identical(as.character(applied), labels[2:1])
  expect_identical(names(named(factor(c(x = "b", y = "a")), c("a", "b"))), c("x", "y"))
  expect_identical(names(named(c(x = "1", y = "1e+05"), c(1, 100000))), c("x", "y"))

  # R has another text for each number under these options ("1e+00" for 1),
  # for the data and for the code.
  withr::local_options(scipen = -9, OutDec = ",")
  expect_identical(as.character(numbers[c(1, 5)]), c("1e+00", "1,234567e+05"))
  expect_no_warning(applied <- labelled(as.character(numbers), numbers))
  expect_identical(as.character(applied), labels)
  expect_no_warning(applied <- labelled(numbers, numbers))
  expect_identical(as.character(applied), labels)
})

test_that("B-577: what is no number, or no text column, is compared as it was", {
  canon <- .ms_canonical_value_tokens
  # `NaN` has no plain text. In a text column its key is the text "NaN", as it
  # was, and not a missing value.
  expect_identical(canon(c(1, NaN, NA), "string"), c("1", "NaN", NA))
  expect_identical(canon(c(100000, NaN, Inf, -Inf, NA), "string"), c("100000", "NaN", "Inf", "-Inf", NA))
  # Under a number type, a column that is no plain number keeps the key that
  # `format()` gives each of its values: a logical is "TRUE", and not "1".
  expect_identical(canon(c(TRUE, FALSE, NA), "number"), c("TRUE", "FALSE", NA))
  expect_identical(canon(c(TRUE, FALSE, NA), "integer"), c("TRUE", "FALSE", NA))

  # The column `gear` of one table with a code list, and each warning.
  applied <- function(data, code_value, value_type, strict = TRUE) {
    df <- tibble::tibble(gear = data)
    dict <- tibble::tibble(
      dataset_id = "d", table_id = "t", column_name = "gear", column_label = "gear",
      column_description = "Gear", column_role = "categorical",
      value_type = value_type, required = FALSE
    )
    codes <- tibble::tibble(
      dataset_id = "d", table_id = "t", column_name = "gear",
      code_value = code_value, code_label = paste("code", seq_along(code_value))
    )
    warned <- character()
    gear <- withCallingHandlers(
      suppressMessages(apply_salmon_dictionary(df, dict, codes, strict = strict))$gear,
      warning = function(w) {
        # cli breaks a long line, so the spaces are made one.
        warned <<- c(warned, gsub("\\s+", " ", cli::ansi_strip(conditionMessage(w))))
        invokeRestart("muffleWarning")
      }
    )
    list(gear = as.character(gear), warned = warned)
  }
  # `NaN` in a text column of numbers is reported by the text "NaN", and is
  # missing. The missing value is not reported.
  result <- applied(c(1, NaN, NA), c("1", "2"), "string")
  expect_identical(result$gear, c("code 1", NA, NA))
  expect_length(result$warned, 1L)
  expect_match(result$warned, "1 value not in its code list", fixed = TRUE)
  expect_match(result$warned, "\"NaN\"", fixed = TRUE)
  # Only a text column is compared by the plain text. 1e10 is too large for
  # an integer, so with `strict = FALSE` the column stays the text of R,
  # "1e+10" and "1e+05". That text is compared with the codes, as it was:
  # the two values are reported by it, and are missing.
  result <- applied(c(1e10, 100000), c("10000000000", "100000"), "integer", strict = FALSE)
  expect_identical(result$gear, c(NA_character_, NA_character_))
  expect_length(result$warned, 2L)
  expect_match(result$warned[1], "keeping as character", fixed = TRUE)
  expect_match(result$warned[2], "2 values not in its code list", fixed = TRUE)
  expect_match(result$warned[2], "\"1e+10\" and \"1e+05\"", fixed = TRUE)
  # The codes in the text of R are the codes of those two values.
  result <- applied(c(1e10, 100000), c("1e+10", "1e+05"), "integer", strict = FALSE)
  expect_identical(result$gear, c("code 1", "code 2"))
  expect_length(result$warned, 1L)

  skip_if_not_installed("bit64")
  # 9007199254740993 is 2^53 + 1, which no double holds, so as a double it is
  # the number below. Only the method of bit64 knows the digits of an
  # `integer64`: the two numbers stay two keys.
  tags <- bit64::as.integer64(c("9007199254740993", "9007199254740992"))
  expect_identical(canon(tags, "integer"), c("9007199254740993", "9007199254740992"))
  expect_identical(canon(tags, "number"), c("9007199254740993", "9007199254740992"))
})

test_that("a number written with 15, 16 or 17 digits is that number", {
  lossy <- function(tokens) {
    .ms_numeric_tokens_lossy(tokens, tokens, rep(TRUE, length(tokens)))
  }
  # What a writer of 17 or of 16 significant digits makes of 1.4748, 427.7988,
  # 0.1, 9.95, 1e23 and the others. These were refused.
  written <- c(
    "1.4748000000000001", "427.79880000000003", "0.10000000000000001",
    "9.949999999999999", "36.595167000000004", "1.2345678901234568e+20",
    "2.5147923949627514e17", "-1.4748000000000001", "+1.4748000000000001",
    " 1.4748000000000001 ", "1.47480000000000010", "14748000000000001e-16",
    "9.9999999999999992e22", "9.999999999999999e22",
    # With an exponent, the 15 digits of a number from 2^53 too.
    "9.00719925474099e16", "1.00000000000000e+23",
    # The 15 digits again, where the 16 digits of the double do not end in a
    # zero: they are 9.547062776499849.
    "9.54706277649985e+18",
    # 14 digits. A writer of 15 or 16 digits ends them with zeros, which are
    # no digits of the number.
    "1.9262930388012e+18"
  )
  # The shortest text of a number, and every digit of a whole number where R
  # writes it that way. These were accepted and still are.
  shortest <- c(
    "1e23", "100000000000000000000000", "62041335250251000000000",
    "90071992547409904", "0.12345678901234568", "0.30000000000000004",
    "1234567890123456", "9007199254740992", "1e-290", "1e290"
  )
  refused <- c(
    # Not a text of the double that it is read as.
    "9007199254740993", "0.12345678901234567", "1234567890123456.7",
    "1.4748000000000002", "1.00000000000000022",
    # A whole number from 2^53 without an exponent can be a tag number, so it
    # has to be the one text that R writes for it. 251479239496275140 is the
    # 17 digits of the double 251479239496275136.
    "90071992547409900", "251479239496275140", "123456789012345680000",
    "99999999999999991611392",
    # Overflow, underflow and the band of exponents.
    "1e400", "1e-400", "9e308", "1e308", "1.5e-295", "1e-300",
    # readr reads these, and they are no plain number.
    "1234567890123456e+", "1234567890123456d2"
  )
  verdicts <- function() {
    expect_no_warning(
      result <- list(lossy(written), lossy(shortest), lossy(refused))
    )
    result
  }
  default <- verdicts()
  expect_identical(default[[1]], rep(FALSE, length(written)))
  expect_identical(default[[2]], rep(FALSE, length(shortest)))
  expect_identical(default[[3]], rep(TRUE, length(refused)))
  # No option of the session changes a verdict. `scipen` moved the text that R
  # writes for a whole number from 2^53, so it changed 90071992547409900.
  for (options in list(
    list(scipen = 999), list(scipen = -9), list(OutDec = ","),
    list(scipen = 999, OutDec = ",", digits = 3L)
  )) {
    withr::with_options(
      options,
      expect_identical(verdicts(), default, info = names(options))
    )
  }
  # The number that the text was read as can be given instead of the text.
  expect_false(.ms_numeric_tokens_lossy("1.4748000000000001", 1.4748, TRUE))
  expect_true(.ms_numeric_tokens_lossy("1.4748000000000002", 1.4748, TRUE))
})

test_that("the shortest text of a number does not follow the session", {
  values <- c(1.5, 0.1 + 0.2, 1e23, 90071992547409904, 100000, NA, Inf, -2.5e-7)
  shortest <- .ms_shortest_round_trip(values)
  expect_identical(
    shortest,
    c(
      "1.5", "0.30000000000000004", "1e+23", "90071992547409904", "1e+05", NA,
      "Inf", "-2.5e-07"
    )
  )
  withr::local_options(scipen = 999, OutDec = ",")
  expect_identical(.ms_shortest_round_trip(values), shortest)
  expect_identical(.ms_shortest_round_trip(numeric()), character())
})
