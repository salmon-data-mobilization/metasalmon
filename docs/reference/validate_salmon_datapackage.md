# Validate a Salmon Data Package end to end

Reads a package from disk and checks, in order: that `dataset.csv`,
`tables.csv`, `column_dictionary.csv` and `codes.csv` stay aligned with
each other and with the data files, and that no schema-required key
field is blank; that a declared primary key identifies each row and that
a column the dictionary declares `required` has no missing values; that
coded values appear in `codes.csv` when present; that the optional
observation-structure, SSSOM mapping-set and measurement-decomposition
artifacts validate when present; and then runs
[`validate_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_dictionary.md)
plus
[`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md).
It checks every rule the Salmon Data Package specification declares in
`sdp.rules.yaml`, and an error from one names the rule's id, in its
message or in its `sdp_rule_ids` field. Under `require_iris = TRUE` it
additionally refuses `REVIEW:` markers, unresolved `MISSING ...:`
placeholders, blank schema-required metadata fields, blank table
`observation_unit_iri` values (a column a metadata file does not have
counts as blank in every row) and an `smn` or `gcdfo` IRI that names no
term; in the default mode those are reported as warnings. This is the
pre-flight check before sharing a package-first submission.

## Usage

``` r
validate_salmon_datapackage(path, require_iris = FALSE)
```

## Arguments

- path:

  Character; directory containing the Salmon Data Package.

- require_iris:

  Logical; if `TRUE`, require non-empty semantic IRIs for measurement
  fields (`term_iri`, `property_iri`, `entity_iri`, and `unit_iri`), and
  refuse a package that is not ready to publish.

## Value

Invisibly returns a list with components:

- `package`: loaded package list from
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md).

- `semantic_validation`: result from
  [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md).

- `issues`: package-structure issue tibble (empty when validation
  passes).

## Rules that read a published vocabulary

A table's `method_iri`, and the `term_iri` of each code in a
`sosa:usedProcedure` column, must reach a resource typed
`sosa:Procedure` by zero or more `skos:broader` steps in the published
`smn` or `gcdfo` vocabulary. A `protocol_iri` in either vocabulary must
do the same, and a `statistical_modifier_iri` in either must reach an
`iop:StatisticalModifier`. Validation reads those vocabularies from
w3id.org, once per session and only when a package names such a term. If
one cannot be read, the next validation tries again; an address that
does not answer is given ten seconds.

An IRI its vocabulary does not declare, and one that reaches nothing of
the right type, are errors. An IRI that could not be checked, because
its vocabulary could not be read or is neither of the two, is a warning,
and an error under `require_iris = TRUE`. The exception is a
`protocol_iri` or a `statistical_modifier_iri` outside the two: it is
reported as not checked and accepted in both modes.

A `method_iri` value in `column_dictionary.csv`, where sdp-0.2.0
recorded a method, is an error: nothing reads it there.
[`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
moves it.

## Terms that smn and gcdfo do not have

`https://w3id.org/smn/<name>` and `https://w3id.org/gcdfo/salmon#<name>`
answer for any name, so an address that answers does not show that a
term exists. Validation therefore compares every selected semantic IRI
of the package with a list of the terms of the two vocabularies that
metasalmon ships, and makes no request to do it. The IRIs are the ones
[`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
requests: the `*_iri` fields of the metadata CSVs, the accepted rows of
the reviewed-selections ledger and the IRIs of the reviewed SSSOM
mapping sets. A short name (CURIE) in a mapping set, such as
`smn:Stock`, is compared too, although
[`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
does not request it. Validation reads it as the address that the
`curie_map` of its set, or a built-in prefix of SSSOM, gives it, and the
message shows both.

An `smn` or `gcdfo` IRI that names no term in the list is a warning, and
an error under `require_iris = TRUE`. The message names the cell, the
IRI and the version of the vocabulary that the list was built from.
Another spelling of a real term is treated the same, such as `http://`
for `https://`, another letter case, `gcdfo#ConservationUnit` for
`gcdfo/salmon#ConservationUnit` or the CURIE `smn:Stock` in a metadata
CSV, and its message gives the exact IRI to write. A term that its
vocabulary has deprecated or removed is a warning in both modes, because
it was a term when the package was written.

Where the `curie_map` of a mapping set gives a prefix another spelling
of the address of a vocabulary's terms, such as `http://w3id.org/smn/`,
or that address without its last character, such as
`https://w3id.org/smn`, validation reports the prefix once, with the
address to write, and not each short name. That is a warning, and an
error under `require_iris = TRUE`. A `predicate_id` in the SKOS
namespace that is not a property of SKOS, such as
`skos:totallySameMatch`, is a warning in both modes.

The fields of the section above are the exception: a table's
`method_iri`, the `term_iri` of a code in a `sosa:usedProcedure` column,
and a `protocol_iri` or a `statistical_modifier_iri` in either
vocabulary. The published vocabulary decides those when it can be read,
and an IRI that it does not declare is an error in both modes, whether
the term is invented or retired. That message ends with what the list
says: the version of the list, that the term is retired, or the exact
IRI to write.

Not compared: the address of an ontology itself, of a version of it
(three numbers, such as `https://w3id.org/smn/0.0.5`) or of a path below
its namespace (such as
`https://w3id.org/smn/modules/01-entity-systematics`), and a row of an
SSSOM mapping set with the `predicate_modifier` `Not`. The
reviewed-selections ledger and `metadata/semantic_vocabulary.csv` are
not compared when they cannot be read, and a warning says so.

The list is a snapshot, and
`system.file("extdata", "shared-vocabulary-terms.json", package = "metasalmon")`
names the version of each vocabulary, the files it was built from and
their SHA-256 values. A term that a vocabulary gains later is refused
until metasalmon ships a new list.
[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
reads both vocabularies as they are published on the day, so it can
offer such a term before the list has it.

## Editing the metadata CSVs by hand

`datapackage.json` repeats part of the CSV metadata. When the two
disagree, validation warns, and `require_iris = TRUE` refuses the
package. The CSVs are canonical: read the package with
[`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
and write it back to the same path with
[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
and `overwrite = TRUE`. That keeps the declared observation structures
and every file the writer does not own.

A field entry of `datapackage.json` can also have a key that the
specification does not permit there, such as `note`. Validation reports
it in the same way. The rewrite leaves out such a key, and also a
`unit_label` or a `column_role` that you added to the entry: the
dictionary has both.

## Examples

``` r
# \donttest{
# `path` is explicit: without it `create_sdp()` writes `<dataset_id>-sdp/`
# into the working directory, which an example must never do.
pkg_path <- create_sdp(
  mtcars,
  path = file.path(tempdir(), "demo-1-sdp"),
  dataset_id = "demo-1",
  table_id = "counts",
  overwrite = TRUE
)
#> ℹ Seeding semantic suggestions from online vocabularies. This may take a few minutes for wider tables. Code-level semantic suggestions are limited to factor and low-cardinality character columns for this first pass. Use `seed_semantics = FALSE` for the fastest first pass.
#> ℹ Seeding semantic suggestions during infer_salmon_datapackage_artifacts().
#> Warning: Vocabulary lookup was incomplete: "gbif" and "worms" did not answer.
#> ℹ Treat an empty or short result as unknown rather than as an ontology gap.
#> ℹ See `attr(result, "diagnostics")` for per-source detail.
#> Semantic suggestions stored in attr('semantic_suggestions') for downstream
#> review.
#> ✔ Dictionary validation passed
#> ✔ Created Salmon Data Package at /tmp/RtmpABcONv/demo-1-sdp
#> Created review-ready one-shot package with `create_sdp()`.
#> ℹ Prefilled semantic values were written directly into the metadata CSVs only
#>   where target fields were blank. Compatible table observation-unit drafts can
#>   be auto-applied using observation-unit/description first and otherwise table
#>   label/id fallback. Any "REVIEW:" entries already live in the metadata CSVs
#>   and must be confirmed or edited there.
#> ℹ Review the seeded IRIs with `review <- review_semantics(pkg_path)`, then
#>   paste the printed decision calls and finish with
#>   `apply_sdp_semantics(pkg_path, review)`.
#> ℹ Then run `review_metadata(pkg_path)` for the free-text fields and any
#>   required IRI nothing was suggested for; it prints the `set_sdp_dataset()` /
#>   `set_sdp_table()` / `set_sdp_column()` call that fills each one.
#> ℹ Finish with `validate_salmon_datapackage(pkg_path, require_iris = TRUE)`,
#>   rebuilding the EDH XML first if you need it. README-review.txt has the same
#>   checklist.
validate_salmon_datapackage(pkg_path, require_iris = FALSE)
#> ✔ Loaded Salmon Data Package from /tmp/RtmpABcONv/demo-1-sdp
#> Warning: 7 metadata fields still hold a placeholder.
#> ✖ column_dictionary.csv$column_description, dataset.csv$contact_email,
#>   dataset.csv$contact_name, dataset.csv$creator, dataset.csv$description,
#>   tables.csv$description
#> ℹ Replace them before publication; `require_iris = TRUE` reports these as
#>   errors.
#> ✔ Dictionary validation passed
#> ✔ Dictionary validation passed
#> ✔ Salmon Data Package validation passed
# }
```
