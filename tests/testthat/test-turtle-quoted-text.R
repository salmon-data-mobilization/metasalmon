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

  test_that(paste0("an escape next to a letter outside ASCII leaves the letter whole", in_locale), {
    local_quoted_text_locale(ctype)
    # The reader looks for the escapes with bytes. A backslash before a letter
    # that needs no escape gives the letter, also if the letter has two bytes.
    texts <- .smn_unescape(c("a\\\u00e9b", "\u00e9\\t\\u00E0\\\\", "plain\\n", ""))
    expect_identical(texts, c("a\u00e9b", "\u00e9\t\u00e0\\", "plain\n", ""))
    expect_identical(Encoding(texts), c("UTF-8", "UTF-8", "unknown", "unknown"))
  })

  test_that(paste0("a letter outside ASCII does not make a long text slow", in_locale), {
    local_quoted_text_locale(ctype)
    # With character positions the time grew with the square of the size of a
    # text that holds one letter outside ASCII. The same text with `x` for that
    # letter was always fast, so it gives the time to compare with: about the
    # same now, and some hundred times less with the old search. The least of
    # three measurements is used, because the computer can be busy.
    seconds <- function(document) {
      min(replicate(3, system.time(.smn_set_texts_aside(document))[["elapsed"]]))
    }
    # One text of 200 kB with an escape in each 12 characters.
    one_long_text <- function(letter) {
      paste0("smn:A rdfs:comment \"", strrep(paste0("abcdefg", letter, "\\n "), 16000L), "\" .")
    }
    expect_lt(
      seconds(one_long_text("\u00e9")),
      10 * max(seconds(one_long_text("x")), 0.02)
    )
  })

  test_that(paste0("the datatype of a text is not a value of its predicate", in_locale), {
    local_quoted_text_locale(ctype)
    prefixes <- c(smn = "https://w3id.org/smn/", xsd = "http://www.w3.org/2001/XMLSchema#")
    # `"0"` and `"1"` are what `.smn_set_texts_aside()` writes for two texts.
    expect_identical(unname(.smn_term_values('"0"^^xsd:string', prefixes)), character())
    expect_identical(
      unname(.smn_term_values('"0"^^<http://www.w3.org/2001/XMLSchema#string>', prefixes)),
      character()
    )
    # White space on each side of `^^`, and a datatype address that holds a
    # comma and what looks like a short name.
    expect_identical(
      unname(.smn_term_values(
        '"0" ^^ xsd:string , smn:Other , "1"^^<https://example.org/a,smn:b> , <https://example.org/c>',
        prefixes
      )),
      c("https://w3id.org/smn/Other", "https://example.org/c")
    )
  })

  test_that(paste0("a backslash in a name stays, with the character after it", in_locale), {
    local_quoted_text_locale(ctype)
    # In a name `\#` is the character `#` and starts no comment.
    expect_identical(
      .smn_set_texts_aside("smn:A rdfs:seeAlso smn:Run\\#2 ; rdfs:label \"A label\" . # A comment."),
      list(text = "smn:A rdfs:seeAlso smn:Run\\#2 ; rdfs:label \"0\" . ", texts = "A label")
    )
    # And `\'` is an apostrophe and starts no text.
    expect_identical(
      .smn_set_texts_aside("smn:A rdfs:seeAlso smn:O\\'Neil ; rdfs:label 'A label' ."),
      list(text = "smn:A rdfs:seeAlso smn:O\\'Neil ; rdfs:label \"0\" .", texts = "A label")
    )
    # The character after the backslash is whole, also if it has two bytes.
    aside <- .smn_set_texts_aside("smn:A\\\u00e9 rdfs:label \"\u00e0\" .")
    expect_identical(aside, list(text = "smn:A\\\u00e9 rdfs:label \"0\" .", texts = "\u00e0"))
    expect_identical(Encoding(aside$text), "UTF-8")
  })

  test_that(paste0("a declaration inside a text is not a declaration", in_locale), {
    local_quoted_text_locale(ctype)
    # The reader keeps the first declaration of a prefix. So here the text with
    # the line that looks like one comes before the declaration of the module.
    module <- withr::local_tempfile(fileext = ".ttl", lines = c(
      "<https://example.org/note> <http://www.w3.org/2000/01/rdf-schema#comment> \"\"\"In another file, write",
      "@prefix smn: <https://example.org/smn/> .",
      "at the top.\"\"\" .",
      "@prefix smn: <https://w3id.org/smn/> .",
      "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .",
      "@prefix owl: <http://www.w3.org/2002/07/owl#> .",
      "",
      "smn:A a owl:Class ;",
      "  rdfs:label \"A label\" ."
    ))
    index <- .parse_smn_ttl_modules(c(
      "https://w3id.org/smn/modules/02-observation-measurement" = module
    ))
    expect_identical(index$iri, "https://w3id.org/smn/A")
    expect_identical(index$label, "A label")
  })
}
