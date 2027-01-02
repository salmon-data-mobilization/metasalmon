---
title: "The hub queue"
description: "What the queue under queue/ is, what one item file means, how an evidence pointer resolves, which venue an item wants, why a claim is a git ref rather than a row in a tracker, exactly what the private-terms guard does and does not see, why there is no GitHub Project, and the rule that a card restating queue state is a defect."
status: draft
tags: [coordination, queue, hub]
---

<!--
This directory is deliberately outside the `knowledge/` OKF bundle. The bundle
validator fails closed on a non-Markdown file inside a bundle, and Brett's
standing instruction keeps operational state with its owning system rather than
in the knowledge bundle. So this file carries a plain front matter and no
`psc:` identity: it is documentation of a running system, not a bundle card.
Retires when: the queue moves back inside a bundle, which nothing currently
proposes.
-->

# The hub queue

The queue is the planning state of the salmon data ecosystem, in one YAML file
per work item under `items/`. Before it existed, that state lived in prose:
stream status, blocked-by, severity, open or closed, what needs Brett. Section
9.1 of the [Foundry plan](../knowledge/plans/2026-09-04-salmon-science-foundry-concrete-plan.md)
measured what that cost. About a quarter of the bundle's non-plan lines were
planning state, one fact was restated in as many as nine files, and on
2026-09-05 five of those copies were wrong. None of them looked wrong.

The queue exists so that a state fact has one home. Everything downstream of it
reads that home instead of remembering.

The protocol is in `HUB.md` at the repository root, which is
the single policy file: the states, the pickup protocol, and the register that
is the only copy of the authorization boundary. The reasoning behind all of it
is section 9 of the plan linked above. This file explains what the queue is;
it is not the protocol and it does not grant anyone anything.

## Quick commands

From a current hub checkout:

```sh
scripts/hub ready             # eligible candidates, including live claim checks
scripts/hub status B-99       # queue, evidence, completion condition and live claim
scripts/hub claim B-99        # acquire the claim; print member setup hints
```

`status` reports a raw claim action, not a replacement eligibility decision.
A failed live lookup is `unknown` and exits 3. Claim setup commands are printed
only: set `MEMBER_CHECKOUT` and `MEMBER_BASE` for the target repository before
using them. The client creates no worktree or workpad. Existing approval and
claim rules remain in `HUB.md` and the applicable `AGENTS.md`.

Before drafting a new numbered item, `git fetch origin` then
`python3 scripts/hub_ids.py B` (or `Q`/`S`) suggests the next observed ID;
passing `B-427` instead reports its source locations. The optional read-only
helper accepts several queries, such as `python3 scripts/hub_ids.py B Q B-427`,
using one snapshot; exit 1 means at least one explicit ID was seen. The
scan covers queue filenames and numbered question/backlog headings in local
and fetched remote branches, plus registered worktrees including unpublished
files. An incomplete read exits 3 instead of suggesting a number. This is a
snapshot, not a reservation: another clone's unpublished work and subsequent
concurrent writes remain unseen. Recheck before publication. It retires when
the owning system allocates IDs atomically.

## What one item file means

One file is one unit of work somebody could pick up, finish, and be done with.
Its name is its id. Its fields say what the work is, where it happens, what it
is waiting on, and what has to be true for the item to stop existing.
IDs remain separate even when one same-repository pull request groups them.
`HUB.md` § *Coherent batches* governs that grouping; it does not combine queue
files, eligibility, or retirement conditions.

```yaml
id: B-53
kind: defect
title: One line, no trailing period
state: icebox
claimable: true
repo: metasalmon
stream: S1
severity: P2
venue: claude-code
blocked_by: [B-90, S-12]
legacy: '#53'
evidence: .hub/workpads/B-53.md
retires_when: Sentence saying what makes this item stop existing
```

`HUB.md` carries the normative field list; the block above is illustrative, and
if the two ever differ, `HUB.md` is right and this one is the copy that is
wrong. These things about the shape are worth saying here, because each is load
bearing rather than stylistic. *(This read "Five things" until 2026-09-16, when a
sixth was added and the count went stale in the same commit. A number in prose
that counts a list is a copy of that list, and the copy is what rots.)*

- **One scalar per line at column 0, and `blocked_by` in inline flow style
  only.** The extractor that reads these files is a small awk program, so the
  format is chosen to be read exactly rather than approximately. A file that
  needs a full YAML parser to understand has already broken the contract.
- **`retires_when` is required on a defect.** A defect with no stated end
  condition outlives its cause and then sits in the queue looking like work.
  This is the same rule the package applies to every guard, suppression, and
  exclusion: a thing that silences a signal has to say what would retire it.
- **`retires_when` is at most 120 words**, Brett's "about 100" with a margin
  (2026-11-24): it states what has to be true, and the measurements and history
  go to the evidence file (corollary 3 below). `hub_queue.py lint` fails on an
  item over the cap unless `scripts/hub-retires-when-length-baseline.txt` lists
  it, and on a listed item that is back within the cap or gone, so that list
  only shrinks. *Retires when* the list is empty: the file and its exemption
  then go, and the cap stays.
- **`claimable: false` is required when the item needs a decision from Brett or
  a credential he holds.** Section 9.2 counted five of the first class and one
  of the second among 44 open items. Leaving them claimable does not make them
  reachable; it makes an agent claim one, discover it cannot proceed, and hand
  it back, having taught the queue nothing.
- **`retires_when` has to be satisfiable inside the repository `repo` names.** A
  claim is scoped to one member repository, so an item that is `claimable: true`
  while its end condition requires a test or a fix somewhere else is claimable
  and unfinishable at once, and whoever takes it finds that out only after
  claiming. A cross-repository obligation is split into a pair with an id each,
  and each half names the other: `B-111` with `B-179`, `B-115` with `B-145`,
  `B-112` with `B-144`. **A person checks this one, and why no program does is
  worth recording rather than rediscovering.** Both breaches found so far came
  from one Codex review, of metasalmon pull request 134, and generalising it into
  a `hub_queue.py` rule was measured not to work. Matching member repository
  names in `retires_when` flagged 29 of about 80 claimable items, nearly all of
  which legitimately name another repository as evidence or as a mirror pointer.
  Narrowing it to a both-sides requirement phrase with no mirror id named flagged
  four — and passed *both* items the rule was written to catch, because each
  names related ids for unrelated reasons. A guard whose real scope is narrower
  than its claimed scope is the failure `AGENTS.md` calls worse than a missing
  guard, so there is deliberately no rule here. `B-196` carries the measurement.
- **`legacy` preserves the citation the item replaces.** Backlog items keep
  their numbers, so a passage citing `#53` in a commit message, a card, or a
  test comment still resolves after the migration.
- **`evidence` is a path from the root of this repository**, resolved with
  `cd` to the metasalmon checkout and nothing else. The base is fixed below,
  because two other readings of it were in circulation and neither resolves.

### Where an evidence pointer resolves from

**One sentence, and it is the whole rule: an `evidence` value is a path
relative to the root of the repository that holds the queue, which is
`metasalmon`, so `knowledge/backlog.md` is the correct form and `backlog.md`
is not.**

Three bases were possible and two of them are wrong in ways worth naming, so
that nobody re-derives the discarded ones:

- **Relative to the `knowledge/` bundle.** This is what the item files were
  generated with, because the queue was drafted inside the bundle. It stopped
  resolving the moment the queue moved to the repository root on 2026-09-09,
  and it resolves from no directory a reader is ever standing in.
- **Relative to the root of the repository named by the item's `repo` field.**
  This is the reading a careful person reaches for, and it is wrong: every
  current pointer is into metasalmon's `knowledge/` bundle, including on items
  whose `repo` is `smn-data-pkg` or `metasalmonpy`. Making the base follow
  `repo` would send `B-103` looking for `knowledge/backlog.md` inside
  `smn-data-pkg`, where it does not exist.
- **Relative to this repository's root, always.** Chosen. A reader who has
  cloned metasalmon and nothing else can resolve every pointer, which is the
  property the field exists for, and the base does not vary by item.

Evidence that genuinely lives in another repository is written as a full
`https://` URL instead. `knowledge/backlog.md` takes no new entries since
2027-01-01, so a new item names its own workpad, or a pull request or issue by
URL.

`state` moves through `icebox`, `ready`, `claimed`, `needs_brett`, `review`,
`done`. An item may also be `dropped`: closed without the work, and moved back
to `icebox` if a user meets the fault (Brett, 2027-01-01). Only the move into `ready` is special: it is a commit on `main`, made by
Brett or by an agent acting on an authorization he gave in chat, and an agent's
promotion commit has to name that authorization. **Until 2026-09-10 this was a
wall an agent could not climb, because it could not push to `main` at all; it is
now an audit trail.** So the property that an agent cannot invent its own work
is no longer structural, and a promotion citing nothing is a defect rather than
an impossibility. `HUB.md` is the operative copy of that rule and of every other
write an agent may make; this file describes the queue and grants nothing.

## Which venue an item wants

Brett works mainly in Claude Science and in Claude Code, and the two are good
at different things. `venue` records which one an item wants, as one of
`claude-science`, `claude-code`, or `either`. The test is what the work
actually needs, not what it is about:

- **`claude-science`** when the work is reading, evidence synthesis, semantic
  judgement, statistical analysis, or scientific writing: ontology alignment
  and term decisions, evidence briefings, source and citation checking,
  benchmark task authoring and scoring analysis, preprints, and anything whose
  output is an argument rather than a commit.
- **`claude-code`** when the work needs the repository, the R or Python
  toolchain, a local credential, CI, a release, or a git push: package
  defects, parity ports, validators, packaging, workshop builds, and the
  queue's own machinery.
- **`either`** when it is genuinely both, or when the deciding factor is which
  one Brett happens to be in.

Two rules keep this from becoming decoration.

**The venue is advice and never a gate.** Nothing in the client reads it, no
check enforces it, and no claimable test mentions it. An agent in the other
venue that can do the work should do the work. A field that blocks work is a
field that gets faked, and a faked field is worse than an absent one because it
still looks like information.

***Retires when*** it stops changing a decision. If a season passes in which
every new item is `either`, or in which nobody has routed work by reading it,
delete the field from the item files and delete this section rather than
maintaining a column of noise.

`venue` is documented here and not in `config.yaml`, because that file holds
only the values the client reads and the client does not read this one.

## Why a claim is a git ref

A claim is a plain `git push` of an orphan commit to a ref under the claim
prefix, in a separate small locks repository named in
[`config.yaml`](config.yaml). Three reasons, in the order they matter.

**It is atomic with no race window.** An orphan commit can never fast-forward
an existing ref, so a first claim succeeds if and only if nobody holds the
item. Every later record on that item, a heartbeat or a release or a handoff or
a reclaim, is a child of the tip the agent just read, so it succeeds if and
only if nobody appended since. Git's own compare-and-swap does the work, and
there is nothing to get wrong in the client. The alternative that was on the
table, creating a reference through an API and reading an error status as
"already claimed", turns out not to be documented: the reference lists two
plausible statuses and does not say which one means the reference exists.

**It needs no permission that Brett's standing rule protects.** A ref push is
not an issue, a comment, a review, or a pull request, so the claim protocol
itself asks for nothing his rule guards. That is a property of the claim, not a
claim about everything an agent does: since 2026-09-10 an agent may also open
one draft pull request per handed-back item, and may merge, promote, or push a
small mechanical change under conditions `HUB.md` sets out. Read the register
there for what is permitted; nothing in this section widens or narrows it.
Later coherent-batch adoption is governed by `HUB.md` and the member repository's
own `AGENTS.md`; this dated account of the 2026-09-10 grant is unchanged.

**Git is the only write path, so nothing here is invisible to the
private-terms guard by virtue of being an API call.** That much is true and it
is the reason the design is shaped this way: an API write would have been
outside every layer that exists. What is *not* true, and what an earlier
version of this paragraph claimed, is that every write is therefore inspected.
Measured on this machine on 2026-09-09, the layers see this much:

- The Claude Code `PreToolUse` layer matches `Write`, `Edit`, `MultiEdit`, and
  `Bash`, and for `Bash` it scans only write-shaped commands, meaning a
  redirect, a heredoc, `tee`, or an in-place `sed`. It therefore reads every
  edit to an item file, to `config.yaml`, and to this README. It does not read
  a `hub claim` or `hub release` invocation, because a client call is not
  write shaped.
- The global `pre-commit` layer reads the added lines of a working tree
  commit, in every repository and from any agent or editor on this machine,
  not only from Claude Code. It therefore also covers every item file edit.
- **Neither layer reads a claim record.** The client builds one with
  `hash-object`, `mktree`, and `commit-tree` in a bare object cache, so no
  `git commit` runs and `pre-commit` is never invoked. The `pre-push` layer
  does fire on the push out of that cache and inspects nothing: in a bare
  repository `git rev-parse --show-toplevel` is empty and the
  `@{upstream}..HEAD` diff the hook greps is empty, so it passes without
  having read the commit.

The exposure that leaves is one field wide. A claim record carries `id`,
`agent`, `action`, `lease_until`, `attempt`, `branch`, and `reason`. Every one
of those except `reason` is an id, an agent token, an enumerated action, a
timestamp, or a branch name built from an id. `reason` is the only free text an
agent composes, and it is what reaches the locks repository unread.

Either of two changes would make the strong claim true, and the first is
better:

1. **Constrain `reason` to an enumerated set of tokens**, with anything
   discursive going into the workpad on the agent branch, which is an ordinary
   commit and therefore covered. Then no free text reaches the locks
   repository at all and the property holds by construction, which is the same
   argument that removed the API write path.
2. **Have the client check the record body against the same denylist before
   `commit-tree`** and refuse to write on a hit. This works, but it is the
   weaker option, because the local layers fail open when the denylist is
   absent, so it turns a structural property back into a runtime one.

***Retires when*** either change lands and a test pins that a denylisted term
in a release reason is refused. Until then, treat a release, handoff, or
reclaim reason as text that will be published unread, and write it that way.

One consequence of the protocol is worth stating here because it surprises
people: **a handoff does not release the claim.** The agent appends a `handoff`
record and the item stays unclaimable through the merge and its own recorded
retirement, so finished work never looks free before its closure is verified.

## Why there is no GitHub Project

There was one in the first two drafts. Brett removed it on 2026-09-09, and the
smaller design is the better one. The Project would have given a board view,
drag-to-promote, and a link for someone who is not Brett. It would have cost a
token scope reaching every member organization, an unattended credential in
Actions secrets, a sync program, a second representation of the queue that can
drift from the first, and a write path that no guard layer could reach at all.
Removing the Project removed all five.

Reviving it is cheap and additive if the reason ever arrives. The item files
are the source, so a board is a read of this directory plus one sync program,
with no change to the claim protocol, the authorization paragraph, or any item
file. The trigger to revive it is a second person needing to see the board.

## The one rule for anyone editing by hand

**A card that restates queue state is a defect, and the copy in the card is the
one that is wrong.**

Not "may be wrong" and not "should be checked". Wrong. If a sequence card says
a stream is done and the item file says `review`, the item file is the answer
and the card has a bug in it. Fix the card, or better, replace the sentence
with a generated block so that the next divergence fails the build instead of
waiting for a reader to catch it. `generated_blocks` in
[`config.yaml`](config.yaml) lists the blocks that already work this way.

The rule reads harshly on purpose. Every stale copy this design was written to
remove was written by somebody who knew the fact was true when they wrote it.
Correctness at the moment of writing is exactly what a restatement offers and
exactly what it cannot keep, so the only durable defence is to have one home
per fact and to treat any second answer as broken on sight.

### The narrow prose check (B-209)

The discrimination rule comes first. The check recognizes only a paragraph or list item
beginning with a queue id (optionally an unordered/ordered list marker or
Markdown emphasis) and a complete present-tense assertion in one of these forms:

```text
B-53 is ready.
B-53 is currently not claimable.
B-53 is blocked on B-90 and S-12.
B-53 has state: review.
B-53 has claimable: false.
B-53 has blocked_by: [B-90, S-12].
```

ATX/setext headings and thematic breaks start the next paragraph even without
a blank line. This is bounded block syntax, not a general Markdown parser.

The recognized assertion ends at a period/exclamation or the paragraph's end;
a question mark is an interrogative and passes.
Trailing attribution such as “in the 2026-09-01 snapshot” or “, the old card
said” is outside this grammar and passes. This is a conservative syntax rule,
not a claim that a general history detector exists.

State values come from the queue's existing state vocabulary. Inline code and
bold around ids/values do not change the meaning. This rejects a second current
answer even if it agrees with the queue today; the issue is the second owner.
Use a link to the item, or the existing `hub:generated:items` renderer if a current
state display is needed. The existing render-and-check step verifies those
blocks; a hand-edited generated block must still fail freshness checking.

Past tense, conditionals and attribution have different subjects and pass:

- `B-161`'s question entry records that the emission work **moved out** to
  `B-206` and `B-207`, each blocked on `B-161`. This is the dated explanation of
  the split, not a standalone present-tense queue field.
- The same entry says **“This said `B-161`…” until the review**. An attributed
  earlier sentence is evidence about that review and is not a current claim.
- B-207's queue card explains that it **“is blocked on it for that reason”** and
  points to the shared writer path. The item owns its own primary queue fields;
  item YAML is not downstream prose, and this guard does not validate prose
  inside its retirement condition.
- The backlog's B-394 evidence says “On an export of `349a443`, where” and
  wraps to a second line beginning “B-234 is `done`…”. A physical line break
  does not start a new assertion; this dated export description passes.
- `If B-53 is ready, an agent may try to claim it.` is a conditional; `B-53 was
  ready at the recorded observation.` is history. Neither asserts current state.

The check reads `HUB.md`, `AGENTS.md`, `README.md`, `knowledge/`, `NEWS.md` and
`notes/evidence/theme-a/`, outside generated blocks and fenced examples. It does
not interpret arbitrary sentences, paragraph-internal facts, pronouns, historic
attribution, or every possible wording of queue state. Those
remain review subjects. This limited syntax is deliberate: extending it requires
a failing real example and a historical/conditional control before CI changes.
The exclusion of generated blocks relies on their existing freshness check;
fenced examples describe syntax rather than current planning state.

Retires when downstream prose no longer owns queue facts, or a successor
structured renderer makes this syntax guard unnecessary. No per-file allowlist
or approval step is introduced.

### Ten corollaries, each paid for once

`#137` took **29 review rounds** over one afternoon — 27 that returned
findings and 2 that came back clean — producing **45 findings**, every one
of which was upheld. They are not 45 separate lessons: they are ten, most found
more than once, because fixing an instance is not fixing the class — and the
tenth was found in the diff that added the first nine. Each one
below names what produced it, so a reader can check the claim rather than take
it. (Counts measured from the pull request's own review API, not from the commit
log, which undercounts: one commit often answered two findings.)

1. **A card names only ids that exist on the default branch.** An id filed on an
   unmerged branch reads as a dangling reference to everyone but its author, and
   the queue offers no way to tell "not filed yet" from "typo".

2. **An item's `retires_when` must be satisfiable in the repository the item
   declares.** B-161 asked for both implementations to emit a spelling while
   declaring `repo: metasalmon`, which made it claimable and unfinishable at
   once. The prescription is already above: split into a pair with an id each,
   each naming the other.

3. **An evidence pointer must not become a second definition, and which side
   defines is fixed rather than a matter of taste.** The card defines its
   **condition** — what has to be true for the item to retire — because that is
   what an agent about to claim it reads, and nothing else is the authority for
   it. The evidence file holds the **measurements**: what was observed, where,
   on what version, and the history. Neither restates the other. A card that
   says "see the backlog entry" and then summarises the measurements has two
   answers again, and the summary is the one that rots. The one thing a card may
   take from its evidence is a conclusion that changes its condition, stated as
   a conclusion and without the numbers behind it.

4. **`blocked_by` guards order, never direction.** It says B cannot start
   before A; it cannot say B is only wanted if A came out one way. A dependency
   that is conditional on the blocker's *outcome* has to be written into the
   item that will know the answer — the ruling — because a queue cannot act on
   a conditional written in prose.

5. **A list of consequences is always one short; where you can, state the
   invariant.** Three successive rounds each found a consequence nobody had
   enumerated, and each fix was another list. The fourth attempt said what has
   to be *true* when the ruling is complete, which covers the cases nobody
   thought of.

6. **A card must not assert an expectation a sibling card has already
   measured.** B-207 predicted a renderer's behaviour that B-145 had measured
   and refuted, in a card filed after it.

7. **An empty result is a claim about the instrument, not about the target.**
   Six copies of one stale sentence, and the sweep for the last of them printed
   a header for the authoritative card with nothing under it, first in its
   output, because it had discarded the id line before searching. Establish an
   instrument's reach with a positive control before reading its silence as an
   answer. Where the target is the authority other copies defer to, only
   reading it clears it.

8. **A post-hoc explanation of a miss is itself a measurement.** The account of
   why that sweep missed was written from memory rather than from the command,
   and was wrong in the direction that would have sent the next sweep down the
   same path. Read the instrument before explaining it.

9. **A measurement's environment is part of the measurement.** A version copied
   by pattern-match rather than read — `pandas 3.5` for a result measured on
   `3.0.5`, the keyword-free fragment dropped by the regex that copied it —
   reached five places, four of them cards, before a review caught it.

10. **The change that introduces a rule is the one least likely to be checked
    against it.** Measured on the pull request that added this section: two of
    the nine above were broken by that diff itself. It copied `severity` and
    `repo` into backlog prose two paragraphs after restating that a card must
    not restate queue state, and it gave `B-208` an evidence pointer and then
    defined the evidence in the card as well — corollary 3, in the commit that
    wrote corollary 3. Neither was caught by the author. Writing a rule down
    creates a feeling of having complied with it, so the diff that adds one
    gets read for whether the rule is *well put* rather than for whether the
    diff *obeys* it. Read a rule-adding diff against its own rule, last, as a
    separate pass.

Rules 1, 3, 6 and 9 are all the top rule wearing different clothes: one home
per fact. Rules 7 and 8 are the one class the top rule does not cover, because
they are about the *search* for stale copies rather than about the copies. Rule
10 is about the author, and it is the only one here found by someone else in
the act of adding the other nine.

Two facts are deliberately **not** queue state, and neither gets an item file.
The member list lives in `members:` in [`config.yaml`](config.yaml), its single
source since 2026-11-24: the
[domain card](../knowledge/domains/salmon-data-ecosystem.md) renders the count
and the list from it as generated blocks and keeps the ruled membership test
and a role table that lint compares with the list. Until that day the card's
table governed and the configuration was the copy. Release versions and the
parity window live in the [roadmap](../knowledge/roadmap.md) release index.
