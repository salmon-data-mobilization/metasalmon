# Read a Salmon Data Package

Loads a Salmon Data Package from disk. When canonical SDP CSV metadata
files are present, those are treated as the source of truth. If they are
missing, the function falls back to reconstructing metadata from
`datapackage.json` for backwards compatibility with older `metasalmon`
outputs.

## Usage

``` r
read_salmon_datapackage(path)
```

## Arguments

- path:

  Character; path to directory containing Salmon Data Package files

## Value

A list with components:

- `dataset`: Dataset metadata tibble

- `tables`: Table metadata tibble

- `dictionary`: Dictionary tibble

- `codes`: Codes tibble (if available)

- `resources`: Named list of data tibbles

## Details

The metadata CSV files and the data files must be UTF-8. The function
stops on text that is not, and names the file, the column and the row.
Save the file as UTF-8: in Excel, that is the file type "CSV UTF-8
(Comma delimited)".

A data file is read from the path that its `file_name` gives. Where no
file is there and the `file_name` does not start with `data/`, has no
`..` part and is not an absolute path, the file of that name in `data/`
is read, where
[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
puts it: the `file_name` `sites.csv` is read from `data/sites.csv`.
Where both files are there, the one that `file_name` names is read.
[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
still refuses a package whose `file_name` does not give the path of the
file. A read and a write of the package repair it.

`resources` has one table for each `table_id`. The function warns where
`tables.csv` has more than one row with one `table_id`: the table then
holds the rows of the last of their files, and not those of the others.
It also warns where a row has a `file_name` and no `table_id`: that file
is not read.
[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
refuses both. The function stops where `tables.csv` has rows and no
`table_id` column, or no `file_name` column.

In a CSV file with one column, each line below the header is a row, and
an empty line is a row with a missing value. That is also true for an
empty line at the end of the file.

The last line of a data file or of a metadata CSV file is a row, also
where the line has no line end and fewer cells than the header. That is
also true for a packed file such as `.csv.gz` and for a file with old
Mac line ends (a carriage return alone). The cells that a row does not
have are missing values, and one warning for each file names the file
and the rows with too few cells.

A value is in double quotes where a quote is its first character, also
after spaces or tabs. In such a value, two quotes are one quote of the
value, and a single quote ends the value: only spaces and tabs can come
after it, before the comma or the end of the line. A quote in a value
with no quotes around it is text, such as the inch mark of `5" pipe`. A
carriage return alone is the end of a line only in a file whose first
line ends with one, and else it is text of its value.

The function stops, and names the file and the row or the line, for a
CSV file with a double quote that does not close, with a value in double
quotes that has a quote that is not written twice or has text after the
quote that ends it, with a NUL byte, which a file in UTF-16 has, and
with a row that has a value after the last column of the header. Cells
after the last column that are all empty, such as after a comma at the
end of each row, are left out, and one warning for each file names the
file and the rows with such cells: where a value of such a row has a
comma and no quotes, the values after it are in the wrong columns. The
function also stops, and names the file, for a packed file such as
`.csv.gz` with content that is cut short, as after a download that did
not end, that is damaged, or that has other bytes after its end.

## Examples

``` r
# Read the bundled example package without a network call.
example_path <- system.file("extdata", package = "metasalmon")
pkg <- read_salmon_datapackage(example_path)
#> ✔ Loaded Salmon Data Package from /tmp/RtmpABcONv/temp_libpath3099e664680974/metasalmon/extdata
names(pkg$resources)
#> [1] "nuseds_fraser_coho"
```
