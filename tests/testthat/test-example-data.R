# `example_extdata_path()` moved to helper-example-data.R so the round-trip
# validation tests can share it.

test_that("bundled Fraser coho examples are available and sized as documented", {
  tiny_path <- example_extdata_path("nuseds-fraser-coho-sample.csv")
  fuller_path <- example_extdata_path("nuseds-fraser-coho-2023-2024.csv")
  fuller_dict_path <- example_extdata_path("nuseds-fraser-coho-2023-2024-column_dictionary.csv")
  provenance_path <- example_extdata_path("example-data-README.md")

  expect_true(file.exists(tiny_path))
  expect_true(file.exists(fuller_path))
  expect_true(file.exists(fuller_dict_path))
  expect_true(file.exists(provenance_path))

  tiny <- readr::read_csv(tiny_path, show_col_types = FALSE)
  fuller <- readr::read_csv(fuller_path, show_col_types = FALSE)
  fuller_dict <- readr::read_csv(fuller_dict_path, show_col_types = FALSE)

  expect_equal(nrow(tiny), 30)
  expect_equal(nrow(fuller), 173)
  expect_equal(range(fuller$ANALYSIS_YR, na.rm = TRUE), c(2023, 2024))
  expect_true("NATURAL_ADULT_SPAWNERS" %in% names(fuller))
  expect_setequal(fuller_dict$column_name, names(fuller))
})

test_that("bundled demos separate abundance semantics from the counting unit", {
  dict_path <- example_extdata_path("column_dictionary.csv")
  dict <- readr::read_csv(dict_path, show_col_types = FALSE)
  spawners <- dplyr::filter(
    dict,
    .data$column_name == "NATURAL_SPAWNERS_TOTAL"
  )

  expect_equal(nrow(spawners), 1L)
  expect_identical(
    spawners$unit_iri[[1]],
    "http://qudt.org/vocab/unit/INDIV"
  )
  expect_identical(spawners$unit_label[[1]], "Individual")
  expect_identical(
    spawners$property_iri[[1]],
    "https://w3id.org/smn/Abundance"
  )
  expect_false(any(grepl(
    "NumberOfOrganisms",
    as.character(dict$property_iri),
    fixed = TRUE
  )))

  fuller_dict <- readr::read_csv(
    example_extdata_path("nuseds-fraser-coho-2023-2024-column_dictionary.csv"),
    show_col_types = FALSE
  )
  adult_spawners <- dplyr::filter(
    fuller_dict,
    .data$column_name == "NATURAL_ADULT_SPAWNERS"
  )
  expect_identical(
    adult_spawners$unit_iri[[1]],
    "http://qudt.org/vocab/unit/INDIV"
  )
  expect_identical(adult_spawners$unit_label[[1]], "Individual")
  expect_identical(
    adult_spawners$property_iri[[1]],
    "https://w3id.org/smn/Abundance"
  )
})

test_that("a bundled dictionary does not call natural spawners natural-origin fish", {
  # NuSEDS natural spawners are fish that spawn in the river, whatever their
  # origin, so neither the constraint nor the description may narrow the
  # column to natural-origin fish.
  #
  # All three bundled dictionaries carry such a column: the small sample, the
  # fuller Fraser coho starter dictionary, and the reviewed dictionary of the
  # gold-standard package, which is built separately.
  spawner_columns <- c(
    "column_dictionary.csv" = "NATURAL_SPAWNERS_TOTAL",
    "nuseds-fraser-coho-2023-2024-column_dictionary.csv" = "NATURAL_ADULT_SPAWNERS",
    "nuseds-fraser-coho-2023-2024-sdp/metadata/column_dictionary.csv" = "NATURAL_ADULT_SPAWNERS"
  )

  for (dict_file in names(spawner_columns)) {
    dict <- readr::read_csv(
      example_extdata_path(dict_file),
      show_col_types = FALSE
    )
    spawners <- dplyr::filter(
      dict,
      .data$column_name == spawner_columns[[dict_file]]
    )

    expect_equal(nrow(spawners), 1L, info = dict_file)
    # The claim is only that the constraint names no origin, so a blank cell
    # passes and a correct other constraint can come later. `read_csv()` reads
    # an all-blank column as logical `NA`, for which `grepl()` returns `FALSE`,
    # not `NA`, so the blank cell needs no separate branch.
    expect_false(
      grepl("Origin", spawners$constraint_iri[[1]], fixed = TRUE),
      info = dict_file
    )
    expect_false(
      grepl(
        "natural[- ]origin",
        spawners$column_description[[1]],
        ignore.case = TRUE
      ),
      info = dict_file
    )
  }
})

test_that("infer_dictionary treats key fuller Fraser coho fields as measurement/temporal", {
  fuller_path <- example_extdata_path("nuseds-fraser-coho-2023-2024.csv")
  fraser_coho_fuller <- readr::read_csv(fuller_path, show_col_types = FALSE)

  dict <- infer_dictionary(
    fraser_coho_fuller,
    dataset_id = "fraser-coho-2023-2024",
    table_id = "escapement",
    seed_semantics = FALSE
  )

  expect_equal(dict$column_role[dict$column_name == "ANALYSIS_YR"], "temporal")
  expect_equal(dict$column_role[dict$column_name == "NATURAL_ADULT_SPAWNERS"], "measurement")
})

test_that("create_sdp works with the fuller Fraser coho example", {
  tmp <- withr::local_tempdir()

  fuller_path <- example_extdata_path("nuseds-fraser-coho-2023-2024.csv")
  fraser_coho_fuller <- readr::read_csv(fuller_path, show_col_types = FALSE)

  pkg_path <- create_sdp(
    fraser_coho_fuller,
    path = file.path(tmp, "fraser-coho-fuller"),
    dataset_id = "fraser-coho-2023-2024",
    table_id = "escapement",
    seed_semantics = FALSE,
    overwrite = TRUE
  )

  expect_true(file.exists(file.path(pkg_path, "data", "escapement.csv")))
  expect_true(file.exists(file.path(pkg_path, "metadata", "dataset.csv")))

  dataset_written <- readr::read_csv(
    file.path(pkg_path, "metadata", "dataset.csv"),
    show_col_types = FALSE
  )

  expect_equal(as.character(dataset_written$temporal_start[[1]]), "2023-09-14")
  expect_equal(as.character(dataset_written$temporal_end[[1]]), "2024-12-11")
})

test_that("Fraser coho example uses improved deterministic semantic queries for known problem fields", {
  dict_path <- example_extdata_path("nuseds-fraser-coho-2023-2024-column_dictionary.csv")
  fuller_path <- example_extdata_path("nuseds-fraser-coho-2023-2024.csv")
  dict <- dplyr::filter(
    readr::read_csv(dict_path, show_col_types = FALSE),
    .data$column_name %in% c("ESTIMATE_CLASSIFICATION", "NATURAL_ADULT_SPAWNERS")
  )
  fuller <- readr::read_csv(fuller_path, show_col_types = FALSE)
  codes <- dplyr::filter(
    infer_codes_from_resources(list(escapement = fuller), dataset_id = "fraser-coho-2023-2024"),
    .data$column_name == "ESTIMATE_CLASSIFICATION"
  )

  suggestions <- suggest_semantics(
    NULL,
    dict,
    codes = codes,
    sources = "ols",
    max_per_role = 1,
    search_fn = function(query, role, sources) {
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
  )
  semantic_suggestions <- attr(suggestions, "semantic_suggestions")

  estimate <- dplyr::filter(
    semantic_suggestions,
    .data$column_name == "ESTIMATE_CLASSIFICATION",
    .data$target_scope == "column",
    .data$target_sdp_field == "term_iri"
  )
  expect_equal(unique(estimate$search_role), "constraint")
  expect_equal(unique(estimate$search_query), "abundance data type")

  # `entity_iri` is resolved in the shipped dictionary, so `suggest_semantics()`
  # correctly declines to shortlist it: a resolved target is not a target.
  natural_entity <- dplyr::filter(
    semantic_suggestions,
    .data$column_name == "NATURAL_ADULT_SPAWNERS",
    .data$target_scope == "column",
    .data$target_sdp_field == "entity_iri"
  )
  expect_equal(nrow(natural_entity), 0L)

  # The query-derivation logic this test exists to pin only runs on an
  # *unresolved* field, so exercise it against the pre-review state a user
  # actually starts from.
  unresolved_dict <- dict
  unresolved_dict$entity_iri[
    unresolved_dict$column_name == "NATURAL_ADULT_SPAWNERS"
  ] <- NA_character_
  unresolved_suggestions <- attr(
    suggest_semantics(
      NULL,
      unresolved_dict,
      codes = codes,
      sources = "ols",
      max_per_role = 1,
      search_fn = function(query, role, sources) {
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
    ),
    "semantic_suggestions"
  )
  unresolved_entity <- dplyr::filter(
    unresolved_suggestions,
    .data$column_name == "NATURAL_ADULT_SPAWNERS",
    .data$target_scope == "column",
    .data$target_sdp_field == "entity_iri"
  )
  expect_equal(unique(unresolved_entity$search_query), "population")

  natural_constraint <- dplyr::filter(
    semantic_suggestions,
    .data$column_name == "NATURAL_ADULT_SPAWNERS",
    .data$target_scope == "column",
    .data$target_sdp_field == "constraint_iri"
  )
  expect_equal(unique(natural_constraint$search_query), "natural origin")
})
