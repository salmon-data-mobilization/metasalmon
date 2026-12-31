# Entrypoints

Short map of the package's public starts and their canonical implementations.

## Run (human-facing)

- Configuration: `?metasalmon_configuration` (alias `?"metasalmon-options"`)
  lists defaults, precedence, optional credentials and internal hooks; source
  inventory and generated help live in `R/configuration.R`
- Main workflow: `create_sdp()` -> infer artifacts -> seed semantics -> write SDP
- Review workflow: `read_salmon_datapackage()` -> validate/edit -> rebuild EDH XML
- R review walkthrough: `vignettes/semantic-review.Rmd`, linked from the
  quickstart and pkgdown Guides index; queue decisions and the four setters.
- Executed walkthrough: `vignettes/worked-example.Rmd` runs its code when it is
  built, so `R CMD check` tests it; the other vignettes only display theirs.
- KNB walkthrough: `vignettes/publishing-to-knb.Rmd`, from strict validation to a
  live deposit and a revision.
- Commons gap intake: `detect_semantic_term_gaps(commons_gaps = "gaps.json")`
  -> `render_ontology_term_request(ask = FALSE)` ->
  `submit_term_request_issues(dry_run = TRUE)`; reader and source-based holds
  live in `R/commons-term-gaps.R`. Export and preview instructions are in
  `vignettes/post-review-package-publication.Rmd`.
- Reviewed suggestion merge: `apply_semantic_suggestions()`; `"reviewed"`
  applies accepted review decisions, `"llm"` applies accepted LLM selections
  (an `llm_selected` row with `llm_decision == "accept"`), and both preserve
  repeated constraints in SDP semicolon form; `"top"` remains lexical and
  single-winner
- Harness review (model judgement outside the package, S16):
  `write_semantic_review_packet(path)` -> `review/semantic-review-packet.json`
  -> the harness writes `review/semantic-assessments-pass-1.csv` and its
  `.packet-id` sidecar -> `ingest_semantic_assessments(path)` -> the record in
  `review/semantic-llm-assessments.csv` (read by `semantic_llm_assessments(path)`)
  and the rewritten `semantic_suggestions.csv` -> `review_semantics()` ->
  `accept_suggestion()` -> `apply_sdp_semantics()`. A retry writes
  `review/semantic-review-packet-pass-2.json`; the harness answers it and the
  ingester is called again. `llm_assess = TRUE`, the `llm_*` arguments and
  `chat_decomposition()` are deprecated and removed in 0.7.0
- Extended SDP metadata: `write_sdp_observation_structures()` -> `extract_sdp_observations()`;
  reproducibility sidecars are closed with
  `write_sdp_reproducibility_manifest()`
- KNB workflow: reviewed SDP + `metadata/eml-mapping.yml` ->
  `write_eml_from_sdp()` -> `publish_sdp_to_knb(..., public = FALSE,
  dry_run = TRUE)` -> review exact manifest -> explicit resumable live deposit.
  Re-plan after correcting an input with `overwrite = TRUE`; it replaces
  artifacts from an unpublished dry run only, never from a published manifest
- KNB environments: `knb_environment = "test"` (KNB Test Node,
  `urn:node:mnTestKNB`, credential `dataone_test_token`) or `"production"`
  (`urn:node:KNB`, credential `dataone_token`). A dry run defaults to `"test"`;
  a live call must name the environment explicitly and still requires
  `confirm = TRUE`. Test artifacts are written under `publication/test/`, so
  the reviewed production `metadata/eml.xml` is left untouched
- Package site: <https://salmon-data-mobilization.github.io/metasalmon/>
- Repository: <https://github.com/salmon-data-mobilization/metasalmon>
- Optional LLM variables: `OPENAI_API_KEY`, `OPENROUTER_API_KEY`, `CHAPI_API_KEY`

## Build

- R docs: `Rscript -e 'devtools::document()'`
- Package: `R CMD build .`
- Published site: `.github/workflows/pkgdown-site.yaml` builds it on every pull
  request and publishes it after every merge to `main`
- Site: `Rscript scripts/build-pkgdown.R` (full rebuild, then removes non-public
  agent guidance from the generated sitemap)
- Existing pages only: `Rscript scripts/build-pkgdown.R --article=glossary --reference=semantic_suggestions`.
  Use vignette stems and canonical Rd topic names; repeat either selector for
  multiple pages. Selected pages, their Markdown companions and search are
  rebuilt under the recorded toolchain. Use a full build for new pages,
  navigation or site configuration changes, including article title changes
  that alter menu labels on other pages.
- NEWS only: `Rscript scripts/build-pkgdown.R --news-only`.

## Test

- Full suite: `Rscript -e 'devtools::test()'`
- Release check: `R CMD check metasalmon_<version>.tar.gz`
- Fast package smoke: `Rscript -e 'pkgload::load_all(quiet = TRUE); testthat::test_file("tests/testthat/test-package-helpers.R", reporter = "summary")'`
- Site builder fixture: `Rscript scripts/tests/test_build_pkgdown_targets.R`
  (disposable package; exercises selected pages, search, Markdown and guards).

## Public Wiring

- `create_sdp()` -> `infer_salmon_datapackage_artifacts()` ->
  `suggest_semantics()` -> `write_salmon_datapackage()`
- `suggest_semantics(llm_assess = TRUE)` -> deterministic `find_terms()` shortlist
  -> shared review adapter; context inputs are parsed once from local paths
- `apply_semantic_suggestions(strategy = "reviewed")` -> accepted reviewed
  selections in `R/semantics-helpers.R`; repeated constraints are deduplicated
  in review order and serialized as `iri-1; iri-2` in `constraint_iri`
- `write_edh_xml_from_sdp()` is the strict post-review EDH rebuild path
- `write_sdp_sssom()` stores concept mappings; ordered measurement components
  remain separate in `write_sdp_measurement_decompositions()`
- `write_sdp_observation_structures()` metadata declares one logical grain per
  measurement, and `extract_sdp_observations()` returns the validated normalized
  projections.
- `publish_sdp_to_knb(representation = "expanded")` retains each SDP data
  resource and publishes the validated, closed package inventory as named
  objects with package-relative OAI-ORE locations; no ZIP is created. Archive
  mode remains a compatibility option. Private deposits are persistent staging
  records; DOI minting is a separate KNB public-release step. Revisions use a
  fresh SDP directory and preserve the preceding manifest.

## Canonical Implementations (Per Feature)

- SDP package writing/reading -> `R/package-helpers.R`
- SDP schema loading and field order -> `R/schema-helpers.R` +
  `inst/extdata/schema/` + `inst/extdata/profiles/`
- Artifact inference orchestration -> `R/artifact-inference.R`
- Dictionary validation and column semantics -> `R/dictionary-helpers.R` +
  `R/validation_helpers.R`
- Semantic target/assessment row contracts -> `R/semantic-suggestions.R` +
  `R/llm-review-adapter.R`
- Review packet and assessment ingest (the harness seam) ->
  `R/semantic-review-packet.R`, `R/semantic-review-ingest.R`,
  `R/semantic-review-json.R` (the canonical emitter) and
  `inst/extdata/semantic-review/` (the vendored schema and instructions);
  conformance fixtures in `tests/testthat/fixtures/semantic-review/v1/`,
  regenerated by `scripts/build-semantic-review-fixtures.R`
- Deprecation of the in-package model call -> `R/semantic-review-deprecation.R`
- Context loading, option policy, and the deprecated in-package LLM review ->
  `R/llm-semantic-helpers.R`
- Interactive decomposition review -> `R/chat-decomposition.R`
- SSSOM mapping sets -> `R/sssom.R`
- Ordered measurement decomposition artifacts ->
  `R/measurement-decompositions.R`
- Methods, measure-specific observation structures, and reproducibility
  closure -> `R/sdp-methods.R`, `R/observation-structures.R`, and
  `R/reproducibility-manifest.R`
- SOSA procedure registries and measure-specific logical grains ->
  `R/sdp-methods.R` + `R/observation-structures.R`
- EML profile and KNB/DataONE deposit/revision state machine ->
  `R/eml-export.R`, `R/knb-sdp-archive.R`, and `R/knb-publication.R`
