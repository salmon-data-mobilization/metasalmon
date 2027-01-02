---
type: InformationObject
title: "Parity deviations — metasalmonpy vs metasalmon"
description: "The hub twin of metasalmonpy's PARITY.md: every deliberate difference between the R package and its Python mirror, with kind and rationale. The two registers must agree."
status: draft
tags: [parity, mirror, s10]
psc:
  id: metasalmon:parity-deviations
  contexts: [metasalmon:context:hub-coordination]
---

# Parity deviations — metasalmonpy vs metasalmon

The mirror contract requires the same behaviour and capabilities at the
version metasalmonpy claims — **not** literal API mimicry (Brett,
2026-08-15): do not force 100% parity where it would be unintuitive for
Python users, and simple language differences that do not materially change
behaviour or capability are fine. A deliberate difference that a user would
notice is recorded here **and** in metasalmonpy's `PARITY.md` (Brett,
2027-01-01); the two registers must agree. An undocumented difference of that
kind is a contract violation.

Kinds of entries: **Idiom** (same behaviour, Pythonic delivery), **Ahead**
(Python already has semantics R adopted later), **Inapplicable** (no Python
counterpart, with the why), and **Gap** (a capability metasalmon has and
metasalmonpy does not — never a licence to stay behind, so a Gap row names
the milestone that closes it, or says outright that none does).

All four are written **one-directionally**, from R towards Python, and row 43
is the first difference that points the other way: public surface metasalmonpy
has and metasalmon never had. Whether the taxonomy gains a fifth Kind or
*Inapplicable* is read symmetrically with the direction stated in the row is
**open**; row 43's label is a placeholder saying which way it points, not a
ruling.

An **Ahead** row is marked *converged* once metasalmon ships the semantics.
The row stays and keeps its number, and the reason has changed with the
mirror's state. It used to be that metasalmonpy claimed an earlier parity
milestone, so the row told a reader the difference was era lag rather than a
standing choice. **On 2026-08-24 both packages claimed 0.4.0 and there was no
era lag**; on 2026-08-25 metasalmon released 0.5.0 and a one-release lag
reopened (see *What metasalmon 0.5.0 owes the mirror*, below). Neither state
changes what a converged row is for: it is kept for the *history*, recording
that the two sides once differed here, which side was right, and which one
moved.
Delete it and the next divergence on the same surface looks like a first
occurrence. Row numbers are permanent in both registers so the two can be
cross-referenced by number.

| # | Kind | Difference | Why |
|---|---|---|---|
| 1 | Idiom | Errors are Python exceptions with actionable messages, not R cli conditions | Language idiom; same conditions trigger them |
| 2 | Idiom | Optional dependencies are extras (`metasalmonpy[eml]`, `[knb]`), not Suggests | Packaging idiom; same lazy-guard behaviour and install pointers |
| 3 | Idiom | Canonical ordering uses codepoint `sorted()`, not explicit C-collation flags | Python's default sort is already locale-independent; the contract (locale-independent deterministic output) is identical, and `locale.strxfrm` is banned |
| 4 | Idiom | Archive/EML/ORE parity is contract-level (structure, manifest, ordering, fail-closed), never byte-level | R's bytes come from zip-3.0.1/libxml2 formatters Python cannot and should not reproduce |
| 5 | Ahead | `infer_value_type` is public API in Python, internal in R | Was already exported at 0.1.6; removing it would break users for no capability gain |
| 6 | Ahead | A failed or empty ontology fetch raises in Python; 0.1.6-era R returned an empty index | Failed lookup ≠ empty lookup; R adopted the same principle at 0.2.2 |
| 7 | Ahead | `is_statistical_modifier` is a real column in both Python term-index frames; R's TTL path carries it only inside `role_hints` | Saves the 0.3.0 milestone a retrofit; hint strings match R exactly |
| 8 | Inapplicable | No interactive term-request console in Python, so R 0.2.0's cancel-must-not-submit semantics have no counterpart | Submission is a single explicit function call with confirmation |
| 9 | Ahead — reversed at chunk A (metasalmonpy keeps registry *read* surface metasalmon removed) | metasalmon 0.3.0 removed `write_sdp_methods()`, `read_sdp_methods()` and `validate_sdp_methods()` outright with the registry. In metasalmonpy **the reader and validator survive** as legacy read support, and the writer stub survives with its message moved to the past tense ("SDP 0.3.0 removed the registry", pointing at `migrate_sdp_methods()`) | The original row (written 2026-08-17 as a writer-only skip at 0.1.8 parity) predicted exactly this shape, and S10 chunk A landed it (metasalmonpy PR #14, 2026-08-22). metasalmonpy receives packages written by metasalmon 0.2.x that carry a registry, and 0.1.8-era EML documents quote procedures out of one, so the read surface is a real data-compatibility capability — its `SDP_METHODS_COLUMNS` is now a frozen legacy contract rather than a read of the vendored bundle, which no longer defines a `methods` table. Every *current-package* surface treats a lingering `metadata/methods.csv` exactly as R does: an error pointing at the migration (`validate_salmon_datapackage`, EML export, KNB publication). The migration itself is mirrored 1:1 against metasalmon `main` (`e02111a`) **as measured 2026-08-22, and no longer 1:1 as of metasalmon's B-112 fix (pull request #117, 2026-09-15)** — nine-case differential, identical stop taxonomy, byte-identical rewrites — with row-1-family idioms only: the report is a dict of DataFrames instead of an invisible list, informational messages print to stdout instead of cli conditions, stops raise `SdpExtensionError`, and `dry_run` must be a real `bool` (mirroring R's `is.logical()` check). **What stopped being 1:1, and is 1:1 again:** R's nothing-to-migrate early return now builds the same three-column `report$tables` frame — `table_id`, `method_iri`, `columns` — that its populated and no-placement exits already built, while metasalmonpy's no-op exit returned the two-column frame it took on at chunk A (`sdp_methods.py:1086-1088`, against the three-column placements frame at `:1141`) **until B-144 restored the three-column one (metasalmonpy pull request #32, 2026-09-16)** — so the divergence opened at #117, closed at #32, and the migration is mirrored 1:1 again. **Which side moved is the substance of this one and not a detail:** metasalmonpy carried the internally consistent three-column frame *first*, and chunk A changed it to mirror R's two-column one; Brett ruled the three-column shape on 2026-09-14, for both implementations, so R is the side that moved and Python reverts to what it originally had. That makes it ordinary catch-up rather than a chosen difference, so it is tracked as a port — **B-144**, in the port section below, where its closure is recorded — and deliberately not as a new row here. Nothing else in the nine-case differential is affected. **Retirement condition:** the reader, validator and stub go together at a rung permitted to break metasalmonpy's own callers, once legacy 0.2.x packages stop circulating; the stub goes first if the ecosystem ever reinstates per-package registries, because it is the place the writer would return to |
| 10 | Idiom | The SSSOM header is parsed with a restricted YAML-subset parser, not a YAML library (R uses `yaml::yaml.load`) | pandas+requests dependency policy; out-of-subset YAML raises the same "not valid YAML" report, and duplicate-key/quoting/comment behaviours are differentially tested against R *(Amended 2026-12-25, hub B-475: metasalmon now reads a value without quotes as the text that is written, as metasalmonpy does. Three kinds of value still differ. `~`, `null`, `Null` and `NULL` are no value in metasalmon, which refuses them in a slot and leaves them out of a list. They are text in metasalmonpy. An empty item of a list is left out in metasalmon, and is an empty text in metasalmonpy. A value that starts with `<<` before a letter outside ASCII, such as `<<étude`, is `<<` in metasalmon, which is a fault, and the whole text in metasalmonpy. Measured on 18 mapping sets with metasalmonpy `fdd1cae`.)* |
| 11 | Idiom | The SSSOM manifest provenance block names `metasalmonpy.write_sdp_sssom` + `metasalmonpy_version`; R names its own. Each validator accepts either implementation's provenance, and metasalmon has accepted metasalmonpy's since PR #43 | Provenance should be honest about which implementation wrote the artifact; the TSV mapping-set bytes stay byte-identical across languages, as do the manifest's entry fields, its sha256 binding and its radix `mapping_set_id` ordering. **Since metasalmonpy's 0.4.0 port the accepted writer set has one owner on each side** — `R/provenance.R` here, `provenance.py` in the mirror — rather than the same pair of literals re-typed once per validator; row 29 records what that re-typing cost. **One weakness is shared deliberately, and is not an oversight:** both SSSOM validators ask only that the version field be *present*, where their four siblings demand one non-blank string. `.ms_sssom_validate_manifest()` therefore does **not** call `.ms_manifest_provenance_version_ok()`, because metasalmonpy's `sssom.py` asks exactly `provenance.get(version_key) is None` and the two readers of one artifact must accept the same manifests — a unilateral tightening on either side would reject a manifest the other still writes. **B-350 (2026-10-08) breaks the byte-identity claim above for one window:** metasalmon now writes canonical SSSOM/TSV, and metasalmonpy writes the earlier form until B-351 lands, so the two packages' mapping-set bytes, and the manifests' sha256 values, differ until then. That is an owed port in the window Brett's 2026-09-25 ruling opened (both halves in the same minor version), not a deliberate difference. **Closed 2026-10-08 by B-351 (metasalmonpy pull request 109):** both packages write canonical SSSOM/TSV and the mapping-set bytes are byte-identical again, pinned by metasalmonpy's `tests/data/sssom/` fixtures, regenerated from metasalmon's writer with B-350. *Retires when:* both SSSOM validators tighten to the non-blank shape, in the same stream |
| 12 | Idiom | The `measurement-decompositions.json` provenance block names `metasalmonpy.write_sdp_measurement_decompositions` + `metasalmonpy_version`; each validator accepts either implementation's provenance | The row-11 honest-provenance ruling applied to the 0.1.7 decomposition artifact (metasalmon's half landed in PR #44); the artifact binding (path, sha256, row_count) and the decomposition CSV bytes stay byte-identical across languages — **pinned** in the mirror against R-generated fixtures in `tests/data/decompositions/` rather than asserted. **Both sides resolve their accepted writers through one owner since metasalmonpy's 0.4.0 port** (`R/provenance.R` / `provenance.py`), and both demand one non-blank string for the version — the tighter of the two shapes row 11 describes, and the shape this artifact has always had on the R side |
| 13 | Ahead | Python's SSSOM and decomposition writers treat a dangling symlink at a managed output path as existing (blocked without `overwrite`, then refused as a symlink); R's `file.exists()` misses dangling symlinks and silently writes through them | Fail-closed writer safety; read-side symlink handling matches R exactly |
| 14 | Idiom | The EML mapping sidecar is parsed with PyYAML (in the `[eml]` extra), not the restricted YAML-subset parser used for SSSOM headers | The sidecar is genuinely nested (creators, contacts, per-table attribute configs), unlike the flat SSSOM header; R uses `yaml::read_yaml` here too. Core dependencies stay pandas+requests |
| 15 | Idiom | EML documents are built with stdlib ElementTree and validated with lxml; parity with R is structural (`ET.canonicalize`), not byte-level | R serializes through libxml2, so whitespace differs while the documents are identical. lxml IS libxml2 — the engine behind `emld::eml_validate` — so accept/reject matches R by construction, and all UUIDv5 identifiers match exactly |
| 16 | Idiom | The KNB adapter speaks the DataONE v2 REST API directly with `requests`; R's `.ms_knb_default_adapter()` delegates to `dataone`/`datapack`. Same fourteen-method boundary as `.ms_knb_required_adapter_methods()`, injected through `set_knb_adapter()` rather than R's `metasalmon.knb_adapter` option, and each environment's JWT is supplied through its own setter — `set_dataone_token()` / `set_dataone_test_token()` — where R reads the `dataone_token` / `dataone_test_token` options | There is no maintained Python `dataone`/`datapack`, and R already bypasses them for the ORE, the anonymous probes, the format registry and the Solr catalog. Four behaviour-preserving consequences of speaking REST directly: the CN base URL is an explicit Python value where R resolves it through `D1Client`; `update_object` uses the spec resource path `PUT /object/{oldPid}` where `dataone` PUTs to `/object` with `pid` as a form field; Python fills `authoritativeMemberNode` in its system-metadata builder because R leaves `.ms_knb_new_system_metadata()`'s `node_id` argument unused and lets `dataone::createObject()` attach it at the upload boundary; and JWT claims are decoded with stdlib base64+json, matching R's unverified local check (the real check is server-side `echoCredentials`), so no PyJWT. **Two additions from the S3 environment port** (metasalmonpy 0.4.0), both consequences of the same REST choice rather than new divergences. (a) `knb_environments` carries two fields `.ms_knb_environment_fields()` does not: `cn_endpoint`, *derived* in `knb_environments._environment_record()` from that environment's own `cn_base_url` rather than declared — so it cannot be switched independently of the resolver and Solr endpoints, which is the property R gets by deriving all three — and `token_setter`, which names the Python setter where R's `token_option` names an option. Both environments carry both, so the "a field added to one environment and forgotten in the other" guard reads the same authority on both sides. (b) R announces a non-durable target with `cli::cli_alert_info()` (`R/knb-publication.R`); metasalmonpy raises a `UserWarning`, because a Python library has no cli message stream and a warning is the idiom a caller can capture, filter or escalate. The text and the trigger are identical. *Retires when:* a maintained Python `dataone`/`datapack` appears (the first four), or metasalmon's own environment registry grows the same two fields (the registry half) |
| 17 | Idiom | The deterministic SDP archive carries its own Python determinism reference (`metasalmonpy-zipfile-1`: radix member order, 2000-01-01 timestamps, 0644, Unix `create_system`, no directory entries, deflate level 9) instead of R's reviewed-`zip`-version guard, and its bytes are not comparable to R's | Row 4 applied to the archive: miniz (R's `zip`) and zlib emit different deflate streams, so byte parity is impossible without vendoring a compressor. R's guard is `.ms_knb_reviewed_zip_versions` in `R/knb-sdp-archive.R` — an allowlist of reviewed versions with a runtime abort, so a compressor change stays a reviewed package change, which matters because the archive checksum is an immutable DataONE PID input. Python keeps that purpose by asserting the reference sha256 in its KNB test fixtures, but has no runtime abort because zlib ships with the interpreter and cannot be pinned per platform. **Twin corrected 2026-08-16:** `PARITY.md` row 17 had described R's guard as a single `zip` 3.0.1 pin; it has been a two-version allowlist since the guard was written |
| 18 | Idiom | Because the archive (row 17), the EML document (row 15) and the ORE document (row 4) differ from R's *bytes*, an end-to-end Python plan for the same SDP yields a different archive PID, resource-map PID and `plan_sha256` than R's | Unavoidable and disclosed, not silent: every algorithm that derives those values is pinned against R by driving the Python planner from R's own member table (R-generated fixtures committed on the Python side). The recovery-manifest JSON and the fingerprint payload are compared as literal bytes; the ORE graph and the SystemMetadata documents are `ET.canonicalize`-equal, not byte-equal — `PARITY.md` row 18's blanket "byte-exact … the ORE graph" overstates that one item, and row 16's wording there is the honest one. A manifest written by one implementation is therefore reviewed and published by that same implementation, exactly as DataONE immutability already requires |
| 19 | Idiom | `publish_sdp_to_knb(confirm = ...)` defaults to `None`, not R's `confirm = interactive()` plus `missing(confirm)` pair | Verified equivalent, not merely analogous: R's `confirm_missing` short-circuit makes the `interactive()` default inert, so an omitted `confirm` aborts in an interactive session too — and both sides demand exactly `TRUE`/`True` (R's `isTRUE()`, Python's `is True`), so a truthy `1` or `"yes"` authorizes nothing on either side. A single `None` sentinel expresses in one place what R needs two halves to guarantee: live mode proceeds only when the caller passed exactly `TRUE` |
| 20 | Ahead (converged) | Canonical SSSOM ordering (curie-map prefixes, mapping-set ids) is codepoint/C in Python; era R (0.1.7/0.1.8) used bare `sort()`/`order()`, so its bytes and manifest order varied with `LC_COLLATE` | **Converged — and one release earlier than the twin claims.** metasalmon adopted C collation at **0.2.0** ("Canonical bytes and identifiers no longer depend on `LC_COLLATE`"), not at 0.3.0 as `PARITY.md` row 20 states; `R/sssom.R` now orders with `method = "radix"` at every site that reaches bytes or the manifest. Current R and Python agree. The interop hazard the row records is live only against **era R (≤ 0.1.8)**: an era-R package written in a non-C locale can fail the Python manifest-ordering check and vice versa, demonstrated both directions |
| 21 | Ahead (converged) | Every Python SDP reader preserves a literal `"NA"`; only the empty field is missing. Era R used readr's `na = c("", "NA")` | **Converged:** `.ms_csv_na_token()` (`R/package-helpers.R`) returns `""` and is the sole token for both readers and the resource writer — metasalmon **0.2.4**'s canonical missing-value contract, on the same rationale ("NA" is a real fisheries gear code). Python forward-ported it early because era behaviour combined with the already-ported reader made a literal-`"NA"` vocabulary row unsatisfiable: Python could not export a package R could read. Residual difference is representation, not the token set — an empty field parses to `NA_character_` in R and to `""` in Python. **S10 chunk C (2026-08-22) gave the token its single authority**: `metadata.csv_na_token()` mirrors `.ms_csv_na_token()`, every canonical writer passes it explicitly (guarded by `tests/test_missing_value_contract.py`), and the EML raw-token audit joined the same contract, closing row 22. The representation half of this row is unchanged: `read_sdp_csv` keeps `na_values=[]` because mapping the token to `NaN` would change the in-memory spelling this row records, not the bytes *(Amended 2026-12-30, hub B-540 and B-541: in a data file with one column, metasalmon writes a missing value as an empty line and metasalmonpy as `""`. The bytes differ, and both packages now read both as a row with a missing value.)* |
| 22 | Interim — **converged at S10 chunk C (2026-08-22)** | Consequence of row 21: until chunk C, Python's `_ERA_NA_TOKENS` (era `("", "NA")`) governed the EML raw-token audit, so that audit modelled era R's parse of a **data resource** while Python's own readers kept a literal `NA` as data. Against current R that split was a **live divergence**, not a dormant one: R's `.ms_eml_add_missing_values()` derives missingness from `is.na(parsed_values)`, and with `na = ""` a literal `NA` cell is not missing — so R accepted a cell that Python rejected as an undeclared non-empty missing token | The retirement condition this row carried since 0.1.7 was executed at chunk C (metasalmonpy PR #15): `_ERA_NA_TOKENS` is deleted and audit missingness is "raw token trims to `csv_na_token()`" — the same contract as every other reader. Every verdict was **measured against metasalmon `main` @ `39818ce`** (2026-08-22), not read from this row, and all five match: a literal `NA` cell with no declared code is **accepted** (data), a padded `" NA "` cell is **accepted**, a whitespace-only cell is **rejected** (undeclared non-empty missing token), a declared code the bytes never contain is **rejected**, and a declared `"NA"` code over literal-`NA` data is **rejected** as "declares missing-value code where the parsed value is not missing" — which is exactly why the era EML/KNB fixtures were unregenerable under the old inputs and had to move with the convergence (both era corpora declared `missingValueCode = "NA"` over era-written bytes; the regenerated `tests/data/eml/` set was cut against R `main` @ `39818ce` via R's own `make_eml_test_sdp()`, and the `tests/data/knb/` pair under the same era v0.1.8 extraction and toolchain with **only** the NA contract moved, its generator first proven byte-for-byte against all 22 unmoved era artifacts — see the fixture `generated_by` notes). The interop hazard this row warned about — packages exchanged with metasalmon ≥ 0.2.4 — is closed. The row stays at its number, per this register's rule, as the record that the era behaviour was era lag rather than a standing choice |
| 23 | Idiom | `trim_ws` is an approximation of readr rather than a transliteration: `skipinitialspace=True` plus a strip of readr's trim characters (space, tab and carriage return) | Until hub item B-521 metasalmonpy stripped a line feed too, which readr 2.2.0 does not do. Narrow enough to document rather than chase. The probed field shapes, the header cases and the beyond-ASCII non-cases (U+00A0, U+3000 left alone) are pinned in the Python reader tests. Until hub item B-664, `PARITY.md` row 23 named one known mismatch: a leading **tab** before an opening quote (`\t"z"\t`), which readr unquotes and pandas does not *(Amended 2026-12-30, hub B-541: in a data file with one column, a blank header is named `Unnamed: 0` in metasalmonpy and `...1` in metasalmon. Two rare files also differ in their rows. A file that has only spaces and no line end gives a column in metasalmon and none in metasalmonpy. Below a blank header, a last line of only spaces or tabs without a line end is a row in metasalmon only. A file with an ordinary header gave no difference in 1,500 random files.)* *(Amended 2027-01-01, hub B-664: a tab before a quote is no longer a difference. metasalmonpy reads `\t"z"\t` as `z` and `\t"x, y"` as `x, y`, as metasalmon does. `tests/test_sdp_csv_reader.py::test_a_tab_before_an_opening_quote_is_read_the_way_readr_reads_it` pins the first, and `tests/test_damaged_csv.py::test_a_tab_before_a_quote_does_not_move_values` the second. A carriage return before the quote still keeps the quotes in metasalmonpy.)* |
| 24 | Idiom | Atomic writes go through a Python-only `atomic_io` module so artifacts land at the umask default mode; R has no counterpart and each writer inlines `writeBin` + `file.rename` | R gets umask behaviour free from `writeBin`; Python's `tempfile.mkstemp()` hard-codes 0600, which would otherwise have shipped owner-only semantic artifacts. The module **measures** the default mode — one throwaway `os.open(..., 0o666)` then `fstat`, so the kernel has already subtracted the umask — instead of mutating and restoring the process umask, which is a per-process race. The mechanism changed at 0.1.7; the deviation (the module exists at all) did not |
| 25 | Gap (closed at the metasalmonpy 0.2.0 rung, 2026-08-17) | Python's `read_salmon_datapackage()` returned every resource column as a string, preserving the raw token; era R type-inferred resources with `readr::read_csv(file_path)` | **Both halves are now closed.** The text read converged at metasalmon **0.2.0**: `.ms_read_resource_csv()` reads with `col_types = list(.default = col_character())`, and the dictionary became the sole type authority. The **typing** half — which this register carried as an open capability gap through 2026-08-18 — closed on the Python side at its 0.2.0 rung: `read_salmon_datapackage()` now converts every dictionary-declared column, keeps the raw token whenever the conversion would not be faithful, and reports the mismatch as a structured validation issue, which is the shape R 0.3.0 has. **Measured against R rather than read off it:** `tests/data/resource_types/r-token-verdicts.json` is the output of driving six R token functions over a 166-token corpus under R 4.5.2, at a read-only extraction of the commit that made 0.2.1 current — **524 non-null verdicts** across the six declared types (integer 227, number 177, datetime 54, boolean 25, date 31, string 10), each asserted in `tests/test_resource_types.py`. **The Kind disagreement is discharged with it.** This row read *Ahead (partly converged)* against `PARITY.md`'s *Gap*, and the hub is the side that moved: with both halves closed the two labels describe a spent difference rather than a live claim, and the twin's is the committed, released text. The storage type Python chose for `integer` is a separate logged decision — row 35. Verified consequence on both sides: a whitespace-padded resource header is trimmed, so Python's `_validate_raw_table` aborts on it exactly as `.ms_eml_validate_raw_table()` does |
| 26 | Idiom | Python's `_is_canonical_rights_url()` expresses R's `httr2::url_parse()` / `url_build()` round-trip test as explicit conditions instead of reimplementing curl's URL normalizer | R's `.ms_license_descriptor()` (`R/package-helpers.R`) accepts a custom rights URL only when it is already in curl's canonical form — unchanged at 0.3.0. Python has no curl URL parser and vendoring one for a licence check is disproportionate, so the same rule is written as the things curl would otherwise change: an `http`/`https` scheme in lowercase, non-empty netloc and hostname, non-empty path, no whitespace, no dot segments, and a `urlsplit`/`urlunsplit` round trip. Verdicts match era R on **21** pinned probe values — 13 accepted, 8 rejected, counted in `tests/test_package_io.py::test_licence_descriptors_match_era_r` (the twin's earlier count of twenty is corrected on both sides; do not re-file it). **Percent-encoding is a measured divergence, not residual risk** (corrected here 2026-08-21): this row used to file it under "exotic normalization … that no SDP licence field has carried", which named the exposure but never said the two sides actually disagree. They do. curl decodes an encoded separator and uppercases hex digits before comparing, so R **rejects** `%2F` and lowercase `%c3%a9` where the Python conditions **accept** both; `%20` and uppercase `%C3%A9` agree. Pinned by `tests/test_package_io.py::test_percent_encoded_rights_urls_are_a_documented_divergence`, so it is a verified boundary with a named test — the same upgrade row 23's tab-before-quote shape got, and for the same reason: a residual-risk sentence with no test decays into an assertion nobody can check. Python is the **laxer** side, so the failure mode is a rights URL Python accepts and R rejects. The other half of the old phrase is still true and still unmeasured: **no probe on either side carries an IDN host**, so say unprobed rather than low-risk |
| 27 | Idiom (era lag; converged at S10 chunk A) | The SDP profile version is resolved through `sdp_schema.sdp_profile_version()` in metasalmonpy (re-exported as `metadata.SDP_PROFILE_VERSION`); R resolves it through `.ms_sdp_profile_version()` | The single-source-of-truth property matches on both sides, and each earlier retirement condition on this row was discharged in turn: the 0.1.7 constant became a read of the vendored bundle at 0.1.8 (how that bundle is read is row 30), and the mechanism gap closed at metasalmonpy's 0.2.0 rung when `sdp_schema.load_sdp_schema()` matched R's remote-first loader (registered as row 38). What remained was one number stamped from two different spec eras by the same mechanism: R 0.3.0 declared `sdp-0.3.0` while metasalmonpy still emitted `sdp-0.2.0` into `dataset.csv$spec_version` and `datapackage.json`'s `sdp.specVersion` — correct for its parity claim, era lag rather than a standing choice. **Converged at S10 chunk A (2026-08-22):** the vendored Python bundle was swapped to a verbatim copy of the upstream `sdp-0.3.0` tag — byte-identical to metasalmon's vendored copy — in the same change that moved `SDP_SPEC_TAG`, so both implementations now stamp `sdp-0.3.0` from the same bundle through the same mechanism. The row stays at its number as the converged record of the era lag |
| 28 | Idiom | The UTF-8-locale memberships of R's TRE-resolved `[[:space:]]` / `[[:cntrl:]]` are enumerated once in metasalmonpy's `metadata` module (`R_SPACE_CLASS`, `R_CNTRL_CLASS`) and imported by its `eml`, `sssom` **and `sdp_methods`** modules; **metasalmon consolidated the other way** — one shared *predicate*, `.ms_absolute_iri_shape()` in `R/iri-predicates.R`, called by the SDP-extension, EML and SSSOM validators, rather than one shared character class. Three regex literals over one class there; one predicate here | The enumeration is the load-bearing part, and duplicating it is how the Python `sssom` module drifted from `eml` in the first place. **This row's Difference cell said "R re-writes the POSIX class at each call site" until 2026-08-24; that described R before the post-0.3.0 consolidation**, which is exactly the drift a register exists to prevent — its own Why cell had contradicted it since the fix landed, and metasalmonpy's 0.4.0 audit is what noticed the two halves disagreeing. The consolidation was backlog #85: `.ms_sdp_extension_is_absolute_iri()` applied `perl = TRUE` to the same `[^[:space:]]` shape `R/eml-export.R` ran under TRE, which made it **laxer** — PCRE's `[[:space:]]` is ASCII-only, so it had been accepting U+3000 and U+1680 where EML and SSSOM rejected them — and dropping `perl = TRUE` closed that. **Under UTF-8, the named absolute-IRI paths agreed**, verified with those exact codepoints: `sdp_methods._is_absolute_iri`, `eml._ABSOLUTE_URI_RE` and `sssom`'s two patterns all reject them, and `measurement_decompositions._ABSOLUTE_IRI_RE` deliberately accepts them, mirroring R's narrower ASCII-classed decomposition validator character-for-character. **B-137 (2026-09-30):** R's shared absolute-IRI predicate still uses TRE, but now adds the non-ASCII UTF-8-locale members of `R_SPACE_CLASS` explicitly. TRE's `[[:space:]]` shrinks to ASCII under `LC_CTYPE=C`; the supplement makes that predicate's verdict match Python's there as well as under UTF-8. This is a correction to the earlier claim that TRE alone supplied those members in every locale, not a change to Python's runtime class. **B-432 (2026-10-08):** the "one shared predicate" above was not the whole of R's SSSOM path: the direct reference parser in `R/sssom.R` (`.ms_sssom_validate_reference()`, `.ms_sssom_is_unambiguous_uri()`) kept its own `[[:space:]]`, so under `LC_CTYPE=C` it accepted U+3000 inside a reference that Python's `sssom` patterns reject. R now also has one shared *class*, `.ms_iri_space_class` in `R/iri-predicates.R`, which the predicate and that parser both build from, so the R side is one class and one predicate over it; Python's side is unchanged. **Retirement condition:** re-enumerate these constants against R whenever the effective whitespace or control membership changes, including a switch to `perl = TRUE`; PCRE's POSIX space class is ASCII-only, while the measurement-decomposition validators deliberately keep an ASCII class on both sides. **This row was also wrong to say "Python mirrors no such function"** — see row 33 |
| 29 | Idiom | The `reproducibility/manifest.json` provenance block names `metasalmonpy.write_sdp_reproducibility_manifest` + its version; R names its own. Each validator accepts either implementation's provenance | The row-11 honest-provenance ruling applied to the 0.1.8 reproducibility manifest, and the byte claim holds: for the same declared artifact set the two manifests differ **only** in those two provenance values — profile string, radix `path` ordering, `sha256`, `size_bytes` and the JSON encoding all match, because `jsonlite::toJSON(pretty = TRUE)` and `json.dumps(indent = 2)` agree on two-space indentation. Pinned from R fixtures, not asserted: `tests/test_reproducibility.py::test_manifest_bytes_match_r_apart_from_provenance` swaps the provenance object back and demands R's exact bytes, over a committed v0.1.8 fixture whose own sha256 is checked. **The one-way half of this row is discharged** (post-0.3.0, backlog #88): R's validator had the writer half of the ruling and not the read half, so a Python-written manifest was rejected — and via `R/knb-publication.R` that blocked KNB publication of any Python-written SDP, not only direct validation. R now accepts both writers, verified by driving metasalmonpy 0.1.8's writer over a tree R had written a manifest for and validating it in R. **Both sides now have one owner for the accepted set, and the claim that only R did is stale as of 2026-08-24**: this row said "Python still keeps a `_ACCEPTED_PROVENANCE` dict per module", which was true when written and false after metasalmonpy's 0.4.0 port hoisted the table into `provenance.py` — its `tests/test_provenance.py` now fails if any of the three modules regrows the dict, the mirror of the structural guard `tests/testthat/test-provenance.R` runs here. The same port fixed the *other* half of R's 0.4.0 version-typing entry: metasalmonpy's reproducibility reader coerced the version with `str()`, so a JSON number, boolean or array passed as a version, and it now demands one non-blank string through the shared `provenance.version_ok()`. metasalmon's 0.4.0 NEWS said "both Python readers already" rejected those, which was true of `measurement_decompositions.py` and not of `reproducibility.py`; that entry now carries a dated correction. A plain row-11 sibling now |
| 30 | Idiom | `sdp_schema.sdp_profile_version()` line-scans the vendored `sdp.rules.yaml` for its one top-level `version:` scalar; R parses the document | Core dependencies stay pandas + requests, and pulling PyYAML in for one scalar is disproportionate (it stays in the `[eml]` extra, row 14). The document is machine-generated by `smn-data-pkg`'s `scripts/generate_artifacts.py` and has carried `version:` as a plain top-level scalar in every published version, and the scan **raises rather than guessing** when the key is absent, so a format change surfaces as an error and not a silently stale version. Worth stating from this side: R's full parse is not the stylistic half of the difference. `.ms_load_sdp_schema()` (`R/schema-helpers.R`) needs the whole bundle anyway, and it **cross-checks** `rules$version` against the profile's `sdp:version`, aborting when they disagree — a bundle whose two halves declare different versions is rejected. A line scan cannot make that check and Python makes it nowhere else, so the narrow reader also trades away an internal-consistency guard, not just a dependency. **The core-deps property is now enforced rather than asserted** (amended 2026-08-17): this row claimed a property with nothing checking it, and the 0.1.8 milestone broke it in the same stream that wrote the row — see row 34. Two enforcement points, and both are on the Python side only, because `yaml` is a hard `Imports` dependency in metasalmon's `DESCRIPTION` and there is no property here to protect. `tests/test_knb_publication.py::KnbCoreDependencyTests` blocks `yaml` from `sys.meta_path` so the property fails in a *developer's* environment, where the extra is normally present; it also evicts cached `yaml*` entries from `sys.modules`, without which a `sys.meta_path` finder is inert against an already-imported module, and `test_the_blocker_actually_blocks` guards the guard. **The CI half of this row's complaint is discharged** (2026-08-21). This register objected that the twin named a `core-deps` job that did not exist — there was one `python` job in `.github/workflows/parity.yml` installing `[test]`, so the core-deps run existed only by accident and the broad run the wording implied existed nowhere, leaving 94 extras-gated tests with no CI at all (backlog **#92**, fixed by metasalmonpy PR #12). That job is now a **two-leg matrix** — *core dependencies only* (`.[test]`) and *with `[eml]` and `[context]` extras* (`.[test,eml,context]`) — running an identical step list, each leg asserting its own dependency configuration before it runs anything (`yaml lxml openpyxl pypdf xlrd` absent on one, present on the other). The verification step is the load-bearing part: without it a typo in the extras list turns the second leg into a second core-deps run and the job stays green under a name describing coverage it had stopped providing. `PARITY.md` row 30 now describes what CI does and keeps the old overstatement marked as such; **do not re-file the job-name correction.** **Retirement condition, replaced at the 0.2.0 rung because the old one was *wrong* rather than merely reached:** "the day the mirror needs any *other* field of `sdp.rules.yaml`" was met almost immediately — the remote loader needs the document's `profile` as well as its `version`, and it is reached from `write_salmon_datapackage()`, which must stay core-deps-safe, so obeying the old condition would have broken the very property this row claims (row 34's failure mode exactly). The scan was generalised from one key to any top-level scalar instead. The honest condition is: **replace it with a full parse when metasalmonpy needs a nested or structured field of `sdp.rules.yaml`, or when PyYAML becomes a core dependency for an unrelated reason** — until then a full parse costs the core-deps property and buys nothing. *(Amended 2026-12-23, hub B-463: the first half of that condition was met and is withdrawn. Validation in metasalmonpy now needs a nested field, the `id` of each item under `rules:`, and validation is on the core path, so the scan was extended to the rule ids. It raises `SdpSchemaError` on a layout it cannot read, and `tests/test_sdp_rule_dispatch.py` there holds its result to PyYAML's on the vendored file and on eleven other layouts. When the settings select another schema with source `auto` and metasalmonpy cannot read a file of it, validation says that the bundled schema was used instead: a warning, and an error under `require_iris=True`. metasalmon reads more layouts, such as flow style, and falls back without a message when it cannot read one. What remains of the condition: PyYAML becomes a core dependency for an unrelated reason.)* |
| 31 | Idiom (stricter) | `apply_semantic_suggestions(strategy = "llm")` requires the frame to carry `llm_selected`, `llm_decision` **and** `llm_confidence`, and applies only rows with `llm_selected` truthy *and* `llm_decision == "accept"`; R requires only `llm_selected` and filters on it alone | Pre-existing and previously unregistered. Equivalent on any frame the pipeline produces, and R is the reason why: `.ms_llm_validate_assessment_response()` (`R/llm-semantic-helpers.R`) ends with `if (!identical(decision, "accept")) selected_index <- NA_integer_`, so a non-accept decision can never carry a selected index, and `llm_selected` (`R/semantic-suggestions.R:1152`) is derived from that index. R already guarantees the invariant Python re-checks. The two differ only on a **hand-built** frame that sets `llm_selected` without an accepting decision — R applies it, Python refuses rather than writing an unreviewed IRI into the dictionary — and on column presence, since R needs only the one column while Python demands all three. Both are safe directions for a mirror to err in, but neither is a behaviour metasalmon has |
| 32 | **Gap (open, no milestone owns it) — the ordering half closed 2026-08-17, in R** | Two separable claims lived in this row and only one of them was ever Python's. **(a) Still open, Python-side:** `_score_and_rank_terms` (`term_search.py:955`) has **no counterpart to R's ranking-profile system** — no `ranking_profile` argument, no `.merge_ranking_profile()`, no `.ranking_profile_defaults()`, every tunable hardcoded. A **separate Python-side defect** sits on the same surface: `benchmark_term_ranking_fixtures(profiles = ...)` is exported on *both* sides, but Python binds each profile to `_profile` and never passes it to the scorer, then echoes the profiles back in its result — benchmarking two profiles returns two identical summary rows under different names, so the one exported surface for comparing profiles silently reports every profile as equivalent. That defect **stays Python-side**. **(b) Closed, and it was R's defect, not a Python gap:** the two implementations ranked the same candidates in different orders — R put `gcdfo` above `smn`, Python the reverse. Brett ruled 2026-08-17 that **metasalmon should rank `smn` above `gcdfo`, that metasalmonpy is right, and that R is the side that changes** — the first application of the amended mirror contract, *"if the Python implementation got it right, update metasalmon"*. Fixed here post-0.3.0: `role_boost` had given `gcdfo` 1.3 against `smn`'s 1.7 for `variable`, `entity` and `method`, leaving a 0.5 preference margin that the ordinary per-candidate bonus stack (0.2 label overlap plus 0.4 cross-source label agreement) overturned; `gcdfo` is now a flat 1.0 in every role and the base weights are `smn` 1.2 / `gcdfo` 1.0 | **Not an idiom, and the two halves have different owners.** The gap half predates the 0.1.6 parity claim, was never registered, is **not in any S10 rung's scope**, and backlog #87 carries it. The ordering half was confirmed by **measurement rather than by reading** on 2026-08-17: driving `.score_and_rank_terms()` over six tie-heavy candidates under four input permutations returned one fixed order on each side (so 0.2.1's determinism property holds on both) but **not the same order**. After the R fix that same differential returns the same order *and the same scores* on both sides (`smn` 2.75, `gcdfo` 2.65), and R's `base_source_weight` now matches Python's map value-for-value. Pinned here by `tests/testthat/test-smn-outranks-gcdfo.R`. **(c) The guard split closed here 2026-08-24, and this is the second time the port ran R-wards.** metasalmonpy's 0.4.0 work made its ranking tables reachable — `term_search.ROLE_BOOST` / `.BASE_SOURCE_WEIGHT` hoisted to module constants — so `tests/test_role_contract_guard.py` checks all seven surfaces of the role contract in one file, and `PARITY.md` row 32 records that its guard "is no longer six-of-seven". metasalmon's was still split: `tests/testthat/test-role-contract-guard.R` claimed six, `role_boost` was checked over in `tests/testthat/test-smn-outranks-gcdfo.R`, and `AGENTS.md` had carried a dated correction saying so since 2026-08-18. R has now consolidated on the same behaviour. **Convergence, not a new divergence — with one deliberate structural difference, recorded because the mechanism genuinely differs and an undocumented difference is a contract violation even when the difference is fine.** Python *hoisted* because its table was an inlined dict literal inside the scorer with nothing enumerable to assert against; R *reads in place*, because `.ranking_profile_defaults()` already returns the table as a named list and is the merge base for the `ranking_profile` override system this row's half (a) says Python lacks. Hoisting in R would have created a second copy of the authority, which is exactly the drift Python then needed `test_the_role_boost_table_is_the_one_ranking_uses` to rule out — and *that* test did port, as an R pin that `.score_and_rank_terms()` still merges `.ranking_profile_defaults()`. Two consequences for whoever closes half (a). Python's `test_the_ranking_profile_system_is_still_absent` tripwire fires when the profile system lands, and its instruction is to re-point the seventh-surface check at the profile table — at which point Python's guard reads the same shape R's reads today, and the hoisted constants become the second copy. And R's consolidation found **two** gaps rather than one: surface 5, the deterministic validators, had never been checked on the R side at all (Python's `test_the_deterministic_validators_cover_the_evidence_gated_roles` had it), and `sources_for_role()` had no fall-through check where Python's `test_sources_for_role_serves_every_bundle_role` did. Both ported R-wards in the same change, so the "first six" figure `AGENTS.md` used was itself an overstatement by one. The remaining hardcoded-value differences are real but no longer known to change order: the unknown-source fallback still differs (Python 0, R 0.1); **role boosts** still differ for the non-salmon sources (e.g. `variable`: R `nvs` 1.0 / `ols` 0.4 / `zooma` 0.4, Python `nvs` 0.6 / `ols` 0.2 / `bioportal` 0.4) and R alone carries a `statistical_modifier` entry; the **vocabulary bonuses** differ in both magnitude and gating (R applies `host_bonus` 0.8 / `slug_bonus` 0.8 / `label_pattern_bonus` 0.4 *only inside* the role-preferences branch, Python adds 1 / 1 / 0.5 unconditionally); and R's `backend_score` term has no Python counterpart, except as amended next. The vocabulary bonuses can change the first term: as the property of "salmon migration count" R leads with `smn:Abundance` and metasalmonpy with `smn:MainstemPhase`. **Amended 2026-12-23 (hub B-464, the metasalmonpy half of B-119):** `backend_score` now has a counterpart there for one kind of search, a variable or property search of smn and gcdfo whose query names a count, a number, an abundance or spawners. Those terms get R's match score, R's `match_type` and R's count bonus for the label (`.count_like_query_bonus()`), value for value. **Amended 2026-12-31 (hub B-605):** in every other search of smn and gcdfo, a term there whose label is the query gets R's 3 points and the type `label_exact`, and the other parts of R's score are still absent. The other differences in what a search returns are listed one by one in row 32 of metasalmonpy's `PARITY.md`, which is their one home. With all but two of them switched off in R, 190 of 192 searches of the published smn and gcdfo return the same terms with the same order, scores, hints and match types, and the other two differ only by the vocabulary bonus above. **One difference is deliberate:** R gives the count bonus to the terms of every source, and metasalmonpy only to smn and gcdfo terms. With the default sources R therefore leads a property search for "spawner count" with ZOOMA's "foam row count", and metasalmonpy leads it with `smn:Abundance`. The cost there is that a weak smn or gcdfo match can outrank another source's exact one. Pinned by its `tests/test_variable_property_roles.py`. That difference retires when R's bonus is limited the same way (B-478). **Retirement condition:** `_score_and_rank_terms` takes a profile argument merged over a Python `.ranking_profile_defaults()` whose values are read back from the R release being claimed, `benchmark_term_ranking_fixtures` actually threads `profiles` through, and the differential fixture stays pinned to a shared order — until then, treat any Python ranking result beyond the pinned `smn`/`gcdfo` order as unpinned against R |
| 33 | Gap — **discharged at S10 chunk A (2026-08-22)** | `_is_absolute_iri()` in metasalmonpy's `sdp_methods.py` — whose docstring names `.ms_sdp_extension_is_absolute_iri` as the thing it mirrors — matched whitespace with Python's `\s` instead of importing `metadata.R_SPACE_CLASS`: row 28's drift a second time, in the one extension module that never imported the constants. Measured on R 4.5.2: against R post-#85 the two engines disagreed on exactly 8 codepoints (U+001C–U+001F, U+0085, U+00A0, U+2007, U+202F), Python rejecting every one where R accepts | **The retirement condition is met**: `sdp_methods.py` builds `_ABSOLUTE_IRI_RE` and `_HTTP_AUTHORITY_RE` from `metadata.R_SPACE_CLASS` exactly as `eml.py` and `sssom.py` do, and `tests/test_sdp_methods.py::test_absolute_iri_shape_uses_r_tre_whitespace` pins the 12-codepoint membership — re-verified by driving `.ms_sdp_extension_is_absolute_iri` on metasalmon `main` (`e02111a`) over the same probes, 12/12 agreeing (was 8 disagreements). This row's own text said it is **deleted rather than converged** once discharged; deletion has to happen in both registers in one coordinated change, because `check-parity-registers.py` fails on a number present in one register only and the two registers live in different repositories — so both registers carry this discharge text until a coordinated deletion lands. Twin: `PARITY.md` row 33, which records the same state |
| 34 | Idiom | The two reviewed-ledger **binding** assertions live in the publication preflight (`_require_review_ledger_binding`, called once from `_build_plan`), not in the artifact-inventory helper. R keeps them inside `.ms_knb_sdp_artifact_paths()` (`R/knb-publication.R:311-315`, `:328-332`) next to the inventory that produced them | **R's layout encodes a constraint R does not have.** `yaml` is a hard `Imports` dependency here, so reading the EML mapping sidecar from inside the inventory costs metasalmon nothing; in Python PyYAML is in the `[eml]` extra, and mirroring the layout literally made the deterministic SDP archive — otherwise pure pandas + `zipfile` — require that extra to build. Eight of `KnbArchiveTests`' eleven methods traverse the sidecar read. Parity is behavioural, not literal (Brett, 2026-08-15), and nothing about the inventory ever needed the mapping: which ledger is published is decided by what is on disk, identically on both sides. Narrower than it sounds — only the *mapping*-binding pair moved. The manifest-declares-the-canonical-ledger assertion (R `:306-310`) and the neither-ledger error stayed in the inventory helper on both sides, deliberately, so a package with no ledger at all still reports R's "requires a reviewed semantic-selection ledger" message rather than a binding complaint about a file that does not exist. **Three claims in `PARITY.md` row 34 need trimming from this side.** (a) "Behaviour is unchanged for every reachable caller" holds for accept/reject but **not for error precedence**: the binding check now runs before the inventory's required-artifact check, so a package that is both missing `metadata/codes.csv` and carrying a wrong `semantic_review.path` reports the binding message in Python where R reports `KNB publication requires canonical SDP artifact(s)`. No test on either side covers that ordering. (b) "Earlier than R fires them" is true but not the distinguishing fact — R also fires before a byte is staged (inventory at `R/knb-sdp-archive.R:326`, staging not until `:393`). The real difference is program position: Python fires before branch dispatch, R inside the archive writer or inside `.ms_knb_sdp_artifact_objects()`. (c) The eight archive tests were not "removed from core-deps coverage" — they would have **failed red**, which is a better outcome than the phrase suggests. **Do not move the assertions back into the inventory helper**; `KnbCoreDependencyTests` exists to fail when someone does |
| 35 | Idiom | A dictionary-declared `integer` column reads as pandas `float64` in metasalmonpy, not as nullable `Int64`; `number` reads as `float64` too | metasalmon reads both with `readr::col_double()` and says why at `R/dictionary-helpers.R:650`: `col_integer()` silently `NA`s values past 2^31, and `.ms_canonical_value_tokens()` renders integrally either way. `Int64` would not have *that* defect, and **that is the problem** — it is exact past 2^53 where a double is not, so an `Int64` column would accept `9007199254740993` while metasalmon reports it as beyond exact numeric precision. R's own reader makes the same trade explicitly: `.ms_convert_declared_tokens()` (`R/package-helpers.R:2450`) parses with `readr::parse_double` and keeps the raw token as ground truth *because* every collector is lossy in some direction. Choosing the better numeric type would have bought the two implementations disagreeing about which packages are valid. `float64` keeps every mismatch verdict identical — measured token-for-token over the 524-verdict corpus row 25 describes — and the raw token survives either way, so nothing is lost that the dictionary did not already declare. Consequence a caller sees: re-inferring a declared `integer` column with `infer_value_type()` answers `"number"`; every other declared type round-trips exactly. **This number is metasalmonpy's, committed and released at its 0.2.0 rung — it is why the hub's validator row moved to 41**, on the row-29 precedent. **Retirement condition:** revisit only if metasalmon stops using `col_double()` for `integer`; the two choices must agree, because the fidelity check is defined against the storage type |
| 36 | Idiom | Typed resource columns are written with the shortest round-trip decimal in **plain** notation (`resource_types.render_resource_frame`); metasalmon writes resources with `readr::write_csv()` (`R/package-helpers.R:185`), whose double formatter sometimes chooses a scientific form | Row 4 applied to a data resource. readr's writer is vroom's C++ shortest-representation formatter with a `%.17g` fallback: `1e15` stays `1e15`, `1.5e15` becomes `15e14`, `0.00015` becomes `1.5e-4`. Reproducing those bytes is the same class of impossibility as the `zip` and libxml2 formatters. What metasalmonpy emits instead is **metasalmon's own canonical rendering** — `.ms_format_number_token()` (`R/dictionary-helpers.R:992`): plain notation, the shortest of 15/16/17 significant digits that round-trips, `decimal.mark = "."` because the token is a comparison key and must not follow `getOption("OutDec")`. That is the token R's own validator compares code values with, so the *values* are identical, and the bytes agree wherever readr also picks plain notation. *(Corrected 2026-12-25, hub B-583: this row said that both readers parse both forms. metasalmonpy 0.6.3 refuses a number that readr writes with 17 digits, such as `1.4748000000000001`, and so did metasalmon. metasalmon accepts it since B-583, and metasalmonpy since B-584. Measured on 317,840 texts on 2026-12-30: no text that readr wrote has another verdict in the two packages.)* **The plain text of a whole number from 10^28 differs.** *(Corrected 2027-01-01, hub B-592 and B-594: this row gave 10^16 as the limit, and said that metasalmon ends such a text with zeros.)* metasalmon writes each digit of the number. metasalmonpy does so below 10^28, and from there it writes the first 28 digits and then zeros. So 1e23 is `99999999999999991611392` in both. Measured on 2027-01-01 with the two functions: 150,000 numbers between 0 and 10^6, 20,000 very small ones down to 10^-300, 20,000 whole numbers below 10^16 and 20,000 from 10^16 to 10^28 have the same text in both. Of 20,000 whole numbers from 10^28 to 10^40, 19,590 have another text. Below 10^16 the two differ only in the last digits of 24 powers of two and of 420 of 20,000 subnormal numbers. metasalmonpy refuses its own text for 1e23 and for most numbers from 10^28 (hub B-593). Measured over a package covering `100000`, `0.1`, `1234567890123456`, logicals, dates and datetimes: every byte matches (`tests/test_typed_roundtrip.py`). **The retirement condition is a CI experiment, not "none foreseen"** (changed 2026-08-21, in both registers). `PARITY.md` row 36 read *"none foreseen; it would take metasalmon adopting a documented, platform-independent CSV number format"* — a condition that assumes away the thing the row itself doubts. The `%.17g` fallback is platform-dependent, and **metasalmon's own source records a disagreement in that neighbourhood**: `R/dictionary-helpers.R:899` notes that near the subnormal boundary macOS cannot round-trip `1e-300` through any of 15..17 significant digits while Linux can, and that `readr::parse_double()` disagrees with `as.numeric()` there — which is why the R normalizer treats any token whose absolute exponent exceeds 290 as unrepresentable everywhere rather than asking the platform. That is row 40's shape exactly: a claim that reads as correct on the platform everyone develops on. **Retirement condition:** regenerate `tests/data/resource_types/r-package/` — the committed R-written fixture the byte comparison runs against — with the same metasalmon commit on **Linux**, and diff it against the committed copy. If the resource bytes are identical, this is a permanent Idiom *with evidence* and says so; if they differ, it stops being a formatting idiom and becomes an R-side determinism defect on the row-40 pattern, owned by the hub. Until that run exists, read "every byte matches" as a **single-platform** result. *(Amended 2026-12-23, hub B-463: metasalmonpy leaves a column of dtype `object`, or a categorical of text or numbers, to pandas, so an `object` column of `True`, `False` and a gap is written `True` where readr writes `TRUE`, and a whole float among text `1.0` where R has `1`. A categorical of booleans is written `TRUE`. Its metadata CSVs are left to pandas in the same way, so a title that is the number 2019.0 is `2019.0` there and `2019` in R. Its `datapackage.json` holds that text, where metasalmon holds a number or a boolean. Pinned by its `tests/test_sdp_rule_dispatch.py`.)* |
| 37 | Inapplicable (escape half) — redaction half **converged at S10 chunk F, 2026-08-22** | `.ms_cli_escape()`, `.ms_cli_bullets()` and `.ms_abort_external()` (`R/cli-safety.R`) have no Python counterpart; `.ms_redact_secrets()` is mirrored as `text_safety.redact_secrets()`, which since chunk F is metasalmonpy's **only** redactor, exactly as `.ms_redact_secrets()` has been R's only redactor since 0.2.5 | The escape half exists because cli interpolates every element of a condition message as a glue template — the 0.2.0 P0-6 defect, where a provider error containing `{Sys.getenv("OPENAI_API_KEY")}` printed the key and an unbalanced brace replaced the message with a parse error. Python has no such layer: an exception message is a finished string and `str.format`/f-strings reach only templates the package itself writes, so escaping external text there would mangle it rather than protect it. `tests/testthat/test-cli-safety-guard.R` enforces the R half and has nothing to enforce on the other side. The **redaction** half is mirrored exactly, including its placement rule — apply where external text is *captured*, not where it is displayed, because text stored on a returned tibble or written to a CSV outlives any message. **The two era-lag facts this row stated from this side on 2026-08-21 are both discharged** (S10 chunk F, metasalmonpy PR #19, merged 2026-08-22), and they closed on exactly the terms stated: (a) metasalmon has had **one** redactor since **0.2.5**, and metasalmonpy now does too — `knb_publication._redact` is **deleted**, its three call sites (`_abort_safe`, the live-adapter warning wrapper, the DataONE REST error path) route through the shared function, and `tests/test_text_safety.py::test_exactly_one_redactor_exists` is the standing guard against a second implementation reappearing; (b) `_CREDENTIAL_NAME` adopted 0.2.5's **structural** rule — `[a-z0-9]+[_-]token(?![A-Za-z0-9_])`, any qualified name whose final segment is `token` — closing the split where `dataone_token` was redacted while `dataone_test_token` and `knb_staging_token` leaked **at rest**, which was the one place in this row where the lag had a security shape. `max_token_count`/`total_tokens` still survive; `dataone_token_v2` is now deliberately **unmatched**, adopting R's recorded trade (that verdict flipped on the Python side from redacted to left alone); the separator whitespace class was aligned to R's PCRE `[[:space:]]`. **Convergence was measured, not asserted:** a 31-string adversarial battery — credential headers, cookie jars, serialized JSON credentials, qualified staging and production tokens, token-count diagnostics, JWTs, `sk-` and `AIza` keys, URLs with query-string keys, prose decoys — is **byte-identical** between `redact_secrets()` and `.ms_redact_secrets()` on metasalmon `main` @ `794647a`, against exactly the three divergences named above before the chunk. One observable output changed with the consolidation, exactly as in R at 0.2.5: an `Authorization: Bearer …` line is redacted as a whole credential-header line rather than only its Bearer payload. The era `expected.json` `redact_*` helper values retired with the deleted function they pinned. **Retirement condition:** the *Inapplicable* half **never retires** — Python is not going to grow a glue-template layer, so there is nothing to converge on and the row stays as the record of why. The redaction half's condition (delete `knb_publication._redact`, route its call sites through the shared function, adopt the structural final-segment rule) **is met**, and survives as the one-redactor guard test |
| 38 | Idiom (converged at S10 chunk A; diverged again 2026-09-27 at B-198; **source defaults converged after Python #76 on 2026-10-06**; **diverged again at B-443, owed as B-444**; **converged again at B-444, 2026-12-12**) | **Historical era comparison, before the later pin advances:** metasalmonpy's remote schema loader defaulted its base URL to the upstream **`sdp-0.2.0`** tag; metasalmon's `.ms_default_sdp_schema_base_url()` (`R/schema-helpers.R:87`) defaults to the **`sdp-0.3.0`** tag. **Source verification after the Python #76 merge (2026-10-06): both defaults name the `sdp-0.3.2` tag; the two manifests bind the same eight-file bundle to commit `6806319c6e88d14064688be7f981e8735269c558`.** [amended 2026-12-07, B-443: from metasalmon pull request 295's merge, R's default names the `sdp-0.3.3` tag and its manifest binds commit `466d3e821160118424c3d8c81a36a368ee5d6d57`, while metasalmonpy's `SDP_SPEC_TAG` (`sdp_schema.py:68`) and `data/sdp-bundle-manifest.json` still name `sdp-0.3.2`, measured on metasalmonpy `main` at `fcc9a9e`. B-444 moves them.] [amended 2026-12-12, B-444: metasalmonpy pull request 126 (merge `c62a3f8`) moved `SDP_SPEC_TAG` and `data/sdp-bundle-manifest.json` to `sdp-0.3.3`, binding the same eight files to commit `466d3e821160118424c3d8c81a36a368ee5d6d57` with the same SHA-256 values as metasalmon, so both defaults name the same tag again.] | Both defaults named the same release tag from Python #76 until B-443 [amended 2026-12-07: this read "now name"], and named it again at B-444 (2026-12-12) [amended 2026-12-12]. What each default names now is the generated `sdp-pins` table in the release index of [`roadmap.md`](roadmap.md) [amended 2026-12-12: added when that table became the one home of the pin]. **Historical rationale for their earlier different refs:** Same mechanism, different ref, because the two packages claimed different spec eras — and **both sides pin a tag; neither follows a branch** (corrected here 2026-08-21: R advanced from tracking `main` to a tag pin in commit `e6a7209`, with the reason in the source — tracking `main` meant every upstream spec release broke networked loads, because `sdp-0.3.0` deleted `methods.schema.json` and the remote fetch 404ed). The two implementations reached the pin independently and from opposite directions. Nothing is locked away on either side: `METASALMONPY_SDP_SCHEMA_BASE_URL` / `set_sdp_schema_base_url()` and R's `metasalmon.sdp_schema_base_url` option name any ref or host, and Python reads both the source and the base URL at **call** time rather than at import. **Converged at S10 chunk A (2026-08-22):** the Python pin moved to `sdp-0.3.0` in the same change that swapped the vendored bundle — the two must never name different spec eras — and the defaults are now identical: `.ms_default_sdp_schema_base_url()` and `DEFAULT_SDP_SCHEMA_BASE_URL` both name the upstream `sdp-0.3.0` tag (true from 2026-08-22 until B-198). This is row 27's cross-reference discharged rather than open. **Still open, and not decided here:** R's pin, Python's pin and Python's vendored bundle are three copies of one spec-era fact across two repositories, each advanced by hand; whether that stays three hand edits or becomes one derived value is a question nobody has ruled on. **Diverged again 2026-09-27, one-sidedly, and owed as a port rather than as a new row** (hub item B-198). `sdp-0.3.2` is the first smn-data-pkg release carrying the Q-51 ruling, and Brett ruled on 2026-09-23 that the pin names a release tag rather than a commit. R's pin moved to that tag in the same change as a re-vendor of all eight files its loader reads, which `inst/extdata/sdp-bundle-manifest.json` records with their SHA-256, and B-199 covers metasalmonpy’s corresponding move. The merged Python #76 source supplies the same tag and bundle; B-199’s formal landed record belongs with its queue closeout. It did not land in the same stream because a hub claim covers one branch in one repository. What differs during the window, measured 2026-09-27 against metasalmonpy `main` `acfdf30`: the two bundles differ in `dataset.schema.json` (the temporal pattern, its descriptions and `sdp:examples`, the licence now recommended rather than required, and one `example`), in the profile's `sdp:version`, and in `sdp.rules.yaml`'s `version`; the `sdp-0.3.0` rules metasalmonpy's online loader reads also differ in comments and two rule descriptions, while every rule id and severity is the same. So a package R writes declares `sdp-0.3.2` where Python's declares `sdp-0.3.0`; R's strict validation accepts a blank licence where Python's still refuses one, because each reads `constraints.required` from its own bundle; and the hint each prints for a bare placeholder in a temporal field or in `license` differs, because both take it from the schema description. Neither implementation reads `constraints.pattern` yet (B-204, B-205), so the temporal pattern changes no validation outcome. The two defaults must name the same ref, so B-199 pins `sdp-0.3.2` as well. The `PARITY.md` in merged Python #76 records the source divergence and convergence. The actual merged Python pin and eight-file manifest agree with the existing R tag and bundle. **Diverged again at B-443, one-sidedly, and owed as a port rather than as a new row** (2026-12-07). R's pin and bundle moved to `sdp-0.3.3`, a patch release that changes no rule, constraint or required field; what a user sees differ until B-444 lands is in the port section's B-443 entry. *Retires when:* both defaults name the same ref again. **Met at B-444 (metasalmonpy #126, merged 2026-12-12).** The row stays at its permanent number as the record of each divergence and convergence, as rows 40 and 41 do. |
| 39 | Gap (open — folded into row 32, no milestone owns it) — **the merge half closed with metasalmonpy #54 (hub B-363), 2026-09-26** | metasalmon **0.2.1**'s tie-break fix touched nine ordering sites; **one has no Python counterpart** — `.apply_embedding_rerank()` (`R/term_search.R:1963`, opt-in through `METASALMON_EMBEDDING_RERANK`, adds an `embedding_score` column). metasalmonpy has no rerank stage. *(Amended 2026-09-25, hub **B-363**, the twin of the same amendment to `PARITY.md` row 39. Until then this row named a second absent site, `.ms_merge_semantic_target_candidates()` (`R/semantics-helpers.R:187`), and said metasalmonpy had no retry pass. Both halves had gone stale: metasalmonpy's LLM review path has retried a `retry_search` for some time, and its merge sorted on score alone and deduplicated on `source, iri, label`, so the site was present and **un-fixed**, which is the overstatement this row exists to prevent; the S16 execplan measured that on 2026-09-25 (§0.6). metasalmonpy #54 ports the merge: the same seven keys in C order, deduplicated by this package's candidate identity, capped at `max(1, max_per_role)`, with the pass-2 shortlist taking this package's rule on deduplication, missing scores and depth, pinned against R on nine merge cases and four pass-2 retrieval cases. Its pass 1 still differs on those three points, which the hub owns as B-382 rather than as a row. Only the rerank stage remains of this row.)* *(Amended 2026-09-26, hub **B-382**, the twin of the same amendment to `PARITY.md` row 39: metasalmonpy #71 gives pass 1 the same rule, so the pass-1 difference recorded above is closed, pinned against R at both passes on the four shared retrieval cases.)* | Recorded so that "0.2.1's collation fix is delivered" is not an overstatement. Eight of the nine sites are mirrored and carry the identical key set: the retry merge joined them with metasalmonpy #54 (B-363), after this row had called it an absent surface when it was present and un-fixed. The remaining one, the rerank stage, is an **absent surface, not an un-fixed one** — nothing there orders wrongly, because nothing is there. It belongs to the ranking system row 32 already registers as pre-0.1.6 debt that no milestone owns (backlog **#87**), so this row opens nothing new: it names the function so that whichever rung closes row 32 knows the 0.2.1 tie-break has to arrive with it. The property 0.2.1 added **is** delivered wherever a counterpart exists, and it was measured rather than assumed — `.score_and_rank_terms()` over six tie-heavy candidates under four input permutations returns one fixed order on both sides (`tests/test_ranking_determinism.py`). That same differential is what turned row 32's ordering half from an inference into a measurement, and then into an R-side fix. *(S10 chunk E, 2026-08-22 — a **cache-key consequence** of this same gap, recorded here because it is the first place the gap costs something outside ranking itself.* metasalmon **0.2.2** folds `.ms_ranking_identity()` — the rerank switch and `METASALMON_EMBEDDING_WEIGHT` — into the `find_terms()` cache key, so a user who flips a ranking knob mid-session is not served the previous ordering out of cache. metasalmonpy's cache key **deliberately omits** any ranking-identity component, because it has no ranking knobs to key on; that omission is correct **exactly as long as this row's gap stands**. So whoever closes row 32 / backlog **#87** with a profile system must **extend the cache key in the same change**, or they reintroduce on the Python side the stale-ranking bug R fixed at 0.2.2 — a defect that would arrive as a side effect of adding a feature, which is the hardest kind to attribute.*) **Retirement condition:** delete this row when row 32 closes, with the rerank stage and its tie-break keys; the merge no longer waits on it |
| 40 | Ahead (converged 2026-08-21, in R) | Every canonical calendar string metasalmonpy renders zero-pads the year on every platform: `resource_types._iso_date` / `._iso_seconds` build the text by explicit padding instead of `strftime`. metasalmon rendered the same keys with `format(parsed, "%Y-%m-%d")`, whose year padding was its build's rather than its own | **The divergence was real and R was the side that was wrong.** `%Y` is the one strftime field whose width C leaves unspecified; glibc does not pad it, and R delegates `%Y` to the platform strftime unless built with `--with-internal-tzcode` (default macOS, not generally Linux). metasalmonpy hit this in 0.2.0 — green on every macOS run, red on Linux CI only — and chose to pad unconditionally rather than mirror a platform dependency into a canonical key, registering the possible R-side defect here rather than leaving it silent. **That registration is the reason this row is short-lived rather than a standing deviation, and it is worth noticing why it worked:** the row recorded a *question* it could not answer, with the exact experiment that would answer it, so the next person did not have to rediscover either. **Measured 2026-08-21:** the R call returns the padded form on macOS R 4.5.2 and the unpadded `1-01-01` on this repo's Linux CI runner — settled by writing the assertion as a test and reading the check result, because every call site reads as correct and the platform where it is wrong is not the one anyone develops on. Four metasalmon sites carried it, including a latent one in the EML export that aborted a valid `dateTime` value on Linux, and one *implicit* site (`as.character()` of a Date) that contains no `%Y` to grep for. **Under Brett's 2026-08-17 ruling — "if the Python implementation got it right, then update metasalmon" — R moved:** `R/platform-time.R` renders the year explicitly, guarded by `tests/testthat/test-year-padding-guard.R`. Nothing changed on the Python side. **Hub backlog #94** — *not* #91, which this row cited until 2026-08-21: two unrelated defects were filed under #91, the `validate_salmon_datapackage()` issue-system gap kept it (row 41), and the year-padding defect was renumbered #94 so the three registers citing "#91" for year padding have an unambiguous target. `tests/data/resource_types/r-token-verdicts.json` needs no regeneration: it recorded `0001-01-01`, which was a macOS-only truth when captured and is now true on both platforms. **Retirement condition:** none — the row stays at its permanent number as the record that this was era lag rather than a standing choice, per the *Ahead* convention above. The **guard** retires when R guarantees a zero-padded `%Y` on every platform it builds on, which is the platform's contract and not this package's to change |
| 41 | Gap (closed at S10 chunk D, 2026-08-22) | `validate_salmon_datapackage()` reports validation findings through a different mechanism, not a smaller one. R's `.ms_collect_package_validation_issues()` (`R/package-helpers.R:1995-2381`) tags every finding with one of **eight** `issue_type` values — `dataset`, `tables`, `dictionary`, `codes`, `resource`, `columns`, `primary_key`, `composite_intent` — each with `table_id`, `column_name`, `value`, and collects them all before one abort names the total and previews ten. Python (`package_io.py:1593-1668`) has four unconditional `raise ValueError` sites and no collector: it stops at the **first** structural problem with an untyped string, so a package with three bad tables reports one. On `main` (0.1.8) the returned `issues` frame is `pd.DataFrame(columns=["message"])` — a column set that does not even match R's five — and the single `columns` category plus R's columns arrive only with **unmerged rung 3** (PR #10) | **Not an idiom, and not covered by row 1.** Row 1 licenses Python *exceptions* in place of R *cli conditions* — a delivery difference over the same set of conditions. This is a difference in **which conditions are reported at all**, and in how many of them one call surfaces: R's single abort is a complete typed list, Python's is the first item, untyped. Predates the 0.1.6 claim (`package_io.py` added 2026-02-06, six months before the 0.1.6 alignment) and survived revision at 0.1.6, 0.1.8 and rung 3 unreconciled. Self-documented at `package_io.py:1555-1562` — honest, and exactly the thing this register exists to convert from a source comment into a tracked deviation, since a comment is invisible to anyone reading the mirror contract. Backlog **#91** carries it. **This row was number 35 here until 2026-08-21, and it is the second collision this register has had to break.** metasalmonpy's 0.2.0 rung had already committed and released its own row 35 — the `integer`-reads-as-`float64` storage decision — while this row took 35 independently for the validator gap, in a register whose entire stated purpose is cross-reference by permanent number. Resolved on the **row-29 precedent**: the committed, released row keeps the number and the hub's row moves to the next free one, 41. The cause is the same one named under the maintenance notes below — a divergence found while reading R has no Python PR to ride, so it is numbered on this side without seeing what the other side has spent. Backlog #91's own text already cites **41** — a clause here claiming it still said "row 35" was itself stale and is struck (2026-08-22). **Sequencing hazard, logged when this row was open:** a milestone check of the form "both sides report N issues" passed *vacuously* against 0.1.8's empty frame and compared one category against eight after rung 3 — so no rung's verification could depend on issue counts. **Retirement condition:** Python collects rather than raises, emits R's eight categories with R's five columns, and a differential fixture pins both sides to the same issue set for the same deliberately broken package. **Met at S10 chunk D (metasalmonpy PR #20, merged 2026-08-22).** `_collect_package_validation_issues()` accumulates all eight typed categories with R's five columns and the validator aborts once carrying the total, a ten-message preview and the full frame; `codes` and `composite_intent` were ported whole, code values canonicalized through their declared type on both sides and the WSP composite-intent check reading route hints from metadata *and* the descriptor. Measured, not asserted: seventeen single-defect corruptions of the shipped example plus one stacked five-issue package, run through both implementations against metasalmon `main` @ `9d8f125`, and **every issue row matched field-for-field across all five columns, message bytes included** (`tests/test_validation_hardening.py` pins the transcribed rows, so a wording drift on either side fails there rather than dissolving into "roughly the same report"). **What the same differential showed about the state this row was describing is worse than the row said:** before chunk D, Python **passed clean on 13 of those 18 corrupted packages** — duplicate `table_id`s, ghost table references, non-unique primary keys, primary-key NAs, unlisted code values, composite-intent violations and a two-row `dataset.csv` all validated with **zero issues** — and aborted with one untyped `ValueError` on the other five. "Reports the first problem instead of all of them" understated it: for most categories it reported none. The raised `ValueError` carrying the typed frame as `.issues` is a delivery affordance R's cli abort has no equivalent of, covered by row 1's conditions-to-exceptions licence, not a behavioural difference. **The sequencing hazard is lifted:** both implementations now report the same issue set for the same broken package, so later milestones may compare issue counts and categories across them |
| 42 | Ahead (open — which side moves is undecided) | `infer_column_role(col_name, series)` is public API in metasalmonpy (`dictionary.py:232`, named in `__init__.py`'s `__all__`); in metasalmon it is an ordinary internal function — defined at `R/dictionary-helpers.R:1120` and absent from `NAMESPACE` | **Previously unregistered, and identical in shape to row 5.** `infer_value_type` is the same difference for the sibling helper, and the two are called from adjacent lines of the same R loop (`R/dictionary-helpers.R:214-215`), so a reader who found row 5 and stopped would reasonably assume this one was covered. It was not. The *behaviour* is mirrored — the Python function documents itself as a node-for-node port of metasalmon 0.1.7's and is pinned against R's verdicts in `tests/test_dictionary.py:153-168` — so only visibility differs. **Row 5's rationale is available but has not been applied to this name, and saying so is the point of the row.** Row 5 records a decision about `infer_value_type` ("already exported at 0.1.6; removing it would break users for no capability gain"), not a general rule that every dictionary helper is public in Python. **Open, and a real question rather than a formality:** metasalmon could export `infer_column_role()` — and `infer_value_type()` with it — so the two agree upward, or metasalmonpy keeps both public under row 5's reasoning and this register simply records the asymmetry. The amended mirror contract makes the first direction available, and nobody has ruled. **Retirement condition:** a ruling either way, recorded in both registers; if R exports, both rows converge and keep their numbers |
| 43 | Inapplicable — reversed (metasalmon has no counterpart to a *Python* surface) | metasalmonpy exports `create_salmon_datapackage()` and `create_salmon_datapackage_from_data()` (`package_io.py:802`, `:1454`) as `DeprecationWarning`-raising aliases for `write_salmon_datapackage()` and `create_sdp()`. metasalmon has neither name in any release, and no deprecation mechanism at all — no `lifecycle`, no `.Deprecated()` | **Previously unregistered.** They are metaSmnPy-era names kept for Python callers who predate the 0.1.6 alignment. Verified rather than assumed absent on the R side: `git log -S` over `R/` returns no commit that ever introduced either name, so this is not a removed R function whose alias outlived it — it is **public API surface metasalmon never had**. Harmless in behaviour (each warns and delegates immediately, with the legacy call contract preserved on `_from_data`), and precisely the kind of difference this register exists to convert from folklore into a row: someone diffing the two export lists finds two extra Python functions and nothing telling them why. **The Kind taxonomy has no slot for this, which is worth naming rather than papering over.** All four Kinds are written one-directionally — *Inapplicable* means "the R behaviour has no Python counterpart", *Gap* means "a capability metasalmon has and metasalmonpy does not". This row is the mirror image of both and the first to need it. **Open:** whether the taxonomy gains a fifth Kind for Python-only surface, or *Inapplicable* is read symmetrically with the direction stated in the row as it is here. Not settled — the label above is a placeholder that says which way it points, not a ruling. **Retirement condition:** metasalmonpy deletes both aliases at a rung permitted to break its own callers. That is a decision about metasalmonpy's compatibility promise rather than a parity question, and it has not been made |
| 44 | Gap (open, no milestone owns it) | `chat_decomposition()` takes the same `round_size` argument on both sides (R default `3L`, Python default `3`) and Python **discards it** — `chat_decomposition.py:382` is `del round_size  # Reserved for grouped decomposition questions in later slices.` metasalmon builds a real question queue and serves it in grouped rounds (`.ms_chat_decomposition_question_queue()`, `_question_groups()`, `_next_round(state, round_size = 3L)`, `R/chat-decomposition.R:180-295`); metasalmonpy asks a flat prompt sequence over the whole-variable `term_iri` only | **Documented only in metasalmonpy's `docs/tech-debt.md` (entry dated 2026-07-28) and in neither register** — which is the defect this row fixes. `docs/tech-debt.md` is a Python-repo document; the mirror contract is checked from here, so a capability difference recorded only there is invisible to the contract. What *is* mirrored is the curation outcome and the safety boundary: persisted state and transcript kept separately, candidate or new-term preview, explicit approval, nothing auto-submitted. What differs is how much of the I-ADOPT decomposition a user is asked about in one pass. **The accepted-and-discarded argument is what makes it silent**, and it is the second instance of that shape in this mirror — row 32's `benchmark_term_ranking_fixtures(profiles = ...)` is the first. A caller who tunes `round_size` gets no error, no warning and no change in behaviour, and the signature is the only place a user would look. Two occurrences of one anti-pattern is a pattern: when a rung touches either function, sweep the rest of the exported signatures for arguments that are accepted and dropped. **Retirement condition:** either metasalmonpy implements grouped rounds and honours `round_size`, or it removes the parameter from its signature so the difference is visible at the call site. **Which of the two — and whether grouped rounds are wanted in Python at all — is open.** `docs/tech-debt.md` defers it on "Python user research", which is not a scheduled event, and no rung owns it |
| 45 | Gap (open, replay half only) | metasalmon keeps an offline Theme A replay and replay-to-replay comparison of versioned synthetic cases, using required, allowed-not-required and forbidden semantic oracles. metasalmonpy has no replay harness for these cases. B-328 retired R's live provider, capture, cohort-publication and promotion paths under the S16 model-call removal ruling; that publication capability is no longer a difference to mirror | The replay remains the Foundry Q23 pilot anchor, and B-328 also runs its oracles on actual `ingest_semantic_assessments()` outputs. Python B-332 is the mirror register update; a replay port is not authorized or scheduled by this row. **Retirement condition:** metasalmonpy gains the same offline case and oracle capability, or Brett rules that the R-only replay is a deliberate permanent difference and records why in both registers. Python's factual mirror update B-332 landed as metasalmonpy #106 on 2026-10-06 (`86cca9c`); both registers now describe the replay-only gap |
| 46 | Gap (open) + era lag — **the era-lag half retired at S10 chunk A (2026-08-22)** | metasalmon ships two Fraser coho examples — the 30-row `inst/extdata/nuseds-fraser-coho-sample.csv` and the 173-row official slice `nuseds-fraser-coho-2023-2024.csv` with its own starter dictionary — plus `inst/extdata/example-data-README.md` and a `data-raw/` derivation script. metasalmonpy ships **only** the 30-row sample (`data/nuseds-fraser-coho-sample.csv`). Its bundled demo metadata and sample data are now **byte-copies of metasalmon `main`'s (`e02111a`)** — sixteenth dictionary column `statistical_modifier_iri`, the demo method placement on `tables.csv`, the recon-wave resolving IRIs, ISO dates and crosswalked codes — which retires the era-lag half exactly as rows 27 and 38 said it would | **The swap also fixed two things neither register had recorded.** metasalmonpy's bundled `column_dictionary.csv` demo was **corrupt as shipped** — two unquoted description commas shifted the RUN_TYPE and ESTIMATE_STAGE rows into schema-invalid `column_role`/`value_type` values, the same defect metasalmon fixed at 0.3.0 and the hub's 2026-08-21 recon found independently (backlog #98's Python half) — and its demo `dataset.csv` carried a source-citation drift. The **missing 173-row example is not era lag and stays open.** It landed in metasalmon as a deliberate second example — the tiny sample for the fastest walkthrough, the official slice for something closer to real Fraser coho data — and it carries provenance metasalmonpy has nowhere: the Open Government Canada record, the upstream workbook and its licence, and a seven-step reproducible derivation. A user following the mirror's documentation therefore has smaller examples than the documentation describes. Two costs worth stating rather than assuming away: carrying it roughly doubles the mirror's shipped data for one example, and its dictionary is a second artifact to keep in step with whatever spec era metasalmonpy claims. **Q4 was ruled 2026-08-24 (Brett): *"Promote the 173 row one."*** The 173-row slice is THE gold standard and the 30-row file is demoted to a named speed fixture — so this row's *which artifact* half is settled, and what it now records is that **the mirror is missing the ecosystem's exemplar**, not that it is missing a second example. The mirror rule attaches to the gold standard: metasalmonpy carries it, or a row here says why not. Two costs the ruling does not remove — carrying it roughly doubles the mirror's shipped data for one example, and its dictionary is a second artifact to keep in step with whatever spec era metasalmonpy claims. **Still open, and it is the narrower question:** one derivation script shared across the two repositories, or one each. Sharing keeps the 173 rows provably identical on both sides and needs a home neither repo currently has; duplicating is cheap now and is exactly how the two copies of the 30-row example drifted. **Retirement condition:** metasalmonpy ships the 173-row example, and the derivation-script question is answered in both registers. **What the mirror must carry got larger on 2026-08-25, and the reason is the argument for porting rather than re-deriving:** the gold standard's one measurement row was completed here — `term_iri` `gcdfo:SpawnerAbundance`, `entity_iri` **`smn:Population`**, `term_type` `owl_class` — and two of those three are decisions no re-derivation would reproduce. `smn:Population` is deliberately **not** the `gcdfo:ConservationUnit` the 30-row sample uses, because this slice keys on `POP_ID`, a finer grain than a CU; a port that copies the 30-row sample's annotation would be wrong at the row level while passing every check either implementation can run. `term_type` is the second: it is required by the EML path and **not** by strict validation on the R side (backlog #117), so a port that validates the example strictly and stops would ship a package that cannot be deposited. Both are why the port is of *this artifact*, not of the idea of it. **The twin is stale on the half that was already settled:** metasalmonpy's `PARITY.md` row 46 still reads "Nobody has ruled" (checked 2026-08-25 against `origin/main` @ `b4323fb`), while Q4 was ruled 2026-08-24. The two registers must agree, so that sentence is a contract violation on its own — and it is the kind that matters, because a reader of the mirror's register concludes the gold standard is still undecided |
| 47 | Gap (closed at S10 chunk B, 2026-08-22) | Until chunk B, **no NuSEDS crosswalk was wired into metasalmonpy's create path at all**: `nuseds_enumeration_method_crosswalk()` and `nuseds_estimate_method_crosswalk()` existed as data-only exports referenced nowhere else, while metasalmon has run `.ms_prefill_legacy_estimate_method_code_terms()` inside its artifact-inference context since its **initial commit** (2026-05-26, so in every era the mirror ever claimed — 0.1.6 through 0.2.1), filling `codes.csv$term_iri` for estimate-method code values during `create_sdp()`/`infer_salmon_datapackage_artifacts()` | **Previously unregistered, and broader than the R defect that exposed it.** The 2026-08-21 recon found R's *enumeration* crosswalk unwired (backlog #102) and, measuring the mirror, found metasalmonpy wired **nothing** — an undocumented divergence and therefore a mirror-contract violation until this row. Chunk B closed it by porting the shared prefill engine (`package_io._prefill_legacy_code_terms`, mirror of `.ms_prefill_legacy_code_terms`) with all three wrappers — estimate method (the pre-existing gap), estimate classification (`nuseds_estimate_classification_crosswalk()`, new on both sides; backlog #101), and enumeration methods, whose word rule is `"enumeration"` alone because NuSEDS names the column ENUMERATION_METHODS and a `\bmethod\b` test can never match the plural — wired at the same point in the artifact path as R (after codes are settled, before semantic seeding, explicit caller IRIs never overwritten). Differential-verified against metasalmon `main` (`9d8f125`): identical `term_iri` fills across the classification, enumeration, and estimate cases including the recorded non-mappings (`NO SURVEY THIS YEAR` stays blank). **Retirement condition:** none — the row stays as the permanent record that the wiring gap existed unregistered across four parity claims; the tests pinning the wiring are metasalmonpy `tests/test_package_io.py::LegacyCodePrefillTests` |
| 48 | Gap (converged at S10 chunk D, 2026-08-22) | Metadata review placeholders diverge in coverage and prose. Driving both writers over the same minimal input (S10 chunk C's byte differential, metasalmon `main` @ `39818ce`, 2026-08-22): R fills `creator`, `contact_name`, `contact_email` and `license` with `MISSING METADATA:` guidance where metasalmonpy leaves them empty, and where both fill a field the prose differs — R writes `MISSING DESCRIPTION: describe the contents and purpose of dataset 'demo'.` and `MISSING METADATA: describe the observation unit for table 'obs'.` against metasalmonpy's `MISSING METADATA: dataset description` / `MISSING METADATA: table observation unit` | Found in passing by chunk C's byte differential of `write_salmon_datapackage()` output — every other metadata byte, including the whole of `column_dictionary.csv` and the data resource, came out identical. Registered rather than fixed because placeholder surfacing is chunk **D**'s named scope and chunk C is contractually undiluted (missing-value bytes only). Both spellings share the `MISSING ` prefix metasalmonpy's `_is_review_value()` matches, so review-blocking behaviour agrees; the *bytes* and the fill coverage do not. **Closes at:** S10 chunk D (validation hardening / placeholder surfacing), which should converge coverage and prose by measuring current R rather than porting this row's examples. **Closed exactly that way (metasalmonpy PR #20, 2026-08-22):** the fill helpers were rewritten against R-measured output at metasalmon `main` @ `9d8f125` — `creator`, `contact_name`, `contact_email` and `license` gained R's `MISSING METADATA:` guidance, a blank `title`/`table_label` is titleized from its identifier through a verbatim `tools::toTitleCase` port (23 probes, zero mismatches), and the dataset/table/column prose carries R's exact wording; `infer_*` now returns placeholder-filled frames as R's do. Verified at the byte level rather than by inspection: `write_salmon_datapackage()` over the same blank input now writes a package whose every file — three metadata CSVs, the data resource and `datapackage.json` — is byte-identical to R's, and the same holds for the shipped 30-row example (11 files across the two probes). **The byte comparison also exposed two descriptor defects nobody had scoped**, which is the evidence for the method as much as for the fix: a blank `required` wrote `constraints: {"required": true}` — the *inverted* claim — because `iterrows()` hands a boolean-dtype NA back as a truthy float `nan`, and it was firing on the shipped example's own `RUN_TYPE` and `ESTIMATE_STAGE` rows; and a blank `column_label` omitted `title` where R emits an explicit `null`. Twin: `PARITY.md` row 48 |
| 49 | Idiom | The tidy-shape warning points at the reader's own tool: metasalmon 0.2.6's value-like-column-names warning ends `Consider tidyr::pivot_longer() before packaging.` and metasalmonpy's ends `Consider pandas.melt() before packaging.` Everything else about the check is exact — the two detection shapes (bare year-like names; a shared stem with numeric suffixes), the three-column threshold, the C-collation sort of the flagged names, the head-6 preview, and warning-never-issue in both validation modes — verified by a 20-probe differential of `.ms_detect_wide_columns()` vs `_detect_wide_columns()` against metasalmon `main` @ `9d8f125` (2026-08-22), pinned in metasalmonpy's `tests/test_validation_hardening.py` | The S10 execplan's chunk D row names this difference as intended scope ("the message points at `melt`"): recommending `tidyr::pivot_longer()` to a pandas user would be a pointer at a tool they are not holding. Same class as row 1's conditions-to-exceptions licence — advice text localized to the language, behaviour identical. **Retires when:** either implementation stops naming a reshaping tool in the warning, at which point the texts can converge fully |
| 50 | Idiom (transitional alias, Python-only) | Environment switches are named `METASALMONPY_*` in metasalmonpy against R's `METASALMON_*` (`METASALMONPY_CACHE` ↔ `METASALMON_CACHE`; `METASALMONPY_DEBUG_FETCH`, which has no R counterpart; joining the rung-3 `METASALMONPY_SDP_SCHEMA_*` pair), read **at call time** through one helper (`term_search._env_flag`) rather than at import; the pre-rename `SALMONPY_*` spellings keep working as deprecated aliases that warn **once per process** and are consulted only when the current spelling is unset or empty | S10 chunk E (metasalmonpy PR #17, merged 2026-08-22) executed the prefix rename that the [S10 card](sequences/s10-metasalmonpy-parity.md) had carried as *undecided* since 2026-08-13 and the execplan had claimed as "decided and logged here" with no decision record behind it — a two-document disagreement struck as an error on 2026-08-21 (execplan open decision 1b). The package was renamed from `salmonpy` on 2026-08-13 and the env prefix lagged the package name, partially pre-empted when rung 3 landed the two schema vars as `METASALMONPY_*`. The renamed switches mirror R's, so the prefix itself is ordinary idiom; **the alias window is the Python-only behaviour this row registers.** The window, decided at chunk E: the aliases survive through the S10 parity release — whatever number [Q7](questions.md) assigns it — and are **removed in the first tagged release after it**. **That number is now known and the window is now concrete: the S10 parity release is metasalmonpy `v0.4.0` (2026-08-24), so the aliases die in the first metasalmonpy tag after `v0.4.0`.** Recorded here because "the S10 parity release" was an unresolved reference for as long as Q7 was open, and an unresolved reference is exactly how a stated window becomes an open-ended one. Rationale, recorded so the window is not silently extended: no known external consumer ever existed at any parity level metasalmonpy has claimed, so one release of overlap is already generous, and keeping two live spellings of a cache switch invites exactly the silent divergence this register exists to prevent. Test-suite-only gates (`METASALMONPY_RUN_QUALARK_TEST`, `METASALMONPY_QUALARK_TEST_*`) were renamed **cleanly, with no alias** — developer knobs, not package API. Truthiness (`1`/`true`/`yes`, case-insensitive; unset and empty are off) was verified value-for-value against metasalmon `main` @ `794647a`. **Retirement condition:** in the first metasalmonpy tag after `v0.4.0`, delete the `SALMONPY_*` alias branch in `_env_flag`, its once-per-process warning set, **and this row** — the renamed variables then need no row at all, being the plain mirror of R's |
**Verification provenance.** Rows 16–28 were read against metasalmon 0.3.0 and
metasalmonpy 0.1.7 on 2026-08-16, rows 29–32 and 34 against 0.3.0 / 0.1.8 on
2026-08-17, and rows 25–27, 30 and 35–46 against 0.3.0 / 0.2.1 on 2026-08-21, and rows
**54–58 against 0.4.0 / 0.4.0 on 2026-08-24** — the first reading taken with
both sides claiming the same number, and the first taken against a pristine
`git archive` of the R tag rather than a working checkout — in every case by
reading both implementations, never by transcribing the twin.
That is the only reason this register has ever caught the twin being wrong, and
also the only reason the twin has caught this one.
| 51 | Idiom (unregistered until S10 chunk H) — **ruled 2026-08-24 (Q14): one shared sentinel; both moved in B-113 and B-127** | The **package ownership sentinel** differed in name and content: metasalmon wrote `.metasalmon-package` holding `metasalmon-owned\n`, metasalmonpy wrote `.metasalmonpy-package` holding `metasalmonpy-owned\n`, and each side's managed-path inventory (`.ms_package_managed_paths()` / `_package_managed_paths()`) named **only its own**. **The one shared sentinel is `.sdp-package` holding `sdp-owned\n`**: that file name and that content line exactly, ten ASCII bytes ending in a single LF. metasalmon now writes, manages and recognises only that file (queue B-113); metasalmonpy now writes, manages and recognises that same file (queue B-127), taking both values from this row | **Previously unregistered in both registers**, and it arrived silently: the file was renamed with the package on 2026-08-13, exactly the class of change that looks cosmetic and is not. Found by S10 chunk H's byte differential against this repo's `main` @ `3b620ae`, where the example package came out byte-identical on all six shared files and differed **only** in the sentinel. The naming itself is right — each package should mark what it owns, and the ownership test falls back to the SDP-CSV check, so neither side refuses a package the other wrote. **The measured consequence is that a cross-written package accumulates both files and neither writer removes the other's** (measured 2026-08-22). Low harm, but undeclared package content. **Deliberately not fixed at chunk H**: changing either managed-path set makes one implementation delete a file the other owns, which is a cross-implementation ruling rather than a drive-by — raised as [Q14](questions.md). **Q14 was ruled 2026-08-24 (Brett): *"I want one share sentinel name. Nobody uses this yet so dont worry about breaking changes."*** — one **shared** sentinel name written and recognised by both implementations, with the compatibility break **explicitly accepted**, so the read-both/write-shared transition the recommendation proposed is optional rather than owed and no migration is due to existing packages. The rejected option is worth naming because it is the one a passing implementer reaches for: **neither side removes the other's file.** Choosing the name and landing it in both repositories is follow-up work — [backlog #113](backlog.md) here, and its twin in metasalmonpy. **B-113 chose the name, because Q14 ruled one shared name and chose none.** It is `.sdp-package` holding `sdp-owned\n`, for four reasons. It names **neither implementation**, which is the ruling's own reason for sharing one: what owns the directory is the SDP tooling, not one language's copy of it. It is the name the Q14 question offered as its example of the option Brett chose (*"say `.sdp-package`"*). It keeps the shape both old sentinels had, `.<owner>-package` holding `<owner>-owned`, so a reader who knows either one recognises it. And it is a plain ASCII dot-file with no extension, which `tools::file_ext()` and `pathlib.Path.suffix` both confirm, whose content is one ASCII line, so the two writers produce the same bytes with no encoding step. **What the R half does** (queue B-113): `.ms_package_sentinel_file()` and `.ms_package_ownership_bytes()` return the shared name and bytes, so the writer, `.ms_package_managed_paths()` and `.ms_is_metasalmon_package_dir()` name only the shared file, and no per-language sentinel is written. `tests/testthat/test-package-ownership-sentinel.R` pins both literals, that a directory carrying only `.sdp-package` is recognised as owned, that one carrying only a per-language sentinel is not (the break Q14 accepted), and that a rewrite leaves a per-language sentinel where it was, because neither writer removes the other's file and no migration renames one. **Converged after B-127 landed in Python** (metasalmonpy PR **#65**, `3ebb3cf32160485ca9324628e08623e72b94a5fd`, `2026-10-06T06:53:31Z`): both implementations write, manage and recognise `.sdp-package` holding exactly `sdp-owned\n`, and neither writes a per-language sentinel. The shared-sentinel-only ownership controls and ordinary SDP-CSV fallback remain; old per-language files are left untouched rather than migrated, preserving Q14's neither-removes-the-other's-file ruling. *Retirement condition satisfied by B-113 and B-127:* both implementations write and recognise the one shared name and neither writes a per-language sentinel |
| 52 | Idiom | The structural guard keeping direct filesystem mutations out of the package writer reads the function differently on the two sides: metasalmon's `test-write-datapackage-abort-safety.R` scans `deparse(body(write_salmon_datapackage))`, which has already discarded comments, while metasalmonpy's `tests/test_write_datapackage_abort_safety.py` scans `inspect.getsource(...)`, which retains the docstring and every comment. The token lists differ accordingly — R's mutating vocabulary against Python's | Python has no cheap deparse of a live function body; `inspect.getsource` is the idiomatic reach. **The direction of the difference is what makes it safe to keep**: the Python guard scans a *superset* of R's text, so it can produce a false **positive** — a comment merely mentioning a mutating call fails the guard — and never a false negative. A guard noisier than its twin but never weaker is the acceptable direction, and stating which way it errs is the point of this row, per `AGENTS.md`'s rule that a guard whose claimed scope exceeds its real scope is worse than a missing guard. Both share the same stated limitation: literal token scans, defeated by one level of aliasing. *Retires when:* either guard stops being a token scan |
| 53 | Gap (closed — **R fixed 2026-09-14, metasalmonpy 2026-09-25**; recorded until then as "a shared defect the mirror has *more* of") | `create_sdp()`'s three create-owned sidecars **were** unlink-then-rewrite on both sides (backlog **#111**), with metasalmonpy's widest window the wider of the two. For `metadata/metadata-edh-hnap.xml`, R called `.ms_replace_create_output()` then built from the **in-memory** `artifacts$dataset_meta`; metasalmonpy called `_replace_create_output()` then ran a **full `read_salmon_datapackage()` from disk** before building, so every read and parse failure of the whole package sat inside the destroyed-file window too. **R closed its half on 2026-09-14** (queue B-111): all three render to bytes and install through `.ms_sdp_extension_atomic_write()`, and `.ms_replace_create_output()` is deleted. From then until 2026-09-25 this row therefore recorded a **one-sided** defect rather than a shared one, in the ordinary "R shipped first" direction — owed as a **port**, never as a deliberate difference | Measured, not read, during S10 chunk H (2026-08-22): after a clean `create_sdp(include_edh_xml=True)`, an abort injected into the EDH builder left 5479 bytes of previously written XML **deleted with nothing in its place**. The other two sidecars shared the shape at narrower windows. Recorded rather than fixed because it is genuinely separate from chunk H — single-file blast radius against chunk H's whole-package one, and these files are `create_sdp()`-owned rather than part of the writer's managed-path inventory. **It did not retire when #111's R half closed, exactly as this row said it would not**: #111 was the R shape, and closing it left metasalmonpy's wider read-from-disk window standing until B-179. The R half was the model for the port — `atomic_io.py` is the counterpart writer, and `tests/testthat/test-create-sdp-sidecar-atomicity.R` the counterpart test: three abort injections at the three **render** steps, each asserting the prior file is byte-identical afterwards. Injecting at the render rather than at the install is what makes the test fail on the pre-fix code, so a port whose test injects at the install proves nothing. **The deferral of the Python half is logged in [the roadmap](roadmap.md)'s metasalmonpy release-index row** (added 2026-09-16 on a review finding on pull request #119, which read this row as leaving the mirror destructive while updating only this register -- it does, and the mirror rule's own remedy for that is the roadmap record): it names why the port did not land in the same stream (a hub claim covers one branch in one repository, and B-111 names metasalmon), points at the queue item that covers the port -- **`B-179`**, filed 2026-09-16, which is *not* **B-163** (that one is the `fsync` durability gap in the atomic write *set*, where the two implementations agree) -- and carries the `PARITY.md` correction this row's twin needs -- the twin then still said "on both sides" and cited the deleted `.ms_replace_create_output()` call site, which #39 corrected. *Retires when:* metasalmonpy's three create-owned sidecar writes go through `atomic_io.py` and its EDH path either builds in memory or becomes transactional. **Met 2026-09-25**, when `B-179` merged as metasalmonpy pull request **#39** (`ba1b54a`; the twin dates the fix 2026-09-24, the day it was written): all three render to bytes and install through `atomic_io.atomic_write()`, `_replace_create_output()` is deleted, and the EDH path keeps its disk read but runs it, with the render, before anything touches the file. The twin in `PARITY.md` records the two choices the port made (the single-file writer rather than a one-entry write set, and the read kept rather than replaced by the in-memory frame, which renders a seeded Timestamp differently). The row stays as the record, as closed rows do |
| 54 | Gap (converged 2026-08-24 in R) — **ruled: R moved** | `write_salmon_datapackage()` now writes into an **existing empty directory** without `overwrite = TRUE`, as metasalmonpy always did. `.ms_check_package_write_dir()` (`R/package-helpers.R`) had ordered its guards *not a directory → create and return; `!overwrite` → abort; empty → return*, so an existing empty directory hit the `overwrite` abort first; it now tests emptiness **before** the `overwrite` gate, matching `package_io._check_package_write_dir()`. `create_sdp()`'s own earlier copy of the gate moved with it | **Not new, and not S10 chunk H's doing.** The reversed order arrived in the mirror with commit `e33526d` ("align core workflows with metasalmon 0.1.6"), and metasalmon 0.1.6's `.ms_prepare_package_write_dir()` already had R's order — so the difference was carried forward faithfully and silently since **before** the 0.1.6 parity claim. **Neither side's tests pinned it**, which is why a whole-suite parity run stayed green over it: R's `test-package-helpers.R` exercised a **non-empty** directory and the mirror exercised the case not at all. Found by metasalmonpy's 0.4.0 audit, not by a failure. Raised as [Q15](questions.md) and **ruled 2026-08-24 (Brett): *"Go with the python implementation."*** So **R moved**, on the reasoning the row had already set out: an empty directory carries no data to destroy, `overwrite` exists to authorize destroying something, and demanding it for the ordinary `mkdir -p && write` shape trains callers to pass it habitually — which is the flag's whole value gone. **What the measurement added to the row, and it is the part that was undefined rather than merely divergent: both sides already computed the identical notion of "empty"** — R's `.ms_dir_entries()` is `list.files(all.files = TRUE, no.. = TRUE)` and Python's is `list(target.iterdir())`, so dot-files count on both — and **only the predicate's POSITION relative to the `overwrite` gate differed.** Measured against metasalmon `main` @ `1e473c6` and metasalmonpy `main` @ `b4323fb` over five directory shapes: truly empty (R abort / Python write — the one divergent cell), dot-file only, stale sentinel, empty `data/` subdirectory, and non-empty (all four: abort on both). So a near-empty directory still requires `overwrite`, and emptiness is never recursive. Both suites now pin all of it — `test-package-helpers.R` ("writes into an existing EMPTY directory without overwrite" plus one test per near miss) and `tests/test_current_workflow.py` (`test_writer_writes_into_an_existing_empty_directory_without_overwrite` plus a parametrized near-miss trio). **Retirement condition:** none — the divergence is closed and this row is its record, kept because the *definition of empty* is the thing that drifted and a future reader needs to find it stated somewhere. |
| 55 | Ahead (converged 2026-08-17 in Python, 2026-08-24 in R) — **unregistered until metasalmonpy's 0.4.0 audit** | A `datetime`-typed observation dimension validates. metasalmonpy's `observation_structures._typed_character()` formats a temporal value into the canonical ISO-8601 lexical form the validators expect and leaves character input untouched; metasalmon 0.4.0 fixed the same defect on this side, seven days later | **Recorded late, which is the point of recording it.** Both implementations had the identical bug — the normalizer took a string coercion of a typed instant, yielding `"2024-01-31 10:00:00"`, and tested it against a strict ISO-8601 pattern that string can never match, so **every** package with a datetime-typed dimension was rejected and `write_sdp_observation_structures()` refused to write one. metasalmonpy fixed it in commit `739f9fd` (2026-08-17), and its commit message states it had previously "mirrored the rejection rather than diverging silently, reporting it to the hub" — the **correct** behaviour under the mirror contract, and it left **no register row** for the window in which the two sides deliberately differed. **So R was the follower here**, and metasalmon's own 0.4.0 NEWS entry described the fix without naming the mirror; that entry now carries a dated correction (2026-08-24) saying so and citing this row. An undocumented difference is a contract violation even when the difference itself was right, and a deliberately-mirrored defect is exactly the kind that evaporates: once both sides are green, the next auditor sees a matching suite and no trace of the window. **Retirement condition:** none — the divergence is closed and this row is its record. It stays as the precedent for how a deliberately-mirrored defect gets registered *while* it is being mirrored, not after |
| 56 | Gap (**ruled 2026-09-14; R moved in B-115, metasalmonpy in B-145 — one residual is left and it is hub item B-161** — was: open, a shared residual and a cross-implementation difference) | A `POSIXct`/`Timestamp` metadata scalar is rendered differently by the descriptor and by the CSV writer, on **both** sides, in opposite directions. metasalmon 0.4.0 routed the descriptor's temporal values through `.ms_iso_character()` so "the JSON and the CSV cannot disagree about the same field" — true for `Date`, because `.ms_align_cols()` has already converted it to character, and **false for `POSIXct`**: measured, `.ms_iso_character()` yields `2024-01-31 10:00:00` while `readr::write_csv()` renders the same column `2024-01-31T10:00:00Z`. metasalmonpy has the mirror image: `package_io._clean()` emits the `T` form into `datapackage.json` and `to_csv` emits the space form into `metadata/dataset.csv`. So the two descriptors also disagree **with each other** for the same input. **Ruled 2026-09-14 (Brett), once for both implementations so that no implementer picks a spelling: a typed instant reaching the descriptor takes readr's ISO instant form, the `T` separator and the `Z` zone marker.** metasalmon adopted it the same day (hub item **B-115**): `.ms_descriptor_temporal_text()` sends an instant to `.ms_readr_instant_character()`, which asks `readr::write_csv()` itself for the bytes, so the descriptor and `metadata/dataset.csv` now share one renderer rather than two that are believed to agree. **metasalmonpy adopted it in hub item B-145**, by making `resource_types.iso_instant_text()` the one renderer every written instant passes through — the descriptor's two temporal keys, every SDP metadata CSV, every data-resource column, and the observation-dimension normalizer — so both implementations now agree with themselves. **Both sides have moved and this row is no longer one-sided**; what is left is the year, below 1000, and only on Linux. | Found by metasalmonpy's 0.4.0 audit by driving both writers over the same instant, not by reading either; re-measured here 2026-08-24 (R 4.5.2, readr 2.x) before this row was written. Deliberately not fixed on either side: a unilateral change moves one descriptor's bytes to match neither its own CSV nor the other implementation, and **the correct lexical form for a metadata instant is a decision the SDP profile should make once for both sides**. `Date` already has such a ruling — [backlog #93](backlog.md) item 1, "Date only, per the measured rule", which is why `.ms_iso_date_columns()` deliberately does not touch `POSIXct`: readr's instant path was never broken and coercing it would change bytes twice over. Instants have no such ruling. The 0.4.0 port did fix the *adjacent* half in the mirror: every descriptor scalar presence test now renders and **trims** before deciding (`package_io._meta_scalar_present()`, mirroring `.ms_meta_scalar_present()`), which removes a whitespace-only `primary_key` writing `"primaryKey": []` — a key R cannot produce. **The ruling arrived, and the R half exposed something the ruling's own fixture could not state — read this before doing B-145.** `readr::write_csv()`'s instant year is **not** padded on every platform: measured 2026-09-14 on Linux R 4.3.3 / readr 2.2.0, it writes `999-06-05T13:45:30Z` for the backlog's fixture where macOS R 4.5.2 / readr 2.2.0 wrote `0999-06-05T13:45:30Z`. That is the `%Y` platform split at the top of `R/platform-time.R` reaching readr's own instant path, and it means the standing claim next to `.ms_iso_date_columns()` that "readr's instant path is correct already" was a macOS-only measurement (the comment now says so; #93 item 1's *ruling* is untouched, because its real justification is that coercing an instant changes three fields). **R therefore emits whichever year readr emits, deliberately**: the item's tested condition is that `datapackage.json` and `metadata/dataset.csv` agree, and padding only the descriptor to reach the ruling's literal `0999-…` would have re-opened this row's own defect on the platform CI runs on. **The consequence for B-145 is that "both sides emit the ruled form" does not by itself close this row.** Python's renderers are pure-Python and padded (`str()`/`isoformat()`), so a Python half that pads will still differ from R on a pre-1000 instant, in the year rather than the separator — a *narrower* version of this row rather than its closure — while a Python half routed through `to_csv`'s `datetime64` path inherits pandas' own unpadded year (backlog #115's Python measurement) and differs the other way. Neither is a reason to delay B-145; it is a reason for B-145 to measure the year on both sides and either register the residual here or state that the ecosystem accepts a platform-dependent instant year. A third option worth naming because it closes the whole thing: rule that a descriptor instant is **always** padded and make the CSV side padded too — which is a change to `.ms_iso_date_columns()` and therefore needs #93 item 1 re-opened deliberately, not in passing. **Measured 2026-09-16 on one Linux container — R 4.3.3 / readr 2.2.0 and pandas 3.0.5 — by driving each implementation's own writer over the same fixture: metasalmon writes `999-06-05T13:45:30Z` (unpadded, both files), metasalmonpy writes `0999-06-05T13:45:30Z` (padded, both files), and for `2024-12-31T00:00:00Z` the two agree exactly. On macOS R 4.5.2 / readr 2.2.0 metasalmon wrote `0999-06-05T13:45:30Z` and would agree — cited from B-115's measurement, not re-measured. Neither side's year is arbitrary: R follows `readr::write_csv()`, whose `%Y` is its build's libc, and metasalmonpy pads by construction through `resource_types._iso_date`, which row 40 already registers and `tests/test_platform_determinism_guard.py` exists to keep true, so matching R's Linux output there would mean deliberately undoing that guard. Which year is correct is hub item **B-161** and is not settled here.** **Retirement condition (sharpened 2026-09-16; was "metasalmonpy adopts the ruled `T`/`Z` form (B-145) and the year-padding residual is either measured away or registered" — the first half is done and this row is the second):** B-161 rules one spelling for a pre-1000 instant, both implementations emit it, and each side's suite asserts it; at that point this row records the ruling rather than a divergence. Until then the difference is exactly one leading zero on a pre-1000 instant — known, measured, one-sided in neither direction, and reachable only from a caller-supplied typed instant, which neither implementation produces on its own *(Amended 2026-12-30, hub B-546 and B-547: both packages cut the fraction of a second where a time is written, and both now warn. The test for a lost fraction uses whole nanoseconds in metasalmonpy and a double in metasalmon. Of 3,000 random times 46 differed, and in each one only metasalmonpy warned. The other way round is possible for a time that is one microsecond above a whole second near 1970. Metasalmonpy has no counterpart of the option `digits.secs`. An `object` column of `numpy.datetime64`, a categorical of times, and a column of `datetime.time`, `timedelta` or periods are written by pandas with their fraction, so they give no warning.)* |
| 57 | Gap (converged 2026-08-24 in Python) — **ruled: Python moved** | `create_sdp()`'s deterministic prefill applies **every** role on both sides: a constraint or statistical modifier is applied when the column's own name, label or description carries the evidence, gated by `.ms_measurement_supports_constraint_slot()` / `..._statistical_modifier_slot()` here and by `semantics._measurement_suggestion_is_compatible()` in the mirror, and the filled slot is **marked** `REVIEW:`. metasalmonpy had restricted the whole prefill to `auto_roles = ["variable", "property", "entity", "unit"]` and now passes `roles=None` on the deterministic path | Surfaced by metasalmonpy's 0.4.0 **documentation** audit rather than by a test, and that is the striking part: metasalmon 0.4.0 corrected its quickstart's "never auto-filled" claim as **wrong for R**, and the identical sentence in the mirror's `guides/faq.qmd` and `guides/parity.qmd` was **true for Python**. The prose matched the code on each side while the code diverged, so no reader of either was in a position to catch it. Raised as [Q16](questions.md) and **ruled 2026-08-24 (Brett): *"Yeah lets go the R way."*** So **Python moved**, and the marking moved with it — `package_io._auto_apply_package_suggestions()` now marks `constraint_iri` and `statistical_modifier_iri` alongside the four core fields. That was not decoration: review-visibility is the property the ruling turned on, so a port that filled the same slots without marking them would have taken the behaviour and dropped its justification. **Two things the port found that this row did not describe.** First, **R's "no role restriction" is true of the deterministic path only**: the LLM path runs through `.ms_prepare_llm_auto_apply_suggestions()` with `.ms_create_sdp_llm_auto_apply_roles()` — the same four roles — so porting `roles = NULL` unconditionally would have widened the mirror *past* R and re-opened this row in the other direction. The mirror now splits the same way (`roles=None` for `"top"`, the four roles for `"llm"`), pinned by `test_llm_auto_apply_still_refuses_the_two_qualifier_roles`. Second, **neither side pinned the positive case**: both suites already asserted the two slots stay *empty* when the gate rejects, and nothing asserted they ever fill — which is precisely how this divergence survived two green suites. **Both sides now pin the written dictionary**, R in `test-package-helpers.R` ("create_sdp prefills and MARKS constraint and statistical modifier from column evidence") and Python in `test_create_sdp_prefills_and_marks_constraint_and_statistical_modifier`, each with an unqualified-column twin proving the gate still holds. Measured end to end rather than read: one `mean_wild_spawner_count` column through both `create_sdp()` implementations with retrieval stubbed identically, against metasalmon `main` @ `1e473c6` and metasalmonpy `main` @ `b4323fb` — R filled all six IRI slots, Python four. It now fills six. **Retirement condition:** none — the divergence is closed and this row is its record, and it is the precedent for the fact that a prefill's *marking* is part of the behaviour rather than a detail of it. |
| 58 | Gap (closed 2026-12-30 in Python) — documentation | metasalmon 0.4.0 added two vignettes (roadmap S11 slice 2) that had no counterpart in metasalmonpy: **Migrating to SDP 0.3.0** (`vignettes/migrating-to-sdp-0-3-0.Rmd`) and **Tidy Data for Salmon Data Packages** (`vignettes/tidy-data-for-sdp.Rmd`). `guides/migrating-to-sdp-0-3-0.qmd` and `guides/tidy-data.qmd` there now cover them, with the Python calls and real Python output | It was a prose gap, not a capability gap: the behaviour both vignettes document had shipped. The guides are shorter than the vignettes and are not translations of them. Both sides keep their own guides, because the calls and the printed output differ (rows 49 and 61). `tests/test_guides.py` there runs the examples of both guides. `reference/` is no longer checked in: `.github/workflows/docs.yml` there generates it on every pull request and every push to `main`, and `tests/test_guides.py` fails when a public name has no page, which 25 did not. **Retired:** the condition was that the two guides are written in metasalmonpy and that a docs build runs in CI. Both hold. The row stays because rows are not renumbered |
| 59 | Idiom — **converged 2026-12-31 (hub B-661 and B-662)**, except (a) to (d) | *(Amended 2026-12-31.)* Both packages now write a value that is not text in a set built in memory, in a cell and in a header field, with the same bytes: a number through `.ms_format_number_token()` in R and `format_number_token()` in Python (`100000`, `0.0005`), a date as `0999-01-31`, and a logical value as `TRUE`. Four differences stay, and each is a call that stops in one package. **(a)** An R class with text of its own, such as `person()` or `package_version()`, is written as that text, and a data frame with one row can be the `metadata`. metasalmonpy takes text, numbers, dates and lists of them, and stops at another object: give `str(value)`. **(b)** A header field set to `NULL` in R is a field that is not there. `None` in metasalmonpy is a missing value, as `NA` is in R, and stops the call. **(c)** An instant that is not midnight is written by R as `0999-01-31 10:00:00.5`. SSSOM has no field for a time of day, so metasalmonpy stops. An instant at midnight is its date in both. **(d)** A control character from U+007F to U+009F in a header field is written by metasalmonpy. In R the YAML parser refuses it, so the call stops. The two number functions also give other digits for most whole numbers from 1e28 up, and for a few powers of two and subnormal numbers (row 36, hub B-593). **Until that change:** a **non-character SSSOM mapping cell** was spelled by each language's native scalar-to-text conversion, and the two differ. metasalmon rendered through `as.character()` (`.ms_canonical_character()`, `R/platform-time.R`), so a numeric `confidence` of `100000` emits `1e+05` and a `POSIXct` emits `0999-01-31 10:00:00.5`; metasalmonpy rendered through `str()` (`sssom._cell()`), which emits `100000.0` and `0999-01-31 10:00:00.500000` | **Row 36's shape, applied to the SSSOM table instead of the data resource**: same values, different formatter, different bytes — and therefore a different `sha256` in `metadata/semantic/mapping-sets.json`. Added 2026-08-25 with metasalmon's fix for backlog #93 item 3, and it registers a difference that **pre-dates that fix and was never recorded**: R previously rendered these cells through `as.matrix()`/`format()` (`1.0e+05`, `1.5e+00`), so the two implementations already disagreed, differently and vector-wise. The fix moved R's spelling and did not remove the divergence, which is why the row is opened now rather than closed. **Narrow by construction:** a mapping set read from a `.sssom.tsv` is all character in both implementations, where every renderer agrees, so this is reachable only from an **in-memory** mapping set a caller builds with a typed column. Measured 2026-08-25, both sides, same fixture: for a typed `mapping_date` the two now emit byte-identical tables (`0999-01-01` before `1000-01-01`, padded, sorted by the spelling they emit), so the *date* half of this row is convergent and only the numeric and instant spellings differ. Neither spelling is more correct — `1e+05` and `100000.0` are the same double — but neither is the canonical value token either side already owns. **Retirement condition:** both implementations render a non-character SSSOM cell through their own canonical value renderer (`.ms_format_number_token()` in R, `format_number_token()` in Python), which row 36 records as agreeing, instead of the language's default scalar conversion. Nothing owns that today, and this row is deliberately not claiming a milestone it cannot name. **B-351 (2026-10-08) adds one consequence:** the canonical `double` rounding (`confidence`, `reviewer_agreement`, `similarity_score`) runs on each side's own rendering and only on a plain decimal, so an in-memory `0.0005` is `5e-04` in R, left as it is, and `0.0005` here, rounded to `0.001`. Reachable only from a typed in-memory column, as above; the retirement condition is unchanged. *(Met on 2026-12-31: both renderers that it names are now used, and `0.0005` is written as `0.001` in both.)* |
| 60 | Ahead (R) — **direction not yet ruled** | `create_sdp()` refuses a doomed write **before inference** in metasalmon and **after** it in metasalmonpy. R re-tests the write directory early (`R/package-helpers.R`, just after `path` defaulting) so a call that will be refused never reaches `infer_salmon_datapackage_artifacts()`; metasalmonpy has no early guard at all and reaches the same decision inside `write_salmon_datapackage()`, having already run the full inference | **Previously unregistered in both registers**, and found by the Q15 work rather than by the audit that produced rows 54–58: R's early copy of the gate had to be moved along with `.ms_check_package_write_dir()` or the coarser guard would have silently won, and the mirror turned out to have no counterpart to move. Measured, not read (2026-08-24, against metasalmon `main` @ `1e473c6` post-fix and metasalmonpy `main` @ `b4323fb`): `create_sdp()` into an existing non-empty directory with `overwrite = FALSE` runs `infer_salmon_datapackage_artifacts()` **0 times in R and 1 time in Python**, and the mirror emits its "Seeding semantic suggestions…" notice before raising `FileExistsError`. **The outcome is identical on both sides — the same refusal, the same class of message — so this is a cost-and-side-effects difference, not an outcome one**, which is exactly why it survived: no assertion about the result can see it. It is not free, though. With `seed_semantics = TRUE` the wasted work is the whole retrieval pass, and with `llm_assess = TRUE` it is billable LLM requests spent on output that will be refused. R pins its half deliberately (`test-package-helpers.R` asserts the mocked `suggest_semantics()` was called **zero** times). **Direction deliberately not ruled here.** Under the 2026-08-17 amendment a divergence opens the question of which side is right rather than settling it, and this one has a real argument each way: an early guard duplicates a check and can drift from the authoritative one — which it just did, for the whole life of row 54 — while the mirror's single-check shape pays for that tidiness in wasted retrieval and possibly in money. Raised as [Q17](questions.md). **Retirement condition:** Brett rules whether `create_sdp()` should refuse before inference; the losing side adds or removes the early guard, both sides pin the number of inference passes a doomed call makes, and this row records the ruling rather than the divergence |
| 61 | Idiom (byte-level; **unregistered until 2026-08-24**) | The `REVIEW:` marker is written with a trailing space in metasalmon (`.ms_review_iri_prefix()` returns `"REVIEW: "`, so a marked slot reads `REVIEW: https://…`) and without one in metasalmonpy (`package_io._mark_review_iri()` returns `f"REVIEW:{text}"`, so it reads `REVIEW:https://…`). Every **detector** on both sides tests the prefix `REVIEW:` with no space — `.ms_is_review_iri()`, `package_io._has_review_marker()`, the EML and KNB publication guards — so each side recognises the other's marker, and strict validation refuses both | Found by the Q16 differential (2026-08-24), which drove one column through both `create_sdp()` implementations and diffed the written `column_dictionary.csv`: the two agreed on which six slots to fill and on marking all six, and disagreed on one space per marked value. **Registered rather than converged, deliberately.** Brett's Q16 ruling was about *which slots a prefill may fill and that it must be marked*; the marker's exact bytes were not put to him, and changing them would move the four already-marked roles' output too — a wider user-visible change than the ruling authorises, against tests that pin the current spelling on both sides (`test_current_workflow.py`, `test_validation_hardening.py` here; `.ms_review_iri_prefix()` throughout the R suite). **The reason to record it rather than shrug is that it is invisible to every test either side has**: both suites build the expected string from their own prefix helper, so both stay green forever no matter which spelling they use, and the difference only appears when someone diffs the two packages' output bytes — which is how it appeared. The **observable marker** contract in both `AGENTS.md` files says "the `REVIEW:` IRI prefix", which is true of both spellings and settles neither. **Retirement condition:** the two sides adopt one spelling — most cheaply by metasalmonpy growing a `_review_iri_prefix()` helper and both registers recording which won — or the SDP profile specifies the marker's lexical form, at which point both adopt it and this row records the ruling. Until then, do not assume a byte differential over `column_dictionary.csv` is clean |
| 62 | Idiom (permanent) | Text extracted from a **PDF, DOCX, spreadsheet or HTML** context document is library-specific on each side, so the same document can become different excerpts. metasalmon reads a PDF with `pdftools::pdf_text()` (pages joined by a blank line), a DOCX through `xml2` (runs joined within a paragraph, paragraphs by LF), a spreadsheet through `readxl` as a tab-separated preview capped at six sheets, 200 rows and 40 columns with truncation notes, and HTML through `xml2` (body text nodes outside `script` and `style`, one per line, with a whole-document fallback when no body is present); metasalmonpy reads a PDF with `pypdf` (pages joined by LF), a DOCX with a regular expression over `word/document.xml` (runs joined by spaces), a spreadsheet through `pandas.read_excel()` rendered as CSV per sheet with no cap, and HTML with `html.parser` (body text outside script and style, with a whole-document fallback for head-only input when no body is present; parser-specific text and repair differences remain under this row; B-386, completed by the B-435 implicit empty-body and contextual no-body corrections). Everything after extraction is shared — the extension gate, the trim, the empty-file skip, 2200/200 chunking, source labels and chunk ids, token-overlap scoring and tie order — converged in metasalmonpy by hub queue **B-364** and pinned by its `tests/test_context_parity.py` on text-only fixtures that `.ms_collect_context_chunks()` and `.ms_score_context_chunks()` produced, which is why the pin is text-only. The fixture records the C-collation tie order that B-326 makes `.ms_score_context_chunks()` take everywhere; until then R's `order()` follows the session locale | Ruled 2026-09-25 when Brett took every recommendation in section 10 of the S16 execplan — `knowledge/plans/2026-09-25-s16-review-packet-contract.md`, which lands with hub pull request #187 and is cited by path rather than linked until it does — whose section 2.7 says text extracted from PDF, DOCX, XLSX and HTML "may still differ by library, recorded as an Idiom row". The shared review packet (B-326 / B-327) carries the excerpts, so a harness sees whichever side built the packet, and the packet's `context` member records each input's SHA-256, which keeps a cross-language difference visible rather than silent. Twin: row 62 of metasalmonpy's `PARITY.md`, added by its B-364 pull request, with which this row merges. **Retirement condition:** both sides adopt one extraction for these formats — one library, or one vendored algorithm — at which point the row records which; nothing on the roadmap plans that, so read this row as permanent |
| 63 | Legacy (the deprecated in-package model call; **retires with the removal release**) | The differences between the two in-package model-call paths that survive the S16 convergence items, gathered under one number because they share one retirement: **exploration** (R asks the model for alternate queries on low-confidence answers of several kinds, `.ms_llm_explore_record()`; metasalmonpy retries on `retry_search` only), **zero-candidate targets** (metasalmonpy assesses a target with no candidates; R's in-package path does not), **the shortlist depth the generic path shows the model** (R `head(group, top_n)`; metasalmonpy every candidate of the target), **the bundle retry's excerpts** (R rebuilds them with the merged candidates; metasalmonpy reuses pass 1's), **request bodies** (the five differences Q-54 lists) and **the environment variables read** (R nine, for model, key, base URL and reasoning effort, and it aborts without an OpenAI model; metasalmonpy a `{PROVIDER}_MODEL` and `{PROVIDER}_BASE_URL` per provider plus the four key variables, and a default OpenAI model). Chunking and scoring (B-364), the bundle validators (B-360), the retry-query classifier (B-362), the retry merge (B-363) and the escalation precondition (B-361, landed here) converge in the shared code under those items, in this train, and are not listed | Measured 2026-09-25 for the S16 execplan (sections 0, 1 and 8) at metasalmon `ae16b42` and metasalmonpy `f1f7230`, and restated here after the convergence items. Registered as one *legacy* row rather than one row per difference (decision 16 of the execplan): the path these differences live in is deprecated here by B-326 (this change) and is deprecated in metasalmonpy by B-327, queued in the same train, and both are deleted by S16 step 3 (B-329 / B-330), so nothing here is worth converging, and the one thing worth recording is that the differences exist and are known. **None of them reaches the review-packet contract** the S16 execplan defines and B-326 / B-327 implement: its context algorithm (B-364, with row 62 recording what stays library-specific), bundle validators (B-360), escalation rule, zero-candidate handling, excerpt reuse and depth are one design in both languages; the contract's own idioms — the packet's `producer` member, how the deprecation is detected, and schema enforcement — are registered with B-327, once the Python side exists to describe. **Twin:** metasalmonpy `PARITY.md` row 63, opened as metasalmonpy pull request #60 from the hub side. **Retirement condition:** the removal release deletes both paths; this row retires by deletion with the code, in the pull requests that delete it |
| 64 | Ahead (Python), **converged in R by B-310** — ruled 2026-09-25 (Brett): R moves | Before B-310, R selected every factor or character column within its code-list limit, so date text seeded code rows even when the dictionary typed it `temporal`. R now applies the same shape-only date and successful date-time parse test as Python `metadata._text_reads_as_dates()` (B-188). Both trim and ignore blanks for that decision, preserve original code-value bytes when a list applies, and exempt explicit factor/Categorical declarations. No capability differs | **Found by the first Codex review of metasalmonpy pull request 44.** pandas guesses no dates, so the mirror had to exclude date text to match R's readr-loaded input; R's in-memory input retained the difference. B-310 moves R as Brett ruled. Its test on the bundled sample read entirely as character pins that `START_DTT` and `END_DTT` seed no rows, with `SPECIES` as a positive control. Date-time failure, blank text, factor intent and preserved code bytes are pinned too; all 41 date-token/column cases in Python `e81cacd` agree. The mirror's row-64 record update follows this R change in a separate Python pull request under the queue item's explicit repository boundary |
| 65 | Idiom (the review-packet contract, hub B-326 / B-327; **(b) retires with the removal release, the rest are standing**) | Seven places where the shared contract is delivered in each language's own way. **(a) `producer`:** the packet names the implementation that wrote it (`metasalmon` or `metasalmonpy`), its version and the function (`write_semantic_review_packet` or `ingest_semantic_assessments`); with `packet_id` it is the one member `packet_id` excludes, so the two packages' packets for the same inputs differ in those bytes only. **(b) How the deprecation is detected and delivered:** R asks `missing()` of each `llm_*` argument, so `llm_assess = FALSE` passed explicitly warns; Python cannot tell an omitted argument from one passed at its default, so an argument warns here when it holds a value other than its default. R warns with a classed `cli_warn()` (`metasalmon_llm_deprecated`, `deprecatedWarning`) on every call and is silenced suite-wide by the option `metasalmon.llm_deprecation_quiet`; this package raises `LLMDeprecationWarning`, a `FutureWarning` subclass so an end user sees it, is silenced by a warnings filter (`tests/conftest.py`), and under Python's default filter shows once per call site. Both warn once per top-level call, after the opt-in warnings, and `chat_decomposition()` on entry. **(c) Schema enforcement:** neither package validates a packet against the vendored JSON schema at run time -- the builder produces the shape, the ingester checks version, integrity and binding. metasalmon's tests validate golden packets with `jsonvalidate` (ajv) where it is installed; this package's tests check every golden and every Python-built packet against the schema's own keyword set with a small checker in `tests/test_semantic_review_packet.py`, because no schema library is a dependency. **(d) A file-level error** is `SemanticReviewError` with the stable code in `.code`, where R signals a condition of class `metasalmon_semantic_review_<code>` carrying `code`. **(e) Error-row text** (`llm_error`) is each implementation's own wording; the fixture README compares it for presence, not words (this package uses R's words where it can). **(f) Arguments and results:** the functions return dicts where R returns lists, `not_covered` is a DataFrame, `code_scope` is matched exactly where R's `match.arg()` also accepts a unique prefix, and the summary prints to stdout (row 9's idiom). The validator findings ride on the record's `attrs["semantic_validator_findings"]` column by column, as `DataFrame.to_dict("list")` renders the findings frame (`semantic_review_ingest.findings_attr()`), where R attaches the findings tibble as the record's `semantic_validator_findings` attribute: `pd.concat()` compares its inputs' `attrs` whenever every input has some, and a DataFrame there has no truth value, so two records that each carried the frame could not be concatenated (hub B-425, the hazard B-370 removed from the retriever). `pd.DataFrame()` of the attribute is the frame, with its nine columns even when there are no findings, and the ingest result's `findings` member is the frame itself; the deprecated in-package call still attaches a frame, and retires with it. *(Amended 2026-09-26, hub B-425.)* **(g) An explicit source list** *(amended 2026-10-08, hub B-421)*: both packages now record it in the packet, and hand it to `search_fn`, as the normalised list (each name trimmed and lower-cased, a missing or empty name dropped, a repeat dropped after its first appearance; `llm_review.make_source_policy()` here, `.ms_semantic_source_policy()` there), so a source named in capitals is searched in both and the packet records the names searched. When this row was written, R recorded and passed the list as given and its `find_terms()` searched a capitalised name as nothing; metasalmon pull request 211 (B-421) converged R on this package's reading, and this package's pull request 75 moved the recorded `explicit_allowlist` from the list as given to the normalised list, which is what R has recorded since 211. The retrieval-layer difference B-327's report flagged to the hub is retired with it, and no difference remains under this clause | **Byte identity except `producer` is met** (decision 4 of the S16 execplan): every shared case's pass-1 packet, and `retry_gain`'s continuation packet, is byte-identical to metasalmon's once `producer` is removed, and `tests/test_semantic_review_parity.py` hands every case across the language boundary in both directions, run against metasalmon `main` @ `33e65e4`. *(Re-measured 2026-09-26 for hub B-425 against metasalmon's B-424 branch, on the seventeen cases that include `code_roles`, after both packages moved a target unit's key to `target:<slot_id>|<dictionary_role>`: byte identity producer aside still holds, in both directions.)* None of the seven changes what a packet says or what an ingest records. Registered with B-327 because metasalmon's row 63 (and B-326's pull request) said the contract's own idioms would be, once this side existed to describe. **Twin:** metasalmon `knowledge/parity-deviations.md` row 65, opened from this side; its text is in B-327's report for the hub to land. **Retirement condition:** (b) retires with the removal release (0.7.0), which deletes the deprecated call; (a) and (c)-(g) are standing idioms and do not retire while the contract stands |
| 66 | Idiom (pinned ontology releases, tern ECOSYSTEM M-12; standing) | Four places where pinned-release reads are delivered in each language's own way. **(a) Pins:** metasalmonpy's `find_terms()` takes `release` and `snapshot_dir` as a mapping keyed by ontology (`{"smn": "0.0.3"}`) where metasalmon takes a named character vector or list (`c(smn = "0.0.3")`); both trim and lower-case the names and refuse any but smn and gcdfo. **(b) Errors:** a release that cannot be read as asked raises metasalmonpy's `OntologyReleaseError`, a `RuntimeError` subclass, where metasalmon signals a condition of class `metasalmon_ontology_release_error`. **(c) The record:** metasalmonpy puts it in `attrs["ontology_release"]` as a DataFrame, with `None` where metasalmon's `"ontology_release"` attribute tibble has `NA`. **(d) Where `find_terms()` downloads a remote release:** metasalmonpy uses a temporary directory of its Python process's own, made on first use and removed at exit, where metasalmon uses the R session's `tempdir()`; `fetch_salmon_ontology()` uses `<cache_dir>/releases/` in both. | The same releases are read, checked against the same manifests and recorded with the same columns, and metasalmon's `tests/testthat/test-ontology-release.R` and metasalmonpy's `tests/test_ontology_release.py` pin the same role-hint table against one set of fixtures (`tests/testthat/fixtures/ontology-release/`, vendored there byte for byte as `tests/data/ontology_release/`). Nothing here changes what a pin reads or records. **Twin:** metasalmonpy `PARITY.md` row 66. **Retirement condition:** none; these are standing idioms |
| 67 | Ahead (Python) for (b); metasalmon is stricter in (c) to (e), and the writers differ in (f) and (g). (a) is closed, metasalmon moved (hub B-526) (a hand-edited `datapackage.json`, hub B-463) | **Closed:** **(a)** `pathX` for `path`, or `licensesX` for `licenses`. Up to 0.6.3 metasalmon read a key by the start of its name, so it took the misspelled key for the real one. It reads the whole name now, as metasalmonpy does, and both report the real key as missing. **metasalmonpy is stricter:** **(b)** Comments in the JSON, an integer of more than 4300 digits, or brackets nested thousands of levels deep. metasalmon reads such a file, and metasalmonpy cannot parse it. **metasalmon is stricter in the default mode, and both refuse under `require_iris`:** **(c)** A string, a number or a boolean as the whole document, as `resources` or as an entry of `resources`. metasalmonpy reports it under `datapackage_consistent_with_csv_metadata`. `.ms_collect_composite_hint_values()` indexes it first here and stops on an internal R error (B-476). **(d)** In a package with no metadata CSVs: a list of two or more values, or of empty lists or objects, as a text of the dataset, which metasalmonpy joins into one text; a number, a boolean, a list or an object as the `title` or `description` of a resource, where the package has two or more tables; a list or an object with two or more values in the same place, where it has one table; and a blank `type` of a field. A `licenses` that is empty or starts with an empty entry was here too, and both read it as a blank license since B-526. **metasalmon is stricter, with a warning in the default mode:** **(e)** The same number or boolean in the descriptor and in a CSV, with more than 15 digits or written `2019.0` or `True`, as metasalmonpy wrote it up to 0.6.3. metasalmon itself gives 0.1 + 0.2, 1e22 or a date-time in a title two spellings, and then refuses its own package. **The writers differ:** **(f)** Under a key a person added, metasalmonpy keeps an integer as typed and a decimal to double precision, and metasalmon keeps 15 significant digits of both. **(g)** For a `primary_key` with an empty part, `id,,v`, metasalmon writes `["id", "", "v"]` in the descriptor and metasalmonpy `["id", "v"]`. For a date whose year has fewer than four digits, `99-01-01`, metasalmon pads the year in the descriptor and metasalmonpy does not. Each package then reports the other's file | (c) and (d) come from how R indexes a list, (b) from Python's JSON decoder, and (e) and (f) from how R prints a number. None is a choice, so none is copied, and (g) needs a malformed value. Measured 2026-12-23 for B-463 against metasalmon `8143c8e2`: both packages validated 2557 edited descriptors, 1188 of them with no metadata CSVs, in both modes. 159 of the 5114 verdicts differ, all of them (a) to (e). Under `require_iris` 22 differ: (a), (b) and (e). Measured again 2026-12-25 for B-526 on 104 edited descriptors, 52 of them with no metadata CSVs: (a) and the `licenses` of (d) no longer differ, and every other shape in (c) and (d) still does. **Twin:** metasalmonpy `PARITY.md` row 67. **Retirement condition:** metasalmon reads the shapes in (c) and (d) without an internal error, and writes a number once and in full, and the two writers agree on (g). (b) then stays, as a property of the two JSON readers |
| 68 | Ahead (Python), **converged in R by B-483 on 2026-12-23** (two writes that lose what the user gave) | **(a)** Two tables with different data that would be written to one path, for example `2019/sites.csv` and `2020/sites.csv`, which both become `data/sites.csv`. `write_salmon_datapackage()` in metasalmonpy stopped, and metasalmon wrote the second over the first and deleted both original files. **(b)** `set_sdp_column(required = 1)`, or any value other than TRUE, FALSE or that text. metasalmonpy refused it, and metasalmon wrote `1`, which it then read as not required. metasalmon now refuses both | Python moved first, because strict validation now sends a person to this rewrite after a hand edit. metasalmon followed in pull request #316 (`aae37818`). Run 2026-12-23 with that metasalmon and metasalmonpy `a134e1e`: eight packages whose two tables have the same, a respelled or a separate path give the same outcome and the same data files in both, and 15 values of `required` are accepted or refused alike. Pinned here by `tests/testthat/test-sdp-rule-dispatch.R` and `tests/testthat/test-sdp-field-setters.R`. **Twin:** metasalmonpy `PARITY.md` row 68, which on 2026-12-23 still gave the difference as open. **Retirement condition:** met. The row keeps its number |
| 69 | Idiom, and ahead (Python) in (b) and (c) (the two files that only the term list reads, hub B-462) | Validation compares the IRIs of the reviewed-selections ledger and of `metadata/semantic_vocabulary.csv` with the shipped list of smn and gcdfo terms, and no other check reads these files. Each difference below can change whether `require_iris` refuses the package. **metasalmon is stricter:** **(a)** The ledger of a package that has an EML mapping sidecar, where metasalmonpy is installed without PyYAML. The sidecar can name the ledger, and reading it needs the `[eml]` extra (row 14). metasalmonpy then passes strict validation with the warning "The reviewed semantic selections were not checked". metasalmon refuses an invented term in that ledger. **metasalmonpy is stricter:** **(b)** A row with more fields than the header. Both read the row, and both warn. readr joins the extra fields to the last column, so where `decision` is last, a comma at the end of the row makes it `accepted,`, which selects nothing, and metasalmon passes an invented term (B-520). Where `iri` is last, metasalmon refuses the real term `<IRI>,` and metasalmonpy passes it. **(c)** A cell that names the row, such as `column_name`, and is not UTF-8. metasalmon stops on the name, reports the ledger as not checked, and passes (B-520). metasalmonpy refuses an invented term in the row. A byte that is not UTF-8 in the `iri` of an accepted row of the ledger, or in any `iri` of the vocabulary, stops both, and one in any other cell stops neither (hub items B-522 and B-523). **The readers differ:** **(d)** With a quote that is never closed, metasalmon takes the rest of the file for one cell and compares the IRIs that it has, and metasalmonpy reports the file as not checked. With two columns named `iri`, metasalmon renames both and reads neither, and metasalmonpy reads the first. **(e)** A sidecar that gives the ledger as a list of one path. metasalmon takes the item as the path, and metasalmonpy takes only text as a path, so it reads each ledger that the package has | (a) is metasalmonpy's dependency boundary: its core is pandas and requests, and validation is on the core path. (b) to (d) come from the two CSV readers, and (e) from R's YAML reader, which makes a list of one text the same as the text. Measured 2026-12-24 for B-462 against metasalmon `efc94cac`, in both modes: (b) to (d) on 14 packages with such files, and (e) on two. Pinned in metasalmonpy by `tests/test_shared_vocabulary_terms.py`, and for (e) by `tests/test_semantic_iri_ledger_authority.py`. No test pins it here. **Twin:** metasalmonpy `PARITY.md` row 69. **Retirement condition:** (a) when the core of metasalmonpy reads the sidecar's ledger name without PyYAML; (b) and (c) when B-520 lands; (d) and (e) when validation itself checks the form of these files, on both sides |
| 70 | Open (which columns are searched, hub B-600) — **not yet ruled** | `suggest_semantics()` leaves out a `categorical` column that no row of `codes.csv` names, unless its name, label or description names a place. metasalmonpy searches for the term of every such column. An `attribute` column follows metasalmon's rule in both packages (hub B-598) | Older than hub B-598, which found it and kept it, because two tests of metasalmonpy depend on the search. Hub item B-600 asks Brett which side is right. metasalmonpy's `PARITY.md` row 70 is the same difference. |
| 71 | Gap (deprecations metasalmon has and metasalmonpy does not; **closes in 0.7.0, hub B-624 / B-625**) | metasalmon has deprecated three older entry points, and metasalmonpy still takes each of them without a warning. **(a)** `edh_build_iso19139_xml()` is a deprecated alias of `edh_build_hnap_xml()` in metasalmon and has no `profile` argument. In metasalmonpy it is the function that builds the XML, `edh_build_hnap_xml()` calls it, and `profile="iso19139"` still writes the generic ISO 19139 record. **(b)** metasalmon's `create_sdp()` warns on `edh_profile` (and the spellings `EDH_Profile` and `EDH_profile`) and on `edh_xml_path`, refuses any profile but `dfo_edh_hnap`, and always writes `metadata/metadata-edh-hnap.xml`. metasalmonpy's `create_sdp()` has neither argument. Its deprecated `create_salmon_datapackage_from_data()` (row 43) takes both and follows them, so it can write `metadata-iso19139.xml`, or a file at any path. **(c)** `validate_semantics()` ignores `entity_defaults` and `vocab_priority` in both packages. metasalmon warns that they are deprecated, and metasalmonpy says nothing. Each metasalmon warning names the release that removes it | Found by the dead-code check of both packages on 2026-12-30, and in neither register until then. Brett accepted its recommendation on 2026-12-31: metasalmon removes the three in 0.7.0 (hub B-624), which already breaks the interface by removing the model call (hub B-329, B-330), and metasalmonpy follows in the same release (hub B-625). Nothing is removed before that. No other repository of the project uses any of them, read on 2026-12-31. **Twin:** metasalmonpy `PARITY.md` row 71. **Retirement condition:** B-624 and B-625 remove them from both packages |
| 72 | Idiom (standing) | `dwc_dp_build_descriptor()` takes `python` in both packages, and metasalmonpy ignores it. metasalmon runs the Frictionless check in a separate Python process, and the argument names the interpreter. metasalmonpy runs the check in the Python that is already running, so there is no interpreter to choose | The argument stays in metasalmonpy so that a call written for metasalmon works there unchanged (Brett accepted this on 2026-12-31, from the dead-code check of 2026-12-30). Its docstring says that it is ignored. **Twin:** metasalmonpy `PARITY.md` row 72. **Retirement condition:** none while both packages have the function |
| 73 | Idiom, and stricter in part (text of a package that is not UTF-8, hub B-543 and B-544) | **(a)** Such a file stops metasalmonpy with the class `InvalidUTF8Error`, which is a `UnicodeError` and so a `ValueError`, and not a `UnicodeDecodeError`. metasalmon has the condition class `metasalmon_invalid_utf8`. Where more than one cell has such a byte, metasalmonpy names the first by row and metasalmon the first by column. For `datapackage.json` metasalmonpy names the line. **(b)** A data file with such a byte stops the reader of both packages. metasalmonpy always did this, and metasalmon does since hub B-633. The writer of metasalmon also stops for such text in the tables that it gets. The writer of metasalmonpy has no check of its arguments, because a Python `str` is already text. **(c)** `review_metadata()` of metasalmonpy stops where such a byte is in one of the seven columns of `semantic_suggestions.csv` that it uses, in any row. metasalmon stops only for a row that was rejected, and its error names no file. `semantic_suggestions()`, `review_semantics()`, `apply_sdp_semantics()`, `write_semantic_review_packet()` and `ingest_semantic_assessments()` of metasalmonpy stop for such a byte in any column of that file, a label included, and metasalmon reads a label that has one. `write_sdp_semantic_closure()` of both packages stops for such a byte in one of the eight columns of that file that it uses, and reads one in a label (metasalmonpy since hub B-627). The error of metasalmon is "input string 1 is invalid UTF-8", which names no file | Python has no text with a byte that is not UTF-8, and R has. A stop that names the cell is the safe answer, and a label that a person reads is no reason to lose a session in metasalmon. Found while B-544 was written, by the same files in both packages. **Retires in part** with hub B-587, which gives `review_metadata()` of metasalmon the named error; the rest stands |
| 74 | Ahead (one wrong prefix in an SSSOM mapping set, hub B-555 and B-597) | Where the `curie_map` of a mapping set gives a prefix an address that has a name and then a `#` below the place of the smn or gcdfo terms, such as `smn: https://w3id.org/smn/terms#`, metasalmonpy gives one finding for the prefix, with the address to write. An invented term behind that prefix still has its own finding, and a retired one is a warning. metasalmon gives one finding for each mapping, and its advice is to correct the spelling of the term, which is not the fault | Both refuse the same packages under `require_iris`: on 560 packages in both modes every verdict agreed, and 98 of them had such a prefix. The advice of metasalmon sends a person to the wrong place. **Retires** when hub B-597 gives metasalmon the same finding |
| 75 | Idiom — **converged 2027-01-01 (hub B-650 and B-651)**, except (b) to (f) | *(Amended 2027-01-01.)* Both packages now leave out the cells that have no column where all of them are empty, and stop where one has a value. The message names the file, the row and the value. These differences stay for a damaged or packed file. **(a)** *(Gone 2027-01-01, metasalmonpy issue #167: both packages now give one warning for the cells that they leave out, with the file and the rows.)* **(b)** metasalmon knows a packed file by its first bytes, and metasalmonpy by its name. So metasalmon reads gzip content with the name `t.csv`, and plain text with the name `t.csv.gz`, and metasalmonpy stops. **(c)** From a ZIP file with two files, metasalmon reads the first and names it in a message, and metasalmonpy stops. **(d)** A value in quotes with a quote in it that is not written twice, such as `"x" y"` or `"b" "c"`, stops metasalmon. metasalmonpy reads `x y"` and `b "c"`, and stops only where a comma or a line break is in the value before that quote (hub B-664). In a table with one column, such a quote with a line break after it in its value, as in `"x" y` and then `z"` on the next line, gives two rows in metasalmonpy with no message, because no row has too few cells there, and metasalmon stops. **(e)** For a blank or a repeated column name, metasalmon gives `...2`, or `a...1` and `a...2`, with a message. metasalmonpy gives `Unnamed: 1`, or `a` and `a.1`, with none. **(f)** A metadata CSV with no header line, such as an empty `tables.csv`, stops metasalmonpy, and the message names the file. metasalmon reads it as a file with no rows and says nothing, so an empty `tables.csv` gives no tables. **Until that change:** metasalmon joined a cell with no column to the value of the last column, and its warning named no file and no row | (b), (c) and (e) come from readr and pandas. For (d), metasalmon stops because no rule says where the value ends, and metasalmonpy keeps the rule of pandas where that rule joins no rows and no cells. For (f), metasalmonpy keeps the stop of pandas, and a package with no tables and no message is the worse answer. Measured on 2027-01-01 with 21 packages, against metasalmon `93f5203f` and metasalmonpy `99755ac`. **Retirement condition:** none for (b) to (f), unless one of the readers changes. The faults of metasalmonpy that the row named left it on 2027-01-01, with hub B-664 and metasalmonpy issues #167 and #168 |
| 76 | Idiom (the stop of `prune` where the old `tables.csv` cannot be read, hub B-651 and B-670) | Both packages stop, name the data files that the call would delete or replace, and change nothing. They name the same files, except in these cases. **(a)** With two `file_name` columns metasalmon stops. metasalmonpy reads the first one, so the caller has its rows, and the call goes on. **(b)** left this row on 2027-01-01 with hub B-585: a path that is given as `data\other.csv` is now one that the writer chose in both packages, as in metasalmon since hub B-588. **(c)** A resource of `datapackage.json` whose name is only spaces has no name in metasalmon, which stops. metasalmonpy goes on. **(d)** A row of `tables.csv` that can be read has a `table_id` and a `file_name` at which the reader finds no file, such as `data\b.csv` on Linux, and the file is at `data/b.csv`. So is a resource of `datapackage.json` with such a `path`. With `prune=True` metasalmonpy stops and names the file (hub B-585). metasalmon deletes the file with no message. **A fault of metasalmon, and not accepted:** on Linux, a file name with a backslash in it, or one that is not UTF-8, stops metasalmonpy, and metasalmon deletes that file with no message. The texts of the messages differ too | (a) and (c) come from the readers, and the caller has the rows or named the file. Measured on 2027-01-01 with 150 damaged packages in both. A row with no `table_id`, in a `tables.csv` that can be read, is not part of this row: both packages stop for it since hub B-585. (d) was measured on 2027-01-01: hub B-585 asks for the stop of metasalmonpy, because the caller did not get the rows of that file, and the rule of metasalmon (hub B-542) is that `prune = TRUE` deletes the file of each row that has an id. **Retirement condition:** none for (a) and (c). (d) leaves this row when Brett rules which package moves, and that one has moved. The fault leaves this row when metasalmon names such a file |
| 77 | Idiom (standing) | *(Amended 2027-01-01.)* Both packages show a short message with the installed version and a reminder to run `check_for_updates()`: R on `library(metasalmon)`, metasalmonpy on `import metasalmonpy`. R sends it as a condition with `packageStartupMessage()`, and `suppressPackageStartupMessages()` hides it. metasalmonpy writes it to stderr on import, and the environment variable `METASALMONPY_QUIET=1` hides it. Neither makes a network request on attach or import | Python has no startup-message condition that a caller can suppress, so an environment variable does that work. The text goes to stderr, never stdout, so the output of a script stays clean. **Retirement condition:** none |

## What metasalmon 0.5.0 owes the mirror (2026-08-25) — a port and one amendment

**B-350 canonical SSSOM/TSV owes metasalmonpy its half, B-351 (2026-10-08).**
metasalmon's `write_sdp_sssom()` now writes canonical SSSOM/TSV and its reader
accepts a set with no `curie_map` and strips RFC 4180 quoting from a
well-formed quoted cell. metasalmonpy writes the earlier bytes until **B-351**
regenerates its R-written fixtures from this writer and matches it byte for
byte; its reader also needs **B-234** to read an undeclared built-in prefix.
Brett's 2026-09-25 ruling puts both halves in the same minor version, so this
is an owed port, not a register row; row 11 records the byte-identity window.
**This one is closed.** `B-351` landed as metasalmonpy pull request **#109**,
merged 2026-10-10 as `52611c7`.

**B-452 empty SSSOM columns owe metasalmonpy their half, B-453 (2026-12-23).**
metasalmon's `write_sdp_sssom()` now leaves out an optional mapping column that
no row fills, as the Mappings block section of the SSSOM/TSV specification says
a writer SHOULD. metasalmonpy keeps the column until **B-453**, so in that
window the two packages write different bytes, and different manifest `sha256`
values, for a set that carries such a column, and identical bytes for every
other set. That is the one exception to row 11's byte-identity claim until
then. Measured 2026-12-23 against metasalmonpy `5f11c6d`: no fixture under its
`tests/data/sssom/` holds such a column, this writer reproduces every
mapping-set fixture there byte for byte, and each package validates what the
other writes. The Python half is its own pull request because a queue item
covers one repository. **No new numbered row**: this is an owed port, not a
chosen difference.
**This one is closed.** `B-453` landed as metasalmonpy pull request **#132**,
merged 2026-12-23 as `7dac24f`.

**The repairs of 24 and 25 December 2026 owe metasalmonpy their halves (2026-12-25).** Each fault was measured in both packages. metasalmon is repaired first, because a queue item covers one repository. These are the pairs, with the metasalmonpy item second:

- A damaged package that a rewrite made worse: B-538 and **B-539**, B-540 and **B-541**, B-542 and **B-585**, B-543 and **B-544**, B-545 and **B-586**, B-546 and **B-547**. **This one is closed.** `B-539` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-541` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-544` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-547` landed as metasalmonpy pull request **#152** on 2026-12-31.
- A number that readr writes with 17 digits: B-583 and **B-584**. **This one is closed.** `B-584` landed as metasalmonpy pull request **#151** on 2026-12-31.
- An invented term that a mapping set writes as a short name: B-554 and **B-555**. **This one is closed.** `B-555` landed as metasalmonpy pull request **#154** on 2026-12-31.
- A vocabulary file that declares no term: B-524 and **B-525**. **This one is closed.** `B-525` landed as metasalmonpy pull request **#153** on 2026-12-31.
- Help texts that do not say what the checks do: B-527 and **B-528**. The second item also has a fault that only metasalmonpy has, the roles of smn terms. **This one is closed.** `B-528` landed as metasalmonpy pull request **#153** on 2026-12-31.
- The one smn parent that is proposed for each column: B-559 and **B-560**. **This one is closed.** `B-560` landed as metasalmonpy pull request **#155** on 2026-12-31.

Until the second item of a pair lands, its fault is only in metasalmonpy, from the metasalmon release that has the first item. The queue has the state of each item. **No new numbered row**: these are owed ports, not chosen differences.

**B-130 transport fixes verified in paired drafts (2026-10-01).** The paired
[metasalmon PR244](https://github.com/salmon-data-mobilization/metasalmon/pull/244)
and [metasalmonpy PR85](https://github.com/salmon-data-mobilization/metasalmonpy/pull/85)
avoid requiring final or redirect bodies and bound default attempts to30 seconds.
R uses curl>=6.2.1's public multi interface, matching complete terminal headers
to current status and preserving its typed failure callback classes. Only default
malformed-URL/redirect-limit failures receive a permanent marker; existing
injected curl/error-message rules remain unchanged. Python uses a killed-and-reaped
worker with HTTPX's public
`send(stream=True, follow_redirects=False)`/`next_request` flow, closing each
response before following. Python repair `5bfe68a` puts HTTPX>=0.28.1 in the
optional `metasalmonpy[verify]` extra, required only for the default verifier
backend. The pandas+Requests core imports and injected-requester checks remain
available without HTTPX; a missing default-backend extra raises an install hint
before requests or report writes. Requests stays for the package's other
clients and existing injected-error compatibility. This records the repaired
dependency boundary, not a new deliberate parity difference.

The earlier Requests103→final200 gap was reproduced before Brett authorized
a supported backend on2026-10-01. The retained eleven-route localhost fixture
now requires both default clients to return final200 after103, including the
same final URL, and covers withheld bodies, partial/stale headers and bounded
failures. It passes on Python3.9.6 and3.13.11 with HTTPX0.28.1/HTTPcore1.0.9.
Focused Python controls preserve cookies, origin auth and target-host netrc.
Proxy routing applies Requests' public per-request environment decision at each
hop through explicit supported HTTPX clients sharing a raw standard-library
CookieJar. Local controls cover CIDR/apex bypass, the opposite scheme-qualified
case, bare proxy URLs and three-hop cookie preservation. Both default public
reports prove one attempt for malformed URLs/actual redirect limits and three
for withheld-header timeouts; injected legacy classification remains intact. No private
urllib3/http.client shim or approved-deviation row is introduced. This closes
the demonstrated103 transport gap in the tested drafts, not the port's landing
or B-130 acceptance: both exported APIs still require Brett's critical review.
*Retires when:* the verified paired implementation is reviewed and lands on
both sides. No release number, register number or new queue item changes.

**B-130 exact-selection maintenance, 2026-10-05.** A source-bound public probe
found that the drafted verifiers could report success after truncating scalar
IRIs at a legal semicolon. The initial paired repair covered eleven canonical
metadata scalar slots, including descriptor fallback. Actual review exposed
five more declared owners in the three extension files already selected:
legacy `metadata/methods.csv` method/protocol IRIs, measurement-decomposition
concept/component IRIs, and observation-component relation IRIs. The completed
sixteen-owner map preserves these existing scalar contracts. Native validators
accept semicolon-bearing relation and component identifiers that the drafted
verifier previously omitted while reporting success; a decomposition concept
also occurs in the canonical dictionary, so its residual defect was an extra
truncated-prefix request, not omission of its full canonical identifier.
Dictionary constraints retain their declared semicolon list; SSSOM pipes and
undeclared extension fields retain their existing behavior. This is
factual completion of the existing exact-selected-IRI contract, with no new
ontology choice, deliberate parity row or report/retry contract. The October4
compatible-addition grant supersedes the older administrative API hold above;
actual independent review and required CI on each merged head remain gates.
Both implementations landed on2026-10-05: metasalmon PR244 as
`d5566476aed48f2f484a3142715d11b542f6f6c2` and metasalmonpy PR85 as
`0052455b834617ec2a50dc0f7674f3087ca7efdf`. Required checks on both exact
publications passed; substantive findings were settled and the R tool-permission
review failure was recorded with the approved independent review/test
substitution. The paired port obligation is fulfilled. Earlier draft and
administrative-hold wording above remains historical; no numbered parity row,
release or ontology decision changes.

**Strict IRI-shape port landed, 2026-10-01.** `B-343` landed as metasalmonpy
pull request **#92**, merged as `feb724a2809a808c32ffad1ba0e5844b389c6012`;
its R half `B-342` landed in metasalmon pull request **#257**, merged as
`c09a76bc7a0469d0d69025f940b7a3c4e86cdd00`. Both implement Q63's existing
absolute-IRI shape in dictionary semantic fields and table IRI fields, with
the supported constraint-list representation preserved. No new numbered
parity row or term selection was made.

**Development-version Q63 marker port landed, 2026-10-05 (B-344 → B-345).**
**This one is closed.** `B-345` landed as metasalmonpy pull request **#94**,
merged as `182f71b29a4bccde1c2088029f598a3402d87212`.
R pull request **#260** merged at 09:11:04Z as
`df940b0dcfebd3824a849fc1ddaa88ca08ceb407` from `9002a6b`; Python pull
request **#94** followed at 09:25:10Z as
`182f71b29a4bccde1c2088029f598a3402d87212` from `8231095f`. Both whole
merge trees equal their reviewed publications. This completes Brett's Q63
spelling: optional ASCII spaces/tabs, ASCII-case REVIEW, optional spaces/tabs,
then colon; stripping consumes only ASCII spaces/tabs after the colon. Unicode
spaces, dotless-i and LF/FF/VT exclusions and raw suffix bytes are retained.
Cell detection/stripping share the predicate. Decoded EML/ORE checks visit
emitter IRI locations while retaining the inherited exact case-sensitive
whole-document `REVIEW:` refusal and ordinary narrative boundary.

The B177/B230 all-four-file sweep retains malformed-shape ownership when Q63
excludes a former marker: the six dictionary fields and swept `*_iri` columns
in dataset/tables/codes. Dataset protocol and table method/protocol retain
their unconditional placement owners, preventing duplicate findings. New
separate RED/GREEN regressions in both packages reproduce and repair the
codes term/vocabulary and custom dataset/codes strict gap; default validation,
blank/admitted-marker paths and every package byte remain unchanged. Current
head hosted gates and independent implementation proof passed before merge.

This is the completed already ruled port, with no new numbered parity row,
version change or ontology selection. **Row 61's deliberate producer-byte
distinction and Q18 are unchanged:** R emits a space after `REVIEW:` and
Python does not. Q63 governs recognition/stripping, not that registered output
spelling.

**SSSOM tag-refusal port landed, 2026-10-01.** `B-353` landed as metasalmonpy
pull request **#88**, merged as `7a2305bdc86ac53271f310c9845f16f922dae8b5`;
its R half `B-352` landed in metasalmon pull request **#255**, merged as
`13460ed0484b10082b89c4dec33820d70386ddac`. Both readers now refuse tagged
metadata under Q62 while retaining literal bang text. This is the existing
ruled port; no new numbered parity row is owed.

**Development-version port, 2026-09-30: crosswalk review (B-120 → B-426).**
NuSEDS-prefilled code IRIs now retain candidates and appear in the default
console queue while they still hold their original prefill and have no recorded
decision. `prefill_origin` and `prefill_iri` are package-owned suggestion
columns, preserved when a harness assessment refreshes the shortlist; the
frozen target/assessment contracts and crosswalk term choices are unchanged.
metasalmonpy owes the same behaviour and the R regression's twins: explicit
caller IRIs remain final, code scope `none` performs no code discovery, and
manual edits or applied decisions close the default slot. B-426 follows B-327
(B-327 **landed 2026-10-08 as metasalmonpy #72**, merged as `de7eca8`)
because its active packet branches edit the same Python paths. The release
index links this debt; it is an owed port, not a deliberate register difference.
**B-426 landed 2026-10-10 as metasalmonpy #110**, merged as `24057c2`
(handoff ref `agent/B-426/a-11395cdb8864b5ec`): the port, with twins of
B-120's two regressions, RED on Python `main` `de7eca8` before it. One R line
has no Python counterpart on purpose: B-120's exemption inside
`.ms_prepare_review_suggestions()` attaches to a create-time filter
metasalmonpy never had, which is the second of the two findings below.

**Two differences the B-426 port found that neither register names
(2026-10-08).** Measured on metasalmon `main` at `4686d93` against metasalmonpy
at `de7eca8` plus B-426; both are in R no later than 2026-09-25 (the oldest
commits `git log -S` returns for either name are that day's merges `ef46094`
and `a18148e`), and neither this register nor `PARITY.md` mentions either.
**(1) The method role for a procedure-named column's codes.** R's code-target
discovery (`parent_names_procedure` in `R/semantic-suggestions.R`) gives the
codes of a non-measurement column the `method` role when the column's name,
label or description matches
`\b(method|protocol|procedure|gear|estimat\w*|enumerat\w*|technique|survey type)\b`,
and `entity` otherwise; metasalmonpy's `semantics.py` gives every
non-measurement column's codes `entity`. For `ENUMERATION_METHODS` that is
`method` in R and `entity` in Python (probed on the B-426 tree: the Fence rows'
`dictionary_role` is `entity`, the column's `column_role` `categorical`), so
the two sides search different sources with different role hints and print
different `accept_suggestion()` calls for the same code; the B-426 twin reads
the role back from the suggestions rather than spelling it. **(2) The
create-time review-context filter.** R's `create_sdp()` writes
`semantic_suggestions.csv` through `.ms_prepare_review_suggestions()`, which
drops a code-scope row whose code has no description and whose label is empty
or equals its value, case folded (`.ms_code_target_has_review_context()`);
metasalmonpy's `create_sdp()` writes every row. B-120 is evidence that this
filter hides work, so for (2) R moving is a live answer and not assumed away.
Filed as the pair **B-436** (metasalmonpy) and **B-437** (metasalmon), which
retire when each is ruled per divergence and then converged or registered on
both sides; it is not a numbered row
here, because filing absence as design is the one thing this register must
not do, and it is not a port either until the ruling says which side moves.

**Development-version Q62 undefined-handle port landed, 2026-10-04.**
`B-429` landed as metasalmonpy pull request **#99**, merged as
`91fc4207883430ef9856275d2008e426584cf6a7` from `818466b8`. Native undefined
handles now refuse before closure/sidecar writes, matching the landed R B-340
reader. Known core tags, bare `!`, literal text and unrelated malformed/nonmapping
fallback remain. This completes [Q62's ruled refusal](questions.md), with
native-parser [evidence](backlog.md) and the source-backed landing in
[roadmap.md](roadmap.md); no new deliberate difference or numbered row is added.

*(The heading keeps its wording deliberately. It is a citation target: this file,
the release index in [`roadmap.md`](roadmap.md), and the retirement conditions of
queue items **B-126** and **B-165** all cite this section by name, and renaming
it to match the tense below would break four references to buy nothing. The
window's state is in the first paragraph, which is where a reader looks.)*

**The `0.4.0→0.5.0` window is CLOSED as of 2026-09-16.** metasalmon released
`v0.5.0` on 2026-08-25 (roadmap S5) while metasalmonpy was still 0.4.0, and the
window closed in two halves: **B-126** ported the behaviour as metasalmonpy pull
request **#28**, and **B-153** wrote the documentation half and moved the number
to 0.5.0. Both `AGENTS.md` files and the release index in
[`roadmap.md`](roadmap.md) read 0.5.0 with no window open. This section is kept
in the past tense rather than deleted, exactly as the role-inference paragraph
below is, because it is the record of what was owed and why it was owed as a
port; delete it and the next window's first reader re-derives the rule.

Read the rest as that record, and note first what the window did **not** owe:
**no new numbered rows**, and none was added. None of the nine functions the
release adds was a deliberate difference — they were simply not built in Python
yet — and filing absence as design is the one thing this register must not do. It
would also break `tests/testthat/test-parity-register-guard.R`, which fails on a
number present in one register and not the other, so a row added here without its
twin turns CI red in both repositories. **A port was owed, not rows.** The one
amendment that *was* owed, to row 31, was made in place by #28.

**One thing the closure found that this section did not predict**, recorded
because it is the shape the next window will take too: the behavioural port was
not enough to make the number true. metasalmon 0.5.0's own NEWS entry leads with
a *documentation* claim — a package reaching
`validate_salmon_datapackage(require_iris = TRUE)` "without opening a single file
in a spreadsheet" — and for twenty-two days metasalmonpy exported all eleven
calls, listed all eleven in its API reference, and named **none of them** in
`guides/semantic-review.qmd`. **A window that ships a workflow owes its
documentation half, and the split is worth planning rather than discovering.**

**What the port owed**, measured 2026-08-25 against the metasalmonpy tree:
zero hits for all nine names (`review_semantics`, `accept_suggestion`,
`reject_suggestion`, `apply_sdp_semantics`, `review_metadata`,
`set_sdp_dataset`, `set_sdp_table`, `set_sdp_column`, `set_sdp_code`); zero
hits for `decision_reason`; no accessor for the suggestion attributes, so the
only Python path is the raw `df.attrs[...]` and `read_salmon_datapackage` never
reads `semantic_suggestions.csv` back at all; no consumer or even parser of the
schema's `constraints.required`, which `review_metadata()` is built on; and the
descriptor's `contributors` / `licenses` blocks still inline in `package_io.py`
rather than extracted. The **#118** defect is alive there in the same shape at
`semantics.py:1294`.

**All of that is closed.** `B-126` landed as metasalmonpy pull request **#28** on
2026-09-16: all nine functions and both accessors, `decision_reason` with
decision replay on queue rebuild, `read_salmon_datapackage()` reading
`semantic_suggestions.csv` back, the first consumer of the schema's
`constraints.required`, and the #118 exemption at the line this paragraph names.
`B-153` **landed 2026-09-16 as metasalmonpy #33**, `67fb486`, closing
the documentation half and moving the number. The
measurement above is kept as the dated measurement it was, not corrected in
place: it is the evidence the port was owed, and rewriting it would leave the
section asserting a gap with nothing showing there had been one.

**One behaviour #28 ported differently, found 2026-09-23: a schema the options
select.** metasalmonpy's `review_metadata()`, its four setters and its
validator's blank-required collector read the bundled schema under every setting
(`_SCHEMA_SOURCE = "vendored"`), so a schema selected with
`set_sdp_schema_source()` or `set_sdp_schema_base_url()`, or their environment
variables, reaches the writers and not the scan, the setters or the collector. R
has honoured a selected schema throughout: before hub item **B-175** it read every
setting through the loader, and since B-175 (pull request #145) it reads the
bundle only under the default options and a selected schema as the writers do.
That is the Codex finding against #145's first head, which had copied the Python
shape. **Owed as a port, not a row**: nobody chose the difference, and
`AGENTS.md` says an option that will be ignored should warn rather than silently
no-op. The port is hub item **B-215**, and the measurement is in `backlog.md`
under *The 2026-09-23 queue sweep*. Recorded here and in the release index in
the same change, as the rule there requires.

**This one is closed.** `B-215` landed as metasalmonpy pull request **#47**
(`ed5e22e`) on 2026-09-25. `review_metadata()`, the four setters and
`validate_salmon_datapackage()`'s blank-required collector now read the schema
the options select through `_schema_source()`, the twin of R's
`.ms_sdp_schema_options_are_default()` rule: the bundled copy, with no network
call, under the shipped settings, and otherwise the loader's schema, as the
writers read it. Codex review carried the port on to R's writers: under a
selected schema the setters, `write_salmon_datapackage()` and
`apply_sdp_semantics()` add each declared column a file lacks, empty, and write
the declared order, as R's `.ms_align_cols()` does, and every file is
byte-identical under the shipped settings, measured. One part remained unported after B-215: `normalize_*()` synthesised a bundled
field that a selected schema removed, and the writers put it after the declared
fields, where R wrote no such column into a frame that lacked it. That predated
the port. The B-215
workpad found it by reading both sides, and the 2026-09-25 queue sweep measured
it on `2405df2`, before the port, and on `f1f7230`, after it. Its metasalmonpy
queue item is **B-252**. **This one is closed.** `B-252` landed as metasalmonpy
pull request **#82** on 2026-10-05, merge `420a8058157fbbca701b29856f1d3e2d49cbb25f`
from reviewed publication `cd9f295173bf47874e4839a5504897d01ff5ff71`. The
selected-field/default-byte controls, caller extras and dictionary validator
contract remain preserved.

**The multiline phrase-anchor mirror is closed.** `B-385` landed as metasalmonpy
pull request **#102** on 2026-10-05, merge `ca49d48e9ee542cf2c36e5d673a770368d1b01a2`
from reviewed publication `49db028b51e7c20f63d4320dcf6084b18e84bf46`.
It follows R `B-384`/pull request #259, merged `126e576e2747fb25c99199a4559d348415649a46`:
phrase anchoring uses the first token across newlines while preserving existing
identifier, markup, first-token underscore/hyphen and phrase-boundary guards.
The existing `multiline_chunk_phrase_anchor_quirk` expectation was regenerated
by the unchanged R oracle against landed source; it is the sole expected-value
change. This records the completed existing convergence, not a new deliberate
parity difference or numbered register row.

**Correction, 2026-09-30 (B-252): the source-only R premise was too broad.**
Paired executable probes at R `3364b975` and Python `e81cacd` show that
`create_sdp()` writes both `update_frequency` and `constraint_iri` under a
schema omitting them: inference supplies those columns and both aligners
preserve extras. R `validate_dictionary()` also synthesizes `constraint_iri`
from truly absent input, independent of the schema. The measured port is the
full Python writer's static normalization of dataset/table/codes inputs that
genuinely lack an omitted optional field, plus table inference's static
alignment of its minimal frame. [Python pull request 82](https://github.com/salmon-data-mobilization/metasalmonpy/pull/82)
uses selected-schema alignment for these paths, preserving caller extras,
reader normalization, and the dictionary validator's semantic-field contract.
Its tests retain the original inference case as an extras-preservation control,
execute all four setters and review write-back, and compare default output
bytes with a pre-fix baseline. No parity-register row is spent. This records the
proposed implementation and its evidence, not a landing; the port remains owed
until that pull request merges.

**The development version after 0.5.0 adds to what the port owes (2026-09-12):
validation.** `validate_salmon_datapackage()` now checks required-column
nullability, blank schema-required metadata fields (through the same schema
parse `review_metadata()` reads), and refuses corrupt SSSOM and
measurement-decomposition artifacts, gated on manifest presence (backlog #49,
pull request #111). The Python counterpart is `package_io.py`'s
`_collect_package_validation_issues()` / `validate_salmon_datapackage()`, which
the port wires to `sssom.py`'s and `measurement_decompositions.py`'s validators;
`package_io.py` imports neither today. Queued as **B-124**, blocked by B-49. It
did not land in the same stream because the hub claim that produced #111 covers
one branch in the item's repository, so the port is a separate queue item
rather than a deviation row.

**This one is closed.** `B-124` landed as metasalmonpy pull request **#29**
(`1e9245c`) on 2026-09-16, changing `package_io.py` — the file this paragraph
named as importing neither validator — which now wires
`_collect_package_validation_issues()` to `sssom.py`'s and
`measurement_decompositions.py`'s validators, and adds the required-column and
schema-required-field checks the R half shipped. Its entry sits under
`CHANGELOG.md`'s `## Unreleased`, not `## 0.5.0`, because it merged after the
number moved and before the tag. The paragraph above is kept rather than
rewritten because it is the record of what was owed and why it was owed
separately; what changed is the tense. This is R-shipped-first lag being closed,
so it mints no numbered row.

*(Recorded 2026-09-16 on a Codex finding against the state transition that closed
it, which is the **fourth** time a sentence about owed work has outlived the
work — the note under `B-125` above called the third one out and stated the rule
it was breaking. The rule holds and is restated because restating it is evidently
not enough: **a catch-up window changes in both places in the same change**, and
"both places" means this register **and** the release index in `roadmap.md`.)*

**The development version after 0.5.0 adds to what the port owes (2026-09-12):
role inference.** `infer_column_role()` now types an enumerable string column
(character or factor with 1–30 distinct non-missing values, the seeder's own
criterion) `categorical` in the three places it answered `attribute`, per the
Q29 ruling of 2026-09-05 (backlog #95, pull request #112). The Python
counterpart is `infer_column_role()` in `dictionary.py`, and its seeder
`infer_codes_from_resources()` in `metadata.py`, which applies it. It did not
land in the same stream because the hub claim that produced #112 covers one
branch in the item's repository, so the port was a separate queue item rather
than a deviation row.

**This one is closed.** `B-125` landed as metasalmonpy pull request **#30**
(`786b3cb`) on 2026-09-16, changing `dictionary.py` and `metadata.py` — the two
files this paragraph named as still answering `attribute` — with
`tests/test_dictionary.py` and `tests/test_codes_target_categorical.py` pinning
it. The paragraph is kept rather than deleted because it is the record of what
was owed and why it was owed separately; what changed is the tense.

*(Corrected 2026-09-16, on a Codex finding against the state transition that
closed it: setting the item `done` left this passage and the release index still
advertising the gap. That is the drift the release index exists to catch,
arriving in the register instead — and the third time in one night that a
sentence about owed work outlived the work. The rule the roadmap states for
additions holds for closures too: **a catch-up window changes in both places in
the same change.**)*

**The development version after 0.5.0 adds to what the port owes (2026-09-15):
the migration report's no-op shape.** `migrate_sdp_methods()`'s
nothing-to-migrate early return now builds the same three-column
`report$tables` frame — `table_id`, `method_iri`, `columns` — that its
populated build and its no-placement return already built, so a caller reading
`report$tables$columns` gets an empty character column instead of `NULL` in
exactly the case where the package was already clean (backlog #112, pull
request #117). Brett ruled the three-column shape on 2026-09-14, for both
implementations. The Python counterpart is `migrate_sdp_methods()` in
`sdp_methods.py`, whose no-op exit returns
`pd.DataFrame(columns=["table_id", "method_iri"], dtype=object)` at
`sdp_methods.py:1086-1088` while its placements frame at `:1141` already names
all three. Queued as **B-144**, blocked by B-112. It did not land in the same
stream because the hub claim that produced #117 covers one branch in the item's
repository, so the port is a separate queue item rather than a deviation row.

**Two things make this one unlike the two ports above, and both are easy to get
backwards.** **(1) It runs backwards.** metasalmonpy had the three-column frame
*first* and gave it up at S10 chunk A to match R, so B-144 restores what this
package originally had rather than adding something it never did. It is still a
port and not a deviation — the two are meant to agree and currently do not — but
it is the amended mirror contract's own case (Brett, 2026-08-17: the presumption
of mirroring is about keeping the two the same, never about which one is
correct), so nothing here should be read as Python lagging. **(2) The Python
code documents the defect as intended**, which makes B-144 a comment correction
as well as a code change. The lines above the frame at `sdp_methods.py:1083-1085`
read *"Two columns, not three: R's nothing-to-migrate report frame has no
``columns`` column (unlike the empty placements frame the stop-free path
returns), and the differential run showed it."* That is accurate about what the
differential saw and wrong about what the shape should be, and a port that fixes
the frame while leaving the comment standing would leave the next reader an
explanation for a behaviour that no longer exists. Same shape as the **#118**
port, where `semantics.py`'s docstring documents the current behaviour as
intended and the fix is the guard **and** the docstring.

**This one is closed.** `B-144` landed as metasalmonpy pull request **#32** on
2026-09-16, changing `sdp_methods.py` — the no-op exit these paragraphs named,
which now builds
`pd.DataFrame(columns=["table_id", "method_iri", "columns"], dtype=object)` —
and replacing the comment above it, which is the second half of what the
paragraph above named as owed: the lines that explained the two-column frame as
R's shape now state the invariant, and keep the old text and why it was wrong.
`test_every_migration_exit_reports_the_same_three_table_columns`
(`tests/test_sdp_methods_migration.py`) pins **all three** exits rather than the
one that was wrong, because pinning only that one leaves the other two free to
drift away from it and the drift would look identical from the outside. Both
sides were measured rather than read: R's three exits each report `table_id`,
`method_iri`, `columns`, every one `character`, and hand a caller
`character(0)`; Python's no-op exit reported `['table_id', 'method_iri']` and
raised `KeyError 'columns'` before the fix and reports all three after it,
`object` dtype throughout — one notch worse than R's `NULL`, which is why the
port was owed rather than optional. **No number was spent:** row 9 above was
amended in place, its twin in `PARITY.md` likewise, and the two registers still
agree at 61 rows, 1–61 with no gaps. **The two paragraphs above are kept
unaltered rather than re-tensed in place**, which is where this closure differs
from B-125's one entry up: they are the dated record of what Python's frame and
comment said while the port was owed, and this section already treats a
measurement that way in its own closure of the `0.4.0→0.5.0` port above —
rewriting one would leave the section asserting a gap with nothing showing there
had been one. Read them as of 2026-09-15 and this paragraph as what changed.

*(The two halves were meant to land in one change and structurally could not.
`HUB.md` scopes a work branch to the repository the item's `repo` field names,
which for B-144 is metasalmonpy, so the pull request that fixed the code could
not also amend this register; and a parity-register amendment is Brett's under
"Which pull requests need Brett", so neither half self-merges. The contrast with
B-125 one entry above is the part worth keeping: **there, two documents
advertised a closed gap until a later review caught them; here Codex raised it
as a P1 before the landing**, and the hub-side edit was written and verified
against this file while metasalmonpy #32 was still open. The rule is the one
B-125's note states — a catch-up window changes in both places in the same
change — and where one change is impossible, the two are opened together and
merged in order: metasalmonpy #32 first, then the hub edit that says so.)*

**The development version after 0.5.0 adds to what the port owes (2026-09-15):
the reviewed semantic closure producer.** `write_sdp_semantic_closure()` now
derives both canonical sets, resolves `smn`/`gcdfo` evidence through
`find_terms()`, accepts hand-supplied rows for QUDT and the fields the search
cannot fill, computes every `reviewed_snapshot_sha256` and both sidecar file
digests, and reports an unresolvable IRI as a term-request gap rather than
aborting (backlog #116, hub item B-116, Brett's ruling of 2026-09-12).

**This is not a new numbered row, for the reason this section already gives:**
absence in Python is lag, not design. But it is the one entry here whose R half
closes a defect the register describes as *shared*, so the asymmetry has to be
said plainly. Backlog #116 measured the mirror on 2026-08-25 and found the
identical hole: `eml.py:1654` `_read_vocabulary()` raises `FileNotFoundError` for
the same file, `knb_publication.py:82-89` lists it in `_REQUIRED_SDP_ARTIFACTS`,
none of the nine `write_*` entries in `__init__.py:78-140` writes either closure
file, `package_io.py` contains zero occurrences of either filename, and the
digest helper is private at `eml.py:1636 _vocabulary_snapshot_sha256`, reached in
tests only by importing past the API boundary at `tests/test_eml.py:901`. Neither
file is mentioned in any user-facing Python doc, `guides/semantic-review.qmd`
included. So until the port lands, metasalmonpy's golden path has a hole
metasalmon no longer has, and **that is the state of the mirror rather than a
difference either side chose**.

**What the port owes, specifically**, so the claiming session need not re-derive
it: one public `write_sdp_semantic_closure(path, evidence=None)`; both canonical
sets derived rather than reasoned from each other, since they legitimately
differ; evidence resolved through Python's own `find_terms()` rather than a new
retrieval path; a hand-supplied `evidence` frame with the same field-by-field
overlay, including the QUDT case and the `native_type` / `source_url` fields no
search fills; the per-row digest and both sidecar digests written, with the
sidecar edited line-wise rather than round-tripped through a YAML dump, because
the shipped template's own instructions are comments a dump deletes; and an
unresolvable IRI returned in `detect_semantic_term_gaps()` shape so the
term-request pipeline consumes it. **The gap-not-abort shape is the ruled part**
and must not be softened into an exception on the Python side. **Queued as
`B-165`**, blocked by B-116, filed beside B-124 and B-125; it is recorded here
rather than left in a pull request description precisely because those
evaporate. *(This sentence read "no queue item exists for this yet" when it was
written on 2026-09-15 and was false by the time the branch merged — `B-165` was
filed the same night, on the branch that became PR #123. Corrected 2026-09-16 in
the merge. Third instance in two days of a "no queue item yet" clause going
stale within hours of being written, which is the argument for naming the item
and letting `queue/items/` hold its state.)*

**Three more things the port owes, added 2026-09-16 after Codex reviewed the R
half** (pull request #121, five findings, all valid). They are listed here rather
than left to be re-derived because each is a way of getting the *ruled* shape
wrong while appearing to implement it:

1. **A gap is a claim, so only one of three outcomes may make one.** A lookup
   that did not answer — a search that raised, or a result whose failed-source
   diagnostics name a source that did not reply — **aborts before anything is
   written**; a term that was found with a required evidence field blank is
   reported separately as `incomplete`, not as a gap; only "every source answered
   and none has the term" is a gap. R's fix collapsed a swallowed exception and
   an ignored diagnostics attribute, both of which had been producing
   `no_candidates` gap rows — that is the ruled shape turned into a defect, since
   it asks an ontology to mint a term nobody established was missing. Python's
   `find_terms()` must expose the same degraded-source signal, in one place, read
   both by its own warning and by this producer.
2. **The two closure files and the sidecar digest install as one set**, staged and
   renamed with rollback, because a failure between them leaves a replaced CSV
   beside its previous `sha256` — a package that fails its own digest check even
   though the call raised. Python needs whatever its equivalent of the hardened
   SDP writer is; if it has none, that is the first half of the port.
3. **No write follows a link.** Root, every intermediate directory component and
   each final entry are refused when symlinked, because an SDP received from a
   collaborator can point any of the three names at a file outside the package.
   Hard links are closed by the staged rename rather than by detection, and the
   Python half should say so in the same place rather than implying coverage.

**This one is closed, and that covers the three requirements above as well as
the paragraph before them** — the numbered list is what the port had to get
right, not a residue it left behind; read it as the specification #31 was
written against. `B-165` landed as metasalmonpy pull request **#31**
(`999fa19`) at 04:18Z on 2026-09-16: `semantic_closure.py` (new, ~1,500 lines)
exporting `write_sdp_semantic_closure()` from `__init__.py`, with
`tests/test_semantic_closure.py`, the `term_search.py` / `term_requests.py`
changes the gap-not-abort shape needs, and the semantic-review guide. Its entry
sits under `CHANGELOG.md`'s `## 0.5.0`, correctly: #31 merged at 04:18Z and the
bump (`67fb486`) at 12:55Z, so the commit that made the version current *does*
contain this change — the one debt of the four that the changelog-window rule
clears rather than catches. The paragraph above is kept as the record of what
was owed and why it was owed separately; what changed is the tense. R-shipped-
first lag being closed, so it mints no numbered row.

*(Recorded 2026-09-16, and it is the **fifth** instance of the failure the two
notes above name — this passage and the release index went on reading *"queued"*
for the twelve hours between #31 merging and this correction, while
`queue/items/B-165.yaml` read `done`. Five instances with the rule written down
at the third is why `B-202` exists: it specifies a check that would enforce the
rule instead of another paragraph asking for it. **That check does not exist
yet** — `B-202` is `icebox` on 2026-09-16 and nothing in `hub_queue.py` or
`check-parity-registers.py` reads this section — so the only thing holding this
register and the release index together today is still a person reading both,
which is exactly how the five instances happened.)*

**The development version after 0.5.0 adds to what the port owes (2026-09-14):
the descriptor's instant spelling.** A typed `POSIXct` reaching the descriptor
now renders as readr's ISO instant form — the `T` separator and the `Z` zone
marker — so `datapackage.json` and `metadata/dataset.csv` no longer spell one
instant two ways (backlog #115, hub item **B-115**). Brett ruled the spelling on
2026-09-14 **for both implementations at once**, precisely so that neither side's
implementer picks one; the Python counterpart is `package_io._clean()` and the
metadata frame's `to_csv` path, and it has the same defect mirrored (`T` form in
the descriptor, space form in the CSV). Queued as **B-145**. It did not land in
the same stream because the hub claim that produced the R half covers one branch
in the item's repository.
**This one is a port and a deviation row at once, which is unusual enough to say
plainly.** The port is B-145 and is owed; **no new numbered row was added for
it**, because **row 56** already owns this divergence and named this very
ruling as its retirement condition. Row 56 was therefore updated **in place** —
recording the ruling, that R moved, that B-145 owes the same move, and the
year-padding residual B-145 has to measure — following the chunk-F precedent of
rewriting a row and claiming no number. Read row 56 as the record of a *known,
one-sided, temporary* divergence awaiting B-145, **not** as a statement that the
difference is wanted. Claiming a number here would have been worse than
redundant: `scripts/check-parity-registers.py` fails on a number present in one
register and absent from the other, so it would have turned the check red in both
repositories for a fact row 56 already carries.

**This one is closed.** `B-145` landed as metasalmonpy pull request **#34**
(`f1f7230`) on 2026-09-25. `resource_types.iso_instant_text()` is now the one
renderer every instant metasalmonpy writes passes through, so its
`datapackage.json` and `metadata/dataset.csv` spell an instant identically, in
the ruled `T`/`Z` form, as R's do. What is left is the year below 1000, which is
B-161's. Row 56's hub-side twin edit amends a register row, so it is Brett's
and is metasalmon pull request **#175**.

**The development version after 0.5.0 adds to what the port owes (2026-09-23):
a recorded hand-picked accept is not ontology-gap evidence.**
`detect_semantic_term_gaps()` now drops the rows `apply_sdp_semantics()` writes
for an `accept_suggestion(iri = )` decision before it derives anything from the
table, embedded LLM assessments included (hub item **B-176**, pull request
#146). Those rows are marked `source = "user"` and tested by
`.ms_review_is_hand_picked()`. A gap row claims retrieval found no `smn` term,
and a recorded row is a reviewer's decision, not retrieval output.

**The port is owed because metasalmonpy has counted the recorded row as gap
evidence since #28**, the pull request that introduced the row. Its blank
`search_query` makes it a target of its own whose only candidate is not `smn`,
so a post-review `semantic_suggestions.csv` passed as `suggestions` reports an
ontology gap for the slot the reviewer just filled. A hand-picked IRI under
`w3id.org/smn/` does not trigger it, because the detector counts that
namespace as `smn`. Measured 2026-09-23 on metasalmonpy `main` `3f8349a`: the
post-review file gave one gap row more than the pre-review file, and the extra
row carried `top_non_smn_source` `user` and the hand-picked IRI.

The Python counterpart is `detect_semantic_term_gaps()` in `term_requests.py`,
keyed on `metadata_write._HAND_PICKED_SOURCE`. The pin should be the R test's:
the post-review file yields exactly the gap rows the pre-review file did, on a
slot whose candidates are a real non-`smn` gap. It is owed as a port, not a
register row: the recorded row is itself a port that has landed (#28), and once
this lands the two implementations behave alike again. It did not land in the
same stream because a hub claim covers one branch in one repository. Its
metasalmonpy queue item is **B-216**, filed by the 2026-09-23 queue sweep.

**This one is closed.** `B-216` landed as metasalmonpy pull request **#46**
(`2405df2`) on 2026-09-25. `detect_semantic_term_gaps()` in `term_requests.py`
now drops the rows `metadata_write._is_hand_picked()` marks, `source` trimmed
and lower-cased equal to `user` as R's `.ms_review_is_hand_picked()` reads it,
as soon as the suggestions table is built on either entry path and before any
embedded LLM field is read. `tests/test_term_requests.py` pins the
before-and-after equality on a slot whose `ols` candidates are a real
non-`smn` gap, and that a recorded row carrying an embedded `request_new_term`
yields no gap row. Both packages still reserve `user` in the `source` column,
so a caller's own `search_fn` that labels a candidate `user` loses it in both;
that is a pair of its own, **B-249** and **B-250**, not part of this port.

**The development version after 0.5.0 added a `REVIEW:` marker scan;
B-177 completes its R file scope under Brett's ruling.**
`review_metadata()` now lists a draft `REVIEW:` IRI wherever
`validate_salmon_datapackage(require_iris = TRUE)` refuses one (hub item
**B-174**, pull request #144). At B-174's landing, that meant declared `*_iri`
fields of `tables.csv` and the six semantic IRI fields of
`column_dictionary.csv`. R's strict validation still passed a marker in
`codes.csv` or `dataset.csv`, so its scan omitted both while metasalmonpy's
`_REVIEW_IRI_FILES` already listed `codes.csv`. The state is reachable only by
hand-editing or third-party production: no producer in either package writes
a marker into those two files.

**Brett ruled the direction on 2026-09-23: "Yes; Refuse it for the strict
validation."** With **B-177**, R strict validation sweeps all four metadata
files, and `review_metadata()` reports markers in the same declared IRI fields;
the interim two-file scan list has been retired. Its card records the ruling
from the queue sweep of 2026-09-23 (pull request 150). The ruling covers both
implementations. **This port is closed:** **B-230** **landed 2026-10-05 as
metasalmonpy #103**, `6e26d614`, following R #225/B-177. Python strict/default
marker findings now sweep dataset/table/code alongside the dictionary's fixed
six; its EDH collector includes dataset and its schema-declared scan visits all
four files. The interim private allowlist is retired. The retained four-file,
twelve-answer matrix has its dataset/code outcomes flipped, and public controls
preserve package bytes, placement/malformed ownership, the dictionary's seventh
field exclusion and late semicolon constraint components.

This is the completed port of an already ruled direction, not a new deliberate
difference. No numbered row was added, and the separate Q63 B-344/B-345 work
implements marker spelling and newly swept-field shape completeness.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
`apply_salmon_dictionary()` names the code values it blanks.** Its codes step
now warns before the factor conversion, naming each distinct value that is
present in the data and missing from the column's code list, under either value
of `strict` (hub item **B-55**, backlog #55). The same change makes
`strict = TRUE` abort on a value that R's coercion only warns about, and **that
half owes metasalmonpy nothing**: `_coerce_series()` in `dictionary.py` already
raises there, through `pd.to_numeric(..., errors="raise")` (`:712`, `:714`) and
`pd.to_datetime(..., errors="raise")` (`:718`, `:720`), so R has moved to where
Python was. Measured 2026-09-24 on metasalmonpy `main` `3f8349a` with pandas
3.0.5: `"not-a-number"` in a column typed `integer` raises `ValueError` under
`strict=True`, and is kept as a string with a `RuntimeWarning` under
`strict=False`.

**The codes half is owed.** The Python counterpart is the codes block of
`apply_salmon_dictionary()` in `dictionary.py` (`:789`), which builds
`pd.Categorical(..., categories=code_values)` and so turns an unlisted value
into a missing one. Measured on the same commit, `"Unknown"` against a two-value
code list comes back missing, and the only signal is pandas' own
`Pandas4Warning` that such a construction "will raise in a future version".
The pin should be the R test's: one warning naming the unlisted value under
both values of `strict`, no name for a missing or a blank value, and no warning
for a column whose present values are all listed. Python has no test of the
coercion half's `strict=True` raise either, although the behaviour is there.
It is owed as a port, not a register row, because once it lands the two
implementations behave alike again. It did not land in the same stream because
a hub claim covers one branch in one repository. Its metasalmonpy queue item is
**B-241**.

**Found while measuring it, and deliberately not part of this port:** that same
block never applies `code_label`. The call after the constructor, at `:790`,
reaches `rename_categories` on a `Series` rather than on its `.cat` accessor, so
it raises `AttributeError` into the `except Exception` branch marked
`pragma: no cover - defensive`, which converts the column to strings. R's factor
carries the labels. The Python code plainly means to apply them, so this reads
as a Python defect rather than a design difference, but
`tests/test_dictionary.py` pins the unlabelled categories, so it is an item of
its own, **B-274**, and the B-55 workpad has the evidence. No register row is
added here, because adding one is Brett's. `B-274` **landed 2026-09-25 as
metasalmonpy #64**, `c7be120`: a coded column now carries its `code_label`
labels, as R's factor does.

**This one is closed.** `B-241` landed as metasalmonpy pull request **#43**
(`85ebbb0`) on 2026-09-25, changing the codes block of
`apply_salmon_dictionary()` in `dictionary.py`. One `RuntimeWarning` per column
names each distinct unlisted value under either value of `strict`, and the value
is blanked before `pd.Categorical` is built, so the step no longer relies on the
construction pandas deprecates. The step runs only on a character or categorical
column, through `_code_list_applies()`, which is R's
`inherits(x, "character") || inherits(x, "factor")` guard. So an `integer`,
`number`, `boolean` or `date` column with a code list keeps its values
unreported, as in R, where before the port metasalmonpy blanked them without a
word. `ApplyDictionaryFailureReportTests` in `tests/test_dictionary.py` pins both
halves, including the `strict=True` coercion raise, which needed only a test. The
`code_label` defect above is outside the port and was not changed by it.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
the printed call for a column's own slot says `code_value = ""` when the
column's codes share its role.** A measurement column's `entity_iri` and
`constraint_iri` targets share their roles with its codes' `codes.csv` targets,
so `(column, role, table)` does not select the column's own slot. Both
implementations printed that call and nothing more, and it aborts as ambiguous
(hub item **B-151**). R now prints `code_value = ""` for that slot, reads a
blank `code_value` as selecting the slots that belong to no code, and offers
that spelling in the ambiguity refusal.

**Whether a slot belongs to a code is read from its file, not from an empty
`code_value`.** The codes schema lets a `codes.csv` row leave `code_value` empty
when it supplies `vocabulary_iri`, and discovery still gives that row a
code-level target. Reading an empty value as "no code" matched that slot and the
column's own slot together, so the blank settled nothing for such a column. The
Codex review of metasalmon pull request #153 raised it. R therefore never prints
`code_value = ""` for a code's slot: that slot's call stays ambiguous and
refuses, as it did before B-151, rather than deciding the column's slot.

**Python had half of the matcher already.** `_match_slot_rows()` compares
through `scalar_text()`, which maps a missing value to `""`. So on metasalmonpy
`main` `3f8349a`, `accept_suggestion(review, col, role, code_value="")` already
selected the no-code slot, and so did `pd.NA` and `NaN`, where R's `!is.na()`
guard made the same call abort with *"No review slot matches"*. It also
selected a code slot whose row has no code value: measured on the same commit,
with both slots present, `""` and `pd.NA` each raise as ambiguous. No register
row recorded either difference, so none is amended.

The port owes three things. `_match_slot_rows()` leaves a code's slot out of a
blank match, reading "a code's slot" from `review_target_keys()` the way R's
`.ms_review_is_code_slot()` reads `.ms_review_target_keys()`.
`_review_call_args()` prints the blank value for a slot that belongs to no code,
and never for a code's slot. `_resolve_slot()` offers `code_value=""` for a
slot that belongs to no code when its table has code slots among the matches.
The pin to delete is
`test_a_column_level_slot_sharing_a_role_with_its_codes_is_still_ambiguous`,
which #28 added with this defect as its retirement condition. The tests to
mirror are the ones in `tests/testthat/test-review-console.R` that build a
measurement column with a code list, or with a vocabulary-backed code row,
including the two through `create_sdp()`. The printed spelling is `""` on both
sides, though R also accepts `NA`. Python's `None` is already the unconstrained
default, and `""` is the one literal both languages print alike. So it is owed
as a port, not a register row. It did not land in the same stream because a hub
claim covers one branch in one repository. Its metasalmonpy half is `B-242`.

**This one is closed.** `B-242` landed as metasalmonpy pull request **#42**
(`afe5626`) on 2026-09-24, changing `review_console.py` in the three places this
paragraph named, `_match_slot_rows()`, `_review_call_args()` and
`_resolve_slot()`, plus a new `_is_code_slot()` that reads a code's slot from
`review_target_keys()`. `tests/test_review_console.py` carries the mirrors of
B-151's tests, and the pin is deleted. Run through both packages'
`create_sdp()` on the same inputs against metasalmon `71a9199`, the printed
arguments, the slot each call resolves to and the refusal's options agree on all
64 lines, where 32 differed before. In metasalmonpy a blank `code_value` is
`""`, `pd.NA` or `NaN`, and `None` stays the unconstrained default, as R's
`NULL` does. The
case neither implementation fixes, a code slot whose row has no code value and
so no call of its own, behaves the same on both sides, so it is not a
divergence.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
a year-shaped measurement column keeps its measurement role.**
`infer_column_role()` no longer types a column `temporal` on year-shaped values
alone (every value a four-digit number from 1800 to 2500) when the name's words
include a measurement word, or a sample or partition size, and no date or time
word (backlog #53, hub item **B-53**). Such a column used to leave the semantic
pipeline, because `suggest_semantics()` skips temporal columns. The words come
from the new `.ms_name_words()`, which splits the name's tokens again at every
ASCII punctuation character, so `Water depth(mm)` and `adult/count` are
measurement names and the year word in `Escapement (yr)` is still seen. The
measurement test is the new `.ms_name_has_measurement_word()`. It reads the list
`.ms_name_has_measurement_hint()` reads, now held once in
`.ms_measurement_name_tokens()`, and it leaves out that hint's substring and unit
patterns, because each matches names that are not measurements
(`temporal_start`, `Cohort (Aug)`). The time words there include the plurals
(`years`, `months`, `days`) that the name-temporal check leaves out. The words
decide only whether the year shape may decide. The role checks after it read
the coarse tokens as before, because splitting every check at punctuation
breaks units and rates: `Discharge (m3/day)` became temporal and
`Fish (no./site)` an identifier when that was tried.

**The port is owed because metasalmonpy has the same defect.** Its
`infer_column_role()` in `dictionary.py` is a node-for-node port and still calls
`_values_look_yearish(series)` inside the one temporal branch. The pin should be
the R test's (`tests/testthat/test-year-shaped-measurement-role.R`): each fixture
checked against the year-shape predicate first, the role unchanged when the same
values move off the year range (method names joined by punctuation, such as
`method/spawners`, included and never typed as measurements), names that join
a measurement word with punctuation typed as measurements, a year word hidden
by punctuation or written as a plural still keeping the year shape deciding,
unit and rate headers keeping their roles off the year range, the three names a
substring or unit rule would retype (`temporal_start`, `temporal_end`,
`Cohort (Aug)`) still `temporal`, and one column followed to its semantic
targets. The word
split must use an explicit ASCII punctuation set, as R's does, rather than a
class whose meaning moves with the locale. It is owed as a port, not a register
row: once it lands the two implementations behave alike again. It did not land
in the same stream because a hub claim covers one branch in one repository. Its
metasalmonpy queue item is **B-240**.

**One thing the port has to know, because it will otherwise meet it as a failing
control.** metasalmonpy's `_values_look_yearish()` never finds a float column
year-shaped, while R's `.ms_values_look_yearish()` does find a double one:
`_character_values()` renders through `str()`, and `str(1850.0)` is `"1850.0"`
where `as.character(1850)` is `"1850"`. Measured 2026-09-24 on metasalmonpy
`main` `3f8349a` (Python 3.11.15, pandas 3.0.5): `spawner_count` as strings and
`escapement` as int64 type `temporal` there, as they did here before B-53, while
the float64 `NATURAL_ADULT_SPAWNERS` of 1850.0, 2003.0 and 1999.0 types
`measurement` because it is never year-shaped at all. So a port that copies the R
test's double fixtures fails its own year-shape control rather than passing
without testing anything, which is what the control is for. **The float gap is a
separate divergence and not this port's to absorb**: it also means a year column
pandas reads as float64, as it reads any integer column with a missing value,
types `attribute` in metasalmonpy (`BY` of 2001.0, 2002.0 and 2003.0, measured)
and `temporal` here.

**This one is closed.** `B-348` landed as metasalmonpy pull request **#86**
on 2026-10-01, merge `0021ade7c7d95d8af57297252fe72457af6f6e79`, porting Brett's
2026-09-25 ruling. Whole-number floats now use integer spelling inside the
year-shape predicate; fractional values and numeric-looking text retain their
existing verdicts. The CSV blank-cell control was shown RED, then passed with
paired R behavior and current-head CI. R changes nothing. This dated receipt
closes the separate float gap above without changing B-240's history or
adding a numbered deviation.

**This one is closed.** `B-240` landed as metasalmonpy pull request **#41**
(`ace8eed`) on 2026-09-24, changing `infer_column_role()` in `dictionary.py`.
`tests/test_year_shaped_measurement_role.py` is the port of the R test, and it
checks each fixture against `_values_look_yearish()` before it asserts a role.
Over 64 name and value pairs run through metasalmon `16976b1` and the port,
every year-shape verdict and every role agree, where 18 differed before. Its
fixtures are `int64`, nullable `Int64`, text and categorical, the storage types
metasalmonpy reads as year-shaped. So the float gap above is outside what the
port tests, and the port did not change it, as metasalmonpy's `CHANGELOG.md`
entry for it says.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`suggest_semantics()` searches each distinct query, role and sources tuple
once.** Its retrieval map called `search_fn()` once per target row, so a column
repeated across tables, or a unit query two columns fall back to, was searched
again for every row that carried it (backlog #56, hub item **B-56**). The map
now receives `.ms_search_once_per_call(search_fn)`, which is created for the
call and dropped with it. A repeat of a tuple it has answered gets that answer,
and the rows are built from it exactly as before, so every row keeps the
candidates and the order its own search gave it. An answer whose diagnostics
name a source that did not answer is never kept, read through
`.ms_search_failed_sources()` as `find_terms()` reads it for its own cache, so
the next row with that tuple searches again. The key is the arguments exactly as
`search_fn` receives them, sources in their given order. The two LLM retry
passes still call `search_fn` directly.

**The port is owed because metasalmonpy has the same defect.** Its
`suggest_semantics()` in `semantics.py` calls `search_fn()` inside
`for target in targets:` and nothing wraps it. Measured 2026-09-25 on
metasalmonpy `main` `85ebbb0` (Python 3.11.15, pandas 3.0.5), loading the
package from a `git archive` extract: the R test's four-table fixture makes 40
calls for 9 distinct tuples, four for each of eight and eight for the `count`
unit query both columns fall back to, which are the counts R made before B-56.
The pin should be the R test's (`tests/testthat/test-semantic-retrieval-dedup.R`):
a counting `search_fn` on that fixture, no tuple searched twice, every row's
candidates identical to per-row retrieval's and in the same order, a degraded
first answer kept by the row that got it while the tuple's next row searches
again, and an outage that lasts searched once per row. Degraded means what
`_search_failed_sources()` in `term_search.py` says of
`result.attrs.get("diagnostics")`, the mirror's one copy of that test. The dedup
must live for one call rather than at module level, where it would become a
second cache beside `find_terms()`'s. It is owed as a port, not a register row:
once it lands the two implementations behave alike again. It did not land in
the same stream because a hub claim covers one branch in one repository. Its
metasalmonpy half is `B-243`, which **landed 2026-09-25 as metasalmonpy #57**,
`0235487`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`accept_suggestion()` refuses an `iri` that is only the `REVIEW:` marker.** Its
non-empty check now reads the value `.ms_strip_review_iri()` leaves, where it
read the value before the strip. So `iri = "REVIEW:"`, and every other spelling
that strip removes, aborts instead of recording an accept whose IRI is empty
(hub item **B-219**). Recorded, that accept made `apply_sdp_semantics()` clear
the slot's field and write an `accepted` row with an empty `iri`, which every
reader of `semantic_suggestions.csv` then had to know to drop. The fix is at
the check, and `apply_sdp_semantics()` is unchanged.

**The port is owed because metasalmonpy has the same defect.** Its
`accept_suggestion()` in `review_console.py` checks `iri` at `:1214-1215` and
strips it at `:1231`. Measured 2026-09-25 on metasalmonpy `main` `85ebbb0`
(Python 3.11.15, pandas 3.0.5): `"REVIEW:"`, `"REVIEW: "`, `"review:"`,
`"Review:"`, `"  REVIEW:"` and `"REVIEW:\f"` each record an accept whose
`decision_iri` is empty. The two strips do not remove the same spellings.
`_strip_review_iri()` (`:144`) removes a leading `REVIEW:` in any case, and it
leaves `"REVIEW :"`, which metasalmonpy records as the IRI verbatim. Which
spellings both packages should recognise is hub question **Q-63**, and the port
does not settle it. Its pin is one test per spelling metasalmonpy's own strip
removes, each asserting first that the strip empties it, plus a control that a
marked IRI with a term after the marker is accepted without the marker, as in
`tests/testthat/test-review-console.R`. It is owed as a port, not a register
row: once it lands, the two refuse alike every spelling both strips remove, and
the difference left is Q-63's. It did not land in the same stream because a hub
claim covers one branch in one repository. Its metasalmonpy queue item is
**B-220**.

**This one is closed.** `B-220` landed as metasalmonpy pull request **#45**
(`fc5d16f`) on 2026-09-25. `accept_suggestion()` in `review_console.py` now
runs its non-empty check on the value `_strip_review_iri()` returns, so every
spelling that strip removes is refused where each recorded an accept whose
`decision_iri` was empty; the port's workpad re-measured 19 such spellings on
`85ebbb0`, not only the six above. `tests/test_review_console.py` pins one per
way the strip ends up empty, each asserting first that the strip empties it,
with a control that a marked IRI with a term after the marker is recorded
without the marker. No spelling changed in either package, so the two strips
still disagree about what the marker is, in both directions: the workpad
records that only R removes a space or tab before the colon, that only
metasalmonpy removes a no-break space after it or folds a dotless i, and that
R's result for some Unicode spaces depends on the locale. That is Q-63's.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`accept_suggestion(iri = )` naming a shortlisted candidate records that
candidate.** An `iri` that a candidate in the slot's shortlist carries, compared
trimmed and without the `REVIEW:` marker, is now recorded on that candidate's
row, the row `rank =` its rank records, where it was recorded on the slot's
first row (hub item **B-221**). `apply_sdp_semantics()` takes `term_type` from
the row a decision sits on only when that row carries the accepted IRI, and
writes `skos_concept` otherwise. So hand-picking a lower-ranked candidate's IRI
wrote `skos_concept`, and re-applying the review rebuilt from the package, which
replays the decision on the candidate's own row, wrote the candidate's type. The
fix is in `accept_suggestion()`, and in the two comparisons
`apply_sdp_semantics()` makes: whether the decision row is the accepted
candidate, and which rows of `semantic_suggestions.csv` it records as accepted.
All three now read a candidate's IRI through `.ms_review_decision_iri()`,
trimmed and without the marker. The writer had compared the stored IRI with
its marker, so a candidate stored as `REVIEW: <IRI>` now writes its own type,
by `rank =` as well as by `iri =`. The record had stripped without trimming,
so a quoted IRI that kept a trailing newline is now recorded as accepted
instead of gaining a hand-picked row. An IRI that no shortlisted candidate
carries still goes on the first row and still writes `skos_concept`.

**The port is owed because metasalmonpy has the same defect.** Its
`accept_suggestion()` in `review_console.py` sets `target_index` to the slot's
first row whenever `iri` is given (`:1214`), and `apply_sdp_semantics()` in
`metadata_write.py` compares that row's `iri` with `decision_iri` and writes
`skos_concept` when they differ (`:192-200`). Measured 2026-09-25 on
metasalmonpy `main` `2405df2` (Python 3.11.15, pandas 3.0.5), loading the
package from a `git archive` extract, on a slot with two `variable` candidates
and an `owl_class` at rank 2. `iri=` naming that candidate records the accept on
rank 1 and writes `skos_concept`. The rebuilt review replays it on rank 2, and
re-applying writes `owl_class`, so `column_dictionary.csv` changes. `rank=2`
writes `owl_class` both times. With that candidate's IRI stored as
`REVIEW: <IRI>` in `semantic_suggestions.csv`, `rank=2` records the unmarked IRI
and writes `skos_concept`, because `_text(row["iri"])` keeps the marker. Its
record already matches through `_strip_review_iri()`, which trims
`" \t\r\n"` first, so the port needs the selection and the writer's check but
not the record. The pin should be the R tests'
(`tests/testthat/test-metadata-write.R`). One hand-picks the IRI of an
`owl_class` candidate below rank 1, applies, rebuilds with
`include_filled=True`, re-applies and compares bytes. One checks that the review
`iri=` gives, marked or not, is the one `rank=` gives. One stores that
candidate's IRI with the marker and checks its own type is written by `iri=`
and by `rank=`. One stores it with a trailing newline and checks the record
accepts the candidate and adds no hand-picked row. A control makes every
candidate an `owl_class` and checks that an IRI none carries still writes
`skos_concept`. It is owed as a port, not a
register row: once it lands the two implementations behave alike again. It did
not land in the same stream because a hub claim covers one branch in one
repository. Its metasalmonpy queue item is **B-222**.

**This one is closed.** `B-222` landed as metasalmonpy pull request **#48**
(`70fa8fd`) on 2026-09-25. `accept_suggestion()` in `review_console.py` now
records an `iri` that a shortlisted candidate carries on the first row in the
slot whose IRI, read through `_strip_review_iri()`, equals it, which is the row
`rank=` uses; an IRI no candidate carries still goes on the slot's first row and
still writes `skos_concept`. `apply_sdp_semantics()` in `metadata_write.py`
reads the row's IRI through `_strip_review_iri()` rather than `_text()`, so a
candidate stored as `REVIEW: <IRI>` writes its own type by `iri=` and by
`rank=`. No second helper was added: `_strip_review_iri()` already trims before
it strips, so it computes what R's `.ms_review_decision_iri()` computes.
`tests/test_review_console.py` twins four of the five R tests. The fifth, the
trailing newline, is not twinned, because its premise does not hold there:
measured on one file, readr 2.2.0 keeps a quoted trailing newline and
metasalmonpy's `read_sdp_csv()` strips it. That reader difference is not among
the mismatches `PARITY.md` row 23 names. It was **B-257**, which
recorded that which side is right was open. **This one is closed.** `B-257`
landed as metasalmonpy pull request **#141** on 2026-12-30: the reader keeps the
newline now, as readr does, and a test pins it.
`PARITY.md` did not change.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the review console records no accept whose IRI is empty or still a `REVIEW:`
marker, by any route, and reports no row with an empty IRI as a field it cannot
decide.** B-219 closed the `iri =` route for a value the strip empties. Hub item
**B-246** closes the rest with one shared predicate, `.ms_review_names_term()`:
the IRI a decision would record, read through `.ms_review_decision_iri()`, is
not empty and is not still read as a marker by `.ms_is_review_iri()`.
`review_semantics()` queues a candidate only when that holds, where it tested
only that `iri` was not blank. So `rank =` no longer accepts a candidate whose
`iri` is only the marker, a recorded accept of one is no longer replayed with an
empty `decision_iri`, and a candidate carrying a doubled marker is not queued
either. A row carrying a recorded reject is kept whatever its IRI, because
rejecting a slot names no candidate, so its rejection and reason are still
replayed; before, a slot whose only candidate had a blank `iri` lost both. The
console prints no accept call for a candidate whose IRI names no term, because
the call would be refused. `accept_suggestion()` refuses a value the predicate
rejects, by `iri =` and by `rank =`. So `iri = "REVIEW: REVIEW:"`, which
recorded `REVIEW:`, now aborts, and so does `rank =` on such a candidate in a
review the current `review_semantics()` did not build, one saved by an earlier
version or edited by hand. And the message *"Some suggestions target fields this
review cannot decide"* is built from the rows with no write-back address or no
IRI field alone, so a row dropped for having no IRI, which targets a field the
review does decide, is dropped without a word. **The port has to take the same
shape, not just the same outcome:** a candidate the queue drops takes no rank,
so the candidates after it rank one place higher. That was already true of a
blank `iri` in both packages. A port that only refused in `accept_suggestion()`
would print different ranks for the same table.

**The port is owed because metasalmonpy has the same defects.** Its `keep` mask
in `review_console.py` tests only that the text of `iri` is not empty, and one
message lists every row it drops. Three of the four routes were measured: by the
2026-09-25 queue sweep on `main` `f1f7230`, and by the B-220 run on `85ebbb0`.
The replay was read there and not run, and so was the loss of a recorded reject
from a slot whose only candidate has a blank `iri`, which the same mask drops.
Those measurements are under `B-246` and `B-247` in `knowledge/backlog.md`, and
are not repeated here. The pin should be the R tests' twins in
`tests/test_review_console.py`, each asserting its spelling premise against
metasalmonpy's own strip and detector first. For every spelling in
`MARKER_ONLY_IRIS`, a candidate that is only the marker is not queued, alone or
ahead of a real candidate, and a recorded accept of one replays no empty IRI and
leaves the slot to be asked again. For a doubled marker, `iri=` refuses it and a
candidate carrying it is neither queued nor replayed. For every spelling of
either kind, `rank=` refuses a candidate a review holds whose IRI names no term.
For every spelling of either kind, and for an empty and a missing `iri`, a
recorded reject of a slot whose only candidate carries it is replayed with its
reason, and the console prints no accept call for that candidate while every
call it does print runs. A row with an empty or missing IRI is not listed among
the fields the review cannot decide, and a field it cannot decide still is.
Which spellings count as the marker is hub question `Q-63`'s, and neither half
decides it. It is owed as a port, not a register row: once it lands the two
implementations behave alike again. It did not land in the same stream because a
hub claim covers one branch in one repository. Its metasalmonpy queue item is
`B-247`, which **landed 2026-09-26 as metasalmonpy #67**, `a8e87a9`: the review
console records no accept whose IRI names no term, by any route, as in R.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`review_metadata()`'s console counts an IRI field reported as a placeholder as
an IRI.** Hub item **B-211** makes the scan keep one gap row per field of a
metadata row. That is the rule metasalmonpy shipped first, as **B-212**
(which **landed 2026-09-25 as metasalmonpy #49**, `25dc7f3`). So a prose placeholder in
`observation_unit_iri` or a measurement IRI keeps its `placeholder` row and gets
no `iri` row. `.ms_metadata_render_lines()` counted the footer's IRI gaps with
`review$reason == "iri"`, so that field fell out of the count. When every IRI
gap was a placeholder, the footer also lost its line pointing at
`review_semantics()`. B-211 now counts the rows whose `field` ends in `_iri`,
the suffix the scan's marker sweep reads. Every row the old count found has
such a field, so the count only gains IRI fields reported under another reason:
a placeholder, or `required` under a configured schema that calls an IRI field
required. The printed calls do not change.

**The port is owed because metasalmonpy has the same defect.** Its
`_render_metadata_lines()` in `sdp_field_setters.py` counts
`iri_rows = int((rows["reason"] == "iri").sum())` (`:817`). This was measured
2026-09-25 on metasalmonpy `main` `25dc7f3` (Python 3.11.15, pandas 3.0.6, core
dependencies only), on a `create_sdp()` package filled by its own printed calls.
`MISSING METADATA: add the observation unit IRI.` was then written into
`tables.csv` `observation_unit_iri`, and `REVIEW REQUIRED: pick a unit.` into the
`spawner_count` row's `unit_iri`. `review_metadata()` returns both rows as
`placeholder`, and the footer reads `2 fields still block strict validation.`
with no IRI line. The change owed is that one count, taken by field as R now
takes it. The pin should be the R test `an IRI field reported as a placeholder
still counts as an IRI in the console`
(`tests/testthat/test-sdp-field-setters.R`): every IRI gap a prose placeholder,
and the footer asserted to count two IRIs and to print the `review_semantics()`
pointer. It is owed as a port, not a register row: once it lands the two
implementations behave alike again. It did not land in the same stream because
a hub claim covers one branch in one repository, and metasalmonpy #49 had merged
before the R half found it. Its metasalmonpy queue item is **B-244**, which
**landed 2026-09-25 as metasalmonpy #61**, `056fccc`.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25), and no behaviour: EML `calendarDate` carries the spelling
`metadata/dataset.csv` holds.** Hub item **B-162** asked whether the
`as.character()` in `.ms_eml_add_coverage()` renders `temporal_start` and
`temporal_end` a third time. It answered by design that it does not.
`write_eml_from_sdp()` reads the package back from disk as text, so the EML
copies the one rendering a writer made. Two R tests in
`tests/testthat/test-canonical-date-render.R` pin this:

- a typed Date goes through the exported writer and its schema check, and all
  three copies must agree;
- for the text `"999-06-05"`, the EML must follow the CSV.

Nothing behaved differently before or after.

**The twins are owed because metasalmonpy has the same two lines and no test
of them.** `eml.py:2253` reads
`_add_text(begin, "calendarDate", _as_character(temporal_start))`, `:2255` is
its `temporal_end` twin, and `read_sdp_csv()` reads `dtype=str`
(`metadata.py:112`). So the same answer holds there, by the same construction.

It was measured 2026-09-25 on metasalmonpy `main` `012d04b`, with Python
3.9.23, pandas 2.3.3 and the `eml` extra. A minimal package was written through
`write_salmon_datapackage()`, and the coverage was built by `_add_coverage()`
from `read_salmon_datapackage()`'s frame:

- `datetime.date(999, 1, 1)` gives `0999-01-01` in `dataset.csv`, in
  `datapackage.json` and in the `calendarDate`;
- the text `"999-06-05"` gives `999-06-05` in `dataset.csv` and in the
  `calendarDate`.

Both twins would therefore pass today. What is missing is the pin, and
`tests/test_eml.py` has none. The pins should take the R tests' shape. The
first uses a date through `write_eml_from_sdp()` and its schema check. The
second uses the text, with the coverage built from the frame the builder
receives, because the exported call aborts on `999-06-05`. The second asserts
the EML against the CSV only, as R's does. They are owed as pins, not as a port
or a register row: nothing behaves differently. They did not land in the same
stream because a hub claim covers one branch in one repository. Their
metasalmonpy queue item is **B-245**, which **landed 2026-09-25 as metasalmonpy
#62**, `6700062`.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
the SSSOM reader reads a canonical file, which leaves the built-in prefixes out
of its `curie_map`.** Hub item **B-233** makes `read_sssom_mapping_set()` accept
a CURIE whose prefix is one of the eight SSSOM built-ins (`owl`, `rdf`, `rdfs`,
`semapv`, `skos`, `sssom`, `xsd`, `linkml`) when the `curie_map` does not
declare it, and refuse a `curie_map` entry that gives a built-in any expansion
other than the one the specification fixes. Every other undeclared prefix is
refused as before. metasalmonpy's `_validate_reference()` in `sssom.py` looks a
prefix up in the file's `curie_map` alone, as R's did, so it refuses the same
canonical files and reads a redefinition as an ordinary declaration.

**The specification question is settled, so the port applies the answer rather
than deciding it again.** The model's Identifiers section says: *"By exception,
prefix names listed in the table found in the IRI prefixes section are
considered 'built-in'. As such, they MAY be omitted from the curie_map. If they
are not omitted, they MUST point to the same IRI prefixes as in the
aforementioned table."*
(<https://mapping-commons.github.io/sssom/1.0/spec-model/#identifiers>). The
table is the introduction's IRI prefixes section
(<https://mapping-commons.github.io/sssom/1.0/spec-intro/#iri-prefixes>), and
both read the same on the 1.1 draft under `/sssom/dev/`. `.hub/workpads/B-233.md`
has the full record, including two lists that are not this one: the `prefixes:`
block of the SSSOM LinkML schema, and sssom-py 0.4.21's `SSSOM_BUILT_IN_PREFIXES`,
which has six names and lets a redefinition through by overriding it.

The port owes three things, placed where R placed them. The table, as
`.ms_sssom_builtin_prefixes` in `R/sssom.R` has it, in the specification's
order. `_validate_reference()` treating a built-in prefix as declared. And a
check in `_validate_metadata()`, ahead of the `subject_source` and
`object_source` references, that every `curie_map` entry named for a built-in
carries that built-in's expansion after trimming, whether or not anything uses
the prefix. The check sits with the CURIE checks rather than in the parser, so
it holds for an in-memory set handed to `write_sdp_sssom()`, which is refused
before anything is written, and `validate=False` skips it as it skips them. R's
refusal says *redefines built-in prefix*, and its tests match on that phrase.
The reader's docstring says it enforces "complete CURIE declarations", which R's
documentation said too and no longer does.
The tests to mirror are the six B-233 added to `tests/testthat/test-sssom.R`,
whose fixture is a file in the specification's canonical form. It is owed as a
port, not a register row: once it lands the two readers accept the same set. It
did not land in the same stream because a hub claim covers one branch in one
repository. Its metasalmonpy half is **B-234**, which **landed 2026-09-25 as
metasalmonpy #58**, `66ad1a3`.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25): a required IRI field under a selected schema is reported
once.** Under a selected schema that marks `column_dictionary.csv` `unit_iri`
required, a blank `unit_iri` on a measurement row was reported twice, as
`required` and as `iri`, so the printed `set_sdp_column()` call named the field
twice and could not run. metasalmonpy closed that route first, with the one row
per field that **B-212** put in `add()`, and measured it only with a scratch
script: two rows and *keyword argument repeated: unit_iri* on `70fa8fd`, one row
on `351fed6`, per its workpad. Hub item **B-211** closed it in R and pinned it,
with the test *a field two checks both find is reported once: a required IRI a
configured schema declares* in `tests/testthat/test-sdp-field-setters.R`.
metasalmonpy's suite has no such test, as both workpads say. What is owed is the
twin, shown to fail when `add()` keeps a second row for the field. It is not a
port and not a register row, because nothing behaves differently. It was found
after both halves had merged, and a hub claim covers one branch in one
repository. Its metasalmonpy queue item is **B-260**.

**The development version after 0.5.0 adds a documentation port to what the
mirror is owed (2026-09-25): the semantic-review guide's account of the two
canonical sets.** Hub item **B-192** rewrote the passage of
`vignettes/post-review-package-publication.Rmd` from which metasalmonpy's
`guides/semantic-review.qmd` was transcribed, after metasalmonpy pull request 31
had fixed that guide's larger error. The R text departs from the Python wording
where the wording was not accurate for R, and two of those departures hold for
Python too. Measured by the B-192 run on metasalmonpy `main` `70fa8fd`, and read
again on `f1f7230` by the 2026-09-25 queue sweep: the guide says the package
"stops validating" because of a row added for a code-resolved procedure
(`:463`), where the ledger is read only by `_export_reviewed()` in `eml.py` and
never by `validate_salmon_datapackage()`; and it says no reviewer ever selected
such a procedure as a slot (`:456-457`), where `review_console.py` lists
`codes.csv` among `WRITABLE_FILES`, so a reviewer can decide a code value's
`term_iri`. It is owed as a documentation port, not a register row. It did not
land in the same stream because a hub claim covers one branch in one
repository. Its metasalmonpy queue item is **B-261** (B-261 **landed 2026-10-01
as metasalmonpy #79**, merged as `9304851`); the guide port was under review in
that pull request from 2026-09-30.
Read by B-262 on 2026-09-30 at
Python `main` `e81cacd`: `semantic_closure.py` repeats the same reviewer gloss
in its header and target-context comments (lines 18 and 599). Those matching
comment corrections, owed after pull request 79's guide-only landing, are
**under review as metasalmonpy pull request #111 from 2026-10-09**; no
behaviour differs. Its handed-off claim is not extended here.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25): a code-resolved procedure is a vocabulary term and never a
review target.** Hub item **B-171** added the R test of that name to
`tests/testthat/test-semantic-closure.R`, on a fixture that binds a data column
to a measure as `sosa:usedProcedure`, so that its code values' `term_iri` land in
the measurement set and in no review target. It is the first test to reach the
role fallback in `.ms_closure_iri_roles()`, and a mutation of that fallback
fails it. At the 2026-09-25 measurement, metasalmonpy had the same producer and
the same fallback, `_iri_roles()` in `semantic_closure.py` (at `:504-507` on
`f1f7230`), and
`tests/test_semantic_closure.py` had no `usedProcedure` component, no
observation structure and no `example.org/methods` IRI: read by the B-171 run on
`25dc7f3`, and again by the 2026-09-25 queue sweep on `f1f7230`. Its one
set-difference test pinned the other direction, `smn:Observation`. What was owed
was the twin, with a mutation of `_iri_roles()`'s fallback shown to fail it. It is
not a port and not a register row, because nothing behaves differently. It did
not land in the same stream because a hub claim covers one branch in one
repository. Its metasalmonpy queue item is **B-264**; the test twin **landed
2026-10-01 as metasalmonpy #81**, merge `430b568`, without a runtime change.

**The development version after 0.5.0 adds to what the port owes (2026-09-30):
the closure locates a code-resolved procedure in `codes.csv` `term_iri`.** Hub
item **B-265** replaces the invented `codes.csv` `method_iri` address in R's
gap and incomplete-evidence rows with every carrying code row's dataset,
table, column, code value and target key. An IRI shared by two code rows gets
two address rows; `render_ontology_term_request()` renders two candidate
requests, which must be reviewed before filing to avoid duplicate issues.
Warnings and placement rationales name `term_iri`. At Python main `d68383c`,
metasalmonpy's closure had the same invented address; this was an owed port,
not a chosen difference or a new numbered row. **Why not in the same stream:** a hub claim
covers one branch in one repository. The Python half is **B-266**, scoped to
mirror the `codes.csv` `term_iri` address and the two RED-tested cases. **This
one is closed.** `B-266` **landed 2026-10-03 as metasalmonpy #96**, merge
`552bfa2`: both controls failed before the port, and the final focused closure
file passed all 53 tests. The extras dependency leg exercised the YAML-gated
controls; shared IRIs retain every carrying address and separate request
drafts. The port adds no numbered deviation row.

**The development version after 0.5.0 adds a corrected NuSEDS `AREA`
description to what the mirror is owed (2026-10-01).** Hub item **B-401**
changes both metasalmon example dictionaries from PFMA Area to DFO sub-district,
as defined by NuSEDS's own data dictionary and map. metasalmonpy's bundled
`data/column_dictionary.csv` at main `552bfa2` still called `AREA` a PFMA Area.
This was an owed data/documentation port, not a deliberate difference or a
register row.
It did not land in the same stream because a hub claim covers one branch in
one repository. The metasalmonpy item is **B-402**; the
independent specification-example correction is **B-403** in `smn-data-pkg`.
**This one is closed.** `B-402` **landed 2026-10-03 as metasalmonpy #97**,
merge `24b6472`. The complete Python dictionary now matches R's B-401 file
byte for byte, changing only the AREA label and description; semantic IRI
cells are unchanged.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the warning for a column kept as text names the column and the values.** When
`apply_salmon_dictionary(strict = FALSE)` cannot convert a column to its
`value_type`, metasalmon keeps it as character with a warning that has always
named the column and, since hub item **B-55**, also names the values that
cannot be read as that type. metasalmonpy's warning names neither: *Coercion to
integer failed; keeping as string*, from `dictionary.py:822` on `f1f7230`,
measured there by the 2026-09-25 queue sweep with `"x"` in a column typed
`integer`. The B-241 run found it and left it outside that port. It is owed as a
port, not a register row, because nobody chose the difference. It did not land
in the same stream because a hub claim covers one branch in one repository. Its
metasalmonpy queue item is **B-275**.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the direct `suggest_semantics()` call keeps `llm_top_n` candidates per role for
the LLM, and `DESCRIPTION` declares `frictionless`.** Hub item **B-57** (backlog
#57) makes `suggest_semantics()` apply `.ms_llm_effective_shortlist_size()` to
`max_per_role` when `llm_assess = TRUE`. That is the rule
`.ms_llm_review_plan()` already applied for every wrapper, and applying it to a
wrapper's widened value changes nothing. Before, the direct call kept
`max_per_role` candidates per role, so the documented `llm_top_n` default of 5
became the `max_per_role` default of 3 in front of the LLM. Without `llm_assess`
nothing changed. The same item names Python 3 and the `frictionless` Python
package in `SystemRequirements`, as optional, because
`dwc_dp_build_descriptor(validate = TRUE)` runs both and nothing declared
either.

**The port is owed because metasalmonpy has the same defect.** Its
`suggest_semantics()` in `semantics.py` keeps `res.head(max_per_role)` at the
first pass (`:1001`) and widens only the argument it hands the review,
`max_per_role=max(max_per_role, llm_top_n)` (`:1082`), which the retry
retrieval reads. It was measured 2026-09-25 on metasalmonpy `main` `f1f7230`
(Python 3.11.15, pandas 3.0.5), with an injected `search_fn` giving eight
candidates per role and a recording `llm_request_fn`, under the defaults. The
first pass kept 3 per role, and the first review request named 3 per role,
which is what R did before B-57. The pin should be the R test's
(`tests/testthat/test-llm-shortlist-width.R`): with the defaults, five kept per
role and five named in the first request; a larger `max_per_role` still setting
how many are kept; three kept without `llm_assess`. The `frictionless` half has
the same shape: `dwc_dp_export.py` imports `frictionless` inside
`validate_descriptor()`, and `pyproject.toml`'s `[project.optional-dependencies]`
has no entry that names it. The counterpart of R's `SystemRequirements` line is
an extra that does. Both are owed as a port, not a register row: once they land
the two implementations behave alike again. They did not land in the same
stream because a hub claim covers one branch in one repository. Their
metasalmonpy queue item is **B-302**, **landed 2026-10-10 as metasalmonpy #80**
(opened 2026-10-01 by `a-8b23709cce768317`, handed off that day; merged as
`27e37de`).

**Two of B-57's fixes owe metasalmonpy nothing, and both answers were measured
on `f1f7230`.** `find_terms()` there searches its sources one after another in
`term_search.py`, so no parallel worker can fail to deliver. Its ICES helpers
in `ices_vocab.py` already fill a missing column with `""` and return an empty
frame for an empty or failed response. The four response shapes that aborted R
all degraded there, so R moved to match the mirror. B-57's two refiled halves,
**B-300** (what `dwc_dp_build_descriptor(validate = TRUE)` does with its report)
and **B-301** (the composite-intent gate's `optional_hint_fields`), will owe
metasalmonpy a half each once Brett rules them. metasalmonpy has the same
behaviour in both places.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the ICES helpers warn when the request fails.** Hub item **B-377** makes
`ices_code_types()`, `ices_codes()`, `ices_find_code_types()` and
`ices_find_codes()` tell a failed request from an empty answer. They now handle
the `metasalmon_search_failure` condition `.safe_json()` signals, as
`find_terms()` already did, so a refused connection, an HTTP error status, a
timeout or an answer that is not JSON gives a warning naming the request, with
any secret in it redacted, and what failed. The result is still the empty
tibble, and an answer of `[]` still gives it with no warning. It is a warning
and not an error because the return value does not change: the list helpers
have always returned the empty tibble for a failed request, and B-57 made the
find helpers return it rather than abort.

**The port is owed because metasalmonpy has the same defect.** Its helpers give
an empty `DataFrame` with no warning for an answer of `[]`, a refused connection
and an HTTP 503 alike. That was measured on its `main` at `056fccc` by the
second 2026-09-25 queue sweep, with `urllib.request.urlopen` patched, and
`ices_vocab.py` and `term_search.py` are unchanged from there to `dab0bb2`, its
`main` when this was written. Its `_signal_search_failure()` records a failure
only when a caller has installed a sink, and `ices_vocab.py` installs none. The
pin should be R's tests in `tests/testthat/test-ices-vocab.R`: with the request
mocked to refuse the connection and to answer HTTP 503, each of the four helpers
warns once, naming the request, and returns an empty frame; with `[]` it returns
one with no warning; and a secret in the request URL or in the failure text does
not reach the warning. It is owed as a port, not a register row: once it lands
the two implementations behave alike again. It did not land in the same stream
because a hub claim covers one branch in one repository. Its metasalmonpy queue
item is `B-378`, which **landed 2026-09-26 as metasalmonpy #68**, `2d2ab2c`: the
four ICES helpers warn on a failed request, as in R.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
a `codes.csv` row with no code value gets no semantic target.** Brett ruled it
on 2026-09-25. The codes schema lets a row leave `code_value` empty when it
supplies `vocabulary_iri`, and defines `term_iri` as the term that `code_value`
represents, so such a row has no code value for a term to represent. Hub item
**B-276** carries it out in metasalmon: `.ms_semantic_discover_targets()` forms
no target for such a row, in any role, and a row of the same column that has a
code value keeps its targets. So `suggest_semantics()` and `create_sdp()` write
no suggestion for it, and every call `review_semantics()` prints for its column
runs. Empty means NA, or text that is blank once trimmed, which is how the
review console already read a code value; the text `NA` is a code value and
keeps its targets. The B-242 paragraph above calls one case not a divergence,
because neither implementation fixed it: a code slot whose row has no code
value, and so no call of its own. Until the port lands, it is one.

**The rule is enforced in two places, and the port copies both.** They read one
predicate, `.ms_semantic_code_value_is_empty()`. Target discovery applies it in
its codes loop, the one place a `codes.csv` target is formed. `review_semantics()`
applies it to its `keep` mask, the step every queued slot passes, because a
`semantic_suggestions.csv` written before the ruling still carries such a row's
candidates. There the row is found by its file, through
`.ms_review_is_code_slot()`, and by its code value, never by its
`target_row_key`, which spells the empty value `NA` from R and `nan` or nothing
from metasalmonpy. It is dropped without a message, as a candidate naming no
term is (B-246), so it is gone with `include_filled = TRUE` too and a decision
recorded on it is not replayed. The rows stay in the file, and
`semantic_suggestions()` still returns the file as written. The matcher keeps its
file test, so a blank `code_value` never selects such a slot in a review built
before the ruling.

**The port is owed because metasalmonpy has the same defect.** The codes loop of
`suggest_semantics()` in `semantics.py` checks `term_iri` and never `code_value`,
read on `main` `c7be120`; the filing that recorded the ruling measured the
targets it forms on `ba1b54a`, under *The 2026-09-25 specification rulings* in
`knowledge/backlog.md`. The pin should be the R tests' twins.
`tests/testthat/test-semantic-suggestions.R`: discovery and `suggest_semantics()`
give such a row no target and its column's coded row keeps its own, for each
empty spelling, and a code whose value is the text `NA` keeps its target, whose
twin is the text `nan`. `tests/testthat/test-review-console.R`: suggestions
recorded before the ruling queue no slot for the row; the round trip through
`create_sdp()` for a column whose only code row names a vocabulary, and for one
with a coded row beside it; and a `semantic_suggestions.csv` carrying the rows
an earlier version wrote, keyed `NA`, `nan` and nothing, with one of them
recorded as rejected. It is owed as a port, not a register row: once it lands
the two implementations behave alike again. It did not land in the same stream
because a hub claim covers one branch in one repository. Its metasalmonpy queue
item is `B-277`, which **landed 2026-09-26 as metasalmonpy #69**, `5b03724`: a
code row with no code value gets no semantic target there too.

**The development version after 0.5.0 adds to what the port owes (2026-09-27):
the `sdp-0.3.2` bundle and the remote schema pin** (hub item **B-198**).
metasalmon pinned the `sdp-0.3.2` tag, the first smn-data-pkg release carrying
the Q-51 ruling, and in the same change re-vendored every file its loader reads
from that tag: the six metadata schemas, the v0.3 profile and `sdp.rules.yaml`.
`inst/extdata/sdp-bundle-manifest.json` names the tag and each file's SHA-256,
and an offline test fails when the bundle, the manifest and the pin disagree.
At that 2026-09-27 observation, metasalmonpy pinned `sdp-0.3.0` and vendored that release, with `sdp.rules.yaml`
from a later commit (`B-166`, which **landed 2026-09-25 as metasalmonpy #52**,
`4cc9ea8`), so it owed the same move: pin `sdp-0.3.2` and
re-vendor every file its remote loader fetches from that tag. Moving the pin
with only some of the files would reopen the split this change closed here, and
a manifest test like this one catches that without a network. That port is
**B-199**, and its item file holds its state and ordering. It did not land in
the same stream for the structural reason every entry here shares: a hub claim
covers one branch in one repository. **No new numbered row**, on the same
reasoning as B-145 above: the pin divergence belongs to **row 38**, which
described the two defaults as identical, and that row was amended in place to
record the window and what a user sees differ during it. One consequence reaches
past the bundle itself. A semantic review packet records the vendored bundle's
version in `pins.sdp_profile.version`, so this change regenerated the packet
conformance fixtures, and every golden `packet_id` moved. At that observation, metasalmonpy did not vendor those fixtures yet. Its packet half, B-327, would build packets against its own vendored bundle. B-327’s dependency remains governed by B-199’s authoritative queue state; this source comparison does not close that dependency or record B-327 as landed.

**This mirror debt is closed.** `B-199` landed as metasalmonpy pull request **#76** on 2026-10-06, merge `92df2ffddd9bdb4918617e7c601c3dcb1268c7ca`, from accepted head `13e17faebcb7bfbf779189766afb4f12f2ce5773`. The completed port restores the shared `sdp-0.3.2` pin and eight-file manifest-bound bundle; it records no B327 completion or new parity choice.

**The development version after 0.6.0 adds to what the port owes (2026-11-15):
three `create_sdp()` inference cues** (hub item **B-440**, metasalmon pull
request #285). R now reads a trailing unit token in a measurement column's name,
so `fish_length_mm` searches for millimeter rather than count, while a compound
unit such as `mg/kg` is left unread; it leaves administrative date columns
(processed, data entry, created, modified and similar) out of temporal
coverage; and it writes a `REVIEW REQUIRED:` `spatial_extent` note, keeping the
extent unflipped, when every longitude is positive in the window longitude 50
to 180, latitude 30 to 75. metasalmonpy has all three gaps on `main` at
`2530d07`: `infer_dataset_metadata_from_resources()` in `metadata.py` uses the
same date-name pattern and writes the extent unchecked, and
`_is_count_like_measurement()` in `semantics.py` mirrors the count fallback.
The port is **B-441**, and its item file holds its state and ordering; its
twins of the tests in `tests/testthat/test-create-sdp-inference-cues.R` are
what retire it. It did not land in the same stream because the R fix was asked
for on its own, after a contractor's R output showed the gaps. **No new
numbered row**: both implementations share the gaps today, so this is an owed
port, not a chosen difference.

**This one is closed.** `B-441` landed as metasalmonpy pull request **#120** on 2026-11-24, merge `ee05cc956666ab1ca3810a9425f3b852ac633809`. The unit query in `semantics.py` reads a trailing unit token and no longer counts a column that names a physical quantity, and `infer_dataset_metadata_from_resources()` in `metadata.py` leaves administrative date columns out of temporal coverage and writes the same `REVIEW REQUIRED:` `spatial_extent` note in the same window. `tests/test_create_sdp_inference_cues.py` holds the twins of `tests/testthat/test-create-sdp-inference-cues.R`. No register row is added: the two implementations agree on all three again. The comparison that confirmed it found older differences in measurement-header reading that predate B-440; they are B-446.

`B-446` landed as metasalmonpy pull request **#122** (`47bd244`). With metasalmon #293 (`46b9ab8`, B-449), both SDKs break paired-unit ties by codepoint order. The merged SDKs produced byte-identical results for all 86 discovery targets under `LC_ALL=C`; no deviation row was needed.

**The development version after 0.6.1 [corrected 2026-12-12: after 0.6.2, which shipped without it] adds to what the port owes (2026-12-07):
the `sdp-0.3.3` bundle and the remote schema pin** (hub item **B-443**,
metasalmon pull request 295). metasalmon pinned the `sdp-0.3.3` tag
(smn-data-pkg `466d3e8`) and re-vendored all eight files its loader reads from
that tag; `inst/extdata/sdp-bundle-manifest.json` names the tag and each file's
SHA-256. Measured 2026-12-07 on metasalmonpy `main` at `fcc9a9e`, its `SDP_SPEC_TAG`
(`sdp_schema.py:68`) and `data/sdp-bundle-manifest.json` still name
`sdp-0.3.2`. The port is **B-444**, and its item file holds its state and
ordering. What differs until it lands:

- **The version each writes.** A package written with a blank `spec_version`
  declares `sdp-0.3.3` from R and `sdp-0.3.2` from Python, in
  `metadata/dataset.csv` and in `datapackage.json`'s `sdp.specVersion`.
  Rewriting the other side's package prints the patch-release message on
  either side, not a warning, because `.ms_sdp_same_minor_version()` and
  `_sdp_same_minor_version()` (`sdp_schema.py`) both compare only the major
  and minor numbers.
- **One `review_metadata()` hint.** For a bare placeholder in `tables.csv`'s
  `method_iri`, both take the hint from their own vendored schema description
  (`.ms_metadata_field_description()` in `R/sdp-field-setters.R`, `_gap_row()`
  in `sdp_field_setters.py`), and only R vendors the reworded one.
- **Every golden `packet_id`** under
  `tests/testthat/fixtures/semantic-review/v1/`. A packet pins the vendored
  bundle's version inside the bytes its `packet_id` hashes, so this change
  regenerated the tree. metasalmonpy vendors it byte for byte, and B-444
  recopies it before either package is released.

Nothing a validator reads differs. The four changed files differ in version
strings, the `spec_version` example and the `method_iri` description, and
neither package's validator reads any of them. **metasalmonpy's parity job is
expected to be red from this merge until B-444 lands.** It clones metasalmon
`main` at depth 1 (`.github/workflows/parity.yml:117`), and
`tests/test_semantic_review_parity.py` compares the fixture tree byte for byte
and checks that an R-built packet's `packet_id` equals the vendored one. Both
fail against the regenerated tree until B-444 recopies it, so that red is this
window, not a regression. **No new numbered row**: the pin divergence belongs
to **row 38**, amended in place, as at B-198.

**This one is closed.** `B-444` landed as metasalmonpy pull request **#126** on 2026-12-12, merge `c62a3f8399beb0576fdd206aac3a226f675aef4b`. From that merge both packages pinned `sdp-0.3.3` and vendored the same eight-file bundle from `466d3e8`, byte for byte; what each pins now is the generated `sdp-pins` table in the roadmap's release index. metasalmonpy recopied the regenerated semantic-review fixture tree from metasalmon `main` at `753dbe7`, and its git tree is the same object, so the parity job passed on #126's head. `tests/test_sdp_schema.py` holds the twin of R's `sdp-0.3.2` compatibility test. No register row is added: row 38 records the convergence.

**The one register change that is owed is a correction, and it must be made in
place.** metasalmonpy's `PARITY.md` **row 31** closes with *"verified identical
to R's output for all three strategies"*. That was true when written and went
false at `v0.5.0`: R's `reviewed` path is now exempt from the unattended
auto-apply gate, and R writes a `decision_reason` column Python does not have.
**Nothing over there will announce it**, because the row still reads as a
passing verification — which is the worst shape a stale register row can take.
Amend row 31 rather than adding a row beneath it: a new row saying the two
differ, sitting under an older row saying they were verified identical, leaves
a reader to guess which sentence is current.

The amendment replaces row 31's **final clause only** — everything from
`— verified identical` to the end of the cell — leaving the Kind, the
difference column and the rest of the rationale untouched:

> — verified identical to R's output for all three strategies **against
> metasalmon 0.4.0, and no longer identical as of metasalmon 0.5.0
> (2026-08-25)**. Two R-side changes broke it and neither is ported yet.
> **(1)** R's `reviewed` path is now **exempt from the unattended auto-apply
> gate**: `apply_semantic_suggestions(strategy="reviewed")` no longer runs
> accepted rows through `.ms_filter_auto_apply_suggestions()`, because on that
> path a human has read the definition and said yes, so the lexical
> compatibility regex was silently overruling an explicit decision (metasalmon
> backlog #118). This package still applies that gate at `semantics.py:1294`,
> so it can drop rows R now applies, and the caller is told only that some rows
> "did not meet the requested filters". **(2)** R writes a **`decision_reason`**
> column into `semantic_suggestions.csv` and reads it back on the next review;
> this package has no such column, so a rejection's recorded reason does not
> survive a round trip here. **Retirement condition:** the S5 port lands (the
> nine review-and-edit functions, `decision_reason`, and `decision` replay on
> queue rebuild), and the three strategies are re-verified against metasalmon
> 0.5.0 or later — at which point this clause becomes a dated identity claim
> again, naming that version.

*Retires when:* metasalmonpy carries the S5 port and claims 0.5.0, at which
point this whole section is replaced by whatever deliberate differences the
port actually chose — which is the only thing that belongs in the table above.

**Rows 54–58 were added 2026-08-24 by a hub-side pass, closing a one-sided
window the checker had been reporting since metasalmonpy's 0.4.0 parity audit.**
The audit had write access to metasalmonpy and not to this repository, so it
spent five numbers in `PARITY.md` and handed the twin text over in its report —
the expected transient state for a difference discovered on the mirror side, and
indistinguishable from drift to a check that reads numbers. `PARITY.md` says so
in a note that **should now be deleted by the next metasalmonpy change**: it
names its own retirement condition as "the moment the hub lands its twins", and
that moment is this commit. The same pass updated rows 11, 12, 16, 28 and 29,
each of which described metasalmonpy or metasalmon as it was before 0.4.0 — row
28's Difference cell had been contradicted by its own Why cell since the backlog
#85 consolidation landed, and row 29 asserted a per-module `_ACCEPTED_PROVENANCE`
the mirror no longer has. Row 32 needed nothing: PR #89 had already carried the
seven-surface guard convergence into it. **Rows 54 and 57 are recorded as
`direction not yet ruled`** and raised as [Q15 and Q16](questions.md); under the
2026-08-17 amendment an honest undecided is the correct state for a divergence
nobody has ruled on, and inventing a ruling to make a row look finished is the
failure this register is for.

**Row 59 was added 2026-08-25 and its twin has not landed yet — the mirror
image of the rows 54–58 situation above.** The pass that added it had write
access to this repository and not to metasalmonpy (a deliberate constraint of
the Q12 implementation stream, which was told not to edit the mirror), so it
spent the number here and handed the `PARITY.md` twin text over in its report.
The checker reads numbers, so **it will report 59 as one-sided until a
metasalmonpy change applies the twin**, exactly as it reported 54–58. That
transient is expected and is not drift; what would be drift is the number being
spent on one side and the *content* never following. Whoever applies the twin
should delete this paragraph in the same change, and can measure the row rather
than trust it: build one in-memory mapping set with a typed `confidence` column
in each implementation and diff the canonical bytes.

**Rows 46 and 51 were updated 2026-08-24 by a hub-side rulings pass, and their
twins have not moved yet.** Brett ruled [Q4](questions.md) (the 173-row Fraser
coho example is the gold standard) and [Q14](questions.md) (one shared ownership
sentinel, breaking change accepted). Both rows now record a **ruling** rather
than a code change, so there is no metasalmonpy PR for them to ride — the same
structural cause as the numbering collisions below, in its content form. The
twin text for `PARITY.md` rows 46 and 51 was written out in that pass's pull
request for a metasalmonpy agent to apply. **Until it lands, the twin is a
version behind on content, and the checker below cannot see it** — it reads
numbers, and no number was spent. This is the one live disagreement; the
paragraph beneath is otherwise still true. **Row 51 moved again with queue
B-113**, which chose the shared name and changed metasalmon's half, so its twin
now owes both the ruling and that record; queue B-127 carries them, in the pull
request that changes the metasalmonpy half. B-127 **landed 2026-10-06 as
metasalmonpy #65**, `3ebb3cf`.

**No other disagreement with the twin is live** (2026-08-21). Three were,
and all three are discharged rather than carried forward: row 25's Kind (this
side moved to *Gap*, both halves now closed), row 32's text being a version
behind on the twin (rewritten there), and the hub-only validator row (now row
41, mirrored there). Earlier corrections the twin owed — rows 17, 18, 20, 22,
23, 26 and 27 — were all made on 2026-08-17. **Do not re-file any of them.**
The corrections travelling the other way this pass are rows 37 and 38, where
the twin described R as it was rather than as it is: one redactor since 0.2.5,
and a schema pin on the `sdp-0.3.0` tag rather than a branch.

**Rows 9, 27, 33, 38 and 46 were updated at S10 chunk A (2026-08-22)**,
against metasalmon `main` at `e02111a` and metasalmonpy at PR #14's merge: 9
rewritten for the landed registry removal, 27 and 38 marked converged by the
bundle-and-pin flip, 33 discharged by measurement, and 46's era-lag half
retired. No new number was spent. The twin carried the same five updates
first — they merged inside PR #14 itself — and this register followed in a
hub-side pass. No disagreement went live in the gap, but the gap existed, for
the same structural reason as the collisions below: a difference retired by a
Python-side PR has no hub PR to ride until someone opens one.

**Rows 21 and 22 were updated, and rows 47 and 48 added, at S10 chunks B and C
(2026-08-22).** Chunk C (metasalmonpy PR #15) converged row 22 and gave row
21's token its single authority, measured against metasalmon `main` @
`39818ce`; chunk B (PR #16) closed the crosswalk wiring gap as row 47,
measured against `main` @ `9d8f125`; row 48 records the metadata-placeholder
divergence chunk C found in passing, which closes at chunk D. As at chunk A,
the twins landed first — inside the two PRs — and this register followed in a
hub-side pass. The numbering held this time because the near-collision was
caught **before** merge rather than after: PR #15 originally claimed 47, ran
the checker pre-push, found chunk B had already committed its own 47 on an
unmerged branch, and moved to 48 on the committed-first precedent — the first
collision prevented rather than repaired, and the first evidence the checker
below earns its keep as a pre-commit step.

**Rows 37, 39, 41 and 48 were updated, and rows 49 and 50 added, at S10
chunks D, E and F (2026-08-22)** — metasalmonpy PRs #20 (D), #17 (E) and #19
(F). Chunk D closed row 41 and converged row 48, and claimed **49** for the
`melt`/`pivot_longer` pointer; chunk E claimed **50** for the env-prefix alias
window and appended row 39's cache-key consequence; chunk F rewrote row 37 in
place and claimed no number. As at chunks A–C, the twins landed first — inside
the three PRs — and this register followed in a hub-side pass.

**The numbering held again, and this time under genuine concurrency**, which is
the first evidence that the pre-commit checker plus an announced claim is enough
for parallel agents. D and E were in flight simultaneously and both ran
`scripts/check-parity-registers.py` before pushing: E claimed 50 and stated in
its PR body that *49 is deliberately left for the chunk-D agent, which announced
claiming from 49*; D verified the current highest before claiming rather than
assuming, found 49 free in both registers, and took it. F, stacked on E, claimed
nothing. Two rows, two PRs, no collision — against two collisions repaired and
one prevented in the preceding weeks.

**The lag this pass exposes is content, not numbers.** The checker reports a
one-sided *number*, which is how rows 49 and 50 surfaced; it cannot report that
rows 37, 41 and 48 had gone stale here while their twins were rewritten, because
it does not read content. Row 41 is the sharper case: it carried a clause
asserting that backlog #91 *"still says row 35"* when #91 had already been
corrected to 41, so this register was wrong about a third document while
correctly describing itself. Read that as the standing limit of the check below.

**Both numbering collisions had the same cause, and it now has a check.** Row
33 was row 29 until 2026-08-17: this register took 29 for the `sdp_methods.py`
whitespace gap while metasalmonpy's 0.1.8 work took it for the
reproducibility-manifest provenance row and 30–32 behind it. Brett resolved it
in metasalmonpy's favour — four committed rows against one — and the whitespace
row moved. Row 41 was row 35 until 2026-08-21, colliding the same way with
metasalmonpy's released `integer`-storage row, and was resolved on that
precedent: the committed, released row keeps the number. The cause is
structural rather than careless. Both registers are updated "in the same PR
that introduces the difference" — a rule written when differences were
introduced on the Python side. A divergence *ruled on in metasalmon* (row 32)
or *found while reading R* (rows 41–46) has no Python PR to ride, so it gets
numbered here without seeing what the mirror has already spent, and the twin
silently keeps stale text. Now that R is allowed to be the side that changes,
an R-side PR must carry the twin update too.

Run the number check before adding a row, and again before committing:

```sh
python3 scripts/check-parity-registers.py
```

It reads both registers, and fails on a number used twice in one file, a number
present in one register and not the other, or a row whose number cannot be
parsed. **What it does not check is content** — two rows can share a number and
describe different things, which is what a collision looks like the moment
before it is noticed, so it catches the shape of both collisions above but not
the wording drift rows 32, 37 and 38 carried. **It needs both checkouts, so it
cannot run in either repository's CI as things stand** (`knowledge/` is excluded
from `R CMD build`, and neither repository checks the other out). Where it runs
automatically — a hub workflow that checks out metasalmonpy, a metasalmonpy
workflow that checks out the hub, or neither — is **open**; until it is
decided, this is a local pre-commit step and `tests/testthat/test-parity-register-guard.R`
skips loudly rather than passing quietly. *Retires when:* the two registers
live in one repository, at which point a single test can read both directly.

Maintenance: a new deviation is added in the same PR that introduces it, in
both registers, in the same stream, at the same number.

## Commons-reader measurement, 2026-10-04 (B-278/B-279)

At R `3e8a9a1` and Python `d01b93f`, the full 110-record commons export and
both shared fixtures yield the same 49 gap fields, ordered holds, routes,
repositories, titles and bodies after missing-value normalization. The actual
export retains 35 explicit draft routes and 75 holds. Fixtures are byte-identical;
no term definition, type, IRI or verification decision is inferred.

This measurement covers default labels. Existing nondefault `issue_labels`
behavior differs: R replaces exact empty strings with missing values, removes
duplicates and supports row-aligned lists; Python preserves the supplied label
object on each row. B-278/B-279 preserve their respective ordinary SDP behavior.
This is a preexisting difference, not a new design ruling or an assertion of
universal payload parity; choosing a common normalization remains unresolved.
No numbered deliberate-difference row is opened or claimed closed here.


**Development SSSOM field-range port (2026-10-01), B-269 → B-270.**
R validates `predicate_type` against SSSOM 1.1's entity-type enum (excluding
`rdfs literal` and `composed entity expression`, which the schema explicitly
forbids in this slot), including propagated mapping-set metadata.
`subject_category`, `object_category` and `similarity_measure` are strings,
not entity references; the remaining reference columns keep their checks.
The four new tests in `test-sssom.R` pin each field, invalid predicate values,
all predicate-legal enum values in rows/metadata and writer round-tripping.
Python PR 100 landed the matching field/enum rules on 2026-10-05 as
`29539c74a7ff519cf37941bdc129700b835b7d19`, from reviewed publication
`295912800d2ce62e62207b2c2e571dcb2c9a565a` (B-270). Its tests-only
checkpoint `60962045` reproduces the former refusals and missing metadata
checks; the implementation retains the genuine identifier/profile guards.
Both implementations follow the same pinned schema rule. This completed
existing port creates no new deliberate parity deviation. Schema source:
[SSSOM snapshot](https://github.com/mapping-commons/sssom/blob/667d3c579d92ad2e1a480503625eeef1e6af8e6d/src/sssom_schema/schema/sssom_schema.yaml).
