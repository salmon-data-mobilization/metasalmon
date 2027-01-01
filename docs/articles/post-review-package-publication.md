# After Excel Review: Finalize and Publish Your Package

## Overview

This guide starts **after** you already ran
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
opened the package in Excel (or another spreadsheet editor), and saved
your reviewed metadata back to CSV.

If you have not created the package yet, start with the [5-Minute
Quickstart](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md).

If you want to assemble `dataset.csv`, `tables.csv`, and
`column_dictionary.csv` manually instead of continuing from a reviewed
package, use [Publishing Data
Packages](https://salmon-data-mobilization.github.io/metasalmon/articles/data-dictionary-publication.md).

This is the post-review path:

1.  reload the reviewed package from disk;
2.  validate the reviewed metadata and data structure;
3.  re-run semantic suggestions only for fields that are still
    unresolved;
4.  detect likely ontology gaps;
5.  decide whether each missing term belongs in the shared salmon-domain
    ontology or the DFO-specific bucket;
6.  produce a concrete list of term requests to file;
7.  rebuild EDH XML if needed;
8.  run strict final validation; and
9.  publish or share the package. A deposit in KNB needs more than
    strict validation, and [Publishing to
    KNB](https://salmon-data-mobilization.github.io/metasalmon/articles/publishing-to-knb.md)
    covers it.

### 1) Reload the reviewed package

``` r

library(metasalmon)

pkg_path <- "fraser-coho-2023-2024-sdp"
pkg <- read_salmon_datapackage(pkg_path)

names(pkg$resources)
pkg$tables
```

[`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
reloads the package from the canonical `metadata/*.csv` files, so you
are checking the same metadata you just reviewed in Excel.

### 2) Run a review-state validation pass

Start with the package-level validator in **non-strict** mode:

``` r

review_check <- validate_salmon_datapackage(pkg_path, require_iris = FALSE)
```

This catches package/data mismatches now, before you worry about final
ontology coverage. Since 0.2.6 the same call also enforces any
**declared `primary_key`** (duplicate or missing key values are hard
issues) and warns about every unresolved `MISSING METADATA:` placeholder
— so a package fresh from Excel review will usually warn until the
placeholders are filled in.

If you also want the semantic details separated out, inspect the
reloaded package directly:

``` r

review_semantics <- validate_semantics(pkg$dictionary, require_iris = FALSE)

review_semantics$issues
review_semantics$missing_terms
```

Use this pass to answer three questions:

- **Did the Excel edits break the package structure?**
- **Which required metadata is still a placeholder?** (the warnings
  preview them, deduplicated by file and field — a long list is
  truncated, so treat it as a pointer, not an inventory)
- **Which measurement rows still lack a final semantic term?**

Do **not** switch to `require_iris = TRUE` yet unless you believe the
package is fully finalized. Strict validation is the last gate, not the
first one.

### 3) Re-run semantic suggestions for only the unresolved pieces

The package-root `semantic_suggestions.csv` file is the original
evidence trail from
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md).
After review, it is usually more useful to re-run
[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
against the **current** package state so you only inspect what is still
unresolved.

``` r

reviewed_dict <- suggest_semantics(
  df = pkg$resources,
  dict = pkg$dictionary,
  codes = pkg$codes,
  table_meta = pkg$tables,
  dataset_meta = pkg$dataset
)

remaining_suggestions <- attr(reviewed_dict, "semantic_suggestions")

remaining_suggestions |>
  dplyr::select(
    target_scope,
    target_row_key,
    target_sdp_field,
    dictionary_role,
    search_query,
    label,
    source,
    score
  )
```

That usually produces a much shorter shortlist than the original package
export, because rows you already resolved in Excel are no longer the
target.

### 4) Detect likely ontology gaps

Now detect the places where `metasalmon` still cannot find a shared SMN
match, but did find useful fallback candidates elsewhere:

``` r

gaps <- detect_semantic_term_gaps(reviewed_dict)

gaps |>
  dplyr::select(
    target_scope,
    target_row_key,
    target_sdp_field,
    dictionary_role,
    search_query,
    top_non_smn_label,
    top_non_smn_source,
    gap_detection_basis,
    llm_decision,
    llm_new_term_label,
    llm_escalated_from,
    placement_recommendation,
    placement_confidence
  )
```

This is the key post-review gap table:

- rows here are still unresolved;
- `top_non_smn_*` columns show the best non-SMN evidence the package
  found;
- `gap_detection_basis` distinguishes candidate evidence, a final LLM
  term-gap decision, or both; and
- `placement_recommendation` gives a first-pass routing guess.

When `suggestions` is omitted,
[`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
reads both the `semantic_suggestions` and `semantic_llm_assessments`
dictionary attributes. Final `request_new_term` decisions are therefore
included automatically, even when candidate rows contain an SMN match.
An unresolved `reject_shortlist` escalation remains traceable through
`llm_escalated_from`.

If you pass `suggestions` explicitly, only candidate evidence and the
embedded `llm_*` columns in that table are used. The dictionary’s
assessment attribute is intentionally ignored in that form.

If you only want a narrower slice, filter by role or scope:

``` r

gaps |>
  dplyr::filter(dictionary_role %in% c("variable", "property", "entity"))
```

#### Start from a commons gap register

The same request pipeline can start from a recorded domain gap rather
than a dataset. From a `salmon-knowledge-commons` checkout, export the
current register and confirm the validator exits successfully:

``` sh
uv run --with pyyaml,jsonschema scripts/okf-check.py . --gaps > gaps.json
```

Then use the exported file in R:

``` r

commons_gaps <- detect_semantic_term_gaps(commons_gaps = "gaps.json")
commons_requests <- render_ontology_term_request(commons_gaps, ask = FALSE)
commons_preview <- submit_term_request_issues(commons_requests, dry_run = TRUE)
commons_preview
```

The reader retains every row, source order and repeated concepts. Fields
starting with `commons_` preserve the card, registry, mint target,
lifecycle, draft note, dependencies, conflicts and verification state.
Dataset, role, candidate and model evidence remain missing; this input
cannot be combined with a dictionary, suggestions or SDP-only filters.

Only an open gap with an explicit SMN or GCDFO target and no hold
reaches the issue preview. Proposed/rejected and do-not-mint records,
unresolved blockers, conflicts, contested meanings, evidence needs and
deprecated cards remain visible with `commons_hold_reason`. A profile
gap stays visible as `profile-target` because profile concepts are
minted in `salmon-domain-ontology`, not requested through a gap. PSC CV,
new-scheme and undecided targets are held because this pipeline has no
defined route for them. `scope`, `scope_overrides` and `ask` cannot
reopen or redirect these source declarations. Draft/unverified cards can
produce drafts; they do not establish approval.

Bodies retain the exact draft gap note and identify its concept card. A
curator must still supply the term definition and type. This preview
makes no issue or authentication request. metasalmonpy reads the same
register.

### 5) Decide shared salmon-domain vs DFO-specific routing

Use this plain-English rule:

- **Shared salmon-domain ontology (`smn`)**: use this when the term
  describes a reusable salmon science concept that another program,
  region, or organization could reasonably use too.
- **DFO Salmon Ontology (`gcdfo`)**: use this when the concept is
  clearly tied to DFO policy, operations, internal workflow, local
  identifiers, program-specific statuses, or other context that is not
  broadly reusable outside that setting.
- **Profile term (`profile`)**: use this for a local, program, or
  organization profile when neither shared SMN nor DFO-wide GCDFO
  governance is appropriate.

A good default test is:

- if the term would still make sense in a non-DFO salmon dataset, lean
  **SMN**;
- if the term only makes sense because of a DFO or local program
  process, lean **DFO-specific**.

#### How routing is decided

[`render_ontology_term_request()`](https://salmon-data-mobilization.github.io/metasalmon/reference/render_ontology_term_request.md)
accepts `smn`, `gcdfo`, `profile`, `uncertain`, and `skip` row outcomes.
Its precedence is:

1.  an explicit `scope_overrides` value for the row;
2.  a forced `scope`;
3.  a recognized `llm_new_term_namespace`; and
4.  the deterministic placement heuristic.

Treat `llm_new_term_namespace` as evidence, not authority. A human
reviewer must still decide whether a DFO-specific proposal belongs in
GCDFO, a narrower profile, or nowhere. Non-interactive uncertainty
becomes `skip`; interactive use asks for a routing decision.

### 6) Produce a concrete term-request list

First render a dry, non-interactive plan and inspect every route:

``` r

requests <- render_ontology_term_request(
  gaps,
  scope = "auto",
  ask = FALSE,
  profile_name = "local-program"
)

request_plan <- requests |>
  dplyr::select(
    dataset_id,
    table_id,
    target_scope,
    target_row_key,
    target_sdp_field,
    dictionary_role,
    search_query,
    top_non_smn_label,
    top_non_smn_source,
    gap_detection_basis,
    llm_new_term_namespace,
    placement_recommendation,
    placement_confidence,
    request_scope,
    ontology_repo
  )

request_plan
readr::write_csv(request_plan, file.path(pkg_path, "term-request-plan.csv"))
```

That gives you a concrete list of which package row still needs help,
the best fallback evidence, and the proposed route. Review `skip` rows
and any route inferred from `llm_new_term_namespace`.

To apply reviewed row-by-row decisions, pass an override vector. Edit
`reviewed_scopes` so every value is one of `smn`, `gcdfo`, `profile`, or
`skip`:

``` r

reviewed_scopes <- request_plan$request_scope
# reviewed_scopes[2] <- "gcdfo"

requests <- render_ontology_term_request(
  gaps,
  scope = "auto",
  ask = FALSE,
  profile_name = "local-program",
  scope_overrides = reviewed_scopes
)

requests |>
  dplyr::select(
    request_scope,
    ontology_repo,
    request_title,
    target_row_key,
    search_query
  )
```

The override vector must have length one or one value per gap row.
Rendering uses the active SMN and GCDFO repository templates and never
submits an issue.

#### Preview issue drafts

Preview both SMN and GCDFO payloads before any submission:

``` r

issue_preview <- requests |>
  dplyr::filter(request_scope %in% c("smn", "gcdfo")) |>
  submit_term_request_issues(dry_run = TRUE)

issue_preview
```

The helper only posts after an explicit call with `dry_run = FALSE`; it
never submits during detection or rendering. Keep `confirm = TRUE` for
curator review. Profile rows remain local governance artifacts unless
you provide a repository workflow for them.

### 7) Retain semantic mapping and decomposition evidence when available

Use SSSOM for reviewed relationships between whole vocabulary concepts.
That includes an explicit `sssom:NoTermFound` row when a released PSC
compound measurement has no defensible match in another versioned
vocabulary. A row whose `predicate_modifier` is `Not` records a reviewed
candidate that is not a match; metasalmon never reads it as an
alignment, and
[`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
skips the row, so it checks one of that row’s identifiers only when a
positive row also carries it. Do not put property/entity/unit
decomposition columns into SSSOM.

``` r

write_sdp_sssom(
  pkg_path,
  mapping_sets = reviewed_sssom_paths
)
validate_sdp_sssom(pkg_path)
```

Store the ordered property, entity, constraint, statistical-modifier,
and unit evidence in the separate SDP measurement-decomposition
artifact:

``` r

write_sdp_measurement_decompositions(
  pkg_path,
  decompositions = reviewed_components
)
validate_sdp_measurement_decompositions(pkg_path)
```

metasalmon does not invent either record by default: both require
reviewed inputs. When their manifests are present, later KNB planning
validates them and includes them automatically: as named objects with
`representation = "expanded"`, or inside the ZIP with
`representation = "archive"`. This preserves the evidence as part of the
package without claiming native I-ADOPT conformance or turning the
component rows into concept mappings.

### 8) Finalize metadata and rebuild EDH XML if needed

Once the metadata is final and every surviving IRI is deliberate,
regenerate EDH XML if your publication path needs it:

``` r

write_edh_xml_from_sdp(pkg_path)
```

This is the reviewed-package wrapper around
[`edh_build_hnap_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_hnap_xml.md).
It refuses to rebuild while obvious review-state markers still exist,
including:

- `REVIEW:`-prefixed IRIs; and
- unresolved `MISSING DESCRIPTION:` / `MISSING METADATA:` placeholders
  in `description`, `observation_unit`, and `table_label`.

A *blank* `observation_unit_iri` is not one of those markers and does
not block a rebuild; only a `REVIEW:`-prefixed value does.

### 9) Run strict final validation

`datapackage.json` repeats part of the metadata, and it still holds the
values from before you edited the CSVs. Strict validation refuses a
package whose `datapackage.json` disagrees with its CSVs, so rewrite the
package first:

``` r

pkg <- read_salmon_datapackage(pkg_path)
write_salmon_datapackage(
  pkg$resources, pkg$dataset, pkg$tables, pkg$dictionary,
  codes = pkg$codes,
  path = pkg_path,
  overwrite = TRUE
)
```

This replaces only the files the writer owns: the metadata CSVs,
`datapackage.json` and the data files. Your observation structures, EML
sidecar, SSSOM mappings and review notes stay, and so do the top-level
keys you added to `datapackage.json` (such as `sources`), unless
`dataset.csv` has a value in a column of that name. Anything you added
inside `contributors`, `licenses` or a table’s own entry is rebuilt from
the CSVs. An entry you added to `resources` that is not a table is left
out with a warning, because the SDP profile accepts only tables there.
If you broke the JSON when you edited the file, correct it before you
rewrite, or your additions are lost. The data files are written again
from the values R read, so `40.0` can become `40`, and a fraction of a
second in a datetime is dropped. If their exact text matters, copy the
files under `data/` first and put them back afterwards.

The rewrite also changes two things that you may not expect:

- A data file outside `data/` moves into `data/` without its folder, so
  `2019/sites.csv` becomes `data/sites.csv`. If two tables with
  different data would get the same path, the writer stops and changes
  nothing. It also stops where that path holds a file that `tables.csv`
  does not list, or the file of a table that you give no data for,
  unless you use `prune = TRUE`. On macOS and Windows, two paths that
  differ only in case are usually the same path. Move each file under
  `data/`, for example to `data/2019/sites.csv`, and change its
  `file_name` in `tables.csv` to match.
- An empty description or `observation_unit` gets a `MISSING` note,
  which strict validation refuses until you replace it. An empty title
  or `table_label` gets a text made from the id, which passes, so fill
  it yourself first.

Validation does not report a table’s label or description, a date of the
temporal coverage or a semantic IRI that `datapackage.json` lacks
altogether, so rewrite after you add one.

You can skip the rewrite if you made every change with
[`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
and the `set_sdp_*()` functions, which keep `datapackage.json` in step.

When the package is genuinely ready, switch to strict validation:

``` r

validate_salmon_datapackage(pkg_path, require_iris = TRUE)
```

After this passes, the whole package folder can be shared as described
in step 11. For EML/KNB export or deposit, go on with step 10.

If strict validation still fails because a measurement term genuinely
needs a new shared or DFO-specific ontology term, that is not a bug in
the workflow — it means the package is **not finalized yet**. Keep the
term-request plan with the package, resolve the ontology decision, then
run strict validation again.

### 10) Publish to KNB, if that is where the package goes

**Strict validation is not the gate for a deposit.**
[`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
and
[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
also need a reviewed closure, which is a record of the terms you
accepted and why, and an EML sidecar with facts that the package does
not hold. [Publishing to
KNB](https://salmon-data-mobilization.github.io/metasalmon/articles/publishing-to-knb.md)
takes you through both, then through the dry runs and the live deposit.

### 11) Share the finished package

Once strict validation passes:

- share the **whole package folder** (or a zip of it), not just
  `datapackage.json`;
- keep `metadata/*.csv` with the data files; and
- keep `term-request-plan.csv` only as working governance support, not
  as part of the canonical final package unless you want that audit
  trail to travel with it.

In short: **reload -\> validate -\> detect gaps -\> route requests -\>
build the required export -\> strict validate -\> dry-run -\> publish**.
