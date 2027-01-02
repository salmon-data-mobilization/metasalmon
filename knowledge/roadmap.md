---
type: InformationObject
title: "ROADMAP — salmon data ecosystem hub"
description: "The single sequencing authority for metasalmon and the salmon data ecosystem: what next, in what order, blocked by what — plus the cross-repo release index."
status: draft
tags: [roadmap, sequencing, releases]
psc:
  id: metasalmon:roadmap
  contexts: [metasalmon:context:hub-coordination]
---

# ROADMAP — salmon data ecosystem hub

**This is the single sequencing document for metasalmon and the salmon-data
ecosystem around it** — the coordinating hub for the repos in the
[domain card](domains/salmon-data-ecosystem.md), whose member count and member
list are generated from `members:` in `queue/config.yaml`, their single source.

The membership test was ruled 2026-08-24 (Brett). *(A generated member-count
block stood here from 2026-09-09 as the proof of the mechanism, beside prose
that still restated the count by hand. It retired on 2026-11-24, as its own
condition said it would, when no prose in this bundle restated the count any
more: the count and the list now render together in the domain card, and
lint's `member-count-in-prose` rule catches the shapes a hand-written count has
taken, within the scope the domain card states.)*

It answers *what order, what blocks what, and what is the current state*, and it
carries the cross-repo **release index**. It deliberately does **not** carry
design detail: every stream links to a sequence card under `sequences/` and
every sequence card links to an execplan under `plans/` before implementation
starts.

Undated on purpose. Dated documents accumulate and then compete for authority.

## How to use this bundle

| Document type | Answers | Lives at | Dated |
|---|---|---|---|
| **This roadmap card** | What next, in what order, blocked by what; current releases | `knowledge/roadmap.md` | No — edited in place |
| **Sequence card** | One stream's scope, dependencies, and status | `knowledge/sequences/` | No — edited in place |
| **Execplan** | How to do one stream, in detail | `knowledge/plans/` | Yes — a record of a decision at a time |
| **Backlog** | The evidence for defects found before 2027-01-01 | [backlog.md](backlog.md) | No — closed to new entries |

Rules that keep this from decaying:

- A stream **must** link to an execplan before implementation starts.
- When a stream ships, record the outcome in its sequence card in one or two
  lines and leave the detail in the execplan. Do not grow cards with narrative.
- Item numbers (`#43`, `#48`, …) always refer to [backlog.md](backlog.md).
- **Release-index refresh:** other agents release in sibling repos without
  writing here, so any agent touching this bundle checks the index below
  against the repos' own version sources and fixes drift.
- **Mirror rule:** metasalmonpy mirrors metasalmon — same functionality, same
  version numbers, bumped only when parity actually lands. Stated firmly in
  both repos' `AGENTS.md`. **Both packages read 0.6.4 for the joint patch, so
  no window is open.** The bumps merge Python first. The `0.4.0→0.5.0`
  window metasalmon's `v0.5.0` opened on
  2026-08-25 closed in two halves: **B-126** ported the S5 behaviour
  (metasalmonpy pull request #28) and **B-153** wrote the documentation half and
  moved the number. The catch-up stream
  [S10](sequences/s10-metasalmonpy-parity.md) is still **done** — that window was
  not its tail. It was the first window opened by *new* work under the rule
  rather than by an old backlog, exactly the state the 2026-08-24 entry predicted
  when it said parity decays with the next change, and it was owed as an S5 port
  rather than an S10 rung. metasalmonpy's tree read 0.5.0 from 2026-09-16, and
  measured 2026-09-24 its newest tag was `v0.5.0`, made that day on the bump
  merge `67fb486` with a GitHub Release.
  **Amended 2026-08-17 (Brett):
  the mirror is not automatically the follower** — *"don't just make things
  match metasalmon; if the Python implementation got it right, then update
  metasalmon."* Mirroring keeps the two the same and says nothing about which
  is correct, so each divergence is a question about which side is right, and
  R changing is a normal answer rather than an exception. See
  [parity-deviations](parity-deviations.md) row 32 for the first application.
- **Domain allowlist:** the generated member list in the
  [domain card](domains/salmon-data-ecosystem.md) is exhaustive, and its source
  is `members:` in `queue/config.yaml`. **The
  membership test, ruled 2026-08-24 (Brett): a repository is a member when this
  hub sequences that repository's work.** That is the domain card's test, and it
  is now the only one — the competing *input* test this card used to state ("a
  repository joins when its output is an input to this pipeline") is **deleted**,
  which is what [OD-1](#od-1--which-membership-test-governs-and-is-salmon-data-standards-workshop-the-eighth-member)'s
  retirement condition required. Under it, `salmon-data-standards-workshop` is
  the eighth member (this hub sequences its rebuild as S4),
  `salmon-science-foundry` is the ninth (admitted 2026-09-05 on Brett's Q19
  ruling, because this hub sequences its work as S14), and
  `salmon-knowledge-commons`'s 2026-08-17 admission is restated in sequencing
  terms in the domain card rather than re-opened. Shared tools, hyperlinks,
  consumed artifacts, transitive dependencies, and a shared GitHub organization
  do not add a repository to this hub, and neither does being consumed by it or
  consuming it.
- **External-edge rule:** an external repository appears here only as a typed
  dependency edge naming its owner, required artifact or gate, owning plan, and
  observation date. Its tasks, priorities, status, branches, approvals, and
  releases remain in its owning plan and never enter this roadmap or release
  index.

### Planning state lives in the queue, not in this card

Ruled 2026-09-05 (Brett, R9) and simplified 2026-09-09 (R12): planning state is
one YAML file per work item, and those files live in `queue/` at the repository
root, alongside `queue/config.yaml` and `queue/README.md`. They are deliberately
outside this bundle, for two reasons that point the same way: the OKF validator
fails closed on a non-Markdown file inside a bundle, and operational state
belongs with the system that owns it rather than with the knowledge that
describes it.

What that means for this card. **A card restating queue state is a defect, and
the card is the wrong copy.** Status, blocked-by, severity, claimed or not, and
what is waiting on Brett all have one home in an item file; where this card
still restates one of them, it is prose awaiting a generated block, not a second
answer. The claim protocol, the states, and the authorization register are in
`HUB.md` at the repository root, which is the single policy copy; `queue/README.md`
explains what the queue is. Neither is linked from here: the bundle check reports
a Markdown link whose target is not in the bundle, this bundle is held at zero
warnings, so both are named in backticks as prose and found by path.

An item may also carry a `venue` field saying whether the work is best done in
Claude Science or in Claude Code. It is advice and never a gate: nothing reads
it, and no check enforces it, because a field that blocks work is a field that
gets faked. *Retires when:* a season passes in which the field stops changing a
decision, at which point it is deleted rather than maintained.

### Cross-program authority boundary

- Brett HQ's canonical Semantic PSC Data System Roadmap controls program
  strategy and activation. A roadmap or ExecPlan in this bundle cannot activate
  a PSC implementation child or confer scientific approval.
- PSC draft GitLab
  [MR !5](https://gitlab.com/pacific-salmon-commission/psc-data-systems/psc-salmon-vocabularies/-/merge_requests/5)
  is the repository-scoped FAIR mapping-product dependency specification. The
  released mapping products and decisions remain authoritative in their owning
  semantic-asset repository, not here.
- This hub retains technical sequencing, mirror coordination, and the release
  index for the ecosystem's member repositories. The bounded consumer plan is
  [governed mapping products](plans/2026-08-14-governed-mapping-products.md).
- Brett will coordinate identification of the competent CTC/domain and
  application authorities; that coordination is not their approval. Until
  holders and instruments are recorded, stable/domain-approved mapping meaning
  and output-changing application policy remain blocked.

External dependency edges are deliberately sparse. `Observed` records when the
edge contract was checked, not the external repository's implementation or
approval status.

| External repository | Edge type | Owner | Required artifact or gate consumed by this hub | Owning plan | Observed |
|---|---|---|---|---|---|
| `brett-hq` | Program-activation gate | Brett HQ planning authority | Attributable activation for a named implementation child; HQ remains authoritative for whether the gate is satisfied | `brett-hq/roadmaps/semantic-psc-data-system-roadmap.md` | 2026-08-15 |
| `psc-data-systems` | Validation-tool dependency | P06 and repository maintainers | The PSC OKF profile and `psc-okf` capture-tier validator used to check this bundle; neither is mapping authority | `brett-hq/projects/P06-psc-scientific-data-system-map/project.md` and the repository-local OKF plan | 2026-08-15 |
| `psc-data-systems-site` | Documentation-link handoff | P08 and site maintainers | Optional orientation link to a released PSC vocabulary mapping catalog; no mapping-product implementation gate | `brett-hq/projects/P08-psc-data-systems-documentation-website/project.md` | 2026-08-15 |
| `campModelInput` | Application-consumer handoff | Package maintainer and the competent application authority | Consumes psc-salmon-vocabularies **v0.1.0-alpha.2** as a vendored offline projection (34 CAMP concepts, 52 literal assignments, 22 informational alignments), gated on contract and provenance self-consistency plus semantic structure — **but no longer on artifact byte equality**: runtime checksum enforcement was removed 2026-08-07 (their MR !5) over Windows line-ending failures, so the declared SHA-256s are self-attested from inside the consumer. The pin is current, not stale. Operational policy remains application-owned | `psc-salmon-vocabularies/docs/plans/2026-08-12-fair-mapping-products-roadmap.md` and a future repository-local ExecPlan | 2026-08-16 |
| `ctc-knowledge-map` | Descriptive-evidence handoff | CTC bundle maintainers and eligible reviewers | Evidence-backed description of the released mapping flow; never mapping rows or approval inherited from a release | `psc-salmon-vocabularies/docs/plans/2026-08-12-fair-mapping-products-roadmap.md` and any activated repository-local plan | 2026-08-15 |
| `psc-data-transformations` | **Requirements-driving consumer** (new edge type — see below) | PSC Data Systems; private GitLab under `pacific-salmon-commission/psc-data-systems/` | Consumes this package as a pinned execution engine: `metasalmon` **0.1.8** at revision `886e01d`, alongside psc-salmon-vocabularies **v0.1.0-alpha.2** and salmon-domain-ontology **0.0.2**. It calls internals (`metasalmon:::.ms_eml_validate_mapping`, `metasalmon:::.ms_sdp_profile_version`), so its pin constrains what this package may rename | A repository-local plan in that repo; no hub plan owns it | 2026-08-21 |
| `tern` | **Requirements-driving consumer**, and a tool the Foundry may consume | Symecology Institute (`Symecology-Institute/tern`, formerly `era-claude`); Brett | Consumes, at pinned commits, the commons exports (the S6 compiler distribution once `B-280` lands), metasalmonpy term search, and the S14 human gates and contracts once they exist; offers back a study-schema overlay and skill evals. **Not a hub member**: its sequencing lives in its own `PLAN.md`, and nothing of it enters the queue | `tern/docs/PLAN.md` (its §10 states the fit from that side); no hub plan owns it | 2026-09-25 |

**`psc-data-transformations` needed a new edge type, and naming it was cheaper
than bending an old one.** Every other row above describes something this hub
*consumes* — a validator, a gate, a mapping product, a documentation link. This
one runs the other way: an external repository consumes **metasalmon itself** as
a pinned execution engine, so its requirements constrain what this package may
change. `campModelInput`'s *application-consumer handoff* is the nearest
existing type and is still the wrong one, because that repo vendors a
**vocabulary release** rather than this package; filing this row under it would
have hidden the only property that matters — a consumer pinned to `0.1.8` at
`886e01d` and calling `metasalmon:::` internals is a compatibility constraint on
this package, not a downstream reader of an artifact.

**It also asserts a KNB staging model that contradicts the S3 execplan, and
nobody has ruled between them.** That repo's `docs/architecture.md` states KNB
provides **no separate hosted draft object** and that a *restricted persistent
version in production* is the review/staging state; its
`profiles/knb-private-review.yml` encodes exactly that — `deposit_kind:
production`, `access: restricted`, `staging_model: private_persistent_version`,
`creates_persistent_objects: true`. The
[S3 execplan](plans/2026-08-11-knb-environments-and-workshop-rebuild.md) assumes
the opposite shape: a `knb_environment = "staging"` switch resolving to the
DataONE **STAGING** network and member node `urn:node:mnTestKNB`, zero replicas,
a separate token. Both can be literally true at once — a test *node* and a
restricted production *version* are different objects — which is why this is an
open question and not a defect on either side. Recorded under *Open decisions*
below, because it changes what S3 must build and what S4 can teach.

**`tern` takes the same edge type, in both directions at once, and is not a
member.** `tern` (`Symecology-Institute/tern`, formerly `era-claude`) is a
requirements-driving consumer in the sense the row above defines: it reads the
commons exports at pinned commits, metasalmonpy's term search, and the S14 human
gates and contracts once they exist, so what it pins constrains what those may
change. It is also a tool the Foundry may consume, offering a study-schema
overlay and skill evals. This hub does not sequence its work — its sequencing
lives in its own `PLAN.md` — so under the ruled membership test it gets an edge
row and nothing else: no member row, no stream, no queue items for its tasks.
The two questions it puts to S14, the capacity split (D-2) and the R2
consequence of an institute affiliation (D-1/D-8), are `Q65` and `Q66` in
[questions](questions.md). Recorded 2026-09-25.

**What this edge does not import.** That repository's gates (`rights`,
`semantic`, `private_review`, `public_release`), their approval evidence, its
branches, its receipts, and its lifecycle status stay in its own plan and never
enter this roadmap or release index. The external-edge rule is not weakened by
the pin being on this package rather than on an artifact.

---

## Active sequencing constraints

Ordering that is not optional, independent of who is executing:

- **Discharged, kept for the reason it existed:** the gcdfo WebVOWL normalizer
  fix had to land before the release, the definition update, and the
  `docs-widoco` baseline change. All three happened in order — gcdfo PR #82
  (normalizer + `set -e`) then #77 (definition) on 2026-08-16, release 0.0.9 on
  2026-08-17 — so this constraint no longer orders anything. It ordered them
  because on any branch lacking the fix `scripts/normalize_webvowl_json.py` died
  on a non-unique semantic class key and the recipe exited 0 over the crash,
  leaving raw un-normalized output in the tree.
- **An `ontology.json` hash is only meaningful as a (pin + normalizer) pair, and
  a hash taken from a broken pipeline is meaningless by construction.** Two
  hashes circulated in this stream as "expected under pin X". `4d350546…` is
  genuine — regenerated stably across four runs under pin `a5d4f28` with the
  fixed normalizer. `c14629eb…` was never reproducible **and never could have
  been**: it was recorded while the normalizer was crashing, and raw
  un-normalized WIDOCO/OWL2VOWL output is *nondeterministic* — two runs over
  byte-identical input produced two different hashes, both at the raw line
  count. That number was a single draw from a distribution, written down as if
  it were a fact. The normalized artifact, by contrast, is byte-stable across
  runs. Regenerate on the merged tree and accept what the generator produces; a
  hash that matches nothing expected is a finding to report, never a number to
  force. **The general form: a recorded hash inherits the trustworthiness of
  the pipeline that produced it, and nothing in the hash itself reveals which
  kind it is.**
- **`docs/webvowl/data/ontology.json` is no longer exempt from the CI drift
  gate** — gcdfo PR #82 removed the `:(exclude)` now that the file is byte-stable
  across consecutive `make ci` runs, so a hand-edit fails CI. What survives is
  narrower and local: a failed `make docs-widoco` leaves raw generator bytes in
  the working tree and the next run adopts them as its own baseline (backlog
  item 0). CI checks out clean, so it cannot be poisoned that way.
- **S10's 0.3.0 rung must carry metasalmon's post-0.3.0 fixes**, not just the
  release tree: the statistical-modifier ranking preferences, the corrected
  bundle-review prompt, the dry-run stop parity, and the role-contract guard.
  See the [S10 execplan](plans/2026-08-15-s10-metasalmonpy-parity-replay.md).
- **The metasalmon release came before metasalmonpy's terminal bump** (Brett,
  2026-08-24, hub [Q7](questions.md)): *"cut a metasalmon release containing the
  post-0.3.0 fixes first, then metasalmonpy claims that number — it makes both
  version claims literally true."* **Both steps landed on 2026-08-24** —
  metasalmon `v0.4.0`, then metasalmonpy `v0.4.0`, **skipping 0.3.0** — so this
  bullet is now a discharged ruling rather than a constraint on pending work,
  and it is kept because the *sequencing rule* it states governs the next
  release pair too: the R release exists before the Python number claims it —
  and it has now governed two. **metasalmon `v0.5.0` (2026-08-25, S5) was the R
  release, and metasalmonpy claimed that number on 2026-09-16**, once the nine
  review-and-edit functions had landed there (B-126, its pull request #28) *and*
  been documented as the workflow (B-153). All three copies of the number — both
  repositories' `AGENTS.md` and this card's release index — read 0.5.0, with no
  window open.
  **What that closure found is worth more than the number itself.** All three
  copies were read against each other before anything was written, and all three
  already agreed, at 0.5.0/0.4.0 with the window open. What was wrong was every
  *description* of them: this bullet said metasalmonpy's `AGENTS.md` "still reads
  0.4.0/0.4.0 with no window", metasalmon's `AGENTS.md` said the same, and both
  B-126's and B-153's `retires_when` said it too. All four had been true and
  stopped being true hours earlier, when #28 merged. So the fourth failure of
  this fact was not two files disagreeing about the number — it was four places
  agreeing about *which file was wrong* and all four being wrong about it, which
  no check that "the three numbers match" can catch. **Read the three files, not
  a description of them**, this bullet included.
- **gcdfo is carved out for what the gold standard demonstrably needs** (Brett,
  2026-08-24, hub [Q5](questions.md)): *"Carve out what the gold standard
  needs."* The former example, PFMA Subareas for the 173-row extract's `AREA`
  values `29F`, `29G`, `29J` and `29K`, was based on a wrong reading: the
  [NuSEDS dictionary](https://api-proxy.edh-cde.dfo-mpo.gc.ca/catalogue/records/c48669a3-045b-400d-b730-48aafe8c5ee6/attachments/Data_Dictionary_NuSEDS_EN.csv)
  and [map](https://api-proxy.edh-cde.dfo-mpo.gc.ca/catalogue/records/c48669a3-045b-400d-b730-48aafe8c5ee6/attachments/Map%20of%20Areas.pdf)
  identify those as DFO sub-districts. [Q8](questions.md) still sends actual
  PFMA Subareas to `gcdfo`; it does not bind this column to them. Whether the
  gold standard needs a sub-district term from `gcdfo`, and on what authority,
  remains open in the [commons gap card](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/main/concepts/nuseds-area-is-a-subdistrict.md)
  and [S12](sequences/s12-fraser-coho-gold-standard.md). Other `gcdfo` work
  remains de-prioritised, `psc-salmon-vocabularies` stays fully de-prioritised,
  and species goes to an external taxonomy.
- **The model call leaves the packages in two releases, additive first**
  (Brett, 2026-09-25, hub [Q67](questions.md)). The exporter and ingester land
  in both packages in one train, with the in-package model call deprecated and
  still working. The removal is a later, breaking release, at least one release
  after that, and it waits on Brett's notice to the users of the provider route.
  The removal also waits for a released harness skill in the plugin, which
  this hub records as a dependency and does not sequence. Detail and the items:
  [S16](sequences/s16-model-call-leaves-the-packages.md).
- **Commons schema changes land in one order, and each is Brett's to merge**
  (Brett, 2026-09-25, hub [Q68](questions.md)): pull request 25, then the
  `$defs` refactor, then the three optional fields, then CI, then the
  generated/verified split, then the merge rule. The order and its reasons are
  in [S6](sequences/s6-ecosystem.md), and each item is blocked by the one
  before it.
- **The plugin calls the packages at a release tag** (applying hub
  [Q69](questions.md), 2026-09-25): `smn-sci-plgn`'s term search becomes
  metasalmonpy's, called at a tag rather than reimplemented, so a plugin release
  follows the package release it names.

Live pull-request state is deliberately NOT tracked here — it is stale the
moment anything merges. Current work-in-flight lives in the owning execplan.

## Release index

Compact, hub-maintained. Each repo's own changelog/release page stays
authoritative; this index coordinates. Refreshed 2026-08-18 against repository
version sources, remote tags, GitHub/GitLab release objects, and the open
changes that affect this sequence; the metasalmon, metasalmonpy, smn-data-pkg,
psc-salmon-vocabularies and workshop rows were re-checked 2026-08-21 against
sibling checkouts, and the metasalmon and metasalmonpy rows again on 2026-08-24
against their tags, `DESCRIPTION`/`pyproject.toml`, and their GitHub Release
objects, when both reached **0.4.0**.

**Read every row's tag line, not just its version heading.**
`main` is ahead of the newest tag in metasalmon, metasalmonpy,
salmon-domain-ontology, dfo-salmon-ontology and smn-data-pkg, PSC's alpha.3 is
merged and untagged, neither the commons nor the workshop has a tag at all, and
the Foundry has no repository yet, so it cannot be ahead of anything.
`smn-sci-plgn` had `main` at its `v0.2.0` tag when it was admitted (measured
2026-11-24). Ahead-of-tag is the ecosystem's normal state rather than an anomaly
worth flagging per row, so **cite a commit unless you have checked that the
thing you mean is inside the tag.**

The index carries one section per member of the domain card's generated list.
The mismatch it used to carry ("eight sections for seven members", the workshop
recorded here while absent from the allowlist) was closed by the 2026-08-24
membership ruling, which made the workshop the eighth member, and its section is
a member row now rather than a courtesy record. The ninth section was added 2026-09-09 in the same
change as the domain-card row, on Brett's Q19 ruling of 2026-09-05, so the index
never carried "nine sections for eight members" either. The tenth section,
`smn-sci-plgn`, was added 2026-11-24 in the same change as its domain-card
row, on Brett's word admitting it.

### metasalmon (R) — current **0.6.4**

*0.6.0 was ruled on 2026-09-25 (decision 3 of the S16 execplan) to ship in both
packages together, so both bumps landed with no window. The removal is 0.7.0,
after at least one tagged 0.6.x. The `v0.6.0` tag points to `ab496ac`, `v0.6.1` to `324956b`, and `v0.6.2` to `7513097`.*

| Version | Date | One line |
|---|---|---|
| 0.6.4 | Approved 2027-01-01 | Joint release: both packages stop losing or changing data with no message when they read a damaged file or write a package again, and keep recorded review decisions; validation checks every rule of the specification and knows which `smn` and `gcdfo` terms exist; term searches offer better matches. `NEWS.md` has each change. |
| 0.6.3 | Approved 2026-12-15 | Joint patch: a reviewed "not a match" in SSSOM (`predicate_modifier` `Not`) is validated as SSSOM defines it, and `verify_sdp_semantic_iris()` skips it (B-450, #302); the SDP schema pin and vendored bundle move to `sdp-0.3.3` (B-443, #295). R only and not mirrored: the CC BY 4.0 licence and `CITATION.cff` (#298), which carry no behaviour, so the parity claim holds. metasalmonpy has no licence or citation file (measured 2026-12-15: no `LICENSE`, no `CITATION.cff`, no `license` in `pyproject.toml`); stream S-06 requires both in every member repository. Brett ruled in chat on 2026-12-15 that metasalmonpy takes the same CC BY 4.0 licence and a `CITATION.cff` (B-459). |
| 0.6.2 | Approved 2026-12-08 | Joint patch: the Commons gap reader holds a `mint_target: profile` gap as `profile-target`, outside the term-request route (#296). |
| 0.6.1 | Approved 2026-12-02 | Joint patch: `find_terms()` reports unsupported sources; measurement vocabulary queries agree with Python, including paired-unit ties. The complete Fraser coho example is R-only (parity row 46). |
| 0.6.0 | 2026-10-15 (bump merge) | S16 step 1: model judgement leaves the package. `write_semantic_review_packet()` / `ingest_semantic_assessments()` and a review-packet contract shared byte for byte with metasalmonpy; the in-package model call is deprecated and leaves in 0.7.0. `find_terms()` and `fetch_salmon_ontology()` can read a pinned smn or gcdfo release (tern M-12). Breaking: Theme A keeps only offline `replay`/`compare`; no implicit smn fallback for a custom ontology URL; `find_terms()` with a role and no sources searches `sources_for_role(role)`; the shared `.sdp-package` sentinel |
| 0.5.0 | 2026-08-25 | S5 R-native review and editing — `review_semantics()` / `accept_suggestion()` / `reject_suggestion()` / `apply_sdp_semantics()` / `review_metadata()` and the four `set_sdp_*()` setters, plus the `semantic_suggestions()` / `semantic_llm_assessments()` accessors. A package reaches `validate_salmon_datapackage(require_iris = TRUE)` **without a spreadsheet**; closes #74, #118 and #60's accessor clause |
| 0.4.0 | 2026-08-24 | KNB environments (S3) — a deposit can be rehearsed against the test node; plus the post-0.3.0 fix stream: transactional package writer, platform-independent calendar text, both shipped examples validate, `smn` ranked above `gcdfo`, dual-provenance manifest validation |
| 0.3.0 | 2026-08-15 | **Breaking:** sdp-0.3.0 implemented — dictionary swaps `method_iri` for `statistical_modifier_iri`, registry removed, `migrate_sdp_methods()` stop-and-report migration, semantic pipeline reviews the statistical-modifier slot, remote schema source pinned to spec tags |
| 0.2.6 | 2026-08-12 | Tidy-data enforcement: primary-key uniqueness, wide-format warning, placeholders surfaced |
| 0.2.5 | 2026-08-12 | Credential redaction covers qualified `*_token` names; duplicate redactor deleted |
| 0.2.4 | 2026-08-11 | **Breaking:** canonical CSV missing-value token is the empty field |

Recorded in `DESCRIPTION` + `NEWS.md` + tags/GitHub releases.
**Tagging policy (Brett, 2026-08-15): every release from 0.3.0 forward is
tagged AND gets a GitHub Release object.** `v0.3.0` is tagged at merge
`5a37b11` with its NEWS entry as the release body. 0.2.0–0.2.6 stay untagged
by decision — backfilling would invent release dates after the fact; that
historical gap remains an S6 governance note, not a task.
**S8 shipped:** PR
[#39](https://github.com/salmon-data-mobilization/metasalmon/pull/39) merged
2026-08-15 after five review rounds (29 findings fixed), so **0.3.0** is the
current R release on main at merge `5a37b11` — which is the only valid port
baseline for [S10](sequences/s10-metasalmonpy-parity.md); no intermediate
review-round commit is. The spec-tag schema pin from PR #37 shipped inside it.
**Tag state, measured 2026-12-15**: `v0.6.2` points to the joint bump in each package.
`v0.4.0` (2026-08-24) closed the 153-commit post-0.3.0 gap per Q7, and `v0.5.0`
released S5's 35 commits one day later. Details under *metasalmon current
state* below. **Q7's other half fell due and was
discharged** at 0.4.0: its ruling is a two-step — metasalmon releases first,
then metasalmonpy's bump claims that number — and both steps happened on
2026-08-24. **The same two-step has now run for 0.5.0**: the R release existed
from 2026-08-25, and metasalmonpy claimed the number on 2026-09-16 once the S5
port had landed there and been documented (B-126, then B-153). 0.6.0 skips the
two-step: it was ruled a joint release (decision 3 of the S16 execplan), so both
packages bumped together.

### metasalmonpy (Python mirror) — current **0.6.4** (= metasalmon 0.6.4 parity; joint patch)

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

> **The number is now true, and it is the first time in this stream that it has
> been.** S10's implementation completed 2026-08-22 — all eight chunks A–H
> merged — but every chunk landed *unversioned* because what number the finished
> port may carry was [Q7](questions.md), Brett's. `main` therefore carried
> metasalmon-0.3.0-plus behaviour under a 0.2.1 tag for six days, which this row
> recorded as a deliberate understatement.
>
> **Q7 was ruled 2026-08-24** — *"cut a metasalmon release containing the
> post-0.3.0 fixes first, then metasalmonpy claims that number"* — and **both
> steps happened the same day**: metasalmon `v0.4.0` was tagged and released,
> and metasalmonpy then claimed 0.4.0, **skipping 0.3.0**, which is what makes
> both version claims literally true. The three copies of the number — this
> index and both repositories' `AGENTS.md` — were at 0.4.0 with no catch-up
> window open.
>
> **That lasted one day.** metasalmon released `v0.5.0` on 2026-08-25 (S5), so
> a `0.4.0→0.5.0` window opened and this row went behind again. The difference
> from every earlier window was its cause: it was opened by new R work under the
> mirror rule, not by an unfinished port, and what closed it was the S5 port —
> the nine review-and-edit functions, the `decision_reason` column, `decision`
> replay on queue rebuild, the schema `constraints.required` consumer, the
> descriptor-builder extraction, and the #118 fix at `semantics.py:1294`.
>
> **It closed 2026-09-16, in two halves, and the split is the durable lesson.**
> B-126 ported the behaviour (metasalmonpy #28) and deliberately left the number
> at 0.4.0; B-153 wrote the documentation half and moved it. The reason the
> behaviour alone was not enough is that metasalmon 0.5.0's own NEWS entry leads
> with a *documentation* claim — a package reaching
> `validate_salmon_datapackage(require_iris = TRUE)` "without opening a single
> file in a spreadsheet" — and for twenty-two days metasalmonpy exported all
> eleven calls, listed all eleven in its API reference, and named **none of them**
> in `guides/semantic-review.qmd`. A version is a parity claim about what a user
> can do, so a surface nobody can find is not delivered. **The next window that
> ships a workflow should be split the same way from the start**, rather than
> discovering the documentation half after the behaviour has merged.

**Landed records for the window halves:** `B-126` **landed 2026-09-16 as
metasalmonpy #28**, `d471dd0`; `B-153` **landed 2026-09-16 as metasalmonpy
#33**, `67fb486`. These are the two existing merged changes described above,
recorded in the same form as later port landings.

| Version | Date | One line |
|---|---|---|
| 0.6.4 | Approved 2027-01-01 | Joint release: both packages stop losing or changing data with no message when they read a damaged file or write a package again, and keep recorded review decisions; validation checks every rule of the specification and knows which `smn` and `gcdfo` terms exist; term searches offer better matches. `CHANGELOG.md` has each change. |
| 0.6.3 | Approved 2026-12-15 | Joint patch: SSSOM `predicate_modifier` `Not` is validated as metasalmon validates it (B-451, **landed 2026-12-15 as metasalmonpy #127**, `22c0130`), mirroring metasalmon #302; the `sdp-0.3.3` pin and bundle (B-444, #126, `c62a3f8`). |
| 0.6.2 | Approved 2026-12-08 | Joint patch: the Commons gap reader holds a `mint_target: profile` gap as `profile-target` (#124), mirroring metasalmon #296. |
| 0.6.1 | Approved 2026-12-02 | Joint patch: unsupported term sources, measurement and coverage inference, and the R measurement-query port, `B-446`, which **landed 2026-12-02 as metasalmonpy #122**, `47bd244`. |
| 0.6.0 | 2026-10-15 (bump merge; `v0.6.0` through the Release workflow on Brett's word) | Released together with metasalmon 0.6.0 (S16 step 1): B-327's packet writer and ingester on metasalmon's vendored contract, then the 0.6.0 ports (#75's ontology-fetch family, #80, #108 to #113) and the pinned smn/gcdfo release reads (#114, tern M-12). No window opened, so no row in either register records one |
| 0.5.0 | 2026-09-16 (tagged `v0.5.0` at `67fb486` on 2026-09-24, GitHub Release published) | Closes the `0.4.0→0.5.0` window in two halves: **B-126** / #28 ported metasalmon 0.5.0's S5 review-and-edit surface — the nine functions, the two accessors, `decision_reason` with decision replay on queue rebuild, the first `constraints.required` consumer, the #118 auto-apply exemption — and **B-153** wrote the documentation half and moved the number. `guides/semantic-review.qmd` is now built around `create_sdp()` → `review_semantics()` → `accept_suggestion()` / `reject_suggestion()` → `apply_sdp_semantics()` → `review_metadata()` → `set_sdp_*()` → strict validation, with the spreadsheet named as the fallback. **the version turned out to live in six places, not the four `AGENTS.md` enumerated** — `_quarto.yml`'s `quartodoc.version` was still reading 0.4.0 while the other four moved, and a Codex review caught `guides/parity.qmd` as a sixth that the same paragraph claimed was already listed — so four new tests pin `uv.lock`, `_quarto.yml`, `guides/parity.qmd` and the guide's coverage of the review surface against `__version__`, and the checklist now pairs each entry with a guard. Two prose copies claiming metasalmon **0.1.6** parity (`index.qmd`, `README.md`) were deleted rather than updated. Both dependency legs green (951 extras / 810 core, 1 and 142 skipped), and CI's docs job rendered the site with Quarto |
| 0.4.0 | 2026-08-24 (tagged `v0.4.0` at `3b587e6`, GitHub Release published) | The terminal S10 bump: chunks A–H released as one number, plus the two gaps an entry-by-entry audit of metasalmon 0.4.0's NEWS found genuinely absent and ported for it — `knb_environment` on `publish_sdp_to_knb()`/`write_eml_from_sdp()` (the S3 mirror, whose R original landed after every chunk was written) and the `statistical_modifier` `role_boost`. Five further differences were **registered rather than ported**, each with its retirement condition (register rows 54–58). Verified against a pristine `git archive` of metasalmon `v0.4.0` (`4e2bbb6`), never a working checkout; both dependency legs green (795 extras / 682 core, 116 skipped), production KNB identifiers pinned against metasalmon's own fixture |
| 0.2.1 | 2026-08-18 (tagged `v0.2.1`, GitHub Release published) | Every descriptor URI comes from one loader: 0.2.1's per-resource schema URLs, derived from the remote loader 0.2.0 introduced |
| 0.2.0 | 2026-08-18 (tagged `v0.2.0`, GitHub Release published) | The dictionary is the type authority: typed round-trip reader with raw-token preservation, overwrite/prune ownership, sidecar survival, symlink refusal, capture-time redaction, remote schema loader pinned to the upstream `sdp-0.2.0` tag. An era-R package round-trips through Python and back **byte-for-byte** |
| 0.1.8 | 2026-08-17 (merged `db85016`, tagged `v0.1.8`, GitHub Release published) | Parity with metasalmon 0.1.8: the SDP method registry read and validated with the **writer deliberately absent as a raising stub** (register row 9), observation structures, the reproducibility manifest, reviewed-strategy apply, expanded KNB publication, the `package_io` host fix, and the demo-data and `match_type` ranking fixes; the vendored schema bundle now comes from the upstream `sdp-0.2.0` tag. Verified by driving both implementations over the same inputs against the R **`v0.1.8` tag**: `methods.csv`, both observation-structure files and the updated `datapackage.json` came out byte-identical, and the KNB plan matched on all 20 objects, every PID and every checksum |
| 0.1.7 | 2026-08-16 (tagged `v0.1.7`, GitHub Release published) | Parity with metasalmon 0.1.7: SSSOM 1.1, measurement decompositions, reviewed EML 2.2.0, KNB/DataONE publication with the deterministic SDP archive, and the era SDP-inference corrections. Verified by running both implementations over the same inputs against the R **v0.1.7 tag**, not by reading R source |
| 0.1.6 | 2026-07-29 | Parity with metasalmon 0.1.6: `create_sdp` workflow, opt-in semantic review, term-gap detection |
| 0.1.3 | 2026-05-13 | Parity with metasalmon 0.0.13: SDP CSV IO, inference, EDH export |
| 0.1.2 | 2026-02-06 | Initial: GitHub CSV helpers, metasalmon 0.0.5 parity |

Renamed from `metaSmnPy`/`salmonpy` on 2026-08-13. Versions are **parity
claims** — [S10](sequences/s10-metasalmonpy-parity.md) must deliver the
complete released R baseline through 0.3.0, or whatever later R baseline is
current when META-1 starts. An isolated SSSOM port is not parity. **It no
longer *replays* that baseline release by release:** the 2026-08-17 replan
supersedes rungs 4–8 with a subsystem port straight to 0.3.0, so the ladder
ends at rung 3 and the phrase "replay the complete baseline" is retired.

Rung 3 merged and tagged: metasalmonpy PRs #10, #11 and #12 are in, `v0.2.0`
and `v0.2.1` exist as tags and GitHub Releases. **The catch-up window
`0.2.2→0.4.0` is closed**: its endpoint moved from 0.3.0 when the R side cut
**0.4.0** on 2026-08-24 — the same content either way, because 0.4.0 *is* 0.3.0
plus the post-0.3.0 fixes S10 had already ported — and metasalmonpy claimed
0.4.0 the same day. `pyproject.toml` reads `0.4.0` as a **released** parity
claim rather than a branch state, and both `AGENTS.md` files carry that same
number; see the mirror rule above. What is *not* closed by it: register row 32 /
backlog **#87**, the ranking-profile gap, which no milestone owns and which the
0.4.0 release does not contain — the release states as much rather than letting
the number imply otherwise.

**The window `0.4.0→0.5.0` opened 2026-08-25** when metasalmon released S5, and
**closed 2026-09-16** (B-126, then B-153). It was not a reopening of the old one:
`0.2.2→0.4.0` was the tail of an unfinished port and stayed open for weeks, this
one was one release of ordinary "R shipped first" lag and stayed open for
twenty-two days. It was owed as a **port, not as register rows** — none of
the nine functions is a deliberate difference, so adding `parity-deviations.md`
entries for them would have misfiled absence as design; none was added. The one
register change that *was* owed is a correction, made in place by #28:
**`PARITY.md` row 31's closing claim that
`strategy = "reviewed"` is "verified identical to R's output for all three
strategies" goes false with metasalmon 0.5.0** — R's reviewed path is now
exempt from the unattended auto-apply gate (#118) and R writes a
`decision_reason` column Python does not have. It must be **amended in place,
not joined by a new row**; see `parity-deviations.md` for the drafted text.

**The development version after 0.5.0 adds to what the port owes (2026-09-14):
`create_sdp()`'s three create-owned sidecar writes are atomic in R and are
still unlink-then-rewrite in Python.** metasalmon closed backlog **#111** (queue
**B-111**, pull request **#119**): `README-review.txt`,
`semantic_suggestions.csv` and `metadata/metadata-edh-hnap.xml` now render to
bytes and install by staged-sibling rename through
`.ms_sdp_extension_atomic_write()`, and `.ms_replace_create_output()` is
deleted. The Python counterpart is `package_io.py`'s `_replace_create_output()`
and the three `create_sdp()` call sites that follow it, with `atomic_io.py` as
the writer the port uses; the EDH path is the wider of the two, because it runs
a full `read_salmon_datapackage()` from disk *after* destroying the previous
file, so every read and parse failure of the whole package sits inside the
window too. **The user-visible consequence is the reason this is not
bookkeeping:** a Python caller re-running `create_sdp()` can still lose an
annotated `README-review.txt`, a `semantic_suggestions.csv` carrying review
decisions, or the EDH XML of a package whose metadata has moved on — the three
files a re-run cannot reproduce. Owed as a **port, not a register row**; the
divergence is already recorded as register **row 53**, which said in advance
that it would *not* retire when #111's R half closed, and has not. **It did not
land in the same stream because the hub claim that produced #119 covers one
branch in one repository and B-111 names metasalmon**, which is the same reason
B-124 and B-125 are separate items.

**Like those two, it is now a queue item of its own: `B-179`**, filed 2026-09-16,
whose evidence is the `B-179` entry in [`backlog.md`](backlog.md). That closes
the gap this paragraph opened with, which was that nothing in the queue covered
the port at all; the item file holds its state and its ordering constraints, and
this paragraph deliberately does not repeat them. **B-163 is still not it** —
that item is the `fsync` durability gap in the atomic write *set*, and it
records in its own text that the mirror half is not a divergence today, because
neither implementation flushes before renaming; B-179 is Python not reaching the
write path at all. **A second record is owed with or before the port, and it is
a correction rather than a new row** — `B-179` names it in its own retirement
condition: metasalmonpy's `PARITY.md` copy of row 53 still describes the defect
as present "on both sides" and cites an `R/package-helpers.R` line range for a
`.ms_replace_create_output()` call pull request #119 deletes. Now that #119 has
merged, the two registers therefore disagree about which side is defective, with
nothing in either file saying which is right — the failure mode both `AGENTS.md`
files name when they say to read the other file rather than trust the one in
front of you.

**This one is closed.** `B-179` **landed 2026-09-25 as metasalmonpy #39**,
`ba1b54a`: the three sidecars render to bytes and install through
`atomic_io.atomic_write()`, `_replace_create_output()` is deleted, the EDH read
runs before anything touches the file, and `PARITY.md` row 53 was corrected in
the same pull request. The paragraphs above are the dated record of what was
owed, and are kept as written.

**More debts accumulated while that window was open, and this index was not
the copy that recorded them.** Each is R work merged **after** 0.5.0 under the
mirror rule, each is owed as a port rather than a register row, and each is
specified in full under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`:
validation (**B-124**, blocked by B-49 — **landed 2026-09-16 as metasalmonpy
#29**, `1e9245c`, the third to close), role inference (**B-125**, blocked by
B-95 — **landed 2026-09-16 as metasalmonpy #30**, `786b3cb`, the first to
close), the migration report's no-op shape (**B-144**, blocked by
B-112 — **landed 2026-09-16 as metasalmonpy #32**, the second to
close), the descriptor's instant spelling (**B-145**, blocked by B-115 — **landed
2026-09-25 as metasalmonpy #34**, `f1f7230`; its R half **landed 2026-09-16 as
metasalmon #118** — readr's ISO form with the `T`
separator and `Z` marker, the spelling Brett ruled on 2026-09-14 for both
implementations, carried by register row 56 amended in place rather than by a new
number), and the
reviewed semantic closure producer (`write_sdp_semantic_closure()`, backlog #116
/ B-116, 2026-09-15; **widened 2026-09-16** by the Codex review of pull request
#121, which added three things the port owes — a degraded lookup must abort
rather than become a gap, incomplete evidence is not a missing term, and the
three writes install as one link-refusing set), **B-165**, blocked by
B-116 — **landed 2026-09-16 as metasalmonpy #31**, `999fa19`, the fourth to
close; its changelog entry belongs under `## 0.5.0` rather than
`## Unreleased`, because it merged at 04:18Z and the bump at 12:55Z, and so
does B-125's, whose #30 merged at 03:54Z. Every one of them was deferred for the
same structural reason rather than a judgement: a hub claim covers one branch
in one repository, so the mirror half is a separate item. The first two reached
`parity-deviations.md` and not this index,
which is the drift the release index exists to catch, so the rule is stated here
rather than only the instance: **a new mirror debt is recorded in both places in
the same change.**

**B-120 adds crosswalk review to the development version (2026-09-30).**
The Python port is **B-426**, following B-327's packet implementation
(B-327 **landed 2026-10-08 as metasalmonpy #72**, merged as `de7eca8`) to avoid
competing edits to its active branches. It owes candidate discovery for only
package-filled code IRIs, default console visibility until a decision, and
preserved prefill provenance through assessment ingestion. The specification
and regression are in backlog #120 and `test-review-console.R`; this is port
debt, not a new parity-register row. Versions remain unchanged. **B-426
landed 2026-10-10 as metasalmonpy #110**, merged as `24057c2`; two unregistered
differences it found on the way are the pair **B-436** and **B-437** (the
procedure-named column's `method` role, and the create-time review-context
filter), recorded in the parity port section the same day.

**B-256 restores R's existing GitHub error remedies (2026-09-30).** No Python
port is owed: on metasalmonpy `main` at `e81cacd`,
[`read_github_csv()`](https://github.com/salmon-data-mobilization/metasalmonpy/blob/e81cacd7670b65da74abf87504a2ea1dd7c7498b/github_io.py#L63-L85)
already handles 401/403/404 before `raise_for_status()`, and its request helper
returns those responses. R now lets those statuses reach its existing PAT,
SSO and missing-path guidance. No version or intentional parity difference
changes.

*(The count is gone from this passage on purpose, as of 2026-09-16, and from its
lead as of 2026-09-23, when "Four more debts" was still standing over five ids,
beside a clause calling B-165 "the only one of the four" whose entry belongs
under `## 0.5.0`, which B-125's does too. It read
**three** and omitted `B-144`; the correction below records that. It then read
**four** and omitted `B-145` — caught by the Codex review of pull request #136,
after metasalmon #118 merged the R half the same morning and left its mirror debt
in `parity-deviations.md` and not here. That is the third instance of one drift,
in one direction, and the second where the omitted item was named in the very
file this index is supposed to agree with. A number in prose that counts a list
is a copy of that list, and the copy is what rots — so the list is now the only
place the count lives.)*

**The development version adds a further debt (2026-09-27): the `sdp-0.3.2`
bundle and the remote schema pin, hub item `B-199`.** metasalmon moved its remote
pin from the `sdp-0.3.0` tag to `sdp-0.3.2`, the first smn-data-pkg release
carrying the Q-51 ruling, and re-vendored every file its loader reads from that
tag in the same change, with a manifest naming the tag and each file's SHA-256
(hub item **B-198**). metasalmonpy owed the same move: the same tag, and a
re-vendor that brings its whole bundle to the same bytes. The two pins must name
one ref. The semantic review conformance fixtures, which this change regenerated
because a packet records the vendored bundle's version, moved to `sdp-0.3.2` with it.
At that observation, metasalmonpy did not vendor them yet, and its packet half (B-327) could match them only once B-199 landed. B-327’s dependency remains governed by B-199’s authoritative queue state; this source comparison does not close that dependency. The debt is specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`. There, register **row 38** was amended in place to record
the window rather than a new number being spent. It did not land in the same
stream for the structural reason every entry above shares: a hub claim covers one
branch in one repository. Recorded here and in the register in the same change,
as the rule above requires.

`B-199`, which **landed 2026-10-06 as metasalmonpy #76**, merge `92df2ffddd9bdb4918617e7c601c3dcb1268c7ca`, from accepted head `13e17faebcb7bfbf779189766afb4f12f2ce5773`, completes the schema-pin and eight-file bundle port. The packet bundle-version prerequisite is closed; B327 remains under its existing source/owner route.


**The 2026-09-16 changelog-window rule is metasalmon-only in this stream, and
this is the record the mirror contract requires for that.** `AGENTS.md`'s
*Releases* section now says where an entry goes when it merges after a version
bump and before that version's tag (Brett, 2026-09-16); metasalmonpy's own
`AGENTS.md` does not yet say it, and its `CHANGELOG.md` has no check for it.
**Why not in the same stream:** the rule was written in the pull request that
applies that day's rulings to this repository's queue and bundle, and a hub
claim covers one branch in one repository — the same structural reason every
port on this list is a separate item rather than a deferral by judgement. The
mirror half is hub item **B-201** (`repo: metasalmonpy`), paired with **B-200**
here, and each names the other; B-201 carries both halves of the mirror work,
the sentence in that repository's `AGENTS.md` and the check over its
`CHANGELOG.md`. The instance that produced the rule was metasalmonpy's own —
B-144's entry filed under `## 0.5.0` when `b939fd9` descends from the bump
`67fb486` — and metasalmonpy pull request 35 corrected it on 2026-09-16, so the
mirror repository carries the fix already and owes only the written rule and
its check.

**This one is closed.** `B-201` **landed 2026-09-25 as metasalmonpy #59**,
`380a7a4`: metasalmonpy's `AGENTS.md` *Releases* section states the rule and
names the check as its pre-release step, and `scripts/check-changelog-window.py`,
a port of the hub's copy kept aligned with it by a test, runs on every pull
request. It applies Brett's 2026-09-25 ruling on `v0.2.1`: a dated correction
under `## 0.2.1`, and an exemption for `10d0616` that holds only while that
correction names it. The paragraph above is the dated record of what was owed,
and is kept as written.

**The development version after 0.5.0 adds to what the port owes (2026-09-23):
a recorded hand-picked accept is not ontology-gap evidence.** Pull request #146
(hub item **B-176**) makes `detect_semantic_term_gaps()` drop the
`source = "user"` rows `apply_sdp_semantics()` records. It is owed in
metasalmonpy as a port, not a register row, because metasalmonpy has counted
the recorded row as gap evidence since #28. The port is specified under *What
metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why not in the
same stream:** a hub claim covers one branch in one repository. Its metasalmonpy
queue item is `B-216`, filed by the 2026-09-23 queue sweep. It **landed
2026-09-25 as metasalmonpy #46**, `2405df2`.

**Canonical SSSOM/TSV owes a mirror port:** metasalmon's half, **B-350**, makes
`write_sdp_sssom()` write the canonical form and changes every mapping set's
bytes and manifest sha256. metasalmonpy's half, which needed **B-234**, is
**B-351**, **landed 2026-10-10 as metasalmonpy #109** (`52611c7`); Brett ruled
on 2026-09-25 that both ship in the same minor version, which is why the version does not move in
either half. Specified in the port passage of
[`parity-deviations.md`](parity-deviations.md).

**Empty SSSOM columns also owe a mirror port:** `write_sdp_sssom()` leaves out
an optional mapping column that no row fills, which changes the bytes and the
manifest sha256 of a set that carries one. The R/Python pair is **B-452** and
**B-453**, which **landed 2026-12-23 as metasalmonpy #132** (`7dac24f`),
specified in the corresponding port passage of
[`parity-deviations.md`](parity-deviations.md). The Python half is its own pull
request because a queue item covers one repository; this is an owed port, with
no deliberate difference to register.

**The repairs of 24 and 25 December 2026 also owe mirror ports.** These are the R/Python pairs. The corresponding port passage of [`parity-deviations.md`](parity-deviations.md) says why they are ports and not chosen differences.

- A damaged package that a rewrite made worse: B-538 and **B-539**, B-540 and **B-541**, B-542 and **B-585**, B-543 and **B-544**, B-545 and **B-586**, B-546 and **B-547**. **This one is closed.** `B-539` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-541` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-544` landed as metasalmonpy pull request **#152** on 2026-12-31. **This one is closed.** `B-547` landed as metasalmonpy pull request **#152** on 2026-12-31.
- A number that readr writes with 17 digits: B-583 and **B-584**. **This one is closed.** `B-584` landed as metasalmonpy pull request **#151** on 2026-12-31.
- An invented term that a mapping set writes as a short name: B-554 and **B-555**. **This one is closed.** `B-555` landed as metasalmonpy pull request **#154** on 2026-12-31.
- A vocabulary file that declares no term: B-524 and **B-525**. **This one is closed.** `B-525` landed as metasalmonpy pull request **#153** on 2026-12-31.
- Help texts that do not say what the checks do: B-527 and **B-528**. The second item also has a fault that only metasalmonpy has, the roles of smn terms. **This one is closed.** `B-528` landed as metasalmonpy pull request **#153** on 2026-12-31.
- The one smn parent that is proposed for each column: B-559 and **B-560**. **This one is closed.** `B-560` landed as metasalmonpy pull request **#155** on 2026-12-31.

**The recorded-accept marker also owes a separate mirror port:** a caller's
retrieval candidate with `source = "user"` must remain ontology-gap evidence;
only an accept actually recorded by `apply_sdp_semantics()` is hand-picked.
The R/Python pair is **B-249** and **B-250**, specified in the corresponding
port passage of [`parity-deviations.md`](parity-deviations.md). The two current
implementations key the exclusion the same way; this is an owed port, with
no deliberate difference to register.

**The `create_sdp()` inference cues also owe a mirror port:** a unit named at
the end of a measurement column's name, temporal coverage that leaves out
administrative dates, and a review note for all-positive longitudes in the
mirrored North American window. The R/Python pair is **B-440** (metasalmon
pull request #285) and **B-441**, specified in the corresponding port passage
of [`parity-deviations.md`](parity-deviations.md). The Python half is deferred
because the R fix was asked for on its own, after a contractor's R output
showed the gaps, and metasalmonpy shares all three today; this is an owed
port, with no deliberate difference to register.
**This one is closed:** `B-441` **landed 2026-11-24 as metasalmonpy #120**, `ee05cc956666ab1ca3810a9425f3b852ac633809`.

**The development version after 0.6.1 [corrected 2026-12-12: after 0.6.2, which shipped without it] adds a further debt (2026-12-07): the
`sdp-0.3.3` bundle and the remote schema pin.** The R/Python pair is **B-443**
(metasalmon pull request 295) and **B-444**, specified in the corresponding
port passage of [`parity-deviations.md`](parity-deviations.md), where register
**row 38** is amended in place rather than a new number being spent.
metasalmon pinned the `sdp-0.3.3` tag and re-vendored its eight-file bundle from
it; metasalmonpy owed the same tag, the same bytes, and a recopy of the
regenerated semantic-review conformance fixtures, whose `packet_id`s moved
with the pin, before either package is released. Until then metasalmonpy's
parity job, which clones metasalmon `main`, was expected to be red. It did not
land in the same stream because a hub claim covers one branch in one
repository; this is an owed port, with no deliberate difference to register.
**This one is closed:** `B-444` **landed 2026-12-12 as metasalmonpy #126**, `c62a3f8399beb0576fdd206aac3a226f675aef4b`.

**The REVIEW-marker ruling is mirrored:** R **B-177** landed in metasalmon
#225, and **B-230** **landed 2026-10-05 as metasalmonpy #103**, `6e26d614`.
Strict/default marker findings, the EDH gate and the schema-declared metadata
scan now cover the same four metadata files. The dictionary retains its fixed
six IRI fields and existing semicolon constraint treatment. The four-file,
twelve-answer regression matrix remains, with its dataset/code outcomes
flipped. Brett's 2026-09-23 ruling covers both implementations; this closes
port lag without a new numbered difference or ontology choice.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
`apply_salmon_dictionary()` names the code values it blanks.** Hub item **B-55**
makes its codes step warn about each value missing from a column's code list,
where it had turned them into `NA` silently, and makes `strict = TRUE` abort on a
coercion that R only warns about. The coercion half owes metasalmonpy nothing,
because its `_coerce_series()` already raises there. The codes half is owed as a
port, not a register row, and is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`, together with a Python defect found while
measuring it that is not part of the port, hub item `B-274`, which **landed
2026-09-25 as metasalmonpy #64**, `c7be120`. **Why not in the
same stream:** a hub
claim covers one branch in one repository. Its metasalmonpy queue item is
`B-241`, which **landed 2026-09-25 as metasalmonpy #43**, `85ebbb0`.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
the printed call for a column's own slot says `code_value = ""` when the
column's codes share its role.** Hub item **B-151** makes the call
`review_semantics()` prints for a measurement column's own `entity_iri` or
`constraint_iri` slot runnable when the column has a code list, and makes the
ambiguity refusal offer an option that reaches that slot. It is owed in
metasalmonpy as a port, not a register row. metasalmonpy prints the same
ambiguous call and pins it as a limitation shared with R. Its matcher already
reads a blank value as "no code value", but it also matches a code slot whose
`codes.csv` row leaves `code_value` empty, which R's does not. The port is
specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`. **Why not in the same stream:** a hub claim covers one
branch in one repository. Its metasalmonpy half is `B-242`, which **landed
2026-09-24 as metasalmonpy #42**, `afe5626`.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
a year-shaped measurement column keeps its measurement role.** Hub item
**B-53** (backlog #53) stops `infer_column_role()` typing a column `temporal`
on year-shaped values alone when the name's words include a measurement word and
no date or time word, so a count whose every value falls between 1800 and 2500
no longer leaves the semantic pipeline. metasalmonpy's `infer_column_role()` has
the same defect, so it is owed there as a port, not a register row. The port is
specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`, together with the float-column gap in metasalmonpy's
year-shape predicate that the port will meet first. **Why not in the same
stream:** a hub claim covers one branch in one repository. Its metasalmonpy half
is `B-240`, which **landed 2026-09-24 as metasalmonpy #41**, `ace8eed`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`suggest_semantics()` searches each distinct query, role and sources tuple
once.** Hub item **B-56** (backlog #56) stops its retrieval map calling
`search_fn()` once per target row. A repeated tuple gets the first answer, which
is never kept when degraded, and every row keeps the candidates it had.
metasalmonpy's `suggest_semantics()` still searches once per target, measured at
40 calls for 9 tuples on `main` `85ebbb0`, so it is owed there as a port, not a
register row. The port is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`. **Why not in the same stream:** a hub claim
covers one branch in one repository. Its metasalmonpy half is `B-243`, which
**landed 2026-09-25 as metasalmonpy #57**, `0235487`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`accept_suggestion()` refuses an `iri` that is only the `REVIEW:` marker.** Hub
item **B-219** moves the function's non-empty check after the marker is
stripped, so `iri = "REVIEW:"`, in every spelling R's strip removes, no longer
records an accept whose IRI is empty. metasalmonpy's `accept_suggestion()`
checks in the same order and has the same defect, so it is owed there as a
port, not a register row. The port is specified under *What metasalmon 0.5.0
owes the mirror* in `parity-deviations.md`, together with the spellings the two
strips disagree about, which are hub question `Q-63`'s and not the port's.
**Why not in the same stream:** a hub claim covers one branch in one repository.
Its metasalmonpy half is `B-220`,
which **landed 2026-09-25 as metasalmonpy #45**, `fc5d16f`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`accept_suggestion(iri = )` naming a shortlisted candidate records that
candidate.** Hub item **B-221** records an `iri` that a shortlisted candidate
carries on that candidate's row, as `rank =` does. So `apply_sdp_semantics()`
writes the candidate's own `term_type`, and re-applying the rebuilt review
writes the same bytes. metasalmonpy's `accept_suggestion()` still records `iri=`
on the slot's first row, measured on `main` `2405df2`, so it has the same defect
and the fix is owed there as a port, not a register row. The port is specified
under *What metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why
not in the same stream:** a hub claim covers one branch in one repository. Its
metasalmonpy half is `B-222`, which **landed 2026-09-25 as metasalmonpy #48**,
`70fa8fd`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the review console records no accept whose IRI is empty or still a `REVIEW:`
marker, by any route.** Hub item **B-246** makes `review_semantics()` queue a
candidate only when the IRI a decision would record is neither empty nor still a
marker, so neither `rank =` nor a replayed accept can record one whose `iri` is
only the marker. It makes `accept_suggestion()` refuse such a value by `iri =`,
and by `rank =` for a review the current `review_semantics()` did not build, so
a value that is still a marker once one is stripped is refused too. And it stops
listing a row with no IRI among the fields the review cannot decide.
metasalmonpy's review console has the same defects, so the fix is owed there as
a port, not a register row, in the same shape, because a candidate the queue
drops takes no rank. The port is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`. Which spellings count as the marker is
`Q-63`'s and not the port's. **Why not in the same stream:** a hub claim covers
one branch in one repository. Its metasalmonpy half is `B-247`, which **landed
2026-09-26 as metasalmonpy #67**, `a8e87a9`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
`review_metadata()`'s console counts an IRI field reported as a placeholder as
an IRI.** Hub item **B-211** keeps one gap row per field, as metasalmonpy's
**B-212** (which **landed 2026-09-25 as metasalmonpy #49**, `25dc7f3`)
already did, and counts the footer's IRI gaps by field rather than by
reason. So an IRI field holding a placeholder still counts, and the
`review_semantics()` pointer still prints. metasalmonpy's footer still counts
by reason, measured on `main` `25dc7f3`, so the fix is owed there as a port,
not a register row. The port is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`. **Why not in the same stream:** a hub claim
covers one branch in one repository, and metasalmonpy #49 had merged before the
R half found it. Its metasalmonpy queue item is `B-244`, which **landed
2026-09-25 as metasalmonpy #61**, `056fccc`.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25): EML `calendarDate` carries the spelling
`metadata/dataset.csv` holds.** Hub item **B-162** closed by design. The EML
copies the text it reads back from the package, so the `as.character()` there
is not a third rendering. Two R tests pin this, and no behaviour changed.
metasalmonpy's `eml.py` has the same two lines and reads its metadata as text,
measured on `main` `012d04b`. So the same answer holds there, and nothing pins
it. What is owed there is the twin tests, not a port and not a register row.
They are specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`. **Why not in the same stream:** a hub claim covers one
branch in one repository. Its metasalmonpy queue item is `B-245`, which **landed
2026-09-25 as metasalmonpy #62**, `6700062`.

**The development version after 0.5.0 adds to what the port owes (2026-09-24):
the SSSOM reader reads a canonical file.** Hub item **B-233** makes
`read_sssom_mapping_set()` accept the eight SSSOM built-in prefixes when a
file's `curie_map` leaves them out, which the SSSOM specification allows and
requires of a canonical writer, and refuse a `curie_map` entry that gives a
built-in any other expansion, which the specification forbids. metasalmonpy's
SSSOM reader refuses the same canonical files, so it is owed there as a port,
not a register row. The port is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`, with the specification passages it applies
rather than decides again. **Why not in the same stream:** a hub claim covers
one branch in one repository. Its metasalmonpy half is `B-234`.

**This one is closed.** `B-234` **landed 2026-09-25 as metasalmonpy #58**,
`66ad1a3`: the SSSOM reader accepts the eight built-in prefixes when a file's
`curie_map` leaves them out, `_validate_builtin_prefixes()` refuses a
`curie_map` entry that gives a built-in any other expansion (an in-memory set
handed to `write_sdp_sssom()` included), and the six twin tests run on a
canonical fixture byte-identical to R's. The paragraph above is the dated record
of what was owed, and is kept as written.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25): a required IRI field under a selected schema is reported
once.** Hub item **B-211** pinned in R a route that metasalmonpy's **B-212** had
closed first and not pinned. metasalmonpy's suite has no such test, so what is
owed there is the twin, not a port and not a register row, because nothing
behaves differently. It is specified under *What metasalmon 0.5.0 owes the
mirror* in `parity-deviations.md`. **Why not in the same stream:** a hub claim
covers one branch in one repository, and the missing pin was found after both
halves had merged. Its metasalmonpy queue item is `B-260`.

**The development version after 0.5.0 adds a documentation port to what the
mirror is owed (2026-09-25): the semantic-review guide's account of the two
canonical sets.** Hub item **B-192** rewrote the vignette passage from which
metasalmonpy's `guides/semantic-review.qmd` was transcribed, and two of its
corrections hold for Python too: the guide says the package stops validating,
and that no reviewer ever selected a code-resolved procedure. It is owed there
as a documentation port, not a register row, and is specified under *What
metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why not in the
same stream:** a hub claim covers one branch in one repository. Its
metasalmonpy queue item is `B-261` (B-261 **landed 2026-10-01 as metasalmonpy
#79**, merged as `9304851`), whose guide port was under review in that pull
request from 2026-09-30. B-262's check on 2026-09-30 of Python `main`
`e81cacd` also found the same reviewer gloss in `semantic_closure.py`'s header
and target-context comments. Those two comment corrections remain owed:
pull request 79 changed the guide only, and its handed-off claim is not
extended by this R documentation change.

**The development version after 0.5.0 adds a test twin to what the mirror is
owed (2026-09-25): a code-resolved procedure is a vocabulary term and never a
review target.** Hub item **B-171** added the R test that pins this direction of
the semantic closure's two canonical sets. At the 2026-09-25 measurement,
metasalmonpy had the same producer and fallback and no such test, so what was
owed there was the twin, not a port and not a register row. It is specified
under *What metasalmon 0.5.0 owes
the mirror* in `parity-deviations.md`. **Why not in the same stream:** a hub
claim covers one branch in one repository. Its metasalmonpy queue item is
`B-264`; the test twin **landed 2026-10-01 as metasalmonpy #81**, merge
`430b568`, without a runtime change.

**The development version after 0.5.0 adds a closure-address port to what the
mirror is owed (2026-09-30).** Hub item **B-265** makes R's gap and
incomplete-evidence rows for a code-resolved procedure name each carrying
`codes.csv` `term_iri` row, including two code rows that share one IRI. The
Python producer at main `d68383c` named nonexistent `codes.csv` `method_iri`.
The matching change is a port, not a register row, and is specified under *What
metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why not in the
same stream:** a hub claim covers one branch in one repository. The Python
half is `B-266`, which **landed 2026-10-03 as metasalmonpy #96**, merge
`552bfa2`, with every carrying code address and the RED/GREEN test twins.

**The development version after 0.5.0 adds a NuSEDS `AREA` description port to
what the mirror is owed (2026-10-01).** Hub item **B-401** corrects both
metasalmon example dictionaries: NuSEDS defines `AREA` as a DFO sub-district,
not a PFMA Area. metasalmonpy's bundled copy at main `552bfa2` had the former
description; this was an owed port, not a chosen difference or register row, specified under
*What metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why not in
the same stream:** a hub claim covers one branch in one repository. The Python
half is `B-402`, which **landed 2026-10-03 as metasalmonpy #97**, merge
`24b6472`, with its two corrected AREA cells matching R. `B-403` owns the
separate `smn-data-pkg` example.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the warning for a column kept as text names the column and the values.**
metasalmon's `apply_salmon_dictionary()` names both, the values since hub item
**B-55**, and metasalmonpy's names neither. It is owed there as a port, not a
register row, and is specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`. **Why not in the same stream:** a hub claim covers one
branch in one repository, and the port that followed B-55 left it out. Its
metasalmonpy queue item is `B-275`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the direct `suggest_semantics()` call keeps `llm_top_n` candidates per role for
the LLM, and `DESCRIPTION` declares `frictionless`.** Hub item **B-57** (backlog
#57) widens the direct call's retrieval to the larger of `max_per_role` and
`llm_top_n` when `llm_assess = TRUE`, the rule every wrapper already applied, so
the LLM is shown the shortlist `llm_top_n` asks for. It also names Python 3 and
the `frictionless` Python package in `SystemRequirements`, for
`dwc_dp_build_descriptor(validate = TRUE)`. metasalmonpy's first review round
shows the LLM 3 candidates under the same defaults, measured on `main`
`f1f7230`, and its `pyproject.toml` does not declare `frictionless`. Both are
owed there as a port, not a register row. The port is specified under *What
metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. B-57's other two
fixes owe metasalmonpy nothing, which was measured: its `find_terms()` has no
parallel worker to fail, and its ICES helpers already behaved as R now does.
**Why not in the same stream:** a hub claim covers one branch in one
repository. Its metasalmonpy queue item is `B-302`, **landed 2026-10-10 as
metasalmonpy #80** (`27e37de`).

**The development version after 0.5.0 changes what the mirror owes on row 51
(2026-09-25): one shared ownership sentinel, `.sdp-package` holding
`sdp-owned`.** Hub item **B-113** carries out Brett's ruling Q14 of 2026-08-24
in metasalmon. `write_salmon_datapackage()`, and `create_sdp()` through it, now
write, manage and recognise only `.sdp-package`, so a directory whose only sign
of being a package is the old `.metasalmon-package` is no longer replaced.
At that 2026-09-25 record, metasalmonpy wrote `.metasalmonpy-package`, measured
on `main` `cae3d83`, so a package written by both carried both files. That then-
owed port took the name and content line from row 51 of `parity-deviations.md`,
without introducing a new register row. The Python port has now landed: both
implementations write, manage and recognise `.sdp-package` holding exactly
`sdp-owned\n`, ten ASCII bytes ending in one LF. Both retain the ordinary
SDP-CSV ownership fallback; neither removes the other's old sentinel, and the
Q14-approved change owes no read-both transition or migration. **Why not in the
same stream:** a hub claim covers one branch in one repository. Its metasalmonpy
queue item is `B-127`, which **landed 2026-10-06 as metasalmonpy #65**,
`3ebb3cf`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
the ICES helpers warn when the request fails.** Hub item **B-377** makes
`ices_code_types()`, `ices_codes()`, `ices_find_code_types()` and
`ices_find_codes()` warn, naming the request, when it is refused or answered
with an HTTP error, where they returned the empty tibble an answer of `[]` gets
and said nothing. The result is still that empty tibble, which is why it is a
warning and not an error. metasalmonpy's helpers give an empty `DataFrame` with
no warning in all three cases, measured on `main` `056fccc` by the second
2026-09-25 queue sweep. It is owed there as a port, not a register row, and is specified
under *What metasalmon 0.5.0 owes the mirror* in `parity-deviations.md`. **Why
not in the same stream:** a hub claim covers one branch in one repository. Its
metasalmonpy queue item is `B-378`, which **landed 2026-09-26 as metasalmonpy #68**,
`2d2ab2c`.

**The development version after 0.5.0 adds to what the port owes (2026-09-25):
a `codes.csv` row with no code value gets no semantic target.** Hub item
**B-276** carries out Brett's ruling of 2026-09-25 in metasalmon. Target
discovery forms no target for a `codes.csv` row whose `code_value` is empty, in
any role, and `review_semantics()` leaves one out of the queue when a
`semantic_suggestions.csv` written before the ruling still carries it, so every
call the review prints for such a column runs. metasalmonpy's discovery gives
such a row a target, read on `main` `c7be120`, so the fix is owed there as a
port, not a register row. The port is specified under *What metasalmon 0.5.0
owes the mirror* in `parity-deviations.md`. **Why not in the same stream:** a
hub claim covers one branch in one repository. Its metasalmonpy queue item is
`B-277`, which **landed 2026-09-26 as metasalmonpy #69**, `5b03724`.

**The development version after 0.6.0 adds to what the port owes (2026-09-26,
restated 2026-11-24 when the branch took in `main`): the Fraser coho example
data.** Pull request #204 (stream S12) ships the gold standard as
`inst/extdata/nuseds-fraser-coho-2023-2024-sdp/` and gives the 173-row starter
dictionary the gold standard's column text, roles and types, including the
NuSEDS definition of `AREA` as the sub-district. No R behaviour changed, so what
is owed is data. metasalmonpy ships only the 30-row sample, and that half owes
nothing: B-401 corrected the sample's `AREA` row on `main` while #204 was
open, #204 leaves that row as it is, and metasalmonpy's `data/column_dictionary.csv`
matched this package's byte for byte on 2026-11-24 (metasalmonpy `main`
`2530d07`). What metasalmonpy lacks is the starter dictionary and the gold
standard, which is parity-deviations row 46, whose open half is one shared
derivation script or one per repository. **Why not in the same stream:** the
stream's pull request was scoped to this repository, and it left the register's
port section and the queue to the hub.

**`B-197` owes metasalmonpy nothing, and that is a *measured* answer rather than
a deferral — which is why it is recorded here at all.** Every other entry on
this list is a port that exists and is waiting; this is the other outcome the
mirror contract admits, and the outcome nobody writes down, because "no port
owed" feels like the absence of work rather than a claim. It is a claim, it can
be wrong, and it decays the moment either package's dependencies move. The R
defect is that `dataone::CNode("PROD")` **performs I/O in a constructor**: a
test that only needs a node object with an `@identifier` reaches the production
Coordinating Node to get one. metasalmonpy has no counterpart because it has no
DataONE client library at all — `pyproject.toml` declares exactly two runtime
dependencies, `pandas` and `requests`, so there is no constructor there to do
I/O, and `knb_publication.py` speaks to the service through `requests` directly.
Measured 2026-09-16 against metasalmonpy `main`: `cn.dataone.org` appears
**four** times across `tests/test_knb_publication.py` and
`tests/test_knb_environments.py`, and none of the four is a call — three are
operands of an `assertEqual`/`assertNotIn` (`test_knb_publication.py:591`,
`test_knb_environments.py:140` and `:274`) and the fourth is an element of the
module-level `PRODUCTION_MARKERS` tuple (`test_knb_environments.py:46`). The
count and that split are given rather than "they are all assertions" because
the first draft of this paragraph said three and said they were all assertion
operands, and both halves were wrong — a grep total is not a reading of the
lines, and this is the second time in two days that a number written into prose
here was a copy of something nobody had counted. **What this does not say**, and the
distinction is the whole value of writing it down: it is not a finding that
metasalmonpy's suite makes no unnecessary live call anywhere. That is a wider
question about a different repository, it was not asked here, and if it is worth
answering it is worth its own item rather than an inference from this one.

**`B-142` owes metasalmonpy nothing either, and the answer is measured the same
way.** The R change makes six YAML reads pass `eval.expr = FALSE`, so an `!expr`
tag in the EML sidecar, the SDP rules document or the closure's declared paths
is never run as R code. metasalmonpy does not run one on any of those paths,
because none of its readers can. Measured 2026-09-23 against its `main` at
`3f8349a`:

- the sidecar goes through `_read_mapping_yaml()` (`eml.py:3704`, called from
  `eml.py:3841` and `knb_publication.py:1745`), using `_StrictSafeLoader`
  (`eml.py:3674`). That is a `yaml.SafeLoader` subclass whose only additions
  are a duplicate-key check and a timestamp-as-text constructor;
- the closure's paths go through `yaml.safe_load()` (`semantic_closure.py:864`);
- both rules reads go through `_rules_scalars()`, a regular-expression scan
  with no YAML library (`sdp_schema.py:383` and `:406`);
- the SSSOM header goes through `_parse_yaml_subset()` (`sssom.py:456`), which
  `B-189` **landed 2026-09-25 as metasalmonpy #51**, `012d04b`, pinning that
  the reader never evaluates the tag. This landing updates the follow-up status
  of the dated 2026-09-23 observation above.

With PyYAML 6.0.1 an `!expr` tag raises `ConstructorError` from both loaders,
and nothing runs.

**What this does not say** is that the two packages handle a tagged scalar
alike. They do not, and B-142 did not make them differ. On `main` before the
change (`12efe9d`), with yaml 2.3.12 and the option unset, R already returned
the tag's text and carried on, with a yaml warning. metasalmonpy rejects the
sidecar as "not valid YAML" on the EML and KNB paths, and on the closure path it
falls back to the default paths. Which side moves on each path was **`Q-62`**,
and Brett ruled it on 2026-09-25: refuse on every path, recorded in
[`questions.md`](questions.md). R's refusal on the EML and KNB paths is
**queue item `B-223`, separate from B-142**, which neither introduced the
difference nor changes it, and the closure path's refusal is `B-340` in this
package and `B-341` in metasalmonpy (`B-341` **landed 2026-10-01 as
metasalmonpy #93**, merged as `3aea9c1`).

**Q62 closure port landed, 2026-10-04.** `B-429` landed as metasalmonpy
pull request **#99**, merged as `91fc4207883430ef9856275d2008e426584cf6a7`.
The native undefined handle `path: !e!foo value` now refuses before either
closure output or sidecar bytes change, matching R's landed B-340 reader.
Tests-only `19e84519` and fix `818466b8` preserve unrelated malformed/nonmapping
fallback and known/core/bare/literal behavior. This completes
[Brett's Q62 ruling](questions.md) without a new deliberate parity difference
or numbered register row; [the dated reproduction](backlog.md) remains evidence.
R's three EML/KNB consumer reads landed in pull request **#266**, merged as
`b98b289969dcd0a149f8b752259978e20353a33c`, retaining the original B-223 partial
`47e54e98` and its honest six-failure RED.

**These are *not* part of the `0.4.0→0.5.0` window, and the distinction is
load-bearing rather than pedantic.** This paragraph called them "additions to the
window" until 2026-09-16, when closing that window made the wording
self-contradicting: the index would have said in one place that the window was
closed and in another that it had grown and most of its parts were still
open. A window is the gap between metasalmonpy's number and a *released* R
number, so work merged after `v0.5.0` sits in metasalmon's development version
and cannot be inside a window that ends at 0.5.0. **On the other reading no
version could ever be claimed**, because the gap to an unreleased R tree grows
faster than anyone ports it — which is exactly what the mirror contract means by
bumping on parity rather than on calendar. So: metasalmonpy 0.5.0 delivers
metasalmon **0.5.0**, truthfully; those ports, plus **B-179** above, are the
**next** window, which opens the day metasalmon cuts its next release. Which of
them have landed is queue state and lives in their item files under
`queue/items/`; this card deliberately does not answer that, because a card that
restates queue state is the copy that goes wrong.

*(Two corrections made 2026-09-16 in the merge that brought this paragraph to
`main`, both of which the paragraph's own rule predicts. The count read **three**
and omitted `B-144`, which reached `parity-deviations.md` through pull request
#117 while this paragraph was being written on another branch — the same drift in
the same direction, one file later. And the closure producer was described as
having **no queue item yet**: `B-165` was filed the same night on the branch that
became PR #123, so the clause was false before it merged. The sidecar-atomicity
addition above is deliberately **not** in this count: it satisfies the first two
criteria but is specified in register **row 53** rather than in that section, and
it is the one addition that did reach both places in the same change — the rule
being followed rather than another instance of its being broken.)*

**`B-3` owes metasalmonpy nothing either, and on this question the mirror was
already ahead.** B-3 gives metasalmon one chat-completions request builder,
`.ms_llm_chat_request()`, where it had two, and moves no behaviour, so there is
no behaviour to port. It is recorded because the structural question has an
answer on the other side too, and "the mirror already has it" is a claim like
any other: measured 2026-09-23 against metasalmonpy `main` at `3f8349a`,
`llm_review.py` builds its only chat request in `request_json()` (`:415`, the
POST at `:426`), and both of its LLM paths call it — semantic review through
`_request_json_with_retries()` (`:611`) and chat decomposition through
`_chat_choice()` (`chat_decomposition.py:279`). **What this does not say** is
anything about what the two implementations put *in* that request. They do not
send the same one, and the B-3 workpad records the difference, with its
evidence, as a candidate for a parity item rather than settling it here. It is
filed as the question `Q-54`.

**The closed window's port took one behaviour differently, recorded 2026-09-23:
a schema the options select, hub item `B-215`.** metasalmonpy's
`review_metadata()`, setters and validator collector read the bundled schema
whatever schema the options select, where R honours the selection, and `B-175`
kept that while taking R's default options offline. It is owed as a port, not a
register row, and is specified under *What metasalmon 0.5.0 owes the mirror* in
`parity-deviations.md`. Recorded there and here in the same change, as the rule
above requires. `B-215` **landed 2026-09-25 as metasalmonpy #47**, `ed5e22e`.
One part of that behaviour remained unported after B-215, tracked as `B-252`.
**This one is closed.** `B-252` landed as metasalmonpy pull request **#82** on
2026-10-05, merge `420a8058157fbbca701b29856f1d3e2d49cbb25f` from reviewed
publication `cd9f295173bf47874e4839a5504897d01ff5ff71`. The paired
R/Python probes narrowed it to direct dataset/table/codes inputs that genuinely
lack an optional field omitted by the selected schema, plus table inference's
minimal frame. Both writers preserve fields already present, including the
inference-supplied `update_frequency` and `constraint_iri`; R's
`.ms_align_cols()` keeps such extras after the declared columns. The dated
2026-09-30 correction in `parity-deviations.md` records the exact field examples,
probes, and proposed Python pull request 82 fix.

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

**`B-164` owes metasalmonpy nothing, because the shape it guards against has
nowhere to live there.** The R guard fails when a vignette relies on a global
`knitr::opts_chunk$set()` to keep display-only code out of the script
`R CMD check` tangles and runs. That needs two things: a global switch that
stops code running, and a later step that runs the code without it. metasalmonpy
has neither. Measured 2026-09-24 against its `main` at `3f8349a`: its ten
`.qmd` pages (`index.qmd`, `getting-started.qmd` and eight under `guides/`)
carry their code in plain fenced blocks such as ```` ```python ````, which
Quarto shows and never runs; the only brace-delimited cell is a
```` ```{mermaid} ```` diagram in `index.qmd`; no page and no `_quarto.yml` sets
`execute` or `eval`; and nothing extracts guide code to run it, since the
documentation workflow runs `quartodoc build` and `quarto render`, and
`pyproject.toml` configures no doctest. **What this does not say** is that the
Python guides' code works. Nothing runs it at all. Whether documentation code
should run is the question slice 6 of the
[S11 card](sequences/s11-vignettes-and-walkthroughs.md) raises for the R
walkthrough, and it is a different question from this one.

### salmon-domain-ontology (smn) — current **0.0.3**

| Version | Date | One line |
|---|---|---|
| 0.0.3 | 2026-08-14 | The alignment-pass release: imported W3C SOSA–PROV alignment, CONVENTIONS §5b + CI gates, methods as SKOS, `StatisticalModifierScheme`, `EscapementEstimate`; first release with a correct single ontology identity in the flat serializations |
| 0.0.2 | 2026-08-04 | Year, age-basis, and abundance modelling |
| 0.0.1 | 2026-03-29 | Abundance terms (PR 17) — snapshot only, never tagged/released |

Released via `make release VERSION=X.Y.Z` → immutable `docs/releases/` snapshots
+ tags + GitHub pre-releases. **Discrepancies:** 0.0.1 has a snapshot but no
tag or GitHub release; the 0.0.0–0.0.2 flat serializations declare module 01's
IRI as the ontology (generator defect, fixed from 0.0.3; immutable snapshots
keep the historic shape). There is **no `CHANGELOG.md`** in this repo — the
changelog exists only as a generated block inside the WIDOCO `docs/` output,
which is why this index carries more smn history than the others.

**`main` has moved past the tag here too** (5 commits ahead, checked
2026-08-18): PR #26 (*one name per term, and only for terms smn owns*) and PR
#28 (commons routing, docs only) both merged after `0.0.3`. Cite the commit.
The live proposal on top of this is draft **PR #27**, which is `CONFLICTING`
and needs a rebase — see the [S9 card](sequences/s9-ontology-alignment.md) for
the five decisions it is waiting on.

### dfo-salmon-ontology (gcdfo) — current **0.0.9**

| Version | Date | One line |
|---|---|---|
| 0.0.9 | CHANGELOG dates it 2026-08-16; **tagged `0.0.9` and released 2026-08-17** — the repo's **first** tag | The S9 step-3 boundary published as data: a 32-row SSSOM set, four `gcdfo:` object properties **removed**, one class re-namespaced, the WSP Conservation Unit definition ("wild salmon"), the WebVOWL normalizer fix + ADR-007, and `make check-modules` |
| 0.0.8 | 2026-03-29 | Enhancement-status vocabulary, RemovalReference, abundance data-type classes |
| 0.0.999 | 2026-01-30 | Pre-1.0 "beta" versioning adopted; JSON-LD docs pipeline |
| 0.0.2 | 2025-01-07 | Initial structure, SKOS schemes, ROBOT toolchain |

**0.0.9 is a breaking release for consumers holding retired IRIs** — four
object properties are gone and one class moved namespace. `mappings/gcdfo-to-smn.sssom.tsv`
carries replacement rows so a dataset holding a retired IRI can resolve it.

**`main` has moved past the tag: three merges are unreleased** (re-checked
2026-08-18; `origin/main` is 7 commits ahead of the tag). PR #83 (deletes
the dead WebVOWL stabilizer and its orphaned stamp — backlog #81/#84), PR
#86 (the **Pacific fishery management area** SKOS vocabulary:
`gcdfo:PacificFisheryManagementAreaScheme` plus **48** concepts from SOR/2007-77
Schedule 2, S9 step 7 ruling A1), and PR #87 (routing durable salmon knowledge
to the commons — docs only) all merged *after* the 0.0.9 tag. They are on
`main` and the PFMA vocabulary sits in the CHANGELOG's `[Unreleased]` section,
so a consumer pinning the tag or the release object sees none of it — the same
reachable-by-branch, unreachable-by-pin state PSC alpha.3 is in below. Cite the
commit, not 0.0.9.

**This repo is under `dfo-pacific-science/`, not `salmon-data-mobilization/`** —
the only hub member in a different GitHub org, and `0.0.9` is still its only
tag. PR #87 also merged with no Kanban item, against that repo's own
`AGENTS.md` requirement; recorded as a process exception in the
[S9 card](sequences/s9-ontology-alignment.md).

**Discrepancies:** the sequence is non-monotonic (0.0.999 predates 0.0.8); the
CHANGELOG documents that as an abandoned numbering experiment and the version
line deliberately does not exceed it. Tags before 0.0.9 do not exist and are
**not** being backfilled — 0.0.9 is where the tag-and-release practice starts,
the same call made for metasalmon at 0.3.0.

**A gap 0.0.9 exposed and did not close:** `docs/releases/<version>/` snapshots
are written by `make release-snapshot` and never touched by `make ci`, so the
CI drift gate structurally cannot see a stale snapshot. The 0.0.9 snapshot had
been cut before the Conservation Unit definition change merged and **would have
published the superseded definition with every gate green**. Caught by hand and
re-cut before release. The fix — a CI check comparing
`docs/releases/<current owl:versionInfo>/` against `docs/`, scoped to the
current version so older snapshots stay free to diverge — is logged in that
repo's `docs/tech-debt.md` with its retirement condition.

### smn-data-pkg (SDP spec) — current **sdp-0.3.3**

| Version | Date | One line |
|---|---|---|
| sdp-0.3.3 | 2026-11-24; tag and release the same day, on `466d3e8` | The methods prose states the ruled `skos:broader` path to a `sosa:Procedure` (B-167); the minimal example's placeholder IRIs become released `gcdfo:SpawnerAbundance` and `smn:NaturalOrigin` (B-99). No rule or schema constraint changes. B-443 (metasalmon pull request 295, recorded 2026-12-07) and B-444 (metasalmonpy #126, merged 2026-12-12) moved the two packages' pins to it, and B-444 recopied metasalmon's regenerated conformance fixtures, because a packet's bytes move with the pin. On 2026-12-12 no release of either package carried it. Which tag each package pins now is the generated table under *The spec-version spread* below [amended 2026-12-12: this cell stated each package's pin by hand, and its metasalmonpy half went stale when B-444 landed] |
| sdp-0.3.2 | 2026-09-26; tag and release 2026-09-27, on `6806319` | The dataset licence is recommended, not required; a method term qualifies through a `skos:broader` path to a `sosa:Procedure`; descriptor field entries may carry the dictionary's semantic keys; `temporal_start`/`temporal_end` accept an ISO 8601 UTC instant; the release workflow. `sdp-0.3.1` was filed but never tagged, and its entries ship here |
| sdp-0.3.0 | 2026-08-14 | **Breaking:** methods leave the column dictionary (three placements, no registry); `statistical_modifier_iri` added; frozen-profile versioning (v0.3 URL) |
| sdp-0.2.0 | tag cut 2026-08-14; **no changelog heading of its own** — see below | Frictionless-first schemas, v0.2 profile, `sdp.rules.yaml`, canonical `metadata/`+`data/` layout |
| 0.1.1 | 2026-01-14 (malformed in changelog) | I-ADOPT component columns in `column_dictionary.csv` |
| 0.1.0 | 2025-12-21 | Initial specification draft |

**0.2.0 got retroactive *content*, not a retroactive dated entry — there is no
`## [sdp-0.2.0]` heading in `CHANGELOG.md` at all.** (Corrected 2026-08-21;
this index asserted the opposite.) The headings run `## [Unreleased]`,
`## [sdp-0.3.0] - 2026-08-14`, `## [0.1.1]`, `## [0.1.0]`, and the entire
sdp-0.2.0 body of work sits *inside* the 0.3.0 entry as a second
`### Added`/`### Changed` pair, beneath a `### Fixed` note recording that it
"had no dated changelog entry". The visible consequence is that **one version
entry both removes and adds `metadata/methods.csv`** — removed in its own
breaking `### Changed`, added again in the nested 0.2.0 `### Added` — so
reading sdp-0.3.0's entry to learn what sdp-0.3.0 changed returns two eras at
once. *Retires when:* those nested blocks are lifted under their own
`## [sdp-0.2.0] - 2026-08-11` heading; delete this note in the same change.

Both `sdp-0.2.0` and `sdp-0.3.0` annotated tags were cut 2026-08-14
and pushed — they carry metasalmon's pinned remote schema source, which is
why they exist — but neither has a corresponding GitHub Release object
(remaining release mechanics are S6 item 3 / S1 cross-repo work).
*(Corrected 2026-09-27: smn-data-pkg's release workflow published the
`sdp-0.3.0` GitHub Release on 2026-09-26 without moving the tag, and cut
`sdp-0.3.2` as a tag and a release together. `sdp-0.2.0` still has no release
object.)*

**The spec-version spread — four consumers.** The earlier count of three eras and two current consumers described the period after B-198 and before the Python #76 source merge. Checked 2026-08-21 against the sibling checkouts; the metasalmonpy
row re-checked 2026-08-22 after S10 chunk A. No single repo can
see this table, which is the reason the hub carries it.
*(Re-checked 2026-09-27, when `sdp-0.3.2` was cut: both packages'
`dataset.schema.json` on `main` is still byte-identical to `sdp-0.3.0`'s and
differs from `sdp-0.3.2`'s, so neither is current until B-198 and B-199 land;
the shipped examples declare `sdp-0.3.2` at its tag.)* *(Re-checked 2026-09-27
for B-198: the eight files metasalmon's schema loader reads are byte-identical
to `sdp-0.3.2`'s and its pin names that tag, so it is current; metasalmonpy is not
until B-199.)*

**What the two packages pin and vendor** is generated from each package's
bundle manifest (`inst/extdata/sdp-bundle-manifest.json` in this tree, and
metasalmonpy's `data/sdp-bundle-manifest.json`, read from its `main` in CI) and
from the newest `sdp-` row of the spec release table above. Each package
vendors every file its schema loader reads (the six metadata schemas, the v0.3
profile and `sdp.rules.yaml`) byte for byte from one tag; its manifest names
the tag, the commit and each file's SHA-256; its remote pin names the same tag;
and its own tests hold the three together. A package either one writes with a
blank `spec_version` declares that tag in `dataset.csv$spec_version` and in
`datapackage.json`'s `sdp.specVersion`. `python3 scripts/hub_sdp_pins.py check`
fails in the parity-registers workflow when the block is stale, and `render`
rewrites it; lint's `sdp-pin-in-prose` rule fails on a present-tense pin
written anywhere else.

<!-- hub:generated:sdp-pins -->
<!-- Generated from each package's SDP bundle manifest and the spec release table above. Edit those, not this block; regenerate with `python3 scripts/hub_sdp_pins.py render`. -->

| Package | Pins and vendors | Bundle commit | Files | Newest spec release? |
|---|---|---|---|---|
| `metasalmon` | `sdp-0.3.3` | `466d3e8` | 8 | Yes |
| `metasalmonpy` | `sdp-0.3.3` | `466d3e8` | 8 | Yes |

The two manifests list the same 8 files with the same SHA-256 values.
<!-- /hub:generated:sdp-pins -->

| Consumer | Declares or pins | Current? |
|---|---|---|
| `metasalmon` | The generated table above | The generated table above |
| `metasalmonpy` | The generated table above | The generated table above |
| `smn-data-pkg`'s own shipped examples | `minimal-example` and `mixed-grain-example` both declare `"specVersion": "sdp-0.3.3"` at the `sdp-0.3.3` tag [amended 2026-12-12: this read `sdp-0.3.2` at the `sdp-0.3.2` tag, true until `sdp-0.3.3` was tagged] | Yes |
| the Fraser recipe (`psc-data-transformations`, external) | Pins engine `metasalmon` **0.1.8** at revision `886e01d` | No |

**Pin history of the two packages, dated.** The present is the generated table
above; these rows record how each pin moved and are never edited to say what
holds now.

| Package | History |
|---|---|
| `metasalmon` | B-198 (2026-09-27) moved the pin and the vendored bundle from `sdp-0.3.0` to `sdp-0.3.2`, and B-443 (metasalmon pull request 295, recorded 2026-12-07) moved them to `sdp-0.3.3`, at smn-data-pkg `466d3e8`. [amended 2026-12-12: until the generated table replaced it, this package's consumer row stated the current pin by hand and marked it current] |
| `metasalmonpy` | B-444 (metasalmonpy #126, merged 2026-12-12) moved `SDP_SPEC_TAG`, the remote-loader default and `data/sdp-bundle-manifest.json` to `sdp-0.3.3`, binding the same eight files to commit `466d3e8` with the same SHA-256 values as metasalmon, and the default inferred spec version with them; the consumer row's "Yes" had been stale from B-443 until then. **Verified Python #76 source (`2026-10-06`):** Vendors **sdp-0.3.2**; `SDP_SPEC_TAG` and the remote-loader default name that release tag, and `data/sdp-bundle-manifest.json` binds the eight files the remote loader reads (six metadata schemas, the v0.3 profile and `sdp.rules.yaml`) to commit `6806319c6e88d14064688be7f981e8735269c558` with the same SHA-256 values as metasalmon. The default inferred `dataset.csv$spec_version` and the descriptor `sdp.specVersion` use `sdp-0.3.2`; an explicitly declared dataset version remains preserved, and callers can still select another schema source or base URL. **Historical 2026-08-22/2026-09-25 consumer wording, retained verbatim:** Vendors **sdp-0.3.0** since S10 chunk A (2026-08-22): a verbatim copy of the upstream tag, with `SDP_SPEC_TAG` and the remote-loader pin moved in the same change; stamps `sdp-0.3.0` into `dataset.csv$spec_version` and `datapackage.json` `sdp.specVersion`. `sdp.rules.yaml` is the one exception to the tag copy: B-166 re-vendored it from smn-data-pkg `main` (metasalmonpy #52, `4cc9ea8`), as metasalmon #120 did, so metasalmonpy's nine vendored files are byte-identical to metasalmon's (measured 2026-09-25, and true until B-198 moved metasalmon's to `sdp-0.3.2`). **Current? cell after Python #76, retained verbatim:** **Yes**, for the source verified after Python #76. This SDP patch identity does not release or bump the Python package. **Historical previous Current? cell, retained verbatim:** **No** since `sdp-0.3.2`: B-199 re-vendors from that tag. Until then **Yes** — and the package *version* is now 0.4.0 too, released 2026-08-24 once Q7 was ruled; this cell read "stays 0.2.1 pending Q7" while the bump was outstanding [amended 2026-12-12: these records sat in this package's consumer row until the generated table replaced it] |

Two things the spread made visible, both now resolved. First —
resolved at S10 chunk A (2026-08-22): the vendored Python bundle used to carry
`schema/frictionless/metadata/methods.schema.json`, a file the spec repo **no
longer has** since sdp-0.3.0 removed that registry, so metasalmonpy validated
against a schema with no upstream. The chunk-A bundle swap removed it, the pin
and the bundle moved together exactly as the retirement condition required,
and `PARITY.md` rows 27 and 38 are marked converged; metasalmonpy's
`SDP_METHODS_COLUMNS` is now a frozen legacy contract for *reading* 0.2.x-era
packages, not a read of any schema. Second — resolved at `sdp-0.3.2`
(2026-09-27): **the spec repo shipped examples of the version it superseded**,
so the normative document and its own demonstrations disagreed. smn-data-pkg
#11 moved both examples to `sdp-0.3.2`, the version their tag names.

**Local checkout note (resolved 2026-08-13):** the dirty
state was abandoned metasmn-rename leftovers — preserved on local branch
`attic/abandoned-metasmn-rename-2026-06`, main fast-forwarded. Note PR #2
added a `methods.csv` registry the S8 method model removes; the port unwinds
it.

**`AGENTS.md` is now git-tracked here** (PR #5, merged 2026-08-18) — it had
been git-ignored since the initial commit, so the repo's own agent guidance
was invisible to every fresh clone. `main` is 2 commits past the `sdp-0.3.0`
tag as a result; both are that change. The same defect was fixed in
metasalmonpy at PR 0, and the mirror contract in this repo's `AGENTS.md`
already forbids ignoring those files.

### psc-salmon-vocabularies (PSC CV) — latest **tag** v0.1.0-alpha.2; alpha.3 is **merged to the default branch but untagged**

| Version | Date | One line |
|---|---|---|
| v0.1.0-alpha.3 | merged to the default branch (`8769597`, "Merge FAIR mapping products and alpha.3 integration"); **no `v0.1.0-alpha.3` tag and no GitLab Release object exist** | smn 0.0.3 anchoring: strict SSSOM 1.1 with nine `prototype_accepted` broadMatch rows and one visibly deferred proposal |
| v0.1.0-alpha.2 | 2026-07-31 | Prior prerelease vocabulary build (provisional, not an adopted PSC standard) |
| v0.1.0-alpha.1 | 2026-07-31 | First prerelease — tag only, no GitLab Release object |

Byte-pinned `releases/<version>/` dirs with per-artifact sha256 manifests;
GitLab.

**Read the merged/untagged distinction carefully — it changes what a consumer
gets.** MRs !8 and !5 have both merged, so `public/release/v0.1.0-alpha.3/` and
`public/integrations/campmodelinput/v1/v0.1.0-alpha.3/` are present on the
default branch. But the repository's tag list still ends at `v0.1.0-alpha.2`, so
anything pinning by tag or by Release object still resolves to alpha.2 and sees
none of it. Alpha.3 is therefore reachable by branch and unreachable by pin: a
state that reads as "released" to anyone who checks the tree and "absent" to
anyone who checks the tags. **Do not cite alpha.3 as a released product until a
tag exists** — cite the commit.

**PSC-0A content** (unchanged by the merge): it preserves the versioned
alpha.1/alpha.2/alpha.3 CAMP Adapter routes, defers the unsupported
PSC-CV-000017 composition, declares SSSOM 1.1, records PSC CC BY 4.0 as the
mapping-set licence, and serializes per-relationship dates. The nine-row
PSC-to-SMN set passes metasalmon's strict 0.2.6 reader. Good interoperability
evidence; still not the stable PSC-1 product-profile fixture a consumer child
requires, and tagging alone would not make it one.

**alpha.3's smn pin is mixed, and a reader who checks one row will get the wrong
answer** (observed 2026-08-21). `public/release/v0.1.0-alpha.3/` pins smn at
**`f7205ee`** for the 0.0.3 release TTL — the `manifest.json` and
`external-sources.json` entries for `docs/releases/0.0.3/smn.ttl`, and the
provenance column on the nine `EnumerationMethod` mapping rows — while other
rows in the *same* release still cite **`b6978b0`**: the `CONVENTIONS.md`
source entry in both files, and the `sdo-alignment-gap.md` rationale whose whole
argument is about what was true at that older commit. Two smn commits inside one
byte-pinned release is not automatically an error — the gap document is a
historical argument and re-pinning it would falsify it — but nothing in the
release says which rows are lagged on purpose. *Retires when:* alpha.3's
manifest states, per source entry, whether its pin is current or deliberately
historical; until then cite the specific entry, never "alpha.3's smn pin".

### salmon-knowledge-commons — **no releases, and no versioning scheme yet**

| Version | Date | One line |
|---|---|---|
| *(none)* | — | No tags, no release objects, no declared content-versioning scheme. `okf_version: "0.2"` names the *format* the bundle is written to, not a version of what it says |

Newest member of the domain, added 2026-08-17. **Private.** Created 2026-08-17
(`2026-08-18T01:50Z`); zero tags and zero release objects, re-checked
2026-08-18. **It cannot be pinned by version at all — only by commit SHA.**

**The concept and gap counts live in the
[domain card](domains/salmon-data-ecosystem.md)'s admission note and nowhere
else.** *(Until 2026-09-25 this entry restated them — "eleven concepts and 24
gaps", the eleven titles, and the mint-target split, all measured 2026-08-18 —
and was 43 concepts and 69 gaps stale when the restatement was removed under
the one-home rule. Whether any card is human-verified is the domain card's to
say too.)*

It is an **upstream OKF v0.2** bundle, not a PSC-profile one, and that is a
decision rather than an oversight: the PSC profile's closed card schema rejects
`sources`, `verified`, `generated`, `stale_after`, and `resource` — the fields
the commons exists to carry — so `psc-okf`'s profile check is not its
validator, and the capture-tier command this bundle documents does not apply
to it.

**What a later refresh should and should not do here.** A versioning scheme is
a decision nobody has made, so do not invent one for this table; "no releases"
is the finding, not a hole in the index. This entry retires the moment the
repository declares a scheme or cuts its first tag, and until then the correct
citation for anything it contains is a commit.

### salmon-data-standards-workshop — commit-cited curriculum

| Version | Date | One line |
|---|---|---|
| No local release tag; cite commit | 2026-09-08 | Published two-day curriculum [`27e0ced`](https://github.com/salmon-data-mobilization/salmon-data-standards-workshop/tree/27e0cede5709de4bfebb9894c45a038259305456): 12 chapters, 720 minutes; local checks and deployment passed; public chapters and ZIP verified. |
| No local release tag; cite commit | 2026-09-08 | Published Day 1 baseline [`190df307b4e486d97f9899fa26c4bdff376a66dd`](https://github.com/salmon-data-mobilization/salmon-data-standards-workshop/tree/190df307b4e486d97f9899fa26c4bdff376a66dd): seven human-first chapters, 360 minutes, one unchanged 173×14 Fraser Coho 2023–2024 source; metasalmon 0.5.0 / metasalmonpy 0.4.0. |

The workshop is the eighth ecosystem member under Brett's 2026-08-24 ruling;
[S4](sequences/s4-workshop-rebuild.md) owns its current curriculum state.
The authorized Day 2 expansion adds five chapters (60/75/90/75/60 minutes)
for another 360 minutes of semantic practice and contribution stewardship.
Implemented and pushed directly to `main` at [`27e0ced`](https://github.com/salmon-data-mobilization/salmon-data-standards-workshop/tree/27e0cede5709de4bfebb9894c45a038259305456)
on 2026-09-08. Local rendering, links/downloads, vocabulary/model/bridge checks
and both pinned request-preview lanes passed. The [deployment workflow](https://github.com/salmon-data-mobilization/salmon-data-standards-workshop/actions/runs/34304171873)
passed; the public chapters and ZIP were verified against the committed
content on 2026-09-08 (Pacific time). The [2026-09-08 evidence card](workshop-curriculum-and-sdo-guidance-2026-09-08.md)
records the baseline, API preview checks, and draft SDO documentation findings.

The install/lockfile split and missing primary-key explanation described in
the August history are superseded by the present lesson. Python's missing
native R review/setter capabilities remain stated. The technical reference
still awaits Bruno and Tom's scientific review; the independent-validator
mismatch, live free-provider rehearsal, and verified public KNB record remain
unresolved as recorded in the kit. A deployed teaching site is not a successful
catalog deposit. Historical PR/CI details remain in S4, not as current release
claims here. This update introduces no lesson release/versioning scheme.

### salmon-science-foundry — **no releases, and no repository yet**

| Version | Date | One line |
|---|---|---|
| *(none)* | — | The repository does not exist, and neither does the GitHub organization intended to hold it: the institute was renamed to Symecology Institute on 2026-09-09 and creating the organization is deferred, because a rename releases the old name for anyone to claim and nothing before Stage A week 3 needs it. The [Foundry execplan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md) proposes a Tier 0 runtime ladder v0.0.1 to v0.1.0, and a SalmonBench v0.1 that the plan put under `bench/` and Brett's Q26 ruling of 2026-09-05 moved into a separate institute repository; none of it has a commit, a tag, or a release object |

Ninth member as of Brett's Q19 ruling of 2026-09-05, added here on 2026-09-09 in
the same change as the domain-card row. **"No releases yet" is the finding, not a
hole**, and the same reading applies here as in the commons section above: do not
invent a versioning scheme on this table's behalf. **SalmonBench gets no
section**, because Q19 admitted `salmon-science-foundry` alone and Q26 made
SalmonBench a separate institute repository; it earns one if this hub comes to
sequence its work directly, which is a question owed to S14, and not because it
is mentioned here. Every release from the Foundry's first tag follows the
0.3.0-forward policy, an annotated tag plus a GitHub Release, and gets a Zenodo
DOI. What it pins instead of versioning itself: metasalmon (a release),
metasalmonpy (a release), `sdp-` (a tag), smn (a release), gcdfo (a commit or
tag), and a commons commit; add a row to the spec-version spread table above the
moment the first pin exists. *Retires when:* the first tag exists.

### smn-sci-plgn (Salmon Science Research plugin) — current **v0.2.2**

| Version | Date | One line |
|---|---|---|
| [`v0.2.2`](https://github.com/salmon-data-mobilization/smn-sci-plgn/releases/tag/v0.2.2) | 2027-01-01 | Pins metasalmon and metasalmonpy `v0.6.4`, and says everything that strict validation refuses. Closes B-499, B-473 and B-500. |
| [`v0.2.1`](https://github.com/salmon-data-mobilization/smn-sci-plgn/releases/tag/v0.2.1) | 2026-12-23 | Pins metasalmon and metasalmonpy `v0.6.3`. |
| [`v0.2.0`](https://github.com/salmon-data-mobilization/smn-sci-plgn/releases/tag/v0.2.0) | 2026-10-30 | Pins metasalmon and metasalmonpy `v0.6.0`. Carries `sdp-semantic-review`, the harness skill that judges a review packet, which is the route to model judgement that B-329 waits on. |

The tenth member, admitted 2026-11-24 on Brett's word, so that the skills stay
current with the tools this hub releases. The rule is in `AGENTS.md`, "The
`smn-sci-plgn` skills follow the tools". *(Measured 2026-11-24, in `skills/` only: the skills name
metasalmon or metasalmonpy `v0.6.0` 17 times and no `sdp-` version, so they are
current with both packages' latest release and need no edit for the spec's
`sdp-0.3.3`. The eval packets under `evals/` are a different case: they carry
`sdp-0.3.2`, the version the v0.6.0 packages write, and move when the packages
re-vendor, through B-443 and B-444. The plugin's `main` was at its `v0.2.0` tag.)* The next move they owe is to the release that removes the
in-package model call, B-329 and B-330. That is queue item B-442. The move to the current 0.6.x release, which they missed at `v0.6.2`, is B-456. *(Measured 2026-12-15 at the plugin's `87836e4`: `skills/` names `v0.6.1` 31 times across 10 files, though `v0.6.2` was tagged 2026-12-08, and 9 eval packets under `evals/sdp-semantic-review/` read `sdp-0.3.2`, while B-443 and B-444 moved both packages to `sdp-0.3.3`.)*

---

## Open decisions

Questions this bundle has surfaced that **Brett has not ruled on**. They live
here so they stop being re-derived, not so they can be quietly settled. Writing
a preference into a card as though it were a ruling converts a recon finding
into a fake decision, and afterwards nothing downstream can tell the two apart —
which is worse than leaving the question open, because an open question at least
looks like one. Each entry names its options and what the ruling unblocks.
**Do not resolve one by editing another card to match your preferred answer.**

**A ruled entry stays here, in place, with its ruling stated at the top and its
heading unchanged** — other cards link to these anchors, and an entry that
disappears on being answered takes every link with it. OD-1 is the first, ruled
2026-08-24; the full index of decisions and their status is
[questions.md](questions.md).

### OD-1 — Which membership test governs, and is `salmon-data-standards-workshop` the eighth member?

> **RULED 2026-08-24 (Brett) — option B.** *"sounds good I will take your
> suggestions."* Kept in place, with its heading unchanged, so every existing
> link to this anchor still resolves; a ruled entry stays where it was and says
> so rather than vanishing. Hub question: [Q10](questions.md).

**The ruling.** The **sequencing** test governs: *a repository is a member when
this hub sequences that repository's work.* The **input** test — a repository
joins when its output is an input to this pipeline — **is deleted** from the
*Domain allowlist* rule above, which now states the sequencing test alone. That
deletion was this entry's own retirement condition, and it is the half that is
easy to skip: leaving both tests alive is how the pair regrew after 2026-08-17.

Three consequences, all applied in the same change:

- **`salmon-data-standards-workshop` is the eighth member.** Its release-index
  section below is a member row. The allowlist was eight rows when this was
  ruled; `salmon-science-foundry` was admitted 2026-09-05 under this same test
  (Q19) and `smn-sci-plgn` on 2026-11-24, and the live list is the generated
  one in the domain card. The ordinal here is the workshop's position, not a
  live count.
- **`psc-data-transformations` stays external**, as a typed *requirements-driving
  consumer* edge. Its pin on metasalmon 0.1.8 at `886e01d` is a compatibility
  constraint this package should know about — **not an obligation on it** — and
  its substance stays in S13.
- **`salmon-knowledge-commons` keeps its membership**, restated in sequencing
  terms in the domain card (this hub sequences work that lands there: S12's two
  ontology gaps, S9's term-request routing, gcdfo PR #87's knowledge routing).
  Option B said that restatement would be required, and it is the weakest link
  in the ruling — the place to re-examine if any part of it is wrong.

**And "seven repositories" is no longer a count anyone maintains.** The count
went seven to eight to nine between 2026-08-24 and 2026-09-05, and to ten on
2026-11-24, and each move was made by hand in the domain card, this card's
frontmatter and body, the hub-coordination context, and the S6 card. Since
2026-11-24 the count and the list are generated from `queue/config.yaml` into
the domain card, which is the one place, and lint's `member-count-in-prose`
rule catches the shapes those copies took. That met this paragraph's
retirement condition (the restatements derived rather than written, and one
place named instead of five); it stays as the record of why the count is
generated.

The original four candidate rulings, and what each one
would have cost, are in this file's history; they are not reproduced here,
because a menu of rejected options beside a ruling is what makes a ruled decision
read as still-open.

### OD-2 — What does "the KNB test environment" mean?

> **RULED 2026-08-22 (Brett), option A.** Kept in place with its heading
> unchanged, as OD-1 is, so that every existing link to this anchor still
> resolves. The ruling goes here, below the heading, and not into it: appending
> it to the heading changed the generated anchor and broke the four inbound
> links in this card and in the S3 and S4 sequence cards, which is exactly what
> the convention above exists to prevent.

**Ruling: A — a distinct DataONE test node.** Recorded as
[Q1](questions.md) and in the [S3 card](sequences/s3-knb-staging.md), and
restated here because this heading is the link target and the convention is
that a ruled entry stays in place with its heading unchanged. Develop data
packages against the test endpoint first, then post to production once they
look good. Verified read-only the same day:
`https://dev.nceas.ucsb.edu/knb/d1/mn/v2/node` answers 200 as
`urn:node:mnTestKNB`, registered in the DataONE staging coordinating node;
production is `urn:node:KNB`. So `S3 ──► S4` holds as drawn.

**This entry read "unruled" for eighteen days after the ruling** (2026-08-22 to
2026-09-09), while `questions.md` and the S3 card both carried the answer.
That is the decay this bundle's own conventions exist to prevent, and it is
the reason step 0 of the coordination change is to make every state fact live
in one place. What remains open is not the ruling but two of Brett's own
actions: obtaining a dev.nceas token, and one end-to-end test deposit.

The original framing is kept below because the discarded options are the
record of what was decided against.

The [S3 execplan](plans/2026-08-11-knb-environments-and-workshop-rebuild.md) and
`psc-data-transformations` described incompatible things by the same name; the
evidence for both sides is in the external-edge notes above.

| # | Possible ruling | Consequence |
|---|---|---|
| A | A **distinct DataONE test node** — STAGING network, `urn:node:mnTestKNB`, zero replicas, separate token — as the S3 execplan assumes | `S3 ──► S4` holds exactly as drawn: S3 builds the switch, S4 teaches against the test node |
| B | A **restricted persistent version on production KNB** is the rehearsal, as `psc-data-transformations` asserts and has already implemented | **The `S3 ──► S4` arrow dissolves.** The rehearsal already exists in shipped form, so S4 stops being hard-blocked and instead needs the private-review path documented and taught |
| C | **Both**, as two values of `knb_environment` | S3 grows rather than shrinks: it must build and distinguish both, and S4 must teach which one a first-time depositor should reach for |

**Unblocked:** the hard `S3 ──► S4` arrow in the sequencing diagram below —
S4's only remaining hard blocker. Ruling A holds the arrow as drawn.
*Retired 2026-09-09*, its condition ("Brett rules") having been met
2026-08-22.

---

## metasalmon current state

**Tagged: 0.6.3** (`v0.6.3` at `8e7512c1`). **Bumped: 0.6.4** together with
metasalmonpy. The release sequence:

| Release | What |
|---|---|
| 0.2.0 | All nine P0 defects — installable again, truthful schema contract, lossless SDP round trip, byte-reproducible artifacts, external text can no longer be a cli template |
| 0.2.1 | #43 last locale-dependence · #62 last hardcoded contract value |
| 0.2.2 | #45/#46/#50 — term-index caches actually prevent work; a failed vocabulary lookup no longer looks like an ontology gap |
| 0.2.3 | #47/#51/#52 — dry runs re-plannable; LLM providers retry and honour `Retry-After`; BioPortal key out of the URL |
| 0.2.4 | #54 missing-value contract · #72 `ms_setup_github()` default · CI optional deps, non-C ambient collation, runnable examples |
| 0.2.5 | #73 credential redaction covers qualified token names |
| 0.2.6 | #77 tidy foundations — primary-key uniqueness, wide-format warning, placeholders surfaced |
| 0.3.0 | #76 sdp-0.3.0 method placement model — dictionary swaps `method_iri` for `statistical_modifier_iri`, registry removed, `migrate_sdp_methods()`, placement validation, spec-tag schema pin |
| 0.4.0 | S3 KNB environments (a deposit can be rehearsed) and the post-0.3.0 fix stream — #93 item 2, #94, #96–#102, #85, #88 — plus two S11 vignettes |
| 0.5.0 | S5 R-native review and editing — #74, #118, #60's accessor clause; nine new exports and the two accessors, and the spreadsheet leaves the documented path |
| 0.6.0 | S16 step 1 — model judgement leaves the package: the review-packet writer and ingester on a contract shared with metasalmonpy, the in-package model call deprecated; plus tern M-12's pinned smn and gcdfo release reads. Bumped 2026-10-15 |
| 0.6.1 | Joint patch — unsupported-source reporting, measurement queries and paired-unit ties; the complete Fraser coho example ships in R. |
| 0.6.2 | Joint patch — the Commons gap reader holds `mint_target: profile` gaps as `profile-target`. |
| 0.6.3 | Joint patch — SSSOM `predicate_modifier` `Not` validated as SSSOM defines it; the `sdp-0.3.3` pin and bundle; the CC BY 4.0 licence and `CITATION.cff`. |
| 0.6.4 | Joint release — data loss and wrong reads repaired in both packages, recorded review decisions kept, and every rule of the specification checked. |

S8's 0.3.0 merged 2026-08-15 (PR #39, merge `5a37b11`, five review rounds)
and is tagged and released per the 0.3.0-forward tagging policy.

**0.4.0 closes the release gap**, cut 2026-08-24 per Q7. It carries 153 commits
of post-0.3.0 work: a genuinely new user-facing capability (`knb_environment`
on `publish_sdp_to_knb()` and `write_eml_from_sdp()`), one new export
(`nuseds_estimate_classification_crosswalk()`), and twenty fix entries, several
of which change observable behaviour — hence a **minor** bump rather than a
patch. `DESCRIPTION` is bumped only in the release PR, which is why `main`
self-reported `0.3.0` for nine days while carrying all of it. That condition
is over for this repo; it still holds for gcdfo and PSC above, so keep citing
the commit there.

**0.5.0 releases S5**, cut 2026-08-25 — 35 commits on top of `v0.4.0`. It is a
**minor** for the reason 0.4.0 was not quite: nine new exported functions and a
materially new workflow, with nothing renamed, removed, or changed in
documented return shape. **#58 (condition classes) wanted a breaking bump and
was deliberately left out of it** — judged 2026-08-25, on the grounds that ~450
mechanical call-site edits share no code with the review flow and bundling them
would make both harder to review. #59 was likewise outside 0.5.0 and landed
separately in PR #243 on 2026-10-01. Two narrow
byte changes ship inside the minor and are stated in the NEWS entry rather than
implied: `semantic_suggestions.csv` gains a `decision_reason` column, and an
in-memory SSSOM mapping set carrying a typed column renders canonically through
one renderer instead of two.

Post-0.3.0, `main` has taken S11 slice 2's two vignettes (PR #46), the
statistical-modifier ranking preferences and honest dry-run previews (PR #47,
merge `6c6acb8`), the single-owner IRI whitespace predicate (backlog #85, PR
#52), dual-provenance reproducibility-manifest validation (backlog #88, PR #58),
`smn` ranked above `gcdfo` at the cause (PR #64 — the first application of
Brett's 2026-08-17 mirror ruling, where R was the side that moved), descriptor
adjudication and the `datetime` observation dimension (PR #65), and
platform-independent zero-padding of calendar years below 1000 (PR #70, backlog
#94 — a real cross-platform byte divergence, where metasalmonpy was already
correct); and the write-side half of backlog #93 (`write_salmon_datapackage()`
wrote `Date` columns in a form this package's own reader could not parse) merged
as PR #71 on 2026-08-21, confined to `Date` because readr's `POSIXct` output was
measured already correct. The eight 2026-08-21 recon defects merged as **PR #75**
(backlog #93-item-2 and #96–#102): the descriptor builder no longer destroys a
package directory on a Date-typed `temporal_start` (with the honest caveat that
the unlink-before-abort *ordering* was its own open half — retired 2026-08-22 by
making the write path transactional, branch
`fix/2026-08-22-abort-safe-write-path`; the smaller `create_sdp()` sidecar shape
it exposed is backlog #111), gap
detection now reports `no_candidates` instead of going silently blind, both
shipped examples validate and are round-trip-tested, the two 404 example IRIs
resolve, the estimate-classification crosswalk exists and the enumeration
crosswalk is wired, and `.ms_align_cols()` Date-coerces (mooting #93 item 4 on
the metadata path — and, as the 2026-08-25 trace established, on **every** path,
which is what closed item 4 as a finding rather than a fix). The rest of
backlog #93 — items 3 and 5, held by [Q12](questions.md) — merged 2026-08-25
from `fix/2026-08-25-q12-date-render`, retiring the item: one render-time
coercion, `.ms_canonical_character()`, chosen per type, read by both the SSSOM
sort key and its emitted bytes.

`5a37b11` is the **release** baseline for S10's 0.3.0 rung; anything replaying
the post-0.3.0 fixes needs a later commit than the tag.

**Health invariants.** Hold these at every step; a regression in any of them is
as serious as a failing test, and unlike a failure most will not announce
themselves.

- Suite: **0 failures**. Investigate any unexpected skip. The former four
  Theme A integrity skips retired with B-328; offline replay and packet
  conformance now run in `theme-a-integrity.yaml`. Read current CI and local
  skip counts from their runs, rather than carrying forward the old 4/5 count.
- `R CMD check`: **Status: OK**, no NOTEs.
- CI runs under a **non-C ambient collation** (`LC_ALL=en_US.UTF-8`), so the
  byte-reproducibility guards are exercised rather than skipped.
- Three static guards stay honest: any new byte-producing function goes in
  `collation_sensitive_fns`; any new cli call uses literals or the escaping
  helpers; any new or renamed semantic role reaches all **seven** surfaces of
  the role contract, including the ranking preferences, the `role_boost` table
  and the hint emitters that the role-contract guard checks by inspecting
  function bodies. All three contracts are stated in `AGENTS.md`. *(Was "five
  layers" until 2026-08-24, when the seventh-surface check was consolidated
  into `tests/testthat/test-role-contract-guard.R` — one file now answers "did
  I reach every layer", and each surface has a recorded RED demonstration.)*
- **Mirror invariant:** no metasalmon release ships without its metasalmonpy
  counterpart landing in the same stream (post-S10; during S10, the gap only
  shrinks).

---

## Sequencing

Ordered by *(does it bite a real user today) × (silent or loud)*, then
adjusted for **bottleneck dependencies** — a stream that blocks others
outranks its own bite. Streams that do not block each other run in parallel.
No cost or duration estimates are kept here.

Solid arrows are hard blocks. Dashed are *credibility* dependencies: the work
ships without them, but says something it cannot fully back. **One solid arrow
is marked conditional** — it is drawn as a hard block because that is the
current plan of record, and it survives only under some rulings of
[OD-2](#od-2--what-does-the-knb-test-environment-mean).
For current S5 work and claimability, see [the hub queue](https://github.com/salmon-data-mobilization/metasalmon/blob/main/queue/README.md);
the S5 diagram line below records dated release history.

```
                                          ▼ hard — OD-2 ruled A, 2026-08-22
#73 redaction ✔ ──► S3 KNB environments ──► S4 workshop rebuild
                                              ▲   ▲   ▲   ▲
S8 method model + tidy ──► S9.2 methods-as-SKOS ──┘   │   │   │
     (#77 → #76)                                  │   │   │
S1 validation authority ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘   │   │
S6 vocabulary release pinning ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘   │
S10 metasalmonpy parity ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘

S9 ontology conventions + alignment ── implementation evidence exists, with
                                       different release states: SMN 0.0.3 is
                                       released; gcdfo PR #78 shipped in 0.0.9,
                                       but #83/#86 sit unreleased on main; PSC
                                       alpha.3 merged (MR !5, 2026-08-16) and
                                       is still untagged
S2 correctness debt          ── independent
S5 review flow (0.5.0)     ── independent (#60 → #74 internally); M1–M5
                                and #74 shipped 2026-08-25; #59 landed
                                separately 2026-10-01
S7 architecture + curation   ── independent, largest
S11 vignettes + walkthroughs ── slices 1–2 independent; KNB golden path
                                after S3; review vignette with S5;
                                methods vignette after S8

S15 hub coordination ── blocked by nothing; it blocked only the paste half of
                        S14, which is why S14 lands in this card on 2026-09-09
                        and not on the day Q19 was ruled

S14 Salmon Science Foundry ── admitted 2026-09-05 (Brett, Q19); owns C, D and H
S1 validation authority ───────────────► S14 D (exact-validator-success metric)
S5 mirror port (0.4.0→0.5.0 window) ───► S14 A1 is that port; S5 owns it
S12 stage 1 (#90 spec change, #95) ────► S14 campaign 1 (coho gold standard)
S3 test-node deposit (token: Brett) ───► S12 stage 2 ──► S14 H5 release of campaign 1
S13 requirements 1 and 3 (after S5) ───► S14 issue 6
S9 / Q6 rulings on PR #27 ─────────────► S14 E briefing target
S7 §1.3 boundary amendment ─ ─ ─ ─ ─ ─ ─► S14 C (which side owns curation state)
S4 rebuild (after S3 deposit) ─ ─ ─ ─ ─ ─► S14 G practicum

PSC PLAN-0 + HQ activation ──► PSC-1 mapping-product contract ──┐
S10 full Python parity through current released R baseline ─────┼─► S6 FAIR
META-0 plan alignment (this bundle) ────────────────────────────┘   consumer

NUSED-0 authority + truthful targets or explicit gaps ──► governed NuSEDS product
governed product + META-1R/PY + Python replay of 0.3.0 ──► paired consumer
```

**Workshop-specific update, 2026-09-08:** the authorized curriculum now uses
local/reference artifacts when live services are unavailable. The historical
S3→S4 dependency below still describes the live rehearsal, not a prohibition
on authoring or teaching the local curriculum. General OD-2 and other stream
priorities are unchanged.

Read that as: S3's only hard blocker shipped in 0.2.5; S2, S5, S7, and S10 run
in parallel with everything (S10 is dashed into S4 because the workshop's
Python episodes execute against metasalmonpy). S4's **S8 blocker is discharged**
— the method model shipped as 0.3.0, so S4's method-annotation content has a
released contract to teach and S3 is its only remaining hard blocker.

**That clause was conditional until 2026-08-22 and is not any more.**
[OD-2](#od-2--what-does-the-knb-test-environment-mean) was ruled **A**: "the
KNB test environment" means a *distinct DataONE test node*, so `S3 ──► S4`
holds exactly as drawn and the arrow does not dissolve. The alternative that
was live — a restricted persistent version on production KNB, which
`psc-data-transformations` asserts and has implemented — remains the
production-side fallback if the test path proves unworkable, and both
statements can be true at once, because that repository's claim was about
*production* exposing no server-side draft.

**This paragraph told readers the condition was unruled for eighteen days
after it was ruled**, which is worth leaving a scar for rather than silently
overwriting: three renderings of one dependency (this prose, the diagram
legend, and the S4 card) each had to be corrected by hand, and that is the
argument for the coordination change in
[the Foundry plan's §9](plans/2026-09-04-salmon-science-foundry-concrete-plan.md).
What is genuinely outstanding is not the ruling but two of Brett's actions: a
dev.nceas token, and one end-to-end test deposit.

**S8 came first among the spec streams**: it decided what the SDP means, S1 then
makes the validator enforce it, and S9 step 2's methods-as-SKOS migration
implemented the vocabulary half.
The generic FAIR mapping-product consumer is a dependency-gated S6 substream:
it reuses R's existing SSSOM implementation and has no semantic dependency on
S8. The mirror invariant separately requires S10 to replay the complete current
released R baseline in Python before new behavior lands in both languages; that
baseline was **0.4.0, released**, and is now **0.5.0, released** (2026-08-25).
**That requirement was satisfied at 0.4.0 and is one release stale again:** the
replay ladder completed at 0.2.1 (rung 3 was the **last** replayed rung; the
2026-08-17 replan ports the remainder by subsystem), the subsystem port landed
chunks **A through H** (2026-08-22, metasalmonpy PRs #14–#17, #19, #20 and #21,
all unversioned pending Q7), and the terminal bump released them as
metasalmonpy **0.4.0** on 2026-08-24. So S10 no longer gates anything
downstream, and the 0.5.0 shortfall is **S5's port to carry, not S10's** — the
stream stays closed rather than reopening every time R releases. The first
behavior is verification,
pinning, archival, and provenance, not compatibility evaluation or predicate
execution. PID-1 now selects readable stable product slugs under `/mappings/`.
COMPAT-1 now lets a publisher assert expected compatibility while each consumer
independently verifies and accepts or rejects it, but META-1 only preserves the
qualified link and does not evaluate that assertion. The later NuSEDS migration
still waits on source authority, the Python replay of 0.3.0, and any shared
analytical-term coverage its approved scope requires; the PR #39 merge and
release half of that gate is satisfied.

### The streams

- [S1 — One validation authority](sequences/s1-validation-authority.md) · #48, #49
- [S2 — Correctness debt](sequences/s2-correctness-debt.md) · #53, #55, #56, #57
- [S3 — KNB staging environment](sequences/s3-knb-staging.md) · **R side implemented 2026-08-22, released in metasalmon 0.4.0 and mirrored in metasalmonpy 0.4.0 (both 2026-08-24)** — `knb_environment` with a closed two-environment registry, dry runs defaulting to the verified KNB Test Node; the Python mirror was one of the two gaps the 0.4.0 parity audit found absent, because the R original landed after every S10 chunk was written. **Still outstanding:** no deposit has been made in either environment, so a test-node token and one end-to-end deposit are what S4 waits on — the release moved the *availability* half, not the *rehearsal* half
- [S4 — Workshop rebuild](sequences/s4-workshop-rebuild.md) · **Updated 2026-09-08:** seven-chapter Day 1 published at `190df307`, with actual human graph/dictionary review before tools, one 173×14 Fraser Coho source, and released R 0.5.0/Python 0.4.0 pins. Five Day 2 chapters are published at `27e0ced`, with local technical checks, CI deployment, public download verification and browser checks passed; see the [curriculum evidence and draft SDO guidance](workshop-curriculum-and-sdo-guidance-2026-09-08.md). Local teaching artifacts support the curriculum while domain review, independent-validator compatibility, live free-provider rehearsal, and the verified KNB test record remain outstanding. Neither the site deployment nor the new contribution exercises close those conditions.
- [S5 — R-native review flow, **shipped as 0.5.0**](sequences/s5-review-flow.md) · #58, #59, #60, #74 (0.3.0 was taken by S8; the "next minor" turned out to be **0.5.0**, tagged `v0.5.0` 2026-08-25 with a GitHub Release) · **M1–M5 all landed 2026-08-25**, including #60's accessor clause with #74. `review_semantics()` / `accept_suggestion()` / `reject_suggestion()` / `apply_sdp_semantics()` (PR #97), then `review_metadata()` / `set_sdp_dataset()` / `set_sdp_table()` / `set_sdp_column()` / `set_sdp_code()`. **The stream's bar is met and measured:** a `create_sdp()` package reaches `validate_salmon_datapackage(require_iris = TRUE)` **entirely from R, with no file opened in a spreadsheet**, asserted end to end by a test that *executes the calls the console printed*. `review_metadata()` is what closed it, because it reads required-but-unfilled from the schema and the validator rather than from a suggestion list — so a slot with no candidates is as visible as one with five. **#118** fixed with M1–M3; three round-trip defects in that API (a rejection never read back, the rejection *reason* never persisted, an empty queue under a bad `columns` filter printing the completion message) found by teaching it and fixed with M4; **#119** filed for the `variable`/`property` retrieval overlap rather than fixed blind. **Mirror delivered 2026-09-16, in two halves:** B-126 ported the behaviour (metasalmonpy #28) and B-153 wrote the documentation half and moved metasalmonpy to 0.5.0, closing the `0.4.0→0.5.0` window; `PARITY.md` **row 31** was **amended in place** by #28, because its "verified identical to R's output for all three strategies" went false at `v0.5.0` and nothing there would have said so. The behavioural half alone did not make the number true, and that is the stream's last lesson: this release's bar is a *documentation* claim, and for twenty-two days metasalmonpy exported all eleven calls and named none of them in its semantic-review guide. The amendment text was drafted in [parity-deviations.md](parity-deviations.md)
  - **Later review-marker maintenance (Q59), mirrored 2026-10-05:** B-177 landed in R #225; B-230 landed in Python #103. Strict/default marker findings, EDH and schema-declared scans cover all four files, with the fixed dictionary owner retained. Separate claims preserve repository ownership; [parity-deviations.md](parity-deviations.md) records the completed port.
  **B-60 R packaging scope (recorded 2026-09-30):** executable Rd examples,
  R-only namespace/author metadata hygiene, and an R export naming convention
  change no runtime behaviour or SDP contract. These R packaging mechanics
  need no Python code port; the detailed rationale is in the
  [S5 card](sequences/s5-review-flow.md).
- [S6 — Ecosystem hardening and governed mapping-product consumption](sequences/s6-ecosystem.md) · #44, #61
- [S7 — Architecture and curation engine](sequences/s7-architecture.md) · largest, last
- [S8 — Method model and tidy foundations](sequences/s8-method-model.md) · **shipped as 0.3.0**; #77 done, #76's crosswalk retarget did not ride it
- [S9 — Ontology conventions and alignment pass](sequences/s9-ontology-alignment.md) · step 7's four decisions are made; gcdfo #67 is closed, #68–#75 stay open behind successors #84/#85 and smn PR #27. **2026-09-02 source pass** (four commons cards; the citation ledger it was said to have produced was never written, measured 2026-09-10): Ogden 2015 §2.3 located — #85 half-unblocked, but the SPSR integers run the opposite way to the report (new decision 9); "management level" has no published DFO counterpart (#84 precedent favours reading (a)); PR #27 needs annotation amendments the pass reached in prose but never emitted as a file, so that input has to be rebuilt from the commons cards before the eight rulings (queue `B-121`) — two attributions fail the passage check
- [S10 — metasalmonpy parity](sequences/s10-metasalmonpy-parity.md) · **DONE 2026-08-24** — all eight chunks A–H merged 2026-08-22 (metasalmonpy PRs #14–#17, #19, #20, #21), every one unversioned pending [Q7](questions.md), and the terminal bump released them as metasalmonpy **0.4.0** (tagged `v0.4.0` at `3b587e6`, GitHub Release published) after an entry-by-entry audit of metasalmon 0.4.0's NEWS found two genuine gaps to port and five differences to register. The stream is closed; **what outlived it** is backlog **#87** / register row 32, the ranking-profile gap, which no milestone owns and which the release deliberately does not claim, plus backlog **#113** (the shared ownership sentinel, [Q14](questions.md)) and register row 53's `create_sdp()` sidecar window. Chunk D closed backlog #91 and lifted the standing ban on cross-implementation issue-count verification
- [S11 — Vignettes and user-facing walkthroughs](sequences/s11-vignettes-and-walkthroughs.md) · #79; slices 1–2 have landed, 3–5 remain
- [S12 — the Fraser coho gold-standard example](sequences/s12-fraser-coho-gold-standard.md) · **the artifact is ruled (Brett, 2026-08-24, [Q4](questions.md)): the 173-row `nuseds-fraser-coho-2023-2024.csv`**, with the 30-row sample demoted to the speed fixture it already claims to be. Its finish line is two-staged — clean through both validators, then deposited under S3's exit criteria — so S12 now depends on S3 for its second stage and on #90/#95 for its first
- [S13 — Fraser Recruits case-study requirements](sequences/s13-fraser-recruits-case-study.md) · Requirement 3's exact-IRI verifier landed under B-130 in R PR244 (`d5566476`) and its metasalmonpy companion PR85 (`0052455b`) on 2026-10-05. Both retain the bounded retry and deterministic report contract; the former port obligation was ordinary release lag, not an approved parity difference. The [narrow execution plan](plans/2026-10-01-s13-semantic-iri-verification.md) covers that requirement only.
- [S14 — Salmon Science Foundry and SalmonBench](sequences/s14-salmon-science-foundry.md) · **admitted 2026-09-05 (Brett, [Q19](questions.md))** as the ninth member, because this hub sequences its work · owns the Tier 0 runtime (C), SalmonBench (D, in its own institute repository since Brett's Q26 ruling of 2026-09-05; whether this hub comes to sequence that repository's work directly, and so whether it becomes a member under the ruled test, is a question owed to S14), the data-access verbs (H, or the packages per [Q27](questions.md)), and the Foundry-specific halves of E, G and I; it consumes S1, S3's deposit, S5's port, S12, S13's requirements, and S9's Q6 rulings as dependencies rather than re-owning them. Fraser Recruits is out of the Foundry (Brett, 2026-09-04) and stayed out when the PSC work was withdrawn on 2026-09-09; the gold standard stays in metasalmon ([Q25](questions.md)); no public commons subset without [Q24](questions.md). **No repository and no organization exist yet**: the institute was renamed to Symecology Institute on 2026-09-09 and creating the organization is deferred to Stage A week 3. Execplan: the [2026-09-04 Foundry plan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md), reviewed and revised the same day
- [S15 — Hub coordination: a git-native queue](sequences/s15-hub-coordination.md) · **ruled 2026-09-05 (Brett, R9), simplified 2026-09-09 (R12): no GitHub Project, the queue is git files alone** · planning state moves to one YAML file per item under `queue/` at the repository root, a claim is a plain `git push` of an orphan commit to a claim ref, `HUB.md` is the single policy file, and every prose restatement of a state fact becomes a generated block under a freshness check. It is blocked by nothing and blocked only the paste half of S14. **Landed 2026-09-09:** the queue files, `HUB.md`, the `hub` client, the render-and-check guard in `scripts/hub_queue.py` with its CI workflow, and the first generated block at the top of this card. **Landed 2026-09-10:** the locks repository (`salmon-data-mobilization/hub-locks`, created by Brett and named by `queue/config.yaml`) and the first real claims taken against it. **Outstanding:** the two-terminal race test against the real repository is not recorded; the remaining restated state facts are still prose; and the point of no return, step 5, has not been passed. Execplan: section 9 of the [2026-09-04 Foundry plan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md)
- [S16 — The model call leaves the packages](sequences/s16-model-call-leaves-the-packages.md) · **ruled 2026-09-25 (Brett, [Q67](questions.md))** · metasalmon and metasalmonpy stop calling a model: they keep the deterministic pipeline and the frozen 30-column assessment row, gain a review-packet exporter and an assessment ingester, and the judgement runs in the caller's harness through `smn-sci-plgn` skills. Four steps in order — the additive release in both packages, the Theme A harness split, the breaking removal, the workshop's lane — with the plugin's harness skill recorded as an external dependency rather than a step, and the card says which of them wait on Brett

**S16 was free until 2026-09-25, and the model-call split took it.** A PSC
core-model ontology stream was drafted for that number on 2026-09-05 and
withdrawn on 2026-09-09 (Brett, R11): *"I don't think I want the PSC Ontology
as part of this hub anymore."* No repository was admitted, no card was written,
and the number was not consumed, so the next stream this hub sequenced took it.
That was [S16](sequences/s16-model-call-leaves-the-packages.md). It admitted no
repository when it was ruled, and every queue item it files is in a member
repository. Until 2026-11-24 the plugin's harness skill was an external
dependency, not a step, and this hub sequenced none of the plugin's work. On
2026-11-24 Brett admitted `smn-sci-plgn` as the tenth member, so that its skills
stay current with the tools ([Q69](questions.md), *Membership*). S16 now
sequences the skills' upkeep against this hub's releases, starting with B-442.
The skill's own design and releases are still the plugin's and are not
sequenced here, and whether they ever become S16 steps stays Brett's.

**S12 and S13 are new streams for work that was already a stated top priority
and had no card.** Before 2026-08-21 the phrase "gold standard" appeared
**nowhere in this bundle** — not in the roadmap, not in a sequence card, not in
a backlog item, not in `AGENTS.md`. The nearest thing to it was
`nuseds-fraser-coho-2023-2024.csv` appearing as an *exercise dataset* inside the
S3/S4 execplan, which is a workshop input, not an exemplar anyone owns. A
priority with no card cannot be sequenced, cannot block anything, and cannot be
noticed as missing — it simply is not in the ordering, and every reader of this
card concludes, correctly on the evidence in front of them, that it is not
priority work. Treat a stated priority that fails a bundle-wide grep as the
finding it is.

### Continuous

- **Keep the guards honest.** New byte-producing function →
  `collation_sensitive_fns`. New cli call → literals or the escaping helpers.
- **Watch the skip count**, not just the failure count. CI must report exactly 4.
- **Refresh the release index** whenever drift is noticed.
- **Mirror every metasalmon change into metasalmonpy** (or log why not).

## Dependency-scoped plans

| Execplan | What it covers | Activation state |
|---|---|---|
| [governed mapping products](plans/2026-08-14-governed-mapping-products.md) | Reusable FAIR mapping-product verification contract, existing SSSOM reuse, immutable pins, provenance, and conditional compatibility/application/NuSEDS follow-ons | Before implementation, verify activation in Brett HQ, a released PSC-1 contract, and S10 full parity through the then-current released R baseline; META-1 remains independent of S8's method semantics |
| [Salmon Science Foundry concrete plan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md) | S14's design: the Tier 0 run ledger, tool receipts around metasalmon and metasalmonpy, the `salmon` data-access verbs, SalmonBench, and the campaign model. Its section 9 is separately the execplan for S15, the hub-coordination change | Activated in part. Q19 admitted the repository 2026-09-05 and section 9 was implemented 2026-09-09; the Foundry's own stages stay gated on S5's port, S1, S3's deposit, and the repository being created, and this plan activates no PSC implementation child and confers no scientific approval |

---

## Executed work

Historical records. Read these for *why* something is the way it is; do not
sequence from them.

| Execplan | What it covered | Status |
|---|---|---|
| [post-0.2.0 roadmap](plans/2026-08-10-post-0.2.0-roadmap.md) | Sequencing for 0.2.1–0.2.4 | **Superseded by this card.** Steps 1, 2, 4 shipped; step 3 is now S1 |
| [comprehensive ecosystem review](plans/2026-08-10-comprehensive-ecosystem-review.md) | 96 verified findings across metasalmon, the SDP spec, both ontologies, the workshop | Evidence base for S1, S2, S5, S6 |
| [gcdfo validation layer verification](plans/2026-08-10-gcdfo-validation-layer-verification.md) | Read-only verification of the gcdfo SHACL/SPARQL/ROBOT claims | Complete; fix belongs to S6 |
| [next behaviours roadmap](plans/2026-06-26-next-behaviours-roadmap.md) | Themes A–E | **Superseded for sequencing.** Still the authority for Theme A–E *design detail*; open remnants migrated to S7 |
| [Theme A semantic review](plans/2026-07-28-theme-a-semantic-review.md) | Theme A implementation record | Shipped 0.1.6 |
| [architecture refactors](plans/2026-06-24-deepen-architecture-refactors.md) | R1–R5 architecture refactor | Executed; remnants in S7 |
| [Alice Assmar report](plans/2026-06-24-alice-assmar-metasalmon-report.md) | External review | Absorbed into the backlog |
| [2026-04-02 drafts](plans/2026-04-02-i-adopt-chat-decomposition-draft.md) | Bundle-aware semantic fit; I-ADOPT chat decomposition | Design drafts; routing slices shipped 0.1.3, engine is S7 |

---

## Process notes worth keeping

**B-430's named site builds are repository tooling.** The optional article and
reference selectors operate on R's pkgdown sources and committed site; they
change no package behavior, semantic fixture or release number. There is no
Python package port or new parity ruling. Python's Quarto site already supports
rendering one guide, used for the B-279 guide verification in metasalmonpy #98.

**A green suite was not the signal it looked like.** Three 0.2.0 findings were
invisible to 21k lines of tests because the suite pinned the vendored schema,
never round-tripped a package through its own validator, and skipped tests
silently. All three structural fixes have now landed (0.2.0 and 0.2.4). The
0.2.4 one is the cautionary tale: five tests of the DataONE adapter boundary —
the code that talks to the repository during live publication — had **never
executed on any machine**, and nobody could have known.

**A skip's stated reason can be accurate while the reason it exists is a
defect.** Two CI skips reported, correctly, that a private repository was
unreadable. Asking *why the default pointed there* surfaced #72: an exported
function defaulting to a private dataset repo, so a good token was reported as
broken. Read the reason; then ask why it is true.

**A deferred import is still a hard dependency for every caller.** metasalmonpy
keeps PyYAML out of its core dependencies and imports it inside the functions
that need it. A change added a call from the KNB *archive* path into one of
those functions, and the archive path stopped working on core deps — a real
regression, in a package whose parity register claims core-deps safety as a
property. Reading the import statements said the opposite: every `import yaml`
was correctly deferred, and the archive module imported nothing. **The dependency
entered through the call graph, not the import list**, so only running the path
with the extra uninstalled could reveal it. Two readers reached the wrong
conclusion from the imports alone before anyone ran it. The general rule: "the
import is inside a function" is a statement about that function, never about its
callers, and a claim of dependency-tier safety is only worth what the test that
exercises it is worth.

**A changelog block anchored on the section below it follows that section
through a version promotion.** A branch added a `### Removed` block above
`## [Unreleased]`, using the released section beneath as its context anchor.
When the release branch promoted `[Unreleased]` to `[0.0.9]` and merged first,
the rebase carried the new block *into the published, tagged `[0.0.9]`* — a
second `### Removed` heading inside a cut release, silently and with no
conflict. Caught by diffing the merged `CHANGELOG.md` against the tag rather
than trusting a clean rebase. Verify a changelog rebase against the tag, not
against the absence of conflicts.

**Patch-unique is not content-unique.** When auditing whether an abandoned
branch can be discarded, `git cherry origin/main <branch>` is the obvious test
and it produces false positives constantly. Three branches across the hub
reported 14, 11, and 2 patch-unique commits and all three turned out to hold
nothing `main` lacks, for three unrelated reasons: the branch retained
generated artifacts `main` deliberately stopped tracking; a namespace migration
(`gcdfo:` → `smn:`) preserved every concept while changing every line; and a
later cleanup commit mutated the content a pre-rebase backup's patches touched,
so the patch-ids stopped matching. Each needed a semantic diff — *is this
concept present under any name?* — not a commit count. The inverse also holds:
a branch can have **zero** patch-unique commits and still be worth reading, and
one that is genuinely superseded is best recorded by *why* it is superseded
(`feature/observation-structure-methods` carried `metadata/methods.csv`, the
exact artifact sdp-0.3.0 removed) rather than by a claim that its content is
"already in main", which was the wrong reason for the right verdict.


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
