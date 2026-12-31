test_that("nuseds_enumeration_method_crosswalk has required structure and key rows", {
  cross <- nuseds_enumeration_method_crosswalk()

  expect_true(is.data.frame(cross))
  expect_true(all(c(
    "nuseds_value",
    "method_family",
    "ontology_term",
    "notes"
  ) %in% names(cross)))

  expect_gt(nrow(cross), 0)
  expect_true(any(cross$nuseds_value == "Bank Walk"))
  expect_true(any(cross$method_family == "unknown"))
  expect_true(any(cross$method_family == "FS"))
})

test_that("nuseds_estimate_method_crosswalk has required structure and key rows", {
  cross <- nuseds_estimate_method_crosswalk()

  expect_true(is.data.frame(cross))
  expect_true(all(c(
    "nuseds_value",
    "method_family",
    "guidance_interpretation",
    "ontology_term",
    "notes"
  ) %in% names(cross)))

  expect_gt(nrow(cross), 0)
  expect_true(any(cross$nuseds_value == "Sonar-ARIS"))
  expect_true(any(cross$method_family == "depends"))
  expect_true(any(cross$method_family == "M"))
})

test_that("nuseds_estimate_classification_crosswalk maps the Hyatt types and records the non-mappings", {
  # Backlog #101: ESTIMATE_CLASSIFICATION appeared nowhere in R/ although the
  # released gcdfo 0.0.9 ships Type1-Type6 as skos:Concepts under
  # gcdfo:EstimateType, labelled to match the NuSEDS strings. A wiring gap,
  # not an ontology gap.
  cross <- nuseds_estimate_classification_crosswalk()

  expect_true(is.data.frame(cross))
  expect_identical(
    names(cross),
    c("nuseds_value", "estimate_type", "ontology_term", "notes")
  )

  lookup <- stats::setNames(cross$ontology_term, cross$nuseds_value)
  expect_identical(unname(lookup[["TRUE ABUNDANCE (TYPE-1)"]]), "gcdfo:Type1")
  expect_identical(unname(lookup[["TRUE ABUNDANCE (TYPE-2)"]]), "gcdfo:Type2")
  expect_identical(unname(lookup[["RELATIVE ABUNDANCE (TYPE-3)"]]), "gcdfo:Type3")
  expect_identical(unname(lookup[["RELATIVE ABUNDANCE (TYPE-4)"]]), "gcdfo:Type4")
  expect_identical(unname(lookup[["RELATIVE ABUNDANCE (TYPE-5)"]]), "gcdfo:Type5")
  expect_identical(unname(lookup[["PRESENCE-ABSENCE (TYPE-6)"]]), "gcdfo:Type6")

  # NO SURVEY THIS YEAR is an absence-of-observation marker, not an estimate
  # type: mapping it to any Type concept would be wrong, and the crosswalk
  # records that disposition instead of forcing a term.
  expect_true(is.na(lookup[["NO SURVEY THIS YEAR"]]))
  expect_match(
    cross$notes[cross$nuseds_value == "NO SURVEY THIS YEAR"],
    "absence",
    ignore.case = TRUE
  )
  expect_true(is.na(lookup[["UNKNOWN"]]))

  # The multi-year relative classifications have no released concept of their
  # own; they link at scheme level, the same convention the estimate-method
  # crosswalk uses for Cumulative CPUE.
  expect_identical(
    unname(lookup[["RELATIVE: CONSTANT MULTI-YEAR METHODS"]]),
    "gcdfo:EstimateType"
  )
  expect_identical(
    unname(lookup[["RELATIVE: VARYING MULTI-YEAR METHODS"]]),
    "gcdfo:EstimateType"
  )
})

test_that("the crosswalks carry the four values the cleaned NuSEDS release adds", {
  # Hub item B-438: the PSF cleaned NuSEDS release (doi:10.5281/zenodo.19959144)
  # holds four values the crosswalks did not list. Brett ruled the targets on
  # 2026-10-23: one row maps, and three stay unmapped with a note. Each row is
  # pinned whole, because metasalmonpy must carry the same strings (B-439).
  classification <- nuseds_estimate_classification_crosswalk()
  estimate <- nuseds_estimate_method_crosswalk()
  enumeration <- nuseds_enumeration_method_crosswalk()

  # An absence-of-observation marker, as NO SURVEY THIS YEAR is.
  expect_identical(
    as.list(classification[classification$nuseds_value == "NO SURVEY", ]),
    list(
      nuseds_value = "NO SURVEY",
      estimate_type = NA_character_,
      ontology_term = NA_character_,
      notes = "Absence-of-observation marker, not an estimate type: no survey happened, so no Hyatt classification applies. Deliberately unmapped."
    )
  )

  # The concept Fixed Site Census already uses.
  expect_identical(
    as.list(estimate[estimate$nuseds_value == "Fence Count", ]),
    list(
      nuseds_value = "Fence Count",
      method_family = "FS",
      guidance_interpretation = "Enumeration device/mode (often stored as estimate method)",
      ontology_term = "gcdfo:FixedStationTally",
      notes = ""
    )
  )

  # A field method in the estimate-method column. gcdfo:AerialSurveyCount is an
  # enumeration method, so it is not a target here.
  expect_identical(
    as.list(estimate[estimate$nuseds_value == "Aerial Survey", ]),
    list(
      nuseds_value = "Aerial Survey",
      method_family = "unknown",
      guidance_interpretation = "Method unknown/administrative label",
      ontology_term = NA_character_,
      notes = "Field method recorded in the estimate-method column, not an estimate method: gcdfo:AerialSurveyCount is an enumeration method. Deliberately unmapped."
    )
  )

  # No documented gear or procedure stands behind the bare token.
  expect_identical(
    as.list(enumeration[enumeration$nuseds_value == "Net", ]),
    list(
      nuseds_value = "Net",
      method_family = "unknown",
      ontology_term = NA_character_,
      notes = "Names no documented gear or procedure. Treat as method-unknown unless a specific field/analysis method is documented elsewhere."
    )
  )
})
