# Validate semantics with graceful gap reporting

Ensures structural requirements, adds a `required` column if missing,
runs
[`validate_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_dictionary.md),
and reports measurement rows missing `term_iri`. Also flags
non-canonical Salmon ontology IRIs so source boundaries stay explicit
(`smn` under `https://w3id.org/smn/`, `gcdfo` under
`https://w3id.org/gcdfo/salmon#`), and the `https` form of a QUDT IRI:
QUDT names its terms with `http`, such as
`http://qudt.org/vocab/unit/INDIV`, and the `https` address opens the
same page but is a different IRI. A non-canonical IRI is an issue in the
result, never an error. In non-strict mode (`require_iris = FALSE`),
semantic gaps emit warnings but do not fail the overall call.

## Usage

``` r
validate_semantics(
  dict,
  require_iris = FALSE,
  entity_defaults = NULL,
  vocab_priority = NULL
)
```

## Arguments

- dict:

  Dictionary tibble/data frame, a package directory, or a path to
  `column_dictionary.csv`.

- require_iris:

  Logical; if TRUE, require non-empty semantic fields (`term_iri`,
  `property_iri`, `entity_iri`, `unit_iri`) for measurement rows.

- entity_defaults:

  Deprecated and ignored, and will be removed in metasalmon 0.7.0.
  Previously reserved for future default entity mapping.

- vocab_priority:

  Deprecated and ignored, and will be removed in metasalmon 0.7.0.
  Previously reserved for future vocabulary ordering.

## Value

A list with elements:

- `dict`: normalized dictionary with `required` column.

- `issues`: tibble of structural issues (empty if none).

- `missing_terms`: tibble of measurement rows missing `term_iri`. Its
  `suggested_parent_iri` column is blank in each row, because the
  curator of the ontology decides the parent of a new term.

## Examples

``` r
dictionary <- system.file(
  "extdata", "column_dictionary.csv", package = "metasalmon"
)
result <- validate_semantics(dictionary, require_iris = FALSE)
#> ✔ Dictionary validation passed
nrow(result$missing_terms)
#> [1] 0
```
