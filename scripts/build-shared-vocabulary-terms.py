#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["rdflib==7.1.4"]
# ///
"""Build the list of smn and gcdfo terms that validation reads without a network.

WHY THIS EXISTS
---------------
`https://w3id.org/smn/<anything>` and `https://w3id.org/gcdfo/salmon#<anything>`
answer HTTP 200, because each site serves the whole ontology for any name. So a
request cannot tell a term from an invented one (hub items B-461 and B-462,
measured 2026-12-23). `validate_salmon_datapackage()` asks a list instead, and
this script writes that list:

    inst/extdata/shared-vocabulary-terms.csv   iri, label, kind, retired
    inst/extdata/shared-vocabulary-terms.json  versions, sources, SHA-256 values

`R/shared-vocabulary-terms.R` reads both. B-462 is the metasalmonpy half, and it
takes the same two files byte for byte, so neither file is ever edited by hand.

Run it from the repository root, with uv (the header above pins rdflib):

    uv run scripts/build-shared-vocabulary-terms.py            # write both files
    uv run scripts/build-shared-vocabulary-terms.py --check    # compare, write nothing
    uv run scripts/build-shared-vocabulary-terms.py --latest   # is the list out of date?

Each source is read from GitHub at its pinned commit. `--latest` does not use the
pins: it reads the served file and the modules on the main branch of each
repository, and it fails when the list does not have one of their current terms, or
calls a term current that none of those files declares as current. `find_terms()` already
offers a new term, and strict validation refuses it; a term retired there passes
validation with no warning. `.github/workflows/term-list-freshness.yaml` runs
`--latest` each week. `--clone smn=DIR` and `--clone gcdfo=DIR` read from a local
clone instead, with `git show`. With `--latest`, that is the clone's own `main` branch.

WHAT IS IN THE LIST
-------------------
For each vocabulary, in this order, and a term keeps the row of the first
source that declares it:

  current   the file that w3id.org serves. Its terms are current.
  module    a module of the vocabulary's own repository that the served file
            does not import. Its terms are real and current.
  earlier   an earlier published file, newest first. A term that only these
            hold was published and is gone, so it is retired.
  ontology  read only for the IRIs of its ontology documents (see below).

A term that carries `owl:deprecated true` is retired too. A retired term is in
the list so that a package written against an earlier release gets "retired"
and not "no such term".

A term is a subject in the vocabulary's namespace, with one name after it, that
is typed as a class, a property, a concept scheme or a concept. The label is
its English `skos:prefLabel` or `rdfs:label`.

WHAT IS NOT IN THE LIST
-----------------------
  * IRIs below the namespace, such as `https://w3id.org/smn/profile/...` and
    `.../modules/...`: they are not terms of the shared vocabulary and they
    change on their own schedule. The R reader accepts them without a look-up.
  * Ontology documents and version IRIs. An ontology document whose IRI sits
    where a term name would, such as `https://w3id.org/smn/research`, goes in
    the manifest's `ontology_iris`, so that the reader does not take it for an
    invented term.
  * SHACL shapes, example individuals, test fixtures, drafts and proposals.
    None of them is a published term.
  * A subject that a file names and gives no type. There is one in the pinned
    sources: `https://w3id.org/smn/FisheriesReferencePointLower`, in smn 0.0.1
    and 0.0.2 and in one later commit of the main branch, as the subject of a
    single `skos:closeMatch` statement, with no type and no label. smn 0.0.3
    makes that statement about the gcdfo term of the same name, which is where
    the term is. `find_terms()` with `release = c(smn = "0.0.2")` still offers
    the smn IRI; validation refuses it, and its message names the gcdfo term.

WHY gcdfo IS NOT A RELEASE
--------------------------
`https://w3id.org/gcdfo/salmon` serves the main branch of the gcdfo repository
and not its last release. `find_terms()` reads that address, so a list made
from release 0.0.9 alone refuses terms that the package itself offers. The
gcdfo version therefore names both: the last release, and the commit of main
that the list was built from.

TO MOVE THE LIST TO A NEW RELEASE
---------------------------------
Change the commit, the paths and `version` in `VOCABULARIES`, move the file
that was `current` to the head of the `earlier` rows, and run the script. It
stops at each SHA-256 that does not match and prints the value it found; read
the source before you copy that value into the pin. Then run the script with
`--check`, and `tests/testthat/test-shared-vocabulary-terms.R`.

EXIT STATUS
-----------
0 when the files were written, when `--check` found them current, or when
`--latest` found that the list and both main branches have the same current terms.
1 when a source differs from its pin, when a term has no kind or no label, when
`--check` found a difference, when `--latest` found a term that is current in only
one of the two, or when `--latest` could not read a source.

*Retires when* both sites answer 404 for a name that the vocabulary does not
declare, and validation asks them instead.
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import re
import subprocess
import sys
import urllib.request
from pathlib import Path

EXTDATA = Path(__file__).resolve().parents[1] / "inst" / "extdata"
TERMS_FILE = "shared-vocabulary-terms.csv"
MANIFEST_FILE = "shared-vocabulary-terms.json"

SMN = "d2bf2f153212184744a36429e3778121fe561d9e"  # tag 0.0.5
GCDFO = "8dbc76e2ae3888bdc71598aff0697cd0e8895f66"  # main, 2026-12-24

# Each source is (role, commit, path, sha256). The order is the order of
# precedence that the module docstring gives.
#
# Three "earlier" rows are not releases. w3id.org served the main branch of
# both repositories between releases, and these commits hold the terms that it
# served for some weeks in early 2026 and that no release holds: 29 in gcdfo
# (2026-01-21 to 2026-03-13) and 2 in smn (2026-03-15). A package written then
# names real terms that are gone, which is what "retired" means.
VOCABULARIES = {
    "smn": {
        "version": "0.0.5",
        "namespace": "https://w3id.org/smn/",
        "repository": "salmon-data-mobilization/salmon-domain-ontology",
        # The file that `--latest` reads on main. The path of the pinned file
        # has a release number in it. smn's CI refuses a pull request whose
        # docs/smn.ttl is not what its modules give, so this file has the terms
        # of the modules that find_terms() reads.
        "served": "docs/smn.ttl",
        "sources": [
            ("current", SMN, "docs/releases/0.0.5/smn.ttl",
             "8380c7a818ba82672d6ce5dbe16840299912fc557360734e00f3fb5a5194c087"),
            ("module", SMN, "ontology/modules/alignment-research.ttl",
             "3109a0b4363f5acc7334c8a70b953e1b8818970dd725a05b5e272e38dabbd05b"),
            ("ontology", SMN, "ontology/salmon-domain-ontology-research.ttl",
             "bdf8f475948c2d8ce6520d68629bf516ccdcae6aedc41f91d38448b060887f5f"),
            ("ontology", SMN, "ontology/salmon-domain-ontology-rda-case-study.ttl",
             "de6772dff3a4dd2a4b68dfce524fd2abad50d0433793f3bde92fc9f7de84463f"),
            ("earlier", SMN, "docs/releases/0.0.4/smn.ttl",
             "e6e41458b284ad2b73f13c9791615d594dc7a38305c70c67712aa0d2d3c687af"),
            ("earlier", SMN, "docs/releases/0.0.3/smn.ttl",
             "b8dfc3e9049560f7e303880389b7cd6d725d4052ac79a684928c3254ff0f5d03"),
            ("earlier", SMN, "docs/releases/0.0.2/smn.ttl",
             "27cc7ea73a8a7a662d4dff91045db7ed7feb23b4068aa0a7694d7a4a55b3605b"),
            ("earlier", SMN, "docs/releases/0.0.1/smn.ttl",
             "ddbc7bcc65886ca2b3b84ce7f0a34aacbc9656f9a1940c82525325df4fe8c53c"),
            ("earlier", "f07453d8612df7b7fde9c6bcb6ec5a0544f9c480", "docs/smn.ttl",
             "3b9bc08090ae6fa2a5f81878f34892ed64c921d1b681a0007c354cc879ebde4c"),
        ],
    },
    "gcdfo": {
        "version": "0.0.9+main." + GCDFO[:7],
        "namespace": "https://w3id.org/gcdfo/salmon#",
        "repository": "dfo-pacific-science/dfo-salmon-ontology",
        "served": "docs/gcdfo.ttl",
        "sources": [
            ("current", GCDFO, "docs/gcdfo.ttl",
             "ff7e4f7180ebff3784c85faae7587c8d53f9b0ef5e46d45b3964354bf43f74d8"),
            ("module", GCDFO, "ontology/modules/vocabulary-pfma-subareas.ttl",
             "4a7b17c6a42ffb0b915af42af1c64bb5c827029de8e5d0df11fc5de7a3dd7e75"),
            ("ontology", GCDFO, "ontology/shapes/dfo-salmon-shapes.ttl",
             "1bc450001f9ecfa9852c5f2939ed6ece91c134afc083206b741851484ae79477"),
            ("earlier", GCDFO, "docs/releases/0.0.9/gcdfo.ttl",
             "7f7549f218c105423376e4e3d1ddfb52d6e1835e4bc2751fb04e812466b83540"),
            ("earlier", GCDFO, "docs/releases/0.0.8/gcdfo.ttl",
             "f25f4580c7a697727f86b2f2e1cf537803f39368e6f55eae601b91f7348a6a26"),
            ("earlier", "687ec877871539dfe40b8d17c8d0d5ead2ec1d0a", "docs/gcdfo.ttl",
             "1b662255103f9b807a9be7fb2c0208cfee00979cc565259bb23802b349cc2802"),
            ("earlier", GCDFO, "docs/releases/0.0.2/gcdfo.ttl",
             "892ce19349bab7bc0bc35555f5420a13d835790e0ec27b5aa610ca2e82d3942b"),
            # A release folder that gcdfo published under a placeholder number.
            ("earlier", GCDFO, "docs/releases/0.0.999/gcdfo.ttl",
             "fff410f8c4068e19fdca218eaaf097a811381ebc9d04f7942884616f7d104fdd"),
            ("earlier", "5377461e1de4b3ef4b63e197341d94a3eda33978", "docs/gcdfo.ttl",
             "5393dfcfc9a457fd27629d6223b431c8475fe54dbd5ed1c2a62d9e40ccd8d0a2"),
        ],
    },
}

ROLES = ("current", "module", "ontology", "earlier")

# The kinds, in the order that decides the kind of a term with two types: a
# class that is also a SKOS concept is a class.
KINDS = (
    ("http://www.w3.org/2002/07/owl#Class", "class"),
    ("http://www.w3.org/2002/07/owl#ObjectProperty", "object_property"),
    ("http://www.w3.org/2002/07/owl#DatatypeProperty", "datatype_property"),
    ("http://www.w3.org/2002/07/owl#AnnotationProperty", "annotation_property"),
    ("http://www.w3.org/2004/02/skos/core#ConceptScheme", "concept_scheme"),
    ("http://www.w3.org/2004/02/skos/core#Concept", "concept"),
)

# A version IRI sits where a term name would: https://w3id.org/smn/0.0.5 .
VERSION = re.compile(r"v?[0-9]+(\.[0-9]+)*")


class BuildError(Exception):
    """The build cannot give a list that anyone should ship."""


def read_source(repository: str, commit: str, path: str, clone: str | None) -> bytes:
    """The bytes of one file at one commit, from a clone or from GitHub."""
    if clone:
        shown = subprocess.run(
            ["git", "-C", clone, "show", f"{commit}:{path}"],
            capture_output=True,
        )
        if shown.returncode != 0:
            raise BuildError(
                f"{path} at {commit}: `git show` failed in {clone}: "
                f"{shown.stderr.decode(errors='replace').strip()}"
            )
        return shown.stdout
    url = f"https://raw.githubusercontent.com/{repository}/{commit}/{path}"
    with urllib.request.urlopen(url, timeout=60) as response:
        return response.read()


def read_pinned(repository: str, source: tuple, clone: str | None, reader=read_source) -> bytes:
    """One source's bytes, refused when they are not the pinned bytes."""
    role, commit, path, pin = source
    if role not in ROLES:
        raise BuildError(f"{path}: no such role as {role!r}")
    data = reader(repository, commit, path, clone)
    found = hashlib.sha256(data).hexdigest()
    if found != pin:
        raise BuildError(
            f"{repository} {path} at {commit}: SHA-256 is {found}, and the pin is {pin}"
        )
    return data


def label_of(graph, subject) -> str | None:
    """The English label, with a preferred label before a plain one."""
    from rdflib import RDFS
    from rdflib.namespace import SKOS

    found = []
    for rank, predicate in enumerate((SKOS.prefLabel, RDFS.label)):
        for value in graph.objects(subject, predicate):
            language = (getattr(value, "language", None) or "").lower()
            english = language == "en" or language.startswith("en-")
            # English, then no language tag, then any other language.
            found.append((0 if english else 1 if not language else 2, rank, str(value)))
    if not found:
        return None
    # A label with a line break in it would still be one CSV cell. One line of
    # text is easier to read in a message.
    return " ".join(sorted(found)[0][2].split())


def terms_of(data: bytes, namespace: str, path: str) -> tuple[dict, set]:
    """The terms that one file declares, and the ontology documents it names.

    Returns `{iri: (label, kind, deprecated)}` and a set of ontology IRIs.
    """
    from rdflib import OWL, RDF, Graph, URIRef

    graph = Graph().parse(data=data, format="turtle")
    root = namespace.rstrip("/#")
    ontologies = {
        str(subject)
        for subject in graph.subjects(RDF.type, OWL.Ontology)
        if isinstance(subject, URIRef) and str(subject).startswith(root)
    }
    terms = {}
    for subject in sorted(set(graph.subjects(RDF.type, None))):
        iri = str(subject)
        if not isinstance(subject, URIRef) or not iri.startswith(namespace):
            continue
        name = iri[len(namespace):]
        if not name or re.search(r"[/#?]", name):
            continue  # below the namespace: not a term of the shared vocabulary
        if iri in ontologies or VERSION.fullmatch(name):
            continue
        types = {str(a_type) for a_type in graph.objects(subject, RDF.type)}
        kinds = [kind for a_type, kind in KINDS if a_type in types]
        if not kinds:
            if any("shacl#" in a_type for a_type in types):
                continue  # a shape describes data; nothing is annotated with one
            raise BuildError(f"{iri} in {path}: none of its types is a kind of term: {sorted(types)}")
        label = label_of(graph, subject)
        if not label:
            raise BuildError(f"{iri} in {path}: no skos:prefLabel and no rdfs:label")
        if not iri.isascii():
            # The R reader and this script must sort the IRIs the same way.
            raise BuildError(f"{iri} in {path}: an IRI in the list must be ASCII")
        deprecated = any(
            str(value).lower() in ("true", "1") for value in graph.objects(subject, OWL.deprecated)
        )
        terms[iri] = (label, kinds[0], deprecated)
    return terms, ontologies


def build(clones: dict[str, str], reader=read_source) -> dict[str, bytes]:
    """The bytes of both files."""
    rows = {}
    vocabularies = {}
    for name, vocabulary in VOCABULARIES.items():
        namespace = vocabulary["namespace"]
        root = namespace.rstrip("/#")
        own, ontologies, sources = {}, set(), []
        for source in vocabulary["sources"]:
            role, commit, path, pin = source
            data = read_pinned(vocabulary["repository"], source, clones.get(name), reader)
            sources.append({"role": role, "commit": commit, "path": path, "sha256": pin})
            declared, named = terms_of(data, namespace, path)
            ontologies |= named
            if role == "ontology":
                continue
            for iri, (label, kind, deprecated) in declared.items():
                # The first source that declares a term decides its row.
                own.setdefault(iri, (label, kind, deprecated or role == "earlier"))
        if not own:
            raise BuildError(f"{name}: no term was found")
        rows.update(own)
        vocabularies[name] = {
            "version": vocabulary["version"],
            "namespace": namespace,
            "terms": len(own),
            "retired": sum(retired for _, _, retired in own.values()),
            # Only the ones that could be taken for a term: one name after the
            # root, and not a version.
            "ontology_iris": sorted(
                iri for iri in ontologies
                if re.fullmatch(re.escape(root) + r"/[^/#?]+", iri)
                and not VERSION.fullmatch(iri[len(root) + 1:])
            ),
            "repository": f"https://github.com/{vocabulary['repository']}",
            "sources": sources,
        }

    text = io.StringIO()
    writer = csv.writer(text, lineterminator="\n")
    writer.writerow(["iri", "label", "kind", "retired"])
    for iri in sorted(rows):  # by code point, and every IRI is ASCII
        label, kind, retired = rows[iri]
        writer.writerow([iri, label, kind, "TRUE" if retired else "FALSE"])
    terms = text.getvalue().encode("utf-8")
    manifest = {
        "note": (
            "The smn and gcdfo terms that validation knows without a network. "
            "scripts/build-shared-vocabulary-terms.py writes this file and the terms file "
            "from the sources below, each at its commit and with its SHA-256; do not edit "
            "either by hand. R/shared-vocabulary-terms.R refuses a terms file whose SHA-256 "
            "is not terms_sha256."
        ),
        "terms_file": TERMS_FILE,
        "terms_sha256": hashlib.sha256(terms).hexdigest(),
        "vocabularies": vocabularies,
    }
    return {
        TERMS_FILE: terms,
        MANIFEST_FILE: (json.dumps(manifest, indent=2, ensure_ascii=False) + "\n").encode("utf-8"),
    }


def latest_differences(clones: dict[str, str]) -> tuple[list[str], list[str]]:
    """The terms that are current on the main branches only, and in the list only."""
    with (EXTDATA / TERMS_FILE).open(encoding="utf-8", newline="") as file:
        listed = {row["iri"] for row in csv.DictReader(file) if row["retired"] == "FALSE"}
    current = set()
    for name, vocabulary in VOCABULARIES.items():
        modules = [path for role, _, path, _ in vocabulary["sources"] if role == "module"]
        for path in [vocabulary["served"], *modules]:
            try:
                data = read_source(vocabulary["repository"], "main", path, clones.get(name))
                declared, _ = terms_of(data, vocabulary["namespace"], path)
            except (OSError, BuildError) as error:
                raise BuildError(f"{vocabulary['repository']} {path} at main: {error}") from error
            if not declared:
                raise BuildError(f"{vocabulary['repository']} {path} at main: no term was found")
            current |= {iri for iri, (_, _, deprecated) in declared.items() if not deprecated}
    return sorted(current - listed), sorted(listed - current)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n", 1)[0])
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--check", action="store_true",
        help="compare with the committed files and write nothing",
    )
    mode.add_argument(
        "--latest", action="store_true",
        help="fail when the list and the main branches do not have the same current terms, "
        "and write nothing",
    )
    parser.add_argument(
        "--clone", action="append", default=[], metavar="VOCABULARY=DIR",
        help="read a vocabulary from a local clone, with `git show`: the pinned sources, "
        "or the clone's main branch with --latest",
    )
    arguments = parser.parse_args(argv)
    clones = {}
    for clone in arguments.clone:
        name, separator, directory = clone.partition("=")
        if not separator or name not in VOCABULARIES:
            parser.error(f"--clone takes smn=DIR or gcdfo=DIR, and got {clone!r}")
        clones[name] = directory
    try:
        if arguments.latest:
            new, retired = latest_differences(clones)
            if new or retired:
                message = "build-shared-vocabulary-terms: the list is out of date."
                if new:
                    message += (
                        " It lacks these current terms, or calls them retired:\n  "
                        + "\n  ".join(new)
                    )
                if retired:
                    message += (
                        ("\n" if new else " ")
                        + "It calls these terms current, and their ontology has retired or "
                        "removed them:\n  " + "\n  ".join(retired)
                    )
                print(
                    message
                    + "\nBuild it again: do the steps under TO MOVE THE LIST TO A NEW RELEASE, "
                    "at the top of scripts/build-shared-vocabulary-terms.py. Then metasalmonpy "
                    f"must copy both files, {TERMS_FILE} and {MANIFEST_FILE}, from "
                    "inst/extdata/ to its data/.",
                    file=sys.stderr,
                )
                return 1
            print("The list and both main branches have the same current terms.")
            return 0
        files = build(clones)
    except BuildError as error:
        print(f"build-shared-vocabulary-terms: {error}", file=sys.stderr)
        return 1
    if arguments.check:
        stale = [
            name for name, data in files.items()
            if not (EXTDATA / name).is_file() or (EXTDATA / name).read_bytes() != data
        ]
        if stale:
            print(
                "build-shared-vocabulary-terms: a rebuild differs from the committed "
                + " and ".join(stale),
                file=sys.stderr,
            )
            return 1
        print("The committed files are what the pinned sources give.")
        return 0
    for name, data in files.items():
        (EXTDATA / name).write_bytes(data)
        print(f"wrote inst/extdata/{name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
