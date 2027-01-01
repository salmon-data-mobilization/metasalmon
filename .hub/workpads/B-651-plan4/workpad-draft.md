# Workpad: B-651 (lead), B-663 and B-672

One reader for each CSV file of a package. It reads a damaged file right, or it stops and names the file and the row. Orchestrated session `a-7be84524845615c8`, 2026-12-31. Plan by Claude Opus 5.6, R code by Fable 5.2. The queue items are in `queue/items/`, and their `retires_when` is authoritative.

One batch, because the three faults are in the same reads. readr keeps its problems for itself, splits a file between threads, and ends R for some files. Each read had its own way round one of these. `R/csv-read.R` has one function, `.ms_read_csv()`, and the other reads call it.

## Acceptance matrix

| Item | Condition | Where it is shown |
|---|---|---|
| B-651 | Empty cells with no column are left out, and the last value is as the file has it; one with a value stops the read and names the file and the row; the same with and without a line end on the last line; in a data file and in a metadata CSV | The first two tests of `test-damaged-csv.R` |
| B-663 | A quote that does not close and a NUL byte stop the read and name the file and the row; no file ends R; the short-rows warning names the file and the rows; the last row is read for a packed file, a file of 131,071 bytes, a line break or white space at a quoted header name, and old Mac line ends with one line feed | The tests of `test-damaged-csv.R` on quotes, NUL bytes, short rows, the last row and old Mac line ends |
| B-672 | A carriage return in a cell with no quotes moves no row in a large file | "a carriage return in a value with no quotes does not move a row" in `test-damaged-csv.R` |
| all | `NEWS.md` has an entry | Under the development heading |

## Decided here

- **One thread.** With more than one thread, readr gives wrong rows for a carriage return in a cell with no quotes, and says nothing. A file of 60 MB takes 2.9 s with one thread, and took 2.4 s.
- **An extra cell with a value stops the read**, as in metasalmonpy since B-650. To guess which of the cells is surplus would change data.
- **The EML export is as strict as before.** Its audit compares the exact cells, so it stops for a surplus cell that is empty too.
- **The writers.** With `prune = FALSE`, a rewrite keeps a data file that the reader stops for. With `prune = TRUE` it stops, and changes nothing, for the files of a `tables.csv` that the reader stops for.
- **The tables that the reader returns are plain tibbles.** They had the class `spec_tbl_df` of readr and the attributes `spec` and `problems`, which described the read and not the data. No function or test of the package reads them, and no contract names them.

## Tests that went, and where their result is tested now

Six helper functions are gone: `.ms_csv_input()`, `.ms_one_column_rows()`, `.ms_one_line_per_row()`, `.ms_plain_file_bytes()`, `.ms_file_is_utf8()` and `.ms_previous_not_utf8()`. Four tests of `test-package-row-safety.R` looked inside them:

| Test that went | Its result now |
|---|---|
| a byte order mark makes no other copy of the file (B-649) | The result is a case of "every file that the old input rule knew is read to its last row". That no copy is made was about speed |
| a file with one column and no empty line is read once (B-540) | About speed. The rows are in the one-column tests that stay |
| readr counts the rows of the bytes of a file, and never of its path (B-649) | "every file that the old input rule knew is read to its last row", and "a full disk stops the reader, and no row is lost without a word" |
| readr reads the file as it is where a line end gives no more rows (B-649) | "every file that the old input rule knew is read to its last row" |

## Reviews

Fable 5.2 agents that did not write the code reviewed each round at `xhigh`, two in each round: one for what the reader gives, and one for the callers, the messages and the tests.

1. ROUND1
2. ROUND2
3. ROUND3

## Left as found

LEFT

## Commands and results

CHECKS

## Needs Brett

NEEDS

## Guards

Workarounds for vroom 1.7.1, each with what retires it in its comment: one thread, the read of a copy for the files that the path reader gets wrong, and the count of the cells of a long row.
