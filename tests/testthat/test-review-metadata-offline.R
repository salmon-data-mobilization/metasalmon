# `review_metadata()` documents that it never contacts a network, and the four
# `set_sdp_*()` setters whose calls it prints are local edits with no reason to.
# Until hub item B-175 both were false on a fresh session under the shipped
# default options: all five read the SDP schema through `.ms_load_sdp_schema()`,
# whose default "auto" source fetches eight documents from the pinned remote
# before it falls back to the bundled copy. Measured 2026-09-23: eight requests
# to raw.githubusercontent.com from each of the five, called cold (the item's
# 2026-09-15 measurement had found the same eight for two of them).
#
# THE SUITE PIN IS UNDONE HERE, ON PURPOSE. `helper-validation.R` sets
# `metasalmon.sdp_schema_source = "vendored"` for the whole run, and
# `pkgload::load_all()` sources that helper too, which is why neither the suite
# nor a dev console could see the defect. `local_shipped_schema_defaults()`
# clears the option, empties every schema cache slot so each call is cold, and
# restores both afterwards.
#
# EVERY SENTINEL HERE COUNTS; NONE OF THEM THROWS. `.ms_load_sdp_schema()` wraps
# the remote fetch in `tryCatch(error = )` and falls back to the bundled copy,
# so a sentinel that signals an error is swallowed and the call returns
# normally whether or not the network was reached. Measured: a `stop()`ing mock
# was reached and the scan still returned every row. So each sentinel records
# its firing outside the call, and the positive controls at the end of the first
# test show the trap and show each instrument hearing, because silence from an
# instrument means nothing until it has been shown to hear.
#
# TWO LAYERS, because the first guards only today's code path.
#   1. A counter on `.ms_fetch_remote_sdp_schema()`, the package's own fetch.
#      Deterministic and free, and blind to a request that goes another way.
#   2. A local socket named as every HTTP(S) proxy, on which nothing is ever
#      read. libcurl sends each request to the proxy its environment names, and
#      base R's url() and download.file() read the same variables: measured
#      2026-09-23 under R 4.3.3, httr2 (https and http), curl, httr, url() and
#      download.file() (libcurl and default method) all reached the listener,
#      and a no-op did not. So a move to another HTTP client, or a new network
#      read elsewhere on this path, still lands here. It does NOT see a raw
#      socketConnection() or a DNS lookup -- measured the same day, both went
#      straight past it -- and a client given an explicit proxy would bypass it
#      too: this is not a block on the socket API, which R does not expose to a
#      test. `serverSocket()` takes no bind address, so the listener is on every
#      interface for the length of one test.
#
# THE PROMISE IS SCOPED TO THE DEFAULT OPTIONS, and the third test pins the
# other side of that line. When the schema options select a different schema,
# the scan and the setters read that one, as the writers do, because it is the
# field contract the package was written to (Codex review of #145): from the
# session cache when a writer has resolved it, at no cost, and otherwise by
# asking the loader for it rather than silently reading the bundle instead.
#
# Retires when: never, while `review_metadata()` documents that it does not
# contact a network. An offline promise with no test that fails when the
# network is reached is a comment, not a contract.

offline_fixture_package <- function(env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), "offline-demo")
  # Built under an explicit vendored pin: `create_sdp()` has no offline
  # contract and is not what is under test, so it must not depend on the suite
  # helper having run.
  withr::with_options(
    list(metasalmon.sdp_schema_source = "vendored"),
    suppressMessages(create_sdp(
      list(spawners = data.frame(
        stream_name = c("Bear Creek", "Elk River"),
        spawner_count = c(120L, 340L),
        stringsAsFactors = FALSE
      )),
      path = path,
      dataset_id = "demo-1",
      seed_semantics = FALSE,
      check_updates = FALSE,
      overwrite = TRUE
    ))
  )
}

clear_schema_caches <- function() {
  rm(list = ls(.ms_schema_env, all.names = TRUE), envir = .ms_schema_env)
}

# The options a user gets, on a cold cache, for the rest of the calling test.
local_shipped_schema_defaults <- function(env = parent.frame()) {
  saved <- as.list(.ms_schema_env, all.names = TRUE)
  withr::defer(
    {
      clear_schema_caches()
      list2env(saved, envir = .ms_schema_env)
    },
    envir = env
  )
  clear_schema_caches()
  withr::local_options(
    list(
      metasalmon.sdp_schema_source = NULL,
      metasalmon.sdp_schema_base_url = NULL,
      metasalmon.sdp_schema_url = NULL
    ),
    .local_envir = env
  )
  invisible()
}

# `local_proxy_listener()` is in helper-offline.R: the test of the shipped term
# list (hub item B-461) listens the same way.

test_that("review_metadata() and the four setters make no network request", {
  pkg <- offline_fixture_package()
  real_fetch <- .ms_fetch_remote_sdp_schema

  local_shipped_schema_defaults()
  expect_identical(getOption("metasalmon.sdp_schema_source", "auto"), "auto")

  fetches <- 0L
  local_mocked_bindings(.ms_fetch_remote_sdp_schema = function(...) {
    fetches <<- fetches + 1L
    stop("B-175 sentinel: the remote SDP schema was fetched")
  })
  connections <- local_proxy_listener()

  # Each called first in a cold session, because a warm cache hides a fetch:
  # whichever call ran first would pay for the rest.
  calls <- list(
    # Printing is part of the call at a console, so it is part of the promise.
    review_metadata = function() print(review_metadata(pkg)),
    set_sdp_dataset = function() {
      set_sdp_dataset(pkg, creator = "Offline Guard", quiet = TRUE)
    },
    set_sdp_table = function() {
      set_sdp_table(pkg, "spawners", table_label = "Spawners", quiet = TRUE)
    },
    set_sdp_column = function() {
      set_sdp_column(
        pkg, "spawner_count",
        table = "spawners", column_description = "Spawners counted.", quiet = TRUE
      )
    },
    set_sdp_code = function() {
      set_sdp_code(
        pkg, "stream_name", "Bear Creek",
        table = "spawners", code_label = "Bear Creek", quiet = TRUE
      )
    }
  )
  fetched <- integer()
  connected <- integer()
  for (name in names(calls)) {
    clear_schema_caches()
    fetches <- 0L
    output <- utils::capture.output(calls[[name]]())
    fetched[[name]] <- fetches
    connected[[name]] <- connections()
  }
  none <- stats::setNames(integer(length(calls)), names(calls))
  expect_identical(fetched, none)
  expect_identical(connected, none)

  # The silence is from calls that did their work, not from calls that failed.
  meta <- function(file_name) {
    readr::read_csv(
      file.path(pkg, "metadata", file_name),
      col_types = readr::cols(.default = readr::col_character()),
      na = ""
    )
  }
  expect_identical(meta("dataset.csv")$creator, "Offline Guard")
  expect_identical(meta("tables.csv")$table_label, "Spawners")
  dictionary <- meta("column_dictionary.csv")
  expect_identical(
    dictionary$column_description[dictionary$column_name == "spawner_count"],
    "Spawners counted."
  )
  codes <- meta("codes.csv")
  expect_identical(codes$code_label[codes$code_value == "Bear Creek"], "Bear Creek")

  # POSITIVE CONTROL, LAYER 1, and the trap it exists for: the loader on the
  # default source reaches the fetch, and the stop() inside the sentinel goes
  # nowhere -- the loader hands back the bundled copy as if nothing happened.
  clear_schema_caches()
  fetches <- 0L
  schema <- .ms_load_sdp_schema(quiet = TRUE)
  expect_identical(fetches, 1L)
  expect_identical(schema$source, "vendored")

  # POSITIVE CONTROL, LAYER 2: the package's real fetch reaches the listener.
  # Nothing answers there, so it fails once the short timeout passes -- after
  # connecting, which is the thing counted.
  try(real_fetch(.ms_default_sdp_schema_base_url(), timeout = 0.25), silent = TRUE)
  expect_gte(connections(), 1L)
})

test_that("review_metadata() judges an smn or gcdfo term without a network request", {
  # Hub item B-461: the scan now says whether an smn or gcdfo IRI names a term.
  # It asks the list that ships with the package. The other way to know, the
  # published vocabulary at w3id.org, would break the promise this file pins.
  pkg <- offline_fixture_package()
  invented <- "https://w3id.org/smn/SpawnerAbundance"
  set_sdp_column(pkg, "spawner_count", table = "spawners", term_iri = invented, quiet = TRUE)
  set_sdp_column(
    pkg, "spawner_count", table = "spawners",
    entity_iri = "https://w3id.org/smn/Population", quiet = TRUE
  )
  real_fetch <- .ms_fetch_remote_sdp_schema

  local_shipped_schema_defaults()
  fetches <- 0L
  local_mocked_bindings(
    .ms_fetch_remote_sdp_schema = function(...) {
      fetches <<- fetches + 1L
      stop("B-175 sentinel: the remote SDP schema was fetched")
    },
    # The reader of the published vocabulary, which validation uses for the
    # rules of hub item B-48 and which this scan must not reach.
    .ms_vocabulary_graph = function(vocabulary) {
      fetches <<- fetches + 1L
      stop("B-461 sentinel: the published vocabulary was read")
    }
  )
  connections <- local_proxy_listener()

  # A cold read of the list, as in a new session.
  saved <- as.list(.ms_shared_term_list_cache, all.names = TRUE)
  withr::defer(list2env(saved, envir = .ms_shared_term_list_cache))
  rm(list = ls(.ms_shared_term_list_cache, all.names = TRUE), envir = .ms_shared_term_list_cache)

  output <- utils::capture.output(review <- print(review_metadata(pkg)))
  expect_identical(fetches, 0L)
  expect_identical(connections(), 0L)

  # The silence is from a scan that judged both terms: the invented one is
  # listed, and the real one is not.
  hit <- review[review$field %in% c("term_iri", "entity_iri") & review$reason == "unlisted", , drop = FALSE]
  expect_identical(paste(hit$column_name, hit$field, hit$current_value), paste("spawner_count term_iri", invented))
  expect_true(exists("index", envir = .ms_shared_term_list_cache, inherits = FALSE))

  # POSITIVE CONTROL: the listener hears a request that is made.
  try(real_fetch(.ms_default_sdp_schema_base_url(), timeout = 0.25), silent = TRUE)
  expect_gte(connections(), 1L)
})

test_that("the offline read leaves the session's own schema cache alone", {
  pkg <- offline_fixture_package()
  local_shipped_schema_defaults()

  # Stand in for the bundle a session has already resolved on the default
  # source, which is what a `create_sdp()` earlier in the same script leaves.
  resolved <- .ms_load_vendored_sdp_schema()
  resolved$source <- "remote"
  key <- paste("auto", .ms_default_sdp_schema_base_url(), sep = "|")
  .ms_schema_env$schema <- resolved
  .ms_schema_env$cache_key <- key

  utils::capture.output(print(review_metadata(pkg)))
  set_sdp_dataset(pkg, creator = "Cache Guard", quiet = TRUE)

  # Reading the bundle through `.ms_load_sdp_schema(source = "vendored")` would
  # also be offline, and would evict this: the next writer, reader or validator
  # call would then fetch all eight documents again, and the next package the
  # script writes could carry a different profile identity from the last.
  expect_identical(.ms_schema_env$cache_key, key)
  expect_identical(.ms_schema_env$schema, resolved)
})

test_that("a schema the options select is the one the scan and the setters read", {
  pkg <- offline_fixture_package()
  local_shipped_schema_defaults()

  # A valid bundle adding one required dataset.csv field, selected by a base URL
  # option and already resolved this session: the state a `create_sdp()` under
  # these options leaves. The writers read it, so reading the bundled copy here
  # instead omitted its requirement and refused its field (Codex review of #145).
  base_url <- "https://example.invalid/smn-data-pkg/sdp-9.9.9"
  withr::local_options(list(metasalmon.sdp_schema_base_url = base_url))
  bundled <- .ms_load_vendored_sdp_schema()
  schemas <- bundled$metadata_schemas
  schemas$dataset$fields <- c(schemas$dataset$fields, list(list(
    name = "funding_source",
    type = "string",
    description = "Who funded the work.",
    constraints = list(required = TRUE)
  )))
  selected <- .ms_validate_sdp_schema(list(
    metadata_schemas = schemas, profile = bundled$profile, rules = bundled$rules
  ))
  selected$source <- "remote"
  key <- paste("auto", base_url, sep = "|")
  .ms_schema_env$schema <- selected
  .ms_schema_env$cache_key <- key

  fetches <- 0L
  local_mocked_bindings(.ms_fetch_remote_sdp_schema = function(...) {
    fetches <<- fetches + 1L
    stop("B-175 sentinel: the remote SDP schema was fetched")
  })
  connections <- local_proxy_listener()

  review <- review_metadata(pkg)
  expect_true(any(review$file == "dataset.csv" & review$field == "funding_source"))
  set_sdp_dataset(pkg, funding_source = "A funder", quiet = TRUE)
  expect_false(any(review_metadata(pkg)$field == "funding_source"))
  # The validator's blank-required check reads the same parse.
  expect_true("funding_source" %in% .ms_schema_required_metadata_fields("dataset.csv"))

  # Honouring a schema the session has already resolved costs nothing, and
  # leaves it where the writers will look for it next.
  expect_identical(fetches, 0L)
  expect_identical(connections(), 0L)
  expect_identical(.ms_schema_env$cache_key, key)

  # Not yet resolved, the selected schema is asked for, as a writer would ask
  # for it, rather than silently replaced by the bundled copy: selecting a
  # published schema is the opt-in to reading it, and the default options are
  # the ones promised to stay offline.
  clear_schema_caches()
  utils::capture.output(review_metadata(pkg))
  expect_identical(fetches, 1L)
})

test_that("the default options are told apart by what they resolve to", {
  pinned <- .ms_sdp_schema_pinned_base_url()
  cases <- list(
    list(expected = TRUE),
    list(expected = TRUE, metasalmon.sdp_schema_source = "auto"),
    list(expected = TRUE, metasalmon.sdp_schema_base_url = pinned),
    list(expected = TRUE, metasalmon.sdp_schema_url = ""),
    list(expected = FALSE, metasalmon.sdp_schema_source = "vendored"),
    list(expected = FALSE, metasalmon.sdp_schema_source = "remote"),
    list(expected = FALSE, metasalmon.sdp_schema_base_url = "https://example.invalid/x"),
    list(
      expected = FALSE,
      metasalmon.sdp_schema_url = "https://example.invalid/x/schema/sdp.schema.yaml"
    )
  )
  for (case in cases) {
    settings <- list(
      metasalmon.sdp_schema_source = NULL,
      metasalmon.sdp_schema_base_url = NULL,
      metasalmon.sdp_schema_url = NULL
    )
    set <- setdiff(names(case), "expected")
    settings[set] <- case[set]
    withr::with_options(settings, expect_identical(
      .ms_sdp_schema_options_are_default(), case$expected,
      info = paste(set, collapse = ", ")
    ))
  }
})
