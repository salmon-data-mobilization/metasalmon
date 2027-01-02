#!/usr/bin/env python3
"""Tests for `scripts/hub_queue.py`.

EVERY RULE THE LINTER ENFORCES HAS A RED DEMONSTRATION HERE: a fixture that
violates the rule, asserted to fail, then the corrected fixture asserted to
pass. A guard that has never been shown to fail is a guard nobody has tested,
and this repository has shipped that failure before -- sdp-0.3.0's
`statistical_modifier` passed continuous integration and pull-request review
with 100% of its correct accepts silently downgraded, because every test used a
hand-written fixture that routed around the layer that was broken.

THAT SENTENCE WAS AN UNENFORCED CLAIM UNTIL 2026-09-16, and for four rules it
was false. A review of pull request 141 found that adding a new lint rule with
no pair left every test here green; measuring then showed the new rule was one
of FOUR with no demonstration -- `doubled-apostrophe`, `encoding`,
`workpad-name` and `workpad-shared-path`. That is the same failure the
paragraph above describes, one level up: a file claiming a scope wider than it
has, where green reads as "all of them verified".
`TestEveryLintRuleIsDemonstrated` at the end of this file now reads the rule
names out of `hub_queue.py` and fails when one has no pair, so the claim is
checked rather than asserted. Rules that only `check` emits are excluded there
by name, and the exclusion states its own maintenance rule.

The GREEN half of each pair is not decoration. A RED-only test passes when the
checker rejects everything, which is a checker nobody can use.

Every fixture is written into a temporary directory. Nothing here writes into
the repository, and nothing here makes a network call or runs git.

Run with:

    python3 scripts/tests/test_hub_queue.py

RETIRES WHEN: `scripts/hub_queue.py` is deleted, or the queue stops living in
files. A rule removed from the linter must have its pair removed here in the
same change, or this file starts asserting behaviour that no longer exists.
"""

from __future__ import annotations

import ast
import io
import re
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

# Used by TestEveryLintRuleIsDemonstrated, which reads the two source files
# rather than taking a list of rule names on trust.
REPO_ROOT = Path(__file__).resolve().parent.parent.parent

# Two adjacent apostrophes and the quote that wraps a scalar, as names rather
# than literals: written inline they are the sequence Python itself uses for
# quoting, which is how one table row silently became a concatenation.
DOUBLE = "''"
QUOTE = "'"

# What actually ran, filled in by assert_rejects / assert_accepts and read by
# tearDownModule. A registry rather than a source scan, because a demonstration
# that does not execute is not a demonstration.
DEMONSTRATED_RED: dict = {}
DEMONSTRATED_GREEN: dict = {}
RAN_CLASSES: set = set()

import hub_queue  # noqa: E402


# The schema order, written out longhand so a fixture reads like a real file.
BASE_DEFECT = [
    ("id", "B-53"),
    ("kind", "defect"),
    ("title", "Fix the thing"),
    ("state", "ready"),
    ("claimable", "true"),
    ("repo", "metasalmon"),
    ("severity", "P2"),
    ("blocked_by", "[]"),
    ("legacy", "'#53'"),
    ("evidence", "knowledge/backlog.md"),
    ("retires_when", "The thing is fixed and a regression test pins it"),
]

BASE_STREAM = [
    ("id", "S-12"),
    ("kind", "stream"),
    ("title", "Hub coordination"),
    ("state", "icebox"),
    ("claimable", "true"),
    ("repo", "metasalmon"),
    ("blocked_by", "[]"),
    ("evidence", "knowledge/roadmap.md"),
]

BASE_QUESTION = [
    ("id", "Q-21"),
    ("kind", "question"),
    ("title", "Where does the denylist live"),
    ("state", "needs_brett"),
    ("claimable", "false"),
    ("repo", "metasalmon"),
    ("blocked_by", "[]"),
    ("evidence", "knowledge/questions.md"),
]


def participation_table(grants) -> str:
    """Render `HUB.md`'s participation table for a fixture.

    `grants` maps a repository name to whether the standing write authorization
    reaches it. The real table groups several repositories into one cell and
    marks the verdict in bold, so one fixture row does both to keep the parser
    honest about the shape it actually meets.
    """
    rows = [
        "| Repository | Others who have participated | Grant applies |",
        "|---|---|---|",
    ]
    solo = sorted(repo for repo, granted in grants.items() if granted)
    shared = sorted(repo for repo, granted in grants.items() if not granted)
    if solo:
        cell = ", ".join(f"`{repo}`" for repo in solo)
        rows.append(f"| {cell}, the locks repository | none | yes |")
    for repo in shared:
        rows.append(f"| `{repo}` | one collaborator | **no** |")
    return "## The standing authorization\n\n" + "\n".join(rows) + "\n"


def item_text(base, **overrides) -> str:
    """Render a fixture, applying overrides in place and dropping `None` keys."""
    lines = []
    seen = set()
    for key, value in base:
        if key in overrides:
            value = overrides[key]
            seen.add(key)
            if value is None:
                continue
        lines.append(f"{key}: {value}")
    for key, value in overrides.items():
        if key not in seen and value is not None:
            lines.append(f"{key}: {value}")
    return "\n".join(lines) + "\n"


class QueueTestCase(unittest.TestCase):
    """A temporary repository root with an empty queue directory.

    The queue lives at `queue/items` at the repository root, not inside the
    `knowledge/` bundle: the Open Knowledge Format validator fails closed on a
    non-Markdown file inside a bundle, and operational state stays with the
    system that owns it. This fixture mirrors that layout, and it has to, because
    a fixture at the wrong path writes items the client never reads and every
    RED assertion then passes for the wrong reason.

    Every fixture also gets a retirement-debt baseline file, because the client
    has no built-in default and refuses to guess one, an empty `retires_when`
    length baseline and an empty "development version after" count baseline
    for the same reason, and the evidence files the
    base fixtures point at, because `evidence` must resolve from the repository
    root. Creating them here rather than inside `write_item` is deliberate: a
    fixture that conjured its own evidence file would make the dangling-pointer
    rule impossible to demonstrate RED.
    """

    #: Evidence targets the base fixtures name. Kept as a list rather than
    #: written inline so that adding a base fixture with a new pointer fails
    #: here, in one place, instead of in every test that uses it.
    BASE_EVIDENCE = (
        "knowledge/backlog.md",
        "knowledge/roadmap.md",
        "knowledge/questions.md",
    )

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.queue = self.root / "queue" / "items"
        self.queue.mkdir(parents=True)
        self.baseline_path = self.root / hub_queue.RETIREMENT_DEBT_BASELINE_FILE
        self.write_baseline(0)
        self.length_baseline_path = self.root / hub_queue.RETIRES_WHEN_BASELINE_FILE
        self.write_length_baseline([])
        self.dev_version_baseline_path = self.root / hub_queue.DEV_VERSION_AFTER_BASELINE_FILE
        self.write_dev_version_baseline([])
        for relpath in self.BASE_EVIDENCE:
            self.write_evidence(relpath)
        self.addCleanup(self._tmp.cleanup)

    # -- fixtures ---------------------------------------------------------

    def write_baseline(self, text) -> Path:
        self.baseline_path.parent.mkdir(parents=True, exist_ok=True)
        self.baseline_path.write_text(f"{text}\n", encoding="utf-8")
        return self.baseline_path

    def write_length_baseline(self, lines) -> Path:
        """Write the `retires_when` length baseline: a comment, then `lines`."""
        path = self.length_baseline_path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("# fixture\n" + "".join(f"{line}\n" for line in lines), encoding="utf-8")
        return path

    def write_dev_version_baseline(self, lines) -> Path:
        """Write the per-file count baseline for "development version after"."""
        path = self.dev_version_baseline_path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("# fixture\n" + "".join(f"{line}\n" for line in lines), encoding="utf-8")
        return path

    def write_item(self, base, filename=None, **overrides) -> Path:
        text = item_text(base, **overrides)
        name = filename or (overrides.get("id") or dict(base)["id"]) + ".yaml"
        path = self.queue / name
        path.write_text(text, encoding="utf-8")
        return path

    def write_evidence(self, relpath: str) -> Path:
        """Create the file an item's `evidence` points at."""
        path = self.root / relpath
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(f"# {relpath}\n", encoding="utf-8")
        return path

    def write_policy(self, grants, body: str = "") -> Path:
        """Write `HUB.md` with the participation table `validate_solo` reads.

        Any fixture that writes a queue configuration must write this too: the
        `solo:` column is a copy of that table and the cross-check fails loudly
        rather than quietly when the source is absent, which is the behaviour
        `TestSoloCrossCheck` pins.
        """
        path = self.root / hub_queue.HUB_POLICY_FILE
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(participation_table(grants) + body, encoding="utf-8")
        return path

    def write_raw(self, name: str, text: str) -> Path:
        path = self.queue / name
        path.write_text(text, encoding="utf-8")
        return path

    def write_prose(self, relpath: str, text: str) -> Path:
        path = self.root / relpath
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    # -- driving the program ----------------------------------------------

    def run_hub(self, *argv):
        buffer = io.StringIO()
        code = hub_queue.main(["--root", str(self.root), *argv], out=buffer)
        return code, buffer.getvalue()

    def assert_rejects(self, rule: str, *argv):
        """RED: lint must fail, and must name the rule that caught it.

        Records the rule against this test METHOD, because a demonstration
        only counts if it RAN. Three reviews established that reading the test
        source cannot tell: a commented-out call, the string inside a
        docstring, and a call under `if False` all look like demonstrations to
        a parser, and any of them would let a rule lose its real assertion
        while the coverage guard stayed green.
        """
        RAN_CLASSES.add(type(self).__name__)
        DEMONSTRATED_RED.setdefault(_test_key(self), set()).add(rule)
        code, output = self.run_hub("lint", *argv)
        self.assertEqual(code, 1, f"expected lint to FAIL for rule {rule}; output:\n{output}")
        self.assertIn(f"[{rule}]", output, f"lint failed but not for {rule}; output:\n{output}")
        return output

    def assert_accepts(self, *argv, for_rules=()):
        """GREEN: lint must pass. A checker that rejects everything is unusable.

        PAIRED WITH A RULE, NOT WITH A CLASS, and the difference is a review
        finding rather than a refinement. Recording GREEN per class meant any
        unrelated passing fixture in the class covered every rule the class
        demonstrated -- so adding an overbroad rule to an existing test class
        recreated the exact gap the GREEN check was added to close. Measuring
        had shown class granularity needed no exemptions, and I took that as
        evidence it was RIGHT; it was evidence it was PERMISSIVE.

        By default a GREEN pairs with the rules its OWN METHOD asserted RED,
        which is the shape of 63 of the 71 demonstration methods. Where a pair
        legitimately spans two methods -- `TestSoloCrossCheck` documents an
        ASYMMETRY, an unsourced `true` being a defect and an unsourced `false`
        the correct answer -- the GREEN method NAMES the rules it is the other
        half of, with `for_rules=`. Naming them is the point: it is the
        association the audit could not otherwise see.
        """
        RAN_CLASSES.add(type(self).__name__)
        DEMONSTRATED_GREEN.setdefault(_test_key(self), set()).update(for_rules)
        code, output = self.run_hub("lint", *argv)
        self.assertEqual(code, 0, f"expected lint to pass; output:\n{output}")
        return output


# --------------------------------------------------------------------------
# One RED/GREEN pair per lint rule
# --------------------------------------------------------------------------


class TestSchemaShape(QueueTestCase):
    def test_unknown_key(self):
        self.write_item(BASE_DEFECT, owner="brett")
        self.assert_rejects("unknown-key")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_missing_required_key(self):
        self.write_item(BASE_DEFECT, evidence=None)
        output = self.assert_rejects("missing-key")
        self.assertIn("'evidence'", output)
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_duplicate_key_in_one_file(self):
        self.write_raw("B-53.yaml", item_text(BASE_DEFECT) + "state: done\n")
        self.assert_rejects("duplicate-key")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_indented_line_is_not_the_schema(self):
        self.write_raw("B-53.yaml", item_text(BASE_DEFECT) + "  nested: true\n")
        self.assert_rejects("indent")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_tab_character(self):
        self.write_raw("B-53.yaml", item_text(BASE_DEFECT).replace("repo: ", "repo:\t"))
        self.assert_rejects("tab")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_line_that_is_not_key_value(self):
        self.write_raw("B-53.yaml", item_text(BASE_DEFECT) + "just a sentence\n")
        self.assert_rejects("syntax")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_blank_lines_document_markers_and_comments_are_tolerated(self):
        self.write_raw(
            "B-53.yaml",
            "---\n# a note about this item\n\n" + item_text(BASE_DEFECT) + "\n...\n",
        )
        self.assert_accepts()


class TestScalarValues(QueueTestCase):
    def test_empty_value(self):
        self.write_item(BASE_DEFECT, repo="")
        self.assert_rejects("value")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_unquoted_hash_would_be_eaten_by_comment_stripping(self):
        # `legacy: #53` reads as an empty value plus a comment. Rejecting it is
        # the whole reason the schema writes the citation as `'#53'`.
        self.write_item(BASE_DEFECT, legacy="#53")
        self.assert_rejects("value")
        self.write_item(BASE_DEFECT, legacy="'#53'")
        self.assert_accepts()

    def test_trailing_comment_is_stripped_from_unquoted_values(self):
        self.write_item(BASE_DEFECT, severity="P2   # defects only")
        self.assert_accepts()
        code, output = self.run_hub("list")
        self.assertEqual(code, 0)
        self.assertIn("P2", output)
        self.assertNotIn("defects only", output)

    def test_single_quoted_value_honours_the_doubled_quote_escape(self):
        # Found against the real queue on 2026-09-09: five items carried a
        # possessive apostrophe inside a single-quoted `retires_when`, and the
        # parser read the doubled quote as the end of the scalar and reported
        # "trailing text" on five correct files.
        self.write_item(
            BASE_DEFECT,
            retires_when="'metasalmonpy''s dictionary is replaced and a test pins it'",
        )
        self.assert_accepts()
        code, output = self.run_hub("list")
        self.assertEqual(code, 0)
        self.assertNotIn("trailing text", output)

    def test_double_quoted_value_honours_the_backslash_escape(self):
        self.write_item(BASE_DEFECT, title='"The \\"strict\\" path stops lying"')
        self.assert_accepts()

    def test_unterminated_quote(self):
        self.write_item(BASE_DEFECT, title="'Fix the thing")
        self.assert_rejects("value")
        self.write_item(BASE_DEFECT, title="'Fix the thing'")
        self.assert_accepts()

    def test_block_style_list_is_refused(self):
        self.write_raw(
            "B-53.yaml",
            item_text(BASE_DEFECT, blocked_by=None) + "blocked_by:\n  - B-90\n",
        )
        output = self.assert_rejects("value")
        self.assertIn("inline flow", output)
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_claimable_must_be_lowercase_boolean(self):
        self.write_item(BASE_DEFECT, claimable="True")
        self.assert_rejects("value")
        self.write_item(BASE_DEFECT, claimable="true")
        self.assert_accepts()

    def test_claimable_must_not_be_a_word(self):
        self.write_item(BASE_DEFECT, claimable="maybe")
        self.assert_rejects("claimable-type")
        self.write_item(BASE_DEFECT, claimable="false")
        self.assert_accepts()


class TestTruncationIsNotSilent(QueueTestCase):
    """`B-173`: cutting an unquoted value at ` #` was right, and silent.

    The rule was never the defect. Every check passed on a truncated title,
    because a truncated title is still a valid title, and the only signal was a
    human reading a rendered block weeks later and finding a sentence that stops
    mid-thought. Two items were live on `main` in that state for weeks.

    THE RED DEMONSTRATION IS RECONSTRUCTED, NOT TAKEN FROM THE TREE. `B-124` and
    `B-125` were quoted in the same change that filed `B-173`, so the queue no
    longer holds an example; the title below is the one `B-173` names, written
    back out here. The sweep over the real queue is the other half of the
    evidence and it lives in the workpad, because this file writes only into a
    temporary directory.
    """

    #: The exact title that parsed as the single word `Backlog`.
    TRUNCATED_TITLE = "Backlog #32's fix has no guard, and two vignettes carry the shape"
    QUOTED_TITLE = "'Backlog #32''s fix has no guard, and two vignettes carry the shape'"

    def test_a_citation_in_a_title_is_refused_rather_than_eaten(self):
        self.write_item(BASE_DEFECT, title=self.TRUNCATED_TITLE)
        output = self.assert_rejects("truncated-value")
        # The message has to name both halves, because the whole failure mode is
        # that the surviving half looks fine on its own.
        self.assertIn("Backlog", output)
        self.assertIn("#32's fix has no guard", output)

        self.write_item(BASE_DEFECT, title=self.QUOTED_TITLE)
        self.assert_accepts()
        code, listing = self.run_hub("list")
        self.assertEqual(code, 0)
        self.assertIn("Backlog #32's fix has no guard, and two vignettes carry the shape", listing)

    def test_list_no_longer_renders_half_a_title(self):
        """`list` is how this was found, so it is where the fix is shown."""
        self.write_item(BASE_DEFECT, title=self.TRUNCATED_TITLE)
        code, listing = self.run_hub("list")
        # Before the fix this exited 0 and printed `B-53     Backlog`.
        self.assertIn("[truncated-value]", listing)
        self.assertNotIn("B-53     Backlog\n", listing)
        self.assertEqual(code, 0, "list reports and keeps going; lint is what fails")

    def test_a_citation_in_retires_when_is_refused(self):
        """The second field `B-173` names, and the one every migrated item fills."""
        self.write_item(
            BASE_DEFECT,
            retires_when="The sweep of #124 and #125 is re-run and finds nothing",
        )
        self.assert_rejects("truncated-value")
        self.write_item(
            BASE_DEFECT,
            retires_when="'The sweep of #124 and #125 is re-run and finds nothing'",
        )
        self.assert_accepts()

    def test_every_field_is_covered_not_only_the_two_that_were_bitten(self):
        self.write_item(BASE_DEFECT, repo="metasalmon #the-hub-queue")
        self.assert_rejects("truncated-value")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_the_flow_list_branch_is_covered_too(self):
        """The branch that reads through `strip_comment` without ever reaching
        the plain-scalar check. A check placed beside the scalar branch alone
        would let this one keep losing its tail."""
        self.write_item(BASE_DEFECT, blocked_by="[B-90] #124 is next")
        self.assert_rejects("truncated-value")
        self.write_item(BASE_DEFECT, blocked_by="[]")
        self.assert_accepts()

    def test_render_refuses_a_truncating_value_rather_than_writing_half_of_it(self):
        """`render` writes item titles into prose, so it is the path that turns a
        silent truncation into a committed one."""
        self.write_item(BASE_DEFECT, title=self.TRUNCATED_TITLE)
        code, output = self.run_hub("render")
        self.assertEqual(code, 2, output)
        self.assertIn("does not parse", output)

    # -- the discriminator, from both sides -------------------------------

    def test_hash_then_a_space_is_a_comment_and_still_works(self):
        """The capability the schema documents, kept. `B-173` offered a blanket
        ban on unquoted hashes as the cheaper fix; it would fail here, and taking
        it would mean deleting
        `test_trailing_comment_is_stripped_from_unquoted_values` above."""
        self.write_item(BASE_DEFECT, severity="P2 # defects only")
        self.assert_accepts()

    def test_hash_welded_to_a_character_is_content(self):
        self.write_item(BASE_DEFECT, severity="P2 #defects-only")
        self.assert_rejects("truncated-value")

    def test_a_bare_hash_at_end_of_line_is_a_comment(self):
        self.write_item(BASE_DEFECT, severity="P2 #")
        self.assert_accepts()

    def test_a_fragment_with_no_space_before_it_is_untouched(self):
        """`check_evidence_exists` documents `knowledge/backlog.md#B-53` as a
        working pointer: no ` #`, so nothing is cut and nothing is refused. The
        blanket ban would have broken this without anything failing to say so."""
        self.write_evidence("knowledge/backlog.md")
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md#B-53")
        self.assert_accepts()

    def test_a_fragment_with_a_space_before_it_is_refused(self):
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md #B-53")
        self.assert_rejects("truncated-value")

    def test_a_quoted_value_may_still_carry_a_trailing_comment(self):
        """Quotes delimit the value, so the tail is unambiguous and this path
        never reaches the check at all."""
        self.write_item(BASE_DEFECT, title="'Fix the thing' # and the docs")
        self.assert_accepts()


class TestIdentity(QueueTestCase):
    def test_id_format(self):
        self.write_item(BASE_DEFECT, id="53", filename="B-53.yaml")
        self.assert_rejects("id-format")
        self.write_item(BASE_DEFECT, filename="B-53.yaml")
        self.assert_accepts()

    def test_id_prefix_must_agree_with_kind(self):
        self.write_item(BASE_DEFECT, id="S-53", filename="S-53.yaml", severity=None)
        self.assert_rejects("id-kind")
        (self.queue / "S-53.yaml").unlink()
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_filename_must_match_id(self):
        self.write_item(BASE_DEFECT, filename="fix-the-thing.yaml")
        self.assert_rejects("filename")
        (self.queue / "fix-the-thing.yaml").unlink()
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_duplicate_id_across_files(self):
        self.write_item(BASE_DEFECT)
        # A second file carrying the same id. Its own name matches, so the only
        # thing that can catch this is the cross-file uniqueness check.
        self.write_raw("B-53.yml", item_text(BASE_DEFECT))
        self.assert_rejects("duplicate-id")
        (self.queue / "B-53.yml").unlink()
        self.assert_accepts()

    def test_duplicate_legacy_citation(self):
        self.write_item(BASE_DEFECT)
        self.write_item(BASE_DEFECT, id="B-54", legacy="'#53'", filename="B-54.yaml")
        self.assert_rejects("duplicate-legacy")
        self.write_item(BASE_DEFECT, id="B-54", legacy="'#54'", filename="B-54.yaml")
        self.assert_accepts()


class TestEnumeratedFields(QueueTestCase):
    def test_kind(self):
        self.write_item(BASE_DEFECT, kind="bug")
        self.assert_rejects("kind")
        self.write_item(BASE_DEFECT, kind="defect")
        self.assert_accepts()

    def test_state(self):
        self.write_item(BASE_DEFECT, state="in-progress")
        self.assert_rejects("state")
        self.write_item(BASE_DEFECT, state="claimed")
        self.assert_accepts()

    def test_severity_value(self):
        self.write_item(BASE_DEFECT, severity="high")
        self.assert_rejects("severity")
        self.write_item(BASE_DEFECT, severity="P1")
        self.assert_accepts()

    def test_severity_is_required_on_a_defect(self):
        self.write_item(BASE_DEFECT, severity=None)
        self.assert_rejects("severity-missing")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_severity_is_refused_on_a_non_defect(self):
        self.write_item(BASE_STREAM, severity="P2")
        self.assert_rejects("severity-scope")
        self.write_item(BASE_STREAM)
        self.assert_accepts()

    def test_venue_value(self):
        self.write_item(BASE_DEFECT, venue="slack")
        self.assert_rejects("venue")
        self.write_item(BASE_DEFECT, venue="claude-science")
        self.assert_accepts()

    def test_venue_is_optional_and_every_ruled_value_is_accepted(self):
        # The field is advice about which of Brett's two working surfaces the
        # work wants, so an item that does not care simply omits it. All this
        # program does is hold the vocabulary still.
        self.write_item(BASE_DEFECT, venue=None)
        self.assert_accepts()
        for value in ("claude-science", "claude-code", "either"):
            with self.subTest(venue=value):
                self.write_item(BASE_DEFECT, venue=value)
                self.assert_accepts()

    def test_title_has_no_trailing_period(self):
        self.write_item(BASE_DEFECT, title="Fix the thing.")
        self.assert_rejects("title")
        self.write_item(BASE_DEFECT, title="Fix the thing")
        self.assert_accepts()


class TestAuthorizationBoundary(QueueTestCase):
    """`needs_brett` plus `claimable: true` is the one lint rule with teeth.

    Section 9.5 says an agent may not move an item to `ready` and may not make a
    decision only Brett can make. An item sitting in `needs_brett` while
    advertising itself as claimable is exactly the state that lets an agent pick
    up work it has no authority to finish.
    """

    def test_needs_brett_must_not_be_claimable(self):
        self.write_item(BASE_QUESTION, claimable="true")
        output = self.assert_rejects("needs-brett-claimable")
        self.assertIn("only Brett can make", output)
        self.write_item(BASE_QUESTION, claimable="false")
        self.assert_accepts()

    def test_other_states_may_be_claimable(self):
        self.write_item(BASE_DEFECT, state="ready", claimable="true")
        self.assert_accepts()
        self.write_item(BASE_DEFECT, state="dropped", claimable="true")
        self.assert_accepts()


class TestBlockedBy(QueueTestCase):
    def test_blocked_by_target_must_exist(self):
        self.write_item(BASE_DEFECT, blocked_by="[B-90]")
        self.assert_rejects("blocked-by-missing")
        self.write_item(BASE_DEFECT, id="B-90", filename="B-90.yaml", legacy="'#90'")
        self.assert_accepts()

    def test_blocked_by_must_be_a_list_not_a_scalar(self):
        self.write_item(BASE_DEFECT, blocked_by="B-90")
        self.assert_rejects("blocked-by-style")
        self.write_item(BASE_DEFECT, blocked_by="[]")
        self.assert_accepts()

    def test_multiple_targets_resolve(self):
        self.write_item(BASE_STREAM)
        self.write_item(BASE_DEFECT, id="B-90", filename="B-90.yaml", legacy="'#90'")
        self.write_item(BASE_DEFECT, blocked_by="[B-90, S-12]")
        self.assert_accepts()


class TestStreamReference(QueueTestCase):
    def test_padded_stream_value_does_not_name_the_existing_stream(self):
        # S-05 is the item id, but the stream value is S5. S05 looks plausible
        # while naming no stream, so normalizing the reference would hide it.
        self.write_item(BASE_STREAM, id="S-05", filename="S-05.yaml")
        self.write_item(BASE_DEFECT, stream="S05")
        output = self.assert_rejects("stream-missing")
        self.assertIn("S05", output)
        self.write_item(BASE_DEFECT, stream="S5")
        self.assert_accepts()

    def test_unknown_stream_becomes_valid_when_its_future_item_is_added(self):
        self.write_item(BASE_DEFECT, stream="S99")
        self.assert_rejects("stream-missing")
        # This also proves the enumeration comes from queue items, not a fixed
        # list of today's streams. Being done does not erase a stream's identity.
        self.write_item(
            BASE_STREAM, id="S-99", filename="S-99.yaml", state="done", claimable="false"
        )
        self.assert_accepts()

    def test_stream_is_optional_and_an_empty_quoted_value_is_not_a_reference(self):
        self.write_item(BASE_DEFECT)
        self.assert_accepts()
        self.write_item(BASE_DEFECT, stream="''")
        self.assert_accepts()


class TestAbsolutePaths(QueueTestCase):
    """`knowledge/` is repo-relative only, and that rule is enforced by review.

    A checker is cheaper than review, and it does not get tired.
    """

    def test_unix_absolute_path(self):
        self.write_item(BASE_DEFECT, evidence="/srv/notes/backlog.md")
        self.assert_rejects("absolute-path")
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md")
        self.assert_accepts()

    def test_home_relative_path(self):
        self.write_item(BASE_DEFECT, retires_when="Deleted when ~/notes/backlog.md is gone")
        self.assert_rejects("absolute-path")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_windows_drive_path(self):
        self.write_item(BASE_DEFECT, evidence="'C:\\\\notes\\\\backlog.md'")
        self.assert_rejects("absolute-path")
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md")
        self.assert_accepts()

    def test_relative_paths_and_slashes_are_not_flagged(self):
        # `refs/heads/claim/<id>` is in the design's own prose; flagging it would
        # make the rule unusable.
        self.write_evidence("knowledge/sequences/s14.md")
        self.write_item(
            BASE_DEFECT,
            evidence="knowledge/sequences/s14.md",
            retires_when="The claim lands on refs/heads/claim/B-53 and the ref is released",
        )
        self.assert_accepts()


class TestEvidenceExists(QueueTestCase):
    """`evidence` must resolve from the repository root to something real.

    THE DEFECT THIS PINS, measured 2026-09-09. Every item file carried a pointer
    that was bundle-relative (`backlog.md`) where the reader resolved it from
    the repository root, and all 55 of them were rewritten in one pass. Nothing
    in the build noticed: a dangling pointer parses, renders, and appears in the
    ready queue exactly like a good one, and the inconsistency was caught by a
    human reading the files. That is the cheapest possible defect to check for
    and the most expensive one to find by reading.

    RETIRES WHEN: `evidence` stops naming a filesystem path or a URL. An item
    id or a bundle anchor needs its own check rather than the deletion of this
    one. The URL cases below are the check a URL got on 2026-09-10, after the
    documented `https://` form was found to fail as a missing local path.
    """

    def test_a_pointer_at_nothing_is_rejected(self):
        self.write_item(BASE_DEFECT, evidence="knowledge/nowhere.md")
        output = self.assert_rejects("evidence-missing")
        self.assertIn("knowledge/nowhere.md", output)
        self.write_evidence("knowledge/nowhere.md")
        self.assert_accepts()

    def test_the_bundle_relative_pointer_that_was_actually_written(self):
        # The RED half is the 2026-09-09 state verbatim: the file exists at
        # `knowledge/backlog.md` and the item says `backlog.md`, which resolves
        # from the repository root to nothing at all.
        self.write_item(BASE_DEFECT, evidence="backlog.md")
        output = self.assert_rejects("evidence-missing")
        self.assertIn("not from the item file and not from knowledge/", output)
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md")
        self.assert_accepts()

    def test_a_pointer_that_leaves_the_repository_is_rejected(self):
        # `../psc-data-systems` is a real sibling checkout on one machine, which
        # is the same defect as an absolute path in relative clothing.
        (self.root.parent / "sibling-checkout").mkdir(exist_ok=True)
        (self.root.parent / "sibling-checkout" / "README.md").write_text("x", encoding="utf-8")
        self.write_item(BASE_DEFECT, evidence="../sibling-checkout/README.md")
        self.assert_rejects("evidence-escapes-root")
        self.write_item(BASE_DEFECT, evidence="knowledge/backlog.md")
        self.assert_accepts()

    def test_a_bare_fragment_points_at_no_file(self):
        self.write_item(BASE_DEFECT, evidence="'#B-53'")
        self.assert_rejects("evidence-missing")
        self.write_item(BASE_DEFECT, evidence="'knowledge/backlog.md#B-53'")
        self.assert_accepts()

    def test_a_directory_counts_as_evidence(self):
        # GREEN, and it has to be: a pointer at a directory of evidence is a
        # legitimate pointer, and rejecting it would push items into naming an
        # arbitrary file inside it.
        (self.root / "knowledge" / "sequences").mkdir(parents=True, exist_ok=True)
        self.write_item(BASE_DEFECT, evidence="knowledge/sequences")
        self.assert_accepts()

    def test_an_absolute_path_is_reported_once_and_under_its_own_rule(self):
        # Two problems on one line tells the reader there are two faults. The
        # absolute-path rule already names this one, so the existence rule
        # stands aside.
        self.write_item(BASE_DEFECT, evidence="/srv/notes/backlog.md")
        output = self.assert_rejects("absolute-path")
        self.assertNotIn("evidence-missing", output)

    def test_a_url_into_another_repository_is_accepted_without_touching_the_disk(self):
        # `queue/README.md` allows a full `https://` URL for evidence that lives
        # in another repository. Until 2026-09-10 this resolved as
        # `<root>/https:/github.com/...` and failed as missing, so the documented
        # form could never pass lint (Codex, pull request #110). Nothing under
        # the root matches this URL, which is the point: acceptance has to come
        # from the URL's shape alone, and nothing is fetched.
        self.write_item(BASE_DEFECT, evidence="https://github.com/org/repo/blob/main/x.md")
        output = self.assert_accepts()
        self.assertNotIn("evidence-missing", output)
        self.assertFalse((self.root / "https:").exists())

    def test_a_plain_http_url_is_refused_and_the_message_names_the_scheme(self):
        self.write_item(BASE_DEFECT, evidence="http://github.com/org/repo/blob/main/x.md")
        output = self.assert_rejects("evidence-url")
        self.assertIn("'http'", output)
        self.write_item(BASE_DEFECT, evidence="https://github.com/org/repo/blob/main/x.md")
        self.assert_accepts()

    def test_a_url_with_no_host_is_refused(self):
        for bare in ("https://", "https:///org/repo"):
            with self.subTest(evidence=bare):
                self.write_item(BASE_DEFECT, evidence=bare)
                output = self.assert_rejects("evidence-url")
                self.assertIn("no host", output)
        self.write_item(BASE_DEFECT, evidence="https://github.com/org/repo")
        self.assert_accepts()

    def test_a_url_with_no_path_is_refused(self):
        # A pointer at a whole host names nothing an item can be checked
        # against; evidence in another repository is at least `host/org/repo`.
        self.write_item(BASE_DEFECT, evidence="https://github.com")
        output = self.assert_rejects("evidence-url")
        self.assertIn("no path", output)
        self.write_item(BASE_DEFECT, evidence="https://github.com/org/repo")
        self.assert_accepts()

    def test_a_url_containing_whitespace_is_refused(self):
        # Quoted so the space survives the scalar parser, which only strips a
        # ` #` comment and would otherwise pass the space through unchanged.
        self.write_item(BASE_DEFECT, evidence="'https://github.com/org/my repo'")
        output = self.assert_rejects("evidence-url")
        self.assertIn("whitespace", output)
        self.write_item(BASE_DEFECT, evidence="'https://github.com/org/my-repo'")
        self.assert_accepts()


class TestRetirementRatchet(QueueTestCase):
    """`retires_when` is a ratchet, not a day-one hard failure.

    The backlog being migrated carried 34 retirement conditions across 119 items
    on 2026-09-05. Failing on day one would block the migration this check
    exists to protect, so the count is a number that must not increase.
    """

    def test_debt_may_sit_at_the_baseline(self):
        self.write_item(BASE_DEFECT, retires_when=None)
        output = self.assert_accepts("--retirement-debt-baseline", "1")
        self.assertIn("Defects with no `retires_when`: 1", output)
        self.assertIn("ratchet", output)

    def test_debt_above_the_baseline_fails(self):
        self.write_item(BASE_DEFECT, retires_when=None)
        self.write_item(BASE_DEFECT, id="B-54", filename="B-54.yaml", legacy="'#54'", retires_when=None)
        code, output = self.run_hub("lint", "--retirement-debt-baseline", "1")
        self.assertEqual(code, 1)
        self.assertIn("retirement debt rose from 1 to 2", output)
        # GREEN: giving the new defect a retirement condition puts it back.
        self.write_item(BASE_DEFECT, id="B-54", filename="B-54.yaml", legacy="'#54'")
        self.assert_accepts("--retirement-debt-baseline", "1")

    def test_debt_below_the_baseline_asks_for_the_baseline_to_be_lowered(self):
        self.write_item(BASE_DEFECT)
        output = self.assert_accepts("--retirement-debt-baseline", "3")
        self.assertIn("ratchet is slack by 3", output)

    def test_a_non_defect_never_owes_a_retirement_condition(self):
        self.write_item(BASE_STREAM)
        self.write_item(BASE_QUESTION)
        output = self.assert_accepts("--retirement-debt-baseline", "0")
        self.assertIn("Defects with no `retires_when`: 0", output)

    def test_baseline_file_is_read_when_present(self):
        self.write_baseline(2)
        self.write_item(BASE_DEFECT, retires_when=None)
        output = self.assert_accepts()
        self.assertIn("baseline 2", output)
        self.assertIn(hub_queue.RETIREMENT_DEBT_BASELINE_FILE, output)

    def test_the_baseline_file_may_explain_itself(self):
        # The number has to be editable in one line and the file has to be able
        # to say why the number is what it is, or the reasoning ends up in a
        # commit message nobody reads back.
        self.baseline_path.write_text(
            "2\n# Everything below here is prose, not the baseline.\n",
            encoding="utf-8",
        )
        self.write_item(BASE_DEFECT, retires_when=None)
        self.assertIn("baseline 2", self.assert_accepts())

    def test_a_missing_baseline_file_fails_rather_than_defaulting(self):
        # RED. The defect this replaces was a baseline of 85 compiled into the
        # checker while the real debt was 0, which left 85 slack nobody could
        # see. A built-in fallback would restore exactly that, so there is none.
        self.baseline_path.unlink()
        self.write_item(BASE_DEFECT)
        self.assert_rejects("retirement-baseline-unreadable")
        # GREEN: recording the count puts it back.
        self.write_baseline(0)
        self.assert_accepts()

    def test_an_unparseable_baseline_file_fails(self):
        self.baseline_path.write_text("# only a comment\n", encoding="utf-8")
        self.write_item(BASE_DEFECT)
        self.assert_rejects("retirement-baseline-unreadable")
        self.write_baseline(0)
        self.assert_accepts()

    def test_a_baseline_of_zero_behaves_as_a_hard_requirement(self):
        # This is the state recorded on 2026-09-09: 0 defects with no
        # `retires_when`, so the ratchet has no slack left in it at all.
        self.write_baseline(0)
        self.write_item(BASE_DEFECT, retires_when=None)
        code, output = self.run_hub("lint")
        self.assertEqual(code, 1)
        self.assertIn("retirement debt rose from 0 to 1", output)
        self.write_item(BASE_DEFECT)
        self.assert_accepts()


# --------------------------------------------------------------------------
# render / check / list
# --------------------------------------------------------------------------


PROSE = """---
title: "Roadmap"
---

# Roadmap

Hand-written prose above the block, with a `|` pipe and a {brace}.

<!-- hub:generated:items:state=ready -->
stale text nobody updated
<!-- /hub:generated:items:state=ready -->

Hand-written prose below the block.
"""


class TestRender(QueueTestCase):
    def test_render_replaces_the_block_and_touches_nothing_else(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/roadmap.md", PROSE)
        before = path.read_text(encoding="utf-8")
        code, output = self.run_hub("render")
        self.assertEqual(code, 0, output)
        after = path.read_text(encoding="utf-8")

        head_before, _, _ = before.partition("<!-- hub:generated:")
        head_after, _, _ = after.partition("<!-- hub:generated:")
        self.assertEqual(head_before, head_after)
        tail_before = before.rpartition("<!-- /hub:generated:items:state=ready -->")[2]
        tail_after = after.rpartition("<!-- /hub:generated:items:state=ready -->")[2]
        self.assertEqual(tail_before, tail_after)

        self.assertNotIn("stale text nobody updated", after)
        self.assertIn("**B-53** — Fix the thing", after)

    def test_render_is_idempotent(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/roadmap.md", PROSE)
        self.run_hub("render")
        once = path.read_text(encoding="utf-8")
        code, _ = self.run_hub("render")
        self.assertEqual(code, 0)
        self.assertEqual(once, path.read_text(encoding="utf-8"))

    def test_render_writes_a_do_not_edit_line_naming_the_command(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/roadmap.md", PROSE)
        self.run_hub("render")
        self.assertIn(hub_queue.RENDER_COMMAND, path.read_text(encoding="utf-8"))

    def test_filters_alternatives_and_formats(self):
        self.write_item(BASE_DEFECT)
        self.write_item(BASE_DEFECT, id="B-54", filename="B-54.yaml", legacy="'#54'", state="done")
        self.write_item(BASE_STREAM)

        path = self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:items:kind=defect,state=ready|done,format=ids -->\n"
            "<!-- /hub:generated:items:kind=defect,state=ready|done,format=ids -->\n\n"
            "<!-- hub:generated:items:kind=stream,format=table,fields=id|title|state -->\n"
            "<!-- /hub:generated:items:kind=stream,format=table,fields=id|title|state -->\n\n"
            "<!-- hub:generated:queue-summary -->\n<!-- /hub:generated:queue-summary -->\n\n"
            "<!-- hub:generated:retirement-debt -->\n<!-- /hub:generated:retirement-debt -->\n",
        )
        code, output = self.run_hub("render")
        self.assertEqual(code, 0, output)
        text = path.read_text(encoding="utf-8")
        self.assertIn("B-53, B-54", text)
        self.assertIn("| id | title | state |", text)
        self.assertIn("| S-12 | Hub coordination | icebox |", text)
        self.assertIn("| ready | 1 | 1 |", text)
        self.assertIn("Defects with no `retires_when`: **0**", text)

    def test_empty_result_uses_the_empty_sentence(self):
        self.write_item(BASE_DEFECT, state="done")
        path = self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:items:state=ready,empty=Nothing is ready -->\n"
            "<!-- /hub:generated:items:state=ready,empty=Nothing is ready -->\n",
        )
        self.run_hub("render")
        self.assertIn("Nothing is ready", path.read_text(encoding="utf-8"))

    def test_unknown_block_name_is_an_error_naming_the_file(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:whatever -->\n<!-- /hub:generated:whatever -->\n",
        )
        code, output = self.run_hub("render")
        self.assertEqual(code, 2)
        self.assertIn("knowledge/views.md", output)
        self.assertIn("unknown block name", output)

    def test_unknown_filter_key_is_an_error(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:items:owner=brett -->\n<!-- /hub:generated:items:owner=brett -->\n",
        )
        code, output = self.run_hub("render")
        self.assertEqual(code, 2)
        self.assertIn("'owner'", output)

    def test_unpaired_marker_is_an_error(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/views.md", "<!-- hub:generated:queue-summary -->\nno closer\n")
        code, output = self.run_hub("render")
        self.assertEqual(code, 2)
        self.assertIn("do not pair up", output)

    def test_render_refuses_to_run_on_a_queue_that_does_not_parse(self):
        self.write_raw("B-53.yaml", "this is not the schema\n")
        self.write_prose("knowledge/roadmap.md", PROSE)
        code, output = self.run_hub("render")
        self.assertEqual(code, 2)
        self.assertIn("lint", output)


class TestCheck(QueueTestCase):
    """`check` is the only mechanism in the design that stops the measured drift.

    Section 9.1 measured 5 stale copies of metasalmon's version across 10 files
    on 2026-09-05. Every one of them was a passage a reader had to notice. This
    test is the demonstration that the build notices instead.
    """

    def test_drift_fails_and_names_file_block_and_fix(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/roadmap.md", PROSE)
        code, output = self.run_hub("check")
        self.assertEqual(code, 1)
        self.assertIn("knowledge/roadmap.md", output)
        self.assertIn("hub:generated:items:state=ready", output)
        self.assertIn(hub_queue.RENDER_COMMAND, output)

    def test_check_passes_after_render(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/roadmap.md", PROSE)
        self.assertEqual(self.run_hub("render")[0], 0)
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)
        self.assertIn("OK", output)

    def test_check_notices_a_queue_edit_that_prose_has_not_followed(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/roadmap.md", PROSE)
        self.run_hub("render")
        self.assertEqual(self.run_hub("check")[0], 0)
        # The item moves on. This is the exact shape of the measured failure:
        # the state changed and the prose copy did not.
        self.write_item(BASE_DEFECT, state="done")
        code, output = self.run_hub("check")
        self.assertEqual(code, 1)
        self.assertIn("no longer matches the hub queue", output)

    def test_check_does_not_write(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/roadmap.md", PROSE)
        before = path.read_text(encoding="utf-8")
        self.run_hub("check")
        self.assertEqual(before, path.read_text(encoding="utf-8"))

    def test_files_without_markers_are_left_alone(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/orientation.md", "# Orientation\n\nNo markers here.\n")
        before = path.read_text(encoding="utf-8")
        self.assertEqual(self.run_hub("check")[0], 0)
        self.run_hub("render")
        self.assertEqual(before, path.read_text(encoding="utf-8"))


class TestNamedBlocks(QueueTestCase):
    """The four block names `queue/config.yaml` declares must render.

    They are the coordination point between this renderer and the prose files,
    which are written by someone else. A name declared in the configuration and
    unknown here fails the whole render with `unknown block name`, so each one
    is pinned.
    """

    def setUp(self):
        super().setUp()
        self.write_item(BASE_DEFECT, state="ready")
        self.write_item(
            BASE_DEFECT, id="B-54", filename="B-54.yaml", legacy="'#54'", state="done"
        )
        self.write_item(BASE_STREAM)
        self.write_item(BASE_QUESTION)

    def render_named(self, name):
        path = self.write_prose(
            "knowledge/views.md",
            f"<!-- hub:generated:{name} -->\n<!-- /hub:generated:{name} -->\n",
        )
        code, output = self.run_hub("render")
        self.assertEqual(code, 0, output)
        return path.read_text(encoding="utf-8")

    def test_every_configured_block_name_renders(self):
        for name in ("ready-queue", "stream-status", "open-defects", "needs-brett"):
            with self.subTest(block=name):
                text = self.render_named(name)
                self.assertIn(f"<!-- hub:generated:{name} -->", text)
                self.assertIn(hub_queue.RENDER_COMMAND, text)

    def test_ready_queue_holds_only_ready_and_claimable_items(self):
        text = self.render_named("ready-queue")
        self.assertIn("B-53", text)
        self.assertNotIn("B-54", text)
        self.assertNotIn("Q-21", text)

    def test_open_defects_excludes_done(self):
        text = self.render_named("open-defects")
        self.assertIn("| B-53 |", text)
        self.assertNotIn("| B-54 |", text)

    def test_ready_queue_says_why_it_is_empty(self):
        for path in self.queue.iterdir():
            path.unlink()
        self.write_item(BASE_QUESTION)
        text = self.render_named("ready-queue")
        self.assertIn("Nothing is ready to claim", text)
        self.assertIn("only when Brett promotes an item", text)


class TestMembersCrossCheck(QueueTestCase):
    """The domain card's role table must name exactly the configured members.

    `members:` in the queue configuration is the single source of the member
    list (2026-11-24); the card renders it and keeps a hand-written role table,
    the one hand-written list of members left. This comparison is what keeps
    that table from becoming a stale copy, and these are its RED
    demonstrations.
    """

    CARD = (
        "# The salmon data ecosystem\n\n"
        "| Repo | Role |\n"
        "|---|---|\n"
        "| `metasalmon` (this repo) | The hub |\n"
        "| `smn-data-pkg` | The specification |\n"
        "\nProse after the table.\n"
    )

    def write_config(self, repos):
        """Write the members block, and the participation table it copies.

        The `solo:` verdicts are written to agree with the table so that these
        tests fail for membership drift and nothing else. `TestSoloCrossCheck`
        owns the RED demonstrations for the solo column itself.
        """
        lines = ["# configuration", "members:"]
        for repo in repos:
            lines.append(f"  - repo: {repo}")
            lines.append("    org: salmon-data-mobilization")
            lines.append("    forge: github")
            lines.append("    solo: true")
        path = self.root / "queue" / "config.yaml"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        self.write_policy({repo: True for repo in repos})

    def write_card(self, text=None):
        path = self.root / "knowledge" / "domains" / "salmon-data-ecosystem.md"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text if text is not None else self.CARD, encoding="utf-8")

    def test_a_configured_member_with_no_role_row(self):
        # The admission shape: an entry added to the source with no role row.
        self.write_item(BASE_DEFECT)
        self.write_card()
        self.write_config(["metasalmon", "smn-data-pkg", "invented-repo"])
        output = self.assert_rejects("members-drift")
        self.assertIn("'invented-repo'", output)
        self.assertIn("the configuration is the source of membership", output)
        self.assertIn("add the row", output)
        self.write_config(["metasalmon", "smn-data-pkg"])
        self.assert_accepts()

    def test_a_role_row_for_a_repository_that_is_not_a_member(self):
        self.write_item(BASE_DEFECT)
        self.write_card()
        self.write_config(["metasalmon"])
        output = self.assert_rejects("members-drift")
        self.assertIn("'smn-data-pkg'", output)
        self.assertIn("delete the row", output)
        self.write_config(["metasalmon", "smn-data-pkg"])
        self.assert_accepts()

    def test_an_unreadable_allowlist_fails_rather_than_passing_quietly(self):
        # A cross-check that cannot find its source must say so. Failing open
        # here would leave the configuration's safety claim true-looking and
        # false, which is worse than having no check.
        self.write_item(BASE_DEFECT)
        self.write_card("# The salmon data ecosystem\n\nNo table at all.\n")
        self.write_config(["metasalmon"])
        self.assert_rejects("members-unreadable")
        self.write_card()
        self.write_config(["metasalmon", "smn-data-pkg"])
        self.assert_accepts()

    def test_a_missing_card_fails(self):
        self.write_item(BASE_DEFECT)
        self.write_config(["metasalmon"])
        self.assert_rejects("members-card-missing")
        self.write_card()
        self.write_config(["metasalmon", "smn-data-pkg"])
        self.assert_accepts()

    def test_check_reports_members_drift_too(self):
        self.write_item(BASE_DEFECT)
        self.write_card()
        self.write_config(["metasalmon"])
        code, output = self.run_hub("check")
        self.assertEqual(code, 1)
        self.assertIn("members-drift", output)

    def test_no_configuration_means_no_cross_check(self):
        self.write_item(BASE_DEFECT)
        self.assert_accepts()


class TestSoloCrossCheck(QueueTestCase):
    """`solo:` is the one fact the standing write authorization turns on.

    Where it is true an agent may push a work branch and open one draft pull
    request without asking; where it is false it prepares the diff and waits for
    Brett. Until 2026-09-10 that fact was stated in prose in two places and in
    the queue configuration in none, so the client's own configuration could not
    answer the question the client's protocol is scoped by.

    `HUB.md` governs. These are the RED demonstrations that keep the
    configuration's copy honest, and the asymmetry is the part worth reading:
    an unmeasured `true` fails and an unmeasured `false` passes, because
    `HUB.md` says a repository whose participation cannot be determined is
    shared.

    RETIRES WHEN: the participation test stops gating writes, or a client that
    can ask the forge who has contributed replaces the recorded answer with a
    measured one.
    """

    def write_card(self, repos):
        rows = "".join(f"| `{repo}` | A role |\n" for repo in repos)
        path = self.root / "knowledge" / "domains" / "salmon-data-ecosystem.md"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            "# The salmon data ecosystem\n\n| Repo | Role |\n|---|---|\n" + rows,
            encoding="utf-8",
        )

    def write_world(self, members, grants=None, card=True, policy=True):
        """`members` maps repo -> the literal `solo:` text, or None to omit it."""
        lines = ["# configuration", "members:"]
        for repo, solo in members.items():
            lines.append(f"  - repo: {repo}")
            lines.append("    org: salmon-data-mobilization")
            lines.append("    forge: github")
            if solo is not None:
                lines.append(f"    solo: {solo}")
        path = self.root / "queue" / "config.yaml"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        if card:
            self.write_card(list(members))
        if policy:
            self.write_policy(grants if grants is not None else {})
        self.write_item(BASE_DEFECT)

    def test_a_verdict_that_disagrees_with_the_table(self):
        self.write_world({"metasalmon": "true"}, {"metasalmon": False})
        output = self.assert_rejects("solo-drift")
        self.assertIn("the table governs", output)
        self.write_world({"metasalmon": "false"}, {"metasalmon": False})
        self.assert_accepts()

    def test_the_drift_is_caught_in_the_other_direction_too(self):
        # A repository the table says is solo, recorded here as shared, is not a
        # safety problem but it is still a wrong copy, and a cross-check that
        # only fires one way teaches readers to trust the file in front of them.
        self.write_world({"metasalmon": "false"}, {"metasalmon": True})
        self.assert_rejects("solo-drift")
        self.write_world({"metasalmon": "true"}, {"metasalmon": True})
        self.assert_accepts()

    def test_a_member_with_no_verdict_at_all(self):
        self.write_world({"metasalmon": None}, {"metasalmon": True})
        output = self.assert_rejects("solo-missing")
        self.assertIn("metasalmon", output)
        self.write_world({"metasalmon": "true"}, {"metasalmon": True})
        self.assert_accepts()

    def test_a_verdict_that_is_not_a_lowercase_boolean(self):
        self.write_world({"metasalmon": "yes"}, {"metasalmon": True})
        self.assert_rejects("solo-type")
        self.write_world({"metasalmon": "true"}, {"metasalmon": True})
        self.assert_accepts()

    def test_claiming_solo_with_nothing_measured_fails(self):
        # The asymmetry, RED half. `salmon-science-foundry` is the live case:
        # its repository does not exist, so nobody has measured who works in it.
        self.write_world(
            {"metasalmon": "true", "salmon-science-foundry": "true"},
            {"metasalmon": True},
        )
        output = self.assert_rejects("solo-unsourced")
        self.assertIn("salmon-science-foundry", output)
        self.assertIn("a grant that nothing measured", output)

    def test_recording_shared_with_nothing_measured_passes(self):
        # The asymmetry, GREEN half, and it is the live configuration's shape.
        # `HUB.md` says a repository whose participation cannot be determined is
        # shared, so an unmeasured `false` is the correct answer rather than a
        # gap to be filled.
        #
        # NAMES ITS RULE, because this is the one pair in the file that spans
        # two methods: the RED half is the method above, and without `for_rules`
        # the coverage audit cannot see that these two belong together. Keeping
        # them as two named methods is clearer than cramming an asymmetry into
        # one, so the association is declared instead of inferred.
        self.write_world(
            {"metasalmon": "true", "salmon-science-foundry": "false"},
            {"metasalmon": True},
        )
        self.assert_accepts(for_rules=("solo-unsourced",))

    def test_a_missing_policy_file_fails(self):
        self.write_world({"metasalmon": "true"}, policy=False)
        self.assert_rejects("solo-source-missing")
        self.write_policy({"metasalmon": True})
        self.assert_accepts()

    def test_a_policy_file_with_no_table_fails_rather_than_passing_quietly(self):
        self.write_world({"metasalmon": "true"}, policy=False)
        (self.root / hub_queue.HUB_POLICY_FILE).write_text(
            "# Hub\n\nNo participation table at all.\n", encoding="utf-8"
        )
        self.assert_rejects("solo-unreadable")
        self.write_policy({"metasalmon": True})
        self.assert_accepts()

    def test_a_verdict_cell_that_is_neither_yes_nor_no_fails(self):
        self.write_world({"metasalmon": "true"}, policy=False)
        (self.root / hub_queue.HUB_POLICY_FILE).write_text(
            "## The standing authorization\n\n"
            "| Repository | Others who have participated | Grant applies |\n"
            "|---|---|---|\n"
            "| `metasalmon` | none | probably |\n",
            encoding="utf-8",
        )
        output = self.assert_rejects("solo-unreadable")
        self.assertIn("neither yes nor no", output)
        self.write_policy({"metasalmon": True})
        self.assert_accepts()

    def test_check_reports_solo_drift_too(self):
        self.write_world({"metasalmon": "true"}, {"metasalmon": False})
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("solo-drift", output)

    def test_no_configuration_means_no_cross_check(self):
        self.write_item(BASE_DEFECT)
        self.assert_accepts()


class TestMemberDuplicateFields(QueueTestCase):
    """A key stated twice in one member entry is an error, and no value is read.

    THE DEFECT THIS PINS, reported by Codex on pull request #110 on 2026-09-10.
    `queue/config.yaml` has two readers written apart: this linter and
    `members_list()` in the `hub` client. On a member reading `solo: false`
    then `solo: true`, the linter kept the first (`setdefault`) and the client
    keeps the last (its awk reassigns on every match), so lint compared `false`
    against `HUB.md`, agreed, and printed OK, while `hub claim` read `true` and
    would push a branch and open a draft pull request into a shared repository.
    The file that passed review was not the file the client ran.

    These tests do not run the client; nothing in this file runs a shell. The
    disagreement was reproduced on 2026-09-10 by feeding the fixture below to
    both parsers, and what is pinned here is that this program refuses to
    choose, which is what makes the disagreement impossible rather than merely
    unlikely.

    RETIRES WHEN: the client and the linter share one parser of the members
    block, or the block moves to a format with exactly one reader.
    """

    def write_world(self, member_lines, grants=None):
        """Write one member entry from raw lines, plus its card row and policy row.

        `member_lines` are the lines under `- repo: metasalmon`, verbatim, so a
        test controls exactly which line a duplicate lands on: the entry starts
        at line 3 of the file and its first field is line 4.
        """
        lines = ["# configuration", "members:", "  - repo: metasalmon", *member_lines]
        path = self.root / "queue" / "config.yaml"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        card = self.root / "knowledge" / "domains" / "salmon-data-ecosystem.md"
        card.parent.mkdir(parents=True, exist_ok=True)
        card.write_text(
            "# The salmon data ecosystem\n\n| Repo | Role |\n|---|---|\n"
            "| `metasalmon` | The hub |\n",
            encoding="utf-8",
        )
        self.write_policy(grants if grants is not None else {"metasalmon": True})
        self.write_item(BASE_DEFECT)
        return path

    def test_a_duplicated_solo_is_an_error_naming_member_key_and_both_lines(self):
        # The Codex scenario verbatim: the table says the repository is shared,
        # `solo: false` is line 6 and `solo: true` is line 7. A linter keeping
        # the first agrees with the table and prints OK -- which is the RED
        # half of this test against the old code -- while the client keeps the
        # last and would push. Either choice is a claim about which line the
        # client reads, so the rule is to make neither.
        self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: false",
            "    solo: true",
        ], grants={"metasalmon": False})
        output = self.assert_rejects("members-duplicate-field")
        self.assertIn("'metasalmon'", output)
        self.assertIn("'solo'", output)
        self.assertIn("lines 6 and 7", output)
        # One fault, one report: the dropped key must not also read as missing
        # or as drifting from the table.
        self.assertNotIn("solo-missing", output)
        self.assertNotIn("solo-drift", output)
        self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: false",
        ], grants={"metasalmon": False})
        self.assert_accepts()

    def test_neither_occurrence_is_read(self):
        path = self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: false",
            "    solo: true",
        ])
        (row,) = hub_queue.read_config_member_rows(path)
        self.assertNotIn("solo", row.fields)
        self.assertEqual(row.duplicates, {"solo": [6, 7]})

    def test_a_duplicate_of_any_other_key_is_an_error_too(self):
        # `forge` gates the GitLab member the way `solo` gates the shared ones,
        # and the client reassigns it on every match exactly as it does `solo`.
        # The rule is about repeated keys, not about one key.
        self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: gitlab",
            "    solo: true",
            "    forge: github",
        ])
        output = self.assert_rejects("members-duplicate-field")
        self.assertIn("'forge'", output)
        self.assertIn("lines 5 and 7", output)
        self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: true",
        ])
        self.assert_accepts()

    def test_a_restated_repo_is_a_duplicate_not_a_rename(self):
        # The client would rename the row to the later value; this program
        # keeps the entry under the `- repo:` line it started on and reports
        # the restatement, so the members cross-check does not see a phantom.
        self.write_world([
            "    repo: metasalmonpy",
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: true",
        ])
        output = self.assert_rejects("members-duplicate-field")
        self.assertIn("'repo'", output)
        self.assertIn("lines 3 and 4", output)
        self.assertNotIn("members-drift", output)

    def test_a_key_stated_three_times_names_every_line(self):
        self.write_world([
            "    solo: true",
            "    org: salmon-data-mobilization",
            "    solo: false",
            "    forge: github",
            "    solo: true",
        ])
        output = self.assert_rejects("members-duplicate-field")
        self.assertIn("lines 4, 6 and 8", output)

    def test_a_value_less_repeat_is_still_a_duplicate(self):
        # Found in review of the first version of this check, 2026-09-10. The
        # client's awk matches a field line on its key alone and reassigns the
        # value to whatever follows the colon, so a bare `solo:` after
        # `solo: true` makes the client read `solo` as the empty string and
        # `member_solo_for_repo` answer no. The first version counted only
        # lines with a value, saw one `solo`, and printed OK. Both orders are
        # pinned because the client keeps the last line whichever it is.
        for lines in (["    solo: true", "    solo:"], ["    solo:", "    solo: true"]):
            with self.subTest(order=lines):
                self.write_world(["    org: salmon-data-mobilization", "    forge: github", *lines])
                output = self.assert_rejects("members-duplicate-field")
                self.assertIn("'solo'", output)
                self.assertIn("lines 6 and 7", output)
                self.assertNotIn("solo-missing", output)

    def test_a_single_value_less_solo_is_unstated_not_a_type_error(self):
        # A bare `solo:` on its own. The bash reader yields the empty string for
        # it (`clean(substr("solo:", 6))` is ""), and the client answers no from
        # that, so nothing is granted; lint reports the key as unstated on the
        # line that states it, so the file gets fixed rather than being read as
        # "no key" by one reader and "empty value" by the other. `solo: # later`
        # is the same case: the client strips the comment and reads "".
        for bare in ("    solo:", "    solo: # to be measured"):
            with self.subTest(line=bare):
                self.write_world(["    org: salmon-data-mobilization", "    forge: github", bare])
                output = self.assert_rejects("solo-missing")
                self.assertIn("queue/config.yaml:6: [solo-missing]", output)
                self.assertIn("no value", output)
                self.assertNotIn("solo-type", output)
                self.assertNotIn("members-duplicate-field", output)
        self.write_world(["    org: salmon-data-mobilization", "    forge: github", "    solo: true"])
        self.assert_accepts()

    def test_check_reports_a_duplicate_field_too(self):
        self.write_world([
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: false",
            "    solo: true",
        ], grants={"metasalmon": False})
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("members-duplicate-field", output)


def member_config(members, blocks=()) -> str:
    """A queue configuration whose `members:` block lists `members`.

    Each entry is a repository name, or a `(repo, org, forge)` tuple when the
    organization or forge matters to the test (`None` leaves the key out).
    Every member reads `solo: false`, which needs no participation row.
    `blocks` are `(block, target)` pairs for `generated_blocks:`.
    """
    lines = ["# configuration", "members:"]
    for member in members:
        repo, org, forge = (
            member if isinstance(member, tuple) else (member, "salmon-data-mobilization", "github")
        )
        lines.append(f"  - repo: {repo}")
        if org is not None:
            lines.append(f"    org: {org}")
        if forge is not None:
            lines.append(f"    forge: {forge}")
        lines.append("    solo: false")
    if blocks:
        lines += ["", "generated_blocks:"]
        for block, target in blocks:
            lines += [f"  - block: {block}", f"    target: {target}"]
    return "\n".join(lines) + "\n"


class MemberBlockCase(QueueTestCase):
    """Shared fixture for the two member blocks.

    `write_world` writes everything `check` reads besides the block itself -- the
    configuration declaring the block, the domain card's role table naming the
    same members, and `HUB.md` -- so that `check` fails only for the drift a
    test introduces and not for a missing neighbour.
    """

    BLOCK = ""
    TARGET = ""

    def markers(self) -> str:
        return f"<!-- hub:generated:{self.BLOCK} -->\n<!-- /hub:generated:{self.BLOCK} -->\n"

    def write_config(self, members):
        path = self.root / hub_queue.QUEUE_CONFIG_FILE
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(member_config(members, [(self.BLOCK, self.TARGET)]), encoding="utf-8")

    def write_world(self, members):
        self.write_config(members)
        repos = [m[0] if isinstance(m, tuple) else m for m in members]
        table = "| Repo | Role |\n|---|---|\n" + "".join(f"| `{r}` | A role |\n" for r in repos)
        if self.TARGET == hub_queue.DOMAIN_CARD_FILE:
            self.write_prose(self.TARGET, self.markers() + "\n" + table)
        else:
            self.write_prose(hub_queue.DOMAIN_CARD_FILE, table)
            self.write_prose(self.TARGET, self.markers())
        self.write_policy({repo: False for repo in repos})

    def render(self) -> str:
        code, output = self.run_hub("render")
        self.assertEqual(code, 0, output)
        return (self.root / self.TARGET).read_text(encoding="utf-8")


class TestMemberCountBlock(MemberBlockCase):
    """The member count is generated from `members:` in the queue configuration.

    It exists because that number is one that actually drifted: the bundle said
    eight after the ninth member was admitted on 2026-09-05, and on 2026-11-24
    the tenth admission left a hand-written copy stale through three review
    rounds. Until that day this block counted the domain card's table; the
    configuration became the single source then.

    RETIRES WHEN: membership stops being a list in `queue/config.yaml`.
    """

    BLOCK = "member-count"
    TARGET = "knowledge/roadmap.md"

    def test_the_count_is_spelled_out_and_comes_from_the_configuration(self):
        self.write_item(BASE_DEFECT)
        self.write_world([f"repo-{n}" for n in range(9)])
        self.assertIn("has **nine** member repositories", self.render())

    def test_the_domain_card_table_is_not_what_is_counted(self):
        # The source moved on 2026-11-24. A card with more rows than the
        # configuration has members must not change the count.
        self.write_item(BASE_DEFECT)
        self.write_world([f"repo-{n}" for n in range(7)])
        self.write_config(["repo-0", "repo-1"])
        self.assertIn("has **two** member repositories", self.render())

    def test_admitting_a_member_changes_the_rendered_sentence(self):
        # RED for the drift itself: the configuration gains a member and the
        # prose must move with it, which is the whole reason it is generated.
        self.write_item(BASE_DEFECT)
        self.write_world([f"repo-{n}" for n in range(8)])
        self.assertIn("**eight**", self.render())
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)
        self.write_world([f"repo-{n}" for n in range(9)])
        self.write_prose(self.TARGET, (self.root / self.TARGET).read_text(encoding="utf-8"))
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("`hub:generated:member-count`", output)
        self.assertIn("`members:` in queue/config.yaml is the source", output)

    def test_one_member_is_singular(self):
        self.write_item(BASE_DEFECT)
        self.write_world(["metasalmon"])
        self.assertIn("has **one** member repository.", self.render())

    def test_a_configuration_that_cannot_be_counted_fails_rather_than_rendering_zero(self):
        self.write_item(BASE_DEFECT)
        self.write_world(["metasalmon"])
        (self.root / hub_queue.QUEUE_CONFIG_FILE).write_text(
            "# configuration\nlocks_repo: x\n", encoding="utf-8"
        )
        code, output = self.run_hub("render")
        self.assertEqual(code, 2, output)
        self.assertIn("no `members:` entries", output)

    def test_a_missing_configuration_fails_rather_than_rendering_zero(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(self.TARGET, self.markers())
        code, output = self.run_hub("render")
        self.assertEqual(code, 2, output)
        self.assertIn("is not present", output)


class TestMemberListBlock(MemberBlockCase):
    """The member list is generated from `members:` too, with org and forge.

    It replaces the hand-written lists the bundle carried on 2026-11-24 (the
    domain card's header and `knowledge/index.md`'s opening sentence), each of
    which had to be edited by hand at every admission.

    RETIRES WHEN: membership stops being a list in `queue/config.yaml`.
    """

    BLOCK = "member-list"
    TARGET = hub_queue.DOMAIN_CARD_FILE

    def test_each_member_renders_with_its_organization_and_forge_in_order(self):
        self.write_item(BASE_DEFECT)
        self.write_world(
            [
                "metasalmon",
                ("psc-salmon-vocabularies", "pacific-salmon-commission/psc-data-systems", "gitlab"),
                ("dfo-salmon-ontology", "dfo-pacific-science", "github"),
            ]
        )
        text = self.render()
        self.assertIn("| Repository | Organization | Forge |", text)
        rows = [line for line in text.splitlines() if line.startswith("| [")]
        self.assertEqual(
            rows,
            [
                "| [`metasalmon`](https://github.com/salmon-data-mobilization/metasalmon) "
                "| `salmon-data-mobilization` | GitHub |",
                "| [`psc-salmon-vocabularies`](https://gitlab.com/pacific-salmon-commission/"
                "psc-data-systems/psc-salmon-vocabularies) "
                "| `pacific-salmon-commission/psc-data-systems` | GitLab |",
                "| [`dfo-salmon-ontology`](https://github.com/dfo-pacific-science/"
                "dfo-salmon-ontology) | `dfo-pacific-science` | GitHub |",
            ],
        )
        # The role table outside the block is left exactly as it was.
        self.assertIn("| `metasalmon` | A role |", text)
        self.assertEqual(self.run_hub("check")[0], 0)

    def test_a_placeholder_organization_is_named_as_missing_and_not_linked(self):
        self.write_item(BASE_DEFECT)
        self.write_world(
            [("salmon-science-foundry", "PLACEHOLDER-institute-organization-not-yet-created", "github")]
        )
        text = self.render()
        self.assertIn("| `salmon-science-foundry` | *not yet created* | GitHub |", text)
        self.assertNotIn("PLACEHOLDER", text)

    def test_an_unknown_forge_renders_by_name_without_a_link(self):
        self.write_item(BASE_DEFECT)
        self.write_world([("somewhere", "an-org", "codeberg")])
        self.assertIn("| `somewhere` | `an-org` | codeberg |", self.render())

    def test_a_member_with_no_forge_stops_the_render(self):
        self.write_item(BASE_DEFECT)
        self.write_world([("metasalmon", "salmon-data-mobilization", None)])
        code, output = self.run_hub("render")
        self.assertEqual(code, 2, output)
        self.assertIn("no single `forge:` value", output)

    def test_a_new_member_makes_the_rendered_list_stale(self):
        self.write_item(BASE_DEFECT)
        self.write_world(["metasalmon"])
        self.render()
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)
        rendered = (self.root / self.TARGET).read_text(encoding="utf-8")
        self.write_config(["metasalmon", "smn-sci-plgn"])
        self.write_prose(
            self.TARGET, rendered.replace("| `metasalmon` | A role |\n",
                                          "| `metasalmon` | A role |\n| `smn-sci-plgn` | A role |\n")
        )
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("`hub:generated:member-list`", output)
        self.assertIn("`members:` in queue/config.yaml is the source", output)


class TestConfiguredBlocksExist(QueueTestCase):
    """A block the configuration declares must be present in its target file.

    THE DEFECT THIS PINS, measured 2026-09-09. `check` walked the prose files,
    skipped every file with no `hub:generated:` marker, compared what was left,
    and printed "OK: every generated block matches the hub queue".
    `generated_blocks` in the configuration was never read by any code path. The
    repository had zero markers in it, so the guard walked nothing, compared
    nothing, and reported success. Green meant nothing at all.

    The first test below is that exact repository state, and it is the one that
    matters: a configured block with no marker anywhere has to fail.

    RETIRES WHEN: `generated_blocks` is deleted from the queue configuration
    because no prose file restates queue state any more.
    """

    CARD = (
        "# The salmon data ecosystem\n\n"
        "| Repo | Role |\n"
        "|---|---|\n"
        "| `metasalmon` (this repo) | The hub |\n"
        "\nProse after the table.\n"
    )

    def write_world(self, blocks, targets):
        """Write a card, a matching members list, `blocks`, and `targets`."""
        card = self.root / "knowledge" / "domains" / "salmon-data-ecosystem.md"
        card.parent.mkdir(parents=True, exist_ok=True)
        card.write_text(self.CARD, encoding="utf-8")

        lines = [
            "# configuration",
            "members:",
            "  - repo: metasalmon",
            "    org: salmon-data-mobilization",
            "    forge: github",
            "    solo: true",
            "",
            "generated_blocks:",
        ]
        for block, target in blocks:
            lines.append(f"  - block: {block}")
            if target is not None:
                lines.append(f"    target: {target}")
        config = self.root / "queue" / "config.yaml"
        config.parent.mkdir(parents=True, exist_ok=True)
        config.write_text("\n".join(lines) + "\n", encoding="utf-8")

        # A fixture that writes a configuration must also write the
        # participation table the `solo:` column copies, and here the file that
        # carries that table is also the block target, so the two are composed
        # rather than one overwriting the other.
        for relpath, text in targets.items():
            if relpath == hub_queue.HUB_POLICY_FILE:
                self.write_policy({"metasalmon": True}, body="\n" + text)
            else:
                self.write_prose(relpath, text)
        if hub_queue.HUB_POLICY_FILE not in targets:
            self.write_policy({"metasalmon": True})

    @staticmethod
    def markers(name):
        return f"<!-- hub:generated:{name} -->\n<!-- /hub:generated:{name} -->\n"

    def test_a_configured_block_with_no_marker_anywhere_fails(self):
        # RED, and this is the blocker verbatim: the configuration declares a
        # block, the repository carries no markers at all, and the old `check`
        # printed OK.
        self.write_item(BASE_DEFECT)
        self.write_world([("queue-summary", "HUB.md")], {"HUB.md": "# Hub\n\nNo markers.\n"})
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertNotIn("OK: every generated block matches", output)
        self.assertIn("queue-summary", output)
        self.assertIn("HUB.md", output)
        self.assertIn("not a skip", output)

        # GREEN: adding the marker pair and rendering it satisfies the check.
        self.write_policy({"metasalmon": True}, body="\n" + self.markers("queue-summary"))
        self.assertEqual(self.run_hub("render")[0], 0)
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)
        self.assertIn("OK", output)

    def test_the_marker_must_be_in_the_configured_target_not_merely_somewhere(self):
        self.write_item(BASE_DEFECT)
        self.write_world(
            [("queue-summary", "HUB.md")],
            {
                "HUB.md": "# Hub\n\nNo markers.\n",
                "knowledge/elsewhere.md": self.markers("queue-summary"),
            },
        )
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("HUB.md", output)

    def test_half_a_marker_pair_is_reported_as_missing(self):
        self.write_item(BASE_DEFECT)
        self.write_world(
            [("queue-summary", "HUB.md")],
            {"HUB.md": "# Hub\n\n<!-- hub:generated:queue-summary -->\n"},
        )
        code, output = self.run_hub("check")
        # Exit 2 rather than 1: the presence check names the half-pair first,
        # then the renderer refuses the file outright because an opener with no
        # closer delimits nothing it could rewrite. Both are failures and the
        # order is what makes the message readable.
        self.assertNotEqual(code, 0, output)
        self.assertIn("only one half", output)
        self.assertIn("do not pair up", output)

    def test_a_configured_target_that_does_not_exist_fails(self):
        # The target is deliberately not `HUB.md`: every fixture that writes a
        # configuration also writes `HUB.md`, because the `solo:` cross-check
        # reads the participation table there, so `HUB.md` can no longer stand
        # in for a file that is absent.
        self.write_item(BASE_DEFECT)
        self.write_world([("queue-summary", "knowledge/absent.md")], {})
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("does not exist", output)

    def test_a_configured_block_with_no_target_fails(self):
        self.write_item(BASE_DEFECT)
        self.write_world([("queue-summary", None)], {})
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("declares no `target:`", output)

    def test_a_configuration_declaring_no_blocks_fails(self):
        # A configuration with the key absent leaves `check` with nothing to
        # look for, which is the same silence in a different place.
        self.write_item(BASE_DEFECT)
        card = self.root / "knowledge" / "domains" / "salmon-data-ecosystem.md"
        card.parent.mkdir(parents=True, exist_ok=True)
        card.write_text(self.CARD, encoding="utf-8")
        config = self.root / "queue" / "config.yaml"
        config.parent.mkdir(parents=True, exist_ok=True)
        config.write_text(
            "members:\n  - repo: metasalmon\n    org: salmon-data-mobilization\n"
            "    forge: github\n",
            encoding="utf-8",
        )
        code, output = self.run_hub("check")
        self.assertEqual(code, 1, output)
        self.assertIn("generated-blocks-unreadable", output)

    def test_every_block_the_real_configuration_declares_is_renderable(self):
        # Every block the real configuration promises must actually render.
        #
        # This asserted membership of BLOCK_ALIASES until 2026-09-09 and failed
        # the moment the configuration was trimmed to the one block that has a
        # marker, because `member-count` is dispatched by name in render_block
        # rather than aliased. The narrower assertion was testing how the
        # renderer is wired rather than what it can do, which is the shape of
        # test that fails on a correct change. Renderability is the property
        # the configuration actually promises.
        real = Path(__file__).resolve().parent.parent.parent / "queue" / "config.yaml"
        if not real.is_file():
            self.skipTest("the real queue configuration is not in this checkout")
        entries = hub_queue.read_config_generated_blocks(real)
        self.assertTrue(entries, "generated_blocks could not be read from the real config")
        root = real.parent.parent
        items, _ = hub_queue.load_queue(root, root / "queue" / "items")
        for block, target in entries:
            with self.subTest(block=block):
                self.assertTrue(target, f"{block} has no target")
                if block in hub_queue.EXTERNAL_BLOCKS:
                    # Rendered by another program, which needs a sibling checkout
                    # this test does not have. The promise kept here is that the
                    # program and the workflow that runs it both exist; its own
                    # tests render the block.
                    for owned in hub_queue.EXTERNAL_BLOCKS[block]:
                        self.assertTrue((root / owned).is_file(), f"{block}: {owned} is missing")
                    continue
                try:
                    hub_queue.render_block(block, items, 0, "test", root)
                except hub_queue.BlockError as exc:
                    self.fail(f"configured block {block!r} does not render: {exc}")

    def test_an_unconfigured_marker_pair_is_not_reported(self):
        # A hand-written `items:` query in prose is legitimate. This check is
        # about blocks the configuration promises, not about every marker.
        self.write_item(BASE_DEFECT)
        self.write_world(
            [("queue-summary", "HUB.md")],
            {
                "HUB.md": "# Hub\n\n" + self.markers("queue-summary"),
                "knowledge/views.md": self.markers("items:kind=defect"),
            },
        )
        self.assertEqual(self.run_hub("render")[0], 0)
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)


class TestList(QueueTestCase):
    def test_list_groups_by_state_and_marks_the_unclaimable(self):
        self.write_item(BASE_DEFECT)
        self.write_item(BASE_QUESTION)
        self.write_item(BASE_STREAM)
        code, output = self.run_hub("list")
        self.assertEqual(code, 0)
        self.assertIn("ready (1)", output)
        self.assertIn("needs_brett (1)", output)
        self.assertIn("B-53", output)
        self.assertIn("not claimable", output)
        self.assertIn("3 item(s).", output)

    def test_list_on_an_empty_queue_says_so(self):
        code, output = self.run_hub("list")
        self.assertEqual(code, 0)
        self.assertIn("No items", output)


class TestOrdering(QueueTestCase):
    """Rendered bytes must not depend on the machine that produced them.

    The repository's collation contract says any ordering whose result is
    written to file bytes uses C collation. Ids sort by prefix then integer, so
    B-9 precedes B-10 rather than following it, and every other sort is a plain
    codepoint sort.
    """

    def test_ids_sort_numerically_not_lexically(self):
        for number in (9, 10, 100):
            self.write_item(
                BASE_DEFECT,
                id=f"B-{number}",
                filename=f"B-{number}.yaml",
                legacy=f"'#{number}'",
            )
        path = self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:items:format=ids -->\n<!-- /hub:generated:items:format=ids -->\n",
        )
        self.run_hub("render")
        self.assertIn("B-9, B-10, B-100", path.read_text(encoding="utf-8"))

    def test_kind_prefixes_group_backlog_then_stream_then_question(self):
        self.write_item(BASE_DEFECT)
        self.write_item(BASE_STREAM)
        self.write_item(BASE_QUESTION)
        path = self.write_prose(
            "knowledge/views.md",
            "<!-- hub:generated:items:format=ids -->\n<!-- /hub:generated:items:format=ids -->\n",
        )
        self.run_hub("render")
        self.assertIn("B-53, S-12, Q-21", path.read_text(encoding="utf-8"))


# --------------------------------------------------------------------------
# The four pairs this file's own header had been claiming since it was written
# --------------------------------------------------------------------------


class TestRulesTheHeaderClaimedButNobodyWrote(QueueTestCase):
    """RED/GREEN for the lint rules that had no demonstration until 2026-09-16.

    THE HEADER OF THIS FILE ASSERTED A PROPERTY NOTHING ENFORCED. It says every
    rule the linter enforces has a RED demonstration here, and on 2026-09-16 a
    review of pull request 141 found that adding a new rule with no pair left
    all 129 tests green. Measuring then showed the new rule was one of FOUR
    lint rules with no demonstration -- `doubled-apostrophe`, `encoding`,
    `workpad-name` and `workpad-shared-path`.

    That is the failure the header itself cites: a guard whose claimed scope
    exceeds its real scope is worse than a missing guard, because green reads
    as "all of them verified". `TestEveryLintRuleIsDemonstrated` below now
    makes the claim enforceable; these are the four pairs that let it pass.
    """

    def test_doubled_apostrophe(self):
        # A value escaped twice: the writer doubled the apostrophes and the
        # dumper doubled them again, so the reader gets `metasalmonpy''s`.
        # The GREEN half is the correctly escaped form that
        # `TestPossessiveInAQuotedScalar` above already relies on, which is
        # what makes this pair a discrimination and not just a rejection.
        self.write_item(
            BASE_DEFECT,
            retires_when="'metasalmonpy''''s dictionary is replaced and a test pins it'",
        )
        output = self.assert_rejects("doubled-apostrophe")
        self.assertIn("retires_when", output)
        self.write_item(
            BASE_DEFECT,
            retires_when="'metasalmonpy''s dictionary is replaced and a test pins it'",
        )
        self.assert_accepts()

    # The discrimination, as data rather than as a regex anybody reasoned about.
    # TWO earlier versions of this check were rejected by review, and both looked
    # right read forwards: a bare '' match banned deliberate mentions, and a
    # lookbehind on a word character missed a possessive whose noun is formatted
    # (`readr`''s has a BACKTICK before the doubling, and queue prose formats
    # identifiers that way constantly). So the cases are pinned here, both
    # directions, and the regex has to satisfy the table rather than the table
    # being written to suit the regex. ADD A ROW WHENEVER A NEW FORM COMES UP.
    ACCIDENTAL = (
        "the item''s own condition",          # plain possessive
        "readr''s output is pinned",
        "both producers'' output agrees",     # plural possessive, at a word end
        "WHY IT IS BRETT''S: the spelling",   # shouting
        "`readr`''s output is pinned",        # possessive on a formatted noun
        "a value ending in the doubling''",
    )
    DELIBERATE = (
        "a card may write the YAML escape as `''` and pass",
        "the '' escape doubles an apostrophe in a single-quoted scalar",
        "an SQL empty string is VALUES('') and is not a possessive",
        "the token \"''\" is two apostrophes and means nothing else",
        "a scalar may end with the escape ''",
        "an escaped embedded quote is written O''Brien in SQL",
        "a marked literal passes whatever it holds: `James''s boat` in SQL",
        "and in double quotes too: \"James''s boat\" is a literal",
    )

    # The two false negatives, named so the limit is documented rather than
    # rediscovered. Neither is distinguishable BY SHAPE from O''Brien, and shape
    # is all a parsed value offers; blocking a legitimate literal is the worse
    # failure, because an unwriteable rule gets removed rather than narrowed.
    ACCEPTED_FALSE_NEGATIVES = (
        "won''t is a doubled contraction and is not caught",
        "`implementation`'' is a plural possessive on a formatted noun",
    )

    def test_the_accepted_false_negatives_are_still_accepted(self):
        """Not a gap being hidden -- a limit being pinned.

        If a later change makes either of these fire, this test fails and the
        comment above has to be revisited rather than quietly becoming wrong.
        """
        for missed in self.ACCEPTED_FALSE_NEGATIVES:
            with self.subTest(missed=missed):
                self.write_item(BASE_DEFECT, retires_when=QUOTE + missed.replace(DOUBLE, DOUBLE * 2) + QUOTE)
                self.assert_accepts()

    def test_every_row_of_both_tables_really_holds_a_doubled_apostrophe(self):
        """The positive control for the tables above, and it caught a live bug.

        A row that does not hold two adjacent apostrophes in the PARSED value
        demonstrates nothing, and one row did not: written as a single-quoted
        Python literal, `\'the token "\'\'" is ...\'` is string CONCATENATION and
        the apostrophes vanish before the test ever runs. It read as covering
        the quoted form and covered nothing. Two adjacent apostrophes are
        exactly the character sequence the host language also uses for quoting,
        so a row like that cannot be trusted by inspection -- only by parsing it
        the way `lint` will.
        """
        for label, rows in (("ACCIDENTAL", self.ACCIDENTAL), ("DELIBERATE", self.DELIBERATE)):
            for row in rows:
                with self.subTest(label=label, row=row):
                    doubled = row.replace(DOUBLE, DOUBLE * 2)
                    value, error, _rule = hub_queue.parse_scalar(QUOTE + doubled + QUOTE)
                    self.assertIsNone(error, f"{label} row does not parse: {row!r}")
                    self.assertIn(
                        DOUBLE,
                        value,
                        f"{label} row loses its doubled apostrophe before the test runs, "
                        f"so it demonstrates nothing: {row!r} parsed to {value!r}",
                    )

    def test_a_doubled_apostrophe_abutting_text_is_rejected(self):
        for accidental in self.ACCIDENTAL:
            with self.subTest(accidental=accidental):
                self.write_item(BASE_DEFECT, retires_when="'" + accidental.replace("''", "''''") + "'")
                self.assert_rejects("doubled-apostrophe")

    def test_a_doubled_apostrophe_delimited_on_both_sides_is_allowed(self):
        """The rule discriminates; it does not ban the character pair.

        THE FIXTURES NEED FOUR APOSTROPHES IN THE FILE TO PUT TWO IN THE VALUE,
        and the first version of this test did not, which made it vacuous: with
        only '' in the file the parsed value holds ONE apostrophe, so nothing
        could ever have fired and the test passed with the discrimination
        removed entirely. It was caught by demonstrating RED on that removal,
        which is the only thing that could have caught it.
        """
        for deliberate in self.DELIBERATE:
            with self.subTest(deliberate=deliberate):
                self.write_item(BASE_DEFECT, retires_when="'" + deliberate.replace("''", "''''") + "'")
                self.assert_accepts()

    def test_file_that_is_not_utf8(self):
        path = self.queue / "B-53.yaml"
        path.write_bytes(item_text(BASE_DEFECT).encode("utf-8") + b"\xff\xfe")
        self.assert_rejects("encoding")
        self.write_item(BASE_DEFECT)
        self.assert_accepts()

    def test_workpad_named_for_something_that_is_not_an_item(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(".hub/workpads/notes.md", "a report under a name no item has\n")
        self.assert_rejects("workpad-name")
        (self.root / ".hub/workpads/notes.md").unlink()
        self.write_prose(".hub/workpads/B-53.md", "a report named for its item\n")
        self.assert_accepts()

    def test_workpad_that_is_not_markdown(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(".hub/workpads/B-53.txt", "a report that is not markdown\n")
        self.assert_rejects("workpad-name")
        (self.root / ".hub/workpads/B-53.txt").unlink()
        self.write_prose(".hub/workpads/B-53.md", "a report named for its item\n")
        self.assert_accepts()

    def test_the_single_shared_workpad_path_is_back(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(".hub/workpad.md", "the pre-B-140 shared path\n")
        self.assert_rejects("workpad-shared-path")
        (self.root / ".hub/workpad.md").unlink()
        self.assert_accepts()


class TestQueueFactsInProse(QueueTestCase):
    """B-209's stated syntax, with historical and conditional controls."""

    def test_current_state_claimable_and_blockers_need_the_queue_owner(self):
        self.write_item(BASE_DEFECT, state="done", claimable="false", legacy="''")
        for sentence in (
            "B-53 is ready.", "- **B-53** is currently `review`.",
            "+ B-53 is ready.", "1. B-53 is ready.", "2) B-53 is ready.",
            "B-53 is claimable.", "B-53 is currently not claimable.",
            "`B-53` is blocked on B-90 and S-12.",
            "B-53 has state: icebox.", "B-53 has claimable: false.",
            "B-53 has blocked_by: [B-90, S-12].", "B-53 has blocked_by: [].",
        ):
            with self.subTest(sentence=sentence):
                self.write_prose("knowledge/card.md", sentence + "\n")
                output = self.assert_rejects("queue-fact-in-prose")
                self.assertIn("knowledge/card.md:1:", output)
                self.write_prose("knowledge/card.md", "Read queue/items/B-53.yaml for its state.\n")
                self.assert_accepts()

    def test_real_history_attribution_and_conditionals_are_not_current_fields(self):
        self.write_item(BASE_DEFECT, legacy="''")
        self.write_item(BASE_DEFECT, id="B-161", legacy="''")
        self.write_item(BASE_DEFECT, id="B-234", legacy="''")
        history = (
            # questions.md Q52: the dated account of the split.
            "The emission work moved out to `B-206` (metasalmon) and `B-207`\n"
            "(metasalmonpy), each blocked on `B-161` and each naming the other.\n"
            # questions.md's attributed old wording is preserved.
            'This said `B-161` "is now the **ruling alone**" until the Codex review.\n'
            # B-207's own condition discusses why the primary edge exists.
            "THIS ITEM DOES NOT REDO B-145'S WORK and is blocked on it for that reason.\n"
            "B-53 was ready at the recorded observation.\n"
            "If B-53 is ready, an agent may try to claim it.\n"
            "> The old note said B-53 is ready.\n"
            "\nOn an export of `349a443`, where\n"
            "B-234 is `done` and the register's port section names it as `**B-234**`.\n"
        )
        self.write_prose("knowledge/card.md", history + "\nB-53 is ready.\n")
        self.assert_rejects("queue-fact-in-prose")
        self.write_prose("knowledge/card.md", history)
        self.assert_accepts()
        for attributed in (
            "B-53 is ready in the 2026-09-01 snapshot.",
            "B-53 is ready, the old card said.",
            "B-53 is blocked on B-90 in that historical snapshot.",
            "B-53 is ready\nin the 2026-09-01 snapshot.",
            "B-53 is ready?",
        ):
            with self.subTest(attributed=attributed):
                self.write_prose("knowledge/card.md", attributed + "\n")
                self.assert_accepts()

    def test_markdown_heading_and_separator_end_a_prose_block(self):
        self.write_item(BASE_DEFECT, legacy="''")
        boundaries = tuple("#" * n + " Status\n" for n in range(1, 7)) + (
            "   ## Status\n", "Status\n===\n", "Status\n---\n",
            "***\n", "* * *\n", "_ _ _\n", "---\n", "- - -\n",
        )
        for boundary in boundaries:
            with self.subTest(boundary=boundary):
                prefix = "Earlier prose.\n" + boundary
                self.write_prose("knowledge/card.md", prefix + "B-53 is ready.\n")
                output = self.assert_rejects("queue-fact-in-prose")
                self.assertIn(f"knowledge/card.md:{prefix.count(chr(10)) + 1}:", output)

    def test_unpunctuated_assertion_ends_before_a_markdown_block(self):
        self.write_item(BASE_DEFECT, legacy="''")
        for ending in ("## Next\n", "===\n", "---\n", "* * *\n", "_ _ _\n", "- - -\n"):
            for newline in ("\n", "\r\n"):
                with self.subTest(ending=ending, newline=newline):
                    text = "## Status\nB-53 is ready\n" + ending + "Separate prose.\n"
                    self.write_prose("knowledge/card.md", text.replace("\n", newline))
                    self.assert_rejects("queue-fact-in-prose")
        self.write_prose("knowledge/card.md", (
            "## History\nB-53 is ready\nin the 2026-09-01 snapshot.\n## Next\nSeparate prose.\n"
        ))
        self.assert_accepts()

    def test_heading_boundaries_preserve_history_and_literal_controls(self):
        self.write_item(BASE_DEFECT, legacy="''")
        for non_boundary in ("##Status\n", "####### Status\n", "**\n", "__\n"):
            with self.subTest(non_boundary=non_boundary):
                self.write_prose("knowledge/card.md", "The old record said\n" +
                                 non_boundary + "B-53 is ready.\n")
                self.assert_accepts()
        self.write_prose("knowledge/card.md", (
            "## History\nB-53 was ready at that observation.\n"
            "## Conditional\nIf B-53 is ready, try the claim.\n"
            "```md\n## Example\nB-53 is ready.\n```\n"
        ))
        self.assert_accepts()

    def test_news_and_retained_evidence_are_inputs_too(self):
        self.write_item(BASE_DEFECT, legacy="''")
        for path in ("NEWS.md", "notes/evidence/theme-a/measurement.md"):
            with self.subTest(path=path):
                self.write_prose(path, "B-53 is ready.\n")
                self.assert_rejects("queue-fact-in-prose")
                self.write_prose(path, "B-53 was ready at that measurement.\n")
                self.assert_accepts()

    def test_generated_blocks_and_fenced_examples_keep_their_existing_checks(self):
        self.write_item(BASE_DEFECT, legacy="''")
        text = ("~~~text\nB-53 is ready.\n~~~\n"
                "<!-- hub:generated:items:format=ids -->\n"
                "B-53 is ready.\n<!-- /hub:generated:items:format=ids -->\n")
        for path in ("knowledge/card.md", "NEWS.md", "notes/evidence/theme-a/measurement.md"):
            with self.subTest(path=path):
                self.write_prose(path, text + "B-53 is ready.\n")
                self.assert_rejects("queue-fact-in-prose")
                self.write_prose(path, text)
                self.assert_accepts()
                code, output = self.run_hub("check")
                self.assertEqual(code, 1)  # Exclusion never waives freshness.
                self.assertIn("items:format=ids", output)
                code, _ = self.run_hub("render")
                self.assertEqual(code, 0)
                code, _ = self.run_hub("check")
                self.assertEqual(code, 0)


# The two passages B-202 reads, in the shapes they really have. B-124 is the
# fourth instance: set done while the register read "Queued as B-124, blocked by
# B-49" (a592c23, line 190) and the roadmap listed it with no landed marker.
# One change from the real shape: an entry opened "The development version
# after 0.5.0 adds ...", which lint now refuses in a new entry (2026-12-12), so
# the fixture opens with the item id, the form a new entry takes.
REGISTER_HEAD = (
    "# Parity deviations\n\n| # | Kind |\n|---|---|\n| 1 | Idiom |\n\n"
    "## What metasalmon 0.5.0 owes the mirror (2026-08-25) -- a port\n\n"
)
REGISTER_OWED = (
    "**B-124 adds to what the port owes "
    "(2026-09-12): validation.** Queued as **B-124**, blocked by B-49.\n"
)
REGISTER_CLOSED = (
    "\n**This one is closed.** `B-124` landed as metasalmonpy pull request **#29**\n"
    "(`1e9245c`) on 2026-09-16.\n"
)
ROADMAP_HEAD = (
    "# ROADMAP\n\n## Release index\n\n### metasalmon (R) -- current **0.5.0**\n\n"
    "Nothing is owed from this row.\n\n"
    "### metasalmonpy (Python mirror) -- current **0.5.0**\n\n"
)
ROADMAP_OWED = "validation (**B-124**, blocked by B-49"
ROADMAP_LANDED = " -- **landed 2026-09-16 as metasalmonpy\n#29**, `1e9245c`"
ROADMAP_TAIL = ").\n\n### salmon-domain-ontology (smn) -- current **0.0.3**\n\nNo ports.\n"


class TestMemberCountInProse(QueueTestCase):
    """A member count written by hand in the bundle fails lint, in the shapes it took.

    THE POSITIVE CONTROL is the set of copies the bundle actually carried on
    2026-11-24, quoted verbatim from `origin/main` at `c63d99e`: every one of them
    must be caught, or the rule cannot see the defect it was written for. On the
    real tree at that commit the rule reported twelve, all present-tense counts,
    and after the copies were removed it reports none.

    RETIRES WHEN: membership stops being a list in `queue/config.yaml`, or the
    bundle's prose is generated rather than hand-written.
    """

    # (file, text): the copies as they stood at `c63d99e`, the lines verbatim and
    # each labelled with where it was. Front matter is taken through its closing
    # `---`, because the quote exemption starts there.
    COPIES = (
        # knowledge/contexts/hub-coordination.md, lines 1-9
        ('knowledge/contexts/hub-coordination.md',
         '---\ntype: Context\ntitle: "Hub coordination"\ndescription: "The standing coordination context: metasalmon\'s bundle is the sequencing and release-index authority for the ten-repo salmon data ecosystem, refreshed as work proceeds and as releases by other agents are discovered."\nstatus: draft\ntags: [coordination, roadmap]\npsc:\n  id: metasalmon:context:hub-coordination\n---\n'),
        # knowledge/domains/salmon-data-ecosystem.md, lines 1-9
        ('knowledge/domains/salmon-data-ecosystem.md',
         '---\ntype: ScientificDataDomain\ntitle: "Salmon data ecosystem"\ndescription: "The salmon data mobilization ecosystem: SDP tooling in R and Python, the SDP specification, the shared and agency ontologies, the PSC controlled vocabulary, the salmon knowledge commons, the standards workshop, the Salmon Science Foundry, and the smn-sci-plgn skills plugin, coordinated through the metasalmon hub. Ten repositories, one hub; membership follows from this hub sequencing that repository\'s work (ruled 2026-08-24)."\nstatus: draft\ntags: [salmon, sdp, ecosystem]\npsc:\n  id: metasalmon:domain:salmon-data-ecosystem\n---\n'),
        # knowledge/domains/salmon-data-ecosystem.md, lines 11-14
        ('knowledge/domains/salmon-data-ecosystem.md',
         'The domain this bundle coordinates. The table below is the complete allowlist:\n**ten repositories, one hub** (ten since 2026-11-24, when Brett admitted\n`smn-sci-plgn`; nine from 2026-09-05, when his Q19 ruling admitted\n`salmon-science-foundry`).\n'),
        # knowledge/domains/salmon-data-ecosystem.md, lines 130-133
        ('knowledge/domains/salmon-data-ecosystem.md',
         "work**, not from who owns it and not from what it produces. Membership does not\nrequire sharing an organization either, and there are now two members that do\nnot: `psc-salmon-vocabularies` lives on PSC's GitLab, and\n`salmon-science-foundry` belongs to the institute rather than to\n"),
        # knowledge/roadmap.md, lines 1-10
        ('knowledge/roadmap.md',
         '---\ntype: InformationObject\ntitle: "ROADMAP — salmon data ecosystem hub"\ndescription: "The single sequencing authority for metasalmon and the ten-repo salmon data ecosystem: what next, in what order, blocked by what — plus the cross-repo release index."\nstatus: draft\ntags: [roadmap, sequencing, releases]\npsc:\n  id: metasalmon:roadmap\n  contexts: [metasalmon:context:hub-coordination]\n---\n'),
        # knowledge/roadmap.md, lines 84-85
        ('knowledge/roadmap.md',
         '- **Domain allowlist:** the **ten** rows in the\n  [domain card](domains/salmon-data-ecosystem.md) are exhaustive. **The\n'),
        # knowledge/roadmap.md, lines 142-144
        ('knowledge/roadmap.md',
         '- This hub retains technical sequencing, mirror coordination, and the release\n  index for the ten-repository ecosystem. The bounded consumer plan is\n  [governed mapping products](plans/2026-08-14-governed-mapping-products.md).\n'),
        # knowledge/roadmap.md, lines 320-322
        ('knowledge/roadmap.md',
         "**Read every row's tag line, not just its version heading.**\n**Five of the ten** members have `main` ahead of their newest tag\n(metasalmon, metasalmonpy, salmon-domain-ontology, dfo-salmon-ontology,\n"),
        # knowledge/roadmap.md, lines 330-330
        ('knowledge/roadmap.md',
         'The index carries **ten sections for ten members**. The mismatch it used to\n'),
        # knowledge/sequences/s6-ecosystem.md, lines 179-179
        ('knowledge/sequences/s6-ecosystem.md',
         "The **ten** repositories in the ecosystem domain card are an allowlist (eight since 2026-08-24, when Brett ruled that membership follows from this hub sequencing a repository's work and admitted `salmon-data-standards-workshop` as the eighth; nine since 2026-09-05, when Q19 admitted `salmon-science-foundry` as the ninth under the same test; ten since 2026-11-24, when Brett admitted `smn-sci-plgn` so that its skills stay current with the tools this hub releases). The\n"),
        # knowledge/questions.md, lines 1162-1164
        ('knowledge/questions.md',
         "stands unamended: *a repository is a member when this hub sequences that\nrepository's work.* The eight members are unchanged and the Foundry's admission\nunder Q19 is the ninth.\n"),
        # knowledge/questions.md, lines 1217-1219
        ('knowledge/questions.md',
         '**Two consequences a reader of Q37 would otherwise carry away wrong.** The\nscope test is **participation, not ownership**: three member repositories have\nhad other contributors and the grant does not reach them, so an agent working\n'),
    )

    def test_every_copy_the_bundle_carried_is_caught(self):
        self.write_item(BASE_DEFECT)
        for relpath, text in self.COPIES:
            with self.subTest(copy=text):
                self.write_prose(relpath, text)
                output = self.assert_rejects("member-count-in-prose")
                self.assertIn(f"{relpath}:", output)
                self.assertIn("queue/config.yaml", output)
                self.write_prose(
                    relpath,
                    "The member list is generated in the "
                    "[domain card](domains/salmon-data-ecosystem.md).\n",
                )
                self.assert_accepts()

    def test_a_count_in_digits_is_caught_too(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/card.md", "The salmon data ecosystem has **10** member repositories.\n")
        self.assert_rejects("member-count-in-prose")
        self.write_prose("knowledge/card.md", "The salmon data ecosystem's member repositories.\n")
        self.assert_accepts()

    def test_the_reported_line_is_the_line_of_the_count(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/card.md", "One.\n\nTwo.\n\nThe nine member repositories.\n")
        output = self.assert_rejects("member-count-in-prose")
        self.assertIn("knowledge/card.md:5:", output)
        self.write_prose("knowledge/card.md", "One.\n\nTwo.\n\nThe member repositories.\n")
        self.assert_accepts()

    def test_history_quotation_ordinals_and_other_counts_pass(self):
        # Each of these is in the real bundle and none is a present-tense count.
        self.write_item(BASE_DEFECT)
        passing = (
            # an ordinal records admission order, which does not change
            "The tenth member, admitted 2026-11-24 on Brett's word.\n",
            "`salmon-science-foundry` is the ninth member.\n",
            # a former sentence, quoted when a correction is recorded
            'The mismatch it used to carry ("eight sections for seven members") was closed.\n',
            "the\n\"eight repositories, one hub\" line at the top of this card\n",
            "never carried “nine sections for eight members” either.\n",
            # counts of other things
            "the same commit landed in four other repos the same day.\n",
            "None appears in any branch of any of the four repositories.\n",
            "One item cannot finish work in two repositories.\n",
            "the nine highest-priority defects\n",
            # a dated count in another wording, which this rule does not claim
            "the allowlist table (eight rows then)\n",
            # inside a generated block, which has its own freshness check
            "<!-- hub:generated:member-count -->\nThe salmon data ecosystem has **ten** "
            "member repositories.\n<!-- /hub:generated:member-count -->\n",
            # inside a fenced example
            "```text\nthe ten-repo salmon data ecosystem\n```\n",
        )
        body = "\n".join(passing)
        self.write_prose("knowledge/card.md", body + "\nThe hub has ten members.\n")
        self.assert_rejects("member-count-in-prose")
        self.write_prose("knowledge/card.md", body)
        self.assert_accepts()

    def test_a_dated_record_and_files_outside_the_bundle_are_not_read(self):
        self.write_item(BASE_DEFECT)
        count = "The eight members are unchanged.\n"
        self.write_prose("knowledge/card.md", count)
        self.assert_rejects("member-count-in-prose")
        self.write_prose("knowledge/card.md", "No count.\n")
        self.write_prose("knowledge/plans/2026-09-04-a-plan.md", count)
        self.write_prose("knowledge/evidence-2026-09-08.md", count)
        self.write_prose("queue/README.md", count)
        self.write_prose("README.md", count)
        self.assert_accepts()

    def test_agents_and_hub_are_read(self):
        # AGENTS.md and HUB.md joined the rule's roots on 2026-11-26, once #290
        # had removed their hand-kept member lists.
        self.write_item(BASE_DEFECT)
        for relpath in ("AGENTS.md", "HUB.md"):
            with self.subTest(relpath=relpath):
                self.write_prose(relpath, "The hub coordinates ten member repositories.\n")
                self.assert_rejects("member-count-in-prose")
                self.write_prose(relpath, "The member list is generated.\n")
                self.assert_accepts()

    def test_front_matter_quotes_are_yaml_and_are_still_read(self):
        # The quote exemption must not swallow a front-matter description, which
        # YAML wraps in double quotes: two of the 2026-11-24 copies were there.
        self.write_item(BASE_DEFECT)
        self.write_prose(
            "knowledge/card.md",
            '---\ndescription: "For the ten-repo salmon data ecosystem."\n---\n\n"Quoted ten members."\n',
        )
        output = self.assert_rejects("member-count-in-prose")
        self.assertIn("knowledge/card.md:2:", output)
        self.assertNotIn("knowledge/card.md:5:", output)
        self.write_prose(
            "knowledge/card.md",
            '---\ndescription: "For the salmon data ecosystem."\n---\n\n"Quoted ten members."\n',
        )
        self.assert_accepts()


class TestSdpPinInProse(QueueTestCase):
    """A present-tense SDP pin claim outside the `sdp-pins` block fails lint.

    Brett, 2026-12-12. The pin is generated from the two bundle manifests by
    `scripts/hub_sdp_pins.py`; every other copy is either dated history or a
    pointer at the block. Each RED below is a sentence the bundle carried
    before this rule, and each GREEN is the way it was reworded.

    RETIRES WHEN: the `sdp-pins` block and `validate_sdp_pin_in_prose` go.
    """

    CLAIMS = (
        # knowledge/roadmap.md, the metasalmon consumer row
        "| `metasalmon` | Vendors **sdp-0.3.3** since B-443 (`main`) | **Yes** |\n",
        # knowledge/roadmap.md, the B-443 mirror passage
        "metasalmon pins the `sdp-0.3.3` tag and re-vendored its bundle from it.\n",
        # knowledge/parity-deviations.md, the B-444 closure
        "Both packages pin `sdp-0.3.3` and vendor the same eight-file bundle.\n",
        # knowledge/parity-deviations.md, the B-443 port passage
        "Its `SDP_SPEC_TAG` and `data/sdp-bundle-manifest.json` still name `sdp-0.3.2`.\n",
        # knowledge/parity-deviations.md, row 38
        "**Source verification after the Python #76 merge: both defaults name the "
        "`sdp-0.3.2` tag.**\n",
        # knowledge/backlog.md
        "Python ends in `method_iri` because it still vendors sdp-0.2.0, whose slot went.\n",
        # the passive form
        "metasalmonpy is now pinned to `sdp-0.3.3`.\n",
    )

    def test_every_shape_the_bundle_carried_is_caught(self):
        self.write_item(BASE_DEFECT)
        for text in self.CLAIMS:
            with self.subTest(claim=text):
                self.write_prose("knowledge/card.md", text)
                output = self.assert_rejects("sdp-pin-in-prose")
                self.assertIn("knowledge/card.md:1:", output)
                self.assertIn("sdp-pins", output)
                self.write_prose(
                    "knowledge/card.md",
                    "Which tag each package pins is the generated `sdp-pins` table "
                    "in the release index.\n",
                )
                self.assert_accepts()

    def test_a_planted_claim_is_caught_among_history_that_passes(self):
        # The positive control: one present-tense claim among every history
        # shape the rule exempts. Without the claim the same text passes, so the
        # exemptions are shown to be markers and not a hole the claim fell into.
        self.write_item(BASE_DEFECT)
        history = (
            # a date in the sentence
            "On 2026-12-12 both packages pin `sdp-0.3.3`.",
            "**Verified Python #76 source (`2026-10-06`):** Vendors **sdp-0.3.2**.",
            "metasalmonpy pinned `sdp-0.3.0` since 2026-08-22.",
            # an amended or corrected bracket
            "The row was rewritten [amended 2026-12-12: it read that metasalmon pins "
            "`sdp-0.3.2`].",
            "Fixed [corrected 2026-12-12: both packages pin `sdp-0.3.3`].",
            # an era closed at both ends by an era marker, or by a date
            "From B-198 to B-443 metasalmon pins `sdp-0.3.2`.",
            "From `sdp-0.3.0` to `sdp-0.3.2` the defaults name the `sdp-0.3.0` tag.",
            "metasalmonpy pins and vendors sdp-0.3.2 until 2026-12-12.",
            # an infinitive or a modal
            "B-199 owed the same move: to pin `sdp-0.3.2` and re-vendor every file.",
            "The two must pin `sdp-0.3.3` together.",
            # a queue item as the subject describes a change, not the state
            "The two defaults must name the same ref, so B-199 pins `sdp-0.3.2` as well.",
            # past tense
            "metasalmon pinned the `sdp-0.3.3` tag and re-vendored its bundle.",
            # a quotation of a former sentence
            'This cell read "Vendors **sdp-0.3.2** since B-198".',
            # a pin with no tag beside the verb is outside the rule's grammar
            "Both defaults name the same release tag.",
        )
        body = "\n\n".join(history) + "\n"
        body += (
            "\n<!-- hub:generated:sdp-pins -->\n| `metasalmon` | `sdp-0.3.3` |\n"
            "metasalmon pins the `sdp-0.3.3` tag.\n<!-- /hub:generated:sdp-pins -->\n"
            "\n```text\nmetasalmon pins the `sdp-0.3.3` tag.\n```\n"
        )
        planted = "\nmetasalmon pins the `sdp-0.3.4` tag.\n"
        self.write_prose("knowledge/card.md", body + planted)
        output = self.assert_rejects("sdp-pin-in-prose")
        self.assertEqual(output.count("[sdp-pin-in-prose]"), 1, output)
        self.assertIn("sdp-0.3.4", output)
        self.write_prose("knowledge/card.md", body)
        self.assert_accepts()

    def test_an_open_since_is_not_history_but_a_dated_one_is(self):
        # Deliberately stricter than "since" as an era marker: "since B-443"
        # opens an era without closing it, so it still states the present.
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/card.md", "metasalmon vendors `sdp-0.3.3` since B-443.\n")
        self.assert_rejects("sdp-pin-in-prose")
        self.write_prose(
            "knowledge/card.md", "metasalmon vendors `sdp-0.3.3` since B-443 (2026-12-07).\n"
        )
        self.assert_accepts()

    def test_an_era_closed_by_an_item_or_by_no_era_is_not_history(self):
        # claude-review of pull request #300. "until B-444" is the sentence the
        # spec row carried after B-444 landed: an era closed by an item that
        # may not have landed still states the present. And "from it to
        # `inst/extdata/`" is a path, not an era, so it must not exempt the
        # claim beside it.
        self.write_item(BASE_DEFECT)
        for claim, history in (
            ("metasalmonpy pins and vendors sdp-0.3.2 until B-444.\n",
             "metasalmonpy pins and vendors sdp-0.3.2 until 2026-12-12.\n"),
            ("metasalmon pins the `sdp-0.3.3` tag and re-vendors every file from it to "
             "`inst/extdata/`.\n",
             "From B-443 to B-445 metasalmon pins the `sdp-0.3.3` tag and re-vendors "
             "every file from it to `inst/extdata/`.\n"),
        ):
            with self.subTest(claim=claim):
                self.write_prose("knowledge/card.md", claim)
                self.assert_rejects("sdp-pin-in-prose")
                self.write_prose("knowledge/card.md", history)
                self.assert_accepts()

    def test_a_date_inside_a_bracket_does_not_date_the_sentence_around_it(self):
        self.write_item(BASE_DEFECT)
        self.write_prose(
            "knowledge/card.md",
            "Vendors **sdp-0.3.3** since B-443 [amended 2026-12-07: this read sdp-0.3.2].\n",
        )
        self.assert_rejects("sdp-pin-in-prose")
        self.write_prose(
            "knowledge/card.md",
            "B-443 moved the vendored bundle to **sdp-0.3.3** [amended 2026-12-07: this "
            "read sdp-0.3.2].\n",
        )
        self.assert_accepts()

    def test_a_sentence_ends_before_a_lowercase_package_name(self):
        # The date of one sentence must not exempt the next. Port passages open
        # with a dated heading and continue in the present tense, and the
        # sentence after the heading usually starts with `metasalmon`.
        self.write_item(BASE_DEFECT)
        self.write_prose(
            "knowledge/card.md",
            "**Owed (2026-12-07): the bundle** (hub item **B-443**). metasalmon now "
            "pins the `sdp-0.3.3` tag.\n",
        )
        output = self.assert_rejects("sdp-pin-in-prose")
        self.assertIn("knowledge/card.md:1:", output)
        self.write_prose(
            "knowledge/card.md",
            "**Owed (2026-12-07): the bundle** (hub item **B-443**). metasalmon "
            "pinned the `sdp-0.3.3` tag.\n",
        )
        self.assert_accepts()

    def test_agents_and_hub_are_read_and_dated_files_and_other_roots_are_not(self):
        self.write_item(BASE_DEFECT)
        claim = "metasalmon pins the `sdp-0.3.3` tag.\n"
        for relpath in ("AGENTS.md", "HUB.md", "knowledge/sequences/s1.md"):
            with self.subTest(relpath=relpath):
                self.write_prose(relpath, claim)
                self.assert_rejects("sdp-pin-in-prose")
                self.write_prose(relpath, "The pin is generated.\n")
                self.assert_accepts()
        self.write_prose("knowledge/plans/2026-12-12-a-plan.md", claim)
        self.write_prose("README.md", claim)
        self.write_prose("NEWS.md", claim)
        self.assert_accepts()

    def test_the_real_bundle_has_no_hand_written_pin(self):
        # The committed prose, read by the same function lint calls, so that a
        # red run names this rule and this file.
        if not (REPO_ROOT / "knowledge").is_dir():
            self.skipTest("the real bundle is not in this checkout")
        self.assertEqual(hub_queue.validate_sdp_pin_in_prose(REPO_ROOT), [])


class TestDevVersionAfter(QueueTestCase):
    """A new "development version after <version>" fails; the old ones are counted.

    Brett, 2026-12-12. "The development version after 0.6.1" went wrong when
    0.6.2 shipped without the change. A change's release is named by its item
    id and left to `NEWS.md`'s development heading. The occurrences that
    predate the rule are counted per file and the count only falls.

    RETIRES WHEN: the baseline is empty and deleted; the phrase stays refused,
    and these tests lose their baseline halves.
    """

    PHRASE = "**The development version after 0.6.1 adds to what the port owes (2026-12-07).**\n"
    REWORDED = "**B-443 adds to what the port owes (2026-12-07).**\n"

    def test_a_new_occurrence_fails_and_the_item_id_form_passes(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/parity.md", "One.\n\n" + self.PHRASE)
        output = self.assert_rejects("dev-version-after-in-prose")
        self.assertIn("knowledge/parity.md:3:", output)
        self.assertIn("item id", output)
        self.write_prose("knowledge/parity.md", "One.\n\n" + self.REWORDED)
        self.assert_accepts()

    def test_the_wrapped_and_decorated_forms_are_caught(self):
        self.write_item(BASE_DEFECT)
        for text in (
            "The development\nversion after 0.5.0 adds a test twin.\n",
            "the development version after `v0.6.0` adds to it.\n",
            "The Development Version After 0.6 adds one.\n",
        ):
            with self.subTest(text=text):
                self.write_prose("knowledge/card.md", text)
                self.assert_rejects("dev-version-after-in-prose")
                self.write_prose("knowledge/card.md", "B-440 adds to it.\n")
                self.assert_accepts()

    def test_quotes_brackets_fences_and_other_wordings_pass(self):
        self.write_item(BASE_DEFECT)
        passing = (
            'The header read "the development version after 0.6.1" until 0.6.2 shipped.\n',
            "Fixed [corrected 2026-12-12: this read the development version after 0.6.1].\n",
            "```text\nThe development version after 0.6.1 adds\n```\n",
            "Never write the development version after <tag>.\n",
            "It is in the development version, under NEWS.md's development heading.\n",
        )
        body = "\n".join(passing)
        self.write_prose("knowledge/card.md", body + "\n" + self.PHRASE)
        output = self.assert_rejects("dev-version-after-in-prose")
        self.assertEqual(output.count("[dev-version-after-in-prose]"), 1, output)
        self.write_prose("knowledge/card.md", body)
        self.assert_accepts()

    def test_a_listed_file_may_keep_its_count_and_no_more(self):
        self.write_item(BASE_DEFECT)
        self.write_dev_version_baseline(["knowledge/parity.md 2"])
        self.write_prose("knowledge/parity.md", self.PHRASE * 3)
        output = self.assert_rejects("dev-version-after-in-prose")
        self.assertIn("occurs 3 times", output)
        self.assertIn("lines 1, 2, 3", output)
        self.write_prose("knowledge/parity.md", self.PHRASE * 2)
        self.assert_accepts()

    def test_a_count_that_fell_must_be_lowered(self):
        self.write_item(BASE_DEFECT)
        self.write_dev_version_baseline(["knowledge/parity.md 2"])
        self.write_prose("knowledge/parity.md", self.PHRASE + self.REWORDED)
        output = self.assert_rejects("dev-version-after-baseline-stale")
        self.assertIn("lower it to 1", output)
        self.assertIn(f"{hub_queue.DEV_VERSION_AFTER_BASELINE_FILE}:2:", output)
        self.write_dev_version_baseline(["knowledge/parity.md 1"])
        self.assert_accepts()

    def test_a_line_for_a_file_with_none_or_listed_twice_is_stale(self):
        self.write_item(BASE_DEFECT)
        self.write_dev_version_baseline(["knowledge/gone.md 3"])
        output = self.assert_rejects("dev-version-after-baseline-stale")
        self.assertIn("delete the line", output)
        self.write_prose("knowledge/parity.md", self.PHRASE)
        self.write_dev_version_baseline(["knowledge/parity.md 1", "knowledge/parity.md 1"])
        output = self.assert_rejects("dev-version-after-baseline-stale")
        self.assertIn("listed again", output)
        self.write_dev_version_baseline(["knowledge/parity.md 1"])
        self.assert_accepts()

    def test_a_missing_or_malformed_baseline_fails_rather_than_allowing_nothing(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/parity.md", self.PHRASE)
        self.dev_version_baseline_path.unlink()
        output = self.assert_rejects("dev-version-after-baseline-unreadable")
        self.assertIn("missing", output)
        self.write_dev_version_baseline(["knowledge/parity.md one"])
        output = self.assert_rejects("dev-version-after-baseline-unreadable")
        self.assertIn("is not `<path> <count>`", output)
        # An unreadable baseline reports itself, not every occurrence on top.
        self.assertNotIn("[dev-version-after-in-prose]", output)
        self.write_dev_version_baseline(["knowledge/parity.md 1"])
        self.assert_accepts()

    def test_the_real_baseline_matches_the_real_bundle(self):
        if not (REPO_ROOT / hub_queue.DEV_VERSION_AFTER_BASELINE_FILE).is_file():
            self.skipTest("the real baseline is not in this checkout")
        self.assertEqual(hub_queue.validate_dev_version_after(REPO_ROOT), [])


class TestExternalBlocks(QueueTestCase):
    """A block another program owns is left alone by `render` and named by `check`.

    `sdp-pins` needs a metasalmonpy checkout, which the hub-queue workflow does
    not have, so `scripts/hub_sdp_pins.py` renders and checks it. These pin that
    this program neither rewrites it nor reports it as matching.
    """

    BODY = (
        "Intro.\n\n<!-- hub:generated:sdp-pins -->\nanything at all\n"
        "<!-- /hub:generated:sdp-pins -->\n"
    )

    def test_render_leaves_it_byte_for_byte_and_check_names_it(self):
        self.write_item(BASE_DEFECT)
        path = self.write_prose("knowledge/roadmap.md", self.BODY)
        code, output = self.run_hub("render")
        self.assertEqual(code, 0, output)
        self.assertEqual(path.read_text(encoding="utf-8"), self.BODY)
        code, output = self.run_hub("check")
        self.assertEqual(code, 0, output)
        self.assertIn("NOT CHECKED HERE: knowledge/roadmap.md block `hub:generated:sdp-pins`", output)
        self.assertIn("scripts/hub_sdp_pins.py", output)
        self.assertIn("parity-registers.yaml", output)

    def test_a_name_no_program_owns_is_still_an_error(self):
        self.write_item(BASE_DEFECT)
        self.write_prose("knowledge/roadmap.md", self.BODY.replace("sdp-pins", "sdp-pinz"))
        code, output = self.run_hub("render")
        self.assertEqual(code, 2, output)
        self.assertIn("unknown block name 'sdp-pinz'", output)
        self.assertIn("sdp-pins belong to another program", output)


class TestRetiresWhenLength(QueueTestCase):
    """`retires_when` is capped at 120 words, with a baseline that only shrinks.

    Brett, 2026-11-24: new conditions "about 100 words". The items already over
    the cap that day are listed in the baseline file and pass; any other item
    over it fails, and so does a baseline line that no longer exempts anything.

    RETIRES WHEN: the baseline is empty and deleted; the cap then stays, and
    these tests lose their baseline halves.
    """

    @staticmethod
    def words(n: int) -> str:
        return " ".join(["word"] * n)

    def test_an_item_over_the_cap_fails_and_one_at_the_cap_passes(self):
        cap = hub_queue.RETIRES_WHEN_WORD_CAP
        self.write_item(BASE_DEFECT, retires_when=self.words(cap + 1))
        output = self.assert_rejects("retires-when-too-long")
        self.assertIn(f"retires_when is {cap + 1} words", output)
        self.assertIn("queue/items/B-53.yaml:", output)
        self.write_item(BASE_DEFECT, retires_when=self.words(cap))
        self.assert_accepts()

    def test_every_kind_is_capped_not_only_defects(self):
        self.write_item(BASE_DEFECT)
        self.write_item(BASE_QUESTION, retires_when=self.words(hub_queue.RETIRES_WHEN_WORD_CAP + 5))
        output = self.assert_rejects("retires-when-too-long")
        self.assertIn("Q-21", output)
        self.write_length_baseline(["Q-21"])
        self.assert_accepts()

    def test_a_listed_item_may_stay_over_the_cap(self):
        self.write_item(BASE_DEFECT, retires_when=self.words(400))
        self.write_length_baseline([])
        self.assert_rejects("retires-when-too-long")
        self.write_length_baseline(["# measured 2026-11-24", "", "B-53"])
        self.assert_accepts()

    def test_a_listed_item_back_within_the_cap_fails_until_its_line_goes(self):
        self.write_item(BASE_DEFECT, retires_when=self.words(30))
        self.write_length_baseline(["B-53"])
        output = self.assert_rejects("retires-when-baseline-stale")
        self.assertIn("within the cap", output)
        self.assertIn(f"{hub_queue.RETIRES_WHEN_BASELINE_FILE}:2:", output)
        self.write_length_baseline([])
        self.assert_accepts()

    def test_a_listed_id_that_names_no_item_fails(self):
        self.write_item(BASE_DEFECT)
        self.write_length_baseline(["B-9999"])
        output = self.assert_rejects("retires-when-baseline-stale")
        self.assertIn("no such item", output)
        self.write_length_baseline([])
        self.assert_accepts()

    def test_an_id_listed_twice_fails(self):
        self.write_item(BASE_DEFECT, retires_when=self.words(200))
        self.write_length_baseline(["B-53", "B-53"])
        output = self.assert_rejects("retires-when-baseline-stale")
        self.assertIn("listed 2 times", output)
        self.write_length_baseline(["B-53"])
        self.assert_accepts()

    def test_a_missing_or_malformed_baseline_fails_rather_than_exempting_nothing(self):
        self.write_item(BASE_DEFECT, retires_when=self.words(200))
        self.length_baseline_path.unlink()
        output = self.assert_rejects("retires-when-baseline-unreadable")
        self.assertIn("missing", output)
        self.write_length_baseline(["B-53  # 200 words"])
        output = self.assert_rejects("retires-when-baseline-unreadable")
        self.assertIn("is not an item id", output)
        # An unreadable baseline reports itself, not every long item on top.
        self.assertNotIn("[retires-when-too-long]", output)
        self.write_length_baseline(["B-53"])
        self.assert_accepts()

    def test_the_real_baseline_lists_only_items_still_over_the_cap(self):
        # The committed file against the committed queue: the same check lint
        # runs, asserted here so that a red run names this file.
        root = REPO_ROOT
        if not (root / hub_queue.RETIRES_WHEN_BASELINE_FILE).is_file():
            self.skipTest("the real baseline is not in this checkout")
        items, _ = hub_queue.load_queue(root, root / hub_queue.DEFAULT_QUEUE_DIR)
        self.assertEqual(hub_queue.validate_retires_when_length(root, items), [])


class TestPortRecords(QueueTestCase):
    """B-202: a port the queue calls done must not still read as owed.

    Each pair plants the defect in one passage and then records the landing,
    in the form the passages already use.
    """

    def write_ports(self, state="done", **extra):
        self.write_item(BASE_DEFECT, id="B-49", repo="metasalmon", state="done",
                        claimable="false", legacy="''")
        self.write_item(BASE_DEFECT, id="B-124", repo="metasalmonpy", state=state,
                        claimable="false", blocked_by="[B-49]", legacy="''", **extra)

    def write_passages(self, register, roadmap, register_head=REGISTER_HEAD):
        self.write_prose(hub_queue.PORT_REGISTER_FILE, register_head + register)
        self.write_prose(hub_queue.PORT_ROADMAP_FILE, ROADMAP_HEAD + roadmap + ROADMAP_TAIL)

    def test_a_done_port_the_register_still_calls_owed_is_refused(self):
        self.write_ports()
        self.write_passages(REGISTER_OWED, ROADMAP_OWED + ROADMAP_LANDED)
        output = self.assert_rejects("port-landed-unrecorded")
        self.assertIn(f"{hub_queue.PORT_REGISTER_FILE}:9:", output)
        self.assertNotIn(hub_queue.PORT_ROADMAP_FILE + ":", output)
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_accepts()

    def test_a_done_port_the_roadmap_still_lists_as_owed_is_refused(self):
        self.write_ports()
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED)
        output = self.assert_rejects("port-landed-unrecorded")
        self.assertIn(hub_queue.PORT_ROADMAP_FILE + ":", output)
        self.assertNotIn(hub_queue.PORT_REGISTER_FILE + ":", output)
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_accepts()

    def test_a_named_done_mirror_port_needs_a_record_without_a_blocker(self):
        """B-394: the B-234 shape escaped B-202's dependency-based reach.

        Test each passage separately, then the existing bold-id/dependency
        control. Clearing blocked_by must never clear a named port's debt.
        """
        for passage in ("register", "roadmap"):
            for blockers in ("[]", "[B-49]"):
                with self.subTest(passage=passage, blocked_by=blockers):
                    self.write_item(BASE_DEFECT, id="B-49", repo="metasalmon", state="done",
                                    claimable="false", legacy="''")
                    self.write_item(BASE_DEFECT, id="B-124", repo="metasalmonpy", state="done",
                                    title="The mirror half of B-49", claimable="false",
                                    blocked_by=blockers, legacy="''")
                    register = REGISTER_OWED + (REGISTER_CLOSED if passage == "roadmap" else "")
                    roadmap = ROADMAP_OWED + (ROADMAP_LANDED if passage == "register" else "")
                    self.write_passages(register, roadmap)
                    output = self.assert_rejects("port-landed-unrecorded")
                    self.assertIn("B-124", output)
                    self.write_passages(REGISTER_OWED + REGISTER_CLOSED,
                                        ROADMAP_OWED + ROADMAP_LANDED)
                    self.assert_accepts()

    def test_a_record_for_a_port_that_is_not_done_is_refused(self):
        """Prose ahead of the queue. B-145 sat in `review` with its pull request
        open; a record written then would claim a landing that had not happened.
        Not done and recorded nowhere is the other half, and passes."""
        self.write_ports(state="review")
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
        output = self.assert_rejects("port-landed-early")
        self.assertIn("'review'", output)
        self.write_passages(REGISTER_OWED, ROADMAP_OWED)
        self.assert_accepts()

    def test_a_record_that_follows_no_mirror_id_is_refused(self):
        """A record credited to nothing cannot be checked, and the paragraph is
        the bound: the port's id one paragraph up does not own it."""
        self.write_ports()
        unowned = REGISTER_CLOSED.replace("`B-124` landed", "It landed")
        self.write_passages(REGISTER_OWED + unowned, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_rejects("port-landed-orphan")
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_accepts()

    def test_the_port_section_is_found_by_what_it_says_not_by_its_version(self):
        """The next release renames the heading. A literal match would then find
        no section and pass while a port sat described as owed; this one still
        finds it, and fails when no heading says what the mirror is owed."""
        self.write_ports()
        renamed = REGISTER_HEAD.replace("0.5.0 owes the mirror (2026-08-25)",
                                        "0.6.0 owes the mirror (2026-10-01)")
        self.write_passages(REGISTER_OWED, ROADMAP_OWED + ROADMAP_LANDED, register_head=renamed)
        self.assert_rejects("port-landed-unrecorded")
        unfound = REGISTER_HEAD.replace("What metasalmon 0.5.0 owes the mirror", "Ports")
        self.write_passages(REGISTER_OWED, ROADMAP_OWED + ROADMAP_LANDED, register_head=unfound)
        output = self.assert_rejects("port-passage-missing")
        self.assertNotIn("port-landed-unrecorded", output.split(hub_queue.PORT_ROADMAP_FILE)[0])
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED,
                            register_head=renamed)
        self.assert_accepts()

    def test_a_queue_with_ports_needs_both_passages(self):
        self.write_ports(state="ready")
        self.write_prose(hub_queue.PORT_ROADMAP_FILE, ROADMAP_HEAD + ROADMAP_OWED + ROADMAP_TAIL)
        output = self.assert_rejects("port-passage-missing")
        self.assertIn(hub_queue.PORT_REGISTER_FILE, output)
        self.write_prose(hub_queue.PORT_REGISTER_FILE, REGISTER_HEAD + REGISTER_OWED)
        self.write_prose(hub_queue.PORT_ROADMAP_FILE,
                         ROADMAP_HEAD.replace("(Python mirror)", "(Python)") + ROADMAP_OWED + ROADMAP_TAIL)
        output = self.assert_rejects("port-passage-missing")
        self.assertIn(hub_queue.PORT_ROADMAP_FILE, output)
        self.write_passages(REGISTER_OWED, ROADMAP_OWED)
        self.assert_accepts()

    def test_r_halves_are_excluded_but_named_window_ports_need_records(self):
        """R blockers are not mirror ports, and an R landing cannot close one.

        Named historical window halves now need records too, even with no R
        blocker. A positive control keeps the original dependent port visible.
        """
        self.write_ports()
        self.write_item(BASE_DEFECT, id="B-115", repo="metasalmon", state="done",
                        claimable="false", legacy="''")
        self.write_item(BASE_DEFECT, id="B-145", repo="metasalmonpy", state="review",
                        claimable="true", blocked_by="[B-115]", legacy="''")
        self.write_item(BASE_DEFECT, id="B-126", repo="metasalmonpy", state="done",
                        claimable="false", legacy="''")
        self.write_item(BASE_DEFECT, id="B-153", repo="metasalmonpy", state="done",
                        claimable="false", blocked_by="[B-126]", legacy="''")
        window = ("The window closed in two halves: **B-126** ported the behaviour "
                  "(metasalmonpy #28) and **B-153** moved the number.\n\n")
        instant = ("\n\nthe descriptor's instant spelling (**B-145**, blocked by B-115, "
                   "whose R half **landed 2026-09-16 as metasalmon #118**), once the port lands.\n")
        self.write_passages(window + REGISTER_OWED + instant, window + ROADMAP_OWED + instant)
        output = self.assert_rejects("port-landed-unrecorded")
        for other in ("B-49 ", "B-115", "B-145"):
            self.assertNotIn(other, output.replace("half of B-49)", ""))
        for port in ("B-124", "B-126", "B-153"):
            self.assertIn(port, output)
        window += ("`B-126` landed as metasalmonpy pull request #28.\n\n"
                   "`B-153` landed as metasalmonpy pull request #33.\n\n")
        self.write_passages(window + REGISTER_OWED + REGISTER_CLOSED + instant,
                            window + ROADMAP_OWED + ROADMAP_LANDED + instant)
        self.assert_accepts()

    def test_passage_discovery_needs_neither_a_title_phrase_nor_an_r_item(self):
        self.write_item(BASE_DEFECT, id="B-124", repo="metasalmonpy", state="done",
                        claimable="false", legacy="''")
        self.write_passages(REGISTER_OWED, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_rejects("port-landed-unrecorded")
        self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
        self.assert_accepts()

    def test_a_line_that_opens_with_an_inline_code_span_is_not_a_fence(self):
        """The roadmap's own shape. A detector that toggled on any leading run of
        backticks hid every heading after this line, so the mirror's passage ran
        to the end of the file and read other members' sections as its own."""
        lines = (ROADMAP_HEAD + "```` ```{mermaid} ```` diagram in `index.qmd`\n\n"
                 "```sh\n# a comment, not a heading\n```\n" + ROADMAP_TAIL).splitlines()
        spans = hub_queue.port_passage_spans(hub_queue.PORT_ROADMAP_FILE, lines)
        self.assertEqual(len(spans), 1)
        start, end = spans[0]
        self.assertTrue(lines[start].startswith("### metasalmonpy"))
        self.assertTrue(lines[end].startswith("### salmon-domain-ontology"), lines[end])

    def test_a_port_named_in_only_one_debt_passage_is_refused(self):
        """B-396: a valid landing in one passage cannot hide the absent copy."""
        self.write_ports()
        for present in ("register", "roadmap"):
            with self.subTest(present=present):
                register = REGISTER_OWED + REGISTER_CLOSED if present == "register" else "No debt.\n"
                roadmap = ROADMAP_OWED + ROADMAP_LANDED if present == "roadmap" else "No debt.\n"
                self.write_passages(register, roadmap)
                output = self.assert_rejects("port-pair-missing")
                self.assertIn("B-124", output)
                self.write_passages(REGISTER_OWED + REGISTER_CLOSED, ROADMAP_OWED + ROADMAP_LANDED)
                self.assert_accepts()

    def test_the_row_53_exception_is_scoped_and_has_a_retirement(self):
        self.write_item(BASE_DEFECT, id="B-111", repo="metasalmon", state="done",
                        claimable="false", legacy="''")
        self.write_item(BASE_DEFECT, id="B-179", repo="metasalmonpy", state="done",
                        claimable="false", blocked_by="[B-111]", legacy="''")
        record = "`B-179` landed as metasalmonpy pull request #39.\n"
        self.write_passages(record, "No debt.\n")
        self.assert_rejects("port-pair-missing")
        self.write_passages("Recorded in row 53 outside this passage.\n", record)
        self.assert_accepts()
        exemption = hub_queue.PORT_PAIR_EXEMPTIONS["B-179"]
        self.assertTrue(exemption["reason"].strip())
        self.assertTrue(exemption["retires_when"].strip())
        for field in ("reason", "retires_when"):
            with self.subTest(missing=field), patch.dict(
                    hub_queue.PORT_PAIR_EXEMPTIONS, {"B-179": {**exemption, field: ""}}):
                self.assert_rejects("port-pair-missing")
        self.assert_accepts()


# --------------------------------------------------------------------------
# The claim in this file's header, made enforceable -- and itself tested
# --------------------------------------------------------------------------

CHECK_ONLY_RULES = {
    "generated-block-missing",
    "generated-block-no-target",
    "generated-block-target-missing",
    "generated-blocks-unreadable",
}

INDIRECT_RULE_SUPPLIERS = {("parse_item_file", "rule or 'value'"): "parse_scalar"}


def _rule_argument(node):
    """The `rule` argument of a `Problem(...)` call, positional or keyword.

    Returns None when the call has no readable rule argument at all, which the
    caller reports rather than skips.
    """
    if len(node.args) >= 3:
        return node.args[2]
    for keyword in node.keywords:
        if keyword.arg == "rule":
            return keyword.value
    return None


def _enclosing_function(tree, target) -> str:
    """The name of the INNERMOST function whose body contains `target`.

    Innermost rather than first: `ast.walk` yields outer definitions before
    inner ones, so taking the first match would name an enclosing function for
    a rule emitted inside a nested one, and the site would then look listed
    when it is not.
    """
    enclosing = [
        node
        for node in ast.walk(tree)
        if isinstance(node, ast.FunctionDef) and any(n is target for n in ast.walk(node))
    ]
    return max(enclosing, key=lambda n: n.lineno).name if enclosing else "<module>"


def _returned_rule_names(tree, function: str):
    """(resolved names, lines whose last tuple element could not be resolved).

    THE SECOND HALF IS THE POINT. Collecting only string literals and moving on
    means a supplier that later returns a rule through a variable, an f-string
    or a conditional has that return silently skipped -- and because its OTHER
    returns still yield literals, nothing looks wrong. The new rule then needs
    no RED demonstration. So an unresolvable element is reported, not skipped.
    """
    resolved, unresolvable = set(), []
    for node in ast.walk(tree):
        if not (isinstance(node, ast.FunctionDef) and node.name == function):
            continue
        for inner in ast.walk(node):
            if not (isinstance(inner, ast.Return) and isinstance(inner.value, ast.Tuple)):
                continue
            last = inner.value.elts[-1] if inner.value.elts else None
            if isinstance(last, ast.Constant) and isinstance(last.value, str):
                if last.value:
                    resolved.add(last.value)
            else:
                unresolvable.append(inner.lineno)
    return resolved, unresolvable


def audit_lint_rule_coverage(
    hub_source: str,
    red_by_method: dict,
    green_by_method: dict,
    check_only=CHECK_ONLY_RULES,
    suppliers=INDIRECT_RULE_SUPPLIERS,
) -> dict:
    """Every way the header's claim can be false, as data.

    A PURE FUNCTION of the implementation source plus WHAT THE SUITE ACTUALLY
    DEMONSTRATED, so it can be fed constructed inputs. Seven review rounds on
    pull request 141 each found this guard narrower than its claim, every one a
    case reasoned about rather than constructed; returning findings instead of
    asserting is what lets the cases below be a table.

    The two halves come from different places ON PURPOSE. Which rules EXIST is
    read statically from `hub_queue.py`, because that is a property of the
    implementation. Which rules were DEMONSTRATED is collected at runtime,
    because a demonstration that does not execute is not one -- and three
    successive static readers each counted something that never ran.
    """
    hub_tree = ast.parse(hub_source)
    emitted, sites, unsupported = set(), {}, []
    for node in ast.walk(hub_tree):
        if not (isinstance(node, ast.Call) and isinstance(node.func, ast.Name)):
            continue
        # NO ARITY GATE HERE. The first version of this kept `len(node.args) < 3`
        # in front of the reader, which made the keyword and short forms below
        # unreachable -- the fix was present and could not run, which is exactly
        # the dead-guard failure AGENTS.md describes. The constructed rows in
        # TestTheCoverageGuardItself caught it on the first run.
        if node.func.id != "Problem":
            continue
        rule = _rule_argument(node)
        if rule is None:
            # A SHAPE THIS READER CANNOT READ IS A FINDING, NOT A SKIP. A valid
            # emission written Problem(rule="new-rule", ...) has no positional
            # argument in slot three, so a reader keyed to position would walk
            # past it and the rule would need no demonstration. Reporting the
            # shape means the next constructor form fails loudly instead of
            # silently narrowing this guard. (Measured 2026-09-16: no keyword
            # form exists today, so this is a latent hole being closed, not a
            # live one being fixed.)
            unsupported.append(f"line {node.lineno}: {ast.unparse(node)[:80]}")
        elif isinstance(rule, ast.Constant) and isinstance(rule.value, str):
            emitted.add(rule.value)
        else:
            site = (_enclosing_function(hub_tree, node), ast.unparse(rule))
            sites.setdefault(site, []).append(node.lineno)

    findings: dict[str, list] = {
        "unsupported_emissions": unsupported,
        # A site the allowlist does not name at all.
        "unlisted_sites": sorted(set(sites) - set(suppliers)),
        # An allowlist entry for a site that no longer exists: a stale entry is
        # how an allowlist stops describing the code it guards.
        "stale_sites": sorted(set(suppliers) - set(sites)),
        # ONE KEY, TWO EMISSIONS. Comparing keys alone lets a SECOND identical
        # emission collapse into the first's allowlist entry and pass, which
        # contradicts the guarantee that a second site fails. Occurrence count
        # is therefore part of the finding, not just the key.
        "repeated_sites": sorted(
            f"{fn}: {expr} at lines {lines}" for (fn, expr), lines in sites.items() if len(lines) > 1
        ),
        "unresolvable_supplier_returns": [],
        "empty_suppliers": [],
    }

    for (function, expr), supplier in suppliers.items():
        if (function, expr) not in sites:
            continue
        resolved, unresolvable = _returned_rule_names(hub_tree, supplier)
        if unresolvable:
            findings["unresolvable_supplier_returns"].append(
                f"{supplier} (supplying {function}) returns a rule this reader cannot "
                f"resolve at line(s) {unresolvable}"
            )
        if not resolved:
            findings["empty_suppliers"].append(
                f"{supplier} supplies {function}'s rule names and none were found; "
                "the reader is broken, not the code"
            )
        emitted |= resolved

    demonstrated_red = {rule for rules in red_by_method.values() for rule in rules}
    findings["undemonstrated"] = sorted(emitted - demonstrated_red - set(check_only))

    # THE GREEN HALF, PAIRED PER RULE. The header promises a rejecting fixture
    # AND a corrected one that passes, and a RED-only pair passes for an
    # overbroad checker that rejects everything. A rule is paired when SOME
    # method both asserted it RED and called assert_accepts -- or when some
    # method's assert_accepts NAMED it, which is how a pair that legitimately
    # spans two methods declares itself. Keying this to the CLASS, as the first
    # version did, let any unrelated passing fixture in the class cover every
    # rule the class touched.
    paired = set()
    for method, rules in red_by_method.items():
        if method in green_by_method:
            paired |= rules
    for named in green_by_method.values():
        paired |= named
    findings["red_only"] = sorted((demonstrated_red & emitted) - paired - set(check_only))
    return {key: value for key, value in findings.items() if value}


class TestEveryLintRuleIsDemonstrated(unittest.TestCase):
    """Every rule `lint` can emit is demonstrated RED somewhere in this file.

    THIS IS THE GUARD FOR THE HEADER'S CLAIM, and it exists because the claim
    was false for four rules and nothing said so. It reads the rule names out
    of `hub_queue.py` rather than taking a list on trust.

    `CHECK_ONLY_RULES` is the one deliberate exclusion and names its own
    maintenance rule, in the manner AGENTS.md asks of every allowlist: these
    rules are emitted by `validate_generated_blocks`, which `command_check`
    calls and `command_lint` does not, so they are outside the header's claim
    rather than gaps in it. MOVE A RULE OUT OF THIS SET THE MOMENT `lint`
    STARTS EMITTING IT, or this guard quietly shrinks to fit.

    *Retires when:* nothing. This is the check that keeps the header honest,
    and it retires with the header or with `hub_queue.py` itself.
    """

    def test_the_reader_finds_every_rule_the_implementation_emits(self):
        """The static half, which can run on its own: no unreadable shapes, no
        unlisted indirect site, no stale allowlist entry, no supplier this
        reader cannot resolve. The DEMONSTRATED half cannot be checked from
        inside a single test, because it depends on what the rest of the suite
        ran -- that is `check_lint_rule_coverage`, called from
        `tearDownModule`.
        """
        findings = audit_lint_rule_coverage(
            (REPO_ROOT / "scripts" / "hub_queue.py").read_text(encoding="utf-8"),
            red_by_method={}, green_by_method={},
        )
        structural = {k: v for k, v in findings.items() if k not in ("undemonstrated", "red_only")}
        self.assertEqual(structural, {}, f"the reader cannot see every rule: {structural}")


class TestTheCoverageGuardItself(unittest.TestCase):
    """The guard above, fed constructed inputs, one case per way it can lie.

    SEVEN REVIEW ROUNDS FOUND THIS GUARD NARROWER THAN ITS CLAIM, one hole at a
    time, and every hole was a case reasoned about rather than constructed:
    literals only; an indirect emission whose supplier was never resolved; a map
    keyed by function so a second site collapsed into the first; a supplier
    return that could not be resolved and was skipped; a RED assertion counted
    from raw text so a docstring would do; then from the AST so `if False` would
    do; a `Problem(rule=...)` keyword form skipped for having no third
    positional argument; and no check on the GREEN half at all.

    Each row below is one of those, as an input this guard must reject. ADD A
    ROW WHENEVER ANOTHER WAY IS FOUND -- that is what these rows are for.
    """

    HUB_CLEAN = (
        "class Problem:\n"
        "    pass\n"
        "def parse_scalar(raw):\n"
        "    return None, 'bad', 'value'\n"
        "def parse_item_file(path, display):\n"
        "    rule = None\n"
        "    problems.append(Problem(display, 0, rule or 'value', 'x'))\n"
        "def check_one(item):\n"
        "    problems.append(Problem(item.path, 0, 'a-literal-rule', 'x'))\n"
    )
    RED_CLEAN = {"SomeCase.test_some_case": {"value", "a-literal-rule"}}
    GREEN_CLEAN = {"SomeCase.test_some_case": set()}

    def audit(self, hub=None, red=None, green=None):
        return audit_lint_rule_coverage(
            hub or self.HUB_CLEAN,
            red_by_method=self.RED_CLEAN if red is None else red,
            green_by_method=self.GREEN_CLEAN if green is None else green,
        )

    def test_the_constructed_clean_pair_has_no_findings(self):
        """The GREEN control. Without it every row below could pass vacuously."""
        self.assertEqual(self.audit(), {})

    def test_a_literal_rule_with_no_demonstration_is_reported(self):
        hub = self.HUB_CLEAN.replace("'a-literal-rule'", "'undemonstrated-rule'")
        self.assertEqual(self.audit(hub=hub).get("undemonstrated"), ["undemonstrated-rule"])

    def test_a_rule_demonstrated_red_with_no_green_is_reported(self):
        """The half this guard did not check at all until the seventh round."""
        self.assertEqual(self.audit(green={}).get("red_only"), ["a-literal-rule", "value"])

    def test_an_unrelated_green_elsewhere_does_not_pair_a_rule(self):
        """The hole that pairing GREEN to the CLASS left open.

        A new rule recorded by a method with no GREEN of its own is NOT paired
        by some other method's passing fixture. Under the per-class version it
        was, so adding an overbroad rule to an existing test class recreated
        the gap the GREEN check had just been added to close.
        """
        red = {"SomeCase.test_some_case": {"value", "a-literal-rule"}}
        hub = self.HUB_CLEAN.replace("'a-literal-rule'", "'new-rule'")
        red["OtherCase.test_new_rule"] = {"new-rule"}
        findings = self.audit(hub=hub, red=red, green={"SomeCase.test_some_case": set()})
        self.assertEqual(findings.get("red_only"), ["new-rule"])

    def test_two_methods_of_the_same_name_in_different_classes_do_not_merge(self):
        """The collision a bare-method key produced, tested AT THE KEY FUNCTION.

        This file has one real instance --
        `test_no_configuration_means_no_cross_check` in both
        `TestMembersCrossCheck` and `TestSoloCrossCheck` -- so a RED-only rule
        in one and an `assert_accepts` in the other read as a satisfied pair
        under the old key.

        THE FIRST VERSION OF THIS TEST WAS VACUOUS and the RED demonstration is
        the only reason I know. It passed two already-built key strings into
        `audit_lint_rule_coverage`, which exercises the AUDIT and never touches
        `_test_key` -- so reverting the key function to the bare-method form
        left it green. A test for a collision has to call the thing that
        produces the key.
        """
        class AlphaCase(unittest.TestCase):
            def test_same_name(self):
                pass

        class BetaCase(unittest.TestCase):
            def test_same_name(self):
                pass

        alpha, beta = _test_key(AlphaCase("test_same_name")), _test_key(BetaCase("test_same_name"))
        self.assertNotEqual(alpha, beta, "two classes' same-named methods share one key")
        self.assertEqual(alpha, "AlphaCase.test_same_name")

        # And with distinct keys the audit keeps them apart, which is the
        # consequence that matters.
        findings = self.audit(red={alpha: {"a-literal-rule"}, beta: {"value"}}, green={beta: set()})
        self.assertEqual(findings.get("red_only"), ["a-literal-rule"])

    def test_a_green_that_names_its_rule_pairs_across_methods(self):
        """And the declared cross-method pair still works, which is the point of
        `for_rules`: the asymmetry in `TestSoloCrossCheck` must stay expressible."""
        red = {"Pair.test_red_half": {"value", "a-literal-rule"}}
        green = {"Pair.test_green_half": {"value", "a-literal-rule"}}
        self.assertEqual(self.audit(red=red, green=green), {})

    def test_a_rule_named_by_keyword_is_read_not_skipped(self):
        hub = self.HUB_CLEAN.replace(
            "Problem(item.path, 0, 'a-literal-rule', 'x')",
            "Problem(path=item.path, line=0, rule='a-keyword-rule', message='x')",
        )
        self.assertEqual(self.audit(hub=hub).get("undemonstrated"), ["a-keyword-rule"])

    def test_an_emission_shape_this_reader_cannot_read_is_reported(self):
        hub = self.HUB_CLEAN + (
            "def check_three(item):\n"
            "    problems.append(Problem(item.path, 0))\n"
        )
        self.assertIn("unsupported_emissions", self.audit(hub=hub))

    def test_an_indirect_site_the_allowlist_does_not_name_is_reported(self):
        hub = self.HUB_CLEAN + (
            "def check_two(item):\n"
            "    other = 'x'\n"
            "    problems.append(Problem(item.path, 0, other, 'x'))\n"
        )
        self.assertIn("unlisted_sites", self.audit(hub=hub))

    def test_a_second_emission_at_a_listed_site_is_reported(self):
        """The hole that keying by function alone left open."""
        hub = self.HUB_CLEAN.replace(
            "    problems.append(Problem(display, 0, rule or 'value', 'x'))",
            "    problems.append(Problem(display, 0, rule or 'value', 'x'))\n"
            "    problems.append(Problem(display, 1, rule or 'value', 'y'))",
        )
        self.assertIn("repeated_sites", self.audit(hub=hub))

    def test_a_supplier_return_that_cannot_be_resolved_is_reported(self):
        """Not skipped: the other returns would otherwise cover for it."""
        hub = self.HUB_CLEAN.replace(
            "    return None, 'bad', 'value'",
            "    return None, 'bad', 'value'\n"
            "    return None, 'worse', some_variable",
        )
        self.assertIn("unresolvable_supplier_returns", self.audit(hub=hub))

    def test_a_supplier_that_yields_no_names_is_reported(self):
        hub = self.HUB_CLEAN.replace("    return None, 'bad', 'value'", "    return None, 'bad', ''")
        self.assertIn("empty_suppliers", self.audit(hub=hub))

    def test_a_stale_allowlist_entry_is_reported(self):
        hub = self.HUB_CLEAN.replace("rule or 'value'", "'value'")
        self.assertIn("stale_sites", self.audit(hub=hub))

    def test_a_demonstration_that_never_executed_cannot_be_recorded(self):
        """Why the RED half is collected at RUNTIME and not read from source.

        There is nothing to construct here: a call that does not run simply
        never reaches `DEMONSTRATED_RED`, so the rule is absent and reported.
        The row exists to say that this is the design and not an omission --
        three static readers in a row each counted something that never ran (a
        docstring, a comment, a body under `if False`), and no fourth reader
        would have been the last.
        """
        self.assertEqual(self.audit(red={}).get("undemonstrated"), ["a-literal-rule", "value"])


def _test_key(case) -> str:
    """`Class.method`, and the CLASS half is load-bearing.

    Keying the demonstration registries by the bare method name merges
    identically named methods in different classes. This file has one such
    pair -- `test_no_configuration_means_no_cross_check` in both
    `TestMembersCrossCheck` and `TestSoloCrossCheck` -- so a RED-only rule in
    one and an `assert_accepts` in the other would have read as a satisfied
    pair. Found by review, and it is the same defect as pairing GREEN to the
    class: a key too coarse to distinguish the things it is asked about.
    """
    return f"{type(case).__name__}.{case.id().rpartition('.')[2]}"


def rule_bearing_classes() -> set:
    """Classes in this file that CONTAIN an `assert_rejects` call.

    A static read, and legitimately so: the question is which classes *could*
    demonstrate a rule, not which demonstrations count. The second question is
    the one that must be answered at runtime, and is.
    """
    tree = ast.parse(Path(__file__).read_text(encoding="utf-8"))
    names = set()
    for cls in [n for n in ast.walk(tree) if isinstance(n, ast.ClassDef)]:
        for inner in ast.walk(cls):
            if (isinstance(inner, ast.Call) and isinstance(inner.func, ast.Attribute)
                    and inner.func.attr == "assert_rejects"):
                names.add(cls.name)
                break
    return names


def skipped_rule_bearing_classes() -> set:
    """Rule-bearing classes that `unittest` will not run.

    READ FROM THE OBJECTS AND NOT FROM THE DECORATOR TEXT, AND FROM BOTH PLACES
    `unittest` KEEPS THE FLAG. Three reviews closed this hole one variant at a
    time -- a decorator on the class, a decorator on a BASE the class inherits,
    then a decorator on every METHOD -- and each time the class never ran, was
    absent from `RAN_CLASSES`, and the teardown took its non-failing "not
    enforced" path, so continuous integration could go green with a rule's
    demonstrations absent.

    Rather than a fourth variant: `unittest` keeps skip state in exactly two
    places, `__unittest_skip__` on the class (inherited like any attribute) and
    `__unittest_skip__` on the method. Checking both is the whole mechanism, not
    another special case.

    A RUNTIME `self.skipTest(...)` is deliberately NOT chased here and does not
    need to be: a method that skips at runtime never reaches its
    `assert_rejects`, so its rules come back `undemonstrated` from the coverage
    audit itself -- the correct failure, by the correct route. This function
    exists for the skip COMMITTED TO THE REPOSITORY, which is the one that
    reaches continuous integration.

    It must be answerable WITHOUT running the class, which is why it reads
    attributes and not the registries: a skipped class produces no runtime
    record at all, and that is exactly what has to be told apart from a class
    the developer filtered out at the command line.
    """
    bearing = rule_bearing_classes()
    skipped = set()
    for name in bearing:
        cls = globals().get(name)
        if cls is None:
            continue
        if getattr(cls, "__unittest_skip__", False):
            skipped.add(name)
            continue
        for attr in vars(cls).values():
            if getattr(attr, "__unittest_skip__", False) or getattr(
                attr, "__unittest_expecting_failure__", False
            ):
                skipped.add(name)
                break
    return skipped


def tearDownModule():
    """Enforce the header's claim against what the suite ACTUALLY demonstrated.

    A module teardown rather than a test, because the answer depends on every
    other test having run, and no test can depend on the ones after it. It
    raises, which both `unittest` and `pytest` report as an error against this
    module -- visible, and named in the message.

    IT ONLY ENFORCES WHEN EVERY RULE-BEARING CLASS RAN, and says so when it does not.
    Under `pytest -k` a subset executes, and a rule whose test was filtered out
    would otherwise look undemonstrated -- a guard that cries wolf under normal
    developer use is a guard that gets deleted. Continuous integration runs the
    full suite, so the claim is enforced there on every push.

    The notice goes to stderr, which `pytest` captures unless given `-s`; under
    plain `unittest` it is always visible. That is a cosmetic limit of the
    not-enforced PATH only -- when the whole module runs, the check raises, and
    a raise is never captured away.
    """
    # A COMMITTED SKIP MUST FAIL, NOT DISABLE. A review verified the hole:
    # marking one rule-bearing class `@unittest.skip` left all tests passing
    # with the teardown merely printing that coverage was not enforced, so
    # continuous integration could go green with every demonstration for
    # several rules absent -- the same claimed-scope failure this guard exists
    # to prevent, reached by a decorator someone committed on purpose. A second
    # review then found the inherited case, which is why the detector reads the
    # class's effective `__unittest_skip__` rather than its decorator text.
    skipped = sorted(skipped_rule_bearing_classes())
    if skipped:
        raise AssertionError(
            "a rule-bearing class, a base it inherits, or one of its methods carries a "
            "skip decorator, which would disable this check rather than fail it: "
            f"{', '.join(skipped)}. Remove the skip, or move its rules into "
            "CHECK_ONLY_RULES with a reason."
        )

    missing = sorted(rule_bearing_classes() - RAN_CLASSES)
    if missing:
        print(
            "\n[coverage] not enforced: these rule-bearing classes did not run "
            f"({', '.join(missing)}). Run the whole module to enforce it.",
            file=sys.stderr,
        )
        return
    findings = audit_lint_rule_coverage(
        (REPO_ROOT / "scripts" / "hub_queue.py").read_text(encoding="utf-8"),
        red_by_method=DEMONSTRATED_RED,
        green_by_method=DEMONSTRATED_GREEN,
    )
    if findings:
        raise AssertionError(f"the header's claim is false: {findings}")


if __name__ == "__main__":
    unittest.main()
