# Changelog

## metasalmon 0.6.4

Joint release with metasalmonpy 0.6.4. It repairs faults that lost data
or changed it with no message, so update if you use 0.6.3 or an earlier
release.

**What to check in the packages that you already have**

- **Data files:** earlier releases could lose the data file of a table
  when they wrote a package again, for example where two rows of
  `tables.csv` had one `table_id`. Compare the tables with your source.
- **Review decisions:**
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  with `overwrite` lost the decisions in `semantic_suggestions.csv`.
  Look for them in a backup.
- **Files that another program wrote:** a damaged CSV file was read only
  in part or with changed values, and a file with no line end after its
  last row could lose that row. Read such a file again from its source.

The entries below have the details of each repair.

- **`create_sdp(overwrite = TRUE)` no longer loses recorded review
  decisions** (issue
  [\#371](https://github.com/salmon-data-mobilization/metasalmon/issues/371)).
  Releases up to 0.6.3 deleted or replaced a `semantic_suggestions.csv`
  with decisions and their reasons, and said nothing. Now a warning says
  where they are.

  - Where the call makes no new suggestions, such as with
    `seed_semantics = FALSE`, the file stays as it is. The new metadata
    does not have the decisions.
    `review_semantics(pkg_path, include_filled = TRUE)` shows them, and
    [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
    writes them again.
  - Where it makes new ones, the old file is first saved as
    `semantic_suggestions-reviewed.csv`, or
    `semantic_suggestions-reviewed-2.csv` and so on where that name is
    taken. The new metadata does not have the decisions, so record them
    again where they still hold.
  - A file that can hide a decision is kept in the same way. That is a
    file that cannot be read in full, one where a row has too few or too
    many cells, one that another program saved with semicolons or with
    `Decision` in the header, and one with another line above its
    header, such as a title. Any other file with no decision is replaced
    or deleted as before.
  - `prune = TRUE` still deletes the file. Its warning now also names a
    file that can hide a decision, and each saved
    `semantic_suggestions-reviewed.csv`.

  metasalmonpy has the same rule (metasalmonpy issue
  [\#166](https://github.com/salmon-data-mobilization/metasalmon/issues/166)).

- **metasalmon reads a damaged CSV file of a package right, or stops and
  names the file and the row** (hub items B-651, B-663 and B-672).
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  read a part of such a file, or changed a value, and the warning of
  readr named no file and no row. Some files ended the R session. The
  data files and the metadata CSVs of a package now go through one
  reader.

  - **A row with more cells than the header** (B-651). The surplus cells
    were joined to the value of the last column, so `1.5,x` became the
    value of a row `A,1,1.5,x`. If one of them has a value, the read now
    stops. If all of them are empty, they are left out, and one warning
    names the file and the rows. Look at those rows: a value with a
    comma and no double quotes, such as `Counts by site, and year`,
    moves each later value of its row one column. For a data file,
    [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
    and
    [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
    still stop for an empty one too, and now name the row.
  - **A double quote in the wrong place, or a NUL byte** (B-663). The
    read stops for a quote that does not close, and for a value in
    quotes with a quote that is not written twice, such as `"5" pipe"`.
    The message names the line. Such a quote joined rows or moved
    values, often with no message, and a NUL byte lost the text after
    it. A quote in a value that is not in quotes, such as `5" pipe`, is
    part of the value.
  - **A row with fewer cells than the header** (B-663). The missing
    cells are missing values, as before. One warning now names the file
    and the rows.
  - **A packed file that is cut short** (B-663), such as a `.csv.gz`
    whose download did not finish. The read stops. It gave the rows
    before the cut and said nothing. A cut of a few bytes at the end can
    still pass.
  - **A quote after a space** (B-663), as in `5, "x, y"`. A file with a
    line break in such a value gave one row too many with no message. It
    is now read correctly.
  - **The last row** (B-663). It was lost, or R ended, for some files
    with no line end on the last line, with a line break in a header
    name, with old Mac line ends, or in a ZIP file with more than one
    file. It is now read.
  - **A carriage return in a cell with no quotes** (B-672). readr splits
    a large file between threads, and gave wrong rows with no message.
    metasalmon now reads with one thread, so a large file can take
    longer. A file of 60 MB takes 2 to 3 seconds.
  - **A rewrite.** With `prune = FALSE`,
    [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
    and
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    keep a data file that the reader stops for, and a message says why.
    With `prune = TRUE` they stop, and change no file, for the files of
    a `tables.csv` that the reader stops for.
  - The tables that
    [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
    returns are plain tibbles. They had the class `spec_tbl_df` of
    readr, with the attributes `spec` and `problems`.
  - These rules do not hold for a file that is longer than 2 GB. readr
    reads it from its path, so R can still end, and a last row can still
    be lost.

  metasalmonpy has most of this since B-650 and B-673. Hub item B-664
  and metasalmonpy issues
  [\#167](https://github.com/salmon-data-mobilization/metasalmon/issues/167)
  and
  [\#168](https://github.com/salmon-data-mobilization/metasalmon/issues/168)
  have what is left there.

- **The small example, 30 rows of Fraser coho, says which year
  `ANALYSIS_YR` gives, and names no wrong method.** The dictionary had
  “Brood/run year of escapement estimate” and no term, and these two
  years differ by several years for the same fish. It now has the text
  and the term of the larger example, `smn:returnYear`. `tables.csv`
  gave an aerial survey count as the method of the whole table, and no
  row has an aerial survey. That cell is now blank. If you copied
  `column_dictionary.csv` or `tables.csv` from the package, make the
  same two changes. metasalmonpy has the same change.

- **A code that is a number has one plain text in each file and in each
  comparison** (hub items B-575, B-577, B-591, B-592 and B-594). R has
  several texts for one number, such as `1e+05` and `100000`, and the
  writers and the checks did not always use the same one.

  - **Codes that are numbers** (B-575).
    [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
    wrote a numeric `code_value` as `1e15`, `1e-4` or
    `1.4748000000000001`, and
    [`write_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_observation_structures.md)
    then refused the code. It is now written `1000000000000000`,
    `0.0001` or `1.4748`. So is a number in a data column that the
    dictionary declares as `string` or gives no type, where -0 is now
    `0`. `set_sdp_code(code_value = 100000)` now finds its row.
  - **Labels** (B-577).
    [`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md)
    compared `1e+05` with `100000`, so the codes 100000, 3000000 and
    0.0001 of a `string` column in a package became missing. They get
    their labels now. A code that the code list has in another spelling,
    such as `1e5`, is still reported and missing.
  - **Text that looks like a number** (B-575). Text data `1e-4` passed
    the validation for the numeric code 0.0001 by chance, because readr
    wrote the number that way. `codes.csv` now has `0.0001`, and
    validation says that `1e-4` is not in it. Write `0.0001` in the data
    and in the code list. A column of numbers that does not pass its
    declared type, such as fractions in an `integer` column, is text
    after a read, so its codes can be missing there too. Validation
    refuses such a column, as it did before.
  - **Options of the R session** (B-591). With `options(OutDec = ",")`,
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    wrote the spatial extent with decimal commas, the EML file was not
    valid, and the HNAP file had no bounding box. With a negative
    `scipen` too, a `component_order` of numbers was refused. These
    files are now the same in each session.
    [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
    also writes a number with a class of its own, such as `I(100000)`,
    as `100000`. A `dataset_id` or `table_id` that is a number can still
    change with these options
    ([issue](https://github.com/salmon-data-mobilization/metasalmon/issues/368)
    [\#368](https://github.com/salmon-data-mobilization/metasalmon/issues/368)),
    so give an id as text.
  - **The check of a number column** (B-592). `1d5`, `1f400` and `1l5`
    are refused, because only readr reads such a text as a number. The
    last whole numbers below a power of ten up to 10^21, such as
    `9999999999999998`, are accepted. The message on codes that are not
    in `codes.csv` shows the text that the data file has.
  - **Large whole numbers** (B-594). A whole number of 16 to 22 digits
    could be written with zeros for its last digits, such as
    `268991614435799420` for 268991614435799424, and validation then
    refused the package. In a column of type `number` or `integer`, each
    whole number from 9007199254740992 is now written with each of its
    digits or with an exponent, so its text in a data file can differ
    from the text that 0.6.3 wrote.
  - **Review packets from 0.6.3 or earlier.** For about one computed
    score in 10,000, the text in a review packet is now another one. The
    old text was one digit short, so that a reader other than R, such as
    Python, read another number from it, or it had one digit more than
    the number needs.
    [`ingest_semantic_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ingest_semantic_assessments.md)
    then says that the contents no longer match the `packet_id`,
    although nobody edited the packet. Write the packet again and repeat
    the review pass. The new text is the one that metasalmonpy has
    always written.

  metasalmonpy has faults of its own with the text of a code and of a
  large whole number, and hub items B-576, B-578 and B-593 have them.

- **Strict validation compares every key of a field in
  `datapackage.json` with the dictionary** (hub item B-514). A field
  entry gives five columns of the dictionary under other names, such as
  `title` for `column_label`. The validator of the specification lets it
  repeat each other column of `metadata/column_dictionary.csv`, except
  `dataset_id` and `table_id`, by its own name, and permits no other
  key.
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  compared only the keys that this package writes. So a `unit_label` or
  a `column_role` that disagreed with the dictionary passed, and so did
  a key such as `note` or `format`. Each is now a warning, and an error
  with `require_iris = TRUE`. A package that metasalmon wrote has none
  of them, unless somebody added them by hand.

  - [`set_sdp_column()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
    now also changes a `unit_label` or a `column_role` that a field
    entry has. It adds none.
  - [`set_sdp_column()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
    and
    [`set_sdp_table()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
    no longer stop with “subscript out of bounds” for a damaged
    `datapackage.json`: one where `resources`, `fields` or the whole
    file is a text, a number or a boolean, or where an entry is one or
    has an empty array or object as its `name`. They write the CSV file
    and leave that part of `datapackage.json` as it is.
  - [`set_sdp_dataset()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
    also leaves a `datapackage.json` that is only a text, a number or a
    boolean. It wrote an object in its place, with the old value under
    the key `1`.
  - sdp-0.2.0 had the method of a column in `method_iri` or `custom` of
    the field entry. The message for such a key says to run
    [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
    first, because a rewrite would lose a method that is nowhere else.
  - metasalmonpy makes the same change under B-515.

- **[`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
  no longer loses a value of a mapping set that you built in R, and says
  so when it cannot write one** (hub item B-661). With
  `creator_label = c("Ann", "Bob")` in the `metadata` of a set, it wrote
  `Ann` only, and said nothing. A missing name (`NA`) was written as the
  text `NA`, and a field that SSSOM does not have was left out. A vector
  or a list is now written with each of its values, as `"Ann|Bob"`
  always was. A second value in a field that takes one, a field with no
  value, and an unknown field stop the call, and the message names the
  field. A number in a field of `metadata` is written with all its
  digits, so 100000 is not `1e+05`. The columns `confidence`,
  `reviewer_agreement` and `similarity_score` keep three decimals, as
  for a file.

  - The function checks the new files before it changes the package.
    Before, it replaced the files and then read them back, so a call
    that stopped could leave a mapping file that no reader accepts in
    the place of a good one. This is also true for a set that you give
    as a path.

- **A term search for a property no longer offers a measurement method**
  (hub item B-510).
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  gave the role hint `property` to each smn term whose name has a word
  such as “length”. So
  `find_terms("fork length", role = "property", sources = c("smn", "gcdfo"))`
  listed five length methods, four of them at places 2 to 5, each with
  the hints `property|constraint|method`. An smn term with the type
  `sosa:Procedure` now has no `property` hint, unless it also has the
  type `sosa:ObservableProperty` or `sosa:Property`. The same search now
  gives `smn:forkLength` first and no method.

  - Five terms change: `smn:FishLengthMeasurementMethod`,
    `smn:FishForkLengthMeasurementMethod`,
    `smn:ForkLengthMeasurementMethod`,
    `smn:ForkLengthMeasurementFieldMethod` and
    `smn:ForkLengthMeasurementLabMethod`. Their hints are now `method`,
    because B-647 (the next entry) also removes `constraint`. This was
    measured on smn at commit `38a58ad` (155 terms), on its releases
    0.0.3 to 0.0.5, which a `release` pin reads, and on the single file
    at its root (151 terms), which a search reads when it cannot read
    the modules (hub item B-527, below). This change touches no other
    term and no other role.
  - The types decide, and not the words. `smn:usesObservationProcedure`
    is a relation with “procedure” in its name, and it keeps its hints
    `property|method`.
  - A term that is a method and a property by its types keeps both
    hints. The class of a property is `sosa:ObservableProperty` in the
    2017 SOSA Recommendation, which smn follows, and `sosa:Property` is
    only in a later draft. Both are read. No term of smn or gcdfo has
    both types in these files.
  - No gcdfo term changes. No gcdfo method had the `property` hint, and
    no property search listed one.
  - Measured with 205 queries on those files: a property search listed
    one of the five terms for 188 queries, and first for 12, such as
    “length measurement method”. Now no property search lists one. This
    change leaves a search for a constraint or for a method as it was,
    with the same scores. B-647 changes the search for a constraint.
  - A property search stops at smn when the label of an smn term matches
    the query. For 10 of the 205 queries only a method matched, so those
    searches now go on to the next source. With smn and gcdfo as the
    sources, 7 of them list gcdfo terms that they did not list before,
    and in one two gcdfo terms have a higher score. With the default
    sources of a property search, these ten searches now also ask qudt,
    nvs, ols and zooma for the query as you typed it, and seven of them
    asked only smn before.
  - [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
    reads the same search. For a column `fork_length` with the
    description “Fork length of the fish” it suggested
    `smn:FishForkLengthMeasurementMethod` first for `property_iri`, then
    `smn:FishLengthMeasurementType` and
    `smn:ForkLengthMeasurementMethod`. It now suggests
    `smn:FishLengthMeasurementType`, `smn:forkLength` and
    `smn:ForkLengthMeasurement`.
  - The role check of the semantic review refused these five terms in a
    property slot before, and it still does. Only its message changes:
    it now names the hint `method`.
  - smn releases 0.0.1 and 0.0.2 do not give these terms the type
    `sosa:Procedure`. A search pinned to one of them is unchanged, and
    still lists them as properties.

  metasalmonpy makes the same change under B-511.

- **A term search for a constraint no longer offers a measurement
  method** (hub item B-647). A method says how a value was made, and a
  constraint limits what the value is about.
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  gave the role hint `constraint` to each term of the smn module of
  controlled vocabularies, so
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  suggested three methods for the `constraint_iri` of a column
  `fork_length`. An smn term with the type `sosa:Procedure` now has no
  `constraint` hint.

  - Six terms change, and their only hint is now `method`: the five
    length methods of B-510, above, and `smn:EnumerationMethod`. The
    result is the same for smn at commit `38a58ad` and for its releases
    0.0.3 to 0.0.5. No gcdfo term changes.
  - A search for a constraint loses only these terms, and the other
    terms keep their order. `smn:NaturalOrigin` is still found. A search
    for a method, and the suggestions for the codes of a method column,
    are the same.
  - The places of the methods go to the next terms of the search, and
    these are not always useful. For `fork_length` they are
    `smn:JuvenileFreshwaterResidenceDuration` and
    `smn:SockeyeSeaRiverTypeLifeHistory`, with a lower score.
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    drafts no constraint for such a column, as before.

  metasalmonpy still offers the methods (B-648).

- **[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  records how it made the query of each column** (hub item B-623). The
  `target_query_basis` of a suggestion for a column was `NA`, except
  where it is `definition_and_name`. It now has the value that
  metasalmonpy records:

  - `column_context`: the description or the header of the column, as it
    is.
  - `role_shaping`: a text that the package chose for the role, such as
    “natural origin” or “spawner abundance”.
  - `aggregation_evidence`: a statistical modifier that the column
    names, such as “mean”.
  - `unit_label`, `unit_header`, `unit_suffix`, `paired_unit` and
    `count_like_fallback`: where the unit comes from.
  - `controlled_non_measurement`: a column that is no measurement. Its
    `target_query_context` is now the query.

  The queries and the suggestions do not change. A test compares 384
  targets with those of metasalmonpy. `semantic_suggestions.csv` and a
  semantic review packet have the new values, so a packet that you write
  again for the same package has another `packet_id`.

- **The older deprecated functions and arguments now say when they go**
  (hub item B-624).
  [`edh_build_iso19139_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_iso19139_xml.md)
  has warned since 0.0.22. So have the `edh_profile`, `EDH_Profile`,
  `EDH_profile` and `edh_xml_path` arguments of
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md).
  The `entity_defaults` and `vocab_priority` arguments of
  [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  have warned since 0.0.20. Each warning and help page now says that it
  will be removed in metasalmon 0.7.0. Nothing else about them changes.

  - Use
    [`edh_build_hnap_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_hnap_xml.md)
    for the function, and `include_edh_xml = TRUE` for the arguments of
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md).
  - [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
    never read its two arguments, so leave them out.

  metasalmonpy has the same names with no warning, and removes them in
  the same release under B-625.

- `inst/extdata/distance_matrix.pdf` is no longer installed with the
  package. No function, test or vignette read it.

- The R package `frictionless` is no longer in `Suggests`. No R code
  loaded it. `dwc_dp_build_descriptor(validate = TRUE)` uses the Python
  package of that name, as `SystemRequirements` says.

- **[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  searches for the term of a measurement column by its definition and by
  its name** (hub item B-601). It used only the definition where there
  was one, so `exploitation_rate` with the definition “Proportion of the
  run that was caught” did not find the exploitation rate. It now
  searches for the label too, or for the name where there is no label,
  and keeps the best matches of both within `max_per_role`. This is for
  `term_iri`; the other fields are searched as before.

  - The `retrieval_query` of a suggestion says which search found it.
    `search_query` is still the query that the definition gives, and the
    `target_query_basis` of such a column is `definition_and_name`.
  - [`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
    does the same.
  - This sends one more search for each such column, so twice as many
    for `term_iri`. There is no second search where the name gives the
    same query as the definition.
  - A match for the name counts only when its label has a word of the
    name, singular or plural. So `esc` does not bring in “Escapement”,
    and a short name such as `fl` changes nothing.
  - On two sets of test columns, with smn and gcdfo only, the right term
    came first for 22 of 37, where it came first for 8, and for 20 of
    28, where it came first for 8. The columns were written for the
    test, so this is a guide.

  metasalmonpy makes the same change under B-602.

- **[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  searches a `WATERBODY` column as a place** (hub item B-599). A column
  named `waterbody`, `WATERBODY` or `waterBody` whose label and
  description had no other word for a place, such as “river”, was
  searched as a variable, and as an attribute column it was not searched
  at all. It is now searched for an entity, as `water_body` and
  `stream_name` are. metasalmonpy makes the same change under B-598.

- [`vignette("metasalmon")`](https://salmon-data-mobilization.github.io/metasalmon/articles/metasalmon.md)
  shows how to load definitions from a table of terms and definitions,
  and the help of
  [`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md)
  says that it needs an SDP dictionary and never changes a package.

- **The NuSEDS crosswalks carry four more code values** (hub item
  B-438). The PSF cleaned NuSEDS release
  ([doi:10.5281/zenodo.19959144](https://doi.org/10.5281/zenodo.19959144))
  holds four values that the three crosswalks did not list. metasalmonpy
  adds the same rows under B-439.

  - [`nuseds_estimate_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_estimate_method_crosswalk.md)
    maps `Fence Count` to `gcdfo:FixedStationTally`, as it maps
    `Fixed Site Census`.
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    therefore fills a blank `term_iri` for that code in an
    estimate-method column.
  - [`nuseds_estimate_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_estimate_method_crosswalk.md)
    lists `Aerial Survey` without a term, because
    `gcdfo:AerialSurveyCount` is an enumeration method, not an estimate
    method.
  - [`nuseds_estimate_classification_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_estimate_classification_crosswalk.md)
    lists `NO SURVEY` without a term, as it lists `NO SURVEY THIS YEAR`:
    both mark the absence of an observation.
  - [`nuseds_enumeration_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_enumeration_method_crosswalk.md)
    lists `Net` without a term, because the value names no documented
    gear or procedure.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  no longer loses a data file where two rows of `tables.csv` have one
  `table_id`** (hub item B-538). Release 0.6.3 and the releases before
  it lost data this way. A copied row whose id was not changed gives
  `tables.csv` two rows such as `a,data/a.csv` and `a,data/b.csv`.
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  returned one table `a` with the rows of `data/b.csv`, and said
  nothing. A rewrite of what it returned then put those rows in
  `data/a.csv` and removed `data/b.csv`, so the rows that `data/a.csv`
  had were gone.

  - [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
    now stops, and changes no file, where a table that you give data for
    has more than one row in `table_meta`. It did not stop before. `a`
    and `a` are one id, because a reader trims the space. The message
    says what the rows are to each other. Where they name two files or
    more, the data of one row would be lost: give each row its own
    `table_id` in `metadata/tables.csv`, then read the package again.
    `data/a.csv` and `a.csv` are two files, and both can be there, so
    rows with those names are never called copies. Where the rows name
    one file and are equal in every other column, they are copies of one
    row: keep one of them, and delete the rest. The message says to
    compare the package with a backup first, because 0.6.3 or an earlier
    release can leave equal rows after it lost a data file. Where the
    rows name one file and differ in another column, they are the rows
    of two tables. The message names the columns that differ, and says
    that 0.6.3 and the releases before it left a package like this after
    they lost a data file: compare the package with a backup before you
    delete a row. Then keep one row for the file, and give each other
    table a `table_id` and a `file_name` of its own. A repeated id that
    you give no data for is written as before.
  - [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
    returns what it did, and now warns. The warning names the id, the
    file whose rows the table holds, and the file whose rows it does not
    hold. For rows that name one file, it gives the same advice as the
    writer, by the same rule. Two spellings of one file, such as
    `./data/a.csv` and `data/a.csv`, are one file to both.
    [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
    refuses a repeated `table_id` as before.
  - Check each package that you read and wrote again with 0.6.3 or an
    earlier release. A package that lost rows this way has two rows in
    `tables.csv` with the same `table_id` and the same `file_name`. That
    file holds the rows of the second of the two tables, the rows of the
    first are gone, and so is the other data file. Where the two rows
    differ in another column, such as the `table_label`, the reader and
    the writer now say so, and name this loss as a possible cause. Where
    the two rows are equal in every other column, the package is the
    same as one with a copied row, and the messages call the rows
    copies. They say that 0.6.3 or an earlier release can leave such
    rows, and to compare the package with a backup before you delete a
    row. Nothing in the package can bring the lost rows back. Take the
    data file from a backup, or make it again from its source. Then give
    each row its own `table_id` and its own `file_name`, and write the
    package again.

- **A row of `tables.csv` with no `table_id` no longer moves a data
  file, or hides one** (hub item B-542). A first row with only a
  `dataset_id`, which a spreadsheet can leave, made
  `write_salmon_datapackage(overwrite = TRUE)` take each table for one
  with no `file_name`. So `data/sub/a.csv` was written to `data/a.csv`,
  the old file was removed, and the message said that `tables.csv` no
  longer declared it. Or the writer stopped for a file at `data/a.csv`
  that it had no reason to replace. The data files now stay where they
  are. A row with a `file_name` and no `table_id` gave a table with the
  name `NA`, and the rewrite stopped with `subscript out of bounds`.
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  now returns no table for such a row, and warns that its file was not
  read.
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  no longer delete a data file that was not read, unless the call writes
  that file itself. With `prune = FALSE`, the default, the file stays on
  disk, and one message names each such file that the new `tables.csv`
  does not list. With `prune = TRUE`, the call stops before it changes a
  file, and says what to do. A file that was not read is one that
  `tables.csv` lists in a row with no `table_id`, and whose rows the
  reader did not return. A package in which `dataset.csv`, `tables.csv`
  or `column_dictionary.csv` is missing is read from `datapackage.json`:
  there it is a file that a resource with a `path` and no `name` lists,
  or that a `tables.csv` that is still there lists, and whose rows the
  reader did not return. The one exception: `prune = TRUE` does not stop
  for a row with a `table_id` in that `tables.csv`, and deletes its
  file. A call that writes such a file at a `file_name` that you gave is
  not stopped: for
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
  the name of a table gives the path `data/<name>.csv`. Where the writer
  chooses the path, for a `file_name` that is blank or outside `data/`,
  `prune = TRUE` stops too, and `prune = FALSE` can still replace the
  file.
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  also skips a table in `resources` whose name is missing or blank, with
  a warning.
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  refuses a blank `table_id` as before. Where `tables.csv` has rows and
  no `table_id` column, or no `file_name` column,
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  stopped with an R error that named no file. It still stops, and now
  names the file and the column.

- **A table with one column keeps its rows with a missing value** (hub
  item B-540). Such a row is an empty line in the CSV file, and the
  reader skipped empty lines. So
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  lost each row with a missing value or an empty text in a table with
  one column, and a rewrite then wrote the file without those rows. A
  table of three missing values came back with no rows. In a file with
  one column, the reader now takes each line below the header as a row.
  A blank line above the header is still no row. An empty line at the
  end of the file is a row too, because the writer writes exactly that
  for a missing value in the last row. So a file with one column that
  you made yourself, and that ends with an empty line, now has one more
  row, with a missing value. A file with two or more columns keeps its
  rows as before.
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  counts the rows the same way. A package that you read and wrote again
  with 0.6.3 or an earlier release has lost those rows in its data file:
  write the table again from its source.

- **[`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  finds a data file whose `file_name` has no folder** (hub item B-580).
  Where `tables.csv` had `escapement.csv` and the file was
  `data/escapement.csv`, the reader warned “not found, skipping” and
  gave the other tables only. A rewrite of that result with
  `prune = TRUE` then deleted the file. The reader now looks in `data/`
  too, as metasalmonpy does. Where both `escapement.csv` and
  `data/escapement.csv` exist, it takes the one that `tables.csv` names.
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  still refuses such a package, and now says where the file is and that
  `file_name` must give that path. A read and a rewrite puts the right
  path in `tables.csv`. Where you take such a table out of the package,
  its file is removed, as for each other table.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  no longer replaces a data file that nobody read, where the writer
  chooses the path** (hub item B-588). `tables.csv` can list a data file
  in a row that
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  does not read, such as a row with no `table_id`. A table with a blank
  `file_name`, or one outside `data/`, could then be written over that
  file with no message. So could a table with the `file_name`
  `data\b.csv` on Linux and macOS, where this is not the path
  `data/b.csv`. The writer now stops, and changes no file. Give the
  table a `file_name` under `data/` that is free. To replace the file,
  take its row out of `table_meta` and give its path as the `file_name`.

  - A `table_id` in `tables.csv` that is not UTF-8 made the writer
    forget every file of the old package. With `prune = TRUE` it then
    deleted files that were not read. It now stops for such a file, as
    it does for a row with no `table_id`.

- **Data that is not UTF-8 stops the reader and the writer** (hub item
  B-633). [`read.csv()`](https://rdrr.io/r/utils/read.table.html) of a
  file that Excel saved as Windows-1252 gives text such as `Rivi<e8>re`,
  which is no valid text in R.
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  wrote that byte into the data file and reported success, and other
  programs cannot read such a file. It now stops before it changes a
  file, and names the table, the column and the row.
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  does the same before it searches for terms.
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  and
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  stop for such a data file, as metasalmonpy does, and name the file,
  the column and the row.

  - To repair it, read the original file with its encoding, such as
    `read.csv(fileEncoding = "windows-1252")`, or save the file as “CSV
    UTF-8” in Excel.
  - Text that R marks as latin1 is valid, and is written as UTF-8 as
    before.

- **[`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  no longer loses the last row of a CSV file that ends without a line
  end** (hub item B-649). Where the last line of a data file or of a
  metadata CSV had no line end and fewer cells than the header, the
  reader left that row out and said nothing. A file that you edit by
  hand can end this way. A rewrite then wrote the package without the
  row. Where the file was `tables.csv`, the row was a table, and the
  rewrite left out its data. Release 0.6.3 and the releases before it
  did this. The row is now read, and the cells that it does not have are
  missing values. One warning names the file and the rows with too few
  cells (B-663).

  - The EML export stops for a row with too few cells. It now does so
    for such a last line too.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  with `prune = FALSE` keeps a data file whose rows the reader did not
  give you** (hub item B-652). On Linux and macOS, `tables.csv` can list
  `data\b.csv` where the file is `data/b.csv`. The reader then says that
  it does not find the file, and gives the other tables. A rewrite of
  them removed `data/b.csv`, because the new `tables.csv` had no row for
  it. The same happened to a file whose rows a later row with the same
  `table_id` replaced, and to a data file that is not UTF-8. These files
  now stay, and a message names each one and says how to read it. A
  table that the reader gave you and that you take out is removed as
  before. `prune = TRUE` still deletes these files.

- **A metadata CSV that is not UTF-8 stops the reader** (hub item
  B-543). Excel saves Windows-1252 text with the file type “CSV (Comma
  delimited)”. With an accent in the `column_label` of
  `column_dictionary.csv`, a read and a rewrite of the package reported
  success, and wrote a `datapackage.json` that no JSON reader takes.
  With the accent in `tables.csv` or `dataset.csv`, the call stopped
  with `input string 1 is invalid UTF-8`. Now
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  stops, and names the file, the column and the row. So does each
  function that reads the four metadata CSVs, such as
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md),
  the `set_sdp_*()` functions,
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md),
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  and
  [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md).
  Some of them changed such a package before, and left the file as it
  was:
  [`set_sdp_column()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  is one. Save the file as UTF-8. In Excel, that is the file type “CSV
  UTF-8 (Comma delimited)”.

  - [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
    stops the same way, before it changes a file, where `dataset_meta`,
    `table_meta`, `dict` or `codes` has text that is not UTF-8, and
    names the argument.
    [`read.csv()`](https://rdrr.io/r/utils/read.table.html) gives such
    text from a Windows-1252 file when you give it no `fileEncoding`.
    With such text in a `column_label` of `dict`, or in `codes`, the
    writer reported success before.
  - Text that R marks as latin1 is valid, and is written as UTF-8 as
    before.
  - `write_salmon_datapackage(overwrite = TRUE)` still replaces a
    `tables.csv` that is not UTF-8, so a rewrite from good metadata
    repairs it.
    [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
    still reads its files, and has a new message for an IRI cell that is
    not UTF-8 (hub item B-522). The functions that read
    `semantic_suggestions.csv` and the files of a semantic review read
    them as before, because such a byte can be in a label there.
  - If a package from 0.6.3 or an earlier release has a
    `datapackage.json` that no JSON reader takes, save its metadata CSVs
    as UTF-8, then read the package and write it again.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  stop for a column that a CSV file cannot hold** (hub item B-545). A
  list column was written as empty cells, and the call reported success.
  So were a column of complex numbers and a column of raw bytes. A
  [`vctrs::list_of`](https://vctrs.r-lib.org/reference/list_of.html)
  column was written as the name of the type of its values, such as
  `<dbl>`. A list in [`I()`](https://rdrr.io/r/base/AsIs.html), or a
  list with a class that has no text form, was written as R code, such
  as `c(1, 2)`. The call now stops before it writes a file, and names
  the table and each such column with the reason. Give each row one
  value, such as text that you make with
  [`paste()`](https://rdrr.io/r/base/paste.html), or put the values in a
  table of their own with one row for each value. A column that is a
  data frame, or a matrix or an array that is not a Date, stopped the
  call before, with a message that gave the place of the column and no
  name, and now gets the same message as a list column. That includes a
  matrix with one column, and an array with one dimension, such as a
  result of [`table()`](https://rdrr.io/r/base/table.html) or
  [`tapply()`](https://rdrr.io/r/base/tapply.html): take the dimensions
  away with `dim(x) <- NULL`. Do not use
  [`as.vector()`](https://rdrr.io/r/base/vector.html) for that, because
  it makes numbers of a time and of a date. A Date matrix with more than
  one column did not stop the call before where the table was a data
  frame: only its first column was written, the call reported success,
  and the one sign was an R warning such as
  `replacement element 1 has 6 rows to replace 3 rows`, which named no
  table and no column. A Date matrix with no columns was written there
  as empty cells, with no warning. Where the table was a tibble, both
  stopped the call with an error that named no table and no column. The
  call now stops for both, with the same message as a list column. A
  Date column with dimensions and one value for each row did not stop
  the call before, and is written as ISO dates, as before: an array with
  one dimension, such as `as.Date(tapply(dates, group, max))`, a matrix
  with one column, and an array with the dimensions `c(n, 1, 1)`. A
  POSIXlt column and a `numeric_version` column are written as before,
  and so is a list in [`I()`](https://rdrr.io/r/base/AsIs.html) with one
  value in each row. A list column of a table with no rows does not stop
  the call: the file has only its header, as before, and nothing is
  lost.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  warns where a time loses its fraction of a second** (hub item B-546).
  A POSIXct value of 10:00:10.75 is written as `10:00:10`: the fraction
  is cut, and the seconds are not rounded. The writer said nothing. A
  data file that had the fraction lost it when the package was read and
  written again. The data files are written as before, byte for byte.
  One warning for each call now names each table and column with such
  times. To keep the fraction, give it in a column of its own, as text
  or as a number. Where the R option `digits.secs` is set, R writes that
  many digits of the fraction, and the warning comes only where more
  digits are cut.

- **[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  checks every rule the specification declares** (hub item B-48). It now
  runs one check for each rule id in the bundled `sdp.rules.yaml`. Three
  of the 14 rules had no check, and four were checked in part. The
  condition of an error from a rule carries the rule’s id in its
  `sdp_rule_ids` field, and some messages name it too. A package that
  passed before can now be refused:

  - A dictionary with a `categorical` column needs a
    `metadata/codes.csv`.
  - A `codes.csv` row needs a `code_value`, or a `vocabulary_iri`.
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    wrote rows with neither for blank text, up to 0.6.3: delete such a
    row.
  - A `tables.csv` `file_name` must stay inside the package. An absolute
    path, a `..` segment, a URL or a link that leads outside is refused.
  - `datapackage.json` must agree with the metadata CSVs. A difference
    is a warning, and an error under `require_iris = TRUE`. A table’s
    label or description, a date of the temporal coverage or a semantic
    IRI that `datapackage.json` does not have at all is not reported.
    After you edit the CSVs by hand, read the package with
    [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
    and write it back with `write_salmon_datapackage(overwrite = TRUE)`.
    As before, that write puts a data file from outside `data/` into
    `data/` without its folder. It stops where that would replace a file
    that `tables.csv` does not list (hub item B-485). It also fills an
    empty description or `observation_unit` with a `MISSING` note, which
    strict validation refuses until you replace it, and an empty title
    or `table_label` with a text made from the id, which passes. If the
    writer cannot write your license, the message names what it accepts:
    CC-BY-4.0, MIT, Open Government Licence - Canada, or the URL of the
    license text.
    [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
    and the `set_sdp_*()` functions already keep the two in step.
  - A table’s `method_iri`, and each `term_iri` in a
    `sosa:usedProcedure` code column, must reach a resource typed
    `sosa:Procedure` by zero or more `skos:broader` steps in the
    published `smn` or `gcdfo`. So must a `protocol_iri` in either
    vocabulary, in `tables.csv` or `dataset.csv`. A path through an OWL
    class does not count, and neither does a Hyatt estimate type. The
    three failures have their own messages: the term is absent from its
    vocabulary, it reaches no procedure, or it was not checked. The
    first two are errors. The third is a warning, and an error under
    `require_iris = TRUE`.
  - A `method_iri` value in `column_dictionary.csv` is refused, because
    nothing reads it there.
    [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
    moves it where all the measurement columns of a table have the same
    one. Otherwise, split the table so that each part has one method, or
    record the methods in a `sosa:usedProcedure` code column.
  - A `statistical_modifier_iri` in `smn` or `gcdfo` must reach an
    `iop:StatisticalModifier` the same way, and one that was not checked
    because the vocabulary could not be read is an error under
    `require_iris = TRUE`. One from another vocabulary is reported as
    not checked and accepted.

  Validating a package that names a method or a statistical modifier now
  reads those vocabularies from w3id.org, once per session. If one
  cannot be read, the next validation tries again, and an address that
  does not answer is given ten seconds. An answer that is not the
  vocabulary counts as not read: a web page, the header of the ontology
  with no term, or the file of the other vocabulary.
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  and
  [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
  run strict validation, so they need that connection too, and they
  refuse a method outside `smn` and `gcdfo`. A `protocol_iri` outside
  the two is still accepted, with a warning that it was not checked.

  metasalmonpy makes the same change under B-463.

- **[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  reads a date that is held as text for the temporal coverage** (hub
  item B-607, found by a fuzz of both packages on 2026-12-30). A text
  column such as `obs_date` with “2001-05-06” gave no `temporal_start`
  and `temporal_end` at all, because the first attempt to read it
  stopped on every input and the error was caught. The coverage now
  reads a `Date` or date-time column, and a text column whose values are
  spelled `2001-05-06`, `05/06/2001` (month first), `2001/05/06`,
  `06-May-2001` or `06-May-01`, with or without a time after the date.
  The help of
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  says so.

  - A day-first date such as “25/12/2001” gives no coverage. It gave 20
    December of the year 25. `03/04/2001` is read month first, as
    before.
  - A month name is matched against the English abbreviations in any
    letter case, whatever the locale of the session. “5-jun-2001” is
    2001, where it was 2020.
  - A column of numbers gives no date, whatever its name. Nothing
    changes here: a number never parsed.
  - **A table whose only time column is a year number now gets a
    coverage** (hub item B-615, ruled by Brett on 2026-12-30). A table
    with no date to read takes 1 January of its earliest year and 31
    December of its latest. A year column has a name that says year
    (`year`, `brood_year`, `RETURN_YR`, `broodyear`), values that are
    all whole numbers from 1800 to 2500, and the role `temporal`.
    `yearly_catch`, `year_id` and `process_year` give nothing. A table
    that has a date keeps the coverage of its dates.

  metasalmonpy makes the same changes under B-606 and B-622.

- **[`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md)
  reports text that it cannot read as a boolean** (hub item B-610). A
  column declared `boolean` that held “yes” and “no” came back all `NA`,
  with no warning and no error under `strict = TRUE`. Such a value is
  now named in the error, or in the warning that keeps the column as
  character under `strict = FALSE`, as for a number column. Text is read
  with the spellings that
  [`readr::parse_logical()`](https://readr.tidyverse.org/reference/parse_atomic.html)
  accepts, so “1”, “0”, “t” and “f” are read now, and “TRUE”, “FALSE”,
  “T”, “F”, “true”, “false”, “True” and “False” as before. metasalmonpy:
  B-609.

- **[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  names the column that a `search_fn` left out** (hub item B-612). An
  answer with no `source`, `ontology`, `label` or `iri` column stopped
  in [`order()`](https://rdrr.io/r/base/order.html) with “argument 3 is
  not a vector”. metasalmonpy: B-611.

- **`find_terms(NULL)` returns no rows, and a query of several values is
  refused by name** (hub item B-614). They stopped with “missing value
  where TRUE/FALSE needed” and “‘length = 2’ in coercion to
  ‘logical(1)’”. metasalmonpy: B-613.

- **[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  knows which `smn` and `gcdfo` terms exist** (hub item B-461).
  `https://w3id.org/smn/<name>` and
  `https://w3id.org/gcdfo/salmon#<name>` answer HTTP 200 for any name,
  so
  [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  cannot tell a term from an invented one. The README of this package
  showed `https://w3id.org/smn/SpawnerAbundance`, which does not exist.
  Validation now compares every selected semantic IRI with a list of the
  two vocabularies’ terms that ships with the package, and makes no
  request to do it. The list is built from smn 0.0.5, and from gcdfo
  0.0.9 with its main branch at commit `8dbc76e`. A package that passed
  before can now be refused:

  - An IRI in either vocabulary that names no term in the list is a
    warning, and an error under `require_iris = TRUE`. The message names
    the cell, the IRI and the version that the list was built from.
    [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
    and
    [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
    run strict validation, so they refuse it too.
  - Another spelling of a real term is treated the same: `http://` for
    `https://`, another letter case, `smn#Stock`,
    `gcdfo#ConservationUnit` for `gcdfo/salmon#ConservationUnit`, a
    trailing slash, a percent-encoded letter or the CURIE `smn:Stock`.
    The message gives the exact IRI to write. Where the term is retired,
    the message says so, and says where the term is now if the other
    vocabulary has it.
  - A term that its vocabulary has deprecated or removed is a warning in
    both modes.
  - Four fields are the exception to the three points above, because
    validation also holds them to the published vocabulary where it can
    be read (hub item B-48): a table’s `method_iri`, a `protocol_iri` or
    a `statistical_modifier_iri` in either vocabulary, and the
    `term_iri` of a code in a `sosa:usedProcedure` column. An IRI there
    that the vocabulary does not declare is an error in both modes, as
    it was before this change, whether the term is invented or retired.
    The message now ends with what the list says: the version of the
    list, that the term is retired, or the exact IRI to write. For a
    code it now gives the row’s number in `codes.csv`; it gave the row’s
    number among the codes of the procedure columns.
  - [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
    lists the first two in the `*_iri` fields that a `set_sdp_*()` call
    writes, with what validation says about each.

  The list is a snapshot. A term that a vocabulary gains after the list
  was built is refused until metasalmon ships a new list, and the
  message says so. The address of an ontology, of a version of it or of
  a path below its namespace, such as
  `https://w3id.org/smn/modules/01-entity-systematics`, is not compared.
  A reviewed-selections ledger or a `metadata/semantic_vocabulary.csv`
  that cannot be read is not compared, and a warning says so. The rules
  that ask whether a method or a statistical modifier is of the right
  type still read the published vocabulary from w3id.org, so validation
  as a whole still needs a network for a package that names one.
  [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  requests the same IRIs and writes the same report. Only its message
  for an IRI cell that is not UTF-8 is new (hub item B-522, below). The
  README, four vignettes and four examples now show
  `https://w3id.org/gcdfo/salmon#SpawnerAbundance`, a real term, where
  they showed one that does not exist.

  metasalmonpy makes the same change under B-462.

- [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  names the file, the row and the column of an IRI cell whose text is
  not UTF-8 (hub item B-522). It stopped with R’s own message, such as
  “input string 1 is invalid UTF-8”. That message names no file, and its
  number was not always the row of the file. Validation warns when it
  cannot read the ledger of reviewed selections or
  `metadata/semantic_vocabulary.csv` to compare them with the term
  lists, and for such a cell the warning has the same text. A row that
  selects nothing, such as a rejected row of the ledger, is not read for
  this. So such a cell there does not stop
  [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md),
  and strict validation (`require_iris = TRUE`) still refuses an
  invented `smn` or `gcdfo` term in an accepted row of that ledger.

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  no longer reports a success when the address of `smn` or `gcdfo`
  answers with something that is not the vocabulary** (hub item B-524).
  An address can answer HTTP 200 with the header of the ontology and no
  term, with a web page, or with the file of the other vocabulary.
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  kept such an answer as a vocabulary with no terms for the rest of the
  session. Its diagnostics said `status = "success"` and `count = 0`,
  and there was no warning, so a term that exists looked like an
  ontology gap. Such an answer is now a source that did not answer:
  `status = "error"`, the reason in `error`, and the usual warning that
  the lookup was incomplete. Nothing is kept, so the next search asks
  again. For `smn` this is the RDF/XML at `https://w3id.org/smn/`, which
  a search reads only when it cannot read the modules. A document is the
  vocabulary when it has at least one term in the namespace of the
  vocabulary and, if it declares an ontology, declares one in that
  namespace. The metasalmonpy half is B-525.

- [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  gives a term of `smn` the same roles when it reads `smn` from the file
  at its root (hub item B-527). A search reads that file only when it
  cannot read the modules of `smn`. The file was read by the reader of
  `gcdfo`, which takes most roles from statements that only `gcdfo`
  makes. On smn 0.0.5 it gave 18 of the 151 terms the roles that the
  modules give them, so a search with a `role` returned other terms than
  usual. A search for a variable did not find
  `smn:TotalLengthMeasurement`, for example. The file is now read by the
  reader of a pinned `smn` release, which gives 148 of the 151 terms the
  same roles. The other three are `smn:GeographicFeature`, which has no
  entity role there, and `smn:YearBasis` and `smn:AgeNotation`, which
  have a constraint role there. Four help texts are corrected with it.
  The FAQ, the vignette “Publishing Data Packages” and the `codes`
  argument of
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  say that a dictionary with a `categorical` column needs a code list.
  The FAQ example with several tables now passes one, uses the
  `table_id` `age_composition` in each place, and defines its
  dictionaries and its code lists. The help of
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  names two more things that it does not list: the `term_iri` of a code
  in a `sosa:usedProcedure` column that the published vocabulary
  refuses, and a `method_iri` or such a `term_iri` in a vocabulary that
  is neither `smn` nor `gcdfo`. The message about a contact of
  `dataset.csv` that `datapackage.json` does not carry names its
  columns, which are `contact_name`, `contact_email` and `contact_org`.
  The metasalmonpy half is B-528.

- **A key of `datapackage.json` is read by its whole name** (hub item
  B-526). R also answers for a longer name when only one name starts
  with the text, so `licenses` was read for `license`,
  `temporalCoverage` for `temporal` and `identifier` for `id`. A key
  that you add to `datapackage.json` no longer stands for another key:

  - [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md),
    for a package with no metadata CSVs, which is read from
    `datapackage.json` alone. An empty `licenses` gave a dataset with no
    row. A `licenses` entry with no `name`, `title` or `path` gave a
    license that was not text, or the text of a key such as `nameNote`.
    A `temporalCoverage` with a start and an end was read as the dates
    of the package, and so were `startDate` and `endDate` inside
    `temporal`. Such a package now has no license, or no temporal dates.
    A `temporalCoverage` written as text, such as `"1990/2020"`, stopped
    the read, and it is now not read. The other keys are read the same
    way: `titleX` is not the title, and a package with `resourcesX` and
    no `resources` has no tables. A `temporal` that is itself text still
    stops the read, and the message now says that `temporal` is not a
    JSON object.
  - `write_salmon_datapackage(overwrite = TRUE)`, where it keeps the
    keys that you added (hub item B-48, below). An old
    `datapackage.json` with an `identifier` and no `id` is not taken for
    the description of another dataset, so the keys that you added to
    it, such as `sources`, are kept. The warning about an entry of
    `resources` that is not a table also names an entry with
    `profileNote: "tabular-data-resource"`, and one with a `pathNote`
    that holds the path of a table.
  - [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md),
    where it compares `datapackage.json` with the metadata CSVs (hub
    item B-48, above). An entry of `resources` with
    `profileNote: "tabular-data-resource"` and no `profile` is not a
    table, so it is not reported as a table that `tables.csv` does not
    declare. A table entry with no `path` is reported, also when it has
    a `pathNote` that starts with `metadata/`.
  - [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md).
    It copied a `schemaNote` of a table, or a `resourcesNote`, under the
    real name when the real key was missing, and put the chosen term in
    the copy. A field with only a `nameNote` got the term of the column
    of that name. Such a key now stays as you wrote it.
  - [`set_sdp_dataset()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md).
    For a dataset with a contact and no creator, the entries of a
    `contributorsNote` in `datapackage.json` were also written as its
    `contributors`. Only the contact is written now.
  - [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
    and
    [`validate_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_observation_structures.md),
    where they check that `datapackage.json` declares the two
    observation-structure files. A package with observation structures
    was refused, in both modes, when another entry of `resources` had a
    key such as `pathNote` with the path of one of the two files. It now
    passes. A `datapackage.json` that declares the two files only under
    a longer name, such as `sdpNote` for `sdp` or
    `observationStructuresNote` for `observationStructures`, passed, and
    is now refused. Where `datapackage.json` has no `resources`,
    validation no longer reads the `route` of an entry of a
    `resourcesNote` as a route of the package.
  - [`write_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_observation_structures.md).
    It left out an entry of `resources` that you added, where the entry
    had a `pathNote` or a `nameNote` with the path or the name of one of
    the two files. Where `datapackage.json` had no `sdp`, it wrote the
    content of a `sdpNote` a second time, as `sdp`. Both now stay as you
    wrote them.
  - [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md).
    A `method_iriNote` or a `customNote` of a field was read as the
    method of the column, so the migration moved a method that the
    package does not bind. A `column_roleNote` of `measurement` made a
    column a measurement column, and the migration then stopped because
    that column had no method. An entry of `resources` with
    `nameNote: "sdp_methods"`, or with a `pathNote` of
    `metadata/methods.csv`, was removed, and a `customNote` of a field
    was written a second time, as `custom`. Such a key is now not read,
    and stays as you wrote it.

  metasalmonpy needs no change, because Python reads a key by its whole
  name.

- `write_salmon_datapackage(overwrite = TRUE)` keeps the declaration of
  the observation structures in `datapackage.json` (hub item B-48). It
  kept the files under `metadata/structure/` and dropped their
  declaration, so
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  then refused the package. A rewrite also repairs a package that lost
  the declaration this way. The rewrite now keeps the top-level keys
  that you added to `datapackage.json`, such as `sources`, unless
  `dataset.csv` has a value in a column of that name or the old file
  describes another dataset, which gives a warning. It keeps 15
  significant digits of a number in them, as the `set_sdp_*()` functions
  now do, which used to keep four decimal places. A `resources` entry
  that is not a table is still left out, now with a warning, because the
  SDP profile accepts only tables there. If the old `datapackage.json`
  cannot be read, a warning says that your additions are lost.
  `prune = TRUE` still removes everything.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  stops when two tables with different data would be written to one
  file** (hub item B-483). It puts a `file_name` outside `data/` into
  `data/` without its folder, so `2019/sites.csv` and `2020/sites.csv`
  both became `data/sites.csv`: the second table replaced the first, and
  both original files were deleted. The writer now stops before it
  writes anything and names the two tables. Give each table its own
  `file_name` under `data/`, such as `data/2019/sites.csv`, in the
  `table_meta` that you pass, or move the files and change `tables.csv`.
  Two tables can still share a file where both would write the same
  bytes to it, and strict validation no longer refuses the second one.
  metasalmonpy makes the same change under B-463.

- `set_sdp_column(required = )` refuses a value other than `TRUE` or
  `FALSE` (hub item B-483). It wrote `1` or `yes`, which
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  then read as not required. metasalmonpy makes the same change under
  B-463.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  no longer loses a table on macOS and Windows when file names differ
  only in case** (hub item B-484). Those systems ignore case by default.
  A `file_name` changed from `data/s1.csv` to `data/S1.csv` had the
  writer write the file and then delete it as one that is no longer
  declared, and two tables at `data/a.csv` and `data/A.csv` were written
  to one file. The first now keeps its data, and the second stops the
  writer before it writes anything, unless both tables hold the same
  data. If you wrote a package with two such names on macOS or Windows,
  check its data files, because validation can accept a package in which
  two tables became one. Where the file system respects case, the writer
  writes the same files as before. An old data file that the writer
  cannot delete is now named in a warning, where it said that the file
  was removed. metasalmonpy makes the same change under B-488.

- **`write_salmon_datapackage(overwrite = TRUE)` stops before a path
  that it chose itself replaces a file that `tables.csv` does not list**
  (hub item B-485). It writes `raw/s1.csv` as `data/s1.csv`, and a table
  with no `file_name` as `data/<table_id>.csv`. A file of your own at
  that path was replaced without a message. The writer now names the
  table and the file, and changes nothing. It still writes over a path
  that you give under `data/` yourself, and over a file that already
  holds the same data, and `prune` still deletes what you ask it to
  delete. A `file_name` column that is a factor no longer turns the path
  that the writer chose into a blank in `tables.csv`. metasalmonpy makes
  the same change under B-489, with those of B-486 and B-487.

- **`write_salmon_datapackage(prune = TRUE)` no longer empties the
  package when a `file_name` names a folder** (hub item B-486). With
  `data/s1/`, it deleted every file and then stopped, because it could
  not write the table. It now stops first, with `prune` and without it.
  A folder outside `data/`, such as `raw/s1/`, is refused too. It was
  written as the file `data/s1`. An absolute path or a `..` in the
  `tables.csv` on disk also no longer hides the other files that it
  lists, so a rewrite removes one that is no longer declared.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  no longer deletes the files of another package when a path has a `[`,
  `*` or `?` in it** (hub item B-490). R reads those characters as
  wildcards when it deletes a file. A rewrite of a package in a folder
  named `sites[1]` with `prune = TRUE` deleted the package in a folder
  named `sites1` beside it, and a table that moved from
  `data/catch[1].csv` to `data/catch1.csv` lost its data. Each function
  of metasalmon that deletes a file at a path you name now deletes that
  file only. metasalmonpy did not do this.

- **`write_salmon_datapackage(overwrite = TRUE)` no longer deletes the
  data file of a table that you list but give no data for** (hub item
  B-492). After you read a package of two tables, a call with the data
  of one and the unchanged `tables` deleted the file of the other, and
  the message said that it was no longer declared. A space in a
  `table_id`, or in the name of a resource, had the same effect. The
  file now stays, a message names it, and `datapackage.json` still
  describes the table. With no `file_name`, the table gets the path on
  disk. The writer stops, and changes nothing, in four cases:

  - Another table would be written over that file, unless both hold the
    same data.
  - The `file_name` of the table with no data is not that of its file.
  - The table has no file of its own, and its `file_name` is a file that
    another table has just left.
  - A new table has no data and no file, and the call would delete the
    file of a table that you no longer list. That can be one table with
    a new id.

  To remove a table, take its rows out of `tables`, the dictionary and
  `codes`. Where `tables.csv` on disk already lists two tables at one
  file, a call with the data of one of them still replaces it, and
  validation still warns about the other. `prune = TRUE` still deletes
  the file. metasalmonpy makes the same change under B-493.

- **Text that R marks as latin1 no longer gets into the wrong row** (hub
  item B-494). `read.csv(encoding = "latin1")` and
  `data.table::fread(encoding = "Latin-1")` give such text. Where a
  table had it,
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  could put the text of one row in another row of the CSV file, without
  an error. It did not happen in each write. The cause is that
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  uses more than one thread, so it can also happen where you call that
  function yourself. The package now writes with one thread. If you made
  a package from such data with an earlier version, write it again and
  compare. With an earlier version, convert the text with
  [`enc2utf8()`](https://rdrr.io/r/base/Encoding.html) before you write
  it. metasalmonpy does not have this fault.

- **`write_salmon_datapackage(prune = TRUE)` deletes the old files only
  when the new package is in place** (hub item B-494). It deleted them
  first. A full disk, or a path that the disk cannot hold, such as
  `data/b.csv/a.csv` beside `data/b.csv`, then left nothing. Now a
  failed write leaves the package as it was. The disk needs room for the
  old and the new package at the same time. A folder that you cannot
  change now stops the write. So does a disk that cannot rename a
  folder, which can happen where the package is a part of a Docker
  image. Write the package to a new folder there. Where the old package
  had a link to a file or folder outside it, `prune = TRUE` gave
  everybody permission to read and change that file or folder. Its
  permissions now stay as they are.

- `write_salmon_datapackage(prune = TRUE)` now names an old file or
  folder that it cannot move where the name is not valid UTF-8. It
  stopped with `input string 1 is invalid UTF-8` in place of the
  message.

- **A full disk no longer cuts the files of a package short** (hub item
  B-494). R only warns when the disk has no room for a file. So
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  could put empty files in the place of all files of a package, with or
  without `prune`, and report success. The functions that change the
  metadata of a package, write SSSOM or KNB files, or keep a downloaded
  ontology did the same with their files. Each file is now checked
  before it replaces the old one.
  [`edh_build_hnap_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_hnap_xml.md)
  and
  [`write_edh_xml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_edh_xml_from_sdp.md)
  still write their file directly. The files of a package are made in
  memory, because a full temporary folder cut them short without a
  warning. For that reason, `datapackage.json`, `README-review.txt` and
  the `metadata/eml-mapping.yml` that
  [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  updates now have the same line ends on Windows as on other systems.

- **`tables.csv` gives a folder the name that it has on disk, on macOS
  and Windows** (hub item B-495). Those systems take `data/Sub` and
  `data/sub` for one folder. A move from one to the other left the old
  name on disk and put the new one in `tables.csv`, so a copy of the
  package could not be read on Linux. The writer now keeps the name on
  disk of a folder under `data/`, and a message says so. With
  `prune = TRUE` no old folder stays, so the first table in `resources`
  with the folder gives its name.

- A space before or after a `table_id` or `dataset_id` in a dictionary
  that you build in memory no longer leaves the columns of the table out
  of `datapackage.json` (hub item B-487).
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  dropped them without a message, although a read and a rewrite of the
  same package listed them.

- **`write_salmon_datapackage(overwrite = TRUE)` no longer deletes a
  table whose path is only spelled differently than before** (hub item
  B-483). Where `tables.csv` had `data//sites.csv` and the new
  `file_name` was `data/sites.csv`, it wrote the file and then removed
  it as one that is no longer declared. metasalmonpy did not do this.

- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  no longer writes a `codes.csv` row for blank text (hub item B-48).
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) returns an
  empty text cell as `""`, which became a code with no value. A text
  column with only blank cells is now an `attribute`, not `categorical`.

- **A whole measured quantity is no longer offered as its own property**
  (hub item B-119). `find_terms(role = "property")` returned
  `gcdfo:SpawnerAbundance` first for “spawner abundance”, as
  `role = "variable"` does, so a seeded draft could carry one IRI in
  both `term_iri` and `property_iri`. The term is the whole quantity and
  the property is only the characteristic measured (hub question Q9,
  ruled 2026-12-23), so that search now returns `smn:Abundance` first.

  - A gcdfo term that descends from IAO’s “measurement datum” is a
    variable and not a property. smn’s terms keep the roles that the
    words in their names, types and parents give them, and the seven smn
    terms that descend from it are variables that way. The property
    search no longer offers a term that is only a variable, so it loses
    20 such gcdfo terms and 6 smn terms, for example
    `gcdfo:ObservedExploitationRate` and `smn:CatchAbundance`. smn’s
    length measurements, such as `smn:TotalLengthMeasurement`, still
    have both roles and are found for both.
  - Four gcdfo terms are both, because gcdfo uses them as the property
    of a status metric: `gcdfo:SpawnerAbundanceTrend`,
    `gcdfo:SpawnerAbundanceChange`, `gcdfo:SpawnerAbundancePercentile`
    and `gcdfo:RelativeSpawnerAbundance`. A property search still finds
    them. When the query names a count, a number, an abundance or
    spawners they rank lower, so “spawner abundance trend” leads with
    `smn:Abundance` and has the trend class second. For “trend”,
    “percent change” and “percentile” the class that the metric uses
    comes first.
  - The property search also leaves out ontology relations, such as
    `smn:catchYear` and `gcdfo:hasYearBasis`. The semantic review
    already refused one in every slot.
  - The variable search loses nothing and gains
    `gcdfo:MarineSurvivalIndex`.
  - `role_hints` for these gcdfo terms now reads `variable`, and
    `variable|property` for those four. gcdfo 0.0.9 marks
    `gcdfo:SpawnerAbundance` as a property, so the review refused it as
    a column’s term and accepted it as the property.

  **Check the drafted property of a catch, an escapement, recruits, a
  long-term trend, a rate or a survival.**
  `find_terms(role = "property")` now leads with an unrelated term,
  `smn:Life-HistoryCharacteristic`, for “catch”, “escapement”,
  “recruits”, “long-term trend”, “exploitation rate”, “mortality rate”
  and “survival”, and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  can draft it behind `REVIEW:`. For a catch, an escapement or recruits
  the right property is `smn:Abundance`, and for a long-term trend it is
  `gcdfo:SpawnerAbundanceTrend`. Each is lower in the same list. For an
  exploitation rate, a mortality rate or a survival, neither smn nor
  gcdfo has a property yet. With the default sources, “spawner count”
  itself leads with unrelated counts from ZOOMA, but a drafted spawner
  count still gets `smn:Abundance`, because the draft searches for
  “spawner abundance”. No shipped dictionary changes.

- **[`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
  leaves out an optional mapping column that no row fills** (hub item
  B-452). The SSSOM/TSV specification says “There SHOULD be no empty
  columns”, but the writer kept one, so the same mappings had different
  bytes and a different manifest hash when the input carried, say, an
  empty `predicate_modifier` or `comment` column. The four required
  columns are always written.

  - **Which bytes change.** Only a mapping set whose input has an
    optional column in which every cell is empty or missing. A set with
    no mappings keeps only the required columns, so its bytes change if
    it had any other. For those sets the `.sssom.tsv` file and its
    `sha256` in `mapping-sets.json` differ from what 0.6.3 and earlier
    wrote. Every other set is written byte for byte as before.
  - **Existing packages.** Nothing rewrites a package on disk.
    [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
    still accepts one that carries an empty column, and
    [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
    still reads the column from it. Writing that set again gives the new
    bytes and hash, and the column is gone when the new file is read.
  - metasalmonpy makes the same change under B-453, so for these sets
    the two packages write the same bytes. One difference is left: a
    numeric `NaN` in a set built in memory (hub item B-474).

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  and
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  say when a term is retired, and rank it last** (hub item B-503). A
  search for “Integrated Status Three Category” gave the retired
  `gcdfo:IntegratedStatusThreeCategory` first, with nothing to say so.
  Both now read `owl:deprecated` in smn and gcdfo. A retired term ranks
  below every current term, and its `definition` begins with
  `RETIRED TERM:` and gives the term that its vocabulary points to, if
  it points to one. Its `score` is 100 lower, so it is normally
  negative. No column is added. A match with a retired term alone no
  longer stops the search of the other sources, and
  [`apply_semantic_suggestions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_semantic_suggestions.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  do not write a retired term into a dictionary that nobody has
  reviewed.
  [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  writes the definition that the vocabulary gives, without the notice,
  so a retired term that has no definition is still reported as
  incomplete. A term that gcdfo writes as more than one node has the
  notice on each of its rows. metasalmonpy makes the same change under
  B-507.

- **[`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  reports the `https` form of a QUDT IRI.** QUDT names its terms with
  `http`, such as `http://qudt.org/vocab/unit/INDIV`. The `https`
  address opens the same page but is a different IRI, so a join on it
  finds nothing. It is a warning, also under `require_iris = TRUE`, and
  the message gives the IRI to write. The two starter dictionaries and
  the examples used the `https` form and are corrected. The scheme and
  the host are read in any letter case.
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  still accepts both forms. metasalmonpy makes the same change (hub
  items B-503 and B-507).

- A second test now keeps the examples to terms that exist. The test
  from B-461 reads the full smn and gcdfo addresses in the README, the
  vignettes, the code and the help pages. The new one also reads the
  short names, such as `gcdfo:SpawnerAbundance`, the shipped data files
  and the NuSEDS crosswalks.

- **[`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  no longer loses a part of a text that has a colon in it** (hub item
  B-629). The header of a mapping set is YAML. YAML reads the entry
  `- DFO: Pacific Region` in a list such as `creator_label` as the name
  `DFO` with the value `Pacific Region`. The call kept `Pacific Region`
  and said nothing. It did the same with `DFO: Pacific Region` on the
  line below `comment:`. The call now stops. The message names the file,
  the field and the name, and says to put the text in quotes, as in
  `- "DFO: Pacific Region"`. Release 0.6.3 read the entry `- Smith:` as
  the text `NULL`. It now stops the call with the same message.
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  stops in the same way.

  - Files that
    [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
    wrote have such text in quotes, and are read as before.
  - Release 0.6.3 and the releases before it lost the name this way. A
    mapping set that one of them read and wrote again has only the rest
    of the text, and validation does not find that. Compare the header
    with the file that you started from.
  - In YAML, a space and then `#` starts a comment. So
    `comment: See issue `[`#12`](https://github.com/salmon-data-mobilization/metasalmon/issues/12)
    without quotes is still read as `See issue`. Put such text in quotes
    too.

  metasalmonpy reads the entry of a list in full, and has the fault on
  the line below a field. B-630 has that half.

- **[`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  keeps a number in the metadata of a mapping set as the text that you
  wrote** (hub item B-475). The metadata block is YAML, and a value
  without quotes that looks like a number was read as a number. So
  `mapping_set_version: 1.10` became `1.1`, and `2026.10` became
  `2026.1`.
  [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
  then wrote the changed value to the `.sssom.tsv` file and to
  `mapping-sets.json`. In the same way, `yes`, `no`, `on`, `off`, `true`
  and `false` became `TRUE` or `FALSE`, `010` became `8` and `0x1F`
  became `31`. The single letters `y` and `n` became `TRUE` and `FALSE`
  too, also as `Y` and `N`, and `.inf` and `-.inf` became `Inf` and
  `-Inf`, also with capital letters or a plus sign, as `.Inf`, `-.INF`
  or `+.inf`. A value that starts with one of those six words and goes
  on with a letter such as `é` or `ë` became `TRUE` or `FALSE` too:
  `Noël Dupont` became `FALSE` and `Onésime` became `TRUE`. Each value
  now stays as it is written: in every slot, in a list of values, and in
  the name of a prefix in `curie_map`, so a prefix named `no`, `y` or
  `null` now works.

  - **Check the mapping sets that an earlier version wrote.** Nothing
    rewrites a file on disk, and a changed value is still valid, so
    validation does not find it. Look at each version, title, name or
    other value that was written without quotes and looks like a number,
    is one of those words, is `y` or `n`, is `.inf` in small or capital
    letters, with a sign or without, is `.nan`, `.NaN` or `.NAN`, or
    starts with one of the six words before a letter such as `é`, as
    `Noël Dupont` does. Where it was changed, the text that you wrote is
    no longer in the file: a word or a letter is now `TRUE` or `FALSE`
    there, and `.inf` is `Inf`. Correct the value by hand in a copy of
    the mapping set that keeps its file name. Then call
    `write_sdp_sssom(overwrite = TRUE)` one time with every mapping set
    of the package, and with that copy in place of the old set. This
    replaces the old file and gives `mapping-sets.json` the new
    `sha256`. A set that the call does not name leaves
    `mapping-sets.json`, and validation then no longer reads it (hub
    item B-589). A copy with another file name leaves the old file in
    `metadata/semantic/` beside the new one, so delete the old file.
  - `sssom_version: 1.10` without quotes was read as `1.1` and accepted.
    It is now refused. `sssom_version: 1.1` is read as before, with
    quotes and without.
  - A value such as `12345678901234567890` or `1,000`, which looks like
    a number and cannot be one in R, was refused as an empty value in a
    slot that holds one value. In a list with other values it became the
    text `NA`. It is now text in both places. `.nan` was refused as an
    empty value in the same way, and in a list with other values it
    became the text `NaN`. It is now text in both places.
  - `~`, `null`, `Null`, `NULL` and an empty value are still no value: a
    slot that has one of them is refused, and it is left out of a list
    of values. A value that starts with `~` or `null` and goes on with a
    letter such as `é`, for example `~étude` or `nullé`, was read as no
    value too. It is now text.
  - A list whose only item is `~`, `null` or empty stopped with the R
    message `missing value where TRUE/FALSE needed`. It now stops with
    the message for an empty value, which names the slot.
  - The value `<<` without quotes was read as `_yaml.merge_`. It is now
    `<<`. One fault is left: a value that starts with `<<` and goes on
    with a letter such as `é` is read as `<<`, also from a file that
    [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
    wrote, because the file has that value without quotes.
  - metasalmonpy read each of these values as text already, except that
    it also reads `~`, `null`, `Null` and `NULL` as text. For a set with
    `1.10`, `2026.10`, `yes`, `010`, `0x1F`, `1,000`, `Noël Dupont`,
    `~étude` or `<<` as a value, or with a prefix named `no` or `null`,
    the two packages now write the same bytes.

- **A package with a number such as 1.4748 is no longer refused** (hub
  item B-583).
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  writes a few numbers with 17 significant digits: 1.4748 as
  `1.4748000000000001`, and 427.7988 as `427.79880000000003`. It does so
  for 1 to 3 in 1,000 numbers that have four or more decimals, so a
  column of coordinates is the most likely to have one. Only the
  shortest text of a number was accepted in a data file. So
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  refused a package that
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  or
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  wrote, and said that the values are beyond exact numeric precision.
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  gave the whole column as text. This was so since 0.2.0.

  - A number is now accepted when the data file holds it with 15, 16 or
    17 significant digits. `1.4748000000000001` is read as 1.4748, and
    `0.10000000000000001` as 0.1.
  - A text that is not the number with 15, 16 or 17 digits is refused as
    before. `0.12345678901234567` is read as 0.12345678901234566, so its
    last digit is lost.
  - A whole number from 2^53 (9007199254740992) without an exponent is
    also refused as before, unless it is the one text that R writes for
    that number. Such a number can be a tag number, where each digit
    counts. For about 1 in 8,000 whole numbers of 22 or more digits,
    that one text is another one than before, because R read the old one
    wrongly. The old text is still accepted, as the number beside it.
    The last few whole numbers below a power of ten, such as
    `9999999999999998`, are refused without an exponent although R holds
    them exactly. `251479239496275140` is refused, because the number
    that R can hold there is 251479239496275136. The same number with an
    exponent, `2.5147923949627514e17`, is a measurement and is now
    accepted.
    [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
    writes 23 in 100 whole numbers between 2^53 and 10^22 without an
    exponent and with zeros in place of the last digits, as
    `160376127692445900`. So a column of such numbers can still be
    refused.
  - A number in a data file is now read back to the last digit. `readr`
    read 13 in 100 of the ratios that it wrote itself as a number that
    differs in the last digits: it wrote 15/13 as `1.1538461538461537`,
    and read that text as 1.1538461538461535. It also used only the
    first 18 digit characters of a plain number, so it read
    `0.000000035102254482` as 0.00000003510225448. So a number code with
    many digits, such as `94458879.69341129` or `0.000000035102254482`,
    now matches the same text in the data of an observation structure
    (hub item B-579).
  - With a decimal comma in `options(readr.default_locale = )`, a number
    column such as 1.5 and 2.25 was read as text, and the package was
    refused. The data files of a package always have a decimal point,
    and that option does not change how a number is read now.
  - Nothing changes in a package on disk, and you do not have to write a
    package again. A package that was refused for this reason is now
    valid as it is.
  - metasalmonpy 0.6.3 and earlier still refuse such a package.

- **The number 100000 is no longer refused in a column of an observation
  structure** (hub item B-477). R writes the number 100000 as `1e+05`.
  So where a `sosa:usedProcedure` column held numbers,
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  said that the code `1e+05` is not registered, although `codes.csv` had
  `100000`. Where the dictionary declared a column of the structure as
  `integer`, it said that the values do not match their `value_type`.
  This happened for a number that R writes shorter with an exponent,
  such as 100000, 3000000 or 0.0001.
  [`write_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_observation_structures.md),
  [`validate_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_observation_structures.md)
  and
  [`extract_sdp_observations()`](https://salmon-data-mobilization.github.io/metasalmon/reference/extract_sdp_observations.md)
  run the same checks. A number in the data is now compared as the plain
  number that you write in `codes.csv`, and a message shows it that way:
  `100000`, not `1e+05`.

  - The plain number is the shortest text that is read back as the same
    number, such as `0.005754`, `36.595167` or `94458879.69341129`. The
    data file can hold the number in another way: `1e+05` and `1e5` in
    the data match the code `100000`, `1e-04` matches `0.0001`,
    `9.93686068803072e-4` matches `0.000993686068803072`, and
    `1.4748000000000001` matches `1.4748`.
  - For a number from 10^16, the plain number is the one text without an
    exponent that a data file can hold for it. `1e23` in the data
    matches the code `100000000000000000000000`, and
    `9.0071992547409904e16` matches `90071992547409904`.
  - Write a number code in `codes.csv` without an exponent, without a
    zero at the end of its decimals, and with no more digits than the
    number needs. `1e5`, `100000.0` and `0.50` are refused as before,
    because the data has `100000` and `0.5`. `1.4748000000000001` is
    refused, because the data has `1.4748`.
  - **A code that `codes.csv` holds as `1e+05` or `1e-04` was accepted
    before, and is now refused.** R showed the number in the data that
    way, so in 0.6.3 this was the only spelling that matched the number
    100000 or 0.0001. Write `100000` or `0.0001`. Base R’s
    [`write.csv()`](https://rdrr.io/r/utils/write.table.html) makes that
    spelling from a column of numbers (`1e+05`, `3e+06`, `1e-04`,
    `1e+15`), so check a `codes.csv` that it wrote.
  - **Give `code_value` as text when
    [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
    writes `codes.csv`.** From a `code_value` column of numbers, it
    writes a code below 0.001 with an exponent (`1e-4`, `5e-5`,
    `9.99e-4`). It does the same for a code from 10^15 that ends in
    three or more zeros (`1e15`, `12e14`, `1e22`). It writes a few codes
    with 17 significant digits (`1.4748000000000001` for 1.4748). Each
    of these codes is then refused. Every other code from 0.001 and
    below 10^15 is written as a plain number, and is accepted. As text,
    such as `"0.0001"`, every code is written as you gave it.
  - [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
    takes the methods of a `sosa:usedProcedure` column from the
    `term_iri` of its codes. It reads a number in that column the same
    way, so it finds the methods of the codes `100000` and `200000`.
  - In a `number` column, two numbers that differ only after the 15th
    significant digit were taken for one. They are now two values, so a
    measure or an attribute that has both at one grain is refused as not
    invariant.
    [`extract_sdp_observations()`](https://salmon-data-mobilization.github.io/metasalmon/reference/extract_sdp_observations.md)
    returned such a number rounded to 15 significant digits, and now
    returns it as it is in the data.
  - With `options(OutDec = ",")`, the three functions refused each
    number with decimals in a `number` column of the structure.
    `options(scipen = )` changed which numbers they refused. No option
    of the R session changes the result now.
  - metasalmonpy accepted the codes `100000`, `3000000`, `0.0001` and
    `0.00005` already, and refuses `1e+05`, `1e5`, `100000.0` and `0.50`
    in the same way. For a whole number from 10^16 it shows each digit
    of the number that it holds, such as `99999999999999991611392` for
    10^23, where this package shows `100000000000000000000000`.

- [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  no longer stops on a dictionary that you read with
  [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html)
  or [`read.csv()`](https://rdrr.io/r/utils/read.table.html) when
  `constraint_iri` or `column_description` is blank in every row and
  each measurement column has a `term_iri` (hub item B-553). Those
  readers give such a column as logical, and the function stopped with
  `` Can't combine `..1` <logical> and `..2` <character> ``. Two of the
  three example dictionaries of this package have no constraint, so it
  stopped for them. It also stopped when every `column_description` was
  a number.

  - For the three example dictionaries, a data frame from either reader
    now gives the same `issues` and `missing_terms` as the path of the
    file. A frame can still differ where the reader changed a cell, such
    as a description of `2.50`, or where
    [`read.csv()`](https://rdrr.io/r/utils/read.table.html) gives a
    blank `value_type` or `column_role` as an empty text.
  - In `missing_terms`, a blank `column_name` now gives an empty
    `term_label`, and a blank `column_name` or `table_id` is an empty
    text in `notes`. Before, the path of a file gave `NA` as the
    `term_label` and the text `NA` in `notes`. metasalmonpy did not do
    this.

- **[`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  no longer proposes a parent for a new term** (hub item B-559). In
  `missing_terms`, each measurement column without a `term_iri` had
  `https://w3id.org/smn/TargetOrLimitRateOrAbundance` as its
  `suggested_parent_iri`, whatever the column measured, a water
  temperature included. A parent is a decision about meaning, and the
  owner of the ontology makes it. `suggested_parent_iri` is now blank in
  each row. The column keeps its place and its type, and
  [`deduplicate_proposed_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/deduplicate_proposed_terms.md)
  keeps the blank value.

  - **What to do.** If you know the parent of a term, write it into
    `suggested_parent_iri` yourself. If you do not, leave it blank, and
    the curator decides. A list of proposed terms that you saved from an
    earlier result still has that one parent in each row, so clear it
    there or write the right one.
  - [`render_ontology_term_request()`](https://salmon-data-mobilization.github.io/metasalmon/reference/render_ontology_term_request.md)
    does not change. It does not read the column, and each SMN or GCDFO
    request says “Curator decision required.” for the parent.
  - The same change for metasalmonpy is hub item B-560.

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  gives the whole definition of an `smn` term** (hub item B-508;
  metasalmonpy has the same change as B-509). The reader of the `smn`
  modules split a term at every semicolon, also at one inside a
  definition, and it ended a text at an escaped quote. So
  `smn:hasLifeHistory` and `smn:hasJuvenileFreshwaterResidenceDuration`
  lost the end of their definition, and `smn:hasJuvenileRearingHabitat`
  lost its quoted words. The search now returns the three in full. No
  other term and no role hint changes.

- **[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  checks the short names of an SSSOM mapping set** (hub item B-554). It
  compared only a full address in a mapping set with the list of `smn`
  and `gcdfo` terms, so `smn:NoSuchTerm` passed where
  `https://w3id.org/smn/NoSuchTerm` was refused. A short name (CURIE) is
  now read as the address that the `curie_map` of its set, or a built-in
  prefix of SSSOM, gives it: an invented term is a warning and an error
  under `require_iris = TRUE`, a retired term is a warning, and so is a
  `predicate_id` that SKOS does not have, such as
  `skos:totallySameMatch`. So a package that passed can now be refused
  under `require_iris = TRUE`. Correct the short name that the message
  shows, or the address of the prefix in `curie_map` where the message
  names the prefix. Then write every mapping set of the package again in
  one call,
  `write_sdp_sssom(path, mapping_sets = c("a.sssom.tsv", "b.sssom.tsv"), overwrite = TRUE)`:
  a set that the call does not name leaves `mapping-sets.json`, and
  validation no longer reads it. metasalmonpy has the same fault,
  recorded as hub item B-555.

- **The small NuSEDS sample no longer calls natural spawners
  natural-origin fish** (hub item B-530). In
  `inst/extdata/column_dictionary.csv`, `NATURAL_SPAWNERS_TOTAL` was
  described as natural-origin spawners and had the constraint
  `smn:NaturalOrigin`. NuSEDS counts natural spawners apart from
  artificial spawners such as hatchery broodstock, so the word says
  where a fish spawns, and not where it was born. The description says
  so now, and `constraint_iri` is blank. If you copied this row for your
  own data, check the same two cells.

## metasalmon 0.6.3

Joint patch with metasalmonpy 0.6.3. A reviewed “not a match” in SSSOM
(`predicate_modifier` `Not`) is validated as SSSOM defines it, the SDP
schema pin and vendored bundle move to `sdp-0.3.3`, so every
semantic-review `packet_id` changes, and metasalmon is licensed under CC
BY 4.0 with a `CITATION.cff`.

- metasalmon is now licensed under CC BY 4.0 (Creative Commons
  Attribution 4.0 International) instead of MIT. `LICENSE.md` holds the
  full text, and releases up to 0.6.2 stay available under MIT.

- `CITATION.cff` gives the title, author, abstract, keywords and licence
  that GitHub’s citation box and a Zenodo archive of a release read.

- **A reviewed “not a match” in SSSOM is validated as SSSOM defines it**
  (hub item B-450). psc-salmon-vocabularies can now publish a mapping
  row whose `predicate_modifier` is `Not`, which negates the predicate.
  [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  already read and kept the column, and
  [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
  already wrote it after `predicate_id` and `predicate_label`, but the
  validator and the IRI verifier did not treat it as a negation:

  - `predicate_modifier` must be empty or exactly `Not`, the one value
    of SSSOM’s `predicate_modifier_enum`. Any other value, such as `not`
    or `Yes`, is now refused.
  - A `Not` row is never a positive mapping. It may sit beside a
    `sssom:NoTermFound` row for the same subject and object source,
    which was refused as a contradiction.
  - `Not` on a `sssom:NoTermFound` row is now refused, because the SSSOM
    specification leaves its meaning unspecified.
  - One subject, predicate and object both asserted and negated is
    refused as a contradiction rather than reported as a duplicate. The
    same row twice is still a duplicate.
  - [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
    skips a `Not` row, as it skips a review-ledger row that was not
    accepted, so a rejected candidate that no longer resolves cannot
    fail verification. An IRI that a positive row also carries is still
    checked.

  Files without the column, and canonical bytes, are unchanged.
  metasalmonpy makes the same change under B-451.

- **The SDP schema pin and the vendored bundle move to the `sdp-0.3.3`
  release, together and byte for byte** (hub item B-443).
  `.ms_sdp_schema_pinned_base_url()` names the `sdp-0.3.3` tag
  (smn-data-pkg `466d3e8`, tagged 2026-11-24). The eight files the
  schema loader reads are re-vendored from that tag with
  `git cat-file blob`, and `inst/extdata/sdp-bundle-manifest.json` names
  the tag and each file’s SHA-256. Four of the eight change. In three,
  only the version string changes: the v0.3 profile’s `sdp:version`,
  `sdp.rules.yaml`’s `version` and the `spec_version` example in
  `dataset.schema.json`. The fourth, `tables.schema.json`, rewords the
  `method_iri` description to state the ruled vocabulary-graph check: a
  method IRI may reach a resource typed `sosa:Procedure` through zero or
  more `skos:broader` steps. Nothing a validator reads changes.
  `sdp-0.3.3` is a patch release, so the profile keeps its `v0.3` path,
  and a written `datapackage.json` carries the same profile, rules and
  schema URIs.

  - **metasalmon writes `sdp-0.3.3`.** A package written with a blank
    `spec_version` declares it in `metadata/dataset.csv` and in
    `datapackage.json`, and
    [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
    stamps it. A package written at `sdp-0.3.2` passes
    `validate_salmon_datapackage(require_iris = TRUE)` unchanged.
    Rewriting one prints the patch-release message, not a warning, and a
    new test holds both.
  - **One hint changes.**
    [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
    takes the hint for a bare placeholder in `tables.csv`’s `method_iri`
    from the new description.
  - **Semantic review packets record `sdp-0.3.3`.** A packet’s
    `pins.sdp_profile.version` is the vendored bundle’s version, so
    every `packet_id` changes. The conformance fixtures under
    `tests/testthat/fixtures/semantic-review/v1/` are regenerated with
    `scripts/build-semantic-review-fixtures.R`. Apart from the version,
    the packet ids and each packet’s `producer.version` (now `0.6.1`),
    nothing in them moved. metasalmonpy vendors the same tree, and takes
    the regenerated copy under hub item B-444 before either package is
    released.
  - **The Fraser coho gold standard declares `sdp-0.3.3`.** It is
    rebuilt with `data-raw/fraser_coho_gold_standard.R`, and its two
    version strings are the only bytes that moved.

## metasalmon 0.6.2

Joint patch with metasalmonpy 0.6.2. The Commons gap reader holds a
`mint_target: profile` gap as `profile-target`.

- The Commons gap reader accepts `mint_target: profile` and holds the
  row as `profile-target`, so it does not produce a term request or
  prevent other gaps from being routed.

## metasalmon 0.6.1

Joint patch with metasalmonpy 0.6.1.
[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
reports unsupported sources without hiding supported hits. Measurement
names such as `fish_length_in_metres` now produce the same variable and
unit queries in both packages.

- When raw units in a `Value` column’s paired `Unit` column tie for most
  frequent,
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  searches for the first by Unicode codepoint order, as metasalmonpy
  does. The choice no longer depends on the session locale (B-449).

- **The Fraser coho gold standard ships as a complete Salmon Data
  Package** (hub stream S12).
  `system.file("extdata", "nuseds-fraser-coho-2023-2024-sdp", package = "metasalmon")`
  is the 173-row NuSEDS example with its own `dataset.csv`,
  `tables.csv`, `column_dictionary.csv` and `codes.csv` (`dataset_id`
  `fraser-coho-2023-2024`), and it passes both
  `validate_salmon_datapackage(require_iris = TRUE)` and the
  specification’s `scripts/validate_package.py` with no issues. Until
  now the gold standard was a CSV and a starter dictionary, and the only
  complete metadata in `extdata` belonged to the 30-row sample.
  metasalmonpy does not ship the gold standard yet: it ships only the
  30-row sample, and the port is owed (parity-deviations row 46; the
  roadmap’s release index records why it is deferred).

  - **It is built by the package’s own functions, and rebuilt by a
    test.** `data-raw/fraser_coho_gold_standard.R` runs
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
    fills the text with the `set_sdp_*()` setters from the NuSEDS data
    dictionary, and decides every semantic slot through
    [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
    -\>
    [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    -\>
    [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
    /
    [`reject_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
    -\>
    [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md),
    stopping if the flow discovers a slot it has not decided. Its search
    is a stub that returns the reviewed vocabulary, so the build is
    offline and deterministic;
    `tests/testthat/test-fraser-coho-gold-standard.R` checks the shipped
    package under strict validation everywhere, and wherever `data-raw/`
    exists rebuilds it and compares every byte.
  - **What it annotates.** The spawner count’s variable, property,
    entity and unit; the table’s observation unit; the estimate-method
    and estimate-classification columns and ten of their fourteen codes,
    from `gcdfo`; and `ANALYSIS_YR`, `WATERBODY` and `SPECIES`, from
    `smn` and Darwin Core. The unit is QUDT’s own
    `http://qudt.org/vocab/unit/INDIV`.
  - **What it leaves blank, and says why.** A NuSEDS sub-district, a run
    timing, an estimate stage and a watershed code have no released
    term; the script records the reason for every blank slot. Five
    choices are open decisions, held in one place in the script
    (`pending_decisions`): the spawner count’s `property_iri` (hub
    question Q9, shipped with its recommended answer because strict
    validation will not leave it blank), the external taxonomy for
    `Coho`, a term for `RUN_TYPE` (hub question Q-61), a term for the
    estimate method `Combined Methods`, and the dataset’s creator,
    contact and licence.

- **The 173-row starter dictionary,
  `inst/extdata/nuseds-fraser-coho-2023-2024-column_dictionary.csv`,
  takes the gold standard’s text for every column** (hub stream S12).
  That corrects three descriptions against the NuSEDS data dictionary.
  `AREA` is labelled *Sub-district* and gives the NuSEDS definition,
  where 0.6.0’s correction (B-401) said only “NuSEDS sub-district code”.
  `POPULATION` is named by sub-district, not by “local watershed
  context”. `NATURAL_ADULT_SPAWNERS` counts *natural* spawners, which
  NuSEDS sets against artificial spawners such as broodstock, not
  natural-origin fish. Its six coded columns are now `categorical`, its
  two whole-number columns `integer`, and its columns in the
  specification’s order, so a package built the way
  `example-data-README.md` describes no longer carries `codes.csv` rows
  for columns its dictionary calls `attribute`, which the
  specification’s validator rejects. Its one annotated row keeps its
  IRIs. The 30-row sample dictionary keeps 0.6.0’s `AREA` row, which
  metasalmonpy’s copy matches byte for byte (B-402); metasalmonpy ships
  no 173-row starter (parity-deviations row 46).

- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md)
  now read a unit named at the end of a measurement column’s name (hub
  item B-440). A column such as `fish_length_mm`, `fish_weight_g` or
  `depth_m` now searches for millimetre, gram or metre. Before this
  change, a numeric column whose name mentioned fish was taken for a
  count, so it searched for a count variable and seeded the QUDT `COUNT`
  unit, and `depth_m` got no unit. A column that names a length, weight,
  depth or other physical quantity is no longer searched as a count
  unless its name also says count or number. A one-letter `m` or `g` is
  read as a unit only beside a length or mass word, because `spawners_m`
  can mean males. A compound unit such as `mercury_mg/kg`,
  `mercury_mg_kg` or `eggs_per_kg` is not read, because its last token
  is only the denominator of a ratio. The unit token is also left out of
  the variable search query, so `fish_length_mm` searches for
  `fish length`. The unit IRI is still written as a `REVIEW:` draft for
  you to confirm.

- Dataset temporal coverage now ignores administrative date columns (hub
  item B-440). Columns that record when a row was processed, entered,
  created, modified, loaded, received or checked (`process_date`,
  `CREATED_DTT`, `DateModified`, `data_entry_date`) no longer set
  `temporal_start` or `temporal_end`. Before this change, a 2017
  processing date set `temporal_end` for a survey that ended in 1999. A
  qualified entry date such as `river_entry_date` still counts as an
  observation. If every date column is administrative, the coverage
  fields stay blank for you to fill in.

- `dataset.csv` now gets a `REVIEW REQUIRED:` note in `spatial_extent`
  when every longitude is positive and the extent lies in the mirror
  image of the North American salmon range (longitude 50 to 180,
  latitude 30 to 75), where a missing minus sign is likely (hub item
  B-440). The note keeps the inferred extent and never changes its sign,
  because the same numbers are correct for data from Japan or the
  Russian Far East. Strict validation refuses the note until you replace
  it with the confirmed extent. metasalmonpy 0.6.1 makes the same three
  changes (B-441, its pull request 120).

- Unknown
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  source names now produce `unsupported` diagnostics and an
  incomplete-lookup warning instead of a successful empty search,
  including when a local match short-circuits other supported sources.
  Supported results are retained and mixed unsupported results are not
  cached. A successful OLS response with no matches now keeps the
  canonical empty result instead of failing during result assembly.
  Mirrored diagnostic behaviour with metasalmonpy.

- Accept the canonical SEMAPV `AgentBasedMatching` justification in
  SSSOM readers and writers. Unknown justifications remain invalid; this
  does not accept or review a mapping. Mirrored with metasalmonpy.

- The hub client’s concurrency cap holds again where `mkdir` is the Rust
  coreutils, as on Ubuntu 26.04 and the hosted CI runners built from it
  (hub item B-445). Up to version 0.10.0 that `mkdir` reports success
  when it loses a race to create a directory. So two `hub claim` calls
  made at the same moment by one agent could both take the local claim
  lock, and both claims landed against a `max_concurrent_claims` of one.
  The lock now belongs to the process that creates its pid file, which
  the shell does with an exclusive open, and the break lock is such a
  file too. What `mkdir` reports no longer decides who holds either
  lock. This changes only the client in `scripts/`, not the package.

- `hub claim` asks `origin` for the item’s state again once its claim
  push has landed, and releases the claim and exits with the
  lost-the-race code if the item has left `ready` in the meantime. That
  is the client’s half of `HUB.md` § *Orchestrated work*, where a
  session dispatching workers inside itself claims for them by
  committing `state: claimed` to `main` and then reads the locks
  repository, so an independent session’s claim can no longer slip
  between the two. This changes only the client in `scripts/`, not the
  package.

## metasalmon 0.6.0

Roadmap S16 step 1, released together with metasalmonpy 0.6.0. **Model
judgement now runs outside the package.**
[`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
writes the shortlists a harness judges, and
[`ingest_semantic_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ingest_semantic_assessments.md)
reads its answers back through the same validators, so a semantic review
needs no API key and no model call from R. The packet’s schema,
instructions and conformance fixtures are one contract, shared byte for
byte with metasalmonpy. The in-package model call (`llm_assess = TRUE`,
the eleven `llm_*` arguments and
[`chat_decomposition()`](https://salmon-data-mobilization.github.io/metasalmon/reference/chat_decomposition.md))
is deprecated and is removed in 0.7.0. A term search can also be pinned
to one smn or gcdfo release, and its result records the release it read
(tern ECOSYSTEM M-12). Four breaking changes come first. Where an entry
below says a Python port is owed, it describes the state when the entry
was written; `knowledge/parity-deviations.md` records what is still
open.

### Breaking changes

- **The Theme A benchmark now has offline `replay` and replay-to-replay
  `compare` modes only** (hub item B-328, S16 step 2). The live
  provider, capture, cohort gate, and promotion paths and the separate
  `scripts/llm-sanity-check.R` smoke tool have been removed. The six
  recorded synthetic cases still pass their required, allowed, and
  forbidden oracles; the same oracles now score outputs produced by
  [`ingest_semantic_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ingest_semantic_assessments.md)
  in conformance tests. The Foundry Q23 pilot can still reproduce the
  offline replay. B-80’s requested live captures and B-226’s
  request-builder repair retire with the deleted path, without claiming
  that the captures or repair happened. metasalmonpy’s replay-side
  register update is tracked separately as B-332.

- **A custom ontology URL no longer implicitly falls back to smn**
  (B-333).
  [`fetch_salmon_ontology()`](https://salmon-data-mobilization.github.io/metasalmon/reference/fetch_salmon_ontology.md)
  keeps its public fallback default `c("https://w3id.org/smn")`, but
  uses that implicit fallback only for the default
  `url = "https://w3id.org/smn/"`. A custom URL that fails now errors
  unless its caller explicitly supplies fallback URLs or it has an
  eligible matching cache. It previously could return smn’s body for
  another ontology. Named fallbacks are tried as before; explicit `NULL`
  and [`character()`](https://rdrr.io/r/base/character.html) name none.
  The package’s own callers already name their fallbacks. metasalmonpy
  0.6.0 makes the same change (B-334, its pull request 75).

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  searches the sources a role calls for when you name a role and no
  sources** (hub item B-420; ruled by Brett on 2026-09-26,
  `knowledge/questions.md` Q70: R moves). `sources` now defaults to
  `NULL`, which means `sources_for_role(role)`, as it already did in
  metasalmonpy and as
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  already resolved an omitted list here. So
  `find_terms("kilogram", role = "unit")` searches QUDT, NVS and OLS,
  where it searched smn, gcdfo, OLS and NVS whatever the role, and a
  direct unit search now reaches QUDT. A call with no role searches the
  same four sources as before, and a vector you name is still a strict
  allowlist. An explicit `sources = NULL` now means the same as leaving
  the argument out; pass
  [`character()`](https://rdrr.io/r/base/character.html) to search
  nothing. The documentation described both behaviours, one under `role`
  and one under `sources`, and now describes one. Pinned by
  `tests/testthat/test-find-terms-sources.R`, which stubs every source
  and failed before the change.

- **A package’s ownership sentinel is now `.sdp-package`, holding the
  line `sdp-owned`, and `.metasalmon-package` is no longer written or
  recognised** (hub item B-113; ruled by Brett 2026-08-24,
  `knowledge/questions.md` Q14).
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md),
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  through it, now mark a package directory with one sentinel shared with
  metasalmonpy rather than a file named after this implementation,
  because what owns the directory is the SDP tooling and not one
  language’s copy of it. The name and content line are recorded in
  `knowledge/parity-deviations.md` row 51. For a directory you already
  have:

  - **A package that still has its SDP metadata needs nothing.** The
    `overwrite = TRUE` check recognises it by its `metadata/` CSVs, as
    it always has, and the next write adds `.sdp-package`.
  - **A directory whose only sign of being a package is
    `.metasalmon-package` is no longer replaced.** `overwrite = TRUE`
    now stops with *“Refusing to overwrite non-metasalmon directory”*.
    If it is a package you mean to rewrite, rename that file to
    `.sdp-package`; otherwise write to a new directory.
  - **An existing `.metasalmon-package` is left where it is.** A rewrite
    no longer manages it, so it survives unless `prune = TRUE` empties
    the directory. Nothing reads it any more, and you can delete it.

  metasalmonpy writes `.metasalmonpy-package` until its half of the
  change lands (hub item B-127). This package still recognises a package
  metasalmonpy wrote by its SDP metadata, so nothing is refused in the
  meantime, but a package written by both carries both files until then.

  **Update (2026-10-06, development branches):** The matching Python
  change landed in metasalmonpy [pull request
  65](https://github.com/salmon-data-mobilization/metasalmonpy/pull/65)
  (B-127, `3ebb3cf`). Both development branches now use `.sdp-package`
  containing `sdp-owned` followed by a newline as their shared ownership
  sentinel. The preceding pending note records the state when the R
  change was introduced. Existing SDP metadata still establishes
  ownership; neither old per-language sentinel is read as an ownership
  fallback or managed by a rewrite, except that `prune = TRUE` can empty
  the directory. No automatic sentinel migration is performed.

### Added

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  and
  [`fetch_salmon_ontology()`](https://salmon-data-mobilization.github.io/metasalmon/reference/fetch_salmon_ontology.md)
  read a pinned release of smn or gcdfo** (tern ECOSYSTEM M-12).
  `find_terms(release = c(smn = "0.0.3"))` searches that release instead
  of the latest ontology. The release is downloaded once per session
  from its version IRI and checked against its `MANIFEST.sha256` when it
  has one; `snapshot_dir = c(smn = "<dir>")` reads a local copy of the
  release directory instead. The result’s `"ontology_release"` attribute
  records what was searched: the version, the declared `owl:versionIRI`,
  the file, its SHA-256 and whether a manifest verified it.
  `fetch_salmon_ontology(release = "0.0.3")` returns the release file
  `accept` prefers, cached under `cache_dir/releases/`. A pin never
  falls back to the latest ontology: a release that cannot be read, or
  does not match its manifest, is an error. A pinned smn release is read
  from its RDF/XML, and its terms get the role hints the module reader
  gives them, except an entity hint that comes only from membership of
  the `01-entity-systematics` module. metasalmonpy does the same.

- [`capture_catalogue_query()`](https://salmon-data-mobilization.github.io/metasalmon/reference/capture_catalogue_query.md)
  captures bounded public KNB/DataONE metadata pages and a
  checksum-bearing query receipt, with explicit record/page/byte limits,
  stable-count and duplicate-PID checks, and preserved incomplete
  evidence on failure. It uses existing production endpoint
  configuration, does not fetch source objects or accept semantics, and
  is an interim helper rather than the full DatasetReceipt/source-fetch
  interface. Its bounded public streaming transport requires the already
  imported httr2 \>= 1.2.0.

- **[`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  checks every selected HTTP semantic IRI in a Salmon Data Package with
  bounded retries** (hub item B-130, S13 requirement 3). It includes
  reviewed SSSOM mappings, preserves exact identifiers and writes a
  C-sorted per-IRI CSV to
  `reproducibility/provenance/semantic-iri-dereference.csv` before
  reporting *all* failed IRIs. Publication workflows can checksum that
  CSV. The check confirms HTTP resolution; it does not judge whether a
  term is suitable. Vector condition messages stay in one redacted
  failure row so they cannot interrupt the remaining IRI checks or
  prevent the complete report. Default GETs stop after complete final
  headers and discard body bytes, with a 30-second timeout across
  connection and redirects. `curl` is declared directly in Imports; it
  was already installed as httr2’s transport dependency.

- `detect_semantic_term_gaps(commons_gaps = "gaps.json")` reads the
  commons `okf-check.py --gaps` export (B-278), retaining lifecycle,
  source order, repeated concepts and draft provenance. Commons-specific
  request rendering preserves declared targets and unresolved holds;
  only open, unheld SMN/GCDFO rows reach
  `submit_term_request_issues(dry_run = TRUE)`. It selects no term IRI,
  definition or type. Existing SDP input and result columns are
  unchanged. The matching Python behavior and shared fixtures remain
  owed under B-279.

- The repository site builder accepts repeatable `--article=NAME` and
  `--reference=TOPIC` selectors for existing pages (hub B-430). It
  updates their HTML, Markdown companions and derived indexes without
  rebuilding unrelated pages, while retaining the recorded-toolchain and
  publication checks. New pages and site-wide changes still require a
  full build.

- A dedicated semantic-review walkthrough covers the R review queue,
  accept and reject decisions, metadata setters and the optional
  decomposition dialogue. `tidyr` is now declared in Suggests for the
  tidy-data guide’s `pivot_longer()` examples (hub B-129).

- **Model judgement runs outside the package:
  [`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
  writes a review packet for a harness to judge and
  [`ingest_semantic_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ingest_semantic_assessments.md)
  reads its assessments back** (hub item B-326, step 1 of stream S16;
  ruled by Brett on 2026-09-25, hub Q67, with every recommendation of
  the S16 execplan’s section 10 taken the same day). The in-package
  model call is deprecated below; this is its replacement, and the seam
  is a file because a harness cannot hand an R closure to a package
  process it did not start.

  - **The packet** is a deterministic JSON file,
    `review/semantic-review-packet.json`, holding what the package
    already computes for a review: every slot that still needs a
    decision (for a package path, exactly the queue
    [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    shows, re-retrieved at depth `top_n`, plus the blank slots discovery
    recovers because retrieval found nothing for them at creation), each
    slot’s ranked candidates by index with the evidence the validators
    read (label, IRI, source, ontology, native type, role hints, term
    type, resource kind, type IRIs, definition and scores), the
    measurement bundles with their current slots, the scored excerpts
    from the caller’s context documents, the review instructions, the
    decision vocabulary and the 30-column assessment schema with an
    owner and a requiredness per column. Its `packet_id` is the SHA-256
    of its canonical bytes with `packet_id` and `producer` removed, so
    the same packet built by metasalmon and metasalmonpy has the same
    id, and the id is an integrity check at ingest. Every ordering is
    C-collated and the emitter renders the bytes Python’s
    `json.dumps(indent = 2, ensure_ascii = False)` renders, with numbers
    by value (a whole number as an integer literal, anything else
    through the shared number-token formatter), so the bar the execplan
    sets – byte identity across the two languages except the `producer`
    member – is met on the shared fixtures. Nothing pins an ontology
    today, and the packet says so (`pins.ontologies.pinned = false`)
    rather than pretending; it records the sources searched, the sources
    that failed, the vendored SDP profile version, the ranking identity
    and the retrieval depth, source policy and code scope the ingester
    needs to widen a shortlist.
  - **The assessment file** is the frozen 30-column row, one per target,
    written by the harness with a CSV library, plus a one-line sidecar
    `<csv>.packet-id` naming the packet it judged (the row has nowhere
    to carry it; `packet_id =` names it instead). The ingester validates
    each row in a fixed order – a harness-declared error, the decision
    vocabulary and its alias, a confidence in \[0, 1\] with no clamping,
    the index cleared on a non-accept before any range check, **an
    accept whose echoed IRI the packet did not offer is an error and is
    never applied**, an accept without an index or with an out-of-range
    one downgraded to review, a fractional index refused, an echo naming
    a different candidate an error, an accept carrying a new-term field
    an error, a retry without a query downgraded – and continues past a
    bad row. A file-level problem aborts with nothing written, under a
    stable code carried as the condition’s `code` field:
    `packet_version`, `packet_integrity`, `packet_unbound`,
    `packet_mismatch`, `header`, `unknown_target`, `duplicate_target`,
    `provenance`, `no_pass_2`. Package-owned columns are overwritten
    with one warning naming them.
  - **A retry is a second harness pass.** A `retry_search` with a usable
    query is retrieved inside the package under the packet’s source
    policy and depth (the only network the ingester reaches, through
    `search_fn`), and when it widens the shortlist a continuation packet
    (`review/semantic-review-packet-pass-2.json`) is written carrying
    the widened shortlist, every slot’s pass-1 row and every bundle’s
    pass-1 findings; nothing from that target is merged or escalated
    until the harness has answered it, and a `retry_search` answered at
    pass 2 is final. A duplicate query keeps its existing reason; an
    identifier-like query gets the new reason `identifier_like_query`,
    since there is no model call to replace it. **A rejected shortlist
    earns no second pass**: a final `reject_shortlist` escalates at once
    to `request_new_term`, which is metasalmonpy’s rule and the one
    B-361 made R’s.
  - **The bundle validators run at every ingest**, rebuilt from the
    packet, so the deterministic layer protects the record whatever the
    harness says: accepting the fork-length method for `catch_count`
    still fails through `SEM_METHOD_EVIDENCE_REQUIRED`, accepting
    `CatchContext` beside `CatchAbundance` still raises
    `SEM_REDUNDANT_CATCH_CONTEXT`, and the Theme A cases pass their
    recorded oracles through the ingester and the prefill step. Findings
    only grow across passes.
  - **Persistence is one atomic set** after the containment check:
    `review/semantic-llm-assessments.csv` (the record; numbers through
    the shared formatter, logicals as `TRUE`/`FALSE`, NA empty),
    `review/semantic-validator-findings.csv`, the pass-2 packet when
    owed, and, for a package path, the rows of
    `semantic_suggestions.csv` for the targets whose slots are still
    undecided – decisions, decision reasons and hand-picked rows are
    preserved, and a slot decided between build and ingest keeps its
    rows. The ingester never touches the metadata CSVs: applying a
    choice stays
    [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    -\>
    [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
    -\>
    [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md),
    and
    [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    now shows the harness’s judgement. **No unredacted copy of harness
    text survives**: every harness-owned free-text value goes through
    `.ms_redact_secrets()` at capture, the ingester never copies a
    harness file into `review/`, and a file the harness wrote at the
    packet’s default location is replaced with its redacted form after a
    successful ingest, with a warning. `prune = TRUE` now warns about a
    record under `review/` as it does about recorded decisions.
  - **`semantic_llm_assessments(path)` reads the persisted record**,
    typed as the 30-column row with the findings attached as
    `semantic_validator_findings`, where it returned `NULL` for every
    path before.
    [`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
    and the accessors work unchanged on the dictionary the ingester
    returns.
  - **The contract is shared with metasalmonpy** (hub item B-327 is its
    half): the packet schema
    (`inst/extdata/semantic-review/semantic-review-packet-v1.schema.json`),
    the instructions file (`semantic-review-instructions-v1.txt`,
    carrying the bundle prompt’s judgement policy verbatim, so it
    inherits surface 2 of the role contract) and the conformance
    fixtures under `tests/testthat/fixtures/semantic-review/v1/` – a
    manifest of SHA-256s, the fake search responses, and per case the
    builder input, the golden packet, the harness file with its sidecar,
    and the expected record, findings, suggestions and status, with the
    pass-2 files where a case retries, the error code of every reject
    variant, and the Theme A cases with their expected oracle events. A
    sentinel proves no model-provider entry point is reachable from
    either function and that the network is reached only through
    `search_fn`, once per distinct query, role and source set.

- **[`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  produces the reviewed semantic closure, which metasalmon has validated
  in three places and written in none** (backlog
  [\#116](https://github.com/salmon-data-mobilization/metasalmon/issues/116),
  hub item B-116).
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  and
  [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
  both require `metadata/semantic_vocabulary.csv` and
  `reviewed_semantic_selections.csv`, and the symptom of the hole was
  that a user who did everything the vignette said got
  *“metadata/semantic_vocabulary.csv does not exist”* with nowhere to
  go. One exported call now reads the package and writes both files:

  - **Both canonical sets are derived, not transcribed.** The two
    legitimately differ – a table’s `observation_unit_iri` is a review
    target and not a measurement vocabulary term, and a code-resolved
    `sosa:usedProcedure` is a measurement term and not a review target –
    so neither can be reasoned from the other, and both come back on the
    result as `measurement_iris` and `review_targets`. In the shipped
    Fraser coho example the ledger has five rows and the vocabulary
    four.
  - **Evidence is resolved through the existing search path.** Each
    IRI’s `label`, `definition`, `source`, `ontology`, `resource_kind`
    and `type_iris` come from
    [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md),
    re-running the query recorded in `semantic_suggestions.csv` or,
    failing that, the IRI’s own local name split back into words
    (`SpawnerAbundance` -\> `"spawner abundance"`). No LLM is involved
    and there is no argument that would enable one.
  - **`evidence` accepts the rows no search can fill.** QUDT is not a
    searchable source, so a unit row is hand-authored; `native_type` and
    `source_url` describe the ontology artifact rather than the term and
    are derived from the resolved source; `confidence` and
    `review_rationale` are human judgements, read from a recorded
    `decision_reason` where
    [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
    left one and otherwise written as a `REVIEW REQUIRED:` marker with a
    warning naming each target. Supplied values win field by field, so
    one row may correct one field.
  - **Every digest is computed.** Each row’s `reviewed_snapshot_sha256`,
    and both file digests in `metadata/eml-mapping.yml` – edited in
    place, line by line, so the sidecar’s own instructions are not
    deleted by a YAML round trip. A user never hand-writes a SHA-256
    into a CSV again.
  - **An unresolvable IRI is a gap, not an abort** (ruled 2026-09-12).
    It is returned as `gaps`, in the shape
    [`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
    returns plus an `unresolved_iri` column, so it feeds
    [`render_ontology_term_request()`](https://salmon-data-mobilization.github.io/metasalmon/reference/render_ontology_term_request.md)
    and
    [`submit_term_request_issues()`](https://salmon-data-mobilization.github.io/metasalmon/reference/submit_term_request_issues.md)
    directly; both files are still written without that row. The
    omission is not silent, because
    [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
    then names the same IRI as missing from the vocabulary.
  - **And a gap is a claim, so only one of the three ways a row can go
    unwritten makes one.** A gap row asserts that a term is absent from
    the searched vocabularies, which is what the term-request pipeline
    acts on, so the two outcomes that do not establish absence are
    reported separately. A **lookup that did not answer** – a search
    that threw, or a
    [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
    result whose `"diagnostics"` attribute names a failed source –
    **aborts before anything is written**, naming each IRI and the
    sources that were silent;
    [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
    already warns that such a result is unknown rather than an ontology
    gap, and this obeys it. A **term that was found with a required
    field blank**, such as a class with no definition, comes back in a
    new `incomplete` element naming the field and the slot, with a
    warning that says it is not a gap; the remaining rows are still
    written.
  - **The two files and the sidecar digest install as one set, and no
    write follows a link.** All three are rendered to bytes and
    installed through the package’s existing
    `.ms_sdp_extension_atomic_write_set()`, which stages each as a
    sibling, renames them in, and rolls all three back if any install
    fails – so a failure can no longer leave a replaced CSV beside its
    previous `sha256`. The package root, every intermediate directory
    component and each final entry are refused when they are a symlink,
    which matters because an SDP received from a collaborator can point
    any of the three names at a file outside the package and have this
    function truncate it. Hard links are not detected, because base R
    exposes no link count, and are closed by the same install path
    rather than by a check: the bytes go to a fresh inode and a rename
    replaces the directory entry, so nothing here ever opens the
    destination.

  `scripts/build-fraser-coho-knb-rehearsal.R` reached into
  `metasalmon:::` at three sites for exactly the things this function
  now returns, and reaches into none. The two stages are swapped so the
  EML sidecar is written first and the producer pins its digests, which
  removes the script’s last hand-computed file digest as well.

### Deprecated

- **`llm_assess = TRUE`, the eleven `llm_*` arguments and
  [`chat_decomposition()`](https://salmon-data-mobilization.github.io/metasalmon/reference/chat_decomposition.md)
  are deprecated, and are removed in metasalmon 0.7.0** (hub item B-326,
  S16 execplan section 6; ruled by Brett on 2026-09-25, hub Q67). Model
  judgement now runs in the caller’s own harness against a review
  packet, through
  [`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
  and
  [`ingest_semantic_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ingest_semantic_assessments.md)
  (see *Added*).
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md),
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md),
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  warn once per top-level call whenever `llm_assess = TRUE` or any
  `llm_*` argument is supplied. Each entry point detects that with
  [`missing()`](https://rdrr.io/r/base/missing.html), so an argument
  passed explicitly at its default warns too, and the calls the four
  make to one another do not warn again: a nested chain warns once,
  naming the outermost entry point, even when `seed_semantics = FALSE`
  leaves the options unused.
  [`chat_decomposition()`](https://salmon-data-mobilization.github.io/metasalmon/reference/chat_decomposition.md)
  warns on every call, on entry, before its interactive session starts.
  The warning is a classed `cli_warn()` (`metasalmon_llm_deprecated`,
  `deprecatedWarning`), so it can be caught or silenced by class, and it
  comes after the existing opt-in warnings;
  `options(metasalmon.llm_deprecation_quiet = TRUE)` silences it until
  the removal, as the test suite’s setup file does. The opt-in contract
  is untouched: context supplied without `llm_assess` still warns that
  it is ignored and makes no model call, and the default path warns
  nothing. Pinned in `tests/testthat/test-llm-deprecation.R`.
  metasalmonpy deprecates the same surface with `LLMDeprecationWarning`,
  a `FutureWarning` subclass (hub item B-327).

### Fixed

- The RDF/XML ontology reader names its namespaces by URI, not by the
  prefixes the file happens to use. It looked them up in the file, so a
  file that bound the OBO namespace to another prefix, as the smn 0.0.3
  release binds it to `ns1`, lost every IAO definition, with one warning
  per term. metasalmonpy’s reader already matched by namespace.

- **[`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  shows a model’s accept under the candidate it chose, and any other
  decision once per slot and role.** An assessment is one row per
  target, and merging it into the suggestions copies its decision,
  confidence and rationale onto every candidate, with only
  `llm_selected` saying which candidate an accept chose. The console
  printed `llm: accept` under every candidate in the slot, so whoever
  confirmed a harness’s accept of candidate 2 could not tell which
  candidate it meant. The accept now stays on the chosen candidate,
  which stays in view past `max_candidates`, and any other decision
  prints once, under `current:`, because it judges the whole shortlist.
  A measurement column’s code holds its constraint, entity and method
  targets in one slot, and each target’s verdict prints on its own line,
  naming its role. `max_candidates` now caps each of those targets
  rather than the slot, where five candidates for the first target hid
  every row of the others, and their verdicts with them; ranks stay the
  slot’s, as
  [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  reads them. Suggestions without an `llm_selected` column print as
  before. Pinned in `tests/testthat/test-review-console.R`, which failed
  before the change; the same change lands in metasalmonpy. *Semantic
  Review in R* gains a section on having your own harness judge the
  shortlists, and *LLM Review With Context Files* now says that the call
  it describes is deprecated.

- **`apply_semantic_suggestions(strategy = "llm")` reads a selection
  flag held as text.** A package’s `semantic_suggestions.csv`, and the
  suggestions an ingest of a package path returns, hold `llm_selected`
  as the text `TRUE` or `FALSE`, which the strategy refused with
  “operations are possible only for numeric, logical or complex types”.
  It now reads that text as the flag it is, as
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  does. Pinned in `tests/testthat/test-semantic-review-packet.R`;
  metasalmonpy, which read `"FALSE"` as true and so applied the first
  candidate whichever one the harness chose, makes the same fix.

- **Defects in the review-packet contract are fixed before it ships**
  (hub item B-424; metasalmonpy’s half is B-425). metasalmonpy found
  each while porting the contract (B-327) and reproduced it there on
  purpose, so that the shared conformance fixtures would agree; Brett
  ruled on 2026-09-26 that they be fixed now, in both packages. The
  fixtures under `tests/testthat/fixtures/semantic-review/v1/` moved
  with them, and each fix is pinned by a test that failed before it
  (`tests/testthat/test-semantic-review-packet.R`).

  1.  **The `propose_new_term` alias no longer counts as a downgrade.**
      The ingest summary counts a downgrade when the recorded decision
      differs from the one the harness wrote, and it exempted the alias
      with `identical(aliases[harness_decision] %||% NA, decision)`,
      which never holds: `[` keeps the alias vector’s name, and a named
      string is never
      [`identical()`](https://rdrr.io/r/base/identical.html) to the
      decision it holds. A harness that wrote `propose_new_term` was
      recorded as `request_new_term`, correctly, and counted as
      downgraded. Row validation and the count now read the decision
      through one helper, and the `row_errors` case records four
      downgrades where it recorded five.
  2.  **Every role of a code value of a measurement column reaches the
      packet as its own target.** Discovery gives such a code a
      constraint, an entity and a method target, and all three write
      into the code’s one `codes.csv` `term_iri`, so they share one slot
      id. A target unit was keyed by its slot alone, so the three
      collided: an in-memory
      [`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
      aborted with *“units must have unique keys”*, and a package path
      kept only the first role’s shortlist, because it took one queued
      target per slot. A target unit’s key is now its slot and its role,
      `target:<slot_id>|<dictionary_role>`, so every packet holding a
      target unit has new bytes and a new `packet_id`; bundle keys are
      unchanged. `packet_version` stays `semantic-review-packet/1.0`:
      the contract has not been released, and nothing reads a target
      unit’s key back, so a packet written before the change still
      ingests to the same record. On a package path the queue now gives
      one target per slot and role, and blank-slot recovery asks whether
      each target, not each slot, has a suggestion row, so a role that
      found nothing at creation is recovered even when another role of
      its slot has rows; a slot with a recorded decision still recovers
      nothing. The ingester’s rewrite of `semantic_suggestions.csv`
      replaces rows target by target, so finalizing one role no longer
      drops another role’s rows, whether that role is still awaiting its
      second pass or was accepted a pass earlier. A new conformance
      case, `code_roles`, pins the in-memory build in both packages, and
      the schema’s `unit_key` description says what a target key holds.
  3.  **`prune = TRUE` warns before it deletes a review record in a
      package with no shortlist file.** The warning returned early when
      there was no `semantic_suggestions.csv`, before it asked whether
      `review/` held an ingested record. A packet that holds only blank
      slots with no candidates leaves exactly that package: ingesting
      `review` or `request_new_term` answers for it writes
      `review/semantic-llm-assessments.csv` and no shortlist file, so a
      later rewrite with `prune = TRUE` deleted the whole record without
      a word. The record is now looked for first, whatever the shortlist
      file’s state.

- **A retry query written as a CURIE is recognised as an identifier
  whatever letters it holds** (hub item B-380; metasalmonpy’s half is
  B-381). `.ms_llm_query_looks_like_identifier()` ended its CURIE
  pattern in `[^\\s]+`, and R’s default regular-expression engine reads
  a backslash inside a bracket expression literally, so the class meant
  “neither a backslash nor the letter s” rather than “not whitespace”.
  `smn:species` and `smn:MeshSize` were therefore searched as lexical
  queries, and `abc:d e` was treated as an identifier. The class is now
  `[^[:space:]]`, the one the query normalizer collapses, so a URL, a
  URN, a DOI or a CURIE with no whitespace is an identifier and nothing
  else is. Both callers of the classifier change: the assessment
  ingester records such a query as `identifier_like_query` and does not
  issue it (the `retry_dead_ends` fixture’s `smn:MeshSize` now gets the
  reason its README promised, and the case makes one search call where
  it made two), and the deprecated in-package retry asks the model for a
  plain-language replacement query, as it always has for an
  identifier-like one, instead of searching the CURIE. Pinned over the
  backlog’s cases in `tests/testthat/test-llm-semantic-helpers.R`.

- [`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  preserves legal semicolons in sixteen scalar IRI fields declared by
  canonical metadata schemas, current extension validators and the
  retained legacy methods contract (B-130). Dictionary constraint lists
  and SSSOM pipe lists keep their separators; undeclared extension
  fields keep their existing representation. The verifier previously
  could report success without checking the full identifier after
  requesting a truncated prefix. Redirected final URLs now remove
  credential userinfo before report capture. No identifier, report
  column or retry policy changes. An explicit supported reviewed-ledger
  path in the EML sidecar selects one ledger; absent or unqualified
  mappings retain the compatibility union. Missing or escaping selected
  ledgers and unsupported YAML tags refuse before requests or report
  replacement.

- Text columns that readr would read as dates or date-times no longer
  seed `codes.csv` rows. Factors retain their declared code-list intent.
  This brings R’s in-memory seeder into line with Python (hub B-310,
  parity row 64).

- `REVIEW` IRI markers now use the ruled ASCII-only spelling in
  validation, review decisions, method migration, bundle checks and
  EML/KNB output guards: optional spaces or tabs before `REVIEW` and
  around its colon, with ASCII case variants accepted. Stripping removes
  only spaces or tabs after the colon. Excluded line breaks or Unicode
  spaces stay in the value for strict malformed IRI validation. EML/KNB
  output guards inspect decoded IRI-bearing XML values, including
  escaped attribute tabs, and retain the prior exact, case-sensitive
  `REVIEW:` whole-document scan; ordinary `Review:` narrative remains
  valid (hub B-344, Q63; Python mirror B-345). Strict malformed-IRI
  checks cover the same dataset and codes fields as the marker sweep,
  including excluded line breaks before the colon. Existing placement
  and default-mode behavior are retained.

- **Strict validation now refuses `REVIEW:` IRIs in all four SDP
  metadata files, and
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  lists the same blockers** (hub item B-177; Brett’s 2026-09-23 ruling).
  The EDH rebuild gate already swept `dataset.csv`, `tables.csv`,
  `column_dictionary.csv` and `codes.csv`, but strict validation passed
  a marker in `dataset.csv` or `codes.csv` and the metadata review scan
  omitted it. Strict validation now reports those markers through the
  same IRI issue collector as the EDH gate, including in non-strict
  results; the review scan covers every schema-declared field it
  refuses. The validator-driven test checks each declared IRI field in
  turn. The Python mirror change is owed under B-230.

- Semantic bundle validation now checks a context chunk’s leading phrase
  across lines. A later `table_2` or hyphenated note no longer hides a
  matching first line; a leading underscored identifier remains
  ineligible (hub B-384; metasalmonpy companion B-385 follows).

- IRI shape validation now rejects Unicode whitespace consistently under
  C and UTF-8 locales (B-137). The shared validator uses the same
  non-ASCII space membership metasalmonpy already applies; previously a
  C-locale run admitted an ideographic space that a UTF-8-locale run
  rejected.

- SSSOM references now reject the same Unicode whitespace under C and
  UTF-8 locales (B-432).
  [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  and
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  checked `subject_source`, `object_source` and every mapping-cell CURIE
  or URI with their own whitespace class, which a C-locale run resolved
  as ASCII-only, so an ideographic space inside a reference was accepted
  there and refused under UTF-8. They now use the class the shared IRI
  predicate uses, and the reader marks the file’s text as UTF-8 once it
  has checked the bytes, so a regex matches characters rather than bytes
  in either locale. The bytes the writer emits do not change.
  metasalmonpy’s `sssom` module already used this class.

- The SSSOM reader validates `predicate_type` as its entity-type enum
  and accepts text in `subject_category`, `object_category` and
  `similarity_measure`, rather than requiring identifiers in those four
  fields (hub item B-269). Predicate types the specification forbids
  remain rejected; identifier fields retain their existing checks. The
  Python port is B-270.

- `hub done ID --chat` now records a branchless handoff when a shared
  member’s work and proposed pull request are shown in chat (hub item
  B-338). The claim remains held, with `reason: hand-back in chat` in
  its claim record. The option requires a current queue checkout and a
  configured member whose `solo` key is false or absent; solo and
  unrecognized values are refused. The existing `--branch` handoff and
  its branch-name check are unchanged.

- **EML and KNB reads now refuse unknown YAML tags in
  `eml-mapping.yml`** (hub B-223, Brett’s Q62 ruling).
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  and both KNB publication reads name the sidecar in the error instead
  of carrying the text of `!expr` or another unknown local tag into an
  output or plan. Untagged mappings and supported YAML core tags remain
  readable; expressions remain inert. The semantic-closure path is the
  separate B-340 implementation.

- **Semantic closure refuses unknown YAML tags in its EML sidecar before
  writing either closure file** (hub item B-340; Q62). The refusal names
  `metadata/eml-mapping.yml` and leaves that sidecar unchanged. Untagged
  declared paths, recognized standard YAML tags and literal bang text
  retain their meaning; the existing malformed/nonmapping fallback stays
  in place. Expression evaluation remains disabled. This is the R half
  of B-340/B-341, with no new parity deviation.

- **A matching ontology cache remains usable with a warning after failed
  refresh** (B-422; Brett’s Q71 clarification, 2026-10-03). A transport
  or server failure alone does not prove that copy stale. Only bodies
  belonging to an attempted URL and the requested Accept are eligible;
  unqualified legacy caches and other URL/Accept entries are excluded. A
  replacement response or contradictory ETag invalidates the previous
  copy persistently, so failed replacement storage cannot revive it on a
  later offline call. Its bytes remain available for inspection with a
  `.invalid` marker until a successful replacement clears that marker.
  Without an eligible matching copy the call errors. No freshness time
  limit or public argument is added. The Python ontology-fetch stream
  owes the same behavior before parity is complete.

- **[`fetch_salmon_ontology()`](https://salmon-data-mobilization.github.io/metasalmon/reference/fetch_salmon_ontology.md)
  no longer answers a request for one ontology with another’s body, or
  one representation’s request with another’s** (hub items B-333 and
  B-335; metasalmonpy 0.6.0 makes the same changes, B-334 and B-336 in
  its pull request 75). Each is pinned by
  `tests/testthat/test-ontology-fetch.R`, which stubs
  [`httr::GET()`](https://httr.r-lib.org/reference/GET.html) and failed
  before the change.

  1.  **Each URL and representation has its own cached copy and
      validators.** Every body used to be written to
      `salmon-ontology.ttl` in `cache_dir`, beside one `etag.txt` and
      one `last_modified.txt`. So fetching smn and then gcdfo into one
      directory left gcdfo at the path the smn call had returned, and
      the gcdfo request carried smn’s ETag; a Turtle and then an RDF/XML
      fetch of one url did the same; and a fallback’s ETag, sent to the
      url on the next call, could bring back the fallback’s body as the
      url’s on a `304`. A copy is now `<key>.ttl`, where `<key>` is the
      first 16 hexadecimal digits of the SHA-256 of the url as
      requested, a newline and `accept`, taken as UTF-8 bytes whatever
      the session’s locale, and its validators are `<key>.etag` and
      `<key>.last_modified`. A request carries only the validators of
      the copy that URL returned under that `accept`, a `304` returns
      that copy, and a `200` replaces the copy’s validators rather than
      keeping any the new answer did not send. **The returned file name
      changes accordingly.** Copies cached by earlier versions –
      `salmon-ontology.ttl`, `etag.txt` and `last_modified.txt` directly
      under `cache_dir`, which by default is the persistent
      `file.path(tools::R_user_dir("metasalmon", which = "cache"), "ontology")`
      – are no longer read, and you can delete them.
  2.  **A `304` with no cached copy is that url’s failure**, and the
      next url is tried. It used to stop the call with “Not Modified
      (HTTP 304)”.
  3.  **A copy holds exactly the bytes the server sent.** The body used
      to be decoded as UTF-8 and written back with
      [`writeLines()`](https://rdrr.io/r/base/writeLines.html), so every
      copy gained a final newline and a body that was not valid UTF-8
      was stored as the two characters `NA`. The copy is now the raw
      body, still written to a temporary file in `cache_dir` and renamed
      into place, and a validator file is the header’s bytes and a
      newline, written in binary so that it is the same file on every
      platform, as metasalmonpy 0.6.0 now stores it too.
      `timeout_seconds` is unchanged in R: it bounds both connection and
      whole transfer, and metasalmonpy’s new `timeout_seconds` bounds
      the same two.

- **Source lists are normalised consistently across R’s readers**
  (B-421). Unicode lower-casing uses an explicit locale, so the
  session’s `LC_CTYPE` cannot change a supported source name or a review
  packet’s recorded source list. Shared dotted-I and Greek-final-sigma
  controls match Python’s lower-casing. `stringi` is now a declared
  runtime dependency for this fold; this is not a claim that differing
  Unicode versions map every unknown name identically.
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md),
  and the source policy that
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  and
  [`write_semantic_review_packet()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_semantic_review_packet.md)
  build (and so
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md),
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and
  [`chat_decomposition()`](https://salmon-data-mobilization.github.io/metasalmon/reference/chat_decomposition.md),
  which pass their sources to
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)),
  now trim each name you supply of exactly what Python’s `str.strip()`
  removes, lower-case it, and drop a missing or empty name and any
  repeat after its first appearance, keeping your order. Measured before
  the change: `find_terms(sources = "SMN")` and `sources = " smn "`
  searched nothing and reported a successful search with no rows, where
  metasalmonpy searched smn; and an `NA` was dispatched, failed, and was
  reported as a source that did not answer. An injected `search_fn`, the
  bundle-review payload and a review packet’s recorded
  `explicit_allowlist` now see the normalised list, as they do in
  metasalmonpy. A name that is none of the sources is still kept and
  searches nothing. The pending metasalmonpy port in PR75 must also drop
  missing entries (`None`, NaN); its default branch still turns `None`
  into a source called `"none"`. Pinned by
  `tests/testthat/test-find-terms-sources.R`.

  [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  reads its `sources` by the same rule. It had its own,
  [`trimws()`](https://rdrr.io/r/base/trimws.html) and
  [`unique()`](https://rdrr.io/r/base/unique.html) with no lower-casing,
  so `" SMN"` and `"smn"` were two sources there and a no-break space
  survived; metasalmonpy’s closure has a third rule of its own. All
  three R readers now read a list one way, and metasalmonpy 0.6.0 ports
  the reader (its pull request 75). A list with no name left is still
  refused. Pinned by `tests/testthat/test-semantic-closure.R`, which
  failed before the change.

- The bundled NuSEDS dictionaries now describe `AREA` as a DFO
  sub-district code, following NuSEDS’s data dictionary and sub-district
  map (B-401). The gold-standard cards no longer treat its lettered
  values as PFMA Subareas; whether a sub-district vocabulary term is
  needed remains open. The metasalmonpy and SDP-example corrections are
  B-402 and B-403.

- [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  now points a code-resolved procedure’s gap or incomplete-evidence row
  to the `codes.csv` `term_iri` cell that carries it, with its table,
  column, code value and full row key (hub item B-265). When several
  code rows carry one procedure IRI, each address is reported.
  [`render_ontology_term_request()`](https://salmon-data-mobilization.github.io/metasalmon/reference/render_ontology_term_request.md)
  renders those as separate candidate requests; review them before
  filing so one missing term does not become duplicate ontology issues.
  The metasalmonpy port is B-266.

- CI review-completion failures identify known Git actions after
  directory or configuration options through fixed diagnostic
  categories. Paths and option values remain private, and denied tool
  calls still block review completion.

- [`read_github_csv()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_github_csv.md)
  reaches its existing PAT, SSO and missing-path remedies for HTTP 401,
  403 and 404. Other HTTP errors and transport failures still raise
  normally (hub B-256).

- **The migration and tidy-data vignettes now tangle without executable
  code** (hub item B-133). Their 25 display-only examples each declare
  `purl = FALSE` in the chunk header, so R CMD check’s vignette-code
  step no longer tries to read example package paths that the tangle
  never created. The vignette guard’s two pinned exceptions are removed;
  a new live chunk in either guide now fails the guard.

- Strict validation now checks the absolute-IRI shape of every populated
  semantic IRI in the dictionary and every `*_iri` field in
  `tables.csv`, including added table columns. Malformed text is refused
  before a package can be finalized; REVIEW markers and missing values
  retain their existing reports, and review-ready validation remains
  unchanged (hub B-342; Python mirror B-343).

- **Applying a dictionary preserves vocabulary-backed columns.** B-346,
  implementing Brett’s 2026-09-25 ruling: a same-table/column codes row
  with a nonblank `vocabulary_iri` and missing/blank `code_value` now
  skips that column’s code-list warning and factor conversion, even
  beside explicit code rows. Values are retained; ordinary code lists
  and independent declared type coercion keep their existing behavior.
  The Python companion is B-347.

- [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  now writes a profile UTC instant in temporal coverage as EML’s
  `calendarDate` and `time` pair, so the EML 2.2.0 schema accepts it.
  Both parts come from the package’s one persisted rendering and rejoin
  to its original text; year and date values remain a `calendarDate`
  alone, and mixed date/instant ranges work in either direction (hub
  B-354; Python mirror B-355).

- R Markdown and Quarto context files now use the shared UTF-8,
  Windows-1252, then Latin-1 decoding chain before front matter and code
  fences are removed. Review-packet excerpts retain Windows-1252 text
  instead of failing on invalid UTF-8 (hub B-383).

- Embedded SSSOM metadata with an explicit YAML tag is refused by
  [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  and SDP validation through a non-evaluating YAML parser probe. Quoted
  exclamation text still reads as text, and no tag expression is
  evaluated (hub B-352; metasalmonpy mirror B-353).

- Session IDs no longer advance or initialize the user’s random-number
  state, and BioPortal’s once-per-session missing-key warning is
  recorded privately instead of in
  [`options()`](https://rdrr.io/r/base/options.html).
  [`?metasalmon_configuration`](https://salmon-data-mobilization.github.io/metasalmon/reference/metasalmon_configuration.md)
  documents the current option and environment inventory from one
  registry; package loading fills only missing concrete defaults,
  preserving user settings, backend-specific timeout inheritance and
  unset credentials. An unset SDP schema base URL resolves the package’s
  current release pin at call time, including after a package reload
  (hub B-59).

- NuSEDS crosswalk-filled code terms now appear in
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  with ranked alternatives when semantic seeding retrieves candidates
  (B-120). The existing prefill remains in `codes.csv` until a reviewer
  changes it; explicit caller IRIs and `semantic_code_scope = "none"`
  retain their behaviour. Importing a harness assessment preserves the
  prefill’s provenance, and when the packet’s retrieval found nothing
  for a slot, importing its assessment leaves the slot’s earlier rows in
  place, carrying that assessment rather than any earlier one, so the
  slot stays in the queue instead of vanishing with its IRI still
  filled.

- **Any final `reject_shortlist` now escalates to `request_new_term`,
  and four ways an LLM assessment was being mangled are fixed** (hub
  item B-361; ruled by Brett on 2026-09-25 as decisions 10 and 11 of the
  S16 execplan, and a prerequisite of the review-packet contract,
  B-326). All five sit in the validation, escalation and retry code that
  every review path shares – the generic, batched and bundle paths
  today, and the assessment ingester next – so the ingester does not
  inherit them. Each is pinned by a test that failed before the change
  (`tests/testthat/test-llm-assessment-validation.R`).

  1.  **A `reject_shortlist` that follows a `retry_search` is
      escalated.** `AGENTS.md` has said since 2026-08-10 that an
      unresolved `reject_shortlist` escalates to `request_new_term` so
      the ontology gap is surfaced; the code escalated only when the
      decision *before* the retry was also a rejection, so a model that
      asked for a wider search and then rejected the widened shortlist
      left a dead-end `reject_shortlist` in the record and no gap was
      filed. The rule is now the one `AGENTS.md` states: any final
      `reject_shortlist` escalates, whatever came before it, including
      in the bundle path for a role with no initial answer. metasalmonpy
      already escalated any final rejection, so this is R moving. When
      the earlier answer was itself a rejection the two rationales are
      still kept, labelled, as before; otherwise the final rationale
      stands alone.
  2.  **A non-accept decision has its index cleared before the range
      check.** A `reject_shortlist` (or `review`, `retry_search`,
      `request_new_term`) carrying a stray out-of-range index was
      downgraded to `review` by the range check, which threw the
      rejection away and with it the escalation. The index is meaningful
      only for `accept`, so for every other decision it is now cleared
      first and the range check never sees it.
  3.  **An index that is not a whole number is refused, not truncated.**
      The index was read with
      [`as.integer()`](https://rdrr.io/r/base/integer.html), so `1.9`
      selected candidate 1 and `2.7` selected candidate 2. A fractional
      index now aborts the assessment with a message naming the value,
      which the calling path records as an error row (or, in a batch, as
      that target’s fallback reason). Whole numbers written as `"2"` or
      `2.0` are still accepted.
  4.  **A downgrade with no rationale no longer starts with the text
      `NA`.** When the model gave no rationale and the package appended
      a downgrade note, the stored rationale read
      `NA Model returned accept without selecting a candidate; ...`,
      because `nzchar(NA)` is `TRUE` and the filter meant to drop the
      missing rationale kept it. Notes now join with one space and a
      missing rationale contributes nothing.
  5.  **The retry-query duplicate check folds case over ASCII letters
      only, the same in every locale.** The check compared
      [`tolower()`](https://rdrr.io/r/base/chartr.html) of the retry
      query with [`tolower()`](https://rdrr.io/r/base/chartr.html) of
      the original, and
      [`tolower()`](https://rdrr.io/r/base/chartr.html) folds non-ASCII
      letters according to the locale, so a pair of queries differing
      only in an accented letter’s case was a duplicate (and the retry
      withheld) under `en_US.UTF-8` and a usable query under `C`. The
      fold is now `A-Z` to `a-z` through
      [`chartr()`](https://rdrr.io/r/base/chartr.html), so the verdict
      is the same on every machine; metasalmonpy’s B-362 mirrors the
      rule exactly as this package now states it. Raised in a Codex
      review of hub pull request
      [\#187](https://github.com/salmon-data-mobilization/metasalmon/issues/187).

- **[`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  now checks the three things backlog
  [\#49](https://github.com/salmon-data-mobilization/metasalmon/issues/49)
  (hub item B-49) measured it claiming and not doing.** Each was a
  contract the package already wrote and nothing read back:

  1.  **Required-column nullability.** The dictionary’s `required` flag
      was inferred, written to `column_dictionary.csv`, parsed back to
      logical and exported as Frictionless `constraints.required`, and
      compared to the data by nothing – a package could declare a column
      required and ship blanks in it. A `required = TRUE` column with an
      NA or whitespace value is now a structural `columns` issue in
      every mode, read the way the primary-key check reads a missing key
      component. Only columns present in the data are checked; an absent
      one was already reported.
  2.  **Schema-required metadata fields.** The Frictionless schema
      declares `constraints.required` on seven `dataset.csv` fields,
      five `tables.csv` fields and seven dictionary fields, and
      [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
      has reported a blank one as *blocking strict validation* since
      0.5.0 – while strict validation let it through, because the
      placeholder scan only sees a field that says it is missing, not
      one that is. A blank non-key required field now takes the
      placeholder channel: a warning in the default mode, an error under
      `require_iris = TRUE`, so a freshly created package stays valid
      until the strict answer is asked for. A blank **key** field
      (`dataset_id`, `table_id`, `file_name`, `column_name`) is
      structural in every mode: a `tables.csv` row with no `table_id`
      used to be skipped by the per-table loop rather than named. Both
      read the same schema parse
      [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
      reads, so the two cannot disagree about which fields block. A
      column the file does not have counts as blank in every row, in the
      validator and in
      [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
      alike – the canonical reader normalises only the dictionary and
      codes, so an absent required column was reported in those two
      files and passed in `dataset.csv` and `tables.csv` (raised in
      review of
      [\#111](https://github.com/salmon-data-mobilization/metasalmon/issues/111);
      the same rule now covers a `tables.csv` with no
      `observation_unit_iri` column under `require_iris = TRUE`). A
      blank `dataset_id` in `dataset.csv` used to stop the validator
      with R’s `missing value where TRUE/FALSE needed` from the
      id-alignment check before the key collector ran; it is now
      reported as the structural issue it is.
  3.  **Corrupt SSSOM and decomposition artifacts.**
      [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
      and
      [`validate_sdp_measurement_decompositions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_measurement_decompositions.md)
      existed, and only the KNB publication and archive paths called
      them: the end-to-end validator reported success over a
      `mapping-sets.json` whose SHA-256 no longer matched its bytes, and
      over a decomposition CSV whose manifest had been deleted. Both
      validators now run when their managed files are present, detected
      exactly as those two paths detect them – by file name, never by
      scanning `metadata/semantic/`, so an unapproved draft there stays
      local and unread. Because routine validation now reaches the SSSOM
      reader, its
      [`yaml::yaml.load()`](https://yaml.r-lib.org/reference/yaml.load.html)
      on the embedded metadata block passes `eval.expr = FALSE`
      explicitly: yaml’s default follows `getOption("yaml.eval.expr")`,
      so a session that had turned the option on would have executed a
      `!expr` tag in a collaborator’s file before any hash or field
      check ran (raised in the security review of
      [\#111](https://github.com/salmon-data-mobilization/metasalmon/issues/111)).
      `yaml (>= 2.2.0)`, the version that introduced the argument, is
      now the declared minimum.

  One test asserts a failure for each class
  (`tests/testthat/test-package-helpers.R`, `test-sssom.R`,
  `test-measurement-decompositions.R`), each shown failing against the
  previous validator before the check landed. The roxygen description
  now lists what the function checks, which is the claim the item title
  said was wrong. The declared-primary-key clause of
  [\#49](https://github.com/salmon-data-mobilization/metasalmon/issues/49)
  closed in 0.2.6 under
  [\#77](https://github.com/salmon-data-mobilization/metasalmon/issues/77)
  and is untouched. **Mirror:** metasalmonpy’s
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  (`package_io.py`) had none of the three checks when this landed; the
  port was owed under the S10 parity stream (queue item B-124; see the
  parity register), not registered as a deviation. \[corrected
  2026-10-08: B-124 landed the port as metasalmonpy pull request 29,
  `1e9245c`, on 2026-09-16, so both validators now make the three
  checks.\]

- **`infer_column_role()` now types an enumerable string column
  `categorical`, so
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  stops writing `codes.csv` rows for columns its own dictionary typed
  `attribute`** (backlog **\#95**, queue **B-95**). The code-row seeder
  writes one `codes.csv` row per distinct value of every character or
  factor column with at most 30 distinct values, and the specification’s
  `codes_required_for_categorical_columns` rule binds a code list to
  `column_role = "categorical"` – so `scripts/validate_package.py` in
  `smn-data-pkg` rejected every one of those rows as targeting “a
  non-categorical or unknown column”: 22 rows across six columns on the
  173-row gold standard (`AREA`, `SPECIES`, `RUN_TYPE`,
  `ESTIMATE_METHOD`, `ESTIMATE_CLASSIFICATION`, `ESTIMATE_STAGE`), and
  every code-bearing column of the 30-row sample, all written by the
  same call that printed “Dictionary validation passed” between them.

  Ruled Q29 (Brett, 2026-09-05): the correction belongs in role
  inference, and the seeder is downstream of that decision. Both now
  read one internal predicate, `.ms_code_list_values()`, which carries
  the seeder’s original criterion unchanged, so the two cannot drift;
  the seeder’s output is byte-for-byte what it was. Identifier, temporal
  and measurement verdicts still run first, so a key, a date, or a
  unit-bearing or percent-like text column keeps its role even when its
  values repeat. A method-named column whose values enumerate
  (`ESTIMATE_METHOD`, `ENUMERATION_METHODS`) is now `categorical` rather
  than `attribute`, which is also where its procedures resolve
  (`codes.csv$term_iri`).

  Pinned on the R side by
  `tests/testthat/test-codes-target-categorical.R`, which applies the
  validator’s rule to
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)’s
  output on both bundled examples. The metasalmonpy fixture is owed as a
  port, and the item’s retirement condition is met only on the R side
  until it lands.

- **A measurement column whose values all look like years is no longer
  typed `temporal`** (backlog **\#53**, queue **B-53**).
  `infer_column_role()` typed a column `temporal` whenever all its
  values were four-digit numbers from 1800 to 2500, reading the values
  alone and ahead of any measurement word in its name, so a small
  stock’s `NATURAL_ADULT_SPAWNERS` of 1850, 2003 and 1999, or a sample
  of 1,900 fish, became a `temporal` column.
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  skips temporal columns, so such a column left the whole semantic
  pipeline – no variable, property, entity or unit target – without a
  warning, while the same column holding numbers outside that range was
  typed `measurement`.

  The year shape now decides unless the name’s words include a
  measurement word – one of the words the measurement check already
  reads (`count`, `total`, `spawners`, `escapement`, `weight`, `depth`
  and the rest), or a sample or partition size – and no date or time
  word. Then the year shape is not consulted, and the column is typed by
  the checks that follow exactly as it would be with values outside the
  year range. Words are split at spaces, punctuation and case changes,
  so `Water depth(mm)` and `adult/count` are measurement names, while
  the year word in `Escapement (yr)` and `count/year`, or a plural one
  as in `escapement_years`, keeps them `temporal`, as `count_year`
  always was. Whole words rather than the broader measurement hint,
  because that hint’s two pattern tests match names that are not
  measurements: `temp` inside `temporal_start`, and any parenthetical
  containing a `g`, such as `Cohort (Aug)`. Measured over the 1,271
  columns in the CSVs of metasalmon, metasalmonpy, smn-data-pkg and
  salmon-domain-ontology, the broader hint would have retyped 18
  `temporal_start` / `temporal_end` columns as measurements, all rightly
  temporal; the whole-word rule changes the role of none of the 1,271.

  **Not covered, on purpose:** a name whose only measurement evidence is
  a substring (`ADULTCOUNT`) or a unit in parentheses (`Mass (kg)`) is
  still typed `temporal` when its values look like years. Separate the
  words in the name (`ADULT_COUNT`), or correct `column_role` in the
  dictionary
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  returns. And the words decide only whether the year shape may decide;
  the role checks after it read the name as before. So a name whose
  measurement word only the split reveals, and which those checks do not
  otherwise recognise (`adult/spawners`, `fish/weight`), is no longer
  `temporal` but is not `measurement` either: it gets the role it gets
  with any other values, `attribute` for a numeric column. Letting those
  checks read the words would need every check that outranks them to
  read them too, and that breaks units and rates: `Discharge (m3/day)`
  and `Rate (per day)` would become `temporal`, and `Fish (no./site)` an
  `identifier`.

  Pinned by `tests/testthat/test-year-shaped-measurement-role.R`, which
  checks each fixture against `.ms_values_look_yearish()` before
  asserting its role, and follows one such column through
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  and
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  to its semantic targets. **Mirror:** metasalmonpy’s
  `infer_column_role()` (`dictionary.py`) has the same defect; the port
  is owed (see the parity register), and the item’s retirement condition
  is met only on the R side until it lands.

- **`datapackage.json` and `metadata/dataset.csv` no longer spell the
  same instant two different ways** (backlog **\#115**, queue
  **B-115**). A `dataset_meta$temporal_start`/`temporal_end` supplied as
  a typed `POSIXct` reached both writers – `.ms_align_cols()` renders a
  `Date` to text and deliberately leaves an instant typed (backlog
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  item 1, unchanged here) – and each rendered it its own way: the
  descriptor through
  [`as.character()`](https://rdrr.io/r/base/character.html)
  (`0999-06-05 13:45:30`, and a midnight instant lost its time entirely)
  and the CSV through
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  (`0999-06-05T13:45:30Z`). Two spellings of one value, in two files a
  consumer is entitled to read either of.

  Brett ruled the spelling on 2026-09-14, once for both implementations
  so that no implementer picks one: a typed instant reaching the
  descriptor takes readr’s ISO instant form, the `T` separator and the
  `Z` zone marker. The descriptor’s temporal writer therefore moves onto
  the
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  baseline, and it does so by **asking readr for the bytes** rather than
  reproducing them – a hand-rolled format string was measured equal to
  readr on every case tried and would still be a second rendering of one
  value, which is the defect `AGENTS.md`’s “one value, one rendering”
  contract names rather than a way of fixing it.
  `.ms_iso_date_columns()` is untouched, and its deliberate disagreement
  with `.ms_canonical_character()` about a `POSIXct` survives, asserted
  on purpose by `test-canonical-date-render.R`.

  **This is not a wire-format break for any package in the wild.** The
  bytes change only for a package whose caller supplied a typed instant,
  and neither implementation produces one itself – both write character
  metadata – so no package either of them has written is affected.

  Two things worth carrying forward.
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)’s
  instant year is **not** padded on every platform: it writes
  `999-06-05T13:45:30Z` on Linux (R 4.3.3, readr 2.2.0) where macOS
  wrote `0999-06-05T13:45:30Z`, which is the `%Y` platform split already
  documented in `R/platform-time.R` reaching readr’s own instant path,
  and it retires the standing comment that “readr’s instant path is
  correct already” as a macOS-only measurement. The descriptor now emits
  whichever year readr emits, so the two files agree on both platforms;
  padding only the descriptor would have re-opened this defect on the
  platform CI runs on. **Mirror:** metasalmonpy adopted the same ruling
  in queue **B-145** ([metasalmonpy pull request
  34](https://github.com/salmon-data-mobilization/metasalmonpy/pull/34),
  2026-09-25); parity-deviations row 56 records that both sides moved,
  and the one residual left, the year below 1000, which is hub item
  B-161.

- **A failed
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  no longer destroys the sidecar it was rewriting** (backlog
  [\#111](https://github.com/salmon-data-mobilization/metasalmon/issues/111),
  hub item B-111).
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  writes three files of its own after the package writer has finished –
  `README-review.txt`, `semantic_suggestions.csv` and, with
  `include_edh_xml = TRUE`, `metadata/metadata-edh-hnap.xml`. Each
  unlinked the existing file first and then rendered its replacement, so
  any abort in between left nothing at all where the file had been.
  Measured, not inferred: an abort injected at each of the three render
  steps removed the previous file all three times.

  All three now render to bytes and install by staged-sibling rename
  through `.ms_sdp_extension_atomic_write()`, the same writer
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  uses, so a failure during the render leaves the previous file
  byte-for-byte as it was. The bytes a successful call writes are
  unchanged: each renderer goes through the writer the file already used
  ([`writeLines()`](https://rdrr.io/r/base/writeLines.html),
  `readr::write_csv(na = "")`,
  [`edh_build_hnap_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_hnap_xml.md))
  rather than through a re-implementation of it.

  This matters for a file you have changed since. Re-running
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  regenerates all three, so the loss only bit an annotated
  `README-review.txt`, a `semantic_suggestions.csv` carrying review
  decisions, or the EDH XML of a package whose metadata has moved on.
  Pinned by `tests/testthat/test-create-sdp-sidecar-atomicity.R`, three
  abort injections asserting byte-identity.
  `.ms_replace_create_output()` is deleted; its hard-link rationale is
  subsumed, because a staged-sibling rename never writes through an
  existing inode.

  **Scope, since the word “atomic” promises more than this delivers:**
  the staging file sits in the target’s own directory, so the rename is
  atomic, but it is not `fsync`ed before the rename. That is sufficient
  against an aborted call and insufficient against a machine crash or
  power loss. Unchanged by this release, and true of every caller of
  that writer, not just
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md).

  The same three writes have the same shape in metasalmonpy, where the
  EDH window is wider still; that is recorded as parity row 53 and owed
  as a port.

- **[`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
  now returns the same three-column `report$tables` frame from every
  exit** (backlog
  [\#112](https://github.com/salmon-data-mobilization/metasalmon/issues/112),
  hub item B-112). The nothing-to-migrate early return built two
  columns, `table_id` and `method_iri`, while the populated build and
  the no-placement empty frame both build three by adding `columns`. A
  caller reading `report$tables$columns` therefore got `NULL` – with
  tibble’s “Unknown or uninitialised column” warning – in exactly the
  case where the package was already clean, which is the branch least
  likely to be exercised and the reason it survived. The empty `columns`
  is [`character()`](https://rdrr.io/r/base/character.html), matching
  the type the populated build renders with `paste(collapse = ", ")`, so
  binding the reports of two runs together no longer coerces the column.
  The frame is empty either way, so nothing that read
  [`nrow()`](https://rdrr.io/r/base/nrow.html) changes; only the column
  set does. The three-column shape is the one the migration vignette
  already documents.

  Ruled by Brett on 2026-09-14 for both implementations, so the shape is
  not an implementer’s choice: the alternative – a logged ruling that
  the shapes deliberately differ – is closed. Found 2026-08-22 by stream
  S10 chunk A’s migration differential, where Python carried the
  internally consistent three-column frame first and was changed to
  mirror R; under the amended mirror contract which side is right is a
  ruling rather than an implementer’s call, so this is the side that
  moves. The mirror half is hub item B-144, where metasalmonpy returns
  to the shape it had originally, and
  [\#112](https://github.com/salmon-data-mobilization/metasalmon/issues/112)’s
  retirement condition is met only on the R side until it lands. All
  three exits are pinned by `tests/testthat/test-sdp-methods.R`, not
  only the branch that was wrong, because pinning one leaves the other
  two free to drift away from it and the failure would look identical.

- **[`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  and the four `set_sdp_*()` setters no longer contact the network under
  the default options** (hub item B-175).
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  has documented since 0.5.0 that it *never contacts a network or an
  LLM*, and under the default options that was false on every fresh
  session: all five read the SDP schema through the loader whose default
  source fetches eight documents from the pinned `sdp-0.3.0` release on
  `raw.githubusercontent.com` before it falls back to the copy bundled
  with the package. That was eight requests from each of them called
  cold, and a stall of about two seconds per call when the host did not
  answer. Under the default options they now read the bundled copy, in a
  cache slot of its own, so the schema a session has already resolved is
  not evicted and the next writer or validator call does not fetch it
  again.

  **A schema the options select is still the one they read.** When
  `metasalmon.sdp_schema_source` or `metasalmon.sdp_schema_base_url`
  selects a different schema, they read it exactly as before. That is
  the schema the writers read, so a package is reviewed and edited
  against the field contract it was written to. It comes from the
  session’s cache once a writer has loaded it, and otherwise is fetched
  as a writer would fetch it. The first version of this change read the
  bundled copy under every setting, which dropped a selected schema’s
  requirements from the scan and made the setters refuse its fields
  (raised in the Codex review of
  [\#145](https://github.com/salmon-data-mobilization/metasalmon/issues/145)).

  The setters read the same parse the scan reads, so a call
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  prints is one the setter accepts. So does the validator’s check for
  blank schema-required fields, which keeps “the last reported row is
  gone” and “strict validation passes” one statement; the rest of
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  still reads the schema the way it did. The bundled and published
  copies of the six metadata schemas are identical today, so under the
  default options no result changes.

  Nothing in the suite could see this, because
  `tests/testthat/helper-validation.R` pins the bundled source for the
  whole run. `tests/testthat/test-review-metadata-offline.R` un-pins it
  and proves the absence with sentinels that **count rather than
  throw**: the loader catches any error its fetch raises and falls back,
  so a sentinel that errors passes whether or not the network was
  reached. One counts calls to the package’s own fetch; the other is a
  local socket named as every HTTP(S) proxy, which every R HTTP client
  measured reaches, so it still fails if the request moves to another
  client. The default-options change is the R half of the change
  metasalmonpy made in pull request 28.

- **No YAML read evaluates an `!expr` tag any more, and adding one that
  could now fails a test** (hub item B-142). yaml’s `!expr` tag asks the
  parser to run the R code that follows it, and whether it does is set
  by `eval.expr`, whose default is
  `getOption("yaml.eval.expr", <fallback>)`. The SSSOM reader has passed
  `eval.expr = FALSE` since
  [\#111](https://github.com/salmon-data-mobilization/metasalmon/issues/111);
  six other reads left it out, and all six now pass it:
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)’s
  read of the EML sidecar, the two reads of that sidecar on
  [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)’s
  path (the plan builder and the artifact inventory), both reads of the
  SDP rules document (fetched over HTTP, and vendored), and the read of
  the sidecar’s declared paths in
  [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md).
  Two facts make this more than a session-option corner:

  - **The fallback was `TRUE` until yaml 2.3.0**, which yaml’s own NEWS
    records as “Made `eval.expr` default to `FALSE`” (the argument
    itself arrived in 2.1.19), and DESCRIPTION’s floor is
    `yaml (>= 2.2.0)`. So on a yaml 2.2.x install those reads ran an
    `!expr` tag with no option set at all. Measured with yaml 2.2.2
    built from CRAN’s archive and no option set: the previous
    closure-path read and the previous remote rules read both ran a
    tag’s [`file.create()`](https://rdrr.io/r/base/files.html), and
    neither does now. The explicit argument works across the whole
    declared range, so the floor stays where it is.
  - **Most of that input is somebody else’s.** The sidecar is package
    content, which the closure producer already treats as untrusted, and
    the rules document arrives over the network whenever the schema
    source is `"auto"` or `"remote"`.

  A tag now reaches the caller as its text: `!expr f()` in a sidecar
  field reads as the string `"f()"`, as it already did under yaml 2.3.0
  or later with the option unset. The one difference such a session sees
  is that yaml’s own warning (“Evaluating R expressions (!expr) requires
  explicit `eval.expr=TRUE` option”) no longer appears, because the
  argument is now given. `tests/testthat/test-yaml-expr-guard.R` walks
  the namespace and the R/ sources, top-level code included, and fails
  on any call to `yaml.load()`, `read_yaml()` or `yaml.load_file()` that
  does not pass the literal `eval.expr = FALSE`, and gives each of the
  six reads a real tag with the option turned on. Each of those six
  tests was shown failing against its unfixed read. The sixth read was
  not on the item’s own list of 2026-09-12: it arrived four days later
  with the closure producer, which is exactly the case the two scans are
  there to catch. **Mirror:** nothing to port. metasalmonpy already
  never evaluates a tag here: its sidecar reads use PyYAML’s
  `SafeLoader`, its rules reads a regular-expression scan, and its SSSOM
  reader a subset parser, which hub item B-189 is to pin with a test.

- **A hand-picked accept now reaches the decision record** (hub item
  B-176). `accept_suggestion(review, column, role, iri = "...")` is the
  supported escape hatch for a term retrieval never surfaced, and a
  shortlist match was the only way
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  ever wrote an `accepted` row to `semantic_suggestions.csv`. So a
  hand-picked IRI reached `column_dictionary.csv` and nowhere else:
  every candidate in its slot was written `not_selected`, no row was
  `accepted`, no row carried the IRI, and the next
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  replayed nothing, with `include_filled` either way. The slot left the
  queue only because its field was now filled, not because the answer
  had been remembered. Two things that read the record lost it too:
  `apply_semantic_suggestions(strategy = "reviewed")`, fed the package’s
  own `semantic_suggestions.csv`, re-applied nothing to that slot, and
  `create_sdp(prune = TRUE)` counted no decision to warn about before
  deleting the file.

  The accepted IRI now gets **its own row**, carrying the slot’s
  addressing columns (so a code-level slot keeps its `code_value`) and
  `source = "user"`, with every column that describes a candidate –
  `label`, `ontology`, `definition`, `score`, the retrieval trace – left
  empty. Relabelling an existing candidate instead would make the file
  say the reviewer chose a term they did not, with that row’s label,
  definition and score describing another term. The row goes at the
  **head** of its slot, not the end of the file:
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  derives `rank` from file position and drops everything past
  `max_candidates` (5 by default), so behind a full shortlist an
  appended record ranks 6 or lower and is filtered straight back out. At
  the head it ranks 1, which is also what makes a replayed
  `accept_suggestion(..., rank = 1)` re-accept the term actually chosen.
  A second hand-picked accept on the same slot demotes the first to
  `not_selected`. Re-applying the same review, or the review rebuilt
  from the package, leaves every written byte of a slot decided this way
  as it was.

  **[`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
  does not count that row as gap evidence.** A gap row claims retrieval
  found no `smn` term, and the recorded row is a reviewer’s decision,
  not something a search returned. Counted, its blank `search_query`
  made it a target of its own whose only candidate was not `smn`, so a
  post-review `semantic_suggestions.csv` passed as `suggestions`
  reported an ontology gap for the slot the reviewer had just filled.
  The slot’s own retrieval candidates are weighed exactly as before.

  A port, not a deviation: metasalmonpy had the same defect in the same
  shape and fixed it first ([metasalmonpy pull request
  28](https://github.com/salmon-data-mobilization/metasalmonpy/pull/28),
  hub item B-126), and both now record the same row, so no
  parity-register row is owed. The gap-evidence exclusion is R’s alone
  for now: metasalmonpy’s
  [`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
  still counts the row it has recorded since [pull request
  28](https://github.com/salmon-data-mobilization/metasalmonpy/pull/28),
  and the same fix is owed there.

- **[`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  now lists a draft `REVIEW:` IRI that strict validation refuses** (hub
  item B-174). Its contract is that when the last row it prints is gone,
  `validate_salmon_datapackage(require_iris = TRUE)` passes, and in
  0.5.0 that failed for the most ordinary unfinished package: one whose
  semantic review was left partly undecided. A `REVIEW:`-prefixed IRI is
  not blank and is not one of the three `MISSING ...:` /
  `REVIEW REQUIRED:` placeholder spellings, so the scan’s test for an
  unfilled value passed over it and
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  printed “No outstanding metadata.” for a package strict validation
  then refused. Every IRI field strict validation sweeps was affected –
  including the four measurement IRIs and `observation_unit_iri`, which
  the scan did visit, with a test that could not see the marker.

  A marker is now listed wherever strict validation refuses one, with
  the `set_sdp_*()` call that replaces it: in any schema-declared
  `*_iri` field of `dataset.csv`, `tables.csv` and `codes.csv`, and in
  the six semantic IRI fields of `column_dictionary.csv`. The six are
  read from the list
  [`validate_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_dictionary.md)
  sweeps, not from the schema. So when a schema selected through the
  options declares a seventh dictionary `*_iri` field, a marker there is
  not listed, because strict validation accepts it (raised in the Codex
  review of
  [\#144](https://github.com/salmon-data-mobilization/metasalmon/issues/144)).
  A marker in a `*_iri` column the schema does not declare is still not
  listed, because it has no setter to print (hub item B-185).

  The fix is a second test for the marker rather than a wider
  placeholder test, because other callers depend on the placeholder
  test’s narrowness. It is pinned by marking each declared `*_iri` field
  of all four metadata files in turn, on a package that otherwise
  passes, and asserting that the scan lists it exactly when strict
  validation refuses it. A second test does the same for a configured
  schema’s extra dictionary field.

  metasalmonpy fixed the same scan defect in [pull request
  28](https://github.com/salmon-data-mobilization/metasalmonpy/pull/28).
  B-177 subsequently added `dataset.csv` and `codes.csv` to R’s strict
  validator and review scan under Brett’s 2026-09-23 ruling. The Python
  validator and its dataset scan still owe the matching change under
  B-230, tracked as a port in `knowledge/parity-deviations.md` rather
  than a register row.

- **`apply_salmon_dictionary(strict = TRUE)` now stops on the coercion
  failure it used to let through, and the codes step names the values it
  blanks** (backlog
  [\#55](https://github.com/salmon-data-mobilization/metasalmon/issues/55),
  hub item B-55). Both were silent losses in one call.

  - **A value R only warns about is now a coercion failure.**
    `as.integer("abc")` and `as.numeric("1,5")` do not error. They warn
    and return `NA`. The coercion block handled `error` alone, so under
    the default `strict = TRUE` a column typed `integer` or `number`
    holding such a value came back with `NA` in its place and R’s
    generic *“NAs introduced by coercion”* beside it, and never reached
    the abort that `strict` promises. A warning is now a failure too.
    `strict = TRUE` aborts, naming the column and the type, and for a
    failure R only warned about, each value that did not convert.
    `strict = FALSE` warns and keeps the column as character, which is
    what the argument has always documented; it too returned the `NA`s.
    A missing or blank value is not a failure.
  - **A value that is not in its column’s code list is reported.** The
    codes step makes the column a factor whose levels are the code list,
    so an unlisted value has no level and becomes `NA`, and it used to
    do that without a word. It now warns, naming each distinct unlisted
    value, under either value of `strict`: `strict` governs type
    coercion, and the defect was the silence, not the conversion, which
    is unchanged. Blank strings count as missing and are not named.

  Two tests pinned the old behaviour. One asserted that `strict = TRUE`
  returned `NA` for `"not-a-number"`, beside a comment saying the
  handler “only triggers on actual errors, not warnings”. Both now
  assert the documented contract.

  **Not covered, because it is a different mechanism:** a coercion that
  loses a value without signalling anything still passes
  `strict = TRUE`. [`as.logical()`](https://rdrr.io/r/base/logical.html)
  returns `NA` for `"yes"` with no warning,
  [`as.Date()`](https://rdrr.io/r/base/as.Date.html) does the same for a
  value after a parseable first one, and `as.integer("3.7")` truncates
  to `3`. None of them raises a condition for a handler to catch.

  **Mirror:** the coercion half brings R to where metasalmonpy already
  was, because its `_coerce_series()` raises on these values under
  `strict=True`. Its codes step still blanks an unlisted value silently,
  and that half is owed there as a port (see
  `knowledge/parity-deviations.md`).

- **The call
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  prints for a measurement column’s own slot now runs when the column
  has a code list** (hub item B-151). A measurement column’s
  `entity_iri` and `constraint_iri` targets share their roles with the
  `codes.csv` targets of its codes, and an omitted `code_value` matches
  every code. So the column’s own slot printed
  `accept_suggestion(review, "spawner_count", "entity", rank = 1, table = "spawners")`,
  which matched that slot and every code’s slot and aborted with *“That
  column and role match more than one review slot”*; its
  [`reject_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  line did the same. Reproduced through
  `create_sdp(semantic_code_scope = "all")` with a two-code sentinel
  list on a count column: 6 of the 33 printed calls aborted. The abort’s
  own list of arguments to add was no way out either, because the option
  it offered for the column’s slot was the `table =` the call already
  carried.

  A blank `code_value` now selects the slots that belong to no code:
  `accept_suggestion(..., code_value = "")`, or `code_value = NA`,
  selects the column’s own slot. It never selects a code’s slot,
  including one whose `codes.csv` row leaves `code_value` empty because
  it supplies `vocabulary_iri`, which the codes schema allows.
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  prints `code_value = ""` whenever `table` alone would not select the
  column’s own slot, and the refusal offers it too. An omitted
  `code_value` still matches every code, as before, so no call an
  earlier version printed resolves to a different slot now. Reading the
  omission as “no code value” instead, the other way to fix this, would
  have changed what every code slot’s call printed without a
  `code_value` resolves to.

  One case is not fixed here. A code slot whose `codes.csv` row has no
  code value has no call of its own that tells it apart from another
  slot of the same column, role and table, such as a measurement
  column’s own slot. Its printed call still refuses as ambiguous, as it
  did before, and never decides the other slot. Set that row’s
  `term_iri` in `codes.csv` directly.

  **Mirror:** metasalmonpy prints the same ambiguous call and pins it as
  a known limitation shared with R. Its matcher already read
  `code_value=""` as “no code value”, where R aborted with *“No review
  slot matches”*, but it also matched a code slot whose row has no code
  value. The printed call, the refusal and that part of the matcher are
  owed there as a port, with the pin’s removal.

- **[`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  searches each distinct query, role and sources tuple once, where it
  searched once per target row** (backlog
  [\#56](https://github.com/salmon-data-mobilization/metasalmon/issues/56),
  hub item B-56). Rows repeat a tuple whenever tables share a column or
  columns fall back to the same unit query: four tables carrying the
  same two columns are 40 targets and 9 distinct tuples, and all 40 were
  searches. Now 9 are. A `search_fn` you supply is therefore called
  fewer times, and a counting or logging one will see it. What each row
  gets is unchanged: its candidates, their order and every attribute of
  the result are [`identical()`](https://rdrr.io/r/base/identical.html)
  to before on that fixture and on the bundled example package. The
  saving lasts for one call only, so it is not a cache and never
  outlives a change of settings. An answer whose diagnostics say a
  source did not answer is never reused, and the next row with that
  tuple searches again, as
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  already refuses to cache a degraded lookup. The LLM review’s retry
  searches are unchanged.

  **Mirror:** metasalmonpy’s
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  still searches once per target row, and the change is owed there as a
  port.

- **[`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  now refuses an `iri` that is only the `REVIEW:` marker** (hub item
  B-219). It checked that `iri` was not empty before stripping the
  marker, so `accept_suggestion(review, column, role, iri = "REVIEW:")`
  passed the check. So did every other spelling the strip removes, in
  any case and with whitespace before or after the colon. The accept
  recorded an IRI that named no term.
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  then cleared the field, whatever it held, and gave a cleared
  `term_iri` a `term_type` anyway. It marked every retrieved candidate
  `not_selected` and wrote an `accepted` row with an empty `iri` to
  `semantic_suggestions.csv`, which the next
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  drops, so the slot came back undecided. The check now reads the value
  after the strip, which is the value the decision records, and the
  refusal says that the marker was removed and nothing followed it. An
  `iri` with a term after the marker is accepted as before and recorded
  without the marker.

  **Mirror:** metasalmonpy’s
  [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  checks in the same order and records the same empty accept for every
  spelling its own strip removes. The fix is owed there as a port (see
  `knowledge/parity-deviations.md`).

- **Naming a shortlisted candidate’s IRI in `accept_suggestion(iri = )`
  now writes that candidate’s `term_type`** (hub item B-221). The accept
  was recorded on the slot’s first row.
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  takes `term_type` from the row a decision sits on only when that row
  carries the accepted IRI, and writes `skos_concept` otherwise. So
  hand-picking the IRI of a candidate below rank 1 wrote `skos_concept`,
  whatever that candidate was. The review rebuilt from the package
  replays the same decision on the candidate’s own row, and re-applying
  it wrote the candidate’s type. So one decision changed
  `column_dictionary.csv` and `datapackage.json` between two applies.
  With an `owl_class` candidate at rank 2, the first apply wrote
  `skos_concept` and the re-apply `owl_class`. An `iri` that a candidate
  in the review’s shortlist carries, compared without the `REVIEW:`
  marker, is now recorded on that candidate’s row. It is the same
  decision as `rank = <its rank>`, and applying, rebuilding and
  re-applying it writes the same bytes. A candidate stored with the
  `REVIEW:` marker on its IRI now writes its own `term_type` too, by
  `iri =` and by `rank =` alike. The writer compared that stored IRI,
  marker and all, with the unmarked IRI the decision records, so it
  never recognised the candidate and wrote `skos_concept`. The record in
  `semantic_suggestions.csv` now reads a candidate’s IRI the same way,
  trimmed as well as unmarked. A quoted IRI keeps a trailing newline
  through
  [`read_csv()`](https://readr.tidyverse.org/reference/read_delim.html),
  so the record missed such a candidate and gave the IRI a hand-picked
  row instead, which the rebuilt review replayed as `skos_concept`. An
  IRI that no candidate in the shortlist carries still writes
  `skos_concept`, as before. That includes hub item B-176’s case, a term
  the reviewer typed whose type nothing records.

  **Mirror:** metasalmonpy’s
  [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  also records `iri=` on the slot’s first row, and its writer falls back
  to `skos_concept` the same way, marked candidates included, so the fix
  is owed there as a port (see `knowledge/parity-deviations.md`).

- **The semantic review no longer records, by any route, an accept whose
  IRI is empty or still a `REVIEW:` marker** (hub item B-246). Hub item
  B-219 closed one route, `accept_suggestion(iri = )`. Three more stayed
  open, and one message misdirected:

  - [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    queued a shortlisted candidate whose `iri` was only the marker,
    because it tested only that `iri` was not blank.
    `accept_suggestion(rank = )` then recorded an accept with an empty
    IRI, in every spelling the strip removes. Such a candidate is no
    longer queued. In a slot that held one, the candidates after it now
    rank one place higher, as they already did after a candidate with a
    blank IRI. A review saved by an earlier version, or edited by hand,
    can still hold one, so `rank =` now refuses a candidate whose IRI
    names no term.
  - A recorded accept of such a candidate came back in the next review
    as an accept with an empty IRI. It is no longer replayed, so the
    slot is asked again. A recorded reject is still replayed from such a
    candidate, and now from one with a blank IRI too, because rejecting
    a slot names no candidate. A slot whose only candidate was blank
    used to lose its rejection and reason from `include_filled = TRUE`.
    The console prints no accept call for such a candidate, since the
    call would be refused.
  - The strip removes one marker, so
    `accept_suggestion(iri = "REVIEW: REVIEW:")` recorded the IRI
    `REVIEW:`. An `iri` that is still a marker once one is removed is
    now refused, a shortlisted candidate carrying one is not queued, and
    `rank =` refuses one that a review still holds.
  - [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    listed a suggestion row with no IRI under *“Some suggestions target
    fields this review cannot decide”*, naming a field the review does
    decide, and said to edit it in the metadata CSVs directly. A package
    where an accept before B-219 recorded an empty IRI printed that on
    every review. A row with no IRI offers nothing to accept, and it is
    now dropped without a message. Fields the review cannot decide are
    still listed.

  Which spellings count as the marker is unchanged: these checks use the
  same strip and detector as before.

  **Mirror:** metasalmonpy’s review console has the same defects (the
  replay was read there, not run), and the fix is owed there as a port
  (see `knowledge/parity-deviations.md`).

- **A `codes.csv` row with no code value gets no semantic suggestions,
  and the review no longer queues a slot it could not address** (hub
  item B-276; ruled by Brett 2026-09-25). The codes schema lets a row
  leave `code_value` empty when it supplies `vocabulary_iri`, and
  defines `term_iri` as the term that `code_value` represents, so such a
  row has no code value for a term to represent. Target discovery still
  gave it a code-level target, so
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  wrote suggestions for it and
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  queued its slot. No argument told that slot apart from the column’s
  own slot of the same role, so wherever the column had one, the calls
  printed for it refused as ambiguous: the case the B-151 entry above
  leaves open.

  - Discovery now forms no target for such a row, in any role, so
    [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
    and
    [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
    write no suggestion for it. A row of the same column that has a code
    value keeps its targets. Empty means `NA`, or text that is blank
    once trimmed; the text `NA` is a code value.
  - [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
    leaves such a row out of the queue when a `semantic_suggestions.csv`
    written before this change still carries its candidates, whichever
    key spelled its empty value. The rows stay in the file. The queue
    leaves them out with `include_filled = TRUE` too, and does not
    replay a decision recorded on them.
  - Every call the review prints for such a column now runs. Where the
    row was the column’s only code, the call for the column’s own slot
    no longer needs `code_value`. A call an earlier version printed for
    the row’s own slot stops with *“No review slot matches that column
    and role”* where it used to run; where it used to refuse as
    ambiguous, it can now select the column’s own slot of that role.
    Paste calls from a fresh
    [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md).

  **Mirror:** metasalmonpy’s target discovery gives such a row a target
  too, and the fix is owed there as a port (see
  `knowledge/parity-deviations.md`).

- **The publication vignette no longer leads a reader to add a ledger
  row that stops their package publishing** (hub item B-192).
  `vignettes/post-review-package-publication.Rmd` described the
  canonical review target set as the measurement set *plus* each table’s
  `observation_unit_iri`, which holds in one direction only. The
  measurement set includes every `sosa:usedProcedure` reached through a
  code value, and the review targets never do:
  `.ms_eml_canonical_review_targets()` reads only the dictionary and
  `tables.csv`, and never calls the used-procedure resolver that the
  measurement set calls. So a reader who followed the sentence and added
  a `reviewed_semantic_selections.csv` row for such a procedure had it
  refused by
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  and
  [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md),
  whose ledger gate accepts exactly the canonical target set, while
  `validate_salmon_datapackage(require_iris = TRUE)` went on passing.
  The vignette now describes the review target set on its own terms and
  says both directions: an `observation_unit_iri` is a review target and
  not a vocabulary term, and a code-resolved procedure is a vocabulary
  term and not a review target. No code changed.
  [`write_sdp_semantic_closure()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_semantic_closure.md)
  writes the ledger from the canonical target set, so a ledger it wrote
  never carried the row; only a hand-edited one could.

  **Mirror:** metasalmonpy corrected the same passage first, in pull
  request 31, because its `guides/semantic-review.qmd` was transcribed
  from this vignette. This is the R half following it.

- **[`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  reports a placeholder in an IRI field once, and the call it prints for
  that row runs** (hub item B-211). A `MISSING METADATA:`,
  `MISSING DESCRIPTION:` or `REVIEW REQUIRED:` placeholder in
  `tables.csv`’s `observation_unit_iri`, or in a measurement column’s
  `term_iri`, `property_iri`, `entity_iri` or `unit_iri`, came back as
  two rows. The scan’s field loop reported it with reason `placeholder`,
  as it does a placeholder in any field. The check for a blank one of
  those fields then reported it again with reason `iri`, because its
  test counts a placeholder as unfilled. The
  [`set_sdp_table()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  or
  [`set_sdp_column()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  call printed for the row named the field twice, so evaluating it
  failed with *formal argument “observation_unit_iri” matched by
  multiple actual arguments*. Measured on hub `main` `643209c` with one
  placeholder planted in each file: two rows for each field, both
  printed calls failed that way, and the console counted 16 fields still
  blocking strict validation where there were 14. Each field now comes
  back once, as a placeholder, and its call runs. A blank IRI field is
  still reported once with reason `iri`, and so is one still carrying a
  `REVIEW:` marker.

  The scan now keeps one row per field of each metadata row, and the
  first check to report a field keeps it. So the same holds whichever
  two checks find one field. Under a schema selected through the options
  that calls `unit_iri` required, a blank one on a measurement row came
  back as `required` and as `iri`, and its call failed the same way. It
  now comes back once, as `required`. No shipped schema calls an IRI
  field required, and nothing in the package writes a placeholder into
  an IRI field, so only a hand-edited package reached either.
  `tests/testthat/test-sdp-field-setters.R` plants a placeholder, a
  blank and a `REVIEW:` marker in turn, and pins the required-IRI case
  with a configured schema. Each test runs the printed calls, and the
  placeholder and required-IRI tests failed on the scan as it stood.

  The console’s footer now counts IRI gaps by field, not by the reason a
  row kept. So an IRI field reported as a placeholder, or as `required`,
  still counts as an IRI. And when every IRI gap is a placeholder, the
  line pointing at
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  still prints. Counted by reason, that line dropped out once each field
  came back once. A test pins it with every IRI gap a placeholder.

  **Mirror:** metasalmonpy fixed the same defect first, with the same
  rule (hub item B-212, [metasalmonpy pull request
  49](https://github.com/salmon-data-mobilization/metasalmonpy/pull/49)),
  so the two packages report the same rows. Its suite does not pin the
  required-IRI case. A defect the two packages shared is not a
  deliberate difference, so it opens no parity-register row.
  metasalmonpy’s footer still counts IRI gaps by reason, so the footer
  change is owed there as a port, hub item B-244 (see
  `knowledge/parity-deviations.md`).

- **[`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  now reads a canonical SSSOM/TSV file, which leaves the built-in
  prefixes out of its `curie_map`** (hub item B-233). The reader looked
  every CURIE prefix up in the file’s own `curie_map` and refused any it
  did not find, so `skos:exactMatch` in a file that did not declare
  `skos` stopped with *uses unknown CURIE prefix “skos”*. The SSSOM
  specification allows exactly that file: `owl`, `rdf`, `rdfs`,
  `semapv`, `skos`, `sssom`, `xsd` and `linkml` are built-in, they “MAY
  be omitted from the curie_map”, and a canonical SSSOM/TSV writer “MUST
  NOT include” them. As `mapping_justification` is required and is
  always a `semapv:` CURIE, every canonical file with a mapping in it
  was refused. The eight are now accepted undeclared. Every other prefix
  still has to be declared, since SSSOM/TSV parsers “MUST reject a file
  with undeclared, non-built-in prefix names”.

  One kind of file that used to be accepted is now refused: a
  `curie_map` that declares a built-in prefix with a different
  expansion, such as `skos` with
  `https://www.w3.org/2004/02/skos/core#`. The specification says a
  declared built-in “MUST point to the same IRI prefixes” as its table,
  and the old reader, which knew no built-ins, read such an entry as an
  ordinary declaration. The rule sits with the other CURIE checks, so it
  holds in
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  and for an in-memory set passed to
  [`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md),
  which is refused before anything is written, and `validate = FALSE`
  skips it as it skips them. The rules are in the model’s Identifiers
  section and the table in the introduction’s IRI prefixes section
  (<https://mapping-commons.github.io/sssom/1.0/spec-model/#identifiers>,
  <https://mapping-commons.github.io/sssom/1.0/spec-intro/#iri-prefixes>),
  unchanged in the SSSOM 1.1 draft.

  **Mirror:** metasalmonpy’s reader refuses the same canonical files. It
  is owed there as a port, hub item B-234, and not registered as a
  deviation.

- **`DESCRIPTION` now declares the Python toolchain that
  `dwc_dp_build_descriptor(validate = TRUE)` runs** (backlog
  [\#57](https://github.com/salmon-data-mobilization/metasalmon/issues/57),
  hub item B-57). Validation writes a Python script, runs it with the
  interpreter the `python` argument names, and imports the
  `frictionless` Python package. Neither is an R dependency, and nothing
  in the package’s metadata said they were needed. `SystemRequirements`
  now names both and says they are optional. What the function does with
  the validation result is unchanged: it still prints the report and
  returns the descriptor whatever the report says. That is hub item
  B-300.

  **Mirror:** metasalmonpy imports `frictionless` in-process, and its
  `pyproject.toml` does not declare it, not even as an optional extra.
  The declaration is owed there as part of hub item B-302.

- **`suggest_semantics(llm_assess = TRUE)` now shows the LLM as many
  candidates as `llm_top_n` says** (backlog
  [\#57](https://github.com/salmon-data-mobilization/metasalmon/issues/57),
  hub item B-57). The LLM can only be shown what retrieval kept, and the
  direct call kept `max_per_role` candidates per role, so the documented
  `llm_top_n` default of 5 silently became the `max_per_role` default
  of 3.
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  and
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md)
  already widened retrieval to the larger of the two, and the direct
  call now does the same. With `llm_assess = TRUE`,
  `semantic_suggestions` therefore keeps up to
  `max(max_per_role, llm_top_n)` rows per role where it kept up to
  `max_per_role`. Without `llm_assess` nothing changes.

  **Mirror:** metasalmonpy’s
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  has the same defect. Under the same defaults its first review round
  shows the LLM 3 candidates per role, measured on `main` `f1f7230`. The
  widening is owed there as a port, hub item B-302.

- **[`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  now checks what each parallel search worker delivered** (backlog
  [\#57](https://github.com/salmon-data-mobilization/metasalmon/issues/57),
  hub item B-57). When parallel search is on, the default outside
  Windows, the sources after `smn` and `gcdfo` are searched in forked
  [`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html)
  workers, and each worker’s result was read without a check that it had
  delivered one. A worker that died, the way an out-of-memory kill or a
  crash in a native library ends one, dropped its source silently. It
  left no diagnostic row and no *did not answer* warning, and the
  incomplete result was cached and read as complete. An error that
  escaped a worker aborted the whole search with
  `$ operator is invalid for atomic vectors`. Either is now recorded as
  an error from that source, the way a source that errors is already
  recorded. So
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  warns that the source did not answer and does not cache the result.

  **Mirror:** metasalmonpy does not have this defect. Its
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  searches its sources one after another, so there is no worker to fail.

- **The ICES find helpers search the columns a response has, where a
  missing one was an error** (backlog
  [\#57](https://github.com/salmon-data-mobilization/metasalmon/issues/57),
  hub item B-57).
  [`ices_find_code_types()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_find_code_types.md)
  and
  [`ices_find_codes()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_find_codes.md)
  guarded each column they search with `.data$col %||% ""`, which guards
  nothing: inside a data mask a missing column is an error, never
  `NULL`. So a response with no `longDescription` column aborted the
  search with *Column `longDescription` not found in `.data`*. An answer
  with no rows aborted it too, because it reaches the helpers as a
  tibble with no columns at all. A missing column now reads as empty
  text, as a missing value already did, and an answer with no rows gives
  an empty result.
  [`ices_codes()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_codes.md)
  now returns the rows of a response with no `key` column, with an `NA`
  detail `url`, where it aborted. A failed request still gives the same
  empty result as an empty answer, as
  [`ices_code_types()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_code_types.md)
  and
  [`ices_codes()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_codes.md)
  always have, so an empty result does not say whether ICES answered.
  The next entry adds the warning that tells the two apart (hub item
  B-377).

  **Mirror:** metasalmonpy already behaves this way. Its helpers fill a
  missing column with `""` and return an empty frame for an empty or
  failed response, and its own tests use a response with no
  `longDescription`. R has moved to match it, so nothing is owed there
  and no register row is needed.

- **The ICES helpers warn when the request fails, so an empty result no
  longer hides an outage** (hub item B-377).
  [`ices_code_types()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_code_types.md),
  [`ices_codes()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_codes.md),
  [`ices_find_code_types()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_find_code_types.md)
  and
  [`ices_find_codes()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ices_find_codes.md)
  returned the same empty tibble for a request that failed as for an
  answer with no rows, and nothing warned, so during an outage a user
  asking for a code list was told there was none. `.safe_json()` did
  record the failure, but as a condition with no default handler, and
  the ICES helpers installed none. A refused connection, an HTTP error
  status, a timeout, or an answer that is not JSON now gives a warning
  that names the request, with any secret in it redacted, and says what
  failed. The result is still the empty tibble, and an answer with no
  rows still gives it with no warning. A timeout also keeps the warning
  it already had.

  It is a warning and not an error because the return value does not
  change: the list helpers have always returned the empty tibble for a
  failed request, the find helpers have since B-57, and a caller that
  expects a data frame keeps getting one.
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  answers the same problem the same way, with a warning that a source
  did not answer.

  **Mirror:** metasalmonpy’s helpers return an empty frame for a failed
  request with no warning, measured by the second 2026-09-25 queue sweep
  on its `main` at `056fccc`. The warning is owed there as a port, hub
  item B-378.

- **[`verify_sdp_semantic_iris()`](https://salmon-data-mobilization.github.io/metasalmon/reference/verify_sdp_semantic_iris.md)
  reports a malformed IRI as malformed again under Ubuntu’s patched
  libcurl.** Ubuntu’s libcurl security update 8.5.0-2ubuntu10.16
  (2026-10-12) cannot read the effective URL of a request whose URL it
  rejected, and says “Out of memory”. The default requester read that
  before the transfer’s own failure, so it tried a malformed IRI three
  times and recorded “Out of memory” as a transient error. It now
  records the transfer’s reason after one attempt, as on every other
  libcurl. The existing malformed-URL test in
  `tests/testthat/test-semantic-iri-verification.R` failed under the
  update and passes with the change. metasalmonpy’s requester uses
  HTTPX, not libcurl, and needs no change.

### Changed

- **[`write_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_sssom.md)
  writes canonical SSSOM/TSV, so every mapping set’s bytes change, and
  with them every `mapping-sets.json` sha256** (hub B-350; ruled by
  Brett 2026-09-25 for the next minor version, both packages together).
  The metadata block now has no space after `#`, writes a scalar plain
  unless a YAML reader would read it back as something other than the
  same string (so `sssom_version: "1.1"` stays quoted), puts `curie_map`
  second as the MappingSet slot table does, writes a multivalued slot as
  a block sequence, and leaves built-in and unused prefixes out of
  `curie_map`, leaving the slot out entirely when nothing is left. In
  the table, a cell is quoted only when it contains a double quote,
  `confidence`, `reviewer_agreement` and `similarity_score` are rounded
  to at most three decimals, and a missing value sorts before a present
  one. Slots are not condensed, because condensation is the inverse of
  propagation, which this profile does not do.
  [`read_sssom_mapping_set()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_sssom_mapping_set.md)
  reads every file it writes: it now accepts a set with no `curie_map`
  and strips RFC 4180 quoting from a well-formed quoted cell, while a
  cell an earlier version wrote with a bare `"` inside it still reads
  byte for byte, and
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  still accepts a package in the earlier form. metasalmonpy’s writer
  keeps the earlier bytes until its half, B-351, lands, so for now the
  two packages do not write byte-identical mapping sets.

- The publication guide distinguishes strict SDP validation and folder
  sharing from the reviewed closure and EML facts required for EML/KNB
  export or deposit. Closure comments describe the ledger’s field
  coverage accurately (hub B-262).

- **[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  no longer write a licence placeholder.** A blank `license` in
  `metadata/dataset.csv` used to be filled with *“MISSING METADATA: add
  dataset license (for example, CC-BY-4.0).”*, and it now stays blank.
  This is the writer half of making the dataset licence recommended
  rather than required in the SDP specification ([smn-data-pkg PR
  12](https://github.com/salmon-data-mobilization/smn-data-pkg/pull/12);
  Brett, 2026-09-26: most datasets assign none). A blank licence states
  that none was granted, and `datapackage.json` then carries no
  `licenses`, just as it carried none for the placeholder. The other
  prompts are unchanged, because they fill fields the schema requires.

  **Strict validation still requires a licence for now.** \[corrected
  2026-09-27: no longer, since hub item B-198 re-vendored the bundle
  from `sdp-0.3.2`; see its entry below.\] metasalmon reads the
  requirement from its bundled SDP schema, which is re-vendored, with
  the remote pin, only from a specification release (hub item B-198).
  Until that release arrives here,
  `validate_salmon_datapackage(require_iris = TRUE)` reports a blank
  licence as a blank schema-required field rather than as a placeholder,
  and
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  prints the
  [`set_sdp_dataset()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  call that fills it.

  **A package written before this change keeps its placeholder,** and
  strict validation refuses it, as it always has. State the licence the
  publisher granted, or clear the field with
  `set_sdp_dataset(path, license = NA)`, which passes once the licence
  is optional. Neither a placeholder nor a `REVIEW:` marker ever becomes
  a `datapackage.json` `licenses` entry: the placeholder is left out,
  and the writer refuses the marker.

- **The vendored SDP rules bundle is re-vendored for the reworded SOSA
  Procedure rules** (backlog
  [\#106](https://github.com/salmon-data-mobilization/metasalmon/issues/106),
  hub item B-106; ruled by Brett 2026-09-14, `knowledge/questions.md`
  Q47). `inst/extdata/schema/sdp.rules.yaml` is a byte-for-byte copy of
  `smn-data-pkg`’s `schema/sdp.rules.yaml`, and this is the copy half of
  that change – paired with [smn-data-pkg PR
  8](https://github.com/salmon-data-mobilization/smn-data-pkg/pull/8),
  which merged first as `bb71c8b`. Nothing was hand-edited on this side;
  the copies were identical before (md5 `3c702a37...`) and are identical
  after (md5 `f94d6c8f...`, git blob `489d46a0`), which is the property
  `knowledge/orientation.md` asks for when it says to keep them in step
  by re-vendoring from upstream rather than hand-editing either side.

  **The rationale is no longer in the file, and the pointer it leaves
  behind is an upstream path.** Brett asked on 2026-09-15 that the
  reasoning not clutter the rules, so upstream moved it to
  `docs/adr/0002-sosa-procedure-reachability.md` and left a two-line
  comment naming that file and the unresolved outcome’s retirement
  condition. metasalmon vendors the schema and not upstream’s `docs/`,
  so a reader of `inst/extdata` who follows that pointer will not find
  the file here; it resolves in `smn-data-pkg`. Vendoring the ADR too,
  or rewriting the comment, would both break the byte-identity this
  entry rests on, so neither was done. *Retires when:* the vendored
  bundle carries its own rationale pointer that resolves inside this
  package, or `knowledge/orientation.md` records that a vendored file’s
  internal paths are upstream’s and are expected not to resolve.

  What the upstream rewording says, because the package ships the text
  and a reader of `inst/extdata` will not have the upstream changelog:
  `methods_are_sosa_procedures` and `row_varying_procedures_use_codes`
  now state **reachability**. A method or protocol IRI, and every
  `codes.csv` `term_iri` on a component bound with `sosa:usedProcedure`,
  is **declared by** a shared vocabulary and **reaches** a resource
  carrying `rdf:type sosa:Procedure` by a `skos:broader` path of **zero
  or more steps** – so a directly typed IRI passes as the zero-length
  case. The phrase “resolves to” is gone, because it read as a per-IRI
  HTTP dereference and neither `smn` nor `gcdfo` is served for one. An
  asserted `skos:broader`, `skos:broadMatch` or any other sub-property
  of `skos:semanticRelation` whose other side is an `owl:Class` is
  refused by name: SKOS S19-S22 give every such property `rdfs:domain`
  and `rdfs:range` `skos:Concept`, so the edge entails that the OWL
  class is a `skos:Concept` and entails nothing about anything being a
  Procedure. Estimate-type and data-quality vocabularies are named as
  never being method vocabularies – a Hyatt (1997) estimate type
  (`gcdfo:Type1`-`gcdfo:Type6`) or an ordinal quality or reliability
  rating says how good a value is, not how it was produced.

  **No observable behaviour changes in this package, and that is the
  defect rather than a reassurance.** Nothing in `R/` reads a rule
  `description`: `.ms_load_sdp_schema()` uses the document’s `version`
  and `profile` and no rule text, and both reworded rules are among the
  three that backlog
  [\#48](https://github.com/salmon-data-mobilization/metasalmon/issues/48)
  (hub item B-48) measured as loaded and never executed. B-48 builds its
  dispatch on this text; no rule `id`, `severity`, `version` or
  `profile` changed, because that test keys on rule ids.

- **The SDP schema pin and the vendored bundle move to the `sdp-0.3.2`
  release, together and byte for byte** (hub item B-198). `sdp-0.3.2` is
  the first smn-data-pkg release carrying Brett’s Q-51 ruling of
  2026-09-16, and on 2026-09-23 he ruled that metasalmon pins a release
  tag for it rather than a commit. `.ms_sdp_schema_pinned_base_url()`
  now names the `sdp-0.3.2` tag in place of `sdp-0.3.0`. Every file the
  schema loader reads – the six metadata schemas, the v0.3 profile and
  `sdp.rules.yaml` – is re-vendored from that tag with
  `git cat-file blob`, never edited by hand. Three of the eight change:
  `dataset.schema.json`, the profile and the rules. `sdp-0.3.2` is a
  patch release, so the profile keeps its `v0.3` path, and the profile,
  rules and schema URIs a written `datapackage.json` carries do not
  change. The `metasalmon.sdp_schema_base_url` option still overrides
  the pin.

  What a user can observe:

  - **metasalmon writes `sdp-0.3.2`.** A package written with a blank
    `spec_version` declares `sdp-0.3.2` in `metadata/dataset.csv` and in
    `datapackage.json`’s `sdp.specVersion`, because both are read from
    the bundle’s rules `version`, and
    [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
    stamps it too. Writing a package whose `dataset.csv` still names
    `sdp-0.3.0`, which every package written by 0.5.0 does, now prints a
    message, not a warning, saying that the file and the loaded schema
    differ, and the package carries both values. Clear `spec_version` to
    adopt `sdp-0.3.2`. The same holds for any difference in the patch
    number alone, because a patch release keeps the profile (Brett,
    2026-09-27). A declared version whose major or minor number differs,
    or that is not an `sdp-<major>.<minor>.<patch>` label, still warns.
  - **A licence is recommended, not required.** The bundled
    `dataset.schema.json` drops `constraints.required` from `license`
    and marks it `sdp:requirement: recommended` (smn-data-pkg pull
    request 12). Under the default options,
    `validate_salmon_datapackage(require_iris = TRUE)` accepts a blank
    licence, and
    [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
    no longer lists one. This is the release the licence entry above was
    waiting for. A placeholder in the field is still refused, as in
    every field.
  - **The schema in use admits the ISO instant.** `temporal_start` and
    `temporal_end` carry
    `^(\d{4}|\d{4}-\d{2}-\d{2}|\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z)$`
    in both the pinned and the vendored bundle. That is the spelling
    `datapackage.json` has written for a typed `POSIXct` since B-115, so
    for a four-digit year the descriptor and the profile no longer
    disagree. No validation outcome changes from the pattern alone,
    because nothing in `R/` reads `constraints.pattern` yet (hub item
    B-204).
  - **Two hints change.** When a placeholder carries no instruction of
    its own, such as a bare `MISSING METADATA:`,
    [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
    takes its hint from the schema’s field description. In
    `temporal_start` it now reads “Start of the period covered by the
    dataset: a year, a date, or an ISO 8601 instant in UTC.”,
    `temporal_end` reads the same with “End”, and `license` reads “Reuse
    license: an SPDX-style identifier, a license name, or a URL. Leave
    blank when none has been granted.”
  - **Semantic review packets record `sdp-0.3.2`.** A packet’s
    `pins.sdp_profile.version` is the vendored bundle’s version, so
    every packet’s `packet_id` changes. The conformance fixtures under
    `tests/testthat/fixtures/semantic-review/v1/` are regenerated with
    `scripts/build-semantic-review-fixtures.R`, and nothing else in them
    moved.

  **Online and offline sessions now load the same bytes.** Under
  `source = "auto"` the loader reads the pinned tag and falls back to
  the vendored bundle, and under the default options
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  and the `set_sdp_*()` setters read the vendored bundle in the tag’s
  place (hub item B-175). Until now the two differed in
  `sdp.rules.yaml`, which B-106 re-vendored from a later commit than the
  pin. A new manifest, `inst/extdata/sdp-bundle-manifest.json`, names
  the tag and the SHA-256 of each vendored file. A new offline test
  fails when a vendored file, the manifest’s file list or the pin
  disagrees with it, so a partial re-vendor or a hand edit fails without
  a network. A network test checks that the pinned tag serves every file
  byte for byte.

  A further new test checks the instant a written package carries
  against the pattern **read from the vendored bundle**, in both
  `datapackage.json` and `metadata/dataset.csv`. Every earlier check
  compared those two files with each other, which is how a typed instant
  went unseen while both broke the profile. The fixture uses four-digit
  years, because the pre-1000 spelling is hub item B-161’s question. The
  metasalmonpy half is hub item B-199.

### Internal

- **The hub worktree-removal check now verifies `HEAD` against the live
  `origin` branch tip** (hub item B-203). A single-branch clone can have
  a fully pushed work branch with no local
  `refs/remotes/origin/<branch>`; the old `--remotes` walk called every
  commit on that branch unpushed. The check in `HUB.md` now reads the
  exact branch SHA from `ls-remote`, fails closed when the branch or
  commit cannot be verified, and still reports genuinely unpushed
  commits. It does not remove a worktree.

- Hub claim, done, and help guidance explains coherent pull-request
  batches. Related items held by the same claim-holder token may share
  one lead worktree, implementation branch, and detailed report while
  retaining per-ID claims, handoff refs, and linked workpads. A
  substantial one-item capability is also ordinary; the one-item route
  remains in force until the hub policy and member `AGENTS.md` adopt
  batching.

- `scripts/ci-attempt-history.py` reports failures hidden by successful
  CI reruns using the Actions per-attempt endpoints. Counts explicitly
  distinguish runs from attempts; a caller-supplied, known
  failed-then-successful rerun checks API reach before JSON is emitted.
  API, schema or control failures stop the read (hub B-229).

- Hub queue lint rejects a narrow set of standalone present-tense queue
  facts in paragraph/list starts outside generated blocks (B-209):
  state, claimability and blockers. Historical, conditional and
  attributed prose stays readable; generated blocks keep their existing
  freshness check.

- Hub queue lint checks landed records for every Python item named in
  the mirror debt passages, including ports filed without a dependency
  (B-394). R blockers remain excluded; existing window and follow-up
  landings are recorded in the form the checker can read.

- **The CI metasalmonpy checkout is excluded from R source tarballs**
  (hub item B-268). `.Rbuildignore` now omits `.metasalmonpy-sibling`,
  the source of two R CMD check NOTEs about hidden files and
  non-portable paths. CI still checks out the sibling and exposes it
  through `METASALMONPY_PATH` for the parity register guard. A focused
  source-build test verifies the tarball exclusion.

- Hub queue lint refuses a dependency-linked Python port named in only
  one mirror debt passage (B-396). The intentional row-53 exception is
  scoped to its existing direction and records why it exists and what
  retires it.

- Automatic Claude review keeps its five-marker budget but only a
  verified completed nits-only review can suppress later rounds. Failed
  reviews and green skips cannot attest completion. Review prompts use
  source reads and existing review publication; broad interpreter and
  generic API grants are removed. Completion failures stay visible and
  token permissions are unchanged. Reference-index CI allows up to 30
  minutes for runner/dependency setup while retaining the same index
  assertion with its own five-minute limit; the old 15-minute job budget
  could expire before checking any topic.

- CI’s pak bootstrap makes up to three install attempts and verifies
  that pak loads before dependency installation begins. Exhaustion
  reports an infrastructure failure before package tests or R CMD check
  run (hub B-155).

- The hub queue linter rejects a nonempty `stream` that names no stream
  item. Stream names use the unpadded item number (`S-05` is `S5`);
  future stream items are accepted without editing a fixed list (hub
  item B-186).

- Failed Claude review checks now report a bounded count and fixed
  tool/command categories for denied calls. Raw inputs, paths, arguments
  and output remain hidden; denied calls still fail completion. No
  review permission or merge gate changes.

- `scripts/build-pkgdown.R --news-only` rebuilds the NEWS page and
  indexes under the existing pinned toolchain, avoiding a full site
  rebuild for a NEWS-only edit. Publication checks still run; a
  toolchain change requires a full build.

- The hub client adds `hub status ID` for queue fields and the live
  claim tip, and successful claims print member-worktree and workpad
  setup commands. These are advisory hints; claim eligibility and the
  lock protocol are unchanged.

- `scripts/hub_ids.py` scans fetched branches and registered worktrees
  for numbered queue items and legacy headings, reporting ID collisions
  or an unreserved next-number suggestion. Several queries share one
  scan. It creates no claim or reservation.

- Claude CI reviews drafts and each new PR head. A missing completion
  result, denied tool call or unconfirmed head fails the review job
  instead of looking like a successful review. Superseded review runs
  are cancelled. Each PR gets at most five review rounds, and none after
  a round that found only nits; what counts as important is set in
  `REVIEW.md`.

- Every exported R function now has an example in its help page;
  examples that need only bundled data or temporary files run during
  `R CMD check`. Package `Author` and `Maintainer` metadata now derive
  from the existing Brett-only `Authors@R`, removing stale hand-written
  attribution, and the unused blanket `httr` import is gone. SDP runtime
  behaviour is unchanged (hub item B-60).

- **The test suite now fails when a vignette relies on a global
  `knitr::opts_chunk$set()` to keep its display-only code out of the
  script `R CMD check` runs** (backlog
  [\#32](https://github.com/salmon-data-mobilization/metasalmon/issues/32),
  hub item B-164). `tests/testthat/test-vignette-purl-guard.R` tangles
  every vignette the way the check’s fresh process does – through the
  vignette’s own engine, with knitr’s default chunk options, because the
  tangle never runs the setup chunk – and fails when one that turns
  `eval` or `purl` off globally still yields live code.
  [\#32](https://github.com/salmon-data-mobilization/metasalmon/issues/32)
  closed this shape in six vignettes on 2026-07-21 and added nothing
  that would notice a seventh. `migrating-to-sdp-0-3-0.Rmd` and
  `tidy-data-for-sdp.Rmd` were written afterwards in it: their 18 and 7
  display chunks tangle as live code and fail `R CMD check` at the first
  statement on R 4.3.3. The guard was shown failing on both before
  anything else changed. B-133 then marked each display-only chunk with
  `purl = FALSE` and removed both pinned exceptions. A new live chunk in
  either guide now fails the guard.

  A test is needed because the check step that catches this stopped
  running by default in R 4.4.0, when
  `_R_CHECK_VIGNETTES_SKIP_RUN_MAYBE_` became true, so CI’s current R
  could stay green while `R CMD check` failed for a user on R 4.1 to
  4.3, which DESCRIPTION supports. *Retires when:* CI’s own check runs
  that step again; B-133 cleared the known-offender list that prevented
  it.

## metasalmon 0.5.0

Released 2026-08-25. Roadmap S5, and the one claim worth putting first:
**a salmon data package can now be taken from
[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
to `validate_salmon_datapackage(require_iris = TRUE)` without opening a
single file in a spreadsheet.** Nine new exported functions —
[`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md),
[`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md),
[`reject_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md),
[`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md),
[`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
and the four `set_sdp_*()` setters — plus the
[`semantic_suggestions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/semantic_suggestions.md)
/
[`semantic_llm_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/semantic_llm_assessments.md)
accessors, make the most consequential decision in the pipeline
scriptable, re-runnable and recorded. Backlog **\#74** is closed, with
**\#118** and the accessor half of **\#60**.

The release is a minor rather than a major:
[\#58](https://github.com/salmon-data-mobilization/metasalmon/issues/58)
(condition classes) wants a breaking bump and was deliberately **not**
bundled into it, so nothing here renames an exported function, drops an
argument, or changes a documented return shape. It does change bytes in
two narrow places, both stated in full below — an in-memory SSSOM
mapping set carrying a typed column, and `semantic_suggestions.csv`,
which gains a `decision_reason` column.

### Added

- **A package can now reach strict validation entirely from R.**
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  and the
  [`set_sdp_dataset()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  /
  [`set_sdp_table()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  /
  [`set_sdp_column()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  /
  [`set_sdp_code()`](https://salmon-data-mobilization.github.io/metasalmon/reference/set_sdp_dataset.md)
  setters complete roadmap stream S5 and close backlog **\#74**.
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  →
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  →
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  →
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  → `set_sdp_*()` → `validate_salmon_datapackage(require_iris = TRUE)`
  **passes, with no file opened in a spreadsheet at any point**, and
  that whole sequence is asserted end to end in
  `tests/testthat/test-sdp-field-setters.R`.

  Until now it could not. The semantic review that shipped last was only
  half the job, and the half that was missing was the larger one:

  1.  **Free-text `MISSING …:` placeholders** in `dataset.csv`,
      `tables.csv` and `column_dictionary.csv` are refused by strict
      validation, and the only way to replace them was a spreadsheet.
  2.  **[`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
      shows shortlists, not gaps.** A slot that retrieval returned
      nothing for never entered the queue, so a user could complete the
      entire console review and still be missing a required IRI, with
      nothing in the review saying so.

  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  closes both, because it does not read a suggestion list. It reads the
  package against the rules that actually decide strict validation — the
  Frictionless schema’s `constraints.required` (parsed as
  `field$requirement` since the schema bundle landed, and read by
  **nothing** until now), the placeholder markers, the
  measurement-column IRI requirement, and the table observation-unit IRI
  requirement. A field no retrieval ever touched is as visible to it as
  one with five candidates.

  ``` r

  review_metadata(pkg_path)
  #> ── dataset.csv ──────────────────────────────────────────────────────
  #>    creator: placeholder text, refused by strict validation
  #>       MISSING METADATA: add creator, team, or originating program.
  #>
  #>    set_sdp_dataset(pkg_path,
  #>      creator = "<add creator, team, or originating program>"
  #>    )
  ```

  **The printed call is the contract**, exactly as it is for
  [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md):
  replace the `<…>` with the real value and paste, and the paste is the
  audit trail. Pasting one **unedited is refused** — a package whose
  `creator` reads `<add creator, team, or originating program>` would
  pass strict validation while saying nothing, which is worse than the
  placeholder it replaced, because the marker is gone. The address is
  resolved before the value is checked, so a printed call naming a row
  that does not exist fails on the address rather than being masked by
  that guard.

  The setters name the commonly-unfilled fields as arguments for
  discoverability and accept every other declared field through `...`,
  checked against the schema — so a misspelled `licence =` is an error
  rather than a silent no-op, and a schema that gains a field does not
  need this code changed. Each setter writes its metadata CSV and the
  `datapackage.json` keys that duplicate it as **one** transactional
  set, and the three descriptor builders are now shared with
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  rather than re-spelled, so “the patch produces the shape a rebuild
  would” is true by construction and asserted against an actual rebuild.

- **The semantic review no longer has to leave R.**
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md),
  [`accept_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md),
  [`reject_suggestion()`](https://salmon-data-mobilization.github.io/metasalmon/reference/accept_suggestion.md)
  and
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md),
  plus the
  [`semantic_suggestions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/semantic_suggestions.md)
  /
  [`semantic_llm_assessments()`](https://salmon-data-mobilization.github.io/metasalmon/reference/semantic_llm_assessments.md)
  accessors, make the most consequential decision in the pipeline
  scriptable and re-runnable. Roadmap stream S5; backlog **\#74** (and
  the accessor half of **\#60**).

  Until now the documented workflow was: open
  `metadata/column_dictionary.csv` in a spreadsheet, read
  `semantic_suggestions.csv` as a shortlist, copy an IRI across by hand.
  The only record of that decision was the mutated CSV — the one
  unreproducible link in a chain that is otherwise byte-reproducible,
  C-collated, hash-verified and guarded.

  ``` r

  review <- review_semantics(pkg_path)
  review
  #> ── spawners · spawner_count · variable ─────────────────────────────
  #>    field:   column_dictionary.csv · term_iri
  #>    current: REVIEW: https://w3id.org/smn/SpawnerAbundance
  #>
  #>   [1] Spawner Abundance   smn   score 4.9
  #>       The number of mature salmon returning to spawn in a stream.
  #>       https://w3id.org/smn/SpawnerAbundance
  #>       review <- accept_suggestion(review, "spawner_count", "variable", rank = 1)

  review <- accept_suggestion(review, "spawner_count", "variable", rank = 1)
  apply_sdp_semantics(pkg_path, review)
  ```

  **The console prints the exact call and the user pastes it. That paste
  is the audit trail**, and it is why there is no interactive prompt, no
  menu and no TUI: a
  [`readline()`](https://rdrr.io/r/base/readline.html) loop would leave
  the decision exactly as unreproducible as the spreadsheet it replaces.
  Because the printed string is the contract rather than decoration, the
  argument set is computed by *resolving* it — `table =` and
  `code_value =` appear only when they are needed to make the call
  address one slot — and the tests evaluate every printed line and
  assert it produces the decision it claims. That test found two real
  defects before release: a table-level slot printed
  `accept_suggestion(review, "NA", "entity", …)`, naming a column that
  does not exist, and a phantom `NA` row made an unrelated dictionary
  slot print a spurious `table =`. Both came from one unguarded `==`
  against a column that is legitimately `NA`.

  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  is **surgical and re-runnable**: it strips `REVIEW:` from decided
  fields, clears rejected ones, leaves undecided slots untouched, and
  does not touch the data CSV bytes. Applying the same review twice
  produces identical bytes. The metadata CSVs,
  `semantic_suggestions.csv` and the field entries `datapackage.json`
  duplicates are installed as **one** transactional set through the
  existing atomic write path — per-file atomicity is not enough here,
  because the rule that would catch a CSV/descriptor drift
  (`datapackage_consistent_with_csv_metadata`) is one of the dead rules
  in `sdp.rules.yaml`, so nothing would detect a half-applied edit.

  Two limits were documented rather than papered over, and **both are
  closed by
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  above** in this same development version. **A slot with no candidate
  never appears in the queue** —
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  shows shortlists, not gaps — and **free-text fields had no R-native
  editor**. Either one alone was enough to make a completed console
  review still fail `require_iris = TRUE`.

  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  **never contacts a network or an LLM.** It reads suggestions that
  already exist, and surfaces LLM review only when the suggestions were
  generated with `llm_assess = TRUE`. A
  [`stop()`](https://rdrr.io/r/base/stop.html)ing `find_terms` binding
  is the sentinel that pins this.

### Fixed

- **A review decision now survives being put down and picked up again.**
  Three defects, all the same shape — the feature did the right thing
  once and then forgot it — found by teaching the review flow to
  learners, which is the harshest usability test an API gets.

  **A rejection did not survive rebuilding the queue.**
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md)
  wrote `decision = "rejected"` into `semantic_suggestions.csv` and
  cleared the field, but nothing ever read that column back, and a
  cleared field reads as *undecided*. A reviewer who worked through
  sixteen slots, rejected four and came back the next day was asked the
  same four questions with no sign they had ever answered them.
  [`review_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_semantics.md)
  now replays the recorded decisions, keeps decided slots out of the
  default queue, and shows them under `include_filled = TRUE`.

  **The rejection `reason` never reached disk.** It lived on the
  in-memory review object and printed to the console; only the bare word
  `rejected` was written. For a feature whose whole thesis is *the
  record of why*, that was the single field that most wanted a column.
  `semantic_suggestions.csv` gains `decision_reason`, and
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  reads it back onto the gap the rejection left — otherwise that gap
  comes back looking exactly like one nobody ever considered. Applying a
  review also **preserves** decisions it does not itself carry, where it
  previously blanked the column first: Monday’s four rejections used to
  be erased by Tuesday’s acceptance.

  **An empty queue under a bad `columns` filter read as success.**
  `review_semantics(pkg, columns = "TYPO")` printed *“No unfilled
  semantic slots with suggestions … every slot that had a shortlist
  already holds a final IRI”*, telling a user who mistyped a column name
  that their package was finished. A `columns` value matching no column
  is now an error that names the columns that do exist; a column that
  exists but has nothing left to decide still gets the (now accurate)
  completion message.

- **`prune = TRUE` warns before it destroys recorded review decisions.**
  Pruning wipes the package directory, and `semantic_suggestions.csv` is
  not among the files a rewrite produces, so a user reaching for `prune`
  mid-review silently lost the audit trail. The prune still happens — a
  clean rebuild is a legitimate thing to want — but it now says what it
  is about to take, and only when there is a recorded decision to lose.

- **A reviewed semantic decision is no longer overruled by the
  unattended auto-apply heuristic.**
  `apply_semantic_suggestions(strategy = "reviewed")` ran every accepted
  row through `.ms_filter_auto_apply_suggestions()`, the lexical
  compatibility gate that decides whether a *seeded* top-1 hit is safe
  to write into a dictionary nobody has looked at. On the reviewed path
  a human has read the definition and said yes, so the effect was that a
  regex silently overruled the decision and the caller was told only
  that some rows “did not meet the requested filters”. Found while
  building
  [`apply_sdp_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_sdp_semantics.md),
  which would have dropped accepted terms for exactly this reason; the
  unattended `strategy = "top"` path keeps the gate, which is the whole
  reason the gate exists. Backlog **\#118**.

### Changed

- **The documentation stops sending users to a spreadsheet.** The
  quickstart vignette’s section titled *“Review In Excel”* — which was
  this stream’s whole subject — is now *“Review In R”* and walks the
  two-call flow end to end. The `README-review.txt` checklist that
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  writes into every package told users to open the CSVs in Excel; it now
  hands them the R calls in order, each of which prints the call for the
  next step.
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)’s
  own closing message does the same. The spreadsheet path is still
  supported and is still described — as the fallback, with the reason it
  is the fallback: a spreadsheet edit leaves no record of *why* a value
  was chosen.

- `_pkgdown.yml`’s **Semantic Review (in R)** group becomes **Review and
  Edit (in R)** and gains
  [`review_metadata()`](https://salmon-data-mobilization.github.io/metasalmon/reference/review_metadata.md)
  and the setters, and the `README` review workflow names the R path
  first with the spreadsheet path kept as the supported alternative.

- **An existing but *empty* directory no longer requires
  `overwrite = TRUE`.**
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  now write into a directory that exists and contains nothing, where
  they previously aborted with “Directory … already exists.” `overwrite`
  exists to authorize destroying something, and an empty directory has
  nothing to destroy; demanding it for the ordinary
  [`dir.create()`](https://rdrr.io/r/base/files2.html)-then-write shape
  trained callers to pass `overwrite = TRUE` habitually, which is the
  flag’s whole value gone.

  **“Empty” is literal, and the definition is the substance of the
  change.** It means `.ms_dir_entries()` returns nothing —
  `list.files(all.files = TRUE, no.. = TRUE)` — so a dot-file, a stale
  `.metasalmon-package` sentinel, or an empty `data/` subdirectory each
  make the directory **non-empty**, and the `overwrite` gate applies to
  them exactly as before. Emptiness is never recursive. Each of those
  three is now pinned by its own test, alongside the unchanged behaviour
  for a directory holding an ordinary file.

  This adopts metasalmonpy’s guard order on Brett’s ruling of 2026-08-24
  (“Go with the python implementation”), retiring
  `knowledge/parity-deviations.md` row 54. The divergence is older than
  the mirror’s parity claim: it arrived in metasalmonpy with its 0.1.6
  alignment commit and metasalmon 0.1.6 already had the other order, so
  the two sides have disagreed here since **before** the 0.1.6 claim was
  made. It survived because **neither suite tested it** — R’s test used
  a *non-empty* directory and the mirror did not test the case at all —
  so a whole-suite parity run stayed green over it for four minor
  versions. What the measurement added: both sides already computed the
  *identical* notion of “empty” (`list(path.iterdir())` is the same
  predicate), and only its position relative to the `overwrite` gate
  differed. Of five directory shapes driven through both
  implementations, exactly one cell disagreed.

  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  carries its own earlier copy of the gate — deliberately, so a doomed
  call never spends a retrieval pass or an LLM request — and that copy
  moved with the authoritative one. It had to: leaving it would have let
  the coarser guard silently win, which is a fair warning about
  duplicated checks and is now registered as row 60.

### Fixed

- **The 173-row Fraser coho example now reaches a KNB deposit plan.**
  Its one measurement row, `NATURAL_ADULT_SPAWNERS`, was missing
  `term_iri`, `entity_iri` and `term_type`; all three are now filled in
  the shipped starter dictionary
  `inst/extdata/nuseds-fraser-coho-2023-2024-column_dictionary.csv`.

  `entity_iri` is **`smn:Population`**, not the `gcdfo:ConservationUnit`
  the 30-row demo uses. That is not a copy of the smaller example with a
  different spelling: this slice keys on `POP_ID`, which is a finer
  grain than a Conservation Unit, so annotating it as a CU would have
  been wrong at the row level while passing every check the package can
  run.

  `term_type` is the half of this that a reader should not skip. Strict
  validation — `validate_salmon_datapackage(require_iris = TRUE)`, which
  the docs call the final gate — passed with `term_type` empty;
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  then refused the same package, because EML annotation requires the
  term to be declared `owl_class` or `skos_concept`
  (`.ms_eml_measurement_term_annotation()`). **Strict validation is not
  the publication gate**, and nothing said so. Filed as backlog
  [\#117](https://github.com/salmon-data-mobilization/metasalmon/issues/117)
  with the two ways to reconcile them; the vignette and the example
  README now both state the distinction rather than implying there is
  one gate.

  The example’s own README claimed the dictionary “does not pass strict
  validation as shipped” and pinned the exact failure text. That claim
  was true when written and became false with this change, so it is
  corrected rather than left to mislead. The two tests that encoded the
  same stale state (`test-example-round-trip.R`, `test-example-data.R`)
  are updated — the round-trip test now pins both halves of the new
  behaviour, including that resolving *only* the `MISSING METADATA:`
  placeholders carries the shipped example through the strict gate.

- **One value, one rendering: canonical text is now coerced once, at
  render time, per type.** Brett’s 2026-08-24 ruling on hub \[Q12\]
  closes backlog
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  items 3 and 5 — *“fix all three by coercing them once at render time
  per type”* — and the shape is ported from metasalmonpy, whose
  `sssom._canonical_bytes()` builds its `cells` once and indexes both
  the sort key and the row writer into it.

  `.ms_sssom_canonical_bytes()` took its sort key through
  [`as.character()`](https://rdrr.io/r/base/character.html) and its
  emitted bytes through
  [`as.matrix()`](https://rdrr.io/r/base/matrix.html) inside
  [`apply()`](https://rdrr.io/r/base/apply.html) — which renders through
  [`format()`](https://rdrr.io/r/base/format.html). Row *order* and row
  *content* could therefore disagree about the same cell.
  `mapping_date`, `publication_date` and `review_date` are declared
  SSSOM columns, so an in-memory mapping set with a typed date column
  hit it directly: given `mapping_date` values `1000-01-01` and
  `0999-01-01`, the function ordered by the unpadded spellings (where
  `"1000-01-01"` sorts *before* `"999-01-01"`, because `"1" < "9"`) and
  emitted the padded ones — a canonical table not sorted by its own
  visible contents.

  Two things it turned out to be worse than, both fixed by the same
  change:

  - **It needs no pre-1000 date at all.**
    [`format()`](https://rdrr.io/r/base/format.html) on a data-frame
    column is *vector-wise*: it picks one notation for the whole column.
    A `confidence` of `1.5` was emitted as `1.5e+00` merely because
    another row held `100000` — while sorting as `1.5`. A cell’s
    canonical bytes were a function of its neighbours.
  - **The key/content disagreement is different on each platform.**
    [`format()`](https://rdrr.io/r/base/format.html) pads `%Y` on macOS
    and glibc does not, so macOS emitted padded bytes in an unpadded
    order while Linux was self-consistent and unpadded. A
    single-platform run cannot see the whole defect.

  `.ms_canonical_value_tokens()` had the same split at smaller blast
  radius
  ([\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  item 5): its `original` fallback took `trimws(as.character(x))`, so a
  `Date` column declared `value_type = "string"` keyed `999-01-01` while
  the `date` branch beside it keyed `0999-01-01` — and while the CSV
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  produces from that same column reads `0999-01-01`. An in-memory frame
  disagreed with its own written package about whether a data value was
  listed in `codes.csv`.

  Both now route through one new internal helper,
  `.ms_canonical_character()` (`R/platform-time.R`), which renders a
  value **once**, choosing the renderer by type: character is identity
  (`.ms_iso_character()` would rewrite a user’s `psc:12-34-56` into
  `0012-34-56`), `Date` and `POSIXct` are padded, and everything else
  takes element-wise
  [`as.character()`](https://rdrr.io/r/base/character.html) so no cell
  can be reshaped by another row.

  **Observable byte changes, stated plainly.** Only an in-memory SSSOM
  mapping set carrying a non-character column is affected — a set read
  from a `.sssom.tsv` file is all character, where every renderer
  agrees, so no existing golden hash moved and none was regenerated. For
  such a set: `confidence` `1.5` now emits `1.5` rather than `1.5e+00`;
  `100000` emits `1e+05` rather than `1.0e+05`; a pre-1000
  `mapping_date` emits its padded ISO form on every platform, and rows
  sort by that same form. The `sha256` recorded in
  `metadata/semantic/mapping-sets.json` moves with the bytes, as it
  should.

  **`.ms_iso_date_columns()` is deliberately unchanged, and the
  asymmetry is the point.** It sits on the
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  path, whose instant output is already correct, so
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  item 1 ruled that padding a `POSIXct` there would corrupt a path that
  was never broken. `.ms_canonical_character()` sits on the
  [`as.character()`](https://rdrr.io/r/base/character.html) path, where
  the year is unpadded for both types, so it pads both — which is also
  what metasalmonpy’s `_cell()` does, since
  [`str()`](https://rdrr.io/r/utils/str.html) is pure Python and padded
  for `date` and `datetime` alike. Same package, opposite rulings for
  the same type, both correct; a regression test pins that the second
  did not leak into the first.

- **Backlog
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  item 4 was investigated and found unreachable, not fixed.** The item
  read that
  [`jsonlite::write_json()`](https://rdrr.io/pkg/jsonlite/man/read_json.html)
  pads a `Date` while
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  does not, so one
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  call could emit `0999-01-01` into `datapackage.json` and `999-01-01`
  into `metadata/dataset.csv`. Item 2’s 2026-08-21 fix put
  `.ms_iso_date_columns()` inside `.ms_align_cols()`, and every frame
  that reaches the descriptor is aligned — traced across the whole
  descriptor builder in both assembly sites: no
  `created`/`sources`/custom-field passthrough, field objects built from
  the dictionary alone, no resource value copied into the descriptor. No
  `Date` survives to either writer. A regression test asserts the two
  files *agree* rather than asserting the coercion, so it still fails if
  a future descriptor key starts carrying a typed value; it was verified
  RED by removing the coercion.

  Two corrections to the item’s premise came out of the trace, both
  measured. jsonlite 2.0.0 serializes a `Date` through `format.Date`,
  which delegates `%Y` to the platform’s strftime — so on glibc jsonlite
  emits `999-01-01` too, and item 4 was a **macOS-only** split even
  before item 2 closed it. And the same *shape* of defect is alive for
  `POSIXct`, which `.ms_align_cols()` deliberately leaves typed: a
  `temporal_start` of `as.POSIXct("0999-06-05 13:45:30", tz = "UTC")` is
  written as `0999-06-05 13:45:30` in `datapackage.json` and
  `0999-06-05T13:45:30Z` in `metadata/dataset.csv`. That is a *format*
  disagreement rather than a padding one, deciding it needs a ruling on
  which spelling a descriptor instant takes, and metasalmonpy has the
  same disagreement plus an unpadded CSV side. Filed as backlog
  **\#115** rather than folded into this change.

### Internal

- **[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)’s
  deterministic constraint and statistical-modifier prefill is now
  pinned.** No behaviour changed here — Brett ruled on 2026-08-24 (“Yeah
  lets go the R way”) that this side was correct and metasalmonpy moved
  — but the *reason* the divergence survived was that neither suite
  pinned the positive case. Both had asserted several times over that
  the two qualifier slots stay **empty** when the evidence gate rejects,
  and neither asserted they ever fill.
  `tests/testthat/test-package-helpers.R` now drives a
  `mean_wild_spawner_count` column through
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and asserts both slots fill **and carry the `REVIEW:` marker**; the
  marking is asserted rather than assumed, because review-visibility is
  the property the ruling turned on. Retires
  `knowledge/parity-deviations.md` row 57.

  Two findings worth carrying: this package’s “no role restriction” is
  true of the **deterministic path only** — the LLM path restricts to
  the same four core roles the mirror used everywhere — and the two
  implementations spell the `REVIEW:` marker differently (`REVIEW:`
  here, `REVIEW:` there). The second is inert to behaviour, invisible to
  every test on either side, and now registered as row 61 with
  [Q18](https://github.com/salmon-data-mobilization/metasalmon/blob/main/knowledge/questions.md#q18--review--or-review--does-the-markers-exact-spelling-matter)
  open on it.

- **The role-contract guard now checks all seven surfaces in one file,
  and each one is demonstrated to fail.** `AGENTS.md` has said since
  2026-08-18 that the coverage was split —
  `tests/testthat/test-role-contract-guard.R` claiming the first six,
  `role_boost` guarded over in
  `tests/testthat/test-smn-outranks-gcdfo.R` — so “did I reach every
  layer” had two answers and neither was complete. metasalmonpy’s 0.4.0
  parity work consolidated its own copy first
  (`tests/test_role_contract_guard.py`), and this is that design ported
  back under Brett’s 2026-08-17 ruling that the mirror is not
  automatically the follower.

  The guard is now section-headed `SURFACE 1` … `SURFACE 7`, so a
  missing layer is legible in the failure rather than only in the test
  name. Two findings came out of doing it, and both are arguments for
  demonstrating a guard rather than reading it:

  - **Surface 5 was never checked here at all.** The deterministic
    validators (`semantic-bundle-validators.R`) were listed in
    `AGENTS.md` among the “first six” this file covered and were not
    among them, so the honest figure was five, not six. Dropping an
    evidence gate from `.ms_semantic_apply_bundle_validators()` removed
    the only deterministic check between the model’s word and an IRI
    written into the dictionary, and nothing failed. A new pair of tests
    asserts each gated role (`method`, `statistical_modifier`,
    `constraint`) has a validator that names it, that the dispatcher
    calls it, that it raises its own `SEM_*` code, and that the
    role-type veto is wired in.
  - **[`sources_for_role()`](https://salmon-data-mobilization.github.io/metasalmon/reference/sources_for_role.md)
    had no fall-through check.** metasalmonpy’s guard had one where R’s
    did not; ported. A role that falls through to the generic source
    list has no retrieval identity of its own, which is the shape of
    failure that let `statistical_modifier` reach ranking with no source
    preferences in the first place.

  Each of the seven surfaces was broken in turn and the guard confirmed
  RED for each; the demonstrations are in the pull request that
  introduced this entry.

  `role_boost` is read in place from `.ranking_profile_defaults()`
  rather than hoisted to a package constant as metasalmonpy hoisted
  `ROLE_BOOST`. Python hoisted because its table was an inlined dict
  literal inside the scorer with nothing enumerable to assert against;
  R’s is already a named list returned by the function that is the merge
  base for the `ranking_profile` override system, and hoisting would
  have created a second copy of the authority — the drift metasalmonpy
  then needed an extra test to rule out. What did port is that extra
  test: a pin that the `role_boost` table the guard enumerates is the
  table `.score_and_rank_terms()` actually merges.

  `tests/testthat/test-smn-outranks-gcdfo.R` keeps the smn-over-gcdfo
  **margin**, which is its own subject, and no longer carries the
  coverage check. Its header says so, and says why the margin assertions
  that remain are not a second coverage check: they are scoped to roles
  served by both sources, so they say nothing about
  `statistical_modifier`.

- **The `role_boost` comment in `.ranking_profile_defaults()` called it
  the sixth surface of the role contract; it is the seventh.**
  `AGENTS.md` counts `inst/extdata/ontology-preferences.csv` as the
  sixth. The count was off by one in the comment, not in the contract,
  and `AGENTS.md` had flagged it explicitly as a thing to fix in the
  comment — an eighth surface arriving into a numbering ambiguity is how
  the seventh went unnoticed. The 0.4.0 entry below inherited the wrong
  number from that comment and carries a dated correction rather than a
  silent edit.

## metasalmon 0.4.0

Released 2026-08-24. Roadmap S3 makes a KNB deposit rehearsable against
the test node, and the rest of the release is the post-0.3.0 fix stream:
the package writer is transactional over the files it owns, calendar
text renders identically on macOS and Linux, both shipped examples pass
the package’s own final gate, and semantic ranking puts `smn` above
`gcdfo` as the ontology preferences always said it did.

### New

- **[`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
  and
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  take a `knb_environment`, so a deposit can finally be rehearsed**
  (roadmap S3). Both functions hardcoded production, and the member
  node, coordinating node, resolver, and Solr endpoints were
  module-level constants — this is the first state those modules have
  ever had to vary. Two environments, matched exactly, with no partial
  matching, no custom endpoints, and no fallback between them:

  | Environment | DataONE network | Member node | Credential |
  |----|----|----|----|
  | `"test"` | `STAGING` | `urn:node:mnTestKNB` at `dev.nceas.ucsb.edu` | `dataone_test_token` |
  | `"production"` | `PROD` | `urn:node:KNB` at `knb.ecoinformatics.org` | `dataone_token` |

  Every value was read from the DataONE node documents themselves on
  2026-08-22 rather than assumed: the KNB Test Node answers 200 at
  `https://dev.nceas.ucsb.edu/knb/d1/mn` and is registered `state="up"`
  in the staging coordinating node (`urn:node:cnStage`,
  `cn-stage.test.dataone.org`).

  **A dry run defaults to `"test"`; a live call has no default.** That
  is Brett’s 2026-08-22 ruling — develop against the test node first,
  post to production once the package looks good there — and an unstated
  environment on a live call is an error rather than a silent production
  target. Live publication still demands `confirm = TRUE` in both
  environments; naming an environment is not a substitute for approving
  the plan.

  Three properties are structural rather than advisory, and each is
  tested:

  - **An environment switches whole.** Every derived URL is built from
    that environment’s own member-node and coordinating-node base URLs,
    so no assignment in the package can pair a test node with a
    production Solr endpoint. Reads re-derive the whole record from the
    plan’s fingerprinted `node_id` and refuse any plan whose network,
    node, and environment name disagree — a hand-edited manifest cannot
    smuggle a mixed pair through.
  - **A test deposit cannot mint production identity.** The node
    identifier in every SystemMetadata and OAI-ORE artifact is the
    selected environment’s own, and identifiers are scoped so a test PID
    can never collide with or be mistaken for a production one. The SDP
    archive is the sharpest case: its bytes are environment-independent,
    so without the scope the same package would mint the same archive
    identifier in both.
  - **The reviewed production EML is never replaced.** A test document
    has different bytes, and those bytes are hashed into `plan_sha256`,
    the deterministic archive, and the reproducibility manifest — so
    test artifacts go to `publication/test/` while production keeps
    `metadata/eml.xml` and `publication/knb-manifest.json`. A rehearsal
    is publication-writer output that the base package writer preserves.

  Test deposits also request zero replicas, and a revision may not cross
  environments. **Production behaviour is unchanged**: production
  identifier preimages are byte-identical to those minted before this
  change, so an existing manifest still validates and an existing
  package can still be re-planned.

  No live deposit has been performed in either environment; a test-node
  token is still outstanding. Everything verified for this release was a
  read-only node-capabilities GET.

- **[`nuseds_estimate_classification_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_estimate_classification_crosswalk.md)
  maps NuSEDS `ESTIMATE_CLASSIFICATION` values onto the released gcdfo
  Hyatt (1997) estimate types** (backlog
  [\#101](https://github.com/salmon-data-mobilization/metasalmon/issues/101)),
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  wires it in exactly where the estimate-method crosswalk is wired, with
  the same never-overwrite-an-explicit-IRI rule.
  `TRUE ABUNDANCE (TYPE-1)` … `PRESENCE-ABSENCE (TYPE-6)` map to
  `gcdfo:Type1`–`gcdfo:Type6` (`skos:Concept`s under
  `gcdfo:EstimateType`, released in gcdfo 0.0.9). Two families of values
  deliberately map to no Type concept, and the crosswalk records the
  disposition instead of forcing it: `NO SURVEY THIS YEAR` is an
  absence-of-observation marker, not an estimate type (mapping it would
  assert a survey quality for a survey that did not happen), and the two
  `RELATIVE: … MULTI-YEAR METHODS` classifications have no released
  concept of their own so they link at scheme level, the convention the
  estimate-method crosswalk already uses for `Cumulative CPUE`. The two
  prefill passes now share one engine
  (`.ms_prefill_legacy_code_terms()`) rather than a copy-paste sibling.

- **[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  now applies the enumeration crosswalk to `ENUMERATION_METHODS` codes**
  (backlog
  [\#102](https://github.com/salmon-data-mobilization/metasalmon/issues/102)).
  `"Fence"` has always been in
  [`nuseds_enumeration_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_enumeration_method_crosswalk.md)
  (→ `gcdfo:FixedSiteCensusManual`), but the only crosswalk
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  wired was the estimate one — so a NuSEDS column recording `Fence` got
  no `term_iri` while the crosswalk that supplies one sat exported,
  documented, tested, and unreachable from the package path. Resolved by
  wiring, not by row: `Fence` is an enumeration (field) method recorded
  under `ENUMERATION_METHODS`, exactly the division of labour the two
  crosswalks document, so adding a `Fence` row to the estimate crosswalk
  would have misfiled it. The prefill matches on the word `enumeration`
  alone because NuSEDS names the column in the plural
  (`ENUMERATION_METHODS`) and a `\bmethod\b` test would never match it;
  combined multi-method values (`"Stream Walk, Other"`) have no
  crosswalk row and stay blank, and explicit caller-supplied IRIs are
  never overwritten.

### Fixed

- **An abort anywhere in
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  now leaves the caller’s existing package intact** (backlog
  [\#96](https://github.com/salmon-data-mobilization/metasalmon/issues/96),
  the ordering half). The write path unlinked every managed path
  (`metadata/*.csv`, `datapackage.json`, declared `data/` resources, the
  ownership sentinel) *first* and wrote replacements *afterwards*, so
  any abort in between — a broken schema bundle, a serialization error,
  the next typed-column bug — deleted the package’s metadata and
  descriptor and left nothing in their place. The `Date` comparison
  fixed below was one trigger; the delete-then-write ordering was the
  defect class. The writer is now transactional over the files it owns:
  every output (data CSVs, metadata CSVs, descriptor, sentinel) is
  rendered to bytes **before** anything on disk is touched, and the
  rendered set is installed through the same staged, rollback-protected
  mechanism the methods migration already used
  (`.ms_sdp_extension_atomic_write_set()`), so even a failure
  mid-install restores the previous files. Managed paths this call does
  not rewrite (orphaned data resources, legacy root-level metadata
  shadows, a stale `codes.csv`) are unlinked only after the install
  succeeds. Output bytes are unchanged — each file is rendered by the
  exact writer call it was written with before. One deliberate
  exception, stated rather than silent: `prune = TRUE` deletes files the
  writer does not own and therefore cannot restore, so its wipe runs
  only after every input-dependent step has succeeded, and the residual
  window is pure filesystem failure (disk full, permissions) between
  wipe and install. Regression tests inject aborts at post-unlink points
  of the old ordering — verified to destroy the package before the fix —
  and assert the surviving package is byte-identical and readable; a
  structural guard keeps direct filesystem writes out of the writer body
  so the ordering cannot silently regress.

- **A `Date`-typed `temporal_start` no longer destroys the package on
  disk** (backlog
  [\#96](https://github.com/salmon-data-mobilization/metasalmon/issues/96)).
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  tested `dataset_meta$temporal_start[1] != ""`; comparing a `Date` with
  `""` coerces `""` to `NA_Date_`, the `if` condition evaluated to `NA`,
  and the call aborted with *“missing value where TRUE/FALSE needed”* —
  **after** the managed paths had been unlinked and **before** any
  replacement was written, deleting `metadata/` and `datapackage.json`
  and leaving nothing in their place. The triggering input is what the
  package itself wrote: reading a valid package’s `metadata/dataset.csv`
  back with a plain
  [`readr::read_csv()`](https://readr.tidyverse.org/reference/read_delim.html)
  type-guesses `temporal_start` as `Date`, because metasalmon put an ISO
  date there. Every scalar presence test in the descriptor builder
  (`creator`, `contact_*`, `license`, `temporal_*`, `table_label`,
  `description`, `primary_key`) now renders the value to character
  before deciding presence (`.ms_meta_scalar_present()`), a `POSIXct` —
  whose `!= ""` comparison throws outright rather than yielding `NA` —
  is covered by the same route, and the descriptor’s temporal values are
  rendered with `.ms_iso_character()` so the JSON and the CSV cannot
  disagree about the same field. A regression test proves the directory
  survives the round trip.

- **Metadata normalization now renders `Date` columns as padded ISO
  text** (backlog
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  item 2, unblocked by item 1’s Date-only ruling). `.ms_align_cols()` —
  the in-memory path’s only normalizer for `dataset.csv` / `tables.csv`
  / `column_dictionary.csv` / `codes.csv` frames — did no type coercion,
  so a caller-supplied `Date` column reached
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  (which renders an unpadded year below 1000) and the EML `calendarDate`
  renderer intact; the on-disk path was safe only because
  `.ms_read_metadata_csv()` pins every column to character.
  Normalization now applies `.ms_iso_date_columns()` — `Date` only, per
  the measured rule: readr’s `POSIXct` rendering is already correct and
  coercing it would change bytes. A consequence worth naming:
  `datapackage.json` and `metadata/dataset.csv` can no longer disagree
  about a metadata `Date` field (item 4’s failure mode on this path),
  because no `Date` survives to either writer. Items 3 and 5 of
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93)
  (SSSOM canonical bytes; canonical value tokens) remain open under Q12.

- **[`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  can read back the dates it writes.** A `Date` column holding a year
  below 1000 was written as text this package’s own reader rejected:
  [`readr::write_csv()`](https://readr.tidyverse.org/reference/write_delim.html)
  renders a `Date` through `as.character.Date`, whose R-4.3 fast path
  emits an unpadded year, and `readr::parse_date("1-01-01")` returns
  `NA` — so a round trip aborted with “unparseable as that type”. Date
  columns are now rendered through `.ms_iso_date_columns()` before
  writing.

  This is **not** the platform split fixed below, and the two point in
  opposite directions: that one disagreed between macOS and Linux, this
  one was wrong on every platform, so no amount of cross-platform CI
  could surface it.

  The fix is deliberately confined to `Date`. Measured rather than
  assumed: `readr` already emits `0001-01-01T00:00:00Z` for a `POSIXct`,
  so its instant path was never broken — and coercing it would have
  changed bytes twice over, swapping `T…Z` for a space and reinstating a
  fractional second that `readr` drops. Applying the fix to both types
  by symmetry would have corrupted the one that was correct.
  metasalmonpy was already correct here (`date.isoformat()`,
  [`str()`](https://rdrr.io/r/utils/str.html) and `pandas.to_csv` all
  pad), so R is the side that moved.

- **Calendar years below 1000 are zero-padded on every platform.** `%Y`
  is the one strftime field whose width the C standard leaves
  unspecified, and glibc does not pad it. R delegates `%Y` to the
  platform strftime unless it was built with `--with-internal-tzcode` —
  the configure default on macOS, and not generally on Linux — so
  `format(as.Date("0001-01-01"), "%Y-%m-%d")` returned the padded
  `"0001-01-01"` on macOS and the unpadded `"1-01-01"` on Linux.
  Measured on this package’s Linux CI runner on 2026-08-21, which
  returned `"1-01-01"`, `"100-02-03"` and `"999-12-31"` for years 1, 100
  and 999.

  This reached four paths, and the failure was different in each. In
  `.ms_canonical_value_tokens()` the canonical date and datetime keys
  are written into package bytes, so the same input produced different
  packages on the two platforms — and nothing errored, because both
  sides of a `codes.csv` comparison shifted together. In
  `.ms_sdp_observation_typed_character()` and the observation
  normalizer, the rendered text is matched against a `[0-9]{4}` year
  pattern, so on Linux a valid year-1 date was rejected as malformed and
  a normalized value would not have survived a second normalization. In
  the EML export, a round-trip check compared the reformatted date
  against the user’s own token, so a valid `dateTime` calendar value
  **aborted the export** on Linux while exporting cleanly on macOS. The
  spreadsheet-preview reader had the implicit form of the same defect,
  via [`as.character()`](https://rdrr.io/r/base/character.html) of a
  Date.

  Calendar text is now rendered through `R/platform-time.R`. The fix is
  deliberately narrow — only the year is built by hand, and `%m`, `%d`,
  `%H`, `%M`, `%OS` stay with strftime, because `%OS6` *truncates* the
  fractional second where `sprintf("%.6f", ...)` rounds and a hand-built
  timestamp would have changed bytes on the platform that was already
  correct. Verified byte-identical to the previous calls for every year
  the two platforms already agreed on. **On macOS nothing changes; on
  Linux, packages written with a pre-1000 date now match.**
  `tests/testthat/test-year-padding-guard.R` fails on any new
  [`format()`](https://rdrr.io/r/base/format.html) carrying a raw `%Y`.

  metasalmonpy hit the identical split in Python in 0.2.0 and pads
  unconditionally, so this brings metasalmon into line with the mirror
  rather than the other way round (Brett’s 2026-08-17 ruling); parity
  register row 40.

- **Inferred temporal coverage and EDH temporal positions are padded
  too.** Looking for the `%Y` sites turned up a *second*, unrelated
  defect: [`as.character()`](https://rdrr.io/r/base/character.html) of a
  `Date` is not [`format()`](https://rdrr.io/r/base/format.html). Since
  R 4.3 it takes an internal fast path that emits an unpadded year on
  **every** platform, macOS included — so the two defects point in
  opposite directions, and a path that formats on one side and coerces
  on the other mismatches on macOS and matches on Linux.
  `infer_dataset_metadata_from_resources()` used it for
  `temporal_start`/`temporal_end`, which are computed from the user’s
  own date columns and written into `metadata/dataset.csv`, EML
  `calendarDate` and EDH `gml:beginPosition`; the EDH metadata accessor
  used it for every temporal field, behind an
  `inherits(value, c("POSIXct", "POSIXt", "Date"))` test whose two
  branches were identical, so it read as though the case was handled and
  did nothing. A year-999 coverage bound emitted `999-01-01` — not a
  valid `xs:date`. Both now go through `.ms_iso_character()`, which pads
  the rendered text without re-deriving it, so every four-digit year is
  byte-identical to before. **This is not fully fixed**:
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  still writes resource columns uncoerced, so a `Date` column with a
  pre-1000 year is written as text this package’s own reader cannot
  parse. That needs a decision about where type coercion belongs and is
  tracked as backlog
  [\#93](https://github.com/salmon-data-mobilization/metasalmon/issues/93).

- **A `datetime` observation dimension no longer rejects a valid
  package.** *(Correction, 2026-08-24: this entry reads as though R
  found and fixed the defect first. metasalmonpy had fixed it seven days
  earlier — it had deliberately mirrored the defect, then repaired it —
  so R was the follower here. Recorded as parity row 55, which the entry
  should have cited.)* Since 0.2.0 `.ms_sdp_observation_validate_data()`
  has read resources through
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md),
  which types each column from the dictionary, so a column declared
  `datetime` reaches the observation validators as a POSIXct rather than
  as CSV text. The normalizer took
  [`as.character()`](https://rdrr.io/r/base/character.html) of it,
  yielding `"2024-01-31 10:00:00"` — a space, no `T`, no zone — and
  tested that against a strict ISO-8601 pattern the string can never
  match. Every package with a datetime-typed dimension was rejected, and
  [`write_sdp_observation_structures()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_sdp_observation_structures.md)
  refused to write one. The normalizer now formats the temporal classes
  into the canonical lexical form the validators expect; character input
  is untouched, so malformed text still fails its pattern. The same
  lexical form is used where observed `sosa:usedProcedure` codes are
  compared against `metadata/codes.csv`, which had the identical
  exposure.

- **ISO-8601 instants keep their time of day.**
  [`as.POSIXct()`](https://rdrr.io/r/base/as.POSIXlt.html) has no
  ISO-8601 entry in its default format list: given
  `"2024-01-31T10:00:00Z"` it falls through to `"%Y-%m-%d"` and silently
  returns midnight. Both the observation normalizer and the caster did
  this, so two distinct instants on one date collapsed to a single grain
  key — a genuine invariance violation would go unreported, and a
  legitimate sub-daily series looked self-contradictory. Instants are
  now parsed explicitly, with a `+HH:MM` or `-HH:MM` zone offset folded
  into UTC rather than discarded. The defect was unreachable before the
  fix above, because every datetime dimension aborted first;
  metasalmonpy’s mirror was correct throughout, and this brings
  metasalmon into line with it.

- **The shipped 30-row example now passes
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)**
  (backlog
  [\#98](https://github.com/salmon-data-mobilization/metasalmon/issues/98)).
  `inst/extdata/nuseds-fraser-coho-sample.csv` stored
  `START_DTT`/`END_DTT` as Oracle `DD-MON-YY` text while its bundled
  dictionary declared `value_type: date`, so writing the pair and
  validating aborted with 2 structural issues in **both** modes — the
  artifact the docs hand a new user as the fastest walkthrough failed
  the package’s own final gate. The data was fixed rather than the
  dictionary: the `date` declaration is the semantically correct one for
  `column_role: temporal` columns, the fuller 173-row example’s
  derivation script already converts the same columns to ISO, and
  retyping them `string` would teach users to discard date semantics
  whenever source bytes are ugly. The 28 values were converted with the
  same `%d-%b-%y` parse the package’s temporal inference uses (so the
  century pivot matches: `03-DEC-97` → `1997-12-03`); every other byte
  of the file is unchanged, and no other bundled metadata derives from
  the date format. The DD-MON-YY parsing test now carries its own inline
  Oracle-format fixture instead of leaning on the shipped sample, and a
  new round-trip test builds the package from the shipped artifacts and
  validates it so the pair cannot silently diverge again.

- **The shipped example dictionary’s two placeholder IRIs are replaced
  with released terms that resolve** (backlog
  [\#99](https://github.com/salmon-data-mobilization/metasalmon/issues/99)).
  `https://w3id.org/example/salmon#AbsoluteSpawnerAbundance` and
  `https://w3id.org/example/salmon#WildOriginConstraint` — both HTTP
  404, under a namespace nobody owns — shipped in
  `inst/extdata/column_dictionary.csv`’s one annotated row. They were
  recognisably placeholders, which is the problem: `REVIEW:` is the
  package’s marker for an unfinished IRI and strict validation rejects
  it, while a plausible-looking `w3id.org` IRI passed every offline
  check. `term_iri` is now the released `gcdfo:SpawnerAbundance` (an
  `owl:Class` in gcdfo 0.0.9, so `term_type` moves from `skos_concept`
  to `owl_class`), and `constraint_iri` is the released
  `smn:NaturalOrigin` concept (“born and reared in the wild”, broader
  `smn:SalmonOrigin`) — the wild-origin filter the placeholder faked.
  `property_iri` stays `smn:Abundance`: which of `smn:Abundance` /
  `gcdfo:SpawnerAbundance` belongs in the property slot is open question
  Q9, and this fix deliberately does not prejudge it — the term slot
  holding the most specific released variable concept is defensible
  under either answer. A network-gated test now asserts every IRI in the
  shipped example metadata resolves.

- **Both shipped examples are now round-tripped through
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  by the test suite** (backlog
  [\#100](https://github.com/salmon-data-mobilization/metasalmon/issues/100)),
  the gate whose absence let
  [\#95](https://github.com/salmon-data-mobilization/metasalmon/issues/95),
  [\#96](https://github.com/salmon-data-mobilization/metasalmon/issues/96),
  and
  [\#98](https://github.com/salmon-data-mobilization/metasalmon/issues/98)
  ship invisibly. The 30-row example must pass **both** modes — its last
  strict blocker, a blank `tables.csv$observation_unit_iri`, is filled
  with the released `smn:EscapementEstimate` (the IRI for the
  `EscapementEstimate` observation unit the row already declared;
  resolves 200) — and the 173-row starter must pass lenient and fail
  strict with *exactly* its one documented failure
  (`Measurement columns require term_iri; missing in rows 8.`), so drift
  in either direction is caught. The shipped `codes.csv` was also
  repaired in passing: it declared 9 header columns while every data row
  carried 8 fields, so each read emitted 26 readr parsing problems; a
  well-formedness test now covers every shipped example CSV.

- **[`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
  now sees the targets retrieval found nothing for** (backlog
  [\#97](https://github.com/salmon-data-mobilization/metasalmon/issues/97)).
  Both entry paths short-circuited on an empty suggestions table, so a
  concept absent from every vocabulary — the strongest possible term-gap
  evidence, and precisely the case the term-request pipeline exists for
  — produced *zero* gaps and a console message that read like a clean
  result. A gap was detectable only when retrieval found *something* and
  it was judged insufficient.
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  now attaches its discovered targets as a `semantic_targets` attribute
  (additive; the existing `semantic_suggestions` /
  `semantic_llm_assessments` contract is unchanged), and
  [`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
  reports any target with no retrieval evidence at all as
  `gap_detection_basis = "no_candidates"` — distinguishing “nothing
  found” from “found and rejected” (`llm_request_new_term`). The check
  runs before `min_score` filtering, so a below-threshold candidate
  still counts as “found”; the explicit-`suggestions` path keeps its
  historical row-in/row-out behaviour; the 33-column gap row contract is
  unchanged.

- **Semantic ranking now puts `smn` above `gcdfo`, which is what the
  ontology preferences always said it did.** (Brett, 2026-08-17.) `smn`
  is the shared, reviewed salmon namespace and `gcdfo` is the DFO
  fallback: `inst/extdata/ontology-preferences.csv` ranks `smn` priority
  1 and `gcdfo` 2 where it lists `gcdfo` at all, and omits it entirely
  for `variable`, `property`, `constraint` and `statistical_modifier`.
  But `.ranking_profile_defaults()` disagreed with that file. Its
  `role_boost` gave `gcdfo` **1.3** against `smn`’s 1.7 for `variable`,
  `entity` and `method`, and the base weights added only 0.1 more, so
  the entire preference came to a **0.5** margin — while the routine
  per-candidate bonuses any candidate can earn reach **0.6** on their
  own (0.2 label overlap plus 0.4 cross-source label agreement across
  three sources). A `gcdfo` term that merely matched the query text
  therefore outranked the reviewed `smn` term, and the preference was
  decided by whichever candidate happened to collect bonuses rather than
  by the declared source authority. `gcdfo` is now a flat **1.0** in
  every role and the base weights are `smn` 1.2 / `gcdfo` 1.0, restoring
  a margin of 0.5–0.7 that the bonus stack does not overturn. **This
  changes ranking order**: where an `smn` and a `gcdfo` candidate
  previously came back with `gcdfo` first, `smn` now leads, and
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  /
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  top-1 picks can change accordingly. The measured differential against
  metasalmonpy — six tie-heavy candidates under four input permutations
  — now returns the same order *and the same scores* on both sides
  (`smn` 2.75, `gcdfo` 2.65); the ordering half of
  `knowledge/parity-deviations.md` row 32 was an R defect, not a Python
  gap. Pinned by `tests/testthat/test-smn-outranks-gcdfo.R`.

- **The statistical-modifier role reaches the ranking layer.** Two 0.3.0
  leftovers, the same class as the role-hint gap that release already
  fixed: `inst/extdata/ontology-preferences.csv` had no
  `statistical_modifier` row at all, so the new role ranked with no
  source preferences; and the bundle review prompt still told the model
  to judge “variable, property, entity, unit, constraint, and method
  together”, naming a slot the dictionary no longer has while omitting
  the one it gained. The `method` preference rows are correct and stay —
  that role survives for code values.

- **`statistical_modifier` reached ranking with no source preference at
  all.** The role has had `inst/extdata/ontology-preferences.csv` rows
  since 0.3.0 (`smn` priority 1, then I-ADOPT and STATO) and
  [`sources_for_role()`](https://salmon-data-mobilization.github.io/metasalmon/reference/sources_for_role.md)
  serves it from `smn` and `ols`, but
  `.ranking_profile_defaults()$role_boost` had no `statistical_modifier`
  entry, so the role was scored on base weight alone — the sixth surface
  of the role contract, silently absent exactly as `AGENTS.md` warns
  \[corrected 2026-08-24: the **seventh** surface — this entry inherited
  the off-by-one from the in-code comment, now fixed\]. It now carries
  `smn = 1.5, ols = 0.4`, and a new guard fails if any role with ranking
  preferences lacks a `role_boost` entry.

- **SDP-extension IRI validation no longer accepts Unicode whitespace,
  and one predicate now owns the check.**
  `.ms_sdp_extension_is_absolute_iri()` — the validator behind
  observation structures, KNB publication and reproducibility manifests
  — applied `perl = TRUE` to `[^[:space:]]`, and PCRE’s `[[:space:]]` is
  ASCII-only where R’s default TRE engine resolves it against Unicode.
  So it *accepted* an IRI containing U+3000 IDEOGRAPHIC SPACE or U+1680
  OGHAM SPACE MARK while `write_eml()` and
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  rejected the same string: a package could clear extension validation
  and then fail EML export on a character invisible in a diff. RFC 3987
  requires those characters to be percent-encoded, so the permissive
  answer was the wrong one; dropping `perl = TRUE` makes this validator
  stricter and aligns all three. **Observable change:** an `iri` field
  containing non-ASCII whitespace that previously validated is now
  rejected. The shape is now defined once, in `R/iri-predicates.R`, and
  called by the SDP-extension, EML and SSSOM validators — four
  near-copies of one regex is how they came to disagree. EML and SSSOM
  behaviour is unchanged; they already ran under TRE. The
  measurement-decomposition validator deliberately keeps its own
  narrower, ASCII-classed pattern, mirrored character-for-character in
  metasalmonpy. Backlog
  [\#85](https://github.com/salmon-data-mobilization/metasalmon/issues/85);
  see the parity-deviations register, row 28.

- `migrate_sdp_methods(dry_run = TRUE)` previews the undeclared-table
  stop. The check sat after the dry-run early return, so a clean preview
  promised a migration the real run then refused. Nothing could be
  corrupted — the rewrite is atomic — but the preview was not honest
  about the outcome.

- **[`validate_sdp_reproducibility_manifest()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_reproducibility_manifest.md)
  accepts a manifest written by metasalmonpy, and the accepted writer
  set now has one owner.** The honest-provenance ruling reached this
  artifact’s *writer* and not its reader: the validator still demanded
  `generated_by = "metasalmon::write_sdp_reproducibility_manifest"`, so
  a `reproducibility/manifest.json` written by the Python mirror was
  rejected outright — and because
  [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
  validates the manifest while planning, that also blocked KNB
  publication of any Python-written SDP, not just direct validation.
  **Observable change:** a manifest carrying
  `metasalmonpy.write_sdp_reproducibility_manifest` +
  `metasalmonpy_version` now validates; for the same declared artifact
  set the two implementations’ manifests differ in nothing else,
  verified by driving both writers over the same tree. Two smaller
  behaviour changes come with it: a `metasalmon_version` that is
  whitespace-only, or not a string at all, is now rejected rather than
  accepted, which is what the decomposition validator and one Python
  reader already did. *(Correction, 2026-08-24: this entry shipped
  saying “both Python readers”. The 0.4.0 parity audit measured it —
  only one refused a non-string version, and metasalmonpy’s other reader
  was fixed to match in its own 0.4.0. The claim was true of the
  behaviour and wrong about how widely it already held.)*

  The ruling had been applied one artifact at a time, re-typing the same
  pair of writer strings each time — SSSOM in PR
  [\#43](https://github.com/salmon-data-mobilization/metasalmon/issues/43),
  decompositions in PR
  [\#44](https://github.com/salmon-data-mobilization/metasalmon/issues/44),
  and this one missed — so the set now lives once in `R/provenance.R`
  and all three validators resolve their accepted writers through it. A
  structural guard (`tests/testthat/test-provenance.R`) fails if any
  manifest validator re-types a writer literal, which is the part that
  let a fourth manifest type repeat the omission. Backlog
  [\#88](https://github.com/salmon-data-mobilization/metasalmon/issues/88);
  see the parity-deviations register, row 29.

- [`validate_sdp_measurement_decompositions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_measurement_decompositions.md)
  accepts a manifest written by metasalmonpy, exactly as
  [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  now does — the mirror writes byte-identical decomposition CSVs and
  honestly names itself in the provenance block. Unknown generators and
  missing versions stay rejected. See the parity-deviations register,
  row 12.

- [`validate_sdp_sssom()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_sdp_sssom.md)
  accepts a manifest written by metasalmonpy
  (`generated_by = "metasalmonpy.write_sdp_sssom"` with
  `metasalmonpy_version`). The mirror writes byte-identical mapping-set
  artifacts and honestly names itself in the provenance block; rejecting
  that provenance made every Python-written SDP fail R validation for no
  data reason. Unknown generators, and known generators missing their
  version, stay rejected. See the parity-deviations register, row 11.

### Documentation

- Two new vignettes, roadmap stream S11 slice 2. **Migrating to SDP
  0.3.0** (`vignettes/migrating-to-sdp-0-3-0.Rmd`) is the user-facing
  guide to the 0.3.0 breaking change that until now existed only as a
  NEWS entry: why a method is not part of what a value *is*, the three
  exact placements with a worked example of each, the new
  `statistical_modifier_iri` slot and when it applies, a complete
  offline
  [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
  walkthrough, every stop-and-report case with how to resolve it, and
  where each column of the removed `metadata/methods.csv` registry now
  belongs. **Tidy Data for Salmon Data Packages**
  (`vignettes/tidy-data-for-sdp.Rmd`) documents the 0.2.6 enforcement:
  declared-primary-key uniqueness, the value-like column-name warning
  and the heuristic behind it, and the
  [`tidyr::pivot_longer()`](https://tidyr.tidyverse.org/reference/pivot_longer.html)
  reshape, with the validator’s actual messages.

- Vignette corrections found auditing the set against 0.3.0. The
  quickstart and the FAQ both still named a dictionary *method* slot
  that 0.3.0 removed, and the quickstart’s “never auto-filled” claim was
  also wrong on the deterministic path, where a constraint or
  statistical modifier is applied when the column text carries the
  evidence. The publication guide listed a blank `observation_unit_iri`
  as an EDH rebuild refusal (only a `REVIEW:` value is) and listed
  “methods” in the closed KNB inventory (the artifact is gone; a package
  carrying one is refused). The vocabulary guide’s `property` source row
  omitted QUDT, and the glossary’s quick-reference row still named four
  I-ADOPT components instead of five.

## metasalmon 0.3.0

Roadmap S8, second half: the sdp-0.3.0 method placement model. A method
describes how a value was produced; it was never part of what the value
*is*, and the old placements let the two blur. This release implements
the spec that separates them.

### Breaking changes

- **`column_dictionary.csv` loses `method_iri` and gains
  `statistical_modifier_iri`.** A statistical modifier (I-ADOPT
  `StatisticalModifier`) is part of variable identity — a *mean* weight
  and a *maximum* weight are different variables — so it belongs in the
  dictionary. A method never was: a procedure shared by a whole table
  now lives in `tables.csv` `method_iri`, protocols are cited through
  `protocol_iri` / `protocol_citation` on `tables.csv` and
  `dataset.csv`, and a method that varies row by row lives in the data
  as a code column resolving through `codes.csv` `term_iri` to
  shared-vocabulary procedures.

- **The `metadata/methods.csv` registry is gone**, and
  `write_sdp_methods()`, `read_sdp_methods()`, and
  `validate_sdp_methods()` are removed with it. Method labels and
  descriptions belong in the shared vocabulary, not in per-package
  registries that restate it. Every surface that consumed the registry —
  observation-structure validation, EML method steps, KNB publication —
  now reads the new placements, and a package still carrying a
  `methods.csv` gets an error pointing at the migration.

- **[`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
  migrates sdp-0.2.0 packages.** It relocates what can be relocated
  mechanically and **stops and reports** on anything needing a judgement
  call: columns of one table bound to different methods stop the
  migration (you decide whether to split the table, cite a protocol, or
  move the method into the data); unresolved `REVIEW:` bindings are
  dropped and reported; registry labels are reported toward the shared
  vocabulary. The rewrite is atomic — on any stop, nothing on disk
  changes. Descriptor-only packages are handled too: the legacy
  `iAdopt:methodIri` custom key is read by the migration (and only by
  the migration).

- **The semantic pipeline reviews a statistical-modifier slot instead of
  a method slot.** Measurement bundles carry variable, property, entity,
  unit, constraint, and statistical modifier; a statistical-modifier
  target is emitted only when the column text names an aggregation
  (mean, maximum, total, peak), so plain measurements do not gain review
  volume. The code-level method role survives — codes still resolve to
  shared `sosa:Procedure` concepts — and
  `sources_for_role("statistical_modifier")` searches SMN and OLS.
  Measurement decompositions drop the `method` component role for the
  same reason the dictionary did: a decomposition row binds one
  variable’s identity, and a row-varying procedure would pin an
  arbitrary one.

- **EML method steps now come from the placements.** Table-level method
  and protocol fields and dataset-level protocol fields each emit a
  method step, and row-varying procedures actually used by the data are
  listed from their code resolutions. The
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  return value’s `methods` is now the placements tibble and
  `used_methods` the used-procedure IRIs. Every vocabulary IRI the
  method path emits stays inside the reviewed closure: a table-level
  `method_iri` needs an accepted semantic-review ledger row, and
  table-level and used row-varying procedure IRIs must appear in the
  vocabulary snapshot. Protocol IRIs are citations, not vocabulary
  terms, and are not gated.

### Fixed

- **The statistical-modifier slot can actually be filled from smn.** The
  role-hint vocabulary never learned the new role, so every genuine
  modifier concept — they live in smn’s controlled-vocabularies module —
  reached review carrying only a `constraint` hint, and the
  deterministic role-type validator downgraded 100% of correct accepts
  to `review`. Both hint builders now emit `statistical_modifier`,
  [`sources_for_role()`](https://salmon-data-mobilization.github.io/metasalmon/reference/sources_for_role.md)’s
  companion index filter gained the matching case (it previously fell
  through to “keep the whole ontology”), and a new
  `SEM_MODIFIER_EVIDENCE_REQUIRED` validator holds an accept to the same
  aggregation evidence the suggestion path requires.

- **A table or dataset method/protocol placement that is not an absolute
  IRI is now reported.** Moving methods onto `tables.csv` and
  `dataset.csv` meant those fields needed the IRI-shape check the
  dictionary columns already had: the Frictionless schema accepts any
  string, and the validator that does check IRI shape only runs when the
  optional observation-structure sidecars exist. A table could therefore
  claim `methods/weir-count` and validate with zero issues.

- [`migrate_sdp_methods()`](https://salmon-data-mobilization.github.io/metasalmon/reference/migrate_sdp_methods.md)
  hardening found in review: two carriers disagreeing about one column’s
  method now stop the migration instead of the dictionary silently
  winning and the descriptor’s IRI being erased; bindings that name an
  undeclared table, or that carry no table/column, stop before any write
  rather than reporting a placement that lands nowhere; `dry_run`
  rejects non-logical input (`isTRUE(1)` is `FALSE`, so a truthy
  non-logical would have taken the destructive branch).

- A failed rollback inside the shared atomic writer no longer deletes
  the backup holding the original bytes, and the warning now names that
  file.

- The bundled `column_dictionary.csv` template had unquoted commas in
  two descriptions, so every field after them shifted and the rows
  parsed into schema-invalid `column_role`/`value_type` values.
  Pre-existing since the template was added; the descriptions are now
  quoted.

- The default remote SDP schema source is pinned to the spec release tag
  the package implements (now `sdp-0.3.0`) instead of the upstream
  `main` branch, so an upstream spec release can no longer break
  networked schema loads. The `metasalmon.sdp_schema_base_url` option
  still overrides it.

## metasalmon 0.2.6

Roadmap S8, first half: the tidy-data foundations the method placement
model depends on.

### New

- [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  checks that a declared `primary_key` actually identifies a row. The
  field was declared in `tables.csv` and read by nothing that tested it,
  so a table could claim a key and ship duplicates — the tidy principle
  “each observation forms a row” going unverified. Now an error.

- Column names that look like data values are reported. Bare year-like
  names, or a shared stem with numeric suffixes, across three or more
  columns. A **warning, never an error**: the SDP may accept untidy
  data, it should simply stop implying it checked. The message points at
  [`tidyr::pivot_longer()`](https://tidyr.tidyverse.org/reference/pivot_longer.html).

- Unresolved `MISSING METADATA:` placeholders are surfaced in the
  default validation mode. They were already errors under
  `require_iris = TRUE`; an ordinary call returned zero issues and said
  nothing, so a package could look clean while stating in its own
  metadata that its metadata was missing.

## metasalmon 0.2.5

### Fixes

- Credential redaction covers qualified token names. The pattern named
  `dataone_token` specifically, so the production credential was
  redacted and `dataone_test_token` was not — the worst possible split,
  since staging is the credential a first-time user is most likely to
  paste into a script. Captured HTTP and provider errors are stored in
  returned tibbles and written to CSV, so this leaked at rest, not only
  on screen. The rule is now structural — any qualified `*_token` name —
  so a credential introduced later is covered without another patch.
  `token` must be the final name segment, so token-count fields in
  provider diagnostics (`max_token_count`, `total_tokens`) are left
  intact — they carry the numbers needed to correct a rejected request.

### Internal

- The second redaction implementation is deleted. `.ms_knb_redact()` and
  `.ms_redact_secrets()` were two implementations of one security
  contract, and only one was extended when the pattern last changed —
  which is exactly how the gap above arose. KNB messages now redact
  through the shared function, which is strictly stronger: it also
  catches `x-api-key`, provider API keys, and serialized JSON credential
  forms that the deleted version missed.

## metasalmon 0.2.4

### Breaking changes

- **The canonical CSV missing-value contract is now a single token: an
  empty field.** Data resources were written with readr’s default
  `na = "NA"` while metadata used `na = ""`, and everything was read
  with `na = c("", "NA")`. `"NA"` is a real fisheries gear code, so a
  literal `"NA"` and a genuinely missing value produced **identical
  bytes** — the distinction was destroyed at write time, where no reader
  could recover it. Both sides now use `""`.

  What changes for you: a literal `"NA"`, `"N/A"`, or `"null"` in a data
  column now round-trips as the string it is. If you have a
  **hand-authored** package whose CSVs use the two characters `NA` to
  mean missing, those cells now read as the literal string `"NA"`;
  rewrite them as empty fields.

  Consequence worth knowing: because no non-empty token parses as
  missing any more, EML `missing_values` codes are only meaningful for
  tokens the reader treats as missing, and the canonical writer emits
  none. EML now represents absence directly rather than through a code
  that collided with real data. The guard that rejects an undeclared
  non-empty missing token is retained as an invariant and is unreachable
  through the canonical writer.

### Fixes

- [`ms_setup_github()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ms_setup_github.md)
  no longer defaults `repo` to a specific private dataset repository.
  Nothing about the function is dataset-specific — it finds git, creates
  or locates a PAT, and stores it — but the default meant a user calling
  [`ms_setup_github()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ms_setup_github.md)
  with no arguments had their setup “verified” against a repository they
  could not read, so a perfectly good token was reported as broken.
  `repo` is now optional: supply it to additionally verify access, omit
  it to just set up the PAT.

### Internal

- Three examples now run:
  [`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md),
  [`validate_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_dictionary.md),
  and
  [`suggest_dwc_mappings()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_dwc_mappings.md)
  were wrapped in `\dontrun{}` despite executing offline in under a
  second. Running them immediately caught two real defects that
  `\dontrun{}` had been hiding — one used `%>%`, which examples do not
  have attached, and another wrote a package directory into the working
  directory because it omitted `path`.
  [`check_for_updates()`](https://salmon-data-mobilization.github.io/metasalmon/reference/check_for_updates.md)
  and
  [`validate_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_salmon_datapackage.md)
  moved to `\donttest{}` (network, and ~6s respectively).

  The roadmap estimated ~15 such examples; measuring each one offline
  showed only 5 actually run, because most `\dontrun{}` blocks are
  illustrative sketches using `path/to/package` placeholders rather than
  runnable code held back by caution. Making those real is a larger job
  than un-wrapping.

- The GitHub read-helper tests point at metasalmon’s own public
  repository instead of a private one, so they exercise
  [`read_github_csv()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_github_csv.md)
  and
  [`read_github_csv_dir()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_github_csv_dir.md)
  everywhere including CI rather than skipping with a

  404. The `METASALMON_GITHUB_TEST_*` environment variables still
       redirect them at a private repository when testing those
       permissions specifically.

- CI runs the suite under a non-C ambient collation (`LANG`/`LC_ALL` =
  `en_US.UTF-8`, with `fr_FR.UTF-8` also generated for `LC_TIME`). The
  differential guards on the byte-reproducibility contract compare an
  ordering against a contrasting locale and skip when none exists, so on
  a default C/POSIX runner they had been passing vacuously — the guards
  protecting the package’s canonical bytes gave no CI signal. They now
  execute, and the whole suite passes under a locale that collates
  differently, which is the first actual evidence for the
  locale-independence claim rather than an assumption. CI skips drop
  from 9 to 6.

- CI now installs [dataone](https://github.com/DataONEorg/rdataone),
  [datapack](https://docs.ropensci.org/datapack/), and `{XML}`, and a
  guard fails the build if any optional package the suite needs is
  missing. `R-CMD-check.yaml` installed only `devtools` and `rcmdcheck`,
  so five tests of the DataONE adapter boundary — the code that talks to
  the repository during live publication — skipped silently on every
  machine including CI and had never executed. They pass. The
  distinction the guard encodes: locally a missing optional package is
  an environment fact and skipping is correct; in CI it is a workflow
  regression and must fail.

## metasalmon 0.2.3

Roadmap step 4: publication ergonomics and provider robustness.

### New

- [`publish_sdp_to_knb()`](https://salmon-data-mobilization.github.io/metasalmon/reference/publish_sdp_to_knb.md)
  gains `overwrite`. A dry run could not be re-planned after correcting
  an input: three separate gates — the SDP archive writer, the
  plan-mismatch check, and the resource-map ownership check — each
  treated an existing artifact as a published one, and none of the
  messages said that a manual
  [`unlink()`](https://rdrr.io/r/base/unlink.html) was the only way
  forward. `overwrite = TRUE` now rebuilds derived artifacts and
  replaces a manifest and resource map left by an *unpublished dry run*.
  Anything that reached the network is unaffected: a manifest whose
  status is not `dry_run` still requires a reviewed revision, because
  its DataONE PIDs are immutable, and live publication is still gated by
  `confirm`.

### Fixes

- The default LLM providers now retry. `.ms_llm_retry_limit()` returned
  1 attempt for everything except two special-cased models, so
  `attempt >= attempts` was true on the first pass and the
  retryable-error classifier was never consulted — a 429 or a 503 failed
  the whole review on the first try, after the user had already paid for
  every preceding request. `Retry-After` is now honoured in both its
  delta-seconds and HTTP-date forms and capped at 60s, with jittered
  exponential backoff otherwise so a batch that hits one rate limit does
  not retry in lockstep.

- The BioPortal API key travels in an `Authorization` header instead of
  the query string, where it was written into request logs at both ends
  and printed verbatim by the timeout warning. URLs are additionally
  redacted before being displayed or recorded.

## metasalmon 0.2.2

Roadmap step 2: the semantic pipeline at real scale.

### Fixes

- The term-search index caches now actually prevent work.
  `.smn_term_index()` and `.gcdfo_term_index()` checked their cache
  stamp *after* fetching and parsing, so every
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  call paid 11 conditional GETs and a full reparse of every SMN Turtle
  module before discovering nothing had changed — projected at roughly 8
  CPU-hours for a 5-table x 200-column package. An index is now resolved
  once per session. The trade is deliberate: a module updated upstream
  mid-session is not picked up until `refresh = TRUE`, matching the
  decision already taken for the schema bundle, and it is the stronger
  guarantee for seeding, where two columns in one package must not be
  seeded against two different ontology versions.

- `METASALMON_CACHE` is read at call time. As a top-level binding it was
  evaluated when the namespace was built, so an installed package
  captured the build machine’s environment and the result cache could
  never be enabled by a user — only
  [`pkgload::load_all()`](https://pkgload.r-lib.org/reference/load_all.html)
  ever saw the developer’s own setting.

- A failed vocabulary lookup is no longer indistinguishable from a
  successful empty one. `.safe_json()` returned `NULL` for both, every
  caller collapsed that into an empty result, and the diagnostic
  recorded `status = "success", count = 0` — so a degraded OLS or
  BioPortal looked exactly like “no such term exists”, which is the
  input that drives `request_new_term` escalation. An outage could
  therefore manufacture ontology gaps. Failures are now signalled,
  recorded per source in the `diagnostics` attribute as
  `status = "http_error"`, and surfaced as a warning; a degraded lookup
  is never written to the result cache.

## metasalmon 0.2.1

Closes the last two P1 items whose fixes change written artifacts, so
they ship ahead of the larger roadmap steps.

### Fixes

- Semantic ranking is now reproducible across locales. Score ties broke
  on character keys (`source`, `ontology`, `label`, `iri`), and with
  `seed_semantics = TRUE` the top-1 pick becomes a written IRI in
  `column_dictionary.csv` — so the same input seeded differently on
  macOS and in a C-locale container. All nine ordering sites in
  `R/semantics-helpers.R` and `R/term_search.R` now use explicit C
  collation, and seven functions are registered in the collation guard.
  This was the last locale-dependence in the package. Note that
  `.apply_embedding_rerank()` also selected its rerank set with
  `order(-score)` alone, so *which* rows were reranked depended on input
  order; it now tie-breaks on `label`.

- Per-resource schema URLs in `datapackage.json` are derived from the
  loaded SDP bundle rather than composed from a hardcoded constant.
  Every URI in a written descriptor — profile, rules, and per-resource
  schemas — now comes from one validated bundle. The constant remains as
  the fallback for a bundle that predates the v0.2 extension resources.

## metasalmon 0.2.0

Remediates the nine highest-priority defects from the 2026-08-10
ecosystem review
(`knowledge/plans/2026-08-10-comprehensive-ecosystem-review.md`).

### Breaking changes

- [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  now types data resources from the column dictionary’s `value_type`
  instead of letting readr guess, and **columns the dictionary does not
  declare are read as character rather than guessed**. The dictionary is
  the sole type authority, which is what makes the write/read round trip
  lossless. A value that does not satisfy its declared type is kept as
  its raw token rather than silently becoming `NA`, and the mismatch is
  reported as a structured validation issue. Declared columns are
  collected as text and converted only when the conversion is faithful,
  judged against the original token — so an unparseable value, a
  fractional `integer`, an `integer` or `number` whose precision or
  magnitude a double cannot hold, and a `datetime` finer than a
  `POSIXct` can represent at that instant all keep their exact token
  rather than being silently accepted, rounded, clamped, or truncated.
  Both numeric and datetime checks are magnitude-aware rather than fixed
  thresholds. Both `integer` and `number` otherwise read as double,
  because
  [`readr::col_integer()`](https://readr.tidyverse.org/reference/parse_atomic.html)
  silently `NA`s values past 2^31 (readr’s guesser also produced double
  here, so this is not a change);
  [`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md)
  remains the way to get exact R classes.
- `write_salmon_datapackage(overwrite = TRUE)` no longer empties the
  package directory. It replaces only the files it owns — the
  `metadata/` SDP CSVs, the `data/` resources declared in `tables.csv`,
  `datapackage.json`, and the ownership sentinel — and preserves
  everything else. Pass the new `prune = TRUE` to restore the previous
  behaviour.
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  gained the same argument.
- Newly written `datapackage.json` files declare the current SDP profile
  URI (`salmon-data-mobilization.github.io`), which is what the live
  upstream profile requires. Reading packages that declare the previous
  URI is unaffected.
- `Imports: dplyr (>= 1.1.0)`, required by `arrange(.locale = )`.

### Fixes

- **`zip` is no longer pinned to an exact version, at either layer.**
  `zip (== 3.0.1)` against a CRAN that ships 3.0.2 made metasalmon
  uninstallable. Relaxing only `DESCRIPTION` was not enough: the runtime
  guard `.ms_knb_require_zip_version()` was an equally exact check, so
  the package would install and then abort on every KNB publication
  path. That guard is now a reviewed-version allowlist,
  `c("3.0.1", "3.0.2")`. Both versions were byte-compared for
  metasalmon’s exact
  [`zip::zip()`](https://r-lib.github.io/zip/reference/zip.html) call
  against a fixture covering nested paths, non-ASCII filenames, an empty
  file, incompressible bytes, and highly compressible bytes; the
  archives are identical. The determinism contract therefore still
  holds, and it is enforced where it belongs — at the KNB boundary, not
  in a dependency pin that blocked the majority of users who never
  publish to KNB. An unreviewed `zip` still fails loudly, with a message
  saying to byte-compare before widening the allowlist.
- **Remote SDP schema loading works again.** Upstream `smn-data-pkg`
  migrated every profile `$id`; metasalmon asserted equality against the
  old constant, so `source = "remote"` aborted and the default `"auto"`
  silently fell back to a stale vendored bundle. Identity is now derived
  from the loaded bundle and only checked for internal consistency, so
  an upstream identifier change is followable rather than fatal. The
  vendored profile and rules were re-vendored.
- **A multi-table dictionary is no longer applied in full.**
  [`apply_salmon_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_salmon_dictionary.md)
  compared a column against a same-named local, which the dplyr data
  mask shadows into a tautology, so every table’s renames, coercions,
  and factor levels were applied while the warning said otherwise.
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  had the same bug for `dataset_id`, leaking other datasets’ columns
  into `datapackage.json`.
- **[`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  no longer writes packages its own validator rejects.** Character code
  values such as `"0.10"` and `"100000"` were re-guessed as numeric on
  read and stringified back as `0.1` and `1e+05`, so a package failed
  validation against its own `codes.csv`.
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  inherited it.
- **Reviewed sidecars survive a rewrite.** The read → edit → write loop
  silently deleted reviewed SSSOM mapping sets, ordered measurement
  decompositions, EML and EDH XML, `eml-mapping.yml`, review notes, and
  `publication/` artifacts.
- **External text can no longer be evaluated as a cli message
  template.** A provider error containing
  `{Sys.getenv("OPENAI_API_KEY")}` printed the key, and an unbalanced
  brace — a column literally named `rate{pct` — replaced the intended
  message with `Error: Expecting '}'`. Fifteen sites now escape, and
  credentials are redacted where external text is captured rather than
  where it is displayed.
- **Canonical bytes and identifiers no longer depend on `LC_COLLATE`.**
  The DataONE resource-map PID, the plan fingerprint, SSSOM canonical
  bytes and manifest order, the measurement-decomposition hash, EML
  entity order, and both exported NuSEDS crosswalk tables all used
  locale-dependent ordering, so the same inputs produced different bytes
  on different machines and a package written on macOS could be rejected
  by a `LC_COLLATE=C` container.
- **Cancelling a term-request prompt no longer submits the issue.**
  [`askYesNo()`](https://rdrr.io/r/utils/askYesNo.html) returns `NA` on
  cancel and the guard tested
  [`isFALSE()`](https://rdrr.io/r/base/Logic.html). In the same
  workflow, exiting the routing menu aborted with “replacement has
  length zero”, and the candidate/rationale lines passed cli markup to
  [`glue::glue()`](https://glue.tidyverse.org/reference/glue.html),
  which fails to parse on every input — so interactive routing had never
  worked.
- `infer_value_type()` now distinguishes `datetime` from `date`;
  `POSIXt` previously collapsed to `date`.

### Also in this release (from the 0.1.8 merge)

- The C-collation contract is applied to the SDP v0.2 extension
  normalizers introduced in 0.1.8. `.ms_sdp_methods_normalize()` and the
  two `.ms_sdp_observation_normalize_*()` functions produce the
  canonical row order written to `metadata/methods.csv` and
  `metadata/structure/observation_*.csv`, and
  [`extract_sdp_observations()`](https://salmon-data-mobilization.github.io/metasalmon/reference/extract_sdp_observations.md)
  orders returned data by dimension columns — all previously with bare
  [`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html).

### Internal

- [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  refuses to update a package whose managed directories are reached
  through a symbolic link.
  [`file.exists()`](https://rdrr.io/r/base/files.html) follows links, so
  a `data/` or `metadata/` replaced by one would have made every managed
  child resolve outside the package and be deleted there. This matches
  the symlink discipline the KNB archive already enforces.
- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  replaces its own outputs rather than writing through them. A
  hard-linked `README-review.txt`, `semantic_suggestions.csv`, or EDH
  XML would otherwise have truncated the shared inode outside the
  package — [`Sys.readlink()`](https://rdrr.io/r/base/Sys.readlink.html)
  sees only symbolic links, and the pre-0.2.0 full-directory wipe had
  unlinked these entries implicitly.
- Provider failures on the measurement-bundle review path are redacted
  where they are captured, matching the non-bundle path. They are stored
  on the exported `semantic_llm_assessments` attribute, so display-time
  redaction would have been too late.
- Text reaching cli through the `.ms_*_abort()` forwarding helpers is
  escaped too. A decomposition column name is caller-supplied and was
  interpolated into an abort message, so a column named
  `{Sys.getenv("...")}` had its value evaluated into the error.
- New `R/cli-safety.R` (`.ms_cli_escape()`, `.ms_cli_bullets()`,
  `.ms_redact_secrets()`, `.ms_abort_external()`).
- Two static guard tests enforce the new contracts:
  `test-cli-safety-guard.R` and `test-collation-guard.R`. Both carry
  self-tests, and both are documented in `AGENTS.md`, which is now
  tracked in git — it had been ignored, so the shipped repo carried no
  contributor guidance at all.
- A live remote-schema test closes the gap that let the profile drift go
  unnoticed: the suite pins `sdp_schema_source = "vendored"`, and
  nothing had ever exercised a successful remote fetch.

## metasalmon 0.1.8

- Added exact-schema, atomic, symlink-safe readers and writers for the
  optional SDP `metadata/methods.csv` SOSA procedure registry and paired
  `metadata/structure/observation_*.csv` resources. Validation now
  enforces complete one-structure-per-measure coverage, required
  dimension grain, typed repeated-value invariance, static and
  row-varying procedure resolution, canonical descriptor inventory, and
  remains unchanged when the extension is absent. Multi-file writes
  stage and validate the CSV/descriptor set as one rollback-capable
  transaction. Extension, reproducibility, and KNB APIs also reject
  direct or trailing-slash package-root symlinks without rejecting
  harmless platform aliases in ancestor paths.
- Added
  [`extract_sdp_observations()`](https://salmon-data-mobilization.github.io/metasalmon/reference/extract_sdp_observations.md)
  to produce one deterministic normalized table per declared
  measure-specific observation structure without claiming RDF Data Cube
  conformance.
- `apply_semantic_suggestions(strategy = "reviewed")` now applies
  explicit accepted review decisions and preserves multiple constraints
  for one measurement as a deterministic, deduplicated,
  semicolon-separated `constraint_iri`. The LLM-reviewed strategy has
  the same multiple-constraint behavior; lexical `"top"` and all
  non-constraint roles remain single-winner.
- Added a deterministic, checksum-bound `reproducibility/manifest.json`
  API for the optional reviewed-selection, workflow, provenance, and
  source sidecars. Validation is closed over the exact directory
  contents and rejects symlinks, undeclared files, missing files, and
  checksum or byte-size drift.
- `publish_sdp_to_knb(representation = "expanded")` now deposits the
  closed SDP inventory as individually named objects with
  package-relative ORE locations, instead of a ZIP. It includes
  validated SSSOM, decomposition, methods, observation-structure, and
  reproducibility artifacts and can reconstruct the exact SDP hierarchy
  without publishing unrelated files. Archive mode remains available for
  compatibility.
- EML export now documents procedures actually used by observed
  measurements as method steps, including method/protocol IRIs,
  versions, descriptions, and citations; unused registry alternatives
  are not asserted as performed. The reviewed semantic-selection ledger
  defaults to the extended `reproducibility/` layout while retaining the
  legacy root path for existing reviewed packages.
- Updated generated SDP descriptors and the vendored
  profile/rules/schema bundle to the byte-verified canonical
  `salmon-data-mobilization.github.io/smn-data-pkg` publication URLs.
- Corrected the bundled demo dictionaries so organism counts use QUDT
  `Individual` as their unit, use the released Salmon Domain Ontology
  `smn:Abundance` characteristic as their property, and no longer assert
  the nonexistent QUDT `NumberOfOrganisms` property.
- Fixed semantic candidate ranking for legitimate provider results whose
  optional `match_type` is missing; they now receive the configured
  unclassified score instead of aborting
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md).
- Extended the reviewed QUDT-to-EML unit crosswalk so both HTTP and
  HTTPS forms of QUDT `Individual` (`INDIV`) serialize as the EML
  standard unit `number`.
- Made reproducibility-manifest ordering byte-stable across process
  locales, including artifact names that mix punctuation such as hyphens
  and underscores.
- Made exact KNB plans, ORE identifiers, access-policy normalization,
  and catalog-verification evidence locale-stable. Expanded SDP artifact
  paths now use the same radix ordering as their reproducibility and
  execution receipts.

## metasalmon 0.1.7

- Corrected the KNB package representation. New plans now upload each
  original SDP data resource, one friendly deterministic ZIP containing
  the complete canonical Salmon Data Package, one EML 2.2.0 metadata
  object that describes both representations, and one OAI-ORE resource
  map. Internal SDP CSV, JSON, SSSOM, and measurement-decomposition
  files no longer appear as unnamed KNB objects.

- Added immutable KNB revision planning through `revision_manifest`. A
  revised sidecar supplies a new `publication.revision_key`; metasalmon
  preserves the metadata series, reuses unchanged data objects, and
  verifies DataONE `obsoletes`/`obsoletedBy` links for the new EML and
  resource-map versions. Dry runs reject a reused key before any network
  call, and legacy verified schema-v2 manifests can be migrated into the
  archive-based schema-v3 plan.

- EML download URLs now use the KNB Member Node endpoint and preserve
  literal `urn:uuid:` colons, matching MetacatUI’s object-association
  behavior while Coordinating Node synchronization is delayed.

- KNB planning now rejects referenced vocabulary rows whose `source` or
  `ontology` label marks them as review candidates. This offline gate
  does not resolve IRIs or prove release governance; canonical
  transformation records must separately pin and verify the approved
  vocabulary release.

- Extended
  [`write_eml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_eml_from_sdp.md)
  with validated `otherEntity` supplements and deterministic revision
  keys. Added a copyable EML sidecar template and documented KNB private
  staging, persistent identifiers, retry states, revision semantics, and
  DOI minting as a separate per-metadata-version KNB release action.
  metasalmon never mints a DOI during deposit.

- Made deterministic ZIP construction fail closed around symlinks,
  unsafe or undeclared paths, changed existing archives, and tampered
  semantic manifests. Archive bytes are bound to the reviewed `zip`
  3.0.1 implementation, and publication planning rejects any custom EML,
  manifest, or resource-map path that would collide with the
  deterministic archive. Raw-object identifiers also bind the immutable
  DataONE filename, so renaming unchanged bytes creates a new object
  instead of a late SystemMetadata collision. Publication-specific
  `eml-mapping.yml` authorization and party details stay outside the
  downloadable canonical SDP archive.

- Added reviewed EML 2.2.0 export with deterministic identifiers and
  bytes, strict SDP/sidecar/vocabulary preflight, a closed hashed
  semantic-review ledger, exact raw-CSV missing-value audits, observed
  numeric/date domain checks, pinned source-document provenance, a
  reviewed QUDT-to-EML unit crosswalk, EML schema validation,
  non-dangling constraints, and conservative whole-variable topic/unit
  semantic annotations. Draft and review sidecars remain inspectable but
  only a final sidecar can be exported.

- Added opt-in KNB/DataONE publication planning and verified upload. Dry
  runs create an immutable exact-object manifest and deterministic
  OAI-ORE map without reading credentials; live calls require explicit
  redistribution confirmation, a server-verified ORCID subject matching
  the EML metadata provider, resumable low-level object creation,
  authenticated and anonymous readback, SystemMetadata/access checks,
  and coordinating-node catalog verification. `public = FALSE` is an
  explicitly named private-review path, but it still creates persistent
  production objects and verifies anonymous denial for both bytes and
  SystemMetadata for every uploaded member. Private completion also
  requires a complete authenticated catalog graph and zero matching PIDs
  through a separate credential-free catalog query. Reviewed SSSOM
  mapping sets remain inside the named SDP ZIP and retain canonical
  tab-separated serialization.

- Bound DataONE replication policy into the reviewed KNB plan and remote
  SystemMetadata checks. Restricted private-review deposits now
  explicitly request zero peer replicas and reject permissive
  replication on create or resume. Live calls also require a schema-v3
  review manifest whose policy and fingerprint recompute exactly. Public
  deposits explicitly retain the three-replica preservation policy that
  was previously inherited from the DataONE client default.

- Accepted zero as a valid server-owned DataONE `serialVersion` during
  KNB readback. The field is an `xs:unsignedLong`, and production KNB
  returns zero for newly created objects before a SystemMetadata update.

- Added strict package-native SSSOM 1.1 read/write/validation for
  reviewed concept alignments and version-scoped `sssom:NoTermFound`
  records. Mapping sets are deterministic and manifest-bound; undeclared
  files, literal assignments, decomposition columns, contradictory
  gap/mapping rows, and checksum drift are rejected before KNB planning.

- Added a catalog-neutral, manifest-bound SDP measurement-decomposition
  artifact for ordered property, entity, constraint, method, and unit
  components. It preserves repeated components, explicit vocabulary
  gaps, and dimension-to-value relations, validates exact dictionary
  closure and source provenance, and deliberately remains separate from
  SSSOM mappings and native I-ADOPT conformance claims.

- Corrected SDP inference and semantic matching defects found while
  exercising the package on the PSC Fraser Sockeye detailed release:
  terminal ID qualifiers no longer misclassify quality fields, nullable
  identifiers are not made required, profile versions follow the
  vendored rules, custom HTTP(S) rights URLs remain URL licence
  descriptors, biology-bearing query tokens are retained, and SMN
  term/module role and OWL-class metadata are preserved more accurately.

## metasalmon 0.1.6

- Added bundle-aware LLM review for measurement columns. Variable,
  property, entity, unit, constraint, and method candidates are judged
  together, while generic column, code, table, and dataset targets
  retain their established per-target path. Malformed bundle slots fall
  back independently and a provider failure preserves the deterministic
  shortlist.

- Made explicitly supplied semantic sources a strict allowlist for
  initial and retry retrieval. Omitted sources continue to use
  role-aware defaults, so callers can choose broad role-specific
  discovery or a deliberately bounded source set without retries
  escaping it.

- Expanded `semantic_llm_assessments` from 28 to 30 columns by appending
  `llm_escalated_from` and `llm_retry_query_rejection_reason`. Legacy
  rows are normalized additively, unresolved shortlist rejection
  preserves escalation provenance, and exact duplicate retry queries are
  recorded without another generation, search, or reassessment call.

- Extended
  [`detect_semantic_term_gaps()`](https://salmon-data-mobilization.github.io/metasalmon/reference/detect_semantic_term_gaps.md)
  to combine deterministic candidate gaps with final LLM
  `request_new_term` decisions while preserving its 23-column prefix.
  Gap rows retain target metadata, detection basis, model rationale,
  proposed-term fields, and escalation origin.

- Added first-class GCDFO term-request routing and repository-specific
  SMN and GCDFO issue bodies. Explicit row overrides take precedence
  over forced scope, recognized namespace evidence, and placement
  heuristics; rendering remains separate from explicit,
  curator-confirmed submission.

- Added deterministic post-review validators for method and constraint
  evidence, semantic role and ontology type, known property/unit
  dimensions, and curated redundancy. Failed checks downgrade `accept`
  to `review`, clear the selection, preserve model confidence, and never
  retrieve, substitute, or invent terms. Only variable, property,
  entity, and unit assessments remain eligible for automatic `REVIEW:`
  prefills.

- Added a versioned offline Theme A replay benchmark, pinned ontology
  provenance, raw-to-reviewed checksums, assessment-to-provider
  interaction lineage, recomputed immutable capture/cohort promotion, an
  exact clean-source three-run live gate, and GitHub Actions for replay,
  the full test suite, and `R CMD check`.

- Refactored Theme A evidence tests to reuse one in-process harness and
  cache immutable Git-object hashes instead of launching dozens of R and
  shell subprocesses. Exhaustive publication-integrity mutations run in
  a separate offline, path-filtered workflow. Live benchmark requests
  now require the explicit `--allow-live-api=true` acknowledgement;
  default local tests and CI temporarily blank provider credentials,
  remain isolated from LLM providers, and require no provider key.

- Updated the canonical package site, repository, issue tracker, install
  commands, update checks, OpenRouter attribution, and live SDP schema
  fetches to the `salmon-data-mobilization` organization. SDP 0.2
  profile identifiers remain unchanged because they are part of the
  current upstream contract.

- Refreshed the README, vignettes, generated reference pages, and
  pkgdown site to document the 0.1.4/0.1.5 behavior explicitly: context
  inputs are local file paths rather than parsed objects, context never
  enables LLM review by itself, non-UTF-8 text handling and source-label
  disambiguation are observable, and create-time EDH XML is a draft
  until the metadata is reviewed and rebuilt.

## metasalmon 0.1.5

- `create_sdp(include_edh_xml = TRUE)` now flags the create-time EDH XML
  as a draft: it still writes the file, but warns (and points to
  [`write_edh_xml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_edh_xml_from_sdp.md))
  when the package still contains `REVIEW:` IRIs or `MISSING`
  placeholders, so a draft is not mistaken for a reviewed export.
- LLM context files are now decoded more robustly: non-UTF-8 (Latin-1 /
  Windows-1252) text/CSV context files are detected and re-decoded
  instead of being silently corrupted, and two context files that share
  a base name no longer collide in chunk ids or the
  `llm_context_sources` column.
- `semantic_code_scope = "factor"` code selection now keys on
  `dataset_id` as well as `table_id`/`column_name`, so multi-dataset
  seed codes can no longer cross-match on a shared table/column name.
- Fixed
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  so LLM semantic-review options supplied while `seed_semantics = FALSE`
  now warn once instead of being silently ignored.
- Semantic LLM review now escalates an unresolvable `reject_shortlist`
  to `request_new_term`: when the model rejects the whole deterministic
  shortlist and the bounded retry round still finds no acceptable
  candidate, the assessment surfaces a likely ontology gap in
  `llm_decision` instead of a dead-end rejection.
- Hardened batched semantic LLM review: a single malformed item no
  longer voids the whole batch (only the affected target keys fall back
  to per-target review), duplicate target keys fall back instead of
  silently overwriting, the per-target fallback warning now reports
  *why* each key fell back, and a truncated or non-JSON provider
  response includes a sanitized content snippet in the error.
- Clarified the exported documentation for
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md),
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md),
  and
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md),
  including the new `reject_shortlist` -\> `request_new_term`
  escalation.
- Marked display-only vignette chunks as excluded from tangling so
  package checks do not execute credential, network, and local-file
  examples that are intentionally shown but not evaluated.
- Internal: deepened the semantic-review architecture without changing
  public signatures – centralized LLM context/option handling
  (`.ms_llm_review_plan()`), extracted semantic target discovery into
  `.ms_semantic_discover_targets()`, moved one-shot artifact inference
  into `R/artifact-inference.R`, and froze the semantic target-row and
  LLM assessment-row column contracts with direct tests.

## metasalmon 0.1.4

- Fixed `llm_context_files` handling in the
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  semantic-review path: context files must now be supplied as local file
  paths, parsed data-frame/XML/R Markdown objects fail early with a
  clear error, and context supplied without `llm_assess = TRUE` now
  warns that it will be ignored rather than silently producing
  deterministic-only output.
- Clarified the exported documentation for
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md),
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md),
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md),
  and
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  so users know context files affect only explicit LLM review.

## metasalmon 0.1.3

- Added a first package-native
  [`chat_decomposition()`](https://salmon-data-mobilization.github.io/metasalmon/reference/chat_decomposition.md)
  workflow for measurement-variable review: resumable R-console sessions
  now keep structured curation state separate from transcript history,
  ask grouped decomposition questions, and end in an explicit
  preview/approve or new-term artifact with SKOS-variable /
  `usedProcedure` wording.
- Added deterministic fallback behavior for provider-wide LLM review
  failures: when every LLM assessment errors but retrieved semantic
  suggestions are still usable, package-native semantic review now warns
  and preserves the deterministic shortlist instead of aborting the
  whole workflow.
- Added `llm_reasoning_effort` support for OpenAI semantic-review
  requests and omit explicit `temperature` for GPT-5 chat-completions
  payloads that require the provider default.

## metasalmon 0.1.2

- Fixed the seeded semantic-context warning path so
  `seed_semantics = TRUE` no longer crashes when mixed or previously
  unsupported `llm_context_files` trigger `cli` interpolation in package
  creation/review flows.
- Expanded `llm_context_files` handling so HTML/HTM, DOCX, `.R`, `.Rmd`,
  and `.qmd` inputs are read or normalized cleanly during LLM review
  instead of failing on unsupported-file warnings.
- Added Excel workbook context-file support for package-native LLM
  review, including `.xls`, `.xlsx`, and `.xlsm` inputs via the optional
  `readxl` package.
- Hardened LLM assessment parsing so malformed `accept` responses
  without a selected candidate degrade to `review`, and falsey
  `missing_context` placeholders no longer pollute outputs.
- Expanded LLM regression coverage with mixed-context bundle tests for
  the exact `chapi` + `ollama2.mistral:7b` configuration, including
  markdown, CSV, Excel, PDF, HTML, DOCX, and notebook/source context
  bundles across `dataset.csv`, `tables.csv`, `column_dictionary.csv`,
  and `codes.csv` targets.
- Finished the `scripts/llm-sanity-check.R` harness into a richer
  end-to-end smoke tool: it now generates per-case context bundles,
  records context formats in the summaries, rebuilds EDH XML after a
  simulated review pass, and writes stable CSV outputs under
  `artifacts/`.
- Added and linked a dedicated LLM review getting-started guide from the
  quickstart/setup docs so the package-native workflow is easier to
  discover.

## metasalmon 0.1.1

- Added a first-class `chapi` LLM provider preset for DFO’s internal
  Open WebUI endpoint. It defaults to `ollama2.mistral:7b`, uses
  `https://chapi-dev.intra.azure.cloud.dfo-mpo.gc.ca/api`, reads
  provider-specific overrides from `CHAPI_API_KEY`, `CHAPI_MODEL`, and
  `CHAPI_BASE_URL`, and now gives slower `gpt-oss` responses a longer
  effective timeout plus one retry.
- Updated the quickstart/home-page docs so internal DFO users can opt
  into `chapi` directly from `create_sdp(..., llm_assess = TRUE)`, while
  external users get parallel OpenRouter-free and OpenAI-credit setup
  paths.
- Promoted
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and the Salmon Data Package workflow into a coherent release shape:
  single-table and multi-table package creation, semantic review
  artifacts, and post-review EDH rebuild are now aligned and documented
  as the primary path.
- Hardened final-review behavior:
  `validate_salmon_datapackage(..., require_iris = TRUE)` now fails on
  unresolved metadata placeholders, blank table observation-unit IRIs,
  and lingering review sentinels so strict validation actually means
  review is finished.
- Hardened table-level semantic review writes and EDH rebuilds:
  LLM-selected table suggestions now write back into
  `metadata/tables.csv`, and
  [`write_edh_xml_from_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_edh_xml_from_sdp.md)
  now refuses to rebuild from obviously unreviewed packages.
- Improved package-native LLM review ergonomics: one-shot shortlist
  preservation now respects `llm_top_n`, shared `llm_context_files` are
  reused across targets, and non-interactive profile-scoped term
  requests now fail clearly instead of silently emitting junk defaults.
- Fixed multi-table semantic seeding so later tables use their own
  context instead of borrowing semantic context from table 1.
- Cleaned the release docs surface: refreshed the package description,
  fixed broken source-view links and vignette anchors, removed stale
  GPT-era remnants and orphaned assets, hid leaked internal helper pages
  from the public site, and rebuilt pkgdown from the integrated source.
- Bundled a matching Fraser Coho 2023–2024 starter dictionary plus
  provenance link so the installed package has a realistic context-file
  demo for the package-native LLM workflow.

## metasalmon 0.0.27

- Fixed a deterministic semantic-query bug for spawner-style measurement
  columns: the property-slot query no longer hard-codes `count` for
  columns like `natural_adult_spawners`, and now prefers
  `spawner abundance` so the shortlist is more semantically sensible
  before LLM review.
- Added one bounded LLM exploration round for weak semantic shortlists:
  when the first LLM pass comes back as review/propose-new-term or
  low-confidence, `suggest_semantics(..., llm_assess = TRUE)` may
  request 1–2 alternate plain-text search queries, rerun deterministic
  retrieval, merge/de-dupe candidates, and reassess once without letting
  the model mint raw IRIs.

## metasalmon 0.0.26

- Further tuned the OpenRouter free path for practicality:
  `openrouter/free` now uses smaller pair-sized batches and a smaller
  effective candidate shortlist per target so free-router prompts stay
  lighter on larger quickstart-style runs.

## metasalmon 0.0.25

- Made the OpenRouter free path more practical for full semantic review
  runs: live `openrouter/free` requests are now serially batched in
  pairs and use a smaller effective shortlist per target when using the
  built-in HTTP client, which trims request overhead without adding
  flaky parallel fan-out.
- Added batch fallback safety: if a batched OpenRouter response is
  malformed or incomplete, `metasalmon` now falls back to per-target
  assessment instead of poisoning the whole run.
- Retained the 0.0.24 hardening: longer effective timeout, one retry for
  transient failures, lighter context payloads, and downgrade-to-review
  handling for out-of-range candidate indexes.

## metasalmon 0.0.24

- Hardened package-native LLM review for flaky free-router behavior:
  OpenRouter free models now get a longer effective timeout, one
  automatic retry for transient HTTP/network failures, and fewer context
  chunks per request so prompts stay lighter.
- Hardened invalid LLM candidate-index handling: out-of-range
  `selected_candidate_index` values no longer poison the whole target;
  they are downgraded to `review` with no auto-selection instead of
  surfacing as a hard LLM error.

## metasalmon 0.0.23

- Added package-native LLM semantic review on top of deterministic
  retrieval: `suggest_semantics(..., llm_assess = TRUE)` can now assess
  shortlisted candidates with OpenAI-compatible providers, attach
  `llm_*` review columns to `semantic_suggestions`, and expose
  target-level results via `attr(dict, "semantic_llm_assessments")`.
- Added local context-file support for LLM semantic review, including
  README/markdown/text-style files and optional PDF extraction via
  `pdftools`, with bounded chunking so reports are trimmed before
  prompting.
- Added OpenRouter support for package-native LLM review, including
  pass-through model ids (so OpenRouter models ending in `:free` work
  without special branching).
- Extended
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md),
  [`infer_salmon_datapackage_artifacts()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_salmon_datapackage_artifacts.md),
  and
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  to thread the optional LLM semantic review arguments through the
  start-here workflow.
- Extended
  [`apply_semantic_suggestions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_semantic_suggestions.md)
  with `strategy = "llm"` and `min_llm_confidence` for explicit
  application of LLM-reviewed matches.
- Updated README, GPT-collaboration vignette, entrypoint docs, tests,
  and generated documentation for the 0.0.23 feature release.

## metasalmon 0.0.22

- Simplified EDH XML support down to the single DFO Enterprise Data Hub
  HNAP export we actually use:
  [`edh_build_hnap_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_hnap_xml.md)
  is now the canonical helper, while
  [`edh_build_iso19139_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_iso19139_xml.md)
  remains only as a deprecated compatibility alias.
- Simplified
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  EDH export behavior: `include_edh_xml = TRUE` now always writes
  `metadata/metadata-edh-hnap.xml`; legacy `edh_profile` / `EDH_Profile`
  / `EDH_profile` inputs are still accepted as deprecated compatibility
  shims, while `edh_xml_path` is deprecated and ignored.
- Rebuilt reference docs, tests, package artifacts, and pkgdown site for
  the 0.0.22 patch release.

## metasalmon 0.0.20

- Hardened GitHub helper security: GitHub readers now reject non-GitHub
  remote URLs and avoid attaching GitHub auth headers to non-GitHub
  hosts; improved public/private auth behavior and related tests.
- Hardened package writing + export reliability:
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  now fails fast with an explicit `overwrite = TRUE` message when the
  target directory already exists, fixed DwC validator execution path,
  and improved ontology fetch robustness with explicit timeout handling
  and cache fallback behavior.
- Surfaced clearer warning messages when online vocabulary API lookups
  time out, so empty
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  results are less opaque during semantic seeding.
- Fixed
  [`submit_term_request_issues()`](https://salmon-data-mobilization.github.io/metasalmon/reference/submit_term_request_issues.md)
  batch routing so per-row `ontology_repo` values are honored instead of
  posting all rows to the first repo.
- Clarified
  [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  API by explicitly deprecating ignored legacy arguments
  (`entity_defaults`, `vocab_priority`) with coverage for warning
  behavior.
- Improved release/test hygiene: dependency bootstrap script hardening,
  tighter warning assertions in brittle tests, and refreshed package
  description wording.

## metasalmon 0.0.19

- Hardened table observation-unit auto-apply in
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md):
  table-level observation-unit suggestions are now ignored when driven
  by placeholder review text and only auto-applied when lexical
  compatibility checks pass against non-placeholder table metadata.
- Improved non-measurement `term_iri` auto-apply quality without
  disabling the feature: incompatible candidates are now filtered using
  role-hint mismatch checks, match-type/score guards, and token-level
  lexical compatibility with the target column context.
- Strengthened `infer_column_role()` heuristics for NuSEDS-like fields:
  year-like columns are now classified as temporal more reliably, and
  `NATURAL_ADULT_SPAWNERS`-style quantity columns are inferred as
  measurement.
- Tightened default code-level seeding gates to reduce free-text noise
  while preserving useful low-cardinality categorical/attribute
  suggestions: text-like field names and non-code-like all-unique short
  character values are excluded from the default factor-scope code
  seeding path.
- Added regression coverage for the above hardening paths, including
  placeholder-driven table seeding prevention, bad non-measurement
  suggestion filtering, improved role inference for fuller examples, and
  free-text seeding guardrails.
- Rebuilt reference docs, tests, package artifacts, and pkgdown site for
  the 0.0.19 patch release.

## metasalmon 0.0.18

- Reworked review placeholders so missing descriptions/metadata are
  labeled explicitly (`MISSING DESCRIPTION:` / `MISSING METADATA:`)
  instead of the more ambiguous generic review wording.
- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  and related inference paths now seed table-level observation-unit
  review content and auto-apply the top table semantic suggestion into
  `tables.csv`, including `observation_unit_iri` and a backfilled
  `observation_unit` label when needed.
- Broadened default semantic suggestion coverage beyond measurement
  columns in a conservative way: categorical and controlled
  low-cardinality attribute columns can now receive lighter `term_iri`
  suggestions, while identifier and temporal columns remain excluded
  from default non-measurement suggestion seeding.
- Broadened default code-level semantic seeding so ordinary
  low-cardinality character columns from typical CSV imports are
  considered, rather than relying on R factor inputs.
- Made inferred `required` flags less misleading by marking obvious
  identifier columns as required and leaving other columns unknown
  (`NA`) until reviewed, instead of defaulting everything to `FALSE`.
- Improved auto-filled `term_type` values when `term_iri` suggestions
  are applied and kept the `target_description` vs `column_description`
  distinction explicit in suggestion outputs.
- Added a second bundled official NuSEDS example dataset:
  `nuseds-fraser-coho-2023-2024.csv` (173 rows across 2023–2024), while
  keeping the existing 30-row demo sample intact.
- Added reproducible provenance for bundled NuSEDS examples via
  `data-raw/nuseds_fraser_coho_examples.R` and documented the upstream
  Open Government Canada record/resource and licensing.
- Updated README, vignettes, reference docs, and tests to reflect the
  broader semantic seeding behavior, required-flag review stance,
  observation-unit handling, and the tiny-vs-fuller example-data
  workflow.

## metasalmon 0.0.17

- Improved measurement semantic query shaping for count-like fields:
  - split variable/property query behavior so `NATURAL_SPAWNERS_TOTAL`
    no longer defaults both roles to the same abundance concept,
  - added a count-like unit fallback query (`count`) for measurement
    columns that clearly represent totals/counts/abundance.
- Added/updated regression tests for role-aware query behavior,
  count-like unit fallback, and unit-label backfill when applying unit
  suggestions.

## metasalmon 0.0.16

- Rewrote `README-review.txt` intro and checklist to be shorter, more
  first-time friendly, and more action-oriented.
- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  now prints an explicit up-front note that semantic seeding may take a
  few minutes.
- Improved column-level semantic query construction for measurement
  fields so placeholder text is not used as the query source.
- Added role-aware query shaping that improves built-in sample
  suggestions for `NATURAL_SPAWNERS_TOTAL` (e.g., variable/property
  `SpawnerAbundance`, entity `Population`, constraint `NaturalOrigin`)
  and avoids the previous exploitation/mortality-rate mismatches.
- Unit suggestions are now skipped when no unit context exists, and
  applying a unit suggestion now backfills `unit_label` when missing.

## metasalmon 0.0.15

- [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  now tells users up front when online semantic seeding may take a few
  minutes and points to `seed_semantics = FALSE` for the fastest first
  pass.
- Simplified `README-review.txt` into a shorter 7-step checklist so the
  review flow is easier to follow.

## metasalmon 0.0.14

- Simplified the package-creation surface so
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  is the clear one-shot entrypoint,
  [`write_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/write_salmon_datapackage.md)
  is the advanced/manual writer, and the older create-from-data helper
  was removed.
- Reworked
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  output into a cleaner review layout with `metadata/` and `data/`
  subdirectories, package-root `README-review.txt`, package-root
  `semantic_suggestions.csv` (when present), and root
  `datapackage.json`.
- Rewrote `README-review.txt` as a step-by-step checklist that explains
  the canonical Salmon Data Package, how to share the full package
  folder (or zip), and how to return to R for validation.
- Tightened default semantic seeding so code-level semantic suggestions
  run only for factor/categorical source columns by default, while
  keeping column-level and table-level seeding available.
- Added optional update notifications inside
  [`create_sdp()`](https://salmon-data-mobilization.github.io/metasalmon/reference/create_sdp.md)
  via `check_updates`, using the explicit
  [`check_for_updates()`](https://salmon-data-mobilization.github.io/metasalmon/reference/check_for_updates.md)
  helper rather than package-attach network checks.
- Refreshed README, vignettes, reference pages, generated documentation,
  tests, and pkgdown outputs to match the new workflow and layout.

## metasalmon 0.0.13

- Added vendored SDP Frictionless metadata schemas, profile, and custom
  rules; the schema loader tries the remote `smn-data-pkg` schema bundle
  first, then warns and falls back to the vendored copy.
- Changed package creation to write the canonical `metadata/` + `data/`
  layout while generating root `datapackage.json` with the SDP
  Frictionless profile by default.
- Added `write_datapackage = TRUE` to package creation helpers so
  callers can opt out during draft authoring.
- Updated package reading to prefer nested `metadata/` files, then
  legacy root-level metadata, then `datapackage.json` fallback.
- Made
  [`edh_build_iso19139_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_iso19139_xml.md)
  default to the richer North American Profile / HNAP-aware EDH export
  while keeping `profile = "iso19139"` available as an explicit
  fallback.
- Expanded EDH export support for bilingual locale scaffolding,
  deterministic identifiers, legal constraints, maintenance/status,
  reference systems, bounding boxes, and distribution metadata, with
  regression coverage against the confirmed EDH sample shape.
- Added
  [`apply_semantic_suggestions()`](https://salmon-data-mobilization.github.io/metasalmon/reference/apply_semantic_suggestions.md)
  for explicit opt-in merges of
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  results into dictionaries.
- Updated
  [`read_salmon_datapackage()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_salmon_datapackage.md)
  to prefer canonical nested metadata, preserve legacy root-level
  reading, and read profile-aware `datapackage.json` descriptors when
  CSV metadata is absent.
- Refreshed README, vignettes, pkgdown reference metadata, and GPT
  collaboration guidance to match the EDH default/export semantics and
  explicit dictionary-application workflow.
- Rebuilt package documentation, tests, source tarball, and pkgdown site
  for the 0.0.13 release.

## metasalmon 0.0.12

- Added a GCDFO-backed
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  search backend that queries the DFO Salmon Ontology first via content
  negotiation against `https://w3id.org/gcdfo/salmon`.
- For salmon-domain roles,
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  now prioritizes GCDFO results and only falls back to OLS/NVS when
  GCDFO returns no good label hit.
- Updated
  [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md),
  `infer_dictionary(seed_semantics = TRUE)`, man pages, and vignettes to
  reflect the new GCDFO-first search behavior.
- Rebuilt package documentation, tests, source tarball, and pkgdown site
  for the 0.0.12 release.

## metasalmon 0.0.11

- Added optional semantic seeding to
  [`infer_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/infer_dictionary.md)
  via `seed_semantics = TRUE`, with optional source/max-per-role
  controls (`semantic_sources`, `semantic_max_per_role`).
  - This returns dictionary suggestions via
    `attr(dict, "semantic_suggestions")` without changing existing
    defaults.
- Added guidance at the package README quick example that keeps the
  home-page flow short and links to 5-minute Quickstart + dedicated
  deep-dive articles.
- Marked related vignettes as workflow-specific to avoid duplicating the
  Quickstart path; `data-dictionary-publication` and
  `reusing-standards-salmon-data-terms` now orient users to
  post-Quickstart use.

## metasalmon 0.0.10

- Changed
  [`validate_dictionary()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_dictionary.md)
  and
  [`validate_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/validate_semantics.md)
  non-strict semantics:
  - missing `term_iri`, `property_iri`, `entity_iri`, and `unit_iri` on
    `column_role == "measurement"` no longer block package creation by
    default;
  - missing fields now trigger a strong warning that calls out next
    steps and points to
    [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
    plus the standards guide.
- Preserved strict validation when `require_iris = TRUE` so
  CI/high-assurance flows can still enforce full semantic coverage.
- Updated `README`, man pages, and tests to document and verify the new
  behavior.
- Added `metasalmon` package release metadata for version 0.0.10.

## metasalmon 0.0.9

- Added
  [`edh_build_iso19139_xml()`](https://salmon-data-mobilization.github.io/metasalmon/reference/edh_build_iso19139_xml.md)
  to generate starter ISO 19139 metadata XML for DFO Enterprise Data Hub
  / GeoNetwork upload workflows.
- Added tests and reference documentation for the EDH XML export helper.
- Updated dataset metadata examples/templates to better support EDH
  workflows:
  - Expanded `inst/extdata/dataset.csv` with `contact_org`,
    `contact_position`, `update_frequency`, `topic_categories`,
    `keywords`, and `security_classification`.
  - Updated `inst/extdata/custom-gpt-prompt.md` to distinguish
    controlled `topic_categories` from free-text `keywords` and to note
    XML export support.
  - Refreshed README and vignette examples to include EDH-ready optional
    metadata and XML export guidance.

## metasalmon 0.0.8

- Added and documented NuSEDS method crosswalk helpers:
  - [`nuseds_enumeration_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_enumeration_method_crosswalk.md)
  - [`nuseds_estimate_method_crosswalk()`](https://salmon-data-mobilization.github.io/metasalmon/reference/nuseds_estimate_method_crosswalk.md)
- Added reference documentation pages for both crosswalk helpers.
- Refreshed README feature list to include the new NuSEDS crosswalk
  utilities.

## metasalmon 0.0.6

- Added
  [`read_github_csv_dir()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_github_csv_dir.md)
  to read all CSV files from a GitHub directory into a named list,
  similar to using [`dir()`](https://rdrr.io/r/base/list.files.html)
  with [`lapply()`](https://rdrr.io/r/base/lapply.html) for local files.
- Supports pattern matching, version pinning, and passes options to
  [`read_csv()`](https://readr.tidyverse.org/reference/read_delim.html)
  for all files.
- Added comprehensive test coverage for the new function.

## metasalmon 0.0.5

- Renamed the GitHub CSV helpers to generic names:
  [`github_raw_url()`](https://salmon-data-mobilization.github.io/metasalmon/reference/github_raw_url.md)
  and
  [`read_github_csv()`](https://salmon-data-mobilization.github.io/metasalmon/reference/read_github_csv.md).
  `repo` is now required unless you provide a full URL.

## metasalmon 0.0.4

- Added
  [`ms_setup_github()`](https://salmon-data-mobilization.github.io/metasalmon/reference/ms_setup_github.md)
  to guide one-time PAT setup (git check, browser token creation, git
  credential storage) and verify access to the private Qualark data
  repository.
- Added `qualark_raw_url()` and `read_qualark_csv()` to build stable raw
  GitHub URLs and read Qualark CSVs using the stored PAT (with SSO-aware
  error messages and retry logic).
- New tests cover URL construction, blob/raw URL normalization, and an
  opt-in Qualark fetch when a token is configured.

## metasalmon 0.0.3

- Added
  [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  function for searching candidate terms across external vocabularies
  (OLS, NVS, BioPortal).
- [`find_terms()`](https://salmon-data-mobilization.github.io/metasalmon/reference/find_terms.md)
  now ranks results deterministically using I-ADOPT role hints from
  `inst/extdata/iadopt-terminologies.csv` (preferred vocabularies
  boosted; ties stable).
- [`suggest_semantics()`](https://salmon-data-mobilization.github.io/metasalmon/reference/suggest_semantics.md)
  now returns best-effort suggestions (stored in
  `attr(,'semantic_suggestions')`) instead of a placeholder message.
- Added I-ADOPT component fields (`property_iri`, `entity_iri`,
  `constraint_iri`, `method_iri`) to dictionary schema and package
  creation/reading.
- Enhanced validation: measurement columns now require I-ADOPT
  components (`term_iri`, `property_iri`, `entity_iri`, `unit_iri`).
- Updated table metadata: renamed `entity_type`/`entity_iri` to
  `observation_unit`/`observation_unit_iri` for clarity.
- Added `httr` package dependency for vocabulary search functionality.
- Dictionary validation now normalizes optional semantic columns and
  returns the normalized dictionary.
- Vignettes now show end-to-end semantic enrichment (I-ADOPT-aware
  suggestions) and how to align with `smn-gpt`.

## metasalmon 0.0.2

- Unified semantic fields to `term_iri` + `term_type` and reserved
  `concept_scheme_iri` for code lists only.
- Updated GPT collaboration guidance, schemas, and pkgdown outputs to
  match the new fields.
- Refreshed vignettes, tests, and reference docs; bumped package
  version.

## metasalmon 0.0.1

- Initial development snapshot.
