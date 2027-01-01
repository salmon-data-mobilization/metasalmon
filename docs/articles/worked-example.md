# Worked Example: From a Table to a Valid Package

This guide takes a small table all the way to a package that passes
strict validation. Every result below comes from code that ran when this
page was built. You can paste the code into R and get the same. It needs
no network connection and no account.

The numbers are made up. For real data, see the [5-Minute
Quickstart](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md).

## 1. Start with a tidy table

Each row is one population in one year, and each column holds one kind
of value. If your years are column names instead, read [Tidy Data for
Salmon Data
Packages](https://salmon-data-mobilization.github.io/metasalmon/articles/tidy-data-for-sdp.md)
first.

``` r

library(metasalmon)

counts <- data.frame(
  population = c("North Creek", "North Creek", "South Creek", "South Creek"),
  survey_year = c(2023L, 2024L, 2023L, 2024L),
  spawner_count = c(412L, 388L, 1204L, 1130L)
)
counts
#>    population survey_year spawner_count
#> 1 North Creek        2023           412
#> 2 North Creek        2024           388
#> 3 South Creek        2023          1204
#> 4 South Creek        2024          1130
```

## 2. Create the package

`seed_semantics = FALSE` turns off the vocabulary search. Leave it out
for your own data, so that
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
suggests terms for you to review.

``` r

pkg_path <- create_sdp(
  counts,
  path = file.path(tempdir(), "example-sdp"),
  dataset_id = "example-spawners",
  table_id = "spawners",
  seed_semantics = FALSE,
  check_updates = FALSE,
  overwrite = TRUE
)
```

``` r

list.files(pkg_path, recursive = TRUE)
#> [1] "data/spawners.csv"              "datapackage.json"
#> [3] "metadata/codes.csv"             "metadata/column_dictionary.csv"
#> [5] "metadata/dataset.csv"           "metadata/tables.csv"
#> [7] "README-review.txt"
```

The package exists, but it is not finished.
[`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
lists what is missing and prints the call that fills each gap:

``` r

review_metadata(pkg_path)
#> ── dataset.csv ───────────────────────────────────────────────────────────────
#>    description: placeholder text, refused by strict validation
#>       MISSING DESCRIPTION: describe the contents and purpose of dataset
#>       'example-spawners'.
#>    creator: placeholder text, refused by strict validation
#>       MISSING METADATA: add creator, team, or originating program.
#>    contact_name: placeholder text, refused by strict validation
#>       MISSING METADATA: add primary contact name or team.
#>    contact_email: placeholder text, refused by strict validation
#>       MISSING METADATA: add primary contact email.
#>
#>    set_sdp_dataset(pkg_path,
#>      description = "<describe the contents and purpose of dataset 'example-spa...>",
#>      creator = "<add creator, team, or originating program>",
#>      contact_name = "<add primary contact name or team>",
#>      contact_email = "<add primary contact email>"
#>    )
#>
#> ── tables.csv · spawners ─────────────────────────────────────────────────────
#>    description: placeholder text, refused by strict validation
#>       MISSING DESCRIPTION: describe what each row in table 'spawners'
#>       represents.
#>    observation_unit: placeholder text, refused by strict validation
#>       MISSING METADATA: describe the observation unit for table 'spawners'.
#>    observation_unit_iri: required IRI and not yet decided
#>
#>    set_sdp_table(pkg_path, "spawners",
#>      description = "<describe what each row in table 'spawners' represents>",
#>      observation_unit = "<describe the observation unit for table 'spawners'>",
#>      observation_unit_iri = "<IRI for what one row represents>"
#>    )
#>
#> ── column_dictionary.csv · spawners · population ─────────────────────────────
#>    column_description: placeholder text, refused by strict validation
#>       MISSING DESCRIPTION: define what 'population' means in table
#>       'spawners'.
#>
#>    set_sdp_column(pkg_path, "population", table = "spawners",
#>      column_description = "<define what 'population' means in table 'spawners'>"
#>    )
#>
#> ── column_dictionary.csv · spawners · survey_year ────────────────────────────
#>    column_description: placeholder text, refused by strict validation
#>       MISSING DESCRIPTION: define what 'survey_year' means in table
#>       'spawners'.
#>
#>    set_sdp_column(pkg_path, "survey_year", table = "spawners",
#>      column_description = "<define what 'survey_year' means in table 'spawners'>"
#>    )
#>
#> ── column_dictionary.csv · spawners · spawner_count ──────────────────────────
#>    column_description: placeholder text, refused by strict validation
#>       MISSING DESCRIPTION: define what 'spawner_count' means in table
#>       'spawners'.
#>    term_iri: required IRI and not yet decided
#>    property_iri: required IRI and not yet decided
#>    entity_iri: required IRI and not yet decided
#>    unit_iri: required IRI and not yet decided
#>
#>    set_sdp_column(pkg_path, "spawner_count", table = "spawners",
#>      column_description = "<define what 'spawner_count' means in table 'spawners'>",
#>      term_iri = "<IRI for term_iri>",
#>      property_iri = "<IRI for property_iri>",
#>      entity_iri = "<IRI for entity_iri>",
#>      unit_iri = "<IRI for unit_iri>"
#>    )
#>
#> ── next ──────────────────────────────────────────────────────────────────────
#>    14 fields still block strict validation.
#>    Replace each <...> with the real value, then paste the calls above.
#>    5 of them are IRIs -- review_semantics() shows candidates for any that have them.
#>    Then: validate_salmon_datapackage(pkg_path, require_iris = TRUE)
```

## 3. Describe the dataset and the table

``` r

set_sdp_dataset(
  pkg_path,
  title = "Example spawner counts",
  description = "Made-up spawner counts for two populations, 2023 and 2024.",
  creator = "Example Salmon Program",
  contact_name = "Data steward",
  contact_email = "data@example.org",
  license = "CC-BY-4.0"
)
#> ✔ Set 6 fields in dataset.csv: title, description, creator, contact_name, contact_email, and license.

set_sdp_table(
  pkg_path,
  "spawners",
  description = "One row for each population and survey year.",
  observation_unit = "Escapement estimate",
  observation_unit_iri = "https://w3id.org/smn/EscapementEstimate",
  primary_key = "population,survey_year"
)
#> ✔ Set 4 fields in tables.csv: description, observation_unit, observation_unit_iri, and primary_key.
```

The primary key says which columns identify a row. Validation then
refuses two rows with the same population and year.

## 4. Describe the columns

``` r

set_sdp_column(
  pkg_path, "population",
  column_description = "Name of the spawning population."
)
#> ✔ Set 1 field in column_dictionary.csv: column_description.
set_sdp_column(
  pkg_path, "survey_year",
  column_description = "Calendar year of the survey."
)
#> ✔ Set 1 field in column_dictionary.csv: column_description.
```

A measurement column also needs four links to published terms: what the
variable is, which property it measures, of what, and in which unit.

``` r

set_sdp_column(
  pkg_path, "spawner_count",
  column_description = "Estimated number of adult salmon that spawned.",
  term_iri = "https://w3id.org/gcdfo/salmon#SpawnerAbundance",
  property_iri = "https://w3id.org/smn/Abundance",
  entity_iri = "https://w3id.org/smn/Population",
  unit_iri = "http://qudt.org/vocab/unit/INDIV"
)
#> ✔ Set 5 fields in column_dictionary.csv: column_description, term_iri, property_iri, entity_iri, and unit_iri.
```

These four suit this made-up column. For your own data, read the
definitions and choose: [Semantic Review in
R](https://salmon-data-mobilization.github.io/metasalmon/articles/semantic-review.md)
shows how to compare candidates and record why you chose one.

## 5. Validate

Nothing is outstanding now:

``` r

review_metadata(pkg_path)
#> No outstanding metadata.
#>
#> Every required field is filled and no placeholders remain.
#> Check it with validate_salmon_datapackage(path, require_iris = TRUE).
```

So the package passes strict validation:

``` r

validate_salmon_datapackage(pkg_path, require_iris = TRUE)
#> ✔ Loaded Salmon Data Package from /tmp/Rtmp52wPy1/example-sdp
#> ✔ Dictionary validation passed
#> ✔ Dictionary validation passed
#> ✔ Salmon Data Package validation passed
```

## 6. See a mistake caught

Suppose that somebody pastes the first row into the data file again:

``` r

data_file <- file.path(pkg_path, "data", "spawners.csv")
original <- readLines(data_file)
writeLines(c(original, original[2]), data_file)
```

``` r

validate_salmon_datapackage(pkg_path, require_iris = TRUE)
#> ✔ Loaded Salmon Data Package from /tmp/Rtmp52wPy1/example-sdp
#> Error in `.ms_abort_package_validation_issues()`:
#> ! Salmon Data Package validation failed with 1 structural issue.
#> ✖ Table 'spawners' declares primary key 'population, survey_year' but 1 row
#>   repeats it.
```

Validation names the table and the columns of its key. Put the file
back, and the package is valid again:

``` r

writeLines(original, data_file)
result <- validate_salmon_datapackage(pkg_path, require_iris = TRUE)
#> ✔ Loaded Salmon Data Package from /tmp/Rtmp52wPy1/example-sdp
#> ✔ Dictionary validation passed
#> ✔ Dictionary validation passed
#> ✔ Salmon Data Package validation passed
```

## 7. Read it back

Anyone with the folder can read the data and its descriptions together:

``` r

pkg <- read_salmon_datapackage(pkg_path)
#> ✔ Loaded Salmon Data Package from /tmp/Rtmp52wPy1/example-sdp
pkg$resources$spawners
#> # A tibble: 4 × 3
#>   population  survey_year spawner_count
#>   <chr>             <dbl>         <dbl>
#> 1 North Creek        2023           412
#> 2 North Creek        2024           388
#> 3 South Creek        2023          1204
#> 4 South Creek        2024          1130
pkg$dictionary[, c("column_name", "column_role", "column_description")]
#> # A tibble: 3 × 3
#>   column_name   column_role column_description
#>   <chr>         <chr>       <chr>
#> 1 population    categorical Name of the spawning population.
#> 2 survey_year   temporal    Calendar year of the survey.
#> 3 spawner_count measurement Estimated number of adult salmon that spawned.
```

## Next steps

- [5-Minute
  Quickstart](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md)
  does this with real coho data and suggested terms.
- [After Excel
  Review](https://salmon-data-mobilization.github.io/metasalmon/articles/post-review-package-publication.md)
  covers missing terms, EDH metadata and sharing.
- [Publishing to
  KNB](https://salmon-data-mobilization.github.io/metasalmon/articles/publishing-to-knb.md)
  takes a valid package to a public repository.
