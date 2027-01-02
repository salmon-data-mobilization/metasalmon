# Static guard for the collation rule in AGENTS.md: any ordering whose result is
# hashed, written to file bytes, embedded in an identifier, returned by an
# exported function, or asserted by a validator must use explicit C collation.
#
# The allowlist below IS the machine-readable list of byte-producing functions.
# When you add a function that produces canonical bytes, a hash, or a PID, add
# it here.
#
# LIMITATIONS, stated plainly:
#   1. It only inspects the listed functions. A new byte-producing function with
#      an unqualified sort is invisible until it is listed. The name heuristic
#      below is a partial backstop, and it works only because this repo's naming
#      is disciplined.
#   2. It cannot tell a character key from a numeric one, so it will ask for
#      `method =` on integer sorts inside listed functions too. That is a
#      harmless no-op annotation (radix is already the integer default).
#   3. One level of indirection defeats it: a listed function that delegates
#      sorting to an unlisted helper is a miss.
#   4. srcrefs are dropped on install, so failures name the function, not a line.

collation_sensitive_fns <- c(
  # Bounded public catalogue receipts carry page bytes and ordered records.
  "capture_catalogue_query",
  ".ms_catalogue_url",
  ".ms_catalogue_write_receipt",
  # Ontology cache identity uses URL/Accept bytes to name the persisted body.
  ".ms_ontology_cache_entry",
  ".ms_utf8_bytes",
  # KNB identifiers and plan fingerprints
  ".ms_knb_resource_map_pid",
  ".ms_knb_sdp_artifact_paths",
  ".ms_knb_normalize_access",
  ".ms_knb_normalize_member_nodes",
  ".ms_knb_catalog_values",
  ".ms_knb_catalog_evidence",
  ".ms_knb_anonymous_catalog_evidence",
  # SSSOM canonical bytes and the manifest order contract
  ".ms_sssom_parse_metadata",
  ".ms_sssom_canonical_bytes",
  "write_sdp_sssom",
  ".ms_sssom_validate_manifest",
  # Hub B-589: these make and check the entries of the manifest, with their
  # hashes, that `write_sdp_sssom()` orders and writes.
  ".ms_sssom_manifest_entry",
  ".ms_sssom_validate_manifest_entry",
  ".ms_sssom_kept_entries",
  # Exported tables whose row order is part of the return value
  "nuseds_enumeration_method_crosswalk",
  "nuseds_estimate_method_crosswalk",
  "nuseds_estimate_classification_crosswalk",
  # SDP extension normalizers: their output IS the canonical row order
  # written to metadata/structure/observation_*.csv
  ".ms_sdp_observation_normalize_structures",
  ".ms_sdp_observation_normalize_components",
  "extract_sdp_observations",
  # Exported: rewrites tables.csv/column_dictionary.csv/dataset.csv and the
  # descriptor bytes, and sorts column names into its placement report.
  "migrate_sdp_methods",
  # Reproducibility manifest artifact inventory
  ".ms_sdp_reproducibility_artifact_paths",
  # Canonical row order for the measurement-decomposition CSV and its hash, and
  # for the EML supplementary object list. Neither name matches the heuristic
  # below, so without these entries a future bare arrange() in either path would
  # silently restore locale-dependent bytes.
  ".ms_sdp_decomposition_normalize_rows",
  ".ms_eml_supplementary_objects",
  # Returned as `used_methods` and written verbatim into EML paragraphs.
  ".ms_eml_used_procedures",
  # Drives methodStep emission, so its order reaches the exported EML bytes
  # and the returned `methods` tibble.
  ".ms_eml_sdp_method_placements",
  # Exported: the returned `dwc_mappings` attribute carries this row order.
  "suggest_dwc_mappings",
  ".ms_dwc_rank_mappings",
  # Exported: `detect_semantic_term_gaps()` returns this row order, and the
  # candidate summary picks the `top_non_smn_*` evidence with character
  # tie-breakers. Neither name matches the heuristic below.
  "detect_semantic_term_gaps",
  ".ms_term_gap_candidate_summary",
  # Semantic ranking. The shortlist order these produce selects the top-1 IRI
  # that `seed_semantics = TRUE` writes into `column_dictionary.csv`, so a tie
  # broken by locale seeds the same input differently on macOS and in a
  # C-locale container. `find_terms()` alone was never enough: the guard does
  # not traverse callees, so its entry covered only its own cache-key sort while
  # the ranking itself lives in the helpers below.
  "find_terms",
  ".score_and_rank_terms",
  ".ms_search_semantic_target",
  ".ms_merge_semantic_target_candidates",
  ".gcdfo_match_terms",
  ".apply_embedding_rerank",
  # Exported, and both carry a character ordering into their result:
  # `collision_roles` is pasted from a sorted vector, and the suggestion row
  # order is part of the returned tibble.
  "suggest_semantics",
  "apply_semantic_suggestions",
  # The R-native review flow (stream S5). Registered ON CREATION, not on first
  # sort -- `AGENTS.md` states the rule that way because the guard inspects
  # only listed functions, so an unregistered writer that later gains an
  # ordering is invisible to it (#63 bit within days of the guard landing).
  # `apply_sdp_semantics()` rewrites the metadata CSVs, `datapackage.json` and
  # `semantic_suggestions.csv`; `review_semantics()`'s slot and candidate order
  # is displayed AND carried into the decisions those bytes record, so it is
  # not display-only. `.ms_review_object_name()` sorts `ls()` to pick a name
  # deterministically when more than one binding holds the same review.
  "apply_sdp_semantics",
  ".ms_descriptor_sync_fields",
  "review_semantics",
  ".ms_review_object_name",
  ".ms_review_render_lines",
  # Free-text editing (stream S5 milestone M4), registered on creation for the
  # same reason. `.ms_set_sdp_metadata()` rewrites a metadata CSV and
  # `datapackage.json`; the three descriptor builders decide the bytes BOTH it
  # and `write_salmon_datapackage()` emit, so an ordering added to any of them
  # reaches the descriptor from two directions. `review_metadata()` sorts the
  # column names it offers after a failed match, and `.ms_binding_name_for()`
  # sorts `ls()` to pick a name deterministically.
  ".ms_set_sdp_metadata",
  ".ms_descriptor_field_entry",
  ".ms_descriptor_apply_resource_meta",
  ".ms_descriptor_apply_dataset_meta",
  ".ms_descriptor_sync_metadata_row",
  "review_metadata",
  ".ms_metadata_render_lines",
  ".ms_binding_name_for",
  # The descriptor's temporal spelling (backlog #115 / hub item B-115).
  # `.ms_readr_instant_character()` renders the text that becomes
  # `datapackage.json` bytes, and `.ms_descriptor_temporal_text()` is the
  # dispatcher that picks it. Both are registered ON CREATION, per the
  # `AGENTS.md` maintenance rule, and BOTH are needed rather than either alone:
  # limitation 3 above is not a footnote here, it is the whole reason these two
  # entries exist. `.ms_descriptor_apply_dataset_meta()` is already listed and
  # calls the dispatcher, which calls the renderer -- and the guard does not
  # traverse callees, so neither was inspected by anything before this entry.
  # Neither name matches `byte_producing_pattern` either, so the heuristic
  # backstop does not reach them.
  ".ms_descriptor_temporal_text",
  ".ms_readr_instant_character",
  # The reviewed semantic closure producer (backlog #116, hub item B-116).
  # Registered ON CREATION, for the reason the S5 block above states.
  # `write_sdp_semantic_closure()` decides the row order of
  # `metadata/semantic_vocabulary.csv` and `reviewed_semantic_selections.csv`,
  # hashes each vocabulary row into `reviewed_snapshot_sha256`, and hashes both
  # whole files into `metadata/eml-mapping.yml`, so an ordering it performs
  # reaches bytes twice over. `.ms_closure_iri_roles()` orders the roles an IRI
  # is searched under, and role selects the sources, so it decides WHICH
  # candidate becomes the written evidence -- not display-only. Neither name
  # matches the heuristic below.
  "write_sdp_semantic_closure",
  ".ms_closure_iri_roles",
  # Added with the Codex review fixes on pull request #121, by the same rule:
  # both orderings are read back by something other than a human.
  # `.ms_closure_incomplete_row()` joins the missing evidence fields into a cell
  # of `closure$incomplete`, which an EXPORTED function returns and a test
  # compares. `.ms_search_failed_sources()` orders the sources a degraded lookup
  # names, which reaches an abort message and is compared by the caller deciding
  # whether any file is written at all. Neither name matches the heuristic below.
  ".ms_closure_incomplete_row",
  ".ms_search_failed_sources",
  # The semantic review packet (S16 step 1, hub item B-326): its bytes are
  # hashed into `packet_id` and compared across metasalmon and metasalmonpy,
  # so every ordering in it is C-collated. The two exported functions, the
  # unit sorter, the candidate emitter (whose `extra` keys are C-sorted), the
  # pins (C-sorted source lists) and the ingester's merge and rewrite are all
  # listed; the emitter's own name matches the heuristic below.
  "write_semantic_review_packet",
  "ingest_semantic_assessments",
  ".ms_semantic_review_units",
  ".ms_semantic_review_candidate_object",
  ".ms_semantic_review_pins",
  ".ms_semantic_review_pass_2_packet",
  ".ms_semantic_review_rewrite_suggestions",
  ".ms_semantic_review_union_findings",
  ".ms_semantic_flag_role_collisions",
  # B-130: this selected-IRI set orders both the exported result and the CSV
  # whose bytes a publication recipe can checksum. Register both dispatcher
  # and collector because the guard does not traverse callees.
  "verify_sdp_semantic_iris",
  ".ms_selected_sdp_semantic_iris",
  # B-461: the collector became four, with the two readers they share, and
  # the guard does not traverse callees. The cells they return are also what
  # validation asks the shipped term list about, in that order, so the
  # functions that turn them into findings are listed as well.
  ".ms_sdp_metadata_iri_cells",
  ".ms_sdp_vocabulary_iri_cells",
  ".ms_sdp_ledger_iri_cells",
  ".ms_sdp_sssom_iri_cells",
  ".ms_semantic_iri_cells",
  ".ms_semantic_iri_csv",
  ".ms_semantic_iri_cell_places",
  ".ms_shared_term_problems",
  ".ms_shared_term_note",
  ".ms_shared_term_findings",
  # B-554: the short names of a mapping set and its SKOS predicates are
  # findings too, in the order of the cells.
  ".ms_sssom_expand_references",
  ".ms_shared_term_respelled_place",
  ".ms_skos_predicate_problems"
)

# Functions whose *name* claims they produce canonical bytes, a hash, or a PID.
# A convention enforcer, not a proof.
byte_producing_pattern <- "canonical_bytes|_pid$|fingerprint|_sha256|csv_bytes|json_bytes"

find_unqualified_ordering <- function(node, acc = list()) {
  if (is.call(node)) {
    head <- node[[1]]
    head_name <- if (is.name(head)) {
      as.character(head)
    } else if (is.call(head) && length(head) == 3L &&
               identical(as.character(head[[1]]), "::")) {
      as.character(head[[3]])
    } else {
      ""
    }

    args <- as.list(node)[-1]
    arg_names <- names(args)
    # Presence is not enough: `method = "shell"` and `.locale = "en"` are
    # locale-dependent, so the value has to be the C-collation one.
    argument_is <- function(name, expected) {
      if (is.null(arg_names) || !(name %in% arg_names)) {
        return(FALSE)
      }
      identical(args[[which(arg_names == name)[1]]], expected)
    }
    if (head_name %in% c("sort", "order") && !argument_is("method", "radix")) {
      acc[[length(acc) + 1L]] <- paste(deparse(node), collapse = " ")
    }
    if (head_name == "arrange" && !argument_is(".locale", "C")) {
      acc[[length(acc) + 1L]] <- paste(deparse(node), collapse = " ")
    }
  }

  if (is.call(node) || is.pairlist(node)) {
    for (part in as.list(node)) {
      if (!missing(part) && (is.call(part) || is.pairlist(part))) {
        acc <- find_unqualified_ordering(part, acc)
      }
    }
  }
  acc
}

report_unqualified <- function(fn_names) {
  ns <- asNamespace("metasalmon")
  findings <- character()

  for (nm in fn_names) {
    obj <- tryCatch(get(nm, envir = ns), error = function(e) NULL)
    if (!is.function(obj)) {
      next
    }
    hits <- find_unqualified_ordering(body(obj))
    for (hit in hits) {
      findings <- c(findings, paste0(nm, ": ", substr(hit, 1, 140)))
    }
  }
  findings
}

test_that("byte- and identifier-producing functions use explicit C collation", {
  findings <- report_unqualified(collation_sensitive_fns)

  if (length(findings) > 0) {
    fail(paste0(
      "Ordering that reaches bytes, a hash, an identifier, an exported return\n",
      "value, or a validated order must pass method = \"radix\" (sort/order) or\n",
      ".locale = \"C\" (dplyr::arrange). See AGENTS.md.\n",
      paste(findings, collapse = "\n")
    ))
  }
  succeed()
})

test_that("functions named as byte producers use explicit C collation", {
  ns <- asNamespace("metasalmon")
  named <- grep(byte_producing_pattern, ls(ns, all.names = TRUE), value = TRUE)
  findings <- report_unqualified(setdiff(named, collation_sensitive_fns))

  if (length(findings) > 0) {
    fail(paste0(
      "A function whose name claims it produces canonical bytes, a hash, or a\n",
      "PID contains an unqualified sort/order/arrange:\n",
      paste(findings, collapse = "\n")
    ))
  }
  succeed()
})

test_that("the collation guard detects an unqualified ordering", {
  # Without this, a guard that stopped matching would look like a pass.
  unqualified <- function(x) sort(x)
  qualified <- function(x) sort(x, method = "radix")
  unqualified_arrange <- function(df) dplyr::arrange(df, .data$a)
  qualified_arrange <- function(df) dplyr::arrange(df, .data$a, .locale = "C")

  # Presence of the argument is not enough; the value must be the C one.
  wrong_method <- function(x) sort(x, method = "shell")
  auto_method <- function(x) order(x, method = "auto")
  wrong_locale <- function(df) dplyr::arrange(df, .data$a, .locale = "en")

  expect_length(find_unqualified_ordering(body(unqualified)), 1L)
  expect_length(find_unqualified_ordering(body(qualified)), 0L)
  expect_length(find_unqualified_ordering(body(unqualified_arrange)), 1L)
  expect_length(find_unqualified_ordering(body(qualified_arrange)), 0L)
  expect_length(find_unqualified_ordering(body(wrong_method)), 1L)
  expect_length(find_unqualified_ordering(body(auto_method)), 1L)
  expect_length(find_unqualified_ordering(body(wrong_locale)), 1L)
})
