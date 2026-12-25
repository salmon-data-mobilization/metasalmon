# The reader of the smn Turtle modules returns each quoted text whole.
#
# Until this change it split a term at every semicolon, also at one inside a
# text, so `smn:hasLifeHistory` lost the end of its comment. Mirrors
# metasalmonpy's `tests/test_turtle_quoted_text.py`, and both read the same
# fixture file, `fixtures/turtle/quoted-text.ttl`.

quoted_text_index <- function() {
  .parse_smn_ttl_modules(c(
    "https://w3id.org/smn/modules/02-observation-measurement" =
      test_path("fixtures", "turtle", "quoted-text.ttl")
  ))
}

# Set the character locale of one test. In the C locale R takes no byte above
# ASCII for a letter or for white space, and the reader must give the same
# texts there. The UTF-8 half needs a session that has such a locale, as in
# `test-sssom.R`.
local_quoted_text_locale <- function(ctype, frame = parent.frame()) {
  if (identical(ctype, "C")) {
    withr::local_locale(c(LC_CTYPE = "C"), .local_envir = frame)
  } else {
    skip_if_not(l10n_info()[["UTF-8"]], "needs a UTF-8 session")
  }
}

# Each test below runs two times: in a UTF-8 character locale and in the C one.
for (ctype in c("UTF-8", "C")) {
  in_locale <- paste0(" (", ctype, " locale)")

  test_that(paste0("a text on one line is not cut at its punctuation", in_locale), {
    local_quoted_text_locale(ctype)
    index <- quoted_text_index()
    row <- index[index$iri == "https://w3id.org/smn/OneLine", ]
    expect_identical(row$label, "One; line")
    expect_identical(
      row$definition,
      "A length; a part of it, too. See #4 ; rdfs:label \"no label\"."
    )
    expect_identical(row$parent_iris, "https://w3id.org/smn/Parent")
    expect_identical(row$resource_kind, "Class")
  })

  test_that(paste0("a text in three quotes is not cut at a quote or a blank line", in_locale), {
    local_quoted_text_locale(ctype)
    index <- quoted_text_index()
    row <- index[index$iri == "https://w3id.org/smn/ThreeQuotes", ]
    expect_identical(
      row$definition,
      paste(
        "The first part; the \"second\" part. # Not a comment; caf\u00e9.",
        "smn:NotATerm a owl:Class ."
      )
    )
    expect_identical(row$parent_iris, "https://w3id.org/smn/Parent")
  })

  test_that(paste0("a text in single quotes is a text", in_locale), {
    local_quoted_text_locale(ctype)
    index <- quoted_text_index()
    row <- index[index$iri == "https://w3id.org/smn/SingleQuotes", ]
    expect_identical(row$label, "Single; quotes")
    expect_identical(
      row$definition,
      "See item #4; the 'second' part, and \"this\". | See item #5; it's here."
    )
    expect_identical(row$parent_iris, "https://w3id.org/smn/Parent")
  })

  test_that(paste0("an escape that names no character stays as it is written", in_locale), {
    local_quoted_text_locale(ctype)
    index <- quoted_text_index()
    row <- index[index$iri == "https://w3id.org/smn/NoCharacter", ]
    expect_identical(
      row$definition,
      r"(Half \uD83D, high \U00110000, last \uFFFF, none \u0000, <)"
    )
    expect_identical(row$parent_iris, "https://w3id.org/smn/Parent#a")
  })

  test_that(paste0("words inside a text are not read as terms", in_locale), {
    local_quoted_text_locale(ctype)
    expect_identical(
      quoted_text_index()$iri,
      paste0(
        "https://w3id.org/smn/",
        c("OneLine", "ThreeQuotes", "SingleQuotes", "NoCharacter", "Old")
      )
    )
  })

  test_that(paste0("a quoted boolean still retires a term", in_locale), {
    local_quoted_text_locale(ctype)
    index <- quoted_text_index()
    row <- index[index$iri == "https://w3id.org/smn/Old", ]
    expect_match(row$definition, "^RETIRED TERM:")
    expect_identical(row$label, "Old")
  })
}
