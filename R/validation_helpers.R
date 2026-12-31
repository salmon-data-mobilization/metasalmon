#' Validate semantics with graceful gap reporting
#'
#' Ensures structural requirements, adds a `required` column if missing,
#' runs `validate_dictionary()`, and reports measurement rows missing
#' `term_iri`. Also flags non-canonical Salmon ontology IRIs so source
#' boundaries stay explicit (`smn` under `https://w3id.org/smn/`, `gcdfo`
#' under `https://w3id.org/gcdfo/salmon#`), and the `https` form of a QUDT IRI:
#' QUDT names its terms with `http`, such as `http://qudt.org/vocab/unit/INDIV`,
#' and the `https` address opens the same page but is a different IRI. A
#' non-canonical IRI is an issue in the result, never an error. In non-strict mode
#' (`require_iris = FALSE`), semantic gaps emit warnings but do not fail
#' the overall call.
#'
#' @param dict Dictionary tibble/data frame, a package directory, or a path to
#'   `column_dictionary.csv`.
#' @param require_iris Logical; if TRUE, require non-empty semantic fields
#'   (`term_iri`, `property_iri`, `entity_iri`, `unit_iri`) for measurement
#'   rows.
#' @param entity_defaults Deprecated and ignored, and will be removed in
#'   metasalmon 0.7.0. Previously reserved for future default entity mapping.
#' @param vocab_priority Deprecated and ignored, and will be removed in
#'   metasalmon 0.7.0. Previously reserved for future vocabulary ordering.
#'
#' @return A list with elements:
#'   - `dict`: normalized dictionary with `required` column.
#'   - `issues`: tibble of structural issues (empty if none).
#'   - `missing_terms`: tibble of measurement rows missing `term_iri`. Its
#'     `suggested_parent_iri` column is blank in each row, because the
#'     curator of the ontology decides the parent of a new term.
#' @examples
#' dictionary <- system.file(
#'   "extdata", "column_dictionary.csv", package = "metasalmon"
#' )
#' result <- validate_semantics(dictionary, require_iris = FALSE)
#' nrow(result$missing_terms)
#' @export
validate_semantics <- function(dict,
                               require_iris = FALSE,
                               entity_defaults = NULL,
                               vocab_priority = NULL) {
  dict <- .ms_dictionary_from_input(dict)

  release <- .ms_legacy_removal_release()
  if (!is.null(entity_defaults)) {
    cli::cli_warn("{.arg entity_defaults} is deprecated in {.fn validate_semantics} and is ignored. It will be removed in metasalmon {release}.")
  }
  if (!is.null(vocab_priority)) {
    cli::cli_warn("{.arg vocab_priority} is deprecated in {.fn validate_semantics} and is ignored. It will be removed in metasalmon {release}.")
  }

  if (!"required" %in% names(dict)) {
    dict$required <- rep(NA, nrow(dict))
  }

  issues <- tibble::tibble()
  missing_terms <- tibble::tibble()

  val_result <- tryCatch({
    validate_dictionary(dict, require_iris = require_iris)
    NULL
  }, error = function(e) e)

  if (inherits(val_result, "error")) {
    issues <- tibble::tibble(message = val_result$message)
  }

  semantic_iri_cols <- intersect(
    c("term_iri", "property_iri", "entity_iri", "unit_iri", "constraint_iri", "statistical_modifier_iri"),
    names(dict)
  )
  if (length(semantic_iri_cols) > 0) {
    iri_rows <- purrr::map_dfr(semantic_iri_cols, function(col) {
      vals <- dict[[col]]
      keep <- which(!is.na(vals) & nzchar(trimws(vals)))
      if (length(keep) == 0) {
        return(tibble::tibble())
      }
      tibble::tibble(row = keep, field = col, iri = vals[keep])
    })

    if (nrow(iri_rows) > 0) {
      iri_rows$issue <- dplyr::case_when(
        grepl("^salmon:[^\\s]+$", iri_rows$iri) ~ "legacy_smn_curie",
        grepl("^smn:[^\\s]+$", iri_rows$iri) ~ "noncanonical_smn_curie",
        grepl("^gcdfo:[^\\s]+$", iri_rows$iri) ~ "noncanonical_gcdfo_curie",
        grepl("^https?://w3id\\.org/salmon/", iri_rows$iri) ~ "legacy_smn_namespace",
        grepl("^http://w3id\\.org/smn/", iri_rows$iri) ~ "noncanonical_smn_http",
        grepl("^https?://w3id\\.org/smn#", iri_rows$iri) ~ "noncanonical_smn_form",
        grepl("^http://w3id\\.org/gcdfo/salmon#", iri_rows$iri) ~ "noncanonical_gcdfo_http",
        grepl("^https?://w3id\\.org/gcdfo/salmon/", iri_rows$iri) ~ "noncanonical_gcdfo_form",
        grepl("^https://(www\\.)?qudt\\.org/vocab/", iri_rows$iri, ignore.case = TRUE) ~
          "noncanonical_qudt_https",
        TRUE ~ ""
      )
      iri_rows <- dplyr::filter(iri_rows, .data$issue != "")

      if (nrow(iri_rows) > 0) {
        iri_issues <- dplyr::mutate(
          iri_rows,
          message = dplyr::case_when(
            .data$issue == "legacy_smn_curie" ~
              sprintf("Row %s field %s uses legacy SMN CURIE form (%s); use https://w3id.org/smn/<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_smn_curie" ~
              sprintf("Row %s field %s uses non-canonical SMN CURIE form (%s); use https://w3id.org/smn/<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_gcdfo_curie" ~
              sprintf("Row %s field %s uses non-canonical GCDFO CURIE form (%s); use https://w3id.org/gcdfo/salmon#<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "legacy_smn_namespace" ~
              sprintf("Row %s field %s uses legacy SMN namespace (%s); use https://w3id.org/smn/<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_smn_http" ~
              sprintf("Row %s field %s uses non-canonical SMN HTTP IRI (%s); use https://w3id.org/smn/<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_smn_form" ~
              sprintf("Row %s field %s uses non-canonical SMN IRI form (%s); use https://w3id.org/smn/<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_gcdfo_http" ~
              sprintf("Row %s field %s uses non-canonical GCDFO HTTP IRI (%s); use https://w3id.org/gcdfo/salmon#<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_gcdfo_form" ~
              sprintf("Row %s field %s uses non-canonical GCDFO IRI form (%s); use https://w3id.org/gcdfo/salmon#<Term>.", .data$row, .data$field, .data$iri),
            .data$issue == "noncanonical_qudt_https" ~
              sprintf(
                "Row %s field %s uses the https form of a QUDT IRI (%s); QUDT names the term %s.",
                .data$row, .data$field, .data$iri,
                sub(
                  "^https://(www\\.)?qudt\\.org/", "http://qudt.org/", .data$iri,
                  ignore.case = TRUE
                )
              ),
            TRUE ~ .data$issue
          )
        ) %>%
          dplyr::select("message")
        issues <- dplyr::bind_rows(issues, iri_issues)
      }
    }
  }

  # A dictionary frame keeps the column types of the caller, and they are not
  # always text. readr::read_csv() and utils::read.csv() give a column that is
  # blank in every row as logical and a column of digits as a number.
  # dplyr::coalesce() refuses to combine a number with "". It refuses a logical
  # column too when no measurement row is left to report, because it then gets
  # logical(0) (hub item B-553).
  # utils::read.csv() also gives a blank cell of a text column as "", where the
  # path reader gives NA, which paste0() writes as the text "NA". So each field
  # that goes into the text below is rendered as text first, with a blank as
  # "", so a blank cell gives the same text for a frame and for the path of
  # the same file. The rows can still differ where the reader changed a cell
  # before this function saw it: a description of 2.50 arrives as the number
  # 2.5.
  as_text <- function(x) dplyr::coalesce(as.character(x), "")

  # `suggested_parent_iri` is blank in each row (hub item B-559). A parent is a
  # decision about meaning, and the owner of the ontology makes it. This
  # function knows only that a measurement column has no term, which says
  # nothing about where a new term belongs. The column stays, as text, because
  # deduplicate_proposed_terms() and a proposed-terms CSV read it.
  missing_terms <- dict %>%
    dplyr::filter(.data$column_role == "measurement",
                  is.na(.data$term_iri) | .data$term_iri == "") %>%
    dplyr::mutate(term_label = tools::toTitleCase(gsub("_", " ", as_text(.data$column_name))),
                  term_definition = as_text(.data$column_description),
                  term_type = "skos_concept",
                  suggested_parent_iri = "",
                  notes = paste0("Derived from ", as_text(.data$column_name),
                                 " in ", as_text(.data$table_id),
                                 " (constraints: ", as_text(.data$constraint_iri), ")")) %>%
    dplyr::select(term_label, term_definition, term_type, suggested_parent_iri, notes)

  list(
    dict = dict,
    issues = issues,
    missing_terms = missing_terms
  )
}
