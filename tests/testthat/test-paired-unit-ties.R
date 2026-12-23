test_that("paired unit queries break frequency ties by raw codepoint order", {
  unit_query <- function(units) {
    data <- tibble::tibble(Value = seq_along(units), Unit = units)
    dictionary <- infer_dictionary(data, table_id = "readings", dataset_id = "survey")
    dictionary$column_role <- ifelse(dictionary$column_name == "Value", "measurement", "attribute")
    result <- suggest_semantics(
      data, dictionary, search_fn = function(query, role, sources) tibble::tibble()
    )
    targets <- attr(result, "semantic_targets")
    targets$search_query[targets$column_name == "Value" & targets$target_sdp_field == "unit_iri"]
  }

  # CM sorts before KG but is not one of the three most frequent spellings.
  three_way <- c(rep(c("\u00b0C", "g", "KG"), 2), "CM")
  for (locale in c("C", "en_US.UTF-8")) {
    withr::with_locale(c(LC_COLLATE = locale, LC_CTYPE = locale), {
      expect_identical(l10n_info()[["UTF-8"]], locale != "C")
      expect_identical(Sys.getlocale("LC_COLLATE") == "C", locale == "C")
      expect_identical(unit_query(c("g", "KG")), "kilogram", info = locale)
      expect_identical(unit_query(c("\u00b0C", "m")), "meter", info = locale)
      expect_identical(unit_query(three_way), "kilogram", info = locale)
    })
  }
})