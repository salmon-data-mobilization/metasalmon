---
type: InformationObject
title: "S5 — R-native review flow and API hygiene"
description: "Scriptable, re-runnable semantic review and editing (review_semantics / accept_suggestion / apply_sdp_semantics / review_metadata / set_sdp_*), condition classes, and accessors. Backlog items 58, 59, 60, 74. The M1-M5 review flow shipped as metasalmon 0.5.0 on 2026-08-25."
status: draft
tags: [review, api]
psc:
  id: metasalmon:sequence:s5-review-flow
  contexts: [metasalmon:context:hub-coordination]
---

# S5 — R-native review flow and API hygiene · #58, #59, #60, #74 · **shipped as 0.5.0**

**The #74 accessor work shipped 2026-08-25, including #60's accessor clause.**

**B-60 R packaging scope (recorded 2026-09-30):** executable Rd examples,
removal of a blanket roxygen `httr` import, an `Authors@R`-only author
declaration, and a naming convention for future R exports are package
documentation and metadata hygiene. They change no exported signature, SDP
format, or runtime behaviour. These R packaging mechanics need no Python code
port; metasalmonpy's packaging and guides remain their own documentation
surfaces. This records why the usual mirror presumption does not call for a
Python code change in B-60.

**Released as metasalmon `v0.5.0` on 2026-08-25** — annotated tag on the
release merge, GitHub Release published with the `NEWS.md` entry as its body.
The card said this stream "ships as the next minor at ship time"; the number
that turned out to be is **0.5.0**, because S8 took 0.3.0 and S3's fix stream
took 0.4.0. **It is a minor and not a major because #58 was left out of it**
(judged 2026-08-25, below): nothing in the release renames an export, drops an
argument, or changes a documented return shape, so the breaking-release story
#58 and #59 want is still ahead rather than spent.

**Execplan:** [R-native review and editing](../plans/2026-08-11-r-native-review-and-editing.md)
(#74) · #58/#59/#60 detail in the [comprehensive ecosystem review](../plans/2026-08-10-comprehensive-ecosystem-review.md).

The condition-class implementation follows the bounded
[B-58 plan](../plans/2026-10-01-s5-condition-classes.md); it proposes no release.
Its same-stream mirror is [metasalmonpy PR 84](https://github.com/salmon-data-mobilization/metasalmonpy/pull/84),
with builtin exception/category catches preserved alongside the package families.

**#74 is the headline, and all of it landed 2026-08-25** — the semantic half first, the free-text half in the same day.
`review_semantics()` / `accept_suggestion()` / `reject_suggestion()` /
`apply_sdp_semantics()` are in the development version, with the #60 accessors
(`semantic_suggestions()` / `semantic_llm_assessments()`) that were their hard
prerequisite. The console prints the exact decision call and the user pastes it
into a script — no prompt loop, no TUI, because **the paste is the audit trail**
and an interactive prompt would leave the decision as unreproducible as the
spreadsheet it replaces.

**What is done (execplan M1–M3):** the read side and accessors; the console
view; decisions and a surgical, re-runnable, cross-file-atomic write-back that
leaves the data CSV bytes untouched. One defect was found and fixed on the way —
**#118**, the unattended auto-apply heuristic silently overruling explicit
review decisions — which is why this could not have shipped by merely wiring up
the existing `strategy = "reviewed"` seam.

**Mirror state, measured 2026-08-25 and re-measured after M4/M5
(metasalmonpy not edited; still 0.4.0 in `__init__.py` and `pyproject.toml`).**
Everything this stream built is a gap there: no accessor for the suggestion
attributes (Python's only path is the raw `df.attrs[...]`, and
`read_salmon_datapackage` never reads `semantic_suggestions.csv` back at all),
**zero hits for all nine** review and editing function names
(`review_semantics`, `accept_suggestion`, `reject_suggestion`,
`apply_sdp_semantics`, `review_metadata`, `set_sdp_dataset`, `set_sdp_table`,
`set_sdp_column`, `set_sdp_code`), zero hits for `decision_reason`, **no
consumer or even parser of the schema's `constraints.required`** — the fact
`review_metadata()` is built on — and the descriptor's `contributors` /
`licenses` blocks still inline in `package_io.py` (≈934–957) rather than
extracted, which is exactly where R started. The **#118 defect is present in
the same shape** at `semantics.py:1294`.

**This released on 2026-08-25, so the conditional below is no longer
conditional.** metasalmon is 0.5.0 and metasalmonpy is 0.4.0: the
`0.4.0→0.5.0` catch-up window is open, and it is still ordinary "R shipped
first" lag rather than a set of deliberate differences — so it is owed as a
**port**, and adding `parity-deviations.md` rows for the nine absent functions
would misfile absence as design. (It would also fail
`tests/testthat/test-parity-register-guard.R`, which errors on a number present
in one register and not the other; the register is not the place to record a
port.)

**What IS owed now, and it is a correction rather than an addition:**
metasalmonpy's `PARITY.md` **row 31** ends with the claim that
`strategy = "reviewed"` is *"verified identical to R's output for all three
strategies"*. That was true when written and went false with `v0.5.0` —
R's `reviewed` path is now exempt from the unattended auto-apply gate (#118),
and R writes a `decision_reason` column Python does not have. **Nothing will
announce that**, because the row still reads as a passing verification. It must
be **amended in place, not joined by a new row**: a new row saying the two
differ, sitting under an old row saying they were verified identical, leaves a
reader to guess which sentence is current. The drafted amendment text is in
[parity-deviations.md](../parity-deviations.md). The mirror port owes: the nine
functions, the `decision_reason` column, `decision` replay on queue rebuild,
the `constraints.required` consumer, and the descriptor-builder extraction.

**M4 and M5 landed 2026-08-25, and #74 is closed.** `review_metadata()` plus
`set_sdp_dataset()` / `set_sdp_table()` / `set_sdp_column()` / `set_sdp_code()`
close the two gaps M1–M3 measured and left open: free-text `MISSING …:`
placeholders had no R-native editor, and `review_semantics()` shows
**shortlists, not gaps** — a slot retrieval found nothing for never entered the
queue. `review_metadata()` closes both because it reads the package against the
rules that decide strict validation (the schema's `constraints.required`, the
placeholder markers, the measurement-IRI requirement, the table
observation-unit requirement) rather than against a suggestion list.

**The bar is measured, not asserted:** `create_sdp()` → `review_semantics()` →
`apply_sdp_semantics()` → `review_metadata()` → `set_sdp_*()` →
`validate_salmon_datapackage(require_iris = TRUE)` passes **with no file opened
in a spreadsheet at any point**, driven end to end by
`tests/testthat/test-sdp-field-setters.R`, which *executes the calls the
console printed*. The plan's proof 6 — *a user who never opens Excel can
complete the whole review* — is delivered whole. M5 removed the vignette
section titled *"Review In Excel"* and rewrote the `README-review.txt` the
package writes into every folder; the spreadsheet path stays supported and
stays named as the fallback.

**Three round-trip defects in the M1–M3 API were found by teaching it** and are
fixed in the same change: a rejection was written to
`semantic_suggestions.csv` and never read back (so the next review asked the
same question again), the rejection **reason** never reached disk at all, and
an empty queue under a mistyped `columns` filter printed the *completion*
message. Their shared shape is worth carrying: **a feature that writes a record
and never reads it back has not been round-tripped, and no test that only
writes will say so.** `prune = TRUE` now warns before destroying recorded
decisions. **#119** is filed, not fixed — `variable` and `property` retrieve an
identical ranked list from `gcdfo`, which is a retrieval-filter question
intersecting Q9, not a review one.

**#58 was judged, 2026-08-25, and does not need to be in the same PR.** The
argument for bundling is about the *release*, not the change: both want a
breaking bump, and one breaking-release story is cheaper than three. Condition
classes are ~450 mechanical call-site edits across the whole package and share
no code with the review flow, so bundling them into one PR would only make both
harder to review. #58 can land any time before this stream's release; the
review-flow functions deliberately do **not** invent a class naming scheme
ahead of that ruling, because a half-classed package is worse than an unclassed
one.

**Why these four ship together:** #60 (the `semantic_suggestions` /
`semantic_llm_assessments` attributes have no accessor) is #74's prerequisite —
the review queue has to read those attributes through a supported accessor. #58
(condition classes) is breaking for anyone matching on message text and already
wants a major bump, and #74 adds roughly ten exported functions, which wants the
same bump. One breaking-release story is cheaper than three coordinated
releases. **That minor is no longer 0.3.0** — S8 took it; S5 ships as whatever
minor is next when it lands.

**Superseded in part, 2026-08-25.** The bundling argument lost to the judgment
recorded above, and the release proved the milder half of it wrong: #74 adding
nine exported functions did **not** want a breaking bump, because adding an
export breaks nobody. Only #58 does. So 0.5.0 shipped #74 alone as an ordinary
minor. At that point, #58 and #59 were expected to share a later breaking-release
story; #59 instead landed separately on 2026-10-01. Kept rather than
rewritten because the paragraph is the reasoning that was tested, and it is
worth knowing which clause failed.

**#59 landed 2026-10-01 in metasalmon PR #243 (`d0339c0`).** The configuration
registry and help topic, missing-only load defaults, private BioPortal warning
state, and RNG-independent session IDs address the configuration and global-state
scope separately from the 0.5.0 review flow.

Independent of every other stream. ~~Smaller sibling: **#75**, an auto-applied
`method_iri` with no `metadata/methods.csv` — fixed by the execplan's
slice 2.~~ **#75 no longer belongs to this stream**: sdp-0.3.0 removed the
dictionary `method_iri` slot and the registry outright, so S8's breaking change
superseded the defect before S5's slice 2 reached it. Do not carry it as S5
scope. **Mirror rule:** whatever minor this ships as lands in metasalmonpy at
the same version.
