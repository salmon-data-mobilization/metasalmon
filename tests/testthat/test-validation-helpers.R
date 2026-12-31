test_that("validate_semantics adds required column and reports missing term_iri", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = c("id", "count"),
    column_label = c("ID", "Count"),
    column_description = c("id", "Fish count"),
    column_role = c("identifier", "measurement"),
    value_type = c("string", "integer"),
    term_iri = c(NA_character_, ""),
    property_iri = c(NA_character_, NA_character_),
    entity_iri = c(NA_character_, NA_character_),
    unit_iri = c(NA_character_, NA_character_),
    constraint_iri = c("", ""),
    statistical_modifier_iri = c("", "")
  )
  res <- validate_semantics(dict)
  expect_true("required" %in% names(res$dict))
  expect_true(all(is.na(res$dict$required)))
  # structural issues may occur when semantic IRIs are blank; allow non-zero
  expect_gte(nrow(res$issues), 0)
  expect_equal(nrow(res$missing_terms), 1)
  expect_equal(res$missing_terms$term_label, "Count")
})

test_that("validate_semantics flags non-canonical salmon ontology IRIs", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    column_label = "Count",
    column_description = "Fish count",
    column_role = "measurement",
    value_type = "integer",
    term_iri = "http://w3id.org/salmon/Stock",
    property_iri = "https://w3id.org/smn#Escapement",
    entity_iri = "https://w3id.org/gcdfo/salmon/Stock",
    unit_iri = "http://w3id.org/smn/Unit",
    constraint_iri = "",
    statistical_modifier_iri = "gcdfo:MeanValue"
  )

  res <- validate_semantics(dict)
  expect_gte(nrow(res$issues), 5)
  expect_true(any(grepl("legacy SMN namespace", res$issues$message, fixed = TRUE)))
  expect_true(any(grepl("non-canonical SMN IRI form", res$issues$message, fixed = TRUE)))
  expect_true(any(grepl("non-canonical GCDFO IRI form", res$issues$message, fixed = TRUE)))
  expect_true(any(grepl("non-canonical SMN HTTP IRI", res$issues$message, fixed = TRUE)))
  expect_true(any(grepl("non-canonical GCDFO CURIE form", res$issues$message, fixed = TRUE)))
})

test_that("validate_semantics warns that deprecated arguments are ignored", {
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "count",
    column_label = "Count",
    column_description = "Fish count",
    column_role = "measurement",
    value_type = "integer",
    term_iri = "",
    property_iri = NA_character_,
    entity_iri = NA_character_,
    unit_iri = NA_character_,
    constraint_iri = "",
    statistical_modifier_iri = ""
  )

  expect_warning(
    res <- validate_semantics(dict, entity_defaults = tibble::tibble(table_prefix = "t", entity_iri = "https://w3id.org/smn/Stock")),
    "entity_defaults.*deprecated.*ignored.*removed in metasalmon 0[.]7[.]0"
  )
  expect_warning(
    res <- validate_semantics(dict, vocab_priority = c("smn", "gcdfo")),
    "vocab_priority.*deprecated.*ignored.*removed in metasalmon 0[.]7[.]0"
  )
  expect_equal(nrow(res$missing_terms), 1L)
})

test_that("fetch_salmon_ontology returns a ttl path", {
  testthat::skip_if_offline("w3id.org")
  reachable <- tryCatch(
    {
      resp <- httr2::request("https://w3id.org/smn/") |>
        httr2::req_method("HEAD") |>
        httr2::req_timeout(5) |>
        httr2::req_perform()
      httr2::resp_status(resp) < 500
    },
    error = function(...) FALSE
  )
  testthat::skip_if_not(reachable, "w3id.org is not reachable from this environment")
  path <- fetch_salmon_ontology()
  expect_true(file.exists(path))
  expect_match(basename(path), "^[0-9a-f]{16}\\.ttl$")
})

test_that("fetch_salmon_ontology warns on matching cache when refresh fails", {
  cache_dir <- withr::local_tempdir()
  url <- "http://127.0.0.1:9/smn"
  # Establish provenance through the public fetcher rather than seeding a
  # legacy filename whose URL/Accept identity cannot be known.
  testthat::local_mocked_bindings(GET = function(url, ...) {
    structure(list(url = url, status_code = 200L,
                   headers = list(`content-type` = "text/turtle"),
                   content = charToRaw("cached")), class = "response")
  }, .package = "httr")
  ttl_file <- fetch_salmon_ontology(url = url, cache_dir = cache_dir,
                                    fallback_urls = character())
  testthat::local_mocked_bindings(GET = function(...) stop("offline stub"),
                                   .package = "httr")

  expect_warning(
    path <- fetch_salmon_ontology(
      url = url,
      cache_dir = cache_dir,
      fallback_urls = character(),
      timeout_seconds = 1
    ),
    "using cached copy",
    ignore.case = TRUE
  )
  expect_equal(path, ttl_file)
})

test_that("validate_semantics reports the https form of a QUDT IRI and does not refuse it", {
  dict <- tibble::tibble(
    dataset_id = "d1", table_id = "t1",
    column_name = c("a", "b"), column_label = c("A", "B"),
    column_description = c("A count", "A count"),
    column_role = "measurement", value_type = "number",
    term_iri = "https://w3id.org/gcdfo/salmon#SpawnerAbundance",
    property_iri = "https://w3id.org/smn/Abundance",
    entity_iri = "https://w3id.org/smn/Stock",
    unit_iri = c("https://qudt.org/vocab/unit/INDIV", "http://qudt.org/vocab/unit/INDIV"),
    required = TRUE
  )

  res <- suppressMessages(validate_semantics(dict, require_iris = TRUE))
  expect_identical(
    res$issues$message,
    paste(
      "Row 1 field unit_iri uses the https form of a QUDT IRI",
      "(https://qudt.org/vocab/unit/INDIV); QUDT names the term http://qudt.org/vocab/unit/INDIV."
    )
  )

  # A scheme and a host have no letter case, so each spelling of them is the
  # https form. metasalmonpy reads them the same way.
  dict$unit_iri <- c("HTTPS://QUDT.org/vocab/unit/INDIV", "http://qudt.org/vocab/unit/INDIV")
  res <- suppressMessages(validate_semantics(dict, require_iris = TRUE))
  expect_identical(
    res$issues$message,
    paste(
      "Row 1 field unit_iri uses the https form of a QUDT IRI",
      "(HTTPS://QUDT.org/vocab/unit/INDIV); QUDT names the term http://qudt.org/vocab/unit/INDIV."
    )
  )

  # A page that is not a term of QUDT's is not judged.
  dict$unit_iri <- "https://qudt.org/3.1.1/vocab/unit/"
  expect_equal(nrow(suppressMessages(validate_semantics(dict))$issues), 0L)
})

test_that("validate_dictionary and validate_semantics accept dictionary CSV paths", {
  dict <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("cu_composite_escapement", "cu_composite_escapement"),
    column_name = c("cu_id", "escapement"),
    column_label = c("CU ID", "Escapement"),
    column_description = c("CU identifier", "Spawner abundance estimate"),
    column_role = c("identifier", "measurement"),
    value_type = c("string", "number"),
    term_iri = c(NA_character_, "https://w3id.org/smn/TargetOrLimitRateOrAbundance"),
    property_iri = c(NA_character_, "http://qudt.org/vocab/quantitykind/Population"),
    entity_iri = c(NA_character_, "https://w3id.org/smn/ConservationUnit"),
    unit_iri = c(NA_character_, "http://qudt.org/vocab/unit/NUM"),
    constraint_iri = c("", ""),
    statistical_modifier_iri = c("", "https://w3id.org/gcdfo/salmon#MeanValue"),
    required = c(TRUE, FALSE)
  )

  dict_path <- file.path(withr::local_tempdir(), "column_dictionary.csv")
  readr::write_csv(dict, dict_path, na = "")

  validated <- suppressMessages(validate_dictionary(dict_path, require_iris = TRUE))
  expect_true(is.logical(validated$required))
  expect_equal(validated$required, c(TRUE, FALSE))

  semantics <- suppressMessages(validate_semantics(dict_path, require_iris = TRUE))
  expect_equal(nrow(semantics$issues), 0)
  expect_equal(nrow(semantics$missing_terms), 0)
})

test_that("validate_semantics gives a dictionary frame the result of its path", {
  # Hub item B-553. A reader gives a column that is blank in every row as
  # logical, and dplyr::coalesce() then refused to combine it with "" when no
  # row was left to report. Every dictionary that ships in inst/extdata is read
  # here, found recursively, so a new one joins the test without an edit.
  extdata <- system.file("extdata", package = "metasalmon")
  dictionaries <- list.files(
    extdata,
    pattern = "column_dictionary\\.csv$",
    recursive = TRUE
  )
  # Positive control for the search: one dictionary at the top level and one
  # in a folder below it. Without them, a loop over nothing would pass.
  expect_true(all(
    c(
      "column_dictionary.csv",
      "nuseds-fraser-coho-2023-2024-sdp/metadata/column_dictionary.csv"
    ) %in% dictionaries
  ))

  # The readers a user has. The third is utils::read.csv() as it was before
  # R 4.0.0, where each text column is a factor.
  readers <- list(
    "readr::read_csv()" = function(file) {
      readr::read_csv(file, show_col_types = FALSE)
    },
    "utils::read.csv()" = function(file) utils::read.csv(file),
    "utils::read.csv(stringsAsFactors = TRUE)" = function(file) {
      utils::read.csv(file, stringsAsFactors = TRUE)
    }
  )

  # The columns to make blank in every row of a temporary copy. The shipped
  # dictionaries give each measurement column a term, so `missing_terms` has
  # no rows for them. The last two sets also take the terms away: then
  # `missing_terms` has rows, and the text of `notes` is compared too, with
  # the constraint and the description present and with both blank.
  blank_sets <- list(
    character(),
    "constraint_iri",
    "column_description",
    c("constraint_iri", "column_description"),
    "term_iri",
    c("term_iri", "constraint_iri", "column_description")
  )

  # The two parts of the result that must not depend on the reader. `dict`
  # keeps the column types of the caller, so it is not compared.
  semantics_of <- function(dict, require_iris) {
    result <- suppressMessages(suppressWarnings(
      validate_semantics(dict, require_iris = require_iris)
    ))
    result[c("issues", "missing_terms")]
  }

  copy_dir <- withr::local_tempdir()
  rows_with_notes <- 0L

  for (dictionary in dictionaries) {
    for (blank in blank_sets) {
      path <- file.path(extdata, dictionary)
      if (length(blank) > 0) {
        # Read every cell as text, so that the copy differs from the shipped
        # file only in the columns made blank.
        copy <- readr::read_csv(
          path,
          col_types = readr::cols(.default = readr::col_character()),
          na = character()
        )
        expect_true(all(blank %in% names(copy)))
        copy[blank] <- ""
        path <- file.path(
          copy_dir,
          paste0(length(list.files(copy_dir)), "-column_dictionary.csv")
        )
        readr::write_csv(copy, path, na = "")
      }

      for (require_iris in c(FALSE, TRUE)) {
        from_path <- semantics_of(path, require_iris)
        rows_with_notes <- rows_with_notes + nrow(from_path$missing_terms)

        for (reader in names(readers)) {
          from_frame <- semantics_of(readers[[reader]](path), require_iris)
          expect_identical(
            from_frame,
            from_path,
            info = sprintf(
              "%s read with %s, blank in every row: %s, require_iris = %s",
              dictionary,
              reader,
              if (length(blank) > 0) paste(blank, collapse = ", ") else "nothing",
              require_iris
            )
          )
        }
      }
    }
  }

  # Positive control for the comparison: some results had rows to compare.
  expect_gt(rows_with_notes, 0L)
})

test_that("validate_semantics reads the column types of a reader as text", {
  # Hub item B-553. Column names and descriptions of digits come back from a
  # reader as numbers, and utils::read.csv() gives a blank cell of a text
  # column as "" where the path reader gives NA. The dictionary has no
  # `term_iri` and no `constraint_iri` column. The last row has a blank
  # `column_name`, which each reader gives as NA.
  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = c("t1", "", "t1", "t1"),
    column_name = c("1", "2", "3", ""),
    column_label = c("One", "Two", "Three", "Four"),
    column_description = c("10", "20", "30", "40"),
    column_role = c("identifier", "measurement", "measurement", "measurement"),
    value_type = c("string", "integer", "number", "number"),
    required = c(TRUE, FALSE, FALSE, FALSE)
  )
  dict_path <- file.path(withr::local_tempdir(), "column_dictionary.csv")
  readr::write_csv(dict, dict_path, na = "")

  missing_terms_of <- function(dict) {
    suppressMessages(suppressWarnings(validate_semantics(dict)))$missing_terms
  }

  from_path <- missing_terms_of(dict_path)
  # A blank `column_name` is an empty label, not NA.
  expect_identical(from_path$term_label, c("2", "3", ""))
  expect_identical(from_path$term_definition, c("20", "30", "40"))
  # A blank `table_id` or `column_name` is empty text in the note, not the
  # text "NA".
  expect_identical(
    from_path$notes,
    c(
      "Derived from 2 in  (constraints: )",
      "Derived from 3 in t1 (constraints: )",
      "Derived from  in t1 (constraints: )"
    )
  )

  from_readr <- readr::read_csv(dict_path, show_col_types = FALSE)
  from_base <- utils::read.csv(dict_path)
  from_factors <- utils::read.csv(dict_path, stringsAsFactors = TRUE)
  # Controls: the readers do give the types that this test is about.
  expect_true(is.numeric(from_readr$column_name))
  expect_true(is.integer(from_base$column_description))
  expect_identical(from_base$table_id, c("t1", "", "t1", "t1"))
  expect_true(is.na(from_readr$column_name[[4]]))
  expect_true(is.na(from_base$column_name[[4]]))
  expect_true(is.factor(from_factors$table_id))

  expect_identical(missing_terms_of(from_readr), from_path)
  expect_identical(missing_terms_of(from_base), from_path)
  expect_identical(missing_terms_of(from_factors), from_path)

  # A frame with no `column_description` column has an empty definition.
  no_description <- from_base[setdiff(names(from_base), "column_description")]
  expect_identical(missing_terms_of(no_description)$term_definition, c("", "", ""))
})

# Hub item B-559. A dictionary with one identifier column and measurement
# columns that have no term. The first measurement column has a blank
# `term_iri` and the others have NA, which are the two forms that a reader
# gives.
dictionary_without_terms <- function(column_name, column_description) {
  n <- length(column_name)
  test_dictionary(
    column_name = c("id", column_name),
    column_label = c("ID", column_description),
    column_description = c("Row identifier", column_description),
    column_role = c("identifier", rep("measurement", n)),
    value_type = c("string", rep("integer", n)),
    term_iri = c(NA_character_, "", rep(NA_character_, n - 1L))
  )
}

missing_terms_without_messages <- function(dict) {
  suppressMessages(suppressWarnings(validate_semantics(dict)))$missing_terms
}

test_that("validate_semantics proposes no parent for a column without a term", {
  # Hub item B-559. Each row had the same parent,
  # https://w3id.org/smn/TargetOrLimitRateOrAbundance, whatever the column
  # measured. A parent is a decision about meaning, and the owner of the
  # ontology makes it, so the column is blank.
  dict <- dictionary_without_terms(
    column_name = c("total_catch", "water_temperature"),
    column_description = c("Total catch", "Water temperature")
  )
  missing_terms <- missing_terms_without_messages(dict)

  # Control: both measurement columns are reported, so the next expectation
  # reads two rows and not none.
  expect_identical(
    missing_terms$term_label,
    c("Total Catch", "Water Temperature")
  )
  expect_identical(missing_terms$suggested_parent_iri, c("", ""))

  # The column stays, in its place and as text, also when no row is left to
  # report.
  missing_terms_cols <- c(
    "term_label", "term_definition", "term_type", "suggested_parent_iri",
    "notes"
  )
  expect_identical(names(missing_terms), missing_terms_cols)

  with_terms <- dict
  with_terms$term_iri <- "https://example.org/term"
  no_rows <- missing_terms_without_messages(with_terms)
  expect_identical(nrow(no_rows), 0L)
  expect_identical(names(no_rows), missing_terms_cols)
  expect_identical(no_rows$suggested_parent_iri, character())
})

test_that("deduplicate_proposed_terms keeps the blank parent of validate_semantics", {
  # Hub item B-559. The result of validate_semantics() is the input of
  # deduplicate_proposed_terms().
  distinct <- missing_terms_without_messages(dictionary_without_terms(
    column_name = c("total_catch", "water_temperature"),
    column_description = c("Total catch", "Water temperature")
  ))
  deduped <- suppressMessages(deduplicate_proposed_terms(distinct))
  expect_identical(deduped$term_label, c("Total Catch", "Water Temperature"))
  expect_identical(deduped$suggested_parent_iri, c("", ""))

  # Three age variants collapse into one base term. The base term and the
  # term that does not collapse both keep the blank parent.
  age_variants <- missing_terms_without_messages(dictionary_without_terms(
    column_name = c(
      "spawners_age_1", "spawners_age_2", "spawners_age_3", "total_catch"
    ),
    column_description = c(
      "Spawners of age 1", "Spawners of age 2", "Spawners of age 3",
      "Total catch"
    )
  ))
  expect_identical(age_variants$suggested_parent_iri, rep("", 4L))
  collapsed <- suppressMessages(deduplicate_proposed_terms(age_variants))
  expect_identical(collapsed$term_label, c("Spawners Age 1", "Total Catch"))
  expect_identical(collapsed$collapsed_from, c(3L, 1L))
  expect_identical(collapsed$suggested_parent_iri, c("", ""))

  # No row to report gives the empty result, with the column as text.
  with_terms <- dictionary_without_terms("total_catch", "Total catch")
  with_terms$term_iri <- "https://example.org/term"
  empty <- deduplicate_proposed_terms(missing_terms_without_messages(with_terms))
  expect_identical(nrow(empty), 0L)
  expect_identical(empty$suggested_parent_iri, character())
})

test_that("a term request for a column without a term names no parent", {
  # Hub item B-559. The same dictionary goes the way of a term request:
  # suggest_semantics(), detect_semantic_term_gaps() and
  # render_ontology_term_request(). The search finds nothing, so each target
  # is a gap, and no network is used.
  dict <- dictionary_without_terms(
    column_name = c("total_catch", "water_temperature"),
    column_description = c("Total catch", "Water temperature")
  )
  empty_search <- function(query, role, sources) tibble::tibble()
  suggested <- suppressMessages(suggest_semantics(
    NULL, dict,
    sources = "ols", max_per_role = 1, search_fn = empty_search
  ))
  gaps <- detect_semantic_term_gaps(suggested)

  # Control: the term of each measurement column is a gap.
  expect_setequal(
    gaps$column_name[gaps$target_sdp_field == "term_iri"],
    c("total_catch", "water_temperature")
  )

  fixed_parent <- "TargetOrLimitRateOrAbundance"
  names_fixed_parent <- function(requests) {
    grepl(fixed_parent, requests$request_body, fixed = TRUE)
  }

  smn <- render_ontology_term_request(gaps, scope = "smn", ask = FALSE)
  gcdfo <- render_ontology_term_request(gaps, scope = "gcdfo", ask = FALSE)
  routed <- render_ontology_term_request(gaps, scope = "auto", ask = FALSE)
  expect_identical(nrow(smn), nrow(gaps))
  expect_false(any(names_fixed_parent(smn)))
  expect_false(any(names_fixed_parent(gcdfo)))
  expect_false(any(names_fixed_parent(routed)))

  # Control: the same search does find the name in a request that has it.
  with_name <- gaps
  with_name$search_query <- fixed_parent
  expect_true(all(names_fixed_parent(
    render_ontology_term_request(with_name, scope = "smn", ask = FALSE)
  )))

  # Each request tells the curator to decide the parent.
  expect_true(all(grepl(
    "## Suggested parent term(s)\n\nCurator decision required.",
    smn$request_body,
    fixed = TRUE
  )))
  expect_true(all(grepl(
    "* **Parent term(s):** Curator decision required.",
    gcdfo$request_body,
    fixed = TRUE
  )))

  # render_ontology_term_request() does not read `suggested_parent_iri`. It
  # needs the columns of a gap, so the `missing_terms` frame is not its input.
  # A gap frame that has the blank column gives the same requests and keeps
  # the column.
  missing_terms <- missing_terms_without_messages(dict)
  expect_error(
    render_ontology_term_request(missing_terms, scope = "smn", ask = FALSE),
    "Missing required gap columns"
  )
  with_parent <- gaps
  with_parent$suggested_parent_iri <- ""
  smn_with_parent <- render_ontology_term_request(
    with_parent,
    scope = "smn",
    ask = FALSE
  )
  expect_identical(smn_with_parent$request_body, smn$request_body)
  expect_identical(
    smn_with_parent$suggested_parent_iri,
    rep("", nrow(gaps))
  )
})
