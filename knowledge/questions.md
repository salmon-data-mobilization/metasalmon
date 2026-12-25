---
type: InformationObject
title: "Open questions for Brett"
description: "The single durable log of decisions only Brett can make: what each question is, what it unblocks, the recommendation on the table, and its status. Agents append here whenever work surfaces a decision; Brett's answers move a status line, and the ruling is then recorded in the owning card."
status: draft
tags: [questions, decisions, coordination]
psc:
  id: metasalmon:questions
  contexts: [metasalmon:context:hub-coordination]
---

# Open questions for Brett

**How this file works.** One entry per decision that genuinely needs Brett —
not tasks, not defects, not anything an agent could settle from evidence.
Agents append new questions at the bottom of the OPEN section whenever work
surfaces one, with what it unblocks and a recommendation. When Brett answers
(in chat, a PR comment, or an issue), the answering agent moves the entry to
ANSWERED with the ruling, its date, and where it was recorded — the ruling
itself lives in the owning card or execplan; this file is the index, not the
authority. An entry is never deleted: an answered question that later reopens
gets a new entry pointing at the old one.

**Q42 to Q46 were answered without ever having been asked here**, and saying so
is part of the record: they were put to Brett through the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
whose section 4.6 carried each with its options and a recommendation, and he
ruled all five in chat on 2026-09-14. They are written up below as answered
entries anyway, so a reader looking for where the question was asked finds it
named rather than missing.

Detail for most entries lives in the recon record
([backlog](backlog.md), the sequence cards, and the
[S10 execplan](plans/2026-08-15-s10-metasalmonpy-parity-replay.md)); each
entry links its owner.

## Open

### Q6 — smn PR #27: the modelling rulings (now eight questions)
**Unblocks:** 22 smn terms, gcdfo holds #68/#70 (not #74's species half, and
NOT Fraser Recruits, which needs none of it).
The build/determinism half is proceeding as non-blocked work. The eight open
modelling questions live in the S9 decision table — including the new eighth:
sockeye river-type peerhood, which the commons records as `contested`
(Beacham & Withler treat river-type as a special case of sea-type) while the
PR mints flat peers.
**Recommendation:** rule the eight as one pass; add the peerhood scope note
(one triple now vs a migration later).
**Owner:** [S9 step 7](sequences/s9-ontology-alignment.md).
*Expansion requested and delivered (2026-08-24).* Brett: *"You'll have to
expand on Q6 for me to be able to answer. What are your precise questions and
recommendations and trade offs?"* An expanded briefing was provided the same
day. The **eight** decisions — each with its precise question, its trade-off,
and what cannot be deferred to an implementer — are stated in the
[S9 card](sequences/s9-ontology-alignment.md)'s decision section: six of them in
the decision table (rows **1–5 and 8**) and questions **6** and **7** in the
prose immediately beneath it, which are open but change nothing that gets
minted. **Still open.** A briefing is not a ruling, and this entry does not move
until the eight are ruled.

*Split, 2026-09-14: **six** remain here.* The taxonomic-assignment pattern left
as its own question, taking decisions **1** and **2** with it, because those two
are not neighbours of the taxonomy question — they are that question asked from
two sides, and neither can be ruled without it. Nothing among the six turns on
the answer: 3, 4 and 8 are independent; 6 and 7 inherit it without their own
questions changing; 5 has a merge-order coupling only. The count above is left
as written because it records what was asked on 2026-08-24; the live count is
queue item `Q-06`, and the split is `Q-48`.

### Q13 — The stuck production KNB deposit: send the support request?
**Unblocks:** the ecosystem's only open publication incident, and the Fraser
recipe's migration off metasalmon 0.1.8 (migrating first risks two live heads
on a production series).
Seven-plus authenticated lookups over sixteen days is not transient. **Only you
can send an outbound support request.** After the series resolves and a receipt
is written, the recipe migrates — assign that an owner and a date then, or
"after" becomes "never". **Owner:** [S13](sequences/s13-fraser-recruits-case-study.md).
**Superseded in part, 2026-09-26 (Q72):** the Fraser case is now rebuilt from
scratch rather than migrated, so no migration waits on this series. Whether to
send the support request, or rule the series abandoned, is still open.

### Q17 — Should `create_sdp()` refuse a doomed write *before* running inference?
**Unblocks:** parity row 59, and a test on both sides that nothing currently pins.
Found while implementing your Q15 ruling: metasalmon re-tests the write
directory early, so a call that will be refused never reaches
`infer_salmon_datapackage_artifacts()`; metasalmonpy has no early guard and
runs the whole inference first, refusing at write time. **Measured, not read**
— a doomed `create_sdp()` runs inference 0 times in R and 1 time in Python.
**The outcome is identical either way**, which is why no assertion about the
result has ever seen it; what differs is the wasted work, and with
`llm_assess = TRUE` that work is billable. **It turns on whether a duplicated
check is worth what it saves:** the early guard is a second copy of a rule, and
a second copy drifts — it *did* drift, for the whole life of row 54, and had to
be moved by hand when the authoritative one moved. Against that, the mirror's
single-check shape can spend a full retrieval pass, or real money, producing
output it is about to refuse.
**Recommendation:** none offered; both grounds are real and the choice is yours.
**Owner:** [parity row 60](parity-deviations.md).

### Q18 — `REVIEW: ` or `REVIEW:` — does the marker's exact spelling matter?
**Unblocks:** parity row 60, and any future byte differential over
`column_dictionary.csv`.
metasalmon writes `REVIEW: https://…` (trailing space), metasalmonpy writes
`REVIEW:https://…`. Every detector on both sides matches the prefix `REVIEW:`
with no space, so each recognises the other and strict validation refuses both
— **the difference is inert to behaviour and visible only in bytes.** Found by
the Q16 differential, and it is invisible to every test either side has: both
suites build the expected string from their own prefix, so both stay green
forever whichever spelling they use. Not folded into the Q16 ruling because you
were asked about which slots a prefill may fill, not about the marker's
bytes, and changing it would move the four already-marked roles' output too.
**It turns on whether "the same package written twice" should mean the same
bytes.** If yes, one side gives way (cheapest: metasalmonpy grows a prefix
helper). If the marker is a display convention, the row stands as a caution and
nothing changes.
**Recommendation:** if you rule at all, rule the *no-space* spelling in, since
it is what both sides' detectors already encode and what the two `AGENTS.md`
files name; but the honest answer may be that this is not worth a change.
**Owner:** [parity row 61](parity-deviations.md).

### Q40 — Verify one commons card end to end, to find out what verification costs
**Unblocks:** every estimate that currently assumes verification is free.
Follows Q39 (answered 2026-09-24, below) and B-121. **The point is the measurement as much as the card:**
until one card has been carried all the way to a real `verified` entry naming a
human, nobody knows whether verifying a card is twenty minutes or a day, and
every plan that promises verification has been priced at zero. Choose the card
because it is load-bearing and small, not because it is easy — an easy card
measures the easy case and the number is then useless.
**Recommendation:** run it in the shape Q39's two tiers produce, with an agent
preparing the `checked` tier and a human doing the `verified` step, and record
the human cost *net of* the agent preparation. That net number is the one every
downstream estimate actually needs.
**Owner:** [S6](sequences/s6-ecosystem.md), with the queue item `Q-40`.

### Q41 — Which licence does `smn-data-pkg` carry, MIT or CC BY 4.0?
**Unblocks:** B-105's link check, which has no real target until a LICENSE file
exists.
`README.md` line 144 links a LICENSE that is not in the repository, and PR #6
(2026-08-21) deliberately left that link while repointing the other dead
references, so the gap is known rather than accidental.
[Q28](#q28--licence-and-contributor-terms--answered-2026-09-05-brett) ruled MIT
for code and CC BY 4.0 for documentation for the Foundry, and **did not reach a
specification repository whose JSON schemas MIT-licensed libraries vendor** —
metasalmon and metasalmonpy both ship the sdp bundle. So the ruling has to say
which of the two applies here, or whether the schemas and the prose carry
different licences.
**Recommendation:** none is on the table from the review that filed this. The
fact that decides it is the vendoring: whatever the prose carries, the schemas
travel inside MIT-licensed libraries, so the live option is the same code/docs
split Q28 already made rather than one licence for the whole repository.
**Owner:** [S6](sequences/s6-ecosystem.md), with the queue item `Q-41`.

### Q49 — Does B-126's read-back clause name the wrong thing, or does R owe the key too?
**Unblocks:** the last open clause of `B-126`, which otherwise cannot be
discharged either way without someone deciding what it meant.
`B-126`'s retirement condition asks metasalmonpy to "read
`semantic_suggestions.csv` back in `read_salmon_datapackage`". metasalmonpy
PR #28 implemented an **accessor**, `semantic_suggestions(path)`, instead, and
flagged the divergence rather than deciding it.
The fact that decides it is on the R side: `read_salmon_datapackage()` returns
only `dataset` / `tables` / `dictionary` / `codes` / `resources`
(`R/package-helpers.R:1602`) and carries no suggestions, so **in R the read-back
is the accessor**. Adding a Python-only key would be an undocumented divergence,
which the mirror contract calls a violation even when the difference itself is
fine. The clause therefore looks as though it was written from the roadmap text
rather than from the R code.
**Recommendation, and it is the filing review's own:** amend the clause to name
the accessor, because the current wording asks Python to do something R does not
do. The alternative is real and is why this is a ruling rather than a correction
— adding the key to **both** implementations would be a behaviour change in R,
to an exported return shape, in a package whose next breaking bump is already
spoken for by [#58](backlog.md). Either answer closes it; only the second
creates work, and it would create it on the R side first.
**Owner:** [S5](sequences/s5-review-flow.md), with the queue item `Q-49`.
*(`Q-48` is also owed an entry in this file and does not have one yet. That is
its own item's to write, not this one's; it is named here so the gap between
`Q47` and `Q49` reads as known rather than as a slip.)*

### Q50 — Does the SDP deliberately pin Frictionless v1's `profile`, or move to v2's `$schema`?
**Unblocks:** nothing yet, and saying so is the point — this is the entry that
stops the question being counted as a P4 defect nobody will ever fix. What it
blocks is any change to `datapackage.json`'s version declaration, in either
mirror, because neither may choose.
`R/package-helpers.R:243` writes a top-level `profile` from the loaded schema's
profile URI, and `:219` writes `profile = "tabular-data-resource"` on every
resource entry. The vendored SDP profile **requires** both — `profile` and
`resources` in its `required` array, and a `const` of `tabular-data-resource` on
each metadata resource — and `smn-data-pkg`'s `SPECIFICATION.md:77` requires
setting `profile`. The retrieved Data Package **v2** standard lists `$schema`
among descriptor properties and **no `profile` at all**.
**This was not investigated.** It was noticed in passing while writing
[PR #116](https://github.com/salmon-data-mobilization/metasalmon/pull/116), while
checking whether a JSON-LD `@context` could live in the descriptor, and the four
facts above are the whole of what is known. It may well be a deliberate pin.
**Recommendation:** none is on the table, and inventing one here would be the
error this entry exists to correct. The pin is not metasalmon's to change — it is
mandated by a specification file this package only vendors, it is written the same
way by metasalmonpy, and whether the SDP targets v1 or v2 is a ruling. An agent
may do the investigation the filing admits was skipped and bring Brett the two
options; it may not choose between them.
**Owner:** [S6](sequences/s6-ecosystem.md), with the queue item `Q-50` — S6
because the ruling reaches `smn-data-pkg`'s `SPECIFICATION.md`, the vendored
profile and both writers rather than any one package, which is the cross-repo
spec-and-governance work S6 holds, and because
[Q41](#q41--which-licence-does-smn-data-pkg-carry-mit-or-cc-by-40) is the
precedent for an `smn-data-pkg` governance question landing there. The queue item
reads `repo: metasalmon`, which names where the descriptor writer was measured
and not the blast radius.
*(Filed as `B-156` on 2026-09-15 and reassigned to this id on 2026-09-16, because
the item said of itself that it was an open question and that only Brett can
choose — see the note under `B-155` in [`backlog.md`](backlog.md).)*

### Q53 — Should `validate_salmon_datapackage()` reach the remote SDP schema on a cold session, as R does, or make no network call, as metasalmonpy does?
**Unblocks:** a parity difference neither register records, and which copy of the
schema the pattern checks of `B-204` (metasalmon) and `B-205` (metasalmonpy)
enforce, since each reads whatever its validator loads. How the ruling reaches
those two cards is `Q-53`'s condition.
Measured on both sides, each instrument shown to see a fetch before its silence
was read: under the shipped defaults R's validator makes one remote fetch attempt
on a cold session, through its readers' column aligners, and metasalmonpy's makes
none. R documents no offline promise for its validator; metasalmonpy's code
states one and keeps it. `B-175` took `review_metadata()` offline and left the
validator's fetch in place, because the validator was outside that item's
promise. **The measurements are in [`backlog.md`](backlog.md)** under *The
2026-09-23 queue sweep*, and are not restated here.
**Recommendation, the sweep's and not ruled:** R moves, reading the bundled
schema under the default options as `review_metadata()` now does. A validator
that waits out a network timeout on a cold session is the failure `B-175` removed
from the scan, and once `B-198`'s pin and the vendored bundle are the same bytes
the fetch returns nothing the bundle does not. The case the other way is real,
which is why this is a question: a remote-first validator sees a published schema
change before a re-vendor does, which is the property the writers keep.
**Owner:** [S5](sequences/s5-review-flow.md), with the queue item `Q-53`.
*(`Q-52`, filed on 2026-09-16 about where an item's severity lives, is owed an
entry in this file and has none yet. That is its own item's to write; it is named
here so the gap between `Q51` and `Q53` reads as known rather than as a slip.)*

### Q54 — R and metasalmonpy send different chat-completions requests: which side is right, difference by difference?
**Unblocks:** five differences neither register records, one per line:

- the temperature;
- JSON mode;
- OpenRouter's attribution headers;
- the user agent;
- reasoning effort.

**This shape was accepted on 2026-09-25.** On the decisions page, whose item
"Fourteen small specification calls" carried this as call (a), Brett accepted the
recommendation to keep it one question with one difference per line and to
change nothing until he rules on each: *"for decision 13 I accept your
recommendations"*. `Q-54` is that question item, so no second one was filed.

It also unblocks what `B-128` is for. Routing R's chat path through the shared
body builder gives it the semantic path's temperature rule, on the premise that
R keeps sending a temperature, and would also make it send the reasoning effort
R resolves from
`METASALMON_LLM_REASONING_EFFORT`, which neither chat path sends today.
Measured by the `B-3` run against metasalmonpy `main` `3f8349a` and re-read on R's
`main`; reasoning effort was added on 2026-09-24 and measured against
metasalmonpy `e595752` and R `abfc7d6`. **What each side sends, and where, is in
[`backlog.md`](backlog.md)** under *The 2026-09-23 queue sweep*.
**Recommendation:** none on the direction of the temperature, JSON mode or
reasoning effort, which change what a model returns and on which neither side
has evidence. The
instrument that could supply it is the Theme A benchmark, whose live capture
waits on the credential `B-80` names. The header and user-agent differences
change nothing a model sees, so registering them or porting them costs nothing
behavioural either way.
**Changed by Q67 on 2026-09-25, and still open.** The removal release (`B-329`,
`B-330`) deletes the request code in both packages. From then on neither side sends a
request, so no side has to move. What the ruling leaves open is the releases
before the removal: whether the five differences are registered for them, or
left unregistered because the removal deletes both sides. **Recommendation on
that:** register them, as one row in each register whose retirement condition is
the removal release. `AGENTS.md` calls an undocumented difference a contract
violation whether or not the difference is about to be deleted, and until the
removal ships these ones reach users.
**Owner:** [S7](sequences/s7-architecture.md), with the queue item `Q-54`.

### Q65 — D-2: how does Brett's ~5 h/week split between S14 and tern, and which calendar wins a contested week?
**Unblocks:** tern's stage 0 (its `PLAN.md` §14 lists D-2 as blocking) and an
honest S14 budget. Both programmes currently book the same hours: the Foundry
plan's §8.1 plans about 4.8 h/week of Brett through late January 2027, and
tern's `PLAN.md` §11 derives about 1.4 h/week for its stage 0 and up to
0.7 h/week later, against one ~5 h/week supply. `tern`
(`Symecology-Institute/tern`, formerly `era-claude`) is the requirements-driving
consumer the [roadmap](roadmap.md) records as a typed edge on 2026-09-25, not a
member, so this hub owns only the S14 side of the answer.
**Recommendation:** tern's `PLAN.md` §11: at most 2 h/week for tern, and its
stage 3–4 dates (the tree freeze and the prospective forecast) win a contested
week; D-2 is re-ruled if tern's derived figure exceeds 2 h/week. Whichever way
it goes, the ruling names the Foundry line that shrinks from October 2026 to
January 2027, or delays tern's stage 0 to the Foundry's Stage A gate.
**Owner:** the [S14 card](sequences/s14-salmon-science-foundry.md), which
records the split once ruled, with the queue item `Q-65`; the ruling's other
half lives in tern's `PLAN.md`.
*(Noted 2026-09-25, in review of the pull request that filed this entry:
tern's own record has moved past the recommendation above. Its
`docs/DECISIONS.md` §B, row B-11, and `PLAN.md` §14 — seen in tern's working
tree that day, not yet committed on top of `fe914ab` — record D-2 as ruled in
chat: "Moot. Brett does what he can", the Foundry-split machinery removed from
its §11, and "the hub question in ECOSYSTEM.md M-04 is not needed". If that
record stands once committed, this entry retires as moot: no split is booked
on either side and the S14 card records nothing beyond that. It stays open
here until Brett says so, because a ruling seen only in another repository's
uncommitted file is not yet one this index can cite.)*

### Q66 — D-1/D-8 coupling: tern's institute affiliation engages R2, so the PSC-derived Fraser packs need a ruling
**Unblocks:** whether tern's first science case may use the Salmon Prize
Fraser packs at all (five-stock extracts of the PSC Fraser sockeye
spawner–recruit data set plus DFO fill-ins), and the affiliation and
competing-interests wording tern needs before its R1 is public.
The Foundry plan's R2 makes non-public PSC and partner systems "never" for the
institute's Foundry, and R11 removed PSC work from the plan entirely. An
institute-affiliated tern inherits R2 in full, so D-1 (the data) and D-8 (the
affiliation) are one decision. The options, from tern's `PLAN.md` §9.1: **(a)**
amend R2 to admit PSC-published public data under tern's information barrier;
**(b)** admit the organizers' packs only, as public competition data, with the
scoring source ruled at the same time; **(c)** neither, and Bristol Bay becomes
the primary system. An institute affiliation leaves (b) or (c); "independent
researcher" leaves (a) open.
**Recommendation:** tern's own: (b), with the information barrier, decided in
writing before tern's first registry build. The ruling itself is recorded in
tern's `PLAN.md`; this hub records only that R2 was engaged and how, so that
the S14 card and R2 stay consistent.
**Owner:** the [S14 card](sequences/s14-salmon-science-foundry.md) for the R2
consequence, with the queue item `Q-66`.
*(Noted 2026-09-25, in review of the pull request that filed this entry:
tern's `docs/DECISIONS.md` §B, row B-10, and `PLAN.md` §14 — seen in tern's
working tree that day, not yet committed on top of `fe914ab` — record D-1 as
ruled in chat: **(a)**, the organizers' packs and the PSC Fraser sockeye
spawner–recruit public release admissible, the information barrier and the
competing-interests statement kept, Bristol Bay still the transfer test, and
"the former coupling to D-8 is dissolved: Brett is allowed to use PSC public
data whatever the affiliation". If that record stands once committed, what
this entry still owes the hub is one sentence: whether R2 needs any amendment
for PSC *public* releases or was never engaged by them. It stays open here
until Brett says so, for the reason Q65's note gives.)*

## Notes on framing

Q3's backlog item was reframed during the 2026-08-21 recon from "two defensible
readings" to "the evidence favours permitting the keys". The reframing is
evidence-backed (each claim was independently verified) and the item still says
the call is Brett's — but the frame moved, and you should know that before
reading it. **Q3 was then answered on 2026-08-24 in the direction the reframed
evidence pointed.** This note stays where it is rather than moving to the
answered entry: it records that the frame moved *before* the ruling, which is
exactly the thing a reader of the ruling alone cannot see.

## Answered

### Q75 — Five smaller decisions that came with the ten answers of Q74 — ANSWERED 2026-12-24 (Brett)

**Ruling:** yes to each recommendation. Brett said "yes to all your recommendations for decisions" in chat on 2026-12-24, and asked for the merge of metasalmon pull request 321.

- **DFO ontology:** open the pull request that moves the DFO ontology to smn 0.0.5, and move `gcdfo:FisheriesReferencePointLower` from `smn:LimitReferencePoint` to `smn:ReferencePoint` in it. A limit reference point now marks serious harm, and a lower fishery reference point does not always do that. This is gcdfo pull request 100.
- **smn pull requests:** agents may open pull requests in `salmon-domain-ontology` without asking first, and Brett merges them. Its `AGENTS.md` holds the rule.
- **The term list of B-461:** all six choices in the text of pull request 321. The list follows the main branch of the DFO ontology, every metasalmon release rebuilds the list, another spelling of a real term is refused, a term that was only ever on a main branch counts as retired and gives a warning, metasalmonpy uses the same messages, and `B-502` is filed for a snapshot that also holds each term's type and broader terms.
- **Match strength of ten age terms:** `skos:closeMatch` for the seven age classes, because the DFO label says "year class" and smn says that its values do not identify one. `skos:exactMatch` for age basis, age dimension and age notation. smn pull request 53 and gcdfo pull request 101 carry the two halves.
- **GitHub settings:** a merge into the default branch of metasalmon, metasalmonpy or salmon-domain-ontology needs passing checks and an up-to-date branch. Administrators keep an exception, because agents push queue state straight to `main`. The rulesets are active since 2026-12-24, and `B-196` holds what is left.

### Q48 — How do smn and the DFO ontology say which species or family was observed? — ANSWERED 2026-12-24 (Brett)

**Ruling:** link to the species record in an outside list, and create no species entries in smn. Brett said "yes to all your recommendations for decisions" in chat on 2026-12-24. The recommendation was decision 8 of [the ten recommended answers](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/43387f8/docs/b238-recommended-answers.md).

- smn's own terms use a WoRMS record, plus the scientific name as text. This is his ruling of 2026-08-24 on Q6-1 and Q6-2, which `B-404` records: "you can use dwc:scientificName literal and a WoRMS ID. No minting species concepts or classes, but literal species annotations are definitely allowed."
- Data sets may use any named list, such as WoRMS or NCBI. A published table matches the numbers of the two.
- `smn:observedTaxonFamily` and `smn:observedTaxonSpecies` both stay, and each points to the taxon and not to an instance of it.
- The six smn species entries that the [2026-09-14 briefing](plans/2026-09-14-taxonomic-assignment-briefing.md) recommended are not created, so the species half of Q8 stands.

**Would change it:** repeated trouble when WoRMS and NCBI data are joined with the table, or a second agency that must state the species of a population or a release group.

**Owners:** `B-108` for the two definitions and for the `smn:NCBITaxon_8018` class, and `B-505` for the table. The pull request of `B-232` carries the work of `B-108`.

### Q61 — What does `smn:Run` denote: run timing, or the returning group of fish? — ANSWERED 2026-12-24 (Brett)

**Ruling:** option (a), run timing. Brett said "yes to all your recommendations for decisions" in chat on 2026-12-24. The recommendation was decision 9 of [the ten recommended answers](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/43387f8/docs/b238-recommended-answers.md).

- The label becomes "Run timing". The IRI does not change.
- The persistent group of fish, such as a spring run (sense (b2) below), is recorded in the commons as an open gap. No second term is minted now. This differs from the revised recommendation at the end of this entry, which asked for the second term too.
- The scope note of smn pull request 27, "Run timing is modelled separately as the OWL class smn:Run", has lapsed. That pull request was not merged.

**Would change it:** a PSC or RMIS definition that makes the release run codes named groups of fish. The second term is then created at the same time.

**Owners:** `B-237` for the definition and the label, and `B-239` for the commons card and the gap.

*The question as it stood:*

**Unblocks:** `smn:Run`'s definition, which `B-237` owns and cannot write
without a ruling. On 2026-09-23 Brett found that the published site shows `Run` with no
definition.

**smn gives the word two readings.** Read on salmon-domain-ontology `main`
`d45f8f7` unless noted:

- `smn:Run` is `rdfs:subClassOf smn:Life-HistoryCharacteristic`, so as modelled
  it is a characteristic, not a group
  (`ontology/modules/02-observation-measurement.ttl:99`).
- smn pull request 27, not merged, adds a scope note to `smn:LifeHistoryType`
  reading *"Run timing is modelled separately as the OWL class smn:Run."* (head
  `949ed95`).
- `smn:RunContext` uses the word the other way. Its definition is sourced from
  GC DFO Salmon Ontology release 0.0.8 and reads *"values refer to run size or
  returning run composition"*. There a run is the fish that return.

No data dictionary, example or test in metasalmon, metasalmonpy or smn-data-pkg
names `smn:Run`. That was searched in their checkouts on 2026-09-23 with a
pattern that did find the ontology's own uses, so the empty result is not a
blind search. Either ruling therefore breaks nothing downstream.

**Options:**

- **(a)** It is run timing, a life-history characteristic, as its superclass
  and pull request 27's note already say. The ruling then also says whether
  its label becomes "Run timing".
- **(b)** It is the returning group of fish, as `smn:RunContext` uses the word.
  Its superclass is then wrong: it moves under a group class such as
  `smn:SalmonGroup`. Pull request 27's note must change before that pull
  request merges.
- **(c)** Both are wanted. `smn:Run` takes one, and the other is minted as its
  own term.

**Recommendation, the filing's and not ruled:** (a). The merged superclass
already says it, pull request 27's note says it again, and the only change is
the label.

The case for (b) is real, and it is why this is a question. `smn:RunContext`'s
sourced definition uses "run" for the fish, so a user looking for a term for a
run-size column finds `smn:Run` and gets a characteristic. Whichever way it goes,
the definition is written from a source under `B-237`, not from this entry.

**Update, same day: a fourth sense, and evidence from the working group.**
Batch 1 of the commons definition backfill (salmon-knowledge-commons pull request
12, card `concepts/run.md`) read the sources for every use of the word, and they
name four things, not two. (a) is run timing. (b) is a stock's annual return:
5 AAC 39.222(f)(31) defines "run" as the number returning in a calendar year. (b2)
is a *run component*: a persistent group of one or more stocks set apart by when
its adults migrate, such as a spring run or the A-run and B-run of Snake River
summer steelhead. That is how most of the prose sources use the bare noun,
including Healey 1991 and Holtby & Ciruna 2007. (c) is the migration itself. The
card gives a sourced definition for (a), (b) and (b2), and does not choose.

(b2) is not among the options above, and it bears directly on the PSC release
field `run`. That field's published text never defines the word, and its codes
Hybrid, Landlocked and Late Fall Upriver Bright Chinook fit a run component at
least as well as a timing. (b2), like (b), would move `smn:Run` out from under
`smn:Life-HistoryCharacteristic` into a group class.

Two more pieces of evidence came from the PSC TCDS meeting on 2026-09-23, per
Brett's notes (unpublished, and cited here only as a working record):

- The group agreed that "the year in which the majority of the run returns" was
  circular, and replaced "run" with "fish" in the run-year definitions. The
  reason given was to avoid implying a stock-specific biological run year. That
  is sense (b) inside RMIS's own vocabulary, alongside the timing sense in its
  `run` and `sampled_run` fields.
- The group decided to build a machine-readable version of the RMIS controlled
  vocabulary in the mid to near term, so whichever sense smn adopts will be
  mapped from it.

**Revised recommendation, still the filing's and not ruled:** keep (a) for
`smn:Run`, relabelled "Run timing". Treat (b2) as a separate candidate term, a
group class for the run component, because it is what the RMIS `run` codes and
most prose mean by "a run". This is option (c) above, with the second sense
narrowed from the annual return to the run component. The annual return (b)
already has a home through `smn:RunContext` and run size.

**Owner:** [S9](sequences/s9-ontology-alignment.md), with the queue item `Q-61`,
which holds its retirement condition and names who owns each option's
consequences.
### Q64 — What do three smn terms mean, and how are life stages and composed wording settled? — ANSWERED 2026-09-25 and 2026-12-24 (Brett)

**Ruling of 2026-12-24 on (c), (d) and (e):** Brett said "yes to all your recommendations for decisions" in chat on 2026-12-24. The recommendations were decisions 1, 3 and 4 of [the ten recommended answers](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/43387f8/docs/b238-recommended-answers.md).

- **(c)** `smn:Characteristic` and `smn:characteristicFor` are deprecated and not deleted. The classes under `smn:Characteristic` move directly under `sosa:ObservableProperty`.
- **(d)** Life-stage values are SKOS concepts. `smn:alevin` keeps its address and becomes one, and `smn:SalmonLifeStage` stays the property that is observed.
- **(e)** The composed wording in the document is approved.

Parts (a) and (b) were ruled on 2026-09-25 and do not change.

*The question as it stood:*

**The questions,** from the first batch of commons definition cards for the
terms B-232 must define:

- **(a)** `smn:Observation`: a single act of observing, as SOSA defines it and
  smn axiomatizes it, or a record of several measurements, as in OBOE, where it
  came from? **Ruled: SOSA.**
- **(b)** `smn:AggregatedMeasurement`: any summary of a group, or only an
  enumeration count? **Ruled: any summary of a group.**
- **(c)** `smn:Characteristic`: one entity's quality, or a kind of quality?
  **Returned as a question.** Brett favours SOSA/SSN and asked what retiring
  `smn:Characteristic` would imply, noting that SSN's OBOE alignment makes
  `oboe:Characteristic` equivalent to `sosa:ObservableProperty` (W3C SSN 2017
  §6.4, which also makes `oboe:Measurement` a subclass of `sosa:Observation`).
  The answer given: its five branches (fourteen classes) would hang from the SOSA
  class directly, the IRI would be deprecated rather than deleted, no data IRI
  changes, `smn:characteristicFor` duplicates `isPropertyOf`, and SOSA's
  property is already type-level, so (c) would fall away. The recommendation
  was to retire it, under `sosa:ObservableProperty`, his Q42 choice. Open until
  he replies.
- **(d)** `smn:alevin`: recast life-stage values as SKOS stage concepts, or keep
  them as subclasses of a characteristic? Open.
- **(e)** Composed text for five terms with no prior wording: approve the cards'
  wording, or name the ones to redo. Open.

**Owner:** `Q-64` holds the remaining rulings and names owners for their
consequences. `B-238` updates the commons cards; `B-232` later writes the
ontology definitions. If either item closes before a ruling, a separate item
blocked on that ruling must own its later update, as each item's retirement
condition requires.

**Known implementation consequence of (b), observed in the ontology at
`d45f8f7` on 2026-10-01:** `smn:AggregatedMeasurementShape` required an
enumeration method for every aggregate, and its scheme check excluded real
gcdfo enumeration concepts. The
[draft commons measurement card](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/2a8fc11/concepts/individual-aggregated-and-model-measurements.md)
locates both constraints. Queue item `B-428` owns the bounded SHACL and test
repair. That is work from the already recorded (b) ruling, not a new choice
inside (c)-(e): it chooses no ontology term and does not change what
`smn:AggregatedMeasurement` means. It also keeps the existing
`smn:MethodScheme` membership boundary, because Q74 asks separately whether
gcdfo enumeration concepts outside that scheme are valid `smn:basedOn` values.

### Q74 — Which remaining B-232 meanings and representation choices should the commons cards carry? — ANSWERED 2026-12-24 (Brett)

**Ruling:** all ten recommended answers. Brett said "yes to all your recommendations for decisions" in chat on 2026-12-24. [The document](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/43387f8/docs/b238-recommended-answers.md) has the exact wording of each definition, the evidence, and what would change each answer. In short:

1. **Eight unused terms are deprecated, none deleted:** `smn:Characteristic`, `smn:characteristicFor`, `smn:basedOn`, `smn:SalmonStockUnit`, `smn:ForkLengthMeasurementMethod`, `smn:NCBITaxon_8018`, `smn:orbitalLength` and `smn:fusiform`.
2. **Fish length:** the act, the method and the condition of the fish are three separate things. Field and laboratory name only the place.
3. **Measurement:** an observation whose result is a quantity, including a count. An individual measurement is about any single thing, an aggregated one is about a group, and a model measurement starts where a model is fitted.
4. **Values such as alevin and seining are SKOS concepts** at the same addresses. Fishing type means the gear or technique, and any event may have an event type.
5. **Body form** covers size, shape and structure and not weight. Fish length is a length of the whole body. Fish weight covers one fish or several weighed together.
6. **A place or a management unit may be the thing measured.** A habitat unit is one surveyed part of a stream channel.
7. **The wide reading of individual and group:** one salmon from the fertilized egg onward, living or dead; and any set of salmon treated as one subject, a sample and a count of zero or one included. "Salmon" means the nine species codes of the PSC coded-wire-tag format.
8. **Species:** see Q48.
9. **Run:** see Q61.
10. **Methods:** a group summary may name a method from any agency's list, not only from `smn:MethodScheme`.

**Owners:** `B-232` for the definitions, `B-108` and `B-501` for the deprecated terms, `B-428` for the method check, `B-238` for the commons cards, `B-504` for the two new shared lists, and `B-506` for the new wording of `smn:Measurement`.

*The question as it stood:*

**Evidence:** the [B-238 decision packet at commons commit
2a8fc11](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/2a8fc11/docs/b238-definition-decisions.md)
groups the source-backed draft cards and records what remains uncertain. A
proposed definition in a card is not an approved meaning. Brett can answer the
parts below separately; this question remains open until each part has an answer.

- **Entities, groups and places:** Does `smn:Entity` include places and reporting
  strata? When is a sampled set `smn:SalmonGroup` rather than `sosa:Sample`,
  and do eggs or carcasses count as `smn:SalmonIndividual`? Is
  `SalmonPopulationGroup` one population or a nested group; do
  `SalmonStockUnit` (fish) and `smn:Stock` (designation) both remain; and is
  `HabitatUnit` a surveyed channel unit or a broad habitat area? Separately,
  does `Life-HistoryCharacteristic` describe an individual or group trait,
  and how does `SalmonLifeStage` distinguish maturity classes from stage
  values?
- **Events and fishing:** Do `smn:EventType` and `smn:FishingType` classify
  events or the values used by `smn:hasEventType`? If values, should
  `smn:seiningEvent` migrate to a SKOS concept? Does FishingType distinguish
  gear or technique, or a fishery category?
- **Observation, measurement and methods:** With Q64(a) already selecting the
  SOSA-act sense of `smn:Observation`, do it, `smn:Measurement` and the view
  class `smnv:SalmonDataObservation` still need three IRIs, and what
  distinguishes Measurement? Does `IndividualMeasurement` cover only a fish
  or any single feature? Where does `ModelMeasurement` start relative to
  arithmetic summaries and expansion? Is `FishLengthMeasurementType` a class
  of acts or a property/procedure composition? Which of
  `FishForkLengthMeasurementMethod` and `ForkLengthMeasurementMethod` remains,
  and what do their field and laboratory children mean? Should real gcdfo
  enumeration concepts outside `smn:MethodScheme` be valid `smn:basedOn`
  values? Q64(b) already ruled that `AggregatedMeasurement` covers any group
  summary; its SHACL repair is
  an implementation consequence, not another question here.
- **Morphology and length landmarks:** Does morphology include mass and body
  shape? Does `FishWeight` cover one fish and aggregate catch weight, and
  where does processing state belong? Is `fusiform` an OWL determinate or a
  SKOS shape value? Does `FishLength` include every axial landmark length,
  and which of the documented orbit-referenced lengths, if any, is
  `orbitalLength`?

**Separate owners:** Q64(c-e) keeps its existing question and Q-64 queue item;
Q-48 governs the taxonomic-assignment pattern and Q-61 governs `smn:Run`.
This entry does not reopen Q64(a-b) or duplicate those questions. B-238 owns
the commons cards and B-232 the ontology definitions only if they remain
open until the relevant rulings and updates are complete; any selected
ontology or vocabulary migration outside their scope needs a named owner.
The exact retirement condition is in `queue/items/Q-74.yaml`.

### Q9 — For a spawner count, is `property_iri` `smn:Abundance` or `gcdfo:SpawnerAbundance`? — ANSWERED 2026-12-23 (Brett)

**Ruling:** `smn:Abundance` is the property and `gcdfo:SpawnerAbundance` is the term. Brett said "yes to all five" in chat, and one of the five questions was: "do the DFO status metrics use `smn:Abundance` as the property and `gcdfo:SpawnerAbundance` as the term?" This is the recommendation the entry carried. It is a ruling for the ecosystem, not a metasalmon fix.

**What it decides.** A measurement column's `term_iri` holds the whole variable, "spawner abundance", and its `property_iri` holds only the thing measured, "abundance". One IRI never fills both slots.

**What already agrees.** Both shipped dictionaries carry the two IRIs this way, so no shipped value changes.

**What still has to change:**

- [`B-119`](../queue/items/B-119.yaml): the search offered `gcdfo:SpawnerAbundance` first for both roles, so a seeded draft could carry one IRI in both slots. That item also owned the two places that still called the property interim. metasalmon changed both on 2026-12-23, and [`B-464`](../queue/items/B-464.yaml) is the metasalmonpy half.
- [`B-460`](../queue/items/B-460.yaml): two gcdfo status metrics named `gcdfo:SpawnerAbundance` as their property. gcdfo pull request 95 corrected `gcdfo:GenerationalAverageAbundance`, and `gcdfo:ProbabilityDeclineBelowLowerBenchmarkMetric` is what is left.

**The trend, change, ratio and percentile metrics, ruled later the same day.** These four status metrics keep the gcdfo classes they use as their properties: `gcdfo:SpawnerAbundanceTrend`, `gcdfo:SpawnerAbundanceChange`, `gcdfo:RelativeSpawnerAbundance` and `gcdfo:SpawnerAbundancePercentile`. Brett said "yes to all three" in chat, and one of the three was this; `B-460` records it. So those four classes can be a property, and `gcdfo:SpawnerAbundance` still cannot.

### Q12 — When R turns a `Date` into text, which renderer wins? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Fix them as per the metasalmonpy implementation by fixing all
three by coercing them once at render time per type."* So: fix, not accept —
and the design is the mirror's, which renders each cell **once**, choosing the
renderer by the value's type.

**Implemented 2026-08-25** (branch `fix/2026-08-25-q12-date-render`) and
recorded in [backlog #93](backlog.md), which is now **fully retired**. Two of
the three were code fixes routed through one new `.ms_canonical_character()`
(`R/platform-time.R`): item 3, where `.ms_sssom_canonical_bytes()` sorted by
`as.character()` and emitted through `format()`; and item 5, where
`.ms_canonical_value_tokens()`'s `original` fallback keyed a `Date` unpadded.
**Item 4 was a trace rather than a fix**: its stated mechanism is unreachable —
item 2's coercion covers every frame that reaches the descriptor — and two
corrections to its premise came out of the trace, both measured. jsonlite
serializes a `Date` through `format.Date`, so on glibc it emits `999-01-01`
too and item 4 was a **macOS-only** split even historically; and the same
*shape* is alive for `POSIXct`, in both implementations, filed as **#115**
because it needs its own ruling on which spelling a descriptor instant takes.
That last finding also corrects a sentence in the quoted question below: it
says metasalmonpy has no such divergence because `date.isoformat()`, `str()`
and `pandas.to_csv` all pad. Measured 2026-08-25 on pandas 3.0.5, the claim
holds for a `date` column and for an `object`-dtype `datetime` column, and
**fails for the dtype pandas actually chooses**: a column built from
`datetime.datetime` objects becomes `datetime64[us]`, and `to_csv` renders
`datetime(999, 6, 5, 13, 45, 30)` from it as `999-06-05 13:45:30` — unpadded —
while `str()` of the same value gives `0999-06-05 13:45:30`. That is a
year-padding split inside the mirror's own writer, of exactly the class its
`test_platform_determinism_guard.py` exists to catch. It belongs to **#115**.

**The part of the ruling that did the work is "per type."** The obvious
symmetry — treat `Date` and `POSIXct` alike — would have corrupted a path that
was never broken, exactly as item 1 found in 2026-08-21. The two live one
`git grep` apart and take opposite decisions about `POSIXct` because they sit
on different baselines, and a regression test pins that the new one did not
leak into the old one.

*(The question as it stood when it was answered follows, unedited, because the
rewrite of 2026-08-24 is itself part of the record.)*

> **Rewritten 2026-08-24, because the previous wording assumed context that was
> never stated.** Brett: *"I don't really understand what happened and what your
> asking for. Is that just for the KNB deposit making it to DataONE CN?"* No —
> and that is the first thing to fix. **This has nothing to do with KNB or
> DataONE.** No deposit, no member node, no coordinating node. It is about how
> **R converts a `Date` value into the characters written into a file**, and the
> fact that this package uses more than one converter for the same value.
>
> R has two renderers and they disagree for years before 1000:
> `format(as.Date("0999-01-01"))` gives `0999-01-01`, while
> `as.character(as.Date("0999-01-01"))` gives `999-01-01` (since R 4.3 it takes an
> internal fast path that never reaches `format()`). Different code paths in this
> package reach for different ones.
>
> **The three concrete symptoms, all in [backlog #93](backlog.md):**
>
> - **Item 4 — one call, two spellings of the same date.** A single
>   `write_salmon_datapackage()` can write `0999-01-01` into `datapackage.json`
>   (`jsonlite::write_json()` pads) and `999-01-01` into `metadata/dataset.csv`
>   (`readr::write_csv()` does not), in the same package.
> - **Item 3 — sorted by one rendering, emitted as another.**
>   `.ms_sssom_canonical_bytes()` takes its sort key through `as.character()`
>   (never padded) and its emitted bytes through `format()` (padded on macOS, not
>   on Linux). Row *order* and row *content* can therefore disagree about the same
>   value, and `mapping_date` / `publication_date` / `review_date` are declared
>   SSSOM columns.
> - **Item 5 — the fallback keys unpadded.** `.ms_canonical_value_tokens()` still
>   takes `trimws(as.character(x))` for its `original` fallback, so a `Date`
>   column declared `value_type = "string"` keys unpadded while the `date` branch
>   beside it keys padded.
>
> **Nothing is broken in practice, and saying so is part of the question.** Every
> case needs a **pre-1000 date**, and no salmon dataset has one. What is actually
> at stake is the package's **byte-reproducibility contract** — same inputs, same
> bytes, on every platform — which is the property that makes a canonical hash, an
> archive checksum and a DataONE PID mean anything. Items 1 and 2 of #93 are
> already fixed; these three are the remainder.
>
> **Recommendation:** adopt the Python design — **coerce at render, per type, and
> measure each type before touching it.** metasalmonpy has no such divergence
> because `date.isoformat()`, `str()` and `pandas.to_csv` all pad. Item 1's fix is
> the model for *how*: `Date` and `POSIXct` needed different treatment (the two
> renderers agree exactly on a `Date` and on nothing for a `POSIXct` — separator,
> zone marker, and whether a fractional second survives), so a change applied to
> both "for symmetry" would have corrupted the path that was never broken.
>
> **The one decision that is actually yours:** is a defect that cannot bite real
> salmon data worth changing a contract this package advertises — **fix the three
> now**, or **record them as accepted permanently** and state the caveat wherever
> byte reproducibility is claimed? Which functions move, and in what order, is an
> implementer's call either way. *Also on the table in the same pass:* parity
> "Ahead" row 13, the only deviation where current R behaviour can silently
> destroy a user's file.
> **Owner:** [backlog #93](backlog.md) items 3–5.

### Q1 — What does "the KNB test environment" actually mean? — ANSWERED 2026-08-22 (Brett)

**Ruling:** there is a test/dev environment for the KNB API, and the golden
path is to develop data packages against it first; once they look good there,
post to the production KNB endpoint
(`https://knb.ecoinformatics.org/knb/d1/mn/v2`) — "as long as it works out to
use the test/dev endpoint."

**Verified the same day, read-only:** the test environment exists and answers.
`https://dev.nceas.ucsb.edu/knb/d1/mn/v2/node` returns 200 with identity
**`urn:node:mnTestKNB` / "KNB Test Node"** (demo.nceas serves the same
identity), and `urn:node:mnTestKNB` is registered in the DataONE staging CN
(`cn-stage.test.dataone.org`). Production confirmed as `urn:node:KNB`. So the
S3 execplan's node id was right and its endpoint is now sourced. **Remaining
workability question, which is Brett's:** obtaining a dev.nceas login/token and
one end-to-end test deposit. Ruling recorded in the
[S3 card](sequences/s3-knb-staging.md); S3 implementation is unblocked.

**Note on the psc-data-transformations contradiction:** its claim was that
*production* KNB exposes no server-side draft — the test node is a separate
environment, which is exactly what S3 proposed, so both statements can be true;
the private-review model remains the production-side fallback if the test path
"does not work out."

### Q2 — Workshop scope — ANSWERED 2026-08-22 (Brett)

**Ruling:** currency pass first (landed 2026-08-21, workshop PR #4), then the
golden-path/rebuild work **after the KNB test environment's API workability is
determined**. With Q1's environment verified live, workability now means: a
token plus one successful end-to-end test deposit. The
[S4 card](sequences/s4-workshop-rebuild.md) carries the ruling.

### Q3 — Backlog #90: may a descriptor `schema.fields` entry carry I-ADOPT keys? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Yes I accept your recommendation."*

**What was accepted, restated so nobody has to chase the earlier text:**
descriptor `schema.fields` entries **may** carry the I-ADOPT keys, and it is
`smn-data-pkg` that moves, not the two mirrors. `SPECIFICATION.md` says the keys
are permitted, and `descriptor_field_from_column()` in
`scripts/validate_package.py` learns them — deriving the allowlist of legal extra
keys from `column_dictionary.schema.json` rather than hard-coding one — so its
exact `!=` comparison stops rejecting every semantically annotated package.
Neither `write_salmon_datapackage()` nor metasalmonpy's projection stops
emitting the seven keys.

**The larger half of the change, named in #90 and unchanged by the ruling:**
relaxing an exact comparison means deciding *which* extra keys are legal, which
is a vocabulary question. Deriving the allowlist from the dictionary schema is
what keeps it from becoming a hand-maintained list.

**Two things this does not settle.** metasalmonpy's seventh key was `method_iri`
where R's is `statistical_modifier_iri`, because it still vendored sdp-0.2.0 when
#90 was written — a separate divergence, not a consequence of this ruling. S10
chunk A has since flipped that vendored bundle to sdp-0.3.0, so the key may
already agree; **re-measure the Python projection rather than assuming either
way**, and update #90's retirement condition with what you find. And backlog **#109** (`spec_version` enforcement)
was sequenced behind this ruling only because it touches the same script; it is
now free to proceed, and should land in the same pass, since both change
`validate_package.py`'s comparison behaviour.

**Recorded in:** [backlog #90](backlog.md), and the sequencing note in
[#109](backlog.md).

### Q4 — Which artifact is THE gold standard, and where is its finish line? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Promote the 173 row one."*

So the gold standard is **`inst/extdata/nuseds-fraser-coho-2023-2024.csv`** —
the 173-row official 2023–2024 slice with a reproducible `data-raw/` derivation
and a licensed upstream. The 30-row `nuseds-fraser-coho-sample.csv` is demoted
to the named speed fixture it already claims to be ("the fastest built-in
demo"), which is ruling **(a)** in S12's table. The backwards-compatibility
promise in the example README is therefore not broken by this ruling — the
30-row file keeps its job.

**Finish line, now stated in the card rather than in a recommendation** —
two stages: **stage 1**, the package is clean through *both* validators (strict
`validate_salmon_datapackage()` **and** `scripts/validate_package.py`); **stage
2**, it is deposited under [S3](sequences/s3-knb-staging.md)'s exit criteria and
has a resolvable identifier the docs can cite. Stage 1 is gated on Q3 (now
ruled) and on backlog #95; stage 2 is gated on S3.

**Recorded in:** [S12](sequences/s12-fraser-coho-gold-standard.md) (the open
decision is now the ruling, with the finish line beneath it), the
[backlog](backlog.md) recon items measured against it, and
[parity-deviations](parity-deviations.md) row 46, whose *which artifact* half
this settles: the mirror obligation now attaches to the 173-row example. What
stays open in row 46 is narrower — whether the two repositories share one
derivation script or each keeps its own.

### Q5 — De-prioritise gcdfo in full, or carve out what the gold standard needs? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Carve out what the gold standard needs."*

Read it as exactly that and no wider: gcdfo is **not** de-prioritised in full and
**not** re-opened in full. The subset the gold standard depends on is carved out
and proceeds; everything else in gcdfo stays de-prioritised, and
`psc-salmon-vocabularies` stays fully de-prioritised.

**The former example of that subset was wrong.** The gold standard's `AREA`
values `29F`, `29G`, `29J` and `29K` are DFO sub-district codes according to the
[NuSEDS data dictionary](https://api-proxy.edh-cde.dfo-mpo.gc.ca/catalogue/records/c48669a3-045b-400d-b730-48aafe8c5ee6/attachments/Data_Dictionary_NuSEDS_EN.csv)
and its [sub-district map](https://api-proxy.edh-cde.dfo-mpo.gc.ca/catalogue/records/c48669a3-045b-400d-b730-48aafe8c5ee6/attachments/Map%20of%20Areas.pdf).
PFMA Subareas are numbered `29-1`, `29-2` and so on under the
[Regulations](https://laws-lois.justice.gc.ca/eng/regulations/SOR-2007-77/FullText.html).
Q8 still sends actual PFMA Subareas to `gcdfo`; it does not establish that this
`AREA` column needs them. `SPECIES` still goes to an external taxonomy under Q8.

**What remains open, with an owner.** The
[commons gap card](https://github.com/salmon-data-mobilization/salmon-knowledge-commons/blob/main/concepts/nuseds-area-is-a-subdistrict.md)
records the missing DFO sub-district term and its sources. Brett and
[S12](sequences/s12-fraser-coho-gold-standard.md) must appraise what term, if
any, the gold standard needs from `gcdfo`; Q5 alone does not choose a mint.
[S9 step 7](sequences/s9-ontology-alignment.md) supplies the term-request
route once that need is established. Note **#97**: its detector is blind to a
zero-candidate search, so a request in that case needs manual handling today.

**Recorded in:** [roadmap](roadmap.md) (active sequencing constraints),
[S12](sequences/s12-fraser-coho-gold-standard.md), and the PFMA section of the
[S9 card](sequences/s9-ontology-alignment.md).

### Q7 — What version number may the finished metasalmonpy port carry? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"yes, cut a metasalmon release containing the post-0.3.0 fixes
first, then metasalmonpy claims that number — it makes both version claims
literally true."*

That is option **(c)** in the [S10 execplan](plans/2026-08-15-s10-metasalmonpy-parity-replay.md)'s
open decision 2. **The sequencing is now fixed:**

1. metasalmon cuts a release of the tree containing the post-0.3.0 fixes.
2. metasalmonpy's terminal bump claims **that same number**, as a parity claim on
   a metasalmon release that actually exists.

metasalmonpy therefore **skips 0.3.0** on the Python side. The version lockstep
the mirror contract describes is preserved, because both numbers name the same
released behaviour — which is the property the ruling's own words turn on.

**FULLY DISCHARGED 2026-08-24 — both steps executed, in the ruled order, on the
day of the ruling.** Step 1: metasalmon **0.4.0**, tagged `v0.4.0` (`4e2bbb6`)
and released by a separate agent concurrently with the pass that recorded this
answer. Step 2: metasalmonpy claimed **0.4.0**, tagged `v0.4.0` (`3b587e6`) with
its GitHub Release published, skipping 0.3.0. **Both version claims are now
literally true, which is the exact property the ruling's own words asked for**
— and the second one was earned rather than declared: all 25 entries of
metasalmon 0.4.0's `NEWS.md` were audited against the Python tree before the
number moved, the two genuinely absent (`knb_environment`, the
`statistical_modifier` `role_boost`) were ported for the release, five
differences were registered with retirement conditions, and both dependency legs
ran green. This entry was deliberately written to state the *rule* rather than a
forecast, and the rule produced a number within hours and a released mirror the
same day.

**Three copies of that number were in play** (the `AGENTS.md` mirror contract
says so, and had already been wrong about it once, for three days): the catch-up
window in **both** repositories' `AGENTS.md`, and the release index in
[roadmap](roadmap.md). **All three now read 0.4.0 with no window open** —
metasalmonpy's `AGENTS.md` moved with the bump, metasalmon's and the release
index in the change that recorded this discharge. The copies-must-agree rule is
what survives Q7; the number in it will move again.

**What the ruling did not settle, and what therefore outlives it:** Q7 answered
*which number*, never *what the number must contain*. Backlog **#87** / register
row 32 — the ranking-profile gap — is open, owned by no milestone, and **not**
claimed by 0.4.0; the release entry names it rather than letting the number
imply otherwise. Backlog **#113** (one shared ownership sentinel — **Q14** below) and register
row 53 likewise outlived the stream.

**Recorded in:** the [S10 execplan](plans/2026-08-15-s10-metasalmonpy-parity-replay.md)
open decision 2 (now decided), the [S10 card](sequences/s10-metasalmonpy-parity.md),
and the metasalmonpy row of the [roadmap](roadmap.md)'s release index.

### Q8 — Where do PFMA subareas and a species reference get minted? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"I agree with your recommendation PFMA Sub areas go to gcdfo."*

The recommendation was a **split**, and both halves are accepted:

- **PFMA subareas → `gcdfo`.** It already owns
  `gcdfo:PacificFisheryManagementAreaScheme` and Schedule 2's 48 Areas, and
  splitting one regulatory vocabulary across repositories to suit a temporary
  priority ordering fractures it permanently.
- **Species → an external taxonomy.** smn deliberately withdrew its species
  scheme in PR #27, and species concepts are never minted in `gcdfo` (Brett,
  2026-08-17), so there is no internal home to point at and none is being
  created.

**Recorded in:** the PFMA/A1 section of the
[S9 card](sequences/s9-ontology-alignment.md) — the gcdfo-facing item — and
[S12](sequences/s12-fraser-coho-gold-standard.md)'s two-gap section. It is also
the content of Q5's carve-out.

### Q10 — Which membership test governs the hub, and is the workshop the eighth member? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"sounds good I will take your suggestions."* — which is
[OD-1](roadmap.md#od-1--which-membership-test-governs-and-is-salmon-data-standards-workshop-the-eighth-member)
option **B**, in all three of its parts:

1. The **domain card's** test governs: *membership follows from this hub
   sequencing that repository's work.* The roadmap's *input* test loses and has
   been **deleted**, as OD-1's retirement condition required — leaving both
   alive is how the contradiction regrew last time.
2. **`salmon-data-standards-workshop` is the eighth member.** The allowlist is
   now eight rows, and its release-index section is a member row rather than a
   courtesy record.
3. **`psc-data-transformations` stays a typed external edge** —
   requirements-driving consumer — with its substance in
   [S13](sequences/s13-fraser-recruits-case-study.md). Its pin on metasalmon
   0.1.8 is a constraint this package should know about, not an obligation on it.

**Applied, not merely recorded:** the allowlist table, the roadmap's *Domain
allowlist* rule, and every ecosystem "seven" count in the bundle
([roadmap](roadmap.md) frontmatter and body, the
[domain card](domains/salmon-data-ecosystem.md), the
[hub-coordination context](contexts/hub-coordination.md), the
[S6 card](sequences/s6-ecosystem.md)) now read eight. OD-1 is resolved in both
places; its heading is kept **verbatim** so every existing link to it still
resolves.

**One consequence worth naming, because it is the weakest link in this ruling.**
`salmon-knowledge-commons` was admitted 2026-08-17 under the *input* test that
has now been deleted. It stays a member under the sequencing test — this hub
sequences work that lands in it: S12's two ontology gaps, S9's term-request
routing, and gcdfo PR #87's routing of durable salmon knowledge there are all
hub-sequenced work whose output is a commons card. Its admission is therefore
**restated in sequencing terms**, exactly as option B said it would have to be,
rather than re-opened. If that restatement is wrong, this is the place to
re-examine.

### Q11 — Do `metadata/semantic/**` files belong in the SDP specification? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Yes."* — i.e. adopt them into `smn-data-pkg`, per the
recommendation. The status quo quietly makes metasalmon the de facto
specification for a whole directory of package content, which is the failure the
hub exists to prevent.

**The next concrete step is now stated in the owning backlog item
([#114](backlog.md)):** file a `smn-data-pkg` issue carrying the inventory of
what metasalmon writes there today — the `*.sssom.tsv` mapping sets and their
`metadata/semantic/mapping-sets.json` manifest, and
`metadata/semantic/measurement-decompositions.csv` with its `.json` binding
(plus the adjacent `metadata/semantic_vocabulary.csv` the EML mapping pins) —
proposing a `SPECIFICATION.md` section and the profile/schema entries that go
with it. The spec repo owns the layout **before** metasalmonpy mirrors it, or
the mirror inherits metasalmon's shape and the adoption becomes a rename.

**Recorded in:** [backlog #114](backlog.md) (smn-data-pkg section).

### Q14 — Two ownership sentinels: which side gives way? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"I want one share sentinel name. Nobody uses this yet so dont worry
about breaking changes."* (reading "share" as *shared*.)

Option **(1)**: **one shared sentinel name**, recognised and written by both
implementations, because the honest answer to "who owns this directory" is *the
SDP tooling*, not one language's copy of it. Option (2) — each writer removing
the other's file — stays ruled out.

**The compatibility break is explicitly accepted.** The recommendation had
proposed a read-both/write-shared transition with the old names retired a
release later; the second sentence of the ruling makes that transition
**optional rather than required**. Both implementations may write the shared
name and stop recognising the per-language ones, and no migration is owed to
existing packages. The ownership test already falls back to the SDP-CSV check on
both sides, so nothing refuses a package written by the other implementation
either way.

**Filed, not done here.** Choosing the name and landing it in both repositories
is follow-up work: **[backlog #113](backlog.md)** in this repo, with the ruling
attached, and the twin text for metasalmonpy's `PARITY.md` row **51**.
[parity-deviations](parity-deviations.md) row 51's retirement condition now names
the ruling instead of the open question. This pass renames nothing.

### Q15 — Writing into an existing *empty* directory: which order is right? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Go with the python implementation."*

So **metasalmon moved**: `.ms_check_package_write_dir()` now tests emptiness
**before** the `overwrite` gate, matching `package_io._check_package_write_dir()`,
and an existing directory with nothing in it is written into without
`overwrite = TRUE`. `create_sdp()`'s own earlier copy of the gate moved with it,
or the coarser guard would have silently won.

**The ruling settled the direction; the measurement settled what it means.**
Both sides already computed the *identical* notion of "empty" —
`.ms_dir_entries()` is `list.files(all.files = TRUE, no.. = TRUE)`, Python's is
`list(target.iterdir())`, so dot-files count on both — and only the predicate's
**position** relative to the `overwrite` gate differed. Driving five directory
shapes through both implementations found exactly one divergent cell (a truly
empty directory) and agreement on the other four: a dot-file, a stale
`.metasalmon-package` sentinel, an empty `data/` subdirectory and a non-empty
directory all abort on both sides. So **emptiness is literal and never
recursive**, and a near-empty directory still requires `overwrite`.

**Done, not filed.** Both suites now pin the empty-directory write and each of
the three near misses — the case the question said neither side tested.
[parity-deviations](parity-deviations.md) row 54 is retired as converged, in
both registers, recording that R moved and why.

### Q16 — Does `create_sdp()` deterministically prefill constraint and statistical modifier? — ANSWERED 2026-08-24 (Brett)

**Ruling:** *"Yeah lets go the R way."*

So **metasalmonpy moved**: `_auto_apply_package_suggestions()` drops the
four-role restriction on the deterministic path, letting the evidence gates in
`_measurement_suggestion_is_compatible()` decide, and **marks** the two
qualifier slots `REVIEW:` alongside the four core ones. The marking is not a
detail of the port — review-visibility is what the question turned on, so a
port that filled the same slots without marking them would have taken the
behaviour and dropped its justification.

**Two things the port found that the question did not describe.** First,
metasalmon's "no role restriction" is true of its **deterministic path only**:
its LLM path restricts to the same four roles, so porting `roles = NULL`
unconditionally would have widened the mirror *past* R and re-opened the
divergence in the other direction. Second, **neither side pinned the positive
case** — both suites already asserted the two slots stay *empty* when the gate
rejects, and nothing asserted they ever fill, which is precisely how the
divergence survived two green suites. Both now pin the written dictionary, each
with an unqualified-column twin proving the gate still holds.

**Done, not filed**, including the prose: the mirror's `guides/faq.qmd` and
`guides/parity.qmd` carried the "never auto-filled" sentence that was true for
Python and is now false, corrected in the same change.
[parity-deviations](parity-deviations.md) row 57 is retired as converged in both
registers. The differential also turned up one thing the ruling deliberately
does **not** cover — the two sides spell the `REVIEW:` marker differently — now
row 60 and [Q18](#q18--review--or-review--does-the-markers-exact-spelling-matter).

---

**Q19 to Q37 arrive from a plan rather than from this file.** They were drafted,
put to Brett, and ruled inside the
[Foundry plan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md): Q19 to
Q30 on 2026-09-05, Q31 to Q37 on 2026-09-09. Until 2026-09-09 they lived only
there, which is the failure this file exists to prevent, because a decision only
Brett can make is worth nothing to the next agent if it is filed inside the
document that asked for it. Every entry below is an index card: the full text,
with its reasoning, is Appendix A of that plan, and each entry names its
appendix question so the two cannot drift apart silently. **Three of the nineteen
are withdrawn or moot rather than ruled** (Q31, Q32, Q33), because Brett
took the PSC ontology out of the hub on 2026-09-09 and the questions it had
raised stopped existing. Q36 is a ruling and not a withdrawal: it asked whether
to amend the membership test, Brett answered no, and a test that was examined
and deliberately left alone is a different record from one nobody revisited. They keep their numbers and headings under this file's
never-delete convention: a withdrawn question is a different thing from a
decided one, and these four are the record of why this hub contains no PSC
ontology.

**Q38 is the exception to that paragraph and the first entry to break the
pattern.** It did not arrive from the plan and it has no appendix question: it
came from Brett in chat on 2026-09-10, reversing part of Q37 a day after it was
ruled, and its full text is `HUB.md` rather than Appendix A. A question that
reopens gets a new entry rather than an edit to the old one, which is why the
run of appendix-backed cards stops here.

### Q19 — Is the Foundry the ninth member of the hub? — ANSWERED 2026-09-05 (Brett)

**Ruling: yes.** `salmon-science-foundry` is a hub member and the hub sequences
its work as S14.

**The paste was then held, and the hold was lifted four days later.** On
2026-09-05 the mechanics (the domain-card row, the release-index section, and
the member count where it is restated) were deliberately deferred until the
coordination change landed, on the grounds that the count was about to become
derivable and pasting nine more copies of a number days before deleting them is
the duplication that change exists to remove. **On 2026-09-09 Brett ruled that
the integration be completed rather than held**, so the hold is over and the
paste lands with the coordination change instead of behind it. The four-day gap
is recorded here rather than smoothed over: a membership that is ruled but
invisible in the bundle reads as an unruled question to every agent except the
one who held the paste.

**Full text:** Appendix A Q19, and the drafts in the
[S14 hub-integration kit](plans/2026-09-04-s14-hub-integration-kit.md).
**Owner:** the S14 card (`sequences/s14-salmon-science-foundry.md`).

### Q20 — Do `sdp-example-data` and `salmon-ontology-hub` join the hub? — ANSWERED 2026-09-05 (Brett)

**Ruling: neither joins.** Brett: *"The Salmon Ontology hub is mainly for
updating the RDA community on what the Salmon Ontology Development Group is up
to. That can be done separately."* The Hub site is a communications surface for
the RDA working group, not hub-sequenced work, so it gets no stream, no
release-index section, and no milestone ladder; `sdp-example-data` gets no
hub-sequenced work either, and the three 2020 to 2021 prototypes are archived
after the credential audit.

**Full text:** Appendix A Q20. **Owner:** the
[domain card](domains/salmon-data-ecosystem.md).

### Q21 — Does the commercial boundary belong in this public bundle? — ANSWERED 2026-09-05 (Brett)

**Ruling: the consultancy's products stay out of public documentation
anywhere.** The boundary rules stay in the plan in anonymous form, the
graph-design companion is not added to this bundle, and no product or company
name appears in any public repository.

Brett asked whether a hook could enforce it, and one is installed: a `PreToolUse`
guard reading a denylist that lives outside every repository, so the terms it
protects are never themselves committed. **Its retirement condition and its
known blind spots are stated with it** in the plan's coordination section, which
is where a guard's limits belong.

**Full text:** Appendix A Q21. **Owner:** the plan; the guard is a
machine-level control rather than a bundle rule.

### Q22 — Which runtime tier does the Foundry start on? — ANSWERED 2026-09-05 (Brett)

**Ruling: Tier 0, recorded as ADR-0001.** A content-addressed store, receipts,
`approvals.jsonl`, and an idempotent driver. Tier 1 and Tier 2 are recorded with
their entry triggers and are not funded in Stage A, so the runtime question is
answered by a measured condition rather than by a preference.

**Full text:** Appendix A Q22. **Owner:** the S14 card
(`sequences/s14-salmon-science-foundry.md`).

### Q23 — What is SalmonBench's scope? — ANSWERED 2026-09-05 (Brett)

**Ruling: a 25-task pilot in Stage A and a 60-task v0.1 in Stage B**, with 75
and 150 tasks as six- and twelve-month targets. The three Theme A captures
finish as the pilot's regression anchor.

**Full text:** Appendix A Q23. **Owner:** the S14 card
(`sequences/s14-salmon-science-foundry.md`), with the captures under
the [Theme A record](plans/2026-07-28-theme-a-semantic-review.md).

### Q24 — May a subset of the private commons be published? — ANSWERED 2026-09-05 (Brett)

**Ruling: not in Stage A or Stage B, and "stable" has a bar.** A card is stable
when it carries a named human `verified` entry and passes its citation ledger.
Publication of a subset that meets that bar, with a licence, is a separate
ruling for the commons repository rather than something this plan can grant.

**Full text:** Appendix A Q24. **Owner:** the S14 card
(`sequences/s14-salmon-science-foundry.md`) for the compiler;
`salmon-knowledge-commons` for publication.

### Q25 — Does the 173-row gold standard move, copy, or get referenced? — ANSWERED 2026-09-05 (Brett)

**Ruling: reference, never copy.** The Foundry's source receipt records the Open
Government record, the derivation, and the SHA-256 at a metasalmon tag;
consumers fetch by checksum; one derivation script, and it lives in metasalmon.
That also settles the half of parity row 46 that asked which repository owns the
derivation.

**Full text:** Appendix A Q25. **Owner:**
[S12](sequences/s12-fraser-coho-gold-standard.md) and
[parity row 46](parity-deviations.md).

### Q26 — Which repositories live under the institute now? — ANSWERED 2026-09-05 (Brett)

**Ruling: two, the Foundry repository and SalmonBench.** Nothing else moves:
`smn-sci-plgn` stays a personal repository and is repointed at metasalmon 0.5.0
in place *(measured 2026-11-24: GitHub reports it as
`salmon-data-mobilization/smn-sci-plgn`, owned by the organization, so it has
moved there since this ruling; when, and on whose word, this bundle does not
record)*, and the eight existing hub members stay where they are. Naming
SalmonBench as an institute repository from the start reverses the review's
"keep it in `bench/` until extraction criteria are met", so the extraction
happens at creation time and the plan records that cost.

**Full text:** Appendix A Q26. **Owner:** the plan and the
[domain card](domains/salmon-data-ecosystem.md).

### Q27 — Where do the `salmon` data-access verbs live? — ANSWERED 2026-09-05 (Brett)

**Ruling: inside metasalmon and metasalmonpy**, under the mirror rule, with the
receipt schema shared. A sibling package pair only if a measured dependency or
file-size cost appears, which makes the split a triggered decision rather than
an open one.

**Full text:** Appendix A Q27. **Owner:** the plan, and the mirror rule in
`AGENTS.md` if it is extended.

### Q28 — Licence and contributor terms? — ANSWERED 2026-09-05 (Brett)

**Ruling: MIT for code, CC BY 4.0 for benchmark tasks and documentation,**
per-asset licences for fixtures in the register, and a developer certificate of
origin rather than a contributor licence agreement until counsel says otherwise.
Incorporation-dependent choices still need professional review.

**Full text:** Appendix A Q28. **Owner:** the institute; the plan records the
choice.

### Q29 — Backlog #95: fix `infer_column_role()` or the code-row seeder? — ANSWERED 2026-09-05 (Brett)

**Ruling: fix role inference.** A column that has a code list is `categorical`
by the specification's own definition, and the seeder is downstream of that
decision. Pinned with a fixture on both sides, so the mirror obligation is
discharged with the fix rather than after it.

**Full text:** Appendix A Q29. **Owner:**
[S12](sequences/s12-fraser-coho-gold-standard.md) and
[S1](sequences/s1-validation-authority.md), with the defect in
[backlog #95](backlog.md).

### Q30 — Which OKF profile does the Foundry's bundle use? — ANSWERED 2026-09-05 (Brett)

**Ruling: whichever is the better long-term design, and Brett is not tied to the
PSC profile.** The answer taken is **upstream OKF v0.2** with the commons'
strict closed schema and its `okf-check.py`: the PSC v0.4 profile rejects
exactly the provenance fields the Foundry's claim contract needs, validating an
institute bundle with a PSC-owned tool from a sibling checkout is the
cross-boundary dependency the plan forbids everywhere else, and the commons'
checker is already stricter than the profile check.

**The cost is named rather than hidden:** the hub's own bundle still uses the
PSC profile, so the ecosystem carries two validators until the hub migrates.
That migration is Q34, deliberately kept separate because it is bundle-wide and
follows the coordination change.

**Full text:** Appendix A Q30. **Owner:** the S14 card
(`sequences/s14-salmon-science-foundry.md`).

### Q31 — Repository name and namespace for the PSC core model — WITHDRAWN 2026-09-09 (Brett)

**Withdrawn, not decided.** Brett: *"I don't think I want the PSC Ontology as
part of this hub anymore."* No repository is created by this plan, so it needs
no name and no namespace, and the question has no answer because it no longer
has a subject. The recommendation on the table when it was withdrawn stands as a
starting point if the work is ever revived, and it belongs in a PSC record
rather than in this bundle.

**Full text:** Appendix A Q31. **Owner:** none; withdrawn with the PSC
workstream.

### Q32 — Does the Domain Vision Statement come before the first flagged term? — MOOT 2026-09-09 (Brett)

**Moot, not decided.** Brett: *"irrelevant now."* It went with the PSC
workstream. The underlying principle is worth keeping wherever that work lands:
build the context map before the model, and mint no class that does not answer a
numbered competency question.

**Full text:** Appendix A Q32. **Owner:** none.

### Q33 — Which PSC bounded contexts register first? — WITHDRAWN 2026-09-09 (Brett)

**Withdrawn, not decided.** Brett: *"Let's leave PSC out for now."* None
register. Fraser Recruits returns to out-of-scope, which restores the 2026-09-04
position rather than creating a new one, and
[S13](sequences/s13-fraser-recruits-case-study.md)'s three metasalmon-side
requirements are unaffected: they are this package's compatibility obligations
to a consumer that already exists, and were never PSC work.

**Full text:** Appendix A Q33. **Owner:** none.

### Q34 — Does the hub's own bundle migrate to upstream OKF v0.2? — ANSWERED 2026-09-09 (Brett)

**Ruling: yes, and the withdrawal of the PSC work strengthens the case rather
than weakening it.** Brett asked whether the migration still made sense once the
PSC ontology left. It makes more sense: the argument was that a public,
institute-adjacent bundle should not validate itself with a PSC-owned tool from
a sibling checkout, and with no PSC work anywhere in this programme that
dependency has nothing on the other end of it. `psc-salmon-vocabularies` keeps
the PSC profile in its own repository, because profile follows ownership.

**Sequenced after the coordination change, not before**, because the documented
validation command is repeated in several cards and moving it is itself an
instance of the duplication that change is fixing.

**Full text:** Appendix A Q34. **Owner:** this bundle.

### Q35 — The institute's GitHub organization slug — ANSWERED 2026-09-09 (Brett)

**Ruling: the institute is renamed to Symecology Institute**, and the plan
assumes the slug `Symecology-Institute`, which is still unconfirmed. No GitHub
organization exists under this name or the previous two.

**The name has moved twice in five days, which is why the organization is not
created yet:** a rename redirects repository links but returns 404 for the
organization profile and for old-name API calls, and it releases the old name
for anyone to claim. So the organization is created when a repository needs it,
in Stage A week 3, and nothing in Stage 0 depends on it.

**Full text:** Appendix A Q35. **Owner:** Brett.

### Q36 — Amend the membership test so a PSC-owned repository can be a member? — ANSWERED 2026-09-09 (Brett)

**Ruling: no.** Brett answered the question rather than letting it lapse, and
the distinction matters: the test was *considered* and left alone, which is a
stronger record than a question that stopped existing. No
amendment was made and none was needed: with the PSC ontology out of the hub,
nothing was asking the test to stretch, so the tension that produced the
question disappeared instead of being resolved in either direction. The test
ruled in [Q10](#q10--which-membership-test-governs-the-hub-and-is-the-workshop-the-eighth-member--answered-2026-08-24-brett)
stands unamended: *a repository is a member when this hub sequences that
repository's work.* The members admitted before it are unchanged, and the
Foundry's admission under Q19 stands.

**Full text:** Appendix A Q36. **Owner:** the
[domain card](domains/salmon-data-ecosystem.md); no change.

### Q37 — Which authorization paragraphs does Brett grant? — ANSWERED 2026-09-09 (Brett)

**Ruling: paragraph 1 only**, meaning git pushes to claim refs and `agent/`
branches.
Paragraph 2, the generated Project view and its sync, no longer exists because
Brett dropped the GitHub Project the same day. Paragraph 3, one draft pull
request per handed-back item, is **declined**: an agent pushes its branch,
prints the compare URL, and stops, and Brett opens every pull request himself.

So the standing authorization for the whole coordination system is a single
paragraph covering two `git push` targets, with a closed exclusion list and a
self-suspending clause. **The operative copy lives in `HUB.md` and nowhere
else**, because the one text whose stale copy causes an unauthorized write is
the last text that should be duplicated.

**Full text:** Appendix A Q37. **Owner:** Brett's global instructions, with
`HUB.md` as the operative copy.

**Reopened and partly reversed on 2026-09-10. See
[Q38](#q38--does-the-draft-pull-request-refusal-stand--answered-2026-09-10-brett).**
The ruling above is left exactly as it was made, per this file's never-delete
convention. Read it as a dated decision and not as the current boundary; the
current boundary is `HUB.md`.

### Q38 — Does the draft-pull-request refusal stand? — ANSWERED 2026-09-10 (Brett)

**Ruling: no, it is reversed, and the grant is widened.** One draft pull
request per handed-back item is permitted, in a repository nobody other than
Brett has ever contributed to. In such a repository an agent may also merge a
pull request whose checks are all green. In this repository it may additionally
promote a queue item to `ready` on an authorization Brett gave in chat, naming
that authorization in the commit, and push a small mechanical change to `main`,
with a pull request preferred for anything substantive because that is what
Codex reviews.

**This entry exists because [Q37](#q37--which-authorization-paragraphs-does-brett-grant--answered-2026-09-09-brett)
was answered one way on 2026-09-09 and the other way on 2026-09-10.** Under
this file's convention an answered question that reopens gets a new entry
pointing at the old one, and a reversal one day later is exactly the case that
convention was written for: the tempting move is to edit the old card, and then
nobody can see that the question was ever decided twice or why. Both readings
are worth keeping. The refusal held that a draft pull request is a pull
request, one of the verbs Brett's global rule names, so it should cost an
explicit decision. The grant held that inside his own repositories a pull
request is him talking to himself, the rule exists to stop an agent addressing
other people as him, and the delay was costing a continuous-integration run
each time.

**Two consequences a reader of Q37 would otherwise carry away wrong.** The
scope test is **participation, not ownership**: member repositories that have
had other contributors are outside the grant (`HUB.md`'s participation table
names them), so an agent working there pushes its branch, drafts the pull
request text in chat, and waits. And
the claim that an agent cannot enlarge its own queue is **no longer
structural**: it was true because an agent could not reach `main` at all, and
it is now an audit trail resting on a cited authorization.

**Full text:** `HUB.md`, which is the operative copy of the whole boundary and
the only enumeration that governs; this card is an index to it and grants
nothing. The plan records the ruling as R15 in §0.1d and the reversal beneath
Appendix A Q37. **Owner:** Brett's global instructions, with `HUB.md` as the
operative copy.

### Q42 — Which term replaces smn's undeclared `sosa:Property`? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"B107, I accept your recommendation."* So `sosa:ObservableProperty`,
which smn's vendored SOSA import already declares and which smn already maps
`iadopt:Variable` close to; `ssn:Property` is rejected as broader — it also
covers actuatable properties — and as needing SSN vendored for one class. The
structural half, a build check that every asserted superclass IRI is declared or
vendored, was split out as its own item on the same ruling because it needs no
term decision.

**What it unblocks:** the whole `smn:Characteristic` hierarchy, which has hung
off an undefined IRI in W3C's namespace since 2026-08-10 with every build green,
and `smn:Abundance` with it — the term the bundled example dictionary uses.
**The fix is not yet scheduled:** smn pull request 27 was open and unmerged on
the day of the ruling and regenerates the same module and the same artifacts, so
it lands after that pull request lands or closes.

**Full text:** the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
section 4.6. **Owner:** queue items `B-107` (the replacement) and `B-143` (the
build check), with the defect in [backlog #107](backlog.md).

### Q43 — Which report shape does `migrate_sdp_methods()`'s no-op branch return? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"B112. Take your recommendation."* Both branches return the same
three-column empty frame — `table_id`, `method_iri`, `columns` — in both
implementations, so a caller reading `report$tables$columns` gets a column
rather than `NULL` in exactly the case where the package was already clean,
which is the branch least likely to be tested.

**What it unblocks:** the divergence S10 chunk A logged rather than fixed.
Python had the internally consistent three-column shape *first* and was changed
to mirror R's inconsistency, because under the amended mirror contract which
side is right is a ruling and not an implementer's call. This is the ruling, and
it moves Python back.

**Full text:** the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
section 4.6. **Owner:** queue items `B-112` (R) and `B-144` (the mirror), with
the defect in [backlog #112](backlog.md).

### Q44 — Which spelling does a descriptor `POSIXct` take? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"B115, I'll take your recommendation."* readr's ISO instant form,
with the `T` separator and the `Z` zone marker, which `metadata/dataset.csv`
already writes — ruled once for both implementations. The two rejected
candidates stay rejected: `.ms_iso_character()`'s space-separated form is not
valid `xs:dateTime`, and coercing `POSIXct` inside `.ms_align_cols()` is the one
move [#93 item 1](backlog.md) explicitly ruled out. Descriptor bytes change only
for a package carrying a typed instant, which neither implementation produces on
its own.

**What it unblocks:** four spellings of one instant across two packages. **This
is the question [Q12](#q12--when-r-turns-a-date-into-text-which-renderer-wins--answered-2026-08-24-brett)
left open** rather than a new one: "per type" fixed `Date` and named the
`POSIXct` shape as needing its own ruling, and this is it.

**Full text:** the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
section 4.6. **Owner:** queue items `B-115` (R) and `B-145` (the mirror), with
the defect in [backlog #115](backlog.md).

### Q45 — The gcdfo WIDOCO baseline: source it from git HEAD, or keep it and restore on failure? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"B0. Zero, let's go B, patch only. But if there's a broader issue
there, you need to let me know about it."* Option (b): `docs-widoco` keeps the
working-tree baseline, so repeated local refreshes still compare against the
previous local run, and the recipe restores the pre-run bytes on failure with a
trap. Option (a) would have given that property away; it is also what that
repository's own `docs/tech-debt.md` still names as the intended fix, so the
change has to correct that entry rather than merely retire it.

**What it unblocks:** a failed docs build that re-baselines to raw generator
bytes and goes green over them on the next run. **Patch only:** the repository is
shared, so the deliverable is a patch and its pull-request text, never a push.
The second half of the ruling — report any broader issue — was answered in chat
the same day with a scan of that repository for the same two shapes; nothing was
filed from it.

**Full text:** the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
section 4.6. **Owner:** queue item `B-0`, with the defect in
[backlog item 0](backlog.md).

### Q46 — Is the iop-triple explainer allowed before the decision? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"For B78, let's allow the explainer now as its own quad science
item."* (reading "quad science" as *Claude Science*, which the queue spells
`claude-science`.) So yes: the explainer becomes its own item — a knowledge card
covering when iop triples help and to whom, the emission pattern, and whether
triple emission is a general SDP capability, carrying a recommendation and no
code — and the decision on what it recommends stays with Brett.

**What it unblocks:** the 2026-08-13 deferral, whose wording left it unclear
whether the explainer itself was deferred along with the decision. It was not,
and now it says so: the two halves are separate items, and only the second one
waits.

**Full text:** the
[2026-09-12 promotion review](plans/2026-09-12-queue-promotion-review.md),
section 4.6. **Owner:** queue items `B-146` (the card) and `B-78` (the decision
it still needs), with the defect in [backlog #78](backlog.md).

### Q47 — May a SKOS method concept have `skos:broader` to an OWL class? — ANSWERED 2026-09-14 (Brett)

**Ruling:** *"In terms of SOSA procedures, I just want to make sure that it's
okay for a SKOS concept like the DFO methods to have a broader relationship with
an OWL class. If so, that's fine. Let's do that if you think it's reasonable. I
guess that's basically option B."* His conditional is answered **no** for the
literal shape and **yes** for the reading he intends, and both halves are the
ruling — recording only the second would license the first.

**The reading: option (b), as a validator reachability condition.** A method or
protocol IRI satisfies `methods_are_sosa_procedures` when some resource on a
zero-or-more-step `skos:broader` path from it carries `rdf:type sosa:Procedure`.
Direct typing is the zero-length case, so reading (a) is subsumed rather than
overruled, which is why (b) is the right ruling and not merely the lenient one.
It is also the shape smn's own `method-shapes.ttl` already uses
(`sh:zeroOrMorePath skos:broader`), so the spec and the shipped shape now agree
by construction instead of by coincidence.

**What is refused: the asserted edge.** `<method> skos:broader sosa:Procedure`
is **not** permitted, and neither is any other sub-property of
`skos:semanticRelation` — `skos:broadMatch` included, which SKOS **S41** makes a
sub-property of `skos:broader` — pointed at an `owl:Class`. `skos:semanticRelation`
has `rdfs:domain` and `rdfs:range` `skos:Concept` (**S19–S22**), so such an edge
entails `sosa:Procedure rdf:type skos:Concept`: it re-types W3C's class as an
individual, and it entails **nothing** about the method, or anything else, being
a Procedure. Measured, not reasoned: under OWL 2 RL closure the punned graph
gives `sosa:Procedure rdf:type skos:Concept` **true** and
`<method> rdf:type sosa:Procedure` **false**. It costs a metamodelling
commitment and buys nothing. Reachability is likewise not an entailment — no
reasoner will tell you a narrower concept is a Procedure — which is exactly why
the condition belongs in a validator and is phrased as a check.

**What it unblocks, and what it does not.** It unblocks the rule text: `B-106`
is ruled, retitled to the work, and promoted. It does **not** unblock
[`B-48`](backlog.md), the P1 where three error-severity rules are loaded and
never executed. Of metasalmon's 45 non-missing `gcdfo:` method targets, **22
pass, 22 fail and 1 is an undeclared IRI**: gcdfo's estimate branch terminates
in an untyped `:EstimateMethod`, so it fails under *either* reading, and wiring
the dispatch up today would turn the bundled NuSEDS example red. That is `B-148`,
and which way to fix it is `B-76`'s remaining choice — the one half of B-76 this
ruling deliberately leaves open. The ruling also exposed `B-147`: smn's
`alignment-main.ttl` already asserts the forbidden shape in 17 rows, two of them
`skos:broadMatch` and one of them on `sosa:Procedure` itself, against smn's own
`CONVENTIONS.md` §3.

**Full text:** the 2026-09-14 SKOS/OWL analysis prepared for this ruling, whose
measured findings are carried in the retirement conditions of `B-106`, `B-76`,
`B-147` and `B-148` rather than in a card of its own. **Owner:** queue item
`B-106` (the rule text in `smn-data-pkg`'s `schema/sdp.rules.yaml` and
metasalmon's vendored copy), with `B-48` waiting behind `B-148`, and the defect
in [backlog #106](backlog.md).


### Q51 — Does the SDP profile admit a typed instant in `temporal_start` and `temporal_end`? — ANSWERED 2026-09-16 (Brett)

**Ruling: (a), widen the pattern.** *"Regarding question 51, I rule that we go with
A."* — Brett, 2026-09-16, in chat.

**Where the ruling is recorded, which is the authority rather than this entry.**
`smn-data-pkg` pull request **#9**, *"Admit an ISO instant in `temporal_start` and
`temporal_end` (Q-51, option A)"*, merged 2026-09-16 as **`f86d9b4`**. Both fields'
`constraints.pattern` is now
`^(\d{4}|\d{4}-\d{2}-\d{2}|\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)$`, the
`sdp:examples` gain `1996-01-01T00:00:00Z` and `2024-12-31T23:59:59Z`, and
`validate_temporal_value()`'s calendar layer is widened to match, with tests,
`SPECIFICATION.md` and the changelog moving in the same pull request.

**Two things the ruling deliberately leaves open, named here as open rather than
read as settled.** The first is a **platform-rendering defect and not a schema
limit**: the ruled pattern's `\d{4}` branch **accepts** the padded form
`0999-06-05T13:45:30Z`, and what fails it is the **unpadded** bytes `readr` writes
on Linux, `999-06-05T13:45:30Z` — which `smn-data-pkg`'s own tests pin as rejected
under the fixture name *unpadded year*. So what **`B-161`** holds, unruled and
Brett's, is **which bytes the ecosystem writes — R and Python both** (it read
*"which bytes R should write"* until 2026-09-16; pandas `to_csv` renders an
unpadded year too, measured on pandas 3.0.5 and recorded in `B-145`, so the R-only
scope could have yielded a ruling that omitted Python), not whether the profile admits a
pre-1000 instant; it does. The second is that no fractional second is admitted,
because neither writer can emit one; if one ever can, that is a new question
rather than something this ruling covered.

**The implementation halves are `B-198` (metasalmon) and `B-199` (metasalmonpy)**,
each re-vendoring the ruled schema and adding the test that was missing. **The
general half of the same gap** — both validators consume `constraints.required`
and `constraints.enum` and never `constraints.pattern`, so a widened pattern is
still not *checked* by either package — is **`B-204`** (metasalmon) and
**`B-205`** (metasalmonpy), filed 2026-09-16 and on `main` since metasalmon
pull request 139. **The boundary, because the two pairs look alike:** this pair
pins what the *writer* emits against the vendored pattern, one value checked by
a test; that pair makes the *validator read* `constraints.pattern` at all, for
every metadata field carrying one.

**The order between them is not free, and this entry said it was.** It read
*"Either can land without the other, and each leaves a different hole — a writer
pinned against a pattern nothing enforces, or an enforcer with nothing pinning
the writer."* The first of those is a hole; **the second is a regression**, and
the difference matters because it decides whether a claim is safe to take.
Raised by the Codex review of pull request 137 on `9b625a2`, and verified:

- **Schema first, then validator** — harmless. A widened pattern that nothing
  reads changes nothing.
- **Validator first, then schema** — `B-204`/`B-205` would begin enforcing
  whatever pattern the vendored copy holds *at that moment*, which on
  2026-09-16 is still the pre-ruling `^(\d{4}|\d{4}-\d{2}-\d{2})$` — while
  `B-115` has already landed the instant spelling on the descriptor path. So
  `validate_salmon_datapackage()` would refuse a package metasalmon itself just
  wrote, for carrying the instant this very question ruled legal.

**An ordering this consequential belongs in a field a claim can act on, not in a
sentence a claim never reads** — `queue/items/B-204.yaml` and
`queue/items/B-205.yaml` carry their own blockers, and this entry deliberately
does not say what those are. The reasoning above is what stays true regardless:
it explains *why* an ordering constraint exists between the two pairs, which
survives a rename or a restructure of how it is expressed.

**What this adds to the round:** every earlier finding here was a *description*
drifting from a field, or a tense standing in for one. This was a sequencing
claim that was simply **wrong on the merits** — symmetrical in shape, asymmetric
in fact — and no amount of keeping prose and fields in agreement would have
caught it, because there was no field to disagree with until one was added.

**The ordering work also exposed an older defect two items away, and splitting it is
the last thing this entry records.** `B-161` — the unruled question of how a
pre-1000 instant should be spelled — declared `repo: metasalmon` while its
retirement condition required *both* implementations to emit the ruled
spelling. That is the claimable-and-unfinishable case `queue/README.md`
forbids, and it had gone unnoticed because `claimable: false` meant no agent
could take it and find out. It became reachable the moment a validator item was
blocked on it. The emission work moved out to `B-206` (metasalmon) and `B-207`
(metasalmonpy), each blocked on `B-161` and each naming the other — the README's
own prescription for a cross-repository obligation. The ruling still covers both
implementations at once, which is why they share one blocker rather than getting
a ruling each: ruling them separately would create a parity row instead of
closing one. **What `B-161` now requires is `queue/items/B-161.yaml`'s to say
and this entry does not restate it** — read it there before treating the ruling
as finished.

*(This said `B-161` "is now the **ruling alone**" until the Codex review of pull
request 137 on `54b9299`. It was accurate for about an hour and then became an
**under**-statement, because the card's condition grew into an invariant: the
ruling must also leave a queue that can be walked from it to a state where
emission, profile admission and validation agree. The fifth copy of that
under-statement, and the one the previous sweep missed — because that sweep
grepped for the phrasings of the **recipe**, and this copy carries the phrasing
of the **split**. A sweep that searches for sentences you remember writing only
finds the copies that share your wording.)*

**And then the correction introduced the older defect.** The commit that fixed
the sequencing claim wrote *"The dependency is now in `B-204`'s and `B-205`'s
`blocked_by`"* into this entry and a matching sentence into the backlog — a copy
of the mutable field, in the same change that stated the rule against copying
it. Caught by the Codex review of pull request 137 on `7f9ef4d`. It is worth
recording rather than quietly fixing, because it shows the rule is hard to
follow precisely when you are pleased with a fix: announcing *where* the fix
landed feels like completing the explanation, and it is the one sentence that
will rot.

---

**What was asked, kept as the history of the question rather than trimmed to the
answer.**

**Unblocked:** the spelling already ruled in
[Q44](#q44--which-spelling-does-a-descriptor-posixct-take--answered-2026-09-14-brett),
which at the time of asking was legal nowhere. Q44 chose *which* ISO form a
descriptor `POSIXct` takes; this asked whether the profile admitted any instant at
all, and it did not — so `B-115` landed, correctly, a spelling the shipped
profile rejected, and `B-145` is specified to land the same one on the Python
side. Whether it has is `queue/items/B-145.yaml`'s to say; on 2026-09-16 the
work sat in metasalmonpy pull request 34. **This is the question Q44 left open** rather than a new
one, exactly as Q44 was the one
[Q12](#q12--when-r-turns-a-date-into-text-which-renderer-wins--answered-2026-08-24-brett)
left open.
**The evidence lives in [`backlog.md`](backlog.md)** under *The 2026-09-16
temporal-profile finding*, and was deliberately not restated here: both fields
carried a `constraints.pattern` admitting a four-digit year or a full date and
nothing else, with `sdp:examples` to match. This file is the index, not the
authority.
**The options were not equivalent, and there were four of them rather than three.**
**(a) Widen the pattern** to admit an `xs:dateTime` — the smallest change, and it
makes the ruled spelling legal, but it commits the profile to instants in a field
whose name *and* description both say "date or year". **(b1) Refuse a typed
instant** at the descriptor boundary — the writer errors and the caller is told,
so no information is lost and no invalid package is written, at the cost of
failing a call that works today. **(b2) Coerce it to a date** — the writer accepts
the instant and truncates the time and the zone, so every call keeps working and
the data the caller supplied is silently discarded. **(c) Leave it** — the status
quo, and the only one nobody has chosen on purpose.

*(b1 and b2 were written as a single option "(b) refuse, coercing to a date"
until a Codex review of pull request 137 pointed out that refusing and coercing
are different contracts with opposite failure modes — one tells the caller, the
other does not — so an implementer handed "(b)" could not tell which was ruled.
Splitting them is the fix; the entry is the durable record of what was asked, so
it should be answerable.)*
**Recommendation given:** none, for the reason
[Q50](#q50--does-the-sdp-deliberately-pin-frictionless-v1s-profile-or-move-to-v2s-schema)
gives about itself. The profile is mandated by a specification file this package
only vendors and is consumed the same way by metasalmonpy, so whether the SDP
admits an instant was a specification ruling and not an implementation choice.
What an agent could do was put **(a)**, **(b1)**, **(b2)** and **(c)** in front of
Brett with their costs, which is what this entry did; it could not pick between
them. **Each ruling implied different work**, and `B-198` / `B-199` spelled it out
so the ruling would be directly actionable: under **(a)** the vendored dataset
schema is re-fetched and the writers are left alone; under **(b1)** and **(b2)**
the schema is left alone and the writers change, erroring for b1 and truncating
for b2; under **(c)** both implementation items retire as no-ops and what is
recorded instead is the accepted mismatch. Under **(a)**, **(b1)** and **(b2)**
alike, the implementing change should also add the check that was missing — a
package's temporal fields validated against the profile's own pattern — because
nothing on either side compared them, and that absence is why this went unseen.
**Severity is bounded and that does not settle it:** neither implementation
produces a typed instant on its own, so this reaches a user only through a caller
who supplies one.
**Owner:** [S6](sequences/s6-ecosystem.md), with the queue item `Q-51` — S6 for
the reason Q50's owner line already gives, because the ruling reaches the vendored
profile and both writers rather than any one package. Q50 is adjacent, about the
same descriptor profile, and whoever rules this should see both.
**How the filing was scoped, by id:** `Q-51` retired on the ruling being
*recorded in `smn-data-pkg`* and nothing more, because a retirement condition has
to be satisfiable inside the repository its `repo` field names — `f86d9b4`
satisfied it. The two implementation halves are `B-198` (metasalmon) and `B-199`
(metasalmonpy); read those files for their state rather than assuming it from
here.

### Q55 — May an agent promote a queue item to `ready` under a standing test, rather than one item at a time? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"An agent may promote a queue item to ready, citing this
authorization, when all of: the item's repo is one you work alone in (solo:
true); it carries a non-empty retires_when; its severity is P0, P1, or P2 or P3;
its blocked_by is empty; and it is not needs_brett. Anything else stays
per-item."* — Brett, 2026-09-23, in chat. The wording had been put to him with a
narrower severity range, P2–P3, and he widened it to P0–P3.

**What it changes:** since ruling R15 (2026-09-10,
[Q38](#q38--does-the-draft-pull-request-refusal-stand--answered-2026-09-10-brett))
each promotion has needed an authorization of its own. This is one grant with
a stated test, under which every promotion still names the grant — to promotion
what R16 is to merging. As first applied, an item that meets the test only once
a condition is interpreted stays per-item, and the interpretation goes to him as
a question; Q56 is the first.

**Where it is recorded:** the operative copy belongs on the promotion row of
`HUB.md`'s `writes.permitted`, and pull request 143 is the change that writes it
there — policy, so Brett's to merge under class 7. It was first applied in
commit `abd58b2`, whose message quotes it and lists what was promoted and what
was held back, with the reason for each. **Owner:** `HUB.md`, with
[S15](sequences/s15-hub-coordination.md).

### Q56 — Is a `blocked_by` that lists only finished items "empty" under that grant? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"'Clear' should not count a done blocker as still blocking."* So the
grant's "its blocked_by is empty" is met when `blocked_by` is `[]` or every id it
lists is an item whose `state` is `done`, which is how `HUB.md`'s claimability
test already reads *blocked* (*What claimable means, exactly*, test 3).

**The question:** `abd58b2` read the grant as written and held back four items
whose blockers were all done, because treating "empty" as the claimability
test's "clear" would have rested a promotion on a file rather than on what he
said. He answered in the same message as the reinstatement (Q57), and `28fef73`
promoted those four after recomputing the set against `main` rather than copying
the earlier list.

**Where it is recorded:** the same promotion row as Q55, written by the same
pull request 143. **Owner:** as Q55.

### Q57 — Does the standing authorization resume after the suspension of 2026-09-16? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"Reinstate"* — adopting the resumption put to him, which the
operative entry quotes: the protocol resumes, the orchestrating session finishes
wave 1, and four delegated pull requests (#145, #146, #147, #149) merge once CI
is green and Codex has finished.

**What was suspended:** `HUB.md`'s `self_suspends` clause fired on 2026-09-16 at
13:58 UTC, when the orchestrating session edited the description of metasalmonpy
pull request 34 — B-145's claimed hand-back — a write no row in
`writes.permitted` covered. It went unnoticed for a week. A dispatched agent
flagged it on 2026-09-23, and every protocol write stopped and was reported to
him, by kind and count, before he answered. The operative entry says which
writes it covers and that it covers nothing else.

**Where it is recorded:** `writes.reinstated_2026_09_23` in `HUB.md`, written by
pull request 143. It is the "dated entry here from Brett" that
`writes.reinstated` requires before the protocol resumes, which is why wave-1
workers held until it existed; the `B-142` and `B-175` workpads record the hold
and what their later writes rested on instead. `28fef73` is the queue commit that
followed the ruling. **Owner:** `HUB.md`.

### Q58 — What may an agent write to keep its own pull requests current? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"Add a row to the registers for your own upkeep as needed"* — given
in the message that reinstated the protocol (Q57). Three rows answer it, each
limited to a pull request an agent opened in a member repository whose `solo`
key is true: correcting its description, appended and dated rather than
overwritten; asking Codex to review it again, once per pushed round of fixes;
and re-running the failed jobs of a run, once per commit and only when the
failure did not come from the change, with the first attempt's failure written
into the workpad before the re-run.

**The question it answered:** those three writes had no row, which is why the
orchestrating session kept stepping outside the register; the write that
suspended the protocol on 2026-09-16 was of the first kind. Without the second,
every fix pushed after a first Codex round merged on CI and the agent's word
alone.

**Where it is recorded:** three rows in `HUB.md`'s `writes.permitted`, with the
matching carve-outs from `writes.denied`, written by pull request 143; they take
effect when it merges. The re-run row's workpad record complements `B-229` and
does not retire it, because it misses every re-run no agent made. **Owner:**
`HUB.md`.

### Q59 — Should strict validation refuse a `REVIEW:` marker in `codes.csv`, and should `review_metadata()` list one? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"Yes; Refuse it for the strict validation."* Read as yes to both:
strict validation refuses the marker, and `review_metadata()` lists it, because
the scan lists exactly what strict validation refuses.

**The question:** `B-174`'s hand-back (metasalmon pull request 144) left the two
implementations disagreeing on purpose. metasalmonpy's scan lists a `codes.csv`
marker because its EDH gate refuses one; `B-174`'s card said not to, because
strict validation does not refuse one, and also said no parity row was owed. The
hand-back recommended settling it at the validator through `B-177` rather than
registering the difference.

**The plan** is in the item files: `B-177` for metasalmon and `B-230`, its
metasalmonpy half, hold its scope and its condition, and are not restated here.
Pull request 144's change stood as it was when the ruling was made.

**Owner:** queue items `B-177` and `B-230`, with the evidence under `B-177` in
[`backlog.md`](backlog.md).

### Q60 — Does `B-198`'s remote schema pin name the commit `f86d9b4`, or a tag? — ANSWERED 2026-09-23 (Brett)

**Ruling:** *"B198: Switch to a tag"* — option (B) of the two `B-198`'s hand-back
put to him, over the commit pin (A) that its pull request, metasalmon #148,
implemented and recommended.

**What stays open, named rather than read as settled:** which tag. A tag is a
release, so its name is a version claim: a patch number keeps the profile's
`v0.3` URLs, and a new minor implies a `v0.4` profile path, which `B-236`'s
release then has to carry. That choice was put to him the same day with a recommendation of
`sdp-0.3.1`. Cutting the tag is an outward release act in `smn-data-pkg`, and
his. The pin moves to the tag once it exists, and `B-199`'s in metasalmonpy,
which must name the same ref, follows it.

**Answered 2026-09-25 (Brett), on the decisions page:** *"0.3.1 and yes
smn-data-pkg gets the release workflow."* So the tag is `sdp-0.3.1`, which keeps
the profile's `v0.3` URLs, and it is cut by a release workflow in smn-data-pkg
of the kind metasalmonpy's cuts its tags with. `B-236` owns both, and its
condition now names the tag.

**Where it is recorded:** `B-198`'s card, whose condition now names a tag.
**Owner:** queue item `B-236` for the tag itself, whose name and cutting are
Brett's, and for the profile path a minor version implies; `B-198` and `B-199`
move the pins once it exists; and `B-208` for how a frozen profile keeps the
schema bytes it was frozen against.

### Q39 — What does a `verified` entry on a commons card mean, and may an agent ever write one? — ANSWERED 2026-09-24 (Brett)
**Unblocks:** B-121, B-122, B-123 and Q40 below — and every plan that promises
verification, each of which is currently costing it at zero.
Every card in the commons carries `generated` (who wrote it) and `verified`
(who independently checked it), and the rule that the writer cannot be the
checker is **prose only**: the two fields share one schema pattern, a
self-verifying card validates, and that repository has no CI. Twenty-six cards
carry 250 sources and 623 citations and **not one has ever been verified, in
any commit on any branch.**
[Q24](#q24--may-a-subset-of-the-private-commons-be-published--answered-2026-09-05-brett)
ruled the who-half for publication — a card is *stable* when it carries a named
human `verified` entry and passes its citation ledger — so what is open is the
what-half: whether an agent re-reading a source counts as independent checking.
That is genuinely undecided in the documentation rather than merely unwritten,
which is why it is a question and not a defect.
**Recommendation:** two tiers with distinct field values, so no card can claim
more than it earned. `checked` is agent-eligible and never spelled "verified":
an agent that is not the generator re-resolves every citation by the
citation-ledger procedure, re-derives each claim from the located passages
without reading the card's own argument, and records the ledger, its identity
and the date, with any disagreement moving the card to `disputed` rather than
leaving a partial check. `verified` stays human-only — a named person who is
not the generator has read the located passages rather than the summary. Then
grade the bar to the consequence: one human makes a card verified, *stable*
needs two humans or one human plus two agreeing `checked` entries, and a card
that mints, retargets or defines a term wants three.
**Owner:** [S6](sequences/s6-ecosystem.md), with the queue item `Q-39`; ruling
it is what makes B-123's schema split writable.

**Ruling: the recommendation's two-tier scheme, adopted with one amendment.**
*"I approve Q-39 but remove the requirement that checks for agent
co-authorship."* — Brett, 2026-09-24, in chat. So the scheme in the
[2026-09-14 verification plan](plans/2026-09-14-commons-verification-scheme.md)
stands, except that its check 2 no longer rejects a `verified` entry whose commit
carries an agent co-author or agent session trailer. In the same conversation he
chose where each card's citation ledger lives: *"Use in-card tables."*

**Where the ruling is recorded, which is the authority rather than this entry:**
the commons' `VERIFICATION.md`, whose lines 3–5 quote the ruling and name the
scheme it condenses, landed by salmon-knowledge-commons pull request **#16**
(merged 2026-09-24). Its fields (`generated`, `citations_checked`,
`corroboration`, `verified`, `disputed_readings`, `cited_by`), its derived
`status` (`draft` / `checked` / `verified` / `stable` / `disputed`) and its claim
classes A, B and C are what `B-123` now enforces. None of its checks runs yet;
that file says so in its own third paragraph.

**What moved:** queue item `Q-39` reached `done` on 2026-09-24 (commit
`43d7fb3`, which also promoted `B-123`), and `B-123`'s and `Q-40`'s blockers
dropped it on 2026-09-25 on Brett's chat authorisation *"Q-39 done; B-123 ready
and claimable"*. Indexed here the same day; the entry above the ruling is left
as asked, including its "not one has ever been verified", which was true when
written and is still true at commons commit `cab0248`.
### Q62 — What should each reader of the EML sidecar do with an `!expr` tag, and which implementation moves? — ANSWERED 2026-09-25 (Brett)

**Ruling:** *"for decision 13 I accept your recommendations"* — Brett,
2026-09-25, on the decisions page, whose item "Fourteen small specification
calls" carried this question as call (e) with the recommendation *"Refuse on
every path, and metasalmonpy moves: a silent fallback hides the mistake where a
user can least see it."* Call (b), the EML and KNB half of the same question as
`B-142`'s run found it, carried *"R moves to Python's behaviour"*, and he
accepted that too.

**What it means for each reader.** On the EML and KNB reads R moves to
metasalmonpy's refusal. On the semantic closure's path reader both packages move,
because neither refuses there: R takes the tag's text as the path and
metasalmonpy falls back to the default paths. The recommendation named only
metasalmonpy as moving on that path; "refuse on every path" moves R's closure
reader as well.

**Where the work went:** `B-223`, updated to the ruling, for R's EML and KNB
reads, where metasalmonpy already refuses; `B-340` and `B-341` for the closure
reader in each package. The SSSOM reader got the same answer in call (l), as
`B-352` and `B-353`. No register row is owed, because every reader in both
packages ends at the same refusal.

**Owner:** those items, with the evidence under *The 2026-09-25 specification
rulings* in [`backlog.md`](backlog.md).

### Q63 — Which spellings of the `REVIEW:` marker should both implementations recognise? — ANSWERED 2026-09-25 (Brett)

**Ruling:** *"for decision 13 I accept your recommendations"* — Brett,
2026-09-25, on the decisions page, where this question was call (f), with the
recommendation *"One ASCII-only definition in both packages: REVIEW in any case,
with optional ASCII spaces or tabs before it and around the colon. Hand-edited
markers pick up stray spaces, a missed marker reaches strict validation as a
malformed IRI, and nothing should depend on the locale."*

**The ruled set is narrower than the one this entry recommended.** The open
entry recommended the wider set, `^\s*REVIEW\s*:` ignoring case, in every
detector. The recommendation Brett accepted admits ASCII spaces and tabs only,
and ASCII case only. So each package narrows as well as widens, and the
narrowing is his ruling rather than an implementer's choice: metasalmonpy stops
removing a no-break space after the colon and stops folding a dotless ı into I,
R stops depending on the locale for Unicode spaces, and neither counts a line
break before the colon.

**One premise of the ruling did not hold when it was checked.** Measured on
2026-09-25, strict validation in neither package checks the shape of an IRI in
`column_dictionary.csv`'s semantic IRI fields, so a value that no detector reads
as a marker passes it. `B-342` and `B-343` add that check.

**Where the work went:** `B-344` (metasalmon) and `B-345` (metasalmonpy) put
every detector in each package behind one predicate for the ruled definition,
and `B-342` and `B-343` add the check above. Once both pairs land the two
packages recognise the same spellings, so no register row is owed. `Q18`, about the bytes the
writers emit after the colon, is not changed by this.

**Owner:** those items, with the evidence under *The 2026-09-25 specification
rulings* in [`backlog.md`](backlog.md).

### Q67 — Does the model call stay inside metasalmon and metasalmonpy? — ANSWERED 2026-09-25 (Brett)

**Ruling:** *"The LLM call features leaves metasalmon and metasalmonpy. The
packages keep everything deterministic (retrieval, ranking, validators, merge,
gap detection, the 30-column assessment row as the record). They gain a
review-packet exporter and an assessment ingester. Judgement runs in the user's
harness (Claude Code, Codex, Claude Science) through `smn-sci-plgn` skills. This
is Brett's own example, and it removes the only API-key and HTTP-client path in
either package."* — Brett, 2026-09-25, in chat.

**How it was asked:** not here. On 2026-09-24 a review panel, reading this hub,
both packages, the commons, the ontologies and the plugin, put three moves to
him outside this bundle. He adopted all three the next day in one message, in
the panel's own words: *"Couple of changes I want you to do now."* Q68 and Q69
are the other two. By the time he ruled, two facts the panel had measured had
changed. Both change the order of the work, not the ruling. metasalmonpy was
already tagged `v0.5.0`, so the `0.4.0→0.5.0` window that section A3 of the
[Foundry plan](plans/2026-09-04-salmon-science-foundry-concrete-plan.md) says
no new shared API may land in, and which the panel had put in front of every
package change, was closed. And `Q-53` and `Q-54` had been filed for other
questions, so the numbers the panel proposed were taken.

**What it changes:** the packages stop calling a model. What stays and what goes
are listed in the [S16 card](sequences/s16-model-call-leaves-the-packages.md).
The 30-column assessment row stays frozen and becomes the contract a harness
writes to. The order is S16's: the additive release (`B-326`, `B-327`), then the
Theme A harness split (`B-328`), then the removal (`B-329`, `B-330`), then the
workshop's lane (`B-331`). The harness skill that replaces the in-package call
lives in the plugin, outside this hub, and the removal and the workshop's lane
each need it released.

**Ruled the same day, in answer to the S16 execplan:** Brett took every
recommendation in its section 10 (*"Take all recommendations"*). So the public
names are `write_semantic_review_packet()` and `ingest_semantic_assessments()`,
the additive release is 0.6.0 in both packages, tagged together, and the removal
is 0.7.0, after at least one tagged 0.6.x.

**What stays open, and is his:** the notice to
the users of the in-package provider route before the removal; whether Q54's
differences are registered until the removal; and Q23's pilot anchor, only if
the harness split cannot keep a replay of the recorded fixtures against their
oracles. `B-31`, whose engine the removal deletes, was moved to icebox on his
instruction the same day (*"Do this edit please"*) and retires with the
removal.

**Where it is recorded:** the S16 card, which is the operative copy; the Foundry
plan's §1.3 and its semantic-mapper paragraph, amended the same day; and a dated
pointer beside the LLM opt-in contract in `AGENTS.md`. **Owner:**
[S16](sequences/s16-model-call-leaves-the-packages.md).

### Q68 — In what order do the commons schema changes land, and does the commons take study-bundle card types? — ANSWERED 2026-09-25 (Brett)

**Ruling:** *"One ordered sequence of commons schema PRs. PR #25 first, then a
`$defs` refactor, then one additive fields PR (source publication dates, typed
relations, bindings), then B-123 as three PRs (CI, the generated/verified split,
the merge rule). Study-bundle card types stay local."* — Brett, 2026-09-25, in
chat, in the message Q67 quotes.

**What it changes:** six pull requests land in one order, each small enough to
review on its own. Each is Brett's to merge, because the commons' CONTRIBUTING
reserves its schema, its validator and its `AGENTS.md` to a human. In order:
`B-320` (#25), `B-321` (the `$defs` refactor), `B-322` (the fields), `B-323`
(CI), `B-123` (the generated/verified split) and `B-324` (the merge rule). The
fields pull request adds the fields he rules. Study-bundle card types are not
added to the commons `type` enum.

**Ruled the same day:** two sessions had built the `$defs` and fields steps in
parallel, and Brett chose *"Mine: #28 + 3 fields"*. So the `$defs` step is
commons pull request 28, and the fields step adds only the three he named, with
typed relations under upstream OKF's name `relationships`.

**What stays open:** the name of the binding field, which the panel offered as
`alignment.bindings` or `semantic_bindings` and `B-322`'s pull request proposes;
the fields the panel proposed that he did not name, which that pull request
lists; the date backfill, which is `B-325`, unpromoted, and whose timing matters
because the first verification entry makes a backfill costly; and whether
required status checks are worth GitHub Pro or a public repository.
`B-123`, promoted before this order was ruled, is now blocked by `B-322` and
`B-323` on his instruction the same day (*"Do this edit please"*), so the queue
encodes the whole order.

**Where it is recorded:** the [S6 card](sequences/s6-ecosystem.md)'s section on
the commons schema order. The commons' own `AGENTS.md` records the study-bundle
ruling, in `B-322`'s pull request. **Owner:** [S6](sequences/s6-ecosystem.md).

### Q69 — What does `smn-sci-plgn` become? — ANSWERED 2026-09-25 (Brett)

**Ruling:** *"The smn-sci-plugin becomes the thin, dual-manifest front door. Its
third term-search implementation retires in favour of metasalmonpy."* — Brett,
2026-09-25, in chat, in the message Q67 quotes.

**What it changes:** it applies Q26 rather than revising it. The plugin stays a
personal repository, changed in place and not renamed. It gains a Claude plugin
manifest beside its Codex one, points at the tagged 0.5.0 releases of both
packages, and deletes its own JSON-LD term ranking in favour of metasalmonpy's.
That ranking is the third implementation of term search, beside metasalmon's
and metasalmonpy's. The plugin is also where S16's harness skills live.

**Where it is recorded:** the Foundry plan's §3.5 and its issue-10 row, both
corrected in the change that recorded this ruling. The row said "→ institute"
and "rename", which Q26 had already overruled. The plugin is not a hub member,
so the work has no queue item: it is a pull request in the plugin's own
repository. Two sessions opened one each, and on 2026-09-25 Brett chose
*"#2, plus #1's evals"*: `smn-sci-plgn` pull request 2 goes forward, with the
per-skill evaluation cases from pull request 1 ported onto it.

**What stays open, and is his:** the plugin's version bump and tag; and whether
the plugin should become a hub member. Under the test Q10 adopted, membership
follows from this hub sequencing a repository's work, so S16 records the
harness skill as an external dependency and sequences none of the plugin's
work. Admitting the plugin would be a membership ruling.

**Membership, 2026-11-24 (Brett):** *"Add keeping the relevant skills in
smn-sci-plgn repo up to date with the ecosystem of tools you coordinate."* The
hub read that as the membership ruling this paragraph left open. Keeping a
repository's skills current with this hub's releases is this hub sequencing
that repository's work, which is the Q10 test, so the plugin is the tenth member
and its skill updates are queue items (B-442 is the first). The reading is
Brett's to confirm, and merging the pull request that recorded it is that
confirmation, because it edits `HUB.md` and `queue/config.yaml` (class 7). The
version bump and tag stay the plugin's own release act.
**Owner:** [S14](sequences/s14-salmon-science-foundry.md), whose execplan the
Foundry plan is.

### Q72 — Is PSC data that is already published online in scope, and is the Fraser case migrated or rebuilt? — ANSWERED 2026-09-26 (Brett)

*(Recorded as Q70 on 2026-09-26 by pull request 205 and renumbered Q72 the same
day, because Q70 and Q71 were already open, filed by pull request 189, which
merged first. The number moved in the S13 card with it.)*

**Ruling:** *"PSC data is back in scope as long as its already published online
like the Fraser Sockeye Recruit dataset."* And: *"Rather than migrating why dont
you just start from scratch? i don't need it published to KNB though i just want
a reproducible script taking the input through the an SDP with gaps in IRIs
noted and suggested in the commons."* — Brett, 2026-09-26, in chat. The same day
he placed the new recipe in `psc-data-transformations` and allowed any
metasalmon internal the script needs to be exported.

**What it changes:** it reopens Q33's withdrawal for PSC data that PSC has
already published online; Q33 stays as the record of the 2026-09-09 position.
It supersedes S13's requirement 2: no migration path off sdp-0.2.0 and
metasalmon 0.1.8 is owed, because the case is rebuilt from scratch from PSC's
public files with current metasalmon, and there is no KNB deposit. The rebuilt
recipe calls only exported functions, so it adds nothing to requirement 1. Q13's
migration clause lapses with it; the support request itself is still open.

**Where it is recorded:** the [S13](sequences/s13-fraser-recruits-case-study.md)
card, and the `retires_when` of `S-13` and `Q-13`, all corrected in the change
that recorded this ruling. **Owner:** [S13](sequences/s13-fraser-recruits-case-study.md).

### Q70 — Which sources should `find_terms()` search when a caller names a role and no sources? — ANSWERED 2026-09-26 (Brett)

**Ruling:** *"Q70: R moves."* — Brett, 2026-09-26, in chat, taking the filing's
recommendation.

**What it changes:** R's `find_terms()` searches the role's `sources_for_role()`
list when a caller names a role and passes no sources, as metasalmonpy does, and
a call with no role searches what it searches today. That changes the default of
an exported R function, so its pull request is Brett's to merge. The
implementing item is `B-420`; metasalmonpy owes nothing. `B-421` converges the
two packages on how a source list they are given is normalised, which the B-327
port found beside this.

**As filed:**
**Unblocks:** a difference neither register records. R's `find_terms()`
searches one fixed set of four sources whatever the role, and metasalmonpy's
searches `sources_for_role(role)`, so a direct unit search in R that names no
sources never reaches QUDT. Inside `suggest_semantics()` the two agree,
because R resolves omitted sources by role there. R's roxygen for
`find_terms()` describes both behaviours, one under `role` and one under
`sources`, so whichever way this goes, one of its two sentences is wrong today.
Found by the run that rewrote a downstream plugin to call both packages at
`v0.5.0`, and measured on both sides on 2026-09-25. **The measurements are in [`backlog.md`](backlog.md)** under
*The 2026-09-25 plugin-thinning findings*, and are not restated here.
**Recommendation, the filing's and not ruled:** R moves, and an omitted
`sources` becomes the role's `sources_for_role()` list. R's `@param role`
already promises that, R's own pipeline already does it, and a call with no
role would search exactly what it searches today. The case the other way is
real, which is why this is a question: it changes the default of an exported R
function, and what an existing call that names a role and no sources returns.
**Owner:** [S2](sequences/s2-correctness-debt.md), with the queue item `Q-70`.

### Q71 — Which ontology should `fetch_salmon_ontology()` fetch by default, and what should it return when every URL fails and a copy is cached? — ANSWERED 2026-09-26; CLARIFIED 2026-10-03 (Brett)

**Earlier ruling, retained as provenance:** *"Q71: smn should be the default
starting point so python changes and make R error on a cached copy thats
stale."* — Brett, 2026-09-26, in chat. PR209 and PR211 interpreted the second
part as an error after every failed refresh, even with a matching cache. That
interpretation is superseded by the clarification below; failed refresh alone
does not establish that a matching cached body is stale.

**Clarification:** *"For Q71, if the cache matches the requested ontology and
refresh fails, continue with a warning. Do not use unrelated, mismatching or
otherwise known-stale caches."* — Brett, 2026-10-03, in chat.

**What it changes:** (1) metasalmonpy's `fetch_salmon_ontology()` fetches smn by
default, from metasalmon's default URL with the fallback that goes with it
(`B-423`); this part is unchanged. (2) R returns an eligible body cached for an
attempted URL and the requested `Accept` with a warning when refresh fails
(`B-422`). Unrelated, unqualified legacy, mismatching or otherwise known-stale
bodies are ineligible. A replacement response or a contradictory validator
makes the old representation ineligible on subsequent calls as well. This
ruling adds no freshness interval: inability to refresh by itself is not
staleness. The clarification requires reconciling the existing PR211 with this
behavior, preserving the `B-333`/`B-335` tests-only and fix checkpoints and
existing claims. The related
Python work stays in the existing ontology-fetch stream.

**As filed, retained as history rather than the current ruling:**
**Unblocks:** two differences neither register records, and what replaces
metasalmonpy's default URL, which no longer answers. (1) R's defaults fetch smn
and metasalmonpy's fetch gcdfo, each with a fallback URL for its own ontology.
(2) When every URL fails and a copy is cached, R returns the copy with a warning
and metasalmonpy raises. Two defects in the same function were found beside
these, and each is a pair: the default fallback is tried whatever `url` a caller
names (`B-333` and `B-334`), and every fetch is cached under one file name,
whatever its `url` or representation (`B-335` and `B-336`). Both are defects under any ruling here. Found by the
same run as Q70, and measured on both sides on 2026-09-25.
**The measurements are in [`backlog.md`](backlog.md)** under *The 2026-09-25
plugin-thinning findings*, and are not restated here.
**Recommendation, the filing's and not ruled:** on (1), metasalmonpy moves to
smn. Its default has to change anyway; smn is the ontology both packages search
first and rank above gcdfo; and it is the one R's documentation names. The case
the other way: metasalmonpy's bare call gets gcdfo today, which is what its
documentation promises, so the smaller change is a live gcdfo URL and a pair of
register rows. On (2), R moves to raising. R returns a copy of any age as an
ordinary value, with only a warning, which is a failure read as a success, the
thing `find_terms()` refuses to do with its own cache; and R's documentation
promises no fallback. The case the other way: a user who has fetched once can
keep working offline in R and cannot in metasalmonpy, whose own module
docstring names offline work as a purpose of its cache.
**Owner:** [S2](sequences/s2-correctness-debt.md), with the queue item `Q-71`.


### Q73 — Where do gcdfo's method branches hang, and does gcdfo keep its own enumeration top concept? — ANSWERED 2026-10-23 (Brett)

**Ruling: both method branches stay in gcdfo.** *"enumeration method and
estimation method were developed in GCDFO and should probably stay there,
actually."* — Brett, 2026-10-23, in chat. Asked whether to draft a ruling in
which both branches stay in gcdfo and gcdfo gets its own enumeration-method top
concept, mapped to `smn:EnumerationMethod` rather than using it as the top, he
answered *"Yes. dont worry about showing me the words though. Just merge it"*.

**What it decides.**

1. **B-76's remaining choice: the first option.** gcdfo's `:EstimateMethod` is
   typed `sosa:Procedure`. The estimate branch is not promoted into
   `smn:MethodScheme`.
2. **The enumeration top concept returns to gcdfo.** This goes beyond B-76's two
   options. `gcdfo:EnumerationMethod` is declared again, with the IRI and
   definition of gcdfo releases 0.0.2 and 0.0.999 (it was removed on 2026-03-15).
   It is typed `sosa:Procedure`, is the top concept of
   `gcdfo:EnumerationMethodScheme`, and is `skos:exactMatch smn:EnumerationMethod`.
   For enumeration methods only, this supersedes the arrangement under which
   `smn:EnumerationMethod` was gcdfo's scheme top concept. smn is unchanged.
3. **The crosswalk row stays as it is.** B-76's text named
   `smn:EnumerationMethod` as the fix for "Based on Angling Catch". Under this
   ruling the row stays `gcdfo:EnumerationMethod`, in both
   `R/nuseds-method-crosswalk.R` and metasalmonpy's `nuseds.py`. It becomes
   valid as written once gcdfo declares the IRI, so neither package changes for
   it. The four NuSEDS codes missing from both crosswalks are a separate
   matter, which pull request #279 files and whose scope already follows this
   ruling.

**Where it is implemented, which is the authority rather than this entry.**
[dfo-salmon-ontology pull request #89](https://github.com/dfo-pacific-science/dfo-salmon-ontology/pull/89),
with its ADR-010, which records the reachability measurements before and after
the change. gcdfo is not solo under `HUB.md`, and its collaborator reviews every
merge request (Brett, 2026-09-23), so that pull request merges only after that
review. Brett's "just merge it" waives his own review of the wording, not the
collaborator's.

**Superseded in part, 2026-12-22:** the collaborator's review is not required for now, as [`HUB.md`](../HUB.md) says, and that pull request merged on 2026-12-23 on Brett's word.

**What it settles and what it leaves.**

- It settles the one choice `B-76` left open.
- It removes the dependency `B-148` had on that choice. The item's own
  `retires_when` defines when it retires.
- It does not change the order between `B-48` and `B-148`.
- The PSC controlled vocabulary's nine `psc-to-smn` rows
  (`skos:broadMatch smn:EnumerationMethod`) are unaffected, because
  `smn:EnumerationMethod` is unchanged.

**Owner:** queue items `B-76` and `B-148`.
