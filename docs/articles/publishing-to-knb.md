# Publishing to KNB

This guide takes a finished Salmon Data Package to the [Knowledge
Network for Biocomplexity (KNB)](https://knb.ecoinformatics.org/), a
data repository in the DataONE network. metasalmon writes the package’s
metadata as EML, the metadata standard that KNB reads, and plans the
deposit so that you can check it before anything leaves your computer.

The steps are:

1.  pass strict validation;
2.  fill in the EML sidecar, a file of facts that the package does not
    hold;
3.  assemble the reviewed closure, the record of the terms you accepted;
4.  write the EML and read it;
5.  preview the deposit with dry runs;
6.  make the live deposit, private first; and
7.  publish a corrected version later, if you need one.

Steps 1 to 5 need no account and no credential. Step 3 needs a network
connection, because it searches the vocabularies. The dry runs make no
network request, unless a table names a method: validation then reads
the published vocabularies to check it.

## 1) Start from a package that passes strict validation

Finish [After Excel
Review](https://salmon-data-mobilization.github.io/metasalmon/articles/post-review-package-publication.md)
or [Semantic Review in
R](https://salmon-data-mobilization.github.io/metasalmon/articles/semantic-review.md)
first, so that this passes:

``` r

library(metasalmon)

pkg_path <- "fraser-coho-2023-2024-sdp"
validate_salmon_datapackage(pkg_path, require_iris = TRUE)
```

## 2) Fill in the EML sidecar

KNB publication requires EML-specific facts that the canonical SDP does
not guess, including structured parties, rights, methods, measurement
scales, missing-value meanings, and access intent. Record those reviewed
decisions in `metadata/eml-mapping.yml`. metasalmon ships a template for
it:

``` r

# Copy once, then replace every example value and checksum with reviewed facts.
file.copy(
  system.file(
    "extdata",
    "eml-mapping-template.yml",
    package = "metasalmon"
  ),
  file.path(pkg_path, "metadata", "eml-mapping.yml")
)
```

Then edit these parts of it:

- **`semantic_review.path`.** The template names
  `reproducibility/reviewed_semantic_selections.csv`, which KNB
  publication accepts only in a package with a
  `reproducibility/manifest.json`. If you have not made one with
  [`write_sdp_reproducibility_manifest()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_reproducibility_manifest.md),
  change the path to `reviewed_semantic_selections.csv`.
- **`tables`.** Each table needs its `table_id` and one entry for each
  of its columns. Each column needs a `measurement_scale`: `nominal`,
  `ordinal`, `interval`, `ratio` or `dateTime`. An `interval` or `ratio`
  column also needs an `eml_unit` and a `number_type`, and a `dateTime`
  column needs a `format_string`.
- **The two `sha256` values** of the vocabulary and the review ledger.
  Leave the zeros: step 3 replaces them. The `sha256` of the supporting
  document is yours to fill in.
- **`rights_authorization`.** Set its `status` to `confirmed` when you
  have the authority to redistribute the data, and say on what basis in
  `evidence`.
- **`status`.** Set it to `final` when you have reviewed the whole file.
  The EML export refuses any other value.

For the Fraser coho example, part of `tables` looks like this:

``` yaml
tables:
  escapement:
    attributes:
      POP_ID:
        measurement_scale: nominal
      NATURAL_ADULT_SPAWNERS:
        measurement_scale: ratio
        eml_unit: number
        number_type: real
        minimum: 0
      START_DTT:
        measurement_scale: dateTime
        format_string: YYYY-MM-DD
```

Three of its fields are cross-checked against the package and will abort
the build if they drift, so set them from one source rather than
retyping them: `source_provenance.source_citation` and
`source_provenance.provenance_note` must byte-match `dataset.csv`, and
`publication.public` must equal the `public` argument you pass to
[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md).

A live deposit also requires the sidecar to name **exactly one**
metadata-provider `orcid`, and it must be the ORCID behind the DataONE
token you authenticate with. A dry run accepts any syntactically valid
ORCID, so the placeholder in the shipped template will pass a rehearsal
and be refused by the live call.

## 3) Assemble the reviewed closure

**Strict validation is not the publication gate.** A package that passes
`validate_salmon_datapackage(require_iris = TRUE)` can still be refused
by
[`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
and
[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md),
because the EML/KNB path additionally requires a **reviewed closure**: a
standing record of which vocabulary terms you accepted, on what
evidence, and for which target.

Three files carry it.
**[`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
writes the first two and pins the digests the third one carries**; the
reviewed EML facts in the third are yours (step 2):

| File | What it must contain | Written by |
|----|----|----|
| `metadata/semantic_vocabulary.csv` | One evidence row per canonical measurement IRI — exactly that set, no more and no less | [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md) |
| `reviewed_semantic_selections.csv` | Exactly one `accepted` row per canonical review target | [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md) |
| `metadata/eml-mapping.yml` | The reviewed EML facts, plus the SHA-256 of each of the two files above | you, except the two SHA-256 values |

**The canonical measurement IRI set** is every non-empty value across
`term_iri`, `property_iri`, `entity_iri`, `constraint_iri`,
`statistical_modifier_iri` and `unit_iri` on your `measurement`
dictionary rows, plus any `tables.csv` `method_iri` and any procedure
IRIs reached through `codes.csv` from an observation-structures binding.

**The canonical review target set** is derived independently, and it is
*not* the measurement set plus anything. It has one target for each
filled slot among these: the same six semantic fields on your
`measurement` dictionary rows, plus each table’s `observation_unit_iri`
**and** its `method_iri`.

**The two sets differ in both directions**, which is why neither can be
reasoned from the other:

- an `observation_unit_iri` is a **review target and not a vocabulary
  term** — a reviewed selection, but not something the EML measurement
  path emits; and
- a `sosa:usedProcedure` reached through a code value is a **vocabulary
  term and not a review target** — the EML method path emits it, but the
  ledger has no slot for it, because it is reached through the code
  values in your data rather than through any field the review target
  set reads.

Getting that second direction backwards is worth avoiding rather than
discovering: the ledger gate accepts **exactly** the canonical target
set, so a row added for a code-resolved procedure is refused as
unexpected.
[`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
and
[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
stop and name the row, while
`validate_salmon_datapackage(require_iris = TRUE)` goes on passing: the
package stops being publishable because of a row you added to make it
publishable.

`semantic_vocabulary.csv` needs these columns, all non-empty except
`type_iris` and `source_artifact_sha256`:

    iri, label, definition, source, ontology, resource_kind, type_iris,
    native_type, source_url, source_artifact_sha256, reviewed_snapshot_sha256

`reviewed_semantic_selections.csv` needs:

    dataset_id, table_id, column_name, target_scope, target_sdp_field,
    dictionary_role, decision, confidence, review_rationale, iri

Every `decision` must be `accepted` — a final ledger holds no open
decisions — and `column_name` is empty only for table-scope rows.

### Produce both files

[`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
derives both canonical sets from the package, re-runs
[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
for each IRI to resolve its evidence, computes every
`reviewed_snapshot_sha256`, writes both files, and rewrites the two file
digests in `metadata/eml-mapping.yml`. **No SHA-256 in a reviewed
package is ever hand-written.**

Two kinds of value it cannot derive, and both go in `evidence`:

- **Vocabularies
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  cannot search.** It resolves `smn` and `gcdfo`. A QUDT unit row is
  hand-authored in full. It also cannot fill `native_type` or
  `source_url`, which describe the ontology *artifact* rather than the
  term; those are derived from the resolved source and can be
  overridden.
- **`confidence` and `review_rationale`**, which are your judgement.
  They are read from `semantic_suggestions.csv` where
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  recorded a decision reason, and otherwise written as a
  `REVIEW REQUIRED:` marker with a warning naming each target that got
  one. Replace those before publishing.

``` r

# Your judgement on each accepted IRI. The term evidence is resolved for you.
judgements <- tibble::tribble(
  ~iri, ~confidence, ~review_rationale,
  "https://w3id.org/gcdfo/salmon#SpawnerAbundance", "high",
  "The column is an escapement estimate of adult spawners.",
  "https://w3id.org/smn/Abundance", "high",
  "The measured characteristic is abundance.",
  "https://w3id.org/smn/Population", "high",
  "Each count is for one coho population.",
  "https://w3id.org/smn/EscapementEstimate", "high",
  "Each row is one escapement estimate: this is the table's observation unit."
)

# A QUDT row is hand-authored end to end: the search cannot reach QUDT.
qudt <- tibble::tibble(
  iri = "http://qudt.org/vocab/unit/INDIV",
  label = "Individual",
  definition = "A counting unit denoting one organism.",
  source = "qudt",
  ontology = "qudt",
  resource_kind = "Unit",
  type_iris = "http://qudt.org/schema/qudt/Unit",
  native_type = "qudt:Unit",
  source_url = "https://qudt.org/vocab/unit/",
  confidence = "high",
  review_rationale = "Values are whole counts of organisms."
)

closure <- write_sdp_semantic_closure(
  pkg_path,
  evidence = dplyr::bind_rows(judgements, qudt)
)
```

Fill in the sidecar (step 2) **before** running this, so the two digests
are pinned in the same pass. If you produce the closure first, run it
again once the sidecar exists.

**An IRI it cannot resolve is reported, not guessed at, and not fatal.**
`closure$gaps` is a term-gap table in the same shape
[`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
returns, so it feeds the request pipeline directly:

``` r

if (nrow(closure$gaps) > 0) {
  requests <- render_ontology_term_request(closure$gaps, ask = FALSE)
  submit_term_request_issues(requests, dry_run = TRUE)
}
```

The unresolved row is left out of the vocabulary rather than invented,
so
[`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
will still refuse the package and will name the same IRI. That is the
intended sequence: the gap is a term to mint or an IRI to correct, and
the package is not publishable until it is one or the other.

**Two things that leave a row out are not gaps, and you should not file
them as term requests.** A gap says the searched vocabularies do not
have the term, and that is what
[`render_ontology_term_request()`](https://salmon-data-mobilization.github.io/metasalmon/reference/render_ontology_term_request.md)
acts on, so the cases that do not establish absence are reported
separately:

- **A lookup that did not answer** — a network or parser failure, or a
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  result whose `"diagnostics"` attribute names a source that did not
  reply. The call **aborts and writes nothing**, naming each IRI and the
  silent sources. Re-run when the sources answer; nothing on disk
  changed.
- **A term found with a required field blank**, for example a class with
  no definition. It comes back in `closure$incomplete`, naming the
  missing field and the slot. The term exists, so supply the field
  through `evidence` or annotate it upstream rather than requesting a
  new term.

A worked end-to-end example is
`scripts/build-fraser-coho-knb-rehearsal.R` in the source repository,
which takes the shipped Fraser coho data from
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
to a clean KNB test-node dry run using only exported functions.

## 4) Write the EML and read it

``` r

write_eml_from_sdp(pkg_path)
```

That standalone call creates valid reviewed EML for inspection. The
later KNB dry run deterministically rebuilds it once more so the final
EML also describes each named canonical SDP artifact as an
`otherEntity`.

## 5) Preview the deposit

Preview the exact immutable DataONE objects, identifiers, checksums,
access decision, and OAI-ORE relationships without reading credentials
or contacting KNB or DataONE:

``` r

publish_sdp_to_knb(
  pkg_path,
  public = FALSE,
  dry_run = TRUE,
  representation = "expanded"
)
```

That dry run targets the **KNB Test Node** (`urn:node:mnTestKNB`), which
is what `knb_environment` defaults to for a dry run. The golden path
develops a package against the test node first and posts to production
once it looks good there, so rehearse in that order:

1.  credential-free **test dry run** (the call above)
2.  optional authorized **test deposit**, with a `dataone_test_token`
3.  fresh **production dry run**, naming the environment explicitly
4.  optional private **production deposit**
5.  separate **KNB Publish** action for public release and DOI

Test objects are never promoted to production: a production deposit is
planned separately, with production credentials, and mints its own
identifiers.

Step 4 wrote `metadata/eml.xml`, and the production dry run writes it
again with the package’s own files described in it. Pass
`overwrite = TRUE` to allow that. It replaces only artifacts that were
never deposited:

``` r

publish_sdp_to_knb(
  pkg_path,
  public = FALSE,
  dry_run = TRUE,
  representation = "expanded",
  knb_environment = "production",
  overwrite = TRUE
)
```

Switching the environment switches the DataONE network, member node,
coordinating node, resolver, and catalog endpoint together — they never
vary independently — along with which credential is read. Test artifacts
are written under `publication/test/`, so the reviewed production
`metadata/eml.xml` and `publication/knb-manifest.json` are left exactly
as they were.

### What the plan holds

An expanded plan contains four kinds of object: the original data
resources named by `tables.csv`, validated canonical SDP artifacts with
their exact package-relative paths, the EML science-metadata record, and
the OAI-ORE map. The EML record describes raw files as data tables and
named SDP artifacts as supplementary entities; ORE `prov:atLocation`
values preserve the hierarchy for exact reconstruction. A closed
inventory includes SSSOM, ordered measurement decompositions,
observation structures, and manifest-declared reproducibility records
without scanning arbitrary files. There is no methods artifact to
deposit: since sdp-0.3.0 a package carrying a `metadata/methods.csv` is
refused outright, with a pointer to
[`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md).
The KNB-specific `metadata/eml-mapping.yml`, its authorization evidence
and party details, and all mutable `publication/` receipts remain local
and are not deposited.

Before any plan is written, metasalmon rejects referenced rows whose
`source` or `ontology` label identifies them as a `review-candidate`.
This is a deliberately offline fail-closed check; it does not resolve
public IRIs or by itself prove that a vocabulary release was governed.
The canonical transformation record must separately pin the approved
vocabulary release and verify its public term IRIs before the SDP is
deposited.

## 6) Make the live deposit

Live KNB publication is a separate explicit action. It requires a
short-lived DataONE JWT in the process-local option belonging to the
environment (`dataone_token` for production, `dataone_test_token` for
the test node — they are separate credentials), an ORCID-authenticated
subject matching the EML metadata provider, an explicitly named
`knb_environment`, and an explicitly supplied `confirm = TRUE`. A live
call never infers its environment. The confirmation means both that the
exact pending manifest is approved and that the caller has authority to
redistribute the package.

Keep the JWT out of scripts, YAML, manifests, and shell history. Enter
it into the current R process only and clear it immediately after the
live call:

``` r

# `dataone_token` is the production credential; the test node reads
# `dataone_test_token` instead.
options(dataone_token = rstudioapi::askForPassword("Short-lived DataONE JWT"))

publish_sdp_to_knb(
  pkg_path,
  public = FALSE,
  dry_run = FALSE,
  confirm = TRUE,
  representation = "expanded",
  knb_environment = "production"
)

# Clear the token, whether the call worked or stopped.
options(dataone_token = NULL)
```

`public = FALSE` is the recommended review path, but it is not a
server-side draft: a live call creates persistent production KNB
objects. Completion requires authenticated byte-for-byte and
SystemMetadata readback for every object, anonymous denial for both
object bytes and SystemMetadata, a complete authenticated catalog graph,
and zero planned PIDs in the anonymous catalog. The reviewed private
plan also explicitly sets DataONE replication to disabled with zero
replicas, and live readback must match that KNB-only policy. Changing to
`public = TRUE` is a separate release decision: it requires public
redistribution authority and explicitly requests three DataONE
preservation replicas; metasalmon never infers that decision from a
private deposit.

### DOIs

KNB DOI minting is a later opt-in release action, not part of
[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md).
KNB assigns the DOI to the selected science-metadata version when its
Publish action makes that package public; it does not assign a separate
DOI to each raw or supplementary object. Leaving a deposit private is
therefore the practical review workflow. Editing after deposit creates
new immutable versions rather than overwriting bytes.

If KNB’s separate Publish action later mints a DOI, KNB creates another
science-metadata version. metasalmon does not yet import that
KNB-created version into a local predecessor manifest. Do not base a
later automated revision on the older pre-DOI manifest; use KNB’s editor
for that next change or wait for an explicit manifest-import workflow.

## 7) Publish a corrected version

For a corrected or otherwise revised private version, keep the same
`series_key`, add a new safe `publication.revision_key` to the sidecar,
and bind the new dry run to the verified manifest for the preceding
version. Build the revision in a fresh versioned SDP directory; never
reuse or overwrite the prior package directory:

``` yaml
publication:
  public: false
  revision_key: corrected-expanded-sdp-2026-08-04
```

``` r

publish_sdp_to_knb(
  revised_pkg_path,
  public = FALSE,
  manifest_path = file.path(
    revised_pkg_path,
    "publication",
    "knb-manifest.json"
  ),
  revision_manifest = previous_manifest_path,
  dry_run = TRUE,
  representation = "expanded",
  knb_environment = "production"
)
```

A revision continues the environment it started in; a manifest from one
environment can never be revised into the other.

Review that new manifest before repeating the live call with
`dry_run = FALSE, confirm = TRUE`. An interrupted live call is
resumable: reuse the byte-identical package, revision manifest, and
output manifest. A completed upload whose coordinating-network catalog
check is delayed returns `published_pending_catalog`; rerunning the same
call performs fresh checks and does not create duplicate objects.
