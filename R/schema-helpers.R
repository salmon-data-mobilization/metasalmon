.ms_schema_env <- new.env(parent = emptyenv())

# The SDP profile identity is DERIVED from the loaded schema bundle, never
# asserted against a constant here: metasalmon must be able to follow an
# upstream identifier change rather than fail on it. The constants below are
# only the fallback for a bundle that omits the values, and they must agree
# with the vendored files under inst/extdata.
.ms_sdp_profile_url <- function() {
  "https://salmon-data-mobilization.github.io/smn-data-pkg/profiles/salmon-data-package/v0.3/profile.json"
}

# Fallback only, for a bundle that predates the v0.2 extension resources.
# `.ms_sdp_metadata_resource_schema()` is what callers use.
.ms_sdp_public_schema_base <- function() {
  "https://salmon-data-mobilization.github.io/smn-data-pkg/schema/frictionless/metadata"
}

# The schema URL for one metadata resource, taken from the loaded bundle's
# `sdp:metadataResources` entry of that name. Deriving it means every URI in a
# written `datapackage.json` -- profile, rules, and now per-resource schemas --
# comes from one validated bundle, closing the last hardcoded contract value.
#
# The fallback is not dead code: a bundle published before the v0.2 extension
# resources existed has no `observation_structures` entry, and composing the
# vendored base with the caller's filename is the same URL that shipped before
# this was derived.
#
# It is reserved for a genuinely absent entry. An entry that exists but declares
# an unusable schema is rejected by `.ms_validate_sdp_schema()` before any
# bundle reaches here, so falling back on it -- which would emit a descriptor
# mixing this bundle's profile identity with the vendored schema URLs -- is not
# reachable.
.ms_sdp_metadata_resource_schema <- function(name, fallback_file) {
  schema <- .ms_load_sdp_schema(quiet = TRUE)
  for (resource in schema$profile[["sdp:metadataResources"]] %||% list()) {
    if (identical(.ms_sdp_schema_identifier(resource$name), name)) {
      return(.ms_sdp_schema_uri(resource$schema))
    }
  }
  paste0(.ms_sdp_public_schema_base(), "/", fallback_file)
}

.ms_sdp_public_rules_url <- function() {
  "https://salmon-data-mobilization.github.io/smn-data-pkg/schema/sdp.rules.yaml"
}

# Accessors for the derived identity. Prefer `schema$profile_uri` /
# `schema$rules_uri`, which `.ms_validate_sdp_schema()` attaches after checking
# that the bundle agrees with itself.
.ms_sdp_profile_uri <- function(schema = .ms_load_sdp_schema(quiet = TRUE)) {
  schema$profile[["$id"]] %||% .ms_sdp_profile_url()
}

.ms_sdp_rules_uri <- function(schema = .ms_load_sdp_schema(quiet = TRUE)) {
  schema$profile[["sdp:rules"]] %||% .ms_sdp_public_rules_url()
}

.ms_sdp_metadata_schema_paths <- function() {
  c(
    dataset = "schema/frictionless/metadata/dataset.schema.json",
    tables = "schema/frictionless/metadata/tables.schema.json",
    column_dictionary = "schema/frictionless/metadata/column_dictionary.schema.json",
    codes = "schema/frictionless/metadata/codes.schema.json",
    observation_structures =
      "schema/frictionless/metadata/observation_structures.schema.json",
    observation_components =
      "schema/frictionless/metadata/observation_components.schema.json"
  )
}

.ms_sdp_profile_path <- function() {
  "profiles/salmon-data-package/v0.3/profile.json"
}

.ms_sdp_rules_path <- function() {
  "schema/sdp.rules.yaml"
}

# Deliberately NOT pinned to `source = "vendored"`. Pinning made
# `dataset.csv$spec_version` and `datapackage.json$sdp$specVersion` read
# different bundles, so one package could carry two disagreeing versions.
# `.ms_load_sdp_schema()` caches per session, so both now resolve identically.
.ms_sdp_profile_version <- function() {
  .ms_load_sdp_schema(quiet = TRUE)$version
}

# TRUE when two SDP version labels differ at most in the patch number, e.g.
# `sdp-0.3.2` and `sdp-0.3.3`: a patch release keeps the profile path, so both
# name the same profile. Anything that is not `sdp-<major>.<minor>.<patch>` is
# FALSE, so an unrecognised label is treated as a real difference.
.ms_sdp_same_minor_version <- function(a, b) {
  pattern <- "^sdp-([0-9]+)[.]([0-9]+)[.]([0-9]+)$"
  if (!is.character(a) || !is.character(b) || length(a) != 1L || length(b) != 1L ||
      is.na(a) || is.na(b) || !grepl(pattern, a) || !grepl(pattern, b)) {
    return(FALSE)
  }
  # Compare digit strings with leading zeros dropped, not integers: a component
  # beyond R's integer range would coerce to NA, and two different NAs match.
  minor <- function(x) {
    parts <- regmatches(x, regexec(pattern, x))[[1]][2:3]
    sub("^0+([0-9])", "\\1", parts)
  }
  identical(minor(a), minor(b))
}

.ms_default_sdp_schema_base_url <- function() {
  legacy_url <- getOption("metasalmon.sdp_schema_url", NULL)
  if (!is.null(legacy_url) && nzchar(legacy_url)) {
    return(sub("/schema/sdp[.]schema[.]yaml$", "", legacy_url))
  }

  getOption("metasalmon.sdp_schema_base_url", .ms_sdp_schema_pinned_base_url())
}

# Pinned to the spec release tag this package implements, never `main`:
# tracking main meant every upstream spec release broke networked loads
# (sdp-0.3.0 deleted methods.schema.json and the remote fetch 404ed).
# Advancing the pin is part of implementing a new spec version, and so is
# re-vendoring inst/extdata from the same tag in the same change. The two must
# hold the same bytes: `source = "auto"` loads this ref first and the vendored
# bundle only when that fetch fails, and `.ms_sdp_schema_options_are_default()`
# lets an offline caller read the vendored bundle in its place.
# inst/extdata/sdp-bundle-manifest.json names the tag and each vendored file's
# SHA-256. test-schema-helpers.R fails offline when a vendored file or this tag
# disagrees with it, and online when the tag serves different bytes.
#
# sdp-0.3.2 was the first release carrying Brett's Q-51 ruling, which admits an
# ISO 8601 instant in temporal_start and temporal_end. Brett ruled on
# 2026-09-23 that the pin names a tag rather than a commit (hub item B-198).
# sdp-0.3.3 (hub item B-443) changes only its own version strings and prose no
# validator reads: the tables.csv method_iri description. The pin is not a
# workaround, so it has no retirement condition. It advances, with the vendored
# bundle and the manifest, when this package implements a later spec release.
.ms_sdp_schema_pinned_base_url <- function() {
  "https://raw.githubusercontent.com/salmon-data-mobilization/smn-data-pkg/sdp-0.3.3"
}

.ms_load_sdp_schema <- function(source = getOption("metasalmon.sdp_schema_source", "auto"),
                                refresh = FALSE,
                                quiet = FALSE) {
  source <- match.arg(source, c("auto", "remote", "vendored"))
  cache_key <- paste(source, .ms_default_sdp_schema_base_url(), sep = "|")

  if (!refresh && identical(.ms_schema_env$cache_key, cache_key) && !is.null(.ms_schema_env$schema)) {
    return(.ms_schema_env$schema)
  }

  if (source %in% c("auto", "remote")) {
    remote_result <- tryCatch(
      .ms_fetch_remote_sdp_schema(.ms_default_sdp_schema_base_url()),
      error = function(e) e
    )
    if (!inherits(remote_result, "error")) {
      remote_result$source <- "remote"
      .ms_schema_env$schema <- remote_result
      .ms_schema_env$cache_key <- cache_key
      return(remote_result)
    }
    if (identical(source, "remote")) {
      cli::cli_abort(
        c(
          "Unable to load remote SDP Frictionless schema bundle.",
          "x" = .ms_cli_escape(.ms_redact_secrets(conditionMessage(remote_result)))
        )
      )
    }
    if (!quiet && !isTRUE(.ms_schema_env$warned_remote_fallback)) {
      cli::cli_warn(
        c(
          "Unable to load remote SDP Frictionless schema bundle; using vendored schemas bundled with metasalmon.",
          "x" = .ms_cli_escape(.ms_redact_secrets(conditionMessage(remote_result)))
        )
      )
      .ms_schema_env$warned_remote_fallback <- TRUE
    }
  }

  # The vendored bundle is cached under the requested source's key on purpose:
  # once a session resolves an identity, every package it writes carries the
  # same profile URI, even if the network recovers mid-script.
  schema <- .ms_load_vendored_sdp_schema()
  schema$source <- "vendored"
  .ms_schema_env$schema <- schema
  .ms_schema_env$cache_key <- cache_key
  schema
}

# The bundled schema, validated, in a cache slot of its own. For a caller that
# documents it never contacts a network under the default options (B-175): the
# default "auto" source above fetches eight documents from the pinned remote
# before it falls back to this same bundle, so a local gap scan reached the
# network on every fresh session. Only under those options -- see
# `.ms_sdp_schema_options_are_default()`, and the caller that asks it.
#
# NOT `.ms_load_sdp_schema(source = "vendored")`, which would be offline too.
# That loader's cache is ONE slot keyed by source, so each vendored read would
# evict the session's "auto" bundle: the next writer, reader or validator call
# would fetch all eight documents again, and a script that writes two packages
# could stamp them with two different profile identities -- the property the
# comment above caches the fallback to protect. A slot of its own turns one
# avoided fetch into none rather than into many. metasalmonpy reads its bundled
# documents outside its loader's cache for the same reason.
#
# Retires when `.ms_load_sdp_schema()` no longer fetches on its default source:
# every caller can then read the default, and this slot has nothing left to say.
.ms_vendored_sdp_schema <- function() {
  if (is.null(.ms_schema_env$vendored)) {
    schema <- .ms_load_vendored_sdp_schema()
    schema$source <- "vendored"
    .ms_schema_env$vendored <- schema
  }
  .ms_schema_env$vendored
}

# Whether the schema options are the shipped defaults: the "auto" source, set or
# not, and the pinned base URL. Under them the loader would fetch the published
# copy of the very release the bundled copy was vendored from, so a caller that
# must stay offline can read the bundle instead and lose nothing. Any other
# setting selects a schema the bundle may not match -- "remote" demands the
# published copy, a base URL of its own names another release -- and a caller
# that wants the schema its package was written to has to read that one.
#
# Compared as RESOLVED values, not as "is an option set": asking
# `.ms_default_sdp_schema_base_url()` rather than re-reading its options keeps
# one home for which option wins, so a new way of naming a base URL cannot
# slip past this test while the loader obeys it.
.ms_sdp_schema_options_are_default <- function() {
  identical(getOption("metasalmon.sdp_schema_source", "auto"), "auto") &&
    identical(.ms_default_sdp_schema_base_url(), .ms_sdp_schema_pinned_base_url())
}

# The schema a local check reads: the bundled one under the default options, the
# one the options select under any other setting. `.ms_metadata_schema_fields()`
# (`R/sdp-field-setters.R`) records why, and the retirement condition.
.ms_sdp_contract_schema <- function() {
  if (.ms_sdp_schema_options_are_default()) {
    .ms_vendored_sdp_schema()
  } else {
    .ms_load_sdp_schema(quiet = TRUE)
  }
}

# --------------------------------------------------------------------------
# The rule dispatch
# --------------------------------------------------------------------------
#
# `sdp.rules.yaml` declares what a package must meet. Validation walks the ids
# it declares and runs the check registered under each, so a rule cannot be
# loaded and never executed (hub item B-48: three of them were, and four more
# were checked in part). `tests/testthat/test-sdp-rule-dispatch.R` fails when a
# declared id has no check, or has one that lets a violating package through.

.ms_sdp_rule_ids <- function(schema = .ms_sdp_contract_schema()) {
  rules <- schema$rules$rules %||% list()
  unique(vapply(
    rules, function(rule) .ms_scalar_text(rule$id %||% ""), character(1)
  ))
}

# The checks behind each rule id, by the stage of validation that runs them.
# The stages exist because validation reports through several channels, and a
# rule can need more than one:
#
#   package          the loaded frames and files. Returns issue rows; each is a
#                    structural error in every mode.
#   dictionary       `validate_dictionary()`, which also runs on its own.
#                    Reports for itself.
#   structure_files  the presence of the optional structure files. Aborts.
#   structure        the bindings those files declare. Aborts.
#   metadata         what the metadata says against its descriptor and against
#                    the shared vocabularies. Returns findings
#                    (`.ms_sdp_rule_findings()`).
.ms_sdp_rule_checks <- function() {
  list(
    codes_required_for_categorical_columns = list(
      package = .ms_check_codes_file_present
    ),
    code_value_required_without_vocabulary_iri = list(
      package = .ms_check_code_values_present
    ),
    measurement_columns_require_iadopt_fields = list(
      dictionary = .ms_check_measurement_iris
    ),
    table_file_paths_exist = list(
      package = .ms_check_table_file_paths
    ),
    column_dictionary_matches_data_headers = list(
      package = .ms_check_dictionary_headers
    ),
    datapackage_consistent_with_csv_metadata = list(
      metadata = .ms_check_descriptor_agreement
    ),
    observation_structure_files_are_paired = list(
      structure_files = .ms_check_structure_files_paired
    ),
    one_measure_per_observation_structure = list(
      structure = .ms_check_structure_measures
    ),
    observation_components_reference_columns = list(
      structure = .ms_check_component_columns
    ),
    observation_component_order = list(
      structure = .ms_check_component_order
    ),
    dimensions_define_measure_grain = list(
      structure = .ms_check_measure_grain
    ),
    methods_are_sosa_procedures = list(
      structure = .ms_check_table_method_shape,
      metadata = .ms_check_method_placements
    ),
    statistical_modifier_is_variable_identity = list(
      dictionary = .ms_check_modifier_shape,
      metadata = .ms_check_modifier_concepts
    ),
    row_varying_procedures_use_codes = list(
      structure = .ms_check_procedure_codes,
      metadata = .ms_check_procedure_code_terms
    )
  )
}

# Declared by the schema and answered by no check here: what an SDP release
# that adds a rule looks like to an older metasalmon.
.ms_sdp_unchecked_rule_ids <- function(schema = .ms_sdp_contract_schema()) {
  setdiff(.ms_sdp_rule_ids(schema), names(.ms_sdp_rule_checks()))
}

# Run one stage's checks in the order the schema declares the rules. Every
# failure names its rule: a condition carries `sdp_rule_ids`, a returned row
# `sdp_rule_id`.
.ms_run_sdp_rule_checks <- function(stage, context,
                                    schema = .ms_sdp_contract_schema()) {
  checks <- .ms_sdp_rule_checks()
  found <- list()
  for (rule_id in .ms_sdp_rule_ids(schema)) {
    check <- checks[[rule_id]][[stage]]
    if (is.null(check)) {
      next
    }
    rows <- withCallingHandlers(
      check(context),
      error = function(cnd) {
        cnd$sdp_rule_ids <- rule_id
        rlang::cnd_signal(cnd)
      }
    )
    if (is.data.frame(rows) && nrow(rows) > 0L) {
      rows$sdp_rule_id <- rule_id
      found[[length(found) + 1L]] <- rows
    }
  }
  dplyr::bind_rows(found)
}

# The rules behind a set of issue rows, for the condition and for its message.
.ms_issue_rule_ids <- function(issues) {
  ids <- unique(issues[["sdp_rule_id"]])
  ids[!is.na(ids)]
}

# The plain text naming the rules behind a refusal, or nothing. A caller hands it
# to `.ms_cli_bullets()`, which turns nothing into no bullet.
.ms_rule_id_line <- function(rule_ids) {
  if (length(rule_ids) == 0L) {
    return(character())
  }
  paste0("SDP rule: ", paste(rule_ids, collapse = ", "), ".")
}

# A rule nothing checks is not a rule the package passed.
.ms_report_unchecked_sdp_rules <- function(require_iris = FALSE,
                                           schema = .ms_sdp_contract_schema()) {
  unchecked <- .ms_sdp_unchecked_rule_ids(schema)
  message <- if (length(.ms_sdp_rule_ids(schema)) == 0L) {
    "The loaded SDP schema declares no rules, so none was checked."
  } else if (length(unchecked) > 0L) {
    c(
      "The loaded SDP schema declares {length(unchecked)} rule{?s} this version of metasalmon does not check.",
      .ms_cli_bullets(unchecked, "x"),
      "i" = "Update {.pkg metasalmon}, or select the SDP schema release it implements."
    )
  }
  if (is.null(message)) {
    return(invisible(NULL))
  }
  if (isTRUE(require_iris)) {
    cli::cli_abort(message, sdp_rule_ids = unchecked)
  }
  cli::cli_warn(message)
}

.ms_fetch_remote_sdp_schema <- function(base_url, timeout = 2) {
  fetch_text <- function(path) {
    url <- paste0(sub("/+$", "", base_url), "/", path)
    request <- httr2::request(url)
    request <- httr2::req_timeout(request, timeout)
    request <- httr2::req_user_agent(request, "metasalmon")
    response <- httr2::req_perform(request)
    httr2::resp_body_string(response)
  }

  metadata_schemas <- purrr::map(
    .ms_sdp_metadata_schema_paths(),
    ~ jsonlite::fromJSON(fetch_text(.x), simplifyVector = FALSE)
  )
  profile <- jsonlite::fromJSON(fetch_text(.ms_sdp_profile_path()), simplifyVector = FALSE)
  # Never evaluate `!expr`: see tests/testthat/test-yaml-expr-guard.R.
  rules <- yaml::yaml.load(fetch_text(.ms_sdp_rules_path()), eval.expr = FALSE)

  .ms_validate_sdp_schema(list(
    metadata_schemas = metadata_schemas,
    profile = profile,
    rules = rules
  ))
}

.ms_load_vendored_sdp_schema <- function() {
  metadata_schemas <- purrr::map(.ms_sdp_metadata_schema_paths(), function(path) {
    full_path <- system.file("extdata", path, package = "metasalmon")
    if (!nzchar(full_path) || !file.exists(full_path)) {
      cli::cli_abort("Vendored SDP metadata schema is missing: {.path inst/extdata/{path}}.")
    }
    jsonlite::read_json(full_path, simplifyVector = FALSE)
  })

  profile_path <- system.file("extdata", .ms_sdp_profile_path(), package = "metasalmon")
  if (!nzchar(profile_path) || !file.exists(profile_path)) {
    cli::cli_abort("Vendored SDP profile is missing: {.path inst/extdata/{.ms_sdp_profile_path()}}.")
  }

  rules_path <- system.file("extdata", .ms_sdp_rules_path(), package = "metasalmon")
  if (!nzchar(rules_path) || !file.exists(rules_path)) {
    cli::cli_abort("Vendored SDP rules are missing: {.path inst/extdata/{.ms_sdp_rules_path()}}.")
  }

  .ms_validate_sdp_schema(list(
    metadata_schemas = metadata_schemas,
    profile = jsonlite::read_json(profile_path, simplifyVector = FALSE),
    # Never evaluate `!expr`: see tests/testthat/test-yaml-expr-guard.R.
    rules = yaml::read_yaml(rules_path, eval.expr = FALSE)
  ))
}

.ms_validate_sdp_schema <- function(schema) {
  if (!is.list(schema) || is.null(schema$metadata_schemas)) {
    cli::cli_abort("Invalid SDP schema: expected Frictionless metadata_schemas.")
  }

  required_tables <- names(.ms_sdp_metadata_schema_paths())
  missing_tables <- setdiff(required_tables, names(schema$metadata_schemas))
  if (length(missing_tables) > 0) {
    cli::cli_abort("Invalid SDP schema: missing table(s) {.val {missing_tables}}.")
  }

  for (table_name in required_tables) {
    table_schema <- schema$metadata_schemas[[table_name]]
    if (!identical(table_schema[["sdp:table"]], table_name)) {
      cli::cli_abort("Invalid SDP schema: {.val {table_name}} has mismatched sdp:table.")
    }
    fields <- table_schema$fields
    if (!is.list(fields) || length(fields) == 0) {
      cli::cli_abort("Invalid SDP schema: table {.val {table_name}} has no fields.")
    }
    field_names <- purrr::map_chr(fields, ~ .x$name %||% NA_character_)
    if (any(is.na(field_names) | field_names == "")) {
      cli::cli_abort("Invalid SDP schema: table {.val {table_name}} has unnamed fields.")
    }
    if (anyDuplicated(field_names)) {
      cli::cli_abort("Invalid SDP schema: table {.val {table_name}} has duplicate fields.")
    }
  }

  # Identity is derived from the bundle, so the checks below are all internal
  # self-consistency: the profile must agree with itself and with the rules
  # file. Asserting equality against a constant here is what made an upstream
  # identifier change unfollowable rather than merely noticeable.
  profile_uri <- .ms_sdp_schema_uri(if (is.null(schema$profile)) NULL else schema$profile[["$id"]])
  if (is.na(profile_uri)) {
    cli::cli_abort("Invalid SDP schema: profile $id is missing or is not a single absolute URI.")
  }
  # Compare the normalised forms: two identifiers padded differently denote the
  # same URI, and one padded consistently across all three would otherwise pass
  # every check here and be emitted with its spaces intact.
  if (!identical(.ms_sdp_schema_identifier(schema$profile$properties$profile$const), profile_uri)) {
    cli::cli_abort(
      "Invalid SDP schema: profile properties.profile.const does not match profile $id."
    )
  }
  if (is.null(schema$rules) ||
      !identical(.ms_sdp_schema_identifier(schema$rules$profile), profile_uri)) {
    cli::cli_abort("Invalid SDP schema: rules profile does not match profile $id.")
  }
  # Each version must exist before comparing them: `identical(NULL, NULL)` is
  # TRUE, so two absent versions would agree and the bundle would be accepted
  # with no usable `version` at all -- writers then omit or emit an invalid
  # `sdp.specVersion` instead of falling back to the vendored bundle.
  schema_version <- .ms_sdp_schema_identifier(schema$rules$version)
  profile_version <- .ms_sdp_schema_identifier(schema$profile[["sdp:version"]])
  if (is.na(schema_version) || is.na(profile_version)) {
    cli::cli_abort(
      "Invalid SDP schema: profile sdp:version and rules version must each be a single non-empty string."
    )
  }
  if (!identical(profile_version, schema_version)) {
    cli::cli_abort("Invalid SDP schema: profile sdp:version does not match rules version.")
  }

  schema$metadata_tables <- .ms_schema_tables_from_frictionless(schema$metadata_schemas)
  # Every declared metadata resource must carry a usable schema URI, because
  # `.ms_sdp_metadata_resource_schema()` writes it into `datapackage.json`.
  # Rejecting here rather than in the accessor is what makes the failure mode
  # right: a bad remote bundle fails to load and `auto` falls back to the
  # vendored bundle whole, instead of emitting a descriptor that mixes one
  # bundle's profile identity with another bundle's schema URLs.
  for (resource in schema$profile[["sdp:metadataResources"]] %||% list()) {
    resource_name <- .ms_sdp_schema_identifier(resource$name)
    if (is.na(resource_name)) {
      cli::cli_abort(
        "Invalid SDP schema: every profile sdp:metadataResources entry needs a name."
      )
    }
    if (is.na(.ms_sdp_schema_uri(resource$schema))) {
      cli::cli_abort(
        "Invalid SDP schema: metadata resource {.val {resource_name}} declares no usable schema URI."
      )
    }
  }

  # The normalised forms are what consumers read and what reaches
  # `datapackage.json`; the raw bundle values are never emitted.
  schema$version <- schema_version
  schema$profile_uri <- profile_uri
  # `sdp:rules` is written straight into `datapackage.json$sdp$rules`, so a
  # blank, whitespace-only, or non-scalar value has to reject the bundle rather
  # than be emitted. Absent is fine -- that falls back to the vendored constant.
  raw_rules_uri <- schema$profile[["sdp:rules"]]
  rules_uri <- .ms_sdp_schema_uri(raw_rules_uri)
  if (!is.null(raw_rules_uri) && is.na(rules_uri)) {
    cli::cli_abort(
      "Invalid SDP schema: profile sdp:rules must be a single absolute URI when present."
    )
  }
  schema$rules_uri <- if (is.na(rules_uri)) .ms_sdp_public_rules_url() else rules_uri
  schema
}

# A schema identifier: a single non-blank string, returned in its trimmed form,
# or `NA_character_` when it is anything else. Normalising at the boundary is
# what makes the checks above sound -- testing `trimws(x)` for emptiness while
# comparing and storing the raw `x` let a consistently padded
# `" https://example.org/profile "` pass every consistency check and reach the
# written `datapackage.json` with its spaces intact.
.ms_sdp_schema_identifier <- function(value) {
  if (!is.character(value) || length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
    return(NA_character_)
  }
  trimws(value)
}

# The identifiers that are URIs rather than versions. Cardinality and blankness
# are not enough for these: they are written verbatim into `datapackage.json`,
# where Frictionless expects a dereferenceable `profile` URL, so a non-blank
# scalar like `"not a URI"` was accepted and emitted instead of letting `auto`
# fall back to the vendored bundle.
#
# Scheme-and-authority with no internal whitespace, per RFC 3986's scheme
# grammar. Deliberately not restricted to http/https -- a `file://` bundle is a
# legitimate offline arrangement, and the requirement here is that the value is
# a usable absolute URI, not that it is fetchable over the network.
.ms_sdp_schema_uri <- function(value) {
  uri <- .ms_sdp_schema_identifier(value)
  if (is.na(uri) || grepl("[[:space:]]", uri)) {
    return(NA_character_)
  }
  # Split scheme / authority / remainder. Matching only `://` followed by
  # anything accepted `https:///profile.json`, `https://?query`, and
  # `https://#fragment`, all of which have no host and would be emitted as the
  # profile URI.
  parts <- regmatches(uri, regexec("^([A-Za-z][A-Za-z0-9+.-]*)://([^/?#]*)", uri))[[1]]
  if (length(parts) == 0L) {
    return(NA_character_)
  }
  # `file://` legitimately has an empty authority (`file:///path`); every other
  # scheme written with `://` needs a host. A non-empty authority is not the
  # same claim: `user@` and `:` are both non-empty and hostless.
  if (identical(tolower(parts[[2]]), "file")) {
    return(uri)
  }
  if (!.ms_uri_authority_has_host(parts[[3]])) {
    return(NA_character_)
  }
  uri
}

# Whether an RFC 3986 authority (`[userinfo@]host[:port]`) carries a host.
.ms_uri_authority_has_host <- function(authority) {
  host <- sub("^.*@", "", authority)
  host <- sub(":[0-9]*$", "", host)
  if (!nzchar(host)) {
    return(FALSE)
  }
  # An IP-literal is bracketed and is the one host form that may contain `:`.
  if (grepl("^\\[[0-9A-Fa-f:.]+\\]$", host)) {
    return(TRUE)
  }
  # reg-name: unreserved / pct-encoded / sub-delims. Anything else -- a stray
  # `:`, a bracket, a slash -- means this is not a host.
  if (!grepl("^[A-Za-z0-9._~%!$&'()*+,;=-]+$", host)) {
    return(FALSE)
  }
  # A `%` that is not the start of a well-formed escape is not pct-encoding.
  !grepl("%(?![0-9A-Fa-f]{2})", host, perl = TRUE)
}

.ms_schema_tables_from_frictionless <- function(metadata_schemas) {
  purrr::imap(metadata_schemas, function(table_schema, table_name) {
    list(
      path = table_schema[["sdp:path"]],
      requirement = table_schema[["sdp:requirement"]] %||% "required",
      condition = table_schema[["sdp:condition"]] %||% NULL,
      row_rule = table_schema[["sdp:rowRule"]] %||% NULL,
      description = table_schema$description %||% NA_character_,
      fields = purrr::map(table_schema$fields, .ms_field_from_frictionless)
    )
  })
}

.ms_field_from_frictionless <- function(field) {
  constraints <- field$constraints %||% list()
  requirement <- if (isTRUE(constraints$required)) {
    "required"
  } else {
    field[["sdp:requirement"]] %||% "optional"
  }

  out <- list(
    name = field$name,
    type = field$type,
    requirement = requirement,
    description = field$description %||% ""
  )
  if (!is.null(constraints$enum)) {
    out$allowed_values <- unlist(constraints$enum, use.names = FALSE)
  }
  if (!is.null(field[["sdp:condition"]])) {
    out$condition <- field[["sdp:condition"]]
  }
  examples <- field[["sdp:examples"]] %||% NULL
  if (is.null(examples) && !is.null(field$example)) {
    examples <- field$example
  }
  if (!is.null(examples)) {
    out$examples <- unlist(examples, use.names = FALSE)
  }
  out
}

.ms_sdp_schema_field_names <- function(table_name) {
  schema <- .ms_load_sdp_schema(quiet = TRUE)
  table <- schema$metadata_tables[[table_name]]
  if (is.null(table)) {
    cli::cli_abort("Unknown SDP metadata table {.val {table_name}}.")
  }
  purrr::map_chr(table$fields, "name")
}

.ms_sdp_metadata_resource_entries <- function(include_codes = FALSE) {
  schema <- .ms_load_sdp_schema(quiet = TRUE)
  resources <- schema$profile[["sdp:metadataResources"]] %||% list()
  core_names <- c(
    "sdp_dataset",
    "sdp_tables",
    "sdp_column_dictionary",
    "sdp_codes"
  )

  purrr::keep(resources, function(resource) {
    resource$name %in% core_names &&
      (include_codes || !identical(resource$name, "sdp_codes"))
  }) |>
    purrr::map(function(resource) {
      list(
        profile = resource$profile %||% "tabular-data-resource",
        name = resource$name,
        path = resource$path,
        title = resource$title %||% resource$name,
        description = resource$description %||% NA_character_,
        schema = resource$schema
      )
    })
}
