#!/usr/bin/env python3
"""Render and check the `sdp-pins` block: which SDP spec tag each package pins.

WHY THIS EXISTS
---------------
One present-tense fact, which SDP spec tag metasalmon and metasalmonpy each pin
and vendor and whether that tag is the newest spec release, was written by hand
in the release index, in parity-register row 38 and in the port passages. When
metasalmon pull request 295 and metasalmonpy pull request 126 moved both pins
to `sdp-0.3.3`, four copies went stale and review found them one at a time.
Brett, 2026-12-12: make it hard to write that drift in the first place. The
member count had the same shape and got the same answer in pull request 289:
one source, a generated block, a check that fails when the block is stale, and
a lint rule against restating the fact in prose. This is that answer for the
pins. The lint rule is `sdp-pin-in-prose` in `scripts/hub_queue.py`.

THE SOURCES
-----------
  * metasalmon's pin: `inst/extdata/sdp-bundle-manifest.json` in this tree.
  * metasalmonpy's pin: `data/sdp-bundle-manifest.json` in a metasalmonpy
    checkout, found the way `scripts/check-parity-registers.py` finds
    `PARITY.md`: `--metasalmonpy PATH`, else `METASALMONPY_PATH`, else
    `../metasalmonpy` beside this repository.
  * the newest spec release: the highest `sdp-X.Y.Z` row of the release table
    under the `smn-data-pkg (SDP spec)` heading of `knowledge/roadmap.md`,
    which is the one place the hub lists spec releases.

A manifest stands for its package's pin because each package's own test holds
the two together offline: metasalmon's `tests/testthat/test-schema-helpers.R`
fails when the manifest, the vendored bytes and
`.ms_sdp_schema_pinned_base_url()` disagree, and metasalmonpy's
`tests/test_sdp_schema.py` does the same for `SDP_SPEC_TAG`. Reading the pin
constants here instead would be a third reading of a fact two test suites
already reduce to one file each.

The release table is the source for "newest" rather than smn-data-pkg's tags
because adding a row there is the act the hub performs when a spec is released,
it is readable offline with no third checkout, and it records what a tag list
cannot (`sdp-0.3.1` was filed and never tagged). The cost is stated below.

The heading of that section names the current release too, so this program
also fails when the heading and the table's newest row disagree: they are two
copies of one fact a few lines apart, and nothing else compares them.

WHAT RUNS IT
------------
`.github/workflows/parity-registers.yaml`, on every pull request and on every
push to `main`, against metasalmonpy's `main` as it is at that moment. So a
metasalmonpy pin change that the hub has not rendered shows red on the next hub
pull request or push to `main`, not on the metasalmonpy merge itself, which
starts no workflow here. The fix is to run `render` and commit the block.

WHAT IT DOES NOT CHECK, because a guard whose claimed scope exceeds its real
scope is worse than none:

  * It reads manifests, never the pin constants or the vendored bytes; the two
    packages' own tests hold those to their manifests.
  * It does not know which release of either package carries a tag. The block
    describes metasalmon's tree as checked out and metasalmonpy's checkout as
    found, which in CI is `main`.
  * "Newest" is only as current as the release table. A spec tag cut without a
    row there is invisible, and the block keeps reading "Yes".
  * Prose outside the block is the lint rule's job, not this program's.

Usage
-----
    python3 scripts/hub_sdp_pins.py check  [--metasalmonpy PATH] [--root PATH]
    python3 scripts/hub_sdp_pins.py render [--metasalmonpy PATH] [--root PATH]

`check` writes nothing. `render` rewrites every `sdp-pins` block in the prose
roots `hub_queue.py` scans and touches no byte outside the markers. Exit 0 when
the blocks are current, 1 on drift (`check` only) or a heading that disagrees
with its table, and 2 when a source cannot be read. A missing metasalmonpy
checkout is 2, never 0: a sibling that is absent has not agreed with anything.

*Retires when:* the release index stops stating which tag each package pins,
or the two packages read their pin from one shared source. The block, its
`generated_blocks:` entry, the workflow step and this program go together.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import hub_queue  # noqa: E402

EXIT_OK = 0
EXIT_DRIFT = 1
EXIT_UNREADABLE = 2

BLOCK_NAME = "sdp-pins"
RENDER_COMMAND = "python3 scripts/hub_sdp_pins.py render"
DO_NOT_EDIT = (
    "<!-- Generated from each package's SDP bundle manifest and the spec release "
    "table above. Edit those, not this block; regenerate with `"
    + RENDER_COMMAND
    + "`. -->"
)

RELEASE_INDEX_FILE = "knowledge/roadmap.md"
HUB_MANIFEST = "inst/extdata/sdp-bundle-manifest.json"
MIRROR_MANIFEST = "data/sdp-bundle-manifest.json"

SPEC_HEADING_RE = re.compile(r"^(#{1,6})[ \t]+smn-data-pkg \(SDP spec\)(?P<rest>.*)$")
SPEC_ROW_RE = re.compile(r"^\|[ \t]*sdp-(\d+)\.(\d+)\.(\d+)[ \t]*\|")
HEADING_CURRENT_RE = re.compile(r"\bcurrent[ \t]+\**(sdp-\d+\.\d+\.\d+)\**")
TAG_RE = re.compile(r"sdp-\d+\.\d+\.\d+")
COMMIT_RE = re.compile(r"[0-9a-f]{40}")


class CannotRun(Exception):
    """A source that cannot be read. Exit 2, never a quiet pass."""


def default_mirror(root: Path) -> Path:
    return Path(os.environ.get("METASALMONPY_PATH") or str(root.parent / "metasalmonpy"))


def read_manifest(path: Path, who: str) -> dict:
    if not path.is_file():
        raise CannotRun(
            f"cannot read {who}'s manifest at {path}. "
            + (
                "A missing metasalmonpy checkout is not agreement: pass "
                "--metasalmonpy, or set METASALMONPY_PATH to a checkout."
                if who == "metasalmonpy"
                else "This program must run from a metasalmon tree."
            )
        )
    try:
        manifest = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise CannotRun(f"{who}'s manifest at {path} is not readable JSON: {error}") from None
    tag, commit, files = manifest.get("tag"), manifest.get("commit"), manifest.get("files")
    if not isinstance(tag, str) or not TAG_RE.fullmatch(tag):
        raise CannotRun(f"{who}'s manifest at {path} names no `sdp-X.Y.Z` tag (read {tag!r})")
    if not isinstance(commit, str) or not COMMIT_RE.fullmatch(commit):
        raise CannotRun(f"{who}'s manifest at {path} names no full commit (read {commit!r})")
    if not isinstance(files, dict) or not files:
        raise CannotRun(f"{who}'s manifest at {path} lists no files")
    return manifest


def newest_spec_release(roadmap_text: str) -> tuple[str, str | None]:
    """Return (newest tag in the spec release table, tag the heading calls current).

    The table is the first one after the heading, read up to the next heading of
    the same or a higher level. Finding no heading or no row raises, because an
    empty table read as "nothing is newer" would pass every pin.
    """
    lines = roadmap_text.split("\n")
    start = level = None
    current = None
    for index, line in enumerate(lines):
        match = SPEC_HEADING_RE.match(line)
        if match:
            start, level = index, len(match.group(1))
            found = HEADING_CURRENT_RE.search(match.group("rest"))
            current = found.group(1) if found else None
            break
    if start is None:
        raise CannotRun(
            f"{RELEASE_INDEX_FILE} has no `smn-data-pkg (SDP spec)` heading, so there is "
            "no spec release table to read the newest release from"
        )
    versions = []
    for line in lines[start + 1 :]:
        heading = hub_queue.MARKDOWN_HEADING_RE.match(line)
        if heading and len(heading.group(1)) <= level:
            break
        row = SPEC_ROW_RE.match(line.strip())
        if row:
            versions.append(tuple(int(part) for part in row.groups()))
    if not versions:
        raise CannotRun(
            f"the `smn-data-pkg (SDP spec)` section of {RELEASE_INDEX_FILE} has no "
            "`| sdp-X.Y.Z |` table row, so the newest spec release cannot be read"
        )
    newest = max(versions)
    return "sdp-" + ".".join(str(part) for part in newest), current


def render_lines(hub: dict, mirror: dict, newest: str) -> list[str]:
    rows = [
        "| Package | Pins and vendors | Bundle commit | Files | Newest spec release? |",
        "|---|---|---|---|---|",
    ]
    for name, manifest in (("metasalmon", hub), ("metasalmonpy", mirror)):
        tag = manifest["tag"]
        current = "Yes" if tag == newest else f"No: `{newest}` is"
        rows.append(
            f"| `{name}` | `{tag}` | `{manifest['commit'][:7]}` | "
            f"{len(manifest['files'])} | {current} |"
        )
    hub_files, mirror_files = hub["files"], mirror["files"]
    differ = sorted(
        path
        for path in set(hub_files) | set(mirror_files)
        if hub_files.get(path) != mirror_files.get(path)
    )
    rows.append("")
    if differ:
        listed = ", ".join(f"`{path}`" for path in differ)
        rows.append(
            f"The two manifests differ in {len(differ)} file(s), by path or SHA-256: {listed}."
        )
    else:
        rows.append(
            f"The two manifests list the same {len(hub_files)} files with the same SHA-256 values."
        )
    return rows


def blocks_in(root: Path) -> list[tuple[Path, str]]:
    """Every prose file carrying an `sdp-pins` block, with its text.

    A file whose markers for this block do not pair up raises rather than
    being skipped, because a skipped half-block is a block nobody checks.
    """
    found = []
    for path in hub_queue.find_prose_files(root, hub_queue.DEFAULT_PROSE_ROOTS):
        text = path.read_text(encoding="utf-8")
        if BLOCK_NAME not in text:
            continue
        opens = [n for n in hub_queue.OPEN_MARKER_RE.findall(text) if n == BLOCK_NAME]
        closes = [n for n in hub_queue.CLOSE_MARKER_RE.findall(text) if n == BLOCK_NAME]
        whole = [m for m in hub_queue.BLOCK_RE.finditer(text) if m.group("name") == BLOCK_NAME]
        if not opens and not closes:
            continue
        if not (len(opens) == len(closes) == len(whole)):
            raise CannotRun(
                f"{path.relative_to(root)}: the `hub:generated:{BLOCK_NAME}` markers do not "
                "pair up, so the block they delimit cannot be read"
            )
        found.append((path, text))
    if not found:
        raise CannotRun(
            f"no `<!-- hub:generated:{BLOCK_NAME} -->` block is in the prose this program "
            f"reads, so there is nothing to check. It belongs in {RELEASE_INDEX_FILE}."
        )
    return found


def substitute(text: str, body_lines: list[str]) -> str:
    newline = "\r\n" if "\r\n" in text else "\n"
    body = newline + newline.join([DO_NOT_EDIT, ""] + body_lines) + newline

    def one(match: re.Match) -> str:
        if match.group("name") != BLOCK_NAME:
            return match.group(0)
        return match.group("open") + body + match.group("close")

    return hub_queue.BLOCK_RE.sub(one, text)


def main(argv=None, out=None) -> int:
    out = out or sys.stdout
    parser = argparse.ArgumentParser(
        prog="hub_sdp_pins.py",
        description="Render or check the sdp-pins generated block. Reads files only.",
    )
    parser.add_argument("command", choices=("check", "render"))
    parser.add_argument("--root", default=None, help="metasalmon repository root")
    parser.add_argument("--metasalmonpy", default=None, help="metasalmonpy checkout")
    args = parser.parse_args(argv)
    root = Path(args.root) if args.root else Path(__file__).resolve().parent.parent
    mirror_root = Path(args.metasalmonpy) if args.metasalmonpy else default_mirror(root)

    try:
        hub = read_manifest(root / HUB_MANIFEST, "metasalmon")
        mirror = read_manifest(mirror_root / MIRROR_MANIFEST, "metasalmonpy")
        roadmap = root / RELEASE_INDEX_FILE
        if not roadmap.is_file():
            raise CannotRun(f"{RELEASE_INDEX_FILE} is missing, so there is no release table")
        newest, heading_current = newest_spec_release(roadmap.read_text(encoding="utf-8"))
        files = blocks_in(root)
    except CannotRun as error:
        print(f"ERROR: {error}", file=out)
        return EXIT_UNREADABLE

    body = render_lines(hub, mirror, newest)
    status = EXIT_OK
    for path, text in files:
        display = path.relative_to(root).as_posix()
        new_text = substitute(text, body)
        if new_text == text:
            continue
        if args.command == "render":
            path.write_text(new_text, encoding="utf-8")
            print(f"rendered {display}: {BLOCK_NAME}", file=out)
        else:
            print(
                f"DRIFT: {display} block `hub:generated:{BLOCK_NAME}` no longer matches the "
                f"two SDP bundle manifests and the spec release table.\n"
                f"       Fix it with: {RENDER_COMMAND}\n"
                f"       Do not edit the block by hand; {HUB_MANIFEST} here, "
                f"{MIRROR_MANIFEST} in metasalmonpy and the release table are the sources.",
                file=out,
            )
            status = EXIT_DRIFT

    if heading_current is not None and heading_current != newest:
        print(
            f"DRIFT: the `smn-data-pkg (SDP spec)` heading in {RELEASE_INDEX_FILE} calls "
            f"`{heading_current}` current, and the newest row of its table is `{newest}`. "
            "Edit the heading; it is outside the block.",
            file=out,
        )
        status = EXIT_DRIFT

    if status == EXIT_OK:
        print(
            f"OK: the {BLOCK_NAME} block matches metasalmon's manifest ({hub['tag']}), "
            f"metasalmonpy's at {mirror_root} ({mirror['tag']}), and the newest spec "
            f"release in the table ({newest}).",
            file=out,
        )
    return status


if __name__ == "__main__":
    raise SystemExit(main())
