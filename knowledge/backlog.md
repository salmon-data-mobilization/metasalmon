---
type: InformationObject
title: "Bugs and improvements backlog"
description: "The evidence for the metasalmon defects and improvements found before 2027-01-01, with file:line citations and verification status. Closed to new entries; the open items are the queue files."
status: draft
tags: [backlog, defects]
psc:
  id: metasalmon:backlog
  contexts: [metasalmon:context:hub-coordination]
---

# metasalmon — bugs & improvement backlog

**Closed to new entries since 2027-01-01 (Brett).** It is kept because queue items and cards cite it. The evidence for a new defect goes where `HUB.md` at the repository root says, and the open items are the files under `queue/items/`.

Findings from the 2026-06-24 architecture-plan review (multi-agent code reading +
two adversarial verification passes + author spot-checks). Each item cites
`file:line`.

**Verification status legend**
- **confirmed** — an adversarial verifier read the cited code and upheld it.
- **spot-verified** — the author read the code firsthand this session.
- **finder-verified** — surfaced by a focused finder agent with line-level tracing
  but not independently re-verified (the second adversarial pass was cut short by
  the org spend limit).
- **unverified** — evidence-cited but the adversarial verifier errored on the
  spend limit; re-confirm before acting.
- **by-design** — investigated and judged intended behavior (kept for the record).

Severity = how much it can bite a real user. An item's severity lives in the
`severity` field of its file under `queue/items/` (ruled 2026-09-25), not in
this file: a severity quoted here records what was true on the date it was
written, and where it differs from the item file, the item file is right.

**Implementation status legend (updated 2026-07-28 on `feature/theme-a-semantic-review`)**
- **fixed** — implemented on this branch and covered by focused tests.
- **done-for-plan** — the refactor-plan objective was completed, but a broader
  future improvement may remain.
- **partially addressed** — risk was reduced or documented, but the underlying
  backlog item is not exhausted.
- **open** — still present in the codebase.
- **deferred** — deliberately left out of the current refactor because it belongs
  to a separate roadmap or would change behavior beyond the plan.

**Current snapshot (re-audited 2026-08-21 against `main` and the sibling repos).**

- **Closed:** #1, #2, #4, #5, #6, #7, #8, #10, #11, #12, #14, #15, #16, #17, #18,
  #19, #20, #21, #25, #27, #28, #32, #34–#42 (the 0.2.0 P0 remediation), and
  #64–#71 (defects in the 0.2.0 fixes themselves, caught in PR #11 review).
- **Closed with a correction to a previously wrong marker:** #9 and #33 — both
  had been marked fixed but were not verifiable from a clean clone. See each item.
- **Partially addressed:** #26, #29, #30.
- **Open:** #3, #13, #22, #23, #24, #31, #44, #48, #49, #53, #55–#61, #78, #80, #82, #83, #86, #87, **#89**, **#90** (ruled 2026-08-24,
  the spec-repo change is unwritten),
  and **#95**, **#103–#108**, **#111**, **#112**, **#113**, **#114** (both
  ruled 2026-08-24 and both unimplemented) and **#115**, **#116**, **#117**
  (all new 2026-08-25), plus
  item 0 (gcdfo), and **#119**, **#120** (both new 2026-08-25). **#74 closed
  2026-08-25** — the whole R-native review and editing flow shipped, and a
  package now reaches strict validation entirely from R; **#60 narrowed** the
  same day (its accessor clause closed, every other clause stands, so it stays
  open above); **#118** filed and fixed the same day. Open only in
  part: **#76** (ruled 2026-10-23 as [Q73](questions.md): both method
  branches stay in gcdfo; the gcdfo change is
  [dfo-salmon-ontology #89](https://github.com/dfo-pacific-science/dfo-salmon-ontology/pull/89),
  awaiting its collaborator's review), **#79** (four of its six
  findings shipped with S11 slice 2; the KNB-vignette split and the export
  coverage count remain), and
  **#99** (this repo's dictionary is fixed; metasalmonpy and smn-data-pkg
  still ship the two 404 IRIs).
- **Open and awaiting a decision rather than an implementer:** #87's benchmark
  half, **#115** (which spelling a descriptor `POSIXct` takes — a shared defect
  in both implementations, and ruling on it in one repository only would create
  a parity row instead of closing one), and #106 (which
  reading of "typed as a SOSA Procedure" the spec means, the same undecided
  question as #76's open half). Listing them as plain open items overstates how
  ready they are to pick up. *(#93's items 3–5 were on this list until
  2026-08-24; [Q12](questions.md) ruled, and they are now retired — see
  the Fixed line below.)*
- **Ruled 2026-08-24 (Brett), and therefore now awaiting an implementer rather
  than a decision:** **#90** (permit the I-ADOPT descriptor keys; the spec
  validator learns them — [Q3](questions.md)), which also unblocks **#109**;
  **#113** (one shared package-ownership sentinel, breaking change accepted —
  [Q14](questions.md)); **#114** (adopt `metadata/semantic/**` into the SDP
  specification — [Q11](questions.md)). Each carries its ruling inline. **All
  three land outside this package** — two in `smn-data-pkg`, one in both
  implementations — which is why none of them is in a metasalmon release plan.
- **Fixed by release:** #63 in the 0.2.0 merge; #43 and #62 in 0.2.1; #45, #46
  and #50 in 0.2.2; #47, #51 and #52 in 0.2.3; #54 and #72 in 0.2.4; #73 in
  0.2.5; #77 in 0.2.6. #85, #88 and #94 are fixed in the development version,
  and the 2026-08-21 recon-fix pass (branch
  `fix/2026-08-21-recon-defects`) fixed **#97, #98, #100, #101, #102**, #93
  item 2, #96's destructive trigger, and #99 for this repo's own dictionary.
  **#96 is now fully retired**: its remaining ordering half (unlink before the
  last abortable step) was fixed in the development version on 2026-08-22
  (branch `fix/2026-08-22-abort-safe-write-path`) by making
  `write_salmon_datapackage()` transactional — render everything, then install
  through the atomic write set with rollback — with RED-verified abort-injection
  tests; the adjacent smaller shape it exposed in `create_sdp()`'s sidecars is
  **#111**.
  **#93 is now fully retired** (2026-08-25, branch
  `fix/2026-08-25-q12-date-render`): [Q12](questions.md) ruled *coerce once at
  render time, per type*, items 3 and 5 were fixed through one new
  `.ms_canonical_character()`, and item 4's stated mechanism was traced and
  found unreachable — closed as a finding with a standing agreement test rather
  than as a fix. Both halves of the item's retire condition are met. The
  `POSIXct` shape item 4's trace exposed is **#115**, deliberately not folded
  in.
- **Superseded rather than fixed:** #75 — sdp-0.3.0 deleted both the dictionary
  `method_iri` slot and the `metadata/methods.csv` registry the item was about.
- **Fixed in a sibling repo:** #81 and #84, by gcdfo PR #83 (unreleased — after
  the 0.0.9 tag); **#92**, by metasalmonpy PR #12 (merged 2026-08-21); **#91**,
  by metasalmonpy PR #20 — S10 chunk D, merged 2026-08-22 — which is the whole
  of that item, since #91 never had an R half.

**One number was doing two jobs, and three citations pointed at the ambiguity.**
Two unrelated defects were both filed as **#91**. The
`validate_salmon_datapackage()` issue-system parity gap keeps **#91** — it is
the one this snapshot's Open list always meant. The canonical-date-key defect
is renumbered **#94**. Anything that says "#91" and means year padding means
**#94**: `knowledge/parity-deviations.md` row 40, the release index in
`knowledge/roadmap.md`, and metasalmonpy's `PARITY.md` row 40. Those three
files have other owners and are **not** corrected by this change. The S10
execplan's citation still correctly means #91, and so does the row that was
**row 35 in this file's own text when this note was written** — the hub register
moved it to **41** on 2026-08-21, in the second collision described above, so
read every "row 35 means #91" as **row 41** and note that metasalmonpy's row 35
is the unrelated `integer`-storage decision. *(Corrected 2026-08-22, in the pass
that closed #91.)*

**Next up:** roadmap **S1** (one validation authority, #48/#49) — the last P1,
and the credibility dependency for the workshop. **S3** (KNB environments) had
its R side implemented 2026-08-22 — unreleased, unmirrored, and with no deposit
yet made in either environment. See `knowledge/roadmap.md` for the full
ordering.

**Forward plan.** Sequencing, dependencies, and release state live in
**`knowledge/roadmap.md`** — the single undated document that orders every stream and
links to its execplan. This file stays the live index of *what is wrong*;
the roadmap decides *what order to fix it in*.

Evidence for items #34–#71 is in
`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md`. The two older
documents that called themselves roadmaps
(`2026-08-10-post-0.2.0-roadmap.md`, `2026-06-26-next-behaviours-roadmap.md`) are
now historical records; the second still holds the Theme A–E design detail.

**How to read this file.** Items #1–#33 came from the 2026-06-24 architecture
review. Items #34+ came from the 2026-08-10 comprehensive review; #72+ were found
during the 0.2.4 work; **#95–#108 came from the 2026-08-21 recon**, which
executed the package's own examples through both validators instead of reading
the code, and carries its evidence inline in each item rather than in a plan.
**#112 came from S10 chunk A's migration differential** (2026-08-22,
metasalmonpy PR #14) — a divergence where the mirror was the internally
consistent side, logged rather than fixed pending a ruling. (#111 was claimed
the same day by the concurrent abort-safe write-path stream for the
`create_sdp()` sidecar shape; the collision was caught pre-merge and each item
keeps the number it committed under.)
**#113 and #114 came from Brett's 2026-08-24 rulings**, not from a defect hunt:
each is work a ruling created an owner for. #113 is the two-sentinel divergence
S10 chunk H registered rather than fixed, now ruled (Q14); #114 is the
`metadata/semantic/**` specification gap Q11 ruled on. Both are filed here
because the ruling needs somewhere to live that an implementer reads — a ruling
recorded only in `questions.md` is an index entry pointing at nothing.
**#115 came out of closing #93 item 4** (2026-08-25): the trace that proved the
item's stated mechanism unreachable found the same *shape* alive under a
different type, in both implementations. It is filed separately rather than
folded in, because #93's retire condition names `Date` and the SSSOM renderer,
and quietly widening a condition an item has already met is how a retired item
comes back without anyone deciding that it should.
*Ordering* is decided in
`knowledge/roadmap.md` and can differ from severity — #54 was a P2 that shipped before the
remaining P1 because it silently lost user data and was cheap. An item marked **fixed**
should name a check that proves it from a clean clone; #9 is the cautionary
example of what happens otherwise. **A number here is a permanent handle**: an
item is renumbered only to break a collision (#94 is the only case), and the
snapshot records where the old citations point.

**Theme A implementation checkpoint (2026-07-28):** A4, A5, A2, A1, and A3
merged to `main` in PR #5 at `f774673`. The evidence pack (A0) passed its final
independent re-review after the harness was hardened to bind every captured
source artifact directly to the recorded Git commit.
Completed behavior includes:

- 30-column assessment rows with retry-rejection and escalation provenance;
- structured LLM and candidate gaps, conflict detection, and GCDFO routing;
- measurement-column bundle review with per-slot fallback and one retry round;
- strict explicit-source allowlists and omitted role-aware defaults;
- conservative method, constraint, native-type, dimension, and redundancy
  validators;
- a cross-consistent replay/live/compare/promote benchmark and exact-model
  three-run release gate.

Evidence/oracle, bundle architecture, retrieval/source-policy, gap/retry, and
ontology/I-ADOPT checkpoints have independently passed. Pkgdown, the complete
test suite, and `R CMD check` passed before the final review. That review found
additional release blockers in returned-source enforcement, retry call bounds,
chat native types, validator context locality, and evidence lineage. The fixes
and focused regressions are implemented. Re-review additionally caught and fixed
overlapping canonical field names leaking method evidence and explicit per-time
mortality rates being treated as dimensionally ambiguous. A subsequent code pass
also caught weak one-word field anchors and compound flow/speed precedence; those
now have conservative implementations and focused tests. A final adversarial
probe additionally caught suffixed identifiers and malformed compound units;
both are now rejected or left unknown with regression coverage. A markup-prefix
probe then caught the same suffix leak behind Markdown/Rmd bullets and table
markers; markup-aware token extraction now covers those forms without excluding
legitimate numbered-list prose. The final ontology matrix also found spaced and
inverse temporal denominators plus embedded compound-unit overmatching; exact
supported-compound matching and per-value powered/chained guards now cover those
forms, including inverse powers without `/` or `per`. The reviewed matrix is now
frozen for 0.1.6; broader unit algebra is not being added to this release. Final
independent review passed 38/38 frozen dimension cases, 55/55 locality cases,
replay/oracles, evidence lineage/attestation, and release documentation. Fresh
local release validation now passes: offline replay, the complete package suite
(14 expected warning assertions), source build, and `R CMD check` (`Status: OK`).
Remote pull-request and post-merge CI passed. The maintainer explicitly deferred
the exact-model live cohort when merging 0.1.6; issue #6 tracks its authentication
diagnosis and three-run completion. Default tests and CI are isolated from LLM
providers, and live benchmark execution now requires an explicit
billable-network acknowledgement.
The follow-up harness refactor reduced the complete default local suite from
about 38 minutes to 3 minutes 47 seconds; the exhaustive offline evidence tier
passes separately in about 1-2 minutes and runs only for relevant paths,
published releases, or manual dispatch.

---

## 0.2.0 P0 remediation (2026-08-10)

The 2026-08-10 comprehensive review
(`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md`) produced 96
adversarially-verified findings. The nine ranked P0 are all fixed on
`fix/p0-remediation` and released as 0.2.0; see `NEWS.md` for user-facing detail.

| # | Item | Where |
|---|---|---|
| P0-1 | `zip (== 3.0.1)` blocked installation against CRAN 3.0.2 | `DESCRIPTION` |
| P0-2 | Remote SDP schema loading dead; produced packages declared a rejected profile URI | `R/schema-helpers.R` |
| P0-3 | `.data$x == x` data-mask tautology applied the wrong table's rules | `R/dictionary-helpers.R`, `R/package-helpers.R` |
| P0-4 | `create_sdp()` wrote packages its own validator rejected | `R/package-helpers.R` |
| P0-5 | `read` -> edit -> `write` silently deleted reviewed sidecars | `R/package-helpers.R` |
| P0-6 | External text evaluated as a cli message template | `R/cli-safety.R` + 15 sites |
| P0-7 | Canonical bytes and identifiers depended on `LC_COLLATE` | `R/sssom.R`, `R/knb-publication.R`, others |
| P0-8 | Cancelling the term-request prompt submitted the issue | `R/term-request-helpers.R` |
| P0-9 | gcdfo validation layer inert (verified, fix deferred to the ontology repo) | `knowledge/plans/2026-08-10-gcdfo-validation-layer-verification.md` |

**Deferred from this pass, by decision:** semantic ranking tiebreakers
(`R/semantics-helpers.R:170-211`) break score ties on character keys, so with
`seed_semantics = TRUE` the top-1 pick — which becomes a written IRI in
`column_dictionary.csv` — is not reproducible across machines. Left out of the
P0 sweep deliberately: radix-ing them moves existing semantic-suggestion test
expectations, which would mix a behavioural change into a hardening pass. **This
is the highest-value remaining collation item; pick it up next.**

**Two things this pass revealed about the review process itself:**

1. A green test suite was not the signal it appeared to be. P0-2, P0-4, and the
   three unexecuted `sdp.rules.yaml` rules were all invisible to 21k lines of
   tests, because the suite pins `sdp_schema_source = "vendored"`, never
   round-trips a package through its own validator, and skips network-gated
   tests silently. One existing test in `test-edge-cases.R` was passing *because
   of* P0-3 — its `codes` fixture used `table_id = "table-1"` against a
   dictionary defaulting to `"table_1"`, and only matched because the filter was
   a no-op.
2. Two "fixed" markers in this document were wrong (#9 and #33). Both had been
   fixed in a way nobody could verify from a clean clone.

## Correctness / UX bugs

### 0. gcdfo `docs-widoco` seeds its own baseline, so a failed build goes green over raw output

**Repo:** `dfo-pacific-science/dfo-salmon-ontology`. **UNBLOCKED** — PR #82 has
merged (`06e4db0`), so this is now the next actionable change in that repo.
**Handed to this hub 2026-08-16** by the session that fixed #82 (Brett reversed
the earlier "keep it there" call).

Two things #82 fixed that this item no longer needs to carry: the `docs-widoco`
recipe now has `set -e` (it previously printed a success mark over a crashing
normalizer), and the CI drift gate's
`:(exclude)docs/webvowl/data/ontology.json` is gone, so the artifact is
enforced rather than silently unchecked. Both were cited in `AGENTS.md` as
motivating examples for the guard-expiry rule; the rule stands, the two
instances are closed.

`docs-widoco` copies the working-tree `docs/webvowl/data/ontology.json` to
`release/tmp/webvowl-baseline.json` as the normalizer's baseline, and *then*
`rsync` overwrites that same path with fresh raw WIDOCO output before the
normalizer runs. Now that the recipe fails loudly (new in #82), a failed
build leaves raw bytes in the tree; re-running adopts those raw bytes as the
baseline, the normalizer finds the new raw output semantically equal to them,
restores them, and the build goes **green over un-normalized output**. That
self-perpetuation is what kept the whole placebo alive. Not a regression from
#82 — it predates it; #82 only makes it reachable more often by failing where
it used to silently continue.

**Fix:** source the baseline from git instead of the working tree.
`scripts/normalize_webvowl_json.py` already implements this as
`load_git_head_text()` and uses it as its fallback when `--baseline` is
absent; the Makefile currently overrides it with the working-tree snapshot,
so the simplest change is to stop passing `--baseline` from `docs-widoco`.
**The "verify first" question is answered** (gcdfo `docs/tech-debt.md`,
2026-08-16 entry, written after this item): the working-tree baseline *was*
deliberate, so repeated local refreshes compare against the previous local run
rather than the last commit. That is the property the fix trades away, and it
is the thing to decide, not to discover.

**Blast radius is smaller than this item first said, and that is what changed.**
Now that PR #82 removed the CI exclusion, the drift check covers
`docs/webvowl/data/ontology.json`, and CI checks out clean, so its baseline is
always the committed file. Raw output pushed from a poisoned *local* baseline
fails CI. The workaround is one command —
`git checkout -- docs/webvowl/data/ontology.json` before retrying a failed docs
build. Severity is local developer friction, not a silent publication defect.

**The test that matters** is not a clean build, and it has a trap. Break the
normalizer deliberately, run `make docs-widoco` so it fails and leaves raw
output in the tree — then **repair the normalizer while leaving that dirty
`ontology.json` in place**, and re-run. The second run must not go green over
the raw bytes. Skipping the repair step makes the second run fail for the
trivial reason that the normalizer is still broken, which proves nothing and
would pass identically against the unfixed self-seeding implementation. A clean
`make ci` twice with `SMN_FLAT_TTL` pointed at a path that does not
exist (that is how the repo's own CI forces the pinned-fetch route rather
than a local sibling checkout), expecting a byte-identical
`ontology.json`; sha256 `4d350546…` on main's pin `a5d4f28`) is necessary but
not sufficient.

**Retire when:** the fix ships — and retire the matching
`docs/tech-debt.md` "Active Technical Debt" entry dated 2026-08-16 in that
repo at the same time.


### 1. `infer_dictionary()` silently drops LLM options when `seed_semantics = FALSE`
- **Status:** confirmed + spot-verified · **Class:** ux-bug
- **Implementation status:** fixed. `infer_dictionary()` now routes through
  `.ms_llm_review_plan()` and warns once before list/data-frame branching when
  LLM semantic options are supplied with `seed_semantics = FALSE`; regression
  coverage lives in `tests/testthat/test-dictionary-helpers.R`.
- **Where:** `R/dictionary-helpers.R:92-100` (gate at `:167`/`:243`) vs `R/package-helpers.R:462-467`.
- `infer_dictionary` defaults to `seed_semantics = FALSE`, computes `llm_requested`
  and validates context (100), but emits **no warning** when LLM options are
  supplied with `seed_semantics = FALSE` — unlike `infer_salmon_datapackage_artifacts`,
  which warns. So `infer_dictionary(df, llm_assess = TRUE)` returns deterministic
  output with no feedback. Same Alice-class surprise the 0.1.4 fix targeted, only
  half-fixed (grep confirms one `"Ignoring LLM semantic options"` string in R/).
- **Fix:** add the warning to `infer_dictionary`, emitted **once at the top of the
  function** (before the list/data.frame branch and the multi-table recursion at
  128-141), via the shared option helper from plan Refactor 2. Add a test; pre-flight
  the suite for `infer_dictionary(... llm_*)` calls lacking `expect_warning`.

### 2. Exploration with skipped reassessment pairs a stale selected-index with a re-sorted candidate set
- **Status:** spot-verified (NEW) · **Class:** correctness-bug
- **Implementation status:** fixed (completed during 2026-06-25 code review).
  Codex's first pass only fixed the *failed-reassessment* branch
  (`R/llm-semantic-helpers.R:1310`); the **no-gain skip branch** (`candidate_gain
  <= 0`, ~`:1305`) still returned the re-sorted `updated_record` with the original
  positional index — reproducing the bug on a narrower path. The code review
  caught this; the skip branch now also returns the original `record`, and a
  dedicated regression test ("no-gain exploration (candidate_gain <= 0) keeps the
  original selected index") covers it alongside the failed-reassessment test.
- **Where:** `R/llm-semantic-helpers.R:1166-1184` (`.ms_llm_explore_record`), with
  `.ms_merge_semantic_target_candidates` (R/semantics-helpers.R) and
  `.ms_semantic_merge_llm_assessments` (R/semantic-suggestions.R:243-268).
- When exploration adds candidates, the merged group is re-sorted by score and
  capped to `max_per_role`, and `.ms_row_order` is reset (1166). If reassessment is
  then skipped — `candidate_gain <= 0`/unchanged keys (1177) or the reassess call
  returns `NA` decision (1182) — the function returns the **re-ordered** record
  paired with the **original** assessment, whose `llm_selected_candidate_index` was
  validated against the *old* ordering. Downstream `llm_selected` is recomputed
  against the new order, so the chosen IRI can be mis-attributed to a different row
  or lost entirely (notably when the selected candidate sat at rank 4-5 with default
  `top_n = 5` but `max_per_role = 3` caps it out).
- **Impact:** an accepted ontology match silently flagged on the wrong candidate or
  dropped, after a failed/no-gain exploration pass. Narrow reach (exploration must
  fire and reassessment be skipped).
- **Fix:** key `llm_selected` on the selected candidate's stable `source::iri`
  rather than a positional index; or on skip, return the original (pre-merge) record
  with the original assessment so index and ordering stay aligned.

### 3. Duplicated, divergent HTTP chat request builders
- **Status:** confirmed · **Class:** correctness-bug (drift)
- **Implementation status:** fixed 2026-09-23 for the request builder (hub item
  B-3; see below). The request body is still divergent, and that is hub item
  B-128. Until then this read *open/deferred*: R4 intentionally deepened the
  response adapter while preserving the two current response shapes, and
  converging `.ms_llm_chat_json_request()` and `.ms_chat_http_request()` was held
  back as a separate refactor "because it would change the adapter shape
  decision" — which the fix shows it does not.
- **Where:** `.ms_llm_chat_json_request` (R/llm-semantic-helpers.R:1301-1330) vs
  `.ms_chat_http_request` (R/chat-decomposition.R:435-472).
- Two near-identical httr2 `/chat/completions` builders with **divergent** behavior:
  the semantic one applies `.ms_llm_build_chat_request_body` (temperature /
  reasoning-effort / GPT-5 omit-temperature) and returns a bare list; the chat one
  hardcodes temperature and returns `list(content, data, raw)`. OpenRouter headers
  are duplicated. This divergence is *why* the review adapter needs a two-shape
  normalizer.
- **Fix:** extract a shared chat request builder. NOTE: doing so is **mutually
  exclusive** with keeping the adapter's dual-shape normalizer — track as its own
  refactor, not inside plan R4 (see plan Missing/Future #2).

**FIXED 2026-09-23** (branch `agent/B-3/a-b14a5733e191f2cc`). One builder,
`.ms_llm_chat_request()` in `R/llm-semantic-helpers.R`, now constructs the
chat-completions request for both default request functions, and
`.ms_llm_chat_completion()` beside it sends the request and hands back the
extracted message text with the decoded body. `.ms_llm_chat_json_request()` and
`.ms_chat_http_request()` keep their signatures and their return shapes and do
only what is theirs: supply a body, and parse the reply. **The wire request is
unchanged on every provider, and that is measured rather than asserted:**
`tests/testthat/test-llm-chat-request.R` captures both paths' requests through
httr2's mocked responses for `openai`, `openrouter`, `openai_compatible` and
`chapi`, compares URL, method, revealed headers and curl options, and passed on
the code before this change as well as after it. A guard in the same file walks
the namespace and fails if any function but `.ms_llm_chat_request()` holds the
endpoint path — RED before the change, when it found `.ms_chat_http_request`
and `.ms_llm_chat_json_request`, GREEN after.

**Two sentences in this entry were wrong, and the fix is the evidence.** *"This
divergence is why the review adapter needs a two-shape normalizer"* and *"doing
so is mutually exclusive with keeping the adapter's dual-shape normalizer"* both
assumed that converging the request builders meant converging on one *response*
shape. It does not: a request and the shape its reply is returned in are
separable, the shared builder hands back unparsed text, and each caller parses it
its own way. The normalizer (`.ms_llm_review_response_data()`) stays, and not by
default. It is needed because `.ms_chat()` wraps whatever a `chat_request_fn`
returns — a string, a wrapped list or a bare one — into `list(content, data,
...)` before the review adapter sees it, while the semantic path hands the
adapter whatever its request function returned. Removing the wrapped branch would
mean changing what `.ms_chat()` returns, which is the session-engine question
hub item B-31 carries, not a request-builder one.

**What this does not fix, named rather than absorbed.** The request *bodies*
still differ: chat decomposition sends a fixed `temperature = 0.2` and never
consults `.ms_llm_build_chat_request_body()`, so on the chat path an `openai`
GPT-5 model still receives a temperature, and a `reasoning_effort` configured
through `METASALMON_LLM_REASONING_EFFORT` still never reaches the provider. That
is hub item B-128. And `scripts/theme-a-benchmark.R` builds a third request of
its own, with its own user agent and `X-Title` and a need for the provider's
model and response id; it is outside the package namespace and outside this
item's condition, and the B-3 workpad records it rather than converging it here.
It is filed as `B-226`.

### 4. `create_sdp(include_edh_xml = TRUE)` writes EDH XML bypassing the unreviewed-rebuild guard
- **Status:** finder-verified (NEW; likely intended) · **Class:** ux-bug
- **Implementation status:** fixed (2026-06-26, roadmap B1). `create_sdp()` still
  writes create-time EDH XML, but now reuses `.ms_collect_edh_review_state_issues()`
  and emits a "DRAFT EDH" warning (pointing to `write_edh_xml_from_sdp()`) when
  `REVIEW:`/`MISSING` markers remain. Decision: draft marker, not a hard guard
  (create-time output is inherently review-ready). Test in `test-package-helpers.R`.
- **Where:** `R/package-helpers.R:951-960` vs `R/edh-xml-export.R:1176-1200, 1270`
  (`.ms_abort_unreviewed_edh_rebuild`).
- `write_edh_xml_from_sdp` refuses to build when `REVIEW:` IRIs or `MISSING`
  placeholders remain. `create_sdp`'s inline `include_edh_xml` path calls
  `edh_build_hnap_xml` directly on `artifacts$dataset_meta` with **no** such guard,
  at a stage where `dataset_meta` routinely still has `MISSING METADATA` placeholders.
  So first-write XML can be emitted from unreviewed metadata while a later rebuild of
  the same package is refused.
- **Fix:** document that create_sdp-time EDH XML is a draft, or route it through a
  shared builder that stamps/blocks when placeholders/REVIEW markers are present.

### 5. `chunk_id` / source-label collisions for context files sharing a basename
- **Status:** confirmed · **Class:** architectural-smell
- **Implementation status:** fixed (2026-06-26, roadmap D2).
  `.ms_unique_context_sources()` disambiguates colliding basenames (parent dir, then
  a numeric suffix) inside `.ms_collect_context_chunks()`; unique labels are left
  untouched so the observable `llm_context_sources` contract is preserved. Test in
  `test-llm-semantic-helpers.R`.
- **Where:** `R/llm-semantic-helpers.R:530, 549-551, 619`; consumed at
  `R/llm-review-adapter.R:112`.
- `source = basename(normalizePath(path))` and `chunk_id = paste0(source, "#", i)`.
  Two files with the same basename in different dirs collide, and the user-visible
  `llm_context_sources` column (`unique(source)`) merges them.
- **Fix:** disambiguate colliding basenames; relevant because the plan promises to
  "preserve source reporting exactly."

### 6. Encoding mismatch can corrupt non-UTF-8 context files
- **Status:** confirmed · **Class:** architectural-smell
- **Implementation status:** fixed (2026-06-26, roadmap D1). `.ms_read_text_utf8()`
  reads the main plain-text/CSV path as UTF-8, detects invalid UTF-8 via
  `validUTF8()`, and falls back to Windows-1252/Latin-1 decoding. Test in
  `test-llm-semantic-helpers.R`. (The `.Rmd`/`.qmd`/HTML readers still assume UTF-8
  — they are normally UTF-8 authored.)
- **Where:** `R/llm-semantic-helpers.R:376, 518, 521`. `readLines(..., encoding = "UTF-8")`
  then `enc2utf8` for non-UTF-8 inputs (e.g. Latin-1 CSVs) corrupts tokens and
  degrades scoring. **Fix:** detect/allow encoding in one place.

### 7. Provider truncation reported as a generic null-response abort
- **Status:** confirmed · **Class:** ux-bug
- **Implementation status:** fixed. The review adapter now includes a sanitized
  content snippet when wrapped chat content is malformed and parsed `data` is not
  available; tests also assert parsed `data` wins over malformed `content`.
- **Where:** `R/llm-review-adapter.R:8-16`. When `data` is NULL and `content` is
  non-JSON (truncated/streamed), `fromJSON` fails in a `tryCatch`→NULL and the
  function aborts with a generic message, discarding the raw content. **Fix:**
  surface a content snippet; assert in malformed-response tests for both consumers.

### 8. `semantic_code_scope = "factor"` semi-join omits `dataset_id`
- **Status:** finder-verified (NEW; latent) · **Class:** correctness-bug (latent)
- **Implementation status:** fixed (2026-06-26, roadmap D3).
  `.ms_factor_code_keys()` / `.ms_select_semantic_seed_codes()` now thread
  `dataset_id` and join on `c("dataset_id","table_id","column_name")` when present
  (no behavior change on the single-dataset path). Test in `test-package-helpers.R`.
- **Where:** `R/package-helpers.R:2554` (`.ms_select_semantic_seed_codes` semi-join by
  `c("table_id","column_name")`); `.ms_factor_code_keys` (2200-2219).
- Safe today (single uniform `dataset_id` per run), but if `seed_codes` ever span
  multiple datasets with colliding `table_id`/`column_name`, factor-scope selection
  cross-matches across datasets. **Fix:** include `dataset_id` in the key when present.

### 9. `CLAUDE.md` / `AGENTS.md` circular self-reference
- **Status:** spot-verified · **Class:** ux-bug
- **Implementation status:** fixed 2026-06-26 in a *working copy only*; genuinely
  fixed 2026-08-10. The 2026-06-26 pass wrote real guidance into `AGENTS.md`, but
  `.gitignore` listed `AGENTS.md` and `CLAUDE.md`, so neither file was ever
  committed and the shipped repo still carried no contributor guidance — the exact
  symptom this item describes. The ignore entries are removed as of 0.2.0 and both
  files are tracked; both remain in `.Rbuildignore`, so the built package is
  unaffected, and the generated `docs/AGENTS.html`/`docs/CLAUDE.html` stay ignored.
  **Lesson for this document:** a "fixed" marker that nobody can verify from a
  clean clone is worse than an open item. Prefer claims a CI check can assert
  (here: `git ls-files AGENTS.md` is non-empty).
- Both files contain only `@AGENTS.md`; `AGENTS.md` references itself → no agent
  guidance ships, and the include is circular. **Fix:** seed real `AGENTS.md` from
  `knowledge/orientation.md` (LLM opt-in contract, attribute/IRI-prefix contracts, commands).

---

## LLM-review robustness (new finder bugs)

These are batch/exploration robustness gaps. Output correctness is preserved
(fallbacks exist) but behavior is poor. **Status: finder-verified, unverified by the
adversarial pass** — re-confirm before fixing.

### 10. Batch system prompt omits `reject_shortlist` from allowed decisions
- **Implementation status:** fixed. Generic, decomposition, and batch prompts now
  list `reject_shortlist` consistently with the validator.
- `R/llm-semantic-helpers.R:891` lists only `accept, review, retry_search,
  request_new_term`, but the validator (`:1338`) also accepts `reject_shortlist`.
  In batched review the model is never told it may reject → behavior diverges from
  the single-target path. **Fix:** add `reject_shortlist` to the batch prompt.

### 11. One malformed batch item aborts and discards all valid assessments
- **Implementation status:** fixed. Batch validation now catches malformed items
  per target key, preserves valid sibling rows, and falls back only affected keys
  to per-target review.
- `R/llm-semantic-helpers.R:1483-1500` calls `.ms_validate_llm_assessment` per item,
  which **aborts** (not warns) on a single bad confidence/decision; the abort voids
  the whole batch and forces a full per-target re-run (1520-1530), doubling requests.
  **Fix:** `tryCatch` per item, treat a bad item as a missing key so only it falls back.

### 12. Duplicate `target_key` in a batch response silently overwrites
- **Implementation status:** fixed. Duplicate target keys are detected and the
  affected key is routed to fallback review instead of silently overwriting the
  first assessment.
- `R/llm-semantic-helpers.R:1483-1490` writes `rows[[key]] <- ...` without checking
  for an existing key; a model echoing a duplicate key silently drops the first.
  **Fix:** detect already-assigned keys; warn/fall back for the affected key.

### 13. `retry_search` can re-issue the original failing query
- **Implementation status:** fixed on `feature/theme-a-semantic-review`.
  Case/whitespace-normalized exact duplicates preserve `retry_search` and the
  original query, record `duplicate_original_query`, and skip query generation,
  retrieval, and reassessment for that slot. Identifier-like duplicates are
  classified before identifier fallback; near-duplicates remain eligible.
- `R/llm-semantic-helpers.R:1089-1098, 1129-1138`: if the model's `retry_query`
  equals the original, validation drops it and the code silently falls through to a
  generic exploration request — the explicit `retry_query` has no effect and an extra
  round-trip is spent. **Fix:** record the rejection; consider honoring near-duplicates.

### 33. Canonical project and runtime URLs point to the former organization
- **Status:** spot-verified · **Class:** reliability/ux-bug
- **Implementation status:** fixed (2026-07-21). Package metadata, install and
  help links, update checks, OpenRouter attribution, tests, and source
  documentation now use `salmon-data-mobilization/metasalmon`. Runtime SDP
  schema fetches use the verified raw endpoint in
  `salmon-data-mobilization/smn-data-pkg`; focused tests and a live remote-schema
  smoke load passed. The full suite passed 1,356 tests, and
  `R CMD check metasalmon_0.1.5.9000.tar.gz` completed with `Status: OK`.
- **Where:** `DESCRIPTION`, `_pkgdown.yml`, `R/version-check.R`,
  `R/schema-helpers.R`, the two OpenRouter request paths, README/vignettes, and
  generated reference/site output.
- The package had moved to `salmon-data-mobilization`, but public install/help
  URLs and the default update check still targeted the independently existing
  `dfo-pacific-science/metasalmon` repository. The remote schema loader likewise
  fetched from the former `smn-data-pkg` repository.
- **Follow-up (2026-08-04):** upstream PRs
  `salmon-data-mobilization/smn-data-pkg#2` and `#3` added the observation/method
  extension and moved the profile, rules, and resource-schema identifiers to the
  active `salmon-data-mobilization.github.io/smn-data-pkg` Pages site. Pages and
  every published artifact were verified byte-for-byte. metasalmon now vendors
  that exact bundle while still keeping contract identifiers distinct from the
  configurable raw-GitHub retrieval source.
- **Compatibility decision (SUPERSEDED 2026-08-10):** the original decision was
  "do not rewrite the SDP 0.2 profile/resource-schema identifiers, because
  upstream still defines the former GitHub Pages URI as the contract value."
  That premise is no longer true — upstream `smn-data-pkg` migrated every `$id`,
  `properties.profile.const`, and `rules.profile` to
  `salmon-data-mobilization.github.io`. Because `.ms_validate_sdp_schema()`
  asserted equality against the hardcoded legacy constant, `source = "remote"`
  aborted outright and the default `"auto"` silently fell back to the stale
  vendored bundle, so every `datapackage.json` metasalmon wrote declared a
  profile URI the live upstream profile's `const` rejects. Invisible to the
  suite because `helper-validation.R` pins `sdp_schema_source = "vendored"` and
  nothing exercised a successful remote fetch.
- **Replacement decision:** identity is **derived from the loaded bundle**, and
  validation checks only internal self-consistency. The vendored files are
  re-vendored from upstream rather than hand-edited. This is what makes an
  upstream identifier change followable. Fixed on `fix/p0-remediation`; the
  gap is closed by a live remote-fetch test.

---

## Architectural smells (the duplication driving the refactors)

Correctness-neutral today; drift risks. Cross-referenced to plan refactors R1–R5.

### 14. Triplicated 11-arg `llm_*` forwarding tail  → R2
- **Status:** confirmed (count corrected). The conditional 11-arg `llm_*` block is
  verbatim at **three** sites: `R/dictionary-helpers.R:180-193`, `:256-269`, and
  `R/package-helpers.R:551-564`. **Correction:** the earlier "quadruple duplication"
  framing was wrong — `create_sdp:831-855` is an *unconditional full ~21-arg
  pass-through* of the whole artifact surface, **not** a copy of the 11-arg LLM tail.
- **Implementation status:** fixed. The conditional LLM tail now lives in
  `.ms_llm_review_plan()`, while caller-specific base `suggest_args` remain owned
  by each public entry point.

### 15. `llm_requested` 8-clause predicate duplicated  → R2
- **Status:** confirmed. Byte-identical at `R/dictionary-helpers.R:92-99` and
  `R/package-helpers.R:452-459`.
- **Implementation status:** fixed. The predicate is centralized in
  `.ms_llm_review_requested()` and consumed through `.ms_llm_review_plan()`.

### 16. Divergent column-target builders  → R3
- **Status:** confirmed (re-characterized). `.ms_semantic_column_term_target_from_dictionary`
  (R/semantic-suggestions.R:147-185) and the inline block (R/semantics-helpers.R:966-984)
  are **divergent, not duplicates**: the inline block expands all six I-ADOPT roles
  and sets `target_sdp_field = col_name`; the standalone hardcodes a single
  variable/`term_iri` row and computes `target_query_basis/context` the inline block
  leaves NA. The standalone is currently only a **fallback** inside
  `.ms_semantic_target_from_candidate_rows` (197-201) when retrieval is empty.
  **Fix:** reconcile deliberately — do not blindly "collapse."
- **Implementation status:** done-for-plan. Full semantic target discovery moved
  into `.ms_semantic_discover_targets()` with direct tests for all SDP scopes.
  The narrow candidate-row fallback remains intentionally separate and documented
  rather than collapsed into the six-role discovery path.

### 17. Divergent `infer_dictionary` attribute schemes  → R5
- **Status:** confirmed. Multi-table attaches `inferred_*` unconditionally (196-199,
  tested at test-dictionary-helpers.R:308-311); single-table attaches `seed_*` only
  when args non-NULL (272-280). Disjoint sets. Both are contract.
- **Implementation status:** done-for-plan. R5 preserved both public attribute
  schemes and added tests pinning the single-table `seed_*` contract and absence
  of multi-table `inferred_*` attributes.

### 18. `include_dwc` inconsistency in `suggest_semantics` arg assembly  → R2
- **Status:** confirmed. `R/package-helpers.R:546` sets `include_dwc = FALSE`; both
  dictionary base lists omit it (rely on default). Centralizing must **preserve
  per-caller behavior**, not unify (it would be a behavior change).
- **Implementation status:** fixed. `.ms_llm_review_plan()` centralizes only the
  conditional LLM tail; caller-specific base arguments, including artifact-path
  `include_dwc = FALSE`, remain local.

### 19. Implicit/positional 19-col target-row contract  → R3
- **Status:** confirmed. Builders hand-write column lists instead of constructing from
  `.ms_semantic_target_cols()`; retrieval copies via `intersect(...)` so an omitted
  column drops silently (R/semantics-helpers.R:106-109).
- **Implementation status:** done-for-plan. The target row column order is now
  frozen by tests, and `.ms_semantic_discover_targets()` returns normalized rows
  across column/code/table/dataset scopes. This reduces silent-drift risk; it does
  not remove every positional read in downstream consumers.

### 20. Thin pass-through wrappers add a file-hop  → R4
- **Status:** confirmed (nuance). `.ms_empty_llm_assessment` is pass-through, but
  `.ms_llm_success_assessment` (R/llm-semantic-helpers.R:1415-1423) **unpacks the
  record struct** — inlining must move record-unpacking or keep a positional adapter
  signature.
- **Implementation status:** fixed. The thin semantic wrappers were removed;
  orchestration now calls adapter row builders directly while record unpacking
  stays outside the adapter.

### 21. `table_meta`/`dataset_meta` targets emit extra columns  → R3
- **Status:** confirmed. Table targets add `target_query_basis/context` (1063-1064);
  column/code/dataset omit them (NA-backfilled at 1109). Preserve the backfill.
- **Implementation status:** done-for-plan. R3 preserved the backfilled canonical
  target-column shape and added target-discovery tests covering table and dataset
  target rows.

### 22. Merge helper drops a `.ms_bundle_key` it never created  → R3/R4
- **Status:** confirmed. `.ms_semantic_merge_llm_assessments` (R/semantic-suggestions.R:251-267)
  drops `.ms_bundle_key` via `any_of` though it never creates it — a copy-from-the-inline-pipeline smell.
- **Implementation status:** open. The harmless defensive drop remains; removing
  it was not required for the R3/R4 behavioral work.

### 23. Multi-table recursion forwards the un-widened shortlist  → R2/R5
- **Historical observation:** the child call forwarded the original
  `semantic_max_per_role` rather than the effective widened shortlist. The old
  report called that computed value `semantic_seed_max_per_role`, an argument
  that did not exist. Children force `seed_semantics = FALSE`, so the discrepancy
  was latent and did not change output.
- **Landing evidence, 2026-10-02 UTC:** [PR228](https://github.com/salmon-data-mobilization/metasalmon/pull/228)
  merged as `dc11b0f6`, forwarding `llm_review$semantic_max_per_role` at
  `R/dictionary-helpers.R:154`. The temporary child spy reproduced the original
  cap difference; the durable test pins one top-level seeding pass. Child
  seeding remains disabled, and no Python behavior port is owed.

### 24. Decomposition mode disables batching for the whole group
- **Status:** by-design (perf note). `any(record$decomposition_mode)` at
  `R/llm-semantic-helpers.R:1503` forces per-target review. Correct; a quiet perf
  cliff worth a debug log.
- **Implementation status:** open/by-design. No debug log was added in this
  branch.

---

## Reclassified as by-design (not bugs)

- **Positional `[[1]]` row access throughout discovery closures** (R/semantics-helpers.R:425-942)
  — intended single-row tibble contract; refactor-sensitive but not a defect.
- **Normalizer "masks" shape drift between discovery blocks** (R/semantics-helpers.R:1109)
  — the NA backfill is the intended mechanism; the inconsistent per-builder column
  sets (#21) are the smell, not the backfill.

---

## Test / infra improvements (evidence-cited; unverified by the adversarial pass)

### 25. White-box parse-once test couples to internal helper names slated for relocation
- **Implementation status:** fixed for current refactor. The parse-once invariant
  now flows through an explicit `context_chunk_pool`, and tests were updated to
  exercise that pool rather than relying on implicit reparsing.
- `tests/testthat/test-llm-semantic-helpers.R:1100-1136` mocks
  `.ms_context_text_from_file` and `.ms_chunk_context_text` by name. Plan R1's
  wrapper-deletion step breaks this unless the symbols survive or the test is
  rewritten through the new seam first.

### 26. Network-gated tests weaken the validation ladder
- **Implementation status:** partially addressed. Release validation now includes
  the full test suite and a standard `R CMD check` with all declared suggested R
  packages installed; the 0.1.5 check finished with `Status: OK`. The
  network-gated tests themselves were not rewritten, so a green offline run still
  does not prove the live services are reachable.
- `tests/testthat/test-validation-helpers.R:80-96` (`fetch_salmon_ontology`, live HEAD
  to w3id.org) and GitHub helpers skip silently offline. Lean R3/R5 gating on
  `test-package-helpers.R` and `test-dictionary-helpers.R`; assert skip-count doesn't
  rise across refactors.

### 27. Massive dictionary-fixture duplication (~30 copies)
- **Implementation status:** fixed for current refactor. Added shared fixtures in
  `tests/testthat/helper-dictionary.R` and migrated ordinary repeated dictionary
  fixtures before R3/R5 changes.
- The canonical dict tibble is copy-pasted across test files. R3/R5 change row/column
  shape, so consolidate into `helper-dictionary.R` **before** those refactors.

### 28. `semantic-suggestions` module under-tested
- **Implementation status:** fixed for current refactor. `test-semantic-suggestions.R`
  now covers semantic target row contracts, target discovery, LLM assessment row
  contracts, and review-adapter robustness cases.
- `tests/testthat/test-semantic-suggestions.R` has only 2 `test_that` blocks despite
  being the destination for R3's target rows and a consumer in R4.

### 32. Display-only vignettes are tangled and executed by `R CMD check`
- **Status:** confirmed · **Class:** test-infra bug
- **Implementation status:** fixed (2026-07-21, roadmap E5). Every display-only
  chunk in the six affected vignettes now declares `purl = FALSE` in its chunk
  header. A focused `knitr::purl()` validation found zero executable lines, and
  `R CMD check metasalmon_0.1.5.tar.gz` completed with `Status: OK` while pkgdown
  continued to render the examples.
- A global runtime `knitr::opts_chunk$set(eval = FALSE, purl = FALSE)` is
  insufficient because the check's tangle phase does not execute the setup chunk.
  Without per-chunk metadata it tried to run credential, network, and local-file
  examples that were intended only for display.
- **Guarded from 2026-09-24** by `tests/testthat/test-vignette-purl-guard.R`
  (hub item B-164), which makes the focused `knitr::purl()` validation above
  permanent: a vignette that turns `eval` or `purl` off through
  `opts_chunk$set()` must tangle to no live code. Until then nothing checked
  the rule, and two vignettes written after this fix broke it; see `B-164`
  below.

---

## Larger opportunities (future refactors, not the current plan)

### 29. `package-helpers.R` is a 3786-line god-file
- **Implementation status:** partially addressed. R5 created
  `R/artifact-inference.R` and moved package artifact inference context there.
  `package-helpers.R` remains large and still owns writing, reading, validation,
  `create_sdp()`, and EDH post-processing.
- Mixes `write_salmon_datapackage` (53), `infer_salmon_datapackage_artifacts` (427),
  `create_sdp` (712), `read_salmon_datapackage` (1008), `validate_salmon_datapackage`
  (1292), and a composite-hint cluster (1955-2490). **Recommendation:** land plan R5's
  orchestration extraction in a *new* file (e.g. `R/artifact-inference.R`) to capture
  the Locality win instead of deepening inside the god-file.
- The headline figure said "~2975" until 2026-08-21, when the file was **3786
  lines** (`wc -l`, on `main` and on this branch — the two agree). It has grown
  ~27% since the item was written while the item still described the smaller
  file. The figure is a moving target by construction: **recount it before
  citing it**, and treat any line count in this bundle the same way. `AGENTS.md`
  carries the same number rounded ("~3.8k"), so the two now agree.

### 30. `infer_*_from_resources` defined in `dictionary-helpers.R` but core to the package path
- **Implementation status:** partially addressed/open. The package path now uses
  the new artifact-inference helper for orchestration, but the exported/resource
  inference helpers themselves still live in `dictionary-helpers.R`.
- Defined at `R/dictionary-helpers.R:442-629`, consumed by
  `infer_salmon_datapackage_artifacts` (package-helpers.R:508-525). Misplaced
  ownership — part of R5's case.

### 31. Chat session-engine / request-builder convergence (i-adopt roadmap)
- **Implementation status:** open/deferred. R4 hardened the shared response
  validation seam only; request-builder/session-engine convergence remains a
  separate roadmap item.
- `chat-decomposition.R` (~1346 lines) duplicates request/provider logic with the
  semantic path (#3). The i-adopt roadmap wants decomposition to be one mode in a
  shared curation engine; converging the request builders is the request-side half of
  that (R4 only unifies the response-validation seam).

---

## 2026-08-10 comprehensive review (items #34+)

Findings from the 2026-08-10 multi-agent review (145 raw findings, 96 surviving
refute-by-default adversarial verification). Full evidence and failure scenarios
are in `knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md`; this
section is the live index. Priority tags refer to
`knowledge/plans/2026-08-10-post-0.2.0-roadmap.md`.

### Fixed in 0.2.0

**#34 `zip (== 3.0.1)` blocked installation.** CRAN ships 3.0.2, so the exact pin
could not be satisfied. **The first fix was incomplete and CI caught it:**
relaxing `DESCRIPTION` to `>=` left the runtime guard
`.ms_knb_require_zip_version()` as an equally exact check, so the package
installed and then aborted on every KNB publication path — 10 test failures on a
runner with zip 3.0.2, invisible locally because the dev machine had 3.0.1.
Fixed properly: the guard is a reviewed-version allowlist
(`.ms_knb_reviewed_zip_versions`), and 3.0.1/3.0.2 were byte-compared for
metasalmon's exact `zip::zip()` call across nested paths, non-ASCII filenames, an
empty file, incompressible and highly compressible content — identical archives.
*Proof from a clean clone:* `test-knb-sdp-archive.R` asserts DESCRIPTION carries
`>=` not `==`, that its floor is a version the guard accepts, and — the check
that would have caught this — that **the installed zip version is one the guard
accepts**, which runs against whatever CI installs.
*Lesson:* a dependency relaxation must be checked against the version the
relaxation admits, not the one the developer happens to have.

**#35 Remote SDP schema loading was dead; produced packages declared a rejected
profile URI.** `.ms_validate_sdp_schema()` asserted equality against a hardcoded
legacy `$id` after upstream migrated. Fixed: identity is derived from the loaded
bundle; validation checks only internal self-consistency. *Proof:* a live
remote-fetch test, plus a bundle-identity test using a fabricated URI. Supersedes
the compatibility decision in #33.

**#36 `.data$x == x` data-mask tautologies.** Three sites; a multi-table
dictionary was applied in full and other datasets' columns leaked into
`datapackage.json`. Fixed with `.env$` pinning. *Proof:* multi-table and
multi-dataset regression tests. One pre-existing test was passing *because of*
this bug and its fixture was corrected.

**#37 `create_sdp()` wrote packages its own validator rejected.** readr re-guessed
character code values (`"0.10"` -> `0.1`, `100000` -> `"1e+05"`). Fixed:
dictionary-driven `col_types` plus a type-aware code comparison. Also fixed
`infer_value_type()` collapsing `POSIXt` to `date`.

**#38 `read` -> edit -> `write` silently deleted reviewed sidecars.** Fixed:
`.ms_package_managed_paths()` limits deletion to writer-owned files; opt-in
`prune = TRUE` restores the old behaviour.

**#39 External text was evaluated as a cli message template.** A provider error
containing braces could print an API key; an unbalanced brace replaced the
message with a parse error. Fixed: `R/cli-safety.R` + 15 sites + boundary
redaction. *Proof:* `test-cli-safety-guard.R`, an AST walk with a self-test.

**#40 Canonical bytes and identifiers depended on `LC_COLLATE`.** ~20 sites
including the resource-map PID and SSSOM canonical bytes. Fixed with explicit C
collation and `dplyr (>= 1.1.0)`. *Proof:* golden-value tests plus
`test-collation-guard.R`. See #43 for the one deliberate exclusion.

**#41 Cancelling a term-request prompt submitted the issue.** `askYesNo()` returns
`NA` on cancel and the guard tested `isFALSE()`. Two sibling bugs in the same
function: `menu()` returning `0` aborted the loop, and the candidate lines passed
cli markup to `glue::glue()`, which fails to parse on every input — so interactive
routing had never worked. All three fixed.

**#42 Repo hygiene: `tmp/` and a dead `.Rbuildignore` regex.** `^\.tmp$` never
matched anything, and the 1.5 MB `tmp/` directory was excluded by neither ignore
file. Fixed: `^tmp(/|$)` in `.Rbuildignore`, `tmp/` in `.gitignore`.

### Fixed during PR #11 review (defects in the 0.2.0 fixes themselves)

Fourteen rounds of automated review on PR #11 found real defects in code written
*for* this release — none in pre-existing code. Recorded because the failure
modes are systematic, not incidental, and the same shapes will recur.

**#64 Type conversion took four rounds of symptom patching before the
structural fix.** Each round fixed the case in front of it (scientific notation,
then precision, then whole-number checks, then datetime sub-second) while
leaving the next one. The fix that held changed the *approach*: read every
column as text, convert in memory, and verify the result against the original
token rather than against another parse. **Lesson:** when a fix needs a third
special case, the design is wrong, not incomplete.

**#65 The cli guard's own allowlist hid a live credential leak.** Allowlisting
`.ms_sdp_decomposition_abort()` as a "wrapper that forwards a caller template"
meant its callers were never examined — and one built its message from
user-supplied column names, so a column named `{Sys.getenv("OPENAI_API_KEY")}`
had its value interpolated into an error. Treating the wrappers as cli message
functions surfaced two further unescaped sites. **Lesson:** an allowlist entry
is an assertion about every call site, and a guard's exemptions deserve the same
scrutiny as the code it guards.

**#66 A fix applied to `metadata/` but not to the root-level shadows.** The
managed-path inventory covered both; the pre-read containment check added two
commits later covered only `metadata/`, so a symlinked root `tables.csv` was
parsed before the guard ran. **#67 The same containment check never inspected
the package root itself** — it walked components *below* `path`, so a symlinked
root left every child looking contained and `prune = TRUE` would have emptied
the link's target.

**#68 Blank, then padded, schema identifiers.** `sdp:version` gained a
well-formedness check; `sdp:rules` three lines away did not. Adding it used
`nzchar()` where the neighbours used `nzchar(trimws())`, so an all-whitespace
bundle agreed with itself and passed. Fixing *that* still compared and stored the
raw value, so consistent padding reached `datapackage.json`. Settled by
normalising at the boundary. **Lesson (shared with #66/#67):** the recurring
shape is fixing one instance and missing its neighbour. After any fix, ask what
else is in the same list, the same file, or the same call path.

**#69 A safeguard tested only against inputs its author imagined.** The
hard-link fix was placed in the caller; a reproduction calling the writer
directly still truncated. **#70 A platform-dependent float quirk was asserted as
universal** — a macOS `readr::parse_double()` result that Linux disagreed with,
caught by CI. Replaced with a fixed exponent band rather than a
platform-conditional assertion.

**#71 An exported row order was locale-dependent through a numeric sort.**
`detect_semantic_term_gaps()` ordered by `placement_confidence` alone; `order()`
is stable, so ties kept the order of `split()`'s factor levels — which come from
a locale-collated sort. The reported finding was only the adjacent character
tie-breaker. **Lesson:** a numeric sort key does not make an ordering
locale-safe; only a *total* order does.

### Fixed in 0.2.4

**#72 `ms_setup_github()` defaulted to a private dataset repo in the old org.**
Found while explaining a CI skip, not by the sweep that should have caught it.
`repo` is now optional: supply it to verify access, omit it to set up the PAT
alone. The test fixtures point at metasalmon's own **public** repository, so the
GitHub read helpers are now exercised everywhere including CI instead of
skipping on a 404 — turning two long-standing CI skips into real coverage.

Worth noting for future sweeps: this is the same class as #62 (a hardcoded
contract value in general-purpose API) and it survived the 0.2.0 pass because
that pass searched for hardcoded *schema* URIs specifically rather than for the
pattern.

#### More fixed in 0.2.4

**#54 The canonical CSV round trip destroyed literal `"NA"` code values.**
Reproduced, and worse than the finding stated: the **written bytes were
identical** for a literal `"NA"` and a missing value, so the loss happened at
write time and no reader could have recovered it. readr's own defaults disagree
— it writes `NA` and reads `c("", "NA")`. Both sides now use a single token,
`""`, defined in one place (`.ms_csv_na_token()`) because the contract is only
sound if the two sides agree and they live in different files.

Three EML tests changed with it, and the direction is worth recording: the
fixture declared `missingValueCode = "NA"`, which described the old bytes. With
one token there is no non-empty missing token left to declare, so EML now
represents absence directly instead of through a code that collided with real
data — and the "undeclared non-empty missing token" guard became unreachable
through the canonical writer. It is retained and now asserted as an invariant
rather than as a failure.

Note the `""`-vs-`NA` ambiguity is **not** new: the old reader mapped an empty
field to missing too, so an empty string never survived either. This change does
not narrow that.

#### Also fixed in 0.2.4

**Five DataONE adapter tests had never executed anywhere.** Not a numbered
backlog item — it came out of the roadmap's own process note about silent
skips, and it is recorded here because of what it demonstrates.
`R-CMD-check.yaml` installed only `devtools` and `rcmdcheck`, so `{dataone}` and
`{datapack}` were absent in CI as well as on development machines, and five
tests covering the boundary that talks to the repository during live publication
skipped silently on every run. They pass — but that was unknown, and a
regression there would have been invisible.

CI installs them now, and `test-ci-optional-deps.R` fails the build when an
optional package the suite needs is absent *in CI*, while still skipping
locally, where a missing optional package is an environment fact rather than a
workflow regression. A check-workflow run should report exactly four skips: the
Theme A integrity tests, which run in `theme-a-integrity.yaml`.

### Fixed in 0.2.3

**#47 `publish_sdp_to_knb()` could not re-plan after any edit.** Reproduced
end-to-end, and it was **three** gates rather than one: the SDP archive writer,
the plan-mismatch check, and the resource-map ownership check each treated an
existing artifact as a published artifact. Clearing the first only moved the
failure to the second. The original finding's "no override" was accurate for the
entry point even though the individual writers have `overwrite` — the parameter
was simply not reachable from `publish_sdp_to_knb()`.

Fixed by one principle rather than three patches: an artifact left by an
**unpublished dry run** may be replaced when `overwrite = TRUE`, because no PID
was ever minted for it. A manifest whose status is not `dry_run` still requires
a reviewed revision, and live publication is still gated by `confirm`. All three
messages now name the remedy.

**#51 The default LLM providers never retried.** `.ms_llm_retry_limit()`
returned 1 attempt for everything except two special-cased models, so
`attempt >= attempts` was true on the first pass and the retryable-error
classifier below it was unreachable — a 429 or 503 failed the whole review on
the first try, after the user had paid for every preceding request.
`Retry-After` is now honoured in both wire formats and capped, with jittered
exponential backoff otherwise so a batch hitting one rate limit does not retry
in lockstep.

**#52 The BioPortal API key travelled in the request URL.** Now an
`Authorization` header, with URLs redacted before display or recording.

### Fixed in 0.2.2

**#45 The term-search index cache never prevented work.** Both index builders
checked their cache stamp *after* fetching and parsing, so every `find_terms()`
call paid 11 conditional GETs and a full reparse before it could discover that
nothing had changed. An index is now resolved once per session, with
`refresh = TRUE` as the escape hatch. The trade — no mid-session pickup of an
upstream module update — is deliberate and matches the schema bundle's
session-stable identity decision; it is also the stronger guarantee for seeding,
where two columns in one package must not be seeded against two ontology
versions.

**#46 `METASALMON_CACHE` was read at build time.** A top-level binding is
evaluated when the namespace is built, so an installed package captured the
build machine's environment. Only `pkgload::load_all()` ever saw the developer's
own setting, which is why it looked like it worked.

**#50 Vocabulary HTTP failures were reported as successful zero-result
searches.** `.safe_json()` returned `NULL` for both a failure and a genuine
empty, every caller collapsed that into `.empty_terms()`, and the diagnostic
recorded `status = "success", count = 0` — the exact input that drives
`request_new_term` escalation, so an outage manufactured ontology gaps.
Failures are now signalled (not thrown — some calls are optional enrichment
inside a per-term map), recorded as `status = "http_error"` in the
`diagnostics` attribute, and warned about; a degraded lookup is never cached.

### Fixed in 0.2.1

**#43 Semantic ranking tiebreakers made seeded IRIs non-reproducible.** Score
ties broke on character keys (`source`, `ontology`, `label`, `iri`), and with
`seed_semantics = TRUE` the top-1 pick becomes a written IRI in
`column_dictionary.csv` — so the same input seeded differently on macOS and in a
C-locale container. Fixed across all nine ordering sites in
`R/semantics-helpers.R` and `R/term_search.R`, with seven functions added to
`collation_sensitive_fns`. **This was the last locale-dependence in the
package.**

Two things worth recording. The deferral rationale — that radix-ing it would
move semantic-suggestion test expectations — turned out to be **wrong**: zero
expectations changed, because the fixtures are lowercase ASCII where C and the
ambient locale agree. That is also precisely why the bug was invisible.
Separately, `.apply_embedding_rerank()` selected its rerank set with
`order(-score)` alone, so *which* rows were reranked depended on input order;
it now tie-breaks on `label`.

**#62 `.ms_sdp_public_schema_base()` was a hardcoded contract value.** It built
the per-resource schema URLs written into descriptors, carrying the same drift
risk that broke remote schema loading before 0.2.0 (#35).
`.ms_sdp_metadata_resource_schema()` now reads the bundle's
`sdp:metadataResources` entry of that name, so every URI in a written
`datapackage.json` — profile, rules, and per-resource schemas — comes from one
validated bundle. The constant survives as the fallback for a bundle predating
the v0.2 extension resources.

### Open — validation, reproducibility and data loss

**#96 A `Date` in `dataset_meta$temporal_start` destroys the package already on
disk. The most severe item on this list.** *(Retired 2026-08-22 — both halves
fixed in the development version; see the closing paragraphs.)*
`R/package-helpers.R:318` read

```r
if (!is.na(dataset_meta$temporal_start[1]) && dataset_meta$temporal_start[1] != "") {
```

Comparing a `Date` with `""` coerces the string to `NA_Date_`, so the whole
`&&` is `NA` and R aborts with *"missing value where TRUE/FALSE needed"*. That
line sits **after** `write_salmon_datapackage()` has unlinked the managed paths
and before it writes any of `metadata/dataset.csv`, `metadata/tables.csv`,
`metadata/column_dictionary.csv`, `metadata/codes.csv` or `datapackage.json`.
The call does not fail cleanly — it **deletes a valid package's metadata and
descriptor and leaves nothing in their place**.

**The triggering input is what the package itself wrote.** Reproduced
2026-08-21: write a valid SDP; read its own `metadata/dataset.csv` back with a
plain `readr::read_csv()`; write it again. `read_csv()` type-guesses
`temporal_start` as `Date` — correctly, since metasalmon wrote an ISO date
there — and the second write aborts. Before: `data/`, `datapackage.json` and
four `metadata/*.csv`. After: `data/nuseds_fraser_coho.csv` alone; `metadata/`
empty, `datapackage.json` gone. No warning, and no reason for a caller to
suspect the read they did was the wrong one — nothing in the API says
`dataset_meta` must be all-character.

The read path escapes only because `.ms_read_metadata_csv()` pins
`col_types = cols(.default = col_character())`; the in-memory path has no such
coercion, which is the same seam #93 item (2) describes. Two fixes, and they
are not the same size: comparing with `!nzchar(as.character(...))` is a local
correction — the same `!= ""` idiom guards `contact_name`, `contact_email`,
`contact_org` and `license` in the twenty lines above, and is safe there only
because `readr` does not type-guess those columns as anything but character —
while coercing typed columns once in `.ms_align_cols()` is the design call #93
is waiting on. **The destructive part should not wait for the design call** —
unlinking before the last thing that can abort is its own defect.

*Retires when:* a `dataset_meta` carrying `Date`-typed `temporal_start` /
`temporal_end` round-trips through `write_salmon_datapackage()`, **and** a
regression test asserts that an aborted write leaves the previously valid
package on disk intact.

**The destructive trigger is FIXED in the development version, 2026-08-21**
(branch `fix/2026-08-21-recon-defects`). Every scalar presence test in the
descriptor builder now renders to character before deciding presence
(`.ms_meta_scalar_present()`), covering the `POSIXct` case — whose `!= ""`
comparison throws rather than yielding NA — as well; descriptor temporal
values render through `.ms_iso_character()` so the JSON and the CSV agree; and
`.ms_align_cols()` now coerces `Date` columns to padded ISO text (#93 item 2),
so no typed date reaches the comparisons or the writers at all.
`test-write-datapackage-typed-metadata.R` proves the Date round trip and that
the directory survives, verified RED first. The second half of the retire
condition — unlinking the managed paths before the last thing that can abort
is its own defect, and no test asserted that an *arbitrary* post-unlink abort
leaves the previous package intact — stayed open at that point, because it
needs a write-then-swap ordering, a design change rather than a comparison
fix.

**RETIRED 2026-08-22 — the ordering half is fixed and both halves of the
retire condition are now met** (branch `fix/2026-08-22-abort-safe-write-path`).
The fix is structural, not a hoist of individual abort points:
`write_salmon_datapackage()` now renders its entire write set — data CSVs,
metadata CSVs, `datapackage.json`, ownership sentinel — to bytes *before*
anything on disk is touched, and installs the rendered set through
`.ms_sdp_extension_atomic_write_set()`, the same staged, rollback-protected
mechanism the sdp-0.2.0 methods migration already used (each replacement fully
staged as a same-directory sibling, originals renamed aside, restored on any
mid-install failure). Managed paths not rewritten (orphans, legacy root
shadows, stale `codes.csv`) are unlinked only after the install succeeds.
Output bytes are unchanged: each file is rendered by the exact writer call
that used to write it in place. `test-write-datapackage-abort-safety.R`
injects aborts at two post-unlink points of the old ordering
(`.ms_sdp_metadata_resource_entries()` in descriptor assembly,
`.ms_meta_scalar_present()` in the resource loop — the very helper PR #75
introduced, whose fixed comparison sat at an unfixed ordering point) and
asserts the surviving package is **byte-identical** (hash comparison) and
readable by `read_salmon_datapackage()`; all injection tests were verified RED
against the pre-fix code (package destroyed, unreadable). A structural guard
in the same file keeps direct filesystem mutations out of the writer body, with
its retirement condition stated.

Two honest narrowings recorded rather than silently absorbed. (1) `prune =
TRUE` deletes files the writer does not own and therefore cannot restore; its
wipe now runs only after every input-dependent computation and the full byte
rendering have succeeded (test-verified: an injected input-dependent abort
under `prune = TRUE` leaves package *and* unmanaged sidecar intact, RED before
the fix), but a pure filesystem failure — disk full, permissions revoked —
between wipe and install can still lose the wiped files. That residual is
documented at `.ms_commit_package_write()` and in the writer's roxygen, and is
deliberate: restoring unowned files would require copying arbitrarily large
data the caller explicitly asked to delete. (2) `create_sdp()`'s create-owned
sidecars (`README-review.txt`, `semantic_suggestions.csv`,
`metadata/metadata-edh-hnap.xml`) still go through
`.ms_replace_create_output()` — unlink-then-rewrite with abort points between
— which is the same defect shape at single-file blast radius; filed as **#111**
rather than stretched into this item's scope. (True as measured on 2026-08-22.
#111 closed 2026-09-14 and that helper is deleted; the sentence is kept in its
dated form because the point it makes is about scope, not about today's code.)

**Mirror measurement, 2026-08-22 (measured, not assumed).** PR #75's exposure
table (s10 replay plan) marked metasalmonpy `#96` "clean" because `_has_value`
is type-safe and pandas does not date-guess — that covered the *comparison*
trigger only. The *ordering* defect is present in Python:
`package_io.py::write_salmon_datapackage` calls `_prepare_package_dir()` (which
unlinks the managed paths, or `shutil.rmtree`-wipes for prune) and only
afterwards runs `render_resource_frame(...).to_csv(...)`,
`load_sdp_schema(quiet=True)`, the descriptor build, `json.dump`, and
`_write_metadata_csv(...)` — so any exception in that window (a typed-column
rendering error, a broken vendored bundle, a non-serializable numpy value,
plain I/O failure) deletes `metadata/` and `datapackage.json` and writes
nothing back. metasalmonpy's `atomic_io.py` has a single-file `atomic_write()`
but no multi-file staged write set with rollback, which is the mechanism this
fix reuses on the R side. Not fixed there in this stream — S10 chunk A is
actively rewriting metasalmonpy — so this paragraph is the durable record for
the replay: the mirror needs the same render-first/install-atomically ordering
when its 0.3.x catch-up reaches the writer, and metasalmonpy's own
`knowledge/` bundle should carry this once chunk A settles.

**Routed 2026-08-22:** the Python side is no longer merely recorded here — it
is chunk **H** in the S10 execplan
(`knowledge/plans/2026-08-15-s10-metasalmonpy-parity-replay.md`), its own
small item sequenced after the D and E+F chunks, with the measured evidence
above as its brief. **FULLY RETIRED 2026-08-22**: chunk H merged as metasalmonpy PR #21, the last
S10 chunk, mirroring R's fix by reusing `sdp_methods._atomic_write_set()` —
Python's mirror of the very R file R's own fix reuses — rather than building a
second transactional writer. 7 of 8 new tests RED on unfixed `main`; an abort
at the descriptor build had reduced a valid package to a lone `data/obs.csv`.
R's warning about pre-unlink injection points repeated exactly: Python's
`_has_value` fires pre-unlink and was rejected as an injection point. Both
halves of #96 — the destructive Date comparison and the unlink-before-abort
ordering — are now closed in both implementations. The adjacent `create_sdp()`
sidecar shape is **#111** in R and **parity row 53** in Python, where the
window is wider; row 53 does not retire when #111 closes. Chunk C's PR flagged the mirror gap for the hub
rather than absorbing it, and no pre-existing chunk owned write-path
ordering.

**#80 The Theme A exact-model live benchmark was never completed, and nothing in
this bundle said so.** Tracked only in GitHub issue
[metasalmon#6](https://github.com/salmon-data-mobilization/metasalmon/issues/6),
open since 2026-07-29 and untracked here until 2026-08-16 — which is the actual
defect being recorded. PR #5 merged at the maintainer's explicit request *before*
the live cohort ran, so the 0.1.6 merge is not a live-provider attestation and
must not be read as one. The one live attempt returned HTTP 401 for every
benchmark target against `openrouter` / `openai/gpt-5.4-mini`, while a direct
authenticated call to the same provider's model catalogue with the same
credential returned 200 — so the open question is whether the fault is in the
benchmark's request-auth wiring or in provider/endpoint behaviour, and that
distinction is the first deliverable. The cohort gate is unchanged: three
independent live captures, every critical case passing in at least two of three,
zero forbidden method/constraint acceptances, zero false prefills, each capture
sanitized and lineage-verified before promotion. **Substituting a different
provider or model does not satisfy it** — an exact-model benchmark that silently
changed models would attest to nothing. Evidence for the wiring defect belongs in
a focused non-network regression test, since a network-only reproduction cannot
be re-run in CI. Sequenced under S5; `notes/evidence/theme-a/` is the CI/test-wired
evidence directory this feeds.

**Superseded 2026-10-01 by B-328 (S16 step 2).** The live, capture and cohort
gate paths were removed from the Theme A harness while offline replay and its
oracles remain. The measurements above describe the former path; no three-run
capture occurred and the HTTP 401 was not diagnosed. `queue/items/B-80.yaml`
holds the current retirement state.

**#63 The 0.1.8 extension normalizers shipped with locale-dependent ordering.**
`.ms_sdp_methods_normalize()` and the two
`.ms_sdp_observation_normalize_*()` functions produce the canonical row order
written to `metadata/methods.csv` and `metadata/structure/observation_*.csv`, and
`extract_sdp_observations()` orders returned data by dimension columns — all with
bare `dplyr::arrange()`. Fixed during the 0.2.0 merge and added to
`collation_sensitive_fns`. **Recorded because of what it demonstrates:** the
collation guard's limitation #1 (it only sees listed functions) bit within days
of being written. Any new byte-producing function must be added to that list, and
the `AGENTS.md` contract now says so.


**#44 The gcdfo validation layer is inert.** Verified 2026-08-10 —
`knowledge/plans/2026-08-10-gcdfo-validation-layer-verification.md`. SHACL shapes
and example data bind their default prefix to `w3id.org/dfo/salmon#`, a namespace
with zero subjects, so `pyshacl` returns a vacuous pass over real gcdfo data; the
competency SPARQL has three queries in one `.rq` and each fails on an undeclared
prefix; and `robot-profile.yaml` replaces the default profile rather than
amending it, dropping 16 ERROR-level checks. Fix belongs in
`dfo-salmon-ontology`, not here.

**#48 Three error-severity `sdp.rules.yaml` rules are loaded and never executed.**
metasalmon is the workshop's designated final gate before DataONE deposit. Drive
the checks from the parsed rule `id`s so spec and implementation cannot silently
diverge. `R/schema-helpers.R`.

*Measured 2026-12-23, before the repair:* one package that passes strict
validation, broken once per rule. **Seven of the 14 violations passed strict
validation.** Three rules had no check: `codes_required_for_categorical_columns`,
`code_value_required_without_vocabulary_iri` and
`datapackage_consistent_with_csv_metadata`. Four were checked in part:
`table_file_paths_exist` accepted `../outside.csv`, and
`methods_are_sosa_procedures`, `row_varying_procedures_use_codes` and
`statistical_modifier_is_variable_identity` checked the shape of an IRI and
never asked the vocabulary. The other seven were enforced by code that named no
rule id.

*The repair (B-48):* `.ms_sdp_rule_checks()` in `R/schema-helpers.R` holds the
checks behind each id, validation walks the ids the schema declares, and
`tests/testthat/test-sdp-rule-dispatch.R` fails when a declared id has no check
or its check lets a violating package through.

*The remedy strict validation asks for* is to read the package and write it back.
Until this repair that broke every package with observation structures: the
writer kept the two files under `metadata/structure/` and dropped their
declaration from `datapackage.json`. It now declares them, and keeps the
top-level keys a person added to the descriptor. It does not keep an added
resource that is not a table, because the SDP profile refuses one.

*The 45 `gcdfo` targets of the two NuSEDS method crosswalks, measured the same
day:* all 45 reach a `sosa:Procedure` in the published `gcdfo` (23 enumeration,
22 estimate). In the 0.0.9 release, the newest snapshot that day, 22 reach one,
22 do not and 1 is absent, so a validator pinned to that release would refuse
half of them.

**#49 `validate_salmon_datapackage()` checks far less than it claims** — no
declared primary keys, no required-column nullability, no schema-required
metadata fields, and it reports success on corrupt SSSOM/decomposition artifacts
despite documenting itself as the end-to-end pre-flight.

### Closed — feature

**#74 R-native semantic review and editing. CLOSED 2026-08-25.** All five
milestones shipped the same day: `review_semantics()`, `accept_suggestion()`,
`reject_suggestion()` and `apply_sdp_semantics()` with the accessors #60
required (PR #97), then `review_metadata()`, `set_sdp_dataset()`,
`set_sdp_table()`, `set_sdp_column()` and `set_sdp_code()`. Design and
milestones: `knowledge/plans/2026-08-11-r-native-review-and-editing.md`, whose
Surprises section records what each half got wrong.

*Gate, measured — and this is the whole item:* `create_sdp()` →
`review_semantics()` → `accept_suggestion()` → `apply_sdp_semantics()` →
`review_metadata()` → `set_sdp_*()` →
`validate_salmon_datapackage(require_iris = TRUE)` **passes, with no file
opened in a spreadsheet at any point**, and no `REVIEW:` marker or
`MISSING …:` placeholder remains. The data CSV bytes are byte-identical
throughout, and re-applying the same review produces identical bytes. Asserted
in `tests/testthat/test-metadata-write.R` and
`tests/testthat/test-sdp-field-setters.R`, the latter by **executing the calls
the console printed** rather than by matching their text.

**What closed the half that stayed open, and why it is the interesting part.**
The M1–M3 half narrowed this item rather than closing it, for two reasons it
measured honestly: free-text placeholders had no R-native editor, and
`review_semantics()` shows *shortlists, not gaps* — a slot retrieval returned
nothing for never entered the queue. Both are the same defect seen from two
angles: **a queue built from a suggestion list cannot contain what retrieval
never produced.** `review_metadata()` is not built from suggestions at all. It
reads the package against the four rules that actually decide strict
validation — the Frictionless schema's `constraints.required` (parsed as
`field$requirement` since the schema bundle landed and read by *nothing* until
now), the placeholder markers, the measurement-column IRI requirement in
`validate_dictionary()`, and the blank-`observation_unit_iri` check — so an
empty shortlist and a full one look identical to it.

Three round-trip defects in the M1–M3 API were found while extending it, and
fixed in the same change: a rejection was recorded in
`semantic_suggestions.csv` and never read back (so the next review asked the
same question again), the rejection **reason** never reached disk at all, and
an empty queue under a mistyped `columns` filter printed the *completion*
message. Their shared shape is the reusable finding: **a feature that writes a
record and never reads it back has not been round-tripped, and no test that
only writes will say so.**

*Retires when:* it already has. The condition-class work in #58 and the
configuration and global-state work in #59 are separate from this review-flow
fix.

### Open — retrieval

**#119 `variable` and `property` retrieve the identical ranked list from
`gcdfo`. Reproduced 2026-08-25.** `find_terms("spawner abundance", role =
"variable")` and the same query with `role = "property"` return the same terms
in the same order, top hit `https://w3id.org/gcdfo/salmon#SpawnerAbundance` at
score 18.60 in both. In I-ADOPT terms that is the tool decomposing a variable
into itself: the Property of `SpawnerAbundance` is `Abundance`, not
`SpawnerAbundance`.

*Mechanism, located.* `.gcdfo_filter_for_role()` (`R/term_search.R:1739`) keeps
a term for `variable` when `index$is_variable` **or** its search text matches
`count|rate|abundance|estimate|escapement|spawner|recruit|run`, and for
`property` when `index$is_property` **or** it matches
`abundance|count|rate|length|weight|size|status|confidence|level|phase`. The
two regexes share `abundance|count|rate`, and **gcdfo terms carry no I-ADOPT
role typing at all**, so neither `is_variable` nor `is_property` ever
discriminates: for any query containing one of the shared words, both roles get
the same index and therefore the same ranking. `smn`, which does carry role
typing, is not affected the same way.

*Why this is not fixed here.* Deciding which gcdfo terms may legitimately serve
as a Property is an ontology-modelling question that intersects hub **Q9** and
the `sources_for_role()` filters, not a review-flow one. Tightening the
`property` regex blind would silently drop candidates from packages that
currently get useful ones. Filed with the reproduction so the ruling can be
made with evidence.

*Workaround, and it is a real one:* `accept_suggestion(review, column, role,
iri = "https://w3id.org/smn/Abundance")` takes a term the shortlist never
offered, and `set_sdp_column(path, column, property_iri = "…")` fills a slot
with no shortlist at all. Both were added by #74.

*Retires when:* the two roles return materially different candidate sets for a
measurement query against `gcdfo`, or the overlap is ruled correct and this
item is closed as expected behaviour with that ruling recorded.

**Re-measured and fixed, 2026-12-23** (hub item B-119), after [Q9](questions.md) was ruled the same day. The measurements read the gcdfo 0.0.9 file as republished that day by gcdfo pull request 95 (SHA-256 `123d45d9`…) and smn 0.0.4's modules, over 19 measurement queries. "gcdfo carries no I-ADOPT role typing at all", above, was true in August and no longer is:

- gcdfo's status metrics now carry `iadoptProperty`, `iadoptEntity` and `iadoptConstraint`. That typing made the fault worse, not better: seven gcdfo terms are typed as a property, and five of them are whole quantities, `gcdfo:SpawnerAbundance` among them. So its role hint read `property` only, `suggest_semantics()` scored it 18.95 as the property and 18.25 as the term, and the role-type validator refused it as the term.
- The lists were no longer identical, and the fault was. For "spawner abundance" the variable search found 26 gcdfo terms and the property search 17, sharing 16, with the same top five.

What does separate the roles is the class tree, which both ontologies already state: a whole quantity descends from IAO's "measurement datum" (`IAO_0000109`), and a characteristic such as `smn:Abundance` does not. The package now reads that from gcdfo's file. It does not read it from smn's modules, where the word rules in `.smn_role_flags()` give the same answer for the seven smn terms below the datum. An smn index read from the RDF/XML fallback does get it. The tree cannot separate `gcdfo:SpawnerAbundance` from the four classes that Brett ruled are the properties of their status metrics, because all five have the same parent. So `gcdfo:SpawnerAbundance` is excluded by name, and the four are typed as both roles.

| Query (gcdfo only) | Variable, before and after | Property, before → after | Shared, before → after |
|---|---|---|---|
| spawner abundance | 26 → 26 | 17 → 5 | 16 → 4 |
| escapement | 3 → 3 | 4 → 0 | 3 → 0 |
| exploitation rate | 20 → 20 | 15 → 4 | 15 → 4 |
| mortality rate | 20 → 20 | 15 → 4 | 15 → 4 |
| survival | 2 → 3 | 3 → 0 | 2 → 0 |
| catch | 4 → 4 | 4 → 0 | 4 → 0 |
| abundance | 25 → 25 | 17 → 5 | 16 → 4 |
| spawner abundance trend | 27 → 27 | 17 → 5 | 16 → 4 |

Over the whole index the property search loses 26 gcdfo terms (20 whole quantities and 6 ontology relations) and 27 smn terms (6 and 21), and nothing else. The variable search loses nothing and gains `gcdfo:MarineSurvivalIndex`.

**The four rank lower in a property search that names a count, a number, an abundance or spawners**, by 9 points. Each label holds the phrase "spawner abundance", so without that `gcdfo:RelativeSpawnerAbundance` leads the property search for a spawner count (15.25 against 11.85 for `smn:Abundance`), and each of the four leads both slots for its own name. Over 704 phrasings of a measurement, with smn and gcdfo together, none of the four now leads both slots, and "percent change" is the only one where one of them outranks `smn:Abundance`. Searched by its own name, each is second to it. With gcdfo alone there is no `smn:Abundance` to lead, so each still leads both roles for its own name.

**A status metric's own words are not a count of fish, so there the ruled class leads.** "Trend", "percent change" and "percentile" give the metric first as the term and its class first as the property. "Long-term trend" and "benchmark ratio" do not give the class first, and did not before.

Two things this does not change, both seen in the same measurement:

- **`smn:Abundance` still leads both roles for "abundance" and "relative abundance"**, so a column named only "abundance" can still be drafted with one IRI in both slots. `.smn_role_flags()` reads the word "abundance" and gives the term a variable hint as well as a property hint. Without that hint a search for "abundance" as a variable would lead with `smn:RecruitAbundance`, which is a worse draft.
- **A property search that finds nothing leads with `smn:Life-HistoryCharacteristic`.** The search also tries "<query> measurement", and smn's module name `02-observation-measurement` is part of each term's search text, so that one word matches the whole module. This was already the top result for "natural adult spawners". It is now also the top result for escapement, exploitation rate, mortality rate, survival, recruits, catch and "long-term trend", which used to lead with a whole quantity. For escapement, recruits and catch the right property exists: `smn:Abundance` is tenth in the same list (5.65 against 6.45). Two small changes were tried and neither puts it first. Without the module name, `smn:TotalLengthMeasurement` leads with the same score, and without the added word "measurement", the search finds nothing for these three.

**#120 Code-level semantic slots filled by the NuSEDS crosswalk are unreachable
from the review queue. Reported 2026-08-25; reproduced 2026-09-30.** The
NuSEDS crosswalk prefills `codes.csv` rows with final (non-`REVIEW:`) IRIs and
produces **no suggestion rows** for them, so `review_semantics()` — which
queues from suggestions — cannot show them, and `include_filled = TRUE` does
not help because there is nothing to include. A reviewer who wants to check or
change one of those code-level terms has no queue entry to work from. Observed
while writing the S4 lesson, which teaches them as a read-only `codes.csv`
inspection and says why.

*Partially mitigated by #74:* `set_sdp_code(path, column, code_value, term_iri
= "…")` can now change one from R, and `review_metadata()` reports a
code-level placeholder. Neither surfaces the *candidates*, which is what a
review is for.

The B-120 regression exercises `create_sdp()` through console review and the
packet/assessment round trip. Package-owned `prefill_origin` and `prefill_iri`
in `semantic_suggestions.csv` distinguish a crosswalk assignment from an
explicit caller IRI; the frozen target and assessment rows are unchanged.
Discovery clears only its temporary copy of the crosswalk IRI, so alternatives
can be retrieved while `codes.csv` retains the assignment. A recorded decision
or a later manual IRI change closes the default queue entry. Old packages
without candidate rows need recreation from their pre-crosswalk inputs to
acquire them; console review itself performs no lookup.

**B-426 is the metasalmonpy twin of B-120.** The same discovery and review
behaviour is owed there, including preserving provenance when packet ingestion
refreshes an undecided shortlist. Its implementation follows the S16 packet
port (B-327), whose active Python branches already edit these paths. This is
ordinary port debt, recorded in the release index and parity port section;
no deliberate deviation is introduced. B-426 landed as metasalmonpy pull
request #110 (`24057c2`, 2026-10-10), with twins of both regressions; the two
unregistered differences that port found are **B-436** and **B-437**.

*Retires when:* a crosswalk-filled code slot appears in `review_semantics()`
with its alternatives, or the decision is recorded that crosswalk prefills are
authoritative and deliberately not reviewable.

### Correctness and conformance debt

**Mixed state; read each item's first line, not this heading.** Open: **#86**,
**#87**, **#82**, **#83**, **#111**. Fixed but unreleased in gcdfo:
**#81**, **#84**. Superseded: **#75**. They stay interleaved because the
resolved ones carry reasoning the open ones refer back to; the top-of-file
snapshot is the index.

**#113 One shared package-ownership sentinel, replacing the two per-language
ones. RULED; the metasalmon implementation (queue B-113) and metasalmonpy
implementation (queue B-127, Python PR #65, `3ebb3cf`) have landed.** In the
original measured state, a package directory written by metasalmon and then
rewritten by metasalmonpy ended up holding **both**
`.metasalmon-package` (content `metasalmon-owned\n`) and `.metasalmonpy-package`
(`metasalmonpy-owned\n`), because each writer's managed-path inventory —
`.ms_package_managed_paths()` in R, `_package_managed_paths()` in Python — named
only its own, so neither ever removed the other's. Measured 2026-08-22 during
S10 chunk H, on a package that came out byte-identical on all six shared files
and differed **only** in the sentinel. Harm was low — a stray dot-file — but it
was undeclared package content that a hand-made ZIP carried, and the count grew
with every cross-implementation rewrite. Registered as
[parity-deviations](parity-deviations.md) row **51** and its `PARITY.md` twin;
the file was renamed with the package on 2026-08-13, exactly the class of change
that looks cosmetic and is not.

**The ruling (Brett, 2026-08-24, hub [Q14](questions.md)):** *"I want one share
sentinel name. Nobody uses this yet so dont worry about breaking changes."*
(reading "share" as *shared*). So: **one shared sentinel name**, recognised and
written by both implementations — the honest answer to "who owns this directory"
is the SDP tooling, not one language's copy of it — and **the compatibility break
is explicitly accepted**. The recommendation had proposed a read-both /
write-shared transition with the old names retired a release later; the ruling's
second sentence makes that transition optional rather than owed. The rejected
option stays rejected and is worth restating, because it is the one a passing
implementer would reach for: **do not** make each writer remove the other's file
— one implementation deleting another's owned file is the coupling S10 spent the
whole stream removing, and it makes a third implementation a two-repository
change.

**What remained after Q14, and what is now landed:** Q14 did not choose the
filename or content line; `.sdp-package` was its illustration. B-113 chose
`.sdp-package` holding exactly `sdp-owned\n`, ten ASCII bytes ending in one LF,
and landed the R writer, managed-path and ownership helpers. Python B-127 then
landed the same literal name and bytes in PR #65 (`3ebb3cf`, 2026-10-06), with
its writer, managed-path and ownership helpers aligned. Neither implementation
writes a per-language sentinel. Both retain the ordinary SDP-CSV fallback and
recognise a package carrying only the shared sentinel. Old per-language files
are left untouched: neither writer removes the other's file, and Q14 requires
no read-both transition or migration. *Retires when:* both
implementations write and recognise the one name, neither writes a per-language
sentinel, and parity row 51 records the convergence in both registers.

**What queue B-113 chose and measured** (2026-09-25; the queue item file holds
the state, this paragraph holds the evidence). The name and content line are
chosen, and [parity-deviations](parity-deviations.md) row 51 is their one home,
with the reasons; `tests/testthat/test-package-ownership-sentinel.R` pins both.
On this side the sentinel helpers and `.ms_package_managed_paths()` name only the
shared file, and nothing writes a per-language one. Measured against `main` @
`862ad88` before the change, the new test file recorded 13 failures, three of
them errors, against 5 passes: the name, the bytes, the file on disk,
recognition of a directory carrying only the shared sentinel, refusal of one
carrying only `.metasalmon-package`, and the managed-path inventory. After it,
all 20 expectations pass.
`test-package-helpers.R` gives the same counts before and after (111 tests, 448
expectations, none failing); its sentinel fixtures are now written through the
helpers rather than as literals.

**#111 `create_sdp()`'s create-owned sidecars are unlink-then-rewrite, the same
defect shape #96 retired, at single-file blast radius.** Found while retiring
#96's ordering half (2026-08-22): `write_salmon_datapackage()` is now
transactional over the files it owns, but `create_sdp()` writes three files of
its own *after* the package write, each through `.ms_replace_create_output()`
(`R/package-helpers.R`) — unlink the existing file, then have the caller write
a replacement. `README-review.txt` (`.ms_write_sdp_review_readme()`),
`semantic_suggestions.csv` (`readr::write_csv` after the unlink), and
`metadata/metadata-edh-hnap.xml` (`edh_build_hnap_xml()` after the unlink) each
have abort points between the unlink and the completed rewrite — the EDH XML
builder is the widest, since it renders from metadata at write time. An abort
destroys only that one file, not the package, and a re-run of `create_sdp()`
regenerates it — but a *reviewed* `README-review.txt` a user annotated in
place, or the EDH XML of a package whose inputs have since changed, is not
recoverable by re-running. The fix is mechanical now that the writer shows the
shape: render to bytes, install via `.ms_sdp_extension_atomic_write_set()`
(single-file case already wrapped as `.ms_sdp_extension_atomic_write()`), and
retire `.ms_replace_create_output()` — its hard-link rationale is subsumed,
since staged-sibling rename never writes through an existing inode. *Retires
when:* `.ms_replace_create_output()` has no callers and a test injects an
abort into each of the three rewrites and finds the prior file intact.

**Both halves of that condition are met as of 2026-09-14** (queue B-111; the
queue item file holds the state, this paragraph holds the evidence). All three
sidecars render to bytes and install through `.ms_sdp_extension_atomic_write()`,
and `.ms_replace_create_output()` is **deleted** rather than left callerless —
its comment reads as a live hard-link protection that "belongs next to each
write", which is precisely the invitation `AGENTS.md` warns about, and the
protection is genuinely subsumed (the note now sits on the atomic writer's own
symlink refusal, where someone looking for it will be). Two things the fix
measured that the paragraph above only predicted. **The prescription was right
about the mechanism and understated the damage**: an abort injected at each of
the three render steps left the prior file not truncated but *absent*, all
three times — `tests/testthat/test-create-sdp-sidecar-atomicity.R` records the
run. And **the bytes are unchanged**, verified by md5 against this entry's own
pre-fix code on all three files, which is why each bytes renderer goes through
the writer the file already used rather than through a re-implementation of it.
The three stay **three transactions rather than one set**: they are independent
files written at different points in `create_sdp()`, the harm is a destroyed
file rather than a partially-updated group, and the suggestions branch can also
*delete*, which an atomic write set has no operation for.

**What the fix did not buy, and it is worth naming because the word "atomic"
implies it:** `.ms_sdp_extension_atomic_write_set()` stages in the target's own
directory, so the rename is atomic on one filesystem, but `writeBin()` is never
followed by an `fsync`. That is sufficient against a **process** abort, which is
every abort point this item enumerated, and insufficient against a machine
crash or power loss, where a visible rename can outrun the staged data blocks.
Base R exposes no fsync, so closing it means a compiled call or an external
dependency, and the writer is shared with observation structures, KNB
publication and reproducibility manifests — so it is a decision about that
writer rather than about `create_sdp()`. **Filed as a candidate item rather than
absorbed here** (see the B-111 hand-back workpad).

**#86 metasalmonpy's SDP-extension IRI validator never imported `R_SPACE_CLASS`.**
`metasalmonpy/sdp_methods.py:95` `_is_absolute_iri()` says in its own docstring
that it mirrors `.ms_sdp_extension_is_absolute_iri`, but matches whitespace with
Python's `\s` (`sdp_methods.py:67,69`) rather than the enumerated
`metadata.R_SPACE_CLASS` that `eml.py:92` and `sssom.py:234` both import. `\s`
is Unicode-aware but is not TRE's set. Measured on R 4.5.2 across
U+0001–U+3100: **8 codepoints disagree — U+001C–U+001F, U+0085, U+00A0, U+2007,
U+202F — Python rejecting every one R accepts.** Python is the stricter side, so
the failure mode is a Python-written extension IRI refused by the mirror and
accepted by R. It reaches users through `validate_sdp_methods()`,
`observation_structures.py:256` and KNB publication
(`knb_publication.py:575`).

This is the same drift `sssom.py:228-232` records having already fixed once; the
one extension module that never imported the constants was never given the same
treatment, and `tests/test_sdp_methods.py` has no whitespace-membership test
where `tests/test_eml.py` and `tests/test_sssom.py` do — which is why nothing
caught it. Found by reading the Python side while fixing #85, testing the
register's claim that "Python mirrors no such function"; it does. Registered as
parity-deviations **row 33** (row 29 until 2026-08-17, when metasalmonpy's
0.1.8 rows 29–32 took that number and this one moved), and it narrowed from 23
codepoints to 8 when #85 landed. *Retires when:* `sdp_methods.py` builds both
regexes from `R_SPACE_CLASS` and `tests/test_sdp_methods.py` pins the
membership. Belongs to roadmap stream **S10**; the twin's `PARITY.md` needs the
matching row 33.

**#87 metasalmonpy's term ranker has no ranking-profile system, and its
hardcoded weights are not R's.** `term_search.py:955` `_score_and_rank_terms`
implements R's `match_type` ladder but nothing of the profile machinery around
it: no `ranking_profile` argument, no `.merge_ranking_profile()`, no
`.ranking_profile_defaults()` (`R/term_search.R:2040`, `:2222`), and every
tunable inlined.

**The ordering half of this item is closed, and it closed in R.** A
differential on 2026-08-17 measured what this entry had inferred: over six
tie-heavy candidates under four input permutations both rankers were
deterministic, but R returned `gcdfo` above `smn` and metasalmonpy the
reverse. Brett ruled that `smn` outranks `gcdfo` and that **metasalmonpy was
right**, so metasalmon changed — `role_boost` had given `gcdfo` 1.3 against
`smn`'s 1.7, a 0.5 margin the routine bonus stack (0.2 label overlap + 0.4
cross-source agreement) overturned. R now uses a flat `gcdfo` 1.0 and base
weights `smn` 1.2 / `gcdfo` 1.0, so `base_source_weight` **matches Python's
map value-for-value** and the differential returns identical order and scores
on both sides. Pinned by `tests/testthat/test-smn-outranks-gcdfo.R`.

What remains here is the missing profile machinery, plus inlined values that
still differ without being known to change order: the unknown-source fallback
(Python 0 vs R's 0.1); role boosts for the non-salmon sources (e.g.
`variable`: R `nvs` 1.0/`ols` 0.4/`zooma` 0.4, Python `nvs` 0.6/`ols`
0.2/`bioportal` 0.4), with `statistical_modifier` present only in R; and the
vocabulary bonuses, which differ in magnitude *and* in gating — R applies
`host_bonus` 0.8 / `slug_bonus` 0.8 / `label_pattern_bonus` 0.4 only inside
the role-preferences branch, Python adds 1 / 1 / 0.5 unconditionally. R's
`backend_score` term has no counterpart.

The worst part is not the absence. `benchmark_term_ranking_fixtures(profiles =
...)` is exported on both sides, but Python's
(`term_search.py:1185-1266`) binds each profile to `_profile` at **`:1224`**
and never reads it again — the sole scorer call at **`:1230`** passes
`candidates`, `role`, `vocab`, `query` and no profile — then echoes the names
back at `:1244`/`:1255` and the whole input dict at `:1265`. So benchmarking
two profiles yields two identical summary rows under different names. The one
exported surface for comparing ranking profiles silently reports that all
profiles are equivalent, which is worse than not having it.

**Threading the argument through would not be enough, and that is easy to
miss.** `_score_and_rank_terms` (`term_search.py:955`) has no parameter to
receive a profile — a repo-wide search for `ranking_profile` finds one hit and
it is a *comment*. So the fix is the profile system (the gap above), not a
one-line pass-through; the discarded argument is the **symptom**, and a patch
that only threads it would produce a plausible-looking benchmark over a scorer
that still ignores it.

**Two reasons nothing caught it, both worth fixing alongside.** metasalmonpy has
**no test at all** for this function — `tests/test_public_api.py:33-44` asserts
a hardcoded set of nine exported names that does not include it, so even the
export check skips it. And the default fixture path
(`term_search.py:1217`, `resources.files("metasalmonpy")/"tests/fixtures/semantic-ranking-fixtures.json"`)
names a file **that does not exist in the repo**, so the no-argument call path
is dead too — the R fixture it mirrors does exist, at
`tests/testthat/fixtures/semantic-ranking-fixtures.json`. R by contrast pins
exactly this behaviour: `tests/testthat/test-term-search.R:1352` benchmarks a
`no_smn` profile against `baseline` and asserts the scores differ, which is the
assertion Python cannot currently pass.

This **predates the 0.1.6 parity claim** and no S10 rung covers it — logged as
out of scope on the [S10 execplan](plans/2026-08-15-s10-metasalmonpy-parity-replay.md)
so the omission is deliberate rather than forgotten. Registered as
parity-deviations **row 32** / `PARITY.md` row 32. Severity: silent — nothing
errors, candidate order can still differ outside the pinned `smn`/`gcdfo`
comparison, and the benchmark that would catch it is the thing that is broken.
*Retires when:* `_score_and_rank_terms` takes a
profile merged over a Python `.ranking_profile_defaults()` read back from the
claimed R release, `benchmark_term_ranking_fixtures` threads `profiles`
through, and a differential fixture pins both rankers to the same order.
Needs a rung or its own stream before the 0.2.0 replay work depends on
ranking behaviour.

**#81 gcdfo ships a dead script and its orphaned output. FIXED 2026-08-17 in
gcdfo PR #83.** `scripts/stabilize_webvowl_output.py` had zero references
repo-wide — the normalizer superseded it — and `docs/webvowl/data/ontology.stamp`
was its output, a tracked file nothing regenerated: a direct violation of
gcdfo's own "no ghost code" rule. Both are deleted on `main`; verified absent
from `git ls-tree origin/main`. The retirement condition is met. **Not yet
released** — PR #83 merged after the 0.0.9 tag, so a consumer on the tag still
gets both files.

**#94 metasalmon's canonical date key WAS platform-dependent. CONFIRMED and
fixed 2026-08-21.** *(Filed as a second #91 until 2026-08-21; renumbered so the
three registers citing "#91" for year padding have an unambiguous target. See
the snapshot.)* `.ms_canonical_value_tokens()` rendered the date key with
`format(parsed, "%Y-%m-%d")`. metasalmonpy hit exactly this in Python:
`strftime("%Y")` **does not zero-pad a year below 1000 on glibc** where
macOS/BSD does, so `0001-01-01` became `1-01-01` on Linux only — and that key
decides whether a data column validates against its own `codes.csv` *and* is
written into package bytes.

**Measured, on both platforms, and the open question is closed.** macOS R 4.5.2
returns the padded `0001-01-01`. **This repo's Linux CI runner returns
`1-01-01`** — and `100-02-03` and `999-12-31` for years 100 and 999. The
measurement was made by writing the assertion as a test and reading the check
result rather than by reasoning about `--with-internal-tzcode`, which is the
only way this could have been settled: every call site reads as correct, and
the platform where it is wrong is not the one anyone develops on.

**Four sites carried it, and only one was the one everybody was looking at.**

| site | what the unpadded year did |
|---|---|
| `.ms_canonical_value_tokens()` (date + datetime) | canonical key written into package bytes — silent, because both sides of a `codes.csv` comparison shift together, so two machines simply write different packages |
| `.ms_sdp_observation_typed_character()` and `.ms_sdp_observation_normalize_typed_values()` | rendered text is matched against a `[0-9]{4}` year pattern, so on Linux a valid year-1 date was **rejected as malformed**, and a normalized value would not survive a second normalization |
| `.ms_eml_validate_observed_domain()` round-trip check | compared the reformatted date against the user's own token, so a valid EML `dateTime` value **aborted the export** on Linux — the latent EML site, matching the one metasalmonpy found in `eml.py` |
| the spreadsheet-preview reader in `llm-semantic-helpers.R` | the **implicit** form: `as.character()` of a Date is `format(x, "%Y-%m-%d")` underneath and contains no `%Y` to grep for |

Fixed in `R/platform-time.R`, which renders only the year by hand and leaves
`%m`/`%d`/`%H`/`%M`/`%OS` to strftime — `%OS6` truncates where `sprintf` rounds,
so rebuilding a whole timestamp would have changed bytes on the platform that
was already correct. Verified byte-identical for every year the two platforms
already agreed on. Guarded by `tests/testthat/test-year-padding-guard.R`, which
walks the installed namespace (a grep-based guard would skip under `R CMD
check`, where `R/` holds only `metasalmon.rdb`) and was negative-tested against
planted violations.

**`metasalmonpy/tests/data/resource_types/r-token-verdicts.json` is fine, and
the doubt is retired.** It records `0001-01-01` → `0001-01-01`, which was a
macOS-only truth when it was captured and is now true on both platforms. The
corpus encoded the *correct* expectation and the R implementation has been
brought to it; nothing needs regenerating. Had the fix gone the other way the
corpus would have been the artifact.

*Retires when:* nothing — the risk is closed. The **guard** retires when R
guarantees a zero-padded `%Y` on every platform it builds on, which is the
platform's contract and not this package's to change.

**Register state, and the twins disagree.** `knowledge/parity-deviations.md`
row 40 reads *Ahead (converged 2026-08-21, in R)*; metasalmonpy's `PARITY.md`
row 40 still reads *Ahead (open; hub owns the R side)* and still says the row
is marked converged "when metasalmon's fix merges" — which it has. Python's
copy is the stale one. Both rows also still cite this item as "#91" and want
"#94".

**#93 `as.character()` of a Date drops the year padding on every platform, and
the package cannot read back what it writes.** Found while fixing #94 and
**verified on macOS R 4.5.2**, which is what makes it a different defect rather
than more of the same one:

```r
as.character(as.Date("0001-01-01"))   #> "1-01-01"      <- macOS too
format(as.Date("0001-01-01"))         #> "0001-01-01"
readr::format_csv(data.frame(d = as.Date("0001-01-01")))
                                      #> "d\n1-01-01\n"
readr::parse_date("1-01-01")          #> NA + a parsing failure
```

Since R 4.3, `as.character.Date` takes an internal fast path that does not go
through `format()`/strftime at all. So this one is **not platform-dependent**,
and CI cannot surface it by disagreeing with a developer's machine — the way
#94 was surfaced. It is also worth naming that the two defects point in
**opposite directions**: a path that `format()`s on one side and
`as.character()`s on the other mismatches on macOS and *matches* on Linux,
which is the reverse of #94 and is a good way to fix the wrong side.

Three sites were fixed with #94, using `.ms_iso_character()` (pads the rendered
text rather than re-deriving it, so `as.character()`'s shape choices survive):
the inferred `temporal_start`/`temporal_end` in
`infer_dataset_metadata_from_resources()`, and the `meta()` accessor in
`edh-xml-export.R` — where the existing `inherits(value, c("POSIXct", "POSIXt",
"Date"))` test had **identical branches**, so it read as though the temporal
case was handled and did nothing.

**What is left needs a decision, not a substitution, which is why it is a
separate item.**

1. ~~**`write_salmon_datapackage()` writes resource columns uncoerced.**~~
   **FIXED 2026-08-21.** Date columns now go through `.ms_iso_date_columns()`
   before `readr::write_csv()`, and a pre-1000 `Date` survives
   write → read unchanged (`test-date-column-round-trip.R`, verified to fail on
   a reverted write site).

   **The design call, and it was settled by measurement rather than argument.**
   The worry was that coercing typed columns could change bytes for other
   types. It can — so the fix touches **`Date` only**:

   | | `readr::write_csv` | `as.character` |
   |---|---|---|
   | `Date`, year 1 | `1-01-01` | `1-01-01` — *identical, both wrong* |
   | `POSIXct`, year 1 | `0001-01-01T00:00:00Z` — *already correct* | `1-01-01` |
   | `POSIXct` with `.5` | `2024-01-31T10:00:00Z` — *fractional dropped* | `2024-01-31 10:00:00.5` — *kept* |

   Because `write_csv` and `as.character` agree exactly on a `Date`, padding the
   rendered text reproduces readr's own output for every year it already got
   right. Because they agree on **nothing** for a `POSIXct` — separator, zone
   marker, and whether a fractional second survives — a fix applied to both
   types "for symmetry" would have corrupted the path that was never broken.
   A regression test pins that non-interference.

   **This unblocked item 2 below**, which took the substitution on
   2026-08-21. Items 3 and 5 remain open under Q12; item 4's failure mode is
   mooted on the metadata path by item 2's fix (see its entry).

   metasalmonpy needed no change — `date.isoformat()`, `str()` and
   `pandas.to_csv` all pad — so no parity register row is added, because after
   the fix there is no difference to record. Under the 2026-08-17 ruling that
   the mirror is not automatically the follower, R is the side that moved.
2. ~~**EML `calendarDate` and the `dataset.csv` writer** are safe *only because*
   the on-disk path pins `col_types = cols(.default = col_character())` in
   `.ms_read_metadata_csv()`.~~ **FIXED 2026-08-21** (branch
   `fix/2026-08-21-recon-defects`). `.ms_align_cols()` now applies
   `.ms_iso_date_columns()` — the substitution item 1's ruling made it — so a
   caller-supplied `Date` column is rendered as padded ISO text before any
   metadata frame reaches a writer, POSIXct deliberately untouched and pinned
   by test. A consequence: item 4's `datapackage.json` vs `dataset.csv`
   disagreement can no longer occur for metadata-frame `Date` fields, because
   no `Date` survives to either writer; item 4 remains listed for any
   non-metadata path Q12 uncovers. metasalmonpy needed no change (re-measured
   2026-08-21: `pandas.to_csv` renders `date(999, 1, 1)` as `0999-01-01`).
3. ~~**`.ms_sssom_canonical_bytes()` renders the same column two ways**: the
   sort key via `as.character()` (unpadded everywhere) and the emitted bytes
   via `as.matrix()` inside `apply()` (which uses `format()`, so padded on
   macOS and unpadded on Linux). Row *order* and row *content* can therefore
   disagree about the same value, and `mapping_date` / `publication_date` /
   `review_date` are declared SSSOM columns.~~ **FIXED 2026-08-25** (branch
   `fix/2026-08-25-q12-date-render`), under the Q12 ruling below. The sort key
   and the emitted bytes now both read one `lapply(mappings,
   .ms_canonical_character)`, mirroring metasalmonpy's `_canonical_bytes()`,
   whose `cells` dict is built once and indexed by both.
   `tests/testthat/test-canonical-date-render.R` was verified RED first: with
   `mapping_date` values `1000-01-01` and `0999-01-01` and every earlier column
   held equal, the pre-fix function emitted the padded spellings in the
   unpadded order, so the canonical table was not sorted by its own visible
   contents.

   **It was worse than the item says, in a way that needs no pre-1000 date.**
   `format()` on a data-frame column is *vector-wise*: it picks one notation
   for the whole column. A `confidence` of `1.5` was emitted as `1.5e+00`
   merely because another row held `100000` — while sorting as `1.5`. A cell's
   canonical bytes were a function of its neighbours, which is disqualifying
   for a canonical form and was reachable by any typed numeric column. Pinned
   by a test that renders the same row in a one-row and a two-row set and
   requires identical bytes.

   Observable byte changes are confined to an **in-memory** mapping set
   carrying a non-character column; a set read from a `.sssom.tsv` is all
   character, where every renderer agrees. **No golden hash moved and none was
   regenerated** — `test-collation.R`'s fixed-value SSSOM hash is
   character-valued and still passes unchanged, which is the evidence that the
   change is confined where this paragraph says it is. The residual
   cross-implementation spelling difference for such a column is registered as
   [parity-deviations](parity-deviations.md) row **59**.
4. ~~**`datapackage.json` and `metadata/dataset.csv` disagree with each
   other**: `jsonlite::write_json()` pads a `Date` and `readr::write_csv()`
   does not, so one `write_salmon_datapackage()` call can emit `0999-01-01` in
   the JSON and `999-01-01` in the CSV.~~ **UNREACHABLE as stated, confirmed by
   trace 2026-08-25 — closed as a finding, not as a fix.** Item 2's coercion
   inside `.ms_align_cols()` is applied to *every* frame that reaches the
   descriptor, and the descriptor builder has no other source of a typed value:
   both assembly sites were read end to end, and there is no `created` /
   `sources` / custom-field passthrough, the `schema.fields` objects are built
   from the dictionary alone, `licenses` and `primaryKey` are hard-cast to
   character anyway, and no value from a data resource is copied into the
   descriptor. No `Date` survives to either writer, on any path.

   **Two corrections to the item's own premise, both measured rather than
   reasoned**, and the first makes the item smaller than it ever read:
   jsonlite 2.0.0 serializes a `Date` through `format.Date` (verified by
   tracing `format.Date` under `toJSON()`), which delegates `%Y` to the
   platform strftime — so on glibc **jsonlite emits `999-01-01` too**, and
   "the JSON pads and the CSV does not" was a **macOS-only** split even before
   item 2 closed it. And the same *shape* is alive for `POSIXct`, which
   `.ms_align_cols()` deliberately leaves typed: measured end to end, a
   `temporal_start` of `as.POSIXct("0999-06-05 13:45:30", tz = "UTC")` is
   written `0999-06-05 13:45:30` into `datapackage.json` and
   `0999-06-05T13:45:30Z` into `metadata/dataset.csv`. That is a *format*
   disagreement rather than a padding one, deciding it needs a ruling on which
   spelling a descriptor instant takes, and **metasalmonpy has the same
   disagreement plus an unpadded CSV side**. Filed as **#115** rather than
   folded into this item, because it is a different mechanism under a
   different type and the item's retire condition does not cover it.

   The finding is enforced rather than asserted:
   `test-canonical-date-render.R` writes a package from a `Date`-typed
   `dataset_meta` and requires `datapackage.json` and `metadata/dataset.csv` to
   **agree**, not merely to be coerced — so it still fails if a future
   descriptor key starts carrying a typed value, whichever writer changes. It
   was verified RED by removing the coercion from `.ms_align_cols()`:
   descriptor `0999-01-01`, CSV `999-01-01`, exactly the symptom this item
   described.
5. ~~`.ms_canonical_value_tokens()` still takes `trimws(as.character(x))` for
   its `original` fallback, so a Date column declared `value_type = "string"`
   keys unpadded while the `date` branch beside it now keys padded.~~ **FIXED
   2026-08-25**, same branch and same helper. The consequence was not only
   internal inconsistency: the CSV `write_salmon_datapackage()` produces from
   that column reads `0999-01-01`, so an in-memory frame disagreed with **its
   own written package** about whether a data value was listed in `codes.csv`.
   RED-verified across all four branches that return `original` (`string`, the
   empty declaration, an unknown declaration, and the unparseable fallback).

**Items 3–5 were held by a question, and the question was rewritten 2026-08-24
before it was answered.** [Q12](questions.md) had been written in language that
assumed context Brett did not have, and it drew the reasonable guess that this
was about the KNB deposit reaching the DataONE CN. **It is not, and nothing here
touches KNB or DataONE**: it is about which of R's two `Date`-to-text renderers a
given code path uses. The rewritten entry states the symptoms in those terms and
named the single decision that was actually Brett's — *fix the three now, or
accept them permanently and caveat the byte-reproducibility claim where it is
made*.

**The ruling (Brett, 2026-08-24, hub [Q12](questions.md)):** *"Fix them as per
the metasalmonpy implementation by fixing all three by coercing them once at
render time per type."* Implemented 2026-08-25 on branch
`fix/2026-08-25-q12-date-render`. Two of the three were code fixes and the third
was a trace; all three are recorded above. The ruling's second half — *per type*
— is the part that does the work, and it is why one helper could serve two very
different call sites without a symmetry error: `.ms_canonical_character()`
(`R/platform-time.R`) dispatches on the value's class, and its `POSIXt` branch
pads where `.ms_iso_date_columns()`'s deliberately does not, because the two
sit on different baselines (`as.character()` there, `readr::write_csv()` here).
A regression test pins that the second did not leak into the first.

Severity: silent data corruption at (1) and (3), silent inconsistency at (4) and
(5), latent at (2). Not urgent — every case needs a pre-1000 date, which no
salmon dataset has, except the neighbour-dependent numeric spelling found inside
(3), which needed no date at all — but it is a **byte-reproducibility** defect in
a package whose contract is byte reproducibility, and (1) is a genuine round-trip
break.

**RETIRED 2026-08-25 — the stated retire condition is met, and the honest
reading of "met" is recorded rather than assumed.** *Retires when:* a
`Date`-typed column survives `write_salmon_datapackage()` →
`read_salmon_datapackage()` unchanged for a pre-1000 year — met since 2026-08-21
by item 1, pinned by `tests/testthat/test-date-column-round-trip.R` — **and** the
SSSOM sort key and emitted bytes are rendered by the same function — met
2026-08-25 by item 3, where both now read one `lapply(mappings,
.ms_canonical_character)` and a test requires the emitted rows to be in C order
*of themselves*. Item 4 is closed as a finding rather than a fix; the `POSIXct`
shape it exposed is **#115** and is deliberately not carried by this item's
condition, which names `Date` and the SSSOM renderer and nothing else.
`tests/testthat/test-year-padding-guard.R` still does **not** cover any of this
— it is blind to the implicit form by construction, and says so; the coverage
lives in `tests/testthat/test-canonical-date-render.R`.

**#115 `datapackage.json` and `metadata/dataset.csv` spell the same `POSIXct`
two different ways, in both implementations.** Found 2026-08-25 while closing
#93 item 4, and filed separately because it is a different mechanism under a
different type: item 4's condition names `Date` and year padding, and this is
neither.

`.ms_align_cols()` coerces `Date` columns and **deliberately leaves `POSIXct`
alone** — #93 item 1 ruled that, correctly, because `readr::write_csv()`'s
instant output is already ISO-correct and coercing it would change the
separator, the zone marker, and whether a fractional second survives. The
consequence is that a typed instant reaches *both* writers, and they disagree.
Measured end to end on macOS (R 4.5.2, jsonlite 2.0.0, readr 2.2.0), a
`dataset_meta$temporal_start` of `as.POSIXct("0999-06-05 13:45:30", tz = "UTC")`:

| file | writer | bytes |
|---|---|---|
| `datapackage.json` | `.ms_iso_character()` (`R/package-helpers.R:344`) | `0999-06-05 13:45:30` |
| `metadata/dataset.csv` | `readr::write_csv()` | `0999-06-05T13:45:30Z` |

Year padding **agrees**; the separator and the `Z` do not, and a midnight
instant additionally loses its time in the descriptor because `as.character()`
drops it. The same two files therefore carry two spellings of one value that a
consumer reading either is entitled to treat as the package's answer.

**The mirror has it too, and worse — measured, not assumed** (2026-08-25, same
fixture through `metasalmonpy.package_io.write_salmon_datapackage`): descriptor
`0999-06-05T13:45:30`, `metadata/dataset.csv` `999-06-05 13:45:30`. So Python
disagrees with itself on the separator *and* on the year padding, and each
implementation's descriptor disagrees with the other's. Four spellings of one
instant across two packages. Nothing here favours R or Python; it is a shared
defect neither side noticed, which is the argument for ruling on it once rather
than fixing whichever copy is in front of you.

**The Python half is a second, separable defect, and it is the mirror's own
determinism contract rather than this one.** Narrowed on pandas 3.0.5: a column
built from `datetime.datetime` objects becomes `datetime64[us]`, and `to_csv`
renders it with an **unpadded** year, while `str()` of the same value and an
`object`-dtype column both pad.

```
str(datetime(999,6,5,13,45,30))                     -> '0999-06-05 13:45:30'
DataFrame({'t':[that]}).to_csv()   # datetime64[us] -> '999-06-05 13:45:30'
DataFrame({'t':Series([that], dtype=object)})       -> '0999-06-05 13:45:30'
DataFrame({'t':[date(999,6,5)]}).to_csv()           -> '0999-06-05'
```

`resource_types.py`'s header claims `date.isoformat()` is "already safe (it is
pure Python)" and that the padded form is what the module converges on; that is
true of every path it renders itself and **not** of the one where pandas
renders for it. #93 item 2's mirror note ("re-measured 2026-08-21:
`pandas.to_csv` renders `date(999, 1, 1)` as `0999-01-01`") is correct as
written and does not generalize to `datetime`, which is the trap: the
measurement was taken on the type that passes. Whoever fixes the Python half
should route the metadata frame through `render_resource_frame()`'s
`datetime64` branch — which already emits `_iso_seconds(...) + "Z"` — or add an
equivalent, and extend `tests/test_platform_determinism_guard.py`, which is the
guard this slipped past. **Do not fix it from this repository**; report it and
let metasalmonpy's own stream take it, with the descriptor spelling ruled
first so the two land together.

**Why this is not a substitution.** Making the two agree means deciding *which*
spelling a descriptor instant takes, and every candidate has a cost:
`readr`'s `...T...Z` is the ISO form and is already in the CSV, but adopting it
in the descriptor changes `datapackage.json` bytes for every package with a
typed instant; `.ms_iso_character()`'s form is what the descriptor emits today
but is not valid `xs:dateTime`; and coercing `POSIXct` inside `.ms_align_cols()`
is the one move #93 item 1 explicitly ruled out. It needs a ruling, and the
ruling has to be made in both repositories at once or it creates a parity row
instead of closing one.

Severity: silent inconsistency, low reach — a caller must supply a typed
`POSIXct` rather than the character metadata both packages produce themselves.
*Retires when:* one spelling is ruled for a descriptor instant, both
implementations emit it, and a test in each asserts that `datapackage.json` and
`metadata/dataset.csv` agree for a `POSIXct` — the R half of that assertion
already exists for `Date` in `tests/testthat/test-canonical-date-render.R` and
is the shape to copy.

**#92 metasalmonpy's extras-gated tests had zero CI coverage, and two documents
said otherwise. FIXED 2026-08-21 in metasalmonpy PR #12.** `parity.yml`'s
`python` job installed `.[test]` — which is
`build` plus `pytest` and **neither `[eml]` nor `[context]`** — so the only
full-suite CI run is core-deps-shaped *by accident*, and the **97 extras-gated
tests (EML, KNB, context readers) never run in CI at all**.

The documentation is worse than the gap. `AGENTS.md` and `PARITY.md` row 30 both
say "the core-deps CI job runs the whole suite with neither extra installed,"
which reads as a dedicated core-deps job sitting *alongside* a normal one. There
is only the one job. So a claim of deliberate narrow coverage is describing an
accident, and the broad coverage it implies exists nowhere — the same shape as
#89, where a determinism guard was real and passing while only ever exercising
the shape the ontology happened to have.

**Fixed 2026-08-21** (metasalmonpy PR #12, merge `c13df83`, from
`ci/run-both-dependency-configurations`). `parity.yml`'s `python` job is now a
two-leg matrix — *core dependencies only* (`.[test]`) and *with `[eml]` and
`[context]` extras* (`.[test,eml,context]`) — running an identical step list,
and each leg **verifies its own dependency configuration before it runs
anything**: the core leg asserts `yaml lxml openpyxl pypdf xlrd` are absent,
the extras leg asserts they are present. That verification step is the part
worth copying: without it a typo in the extras list turns the second leg into a
second core-deps run, the extras-gated tests go back to skipping, and the job
stays green under a name describing coverage it had stopped providing. The
workflow carries its own retirement condition in a header comment, and
`PARITY.md` row 30 now describes what CI does, with the old overstatement kept
and marked as such.

The count moved with the suite: this item recorded 97 extras-gated tests when
found, the fix records 94. Neither figure is load-bearing and neither was
re-counted here.

*Retires when:* met — CI runs both dependency configurations and both documents
describe it. Nothing here is outstanding.

**#90 Every semantically annotated SDP either mirror writes fails
smn-data-pkg's strict publication validator.** `write_salmon_datapackage()`
attaches **seven** keys to each descriptor `schema.fields` entry —
`unit_iri`, `term_iri`, `term_type`, `property_iri`, `entity_iri`,
`constraint_iri` and `statistical_modifier_iri`
(`R/package-helpers.R:205-225`). `scripts/validate_package.py` builds the
expected field list with `descriptor_field_from_column()` — `name`, `title`,
`description`, `type`, plus `constraints` when required — and compares the
whole list with `!=` (`scripts/validate_package.py:917-925`), so **any extra
key is an error**.

**Reproduced 2026-08-21, end to end.** `create_sdp()` on the bundled 173-row
example, one measurement column annotated with `term_iri` / `property_iri` /
`entity_iri` / `unit_iri`, written with `write_salmon_datapackage()`, then
`python3 scripts/validate_package.py <pkg>` from a `smn-data-pkg` checkout on
`main`: `datapackage.json resource data/nuseds_fraser_coho.csv schema.fields
must match metadata/column_dictionary.csv-derived fields.` The same package
with the IRIs left blank does not raise that error, which is the whole
mechanism — the extra keys appear only once a measurement column is annotated
the way the SDP spec asks.

**metasalmonpy emits seven keys too, but not the same seven** — corrected
2026-08-21. Python's descriptor projection (`package_io.py:680-686`,
`:910-917`) ends in **`method_iri`** where R ends in
`statistical_modifier_iri`, because it still vendored sdp-0.2.0, whose
dictionary had a `method_iri` slot that sdp-0.3.0 deleted (see #75). So the
conclusion "not a parity divergence" survives — both mirrors fail this
validator, and no R↔Python comparison would surface it — but the premise
"identical keys" was wrong, and it mattered: whichever way #90 is decided,
Python's seventh key was a *separate* divergence that the S10 catch-up had to
close on its own.

**It did, and the premise is true again — re-measured 2026-08-24.** S10 chunk A
(2026-08-22) flipped the vendored bundle and the dictionary contract to
sdp-0.3.0 together, and the catch-up closed with metasalmonpy **0.4.0** on
2026-08-24. Python's descriptor projection now ends in
`statistical_modifier_iri` in both sites this item named
(`package_io.py:851-858` optional-key list, `:1110-1121` descriptor read, which
also deliberately declines the legacy `iAdopt:methodIri` key so an unmigrated
sdp-0.2.0 package keeps its binding until `migrate_sdp_methods()` moves it).
The surviving `method_iri` in `package_io.py` is in
`_collect_placement_iri_issues()` — the mirror of R's own placement validator,
which is *supposed* to name that field. So **both mirrors emit the same seven
keys and both still fail this validator for the same reason**, which is the
state this item's conclusion always assumed; #90 is now a single decision rather
than a decision plus a Python-side cleanup.

**The two readings are not evenly supported, and the item used to imply they
were.** The normativity claim behind "the validator is normative" does not
hold up:

- All 76 lines of `schema/sdp.rules.yaml` **never mention
  `validate_package.py`**. The only repo-wide references to the script are
  `README.md:90` and `docs/entrypoints.md:12`, both describing it as something
  to run, not as a normative authority.
- The published **v0.3 profile has zero `additionalProperties` constraints**
  (as does v0.2) — so the profile the packages actually declare already
  permits the keys.
- Frictionless Table Schema explicitly allows custom field properties, which
  is the standard the descriptor claims to follow.
- **No CI in any ecosystem repo runs the script** — `smn-data-pkg` has no
  `.github/` at all (#103), and neither metasalmon's, metasalmonpy's nor
  gcdfo's workflows invoke it.

`SPECIFICATION.md:80-96` says a descriptor must "include a field entry for
each matching row in `metadata/column_dictionary.csv`", which is a
completeness requirement; the "no extra columns" sentence beside it is about
**canonical metadata CSV headers**, not descriptor field keys.

**RULED 2026-08-24 (Brett), hub [Q3](questions.md): permit the keys.** *"Yes I
accept your recommendation."* It lands in the spec repo, as this item always
said it would: `SPECIFICATION.md` states that descriptor `schema.fields` entries
**may** carry the I-ADOPT keys, and `descriptor_field_from_column()` in
`scripts/validate_package.py` learns them so the whole-list `!=` comparison stops
rejecting every annotated package. Neither mirror stops projecting the keys.

**This is the larger of the two possible changes, and the ruling does not shrink
it.** An exact comparison is what lets the validator reject an unknown key at
all, so relaxing it means deciding *which* extra keys are legal — a vocabulary
question rather than a code one. **Derive the allowlist from
`column_dictionary.schema.json`**, which is what the accepted recommendation
said: a hand-written list in the script is a second place for the dictionary
contract to live, and it will drift from the first.

*Before the ruling this item said: "the evidence assembled here favours
permitting the keys; it does not settle it." The evidence was reframed during
the 2026-08-21 recon from "two defensible readings" to that one-sided form, and
the ruling was made on the reframed item — recorded in
[questions.md](questions.md)'s notes-on-framing section, because a reader of the
ruling alone cannot see it.*

Two things a decider should have, because neither is obvious from the defect:
this is **not** a parity question (both mirrors fail the validator, so no
R↔Python comparison could surface it), and it is **not urgent in the way a
validator failure usually is** — nothing is red today, because the only
fixture under test carries no IRIs and no CI runs the script at all. It bites
the first real annotated package.

*Retires when:* an SDP with a fully annotated measurement column passes
`scripts/validate_package.py` — under the permit-the-keys ruling, so the script
is the thing that changes — and metasalmonpy's seventh key matches R's.

**#91 `validate_salmon_datapackage()`'s issue system is a different mechanism
in metasalmonpy, not a smaller one.** R's
`.ms_collect_package_validation_issues()` (`R/package-helpers.R:1995-2381`)
tags every finding with one of **eight** `issue_type` values — `dataset`,
`tables`, `dictionary`, `codes`, `resource`, `columns`, `primary_key`,
`composite_intent` — each carrying `table_id`, `column_name` and `value`, and
collects **all** of them before `.ms_abort_package_validation_issues()` reports
the total and previews up to ten. Python
(`metasalmonpy/package_io.py:1593-1668`) has four unconditional
`raise ValueError` sites and no collector, so it stops at the **first**
structural problem with an untyped string: a package with three bad tables
reports one, and the loop never reaches the other two. Fixing that first error
reveals the second, which is the debugging experience R deliberately does not
have.

**Two corrections to how this is usually stated.** First, *R accumulates and
Python raises* is not quite it — R accumulates and **then also aborts**. The
`issues` tibble R returns to a caller is reachable only when it is empty
(`R/package-helpers.R:1682-1685`), so the difference is not return-versus-raise
but **how much of the truth one failed call tells you**: R's one abort names
every problem, typed; Python's names one, untyped. Second, the gap on `main` is
wider than the category count suggests — metasalmonpy 0.1.8 returns
`pd.DataFrame(columns=["message"])`, a frame whose *column set* does not match
R's five, so nothing populates it at all. The single `columns` category and
R's column set arrive only with **unmerged rung 3** (PR #10), which is also
where the divergence is self-documented in a source comment
(`package_io.py:1555-1562`) — honest, but a comment is not a register entry.

**No rung owns this and no register row covers it.** Verified older than the
0.1.6 parity claim: `package_io.py` was added 2026-02-06 in the initial commit,
six months before the 0.1.6 alignment, and the function has been revised at
0.1.6, 0.1.8 and rung 3 without the control flow being reconciled. Registered
now as parity-deviations **row 41**. Severity: silent — a caller inspecting
`issues` on 0.1.8 gets an empty frame and cannot distinguish "validated clean"
from "this mirror does not report that category".

*Log it before any rung's verification depends on issue counts* — that is the
concrete hazard. A milestone check of the form "both sides report N issues"
would pass vacuously against 0.1.8 and compare one category against eight
after rung 3. *Retires when:* Python collects rather than raises, emits R's
eight categories with R's five columns, and a differential fixture pins both
sides to the same issue set for the same broken package.

**RETIRED 2026-08-22 — S10 chunk D (metasalmonpy PR #20).** Every clause of the
retire condition is met and was measured, not asserted:
`_collect_package_validation_issues()` accumulates all eight typed categories
into R's five-column frame, the validator aborts once carrying the total, a
ten-message preview and the full frame as `.issues`, and the differential ran
seventeen single-defect corruptions of the shipped example plus one stacked
five-issue package against metasalmon `main` @ `9d8f125` with **every issue row
matching field-for-field across all five columns, message bytes included**
(pinned in metasalmonpy's `tests/test_validation_hardening.py`). The hazard this
item asked to be logged before it bit is **lifted** in the same change: both
sides now report the same issue set for the same broken package, so a milestone
check comparing issue counts or categories is finally meaningful. **This item
had no R half** — it was entirely a statement about metasalmonpy's validator —
so closing the Python side closes it outright.

**One correction to how this item described the defect, on the evidence of the
same differential.** "Stops at the first structural problem" and "a package with
three bad tables reports one" were true of five of the eighteen fixtures.
**On the other thirteen Python reported *zero* issues and returned normally** —
duplicate `table_id`s, ghost table references, non-unique primary keys,
primary-key NAs, unlisted code values, composite-intent violations and a
two-row `dataset.csv` all validated clean. The severity note above was right
that a caller could not tell "validated clean" from "this mirror does not report
that category", but it attached that to the empty `issues` frame; the checks
themselves were the larger part of it. Parity row 41 is corrected to the
measured state in the same pass.

**#89 ~~smn's flat-TTL generator was nondeterministic~~ — FIXED 2026-08-21**
(smn PR #29, extracted verbatim from draft PR #27's build half and merged to
`main`). Measured before/after on the same content: 8 runs → 3 distinct hashes
pre-fix (the count varies with the per-process hash seed — same defect), 8 → 1
post-fix, byte-equal to the committed artifacts. One nuance the measurement
surfaced: on `main`'s pre-#27 content the defect was **dormant** — stable by
luck, because `smn:` only enters predicate position with #27's terms — so the
full `smn:` prefix compaction (PR #27 decision 5's "big diff") arrives when the
terms do, while the mechanism is already on `main`. Original entry follows for
the record.

**~~#89 original~~ smn's flat-TTL generator was nondeterministic, and nothing would have
caught it.** Merging triples without binding the source prefixes left rdflib to
number predicate namespaces `ns1:`/`ns2:`/… in **hash-randomized** order. Eight
runs on `main` produced one hash; eight runs on a branch that used `smn:` and
`dwc:` in *predicate* position for the first time produced **four distinct
hashes**. `verify-flat-ttl` would have failed in CI with no source change behind
it — a flake with a real cause, which is the worst kind to debug. Found and
fixed while reworking smn PR #27; the fix also stopped smn's own namespace
rendering as `ns3:` in its own published `docs/smn.ttl`.

*Why it stayed hidden:* the defect only manifests when a term from a bound
prefix appears as a **predicate**, and until that PR every smn predicate came
from an imported vocabulary. A determinism guard that only exercises the current
shape passes right up until the shape changes. This is the **third** ordering
defect in a sibling repo with no equivalent of metasalmon's C-collation
contract — see #82 for the second. *Retires when:* smn carries a determinism
rule of its own, or the hub adopts one that spans the ontology repos.

**#82 gcdfo's WSP review-artifact generator is nondeterministic.**
`scripts/generate_wsp_composite_escapement_review_artifacts.py` produced three
different `.graphml` files in three consecutive runs on unchanged input —
unordered edge emission. This is exactly the defect class metasalmon's
C-collation contract exists to prevent, in a sibling repo that has no equivalent
guard. Worth fixing *and* worth asking whether gcdfo should carry a collation
rule of its own; a hub-wide contract that only one repo enforces is a contract
in one repo. **Still open 2026-08-17** — gcdfo carries it as an Active entry in
its own `docs/tech-debt.md` with the retirement condition stated there (two
consecutive runs producing byte-identical `.graphml`).

**#84 A "Resolved" tech-debt entry that silently un-resolved. FIXED 2026-08-17
in gcdfo PR #83.** gcdfo's `docs/tech-debt.md` listed "2026-03-15 — `make
ci`/`make docs-refresh` WebVOWL churn stabilized" under *Resolved*, but it had
been broken since the term expansion introduced the duplicate `xsd:gYear`
datatype nodes, and stayed broken until #82. The entry now reads "first attempt;
superseded", says the fix did not hold, names PR #78 as what replaced it and PR
#82 as what repaired it, and records *why nobody noticed for five months* — PR
#78 rewrote the Resolution text **in place**, so the log kept describing a live
implementation and left no seam where a reader could notice the substitution.
The repaired entry also gained a re-verification hook, which is what the
original lacked. **Not yet released**, exactly as #81: PR #83 merged after the
0.0.9 tag, so a consumer reading the tag still sees the misleading *Resolved*
entry.

Keep the lesson, not the instance: **a resolution claim decays exactly like a
suppression does.** "Resolved" with no re-verification hook is an assertion
about the past presented as a fact about the present, and it discourages the
next person from checking. An in-place rewrite of a resolution is worse than a
stale one — a stale doc invites the question, a rewritten one destroys it.

**#83 A stale definition fixture in `test-term-search.R:614`.**
`gcdfo:ConservationUnit` now reads "A group of **wild salmon** sufficiently
isolated…" per the WSP; the inline fixture still carries the old "A group of
fish sufficiently isolated from other groups...". Cosmetic — the value is a
ranking *input*, never asserted — so nothing fails. Recorded because a fixture
that quotes an external definition will keep drifting silently, and the fix is
to stop quoting it verbatim rather than to re-sync the string.

**#75 `create_sdp()` auto-applies `method_iri` with no `metadata/methods.csv` —
SUPERSEDED by sdp-0.3.0, not fixed as filed.** Every artifact this item names is
gone from `main`: the dictionary has no `method_iri` slot, the
`metadata/methods.csv` registry was removed, and `write_sdp_methods()`,
`validate_sdp_methods()` and `.ms_measurement_supports_procedure_slot()` no
longer exist in `R/`. `.ms_create_sdp_llm_auto_apply_roles()` returns
`c("variable", "property", "entity", "unit")` and the deterministic seeded path
can no longer write a method IRI there is no registry for. The S5 card and the
r-native-review execplan both still credit their slice 1/slice 2 with fixing it;
what actually removed the defect was S8's breaking change. Recorded rather than
deleted because "fixed by the slice that was going to fix it" is exactly the
marker that goes unverified.

The original entry, kept for the reasoning:

Reproduced. The docs state that "constraint and method assessments always remain
manual", which holds only on the `llm_assess = TRUE` path, where
`.ms_create_sdp_llm_auto_apply_roles()` returns exactly
`c("variable", "property", "entity", "unit")`. On the **default seeded** path,
`apply_semantic_suggestions(strategy = "top", roles = NULL)` maps all six roles,
gated only lexically by `.ms_measurement_supports_procedure_slot()`, whose regex
includes `method|protocol|procedure|gear|estimated|enumerat|…`.

A column named `enumeration_method` gets
`method_iri = "REVIEW: https://w3id.org/smn/EnumerationMethod"`, and
`metadata/methods.csv` is never created (`write_sdp_methods()` has **zero
callers** in `R/`).

It bites at the worst moment: `validate_sdp_methods()` — which requires a
registered row in that file — runs on the **KNB publication path**
(`R/knb-publication.R:392`), not in `validate_salmon_datapackage()`. So the user
accepts the suggestion, strips the `REVIEW:` prefix exactly as the package's own
guidance instructs, passes validation, and fails at deposit after the whole
review is done. No test asserts a positive auto-apply for `method` or
`constraint`; the nearest one is green only because its `water_level` fixture
misses both regexes.

*Gate:* a test asserting that a method-ish column name does **not** receive an
auto-applied `method_iri`. **Fixed in slice 1** of
`knowledge/plans/2026-08-11-r-native-review-and-editing.md` by restricting the
default seeded path's auto-apply roles to match the LLM path's — review surfaced
that deferring it made slice 1's own acceptance criteria unsatisfiable, since the
marker it leaves blocks strict validation.


**#77 The SDP asks for tidy data and enforced almost none of it. FIXED in
0.2.6, with one claim corrected.** The original entry said `MISSING METADATA:`
placeholders ship unflagged. **That was only half true**:
`.ms_collect_review_placeholder_issues()` already reported them as errors under
`require_iris = TRUE`. What was missing was the *default* mode, which returned
zero issues and said nothing — so a package looked clean while stating in its own
metadata that its metadata was missing. Only that half was added, as a warning;
the strict path remains the single error channel rather than gaining a duplicate.

The other two gaps were real as stated and are now closed:

- **`primary_key` uniqueness is checked.** It was declared in `tables.csv` and
  read by nothing that tested it, so a table could claim a key and ship
  duplicates — "each observation forms a row" going unverified. Now an error.
- **Value-like column names are detected.** Bare year-like names, or a shared
  stem with numeric suffixes, in three or more columns. A **warning, never an
  error**: the SDP may accept untidy data, it must simply stop implying it
  checked.

*Foundation for the method model.* Its placement rule asks "is the method
constant within each table?", which is only sound when a table is a coherent
observational unit — which is why #77 was sequenced ahead of the method work in
roadmap S8.

**#76 SMN and gcdfo model methods in different styles — DECIDED 2026-08-13,
smn side implemented.** **Ruled again 2026-10-23 ([Q73](questions.md)): both method
branches stay in gcdfo, gcdfo declares its own `gcdfo:EnumerationMethod`
(`skos:exactMatch smn:EnumerationMethod`) and types `:EstimateMethod`
`sosa:Procedure`; the crosswalk row "Based on Angling Catch" stays
`gcdfo:EnumerationMethod`. The open half described below is closed by
[dfo-salmon-ontology #89](https://github.com/dfo-pacific-science/dfo-salmon-ontology/pull/89),
not by a crosswalk retarget.** Brett ordered methods-as-SKOS ("migrate SMN methods
from OWL classes to SKOS concepts"); smn PR #22 migrated the six method
classes to `smn:MethodScheme` concepts (IRIs unchanged, instance-typed
`sosa:Procedure`), resolving the cross-repo pun.

**Half of the remaining code work rode S8 and half did not — check before
assuming this closed.** S8 shipped as 0.3.0 with the method-placement breaking
change, but **the metasalmon crosswalk retarget did not land with it**:
`R/nuseds-method-crosswalk.R` still emitted `gcdfo:` CURIEs on every row (45
occurrences and zero `smn:` when this was written, on 2026-08-17), so gcdfo
remains the de facto method source exactly as the entry below describes. That
is the open half, and it now belongs to no stream — S8 is closed. The history below is kept because the reasoning was
seductive and worth not repeating. Originally downgraded after review. The original entry claimed the
mismatch made the SDP rule unsatisfiable and broke SOSA consumers. **Both claims
were wrong**, and the correction is worth keeping because the reasoning was
seductive:

- *No package is unsatisfiable.* `validate_sdp_methods()`
  (`R/sdp-methods.R:444-483`) checks only that `method_iri` is an absolute IRI
  and is registered in `methods.csv`. It performs **no RDF typing check** — a
  gcdfo IRI satisfies the implemented rule.
- *No consumer breaks.* **True, and the reason originally given for it was false
  — corrected 2026-09-14.** The bullet read: *"`sosa:usedProcedure` has
  `rdfs:range sosa:Procedure`, so RDFS entailment **infers** its object to be a
  `sosa:Procedure`. Being simultaneously a `skos:Concept` is not inconsistent —
  there is no disjointness axiom between them. A reasoner gets a procedure."*
  **There is no such range, and therefore no such entailment.** Official SOSA
  declares `sosa:usedProcedure a owl:ObjectProperty` with
  `schema:rangeIncludes sosa:Procedure` — an annotation property carrying no
  inferential force, and chosen that way deliberately. The SSN specification's
  §3 lists it among the notable differences from SSN: *"the usage of the
  Schema.org `domainIncludes` and `rangeIncludes` annotation properties that
  provide an **informal semantics** compared to the inferential semantics of
  their OWL 2 counterparts."* Verified 2026-09-14 against the official ontology
  at `http://www.w3.org/ns/sosa/` and against smn's vendored copy at
  `ontology/imports/sosa.ttl`, which is byte-identical to it once sorted.

  What survives is the middle sentence, not the first or the last. Being both a
  `skos:Concept` and a `sosa:Procedure` really is consistent. But *"a reasoner
  gets a procedure"* is wrong: a reasoner gets nothing, because nothing types
  the object and nothing asks. **No consumer breaks because no consumer
  checks** — `methods_are_sosa_procedures` is one of **#48**'s three rules that
  are loaded and never executed. The conclusion is therefore correct and its
  support is the opposite of what was claimed, which is why this is corrected
  rather than left standing on a true answer: the premise is the part a future
  reader reuses, and reused it would argue that some *other* untyped method IRI
  is safe, which it is not. The ruling that governs this is **Q47** in
  [`knowledge/questions.md`](questions.md) (2026-09-14, Brett), which settles
  what **#106**'s rule text means and makes the reachability something a
  validator checks — precisely because no entailment supplies it.

What is actually true, and still worth a decision:

- SMN models methods as an **OWL class hierarchy** —
  `smn:FishLengthMeasurementMethod rdfs:subClassOf sosa:Procedure` — while gcdfo
  models the same domain as a **SKOS concept scheme** —
  `gcdfo:AerialSurveyCount a skos:Concept ; skos:broader :EnumerationMethod`.
- Those styles are not interchangeable for querying. `skos:broader` carries no
  subclass entailment, so "is this a kind of aerial survey?" answers differently
  depending on which vocabulary a term came from — and metasalmon routes between
  both.
- SMN's procedure hierarchy is **thin** (two `sosa:Procedure` subclasses) while
  gcdfo holds the domain content, so the class-based route finds almost nothing.
- metasalmon's NuSEDS crosswalks pointed at the gcdfo terms on 2026-08-11 (23/25
  enumeration, 22/27 estimate), making gcdfo the de facto source without that
  having been decided.

Separately: the rule's prose says `methods.csv` "records SOSA Procedure
resources", and nothing checks it — but `methods_are_sosa_procedures` has **zero
references in `R/`** and is one of the three never-executed rules. That gap
belongs to **#48**, not here.

*Gate:* a decision record naming which style is canonical for method concepts and
how the other maps to it, then a consistency check in both repos. No code change
is warranted until that decision exists — there is nothing broken to fix.

### Fixed in the development version (post-0.3.0)

**#88 The reproducibility-manifest validator is the one that never got its
dual-provenance half.** metasalmon accepted either implementation's provenance
for SSSOM and for measurement decompositions, but
`.ms_sdp_reproducibility_validate_manifest()` still required
`identical(generated_by, "metasalmon::write_sdp_reproducibility_manifest")`
plus a `metasalmon_version`, while metasalmonpy's validator already took both
writers. So the asymmetry ran one way: **a Python-written
`reproducibility/manifest.json` was rejected by metasalmon**, while an
R-written one was read fine by metasalmonpy. The honest-provenance ruling (PR
#43, register rows 11–12) had been applied writer-side to this artifact
without its read-side half — the same shape as the decomposition fix in PR
#44, one artifact later.

*Wider than the original item said.* `R/knb-publication.R:297` validates the
reproducibility manifest while planning a publication, so the defect blocked
KNB publication of any Python-written SDP, not only a direct
`validate_sdp_reproducibility_manifest()` call.

Fixed by giving the accepted writer set one owner rather than a third copy.
`R/provenance.R` holds the `generated_by` → version-field mapping, derived
from the bare function name so R's `metasalmon::` and Python's `.` calling
conventions are written once; all three validators now resolve their accepted
writers through it. The original item asked only that the reproducibility
validator accept both writers — three hand-maintained string lists is *how*
the ruling got applied twice out of three times, so consolidating them was the
part that stops it recurring. A deliberate exception is recorded at the SSSOM
site: it keeps a presence-only version check because metasalmonpy's `sssom.py`
asks exactly `provenance.get(version_key) is None`, and the two readers of one
artifact must accept the same manifests. That exception carries its own
retirement condition in `R/provenance.R`.

*An audit for a fourth one-sided site found none.* The package has exactly
three writer-provenance validate sites and three write sites; `written_by`,
`produced_by`, `created_by`, `producer` and `software` appear nowhere. The
other metasalmon-branded literals are write-only (UUID and fingerprint
preimage salts, user agents) or not identity gates at all — `.metasalmon-package`
is tested with `file.exists()` and its contents never compared.

*Proof:* `tests/testthat/test-reproducibility-manifest.R` validates a
metasalmonpy-provenanced manifest and keeps unknown generators, absent
versions, whitespace-only versions and a writer versioned under the *other*
implementation's field rejected; `tests/testthat/test-provenance.R` pins the
accepted set for all three artifacts and fails if any validator re-types a
writer literal instead of sharing it. Verified to fail on a build with only
the reproducibility validator reverted — the regression test errors and the
structural guard reports two re-typed literals. Verified end to end as well,
which is the thing the item was really about: metasalmonpy 0.1.8 wrote a
manifest over a tree R had written one for, R validated it, and the two
manifests were identical apart from the two provenance values. Registered as
parity-deviations **row 29**, whose retirement condition this discharges.

**#85 Four IRI validators shared one regex shape and two different answers.**
`^[A-Za-z][A-Za-z0-9+.-]*:[^[:space:]]+$` appeared in four places with the same
intent — reject an IRI containing whitespace — but `R/sdp-extension-helpers.R`
passed `perl = TRUE` while `R/eml-export.R` and `R/sssom.R` ran under TRE, and
PCRE and TRE do not agree on what `[[:space:]]` covers. Re-verified by running
both engines on R 4.5.2: `U+00A0` and `U+2007` agree (neither engine treats them
as whitespace, so both accept), but **`U+3000` IDEOGRAPHIC SPACE and `U+1680`
OGHAM SPACE MARK do not** — PCRE treats them as non-space, so the SDP-extension
validator accepted an IRI containing either while EML export and
`validate_sdp_sssom()` rejected the same string.

Fixed by dropping `perl = TRUE` from `.ms_sdp_extension_is_absolute_iri()`,
which makes it stricter rather than looser: RFC 3987 requires those characters
to be percent-encoded, so accepting them was the wrong answer, and rejecting
them was already what the other validators did. The direction mattered — the
alternative, converting the TRE sites to PCRE, would have silently invalidated
metasalmonpy's enumerated `R_SPACE_CLASS` and tripped row 28's own retirement
condition.

The shape now has one owner, `R/iri-predicates.R`, called by the SDP-extension,
EML and SSSOM validators. EML and SSSOM behaviour is unchanged; only the
SDP-extension answer moved. *Note the original item's fourth site was described
wrongly:* `R/measurement-decompositions.R` runs under **perl**, not TRE, and it
tests a narrower shape (`scheme://` or `urn:` only). Its ASCII whitespace class
is deliberate and mirrored character-for-character in Python, so it is
documented as a non-caller rather than folded in — three of four consolidated,
the fourth exempted with its reason recorded at the site.

*Proof:* `tests/testthat/test-iri-predicates.R` pins the per-character answer
for `U+0020`, `U+0009`, `U+00A0`, `U+2007` and `U+3000` (built with
`intToUtf8()`, because a literal U+3000 in a test file is exactly the invisible
thing at issue), asserts the SDP-extension validator and the *real*
`.ms_eml_supplementary_objects()` path agree on all five, and guards the shared
predicate against `perl = TRUE` being reintroduced. Verified to fail on a build
with only the extension site reverted. Found while reconciling the parity
register, where the mismatch showed up as a Python/R difference that turned out
to be an R/R difference.

*And is a Python difference after all.* Checking the register's claim that
"Python mirrors no such function" refuted it: `metasalmonpy/sdp_methods.py:95`
mirrors this exact helper and uses Python's `\s`, which matches neither R
engine. The fix **narrowed** that gap from 23 disagreeing codepoints to 8 rather
than opening it, so it needed no Python change to land — but the residual 8 are
now item **#86** and parity-deviations **row 33** (numbered 29 until 2026-08-17,
when metasalmonpy's 0.1.8 rows 29–32 claimed that number).

### Fixed in 0.2.5

**#73 Credential redaction missed qualified token names.** `dataone_token`
redacted; `dataone_test_token` and `DATAONE_TEST_TOKEN` did not. Captured HTTP
and provider errors are stored in returned tibbles and written to CSV, so this
leaked at rest. Fixed structurally — any qualified `*_token` name is covered, so
a credential named later needs no further patch — with a required prefix segment
so `token = 42` in prose is untouched.

**Both redactors are now one.** `.ms_knb_redact()` was a second implementation of
the same contract and is deleted; its callers use `.ms_redact_secrets()`, which
is strictly stronger (it also caught `x-api-key`, provider keys, and JSON forms
the KNB version missed). Two implementations of one security contract is how the
gap arose, and a test now asserts the deleted function stays deleted.

Unblocks roadmap **S3**. *Discharged 2026-08-22:* S3's environment registry
reads `dataone_test_token` as the test-node credential, so the redactor that
covered a token name nothing read now covers one the package actually uses.

### Open — the S2 correctness cluster

**These four were sitting under the "Fixed in 0.2.5" heading with no heading of
their own, so the file read as if they had shipped with #73. They have not**
(re-verified on `main` 2026-08-17); roadmap
[S2](sequences/s2-correctness-debt.md) is the stream that owns them and still
has no execplan.

**#53 `infer_column_role()` classifies 4-digit measurement columns as
`temporal`**, removing them from the entire semantic pipeline. Still live:
`.ms_values_look_yearish(col)` returns `"temporal"` on value shape alone
(`R/dictionary-helpers.R`, the role heuristic below the identifier checks).

*The metasalmonpy half, split 2026-09-24 as `B-240`, measured the same day* on
metasalmonpy `main` `e595752` (Python 3.11.15, pandas 3.0.5), loading
`dictionary.py` from a `git archive` extract. `infer_column_role()` types
`spawner_count` (the strings `"1850"`, `"2003"`, `"1999"`) and `escapement`
(int64 1850, 2003, 1999) `temporal`, and `_values_look_yearish()` is true for
both; an int64 column off the year range (185, 20003, 99) types `measurement`.
So the mirror has the same defect. **A different divergence sits beside it,
and it is not the one B-240 ports:** `_character_values()` renders through
`str()`, so a float64 column never looks year-shaped in Python. A float64
`NATURAL_ADULT_SPAWNERS` (1850.0, 2003.0, 1999.0) types `measurement` by that
accident, and `pd.read_csv()` on `BY,n / 2001,1 / ,2 / 2003,3` gives a float64
`BY` that types `attribute`. The B-53 run measured both first, on `3f8349a`,
and also measured `readr::read_csv()` on the same text giving a numeric `BY`
that R types `temporal`.

**#55 `apply_salmon_dictionary(strict = TRUE)` never errors on the common
coercion failures**, and the codes step silently `NA`s unlisted values. Still
live, and the mechanism is worth stating because it looks handled: the coercion
is wrapped in `tryCatch(..., error = ...)` whose handler *does* branch on
`strict` and `cli_abort`s — but `as.integer("abc")` and friends **warn and
return `NA`** rather than erroring, so the handler never fires for exactly the
failures the argument is supposed to catch. A `warning =` handler, not a
different message, is the fix (`R/dictionary-helpers.R`, the coerce-type block
in `apply_salmon_dictionary()`).

*R half fixed 2026-09-24 (hub item B-55).* The block now has a `warning =`
handler, the codes step warns about each unlisted value it blanks, and
`tests/testthat/test-edge-cases.R` covers both. Two of that file's tests had
pinned the defect and were rewritten to the documented contract. The
metasalmonpy half is owed as a port; see *What metasalmon 0.5.0 owes the mirror*
in [`parity-deviations.md`](parity-deviations.md). **What the fix does not
reach, measured on R 4.3.3:** a `warning =` handler only sees a coercion that
signals. `as.logical("yes")` returns `NA` silently, `as.Date(c("2020-01-01",
"abc"))` returns `NA` for the second value silently, and `as.integer("3.7")`
truncates to `3` silently, so all three still pass `strict = TRUE`. That is the
same defect class reached by a different mechanism, and the B-55 workpad records
it as a candidate item.

**#56 Semantic retrieval issues one serial `search_fn()` call per target** with no
deduplication of identical `(query, role, sources)` tuples. Still live: the
`purrr::map_dfr()` over `seq_len(nrow(targets))` in `suggest_semantics()` calls
`.ms_retrieve_semantic_target_candidates()` once per row
(`R/semantics-helpers.R`). Plus a cluster of smaller per-call costs listed in
the review (`term_search.R:341,1763,2190`, `semantic-suggestions.R:863,920`).

*R half fixed 2026-09-25 (hub item B-56).* `suggest_semantics()` now hands the
map `.ms_search_once_per_call(search_fn)`, which searches each distinct
`(query, role, sources)` tuple once for the life of the call and never keeps an
answer whose diagnostics name a source that did not answer.
`tests/testthat/test-semantic-retrieval-dedup.R` counts the calls. Measured on
R 4.3.3 with a counting `search_fn`: four tables carrying the same two columns
make 40 targets and 9 distinct tuples, and the calls fell from 40 to 9 while the
returned object, every attribute included, stayed `identical()`; the bundled
example package, whose 35 tuples are all distinct, still makes 35. The cluster
of smaller per-call costs above and the two LLM retry passes are not part of
it. The metasalmonpy half, filed 2026-09-25 as `B-243`, is owed as a port: its
`suggest_semantics()` makes 40 calls for the same 9 tuples on `main` `85ebbb0`.
See *What metasalmon 0.5.0 owes the mirror* in
[`parity-deviations.md`](parity-deviations.md).

**#57 Assorted smaller correctness items** carried verbatim from the review:
locale-dependent DataONE plan fingerprint inputs now fixed under #40, but
`dwc_dp_build_descriptor(validate = TRUE)` still discards its validation result
and does not declare its Python toolchain in `SystemRequirements`; `llm_top_n`
cannot widen the shortlist on the direct `suggest_semantics()` path;
`find_terms()` does not check `parallel::mclapply` worker failure; ICES helpers
error instead of degrading on a missing column; the composite-intent gate's
`optional_hint_fields` is inert.

*Re-measured 2026-09-25 by hub item B-57, on `main` `6675dae` under R 4.3.3;
the mirror on metasalmonpy `main` `f1f7230` under Python 3.11.15 and pandas
3.0.5.* All five still reproduced. Four are fixed and two are refiled: item 1
split into one of each. Every search, LLM request and `.safe_json()` call was
injected, so nothing left the machine.

1. **`dwc_dp_build_descriptor(validate = TRUE)`.** *The `SystemRequirements`
   half is fixed:* `DESCRIPTION` now names Python 3 and the `frictionless`
   Python package, as optional. *The validation-result half is refiled as
   **B-300**, which needs Brett.* With a stub interpreter whose validator prints
   a failing report and exits 1, the call printed the report and returned the
   descriptor with no attribute. The only signal was R's own `system2()`
   warning that the command `had status 1`. The `python3` on the measuring
   machine has no `frictionless` module, and it produced the same outcome
   exactly, so "not installed" cannot be told from "invalid". Two more things
   stand in the way of a plain "abort when invalid" fix. First, the descriptor
   is validated from `tempfile(fileext = ".json")` in R's session temp
   directory, and Frictionless resolves a local resource path relative to the
   descriptor. So `occurrence.csv` would be looked for in the temp directory
   and would never be found there. That is Frictionless's documented rule and
   was not measured, because `frictionless` is not installed here and
   installing it is a network call. Second, the table schemas are URLs on
   `raw.githubusercontent.com`, so validation needs the network. Acting on the
   result without the path fix would turn a report nobody reads into an abort
   for every relative path. The questions for Brett: should an invalid report
   abort, as `read_sdp_reproducibility_manifest(validate = TRUE)` does on a
   failed check, or warn and return? And which directory should relative paths
   resolve against? The recommendation is to abort, and to resolve against
   `dirname(output_path)` when it is given and the working directory otherwise.
   metasalmonpy's `dwc_dp_build_descriptor(validate=True)` also discards the
   report: with a fake `frictionless` reporting invalid, it returned the
   descriptor with no warning. Without `frictionless` it returned silently.
2. **`llm_top_n` on the direct `suggest_semantics()` path. Fixed.** An injected
   `search_fn` gave eight candidates per role. With the defaults, the direct
   call kept 3 per role and its first review request named 3, while
   `infer_dictionary()` kept and showed 5. After the fix both keep and show 5.
   metasalmonpy's direct call shows the LLM 3 as well, and the port is
   **B-302**.
3. **`find_terms()` and `parallel::mclapply` worker failure. Fixed.** With
   `ols` and `nvs` mocked and the `nvs` worker killed by `SIGKILL`, the result
   had no `nvs` diagnostic row and `.ms_search_failed_sources()` returned
   nothing. The only warning was `mclapply()`'s own, and the result was cached.
   With an error escaping `run_source()` in that worker, the search aborted
   with `$ operator is invalid for atomic vectors`. After the fix both record
   `nvs` with `status = "error"` and give the *did not answer* warning, and
   nothing is cached. metasalmonpy searches its sources one after another, so
   it has no worker to fail.
4. **ICES helpers on a missing column. Fixed.** A response with no
   `longDescription` aborted both find helpers with *Column `longDescription`
   not found in `.data`*. An empty array and a failed request aborted them on
   `key`, and `ices_codes()` aborted on a response with no `key`. metasalmonpy
   returned the match, or an empty frame, in every one of those cases, so R
   moved to match it. What remains is not #57's: an empty result from any ICES
   helper, in either package, cannot say whether ICES answered. That is a
   candidate with no item.
5. **The composite-intent gate's `optional_hint_fields`. Refiled as
   **B-301**, which needs Brett.** Any reading under which `source_name` alone
   stops failing a package narrows a validator, and HUB.md reserves that to
   him (class 6). A package with no `cu_timeseries` table, and with
   `source_name = "Composite of three weir counts"` in `dataset.csv`, fails
   validation with *Explicit composite route intent detected in source_name*.
   Without that column it validates with 0 issues. There are three readings.
   (a) An optional hint field never fires the gate on its own: it only adds
   context to a hint field that fires. This is recommended, because the gate's
   own message calls what it detects "explicit" intent, and free text is not
   that. (b) Optional hints count only when the package has a `cu_timeseries`
   table, which is where the WSP signal is read from. (c) `source_name` is
   dropped from the gate. metasalmonpy's `_collect_composite_hint_values()`
   merges the two lists the same way.

### Open — the 2026-08-21 example-and-validator recon

**Every item below was reproduced by executing the tools, not by reading
them**, and the reason is worth stating once for the group: each one is
invisible to `devtools::test()` on `main`, and #100 is why. The package ships
two examples, ships a validator, and never points the second at the first.

**#95 `create_sdp()` writes `codes.csv` rows for columns its own
`infer_column_role()` typed `attribute`, and the spec requires `categorical`.**
On the bundled 173-row example this is **22 of the 27** errors
`scripts/validate_package.py` reports, one per `codes.csv` row across **six**
columns — `AREA`, `SPECIES`, `RUN_TYPE`, `ESTIMATE_METHOD`,
`ESTIMATE_CLASSIFICATION`, `ESTIMATE_STAGE`:

```
metadata/codes.csv row 2 targets a non-categorical or unknown column:
  ('dataset-1', 'nuseds_fraser_coho', 'AREA').
```

The other five errors are the four blank measurement IRIs and the placeholder
license, both of which `create_sdp()` announces on the console. These 22 it
does not announce — it emits `column_role = "attribute"` in the dictionary and
code rows for the same column in the same call, prints "Dictionary validation
passed", and hands back a package that is internally inconsistent by the
spec's own rule. The count scales with the data, not with
the defect: the same call on the 30-row example produces **157** of these
across **14** columns, because that file has more free-text columns. Six and
22 are properties of one example, the mechanism is the durable part.

Which side is wrong is a real question — `infer_column_role()` typing an
enumerable string column `attribute`, or `create_sdp()` seeding codes for
non-categorical columns — and it is close to #53, which is the same heuristic
mis-typing a different column shape. *Retires when:* `create_sdp()` on both
bundled examples produces no `targets a non-categorical or unknown column`
error, under whichever of the two is corrected.

**Which example this bites first is now ruled.** Brett promoted the **173-row**
`nuseds-fraser-coho-2023-2024.csv` to gold standard on 2026-08-24
([Q4](questions.md)), so the **22 errors across six columns** are the ones
standing between S12 and stage 1 of its finish line; the 30-row sample's 157 are
a speed fixture's problem and rank behind them. The retirement condition still
names **both** examples deliberately — fixing the generator fixes both, and a
fix that only cleaned the promoted file would be a fix to the data, not to the
defect.

**#97 `detect_semantic_term_gaps()` returns zero gaps when the search returned
zero candidates** — it is structurally blind to precisely the case a term
request exists for. Both entry paths short-circuit on empty input:
`R/term-request-helpers.R:109-110` returns `.empty_term_gap_result()` when
`suggestions` and `assessments` are both empty, and `:206-208` does the same
when `suggestions` is empty and no assessment carries `request_new_term`.

Verified 2026-08-21 with a `search_fn` returning zero rows for a column
described as a concept with no ontology term: `suggestions = 0`,
`gaps = 0`, and the console says *"No semantic suggestions found for missing
semantic metadata."* — which reads like a clean result. A gap is currently
detectable only when retrieval found *something* and it was judged
insufficient; a term that no vocabulary contains at all produces silence. That
inverts the pipeline `AGENTS.md` describes (`detect_semantic_term_gaps()` →
`render_ontology_term_request()` → `submit_term_request_issues()`), whose
whole purpose is surfacing terms that do not exist.

*Retires when:* a target with an unfilled required IRI field and zero
candidates appears in the gap result, with a `gap_detection_basis` that
distinguishes "nothing found" from "found and rejected", and a test pins it.

**FIXED in the development version, 2026-08-21** (branch
`fix/2026-08-21-recon-defects`), exactly per the retire condition:
`suggest_semantics()` attaches its discovered targets as a `semantic_targets`
attribute, and `detect_semantic_term_gaps()` reports any target with no
retrieval evidence at all as `gap_detection_basis = "no_candidates"` —
distinct from `llm_request_new_term` ("found and rejected"). Checked before
`min_score` filtering so a below-threshold candidate still counts as found;
the explicit-`suggestions` path keeps its historical behaviour; the 33-column
row contract is unchanged. Tests in `test-term-request-helpers.R`, verified
RED first (gaps = 0 for the zero-candidate column). **metasalmonpy has the
same defect, measured 2026-08-21**: the identical reproduction returns 0 gap
rows and no `semantic_targets` attribute exists there — S10 catch-up work.
**Mirror half discharged 2026-08-22** (metasalmonpy PR #16, S10 chunk B):
`suggest_semantics()` attaches `semantic_targets` and
`detect_semantic_term_gaps()` reports any target with no retrieval evidence
at all as `gap_detection_basis = "no_candidates"` — per target, not per
column, checked before `min_score`, the explicit-`suggestions` path keeping
row-in/row-out — differential-matched against metasalmon `main` (`9d8f125`)
including the `no_candidates`/`candidate_gap` split and the role filter.
Both halves are now closed; nothing remains open under this number.

**#98 The shipped 30-row example and its bundled dictionary fail
`validate_salmon_datapackage()` in both modes.** Writing
`inst/extdata/nuseds-fraser-coho-sample.csv` with the bundled
`dataset.csv` / `tables.csv` / `column_dictionary.csv` / `codes.csv` and
validating it aborts with 2 structural issues at `require_iris = FALSE` and
again at `require_iris = TRUE`:

```
Table 'nuseds_fraser_coho' column 'START_DTT' declares value_type 'date'
  but 14 values did not satisfy it (unparseable as that type):
  06-NOV-01, 03-NOV-18, 07-OCT-16.
```

The CSV stores Oracle `DD-MON-YY` dates as NuSEDS exports them; the bundled
dictionary declares `value_type: date`. The strict spec validator rejects the
same 28 values plus the `FULL_CU_IN` codes that the bundled `codes.csv` does
not enumerate. So the artifact the docs hand a new user as the fastest
walkthrough does not pass the package's own final gate. Note the *fuller*
173-row example does not have this defect — `data-raw/` converts `START_DTT`
and `END_DTT` to ISO there — which is why this survived: the two examples
disagree and only one is exercised.

Two defensible resolutions and they are not equivalent: declare the two
columns `string` in the bundled dictionary (honest about NuSEDS bytes,
loses the date semantics), or convert the sample CSV to ISO as the fuller
example already does (changes a file kept "unchanged for backwards
compatibility"). *Retires when:* both bundled examples pass
`validate_salmon_datapackage()` in both modes, pinned by the test #100 asks
for.

**FIXED in the development version, 2026-08-21** (branch
`fix/2026-08-21-recon-defects`). The data was converted, not the dictionary:
`date` is the correct declaration for `column_role: temporal` columns, the
fuller example's derivation already converts the same columns, and retyping
them `string` would teach discarding date semantics. The 28 values were
converted with the same `%d-%b-%y` parse the temporal inference uses (century
pivot verified: `03-DEC-97` → `1997-12-03`); every other byte is unchanged,
and the DD-MON-YY parsing test now carries an inline Oracle-format fixture so
that coverage survived. The 30-row example now passes **both** modes — its
last strict blocker, a blank `tables.csv$observation_unit_iri`, was filled
with the released, resolving `smn:EscapementEstimate` during the #100 work.
The retire condition is met in the only form the examples support: the
fuller example is a documented *starter* whose strict failure is by design,
and the #100 tests pin it exactly. The "unchanged for backwards
compatibility" README note is replaced by a dated conversion record.
metasalmonpy, measured 2026-08-21: ships the same DD-MON-YY sample, but the
failure does not reproduce there because **its validator does not enforce
`value_type: date` parsing at all** — a validator-parity divergence for S10 —
and its bundled `column_dictionary.csv` is corrupt as shipped (unquoted
description commas shift two rows; pre-0.3.0 `method_iri` header).
**Both metasalmonpy halves are now discharged (2026-08-22):** S10 chunk A
(PR #14) replaced the bundled dictionary with a byte-copy of metasalmon `main`,
taking the corruption and the stale header with it, and S10 chunk D (PR #20)
made `value_type: date` a structural `columns` issue that aborts rather than a
mismatch reported in a side-channel frame while the call returned normally.

**#99 Two IRIs that 404 ship in `inst/extdata/column_dictionary.csv`, and two
sibling repos copy them.** `https://w3id.org/example/salmon#AbsoluteSpawnerAbundance`
and `https://w3id.org/example/salmon#WildOriginConstraint`, both **HTTP 404**
when fetched 2026-08-21 (`https://w3id.org/smn/Abundance` in the same file
returns 200, so the check is discriminating). The same two values are in
`metasalmonpy/data/column_dictionary.csv` and
`smn-data-pkg/examples/minimal-example/metadata/column_dictionary.csv` —
the ecosystem's three "here is what a good dictionary looks like" artifacts
all carry unresolvable IRIs under a namespace nobody owns.

They are recognisably placeholders, which is the problem: `REVIEW:` is this
package's marker for an unfinished IRI and strict validation rejects it, while
a plausible-looking `w3id.org` IRI passes every check the package has. Two
routes and they are not the same kind of work: make them visibly fake (a docs
fix), or mint real terms for an absolute spawner abundance and a wild-origin
constraint — which is an ontology question for `smn`, and belongs in the gap
register before it belongs in a CSV. *Retires when:* every IRI in the three
shipped example dictionaries resolves, and a network-gated test asserts it.

**FIXED for this repo's dictionary in the development version, 2026-08-21**
(branch `fix/2026-08-21-recon-defects`) — a third route the item did not list:
the terms needed no minting because released equivalents already exist.
`term_iri` → `gcdfo:SpawnerAbundance` (`owl:Class` in the gcdfo 0.0.9 release
artifacts; `term_type` corrected `skos_concept` → `owl_class`) and
`constraint_iri` → `smn:NaturalOrigin` (released `skos:Concept`, "born and
reared in the wild"), both verified resolving before use. `property_iri` was
deliberately left as `smn:Abundance` so open question Q9 is not prejudged;
the term slot holding the most specific released concept is defensible under
either Q9 answer. The network-gated test
(`test-example-iri-resolution.R`) fetches every unique IRI document across
all four shipped example metadata files, verified RED with exactly
`https://w3id.org/example/salmon (404)`. **The other two repos remain**:
metasalmonpy's `data/column_dictionary.csv` carries the same two 404 IRIs
(plus corrupt rows and the stale header — measured 2026-08-21), and
smn-data-pkg's minimal example carries them per the evidence above. The item
stays open for those two dictionaries.

**#100 No test round-trips either bundled example through a validator.**
`grep` over `tests/testthat/` finds twelve references to the example CSVs and
not one of them calls `validate_salmon_datapackage()` on a package built from
them; none calls the spec validator at all. `test-package-helpers.R:525-544`
comes closest — it runs `create_sdp()` on the 30-row sample and then asserts
two inferred `temporal_*` strings and one file's existence.

This is the reason #95, #96 and #98 were all invisible to a green suite, and
it is the same lesson the 0.2.0 pass recorded at the top of this file ("the
suite … never round-trips a package through its own validator") arriving a
second time in a place the earlier fix did not reach. A test that builds each
example and validates it would have caught three of the items in this section
on the day they were introduced.

*Retires when:* a test creates a package from each bundled example and asserts
`validate_salmon_datapackage()` passes in both modes; the spec-validator leg
may be network- or dependency-gated, but the R leg must not be.

**FIXED in the development version, 2026-08-21** (branch
`fix/2026-08-21-recon-defects`). `test-example-round-trip.R` builds a package
from each bundled example and validates it, no network or optional deps
needed: the 30-row example must pass **both** modes with zero issues (its
last strict blocker, blank `tables.csv$observation_unit_iri`, was filled with
the released `smn:EscapementEstimate`), and the 173-row starter must pass
lenient and fail strict with *exactly* its one documented failure
("Measurement columns require term_iri; missing in rows 8."), so drift in
either direction is caught. Also caught in passing: the shipped `codes.csv`
declared 9 header columns over 8-field rows (26 parsing problems per read);
repaired, and a well-formedness test now covers every shipped example CSV.
The spec-validator leg was not added — the R leg was the mandatory half.
metasalmonpy, measured 2026-08-21: it has no example round-trip test either,
and one would fail immediately on its corrupt bundled dictionary — S10 work.
**Discharged 2026-08-22 by S10 chunk D (PR #20):**
`tests/test_example_round_trip.py` builds an SDP from the shipped example and
validates it in both modes — strict pinned to **zero** issues, lenient pinned to
silence — with a well-formedness gate over every shipped metadata CSV. One
asymmetry, not a gap: metasalmon pins its fuller 173-row example to one known
strict failure, and that example is not shipped in Python (parity row 46, open),
so the tiny example's zero-issue pin is the whole gate there.

**#101 `ESTIMATE_CLASSIFICATION` has no crosswalk, and the terms it needs are
released.** `R/nuseds-method-crosswalk.R` covers `ENUMERATION_METHODS` and
`ESTIMATE_METHOD`; `ESTIMATE_CLASSIFICATION` appears **nowhere in `R/`**. The
bundled 173-row example's values are `TRUE ABUNDANCE (TYPE-1)`,
`RELATIVE ABUNDANCE (TYPE-3)`, `(TYPE-4)`, `(TYPE-5)` and
`NO SURVEY THIS YEAR` — they name the type in the string — and
`gcdfo:Type1`–`gcdfo:Type6` are `skos:Concept`s under `gcdfo:EstimateType`
in the **released** gcdfo 0.0.9 (`gcdfo:Type1` is labelled "Type-1, True
Abundance, high resolution").

**This is a wiring gap, not an ontology gap**, and the distinction is the
point: it must not be filed as a term request. The terms exist, are released,
and are labelled to match. Only `NO SURVEY THIS YEAR` may need a decision — it
is an absence-of-observation marker rather than an estimate type, and mapping
it to a `Type` concept would be wrong. *Retires when:*
`nuseds_estimate_classification_crosswalk()` (or an equivalent) maps the five
observed values, `create_sdp()` wires it as it wires the estimate crosswalk,
and the disposition of `NO SURVEY THIS YEAR` is recorded rather than guessed.

**FIXED in the development version, 2026-08-21** (branch
`fix/2026-08-21-recon-defects`), per the retire condition:
`nuseds_estimate_classification_crosswalk()` maps the observed values from
both bundled examples plus `TYPE-2` (completing the released Hyatt series)
onto `gcdfo:Type1`–`Type6`; `NO SURVEY THIS YEAR` is recorded as `NA` with
its absence-marker rationale, `UNKNOWN` stays `NA` as an administrative
label, and the two `RELATIVE: … MULTI-YEAR METHODS` values link at scheme
level (`gcdfo:EstimateType`), the estimate crosswalk's own convention for
`Cumulative CPUE`. Wired at the same call site as the estimate crosswalk via
a shared prefill engine (`.ms_prefill_legacy_code_terms()`), added to
`collation_sensitive_fns`, verified RED first. metasalmonpy, measured
2026-08-21: no classification crosswalk exists there — and neither crosswalk
it *does* have is wired into its create_sdp path at all (see #102's note).
**Mirror half discharged 2026-08-22** (metasalmonpy PR #16, S10 chunk B):
`nuseds_estimate_classification_crosswalk()` ported with the same recorded
non-mappings (`NO SURVEY THIS YEAR` and `UNKNOWN` stay `NA`) and the
scheme-level multi-year rows, wired through the ported shared prefill engine;
the crosswalk frame matched R's value-for-value **and column-and-order
exact** against metasalmon `main` (`9d8f125`). Both halves are now closed.

**#102 "Fence" is in the crosswalk `create_sdp()` does not use.**
`nuseds_enumeration_method_crosswalk()` maps `"Fence"` → family `FS` →
`gcdfo:FixedSiteCensusManual`. The only crosswalk `create_sdp()` actually
wires is `nuseds_estimate_method_crosswalk()`
(`R/package-helpers.R:1897`, the sole reference to either function outside
their own file), and that one has no `"Fence"` row — its `FS` family is
`Fixed Site Census` / `Resistivity Counter` / `Video Counter`. So a NuSEDS
column recording `Fence` gets no `term_iri`, and the crosswalk that would have
supplied one is exported, documented, tested and unreachable from the package
path.

Whether `"Fence"` belongs in the estimate crosswalk is not obvious — it is an
enumeration method, and NuSEDS files record it under `ENUMERATION_METHODS` —
so the real gap is that `create_sdp()` reads only one of the two columns.
*Retires when:* `create_sdp()` applies the enumeration crosswalk to
`ENUMERATION_METHODS` values as it applies the estimate crosswalk to
`ESTIMATE_METHOD`, with a test that a `Fence` code row gets its IRI.

**FIXED in the development version, 2026-08-21** (branch
`fix/2026-08-21-recon-defects`), by wiring, not by row — `Fence` is an
enumeration (field) method and adding it to the estimate crosswalk would have
misfiled it. `.ms_prefill_legacy_enumeration_method_code_terms()` rides the
shared prefill engine and matches on the word `enumeration` alone, because
NuSEDS names the column in the plural (`ENUMERATION_METHODS`) and a
`\bmethod\b` test can never match "methods" — a `c("enumeration", "method")`
rule would have been silently dead, the same shape of failure the role-hint
layer teaches. Test: a `Fence` code row gets `gcdfo:FixedSiteCensusManual`,
explicit IRIs win, combined values ("Stream Walk, Other") stay blank;
verified RED first. **metasalmonpy's exposure is broader, measured
2026-08-21**: its two crosswalks are data-only exports referenced nowhere
else — Python wires NO crosswalk into its package path, not even the estimate
one R has wired all along, and `PARITY.md` records no such difference, which
is itself a mirror-contract violation to resolve in S10.
**Mirror half discharged 2026-08-22** (metasalmonpy PR #16, S10 chunk B): the
shared prefill engine is ported (`package_io._prefill_legacy_code_terms`,
mirror of `.ms_prefill_legacy_code_terms`) with all three wrappers —
estimate method (the pre-existing gap), classification (#101), and
enumeration, matching on `enumeration` alone for the same plural-header
reason as R — wired at the same point in the artifact path (after codes
settle, before semantic seeding; explicit caller IRIs never overwritten),
with identical `term_iri` fills against metasalmon `main` (`9d8f125`). The
previously unregistered wired-nothing divergence is now **parity-deviations /
`PARITY.md` row 47**, a permanent record with no retirement condition. Both
halves closed.

### The 2026-09-15 fleet findings

**Thirteen findings from a night of parallel agent runs on 2026-09-15, each
reproduced rather than read.** Eleven are defects and are below; **two are
questions and live in [`questions.md`](questions.md)** as `Q49` and `Q50`, which
is the only file that indexes a decision only Brett can make. They are headed by
their **queue id** rather than by a `#N`, because they are new items and carry no
legacy backlog number: `#120` is the last number this file issued, and inventing
`#121` upward would create a second numbering nobody reconciles. **State is not
here.** Whether one of these is icebox, ready, claimed or done lives in
`queue/items/`, which is the only home for that fact; this section is the
evidence each item's `evidence:` pointer resolves to. **The heading above says
nothing about state on purpose**, and the older `Open — …` headings further up
this file are the pre-queue convention rather than the one to copy: a heading
reading `Open` is a second copy of eleven items' state, it goes stale the moment
any one of them moves, and nothing checks it. *Retires when:* those older
headings are relabelled too, at which point this note is no longer telling a
reader why the neighbours differ.

**Four of the eleven are the guard rule failing in `AGENTS.md`'s own words, and
none of them was looked for.** Three are one defect in three costumes — *a step
that reports success over a failed write* — found in two repositories and two
toolchains by two agents who could not see each other: `B-149` and `B-150` in
gcdfo's `Makefile` and its `pre-commit` hook, and `B-155` in this repository's
CI toolchain install, where `install.packages()` reports a failed download as a
warning and the step goes green. The fourth, `B-159`, is the adjacent shape —
*an instruction that reads as enforced and is not* — and it is in `AGENTS.md`
itself, which is where the rule is written. `AGENTS.md` names the class from a
single 2026-08-16 observation; four more in one night is the measurement that
says it is endemic rather than anecdotal, and that is worth more than any one of
the four on its own.

**`B-149` gcdfo's `prepare-import-catalog` prints a success mark over a failed
catalog write.** The recipe has no `set -e` and both of its branches end in
`echo "✅ ROBOT catalog maps smn import to …"`, so the mark prints whatever the
redirection did. Reproduced 2026-09-15 by making the write target a directory so
the real `printf > $(ROBOT_CATALOG)` fails: the sibling-present branch printed
one `cannot create … Is a directory`, the pinned-commit branch printed two (it
redirects twice), both then printed the success mark, and `make` exited **0**
both times.

Every ROBOT target consumes `ROBOT_CATALOG` — `quality-check`, `reason`,
`convert`, the SPARQL lint, the module check — so a truncated or absent catalog
silently changes how the `smn` import resolves, and the build that follows is
reasoning over a different graph than the one the author thinks. Nothing says
so. The recipe is one of **21** `echo "✅` sites in that Makefile against **2**
`set -e`, which is why the retirement condition asks for a sweep and not for the
one recipe: fixing the instance and leaving the pattern is how this class
survives.

This is exactly the defect class `AGENTS.md` records against 2026-08-16 — *"a
`make` recipe whose missing `set -e` printed a success mark over a crashing
script"* — in the same repository, a month later, in a recipe the earlier fix
did not reach. The Makefile even carries the lesson in a comment on
`ci-sync-artifacts`: *"No `|| true` here: a `git add` that fails must not print
a success mark over the failure, which is the same fault this target's own
`make ci` dependency was fixed for."* One recipe learned it; twenty did not.

*Retires when:* the recipe fails the build when any command in it fails, its
success mark prints only after the catalog file exists and is non-empty, a
deliberately broken write makes `make` exit non-zero, and a sweep confirms no
other recipe in that Makefile prints an unconditional success mark.
`dfo-salmon-ontology` is not solo under `HUB.md`, so the deliverable is a patch
and its pull-request text shown to Brett in chat, never a push.

**`B-150` the gcdfo `pre-push` hook cannot fail, and throws away the artifact
`make ci` just rebuilt.** Two defects in one 589-character `entry:` line, and
naming only the first would leave the second looking like the fix.

The `ontology-ci` hook in `.pre-commit-config.yaml` runs a `bash -lc` chain that
ends `…; make ci; git checkout -- docs/webvowl/data/ontology.json || true`. The
chain's exit status is the status of its **last** command, and that command is
guarded by `|| true`.

1. **The gate is inert.** Demonstrated 2026-09-15 with the same shape: `bash -lc
   'make definitely-not-a-target; git checkout -- README.md || true'` exits
   **0**. So a failing `make ci` does not fail the push, and never has. This is
   the half the item's severity rests on.
2. **The `git checkout --` discards a real result.** It fires on success exactly
   as it fires on failure, and the hook's `files: ^ontology/dfo-salmon\.ttl$`
   restricts it to pushes that changed the canonical ontology — precisely when
   `make ci` *should* have regenerated `docs/webvowl/data/ontology.json`, since
   `ci` runs `docs-refresh` which runs `docs-widoco`. That repository's own
   `ci.yml` then rejects **any** uncommitted change left after `make ci` across
   the worktree, so the hook locally destroys the regeneration CI is about to
   demand.

Half 2 is a churn suppressor that outlived its cause and carries no retirement
condition — the failure `AGENTS.md`'s guard rule names. Its rationale is the
2026-08-16 entry in that repository's `docs/tech-debt.md`, which says to run
`git checkout -- docs/webvowl/data/ontology.json` **before retrying a failed
docs build** — a manual recovery step, not an unconditional one on every push.
`B-0`'s trap restores the pre-run bytes on failure, so when it lands the
remaining rationale is gone.

Same shape as **`B-44`** ("the gcdfo validation layer is inert") one layer up:
there the SHACL shapes and competency queries are loaded and bind nothing, here
the gate is wired and can only pass. In both, green means nothing and reading
the configuration alone tells you nothing is wrong.

*Retires when:* a failing `make ci` turns the push red, demonstrated with a
deliberately broken ontology; and the trailing `git checkout --` stops
discarding the artifact, landed after `B-0` or with a recorded reason it is safe
without it. Not solo: patch and pull-request text in chat, and a local ROBOT and
Java toolchain to demonstrate either half.

**`B-151` the printed `accept_suggestion()` call is ambiguous for a measurement
column with a code list.** The console prints the exact call the user pastes,
and `R/review-console.R`'s own header says why that makes the printed call
load-bearing: *"A printed call that does not parse, or that names a column that
does not exist, is the defect this feature could most easily ship with."* This
is that defect, in the one shape the design's resolution step does not catch.

`.ms_review_call_args()` computes the minimal argument set *by resolving it*,
escalating from `(column, role)` to `table` and then to `code_value` while the
match is ambiguous. The escalation cannot rescue a column-level slot, because it
appends `code_value` **only when the row it is printing has one** — and
`.ms_review_match_slot_rows()` leaves `code_value` unconstrained when it is not
passed, so the absent value matches every code row rather than only the rows
with no code.

A **measurement** column carrying a code list produces exactly that collision: a
column-level `entity_iri` target (role `entity`, no code value) from
`.ms_semantic_discover_targets()`'s role map, and a `codes.csv` `term_iri`
target per code (role `entity`, with one) from the
`c("constraint", "entity", "method")` role set a measurement parent gives its
codes.

Reproduced 2026-09-15 on a three-slot review — one column-level `entity` slot
and two code-level `entity` slots on the same column and table:

```
printed for the column-level slot:
  accept_suggestion(review, "gear", "entity", rank = 1, table = "t")
that call resolves to: 3 slots
```

```
That column and role match more than one review slot.
i Add one of these arguments to say which:
* table = "t"
* table = "t", code_value = "SEINE"
* table = "t", code_value = "TRAP"
```

**The abort's own disambiguation list is no help**, which is the part that makes
this worse than a bad error message: every option it offers either repeats the
`table` the call already carries or names a code value, so *none of the three
selects the column-level slot*. A user who does what the message says cannot
reach the slot at all.

Reachable from the real pipeline rather than only from a hand-built frame, and
metasalmon 0.5.0's own tests miss it. **It affects both implementations** — the
Python spelling is `_review_call_args()` / `_match_slot_rows()` — so the mirror
half is owed in metasalmonpy in the same shape rather than as a parity row. It
is one line on each side. metasalmonpy PR #28 pinned it as
`test_a_column_level_slot_sharing_a_role_with_its_codes_is_still_ambiguous`,
with its retirement condition in the docstring, so it is visible rather than
latent; that pin is the evidence trail and it un-pins when this lands.

*Retires when:* the printed call for a column-level slot constrains `code_value`
explicitly (or the matcher reads an absent `code_value` as "no code value"
rather than as unconstrained) so it resolves to exactly one slot; a test covers
a measurement column with a code list in both implementations; and the
metasalmonpy pin is removed in the same change.

*Split 2026-09-24 (`queue/README.md`, corollary 2):* `B-151` keeps the
metasalmon half and `B-242` is the metasalmonpy half, which carries the Python
fix, its test and the pin's removal. The item files hold each half's condition,
so the *Retires when* above is the condition as filed rather than either half's.

**`B-152` the network guards in `test-github-helpers.R` probe a host and a
credential path the code under test never uses.** The guards at
`tests/testthat/test-github-helpers.R:143-159` and `:231-259` reach
`api.github.com` through `gh::gh()` and skip when it errors. The code under test
goes somewhere else: `read_github_csv()` builds a `raw.githubusercontent.com`
URL at `R/github-helpers.R:593` and fetches it at `:227` through `:618`.
`read_github_csv_dir()` lists through the API and then calls `read_github_csv()`
per file at `:446`, so its guard covers its listing half and not the fetches
that follow it.

So the guard can pass while the fetch fails, and then the tests at `:161` and
`:264` **error instead of skipping**.

Measured on this machine 2026-09-15 with a token configured, which is what the
tests require: both `gh::gh()` guards return successfully — repository metadata
and the file's contents entry, 6085 bytes — and the two fetches immediately
after raise `HTTP 404 Not Found`. Both tests error.

**The cause is narrower than host reachability, and it changes the fix.** An
unauthenticated request for that same raw file returns **200**; the identical
request carrying the configured token returns **404**. So the guard is wrong
about the *credential path* as well as about the host: `gh::gh()` and
`ms_github_get()` do not send the same thing to the same place, and only one of
them is being proved to work. A guard rebuilt around "does `api.github.com`
answer" would still pass here and the tests would still error.

Same shape as **`B-132`** in a different test file, and `B-132`'s fix should be
applied here in the same pass while it is still open — a guard that proves some
other host resolves is the defect in both.

*Retires when:* both tests skip rather than error when the host the code under
test actually fetches is unreachable or refuses the configured token, because
the guard exercises that host and that credential path; demonstrated by making
that fetch fail and seeing a skip.

**`B-153` metasalmonpy's 0.5.0 documentation half, and the version bump that
closes the window.** metasalmonpy PR #28 lands the whole S5 **behaviour** port —
the nine functions, the two accessors, `decision_reason` with decision replay,
the first consumer of the schema's `constraints.required`, and the `#118`
auto-apply exemption — and **deliberately leaves the version at 0.4.0**. That is
the right call and it is why this is a separate item: a version is a parity
claim, and bumping it with the documentation half missing would put a false
claim in the tree.

**This is the item that actually closes the `0.4.0 → 0.5.0` catch-up window**,
which is the single fact the mirror contract in `AGENTS.md` turns on. Three
files carry that fact — metasalmon's `AGENTS.md`, metasalmonpy's `AGENTS.md`,
and the release index in `knowledge/roadmap.md` — and all three must be read
against each other and moved in the same change, because the whole reason the
contract says *read the other file* is that a stale copy looks exactly like a
current one.

Where the three stand on 2026-09-15: metasalmon's `AGENTS.md` and the roadmap
release index both read 0.5.0 / 0.4.0 with the window open, which is correct.
metasalmonpy's `AGENTS.md` read 0.4.0 / 0.4.0 with no window on `main` — the
copy that was wrong — and **is corrected on the PR #28 branch**, so that
correction lands with that merge and is not owed here.

What the guide still lacks, measured against the PR #28 branch:
`guides/semantic-review.qmd` presents `suggest_semantics()` → the
`semantic_suggestions` attribute → `apply_semantic_suggestions()` as the whole
workflow, and names **none** of the nine functions or the two accessors.
`_quarto.yml` gained an API-reference section for them in that PR; the narrative
guide did not. So the in-Python review path the version number would be claiming
is reachable from the reference and from nothing a reader follows.

*(One correction to how this was first written down, because the file does not
say what the report said it says: the word "spreadsheet" appears nowhere in
`guides/semantic-review.qmd`, and nowhere in metasalmonpy's guides at all. The
guide does not present the spreadsheet as the workflow; it offers no review path
at all. What leads with the spreadsheet is metasalmon 0.5.0's own NEWS entry —
"a salmon data package can now be taken from `create_sdp()` to
`validate_salmon_datapackage(require_iris = TRUE)` without opening a single file
in a spreadsheet" — which is the claim the guide has to be able to support
before the number can be claimed.)*

**The split left a deadlock behind it, and it was a real one rather than a
tidiness point.** `B-153` is `blocked_by: [B-126]`, and `B-126`'s retirement
condition *also* required the 0.5.0 bump. The queue only lets a blocked item be
claimed once its blocker is `done`, so there were exactly two outcomes: `B-126`
closes without satisfying its own recorded condition, or `B-153` is never
claimable and can never do the work that would close it. Neither is a schedule.

**It was broken on `B-126`'s side, on 2026-09-16.** The blocker is a genuine
dependency — a guide cannot document nine functions that are not in the tree, and
a version number cannot claim behaviour that has not landed — so dropping it
would have bought a claimable item that could not be worked. `B-126`'s clause was
written on 2026-09-12, three days before `B-153` existed, and the 2026-09-15
split is what made the bump a separate item; the clause is simply the half that
did not move with the split. So it now ends at the behavioural port and assigns
the bump here by name, and `blocked_by` stands. Found by a Codex review of
pull request 122.

*Retires when:* `guides/semantic-review.qmd` documents the nine review functions
as the workflow, metasalmonpy's version moves to 0.5.0, and all three copies of
the version fact agree in that same change.

**`B-154` the SDP cannot express two I-ADOPT relations, and both are format gaps
rather than ontology gaps.** Both surfaced while writing the iop-triple
explainer (metasalmon PR #116, candidates 1 and 2 of its workpad), and both were
deliberately left as findings rather than absorbed into that claim.

1. **`hasObjectOfInterest` is indistinguishable from
   `hasContextObject`/`hasMatrix`.** I-ADOPT separates the entity whose property
   is observed from a background-context entity and from the containing matrix,
   with `hasMatrix rdfs:subPropertyOf hasContextObject`. The SDP has one
   `entity_iri`, whose field reference reads *"I-ADOPT entity IRI, meaning what
   the measurement is about"*, and the decomposition artifact has one `entity`
   role. An emitter must map everything to `hasObjectOfInterest` or refuse to
   guess.
2. **`constrains` cannot be expressed at all.** `constrains` names *which
   component* a constraint confines — range a union of `Entity`, `Property` and
   `StatisticalModifier`. `constraint_iri` is a flat semicolon-separated bag.
   `measurement-decompositions.csv` does carry `component_relation` and
   `related_component_order`, but `R/measurement-decompositions.R:194` permits
   the single value `value_of_dimension` and `:234` further requires it to
   connect **two matched `constraint` components**. That is not `constrains` and
   cannot be widened into it without changing what the existing value means.

**Both are format-expressivity gaps and neither is an ontology gap.** Every
predicate already exists in I-ADOPT 1.1, nothing needs minting, and filing
either through `detect_semantic_term_gaps()` → `render_ontology_term_request()`
would be wrong. This is stated explicitly because routing it into the
term-request pipeline is the plausible mistake, and it is the same distinction
PR #116's own "Ontology gaps" section drew when it reported **none to file** and
called that a finding rather than a blank.

Affects both mirrors. The decomposition artifact is not yet in the
specification, which is **`#114`** / `B-114`, so a ruling here either waits on
that adoption or says how the two relate.

*Retires when:* the SDP schema can express both relations, or a logged ruling
records that it deliberately will not and says what a consumer should do
instead; and metasalmon and metasalmonpy both read and write whatever lands.

**`B-155` CI's `pak` install has no retry, so a transient SSL error fails
`check` before a single test runs.** Observed 2026-09-15 on metasalmon PR #118,
run `34912254547` attempt 1. `.github/workflows/R-CMD-check.yaml`'s
`r-lib/actions/setup-r-dependencies@v2` step died fetching
`pak_0.11.1_R-4-6_x86_64-linux-gnu.tar.gz` from `r-lib.github.io`:

```
URL 'https://r-lib.github.io/p/pak/stable/…/pak_0.11.1_R-4-6_x86_64-linux-gnu.tar.gz':
  status was 'SSL connect error'
Warning in download.packages(…) : download of package ‘pak’ failed
…
##[error]Error in loadNamespace(x) : there is no package called ‘pak’
Execution halted
```

Whole job red **71 seconds** after it started, with "Replay Theme A evidence",
the test suite and `R CMD check` all skipped.

**Transient, not systemic**, and the evidence is unusually clean: the same job
passed on PRs #119, #120 and #121 within twenty minutes, all four against the
same base `4cd085c`, and attempt 2 of *this very run* passed under two hours
later on the **identical head commit**. Nothing about the diff was implicated at
any point.

The cost is that a red `check` on this repository does not distinguish "your
diff is broken" from "a CDN blinked" — the same legibility problem as
**`B-132`**, where a two-second hard-coded fetch timeout turns a slow network
into a test failure.

One detail found while confirming it, which belongs in the fix rather than in
the diagnosis: **the "Install pak" sub-step reported `outcome=success`**
(592 ms) while the download was failing, because `install.packages()` reports a
failed download as a *warning*; only the next sub-step turned red, and it turned
red on a symptom (`there is no package called 'pak'`) rather than on the cause.
So this is the same success-over-a-failed-write family as `B-149` and `B-150`,
one layer further out, and not only a missing retry.

*Retires when:* a transient failure to install the CI toolchain retries before
failing the job, or fails with a message that names it as an infrastructure
failure rather than a check failure; demonstrated against a simulated download
failure.

*Landed 2026-10-01:* metasalmon pull request #218, merge `a6baf94`, adds the
bounded CI `pak` installer and six offline bootstrap checks. It verifies that
the namespace is loadable before calling an attempt successful and names
exhaustion as infrastructure failure. Current-head CI and the completed
reviews passed; merged under Brett's delegated routine-merge authorization.

***`B-156` was reassigned to `Q50` on 2026-09-16 and the `B-156` id is retired
unused.*** The Frictionless `profile`-versus-`$schema` finding is a question and
its entry is in [`questions.md`](questions.md) as
[Q50](questions.md#q50--does-the-sdp-deliberately-pin-frictionless-v1s-profile-or-move-to-v2s-schema);
the item file is `queue/items/Q-50.yaml`. **Nothing vanished and `B-156` is not
reused for anything else** — the gap between `B-155` and `B-157` is the record of
the reassignment, and this note is here so that a reader counting the sequence
does not go looking for a deleted item.

Why it moved, recorded because the misfiling is the lesson: the entry said of
itself that it was *"an open question, not an established defect"*, that it was
noticed in passing while writing PR #116 and **not investigated**, and that
whether the SDP targets v1 or v2 is a ruling rather than an implementer's call —
and it was filed `kind: defect` anyway. That made the queue count and prioritise
it as a P4 defect and kept it out of `questions.md`, which is the one file that
indexes a decision only Brett can make, so the effect of writing it down was to
hide it. Found by a Codex review of pull request 122.

**`B-157` two 2026-09-14 knowledge cards are reachable from nothing inside the
bundle.** There is a convention and no enumeration: `AGENTS.md` says a sequence
card links to its execplan before implementation starts, and `knowledge/index.md`
names the `plans/` directory as a whole without listing a single card. So
nothing enumerates the set, and nothing notices a card that joins it unlinked.

Measured on `main` at `4cd085c`, 2026-09-15, by searching the sequence cards,
the roadmap, the index, this file, `questions.md` and `orientation.md` for each
of the **21** plan-card filenames. Exactly two have zero inbound references;
every other card has at least one.

- `knowledge/plans/2026-09-14-commons-verification-scheme.md` — reachable from
  **nothing at all**, including `Q39` and `Q40`, the two open commons questions
  it was written to answer. That is the case that shows the cost: a proposal
  that answers an open question without being linked from it leaves the question
  looking unanswered, and the next agent re-derives the scheme.
- `knowledge/plans/2026-09-14-taxonomic-assignment-briefing.md` — **reachable
  from the queue but not from the bundle.** `queue/items/Q-48.yaml` names its
  path.

*(The second bullet is a correction. This was first reported as "both cards are
linked from no file but themselves", which is true of the first and false of the
second. The weaker claim is the true one and it is still a defect — a bundle
card whose only inbound link is from outside the bundle is unreachable to anyone
reading the bundle — but it is a smaller defect than the one reported, and the
difference is exactly the kind a reader cannot check without redoing the search.)*

*Retires when:* every card in `knowledge/plans/` is reachable from
`knowledge/index.md` or from the sequence card it serves, and a check or a
documented convention keeps that true.

**`B-158` eight foreign superclass IRIs in smn are declared nowhere, and
vendor-or-stub is one decision applied eight times.** `B-143` landed on
2026-09-15 as salmon-domain-ontology **PR #30** — open and draft, not merged — a
referential-integrity gate that fails when a superclass IRI asserted in
`ontology/modules/` is declared neither there nor in a vendored file under
`ontology/imports/`. Its first run reports **nine** undeclared IRIs. One is
`sosa:Property`, which is `#107` / `B-107`. **The other eight are vendoring
omissions, and they are this item.**

Measured by running that gate in staged mode on 2026-09-15 against the modules
at `d45f8f7`, rather than taken from the report that filed it:

| IRI | Asserted at | Subjects |
|---|---|---|
| `obo:BFO_0000015` | `02-observation-measurement.ttl:216`, `03-assessment-benchmarks.ttl:53` | `smn:Escapement`, `smn:StockAssessment` |
| `obo:IAO_0000030` | `01-entity-systematics.ttl:69`, `03-…:65,82`, `05-provenance-quality.ttl:13,19` | five |
| `obo:IAO_0000109` | `02-…:241`, `03-…:18,45` | three |
| `obo:NCBITaxon_8015` | `02-…:202` | the MIREOT mirror |
| `obo:NCBITaxon_8018` | `02-…:206` | `smn:NCBITaxon_8018` |
| `dwc:Event` | `02-…:224` | `smn:SurveyEvent` |
| `dwc:Organism` | `01-…:86,94` | `smn:Deme`, `smn:Population` |
| `geosparql:Feature` | `01-…:59` | `smn:GeographicFeature` |

**They are omissions rather than typos, and that is measured rather than
judged:** smn declares **13** IRIs in the `sosa:` namespace and **zero** in each
of `obo:`, `dwc:` and `geosparql:`. A typo needs a correct neighbour to be a
typo of, and these three namespaces have none.

Two things decide how this is worked, and both are easy to get wrong.

**`CONVENTIONS.md` 5b rule 2 already permits a bare declaration stub
(`ex:Term a owl:Class .`) anywhere**, so the cheap remedy exists and nothing has
to be vendored to clear the gate. The decision is therefore
**vendor-the-namespace versus stub-the-IRI**, taken once and applied eight
times, not eight independent calls. That is why these are one item and not
eight, and it is why the item was filed `claimable: false` when this section
was written: a modelling call is not an agent's to make. *(Brett made it on
2026-09-16 — stubs for the `obo:` and `geosparql:` IRIs, a vendored import for
the `dwc:` ones — which is what that clause was waiting for. The ruling and its
justification are recorded in* The 2026-09-16 rulings round *below; what the
item's fields say now is `queue/items/B-158.yaml`'s to answer, not this
section's.)*

**This is the item that gates `B-143`'s switch-on, not `B-107`.** `B-107` clears
one of the nine; the other eight are these, and until all nine clear the gate
stays staged and `make test` keeps running
`verify-superclass-declarations-staged` rather than the real target. Stated
plainly because the chain is easy to describe as a single hop and it is not
one.

**Cross-reference `Q-48`.** `dwc:Organism` carries `smn:Deme` and
`smn:Population`, and `obo:NCBITaxon_8015`/`8018` are the MIREOT mirror — the
same terms the 2026-09-14 taxonomic-assignment briefing is about. The vendoring
decision and the taxonomy-pattern ruling are one decision surface, so whoever
rules `Q-48` should see this at the same time rather than after.

*Retires when:* each of the eight is either declared by a vendored import under
`ontology/imports/` or carries a stub per 5b rule 2,
`make verify-superclass-declarations` exits 0 over the modules as they stand,
and `KNOWN_UNDECLARED` in `scripts/verify_superclass_declarations.py` is empty
so the staged target and its `--staged` mode can be deleted and `make test`
swapped to the full gate.

**`B-159` the knowledge-bundle validator `AGENTS.md` instructs cannot be run by
any agent, so every agent-written card is unvalidated.** `AGENTS.md:326-331`
says to keep the bundle valid with
`uv run --project ../psc-data-systems psc-okf check knowledge --tier capture`.
It is unexecutable in this environment on **four independent legs**, each
verified 2026-09-15:

1. **No checkout.** There is no `psc-data-systems` directory anywhere on this
   machine.
2. **Not installed.** `psc-okf` is not on `PATH`. `uv` itself is present, so
   this is not a missing-runtime problem.
3. **Not obtainable as a package.** PyPI returns **404** for both `psc-okf` and
   `psc_okf`.
4. **CI never runs it.** There is no reference to `psc-okf` or
   `psc-data-systems` anywhere under `.github/`.

`queue/config.yaml:228-231` records `psc-data-systems` only as a **GitLab**
path. `HUB.md` permits an agent to read there and forbids every write, and no
agent here holds a credential for it, so leg 1 is not one an agent can clear on
its own either.

**The consequence is the item.** Every `knowledge/` card written by an agent has
gone in **bundle-unvalidated**. Two agents hit this independently on the same
night and each recorded the skip in its own pull request — metasalmon **#116**
for the iop-triple card, salmon-domain-ontology **#30** for two cards there —
and neither could substitute for it; hand-checking front matter against
neighbouring cards is a *different* check that happens to be available. By legs
1 to 3 the same is true of every card before them, including the taxonomy
briefing, the commons verification scheme, and the 2026-09-12 promotion-review
record.

This is the class `AGENTS.md`'s own guard rule names, arriving in `AGENTS.md`
itself: **an instruction that reads as enforced, is not, and whose absence is
invisible to someone reading the instruction.** A green pull request on this
repository is currently silent about bundle validity and looks like it is not.

Three remedies, in the filing review's stated order and recorded as its own:

1. **Publish or mirror `psc-okf`** somewhere agents can reach it.
2. **Reimplement the `--tier capture` checks** as a script in this repository,
   wired into CI beside the `queue-is-valid` job — which already triggers on
   `knowledge/**`, so this needs no new trigger.
3. **Record in `AGENTS.md` that the check is human-only**, with the condition
   that would retire that.

The third is the honest minimum and costs nothing. All three are choices rather
than work, which is why the item is not claimable.

*Retires when:* either an agent in this environment can run the bundle check and
CI runs it on every pull request touching `knowledge/`, or `AGENTS.md` states
that the check is human-only and names what would change that.

**`B-160` ask DataONE to give `smn` and `gcdfo` ontology expansion in the
indexer, where salmon namespaces are already accepted.** DataONE's production
indexer applies superclass and subproperty **query expansion** only to
ontologies named in `ontologyList` in
`src/main/resources/application-context-ontology-model-service.xml` in
`DataONEorg/dataone-indexer`. Read on `main`, 2026-09-15: **23 entries** — ECSO,
ProvONE, ENVO, **13** OBOE modules, `MOSAIC_`, `ARCRC`, `ADCAD_`, `SENSO_`, and
**three salmon namespaces**, `purl.dataone.org/odo/SALMON_`,
`SALMON_alignment_` and `SASAP_`. It carries **zero** occurrences of `w3id`,
`iadopt`, `smn` or `gcdfo`. Two shapes of entry share that one list — a full
ontology document URL (ECSO, ENVO, ProvONE, the OBOE modules) and a namespace
prefix (all five `odo/` entries) — which is what says which shape smn's own
entry would take.

**Why this is more than a nicety.** An annotation whose IRI is outside the
list is still indexed — it lands in the flat `sem_annotation` field and is
exact-IRI queryable — but it gets **no expansion**, so a search for a parent
concept does not match a dataset annotated with a child of it. For a package
built on an ontology whose whole value proposition is a subclass hierarchy,
that is the difference between the hierarchy doing retrieval work at DataONE and
being inert there.

**It is in use, not theoretical.** Re-measured against the production endpoints
on 2026-09-15: `sem_annotation:*` matches **13,040** of **3,376,880** CN
documents and **2,485** of **286,653** KNB documents.

**Two things checking it turned up, and both change what the ask is.**

1. **The list is not a namespace filter — it is a set of ontologies DataONE
   vendors.** Every `ontologyList` entry is paired in `altEntryList` with a
   **bundled local OWL file** under `src/main/resources/ontologies/`:
   `SALMON_` → `ontologies/SALMON.owl`, `SASAP_` → `ontologies/SASAP.owl`, and
   both files are really there. So inclusion is a release-and-versioning
   commitment on smn's side — which file, pinned how, refreshed how — rather
   than a one-line configuration edit, and the ask has to arrive with an answer
   to that.
2. **The two fields the list feeds are undefined on the public CN endpoint
   today.** `annotation_property_uri` and `annotation_value_uri` both return
   **HTTP 400, `undefined field`**, while `sem_annotation` resolves. Either the
   expansion fields exist internally and are not exposed through the public
   query schema, or that path is not wired into production at all. **The ask has
   to carry that question** rather than assume inclusion alone buys anything.

The retirement condition below survives both readings, which is why it is
phrased as a retrieval demonstration and not as "the configuration changed".
Keep it that way.

**The strategic point, stated plainly because it is why the item exists: this is
a better discoverability lever than emitting I-ADOPT triples** — the subject of
`#78` / `B-78` and `B-146`. The index cannot represent an I-ADOPT decomposition
**at all**: it flattens predicate and object into one unordered multivalued
field, with no pairing and no subject. Expansion, by contrast, makes smn's
existing hierarchy do real retrieval work. The two are not alternatives in
principle, but if effort is scarce this one buys more.

**The precedent is the strongest argument available.** DataONE has already
accepted salmon-domain namespaces under `purl.dataone.org/odo/`, so this is
*extension of an existing arrangement* rather than a novel request. Part of the
item is working out the relationship between those `SALMON_`/`SASAP_`
namespaces and `smn`/`gcdfo` — whether smn seeks its own entry, mints under
`purl.dataone.org/odo/`, or aligns to what is already there. That is a real
modelling question, and it is why this is not claimable alongside its being an
outward-facing request to another organisation.

Venue for the ask: an issue on `DataONEorg/dataone-indexer`, which is also where
roadmap intent on per-predicate indexing would be answered. `S-03`'s KNB deposit
is the same destination and the natural occasion to raise it.

*Retires when:* either `smn` and `gcdfo` IRIs receive superclass expansion in
DataONE's production index — demonstrated by a query for a parent concept
matching a record annotated only with a child — or a logged decision records
that smn will instead mint or align under an already-accepted namespace, or that
the ask was made and declined, with what was said.

### Open — R-package and API hygiene

**#58 No condition classes anywhere.** 415 `cli_abort` + 38 `cli_warn` + 3
`rlang::abort`, all unclassed, so callers cannot `tryCatch` selectively — a real
problem for a package meant to be driven from scripts and agents. Breaking-ish
for anyone matching on message text, so it wants a major bump.

**#59 Undocumented configuration and global-state mutation.** Nine
`metasalmon.*` options and fourteen environment variables with no registry, no
`.onLoad` defaults, and no help topic. `.search_bioportal()` permanently writes a
flag into the user's `options()`; `.ms_chat_new_session_id()` calls `sample()` and
advances the user's RNG stream. Both are CRAN-policy violations.

**Landed 2026-10-01:** metasalmon PR #243 (`d0339c0`) added the configuration
registry and help topic, filled only missing concrete defaults, and moved warning
bookkeeping and session-ID generation off the caller's options and RNG state.

**#60 Example and API-surface gaps.** 22 of 30 documented topics wrap their entire
example in `\dontrun{}`, including examples that run offline in under a second,
so `R CMD check` validates almost no public example code; 15 of 45 exports ship no
examples. `NAMESPACE` blanket-imports the superseded `httr` while `httr2` is also
a hard Import. `DESCRIPTION` has a hand-written `Author:` naming someone absent
from `Authors@R`. No documented naming convention for the exported surface.

**One clause closed 2026-08-25:** `semantic_suggestions` /
`semantic_llm_assessments` were attributes with no accessor. They now have
`semantic_suggestions()` and `semantic_llm_assessments()`, which also read a
written package's `semantic_suggestions.csv` and are deliberately `NULL`-on-absent
so they are drop-in replacements for the `attr()` calls `?suggest_semantics`
documents. This was #74's hard prerequisite — the review queue had to read those
attributes through a supported accessor. Every other clause of this item stands:
the `\dontrun{}` ratio, the 15 exports with no examples, the blanket `httr`
import, and the hand-written `Author:`.

**#112 `migrate_sdp_methods()`'s no-op report shape is internally
inconsistent.** The nothing-to-migrate early return builds `report$tables` as
a **two**-column frame — `table_id`, `method_iri` (`R/sdp-methods.R:299`) —
while every populated path builds **three**, adding `columns` (`:335`). A
caller who reads `report$tables$columns` therefore gets `NULL` exactly when
the package was already clean, the branch least likely to be tested; low
severity, since the frame is empty there either way, but it is an exported
return value with two shapes. Found 2026-08-22 by S10 chunk A's nine-case
migration differential (metasalmonpy PR #14): Python's no-op frame carried
the third column — the internally *consistent* shape — and was changed to
mirror R, because under the amended mirror contract which side is right is a
ruling, not an implementer's call. Deliberately not fixed unilaterally here
for the same reason. *Retires when:* the no-op branch returns the same
three-column empty frame as the populated paths (or a logged ruling says the
shapes deliberately differ), metasalmonpy mirrors the same shape in the same
stream, and a test on each side pins the column set of both branches.

**#118 A reviewed semantic decision was overruled by the unattended auto-apply
heuristic. FIXED 2026-08-25, in the change that found it.** Severity when live:
**high**, and invisible — the symptom was a term the user had read the definition
of and explicitly accepted simply not appearing in the dictionary, with the only
feedback being a count of rows that "did not meet the requested filters".

`apply_semantic_suggestions()` ran `.ms_filter_auto_apply_suggestions()` on
every strategy, including `strategy = "reviewed"`. That helper is the
*unattended* gate: a lexical compatibility heuristic answering "is this seeded
top-1 hit safe to write into a dictionary nobody has looked at". On the reviewed
path the premise is the opposite — a human looked at it — so the heuristic was
overruling the decision it exists to substitute for. It vetoes every suggestion
for an `identifier` or `temporal` column outright, and measurement columns
whenever the label does not lexically match.

Found while building `apply_sdp_semantics()` (stream S5), which would have
silently dropped accepted terms for exactly this reason. Fixed by exempting
`reviewed`; `top` keeps the gate, which is the whole reason the gate exists.
Pinned in `tests/testthat/test-metadata-write.R` with both halves asserted —
`reviewed` applies, `top` still vetoes — because a fix that only asserted the
new behaviour would not notice the gate being removed entirely.

Nobody could have been relying on the old behaviour: nothing in the package
wrote the `decision` column `strategy = "reviewed"` filters on, so the path was
unreachable in practice.

**The mirror has the identical defect, measured 2026-08-25 and not edited
here.** `metasalmonpy/semantics.py:1294` calls
`_filter_auto_apply_suggestions(out, suggestions_df)` unconditionally, with no
strategy guard, against the same `{"top", "reviewed", "llm"}` set
(`semantics.py:1214`) and the same lexical helper (`semantics.py:487-530`). It
bites there for the same reason it bit here: the helper only early-returns for a
row with no `target_sdp_field`, and every column-level target `suggest_semantics`
emits sets one (`semantics.py:759`, `:814`).

**Two things make this more than a straight port, and both are easy to miss.**
(1) Python's docstring at `semantics.py:1196-1204` *documents the current
behaviour as intended*, citing `PARITY.md` row 57 — so the fix is a guard **and**
a docstring correction, not a guard alone. (2) **`PARITY.md` row 31
(`PARITY.md:65`) claims the reviewed strategy is "verified identical to R's
output for all three strategies".** That claim is true today, because both sides
still have the defect at the 0.4.0 both packages claim. It becomes **false the
moment metasalmon releases** this fix, and nothing will say so. Row 31 must be
**amended** in the mirror stream, not merely supplemented with a new row — a
stale "verified identical" is worse than a missing row, because it tells the
next reader the question has already been asked and answered.

Why the Python suite is green over it: the reviewed-strategy fixture
(`tests/test_semantics.py:457-482`) is compatible-by-construction — its column
description at `:448-451` lexically contains both accepted search queries, so
the heuristic happens to pass every accepted row. It never exercises
accept-then-drop.

*Retires when:* fixed here (done); metasalmonpy adds the same guard, corrects
the `semantics.py:1196-1204` docstring, amends `PARITY.md` row 31, and pins the
accept-then-drop case with a fixture whose label does **not** lexically match
the column. That fix is independently shippable ahead of the review-flow port —
it depends on none of that surface existing.

### The R halves of the 2026-09-15 Codex findings on metasalmonpy PR #28

**Five findings from fixing three Codex P2 findings on metasalmonpy PR #28
(queue item `B-126`), each re-measured here rather than taken from the report
that surfaced it.** `B-174`, `B-175` and `B-176` are the **R halves** of those
three: the same defects exist in metasalmon 0.5.0 in the same shape, so they are
owed as **ports and not deviations** — a shared defect is not a chosen
difference, so no `PARITY.md` row is owed for any of the three. `B-177` is a
question the first finding opened and did not close. `B-178` is an
evidence-hygiene item in metasalmonpy and it **records a negative result**: the
finding as reported does not hold, and the measurement that shows why is the
entry.

They are headed by their **queue id**, because they are new items with no legacy
backlog number. **State is not here.** Whether one is icebox, ready, claimed or
done lives in `queue/items/`; this section is what each item's `evidence:`
pointer resolves to. **The heading above says nothing about state on purpose**,
and the older `Open — …` headings further up this file are the pre-queue
convention rather than the one to copy: a heading reading `Open` is a second
copy of five items' state, it goes stale the moment any one of them moves, and
nothing checks it. *Retires when:* those older headings are relabelled too, at
which point this note is no longer telling a reader why the neighbours differ.

Everything below was measured on 2026-09-15 under **R 4.3.3** against
metasalmon **0.5.0 loaded from source at `main` `4cd085c`** (`DESCRIPTION`
reads 0.5.0). The report these came from said "installed metasalmon 0.5.0";
the package is installed in no library on this machine, so that phrase
described a `pkgload::load_all()` tree. Two measurement traps bit during the
re-check and are worth carrying forward: `pkgload::load_all()` sources
`tests/testthat/helper-*.R` by default, so a dev console silently inherits
`options(metasalmon.sdp_schema_source = "vendored")` and **cannot see `B-175`
at all**; and a fixture's candidate count is a property of the fixture, which
is why the `not_selected` row count in `B-176` is two here and one in the
report.

**`B-174` `review_metadata()` reports a clean package that strict validation
refuses.** **A user-facing defect in released 0.5.0**, not a latent one: it is
the state a user reaches by leaving any part of the semantic review queue
undecided, which is the ordinary path rather than an edge case.

`.ms_is_unfilled_metadata()` (`R/sdp-field-setters.R:50-55`) answers `FALSE`
for `REVIEW:https://example.org/Thing` and `TRUE` for the three prose
placeholder spellings (`MISSING METADATA:`, `MISSING DESCRIPTION:`,
`REVIEW REQUIRED:`), for blank and for `NA`. End to end, on a package filled by
executing `review_metadata()`'s own printed calls until
`validate_salmon_datapackage(pkg, require_iris = TRUE)` passed, and then given
one `REVIEW:` marker:

```
review_metadata(pkg)                -> "No outstanding metadata."
                                       "Every required field is filled and
                                        no placeholders remain."
validate_salmon_datapackage(pkg, require_iris = TRUE)
                                    -> Error: Validation cannot pass while
                                       REVIEW-prefixed IRI values remain.
                                       x constraint_iri: spawner_count (rows 2)
```

**The defect is the predicate, not the field list, and that changes the fix.**
It was reported as a coverage gap that needed to reach `constraint_iri`,
`statistical_modifier_iri` and a code's `term_iri` "not only measurement and
table IRIs" — implying the measurement and table IRIs were already handled.
They are not. A `REVIEW:` marker on `term_iri`, `property_iri`, `entity_iri` or
`unit_iri` of a measurement column is missed although all four are enumerated
in `.ms_measurement_iri_fields()` and visited on every row, and one on
`tables.csv$observation_unit_iri` is missed although that field has its own
dedicated branch. Every one of those was measured refused by strict validation
and reported as **0 rows** by the scan. `constraint_iri` and
`statistical_modifier_iri` fail for the same reason plus a second: neither is
schema-`required` nor in the measurement enumeration, so only the
prose-placeholder branch ever looks at them.

Two parts of the fix shape are load-bearing.

1. **Keep `.ms_is_review_placeholder()` narrow and add a second predicate.**
   Its narrowness is deliberate and depended on by **12 call sites across four
   files** (`R/package-helpers.R`, `R/sdp-field-setters.R`,
   `R/edh-xml-export.R`, `R/metadata-write.R`), several of which exclude the
   marker *on purpose* — the placement sweep at `R/package-helpers.R:1748-1751`
   says so in a comment ("`REVIEW:` markers have their own dedicated reporting
   path"), and `.ms_metadata_gap_row()` uses it to decide whether a value's own
   text is a usable hint, which an IRI's is not. *(The report said five
   callers; five is the Python count for `_is_review_placeholder` in
   metasalmonpy's `semantics.py`. R has 12.)*
2. **`.ms_review_is_unfilled()` (`R/review-console.R:133`) is IRI-aware and is
   not a drop-in replacement.** Measured, it answers `FALSE` for all three
   prose placeholder spellings, so swapping it onto this path trades one half
   of the defect for the other. What is needed is the union of the two, or a
   second predicate as metasalmonpy PR #28 added (`_is_unresolved_iri()`, kept
   separate for exactly this reason and carrying "*Retires when:* nothing" in
   its docstring).

The scan's **file** scope must follow what strict validation actually sweeps
rather than what looks symmetric: `tables.csv` and `column_dictionary.csv` are
refused, `dataset.csv` and `codes.csv` are not (`B-177`), so reporting a marker
there would make the scan claim a block that does not exist — the same class of
error as missing one, pointing the other way. `B-177` is **not** a blocker: the
two swept files can be fixed first.

*Retires when:* `review_metadata()` reports every field whose `REVIEW:` IRI
blocks `validate_salmon_datapackage(require_iris = TRUE)`, so the scan's own
stated contract holds again — when the last row it prints is gone, strict
validation passes — demonstrated red on a package whose only remaining gap is a
`REVIEW:` marker, and pinned by a test that drives the validator rather than
asserting on the printed text.

**`B-175` `review_metadata()` contacts the network although its documentation
says it never does.** The roxygen sentence is at `R/sdp-field-setters.R:340` —
*"It never contacts a network or an LLM."* — and it is rendered into
`man/review_metadata.Rd:44`, so it is a published guarantee and not only a code
comment. *(The report placed it at line 339.)*

Path measured: `.ms_metadata_schema_fields()` (`R/sdp-field-setters.R:101-105`)
→ `.ms_load_sdp_schema(quiet = TRUE)` (`R/schema-helpers.R:103-151`), whose
default source is `getOption("metasalmon.sdp_schema_source", "auto")`, and
`"auto"` calls `.ms_fetch_remote_sdp_schema()` (`R/schema-helpers.R:153-175`)
**before** falling back to the bundled copy.

Cost, measured with a counting wrapper around `httr2::req_perform` and the
schema cache cleared: **eight** requests to `raw.githubusercontent.com` per
cold schema load — six Frictionless metadata schemas from
`.ms_sdp_metadata_schema_paths()`, plus the profile and `sdp.rules.yaml` — each
carrying the 2-second timeout that is `.ms_fetch_remote_sdp_schema()`'s default,
1.08s of wall clock with the host reachable, and one 2.1–2.5s timeout per cold
call when the host never answers. *(The report said six requests at 2.0s each.)*
*(Corrected 2026-09-23: this read "up to 16s when it hangs". The B-175 run
measured one timeout per cold call on `main` `12efe9d` — 2.12–2.45s across
`review_metadata()` and the four setters, each opening one connection to a
listener that never answered — because the first failed request aborts the whole
bundle fetch and the loader falls back to the bundled copy. Eight times two
seconds bounds only a host that answers each request just inside the timeout.)*
The bundle is cached in
`.ms_schema_env` per cache key, so it is eight requests on the first call in a
session and **zero** on the second; a scripted review that starts a fresh R
process per package pays it every time. `set_sdp_dataset()` measured the same
eight on the same path. `review_semantics()` measured **zero**, so its
identically worded claim (`man/review_semantics.Rd:40`) holds — which is what
makes this a defect in one function rather than a house style.

**This is the trap, and it is why the retirement condition names the
sentinel.** `.ms_load_sdp_schema()` wraps the fetch in
`tryCatch(..., error = function(e) e)` (`R/schema-helpers.R:114-117`), so an R
sentinel that signals an **error** is swallowed and the test passes either way.
Measured: a mocked `req_perform` that calls `stop()` was reached once and the
call still returned all 24 `dataset.csv` field definitions with nothing
escaping — the R spelling of the same trap that swallowed a Python `Exception`
on the other side. A sentinel that works either records its firing outside the
call (a counter incremented before the `stop()`) or signals a **non-error**
condition; both were demonstrated firing.

**Nothing in the suite can see this.** `tests/testthat/helper-validation.R:3`
sets `options(metasalmon.sdp_schema_source = "vendored")` for the whole run, so
the shipped default is exercised nowhere — and metasalmonpy's
`tests/conftest.py` pins the same value for the same stated reason, which is
why the defect survived on both sides.

This is the same contract shape as `AGENTS.md`'s **LLM-opt-in** rule: supplying
`llm_context_files` must *never* trigger a network or LLM call, and options that
will be ignored should warn rather than silently no-op. A function documented as
local has to be local, and a documented guarantee that is only usually true is
the failure that rule exists to name. metasalmonpy PR #28's fix is a module
constant reading the bundled bundle on this path (`_SCHEMA_SOURCE = "vendored"`,
with its own retirement condition), with the setters reading the same source so
the gap scan and the printed call cannot disagree about which fields exist.

*Retires when:* `review_metadata()` and the four `set_sdp_*()` setters make no
network request under the shipped default options, **and a sentinel proves it**
— a counter or a non-error condition, never a `stop()`.

**`B-176` `apply_sdp_semantics()` loses a hand-picked accept.** On a
`create_sdp()` package seeded through a mocked `find_terms`:

```
accept_suggestion(review, "spawner_count", "variable",
                  iri = "https://example.org/Handpicked")
apply_sdp_semantics(path, review)

column_dictionary.csv$term_iri  -> https://example.org/Handpicked
semantic_suggestions.csv        -> 2 rows decision=not_selected
                                   0 rows decision=accepted
                                   0 rows whose iri is the accepted one
review_semantics(path)          -> 0 decisions replayed
  (same with include_filled = TRUE)
```

The mask is `R/metadata-write.R:445-449`: `accepted` is `in_slot` **and** the
row's stripped `iri` equalling the decision IRI, so when the accepted IRI is not
one of the slot's candidates the vector is all `FALSE`, line 447 sets every row
in the slot to `not_selected`, and line 448 sets nothing to `accepted`.
`not_selected` is absent from `.ms_review_recorded_decisions()` (the map is
`accepted`, `accept`, `rejected`), so the replay helper skips those rows and the
decision is unrecoverable from the package. The slot then drops out of the next
queue only because the dictionary field is now filled, not because the answer
was remembered. *(The report said one `not_selected` row; the count is a
property of the fixture's slot, which carries two candidates.)*

**Two things the Python fix established that the R fix must not lose.**

1. **The accepted IRI needs its own row**, not an existing candidate
   relabelled. Relabelling would make the file say a term the reviewer never
   chose is the one they chose, and that row's `label`, `source`, `ontology`,
   `definition` and `score` would all describe a different term.
2. **The new row goes at the head of its slot, not the tail.**
   `review_semantics()` derives `rank` from file position
   (`R/review-console.R:316-323`, deliberately not a sort, so the ranked order
   and the seeded auto-apply cannot disagree) and then drops everything past
   `max_candidates`, default `5` (`R/review-console.R:398-399`). Demonstrated on
   a slot padded to six candidates: appended, the hand-picked row ranks 7 and is
   filtered straight back out of the rebuilt review; inserted at the head, it
   ranks 1 and survives.

*Retires when:* `accept_suggestion(..., iri = )` followed by
`apply_sdp_semantics()` leaves `semantic_suggestions.csv` carrying a row whose
`iri` is the accepted IRI with `decision` `accepted`, and the next
`review_semantics()` replays it; demonstrated red on an IRI that is not among
the slot's existing candidates, and pinned by a test that reads the file back
rather than asserting only on the dictionary.

**`B-177` two code paths in the same package disagree about whether
`dataset.csv` and `codes.csv` are swept for `REVIEW:` IRIs.** **Latent today**,
and say so, so nobody reads it as live breakage: `.ms_review_iri_prefix()` has
exactly two call sites — `R/package-helpers.R:3848`, which writes into
`column_dictionary.csv`, and `R/package-helpers.R:4166`, which writes
`tables.csv$observation_unit_iri` — so no producer in the package writes a
marker into either file, and only a hand-edited or third-party package can be in
this state.

The sharper question is inside it. `R/edh-xml-export.R:1175-1178` calls
`.ms_collect_review_iri_issues()` on **all four** frames; the strict validation
path calls it on `tables` alone (`R/package-helpers.R:1972`) and reaches the
dictionary only through `validate_dictionary()` / `validate_semantics()`.
Measured on a package filled until strict validation passed:

| marker on | EDH gate | `validate_salmon_datapackage(require_iris = TRUE)` |
|---|---|---|
| `column_dictionary.csv$term_iri`, `constraint_iri`, `statistical_modifier_iri` | reports | **refuses** |
| `tables.csv$observation_unit_iri`, `method_iri`, `protocol_iri` | reports | **refuses** |
| `dataset.csv$protocol_iri` | reports | **passes** |
| `codes.csv$term_iri`, `vocabulary_iri` | reports | **passes** |

`codes.csv` was not in the report and is the same defect as `dataset.csv`: two
files, not one. It escapes the unconditional placement check too, which excludes
anything matching `^REVIEW:` on purpose (`R/package-helpers.R:1748-1751`)
because the marker has its own reporting path — and on
`dataset.csv$protocol_iri` that path is the one that is missing.

**The same question is open on the Python side, and the two implementations
already differ on one half of it**, so this is not purely an R item.
metasalmonpy's `_collect_review_issues()` (`package_io.py:2284-2315`) sweeps
tables, dictionary and codes for `REVIEW:` IRIs but **not** dataset, where R's
EDH path does — so the two EDH gates disagree about `dataset.csv$protocol_iri`.
PR #28 froze the scan-side answer as
`_REVIEW_IRI_FILES = ("tables.csv", "column_dictionary.csv", "codes.csv")` with
a retirement condition tying that tuple to whatever `_collect_review_issues()`
sweeps.

*Retires when:* strict validation and the EDH rebuild gate sweep the same set of
files, **or** a logged decision names which set is right and why, with the loser
changed to match in the same change. Whichever way it is ruled, the ruling has
to reach four places — R strict validation, the R EDH gate, the Python
equivalents of both, and `B-174`'s scan list — and any deliberate difference
that survives needs a parity register row. That row is the **only** one anything
in this filing run could owe.

**`B-178` metasalmonpy PR #28's body records suite counts measured at its first
commit, not at its head.** **The finding this item was filed to record does not
hold, and the negative result is the point.** It was reported as "the body
records test counts that do not reproduce, with a two-test difference that was
not chased". The body's counts reproduce exactly.

Measured from a throwaway clone of the branch, with metasalmonpy installed
editable into two purpose-built virtual environments:

| commit | leg | `Rscript` absent | `Rscript` present |
|---|---|---|---|
| `05be2a1` | `[test,eml,context]` | **896 / 3** | 898 / 1 |
| `05be2a1` | core deps only | **783 / 116** | 785 / 114 |
| `ead77a3` (head) | `[test,eml,context]` | — | **904 / 1** |
| `ead77a3` (head) | core deps only | — | **791 / 114** |

The two bold figures are byte-for-byte the ones in the PR body. **The whole
difference is the two R round-trip tests, and the body already says so:**
`tests/test_roundtrip.py` gates its two tests on `HAVE_R`
(`shutil.which("Rscript")` and `os.path.isdir()` of the `R_LIB_PATH` constant at
`:19`), and the body records *"With R plus metasalmon installed: 898 / 1"* as a
separate line. Two tests move from skipped to passed in both legs, the totals
are 899 either way, and the same pair explains the core leg's 783/116 against
785/114 — which the body does not state but which follows from the identical
gate. So there is no unchased two-test difference and nothing measured here
contradicts the body.

**What is actually stale is smaller and real.** The branch has two commits and
the body's evidence table was measured at the first. At the head — `ead77a3`,
*"Fix the three Codex P2 findings on the S5 port"* — the same two legs give
**six more** passing tests each, because that commit added tests to
`tests/test_review_console.py` and `tests/test_sdp_field_setters.py`. A reader
checking the body against the head finds four numbers all wrong by six, with
nothing in the body saying which commit it describes. That is evidence hygiene
rather than a code defect, which is what its severity reflects: a PR body's evidence should
reproduce, and when it does not, the first question is whether the measurement
or the environment differs — here it was neither, it was the commit.

*Retires when:* the evidence table names the commit each count was measured at,
or is re-measured at the head; and the convention that a suite count in a PR
body carries its commit is written into wherever that repository records its
release and review procedure. No code change is owed in either repository and no
`PARITY.md` row is owed.

### Open — ecosystem: spec, ontologies, workshop, governance

**#61 Ecosystem findings.** 37 verified findings across `smn-data-pkg`,
`salmon-domain-ontology`, `dfo-salmon-ontology`,
`salmon-data-standards-workshop`, and cross-repo governance, plus 27
finder-only ontology findings that still need verification (#44 verified three of
them). These do not live in this repo and are tracked in
`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md` §3–§7. The five
highest-leverage, in order: vocabulary-release pinning is impossible today
(which metasalmon's own KNB path requires); `datapackage.json` carries none of
SDP's semantic payload; the `smn:`/`gcdfo:` boundary is not machine-checkable;
no workshop episode is executable; and `smn-data-pkg` has no LICENSE, CI, or
Pages configuration.

#### smn-data-pkg (verified on `main`, 2026-08-21)

**#116 The reviewed closure has no producer and no documentation, so the
publication path is unreachable from the published docs. FIXED IN R
2026-09-15 (hub item B-116); the mirror half is still owed.** Found 2026-08-25
while taking the Fraser coho example to a KNB test-node dry run. *Why this
severity:* it is not a defect in any one function, it is a hole in the golden
path, and the symptom is that a user who does everything the vignette says gets
`metadata/semantic_vocabulary.csv does not exist` with nowhere to go.

**What landed, against the four numbered findings below.** One exported
`write_sdp_semantic_closure(path, evidence = NULL, search_fn = find_terms,
sources = c("smn", "gcdfo"), quiet = FALSE)` in `R/semantic-closure.R`,
following the shape Brett approved on 2026-09-12. It derives both canonical sets
(finding 3) and returns them as `measurement_iris` and `review_targets`, so a
user never reasons one from the other; resolves each IRI's evidence by re-running
`find_terms()` with the query recorded in `semantic_suggestions.csv` or, failing
that, the IRI's own local name split back into words (finding 4's searchable
half); takes hand-supplied rows through `evidence`, overlaid field by field, for
QUDT and for `native_type` / `source_url` (finding 4's unsearchable half);
computes every `reviewed_snapshot_sha256` and both file digests in
`metadata/eml-mapping.yml` (finding 2); and reports an IRI it cannot resolve as a
row of `gaps` in `detect_semantic_term_gaps()` shape, writing both files without
it, rather than aborting. The post-review vignette's "Known gap" callout is
replaced by the producer and its gap path (finding 1's R half).

**The rehearsal script's three `metasalmon:::` calls are gone, and the script
ran end to end to a clean `publish_sdp_to_knb(dry_run = TRUE)` plan on
2026-09-15** — 4 vocabulary rows, 5 ledger rows, both sidecar digests pinned by
the producer, 10 objects in the manifest. Its STAGE 5 and STAGE 6 are swapped so
the EML sidecar is written first and the producer pins its digests, which also
removed the script's last hand-computed file digest. So the measure this item
chose for itself — *"those two calls are the precise measure of this gap"* — now
reads zero.

**Two things this did not close, and they are not oversights.** The **workshop**
surface named in finding 1 lives in `salmon-data-standards-workshop`, which is a
shared repository an agent may not push to, so session 6's callout and its four
`eval = FALSE` publication chunks still describe an unreachable deposit and need
revisiting. And the **mirror half is owed as a port**, not as a deviation row;
the detail is under *What metasalmon 0.5.0 owes the mirror* in
[`knowledge/parity-deviations.md`](parity-deviations.md), and it has no queue item
yet.

**Everything from here down is the diagnosis as found on 2026-08-25, kept
because it is what the fix had to answer.** Read its present tense as of that
date: two of the three files below now have a producer, and findings 2, 3 and 4
are discharged in R. The four findings are numbered, and the "What landed" block
above answers them by number.

`write_eml_from_sdp()` and `publish_sdp_to_knb()` both require a reviewed
closure. Three files carry it, and **metasalmon validates all three and writes
none of them**:

- `metadata/semantic_vocabulary.csv` — read by `.ms_eml_read_vocabulary()`
  (`R/eml-export.R:1215`), required by `.ms_knb_sdp_artifact_paths()`
  (`R/knb-publication.R:271`). It is *deliberately* excluded from
  `.ms_package_managed_paths()` (`R/package-helpers.R:448`), so the exclusion is
  intentional; what is missing is anything that fills the gap it leaves.
- `reviewed_semantic_selections.csv` — read by
  `.ms_eml_read_semantic_review()` (`R/eml-export.R:1040`).
- `metadata/eml-mapping.yml` — the one with a real story: a template ships at
  `inst/extdata/eml-mapping-template.yml` and the post-review vignette says to
  copy and edit it.

Four separate things are wrong, in descending order of how badly they block:

1. **Neither closure CSV appeared in any vignette or the README** before this
   item was filed — `git grep semantic_vocabulary vignettes/ README.md`
   returned nothing. The post-review vignette walked from strict validation
   straight to the EML sidecar. Partially discharged 2026-08-25: that vignette
   now has a "reviewed closure" section stating both files, their columns, and
   the two canonical IRI sets. The **workshop** carries it too as of
   2026-08-25 (`salmon-data-standards-workshop` PR #5): session 6 states the
   gap in a callout and tells learners plainly that a complete deposit is not
   reachable unaided, which is why its four publication chunks stay
   `eval = FALSE`. **Documentation is not a producer**, so the item stays
   open — and it now has two downstream surfaces that must be revisited when
   a producer ships. *2026-09-15: the vignette surface is revisited (the callout
   is replaced by the producer and its gap path). The workshop surface is not,
   and cannot be from here: that repository is shared.*
2. **`reviewed_snapshot_sha256` cannot be computed by any exported function.**
   `.ms_eml_vocabulary_snapshot_sha256()` (`R/eml-export.R:1182`) is a verifier
   only. Its sole producing caller in the whole repo is
   `tests/testthat/helper-eml.R:134`. A user's only options are to hand-write a
   SHA-256 into a CSV or to reach into `metasalmon:::`, and the first of those
   is not a workflow. *Discharged 2026-09-15: `write_sdp_semantic_closure()`
   computes it for every row, and pins both file digests in the sidecar too.*
3. **The two canonical sets are derivable only from internals.** The vocabulary
   must equal `.ms_eml_canonical_measurement_iris()` exactly and the ledger must
   equal `.ms_eml_canonical_review_targets()` exactly, both internal. The sets
   legitimately differ (`observation_unit_iri` is a review target but not a
   measurement term), so a user cannot even reason one from the other.
4. **The closure demands provenance evidence for vocabularies `find_terms()`
   cannot search.** `find_terms()` supplies six of the eight evidence fields
   (`label`, `definition`, `source`, `ontology`, `resource_kind`, `type_iris`)
   for `smn`/`gcdfo`, but `native_type` and `source_url` are always hand-supplied,
   and QUDT — which the shipped examples annotate against for units — is not a
   searchable source at all, so a QUDT row is 100% hand-authored.

**Proposed shape, ruled and shipped.** One exported
`write_sdp_semantic_closure()` that reads the package, derives both canonical
sets, resolves evidence for each IRI through the existing search path, computes
the snapshot digests, and writes both files plus the two hashes into an existing
sidecar — with any IRI it cannot resolve reported as a gap rather than guessed
at. Approved by Brett on 2026-09-12 (`knowledge/plans/2026-09-12-queue-promotion-review.md`
§3), including the part that is easy to get backwards: **the gap is reported
because a gap is what the term-request pipeline consumes**, so the producer must
not abort. The same ruling fixed the export set — the internals shared with S-13
requirement 1 are reached *through* the one export and stay unexported. Landed
2026-09-15.

**Worked reference:** `scripts/build-fraser-coho-knb-rehearsal.R` takes the
shipped 173-row example from `create_sdp()` to a clean KNB test-node dry run.
Until 2026-09-15 it reached into `metasalmon:::` at **three** sites (the earlier
wording here said two, corrected by the 2026-09-12 review), and those calls were
the precise measure of this gap. It now reaches into none, which is the measure
reading zero.

**The mirror has the identical gap, measured rather than presumed
(2026-08-25).** metasalmonpy requires both files on the same path
(`eml.py:1654` `_read_vocabulary()` raises `FileNotFoundError`;
`knb_publication.py:82-89` lists the vocabulary in `_REQUIRED_SDP_ARTIFACTS`),
has no public producer for either (none of the nine `write_*` entries in
`__init__.py:78-140` writes them; `package_io.py` contains zero occurrences of
either filename), keeps its digest helper private
(`eml.py:1636 _vocabulary_snapshot_sha256`, reached in tests only by importing
past the API boundary at `tests/test_eml.py:901`), and mentions neither file in
any user-facing doc — including `guides/semantic-review.qmd`, whose whole
subject is semantic review. So this is not an R defect to mirror; it is one
design decision that left the same hole twice, and the fix is owed on both
sides in the same stream.

**Assessed against S5's write-back and ruled SEPARATE (2026-08-25).** The
question was whether `apply_sdp_semantics()` is the natural producer of
`reviewed_semantic_selections.csv`, since both are about review decisions. It is
not, and the reason is structural rather than a matter of missing columns.

**Both closure files are closures over the *finished package*; a review object
is a log of *one session's decisions*.** `.ms_eml_read_semantic_review()`
requires the ledger to equal the canonical target set **exactly** — one accepted
row per final IRI, no more and no fewer — and `.ms_eml_read_vocabulary()`
requires the same of the measurement IRI set. A reviewer who decides three of
nine slots, or who decides nothing because the seeded values were already right,
still needs both files complete. A producer driven by the review object would
have to invent rows for slots that review never touched, which is the opposite
of what a review ledger is for. The producer must read the package.

The column gap is real but secondary, and worth recording so the shape of
`write_sdp_semantic_closure()` is not underestimated. Of the ledger's ten
columns a review object supplies eight; `confidence` and `review_rationale` are
human judgements the review API never asks for (`reject_suggestion(reason =)`
covers rejections only, and rejections are exactly the rows a complete ledger
must **not** contain). Of the vocabulary's eleven columns it supplies five to
seven; `native_type`, `source_url` and `source_artifact_sha256` describe the
*ontology artifact* that was searched, and nothing on the retrieval path records
them — which is item 4 above, reached independently from the other end.

**What S5 did contribute:** `apply_sdp_semantics()` now writes a `decision`
column (`accepted` / `not_selected` / `rejected`) back into
`semantic_suggestions.csv`. That is the first durable in-package record of which
candidate was chosen and which were passed over, and it is evidence a future
closure producer can read instead of asking the user to restate it. It narrows
the *evidence* available to the fix; it does not narrow this item, which stays
open at its full scope. **Used as predicted (2026-09-15):**
`write_sdp_semantic_closure()` reads a recorded `decision_reason` for an accepted
IRI and writes it as that target's `review_rationale`, so a reviewer who
recorded a reason once is not asked for it again. Where none was recorded it
writes a `REVIEW REQUIRED:` marker and warns, naming each target — a producer
that invented a confident-sounding rationale would be fabricating the one thing
in the ledger that is purely human.

*Retires when:* a user can produce a publishable package without `:::` and
without hand-writing a digest, and the rehearsal script's three internal calls
become calls to exported functions.

**R half discharged 2026-09-15** on both counts: the rehearsal runs to a clean
dry run with zero `:::` calls, and no SHA-256 in the resulting package was
written by hand. **Retained open for the mirror**, which still has every part of
this hole; the port is specified under *What metasalmon 0.5.0 owes the mirror* in
[`knowledge/parity-deviations.md`](parity-deviations.md) and has no queue item
yet. The workshop surface in finding 1 also still needs revisiting, in a
repository an agent may not push to.

**#117 `term_type` is required by EML export but not by strict validation, so
the SDP gate does not gate publication.** Found 2026-08-25, same session. The
shipped Fraser coho starter dictionary carried `term_iri` with an empty
`term_type`; `validate_salmon_datapackage(require_iris = TRUE)` passed, and
`write_eml_from_sdp()` then aborted with *"EML export requires measurement
term_type to be owl_class or skos_concept; found NA"*
(`.ms_eml_measurement_term_annotation()`, `R/eml-export.R:2167`). The dictionary
was fixed in the same change, but the asymmetry is the real finding: strict
validation is documented as "the last gate", and it demonstrably is not one for
the publication path. Either `validate_salmon_datapackage(require_iris = TRUE)`
should require `term_type` wherever `term_iri` is present, or the docs should
stop calling it the final gate. Related to #116 but separable — this one is a
single-field rule, not a missing producer.

**Shared with the mirror, and one case wider there (measured 2026-08-25).**
metasalmonpy's `eml.py:1813-1819` raises the same requirement while
`dictionary.py:50` `CORE_SEMANTIC_FIELDS` omits `term_type`, so
`validate_salmon_datapackage(require_iris=True)` passes the same package. Python
adds a case R does not have: its vendored
`column_dictionary.schema.json:102-110` declares `term_type` with
`enum: [owl_class, owl_object_property, skos_concept]` and no conditional
requirement — so `owl_object_property` is *schema-valid* and still aborts EML
export. Worth noting for whoever fixes this, because it means the schema and the
exporter disagree about the allowed value set, not merely about whether the
field is required. (That enum is decorative in any case: no non-test Python
source reads `constraints.enum` from the frictionless bundle at all.)

*Retires when:* the two gates agree
about `term_type`, or the documentation states which gate covers what.

**#114 `metadata/semantic/**` is specified nowhere, so metasalmon is the de
facto specification for a whole directory of package content. RULED 2026-08-24:
adopt it into `smn-data-pkg`.** Brett, hub [Q11](questions.md): *"Yes."* The
recommendation accepted was the adoption — the status quo quietly makes this
package the spec authority for content the spec repo has never described, which
is the failure the hub exists to prevent, and it gets worse rather than better
as metasalmonpy mirrors metasalmon's shape.

**The next concrete step, so this item is pickup-able:** file a `smn-data-pkg`
issue carrying the inventory of what metasalmon writes there today, and
proposing the `SPECIFICATION.md` section plus the profile/schema entries that go
with it. The inventory, read from this package's source rather than remembered:

- `metadata/semantic/*.sssom.tsv` — SSSOM mapping sets, name-constrained by
  `R/sssom.R` to `^[A-Za-z0-9][A-Za-z0-9._-]*\\.sssom\\.tsv$`.
- `metadata/semantic/mapping-sets.json` — the manifest binding each mapping set
  by path, sha256, row count and source; canonical bytes and ordering.
- `metadata/semantic/measurement-decompositions.csv` and its `.json` binding
  (`R/measurement-decompositions.R`).
- `metadata/semantic_vocabulary.csv` — adjacent rather than inside the
  directory, and pinned by the EML mapping sidecar
  (`R/eml-export.R`), so it belongs in the same proposal.

**Order matters here, and it is the reason to file before implementing:** the
spec repo owns the layout **before** metasalmonpy mirrors it. If the mirror
copies metasalmon's shape first, the adoption stops being a specification
decision and becomes a rename with two implementations already committed to it.
*Retires when:* `SPECIFICATION.md` describes `metadata/semantic/**` and the
profile/schema entries exist, and both implementations validate against them
rather than against each other.

**#110 metasalmonpy's README install guidance is stale in both directions.**
It claims no tag is installable as `metasalmonpy` while v0.1.7 through v0.2.1
all are — and **`v0.4.0` since 2026-08-24, which makes the claim staler and the
fix more valuable**: 0.4.0 is the first tag a workshop or a new user should be
pointed at, and it is the one the README denies exists. It recommends
installing `@main` although the version is a parity
*claim* — `@main` can carry unreleased behaviour ahead of any claimed number,
which is precisely what the claim rule exists to prevent readers assuming.
Found while fixing the workshop's setup instructions, which had inherited the
confusion (a pre-rename metaSmnPy wheel URL). Also: releases carry **no wheel
assets**, so installers need the tag tarball form. *Retires when:* the README
recommends installing a tagged release, states the parity-claim rule, and
either wheels are attached to releases or the tarball form is documented as
the supported path.

**#109 `spec_version` is read by nothing in smn-data-pkg, so version drift is
invisible.** `spec_version`/`specVersion` appears nowhere in
`validate_package.py` or `generate_artifacts.py`: any declaration validates
against whatever the checked-out scripts implement. That is exactly how both
shipped examples sat declaring `sdp-0.2.0` through the `sdp-0.3.0` tag while
passing validation (they now declare sdp-0.3.0 — PR #6 — but nothing would
notice a regression). *Retires when:* the strict validator reads the declared
version and validates against that version's contract, or errors on one it
does not support. **Was sequenced behind Q3/#90; that ruling landed 2026-08-24**
(permit the I-ADOPT keys, the validator learns them), so this is unblocked and
should ride the same change — both edit `validate_package.py`'s comparison
behaviour, and doing them separately means reviewing that comparison twice.

**#103 ~~Four of 23 tests fail on `main`, in a repo with no CI to notice~~ —
FIXED 2026-08-21** (smn-data-pkg PR #6). All four red tests asserted the
pre-0.3.0 method registry; **in all four the validator was already correct and
the tests were stale**, rewritten to the 0.3.0 shape (23/23 green). A minimal
CI workflow now runs the suite and `generate_artifacts.py --check` on push/PR,
which is what retires this item — a red suite on `main` went unnoticed
precisely because nothing ran it. Original entry follows.

**~~#103 original~~ Four of 23 tests fail on `main`, in a repo with no CI to notice.**
`python -m pytest tests/` reports `4 failed, 19 passed`. All four are
`ObservationStructureValidationTests` and all four are about the
`metadata/methods.csv` that sdp-0.3.0 removed, in a copy of
`examples/mixed-grain-example`. They fail in four different ways, which is
what a stale test suite looks like from the inside:

```
FileNotFoundError: .../mixed-grain-example/metadata/methods.csv
ValueError: dict contains fields not in fieldnames: 'method_iri'
AssertionError: Expected error containing
  'resources must include metadata/methods.csv'; found []
AssertionError: Expected error containing
  'not registered in metadata/methods.csv'; found []
```

The two assertions are the interesting pair: the validator correctly reports
*no* error, and the test insists there should be one. They are asserting the
pre-0.3.0 contract.

`smn-data-pkg` has **no `.github/` directory at all**, so nothing has been
running these; the breakage is as old as the 0.3.0 method-model change and
`git` shows no CI that could have caught it. This is the concrete instance of
#61's "no LICENSE, CI, or Pages configuration" bullet, and it is worth
separating because the missing CI is no longer hypothetical — it is already
hiding a red suite in the repo that owns the spec every other repo validates
against. The four tests are also the ones that would have to be rewritten
against the post-0.3.0 model, so deleting them is a decision, not cleanup.

*Retires when:* `pytest tests/` is green on `main` and a workflow runs it on
every push and pull request.

**#104 ~~stale template README with a check that cannot see it~~ — FIXED
2026-08-21** (smn-data-pkg PR #6), by the entry's own alternative retirement:
the prose is corrected AND `generate_artifacts.py` now fails `--check`/`--write`
when the README source names a `metadata/*.csv` absent from the generated
template — proven by reintroducing the stale sentence (non-zero exit). The
guard documents its coverage limits and retirement condition. Original entry
follows.

**~~#104 original~~ The generated template README tells users to delete a file the template
does not contain, and `--check` calls it in sync.**
`templates/salmon-data-package-template/README.md:9-13` says the template
"includes optional `metadata/methods.csv`" and "Delete `methods.csv` when no
procedure registry is needed". `templates/salmon-data-package-template/metadata/`
contains `codes.csv`, `column_dictionary.csv`, `dataset.csv`, `tables.csv` and
`structure/` — no `methods.csv`. `python3 scripts/generate_artifacts.py --check`
reports **"Generated artifacts are in sync."**

**A textbook guard-expiry instance, and the mechanism is exactly the one
`AGENTS.md` warns about.** `render_template_readme()`
(`scripts/generate_artifacts.py:271-284`) reads
`template-source/salmon-data-package-template/README.md` and returns it
verbatim — its only checks are that the file exists and contains no `{{`
placeholders. So the generator **structurally cannot see stale prose**: the
check compares generated output against a source that is a byte-for-byte copy
of it, and will report "in sync" for any text whatsoever. A green check here
means "the copy succeeded", and it is read as "the README is current".

*Retires when:* the template README's file list is derived from the template
tree rather than copied from prose — or, if it stays prose, `--check` asserts
that every `metadata/*.csv` the README names exists in the generated template,
and fails when one does not.

**#105 ~~Four documentation references are published 404s~~ — FIXED 2026-08-21**
(smn-data-pkg PR #6), plus a **fifth** dead reference found in the same pass
(`docs/sdp-profile-schema-guide.md`, in SPECIFICATION.md's guide list). Never-
written targets were removed and their entrypoints rows repointed; stale v0.2
pointers moved to v0.3 with v0.2 marked frozen; every repo-relative path in the
three docs now resolves, swept mechanically. **Residual:** no dedicated
link-check CI step exists — the validator is exercised via the tests, not
standalone — so a future dead link is caught only if a test happens to walk it.
*Retires fully when:* a link check runs in CI. Original entry follows.

**~~#105 original~~ Four documentation references are published 404s.** Checked live
2026-08-21 against `https://salmon-data-mobilization.github.io/smn-data-pkg/`,
which serves the repo and returns 200 for its profiles and Frictionless
schemas. These four return **404**, and none of the four exists in the repo:

| reference | cited by |
|---|---|
| `docs/quickstart.md` | `README.md:83`, and the walkthrough the README sends users to first |
| `docs/implementation-guide.md` | `docs/entrypoints.md:28` |
| `docs/edh-hnap-mapping.md` | `README.md:94` |
| `schema/frictionless/metadata/methods.schema.json` | `docs/entrypoints.md:24` |

The last one is 0.3.0 fallout like #103 and #104 — `docs/entrypoints.md` still
routes SOSA-procedure questions to a schema the method-model change deleted.
The other three are documents the README promises and that were never written
or were removed. `docs/entrypoints.md` exists to be the answer to "what is
actually used", so a dead route in it is worse than a dead route elsewhere.

*Retires when:* every relative path cited in `README.md` and
`docs/entrypoints.md` resolves in the repo, and a link check runs in the CI
#103 asks for.

**#106 `sdp.rules.yaml` requires method IRIs to be "typed as a SOSA Procedure";
gcdfo and smn do not type them that way.** The `methods_are_sosa_procedures`
rule reads *"Every method or protocol IRI resolves to a shared vocabulary
concept typed as a SOSA Procedure"*, and `row_varying_procedures_use_codes`
says the same of every enumerated `codes.csv` `term_iri`. In the released
gcdfo 0.0.9, **only `smn:EnumerationMethod` carries
`rdf:type sosa:Procedure`**; the ten narrower concepts beneath it
(`gcdfo:VisualGroundCount`, `FixedSiteCensusManual`, `AerialSurveyCount`,
`HydroacousticSonarCount`, `TrapCount`, `ReddCount`, `ElectrofishingCount`,
`MarkRecaptureFieldProgram`, `VisualSnorkelCount`, `FixedSiteCensusElectronic`)
are untyped `skos:Concept`s reaching it by `skos:broader`. smn does the same:
`salmon-domain-ontology.ttl` types six concepts `sosa:Procedure` and expresses
the narrower constraint as a `skos:broader*` path in
`ontology/shapes/method-shapes.ttl`, with an in-file comment saying why
(`someValuesFrom` cannot range over concept individuals).

**Reading, not defect — and it is the same undecided question as #76's open
half.** A literal reading makes every crosswalk target this package emits
non-conformant; a `skos:broader*` reading makes them all conformant and makes
the rule's wording imprecise. Nothing is red either way, because
`methods_are_sosa_procedures` is one of the three rules that are loaded and
never executed (#48) — so the rule text has never been tested against real
data, which is how the wording and the modelling drifted apart unnoticed.
Deciding it is a prerequisite for #48 implementing the rule, and #48 must not
pick a reading by itself.

*Retires when:* the rule text says which of the two it means (direct typing,
or reachability by `skos:broader*` from a typed concept), and #48's
implementation checks that.

#### salmon-domain-ontology — two live defects, promoted out of a dated plan

**Both were found in the 2026-08-10 review and have sat in
`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md` (rows P1-10 and
P1-11) ever since.** That file is a dated record of a decision, not a live
index; this one is the live index. Re-verified on `main` 2026-08-21 — both are
still present, unchanged.

**#107 `smn:Characteristic rdfs:subClassOf sosa:Property`, and `sosa:Property`
is not declared in smn's own vendored SOSA.**
`ontology/modules/02-observation-measurement.ttl:28`. The string
`sosa:Property` appears **zero times** in `ontology/imports/sosa.ttl`, so the
entire `smn:Characteristic` hierarchy hangs off an undefined IRI in W3C's
namespace and no SOSA-aware reasoner relates it to `sosa:ObservableProperty`.
`ontology/modules/02-observation-measurement.ttl:282` puts the same IRI in an
`rdfs:domain`.

**It is silent because ELK does not flag an undefined term** — an
un-axiomatised IRI is simply a class about which nothing is known, so the
ontology is consistent, the build is green, and the I-ADOPT Property bridge
quietly relates nothing to nothing.

**This is not abstract, and the case study is the one everyone uses.**
`smn:Abundance` — the `property_iri` the bundled example dictionary uses, and
which `inst/extdata/example-data-README.md` singles out as the deliberate
choice for spawner counts — is `rdfs:subClassOf smn:Characteristic`, so its
superclass chain terminates in the undeclared IRI. The fix is `ssn:Property` or `sosa:ObservableProperty`;
which one is a modelling call for the ontology's owner, and the plan row
estimates a day.

*Retires when:* every superclass IRI asserted in `ontology/modules/` is either
declared in the module or present in a vendored import, checked in that repo's
build rather than by inspection.

**#108 `smn:observedTaxonSpecies rdfs:range obo:NCBITaxon_8018` — so annotating
a coho observation entails it is chum.**
`ontology/modules/02-observation-measurement.ttl:265`. `NCBITaxon_8018` is
*Oncorhynchus keta*, chum salmon, and smn's own file says so twenty lines
earlier: `smn:NCBITaxon_8018` is labelled `"Oncorhynchus keta proxy class"`,
under an in-file comment naming the mirrored hierarchy as "Oncorhynchus keta
under Salmonidae". The sibling property `smn:observedTaxonFamily` (declared
immediately above it) ranges over `obo:NCBITaxon_8015`, Salmonidae — so the
family-level property is correct and the species-level one was pinned to one
species, which is what makes this a slip rather than a modelling position.

A range is an entailment, not a constraint: any observation using this
property on a coho or chinook is *inferred* to be an observation of chum. In a
five-species integration ontology that is data corruption produced by a
reasoner, arriving with no error anywhere. Same case study as #107 —
`smn:Abundance` observations are exactly what would carry this property.

*Retires when:* the range is `obo:NCBITaxon_8015` (or the property is dropped),
and a competency query in that repo asserts that a coho observation does not
entail chum.

**#79 Vignettes lag the package — mostly discharged by S11 slice 2; two
findings remain.** The 2026-08-13 staleness audit (recorded on the
[S11 sequence card](sequences/s11-vignettes-and-walkthroughs.md)) listed six
findings. **Four are fixed on `main`** (PR #46, `ac6b722`): the two shipped
code defects are gone (no `devtools::load_all(".")` anywhere in `vignettes/`;
`data-dictionary-publication.Rmd` now uses `system.file()`), the 0.2.6
placeholder warning is explained in the quickstart, and `primary_key`, tidy
shape and the 0.2.4 missing-value token are all covered by the new
`tidy-data-for-sdp.Rmd` and `faq.Rmd`. The headline itself is stale — two
vignettes were added after 0.3.0.

**Still open:** the KNB workflow is still buried as §10 of
`post-review-package-publication.Rmd` with no `_pkgdown.yml` articles entry
(that is S11 slice 3, gated on S3), and the "27 of 54 exports untaught"
coverage figure has not been recounted since the audit. Severity: user-facing,
silent (nothing errors — readers just learn the old contract).

**#78 iop-triple emission from SDPs — explainer before decision.** metasalmon
consumes I-ADOPT terminologies but never emits `iop:` triples stating that a
column's component IRIs form an I-ADOPT Variable, so RDF consumers must infer
the decomposition from column names. Brett deferred this (2026-08-13) pending
an explainer that covers: (a) when iop triples are actually useful and to
whom; (b) the pattern for emitting triples from an SDP (where they would
live, what generates them, how they version); and (c) whether triple emission
is a capability SDPs should support *generally* rather than just for I-ADOPT.
Deliverable is the explainer plus a recommendation — not an implementation.
Parked under S9 step 6; do not schedule before Brett reviews the explainer.

**The explainer for this entry is the
[iop-triple card, 2026-09-14](plans/2026-09-14-iop-triple-explainer.md)**,
allowed under Q46. It corrects this entry's own premise, and the correction is
why the card has the shape it does: metasalmon **does** already emit triples.
EML 2.2 semantic annotations are RDF triples by EML's own account, and
`R/eml-export.R` writes exactly two per measurement attribute
(`dcterms:subject` → `term_iri`, `qudt:hasUnit` → `unit_iri`) while documenting
that it "deliberately does not project incomplete I-ADOPT roles". So the gap is
narrower and sharper than "no triples": the package states the components and
never states the relation between them. Two findings from that pass are **not**
part of #78 and belong to separate items rather than to this one — the SDP
cannot distinguish `hasObjectOfInterest` from `hasContextObject`/`hasMatrix`,
and cannot express I-ADOPT's `constrains` target at all.

### The 2026-09-15 recovered findings

**Twelve findings recovered from four hub agents' workpads and pull requests
after the fact, plus a thirteenth found while filing them** — the four items
worked on the night of 2026-09-15 were `B-116`, `B-111`, `B-115` and `B-106`.
Each agent named what it had found and deliberately did not absorb; none of it
was a queue item, and a finding that lives only in a workpad is a finding the
next reader re-derives. They are headed by their
**queue id** for the reason the *2026-09-15 fleet findings* section
gives: `#120` is the last number this file issued and inventing `#121` upward
would create a second numbering nobody reconciles. **State is not here** —
whether one of these is icebox, ready, claimed or done lives in `queue/items/`,
and this section is what each item's `evidence:` pointer resolves to. **The
heading above says nothing about state on purpose**, and the older `Open — …`
headings further up this file are the pre-queue convention rather than the one to
copy: a heading reading `Open` is a second copy of a dozen items' state, it goes
stale the moment any one of them moves, and nothing checks it. *Retires when:*
those older headings are relabelled too, at which point this note is no longer
telling a reader why the neighbours differ. That fleet section — the defects from
`B-149` up, and its questions in [`questions.md`](questions.md) — is the sibling
of this one: same night, different agents, filed separately.

**Twelve recovered findings, eleven items** (twelve counting `B-173`, which was
not recovered from anything). One of the twelve, `B-172`, has **no item file**:
the one-line fix was folded into the change that produced the finding before it
could be scheduled, and its entry below is the record. A finding and a queue item
are not the same thing, so the count of findings above stays what it was.

| Found by | Items |
|---|---|
| **B-116** (PR #121, the closure producer) | `B-164`, `B-165`, `B-169`, `B-170`, `B-171`, and `B-172` (absorbed, no item) |
| **B-115** (PR #118, the descriptor instant) | `B-161`, `B-162` |
| **B-111** (PR #119, the create-path sidecars) | `B-163` |
| **B-106** (PR #120 and smn-data-pkg PR #8, the reworded rules) | `B-166`, `B-167`, `B-168` |
| *nobody* — found by tripping over it while filing `B-164` | `B-173` |

**Every description was re-verified before it was filed, and four of the twelve
moved when checked.** That is the measurement worth keeping, because all twelve
arrived as confident prose and none of the four looked wrong. `B-163`'s blast
radius named files that are not on the atomic path, and asserted a durability
divergence with the mirror that does not exist. `B-164` arrived as "two
vignettes fail" and is in fact invisible to CI, on a step the CI's R no longer
runs. `B-168`'s git half is false in all three repositories, and the half that
*is* true belongs to a different repository than the one it was reported
against — so it is filed against metasalmon. `B-170` overstated the churn.
Three more gained precision that changes the work rather than the claim
(`B-161`, `B-166`, `B-167`), and **one could not be verified at all** (`B-169`),
which its entry says rather than asserting what it could not check.

**A note on that rate, since it is the second night running.** The fleet
findings above were filed by an agent that was told six of its handed-down
descriptions were wrong and found them; this pass was told to assume the same
rate and found four plus one unverifiable. Two passes is not a trend, but it is
enough to stop treating a workpad sentence as a finding: it is a **lead**, and
the distance between the two is a third of them.

**`B-161` `readr::write_csv()` writes an unpadded, invalid `xs:dateTime` year
for a pre-1000 instant on Linux.** Reproduced 2026-09-15 on R 4.3.3 with readr
2.2.0:

```r
readr::write_csv(data.frame(t = as.POSIXct("0001-02-03 04:05:06", tz = "UTC")), f)
#> t
#> 1-02-03T04:05:06Z          <- not a valid xs:dateTime
readr::write_csv(data.frame(t = as.POSIXct("0999-12-31 23:59:59", tz = "UTC")), f)
#> 999-12-31T23:59:59Z        <- nor is this
```

So `metadata/dataset.csv` carries bytes this package cannot parse back. It is
**#93's `as.character` Date defect in the same shape on readr's *instant*
path**, and unlike #93 it **is** platform-dependent — which this file already
records without having noticed. **#93 item 1's** own comparison table, measured
on macOS R 4.5.2, has the row `POSIXct, year 1 → 0001-01-01T00:00:00Z —
*already correct*`, and **#115**'s entry rests on it in prose: *"`readr::write_csv()`'s
instant output is already ISO-correct"*. True on macOS, false on Linux, and CI
runs Linux.

**B-115 and PR #118 deliberately did not absorb it**, and say so in
`R/platform-time.R` on that branch, which is the right call and worth stating so
nobody folds them: what B-115's branch *achieves* is **agreement** between
`datapackage.json` and `metadata/dataset.csv`, agreement now holds on both
platforms, and this is the separate question of whether the agreed-on bytes are
*valid*. Reachable only from a caller-supplied typed instant, which neither
implementation produces on its own.

**B-115's recorded condition asks for more than agreement, and on Linux the two
halves of it cannot both hold. This entry is where that is written down, because
the fix is not this item's to make.** `queue/items/B-115.yaml` reads:

> A typed `POSIXct` reaching the descriptor renders as readr's ISO instant form,
> with the `T` separator and the `Z` zone marker (`0999-06-05T13:45:30Z` for the
> backlog's fixture), **which is what `metadata/dataset.csv` already writes**

The parenthetical literal and the closing clause name **the same bytes on macOS**,
where #115's comparison table was measured, and **different bytes on Linux**,
where `readr::write_csv()` writes `999-06-05T13:45:30Z` for that same fixture —
the measurement at the top of this entry. So on the platform CI runs, an
implementation can satisfy the agreement half or the padded-literal half, and no
Linux implementation can satisfy both **unless the CSV path is padded**, which is
precisely the decision this item defers: padding it reopens #93 item 1, which
ruled that `.ms_iso_date_columns()` leaves `POSIXct` alone and ruled it
*correctly*. B-115's branch satisfies the agreement half. The padded literal is
not reachable from it at all.

**The consequence, stated plainly because it is the reason this paragraph exists:
B-115 can be merged and marked `done` while violating its own recorded retirement
condition, and nothing in either item file would say so.** This entry does not
rewrite B-115's clause and nobody else should either before the ruling — Brett
approved PR #118 without ruling the byte, and the spelling is his. **What the
ruling now has to settle is two things rather than one:** which spelling a
pre-1000 instant takes in `metadata/dataset.csv`, and whether B-115's condition is
restated to name the ruled bytes at the same time. Found by a Codex review of
pull request 123 and escalated to Brett on 2026-09-16; it is deliberately left as
a stated conflict rather than a quiet edit, because the quiet edit would be an
agent choosing the byte.

*Retires when:* `queue/items/B-161.yaml` says, and this passage deliberately
does not restate it — it is the card's evidence, not a second definition. The
shape, for a reader deciding whether to open the card: a **ruling**, not an
implementation, but one that must also leave the queue **walkable** from itself
to a state where what the writers emit, what the profile admits and what the
validators check all agree, with every step of that walk filed as an item in the
repository that can finish it.

*(This said "**the ruling alone** — one spelling … together with whether B-115's
condition is restated" between the split and `c5e7f59` on 2026-09-16. That was
right for about an hour and then became an **under**-statement, which is the
dangerous direction: a reader could have treated the ruling as finished without
the re-vendor and pin work the walk needs. Caught by the Codex review of pull
request 137 — the second time the same edit was made to the card and not to this
passage, which is why the passage now points rather than copies.)*

**It said "and both implementations emit it, with a test pinning write → read
for a `POSIXct` below year 1000" until 2026-09-16, and that clause is now the
emission halves** — `B-206` (metasalmon) and `B-207` (metasalmonpy), each blocked
on the ruling and each naming the other. The split is a fix rather than a
rescoping: the old wording could not be satisfied inside the item's declared
`repo: metasalmon` at all, which is the claimable-and-unfinishable case
`queue/README.md` forbids and whose prescription is exactly this pair. It went
unseen because `claimable: false` meant nobody could take the item and discover
it. Caught twice by the Codex review of pull request 137 — once on the card, and
again here, on the `evidence` pointer, which is the copy the first fix left
behind. **A ruling, not a substitution**,
which is why the item is not claimable: padding the CSV side means reopening #93
item 1 deliberately — it ruled that `.ms_iso_date_columns()` leaves `POSIXct`
alone, *correctly*, because coercing an instant changes the separator, the zone
marker and whether a fractional second survives — and the only alternative is
accepting a platform-dependent instant year ecosystem-wide. Cross-references
B-115, B-145, #93 item 1; like B-115 it has to be ruled for both
implementations at once or it creates a parity row instead of closing one.

**`B-162` EML `calendarDate` renders `temporal_start` through a third
renderer.** `R/eml-export.R:1661` and `:1663` read
`as.character(temporal_start)` and `as.character(temporal_end)` inside
`.ms_eml_add_coverage()` (`:1603`) — a third rendering of one value in a package
whose contract is *one value, one rendering*.

**Filed as an observation and not a verified defect**, which is the strength it
was reported at and the strength it was confirmed at. On today's only path it
cannot diverge: the frame arrives as `pkg$dataset` from
`validate_salmon_datapackage()` (`R/eml-export.R:2915`), which reads
`metadata/dataset.csv` through `.ms_read_metadata_csv()`
(`R/package-helpers.R:2814`) with `col_types = cols(.default = col_character())`,
so every cell is character and `as.character()` is the identity. A typed instant
has never been driven through it.

*Retires when:* both lines render through the same renderer the two writers use,
**or** a test pins that all three agree for a typed `POSIXct`, **or** the
question is answered by-design and this closes with no code change. It becomes
real the moment any caller hands the EML builder a typed metadata frame — which
is exactly the situation B-115 established is reachable for the other two
writers — so the cheap close is the test.

**`B-163` The SDP atomic write set renames a staging file it never flushed.**
`.ms_sdp_extension_atomic_write_set()` (`R/sdp-extension-helpers.R:133`) stages
each replacement with `writeBin()` at `:186` and installs it with
`file.rename()` at `:240`, with no flush between; the rollback path — the
rename-aside at `:234` and the restore at `:206` — has the same shape. It is
**atomic against an aborted call and not durable against a crash**: a power loss
after a rename can leave a renamed empty file where the previous bytes were.

**The blast radius as reported was wrong in two directions and the corrected one
is the point of the item.** On `main`, what reaches the write set is
`write_salmon_datapackage()` through `.ms_commit_package_write()`
(`R/package-helpers.R:718`), the `set_sdp_*()` setters through
`.ms_set_sdp_metadata()` (`R/sdp-field-setters.R:850`), `apply_sdp_semantics()`
(`R/metadata-write.R:463`), `migrate_sdp_methods()` (`R/sdp-methods.R:560`) and
`write_sdp_observation_structures()` (`R/observation-structures.R:946`).
`create_sdp()`'s three sidecars are **not** on it today — they arrive with B-111
and PR #119, which is what that item does. And KNB publication, the
reproducibility manifest and measurement decompositions do **not** go through
the set at all: each has **its own** `tempfile` → `writeBin` → `file.rename`
helper with the identical gap (`R/knb-publication.R:865`,
`R/reproducibility-manifest.R:220`, `R/measurement-decompositions.R:537`), and
so do SSSOM (`R/sssom.R:870`), EML export (`R/eml-export.R:3007`) and ontology
fetch (`R/ontology_fetch.R:90`). Six private copies of one pattern, six copies
of one gap.

**The mirror half is not a divergence today, which corrects the report
directly.** metasalmonpy has **zero** occurrences of `fsync`; `atomic_io.py`'s
`atomic_write()` writes through `os.fdopen`, chmods, and calls `os.replace` with
no flush. The two implementations are therefore **identical in durability** and
no register row is owed. What differs is the *cost of closing it*: Python has
`os.fsync` in the standard library and base R exposes nothing, so R needs
compiled code, a new dependency, or an external `sync`. That asymmetry is an
argument for ruling once for both rather than letting Python close it quietly
and open a register row.

*Retires when:* Brett rules whether metasalmon takes on compiled code, a
dependency, or an external call to make an SDP write durable, and — if he rules
for durability — the staging file and its directory are flushed before the
rename with a test pinning the call, naming the six independent writers or
deliberately leaving them out.

**`B-164` #32's fix has no guard, and two vignettes written after it carry the
shape it closed.** #32 was closed 2026-07-21 under roadmap E5 by adding
per-chunk `purl = FALSE` to six vignettes and adding **nothing that would notice
a seventh**. Its entry already states the rule the two later vignettes break: *a
global runtime `knitr::opts_chunk$set(eval = FALSE, purl = FALSE)` is
insufficient because the check's tangle phase does not execute the setup chunk.*

`vignettes/migrating-to-sdp-0-3-0.Rmd` and `vignettes/tidy-data-for-sdp.Rmd`
each open with an `include = FALSE, purl = FALSE` setup chunk setting only
`collapse`, `comment` and `eval = FALSE`, then use bare ```` ```{r} ```` headers
for 18 and 7 content chunks. Reproduced 2026-09-15, in the built tarball rather
than by reading:

```
$ R CMD build .
  -> inst/doc/migrating-to-sdp-0-3-0.R   (209 lines)
     inst/doc/tidy-data-for-sdp.R        (86 lines)
     and NO .R file at all for the other nine vignettes

$ R CMD check --no-manual --no-tests --no-examples metasalmon_0.5.0.tar.gz   # R 4.3.3
  * checking running R code from vignettes ...
    'migrating-to-sdp-0-3-0.Rmd' using 'UTF-8'... failed
    'tidy-data-for-sdp.Rmd' using 'UTF-8'... failed
   ERROR
  * checking re-building of vignette outputs ... OK
  Status: 1 ERROR, 1 WARNING
```

`--no-tests --no-examples` narrows the run to the vignette steps, so the one
ERROR is this and nothing else; the WARNING is the container's `en_US.UTF-8`
locale and is not the package's. Both failures are the **first line** of each
tangled file — `readr::read_csv()` on a package directory the setup chunk would
have created had it run — so the re-tangle plainly happens in a session where it
did not.

**Framing it as "two vignettes fail" is what the re-check corrected, and the
correction makes the guard mandatory rather than merely desirable.** The check
step that catches this **does not exist on the R that CI runs**: the
`R-CMD-check` job on **R 4.6.1** prints `checking package vignettes` then
`checking re-building of vignette outputs` with no `checking running R code from
vignettes` between them. CI is green, and would stay green through any number of
further regressions. (Which R release dropped the step was not determined —
present on 4.3.3, absent on 4.6.1.) That **inverts** the warning in `AGENTS.md`
rather than repeating it: there a green local check hid a CI failure; here a
green CI hides a failure any user on an older R hits.

**Determined 2026-09-24, by the change that added the guard: R 4.4.0 stopped
running the step, by changing a default rather than removing the code.** In
`tools:::.check_packages()`, `R_check_vignettes_skip_run_maybe` reads
`_R_CHECK_VIGNETTES_SKIP_RUN_MAYBE_` with a default of `"FALSE"` at R's
`R-4-1-0`, `R-4-2-0` and `R-4-3-3` tags and `"TRUE"` at `R-4-4-0`, `R-4-4-3`,
`R-4-5-0` and trunk, read from `src/library/tools/R/check.R` at each tag in the
`wch/r-source` mirror; the `NEWS.Rd` at `R-4-4-0` does not name the variable.
When it is true and the vignettes are being re-built, the step runs only for a
vignette with a `.Rout.save`, and none here has one. `--as-cran` sets it on
every version, 4.3.3 included, so the reproduction above saw the step because
it ran without `--as-cran`. The function the step calls for each vignette,
`tools:::.run_one_vignette()`, fails on both files when called directly on
R 4.3.3 and completes on the other nine, which is exactly the guard's verdict.

*Retires when:* a test fails when a vignette relies on the global
`opts_chunk$set()` form instead of per-chunk `purl = FALSE`, demonstrated RED
against both files before either is fixed. The two fixes are not the item; the
guard is.

**`B-165` The metasalmonpy port of `write_sdp_semantic_closure()`.** The R
producer is **proposed in PR #121** (B-116, #116) and the port has **no queue
item**, unlike its two siblings B-124 and B-125. *Proposed* and not *shipped*:
that pull request is open as this is written, and its state lives in
`queue/items/B-116.yaml` and in the pull request itself rather than here — this
section's own preamble says state is not recorded in this file, and a sentence
calling an open change shipped is exactly the second copy that rule exists to
stop. It also mislabels the port's baseline, which is the reader-visible cost:
the Python side would be following an R behaviour that can still change in
review. **The specification is already written and is
deliberately not restated here**: *What metasalmon 0.5.0 owes the mirror* in
[`parity-deviations.md`](parity-deviations.md) gives it field by field, and the
release index in [`roadmap.md`](roadmap.md) carries the same addition to the
catch-up window. Both were written by PR #121, and both say in their own words
that the item is missing.

**It is not B-153 and it is not B-126**, which is worth stating because all
three are metasalmonpy and all three are 0.5.0-shaped: B-126 is the S5
*behaviour* port of the nine review functions; B-153 is the S5 *documentation*
half plus the version bump that closes the 0.4.0 → 0.5.0 window; this is a third
thing. Owed as a **port** and not a register row, because absence in Python is
lag rather than design.

*Retires when:* metasalmonpy exports one `write_sdp_semantic_closure(path,
evidence=None)` doing what the R producer does and `guides/semantic-review.qmd`
documents it. **The gap-not-abort shape is the part Brett ruled** (2026-09-12)
and must not become an exception on the Python side.

**`B-166` Re-vendor `sdp.rules.yaml` into metasalmonpy.** Measured 2026-09-15 —
metasalmon `main`, metasalmonpy `data/schema/` and smn-data-pkg `main` all carry
md5 `3c702a373409b23f9c58cb1e1a702c06`, and the reworded file on metasalmon's
B-106 branch is `2f6126c241ce637955604b75e48b9265`. So all three copies sit at
the pre-change bytes today, with the source change open as smn-data-pkg #8 and
metasalmon's re-vendor open as PR #120 — and metasalmonpy's with nothing open
for it at all. A **port, not a deviation** — the file is vendored
spec text rather than an implementation choice, so no register row, and a stale
vendored copy is a third answer to a question smn-data-pkg owns.

*Retires when:* metasalmonpy's copy matches smn-data-pkg's once smn-data-pkg #8
merges.

**`B-167` `SPECIFICATION.md` and four other documents still carry the reading
the reworded rules drop.** Five documents, six passages, carry *"resolves to a
shared vocabulary concept typed as a `sosa:Procedure`"* or its twin. **Which are generated was
established rather than assumed**, because regenerating and hand-editing are
different work and the report did not distinguish them:

| Site | How it is maintained |
|---|---|
| `SPECIFICATION.md:237-238`, `:265` | hand-edited |
| `template-source/salmon-data-package-template/README.md:15-17` | hand-edited |
| `examples/mixed-grain-example/README.md:15-16` | hand-edited |
| `docs/field-reference.md:64` | **generated** from `schema/frictionless/metadata/tables.schema.json:76` by `scripts/generate_artifacts.py`; carries a do-not-edit banner |
| `templates/salmon-data-package-template/README.md` | **generated** — copied verbatim from the `template-source` file and byte-identical to it |

Three source edits plus one regeneration therefore reach all six.

*Retires when:* every copy carries the reachability reading Brett ruled
2026-09-14, in wording that agrees with the rules file. **Rewording normative
spec prose is itself a semantic choice**, so the pull request has to say what
justified the new wording *other than* the rules file already carrying it — the
failure class `AGENTS.md` says code review structurally cannot catch — rather
than inheriting B-106's justification. `SPECIFICATION.md` calls itself the
human-readable validity specification and `docs/field-reference.md` defers to
it, so a spec disagreeing with the rules file is the spec being **wrong**, not
merely stale.

**`B-168` `.pytest_cache` is in no ignore file in the ecosystem, and a stray one
adds an `R CMD check` NOTE that muddies a baseline.** The report was **half
right, and the half it got wrong is why this is filed rather than fixed in
passing**. It read: *".pytest_cache is git-ignored but not in metasalmon's
`.Rbuildignore`"*.

**The `.Rbuildignore` half is true and has a measured consequence**, recorded
twice on 2026-09-15 by two agents who could not see each other. The B-106 run
found `checking for hidden files and directories ... NOTE / Found ...
.pytest_cache` on its *baseline* worktree and not on its own, and the B-116 run
recorded the same note as a baseline-only difference. Nothing excludes the
directory, so `R CMD build` packages it: a worktree where pytest has been run
and a fresh one produce different check output. In a fleet whose agents read
their result against a baseline run, that is noise in the one measurement the
baseline exists to provide.

**The git half is false in all three repositories.** `git check-ignore -v
.pytest_cache` **exits 1** in smn-data-pkg, and the Python block of every
`.gitignore` here is `__pycache__/`, `*.py[cod]`, `*$py.class`, `*.so`,
`.Python` and virtualenv entries with no pytest line — metasalmon line 69,
metasalmonpy line 79, smn-data-pkg the same. What actually keeps it out of `git
status` is that **pytest writes `.pytest_cache/.gitignore` containing a single
`*`** when it creates the directory, so every file inside ignores itself:
`git check-ignore -v .pytest_cache/CACHEDIR.TAG` reports
`.pytest_cache/.gitignore:2:*` as the matching rule. That is the guard shape
`AGENTS.md` warns about seen from the far side — the protection is a
third-party artifact nobody in the repository knows about, it stops silently if
pytest changes it, and reading the repository alone tells you nothing is wrong.

**The item is filed against metasalmon and not smn-data-pkg**, deliberately:
smn-data-pkg has **no `.Rbuildignore` at all** and is not an R package (no
`DESCRIPTION`, no `NAMESPACE`), so the half with a consequence exists only
here.

*Retires when:* metasalmon's `.Rbuildignore` excludes `.pytest_cache`, so a
checkout where pytest has been run builds the same tarball as a fresh one; and
`.gitignore` names `.pytest_cache/` beside the `__pycache__/` entry it already
carries, here and in the two siblings that run pytest. *Why this severity:* nothing is
committed today and it is one line per repository — and filed rather than
dropped because the next person to check re-derives the same wrong answer.

**`B-169` Workshop session 6's gap callout goes stale and its publication chunks
become runnable when the closure producer ships.** #116 finding 1 names two
downstream surfaces to revisit when a producer ships; the post-review vignette
is the other and is already revisited on PR #121's branch, so this is the
remaining one.

**Not verified against the repository, and this entry says so rather than being
filed as though it had been.** `salmon-data-standards-workshop` is neither
checked out on the machine that filed this nor readable from the session, so the
callout and the count of four `eval = FALSE` publication chunks come from **#116
finding 1 as recorded 2026-08-25** (workshop PR #5: session 6 states the gap in
a callout and tells learners plainly that a complete deposit is not reachable
unaided, which is why its four publication chunks stay `eval = FALSE`) and from
PR #121, which names the same surface as not done for the same reason. Whoever
claims it reads session 6 first and corrects the count if it has moved.

**The deliverable is a patch and its pull-request text shown to Brett in chat,
never a push.** `salmon-data-standards-workshop` is the member repository
`HUB.md`'s participation table records as having one collaborator other than
Brett, in commits and issues, so the standing authorization does not reach it —
neither the work-branch push nor the draft pull request.

*Retires when:* session 6 no longer tells learners a complete deposit is
unreachable unaided, and its publication chunks run.

**`B-170` The roxygen2 version pin is a release behind the toolchain.**
`DESCRIPTION` records `Config/roxygen2/version: 8.0.0`; the installed toolchain
is roxygen2 **8.1.0**. Running the namespace roclet produces a 20-line
`NAMESPACE` diff plus the version bump, so any agent running
`devtools::document()` must carry that churn into an unrelated diff or revert it
by hand — which is what PR #121 did, and recorded.

**The churn is narrower than reported, and the correction changes how the cost
is judged.** 8.1.0 does not rewrite *every* `importFrom` directive; it collapses
the directives of a package with more than one imported name into one multi-line
directive. So the five `dplyr` lines and three `rlang` lines become two blocks,
while `importFrom(tools,toTitleCase)` and `importFrom(utils,askYesNo)` come out
byte-identical:

```
-importFrom(dplyr,"%>%")          +importFrom(dplyr,
-importFrom(dplyr,coalesce)       +  "%>%",
-importFrom(dplyr,filter)         +  coalesce,
 ...                              ...
 importFrom(tools,toTitleCase)     importFrom(tools,toTitleCase)   <- unchanged
```

*Retires when:* Brett rules which version metasalmon pins, `DESCRIPTION` carries
it, and `NAMESPACE` is regenerated under it in the same commit so the next
`document()` run produces no diff. Not claimable: a pin is a statement about the
toolchain the project supports, so an agent choosing one would be inventing a
policy rather than doing work.

**`B-171` The code-resolved `sosa:usedProcedure` direction of B-116's two
canonical sets is held by construction and no fixture.** B-116's central claim
is that the two canonical sets *legitimately differ and neither can be reasoned
from the other* — and only one direction of it has a fixture. In both
`make_eml_test_sdp()` and the shipped Fraser coho example the difference is
exactly one row, `smn:Observation`, a review target and not a vocabulary term
because it is the table's `observation_unit_iri`.

The other direction — an IRI reached through a code value, which is a
vocabulary term and not a review target — is held by construction in
`.ms_closure_iri_roles()` (`R/semantic-closure.R:351` on PR #121's branch),
whose fallback returns role `method` for an IRI in the measurement set carrying
no `dictionary_role` row. **Nothing reaches that fallback**: the only matches for
`method` in the new test file are `sort(..., method = "radix")`. The branch's
workpad names it as a testing gap rather than leaving it implied, which is why
this is a fixture item and not a defect report against the producer.

*Retires when:* a fixture binds a column with `component_relation_iri` =
`sosa:usedProcedure` whose `codes.csv` `term_iri` lands in the measurement set
and in no review target, and a test asserts it reaches
`metadata/semantic_vocabulary.csv` and not `reviewed_semantic_selections.csv`.

***`B-172` PR #121 claims four guards state their retirement condition in the
source, and one does not — absorbed into PR #121, no item file.*** Its Guards
section reads *"Four, all with retirement conditions in the source and restated
in the workpad."* `R/semantic-closure.R` as first pushed on that branch contains
**exactly two** `Retires when:` comments — `:117` for `.ms_closure_source_url()`
and `:573` for `.ms_closure_set_mapping_digest()` — and the `REVIEW REQUIRED:`
rationale placeholder is constructed at `:923` with no retirement condition
anywhere near it.

The condition exists and is a good one (*the review API records a rationale for
every accepted slot, or a publication gate refuses the marker, which is a
decision nobody has made*), but it lived only in the pull-request body and in
`.hub/workpad.md` item 4 — and a pull-request body evaporates, which is why this
repository writes such things into files. The fourth guard, the two
`collation_sensitive_fns` entries, carries the rest of that list's condition
rather than one of its own; the workpad says so outright and that is a
defensible reading of an enumerated list, so it was never part of the finding.

**Why there is no `B-172.yaml`, and it is the scheduling rather than the
evidence.** The item was filed `blocked_by: [B-116]`, which is the worst possible
ordering for it: the queue lets a blocked item be claimed only once its blocker is
`done`, so a contract violation would have merged with PR #121 and its one-line
fix would have arrived after it, in a separate pull request, for a comment the
author was standing next to. The fix belongs in the change that introduced the
gap. **PR #121 now carries the comment**, at the placeholder's construction site
rather than near it, ending:

> *Retires when:* every accepted slot has a recorded rationale to read, so a
> target without one is a defect rather than a row to mark. Concretely: when
> `accept_suggestion()` requires a `decision_reason` and `apply_sdp_semantics()`
> carries it through to `semantic_suggestions.csv` for every accepted row, this
> branch becomes unreachable and the marker, the `placeholders` return value and
> the warning all go together, replaced by an abort naming the slot.

That is the whole of what the item asked for, so nothing is left to narrow it to
and the item was deleted rather than left as work that is already done. The
`B-172` id is retired unused and the gap between `B-171` and `B-173` is the record
of it. **Re-file if PR #121 merges without that comment** — this entry is written
on the state of that pull request on 2026-09-16, not on a merge, and the absorbing
change had not yet been pushed when this was written. Found by a Codex review of
pull request 123, which read the `blocked_by` rather than the evidence and was
right to.

**`B-173` `hub_queue.py` silently truncates an unquoted value at the first
` #`, and `lint` reports OK.** A thirteenth finding, and the only one here that
was **not** recovered from a workpad: it was found by tripping over it while
filing `B-164` above.

That item's file said:

```yaml
title: Backlog #32's fix has no guard, and two vignettes written after it carry the shape it closed
```

`hub_queue.py list` rendered the title as the single word **`Backlog`**, and
`lint` printed `OK`.

`strip_comment()` (`scripts/hub_queue.py:302`) cuts an unquoted value at the
first ` #`. That is correct YAML and the schema block at the top of that same
file documents it — *"A value that contains `#` must therefore be quoted, which
is why `legacy` is written `'#53'`"*. **The defect is not the rule; it is that
breaking the rule is silent and the guard says OK.** A truncated title is still
a valid title, so every existing check passes, and the only signal is a human
reading a rendered block weeks later and finding a sentence that stops
mid-thought. That is the failure this queue was built to remove, occurring
inside the queue's own validator: the file on disk and the fact the client reads
have quietly become two different things.

The exposure is one-directional and worth naming. A backlog citation of the form
`#N` is the **single most likely** thing to appear in `title` and
`retires_when`, because every item migrated from this file cites one — so the
one construction the stripper eats is the one the fields are full of.

**It was already live on `main`, in two items, and had been for weeks.** A sweep
of all 110 item files for an unquoted value containing ` #` found exactly two,
and they are `B-124` and `B-125` — the pair `B-165` above is filed beside:

```
$ python3 scripts/hub_queue.py list        # before
  B-124    Port the validator checks of        [P1; blocked by B-49]
  B-125    Port the categorical inference of   [P2; blocked by B-95]
```

Both titles end mid-phrase, because both cite `#49` and `#95`. Both are quoted
now, in the same change as this entry, and the sweep is the thing to re-run
rather than the fix to remember. `lint` reported `OK` on them throughout.

*Retires when:* `lint` refuses, or warns by name, when `strip_comment()` removes
text from a value that is not a comment — at minimum for `title` and
`retires_when` — demonstrated RED against a title reading `Backlog #32's fix has
no guard`. A complete fix compares the stripped value against the raw one and
refuses when the removed text does not look like a comment; a cheaper partial
one refuses any unquoted value containing `#`, which also catches the case where
the truncation happens to leave a plausible sentence behind.

### The 2026-09-16 filing of #111's mirror half

**One item, and the only new thing about it is the queue file** — the evidence
was written by the change that created the gap. metasalmon PR **#119** closed
**#111** (queue `B-111`) and, on the same branch, recorded in
[`roadmap.md`](roadmap.md)'s metasalmonpy release index and in register
[row 53](parity-deviations.md) that the Python half was not done, that it would
**not** retire with the R half, and that **nothing in the queue covered it**.
`B-179` is that item, and each of those two records now names it. Headed by its
**queue id** for the reason the two sections above give, and **state is not
here**: whether it is icebox, ready, claimed or done lives in `queue/items/`,
and this section is what its `evidence:` pointer resolves to.

**`B-179` metasalmonpy's three `create_sdp()` sidecars are still
unlink-then-rewrite, and its widest window is wider than R's ever was.** Read
2026-09-16 against metasalmonpy `main` `1f510c9`, at the call sites rather than
from the register:

| Site | Shape |
|---|---|
| `package_io.py:388` | `_replace_create_output(path)` — `path.unlink()`, and the caller renders the replacement afterwards |
| `package_io.py:1545` | `README-review.txt`: unlink, then `readme_path.write_text(...)` |
| `package_io.py:1820` | `semantic_suggestions.csv`: unlink, then `suggestions.to_csv(...)` |
| `package_io.py:1838` | `metadata/metadata-edh-hnap.xml`: unlink, then **`read_salmon_datapackage(pkg_path)` at `:1839`**, then `edh_build_hnap_xml(...)` |

The last row is the difference from R and it is not a detail: the whole package
is read and parsed from disk **after** the previous EDH file has been destroyed,
so every read and parse failure of every file in the package sits inside the
destroyed-file window too. R built from the in-memory `artifacts$dataset_meta`
and never had that. Register row 53 measured the consequence during S10 chunk H
on 2026-08-22 rather than inferring it — 5479 bytes of previously written XML
deleted with nothing in their place — and said in advance that closing R's half
would leave this standing. It has.

**This is a live data-loss path, not a missing feature**, which is the reason it
is owed as work rather than as bookkeeping. Re-running `create_sdp()` regenerates
all three files, so the loss only bites a copy the user has changed — and all
three are exactly that kind of copy: an annotated `README-review.txt`, a
`semantic_suggestions.csv` carrying review decisions, or the EDH XML of a
package whose metadata has since moved on. The three files a re-run cannot
reproduce are the three files at risk.

**The port uses `atomic_io.py`, and the one thing it must get right is where the
abort goes in.** metasalmon's `tests/testthat/test-create-sdp-sidecar-atomicity.R`
is the model: three abort injections at the three **render** steps, each
asserting the prior file is byte-identical afterwards, plus a happy-path
round-trip and a direct-filesystem-call guard. **Injecting at the install instead
proves nothing** — a staged-sibling rename leaves the prior bytes in place by
construction, so such a test passes on the unfixed code. The R run learned a
second lesson by hitting it, and it transfers directly: **key each hook on
content, never on the destination path**, because the post-fix render writes into
a staging file and a path-keyed hook silently stops injecting while the test
still goes green (R's suggestions hook is keyed on the frozen 19-column target
row for exactly this reason). In Python, `edh_build_hnap_xml` is already
render-level and survives the fix; a hook on `Path.write_text`, or a `to_csv`
hook keyed by its path argument, does not.

**A second record is owed with or before the port, and it is a correction rather
than a new row.** metasalmonpy's `PARITY.md` copy of row 53 still describes the
sidecars as unlink-then-rewrite *"on both sides"* and cites
`R/package-helpers.R:1387-1392` for a `.ms_replace_create_output()` call PR #119
deletes. Once #119 merges, the two registers disagree about which side is
defective, with nothing in either file saying which is right — the failure mode
both `AGENTS.md` files name when they say to read the other file rather than
trust the one in front of you. Every one of that row's **Python** line citations
has drifted too, measured the same day: `:1506` → `:1545`, `:1738` → `:1820`,
`:1755-1760` → `:1838-1841`, and the `write_salmon_datapackage()` call it credits
at `:1706` is at `:1788`. The correction is the row's claim, not its line
numbers; the drift is worth recording only because re-reading the call sites is
what a corrector has to do anyway. The correction reaches one more place, found
while checking those call sites: the docstring of
`test_create_sdp_inherits_the_transactional_package_write` in
`tests/test_write_datapackage_abort_safety.py` states that the three sidecars
"are still unlink-then-rewrite and are NOT covered here" — true today, and the
sentence the port falsifies.

**One thing for the porter to settle rather than discover, because the two
registers already name different writers.** Row 53 here says the port goes
through `atomic_io.py`; the twin's retirement clause says `_atomic_write_set()`.
Both exist in metasalmonpy — `atomic_io.atomic_write(data, path)` is the
single-file staged-sibling rename, and `sdp_methods._atomic_write_set()` is the
rollback-capable set that mirrors `.ms_sdp_extension_atomic_write_set()`, so a
one-entry call to it is the literal analogue of R's
`.ms_sdp_extension_atomic_write()` wrapper. Either satisfies *render to bytes,
then install by rename*. **What must not happen is a third mechanism**, and the
R half's reasoning for keeping the three as three transactions rather than one
set transfers unchanged: they are independent files written at different points
in `create_sdp()`, the harm is a destroyed file rather than a partly-updated
group, and the suggestions branch can also *delete*, which a write set has no
operation for.

**A port and not a deviation**, so no numbered row is added to
[`parity-deviations.md`](parity-deviations.md) and row 53 is neither renumbered
nor duplicated: absence in Python here is ordinary "R shipped first" lag, not a
chosen difference, and a shared defect one side has fixed is not a design
decision to register.

**It is not `B-163` and it is not `B-165`**, which is worth stating because all
three touch the same writers. `B-163` is the `fsync` durability gap in the atomic
write **set**, and its own text records that the mirror half is *not* a
divergence today, because metasalmonpy has zero occurrences of `fsync` and
`atomic_io.atomic_write()` calls `os.replace` with no flush either — that item is
the write set never flushing, and this one is Python never reaching the writer at
all. `B-165` is `B-116`'s mirror half, `write_sdp_semantic_closure()`.

*Retires when:* metasalmonpy's three create-owned sidecar writes render to bytes
and install through the `atomic_io.py` writer, `_replace_create_output()` has no
callers, and the EDH path either builds in memory the way R does or brings its
whole read inside the transaction — pinned by three abort injections at the
render steps, each demonstrated RED against the pre-fix code, with the
`PARITY.md` correction landing in the same change.
### The 2026-09-16 orchestrator filings

**Four items filed by the orchestrator on 2026-09-16, none of which had a
backlog entry until Codex asked where the evidence was.** Each carried
`evidence: knowledge/backlog.md` and appeared in that file nowhere — the exact
shape the agent brief had been rewritten to warn about hours earlier: *"a
dangling pointer is quieter than a stale copy, because nothing contradicts
anything and the reader simply finds nothing."* Written four times in one
sitting by the author of that sentence, which is the useful part of the record.
Items filed by agents the same night (`B-161`, `B-173`) carry entries; the
difference is that an agent follows a written protocol and the orchestrator was
working from memory.

**`B-180` `AGENTS.md`'s no-absolute-paths rule for bundle cards is enforced
nowhere in bundle prose.** Three live violations on `main`, measured
2026-09-16: `knowledge/plans/2026-08-12-ontology-alignment-pass.md:58` and
`knowledge/plans/2026-09-04-salmon-science-foundry-concrete-plan.md:1958`, each
a tilde-rooted path inside a command, and
`knowledge/plans/2026-06-24-alice-assmar-metasalmon-report.md:236`, a literal
temporary-directory path in a `--body-file` argument.

`scripts/hub_queue.py` already owns the regex and an `absolute-path` problem
class and applies it to queue item fields only, so the guard stops at the queue
boundary while the rule is written about `knowledge/`. **Two things have to be
settled before the guard is written, and a naive regex gets both wrong.** What
counts: a tilde is not literally absolute, and two of the three sit inside
commands rather than naming repository files, so only the third is plainly the
case the rule is about. And citation: **the item was itself refused by `lint`
on first write, for quoting the third violation's path verbatim in the field
describing it.** A rule over prose that cannot tell a cited path from a used one
turns every card documenting a violation into one.

*Retires when:* `lint` scans `knowledge/` prose with the same regex, red against
the case the rule names rather than against every tilde.

**`B-185` an undeclared `*_iri` column is swept by the validator and missed by
the metadata review, in both implementations.** Measured 2026-09-16 on the
metasalmonpy branch: an `*_iri` column hand-added to `tables.csv` is collected by
the review-marker sweep and **not** by `review_metadata()`'s scan, which reaches
schema-declared fields only — because every row it prints has to be a runnable
`set_sdp_*()` call. Scan empty, validator refuses.

**This is B-174's residual, not its sibling**, which is why it is
`blocked_by: [B-174]`: B-174 closes the declared-field case, and this is what is
left over — a field the scan cannot reach **by design** rather than by oversight.
Whoever takes B-174 meets the fork and must not quietly widen the scan through
it; metasalmonpy hit it and pinned the residual in
`test_an_undeclared_iri_column_is_still_missed` rather than closing it. Closing
it means printing a call that cannot be run, or letting a setter write an
undeclared field — a decision about the printed-call contract, which is why the
item is `needs_brett` rather than claimable. Both languages are identical here,
so it is a port and not a `parity-deviations.md` row.

**`B-186` `lint` accepts any `stream` value, so a padded `S05` omits an item
from its own stream view.** Measured 2026-09-16: `lint` lists `stream` among the
known keys and validates only that it is **present**, never what it holds. Five
items were filed with `S01` and `S05`, `lint` reported `OK` on all five, and the
queue's convention is unpadded — `S6`×18, `S5`×14, `S10`×12, down to `S8`×1 —
with the `items:` block filter matching the string exactly. So a padded value
silently omits the item from its own stream view while every check passes.

Same shape as `B-173` and the third of that family in one day: a field wrong in
a way no check can see, whose only symptom is an absence somebody has to notice.
**Found by Codex review, not by the queue** — the five bad values were written,
linted clean, and would have merged.

*Retires when:* `lint` refuses a `stream` value naming no `S-` item, red against
a padded `S05`. Enumerate from the `S-` item files rather than a hard-coded
list, which would be a fourth copy of a fact `queue/items/` already holds.

**`B-187` `hub` reads the queue from whatever checkout it is run in, and says an
item does not exist when the tree is stale.** Found 2026-09-16 by dispatching
four agents at a checkout nobody had noticed was **67 commits behind**: a session
branch at the tip `origin/main` had when the night began, carrying a
`scripts/hub` 19 lines old and a `queue/items/` missing everything filed since.
`HUB.md` and the dispatch brief both send agents there for read-only commands,
so four claim commands went to it and **for two the item file did not exist in
that tree at all**.

**The defect is the message, not the refusal.** `hub claim B-165` answers *"no
such queue item"* for an item that does exist: true about the working tree, false
about the queue, and an agent that believes it reports the item missing rather
than the checkout stale. `list` is worse, because it **succeeds** — it renders a
stale queue with nothing saying so.

Two things the item records that are easy to get wrong. Sending agents to a
worktree off `origin/main` is **already** the rule (`HUB.md` § *Isolation*) and
one of the four did exactly that unprompted, so the gap is not the instruction;
it is that the client cannot tell a reader when the tree it read is not the
queue. And **the fix cannot live only in the client**: a checkout stale enough to
show the defect has a `scripts/hub` too old to contain the check, so a
client-side comparison protects only checkouts that already have it. Closing the
observed bootstrap failure needs something independently current — a dispatch-time
check, or a refresh enforced before the checkout-local client is invoked.

*Retires when:* an invocation against a stale tree names staleness, the distance
and the branch rather than reporting absence — demonstrated RED from a checkout
that predates the fix, which is the case that matters.
### The 2026-09-16 review-coverage asymmetry

**`B-190` Codex runs a security review on every metasalmon pull request and none
on any metasalmonpy one.** Measured 2026-09-16 over every pull request either
repository has had under Codex, by counting Security Review rows in the review
summary comment:

```
metasalmon     #121 #126 #127 #128 #129 #130 #131   ->  7 of 7 have one
metasalmonpy   #28  #29  #30                        ->  0 of 3 have one
```

It is a per-repository Codex setting; nothing in either tree selects it.

**The mirror contract is what turns a settings difference into a defect.** The
same behaviour lands in both repositories by design, so a class of defect caught
on the R side is a class *not looked for* on the Python side — and the asymmetry
is invisible from inside either pull request, because a Python review that found
nothing reads exactly like an R review that found nothing.

**Measured consequence, the same night.** metasalmon pull request 121's
**security** review raised the symlinked-output finding at
`R/semantic-closure.R:642`, which its code review had reached only in part: the
security review named `metadata/eml-mapping.yml`, which the code review missed
entirely; it covered linked roots and intermediate components rather than final
entries alone; and it forced the hard-link question to be answered explicitly
rather than left implied. **`B-165` ports that exact producer into
metasalmonpy**, so the Python half of a fix that a security review found will not
get a security review.

*Retires when:* Brett enables the security review for metasalmonpy and a later
metasalmonpy pull request shows a Security Review row — **or** records the
decision not to, with its reason, in `knowledge/questions.md`, at which point the
mirror contract should say that review coverage is deliberately asymmetric, so
nobody reads a clean Python review as the same assurance an R one gives.
### The 2026-09-16 closure-port findings

**Four findings the B-165 run named and deliberately did not absorb**, filed as
`B-191` to `B-194`. Two are shared residuals present identically in both
implementations, one is the source of a defect already fixed in the mirror, and
one is a coordinating-system defect that three separate agents worked around in
a single night without knowing about each other.

**`B-191` the metasalmonpy suite only collects when its checkout directory is
named `metasalmonpy`.** Measured on clean `main` under pytest 8: **908
collection errors against 907 passes**, flipping on the directory name alone.

**The hub protocol guarantees the breaking name.** `HUB.md` keys an agent
worktree as `<owner>-<repo>-<item>`, so every metasalmonpy worktree is named
`salmon-data-mobilization-metasalmonpy-B-nnn` — and none of them collects.
**B-124, B-125 and B-165 each nested a second directory named `metasalmonpy`
inside their worktree to get a suite to run, none knowing the others had.** A
workaround rediscovered three times in one night is a defect with an interest
rate.

**CI is green only by coincidence**, because `actions/checkout` happens to check
out into a directory named for the repository, so nothing in the pipeline will
ever report this.

*Not reproduced independently:* this container has no pandas, so the import fails
before collection is reached. The 908/907 figures are the B-165 run's
measurement. The fix is the import route in metasalmonpy, and nowhere else.
*(Corrected 2026-09-23. This sentence offered the worktree key in `HUB.md` as an
equally good fix until then, a week after the item's own condition had ruled it
out: renaming the key leaves a checkout at any other path failing, and `HUB.md`
is outside the item's repository and Brett's under class 7. The reasoning is
under* The 2026-09-16 review-and-bookkeeping round *below; the item file was
corrected on the day and this paragraph was not.)*

**`B-192` the publication vignette's description of the review-target set makes a
reader break their own package.** `vignettes/post-review-package-publication.Rmd`
calls it the measurement set *"plus each table's `observation_unit_iri`"*. Both
halves measured 2026-09-16: neither implementation's canonical-review-target
builder references the used-procedure resolver at all — **zero occurrences** of
`used_procedures` in `.ms_eml_canonical_review_targets()` or Python's
`_canonical_review_targets`, while the canonical *measurement* set does call it —
and the ledger reader enforces an **exact** set, collecting any key outside the
canonical targets as `unexpected` and refusing the ledger.

So the sentence does not describe a redundant row. A reader who follows it adds a
target for a code-resolved procedure and **their package stops validating**,
which is the opposite of what the vignette is for. Both directions need saying:
an `observation_unit_iri` is a review target and not a vocabulary term; a
code-resolved `sosa:usedProcedure` is a vocabulary term and not a review target,
because it comes from the data rather than from a metadata field.

**The Python twin is already fixed**, in metasalmonpy pull request 31 — whose
prose was transcribed *from* this vignette. So this is the **source** of that
defect rather than its mirror, which is the unusual direction and the reason it
is filed against metasalmon.

**`B-193` both sidecar spellings present: the writer refuses, the producers
proceed.** `write_eml_from_sdp()` aborts when a package carries both
`eml-mapping.yml` and `eml-mapping.yaml` — the conflict its default-path helper
exists to detect — while the closure producer hard-codes the `.yml` path instead
of routing through that helper, and writes happily to the file the writer would
have refused the package over. Measured identical on both sides, with
byte-identical producer output, so the two implementations agree; what they agree
on is answering one question two ways inside one package.

**Brett's, and that is why it was filed rather than fixed.** Making the Python
producer raise where the R producer does not would be a deliberate divergence
requiring a `parity-deviations.md` row, and a port may not open one. The B-165
agent measured it, declined, and filed it. *Recommended shape:* one cross-repo
change routing **both** producers through the shared helper, so the conflict is
detected once and in one place.

**`B-194` a sidecar declaring one output path twice silently loses a file.**
Present and identical in both implementations, so a shared residual rather than a
divergence. *Why this severity:* a sidecar is hand-edited and the duplicate has to be
written deliberately — but the failure is **silent**: the second write wins, the
first output is simply absent, and the digests recorded in the sidecar are
consistent with the file that survived, so nothing downstream reports anything.

---


---


---


---

## Code review of the implementation (2026-06-25)

A `/code-review` of Codex's implementation surfaced 10 findings (one confirmed
correctness bug + cleanup/test/altitude items). Resolved on this branch (full
suite green: 1281 pass / 0 fail):

- **Confirmed correctness (the bug #2 fix was only half-applied):** the no-gain
  exploration *skip* branch still returned a re-sorted shortlist paired with the
  original positional selected index. Fixed (returns the original record) +
  regression test. See item #2 above.
- **Dead context params:** removed the now-unused `context_files`/`context_text`
  from `.ms_prepare_context_chunks`, `.ms_llm_prepare_record`, and
  `.ms_llm_explore_record` (the pre-collected chunk pool is the sole input).
- **Silent column drop:** `.ms_semantic_discover_targets` now fails loud on any
  column outside the target-row contract instead of quietly subsetting it away.
- **DRY LLM arg surface:** the duplicate suggest-args identity helper was replaced
  by one canonical `.ms_llm_arg_names()` collected via `mget()` in
  `.ms_llm_review_plan()`, so the arg names live in exactly one place.
- **Batch fallback observability:** the per-key fallback *reasons* are now
  surfaced in the warning (not just the keys), and duplicate-key handling no
  longer clobbers a more specific first-occurrence reason.
- **`reject_shortlist` now has distinct behaviour:** a rejected shortlist that
  exploration cannot resolve escalates to `request_new_term`
  (`.ms_llm_escalate_unresolved_rejection`), surfacing the likely ontology gap;
  the distinct `llm_decision` is preserved through the batch/validator layers.
  Regression test added.
- **Tests + docs:** added dep-free four-scope (`target_sdp_file`) discovery
  coverage and a value-level LLM row-contract assertion; documented the
  intentional `inferred_*` return-slot naming and the deliberately divergent local
  `first_non_empty()` helper.

Deferred (unchanged): the open/deferred items in the snapshot above —
request-builder convergence (#31/#3), encoding detection (#6), create-time EDH XML
guard (#4), basename source disambiguation (#5), factor-scope `dataset_id` key
(#8), and real `AGENTS.md` content (#9).

### The 2026-09-16 review-and-bookkeeping round

**One Codex review found the same defect twice, and the audit it prompted found
five items sitting in `ready` with their work already delivered.** The review is
of metasalmon pull request 134 and arrived five and a half minutes before that
pull request was merged, which is its own lesson and is filed as `B-196`.

**Two items were claimable and unfinishable at once.** `B-191`'s retirement
condition ended by offering the `HUB.md` worktree key as an equally good
alternative to fixing metasalmonpy's import route. It is neither: renaming the
key makes hub-created checkouts collect while leaving the suite dependent on its
directory name, so the opening clause — a checkout at *any* path collects and
passes — stays false, and the item would retire with its own condition unmet.
And `HUB.md` is in metasalmon while that item's `repo` is metasalmonpy, so the
alternative was outside the claim's scope and reserved to Brett besides.
`B-194` required "a test in each implementation" and told the claimant to fix
both sides in one change while naming metasalmon in `repo`. Split into `B-194`
(metasalmon) and `B-195` (metasalmonpy), which is the convention the ecosystem
already follows for `B-111`/`B-179`, `B-115`/`B-145` and `B-112`/`B-144`.

**The generalisation was measured unmechanizable, and that is the useful part.**
Matching member repository names in `retires_when` across claimable items flagged
**29 of about 80**, nearly all legitimately naming another repository as evidence
or as a mirror pointer. Narrowing to a both-sides requirement phrase with no
mirror id named flagged **four, and passed both items the rule was written to
catch** — `B-191` and `B-194` each name related ids for unrelated reasons. A
guard whose real scope is narrower than its claimed scope is what `AGENTS.md`
calls worse than a missing guard, so no rule was added and the check lives in
`queue/README.md` as a filing rule instead.

**`B-196` a green check run measures the base as it stood at the last push.**
All three checks were green on pull request 118's head `b38e824`, and merging it
would have turned `main` red: `B-140`'s `validate_workpads()` rule landed in pull
request 127 afterwards, and 118's head still carries the `.hub/workpad.md` that
rule forbids. `HUB.md`'s delegated conditions already name two ways a check
reading goes wrong — inferred from a local run, and no checks at all, which is
the shape a merge conflict takes — and this is a third that neither covers,
because the checks exist, were read off GitHub, and are green.

**Five items were in `ready` with their work delivered.** `B-0`, `B-143` and
`B-150` moved to `review`; `B-44` moved to `needs_brett`, for the reason in the
next paragraph; and `B-115` went to **`done`**, because pull request 118 merged
while this branch was open. It was written here as `review` and was wrong within
the hour — the shortest a wrong state has lasted in this queue, and only because
that merge happened to be watched. None of the others had landed: `B-143` is
salmon-domain-ontology pull request
30, a draft whose own body says not to merge it before `B-107`; `B-0`, `B-44` and
`B-150` are patches to a shared repository that correctly were never pushed.

**`B-44` was the live hazard, and the lock is what failed.** Its claim ref tip is
a `beat` with no `branch` field and no `handoff`, so the lease and the reclaim
grace both elapsed and claimability test 4 passed. `./scripts/hub ready` listed
it as the only available item, at **P1**, which is the lowest severity number and
therefore what step 2's selection rule picks first — pointing the next agent at a
103 KB patch with a four-gate self-test that already exists. The item's `state`
field was the only thing protecting it, which is the reverse of the design: the
lock is meant to be the atomic protection and the state the readable copy of it.

**It went to `needs_brett` rather than `review`, and the first answer was
wrong.** `review` was the obvious move and a Codex review of pull request 135
caught what it claimed: `review` means the hand-back protocol completed, and for
`B-44` it did not. The handoff could not simply be appended either — `hub done`
refuses a claim held by another agent (`scripts/hub:1782-1785`), and forging that
agent's token on the claim ref is the only way past it. `needs_brett` is also the
honest state on the merits twice over: the deliverable is a patch to a **shared**
repository, so landing it needs the push credential Brett holds, and the restored
`duplicate_label` check is red on `main` because `gcdfo:WildSalmonPolicy` and
`gcdfo:WildSalmonPolicyTheme` share an `rdfs:label`, which is the term decision
filed as `B-136`. The claim ref is still inconsistent and wants a `hub reconcile`
expiry release or a hand repair.

**Three finished hand-backs existed only in places that die with the container.**
`B-0`, `B-44` and `B-150` — **161 KB** of verified work with recorded
demonstrations — lived in unpushed worktree branches and a session scratchpad.
The claim ref proved the work existed and could not produce a line of it. Now
exported to `.hub/handbacks/<id>.patch` as `git format-patch` output, which
`.Rbuildignore` keeps out of the tarball. The remaining question is Brett's: a
patch to a shared member repository has no durable home that is not this
repository.

### The 2026-09-16 network-guard finding, and the changelog window

**`B-197`: one test makes a live call it does not need, so a DataONE outage reds
every `check` run that executes while it lasts, whatever the diff.**
Measured on pull request 137, whose entire diff was one queue item and one
backlog section — both excluded by `.Rbuildignore` and reachable by no test.
`check` went red with `Error accessing https://cn.dataone.org/cn: Server error:
(503) Service Unavailable`, from `dataone::CNode("PROD")` at
`test-knb-publication.R:1129`.

**Ruled out as the pull request's three ways**, which is the part worth copying:
the diff touches nothing R runs; `check` was green on the base commit `a592c23`;
and **a re-run of the identical commit went green** minutes later — same code,
same sha, different third party. That third check is what turns a plausible story
into a demonstration, and it is the one re-run the drive-to-green rule allows for
exactly this case.

The missing guard is specific. The test calls `skip_if_not_installed("dataone")`,
which checks that the **package** is present and never that the **service** is
reachable, and no test in that file calls `skip_if_offline()`. `B-132` is the
same shape for the live SDP bundle fetch, which is why `B-197`'s retirement
condition requires sweeping the file rather than fixing the one instance that
happened to fire.

**The remedy is to remove the call, not to skip on it, and the first version of
this item had that backwards.** It asked for a skip — which, under an outage,
throws away the assertion that both nodes are checked. `AGENTS.md` warns that a
green *offline* run is not full coverage, so a skip *reduces* coverage exactly
where removing the call would keep it. And the call is removable, because it is
not load-bearing: the test already builds `member_node` locally with
`methods::new("MNode")` and an `@identifier`,
`.ms_knb_lookup_node_system_metadata()` is mocked, and `coordinating_node` is
used for precisely two things — the `cn` slot of the `D1Client` and
`coordinating_node@identifier` in the closing `expect_identical` — so a `CNode`
built the same local way serves both. `skip_if_offline()` is for the tests where
the live service genuinely *is* the thing under test — **and even there it is
not enough on its own**, which `B-132`'s card already measured: it proves the
host *resolves*, not that the request completes, and the outage that produced
this item was a 503 from a host that resolved. Those tests need a
**skip-on-outage** guard, and the word matters: attempt the request, skip on a
transport error, a 5xx or a named throttling status, and **fail on everything
else**. A 400, 401, 403 or 404 is this package regressing, not DataONE being
down, and a guard that skips those is how an outage workaround quietly becomes
a way to not notice defects. The status goes in the skip message, which makes
the skip legible without preserving the assertion — which is exactly why the
4xx side fails instead.

**The blast radius is narrower than this section first claimed, and the
correction matters because the claim is what prioritises the item.**
`.github/workflows/R-CMD-check.yaml:3-7` triggers on `pull_request` and on `push`
to `main`, with **no `schedule`** — so nothing re-runs a completed check, and
already-green checks stay green. What is true is that every `check` that
*executes* during the outage fails regardless of its diff: every new pull
request, every push to an open one, every re-run. On a busy merge day that still
reaches most of them, and the diff-independence is what makes it expensive —
each failure looks like its author's fault until somebody reads the log.

**FIXED 2026-09-16**, merged as `2313848` in pull request #140 (from branch
`agent/B-197/a-d592f9a0947ebb37`).
`dataone::CNode("PROD")` is gone; the node is built with `methods::new("CNode")`
and a locally set `@identifier`, the way the test already builds `member_node`
two lines above. Checked rather than assumed to be safe:
`.ms_knb_lookup_pid_default()` passes `client@cn` straight into the mocked
`.ms_knb_lookup_node_system_metadata()`, so `@identifier` is the only slot
anything reads, and the closing assertion compares against
`coordinating_node@identifier` rather than a repeated literal — so the test
still pins what it always pinned, that the lookup visits the client's `mn` and
then its `cn`.

**Both clauses fall out of one measurement**, with every proxy variable pointed
at a dead local port and the block proved first by a probe that reports
`Couldn't connect to server [cn.dataone.org]`. `dataone::CNode("PROD")` errors
under that block and the replacement builds offline — the RED and the GREEN for
the removed line. Then the whole file runs with **zero failures and exactly one
skip**, the collation-locale one, which is the same single skip the online run
produces. A test that *passes* rather than skips is clause 1; a file with no
other network skip is clause 2. The file is clean.

**The sweep does not extend past that file, and three findings from trying are
filed against the items that own them** — `B-132` confirmed at
`test-schema-helpers.R:172`, `B-152` given two more measured instances — its file holds
**four** defective tests carrying **three different wrong guards**, none of them
a missing one — and `B-137` confirmed as six failures on a `C` locale. The B-197 workpad carries them; they are named rather than absorbed
because this claim covers one branch and those tests belong to other items.

**One of those findings is worth reading even if the others are not, because it
is why all four of these were cheap to miss: a re-run erases the flake it
fixes.** Across 484 `R-CMD-check` runs the API reports 10 that ever finished
failed and **none at all since 2026-09-01** — while four runs carry
`run_attempt > 1`, three of them in the five days to 2026-09-16 (runs 337, 360,
449). A re-run overwrites the run's conclusion, so a flake that was re-run into
green is indistinguishable from a run that never failed. It is worse than
invisible at the log layer: `get_job_logs(failed_only)` reads the *latest*
attempt and answers "no failed jobs" for a run whose first attempt died, and
attempt 1's log is reachable only by following the API's redirect to blob
storage with the `Authorization` header stripped, or it 401s. So the honest
reading of "no failed checks this month" is **not** that nothing failed; it is
that nothing failed *and stayed failed*, which is a different and much weaker
claim. It had no queue item until the 2026-09-23 sweep filed it as `B-229`, and
it is not one of `B-132`/`B-152`/`B-155`/`B-197` — it is the measurement layer
under all of them.

**A changelog entry written between a version bump and its tag has no home, and
that gap produced two instances in one day.** `AGENTS.md`'s *Releases* section
says to tag the commit that made the version current, not a later docs-only
merge. It says nothing about where a CHANGELOG entry goes for work that merges
*after* the bump and *before* the tag — and metasalmonpy sat in exactly that
window all day, at `0.5.0` in-tree with `v0.4.0` still its newest tag.

The two instances were resolved in **opposite directions**, and only one of them
was right:

- **B-124** (metasalmonpy #29) merged after the bump and its entry went under a
  **restored `## Unreleased`**, above `## 0.5.0`, mirroring `NEWS.md`'s
  *(development version)* heading here. That heading's own preamble gives the
  reason: filing it under `## 0.5.0` "would make this file say a version
  contains a change that the commit making the version current does not."
- **B-144** (metasalmonpy #32) merged in the same window and its entry went
  **under `## 0.5.0`** — the placement B-124's resolution avoided, and by
  B-124's own stated reason simply misplaced.

**An earlier revision of this section had that backwards, and recording the
correction is the point.** It reasoned *from* B-144's placement *to* the tag:
since `## 0.5.0` now claimed a fix the bump commit does not contain, `main` had
to be the commit to tag. That inverts the two. `AGENTS.md`'s *Releases* section
names the tag target — *"Tag the commit that made the version current"* — and
the changelog is the mutable thing, so letting a misplaced entry choose the tag
lets the mutable copy overrule the rule. It is wrong on scope as well:
`roadmap.md:497` says of the list that names **B-144** at `:468` that "**these
are *not* part of the `0.4.0→0.5.0` window**", so B-144 is post-`0.5.0` work
whose entry does not belong under `## 0.5.0` at all, and tagging `main` to
accommodate it would bake a next-window port into the release.

**So the tag belongs on the bump.** `19f467b` set the version to `0.5.0` and
reached `main` as merge `67fb486`; `b939fd9` (B-144) and `1e9245c` (B-124) are
both later. Moving B-144's entry to `## Unreleased` is the owed follow-up and is
deliberately **not** done here — a different repository, a different pull
request, and it touches a release act Brett owns.

**The gap itself stands, and is why this section exists.** `AGENTS.md` says
nothing about where a CHANGELOG entry goes for work that merges after a bump and
before its tag, and two agents read that silence in opposite directions inside
one day. The durable fix is a sentence in the *Releases* section naming where an
entry goes inside that window, plus something that checks it; that is a
specification change and Brett's, which is why it is recorded here rather than
patched into `AGENTS.md`.

*(**Resolved the same day, and this paragraph is left standing as the record of
what was known when it was written.** Brett ruled it on 2026-09-16 — "Regarding
the agents.md change log entry. I will take your recommendation." — so the two
present-tense claims above are now history: the gap no longer stands, because
`AGENTS.md`'s *Releases* section carries the sentence; and moving B-144's entry
is no longer an owed follow-up, because metasalmonpy pull request 35 did it,
merging as `3f8349a`. What remains true is everything this section measured —
the two opposite readings, the commits, and why the tag belongs on the bump.
The next section records the ruling and the two check items it produced.)*

### The 2026-09-16 temporal-profile finding

**The string both implementations are converging on is one the SDP profile
forbids**, filed as `Q-51`. Verified at `inst/extdata/schema/frictionless/metadata/dataset.schema.json`
lines 77–98: `temporal_start` and `temporal_end` each carry
`constraints.pattern` of `^(\d{4}|\d{4}-\d{2}-\d{2})$` — a year or a date, never
an instant — with `sdp:examples` of `1996` / `1996-01-01` and `2024` /
`2024-12-31`. So `0999-06-05T13:45:30Z` fails the profile the package ships, and
so does `2024-12-31T00:00:00Z`.

**It is not a regression, and the distinction is the whole point.** It was true
before `B-115` and `B-145` and it is true after them. Those two items owed one
thing — that `datapackage.json` and `metadata/dataset.csv` spell the same instant
the same way. What they could not deliver is a *legal* string, because the profile
admits no instant at all. The work changes **which** invalid string is written, not
whether one is.

**Nothing here should be read as saying the two sides already agree, and this is
not the place to find out whether they do** — `queue/items/B-145.yaml` owns that,
and a copy of it here would be wrong the moment it moves. What belongs here is the
evidence, which does not: measured 2026-09-16, Python's descriptor emitted
`0999-06-05T13:45:30` with no `Z` while its `metadata/dataset.csv` emitted
`999-06-05 13:45:30` — disagreeing on the separator *and* the year padding, which
is the disagreement `B-145` exists to close.

That does not soften the question, and it does change what is being asked: the
invalidity above is true of both implementations **whether or not `B-145` has
landed**, because no instant was legal either way. *(State at discovery,
2026-09-16 morning: the profile ruling was the open question and the port was
not a precondition for it. It was answered (a) later the same day — recorded
below — so this paragraph describes the position that made the question worth
asking, not a decision still outstanding. It read in the present tense until the
Codex review of pull request 137 on `3414a3a` caught it: a sentence saying a
ruling "is open" in the same section that records the ruling is the
state-in-prose defect wearing a tense rather than a field, and it survived two
earlier rounds of exactly this hunt.)*

**Why it went unseen through two implementations and four reviews.** Every check
either side runs compares the two files against each other, or against the ruled
spelling. Nothing compared the result against the profile's own pattern, so a
divergence was visible and an invalidity was not. That is the same shape as the
`role_boost` and `statistical_modifier` cases in `AGENTS.md`: a layer nobody
thought to look at, where green means only that the layers anyone did look at
agree.

Found by the `B-145` run and deliberately not absorbed — it was a specification
question in `smn-data-pkg`, a third repository. Four options were put to Brett,
not three: **(a)** widen the pattern; **(b1)** refuse — the writer errors, so the
caller is told; **(b2)** coerce — the writer truncates, so the call keeps working
and the time and zone are silently discarded; **(c)** leave it. b1 and b2 were one
option until a Codex review of pull request 137 observed that refusing and
coercing are opposite failure modes, so a ruling of "(b)" would not have been
implementable. `Q-50`, about the Frictionless profile key, is adjacent.

**Ruled (a) on 2026-09-16 and recorded the same day.** `smn-data-pkg` pull
request **#9**, merged as **`f86d9b4`**, widened `constraints.pattern` on both
fields to
`^(\d{4}|\d{4}-\d{2}-\d{2}|\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)$`, added
`1996-01-01T00:00:00Z` and `2024-12-31T23:59:59Z` to `sdp:examples`, and widened
`validate_temporal_value()`'s calendar layer to match. The ruling and its full
options analysis are indexed in [`questions.md`](questions.md) as `Q51`, now
ANSWERED; that file is the index and `f86d9b4` is the authority.

**Two things the ruling deliberately did not settle.** The first is a
**platform-rendering defect, not a schema limit**: the ruled pattern's `\d{4}`
branch **accepts** the padded `0999-06-05T13:45:30Z`, and what fails it is the
**unpadded** bytes `readr` writes on Linux, `999-06-05T13:45:30Z`, which
`smn-data-pkg`'s own tests pin as rejected under the fixture name *unpadded year*.
So `B-161`, Brett's and unruled, holds **which bytes the ecosystem writes — R and
Python both** (it read *"which bytes R should write"* until 2026-09-16; `B-145` had
measured pandas `to_csv` emitting an unpadded year since 2026-08-25, so the R-only
scope could have produced a ruling that omitted Python) — not
whether the profile admits a pre-1000 instant, which it does. The second is that
no fractional second is admitted, because neither writer emits one.

**The implementation halves are `B-198` (metasalmon) and `B-199` (metasalmonpy)**,
each re-vendoring the ruled schema into its own copy from the smn-data-pkg tag
that `B-236` cuts, which contains `f86d9b4` and is the ref the remote pin names,
so the vendored and remote bundles cannot differ (their queue cards are the
authority on the ref), and adding the test that was actually missing: a
comparison of a written package's temporal fields to the profile's own
pattern, with a four-digit-year fixture. Neither side did that when the defect was recorded, which is why this went unseen, so re-vendoring without the
comparison would leave the hole it came through. `B-199` was filed depending on `B-145`, and
the reason is durable whatever the field says later: the instant the Python
descriptor writes is `B-145`'s output, so widening the pattern does not by itself
make it legal. `queue/items/B-199.yaml` carries its blockers. **The general half of the same
gap** — both validators consume `constraints.required` and `constraints.enum` and
never `constraints.pattern`, so a widened pattern is still not *checked* by either
package — is **`B-204`** (metasalmon) and **`B-205`**
(metasalmonpy), filed 2026-09-16 and on `main` since metasalmon pull request 139.
**The boundary:** this pair pins what the *writer* emits against the vendored
pattern; that pair makes the *validator read* `constraints.pattern` at all.
**They are not order-free, and this section said they were.** Schema-then-validator
is harmless; **validator-then-schema is a regression**, because `B-204`/`B-205`
would enforce the pre-ruling pattern still sitting in the vendored copy against
a descriptor `B-115` already taught to write instants. The ordering belongs in a
field rather than a sentence, so those two cards carry their own blockers and
this section does not restate them; `knowledge/questions.md` carries the
reasoning under Q-51, including the correction that the first version of this
paragraph copied the field it was arguing against copying.

### The 2026-09-16 rulings round

**Two messages in chat carrying three rulings, six new items, one promotion,
and one modelling call recorded as made without the promotion it does not
authorize.** The three are `B-197`'s, the `B-158`/`Q-48` modelling call, and the
changelog-window rule; a fourth sentence in those messages rules Q-51 and a
fifth authorizes the smn #27 merge, and both are recorded elsewhere for the
reasons given below. Brett ruled on 2026-09-16, in two messages: *"[…] Regarding
B197, promote it. Regarding the agents.md change log entry. I will take your
recommendation."* and *"Regarding SMN number 27. Let's commit to what we already
decided. So yeah, you can merge it. Regarding B158 and Q48, let's stub the OBO
and GeoSparkle [GeoSPARQL] terms. And vendor DWC."* This section records what
those two messages changed in this repository. The elided first sentence of the
first message is Q-51's ruling, deliberately **not** recorded here: `Q-51`'s card
is being written on pull request 137 (open when this was written, 2026-09-16),
that pull request is the record of the ruling, and a record that gets ahead of
the card it describes is the defect `queue/README.md` names. The smn pull
request 27 half is a merge to be carried out in that repository, authorized by
that ruling (*"you can merge it"*); when this was written on 2026-09-16 it was
still open, a draft at `949ed95` on `d45f8f7`, and it is not recorded here
either way.

**`B-197` was promoted; `B-158` was not, and the difference is the point.**
The promotion commit names the sentence it rests on, as `HUB.md`'s promotion row
requires — and the two sentences differ in kind. *"Regarding B197, promote it"*
is a promotion instruction. *"Let's stub … and vendor DWC"* rules a modelling
call and says nothing about promotion, so reading it as a go-ahead would be an
agent's inference standing where `HUB.md` requires an authorization — and **this
round did not promote it on that reading**. Whether it has been promoted since
is `queue/items/B-158.yaml`'s to say and this section's to stay quiet about.
Nothing was lost by not promoting it here: on 2026-09-16 it carried
`blocked_by: [B-107, B-143]`, and neither of those was `done`, so a promotion
would have bought no claimable work that day. **What the ruling
did settle is recorded on the card**: the modelling call it had said only Brett
could make is now made — the six `obo:`/`geosparql:` superclass IRIs get
bare declaration stubs under `CONVENTIONS.md` 5b rule 2, and the two `dwc:`
IRIs (`dwc:Event`,
`dwc:Organism`) are vendored into `ontology/imports/`. **The trade-off the ruling
settled is the justification, and "the validator accepts it" is not** — the gate
accepts either. A stub is nearly free and permitted anywhere, but a reasoner
learns nothing from a stub, so it fits an IRI smn uses structurally — a
superclass hook, a MIREOT mirror — where the foreign axioms are not what smn
relies on. Vendoring carries weight, a pin and a licence question per source, so
it is reserved for the one namespace whose semantics smn actually relies on:
`dwc:` carries `smn:Deme`, `smn:Population` and `smn:SurveyEvent`. The ruling
settles the vendor-or-stub half of the decision surface `B-158`'s card joined
to `Q-48`; the taxonomic-assignment pattern bundle itself is still Q-48's, and
`knowledge/questions.md` still owes it an entry. `B-107` was not promoted: its
card carries its own promotion condition, which had not been met when this was
written (2026-09-16). `B-158` gained `blocked_by: [B-107, B-143]` on 2026-09-16, whatever
its state: `B-107` because both edit
`ontology/modules/02-observation-measurement.ttl`, and `B-143` because the gate
its condition names exists only on salmon-domain-ontology pull request 30's
branch — an item whose end condition needs a script `main` does not carry would
be claimable and unfinishable at once the moment it were promoted, and
`blocked_by` is what keeps `hub ready` from offering it. Nothing in `HUB.md` serialises claims within a
repository (`solo` is a participation fact, and the only concurrency cap is
per agent), so the order is carried by `blocked_by` and the S6 card, not by any
rule. The third ruling, where a changelog entry goes between a bump and its
tag, is now a sentence in `AGENTS.md`'s *Releases* section; *The 2026-09-16
network-guard finding, and the changelog window* is its evidence, and
`B-200`/`B-201` are its mechanical form.

**`B-200`: nothing checks that a `NEWS.md` entry under a released heading was in
the tree the tag names.** The rule is now written — a change merged after the
bump commit and before the tag files under *(development version)*, never under
the version it did not ship in, tag on the bump — and *The 2026-09-16
network-guard finding, and the changelog window* shows two agents reading its
absence in opposite directions inside one day. A rule that
lives only in prose is the thing `HUB.md` keeps relearning about, so this item is
the check: a script under `scripts/` (a `check-changelog-window.py` beside
`check-parity-registers.py`), run from continuous integration on every pull
request and named as the pre-tag step in *Releases*. For each released heading
whose bump commit `main` carries — the `vX.Y.Z` tag when it exists, otherwise the
first commit on `main` whose `DESCRIPTION` reads that `Version` — every line
beneath the heading that is absent from the same section at the bump commit is a
finding unless the commit that added it is an ancestor of the bump
(`git merge-base --is-ancestor`). **One exemption, and it is measured rather
than assumed:** a marked, dated correction to a shipped entry — a
*(Correction, YYYY-MM-DD: …)* paragraph appended to an entry, or a
*[corrected YYYY-MM-DD: …]* bracket inserted into one — is not a finding,
because the *Releases* rule admits exactly that, and because `main` does not
pass without it. At `e9d7dc4`, `git diff -U0 v0.4.0 origin/main -- NEWS.md` has
three hunks under the 0.4.0 heading, every one a correction dated 2026-08-24 and
none from an ancestor of `v0.4.0` (`4e2bbb6`): lines 1024–1027 and 1206–1210
from `09099538` (*"docs: correct two claims about metasalmonpy in the 0.4.0
notes"*, 40 minutes after the tag) and lines 1162–1163 from `5a90a7f1`. A check
written without the exemption arrives red on `main`, and `B-143`'s card says
what that produces: a first reader who weakens it. So the RED demonstration
also shows that an unmarked paragraph under a released heading is still a
finding, which is what makes the exemption a marker and not a hole. A line
changed in place is likewise not a finding, so a typo fix to a shipped entry
stays possible, and the script's docstring says so as the scope it does not
cover — along with the two things reading catches and the check cannot: a
paragraph carrying the marker but describing new work, and a rewrite that turns
a shipped bullet into one. **RED demonstration:** a fixture repository the test
builds — a bump commit setting `Version`, then a commit adding a bullet under
that version's heading — turns the check red, and the same bullet under the
development heading turns it green. The B-144 instance
replayed against a metasalmonpy checkout at `1e9245c` (`CHANGELOG.md` lines
257–297 under `## 0.5.0`, added by `b939fd9`, which is not an ancestor of
`67fb486`) is the real-history confirmation, reached the way
`check-parity-registers.py` reaches its twin, and is not part of the retirement
condition, because a condition satisfiable only with a sibling checkout is the
shape `queue/README.md` forbids. *Why this severity:* the failure corrupts no data and no
behaviour, and the window is bounded — bump to tag — but the release record is
what the mirror contract's parity claim is read from, one real instance occurred
within a minute of the window opening — `67fb486` at 12:55:23Z, `b939fd9` at
12:55:44Z — and it is silent until somebody diffs a tag
against its changelog.

**`B-201`: the metasalmonpy half.** The same sentence in metasalmonpy's
`AGENTS.md` *Releases* section (line 155 at `1e9245c`), and the same check over
`CHANGELOG.md` with the bump commit read from `pyproject.toml`'s `version`. **Its
RED demonstration is its own history**, which is why the pair is filed rather than
folded: at `1e9245c`, `CHANGELOG.md` lines 257–297 sit under `## 0.5.0` and were
added by `b939fd9`, the merge of #32, which is a descendant of the bump merge
`67fb486` (`git merge-base --is-ancestor 67fb486 b939fd9` holds) and therefore
not an ancestor of it; `1e9245c` (#29, B-124) is later still and went under
`## Unreleased` correctly, so the check has one finding and not two. metasalmonpy
pull request 35 (merged 2026-09-16 as `3f8349a`, 15:47Z) moved the entry,
verbatim: the RED is run at a checkout of `1e9245c`, and the check is green on
`main` from `3f8349a` on, where `git diff 67fb486 origin/main -- CHANGELOG.md`
has a single hunk above the `## 0.5.0` heading at line 97, so the 0.5.0 section
matches the bump merge. The `v0.5.0` tag went on `67fb486` on 2026-09-24.
*Why this severity:* as for B-200.

**`B-202`: a port item can reach `done` while the register still says the port
is owed, and it did five times in one day — the fifth on this pull request's own
branch.** The dated record, from the queue's
own history. `B-115` was written `review` on pull request 135's branch
(`85eccc5`, 04:51Z); metasalmon #118 merged while that branch was open; it was
corrected to `done` on the same branch (`690d53c`) before the branch merged.
`B-144`'s `review`, pushed directly to `main` in `5a86fd6` (05:14Z, *"handed
off, metasalmonpy #32 open"*), was true until #32 merged as `b939fd9` at 12:55Z;
`a592c23` corrected it at 13:08Z. `B-153`: pull request 136's branch
first wrote `review` (*"B-153 moves to state review"*, preserved in `a592c23`'s
squashed message), #33 merged as `67fb486` at 12:55Z before the branch did at
13:08Z, and the merged result reads `done`. And `B-124` was set `done` on pull
request 138's branch while `knowledge/parity-deviations.md:190` still read
*"Queued as B-124, blocked by B-49"* and `knowledge/roadmap.md:466` still listed
validation without the landed marker its neighbours carried; a Codex review of
#138 caught it, and `e9d7dc4`'s message records it as the fourth time a sentence
about owed work outlived the work. **`B-165` is the fifth, and it was live on
`main` while this very item was being drafted**: metasalmonpy #31 merged at
04:18Z (`999fa19`), the card was set `done` at 04:21Z, and
`parity-deviations.md` went on reading *"Queued as B-165, blocked by B-116"*
with `roadmap.md` reading *"queued as B-165"* until the branch carrying this
section wrote the closure paragraph and the landed marker. The adversarial
review of that branch found it. An item about stale port records whose own
branch carried a live stale port record is not an irony worth enjoying; it is
the measurement that settles whether prose can hold this. **The register's own rule was written at the
third and broken at the fourth by an agent who had read it** — *"a catch-up
window changes in both places in the same change"*, stated under B-125's closure
(`parity-deviations.md:237-238`) and restated under B-124's (`:211-212`). That is
the evidence that prose cannot hold this: a written state is a claim about a tree
that moves. The item is a rule in `scripts/hub_queue.py lint`, which already
reads the queue — or in `scripts/check-parity-registers.py` if it learns to —
that fails when an id named in the register's port section or the roadmap's
mirror-debt passage is `done` without a closure paragraph and a landed marker, or
not `done` with either. **RED demonstration**, two of them, because one is a replay and
one is real: the queue as it stands against the register and roadmap as they
stood at `a592c23` (register line 190, roadmap line 466) must fail, and so must
the queue against those two files as they stood at `e9d7dc4`, where `B-165` was
`done` and both passages read *"queued"*. `main` must pass once this pull
request lands — and it passes only because this pull request closes that fifth
instance, which is the distinction between a check that arrives green and one
that arrives green *honestly*. The rule reads only ids named **as owed ports**,
not ids named as blockers or as R halves (six of those are `done` and owed no
closure paragraph), and looks for the bold *"landed … as metasalmonpy #N"* form
rather than the bare word. Like
`check-parity-registers.py`, it catches the shape and not the substance — whether
a closure paragraph is true is still a reading. *Why this severity:* the register is one of the
three copies of the single fact the mirror contract turns on, a stale "owed"
sends the next agent to port work that has landed or to claim a window is open,
and five instances in a day with the rule written down at the third is the
argument that the fix is mechanical or nothing.

**`B-203`: `HUB.md`'s worktree-removal check is silently wrong in a
single-branch clone.** `HUB.md:711-716` requires
`git -C "$WT" log HEAD --not --remotes --oneline` to print nothing before a
worktree is removed. `--remotes` walks the local `refs/remotes/` namespace, and
`git push` updates a remote-tracking ref only where a configured fetch refspec
maps it — so a clone whose `remote.origin.fetch` is
`+refs/heads/main:refs/remotes/origin/main`, which is what `--single-branch`
writes and what the metasalmonpy checkout used by the hub in this environment
carries, never gets `refs/remotes/origin/<branch>` for anything but `main`, and
the check reports a fully pushed branch as entirely unpushed, on every branch but
`main`, with no signal that it is wrong. **Measured 2026-09-16, twice.** In situ:
`agent/B-145/a-cbde7679ed732a03` sits on the remote at `7b41e59`, identical to
the local tip (`git ls-remote --heads origin` says so), and the walk prints all
six of its commits; the agent working there got past it with
`git fetch origin <branch>:refs/remotes/origin/<branch>`, a workaround and not a
fix. In a scratch repository built for the purpose: a `--single-branch` clone, an
empty commit on a new branch, `git push -u origin feature` succeeding and
`ls-remote` confirming it, the walk printing that commit, and the workaround
fetch clearing it. **It fails safe, which is what its severity reflects, and it is an item
all the same:** the worktree is kept rather than lost, but the check sits in the policy
file every agent reads, it is wrong for a whole class of clone, and the
workaround is one every agent rediscovers alone. `scripts/hub` does not carry the
walk (no `--remotes` under `scripts/` on 2026-09-16), so the edit is to
`HUB.md`, which is Brett's to merge under class 7; the item is claimable because
the edit and its demonstration can be prepared unattended. **Retire on:** the
check verifies against `git ls-remote --heads origin <branch>` — the sha on the
remote, not the local remote-tracking ref — or the client normalizes the fetch
refspec before the walk, with a RED demonstration on a single-branch clone. This
is the third defect in that one paragraph in two days: the stash clause and the
`--branches` walk were removed on 2026-09-16, and the paragraph already warns
that a fix removing one instance is not a fix for the defect. This is the
instance it did not see.

**Reported three more times on 2026-09-25, once by a second route.** Three
metasalmonpy runs reported it to the orchestrator and did not write it into
their workpads, so what follows is the orchestrator's record of those reports,
not a measurement taken here. The B-222 run (metasalmonpy pull request 48) and
the B-227 run (pull request 50) each found `git log HEAD --not --remotes`
listing pushed commits as unpushed in a single-branch clone, which is the case
above. The B-212 run (pull request 49) met the same false report another way: in
the shared metasalmonpy clone, another session's fetch pruned the
remote-tracking ref of a branch this run had pushed, and the walk listed that
branch's commits until a re-fetch restored the ref. How the ref came to be
pruned was not established. Read by the 2026-09-25 queue sweep: that clone's
`remote.origin.fetch` is still `+refs/heads/main:refs/remotes/origin/main`, and
every metasalmonpy worktree shares the setting. Whichever fix lands should be
checked against the second route as well as the first.

**`B-204` and `B-205`: both validators ignore the vendored schema's
`constraints.pattern`.** Measured 2026-09-16, at `e9d7dc4` here and `1e9245c`
there. R: `.ms_field_from_frictionless()` (`R/schema-helpers.R:387`) reads
`constraints$required` at `:389` and `constraints$enum` at `:401-402` and nothing
else off `constraints`; the only other `constraints` reader under `R/`,
`R/package-helpers.R:1539-1540`, reads `required` too; a grep for
`constraints$pattern` or `[["pattern"]]` finds no consumer under `R/`. Python:
`package_io.py:1313-1314` reads `constraints["required"]` and nothing else; the
only other reader, `sdp_schema.py:595-596`, reads `required` too;
`sdp_field_setters.py:970-973` copies the block whole without reading a key; and
no `.py` file at `1e9245c` reads a `"pattern"` key, single- or double-quoted. The
vendored
`inst/extdata/schema/frictionless/metadata/dataset.schema.json` carries a
`pattern` on `temporal_start` (`:82`) and `temporal_end` (`:94`) — a year or a
date — which is how a typed instant reached the descriptor and passed local
validation while the profile at that time forbade it: the history behind `Q-51`,
whose ruling is not stated here and does not change these items, because
whatever the pattern says, nothing reads it. **The specification's own validator
enforces it:** `smn-data-pkg`'s `scripts/validate_package.py:221-222` at
`bb71c8b` rejects a value `re.fullmatch` fails, and
`tests/test_validate_package.py:73-79` pins it with a partial date (`1996-01`)
and the message *"temporal_start must match pattern"*. So the gap is in the two
implementations, not the spec — one gap in two trees, filed as a pair naming each
other because a claim covers one repository. *Why this severity, on both:* silent conformance
debt. A green `validate_salmon_datapackage()` is read as "conforms to the
profile", and here it does not, for a rule the profile states in the very file
both packages vendor. Each retires when its validator enforces
`constraints.pattern` on metadata fields, with a test that a violating value is
reported and a conforming one is not, and a parity row or port note as the mirror
contract requires.

**`B-204` observed again, by the B-162 run on 2026-09-25**
(`.hub/workpads/B-162.md` on `main`, measured on `main` `372ef07` under R
4.3.3). `validate_salmon_datapackage(require_iris = TRUE)` accepted a package
whose `temporal_start` was each of `999-06-05T13:45:30Z`,
`2024-01-01T00:00:00Z`, `2024-01-02T04:00:00Z` and `999-06-05`. The pattern
vendored at that commit, `^(\d{4}|\d{4}-\d{2}-\d{2})$` on both temporal fields
(read by the 2026-09-25 queue sweep, unchanged on `be7c4e8`), admits none of
them. Each was refused only afterwards, by `write_eml_from_sdp()`'s EML schema
check: *Generated EML 2.2.0 failed schema validation*, on `calendarDate`. The
first three are what the package's own writer makes of a typed `POSIXct`, so the
gap is reachable without editing a file by hand.

### The 2026-09-16 card-hygiene round

**Twenty-nine Codex review rounds on pull request 137, forty-five findings, all
upheld — and the durable output is not the fixes.** The pull request's own
subject was one queue item and one ruling record. What it produced was a
measurement of how card prose decays, made on prose written the same afternoon
by someone who knew it was true when they wrote it. Nine distinct failure shapes
came out of it, and a tenth came out of the pull request that wrote the nine
down: two of them were broken by that diff itself, caught by review and not by
the author. All ten are now `queue/README.md`'s *Ten corollaries, each paid for
once*, each naming what produced it. Counts are from the pull request's review
API rather than the commit log, which undercounts because one commit often
answered two findings.

**The largest single group was one sentence copied six times.** `B-161`'s
condition grew from *rule a spelling* into an invariant, and the sentence saying
the item was *the ruling alone* became an under-statement in the dangerous
direction — a reader of the decision log could treat the ruling as finished
before the conditional re-vendor and pin work existed. Each fix was followed by a
review finding another copy: `knowledge/backlog.md`, then `B-206` and `B-207`,
then `B-204` and `B-205`, then `knowledge/questions.md`, then `B-161`'s own card.

**Two of the nine are about the search rather than the copies, and they are the
new ones.** A sweep keyed to phrasings the author remembered writing finds only
the copies that share that wording. Then the sweep keyed to the item's *id* —
the right key — loaded each file, gated on the string, and **replaced the text
with the `retires_when` field alone before searching**, which discards the `id:`
line; a card calls itself *THIS ITEM* inside its own condition, so the
authoritative copy matched nothing. It printed `=== queue/items/B-161.yaml` as
the first line of its output with no matches under it, while eight other files
returned three to ten each, and the empty section was read as *no copies here*.

**And the account of that miss, written into the card afterwards, was wrong.** It
said a card cannot match its own id. Line 1 of every card is `id: B-161`. The
explanation had been reconstructed from memory rather than read off the command
that ran, and a review caught it with the reason that matters: a wrong recorded
diagnosis makes the next sweep repeat the real failure. Both versions are now in
`B-161`'s card, side by side, because the pair is the finding. **The rule is that
an empty result for one target states the instrument's reach and not the target's
contents, and a post-hoc explanation of a miss is itself a measurement.**

**Two items filed, and their cards are the authority for every field of them.**

`B-209` asks for a check that fails when a tracked prose file restates queue
state. `queue/README.md`'s top rule says such a restatement is a defect; nothing
enforces it but a reader noticing. **The distance between what that rule asserts
and what anything mechanically checks was measured on 2026-09-16, and it is
wider than "only the blocks it covers" suggests: `queue/config.yaml`'s
`generated_blocks` contains exactly one entry — `member-count`, rendered into
`knowledge/roadmap.md`.** One fact in the whole bundle fails the build on
divergence, and it is the ecosystem member count. Nothing about any item's
state, severity, blockers or repository is checked anywhere. The card's first
deliverable is deliberately the *discrimination rule* rather than the checker,
because a check that cannot tell *is blocked on* from *was blocked on until the
split* gets switched off within a week — at which point `AGENTS.md`'s guard rule
applies to it and it is suppressed rather than fixed.

`B-208` records that a frozen SDP profile pins **unversioned** URLs, so only the
profile *file* is frozen and every schema it references is live. `sdp.rules.yaml`
changed twice in the B-106 work; Q-51's widening at `f86d9b4` changed a JSON
schema, which none of the earlier changes had. So a package validated against
v0.2 today is validated against v0.3's rules. Q-51 did not create this and is
only the first change a review happened to notice; it was merged anyway on the
reasoning that the new pattern is a strict *superset* of the old one, so nothing
that validated under v0.2 stops validating — what changes is that a new package
can carry an instant while claiming v0.2, the tolerable direction of drift while
this is decided. The shape of a fix, as a starting point rather than a
prescription: snapshot each frozen profile's schemas under a version-specific
path such as `profiles/salmon-data-package/v0.2/schema/…` and repoint v0.2 at
those, leaving the unversioned paths as the development head. The card is the
authority for its state, and the reason that state is what it is: the fix
changes published URLs that downstream validators are built against, which is
outward-facing spec design rather than an implementation choice.

**`B-161` gained four measurements, because this round found that its two
options are not comparable.** Read out of `smn-data-pkg` at `f86d9b4` rather
than out of a card describing it, the widened pattern is
`^(\d{4}|\d{4}-\d{2}-\d{2}|\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)$` — the year is
`\d{4}`, exactly four digits — so a padded pre-1000 instant already passes the
profile in force and an unpadded one does not. The profile is not the only layer:
`scripts/validate_package.py`'s `datetime` branch runs
`datetime.fromisoformat()` *after* the pattern, and on Python 3.11.15 that
accepts `0999-06-05T13:45:30Z` and raises on `999-06-05T13:45:30Z`, so the
unpadded outcome needs **two** widenings upstream rather than one — the same trap
Q-51 already hit once. It would also land after `B-198`/`B-199` have vendored the
four-digit pattern, so both get redone, and `B-145` becomes work in the opposite
direction. None of that decides the item, which is Brett's; it is recorded so the
ruling is made against measurements rather than against the card's earlier
framing of two comparable options.

### The 2026-09-16 post-#141 sweep: one fact with two homes, an omitted field, and an exemption misread as a gap

Two subjects, filed as **Q-52** (the ruling) and **B-210** (the omission). They
share a section because they share a lesson, and it is the one #137 and #141
were both about: *every claim here rests on something that stood in for the
source — an instrument that read it, or a file that described it — and each of
those stand-ins was wrong the first time in a way that looked like a clean
answer.* Most were faulty instruments. **One was not an instrument at all**: a
file was read that named another as authoritative, and the authoritative file
was never opened. The instances are enumerated below, each with what it
measured, what it was taken to measure, and who caught it.

That distinction is the one this lede lost when the count came out of it, which
is its own instance of the failure below: rewriting a summary to fix one
mismatch with the list introduced a different one. It reads as a rule now rather
than a tally, and a rule has to be true of every item it covers.

**This paragraph used to carry the count**, and the count was wrong on every
round of this pull request — as was the heading above it, which said the
exemption had been read as a gap *three times*. Both are now claims about kind
rather than number, for the reason the enumeration itself establishes further
down: **a summary is a second copy of what it summarises, and a correction to
the thing summarised does not reach it.** The first version of this paragraph
then over-claimed, in the sentence right after asserting the rule: it said *no
count sits in a sentence whose job is to introduce one*, which was not true of
the section even as it was written — the exemption lede still said *three
times*, and a review found it one round later.

**The accurate rule, which is narrower.** A count appears here only where the
material that verifies it is immediately adjacent, and only where the number is
itself the finding. *"Diverged twice"* stays, because two rather than one is the
correction, and the two-row table is directly beneath it. The reading lede and
the exemption lede carry no counts, because there the number only characterised
a list and a reader gained nothing from it that the list did not already say.

**Severity has two homes, they are differently shaped, and they have diverged
twice.** Six readings, each taken from the file named:

| What | Where | What it says |
| --- | --- | --- |
| The contract sentence | `AGENTS.md:358` | "Severity lives here" — of `knowledge/backlog.md` |
| The queue's founding rationale | `queue/README.md:22` | lists `severity` among the facts that lived in prose *before* the queue, which exists "so that a state fact has one home" |
| The field | `queue/items/*.yaml` | every `kind: defect` item carries `severity:`; no `question` or `stream` item does. Stated as an invariant, not a count: the count in the first draft of this row was already stale when it was written, because filing `Q-52` and `B-210` changed it |
| The protocol that acts on it | `HUB.md:617`, step 2 *Select* | "Prefer the item with the lowest `severity` number among defects" — read out of the item file; step 1 of the same list says "Read item files, not prose" |
| The normative field list | `HUB.md:551` | names `id`, `kind`, `title`, `state`, `claimable`, `repo`, `blocked_by`, `legacy`, `evidence`, `venue` and, for a defect, `retires_when` — and **stops there**. Neither `severity` nor `stream` is in it |
| The second copy | `knowledge/backlog.md` | carries severity by **position**: four sections, `### Open — P1` (1015), `### P2 — correctness and conformance debt` (1309), `### Open — P3` (3312), `### Open — P4` (3719) |

**The tally is 3–2–1, and it was never the argument.** Three readings point at
the item file: the founding rationale, the field itself, and the *Select* step.
Two point at the backlog: the contract sentence and the positional grouping. One
points at neither, because it omits `severity` altogether. The version of this
sentence first written here said *"four of the six behave as though the item
file is the home"* — and the version before it said *four of the five*, which was
already wrong by one before the sixth row existed. Adding a row and changing the
denominator without re-deriving the numerator is the same failure as every other
one in this section, in the one paragraph that was supposed to summarise them.

**What does bear on the ruling is not a vote count.** Of those readings, exactly one
*acts* on the value — the `Select` step, which orders the queue by it, and which
reads the item file. And exactly one makes a *normative claim* about where the
fact lives, rather than carrying it, acting on it, or recording history: the
`AGENTS.md` sentence. That is what makes it the expensive place to be wrong —
not that it is outnumbered, but that it is the only assertion of the contract,
in the file an agent reads first and without choosing to.

**The `HUB.md:551` reading is the one that enlarges the question**, and it was found
only because the first draft of `Q-52` asserted the opposite. `HUB.md`'s
normative field list omits `severity` — and omits `stream` with it — while the
*Select* step twenty lines below orders the queue by `severity`.
`queue/README.md:44` shows both fields in its illustrative block, and
`queue/README.md:59` says of that block: *"`HUB.md` carries the normative field
list … if the two ever differ, `HUB.md` is right and this one is the copy that
is wrong."* So by the queue's own precedence rule, the field the queue is
ordered by is not one of the fields an item carries, and 129 cards carry it
anyway (117 carry `stream`). **Nothing checks either list**: `hub_queue.py` has
no field-set validation at all — its checks are doubled apostrophes, absolute
paths, evidence existence, members, member fields, workpads, `solo`, and
generated blocks. So the ruling has to name the field in `HUB.md` too, or say
why a field the protocol depends on is not one an item declares.

The draft of this row said the list *included* `severity` — a claim taken from
`queue/README.md`'s illustrative block plus that sentence about precedence,
without opening `HUB.md` at the line the sentence points to. Third instrument
failure of the same sweep, and the one that was not an instrument at all:
reading a file that says another file is authoritative, and then not reading the
authoritative file. This is the case the lede at the top of the section has to
cover, and did not until the Codex review of pull request #142 said so.

**The positional copy is partial, and that is not a detail.** Measured
2026-09-16: of 119 backlog entries, 43 sit under one of the four P-sections
(P1=6, P2=18, P3=5, P4=14) and 76 sit under none — among them all 34 of the
older `### N. title` entries, and every entry filed in the dated 2026-09 round
sections at the end of this file.
(The highest-numbered line of a P-sectioned entry is 4212; the run of dated
sections begins at 4780.) Severity sections are at the same heading level as the
dated round sections, so a P-section ends at the next heading of its own level
or shallower. Those
entries carry severity in prose if at all (`**P3**, as B-200`; `**P2 on
both:**`). A reader who follows `AGENTS.md:358` to find a recent item's severity
therefore finds nothing — and per B-161's rule, an empty result states the
instrument's reach, not the target's contents, so that reader concludes "no
severity recorded" rather than "wrong file."

**Two divergences, and in both of them the positional copy is the wrong one.**
Measured 2026-09-16: of the 44 items carrying a `legacy: '#NN'` pointer, 30
resolve to an entry under a P-section; 28 agree with the item file and two do
not.

| Item | Card says | Position says | The entry's own prose says |
| --- | --- | --- | --- |
| `B-83` (`icebox`) | `P4` | `P2` — inside `### P2 — correctness and conformance debt` (1309–2270), at 2116 | *"Cosmetic — the value is a ranking input, never asserted — so nothing fails"* → P4 |
| `B-116` (`done`) | `P1` | `P4` — inside `### Open — P4` (3719) via `#### smn-data-pkg` (3733), at 3735 | *"Severity: **high**"* → P1 |

Each entry's prose agrees with its card and contradicts its own position, in
opposite directions, which is the strongest available evidence for the
recommendation in `Q-52`: the field is the reliable copy and the position is
not. `B-116` is also the backlog contradicting *itself* — an entry that calls
its own severity *high* filed under the P4 ecosystem heading. Both have to be
disposed of by the ruling rather than left to whichever side wins.

*(Disposed of 2026-09-25, after Brett ruled that the item file is the home. The
four P-section headings, and the `low severity` in the `LLM-review robustness`
heading, no longer name a severity, so no entry's position can disagree with its
card; the per-entry `**Severity:**` values are deleted, and `B-116`'s
*"Severity: **high**"* is now a reason without a value. Re-read the same day
before the change, with a heading stack and the sectioned-occurrence rule of
item 4 below: the same two divergences, and no third among values on the
queue's own scale. The headings, quotations and line numbers in this section
are the file as it was measured on 2026-09-16.)*

**Every earlier reading of that table was wrong, and each looked clean.** They
are enumerated below with the instrument and the finder named on each, and this
sentence deliberately states neither a count nor a common origin: the version of
it that did said *"three wrong readings, all from the same script,"* which was
wrong three ways at once — the list had four items, one of them is a standalone
`awk` check rather than the Python reader, and two of the four were found by
review rather than by any run of mine.

**A summary sentence left behind by the list it summarises is the single most
repeated defect on this pull request**, and the instances are marked where they
occur rather than tallied here — this paragraph carried a count of them and the
count went stale twice, which is the defect describing itself. Each was caught
by review, none by a re-read, and each is the one this whole section is about:
**a summary is a second copy of what it summarises, so it has exactly the
two-homes problem, and a correction to the list does not touch it.** The
structural fix is a lede that carries no facts of its own, because such a lede
cannot fall out of step with the list under it — which is why the count here is
gone rather than corrected.

**And the rule that governs this had already excluded this sentence when it was
written.** Two rounds earlier the section settled on: *a count appears only
where the material that verifies it is immediately adjacent and the number is
itself the finding.* Here the number was the finding, but its instances are
scattered through the section rather than adjacent — so the rule already said
this count could not stay, and it stayed anyway, until review. That is the
tenth corollary of `queue/README.md` in its purest form: the change that
introduces a rule is the one least likely to be checked against it, and this
time the rule was two rounds old and still not applied to the paragraph
directly above it.

1. The cross-check script first read entries as `### N. title` headings only. It
   reported 34 entries, **zero** under any P-section, zero agreements and zero
   disagreements — which reads as "the backlog does not record severity at all,"
   a tidy finding that would have retired Q-52 before it was filed. The
   P-sections do not use headings for entries at all: they use bold-lead
   paragraphs, of the form `**#96 A Date in dataset_meta destroys the
   package...**`. Reading both forms gives 119 entries and 26 under a section.
   The fixed script now prints its counts **per entry form**, so a form it
   cannot see shows up as a zero beside a non-zero rather than as a clean total.
2. Checking which heading precedes entry #83, `awk 'NR<=2116 && /^#{2,} /'`
   returned line 757, a `##` section — which would have put #83 under no
   P-section and made the single divergence disappear. Over the lines it
   actually read — those at or before 2116 — that pattern matches 8 lines where
   `/^##/` matches 54, so the interval expression is not doing what it reads as
   doing. `grep -n "^#\+ "` gives 1309, agreeing with the Python instrument.

3. **The version that produced the numbers first written into this section
   cancelled a severity section on *any* heading that was not an entry.** A
   deeper heading is a *child*, not a terminator: `#### smn-data-pkg` (3733)
   nests inside `### Open — P4` (3719), and treating it as a terminator made
   entry #116 and every entry after it read as ungrouped. That concealed the
   second divergence and understated the grouped population by 13 entries —
   26 rather than 39 — and cross-checked 16 pairs rather than 27. **It was
   found by the Codex review of pull request #142, not by this script**, which
   is the part worth keeping: the section-scope bug produces a *smaller*
   inventory and a *cleaner* story, so nothing inside the result invites
   suspicion. The fix is a heading stack keyed by level, so a section is in
   force until a heading at its own level or shallower — Markdown ancestry,
   which is what "sits under" means. The script's header now carries all three
   wrong versions.

4. **And the version that replaced it registered each entry number with
   `setdefault`, so the FIRST occurrence won.** Four numbers — #94, #112, #113,
   #115 — are *mentioned* in the provenance prose near the top of this file
   before their real entry appears inside a P-section (`**#115 came out of
   closing #93 item 4**` at line 157, against the entry at 1770), so all four
   read as ungrouped: 39 sectioned rather than 43, and 27 pairs rather than 30.
   **Found by the Codex review of pull request #142, on the round after the one
   that found the section-scope bug** — the same reader, the same file, a second
   wrong number in the same paragraph, caught by the same reviewer one round
   later. The reader now prefers a *sectioned* occurrence, and states the limit
   it cannot escape: a mention and an entry are the same shape to it, both a
   bold `**#N` at line start, so an entry's section is *inferred* from the one
   occurrence that has a section. Correct for all four of these, verified by
   reading them, and a heuristic rather than a rule. Making it a rule means the
   backlog marking its entries — a change to the backlog, not to the reader.

**And one that was not a reading at all — it was a WRITE that never happened.**
Three of the corrections above were reported as made, replied to on the pull
request as made, and described in a commit message as made, while the file on
disk still carried the old text: *"diverged once"* against a table recording
two, `39` sectioned entries where the corrected figure is `43`, and `27` pairs
where it is `30`. The script that made them batched every substitution into one
in-memory string and called `write_text` once at the end; a later assertion
raised first, so **nothing was written while four `ok:` lines had already
printed**. The follow-up script then re-applied only the substitutions that had
*failed to match* — the ones that had "succeeded" looked done. Found five rounds
later, by a sweep looking for something else.

This is the most consequential failure in the section, because it is the only
one that made the *reports* false rather than the measurements: the reviewer was
told a thing was fixed, and it was not. The mechanical fix is that an edit
writes to disk immediately and is confirmed by re-reading the file, so a later
failure cannot discard an earlier success and a success is never asserted from a
variable. The general form belongs with the rest: **a log line saying an edit
succeeded is a claim about the program's memory, not about the file** — the same
distinction as instrument versus target, one layer down.

**And one in a different instrument, with a cost none of the others had.**
The round-outcome watcher for this pull request reported head `3cad83b`
**clean** while its code review was still running. Its reaction check read
`any("codex" in m["user"]["login"] for m in marks)` — any reaction by Codex at
all — while the bot's own comment states the semantics in the same thread:
*"Codex reacts with 👀 while any review is running … and reacts with 👍 once all
reviews finish with no findings."* So 👀 is the **running** signal and the check
treated it as the finished one. The script's own header described the shape
correctly ("a THUMBS-UP REACTION … per Codex's own documentation") and the code
under it did something else, which is the shape `B-210` is about, one file
lower: **a stated scope and the implementation of it are two artifacts, and only
one of them runs.** This is the one instrument error in the sweep that could
have merged an unreviewed head, and it was caught by reading the output against
documentation that was quoted verbatim in the notification carrying it.

The rule is the same one every time, and it is B-161's: a result that makes a
finding vanish is the one to re-measure with a second instrument. What this
round adds is two harder cases. **A result that makes a finding vanish while
looking like an ordinary count** — nothing empty, nothing surprising, so there
is no signal to re-measure against except reading the source by hand. And **a
result that agrees with what you were hoping for**, which is worse, because the
watcher's false "clean" was the answer that ended the work rather than
continuing it. An instrument that reports success is the one to check twice.

**The exemption that was repeatedly misread as a gap.** `CHECK_ONLY_RULES` in
`scripts/tests/test_hub_queue.py:2004` exempts `generated-block-missing`,
`generated-block-no-target`, `generated-block-target-missing` and
`generated-blocks-unreadable` from the coverage guard that #141 added, and gives
a correct reason: they are emitted by `validate_generated_blocks`, which
`command_check` calls and `command_lint` does not, so they are outside a claim
about lint rules rather than gaps in it. What it does not say is where they *are*
demonstrated, and the reading that followed went wrong three times in one sweep:

- A grep for the four **rule names** in the test file found one hit outside the
  set itself. Conclusion drawn: four rules never shown to fire. Filed as a draft
  queue item asking for four tests.
- The one hit turned out to be a real demonstration
  (`test_a_configuration_declaring_no_blocks_fails`). Conclusion narrowed to
  three. Still wrong, and now wrong *with* a correction attached, which is the
  more convincing state to be wrong in.
- A grep for the rules' **message text** — which is what those tests assert on,
  and the reason the name grep saw nothing — found
  `test_a_configured_block_with_no_target_fails` ("declares no `target:`") and
  `test_half_a_marker_pair_is_reported_as_missing` ("delimits nothing"). That is
  the remaining two, so the demonstrated count is four: all of them.

All four are demonstrated, by six tests in `TestConfiguredBlocksExist`
(`scripts/tests/test_hub_queue.py:1592`), and
`test_a_configured_block_with_no_marker_anywhere_fails` carries an explicit
RED/GREEN pair whose comment names the blocker verbatim: *"RED, and this is the
blocker verbatim: the configuration declares a block, the repository carries no
markers at all, and the old `check` printed OK."* The draft item was deleted and
B-210 filed in its place, for the omission rather than the imagined gap.

**One distinction these rounds forced, and it is the rule `B-209`'s first
deliverable asks for.** Twice now a card has been trimmed for asserting what the
tooling currently does or does not check — `Q-52` said *"nothing checks either
list"* and *"nothing compares them"*, both true today and both invalidated the
moment `B-209`'s own checker lands. But `B-209`'s **title** asserts an absent
check too — *"nothing fails when a card restates queue state in prose"* — and
that one is correct to keep. The difference is what retires the claim: **a card
may assert an absence that is its own defect, because the card stops existing
when the absence does; it may not assert the coverage state of anything else,
because nothing retires the card when that changes.** The first is a condition,
the second is a measurement wearing a condition's clothes.

The generalisation is B-210's subject and is worth stating on its own, because
the same shape will recur wherever a guard states a scope: **membership in an
exemption set is evidence about the guard, never about the test suite.** An
exemption that explains why something is outside one claim, without naming what
is inside another, reads as absence of coverage — and the reader most likely to
misread it is the one who wrote the exemption, because they are reading their own
sentence for confirmation rather than for content. Three readings, one reader,
ten minutes.

### The 2026-09-23 queue sweep

**What wave 1's hand-backs found and deliberately did not absorb, each filed
below as its own item, plus a measurement-layer finding from 2026-09-16 that
waited a week for a card.** Each entry is headed by its queue id. **State,
severity and each item's condition live in `queue/items/` and are not restated
here**: this section is what each new item's `evidence:` pointer resolves to,
and it holds the measurements — what was observed, on which tree, and by whom.

**Where a number comes from is part of the number.** Each measurement is cited
to the run that took it and the tree it ran on. Where this sweep re-ran one
rather than copying it from a workpad, it says so. The sweep's own runs used R
4.3.3 under `C.UTF-8` on metasalmon `main` at `b456201` unless another tree is
named, and Python 3.11.15 with pandas 3.0.5, requests 2.33.1 and PyYAML 6.0.1
against a `git archive` of metasalmonpy `main` at `3f8349a`, its tip that day,
imported from a directory named `metasalmonpy` (`B-191` says why). Their scripts
were scratch files and are not committed. The workpads for `B-3`, `B-142`,
`B-175` and `B-176` are on `main` under `.hub/workpads/`; those for `B-174` and
`B-198` are on their pull requests' branches (#144, #148); `B-191`'s was in a
local metasalmonpy worktree whose branch had not been pushed when this was
written.

**From `B-174`'s hand-back** (metasalmon pull request 144, head `b80bdff`).

**`B-211` and `B-212`: a prose placeholder in an `*_iri` field is reported
twice, and the call printed for it cannot run.** Measured by the B-174 run on
`main` `12efe9d`: with `MISSING METADATA: add the observation unit IRI.` in
`tables.csv`'s `observation_unit_iri`, `review_metadata()` returns two rows for
the field, `placeholder` from the field loop and `iri` from the dedicated
branch, and the printed `set_sdp_table()` call names `observation_unit_iri`
twice, so evaluating it fails with *formal argument "observation_unit_iri"
matched by multiple actual arguments*. `REVIEW REQUIRED: pick a unit.` in a
measurement row's `unit_iri` does the same through `set_sdp_column()`.

**Re-measured by this sweep, which is how it is known to predate B-174:** the
same two plantings, on a package `create_sdp()` built with the schema source
pinned to `vendored`, give two rows per field and the same two errors on `main`
`28fef73`, on pull request 144's head `b80bdff`, and on `main` `b456201`. On
`b456201` the code is `.ms_metadata_gaps_for_file()`
(`R/sdp-field-setters.R:271`): the field loop's `.ms_is_review_placeholder()`
at `:306`, then `.ms_is_unfilled_metadata()` at `:324` for
`observation_unit_iri` and at `:332` for the measurement IRIs.

**metasalmonpy was read by the B-174 run and run by this sweep.** The same two
plantings on `3f8349a` give two rows per field, `placeholder` and `iri`, and
both printed calls fail to compile with *keyword argument repeated*.
`_gaps_for_file()` (`sdp_field_setters.py:403`) tests `is_review_placeholder()`
in its loop at `:447` and `_is_unfilled_metadata()` at `:480` and `:494`, and
`_is_unfilled_metadata()` counts a prose placeholder as unfilled (`:186`).

**Latent on both sides**, per the B-174 workpad: nothing in the package writes a
prose placeholder into an `*_iri` field — the one `REVIEW REQUIRED:` writer, in
`R/semantic-closure.R`, targets a rationale column — so only a hand-edited
package reaches it.

**From `B-175`'s hand-back** (metasalmon pull request 145, merged 2026-09-23 as
`c7e4274`).

**`B-213`: the pkgdown build aborts on `main`.** Measured by the B-175 run with
pkgdown 2.2.1 on a copy of `12efe9d` plus that branch's two regenerated Rd
files: `pkgdown::build_reference()` stops with *In _pkgdown.yml, 1 topic missing
from index: "write_sdp_semantic_closure"*. Re-measured by this sweep on
`b456201` with `pkgdown::check_pkgdown()` under pkgdown 2.2.1, which reads the
index without building anything: the same message. `NAMESPACE:69` exports the
function and `man/write_sdp_semantic_closure.Rd` documents it; B-116 exported
it, and `_pkgdown.yml` last changed on 2026-08-25 (`8c8ec6a`). **Nothing in CI
would have said so:** a search of `.github/workflows/` for `pkgdown` finds
nothing, so no job builds or checks the site. The B-175 workpad records that
the function's reference page was never generated either.

**`Q-53`: R's validator reaches the remote schema on a cold session, and
metasalmonpy's makes no network call.** Measured by the B-175 run under the
shipped defaults with a cold schema cache: `validate_salmon_datapackage()` makes
one remote fetch attempt, for the whole bundle, through the readers' column
aligners (`.ms_sdp_schema_field_names()`), from 13 schema-loader calls on `main`
`12efe9d` and 5 on pull request 145's branch, where the blank-required collector
stopped loading. **Re-measured by this sweep on `b456201`**, with the loader and
the remote fetch counted and the fetch failing as an unreachable host's would:

| call, each from a cold cache | loader calls | remote fetch attempts |
|---|---|---|
| `validate_salmon_datapackage(pkg)` | 5 | 1 |
| `validate_salmon_datapackage(pkg, require_iris = TRUE)` | 3 | 1 |
| `review_metadata(pkg)` (B-175's fix) | 0 | 0 |
| `.ms_load_sdp_schema()`, the control | 1 | 1 |

The `require_iris = TRUE` call stops on the fixture's unfilled `term_iri` after
its fetch, so its counts run to that point. On a host that never answers, the
attempt costs one timeout (the correction under `B-175` above). R's
documentation for its validator makes no offline claim.

metasalmonpy's docstring for its blank-required collector reads the bundled
schema "because `validate_salmon_datapackage()` makes no network call"
(`package_io.py:2336-2337` at `3f8349a`). The B-175 run did not measure that.
This sweep did: a package built by `create_sdp()` under the vendored pin, then
the source reset to `auto`, the loader cache and the vendored-document cache
cleared, `requests.get` replaced by a counter that raises, and
`socket.socket.connect` blocked. `validate_salmon_datapackage(pkg)`, the same
with `require_iris=True` (which raised on the fixture's unreviewed IRIs, after
reading the package), and `read_salmon_datapackage(pkg)` made no remote fetch,
no GET and no socket connection, and raised no fallback warning. **The
instrument's reach was shown first, in the same process:** a cold
`load_sdp_schema()` under `auto` registered one fetch and one GET. Neither
`knowledge/parity-deviations.md` nor metasalmonpy's `PARITY.md` mentions the
difference.

**`B-214`: metasalmonpy's socket test never calls `set_sdp_code()`.** At
`3f8349a`, `test_the_offline_path_opens_no_socket_at_all`
(`tests/test_sdp_field_setters.py:460`) blocks `socket.socket.connect`,
`connect_ex` and `socket.create_connection`, then calls `review_metadata()`, the
console renderer, `set_sdp_dataset()`, `set_sdp_table()` and `set_sdp_column()`.
Its docstring says it covers "the four setters and the console renderer, because
`_SCHEMA_SOURCE` claims the bundled read for all of them". Found by the B-175
run; this sweep set the docstring against the body. The four setters share
`_set_sdp_metadata()`, so the fourth is covered by construction and not by
assertion. metasalmon's offline test, added by B-175, asserts all four.

**`B-215`: metasalmonpy ignores a schema the options select.** Codex's finding on
pull request 145 at `2b74b14` (thread `PRRT_kwDOSoVfrc6lNfgN`) was that a schema
selected through `metasalmon.sdp_schema_base_url` or
`metasalmon.sdp_schema_source` no longer reached the scan or the setters. The
B-175 run reproduced it with a selected bundle adding a required `dataset.csv`
field, `funding_source`, cached under the writers' key: at `2b74b14` the writer
wrote the column, `review_metadata()` omitted it,
`set_sdp_dataset(funding_source = ...)` failed with *'dataset.csv' has no such
field*, and the validator's blank-required collector lost it, where `main`
`12efe9d` honoured all four.
`7c22fa3` fixed it by reading the bundle under the default options only, and
that is what merged.

**metasalmonpy has the finding verbatim, and has had it since its pull request
28 merged on 2026-09-16.** `_SCHEMA_SOURCE = "vendored"`
(`sdp_field_setters.py:153` at `3f8349a`) is passed to every schema read in
`sdp_field_setters.py` and to the validator's collector in `package_io.py`
(`:2345-2357`). Run by this sweep on `3f8349a`, with the same shape of bundle
cached under the key `set_sdp_schema_source("remote")` selects: the writers'
field list included `funding_source`; `review_metadata()` did not report it;
`set_sdp_dataset(funding_source=...)` raised *dataset.csv has no such field:
funding_source*; the collector did not name it; and no GET was made. **The
control:** with `_SCHEMA_SOURCE` pointed at the session's source, the scan and
the collector both reported the field. That control earned its place: the first
version of the probe tested the collector by iterating the DataFrame it returns,
which yields column labels, and reported "not named" whatever the collector
did. The port is recorded as owed in `parity-deviations.md` and in the
roadmap's release index, in this change.

**From `B-176`'s hand-back** (metasalmon pull request 146, merged 2026-09-23 as
`11e8a2f`). Its workpad measured each finding below in both implementations — R
on its branch, metasalmonpy on `main` `3f8349a` with the same stub retrieval —
and found each behaving identically, which is why the shared ones are pairs.

**`B-216`: metasalmonpy counts a recorded hand-picked accept as ontology-gap
evidence.** Pull request 146 records a hand-picked accept as a row of its own,
`source` `user`. Codex found on its first head, `142ff91`, that
`detect_semantic_term_gaps()` then reported a false gap: on a fixture whose
`spawner_count` slot holds two `ols` candidates, one real gap, the post-review
file gave a second row for the slot, with a blank `search_query`,
`top_non_smn_source` `user`, the hand-picked IRI and placement `uncertain`.
`52b0a6c` excludes `source = "user"` rows in R. metasalmonpy has recorded the
same row since its #28 and still counts it: measured on `3f8349a`, one gap row
before a hand-picked accept and two after. A hand-picked IRI under
`w3id.org/smn/` does not trigger it — measured at `142ff91`,
`https://w3id.org/smn/HandpickedSmn` gives one row before and one after —
because the detector counts that namespace as `smn`. **No function in either
package passes a post-review file to the detector** (a search of `R/` at
`b456201` and of metasalmonpy's modules at `3f8349a` finds no caller), so a user
reaches it by passing `semantic_suggestions(path)` as `suggestions`. Pull
request 146 wrote the port's specification into `parity-deviations.md` and the
release index, saying the metasalmonpy item was still to be filed; this sweep
put the id in both places.

**`B-217` and `B-218`: a decision hidden by `max_candidates`.** On a
six-candidate slot, `accept_suggestion(..., rank = 6)` after
`review_semantics(max_candidates = Inf)`, applied, then the review rebuilt at
the default: no decided row is shown and no `DECIDED` line is printed, in both
implementations, while the slot still leaves the default queue. In R on
`b456201` the default queue computes the decided set at
`R/review-console.R:394`, inside the branch `include_filled = TRUE` skips, the
rank filter follows at `:398-399`, and the `DECIDED` line is built only from
rows carrying a decision (`:661-666`). metasalmonpy at `3f8349a` has the same
shape (`review_console.py:694-695`, filter at `:698-699`). A hand-picked accept
does not hit it, because pull request 146 inserts that row at the head of its
slot.

**`B-219` and `B-220`: an accept whose IRI is empty.**
`accept_suggestion(iri = "REVIEW:")` passes the non-empty check, which runs
before the marker is stripped: R checks at `R/review-console.R:886` and strips at `:907` on
`b456201`; metasalmonpy checks at `review_console.py:1153-1154` and strips at
`:1170` on `3f8349a`. The B-176 run measured the consequence: on `main`
`12efe9d` apply clears the field and records nothing; on its branch and in
metasalmonpy it clears the field and records an `accepted` row with an empty
`iri`, which `review_semantics()`, `apply_semantic_suggestions()` and the
closure reader each drop. **The two strips are not the same function**: R's
removes `^\s*REVIEW\s*:\s*` ignoring case (`R/package-helpers.R:3787`), and
metasalmonpy's removes a leading `REVIEW:` compared upper-cased
(`review_console.py:140`), so a space before the colon is stripped by one and
not the other. That is why each item's condition names the spellings its own
package's strip removes rather than a shared list. `Q-63` owns which spellings
every detector in both packages should recognise, so the pair cannot close the
difference by accident or leave it unowned. Each package is itself mixed as well:
R's four `^REVIEW:` detectors and both packages' literal-substring output guards
disagree with their own strips, and Q-63 lists every site. `Q-18` holds the
neighbouring question of the marker's trailing space.

**`B-221` and `B-222`: the `term_type` a hand-picked IRI gets.** With an
`owl_class` candidate at rank 2, `accept_suggestion(iri = <that IRI>)` writes
`term_type` `skos_concept`, and re-applying the rebuilt review — which replays
the decision at rank 2 — writes `owl_class`, in both implementations, so that
one path is not byte-stable across a rebuild. In R, on `main` `f6cd22a`, the
decision sits on the slot's first row (`R/review-console.R:913`), and the writer
takes the type from that row only when its `iri` equals the accepted one,
falling back to `skos_concept` (`R/metadata-write.R:463-473`). The B-176 run
scoped its `NEWS.md` sentence about byte-identical re-application to the case
where no candidate carries the IRI, for this reason.

**From `B-142`'s hand-back** (metasalmon pull request 147, merged 2026-09-23 as
`b456201`).

**`B-223`: a tagged scalar in the EML sidecar.** Measured by the B-142 run on
`main` `12efe9d` with yaml 2.3.12 and the option unset: an `!expr` tag in
`metadata/eml-mapping.yml` came back as its text from
`.ms_closure_mapping_paths()` and from `write_eml_from_sdp()`, whose EML methods
paragraph carried the text, with yaml's warning *Evaluating R expressions
(!expr) requires explicit `eval.expr=TRUE` option*; since B-142 the explicit
argument also silences that warning. Any unrecognised local tag, such as
`!foo`, reads the same way. metasalmonpy at `3f8349a`, PyYAML 6.0.1:
`_read_mapping_yaml()` (`eml.py:3704`) raises *EML mapping sidecar ... is not
valid YAML* on the EML and KNB paths, and `_mapping_paths()`
(`semantic_closure.py:851`, `yaml.safe_load()` at `:864`) falls back silently
to the default closure paths. Register row 14 records PyYAML for the sidecar and
says nothing about tags. The roadmap's `B-142` paragraph says the difference is
tracked as its own queue item; this is that item.

**`B-224`: yaml's history, told two ways in one `NEWS.md` section.** yaml's own
NEWS dates the argument to 2.1.19 (*"Added `eval.expr` option"*) and the
default change to 2.3.0 (*"Made `eval.expr` default to `FALSE`"*). The B-142
run read `yaml.load()`'s signature in CRAN's archived tarballs —
`getOption("yaml.eval.expr", TRUE)` in 2.2.0 and 2.2.2, `FALSE` in 2.3.4 — and,
on yaml 2.2.2 built from the archive with no option set, measured `main`'s
remote rules read and closure read evaluating a tag. `NEWS.md:129`, in #111's
validator entry under the development heading, calls `yaml (>= 2.2.0)` "the
version that introduced the argument", and `:125-128` describe the exposure as a
session that turned the option on; `tests/testthat/test-sssom.R:491-493` says
yaml's own default is `FALSE` and that such a session is the worst case. Since
`b456201` the same `NEWS.md` section also carries B-142's entry, which states
the history correctly (`:329-331`), so the section contradicts itself. `B-189`'s
card makes the same understatement in its rationale; its retirement condition
is unaffected.

**`B-225`: nothing pins metasalmonpy's other YAML reads.** Read by the B-142 run
on `3f8349a`: the sidecar goes through `_read_mapping_yaml()`, whose loader is
`_StrictSafeLoader` (`eml.py:3676`), a `yaml.SafeLoader` subclass adding only a
duplicate-key check and a timestamp-as-text constructor; the closure's paths go
through `yaml.safe_load()` (`semantic_closure.py:864`); both rules reads go
through `_rules_scalars()`, a regular-expression scan (`sdp_schema.py:383`,
`:406`); and the SSSOM header goes through `_parse_yaml_subset()`
(`sssom.py:456`), which `B-189` is to pin. Nothing fails if
`_strict_yaml_loader()` is swapped for `yaml.Loader`, or `safe_load()` for
`yaml.load()` or `full_load()`.

**From `B-3`'s hand-back** (metasalmon pull request 149, merged as `19bf188`).

**`Q-54`: the two request shapes.** Measured by the B-3 run against metasalmonpy
`main` `3f8349a`, with R read at its branch head and re-read by this sweep on
`b456201`:

| | R | metasalmonpy |
|---|---|---|
| temperature | `0` on semantic review, omitted for an `openai` GPT-5 model (`R/llm-semantic-helpers.R:1693-1697`); `0.2` on chat decomposition (`R/chat-decomposition.R:443-450`) | none |
| JSON mode | never | `response_format: {"type": "json_object"}` (`llm_review.py:422`) |
| OpenRouter attribution | `HTTP-Referer` and `X-Title` (`R/llm-semantic-helpers.R:1741-1742`) | none |
| user agent | `metasalmon/<version>` (`:1734`) | the `requests` default |

metasalmonpy's chat decomposition goes through the same `request_json()`
(`chat_decomposition.py:279`), so both of its paths send one shape. Both
packages send a configured `reasoning_effort` on semantic review; R's chat
decomposition sends none, and whether metasalmonpy's resolves one there was not
measured. A search of both registers for temperature, `response_format`,
`json_object`, reasoning effort, referer, `X-Title`, user agent, `request_json`
and the endpoint path finds nothing relevant; row 60 matches only on "billable
LLM requests".

**Reasoning effort, measured 2026-09-24** on metasalmon `main` `abfc7d6` and
metasalmonpy `main` `e595752`, which refines the sentence above. R resolves
`METASALMON_LLM_REASONING_EFFORT` when no argument names an effort, then drops
the effort for every provider but `openai` (`R/llm-semantic-helpers.R:412-418`),
and the body builder sends what is left (`:1699-1701`). metasalmonpy reads no
such variable (no `.py` file contains `REASONING_EFFORT`) and sends an effort
whenever `llm_reasoning_effort` names one, for any provider
(`llm_review.py:424-425`). So semantic review differs twice: a session that sets
only the variable sends an effort from R and none from metasalmonpy, and an
effort named for OpenRouter reaches the provider from metasalmonpy and not from
R. Neither chat path sends one today: R's builds its own body, and metasalmonpy's
passes `reasoning_effort=None` (`chat_decomposition.py:253`). R's chat path
resolves its config through `.ms_llm_resolve_config()` with no effort argument
(`R/chat-decomposition.R:487-494`), so routing it through the shared builder, as
B-128 does, would make it send the variable's value. The Codex review of pull
request 150 on `e03fd35` found the chat-path half.

**`B-226`: a third request, in the benchmark.** `scripts/theme-a-benchmark.R`
builds the endpoint at `:2074` and the request at `:2106-2130`, unchanged
between the B-3 run and `b456201`: its own user agent,
`metasalmon-theme-a-benchmark/1`, and for OpenRouter its own `X-Title`,
*metasalmon Theme A benchmark*, with the authorization and content-type headers
and the timeout written out again. It already reaches the body builder through
`getFromNamespace()`, and records the provider's resolved model and refuses a
substituted one. The single-builder guard's header says the script is outside
its reach (`tests/testthat/test-llm-chat-request.R:35-39`). The B-3 run also found
`.ms_chat_http_request()` accepting `response_schema` and ignoring it; that
belongs to `B-31`, which owns the engine's request contract, and is not filed
separately.

**Superseded 2026-10-01 by B-328.** The benchmark's live request builder was
deleted with the live mode. Its proposed shared-builder repair was not made;
`queue/items/B-226.yaml` holds the current retirement state.

**From `B-191`'s run** (metasalmonpy, measured on `main` `3f8349a` and on the
run's local fix `8476b8e`, Python 3.11.15 with pandas 3.0.6).

**`B-227`: bare `pytest`.** `tests/test_validation.py:5`
(`from validation import validate_semantics`) and
`tests/test_term_deduplication.py:5` (`from term_deduplication import ...`)
resolve only when the checkout root is on `sys.path`, which `python -m pytest`
from the root arranges and bare `pytest` does not. Bare `pytest -q` — the
command metasalmonpy's `AGENTS.md` documents after `pip install -e ".[test]"`
(`AGENTS.md:228` at `3f8349a`) — and `python -m pytest -q` launched from inside
`tests/` both stop at two collection errors, *No module named 'validation'* and
*No module named 'term_deduplication'*, and report *Interrupted*, the same
before and after the B-191 fix.

**`B-228`: the old shared workpad.** metasalmonpy `3f8349a` still carries
`.hub/workpad.md`, holding B-126's report, beside a `.hub/workpads/` directory
that has no `B-126.md`. B-140 retired the shared path in metasalmon only. The
B-165, B-144 and B-191 runs each named it, and none moved it, since it was none
of theirs.

**From *The 2026-09-16 network-guard finding* above.**

**`B-229`: a re-run erases the flake it fixes.** Filed from the orchestrator's
*Salmon Hub Decisions* page (the card *A re-run erases the flake it fixes*,
2026-09-23), which carries the B-197 run's figures of 2026-09-16, recorded in
that section: across 484 `R-CMD-check` runs, ten had ever finished failed and
none since 2026-09-01, while four carried `run_attempt > 1`, three of them in
the five days to 2026-09-16. **Re-measured by this sweep on 2026-09-23 through
the Actions API**, reading workflow `R-CMD-check` (id 322644612): 551 runs, 549
completed and 2 in progress; 387 `success`, 152 `cancelled` and 10 `failure` —
the same ten, created between 2026-08-10 and 2026-08-26 — so none since
2026-09-01. Four runs carry `run_attempt` 2, each concluding `success`: 215
(2026-08-18), 337 (2026-09-12), 360 (2026-09-15) and 449 (2026-09-16). None of
the 22 runs created from 2026-09-17 on failed or was re-run. The 2026-09-16
count was taken during that day: runs are numbered in creation order, the 484th
was created at 18:36 UTC and the 485th at 18:58, and 529 were created before
2026-09-17.

**What the per-attempt endpoint shows that the run list does not.** Reading each
re-run's attempts: 337, 360 and 449 each have attempt 1 concluding `failure` and
attempt 2 `success`, and 215's attempt 1 was `cancelled`. So three failures are
invisible to any count taken from the run listing, and recoverable without the
blob-storage redirect the 2026-09-16 reading needed for logs, because the
attempt endpoint keeps each attempt's conclusion. The three are flakes already
filed: 337 is pull request 112's, the one `B-132` records; 360 is run
34912254547, `B-155`'s pak install failure; and 449 is pull request 137's
DataONE 503, `B-197`'s.

**Instrument (2026-09-30; reach check added 2026-10-02):**
`python3 scripts/ci-attempt-history.py --control-run-id 35105540412` reads the
workflow-run pages returned by the API, discovers reruns, and reads every one
of their per-attempt endpoints. The supplied ID is the independently observed
run 449 (failure, then success); it checks that this known rerun was actually
reached and does not filter or determine the counts. A missing or changed
control stops JSON output until another known failed-then-successful rerun is
supplied. Its JSON names each count's unit: run failures from the listing,
failed attempts, rerun *runs*, and successful reruns hiding prior failed attempts.
Single-attempt runs use their sole conclusion from the listing; no log download
is needed. On the measured 902-run listing, 32 run-level failures become 35
failed attempts: runs 337, 360 and 449 each retain `failure` then `success`,
while 215 retains `cancelled` then `success`. These are observed counts of
returned metadata, not an atomic snapshot, a guarantee that every API page was
returned, or a count of deleted history.
The source endpoints and offline/live verification are in
`../.hub/workpads/B-229.md`.

**From the 2026-09-23 rulings.**

**`B-230`: the metasalmonpy half of the ruling on `REVIEW:`-marked IRIs.** The
ruling and the plan that implements it are on `B-177`'s card; the evidence for
the question is `B-177`'s entry under *The R halves of the 2026-09-15 Codex
findings on metasalmonpy PR #28* above. What the Python half has to move, read
by this sweep on `3f8349a`: `_collect_review_issues()`
(`package_io.py:2465-2496`), which the EDH gate builds on, sweeps `tables.csv`,
`column_dictionary.csv` and `codes.csv` for `REVIEW:` IRIs and not
`dataset.csv`; `_REVIEW_IRI_FILES` (`sdp_field_setters.py:259`) lists the same
three; and `test_which_files_a_review_marker_actually_blocks`
(`tests/test_sdp_field_setters.py:213`) pins strict validation refusing a marker
in `tables.csv` and `column_dictionary.csv` and passing one in `codes.csv` and
`dataset.csv` — the answers measured on 2026-09-16 and recorded on `B-177`'s
card.

**From Brett's question on 2026-09-23 about the smn documentation site.**

**`B-231` and `B-232`: 43 of smn's 159 local terms carry no definition, and 41
of them show a blank entry on the published site.** Brett noticed it at
`https://salmon-data-mobilization.github.io/salmon-domain-ontology/#/Run`.
Measured by this sweep with rdflib 7.6.0, on salmon-domain-ontology `main` at
`d45f8f7`. The scope was every `smn:` IRI in `ontology/modules/*.ttl` typed as an
OWL class, an object, datatype or annotation property, or a SKOS concept or
concept scheme. That is 159 terms, and 43 of them carry neither
`obo:IAO_0000115` nor `skos:definition`. By module, the 43 fall:

- 7 in `01-entity-systematics.ttl`;
- 29 in `02-observation-measurement.ttl`;
- 2 in `04-management-governance.ttl`;
- 5 in `07-controlled-vocabularies.ttl`.

Modules 03, 05, 08 and 09 and `alignment-research.ttl` have none.

Two of the 43 carry an `rdfs:comment`, which the site shows in the
definition's place: `AggregatedMeasurement` and `FishLengthMeasurementType`.
For the other 41 it shows nothing. Measured a second time under the stricter
rule the repository already uses for some of its terms (`skos:definition` for a
SKOS term, `obo:IAO_0000115` otherwise), the count is still 43, and no term is
defined in the wrong property for its kind.

**It is not a rendering defect.** `smn:Run`, at
`ontology/modules/02-observation-measurement.ttl:99`, carries a label, a
superclass and `rdfs:isDefinedBy`, and nothing else. Its entry in
`docs/index-en.html` shows exactly those three.

**The gap was counted and never filed.** The ontology repository's
`docs/annotation-gap-ledger.md` records "Missing definitions: **43**" under
*Current status (2026-05-13)*. Its list and the 43 measured here are the same
terms. Five of its module-02 entries now sit in module 07 as SKOS concepts,
moved there by the 2026-08-13 methods-as-SKOS migration.

The hub's `knowledge/plans/2026-08-12-ontology-alignment-pass.md` cites the
ledger's count among the things S9 step 1 would fix. No queue item was ever
filed, and `S-09`'s condition does not mention definitions, so the stream could
close with the gap still open.

Nothing in the build reads the ledger. The one check that asserts a definition
exists is `require_term_annotations()` in
`scripts/verify_year_age_semantic_contract.py`, which calls itself "the
repository's minimum human-facing annotation contract", and it runs only on the
terms that script names. That is why `B-231` exists alongside `B-232`: the count
stayed at 43 for four months in a file nothing checks.

**Why the ledger could not simply be worked through.** Its ground rules forbid
inventing a definition. Its 2026-05-13 backfill note says there was no usable
wording for these terms in the three sources it checked: the prior GCDFO
release, the RDA case-study sheet and the Hakai GraphML source. So `B-232` is
source work before it is ontology work. The commons is where that work belongs:
the roadmap's census of `salmon-knowledge-commons`, taken 2026-08-18, lists a
run-timing card among its eleven concepts, none of them human-verified at the
time.

**The cost reaches metasalmon.** Its smn retrieval takes a candidate's
definition from `iao:0000115`, `skos:definition` and `rdfs:comment`
(`R/term_search_smn.R:302`, the same line on `b456201` and on `main`
`f6cd22a`). `.smn_role_flags()` draws part of its role evidence from that text
(`:161`). For these terms it has a label and nothing more.

**Terms another item already touches.** Four of the 43 are also in other items:

- `B-108` deletes `smn:NCBITaxon_8018`, which therefore needs no definition.
- `B-108` also removes the range pins on `smn:observedTaxonFamily` and
  `smn:observedTaxonSpecies`. Both terms survive and still need definitions.
- `B-107` changes `smn:Characteristic`'s superclass. It also survives and still
  needs a definition.

`smn:Run` cannot be defined until `Q-61` is ruled, because smn uses the word
two ways. The measurements are in that question's entry in
[`questions.md`](questions.md) and are not repeated here.

**From the RMIS vocabulary recommendation, 2026-09-23.**

**`B-233` and `B-234`: both SSSOM readers reject canonical SSSOM/TSV.**
The SSSOM specification says the built-in prefixes (`owl`, `rdf`, `rdfs`,
`semapv`, `skos`, `sssom`, `xsd`, `linkml`) may be omitted from a file's
`curie_map`, and that a canonical writer must not include them
(<https://mapping-commons.github.io/sssom/dev/spec-intro/>,
<https://mapping-commons.github.io/sssom/dev/spec-formats-tsv/>). Both
statements were read on 2026-09-23 by the agent that wrote the RMIS
recommendation.

metasalmon's reader looks up every CURIE prefix in the file's own `curie_map`
and aborts with *uses unknown CURIE prefix* when it is absent
(`R/sssom.R:405-409` on `main` `f6cd22a`). Nothing in `R/sssom.R` supplies the
built-in set. metasalmonpy's reader does the same (`sssom.py:595`). The
agent's canonical example mapping set was:

- rejected by `read_sssom_mapping_set(validate = TRUE)` with *uses unknown
  CURIE prefix "skos"*;
- accepted once `rdfs`, `semapv`, `skos` and `sssom` were declared;
- read and validated without error by sssom-py 0.4.21.

This is therefore the only objection. Checked against temporary copies;
metasalmon's working tree stayed clean.

Two related notes, neither filed as its own item:

- metasalmon accepts full IRIs in entity-reference slots (`R/sssom.R:382`),
  which the SSSOM/TSV specification says parsers *should* reject. sssom-py
  accepts them too.
- metasalmon requires `mapping_cardinality` on every `sssom:NoTermFound` row.
  SSSOM only fixes the value (`1:0`) when the slot is filled, so this is
  stricter than the specification but harmless.

**`B-235`: `HUB.md` contradicts its own writes register in thirteen places.**
Found on 2026-09-24 by the agent trimming `HUB.md` for length, reading the file
on `main` at `7bfc3ca`. Sections are named rather than line-numbered, because
line citations into this file have gone stale three times. None of these was
fixed in the trim, which changes no rule.

- **A.** *What you must never do*, the pull-request bullet, says R16 permits
  "three further things and nothing more" on an agent's pull request. The
  register has since added the "@codex review" trigger and the description
  correction, and the same list's API bullet counts eight writes.
- **B.** *The standing authorization*, "Three more operations", merge bullet:
  "never in another member repository even one Brett works alone in; and never
  the agent's own hand-back draft". This contradicts the approved-merge row
  (R16), the `excludes` of the merge-in-this-repository row, and the
  never-list's merge bullet.
- **C.** "That is the whole grant.", after the quoted grant, predates R15, R16
  and the 2026-09-23 upkeep rows. The register governs.
- **D.** *Hand back*: "The item stays unclaimable until Brett merges." Since
  R16 agents merge delegated pull requests too. The `done` state was widened;
  this sentence was not.
- **E.** *Reporting*: "an agent may not write an issue comment at all". The
  "@codex review" trigger is a permitted issue comment.
- **F.** The merge-in-this-repository row (R15) requires only green checks.
  The approved-merge row, the never-list and *Delegated* also require a
  completed Codex review, and *Delegated* adds two more conditions. metasalmon
  is solo, so both rows apply to it, and the R15 row is the looser.
- **G.** `writes.denied` lists six pull-request operations. Neither the
  "@codex review" comment nor the CI re-run is among them. If either counts as
  a pull-request operation, the entry denies what two upkeep rows permit.
- **H.** `scope_note` and `self_suspends` cover writes "against a claimed queue
  item". Merges, promotions and small pushes to `main` are usually not made
  against a claimed item, and `reinstated_2026_09_23` already treats writes on
  unclaimed pull requests as out of scope. So whether those rows, and a breach
  of them, fall inside the register at all is unclear.
- **I.** The draft-pull-request row's `enforced_by` says it is "the one
  permitted operation with no client check behind it". Eleven rows now say
  "nothing mechanical".
- **J.** Class 5 says the parity fact's three copies "have disagreed twice".
  `AGENTS.md` records four.
- **K.** The `review` state reads "Work is pushed and handed back". A
  hand-back in a shared repository pushes nothing. This is the governance call
  already on Brett's decisions page.
- **L.** The small-push row calls "small and mechanical" "a judgement". The
  body says the phrase "is enumerated rather than left to judgement".
- **M.** The draft-pull-request row's `shape` and *Hand back* both say a pull
  request in a class reserved to Brett "stays a draft, unmerged and
  unanswered". The reply-to-a-review-comment row has no class exception, so it
  permits answering Codex on that draft. Practice on 2026-09-24 followed the
  reply row: B-179's metasalmonpy #39 and B-187's #156 answered Codex on
  reserved drafts, so that Brett reviews a change Codex has already passed.
  Added to this list on 2026-09-24, found by B-179 and B-144's workpads.

Two trivial ones ride along. `.hub/agent-brief.md` is said to live "beside
this file", but it is under `.hub/`. `self_suspends` says "the reinstatement
above", in the singular, and there are now two. The field list's omission of
`severity` and `stream` is the same finding as Q-52 and is tracked there.

**`B-236`: no sdp release tag carries the ruled temporal pattern.** Brett ruled
on 2026-09-23 that B-198's remote pin names a tag ("B198: Switch to a tag"). On
2026-09-16, smn-data-pkg's only tags were `sdp-0.2.0` and `sdp-0.3.0`, and the
Q-51 commit `f86d9b4` was sixteen commits ahead of `sdp-0.3.0`. So B-198 and
B-199 were waiting on a tag nobody owned. The Codex review of pull request 150 found the
gap. B-236 was filed to own the tag, and this change added it to both items'
`blocked_by`. The name and the act are Brett's.

**`B-223` narrowed, and `Q-62` filed.** B-223 changed R's semantic closure reader
along with the two EML paths. On that path metasalmonpy falls back to the default
paths rather than refusing. So B-223 would have closed while leaving an
unrecorded difference, as the Codex review of pull request 150 pointed out. This
change gave the closure path to Q-62.

**`B-237`: `smn:Run`'s definition gets its own owner.** B-232 counts a term as
accounted for when its meaning waits on a ruling, and Q-61 said the definition
would be "written under B-232" afterwards. B-232 can retire first. If it does,
nothing owns the definition once Q-61 is ruled. The Codex review of pull request
150 found the gap. B-232's condition was changed to require every term deferred for a
ruling to have an item, sequenced after that ruling, that owns its later
definition. B-237 was filed as that item for `smn:Run`.

**`B-238`: the research behind B-232's definitions gets a commons owner.**
B-232 writes a definition for every undefined local smn term, each from a source.
Establishing what a term means is durable salmon knowledge, which AGENTS.md sends
to the commons, but B-232's condition let it retire with that research recorded
only in ontology annotations. One item cannot finish work in two repositories, as
the Codex review of pull request 150 pointed out. B-238 was filed to own the commons
cards, and this change sequenced B-232 after it and made B-232's condition cite
each card by commit.

**`B-239`, and three follow-ups from the next review round.** B-238 counted a
term deferred for a ruling once its card stated the question, but after the
ruling nothing in the commons would have owned changing the card. B-239 was filed
to own that for `smn:Run`, sequenced after Q-61, and B-237 was sequenced after
B-239 and made to cite the updated card. This change also made B-237 delete
`smn:Run`'s row from B-231's exemptions file when it adds the definition, so the
guard is not left suppressing a term that has one, and made B-198 and B-199
re-vendor from the exact tag B-236 creates, the ref the remote pin names, rather
than from `f86d9b4`, so online and offline sessions cannot load different
bundles.

**Exemption rows retire with their terms.** B-231 was written to seed an
exemption for every local smn term undefined when it lands, and B-232 to empty
the list. Only B-237 said to delete its row, so B-232 could have defined every
other term and left its row in place, and a later loss of that definition would
have passed the guard. B-108 was in the same position for `smn:NCBITaxon_8018`.
The next Codex review of pull request 150 found it. This change made B-231's
check fail on a stale row, one whose term has a definition or is no longer a
local term, and made B-232 and B-108 each delete their rows in the change that
defines or removes the term.

**The whole bundle, not one schema.** B-198 and B-199 asked for a re-vendor
of `dataset.schema.json` only, but each package's remote fetch loads eight files:
six metadata schemas, the profile and the rules. So the pin could have moved to
B-236's tag while the fallback kept stale copies of the other seven. This change
made both re-vendor the complete bundle from the tag, commit a manifest of each
file's SHA-256, and test the vendored files against it. The Codex review of pull
request 150 found it.

**Two more owners.** B-238 required a commons card proposing definition
wording for every term in B-232's scope, which no card can do for
`smn:NCBITaxon_8018`, since B-108 deletes it. This change let a term that an open
item deletes go without a card, accounted for by naming that item. Q-61 could
have retired on the ruling alone, while options (b) and (c) need ontology work
B-237 did not own; this change made its retirement wait on an owner for every
consequence of the chosen option, including a commons gap for a newly minted
concept. The Codex review of pull request 150 found both.

**Three sequencing fixes from the same review.** A ruling decides the shape of
three items: Q-54's temperature ruling decides B-128's request shape, and Q-53
decides which schema B-204's and B-205's pattern check enforces. So this change
added each question to its items' `blocked_by`, which is where the live
dependency is kept; this paragraph records why it was added, not whether it
still holds. This change also moved the closure-path difference in the
roadmap's B-142 passage from B-223 to Q-62.

**A minor tag carries its own profile path, and this section keeps no blocker
state.** B-236 could have retired on an `sdp-0.4.0` tag cut on a commit whose
profile still said v0.3, and B-198 and B-199 would then have pinned a release
that claims a version its own profile does not carry. This change made B-236's
condition put the profile move in the release pull request whenever the name is a
new minor. Separately, several paragraphs above said an item "now waits on"
another, which restated the live `blocked_by` field in prose that nothing
checks; this change rewrote them to record what each change did and why. The
Codex review of pull request 150 found both.

**Three more owners from the next review.** Publishing a v0.4 profile freezes
v0.3, whose schema URLs are unversioned, and keeping a frozen profile's schema
bytes is B-208's subject; so a minor release depends on B-208 where a patch does
not. This change recorded that dependency in B-236's condition, because B-236 is
where the minor-or-patch answer is made. Q-53, Q-54, Q-62 and Q-63 each let a
ruling that keeps a difference retire only once both parity registers had been
written, which no metasalmon item can do; this change rewrote each to ask for a
pair of register items, one per repository. Under Q-61's option (c) the commons
gap entry had no runnable owner, since B-239 was blocked on Q-61 and owned only
`run.md`; this change gave B-239 the gap entry and tied Q-61's retirement to its
owners being filed. The Codex review of pull request 150 found all three. `B-235`
also gained a thirteenth passage, *M*: `HUB.md` says a reserved pull request
stays "unanswered" while the reply row lets agents answer Codex on it.

**Q-61 moved to metasalmon, and B-232 to one pull request.** Q-61 was
declared `repo: salmon-domain-ontology`, but retiring it meant recording a ruling
in `knowledge/questions.md` and filing queue items, both writes in this
repository, and its ontology consequences already had their own items; this
change moved it. The Q61 entry in `questions.md` had copied Q-61's retirement
rule and owner mapping; this change pointed it at the item instead and dropped
from Q60's owner line the dependency it had restated. B-232 allowed several pull
requests, which one claim cannot produce; this change made it one pull request
with a commit per module. The Codex review of pull request 150 found all three.

**The profile path, the validator cards, and this section's tense.** Under a
minor tag, B-198 and B-199 could have moved the pin and re-vendored every file
the loaders request while `.ms_sdp_profile_path()` (`R/schema-helpers.R:71-73`)
and metasalmonpy's `SDP_PROFILE_PATH` went on naming the v0.3 profile, so both
packages would have pinned the new tag and loaded the frozen profile. This change
made both cards move the profile path with the pin under a minor name. Q-53 had
been added to B-204's and B-205's `blocked_by`, but both conditions still named
the vendored file, and Q-53 can rule for a remote-first validator; this change
made recording Q-53's ruling include updating both cards to the schema copy it
selects, and took the copy out of their conditions until then. The same review
found that the paragraphs above restated live conditions of B-236 and of Q-53,
Q-54, Q-62 and Q-63; this change rewrote the section in the past tense. The
Codex review of pull request 150 on `7daeea6` found all three. Separately, B-201's
sentence that the metasalmonpy `v0.5.0` tag was still Brett's to make was
corrected, because the tag was made on 2026-09-24 on `67fb486`; the Codex review
of metasalmon pull request 159 found it.

**Q-54's ruling owns B-128's condition too.** Q-54 asked its temperature ruling
only to say what becomes of B-128, whose condition assumes R's chat path keeps
sending a temperature, so a ruling to send none could have retired Q-54 and
unblocked B-128 with a condition the ruling contradicts. This change made
recording that ruling update, replace or retire B-128, as Q-53's does for B-204
and B-205, and added the same pointer to B-128. The Codex review of pull request
150 on `462cf5f` found it.

**Q-54 gained reasoning effort, and B-234 the redefinition rule.** B-128's routing
would make R's chat path send a reasoning effort resolved from the environment,
which neither chat path sends, and Q-54 listed four differences without it; the
measurement under Q-54 above found two more on semantic review. This change added
reasoning effort to Q-54 as a fifth difference and made B-128 follow that ruling
too. B-233 rejects a `curie_map` entry redefining a built-in prefix if the SSSOM
specification forbids it, and B-234 did not, so the halves could have landed with
different accepted sets; this change gave B-234 the same conditional rule. The
Codex review of pull request 150 on `e03fd35` found both.

**The two questions entries followed their items.** The Q53 entry in
`knowledge/questions.md` named only B-204 as the card whose pattern check the
ruling decides, and the Q54 entry listed four differences. This change made Q53
name B-204 and B-205 and leave how the ruling reaches them to `Q-53`, and made
Q54 list reasoning effort and its effect on B-128. The Codex review of pull
request 150 on `0fdc5a5` found both.

**B-223's direction became Q-62's to rule, and Q59 stopped copying a plan.**
B-223 recorded R moving to refusal on the EML and KNB reads as a default Brett
had been offered and had not overruled, which read the absence of an objection
as a ruling on which side of a divergence moves. This change widened Q-62 from
the closure path to both readers of the EML sidecar, added Q-62 to B-223's
`blocked_by`, and made recording Q-62's ruling update, replace or retire B-223.
The Q59 entry in `knowledge/questions.md` had copied the implementation plan on
B-177's card; this change pointed it at B-177 and B-230 instead. The Codex
review of pull request 150 on `4d84682` found both.

Every paragraph in this section records what a change made on 2026-09-23 or
2026-09-24 did, and why. The conditions in force are in the item files under
`queue/items/`, and where the two differ, the item file is right.

### The 2026-09-25 queue sweep

**What the 2026-09-25 runs found and did not absorb, filed as `B-246` to
`B-277`.** Each entry is headed by its queue ids. **State, severity and each
item's condition live in `queue/items/` and are not restated here**: this
section is what those items' `evidence:` pointers resolve to. It holds the
measurements, meaning what was observed, on which tree and by whom, and for each
item the reason its severity was proposed, given without the value.

**Where a number comes from is part of the number.** Each measurement is cited
to the run that took it and the tree it ran on, and every workpad cited is on
its repository's `main` unless a pull request is named. This sweep's own runs
used Python 3.11.15 with pandas 3.0.5, requests 2.33.1 and PyYAML 6.0.1,
against `git archive` exports of metasalmonpy imported from a directory named
`metasalmonpy`: `main` at `f1f7230`, its tip when this was written, and
`012d04b` for two probes whose modules are identical on both commits. It ran no
R. Every statement below about R code that is not cited to a run was read on
metasalmon `main` at `e9c377e`, and says so. The sweep's scripts were scratch
files and are not committed.

**From the B-219 and B-220 runs** (metasalmon pull request 165, metasalmonpy
pull request 45).

**`B-246` and `B-247`: the `REVIEW:`-marker cases the two fixes left open.**
B-219 and B-220 moved `accept_suggestion()`'s non-empty check after the marker
strip on the `iri =` path. Four neighbouring cases are open.

- *A shortlisted candidate whose `iri` is only the marker.* In R, measured by
  the B-219 run on its branch with the fix: `review_semantics()` queues the
  candidate, because its `has_iri` filter tests only that the value is not
  blank (`R/review-console.R:294`), and `accept_suggestion(rank = 1)` records
  `decision_iri` `""`, because the refusal runs only when `iri` was passed
  (`:992`). In metasalmonpy, measured by this sweep on `f1f7230` with a
  one-candidate review built from the test module's `_suggestion_row()`: for
  `"REVIEW:"`, `"REVIEW: "` and `"review:"` the candidate is queued and
  `accept_suggestion(..., rank=1)` records `decision_iri` `''`, while
  `"REVIEW:"` passed as `iri=` is refused, which is B-220's fix. The `keep`
  mask there tests only that the text of `iri` is not empty
  (`review_console.py:577-581`). No producer in either package writes such a
  candidate, so a hand-edited or external suggestions table reaches it.
- *Replaying a recorded accept of such a row.* In R, measured by the B-219 run:
  a recorded `accepted` row whose `iri` is only the marker replays with an empty
  `decision_iri`, through `.ms_review_seed_recorded_decisions()` (`:128`). In
  metasalmonpy it was read and not run: `_review_seed_recorded_decisions()`
  sets `decision_iri` from `_strip_review_iri()` of the row's `iri` in the same
  way (`review_console.py:488`).
- *A doubled marker.* In R, measured by the B-219 run on `main` `6f4c1e8` and
  unchanged by its fix: `iri = "REVIEW: REVIEW:"` records `decision_iri`
  `"REVIEW:"`, because `.ms_strip_review_iri()` removes one leading marker
  (`R/package-helpers.R:3782-3789`). In metasalmonpy, measured by the B-220 run
  on `85ebbb0` and on `acf243e`: `iri="REVIEW:REVIEW:"` records `"REVIEW:"`,
  against the docstring of `_strip_review_iri()`, which says *"`REVIEW:` never
  survives a decision"*.
- *A row with an empty `iri`, reported as a field the review cannot decide.* In
  metasalmonpy, measured by the B-220 run on `85ebbb0`: once the B-220 defect
  had recorded an accept with an empty `iri`, the next `review_semantics()`
  printed *"Some suggestions target fields this review cannot decide, and are
  not queued"*, naming `column_dictionary.csv · term_iri`, a field the review
  does decide, and *"Edit those in the metadata CSVs directly."* The `keep`
  mask drops such a row together with the rows that have no write-back address,
  and one message lists them all (`review_console.py:577-598`). In R it was
  read and not run, and has the same shape:
  `keep <- writable & iri_field & has_iri` (`R/review-console.R:295`), with
  every dropped row listed under the same message (`:299-313`). A package the
  B-219 or B-220 defect already wrote carries such a row, so it prints this on
  every review.

Which spellings count as the marker is `Q-63`'s. The B-220 run measured the two
strips against each other for it, and that table is Q-63's evidence rather than
these items'.

*Why this severity:* ordinary use reaches none of the four. The first three need
a hand-edited table or a doubled marker typed by hand, and the fourth needs a
package an earlier defect wrote. But three of them record a decision that names
no term, and the fourth misdirects the user on every review of such a package.

**From the B-56 run** (metasalmon pull request 164).

**`B-248`: the per-call costs listed beside #56.** The #56 entry above lists a
cluster of smaller per-call costs beside the per-row retrieval map, and B-56
retired on the map alone. The 2026-08-10 comprehensive review describes them, in
the *Low-value-per-call perf* bullet of its P2 list
(`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md`). This sweep
read each on `e9c377e`, where each is still there:

- `find_terms()` hands `.score_and_rank_terms()` a fresh `.iadopt_vocab()`
  (`R/term_search.R:367`), which reads `inst/extdata/iadopt-terminologies.csv`
  (`:1915`) and calls `httr::parse_url()` once per row (`:1918`);
- `.score_and_rank_terms()` calls `.role_preferences()` (`:2289`), which reads
  `inst/extdata/ontology-preferences.csv` (`:1950`);
- its ontology-preference scoring calls `grepl()` once for each candidate row
  and preference row (`:2374-2395`, the call at `:2383`);
- target discovery in `R/semantic-suggestions.R` calls
  `non_measurement_roles()` for every dictionary row (`:881`), whose helpers are
  each handed the whole dictionary or code table, and finds a code row's parent
  by scanning the whole dictionary for every code row (`:933`).

The first two happen on every `find_terms()` call. The review's sixth cost,
context chunks re-tokenized per target, runs only when an LLM is asked and is
not in #56's list. Nothing was timed: the review called these costs
"individually small, but they multiply by the target count", and no run has
measured them on a real package. metasalmonpy was not measured.

*Why this severity:* the output is right, and the cost is unmeasured. A
measurement on a real package showing that it matters is the evidence for
raising it.

**From the B-216 run** (metasalmonpy pull request 46).

**`B-249` and `B-250`: the recorded-accept marker shares the `source` column
with retrieval.** A recorded hand-picked accept is the value `user` in `source`,
the column that otherwise names the vocabulary a candidate came from, in both
implementations: `.ms_review_hand_picked_source()` and
`.ms_review_is_hand_picked()` (`R/metadata-write.R:289-304`, read on
`e9c377e`), and `_HAND_PICKED_SOURCE` with `_is_hand_picked()`
(`metadata_write.py:291` and `:306` on `f1f7230`). Each
`detect_semantic_term_gaps()` drops those rows (`R/term-request-helpers.R:115`,
and `term_requests.py` since B-216), so a genuine candidate that a caller's own
`search_fn` labels `user` is lost from gap evidence. Measured by this sweep on
`f1f7230`, on a suggestion table with no `decision` column: a slot whose one
candidate is labelled `ols` gives one gap row, and the same slot with the
candidate labelled `user` gives none. The R half was read and not run; R's
`suggest_semantics()` takes a `search_fn` too. The B-216 run found that
metasalmonpy's `find_terms()` answers only for `smn`, `gcdfo`, `ols`, `nvs`,
`zooma`, `bioportal`, `qudt`, `gbif` and `worms`, so its built-in retrieval
cannot produce such a row; R's was not checked.

**Why keying the exclusion on `decision` does not work**, measured by the B-216
run on its branch: a later accept or reject on the same slot turns the recorded
row's `decision` into `not_selected` or `rejected` and leaves the row in the
file. A detector keyed on `source == "user"` and `decision == "accepted"` then
gave two gap rows where it had given one, with the hand-picked IRI back in
`top_non_smn_iri`. What would separate the two is a marker no retrieval source
can take.

*Why this severity:* it needs a custom `search_fn` that names a source `user`,
and what it causes is a gap row that is missing rather than one that is wrong.

**From the B-215 run** (metasalmonpy pull request 47).

**`B-251`: the "six documents" docstring.** The docstring of
`sdp_schema_fields()` in `sdp_schema.py` says the default `"auto"` source
"fetches six documents over HTTP", and that a scan on a fresh process "waited
out a timeout per document" (`:583` on `f1f7230`). Read by the B-215 run and
again by this sweep: `_fetch_remote_sdp_schema()` (`:435`) requests eight, the
six in `SDP_METADATA_SCHEMA_PATHS`, then the profile, then the rules, which is
also the count metasalmon's B-175 run measured for R. And `_fetch_text()` raises
on the first request that fails, which ends the loop, and `load_sdp_schema()`
falls back on any exception (`:474-477`), so a host that never answers costs one
timeout rather than one per document; that part was read and not run. The
comment the B-215 run replaced said six as well.

*Why this severity:* it is a docstring that miscounts, and nothing behaves
wrongly.

**`B-252`: a field a selected schema drops is still written.** The B-215 run
found it by reading both sides and ran neither under such a schema. This sweep
ran the orchestrator's scratch probe for it, with a selected schema that drops
`dataset` `update_frequency` and `column_dictionary` `constraint_iri`, retrieval
stubbed and the network refused. On `f1f7230`, after the port, `create_sdp()`
wrote `update_frequency` as the last of 24 columns of `dataset.csv` and
`constraint_iri` as the last of 16 of `column_dictionary.csv`, and both columns
were still there after `set_sdp_dataset()` and after `apply_sdp_semantics()`. On
`2405df2`, before the port, the same two columns were written at index 14 of 24
and 14 of 16, their static places; that tree was the orchestrator's scratch copy,
whose `metadata.py`, `sdp_schema.py`, `package_io.py` and `metadata_write.py`
match the commit byte for byte. metasalmon's writers align to the selected
schema's declared columns alone, which was read and not run under such a
schema.

*Why this severity:* the output carries a column its schema does not declare,
but only a schema other than the shipped one reaches it.

**Correction, 2026-09-30 (B-252):** the Python observations above were real,
but the source-only conclusion about R was wrong. Executing both sides at R
`3364b975` and Python `e81cacd` shows that inferred `update_frequency` and
`constraint_iri` are preserved in both packages even when the selected schema
omits them. R also re-adds the latter in dictionary validation. The actual
discrepancy is a direct writer given dataset/table/codes input lacking
`update_frequency`, `method_iri` or `vocabulary_iri`: R keeps it absent and
Python adds it. R table inference also omits an unselected `method_iri`, where
Python synthesizes it. [Python pull request 82](https://github.com/salmon-data-mobilization/metasalmonpy/pull/82)
corrects these measured paths without deleting existing caller extras or
changing public reader/validator contracts. Paired runnable probes, complete
headers and the default-byte baseline are retained in that work's tests and
workpad. Its publication is not evidence of landing.

**From the B-141 run** (metasalmon pull request 167).

**`B-253`: two contributor-only Markdown pages that nothing ignores.** The
B-141 run measured that pkgdown 2.2.1's `build_llm_docs()` writes a `.md` page
beside each HTML page it renders, and its workpad reports that a build run
without `scripts/build-pkgdown.R` leaves `docs/AGENTS.md`, `docs/CLAUDE.md`,
`docs/HUB.md` and `docs/PULL_REQUEST_TEMPLATE.md` untracked and not ignored,
each carrying the full text of its source. **Measured by this sweep with
`git check-ignore` on `e9c377e`, half of that was covered already:**
`docs/AGENTS.md` and `docs/CLAUDE.md` are ignored by `docs/.gitignore`, which
has listed both since the initial commit, and `docs/HUB.md` and
`docs/PULL_REQUEST_TEMPLATE.md` are not ignored by anything. The root
`.gitignore` lists only the HTML page of each of the four (`:51-59`). The script
deletes all four, so only a build without it leaves them behind.

*Why this severity:* the text is already public in the repository. The risk is
that two pages B-141 kept off the site reach it, and that needs a build without
the script followed by a commit of untracked files.

**From the B-221 run** (metasalmon pull request 166).

**`B-254` and `B-255`: two candidates carrying one IRI in one slot.** Measured by
the B-221 run on a slot with `smn` at rank 1 and no type evidence and `ols` at
rank 2 typed `owl#Class`: `accept_suggestion(rank = 2)`, an apply, a rebuild
with `include_filled = TRUE`, and a second apply.

```
== main 0ff9bff
exact duplicate        rank = 2 writes owl_class; record accepted rows 1,2; replay on rank 1,2; re-apply writes skos_concept; identical FALSE
duplicate + newline    rank = 2 writes owl_class; record accepted rows 1;   replay on rank 1;   re-apply writes skos_concept; identical FALSE
== B-221's branch 81debc7
exact duplicate        rank = 2 writes owl_class; record accepted rows 1,2; replay on rank 1,2; re-apply writes skos_concept; identical FALSE
duplicate + newline    rank = 2 writes owl_class; record accepted rows 1,2; replay on rank 1,2; re-apply writes skos_concept; identical FALSE
```

The record marks every row of the slot whose IRI equals the decision's as
`accepted`, the rebuilt review seeds an accept on each, and the decision the
rebuilt review keeps is the first, so the second apply writes the first
carrier's type. `create_sdp()` keeps both rows when a search returns one IRI
from two sources, so retrieval reaches this. It predates B-221, which changed
neither outcome. metasalmonpy `main` `2405df2` gave the exact-duplicate line
unchanged, also measured by the B-221 run. That was before metasalmonpy pull
request 48 (B-222), whose workpad says it moved where an `iri=` accept is
recorded and left alone what the record and the replay do with a second
carrier; the case was not re-measured after it.

*Why this severity:* re-applying a rebuilt review is meant to write the same
bytes, and here it writes a different `term_type`, in a case ordinary retrieval
produces. The IRI itself is right.

**From the B-152 run** (metasalmon pull request 168).

**`B-256`: `read_github_csv()`'s messages are unreachable.** Read on
`e9c377e`: `ms_github_get()` (`R/github-helpers.R:606-619`) ends in
`httr2::req_perform(req)` with httr2's default error handling, which raises on
an HTTP error status before `read_github_csv()` reads `resp_status()` (`:229`),
so its 401, 403 and 404 branches (`:230-258`) cannot run; `read_github_csv()` is
the only caller of `ms_github_get()`. The B-152 workpad shows both of its
network tests' tracebacks ending in
`httr2::req_perform(req)` at `:618` with *HTTP 404 Not Found*, never at a
`cli::cli_abort()`. The B-176 workpad on `main` records the same two errors as
*HTTP 404 Not Found from `httr2::req_perform()`*, and the B-3 workpad notes, for
another caller, that under httr2 1.3.0 `req_perform()` "already raises on an
error status before it returns". metasalmonpy was read and not run:
`_perform_request()` in `github_io.py` returns a 4xx response rather than
raising (`:128-150` on `012d04b`), so its `read_github_csv()` reaches its own
messages (`:65-83`).

*Why this severity:* the call still fails, but a user reading a private
repository without a token sees an HTTP status where the package wrote them a
remedy.

**From the B-222 run** (metasalmonpy pull request 48).

**`B-257`: a quoted field's trailing newline.** Measured by the B-222 run on one
CSV whose `iri` field is `"https://example.org/ols/SpawnerCount\n"`, quoted:
readr 2.2.0 under R 4.3.3 returns the value with its newline, and
metasalmonpy's `read_sdp_csv()` returns it without. `PARITY.md` row 23 says
that metasalmonpy's `trim_ws` approximates readr's, names one measured mismatch,
a tab before an opening quote, and says every other probed shape in `READR_ROW`
agrees, and row 23 of `parity-deviations.md` says the same. So this second
mismatch is in neither register. The B-222 run left R's trailing-newline test
without a twin, because its premise does not hold in Python.

*Why this severity:* it takes a quoted field that ends in a newline, which is
rare in a package's metadata. Where one occurs, the two readers return different
values from the same file.

**From the B-211 and B-212 runs** (metasalmon pull request 170, metasalmonpy
pull request 49).

**`B-258` and `B-259`: one metadata row twice.** When `column_dictionary.csv`
carries the `spawner_count` row twice, the console prints one `set_sdp_column()`
call that names each of that row's fields twice. Measured in R by the B-211 run
on its branch at `83e5d2a`: *formal argument "column_description" matched by
multiple actual arguments*. Measured in metasalmonpy by the B-212 run on its
branch at `351fed6`: *SyntaxError: keyword argument repeated:
column_description*. Both renderers group gap rows by file, `table_id`,
`column_name` and `code_value` (`.ms_metadata_render_lines()`,
`_render_metadata_lines()`), so the one row per field of each metadata row that
each run added does not reach it. A duplicated key is already a structural
defect, and the setter refuses an ambiguous address; what the runs found is that
the printed call fails before the setter can say so.

*Why this severity:* the input is already invalid, and what goes wrong is the
message a user gets about it.

**`B-260`: a route closed in both packages and pinned in one.** The one row per
field that B-212 put in `add()` also closed a route its item did not name: a
selected schema that marks `column_dictionary.csv` `unit_iri` required, with that
field blank on a measurement row. Measured by the B-212 run with a scratch
script: on `70fa8fd` the field gave two rows, `required` and `iri`, and the
printed call failed with *SyntaxError: keyword argument repeated: unit_iri*; on
`351fed6`, one row, and the call compiled. It pinned nothing, as its workpad and
`CHANGELOG.md` say. The B-211 run measured the same route in R, three rows and
*formal argument "unit_iri" matched by multiple actual arguments* on `643209c`
and two rows, one per metadata row, with both calls running on `83e5d2a`, and
pinned it: the test at `tests/testthat/test-sdp-field-setters.R:804` on
`e9c377e`.

*Why this severity:* both packages behave correctly. What is missing is the
test that would keep one of them correct.

**From the B-192 run** (metasalmon pull request 169).

**`B-261`: the Python guide.** Read by the B-192 run on metasalmonpy `70fa8fd`,
and again by this sweep on `f1f7230`. `guides/semantic-review.qmd` says a row
added for a code-resolved procedure means "the package stops validating"
(`:463`), but the ledger is read only on the export path: `_read_semantic_review()`
is called from `_export_reviewed()` in `eml.py` (`:3578`), and `package_io.py`,
which holds `validate_salmon_datapackage()`, does not mention it. And the guide
says no reviewer ever selected such a procedure as a slot (`:456-457`), but
`review_console.py` lists `codes.csv` among `WRITABLE_FILES` (`:92`). The B-192
workpad has the R vignette's rewrite and the three places it departs from the
Python wording.

*Why this severity:* a reader who trusts the guide expects a validation failure
that never comes, and looks for the refusal in the wrong call.

**`B-262`: two R texts that B-192 did not reach.** Found by the B-192 run and
read by this sweep on `e9c377e`. Step 9 of
`vignettes/post-review-package-publication.Rmd` says strict validation "should
pass only when the package is actually publication-ready" (`:358`), and step 10
opens by saying strict validation is not the publication gate; the B-192 run
measured step 10 right, with strict validation passing on a package both
`write_eml_from_sdp()` and `publish_sdp_to_knb()` refuse. And
`R/semantic-closure.R` calls a code-resolved procedure one "which no reviewer
ever selected as a slot", in its header comment (`:19`) and in the comment above
`.ms_closure_target_context()` (`:473-474`). That is the gloss the B-192 rewrite
avoided, because in R a reviewer can choose a code value's `term_iri`. The
B-192 run judged the roxygen section *The two canonical sets are not one set* on
the same function (`:869`) accurate already; it calls a code-resolved procedure
a vocabulary term and not a review target, without the gloss.

*Why this severity:* a user-facing vignette contradicts itself about the
publication gate from one step to the next.

**From the B-227 run** (metasalmonpy pull request 50).

**`B-263`: two fallback imports.** `validate_semantics()` in `validation.py`
falls back from `from .dictionary import ...` to
`from metasalmonpy.dictionary import ...` under `except ImportError`, marked
`# pragma: no cover - direct module import compatibility` (`:67-70`). The B-227
run found that only the top-level `from validation import` in
`tests/test_validation.py` had run that branch, and that pull request moved the
test onto the package, so nothing runs it now; `git grep` found no other
top-level import. `scripts/validate_sdp.py` falls back from
`metasalmonpy.dictionary` and `metasalmonpy.metadata` to `dictionary` and
`metadata` under `except Exception`, as a "script fallback when executed
directly" (`:6-11`). Reproduced by this sweep on `012d04b`, from the root of the
export with no `metasalmonpy` importable: `python3 scripts/validate_sdp.py
--help` exits 1 with *ModuleNotFoundError: No module named 'dictionary'*,
because a script run directly has its own directory, `scripts/`, on `sys.path`
rather than the root. With the export's parent directory on `PYTHONPATH`, the
same command prints the usage. Neither fallback says what retires it.

*Why this severity:* one branch is dead, and the other fails only for someone
running the script without the package installed.

**From the B-171 run** (metasalmon pull request 171).

**`B-264`: the Python twin of B-171's test.** Read by the B-171 run on
metasalmonpy `25dc7f3` and again by this sweep on `f1f7230`: `_iri_roles()` in
`semantic_closure.py` (`:492`) falls back to role `method` for a measurement IRI
that has no `dictionary_role` row (`:504-507`), as R's `.ms_closure_iri_roles()`
does, and `tests/test_semantic_closure.py` has no `usedProcedure` component, no
observation structure and no `example.org/methods` IRI. Its one set-difference
test, `test_the_two_canonical_sets_differ_and_the_producer_derives_both`
(`:333`), pins the `smn:Observation` direction and asserts that the other
direction is empty in its fixture. On metasalmon's side, the B-171 run's mutation
of the fallback passed the whole suite on `main` and failed the new test on its
branch.

*Why this severity:* the behaviour is the same and right in both packages, and
in the mirror nothing but its construction holds it.

**`B-265` and `B-266`: the closure's address for a code-resolved procedure.**
Measured in R by the B-171 run on its fixture with the plain
`closure_search_stub()`, which does not know the procedures, so both became
gaps:

```
                              unresolved_iri target_scope target_sdp_file
1 https://example.org/methods/expanded-count         code       codes.csv
2 https://example.org/methods/mark-recapture         code       codes.csv
  target_sdp_field table_id column_name code_value target_row_key
1       method_iri                            <NA>
2       method_iri                            <NA>

placement_rationale[1]:
The package asserts this IRI in method_iri and searching smn/gcdfo for it returned nothing, ...

codes.csv columns: dataset_id, table_id, column_name, code_value, code_label, code_description, vocabulary_iri, term_iri, term_type
```

The warning a user sees says `method_iri = https://example.org/methods/...`.
`.ms_closure_target_context()` (`R/semantic-closure.R:478-524`) gives an IRI
with no review target the scope `code`, the file `codes.csv` and the field
`method_iri`, and leaves the table, column, code value and row key empty,
although the IRI sits in a `codes.csv` row's `term_iri` whose table, column and
code value are all known. The only SDP metadata schema with a `method_iri`
column is `tables.csv`'s. metasalmonpy was read and not run: `_target_context()`
in `semantic_closure.py` makes the same choice (`:607-613` on `f1f7230`).

*Why this severity:* the gap and its IRI are right, and the address a term
request would cite is wrong. It is reached whenever a code value's `term_iri` is
a procedure that smn and gcdfo lack.

**`B-267`: the benchmark test outside the setting CI uses.** Measured by the
B-171 run. On a `git archive` export of `main` `d4ffe91`, three
`test-theme-a-benchmark.R` tests error (`:916`, `:1103`, `:1379`), each at
`theme_a_git_value(c("rev-parse", "HEAD"))`, because an export is not a git
checkout. Under a runner started from a script file, twelve of the file's tests
fail identically on both trees that run compared, because
`scripts/theme-a-benchmark.R` locates itself from the path of the script R is
running (`:18-41`, read on `e9c377e`). The file passes on its own under
`Rscript -e`, with 18 tests, none failing and 4 skipped, and that is how CI runs
it, inside a checkout. Neither file has changed since `d4ffe91`.

*Why this severity:* CI is unaffected. The cost is a false failure for a
contributor who runs the suite another way.

**From the B-200 run** (metasalmon pull request 173).

**`B-268`: the sibling checkout in the tarball.** The B-200 workpad records that
R-CMD-check on that pull request reported two NOTEs, on hidden files and
directories and on non-portable file paths, and that every file they list is
under `.metasalmonpy-sibling`, listed as `metasalmon/.metasalmonpy-sibling/...`.
Read by this sweep on `e9c377e`: `.github/workflows/R-CMD-check.yaml` checks
metasalmonpy out to `.metasalmonpy-sibling` inside the workspace (`:60-65`) and
points `METASALMONPY_PATH` at it (`:43`), and neither `.Rbuildignore` nor
`.gitignore` names it, so `R CMD build` packs it into the tarball the check step
checks.

*Why this severity:* unlike a stray local file, which is B-168's case, it is on
every CI run of every pull request, so any genuine NOTE arrives beside two that
readers have learned to pass over.

**From the B-233 run** (metasalmon pull request 162).

**`B-269` and `B-270`: four columns checked as CURIEs.** Read on `e9c377e`:
`R/sssom.R` lists `predicate_type`, `subject_category`, `object_category` and
`similarity_measure` in `.ms_sssom_reference_columns` (`:498-521`), and every
value in those columns goes through `.ms_sssom_validate_reference()` (`:555`),
which refuses a value containing white space and a value that is neither an
unambiguous URI nor a CURIE with a declared prefix (`:416-438`). The SSSOM
LinkML schema on the default branch of the specification's repository, fetched
by this sweep on 2026-09-25, types `predicate_type` as `entity_type_enum`, whose
values are phrases such as `owl annotation property`, and the other three as
`string`, and types every other column in that list `EntityReference` or
`NonRelativeURI`. The B-233 run reproduced the refusal in R on its branch: a
`predicate_type` of `owl annotation property` fails with *"SSSOM predicate_type
in row 1 must be an absolute URI or compact CURIE."* This sweep reproduced it in
metasalmonpy on `012d04b`, with `read_sssom_mapping_set(validate=True)` on a
mapping set that otherwise reads cleanly: `owl annotation property` in
`predicate_type`, `fishing gear` in `subject_category`, `sampling method` in
`object_category` and `Levenshtein` in `similarity_measure` are each refused
with that message for their column, and a control, `https://example.org/tool` in
`mapping_tool_id`, is accepted. `_REFERENCE_COLUMNS` (`sssom.py:198-222`) is R's
list.

*Why this severity:* it refuses valid input, but only in four optional columns,
and a mapping set that leaves them out is unaffected.

**`B-271` and `B-272`: the manifest's specification link.** Both writers put
`https://mapping-commons.github.io/sssom/1.1/` in the manifest's
`provenance.specification` (`R/sssom.R:950` on `e9c377e`, `sssom.py:1046` on
`f1f7230`), and `knowledge/plans/2026-09-14-iop-triple-explainer.md:500` cites
it. Fetched by this sweep on 2026-09-25, that URL answers 404, and so does
`https://mapping-commons.github.io/sssom/1.1.0/`, while
`https://mapping-commons.github.io/sssom/`,
`https://mapping-commons.github.io/sssom/1.0/` and
`https://mapping-commons.github.io/sssom/dev/spec-intro/` answer 200, which is
what the B-233 run found too. The string is part of each manifest's canonical
bytes, and metasalmonpy carries an R-written copy in
`tests/data/sssom/r-sdp/metadata/semantic/mapping-sets.json`, whose checksum
`tests/data/sssom/checksums.json` records.

*Why this severity:* every SSSOM manifest either package writes, including any
deposited with a package, cites a page that does not exist. The mappings
themselves are unaffected.

**From the B-151 and B-242 runs** (metasalmon pull request 153, metasalmonpy pull
request 42).

**`B-273`: the Python floor.** Measured by the B-151 run on metasalmonpy `main`
`3f8349a` under Python 3.9.23: 8 failed, 814 passed and 142 skipped. The
failures call `Path.write_text(newline=)`, which Python added in 3.10, in
`tests/test_sdp_csv_reader.py` and `tests/test_missing_value_contract.py`. Read
by this sweep on `f1f7230`: `pyproject.toml` still says
`requires-python = ">=3.9"` (`:10`), both call sites are still there
(`tests/test_sdp_csv_reader.py:49` and `tests/test_missing_value_contract.py:185`),
and every Python the workflows set up is 3.11 (`parity.yml` and `docs.yml`),
where the B-151 workpad says 3.12. The cause, reproduced by this sweep: under
Python 3.9.23, `Path.write_text("a", encoding="utf-8", newline="")` raises
*TypeError: write_text() got an unexpected keyword argument 'newline'*, and
under 3.10 it writes. The B-242 run did not re-measure it, because every run it
made used 3.11.

*Why this severity:* the package's own code passed the rest of the suite on 3.9.
What fails is the tests, and nothing checks the declared floor.

**`B-276` and `B-277`: a codes row with no code value.** The schema allows a
`codes.csv` row whose `code_value` is empty and whose `vocabulary_iri` is set.
The B-151 run found, as its found item 3, that such a row's slot has no address:
every call printed for it refuses and none decides another slot, in both
implementations, before B-151 and after it. The B-242 run re-measured it in
metasalmonpy at `ff2d557`: the vocabulary row's six printed calls refuse, and
none decides another slot. The B-151 workpad says closing it needs a signature
change or a ruling that such a row gets no semantic target, because the schema
defines `term_iri` as "the specific term that code_value represents". The two
implementations also key such a row's `target_row_key` differently, `NA` in R
and `nan` in metasalmonpy (the B-151 workpad's found item 4, re-measured by the
B-242 run), which is a separate difference and not these items'.

*Why this severity:* a row the schema allows cannot be decided through the
console, but nothing is decided wrongly.

**From the B-55 and B-241 runs** (metasalmon pull request 154, metasalmonpy pull
request 43).

**`B-274`: `code_label`.** Found by the B-55 run on pandas 3.0.5 (its workpad,
found item 3). `apply_salmon_dictionary()`'s codes block calls
`rename_categories` on a `Series` rather than on its `.cat` accessor, and the
`AttributeError` falls into the `except Exception` branch marked
`pragma: no cover - defensive`, which turns the column into strings, so every
codes application takes that branch. The `column_role == "categorical"` block
after it rebuilds the categories from the code values, so once the labels are
applied that block would blank every labelled value. And
`test_apply_salmon_dictionary_with_codes` asserts that the categories are the
code values (`tests/test_dictionary.py:62` on `f1f7230`). The B-241 run found a
second symptom: a Categorical of integers `[1, 2, 3]`, with integer code values
`[1, 2]` and `column_role` `categorical`, came back `[nan, nan, nan]`, the
listed values blanked too, with a warning naming only `3`. Re-measured by this
sweep on `f1f7230`: code values `N` and `W` with labels `Net` and `Weir` give a
categorical whose categories are `N` and `W`, with no warning, so the labels are
still never applied. The integer case was not re-measured in the B-241 run's
shape. With `value_type` `string`, the same input comes back all missing, with a
warning naming all three values, because the column becomes text before the
codes are matched.

*Why this severity:* every coded column loses its labels without a word. The
case that also loses listed values needs integer code values, which a code
table read from a package does not have, because `read_sdp_csv()` reads text;
that last point was read, not run.

**`B-275`: the coercion warning.** The B-241 run's found item 3: metasalmonpy's
non-strict coercion warning names neither the column nor the values, where R's
names both. Re-measured by this sweep on `f1f7230`, with `"1"` and `"x"` in a
column typed `integer` under `strict=False`: *Coercion to integer failed;
keeping as string*, from `dictionary.py:822`. R's, read on `e9c377e`: *Failed to
coerce column ... to ..., keeping as character*, with an `i` bullet that counts
and names the values that cannot be read (`R/dictionary-helpers.R:1704-1707`).
The column has been named since the initial commit, and the values since
B-55's `03a9e22`.

*Why this severity:* the column is kept, as text, and the user is warned; only
the warning cannot say where.

Every paragraph in this section records what was observed, where and by whom,
on 2026-09-25. The conditions in force are in the item files under
`queue/items/`, and where the two differ, the item file is right.

## B-338: a hand-back shown in chat has no claim record (filed 2026-09-25)

**`B-338` `hub done` has no hand-back for a shared repository.** `HUB.md` step 7
says that in a member repository somebody other than Brett has contributed to,
"the branch is never pushed at all and the hand-back is a diff plus a pull
request draft shown in chat". The same paragraph then says to pass `hub done`
the branch you pushed. The client requires one: `scripts/hub` exits with "done
needs --branch, naming the branch you pushed" when `--branch` is missing, and
refuses any name other than `agent/<queue-id>/<token>`. So in the shared case
there is no honest way to record the hand-back. Passing the expected name
records a remote branch that does not exist, and skipping `hub done` leaves an
ordinary claim to expire. Read, not run.

Found by the Codex review of pull request 184 on `8745c0d`. That pull request
rewords the `review` state, on Brett's 2026-09-25 ruling, as "Handed back —
pushed where the grant covers a push, shown in chat where it does not". The
reword describes the chat case honestly, and this item gives the client a way
to record it. Until then, step 7 tells the agent to keep the claim alive with
heartbeats while Brett answers in chat.

### The 2026-09-25 metasalmonpy concat crash (B-370)

**`B-370`: `create_sdp()` with its defaults raises at `pd.concat`.** Found by the
B-243 worker and recorded in `.hub/workpads/B-243.md` on metasalmonpy `main`,
*Found* item 1. Re-measured by the orchestrator on metasalmonpy `main`
`0235487` (Python 3.11.15, pandas 3.0.6, both dependency legs), with the
worker's probe: every `term_search._search_*` source patched to answer one
candidate before any call is built, the network refused at the socket, and a
two-column frame (`spawner_count`, `fork_length_mm`) passed to `create_sdp()`
with its defaults:

```
create_sdp raised ValueError: Can only compare identically-labeled (both index and columns) DataFrame objects; source calls before it: 52
  at concat.py:662 _get_result: return out.__finalize__(
  at generic.py:6170 __finalize__: have_same_attrs = all(obj.attrs == attrs for obj in objs[1:])
```

The path: `find_terms()` sets `ranked.attrs["diagnostics"]` to a DataFrame
(`term_search.py:1474`). The retrieval loop's copy, filter, sort and `head()`
carry `attrs` along, so every candidate frame reaches
`pd.concat(suggestion_rows, ignore_index=True)` (`semantics.py:1078`) with one.
When every input has non-empty `attrs`, pandas compares them with
`obj.attrs == attrs`, and a DataFrame there has no single truth value. The
worker's first measurement, on `ba1b54a` with one source, raised *The truth
value of a DataFrame is ambiguous* from the same line; the message differs with
the diagnostics frames' shapes, and the comparison is the same.
`infer_dictionary(seed_semantics=True)` also calls `suggest_semantics()`
without a `search_fn`, and was not run.

The suite does not see it, because no test's search stub sets `attrs`. It is
why B-243's outage test answers with no candidates where metasalmon's twin
answers with one; the workpad records that guard and its retirement.
metasalmonpy declares `pandas>=1.5`; only 3.0.6 was measured. R has no
counterpart of pandas' `attrs` comparison and was not measured.

*Why this severity:* `create_sdp()` with its defaults is the documented one-shot
path, and it raises whenever two or more columns get candidates, which a live
search gives routinely.

Every paragraph in this section records what was observed, where and by whom,
on 2026-09-25. The condition in force is in `queue/items/B-370.yaml`, and where
the two differ, the item file is right.

### The 2026-09-25 specification rulings

**What Brett ruled on 2026-09-25, and the evidence for the items that implement
it.** On the decisions page's item "Fourteen small specification calls" he wrote
*"for decision 13 I accept your recommendations"*. Twelve of the fourteen calls
carried a recommendation; the two on `B-185` and `B-193` carried none and stay
open. This section is what the `evidence:` pointers of `B-340` to `B-355`
resolve to, and it records why `B-223`, `B-276` and `B-277` changed. **State,
severity and each item's condition live in `queue/items/` and are not restated
here**: this section holds the measurements, meaning what was observed, on which
tree and by whom, and for each new item the reason its severity was proposed,
given without the value.

**Where a number comes from is part of the number.** Everything below that is
not cited to another run was measured or read by this filing on 2026-09-25:
metasalmon `main` at `95ce664` and `41146fc`, whose `R/` trees are identical,
under R 4.3.3 with yaml 2.3.12, loaded with `pkgload::load_all()` in a session
whose `LC_CTYPE` is `C`; and metasalmonpy `main` at `ba1b54a`, from a
`git archive` export imported from a directory named `metasalmonpy`, under
Python 3.11.15 with pandas 3.0.5 and PyYAML 6.0.1. lxml is not installed there,
so no Python EML schema check was run. The scripts were scratch files and are
not committed. A statement marked *read, not run* was read on those commits.

**Call (a), the chat requests: no new item.** The call recommended a question
item with one difference per line and no change until each is ruled. `Q-54`,
filed by the 2026-09-23 sweep from `B-3`'s hand-back, is that item: its
condition lists the five differences one per clause and retires only when each
is ruled. Filing a second would have given one question two homes, so the
`Q54` entry in `questions.md` now lists the differences one per line and
records the acceptance.

**`B-223`, `B-340` and `B-341`: an `!expr` tag in the EML sidecar (calls (b)
and (e)).** Measured, with a sidecar whose `semantic_vocabulary` path is
`!expr "x/evil.csv"` and whose `semantic_review` path is an untagged
`other/review.csv`:

- R's `.ms_closure_mapping_paths()` (`R/semantic-closure.R:679`, the read at
  `:689`) returns `x/evil.csv` as the vocabulary path and honours the untagged
  review path; with `!foo` in place of `!expr` it returns the same text.
- metasalmonpy's `_mapping_paths()` (`semantic_closure.py:851`, `yaml.safe_load()`
  at `:864` inside `except Exception: return defaults`) returns both default
  paths, discarding the untagged declaration as well, and so does it with
  `!foo`. `_read_mapping_yaml()` (`eml.py:3704`) refuses the same file:
  *EML mapping sidecar … is not valid YAML: could not determine a constructor
  for the tag '!expr'*.

So on the closure path neither package refuses, and "refuse on every path"
moves both, although the recommendation named only metasalmonpy. The EML and
KNB reads were measured by the `B-142` run, under `B-223` in *The 2026-09-23
queue sweep* above, and were read, not run, here: R reads the sidecar in
`write_eml_from_sdp()` (`R/eml-export.R:2931`), `.ms_knb_sdp_artifact_paths()`
(`R/knb-publication.R:298`) and `.ms_knb_build_plan()` (`:1577`), and
metasalmonpy once per path through `_read_mapping_yaml()` (`eml.py:3841`,
`knb_publication.py:1745`).

**Why `B-223` was updated, rather than replaced or retired.** Q-62's record said
recording its ruling updates, replaces or retires B-223. B-223 was written for
the direction both calls ruled, R moving to refusal on the EML and KNB reads, so
its work is unchanged and it keeps its id and its history. What changed is its
hedge, that the direction was Q-62's to rule, which is now a stated ruling, and
its scoping of the closure reader, which is now a pointer to `B-340` and
`B-341`. The closure reader went to its own pair rather than back into B-223
because it is a different reader in a different file, and its metasalmonpy half
is a change where B-223's is none.

*Read, not run, and not filed:* both closure readers also fall back silently to
the default paths when the sidecar does not parse at all, or parses to something
other than a mapping (R's `tryCatch(..., error = function(e) NULL)` and
`!is.list()`, metasalmonpy's `except Exception` and `isinstance(..., dict)`).
Neither call asked about that case.

*Why this severity (`B-340`, `B-341`):* a tag in a sidecar is rare and typed by
hand, and nothing runs. But R writes the closure to a path taken from a tag's
text, and metasalmonpy writes it to the default paths while the sidecar declares
others, and neither says so.

**B-429 — an undefined-handle follow-up to the merged Python closure fix.**
Measured 2026-10-02 UTC on metasalmonpy main `feb724a`: for
`path: !e!foo value`, PyYAML 6.0.3 raises a `ParserError` with context
`while parsing a node` and a native undefined-tag-handle problem before it
yields the tagged node event. `_first_unsupported_sidecar_tag()` catches that
error and returns `None`, leaving the default-path fallback in place. The
ordinary malformed `broken: [` case has a different native problem; known
`!!str`, bare `!`, and quoted tag text are controls. The actual Claude review
of R PR258 at `cada9b6` found the mismatch after Python PR93 had merged:
[finding and reproduction](https://github.com/salmon-data-mobilization/metasalmon/pull/258#discussion_r4161721899).
R already refuses the undefined handle. This is an owed completion of Q-62's
existing refusal ruling, recorded as a new item for a post-merge finding;
neither a new numbered deviation nor a change to the unrelated malformed
fallback is justified. The queue item owns its retirement condition.

**`B-342` to `B-345`: the `REVIEW:` marker (call (f)).** The detectors, read on
both trees:

- **R:** `.ms_is_review_iri()` and `.ms_strip_review_iri()`
  (`R/package-helpers.R:3779`, `:3787`) and three more copies of
  `^\s*REVIEW\s*:` ignoring case (`R/package-helpers.R:1357`, `:1629`,
  `R/dictionary-helpers.R:1468`); `^REVIEW:` ignoring case
  (`R/package-helpers.R:1754`, `R/sdp-extension-helpers.R:37`,
  `R/sdp-methods.R:272`) and `^REVIEW:\s*` (`R/semantic-bundle-validators.R:696`);
  and the output guards' literal `REVIEW:` (`R/eml-export.R:2797`,
  `R/knb-publication.R:834`).
- **metasalmonpy:** `^\s*REVIEW\s*:` ignoring case (`dictionary.py:719`,
  `package_io.py:2568`); `.upper().startswith("REVIEW:")` (`review_console.py:160`
  and `:166`, `package_io.py:317` and `:2655`); `_REVIEW_RE`, `^REVIEW:` ignoring
  case (`sdp_methods.py:85`); and the output guards' literal `REVIEW:`
  (`eml.py:3472`, `knb_publication.py:1043`).

Q-63's own list, measured on 2026-09-24, named fewer sites. The difference is
sites that list did not name, not sites that moved.

Measured, the two strip helpers against the ruled definition. "Marker" is the
package's `is` helper; the strip is what is left.

| value | R: marker, strip | metasalmonpy: marker, strip | metasalmonpy `_REVIEW_IRI_RE` | ruled definition |
|---|---|---|---|---|
| `REVIEW:x` | yes, `x` | yes, `x` | yes | marker, `x` |
| `review:x` | yes, `x` | yes, `x` | yes | marker, `x` |
| ` REVIEW :x` | yes, `x` | **no** | yes | marker, `x` |
| `REVIEW:` U+00A0 `x` | yes, U+00A0 `x` | yes, `x` | yes | marker, U+00A0 `x` |
| `REV` U+0131 `EW:x` | no | **yes**, `x` | yes | not a marker |
| tab `REVIEW:` tab `x` | yes, `x` | yes, `x` | yes | marker, `x` |
| `REVIEW` newline `:x` | **yes**, `x` | no | **yes** | not a marker |
| U+00A0 `REVIEW:x` | no | no | **yes** | not a marker |

Measured, strict validation. `validate_salmon_datapackage(require_iris = TRUE)`
over a package whose measurement column's `term_iri` was replaced; the R package
came from `make_eml_test_sdp()` (`tests/testthat/helper-eml.R`) and the Python
one from `_build_example()` (`tests/test_validation_hardening.py`):

| `term_iri` | R | metasalmonpy |
|---|---|---|
| `https://w3id.org/smn/ObservedRateOrAbundance` | passes | passes |
| `REVIEW: https://…` | refused as a marker | refused as a marker |
| `REV` U+0131 `EW:https://…` | **passes** | refused as a marker |
| U+00A0 then `https://…` | **passes** | **passes** |
| `REVIEW:` U+00A0 `https://…` | refused as a marker | refused as a marker |
| `REVIEW :https://…` | refused as a marker | refused as a marker |
| `foo bar` | **passes** | **passes** |

So strict validation refuses no value in these fields for its shape, in either
package. The only IRI shape it checks is that of a method or protocol placement
(`.ms_collect_placement_iri_issues()` in R, `package_io.py:2641-2657` in
metasalmonpy), and the vendored `column_dictionary.schema.json` types all six
semantic IRI fields as plain strings. The ruling's reason includes that *"a
missed marker reaches strict validation as a malformed IRI"*; without a shape
check it does not, and metasalmonpy's dotless-i spelling, refused today as a
marker, would pass once the narrowing lands. That is why `B-342` and `B-343`
were filed, and why the marker items' conditions name them. The shape exists in
each package already: `.ms_absolute_iri_shape()` (`R/iri-predicates.R`), and the
same pattern over `R_SPACE_CLASS` in metasalmonpy (`sdp_methods.py:79`,
`eml.py:100`).

The per-spelling lists that `B-219` and `B-220` added to the
`accept_suggestion()` tests (`marker_only_iris` in
`tests/testthat/test-review-console.R`, `MARKER_ONLY_IRIS` in
`tests/test_review_console.py`) say in their comments that they follow the strip
until Q-63 is ruled. Under the ruled definition, "a form feed after the colon"
leaves both lists and "a dotless i" leaves metasalmonpy's, so
`accept_suggestion()` then records such an IRI rather than refusing it, and it is
strict validation that refuses it.

*Why these severities:* `B-342` and `B-343`, because strict validation is the
publication gate and it passes text that is not an IRI in an IRI field. `B-344`
and `B-345`, because a spelling a detector misses is most often hand-typed, and
today each package disagrees with itself about some spellings.

**IRI-shape halves landed — 2026-10-01, B-342/B-343.** metasalmon PR **#257**
merged as `c09a76bc7a0469d0d69025f940b7a3c4e86cdd00`; metasalmonpy PR **#92**
merged as `feb724a2809a808c32ffad1ba0e5844b389c6012`. The existing Q63 shape
checks are implemented in both packages, including the supported semicolon
constraint lists. Valid review findings were reproduced, fixed and resolved;
current required CI and last requested Codex reviews completed. Actual Claude
execution on the R PR completed with only nits. No new parity row was added.

**`B-276`, `B-277`, `B-346` and `B-347`: a `codes.csv` row with no code value
(calls (g) and (j)).**

- *`apply_salmon_dictionary()`.* Measured with a character column `species`
  (`Coho`, `Chinook`, `Coho`) whose only `codes.csv` row gives a
  `vocabulary_iri` and no code value, under `strict = FALSE`: R returns the
  column as a factor whose values are all `NA`, with the warning *Column species
  has 2 values not in its code list; they become `NA`*; metasalmonpy returns
  every value missing, with *Column 'species' has 2 values not in its code list;
  they become missing: 'Coho' and 'Chinook'*.
- *No item carried it before.* Searched before this filing: the item files
  mentioning `apply_salmon_dictionary` were `B-55`, `B-241`, `B-274` and
  `B-275` (the positive control, `B-274`, was found), and none concerns a
  vocabulary-backed column; none mentioned `vocabulary_iri`, and the ten that
  mention a vocabulary at all are about something else. So `B-346` and `B-347`
  were filed.
- *The tests the ruling changes.* R's "a measurement column whose codes.csv row
  names a vocabulary round-trips from create_sdp() to disk" expects the slot
  `codes.csv|demo-1/spawners/spawner_count/NA|term_iri`, and metasalmonpy's twin
  counts one `codes.csv` slot for the same row, not naming it because the two
  spell the key differently.
- *Call (j), folded into `B-277`.* Measured through metasalmonpy's
  `create_sdp()`, with a fixture shaped like the B-242 run's (`spawner_count`
  with one vocabulary-backed `codes.csv` row and one coded value, `-9`) and a
  search stub. On `ba1b54a` the
  vocabulary row is keyed `…/spawner_count/nan` when its code value is `pd.NA`,
  `NaN` or `None`, and `…/spawner_count/` when it is empty text, beside
  `…/spawner_count/-9`. With the codes loop in `suggest_semantics()` made to skip
  a row whose code value `_is_missing()` reads as missing, a probe-only change
  that was not committed, all four give only the `-9` key and slot. The one
  `…/nan` key left is a code whose value is the text `nan`, which is that
  value's own spelling, and R's `paste()` keys it the same way (read, not run).
  So once such a row has no target no key for it is formed in either package,
  and (j) became one more assertion in `B-277` rather than an item of its own.

*Why this severity (`B-346`, `B-347`):* the row is one the schema allows, and it
turns every value of its column into a missing value. Since `B-55` and `B-241`
the user is told, but the output is still empty.

*Landed receipt, 2026-10-01:* `B-346` landed in metasalmon
[pull request 256](https://github.com/salmon-data-mobilization/metasalmon/pull/256)
as `678026f`; `B-347` landed in metasalmonpy
[pull request 89](https://github.com/salmon-data-mobilization/metasalmonpy/pull/89)
as `aa929c9`. A same-table, same-column vocabulary row now skips the codes
warning and label/factor step in both packages, including an omitted optional
`code_value` column. Declared type coercion and ordinary code-list checks remain.
The semantic-target work in `B-276` and `B-277` is a separate part of the ruling.

**`B-348`: float years (call (h)).** Measured: `pandas.read_csv()` on
`BY,n / 2001,1 / ,2 / 2003,3` gives `BY` as `float64`, which
`_values_look_yearish()` reads as not year-shaped and `infer_column_role()`
types `attribute`. R's `infer_column_role("BY", c(2001, NA, 2003))` gives
`temporal`. The B-53 and B-240 runs measured the same on earlier trees: see the
`#53` entry above, and `.hub/workpads/B-240.md` on metasalmonpy's `main`, its
*Found, belonging elsewhere* item 1. `_character_values()`
is also read by `_values_look_numericish()`, which returns before it for any
numeric dtype (read, not run).

*Why this severity:* pandas reads any integer column with a blank cell as
`float64`, so a year column with a missing value is typed differently by the two
packages on each one's documented path.

**Landed — 2026-10-01, B-348.** metasalmonpy PR **#86** merged as
`0021ade7c7d95d8af57297252fe72457af6f6e79`. `_values_look_yearish()` now
renders a non-missing whole-number float as its integer spelling for this
predicate only; the CSV-with-blank-cell regression was shown RED before the
fix, and fractional/text controls still reject year shape. Current-head CI
passed both dependency suites, bare pytest and R parity. R already supplies
this behavior and does not change. This is the port of Brett's ruling, with
no new numbered deviation; its workpad is in metasalmonpy.

**`B-349`: date columns (call (i)).** Measured, with three ISO dates:

| column | R role, value type | metasalmonpy role, value type |
|---|---|---|
| `SURVEY_WAVE`, dates as `Date` / `datetime.date` | `temporal`, `date` | `categorical`, `date` |
| `SURVEY_WAVE`, the same dates as text | `categorical`, `string` | `categorical`, `string` |
| `SURVEY_WAVE`, `POSIXct` / `datetime64` | `temporal`, `datetime` | `temporal`, `datetime` |
| `START_DTT`, the dates as text | `temporal` | `temporal`, `string` |

metasalmonpy types a low-cardinality date column `categorical` on `ba1b54a`;
the B-188 run, on its branch (metasalmonpy pull request 44,
`.hub/workpads/B-188.md` there, *Found, not absorbed* item 2), measured
`attribute` once its seeder stops listing such a column, and measured the
bundled sample's `START_DTT` and `END_DTT` as `value_type` `string` in
metasalmonpy where readr gives R a `Date` typed `temporal` and `date`. The call
named both differences, the role and the value type, so `B-349` carries both.

*Read, and not filed:* on R's in-memory path a character vector of ISO dates is
typed `categorical`, or `temporal` when its name has a time word, as the second
row shows. Once `B-349` lands, metasalmonpy types that text `temporal` whatever
its name, so the two differ there. That is the shape of the code-row seeder
difference Brett ruled on 2026-09-25 for metasalmonpy pull request 44, where R
moves. This ruling moves metasalmonpy only, so no R item was filed.

*Why this severity:* on the documented Python path, `pandas.read_csv()` then
`create_sdp()`, every date column arrives as text, so every one without a time
word is typed differently from R, and every one gets `value_type` `string`.

*Landed 2026-10-01:* metasalmonpy pull request #90, merge `7ad6139`, shares the
readr date-text guess between role and value-type inference while retaining
the seeder wrapper. Focused, minimum-supported, core, extras and current-head
CI checks passed. The completed review's in-memory asymmetry finding was
answered with the explicit ruling and the anticipated input boundary above;
no R change or numbered register row was introduced. Merged under Brett's
delegated routine-merge authorization; its workpad lives in metasalmonpy.

**`B-350` and `B-351`: canonical SSSOM/TSV (call (k)).** The specification's
*Canonical SSSOM/TSV format* section, read from `src/docs/spec-formats-tsv.md` in
`mapping-commons/sssom` on `master` and present with the same rules on the
published `1.0` page, says writers SHOULD write it and readers MUST NOT reject a
file that does not follow it. Measured, `.ms_sssom_canonical_bytes()` over
`sssom_test_text()` from `tests/testthat/test-sssom.R`:

```
# sssom_version: "1.1"
# mapping_set_id: "https://example.org/mappings/psc-to-gcdfo"
…
# curie_map:
#   gcdfo: "https://w3id.org/gcdfo/salmon#"
#   psc: "https://w3id.org/psc/vocab/concept/"
#   semapv: "https://w3id.org/semapv/vocab/"
#   skos: "http://www.w3.org/2004/02/skos/core#"
#   sssom: "https://w3id.org/sssom/"
```

That is a space after each `#`, every scalar double-quoted, `curie_map` last,
and three built-in prefixes kept, one of them (`sssom`) unused, which is the
B-233 run's finding (`.hub/workpads/B-233.md`, *Found, and not this item's*,
item 3). metasalmonpy's
byte-parity fixtures, `tests/data/sssom/canonical/` and `r-sdp/`, were
generated by R's writer, so its half regenerates them from R's new writer after
`B-350`, and it needs `B-234` because its reader still refuses an undeclared
built-in prefix. `B-271` and `B-272` also change what the manifest records, so
landing all four in one minor version moves the manifest hashes once. The
`!expr` tests of `B-352` and `B-353` patch the writer's quoted title line, so
whichever lands second adjusts that line.

*Why this severity:* the specification says SHOULD, the mappings are unaffected,
and the change moves every manifest hash, which is why it waits for a minor
version.

**`B-352` and `B-353`: a tag in SSSOM metadata (call (l)).** Measured,
`read_sssom_mapping_set()` on a mapping set whose metadata carries
`mapping_set_title:` followed by each value:

| value | R returns | metasalmonpy returns |
|---|---|---|
| `!expr file.create('x')` | `file.create('x')` | `"!expr file.create('x')"` |
| `!foo X` | `X` | `'!foo X'` |
| `!!str X` | `X` | `'!!str X'` |
| `"!expr X"` | `!expr X` | `'!expr X'` |

Neither evaluates anything; the last row is quoted text, not a tag, and both
read it as text. The two tests that pin the present behaviour are named in the
items.

*Why this severity:* the profile has no use for a tag, and nothing runs, but
each reader returns a different value for the same line.

**Both halves landed — 2026-10-01, B-352/B-353.** metasalmon PR **#255**
merged as `13460ed0484b10082b89c4dec33820d70386ddac`; metasalmonpy PR **#88**
merged as `7a2305bdc86ac53271f310c9845f16f922dae8b5`. Tagged metadata is refused
without evaluation; quoted bang text remains text. Public RED controls and
frozen-source verification precede both merges; current required CI and the
last requested Codex reviews completed, with verified Claude nits-only
execution on the R PR. This is the existing Q62 ruling, with no new parity row.

**`B-354` and `B-355`: an instant in EML coverage (call (m)).** The B-162 run
measured it in R (`.hub/workpads/B-162.md` on `main`, on `372ef07` under R
4.3.3): for a package whose `temporal_start` is `2024-01-01T00:00:00Z`,
`write_eml_from_sdp()` aborts with *Element 'calendarDate': '…' is not a valid
value of the union type '…yearDate'*. Read, not run: `.ms_eml_add_coverage()`
(`R/eml-export.R:1671` and `:1673`) and metasalmonpy's `_add_coverage()`
(`eml.py:2253` and `:2255`) both put the whole value in `calendarDate`, and
metasalmonpy runs the same EML 2.2.0 schema set through `_xsd_validate()`
(`eml.py:3530`). The schema's `SingleDateTimeType`, read in metasalmonpy's
vendored `data/xsd/eml-2.2.0/eml-coverage.xsd`, is a `calendarDate` of type
`res:yearDate` followed by an optional `time` of type `xs:time`, so the ruled
instant `YYYY-MM-DDThh:mm:ssZ` splits into a valid pair. An instant with an
unpadded year is not the ruled form and stays `B-161`'s.

*Why this severity:* the profile admits an instant, and R's own writer produces
one from a typed `POSIXct`, so a valid package cannot be published as EML.

**Both halves landed — 2026-10-01, B-354/B-355.** metasalmon PR **#253**
merged as `05f0bf18d8753b2a7d1d27881f2f12f971f89ed3`; metasalmonpy PR
**#87** merged as `6d0a45e6e3421e2a537a2ee0225b1bcb46ba05b9`. Both public
writers now split the one persisted whole-second UTC profile instant into
`calendarDate` and `time`, preserving the exact text on rejoin. Public EML
schema regressions were shown RED first, then pass for instant/instant and
both mixed date/instant directions; off-profile controls remain intact.
Both merge heads passed every applicable required CI gate and completed
Codex review; R's actual Claude review finished with only nits. These are
ports of Brett's existing ruling, with no numbered parity deviation.

**Call (n): no item.** The S13 card now records the two argument changes as
changes the Fraser Recruits recipe makes, and points at
`write_sdp_semantic_closure()`.

Every paragraph in this section records what was observed, where and by whom,
on 2026-09-25. The conditions in force are in the item files under
`queue/items/`, and where the two differ, the item file is right.

### The second 2026-09-25 queue sweep

**What the day's later runs found and did not absorb, filed as `B-371` to
`B-379` and `B-387` to `B-405`.** Each entry is headed by its queue ids. **State,
severity and each item's condition live in `queue/items/` and are not restated
here**: this section is what those items' `evidence:` pointers resolve to. It
holds the measurements, meaning what was observed, on which tree and by whom,
and for each item the reason its severity was proposed, given without the value.

**Where a number comes from is part of the number.** Each measurement is cited
to the run that took it and the tree it ran on, and every workpad cited is on its
repository's `main` unless a pull request or a branch is named. This sweep's own
runs used Python 3.11.15 with pandas 3.0.5, requests 2.33.1 and PyYAML 6.0.1,
against a `git archive` export of metasalmonpy `main` at `056fccc`, its tip when
this was written, imported from a directory named `metasalmonpy`. Every socket
was refused and every request the code would make was patched before the call
was built, so nothing reached a live service. It ran no R. Every statement below
about R code that is not cited to a run was read on metasalmon `main` at
`0dc447c`, and says so. The other repositories were read on their `main`:
smn-data-pkg at `f86d9b4`, salmon-knowledge-commons at `40d2df6`,
salmon-domain-ontology at `0e42037` and dfo-salmon-ontology at `26d7c38`. The
sweep's scripts were scratch files and are not committed.

**From the B-152 and B-57 runs** (metasalmon pull requests 168 and 180).

**`B-371` and `B-372`: live GitHub read tests whose guards do not ask what their
fetches need.**

- *B-152's skip covers a refused connection.* Read on `0dc447c`:
  `skip_unless_raw_github_serves()` (`tests/testthat/test-github-helpers.R:151-172`)
  sends the request `read_github_csv()` sends and, off CI, skips on any error
  `httr2::req_perform()` raises, which is what a refused connection and an
  unreachable host both give, and on any HTTP status of 400 or more. With `CI`
  true it returns without skipping (`:160`), which is Brett's ruling on pull
  request 168. Its pins cover both cases off CI: a mocked 404 and a simulated
  transport failure each skip with `CI` unset and not with `CI=true`
  (`:206-254`). So the errors below are not a gap in that skip. They come from
  two tests it does not guard.
- *The two tests.* *read_github_csv without token can read a known public GitHub
  raw CSV* (`:281`) is guarded by `skip_if_offline()` (`:282`), which resolves a
  host name and fetches nothing, so behind a proxy that refuses connections while
  DNS still answers it concludes that it is online. *read_github_csv_dir handles
  empty directories* (`:399`) is guarded only by a token being configured
  (`:401`), and its `expect_error(..., "not found|404")` (`:411-419`) receives a
  connection error instead. The B-197 run measured both erroring with the network
  down (its workpad, *Findings that belong to other items*), and the B-152 workpad
  names both as candidates with the fix each needs: the raw probe with no token
  for the first, and a probe of the API with the token for the second, because
  its listing is an API request. The B-57 run measured both again after B-152 had
  merged. `devtools::test()` under R 4.3.3 and `C.UTF-8`, behind a closed proxy,
  on `main` at `07a4952`, which contains pull request 168's merge `b9c3b2f`, and
  on its own merged branch, ended with three errors: these two and B-132's live
  SDP bundle test in `test-schema-helpers.R`, each saying *Couldn't connect to
  server ... 127.0.0.1 port 9* (its workpad, *Full suite*). Neither test file nor
  `R/github-helpers.R` changed between `07a4952` and `0dc447c`. The third error is
  already within B-132's condition, which asks that test to skip when the raw host
  cannot be fetched, so it is not filed again.
- *The metasalmonpy test.* Measured by this sweep on `056fccc`, with
  `requests.get` patched, `METASALMONPY_RUN_QUALARK_TEST=1` and a dummy token: a
  refused connection skips at the first API probe (*Network unavailable for
  GitHub API*); with both API probes answering 200, a raw 404 errors with
  `FileNotFoundError`, and a raw 401 or 403 errors with `PermissionError`; a raw
  200 passes. The test probes `api.github.com` twice
  (`tests/test_github_io.py:72`, `:79`) and catches only
  `requests.RequestException` around the fetch (`:94`), while
  `read_github_csv()` raises `FileNotFoundError` on a 404 and `PermissionError`
  on a 401 or 403 (`github_io.py:66-81`). So in metasalmonpy a refused network
  skips, and the error comes from the shape B-152 fixed in R: a probe of a
  different host from the one the fetch uses. Its default repository is
  `dfo-pacific-science/qualark-data`, the private repository in another
  organisation that R's tests moved away from, and none of metasalmonpy's
  workflows sets the variable that enables it, so it runs on no CI. The B-152
  workpad named it as a candidate, measured on metasalmonpy `ed5e22e`.

*Why this severity:* for B-371, a local run of the suite reports two failures
that are facts about the machine rather than the package, among the real ones,
and CI is unaffected; for B-372, the test runs only for someone who enables it.

**From the B-200 and B-201 runs** (metasalmon pull request 173, metasalmonpy
pull request 59).

**`B-373` and `B-374`: a crash exits with the findings code.** The orchestrator
held both of these, and B-375 and B-376, from the review of pull request 173,
where the B-200 run left them out under HUB.md's rule against widening a claimed
item; neither is in the B-200 workpad. Re-measured by this sweep. `main()`
catches only `CannotRun` (`scripts/check-changelog-window.py:603` on `0dc447c`,
and `:705` in metasalmonpy's copy on `056fccc`), so any other exception reaches
the interpreter, which exits 1. Run with a `PATH` that holds `python3` and no
`git`, the hub's copy exits 1 with a `FileNotFoundError` traceback naming `git`,
and metasalmonpy's copy does the same; neither prints *cannot run*. The docstring
gives 0 for no findings, 1 for findings and 2 for a run that cannot see what it
needs, and says that a history it cannot see must never look like a history that
is clean.

*Why this severity:* the job still fails when the script crashes; what is wrong
is the code it fails with, and so what a reader of the log is told.

**`B-375` and `B-376`: the tag requirement reads a description.** `run()` picks
the superseded versions that the repository's policy tags and the clone lacks a
tag for with `how.startswith("never tagged")` (`:476` in the hub's copy, `:563`
in metasalmonpy's), where `how` is the human-readable description that
`bump_commits()` returns (`:325`, `:386`). Measured by this sweep with one-line
mutations of scratch copies: changing only that description's opening words,
from *never tagged, and superseded* to *superseded without a tag*, makes
`test_a_superseded_release_the_policy_tags_needs_its_tag` fail in each copy's own
test file, with exit 0 where exit 2 is expected (*AssertionError: 0 != 2*), and
the unmutated copies pass it. That test pins the hazard the B-200 run measured:
a clone with no tags read 0.4.0 as untagged history and passed its corrections
even with the exemption switched off. `bump_commits()` is one of the definitions
the two copies share, which metasalmonpy's `TestTheHubCopy` compares by syntax
tree, while `run()` and `main()` are declared differences, so a fix that changes
what `bump_commits()` returns has to reach both copies.

*Why this severity:* nothing fails today. The requirement switches off only when
someone rewords a message, and then only a clone without tags reaches the case it
guards.

**From the B-57 run** (metasalmon pull request 180).

**`B-377` and `B-378`: the ICES helpers and a failed request.** Named by the
B-57 workpad as a candidate: `.safe_json()` signals a failed request and returns
`NULL`, and the ICES helpers turn that into the empty result an unknown code type
also gets. Read on `0dc447c`: `.safe_json()` signals the failure with
`rlang::signal()` (`R/term_search.R:648-655`), a condition with no default
handler, so only a caller that installs one sees it, as `find_terms()` does;
`R/ices-vocab.R` installs none, and `ices_code_types()` and `ices_codes()` return
`.ices_empty()` for `NULL` and for no rows alike (`:66-67`, `:93-94`). Only a
timeout or an HTTP 408 warns, from inside `.safe_json()`. The B-57 run measured
four response shapes with `.safe_json()` mocked: after its fix, an empty array
and a failed request each give 0 rows, as metasalmonpy's helpers already did.
Measured by this sweep on `056fccc`, with `urllib.request.urlopen` patched and
the `curl` fallback unavailable: an answer of `[]`, a refused connection and an
HTTP 503 give each of the four helpers an empty `DataFrame` of shape (0, 0), with
no warning. metasalmonpy's `_signal_search_failure()` records a failure only
when a caller has installed a sink (`term_search.py:127-141`), and
`ices_vocab.py` installs none. `find_terms()` met the same problem with its *did
not answer* warning, and the comment above `.ms_signal_search_failure()` states
the rule these helpers break: a failed lookup must never be indistinguishable
from a successful empty one.

*Why this severity:* during an outage a user asking for a code list is told there
is none, which reads as an answer about ICES rather than about the network.
Nothing is written wrongly, and the same call works once the service answers.

**`B-379` and `B-387`: an error that escapes the per-source handler.** Named by
the B-57 workpad as a candidate: under `METASALMON_TERM_SEARCH_PARALLEL=false`,
or on Windows, an error that escapes `run_source()`'s own handler still aborts
`find_terms()`. The B-57 run measured the forked path, forcing the escape by
making `.ms_is_timeout_error()` fail inside the handler: before its fix the
search aborted, and after it `.ms_checked_worker_results()` records the source as
`error` with the warning. The serial path was read on `0dc447c` and not run:
`run_source()` (`R/term_search.R:225`) is called directly for smn and gcdfo
(`:310`) and through `purrr::map()` for the other sources whenever they are not
forked (`:336`, `:339`), with no handler around either call, so the error
propagates. metasalmonpy has no forked path. Measured by this sweep on
`056fccc`, with `_search_ols` patched to raise and `_search_nvs` to answer one
candidate: with the handler intact, `find_terms(..., sources=["ols", "nvs"])`
records `ols` as `error` and keeps the `nvs` row; with `_is_timeout_error()`
patched to raise inside the handler, `find_terms()` raises *RuntimeError: the
timeout classifier failed* and the `nvs` answer is lost. That is R's serial
behaviour, and it differs from R's forked path, which is what R takes on Linux
and macOS when more than one source remains.

*Why this severity:* it is reached only when the handler itself fails, and then
the search stops with an error rather than returning something wrong.

**From the B-188 run** (metasalmonpy pull request 44, open).

**`B-388`: a date-time outside what a Python `datetime` holds.** Found by the
B-188 run and recorded in its workpad as *Found* item 5, on pull request 44's
branch at `d696677`, which has not merged; this sweep re-measured the
metasalmonpy side on `main`. On `056fccc`,
`convert_declared_tokens([token], "datetime")` raises *OverflowError: date value
out of range* for `0001-01-01T00:00:00+01`, `0001-01-01T00:30:00+01` and
`9999-12-31T23:00:00-02`, and returns for `0001-01-01T00:00:00Z` and
`2001-11-06T10:00:00+01`. `parse_datetime_token()` builds a naive `datetime` and
then subtracts the offset (`resource_types.py:296-336`), which can leave the
range a `datetime` holds. End to end: the package in
`tests/data/resource_types/r-package`, whose `survey_time` column is declared
`datetime`, reads with `read_salmon_datapackage()`; with one of its
`survey_time` values set to `0001-01-01T00:00:00+01`, both
`read_salmon_datapackage()` and `validate_salmon_datapackage()` raise the same
`OverflowError`. The B-188 workpad records the R side, measured by that run under
R 4.3.3 with readr 2.2.0: readr reads all three tokens as `POSIXct`. R was not
run here.

*Why this severity:* a package holding such a value cannot be read or validated
in metasalmonpy at all, and the message names neither the column nor the value.
The values are rare in salmon data: a date-time in year 1 with an offset east of
UTC, or in year 9999 with one west of it.

**`B-389`: `True` and `TRUE`.** Held by the orchestrator from B-188's finish; no
workpad records it. Measured by this sweep on `056fccc`:
`metadata.code_list_values()` gives `['A', 'True']` for an object column holding
`'A'` and `True`, and `['A', 'False']` for `'A'`, `False` and a missing value, and
`infer_codes_from_resources()` seeds the `code_value` `True` for the first. The
documented path does not reach it: `pandas.read_csv()` keeps `A` and `TRUE` as
text, so the codes are `['A', 'TRUE']`, and a column holding only `TRUE` and
`FALSE` is read as booleans and seeds nothing. The R side was read on `0dc447c`
and not run: `.ms_code_list_values()` takes `as.character()` of a character or
factor column (`R/dictionary-helpers.R:1105-1114`), and an R atomic vector cannot
hold text and a logical at once, so the same column in R is the character vector
`c("A", "TRUE")`, which seeds `TRUE`. Neither `PARITY.md` nor
`knowledge/parity-deviations.md` names the difference.

*Why this severity:* only a data frame built in memory with Python booleans in a
text column reaches it, and the code value it writes is still readable, only
spelled differently from R's.

**`B-398`: time-of-day text.** Found by the B-188 run and recorded in its workpad
as *Found* item 3, on pull request 44's branch: a `START_TIME` column of `08:30`
and `09:15` is typed `temporal` and seeds two `codes.csv` rows in metasalmonpy,
readr gives R an `hms` column and R seeds nothing, and mirroring readr's time
shape would also read a ratio like `1:10` as a time, so it is a judgement rather
than a port. The metasalmonpy half is reproduced by this sweep on `056fccc`:
`infer_codes_from_resources()` seeds `08:30` and `09:15`, and
`dictionary.infer_column_role("START_TIME", ...)` gives `temporal`. The docstring
of `metadata.code_list_values()` says that the specification's
`codes_required_for_categorical_columns` rule binds a code list to
`column_role = "categorical"` and that smn-data-pkg's `scripts/validate_package.py`
rejects every code row whose column is anything else, and B-188's condition
records that rejection measured for the date columns of the bundled sample. This
sweep ran neither that validator on a time-of-day column nor R. B-188's own
condition covers the bundled examples, none of which has a time-of-day column.

*Why this severity:* a user's time-of-day column, read the documented way, gives
code rows that the specification's validator refuses, the failure B-188 fixes for
dates; no bundled example has such a column.

**From the B-241 run** (metasalmonpy pull request 43), carried by the first
sweep of the day.

**`B-397`: a repeated column name.** Found by the B-241 run and recorded in its
workpad as *Found* item 4, with the guard that run added for the input: a
repeated column name *keeps the path it always took*, and the guard retires when
such a name *is refused, or read as R's `[[` reads it, meaning the first one*.
Reproduced by this sweep on `056fccc`: `apply_salmon_dictionary()`, with a
dictionary giving `gear` a code list of `N` and `W`, on a frame whose two columns
are both named `gear` and hold only `N` and `W`, returns both columns entirely
missing, with two pandas warnings about constructing a `Categorical`; the same
values in a single `gear` column come back present. That R's `[[` reads the first
of two columns with one name was read by the B-241 run and was not run here.
Removing that guard once the input is handled may count as deleting a guard under
class 6 of HUB.md's *Which pull requests need Brett*, and the item leaves that
judgement to the pull request that lands it.

*Why this severity:* a data frame that repeats a column name is already
malformed, but its listed values are lost without a word about which column.

**From the B-236 run** (smn-data-pkg pull request 10, open).

**`B-390`: the shared workpad in smn-data-pkg.** smn-data-pkg `main` at
`f86d9b4` carries `.hub/workpad.md`, which holds B-106's report, beside
`.hub/workpads/Q-51.md`; pull request 10's head, `d54a6f90`, adds
`.hub/workpads/B-236.md` and leaves the shared file where it is. B-140 retired
the shared path in metasalmon, where `validate_workpads()` in
`scripts/hub_queue.py` guards it; that check reads no other repository. B-228
files the same defect for metasalmonpy.

*Why this severity:* no report has been lost; the shared path is where two later
hand-backs in smn-data-pkg would collide.

**`B-391`: the 0.1.1 date.** `CHANGELOG.md:191` on `f86d9b4` reads
`## [0.1.1] - 2026-2026-01-14` and has since the repository's first commit,
`903e572`; it is `:202` on pull request 10's head, whose release left it alone
because the entry is released. Its neighbours are `## [0.1.0] - 2025-12-21` and
`## [sdp-0.3.0] - 2026-08-14`, and no tag names 0.1.1 (the repository's tags are
`sdp-0.2.0` and `sdp-0.3.0`), so nothing in the repository fixes the intended
date. `2026-01-14` is the likely reading and is not established.

*Why this severity:* a heading date that is not a date, on an entry nobody reads
for its date.

**From the site rebuild** (metasalmon pull request 188, open).

**`B-392`: backlog numbers linked to unrelated pull requests.** The worker that
rebuilt the site found that `backlog #49`, cited twice in `NEWS.md`, links to
metasalmon issue 49. Measured by this sweep on the committed news page,
`docs/news/index.html` on `0dc447c`, last rebuilt in `2094856`: it holds 29 links
to `https://github.com/salmon-data-mobilization/metasalmon/issues/N`. Four come
from text naming a metasalmon pull request: `#43` and `#44` (*SSSOM in PR #43,
decompositions in PR #44*) and `#111` twice (*raised in review of #111*). The
other 25 come from backlog numbers: `#49` twice, `#58`, `#77`, `#85`, `#88`,
`#93` seven times, `#95`, `#96` three times, `#97`, `#98` twice, `#99`, `#100`,
`#101`, `#102` and `#117`. On GitHub, 49 is pull request 49, *docs:
cross-session consolidation, external-edge change, overlay correction*, and 93 is
pull request 93, *feat: take the gold standard to a KNB test-node deposit plan*,
neither of them the backlog item cited. Pull request 188's body gives the
mechanism: pkgdown's `repo_auto_link()` turns every `#N` that follows a space or
a parenthesis into a link to this repository's issue N. That pull request writes
the cross-repository references as explicit links and leaves the backlog
numbers. `NEWS.md` cites further backlog numbers in entries the committed page
does not show yet. `scripts/check-changelog-window.py` lets a line under a
released heading change in place, and reports an added one unless it carries a
dated correction marker.

*Why this severity:* the entries read correctly; only the links behind the
backlog numbers take a reader somewhere unrelated.

**`B-393`: four inputs the toolchain record does not hold.** Pull request 188's
body records a rebuild under the recorded pkgdown 2.2.0 and pandoc 3.8.3 in which
every run printed *Toolchain matches* and each of four other inputs still
rewrote pages whose sources had not changed. bslib 0.12.0 bundles Bootstrap
5.3.8 where the committed pages link `deps/bootstrap-5.3.1/`, bslib 0.10.0
compiles one extra rule, and bslib 0.9.0 gives a byte-identical stylesheet. Under
the POSIX locale cli and pillar printed ASCII fallbacks and 10 reference pages
were rewritten, and `C.UTF-8` matched. Without DBI and tidyr installed, downlit
dropped the links on `dbConnect()`, `dbReadTable()` and `tidyr::pivot_longer()`.
And `pkgdown/favicon/` was absent, because `pkgdown/` is git-ignored, so pkgdown
fetched new favicons and five images changed bytes. On one tree its runs went
from 53 changed files with none of the four matched to 24 with all four matched.
Checked by this sweep on `0dc447c`: `.gitignore:41` ignores `pkgdown/`, and
`docs/apple-touch-icon.png` alternates between 19823 and 19898 bytes across
`4b4aaea`, `382f656`, `71d5473` and `288c850`, each of which changes it. The
script's own header, under *What it does not see*, names bslib, downlit and R as
unrecorded inputs, and names neither the locale, nor the packages downlit links
to, nor the favicon sources. R was not run here.

*Why this severity:* a rebuild that rewrites pages it should not is visible in
`git status docs` before anything is committed, as the script's header says; the
cost is a reviewer's time, or an unexplained diff on the public site if nobody
looks.

**From the B-234 and B-243 landings** (hub commits `349a443`, `ceeb1b8` and
`88b02ae`).

**`B-394`: the port-record rule and an empty `blocked_by`.** The orchestrator's
note, and the message of `88b02ae`, say that lint missed B-234's unrecorded
landing because its passage names the id in bold rather than in backticks.
Measured by this sweep, that is not the cause. On an export of `349a443`, where
B-234 is `done` and the register's port section names it as `**B-234**` at
`knowledge/parity-deviations.md:988` with no landed record:

```
as committed                              lint OK
blocked_by: [B-233], id still in bold     lint FAIL, port-landed-unrecorded at knowledge/parity-deviations.md:988
blocked_by: [], id in backticks           lint OK
```

`validate_port_records()` counts as a port only a metasalmonpy item whose
`blocked_by` names a metasalmon item. B-234 was filed with `blocked_by: []` in
`1c49388` and never given B-233, though its title calls it the mirror half of
B-233. `QUEUE_ID_MENTION_RE` matches an id between asterisks as readily as one
between backticks. B-220 had the same shape until `755bdc7` gave it
`blocked_by: [B-219]` after a Codex finding, and that commit's message records the
same measurement: lint OK with `[]`, and `port-landed-unrecorded` with the
blocker. The rule's docstring says it does not see mirror work that is not a port
by the queue's test. One instance is waiting on `0dc447c`: B-252 is described in
both passages as the owed part of B-215's port, and its `blocked_by` is empty, so
when it is done nothing will require a landed record for it.

The ports by the queue's test that the register's port section names in bold on
`0dc447c`, read with the rule's own passage reader, are `B-124`, `B-144`,
`B-145`, `B-165`, `B-215`, `B-216`, `B-220`, `B-222`, `B-240`, `B-241` and
`B-244`, all done and each with its landed record, and `B-230`, `B-245`, `B-250`,
`B-260`, `B-261`, `B-264`, `B-275` and `B-302`, not yet done. The same section
also names in bold these metasalmonpy items that are not ports by that test:
`B-126`, `B-153`, `B-212`, `B-234`, `B-252`, `B-257` and `B-274`.

*Why this severity:* the rule exists because a port marked done while a passage
still called it owed happened five times in one day, and this is a route to the
same failure that the rule cannot see, with one item already on it.

**`B-396`: a port named in one passage only.** Named by the B-202 workpad as a
candidate it did not file: the roadmap's rule that a new mirror debt is recorded
in both places in the same change (`knowledge/roadmap.md:498`) is enforced only
by people reading, and a check reading ids alone would arrive red on B-230 and
would need an exemption for B-179. Measured by this sweep on `0dc447c` with
`hub_queue.py`'s own passage reader: of 34 ports by the queue's test, `B-230` and
`B-250` are named in the register's port section and not in the roadmap's mirror
section, `B-179` is named in the roadmap's alone, 20 are named in both and 11 in
neither. `B-230` is the debt from the ruling on B-174 and B-177. `B-250` is named
in the register only to say that it is a pair of its own and not part of the port
described there, so a rule reading ids alone would flag a citation. `B-179` is
register row 53's port and is named in the roadmap alone on purpose, as the B-202
workpad records.

*Why this severity:* the rule it would enforce was broken three times before it
was written down, and one debt is recorded in one place today.

*Landed, 2026-10-01:* B-396's presence check and regression tests merged in
metasalmon pull request 238 as `670c45ca`. The check compares the same port
passages as the existing completion rule, records B-179's directional
exemption with its retirement condition, and distinguishes citations from
mirror debt. The integrated offline queue suite passed 166 tests; queue lint
passed with 318 items and retirement-debt baseline zero. Actual Claude review
completed with only minor nits and all required CI passed. The measurement
above remains the historical evidence that opened this item.

**From B-201's hand-back** (metasalmonpy pull request 59, merged as `380a7a4`).

**`B-395`: the comparison runs only in metasalmonpy.** metasalmonpy's
`.github/workflows/changelog-window.yml` clones this repository's `main` at depth
1 and runs `tests/test_check_changelog_window.py`, whose `TestTheHubCopy`
compares by syntax tree every definition the two copies share, on every pull
request and every push to `main`. This repository's
`.github/workflows/changelog-window.yaml` runs only its own tests and the check.
Measured by this sweep: in a copy of this repository's `scripts/` at `0dc447c`
with only the docstring of `CannotRun` reworded,
`python3 scripts/tests/test_check_changelog_window.py` passes and the check
itself, run with that copy over this repository, reports no findings, which are
the two steps of this repository's job, while metasalmonpy's `TestTheHubCopy` on
`056fccc`, pointed at that copy through
`METASALMON_PATH`, fails with *CannotRun: differs from the hub's copy*; pointed
at `0dc447c` unchanged, it passes. The B-201 workpad, on metasalmonpy `main`,
names this as a candidate and gives both of the item's routes: this repository's
`registers-agree` job already clones metasalmonpy, so its changelog-window
workflow could do the same and run `TestTheHubCopy`; or this repository's copy
learns a ruling table and metasalmonpy's tagging floor, after which metasalmonpy's
copy could be a byte-for-byte vendor checked by content address. metasalmonpy's
copy says in its docstring why it is a port and not a vendored copy: this
repository's copy reads metasalmonpy only as a sibling checkout, leaves
metasalmonpy's tagging floor unset, and has nowhere to hold the exemption Brett
ruled for metasalmonpy's changelog.

*Why this severity:* the failure is loud where it lands, on metasalmonpy's next
pull request, and silent only where it is caused; nothing released is affected.

**From the candidates the first sweep of the day carried**, each filed because
this sweep reproduced it or found it in a merged record.

**`B-399`: twenty or twenty-one.** On salmon-knowledge-commons `main` at
`40d2df6`, `concepts/sea-type-terminology.md:149` says NOAA's status review
writes "river/sea-type" in 20 of its 37 uses of "sea-type". The commons' own
recount, in `concepts/sockeye-rearing-ecotypes.md:363`, says the card's 20 of 37
mixed two counts: 36 and 20 on the text layer as extracted, and 37 and 21 once
one use split across a line is joined. The verification ledgers of three cards
record the same (`juvenile-rearing-habitat.md:309`,
`sockeye-rearing-ecotypes.md:362` and `subyearling-and-yearling-migrants.md:318`:
*21 of 37 (the commons card and PR 27 say 20 of 37)*). The sentence has read 20
since the commons merged its pull request 11 (`f64fcd5`), and the recount landed
later, in `14f4abc`. Every open commons pull request still carries 20 on its
head. The body of salmon-domain-ontology pull request 27 says 20 of 37 as well,
and is a pull request description rather than a file.

*Why this severity:* a count off by one in a supporting sentence of a gap note,
whose argument does not turn on it.

**`B-400`: B-122's title.** B-122's title asks whether Gilbert 1913 names four
sockeye types or five. What it settled, according to the message of `6f4c1e8`,
which marked it done, is how many species sections Gilbert applies "sea type" to:
five, with "four" the count of one sentence on p. 8. The commons cards say the
same: `concepts/sockeye-life-history-type-definitions.md:239` records its
correction from four species to five, and `concepts/sea-type-terminology.md` says
Gilbert applied the term to sockeye, chinook, coho, chum and pink.

*Why this severity:* the title of a done item misdescribes a question that is
settled, and the settled answer is recorded correctly beside it.

**`B-401`, `B-402` and `B-403`: what NuSEDS AREA holds.** The commons card
`concepts/nuseds-area-is-a-subdistrict.md` (commons `main`, landed in `b3197b9`;
written by an agent on 2026-09-24, and the card says that no human has checked
it) cites the NuSEDS data dictionary, whose AREA record reads *"This is the
subdistrict. In most cases subdistricts are the same as statistical areas."*, the
sub-district map published with NuSEDS, which names 29F Lillooet, 29G Williams
Lake, 29J Clearwater and 29K Salmon Arm, and the Pacific Fishery Management Area
Regulations, which number Area 29's Subareas 29-1 to 29-17 with no letters. It
concludes that the gold standard's AREA values are DFO sub-districts and not PFMA
Subareas, and it opens a gap for a sub-district term with gcdfo as the mint
target. The research swarm's gcdfo and smn synthesis of 2026-09-24, a scratch
file of the orchestrator's that is not committed, proposed one item for each
repository. Read by this sweep:

- metasalmon `0dc447c`: `inst/extdata/nuseds-fraser-coho-2023-2024-column_dictionary.csv:4`
  labels AREA *PFMA area* and describes it as *Pacific Fishery Management Area
  code for the population.*, and `inst/extdata/column_dictionary.csv:4` describes
  it as *Pacific Fishery Management Area code*. The 173-row extract holds `29F`
  (21 rows), `29G` (21), `29J` (79) and `29K` (52), and the 30-row sample holds
  `29B`, `29C`, `29E`, `29F`, `29G`, `29H`, `29I`, `29J` and `29K`. The hub's
  gold-standard records read the values as Subareas: the Q5 entry of
  `knowledge/questions.md` (`:666-667`), the gcdfo carve-out in the roadmap's
  active sequencing constraints (`:260-262`) and the S12 card (`:144-145`). The
  2026-09-04 Foundry plan, a dated record, plans to annotate AREA against
  `gcdfo:PacificFisheryManagementSubareaScheme`.
- metasalmonpy `056fccc`: `data/column_dictionary.csv:4` is the same row as
  metasalmon's `inst/extdata/column_dictionary.csv:4`.
- smn-data-pkg `f86d9b4`: `examples/minimal-example/metadata/column_dictionary.csv:4`
  labels AREA *PFMA area* with the same description, and
  `examples/minimal-example/datapackage.json:95-98` gives the field the same title
  and description. That example's two data rows hold `29`, a value for which, by
  the NuSEDS dictionary's own sentence, sub-district and statistical area usually
  coincide, so the description is wrong about the field rather than about those
  two values.

No AREA row in the three repositories carries a `term_iri`.

*Why this severity:* for B-401 and B-402, the gold-standard example teaches the
wrong meaning for one of its columns, and the hub's plan would have mapped that
column to the wrong gcdfo scheme; for B-403, the example's two values happen to
fit the description, and only the description of the field is wrong.

**`B-404`: the Q6 rulings.** salmon-domain-ontology pull request 27, an open
draft proposal, says in its body that it was reworked on 2026-08-25 on five
rulings, Q6-1 to Q6-5, and quotes Brett: Q6-1, *"you can use dwc:scientificName
literal and a WoRMS ID. No minting species concepts or classes, but literal
species annotations are definitely allowed."*; Q6-2, `dwc:scientificName` stays
on life-history concepts; Q6-3, *"Take hasLifeHistory plus two specific axis
properties."*; Q6-4, *"Mint from the source vocabulary always."*; and Q6-5, the
prefix rewrite stands. It says that Q6-8 is not ruled. Merged records agree on
the two this sweep found elsewhere: gcdfo's ADR-009 on dfo-salmon-ontology `main`
records Q6-4 as Brett's, dated 2026-08-24
(`docs/adr/009-pfma-subarea-scheme-separation.md:17`, `:348`), and the commons
records Q6-4 in the 2026-08-25 section of its log (`log.md:958`) and Q6-1, dated
2026-08-24, in `concepts/pacific-salmonid-taxonomic-authorities.md:83`. The hub
records none of the five. The Q6 entry of `knowledge/questions.md` ends *Still
open*, the S9 card says *The eight are still unruled*, Q-06 counts six decisions
as remaining, numbers 3 to 8, and Q-48 holds decisions 1 and 2. The hub's
2026-09-04 plans say "species ruled (Q6-1)", and they are dated records. The
same commons card records that a 2026-09-14 hub briefing recommends smn
taxon-reference individuals, which would amend the earlier species ruling, and
that Q-48 holds that decision, which is why what Q-48 still asks is Brett's to
say.

*Why this severity:* the queue asks Brett to rule six decisions of which he has
ruled three, and goes on asking until the rulings are carried back here.

**`B-405`: four or 604.** gcdfo's ADR-009 records that Brett took the deferred
decision on 2026-08-24, to mint the PFMA Subareas in gcdfo and to mint all of
them rather than the four the gold-standard example holds, in his words *"Is that
for gcdfo? If so yeah I guess they should all be in there."*, and
dfo-salmon-ontology pull request 88 minted them, merged on 2026-08-26 as
`26d7c38`. The hub's own 2026-09-04 plans record the closure. Three live hub
passages still call the scope undecided: the gcdfo carve-out in the roadmap's
active sequencing constraints (`:265-268`), the S12 card (`:157-161`) and the Q5
entry of `knowledge/questions.md` (`:676-679`).

*Why this severity:* the decision stands and gcdfo has carried it out; only the
hub's account of it is out of date.

Every paragraph in this section records what was observed, where and by whom, on
2026-09-25. The conditions in force are in the item files under `queue/items/`,
and where the two differ, the item file is right.

### The 2026-09-25 filing of B-188's R half

**`B-310`: metasalmon's code-row seeder lists a character column that readr
would read as dates.** Filed from Brett's ruling of 2026-09-25 on metasalmonpy
pull request 44 (hub item `B-188`), which accepted that pull request's
recommendation: R ports the mirror's readr date test, and the difference is
registered as row 64 in both parity registers until it does. (It was first
numbered 62; B-364 and B-326 committed rows 62 and 63 first, and a committed row
keeps its number.) The item's condition is in `queue/items/B-310.yaml`; this
entry holds the measurements.

**Measured by the B-188 run** (2026-09-24; R 4.3.3, readr 2.2.0, vroom 1.7.1,
`pkgload::load_all()` on metasalmon `0cac6c8`; recorded under *Commands run* in
metasalmonpy's `.hub/workpads/B-188.md`). `inst/extdata/nuseds-fraser-coho-sample.csv`
read with `readr::read_csv()` gives `START_DTT` and `END_DTT` the class `Date`,
and `create_sdp()` seeds 129 `codes.csv` rows over 12 columns, none of them off
categorical. Read with every column as character, it seeds `START_DTT` and
`END_DTT`, and `START_DTT` is typed `temporal`. So what keeps R's documented path
clean is readr's type guess, not the seeder's class test,
`inherits(col, "factor") || inherits(col, "character")`.

**Re-measured for this filing on metasalmon `main` at `4ce7f33`**, with the same
R, readr and vroom, `pkgload::load_all()`, and `create_sdp()` called with
`seed_semantics = FALSE`, over three reads of the same file:

| read | `codes.csv` rows / seeded columns | `START_DTT` and `END_DTT` | seeded but not `categorical` |
|---|---|---|---|
| `readr::read_csv()` | 129 / 12 | `Date`, typed `temporal`, 0 rows each | none |
| `readr::read_csv()`, every column character | 203 / 17 | character, typed `temporal`, 14 rows each | `ANALYSIS_YR`, `END_DTT`, `NATURAL_SPAWNERS_TOTAL`, `POP_ID`, `START_DTT` |
| base `read.csv()` | 163 / 14 | character, typed `temporal`, 15 rows each | `END_DTT`, `START_DTT` |

The B-188 measurement holds on this tree, and `END_DTT` is typed `temporal` as
well. Two things it did not show:

- **Base `read.csv()` keeps blanks as text.** Each date column's 16 blank cells
  arrive as `""` rather than `NA`, and the seeder lists `""` as a fifteenth
  value; readr reads them as `NA`. metasalmonpy's readr test skips blank text as
  missing (read from its docstring, not run), so a port that follows it still
  recognises these columns as dates.
- **Numbers held as text are seeded too.** Read with every column as character,
  `ANALYSIS_YR`, `NATURAL_SPAWNERS_TOTAL` and `POP_ID` are seeded while typed
  something other than `categorical`. That is the same shape for numbers rather
  than dates, reachable only when a caller hands R numbers as text, and B-310
  does not cover it.

**Found** by the first Codex review of metasalmonpy pull request 44, on
`9855083` (*"Register the admitted character-column divergence"*).

### The 2026-09-25 plugin-thinning findings

**Five behaviours reported on 2026-09-25 by the run that rewrote a downstream
plugin to call both packages at `v0.5.0`, measured for this filing and filed
as `Q-70`, `Q-71` and `B-333` to `B-337`.** The report came as claims, so each
entry below says what was measured, what was only read, and where the finding
differs from the claim. Each entry is headed by its queue ids. **State,
severity and each item's condition live in `queue/items/` and are not restated
here**: this section is what those items' `evidence:` pointers resolve to. For
each question it holds what each side does and what each side's documentation
says was intended.

**Where a number comes from is part of the number.** Everything here was
measured by this filing on 2026-09-25, on metasalmon `main` at `41146fc` and
metasalmonpy `main` at `ba1b54a`. Every stubbed run was repeated at each
package's `v0.5.0` tag, metasalmon `af84689` and metasalmonpy `67fb486`, with
the same results, except the plain failed-refresh fallback run in the `Q-71` entry, which
ran on `main` only. Line numbers are `main`'s. The package runs loaded
`git archive` exports rather than any checkout. R was 4.5.2, with httr 1.4.8
and testthat 3.3.2, loading metasalmon through `pkgload::load_all()`. Python was
3.11.14, with pandas 3.0.5 and requests 2.33.1, importing metasalmonpy from a
directory of that name. No request in those runs reached a network: every search
function and every ontology request was replaced by a stub, so they show each
package's own control flow and not a service's answer. The URL checks in the
`Q-71` entry, and the repository checks and the clone in the `B-337` entry, are
the only network measurements, and each says so. The probe scripts were scratch files and are
not committed.

**`Q-70`: which sources `find_terms()` searches when a caller names a role and
no sources.**

- *R.* `find_terms()` defaults `sources` to `c("smn", "gcdfo", "ols", "nvs")`
  (`R/term_search.R:195`), and nothing in its body reads `role` to choose a
  source. Measured with every `.search_*()` function stubbed and
  `METASALMON_TERM_SEARCH_PARALLEL=0`: for `role = "unit"`, `"entity"`,
  `"statistical_modifier"` and `NA`, the call searched `smn`, `gcdfo`, `ols` and
  `nvs`, and its `"diagnostics"` attribute listed the same four. A direct unit
  search that names no sources therefore never reaches `qudt`, which
  `sources_for_role("unit")` names first (`:2022`). *With the parallel path
  left on, the stubs' own log showed only `smn` and `gcdfo`, because the other
  two ran in forked workers whose writes do not come back to the parent. The
  diagnostics, which do come back, still listed all four, which is why the
  serial run is the one cited.*
- *metasalmonpy.* `find_terms()` defaults `sources` to `None` and resolves it to
  `sources_for_role(role)` (`term_search.py:1365-1369`). Measured the same way:
  `unit` searched `qudt`, `nvs` and `ols`; `entity` searched the six sources
  `sources_for_role("entity")` names; `statistical_modifier` searched `smn` and
  `ols`; and `None` searched R's four.
- *Where the two agree.* Inside the pipeline they do not differ. R's
  `suggest_semantics()` resolves omitted sources through
  `.ms_sources_for_target_role()`, which returns `sources_for_role()` of each
  target's role (`R/semantics-helpers.R:64-80`). Only a caller of the exported
  `find_terms()` who names a role and no sources sees the difference.
- *History.* metasalmonpy's `find_terms()` had R's fixed default until `e33526d`
  (2026-07-28, *feat: align core workflows with metasalmon 0.1.6*) moved it to
  `sources_for_role(role)`. R's 0.1.6 entry says omitted sources "continue to
  use role-aware defaults" for initial and retry semantic retrieval
  (`NEWS.md:2413-2416`), and says nothing about `find_terms()`, whose default
  did not change then.
- *What each side's documentation says was intended.* R's roxygen says both.
  Its `@param role` says that when a role is specified "sources are optimized
  for the role" (`R/term_search.R:138-142`), which is what metasalmonpy does.
  Its `@param sources` gives the fixed default and says to use
  `sources_for_role()` to get role-optimized sources (`:143-145`), which is
  what R does. R's vignette `migrating-to-sdp-0-3-0.Rmd` says
  `sources_for_role()` "knows the role" and then calls
  `find_terms("mean", role = "statistical_modifier")` with no sources
  (`:236-243`), which reads as the role choosing them; the vignette is not run
  (`eval = FALSE`, `:14`). metasalmonpy's `sources_for_role()` docstring says
  its defaults "apply only when callers omit sources"
  (`term_search.py:1268-1270`), and its `find_terms()` docstring says nothing
  about sources. Both registers were read row by row for this filing, and
  neither has a row for it.

**`Q-71`, and `B-333` to `B-336`: `fetch_salmon_ontology()`.** Both packages
export it, and in each the whole function is one file. `R/ontology_fetch.R` is
unchanged since its first commit in this repository, `2361b70`.
`ontology_fetch.py` is unchanged since metasalmonpy's initial commit `719d2e6`,
apart from the package rename in `91d993a`.

- *Which ontology the defaults fetch* (`Q-71`, clause 1). R's default `url` is
  `https://w3id.org/smn/`, and its default `fallback_urls` is
  `https://w3id.org/smn` (`R/ontology_fetch.R:14-21`). Its title and
  `@param url` name the Salmon Domain Ontology and "the canonical SMN namespace
  root" (`:1-6`). metasalmonpy's default `url` is
  `https://dfo-pacific-science.github.io/dfo-salmon-ontology/ontology/dfo-salmon.ttl`,
  and when `fallback_urls` is `None` its fallback is
  `https://w3id.org/gcdfo/salmon` (`ontology_fetch.py:15` and `:59-60`). Its
  module and function docstrings name the DFO Salmon Ontology (`:2` and `:21`).
  So the bare call fetches smn in R and gcdfo in metasalmonpy.
  **metasalmonpy's default `url` answers 404.** Fetched by this filing on
  2026-09-25, following redirects, with the functions' default `Accept` header:
  that URL answered 404; `https://w3id.org/gcdfo/salmon` answered 200 with
  Turtle from `https://dfo-pacific-science.github.io/dfo-salmon-ontology/gcdfo.ttl`;
  and `https://w3id.org/smn/` and `https://w3id.org/smn` both answered 200 with
  Turtle from
  `https://salmon-data-mobilization.github.io/salmon-domain-ontology/smn.ttl`.
  Every default call in metasalmonpy therefore makes one failing request and is
  answered by its fallback. The default was noticed once before. The S10
  execplan's *Out of scope, logged* list, written 2026-08-15, carries
  "`ontology_fetch.py:15` old host: R is also stale here and the paths
  diverge — a separate cross-repo coordination task, not an S10 item"
  (`knowledge/plans/2026-08-15-s10-metasalmonpy-parity-replay.md`), and the
  docstring of metasalmonpy's
  `test_no_file_still_points_smn_data_pkg_at_the_retired_organization`
  (`tests/test_sdp_schema.py:95`) says the same. No item was filed, and
  neither register, read row by row for this filing, has a row for either
  clause.
- *What a call returns when every URL fails and a copy is cached* (`Q-71`,
  clause 2). R warns and returns the cached path (`R/ontology_fetch.R:69-76`).
  Measured with `httr::GET` stubbed to fail every request, and an smn copy left
  in the cache directory as an earlier session would leave it: the call
  completed normally and returned that copy. The only signal was an
  `rlang_warning` reading "Failed to refresh Salmon ontology; using cached copy
  at …"; the failed refresh does not establish that the cached body is stale.
  metasalmonpy raises
  `RuntimeError` whether or not a copy is cached (`ontology_fetch.py:105-110`).
  Measured with `requests.get` stubbed the same way and a copy in the cache
  directory, it raised and left the copy on disk. R's documentation says nothing
  about the fallback; its `@return` is "Path to the cached ontology file"
  (`R/ontology_fetch.R:12`). metasalmonpy's docstring says it raises "If all
  URLs fail to fetch the ontology" (`ontology_fetch.py:45-48`), and its module
  docstring gives the cache's purpose as "offline work and bandwidth reduction"
  (`:4-5`). The nearest register row is row 6, which says a failed or empty
  ontology fetch raises in Python where 0.1.6-era R returned an empty index,
  and that R adopted the same principle at 0.2.2. That row is about the term
  index, and it does not record this: metasalmonpy's index reads through its own
  `_fetch_ontology_text()` (`term_search.py:654`), which refuses to let a failed
  lookup "masquerade as an empty index", and never calls
  `fetch_salmon_ontology()`. Read as a statement about this function, the row's
  R half would be wrong, because R's fetcher does not raise when a copy is
  cached. R's own index fetchers do call it, with caches under `tempdir()`, so
  there the failed-refresh fallback can only return a copy fetched earlier in
  the same R session, when an index is rebuilt with `refresh = TRUE`; that was
  read and not run.

  **Ruling clarification, 2026-10-03:** Brett requires a warning and continued
  use when the cached body matches the requested ontology and refresh fails;
  unrelated, mismatching or otherwise known-stale bodies must not be used. The
  2026-09-25 measurements above describe the earlier implementation, not proof
  that every body it could not refresh was stale. PR209/211's later reading of
  the 2026-09-26 quote as an unconditional failed-refresh error is superseded.
  The exact ruling is in the Q71 Answered entry in [questions.md](questions.md).
- *The default fallback is used whatever `url` a caller passes* (`B-333`,
  `B-334`). In both packages the default `fallback_urls` belongs to the default
  ontology, and it is tried after any `url` the caller names. Measured with the
  request layer stubbed so that the requested ontology's URL fails and the other
  ontology's answers. metasalmonpy, asked for `https://w3id.org/smn/`,
  requested it, then `https://w3id.org/gcdfo/salmon`, and returned
  `dfo-salmon.ttl` holding the gcdfo body, with no warning. R, asked for
  `https://w3id.org/gcdfo/salmon`, requested it, then `https://w3id.org/smn`,
  and returned `salmon-ontology.ttl` holding the smn body, with no warning. The
  report named the metasalmonpy direction only. R's own callers are not
  affected, because each names its own `fallback_urls`: `.smn_term_index()`
  and `.gcdfo_term_index()` (`R/term_search.R:1780` and `:1805`), and
  `.smn_fetch_module_path()`, which names an empty one
  (`R/term_search_smn.R:32-39`).
  Neither package documents the fallback as belonging to the default ontology.
  R's `@param fallback_urls` reads "Optional fallback ontology URLs tried if
  the primary `url` fails" (`R/ontology_fetch.R:10`), and metasalmonpy's gives
  the gcdfo default (`ontology_fetch.py:36-38`).

  *Why this severity:* it needs a caller who names a `url` other than the
  default and no `fallback_urls`, and that URL failing. A URL that starts
  answering 404, as metasalmonpy's own default already has, is enough. What
  follows is silent: the other ontology's body, under the file name the
  requested one would have had.
- *One cache file per directory, whatever was fetched* (`B-335`, `B-336`). R
  writes every body to `salmon-ontology.ttl` in `cache_dir` and keeps one
  `etag.txt` and one `last_modified.txt` there (`R/ontology_fetch.R:24-26`).
  metasalmonpy does the same with `dfo-salmon.ttl` (`ontology_fetch.py:68-70`).
  The report named the metasalmonpy file only. Measured in both with the
  request layer stubbed: fetching smn and then gcdfo into one directory left
  one ontology file, holding gcdfo, at the path the smn call had returned, and
  the gcdfo request carried smn's ETag in `If-None-Match`. The same happens to
  one url fetched under two `accept` values, which both signatures expose:
  measured the same way, a Turtle fetch and then an RDF/XML fetch of
  `https://w3id.org/smn/` into one directory left one file, holding the RDF/XML
  body at the path the Turtle call had returned, and the RDF/XML request carried
  the Turtle ETag. Validators also cross from a fallback to the `url` a call
  names, because each call sends its stored validators to every URL it tries
  and a `304` returns whatever file the directory holds
  (`R/ontology_fetch.R:81-83`, `ontology_fetch.py:113-114`). Measured the same
  way in both, with a stub that answers `304` to any validator: a call whose
  `url` failed and whose fallback answered stored the fallback's ETag, the next
  call sent it to the `url` in `If-None-Match`, and the `url`'s `304` then
  returned the fallback's body as the `url`'s. In R the failed-refresh path above
  also serves the one file for any `url`: with gcdfo cached there, a call for
  the default smn, with every request failing, returned the gcdfo body under
  the warning "Failed to refresh Salmon ontology; using cached copy".
  Each package's default `cache_dir` is shared by every call that does not
  name one. In R it is a persistent user cache,
  `file.path(tools::R_user_dir("metasalmon", which = "cache"), "ontology")`
  (`R/ontology_fetch.R:17`); in metasalmonpy it is
  `metasalmonpy-ontology-cache` under the system temporary directory
  (`ontology_fetch.py:62-63`). R's own index fetchers give each URL its own
  directory, through `.smn_cache_slug()` for the smn modules
  (`R/term_search_smn.R:25-39`) and separate `smn` and `gcdfo` directories
  under `tempdir()` for the two index roots, so the package's own searches do
  not collide. A caller of the exported function who keeps the default
  directory does. `B-163` cites this function's
  rename, `R/ontology_fetch.R:90`, among the atomic-write sites a durability
  ruling has to name, so a change to the cache's file layout moves a line that
  item points at.

  *Why this severity:* it needs two fetches into one directory that differ in
  url or in representation, which the defaults make the ordinary case. In
  metasalmonpy it costs a re-download, a path whose content changes under a
  caller who kept it, and a file name that says gcdfo whatever it holds. In R it
  costs the same, and a later outage then returns the other ontology or
  representation under a warning that calls it the cached copy.

**`B-337`: metasalmonpy's `.gitmodules`.** It declares one submodule,
`data/ontology`, with the url `../dfo-salmon-ontology` (`.gitmodules:1-3`),
unchanged since the initial commit `719d2e6`. A relative url resolves against
the superproject's remote, which for metasalmonpy is
`https://github.com/salmon-data-mobilization/metasalmonpy.git`, so the url names
`https://github.com/salmon-data-mobilization/dfo-salmon-ontology`. Checked on
2026-09-25: the GitHub API answers 404 for that repository, and `git ls-remote`
answers "Repository not found". The ontology's repository is
`dfo-pacific-science/dfo-salmon-ontology`, which answers and is public.
**The stanza is inert, which is why the claim holds only in part.** No commit
on metasalmonpy's `main` has touched `data/ontology`, so there has never been a
gitlink there and git never reads the url. Measured with git 2.50.1 in a
scratch clone of `main` at `ba1b54a`: `git clone --recurse-submodules` cloned
nothing, `git submodule status` printed nothing,
`git submodule update --init --recursive` exited 0, and `data/ontology` does not
exist. With a gitlink planted in that clone's index, `git submodule init`
registered the url as
`https://github.com/salmon-data-mobilization/dfo-salmon-ontology`, and
`git submodule update` then failed with "Repository not found". Three more
tracked files assume the checkout. `.pre-commit-config.yaml` has one hook,
`validate-ontology-tables`, which runs `scripts/validate-term-tables.R` only
for files matching `^data/ontology/release/artifacts/term-tables/.*\.csv$`
(`:8-12`), so it never runs; metasalmonpy's B-153 workpad found the same
(`.hub/workpads/B-153.md` there). `.quartoignore` excludes `data/ontology/`
(`:1-3`). `scripts/validate-term-tables.R` reads term tables and a
`themes.yml` under that path (`:19-20`), and the hook is the only thing that
names it. The pre-commit file's header reads "Pre-commit hooks for Data
Stewardship Unit website". The initial commit is the only one that has touched
any of the four files; `91d993a` removed other content of that project that the
initial commit had carried, and left these.

*Why this severity:* nothing reaches the url, so nothing fails. The cost is a
file declaring a dependency the package does not have, and a hook that looks
like a check and cannot run.

Every paragraph in this section records what was observed, where and by whom,
on 2026-09-25. The conditions in force are in the item files under
`queue/items/`, and where the two differ, the item file is right.

### The 2026-09-25 S16 convergence findings

Found while four metasalmonpy convergence items were built for S16 step 1 (B-360, B-362, B-363, B-364; metasalmonpy #53 to #56). Each was re-checked before it was filed, under R 4.5.2 run standalone against the exact pattern or file, or by reading both packages' code. The conditions are in the item files, which win where the two differ.

- **B-380 — the retry-query identifier pattern (metasalmon `R/llm-semantic-helpers.R:1256` on `main`).** `.ms_llm_query_looks_like_identifier()` matches `^[A-Za-z][A-Za-z0-9._+-]*:[^\\s]+$` with R's default TRE engine. There a backslash inside a bracket expression is literal, so the class means neither a backslash nor `s`. Measured: `smn:species` FALSE, `abc:s` FALSE, `abc:S` TRUE, `abc:d e` TRUE, `gcdfo_v2:X` TRUE. With `[^[:space:]]`, or with `perl = TRUE`, the first two read TRUE and `abc:d e` reads FALSE. The B-362 run found it first, and ported the quirk to metasalmonpy on purpose so that both packages give one verdict until R is fixed. That is why B-381 exists.
- **B-382 — metasalmonpy's first pass (found by the B-363 run).** Its pass-1 retrieval deduplicates on `(source, iri)` where R deduplicates by candidate identity, fills a missing score with 0 where R keeps it missing and sorts it last, and caps at `max_per_role` as given where R floors the cap at 1. B-363 had to leave pass 1 unchanged, so its `pass_one` branch keeps today's rule and names this retirement. Pass 2 already takes R's rule.
- **B-383 — R Markdown and Quarto context files (metasalmon `R/llm-semantic-helpers.R:554`).** `.ms_context_text_from_rmarkdown()` reads with `readLines(encoding = "UTF-8")` and applies no fallback. A file whose bytes are cp1252 (`Caf\xe9 count`) then fails at `nchar()` with `invalid multibyte string, element 1`. metasalmonpy after B-364 decodes the same file through UTF-8, then cp1252, then latin-1. Found by the B-364 run.
  **Landed — 2026-10-01, B-383.** metasalmon PR **#252** merged as
  `461f1f3cea49aef2d5a6f3e3975a66b83da8f36f`. The reader now uses the existing
  UTF-8/cp1252/latin-1 decoder before trimming front matter/fences. The public
  packet regression failed before the fix; current-head CI passed. Python
  already uses the decoder, so no port or numbered deviation is owed. The
  surviving deterministic packet path is the scope of this fix.
- **B-384 — the validator's phrase anchor (metasalmon `R/semantic-bundle-validators.R:607-645`).** `.ms_semantic_validator_chunk_has_anchor()` extracts the leading token with `sub("^\\s*([a-zA-Z0-9][a-zA-Z0-9_-]*).*$", "\\1", x, perl = TRUE)` and no dot-all flag. On a chunk with a newline the pattern cannot reach the end of the text, so `sub()` returns the whole chunk. The underscore-or-hyphen guard that follows then rejects the anchor **when any later line contains `_` or `-`**. Measured: `Spawner count by visual survey` gives `Spawner`; the same text plus a second line holding `table_2` gives the whole chunk and fails; adding `(?s)` gives `Spawner` again. **It does not fail every multi-line chunk.** `Catch count was observed.` followed by `Protocol.` has no `_` or `-` anywhere, and it still anchors on its normalised text (the second Codex review of metasalmon #196). The B-360 run found it, and copied the quirk to metasalmonpy on purpose as `multiline_chunk_phrase_anchor_quirk`. That is why B-385 exists.
- **B-386 — metasalmonpy's HTML reader.** `_TextExtractor` in `llm_review.py` collects every text node through `handle_data()`, including `<script>`, `<style>` and `<head>` text. R's `.ms_context_text_from_html()` reads only `.//body` text that is `not(ancestor::script) and not(ancestor::style)`. Register row 62 covers library-specific extraction in general; this is the largest practical difference under it, reported by the B-364 run.

### The 2026-09-26 findings from metasalmonpy pull request 72

metasalmonpy pull request 72 (B-327) ported metasalmon's half of the
review-packet contract (B-326, metasalmon pull request 194) and mirrored it
exactly, defects included, so that the shared conformance fixtures match. It
reported seven findings as claims; the coordinator re-ran the port's suites and
its cross-language test before filing them. Brett said on 2026-09-26 to fix them
now rather than leave them filed (*"yes or just fix them now"*). Each finding is
filed under the linked items below; each implementing fix must carry its own
failing-before test.

1. **metasalmon counts the `propose_new_term` alias as a downgrade.**
   `identical(aliases[harness_decision] %||% NA, decision)` never holds, because
   the subset keeps its name, so the `row_errors` case records five downgrades.
   `B-424`, mirrored in `B-425`.
2. **A code under a measurement column loses shortlists.** It gets constraint,
   entity and method targets that share one slot id: the in-memory exporter
   aborts on the duplicate unit key, and the package path keeps only the first
   role's shortlist. Both packages. `B-424` and `B-425`.
3. **metasalmon's prune warning is skipped.**
   `.ms_warn_pruning_recorded_decisions()` returns early when a package has no
   `semantic_suggestions.csv`, so a `review/` record is pruned without a word.
   `B-424`, and `B-425` if the Python side has the same early return.
4. **The `retry_dead_ends` fixture README claims an identifier-like query that
   never occurs.** R's bracket class reads `[^\s]` as "not a backslash and not
   the letter s", so `smn:MeshSize` is classified as a lexical query. That is the
   quirk `B-380` already records; it lands with `B-424`, and the README is true
   after it or is corrected.
5. **metasalmon's NEWS names a deprecation it never lists.** The development
   entry says the in-package model call "is deprecated below" and has no bullet
   for it. `B-424`.
6. **The two `find_terms()` treat a given source list differently.** metasalmonpy
   trims, lower-cases and de-duplicates it; metasalmon passes it as given, so a
   source named in capitals is searched in one and not the other. Pull request
   72 registers the difference in `PARITY.md` row 65 (g) only where it reaches a
   packet. `B-421` converges metasalmon on metasalmonpy, the coordinator's
   direction rather than a ruling.
7. **A metasalmonpy review record cannot be concatenated with another.** It
   carries its findings as a DataFrame in `attrs`, and `pd.concat()` compares
   the inputs' `attrs`, the hazard `B-370` fixed in the retriever. `B-425`.

### B-430 — bounded docs updates need a full site build and unrelated-file cleanup

**Spot-verified, 2026-10-04.** `scripts/build-pkgdown.R` accepts a full build or
`--news-only`; article and reference targets are rejected as unknown arguments.
The full branch calls `pkgdown::build_site(lazy = FALSE)`. During B-278 on
metasalmon pull request 263, the pinned build rewrote 98 unrelated tracked
files and added one unrelated redirect. The implementation retained ten
affected/build-record files and restored the rest. At this observation date,
the [published measurement and receipt](https://github.com/salmon-data-mobilization/metasalmon/blob/0f86ff3148645985e5fae6cadc903b36edc189d9/.hub/overhead/2026-09-30-workflow-improvements.md#L3006)
are in PR 263's appended log and have not landed on main. The queue item owns
the implementation and retirement condition.

### B-431 — Python's whitespace explanation predates R's explicit supplement

**Source-verified, 2026-10-05.** On metasalmonpy `29539c74`, `PARITY.md`
row 28 and `metadata.py:20-40` describe R's classes and the constants'
retirement through TRE alone. Metasalmon PR 230 at `d49bde1d` retains TRE's
ASCII/POSIX component and adds the same 15 non-ASCII members already present
in Python's `R_SPACE_CLASS`, making the shared predicate independent of the
locale. The Python row's historical statement that **dropping** `perl=TRUE`
made the old validator stricter is correct; R's description of the prior
**use** of PCRE as laxer is also correct. Neither historical word should be
flipped merely to make the prose identical. The missing factual companion
was identified by Codex comment
[4181044933](https://github.com/salmon-data-mobilization/metasalmon/pull/230#discussion_r4181044933).
This records an existing behavior correction and its source, not a new
deliberate difference. The queue item owns the bounded companion's condition.

### B-432 — direct SSSOM reference parsing remains locale-dependent

**Source-verified, 2026-10-05.** Metasalmon PR 230's workpad records a separate
direct-parser path outside B-137's retirement: `R/sssom.R:512,520` still uses
`[[:space:]]` directly, with an early reference check at lines 506–507. Public
metadata validation and mapping-cell validation reach these paths at lines
576 and 680. The shared predicate's explicit supplement does not change these
expressions. Thus the NEWS entry correctly limits its claim to the shared
validator; it does not establish locale-independent direct reference parsing.
Claude comment
[5988856901](https://github.com/salmon-data-mobilization/metasalmon/pull/230#issuecomment-5988856901)
identified the absence of a queue record for this already measured residual.
A new implementation must reproduce the public failure before repairing it;
this source observation is not a completed public regression test. The
separate quote-decoding/legacy-byte choice remains governed by B-350/B-351.


## B-433 — Python row 64 factual code-row seeder correction

R pull request #232 landed as `347f0d2cf28dae8b0a325b3982366abb87506470`
from reviewed `e1443d5`. Its dictionary helper applies the already ruled readr
date test to the code-list owner, and the bundled all-character sample test
asserts no START_DTT/END_DTT code rows while retaining SPECIES. R row 64 records
this move. The separate Python PARITY row 64 still describes the pre-fix R
difference; B-310 explicitly mandates a Python PR for this factual amendment
and excludes it from the R item's retirement condition.

Record the completed code-row seeder convergence while retaining the September
25 ruling, PR44/B-188 registration, historical `0cac6c8` measurement, row
number, explicit factor/Categorical intent, original code bytes/order/limits
and every unrelated row. Numeric columns held as text and other role/value-type
inference remain outside this correction. Current Python metadata and the
landed R helper/test blobs are the sources; no runtime or schema change follows.
This is delegated factual registry maintenance under Brett's October 4 grant.


## B-434 — Hub row 62's HTML description predates the Python body-selection repair

The hub parity register's row62 still says metasalmonpy's HTML reader collects
every data node, including scripts and styles. B-386/Python91 replaces this
behavior with body text outside script/style, preserving the observed
whole-document fallback for a head-only document with no body. Its Python
row62 amendment retains the permanent library/parser differences. After the
actual Python91 merge, the hub's source description must record that landed
behavior as well; this is a factual companion under Brett's October4 grant,
not a new extraction policy or deliberate parity decision.

The unchanged native `.ms_context_text_from_html()` in
`R/llm-semantic-helpers.R` already selects `.//body`, falls back to the
document only when xml2 finds no body, and excludes script/style text nodes.
Its function bytes are identical to the original B386 audit's R main8cbeef3.
The factual amendment is limited to the two HTML parentheticals in the
existing row62. PDF/DOCX/spreadsheet clauses, remaining parser/text/repair
differences, ruling/history, row retirement condition and every unrelated
numbered row remain unchanged; runtime/tests are outside this companion.

B386's literal retirement belongs only to metasalmonpy and ends with
"No metasalmon half." Its public implementation/assertion acceptance and
Python registry wording can retire B386 after actual landing. This separate
hub documentation correction must not silently widen that original item
into a cross-repository claim.

Python91 actually merged on2026-10-05 as `c842a6fc35858857d3387d669cea5aeb300b5a81`
from `e41c761b`. Its original body-selection repair is landed, but B-435
records a separately reported implicit-empty-body defect; B-386 literal
closure and the factual twin remain pending that bounded repair's evidence.

## B-435 — implicit empty HTML body leaks head-only text after B-386

Codex comment
[4184128012](https://github.com/salmon-data-mobilization/metasalmonpy/pull/91#discussion_r4184128012)
reports valid optional-body markup
`<html><head><title>Hidden</title></head><p><img></p></html>`: the Python
collector sees no outside-head text and falls back to all visible text,
emitting `Hidden`, while xml2 synthesizes an empty body and the R public
context path skips it. Independent reproduction against the exact merged
source is required; this intake records the actual report, not a completed
regression test or fabricated RED checkpoint.

Python91's six exact-head CI checks were green and Codex actually completed,
but that did not mean its substantive findings were settled. The final
premerge GraphQL check contained this unresolved thread and the root's gate
assertion failed. The root nevertheless proceeded with the body update and
merge at12:49:02Z, incorrectly recording zero reviews/threads in that body.
That was an agent execution error, not a missing permission, review quota
failure, waived safeguard or Brett-approved exception. The merged PR is
historical and receives no post-merge write. This separately claimed repair
and its durable receipt correct the product and record the actual failure.

The next merge uses a fail-fast checked gate command: any failed validation
stops before a public mutation, and completed review summaries are read with
actual review threads. This preserves the existing HUB gate. A further
review was already present here, so this is not evidence that the numerical
review cap should change. Original checkpoints and terminal ownership remain.

### B-438 — NuSEDS crosswalks miss four code values found in released NuSEDS data

**Source-verified, 2026-10-23.** The PSF cleaned NuSEDS release (Carturan and
Peacock 2026, [doi:10.5281/zenodo.19959144](https://doi.org/10.5281/zenodo.19959144),
derived from the 2025-11-03 DFO NuSEDS extract) carries four values that the
three crosswalks in `R/nuseds-method-crosswalk.R` do not list. A DuckDB profile
of its 315,501 rows counted `ESTIMATE_CLASSIFICATION` `NO SURVEY` in 50 rows,
`ESTIMATE_METHOD` `Fence Count` in 2,553 and `Aerial Survey` in 6, and the
`ENUMERATION_METHODS` token `Net` once.

Brett ruled on 2026-10-23 to add the four values, with `Fence Count` mapped to
`gcdfo:FixedStationTally`, the concept `Fixed Site Census` already uses; a
subject lookup finds it declared in gcdfo 0.0.9 and gcdfo `main`, in
`EstimateMethodScheme`. The other three stay unmapped with a note each: `NO
SURVEY` is the same absence-of-observation marker as `NO SURVEY THIS YEAR`;
`Aerial Survey` is a field method recorded in the estimate-method column, and
`gcdfo:AerialSurveyCount` is an enumeration method rather than an estimate
method; and `Net` names no documented gear or procedure.

The same profile met `Based on Angling Catch`, whose target
`gcdfo:EnumerationMethod` no gcdfo release declares yet (#76). That row is out
of scope here: Brett's later 2026-10-23 ruling on #76 keeps both method branches
in gcdfo and has gcdfo mint `gcdfo:EnumerationMethod` as its enumeration-method
top concept, mapped to `smn:EnumerationMethod`, so the row becomes valid as
written.

### B-439 — Port B-438's four NuSEDS crosswalk rows to metasalmonpy

**Source-verified, 2026-10-23.** metasalmonpy's three crosswalks in
`nuseds.py` lack the same four values. The port is catch-up to B-438's ruling
under the mirror contract, not a new parity row.

### B-450 and B-451 — a reviewed "not a match" (SSSOM `predicate_modifier: Not`) is not validated as SSSOM defines it

**Measured 2026-12-15**, on metasalmon `origin/main` at `298774c` and metasalmonpy `origin/main` at `c62a3f8` (0.6.2), each by its own session with synthetic files. psc-salmon-vocabularies MR [!23](https://gitlab.com/pacific-salmon-commission/psc-data-systems/psc-salmon-vocabularies/-/merge_requests/23) (commit `e94d51c`) lets a released PSC mapping set record a reviewed non-match with the SSSOM column `predicate_modifier`, whose only permissible value is `Not` (`predicate_modifier_enum`, meaning `sssom:NegatedPredicate`, in `sssom_schema.yaml` at mapping-commons/sssom `667d3c5`). The column appears only when a row uses it, directly after `predicate_id`. No `Not` row is released yet, and the v0.1.0-alpha.7 mapping sets are byte-identical to their published `checksums.txt`.

Positive control: both packages read, write and validate the three alpha.7 sets (`psc-to-agrovoc`, `psc-to-gcdfo` and `psc-to-smn`, 3, 19 and 9 rows), and read the MR's example file keeping `''` and `Not`. Their canonical writers put the column between `predicate_label` and `object_id`, the SSSOM slot order. A PSC file has no `predicate_label`, so its columns keep their relative order when written canonically. In R, `predicate_modifier` is in `.ms_sssom_mapping_columns` and `.ms_sssom_column_order` (`R/sssom.R`), so the column is accepted and kept.

Five defects, the same in both packages:

1. **No value check.** `not`, `NOT`, `Yes`, `true` and ` Not` were all accepted. The profile checks `mapping_justification`, `mapping_cardinality` and `predicate_type` against their enums, but not `predicate_modifier`. A misspelled negation is then read as a positive mapping by any consumer that tests for `Not`.
2. **A `Not` row counts as a positive mapping.** The `sssom:NoTermFound` scope check (`.ms_sssom_validate_mappings()`, the `scope_key` test) treats every row that is not an object gap as positive. A set with `A skos:closeMatch Not B` and `A skos:exactMatch sssom:NoTermFound` (`1:0`) for the same subject and object source was refused: "cannot contain both a positive mapping and sssom:NoTermFound; the records contradict each other". They do not contradict each other. This is the one place either package's validator treats a `Not` row as a match; defect 5 is the other place, outside the validator.
3. **`Not` on a `sssom:NoTermFound` row is accepted** and treated as a gap. The SSSOM model (`spec-model.md` at `667d3c5`, "Representing unmapped entities") says: "The meaning of the NOT predicate modifier in a mapping that refers to `sssom:NoTermFound` is unspecified."
4. **Asserted and negated is reported as a duplicate.** A set with the same subject, predicate and object once with an empty modifier and once with `Not` was refused, which is the right outcome because the set contradicts itself, but the message says "duplicate subject/predicate/object mapping". The schema derives a mapping's identity from the subject, predicate, object and predicate modifier.
5. **`verify_sdp_semantic_iris()` dereferences a `Not` row as a selected term.** It collects the IRIs of every manifest-bound SSSOM row (`R/semantic-iri-verification.R`, the SSSOM branch of `.ms_selected_sdp_semantic_iris()`), while from the reviewed ledger it keeps only accepted rows, and its documentation says candidate suggestions are excluded. A `Not` row is a reviewed, rejected candidate. In R, a set whose only mention of `http://aims.fao.org/aos/agrovoc/c_REJECTED` is a `Not` row, with a requester answering 404 for it, raised "Semantic IRI(s) did not dereference successfully: http://aims.fao.org/aos/agrovoc/c_REJECTED (status=404)". So a retired concept the package says it does not match fails the whole verification. metasalmonpy's reviewer measured the same in Python. Both sessions first read this as transport evidence and changed their reading on that evidence.

Not defects: KNB publication and archiving validate and copy the manifest-bound files without reading rows. Neither package vendors or checksums a real PSC file: metasalmonpy's `tests/data/sssom/*/psc-to-gcdfo.sssom.tsv` is a synthetic one-row set with `mapping_set_id` `https://example.org/mappings/psc-to-gcdfo` and no `predicate_modifier` column, so it needs no change.

Found beside them and filed separately rather than absorbed: the canonical writers keep an optional column that no row fills, where the SSSOM/TSV specification (`spec-formats-tsv.md` at `667d3c5`) says "There SHOULD be no empty columns. If none of the mappings in a set has a value for a given slot, that slot SHOULD be skipped", so the same mappings with and without an empty `predicate_modifier` column get different canonical SHA-256s (B-452, B-453); and `derived_from`, a `Mapping` slot in `sssom_schema.yaml` at `667d3c5`, is missing from both column allow-lists, so a file that uses it is refused (B-454, B-455). Neither profile reasons over SKOS, so `A skos:exactMatch B` beside `A skos:closeMatch Not B` is accepted; that is outside the profile and is recorded here only.

Brett authorized the check, the fix, the merges and the release in chat on 2026-12-15: "Yes. you can open an MR. And I want you to check metasalmon and metasalmonpy as well in two new sessions to see if they can handle this, and then you should update them and spawn peer review sub agents at relevant checkpoints and merge and release once all looks good".

### B-457 and B-458 — the full IRI of `sssom:NoTermFound` escapes every gap rule

**Measured 2026-12-15** on the B-450 branch (`agent/B-450/a-23e6ed3a0285cefb` at `564d20d`), with synthetic sets whose `curie_map` declares `sssom: https://w3id.org/sssom/`, and found by the diff reviewer of B-450. Every rule in `R/sssom.R` that recognises a gap compares `subject_id` or `object_id` with the literal CURIE `sssom:NoTermFound`, and metasalmonpy's `sssom.py` does the same (`_NO_TERM_FOUND = "sssom:NoTermFound"`, confirmed by the B-451 session). The same entity written as its full IRI, `https://w3id.org/sssom/NoTermFound`, is read as an ordinary mapping target:

- `A skos:exactMatch https://w3id.org/sssom/NoTermFound` with `mapping_cardinality` `1:1` is accepted as a positive mapping.
- The same row with `1:0` is refused: "SSSOM zero-cardinality mappings must use "sssom:NoTermFound"".
- The same row with `predicate_modifier` `Not` is accepted, although B-450 refuses `Not` on the CURIE form.

The profile accepts full IRIs as `subject_id` and `object_id`, so a producer could write the gap either way. This is older than B-450 and is not about `predicate_modifier`, so it is filed rather than absorbed.

### B-460 — the gcdfo and smn border, in one gcdfo pull request

**Measured 2026-12-23** on gcdfo pull request 93 (`c9fdc7b`) loaded together with smn pull request 37 (`440b175c`), with rdflib. Neither file shows these faults alone.

- gcdfo makes 7 logical statements about terms smn owns that smn does not make, 6 once smn pull request 47 merges, and gives 11 smn terms a second, different definition.
- One of the 7 puts `smn:IndicatorRiver` under `smn:ReportingOrManagementStratum`, an information record, while smn makes it a geographic feature. So a river is also a record. Brett approved the repair in chat on 2026-12-23.
- `gcdfo:ObservedExploitationRate` and `smn:TotalExploitationRate` are both an observed value and a target or limit. smn pull request 47 repairs the cause in smn. The check for it belongs in gcdfo's CI, where both files can be loaded.
- `gcdfo:RelativeSpawnerAbundanceChange`, `gcdfo:RelativeSpawnerAbundanceTrend` and `gcdfo:RelativeSpawnerAbundancePercentile` are each a subclass of the non-relative class. gcdfo pull request 91 repairs that pattern for the count only, so propose the same for these three.

They go in one pull request because each needs smn 0.0.4 as the pin, and each regenerates the same published files.

### B-461 and B-462 — an invented smn or gcdfo term passes strict validation

**Measured 2026-12-23.** `https://w3id.org/smn/ThisTermDoesNotExist` and `https://w3id.org/gcdfo/salmon#ThisTermDoesNotExist` both answer HTTP 200, because each site serves the whole ontology for any name. `verify_sdp_semantic_iris()` in metasalmon, and its metasalmonpy counterpart, accept any status from 200 to 299 (`R/semantic-iri-verification.R`, `semantic_iri_verification.py`), so the check cannot tell a real term from an invented one. metasalmon's own `README.md` shows `https://w3id.org/smn/SpawnerAbundance`, which does not exist.

### B-500 — `metasalmon-skill` does not say that strict validation refuses a term that does not exist

**Read 2026-12-24** in smn-sci-plgn `main` (`ddd2928`). `skills/metasalmon-skill/SKILL.md` says that `require_iris: true` "fails on any remaining `REVIEW:` IRI or placeholder metadata". That is right for 0.6.3, which the skill pins. B-461 makes metasalmon also refuse an smn or gcdfo IRI that is not in the term list that the package ships, and an IRI that spells a real term in another way. The skill's adapter runs metasalmonpy, which does the same only after B-462, so the text can change only for a release of both. B-473 is about the same entry, but it waits for B-48 and B-463 and names only the rule checks. No example in the plugin needs a correction: of the 19 full smn and gcdfo IRIs in its skills, evals and docs, only `smn:SpawnerAbundance` and `smn:UnspawnedEggAdjustment` are not in the list, and `evals/sdp-semantic-review/role-boundaries/cases-v1.json` names both under `proposal_only_iris`, the terms that its replay does not allow as candidates.

### B-501 to B-509, B-520 and B-521 — the work that the rulings of 2026-12-24 leave

[Q48, Q61, Q64, Q74 and Q75](questions.md) hold the rulings. B-501 is the retirement of seven smn terms, beside B-108 for the eighth. B-502 is the snapshot from choice 6 of pull request 321. B-504 and B-505 are the two shared lists and the species table. B-506 is the new definition of `smn:Measurement`, which had no commons card when Brett accepted it.

**B-503 and B-507, read 2026-12-24** on metasalmon `0285bb38` and metasalmonpy `60c2fe0`. No file in `R/` and no module of metasalmonpy reads `owl:deprecated`, so a term that its ontology retires stays in the results of `find_terms()`. The DFO ontology has such terms today. smn has none in release 0.0.5, and gets eight when the pull request of B-232 merges, among them `smn:Characteristic` and `smn:SalmonStockUnit`. Validation gives only a warning for a retired term (B-461), so nothing stops the draft later.

**B-503 and B-507 go before the smn pull request, measured 2026-12-24.** `find_terms()` reads the smn modules from the main branch, so a merge there changes every installed copy of both packages at once, and no release is in between. A reviewer of the branch built the index from it. `find_terms("chum salmon")` as an entity then gives the retired `smn:NCBITaxon_8018` first, with 9.8 against 8.7 for the next, because its new note has the words "chum salmon". Before, the term is not among the 46 results. That is why B-108, B-232 and B-501 wait for both items. One smn pull request will carry all three, with B-237 and B-428. Its work is done on the smn branch `wip/define-and-retire`, so do not start it again. The branch waits for these two items and for commons pull request 82, whose merge commit its definitions cite.

**B-508 and B-509, found in the same review.** Both readers split a Turtle block at each semicolon, also inside quoted text. Of the new definitions, `smn:FishLength` loses all but its comment, and `smn:observedTaxonFamily` and `smn:observedTaxonSpecies` lose the definition. The reader of `docs/smn.owl` returns all three in full. The limit is old, and nothing gets worse, because the three terms had no definition before.

**B-520 and B-521, found by B-462.** Its reviewer compared both packages on more than 2,000 unusual packages. metasalmon passes an invented term in two forms of the ledger, and metasalmonpy passes a real term with a line break at the end of its cell. Measured against metasalmon `efc94cac`.

### B-510 to B-518 — what the review of the ontologies of 2026-12-24 found in the packages and the specification

The review tested both packages on 2026-12-24. Its list also holds the retired terms in the search (B-503, B-507), the `https` form of the QUDT unit addresses, and the shared test packages of S-01. Those are in work on the branches `fix/examples-retired-terms-qudt` and `fix/S-01-conformance-set`, so do not start them again.

**B-510 and B-511, measured 2026-12-25** on metasalmon `74398024` and metasalmonpy `49ea8f3`, with smn `3efeb85`. `find_terms("fork length", role = "property", sources = c("smn", "gcdfo"))` gives `smn:forkLength` first in R, and then `smn:ForkLengthMeasurementFieldMethod`, with `property|constraint|method` as its role hints. In Python `smn:FishForkLengthMeasurementMethod` comes first, before `smn:forkLength`. The cause is the same in both: `.smn_role_flags()` and `_smn_role_flags()` give the property role to each term whose text has a word such as `length`, `weight` or `size`, also when the term is typed as a procedure. The branch for B-503 and B-507 changes the same two files, so these items wait for it.

**B-512, measured 2026-12-25** at the same commits. Each file in `data/` of metasalmonpy that has a namesake in `inst/extdata/` is identical, except `sdp-bundle-manifest.json`, which each package writes for itself. Only the term list has a test for this (B-462). B-438 and B-439 change the NuSEDS tables next. The branch `fix/shared-tables-parity` of metasalmonpy holds this work.

**B-513, measured 2026-12-25.** The term list is built from smn `d2bf2f1` and gcdfo `8dbc76e`. Since then both main branches have changed, but no term was added or retired, so the list is still right. Nothing would have reported a difference. No workflow has a schedule. The branch `fix/term-list-freshness` of metasalmon holds this work. The branch `wip/define-and-retire` of smn retires eight terms that the list calls current.

**B-514 to B-517, the known gaps of the conformance set, read 2026-12-25** on the branches `fix/S-01-conformance-set` (smn-data-pkg `7f2cea7`, metasalmon `6894f0ec`, metasalmonpy `2a6d7e7`). The set has one good package and 28 broken ones. The two packages accept the same two broken ones, and the validator of the specification accepts five others. Each repository lists its own in a file or a test that fails when a gap closes. The items wait for S-01, because the set arrives with it. It has no good package with the licence `OGL-Canada-2.0` yet, and S-01 adds one.

**B-518, from the same review,** measured there on smn-data-pkg `77f889a`, and again 2026-12-25 with both packages. It changes final terms in files that the specification ships, so its pull request is Brett's to merge. The branch `fix/qudt-http-units` holds only the unit addresses.

**smn-data-graph also moves with release 0.6.4.** It is not a member of the hub, so it has no item. Read 2026-12-25 on its `main` (`b854285`), it installs metasalmonpy 0.6.1 by commit, in `pyproject.toml`, `uv.lock`, `.github/workflows/cohort.yml` and `docs/cohort.md`. After the tag, a pull request there moves the commit. If B-439 is in the release, the same pull request deletes the four rows that `crosswalks()` in `pipelines/psf-nuseds-cleaned.py` adds by hand (`Net`, `Fence Count`, `Aerial Survey` and `NO SURVEY`), keeps `MISSING`, and builds the graph again.

### B-624 and B-625 — the older deprecated entry points leave in 0.7.0

The dead-code check of both packages on 2026-12-30 listed seven items that needed a decision, and Brett took its recommendation on each on 2026-12-31. This entry is the one that waits for a release. The session of this entry read everything below on metasalmon `3eb17b48` and metasalmonpy `238212f`.

- **What metasalmon has.** `edh_build_iso19139_xml()` is an alias of `edh_build_hnap_xml()` that has warned since 0.0.22. `create_sdp()` has warned since 0.0.22 on `edh_profile`, `EDH_Profile`, `EDH_profile` and `edh_xml_path`, which it takes through `...`. `validate_semantics()` has warned since 0.0.20 on `entity_defaults` and `vocab_priority`, which it never read. No warning named a release until this entry, and each now names 0.7.0.
- **What metasalmonpy has.** The same names with no warning. `edh_build_iso19139_xml()` is the function that builds the XML there, and `edh_build_hnap_xml()` calls it. `create_salmon_datapackage_from_data()` follows `edh_profile` and `edh_xml_path`, so it can still write `metadata-iso19139.xml`. Row 71 of both parity registers records the difference.
- **Why 0.7.0.** That release already breaks the interface by removing the model call (B-329, B-330). Removing an exported function and arguments of `create_sdp()` in a patch release would break the signature contract of `AGENTS.md` for no gain.
- **Who uses them.** A search of the 15 other repositories of the project on 2026-12-31 found none of the names. The same search found `create_sdp` and `validate_semantics` in `smn-sci-plgn`, so it could see.
- **Open for Brett in B-625.** Python users have had no warning. Whether metasalmonpy ships a release with warnings before it removes them is his decision, as the notice before B-329 is.

### B-606 to B-622 — what a fuzz of both packages found on 2026-12-30

Brett asked for a fuzz of both packages, which is a test with many random inputs. The session of this entry wrote a generator of random tables and queries and ran it on metasalmon `c910853e` and metasalmonpy `49ea8f3`, and on the tips of the open pull requests #345, #346, #144 and #145. It ran about 5,500 random tables through `infer_dictionary()`, `apply_salmon_dictionary()`, `create_sdp()`, the validator, the reader and a rewrite in Python, 1,800 in R, 3,000 queries through `find_terms()` in each, and 2,500 tables through `suggest_semantics()` with an injected `search_fn`. It wrote 1,300 of the tables to a file and ran the same tables in both packages. Every package that one validator accepted, the other accepted too. The generator is not in a repository: it left out the inputs of B-540, B-544, B-545, B-583 and B-592, which are filed, so that new faults showed.

- **B-606.** metasalmonpy chose the columns for the temporal coverage by name, with `date|time|timestamp|dtt|obsdate|survey|year`, and read each as text with `pd.to_datetime()`. So `survey_count` with 1200 and 1500 gave a coverage of the years 1200 to 1500, `survey_area_m2` with 1200.5 gave May 1200, a `sample_time` of "12:30" gave the day of the run, and a `survey_depth` of -110.3 stopped `create_sdp()` with "year -110 is out of range". Text with the offsets -08:00 and -07:00 stopped it with "Mixed timezones detected", and a column of bytes with `UnicodeDecodeError`. 27 of the 1,300 shared tables stopped in Python for the negative number alone, and none in R. The repair reads a date or datetime column, and five spellings of a date in text.
- **B-607.** metasalmon tried `as.Date(values, format = NULL)` first, which stops with "invalid 'format' argument" for every input, and the error was caught. So `obs_date` with "2001-05-06" as text gave no coverage at all. `%Y/%m/%d` read "25/12/2001" as 20 December of the year 25, `%d-%b-%y` read "5-jun-2001" as 2020, and `%b` is the month name of the locale. The repair is the rule of B-606: `2001-05-06`, `05/06/2001` with the month first, `2001/05/06`, `06-May-2001` and `06-May-01`, each at the start of the value, with English month names in any case. A day-first date is not read, because 03/04/2001 could be either.
- **B-615 and B-622** were the cost of B-606 and B-607. A `year` column of whole numbers gave 1 January of the first and last year in metasalmonpy, and nothing in metasalmon; after those two repairs it gave nothing in both, because the name test cannot tell `year` from `yearly_catch`. Brett ruled on 2026-12-30: "Yes, a column of year numbers can set start and end date." Both packages now read a year column for a table that has no date to read. A year column has a name with the word `year`, `years`, `yr` or `yrs`, or a word that ends in `year`; values that are all whole numbers from 1800 to 2500; and the role `temporal` from `infer_column_role()`. So `year`, `BROOD_YEAR`, `brood_yr` and `broodyear` are year columns, and `yearly_catch`, `catch`, `year_id`, `process_year` and `BY` are not. The earliest year gives its 1 January and the latest its 31 December; the end of the last year is the session's reading of the ruling, where metasalmonpy gave 1 January before. A table that has a date keeps the coverage of its dates, because a year column beside them can be a brood year that reaches outside them.
- **B-608.** `create_sdp()` of metasalmonpy stopped with "boolean value of NA is ambiguous" for a `Float64` or `Float32` column that holds `pd.NA`. `DataFrame.convert_dtypes()` makes such a column from any float column with a missing value. `Int64`, `boolean` and `string` columns with `pd.NA` were written correctly. 41 of 2,500 random tables with all column types stopped here.
- **B-609.** `apply_salmon_dictionary()` of metasalmonpy converted a column declared `boolean` with `astype(bool)`, which asks whether a value is truthy. The text "FALSE" became `True`, as did "false", "no" and "0". A missing value became `False` in a column of objects and `True` in a column of floats. A nullable `boolean` column with `pd.NA` stopped with "cannot convert float NaN to bool". A frame read with `dtype=str` is the likely case, and nothing reported it. The repair reads the spellings that the package reader accepts for a `boolean` column.
- **B-610.** metasalmon converts with `as.logical()`, which reads "TRUE" and "FALSE" correctly and turns every other text into `NA` with no warning. So a column of "yes" and "no" came back all missing, also under `strict = TRUE`, where a number column with such a text stops. The repair reads the spellings of `readr::parse_logical()`, so "1" and "0" are read now, and a present value that is none of them is reported like any other failed conversion.
- **B-611 and B-612.** `suggest_semantics()` with a `search_fn` whose answer has no `source`, `ontology`, `label` or `iri` column stopped with `KeyError: 'ontology'` in metasalmonpy and with "argument 3 is not a vector" from `order()` in metasalmon. Both now name the column. An answer with no `score` column worked and still works.
- **B-613 and B-614.** `find_terms(5)` stopped with "'int' object has no attribute 'lower'" in metasalmonpy and `find_terms(pd.NA)` with "boolean value of NA is ambiguous". `find_terms(NULL)` stopped with "missing value where TRUE/FALSE needed" in metasalmon and `find_terms(c("a", "b"))` with "'length = 2' in coercion to 'logical(1)'". No text query stopped either package in 3,000 tries, with control characters, 300 letters, braces and other scripts among them.
- **B-616** is not repaired. `infer_dictionary()` of metasalmonpy types a text column `datetime` when it mixes "2001-05-06" with "2001-05-06 12:00:00", or a space with a "T" before the time, and types "2020-02-30" `date`. `apply_salmon_dictionary()` with that same dictionary then stops with "Failed to coerce column to datetime". metasalmon types all three `string`. About 1 in 100 random tables.
- **B-617** is not repaired. `create_sdp()` of metasalmon writes a complex column and a raw column as blank fields, types them `string`, and the package validates, so the values are lost with no message. metasalmonpy writes "(1+2j)" and "b'x'". Such columns are rare in real data. B-545 is the same question for list columns.
- **B-618** is not repaired. For a datetime column with a time zone, metasalmonpy takes the local date and metasalmon the UTC date, so the coverage can differ by one day. Neither parity register records it.
- **B-619** is not repaired, and may be as intended. `create_sdp()` writes a package that `validate_salmon_datapackage()` refuses for a number column with `Inf`, a table with no columns, a column whose name is empty or only spaces, a name that starts with a byte order mark, and two names that differ only by spaces around them. The validator names each of these clearly, in both packages. The user is told one step later than is possible. One message is not clear: for two columns with the same name, `create_sdp()` of metasalmon says "Duplicate column names found in dictionary: a", and metasalmonpy says "Cannot construct a Series from a DataFrame".

- **B-620** is not repaired, and the fuzz did not find it: the check of the documentation of the same day did. `find_terms()` of metasalmon returns 15 columns, with `resource_kind` and `type_iris` among them, and gives "Class" for `gcdfo:SpawnerAbundance`. `find_terms()` of metasalmonpy returns 11 columns and neither of the two; this session measured that for "spawner abundance" with smn and gcdfo. The documentation check reported the effect: `write_sdp_semantic_closure()` of metasalmonpy on the bundled Fraser coho gold-standard package, with only `confidence` and `review_rationale` as evidence, drops the smn and gcdfo rows as "incomplete: native_type;resource_kind", and `write_eml_from_sdp()` then refuses. This session did not run that part. The guide of metasalmonpy pull request 146 tells the user to give `resource_kind` in the evidence until this is repaired.

- **B-621** is not repaired. `find_terms("count", role = "unit")` with the default sources returned 206 rows in metasalmonpy, 55 of them an IRI that an earlier row has, and 146 rows with none repeated in metasalmon; both answered from nvs, ols and qudt on 2026-12-30. With `sources` set to smn and gcdfo, metasalmonpy returned 32 rows for the same query, methods such as "Enumeration method" among them and 2 repeated, and metasalmon returned none. 68 of the 3,000 random queries gave a repeated IRI in metasalmonpy, all with the unit role, and none did in metasalmon.

What the fuzz did not reach: the functions that need the network other than `find_terms()` on smn and gcdfo, the EML, KNB and Darwin Core writers, and the model call.

### B-680 to B-686 — seven older faults, found by the reviews of B-514 and B-647

**Measured 2026-12-31** on metasalmon `30bfd027` and metasalmonpy `c6f6063`. None was made by the change under review.

- **B-680 and B-681.** `is_count_like_measurement()` takes each number column for a count when its name, label or description names an organism, such as fish, smolt or spawner. B-440 and B-441 took lengths, weights and other physical quantities out of that rule, and nothing else. So a column that no person would call a count is searched as one, and its unit too:

  | Column | Description | Query of `term_iri` | First `term_iri` in metasalmon |
  |---|---|---|---|
  | `fish_age` | Age of the fish in years | count | `smn:Abundance` |
  | `survival_rate` | Proportion of smolts that return as adults | smolt abundance | `smn:Abundance` |
  | `percent_wild` | Percent of spawners that are wild | spawner abundance | `gcdfo:SpawnerAbundance` |
  | `sex_ratio` | Females per male among the adults | count | `smn:Abundance` |
  | `condition_factor` | Fulton condition factor of the fish | count | `smn:Abundance` |
  | `fecundity` | Eggs per female salmon | count | `smn:Abundance` |
  | `fish_density` | Fish per square metre | count | `smn:Abundance` |
  | `exploitation_rate` | Proportion of the salmon run that was caught | count | the exploitation rate, by the second search of B-601 |

  The unit query is `count` for all eight, and the first `property_iri` is `smn:Abundance`. The queries of the two packages are the same. smn and gcdfo were the sources, and a draft has the `REVIEW:` marker, so a person sees it.
- **B-682 and B-683.** A field entry of an sdp-0.2.0 `datapackage.json` with `custom.iAdopt:methodIri` = `https://example.org/A` and `method_iri` = `https://example.org/B`. `migrate_sdp_methods()` writes A to `tables.csv`, removes both keys and says nothing about B. Two carriers in two files that disagree do stop it. With a blank text in the first key, it moves nothing, and the entry keeps B. Where `custom` is a text or a number, metasalmon stops with "subscript out of bounds", and where the method is `[]`, with "argument is of length zero". metasalmonpy finishes in each of these, and for `[]` it writes the text `[]` as the method of the table.
- **B-684 and B-685.** `smn:MethodScheme` and `smn:SalmonOriginScheme` have the constraint hint. The index gives each `skos:ConceptScheme` the module 07 of the controlled vocabularies, and each term of that module has the hint. The word "origin" in the text of a term gives it too. In metasalmon, a constraint search for "origin" gives `smn:SalmonOriginScheme` 11.05 and `smn:NaturalOrigin` 10.65. In metasalmonpy, a search for "salmon origin" gives the scheme and `smn:SalmonOrigin` the same score, 5.35. A scheme is a list of concepts and constrains nothing. The statistical modifiers of smn have the constraint hint too, and that can be right.
- **B-686.** A row of codes for the column `gear`, which has no row in the dictionary: metasalmonpy stops with "TypeError: boolean value of NA is ambiguous".

### B-672 to B-679 — what the work on B-514, B-605, B-623 and B-651 found on 2026-12-31

This session ran each case itself, on metasalmon `a48fe9b8` or the branch of B-514, and on the branches of B-515 and B-650 in metasalmonpy, with readr 2.2.0, vroom 1.7.1 and pandas 3. None of these faults comes from those branches.

- **B-672 and B-673.** Another program writes a data file with 20,000 rows such as `S1,x\ry,1`, where `\r` is a carriage return in a cell with no quotes. metasalmon gives 20,000 rows, and 5,952 of them are wrong, such as the site `,x`. It has no warning, and `problems()` is empty. readr reads with several threads, and a thread looks for the start of its first row at the next line feed or carriage return, so it can start inside a row. With 1 thread no row is wrong, and a file of 57 MB takes the same time (0.17 s). metasalmonpy gives 40,000 rows, `S1,x` and `y,1`, with no warning: pandas takes the carriage return for the end of a line. In quotes, both packages read the cell right, and both write it in quotes. So this needs a file that another program made. B-672 can go into the batch of B-651, which writes that reader again, when it is claimed.
- **B-674 and B-675.** A field entry of `datapackage.json` has a `title`, and the dictionary has the `column_label`. Seven cases, and the validator of the specification refuses each of them. (1) The label with a space on each side: both packages accept it. (2) The number `1e5` for the cell `1e+05`: metasalmon accepts it, and metasalmonpy refuses it. (3) The number 5 for the cell `5`: both accept it. (4) `true` for the cell `True`: metasalmonpy accepts it, and metasalmon refuses it. (5) `100000.0` for the cell `1e5`: both refuse it. (6) and (7) `[]` and `{}` as the `constraint_iri` of a blank cell: both accept them. Neither package writes such an entry, so a person or another program must have made it. Both packages compare only `required` in `constraints`, and leave an entry of `schema.fields` that is no object out of the comparison. `"resources": 5` stopped `set_sdp_column()` of both packages with a bare error, and B-514 and B-515 repair that. **Measured later on 2026-12-31**, by the reviews of B-514, on 267 packages: a setter of the two packages can find another entry for one `name` in the descriptor. `true` is `TRUE` in metasalmon and `True` in metasalmonpy, `5.0` is `5` and `5.0`, and `1e5` is `1e+05` and `100000.0`. metasalmon finds `recruits` in `[["recruits"]]` and `{"a": "recruits"}`, and metasalmonpy does not. Where one key is in an object twice, metasalmon changes the first and writes the second as `<key>.1`, which validation then refuses, and metasalmonpy keeps the last. A setter of metasalmon also adds `"resources": []` where the key is missing or null, and writes a top level that is an array as an object. metasalmonpy leaves both. Where the `schema` of a resource is a text, a number or a boolean, `set_sdp_table(primary_key = )` of metasalmon writes the old value under the key `1`, and metasalmonpy loses it.
- **B-676 and B-677.** A column `trend` has the definition "Spawner abundance trend". `suggest_semantics()` of both packages gives `gcdfo:SpawnerAbundance` first, and `find_terms()` for that text gives `gcdfo:SpawnerAbundanceTrend` first. A query that names a count of fish becomes "spawner abundance" before the search, so the word "trend" is lost. In metasalmonpy, with B-605, 27 of the 66 smn and gcdfo variables are not first for a column with their own label as its definition and the last word of the label as its name. 26 of the 27 labels have the word "abundance" or "spawner".
- **B-678.** The dictionary of a measurement column `depth` has the description "Missing days were filled with the mean". `suggest_semantics()` of metasalmonpy searches for "depth" in the roles of the column and does not use the description. metasalmon searches for the description. metasalmonpy takes each description that starts with "Missing ", in any letter case, or with `REVIEW:` for a placeholder (`_measurement_description()` in `semantics.py`). The placeholders of both packages have a colon, such as `MISSING DESCRIPTION:`, and metasalmon tests for that. Before work on B-623 started, the session compared 384 targets of columns in both packages, and 6 have another query, all from this cause. No row of the parity registers has it.
- **B-679.** Found while B-623 was written, and older than it. The checks of a semantic bundle ask for evidence in the text of the column before they let an accepted constraint or statistical modifier stand. For a measurement column with no label of its own and no description, metasalmon gives them the name as it is, so `fish_age` has no word "age" (`SEM_CONSTRAINT_EVIDENCE_REQUIRED`) and `meanWeight` has no word "mean" (`SEM_MODIFIER_EVIDENCE_REQUIRED`). metasalmonpy also gives them the `target_query_context`, which is "fish age" and "mean weight", so it finds the evidence. metasalmon records no context for a measurement column. The session recommends the answer of metasalmonpy, because the name does say it. That is a ruling of the maintainer.
- **B-621 is wider.** An entity query gives a repeated IRI too: "Stock Management Unit" with smn and gcdfo gives 4 rows and 3 terms in metasalmonpy, and 25 rows with none repeated in metasalmon. metasalmonpy also searches the first word of each entity query of two or more words, where that word is a capital letter and then lower case. metasalmon does so only for a query of two words where the second is in lower case, such as a species.

### B-667 to B-671 — what the reviews of B-650, B-661 and B-662 found on 2026-12-31

Two agents reviewed the repair of B-650, and two the repairs of B-661 and B-662. None of these faults comes from those repairs. This session or a reviewer ran each case, on metasalmon `d844b1fb` and on the branch of B-650 in metasalmonpy.

- **B-667.** A CSV file in a GitHub repository is `year,count`, `2020,5,`, `2021,7,`: each row has a comma at its end, and the header has none. `read_github_csv()` of metasalmonpy gives `year` the values 5 and 7 and `count` no values, with the years as the names of the rows, and says nothing. This is the fault of B-650 in another reader: `read_github_csv()` calls `pandas.read_csv()` itself and hands it what the caller gives. `read_github_csv_dir()` calls `read_github_csv()`.
- **B-668 and B-669.** A package has two mapping sets, and `metadata/semantic/b.sssom.tsv` is a folder. `write_sdp_sssom(overwrite = TRUE)` replaces `a.sssom.tsv` and then stops: "Could not atomically write" in metasalmon, and `IsADirectoryError` in metasalmonpy. The manifest then has the old checksum of `a.sssom.tsv`. A folder with the name `mapping-sets.json` does the same. Where `metadata` is a link to a folder outside the package, both packages refuse the package, but they make the folder `semantic` out there first.
- **B-670.** With B-650 in place, metasalmonpy stops for a `tables.csv` with a value that has no column. `write_salmon_datapackage(overwrite=True)` over such a package reads the old file too, takes the stop for "no tables", and says nothing. So `data/b.csv` stays in the package, and the new `tables.csv` does not list it. A package that lists `b` with no data and a new `file_name` is accepted, where the writer stops for one that it can read.
- **B-671.** `metadata/methods.csv` has a comma at the end of each row. `read_sdp_methods()` of metasalmonpy gives the last value as `Example Program. 2026.,`, and validation accepts the package. Its reader of the extension files does by intention what readr does, so it is the other half of B-651, whose title names data files and metadata files.
- **B-592 is wider.** `.ms_format_number_token()` gives the shortest text that R reads as the same number. For 22 of 200,000 random numbers between 0 and 1, that text is another number in Python, because `as.numeric()` of R is not exact in the last digit. For 0.031891434880507497 it gives `0.0318914348805075`. The difference is one part in 10^16, so it matters only where two texts are compared.
- **B-627 is wider.** With B-650 in place, a cell with no column in one row of `semantic_suggestions.csv` has the same effect in metasalmonpy as a byte that is not UTF-8: five recorded reasons became "REVIEW REQUIRED", with the warning that no reviewer rationale was recorded.

### B-658 to B-666 — what the reviews of B-580 to B-652 and B-629 found on 2026-12-31

Fable 5.2 agents reviewed two repairs of metasalmon: B-629, and the batch of B-580, B-588, B-633, B-649 and B-652. None of these faults comes from the two repairs. This session ran each case itself, on metasalmon `b47dd822` and metasalmonpy `35b605a`, with readr 2.2.0, vroom 1.7.1 and yaml 2.3.12. The runs of metasalmon are on that commit of `main`. The words "from B-633 on" and "from B-652 on" say what the branch of that batch does, which was not merged on that day.

- **B-658 and B-659.** The header of a mapping set has the line `comment: See issue #12 for details`. Both packages give `See issue`, with no message, and `write_sdp_sssom()` then writes `See issue`. YAML starts a comment at a number sign that has a space before it, so the readers are right and the person loses text. Version 0.6.3 did the same. A stop would refuse files with correct comments, so the repair is a warning. One form differs: metasalmon drops the item `- #3 crew` of a list, and metasalmonpy keeps it.
- **B-660.** Four rare forms. (1) A header has a second `---` line, and metasalmon drops each field below it, with no message; metasalmonpy stops with "expected a 'key: value' mapping entry". (2) A prefix of `curie_map` holds a map or a list, and metasalmon makes prefixes such as `a.b` or `zz1` from it; metasalmonpy stops. (3) `comment: *nowhere` gives the value `_yaml.bad-anchor_` with a warning of R; metasalmonpy keeps `*nowhere`. (4) A value has the character U+0085, which is what the ellipsis of a Windows-1252 file becomes when it is read as Latin-1. metasalmon writes the value in quotes and reads back a space. With no quotes in the file, it stops with "is not valid YAML". metasalmonpy reads the character in both. The two writers give the same bytes, so an escape in the writer changes both.
- **B-661 and B-662.** A person builds a mapping set in memory with `creator_label = c("Ann", "Bob")` and writes it. metasalmon writes `Ann`, and Bob is lost with no message. metasalmonpy writes the text `['Ann', 'Bob']` as one value. A set that was read from a file does not have the fault: both readers accept a list, join its values with a bar (`Ann|Bob`), and write that text back as the same values. So the repair is to accept the vector as the same thing as that text. *(Wider, 2026-12-31, when B-661 was planned; metasalmon `e10ec51f`, metasalmonpy `35b605a`:)* a missing name (`NA`) is written as the text `NA` in metasalmon, and `None`, `nan` or `[]` in metasalmonpy. A field that is not in SSSOM is left out by both with no message. Two values in a field that takes one give a bare error in metasalmon and the text `['One', 'Two']` in metasalmonpy. Both write the files first and read them back after that, so a call that stops, such as one with an empty creator name or a version given as a number, leaves a mapping file and a `mapping-sets.json` that do not validate, also in the place of good ones.
- **B-663 and B-664.** The data file `c.csv` is damaged. With a quote that does not close, metasalmon joins the rest of the file to one cell, so three rows become two, and the warning is "One or more parsing issues", which names no file. For some files with an open quote in the header line, such as `a,b,"c` with no line end, vroom ends the R session, and R cannot catch that. In one set of 12,000 random files, 776 did it. metasalmonpy stops with "EOF inside string starting at row 2", which names no file. With a NUL byte in a cell, metasalmon keeps the text before it, with the same warning, and metasalmonpy keeps the NUL byte in the text and says nothing. For a row with fewer cells than the header, metasalmon gives the same warning, and metasalmonpy gives no warning. A last line that is short and has no line end is still lost in metasalmon in three kinds of file that B-649 does not repair: a compressed file (`c.csv.gz`), a file with a broken quote in its header, and a file whose size is a multiple of 131,071 bytes. That is the block that vroom reads, and the added line end is then the first byte of a new block. metasalmonpy keeps the row in the first and the third. For the second it stops where the quote does not close. For a quote in the middle of a name, such as `n"a,m`, it reads the table, and metasalmon gives a table with no rows and seven columns. The last review of B-649 added two kinds of file, on 2026-12-31. With a line break in a quoted header name, or with white space beside the quotes, a short last line with no line end is lost too. A file with old Mac line ends (a carriage return alone) that ends with one line feed loses its last row, even where that row has all its cells: `a,b`, `1,2` and `3,4` give one row. metasalmon main and release 0.6.3 do the same and say nothing, and metasalmonpy reads both rows. That row is a loss of data, so the item is P2 now.
- **B-665 and B-666.** `data/a.csv` or `metadata/dataset.csv` is saved as Windows-1252, so the reader stops (metasalmon stops for the data file from B-633 on). A person repairs the package from other data with `overwrite = TRUE` and without table `c`. Both packages remove `data/c.csv`, which was good, and say so. No caller could have its rows from the reader. This is the rule of B-652 for one more case. In the other direction, a file stays and no message names it: metasalmon for a package read from `datapackage.json` alone and for the path `data/sub/../c.csv`, and metasalmonpy for the same two and for the `file_name` `c.csv` that it reads from `data/`. metasalmonpy also removes a data file that is not UTF-8 itself, and metasalmon keeps it from B-652 on. With `prune = TRUE` both packages remove each such file, and the maintainer can decide with this item whether a file that is not UTF-8 must stop that call.

### B-649 to B-657 — what the reviews of B-580, B-588 and B-633 found on 2026-12-31

Two Fable 5.2 agents reviewed the repair of B-580, B-588 and B-633. None of these faults comes from that repair. This session ran the cases of B-649 to B-656 itself, on metasalmon `12f3a205` and metasalmonpy `35b605a`, with readr 2.2.0. B-657 has the measurement of the review.

- **B-649.** A data file is `site,kind,count`, `A,x,1.5`, `B,y,2`, `C,z`, and the last line has no line end. `read_salmon_datapackage()` of metasalmon gives two rows and no warning, and a rewrite then deletes the row of site C. With a line end after `C,z` it gives three rows and a warning. A file with a header and only such a row gives a table with no rows. metasalmonpy gives the row, with a missing value for `count`. The cause is readr: it leaves out a last line that has no line end and fewer cells than the header, and `problems()` is empty. The same happens to the metadata files. With a last line `d,b,data/b.csv` in `tables.csv`, the reader gives table `a` only and does not name table `b`. Validation refuses that package only because the dictionary still has a row for `b`. Excel writes each cell and a line end, so this needs a file from a script or a text editor. The repair is to give readr the bytes with a line end after them where there is none.
- **B-650.** A data file of metasalmonpy is `site,count`, `A,5,`, `B,6,`: each row has a comma at its end, and the header has none. `read_salmon_datapackage()` gives `site` the values 5 and 6 and `count` no values, with no warning. The values A and B are gone, and a rewrite keeps the wrong table. Two commas at the end move the values by two columns. Validation finds it only where a code list or a type does not fit. The metadata files have the same fault: with such rows in `tables.csv`, the reader gives no table, and in `column_dictionary.csv` each value is under the wrong name. The cause is pandas: where the rows have more cells than the header, `read_csv()` takes the first cells as the names of the rows. `index_col=False` in `read_sdp_csv()` stops that, and then a cell with a value and no column needs a stop of its own. `read_sdp_csv()` of release 0.6.3 has the same call without it, so the release has the fault.
- **B-651.** metasalmon reads the same file as the values `5,` and `6,` of `count`, with the warning "One or more parsing issues", which names no file. With `C,z,3,9` the value of the last column is `3,9`. Where that last line has no line end, the value is 3 and there is no warning. A column of numbers then fails validation, and a column of text does not.
- **B-652.** `tables.csv` has `d,b,data\b.csv`, as a program on Windows can write it, and the package is read on Linux. The reader does not find the file and warns. The caller takes the row out, because it has no data for it, and writes the package. `data/b.csv` is removed. metasalmon says that `tables.csv` no longer declares it. metasalmonpy removes it too. B-588 repairs the case where another table is written over such a file, and B-542 the case of a row with no `table_id`. The rule of B-588 for the files that the reader holds, `.ms_reader_files()`, answers this one too.
- **B-653.** `Rscript` runs with no `LANG` and no `LC_ALL`, as cron runs it, so the session has the C locale. `read.csv()` of a UTF-8 file gives `Rivière` with no mark of its encoding. `create_sdp()` writes `Rivi<c3><a8>re` into `data/t.csv`, as 14 plain characters, and reports success. `readr::read_csv()` marks its text as UTF-8, and that text is written right. readr converts text with no mark from the encoding of the session, and the C locale has no such byte. B-633 makes the writer stop for bytes that are not UTF-8 there, but these bytes are valid.
- **B-654 and B-655.** With `b.csv` in `tables.csv` and the file at `data/b.csv`, `write_semantic_review_packet()` of metasalmonpy warns that `b.csv` is not a plain file inside the package, and `read_salmon_datapackage()` reads it. With B-580 metasalmon does the same. The packet then lacks the slots of the code values of that table. `.ms_semantic_review_contained_resource()` and its copy in `semantic_review_packet.py` have a rule of their own for the path.
- **B-656.** For the `file_name` `../b.csv`, metasalmonpy looks for `data/../b.csv` and reads `b.csv` beside `metadata/`, with no warning. For `/b.csv` it reads `data/b.csv`. The writer refuses both texts, and validation refuses the package. B-580 gives metasalmon the rule of metasalmonpy for a name with no folder, without these two.
- **B-657.** A list column with a class that has an `as.character()` method passes the test of B-545, and `write_salmon_datapackage()` writes its text. B-633 looks at columns of text and factors, so a byte that is not UTF-8 in such a list column still goes to the data file. No such class is known in salmon data. The repair is to test the bytes of each table after it is rendered, and to look at the cells only to name the place.
- **B-587** has one more case. A data file in UTF-16, as Windows PowerShell 5 writes it, stops `read_salmon_datapackage()` of metasalmon with "embedded nul in string", which names no file. metasalmonpy names it.
- **B-588**, correction: the three `prune = TRUE` packages that the entry of 2026-12-25 names stop since the last version of #339. This session ran the first two on `12f3a205`: the call stops, and no file is changed. The third has a test, "a file is not read where datapackage.json names it with a space that the reader keeps". The four cases with `prune = FALSE` and the id that is not UTF-8 are as the item says.

### B-626 to B-648 — what the reviews of the joined trees found on 2026-12-30

The open pull requests of both packages were put together on one branch each, and five groups of metasalmonpy work were reviewed. No fault below is new in those pull requests. Two agents ran every case on the joined trees, the second one to refute the first, and the texts below have the corrections of the second. The trees were metasalmon `b160e957` and metasalmonpy `17c86b0`.

- **B-626.** A cell of a data file is `"40\n"`: the number 40 and a line break inside the quotes. A spreadsheet makes such a cell when a person types a line break in it. metasalmonpy reads 40 and calls the package valid. metasalmon says "declares value_type 'number' but 1 value did not satisfy it (unparseable as that type)" and gives the whole column as text. It is the same for an integer, a boolean, a date, a datetime and a `code_value` of such a column. No value is wrong, but the two packages give opposite answers on one package. The parsers in `resource_types.py` of metasalmonpy trim with `_TRIM`, which holds the line feed, and readr does not trim it. Of 108 tokens, 53 got another verdict. B-521 was the same fault for an IRI. The repair belongs in `convert_declared_tokens()`: a token that has a line feed at an edge after spaces, tabs and carriage returns are taken away does not parse. That was tried in a private copy. It leaves one difference that a file can show: metasalmon accepts a line break before a date, and the repair refuses it. metasalmonpy 0.6.3 accepts these cells too.
- **B-627.** A person opens `semantic_suggestions.csv` in a spreadsheet program and saves it as Windows-1252. One recorded reason has the name René. `write_sdp_semantic_closure()` of metasalmonpy then reads nothing from the file and does not say so. Each recorded reason becomes `REVIEW REQUIRED: ...`. A term that only the recorded search text finds is reported as an ontology gap: in the test, `ObservedRateOrAbundance` of smn got a row with "Mint the term", although smn has it, and `semantic_vocabulary.csv` had no row for it. With the same file in UTF-8 there was no gap and the reason was kept. `_read_decisions()` in `semantic_closure.py` has `except Exception: return empty`, so it also hides the new error of B-544, which names the file and the cell. The repair is to let that error through, and to give `read_sdp_csv()` the columns that the function uses as `utf8_columns`. metasalmon stops here with "input string 1 is invalid UTF-8", which names no file. That half goes to B-587. The test used an injected search. The function also searches with the name in the address and with the column label, so a false gap needs a term that neither of them finds. A byte in any column of the file, also in `label`, has this effect today.
- **B-628.** `metadata/tables.csv` was saved as Windows-1252 and has the label Français. A person rewrites the package with `write_salmon_datapackage(overwrite=True)` from good frames, which is the way to repair that file. metasalmonpy takes the old file as absent. The data file of a table that the call no longer lists stays in `data/`, with no message. The stops for a table with no data do not work either: with a new `file_name` for such a table, `tables.csv` then names `data/new.csv`, which does not exist, and no row names the file that has the rows. No file is deleted by this. metasalmon reads the ids and the paths and does the same as with UTF-8. `_previous_tables()` in `package_io.py` has `except Exception: return []` around `read_sdp_csv(tables_path)`. The repair is `read_sdp_csv(tables_path, utf8_columns=())`, which reads such a byte as U+FFFD, as line 888 does for `semantic_suggestions.csv`.
- **B-629.** The header of a mapping set has the list `creator_label:` with the entry `- DFO: Pacific Region`. YAML reads that entry as the name `DFO` with the value `Pacific Region`. `read_sssom_mapping_set()` of metasalmon keeps the value only and gives no message, and `write_sdp_sssom()` then writes `#  - Pacific Region`. metasalmonpy gives the whole text. An entry `- Smith:` stops with "creator_label must contain one non-empty value", which does not say what is wrong. On the line of the field name, the same words stop as invalid YAML. On the line below it (`comment:` and then `  DFO: Pacific Region`), both packages keep `Pacific Region` only and say nothing. `.ms_sssom_yaml_slot_values()` in `R/sssom.R` uses `rapply(how = "unlist")`, which goes into the nested value and drops its name. The repair is a stop where an entry of a list is itself a list with names. metasalmon 0.6.3 does this too.
- **B-630.** A person writes `mapping_set_title: Gear: terms` in the header of a mapping set, or `x: urn:smn:` in `curie_map`. YAML does not permit a colon there without quotes, and metasalmon refuses the file with "mapping values are not allowed in this context". metasalmonpy reads the value and says nothing. The value is the one that the person meant, but the file works in one package only. The writer of metasalmonpy puts such a value in quotes, so only a file written by hand has the fault. `_parse_scalar()` in `sssom.py` returns a plain value without a look at its colons. The repair is one check there, after the comment is taken away: a plain value that ends in a colon, or has a colon with a space or a tab after it, fails, and the message says to use quotes. Row 10 of the parity register says that metasalmonpy refuses YAML outside its subset with the same report, and this is a case where it does not.
- **B-631.** A table has an empty `survey_year` in its second row of data, and a count in the same row. metasalmon says "column survey_year, data row(s) 3" and metasalmonpy says "data row(s) 2". The case is `dimensions_define_measure_grain__empty_dimension` of the conformance set. `R/observation-structures.R:842` adds 1 to a number that `which()` counts from 1 already. The other messages of both packages count the rows below the header, for example "row 2 below the header" for text that is not UTF-8, so 2 is the right number. The message has been so since at least 0.6.3, for each such error. The raw-token audit of the EML writer has the same fault for another reason: for a file with the lines `a,b`, `1,2` and `3,4,5`, `.ms_eml_read_raw_csv_tokens()` (`R/eml-export.R:1900`) says "row 3", because `readr::problems()` counts the header, and metasalmonpy says "row 2". The verdict is right in each case, and only the number is wrong. The repair is to remove the `+ 1L` in the first message, and to take 1 from the row of `readr::problems()` in the second.
- **B-632.** `find_terms(factor("escapement"))` of metasalmon stops with "'nzchar()' requires a character vector", `find_terms(Sys.Date())` with "missing value where TRUE/FALSE needed", and `find_terms(as.POSIXct("2026-01-02", tz = "UTC"))` with "character string is not in a standard unambiguous format". No message names the argument `query`. B-614 repaired `NULL`, a vector of several values, a list and an empty vector, and these three kinds were left. `R/term_search.R:352` compares the query with an empty text, which gives `NA` for a date. A factor passes that line and stops at `nzchar()` in `.expand_query()`, line 12, or in `.score_and_rank_terms()` when `expand_query` is `FALSE`. The comparison is the same in 0.6.3. A factor is the likely case: `df$term[1]` is one when a table was read with `stringsAsFactors = TRUE`. metasalmonpy has no fault here. It refuses a pandas `Categorical` with a message that names `query`, and searches a date as `2026-01-02`. The repair is to make text of a factor and a date before that line.
- **B-633.** `read.csv()` of a Windows-1252 file gives the text `Rivi<e8>re` with no mark of its encoding. `write_salmon_datapackage()` of metasalmon writes that byte into `data/t.csv` and reports success. `read_salmon_datapackage()` gives the package back with no message. `validate_salmon_datapackage()` accepts the package when the column is an attribute or an identifier with no code list. When the column has codes, it stops with "input string 2 is invalid UTF-8", which names no file. metasalmonpy refuses the same package in the reader and in the validator, and names the file, the column and the row. The writer calls `.ms_abort_invalid_utf8_arg()` for the four metadata tables (`R/package-helpers.R:145`) and not for the tables of data, and `.ms_read_resource_csv()` has no check, where `.ms_read_metadata_csv()` has one. B-543 repaired the same fault for the metadata.
- **B-634.** Five internal functions of metasalmon have no caller in `R/`. Two lost it after 0.6.3. The repair of B-583 (`5c26af82`) took away the only call of `.ms_numeric_token_precision()` (`R/dictionary-helpers.R:1052`). Commit `c929ca47`, which removed ten other unused definitions, took away the only caller of `.ms_sdp_profile_url()` (`R/schema-helpers.R:8`), and one test still calls it. Three had no caller in 0.6.3 either: `.ms_chat_decomposition_question_groups()`, `.ms_llm_bundle_group_cols()` and `.ms_llm_target_group_cols()`. Two more have no caller in `R/`, but tests need them: `.ms_semantic_review_schema_path()`, with which two tests find the schema, and `.ms_semantic_review_file_error_codes()`, which `test-semantic-review-error-code-guard.R` compares with the code. This changes nothing for a user. Those three are part of the model call that B-329 deletes, so they can wait for it. A check that starts at the exported functions finds all of these in seconds. It has to read default arguments too, because `.ms_code_list_limit()` is used only in two of them, apart from the tests. A comment in `resource_types.py` of metasalmonpy names `.ms_numeric_token_precision()` as its model, and that comment needs a new name when the function goes. A row of the parity register names `_question_groups()` (line 95 of `knowledge/parity-deviations.md`), so that row changes when the function goes.
- **B-635 and B-636.** An address of a vocabulary answers HTTP 200 with something else, such as a sign-in page or the file of the other vocabulary. Since B-524 and B-525 both packages say that the vocabulary was not read, and keep no index and no graph of it. But `fetch_salmon_ontology()` stored the answer in the session file cache, with its `Last-Modified`, before that check. The next request sends the date of the wrong answer. A server whose vocabulary is older answers 304, and the package reads the wrong page again. The session of this entry ran this on 2026-12-30 with a server on its own machine, a wrong answer dated 30 December and the vocabulary dated 1 December. After the server had the vocabulary again, each validation still said that gcdfo was not checked, in both packages. In metasalmon `find_terms()` failed too, with no rows. In metasalmonpy `find_terms()` sends no date, so it gets the vocabulary, and it repairs the copy for validation too.

  The wrong answer also replaces a good copy. A search read gcdfo, then the first validation got the sign-in page, and then the network was lost. Both packages said "using cached copy", and that copy was the sign-in page.

  This needs a wrong answer that has a later date and no ETag, so it is rare. Strict validation of a package that names a method is then refused until a new session starts. The verdict "was not checked" is honest. The code is the store of each 200 answer in `R/ontology_fetch.R` (`.ms_ontology_cache_store()`) and `ontology_fetch.py` (`_store()`), and the check that comes after it in `R/vocabulary-graph.R`, `R/term_search.R:2154` and `:2174`, `vocabulary_graph.py` and `term_search.py:1111` and `:1135`. The repair is to look at the answer before it is stored for these two vocabularies. To mark the stored copy as invalid after a refusal repairs the first part only, because the good copy is gone by then. The test of B-525 uses an answer with an ETag, which has no such fault.
- **B-636.** The entry of B-635 covers both halves. In metasalmonpy only validation is stuck: `_fetch_ontology_text()` in `term_search.py` sends no validator, so `find_terms()` recovers. That function also stores an RDF/XML answer before `_require_vocabulary_document()` looks at it, at lines 1111 and 1135, so a wrong answer to a search replaces a good copy that validation can need.
- **B-637 and B-638.** A table whose `method_iri` is `gcdfo:UnrankedIndexQuality` is refused with "is a Hyatt estimate type, which grades an estimate and does not say how it was made." The refusal is right and the text is not. In the gcdfo file 0.0.10-dev, eight concepts get this message in both packages: `EstimateType`, `Type1` to `Type6` and `UnrankedIndexQuality`. The scheme says that Types 1 to 6 were developed from the Hyatt 1997 key, and each of them cites a DFO draft report of 2026. `UnrankedIndexQuality` cites a DFO summary of 2020 and says that no rating was assigned. The text is in `R/vocabulary-graph.R:284`, in `vocabulary_graph.py:261` and in line 80 of `guides/edh-validation.qmd` of metasalmonpy. It can say "is one of the gcdfo estimate types, which classify the quality of an estimate and not how it was made." No release has the message yet.
- **B-638.** The entry of B-637 covers both halves. In metasalmonpy the guide changes too: line 80 of `guides/edh-validation.qmd` quotes the message.
- **B-639.** When each measurement column has a term, `missing_terms` of metasalmonpy's `validate_semantics()` has no rows and no columns, so `result["missing_terms"][["term_label"]]` stops with a KeyError. metasalmon gives no rows and its five columns. For a column without a term, metasalmonpy makes the proposed label with `str.title()`: `mean_FL` becomes "Mean Fl", `DNA_count` "Dna Count" and `catch_of_age_2` "Catch Of Age 2". metasalmon gives "Mean FL", "DNA Count" and "Catch of Age 2". Of the 111 different column names in the example data and dictionaries of both packages, 18 get another label. All 18 are names in capitals: metasalmon gives "NATURAL ADULT SPAWNERS" and "FULL CU in", and metasalmonpy "Natural Adult Spawners" and "Full Cu In". For such a name neither label is clearly better, and metasalmon keeps an acronym, so metasalmonpy moves. `metadata._to_title_case()` of metasalmonpy already gives the text of metasalmon for all 111. The lines are `validation.py:97` and `:166`, and version 0.6.3 has them too. B-573 changes the same lines, so the two can go together.
- **B-640.** For one gap row sent to gcdfo, `render_ontology_term_request()` words two lines differently in the two packages. metasalmon writes "should any existing terms that should be moved underneath this new proposed term?" and "please specify, EXACT, BROAD, NARROW or RELATED". metasalmonpy writes "should any existing terms be moved underneath this new proposed term?" and "please specify EXACT, BROAD, NARROW or RELATED". The words of metasalmon are those of the issue template of the DFO Salmon Ontology, with its grammar. For a row with a description, the bodies for smn, for a profile and for a skipped row are the same. For a row with no description, metasalmon writes "Curator definition required." and metasalmonpy writes "No additional description captured.", in each scope. A gap row of `write_sdp_semantic_closure()` for a column with a blank description is such a row; a row of `detect_semantic_term_gaps()` always has a text there. A row that a person makes with only the required columns differs in the title too: with the column label "Spawner count" and the column name `SPN_CT`, metasalmon uses the label and metasalmonpy uses the name. The lines are `term_requests.py:811`, `:837`, `:931` and `:934`.
- **B-641 and B-642.** Two rows of a list of proposed terms have the label "Spawner count", which happens when two tables have the same column. The first has no parent and the second has `smn:Abundance`. `deduplicate_proposed_terms()` keeps the first row as it is, so the parent is lost, and `dedup_notes` is blank. A definition that is only in the second row is lost in the same way. With two different parents, the first one stays and nothing names the other. Both packages do this, at `R/term-deduplication.R:100` and `term_deduplication.py:106`, and so does version 0.6.3. It matters more now: until B-559 and B-560, `validate_semantics()` gave every row the same parent, and now a person fills it in. The kept row can take the first value that is not blank. Age and phase variants, such as "Spawner count age 1" and "Spawner count age 2", lose a parent too, but the parent of one variant is not always the parent of the base term, so the items do not ask for that.
- **B-642.** The entry of B-641 covers both halves. The line in metasalmonpy is `term_deduplication.py:106`.
- **B-643.** The conformance set of the specification is copied into both packages, with a manifest that names a commit and a SHA-256. The tests compare the file with the hash beside it, and they check only that the commit has 40 hexadecimal digits. The session of this entry deleted one of the 28 cases from a copy, wrote the new hash into the manifest and set the commit to 40 zeros. All eight tests of `test-sdp-conformance.R` passed (branch at `f10d3c6e`). The real copies are right today: the file at commit `bde0523a` of smn-data-pkg has the hash that both manifests name. The file at a commit never changes, so a wrong copy can come only with a pull request that changes it. For that reason the check belongs in a test, beside the byte comparison of the SDP bundle in `test-schema-helpers.R`, and not in the weekly `term-list-freshness` job, which would report it after the merge. One check in metasalmon is enough, because the parity job of metasalmonpy compares its set and its manifest with metasalmon byte for byte. The item waits for the pull request of S-01 that adds the set.
- **B-644.** `python -m metasalmonpy.scripts.draft_new_term` stops with "the following arguments are required: --parent-iri" when a person names no parent. With `--parent-iri ""` it writes the draft with a blank parent. So it demands a value that it does not need, and it invites a person to guess one. The curator of the ontology chooses the parent, which is the rule of B-559 and B-560, and the issue templates of smn and gcdfo do not mark the parent as required. The line is the `--parent-iri` argument in `scripts/draft_new_term.py`, the same in version 0.6.3, and line 224 of the README shows the option as a part of the command. No test covers the script.
- **B-645 and B-646.** `validate_semantics()` writes `term_type` `skos_concept` in every row of `missing_terms`. It does so for a water temperature, for a count, and for a column whose own `term_type` in the dictionary is `owl_class`. The one measurement term in each of the two shipped example dictionaries is an `owl_class`. Both packages do this, at `R/validation_helpers.R:159` and `validation.py:168`, and version 0.6.3 does too. Brett decides between two answers. The first is a blank, as `suggested_parent_iri` has been since B-559 and B-560: the type of a new term is a decision about meaning, and the curator makes it. A person then fills it in. `deduplicate_proposed_terms()` accepts a blank type already, and a term request leaves the boxes for the type open. The second is to keep the type of the dictionary where it has one, and `skos_concept` as a fixed default where it has none; the help then says that the default says nothing about the column. The session of this entry recommends the first.
- **B-646.** The entry of B-645 covers both halves and the decision. The line in metasalmonpy is `validation.py:168`.
- **B-647 and B-648.** The reviews of B-510 and B-511 found this, and the session of this entry ran it on 2026-12-30 with smn and gcdfo from their addresses. For a measurement column `fork_length` with the label "Fork length" and no description, each of the three suggestions for `constraint_iri` is a method in both packages: `smn:FishForkLengthMeasurementMethod`, `smn:ForkLengthMeasurementFieldMethod` and `smn:ForkLengthMeasurementLabMethod`. With the description "Fork length of the fish", two of the three in metasalmon are methods, and metasalmonpy gives none. A method says how a value was made, and a constraint limits what the value is about. The cause is that the reader of smn gives the constraint role to every term of the module of controlled vocabularies (`is_constraint` in `R/term_search_smn.R` and in `term_search_smn.py`). B-510 and B-511 take the property role from these terms and leave this one. In metasalmon the check of a chosen term refuses a method in that slot. In metasalmonpy it passes, because of B-620.
- **B-648.** The entry of B-647 covers both halves.
- **B-587** has three more cases, measured on 2026-12-30 with the text `Rivi<e8>re`, as `read.csv()` gives it for a Windows-1252 file. First, `set_sdp_dataset()`, `set_sdp_table()`, `set_sdp_column()` and `set_sdp_code()` of metasalmon stop with "input string 1 is invalid UTF-8" and do not name the argument. Second, `create_sdp()` stops with "input string 1 is invalid" for such a `dataset_id` or `table_id`. The values and the column names of the data are in B-633. Third, `write_sdp_semantic_closure()` stops with "input string 1 is invalid UTF-8" when a `search_query` or a `decision_reason` in `semantic_suggestions.csv` is not UTF-8, and names no file. A byte in `label` does not stop it. The error comes from `trimws()` in `.ms_closure_column()`, `R/semantic-closure.R`. metasalmonpy does not stop there and leaves the file out: B-627.
- **B-575** has one more case. metasalmon writes the numeric code 1.4748 into `metadata/codes.csv` as `1.4748000000000001`, and `write_sdp_observation_structures()` then stops with "unregistered code(s) 1.4748", because the code of a `sosa:usedProcedure` column has to be the shortest text of its number. NEWS.md of metasalmon and CHANGELOG.md of metasalmonpy both state that rule, so the rule stays and the writer has to follow it. readr gave 47 of 30,000 random numbers with four decimals such a text.
- **B-593** is wider now. Since B-584, metasalmonpy accepts `9.999999999999998e15`, and it still refuses `9999999999999998`. It also refuses some whole numbers that it wrote itself. `write_salmon_datapackage()` writes 1e23 as `99999999999999991611392`, and validation then says "beyond exact numeric precision". There are two causes in `resource_types.py`. The check compares the power of ten with `log10()`, which rounds up just below a power of ten: 9999999999999998, 1e23, 1e24, 1e28 and 1e29 fail there. And `format_number_token()` uses `Decimal.normalize()`, which rounds to 28 digits, so from 1e28 the text no longer has each digit. Of 2,000 random whole numbers of each length, none was refused with 16 to 28 digits, 1,626 with 29 and 1,998 with 32. `str(int(value))` repairs the second cause only. metasalmon refuses the plain text of metasalmonpy for each number from 23 digits, and for 238 of 300 with 22. Both packages accept Python's own text with an exponent, such as `1e+23`, for each of the 6,306 numbers tried. So the writer should use that text for a whole number of 20 digits or more. Row 36 of the register gives the two texts of 1e23, and row 36 of `PARITY.md` still says that both readers read both forms. Only the writer changes: `format_number_token()` is also the key that codes are compared with, and that key stays plain. Since B-575, metasalmon writes a `code_value` that is a number with its plain text, so its `codes.csv` has `100000000000000000000000` for 1e23 and `1208925819614629200000000` for 2^80. metasalmonpy refuses both in a number column, also as "beyond exact numeric precision" (measured 2026-12-31).
- **B-620** has one more effect. The role check of metasalmonpy reads the types of a term, and `find_terms()` does not return them. So the six methods of smn pass in the constraint slot, where metasalmon gives `SEM_ROLE_TYPE_MISMATCH`, and three gcdfo relations (`hasYearBasis`, `usedProcedure` and `usesObservationProcedure`) pass in all seven slots. The review of B-511 measured this on 222 terms.
- **B-257** is closed. Since B-521, `read_sdp_csv()` of metasalmonpy keeps a line break inside quotes, as readr does, and a test pins it.

### B-544, B-571 and B-587 — what the reviews of the joined tree found on 2026-12-25

Fable 5.2 reviewed the branch `wip/all-open-2026-12-25`, which holds the eight open pull requests of metasalmon (#306, #327, #335, #336, #338, #339, #341 and #342) together. It found no fault in the code between them. The three findings below are older. The session of this entry ran each case itself, on metasalmon `05531b4c` and on the joined branch, with the same result, and on metasalmonpy `fdd1cae`.

- **B-571.** With `options(digits.secs = 6)`, a time also loses millionths of a second, with no warning. Of 2,000 random times with six decimals, `create_sdp()` wrote 1,013 one millionth too low. After two times of reading and writing again, 405 were 2 too low and 225 were 3 too low, and then nothing changed. readr cuts the number and does not round it, so `10:20:30.654321` becomes `10:20:30.654320`, and each file has another checksum. The warning of B-546 does not come, because `.ms_cut_seconds_columns()` accepts a difference of one millionth. The condition of the item covers this already: with bytes that do not depend on the option, the time is written as whole seconds and the warning comes. The severity stays P3, because nobody gets this without the option.
- **B-587** has two more cases. `review_metadata()` stops with "input string 1 is invalid UTF-8" when the `decision_reason` of a rejected suggestion holds such a byte, and with "input string 2 is invalid UTF-8" for one in `table_id` or, by the review, in `decision`. A byte in a label does not stop it, and does not stop `review_semantics()` with the path of the package. For a byte in the `datapackage.json` of a package with no metadata CSVs, `read_salmon_datapackage()` and `validate_salmon_datapackage()` stop with the message of the JSON parser, "lexical error: invalid bytes in UTF8 string", which names no file. The error for a folder entry in `.ms_replace_dir_entries()` shows such a byte with code of its own. After #339 and #342 it can use `.ms_shown_text()`, and that needs no item.
- **B-544** is wider now. metasalmonpy stops with "'utf-8' codec can't decode byte 0xe9 in position 3" for each file of a package, and not only for a metadata CSV: a data file, `datapackage.json` when there are no metadata CSVs, and `semantic_suggestions.csv`, where a byte in a label is sufficient. A data file with French names that was saved as Windows-1252 is the most likely case.

### B-598 to B-605, and B-623 — what a check of metasalmonpy issue 143 found on 2026-12-30

A person with a table of terms and definitions could not get it into a package, and the check of that issue compared how the two packages turn a column into a search. The session of this entry ran everything below on metasalmon `c910853e` and metasalmonpy `49ea8f3`.

- **B-598.** `create_sdp()` of metasalmonpy on new data searched for "MISSING DESCRIPTION: define what 'sex' means in table ...", because it took the description of each controlled column as the query, and always with the role `variable`. metasalmon reads a placeholder as empty, takes the label or the name, and maps words such as species, site, origin, run and gear to short queries in the role that fits. After the repair the two packages gave the same 44 column targets for one set of columns, with and without code lists, apart from B-600.
- **B-599.** `.ms_semantic_discover_targets()` of metasalmon expands `waterbody` to "water body" and then looks for `waterbody`, so three patterns never matched. A `WATERBODY` column was searched as a variable, and as an attribute column not at all. The build script of the Fraser coho example now decides its `WATERBODY` term in the review, where the column has a slot. The term is the one that it had, `dwc:waterBody`, and the package has the same bytes.
- **B-600.** metasalmon leaves out a categorical column that no row of `codes.csv` names, and metasalmonpy searches it. Two tests of metasalmonpy depend on that, so the repair of B-598 kept it.
- **B-601 and B-602.** Both packages search for a measurement column with its description when it has one, and with its label or name only when it does not. The session wrote 37 names with a definition and the right term for each, and searched smn and gcdfo only, because the default outside sources did not answer there. The table counts how often the right term came first.

  | Search text | 25 readable names | 12 abbreviated names, such as `fl` | All 37 |
  |---|---|---|---|
  | Definition only, as now, metasalmonpy | 1 | 7 | 8 |
  | Name only, metasalmonpy | 17 | 0 | 17 |
  | Definition only, as now, metasalmon | 1 | 7 | 8 |
  | Name only, metasalmon | 18 | 0 | 18 |
  | Both, and the match with the best score, metasalmonpy | 14 | 6 | 20 |

  Name only is worse than now for an abbreviated name, because a text such as "fl" or "er" matches inside unrelated labels. The names, the definitions and the right terms are the choice of the session, so the sizes are a guide and not a measurement of real data. Searching both sends twice the searches. The repairs, which are drafts for Brett to accept or refuse, search both for `term_iri` only, because the session did not measure the other fields. A match for the name counts only when its label has a word of the name. An independent check, which wrote 28 more columns, found that without this rule metasalmonpy took a short name inside another word for a match, such as "m" in "Abundance", and lost two right answers. With the repairs the right term came first for 21 of the 37 in metasalmonpy (14 readable, 7 abbreviated) and for 22 in metasalmon (15 and 7), and for 19 and 20 of the 28, where it came first for 7 and 8. No column of either set lost its right term.
- **B-603 and B-604.** The guides of both packages now have a loop over `set_sdp_column()` for this. A function would replace it. Its design waits for the answers to two questions on the issue: whether the table also holds units and codes, and whether it covers more than one data table.
- **B-605.** The independent check of B-602 wrote a third set, of 20 short names. The right term came first for 15 of them in metasalmonpy, where it came first for 14, and for 17 in metasalmon, where it came first for 14. metasalmonpy lost one right answer: `rate`, with the definition "Ocean mortality rate", now gives `ExploitationRate`. With smn and gcdfo only, `find_terms("Ocean mortality rate", role = "variable")` of metasalmonpy scores the gcdfo term with that exact label 3.05, and `find_terms("rate", role = "variable")` scores smn's "Exploitation rate" 5.35. Both have the match type `label`, so an exact label earns nothing more than a partial one. metasalmon still puts `OceanMortalityRate` first.
- **B-623.** The review of metasalmon pull request 346 found this. For a measurement column, `suggest_semantics()` of metasalmonpy records in `target_query_basis` how it made the query, such as `column_context`, `role_shaping` or `aggregation_evidence`. metasalmon records `NA`, except the `definition_and_name` of B-601. The searches are the same, and the difference is older than B-601. No row of the parity registers has it.

### B-591 to B-597 — what the last reviews of B-583, B-475 and B-554 found on 2026-12-25

Fable 5.2 reviewed the repairs of pull request #342 for a fourth and a fifth time. No fault below is new in that pull request. The session of this entry ran the cases again itself, on the branch of #342 and on metasalmonpy `fdd1cae`, where it does not say something else.

- **B-591.** With `options(OutDec = ",")`, `create_sdp()` writes `lon=-123,5..-122,25, lat=49,25..50,5` into `spatial_extent`. No reader gets the numbers back from that, because the comma also divides the two ranges. People with a French or German set-up can have this option. The numbers in the data files are right. Each CSV file also gives the warning "NAs introduced by coercion", which comes from the vroom package. By the measurement of the fifth review, a `component_order` column of numbers with an order of 11 or more is refused when `scipen` is strongly negative too.
- **B-592 and B-593.** Three limits of the number check. metasalmon reads `1d5` as 100000, `1d400` and `1f400` as 1e307 and `1d-400` as 1e-307, and calls the package valid. metasalmonpy refuses each of them. Both packages refuse `9999999999999998`, which each holds exactly. metasalmonpy refuses `9.999999999999998e15` too, and metasalmon accepts it. By the fifth review, the message on an unlisted code can show `0.005754` where the data file has `0.0057540000000000004`.
- **B-594.** The readr package writes some large whole numbers with zeros for the last digits. 268991614435799424 becomes `268991614435799420`, and the check refuses that text, because a tag number must keep each digit. Of 2,000 random numbers of each length, 38 in 100 with 17 digits, 77 in 100 with 18 and 23 in 100 with 19 are refused after a write, and none with 16, 20, 21 or 22. R holds each whole number up to 9007199254740992 exactly, and not each one above it, so a longer tag number belongs in a text column.
- **B-595.** `mapping_set_title: <<étude` is read as `<<` in metasalmon and as `<<étude` in metasalmonpy. The `yaml` package gives metasalmon the short value, so the repair is a check before the parser, or a stop.
- **B-596.** On 2026-12-25 the `check` job failed twice because GitHub answered with HTTP 503 (pull requests #334 and #341). `ms_github_get()` tries four times in about 15 seconds. On #334 the tests at `test-github-helpers.R:438` and `test-schema-helpers.R:242` failed, and on #341 those at `test-github-helpers.R:335` and `:438`. They do not skip in CI on purpose, so only a new run helps. The byte comparison of the SDP bundle, in `test-schema-helpers.R` too, skips a 429 and a 5xx answer already. A repair relaxes a guard, which is class 6 in `HUB.md`.
- **B-597.** A mapping set that declares `smn: https://w3id.org/smn/terms#` gets one finding for each mapping, and each says to correct the spelling of the term. The fault is one wrong prefix. This is from the review of B-554 (#341), and it was not run again. B-555, the metasalmonpy half of B-554, takes the same rule.
- **B-587** now names a number column too: `read_salmon_datapackage()` and `validate_salmon_datapackage()` stop there with "input string 1 is invalid UTF-8", on the branch of #342 and on its base, by the fifth review.

### B-585 to B-590 — what the last reviews of B-538 and B-554 found on 2026-12-25

Fable 5.2 reviewed the repairs of B-538 (pull request #339) for a fifth time, and those of B-554 for the first time. The session of this entry ran every case below itself: metasalmon on main at `62bbba68` and on the branch of #339, metasalmonpy on `fdd1cae`, the head of its pull request #141.

- **B-585.** The other half of B-542. A row of `tables.csv` has `data/b.csv` and no `table_id`. `read_salmon_datapackage()` of metasalmonpy returns the other tables and says nothing about this one. `write_salmon_datapackage(prune=True)` with that result deletes `data/b.csv`, also without a message. When `column_dictionary.csv` is missing too, `prune=False` removes it as well.
- **B-586.** The other half of B-545. metasalmonpy writes a column of lists as `[1, 2]`, one of dicts as `{'a': 1}` and one of bytes as `b'a'`, and reports success. No reader gets the values back from such a cell. metasalmon wrote empty cells, and with #339 it stops.
- **B-587.** `create_sdp()` of metasalmon stops with "input string 2 is invalid UTF-8" when a data value is not UTF-8, and names no table and no column. #339 does not change this. In `ingest_semantic_assessments()`, 28 of the 30 columns of the assessments file do the same, by the measurement of the third review.
- **B-588.** #339 makes `prune = TRUE` stop for a file that was not read. It takes a file for read when any row with a `table_id` lists it, also when the reader did not get its rows from there. Three packages show it. Each has a row with no `table_id` for the file. The second row is `b,data\b.csv` on Linux, or a repeated id of which the caller keeps one row, or the resource in `datapackage.json` has a space at the end of its path. The file is deleted in all three. In the first two, main stops with "subscript out of bounds" and deletes nothing, so #339 is worse than main there. No known tool writes such a package. In the other case of this item, both main and #339 write a new table `b` with a blank `file_name` over `data/b.csv`, although nobody read that file. `prune = TRUE` stops there.
  *(Corrected later on 2026-12-25: #339 now takes a file for read only where the reader holds its rows, so `prune = TRUE` stops in the first three packages. The item keeps the case of `prune = FALSE`. The sixth review added three rare ones. On Linux, a file with the name `data\b.csv` in the root of the package is written to `data/b.csv`, and replaces a file there that nobody read. A `table_id` with a byte that is not UTF-8 makes the rule find nothing, and `prune = TRUE` then deletes the file, on main too. And the reader took the key `nameOld` of a resource for its name, so the rule stopped for a file that was read. #338 repairs that one, so the item does not name it.)*
- **B-589 and B-590.** A package has two mapping sets. A person corrects one and writes it again with `write_sdp_sssom(path, set, overwrite = TRUE)`. Then `mapping-sets.json` lists that one only. The file of the other set stays in `metadata/semantic/`, and nothing reads it any more: strict validation passes with an invented term in it, and `validate_sdp_sssom()` passes too. Both packages do this and neither says so. With the three sets of a real package, one call left a manifest with one set. A guard is easy to add, but someone has to choose whether the call keeps the other sets or stops.

### B-583 and B-584 — a number that readr writes with 17 digits makes a package invalid, measured on 2026-12-25

Found by the third review of B-475 and B-477, and older than that repair: commit `4979b0f7` added the check for release 0.2.0. The session of this entry ran it on metasalmon `ef8bf753` with readr 2.2.0 and vroom 1.7.1, and on metasalmonpy `fdd1cae`, the head of pull request #141.

`readr::write_csv()` writes most numbers with the fewest digits that give the number back. For a few it falls back to 17 digits: 1.4748 becomes `1.4748000000000001`, and 427.7988 becomes `427.79880000000003`. Nothing is lost, because the 17 digits are the text of the same number. But the check of a number column accepts only the shortest text. So `validate_salmon_datapackage()` stops with "beyond exact numeric precision" on a package that `write_salmon_datapackage()` or `create_sdp()` has just written, and `read_salmon_datapackage()` gives the whole column as text. metasalmonpy has the same check, so it refuses the same package. Its own writer never writes the 17 digits.

| Numbers in the column | Refused, for each 1,000 numbers |
|---|---|
| one to three decimals | 0 |
| four decimals | 1.0 to 1.6 |
| five or six decimals | 2.7 to 3.0 |
| ratios of two whole numbers | 1.0 |

One such number is enough to refuse the table. With latitudes of four decimals, 13 of 100 tables with 100 rows are refused, 80 of 100 with 1,000 rows, and every one with 5,000 rows. So a table with coordinates is the common case.

**A second effect, in metasalmon only.** `readr::parse_double()` does not always give the number nearest to the text. After a write and a read, about 13 of 100 computed numbers (ratios and other numbers with 15 to 17 digits) differ from the original in the last digit or digits. Nothing says so. `as.numeric()` is closer and is still wrong for a few texts. `jsonlite::fromJSON()`, which the package imports, gave the same number as Python for each of 188,228 texts.

**The repair.** The reader takes the number nearest to the text. The check then also accepts a text of 16 or 17 digits when the number, written with that many digits, gives the text back. A whole number from 2^53 without an exponent keeps the strict check, because it can be a tag number. This was tried on 320,000 numbers from 1e-280 to 1e280 in eight groups: each was read back exactly. None was refused, except whole numbers above 2^53 that readr writes without an exponent. That reader is also what B-579 needs, so this filing (2026-12-25) took B-477 out of its `blocked_by`. B-477, B-579 and B-583 go in one pull request of metasalmon, because each one changes how a number becomes text. B-584 gets its own in metasalmonpy.

### B-575 to B-582 — what the second reviews of B-475, B-508 and B-538 found on 2026-12-25

Fable 5.2 reviewed the repairs of three groups for a second time. These faults are older than the repairs. The session of this entry ran B-576, B-577, B-578 and B-580 itself, on metasalmon `7a19cd67` and on metasalmonpy `fdd1cae`, the head of pull request #141. For the others it takes the measurements of the reviews.

- **B-575 and B-576.** A `code_value` column of numbers becomes text on its way into `metadata/codes.csv`, and that text is not the one that the data has. metasalmon writes `1e-4`, `5e-5` and `1e15`. metasalmonpy writes Python's own text for a decimal number: `2.0` for 2, `3000000.0` and `5e-05`, while the data file has `2`, `3000000` and `0.00005`. `write_sdp_observation_structures()` then stops with "unregistered code(s)" on a package that the tool wrote itself. A `code_value` column of text works in both.
- **B-577 and B-578.** `apply_salmon_dictionary()` compares the text of a number with `code_value`. metasalmon has `1e+05` for 100000 and `1e-04` for 0.0001. metasalmonpy has `1.0` for 1 in a column of decimals, which pandas makes of whole numbers when one cell is blank. The value becomes missing, and a warning names it as not in the code list.
- **B-579.** `readr::parse_double()` uses the first 18 digit characters of a plain number, and the check of the text uses `as.numeric()`. So metasalmon refuses `100000000000000000000000`, `62041335250251000000000`, `94458879.69341129` and `0.000000035102254482` as codes of a number column, and metasalmonpy accepts them.
- **B-580.** With `escapement.csv` in `tables.csv` and the file at `data/escapement.csv`, metasalmon warns "not found, skipping" and gives the other tables only. `write_salmon_datapackage(prune = TRUE)` with that result deletes `data/escapement.csv`. metasalmonpy reads the file. The repair of B-542, not merged on 2026-12-25, stops `prune = TRUE` only for a row with no `table_id`.
- **B-581 and B-582.** Random correct Turtle, compared with `rdflib`: the splitter cuts an address at a semicolon and a name at an escaped comma, the backslash stays in the address of a name, and with two declarations of one prefix metasalmon takes the first and metasalmonpy the last. In metasalmon, the cut address stops the reader (B-574 has the cause), and `find_terms()` then reads the file at the root of smn. The two packages also differ for a label that ends with a no-break space, and metasalmon differs with the locale for a letter outside ASCII before "scheme". Both packages end a term at a blank line, and at a comment on its own line, so the rest of the term is lost: a definition below such a line comes back empty. No smn module has any of these today, but a person who edits a module can add the last one at any time.

### B-572 to B-574 — what the reviews of B-508 and B-553 left on 2026-12-25

Both repairs stay inside their own item, so these three wait here. The session of this entry ran each one on metasalmon `e980a5e6` and metasalmonpy `fdd1cae`.

- **B-572.** `validate_dictionary()` of metasalmon says "Invalid value_type in rows 1: . " for an empty text, and passes `NA`, also under `require_iris = TRUE`. The path of a CSV file gives `NA` and `read.csv()` gives an empty text, so one file has two results. metasalmonpy reads both as absent since B-124, and gives the reason in a comment in `dictionary.py`. The validation of a package still reports a blank cell there. The message was also written to end with the valid values, and `cli_abort()` never shows them, because they are its second argument.
- **B-573.** With `column_name` 1, 2 and so on, pandas reads the column as integers and `validate_semantics()` stops with "Can only use .str accessor with string values, not integer". A `column_description` of numbers comes back as a number.
- **B-574.** `prefixes[[prefix]]` stops with "subscript out of bounds" for an unknown name, and the line after it expects `NULL`. The search then reads the file at the root of smn, so the effect is small, and no smn module has such a name today.

### B-566 and B-568 to B-571 — what the reviews of three repair groups found on 2026-12-25

Fable 5.2 reviewed the repairs of B-475, B-522 and B-538 and the other items in their groups. These findings are older than the repairs, or are the other half of one. The session of this entry ran B-568, B-569 and B-571 on metasalmon `3424a654` and metasalmonpy `fdd1cae`, measured B-570 on the B-475 branch at `468ad0f7`, and read the code for the others.

- **B-525 and B-528 are wider now.** The repair of B-524, still on its branch, also makes `find_terms()` of metasalmon refuse the file of the other vocabulary, and metasalmonpy still reads that file as the vocabulary. The repair of B-527, on the same branch, makes metasalmon read the file at the root of smn with the reader of a pinned release. `_smn_term_index()` of metasalmonpy reads it with the reader of gcdfo, which finds most roles in statements that only gcdfo makes, so a search for the variable "total length measurement" finds nothing there. This happens only when the modules of smn do not answer.
- **B-566.** A search reads eleven modules of smn. When one address answers HTTP 200 with a web page and the others are correct, `.smn_term_index()` in `R/term_search.R` keeps every index that is not empty, so the index is short, the search reports a success and the index stays for the session. With such an answer for module 02, `smn:TotalLengthMeasurement` is not found. When all eleven answer with a page, the index is empty and the search reads the root file. metasalmonpy does not have the fault: `parse_smn_ttl_modules()` refuses a module with no `@prefix` line and the search then reads the root file, so metasalmon is the side that moves. A module with no smn term is not a sign of the fault, because modules 08 and 09 have none on purpose.
- **B-568 and B-569.** `write_salmon_datapackage()` writes a package whose dictionary has a `categorical` column when `codes` is missing, with no warning. `validate_salmon_datapackage()` then refuses the package under `codes_required_for_categorical_columns`, which is right (B-48). A warning is enough, because a caller can add the codes later.
- **B-570.** `write_sdp_observation_structures()` took 5.8 seconds for 4,000 rows and 28.7 seconds for 16,000 on a computer with a high load. `.ms_check_measure_grain()` makes one JSON text for each row and then compares the key of each grain with the keys of all rows, so the time grows faster than the table. In the review, a table of 100,000 rows did not finish in 12 minutes. metasalmonpy groups the rows in one pass.
- **B-571.** With `options(digits.secs = 3)`, a time is written as `2024-05-01T10:20:30.250Z`, and without the option as `2024-05-01T10:20:30Z`, because readr reads the option. One data frame then has two files and two checksums. The condition keeps the bytes of today without the option.

### B-551 to B-565 — what the review of B-530 and the audit against the field guide found on 2026-12-25

The audit read both packages against the best practices of the ontology field guide. One agent found each gap and a second one tried to refute it. The session of this entry read the code for B-551, B-553, B-554, B-556, B-557 and B-559 and ran B-553.

- **B-551 and B-552.** `suggest_semantics()` turns the word "natural" in a column text into a search for "natural origin" (`R/semantic-suggestions.R`, `semantics.py`), and two tests of metasalmon expect it. NuSEDS natural spawners are fish that spawn in the river, whatever their origin. After B-530 the blank constraint of `NATURAL_SPAWNERS_TOTAL` becomes a target, and the live search offers `smn:NaturalOrigin` for it.
- **B-553.** `validate_semantics(readr::read_csv(path))` stops with "Can't combine `..1` <logical> and `..2` <character>" when `constraint_iri` is blank in every row, because the reader makes that column logical (`dplyr::coalesce()` in `R/validation_helpers.R`). It does so on both Fraser coho dictionaries, and on the small sample as soon as B-530 blanks its one constraint, so B-530 waits for it. The path of the same file passes.
- **B-554 and B-555.** In a copy of the Fraser coho package with an SSSOM mapping, `https://w3id.org/smn/InventedTermXyz` is refused, and `smn:AlsoNoSuch`, a retired term by its short name and the predicate `skos:totallySameMatch` pass with no message. `.ms_sdp_sssom_iri_cells()` keeps full addresses only, on purpose for `verify_sdp_semantic_iris()`.
- **B-556.** No workflow runs `build-shared-vocabulary-terms.py --check`. A pull request can add an invented term to the list and change the checksum, and every test stays green. B-513 compares the list weekly, after the merge.
- **B-557 and B-558.** The success message is "Salmon Data Package validation passed", whether every address was looked up or none.
- **B-559 and B-560.** `validate_semantics()` gives every measurement column without a term the parent `smn:TargetOrLimitRateOrAbundance`. A parent is a decision about meaning, and the owner of the ontology makes it.
- **B-561 and B-562.** `validate_semantics()` accepts `https://w3id.org/smn/NoSuchTerm`, because it reads the spelling of an address only.
- **B-563.** Each parity test skips itself when it does not find metasalmon, and `parity` is a required check.
- **B-564 and B-565.** `metadata/semantic_vocabulary.csv` holds labels and definitions, and not the version that they come from. The search result has it in its `ontology_release` attribute.

B-471 and B-472 now also ask that the variable search finds the three year terms of smn. Four things of the same audit are not items, because each needs a decision of Brett first: whether a package must say which year a year column holds (brood, catch or return), the expected first answers of a fixed set of search questions on the real vocabulary, whether an SSSOM set without an author is a warning, and whether a published package must use a release of the ontologies. An invented QUDT unit also passes, and the line of B-557 will name it as not looked up.

**The shipped term list is out of date since 2026-12-25.** gcdfo pull request 102 retired `AgeBasis`, `AgeDimension`, `AgeNotation` and `BiologicalBenchmarkAndIndicatorScheme`, and the list calls them current, so validation gives no warning for them. No real term is refused. Under Q75 each release builds the list again, so release 0.6.4 closes this.

### B-538 to B-550 — what the review of the package writer found on 2026-12-25

Fable 5.2 reviewed the writer of metasalmon after pull requests #316 and #320, with about 2,700 generated cases, and a second agent reproduced each finding on metasalmon `620dbe27`. metasalmonpy was measured the same day at `d6d751d`. The rules for stopping and keeping files that #316 and #320 added had one fault, the false reason in a message of B-542. Release 0.6.3 has every other fault here except B-548.

- **B-538 and B-539.** In `metadata/tables.csv`, a row that was copied and still has the `table_id` of the first one makes two rows with one id. The reader then returns one table, with the rows of the second file, and the rewrite puts them in the first file and removes the second. The rows of the first file are gone, and the only message says that the second file is not declared any more. Validation refuses such a package, but `README-review.txt` says to rewrite before validating.
- **B-540 and B-541.** In a file with one column, a row with no value is an empty line, and readr and pandas both skip it. metasalmonpy writes `""` for such a row and reads its own files right. It loses the rows of a file that metasalmon wrote.
- **B-542.** `table_meta$table_id == resource_name` is `NA` for the blank row, so the first match is that row and its missing `file_name`. No data is lost: it goes to `data/<table_id>.csv`. Where a file of the user has that name, the writer stops, and says that the `file_name` is blank or outside `data/`, which is not true.
- **B-543 and B-544.** With a Windows-1252 accent in `column_label`, metasalmon writes the byte into `datapackage.json` and says "Created Salmon Data Package". With the accent in `tables.csv` or `dataset.csv` it stops with "input string 1 is invalid UTF-8". metasalmonpy stops in every case, with a codec error that names no file.
- **B-545.** `jsonlite::fromJSON()` gives a list column for a nested array. `readr::write_csv()` writes it as empty cells, and default validation passes the package.
- **B-546 and B-547.** Two detections at .250 and .750 of one second are written as the same time. That the fraction is not written is a decision, which `R/platform-time.R` records. That nobody is told is not.
- **B-548 to B-550.** One missing test, one empty folder, and one difference in letter case, which the final check of B-503 found.

### B-519 and B-522 to B-537 — what the reviews of the merged R code found on 2026-12-25

Fable 5.2 reviewed the R code of pull requests #310, #311, #312, #316 and #321 after they were merged, and a second agent reproduced each finding on metasalmon `74398024`. "New" means that release 0.6.3 does not have the fault.

- **B-522 and B-523, new.** A ledger with one rejected row whose `iri` holds the byte `E9` and one accepted row with an invented smn term passes strict validation, with only a warning that the ledger was not compared. `.ms_semantic_iri_cells()` trims every row and not only the rows it keeps. metasalmonpy passes the same package.
- **B-524 and B-525, new in validation.** With an answer of only an `owl:Ontology` header, both packages stop with "the gcdfo vocabulary was read and does not declare it" for `gcdfo:AerialSurveyCount`, in both modes, and keep the empty graph for the session. smn has published such a file: `docs/releases/0.0.0/smn.owl`. In a search, metasalmon reports success with no rows, as 0.6.3 did. metasalmonpy refuses an empty index there.
- **B-526, new.** `descriptor$temporal` in R answers for any one key that starts with `temporal`. A package with no temporal dates and the key `"temporalCoverage": {"start": "1990", "end": "2020"}` is refused, and the rewrite that the message asks for keeps the key.
- **B-527 and B-528.** The FAQ example with three tables passes no codes. Release 0.6.3 accepted the package that it writes, and validation now refuses it, which is right. A change of `contact_email` is reported as a difference in the column `contact`, which does not exist.
- **B-529, old.** For a label with an accent, text marked latin1 gives another row order and another hash than the same text marked UTF-8. In the C locale the label is written as `<e9>t<e9>`, and validation passes. A file, and text from readr, is safe.
- **B-530 to B-532.** `NATURAL_SPAWNERS_TOTAL` is described as "Estimated total natural-origin spawners" and has the constraint `smn:NaturalOrigin`. NuSEDS counts natural spawners apart from artificial spawners such as broodstock, so the word says where the fish spawn. The decision for the newer example is in `data-raw/fraser_coho_gold_standard.R`. Each change removes a final term, so its pull request is Brett's to merge.
- **B-533 to B-537.** Small faults. The grain check took 7 s at 10,000 rows and 22 s at 20,000 rows on a busy computer. The searches for "method" and "statistical modifier" lead with `smn:MethodDocumentation`, `smn:MethodScheme` and `smn:StatisticalModifierScheme`. In metasalmonpy only the second search does.
- **B-519** is not from these reviews. The conformance set of S-01 has one good package, with another licence.

Two findings have no item. The bare error for a `file_name` that names a folder is recorded in `tests/testthat/test-sdp-rule-dispatch.R` as intended. The bare error for a numeric column of a mapping set is B-474.

### B-463 — the metasalmonpy half of the rule dispatch

**Measured 2026-12-23** on metasalmonpy `5f11c6d`, with the 14 violating packages from metasalmon's `tests/testthat/test-sdp-rule-dispatch.R`. `validate_salmon_datapackage()` there passes the same seven that metasalmon passed before B-48: the three rules with no check, and the four checked in part that #48 above lists. No rule id is dispatched. The other half is B-48.

*The rewrite, measured the same day:* reading the specification's `examples/mixed-grain-example` and writing it back with `overwrite=True` drops the two `metadata/structure/` resources from `datapackage.json`. `validate_salmon_datapackage()` passes before and refuses after: "datapackage.json must declare exactly one resource for metadata/structure/observation_structures.csv". metasalmon's writer did the same until B-48.

### B-473 — `metasalmon-skill` describes strict validation as it was before B-48

**Read 2026-12-23** in smn-sci-plgn `main`. `skills/metasalmon-skill/SKILL.md` says that `require_iris: true` "fails on any remaining `REVIEW:` IRI or placeholder metadata". That is right for 0.6.3, which the skill pins. B-48 adds the specification's other rules, a network need for a package that names a method or a statistical modifier, and a rewrite step after a hand edit. The review steps in `skills/sdp-semantic-review/references/handoff.md` still hold, because `apply_sdp_semantics()` keeps `datapackage.json` in step with the CSVs; this was run in metasalmon on the B-48 branch. B-442 owns the pins for the release that removes the model call, and this item is only about the validation text.

### B-464 — metasalmonpy types a whole measured quantity as a property

**Measured 2026-12-23** on metasalmonpy `5f11c6d` (0.6.3), with the same gcdfo and smn bytes and the same 19 queries as B-119. metasalmonpy does not have B-119's symptom: `_filter_local_index()` keeps only terms whose `is_<role>` flag is set, with no word match, so for gcdfo the two roles share no term on any of the 19 queries.

It has the cause, and the result is the reverse of [Q9](questions.md). `_parse_salmon_rdfxml()` sets `is_property` from `iadoptProperty` alone, so `gcdfo:SpawnerAbundance` is typed as a property and not as a variable. `find_terms("spawner abundance", role="property", sources=["gcdfo"])` returns it, and the same search with `role="variable"` returns six status metrics and never it. "Escapement" and "spawner count" find it only as a property, and find no gcdfo variable at all. The untyped whole quantities, such as `gcdfo:ObservedExploitationRate`, are found for neither role. Relations are offered as properties there too: "catch" gives `smn:catchYear`.

**Retyping is only half of the port.** With `gcdfo:SpawnerAbundance` typed as a variable only, and nothing else changed, the property search for "spawner abundance" with smn and gcdfo leads with `gcdfo:RelativeSpawnerAbundance` and does not offer `smn:Abundance` at all, and "spawner count" finds no property. The four classes that Brett ruled are properties (`gcdfo:SpawnerAbundanceTrend`, `gcdfo:SpawnerAbundanceChange`, `gcdfo:SpawnerAbundancePercentile` and `gcdfo:RelativeSpawnerAbundance`) are typed as properties there today, and must stay so. "Trend", "percent change" and "percentile" lead with the class of their metric there today, as they do in metasalmon, so a lower rank for the four applies only to a query about a count of fish.

This is an owed port of B-119 under the mirror contract, not a deliberate difference, so it has no parity row.

### B-465 and B-466 — a missing `mapping_cardinality` is refused in memory

**Measured 2026-12-23** on metasalmon `7e467deb`, with a synthetic one-row set that is read from a file and then edited in memory. With `NA` in `predicate_modifier` or `mapping_date`, `write_sdp_sssom()` writes the set. With `NA` in `mapping_cardinality`, it stops with "SSSOM mapping_cardinality contains an invalid value". The cause is `nzchar(NA)`, which is `TRUE` in R, so the enum check in `R/sssom.R` reads `NA` as a value. metasalmonpy's `sssom.py` refuses `None` there on purpose, with a comment that names the R behaviour. A set read from a file is not affected, because an empty cell is read as `""`. It is older than B-452, whose review found it.

### B-467 and B-468 — a property search that matches nothing leads with an unrelated term

**Measured 2026-12-23** on the B-119 branch (`6d19ea19`), with live smn and gcdfo. A property search for "catch", "escapement", "recruits", "survival", "mortality rate" or "exploitation rate" leads with `smn:Life-HistoryCharacteristic` (6.45). `smn:Abundance`, the right property for the first three, is tenth in each list (5.65). `create_sdp()` drafts that first term for `escapement`, `exploitation_rate`, `mortality_rate` and `survival_rate` columns, behind the `REVIEW:` marker.

Two steps cause it. The search also tries "<query> measurement" (`R/term_search.R`), and `.smn_index_row()` puts the module name `02-observation-measurement` in the search text of each term that the module reader gives it, so the added word matches the whole module. The release reader has no module name to give, so a fix there touches one reader. B-119 made it visible: before, a whole measured quantity such as `smn:CatchAbundance` led these lists, and it was wrong there too.

No small change fixes it. Without the module name in the search text, `smn:TotalLengthMeasurement` leads with the same score. Without the added word, the search finds nothing for catch, escapement and recruits. A fix has to connect a count of fish with `smn:Abundance`.

smn has no characteristic for a rate or a survival, so for the other three queries the right result today is no candidate. That is an ontology gap. `concepts/exploitation-rate.md` in salmon-knowledge-commons (read at `1db51e4`) does not record it, and no other card there was found that does, so B-467 owes the gap record.

metasalmonpy 0.6.3 has a different symptom. With the same sources, "catch" gives only `smn:catchYear`, "escapement" gives only `gcdfo:SpawnerAbundance` (B-464), and the other four queries give no property.

### B-471 and B-472 — a datatype property in smn has no resource kind

**Measured 2026-12-23** on metasalmon `7e467deb` with the live smn modules. `.smn_resource_kind()` (`R/term_search_smn.R`) looks for a type that ends in `owl#DataProperty`. OWL's name is `owl:DatatypeProperty`, so `smn:broodYear`, `smn:catchYear` and `smn:returnYear` have `NA` as their resource kind. metasalmonpy's `_smn_resource_kind()` (`term_search_smn.py`) has the same line. The effect is small: B-119 left these relations out of the property search by reading their type as well as their kind. Found by the B-119 worker and confirmed by `claude-review` on pull request 311.

### B-474 to B-482 — found beside the metasalmonpy ports of B-452, B-48 and B-119

**Measured 2026-12-23** on metasalmon `8143c8e2` and on the metasalmonpy branches of B-463 and B-464. All are older than those ports except where a line says otherwise.

- **B-474.** `write_sdp_sssom()` on a set built in memory: a filled numeric or Date optional column stops with "non-character argument", from `strsplit()` in the `sssom:NoTermFound` check of `R/sssom.R`. A factor stops in `nzchar()`. A numeric `NaN` is written as the text `NaN`, which also keeps the column. metasalmonpy writes an empty cell, and the recommendation is that R moves.
- **B-475.** `yaml::yaml.load()` in `R/sssom.R` reads an unquoted `1.10` as a number, so the `.sssom.tsv` file and `mapping-sets.json` say `1.1`, and `2026.10` becomes `2026.1`. metasalmonpy reads the same file as the text `1.10` and `2026.10`.
- **B-476.** `validate_salmon_datapackage()` stops with internal R errors when `datapackage.json`, its `resources` or an entry of `resources` is a bare value, because `.ms_collect_composite_hint_values()` indexes it before the descriptor check reads it. A `tables.csv` with no `file_name` column stops with "missing value where TRUE/FALSE needed". `$` matches a key partially, so `licensesX` is read as `licenses`. It has one more way in, measured on 2026-12-31: strict validation of a package with structure files stops with "subscript out of bounds" where an entry of `resources` is a text, a number or a boolean. metasalmonpy reports it.
- **B-477.** `.ms_sdp_observation_typed_character()` uses `as.character()`, which gives `1e+05` for 100000, so the code is reported as not registered.
- **B-478.** `.count_like_query_bonus()` (`R/term_search.R`) scores every source. With the default sources ZOOMA's "foam row count" leads the property search for "spawner count", above `smn:Abundance`. A drafted spawner count is not affected. metasalmonpy limits the bonus to smn and gcdfo from B-464.
- **B-479 and B-480.** Both packages search `spawner_abundance_trend` and `relative_spawner_abundance` as "spawner abundance", so the first draft is `gcdfo:SpawnerAbundance`, behind the `REVIEW:` marker.
- **B-481.** Excel's "CSV UTF-8" adds a byte-order mark. metasalmonpy reads `tables.csv` with one, but refuses `observation_structures.csv`: "does not have the exact SDP schema". `set_sdp_dataset()` stops on one in `datapackage.json`, which validation accepts.
- **B-482.** An added `1e400` is rewritten as `Infinity`, which the reader refuses; this one is new in B-463, which is the first to keep added keys. A float data column is written `1` and its float codes `1.0`, so a package that declares the column `string` is refused.

### B-483 — a rewrite deletes the data of one of two tables

**Measured 2026-12-23** on metasalmon `8143c8e2`, and the same on metasalmonpy `7dac24f`. A package whose `tables.csv` names `2019/sites.csv` and `2020/sites.csv` passes validation. `.ms_force_data_subdir()` (`R/package-helpers.R`) turns both into `data/sites.csv`, so reading the package and writing it back with `overwrite = TRUE` keeps only the second table and deletes both original files. The one message says that they are "no longer declared". The writer has always done this, but since B-48 strict validation tells a person who edited a CSV to do exactly this rewrite. metasalmonpy stops first, from B-463. A table at `data/sites.csv` and one at `2020/sites.csv` collide too. Files at `data/2019/sites.csv` and `data/2020/sites.csv` are safe.

Beside it: `set_sdp_column(required = 1)` writes `1` in `column_dictionary.csv`, and the next read takes that for "not required" without a message. Found by the review of the metasalmonpy half of B-48.

### B-496 to B-499 — the work that Brett approved after B-484 to B-493, and the pins that release 0.6.4 makes stale

**Recorded 2026-12-24.** Brett answered four questions in chat with "yes to all four": B-494, B-495, a permanent macOS run in both repositories, and release 0.6.4 of both packages.

- **B-496** is the metasalmonpy half of B-494 and B-495. The measurements under those two were made in both packages.
- **B-497 and B-498.** Every CI job of both packages runs on Linux, whose file system respects case. B-484 and B-488, each a P1 loss of data on macOS, passed all of them. The fixes were run on macOS once, by hand, from a temporary branch. Their tests use the answer of a stand-in on Linux, which says nothing about a real disk.
- **B-499.** Measured on smn-sci-plgn `ddd2928` (its `v0.2.1`): its skills name 0.6.3 31 times, among them five `metasalmonpy@v0.6.3` pins and three `metasalmon@v0.6.3` pins. Release 0.6.4 replaces that version, and it stops the losses of data of B-484 to B-496.

### B-488 to B-495 — more ways a write loses data, found by the review of B-484 to B-487

**Measured 2026-12-24** on metasalmon `4d679da2` and metasalmonpy `851d382`, with a package of two small tables, `a` and `b`, on Linux. All are older than the fixes of B-484 to B-487.

- **B-488 and B-489** are the metasalmonpy halves of B-484, and of B-485 to B-487. With `data/.` as a `file_name` and `prune=True`, metasalmonpy also empties the package (8 files to 0), so B-489 has a half of B-486 too. It also puts a table with the `table_id` `raw/x` and no `file_name` at `data/x.csv`, where metasalmon writes `data/raw/x.csv`.
- **B-490.** `unlink()` in R reads `[`, `*` and `?` as wildcards. A table that moves from `data/catch[1].csv` to `data/catch1.csv` loses the file that was just written, and the old one stays. With two packages side by side in `pkg1` and `pkg[1]`, a rewrite of `pkg[1]` with `prune = TRUE` takes `pkg1` from 9 files to 0 and prunes nothing in `pkg[1]`. The writer reports success each time. metasalmonpy is correct.
- **B-491.** `write_salmon_datapackage()` with `path="."`, which is the default, stops with "Atomic SDP metadata directory  does not exist." With `prune=True` it stops with the same message after it has deleted all 8 files. `os.path.dirname("datapackage.json")` is an empty text, and the writer asks whether that is a folder. metasalmon is correct.
- **B-492 and B-493.** After a read, a call with the data of `a` only, the unchanged `tables` and `overwrite = TRUE` deletes `data/b.csv`, with the message "Removed data resource no longer declared", although the new `tables.csv` still lists it. A space in a `table_id` of `tables` has the same effect, because the writer then skips the table. With `a` at `raw/b.csv`, `data/b.csv` holds the rows of `a`. Both packages do this.
- **B-494.** `prune = TRUE` deletes first and installs after that, so each cause of a failed install empties the package. B-486 closes one cause. Two that stay are a table at `data/b.csv` with another at `data/b.csv/a.csv`, in both packages, and a file name of 300 characters, in metasalmon. A comment in each writer calls the order deliberate, so this one needs Brett's decision.
- **B-495.** On a FUSE mount that ignores case, a move from `data/Sub/a.csv` to `data/sub/a.csv` keeps the data once B-484 is fixed, but the folder on disk is still `Sub`. Validation passes there. A copy on a disk that respects case fails with "could not be loaded". Both packages do this. Not run on macOS or Windows itself.

### B-484 to B-487 — four ways a write loses or hides data, found by the review of B-463 and B-483

**Measured 2026-12-23** on metasalmon `aae37818` and metasalmonpy `91ee546`, with a package of two small tables, `s1` and `s2`. All four are older than those items.

- **B-484.** This one needs a file system that ignores case, which is the default on macOS and Windows. Reading a package, changing `file_name` from `data/s1.csv` to `data/S1.csv` and writing it back with `overwrite = TRUE` leaves only `s2.csv` in `data/`. The writer installs `data/S1.csv`, takes `data/s1.csv` for a file that is no longer declared, and deletes it, and the two are one file. The one message says "Removed data resource no longer declared". Two tables at `data/a.csv` and `data/A.csv` are both written there, so the first holds the rows of the second, and the check that B-483 added does not see it. Validation then refuses both packages in the default mode, but the data is gone. *(Correction, 2026-12-24: it refuses the second only where the two tables have different columns or codes. Two tables with one numeric column `n` each became one file, and validation accepted the package.)* metasalmonpy does the same in both cases. Run on Linux through a FUSE mount that ignores case, and not on macOS or Windows itself. On a mount that respects case, no data is lost. The metasalmonpy half is B-488.
- **B-485.** A package whose `tables.csv` names `raw/s1.csv`, with a file of the person's own at `data/s1.csv` that `tables.csv` does not list. After a read and a rewrite, `data/s1.csv` holds the table, and the person's file is gone. The message names only `raw/s1.csv`. metasalmonpy does the same. `vignettes/post-review-package-publication.Rmd` says that the file is replaced. The metasalmonpy half is B-489, which also has those of B-486 and B-487.
- **B-486.** With `file_name` set to `data/s1/`, `overwrite = TRUE` and `prune = TRUE`, the writer stops with "Could not atomically install SDP metadata file", and the package folder holds no files. Without `prune`, it stops with the same message and every file stays. metasalmonpy stops first with "Resource file_name must name a file.", and changes nothing in either case. **Measured 2026-12-24:** with `data/.` and `prune=True`, metasalmonpy also empties the package.
- **B-487.** With `"s1 "` for `s1` as the `table_id` of a dictionary built in memory, or `"d "` for `d` as its `dataset_id`, the resource `s1` in `datapackage.json` lists no columns, and the writer says nothing. Default validation warns, `require_iris = TRUE` refuses, and one read and rewrite repairs it. A space in `column_name` does no harm. Neither does a space typed into `column_dictionary.csv`, because the reader trims it. metasalmonpy does the same.
