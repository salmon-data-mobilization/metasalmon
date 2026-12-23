#!/usr/bin/env python3
"""Tests for `scripts/hub_sdp_pins.py`, which renders and checks `sdp-pins`.

Every RED has its GREEN: a stale block is shown failing and then, once
rendered, passing, so the check is shown to be usable and not merely strict.
The missing-checkout cases assert exit 2, never 0, because a sibling that is
absent has not agreed with anything (AGENTS.md: an empty result is a claim
about the instrument).

Every fixture lives in a temporary directory. Nothing here writes into this
repository, runs git or makes a network call. The one test that reads the real
tree copies it first and plants the stale block in the copy.

Run with:

    python3 scripts/tests/test_hub_sdp_pins.py

RETIRES WHEN: `scripts/hub_sdp_pins.py` is deleted.
"""

from __future__ import annotations

import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import hub_sdp_pins  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parent.parent.parent

COMMIT = "466d3e821160118424c3d8c81a36a368ee5d6d57"
FILES = {
    "schema/sdp.rules.yaml": "b" * 64,
    "profiles/salmon-data-package/v0.3/profile.json": "a" * 64,
}

ROADMAP = """# ROADMAP

## Release index

### smn-data-pkg (SDP spec) — current **sdp-0.3.3**

| Version | Date | One line |
|---|---|---|
| sdp-0.3.3 | 2026-11-24 | Patch |
| sdp-0.3.2 | 2026-09-27 | Minor |
| sdp-0.3.0 | 2026-08-14 | Breaking |
| 0.1.1 | 2026-01-14 | Old |

Intro to the spread.

<!-- hub:generated:sdp-pins -->
<!-- /hub:generated:sdp-pins -->

| Consumer | Declares or pins | Current? |
|---|---|---|

### psc-salmon-vocabularies — latest **tag** v0.1.0-alpha.2

| Version | Date | One line |
|---|---|---|
| sdp-9.9.9 | never | A row in another section must not count |
"""


def manifest(tag="sdp-0.3.3", commit=COMMIT, files=None) -> str:
    return json.dumps(
        {
            "source": "https://github.com/salmon-data-mobilization/smn-data-pkg",
            "tag": tag,
            "commit": commit,
            "files": FILES if files is None else files,
        },
        indent=2,
    )


class PinsTestCase(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        base = Path(self._tmp.name)
        self.root = base / "metasalmon"
        self.mirror = base / "metasalmonpy"
        self.write(self.root / hub_sdp_pins.HUB_MANIFEST, manifest())
        self.write(self.mirror / hub_sdp_pins.MIRROR_MANIFEST, manifest())
        self.roadmap = self.write(self.root / hub_sdp_pins.RELEASE_INDEX_FILE, ROADMAP)

    @staticmethod
    def write(path: Path, text: str) -> Path:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")
        return path

    def run_pins(self, command, mirror=True):
        buffer = io.StringIO()
        argv = [command, "--root", str(self.root)]
        if mirror:
            argv += ["--metasalmonpy", str(self.mirror)]
        code = hub_sdp_pins.main(argv, out=buffer)
        return code, buffer.getvalue()

    def block(self) -> str:
        text = self.roadmap.read_text(encoding="utf-8")
        start = text.index("<!-- hub:generated:sdp-pins -->")
        end = text.index("<!-- /hub:generated:sdp-pins -->")
        return text[start:end]


class TestRenderAndCheck(PinsTestCase):
    def test_an_unrendered_block_fails_and_a_rendered_one_passes(self):
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
        self.assertIn("DRIFT: knowledge/roadmap.md block `hub:generated:sdp-pins`", output)
        self.assertIn("python3 scripts/hub_sdp_pins.py render", output)
        code, output = self.run_pins("render")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
        block = self.block()
        self.assertIn("| `metasalmon` | `sdp-0.3.3` | `466d3e8` | 2 | Yes |", block)
        self.assertIn("| `metasalmonpy` | `sdp-0.3.3` | `466d3e8` | 2 | Yes |", block)
        self.assertIn("the same 2 files with the same SHA-256 values", block)

    def test_check_writes_nothing_and_render_touches_nothing_outside_the_markers(self):
        before = self.roadmap.read_text(encoding="utf-8")
        self.run_pins("check")
        self.assertEqual(self.roadmap.read_text(encoding="utf-8"), before)
        self.run_pins("render")
        after = self.roadmap.read_text(encoding="utf-8")
        head = before.index("<!-- hub:generated:sdp-pins -->")
        tail = before.index("<!-- /hub:generated:sdp-pins -->")
        self.assertEqual(after[:head], before[:head])
        self.assertTrue(after.endswith(before[tail:]))
        self.run_pins("render")
        self.assertEqual(self.roadmap.read_text(encoding="utf-8"), after, "render is idempotent")

    def test_a_metasalmonpy_pin_move_the_hub_has_not_rendered_fails(self):
        # The case the workflow exists for: metasalmonpy `main` moves, and the
        # next hub run goes red until the block is rendered.
        self.run_pins("render")
        self.write(self.mirror / hub_sdp_pins.MIRROR_MANIFEST,
                   manifest(tag="sdp-0.3.2", commit="6806319c6e88d14064688be7f981e8735269c558"))
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
        self.run_pins("render")
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
        self.assertIn("| `metasalmonpy` | `sdp-0.3.2` | `6806319` | 2 | No: `sdp-0.3.3` is |",
                      self.block())

    def test_a_hand_edited_block_fails(self):
        self.run_pins("render")
        text = self.roadmap.read_text(encoding="utf-8")
        self.roadmap.write_text(
            text.replace("| `metasalmonpy` | `sdp-0.3.3`", "| `metasalmonpy` | `sdp-0.3.2`"),
            encoding="utf-8",
        )
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
        self.run_pins("render")
        code, _ = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK)

    def test_differing_bundles_are_named(self):
        changed = dict(FILES, **{"schema/sdp.rules.yaml": "c" * 64})
        self.write(self.mirror / hub_sdp_pins.MIRROR_MANIFEST, manifest(files=changed))
        self.run_pins("render")
        self.assertIn(
            "The two manifests differ in 1 file(s), by path or SHA-256: `schema/sdp.rules.yaml`.",
            self.block(),
        )


class TestNewestSpecRelease(PinsTestCase):
    def test_a_new_release_row_makes_both_pins_stale_and_the_heading_must_follow(self):
        self.run_pins("render")
        text = self.roadmap.read_text(encoding="utf-8")
        self.roadmap.write_text(
            text.replace("| sdp-0.3.3 | 2026-11-24 |", "| sdp-0.3.4 | 2027-01-05 | Next |\n"
                         "| sdp-0.3.3 | 2026-11-24 |"),
            encoding="utf-8",
        )
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
        self.assertIn("calls `sdp-0.3.3` current, and the newest row of its table is `sdp-0.3.4`",
                      output)
        # Rendering fixes the block but not the heading, which is outside it.
        code, output = self.run_pins("render")
        self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
        self.assertIn("No: `sdp-0.3.4` is", self.block())
        text = self.roadmap.read_text(encoding="utf-8")
        self.roadmap.write_text(
            text.replace("current **sdp-0.3.3**", "current **sdp-0.3.4**"), encoding="utf-8"
        )
        code, output = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)

    def test_the_newest_is_the_highest_version_not_the_first_row(self):
        name, current = hub_sdp_pins.newest_spec_release(
            "### smn-data-pkg (SDP spec)\n\n| sdp-0.3.2 | x |\n| sdp-0.10.0 | x |\n| sdp-0.9.1 | x |\n"
        )
        self.assertEqual((name, current), ("sdp-0.10.0", None))

    def test_rows_in_another_section_do_not_count(self):
        name, current = hub_sdp_pins.newest_spec_release(ROADMAP)
        self.assertEqual((name, current), ("sdp-0.3.3", "sdp-0.3.3"))


class TestCannotRun(PinsTestCase):
    """Every unreadable source exits 2. None of them may look like agreement."""

    def assert_cannot_run(self, needle, command="check", mirror=True):
        code, output = self.run_pins(command, mirror=mirror)
        self.assertEqual(code, hub_sdp_pins.EXIT_UNREADABLE, output)
        self.assertIn(needle, output)
        return output

    def test_a_missing_metasalmonpy_checkout_fails_loudly(self):
        shutil.rmtree(self.mirror)
        for command in ("check", "render"):
            with self.subTest(command=command):
                output = self.assert_cannot_run("not agreement", command)
                self.assertIn("METASALMONPY_PATH", output)

    def test_the_sibling_is_found_by_the_environment_then_beside_the_root(self):
        self.run_pins("render")
        with patch.dict(os.environ, {"METASALMONPY_PATH": str(self.mirror)}):
            code, output = self.run_pins("check", mirror=False)
            self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
        env = {k: v for k, v in os.environ.items() if k != "METASALMONPY_PATH"}
        with patch.dict(os.environ, env, clear=True):
            # The fixture's sibling is `../metasalmonpy`, the default.
            code, output = self.run_pins("check", mirror=False)
            self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
            shutil.rmtree(self.mirror)
            self.assert_cannot_run("not agreement", mirror=False)

    def test_an_unreadable_or_incomplete_manifest_fails(self):
        path = self.mirror / hub_sdp_pins.MIRROR_MANIFEST
        for text, needle in (
            ("{not json", "not readable JSON"),
            (manifest(tag="0.3.3"), "names no `sdp-X.Y.Z` tag"),
            (manifest(commit="466d3e8"), "names no full commit"),
            (manifest(files={}), "lists no files"),
        ):
            with self.subTest(needle=needle):
                self.write(path, text)
                self.assert_cannot_run(needle)
        self.write(path, manifest())
        self.run_pins("render")
        code, _ = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK)

    def test_a_missing_block_or_an_unpaired_marker_fails(self):
        text = self.roadmap.read_text(encoding="utf-8")
        self.roadmap.write_text(
            text.replace("<!-- hub:generated:sdp-pins -->\n<!-- /hub:generated:sdp-pins -->\n", ""),
            encoding="utf-8",
        )
        self.assert_cannot_run("nothing to check")
        self.roadmap.write_text(
            text.replace("<!-- /hub:generated:sdp-pins -->\n", ""), encoding="utf-8"
        )
        self.assert_cannot_run("do not pair up")
        self.roadmap.write_text(text, encoding="utf-8")
        self.run_pins("render")
        code, _ = self.run_pins("check")
        self.assertEqual(code, hub_sdp_pins.EXIT_OK)

    def test_a_missing_spec_section_or_table_fails(self):
        text = self.roadmap.read_text(encoding="utf-8")
        self.roadmap.write_text(text.replace("smn-data-pkg (SDP spec)", "smn-data-pkg"),
                                encoding="utf-8")
        self.assert_cannot_run("no `smn-data-pkg (SDP spec)` heading")
        stripped = "\n".join(
            line for line in text.split("\n") if not line.startswith("| sdp-0.3")
        )
        self.roadmap.write_text(stripped, encoding="utf-8")
        self.assert_cannot_run("has no `| sdp-X.Y.Z |` table row")


class TestTheRealTree(unittest.TestCase):
    def test_a_planted_stale_block_in_a_copy_of_the_real_release_index_fails(self):
        # The positive control against real bytes: the committed release index
        # and metasalmon's committed manifest, standing in for metasalmonpy's
        # too, rendered in a copy so the test does not assume the two packages'
        # real manifests agree; then the metasalmonpy row is hand-edited to an
        # older tag and the check must fail.
        real_roadmap = REPO_ROOT / hub_sdp_pins.RELEASE_INDEX_FILE
        real_manifest = REPO_ROOT / hub_sdp_pins.HUB_MANIFEST
        if not (real_roadmap.is_file() and real_manifest.is_file()):
            self.skipTest("the real release index is not in this checkout")
        with tempfile.TemporaryDirectory() as tmp:
            root, mirror = Path(tmp) / "metasalmon", Path(tmp) / "metasalmonpy"
            for path, source in (
                (root / hub_sdp_pins.RELEASE_INDEX_FILE, real_roadmap),
                (root / hub_sdp_pins.HUB_MANIFEST, real_manifest),
                (mirror / hub_sdp_pins.MIRROR_MANIFEST, real_manifest),
            ):
                path.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, path)

            def run(command="check"):
                out = io.StringIO()
                code = hub_sdp_pins.main(
                    [command, "--root", str(root), "--metasalmonpy", str(mirror)], out=out
                )
                return code, out.getvalue()

            code, output = run("render")
            self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
            code, output = run()
            self.assertEqual(code, hub_sdp_pins.EXIT_OK, output)
            roadmap = root / hub_sdp_pins.RELEASE_INDEX_FILE
            text = roadmap.read_text(encoding="utf-8")
            tag = json.loads(real_manifest.read_text(encoding="utf-8"))["tag"]
            row = f"| `metasalmonpy` | `{tag}` |"
            self.assertIn(row, text)
            roadmap.write_text(text.replace(row, "| `metasalmonpy` | `sdp-0.0.1` |"),
                               encoding="utf-8")
            code, output = run()
            self.assertEqual(code, hub_sdp_pins.EXIT_DRIFT, output)
            self.assertIn("DRIFT: knowledge/roadmap.md block `hub:generated:sdp-pins`", output)


if __name__ == "__main__":
    unittest.main()
