test_that("suggest_semantics rejects parsed data frames passed as llm_context_files", {
  dict <- test_spawner_dictionary()
  parsed_context <- tibble::tibble(
    field = "spawner_count",
    description = "Natural-origin spawner abundance estimate"
  )
  fake_search <- function(query, role, sources) {
    stop("search should not run when llm_context_files has the wrong type")
  }

  expect_error(
    suggest_semantics(
      NULL,
      dict,
      sources = "smn",
      search_fn = fake_search,
      llm_context_files = parsed_context
    ),
    "llm_context_files.*character vector of local file paths"
  )
})

test_that("suggest_semantics warns when context files are supplied without llm_assess", {
  tmp <- withr::local_tempdir()
  context_path <- file.path(tmp, "context.csv")
  readr::write_csv(
    tibble::tibble(
      field = "spawner_count",
      description = "Natural-origin spawner abundance estimate"
    ),
    context_path
  )
  dict <- test_spawner_dictionary()
  fake_search <- function(query, role, sources) {
    tibble::tibble()
  }

  out <- NULL
  expect_warning(
    out <- suggest_semantics(
      NULL,
      dict,
      sources = "smn",
      search_fn = fake_search,
      llm_context_files = context_path
    ),
    "llm_context_files.*ignored.*llm_assess = TRUE"
  )

  suggestions <- attr(out, "semantic_suggestions")
  expect_false(any(startsWith(names(suggestions), "llm_")))
})

test_that("suggest_semantics warns for file and inline context without enabling LLM review", {
  tmp <- withr::local_tempdir()
  context_path <- file.path(tmp, "context.csv")
  readr::write_csv(
    tibble::tibble(
      field = "spawner_count",
      description = "Natural-origin spawner abundance estimate"
    ),
    context_path
  )
  failing_request <- function(messages, config) {
    stop("LLM request should not be called")
  }

  warnings <- character()
  out <- withCallingHandlers(
    suggest_semantics(
      NULL,
      test_spawner_dictionary(),
      sources = "smn",
      search_fn = function(query, role, sources) tibble::tibble(),
      llm_context_files = context_path,
      llm_context_text = "spawner_count means natural-origin spawner abundance",
      llm_request_fn = failing_request
    ),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )

  suggestions <- attr(out, "semantic_suggestions")
  expect_false(any(startsWith(names(suggestions), "llm_")))
  expect_true(any(grepl("llm_context_files", warnings, fixed = TRUE)))
  expect_true(any(grepl("llm_context_text", warnings, fixed = TRUE)))
})

test_that("suggest_semantics defaults OpenRouter LLM review to openrouter/free", {
  tmp <- withr::local_tempdir()
  context_path <- file.path(tmp, "README-context.md")
  writeLines(
    c(
      "# Escapement context",
      "Spawner abundance counts were reviewed in the annual escapement report.",
      "Natural-origin spawners are counted per population."
    ),
    context_path
  )

  dict <- test_spawner_dictionary()

  fake_search <- test_shortlist_search

  fake_request <- function(messages, config) {
    expect_equal(config$provider, "openrouter")
    expect_equal(config$model, "openrouter/free")
    expect_true(grepl("README-context.md", messages[[2]]$content, fixed = TRUE))
    expect_true(grepl("Spawner abundance counts were reviewed", messages[[2]]$content, fixed = TRUE))

    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.92,
      rationale = "The context report explicitly describes spawner abundance counts.",
      missing_context = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "openrouter",
    llm_api_key = "dummy-key",
    llm_top_n = 2,
    llm_context_files = context_path,
    llm_request_fn = fake_request
  )

  suggestions <- attr(res, "semantic_suggestions")
  assessments <- attr(res, "semantic_llm_assessments")

  expect_true("llm_selected" %in% names(suggestions))
  expect_true("llm_candidate_rank" %in% names(suggestions))
  expect_true(any(suggestions$llm_selected))
  expect_true(all(assessments$llm_provider == "openrouter"))
  expect_true(all(assessments$llm_model == "openrouter/free"))
  expect_true(any(grepl("README-context.md", assessments$llm_context_sources, fixed = TRUE)))
})

test_that("suggest_semantics accepts arbitrary OpenRouter model IDs", {
  dict <- test_spawner_dictionary()

  fake_search <- test_shortlist_search

  fake_request <- function(messages, config) {
    expect_equal(config$provider, "openrouter")
    expect_equal(config$model, "openai/gpt-5.4-mini")

    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.92,
      rationale = "The custom OpenRouter model id should pass through unchanged.",
      missing_context = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "openrouter",
    llm_model = "openai/gpt-5.4-mini",
    llm_api_key = "dummy-key",
    llm_top_n = 2,
    llm_request_fn = fake_request
  )

  assessments <- attr(res, "semantic_llm_assessments")
  expect_true(all(assessments$llm_provider == "openrouter"))
  expect_true(all(assessments$llm_model == "openai/gpt-5.4-mini"))
})

test_that("suggest_semantics forwards OpenAI reasoning effort to LLM review", {
  dict <- test_spawner_dictionary()

  fake_search <- test_shortlist_search

  fake_request <- function(messages, config) {
    expect_equal(config$provider, "openai")
    expect_equal(config$model, "gpt-5.4")
    expect_equal(config$reasoning_effort, "xhigh")

    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.95,
      rationale = "The reasoning-effort value should pass through unchanged.",
      missing_context = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "openai",
    llm_model = "gpt-5.4",
    llm_api_key = "dummy-key",
    llm_reasoning_effort = "xhigh",
    llm_top_n = 2,
    llm_request_fn = fake_request
  )

  assessments <- attr(res, "semantic_llm_assessments")
  expect_true(all(assessments$llm_provider == "openai"))
  expect_true(all(assessments$llm_model == "gpt-5.4"))
})

test_that("chat request body includes reasoning effort only when configured", {
  messages <- list(list(role = "user", content = "test"))

  openai_body <- .ms_llm_build_chat_request_body(messages, list(
    provider = "openai",
    model = "gpt-5.4",
    reasoning_effort = "xhigh"
  ))
  openrouter_body <- .ms_llm_build_chat_request_body(messages, list(
    provider = "openrouter",
    model = "openai/gpt-5.4-mini",
    reasoning_effort = NA_character_
  ))

  expect_equal(openai_body$reasoning_effort, "xhigh")
  expect_false("temperature" %in% names(openai_body))
  expect_false("reasoning_effort" %in% names(openrouter_body))
  expect_equal(openrouter_body$temperature, 0)
})

test_that("suggest_semantics falls back to deterministic suggestions when every LLM assessment fails", {
  dict <- test_spawner_dictionary()

  fake_search <- test_shortlist_search

  failing_request <- function(messages, config) {
    stop("HTTP 402 Payment Required.")
  }

  res <- NULL
  expect_warning(
    res <- suggest_semantics(
      NULL,
      dict,
      sources = "smn",
      max_per_role = 2,
      search_fn = fake_search,
      llm_assess = TRUE,
      llm_provider = "openrouter",
      llm_model = "openai/gpt-5.4-mini",
      llm_api_key = "dummy-key",
      llm_top_n = 2,
      llm_request_fn = failing_request
    ),
    "falling back to deterministic semantic suggestions only"
  )

  suggestions <- attr(res, "semantic_suggestions")
  assessments <- attr(res, "semantic_llm_assessments")

  expect_gt(nrow(suggestions), 0)
  expect_false(any(startsWith(names(suggestions), "llm_")))
  expect_true(all(assessments$llm_provider == "openrouter"))
  expect_true(all(assessments$llm_model == "openai/gpt-5.4-mini"))
  expect_true(all(!is.na(assessments$llm_error) & nzchar(assessments$llm_error)))
})

test_that("provider-wide LLM failure preserves an empty deterministic shortlist", {
  assessments <- tibble::tibble(
    llm_error = c("HTTP 429 Too Many Requests.", "HTTP 402 Payment Required."),
    llm_decision = c(NA_character_, NA_character_)
  )

  fallback <- NULL
  expect_warning(
    fallback <- .ms_llm_abort_if_provider_wide_failure(
      assessments = assessments,
      config = list(provider = "openrouter", model = "openrouter/free"),
      deterministic_suggestions = tibble::tibble(iri = c(NA_character_, ""))
    ),
    "unchanged empty semantic shortlist"
  )
  expect_true(fallback)
})

test_that("suggest_semantics defaults chapi LLM review to the internal mistral endpoint", {
  dict <- test_spawner_dictionary()

  fake_search <- test_shortlist_search

  fake_request <- function(messages, config) {
    expect_equal(config$provider, "chapi")
    expect_equal(config$model, "ollama2.mistral:7b")
    expect_equal(config$base_url, "https://chapi-dev.intra.azure.cloud.dfo-mpo.gc.ca/api")

    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.92,
      rationale = "The internal Mistral endpoint returned a clear best match.",
      missing_context = ""
    )
  }

  res <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "chapi",
    llm_api_key = "dummy-key",
    llm_top_n = 2,
    llm_request_fn = fake_request
  )

  suggestions <- attr(res, "semantic_suggestions")
  assessments <- attr(res, "semantic_llm_assessments")

  expect_true("llm_selected" %in% names(suggestions))
  expect_true(any(suggestions$llm_selected))
  expect_true(all(assessments$llm_provider == "chapi"))
  expect_true(all(assessments$llm_model == "ollama2.mistral:7b"))
})

test_that("chapi config reads provider-specific env vars before generic fallbacks", {
  withr::local_envvar(c(
    CHAPI_API_KEY = "env-chapi-key",
    CHAPI_BASE_URL = "https://example.internal/api",
    CHAPI_MODEL = "ollama2.llama3:8b",
    METASALMON_LLM_API_KEY = "",
    METASALMON_LLM_BASE_URL = "",
    METASALMON_LLM_MODEL = ""
  ))

  config <- metasalmon:::.ms_llm_resolve_config(provider = "chapi")

  expect_equal(config$api_key, "env-chapi-key")
  expect_equal(config$base_url, "https://example.internal/api")
  expect_equal(config$model, "ollama2.llama3:8b")
})

test_that("openrouter free config defaults to smaller batched live requests but not for custom hooks", {
  config_live <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key"
  )
  config_custom <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    request_fn = function(messages, config) list()
  )

  expect_equal(config_live$model, "openrouter/free")
  expect_equal(metasalmon:::.ms_llm_batch_size(config_live), 2L)
  expect_equal(metasalmon:::.ms_llm_batch_size(config_custom), 1L)
  expect_equal(metasalmon:::.ms_llm_effective_top_n(config_live, 5L), 3L)
  expect_equal(metasalmon:::.ms_llm_effective_top_n(config_custom, 5L), 3L)
})

test_that("openrouter free config gets a longer timeout and retries transient failures", {
  attempts <- 0L
  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    timeout_seconds = 30,
    request_fn = function(messages, config) {
      attempts <<- attempts + 1L
      if (attempts == 1L) {
        stop("Failed to perform HTTP request. Timeout was reached [openrouter.ai].")
      }
      list(
        decision = "accept",
        selected_candidate_index = 1,
        confidence = 0.9,
        rationale = "Recovered after retry.",
        missing_context = ""
      )
    }
  )

  expect_equal(config$model, "openrouter/free")
  expect_equal(config$timeout_seconds, 90)

  result <- metasalmon:::.ms_llm_request_with_retries(
    messages = list(list(role = "user", content = "test")),
    config = config
  )

  expect_equal(attempts, 2L)
  expect_equal(result$decision, "accept")
})

test_that("chapi gpt-oss config gets a longer timeout and retries transient failures", {
  attempts <- 0L
  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "chapi",
    model = "gpt-oss:latest",
    api_key = "dummy-key",
    timeout_seconds = 45,
    request_fn = function(messages, config) {
      attempts <<- attempts + 1L
      if (attempts == 1L) {
        stop("Failed to perform HTTP request. Timeout was reached [chapi-dev.intra.azure.cloud.dfo-mpo.gc.ca].")
      }
      list(
        decision = "accept",
        selected_candidate_index = 1,
        confidence = 0.9,
        rationale = "Recovered after retry.",
        missing_context = ""
      )
    }
  )

  expect_equal(config$timeout_seconds, 120)

  result <- metasalmon:::.ms_llm_request_with_retries(
    messages = list(list(role = "user", content = "test")),
    config = config
  )

  expect_equal(attempts, 2L)
  expect_equal(result$decision, "accept")
})

test_that("invalid candidate indexes degrade to review instead of erroring", {
  candidates <- tibble::tibble(
    iri = c("https://example.org/a", "https://example.org/b"),
    label = c("A", "B")
  )

  result <- metasalmon:::.ms_validate_llm_assessment(
    list(
      decision = "accept",
      selected_candidate_index = 99,
      confidence = 0.7,
      rationale = "Bad index from model.",
      missing_context = ""
    ),
    candidates
  )

  expect_equal(result$decision, "review")
  expect_true(is.na(result$selected_candidate_index))
  expect_match(result$rationale, "out-of-range candidate index")
})

test_that("accept without a selected candidate degrades to review", {
  candidates <- tibble::tibble(
    iri = c("https://example.org/a", "https://example.org/b"),
    label = c("A", "B")
  )

  result <- metasalmon:::.ms_validate_llm_assessment(
    list(
      decision = "accept",
      selected_candidate_index = NULL,
      confidence = 0.81,
      rationale = "Top candidate looks right.",
      missing_context = ""
    ),
    candidates
  )

  expect_equal(result$decision, "review")
  expect_true(is.na(result$selected_candidate_index))
  expect_match(result$rationale, "without selecting a candidate")
})

test_that("vector-valued confidence uses the first element instead of erroring", {
  candidates <- tibble::tibble(
    iri = c("https://example.org/a", "https://example.org/b"),
    label = c("A", "B")
  )

  result <- metasalmon:::.ms_validate_llm_assessment(
    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = c(0.82, 0.31),
      rationale = "Primary confidence is usable.",
      missing_context = ""
    ),
    candidates
  )

  expect_equal(result$decision, "accept")
  expect_equal(result$selected_candidate_index, 1L)
  expect_equal(result$confidence, 0.82)
})

test_that("nested structured values are flattened to the first scalar", {
  candidates <- tibble::tibble(
    iri = c("https://example.org/a", "https://example.org/b"),
    label = c("A", "B")
  )

  result <- metasalmon:::.ms_validate_llm_assessment(
    list(
      decision = list(c("accept", "review")),
      selected_candidate_index = list(c(2L, 1L)),
      confidence = list(c(0.74, 0.12)),
      rationale = list(c("Use the first rationale.", "Ignore this one.")),
      missing_context = list(c("", "extra"))
    ),
    candidates
  )

  expect_equal(result$decision, "accept")
  expect_equal(result$selected_candidate_index, 2L)
  expect_equal(result$confidence, 0.74)
  expect_equal(result$rationale, "Use the first rationale.")
})

test_that("falsey missing_context strings normalize to NA", {
  candidates <- tibble::tibble(
    iri = c("https://example.org/a", "https://example.org/b"),
    label = c("A", "B")
  )

  result <- metasalmon:::.ms_validate_llm_assessment(
    list(
      decision = "review",
      selected_candidate_index = NULL,
      confidence = 0.42,
      rationale = "Need more context.",
      missing_context = "FALSE"
    ),
    candidates
  )

  expect_true(is.na(result$missing_context))
})

test_that("JSON cleaner extracts the first balanced object from wrapper text", {
  text <- paste(
    "Here is the result you requested:",
    '{\"alternate_queries\":[\"fish abundance\",\"run timing\"],\"rationale\":\"better fit\"}',
    "Use that JSON only.",
    sep = " "
  )

  cleaned <- metasalmon:::.ms_llm_clean_json_text(text)

  expect_equal(
    cleaned,
    "{\"alternate_queries\":[\"fish abundance\",\"run timing\"],\"rationale\":\"better fit\"}"
  )
})

test_llm_batch_review_fixture <- function(config = NULL) {
  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("a", "a", "b", "b"),
    code_value = c(NA_character_, NA_character_, NA_character_, NA_character_),
    dictionary_role = c("variable", "variable", "variable", "variable"),
    target_scope = c("column", "column", "column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("term_iri", "term_iri", "term_iri", "term_iri"),
    search_query = c("alpha", "alpha", "beta", "beta"),
    target_label = c("Alpha", "Alpha", "Beta", "Beta"),
    target_description = c("Alpha target", "Alpha target", "Beta target", "Beta target"),
    target_query_basis = c("label", "label", "label", "label"),
    target_query_context = c("ctx", "ctx", "ctx", "ctx"),
    label = c("Alpha best", "Alpha alt", "Beta best", "Beta alt"),
    iri = c("https://example.org/a1", "https://example.org/a2", "https://example.org/b1", "https://example.org/b2"),
    source = c("smn", "smn", "smn", "smn"),
    ontology = c("demo", "demo", "demo", "demo"),
    definition = c("A1", "A2", "B1", "B2"),
    score = c(0.9, 0.5, 0.8, 0.4),
    .ms_group_key = c("g1", "g1", "g2", "g2"),
    .ms_row_order = 1:4
  )

  config <- config %||% metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    request_fn = function(messages, config) list()
  )
  records <- list(
    metasalmon:::.ms_llm_prepare_record(
      "g1",
      suggestions[suggestions$.ms_group_key == "g1", , drop = FALSE],
      config,
      2L,
      context_chunk_pool = tibble::tibble()
    ),
    metasalmon:::.ms_llm_prepare_record(
      "g2",
      suggestions[suggestions$.ms_group_key == "g2", , drop = FALSE],
      config,
      2L,
      context_chunk_pool = tibble::tibble()
    )
  )

  list(suggestions = suggestions, config = config, records = records)
}

test_that("LLM review prompts advertise reject_shortlist consistently", {
  fixture <- test_llm_batch_review_fixture()

  expect_match(metasalmon:::.ms_llm_generic_system_prompt(), "reject_shortlist", fixed = TRUE)
  expect_match(metasalmon:::.ms_llm_decomposition_system_prompt(), "reject_shortlist", fixed = TRUE)

  batch_messages <- metasalmon:::.ms_llm_messages_for_batch(fixture$records)
  expect_match(batch_messages[[1]]$content, "reject_shortlist", fixed = TRUE)
})

test_that("batched LLM responses are mapped back onto target records", {
  fixture <- test_llm_batch_review_fixture()
  config <- fixture$config
  records <- fixture$records

  fake_batch_result <- list(
    assessments = list(
      list(target_key = "g1", decision = "accept", selected_candidate_index = 1, confidence = 0.9, rationale = "Alpha best", missing_context = ""),
      list(target_key = "g2", decision = "review", selected_candidate_index = NULL, confidence = 0.4, rationale = "Need more context", missing_context = "run timing")
    )
  )

  out <- metasalmon:::.ms_llm_validate_batch_assessments(fake_batch_result, records, config)
  expect_equal(nrow(out), 2L)
  expect_equal(sort(out$column_name), c("a", "b"))
  expect_equal(out$llm_selected_iri[out$column_name == "a"], "https://example.org/a1")
  expect_true(is.na(out$llm_selected_iri[out$column_name == "b"]))
})

test_that("batched reject_shortlist responses round-trip without selecting a candidate", {
  fixture <- test_llm_batch_review_fixture()
  fake_batch_result <- list(
    assessments = list(
      list(target_key = "g1", decision = "reject_shortlist", selected_candidate_index = 1, confidence = 0.81, rationale = "The shortlist is the wrong concept family.", missing_context = ""),
      list(target_key = "g2", decision = "review", selected_candidate_index = NULL, confidence = 0.4, rationale = "Need more context", missing_context = "run timing")
    )
  )

  out <- metasalmon:::.ms_llm_validate_batch_assessments(fake_batch_result, fixture$records, fixture$config)

  expect_equal(out$llm_decision[out$column_name == "a"], "reject_shortlist")
  expect_true(is.na(out$llm_selected_candidate_index[out$column_name == "a"]))
  expect_true(is.na(out$llm_selected_iri[out$column_name == "a"]))
  expect_match(out$llm_rationale[out$column_name == "a"], "wrong concept family", fixed = TRUE)
})

test_that("malformed batch items fall back per target without discarding valid siblings", {
  calls <- character()
  request_fn <- function(messages, config) {
    is_batch <- grepl("single top-level key named assessments", messages[[1]]$content, fixed = TRUE)
    if (is_batch) {
      calls <<- c(calls, "batch")
      return(list(
        assessments = list(
          list(target_key = "g1", decision = "accept", selected_candidate_index = 1, confidence = 0.9, rationale = "Alpha best", missing_context = ""),
          list(target_key = "g2", decision = "review", selected_candidate_index = NULL, confidence = 2, rationale = "Bad confidence", missing_context = "")
        )
      ))
    }

    calls <<- c(calls, "single")
    list(
      decision = "review",
      selected_candidate_index = NULL,
      confidence = 0.5,
      rationale = "Per-target fallback.",
      missing_context = ""
    )
  }
  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    request_fn = request_fn
  )
  fixture <- test_llm_batch_review_fixture(config)

  out <- NULL
  warns <- testthat::capture_warnings(
    out <- metasalmon:::.ms_llm_assess_record_batch(fixture$records, config)
  )
  expect_match(warns, "falling back to per-target review", all = FALSE)
  # The specific per-key reason (a confidence-range validation error) is surfaced,
  # not just the failing key.
  expect_match(warns, "confidence", all = FALSE)

  expect_equal(calls, c("batch", "single"))
  expect_equal(out$llm_selected_iri[out$column_name == "a"], "https://example.org/a1")
  expect_equal(out$llm_rationale[out$column_name == "b"], "Per-target fallback.")
})

test_that("duplicate batch target keys fall back for only the affected target", {
  calls <- character()
  request_fn <- function(messages, config) {
    is_batch <- grepl("single top-level key named assessments", messages[[1]]$content, fixed = TRUE)
    if (is_batch) {
      calls <<- c(calls, "batch")
      return(list(
        assessments = list(
          list(target_key = "g1", decision = "accept", selected_candidate_index = 1, confidence = 0.9, rationale = "Alpha best", missing_context = ""),
          list(target_key = "g2", decision = "accept", selected_candidate_index = 1, confidence = 0.8, rationale = "Beta best", missing_context = ""),
          list(target_key = "g2", decision = "accept", selected_candidate_index = 2, confidence = 0.7, rationale = "Duplicate beta", missing_context = "")
        )
      ))
    }

    calls <<- c(calls, "single")
    list(
      decision = "review",
      selected_candidate_index = NULL,
      confidence = 0.5,
      rationale = "Duplicate-key fallback.",
      missing_context = ""
    )
  }
  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    request_fn = request_fn
  )
  fixture <- test_llm_batch_review_fixture(config)

  out <- NULL
  warns <- testthat::capture_warnings(
    out <- metasalmon:::.ms_llm_assess_record_batch(fixture$records, config)
  )
  expect_match(warns, "falling back to per-target review", all = FALSE)
  # The surfaced reason explains *why* the key fell back (a duplicate assessment).
  expect_match(warns, "duplicate", all = FALSE)

  expect_equal(calls, c("batch", "single"))
  expect_equal(out$llm_selected_iri[out$column_name == "a"], "https://example.org/a1")
  expect_equal(out$llm_rationale[out$column_name == "b"], "Duplicate-key fallback.")
})

test_that("measurement targets route to decomposition-aware review with bundle context", {
  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1", "d1", "d1"),
    table_id = c("t1", "t1", "t1", "t1"),
    column_name = c("catch_weight", "catch_weight", "catch_weight", "catch_weight"),
    column_label = c("Catch weight", "Catch weight", "Catch weight", "Catch weight"),
    column_description = c("Weight of catch", "Weight of catch", "Weight of catch", "Weight of catch"),
    column_role = c("measurement", "measurement", "measurement", "measurement"),
    code_value = c(NA_character_, NA_character_, NA_character_, NA_character_),
    dictionary_role = c("property", "property", "statistical_modifier", "statistical_modifier"),
    target_scope = c("column", "column", "column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("property_iri", "property_iri", "statistical_modifier_iri", "statistical_modifier_iri"),
    search_query = c("catch weight", "catch weight", "catch weight total", "catch weight total"),
    target_label = c("Weight of catch", "Weight of catch", "Catch weight modifier", "Catch weight modifier"),
    target_description = c("Weight of catch", "Weight of catch", "Aggregation applied to catch weight", "Aggregation applied to catch weight"),
    target_query_basis = c("label", "label", "label", "label"),
    target_query_context = c("ctx", "ctx", "ctx", "ctx"),
    label = c("Fish weight", "Catch mass", "Total value", "Cumulative value"),
    iri = c("https://example.org/p1", "https://example.org/p2", "https://example.org/m1", "https://example.org/m2"),
    source = c("smn", "smn", "smn", "smn"),
    ontology = c("demo", "demo", "demo", "demo"),
    definition = c("P1", "P2", "M1", "M2"),
    score = c(0.8, 0.7, 0.8, 0.7),
    .ms_group_key = c("g1", "g1", "g2", "g2"),
    .ms_row_order = 1:4
  )

  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "openrouter",
    api_key = "dummy-key",
    request_fn = function(messages, config) list()
  )
  record <- metasalmon:::.ms_llm_prepare_record(
    "g1",
    suggestions[suggestions$.ms_group_key == "g1", , drop = FALSE],
    config,
    2L,
    context_chunk_pool = tibble::tibble(),
    bundle_group = suggestions
  )

  expect_true(isTRUE(record$decomposition_mode))
  messages <- metasalmon:::.ms_llm_messages_for_decomposition_target(record)
  expect_match(messages[[1]]$content, "chat_decomposition", fixed = TRUE)
  expect_match(messages[[1]]$content, "usedProcedure", fixed = TRUE)
  expect_false(grepl("iadoptMethod", messages[[1]]$content, fixed = TRUE))
  expect_match(messages[[2]]$content, '"bundle_context"', fixed = TRUE)
  expect_match(messages[[2]]$content, '"statistical_modifier"', fixed = TRUE)
})

test_that("LLM retry_search can trigger a second deterministic retrieval pass", {
  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("CATCH_WEIGHT", "CATCH_WEIGHT"),
    column_label = c("Catch weight", "Catch weight"),
    column_description = c("Weight of catch", "Weight of catch"),
    column_role = c("measurement", "measurement"),
    code_value = c(NA_character_, NA_character_),
    dictionary_role = c("property", "property"),
    search_role = c("property", "property"),
    target_scope = c("column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("property_iri", "property_iri"),
    search_query = c("catch weight", "catch weight"),
    target_label = c("Weight of catch", "Weight of catch"),
    target_description = c("Weight of catch", "Weight of catch"),
    target_query_basis = c("label", "label"),
    target_query_context = c("ctx", "ctx"),
    label = c("Fish weight", "Weight context"),
    iri = c("https://example.org/property/fish-weight", "https://example.org/constraint/context"),
    source = c("smn", "smn"),
    ontology = c("demo", "demo"),
    definition = c("Fish weight property", "Weak context term"),
    match_type = c("label_partial", "label_partial"),
    score = c(0.8, 0.79)
  )

  call_idx <- 0L
  fake_request <- function(messages, config) {
    call_idx <<- call_idx + 1L
    if (call_idx == 1L) {
      return(list(
        decision = "retry_search",
        selected_candidate_index = NULL,
        confidence = 0.45,
        rationale = "Need a catch-mass specific property rather than a generic weight/property-adjacent term.",
        missing_context = "",
        bundle_summary = "Total mass of organisms in catch.",
        retry_query = "catch mass"
      ))
    }
    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.93,
      rationale = "Catch mass is the better slot fit for the property.",
      missing_context = "",
      bundle_summary = "Total mass of organisms in catch."
    )
  }

  retry_sources <- list()
  fake_search <- function(query, role, sources) {
    retry_sources[[length(retry_sources) + 1L]] <<- sources
    if (identical(query, "catch mass")) {
      return(tibble::tibble(
        label = c("Catch mass", "Fish weight"),
        iri = c("https://example.org/property/catch-mass", "https://example.org/property/fish-weight"),
        source = c("smn", "smn"),
        ontology = c("demo", "demo"),
        role = c(role, role),
        match_type = c("label_partial", "label_partial"),
        definition = c("Total mass of catch", "Fish weight property"),
        score = c(0.94, 0.86)
      ))
    }

    tibble::tibble(
      label = c("Fish weight", "Weight context"),
      iri = c("https://example.org/property/fish-weight", "https://example.org/constraint/context"),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      role = c(role, role),
      match_type = c("label_partial", "label_partial"),
      definition = c("Fish weight property", "Weak context term"),
      score = c(0.8, 0.79)
    )
  }

  out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
    suggestions,
    provider = "openrouter",
    model = "qwen/qwen3.6-plus:free",
    api_key = "dummy-key",
    top_n = 2L,
    request_fn = fake_request,
    search_fn = fake_search,
    sources = "smn",
    max_per_role = 2L
  )

  selected <- out$suggestions[out$suggestions$llm_selected, , drop = FALSE]
  expect_equal(selected$llm_selected_iri[[1]], "https://example.org/property/catch-mass")
  expect_true(isTRUE(selected$llm_exploration_used[[1]]))
  expect_match(selected$llm_exploration_queries[[1]], "catch mass", fixed = TRUE)
  expect_true(length(retry_sources) > 0L)
  expect_true(all(vapply(
    retry_sources,
    identical,
    logical(1),
    y = "smn"
  )))
})

test_that("exact duplicate retry_search is recorded without another request or search", {
  suggestions <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "CATCH_WEIGHT",
    column_label = "Catch weight",
    column_description = "Weight of catch",
    column_role = "measurement",
    code_value = NA_character_,
    dictionary_role = "property",
    search_role = "property",
    target_scope = "column",
    target_sdp_file = "column_dictionary.csv",
    target_sdp_field = "property_iri",
    search_query = "catch weight",
    target_label = "Weight of catch",
    target_description = "Weight of catch",
    target_query_basis = "label",
    target_query_context = "ctx",
    label = "Fish weight",
    iri = "https://example.org/property/fish-weight",
    source = "smn",
    ontology = "demo",
    definition = "Fish weight property",
    match_type = "label_partial",
    score = 0.8
  )
  request_calls <- 0L
  search_calls <- 0L

  out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
    suggestions,
    provider = "openrouter",
    model = "openai/gpt-5.4-mini",
    api_key = "dummy-key",
    top_n = 1L,
    request_fn = function(messages, config) {
      request_calls <<- request_calls + 1L
      list(
        decision = "retry_search",
        selected_candidate_index = NULL,
        confidence = 0.4,
        rationale = "Try again.",
        missing_context = "",
        retry_query = "  CATCH   WEIGHT "
      )
    },
    search_fn = function(query, role, sources) {
      search_calls <<- search_calls + 1L
      stop("duplicate retry must not search")
    },
    sources = "smn",
    max_per_role = 1L
  )

  expect_equal(request_calls, 1L)
  expect_equal(search_calls, 0L)
  expect_equal(out$assessments$llm_decision, "retry_search")
  expect_equal(out$assessments$llm_retry_query, "CATCH   WEIGHT")
  expect_equal(
    out$assessments$llm_retry_query_rejection_reason,
    "duplicate_original_query"
  )
  expect_false(out$assessments$llm_exploration_used)
  expect_match(out$assessments$llm_rationale, "retry was not issued", fixed = TRUE)
})

test_that("near-duplicate retry query remains eligible", {
  classification <- metasalmon:::.ms_llm_classify_retry_query(
    "catch weight property",
    "catch weight"
  )

  expect_identical(classification$disposition, "use_query")
  expect_identical(classification$query, "catch weight property")
  expect_true(is.na(classification$rejection_reason))
})

test_that("identifier-like exact duplicate retry query is suppressed before fallback", {
  classification <- metasalmon:::.ms_llm_classify_retry_query(
    "SMN:CatchWeight",
    "smn:catchweight"
  )

  expect_identical(classification$disposition, "duplicate_original_query")
  expect_identical(
    classification$rejection_reason,
    "duplicate_original_query"
  )
})

test_that("a CURIE is identifier-like whatever letters it holds, and whitespace ends it (B-380)", {
  # The local part's class was `[^\\s]`, which R's default TRE engine reads as
  # "neither a backslash nor the letter s". The backlog's five cases, each
  # measured the other way round before the fix except abc:S and gcdfo_v2:X.
  looks <- function(x) metasalmon:::.ms_llm_query_looks_like_identifier(x)
  expect_true(looks("smn:species"))
  expect_true(looks("abc:s"))
  expect_true(looks("abc:S"))
  expect_false(looks("abc:d e"))
  expect_true(looks("gcdfo_v2:X"))
  # A backslash is an ordinary character after the colon, and whitespace the
  # normalizer collapses ends the CURIE wherever it is.
  expect_true(looks("abc:\\"))
  expect_false(looks("abc:d\te"))
  expect_false(looks("Note: fish"))
  # The classifier's verdict follows, and so does the ingester's reason.
  expect_identical(metasalmon:::.ms_llm_classify_retry_query("smn:species", "species")$disposition, "identifier_like")
  expect_identical(metasalmon:::.ms_llm_classify_retry_query("abc:d e", "x")$disposition, "use_query")
})

test_that("failed exploration reassessment does not remap old selected indexes onto new ranks", {
  suggestions <- tibble::tibble(
    dataset_id = rep("d1", 3),
    table_id = rep("t1", 3),
    column_name = rep("alpha_metric", 3),
    column_label = rep("Alpha metric", 3),
    column_description = rep("Alpha metric description", 3),
    column_role = rep("measurement", 3),
    code_value = rep(NA_character_, 3),
    dictionary_role = rep("property", 3),
    search_role = rep("property", 3),
    target_scope = rep("column", 3),
    target_sdp_file = rep("column_dictionary.csv", 3),
    target_sdp_field = rep("property_iri", 3),
    search_query = rep("alpha metric", 3),
    target_label = rep("Alpha metric", 3),
    target_description = rep("Alpha metric description", 3),
    target_query_basis = rep("label", 3),
    target_query_context = rep("ctx", 3),
    label = c("Original one", "Original two", "Original three"),
    iri = c(
      "https://example.org/original-1",
      "https://example.org/original-2",
      "https://example.org/original-3"
    ),
    source = rep("smn", 3),
    ontology = rep("demo", 3),
    definition = c("O1", "O2", "O3"),
    match_type = rep("label_partial", 3),
    score = c(0.8, 0.7, 0.6)
  )

  request_calls <- 0L
  fake_request <- function(messages, config) {
    request_calls <<- request_calls + 1L
    prompt <- messages[[2]]$content

    if (grepl("Exploration payload:", prompt, fixed = TRUE)) {
      return(list(
        alternate_queries = list("better alpha metric"),
        rationale = "The initial accepted result was weak."
      ))
    }

    if (request_calls == 1L) {
      return(list(
        decision = "accept",
        selected_candidate_index = 3,
        confidence = 0.4,
        rationale = "Weakly accepts the third original candidate.",
        missing_context = ""
      ))
    }

    stop("reassessment failed")
  }
  fake_search <- function(query, role, sources) {
    if (identical(query, "better alpha metric")) {
      return(tibble::tibble(
        label = c("New one", "New two", "New three"),
        iri = c(
          "https://example.org/new-1",
          "https://example.org/new-2",
          "https://example.org/new-3"
        ),
        source = rep("smn", 3),
        ontology = rep("demo", 3),
        role = rep(role, 3),
        match_type = rep("label_partial", 3),
        definition = c("N1", "N2", "N3"),
        score = c(0.95, 0.85, 0.65)
      ))
    }

    tibble::tibble()
  }

  out <- NULL
  expect_warning(
    out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
      suggestions,
      provider = "openrouter",
      model = "qwen/qwen3.6-plus:free",
      api_key = "dummy-key",
      top_n = 3L,
      request_fn = fake_request,
      search_fn = fake_search,
      sources = "smn",
      max_per_role = 3L
    ),
    "reassessment failed"
  )

  selected <- out$suggestions[out$suggestions$llm_selected, , drop = FALSE]
  expect_equal(request_calls, 3L)
  expect_equal(nrow(selected), 1L)
  expect_equal(selected$iri[[1]], "https://example.org/original-3")
  expect_false(any(out$suggestions$iri == "https://example.org/new-3"))
  expect_true(isTRUE(out$assessments$llm_exploration_used[[1]]))
  expect_equal(out$assessments$llm_exploration_queries[[1]], "better alpha metric")
})

test_that("no-gain exploration (candidate_gain <= 0) keeps the original selected index", {
  # Regression for the skip branch of .ms_llm_explore_record: when exploration
  # returns only candidates that already exist (candidate_gain == 0) but the
  # re-sort reorders the shortlist, the function must return the ORIGINAL record
  # so the original positional selected index is not remapped onto a new order.
  suggestions <- tibble::tibble(
    dataset_id = rep("d1", 3),
    table_id = rep("t1", 3),
    column_name = rep("alpha_metric", 3),
    column_label = rep("Alpha metric", 3),
    column_description = rep("Alpha metric description", 3),
    column_role = rep("measurement", 3),
    code_value = rep(NA_character_, 3),
    dictionary_role = rep("property", 3),
    search_role = rep("property", 3),
    target_scope = rep("column", 3),
    target_sdp_file = rep("column_dictionary.csv", 3),
    target_sdp_field = rep("property_iri", 3),
    search_query = rep("alpha metric", 3),
    target_label = rep("Alpha metric", 3),
    target_description = rep("Alpha metric description", 3),
    target_query_basis = rep("label", 3),
    target_query_context = rep("ctx", 3),
    label = c("Original one", "Original two", "Original three"),
    iri = c(
      "https://example.org/original-1",
      "https://example.org/original-2",
      "https://example.org/original-3"
    ),
    source = rep("smn", 3),
    ontology = rep("demo", 3),
    definition = c("O1", "O2", "O3"),
    match_type = rep("label_partial", 3),
    score = c(0.8, 0.7, 0.6)
  )

  request_calls <- 0L
  fake_request <- function(messages, config) {
    request_calls <<- request_calls + 1L
    prompt <- messages[[2]]$content

    if (grepl("Exploration payload:", prompt, fixed = TRUE)) {
      return(list(
        alternate_queries = list("rescore alpha metric"),
        rationale = "The initial accepted result was weak."
      ))
    }

    # Initial pass: weakly accept the third original candidate.
    list(
      decision = "accept",
      selected_candidate_index = 3,
      confidence = 0.4,
      rationale = "Weakly accepts the third original candidate.",
      missing_context = ""
    )
  }
  # Re-search returns the SAME iris (no new keys -> candidate_gain == 0) but with
  # scores that would reorder the shortlist (original-3 now highest).
  fake_search <- function(query, role, sources) {
    if (identical(query, "rescore alpha metric")) {
      return(tibble::tibble(
        label = c("Original one", "Original two", "Original three"),
        iri = c(
          "https://example.org/original-1",
          "https://example.org/original-2",
          "https://example.org/original-3"
        ),
        source = rep("smn", 3),
        ontology = rep("demo", 3),
        role = rep(role, 3),
        match_type = rep("label_partial", 3),
        definition = c("O1", "O2", "O3"),
        score = c(0.60, 0.70, 0.95)
      ))
    }

    tibble::tibble()
  }

  out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
    suggestions,
    provider = "openrouter",
    model = "qwen/qwen3.6-plus:free",
    api_key = "dummy-key",
    top_n = 3L,
    request_fn = fake_request,
    search_fn = fake_search,
    sources = "smn",
    max_per_role = 3L
  )

  selected <- out$suggestions[out$suggestions$llm_selected, , drop = FALSE]
  # Exploration fired (2 requests: initial accept + alternate-query ask) but no
  # reassessment request was issued because there was no candidate gain.
  expect_equal(request_calls, 2L)
  expect_equal(nrow(selected), 1L)
  expect_equal(selected$iri[[1]], "https://example.org/original-3")
  expect_true(isTRUE(out$assessments$llm_exploration_used[[1]]))
})

test_that("reject_shortlist that exploration cannot resolve escalates to request_new_term", {
  suggestions <- tibble::tibble(
    dataset_id = rep("d1", 2),
    table_id = rep("t1", 2),
    column_name = rep("catch_weight", 2),
    column_label = rep("Catch weight", 2),
    column_description = rep("Total weight of catch", 2),
    column_role = rep("measurement", 2),
    code_value = rep(NA_character_, 2),
    dictionary_role = rep("property", 2),
    search_role = rep("property", 2),
    target_scope = rep("column", 2),
    target_sdp_file = rep("column_dictionary.csv", 2),
    target_sdp_field = rep("property_iri", 2),
    search_query = rep("catch weight", 2),
    target_label = rep("Catch weight", 2),
    target_description = rep("Total weight of catch", 2),
    target_query_basis = rep("label", 2),
    target_query_context = rep("ctx", 2),
    label = c("Fish weight", "Fish length"),
    iri = c("https://example.org/fish-weight", "https://example.org/fish-length"),
    source = rep("smn", 2),
    ontology = rep("demo", 2),
    definition = c("Weight of an individual fish", "Length of an individual fish"),
    match_type = rep("label_partial", 2),
    score = c(0.7, 0.6)
  )

  fake_request <- function(messages, config) {
    prompt <- messages[[2]]$content
    if (grepl("Exploration payload:", prompt, fixed = TRUE)) {
      return(list(
        alternate_queries = list("biomass of catch"),
        rationale = "None of the individual-fish candidates fit a catch-level property."
      ))
    }
    # Both the initial and any reassessment reject the whole shortlist.
    list(
      decision = "reject_shortlist",
      selected_candidate_index = NULL,
      confidence = 0.82,
      rationale = "Candidates are individual-organism oriented, not catch-level.",
      missing_context = ""
    )
  }
  # Exploration re-search finds nothing, so the rejection is never resolved.
  fake_search <- function(query, role, sources) tibble::tibble()

  out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
    suggestions,
    provider = "openrouter",
    model = "qwen/qwen3.6-plus:free",
    api_key = "dummy-key",
    top_n = 2L,
    request_fn = fake_request,
    search_fn = fake_search,
    sources = "smn",
    max_per_role = 2L
  )

  assessment <- out$assessments
  expect_equal(assessment$llm_decision[[1]], "request_new_term")
  expect_true(is.na(assessment$llm_selected_candidate_index[[1]]))
  expect_true(is.na(assessment$llm_selected_iri[[1]]))
  expect_match(assessment$llm_rationale[[1]], "escalated to request_new_term", fixed = TRUE)
  expect_equal(assessment$llm_escalated_from[[1]], "reject_shortlist")
  # No candidate is flagged as selected in the suggestions output.
  expect_false(any(isTRUE(out$suggestions$llm_selected)))
})

test_that("rejection escalation preserves distinct pre and post rationales", {
  target <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "catch_weight",
    code_value = NA_character_,
    dictionary_role = "variable",
    target_scope = "column",
    target_sdp_file = "column_dictionary.csv",
    target_sdp_field = "term_iri",
    search_query = "catch weight"
  )
  config <- list(provider = "openrouter", model = "openai/gpt-5.4-mini")
  pre <- metasalmon:::.ms_llm_review_empty_assessment(target, config)
  pre$llm_decision <- "reject_shortlist"
  pre$llm_rationale <- "Initial candidates describe individual fish."
  post <- pre
  post$llm_rationale <- "Retry candidates still describe individual fish."

  escalated <- metasalmon:::.ms_llm_escalate_unresolved_rejection(
    pre,
    list(assessment = post)
  )$assessment

  expect_match(
    escalated$llm_rationale,
    "Initial shortlist rejection: Initial candidates",
    fixed = TRUE
  )
  expect_match(
    escalated$llm_rationale,
    "Post-retry shortlist rejection: Retry candidates",
    fixed = TRUE
  )
})

test_that("LLM request_new_term stores ontology-gap metadata", {
  suggestions <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("CATCH_WEIGHT", "CATCH_WEIGHT"),
    column_label = c("Catch weight", "Catch weight"),
    column_description = c("Weight of catch", "Weight of catch"),
    column_role = c("measurement", "measurement"),
    code_value = c(NA_character_, NA_character_),
    dictionary_role = c("property", "property"),
    target_scope = c("column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("property_iri", "property_iri"),
    search_query = c("catch weight", "catch weight"),
    target_label = c("Weight of catch", "Weight of catch"),
    target_description = c("Weight of catch", "Weight of catch"),
    target_query_basis = c("label", "label"),
    target_query_context = c("ctx", "ctx"),
    label = c("Fish weight", "Fish mass"),
    iri = c("https://example.org/property/fish-weight", "https://example.org/property/fish-mass"),
    source = c("smn", "smn"),
    ontology = c("demo", "demo"),
    definition = c("Fish weight property", "Fish mass property"),
    match_type = c("label_partial", "label_partial"),
    score = c(0.84, 0.81)
  )

  out <- metasalmon:::.ms_assess_semantic_suggestions_llm(
    suggestions,
    provider = "openrouter",
    model = "qwen/qwen3.6-plus:free",
    api_key = "dummy-key",
    top_n = 2L,
    request_fn = function(messages, config) list(
      decision = "request_new_term",
      selected_candidate_index = NULL,
      confidence = 0.87,
      rationale = "Existing candidates are too individual-organism oriented.",
      missing_context = "",
      bundle_summary = "Total mass of organisms in catch.",
      suggested_label = "Catch mass",
      suggested_definition = "Total mass of organisms captured in a fishing or survey event.",
      suggested_namespace = "smn"
    ),
    search_fn = function(query, role, sources) suggestions[, c("label", "iri", "source", "ontology", "definition", "match_type", "score")],
    sources = "smn",
    max_per_role = 2L
  )

  assessment <- out$assessments[1, , drop = FALSE]
  expect_equal(assessment$llm_decision[[1]], "request_new_term")
  expect_equal(assessment$llm_new_term_label[[1]], "Catch mass")
  expect_equal(assessment$llm_new_term_namespace[[1]], "smn")
  expect_true(is.na(assessment$llm_selected_iri[[1]]))
})

test_that("apply_semantic_suggestions can use llm strategy with a confidence threshold", {
  dict <- test_spawner_dictionary(column_description = "Spawner abundance")

  suggestions <- tibble::tibble(
    column_name = c("spawner_count", "spawner_count"),
    dictionary_role = c("variable", "variable"),
    table_id = c("t1", "t1"),
    dataset_id = c("d1", "d1"),
    target_scope = c("column", "column"),
    target_sdp_file = c("column_dictionary.csv", "column_dictionary.csv"),
    target_sdp_field = c("term_iri", "term_iri"),
    iri = c("https://example.org/variable/alt", "https://example.org/variable/best"),
    label = c("Alternative variable", "Best variable"),
    llm_selected = c(FALSE, TRUE),
    llm_confidence = c(0.3, 0.96)
  )

  out <- apply_semantic_suggestions(
    dict,
    suggestions = suggestions,
    strategy = "llm",
    min_llm_confidence = 0.9,
    verbose = FALSE
  )

  expect_equal(out$term_iri[[1]], "https://example.org/variable/best")

  expect_error(
    apply_semantic_suggestions(
      dict,
      suggestions = suggestions[, setdiff(names(suggestions), "llm_selected")],
      strategy = "llm",
      verbose = FALSE
    ),
    "LLM-reviewed suggestions"
  )
})

test_that("infer_salmon_datapackage_artifacts forwards llm options into suggest_semantics", {
  captured <- NULL
  fake_suggest <- function(df, dict, ...) {
    captured <<- list(...)
    attr(dict, "semantic_suggestions") <- tibble::tibble()
    attr(dict, "semantic_llm_assessments") <- tibble::tibble()
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      infer_salmon_datapackage_artifacts(
        resources = list(main = tibble::tibble(spawner_count = c(1L, 2L))),
        dataset_id = "d1",
        seed_semantics = TRUE,
        llm_assess = TRUE,
        llm_provider = "openrouter",
        llm_model = "openai/gpt-oss-20b:free",
        llm_api_key = "dummy-key",
        llm_context_text = "Spawner context from inline note.",
        llm_top_n = 4L
      )
    },
    .package = "metasalmon"
  )

  expect_true(isTRUE(captured$llm_assess))
  expect_equal(captured$max_per_role, 4L)
  expect_equal(captured$llm_provider, "openrouter")
  expect_equal(captured$llm_model, "openai/gpt-oss-20b:free")
  expect_equal(captured$llm_api_key, "dummy-key")
  expect_equal(captured$llm_context_text, "Spawner context from inline note.")
  expect_equal(captured$llm_top_n, 4L)
})

test_that("LLM context files are parsed and chunked once per assessment run", {
  tmp <- withr::local_tempdir()
  context_path <- file.path(tmp, "context.md")
  writeLines(
    c(
      "# Context",
      "Spawner abundance and juvenile abundance are both described here.",
      "These notes should only be read and chunked once per run."
    ),
    context_path
  )

  dict <- tibble::tibble(
    dataset_id = c("d1", "d1"),
    table_id = c("t1", "t1"),
    column_name = c("spawner_count", "juvenile_count"),
    column_label = c("Spawner count", "Juvenile count"),
    column_description = c("Spawner abundance", "Juvenile abundance"),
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

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = c(paste(query, "best"), paste(query, "alt")),
      iri = c(
        paste0("https://example.org/", gsub("[^a-z]+", "-", tolower(query)), "/best"),
        paste0("https://example.org/", gsub("[^a-z]+", "-", tolower(query)), "/alt")
      ),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      role = c(role, role),
      match_type = c("label_partial", "label_partial"),
      definition = c("Best match", "Alt match"),
      score = c(0.9, 0.6)
    )
  }

  fake_request <- function(messages, config) {
    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.9,
      rationale = "Top candidate is fine.",
      missing_context = ""
    )
  }

  read_calls <- 0L
  chunk_calls <- 0L
  orig_context_text_from_file <- metasalmon:::.ms_context_text_from_file
  orig_chunk_context_text <- metasalmon:::.ms_chunk_context_text

  with_mocked_bindings(
    `.ms_context_text_from_file` = function(path) {
      read_calls <<- read_calls + 1L
      orig_context_text_from_file(path)
    },
    `.ms_chunk_context_text` = function(text, source, chunk_chars = 2200L, overlap_chars = 200L) {
      chunk_calls <<- chunk_calls + 1L
      orig_chunk_context_text(text, source, chunk_chars = chunk_chars, overlap_chars = overlap_chars)
    },
    {
      out <- suggest_semantics(
        NULL,
        dict,
        sources = "smn",
        max_per_role = 2,
        search_fn = fake_search,
        llm_assess = TRUE,
        llm_provider = "openrouter",
        llm_api_key = "dummy-key",
        llm_top_n = 2,
        llm_context_files = context_path,
        llm_request_fn = fake_request
      )

      expect_gt(nrow(attr(out, "semantic_llm_assessments")), 1L)
    },
    .package = "metasalmon"
  )

  expect_equal(read_calls, 1L)
  expect_equal(chunk_calls, 1L)
})

test_that("context chunk pool is collected once but scored per target", {
  pool <- tibble::tibble(
    source = c("context.md", "context.md"),
    chunk_id = c("context.md#1", "context.md#2"),
    chunk_text = c(
      "spawner abundance count population",
      "water temperature degree celsius"
    )
  )
  spawner_target <- tibble::tibble(
    search_query = "spawner abundance",
    target_label = "Spawner count",
    target_description = "Natural-origin spawner abundance estimate",
    column_label = "Spawner count",
    column_description = "Natural-origin spawner abundance estimate"
  )
  temperature_target <- tibble::tibble(
    search_query = "water temperature",
    target_label = "Water temperature",
    target_description = "Water temperature measurement",
    column_label = "Water temperature",
    column_description = "Water temperature measurement"
  )
  candidates <- tibble::tibble(
    label = "candidate",
    definition = "candidate definition"
  )

  spawner_chunks <- metasalmon:::.ms_prepare_context_chunks(
    target_row = spawner_target,
    candidate_rows = candidates,
    max_chunks = 1L,
    context_chunk_pool = pool
  )
  temperature_chunks <- metasalmon:::.ms_prepare_context_chunks(
    target_row = temperature_target,
    candidate_rows = candidates,
    max_chunks = 1L,
    context_chunk_pool = pool
  )

  expect_equal(spawner_chunks$chunk_id[[1]], "context.md#1")
  expect_equal(temperature_chunks$chunk_id[[1]], "context.md#2")
})

test_that("context files sharing a basename get disambiguated source labels", {
  dir_a <- withr::local_tempdir()
  dir_b <- withr::local_tempdir()
  path_a <- file.path(dir_a, "notes.md")
  path_b <- file.path(dir_b, "notes.md")
  writeLines("Alpha spawner abundance context", path_a)
  writeLines("Beta water temperature context", path_b)

  chunks <- metasalmon:::.ms_collect_context_chunks(context_files = c(path_a, path_b))
  sources <- unique(chunks$source)

  # Two distinct files must not collapse into a single "notes.md" source, and
  # their chunk ids must not collide.
  expect_length(sources, 2L)
  expect_equal(anyDuplicated(chunks$chunk_id), 0L)
  # The basename stays visible in each disambiguated label.
  expect_true(all(grepl("notes.md", sources, fixed = TRUE)))
})

test_that("inline context snippets retain separate chunk identities", {
  chunks <- metasalmon:::.ms_collect_context_chunks(
    context_text = c(
      "CATCH_COUNT is the number of fish in a catch.",
      "FORK_LENGTH_MM uses a measuring board protocol."
    )
  )

  expect_equal(nrow(chunks), 2L)
  expect_setequal(chunks$source, "inline_context")
  expect_equal(anyDuplicated(chunks$chunk_id), 0L)
  expect_true(all(grepl(
    "^inline_context\\[[12]\\]#1$",
    chunks$chunk_id
  )))
})

test_that("non-UTF-8 (Latin-1/Windows-1252) context files are decoded, not corrupted", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "field-notes.csv")
  # Write "...,Rio Fraser" with the i encoded as Windows-1252 byte 0xED (i-acute),
  # which is invalid UTF-8 on its own.
  con <- file(path, open = "wb")
  writeBin(as.raw(c(utf8ToInt("label,note\nspawners,R"), 0xED, utf8ToInt("o Fraser\n"))), con)
  close(con)

  res <- metasalmon:::.ms_context_text_from_file(path)
  expect_false(is.null(res))
  expect_true(validUTF8(res$text))
  expect_true(grepl("Río Fraser", res$text, fixed = TRUE))
})

test_that("context chunk scoring requires a pre-collected pool", {
  expect_error(
    metasalmon:::.ms_prepare_context_chunks(
      target_row = tibble::tibble(search_query = "spawner abundance"),
      candidate_rows = tibble::tibble(label = "Spawner abundance"),
      context_chunk_pool = NULL
    ),
    "requires a pre-collected context chunk pool"
  )
})

test_that("PDF context files either extract text or fail clearly when pdftools is unavailable", {
  tmp <- withr::local_tempdir()
  pdf_path <- file.path(tmp, "context.pdf")

  grDevices::pdf(pdf_path)
  plot.new()
  text(0.5, 0.5, "Spawner context PDF")
  grDevices::dev.off()

  if (requireNamespace("pdftools", quietly = TRUE)) {
    result <- metasalmon:::.ms_context_text_from_file(pdf_path)
    expect_true(is.list(result))
    expect_true(nzchar(result$text))
    expect_equal(result$source, "context.pdf")
  } else {
    expect_error(
      metasalmon:::.ms_context_text_from_file(pdf_path),
      "pdftools"
    )
  }
})

test_that("Excel context files either extract sheet text or fail clearly when readxl is unavailable", {
  testthat::skip_if_not_installed("openxlsx")

  tmp <- withr::local_tempdir()
  xlsx_path <- file.path(tmp, "context.xlsx")

  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "dictionary")
  openxlsx::writeData(
    wb,
    "dictionary",
    tibble::tibble(
      field = c("column_name", "column_description"),
      value = c("spawner_count", "Spawner abundance estimate")
    )
  )
  openxlsx::addWorksheet(wb, "notes")
  openxlsx::writeData(
    wb,
    "notes",
    tibble::tibble(
      section = "overview",
      text = "Spawner abundance counts are summarized by population and year."
    )
  )
  openxlsx::saveWorkbook(wb, xlsx_path, overwrite = TRUE)

  if (requireNamespace("readxl", quietly = TRUE)) {
    result <- metasalmon:::.ms_context_text_from_file(xlsx_path)
    expect_true(is.list(result))
    expect_equal(result$source, "context.xlsx")
    expect_match(result$text, "Sheet: dictionary", fixed = TRUE)
    expect_match(result$text, "Spawner abundance counts are summarized", fixed = TRUE)
  } else {
    expect_error(
      metasalmon:::.ms_context_text_from_file(xlsx_path),
      "readxl"
    )
  }
})

test_that("HTML context files are converted to plain text", {
  tmp <- withr::local_tempdir()
  html_path <- file.path(tmp, "context.html")

  writeLines(
    c(
      "<html><head><title>Example</title><style>.hidden{display:none;}</style></head>",
      "<body>",
      "<h1>Trawl biosample dictionary</h1>",
      "<p>spawner_count = estimated number of spawners</p>",
      "<script>console.log('ignore me')</script>",
      "</body></html>"
    ),
    html_path
  )

  result <- metasalmon:::.ms_context_text_from_file(html_path)
  expect_true(is.list(result))
  expect_equal(result$source, "context.html")
  expect_match(result$text, "Trawl biosample dictionary", fixed = TRUE)
  expect_match(result$text, "spawner_count = estimated number of spawners", fixed = TRUE)
  expect_false(grepl("ignore me", result$text, fixed = TRUE))
})

test_that("R Markdown context files keep prose and code while dropping fences/front matter", {
  tmp <- withr::local_tempdir()
  rmd_path <- file.path(tmp, "context.Rmd")

  writeLines(
    c(
      "---",
      "title: 'Trawl dictionary'",
      "output: html_document",
      "---",
      "",
      "Spawner abundance is estimated per tow.",
      "",
      "```{r}",
      "semantic_hint <- 'estimated number of spawners'",
      "summary(semantic_hint)",
      "```",
      "",
      "Method codes describe the field protocol."
    ),
    rmd_path
  )

  result <- metasalmon:::.ms_context_text_from_file(rmd_path)
  expect_true(is.list(result))
  expect_equal(result$source, "context.Rmd")
  expect_match(result$text, "Spawner abundance is estimated per tow.", fixed = TRUE)
  expect_match(result$text, "Method codes describe the field protocol.", fixed = TRUE)
  expect_match(result$text, "semantic_hint <- 'estimated number of spawners'", fixed = TRUE)
  expect_false(grepl("```", result$text, fixed = TRUE))
  expect_false(grepl("title:", result$text, fixed = TRUE))
})

test_that("Quarto context files keep prose and code while dropping fences/front matter", {
  tmp <- withr::local_tempdir()
  qmd_path <- file.path(tmp, "context.qmd")

  writeLines(
    c(
      "---",
      "title: 'Trawl dictionary'",
      "format: html",
      "---",
      "",
      "Tow-level counts are recorded here.",
      "",
      "```{r}",
      "semantic_hint <- 'estimated number of spawners'",
      "```"
    ),
    qmd_path
  )

  result <- metasalmon:::.ms_context_text_from_file(qmd_path)
  expect_true(is.list(result))
  expect_equal(result$source, "context.qmd")
  expect_match(result$text, "Tow-level counts are recorded here.", fixed = TRUE)
  expect_match(result$text, "semantic_hint <- 'estimated number of spawners'", fixed = TRUE)
  expect_false(grepl("```", result$text, fixed = TRUE))
  expect_false(grepl("format:", result$text, fixed = TRUE))
})

test_that("R script context files preserve code and comments", {
  tmp <- withr::local_tempdir()
  r_path <- file.path(tmp, "context.R")

  writeLines(
    c(
      "# estimated number of spawners",
      "semantic_hint <- 'estimated number of spawners'"
    ),
    r_path
  )

  result <- metasalmon:::.ms_context_text_from_file(r_path)
  expect_true(is.list(result))
  expect_equal(result$source, "context.R")
  expect_match(result$text, "# estimated number of spawners", fixed = TRUE)
  expect_match(result$text, "semantic_hint <- 'estimated number of spawners'", fixed = TRUE)
})

test_that("DOCX context files are converted to plain text", {
  tmp <- withr::local_tempdir()
  docx_path <- file.path(tmp, "context.docx")
  docx_b64 <- paste0(
    "UEsDBBQAAAAIAGmFglzXeYTq8QAAALgBAAATAAAAW0NvbnRlbnRfVHlwZXNdLnhtbH2QzU7DMBCE730Ky9cqccoBIZSkB36OwKE8wMreJFb9J69b2rdn00KREOVozXwz62nXB+/EHjPZGDq5qhspMOhobBg7+b55ru6koALBgIsBO3lEkut+0W6OCUkwHKiTUynpXinSE3qgOiYMrAwxeyj8zKNKoLcworppmlulYygYSlXmDNkvhGgfcYCdK+LpwMr5loyOpHg4e+e6TkJKzmoorKt9ML+Kqq+SmsmThyabaMkGqa6VzOL1jh/0lSfK1qB4g1xewLNRfcRslIl65xmu/0/649o4DFbjhZ/TUo4aiXh77+qL4sGG71+06jR8/wlQSwMEFAAAAAgAaYWCXCAbhuqyAAAALgEAAAsAAABfcmVscy8ucmVsc43Puw6CMBQG4J2naM4uBQdjDIXFmLAafICmPZRGeklbL7y9HRzEODie23fyN93TzOSOIWpnGdRlBQStcFJbxeAynDZ7IDFxK/nsLDJYMELXFs0ZZ57yTZy0jyQjNjKYUvIHSqOY0PBYOo82T0YXDE+5DIp6Lq5cId1W1Y6GTwPagpAVS3rJIPSyBjIsHv/h3ThqgUcnbgZt+vHlayPLPChMDB4uSCrf7TKzQHNKuorZvgBQSwMEFAAAAAgAaYWCXClsz4HPAAAAQgEAABEAAAB3b3JkL2RvY3VtZW50LnhtbG1PMW7DMAzc8wpCeyO3Q1EYtrP1BelcyBKTCLBIgZTr+veV0nbLcrjDkcfjcPpOC3yhaGQazfOxM4DkOUS6jubj/P70ZkCLo+AWJhzNjmpO02HY+sB+TUgFagJpv43mVkrurVV/w+T0yBmpeheW5EqVcrUbS8jCHlXrgbTYl657tclFMtMBoKbOHPZG7yJPFaRBmc7itgXmyOpSXhBC9KV2drIPtvkN5Y754b5mtxHKp+e1dh4BtcTaCwPQmmYU4Av8zejDxEZ+2zX2//30A1BLAQIUAxQAAAAIAGmFglzXeYTq8QAAALgBAAATAAAAAAAAAAAAAACAAQAAAABbQ29udGVudF9UeXBlc10ueG1sUEsBAhQDFAAAAAgAaYWCXCAbhuqyAAAALgEAAAsAAAAAAAAAAAAAAIABIgEAAF9yZWxzLy5yZWxzUEsBAhQDFAAAAAgAaYWCXClsz4HPAAAAQgEAABEAAAAAAAAAAAAAAIAB/QEAAHdvcmQvZG9jdW1lbnQueG1sUEsFBgAAAAADAAMAuQAAAPsCAAAAAA=="
  )
  writeBin(jsonlite::base64_dec(docx_b64), docx_path)

  result <- metasalmon:::.ms_context_text_from_file(docx_path)
  expect_true(is.list(result))
  expect_equal(result$source, "context.docx")
  expect_match(result$text, "Trawl biosample dictionary", fixed = TRUE)
  expect_match(result$text, "spawner_count = estimated number of spawners", fixed = TRUE)
})

test_that("unsupported context files warn without cli interpolation errors", {
  tmp <- withr::local_tempdir()
  doc_path <- file.path(tmp, "context.doc")
  writeLines("not really a doc", doc_path)

  expect_warning(
    result <- metasalmon:::.ms_context_text_from_file(doc_path),
    "Skipping unsupported context file"
  )
  expect_null(result)
})

test_that("chapi/mistral review can use mixed context files across dataset, table, column, and code targets", {
  testthat::skip_if_not_installed("openxlsx")
  testthat::skip_if_not_installed("readxl")
  testthat::skip_if_not_installed("pdftools")

  tmp <- withr::local_tempdir()
  md_path <- file.path(tmp, "context.md")
  csv_path <- file.path(tmp, "context.csv")
  xlsx_path <- file.path(tmp, "context.xlsx")
  pdf_path <- file.path(tmp, "context.pdf")

  writeLines(
    c(
      "# Monitoring context",
      "Spawner abundance and method codes are summarized by station and year.",
      "Use the package metadata to review dataset keywords and table observation units."
    ),
    md_path
  )

  readr::write_csv(
    tibble::tibble(
      field = c("dataset_keywords", "observation_unit", "method_code"),
      note = c(
        "salmon monitoring keywords",
        "station visit observation",
        "field method vocabulary"
      )
    ),
    csv_path,
    na = ""
  )

  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "dictionary")
  openxlsx::writeData(
    wb,
    "dictionary",
    tibble::tibble(
      column_name = c("count", "method_code"),
      description = c("Spawner abundance count", "Field method code")
    )
  )
  openxlsx::addWorksheet(wb, "dataset")
  openxlsx::writeData(
    wb,
    "dataset",
    tibble::tibble(
      title = "Spawner monitoring package",
      description = "Dataset keywords should reflect salmon monitoring and station visits."
    )
  )
  openxlsx::saveWorkbook(wb, xlsx_path, overwrite = TRUE)

  grDevices::pdf(pdf_path)
  plot.new()
  text(0.5, 0.6, "Spawner monitoring technical note")
  text(0.5, 0.4, "Method codes, observation units, and dataset keywords are described here.")
  grDevices::dev.off()

  resources <- list(
    visits = tibble::tibble(
      station_id = c("S1", "S2", "S3"),
      visit_year = c(2024L, 2024L, 2025L),
      count = c(12L, 18L, 9L),
      method_code = factor(c("trap", "visual", "trap"))
    )
  )

  seed_dataset_meta <- tibble::tibble(
    dataset_id = "demo-dataset",
    title = "Spawner monitoring package",
    description = "Station visit summaries for salmon monitoring.",
    creator = "Demo team",
    contact_name = "Demo contact",
    contact_email = "demo@example.org",
    license = "Open Government Licence - Canada",
    spec_version = "sdp-0.1.0",
    keywords = NA_character_,
    temporal_start = NA_character_,
    temporal_end = NA_character_
  )

  seed_table_meta <- tibble::tibble(
    dataset_id = "demo-dataset",
    table_id = "visits",
    file_name = "visits.csv",
    table_label = "Spawner monitoring visits",
    description = "Each row is a station visit observation with a salmon count and method code.",
    observation_unit = "station visit observation",
    observation_unit_iri = NA_character_,
    primary_key = NA_character_
  )

  artifacts <- infer_salmon_datapackage_artifacts(
    resources = resources,
    dataset_id = "demo-dataset",
    table_id = "visits",
    seed_semantics = FALSE,
    seed_table_meta = seed_table_meta,
    seed_dataset_meta = seed_dataset_meta,
    semantic_code_scope = "all"
  )

  fake_search <- test_shortlist_search

  seen_messages <- character()
  fake_request <- function(messages, config) {
    seen_messages <<- c(seen_messages, messages[[2]]$content)
    expect_equal(config$provider, "chapi")
    expect_equal(config$model, "ollama2.mistral:7b")

    list(
      decision = "accept",
      selected_candidate_index = 1,
      confidence = 0.87,
      rationale = "The mixed context bundle supports the first candidate.",
      missing_context = ""
    )
  }

  out <- suggest_semantics(
    df = artifacts$resources,
    dict = artifacts$dict,
    codes = artifacts$codes,
    table_meta = artifacts$table_meta,
    dataset_meta = artifacts$dataset_meta,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "chapi",
    llm_model = "ollama2.mistral:7b",
    llm_api_key = "dummy-key",
    llm_context_files = c(md_path, csv_path, xlsx_path, pdf_path),
    llm_request_fn = fake_request
  )

  suggestions <- attr(out, "semantic_suggestions")
  assessments <- attr(out, "semantic_llm_assessments")

  expect_true(all(c("column_dictionary.csv", "codes.csv", "tables.csv", "dataset.csv") %in% unique(suggestions$target_sdp_file)))
  expect_true(all(assessments$llm_provider == "chapi"))
  expect_true(all(assessments$llm_model == "ollama2.mistral:7b"))
  expect_true(any(grepl("context.md", assessments$llm_context_sources, fixed = TRUE)))
  expect_true(any(grepl("context.csv", assessments$llm_context_sources, fixed = TRUE)))
  expect_true(any(grepl("context.xlsx", assessments$llm_context_sources, fixed = TRUE)))
  expect_true(any(grepl("context.pdf", assessments$llm_context_sources, fixed = TRUE)))
  expect_true(length(seen_messages) >= 4L)
})

test_that("create_sdp auto-writes LLM-selected IRIs with REVIEW prefix", {
  tmp <- withr::local_tempdir()
  resources <- list(main = tibble::tibble(spawner_count = c(1L, 2L)))
  fake_suggest <- function(df, dict, ...) {
    suggestions <- tibble::tibble(
      dataset_id = "demo",
      table_id = "main",
      column_name = "spawner_count",
      code_value = NA_character_,
      dictionary_role = "variable",
      target_scope = "column",
      target_sdp_file = "column_dictionary.csv",
      target_sdp_field = "term_iri",
      search_query = "spawner abundance",
      target_label = "Spawner count",
      target_description = "Spawner abundance",
      target_query_basis = "label",
      target_query_context = "demo",
      label = "Spawner abundance",
      iri = "https://w3id.org/smn/SpawnerAbundance",
      source = "smn",
      ontology = "smn",
      definition = "Spawner abundance term",
      score = 0.95,
      llm_provider = "openai",
      llm_model = "gpt-4.1-mini",
      llm_decision = "accept",
      llm_confidence = 0.93,
      llm_selected_candidate_index = 1L,
      llm_selected_iri = "https://w3id.org/smn/SpawnerAbundance",
      llm_selected_label = "Spawner abundance",
      llm_rationale = "Best semantic fit.",
      llm_missing_context = NA_character_,
      llm_context_sources = NA_character_,
      llm_error = NA_character_,
      llm_candidate_rank = 1L,
      llm_selected = TRUE
    )
    attr(dict, "semantic_suggestions") <- suggestions
    attr(dict, "semantic_llm_assessments") <- tibble::tibble()
    dict
  }

  with_mocked_bindings(
    suggest_semantics = fake_suggest,
    {
      pkg_path <- create_sdp(
        resources,
        path = file.path(tmp, "pkg-llm-review"),
        dataset_id = "demo",
        table_id = "main",
        seed_semantics = TRUE,
        llm_assess = TRUE,
        check_updates = FALSE,
        overwrite = TRUE
      )

      dict_written <- readr::read_csv(file.path(pkg_path, "metadata", "column_dictionary.csv"), show_col_types = FALSE)
      review_txt <- paste(readLines(file.path(pkg_path, "README-review.txt"), warn = FALSE), collapse = "\n")

      expect_equal(dict_written$term_iri[[1]], "REVIEW: https://w3id.org/smn/SpawnerAbundance")
      expect_match(review_txt, "REVIEW:", fixed = TRUE)
      expect_match(review_txt, "a draft this package wrote for you", fixed = TRUE)
      expect_match(review_txt, "salmon-domain-ontology/issues/new/choose", fixed = TRUE)
    },
    .package = "metasalmon"
  )
})

test_that("HTML, PDF, DOCX, R Markdown, Quarto, and R context files can materially change LLM-selected metadata", {
  testthat::skip_if_not_installed("pdftools")

  tmp <- withr::local_tempdir()
  resources <- list(main = tibble::tibble(count = c(1L, 2L)))
  hint_phrase <- "estimated number of spawners"

  fake_search <- function(query, role, sources) {
    tibble::tibble(
      label = c(paste("Generic", role), paste("Spawner", role)),
      iri = c(
        paste0("https://example.org/", role, "/generic"),
        paste0("https://example.org/", role, "/spawner")
      ),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      role = c(role, role),
      match_type = c("label_partial", "label_partial"),
      definition = c("Generic candidate", "Spawner-specific candidate"),
      score = c(0.91, 0.89)
    )
  }

  fake_request <- function(messages, config) {
    text <- paste(vapply(messages, function(msg) paste(msg$content, collapse = "\n"), character(1L)), collapse = "\n\n")
    use_spawner <- grepl(hint_phrase, text, fixed = TRUE)
    list(
      decision = "accept",
      selected_candidate_index = if (use_spawner) 2L else 1L,
      confidence = 0.95,
      rationale = if (use_spawner) "Context identifies a spawner-specific semantic." else "No context hint detected.",
      missing_context = ""
    )
  }

  write_docx <- function(path) {
    docx_b64 <- paste0(
      "UEsDBBQAAAAIAGmFglzXeYTq8QAAALgBAAATAAAAW0NvbnRlbnRfVHlwZXNdLnhtbH2QzU7DMBCE730Ky9cqccoBIZSkB36OwKE8wMreJFb9J69b2rdn00KREOVozXwz62nXB+/EHjPZGDq5qhspMOhobBg7+b55ru6koALBgIsBO3lEkut+0W6OCUkwHKiTUynpXinSE3qgOiYMrAwxeyj8zKNKoLcworppmlulYygYSlXmDNkvhGgfcYCdK+LpwMr5loyOpHg4e+e6TkJKzmoorKt9ML+Kqq+SmsmThyabaMkGqa6VzOL1jh/0lSfK1qB4g1xewLNRfcRslIl65xmu/0/649o4DFbjhZ/TUo4aiXh77+qL4sGG71+06jR8/wlQSwMEFAAAAAgAaYWCXCAbhuqyAAAALgEAAAsAAABfcmVscy8ucmVsc43Puw6CMBQG4J2naM4uBQdjDIXFmLAafICmPZRGeklbL7y9HRzEODie23fyN93TzOSOIWpnGdRlBQStcFJbxeAynDZ7IDFxK/nsLDJYMELXFs0ZZ57yTZy0jyQjNjKYUvIHSqOY0PBYOo82T0YXDE+5DIp6Lq5cId1W1Y6GTwPagpAVS3rJIPSyBjIsHv/h3ThqgUcnbgZt+vHlayPLPChMDB4uSCrf7TKzQHNKuorZvgBQSwMEFAAAAAgAaYWCXClsz4HPAAAAQgEAABEAAAB3b3JkL2RvY3VtZW50LnhtbG1PMW7DMAzc8wpCeyO3Q1EYtrP1BelcyBKTCLBIgZTr+veV0nbLcrjDkcfjcPpOC3yhaGQazfOxM4DkOUS6jubj/P70ZkCLo+AWJhzNjmpO02HY+sB+TUgFagJpv43mVkrurVV/w+T0yBmpeheW5EqVcrUbS8jCHlXrgbTYl657tclFMtMBoKbOHPZG7yJPFaRBmc7itgXmyOpSXhBC9KV2drIPtvkN5Y754b5mtxHKp+e1dh4BtcTaCwPQmmYU4Av8zejDxEZ+2zX2//30A1BLAQIUAxQAAAAIAGmFglzXeYTq8QAAALgBAAATAAAAAAAAAAAAAACAAQAAAABbQ29udGVudF9UeXBlc10ueG1sUEsBAhQDFAAAAAgAaYWCXCAbhuqyAAAALgEAAAsAAAAAAAAAAAAAAIABIgEAAF9yZWxzLy5yZWxzUEsBAhQDFAAAAAgAaYWCXClsz4HPAAAAQgEAABEAAAAAAAAAAAAAAIAB/QEAAHdvcmQvZG9jdW1lbnQueG1sUEsFBgAAAAADAAMAuQAAAPsCAAAAAA=="
    )
    writeBin(jsonlite::base64_dec(docx_b64), path)
  }

  writers <- list(
    html = function(path) writeLines(c("<html><body>", sprintf("<p>%s</p>", hint_phrase), "</body></html>"), path),
    pdf = function(path) { grDevices::pdf(path); plot.new(); text(0.5, 0.5, hint_phrase); grDevices::dev.off() },
    docx = write_docx,
    rmd = function(path) writeLines(c("---", "title: 'hint'", "output: html_document", "---", "", "```{r}", sprintf("semantic_hint <- '%s'", hint_phrase), "```"), path),
    qmd = function(path) writeLines(c("---", "title: 'hint'", "format: html", "---", "", "```{r}", sprintf("semantic_hint <- '%s'", hint_phrase), "```"), path),
    r = function(path) writeLines(c(sprintf("# %s", hint_phrase), sprintf("semantic_hint <- '%s'", hint_phrase)), path)
  )

  run_case <- function(case_name, context_path = NULL) {
    pkg_path <- file.path(tmp, paste0("pkg-", case_name))
    create_sdp(
      resources,
      path = pkg_path,
      dataset_id = paste0("demo-", case_name),
      table_id = "main",
      seed_semantics = TRUE,
      llm_assess = TRUE,
      llm_provider = "chapi",
      llm_api_key = "dummy-key",
      llm_context_files = context_path,
      llm_request_fn = fake_request,
      check_updates = FALSE,
      overwrite = TRUE
    )
    dict_written <- readr::read_csv(file.path(pkg_path, "metadata", "column_dictionary.csv"), show_col_types = FALSE)
    suggestions_written <- readr::read_csv(file.path(pkg_path, "semantic_suggestions.csv"), show_col_types = FALSE)
    list(dict = dict_written, suggestions = suggestions_written)
  }

  with_mocked_bindings(
    find_terms = fake_search,
    {
      baseline <- run_case("baseline")
      expect_equal(baseline$dict$term_iri[[1]], "REVIEW: https://example.org/variable/generic")

      for (ext in names(writers)) {
        context_path <- file.path(tmp, paste0("context.", ext))
        writers[[ext]](context_path)
        out <- run_case(ext, context_path)
        selected <- out$suggestions[
          out$suggestions$column_name == "count" &
            out$suggestions$dictionary_role == "variable" &
            !is.na(out$suggestions$llm_selected) & out$suggestions$llm_selected,
          , drop = FALSE
        ]
        expect_equal(out$dict$term_iri[[1]], "REVIEW: https://example.org/variable/spawner")
        expect_true(nrow(selected) >= 1L)
        expect_true(any(grepl(basename(context_path), selected$llm_context_sources, fixed = TRUE)))
      }
    },
    .package = "metasalmon"
  )
})

test_that("validate_dictionary keeps strong non-strict warnings for direct review markers and gaps", {
  dict_with_review <- test_dictionary(
    dataset_id = "demo",
    table_id = "main",
    column_name = "spawner_count",
    column_label = "Spawner count",
    column_description = "Spawner abundance",
    column_role = "measurement",
    value_type = "integer",
    required = TRUE,
    term_iri = "REVIEW: https://w3id.org/smn/SpawnerAbundance",
    property_iri = "https://w3id.org/smn/SpawnerAbundance",
    entity_iri = "https://w3id.org/smn/Spawner",
    unit_iri = "https://qudt.org/vocab/unit/NUM",
    unit_label = "count",
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  dict_with_missing <- test_dictionary(
    dataset_id = "demo",
    table_id = "main",
    column_name = "spawner_count",
    column_label = "Spawner count",
    column_description = "Spawner abundance",
    column_role = "measurement",
    value_type = "integer",
    required = TRUE,
    term_iri = NA_character_,
    property_iri = NA_character_,
    entity_iri = NA_character_,
    unit_iri = NA_character_,
    unit_label = "count",
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  expect_warning(
    validate_dictionary(dict_with_review, require_iris = FALSE),
    "REVIEW-prefixed IRI values were found"
  )
  expect_warning(
    validate_dictionary(dict_with_missing, require_iris = FALSE),
    "definitely should fill those out"
  )
})

test_that("validate_dictionary fails final validation when REVIEW-prefixed IRIs remain", {
  dict <- test_dictionary(
    dataset_id = "demo",
    table_id = "main",
    column_name = "spawner_count",
    column_label = "Spawner count",
    column_description = "Spawner abundance",
    column_role = "measurement",
    value_type = "integer",
    required = TRUE,
    term_iri = "REVIEW: https://w3id.org/smn/SpawnerAbundance",
    property_iri = "https://w3id.org/smn/SpawnerAbundance",
    entity_iri = "https://w3id.org/smn/Spawner",
    unit_iri = "https://qudt.org/vocab/unit/NUM",
    unit_label = "count",
    constraint_iri = NA_character_,
    statistical_modifier_iri = NA_character_
  )

  expect_error(
    validate_dictionary(dict, require_iris = TRUE),
    "REVIEW-prefixed IRI"
  )
})

test_that("weak LLM shortlist review triggers one bounded alternate-query pass", {
  search_calls <- character()
  request_calls <- 0L

  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "fish_total",
    column_label = "Fish total",
    column_description = "Total fish observed",
    column_role = "measurement",
    value_type = "integer",
    unit_label = "count",
    unit_iri = "https://qudt.org/vocab/unit/NUM",
    term_iri = NA_character_,
    property_iri = "https://example.org/property/count",
    entity_iri = "https://example.org/entity/fish",
    constraint_iri = "https://example.org/constraint/all",
    statistical_modifier_iri = "https://example.org/modifier/total"
  )

  fake_search <- function(query, role, sources) {
    search_calls <<- c(search_calls, paste(role, query, sep = "::"))

    if (identical(query, "count")) {
      return(tibble::tibble(
        label = c("Count", "Observation count"),
        iri = c("https://example.org/count", "https://example.org/observation-count"),
        source = c("smn", "smn"),
        ontology = c("demo", "demo"),
        role = c(role, role),
        match_type = c("label_partial", "label_partial"),
        definition = c("Generic count concept", "Count of observations"),
        score = c(0.55, 0.5)
      ))
    }

    if (identical(query, "fish abundance")) {
      return(tibble::tibble(
        label = c("Fish abundance", "Fish total count"),
        iri = c("https://example.org/fish-abundance", "https://example.org/fish-total-count"),
        source = c("smn", "smn"),
        ontology = c("demo", "demo"),
        role = c(role, role),
        match_type = c("label_exact", "label_partial"),
        definition = c("Abundance of fish", "Total fish count"),
        score = c(0.98, 0.72)
      ))
    }

    tibble::tibble()
  }

  fake_request <- function(messages, config) {
    request_calls <<- request_calls + 1L

    if (request_calls == 1L) {
      return(list(
        bundle_summary = "A fish abundance measurement.",
        assessments = list(list(
          dictionary_role = "variable",
          decision = "retry_search",
          selected_candidate_id = NULL,
          confidence = 0.31,
          rationale = "The shortlist is too generic.",
          missing_context = "A species-specific abundance phrase would help.",
          retry_query = "fish abundance",
          suggested_label = NULL,
          suggested_definition = NULL,
          suggested_namespace = NULL
        ))
      ))
    }

    list(
      bundle_summary = "A fish abundance measurement.",
      assessments = list(list(
        dictionary_role = "variable",
        decision = "accept",
        selected_candidate_id = "smn::https://example.org/fish-abundance",
        confidence = 0.93,
        rationale = "Fish abundance is the best retrieved match.",
        missing_context = "",
        retry_query = NULL,
        suggested_label = NULL,
        suggested_definition = NULL,
        suggested_namespace = NULL
      ))
    )
  }

  out <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "openrouter",
    llm_api_key = "dummy-key",
    llm_top_n = 2,
    llm_request_fn = fake_request
  )

  suggestions <- attr(out, "semantic_suggestions")
  assessments <- attr(out, "semantic_llm_assessments")

  expect_equal(search_calls, c("variable::count", "variable::fish abundance"))
  expect_equal(request_calls, 2L)
  expect_true(any(suggestions$retrieval_pass == 2L))
  expect_true(any(suggestions$llm_selected))
  expect_equal(
    suggestions$iri[suggestions$llm_selected][[1]],
    "https://example.org/fish-abundance"
  )
  expect_true(isTRUE(assessments$llm_exploration_used[[1]]))
  expect_equal(assessments$llm_exploration_queries[[1]], "fish abundance")
  expect_equal(assessments$llm_selected_iri[[1]], "https://example.org/fish-abundance")
})

test_that("strong LLM shortlist acceptance skips bounded exploration", {
  search_calls <- character()
  request_calls <- 0L

  dict <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "fish_total",
    column_label = "Fish total",
    column_description = "Total fish observed",
    column_role = "measurement",
    value_type = "integer",
    unit_label = "count",
    unit_iri = "https://qudt.org/vocab/unit/NUM",
    term_iri = NA_character_,
    property_iri = "https://example.org/property/count",
    entity_iri = "https://example.org/entity/fish",
    constraint_iri = "https://example.org/constraint/all",
    statistical_modifier_iri = "https://example.org/modifier/total"
  )

  fake_search <- function(query, role, sources) {
    search_calls <<- c(search_calls, paste(role, query, sep = "::"))
    tibble::tibble(
      label = c("Count", "Fish count"),
      iri = c("https://example.org/count", "https://example.org/fish-count"),
      source = c("smn", "smn"),
      ontology = c("demo", "demo"),
      role = c(role, role),
      match_type = c("label_exact", "label_partial"),
      definition = c("Count concept", "Fish count concept"),
      score = c(0.96, 0.88)
    )
  }

  fake_request <- function(messages, config) {
    request_calls <<- request_calls + 1L
    list(
      bundle_summary = "A fish count measurement.",
      assessments = list(list(
        dictionary_role = "variable",
        decision = "accept",
        selected_candidate_id = "smn::https://example.org/count",
        confidence = 0.91,
        rationale = "The first shortlist is already good enough.",
        missing_context = "",
        retry_query = NULL,
        suggested_label = NULL,
        suggested_definition = NULL,
        suggested_namespace = NULL
      ))
    )
  }

  out <- suggest_semantics(
    NULL,
    dict,
    sources = "smn",
    max_per_role = 2,
    search_fn = fake_search,
    llm_assess = TRUE,
    llm_provider = "openrouter",
    llm_api_key = "dummy-key",
    llm_top_n = 2,
    llm_request_fn = fake_request
  )

  suggestions <- attr(out, "semantic_suggestions")
  assessments <- attr(out, "semantic_llm_assessments")

  expect_equal(search_calls, c("variable::count"))
  expect_equal(request_calls, 1L)
  expect_true(all(suggestions$retrieval_pass == 1L))
  expect_false(isTRUE(assessments$llm_exploration_used[[1]]))
  expect_true(is.na(assessments$llm_exploration_queries[[1]]))
})

test_that("the default providers retry, and honour Retry-After", {
  # The default limit was 1 attempt, so `attempt >= attempts` was true on the
  # first pass and `.ms_llm_is_retryable_error()` was never consulted: a 429 or
  # a 503 failed the whole review on the first try, after the user had already
  # paid for every preceding request.
  config <- metasalmon:::.ms_llm_resolve_config(
    provider = "openai", model = "gpt-4o", api_key = "dummy-key"
  )
  expect_gt(metasalmon:::.ms_llm_retry_limit(config), 1L)

  attempts <- 0L
  retrying <- metasalmon:::.ms_llm_resolve_config(
    provider = "openai", model = "gpt-4o", api_key = "dummy-key",
    request_fn = function(messages, config) {
      attempts <<- attempts + 1L
      if (attempts == 1L) stop("HTTP 429 Too Many Requests.")
      list(decision = "accept", selected_candidate_index = 1, confidence = 0.9,
           rationale = "Recovered.", missing_context = "")
    }
  )
  result <- metasalmon:::.ms_llm_request_with_retries(
    messages = list(list(role = "user", content = "test")), config = retrying
  )
  expect_equal(attempts, 2L)
  expect_equal(result$decision, "accept")
})

test_that("Retry-After is parsed in both wire formats and capped", {
  # A server that sends Retry-After is stating the rate-limit window; retrying
  # on a fixed 0.5s backoff instead is how a 429 becomes a ban.
  rate_limited <- function(header) {
    structure(
      class = c("httr2_http_429", "httr2_http", "rlang_error", "error", "condition"),
      list(
        message = "HTTP 429 Too Many Requests.",
        resp = structure(class = "httr2_response", list(headers = header))
      )
    )
  }

  expect_equal(metasalmon:::.ms_llm_retry_after_seconds(rate_limited(list(`Retry-After` = "30"))), 30)

  # HTTP-date form.
  soon <- format(Sys.time() + 45, "%a, %d %b %Y %H:%M:%S GMT", tz = "GMT")
  dated <- metasalmon:::.ms_llm_retry_after_seconds(rate_limited(list(`Retry-After` = soon)))
  expect_true(dated > 30 && dated <= 46)

  # A multi-minute demand is capped rather than silently blocking the review.
  expect_equal(metasalmon:::.ms_llm_retry_wait_seconds(rate_limited(list(`Retry-After` = "600")), 1), 60)

  # No header, and no response at all, both fall back to bounded backoff.
  expect_true(is.na(metasalmon:::.ms_llm_retry_after_seconds(simpleError("boom"))))
  backoff <- metasalmon:::.ms_llm_retry_wait_seconds(rate_limited(list()), 2)
  expect_true(backoff >= 1 && backoff <= 1.5)
})

test_that("HTTP dates parse independently of LC_TIME", {
  # `strptime("%a ... %b ...")` matches localized names, but an HTTP date always
  # carries English ones. Under a non-English LC_TIME a valid Retry-After date
  # parsed to NA and fell through to the sub-second backoff, retrying well
  # inside the provider's stated window.
  old_locale <- Sys.getlocale("LC_TIME")
  on.exit(Sys.setlocale("LC_TIME", old_locale), add = TRUE)
  applied <- suppressWarnings(Sys.setlocale("LC_TIME", "fr_FR.UTF-8"))
  skip_if(!nzchar(applied), "no non-English LC_TIME available on this machine")

  parsed <- metasalmon:::.ms_parse_http_date("Mon, 11 Aug 2026 12:00:00 GMT")
  expect_false(is.na(parsed))
  expect_identical(format(parsed, "%Y-%m-%dT%H:%M:%S", tz = "GMT"), "2026-08-11T12:00:00")

  # Malformed input still degrades to bounded backoff rather than erroring.
  expect_true(is.na(metasalmon:::.ms_parse_http_date("not a date")))
})

test_that("B-591: the text of a fractional index in the record does not follow the session", {
  # The message goes to `llm_error` in `review/semantic-llm-assessments.csv`.
  candidates <- data.frame(iri = c("https://example.org/a", "https://example.org/b"))
  refuse <- function(index) {
    cli::ansi_strip(conditionMessage(expect_error(
      .ms_validate_llm_assessment(
        list(decision = "accept", confidence = 0.9, selected_candidate_index = index),
        candidates
      )
    )))
  }
  # The text of a session with the default options, which the record always
  # had in such a session.
  expect_match(refuse(1.5), "must be a whole number, not 1.5.", fixed = TRUE)
  expect_match(refuse(0.00001), "must be a whole number, not 1e-05.", fixed = TRUE)
  expect_match(refuse(1 / 3), "must be a whole number, not 0.333333333333333.", fixed = TRUE)
  # Under these options the texts were "1,5e+00" and "1e-05".
  withr::local_options(OutDec = ",", scipen = -9)
  expect_match(refuse(1.5), "must be a whole number, not 1.5.", fixed = TRUE)
  expect_match(refuse(0.00001), "must be a whole number, not 1e-05.", fixed = TRUE)
})
