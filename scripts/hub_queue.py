#!/usr/bin/env python3
"""Validate the hub queue and regenerate the prose blocks that restate it.

WHY THIS EXISTS
---------------
Section 9.1 of `knowledge/plans/2026-09-04-salmon-science-foundry-concrete-plan.md`
measured the failure this program is the answer to. On 2026-09-05 the bundle
restated metasalmon's current version in 10 files across 25+ mentions, and 5 of
them were wrong; S10's "done" status lived in 4 files and 2 were wrong; the
mirror window was in 5 files and 1 was wrong. Roughly a quarter of the bundle's
8,901 non-plan lines was planning state, and that quarter took 134 commits since
2026-07-01 to keep almost-current.

The design's answer is that planning state lives in exactly one place -- one
YAML file per work item under `queue/items/` -- and every prose
restatement of a state fact becomes a generated block. `check` is the only
mechanism in the whole design that actually stops the measured drift: without a
build that fails, a stale copy waits for a reader to notice, which is precisely
what produced the five wrong version lines.

WHAT THIS PROGRAM DOES NOT DO, stated plainly, because a guard whose claimed
scope exceeds its real scope is worse than no guard:

  * It never reads or writes a git ref. Claiming is a `git push` of an orphan
    commit (section 9.4) and belongs to the `hub` client, not here.
  * It never makes a network call of any kind, and never touches the GitHub API.
  * It cannot tell whether an item's *content* is true. It checks that the queue
    is well formed, internally consistent, and that the prose agrees with it.
    An item can be perfectly valid and describe work that finished last week.
  * Its hand-written prose check recognizes only complete paragraph/list-start
    assertions of a known item's state, claimable flag or blocked_by set, in
    the grammar declared in queue/README.md. It is not a general language or
    history detector. Generated markers still have a separate freshness check.

RETIRES WHEN
------------
This program retires when planning state stops living in files under
`queue/` -- for instance if the queue moves into a database or a
service. Rewriting the queue's storage retires it; changing the schema does not.
The retirement-debt ratchet (below) has its own, narrower retirement condition.

THE SCHEMA, fixed so every builder agrees
-----------------------------------------
One YAML document per file, one scalar per line at column 0, `blocked_by` in
inline flow style only. That is a deliberate restriction rather than an
accident: it makes a small exact parser possible, so this program reads what is
on the page instead of approximating YAML. A file that needs a nested structure
is a file that has outgrown the queue.

    id: B-53                      # B-<n> backlog, S-<n> stream, Q-<n> question
    kind: defect                  # defect | stream | question
    title: One line, no trailing period
    state: icebox                 # icebox | ready | claimed | needs_brett | review | done | dropped
    claimable: true               # false for question items and for anything needing a credential
    repo: metasalmon              # repository where the work happens
    stream: S1                    # owning stream, or omit
    severity: P2                  # defects only: P0 P1 P2 P3 P4
    blocked_by: [B-90, S-12]      # inline flow only; [] when none
    legacy: '#53'                 # the bare citation this item preserves
    evidence: knowledge/backlog.md # path from the REPOSITORY ROOT (must exist), or an https:// URL
    retires_when: Sentence saying what makes this item stop existing
    venue: claude-code            # claude-science | claude-code | either, or omit

Trailing comments are stripped from *unquoted* values at the first ` #`. A value
that contains `#` must therefore be quoted, which is why `legacy` is written
`'#53'`. An unquoted value beginning with `#` is rejected rather than silently
read as an empty string.

**And so is one whose ` #` tail is not a comment**, which is the only part of
this paragraph the reader has to act on. A comment is `#` followed by a space,
as in `severity: P2  # defects only`; `#` welded to anything else is a citation
or a fragment, and cutting the value there would throw away text the author
meant to keep. `title: Backlog #32's fix has no guard` used to parse as the
single word `Backlog` with `lint` printing `OK`; it is now refused under
`truncated-value`, naming what was cut and what survived. See
`comment_loss_problem` for the evidence, the scope, and the case it still misses.

Inside a quoted value, YAML's own escapes are honoured:
`''` for an apostrophe in a single-quoted scalar, a backslash escape in a
double-quoted one. A `retires_when` sentence reaches for a possessive apostrophe
almost immediately, so this is the common case rather than the exotic one.

GENERATED BLOCKS
----------------
A block is delimited by `<!-- hub:generated:<name> -->` and
`<!-- /hub:generated:<name> -->`. Bytes outside those markers are never
touched. The names are:

  * `ready-queue`       what an agent may pick up now
  * `stream-status`     every stream and its state
  * `open-defects`      defects not yet done
  * `needs-brett`       what is waiting on a decision or a credential
  * `queue-summary`     counts by state and by kind
  * `retirement-debt`   the ratchet number and what it means
  * `member-count`      how many repositories the hub coordinates
  * `member-list`       each member repository with its organization and forge
  * `items:<params>`    a filtered view, params as `key=value` separated by `,`

The first four are aliases for an `items:` query rather than separate
generators, so a reader can see exactly which items a named block stands for.

One block in the same syntax is not rendered here: `sdp-pins`, which states the
SDP spec tag each package pins, is rendered and checked by
`scripts/hub_sdp_pins.py` because one of its sources is in a metasalmonpy
checkout. `render` leaves it byte for byte and `check` names it rather than
comparing it; see `EXTERNAL_BLOCKS`.

`member-count` and `member-list` are the two blocks whose source is not an item
file: both read the `members:` list in `queue/config.yaml`, which is the single
source of the member count and the member list (Brett, 2026-11-24, after
admitting one member took three review rounds because the count and the list
were written by hand in about ten places). Membership is a ruling, not a piece
of work, so it has no item file; it has one list instead, and every prose copy
of it is generated from that list. `lint` also fails on the shapes a
hand-written member count has taken in the bundle; see
`validate_member_count_in_prose` for those shapes and for what it does not see.

`items:` params are field filters (`state=ready`, `kind=defect`,
`state=ready|claimed` for alternatives, `stream=S1`, `severity=P0|P1`) plus four
reserved keys: `format` (`list`, `table`, `ids`; default `list`), `sort` (a
field name; default id order), `fields` (pipe-separated column names for
`format=table`), and `empty` (the sentence used when nothing matches).

Ordering is by id -- prefix then integer -- and every other sort is a plain
codepoint sort, never a locale-dependent one, so the rendered bytes are the same
on every machine.

CROSS-CHECKS BEYOND THE ITEMS
-----------------------------
(This heading counted them until B-202 added one; the count went rather than
being raised, because a number that counts a list is a copy of the list.)

`lint` and `check` compare the `members:` list in `queue/config.yaml` against
the role table in `knowledge/domains/salmon-data-ecosystem.md`. The
configuration is the source; the table carries what each member is for, which
the configuration does not, and the comparison keeps it naming exactly the
configured members, no more and no fewer.

`lint` and `check` also compare each member's `solo:` flag against the
participation table in `HUB.md`. `solo` is the one fact the standing write
authorization turns on, so it is cross-checked too, in the other direction from
the member list: for `solo`, `HUB.md` governs, the configuration is the
machine-readable copy, and a disagreement fails.

A key stated twice inside one member entry, with or without a value the second
time, fails before that comparison runs,
because the `hub` client's own reader of the same block keeps the last
occurrence, and a linter that quietly kept a different one would approve a file
the client does not run. Neither value is read; see `validate_member_fields`.

`check` also reads `generated_blocks:` from the same configuration and fails
when a declared block has no marker pair in its target file. That one is here
because of a defect measured on 2026-09-09: `check` walked the prose, skipped
every file with no marker, found nothing to compare, and printed "OK: every
generated block matches the hub queue" with zero markers in the repository.
A configured block that is missing is an error, never a skip.

`lint` also reads the two passages that record what metasalmon owes its mirror,
the port section of `knowledge/parity-deviations.md` and the mirror's section of
the release index in `knowledge/roadmap.md`, and fails when a port item is done
while a passage naming it has no landed record, or when a passage records a
landing for an item that is not done (hub item B-202). See
`validate_port_records` for what counts as a port, a passage and a record, and
for what it does not check.

`lint` caps an item's `retires_when` at `RETIRES_WHEN_WORD_CAP` words, with the
items already over it on 2026-11-24 listed in
`scripts/hub-retires-when-length-baseline.txt` so that the list can only
shrink. See `validate_retires_when_length`.

`lint` fails on a present-tense claim, outside the `sdp-pins` block, about which
SDP spec tag a package pins or vendors (`validate_sdp_pin_in_prose`), and on
any new "development version after <version>" (`validate_dev_version_after`,
with today's occurrences counted per file in
`scripts/hub-dev-version-after-baseline.txt`). Both are instances of one
`AGENTS.md` rule (Brett, 2026-12-12): a present-tense fact about the current
state of something else has one home.
"""

from __future__ import annotations

import argparse
import bisect
import os
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

# --------------------------------------------------------------------------
# Schema constants
# --------------------------------------------------------------------------

KNOWN_KEYS = (
    "id",
    "kind",
    "title",
    "state",
    "claimable",
    "repo",
    "stream",
    "severity",
    "blocked_by",
    "legacy",
    "evidence",
    "retires_when",
    "venue",
)

REQUIRED_KEYS = ("id", "kind", "title", "state", "claimable", "repo", "blocked_by", "evidence")

KINDS = ("defect", "stream", "question")
STATES = ("icebox", "ready", "claimed", "needs_brett", "review", "done", "dropped")
SEVERITIES = ("P0", "P1", "P2", "P3", "P4")

# Which of Brett's two working surfaces an item wants. Optional, and advice
# rather than a gate: nothing in the `hub` client reads it and no check refuses
# work because of it, because a field that blocks work is a field that gets
# faked. What this program does is keep the vocabulary from drifting, so a
# rendered block can be filtered on it and mean something.
#
# RETIRES WHEN: the field stops changing a decision. If a season passes in which
# every item is `either`, delete `venue` from `KNOWN_KEYS`, from the item files
# and from `queue/README.md` rather than maintaining a field nobody routes on.
VENUES = ("claude-science", "claude-code", "either")

# id prefix -> the one kind it may carry.
PREFIX_KIND = {"B": "defect", "S": "stream", "Q": "question"}
PREFIX_ORDER = {"B": 0, "S": 1, "Q": 2}

ID_RE = re.compile(r"^([BSQ])-(\d+)$")
KEY_LINE_RE = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*):(.*)$")
FLOW_RE = re.compile(r"^\[(.*)\]$")

# An absolute filesystem path anywhere under `knowledge/` is a bundle-rule
# violation. Matches `~/...`, a Windows drive path, and a token that begins at a
# word boundary with `/` followed by a path segment. `refs/heads/claim` and
# `P0/P1` do not match because neither begins with a slash.
ABS_PATH_RE = re.compile(
    r"(?:^|[\s(\[\"'`])(?P<hit>~/\S*|[A-Za-z]:[\\/]\S*|/[A-Za-z0-9_.\-]+(?:/\S*)?)"
)

# The retirement-debt ratchet: the number of `kind: defect` items allowed to
# carry no `retires_when`. It exists because the backlog being migrated carried
# 34 retirement conditions across 119 items on 2026-09-05, and a day-one hard
# failure would have blocked the migration the check protects.
#
# The number itself is deliberately NOT in this file. It lives in one text file
# that this program reads, so tightening the ratchet is a one-line commit a
# reviewer can read at a glance rather than a code change. A baseline compiled
# in here is a baseline nobody lowers, and the version of this program that
# carried 85 while the real debt was 0 had 85 slack: 85 new defects could have
# arrived with no `retires_when` and lint would still have printed OK.
#
# There is no fallback number. A missing or unparseable baseline file is an
# error, because falling back to a constant would restore exactly that slack.
#
# RETIRES WHEN: the recorded baseline has been 0 long enough that the migration
# is plainly finished, at which point `retires_when` moves into `REQUIRED_KEYS`
# for `kind: defect` and this ratchet, the `--retirement-debt-baseline` flag,
# the `retirement-debt` block and the baseline file are all deleted together.
RETIREMENT_DEBT_BASELINE_FILE = "scripts/hub-retirement-debt-baseline.txt"

# The length cap on `retires_when` (Brett, 2026-11-24: new ones "about 100
# words"; 120 is that with a margin). Measured the same day over 342 items, the
# median was about 140 words, the 90th percentile 360 and the longest 1,658, and
# 200 items were over 120. A condition that long has absorbed its own evidence,
# which `queue/README.md` corollary 3 says belongs in the evidence file. Words
# are whitespace-separated tokens of the parsed value, so a reader can check a
# count with `wc -w`.
#
# The items over the cap that day are listed by id in the baseline file, one per
# line, so that existing items do not fail. Lint fails on an item over the cap that the file does not
# list, on a listed item that is back within the cap, and on a listed id that
# names no item, so the list can only shrink.
#
# RETIRES WHEN: the cap's baseline file is empty, at which point the file and
# its exemption are deleted and the cap stays as a plain rule. The cap itself
# goes only if `retires_when` stops being free text.
RETIRES_WHEN_WORD_CAP = 120
RETIRES_WHEN_BASELINE_FILE = "scripts/hub-retires-when-length-baseline.txt"

DEFAULT_QUEUE_DIR = "queue/items"

# Where `render` and `check` look for generated blocks. Kept as an explicit list
# rather than a whole-repo walk so the set of files under the freshness check is
# something a reader can enumerate.
DEFAULT_PROSE_ROOTS = (
    "HUB.md", "AGENTS.md", "README.md", "knowledge", "NEWS.md", "notes/evidence/theme-a"
)

# Directories never scanned for markers: `docs/` is pkgdown output, and the
# queue itself is the source rather than a restatement of it.
PROSE_SKIP_DIRS = {".git", "docs", "renv", "node_modules", "queue"}

BLOCK_RE = re.compile(
    r"(?P<open><!--[ \t]*hub:generated:(?P<name>[^\s>]+?)[ \t]*-->)"
    r"(?P<body>.*?)"
    r"(?P<close><!--[ \t]*/hub:generated:(?P=name)[ \t]*-->)",
    re.DOTALL,
)
OPEN_MARKER_RE = re.compile(r"<!--[ \t]*hub:generated:([^\s>]+?)[ \t]*-->")
CLOSE_MARKER_RE = re.compile(r"<!--[ \t]*/hub:generated:([^\s>]+?)[ \t]*-->")

RENDER_COMMAND = "python3 scripts/hub_queue.py render"
DO_NOT_EDIT = (
    "<!-- Generated from the hub queue. Edit the queue file, not this block; "
    "regenerate with `" + RENDER_COMMAND + "`. -->"
)


# --------------------------------------------------------------------------
# Parsing
# --------------------------------------------------------------------------


@dataclass
class Item:
    """One parsed queue file. `raw` keeps the strings exactly as written."""

    path: str
    raw: dict = field(default_factory=dict)
    lines: dict = field(default_factory=dict)

    @property
    def id(self) -> str:
        return self.raw.get("id", "")

    @property
    def kind(self) -> str:
        return self.raw.get("kind", "")

    @property
    def state(self) -> str:
        return self.raw.get("state", "")

    def get(self, key, default=""):
        value = self.raw.get(key, default)
        return default if value is None else value

    def sort_key(self):
        match = ID_RE.match(self.id)
        if match:
            return (PREFIX_ORDER.get(match.group(1), 9), int(match.group(2)), self.id)
        return (9, 0, self.id)


@dataclass
class Problem:
    path: str
    line: int
    rule: str
    message: str

    def render(self) -> str:
        where = self.path if self.line == 0 else f"{self.path}:{self.line}"
        return f"{where}: [{self.rule}] {self.message}"


class BlockError(Exception):
    """A condition that stops the program rather than adding to a report.

    Raised for a block name that cannot be rendered, a marker pair that does not
    nest, and a retirement-debt baseline that cannot be read. `main` turns it
    into exit status 2 with the message on the first line.
    """


def split_comment(value: str) -> tuple[str, str | None]:
    """Split an unquoted scalar at the first ` #` into (kept, removed).

    `removed` is None when nothing was cut, and otherwise the text from the `#`
    onward, so a caller can ask what the parser is about to throw away. This is
    the one place the parser is lossy, and `comment_loss_problem` below is what
    stops the loss being silent.
    """
    idx = value.find(" #")
    if idx < 0:
        return value.strip(), None
    return value[:idx].strip(), value[idx + 1 :]


def strip_comment(value: str) -> str:
    """Strip a trailing ` #` comment from an unquoted scalar.

    Quoted scalars are returned untouched so `legacy: '#53'` survives, and an
    unquoted value beginning with `#` is rejected upstream rather than silently
    becoming empty.
    """
    return split_comment(value)[0]


def looks_like_a_comment(removed: str) -> bool:
    """Is `removed` (the ` #` tail `split_comment` cut) really a comment?

    One discriminator, and it is the character straight after the hash: a person
    writing a comment types `# ` and a person writing a citation types `#125`.
    So `#` followed by whitespace, or a bare `#` at end of line, is a comment,
    and `#` welded to anything else is content that belongs inside quotes.

    This is not a new judgement. `parse_scalar` already refuses an unquoted
    value that *begins* `#`, telling the author to write `legacy: '#53'`; this
    is the same rule with the position restriction removed, which is why the two
    messages point at the same remedy.
    """
    body = removed[1:]  # `removed` always starts at the `#` split_comment found
    return body == "" or body[0].isspace()


def comment_loss_problem(kept: str, removed: str) -> str | None:
    """Why this ` #` cut is a truncation rather than a comment, or None.

    WHY THIS RULE EXISTS. Cutting an unquoted value at the first ` #` is correct
    YAML and the schema block above documents it. The defect was never the rule:
    it was that breaking the rule was **silent and every check still said OK**.
    `B-173`, found 2026-09-15 by tripping over it. An item filed with

        title: Backlog #32's fix has no guard, and two vignettes carry the shape

    was read as the single word `Backlog`, `list` rendered that, `render` wrote
    it into prose, and `lint` printed `OK` — because a truncated title is still a
    perfectly valid title and nothing compared it against the bytes on disk. Two
    items had been live on `main` in that state for weeks (`B-124`, `B-125`,
    titles ending "Port the validator checks of" and "Port the categorical
    inference of", because they cite `#49` and `#95`). The file on disk and the
    fact the client reads had quietly become two different things, which is the
    failure this whole program exists to remove, occurring inside it.

    The exposure is one-directional, which is why this is worth a rule rather
    than a convention: a citation of the form `#N` is the single most likely
    thing to appear in `title` and `retires_when`, because every item migrated
    from `knowledge/backlog.md` carries one. The one construction the stripper
    eats is the one those fields are full of.

    WHAT IT CHECKS: every key, not only the two the item named. Restricting it to
    `title` and `retires_when` would leave a rule whose scope a reader has to
    take on trust, and it costs nothing: swept 2026-09-16, all 131 item files
    carry zero unquoted values containing a hash of any kind, and zero trailing
    comments.

    WHAT IT DOES NOT CATCH, said plainly, because a guard whose claimed scope
    exceeds its real scope is worse than no guard. A tail that is shaped like a
    comment but was meant as content still disappears silently:

        title: Fix the renderer # 32 of these were wrong

    `looks_like_a_comment` says yes — hash, then a space — and the title becomes
    "Fix the renderer". Closing that hole means refusing *every* ` #` cut in an
    unquoted value, which deletes the trailing-comment form the schema documents
    and `test_trailing_comment_is_stripped_from_unquoted_values` pins. Removing a
    documented capability and its test is a decision for Brett under `HUB.md`
    § "Which pull requests need Brett", not one to take inside a defect fix, and
    the measured exposure is `#N` with no space rather than this. Recorded so the
    choice is visible rather than discovered later as a gap.

    RETIRES WHEN: `split_comment` stops being able to lose anything — either
    because the schema requires `title` and `retires_when` to be quoted outright,
    or because the reader stops honouring a trailing comment on an unquoted value
    at all. Either change means no value can be truncated, at which point this
    rule and `looks_like_a_comment` are deleted rather than kept as a check that
    can no longer fire.
    """
    if looks_like_a_comment(removed):
        return None
    return (
        f"{removed!r} was cut from this value as a trailing comment, leaving "
        f"{kept!r}. A ` #` ends an unquoted value, so a citation such as `#125` "
        "truncates it silently. Quote the whole value to keep the hash "
        "(single quotes, doubling an apostrophe: 'Backlog #32''s fix'), or write "
        "a real trailing comment as `#` followed by a space"
    )


def parse_scalar(raw: str):
    """Return (value, error, rule) for the text to the right of a `key:`.

    `value` is a str, a bool, a list of str for flow style, or None on error.
    `rule` names the lint rule an error is reported under, so a caller does not
    have to match on the message text; it is `""` when there is no error.
    """
    text = raw.strip()
    if text == "":
        return None, "empty value", "value"
    if text.startswith("#"):
        return None, "value begins with '#'; quote it (for example legacy: '#53')", "value"

    if text[0] in "'\"":
        quote = text[0]
        # YAML escapes a quote inside a single-quoted scalar by doubling it, and
        # inside a double-quoted scalar with a backslash. Both appear in real
        # queue files the moment a `retires_when` sentence contains a possessive
        # apostrophe, so both are read here. Missing this looked like five
        # "trailing text after quoted value" errors on otherwise correct items.
        chars = []
        index = 1
        end = -1
        while index < len(text):
            char = text[index]
            if char == quote:
                if quote == "'" and text[index : index + 2] == "''":
                    chars.append("'")
                    index += 2
                    continue
                end = index
                break
            if char == "\\" and quote == '"' and index + 1 < len(text):
                chars.append(text[index + 1])
                index += 2
                continue
            chars.append(char)
            index += 1
        if end < 0:
            return None, "unterminated quoted value", "value"
        rest = text[end + 1 :].strip()
        if rest and not rest.startswith("#"):
            return None, f"trailing text after quoted value: {rest!r}", "value"
        return "".join(chars), None, ""

    # Everything below this line reads the value through `split_comment`, so the
    # truncation check belongs here, once, rather than beside each branch. Put it
    # on the plain-scalar branch alone and `blocked_by: [B-90] #124 next` still
    # loses its tail on the flow branch, which never reaches that check.
    stripped, removed = split_comment(text)
    if removed is not None:
        loss = comment_loss_problem(stripped, removed)
        if loss:
            return None, loss, "truncated-value"

    flow = FLOW_RE.match(stripped)
    if flow:
        inner = flow.group(1).strip()
        if inner == "":
            return [], None, ""
        parts = [part.strip() for part in inner.split(",")]
        if any(part == "" for part in parts):
            return None, "empty entry in inline list", "value"
        return parts, None, ""

    if text.lstrip().startswith("-"):
        return None, "block-style list; use inline flow style, for example [B-90, S-12]", "value"

    if stripped == "":
        return None, "value is only a comment", "value"
    if stripped in ("true", "false"):
        return stripped == "true", None, ""
    if stripped in ("True", "False", "yes", "no", "on", "off"):
        return None, f"use lowercase true/false, not {stripped!r}", "value"
    return stripped, None, ""


def parse_item_file(path: Path, display: str) -> tuple[Item, list[Problem]]:
    """Parse one queue file with the fixed one-scalar-per-line reader."""
    item = Item(path=display)
    problems: list[Problem] = []
    try:
        text = path.read_text(encoding="utf-8")
    except UnicodeDecodeError:
        problems.append(Problem(display, 0, "encoding", "file is not valid UTF-8"))
        return item, problems

    source_lines = text.splitlines()
    index = 0
    while index < len(source_lines):
        line = source_lines[index]
        number = index + 1
        index += 1
        if "\t" in line:
            problems.append(Problem(display, number, "tab", "tab character; the schema is spaces only"))
            continue
        if line.strip() == "":
            continue
        if line.strip() in ("---", "..."):
            continue
        if line.lstrip().startswith("#"):
            continue
        if line[0] in " \t":
            problems.append(
                Problem(
                    display,
                    number,
                    "indent",
                    "indented line; the schema is one scalar per line at column 0",
                )
            )
            continue
        match = KEY_LINE_RE.match(line)
        if not match:
            problems.append(Problem(display, number, "syntax", f"not a `key: value` line: {line!r}"))
            continue
        key, rest = match.group(1), match.group(2)
        if key in item.raw:
            problems.append(Problem(display, number, "duplicate-key", f"key {key!r} appears twice"))
            continue
        value, error, rule = parse_scalar(rest)
        if error == "empty value":
            # A bare `key:` followed by indented `- item` lines is YAML block
            # style. The schema is inline flow only, so say that rather than
            # reporting an empty value and then an indent error for each entry:
            # the reader needs the one sentence that tells them what to write.
            consumed = 0
            while index + consumed < len(source_lines):
                nxt = source_lines[index + consumed]
                if nxt.strip() == "":
                    break
                if not (nxt[:1] in " \t" and nxt.lstrip().startswith("-")):
                    break
                consumed += 1
            if consumed:
                index += consumed
                error = "block-style list; use inline flow style, for example [B-90, S-12]"
        if error:
            problems.append(Problem(display, number, rule or "value", f"{key}: {error}"))
            continue
        item.raw[key] = value
        item.lines[key] = number

    return item, problems


# --------------------------------------------------------------------------
# Loading and validation
# --------------------------------------------------------------------------


def find_item_files(queue_dir: Path) -> list[Path]:
    if not queue_dir.is_dir():
        return []
    files = [p for p in queue_dir.iterdir() if p.is_file() and p.suffix in (".yaml", ".yml")]
    return sorted(files, key=lambda p: p.name)


def load_queue(root: Path, queue_dir: Path) -> tuple[list[Item], list[Problem]]:
    items: list[Item] = []
    problems: list[Problem] = []
    for path in find_item_files(queue_dir):
        display = relative(path, root)
        item, file_problems = parse_item_file(path, display)
        problems.extend(file_problems)
        items.append(item)
    items.sort(key=lambda i: i.sort_key())
    return items, problems


def relative(path: Path, root: Path) -> str:
    try:
        return str(path.resolve().relative_to(root.resolve()))
    except ValueError:
        return str(path)


# A parsed value that still carries a doubled apostrophe. `parse_scalar` decodes
# a single-quoted scalar's `''` to one `'`, so a doubled apostrophe in the
# PARSED value means the writer escaped text that was already going to be
# escaped for it, and the reader then sees `item''s`. It is invisible in the
# file, because `item''''s` in a single-quoted scalar looks like ordinary
# escaping, and invisible in a diff for the same reason; it shows up only when
# something reads the value back, which nothing did until a review on pull
# request 141 read four cards and found it in all four.
#
# Two of those four (B-192, B-193) predated that pull request and had been on
# `main` for days, which is why this is a check and not four edits. The cause is
# a writer that hand-doubles apostrophes and then hands the string to a YAML
# dumper that doubles them again; the correct input to a dumper carries one.
#
# Retires when: no producer writes an item file through a YAML dumper, or the
# queue gains one canonical item writer that every producer goes through and
# that writer is itself tested for this. Until one of those, this check is the
# only thing between a doubled apostrophe and a reader.
#
# TWO RULES, AND THE SECOND IS AN AUTHOR'S ESCAPE HATCH BY DESIGN. Four earlier
# versions of this check were rejected by review, each one a shape that looked
# right read forwards, and the last two were rejected for the same reason: a card
# may legitimately hold two adjacent apostrophes, and a guard nobody can write
# around gets deleted rather than narrowed.
#
# (1) THE SIGNAL IS A POSSESSIVE, not the character pair. Every doubling the
#     escaping defect actually produced was one -- item''s, readr''s, `readr`''s,
#     producers'', BRETT''S, AGENTS.md''s -- so:
#
#         '' followed by s or S and then a non-word character     (singular)
#         '' followed by a non-word character, preceded by a word (plural)
#
# (2) A DOUBLING INSIDE A BACKTICKED OR DOUBLE-QUOTED SPAN IS EXEMPT, because
#     quoting it is the author saying "this is a literal". That is what makes the
#     rule writeable around: O''Brien and James''s boat are both real SQL escapes
#     and neither is distinguishable from the defect BY SHAPE, so the author needs
#     a way to declare intent, and the way is the one they would reach for anyway.
#     `readr`''s still fires -- the doubling is OUTSIDE the span, which is
#     precisely the difference between quoting the noun and quoting the literal.
#
# Measured 2026-09-16 against all 15 doublings this pull request fixed and 10
# legitimate forms: 15 fire, 0 false positives.
#
# TWO FALSE NEGATIVES REMAIN AND ARE NAMED SO THEY ARE NOT DISCOVERED: a doubled
# contraction (won''t) and a plural possessive on a formatted noun
# (`implementation`'', where the doubling follows a backtick rather than a word
# character). Neither is a singular possessive and neither can be told from
# O''Brien by shape. Both are pinned as rows, so a later change that makes either
# fire fails the suite and this comment gets revisited rather than quietly
# becoming wrong. I removed the second from that list while writing this
# paragraph, on the assumption the new span rule had caught it; it had not, and
# the check that they are still missed is what said so.
#
# Retires when: no producer writes an item file through a YAML dumper, or the
# queue gains one canonical item writer that every producer goes through and that
# writer is itself tested for this. Until one of those, this check is the only
# thing between a doubled apostrophe and a reader.
DOUBLED_APOSTROPHE = "''"
POSSESSIVE_DOUBLING_RE = re.compile(
    DOUBLED_APOSTROPHE + r"[sS](?!\w)|(?<=\w)" + DOUBLED_APOSTROPHE + r"(?!\w)"
)
MARKED_LITERAL_RE = re.compile(r"`[^`]*`|\"[^\"]*\"")


def accidental_doubling(text: str) -> bool:
    """Does `text` hold a doubled apostrophe that reads as a twice-escaped possessive?

    A doubling inside a backticked or double-quoted span is the author marking a
    literal and is not reported; see the two rules above.
    """
    marked = [(m.start(), m.end()) for m in MARKED_LITERAL_RE.finditer(text)]
    for hit in POSSESSIVE_DOUBLING_RE.finditer(text):
        if not any(start <= hit.start() and hit.end() <= end for start, end in marked):
            return True
    return False


def check_doubled_apostrophes(item: Item) -> list[Problem]:
    problems = []
    for key in sorted(item.raw):
        value = item.raw[key]
        values = value if isinstance(value, list) else [value]
        for element in values:
            if not isinstance(element, str):
                continue
            if accidental_doubling(element):
                problems.append(
                    Problem(
                        item.path,
                        item.lines.get(key, 0),
                        "doubled-apostrophe",
                        f"{key} reads back as a twice-escaped possessive, so a value "
                        "was escaped before being handed to a YAML dumper that escapes "
                        "it again. A value given to a dumper carries ONE apostrophe. "
                        "Two adjacent apostrophes that are not a possessive are fine: "
                        "an escape written in backticks, an SQL empty string, an "
                        "embedded quote such as O" + DOUBLED_APOSTROPHE + "Brien",
                    )
                )
    return problems


def check_absolute_paths(item: Item) -> list[Problem]:
    problems = []
    for key in sorted(item.raw):
        value = item.raw[key]
        values = value if isinstance(value, list) else [value]
        for element in values:
            if not isinstance(element, str):
                continue
            hit = ABS_PATH_RE.search(" " + element)
            if hit:
                problems.append(
                    Problem(
                        item.path,
                        item.lines.get(key, 0),
                        "absolute-path",
                        f"{key} contains an absolute filesystem path {hit.group('hit')!r}; "
                        "knowledge/ is repo-relative only",
                    )
                )
    return problems


# An `evidence` value that names a URL rather than a path. Only the shape is
# checked and nothing is fetched: this program makes no network call, and a
# lint that needs the network fails offline for reasons that have nothing to do
# with the queue. `EVIDENCE_SCHEME_RE` recognises any `scheme://` so that a
# `http://` or `file://` pointer is refused by name rather than resolved as the
# local path `<root>/http:/...` and reported as missing, which is what happened
# to the documented `https://` form until 2026-09-10.
EVIDENCE_SCHEME_RE = re.compile(r"^([A-Za-z][A-Za-z0-9+.\-]*)://")
EVIDENCE_WHITESPACE_RE = re.compile(r"\s")


def evidence_url_problem(value: str) -> str | None:
    """Why `value` is not an acceptable evidence URL, or None when it is one.

    Called only for a value `EVIDENCE_SCHEME_RE` matched. Accepts `https://`, a
    non-empty host, and a path naming something on that host, with no
    whitespace anywhere. That is the whole check: it kills the malformed
    pointer, not the dangling one, because finding out whether the page is
    still there would take a network call and lint stays offline.
    """
    scheme = EVIDENCE_SCHEME_RE.match(value).group(1)
    if scheme.lower() != "https":
        return (
            f"uses the scheme {scheme!r}; evidence in another repository is written "
            "as a full https:// URL, and no other scheme is accepted"
        )
    if EVIDENCE_WHITESPACE_RE.search(value):
        return "contains whitespace, so it is not one URL"
    host, _, path = value[len(scheme) + len("://") :].partition("/")
    if not host:
        return "has no host after https://"
    if not path:
        return (
            "has no path; a pointer at a whole host names nothing an item can be "
            "checked against"
        )
    return None


def check_evidence_exists(item: Item, root: Path) -> list[Problem]:
    """`evidence` must name something that is really there, from the repo root.

    WHY THIS RULE EXISTS. Every item carries one pointer to where its detail
    lives, and that pointer is the only thing standing between a queue entry and
    a sentence nobody can check. Nothing verified it until 2026-09-10. On
    2026-09-09 all 55 item files were rewritten from bundle-relative
    (`backlog.md`) to repository-root-relative (`knowledge/backlog.md`) pointers,
    and the inconsistency that made that rewrite necessary was caught by a human
    reading the files. A rule that only a careful reader enforces is a rule that
    holds until the first tired reader, and a broken pointer is invisible: the
    item still parses, still renders, still shows up in the ready queue, and only
    fails when somebody follows it.

    WHAT IT CHECKS: for a path, that `root / evidence` exists. A directory
    counts, because a pointer at a directory of evidence is a legitimate pointer.
    For a URL, only its shape; see below.

    WHAT IT DOES NOT CHECK, said plainly: whether the file says anything about
    this item. `evidence: knowledge/backlog.md` passes for an item the backlog
    never mentions, and nothing here can see that. This rule kills the dangling
    pointer, not the irrelevant one.

    A `#fragment` is trimmed before resolving, so `knowledge/backlog.md#B-53`
    resolves to the file. The scalar parser strips a ` #` comment (space then
    hash), so a fragment with no space in front of it survives to here.

    An absolute path is left alone: `check_absolute_paths` already reports it,
    and a second problem on the same line tells the reader nothing new.

    A path that resolves outside the repository root fails under its own rule
    name. `../psc-data-systems/...` is a real sibling checkout on Brett's
    machine and nowhere else, so a pointer that leaves the repository is a
    pointer that resolves for exactly one person, which is the same defect as an
    absolute path wearing relative clothes.

    A `https://` URL is the one form that is not a path. `queue/README.md`
    allows it for evidence that genuinely lives in another repository, and
    until 2026-09-10 this rule resolved it anyway, as `<root>/https:/...`, and
    reported the documented form as missing, so the allowance existed on paper
    and no item could have used it (Codex, pull request #110). A URL is
    accepted on its shape alone, checked by `evidence_url_problem`: `https://`,
    a host, a path naming something on that host, no whitespace. `http://` and
    every other scheme are refused by name, under `evidence-url`. Nothing is
    fetched, because this program makes no network call, so for a URL this rule
    kills the malformed pointer and not the dangling one: a well-shaped URL at a
    page that has been deleted passes, and only a reader following it finds out.

    RETIRES WHEN: `evidence` stops being a filesystem path or a URL. If it
    becomes an item id or a bundle-internal anchor, this rule is replaced by
    whatever checks that instead, and is not merely deleted: the dangling
    pointer it catches does not go away with the change of notation. The URL
    branch retires on its own if lint is ever allowed on the network, at which
    point the shape check becomes a fetch and a dangling URL fails like a
    dangling path.
    """
    value = item.raw.get("evidence")
    if not isinstance(value, str) or not value:
        return []
    if ABS_PATH_RE.search(" " + value):
        return []
    line = item.lines.get("evidence", 0)

    if EVIDENCE_SCHEME_RE.match(value):
        reason = evidence_url_problem(value)
        if reason is None:
            return []
        return [Problem(item.path, line, "evidence-url", f"evidence {value!r} {reason}")]

    target = value.split("#", 1)[0].strip()
    if not target:
        return [
            Problem(
                item.path,
                line,
                "evidence-missing",
                f"evidence {value!r} is only a fragment; it must name a file or "
                "directory relative to the repository root",
            )
        ]

    resolved = (root / target).resolve()
    try:
        resolved.relative_to(root.resolve())
    except ValueError:
        return [
            Problem(
                item.path,
                line,
                "evidence-escapes-root",
                f"evidence {target!r} resolves outside the repository root; a "
                "pointer that leaves the repository resolves on one machine only",
            )
        ]
    if not resolved.exists():
        return [
            Problem(
                item.path,
                line,
                "evidence-missing",
                f"evidence {target!r} does not exist; the pointer is resolved from "
                "the repository root, not from the item file and not from knowledge/",
            )
        ]
    return []


def validate(items: list[Item], root: Path) -> tuple[list[Problem], int]:
    """Return (problems, retirement_debt).

    Every rule here has a RED demonstration in `scripts/tests/test_hub_queue.py`.
    A rule with no demonstration is a rule nobody has tested.
    """
    problems: list[Problem] = []
    by_id: dict[str, Item] = {}
    by_legacy: dict[str, Item] = {}
    retirement_debt = 0

    # A stream reference uses S plus the stream item's numeric id without
    # padding: S-05 is S5, not S05. Derive the names from the parsed queue so
    # a future S-item is valid as soon as it is added, regardless of state.
    stream_names: set[str] = set()
    for candidate in items:
        candidate_id = candidate.raw.get("id")
        if candidate.raw.get("kind") == "stream" and isinstance(candidate_id, str):
            match = ID_RE.fullmatch(candidate_id)
            if match and match.group(1) == "S":
                stream_names.add(f"S{int(match.group(2))}")

    for item in items:
        path, lines = item.path, item.lines

        for key in sorted(item.raw):
            if key not in KNOWN_KEYS:
                problems.append(
                    Problem(path, lines.get(key, 0), "unknown-key", f"unknown key {key!r}")
                )

        for key in REQUIRED_KEYS:
            if key not in item.raw:
                problems.append(Problem(path, 0, "missing-key", f"required key {key!r} is missing"))

        problems.extend(check_absolute_paths(item))
        problems.extend(check_doubled_apostrophes(item))
        problems.extend(check_evidence_exists(item, root))

        item_id = item.raw.get("id")
        prefix = None
        if isinstance(item_id, str):
            match = ID_RE.match(item_id)
            if not match:
                problems.append(
                    Problem(
                        path,
                        lines.get("id", 0),
                        "id-format",
                        f"id {item_id!r} is not B-<n>, S-<n> or Q-<n>",
                    )
                )
            else:
                prefix = match.group(1)
                stem = Path(path).stem
                if stem != item_id:
                    problems.append(
                        Problem(
                            path,
                            0,
                            "filename",
                            f"file name stem {stem!r} does not match id {item_id!r}; "
                            "one item per file, named for its id",
                        )
                    )
                if item_id in by_id:
                    problems.append(
                        Problem(
                            path,
                            lines.get("id", 0),
                            "duplicate-id",
                            f"id {item_id!r} is already used by {by_id[item_id].path}",
                        )
                    )
                else:
                    by_id[item_id] = item

        kind = item.raw.get("kind")
        if kind is not None and kind not in KINDS:
            problems.append(
                Problem(
                    path,
                    lines.get("kind", 0),
                    "kind",
                    f"kind {kind!r} is not one of {', '.join(KINDS)}",
                )
            )
        elif prefix and kind and PREFIX_KIND[prefix] != kind:
            problems.append(
                Problem(
                    path,
                    lines.get("kind", 0),
                    "id-kind",
                    f"id prefix {prefix!r} means kind {PREFIX_KIND[prefix]!r}, not {kind!r}",
                )
            )

        stream = item.raw.get("stream")
        if stream is not None and stream != "" and (
            not isinstance(stream, str) or stream not in stream_names
        ):
            problems.append(
                Problem(
                    path,
                    lines.get("stream", 0),
                    "stream-missing",
                    f"stream {stream!r} names no kind: stream S-item in queue/items; "
                    "use S plus the item's unpadded number (S-05 is S5)",
                )
            )

        state = item.raw.get("state")
        if state is not None and state not in STATES:
            problems.append(
                Problem(
                    path,
                    lines.get("state", 0),
                    "state",
                    f"state {state!r} is not one of {', '.join(STATES)}",
                )
            )

        claimable = item.raw.get("claimable")
        if claimable is not None and not isinstance(claimable, bool):
            problems.append(
                Problem(
                    path,
                    lines.get("claimable", 0),
                    "claimable-type",
                    f"claimable must be true or false, not {claimable!r}",
                )
            )
        elif state == "needs_brett" and claimable is True:
            problems.append(
                Problem(
                    path,
                    lines.get("claimable", 0),
                    "needs-brett-claimable",
                    "state needs_brett requires claimable: false; an agent cannot "
                    "make a decision only Brett can make",
                )
            )

        severity = item.raw.get("severity")
        if kind == "defect":
            if severity is None:
                problems.append(
                    Problem(path, 0, "severity-missing", "kind: defect requires a severity")
                )
            elif severity not in SEVERITIES:
                problems.append(
                    Problem(
                        path,
                        lines.get("severity", 0),
                        "severity",
                        f"severity {severity!r} is not one of {', '.join(SEVERITIES)}",
                    )
                )
            if not isinstance(item.raw.get("retires_when"), str) or not item.raw.get("retires_when"):
                retirement_debt += 1
        elif severity is not None:
            problems.append(
                Problem(
                    path,
                    lines.get("severity", 0),
                    "severity-scope",
                    f"severity is for defects only; kind is {kind!r}",
                )
            )

        venue = item.raw.get("venue")
        if venue is not None and venue not in VENUES:
            problems.append(
                Problem(
                    path,
                    lines.get("venue", 0),
                    "venue",
                    f"venue {venue!r} is not one of {', '.join(VENUES)}; the field is "
                    "advice about which surface the work wants, and a value outside "
                    "the vocabulary cannot be read as advice or as anything else",
                )
            )

        title = item.raw.get("title")
        if isinstance(title, str) and title.endswith("."):
            problems.append(
                Problem(path, lines.get("title", 0), "title", "title has a trailing period")
            )

        legacy = item.raw.get("legacy")
        if isinstance(legacy, str) and legacy:
            if legacy in by_legacy:
                problems.append(
                    Problem(
                        path,
                        lines.get("legacy", 0),
                        "duplicate-legacy",
                        f"legacy citation {legacy!r} is already claimed by {by_legacy[legacy].path}; "
                        "a bare citation must resolve to exactly one item",
                    )
                )
            else:
                by_legacy[legacy] = item

        blocked_by = item.raw.get("blocked_by")
        if blocked_by is not None and not isinstance(blocked_by, list):
            problems.append(
                Problem(
                    path,
                    lines.get("blocked_by", 0),
                    "blocked-by-style",
                    "blocked_by must be inline flow style, for example [] or [B-90, S-12]",
                )
            )

    # Second pass: blocked_by targets must exist. Needs every id loaded first.
    for item in items:
        blocked_by = item.raw.get("blocked_by")
        if not isinstance(blocked_by, list):
            continue
        for target in blocked_by:
            if target not in by_id:
                problems.append(
                    Problem(
                        item.path,
                        item.lines.get("blocked_by", 0),
                        "blocked-by-missing",
                        f"blocked_by names {target!r}, which is not an item in the queue",
                    )
                )

    problems.sort(key=lambda p: (p.path, p.line, p.rule, p.message))
    return problems, retirement_debt


def read_baseline(root: Path, override: int | None) -> tuple[int, str]:
    """Return (baseline, where it came from), or raise `BlockError`.

    The first line that is neither blank nor a `#` comment is the number, so the
    file can explain itself and still be tightened by editing one line.
    """
    if override is not None:
        return override, "--retirement-debt-baseline"
    path = root / RETIREMENT_DEBT_BASELINE_FILE
    if not path.is_file():
        raise BlockError(
            f"{RETIREMENT_DEBT_BASELINE_FILE} is missing, so the retirement-debt "
            "ratchet has no recorded baseline. Count the defects with no "
            "`retires_when` and write that number into the file, or pass "
            "--retirement-debt-baseline for a one-off run. There is deliberately "
            "no built-in default: a default here is slack nobody can see."
        )
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        try:
            return int(line), RETIREMENT_DEBT_BASELINE_FILE
        except ValueError:
            break
    raise BlockError(
        f"{RETIREMENT_DEBT_BASELINE_FILE} carries no baseline: the first line that "
        "is neither blank nor a comment must be a whole number and nothing else."
    )


def retires_when_words(item: Item) -> int:
    """Whitespace-separated words in the parsed `retires_when`, 0 when absent."""
    value = item.raw.get("retires_when")
    return len(value.split()) if isinstance(value, str) else 0


def read_retires_when_baseline(root: Path) -> tuple[dict | None, list[Problem]]:
    """Return ({id: [line, ...]}, problems) from the length-cap baseline file.

    The mapping is None when the file is missing or a line is not an id, because
    a baseline that cannot be read exempts nothing reliably, and reporting every
    long item on top of that would bury the one problem that matters.
    """
    path = root / RETIRES_WHEN_BASELINE_FILE
    if not path.is_file():
        return None, [
            Problem(
                RETIRES_WHEN_BASELINE_FILE,
                0,
                "retires-when-baseline-unreadable",
                "the file is missing, so the retires_when length cap has no list of "
                "the items allowed over it. Restore it; there is deliberately no "
                "default, because a default exempts items nobody listed",
            )
        ]
    listed: dict[str, list[int]] = {}
    problems: list[Problem] = []
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        text = line.strip()
        if not text or text.startswith("#"):
            continue
        if not ID_RE.fullmatch(text):
            problems.append(
                Problem(
                    RETIRES_WHEN_BASELINE_FILE,
                    number,
                    "retires-when-baseline-unreadable",
                    f"{text!r} is not an item id; each line that is neither blank nor a "
                    "`#` comment is one id and nothing else",
                )
            )
            continue
        listed.setdefault(text, []).append(number)
    return (None if problems else listed), problems


def validate_retires_when_length(root: Path, items: list[Item]) -> list[Problem]:
    """Cap `retires_when` at `RETIRES_WHEN_WORD_CAP` words; see that constant.

    Fails on an item over the cap that the baseline does not list, on a listed
    item that is now within the cap, on a listed id that names no item, and on an
    id listed twice. The last three keep the baseline from rotting: an entry that
    exempts nothing is slack the next long condition could hide behind.
    """
    listed, problems = read_retires_when_baseline(root)
    if listed is None:
        return problems
    by_id = {item.id: item for item in items if item.id}
    for item in items:
        words = retires_when_words(item)
        if words > RETIRES_WHEN_WORD_CAP and item.id not in listed:
            problems.append(
                Problem(
                    item.path,
                    item.lines.get("retires_when", 0),
                    "retires-when-too-long",
                    f"retires_when is {words} words and the cap is "
                    f"{RETIRES_WHEN_WORD_CAP}. State what has to be true for the item "
                    "to stop existing, and move the measurements and the history to "
                    "the evidence file (queue/README.md, corollary 3). Only the items "
                    f"in {RETIRES_WHEN_BASELINE_FILE} may stay over the cap, and that "
                    "list only shrinks",
                )
            )
    for item_id, lines in listed.items():
        if len(lines) > 1:
            where = ", ".join(str(n) for n in lines)
            problems.append(
                Problem(
                    RETIRES_WHEN_BASELINE_FILE,
                    lines[-1],
                    "retires-when-baseline-stale",
                    f"{item_id} is listed {len(lines)} times, at lines {where}; keep one",
                )
            )
        item = by_id.get(item_id)
        if item is None:
            problems.append(
                Problem(
                    RETIRES_WHEN_BASELINE_FILE,
                    lines[0],
                    "retires-when-baseline-stale",
                    f"{item_id} is listed but there is no such item in the queue; "
                    "delete the line",
                )
            )
        elif retires_when_words(item) <= RETIRES_WHEN_WORD_CAP:
            problems.append(
                Problem(
                    RETIRES_WHEN_BASELINE_FILE,
                    lines[0],
                    "retires-when-baseline-stale",
                    f"{item_id} is listed but its retires_when is now "
                    f"{retires_when_words(item)} words, within the cap of "
                    f"{RETIRES_WHEN_WORD_CAP}; delete the line, so the list only shrinks",
                )
            )
    return problems


# --------------------------------------------------------------------------
# Block rendering
# --------------------------------------------------------------------------


def parse_block_name(name: str) -> tuple[str, dict]:
    if ":" not in name:
        return name, {}
    head, _, tail = name.partition(":")
    params: dict[str, str] = {}
    for chunk in tail.split(","):
        chunk = chunk.strip()
        if not chunk:
            continue
        if "=" not in chunk:
            raise BlockError(f"block parameter {chunk!r} is not key=value")
        key, _, value = chunk.partition("=")
        params[key.strip()] = value.strip()
    return head, params


RESERVED_PARAMS = ("format", "sort", "fields", "empty")

# The four block names `queue/config.yaml` declares, as (head, params).
# They are aliases rather than separate generators so there is one rendering
# path and a named block can be read as the `items:` query it stands for.
#
# RETIRES WHEN: a name here is removed from `generated_blocks` in the queue
# configuration and no prose file still carries its markers.
BLOCK_ALIASES = {
    "ready-queue": (
        "items",
        {
            "state": "ready",
            "claimable": "true",
            "empty": (
                "_Nothing is ready to claim right now._ `ready` is set by a commit on "
                "`main`; agents do not push there, so the queue grows only when Brett "
                "promotes an item."
            ),
        },
    ),
    "stream-status": (
        "items",
        {"kind": "stream", "format": "table", "fields": "id|title|state|blocked_by"},
    ),
    "open-defects": (
        "items",
        {
            "kind": "defect",
            "state": "icebox|ready|claimed|review",
            "format": "table",
            "fields": "id|severity|title|state|blocked_by",
            "empty": "_No open defects._",
        },
    ),
    "needs-brett": (
        "items",
        {
            "state": "needs_brett",
            "format": "table",
            "fields": "id|kind|title|repo",
            "empty": "_Nothing is waiting on Brett._",
        },
    ),
}


def matches(item: Item, params: dict) -> bool:
    for key, spec in params.items():
        if key in RESERVED_PARAMS:
            continue
        value = item.raw.get(key)
        if isinstance(value, bool):
            value = "true" if value else "false"
        if isinstance(value, list):
            value = ",".join(value)
        alternatives = [a.strip() for a in spec.split("|")]
        if str(value or "") not in alternatives:
            return False
    return True


def escape_cell(text: str) -> str:
    return str(text).replace("|", "\\|")


def render_items_block(items: list[Item], params: dict) -> list[str]:
    for key in params:
        if key not in RESERVED_PARAMS and key not in KNOWN_KEYS:
            raise BlockError(f"filter key {key!r} is not a schema field")

    selected = [item for item in items if matches(item, params)]
    sort_field = params.get("sort")
    if sort_field:
        if sort_field not in KNOWN_KEYS:
            raise BlockError(f"sort key {sort_field!r} is not a schema field")
        # Codepoint sort, never locale-dependent, with id as the tie-break so
        # the rendered bytes are identical on every machine.
        selected.sort(key=lambda i: (str(i.get(sort_field)), i.sort_key()))

    if not selected:
        return [params.get("empty", "_No items match._")]

    fmt = params.get("format", "list")
    if fmt == "ids":
        return [", ".join(item.id for item in selected)]
    if fmt == "list":
        out = []
        for item in selected:
            bits = [f"- **{item.id}** — {item.get('title')}"]
            tail = []
            if item.get("severity"):
                tail.append(item.get("severity"))
            tail.append(item.get("state"))
            if item.get("repo"):
                tail.append(item.get("repo"))
            blocked = item.raw.get("blocked_by") or []
            if blocked:
                tail.append("blocked by " + ", ".join(blocked))
            if item.raw.get("claimable") is False:
                tail.append("not claimable")
            bits.append(" (" + ", ".join(tail) + ")")
            out.append("".join(bits))
        return out
    if fmt == "table":
        fields = params.get("fields", "id|title|state|severity|blocked_by")
        columns = [c.strip() for c in fields.split("|") if c.strip()]
        for column in columns:
            if column not in KNOWN_KEYS:
                raise BlockError(f"table column {column!r} is not a schema field")
        out = ["| " + " | ".join(columns) + " |", "|" + "---|" * len(columns)]
        for item in selected:
            cells = []
            for column in columns:
                value = item.raw.get(column)
                if isinstance(value, bool):
                    value = "true" if value else "false"
                elif isinstance(value, list):
                    value = ", ".join(value) if value else "—"
                cells.append(escape_cell(value if value not in (None, "") else "—"))
            out.append("| " + " | ".join(cells) + " |")
        return out
    raise BlockError(f"unknown format {fmt!r}; use list, table or ids")


def render_summary_block(items: list[Item]) -> list[str]:
    out = ["| State | Items | of which defects |", "|---|---|---|"]
    for state in STATES:
        in_state = [i for i in items if i.state == state]
        defects = [i for i in in_state if i.kind == "defect"]
        out.append(f"| {state} | {len(in_state)} | {len(defects)} |")
    out.append(f"| **total** | **{len(items)}** | **{len([i for i in items if i.kind == 'defect'])}** |")
    return out


def render_debt_block(items: list[Item], baseline: int, source: str) -> list[str]:
    debt = sum(
        1
        for i in items
        if i.kind == "defect" and not (isinstance(i.raw.get("retires_when"), str) and i.raw.get("retires_when"))
    )
    return [
        f"Defects with no `retires_when`: **{debt}**. The recorded baseline is "
        f"**{baseline}** (from `{source}`), and lint fails when the count rises above it.",
        "",
        "This is a ratchet rather than a hard rule because the backlog it was "
        "migrated from carried 34 retirement conditions across 119 items on "
        "2026-09-05, and failing on day one would block the migration the check "
        "exists to protect. It retires when the count reaches 0, at which point "
        "`retires_when` becomes a hard requirement and the ratchet is deleted.",
    ]


# Spelled out to twenty, because the sentence this renders is read aloud in
# prose and "The ecosystem has 9 member repositories" is not how the rest of the
# bundle writes. Past twenty the digits win, which is the same rule the prose
# uses.
NUMBER_WORDS = (
    "zero", "one", "two", "three", "four", "five", "six", "seven", "eight",
    "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen",
    "sixteen", "seventeen", "eighteen", "nineteen", "twenty",
)


def configured_members(root: Path, what: str) -> list[MemberRow]:
    """The `members:` rows a member block renders from, or `BlockError`.

    One reader for both member blocks, and it is the same parser the cross-checks
    use, so a block can never count a list the checks read differently.
    """
    config_path = root / QUEUE_CONFIG_FILE
    if not config_path.is_file():
        raise BlockError(
            f"the {what} is derived from `members:` in {QUEUE_CONFIG_FILE}, which "
            "is not present, so the block cannot be rendered"
        )
    rows = read_config_member_rows(config_path)
    if not rows:
        raise BlockError(
            f"no `members:` entries could be read from {QUEUE_CONFIG_FILE}, so the "
            f"{what} would render empty and read as a fact rather than as a parse "
            "failure"
        )
    return rows


def render_member_count_block(root: Path) -> list[str]:
    """How many repositories the hub coordinates, counted from `members:`.

    The count is the fact that drifted most: the bundle said eight after
    `salmon-science-foundry` was admitted on 2026-09-05, and on 2026-11-24 the
    tenth admission left a copy stale in a pull request that took three review
    rounds. Counting the configured members at render time means a hand edit
    fails the build. Until 2026-11-24 this counted the domain card's table; the
    configuration became the single source that day.

    RETIRES WHEN: membership stops being a list in `queue/config.yaml`.
    """
    count = len(configured_members(root, "member count"))
    word = NUMBER_WORDS[count] if count < len(NUMBER_WORDS) else str(count)
    noun = "member repository" if count == 1 else "member repositories"
    return [f"The salmon data ecosystem has **{word}** {noun}."]


# How the member list names a forge, and where a member's repository lives on
# it. A forge missing here renders under its configured name with no link,
# rather than failing, because the forge is still a fact worth showing.
FORGE_NAMES = {"github": "GitHub", "gitlab": "GitLab"}
FORGE_HOSTS = {"github": "https://github.com", "gitlab": "https://gitlab.com"}

# The client refuses to act on a value with this prefix, and the list says why
# rather than printing the placeholder or linking to a repository that does
# not exist.
PLACEHOLDER_PREFIX = "PLACEHOLDER"


def render_member_list_block(root: Path) -> list[str]:
    """Every member repository, with its organization and forge, from `members:`.

    In configuration order, which is the order the source was written in and is
    identical on every machine. A member whose `org` or `forge` cannot be read
    as one value stops the render: `validate_member_fields` names the duplicate,
    and a table cell guessed here would be a second reading of the same bytes.

    RETIRES WHEN: membership stops being a list in `queue/config.yaml`.
    """
    out = ["| Repository | Organization | Forge |", "|---|---|---|"]
    for row in configured_members(root, "member list"):
        values = {}
        for key in ("org", "forge"):
            if key not in row.fields or not row.fields[key][0]:
                raise BlockError(
                    f"member {row.repo!r} (line {row.line} of {QUEUE_CONFIG_FILE}) "
                    f"has no single `{key}:` value, so its row of the member list "
                    "cannot be rendered; run `python3 scripts/hub_queue.py lint`"
                )
            values[key] = row.fields[key][0]
        org, forge = values["org"], values["forge"]
        if org.startswith(PLACEHOLDER_PREFIX):
            repo_cell = f"`{row.repo}`"
            org_cell = "*not yet created*"
        else:
            host = FORGE_HOSTS.get(forge)
            repo_cell = f"[`{row.repo}`]({host}/{org}/{row.repo})" if host else f"`{row.repo}`"
            org_cell = f"`{org}`"
        forge_cell = FORGE_NAMES.get(forge, forge)
        out.append(
            "| " + " | ".join(escape_cell(cell) for cell in (repo_cell, org_cell, forge_cell)) + " |"
        )
    return out


def render_block(name: str, items: list[Item], baseline: int, source: str, root: Path) -> list[str]:
    if name in BLOCK_ALIASES:
        head, params = BLOCK_ALIASES[name]
    else:
        head, params = parse_block_name(name)
    if head == "items":
        return render_items_block(items, params)
    if head == "queue-summary":
        return render_summary_block(items)
    if head == "retirement-debt":
        return render_debt_block(items, baseline, source)
    if head == "member-count":
        return render_member_count_block(root)
    if head == "member-list":
        return render_member_list_block(root)
    raise BlockError(
        f"unknown block name {name!r}; known blocks are "
        + ", ".join(sorted(BLOCK_ALIASES))
        + ", queue-summary, retirement-debt, member-count, member-list and "
        "items:<key=value,...>, and "
        + ", ".join(sorted(EXTERNAL_BLOCKS))
        + " belong to another program (see EXTERNAL_BLOCKS)"
    )


# The blocks whose source is the configuration's `members:` list rather than an
# item file, so `check` can name the right file to edit when one drifts.
MEMBER_BLOCKS = ("member-count", "member-list")

# Blocks in the same marker syntax that another program renders and checks,
# because their source is not in this repository alone. `render` leaves their
# bytes as they are, and `check` names them instead of comparing them, so its
# "OK" never covers them; `generated_blocks:` in the configuration still makes
# `check` fail when their markers go missing. Each value is the program that
# owns the block and the workflow that runs it.
#
# `sdp-pins` (Brett, 2026-12-12) reads metasalmonpy's bundle manifest, which
# only a sibling checkout has; the hub-queue workflow has none, and a renderer
# that skipped when the sibling was absent would pass while checking nothing.
#
# RETIRES WHEN: each entry's owner is deleted, or this program gains a way to
# read the sibling and fail loudly without it, at which point the entry moves
# into `render_block`.
EXTERNAL_BLOCKS = {
    "sdp-pins": ("scripts/hub_sdp_pins.py", ".github/workflows/parity-registers.yaml"),
}


def block_source(name: str) -> str:
    """Where a drifted block's content comes from, for the `check` message."""
    if parse_block_name(name)[0] in MEMBER_BLOCKS:
        return f"`members:` in {QUEUE_CONFIG_FILE}"
    return "the queue file under queue/items/"


# --------------------------------------------------------------------------
# The members cross-check
# --------------------------------------------------------------------------
#
# `members:` in `queue/config.yaml` is the single source of the member list
# (Brett, 2026-11-24). Until that day the domain card's table was the source and
# the configuration a copy; the direction was reversed because the client needs
# the list in a form it can read without parsing prose, and a list that two files
# each own is two lists. The card now renders the count and the list as
# generated blocks, and keeps a role table saying what each member is for.
#
# That role table is the one hand-written list of members left, and this is the
# comparison that keeps it from becoming a stale copy: it must name exactly the
# configured repositories. When the two disagree the configuration is right
# about WHO is a member and the table is the copy to fix; adding a member means
# a configuration entry, which is Brett's to merge, and a role row with it.
#
# WHAT IT DOES NOT CHECK: only the set of repository names. The role table does
# not state `org` or `forge`; those reach the bundle only through the generated
# member list, so a member under the wrong organization or forge is wrong in
# one place, the configuration, and is verified by reading it.
#
# RETIRES WHEN: the role table is generated too, or deleted, so that no
# hand-written list of members is left to compare.

QUEUE_CONFIG_FILE = "queue/config.yaml"
DOMAIN_CARD_FILE = "knowledge/domains/salmon-data-ecosystem.md"

CONFIG_MEMBER_RE = re.compile(r"^\s*-\s*repo:\s*(\S+)\s*$")
# A field line is any indented `key:` line, WITH OR WITHOUT a value. The value
# is optional because the `hub` client's reader matches on the key alone
# (`/^[ \t]+[A-Za-z_]+:/`) and reassigns the value to whatever follows the
# colon, which for a bare `solo:` is the empty string. The first version of
# the duplicate check below required a value, so `solo: true` followed by a
# bare `solo:` was one sighting to this program and two to the client, and
# lint printed OK on a file the client read as `solo` empty (found in review
# of pull request #110, 2026-09-10). A value-less line has to count.
CONFIG_FIELD_RE = re.compile(r"^\s+([A-Za-z_][A-Za-z0-9_]*):(.*)$")
CARD_ROW_RE = re.compile(r"^\|\s*`([^`]+)`[^|]*\|")


@dataclass
class MemberRow:
    """One `- repo:` entry from the queue configuration, with its line number.

    `fields` maps a key to `(value, line)` for every key the entry states
    exactly once. `duplicates` maps a key the entry states more than once to
    every line it appears on, and such a key is absent from `fields`: neither
    occurrence is the value, because the two readers of this file would pick
    different ones. See `validate_member_fields` for why that is the rule.
    """

    repo: str
    line: int
    fields: dict = field(default_factory=dict)
    duplicates: dict = field(default_factory=dict)


def read_config_member_rows(path: Path) -> list[MemberRow]:
    """Parse the `members:` block into rows.

    ONE parser, read by both the membership cross-check and the `solo`
    cross-check. A second parser of the same block would be a second reading of
    the same bytes, which is the shape of defect this whole program exists to
    remove, reproduced inside the program that removes it.
    """
    rows: list[MemberRow] = []
    inside = False
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if line.startswith("members:"):
            inside = True
            continue
        if not inside:
            continue
        if line and not line[0].isspace() and not line.lstrip().startswith("#"):
            break
        match = CONFIG_MEMBER_RE.match(line)
        if match:
            row = MemberRow(repo=match.group(1), line=number)
            # `repo` is a field like any other to the client, which reassigns it
            # on a later `repo:` line inside the entry, so it is seeded here and
            # a restatement counts as a duplicate rather than as a new member.
            row.fields["repo"] = (row.repo, number)
            rows.append(row)
            continue
        if not rows:
            continue
        field_match = CONFIG_FIELD_RE.match(line)
        if field_match and not line.lstrip().startswith("#"):
            key, value = field_match.group(1), strip_comment(field_match.group(2))
            row = rows[-1]
            if key in row.fields or key in row.duplicates:
                # A second sighting. Record every line and keep NO value: the
                # `hub` client keeps the last and this program used to keep the
                # first, and whichever one is chosen here is a claim about which
                # one the client runs. `validate_member_fields` reports it.
                seen = row.duplicates.setdefault(key, [])
                if key in row.fields:
                    seen.append(row.fields.pop(key)[1])
                seen.append(number)
                continue
            row.fields[key] = (value, number)
    return rows


def read_config_members(path: Path) -> list[str]:
    return [row.repo for row in read_config_member_rows(path)]


def read_card_role_table(path: Path) -> list[str]:
    """The repositories named in the domain card's `| Repo | Role |` table."""
    repos: list[str] = []
    inside = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("| Repo ") or line.startswith("|Repo"):
            inside = True
            continue
        if inside:
            if not line.startswith("|"):
                break
            if set(line.replace("|", "").replace("-", "").strip()) == set():
                continue
            match = CARD_ROW_RE.match(line)
            if match:
                repos.append(match.group(1))
    return repos


def validate_members(root: Path) -> list[Problem]:
    config_path = root / QUEUE_CONFIG_FILE
    if not config_path.is_file():
        return []
    card_path = root / DOMAIN_CARD_FILE
    if not card_path.is_file():
        return [
            Problem(
                DOMAIN_CARD_FILE,
                0,
                "members-card-missing",
                f"{DOMAIN_CARD_FILE} is not present, so its role table cannot be "
                f"checked against `members:` in {QUEUE_CONFIG_FILE}; the card "
                "carries the generated member list and the ruled membership test",
            )
        ]

    config_members = read_config_members(config_path)
    card_members = read_card_role_table(card_path)
    problems: list[Problem] = []
    if not config_members:
        problems.append(
            Problem(
                QUEUE_CONFIG_FILE,
                0,
                "members-unreadable",
                "no `members:` entries found; the member list has no source, and "
                f"the cross-check against {DOMAIN_CARD_FILE} cannot run. A check "
                "that silently does nothing is worse than no check",
            )
        )
    if not card_members:
        problems.append(
            Problem(
                DOMAIN_CARD_FILE,
                0,
                "members-unreadable",
                "the role table (headed `| Repo | Role |`) could not be read, so it "
                f"cannot be checked against `members:` in {QUEUE_CONFIG_FILE}",
            )
        )
    if problems:
        return problems

    for repo in sorted(set(config_members) - set(card_members)):
        problems.append(
            Problem(
                DOMAIN_CARD_FILE,
                0,
                "members-drift",
                f"{repo!r} is a member in {QUEUE_CONFIG_FILE} but has no row in the "
                f"{DOMAIN_CARD_FILE} role table; the configuration is the source of "
                "membership, so add the row saying what the member is for",
            )
        )
    for repo in sorted(set(card_members) - set(config_members)):
        problems.append(
            Problem(
                DOMAIN_CARD_FILE,
                0,
                "members-drift",
                f"{repo!r} has a row in the {DOMAIN_CARD_FILE} role table but is not "
                f"a member in {QUEUE_CONFIG_FILE}; the configuration is the source of "
                "membership, so delete the row, or admit the repository there first "
                "(a membership change is Brett's to merge)",
            )
        )
    return problems


# --------------------------------------------------------------------------
# The duplicate-field check on one member entry
# --------------------------------------------------------------------------
#
# WHAT THIS GUARDS: two readers of one file disagreeing about the single fact
# the standing grant turns on. `queue/config.yaml` is read by this program and,
# separately, by `members_list()` in the `hub` client, and the two parsers were
# written apart. Until 2026-09-10 this one kept the FIRST occurrence of a
# repeated key (`setdefault`) while the client's awk keeps the LAST, because it
# reassigns on every match. So a member reading
#
#     solo: false
#     solo: true
#
# was `false` to lint, which compared it against `HUB.md`, found the two
# agreed, and printed OK -- and `true` to `hub claim`, which would then push a
# work branch and open a draft pull request into a repository the policy file
# says is shared. The file that passed review was not the file the client ran.
# Reported by Codex on pull request #110; the disagreement was reproduced by
# feeding one fixture to both parsers.
#
# The first version of this check counted only lines that carried a value, so
# `solo: true` followed by a bare `solo:` was one sighting here and two to the
# client, whose reader matches on the key alone and reassigns `solo` to the
# empty string. Lint printed OK; the client answered no. Found in review the
# same day, and it is the same defect one layer down: a reader that agrees
# with the client about the lines it sees, and does not see the same lines.
# `CONFIG_FIELD_RE` now matches a key with or without a value, and a single
# value-less `solo:` is reported by `validate_solo` as unstated.
#
# So a key stated twice in one entry is an error naming the member, the key and
# every line it appears on, and NEITHER value is used: the parser drops the key
# rather than choosing, because whichever occurrence this program chose would
# be a claim about which one the client chooses, and that is the claim that
# was wrong.
#
# WHAT IT DOES NOT CHECK: that the two parsers agree about anything else. A key
# the client reads and this program does not, or a layout one parser accepts
# and the other mis-reads, is not seen here. This is one reader refusing to
# guess, not proof that the readers agree.
#
# RETIRES WHEN: the client and this program share one parser of the members
# block, or the block moves to a format that has exactly one reader. Either
# removes the second reading. Until then a duplicate is the cheapest way for
# the two readers to differ and the most expensive to find, because the file
# looks right to both of them.


def validate_member_fields(root: Path) -> list[Problem]:
    config_path = root / QUEUE_CONFIG_FILE
    if not config_path.is_file():
        return []
    problems: list[Problem] = []
    for row in read_config_member_rows(config_path):
        for key in sorted(row.duplicates):
            lines = [str(number) for number in row.duplicates[key]]
            where = ", ".join(lines[:-1]) + " and " + lines[-1]
            problems.append(
                Problem(
                    QUEUE_CONFIG_FILE,
                    row.duplicates[key][-1],
                    "members-duplicate-field",
                    f"member {row.repo!r} (line {row.line}) sets {key!r} "
                    f"{len(lines)} times, at lines {where}; the `hub` client reads "
                    "the last occurrence and this program refuses to read either, "
                    "so lint cannot approve a file the client would run "
                    "differently. Keep exactly one",
                )
            )
    return problems


# --------------------------------------------------------------------------
# The solo-participation cross-check
# --------------------------------------------------------------------------
#
# `solo` is the single fact the standing write authorization turns on: whether
# anybody other than Brett has ever contributed to a member repository. Where it
# is true an agent may push a work branch and open one draft pull request
# without asking; where it is false the agent prepares the diff and waits. So it
# is worth more than the membership list it sits beside, and until 2026-09-10 it
# was stated in prose in two places and in the queue configuration in none,
# which meant the client's own configuration could not answer the question the
# client's protocol is scoped by.
#
# `HUB.md` GOVERNS. Its participation table under the standing authorization is
# the measured record and says so in its own text ("this is the operative copy,
# and it is now the only one"). The `solo:` column in the configuration is the
# machine-readable copy, and it is safe only because this comparison exists.
# When the two disagree the table is right and the configuration is wrong. (The
# member list itself runs the other way: `members:` is its source and the domain
# card renders it.)
#
# THE ASYMMETRY IS DELIBERATE. A repository marked `solo: true` that the table
# does not list fails, because a grant nothing measured is a grant nobody made.
# A repository marked `solo: false` that the table does not list passes, because
# `HUB.md` says in as many words that a repository whose participation cannot be
# determined is shared. That is why `salmon-science-foundry`, whose repository
# does not exist yet, sits outside the table and reads false.
#
# WHAT IT DOES NOT CHECK, and this is the important half: whether the table is
# TRUE. Nothing here asks GitHub who has contributed. The table is a measurement
# somebody took by hand on 2026-09-10 and the check only keeps the copy honest,
# so a collaborator who lands their first commit tomorrow makes both the table
# and this column wrong together and no test will notice. Re-measuring is a
# human job with a date on it. A table row naming a repository that is not a
# member is also ignored rather than reported: membership is `members:` in the
# configuration, and the members cross-check above owns that disagreement.
#
# RETIRES WHEN: the participation test stops gating writes, or a client that can
# ask the forge who has contributed replaces the recorded answer with a measured
# one. At that point the `solo:` column and this check are deleted together.

HUB_POLICY_FILE = "HUB.md"

PARTICIPATION_HEADER_RE = re.compile(r"^\|\s*Repository\s*\|.*\bGrant applies\b")
BACKTICKED_RE = re.compile(r"`([^`]+)`")


def read_hub_participation(path: Path) -> dict:
    """Return {repo: grant} from the participation table, or {} if unreadable.

    `grant` is True for a `yes` cell and False for a `no` cell, bold markers and
    surrounding whitespace stripped. A cell that is neither maps to None, which
    the caller reports rather than guessing at.
    """
    grants: dict = {}
    inside = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if PARTICIPATION_HEADER_RE.match(line):
            inside = True
            continue
        if not inside:
            continue
        if not line.startswith("|"):
            break
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) < 3:
            continue
        if set("".join(cells)) <= set("-: "):
            continue
        verdict = cells[-1].replace("*", "").replace("`", "").strip().lower()
        value = True if verdict == "yes" else False if verdict == "no" else None
        for repo in BACKTICKED_RE.findall(cells[0]):
            grants[repo] = value
    return grants


WORKPAD_DIR = ".hub/workpads"
WORKPAD_LEGACY_FILE = ".hub/workpad.md"


def validate_workpads(root: Path, items: list[Item]) -> list[Problem]:
    """One workpad per item, named for the item. This is hub item B-140's guard.

    Until 2026-09-16 every hand-back wrote `.hub/workpad.md`, one path for the
    whole repository. Two branches that each carried a report collided on it, and
    the resolution was always to discard one, so `main` held only the report of
    whichever hand-back merged last. On 2026-09-15 six branches carried a report
    and four had to be resolved by hand, each resolution costing a CI cycle for a
    file whose two versions were never in conflict about anything --- they were
    reports of different items.

    The failure this checks for is silent: the old path merges, resolves, and
    leaves a plausible file behind, so nothing downstream can tell that a report
    was lost. It is only visible by asking whether the name is the item's.

    *Retires when:* the workpad stops being a file in the work branch --- if a
    hand-back ever records its report somewhere that cannot collide by
    construction, this rule has nothing left to protect.
    """
    problems: list[Problem] = []

    if (root / WORKPAD_LEGACY_FILE).exists():
        problems.append(
            Problem(
                WORKPAD_LEGACY_FILE,
                0,
                "workpad-shared-path",
                "the single shared workpad path is back; HUB.md places the report "
                f"at {WORKPAD_DIR}/<queue-id>.md, one file per item, because two "
                "hand-backs on one path destroy one report per merge (B-140)",
            )
        )

    workpad_dir = root / WORKPAD_DIR
    if not workpad_dir.is_dir():
        return problems

    known = {item.id for item in items}
    for path in sorted(workpad_dir.iterdir(), key=lambda p: p.name):
        if path.name.startswith(".") or not path.is_file():
            continue
        display = f"{WORKPAD_DIR}/{path.name}"
        if path.suffix != ".md":
            problems.append(
                Problem(display, 0, "workpad-name", "not a .md file")
            )
            continue
        if path.stem not in known:
            problems.append(
                Problem(
                    display,
                    0,
                    "workpad-name",
                    f"{path.stem!r} is not an item in {DEFAULT_QUEUE_DIR}/; a workpad is "
                    "named for the item it reports on, so a name that is not an id "
                    "is either a typo or a second report sharing one file",
                )
            )

    return problems


def validate_solo(root: Path) -> list[Problem]:
    config_path = root / QUEUE_CONFIG_FILE
    if not config_path.is_file():
        return []
    rows = read_config_member_rows(config_path)
    if not rows:
        # The members cross-check already reports an unreadable `members:`
        # block under `members-unreadable`. Reporting it twice under two rule
        # names tells a reader there are two faults when there is one.
        return []

    policy_path = root / HUB_POLICY_FILE
    if not policy_path.is_file():
        return [
            Problem(
                QUEUE_CONFIG_FILE,
                0,
                "solo-source-missing",
                f"the `solo:` column copies the participation table in {HUB_POLICY_FILE}, "
                "which is not present, so the copy cannot be checked against its source "
                "and the write authorization it gates cannot be trusted",
            )
        ]

    grants = read_hub_participation(policy_path)
    if not grants:
        return [
            Problem(
                HUB_POLICY_FILE,
                0,
                "solo-unreadable",
                "the participation table could not be read, so the `solo:` column in "
                f"{QUEUE_CONFIG_FILE} cannot be checked against it; a cross-check that "
                "silently finds nothing to compare is worse than no cross-check",
            )
        ]

    problems: list[Problem] = []
    for repo, value in sorted(grants.items()):
        if value is None:
            problems.append(
                Problem(
                    HUB_POLICY_FILE,
                    0,
                    "solo-unreadable",
                    f"the participation table's verdict for {repo!r} is neither yes nor "
                    "no, so what it grants cannot be read",
                )
            )
    if problems:
        return problems

    for row in rows:
        if "solo" in row.duplicates:
            # Stated more than once, so no value was read. That is reported by
            # `validate_member_fields` under its own rule; a `solo-missing` on
            # top of it would tell the reader there are two faults when there
            # is one.
            continue
        raw = row.fields.get("solo")
        if raw is None or raw[0] == "":
            # A bare `solo:` is the key with nothing after it. The `hub` client
            # reads that as the empty string and `member_solo_for_repo` answers
            # no, so nothing is granted either way; it is reported here, on the
            # line that states it, so the file is fixed rather than read as "no
            # key" by this program and "empty value" by the client.
            if raw is None:
                where, detail = row.line, "has no `solo:` key"
            else:
                where, detail = raw[1], (
                    "has a `solo:` key with no value, which the `hub` client reads "
                    "as an empty string and answers no from"
                )
            problems.append(
                Problem(
                    QUEUE_CONFIG_FILE,
                    where,
                    "solo-missing",
                    f"member {row.repo!r} {detail}; every member states whether "
                    "anybody other than Brett has ever contributed to it, because the "
                    "standing write authorization is scoped by that answer and an absent "
                    "answer reads as no scope at all",
                )
            )
            continue
        text, line = raw
        if text not in ("true", "false"):
            problems.append(
                Problem(
                    QUEUE_CONFIG_FILE,
                    line,
                    "solo-type",
                    f"member {row.repo!r} has solo: {text!r}; it must be lowercase true or "
                    "false, because a value that is neither is read by nobody as either",
                )
            )
            continue
        solo = text == "true"
        granted = grants.get(row.repo)
        if granted is None:
            if solo:
                problems.append(
                    Problem(
                        QUEUE_CONFIG_FILE,
                        line,
                        "solo-unsourced",
                        f"member {row.repo!r} claims solo: true but {HUB_POLICY_FILE}'s "
                        "participation table does not list it; a grant that nothing "
                        "measured is a grant nobody made, so measure who has participated, "
                        "add the row there, and only then set this to true",
                    )
                )
            continue
        if solo != granted:
            problems.append(
                Problem(
                    QUEUE_CONFIG_FILE,
                    line,
                    "solo-drift",
                    f"member {row.repo!r} reads solo: {text} here and "
                    f"{'yes' if granted else 'no'} in {HUB_POLICY_FILE}'s participation "
                    "table; the table governs, so correct this line, or re-measure "
                    "participation and change the table first",
                )
            )
    return problems


# --------------------------------------------------------------------------
# The configured-blocks presence check
# --------------------------------------------------------------------------
#
# WHY THIS EXISTS, stated as the defect it fixes rather than as a feature.
#
# Until 2026-09-09 `check` walked the prose files, skipped every file with no
# `hub:generated:` marker, compared what was left, and printed "OK: every
# generated block matches the hub queue". `generated_blocks` in
# `queue/config.yaml` was never read by any code path. With zero markers in the
# repository -- which was the state of the repository on the day the defect was
# found -- it walked nothing, compared nothing, and reported success. A guard
# whose green means nothing is worse than no guard, because a reader who sees it
# pass stops looking.
#
# So a block the configuration declares is checked for being *present* in its
# target file, before anything is compared. A configured block with no marker is
# an error and never a skip. The freshness comparison below then does the rest:
# present and stale fails there, present and current passes.
#
# WHAT IT DOES NOT CHECK: whether the target file is the right place for that
# block, and whether a marker pair that nobody configured should exist. An
# `items:` query written straight into prose is legitimate and unlisted, so an
# unconfigured marker is not reported here.
#
# A missing `queue/config.yaml` disables this check the same way it disables the
# members cross-check, because the fixtures the unit tests build have no
# configuration and a checker that demands one cannot be exercised on them. In
# continuous integration the file's presence is asserted by the workflow's own
# presence step, so a configuration that vanished fails there instead of turning
# this check off quietly.
#
# RETIRES WHEN: `generated_blocks` is deleted from the queue configuration
# because no prose file restates queue state any more, which is the same
# condition that retires the renderer.

CONFIG_BLOCK_RE = re.compile(r"^\s*-\s*block:\s*(\S+)\s*$")
CONFIG_TARGET_RE = re.compile(r"^\s*target:\s*(\S+)\s*$")


def read_config_generated_blocks(path: Path) -> list[tuple[str, str]]:
    """Return the `(block, target)` pairs declared under `generated_blocks:`.

    A declared block with no `target:` comes back with an empty target rather
    than being dropped, so the caller reports it instead of losing it.
    """
    entries: list[list[str]] = []
    inside = False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("generated_blocks:"):
            inside = True
            continue
        if not inside:
            continue
        # The block ends at the next key at column 0. A list item and a comment
        # at column 0 are both still inside it, which is why neither ends it.
        stripped = line.lstrip()
        if line and not line[0].isspace() and not stripped.startswith(("#", "-")):
            break
        match = CONFIG_BLOCK_RE.match(line)
        if match:
            entries.append([match.group(1), ""])
            continue
        match = CONFIG_TARGET_RE.match(line)
        if match and entries:
            entries[-1][1] = match.group(1)
    return [(block, target) for block, target in entries]


def validate_generated_blocks(root: Path) -> list[Problem]:
    config_path = root / QUEUE_CONFIG_FILE
    if not config_path.is_file():
        return []

    text = config_path.read_text(encoding="utf-8")
    entries = read_config_generated_blocks(config_path)
    if not entries:
        return [
            Problem(
                QUEUE_CONFIG_FILE,
                0,
                "generated-blocks-unreadable",
                "no `generated_blocks:` entries could be read, so `check` has "
                "nothing to look for and would report success while guarding "
                "nothing. Declare the blocks, or delete the renderer with them"
                if "generated_blocks:" in text
                else "the configuration declares no `generated_blocks:` key, so "
                "`check` has nothing to look for and would report success while "
                "guarding nothing. Declare the blocks, or delete the renderer",
            )
        ]

    problems: list[Problem] = []
    for block, target in entries:
        if not target:
            problems.append(
                Problem(
                    QUEUE_CONFIG_FILE,
                    0,
                    "generated-block-no-target",
                    f"block {block!r} declares no `target:`, so there is no file to "
                    "check it in",
                )
            )
            continue
        target_path = root / target
        if not target_path.is_file():
            problems.append(
                Problem(
                    target,
                    0,
                    "generated-block-target-missing",
                    f"block {block!r} is declared in {QUEUE_CONFIG_FILE} with target "
                    f"{target}, which does not exist",
                )
            )
            continue
        target_text = target_path.read_text(encoding="utf-8")
        opens = set(OPEN_MARKER_RE.findall(target_text))
        closes = set(CLOSE_MARKER_RE.findall(target_text))
        if block in opens and block in closes:
            continue
        if block in opens or block in closes:
            detail = (
                f"only one half of the marker pair for {block!r} is in {target}; "
                "an opener without its closer delimits nothing"
            )
        else:
            detail = (
                f"block {block!r} is declared in {QUEUE_CONFIG_FILE} with target "
                f"{target}, but {target} carries no `<!-- hub:generated:{block} -->` "
                f"... `<!-- /hub:generated:{block} -->` pair"
            )
        problems.append(
            Problem(
                target,
                0,
                "generated-block-missing",
                detail
                + ". A configured block that is missing is an error, not a skip: "
                "without the marker pair there is nothing to compare and the "
                "freshness check reports success while guarding nothing. Add the "
                f"pair to {target} and run `{RENDER_COMMAND}`, or remove the entry "
                f"from {QUEUE_CONFIG_FILE}",
            )
        )
    return problems


# --------------------------------------------------------------------------
# The port-record cross-check (hub item B-202)
# --------------------------------------------------------------------------

PORT_REGISTER_FILE = "knowledge/parity-deviations.md"
PORT_ROADMAP_FILE = "knowledge/roadmap.md"
# The mirror, and the package it mirrors. A port is owed BY the first TO match
# the second, which is the direction the register's port section records.
MIRROR_REPO = "metasalmonpy"
MIRRORED_REPO = "metasalmon"

MARKDOWN_HEADING_RE = re.compile(r"^(#{1,6})[ \t]+(.*\S)[ \t]*$")
MARKDOWN_FENCE_RE = re.compile(r"^ {0,3}(`{3,}|~{3,})(.*)$")
OWE_WORD_RE = re.compile(r"\bowe[sd]?\b", re.IGNORECASE)
MIRROR_WORD_RE = re.compile(r"\bmirror\b", re.IGNORECASE)
RELEASE_INDEX_TITLE_RE = re.compile(r"^release index\b", re.IGNORECASE)
QUEUE_ID_MENTION_RE = re.compile(r"(?<![\w-])([BSQ]-\d+)(?![\w-])")
# Both forms the passages use, and nothing looser: `**landed 2026-09-16 as
# metasalmonpy #29**` in the roadmap, and `` `B-124` landed as metasalmonpy pull
# request **#29** `` in a register closure paragraph. It needs `metasalmonpy` and
# a pull request number, so the bare word "landed", which the roadmap uses for
# unrelated things, never matches, and neither does an R half's record such as
# B-145's `**landed 2026-09-16 as metasalmon #118**`.
LANDED_RECORD_RE = re.compile(
    r"\blanded\s+(?:(?:on\s+)?\d{4}-\d{2}-\d{2}\s+)?as\s+metasalmonpy\s+"
    r"(?:pull\s+request\s+)?\**#\d+",
    re.IGNORECASE,
)


def markdown_sections(lines: list[str]) -> list[tuple[int, str, int, int]]:
    """Return `(level, title, start, end)` for every ATX heading in `lines`.

    `start` is the heading's index and `end` the index of the next heading of the
    same or a higher level, or `len(lines)`, so a section includes its
    subsections. A `#` inside a fenced code block is not a heading, and neither
    is a wrapped line such as `#146). Those rows`, which has no space after the
    hashes.

    Fences follow CommonMark, and the detail is load-bearing: a backtick fence's
    info string cannot contain a backtick, so a line that merely BEGINS with an
    inline code span is not a fence. `knowledge/roadmap.md` has one, a wrapped
    line that opens with four backticks, a space and a quoted mermaid fence, and
    a detector that toggled on any leading run of backticks hid every heading
    after it, so the mirror's section ran to the end of the file. Found by reading what the rule saw on
    the real tree, not by a failing check. A fence closes on a run of the same
    character at least as long as the one that opened it, with nothing after.
    """
    headings = []
    fence = None
    for index, line in enumerate(lines):
        match = MARKDOWN_FENCE_RE.match(line)
        if fence is not None:
            if match and match.group(1)[0] == fence[0] and len(match.group(1)) >= fence[1] \
                    and not match.group(2).strip():
                fence = None
            continue
        if match and not (match.group(1)[0] == "`" and "`" in match.group(2)):
            fence = (match.group(1)[0], len(match.group(1)))
            continue
        match = MARKDOWN_HEADING_RE.match(line)
        if match:
            headings.append((index, len(match.group(1)), match.group(2)))
    sections = []
    for position, (index, level, title) in enumerate(headings):
        end = next(
            (later for later, later_level, _ in headings[position + 1 :] if later_level <= level),
            len(lines),
        )
        sections.append((level, title, index, end))
    return sections


def port_passage_spans(display: str, lines: list[str]) -> list[tuple[int, int]]:
    """The line spans of the passage in `display` that records what the mirror owes.

    FOUND BY WHAT IT IS, NEVER BY WHAT THIS RELEASE CALLS IT. On 2026-09-16 the
    register's section was headed "What metasalmon 0.5.0 owes the mirror
    (2026-08-25)", and the next release renames it. A literal match would then
    find no section and pass while a new port sat described as owed, which is
    the silent green this check exists to remove. So the register's passage is
    every section whose heading says both "owe" (owes, owed) and "mirror", and
    the roadmap's is every subsection of the section headed "Release index"
    whose heading names the mirror. Finding none is a problem the caller
    reports, never an empty passage.
    """
    sections = markdown_sections(lines)
    if display == PORT_REGISTER_FILE:
        spans = [
            (start, end)
            for _, title, start, end in sections
            if OWE_WORD_RE.search(title) and MIRROR_WORD_RE.search(title)
        ]
    else:
        spans = [
            (start, end)
            for parent_level, parent_title, parent_start, parent_end in sections
            if RELEASE_INDEX_TITLE_RE.match(parent_title)
            for level, title, start, end in sections
            if parent_start < start < parent_end
            and level > parent_level
            and MIRROR_WORD_RE.search(title)
        ]
    # A matching subsection of a matching section is already inside it.
    outermost: list[tuple[int, int]] = []
    for start, end in sorted(spans):
        if not outermost or start >= outermost[-1][1]:
            outermost.append((start, end))
    return outermost


def port_passage_facts(lines, spans, anchors):
    """Read the passage: which queue ids it names, and which landed records it holds.

    Returns `(named, records)`. `named` maps every queue id mentioned to the lines
    that mention it, in order. `records` lists `(owner, line, text)` for every landed
    record, where `owner` is the nearest `metasalmonpy` queue id BEFORE the
    record IN THE SAME PARAGRAPH, or None when there is none.

    Why the owner is found that way: an R half or a blocker usually sits between
    a port and its record ("**B-124**, blocked by B-49 -- **landed ...**"), so
    only a mirror-side id can own a record, and the paragraph bounds the search
    so a record can never be credited to a port from the entry above it.
    """
    named: dict[str, list[int]] = {}
    records: list[tuple[str | None, int, str]] = []
    for start, end in spans:
        paragraph: list[tuple[int, str]] = []
        for number in range(start, end + 1):
            line = lines[number] if number < end else ""
            if line.strip():
                paragraph.append((number + 1, line))
                continue
            if not paragraph:
                continue
            text, line_at = "", []
            for line_number, content in paragraph:
                line_at.append((len(text), line_number))
                text += content + "\n"
            events = [(m.start(), m.group(1), None) for m in QUEUE_ID_MENTION_RE.finditer(text)]
            events += [
                (m.start(), None, " ".join(m.group(0).split()))
                for m in LANDED_RECORD_RE.finditer(text)
            ]
            owner = None
            for offset, queue_id, record in sorted(events, key=lambda event: event[0]):
                where = max(n for o, n in line_at if o <= offset)
                if queue_id is not None:
                    seen = named.setdefault(queue_id, [])
                    if where not in seen:
                        seen.append(where)
                    if queue_id in anchors:
                        owner = queue_id
                else:
                    records.append((owner, where, record))
            paragraph = []
    return named, records


PORT_PAIR_EXEMPTIONS = {
    "B-179": {
        "present": PORT_ROADMAP_FILE,
        "absent": PORT_REGISTER_FILE,
        "reason": "The sidecar divergence and its landing are recorded in register row 53, outside the port section.",
        "retires_when": "B-179 is also named in the register's port section, or that row is moved into the port section.",
    },
}


def validate_port_pair_presence(root: Path, items: list[Item]) -> list[Problem]:
    """B-396: a dependency-linked mirror port named in one passage needs both.

    The existing record validator diagnoses missing files/sections; this check
    compares names only after both passages can be read. Neither landing truth
    nor dependency-free port classification is its subject (the latter is
    B-394). No title/prose phrase classification is introduced.

    RETIRES WHEN both passages render their port inventory from the same
    structured source, and the rendering check proves they contain that source.
    Every exception records its direction, reason and retirement above.
    """
    by_id = {item.id: item for item in items}
    anchors = {item.id for item in items if item.raw.get("repo") == MIRROR_REPO}
    ports = {
        item_id for item_id in anchors
        if isinstance(by_id[item_id].raw.get("blocked_by"), list)
        and any(blocker in by_id and by_id[blocker].raw.get("repo") == MIRRORED_REPO
                for blocker in by_id[item_id].raw["blocked_by"])
    }
    if not ports:
        return []
    names = {}
    for display in (PORT_REGISTER_FILE, PORT_ROADMAP_FILE):
        path = root / display
        if not path.is_file():
            return []  # validate_port_records emits port-passage-missing.
        lines = path.read_text(encoding="utf-8").splitlines()
        spans = port_passage_spans(display, lines)
        if not spans:
            return []  # The same existing missing-passage diagnostic applies.
        names[display], _ = port_passage_facts(lines, spans, anchors)

    problems = []
    for item_id in sorted(ports):
        present = [display for display in names if item_id in names[display]]
        if len(present) != 1:
            continue
        source = present[0]
        missing = next(display for display in names if display != source)
        exemption = PORT_PAIR_EXEMPTIONS.get(item_id, {})
        if (exemption.get("present") == source and exemption.get("absent") == missing
                and exemption.get("reason", "").strip() and exemption.get("retires_when", "").strip()):
            continue
        problems.append(Problem(
            source, names[source][item_id][0], "port-pair-missing",
            f"{item_id} is a mirror port named here but not in {missing}'s mirror debt passage. "
            "Record it in both passages in the same change, or give the intentional "
            "exception a scoped reason and retirement in PORT_PAIR_EXEMPTIONS",
        ))
    return problems


def validate_port_records(root: Path, items: list[Item]) -> list[Problem]:
    """A port the queue calls done must not still read as owed. Hub item B-202.

    WHY THIS EXISTS. A port item reached `done` while the parity register or the
    roadmap's release index still described its port as owed FIVE times on
    2026-09-16: B-115, B-144, B-153, B-124 and B-165, the last on the branch that
    filed this check's own item. The register's rule -- "a catch-up window
    changes in both places in the same change" -- was written down at the third
    and broken at the fourth by an agent who had read it. A written state is a
    claim about a tree that moves, so the fix is mechanical or nothing.

    WHAT IT CHECKS. Two passages: the register's port section in
    `knowledge/parity-deviations.md`, and the mirror's section of the release
    index in `knowledge/roadmap.md`, each found as `port_passage_spans` says.
    Within each, separately:

      * a PORT the passage names whose item is `done` must have a landed record
        in that passage (`port-landed-unrecorded`);
      * a landed record whose owner's item is NOT `done` is refused
        (`port-landed-early`), because the prose is then ahead of the queue;
      * a landed record with no owner is refused (`port-landed-orphan`),
        because nothing can check it against the queue.

    WHAT A PORT IS: a queue item whose `repo` is metasalmonpy and which either
    names a metasalmon blocker or is named in either debt passage. B-394 found
    B-234 was filed with an empty `blocked_by`, so the dependency-only rule
    silently stopped checking it. Dependency fields record sequencing, not
    whether a passage owes a landing record. Read ids and queue repositories;
    do not guess the role from phrases in the title or surrounding prose.
    Blockers and R halves remain excluded by their repository. Historical
    mirror ports mentioned in these passages also need their landed records.

    WHAT A LANDED RECORD IS: `LANDED_RECORD_RE`, written after the port's own id
    in the same paragraph. In the register that is the closure paragraph the
    ports use, "**This one is closed.** `B-NNN` landed as metasalmonpy pull
    request **#NN** ..."; in the roadmap it is "... `B-NNN`, which **landed
    <date> as metasalmonpy #NN**, `sha`.". Either form passes in either file.

    WHAT IT DOES NOT CHECK, because a guard whose claimed scope exceeds its
    real scope is worse than no guard:

      * whether the record is TRUE. It catches the shape, as
        `check-parity-registers.py` does, not the substance: a closure paragraph
        naming the wrong pull request, sha or date passes.
      * whether a port named in one passage is named in the other. B-396's
        validate_port_pair_presence checks that independently.
      * the ORDER of a record and its port's mentions. Any record for a port
        counts for every mention of it in the passage, and a file's matching
        sections are read as one passage, so a debt paragraph written below its
        own closure passes. Tying a record to one entry would need the prose's
        wording to tell a debt from a citation. Measured 2026-09-25, 13 mentions
        of done ports follow their port's last record in these passages, and
        every one is a citation ("B-125 one entry above"). A done item is never
        re-opened in place, so a new debt gets a new id, which this rule reads.
      * a debt the passage describes without naming its item's id. The rule
        reads ids, so an entry that says "it is owed there as a port" and names
        nothing is invisible to it.
      * mirror work with no metasalmon blocker that neither passage names.
        Neither passage makes a claim about that item, so there is nothing
        to check. R-side follow-ups remain outside the mirror-port rule.
      * queue state that is itself wrong. The queue is the authority here, so
        an item left in `review` after its pull request merged reads as owed
        and passes.

    A queue with no dependency-linked port and no mirror id in either passage
    needs no register. Otherwise both passages are required; a missing file
    or section is `port-passage-missing`, never a silent skip.

    RETIRES WHEN: a port's landed record stops being hand-written prose -- for
    instance when the item records its pull request and both passages render
    the record as a generated block -- at which point `check` covers it and
    this rule is deleted with its tests.
    """
    by_id = {item.id: item for item in items}
    anchors = {item.id for item in items if item.raw.get("repo") == MIRROR_REPO}
    ports: dict[str, list[str]] = {}
    for item_id in sorted(anchors):
        blocked_by = by_id[item_id].raw.get("blocked_by")
        if not isinstance(blocked_by, list):
            continue
        halves = [b for b in blocked_by if b in by_id and by_id[b].raw.get("repo") == MIRRORED_REPO]
        if halves:
            ports[item_id] = halves
    # Discover named mirror ports before deciding whether these passages are
    # required. The same parsed facts then drive validation below. An unrelated
    # fixture with no port still needs no documentation scaffold.
    passages = {}
    for display in (PORT_REGISTER_FILE, PORT_ROADMAP_FILE):
        path = root / display
        if path.is_file():
            lines = path.read_text(encoding="utf-8").splitlines()
            spans = port_passage_spans(display, lines)
            named, records = port_passage_facts(lines, spans, anchors)
            passages[display] = (spans, named, records)
            for item_id in named.keys() & anchors:
                ports.setdefault(item_id, [])
    if not ports:
        return []

    problems: list[Problem] = []
    for display in (PORT_REGISTER_FILE, PORT_ROADMAP_FILE):
        path = root / display
        what = (
            "a section whose heading says what metasalmon owes the mirror"
            if display == PORT_REGISTER_FILE
            else "a subsection of the release index whose heading names the mirror"
        )
        if not path.is_file():
            problems.append(
                Problem(
                    display,
                    0,
                    "port-passage-missing",
                    f"the queue holds {len(ports)} port item(s), and {display}, which "
                    f"must carry {what}, does not exist; with no passage to read, "
                    "a port marked done while its record still says owed would pass",
                )
            )
            continue
        spans, named, records = passages[display]
        if not spans:
            problems.append(
                Problem(
                    display,
                    0,
                    "port-passage-missing",
                    f"no {what} was found, so there is nothing to check the "
                    f"{len(ports)} port item(s) in the queue against. It is found "
                    "by what it says rather than by a version, so a renamed heading "
                    "keeps working while it still says so; if it no longer does, "
                    "fix the heading or `port_passage_spans`, never this problem",
                )
            )
            continue
        owned = {owner for owner, _, _ in records if owner is not None}
        for item_id, mentions in named.items():
            if item_id in ports and by_id[item_id].state == "done" and item_id not in owned:
                problems.append(
                    Problem(
                        display,
                        mentions[0],
                        "port-landed-unrecorded",
                        f"{item_id} is a {MIRROR_REPO} port"
                        + (f" (the {MIRROR_REPO} half of {', '.join(ports[item_id])})"
                           if ports[item_id] else " named in the mirror debt passages")
                        + " and its item is done, but this "
                        "passage has no landed record for it, so it still reads as "
                        f"owed (it is named at line(s) {', '.join(map(str, mentions))}). "
                        "Add one after the id, in the same paragraph: "
                        f"`**This one is closed.** `{item_id}` landed as metasalmonpy "
                        "pull request **#N** ...` or `**landed <date> as metasalmonpy "
                        "#N**`. Both passages change in the same change",
                    )
                )
        for owner, line, record in records:
            if owner is None:
                problems.append(
                    Problem(
                        display,
                        line,
                        "port-landed-orphan",
                        f"the landed record {record!r} follows no {MIRROR_REPO} queue "
                        "id in its paragraph, so it cannot be checked against the "
                        "queue; name the port's id before it, in the same paragraph",
                    )
                )
            elif by_id[owner].state != "done":
                problems.append(
                    Problem(
                        display,
                        line,
                        "port-landed-early",
                        f"the landed record {record!r} belongs to {owner}, the nearest "
                        f"{MIRROR_REPO} id before it in its paragraph, and {owner} is "
                        f"in state {by_id[owner].state!r}, not done. Move the item to "
                        "done in the same change, or, if the record is another "
                        "port's, name that port's id before it",
                    )
                )
    return problems


# --------------------------------------------------------------------------
# Prose files
# --------------------------------------------------------------------------

_PROSE_LIST_MARKER = r"(?:[-*+]|\d+[.)])[ \t]+"
_PROSE_DECORATION = r"(?:\*\*|`)?"
_PROSE_STATE = _PROSE_DECORATION + "(?:" + "|".join(map(re.escape, STATES)) + r")\b" + _PROSE_DECORATION
_PROSE_ID = _PROSE_DECORATION + r"[BSQ]-\d+\b" + _PROSE_DECORATION
# Headings and thematic breaks end a Markdown block without requiring a
# blank line. Keep this bounded syntax separate from historical line wraps.
_PROSE_BLOCK_END_PATTERN = (
    r"^ {0,3}(?:#{1,6}(?:[ \t]+|$).*|(?:=+|-+)[ \t]*"
    r"|(?:\*[ \t]*){3,}|(?:_[ \t]*){3,}|(?:-[ \t]*){3,})\r?$"
)
_PROSE_BLOCK_END_RE = re.compile(_PROSE_BLOCK_END_PATTERN)
QUEUE_FACT_SENTENCE_RE = re.compile(
    r"^[ \t]*(?:" + _PROSE_LIST_MARKER + r")?" + _PROSE_DECORATION + r"(?P<id>[BSQ]-\d+)"
    + _PROSE_DECORATION + r"\s+(?:"
    + r"(?:is\s+(?:currently\s+)?|currently\s+is\s+)(?:"
    + _PROSE_STATE + "|" + _PROSE_DECORATION + r"(?:not\s+)?claimable\b" + _PROSE_DECORATION
    + r"|blocked\s+(?:on|by)\s+" + _PROSE_ID
    + r"(?:\s*(?:,\s*(?:and\s+)?|and\s+)" + _PROSE_ID + r")*)"
    + r"|has\s+(?:" + _PROSE_DECORATION + r"state" + _PROSE_DECORATION + r"\s*:\s*" + _PROSE_STATE
    + "|" + _PROSE_DECORATION + r"claimable" + _PROSE_DECORATION + r"\s*:\s*"
    + _PROSE_DECORATION + r"(?:true|false)\b" + _PROSE_DECORATION
    + "|" + _PROSE_DECORATION + r"blocked_by" + _PROSE_DECORATION + r"\s*:\s*\[[^\]\n]*\]))"
    + r"(?=[ \t]*(?:[.!]|\Z|\r?\n(?:[ \t]*\r?\n|[ \t]*" + _PROSE_LIST_MARKER
    + "|" + _PROSE_BLOCK_END_PATTERN + r"|\Z)))",
    re.MULTILINE | re.IGNORECASE,
)


def visible_prose(text: str) -> str:
    """`text` with generated blocks and fenced code blanked, newlines kept.

    Shared by the two prose rules. A generated block has its own freshness check
    and a fenced example describes syntax rather than current fact, so neither
    is read as prose; every newline survives so a reported line number is the
    line in the file.
    """
    text = BLOCK_RE.sub(lambda m: "\n" * m.group(0).count("\n"), text)
    fence = None
    visible = []
    for line in text.splitlines(keepends=True):
        marker = MARKDOWN_FENCE_RE.match(line.rstrip("\r\n"))
        if fence is not None:
            if marker and marker.group(1)[0] == fence[0] and len(marker.group(1)) >= fence[1] \
                    and not marker.group(2).strip():
                fence = None
            visible.append("\n" if line.endswith("\n") else "")
        elif marker and not (marker.group(1)[0] == "`" and "`" in marker.group(2)):
            fence = (marker.group(1)[0], len(marker.group(1)))
            visible.append("\n" if line.endswith("\n") else "")
        else:
            visible.append(line)
    return "".join(visible)


def validate_queue_facts_in_prose(root: Path, items: list[Item]) -> list[Problem]:
    """B-209's limited grammar, declared first in queue/README.md.

    Only paragraph/list starts asserting known item state, claimable
    or blocked_by are recognized. No general natural-language scope is claimed.
    Generated blocks retain their existing freshness check; fenced examples
    describe syntax rather than current planning state. No per-file exemption.
    RETIRES WHEN downstream prose no longer owns queue facts, or a structured
    successor renderer makes this syntax guard unnecessary.
    """
    known = {item.id for item in items}
    problems = []
    for path in find_prose_files(root, DEFAULT_PROSE_ROOTS):
        prose = visible_prose(path.read_text(encoding="utf-8"))
        # A wrapped historical sentence can begin its SECOND line with an id
        # (backlog.md's export-of-349a443 example). A physical line is not a
        # standalone assertion. Restrict reach to paragraph/list starts.
        starts, offset, at_start = set(), 0, True
        for line in prose.splitlines(keepends=True):
            if at_start or re.match(r"^[ \t]*" + _PROSE_LIST_MARKER, line):
                starts.add(offset)
            at_start = not line.strip() or bool(_PROSE_BLOCK_END_RE.match(line.rstrip("\r\n")))
            offset += len(line)
        for match in QUEUE_FACT_SENTENCE_RE.finditer(prose):
            line_start = prose.rfind("\n", 0, match.start("id")) + 1
            if line_start not in starts:
                continue
            item_id = match.group("id").upper()
            if item_id in known:
                problems.append(Problem(
                    relative(path, root), prose.count("\n", 0, match.start("id")) + 1,
                    "queue-fact-in-prose",
                    f"{item_id} has a standalone current queue assertion here. "
                    "Link to its item or use the existing generated item block; "
                    "the item owns state, claimable and blocked_by, even when this copy agrees today",
                ))
    return problems


# --------------------------------------------------------------------------
# A member count written by hand (retro of pull request #286, 2026-11-24)
# --------------------------------------------------------------------------
#
# WHAT THIS GUARDS. Admitting the tenth member took three review rounds, and
# every important finding was one defect: the member count, or the member list,
# stated by hand in about ten places with one copy left stale. The count and the
# list are now generated from `members:` in the queue configuration. This rule
# keeps a hand-written count from growing back in the bundle.
#
# WHAT IT RECOGNIZES: a cardinal from two upward, as a word or in digits,
# written directly before a member noun, or before "repositories" when the
# phrase names the hub or the ecosystem. These are the shapes the copies took:
#
#     the ten-repo salmon data ecosystem       ten repositories, one hub
#     **ten** member repositories              five of the ten members
#     the ten rows in the domain card          the ten repositories in the ecosystem
#
# It flags a subset count ("two members that do not") as well as the total,
# because a subset of the list is derived from the list and goes stale the same
# way.
#
# WHAT IT DOES NOT SEE, so that green is not read as more than it is:
#   * an ordinal. "The tenth member, admitted 2026-11-24" records admission
#     order, which does not change, and is left alone;
#   * a count in any other wording: "is ten now", "it is ten since", "nine of
#     them", or a list of names. Those remain review subjects;
#   * text in double quotes, which is how the bundle quotes a former sentence
#     ("eight sections for seven members") when it records a correction;
#   * a file whose name carries a date, such as every execplan under
#     `knowledge/plans/`, because a dated record is history by construction;
#   * anything outside `knowledge/`, `AGENTS.md` and `HUB.md`. `README.md`,
#     `NEWS.md` and the other prose roots are not read. `AGENTS.md` and `HUB.md`
#     joined on 2026-11-26, after #290 removed their hand-kept member lists;
#     neither held a count the rule matches then.
#
# "Members" meaning people would be a false positive; on the tree this rule was
# written against, after the copies were removed, it reports nothing at all, and
# before they were removed it reported twelve, each a present-tense count. Reword
# a false positive ("eight people") rather than exempting a file.
#
# RETIRES WHEN: membership stops being a list in `queue/config.yaml`, or the
# bundle's prose is generated rather than hand-written.

MEMBER_COUNT_PROSE_ROOTS = ("knowledge", "AGENTS.md", "HUB.md")
DATED_FILE_NAME_RE = re.compile(r"\d{4}-\d{2}-\d{2}")
_MC_SPACE = r"(?:[ \t]*\n[ \t]*|[ \t]+)"  # one gap, never across a blank line
_MC_DECORATION = r"(?:\*\*|\*|_|`)?"
_MC_COUNT = (
    _MC_DECORATION + r"(?P<count>" + "|".join(NUMBER_WORDS[2:]) + r"|\d+)" + _MC_DECORATION
)
MEMBER_COUNT_PROSE_RE = re.compile(
    r"(?<![\w.\-#/])" + _MC_COUNT + r"(?:"
    # ten members, ten member repositories, eight hub member repositories
    + _MC_SPACE + r"(?:hub" + _MC_SPACE + r")?member(?:s\b|" + _MC_SPACE
    + r"repositor(?:y|ies)\b|" + _MC_SPACE + r"repos?\b)"
    # ten-repo salmon data ecosystem, ten-repository ecosystem, ten repositories, one hub
    + r"|(?:-|" + _MC_SPACE + r")repo(?:s|sitory|sitories)?,?" + _MC_SPACE
    + r"(?:one" + _MC_SPACE + r"hub\b|(?:salmon" + _MC_SPACE + r"data" + _MC_SPACE
    + r")?ecosystem\b)"
    # the ten rows in the domain card, the ten repositories in the ecosystem
    + r"|" + _MC_SPACE + r"(?:rows|repositories|repos)" + _MC_SPACE + r"in" + _MC_SPACE
    + r"the" + _MC_SPACE + r"\[?(?:ecosystem|hub|domain|allowlist)\b"
    + r")",
    re.IGNORECASE,
)
# A double-quoted span inside one paragraph, straight or curly.
QUOTED_SPAN_RE = re.compile(
    r"\"[^\"\n]*(?:\n(?![ \t]*\n)[^\"\n]*)*\"|“[^”\n]*(?:\n(?![ \t]*\n)[^”\n]*)*”"
)


def _blank(match: re.Match) -> str:
    return "".join("\n" if char == "\n" else " " for char in match.group(0))


def unquoted_visible_prose(text: str) -> str:
    """`visible_prose` with every double-quoted span blanked as well.

    A double-quoted span is how the bundle quotes a former sentence when it
    records a correction, so it states nothing current. Front matter is YAML,
    where the double quotes delimit the value rather than quoting anyone, so the
    quote exemption starts after it.
    """
    prose = visible_prose(text)
    body_start = 0
    if prose.startswith("---\n"):
        end = prose.find("\n---", 4)
        if end != -1:
            body_start = end + 4
    return prose[:body_start] + QUOTED_SPAN_RE.sub(_blank, prose[body_start:])


def validate_member_count_in_prose(root: Path) -> list[Problem]:
    """Fail on a hand-written member count in the bundle; see the comment above."""
    problems = []
    for path in find_prose_files(root, MEMBER_COUNT_PROSE_ROOTS):
        if DATED_FILE_NAME_RE.search(path.name):
            continue
        prose = unquoted_visible_prose(path.read_text(encoding="utf-8"))
        for match in MEMBER_COUNT_PROSE_RE.finditer(prose):
            phrase = " ".join(match.group(0).split())
            problems.append(Problem(
                relative(path, root), prose.count("\n", 0, match.start()) + 1,
                "member-count-in-prose",
                f"{phrase!r} states a member count by hand. The count and the list "
                f"are generated from `members:` in {QUEUE_CONFIG_FILE} into "
                f"{DOMAIN_CARD_FILE}; point at that list instead of stating a "
                "number, or, for a dated record, quote the former wording",
            ))
    return problems


# --------------------------------------------------------------------------
# Which SDP tag a package pins, written by hand (Brett, 2026-12-12)
# --------------------------------------------------------------------------
#
# WHAT THIS GUARDS. When metasalmon pull request 295 and metasalmonpy pull
# request 126 moved both pins to `sdp-0.3.3`, the fact "which SDP tag each
# package pins and vendors" was stated by hand in the release index, in register
# row 38 and in the port passages, and review found the stale copies one at a
# time. The fact is now the generated `sdp-pins` block (scripts/hub_sdp_pins.py)
# in the release index. This rule keeps a hand-written copy from growing back.
#
# WHAT IT RECOGNIZES, one sentence at a time: a present-tense pin or vendor
# verb (pins, pin, vendors, vendor, re-vendors, names, name, is or are pinned
# to) directly governing an `sdp-X.Y.Z` tag, with at most three of `the`,
# `its`, `their`, `a`, `same`, `upstream`, `release`, `spec` between them:
#
#     metasalmon pins the `sdp-0.3.3` tag     Both packages pin `sdp-0.3.3`
#     Vendors **sdp-0.3.3** since B-443       SDP_SPEC_TAG ... still name `sdp-0.3.2`
#
# A sentence ends at a blank line, a table-cell bar, or `.`, `!` or `?` before
# whitespace.
#
# WHAT COUNTS AS HISTORY, and passes:
#   * a sentence carrying an ISO date (YYYY-MM-DD) outside any bracket below;
#   * anything inside an `[amended ...]` or `[corrected ...]` bracket;
#   * an era closed at both ends by an era marker: `from <end> to <end>` (or
#     `until`), where each end is a date, a version, an `sdp-` tag or a queue
#     item, as in "from B-198 to B-443";
#   * a verb after `to` or a modal ("must pin", "will vendor"), which asserts
#     nothing about now;
#   * a verb whose subject is a queue item ("B-199 pins `sdp-0.3.2`"), which
#     describes what a change does rather than the state.
#
# A bare `since <item>` or `until <item>` is NOT history, although the brief
# that asked for this rule listed both. "Vendors sdp-0.3.3 since B-443" opens
# an era without closing it, and "pins and vendors sdp-0.3.2 until B-444" closes
# it on an item that may not have landed, so each still states the present:
# the first is the shape the release index's metasalmon row had, and the second
# is the exact sentence the spec row carried after B-444 landed (claude-review
# of pull request #300). A `since` or `until` with a date passes on the date. A
# `from ... to ...` whose ends are not eras ("re-vendors every file from it to
# `inst/extdata/`") is not one either.
#
# WHAT IT DOES NOT SEE, so that green is not read as more than it is:
#   * a pin stated without its tag beside the verb ("both defaults name the
#     same release tag", "B-444 moves them");
#   * a past-tense verb ("pinned `sdp-0.3.3`"), read as history even when the
#     writer meant the present;
#   * double-quoted text, fenced code, generated blocks, files whose names
#     carry a date, and anything outside `knowledge/`, `AGENTS.md` and `HUB.md`;
#   * the same fact in another repository, such as row 38 of metasalmonpy's
#     `PARITY.md`;
#   * a `from <item> to <item>` era whose closing item has not landed, which
#     passes like a landed one.
#
# On the tree it was written against it reported nine sentences, each a
# present-tense pin claim that had gone or would go stale, and every one was
# reworded or dated in the same change, so it needs no baseline.
#
# RETIRES WHEN: the `sdp-pins` block retires (see scripts/hub_sdp_pins.py).

SDP_PIN_PROSE_ROOTS = MEMBER_COUNT_PROSE_ROOTS
_SDP_PIN_VERB = (
    r"(?:re-?vendors?|vendors?|pins?|names?|(?:is|are)" + _MC_SPACE
    + r"(?:now" + _MC_SPACE + r")?pinned" + _MC_SPACE + r"(?:to|at))"
)
SDP_PIN_CLAIM_RE = re.compile(
    r"(?<![\w-])" + _SDP_PIN_VERB
    + r"(?:(?:[ \t]*,|" + _MC_SPACE + r"(?:and|or))" + _MC_SPACE + _SDP_PIN_VERB + r")?"
    + r"(?:" + _MC_SPACE + r"(?:the|its|their|a|same|upstream|release|spec)){0,3}"
    + _MC_SPACE + r"[*_`]*sdp-\d+\.\d+\.\d+\b[*_`]*",
    re.IGNORECASE,
)
SENTENCE_BOUNDARY_RE = re.compile(
    r"\n[ \t]*\n|\||(?<!\be\.g)(?<!\bi\.e)(?<!\betc)(?<!\bcf)(?<!\bvs)[.!?][*_)`]*(?=\s|$)"
)
ISO_DATE_RE = re.compile(r"(?<!\d)\d{4}-\d{2}-\d{2}(?!\d)")
_ERA_END = (
    r"(?:the" + _MC_SPACE + r")?[*_`]*(?:\d{4}-\d{2}-\d{2}|sdp-\d+\.\d+\.\d+"
    r"|v?\d+\.\d+(?:\.\d+)?|[BSQ]-\d+)\b"
)
CLOSED_ERA_RE = re.compile(
    r"\bfrom" + _MC_SPACE + _ERA_END + r".{0,160}?\b(?:to|until|till)" + _MC_SPACE + _ERA_END,
    re.IGNORECASE | re.DOTALL,
)
NOT_A_PRESENT_CLAIM_RE = re.compile(
    r"(?:(?<![\w-])(?:to|must|should|shall|will|would|could|can|may|might)"
    r"|(?<![\w-])[BSQ]-\d+[*_`]*)"
    + r"(?:" + _MC_SPACE + r"(?:now|also|still|then|only|first))?" + _MC_SPACE + r"$",
    re.IGNORECASE,
)
HISTORY_BRACKET_RE = re.compile(r"\[(?:amended|corrected)\b", re.IGNORECASE)
BLANK_LINE_RE = re.compile(r"\n[ \t]*\n")


def blank_history_brackets(text: str) -> str:
    """`text` with each `[amended ...]` and `[corrected ...]` bracket blanked.

    The bracket is matched to its own closing `]`, counting nested brackets such
    as a Markdown link, and never across a blank line; one that does not close
    inside its paragraph is left as it is. Newlines survive, so line numbers do.
    """
    out = list(text)
    position = 0
    while True:
        opening = HISTORY_BRACKET_RE.search(text, position)
        if opening is None:
            return "".join(out)
        depth, end = 0, None
        for index in range(opening.start(), len(text)):
            char = text[index]
            if char == "[":
                depth += 1
            elif char == "]":
                depth -= 1
                if depth == 0:
                    end = index
                    break
            elif char == "\n" and BLANK_LINE_RE.match(text, index):
                break
        if end is None:
            position = opening.end()
            continue
        for index in range(opening.start(), end + 1):
            if out[index] != "\n":
                out[index] = " "
        position = end + 1


def validate_sdp_pin_in_prose(root: Path) -> list[Problem]:
    """Fail on a present-tense SDP pin claim outside its block; see the comment above."""
    problems = []
    for path in find_prose_files(root, SDP_PIN_PROSE_ROOTS):
        if DATED_FILE_NAME_RE.search(path.name):
            continue
        prose = blank_history_brackets(unquoted_visible_prose(path.read_text(encoding="utf-8")))
        bounds = [m.end() for m in SENTENCE_BOUNDARY_RE.finditer(prose)]
        for match in SDP_PIN_CLAIM_RE.finditer(prose):
            after_start = bisect.bisect_right(bounds, match.start())
            start = bounds[after_start - 1] if after_start else 0
            after_end = bisect.bisect_left(bounds, match.end())
            end = bounds[after_end] if after_end < len(bounds) else len(prose)
            sentence = prose[start:end]
            if (
                ISO_DATE_RE.search(sentence)
                or CLOSED_ERA_RE.search(sentence)
                or NOT_A_PRESENT_CLAIM_RE.search(prose[start:match.start()])
            ):
                continue
            phrase = " ".join(match.group(0).split())
            problems.append(Problem(
                relative(path, root), prose.count("\n", 0, match.start()) + 1,
                "sdp-pin-in-prose",
                f"{phrase!r} states which SDP tag a package pins, in the present tense. "
                "That fact is generated from the two bundle manifests into the `sdp-pins` "
                "block of knowledge/roadmap.md (`python3 scripts/hub_sdp_pins.py render`); "
                "point at that block, or write dated history: a date in the sentence, an "
                "`[amended YYYY-MM-DD: ...]` bracket, or a closed era (`until ...`, "
                "`from ... to ...`)",
            ))
    return problems


# --------------------------------------------------------------------------
# "The development version after <version>" (Brett, 2026-12-12)
# --------------------------------------------------------------------------
#
# WHAT THIS GUARDS. A port passage dated 2026-12-07 opened "The development
# version after 0.6.1 adds to what the port owes", and 0.6.2 then shipped
# without the change, so the phrase named a release the change was not in. The
# phrase forecasts which release carries a change, and only the release can
# say. A change's release is named by its item id and left to `NEWS.md`'s
# development heading, which `scripts/check-changelog-window.py` already keeps
# honest.
#
# WHY A COUNT AND NOT A HISTORY TEST. Every occurrence on 2026-12-12 sat in a
# dated sentence, including the one that went wrong, so no history test can
# tell a correct use from that one. A date exemption would pass the defect, and
# no exemption flags every dated record in the port passages. So today's
# occurrences are counted per file in `DEV_VERSION_AFTER_BASELINE_FILE` and the
# count may only fall: lint fails on a file over its count, on one under it
# (lower the line), and on a line for a file that no longer has any.
#
# WHAT IT DOES NOT SEE: a new occurrence added in the same change that removes
# an old one from the same file, which leaves the count unchanged; the phrase
# in double quotes, fenced code, a generated block, an amended or corrected
# bracket, or a file whose name carries a date; and anything outside
# `knowledge/`, `AGENTS.md` and `HUB.md`.
#
# RETIRES WHEN: the baseline is empty. The file and its exemption go then, and
# the phrase stays refused.

DEV_VERSION_AFTER_BASELINE_FILE = "scripts/hub-dev-version-after-baseline.txt"
DEV_VERSION_AFTER_RE = re.compile(
    r"development" + _MC_SPACE + r"version" + _MC_SPACE + r"after" + _MC_SPACE
    + r"[*_`]*v?\d+\.\d+(?:\.\d+)?\b",
    re.IGNORECASE,
)
_BASELINE_COUNT_LINE_RE = re.compile(r"^(?P<path>\S+)[ \t]+(?P<count>\d+)$")


def read_dev_version_after_baseline(root: Path) -> tuple[dict | None, list[Problem]]:
    """Return ({path: (count, line)}, problems) from the per-file count baseline.

    None when the file is missing or a line is malformed, because a count that
    cannot be read allows nothing reliably.
    """
    path = root / DEV_VERSION_AFTER_BASELINE_FILE
    if not path.is_file():
        return None, [Problem(
            DEV_VERSION_AFTER_BASELINE_FILE, 0, "dev-version-after-baseline-unreadable",
            "the file is missing, so lint cannot tell which occurrences of \"the "
            "development version after <version>\" predate the rule. Restore it; there "
            "is deliberately no default",
        )]
    listed: dict[str, tuple[int, int]] = {}
    problems: list[Problem] = []
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        text = line.strip()
        if not text or text.startswith("#"):
            continue
        match = _BASELINE_COUNT_LINE_RE.match(text)
        if not match:
            problems.append(Problem(
                DEV_VERSION_AFTER_BASELINE_FILE, number, "dev-version-after-baseline-unreadable",
                f"{text!r} is not `<path> <count>`; each line that is neither blank nor a "
                "`#` comment is one file and its count",
            ))
            continue
        if match.group("path") in listed:
            problems.append(Problem(
                DEV_VERSION_AFTER_BASELINE_FILE, number, "dev-version-after-baseline-stale",
                f"{match.group('path')} is listed again (first at line "
                f"{listed[match.group('path')][1]}); keep one line",
            ))
            continue
        listed[match.group("path")] = (int(match.group("count")), number)
    if any(p.rule == "dev-version-after-baseline-unreadable" for p in problems):
        return None, problems
    return listed, problems


def validate_dev_version_after(root: Path) -> list[Problem]:
    """Refuse a new "development version after <version>"; see the comment above."""
    listed, problems = read_dev_version_after_baseline(root)
    if listed is None:
        return problems
    found: dict[str, list[int]] = {}
    for path in find_prose_files(root, SDP_PIN_PROSE_ROOTS):
        if DATED_FILE_NAME_RE.search(path.name):
            continue
        prose = blank_history_brackets(unquoted_visible_prose(path.read_text(encoding="utf-8")))
        lines = [prose.count("\n", 0, m.start()) + 1 for m in DEV_VERSION_AFTER_RE.finditer(prose)]
        if lines:
            found[relative(path, root)] = lines
    advice = (
        "names a change's release by the version before it, which is wrong as soon as "
        "a release ships without the change (0.6.2 did, 2026-12-12). Name the change "
        "by its item id and leave its release to NEWS.md's development heading"
    )
    for display, lines in sorted(found.items()):
        allowed = listed.get(display, (0, 0))[0]
        if allowed == 0:
            for line in lines:
                problems.append(Problem(
                    display, line, "dev-version-after-in-prose",
                    f"\"the development version after <version>\" {advice}",
                ))
        elif len(lines) > allowed:
            problems.append(Problem(
                display, 0, "dev-version-after-in-prose",
                f"\"the development version after <version>\" occurs {len(lines)} times "
                f"(lines {', '.join(str(n) for n in lines)}) and "
                f"{DEV_VERSION_AFTER_BASELINE_FILE} allows the {allowed} that predate "
                f"the rule. The new one {advice}",
            ))
    for display, (allowed, number) in sorted(listed.items()):
        have = len(found.get(display, []))
        if have < allowed:
            problems.append(Problem(
                DEV_VERSION_AFTER_BASELINE_FILE, number, "dev-version-after-baseline-stale",
                f"{display} is listed with {allowed} but has {have}; "
                + ("delete the line" if have == 0 else f"lower it to {have}")
                + ", so the count only falls",
            ))
    return problems


def find_prose_files(root: Path, roots: tuple[str, ...]) -> list[Path]:
    found: list[Path] = []
    for entry in roots:
        path = root / entry
        if path.is_file() and path.suffix == ".md":
            found.append(path)
        elif path.is_dir():
            for dirpath, dirnames, filenames in os.walk(path):
                dirnames[:] = sorted(d for d in dirnames if d not in PROSE_SKIP_DIRS)
                for filename in sorted(filenames):
                    if filename.endswith(".md"):
                        found.append(Path(dirpath) / filename)
    return sorted(set(found), key=lambda p: str(p))


def render_text(
    text: str, items: list[Item], baseline: int, source: str, display: str, root: Path
) -> tuple[str, list[str]]:
    """Return (new_text, names_of_blocks_changed). Bytes outside markers are kept."""
    opens = OPEN_MARKER_RE.findall(text)
    closes = CLOSE_MARKER_RE.findall(text)
    matched = [m.group("name") for m in BLOCK_RE.finditer(text)]
    if sorted(opens) != sorted(matched) or sorted(closes) != sorted(matched):
        unmatched = sorted(set(opens) ^ set(closes) or set(opens) - set(matched))
        raise BlockError(
            f"{display}: generated markers do not pair up "
            f"(problem names: {', '.join(unmatched) or 'nested or out-of-order markers'})"
        )

    newline = "\r\n" if "\r\n" in text else "\n"
    changed: list[str] = []

    def substitute(match: re.Match) -> str:
        name = match.group("name")
        if name in EXTERNAL_BLOCKS:
            return match.group(0)
        body_lines = [DO_NOT_EDIT, ""] + render_block(name, items, baseline, source, root)
        body = newline + newline.join(body_lines) + newline
        if body != match.group("body"):
            changed.append(name)
        return match.group("open") + body + match.group("close")

    return BLOCK_RE.sub(substitute, text), changed


# --------------------------------------------------------------------------
# Commands
# --------------------------------------------------------------------------


def command_lint(args, root: Path, queue_dir: Path, out) -> int:
    items, parse_problems = load_queue(root, queue_dir)
    problems, debt = validate(items, root)
    problems = (
        parse_problems
        + problems
        + validate_members(root)
        + validate_member_fields(root)
        + validate_solo(root)
        + validate_workpads(root, items)
        + validate_port_records(root, items)
        + validate_queue_facts_in_prose(root, items)
        + validate_port_pair_presence(root, items)
        + validate_member_count_in_prose(root)
        + validate_sdp_pin_in_prose(root)
        + validate_dev_version_after(root)
        + validate_retires_when_length(root, items)
    )

    baseline: int | None = None
    source = ""
    try:
        baseline, source = read_baseline(root, args.retirement_debt_baseline)
    except BlockError as error:
        problems.append(
            Problem(
                RETIREMENT_DEBT_BASELINE_FILE,
                0,
                "retirement-baseline-unreadable",
                str(error),
            )
        )

    problems = sorted(problems, key=lambda p: (p.path, p.line, p.rule))
    for problem in problems:
        print(problem.render(), file=out)

    print(f"\n{len(items)} item(s) in {relative(queue_dir, root)}.", file=out)
    if baseline is None:
        print(
            f"Defects with no `retires_when`: {debt}. The baseline could not be read, "
            "so the ratchet checked nothing on this run.",
            file=out,
        )
        print("FAIL", file=out)
        return 1
    print(
        f"Defects with no `retires_when`: {debt} (baseline {baseline}, from {source}). "
        "This is a ratchet, not a hard rule: the backlog it migrates from carried "
        "34 retirement conditions across 119 items on 2026-09-05, so a day-one hard "
        "failure would block the migration the check protects. Lint fails only when "
        "the count rises above the baseline, and the ratchet retires when it reaches 0.",
        file=out,
    )
    failed = bool(problems)
    if debt > baseline:
        print(
            f"FAIL: retirement debt rose from {baseline} to {debt}. Give the new "
            "defect a `retires_when`, or lower the baseline deliberately and say why.",
            file=out,
        )
        failed = True
    elif debt < baseline:
        print(
            f"The ratchet is slack by {baseline - debt}: the debt is {debt} and the "
            f"baseline is {baseline}, so {baseline - debt} new defect(s) could arrive "
            f"with no `retires_when` and lint would still pass. Record {debt} in "
            f"{RETIREMENT_DEBT_BASELINE_FILE} to close the slack.",
            file=out,
        )
    print("FAIL" if failed else "OK", file=out)
    return 1 if failed else 0


def _rendered_files(args, root: Path, queue_dir: Path):
    items, parse_problems = load_queue(root, queue_dir)
    if parse_problems:
        raise BlockError(
            "the queue does not parse, so nothing can be rendered from it; "
            "run `python3 scripts/hub_queue.py lint` first"
        )
    baseline, source = read_baseline(root, args.retirement_debt_baseline)
    for path in find_prose_files(root, tuple(args.prose or DEFAULT_PROSE_ROOTS)):
        display = relative(path, root)
        text = path.read_text(encoding="utf-8")
        if "hub:generated:" not in text:
            continue
        try:
            new_text, changed = render_text(text, items, baseline, source, display, root)
        except BlockError as error:
            message = str(error)
            raise BlockError(
                message if message.startswith(display) else f"{display}: {message}"
            ) from None
        yield path, display, text, new_text, changed


def command_render(args, root: Path, queue_dir: Path, out) -> int:
    touched = 0
    for path, display, text, new_text, changed in _rendered_files(args, root, queue_dir):
        if new_text != text:
            path.write_text(new_text, encoding="utf-8")
            touched += 1
            print(f"rendered {display}: {', '.join(sorted(set(changed)))}", file=out)
    print(f"{touched} file(s) rewritten.", file=out)
    return 0


def command_check(args, root: Path, queue_dir: Path, out) -> int:
    # Presence before freshness. A block the configuration declares and no file
    # carries used to be invisible here: the walk skipped files with no marker,
    # so zero markers compared zero blocks and printed OK. Reporting that first
    # means the failure names the block and the file rather than being absent.
    missing = 0
    for problem in validate_generated_blocks(root):
        print(f"MISSING: {problem.render()}", file=out)
        missing += 1

    drift = 0
    # The configuration's copies of the allowlist and of the participation
    # verdicts are checked here as well as in `lint`, because the configuration
    # comment names *this* guard as the reason those copies are safe to keep.
    for problem in validate_members(root) + validate_member_fields(root) + validate_solo(root):
        print(f"DRIFT: {problem.render()}", file=out)
        drift += 1
    for path, display, text, new_text, changed in _rendered_files(args, root, queue_dir):
        if new_text != text:
            for name in sorted(set(changed)):
                print(
                    f"DRIFT: {display} block `hub:generated:{name}` no longer matches the "
                    f"hub queue.\n"
                    f"       Fix it with: {RENDER_COMMAND}\n"
                    f"       Do not edit the block by hand; {block_source(name)} "
                    f"is the source.",
                    file=out,
                )
                drift += 1
        for name in sorted({m.group("name") for m in BLOCK_RE.finditer(text)} & set(EXTERNAL_BLOCKS)):
            owner, workflow = EXTERNAL_BLOCKS[name]
            print(
                f"NOT CHECKED HERE: {display} block `hub:generated:{name}` is rendered and "
                f"checked by `python3 {owner} check`, which needs a sibling checkout; "
                f"{workflow} runs it.",
                file=out,
            )
    if missing:
        print(
            f"\n{missing} configured block(s) missing from their target file(s).",
            file=out,
        )
    if drift:
        print(f"\n{drift} stale generated block(s). Run `{RENDER_COMMAND}` and commit.", file=out)
    if missing or drift:
        return 1
    print("OK: every generated block matches the hub queue.", file=out)
    return 0


def command_list(args, root: Path, queue_dir: Path, out) -> int:
    items, parse_problems = load_queue(root, queue_dir)
    for problem in parse_problems:
        print(problem.render(), file=out)
    if not items:
        print(f"No items in {relative(queue_dir, root)}.", file=out)
        return 0
    for state in STATES:
        in_state = [i for i in items if i.state == state]
        if not in_state:
            continue
        print(f"\n{state} ({len(in_state)})", file=out)
        print("-" * (len(state) + len(str(len(in_state))) + 3), file=out)
        for item in in_state:
            marks = []
            if item.get("severity"):
                marks.append(item.get("severity"))
            if item.raw.get("claimable") is False:
                marks.append("not claimable")
            blocked = item.raw.get("blocked_by") or []
            if blocked:
                marks.append("blocked by " + ",".join(blocked))
            suffix = ("  [" + "; ".join(marks) + "]") if marks else ""
            print(f"  {item.id:<8} {item.get('title')}{suffix}", file=out)
    unstated = [i for i in items if i.state not in STATES]
    for item in unstated:
        print(f"  {item.id:<8} {item.get('title')}  [state {item.state!r} is not valid]", file=out)
    print(f"\n{len(items)} item(s).", file=out)
    return 0


COMMANDS = {
    "lint": command_lint,
    "render": command_render,
    "check": command_check,
    "list": command_list,
}


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="hub_queue.py",
        description=(
            "Validate the hub queue under queue/items/ and regenerate the "
            "prose blocks that restate it. Reads and writes files only: no network "
            "call, no git write, no GitHub API."
        ),
    )
    parser.add_argument("command", choices=sorted(COMMANDS), help="lint, render, check or list")
    parser.add_argument(
        "--root",
        default=None,
        help="repository root (default: the parent of the scripts/ directory holding this file)",
    )
    parser.add_argument(
        "--queue",
        default=None,
        help=f"queue directory, relative to --root (default: {DEFAULT_QUEUE_DIR})",
    )
    parser.add_argument(
        "--prose",
        action="append",
        default=None,
        help=(
            "file or directory to scan for generated blocks, relative to --root; "
            "repeatable (default: " + ", ".join(DEFAULT_PROSE_ROOTS) + ")"
        ),
    )
    parser.add_argument(
        "--retirement-debt-baseline",
        type=int,
        default=None,
        help="override the recorded retirement-debt baseline",
    )
    return parser


def main(argv=None, out=None) -> int:
    out = out or sys.stdout
    args = build_parser().parse_args(argv)
    root = Path(args.root) if args.root else Path(__file__).resolve().parent.parent
    queue_dir = root / (args.queue or DEFAULT_QUEUE_DIR)
    try:
        return COMMANDS[args.command](args, root, queue_dir, out)
    except BlockError as error:
        print(f"ERROR: {error}", file=out)
        return 2


if __name__ == "__main__":
    sys.exit(main())
