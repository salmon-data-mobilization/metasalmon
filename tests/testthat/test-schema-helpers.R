test_that("SDP schema loader falls back loudly to vendored schema", {
  old_options <- options(
    metasalmon.sdp_schema_source = "auto",
    metasalmon.sdp_schema_base_url = "http://127.0.0.1:9"
  )
  withr::defer(options(old_options))

  expect_warning(
    schema <- metasalmon:::.ms_load_sdp_schema(refresh = TRUE),
    "using vendored schemas"
  )

  expect_equal(schema$version, "sdp-0.3.3")
  # The contract is that the bundle agrees with itself, not that it matches a
  # constant compiled into metasalmon.
  expect_equal(schema$profile_uri, schema$rules$profile)
  expect_equal(schema$source, "vendored")
  expect_true(all(c(
    "dataset",
    "tables",
    "column_dictionary",
    "observation_structures",
    "observation_components"
  ) %in% names(schema$metadata_tables)))
  # sdp-0.3.0 removed the methods registry; a vendored "methods" schema would
  # mean the re-vendor was partial.
  expect_false("methods" %in% names(schema$metadata_tables))
})

test_that("vendored extension contracts match their writers", {
  old_options <- options(metasalmon.sdp_schema_source = "vendored")
  withr::defer(options(old_options))

  # sdp-0.3.0 removed the methods registry: the legacy column constant is
  # migration input only, no longer schema-driven, so there is no
  # schema-matches-writer check for it.
  expect_identical(
    metasalmon:::.ms_sdp_schema_field_names("observation_structures"),
    metasalmon:::.ms_sdp_observation_structures_columns
  )
  expect_identical(
    metasalmon:::.ms_sdp_schema_field_names("observation_components"),
    metasalmon:::.ms_sdp_observation_components_columns
  )
})

test_that("remote schema source and SDP profile identifier remain distinct", {
  old_options <- options(
    metasalmon.sdp_schema_url = NULL,
    metasalmon.sdp_schema_base_url = NULL
  )
  withr::defer(options(old_options))

  # The base URL is pinned to the spec release tag this package implements,
  # never `main`, because advancing the pin is part of implementing a new spec
  # version. Brett ruled on 2026-09-23 that the pin names a tag rather than a
  # commit (hub item B-198), and it names sdp-0.3.3 since hub item B-443. The
  # reasoning is beside the pin in R/schema-helpers.R.
  expect_identical(
    metasalmon:::.ms_default_sdp_schema_base_url(),
    "https://raw.githubusercontent.com/salmon-data-mobilization/smn-data-pkg/sdp-0.3.3"
  )
  expect_identical(
    metasalmon:::.ms_sdp_profile_url(),
    "https://salmon-data-mobilization.github.io/smn-data-pkg/profiles/salmon-data-package/v0.3/profile.json"
  )
})

test_that("Frictionless SDP schemas drive metadata column order", {
  old_options <- options(metasalmon.sdp_schema_source = "vendored")
  withr::defer(options(old_options))

  expect_equal(
    metasalmon:::.ms_dataset_meta_cols()[1:7],
    c("dataset_id", "title", "description", "creator", "contact_name", "contact_email", "license")
  )
  expect_true("property_iri" %in% metasalmon:::.ms_dictionary_cols())
})

test_that("SDP metadata resource descriptors come from the profile", {
  old_options <- options(metasalmon.sdp_schema_source = "vendored")
  withr::defer(options(old_options))

  resources <- metasalmon:::.ms_sdp_metadata_resource_entries(include_codes = TRUE)
  expect_equal(purrr::map_chr(resources, "name"), c(
    "sdp_dataset",
    "sdp_tables",
    "sdp_column_dictionary",
    "sdp_codes"
  ))
  expect_true(all(grepl("schema/frictionless/metadata/.+[.]schema[.]json$", purrr::map_chr(resources, "schema"))))
})

# A minimal in-memory bundle. Built by hand so these tests exercise the identity
# contract itself rather than whatever the vendored files happen to say, and so
# they are not blinded by helper-validation.R's suite-wide "vendored" pin.
fake_sdp_bundle <- function(profile_uri = "https://example.org/sdp/profile.json",
                            const_uri = profile_uri,
                            rules_profile = profile_uri,
                            profile_version = "sdp-9.9.9",
                            rules_version = "sdp-9.9.9") {
  vendored <- metasalmon:::.ms_load_vendored_sdp_schema()
  list(
    metadata_schemas = vendored$metadata_schemas,
    profile = list(
      "$id" = profile_uri,
      properties = list(profile = list(const = const_uri)),
      "sdp:version" = profile_version,
      "sdp:rules" = "https://example.org/sdp/rules.yaml"
    ),
    rules = list(profile = rules_profile, version = rules_version)
  )
}

test_that("SDP schema validation derives the profile identity from the bundle", {
  validated <- metasalmon:::.ms_validate_sdp_schema(fake_sdp_bundle())

  expect_identical(validated$profile_uri, "https://example.org/sdp/profile.json")
  expect_identical(validated$rules_uri, "https://example.org/sdp/rules.yaml")
  expect_identical(validated$version, "sdp-9.9.9")
})

test_that("SDP schema validation rejects an internally inconsistent bundle", {
  expect_error(
    metasalmon:::.ms_validate_sdp_schema(
      fake_sdp_bundle(const_uri = "https://example.org/other.json")
    ),
    "properties.profile.const"
  )
  expect_error(
    metasalmon:::.ms_validate_sdp_schema(
      fake_sdp_bundle(rules_profile = "https://example.org/other.json")
    ),
    "rules profile"
  )
  expect_error(
    metasalmon:::.ms_validate_sdp_schema(fake_sdp_bundle(rules_version = "sdp-0.0.1")),
    "sdp:version"
  )
  expect_error(
    metasalmon:::.ms_validate_sdp_schema(fake_sdp_bundle(profile_uri = "")),
    "profile [$]id is missing"
  )
})

test_that("the vendored SDP bundle is internally consistent and uses the current identifier", {
  old_options <- options(metasalmon.sdp_schema_source = "vendored")
  withr::defer(options(old_options))

  schema <- metasalmon:::.ms_load_sdp_schema(refresh = TRUE, quiet = TRUE)

  expect_identical(schema$profile_uri, schema$profile$properties$profile$const)
  expect_identical(schema$profile_uri, schema$rules$profile)
  expect_identical(schema$profile[["sdp:version"]], schema$rules$version)
  # Pins the value too, so a partial re-vendor is caught.
  expect_identical(
    schema$profile_uri,
    "https://salmon-data-mobilization.github.io/smn-data-pkg/profiles/salmon-data-package/v0.3/profile.json"
  )
})

# Give this network test its own timeout without changing the package loader's
# default, which is also used by ordinary callers. Capture the original fetch
# error before `.ms_load_sdp_schema()` turns it into a user-facing CLI error.
load_live_sdp_schema_for_test <- function(fetch = metasalmon:::.ms_fetch_remote_sdp_schema,
                                          timeout = 30) {
  force(fetch)
  fetch_error <- NULL
  testthat::local_mocked_bindings(
    .ms_fetch_remote_sdp_schema = function(base_url) {
      tryCatch(
        fetch(base_url, timeout = timeout),
        error = function(e) {
          fetch_error <<- e
          stop(e)
        }
      )
    },
    .package = "metasalmon"
  )

  schema <- tryCatch(
    metasalmon:::.ms_load_sdp_schema(source = "remote", refresh = TRUE, quiet = TRUE),
    error = function(e) e
  )
  if (inherits(schema, "error")) {
    # Only an httr2 transport failure with no HTTP response proves that the
    # live fetch could not complete. A 404 has a response and must stay red.
    # Retires if this live check uses a guaranteed local upstream fixture.
    if (inherits(fetch_error, "httr2_failure") && is.null(fetch_error$resp)) {
      testthat::skip(paste("Could not fetch the live SDP bundle:", conditionMessage(fetch_error)))
    }
    stop(schema)
  }
  schema
}

test_that("the live SDP check distinguishes transport failure from a missing path", {
  withr::defer(metasalmon:::.ms_load_sdp_schema(
    source = "vendored", refresh = TRUE, quiet = TRUE
  ))
  valid_bundle <- function(base_url, timeout) {
    expect_identical(timeout, 30)
    metasalmon:::.ms_load_vendored_sdp_schema()
  }
  expect_identical(load_live_sdp_schema_for_test(fetch = valid_bundle)$source, "remote")

  transport_failure <- function(...) {
    stop(structure(
      list(message = "simulated connection timeout", call = NULL),
      class = c("httr2_failure", "error", "condition")
    ))
  }
  expect_condition(
    load_live_sdp_schema_for_test(fetch = transport_failure),
    class = "skip",
    regexp = "connection timeout"
  )

  missing_path <- function(...) {
    httr2::resp_check_status(httr2::response(status_code = 404L))
  }
  expect_error(
    load_live_sdp_schema_for_test(fetch = missing_path),
    "Unable to load remote SDP Frictionless schema bundle"
  )
})

test_that("the live upstream SDP bundle loads", {
  # The gap that let the profile-identifier drift go unnoticed: nothing ever
  # exercised a successful remote fetch, because the whole suite pins
  # `sdp_schema_source = "vendored"`.
  skip_on_cran()
  skip_if_offline("raw.githubusercontent.com")

  old_options <- options(metasalmon.sdp_schema_source = "remote")
  withr::defer({
    options(old_options)
    metasalmon:::.ms_load_sdp_schema(source = "vendored", refresh = TRUE, quiet = TRUE)
  })

  schema <- load_live_sdp_schema_for_test()

  expect_identical(schema$source, "remote")
  expect_identical(schema$profile_uri, schema$rules$profile)
  expect_true(nzchar(schema$version))
})

test_that("the vendored SDP bundle matches its manifest, with no network", {
  # Hub item B-198. The pin in `.ms_sdp_schema_pinned_base_url()` and the
  # vendored bundle must hold the same bytes (the comment beside the pin says
  # why), and the byte-for-byte test below can check that only online, so a
  # re-vendor made offline, or checked by a suite that skips network tests,
  # would go unchecked. inst/extdata/sdp-bundle-manifest.json names the tag the
  # bundle was copied from and the SHA-256 of each file, and this test holds
  # the bundle, the manifest and the pin to one another offline:
  # - a partial re-vendor, or a later hand edit, fails that file's hash;
  # - a file the loader reads with no manifest entry fails the path set, so a
  #   resource added to the loader has to be vendored and hashed with it;
  # - a pin moved without a re-vendor, or a re-vendor without the pin, fails
  #   the tag.
  #
  # *Retires when:* inst/extdata stops vendoring a copy of an upstream spec
  # release, because the hashes are what make "a copy" checkable. The pin
  # clause alone retires sooner, if the loader stops fetching a remote bundle.
  manifest_path <- system.file("extdata", "sdp-bundle-manifest.json", package = "metasalmon")
  expect_true(nzchar(manifest_path) && file.exists(manifest_path))
  manifest <- jsonlite::read_json(manifest_path, simplifyVector = FALSE)

  # The same functions `.ms_fetch_remote_sdp_schema()` and
  # `.ms_load_vendored_sdp_schema()` read, so the list cannot drift from them.
  paths <- c(
    unname(metasalmon:::.ms_sdp_metadata_schema_paths()),
    metasalmon:::.ms_sdp_profile_path(),
    metasalmon:::.ms_sdp_rules_path()
  )
  expect_length(manifest$files, length(paths))
  expect_setequal(names(manifest$files), paths)
  for (path in paths) {
    vendored <- system.file("extdata", path, package = "metasalmon")
    if (!nzchar(vendored) || !file.exists(vendored)) {
      fail(paste("There is no vendored copy of", path))
      next
    }
    expect_identical(
      digest::digest(file = vendored, algo = "sha256", serialize = FALSE),
      manifest$files[[path]],
      label = paste("sha256 of the vendored", path)
    )
  }

  # The pin names the manifest's tag, in the repository the manifest names.
  expect_identical(
    metasalmon:::.ms_sdp_schema_pinned_base_url(),
    paste0(
      sub("^https://github[.]com/", "https://raw.githubusercontent.com/", manifest$source),
      "/", manifest$tag
    )
  )
  expect_match(manifest$commit, "^[0-9a-f]{40}$")
  # The bundle declares the version its tag names. The spec's release workflow
  # refuses a tag whose files say another version, and this is the value every
  # package metasalmon writes with a blank `spec_version` declares.
  expect_identical(metasalmon:::.ms_load_vendored_sdp_schema()$version, manifest$tag)
})

test_that("the pinned upstream ref serves the vendored SDP bundle byte for byte", {
  # Hub item B-198. `.ms_load_sdp_schema()` defaults to `source = "auto"`: it
  # loads the REMOTE bundle at the pinned ref first, and falls back to the
  # vendored copy only when that fetch fails. So an offline session gets the
  # vendored copy and every other session gets the pinned ref. If the two
  # differ, one package validates against a different schema depending on the
  # network. That had happened twice before this test existed. The
  # sdp.rules.yaml re-vendor for B-106 (2026-09-15) left the sdp-0.3.0 pin
  # serving the older rules. Then the Q-51 temporal pattern (re-vendored by
  # B-198) was served to every online session in its pre-ruling form by that
  # same tag. Re-vendoring and advancing the pin are one change, and this test
  # makes them one.
  #
  # FAILING-BEFORE, measured 2026-09-23 in two stages. Values are git blob ids,
  # checkable upstream with `git rev-parse <ref>:<path>`. On the unchanged tree
  # at the sdp-0.3.0 pin, one file differed: schema/sdp.rules.yaml (pinned
  # 608467c6, vendored 489d46a0 since B-106). With the dataset schema
  # re-vendored but the pin not yet moved, a second file differed too:
  # schema/frictionless/metadata/dataset.schema.json (pinned 9fe231f6, vendored
  # 0d0d2855). The second stage is the state the item warned could go green.
  # Measured again 2026-09-27, when the pin moved to the sdp-0.3.2 tag: with
  # either half done without the other, three files differed here (the dataset
  # schema, the v0.3 profile and sdp.rules.yaml). The manifest test above now
  # catches both halves offline. At the sdp-0.3.3 move (hub item B-443,
  # 2026-12-07), the bundle re-vendored with the pin unmoved failed four files
  # here, the tables schema as well, and five expectations in the manifest test.
  #
  # Every path the remote loader fetches is compared. The list comes from the
  # same functions `.ms_fetch_remote_sdp_schema()` reads, so a resource added
  # to the bundle is covered without editing this test.
  #
  # Both this test and the live-bundle test above (hub item B-132) use a
  # generous timeout of their own. The live-bundle test skips only a transport
  # failure with no HTTP response. This byte comparison also skips a 429 or
  # 5xx service response. A 404 fails in both tests, because it means the pin
  # names a ref or a path that does not exist. Any byte difference fails here.
  #
  # *Retires when:* the loader stops fetching a remote bundle, or stops falling
  # back to the vendored one. Either way there is no longer a second copy for
  # the first to disagree with.
  skip_on_cran()
  skip_if_offline("raw.githubusercontent.com")
  withr::local_options(
    metasalmon.sdp_schema_url = NULL,
    metasalmon.sdp_schema_base_url = NULL
  )

  base_url <- metasalmon:::.ms_default_sdp_schema_base_url()
  paths <- c(
    unname(metasalmon:::.ms_sdp_metadata_schema_paths()),
    metasalmon:::.ms_sdp_profile_path(),
    metasalmon:::.ms_sdp_rules_path()
  )
  sha256 <- function(bytes) digest::digest(bytes, algo = "sha256", serialize = FALSE)

  for (path in paths) {
    request <- httr2::request(paste0(base_url, "/", path))
    request <- httr2::req_timeout(request, 30)
    request <- httr2::req_user_agent(request, "metasalmon tests")
    request <- httr2::req_error(request, is_error = function(resp) FALSE)
    response <- tryCatch(httr2::req_perform(request), httr2_failure = function(e) e)
    if (inherits(response, "httr2_failure")) {
      skip(paste0("Could not fetch ", path, ": ", conditionMessage(response)))
    }
    status <- httr2::resp_status(response)
    if (status == 429L || status >= 500L) {
      skip(sprintf("raw.githubusercontent.com answered %d for %s", status, path))
    }
    if (!identical(status, 200L)) {
      fail(sprintf(
        "The pinned ref answered HTTP %d for %s. A 404 means the pin names a ref or a path that does not exist.",
        status, path
      ))
      next
    }

    vendored <- system.file("extdata", path, package = "metasalmon")
    expect_true(file.exists(vendored), label = paste("vendored copy of", path))
    expect_identical(
      sha256(httr2::resp_body_raw(response)),
      sha256(readBin(vendored, "raw", n = file.size(vendored))),
      label = paste("sha256 of", path, "at the pinned ref")
    )
  }
})

test_that("a bundle with no usable version is rejected", {
  # `identical(NULL, NULL)` is TRUE, so two absent versions agreed and the
  # bundle was accepted with no version at all — writers then emit an invalid
  # sdp.specVersion instead of falling back to the vendored bundle.
  bundle <- fake_sdp_bundle()
  bundle$profile[["sdp:version"]] <- NULL
  bundle$rules$version <- NULL
  expect_error(
    metasalmon:::.ms_validate_sdp_schema(bundle),
    "single non-empty string"
  )

  blank <- fake_sdp_bundle(profile_version = "", rules_version = "")
  expect_error(metasalmon:::.ms_validate_sdp_schema(blank), "single non-empty string")

  missing_one <- fake_sdp_bundle()
  missing_one$rules$version <- NULL
  expect_error(metasalmon:::.ms_validate_sdp_schema(missing_one), "single non-empty string")

  # A well-formed bundle is unaffected.
  expect_identical(metasalmon:::.ms_validate_sdp_schema(fake_sdp_bundle())$version, "sdp-9.9.9")
})

test_that("an unusable sdp:rules value is rejected", {
  # It is written straight into datapackage.json$sdp$rules, so a blank,
  # whitespace-only, or non-scalar value must reject the bundle rather than be
  # emitted. Absent is fine — that falls back to the vendored constant.
  for (bad in list("", "   ", list("a", "b"))) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["sdp:rules"]] <- bad
    expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "sdp:rules")
  }

  absent <- fake_sdp_bundle()
  absent$profile[["sdp:rules"]] <- NULL
  expect_identical(
    metasalmon:::.ms_validate_sdp_schema(absent)$rules_uri,
    metasalmon:::.ms_sdp_public_rules_url()
  )
})

test_that("whitespace-only profile identifiers are rejected", {
  # All three identifiers agree with each other, so every consistency check
  # passes and the blank would be emitted as the datapackage.json profile URI
  # rather than falling back to the vendored bundle.
  bundle <- fake_sdp_bundle()
  bundle$profile[["$id"]] <- "   "
  bundle$profile$properties$profile$const <- "   "
  bundle$rules$profile <- "   "

  expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "profile \\$id")
})

test_that("padded schema identifiers are normalised, not emitted", {
  # Consistent padding passed every consistency check -- the values were only
  # trimmed to test emptiness, then compared and stored raw, so
  # `" https://example.org/profile "` reached datapackage.json with its spaces.
  bundle <- fake_sdp_bundle()
  bundle$profile[["$id"]] <- "  https://example.org/profile  "
  bundle$profile$properties$profile$const <- " https://example.org/profile"
  bundle$rules$profile <- "https://example.org/profile "
  bundle$profile[["sdp:version"]] <- " sdp-9.9.9 "
  bundle$rules$version <- "sdp-9.9.9  "
  bundle$profile[["sdp:rules"]] <- "  https://example.org/rules  "

  validated <- metasalmon:::.ms_validate_sdp_schema(bundle)

  expect_identical(validated$profile_uri, "https://example.org/profile")
  expect_identical(validated$version, "sdp-9.9.9")
  expect_identical(validated$rules_uri, "https://example.org/rules")

  # Differently-padded identifiers still denote the same URI and must agree,
  # while a genuinely different one must not.
  mismatch <- fake_sdp_bundle()
  mismatch$rules$profile <- "https://example.org/other"
  expect_error(metasalmon:::.ms_validate_sdp_schema(mismatch), "rules profile")
})

test_that("non-URI schema identifiers are rejected", {
  # Cardinality and blankness were not enough: these are written verbatim into
  # datapackage.json, where Frictionless expects a dereferenceable profile URL.
  for (bad in c("not a URI", "example.org/profile", "https://", "://x", "1https://x")) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["$id"]] <- bad
    bundle$profile$properties$profile$const <- bad
    bundle$rules$profile <- bad
    expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "profile \\$id", info = bad)
  }

  rules_bad <- fake_sdp_bundle()
  rules_bad$profile[["sdp:rules"]] <- "not a URI"
  expect_error(metasalmon:::.ms_validate_sdp_schema(rules_bad), "sdp:rules")

  # A non-http scheme is a legitimate offline arrangement and must be accepted.
  offline <- fake_sdp_bundle()
  offline$profile[["sdp:rules"]] <- "file:///opt/sdp/sdp.rules.yaml"
  expect_identical(
    metasalmon:::.ms_validate_sdp_schema(offline)$rules_uri,
    "file:///opt/sdp/sdp.rules.yaml"
  )
})

test_that("schema URIs need an authority, not just a scheme separator", {
  # `://` followed by anything accepted host-less values that would still be
  # emitted as the profile URI.
  for (bad in c("https:///profile.json", "https://?query", "https://#fragment")) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["$id"]] <- bad
    bundle$profile$properties$profile$const <- bad
    bundle$rules$profile <- bad
    expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "profile \\$id", info = bad)
  }

  # `file://` legitimately has an empty authority and must still be accepted.
  offline <- fake_sdp_bundle()
  offline$profile[["sdp:rules"]] <- "file:///opt/sdp/sdp.rules.yaml"
  expect_identical(
    metasalmon:::.ms_validate_sdp_schema(offline)$rules_uri,
    "file:///opt/sdp/sdp.rules.yaml"
  )
})

test_that("schema URI authorities must carry a host", {
  # A non-empty authority is not the same claim as a host: `user@` and `:` are
  # both non-empty and hostless, and would be emitted as the profile URI.
  bad <- c("https://user@/profile.json", "https://:/profile.json",
           "https://:8080/x", "https://%zz/x")
  for (value in bad) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["$id"]] <- value
    bundle$profile$properties$profile$const <- value
    bundle$rules$profile <- value
    expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "profile \\$id", info = value)
  }

  # Ordinary and unusual-but-valid authorities still pass.
  good <- c("https://example.org/x", "https://example.org:8080/x",
            "https://user:pass@example.org/x", "https://[::1]:8080/x",
            "https://ex%20ample.org/x", "file:///opt/sdp/rules.yaml",
            # `@` after the authority is path, not userinfo -- host is "a".
            "https://a/b@c/x")
  for (value in good) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["sdp:rules"]] <- value
    expect_identical(metasalmon:::.ms_validate_sdp_schema(bundle)$rules_uri, value, info = value)
  }
})

test_that("per-resource schema URLs are derived from the bundle", {
  # The last hardcoded contract value: unlike the profile and rules URIs, this
  # one was composed from a constant, carrying the drift risk that broke remote
  # schema loading before 0.2.0 (#35/#62).
  vendored <- metasalmon:::.ms_load_sdp_schema(quiet = TRUE)
  declared <- NULL
  for (resource in vendored$profile[["sdp:metadataResources"]]) {
    if (identical(resource$name, "sdp_observation_structures")) {
      declared <- resource$schema
    }
  }
  skip_if(is.null(declared), "vendored bundle has no sdp_observation_structures resource")

  expect_identical(
    metasalmon:::.ms_sdp_metadata_resource_schema(
      "sdp_observation_structures",
      "observation_structures.schema.json"
    ),
    declared
  )
  # A name the bundle does not declare falls back to the vendored base rather
  # than erroring — a bundle predating the v0.2 extension resources is valid.
  expect_identical(
    metasalmon:::.ms_sdp_metadata_resource_schema("sdp_not_a_resource", "x.schema.json"),
    paste0(metasalmon:::.ms_sdp_public_schema_base(), "/x.schema.json")
  )
})

test_that("a metadata resource with an unusable schema rejects the bundle", {
  # Falling back for this case would emit a descriptor mixing the loaded
  # bundle's profile identity with the vendored bundle's schema URLs. Rejecting
  # makes `auto` fall back to the vendored bundle whole.
  for (bad in list("", "   ", "not a URI", "https:///x", NULL, list("a", "b"))) {
    bundle <- fake_sdp_bundle()
    bundle$profile[["sdp:metadataResources"]] <- list(
      list(name = "sdp_dataset", schema = bad)
    )
    expect_error(metasalmon:::.ms_validate_sdp_schema(bundle), "sdp_dataset|schema URI")
  }

  unnamed <- fake_sdp_bundle()
  unnamed$profile[["sdp:metadataResources"]] <- list(list(schema = "https://example.org/x.json"))
  expect_error(metasalmon:::.ms_validate_sdp_schema(unnamed), "needs a name")

  ok <- fake_sdp_bundle()
  ok$profile[["sdp:metadataResources"]] <- list(
    list(name = "sdp_dataset", schema = "https://example.org/dataset.schema.json")
  )
  expect_silent(metasalmon:::.ms_validate_sdp_schema(ok))
})

test_that("SDP versions that differ only in the patch number name one profile", {
  same <- metasalmon:::.ms_sdp_same_minor_version

  expect_true(same("sdp-0.3.0", "sdp-0.3.2"))
  expect_true(same("sdp-0.3.10", "sdp-0.3.2"))
  expect_true(same("sdp-0.3.2", "sdp-0.3.2"))

  # A minor or major difference is a different profile, and minor 30 is not 3.
  expect_false(same("sdp-0.2.0", "sdp-0.3.2"))
  expect_false(same("sdp-1.3.2", "sdp-0.3.2"))
  expect_false(same("sdp-0.30.0", "sdp-0.3.0"))
  # Leading zeros do not make a different number.
  expect_true(same("sdp-0.03.0", "sdp-0.3.2"))
  # Components beyond R's integer range are compared as digits, without the
  # NA that integer coercion would make of both, and without a warning.
  expect_no_warning(
    expect_false(same("sdp-2147483648.3.0", "sdp-2147483649.3.2"))
  )
  expect_no_warning(
    expect_true(same("sdp-2147483648.3.0", "sdp-2147483648.3.2"))
  )

  # Anything that is not sdp-<major>.<minor>.<patch> counts as a real difference.
  expect_false(same("0.3.0", "sdp-0.3.2"))
  expect_false(same("sdp-0.3", "sdp-0.3.2"))
  expect_false(same("sdp-0.3.0-rc1", "sdp-0.3.2"))
  expect_false(same(NA_character_, "sdp-0.3.2"))
  expect_false(same(c("sdp-0.3.0", "sdp-0.3.1"), "sdp-0.3.2"))
})
