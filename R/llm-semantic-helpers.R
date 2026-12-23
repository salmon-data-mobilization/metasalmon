.ms_llm_first_scalar <- function(x) {
  if (is.null(x) || length(x) == 0) {
    return(NULL)
  }
  if (is.list(x)) {
    return(.ms_llm_first_scalar(x[[1]]))
  }
  x[[1]]
}

.ms_llm_non_empty_string <- function(x) {
  x <- .ms_llm_first_scalar(x)
  if (is.null(x) || length(x) == 0) {
    return(NA_character_)
  }
  x <- trimws(as.character(x))
  if (!nzchar(x) || is.na(x)) {
    return(NA_character_)
  }
  x
}

.ms_llm_optional_note <- function(x) {
  x <- .ms_llm_non_empty_string(x)
  if (is.na(x)) {
    return(NA_character_)
  }

  if (tolower(x) %in% c("false", "none", "n/a", "na", "null", "nil")) {
    return(NA_character_)
  }

  x
}

.ms_llm_scalar_numeric <- function(x) {
  x <- .ms_llm_first_scalar(x)
  if (is.null(x) || length(x) == 0) {
    return(NA_real_)
  }
  suppressWarnings(as.numeric(x))
}

.ms_chapi_default_model <- function() {
  "ollama2.mistral:7b"
}

.ms_chapi_default_base_url <- function() {
  "https://chapi-dev.intra.azure.cloud.dfo-mpo.gc.ca/api"
}

.ms_llm_uses_openrouter_free <- function(provider, model) {
  identical(provider, "openrouter") &&
    !is.na(model) &&
    (identical(model, "openrouter/free") || grepl(":free$", model))
}

.ms_llm_uses_chapi_gpt_oss <- function(provider, model) {
  identical(provider, "chapi") &&
    !is.na(model) &&
    grepl("^gpt-oss(?::|$)", model)
}

.ms_llm_context_chunk_limit <- function(config) {
  if (.ms_llm_uses_openrouter_free(config$provider, config$model)) {
    return(2L)
  }
  4L
}

.ms_llm_effective_top_n <- function(config, top_n) {
  top_n <- max(1L, as.integer(top_n[[1]] %||% 5L))
  if (.ms_llm_uses_openrouter_free(config$provider, config$model)) {
    return(min(top_n, 3L))
  }
  top_n
}

.ms_llm_effective_shortlist_size <- function(max_per_role,
                                             llm_assess = FALSE,
                                             llm_top_n = 5L) {
  shortlist_size <- max(1L, as.integer(max_per_role[[1]] %||% 1L))
  if (!isTRUE(llm_assess)) {
    return(shortlist_size)
  }

  llm_top_n <- suppressWarnings(as.integer(llm_top_n[[1]] %||% 5L))
  if (is.na(llm_top_n) || llm_top_n < 1L) {
    return(shortlist_size)
  }

  max(shortlist_size, llm_top_n)
}

.ms_llm_review_requested <- function(llm_assess = FALSE,
                                     llm_context_files = NULL,
                                     llm_context_text = NULL,
                                     llm_model = NULL,
                                     llm_api_key = NULL,
                                     llm_base_url = NULL,
                                     llm_reasoning_effort = NULL,
                                     llm_request_fn = NULL) {
  isTRUE(llm_assess) ||
    !is.null(llm_context_files) ||
    !is.null(llm_context_text) ||
    !is.null(llm_model) ||
    !is.null(llm_api_key) ||
    !is.null(llm_base_url) ||
    !is.null(llm_reasoning_effort) ||
    !is.null(llm_request_fn)
}

# Single source of truth for the LLM semantic-review argument surface. The
# argument NAMES live here exactly once; `.ms_llm_review_plan()` collects them
# from its own formals with `mget()` to build the suggest_semantics() LLM tail.
# Adding a new LLM knob therefore means editing the `.ms_llm_review_plan()`
# signature and this vector only -- the two stay in lockstep instead of being
# re-listed by hand in a separate pass-through helper.
.ms_llm_arg_names <- function() {
  c(
    "llm_assess",
    "llm_provider",
    "llm_model",
    "llm_api_key",
    "llm_base_url",
    "llm_reasoning_effort",
    "llm_top_n",
    "llm_context_files",
    "llm_context_text",
    "llm_timeout_seconds",
    "llm_request_fn"
  )
}

.ms_llm_review_plan <- function(seed_semantics,
                                semantic_max_per_role,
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
  llm_requested <- .ms_llm_review_requested(
    llm_assess = llm_assess,
    llm_context_files = llm_context_files,
    llm_context_text = llm_context_text,
    llm_model = llm_model,
    llm_api_key = llm_api_key,
    llm_base_url = llm_base_url,
    llm_reasoning_effort = llm_reasoning_effort,
    llm_request_fn = llm_request_fn
  )
  .ms_validate_llm_context_files(llm_context_files)
  .ms_warn_if_llm_semantic_options_ignored(
    seed_semantics = seed_semantics,
    llm_requested = llm_requested
  )

  # Conditional LLM tail appended to suggest_args. mget() pulls exactly the
  # canonical LLM args (.ms_llm_arg_names()) out of this function's environment,
  # so the names are never duplicated. The caller-specific BASE suggest_args
  # (df/codes/table_meta/dataset_meta/include_dwc) stay owned by each public
  # entry point because they legitimately differ per caller.
  suggest_args <- if (llm_requested) {
    mget(.ms_llm_arg_names(), envir = environment())
  } else {
    list()
  }

  list(
    llm_requested = llm_requested,
    semantic_max_per_role = .ms_llm_effective_shortlist_size(
      semantic_max_per_role,
      llm_assess = llm_assess,
      llm_top_n = llm_top_n
    ),
    suggest_args = suggest_args
  )
}

.ms_llm_batch_size <- function(config) {
  if (!identical(config$request_fn, .ms_llm_chat_json_request)) {
    return(1L)
  }
  if (.ms_llm_uses_openrouter_free(config$provider, config$model)) {
    return(2L)
  }
  1L
}

# Total attempts, not retries. The default was 1, which meant `attempt >=
# attempts` was true on the first pass and the retryable-error classifier below
# was never consulted for the default providers -- a 429 or a 503 failed the
# whole review on the first try, after the user had already paid for every
# preceding request.
.ms_llm_retry_limit <- function(config) {
  if (.ms_llm_uses_openrouter_free(config$provider, config$model)) {
    return(4L)
  }
  if (.ms_llm_uses_chapi_gpt_oss(config$provider, config$model)) {
    return(4L)
  }
  3L
}

# How long to wait before the next attempt.
#
# A server that says `Retry-After` is telling you the rate-limit window; ignoring
# it and retrying on a fixed 0.5s backoff is how a 429 becomes a ban. The header
# is either delta-seconds or an HTTP-date, and both forms appear in the wild.
#
# Capped: a provider asking for a multi-minute wait should fail the call so the
# caller can decide, rather than silently blocking a review for that long.
.ms_llm_retry_after_seconds <- function(condition) {
  resp <- condition$resp
  if (is.null(resp)) {
    return(NA_real_)
  }
  raw <- tryCatch(httr2::resp_header(resp, "Retry-After"), error = function(e) NULL)
  if (is.null(raw) || !nzchar(trimws(raw))) {
    return(NA_real_)
  }
  seconds <- suppressWarnings(as.numeric(trimws(raw)))
  if (!is.na(seconds)) {
    return(max(0, seconds))
  }
  at <- .ms_parse_http_date(trimws(raw))
  if (is.na(at)) {
    return(NA_real_)
  }
  max(0, as.numeric(difftime(at, Sys.time(), units = "secs")))
}

# An HTTP date, parsed without consulting the process locale.
#
# `strptime("%a ... %b ...")` matches *localized* weekday and month names, but an
# HTTP date always carries the English ones. Under a non-English `LC_TIME` a
# perfectly valid `Retry-After` date parsed to NA and fell through to the
# sub-second backoff, retrying well inside the provider's stated window --
# exactly the case the header exists to prevent.
#
# Only IMF-fixdate is handled, which is the form RFC 7231 requires senders to
# use. The two obsolete formats return NA and fall back to bounded backoff.
.ms_parse_http_date <- function(value) {
  parts <- regmatches(
    value,
    regexec(
      "^[A-Za-z]{3},[[:space:]]+([0-9]{2})[[:space:]]+([A-Za-z]{3})[[:space:]]+([0-9]{4})[[:space:]]+([0-9]{2}):([0-9]{2}):([0-9]{2})[[:space:]]+GMT$",
      value
    )
  )[[1]]
  if (length(parts) == 0L) {
    return(as.POSIXct(NA))
  }
  months <- c("Jan", "Feb", "Mar", "Apr", "May", "Jun",
              "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
  month <- match(parts[[3]], months)
  if (is.na(month)) {
    return(as.POSIXct(NA))
  }
  ISOdatetime(
    as.integer(parts[[4]]), month, as.integer(parts[[2]]),
    as.integer(parts[[5]]), as.integer(parts[[6]]), as.integer(parts[[7]]),
    tz = "GMT"
  )
}

.ms_llm_retry_wait_seconds <- function(condition, attempt, max_wait = 60) {
  requested <- .ms_llm_retry_after_seconds(condition)
  if (!is.na(requested)) {
    return(min(requested, max_wait))
  }
  # Exponential backoff with jitter. Without jitter, a batch of requests that
  # hit the same rate limit retries in lockstep and hits it again together.
  backoff <- min(max_wait, 0.5 * (2^(attempt - 1L)))
  backoff + stats::runif(1, 0, backoff / 2)
}

.ms_llm_is_retryable_error <- function(message) {
  msg <- tolower(paste(message, collapse = " "))
  patterns <- c(
    "timeout was reached",
    "timed out",
    "http 408",
    "http 429",
    "http 500",
    "http 502",
    "http 503",
    "http 504",
    "temporarily unavailable",
    "connection reset",
    "empty reply",
    "failed to perform http request"
  )
  any(vapply(patterns, function(pattern) grepl(pattern, msg, fixed = TRUE), logical(1)))
}

.ms_llm_request_with_retries <- function(messages, config) {
  attempts <- .ms_llm_retry_limit(config)
  last_error <- NULL

  for (attempt in seq_len(attempts)) {
    result <- tryCatch(
      config$request_fn(messages = messages, config = config),
      error = function(e) e
    )

    if (!inherits(result, "error")) {
      return(result)
    }

    last_error <- result
    if (attempt >= attempts || !.ms_llm_is_retryable_error(conditionMessage(result))) {
      stop(result)
    }

    wait <- .ms_llm_retry_wait_seconds(result, attempt)
    if (wait > 0) {
      Sys.sleep(wait)
    }
  }

  stop(last_error)
}

.ms_llm_resolve_config <- function(provider = c("openai", "openrouter", "openai_compatible", "chapi"),
                                   model = NULL,
                                   api_key = NULL,
                                   base_url = NULL,
                                   timeout_seconds = 60,
                                   request_fn = NULL,
                                   reasoning_effort = NULL) {
  provider <- match.arg(provider)

  model <- .ms_llm_non_empty_string(model)
  if (is.na(model) && identical(provider, "chapi")) {
    model <- .ms_llm_non_empty_string(Sys.getenv("CHAPI_MODEL", unset = ""))
  }
  if (is.na(model)) {
    model <- .ms_llm_non_empty_string(Sys.getenv("METASALMON_LLM_MODEL", unset = ""))
  }
  if (is.na(model) && identical(provider, "openrouter")) {
    model <- "openrouter/free"
  }
  if (is.na(model) && identical(provider, "chapi")) {
    model <- .ms_chapi_default_model()
  }
  if (is.na(model)) {
    cli::cli_abort(
      c(
        "LLM assessment requires a model.",
        "i" = "Pass {.arg llm_model} or set {.envvar METASALMON_LLM_MODEL}.",
        "i" = "For {.code llm_provider = 'openrouter'}, the default is {.code 'openrouter/free'}, but any valid OpenRouter model ID is accepted (for example {.code 'openai/gpt-5.4-mini'}).",
        "i" = "For {.code llm_provider = 'chapi'}, the default is {.code 'ollama2.mistral:7b'}."
      ),
      class = .ms_condition_classes("error", "llm")
    )
  }

  api_key <- .ms_llm_non_empty_string(api_key)
  if (is.na(api_key)) {
    env_name <- switch(
      provider,
      openai = "OPENAI_API_KEY",
      openrouter = "OPENROUTER_API_KEY",
      openai_compatible = "METASALMON_LLM_API_KEY",
      chapi = "CHAPI_API_KEY"
    )
    api_key <- .ms_llm_non_empty_string(Sys.getenv(env_name, unset = ""))
  }
  if (is.na(api_key)) {
    api_key <- .ms_llm_non_empty_string(Sys.getenv("METASALMON_LLM_API_KEY", unset = ""))
  }
  if (is.na(api_key)) {
    cli::cli_abort(
      c(
        "LLM assessment requires an API key.",
        "i" = "Pass {.arg llm_api_key} or set the provider-specific environment variable."
      ),
      class = .ms_condition_classes("error", "llm")
    )
  }

  base_url <- .ms_llm_non_empty_string(base_url)
  if (is.na(base_url) && identical(provider, "chapi")) {
    base_url <- .ms_llm_non_empty_string(Sys.getenv("CHAPI_BASE_URL", unset = ""))
  }
  if (is.na(base_url)) {
    base_url <- .ms_llm_non_empty_string(Sys.getenv("METASALMON_LLM_BASE_URL", unset = ""))
  }
  if (is.na(base_url)) {
    base_url <- switch(
      provider,
      openai = "https://api.openai.com/v1",
      openrouter = "https://openrouter.ai/api/v1",
      openai_compatible = NA_character_,
      chapi = .ms_chapi_default_base_url()
    )
  }
  if (provider == "openai_compatible" && is.na(base_url)) {
    cli::cli_abort(
      c(
        "OpenAI-compatible LLM assessment requires a base URL.",
        "i" = "Pass {.arg llm_base_url} or set {.envvar METASALMON_LLM_BASE_URL}."
      ),
      class = .ms_condition_classes("error", "llm")
    )
  }

  reasoning_effort <- .ms_llm_non_empty_string(reasoning_effort)
  if (is.na(reasoning_effort)) {
    reasoning_effort <- .ms_llm_non_empty_string(Sys.getenv("METASALMON_LLM_REASONING_EFFORT", unset = ""))
  }
  if (!identical(provider, "openai")) {
    reasoning_effort <- NA_character_
  }

  timeout_seconds <- suppressWarnings(as.numeric(timeout_seconds[[1]] %||% 60))
  if (is.na(timeout_seconds) || timeout_seconds <= 0) {
    cli::cli_abort("{.arg llm_timeout_seconds} must be a positive number.", class = .ms_condition_classes("error", "llm"))
  }
  if (.ms_llm_uses_openrouter_free(provider, model)) {
    timeout_seconds <- max(timeout_seconds, 90)
  }
  if (.ms_llm_uses_chapi_gpt_oss(provider, model)) {
    timeout_seconds <- max(timeout_seconds, 120)
  }

  list(
    provider = provider,
    model = model,
    api_key = api_key,
    base_url = sub("/$", "", base_url),
    timeout_seconds = timeout_seconds,
    request_fn = request_fn %||% .ms_llm_chat_json_request,
    reasoning_effort = reasoning_effort
  )
}

.ms_supported_context_extensions <- function() {
  c("md", "txt", "csv", "tsv", "json", "yaml", "yml", "rst", "r", "rmd", "qmd", "pdf", "htm", "html", "docx", "xls", "xlsx", "xlsm")
}

.ms_context_text_from_excel <- function(path,
                                        max_sheets = 6L,
                                        max_rows = 200L,
                                        max_cols = 40L) {
  if (!requireNamespace("readxl", quietly = TRUE)) {
    cli::cli_abort(
      c(
        "Excel context files require the optional {.pkg readxl} package.",
        "i" = "Install it with {.code install.packages('readxl')} or remove the spreadsheet from {.arg llm_context_files}."
      ),
      class = .ms_condition_classes("error", "llm")
    )
  }

  max_sheets <- max(1L, as.integer(max_sheets[[1]] %||% 6L))
  max_rows <- max(1L, as.integer(max_rows[[1]] %||% 200L))
  max_cols <- max(1L, as.integer(max_cols[[1]] %||% 40L))

  sheet_names <- readxl::excel_sheets(path)
  if (length(sheet_names) == 0L) {
    return("")
  }
  if (length(sheet_names) > max_sheets) {
    sheet_names <- sheet_names[seq_len(max_sheets)]
  }

  sheet_text <- purrr::map(sheet_names, function(sheet_name) {
    sheet_df <- readxl::read_excel(
      path,
      sheet = sheet_name,
      .name_repair = "minimal"
    )
    sheet_df <- tibble::as_tibble(sheet_df)
    if (ncol(sheet_df) == 0L && nrow(sheet_df) == 0L) {
      return(NULL)
    }

    truncated_rows <- FALSE
    truncated_cols <- FALSE

    if (ncol(sheet_df) > max_cols) {
      sheet_df <- sheet_df[, seq_len(max_cols), drop = FALSE]
      truncated_cols <- TRUE
    }
    if (nrow(sheet_df) > max_rows) {
      sheet_df <- sheet_df[seq_len(max_rows), , drop = FALSE]
      truncated_rows <- TRUE
    }

    col_names <- names(sheet_df)
    if (is.null(col_names)) {
      col_names <- rep("", ncol(sheet_df))
    }
    blank_names <- is.na(col_names) | !nzchar(trimws(col_names))
    if (any(blank_names)) {
      col_names[blank_names] <- paste0("column_", which(blank_names))
    }

    sheet_df[] <- lapply(sheet_df, function(col) {
      # A spreadsheet preview is user data rendered to text and handed to a
      # provider, and the Theme A evidence fixtures pin prompts, so the same
      # workbook must preview identically on every machine. Both branches were
      # wrong and in *different* ways: the POSIXt one through the platform's
      # `%Y`, and the Date one through `as.character()`, which is not `format()`
      # and drops the padding on every platform. See R/platform-time.R.
      if (inherits(col, "POSIXt")) {
        return(.ms_iso_stamp(col, "-%m-%d %H:%M:%S"))
      }
      if (inherits(col, "Date")) {
        return(.ms_iso_date(col))
      }
      out <- as.character(col)
      out[is.na(out)] <- ""
      trimws(out)
    })

    header <- paste(col_names, collapse = "\t")
    rows <- character()
    if (nrow(sheet_df) > 0L) {
      rows <- apply(as.data.frame(sheet_df, stringsAsFactors = FALSE), 1, function(row) {
        paste(as.character(row), collapse = "\t")
      })
    }

    notes <- character()
    if (isTRUE(truncated_cols)) {
      notes <- c(notes, sprintf("Note: truncated to first %d columns.", max_cols))
    }
    if (isTRUE(truncated_rows)) {
      notes <- c(notes, sprintf("Note: truncated to first %d rows.", max_rows))
    }

    paste(
      c(
        sprintf("Sheet: %s", sheet_name),
        header,
        rows,
        notes
      ),
      collapse = "\n"
    )
  })

  sheet_text <- unlist(sheet_text, use.names = FALSE)
  sheet_text <- sheet_text[nzchar(trimws(sheet_text))]
  paste(sheet_text, collapse = "\n\n")
}

.ms_context_text_from_rmarkdown <- function(path) {
  # Decode before trimws() or the fence checks inspect the lines: readLines()
  # only marks Windows-1252 bytes as UTF-8, while the shared text reader
  # validates and falls back to Windows-1252, then Latin-1.
  lines <- strsplit(.ms_read_text_utf8(path), "\n", fixed = TRUE)[[1]]
  if (length(lines) == 0L) {
    return("")
  }

  # Drop leading YAML front matter.
  if (length(lines) >= 1L && trimws(lines[[1]]) == "---") {
    end_idx <- which(trimws(lines[-1]) == "---")
    if (length(end_idx) > 0L) {
      lines <- lines[-seq_len(end_idx[[1]] + 1L)]
    }
  }

  keep <- character()
  for (line in lines) {
    trimmed <- trimws(line)
    if (grepl("^```", trimmed)) {
      next
    }
    keep <- c(keep, line)
  }

  paste(keep, collapse = "\n")
}

.ms_context_text_from_docx <- function(path) {
  tmp_dir <- tempfile("metasalmon-docx-")
  dir.create(tmp_dir)
  on.exit(unlink(tmp_dir, recursive = TRUE, force = TRUE), add = TRUE)

  utils::unzip(path, files = "word/document.xml", exdir = tmp_dir)
  document_path <- file.path(tmp_dir, "word", "document.xml")
  if (!file.exists(document_path)) {
    cli::cli_abort("DOCX context file {.path {path}} does not contain {.file word/document.xml}.", class = .ms_condition_classes("error", "llm"))
  }

  doc <- xml2::read_xml(document_path)
  ns <- xml2::xml_ns(doc)
  paragraphs <- xml2::xml_find_all(doc, ".//w:p", ns = ns)
  paragraph_text <- vapply(paragraphs, function(node) {
    runs <- xml2::xml_find_all(node, ".//w:t", ns = ns)
    text <- trimws(xml2::xml_text(runs))
    text <- text[nzchar(text)]
    paste(text, collapse = "")
  }, character(1L))
  paragraph_text <- paragraph_text[nzchar(trimws(paragraph_text))]
  paste(paragraph_text, collapse = "\n")
}

.ms_context_text_from_html <- function(path) {
  doc <- xml2::read_html(path)
  scope <- xml2::xml_find_first(doc, ".//body")
  if (inherits(scope, "xml_missing")) {
    scope <- doc
  }

  nodes <- xml2::xml_find_all(
    scope,
    ".//text()[normalize-space() and not(ancestor::script) and not(ancestor::style)]"
  )
  text <- trimws(xml2::xml_text(nodes))
  text <- text[nzchar(text)]
  paste(text, collapse = "\n")
}

.ms_validate_llm_context_files <- function(context_files) {
  if (is.null(context_files)) {
    return(invisible(NULL))
  }

  if (!is.character(context_files)) {
    cli::cli_abort(c(
      "{.arg llm_context_files} must be a character vector of local file paths.",
      "i" = "Pass paths such as {.code \"./00_data/Data_dictionary_final_dataset.csv\"}, not a parsed data frame, tibble, XML document, or R Markdown object."
    ), class = .ms_condition_classes("error", "llm"))
  }

  bad <- is.na(context_files) | !nzchar(trimws(context_files))
  if (any(bad)) {
    cli::cli_abort("{.arg llm_context_files} must not contain missing or empty paths.", class = .ms_condition_classes("error", "llm"))
  }

  invisible(NULL)
}

.ms_warn_if_llm_context_ignored <- function(llm_assess,
                                            context_files = NULL,
                                            context_text = NULL) {
  has_files <- !is.null(context_files) && length(context_files) > 0L
  has_text <- !is.null(context_text) && nzchar(trimws(paste(context_text, collapse = " ")))

  if (!isTRUE(llm_assess) && has_files) {
    cli::cli_warn(c(
      "{.arg llm_context_files} is ignored unless {.code llm_assess = TRUE}.",
      "i" = "Supplying context files does not automatically enable LLM review, because that can trigger network/API use."
    ), class = .ms_condition_classes("warning", "llm"))
  }
  if (!isTRUE(llm_assess) && has_text) {
    cli::cli_warn(c(
      "{.arg llm_context_text} is ignored unless {.code llm_assess = TRUE}.",
      "i" = "Supplying context text does not automatically enable LLM review, because that can trigger network/API use."
    ), class = .ms_condition_classes("warning", "llm"))
  }

  invisible(NULL)
}

.ms_apply_llm_context_policy <- function(llm_assess,
                                         context_files = NULL,
                                         context_text = NULL) {
  .ms_validate_llm_context_files(context_files)
  .ms_warn_if_llm_context_ignored(
    llm_assess = llm_assess,
    context_files = context_files,
    context_text = context_text
  )
  invisible(NULL)
}

.ms_warn_if_llm_semantic_options_ignored <- function(seed_semantics, llm_requested) {
  if (isTRUE(seed_semantics) || !isTRUE(llm_requested)) {
    return(invisible(FALSE))
  }

  cli::cli_warn(c(
    "Ignoring LLM semantic options because {.code seed_semantics = FALSE}.",
    "i" = "Enable {.code seed_semantics = TRUE} to generate semantic suggestions or call {.fn suggest_semantics} later with the same LLM/context arguments."
  ), class = .ms_condition_classes("warning", "llm"))
  invisible(TRUE)
}

# Read a plain-text context file as UTF-8, with a Latin-1/Windows-1252 fallback.
# readLines(encoding = "UTF-8") only *marks* the bytes as UTF-8 without verifying
# them, so a Latin-1/Windows-1252 file (common for field-data CSVs) would be left
# mis-encoded and the later enc2utf8() call would not repair it. Detect invalid
# UTF-8 and re-decode from the most likely single-byte encoding instead.
.ms_read_text_utf8 <- function(path) {
  text <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  if (!nzchar(text) || all(validUTF8(text))) {
    return(text)
  }
  native <- paste(readLines(path, warn = FALSE), collapse = "\n")
  converted <- iconv(native, from = "windows-1252", to = "UTF-8", sub = "")
  if (is.na(converted) || !nzchar(converted)) {
    converted <- iconv(native, from = "latin1", to = "UTF-8", sub = "")
  }
  if (is.na(converted)) text else converted
}

.ms_context_text_from_file <- function(path) {
  normalized <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (!file.exists(normalized)) {
    cli::cli_abort("Context file does not exist: {.path {path}}", class = .ms_condition_classes("error", "llm"))
  }

  ext <- tolower(tools::file_ext(normalized))
  supported_extensions <- .ms_supported_context_extensions()
  if (!ext %in% supported_extensions) {
    cli::cli_warn(
      "Skipping unsupported context file {.path {path}}. Supported extensions: {.val {(supported_extensions)}}",
      class = .ms_condition_classes("warning", "llm")
    )
    return(NULL)
  }

  if (ext %in% c("xls", "xlsx", "xlsm")) {
    text <- .ms_context_text_from_excel(normalized)
  } else if (identical(ext, "pdf")) {
    if (!requireNamespace("pdftools", quietly = TRUE)) {
      cli::cli_abort(
        c(
          "PDF context files require the optional {.pkg pdftools} package.",
          "i" = "Install it with {.code install.packages('pdftools')} or remove the PDF from {.arg llm_context_files}."
        ),
        class = .ms_condition_classes("error", "llm")
      )
    }
    pages <- pdftools::pdf_text(normalized)
    text <- paste(pages, collapse = "\n\n")
  } else if (ext %in% c("htm", "html")) {
    text <- .ms_context_text_from_html(normalized)
  } else if (ext %in% c("rmd", "qmd")) {
    text <- .ms_context_text_from_rmarkdown(normalized)
  } else if (identical(ext, "docx")) {
    text <- .ms_context_text_from_docx(normalized)
  } else {
    text <- .ms_read_text_utf8(normalized)
  }

  text <- enc2utf8(text)
  text <- trimws(text)
  if (!nzchar(text)) {
    cli::cli_warn("Skipping empty context file {.path {path}}.", class = .ms_condition_classes("warning", "llm"))
    return(NULL)
  }

  list(
    path = normalized,
    source = basename(normalized),
    text = text
  )
}

.ms_chunk_context_text <- function(text, source, chunk_chars = 2200L, overlap_chars = 200L) {
  text <- enc2utf8(as.character(text[[1]] %||% ""))
  if (!nzchar(trimws(text))) {
    return(tibble::tibble())
  }

  chunk_chars <- max(400L, as.integer(chunk_chars[[1]] %||% 2200L))
  overlap_chars <- max(0L, min(as.integer(overlap_chars[[1]] %||% 200L), chunk_chars %/% 2L))
  starts <- seq.int(1L, nchar(text), by = max(1L, chunk_chars - overlap_chars))

  purrr::map_dfr(seq_along(starts), function(i) {
    start <- starts[[i]]
    end <- min(nchar(text), start + chunk_chars - 1L)
    tibble::tibble(
      source = source,
      chunk_id = paste0(source, "#", i),
      chunk_text = trimws(substr(text, start, end))
    )
  }) |> dplyr::filter(nzchar(.data$chunk_text))
}

.ms_context_tokens <- function(...) {
  text <- paste(unlist(list(...)), collapse = " ")
  text <- tolower(text)
  text <- gsub("([a-z0-9])([A-Z])", "\\1 \\2", text, perl = TRUE)
  text <- gsub("[^a-z0-9]+", " ", text)
  tokens <- unlist(strsplit(text, "\\s+"))
  tokens <- tokens[nzchar(tokens)]
  tokens[nchar(tokens) >= 3L]
}

.ms_score_context_chunks <- function(chunks, target_row, candidate_rows, max_chunks = 4L) {
  if (nrow(chunks) == 0) {
    return(chunks)
  }

  query_bits <- c(
    target_row$search_query[[1]] %||% "",
    target_row$target_label[[1]] %||% "",
    target_row$target_description[[1]] %||% "",
    target_row$column_label[[1]] %||% "",
    target_row$column_description[[1]] %||% "",
    candidate_rows$label %||% character(),
    candidate_rows$definition %||% character()
  )
  query_tokens <- unique(.ms_context_tokens(query_bits))
  if (length(query_tokens) == 0) {
    return(utils::head(chunks, max_chunks))
  }

  chunks$context_score <- vapply(chunks$chunk_text, function(text) {
    chunk_tokens <- .ms_context_tokens(text)
    if (length(chunk_tokens) == 0) {
      return(0)
    }
    sum(query_tokens %in% chunk_tokens)
  }, numeric(1))

  # Radix, because this order reaches the review packet's bytes and its
  # `packet_id` (hub item B-326): the `source` tie-break is character text,
  # and a locale-collated sort would rank two sources differently on two
  # machines.
  chunks <- chunks[order(-chunks$context_score, nchar(chunks$chunk_text), chunks$source, method = "radix"), , drop = FALSE]
  utils::head(chunks, max(1L, as.integer(max_chunks[[1]] %||% 4L)))
}

# Make context source labels unique. basename() collisions (e.g. two files named
# README.md in different folders) would otherwise produce colliding chunk_ids and
# silently merge in the user-visible llm_context_sources column. Labels that are
# already unique are left untouched so the observable source-reporting contract is
# preserved; collisions are disambiguated with the parent directory, then a
# numeric suffix as a final safety net.
.ms_unique_context_sources <- function(raw_context) {
  if (length(raw_context) < 2L) {
    return(raw_context)
  }
  sources <- vapply(raw_context, function(x) as.character(x$source %||% ""), character(1))
  dup_labels <- unique(sources[duplicated(sources)])
  if (length(dup_labels) == 0L) {
    return(raw_context)
  }
  for (i in seq_along(raw_context)) {
    if (!sources[[i]] %in% dup_labels) {
      next
    }
    path <- raw_context[[i]]$path
    if (!is.null(path) && !is.na(path) && nzchar(path)) {
      parent <- basename(dirname(path))
      if (nzchar(parent) && !parent %in% c(".", "/")) {
        raw_context[[i]]$source <- file.path(parent, sources[[i]])
      }
    }
  }
  final <- vapply(raw_context, function(x) as.character(x$source %||% ""), character(1))
  if (anyDuplicated(final) > 0L) {
    final <- make.unique(final, sep = " #")
    for (i in seq_along(raw_context)) {
      raw_context[[i]]$source <- final[[i]]
    }
  }
  raw_context
}

.ms_collect_context_chunks <- function(context_files = NULL,
                                       context_text = NULL) {
  .ms_validate_llm_context_files(context_files)

  raw_context <- list()
  if (!is.null(context_files) && length(context_files) > 0) {
    raw_context <- c(raw_context, lapply(context_files, .ms_context_text_from_file))
  }
  inline_text <- character()
  if (!is.null(context_text)) {
    inline_text <- trimws(as.character(context_text))
    inline_text <- inline_text[
      !is.na(inline_text) & nzchar(inline_text)
    ]
  }

  raw_context <- Filter(Negate(is.null), raw_context)
  if (length(raw_context) == 0L && length(inline_text) == 0L) {
    return(tibble::tibble())
  }

  raw_context <- .ms_unique_context_sources(raw_context)

  file_chunks <- purrr::map_dfr(raw_context, function(item) {
    .ms_chunk_context_text(item$text, item$source)
  })
  inline_chunks <- purrr::imap_dfr(inline_text, function(text, item_index) {
    chunks <- .ms_chunk_context_text(text, "inline_context")
    if (nrow(chunks) > 0L) {
      chunks$chunk_id <- paste0(
        "inline_context[",
        item_index,
        "]#",
        seq_len(nrow(chunks))
      )
    }
    chunks
  })
  pool <- dplyr::bind_rows(file_chunks, inline_chunks)
  # The review packet records each context input with its SHA-256 (hub item
  # B-326): a file by the digest of its bytes, inline text by the digest of
  # the text. Attached here, where the source labels are assigned, so the
  # packet's labels and the excerpts' labels are one rendering.
  attr(pool, "context_inputs") <- dplyr::bind_rows(
    purrr::map_dfr(raw_context, function(item) {
      tibble::tibble(
        source = as.character(item$source),
        kind = "file",
        sha256 = digest::digest(
          readBin(item$path, what = "raw", n = file.info(item$path)$size),
          algo = "sha256",
          serialize = FALSE
        )
      )
    }),
    purrr::imap_dfr(inline_text, function(text, item_index) {
      tibble::tibble(
        source = paste0("inline_context[", item_index, "]"),
        kind = "text",
        sha256 = digest::digest(charToRaw(enc2utf8(text)), algo = "sha256", serialize = FALSE)
      )
    })
  )
  pool
}

.ms_prepare_context_chunks <- function(target_row,
                                       candidate_rows,
                                       max_chunks = 4L,
                                       context_chunk_pool = NULL) {
  chunks <- context_chunk_pool
  if (is.null(chunks)) {
    cli::cli_abort(
      "{.fn .ms_prepare_context_chunks} requires a pre-collected context chunk pool.",
      class = .ms_condition_classes("error", "llm")
    )
  }
  if (nrow(chunks) == 0) {
    return(chunks)
  }

  .ms_score_context_chunks(chunks, target_row = target_row, candidate_rows = candidate_rows, max_chunks = max_chunks)
}

.ms_llm_candidate_payload <- function(candidate_rows) {
  purrr::map(seq_len(nrow(candidate_rows)), function(i) {
    list(
      candidate_index = i,
      label = candidate_rows$label[[i]] %||% "",
      iri = candidate_rows$iri[[i]] %||% "",
      source = candidate_rows$source[[i]] %||% "",
      ontology = candidate_rows$ontology[[i]] %||% "",
      definition = candidate_rows$definition[[i]] %||% "",
      lexical_score = if ("score" %in% names(candidate_rows)) candidate_rows$score[[i]] else NA_real_,
      retrieval_query = if ("retrieval_query" %in% names(candidate_rows)) candidate_rows$retrieval_query[[i]] else candidate_rows$search_query[[i]] %||% "",
      retrieval_pass = if ("retrieval_pass" %in% names(candidate_rows)) candidate_rows$retrieval_pass[[i]] else 1L
    )
  })
}

.ms_llm_context_payload <- function(context_chunks) {
  purrr::map(seq_len(nrow(context_chunks)), function(i) {
    list(
      source = context_chunks$source[[i]],
      chunk_id = context_chunks$chunk_id[[i]],
      excerpt = context_chunks$chunk_text[[i]]
    )
  })
}

.ms_llm_bundle_group_cols <- function() {
  .ms_semantic_bundle_group_cols()
}

.ms_llm_bundle_key_df <- function(df) {
  .ms_semantic_bundle_key_df(df)
}

.ms_llm_bundle_payload <- function(bundle_group, max_candidates = 2L) {
  bundle_group <- tibble::as_tibble(bundle_group)
  if (nrow(bundle_group) == 0) {
    return(list())
  }

  if (!".ms_row_order" %in% names(bundle_group)) {
    bundle_group$.ms_row_order <- seq_len(nrow(bundle_group))
  }

  role_order <- c(
    "variable", "property", "entity", "unit", "constraint",
    "statistical_modifier", "method"
  )
  roles <- unique(as.character(bundle_group$dictionary_role %||% character()))
  roles <- c(intersect(role_order, roles), setdiff(roles, role_order))

  Filter(Negate(is.null), purrr::map(roles, function(role) {
    role_rows <- bundle_group[bundle_group$dictionary_role == role, , drop = FALSE]
    if (nrow(role_rows) == 0) {
      return(NULL)
    }
    role_rows <- role_rows[order(role_rows$.ms_row_order), , drop = FALSE]
    role_rows <- utils::head(role_rows, max(1L, as.integer(max_candidates[[1]] %||% 2L)))
    list(
      dictionary_role = role,
      target_sdp_field = role_rows$target_sdp_field[[1]] %||% NA_character_,
      search_query = role_rows$search_query[[1]] %||% NA_character_,
      target_label = role_rows$target_label[[1]] %||% NA_character_,
      target_description = role_rows$target_description[[1]] %||% NA_character_,
      candidates = .ms_llm_candidate_payload(role_rows)
    )
  }))
}

.ms_llm_decomposition_slot_values <- function(target_row) {
  slot_fields <- intersect(
    c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri", "statistical_modifier_iri"),
    names(target_row)
  )
  if (length(slot_fields) == 0) {
    return(NULL)
  }

  stats::setNames(
    lapply(slot_fields, function(field) target_row[[field]][[1]] %||% NA_character_),
    slot_fields
  )
}

.ms_llm_target_payload <- function(target_row,
                                   candidate_rows,
                                   context_chunks,
                                   target_key = NULL,
                                   bundle_context = NULL) {
  payload <- list(
    target = list(
      dataset_id = target_row$dataset_id[[1]] %||% NA_character_,
      table_id = target_row$table_id[[1]] %||% NA_character_,
      column_name = target_row$column_name[[1]] %||% NA_character_,
      column_role = if ("column_role" %in% names(target_row)) target_row$column_role[[1]] %||% NA_character_ else NA_character_,
      dictionary_role = target_row$dictionary_role[[1]] %||% NA_character_,
      target_scope = target_row$target_scope[[1]] %||% NA_character_,
      target_sdp_field = target_row$target_sdp_field[[1]] %||% NA_character_,
      target_label = target_row$target_label[[1]] %||% NA_character_,
      target_description = target_row$target_description[[1]] %||% NA_character_,
      search_query = target_row$search_query[[1]] %||% NA_character_,
      target_query_basis = target_row$target_query_basis[[1]] %||% NA_character_,
      target_query_context = target_row$target_query_context[[1]] %||% NA_character_
    ),
    candidates = .ms_llm_candidate_payload(candidate_rows),
    context_excerpts = .ms_llm_context_payload(context_chunks)
  )

  slot_values <- .ms_llm_decomposition_slot_values(target_row)
  if (!is.null(slot_values)) {
    payload$current_slots <- slot_values
  }

  if (!is.null(bundle_context) && length(bundle_context) > 0) {
    payload$bundle_context <- bundle_context
  }

  if (!is.null(target_key) && !is.na(target_key) && nzchar(target_key)) {
    payload$target_key <- target_key
  }

  payload
}

.ms_llm_should_route_to_decomposition <- function(target_row) {
  target_row <- tibble::as_tibble(target_row)
  if (nrow(target_row) == 0) {
    return(FALSE)
  }

  target_scope <- tolower(.ms_llm_non_empty_string(if ("target_scope" %in% names(target_row)) target_row$target_scope[[1]] else NA_character_))
  if (identical(target_scope, "code")) {
    return(FALSE)
  }

  dictionary_role <- tolower(.ms_llm_non_empty_string(if ("dictionary_role" %in% names(target_row)) target_row$dictionary_role[[1]] else NA_character_))
  target_field <- tolower(.ms_llm_non_empty_string(if ("target_sdp_field" %in% names(target_row)) target_row$target_sdp_field[[1]] else NA_character_))
  column_role <- tolower(.ms_llm_non_empty_string(if ("column_role" %in% names(target_row)) target_row$column_role[[1]] else NA_character_))
  text <- tolower(paste(
    if ("search_query" %in% names(target_row)) target_row$search_query[[1]] %||% "" else "",
    if ("target_label" %in% names(target_row)) target_row$target_label[[1]] %||% "" else "",
    if ("target_description" %in% names(target_row)) target_row$target_description[[1]] %||% "" else "",
    if ("column_label" %in% names(target_row)) target_row$column_label[[1]] %||% "" else "",
    if ("column_description" %in% names(target_row)) target_row$column_description[[1]] %||% "" else ""
  ))

  measurement_like <- column_role %in% c("measurement", "ratio", "index") ||
    grepl(
      "\\b(count|abundance|weight|mass|length|width|height|depth|temperature|ratio|rate|density|concentration|biomass|cpue|effort|volume|area|proportion|percentage)\\b",
      text,
      perl = TRUE
    )

  if (!measurement_like) {
    return(FALSE)
  }

  dictionary_role %in% c("variable", "property", "entity", "unit", "constraint", "statistical_modifier", "method") ||
    target_field %in% c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri", "statistical_modifier_iri")
}

.ms_llm_generic_system_prompt <- function() {
  paste(
    "You are assessing ontology candidate matches for the metasalmon R package.",
    "Choose only from the provided candidates; never invent an IRI.",
    "Return JSON only with keys decision, selected_candidate_index, confidence, rationale, missing_context, retry_query, suggested_label, suggested_definition, suggested_namespace.",
    "decision must be one of accept, review, retry_search, request_new_term, reject_shortlist.",
    "If decision is accept, selected_candidate_index must point to exactly one provided candidate.",
    "If no provided candidate is clearly acceptable, return review and set selected_candidate_index to null.",
    "If the shortlist family looks wrong, use retry_search and provide a short retry_query.",
    "If every provided candidate is off-topic or the wrong semantic family, use reject_shortlist and explain why in rationale.",
    "If the ontology likely lacks the right concept, use request_new_term and provide suggested_label, suggested_definition, and suggested_namespace.",
    "selected_candidate_index must be null when no candidate should be selected.",
    "missing_context must be an empty string when nothing material is missing; otherwise return a short plain-language note, not a filename or boolean.",
    "confidence must be a number between 0 and 1."
  )
}

.ms_llm_decomposition_system_prompt <- function() {
  paste(
    "You are assessing ontology candidate matches for the metasalmon R package by running a chat_decomposition()-style review.",
    "Preserve each candidate's native ontology type; do not assume the whole-variable term is a SKOS concept.",
    "Assess the current slot in the context of the whole decomposition.",
    "Choose only from the provided candidates; never invent an IRI.",
    "Role-fit beats topical relatedness: the best nearby term is still wrong if it does not fit the slot.",
    "Reason about the whole variable first, then assess the current slot.",
    "Treat procedure context as usedProcedure-style context; a method is never a dictionary slot, and method targets appear only for code values resolving through codes.csv.",
    "For constraint_iri, choose a candidate only when it adds qualifying context that changes meaning, not when it merely restates obvious field context such as a generic catch framing.",
    "For statistical_modifier_iri, choose a candidate only when the column is an aggregation or summary (mean, maximum, minimum, total, peak); it is part of variable identity under I-ADOPT.",
    "For a method target on a code value, choose a candidate only when the code explicitly names a method, protocol, gear, or estimation procedure.",
    "If the shortlist is the wrong candidate family, prefer retry_search with a better lexical query.",
    "If no precise existing term appears available, prefer request_new_term over forcing a weak local winner.",
    "Return JSON only with keys decision, selected_candidate_index, confidence, rationale, missing_context, bundle_summary, retry_query, suggested_label, suggested_definition, suggested_namespace.",
    "decision must be one of accept, review, retry_search, request_new_term, reject_shortlist.",
    "If decision is accept, selected_candidate_index must point to exactly one provided candidate for the current slot.",
    "If decision is retry_search, selected_candidate_index must be null and retry_query must be a short plain-language lexical query.",
    "If decision is request_new_term, selected_candidate_index must be null and suggested_label, suggested_definition, and suggested_namespace should be filled when possible.",
    "If every candidate is off-topic or the wrong semantic family for the current slot, use reject_shortlist and explain why in rationale.",
    "selected_candidate_index must be null when no candidate should be selected.",
    "missing_context must be an empty string when nothing material is missing; otherwise return a short plain-language note.",
    "confidence must be a number between 0 and 1."
  )
}

.ms_llm_messages_for_target <- function(target_row, candidate_rows, context_chunks) {
  payload <- .ms_llm_target_payload(target_row, candidate_rows, context_chunks)

  user_prompt <- paste(
    "Assessment payload:",
    jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    "\n\nReturn JSON only."
  )

  list(
    list(role = "system", content = .ms_llm_generic_system_prompt()),
    list(role = "user", content = user_prompt)
  )
}

.ms_llm_messages_for_decomposition_target <- function(record) {
  payload <- .ms_llm_target_payload(
    record$group[1, , drop = FALSE],
    record$candidate_rows,
    record$context_chunks,
    target_key = record$group_name,
    bundle_context = .ms_llm_bundle_payload(record$bundle_group, max_candidates = 2L)
  )

  user_prompt <- paste(
    "Decomposition assessment payload:",
    jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    "\n\nReturn JSON only."
  )

  list(
    list(role = "system", content = .ms_llm_decomposition_system_prompt()),
    list(role = "user", content = user_prompt)
  )
}

.ms_llm_messages_for_batch <- function(records) {
  payload <- purrr::map(records, function(record) {
    .ms_llm_target_payload(
      record$group[1, , drop = FALSE],
      record$candidate_rows,
      record$context_chunks,
      target_key = record$group_name
    )
  })

  system_prompt <- paste(
    "You are assessing ontology candidate matches for the metasalmon R package.",
    "Choose only from the provided candidates for each target; never invent an IRI.",
    "Return JSON only with a single top-level key named assessments.",
    "assessments must be an array of objects with keys target_key, decision, selected_candidate_index, confidence, rationale, missing_context, retry_query, suggested_label, suggested_definition, suggested_namespace.",
    "decision must be one of accept, review, retry_search, request_new_term, reject_shortlist.",
    "If decision is accept, selected_candidate_index must point to exactly one provided candidate.",
    "If decision is retry_search, selected_candidate_index must be null and retry_query must be a short plain-language lexical query.",
    "If decision is request_new_term, selected_candidate_index must be null and suggested_label, suggested_definition, and suggested_namespace should be filled when possible.",
    "If every candidate for a target is off-topic or the wrong semantic family, use reject_shortlist and explain why in rationale.",
    "selected_candidate_index must be null when no candidate should be selected.",
    "missing_context must be an empty string when nothing material is missing; otherwise return a short plain-language note, not a filename or boolean.",
    "confidence must be a number between 0 and 1."
  )

  user_prompt <- paste(
    "Assessment batch:",
    jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    "\n\nReturn JSON only."
  )

  list(
    list(role = "system", content = system_prompt),
    list(role = "user", content = user_prompt)
  )
}

.ms_llm_target_group_cols <- function() {
  .ms_semantic_target_group_cols()
}

.ms_llm_group_key_df <- function(df) {
  .ms_semantic_group_key_df(df)
}

.ms_llm_exploration_confidence_threshold <- function(config) {
  if (.ms_llm_uses_openrouter_free(config$provider, config$model)) {
    return(0.6)
  }
  0.55
}

.ms_llm_should_explore <- function(assessment_row, config) {
  assessment_row <- tibble::as_tibble(assessment_row)
  if (nrow(assessment_row) == 0) {
    return(FALSE)
  }

  if (!is.na(assessment_row$llm_error[[1]]) && nzchar(assessment_row$llm_error[[1]])) {
    return(FALSE)
  }

  decision <- .ms_llm_non_empty_string(assessment_row$llm_decision[[1]] %||% NA_character_)
  confidence <- suppressWarnings(as.numeric(assessment_row$llm_confidence[[1]] %||% NA_real_))
  if (is.na(decision)) {
    return(FALSE)
  }

  # reject_shortlist always explores: it gets one chance to find a better
  # candidate before .ms_llm_escalate_unresolved_rejection() escalates a still-
  # rejected target to request_new_term.
  decision %in% c("review", "retry_search", "reject_shortlist") ||
    (identical(decision, "request_new_term") && (is.na(confidence) || confidence < 0.8)) ||
    is.na(confidence) || confidence < .ms_llm_exploration_confidence_threshold(config)
}

.ms_llm_query_exploration_role_guidance <- function(target_row) {
  role <- tolower(.ms_llm_non_empty_string(target_row$dictionary_role[[1]] %||% NA_character_))
  switch(role,
    variable = "Suggest short noun phrases that describe the whole variable, not just a nearby broad concept.",
    property = "Suggest phrases that name the measured attribute or phenomenon (for example weight of catch rather than generic context terms).",
    entity = "Suggest phrases that name the thing or aggregate being measured.",
    unit = "Suggest phrases that name the expected unit or enumeration unit only when the current shortlist looks wrong.",
    constraint = "Suggest qualifier phrases only when the field meaning truly depends on contextual qualification; generic catch wording alone is usually too weak.",
    method = "Suggest procedure / protocol / gear / estimation phrases only when the field explicitly implies a procedure.",
    ""
  )
}

.ms_llm_normalize_query_text <- function(x) {
  text <- .ms_llm_non_empty_string(x)
  if (is.na(text)) {
    return(NA_character_)
  }
  trimws(gsub("\\s+", " ", text))
}

# Fold case over the ASCII letters only, identically in every locale.
# `tolower()` folds non-ASCII letters according to the locale, so a
# comparison built on it answers differently on different machines: the
# retry-query duplicate check called a pair differing only in an accented
# letter's case a duplicate under en_US.UTF-8 and not under C (hub item
# B-361, defect 5). metasalmonpy's B-362 mirrors this rule exactly.
.ms_ascii_tolower <- function(x) {
  chartr("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", x)
}

# A retry query is an identifier when it is a URL, a URN, a DOI, or a CURIE
# with no whitespace, whatever letters the CURIE holds. The CURIE's local part
# is `[^[:space:]]+`, the class the normalizer's `\\s` collapses, so after
# normalization the only whitespace it can meet is a single space. It was
# `[^\\s]+`, and R's default TRE engine reads a backslash inside a bracket
# expression literally, so that class meant "neither a backslash nor the
# letter s": `smn:species` was a lexical query and `abc:d e` an identifier
# (hub item B-380; metasalmonpy reproduced the quirk on purpose under B-362
# and retires it under B-381).
.ms_llm_query_looks_like_identifier <- function(x) {
  text <- .ms_llm_normalize_query_text(x)
  if (is.na(text)) {
    return(FALSE)
  }

  grepl("^(https?://|urn:|doi:)", text, ignore.case = TRUE) ||
    grepl("^[A-Za-z][A-Za-z0-9._+-]*:[^[:space:]]+$", text)
}

.ms_llm_classify_retry_query <- function(retry_query, original_query) {
  retry <- .ms_llm_normalize_query_text(retry_query)
  original <- .ms_llm_normalize_query_text(original_query)
  disposition <- if (is.na(retry)) {
    "invalid"
  } else if (!is.na(original) &&
      identical(.ms_ascii_tolower(retry), .ms_ascii_tolower(original))) {
    "duplicate_original_query"
  } else if (.ms_llm_query_looks_like_identifier(retry)) {
    "identifier_like"
  } else {
    "use_query"
  }

  list(
    query = retry,
    original_query = original,
    disposition = disposition,
    rejection_reason = if (identical(
      disposition,
      "duplicate_original_query"
    )) {
      "duplicate_original_query"
    } else {
      NA_character_
    }
  )
}

.ms_llm_apply_retry_query_classification <- function(assessment,
                                                     classification) {
  if (!identical(
    classification$disposition,
    "duplicate_original_query"
  )) {
    return(assessment)
  }

  assessment$llm_retry_query_rejection_reason <-
    classification$rejection_reason
  note <- paste(
    "Retry query matched the original query after case and whitespace normalization;",
    "the retry was not issued."
  )
  existing <- .ms_llm_non_empty_string(
    assessment$llm_rationale[[1]] %||% NA_character_
  )
  assessment$llm_rationale <- if (is.na(existing)) {
    note
  } else {
    paste(existing, note)
  }
  assessment
}

.ms_llm_messages_for_query_exploration <- function(record, assessment_row) {
  payload <- .ms_llm_target_payload(
    record$group[1, , drop = FALSE],
    record$candidate_rows,
    record$context_chunks,
    target_key = record$group_name,
    bundle_context = if (isTRUE(record$decomposition_mode)) .ms_llm_bundle_payload(record$bundle_group, max_candidates = 2L) else NULL
  )
  payload$previous_assessment <- list(
    decision = assessment_row$llm_decision[[1]] %||% NA_character_,
    confidence = assessment_row$llm_confidence[[1]] %||% NA_real_,
    rationale = assessment_row$llm_rationale[[1]] %||% NA_character_,
    missing_context = assessment_row$llm_missing_context[[1]] %||% NA_character_,
    bundle_summary = assessment_row$llm_bundle_summary[[1]] %||% NA_character_
  )

  system_prompt <- paste(
    "You are improving deterministic ontology candidate retrieval for the metasalmon R package.",
    "Do not propose IRIs, CURIEs, ontology identifiers, or candidate indexes.",
    "When the current shortlist looks weak, suggest at most 2 short alternate lexical search queries that may retrieve better candidates.",
    .ms_llm_query_exploration_role_guidance(record$group[1, , drop = FALSE]),
    "Use plain text noun phrases only, grounded in the target description and supplied context.",
    "Return JSON only with keys alternate_queries and rationale.",
    "alternate_queries must be an array with 0 to 2 plain-text search strings."
  )

  user_prompt <- paste(
    "Exploration payload:",
    jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE, null = "null"),
    "\n\nReturn JSON only."
  )

  list(
    list(role = "system", content = system_prompt),
    list(role = "user", content = user_prompt)
  )
}

.ms_llm_validate_exploration_queries <- function(result, original_query, max_queries = 2L) {
  raw_queries <- result$alternate_queries %||% result$queries %||% result$suggested_queries %||% NULL
  if (is.null(raw_queries)) {
    return(character())
  }
  if (is.character(raw_queries)) {
    raw_queries <- as.list(raw_queries)
  }
  if (!is.list(raw_queries) || length(raw_queries) == 0) {
    return(character())
  }

  queries <- vapply(raw_queries, .ms_llm_normalize_query_text, character(1))
  queries <- queries[!is.na(queries) & nzchar(queries)]
  if (length(queries) == 0) {
    return(character())
  }

  original_norm <- .ms_llm_normalize_query_text(original_query)
  keep <- !vapply(queries, .ms_llm_query_looks_like_identifier, logical(1))
  if (!is.na(original_norm) && nzchar(original_norm)) {
    keep <- keep & tolower(queries) != tolower(original_norm)
  }
  queries <- queries[keep]
  if (length(queries) == 0) {
    return(character())
  }

  queries <- queries[!duplicated(tolower(queries))]
  utils::head(queries, max(0L, as.integer(max_queries[[1]] %||% 2L)))
}

.ms_llm_add_exploration_metadata <- function(assessment_row,
                                             used = FALSE,
                                             queries = character(),
                                             candidate_gain = 0L) {
  assessment_row <- tibble::as_tibble(assessment_row)
  if (nrow(assessment_row) == 0) {
    return(assessment_row)
  }

  assessment_row$llm_exploration_used <- isTRUE(used)
  assessment_row$llm_exploration_queries <- if (length(queries) > 0) paste(queries, collapse = " | ") else NA_character_
  assessment_row$llm_exploration_candidate_gain <- as.integer(candidate_gain[[1]] %||% 0L)
  assessment_row
}

.ms_llm_prompt_candidate_keys <- function(record) {
  if (is.null(record$candidate_rows) || nrow(record$candidate_rows) == 0) {
    return(character())
  }
  paste(record$candidate_rows$source, record$candidate_rows$iri, sep = "::")
}

.ms_llm_explore_record <- function(record,
                                   assessment_row,
                                   config,
                                   search_fn,
                                   sources,
                                   max_per_role,
                                   top_n,
                                   context_chunk_pool = NULL) {
  assessment_row <- .ms_llm_add_exploration_metadata(assessment_row)
  if (!.ms_llm_should_explore(assessment_row, config)) {
    return(list(record = record, assessment = assessment_row))
  }

  target <- record$group[1, , drop = FALSE]
  decision <- .ms_llm_non_empty_string(assessment_row$llm_decision[[1]] %||% NA_character_)
  queries <- character()
  if (identical(decision, "retry_search") && "llm_retry_query" %in% names(assessment_row)) {
    classification <- .ms_llm_classify_retry_query(
      assessment_row$llm_retry_query[[1]] %||% NA_character_,
      target$search_query[[1]]
    )
    assessment_row <- .ms_llm_apply_retry_query_classification(
      assessment_row,
      classification
    )
    if (identical(
      classification$disposition,
      "duplicate_original_query"
    )) {
      return(list(record = record, assessment = assessment_row))
    }

    if (identical(classification$disposition, "use_query")) {
      queries <- classification$query
    }
  }

  if (length(queries) == 0) {
    exploration_result <- tryCatch(
      .ms_llm_request_with_retries(
        messages = .ms_llm_messages_for_query_exploration(record, assessment_row),
        config = config
      ),
      error = function(e) e
    )
    if (inherits(exploration_result, "error")) {
      cli::cli_warn(
        "LLM exploration query suggestion failed for {.field {target$column_name[[1]] %||% target$target_sdp_field[[1]]}}: {conditionMessage(exploration_result)}",
        class = .ms_condition_classes("warning", "llm")
      )
      return(list(record = record, assessment = assessment_row))
    }

    queries <- tryCatch(
      .ms_llm_validate_exploration_queries(exploration_result, original_query = target$search_query[[1]]),
      error = function(e) {
        cli::cli_warn(
          "LLM exploration query validation failed for {.field {target$column_name[[1]] %||% target$target_sdp_field[[1]]}}: {conditionMessage(e)}",
          class = .ms_condition_classes("warning", "llm")
        )
        character()
      }
    )
  }
  if (length(queries) == 0) {
    return(list(record = record, assessment = assessment_row))
  }

  extra_rows <- purrr::map_dfr(seq_along(queries), function(i) {
    .ms_retrieve_semantic_target_candidates(
      target = target,
      sources = sources,
      max_per_role = max_per_role,
      search_fn = search_fn,
      query = queries[[i]],
      retrieval_pass = 2L
    )
  })

  updated_record <- record
  updated_assessment <- .ms_llm_add_exploration_metadata(
    assessment_row,
    used = TRUE,
    queries = queries,
    candidate_gain = 0L
  )
  if (nrow(extra_rows) == 0) {
    return(list(record = updated_record, assessment = updated_assessment))
  }

  merged_group <- .ms_merge_semantic_target_candidates(
    existing_rows = record$group,
    extra_rows = extra_rows,
    max_per_role = max_per_role
  )
  existing_keys <- unique(paste(record$group$source, record$group$iri, sep = "::"))
  merged_keys <- unique(paste(merged_group$source, merged_group$iri, sep = "::"))
  candidate_gain <- sum(!merged_keys %in% existing_keys)
  updated_assessment <- .ms_llm_add_exploration_metadata(
    updated_assessment,
    used = TRUE,
    queries = queries,
    candidate_gain = candidate_gain
  )

  merged_group$.ms_row_order <- seq_len(nrow(merged_group))
  updated_record <- .ms_llm_prepare_record(
    group_name = record$group_name,
    group = merged_group,
    config = config,
    top_n = top_n,
    context_chunk_pool = context_chunk_pool
  )

  if (candidate_gain <= 0 || identical(.ms_llm_prompt_candidate_keys(updated_record), .ms_llm_prompt_candidate_keys(record))) {
    # No useful exploration gain: keep the ORIGINAL record so the original
    # positional selected-candidate index still maps onto the original ordering.
    # (.ms_merge_semantic_target_candidates re-sorts/caps, so returning
    # updated_record here would remap a stale index onto a reordered shortlist.)
    return(list(record = record, assessment = updated_assessment))
  }

  reassessed <- .ms_llm_assess_one_record(updated_record, config)
  if (is.na(reassessed$llm_decision[[1]])) {
    return(list(
      record = record,
      assessment = .ms_llm_add_exploration_metadata(
        assessment_row,
        used = TRUE,
        queries = queries,
        candidate_gain = 0L
      )
    ))
  }

  reassessed <- .ms_llm_add_exploration_metadata(
    reassessed,
    used = TRUE,
    queries = queries,
    candidate_gain = candidate_gain
  )

  list(record = updated_record, assessment = reassessed)
}

# reject_shortlist means the model judged every candidate to be the wrong concept
# family. Exploration gets one chance to surface a better candidate; if the target
# still comes back rejected afterwards, escalate the outcome to request_new_term so
# the likely ontology gap is surfaced to the new-term workflow instead of being
# left as a dead-end rejection. A reassessment that turns into accept (or a softer
# review/retry_search) is left untouched.
#
# The rule is "any FINAL reject_shortlist escalates", whatever the decision
# before the retry was (hub item B-361, Brett's 2026-09-25 ruling on decision
# 10 of the S16 execplan). Until then this escalated only when the pre-retry
# decision was also a rejection, so retry_search followed by reject_shortlist
# was stored as a dead end, which contradicted AGENTS.md. `pre_assessment` may
# be NULL when there is no earlier answer for the target; it is used only to
# label the rationale when the earlier answer was itself a rejection.
.ms_llm_escalate_unresolved_rejection <- function(pre_assessment, explored) {
  assessment <- explored$assessment
  post_decision <- .ms_llm_non_empty_string(assessment$llm_decision[[1]] %||% NA_character_)
  if (!identical(post_decision, "reject_shortlist")) {
    return(explored)
  }

  pre_decision <- .ms_llm_non_empty_string(pre_assessment$llm_decision[[1]] %||% NA_character_)
  pre_rationale <- .ms_llm_non_empty_string(
    pre_assessment$llm_rationale[[1]] %||% NA_character_
  )
  post_rationale <- .ms_llm_non_empty_string(
    assessment$llm_rationale[[1]] %||% NA_character_
  )

  assessment$llm_decision <- "request_new_term"
  assessment$llm_selected_candidate_index <- NA_integer_
  assessment$llm_selected_iri <- NA_character_
  assessment$llm_selected_label <- NA_character_
  assessment$llm_escalated_from <- "reject_shortlist"

  rationale_parts <- character()
  if (identical(pre_decision, "reject_shortlist")) {
    # The earlier answer was a rejection too: keep both, labelled, when they
    # differ, and the initial one alone when the retry repeated it.
    if (!is.na(pre_rationale)) {
      rationale_parts <- c(
        rationale_parts,
        paste0("Initial shortlist rejection: ", pre_rationale)
      )
    }
    if (!is.na(post_rationale) &&
        (is.na(pre_rationale) || !identical(post_rationale, pre_rationale))) {
      rationale_parts <- c(
        rationale_parts,
        paste0("Post-retry shortlist rejection: ", post_rationale)
      )
    }
  } else if (!is.na(post_rationale)) {
    # The earlier answer was not a rejection (or there was none), so the
    # final rationale is the only rejection rationale and needs no label.
    rationale_parts <- c(rationale_parts, post_rationale)
  }
  note <- paste(
    "Shortlist rejected and exploration found no acceptable candidate;",
    "escalated to request_new_term so the likely ontology gap is surfaced."
  )
  assessment$llm_rationale <- paste(c(rationale_parts, note), collapse = " ")
  explored$assessment <- assessment
  explored
}

.ms_llm_extract_message_content <- function(body) {
  choices <- body$choices %||% list()
  if (length(choices) == 0) {
    cli::cli_abort("LLM response did not include any choices.", class = .ms_condition_classes("error", "llm"))
  }
  message <- choices[[1]]$message %||% list()
  content <- message$content %||% ""

  if (is.character(content)) {
    return(paste(content, collapse = "\n"))
  }
  if (is.list(content)) {
    text_parts <- vapply(content, function(part) {
      if (is.list(part) && identical(part$type %||% NA_character_, "text")) {
        return(as.character(part$text %||% ""))
      }
      if (is.character(part)) {
        return(part[[1]])
      }
      ""
    }, character(1))
    return(paste(text_parts[nzchar(text_parts)], collapse = "\n"))
  }

  as.character(content)
}

.ms_llm_clean_json_text <- function(text) {
  text <- trimws(as.character(text[[1]] %||% ""))
  text <- sub("^```json\\s*", "", text, perl = TRUE)
  text <- sub("^```\\s*", "", text, perl = TRUE)
  text <- sub("\\s*```$", "", text, perl = TRUE)
  text <- trimws(text)
  if (!nzchar(text)) {
    return(text)
  }

  chars <- strsplit(text, "", fixed = TRUE)[[1]]
  start <- which(chars %in% c("{", "["))[1]
  if (is.na(start)) {
    return(text)
  }

  open <- chars[[start]]
  close <- if (identical(open, "{")) "}" else "]"
  depth <- 0L
  in_string <- FALSE
  escaping <- FALSE

  for (i in seq.int(start, length(chars))) {
    ch <- chars[[i]]

    if (escaping) {
      escaping <- FALSE
      next
    }

    if (identical(ch, "\\") && in_string) {
      escaping <- TRUE
      next
    }

    if (identical(ch, "\"")) {
      in_string <- !in_string
      next
    }

    if (in_string) {
      next
    }

    if (identical(ch, open)) {
      depth <- depth + 1L
    } else if (identical(ch, close)) {
      depth <- depth - 1L
      if (depth == 0L) {
        return(trimws(substr(text, start, i)))
      }
    }
  }

  text
}

.ms_llm_build_chat_request_body <- function(messages, config) {
  body <- list(
    model = config$model,
    messages = messages
  )

  provider <- tolower(trimws(as.character(config$provider %||% "")))
  model <- tolower(trimws(as.character(config$model %||% "")))
  omit_temperature <- identical(provider, "openai") && grepl("^gpt-5", model)

  if (!omit_temperature) {
    body$temperature <- 0
  }

  if (!is.na(config$reasoning_effort %||% NA_character_)) {
    body$reasoning_effort <- config$reasoning_effort
  }

  body
}

# The one place metasalmon builds a chat-completions request (backlog #3, hub
# item B-3). Both default request functions reach a provider through here:
# `.ms_llm_chat_json_request()` for semantic review and `.ms_chat_http_request()`
# (R/chat-decomposition.R) for chat decomposition. So the endpoint, the
# authorization and content-type headers, the user agent, the timeout and
# OpenRouter's attribution headers are written once and cannot drift apart
# again; `tests/testthat/test-llm-chat-request.R` fails if a second function
# starts building this request for itself.
#
# Two things stay with each caller, on purpose:
#   * The body. Semantic review builds it with `.ms_llm_build_chat_request_body()`;
#     chat decomposition still sends a fixed temperature and so is not covered
#     by the GPT-5 temperature rule. Routing it through the body builder is hub
#     item B-128.
#   * The return shape. Semantic review returns the parsed JSON object and
#     aborts when there is none; chat decomposition returns
#     `list(content, data, raw)` with `data` NULL when the content is not JSON.
#     The review adapter's two-shape normalizer (`.ms_llm_review_response_data()`)
#     serves that second shape, and every shape a caller-supplied
#     `chat_request_fn` can return reaches it wrapped by `.ms_chat()`, so the
#     normalizer does not depend on these two functions having been separate.
.ms_llm_chat_request <- function(config, body) {
  req <- httr2::request(paste0(config$base_url, "/chat/completions")) |>
    httr2::req_method("POST") |>
    httr2::req_headers(
      Authorization = paste("Bearer", config$api_key),
      `Content-Type` = "application/json"
    ) |>
    httr2::req_user_agent(ms_user_agent()) |>
    httr2::req_timeout(seconds = config$timeout_seconds) |>
    httr2::req_body_json(body, auto_unbox = TRUE)

  if (identical(config$provider, "openrouter")) {
    req <- httr2::req_headers(
      req,
      `HTTP-Referer` = "https://salmon-data-mobilization.github.io/metasalmon/",
      `X-Title` = "metasalmon"
    )
  }

  req
}

# Sends a request built by `.ms_llm_chat_request()` and returns the provider's
# message text as `content` -- extracted, but neither cleaned nor parsed, because
# the two callers parse it differently -- with the decoded response body as `raw`.
.ms_llm_chat_completion <- function(config, body) {
  resp <- httr2::req_perform(.ms_llm_chat_request(config, body))
  httr2::resp_check_status(resp)
  raw <- httr2::resp_body_json(resp, simplifyVector = FALSE)

  list(
    content = .ms_llm_extract_message_content(raw),
    raw = raw
  )
}

.ms_llm_chat_json_request <- function(messages, config) {
  completion <- .ms_llm_chat_completion(
    config,
    .ms_llm_build_chat_request_body(messages, config)
  )
  parsed <- jsonlite::fromJSON(
    .ms_llm_clean_json_text(completion$content),
    simplifyVector = FALSE
  )

  if (!is.list(parsed)) {
    cli::cli_abort("LLM response was not a JSON object.", class = .ms_condition_classes("error", "llm"))
  }
  parsed
}

# Append a package note to a rationale that may be NA or empty. The parts join
# with one space and an absent rationale contributes nothing, so a downgrade
# with no rationale never starts with the literal text "NA " (hub item B-361,
# defect 4: `paste(c(NA, note))` rendered the NA, and `nzchar(NA)` is TRUE so
# the filter that was meant to drop it did not).
.ms_llm_append_note <- function(rationale, note) {
  parts <- c(rationale, note)
  parts <- parts[!is.na(parts) & nzchar(parts)]
  if (length(parts) == 0L) {
    return(NA_character_)
  }
  paste(parts, collapse = " ")
}

.ms_validate_llm_assessment <- function(result, candidate_rows) {
  decision <- tolower(.ms_llm_non_empty_string(result$decision %||% NA_character_))
  aliases <- c(propose_new_term = "request_new_term")
  if (!is.na(decision) && decision %in% names(aliases)) {
    decision <- aliases[[decision]]
  }
  allowed_decisions <- c("accept", "review", "retry_search", "request_new_term", "reject_shortlist")
  if (is.na(decision) || !decision %in% allowed_decisions) {
    cli::cli_abort("LLM assessment must return decision = accept, review, retry_search, request_new_term, or reject_shortlist.", class = .ms_condition_classes("error", "llm"))
  }

  # The index is read as a number here and cast to integer only once it has
  # passed the whole-number and range checks below. `as.integer()` truncates,
  # which is what let 1.9 select candidate 1 (hub item B-361, defect 3). A
  # value that is not a number at all reads as NA, meaning no candidate was
  # selected.
  selected_index <- .ms_llm_first_scalar(result$selected_candidate_index %||% NULL)
  if (is.null(selected_index) || identical(as.character(selected_index), "") || isFALSE(length(selected_index) > 0)) {
    selected_index <- NA_real_
  } else {
    selected_index <- suppressWarnings(as.numeric(selected_index))
  }

  confidence <- .ms_llm_scalar_numeric(result$confidence %||% NA_real_)
  if (is.na(confidence) || confidence < 0 || confidence > 1) {
    cli::cli_abort("LLM assessment confidence must be numeric and between 0 and 1.", class = .ms_condition_classes("error", "llm"))
  }

  rationale <- .ms_llm_non_empty_string(result$rationale %||% NA_character_)
  retry_query <- .ms_llm_optional_note(result$retry_query %||% result$alternate_query %||% NA_character_)
  bundle_summary <- .ms_llm_optional_note(result$bundle_summary %||% result$whole_variable_summary %||% NA_character_)
  suggested_label <- .ms_llm_optional_note(result$suggested_label %||% NA_character_)
  suggested_definition <- .ms_llm_optional_note(result$suggested_definition %||% NA_character_)
  suggested_namespace <- .ms_llm_optional_note(result$suggested_namespace %||% result$namespace %||% NA_character_)

  if (identical(decision, "accept") && is.na(selected_index)) {
    decision <- "review"
    rationale <- .ms_llm_append_note(
      rationale,
      "Model returned accept without selecting a candidate; downgraded to review."
    )
  }
  if (!identical(decision, "accept")) {
    # These decisions never select a candidate, so the index is cleared BEFORE
    # it is range-checked: a reject_shortlist carrying a stray out-of-range
    # index used to be downgraded to review here, and its ontology gap was
    # then never escalated (B-361, defect 2). reject_shortlist is preserved as
    # a distinct decision (not downgraded to review) so the stored
    # llm_decision carries the rejection; the orchestration later escalates a
    # final rejection to request_new_term via
    # .ms_llm_escalate_unresolved_rejection().
    selected_index <- NA_integer_
  } else if (selected_index != trunc(selected_index)) {
    cli::cli_abort(
      "LLM assessment selected_candidate_index must be a whole number, not {format(selected_index, digits = 15)}.",
      class = .ms_condition_classes("error", "llm")
    )
  } else if (selected_index < 1 || selected_index > nrow(candidate_rows)) {
    decision <- "review"
    selected_index <- NA_integer_
    rationale <- .ms_llm_append_note(
      rationale,
      "Model returned an out-of-range candidate index; downgraded to review."
    )
  } else {
    selected_index <- as.integer(selected_index)
  }
  if (identical(decision, "retry_search") && is.na(retry_query)) {
    decision <- "review"
    rationale <- .ms_llm_append_note(
      rationale,
      "Model requested retry_search without providing a retry query; downgraded to review."
    )
  }

  list(
    decision = decision,
    selected_candidate_index = selected_index,
    confidence = confidence,
    rationale = rationale,
    missing_context = .ms_llm_optional_note(result$missing_context %||% NA_character_),
    bundle_summary = bundle_summary,
    retry_query = retry_query,
    suggested_label = suggested_label,
    suggested_definition = suggested_definition,
    suggested_namespace = suggested_namespace
  )
}

.ms_llm_prepare_record <- function(group_name,
                                   group,
                                   config,
                                   top_n,
                                   context_chunk_pool = NULL,
                                   bundle_group = NULL) {
  group <- group[order(group$.ms_row_order), , drop = FALSE]
  candidate_rows <- utils::head(group, top_n)
  context_chunks <- .ms_prepare_context_chunks(
    target_row = group[1, , drop = FALSE],
    candidate_rows = candidate_rows,
    max_chunks = .ms_llm_context_chunk_limit(config),
    context_chunk_pool = context_chunk_pool
  )

  list(
    group_name = group_name,
    group = group,
    candidate_rows = candidate_rows,
    context_chunks = context_chunks,
    bundle_group = bundle_group,
    decomposition_mode = .ms_llm_should_route_to_decomposition(group[1, , drop = FALSE])
  )
}

.ms_llm_assess_one_record <- function(record, config) {
  messages <- if (isTRUE(record$decomposition_mode)) {
    .ms_llm_messages_for_decomposition_target(record)
  } else {
    .ms_llm_messages_for_target(record$group[1, , drop = FALSE], record$candidate_rows, record$context_chunks)
  }

  tryCatch(
    {
      validated <- .ms_llm_review_request_assessment(messages, record$candidate_rows, config)
      .ms_llm_review_success_assessment(
        target_row = record$group[1, , drop = FALSE],
        candidate_rows = record$candidate_rows,
        context_chunks = record$context_chunks,
        config = config,
        validated = validated
      )
    },
    error = function(e) {
      cli::cli_warn("LLM assessment failed for {.field {record$group$column_name[[1]] %||% record$group$target_sdp_field[[1]]}}: {conditionMessage(e)}", class = .ms_condition_classes("warning", "llm"))
      .ms_llm_review_empty_assessment(
        record$group[1, , drop = FALSE],
        config,
        error = .ms_redact_secrets(conditionMessage(e))
      )
    }
  )
}

.ms_llm_validate_batch_assessments <- function(result, records, config) {
  assessments <- result$assessments %||% NULL
  if (is.null(assessments) || !is.list(assessments) || length(assessments) == 0) {
    cli::cli_abort("LLM batch assessment must return a non-empty assessments array.", class = .ms_condition_classes("error", "llm"))
  }

  records_by_key <- stats::setNames(records, vapply(records, `[[`, character(1), "group_name"))
  rows <- vector("list", length(records_by_key))
  names(rows) <- names(records_by_key)
  fallback_reasons <- stats::setNames(rep(NA_character_, length(records_by_key)), names(records_by_key))
  seen_keys <- character()

  for (item in assessments) {
    if (!is.list(item)) {
      next
    }

    key <- .ms_llm_non_empty_string(item$target_key %||% NA_character_)
    if (is.na(key) || !key %in% names(records_by_key)) {
      next
    }

    if (key %in% seen_keys) {
      rows[key] <- list(NULL)
      # Force the duplicated key to per-target fallback, but do not clobber a
      # more specific reason already recorded for it (e.g. a validation error
      # from its first occurrence).
      if (is.na(fallback_reasons[[key]]) || !nzchar(fallback_reasons[[key]])) {
        fallback_reasons[[key]] <- paste0(
          "LLM batch response included duplicate assessment for target key '", key, "'."
        )
      }
      next
    }
    seen_keys <- c(seen_keys, key)

    validated <- tryCatch(
      .ms_validate_llm_assessment(item, records_by_key[[key]]$candidate_rows),
      error = function(e) e
    )
    if (inherits(validated, "error")) {
      fallback_reasons[[key]] <- conditionMessage(validated)
      next
    }

    record <- records_by_key[[key]]
    rows[[key]] <- .ms_llm_review_success_assessment(
      target_row = record$group[1, , drop = FALSE],
      candidate_rows = record$candidate_rows,
      context_chunks = record$context_chunks,
      config = config,
      validated = validated
    )
  }

  fallback_keys <- names(rows)[vapply(rows, is.null, logical(1))]
  if (length(fallback_keys) > 0) {
    missing_reasons <- is.na(fallback_reasons[fallback_keys]) | !nzchar(fallback_reasons[fallback_keys])
    fallback_reasons[fallback_keys[missing_reasons]] <-
      "LLM batch response did not include a usable assessment for this target key."
  }

  valid_keys <- names(rows)[!vapply(rows, is.null, logical(1))]
  out <- dplyr::bind_rows(rows[valid_keys])
  attr(out, "llm_batch_valid_keys") <- valid_keys
  attr(out, "llm_batch_fallback_keys") <- fallback_keys
  attr(out, "llm_batch_fallback_reasons") <- fallback_reasons[fallback_keys]

  out
}

.ms_llm_assess_record_batch <- function(records, config) {
  if (length(records) <= 1L || any(vapply(records, function(record) isTRUE(record$decomposition_mode), logical(1)))) {
    return(dplyr::bind_rows(lapply(records, .ms_llm_assess_one_record, config = config)))
  }

  messages <- .ms_llm_messages_for_batch(records)
  batch_result <- tryCatch(
    .ms_llm_request_with_retries(messages = messages, config = config),
    error = function(e) e
  )

  if (inherits(batch_result, "error")) {
    cli::cli_warn(
      "LLM batch assessment failed for {length(records)} targets; falling back to per-target review: {conditionMessage(batch_result)}",
      class = .ms_condition_classes("warning", "llm")
    )
    return(dplyr::bind_rows(lapply(records, .ms_llm_assess_one_record, config = config)))
  }

  validated <- tryCatch(
    .ms_llm_validate_batch_assessments(batch_result, records = records, config = config),
    error = function(e) e
  )

  if (inherits(validated, "error")) {
    cli::cli_warn(
      "LLM batch response was unusable for {length(records)} targets; falling back to per-target review: {conditionMessage(validated)}",
      class = .ms_condition_classes("warning", "llm")
    )
    return(dplyr::bind_rows(lapply(records, .ms_llm_assess_one_record, config = config)))
  }

  fallback_keys <- attr(validated, "llm_batch_fallback_keys") %||% character()
  if (length(fallback_keys) == 0) {
    return(validated)
  }

  records_by_key <- stats::setNames(records, vapply(records, `[[`, character(1), "group_name"))
  fallback_keys <- intersect(fallback_keys, names(records_by_key))
  if (length(fallback_keys) == 0) {
    return(validated)
  }

  # Surface the per-key fallback reasons (not just the keys) so a batch failure is
  # debuggable. Reason text is model-influenced, so escape glue/cli braces before
  # it reaches cli_warn's interpolation.
  fallback_reasons <- attr(validated, "llm_batch_fallback_reasons") %||% character()
  reason_bullets <- vapply(fallback_keys, function(k) {
    reason <- fallback_reasons[[k]] %||% "no usable assessment returned"
    if (is.na(reason) || !nzchar(reason)) reason <- "no usable assessment returned"
    paste0(k, ": ", reason)
  }, character(1))
  cli::cli_warn(c(
    "LLM batch response was unusable for {length(fallback_keys)} of {length(records)} targets; falling back to per-target review.",
    .ms_cli_bullets(reason_bullets, "*")
  ), class = .ms_condition_classes("warning", "llm"))

  valid_keys <- attr(validated, "llm_batch_valid_keys") %||% character()
  rows_by_key <- list()
  if (nrow(validated) > 0 && length(valid_keys) > 0) {
    for (i in seq_along(valid_keys)) {
      rows_by_key[[valid_keys[[i]]]] <- validated[i, , drop = FALSE]
    }
  }

  fallback_rows <- lapply(records_by_key[fallback_keys], .ms_llm_assess_one_record, config = config)
  rows_by_key[fallback_keys] <- fallback_rows
  rows_by_key <- rows_by_key[names(records_by_key)]
  rows_by_key <- rows_by_key[!vapply(rows_by_key, is.null, logical(1))]

  dplyr::bind_rows(rows_by_key)
}

.ms_has_usable_semantic_suggestions <- function(suggestions) {
  .ms_semantic_has_usable_suggestions(suggestions)
}

.ms_llm_abort_if_provider_wide_failure <- function(assessments,
                                                   config,
                                                   deterministic_suggestions = NULL) {
  assessments <- tibble::as_tibble(assessments)
  if (nrow(assessments) == 0 || !"llm_error" %in% names(assessments)) {
    return(FALSE)
  }

  has_error <- !is.na(assessments$llm_error) & nzchar(assessments$llm_error)
  has_decision <- "llm_decision" %in% names(assessments) &
    !is.na(assessments$llm_decision) & nzchar(assessments$llm_decision)
  if (!all(has_error) || any(has_decision)) {
    return(FALSE)
  }

  model_ref <- paste0(config$provider, "/", config$model)
  unique_errors <- unique(trimws(as.character(assessments$llm_error[has_error])))
  error_summary <- paste(unique_errors[nzchar(unique_errors)], collapse = " | ")

  has_deterministic <- .ms_has_usable_semantic_suggestions(
    deterministic_suggestions
  )
  warn_lines <- if (has_deterministic) {
    c(
      "All LLM assessments failed for {.code {model_ref}}; falling back to deterministic semantic suggestions only.",
      "i" = paste0(nrow(assessments), " target(s) returned only LLM errors, so metasalmon will keep the retrieved semantic suggestions and skip LLM review for this run.")
    )
  } else {
    c(
      "All LLM assessments failed for {.code {model_ref}}; returning the unchanged empty semantic shortlist.",
      "i" = paste0(nrow(assessments), " target(s) returned only LLM errors. Provider failure does not convert an empty retrieval result into a package error.")
    )
  }
  if (nzchar(error_summary)) {
    warn_lines <- c(warn_lines, "i" = .ms_cli_escape(error_summary))
  }
  cli::cli_warn(warn_lines, class = .ms_condition_classes("warning", "llm"))
  TRUE
}

.ms_assess_semantic_candidate_records <- function(suggestions,
                                                  config,
                                                  top_n,
                                                  context_chunk_pool,
                                                  search_fn,
                                                  sources,
                                                  max_per_role) {
  suggestions <- tibble::as_tibble(suggestions)
  if (nrow(suggestions) == 0) {
    return(list(
      suggestions = suggestions,
      assessments = .ms_empty_llm_assessments()
    ))
  }

  suggestions$.ms_group_key <- .ms_llm_group_key_df(suggestions)
  suggestions$.ms_row_order <- seq_len(nrow(suggestions))

  suggestion_groups <- split(suggestions, suggestions$.ms_group_key)
  suggestions$.ms_bundle_key <- .ms_llm_bundle_key_df(suggestions)
  bundle_groups <- split(suggestions, suggestions$.ms_bundle_key)
  records <- purrr::map(
    names(suggestion_groups),
    ~ {
      group <- suggestion_groups[[.x]]
      bundle_key <- .ms_llm_bundle_key_df(group[1, , drop = FALSE])[[1]]
      .ms_llm_prepare_record(
        group_name = .x,
        group = group,
        config = config,
        top_n = top_n,
        context_chunk_pool = context_chunk_pool,
        bundle_group = bundle_groups[[bundle_key]]
      )
    }
  )

  batch_size <- .ms_llm_batch_size(config)
  batch_ids <- ceiling(seq_along(records) / batch_size)
  assessment_rows <- lapply(split(records, batch_ids), .ms_llm_assess_record_batch, config = config)
  initial_assessments <- dplyr::bind_rows(assessment_rows)

  assessments_by_key <- split(initial_assessments, .ms_llm_group_key_df(initial_assessments))
  explored <- purrr::map(records, function(record) {
    assessment_row <- assessments_by_key[[record$group_name]]
    if (is.null(assessment_row)) {
      assessment_row <- .ms_llm_review_empty_assessment(
        record$group[1, , drop = FALSE],
        config,
        error = "Initial LLM assessment was missing for this target."
      )
    }
    explored_record <- .ms_llm_explore_record(
      record = record,
      assessment_row = assessment_row,
      config = config,
      search_fn = search_fn,
      sources = sources,
      max_per_role = max_per_role,
      top_n = top_n,
      context_chunk_pool = context_chunk_pool
    )
    .ms_llm_escalate_unresolved_rejection(assessment_row, explored_record)
  })

  final_records <- purrr::map(explored, "record")
  assessments <- dplyr::bind_rows(purrr::map(explored, "assessment"))
  suggestions <- .ms_semantic_merge_llm_assessments(
    dplyr::bind_rows(purrr::map(final_records, "group")),
    assessments = assessments,
    top_n = top_n
  )

  list(
    suggestions = suggestions,
    assessments = .ms_llm_normalize_assessment_rows(assessments)
  )
}

.ms_assess_semantic_suggestions_llm <- function(suggestions,
                                                provider = c("openai", "openrouter", "openai_compatible", "chapi"),
                                                model = NULL,
                                                api_key = NULL,
                                                base_url = NULL,
                                                reasoning_effort = NULL,
                                                top_n = 5L,
                                                context_files = NULL,
                                                context_text = NULL,
                                                timeout_seconds = 60,
                                                request_fn = NULL,
                                                search_fn,
                                                sources,
                                                max_per_role,
                                                targets = NULL,
                                                dict = NULL) {
  suggestions <- tibble::as_tibble(suggestions)
  deterministic_suggestions <- suggestions
  targets <- if (is.null(targets)) tibble::tibble() else tibble::as_tibble(targets)
  dict <- if (is.null(dict)) tibble::tibble() else tibble::as_tibble(dict)

  config <- .ms_llm_resolve_config(
    provider = provider,
    model = model,
    api_key = api_key,
    base_url = base_url,
    timeout_seconds = timeout_seconds,
    request_fn = request_fn,
    reasoning_effort = reasoning_effort
  )
  top_n <- .ms_llm_effective_top_n(config, top_n)
  context_chunk_pool <- .ms_collect_context_chunks(
    context_files = context_files,
    context_text = context_text
  )

  bundle_targets <- .ms_semantic_bundle_review_targets(targets, dict)
  bundle_target_keys <- if (nrow(bundle_targets) > 0L) {
    .ms_semantic_group_key_df(bundle_targets)
  } else {
    character()
  }
  suggestion_keys <- if (nrow(suggestions) > 0L) {
    .ms_semantic_group_key_df(suggestions)
  } else {
    character()
  }
  generic_suggestions <- suggestions[
    !suggestion_keys %in% bundle_target_keys,
    ,
    drop = FALSE
  ]
  bundle_suggestions <- suggestions[
    suggestion_keys %in% bundle_target_keys,
    ,
    drop = FALSE
  ]

  generic <- .ms_assess_semantic_candidate_records(
    suggestions = generic_suggestions,
    config = config,
    top_n = top_n,
    context_chunk_pool = context_chunk_pool,
    search_fn = search_fn,
    sources = sources,
    max_per_role = max_per_role
  )
  bundles <- .ms_assess_semantic_bundles(
    targets = bundle_targets,
    suggestions = bundle_suggestions,
    dict = dict,
    config = config,
    top_n = top_n,
    context_chunk_pool = context_chunk_pool,
    search_fn = search_fn,
    sources = sources,
    max_per_role = max_per_role
  )

  assessments <- .ms_llm_normalize_assessment_rows(
    dplyr::bind_rows(generic$assessments, bundles$assessments)
  )
  attr(assessments, "semantic_validator_findings") <- attr(
    bundles$assessments,
    "semantic_validator_findings",
    exact = TRUE
  )
  fallback_to_deterministic <- .ms_llm_abort_if_provider_wide_failure(
    assessments,
    config,
    deterministic_suggestions = deterministic_suggestions
  )
  if (isTRUE(fallback_to_deterministic)) {
    return(list(
      suggestions = deterministic_suggestions,
      assessments = assessments
    ))
  }

  list(
    suggestions = dplyr::bind_rows(generic$suggestions, bundles$suggestions),
    assessments = assessments
  )
}
