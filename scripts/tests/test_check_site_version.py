#!/usr/bin/env python3
"""Tests for `scripts/check-site-version.py`.

Each test writes a small package and site into a temporary directory and runs
the script on it as a subprocess, so what is asserted is the exit status a CI
job would see. Every failing case starts from the same site that passes, with
one thing changed.

Run with:

    python3 scripts/tests/test_check_site_version.py

Retires when: `scripts/check-site-version.py` is deleted.
"""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "check-site-version.py"

EXIT_OK, EXIT_FINDINGS, EXIT_CANNOT_RUN = 0, 1, 2

REDIRECT = (
    '<html><head><meta http-equiv="refresh" '
    'content="0;URL=https://example.invalid/reference/f.html" /></head></html>'
)


def page(version: str, body: str = "") -> str:
    return (
        '<nav><small class="nav-text text-muted me-auto" '
        'data-bs-toggle="tooltip" data-bs-placement="bottom" title="">'
        f"{version}</small></nav>{body}"
    )


def news(*versions: str) -> str:
    return "".join(
        f'<h2 class="pkg-version" data-toc-text="{v}">metasalmon {v}'
        '<a class="anchor" href="#x"></a></h2>'
        for v in versions
    )


class TestSiteVersion(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.write("DESCRIPTION", "Package: metasalmon\nVersion: 0.6.3\n")
        self.write("docs/index.html", page("0.6.3"))
        self.write("docs/reference/f.html", page("0.6.3"))
        self.write("docs/reference/alias.html", REDIRECT)
        self.write("docs/news/index.html", page("0.6.3", news("0.6.3", "0.6.2")))

    def write(self, name: str, text: str) -> None:
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def run_check(self) -> subprocess.CompletedProcess:
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.root)],
            capture_output=True,
            text=True,
        )

    def assert_finding(self, expected: str) -> None:
        result = self.run_check()
        self.assertEqual(result.returncode, EXIT_FINDINGS, result.stdout + result.stderr)
        self.assertIn(expected, result.stdout)

    def assert_cannot_run(self, expected: str) -> None:
        result = self.run_check()
        self.assertEqual(result.returncode, EXIT_CANNOT_RUN, result.stdout + result.stderr)
        self.assertIn(expected, result.stderr)

    def test_a_site_at_the_package_version_passes(self):
        result = self.run_check()
        self.assertEqual(result.returncode, EXIT_OK, result.stdout + result.stderr)
        self.assertIn("all 3 built pages", result.stdout)

    def test_a_version_bump_without_a_rebuild_fails(self):
        self.write("DESCRIPTION", "Package: metasalmon\nVersion: 0.7.0\n")
        self.assert_finding("docs/index.html: built at 0.6.3")
        self.assert_finding("docs/news/index.html: no heading for 0.7.0")

    def test_a_partial_build_fails_on_the_pages_it_left(self):
        self.write("DESCRIPTION", "Package: metasalmon\nVersion: 0.7.0\n")
        self.write("docs/news/index.html", page("0.7.0", news("0.7.0", "0.6.3")))
        self.assert_finding("docs/reference/f.html: built at 0.6.3")

    def test_a_page_left_behind_by_a_removed_function_fails(self):
        self.write("docs/reference/gone.html", page("0.2.6"))
        self.assert_finding("docs/reference/gone.html: built at 0.2.6")

    def test_a_page_with_no_stamp_that_is_not_a_redirect_fails(self):
        self.write("docs/extra.html", "<html><body>Hello</body></html>")
        self.assert_finding("docs/extra.html: carries no version")

    def test_a_changelog_without_the_version_fails(self):
        self.write("docs/news/index.html", page("0.6.3", news("0.6.2")))
        self.assert_finding("docs/news/index.html: no heading for 0.6.3")

    def test_a_longer_version_does_not_stand_in_for_the_heading(self):
        for longer in ("0.6.30", "0.6.3.9000"):
            with self.subTest(longer=longer):
                self.write("docs/news/index.html", page("0.6.3", news(longer)))
                self.assert_finding("docs/news/index.html: no heading for 0.6.3")

    def test_a_missing_changelog_page_fails(self):
        (self.root / "docs/news/index.html").unlink()
        self.assert_finding("docs/news/index.html: missing")

    def test_a_check_that_cannot_look_does_not_pass(self):
        with self.subTest("no stamp anywhere"):
            for path in (self.root / "docs").rglob("*.html"):
                path.write_text(REDIRECT, encoding="utf-8")
            self.assert_cannot_run("no page carries pkgdown's version stamp")
        with self.subTest("no pages"):
            for path in (self.root / "docs").rglob("*.html"):
                path.unlink()
            self.assert_cannot_run("no HTML page")
        with self.subTest("no version"):
            self.write("DESCRIPTION", "Package: metasalmon\n")
            self.assert_cannot_run("no Version field")


if __name__ == "__main__":
    unittest.main()
