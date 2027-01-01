# Frequently Asked Questions

## General Questions

### Do I need to understand ontologies to use this package?

**No.** You can create perfectly good data packages without knowing
anything about ontologies, SKOS, OWL, or IRIs. metasalmon handles the
technical details automatically.

If you’re curious about what these terms mean, see the
[Glossary](https://salmon-data-mobilization.github.io/metasalmon/articles/glossary.md).
But you don’t need to understand them to use the package effectively.

### What’s the difference between this and just sharing a CSV?

A CSV file contains only data - numbers and text. Anyone opening it has
to guess what the columns mean, what units are used, and what the codes
represent.

A data package contains:

| Component       | What it provides                                        |
|-----------------|---------------------------------------------------------|
| Your data       | The actual numbers (same as a CSV)                      |
| Data dictionary | What each column means                                  |
| Code lists      | What each code value means (e.g., “CO” = “Coho Salmon”) |
| Metadata        | Who created it, when, license, contact info             |
| Standard links  | (Optional) Links to official scientific definitions     |

**Think of it like shipping a package**: A CSV is like sending a box
with no label. A data package is like sending a box with a detailed
packing list, return address, and handling instructions.

### How long does it take to create a data package?

| Scenario                                      | Time          |
|-----------------------------------------------|---------------|
| Simple dataset, using defaults                | 5-10 minutes  |
| Adding custom descriptions                    | 15-30 minutes |
| Complex dataset with many categorical columns | 30-60 minutes |
| Using AI assistance for descriptions          | 30-60 minutes |

The [5-Minute
Quickstart](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md)
walks you through the fastest path.

### Can I edit the data package after creating it?

Yes. A data package is just a folder with files. You can:

- **Edit the metadata/*.csv and data/*.csv files** directly in Excel or
  R
- **Use
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)**
  for the main one-shot workflow from raw tables
- **Use
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)**
  when you already assembled metadata and want the advanced/manual
  writer
- **Regenerate `datapackage.json`** by rewriting the package after
  metadata changes

The package structure is designed to be human-readable and editable. The
`metadata/*.csv` files are canonical; `datapackage.json` is a derived
export, so avoid treating the JSON as the source of truth.

### Can colleagues open my package without installing metasalmon?

Yes! The data package format is based on [Frictionless
Data](https://frictionlessdata.io/), an international standard. Your
colleagues can:

- **Open the CSVs** in Excel, R, Python, or any spreadsheet software
- **Read the dictionary** to understand what columns mean
- **Use the metadata** to understand the dataset’s context

metasalmon makes it easy to *create* packages, but anyone can *read*
them without special software. When you share one, send the whole folder
(or a zip of the whole folder) so the canonical metadata stays with the
data files.

### Does this work with Python?

The data packages created by metasalmon follow the Frictionless Data
standard, which has excellent Python support:

``` python
from frictionless import Package

# Load a metasalmon-created package
package = Package("path/to/my-data-package/datapackage.json")

# Access the data
for resource in package.resources:
    print(resource.read_rows())
```

See the [Frictionless Python
documentation](https://framework.frictionlessdata.io/) for more details.

------------------------------------------------------------------------

## Technical Questions

### validate_dictionary() shows errors. What do I do?

Here are the most common errors and how to fix them:

| Error | Meaning | Fix |
|----|----|----|
| “Missing required column” | Your dictionary is missing a required column | Check the template: `system.file("extdata", "column_dictionary.csv", package = "metasalmon")` |
| “Invalid value_type” | You used a type that doesn’t exist | Use one of: `string`, `integer`, `number`, `boolean`, `date`, `datetime` |
| “Invalid column_role” | You used a role that doesn’t exist | Use one of: `identifier`, `attribute`, `measurement`, `temporal`, `categorical` |
| “Duplicate column names” | Two rows have the same `column_name` | Remove or rename the duplicate |

**Example fix**:

``` r

# See what the error message says, then fix it:
dict$value_type[dict$column_name == "PROBLEM_COLUMN"] <- "string"
dict$column_role[dict$column_name == "ANOTHER_COLUMN"] <- "attribute"

# Validate again
validate_dictionary(dict)
```

### How do I mark a value as missing?

Leave the cell **empty** — since 0.2.4 the empty field is the canonical
missing-value token in every SDP CSV. Cells containing the two
characters `NA` are read as the literal string `"NA"`, which matters
when a code list legitimately uses `NA` as a code (for example “not
assessed”). If you have a hand-authored package that used `NA` to mean
missing, rewrite those cells as empty fields. Inside R, an
`NA_character_` value is written out as an empty field automatically, so
packages written by metasalmon already follow the contract.

### My data has special characters. Will that cause problems?

metasalmon handles UTF-8 encoded data correctly. If you have special
characters (accents, non-English letters):

1.  Make sure your CSV is saved as UTF-8
2.  Use
    [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html)
    which defaults to UTF-8
3.  If using base R, specify encoding:
    `read.csv("file.csv", encoding = "UTF-8")`

For LLM context, plain-text and CSV files with invalid UTF-8 are retried
as Windows-1252/Latin-1. R Markdown and HTML context files are still
expected to be UTF-8.

### Can I use this with data in formats other than CSV?

metasalmon works with data frames in R. You can read data from any
format into R first:

``` r

# From Excel
library(readxl)
df <- read_excel("your-data.xlsx")

# From a database
library(DBI)
con <- dbConnect(...)
df <- dbReadTable(con, "your_table")

# From Parquet
library(arrow)
df <- read_parquet("your-data.parquet")

# Then use metasalmon as usual
dict <- infer_dictionary(df, dataset_id = "my-data", table_id = "main")
```

### What’s the difference between dataset_id and table_id?

| Field | Scope | Example |
|----|----|----|
| `dataset_id` | The overall dataset (may contain multiple tables) | `"fraser-coho-monitoring-2024"` |
| `table_id` | A specific table within the dataset | `"escapement"`, `"age_composition"`, `"catch"` |

If you have a single table, use the same approach but with descriptive
IDs:

``` r

# Single table dataset
dict <- infer_dictionary(df,
  dataset_id = "fraser-coho-2024",
  table_id = "escapement"
)
```

If you have multiple related tables:

``` r

# Multi-table dataset
dict_escapement <- infer_dictionary(df_escapement,
  dataset_id = "fraser-coho-2024",
  table_id = "escapement"
)

dict_age <- infer_dictionary(df_age,
  dataset_id = "fraser-coho-2024",  # Same dataset_id
  table_id = "age_composition"      # Different table_id
)

dict_catch <- infer_dictionary(df_catch,
  dataset_id = "fraser-coho-2024",
  table_id = "catch"
)
```

### How do I add code lists for categorical columns?

A dictionary with a `categorical` column needs a code list.
[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
refuses a package that has such a column and no `metadata/codes.csv`.
[`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
makes a column `categorical` when it is a factor, or text with only a
few different values, such as `SPECIES = "CO"` for Coho.
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
writes the code list for you. With
[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md),
you pass it as `codes`, as the example below shows.

- In the default
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  workflow, code-level semantic suggestions are seeded automatically
  only for factor and low-cardinality character source columns.
- If you want broader code-level suggestion seeding, use
  `semantic_code_scope = "all"`.

``` r

codes <- tibble::tibble(
  dataset_id = "fraser-coho-2024",
  table_id = "escapement",
  column_name = "SPECIES",
  code_value = c("CO", "CH", "PK", "SO", "CM"),
  code_label = c("Coho Salmon", "Chinook Salmon", "Pink Salmon",
                 "Sockeye Salmon", "Chum Salmon"),
  code_description = NA_character_
)

# Include codes when creating the package
pkg_path <- write_salmon_datapackage(
  resources = list(escapement = df),
  dataset_meta = dataset_meta,
  table_meta = table_meta,
  dict = dict,
  codes = codes,  # Needed when dict has a categorical column
  path = "my-package"
)
```

### Can I include multiple tables in one package?

Yes! Just include multiple data frames in the `resources` list, and give
the code lists of all tables in one `codes` tibble, as in the question
above.
[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
can take that same named list of data frames when you want table-aware
semantic review across a multi-table package.

This example uses the three data frames and the three dictionaries of
the question on `dataset_id` and `table_id` above. The name of each data
frame in `resources` is its `table_id`. Here the escapement table has
one categorical column, `SPECIES`, and the catch table has one, `GEAR`.
Write one row in a code list for each value of each categorical column
of your own dictionaries:

``` r

resources <- list(
  escapement = df_escapement,
  age_composition = df_age,
  catch = df_catch
)

# The dictionaries of all tables
dict_all <- dplyr::bind_rows(
  dict_escapement,
  dict_age,
  dict_catch
)

# The code lists of the categorical columns of all tables
codes_escapement <- tibble::tibble(
  dataset_id = "fraser-coho-2024",
  table_id = "escapement",
  column_name = "SPECIES",
  code_value = c("CO", "CH"),
  code_label = c("Coho Salmon", "Chinook Salmon")
)
codes_catch <- tibble::tibble(
  dataset_id = "fraser-coho-2024",
  table_id = "catch",
  column_name = "GEAR",
  code_value = c("GN", "SN"),
  code_label = c("Gillnet", "Seine")
)
codes_all <- dplyr::bind_rows(
  codes_escapement,
  codes_catch
)

# Dataset metadata: one row for the whole package
dataset_meta <- tibble::tibble(
  dataset_id = "fraser-coho-2024",
  title = "Fraser coho monitoring, 2024",
  description = "Escapement, age composition and catch",
  creator = "Your Name",
  contact_name = "Your Name",
  contact_email = "your.email@example.com",
  license = "CC-BY-4.0"
)

# Create table metadata for each table
table_meta <- tibble::tibble(
  dataset_id = rep("fraser-coho-2024", 3),
  table_id = c("escapement", "age_composition", "catch"),
  file_name = c("data/escapement.csv", "data/age_composition.csv", "data/catch.csv"),
  table_label = c("Escapement Data", "Age Composition", "Catch Data"),
  description = c("Spawner counts", "Age structure", "Harvest numbers")
)

pkg_path <- write_salmon_datapackage(
  resources = resources,
  dataset_meta = dataset_meta,
  table_meta = table_meta,
  dict = dict_all,
  codes = codes_all,
  path = "multi-table-package"
)

validate_salmon_datapackage(pkg_path)
```

------------------------------------------------------------------------

## Workflow Questions

### Why did `llm_context_files` not change my output?

The two most common causes are input type and opt-in state:

- `llm_context_files` must contain local path strings such as
  `"./00_data/data-dictionary.csv"`; do not pass the tibble from
  [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html)
  or the XML object from
  [`xml2::read_html()`](http://xml2.r-lib.org/reference/read_xml.md).
- Context never enables LLM review by itself. Set `llm_assess = TRUE`
  and choose a configured provider. Without that flag, `metasalmon`
  warns and continues with deterministic semantic retrieval, so similar
  output is expected.

When using
[`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
directly, also set `seed_semantics = TRUE`. Use `llm_context_text`
instead when the context is already a character string rather than a
file.

From 0.6.0 the in-package model call is deprecated: `llm_assess = TRUE`
and the `llm_*` arguments warn on use, and 0.7.0 removes them. For new
work, pass the same files as `context_files` to
[`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
and have your own harness judge the shortlists, as [Semantic Review in
R](https://salmon-data-mobilization.github.io/metasalmon/articles/semantic-review.html#have-your-own-harness-judge-the-shortlists)
describes.

### Why did semantic review ignore or omit a vocabulary?

Source selection distinguishes an omitted argument from an explicit
value:

- omit `sources` in
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  or
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md),
  or `semantic_sources` in
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
  to use role-aware defaults;
- supply a vector to make it a strict allowlist for initial and retry
  retrieval. Names are matched whatever their case or surrounding
  whitespace, so `"SMN"` and `" smn "` both mean smn.

For example, `sources = "smn"` deliberately excludes QUDT even for a
unit slot. Use `sources_for_role("unit")` when you want the normal unit
vocabulary set.

For measurement columns, the LLM reviews variable, property, entity,
unit, constraint, and statistical-modifier candidates together. Only
variable, property, entity, and unit acceptances can become `REVIEW:`
prefills. Constraint and statistical-modifier decisions always require
manual application, and deterministic validators can downgrade
unsupported model acceptances to `review`.

A method is not among them: since sdp-0.3.0 a method is never a
dictionary column. See [Migrating to SDP
0.3.0](https://salmon-data-mobilization.github.io/metasalmon/articles/migrating-to-sdp-0-3-0.md)
for where it lives now.

### Should I edit the dictionary before or after validation?

**After** - The validation tells you what needs fixing:

1.  Generate dictionary: `dict <- infer_dictionary(...)`
2.  Validate: `validate_dictionary(dict)` - note any errors/warnings
3.  Fix issues: Edit `dict` to fix problems
4.  Validate again: `validate_dictionary(dict)` - should pass now
5.  Create package: `write_salmon_datapackage(...)`

### How detailed should my descriptions be?

Aim for descriptions that would help a colleague (or your future self)
understand the data without asking questions:

| Too brief | Good | Too detailed |
|----|----|----|
| “Count” | “Estimated count of naturally spawning adult coho salmon” | “This field contains the estimated count of naturally spawning adult coho salmon as determined by visual surveys conducted during peak spawning season (typically October-November) using standard area-under-the-curve methodology…” |

A good rule of thumb: one sentence that answers “What is this and how
was it measured?”

### Do I need to fill in all the semantic fields (IRI, property_iri, etc.)?

**Not to make a package. Yes, for measurement columns, before you
publish it.**

The basic fields (`column_name`, `column_label`, `column_description`,
`value_type`, `column_role`) are enough to create a package and share it
with colleagues.

Strict validation,
`validate_salmon_datapackage(pkg_path, require_iris = TRUE)`, asks for
more. Each measurement column needs `term_iri`, `property_iri`,
`entity_iri` and `unit_iri`, and each table needs
`observation_unit_iri`. `constraint_iri` and `statistical_modifier_iri`
can stay blank when nothing fits. No `REVIEW:` marker may remain in any
of them. `review_metadata(pkg_path)` lists what is still missing.

------------------------------------------------------------------------

## Getting More Help

### Where can I report bugs or request features?

Use the GitHub issues page:

- [Report a
  bug](https://github.com/salmon-data-mobilization/metasalmon/issues/new?labels=bug)
- [Request a
  feature](https://github.com/salmon-data-mobilization/metasalmon/issues/new?labels=enhancement)

### Is there more documentation?

Yes! Here are the key resources:

| Resource | Best for |
|----|----|
| [5-Minute Quickstart](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md) | Getting started fast |
| [Publishing Data Packages](https://salmon-data-mobilization.github.io/metasalmon/articles/data-dictionary-publication.md) | Detailed control over metadata and publishing |
| [Linking to Standard Vocabularies](https://salmon-data-mobilization.github.io/metasalmon/articles/reusing-standards-salmon-data-terms.md) | Connecting data to scientific standards |
| [Accessing Data from GitHub](https://salmon-data-mobilization.github.io/metasalmon/articles/github-csv-access.md) | Reading CSVs from private repositories |
| [Glossary of Terms](https://salmon-data-mobilization.github.io/metasalmon/articles/glossary.md) | Understanding technical terms |
| [Function Reference](https://salmon-data-mobilization.github.io/metasalmon/reference/index.md) | Looking up specific functions |

### Can I contribute to metasalmon?

Yes! Contributions are welcome:

1.  Fork the repository on GitHub
2.  Create a branch for your feature or fix
3.  Submit a pull request

Open an
[issue](https://github.com/salmon-data-mobilization/metasalmon/issues)
to say what you want to change, or a pull request if the change is
small.
[AGENTS.md](https://github.com/salmon-data-mobilization/metasalmon/blob/main/AGENTS.md)
has the rules for contributors and the commands that run the tests.
