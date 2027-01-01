# Hub item B-623: a column target records how its query was made.
#
# `target_query_basis` names the reader or the rule that gave the query of a
# target, with the values that metasalmonpy records for the same target. The
# first test shows each value once, with literal values. The second test
# compares every target of the shared cases with the answer of metasalmonpy.

# The targets of the columns of one dictionary, as a plain data frame with the
# four things that these tests read.
query_basis_targets <- function(dict, codes = tibble::tibble(), default_df = NULL) {
  targets <- .ms_semantic_discover_targets(
    dict = dict,
    codes = codes,
    table_meta = tibble::tibble(),
    dataset_meta = tibble::tibble(),
    default_df = default_df
  )
  targets <- targets[targets$target_scope == "column", , drop = FALSE]
  data.frame(
    column = targets$column_name,
    field = targets$target_sdp_field,
    query = targets$search_query,
    basis = targets$target_query_basis,
    context = targets$target_query_context
  )
}

test_that("each basis of a column target, once (B-623)", {
  # A measurement column with no description, a number.
  plain <- function(column_name, column_label = column_name, ...) {
    test_dictionary(
      column_name = column_name,
      column_label = column_label,
      column_description = NA_character_,
      value_type = "number",
      ...
    )
  }
  dict <- dplyr::bind_rows(
    # The default column of the helper: `spawner_count`, an integer, with the
    # description "Natural-origin spawner abundance estimate".
    test_dictionary(),
    plain("stock"),
    plain("mean_fork_length", column_label = "Mean fork length (cm)"),
    plain("body_mass_kg"),
    plain("depth", column_label = "Depth", unit_label = "metre"),
    plain("flowValue", column_label = "Flow"),
    test_dictionary(
      column_name = "run_type",
      column_label = "Run type",
      column_description = NA_character_,
      column_role = "categorical",
      value_type = "string"
    )
  )
  # `run_type` has a code list, so it is a controlled column with a target.
  codes <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "run_type",
    code_value = "S",
    code_label = "Summer",
    code_description = NA_character_,
    term_iri = NA_character_
  )
  # The data has the unit column that is paired with `flowValue`.
  df <- tibble::tibble(flowValue = c(1.5, 2.5), flowUnit = c("cms", "cms"))

  targets <- query_basis_targets(dict, codes, default_df = df)
  basis_of <- function(column, field) {
    row <- targets[targets$column == column & targets$field == field, , drop = FALSE]
    expect_identical(nrow(row), 1L, info = paste(column, field))
    c(query = row$query, basis = row$basis)
  }
  expect_basis <- function(column, field, query, basis) {
    expect_identical(
      basis_of(column, field),
      c(query = query, basis = basis),
      info = paste(column, field)
    )
  }

  # The term of a measurement column with a description is searched for the
  # definition and for the name (B-601), as before.
  expect_basis(
    "spawner_count", "term_iri",
    "spawner abundance", "definition_and_name"
  )
  # The role gave the query: a count query for the property, the words of the
  # origin for the constraint, and for the entity the stock that another
  # column of the table names.
  expect_basis("spawner_count", "property_iri", "spawner abundance", "role_shaping")
  expect_basis("spawner_count", "constraint_iri", "natural origin", "role_shaping")
  expect_basis("spawner_count", "entity_iri", "stock", "role_shaping")
  # The same query "stock" is the header as it is for the column `stock`. No
  # reader of the finished query can tell the two apart.
  expect_basis("stock", "entity_iri", "stock", "column_context")
  # The unit is "count" because the column counts.
  expect_basis("spawner_count", "unit_iri", "count", "count_like_fallback")

  # A statistical modifier that the header names.
  expect_basis(
    "mean_fork_length", "statistical_modifier_iri",
    "mean", "aggregation_evidence"
  )
  # The header as it is, without the unit.
  expect_basis("mean_fork_length", "property_iri", "mean fork length", "column_context")

  # The four places of a unit: in parentheses in the header, the last token of
  # the header, the `unit_label` of the dictionary, and the paired unit column
  # of the data.
  expect_basis("mean_fork_length", "unit_iri", "centimeter", "unit_header")
  expect_basis("body_mass_kg", "unit_iri", "kilogram", "unit_suffix")
  expect_basis("depth", "unit_iri", "metre", "unit_label")
  expect_basis("flowValue", "unit_iri", "cubic meter per second", "paired_unit")

  # A column that is no measurement has one basis, and its context is its
  # query.
  expect_basis("run_type", "term_iri", "run context", "controlled_non_measurement")
  expect_identical(targets$context[targets$column == "run_type"], "run context")

  # Each target has a basis, and the test saw each value.
  expect_false(anyNA(targets$basis))
  expect_setequal(
    targets$basis,
    c(
      "definition_and_name", "role_shaping", "aggregation_evidence",
      "unit_label", "unit_header", "unit_suffix", "paired_unit",
      "count_like_fallback", "column_context", "controlled_non_measurement"
    )
  )
  # A measurement column records no context. See the second test.
  expect_true(all(is.na(targets$context[targets$column != "run_type"])))
})

test_that("a unit after 'in' or as the whole header is read from the header, not as a suffix (B-623)", {
  dict <- dplyr::bind_rows(
    test_dictionary(
      column_name = "length_in_metres", column_label = "length_in_metres",
      column_description = NA_character_, value_type = "number"
    ),
    test_dictionary(
      column_name = "reading", column_label = "mm",
      column_description = NA_character_, value_type = "number"
    )
  )
  targets <- query_basis_targets(dict)
  units <- targets[targets$field == "unit_iri", c("column", "query", "basis")]
  rownames(units) <- NULL
  expect_identical(
    units,
    data.frame(
      column = c("length_in_metres", "reading"),
      query = c("meter", "millimeter"),
      basis = c("unit_header", "unit_header")
    )
  )
})

test_that("the column targets have the role, the query and the basis that metasalmonpy records (B-623)", {
  fixture <- function(file) test_path("fixtures", "query-basis", file)
  cases <- jsonlite::fromJSON(fixture("cases.json"), simplifyVector = FALSE)
  # Written by metasalmonpy at c6f6063, as the README of the fixture says.
  theirs <- utils::read.csv(
    fixture("metasalmonpy.csv"),
    colClasses = "character",
    na.strings = "",
    encoding = "UTF-8",
    check.names = FALSE,
    strip.white = FALSE
  )

  # Nothing is searched: the targets are made before the search.
  no_search <- function(query, role = NULL, sources = NULL, ...) tibble::tibble()
  # A JSON null is a missing value of a unit column.
  null_to_na <- function(values) {
    unlist(lapply(values, function(value) if (is.null(value)) NA else value))
  }
  # Write the fields that a case gives into the rows of the named columns.
  set_fields <- function(dict, columns) {
    for (column in names(columns)) {
      for (field in names(columns[[column]])) {
        dict[[field]][dict$column_name == column] <- columns[[column]][[field]]
      }
    }
    dict
  }

  ours <- list()
  for (case in names(cases)) {
    resources <- list()
    dictionaries <- list()
    for (table_id in names(cases[[case]])) {
      table <- cases[[case]][[table_id]]
      # The data of the table, as the script of the fixture makes it: five
      # numbers for a measurement column, five letters for another column and
      # the given values for a unit column.
      columns <- c(
        lapply(table$measurements, function(fields) c(1.5, 2.5, 3.5, 4.5, 5.5)),
        lapply(table$other, function(fields) c("a", "b", "a", "b", "a")),
        lapply(table$units, null_to_na)
      )
      resources[[table_id]] <- tibble::as_tibble(columns, .name_repair = "minimal")

      dict <- suppressWarnings(suppressMessages(infer_dictionary(
        resources[[table_id]],
        dataset_id = "d1",
        table_id = table_id,
        seed_semantics = FALSE
      )))
      dict$column_role <- "attribute"
      dict$column_role[dict$column_name %in% names(table$measurements)] <- "measurement"
      dict <- set_fields(dict, table$measurements)
      dict <- set_fields(dict, table$other)
      dictionaries[[table_id]] <- dict
    }

    suggested <- suppressWarnings(suppressMessages(suggest_semantics(
      resources,
      dplyr::bind_rows(dictionaries),
      search_fn = no_search
    )))
    targets <- attr(suggested, "semantic_targets")
    targets <- targets[targets$target_scope == "column", , drop = FALSE]
    ours[[case]] <- data.frame(
      case = rep(case, nrow(targets)),
      table_id = targets$table_id,
      column_name = targets$column_name,
      field = targets$target_sdp_field,
      search_role = targets$search_role,
      query = targets$search_query,
      basis = targets$target_query_basis,
      context = targets$target_query_context
    )
  }
  ours <- do.call(rbind, ours)
  rownames(ours) <- NULL

  # The fixture was read, and it has each basis: 384 targets, and one of them
  # of a column that is no measurement.
  expect_identical(nrow(theirs), 384L)
  expect_setequal(
    theirs$basis,
    c(
      "definition_and_name", "role_shaping", "aggregation_evidence",
      "unit_label", "unit_header", "unit_suffix", "paired_unit",
      "count_like_fallback", "column_context", "controlled_non_measurement"
    )
  )

  # The same targets: no target more, and none less. The order is not
  # compared, because metasalmonpy makes the targets of the measurement columns
  # first and metasalmon makes the targets in the order of the dictionary. Both
  # lists are put in the C order of their keys, which no locale changes.
  key <- function(rows) {
    enc2utf8(paste(rows$case, rows$table_id, rows$column_name, rows$field, sep = "\r"))
  }
  ours <- ours[order(key(ours), method = "radix"), , drop = FALSE]
  theirs <- theirs[order(key(theirs), method = "radix"), , drop = FALSE]
  expect_identical(anyDuplicated(key(theirs)), 0L)
  expect_identical(key(ours), key(theirs))
  info <- gsub("\r", " / ", key(theirs), fixed = TRUE)
  compare <- function(column, rows = rep(TRUE, nrow(theirs))) {
    different <- rows & !mapply(identical, enc2utf8(ours[[column]]), enc2utf8(theirs[[column]]))
    expect_identical(
      data.frame(
        target = info[different],
        metasalmon = ours[[column]][different],
        metasalmonpy = theirs[[column]][different]
      ),
      data.frame(target = character(), metasalmon = character(), metasalmonpy = character()),
      info = column
    )
  }

  compare("search_role")
  compare("basis")
  # The columns `depth` and `width` of the case `modifier_descriptions` are
  # left out of the comparison of the query. Their descriptions start with the
  # words "Missing" and "Review:", which metasalmonpy reads as a placeholder
  # and so searches the header, and which are prose that metasalmon searches.
  # That is a fault of metasalmonpy (hub item B-678). The basis is compared for
  # these targets too: it agrees, because both columns have a `term_iri`, and
  # only a target for `term_iri` can have another basis. The two columns
  # have eight targets, and the query differs for six of them: the statistical
  # modifier of each is "mean" in both packages.
  # Retires when: metasalmonpy reads these two descriptions as prose and
  # `metasalmonpy.csv` is written again; then delete this exception.
  known_query_fault <- theirs$case == "modifier_descriptions" &
    theirs$column_name %in% c("depth", "width")
  expect_identical(sum(known_query_fault), 8L)
  compare("query", rows = !known_query_fault)
  # The exception is still needed while six queries differ. When none does,
  # the fixture was written again and the exception must go.
  expect_identical(
    sum(ours$query[known_query_fault] != theirs$query[known_query_fault]),
    6L
  )

  # The context. For a column that is no measurement both packages record the
  # query.
  controlled <- theirs$basis == "controlled_non_measurement"
  expect_gt(sum(controlled), 0L)
  compare("context", rows = controlled)
  expect_identical(ours$context[controlled], ours$query[controlled])
  # For a measurement column metasalmonpy records the base query of the column
  # and metasalmon records nothing (hub item B-679): the bundle validators read
  # the context as evidence, and the base query has the words of a header that
  # the header as it is does not show them (`fish_age` becomes "fish age"). The
  # comment at `target_query_context` in `.ms_semantic_discover_targets()` has
  # the reason and what retires the difference.
  expect_true(all(is.na(ours$context[!controlled])))
  expect_false(anyNA(theirs$context[!controlled]))
})
