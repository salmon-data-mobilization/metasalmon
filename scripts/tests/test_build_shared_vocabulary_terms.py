#!/usr/bin/env python3
"""Tests for `scripts/build-shared-vocabulary-terms.py`.

The script builds `inst/extdata/shared-vocabulary-terms.csv` and its manifest
from pinned ontology files, with rdflib. Hub CI installs only pytest, so the
tests in `TestPins` use no rdflib and no network: they check that the script
refuses bytes that differ from a pin, and that the committed manifest names
exactly the sources and the SHA-256 values that the script pins. The R test
`tests/testthat/test-shared-vocabulary-terms.R` checks the terms file against
the manifest, so the three cannot drift apart without a red test.

`TestTerms` reads a small graph and is skipped where rdflib is not installed.
Run it with:

    uv run --with rdflib==7.1.4 --with pytest pytest scripts/tests/test_build_shared_vocabulary_terms.py

Neither class rebuilds the list. `--check` does that, and it needs the sources.

Retires when: `scripts/build-shared-vocabulary-terms.py` is deleted.
"""

from __future__ import annotations

import hashlib
import importlib.util
import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "build-shared-vocabulary-terms.py"
EXTDATA = ROOT / "inst" / "extdata"

_spec = importlib.util.spec_from_file_location("build_shared_vocabulary_terms", SCRIPT)
build = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(build)

try:
    import rdflib  # noqa: F401
except ImportError:
    rdflib = None


class TestPins(unittest.TestCase):
    def test_bytes_that_differ_from_the_pin_are_refused(self):
        data = b"the pinned bytes"
        pin = hashlib.sha256(data).hexdigest()
        source = ("current", "0" * 40, "docs/x.ttl", pin)
        self.assertEqual(build.read_pinned("o/r", source, None, lambda *_: data), data)
        with self.assertRaises(build.BuildError) as refused:
            build.read_pinned("o/r", source, None, lambda *_: data + b"\n")
        # The message gives both values, so that a maintainer can compare them.
        self.assertIn(pin, str(refused.exception))
        self.assertIn(hashlib.sha256(data + b"\n").hexdigest(), str(refused.exception))

    def test_a_role_the_script_does_not_know_is_refused(self):
        source = ("latest", "0" * 40, "docs/x.ttl", hashlib.sha256(b"").hexdigest())
        with self.assertRaises(build.BuildError):
            build.read_pinned("o/r", source, None, lambda *_: b"")

    def test_the_committed_manifest_names_the_pins_of_the_script(self):
        manifest = json.loads((EXTDATA / build.MANIFEST_FILE).read_text(encoding="utf-8"))
        self.assertEqual(manifest["terms_file"], build.TERMS_FILE)
        self.assertEqual(list(manifest["vocabularies"]), list(build.VOCABULARIES))
        for name, pinned in build.VOCABULARIES.items():
            shipped = manifest["vocabularies"][name]
            self.assertEqual(shipped["version"], pinned["version"])
            self.assertEqual(shipped["namespace"], pinned["namespace"])
            self.assertEqual(
                [(s["role"], s["commit"], s["path"], s["sha256"]) for s in shipped["sources"]],
                pinned["sources"],
            )

    def test_every_pin_is_a_full_commit_and_a_full_digest(self):
        for pinned in build.VOCABULARIES.values():
            self.assertEqual(pinned["sources"][0][0], "current")
            for role, commit, _path, digest in pinned["sources"]:
                self.assertIn(role, build.ROLES)
                self.assertRegex(commit, r"^[0-9a-f]{40}$")
                self.assertRegex(digest, r"^[0-9a-f]{64}$")


@unittest.skipIf(rdflib is None, "rdflib is not installed; see the module docstring")
class TestTerms(unittest.TestCase):
    NAMESPACE = "https://w3id.org/smn/"
    TURTLE = b"""
        @prefix owl: <http://www.w3.org/2002/07/owl#> .
        @prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .
        @prefix skos: <http://www.w3.org/2004/02/skos/core#> .
        @prefix sh: <http://www.w3.org/ns/shacl#> .
        @prefix smn: <https://w3id.org/smn/> .
        <https://w3id.org/smn> a owl:Ontology ; owl:versionIRI <https://w3id.org/smn/0.0.5> .
        <https://w3id.org/smn/research> a owl:Ontology .
        <https://w3id.org/smn/0.0.5> a owl:Thing .
        smn:Stock a owl:Class, skos:Concept ;
            rdfs:label "stock label"@en ; skos:prefLabel "Stock"@en, "Bestand"@de .
        smn:Old a skos:Concept ; rdfs:label "Old\\n  thing" ; owl:deprecated true .
        smn:StockShape a sh:NodeShape .
        <https://w3id.org/smn/profile/x/Y> a owl:Class ; rdfs:label "Y"@en .
        <https://example.org/Z> a owl:Class ; rdfs:label "Z"@en .
    """

    def test_terms_are_one_name_below_the_namespace(self):
        terms, ontologies = build.terms_of(self.TURTLE, self.NAMESPACE, "x.ttl")
        self.assertEqual(
            terms,
            {
                # A class that is also a concept is a class; the English
                # preferred label wins; white space is one space.
                "https://w3id.org/smn/Stock": ("Stock", "class", False),
                "https://w3id.org/smn/Old": ("Old thing", "concept", True),
            },
        )
        self.assertEqual(ontologies, {"https://w3id.org/smn", "https://w3id.org/smn/research"})

    def test_a_term_with_no_label_or_no_kind_stops_the_build(self):
        head = b"@prefix owl: <http://www.w3.org/2002/07/owl#> . @prefix smn: <https://w3id.org/smn/> . "
        for body in (b"smn:Bare a owl:Class .", b"smn:Odd a owl:NamedIndividual ."):
            with self.assertRaises(build.BuildError):
                build.terms_of(head + body, self.NAMESPACE, "x.ttl")


if __name__ == "__main__":
    unittest.main()
