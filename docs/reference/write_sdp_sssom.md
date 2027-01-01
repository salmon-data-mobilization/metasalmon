# Write reviewed SSSOM mapping sets into a Salmon Data Package

Writes explicitly supplied SSSOM 1.1 mapping sets under
`metadata/semantic/` and records their paths, hashes, row counts, source
versions, licenses, and writer provenance in
`metadata/semantic/mapping-sets.json`. Bytes and manifest ordering are
deterministic, and each mapping set is written in the canonical
SSSOM/TSV format, except that slots are not condensed. An optional
mapping column that no row fills is left out, so the same mappings have
the same bytes and hash whether or not the input carried the column.
This function does not turn semantic suggestions or variable
decompositions into mappings; `mapping_sets = NULL` is therefore a
no-op.

## Usage

``` r
write_sdp_sssom(path, mapping_sets = NULL, overwrite = FALSE)
```

## Arguments

- path:

  Existing Salmon Data Package directory.

- mapping_sets:

  `NULL`, one or more paths to reviewed `.sssom.tsv` files, or parsed
  objects returned by
  [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md).
  In a parsed object that you change or build in memory, a `metadata`
  field that SSSOM gives several values, such as `creator_label`, may
  hold a vector or a list, and each other field except `curie_map` holds
  one value. A missing value (`NA`) is left out, as is a prefix of
  `curie_map` that has no expansion. A field that has no other value
  stops the call, as does a second value in a field that takes one. A
  number, a date or a factor is written as its text. The new files are
  read back from a temporary copy before a file of the package is
  changed.

- overwrite:

  Logical; replace files managed by this writer when `TRUE`.

## Value

The manifest path, invisibly, or `NULL` when `mapping_sets` is `NULL`.

## Examples

``` r
# Supply a reviewed SSSOM file. This temporary set illustrates the format.
mapping_file <- tempfile(fileext = ".sssom.tsv")
writeLines(c(
  '#sssom_version: "1.1"',
  "#curie_map:",
  "#  exa: https://example.org/ontology-a/",
  "#  exb: https://example.org/ontology-b/",
  "#mapping_set_id: https://example.org/mappings/demo",
  "#mapping_set_version: 1",
  "#license: https://creativecommons.org/licenses/by/4.0/",
  "#subject_source: https://example.org/ontology-a/",
  "#subject_source_version: 1",
  "#object_source: https://example.org/ontology-b/",
  "#object_source_version: 1",
  paste("subject_id", "subject_label", "predicate_id", "object_id",
        "object_label", "mapping_justification", sep = "\t"),
  paste("exa:spawner-count", "Spawner count", "skos:exactMatch",
        "exb:spawner-count", "Spawner count",
        "semapv:ManualMappingCuration", sep = "\t")
), mapping_file, useBytes = TRUE)
sdp_path <- tempfile("sdp-")
dir.create(sdp_path)
write_sdp_sssom(sdp_path, mapping_file)
validate_sdp_sssom(sdp_path)
unlink(c(mapping_file, sdp_path), recursive = TRUE)
```
