# A measurement column is searched for its definition and for its name (hub item
# B-601).

name_search_terms <- c("spawner abundance" = "SpawnerAbundance", "exploitation rate" = "ExploitationRate")

name_search <- function(name, description, label = name, role = "measurement", max_per_role = 3) {
  calls <- character()
  dict <- tibble::tibble(
    dataset_id = "d1", table_id = "t1", column_name = name, column_label = label,
    column_description = description, column_role = role, value_type = "number",
    term_iri = NA_character_
  )
  codes <- tibble::tibble(
    dataset_id = "d1", table_id = "t1", column_name = name, code_value = "F",
    code_label = NA_character_, code_description = NA_character_, term_iri = NA_character_
  )
  result <- suppressMessages(suggest_semantics(
    NULL, dict,
    codes = if (identical(role, "measurement")) NULL else codes,
    max_per_role = max_per_role,
    search_fn = function(query, role, sources) {
      if (!identical(role, "variable")) return(tibble::tibble())
      calls <<- c(calls, query)
      if (identical(query, "Nothing here")) return(tibble::tibble())
      hit <- if (identical(query, "er")) "SpawnerAbundance" else name_search_terms[vapply(
        names(name_search_terms), grepl, logical(1), x = tolower(query), fixed = TRUE
      )]
      label <- if (length(hit) > 0) hit[[1]] else "Unrelated"
      tibble::tibble(
        label = label, iri = paste0("https://example.org/", label), source = "smn",
        ontology = "smn", role = role, match_type = "label", definition = "",
        score = if (identical(query, "er")) 9 else if (length(hit) > 0) 2 else 0.5
      )
    }
  ))
  list(suggestions = attr(result, "semantic_suggestions"), calls = calls)
}

test_that("a name finds what a definition does not", {
  definition <- "Proportion of the run that was caught"
  found <- name_search("exploitation_rate", definition)
  expect_identical(found$calls, c(definition, "exploitation rate"))
  expect_identical(found$suggestions$label, c("ExploitationRate", "Unrelated"))
  # The target has one query, and each candidate says which search found it.
  expect_identical(unique(found$suggestions$search_query), definition)
  expect_identical(found$suggestions$retrieval_query, c("exploitation rate", definition))
  expect_identical(unique(found$suggestions$retrieval_pass), 1L)
})

test_that("a short name inside another word is not a match", {
  # "er" is in "SpawnerAbundance", with a better score than the right term.
  found <- name_search("er", "Exploitation rate in all fisheries")
  expect_identical(found$calls, c("Exploitation rate in all fisheries", "er"))
  expect_identical(found$suggestions$label, "ExploitationRate")

  empty <- name_search("er", "Nothing here")
  expect_identical(empty$calls, c("Nothing here", "er"))
  expect_equal(NROW(empty$suggestions), 0)
})

test_that("a match shares a whole word, singular or plural", {
  shares <- metasalmon:::.ms_shares_a_word
  expect_false(shares("m", "Abundance"))
  expect_false(shares("esc", "Escapement"))
  expect_identical(shares("spawners", c("Spawner abundance", NA)), c(TRUE, FALSE))
  expect_true(shares("recruit abundance", "RecruitAbundance"))
  expect_identical(shares("m", character()), logical())
})

test_that("the label is used before the name, and the cap covers both searches", {
  found <- name_search("x1", "Share caught", label = "Exploitation rate", max_per_role = 1)
  expect_identical(found$calls, c("Share caught", "exploitation rate"))
  expect_identical(found$suggestions$label, "ExploitationRate")
})

test_that("there is one search where there is nothing else to search for", {
  expect_length(name_search("exploitation_rate", NA_character_)$calls, 1)
  expect_length(name_search(
    "exploitation_rate", "MISSING DESCRIPTION: define what 'exploitation_rate' means."
  )$calls, 1)
  expect_length(name_search("exploitation_rate", "Exploitation rate")$calls, 1)
  expect_identical(unique(name_search("sex", "Sex of the fish", role = "categorical")$calls), "sex of the fish")
})

test_that("the review packet searches for both again", {
  path <- withr::local_tempdir()
  suppressMessages(create_sdp(
    data.frame(exploitation_rate = c(0.25, 0.5, 0.75)),
    path = file.path(path, "sdp"), dataset_id = "d1", table_id = "t1",
    seed_semantics = FALSE, check_updates = FALSE
  ))
  path <- file.path(path, "sdp")
  set_sdp_column(path, "exploitation_rate",
    column_description = "Proportion caught", column_role = "measurement", quiet = TRUE)
  calls <- character()
  suppressMessages(write_semantic_review_packet(path, search_fn = function(query, role, sources) {
    if (identical(role, "variable")) calls <<- c(calls, query)
    tibble::tibble()
  }))
  expect_identical(calls, c("Proportion caught", "exploitation rate"))
})
