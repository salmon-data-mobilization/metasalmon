#!/usr/bin/env python3
"""Fail when the committed website was not built at the package's version.

`docs/` is the public site, built by hand with `scripts/build-pkgdown.R` and
published as committed. Nothing tied that build to a release, so 0.6.0, 0.6.1,
0.6.2 and 0.6.3 all shipped while the site still said 0.5.0. Brett noticed on
2026-12-23. The changelog stopped at 0.5.0, and the home page named the MIT
licence after the package had moved to CC BY 4.0.

What it checks
--------------
pkgdown stamps the package version in the navigation bar of every page it
builds. So, against `Version` in DESCRIPTION:

1. Every HTML page under `docs/` carries that version. This is a sweep and not
   a look at the home page, because a `--news-only` or single-page build after
   a version bump updates only the pages it was asked for. It also finds a page
   left behind for a function that no longer exists: three of those had said
   0.2.6 since August.
2. A page with no stamp is a redirect, the only kind of page pkgdown writes
   without one. Any other page without a stamp is a finding, since nothing says
   which version built it.
3. The changelog page has a heading for that version.

What it does not check
----------------------
It compares versions and not content. A help page, an article or a NEWS entry
edited between two releases without a rebuild passes, because the version has
not moved. AGENTS.md asks for a build after such a change, and that is still a
habit rather than a check.

Exit status: 0 when the site matches, 1 on any finding, 2 when the check could
not run (no DESCRIPTION version, no site, or no stamped page at all). A check
that could not look must never report that it looked and found nothing.

Usage: python3 scripts/check-site-version.py [PACKAGE_ROOT]

Retires when: `docs/` stops being committed, because CI builds and publishes
the site from the package source, as metasalmonpy's does.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

EXIT_OK, EXIT_FINDINGS, EXIT_CANNOT_RUN = 0, 1, 2

VERSION_RE = re.compile(r"^Version:[ \t]*(\S+)[ \t]*$", re.MULTILINE)
# pkgdown's navbar version: `text-muted` for a release, another `text-*` class
# for a development version.
STAMP_RE = re.compile(
    r'<small class="nav-text text-[^"]*"[^>]*>\s*([^<\s]+)\s*</small>'
)
REDIRECT_RE = re.compile(r'<meta http-equiv="refresh"', re.IGNORECASE)

REBUILD = (
    "Rebuild the whole site with `Rscript scripts/build-pkgdown.R` and commit "
    "docs/ in the same pull request. If a page is still listed after a full "
    "build, its source is gone: delete the page."
)


class CannotRun(Exception):
    pass


def package_version(root: Path) -> str:
    description = root / "DESCRIPTION"
    if not description.is_file():
        raise CannotRun(f"no DESCRIPTION in {root}")
    match = VERSION_RE.search(description.read_text(encoding="utf-8"))
    if match is None:
        raise CannotRun(f"{description} has no Version field")
    return match.group(1)


def check(root: Path) -> tuple[str, int, list[str]]:
    """Return the package version, the stamped page count, and the findings."""
    version = package_version(root)
    site = root / "docs"
    pages = sorted(site.rglob("*.html"), key=lambda p: p.as_posix())
    if not pages:
        raise CannotRun(f"no HTML page under {site}")

    findings: list[str] = []
    stamped = 0
    for page in pages:
        html = page.read_text(encoding="utf-8")
        name = page.relative_to(root).as_posix()
        stamp = STAMP_RE.search(html)
        if stamp is not None:
            stamped += 1
            if stamp.group(1) != version:
                findings.append(f"{name}: built at {stamp.group(1)}")
        elif REDIRECT_RE.search(html) is None:
            findings.append(f"{name}: carries no version and is not a redirect")
    if stamped == 0:
        raise CannotRun(
            "no page carries pkgdown's version stamp, so the pattern this "
            "check looks for has probably changed"
        )

    changelog = site / "news" / "index.html"
    heading = re.compile(
        r"<h2\b[^>]*>\s*\S+ " + re.escape(version) + r"(?![\w.])"
    )
    if not changelog.is_file():
        findings.append("docs/news/index.html: missing")
    elif heading.search(changelog.read_text(encoding="utf-8")) is None:
        findings.append(f"docs/news/index.html: no heading for {version}")
    return version, stamped, findings


def main(argv: list[str]) -> int:
    if len(argv) > 2:
        print("usage: check-site-version.py [PACKAGE_ROOT]", file=sys.stderr)
        return EXIT_CANNOT_RUN
    root = Path(argv[1]) if len(argv) == 2 else Path(__file__).resolve().parent.parent
    try:
        version, stamped, findings = check(root)
    except CannotRun as error:
        print(f"check-site-version: cannot run: {error}", file=sys.stderr)
        return EXIT_CANNOT_RUN
    if findings:
        print(f"The package is at {version}, and the committed site is not:")
        for finding in findings:
            print(f"  {finding}")
        print(REBUILD)
        return EXIT_FINDINGS
    print(f"OK: all {stamped} built pages under docs/ are at {version}.")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
