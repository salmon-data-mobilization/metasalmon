# Write a Salmon Data Package from preassembled metadata

Advanced/manual writer for cases where you already have the canonical
Salmon Data Package (SDP) metadata tables assembled. It writes the SDP
CSV metadata files under `metadata/` (`dataset.csv`, `tables.csv`,
`column_dictionary.csv`, and optional `codes.csv`) plus the data
resource files themselves under `data/`. For interoperability with
Frictionless-style tooling, the function also emits a derived
`datapackage.json` descriptor at the package root.

## Usage

``` r
write_salmon_datapackage(
  resources,
  dataset_meta,
  table_meta,
  dict,
  codes = NULL,
  path,
  format = "csv",
  overwrite = FALSE,
  write_datapackage = TRUE,
  prune = FALSE
)
```

## Arguments

- resources:

  Named list of data frames/tibbles (one per resource). The name of each
  is its `table_id`. Each column must hold one value in each row: the
  function stops for a list column, and for others that a CSV file
  cannot hold. A time (POSIXct) is written with whole seconds, and the
  function warns where that cuts a fraction of a second. The data files
  of a package are UTF-8: the function stops, and changes no file, where
  a column of text, a factor or a column name has text that is not valid
  UTF-8, and it names the table, the column and the row. Text that R
  marks as latin1 is valid, and is written as UTF-8.

- dataset_meta:

  Tibble with dataset-level metadata (one row)

- table_meta:

  Tibble with table-level metadata (one row per table). The function
  stops where a table in `resources` has more than one row here.

- dict:

  Dictionary tibble with column definitions

- codes:

  Optional tibble with code lists. A dictionary with a `categorical`
  column needs one:
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  refuses a package that has such a column and no `metadata/codes.csv`.

- path:

  Character; directory path where package will be written

- format:

  Character; resource format: `"csv"` (default, only format supported)

- overwrite:

  Logical; if `FALSE` (default), errors when `path` is a directory that
  already holds something. An existing but *completely empty* directory
  is written into without `overwrite` — there is nothing there to
  destroy — while a dot-file, a stale `.sdp-package` ownership sentinel,
  or an empty `data/` subdirectory all count as content and still
  require it. If `TRUE`, the package is updated in place — see `prune`.
  Replacement is only allowed for a directory recognised as a package:
  one holding the shared `.sdp-package` ownership sentinel, or its SDP
  metadata. An older `.metasalmon-package` sentinel on its own is not
  recognised.

- write_datapackage:

  Logical; if `TRUE` (default), write a root `datapackage.json`
  descriptor declaring the SDP Frictionless profile after package
  validation passes. Use `FALSE` for draft authoring output.

- prune:

  Logical; if `FALSE` (default), only files this writer owns are
  replaced or removed: the `metadata/` SDP CSVs, the `data/` resources
  declared in `tables.csv`, `datapackage.json`, and the ownership
  sentinel. The file of a table that a previous write declared and this
  one does not is removed. A table that `table_meta` lists and
  `resources` has no data for keeps its own file, and the writer stops
  where its `file_name` is another one. Everything else is preserved —
  reviewed SSSOM mappings and measurement decompositions under
  `metadata/semantic/`, EML and EDH XML, `eml-mapping.yml`, review
  notes, and `publication/` artifacts. The new `datapackage.json` still
  declares the observation structures under `metadata/structure/`, and
  keeps the top-level keys you added to the old one (such as `sources`),
  unless `dataset_meta` has a value in a column of that name. Keys added
  to the descriptor of another dataset are left out with a warning. So
  is a `resources` entry you added that is not a table, because the SDP
  profile accepts only tables there. If `TRUE`, every entry in the
  directory that this call does not write is deleted, after the new
  package is in place. Requires `overwrite = TRUE`. The section on data
  files that were not read has the exceptions to both.

## Value

Invisibly returns the path to the created package

## Details

The SDP CSV files remain the canonical package metadata.
`datapackage.json` is a convenience export, not the source of truth.

The write is transactional: every output is fully rendered before
anything on disk is deleted or replaced, and a failure while installing
the rendered files restores the previous package. An error partway
through therefore leaves an existing package intact rather than
destroyed. That includes `prune = TRUE`, which deletes the old files
only when the new package is in place. If R itself is killed while it
swaps the two, the old files are in the folder `old`, inside a folder of
the package whose name starts with `.sdp-prune-`.

macOS and Windows take `data/Sub` and `data/sub` for one folder. There a
folder under `data/` keeps the name that it has on disk, and
`tables.csv` gets that name, with a message, so that the package can
also be read on Linux. With `prune = TRUE` no old folder stays, so the
first table in `resources` with the folder gives its name.

## Data files that were not read

A rewrite does not know the rows of a data file that
[`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
did not give you. That is a file:

- that `tables.csv` lists in a row with no `table_id`, or that a
  resource with no `name` lists, where the package is read from
  `datapackage.json`;

- whose `file_name` the reader does not find, such as `data\b.csv` on
  Linux and macOS;

- whose rows a later row with the same `table_id` replaced;

- that the reader stops for, or that a `tables.csv` lists for which the
  reader stops. It stops for a CSV file with text that is not UTF-8,
  with a double quote that does not close, with a value in double quotes
  that has a quote that is not written twice, with a NUL byte, with a
  row that has a value after the last column of the header, or with
  packed content that is cut short, damaged or followed by other bytes.
  It also stops for a `tables.csv` with rows and no `file_name` column;

- that `tables.csv` lists and `datapackage.json` does not, where the
  package is read from `datapackage.json`.

The package is read from `datapackage.json` where `dataset.csv`,
`tables.csv` or `column_dictionary.csv` is missing.

With `prune = FALSE`, such a file stays on disk, and a message names it
where the new `tables.csv` does not list it. Each file is tested by
itself: where the reader stops for one data file, the other files of the
package do not count as files that were not read.

With `prune = FALSE`, the function also stops, and changes no file,
where it would write a table over such a file at a path that you did not
give. The writer chooses the path for a `file_name` that is blank or
outside `data/`, and for one whose text is not the path of the file on
this system, such as `data\b.csv` on Linux and macOS. To replace the
file, take its row out of `table_meta` and give its path as the
`file_name`. For
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
the name of a table gives the path `data/<name>.csv`, so a table with
the name of such a file replaces it.

With `prune = TRUE`, the function stops, and changes no file, for a file
whose row or resource has no id, and for the files of a `tables.csv` for
which the reader stops. The rows of such a `tables.csv` are not known,
so those files are each file of the package whose name is in its text.
It does not stop for a file that this call writes at a path that you
gave. It deletes the others, as each file that this call does not write,
and it writes a table over them also at a path that you did not give.

## Examples

``` r
# Create a simple package
resources <- list(main_table = mtcars)
dataset_meta <- tibble::tibble(
  dataset_id = "test-1",
  title = "Test Dataset",
  description = "A test dataset"
)
table_meta <- tibble::tibble(
  dataset_id = "test-1",
  table_id = "main_table",
  file_name = "data/main_table.csv",
  table_label = "Main Table"
)
dict <- infer_dictionary(mtcars, dataset_id = "test-1", table_id = "main_table")
write_salmon_datapackage(
  resources, dataset_meta, table_meta, dict,
  path = tempfile("sdp-example-")
)
#> ✔ Dictionary validation passed
#> ✔ Created Salmon Data Package at /tmp/RtmpABcONv/sdp-example-3099e6708de792
```
