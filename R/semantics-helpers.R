.ms_semantic_split_role_hints <- function(x) {
  if (is.null(x) || length(x) == 0) {
    return(character())
  }
  hints <- trimws(unlist(strsplit(as.character(x), "\\|", fixed = FALSE)))
  hints[nzchar(hints)]
}

.ms_semantic_role_hint_status <- function(role, role_hints) {
  hints <- .ms_semantic_split_role_hints(role_hints)
  if (length(hints) == 0) {
    return("unknown")
  }
  if (role %in% hints) {
    return("match")
  }
  if (identical(role, "variable") && "property" %in% hints) {
    return("mismatch_property")
  }
  if (identical(role, "property") && "variable" %in% hints) {
    return("mismatch_variable")
  }
  "unknown"
}

.ms_semantic_role_hint_bonus <- function(status) {
  switch(status,
    match = 0.35,
    mismatch_property = -0.35,
    mismatch_variable = -0.35,
    0
  )
}

.ms_semantic_role_hint_explanation <- function(status, role) {
  switch(status,
    match = paste0("Candidate carries a ", role, " role hint."),
    mismatch_property = "Candidate carries a property hint; kept lower for variable destination.",
    mismatch_variable = "Candidate carries a variable hint; kept lower for property destination.",
    NA_character_
  )
}

.ms_forward_semantic_sources <- function(sources, omitted = FALSE) {
  omitted <- isTRUE(omitted) ||
    isTRUE(attr(sources, "metasalmon_sources_omitted", exact = TRUE))
  sources <- as.character(sources)
  attr(sources, "metasalmon_sources_omitted") <- omitted
  sources
}

.ms_semantic_source_policy <- function(sources, omitted = FALSE) {
  omitted <- isTRUE(omitted) ||
    isTRUE(attr(sources, "metasalmon_sources_omitted", exact = TRUE))
  structure(
    list(
      mode = if (omitted) "role_defaults" else "explicit",
      # An explicit list is read the way metasalmonpy's `make_source_policy()`
      # reads it (hub B-421), so an injected search function, the bundle
      # payload and a review packet's recorded allowlist all see the names
      # `find_terms()` searches.
      sources = if (omitted) {
        unname(as.character(sources))
      } else {
        .ms_normalize_explicit_sources(sources)
      }
    ),
    class = "metasalmon_source_policy"
  )
}

.ms_sources_for_target_role <- function(source_policy, search_role) {
  if (!inherits(source_policy, "metasalmon_source_policy")) {
    source_policy <- .ms_semantic_source_policy(
      source_policy,
      omitted = isTRUE(attr(
        source_policy,
        "metasalmon_sources_omitted",
        exact = TRUE
      ))
    )
  }

  if (identical(source_policy$mode, "role_defaults")) {
    return(sources_for_role(search_role))
  }

  source_policy$sources
}

# The query for a measurement column's term as if it had no definition. It is
# worked out from the target alone, because the review packet searches again
# from a recorded target and has no dictionary row. The value type is not in a
# target, so a number is assumed.
.ms_measurement_name_query <- function(target) {
  target <- .ms_semantic_add_missing_cols(target, c("column_name", "column_label"))
  named <- .ms_semantic_discover_targets(
    dict = tibble::tibble(
      dataset_id = NA_character_,
      table_id = NA_character_,
      column_name = target$column_name[[1]],
      column_label = target$column_label[[1]],
      column_description = NA_character_,
      column_role = "measurement",
      value_type = "number",
      term_iri = NA_character_
    ),
    codes = tibble::tibble(),
    table_meta = tibble::tibble(),
    dataset_meta = tibble::tibble()
  )
  if (nrow(named) == 0L) "" else named$search_query[[1]]
}

# Whether a word of the query is a word of each label, singular or plural. A
# search can match a short name inside another word, such as "m" in "Abundance"
# or "esc" in "Escapement", and that match says nothing.
.ms_shares_a_word <- function(query, labels) {
  words <- function(x) {
    x <- as.character(x)
    x[is.na(x)] <- ""
    x <- tolower(gsub("([a-z0-9])([A-Z])", "\\1 \\2", x, perl = TRUE))
    found <- regmatches(x, gregexpr("[a-z0-9]+", x, perl = TRUE))
    lapply(found, function(word) ifelse(nchar(word) > 3, sub("s$", "", word), word))
  }
  wanted <- words(query)[[1]]
  vapply(words(labels), function(label) any(wanted %in% label), logical(1))
}

# One target's shortlist, from one search or two. A measurement column with a
# definition is searched for the definition and for its name, and the shortlist
# holds the best scores of both (hub item B-601). A match for the name counts
# only when its label has a word of the name. A given `query` is searched alone.
.ms_retrieve_semantic_target_candidates <- function(target,
                                                    sources,
                                                    max_per_role,
                                                    search_fn,
                                                    query = NULL,
                                                    retrieval_pass = 1L) {
  found <- .ms_search_semantic_target(
    target, sources, max_per_role, search_fn, query, retrieval_pass
  )
  basis <- if ("target_query_basis" %in% names(target) && NROW(target) > 0L) {
    target$target_query_basis[[1]]
  } else {
    NA_character_
  }
  if (!is.null(query) || !identical(as.character(basis), "definition_and_name")) {
    return(found)
  }

  name_query <- .ms_measurement_name_query(target)
  if (!nzchar(name_query) ||
        identical(tolower(name_query), tolower(trimws(target$search_query[[1]])))) {
    return(found)
  }
  search_name <- function(query, role, sources) {
    answer <- search_fn(query, role = role, sources = sources)
    if (!inherits(answer, "data.frame") || !"label" %in% names(answer)) return(answer)
    answer[.ms_shares_a_word(query, answer$label), , drop = FALSE]
  }
  by_name <- .ms_search_semantic_target(
    target, sources, max_per_role, search_name, name_query, retrieval_pass
  )
  if (nrow(by_name) == 0L) return(found)
  if (nrow(found) == 0L) return(by_name)
  .ms_merge_semantic_target_candidates(found, by_name, max_per_role)
}

.ms_search_semantic_target <- function(target,
                                       sources,
                                       max_per_role,
                                       search_fn,
                                       query = NULL,
                                       retrieval_pass = 1L) {
  target <- tibble::as_tibble(target)
  if (nrow(target) == 0) {
    return(tibble::tibble())
  }

  search_role <- as.character((target$search_role[[1]] %||% target$dictionary_role[[1]]) %||% "")
  if (!nzchar(search_role)) {
    return(tibble::tibble())
  }

  query <- trimws(as.character(query[[1]] %||% target$search_query[[1]] %||% ""))
  if (!nzchar(query)) {
    return(tibble::tibble())
  }

  source_policy <- if (inherits(
    sources,
    "metasalmon_source_policy"
  )) {
    sources
  } else {
    .ms_semantic_source_policy(
      sources,
      omitted = isTRUE(attr(
        sources,
        "metasalmon_sources_omitted",
        exact = TRUE
      ))
    )
  }
  target_sources <- .ms_sources_for_target_role(
    source_policy,
    search_role
  )
  if (length(target_sources) == 0L) {
    return(tibble::tibble())
  }
  res <- search_fn(query, role = search_role, sources = target_sources)
  if (!inherits(res, "data.frame") || nrow(res) == 0) {
    return(tibble::tibble())
  }

  res <- tibble::as_tibble(res)
  if (identical(source_policy$mode, "explicit")) {
    if (!"source" %in% names(res)) {
      return(tibble::tibble())
    }
    allowed_sources <- tolower(trimws(as.character(target_sources)))
    candidate_sources <- tolower(trimws(as.character(res$source)))
    res <- res[
      !is.na(candidate_sources) &
        nzchar(candidate_sources) &
        candidate_sources %in% allowed_sources,
      ,
      drop = FALSE
    ]
    if (nrow(res) == 0L) {
      return(tibble::tibble())
    }
  }
  # A candidate is ranked on these four columns and identified by two of them,
  # so a `search_fn` that leaves one out is told which (hub item B-612). It
  # used to reach the `order()` below, which said "argument 3 is not a vector".
  absent <- setdiff(c("source", "ontology", "label", "iri"), names(res))
  if (length(absent) > 0) {
    cli::cli_abort(c(
      "{.arg search_fn} returned candidates without the column{?s} {.field {absent}}.",
      "i" = "Each candidate needs {.field iri}, {.field label}, {.field source} and {.field ontology}; {.fn find_terms} returns all four."
    ))
  }
  res <- res[
    !duplicated(.ms_semantic_candidate_identity(res, role = search_role)),
    ,
    drop = FALSE
  ]
  if (!"role_hints" %in% names(res)) {
    res$role_hints <- NA_character_
  }
  res$role_hint_status <- vapply(
    res$role_hints,
    function(h) .ms_semantic_role_hint_status(search_role, h),
    character(1)
  )
  res$role_hint_bonus <- vapply(res$role_hint_status, .ms_semantic_role_hint_bonus, numeric(1))
  res$role_hint_explanation <- vapply(
    res$role_hint_status,
    function(s) .ms_semantic_role_hint_explanation(s, search_role),
    character(1)
  )
  if ("score" %in% names(res)) {
    res$score <- res$score + res$role_hint_bonus
    res <- res[order(-res$score, res$source, res$ontology, res$label, res$iri,
                     method = "radix"), , drop = FALSE]
  } else {
    res <- res[order(-res$role_hint_bonus, res$source, res$ontology, res$label, res$iri,
                     method = "radix"), , drop = FALSE]
  }
  res <- utils::head(res, max(1L, as.integer(max_per_role[[1]] %||% 3L)))

  target_cols <- intersect(.ms_semantic_target_cols(), names(target))
  for (nm in target_cols) {
    res[[nm]] <- target[[nm]][[1]]
  }
  res$retrieval_query <- query
  res$retrieval_pass <- as.integer(retrieval_pass[[1]] %||% 1L)
  res
}

# `search_fn`, answering each distinct (query, role, sources) call once for the
# life of one `suggest_semantics()` call (backlog #56, hub item B-56).
#
# The retrieval map runs once per target row, and rows repeat a tuple whenever
# tables share a column or columns share a unit query: four tables carrying the
# same two columns are 40 targets and 9 distinct tuples, and every one of the 40
# used to be a search. A repeat now gets the answer the first search returned,
# and the rows are built from it exactly as before, so each row keeps the
# candidates and order its own search would have given it.
#
# Three things this is deliberately not:
#
#   * Not a second result cache. `find_terms()` has a session cache behind
#     `METASALMON_CACHE`; this one is created per call and dropped with it, so
#     it never serves an answer across calls or across a change of ranking
#     settings, and it covers an injected `search_fn`, which that cache never
#     sees.
#   * Never a store for a degraded answer. An answer whose diagnostics say a
#     source did not answer goes to the row that asked and is not kept, so the
#     next row with that tuple searches again, as it did before. Keeping it
#     would hand one outage's short or empty result to every later row, where it
#     reads as a gap. This is the rule `find_terms()` applies to its own cache,
#     read through the one copy of the status list, `.ms_search_failed_sources()`.
#     A search that errors keeps nothing either, and its error propagates as
#     before.
#   * Not keyed on sorted sources. The key is the arguments exactly as
#     `search_fn` receives them. Within one call a role's sources are one fixed
#     vector (`.ms_sources_for_target_role()`), so sorting would merge no more
#     rows, and it would assume an injected `search_fn` ignores source order.
#
# Nothing is hashed. A hash of the arguments would lean on a dependency version
# the unversioned rlang import does not promise, or on the serialiser, which
# rlang 1.3.0's NEWS records hashing identical objects differently on R 4.6.0.
# Instead the kept answers are narrowed by query string, compared in C, and a
# hit counts only when the whole argument list is `identical()`. A call whose
# query is not a single string is passed straight through and never kept.
.ms_search_once_per_call <- function(search_fn) {
  kept <- new.env(parent = emptyenv())
  kept$query <- character()
  kept$args <- list()
  kept$result <- list()
  function(query, role, sources) {
    call_args <- list(query, role, sources)
    keyable <- is.character(query) && length(query) == 1L && !is.na(query)
    if (keyable) {
      for (i in which(kept$query == query)) {
        if (identical(kept$args[[i]], call_args)) {
          return(kept$result[[i]])
        }
      }
    }
    result <- search_fn(query, role = role, sources = sources)
    failed <- .ms_search_failed_sources(attr(result, "diagnostics", exact = TRUE))
    if (keyable && length(failed) == 0L) {
      n <- length(kept$args) + 1L
      kept$query[[n]] <- query
      kept$args[[n]] <- call_args
      # `[<-` with a list, so a NULL answer is kept rather than dropped.
      kept$result[n] <- list(result)
    }
    result
  }
}

.ms_merge_semantic_target_candidates <- function(existing_rows, extra_rows, max_per_role) {
  existing_rows <- tibble::as_tibble(existing_rows)
  extra_rows <- tibble::as_tibble(extra_rows)
  combined <- dplyr::bind_rows(existing_rows, extra_rows)
  if (nrow(combined) == 0) {
    return(combined)
  }

  if ("score" %in% names(combined)) {
    combined <- combined[order(
      -combined$score,
      combined$source,
      combined$ontology,
      combined$label,
      combined$iri,
      combined$retrieval_pass,
      combined$retrieval_query,
      method = "radix"
    ), , drop = FALSE]
  } else {
    combined <- combined[order(
      -combined$role_hint_bonus,
      combined$source,
      combined$ontology,
      combined$label,
      combined$iri,
      combined$retrieval_pass,
      combined$retrieval_query,
      method = "radix"
    ), , drop = FALSE]
  }

  combined <- combined[
    !duplicated(.ms_semantic_candidate_identity(combined)),
    ,
    drop = FALSE
  ]
  utils::head(combined, max(1L, as.integer(max_per_role[[1]] %||% 3L)))
}

#' Suggest semantic annotations for a dictionary
#'
#' Searches external vocabularies to suggest IRIs for semantic gaps in the
#' dictionary and package metadata. Measurement columns keep full I-ADOPT
#' decomposition (`term_iri`, `property_iri`, `entity_iri`, `unit_iri`,
#' `constraint_iri`), while selected non-measurement columns can receive
#' lighter `term_iri` coverage when they are categorical or controlled
#' low-cardinality attributes.
#'
#' The function uses the column's label or description as the search query and
#' returns suggestions as an attribute on the dictionary tibble. This allows
#' you to review candidates before accepting them into your dictionary.
#'
#' @param df A data frame or tibble containing the data being documented, or a
#'   named list of data frames for multi-table workflows. When a named list is
#'   supplied, `suggest_semantics()` matches each dictionary row to the correct
#'   table via `dict$table_id` and uses that table's data as context.
#' @param dict A dictionary tibble created by `infer_dictionary()` (may have
#'   incomplete semantic fields).
#' @param sources Character vector of vocabulary sources to search. Options are
#'   `"smn"` (Salmon Domain Ontology via content negotiation), `"gcdfo"` (DFO-specific source), `"ols"` (Ontology Lookup Service), `"nvs"` (NERC Vocabulary Server), and
#'   `"bioportal"` (requires `BIOPORTAL_APIKEY` environment variable).
#'   When omitted, role-aware defaults are used. When supplied explicitly, the
#'   vector is a strict allowlist for initial and retry retrieval; for example,
#'   `sources = "smn"` cannot introduce QUDT candidates.
#' @param include_dwc Logical; if `TRUE`, also attach DwC-DP export mappings
#'   (via `suggest_dwc_mappings()`) as a parallel attribute `dwc_mappings`.
#'   Default is `FALSE` to keep the UI simple for non-DwC users.
#' @param max_per_role Maximum number of suggestions to keep per semantic role
#'   (variable, property, entity, unit, constraint, statistical_modifier;
#'   plus method for code values) per column. Default
#'   is 3. When `llm_assess = TRUE`, at least `llm_top_n` are kept, because
#'   the LLM can only be shown the candidates retrieval kept.
#' @param search_fn Function used to search terms. Defaults to `find_terms()`.
#'   Can be replaced for testing or custom search strategies.
#' @param codes Optional `codes.csv`-like tibble. When provided, suggestions are
#'   also generated for missing `codes.csv$term_iri` targets.
#' @param table_meta Optional `tables.csv`-like tibble. When provided,
#'   suggestions are generated for missing `tables.csv$observation_unit_iri`.
#' @param dataset_meta Optional `dataset.csv`-like tibble. When provided,
#'   suggestions are generated for missing `dataset.csv$keywords` as candidate
#'   semantic keywords (IRIs intended for keyword curation).
#' @param llm_assess Logical; if `TRUE`, assess the top semantic candidates per
#'   target with an LLM after deterministic retrieval. When the first shortlist
#'   looks weak, the LLM may request at most one bounded alternate-query pass
#'   before a single reassessment. Measurement-column roles are reviewed as one
#'   six-slot bundle; generic, code, table, and dataset targets retain
#'   per-target review. Default is `FALSE`.
#' @param llm_provider LLM provider preset. One of `"openai"`,
#'   `"openrouter"`, `"openai_compatible"`, or `"chapi"`.
#' @param llm_model Character model identifier. Required when
#'   `llm_assess = TRUE` unless supplied via `METASALMON_LLM_MODEL`. When
#'   `llm_provider = "openrouter"` and no model is supplied, the package
#'   defaults to `"openrouter/free"`. Any valid OpenRouter model ID may be
#'   supplied here (for example `"openai/gpt-5.4-mini"`). When
#'   `llm_provider = "chapi"` and no model is supplied, the package defaults
#'   to `"ollama2.mistral:7b"` and also checks `CHAPI_MODEL`.
#' @param llm_api_key Optional API key override. If omitted, provider-specific
#'   environment variables are used (`OPENAI_API_KEY`, `OPENROUTER_API_KEY`,
#'   `CHAPI_API_KEY`, or `METASALMON_LLM_API_KEY`).
#' @param llm_base_url Optional base URL override for the OpenAI-compatible
#'   chat endpoint. Required for `llm_provider = "openai_compatible"` when not
#'   set via `METASALMON_LLM_BASE_URL`. For `llm_provider = "chapi"`, the
#'   package defaults to `https://chapi-dev.intra.azure.cloud.dfo-mpo.gc.ca/api`
#'   and also checks `CHAPI_BASE_URL`.
#' @param llm_reasoning_effort Optional reasoning-effort hint forwarded to the
#'   OpenAI chat-completions request body when `llm_provider = "openai"`.
#' @param llm_top_n Maximum number of retrieved candidates to send to the LLM
#'   per target for each assessment round. Default is `5`. Retrieval keeps at
#'   least this many per role when `llm_assess = TRUE`, whatever
#'   `max_per_role` says.
#' @param llm_context_files Optional character vector of local context files
#'   (for example README/markdown notes, CSV dictionaries, HTML exports,
#'   DOCX files, source/notebook files such as `.R`, `.Rmd`, or `.qmd`, Excel
#'   workbooks, or PDF reports) used to provide extra domain context to the
#'   LLM when `llm_assess = TRUE`. Pass file paths, not parsed data frames, XML
#'   documents, or R Markdown objects. Supplying context does not enable LLM
#'   review; without `llm_assess = TRUE`, it is ignored with a warning. PDF
#'   support uses the optional `pdftools` package; Excel support uses the
#'   optional `readxl` package.
#' @param llm_context_text Optional character vector of extra inline context
#'   snippets passed alongside `llm_context_files`.
#' @param llm_timeout_seconds Timeout for each LLM request in seconds.
#'   `chapi` models matching `gpt-oss` are automatically given at least 120
#'   seconds because the internal endpoint can be slow to warm up.
#' @param llm_request_fn Advanced/test hook overriding the low-level
#'   OpenAI-compatible request function.
#'
#' @return The dictionary tibble (unchanged) with a `semantic_suggestions`
#'   attribute containing a tibble of suggested IRIs. The suggestions tibble
#'   starts with `column_name`, `dictionary_role`, `table_id`, and `dataset_id`
#'   so the original dictionary term is visible before the candidate match.
#'   It also includes `target_scope`, `target_sdp_file`, and
#'   `target_sdp_field` so users can see exactly where each accepted suggestion
#'   would land in the Salmon Data Package. Additional columns include
#'   `search_query`, `target_query_basis`, `target_query_context`,
#'   `column_label`, `column_description`, `label`, `iri`,
#'   `source`, `ontology`, `definition`, `retrieval_query`, and
#'   `retrieval_pass`. If the underlying search results include a `score`
#'   column, it is preserved for downstream filtering.
#'   For non-column targets, the tibble also includes explicit destination
#'   context (`target_row_key`, `target_label`, `target_description`,
#'   `code_value`, `code_label`, `code_description`) so table-, dataset-, and
#'   code-level rows are inspectable without extra joins. When
#'   `llm_assess = TRUE`, the suggestions also include `llm_*` review columns
#'   such as `llm_decision`, `llm_confidence`, `llm_selected`,
#'   `llm_candidate_rank`, and bounded exploration metadata, and the
#'   dictionary gains a parallel `semantic_llm_assessments` attribute with one
#'   row per assessed target. Its 30-column schema preserves the legacy
#'   28-column prefix and appends `llm_escalated_from` and
#'   `llm_retry_query_rejection_reason`.
#'   The dictionary also carries a `semantic_targets` attribute with the
#'   discovered search targets (one row per unfilled semantic field, in the
#'   `.ms_semantic_target_cols()` shape). [detect_semantic_term_gaps()] reads
#'   it to report targets whose retrieval returned zero candidates, which by
#'   construction have no suggestion rows at all.
#'
#' @details
#' Column targets keep full I-ADOPT behavior for
#' `column_role == "measurement"` rows. Non-measurement coverage is lighter:
#' only missing `term_iri` values are considered, focused on categorical rows
#' and controlled low-cardinality attribute rows inferred through `codes.csv`.
#' A measurement column with a definition is searched for its `term_iri` twice,
#' once for the definition and once for the label or the name, and the best
#' matches of both are kept. `retrieval_query` says which search found a
#' suggestion.
#' Identifier and temporal columns are skipped by default. When `codes`,
#' `table_meta`, or `dataset_meta` are supplied, additional target rows are
#' generated for `codes.csv`, `tables.csv`, and `dataset.csv` respectively.
#' Table-level observation-unit queries ignore review placeholders such as
#' `MISSING METADATA:` and fall back to real table metadata context instead.
#'
#' When `llm_assess = TRUE`, the LLM only judges deterministically retrieved
#' candidates; it does not mint new IRIs. Measurement columns are reviewed as
#' one bundle spanning variable, property, entity, unit, constraint, and
#' statistical modifier (method appears only for code values),
#' including empty slots. The public output still contains one assessment row
#' per target and positional candidate indexes. If the first shortlist looks
#' weak, the package gathers valid retry requests, runs at most one retrieval
#' round, de-dupes the merged shortlist, and reassesses once. An exact duplicate
#' retry query is retained as `retry_search`, records
#' `llm_retry_query_rejection_reason = "duplicate_original_query"`, and does not
#' spend another search or reassessment for that slot. If the model rejects the entire
#' shortlist (`reject_shortlist`) and that bounded retry still surfaces no
#' acceptable candidate, the assessment is escalated to `request_new_term` so a
#' likely ontology gap shows up in `llm_decision` instead of a dead-end
#' rejection. Local context files are read on disk, chunked, and lexically
#' trimmed down before prompt assembly so large README/report/workbook files do
#' not get dumped wholesale into the model call. Plain-text/CSV context with
#' invalid UTF-8 is retried as Windows-1252/Latin-1, and colliding file base
#' names are disambiguated in `llm_context_sources`. If a batched provider
#' response has malformed, missing, or duplicate target items, valid siblings
#' are retained and only affected targets fall back to individual review.
#' Deterministic validators can downgrade an unsupported `accept` to `review`
#' for missing statistical-modifier/constraint evidence, known role/type or dimensional
#' incompatibility, or a curated redundancy rule. A downgrade clears the
#' selection, preserves model confidence as provenance, and never substitutes
#' a term or creates an ontology gap.
#'
#' A term can legitimately appear more than once with different
#' `dictionary_role` values (for example as both a variable and a property).
#' In that case, `match_type` still describes lexical match quality, while
#' `target_sdp_field` tells you where that suggestion would be written in the
#' package. The output adds `role_collision` and `role_collision_note` so
#' variable-vs-property collisions stay explicit and destination-aware.
#'
#' After calling this function, access suggestions with:
#' ```
#' suggestions <- attr(result, "semantic_suggestions")
#' ```
#'
#' Suggestions stay separate by default. Review them first, then use
#' [apply_semantic_suggestions()] for an explicit opt-in merge, or copy values
#' manually when you need finer control.
#'
#' @seealso [find_terms()] for direct vocabulary searches, [infer_dictionary()]
#'   for creating starter dictionaries, [apply_semantic_suggestions()] for
#'   explicitly filling selected IRI fields, [validate_dictionary()] for
#'   checking dictionary completeness.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Create a starter dictionary
#' dict <- infer_dictionary(my_data, dataset_id = "example", table_id = "main")
#'
#' # Get semantic suggestions for measurement columns
#' dict_with_suggestions <- suggest_semantics(my_data, dict)
#'
#' # View the suggestions
#' suggestions <- attr(dict_with_suggestions, "semantic_suggestions")
#' print(suggestions)
#'
#' # Filter suggestions for a specific column
#' spawner_suggestions <- suggestions[suggestions$column_name == "SPAWNER_COUNT", ]
#'
#' # Explicitly apply the top suggestion for one column without overwriting
#' # any existing IRIs in the dictionary
#' dict <- apply_semantic_suggestions(dict_with_suggestions, columns = "SPAWNER_COUNT")
#' }
suggest_semantics <- function(df,
                              dict,
                              sources = c("smn", "gcdfo", "ols", "nvs"),
                              include_dwc = FALSE,
                              max_per_role = 3,
                              search_fn = find_terms,
                              codes = NULL,
                              table_meta = NULL,
                              dataset_meta = NULL,
                              llm_assess = FALSE,
                              llm_provider = c("openai", "openrouter", "openai_compatible", "chapi"),
                              llm_model = NULL,
                              llm_api_key = NULL,
                              llm_base_url = NULL,
                              llm_reasoning_effort = NULL,
                              llm_top_n = 5L,
                              llm_context_files = NULL,
                              llm_context_text = NULL,
                              llm_timeout_seconds = 60,
                              llm_request_fn = NULL) {
  # The in-package model call is deprecated (S16 step 1); one warning per
  # top-level call, after the opt-in warnings. See R/semantic-review-deprecation.R.
  llm_deprecation_depth <- .ms_llm_deprecation_enter()
  llm_deprecation_triggered <- .ms_llm_deprecation_triggered(environment())
  on.exit(
    .ms_llm_deprecation_exit(llm_deprecation_depth, "suggest_semantics", llm_deprecation_triggered),
    add = TRUE
  )
  source_policy <- .ms_semantic_source_policy(
    sources,
    omitted = missing(sources)
  )
  .ms_apply_llm_context_policy(
    llm_assess = llm_assess,
    context_files = llm_context_files,
    context_text = llm_context_text
  )
  # The LLM can only be shown what retrieval kept, so keeping `max_per_role`
  # candidates made the documented `llm_top_n` default of 5 silently become 3
  # on this direct path (backlog #57). Every wrapper already widens by this
  # rule through `.ms_llm_review_plan()`; applying it again to their widened
  # value changes nothing. Without `llm_assess` the shortlist is untouched.
  if (isTRUE(llm_assess)) {
    max_per_role <- .ms_llm_effective_shortlist_size(
      max_per_role %||% 3L,
      llm_assess = TRUE,
      llm_top_n = llm_top_n
    )
  }

  resource_lookup <- NULL
  default_df <- NULL

  if (is.list(df) && !inherits(df, "data.frame")) {
    if (length(df) == 0) {
      cli::cli_abort("{.arg df} cannot be an empty resource list")
    }
    if (is.null(names(df)) || any(!nzchar(names(df)))) {
      cli::cli_abort("{.arg df} list inputs must be named by table_id")
    }
    if (anyDuplicated(names(df)) > 0) {
      cli::cli_abort("{.arg df} table_id names must be unique")
    }
    bad_resource <- vapply(df, function(x) !inherits(x, "data.frame"), logical(1))
    if (any(bad_resource)) {
      bad <- which(bad_resource)
      cli::cli_abort("All items in {.arg df} must be data frames. Invalid entries at: {.val {bad}}")
    }
    resource_lookup <- df
    default_df <- resource_lookup[[1L]]
  } else if (is.null(df) || inherits(df, "data.frame")) {
    default_df <- df
  } else {
    cli::cli_abort("{.arg df} must be NULL, a data frame, or a named list of data frames")
  }

  dict <- tibble::as_tibble(dict)
  codes <- if (is.null(codes)) tibble::tibble() else tibble::as_tibble(codes)
  table_meta <- if (is.null(table_meta)) tibble::tibble() else tibble::as_tibble(table_meta)
  dataset_meta <- if (is.null(dataset_meta)) tibble::tibble() else tibble::as_tibble(dataset_meta)

  if (nrow(dict) == 0 && nrow(codes) == 0 && nrow(table_meta) == 0 && nrow(dataset_meta) == 0) {
    attr(dict, "semantic_suggestions") <- tibble::tibble()
    attr(dict, "semantic_targets") <- tibble::tibble()
    if (isTRUE(llm_assess)) {
      attr(dict, "semantic_llm_assessments") <- .ms_empty_llm_assessments()
    }
    if (isTRUE(include_dwc)) {
      attr(dict, "dwc_mappings") <- tibble::tibble()
    }
    return(dict)
  }

  targets <- .ms_semantic_discover_targets(
    dict = dict,
    codes = codes,
    table_meta = table_meta,
    dataset_meta = dataset_meta,
    resource_lookup = resource_lookup,
    default_df = default_df
  )
  suggestion_leading_cols <- .ms_semantic_suggestion_leading_cols()

  # One search per distinct (query, role, sources) tuple rather than one per
  # row, and never a degraded answer reused (backlog #56).
  search_once <- .ms_search_once_per_call(search_fn)
  suggestions <- purrr::map_dfr(seq_len(nrow(targets)), function(i) {
    target <- targets[i, , drop = FALSE]
    res <- .ms_retrieve_semantic_target_candidates(
      target = target,
      sources = source_policy,
      max_per_role = max_per_role,
      search_fn = search_once,
      retrieval_pass = 1L
    )
    if (nrow(res) == 0) return(tibble::tibble())

    optional_cols <- intersect(
      c("score", "alignment_only", "agreement_sources", "zooma_confidence", "zooma_annotator", "role_hints", "role_hint_status", "role_hint_bonus", "role_hint_explanation"),
      names(res)
    )
    dplyr::select(
      res,
      dplyr::all_of(c(suggestion_leading_cols, "label", "iri", "source", "ontology", "role", "match_type", "definition")),
      dplyr::all_of(optional_cols),
      dplyr::everything()
    )
  })

  if (nrow(suggestions) > 0) {
    suggestions <- .ms_semantic_flag_role_collisions(suggestions)
  }

  if (isTRUE(llm_assess) && nrow(targets) > 0) {
    llm_results <- .ms_assess_semantic_suggestions_llm(
      suggestions,
      provider = llm_provider,
      model = llm_model,
      api_key = llm_api_key,
      base_url = llm_base_url,
      reasoning_effort = llm_reasoning_effort,
      top_n = llm_top_n,
      context_files = llm_context_files,
      context_text = llm_context_text,
      timeout_seconds = llm_timeout_seconds,
      request_fn = llm_request_fn,
      search_fn = search_fn,
      sources = source_policy,
      max_per_role = max_per_role,
      targets = targets,
      dict = dict
    )
    suggestions <- llm_results$suggestions
    attr(dict, "semantic_llm_assessments") <- llm_results$assessments
  } else if (isTRUE(llm_assess)) {
    attr(dict, "semantic_llm_assessments") <- .ms_empty_llm_assessments()
  }

  attr(dict, "semantic_suggestions") <- suggestions
  # The discovered targets ride along so `detect_semantic_term_gaps()` can see
  # the targets retrieval found NOTHING for. Without them, a concept absent
  # from every vocabulary -- the strongest possible term-gap evidence --
  # contributed zero suggestion rows and therefore zero gaps (backlog #97).
  attr(dict, "semantic_targets") <- targets

  if (isTRUE(include_dwc)) {
    attr(dict, "dwc_mappings") <- metasalmon::suggest_dwc_mappings(dict) |> attr("dwc_mappings")
  }

  if (nrow(suggestions) > 0) {
    cli::cli_inform("Semantic suggestions stored in attr('semantic_suggestions') for downstream review.")
  } else {
    cli::cli_inform("No semantic suggestions found for missing semantic metadata.")
  }

  dict
}

# The `term_type` that belongs with a `term_iri`, from one candidate row.
#
# Shared rather than duplicated: `apply_semantic_suggestions()` and
# `apply_sdp_semantics()` (the R-native review write-back, stream S5) both
# write `term_iri`, and a second copy of this inference would let the seeded
# path and the reviewed path disagree about the same candidate -- silently,
# because nothing compares the two.
.ms_semantic_term_type <- function(suggestion_row) {
  if ("term_type" %in% names(suggestion_row)) {
    candidate <- as.character(suggestion_row$term_type[[1]] %||% "")
    if (!is.na(candidate) && nzchar(trimws(candidate))) {
      return(trimws(candidate))
    }
  }
  if (identical(suggestion_row$dictionary_role[[1]], "variable")) {
    type_iris <- if ("type_iris" %in% names(suggestion_row)) {
      tolower(as.character(suggestion_row$type_iris[[1]] %||% ""))
    } else {
      ""
    }
    if (is.na(type_iris) || !nzchar(trimws(type_iris))) {
      type_iris <- ""
    }
    resource_kind <- if ("resource_kind" %in% names(suggestion_row)) {
      tolower(as.character(suggestion_row$resource_kind[[1]] %||% ""))
    } else {
      ""
    }
    if (is.na(resource_kind) || !nzchar(trimws(resource_kind))) {
      resource_kind <- ""
    }
    if (
      grepl("owl[#/]objectproperty", type_iris) ||
        resource_kind %in% c("objectproperty", "owl_object_property")
    ) {
      return("owl_object_property")
    }
    if (
      grepl("owl[#/]class", type_iris) ||
        resource_kind %in% c("class", "owlclass", "owl_class")
    ) {
      return("owl_class")
    }
    if (
      grepl("skos[/#]concept", type_iris) ||
        resource_kind %in% c("concept", "skosconcept", "skos_concept")
    ) {
      return("skos_concept")
    }
    return("skos_concept")
  }
  NA_character_
}

# `llm_selected` as a logical, whether it comes as one or as the text TRUE or
# FALSE a package's `semantic_suggestions.csv` holds (and the suggestions an
# ingest of a package path returns), where `x & TRUE` refused the text.
.ms_llm_selected_flag <- function(x) {
  if (is.logical(x)) {
    return(!is.na(x) & x)
  }
  toupper(trimws(as.character(x))) %in% c("TRUE", "T", "1")
}

#' Apply semantic suggestions into a dictionary
#'
#' Copies selected IRIs from a `semantic_suggestions` tibble into the matching
#' dictionary fields. Suggestions remain separate by default; this helper gives
#' you an explicit merge step when you decide the top candidates are good enough.
#'
#' Matching is done by both `column_name` and `dictionary_role`. When the
#' suggestions tibble also includes `dataset_id` and `table_id`, those keys are
#' honored too. Suggestions that target non-column destinations (for example
#' `codes.csv`, `tables.csv`, or `dataset.csv`) are ignored by this helper and
#' remain review-only.
#'
#' @param dict A dictionary tibble, typically returned by [infer_dictionary()] or
#'   [suggest_semantics()].
#' @param suggestions A suggestions tibble, usually
#'   `attr(dict, "semantic_suggestions")`. If omitted, the function reads that
#'   attribute from `dict`.
#' @param strategy Selection strategy per column-role pair. `"top"` keeps the
#'   original lexical ranking. `"reviewed"` applies only rows whose `decision`
#'   is `"accepted"` (or the equivalent `"accept"`). `"llm"` applies only
#'   candidates marked with `llm_selected = TRUE` by
#'   `suggest_semantics(..., llm_assess = TRUE)`. When reviewed or LLM-reviewed
#'   selections contain multiple constraints for one measurement, their IRIs
#'   are deduplicated in first-occurrence order and written to `constraint_iri`
#'   as the SDP-compatible semicolon-separated value. Other roles continue to
#'   select one value per column-role pair.
#' @param columns Optional character vector limiting application to specific
#'   `column_name` values.
#' @param roles Optional character vector limiting application to specific
#'   suggestion roles: `"variable"`, `"property"`, `"entity"`, `"unit"`,
#'   `"constraint"`, `"statistical_modifier"`.
#' @param min_score Optional numeric threshold. Only available when
#'   `suggestions` includes a `score` column; otherwise the function errors.
#' @param min_llm_confidence Optional numeric threshold for `strategy = "llm"`.
#'   Requires `llm_confidence` in `suggestions`.
#' @param overwrite Logical; if `FALSE` (default), only missing fields are
#'   filled. Set `TRUE` to intentionally replace existing IRIs.
#' @param verbose Logical; if `TRUE` (default), print a short summary.
#'
#' @return The dictionary tibble with selected semantic IRI fields filled in.
#' @export
#'
#' @examples
#' dict <- infer_dictionary(data.frame(spawner_count = c(12L, 19L)))
#' # Example-only IRI: replace it with a reviewed term for a real SDP.
#' reviewed <- tibble::tibble(
#'   column_name = "spawner_count", dictionary_role = "variable",
#'   iri = "https://example.org/terms/spawner-count", score = 3
#' )
#' filled <- apply_semantic_suggestions(
#'   dict, suggestions = reviewed, columns = "spawner_count",
#'   min_score = 2, verbose = FALSE
#' )
#' filled$term_iri
apply_semantic_suggestions <- function(dict,
                                       suggestions = attr(dict, "semantic_suggestions"),
                                       strategy = c("top", "reviewed", "llm"),
                                       columns = NULL,
                                       roles = NULL,
                                       min_score = NULL,
                                       min_llm_confidence = NULL,
                                       overwrite = FALSE,
                                       verbose = TRUE) {
  if (!inherits(dict, "data.frame")) {
    cli::cli_abort("{.arg dict} must be a data frame or tibble")
  }

  if (is.null(suggestions)) {
    cli::cli_abort(
      c(
        "No semantic suggestions supplied.",
        "i" = "Pass {.arg suggestions} explicitly or run {.fn suggest_semantics} first."
      )
    )
  }

  suggestions <- tibble::as_tibble(suggestions)
  if (nrow(suggestions) == 0) {
    if (isTRUE(verbose)) {
      cli::cli_inform("No semantic suggestions to apply.")
    }
    return(dict)
  }

  required_cols <- c("column_name", "dictionary_role", "iri")
  missing_cols <- setdiff(required_cols, names(suggestions))
  if (length(missing_cols) > 0) {
    cli::cli_abort(
      "Suggestions are missing required columns: {.field {missing_cols}}"
    )
  }

  role_to_field <- c(
    variable = "term_iri",
    property = "property_iri",
    entity = "entity_iri",
    unit = "unit_iri",
    constraint = "constraint_iri",
    statistical_modifier = "statistical_modifier_iri"
  )

  if (!is.null(roles)) {
    invalid_roles <- setdiff(roles, names(role_to_field))
    if (length(invalid_roles) > 0) {
      cli::cli_abort(
        "Unsupported {.arg roles}: {.val {invalid_roles}}. Valid roles: {.val {names(role_to_field)}}"
      )
    }
  }

  if (!is.null(min_score) && !"score" %in% names(suggestions)) {
    cli::cli_abort(
      c(
        "{.arg min_score} requires scored suggestions.",
        "i" = "Run {.fn suggest_semantics} with the default search results or pass a suggestions tibble that includes a {.field score} column."
      )
    )
  }

  strategy <- match.arg(strategy)

  if (!is.null(min_llm_confidence) && !"llm_confidence" %in% names(suggestions)) {
    cli::cli_abort(
      c(
        "{.arg min_llm_confidence} requires LLM-reviewed suggestions.",
        "i" = "Run {.fn suggest_semantics} with {.code llm_assess = TRUE} or pass a suggestions tibble that includes {.field llm_confidence}."
      )
    )
  }

  infer_term_type <- .ms_semantic_term_type

  out <- dict
  for (field in unique(unname(role_to_field))) {
    if (!field %in% names(out)) {
      out[[field]] <- NA_character_
    }
  }

  suggestions$.row_id <- seq_len(nrow(suggestions))
  suggestions <- suggestions[!is.na(suggestions$iri) & suggestions$iri != "", , drop = FALSE]

  if ("target_scope" %in% names(suggestions)) {
    keep <- is.na(suggestions$target_scope) | suggestions$target_scope == "column"
    dropped <- sum(!keep)
    suggestions <- suggestions[keep, , drop = FALSE]
    if (isTRUE(verbose) && dropped > 0) {
      cli::cli_inform(
        "{dropped} suggestion{?s} target non-column scopes and were left as review-only metadata."
      )
    }
  }
  if ("target_sdp_file" %in% names(suggestions)) {
    keep <- is.na(suggestions$target_sdp_file) | suggestions$target_sdp_file == "column_dictionary.csv"
    dropped <- sum(!keep)
    suggestions <- suggestions[keep, , drop = FALSE]
    if (isTRUE(verbose) && dropped > 0) {
      cli::cli_inform(
        "{dropped} suggestion{?s} target non-dictionary files and were not auto-applied."
      )
    }
  }

  if (!is.null(columns)) {
    suggestions <- suggestions[suggestions$column_name %in% columns, , drop = FALSE]
  }
  if (!is.null(roles)) {
    suggestions <- suggestions[suggestions$dictionary_role %in% roles, , drop = FALSE]
  }
  if (!is.null(min_score)) {
    suggestions <- suggestions[!is.na(suggestions$score) & suggestions$score >= min_score, , drop = FALSE]
  }
  if (identical(strategy, "llm")) {
    if (!"llm_selected" %in% names(suggestions)) {
      cli::cli_abort(
        c(
          "{.arg strategy = 'llm'} requires LLM-reviewed suggestions.",
          "i" = "Run {.fn suggest_semantics} with {.code llm_assess = TRUE} first."
        )
      )
    }
    selected <- .ms_llm_selected_flag(suggestions$llm_selected)
    # An applied row must also carry an accepting decision when the frame
    # records one (parity row 31, converged in hub item B-326). The column is
    # not yet required here -- that lands with the removal release, decision
    # 15 of the S16 execplan -- so a frame without it is filtered on
    # `llm_selected` alone, as before.
    if ("llm_decision" %in% names(suggestions)) {
      selected <- selected & suggestions$llm_decision %in% "accept"
    }
    suggestions <- suggestions[selected, , drop = FALSE]
  }
  if (identical(strategy, "reviewed")) {
    if (!"decision" %in% names(suggestions)) {
      cli::cli_abort(c(
        "{.arg strategy = 'reviewed'} requires explicit review decisions.",
        "i" = "Supply a {.field decision} column whose accepted rows use {.val accepted} or {.val accept}."
      ))
    }
    decisions <- tolower(trimws(as.character(suggestions$decision)))
    suggestions <- suggestions[
      !is.na(decisions) & decisions %in% c("accepted", "accept"),
      ,
      drop = FALSE
    ]
  }
  if (!is.null(min_llm_confidence)) {
    suggestions <- suggestions[!is.na(suggestions$llm_confidence) & suggestions$llm_confidence >= min_llm_confidence, , drop = FALSE]
  }

  # `.ms_filter_auto_apply_suggestions()` is the *unattended* auto-apply gate:
  # a lexical compatibility heuristic that decides whether a seeded top-1 hit is
  # safe to write into a dictionary nobody has looked at. `strategy = "reviewed"`
  # is the opposite situation — a human read the definition and said yes — so
  # running the heuristic there means a regex silently overrules the decision,
  # and the caller is told nothing beyond a count of rows that "did not meet the
  # requested filters". Backlog #118, found while building `apply_sdp_semantics()`
  # (S5): `review_semantics()` shows a candidate, the user accepts it, and the
  # write-back drops it because the label does not lexically match the column
  # name. Retires when: never — this is the intended split. If a future strategy
  # also represents an explicit human decision, add it to this exemption.
  if (!identical(strategy, "reviewed")) {
    # A term that its vocabulary has retired is offered last, with a notice, and
    # it is the first candidate only when no current term matched. Then nothing
    # is drafted: the field stays blank, which is what the review asks about.
    if ("definition" %in% names(suggestions)) {
      retired <- .ms_is_retired_term(suggestions$definition)
      if (isTRUE(verbose) && any(retired)) {
        cli::cli_inform(
          "{sum(retired)} suggestion{?s} name{?s/} a retired term and {?was/were} not applied."
        )
      }
      suggestions <- suggestions[!retired, , drop = FALSE]
    }
    suggestions <- .ms_filter_auto_apply_suggestions(out, suggestions)
  }

  unknown_roles <- unique(suggestions$dictionary_role[!is.na(suggestions$dictionary_role) &
    !suggestions$dictionary_role %in% names(role_to_field)])
  if (length(unknown_roles) > 0) {
    cli::cli_warn("Ignoring unsupported suggestion roles: {.val {unknown_roles}}")
  }
  suggestions <- suggestions[!is.na(suggestions$dictionary_role) & suggestions$dictionary_role %in% names(role_to_field), , drop = FALSE]

  if (nrow(suggestions) == 0) {
    if (isTRUE(verbose)) {
      cli::cli_inform("No semantic suggestions met the requested filters.")
    }
    return(out)
  }

  match_keys <- c(intersect(c("dataset_id", "table_id"), names(suggestions)), "column_name", "dictionary_role")
  # `.row_id` is `seq_len()`, so radix is already the default here -- annotated
  # so the guard covers this function without an exception.
  selected <- suggestions[order(suggestions$.row_id, method = "radix"), , drop = FALSE]
  group_id <- do.call(
    paste,
    c(
      lapply(selected[match_keys], function(x) ifelse(is.na(x), "<NA>", as.character(x))),
      sep = "\r"
    )
  )
  first_group_rows <- !duplicated(group_id)

  # The lexical "top" strategy still chooses one winner per role. Explicitly
  # reviewed and LLM-reviewed bundles can instead accept more than one
  # constraint for the same measurement. Preserve reviewed order, remove exact
  # duplicates, and use the SDP column_dictionary.csv semicolon representation.
  if (strategy %in% c("reviewed", "llm")) {
    constraint_rows <- which(
      first_group_rows & selected$dictionary_role == "constraint"
    )
    for (row_id in constraint_rows) {
      constraint_iris <- unique(selected$iri[group_id == group_id[[row_id]]])
      selected$iri[[row_id]] <- paste(constraint_iris, collapse = "; ")
    }
  }
  selected <- selected[first_group_rows, , drop = FALSE]

  dict_match_keys <- intersect(c("dataset_id", "table_id"), names(out))
  applied <- 0L
  skipped_existing <- 0L
  unmatched <- 0L

  for (i in seq_len(nrow(selected))) {
    suggestion <- selected[i, , drop = FALSE]
    role <- suggestion$dictionary_role[[1]]
    field <- role_to_field[[role]]

    matches <- out$column_name == suggestion$column_name[[1]]
    for (key in dict_match_keys) {
      if (key %in% names(suggestion)) {
        key_value <- suggestion[[key]][[1]]
        if (!is.na(key_value) && key_value != "") {
          matches <- matches & out[[key]] == key_value
        }
      }
    }

    row_ids <- which(matches)
    if (length(row_ids) == 0) {
      unmatched <- unmatched + 1L
      next
    }

    if (isTRUE(overwrite)) {
      out[[field]][row_ids] <- suggestion$iri[[1]]
      if (identical(field, "term_iri") && "term_type" %in% names(out)) {
        term_type_guess <- infer_term_type(suggestion)
        if (!is.na(term_type_guess) && nzchar(term_type_guess)) {
          out$term_type[row_ids] <- term_type_guess
        }
      }
      if (identical(field, "unit_iri") && "unit_label" %in% names(out) && "label" %in% names(suggestion)) {
        missing_labels <- is.na(out$unit_label[row_ids]) | out$unit_label[row_ids] == ""
        if (any(missing_labels)) {
          out$unit_label[row_ids[missing_labels]] <- suggestion$label[[1]]
        }
      }
      applied <- applied + length(row_ids)
      next
    }

    missing_now <- is.na(out[[field]][row_ids]) | out[[field]][row_ids] == ""
    fill_rows <- row_ids[missing_now]
    if (length(fill_rows) > 0) {
      out[[field]][fill_rows] <- suggestion$iri[[1]]
      if (identical(field, "term_iri") && "term_type" %in% names(out)) {
        term_type_guess <- infer_term_type(suggestion)
        if (!is.na(term_type_guess) && nzchar(term_type_guess)) {
          missing_term_type <- is.na(out$term_type[fill_rows]) | out$term_type[fill_rows] == ""
          if (any(missing_term_type)) {
            out$term_type[fill_rows[missing_term_type]] <- term_type_guess
          }
        }
      }
      if (identical(field, "unit_iri") && "unit_label" %in% names(out) && "label" %in% names(suggestion)) {
        missing_labels <- is.na(out$unit_label[fill_rows]) | out$unit_label[fill_rows] == ""
        if (any(missing_labels)) {
          out$unit_label[fill_rows[missing_labels]] <- suggestion$label[[1]]
        }
      }
      applied <- applied + length(fill_rows)
    }

    if (identical(field, "term_iri") && "term_type" %in% names(out)) {
      term_type_guess <- infer_term_type(suggestion)
      if (!is.na(term_type_guess) && nzchar(term_type_guess)) {
        existing_rows <- row_ids[
          !missing_now &
            !is.na(out[[field]][row_ids]) &
            out[[field]][row_ids] == suggestion$iri[[1]]
        ]
        if (length(existing_rows) > 0) {
          missing_term_type <- is.na(out$term_type[existing_rows]) | out$term_type[existing_rows] == ""
          if (any(missing_term_type)) {
            out$term_type[existing_rows[missing_term_type]] <- term_type_guess
          }
        }
      }
    }
    skipped_existing <- skipped_existing + sum(!missing_now)
  }

  if (isTRUE(verbose)) {
    msg <- c(
      "Applied {.val {applied}} semantic suggestion field{?s} using the {.val {strategy}} strategy."
    )
    if (!overwrite && skipped_existing > 0) {
      msg <- c(
        msg,
        "i" = paste0(
          skipped_existing,
          " field",
          if (skipped_existing == 1) " was" else "s were",
          " left alone because the dictionary already had an IRI. Use overwrite = TRUE to replace them."
        )
      )
    }
    if (unmatched > 0) {
      msg <- c(
        msg,
        "i" = paste0(
          unmatched,
          " suggestion",
          if (unmatched == 1) " did" else "s did",
          " not match any dictionary row."
        )
      )
    }
    cli::cli_inform(msg)
  }

  out
}

# ---------------------------------------------------------------------------
# Accessors for the semantic-review attributes (backlog #60)
#
# `suggest_semantics()` and `infer_dictionary()` attach their output to the
# returned dictionary as attributes. Every consumer inside the package reached
# for `attr(dict, "semantic_suggestions")` directly, which is an unsupported
# spelling of a public contract: the attribute name is frozen by `AGENTS.md`,
# but nothing told a *caller* that, and nothing gave them a way to ask the same
# question of a written package on disk. These accessors are that supported way,
# and `review_semantics()` is their first in-package consumer.
#
# Deliberately NULL-on-absent rather than an empty tibble: these are drop-in
# replacements for the `attr()` calls documented in `?suggest_semantics`, and a
# reader testing `is.null()` must keep working.
# ---------------------------------------------------------------------------

# The one place that decides what an accessor accepts. `x` is a dictionary
# carrying the attribute, an `infer_salmon_datapackage_artifacts()` /
# `create_sdp()`-shaped list, or a path to a written package.
.ms_semantic_attribute_from <- function(x, attribute, arg = "x", call = parent.frame()) {
  if (is.character(x) && length(x) == 1L && !is.na(x)) {
    return(list(kind = "path", value = NULL, path = x))
  }
  if (inherits(x, "data.frame")) {
    return(list(kind = "object", value = attr(x, attribute, exact = TRUE), path = NA_character_))
  }
  if (is.list(x)) {
    if (!is.null(x[[attribute]])) {
      return(list(kind = "object", value = x[[attribute]], path = NA_character_))
    }
    if (inherits(x$dict, "data.frame")) {
      return(list(
        kind = "object",
        value = attr(x$dict, attribute, exact = TRUE),
        path = NA_character_
      ))
    }
    return(list(kind = "object", value = NULL, path = NA_character_))
  }
  cli::cli_abort(
    c(
      "{.arg {arg}} must be a dictionary, an artifact list, or a package path.",
      "i" = "Pass the tibble returned by {.fn suggest_semantics}, the list returned by {.fn create_sdp}-style inference, or the package directory."
    ),
    call = call
  )
}

#' Semantic suggestions attached to a dictionary or package
#'
#' `suggest_semantics()` and `infer_dictionary()` attach their candidate
#' shortlist to the returned dictionary as the `semantic_suggestions`
#' attribute, and `create_sdp()` writes the same table to
#' `semantic_suggestions.csv` inside the package. This is the supported way to
#' read either, so review tooling never has to reach for `attr()`.
#'
#' @param x A dictionary carrying the attribute, a list in the shape returned
#'   by `infer_salmon_datapackage_artifacts()` / `create_sdp()`-style inference,
#'   or a length-one character path to a written Salmon Data Package.
#'
#' @return A tibble of candidate rows, or `NULL` when none are attached. The
#'   `NULL` is deliberate: these accessors replace `attr(x, "semantic_suggestions")`
#'   and must answer `is.null()` the same way it did.
#' @export
#'
#' @examples
#' dict <- tibble::tibble(column_name = "spawner_count")
#' semantic_suggestions(dict)
#'
#' attr(dict, "semantic_suggestions") <- tibble::tibble(
#'   column_name = "spawner_count",
#'   dictionary_role = "variable",
#'   iri = "https://w3id.org/gcdfo/salmon#SpawnerAbundance"
#' )
#' semantic_suggestions(dict)
semantic_suggestions <- function(x) {
  found <- .ms_semantic_attribute_from(x, "semantic_suggestions", arg = "x")
  if (identical(found$kind, "path")) {
    suggestions_path <- file.path(found$path, "semantic_suggestions.csv")
    if (!file.exists(suggestions_path) || dir.exists(suggestions_path)) {
      return(NULL)
    }
    return(tibble::as_tibble(.ms_read_metadata_csv(suggestions_path, valid_utf8 = FALSE)))
  }
  if (is.null(found$value)) {
    return(NULL)
  }
  tibble::as_tibble(found$value)
}

#' Target-level LLM assessments attached to a dictionary
#'
#' The companion accessor to [semantic_suggestions()], for the
#' `semantic_llm_assessments` attribute that `suggest_semantics(llm_assess = TRUE)`
#' attaches. Reading LLM review is never itself an LLM call: this only reports
#' assessments that already exist.
#'
#' @inheritParams semantic_suggestions
#'
#' @return A tibble of target-level assessment rows, or `NULL` when none are
#'   attached. For a package path, the record
#'   [ingest_semantic_assessments()] persisted in
#'   `review/semantic-llm-assessments.csv`, typed as the 30-column assessment
#'   row and carrying the validator findings as its
#'   `semantic_validator_findings` attribute, or `NULL` when no record has
#'   been ingested. The in-package model call never writes one. A `review/`
#'   directory or record that is a symbolic link is refused rather than
#'   followed.
#' @export
#'
#' @examples
#' dict <- tibble::tibble(column_name = "spawner_count")
#' semantic_llm_assessments(dict)
semantic_llm_assessments <- function(x) {
  found <- .ms_semantic_attribute_from(x, "semantic_llm_assessments", arg = "x")
  if (identical(found$kind, "path")) {
    review_dir <- file.path(found$path, "review")
    record <- .ms_semantic_review_read_record(review_dir)
    if (is.null(record)) {
      return(NULL)
    }
    attr(record, "semantic_validator_findings") <- .ms_semantic_review_read_findings(review_dir)
    return(record)
  }
  if (is.null(found$value)) {
    return(NULL)
  }
  tibble::as_tibble(found$value)
}

# Flag a label that surfaces as both a variable and a property candidate for
# the same target column, so a reviewer sees that the row targets one role's
# semantics. Extracted from `suggest_semantics()` so the review packet builder
# (hub item B-326) marks a re-retrieved shortlist the same way.
.ms_semantic_flag_role_collisions <- function(suggestions) {
  suggestions <- tibble::as_tibble(suggestions)
  if (nrow(suggestions) == 0L) {
    return(suggestions)
  }
  suggestions <- .ms_semantic_add_missing_cols(
    suggestions,
    c("dataset_id", "table_id", "column_name", "code_value", "target_scope", "target_sdp_file", "target_sdp_field", "dictionary_role")
  )
  suggestions$candidate_label_norm <- tolower(trimws(suggestions$label %||% ""))
  grouped <- suggestions %>%
    dplyr::group_by(
      .data$dataset_id,
      .data$table_id,
      .data$column_name,
      .data$code_value,
      .data$target_scope,
      .data$target_sdp_file,
      .data$candidate_label_norm
    ) %>%
    dplyr::summarise(
      collision_roles = paste(sort(unique(.data$dictionary_role), method = "radix"), collapse = "|"),
      role_collision = all(c("variable", "property") %in% unique(.data$dictionary_role)),
      .groups = "drop"
    )
  suggestions %>%
    dplyr::select(-dplyr::any_of(c("collision_roles", "role_collision", "role_collision_note"))) %>%
    dplyr::left_join(
      grouped,
      by = c(
        "dataset_id",
        "table_id",
        "column_name",
        "code_value",
        "target_scope",
        "target_sdp_file",
        "candidate_label_norm"
      )
    ) %>%
    dplyr::mutate(
      role_collision_note = dplyr::case_when(
        .data$role_collision & .data$dictionary_role == "variable" ~ paste0(
          "Label appears for variable and property candidates; this row targets variable semantics for ",
          .data$target_sdp_field,
          "."
        ),
        .data$role_collision & .data$dictionary_role == "property" ~ paste0(
          "Label appears for variable and property candidates; this row targets property semantics for ",
          .data$target_sdp_field,
          "."
        ),
        TRUE ~ NA_character_
      )
    ) %>%
    dplyr::select(-dplyr::any_of("candidate_label_norm"))
}
