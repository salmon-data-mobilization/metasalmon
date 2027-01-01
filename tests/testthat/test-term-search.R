test_that("find_terms returns empty tibble when sources empty", {
  res <- find_terms("escapement", sources = character(0))
  expect_s3_class(res, "tbl_df")
  expect_equal(nrow(res), 0)
  expect_true(all(c("label", "iri", "source", "ontology", "role", "match_type", "definition", "alignment_only") %in% names(res)))
})

test_that("find_terms surfaces timeout errors for online lookup", {
  timed_out <- FALSE
  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      stop("Error in curl::curl_fetch_memory: Timeout was reached: Operation timed out")
    },
    withCallingHandlers(
      find_terms("water temperature", sources = "ols", expand_query = FALSE),
      warning = function(w) {
        # Accumulate: `find_terms()` also warns that the lookup was incomplete,
        # and that warning arrives last, so an overwriting assignment would
        # report the timeout warning as absent.
        timed_out <<- timed_out || grepl("timed out", conditionMessage(w), ignore.case = TRUE)
      }
    )
  )

  expect_true(timed_out)
  expect_s3_class(res, "tbl_df")
  expect_equal(nrow(res), 0L)
  expect_true(all(c("label", "iri", "source", "ontology", "role", "match_type", "definition", "alignment_only") %in% names(res)))
})

test_that("find_terms surfaces timeout errors from source-level failures", {
  timed_out <- FALSE
  res <- with_mocked_bindings(
    .search_ols = function(query, role) {
      stop("Request timed out while resolving source")
    },
    withCallingHandlers(
      find_terms("water temperature", sources = "ols", expand_query = FALSE),
      warning = function(w) {
        # Accumulate: `find_terms()` also warns that the lookup was incomplete,
        # and that warning arrives last, so an overwriting assignment would
        # report the timeout warning as absent.
        timed_out <<- timed_out || grepl("timed out", conditionMessage(w), ignore.case = TRUE)
      }
    )
  )

  expect_true(timed_out)
  expect_s3_class(res, "tbl_df")
  expect_equal(nrow(res), 0L)
})

test_that("find_terms includes OLS rows hint and uses User-Agent", {
  url_called <- NULL
  fake <- list(response = list(docs = list(
    label = "Spawner count",
    iri = "http://example.org/count",
    ontology_name = "test",
    description = list("desc"),
    type = "class"
  )))

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- url
      fake
    },
    find_terms("spawner count", sources = "ols")
  )

  expect_true(grepl("rows=50", url_called, fixed = TRUE))
  expect_s3_class(res, "tbl_df")
  expect_gte(nrow(res), 1)
})

test_that("find_terms uses NVS SPARQL endpoint", {
  url_called <- NULL
  headers_called <- NULL
  bindings <- data.frame(row = 1, stringsAsFactors = FALSE)
  bindings$row <- NULL
  bindings$uri <- data.frame(type = "uri", value = "http://vocab.nerc.ac.uk/collection/P06/current/XXXX/")
  bindings$label <- data.frame(type = "literal", value = "fish")
  bindings$definition <- data.frame(type = "literal", value = "A unit-like placeholder")
  fake <- list(results = list(bindings = bindings))

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- url
      headers_called <<- headers
      fake
    },
    find_terms("fish", sources = "nvs")
  )

  expect_match(url_called, "vocab\\.nerc\\.ac\\.uk/sparql/")
  expect_true(grepl("P01", url_called, fixed = TRUE))
  expect_true(grepl("P06", url_called, fixed = TRUE))
  expect_true(is.character(headers_called))
  expect_equal(headers_called[["Accept"]], "application/sparql-results+json")
  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "nvs")
})

test_that("find_terms uses ZOOMA annotations and resolves OLS term metadata", {
  urls <- character()

  links <- data.frame(
    olslinks = I(list(data.frame(
      href = "https://www.ebi.ac.uk/ols4/api/terms?iri=http%3A%2F%2Fexample.org%2Fterm",
      semanticTag = "http://example.org/term",
      stringsAsFactors = FALSE
    ))),
    stringsAsFactors = FALSE
  )
  fake_zooma <- data.frame(confidence = "MEDIUM", stringsAsFactors = FALSE)
  fake_zooma$`_links` <- links

  term_df <- data.frame(
    iri = "http://example.org/term",
    label = "Spawner count",
    ontology_name = "demo",
    description = I(list(c("A demo definition"))),
    stringsAsFactors = FALSE
  )
  fake_ols_term <- list()
  fake_ols_term$`_embedded` <- list(terms = term_df)

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      urls <<- c(urls, url)
      if (grepl("zooma", url, fixed = TRUE)) return(fake_zooma)
      if (grepl("ols4/api/terms", url, fixed = TRUE)) return(fake_ols_term)
      NULL
    },
    find_terms("spawner count", sources = "zooma")
  )

  expect_true(any(grepl("zooma", urls, fixed = TRUE)))
  expect_true(any(grepl("ols4/api/terms", urls, fixed = TRUE)))
  expect_equal(res$source[[1]], "zooma")
  expect_equal(res$iri[[1]], "http://example.org/term")
  expect_equal(res$match_type[[1]], "zooma_medium")
})

test_that("find_terms uses gcdfo ontology backend", {
  mock_index <- tibble::tibble(
    iri = c(
      "https://w3id.org/gcdfo/salmon#NaturalSpawnerCount",
      "https://w3id.org/gcdfo/salmon#Stock"
    ),
    label = c("Natural spawner count", "Stock"),
    alt_labels = c("Spawner count", ""),
    definition = c("Count of natural spawners.", "A salmon stock entity."),
    resource_kind = c("NamedIndividual", "Class"),
    in_scheme = c("https://w3id.org/gcdfo/salmon#EstimateTypeScheme", ""),
    parent_iris = c("", ""),
    type_iris = c("http://www.w3.org/2004/02/skos/core#Concept", "http://www.w3.org/2002/07/owl#Class"),
    search_text = c(
      "natural spawner count spawner count estimate type count of natural spawners",
      "stock salmon stock entity"
    ),
    is_variable = c(TRUE, FALSE),
    is_property = c(FALSE, FALSE),
    is_entity = c(FALSE, TRUE),
    is_constraint = c(FALSE, FALSE),
    is_method = c(FALSE, FALSE),
    role_hints = c("variable", "entity")
  )

  res <- with_mocked_bindings(
    .gcdfo_term_index = function(refresh = FALSE) mock_index,
    find_terms("spawner count", role = "variable", sources = "gcdfo", expand_query = FALSE)
  )

  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "gcdfo")
  expect_match(res$iri[[1]], "NaturalSpawnerCount")
})

test_that("find_terms uses smn ontology backend", {
  mock_index <- tibble::tibble(
    iri = c(
      "https://w3id.org/smn/NaturalSpawnerCount",
      "https://w3id.org/smn/Stock"
    ),
    label = c("Natural spawner count", "Stock"),
    alt_labels = c("Spawner count", ""),
    definition = c("Count of natural spawners.", "A salmon stock entity."),
    resource_kind = c("NamedIndividual", "Class"),
    in_scheme = c("https://w3id.org/smn/EstimateTypeScheme", ""),
    parent_iris = c("", ""),
    type_iris = c("http://www.w3.org/2004/02/skos/core#Concept", "http://www.w3.org/2002/07/owl#Class"),
    search_text = c(
      "natural spawner count spawner count estimate type count of natural spawners",
      "stock salmon stock entity"
    ),
    is_variable = c(TRUE, FALSE),
    is_property = c(FALSE, FALSE),
    is_entity = c(FALSE, TRUE),
    is_constraint = c(FALSE, FALSE),
    is_method = c(FALSE, FALSE),
    role_hints = c("variable", "entity")
  )

  res <- with_mocked_bindings(
    .smn_term_index = function(refresh = FALSE) mock_index,
    find_terms("spawner count", role = "variable", sources = "smn", expand_query = FALSE)
  )

  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "smn")
  expect_match(res$iri[[1]], "NaturalSpawnerCount")
})

test_that("find_terms keeps distinct source IRIs without cross-source collapsing", {
  smn_rows <- tibble::tibble(
    label = "Stock",
    iri = "https://w3id.org/smn/Stock",
    source = "smn",
    ontology = "smn",
    role = "entity",
    match_type = "definition",
    definition = "Shared stock concept"
  )
  gcdfo_rows <- tibble::tibble(
    label = "Stock",
    iri = "https://w3id.org/gcdfo/salmon#Stock",
    source = "gcdfo",
    ontology = "gcdfo",
    role = "entity",
    match_type = "label_exact",
    definition = "DFO stock concept"
  )

  res <- with_mocked_bindings(
    .search_smn = function(query, role) smn_rows,
    .search_gcdfo = function(query, role) gcdfo_rows,
    .search_ols = function(query, role) .empty_terms(role),
    .search_nvs = function(query, role) .empty_terms(role),
    find_terms("stock", role = "entity", sources = c("smn", "gcdfo"), expand_query = FALSE)
  )

  expect_equal(nrow(res), 2)
  expect_true(all(c("https://w3id.org/smn/Stock", "https://w3id.org/gcdfo/salmon#Stock") %in% res$iri))
})

test_that("find_terms short-circuits fallback when smn has a good hit", {
  mock_index <- tibble::tibble(
    iri = "https://w3id.org/smn/Stock",
    label = "Stock",
    alt_labels = "",
    definition = "A salmon stock entity.",
    resource_kind = "Class",
    in_scheme = "",
    parent_iris = "",
    type_iris = "http://www.w3.org/2002/07/owl#Class",
    search_text = "stock salmon stock entity",
    is_variable = FALSE,
    is_property = FALSE,
    is_entity = TRUE,
    is_constraint = FALSE,
    is_method = FALSE,
    role_hints = "entity"
  )

  res <- with_mocked_bindings(
    .smn_term_index = function(refresh = FALSE) mock_index,
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      stop("fallback should not run when smn already matched")
    },
    find_terms("stock", role = "entity", sources = c("smn", "gcdfo", "ols", "nvs"), expand_query = FALSE)
  )

  expect_equal(res$source[[1]], "smn")
  expect_equal(res$label[[1]], "Stock")
})

test_that("find_terms falls back to gcdfo when smn has no good hit", {
  smn_index <- tibble::tibble(
    iri = character(),
    label = character(),
    alt_labels = character(),
    definition = character(),
    resource_kind = character(),
    in_scheme = character(),
    parent_iris = character(),
    type_iris = character(),
    search_text = character(),
    is_variable = logical(),
    is_property = logical(),
    is_entity = logical(),
    is_constraint = logical(),
    is_method = logical(),
    role_hints = character()
  )
  gcdfo_index <- tibble::tibble(
    iri = "https://w3id.org/gcdfo/salmon#Stock",
    label = "Stock",
    alt_labels = "",
    definition = "A salmon stock entity.",
    resource_kind = "Class",
    in_scheme = "",
    parent_iris = "",
    type_iris = "http://www.w3.org/2002/07/owl#Class",
    search_text = "stock salmon stock entity",
    is_variable = FALSE,
    is_property = FALSE,
    is_entity = TRUE,
    is_constraint = FALSE,
    is_method = FALSE,
    role_hints = "entity"
  )

  res <- with_mocked_bindings(
    .smn_term_index = function(refresh = FALSE) smn_index,
    .gcdfo_term_index = function(refresh = FALSE) gcdfo_index,
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      stop("external fallback should not run when gcdfo already matched")
    },
    find_terms("stock", role = "entity", sources = c("smn", "gcdfo", "ols", "nvs"), expand_query = FALSE)
  )

  expect_equal(res$source[[1]], "gcdfo")
  expect_equal(res$label[[1]], "Stock")
})

test_that("smn module urls use extensionless W3ID module paths", {
  urls <- .smn_module_urls()

  expect_true(all(grepl("^https://w3id\\.org/smn/modules/", urls)))
  expect_false(any(grepl("\\.ttl$", urls)))
  expect_true("https://w3id.org/smn/modules/01-entity-systematics" %in% urls)
})

test_that("SMN module role hints classify concepts by their identity, not incidental prose", {
  recruit <- .smn_role_flags(
    label = "Recruit abundance",
    definition = paste(
      "A measurement datum recording the number of recruits contributing to",
      "a salmon stock for a defined year basis and assessment context."
    ),
    resource_kind = "Class",
    module_name = "03-assessment-benchmarks.ttl",
    in_scheme = "",
    parent_iris = "https://w3id.org/smn/ObservedRateOrAbundance",
    type_iris = "http://www.w3.org/2002/07/owl#Class",
    iri = "https://w3id.org/smn/RecruitAbundance"
  )
  stock <- .smn_role_flags(
    label = "Stock",
    definition = "An operationally defined grouping of salmon used for assessment.",
    resource_kind = "Class",
    module_name = "01-entity-systematics.ttl",
    in_scheme = "",
    parent_iris = "https://w3id.org/smn/ReportingOrManagementStratum",
    type_iris = "http://www.w3.org/2002/07/owl#Class",
    iri = "https://w3id.org/smn/Stock"
  )
  reference_point <- .smn_role_flags(
    label = "Reference point",
    definition = "A target or limit used to guide management actions.",
    resource_kind = "Class",
    module_name = "03-assessment-benchmarks.ttl",
    in_scheme = "",
    parent_iris = "http://purl.obolibrary.org/obo/IAO_0000030",
    type_iris = "http://www.w3.org/2002/07/owl#Class",
    iri = "https://w3id.org/smn/ReferencePoint"
  )
  in_river_phase <- .smn_role_flags(
    label = "In-river phase",
    definition = "Freshwater in-river phase outside the marine environment.",
    resource_kind = "Concept",
    module_name = "07-controlled-vocabularies",
    in_scheme = "https://w3id.org/smn/LifeHistoryContextScheme",
    parent_iris = "",
    type_iris = "http://www.w3.org/2004/02/skos/core#Concept",
    iri = "https://w3id.org/smn/InRiverPhase"
  )

  expect_true(recruit$is_variable)
  expect_false(recruit$is_constraint)
  expect_true(stock$is_entity)
  expect_true(reference_point$is_constraint)
  expect_false(reference_point$is_variable)
  expect_true(in_river_phase$is_constraint)
  expect_false(in_river_phase$is_entity)
})

# Hub item B-510. The text below is copied from smn at 38a58ad: the method
# concepts of module 07, two length properties and one length measurement of
# module 02, and the relation of the module alignment-research. For hub item
# B-647 it also has smn:NaturalOrigin of module 07, a constraint concept that
# is no method, with its label, parent, scheme and definition.
.ms_test_smn_method_excerpt <- function(dir) {
  prefixes <- c(
    "@prefix smn: <https://w3id.org/smn/> .",
    "@prefix sosa: <http://www.w3.org/ns/sosa/> .",
    "@prefix skos: <http://www.w3.org/2004/02/skos/core#> .",
    "@prefix owl: <http://www.w3.org/2002/07/owl#> .",
    "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .",
    "@prefix iao: <http://purl.obolibrary.org/obo/IAO_> .",
    ""
  )
  modules <- list(
    "02-observation-measurement" = c(
      "smn:FishLength a owl:Class ;",
      '  rdfs:label "Fish length"@en ;',
      "  rdfs:subClassOf smn:MorphologicalCharacteristic ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:forkLength a owl:Class ;",
      '  rdfs:label "Fork length"@en ;',
      "  rdfs:subClassOf smn:FishLength ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:ForkLengthMeasurement a owl:Class ;",
      '  rdfs:label "Fork-length measurement"@en ;',
      "  rdfs:subClassOf smn:FishLengthMeasurementType ,",
      "    [ a owl:Restriction ;",
      "      owl:onProperty sosa:observedProperty ;",
      "      owl:someValuesFrom smn:forkLength ] ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> ."
    ),
    "07-controlled-vocabularies" = c(
      "smn:MethodScheme a skos:ConceptScheme ;",
      '  skos:prefLabel "Method scheme"@en ;',
      "  skos:hasTopConcept smn:EnumerationMethod, smn:FishLengthMeasurementMethod ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:EnumerationMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Enumeration method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:topConceptOf smn:MethodScheme ;",
      '  skos:definition "A method used to enumerate or count salmon in the field."@en ;',
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:FishLengthMeasurementMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Fish length measurement method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:topConceptOf smn:MethodScheme ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:FishForkLengthMeasurementMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Fish fork-length measurement method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:broader smn:FishLengthMeasurementMethod ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:ForkLengthMeasurementMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Fork-length measurement method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:broader smn:FishForkLengthMeasurementMethod ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:ForkLengthMeasurementFieldMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Fork-length field method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:broader smn:ForkLengthMeasurementMethod ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:ForkLengthMeasurementLabMethod a skos:Concept, sosa:Procedure ;",
      '  skos:prefLabel "Fork-length lab method"@en ;',
      "  skos:inScheme smn:MethodScheme ;",
      "  skos:broader smn:ForkLengthMeasurementMethod ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> .",
      "",
      "smn:NaturalOrigin a skos:Concept ;",
      '  skos:prefLabel "Natural-origin"@en ;',
      "  skos:broader smn:SalmonOrigin ;",
      "  skos:inScheme smn:SalmonOriginScheme ;",
      '  skos:definition "Individuals that are born and reared in the wild (natural environment)."@en ;',
      "  rdfs:isDefinedBy <https://w3id.org/smn> ."
    ),
    "alignment-research" = c(
      "smn:usesObservationProcedure a owl:ObjectProperty ;",
      '  rdfs:label "uses observation procedure"@en ;',
      '  iao:0000115 "Relates a survey event to the procedure/protocol used to execute it."@en ;',
      "  rdfs:subPropertyOf <http://www.w3.org/ns/sosa/usedProcedure> ;",
      "  rdfs:domain smn:SurveyEvent ;",
      "  rdfs:isDefinedBy <https://w3id.org/smn> ."
    )
  )
  paths <- vapply(names(modules), function(module) {
    path <- file.path(dir, paste0(module, ".ttl"))
    writeLines(c(prefixes, modules[[module]]), path)
    path
  }, character(1))
  # The module reader takes the module of a term from the name of its path.
  stats::setNames(paths, paste0("https://w3id.org/smn/modules/", names(modules)))
}

.ms_test_smn_length_methods <- paste0(
  "https://w3id.org/smn/",
  c(
    "FishLengthMeasurementMethod", "FishForkLengthMeasurementMethod",
    "ForkLengthMeasurementMethod", "ForkLengthMeasurementFieldMethod",
    "ForkLengthMeasurementLabMethod"
  )
)

test_that("an smn method has no property hint, and the relation with 'procedure' in its name keeps it (B-510)", {
  index <- .parse_smn_ttl_modules(.ms_test_smn_method_excerpt(withr::local_tempdir()))
  hints <- stats::setNames(strsplit(index$role_hints, "|", fixed = TRUE), index$iri)
  methods <- c("https://w3id.org/smn/EnumerationMethod", .ms_test_smn_length_methods)

  # The excerpt was read: each of its twelve terms is there.
  expect_setequal(
    index$iri,
    c(
      methods,
      paste0(
        "https://w3id.org/smn/",
        c(
          "FishLength", "forkLength", "ForkLengthMeasurement", "MethodScheme",
          "NaturalOrigin", "usesObservationProcedure"
        )
      )
    )
  )

  for (iri in methods) {
    expect_false("property" %in% hints[[iri]], info = iri)
    expect_false(index$is_property[index$iri == iri], info = iri)
    # Each is still a method. B-647 changed the rule that B-510 left: a method
    # is no constraint, although it is in module 07.
    expect_identical(hints[[iri]], "method", info = iri)
    expect_false(index$is_constraint[index$iri == iri], info = iri)
  }

  # The property that the methods measure keeps its role, and so does the
  # measurement, which has no type sosa:Procedure.
  expect_identical(hints[["https://w3id.org/smn/forkLength"]], "property")
  expect_identical(hints[["https://w3id.org/smn/FishLength"]], "property")
  expect_identical(
    hints[["https://w3id.org/smn/ForkLengthMeasurement"]],
    c("variable", "property")
  )

  # smn:usesObservationProcedure is an owl:ObjectProperty whose label and
  # address have the word "procedure". The types decide, not the words, so it
  # keeps the property role next to the method role.
  expect_identical(
    hints[["https://w3id.org/smn/usesObservationProcedure"]],
    c("property", "method")
  )
})

test_that("find_terms('fork length', role = 'property') lists smn:forkLength first and no method (B-510)", {
  smn_index <- .parse_smn_ttl_modules(.ms_test_smn_method_excerpt(withr::local_tempdir()))
  search <- function(query, role) {
    with_mocked_bindings(
      .smn_term_index = function(refresh = FALSE) smn_index,
      .gcdfo_term_index = function(refresh = FALSE) smn_index[0, , drop = FALSE],
      .safe_json = function(...) stop("the network must not be read"),
      find_terms(query, role = role, sources = c("smn", "gcdfo"))
    )
  }

  property <- search("fork length", "property")
  expect_identical(property$iri[[1]], "https://w3id.org/smn/forkLength")
  expect_length(intersect(property$iri, .ms_test_smn_length_methods), 0L)
  # No row that a property search lists is a method.
  expect_false(any(grepl("method", property$role_hints, fixed = TRUE)))
  # The other fork-length terms are still offered.
  expect_true("https://w3id.org/smn/ForkLengthMeasurement" %in% property$iri)

  # The methods are still found where a method is asked for, with the same
  # hint for each. B-647 changed the rule that B-510 left: the hint is the
  # method role alone, and a search for a constraint offers no method.
  method <- search("fork length", "method")
  expect_true(all(.ms_test_smn_length_methods %in% method$iri))
  expect_setequal(
    method$role_hints[method$iri %in% .ms_test_smn_length_methods],
    "method"
  )
  constraint <- search("fork length", "constraint")
  expect_length(intersect(constraint$iri, .ms_test_smn_length_methods), 0L)
})

test_that(".smn_role_flags() reads sosa:Procedure from the types only (B-510)", {
  flags <- function(type_iris, label = "Fork-length field method",
                    iri = "https://w3id.org/smn/ForkLengthMeasurementFieldMethod",
                    parent_iris = "") {
    .smn_role_flags(
      label = label,
      definition = "",
      resource_kind = "Concept",
      module_name = "07-controlled-vocabularies",
      in_scheme = "https://w3id.org/smn/MethodScheme",
      parent_iris = parent_iris,
      type_iris = type_iris,
      iri = iri
    )
  }
  concept <- "http://www.w3.org/2004/02/skos/core#Concept"
  procedure <- "http://www.w3.org/ns/sosa/Procedure"
  property <- "http://www.w3.org/ns/sosa/Property"
  observable_property <- "http://www.w3.org/ns/sosa/ObservableProperty"

  # Without the type, the word "length" gives the property role as before.
  expect_true(flags(concept)$is_property)

  # With the type, the term is a method and not a property. The index joins
  # the types with " | ", and the letter case of an address is ignored.
  typed <- flags(paste(concept, procedure, sep = " | "))
  expect_false(typed$is_property)
  expect_true(typed$is_method)
  # B-647 changed the rule that B-510 left: the type also removes the
  # constraint role that module 07 gives.
  expect_false(typed$is_constraint)
  expect_false(flags(paste(concept, toupper(procedure), sep = " | "))$is_property)
  # Each type is read, and not only the first or the last one of the list. The
  # function also takes a vector of types, although no caller gives one today.
  expect_false(flags(paste(procedure, concept, sep = " | "))$is_property)
  expect_false(flags(c(procedure, concept))$is_property)
  expect_false(flags(c(concept, procedure))$is_property)

  # A term that is also typed as a property keeps the property role. smn
  # follows the 2017 SOSA Recommendation, where the class of a property is
  # sosa:ObservableProperty. sosa:Property is only in a later draft.
  for (property_class in c(property, observable_property)) {
    both <- flags(paste(procedure, property_class, sep = " | "))
    expect_true(both$is_property, info = property_class)
    expect_true(both$is_method, info = property_class)
  }

  # The whole name at the end of one address is matched: a longer name, or the
  # name of another vocabulary, is not sosa:Procedure.
  expect_true(flags(paste0(procedure, "Step"))$is_property)
  expect_true(flags("http://example.org/notsosa/Procedure")$is_property)
  # The same holds for the two property classes. owl:ObjectProperty ends with
  # "Property" and is not one of them, and neither is a class with one of the
  # two names in another vocabulary. A longer name is not one of them either:
  # a SOSA class whose name only starts with the name of a property class is
  # another class.
  for (other_class in c(
    "http://www.w3.org/2002/07/owl#ObjectProperty",
    "http://example.org/notsosa/Property",
    "http://example.org/notsosa/ObservableProperty",
    paste0(property, "Collection"),
    paste0(observable_property, "Collection")
  )) {
    expect_false(
      flags(paste(procedure, other_class, sep = " | "))$is_property,
      info = other_class
    )
  }

  # Only the types are read. sosa:Procedure as a parent removes no role, and
  # a property class as a parent keeps none for a term typed sosa:Procedure.
  # Both property classes are tried, because the exception names both and a
  # parent must not count for either of them.
  expect_true(flags(concept, parent_iris = procedure)$is_property)
  for (parent_class in c(property, observable_property)) {
    typed_with_parent <- flags(
      paste(concept, procedure, sep = " | "),
      parent_iris = parent_class
    )
    expect_false(typed_with_parent$is_property, info = parent_class)
  }
})

# Hub item B-647. A method says how a value was made, and a constraint limits
# what the value is about, so a term typed sosa:Procedure is no constraint.
test_that(".smn_role_flags() gives no constraint role to a term typed sosa:Procedure (B-647)", {
  flags <- function(type_iris, parent_iris = "") {
    .smn_role_flags(
      label = "Fork-length field method",
      definition = "",
      resource_kind = "Concept",
      module_name = "07-controlled-vocabularies",
      in_scheme = "https://w3id.org/smn/MethodScheme",
      parent_iris = parent_iris,
      type_iris = type_iris,
      iri = "https://w3id.org/smn/ForkLengthMeasurementFieldMethod"
    )
  }
  concept <- "http://www.w3.org/2004/02/skos/core#Concept"
  procedure <- "http://www.w3.org/ns/sosa/Procedure"

  # Only the type decides. Without it the words "method" in the label and in
  # the scheme remove nothing: the term keeps the constraint role of module 07.
  untyped <- flags(concept)
  expect_true(untyped$is_method)
  expect_true(untyped$is_constraint)
  # sosa:Procedure as a parent is no type.
  expect_true(flags(concept, parent_iris = procedure)$is_constraint)
  # A longer name, or the name in another vocabulary, is not sosa:Procedure.
  expect_true(flags(paste0(procedure, "Step"))$is_constraint)
  expect_true(flags("http://example.org/notsosa/Procedure")$is_constraint)

  # With the type the role goes, wherever the type is in the list.
  expect_false(flags(paste(concept, procedure, sep = " | "))$is_constraint)
  expect_false(flags(paste(procedure, concept, sep = " | "))$is_constraint)
  expect_false(flags(c(concept, toupper(procedure)))$is_constraint)

  # A property type keeps the property role (B-510) and keeps no constraint
  # role: a procedure is no constraint, whatever else it is.
  for (property_class in c(
    "http://www.w3.org/ns/sosa/Property",
    "http://www.w3.org/ns/sosa/ObservableProperty"
  )) {
    both <- flags(paste(procedure, property_class, sep = " | "))
    expect_true(both$is_property, info = property_class)
    expect_true(both$is_method, info = property_class)
    expect_false(both$is_constraint, info = property_class)
  }
})

test_that("both smn readers give a method no constraint hint and a constraint concept its hint (B-647)", {
  smn <- "https://w3id.org/smn/"
  methods <- c(paste0(smn, "EnumerationMethod"), .ms_test_smn_length_methods)

  # The module reader, on the excerpt.
  modules <- .parse_smn_ttl_modules(.ms_test_smn_method_excerpt(withr::local_tempdir()))
  expect_setequal(modules$role_hints[modules$iri %in% methods], "method")
  expect_length(modules$iri[modules$iri %in% methods], 6L)
  expect_identical(modules$role_hints[modules$iri == paste0(smn, "NaturalOrigin")], "constraint")

  # The reader of one release, on the same two kinds of term as a serializer
  # writes them. Both readers build their rows with `.smn_index_row()`.
  release <- .smn_release_index(xml2::read_xml(paste0(
    '<?xml version="1.0"?>',
    '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"',
    ' xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"',
    ' xmlns:owl="http://www.w3.org/2002/07/owl#"',
    ' xmlns:skos="http://www.w3.org/2004/02/skos/core#">',
    '<owl:NamedIndividual rdf:about="', smn, 'ForkLengthMeasurementFieldMethod">',
    '<rdf:type rdf:resource="http://www.w3.org/2004/02/skos/core#Concept"/>',
    '<rdf:type rdf:resource="http://www.w3.org/ns/sosa/Procedure"/>',
    '<skos:prefLabel xml:lang="en">Fork-length field method</skos:prefLabel>',
    '<skos:inScheme rdf:resource="', smn, 'MethodScheme"/>',
    '<skos:broader rdf:resource="', smn, 'ForkLengthMeasurementMethod"/>',
    "</owl:NamedIndividual>",
    '<owl:NamedIndividual rdf:about="', smn, 'NaturalOrigin">',
    '<rdf:type rdf:resource="http://www.w3.org/2004/02/skos/core#Concept"/>',
    '<skos:prefLabel xml:lang="en">Natural-origin</skos:prefLabel>',
    '<skos:inScheme rdf:resource="', smn, 'SalmonOriginScheme"/>',
    '<skos:broader rdf:resource="', smn, 'SalmonOrigin"/>',
    "</owl:NamedIndividual>",
    "</rdf:RDF>"
  )))
  hints <- stats::setNames(release$role_hints, sub(smn, "", release$iri, fixed = TRUE))
  expect_identical(hints[["ForkLengthMeasurementFieldMethod"]], "method")
  expect_identical(hints[["NaturalOrigin"]], "constraint")
})

test_that("find_terms(role = 'constraint') offers no smn method and still offers a constraint (B-647)", {
  smn_index <- .parse_smn_ttl_modules(.ms_test_smn_method_excerpt(withr::local_tempdir()))
  methods <- c("https://w3id.org/smn/EnumerationMethod", .ms_test_smn_length_methods)
  search <- function(query, role) {
    with_mocked_bindings(
      .smn_term_index = function(refresh = FALSE) smn_index,
      .gcdfo_term_index = function(refresh = FALSE) smn_index[0, , drop = FALSE],
      .safe_json = function(...) stop("the network must not be read"),
      find_terms(query, role = role, sources = c("smn", "gcdfo"))
    )
  }

  # The queries find the methods where a method is asked for, so an empty list
  # for a constraint is the rule at work and not a query that finds nothing.
  for (query in c("fork length", "fork length measurement method", "enumeration method")) {
    expect_gt(length(intersect(search(query, "method")$iri, methods)), 0L)
    constraint <- search(query, "constraint")
    # Neither the flag nor the words that `.gcdfo_filter_for_role()` reads in
    # the scheme, the label and the hints bring a method back. Only the six
    # terms typed sosa:Procedure are looked for: smn:MethodScheme is a
    # skos:ConceptScheme of module 07 with no such type, so it keeps the hints
    # that it had and a query with the word "method" still lists it.
    expect_length(intersect(constraint$iri, methods), 0L)
  }

  # A real constraint is still offered, and it is no method.
  natural <- search("natural origin", "constraint")
  expect_identical(natural$iri[[1]], "https://w3id.org/smn/NaturalOrigin")
  expect_false("https://w3id.org/smn/NaturalOrigin" %in% search("natural origin", "method")$iri)
})

test_that("suggest_semantics() offers no method for constraint_iri, and the codes of a method column get the methods (B-647)", {
  smn_index <- .parse_smn_ttl_modules(.ms_test_smn_method_excerpt(withr::local_tempdir()))
  local_mocked_bindings(
    .smn_term_index = function(refresh = FALSE) smn_index,
    .gcdfo_term_index = function(refresh = FALSE) smn_index[0, , drop = FALSE],
    .safe_json = function(...) stop("the network must not be read")
  )
  dict <- dplyr::bind_rows(
    test_dictionary(
      column_name = "fork_length",
      column_label = "Fork length",
      column_description = NA_character_,
      value_type = "number"
    ),
    test_dictionary(
      column_name = "survey_method",
      column_label = "Survey method",
      column_description = NA_character_,
      column_role = "categorical",
      value_type = "string"
    )
  )
  codes <- tibble::tibble(
    dataset_id = "d1",
    table_id = "t1",
    column_name = "survey_method",
    code_value = c("FIELD", "LAB"),
    code_label = c("Fork length in the field", "Fork length in the lab"),
    code_description = NA_character_,
    term_iri = NA_character_
  )
  df <- tibble::tibble(fork_length = c(41.5, 52), survey_method = c("FIELD", "LAB"))

  suggested <- suppressMessages(suggest_semantics(
    df, dict,
    sources = c("smn", "gcdfo"), max_per_role = 10, codes = codes
  ))
  suggestions <- attr(suggested, "semantic_suggestions")
  targets <- attr(suggested, "semantic_targets")
  column <- suggestions[suggestions$column_name == "fork_length", , drop = FALSE]

  # The constraint slot was searched, for the words of the header.
  constraint_target <- targets[
    targets$column_name == "fork_length" & targets$target_sdp_field == "constraint_iri", ,
    drop = FALSE
  ]
  expect_identical(constraint_target$search_query, "fork length")
  # It offers no method. The property slot of the same column shows that the
  # search did answer.
  expect_length(
    intersect(column$iri[column$target_sdp_field == "constraint_iri"], .ms_test_smn_length_methods),
    0L
  )
  expect_true("https://w3id.org/smn/forkLength" %in% column$iri[column$target_sdp_field == "property_iri"])
  expect_length(intersect(column$iri, .ms_test_smn_length_methods), 0L)

  # The codes of a column that names a method are searched for a method, and
  # each code gets the fork-length methods.
  code <- suggestions[suggestions$target_scope == "code", , drop = FALSE]
  expect_setequal(code$dictionary_role, "method")
  for (value in c("FIELD", "LAB")) {
    expect_true(
      all(.ms_test_smn_length_methods %in% code$iri[code$code_value == value]),
      info = value
    )
  }
})

test_that("SMN module parsing preserves module identity from named cache paths", {
  fixture_dir <- withr::local_tempdir()
  fixture <- file.path(fixture_dir, "salmon-ontology.ttl")
  writeLines(c(
    '@prefix smn: <https://w3id.org/smn/> .',
    '@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .',
    '@prefix owl: <http://www.w3.org/2002/07/owl#> .',
    "",
    "smn:OperationalAggregate a owl:Class ;",
    '  rdfs:label "Operational aggregate" .'
  ), fixture)

  paths <- stats::setNames(
    fixture,
    "https://w3id.org/smn/modules/01-entity-systematics"
  )
  index <- .parse_smn_ttl_modules(paths)

  expect_true(index$is_entity[[1]])
  expect_match(index$search_text[[1]], "01-entity-systematics")
})

test_that("search_smn indexes negotiated SMN module ttl when available", {
  fixture <- withr::local_tempfile(fileext = ".ttl")
  writeLines(c(
    '@prefix smn: <https://w3id.org/smn/> .',
    '@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .',
    '@prefix owl: <http://www.w3.org/2002/07/owl#> .',
    '@prefix skos: <http://www.w3.org/2004/02/skos/core#> .',
    '',
    'smn:Population a owl:Class ;',
    '  rdfs:label "Population" ;',
    '  rdfs:comment "A population of salmon." .',
    '',
    'smn:NaturalOrigin a owl:NamedIndividual ;',
    '  rdfs:label "Natural-origin" ;',
    '  rdfs:comment "Individuals born and reared in the wild." ;',
    '  skos:inScheme smn:OriginContext .'
  ), fixture)

  if (length(ls(envir = .smn_index_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .smn_index_cache, all.names = TRUE), envir = .smn_index_cache)
  }

  res <- with_mocked_bindings(
    .smn_module_urls = function() c("https://w3id.org/smn/modules/01-entity-systematics"),
    .smn_fetch_module_path = function(url, cache_dir) fixture,
    fetch_salmon_ontology = function(...) stop("root fallback should not run"),
    find_terms("population", role = "entity", sources = c("smn"), expand_query = FALSE)
  )
  expect_equal(res$iri[[1]], "https://w3id.org/smn/Population")
})

test_that("search_smn indexes the shared root ontology for canonical population and origin terms", {
  fixture <- withr::local_tempfile(fileext = ".rdf")
  writeLines(c(
    '<?xml version="1.0"?>',
    '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"',
    '         xmlns:rdfs="http://www.w3.org/2000/01/rdf-schema#"',
    '         xmlns:owl="http://www.w3.org/2002/07/owl#"',
    '         xmlns:skos="http://www.w3.org/2004/02/skos/core#"',
    '         xmlns:obo="http://purl.obolibrary.org/obo/"',
    '         xmlns:dcterms="http://purl.org/dc/terms/">',
    '  <owl:Class rdf:about="https://w3id.org/smn/Population">',
    '    <rdfs:label>Population</rdfs:label>',
    '    <rdfs:comment>A population of salmon.</rdfs:comment>',
    '  </owl:Class>',
    '  <owl:NamedIndividual rdf:about="https://w3id.org/smn/NaturalOrigin">',
    '    <rdfs:label>Natural-origin</rdfs:label>',
    '    <rdfs:comment>Individuals born and reared in the wild.</rdfs:comment>',
    '  </owl:NamedIndividual>',
    '</rdf:RDF>'
  ), fixture)

  if (length(ls(envir = .smn_index_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .smn_index_cache, all.names = TRUE), envir = .smn_index_cache)
  }

  res <- with_mocked_bindings(
    fetch_salmon_ontology = function(...) fixture,
    find_terms("population", role = "entity", sources = c("smn"), expand_query = FALSE)
  )
  expect_equal(res$iri[[1]], "https://w3id.org/smn/Population")

  if (length(ls(envir = .smn_index_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .smn_index_cache, all.names = TRUE), envir = .smn_index_cache)
  }

  res_constraint <- with_mocked_bindings(
    fetch_salmon_ontology = function(...) fixture,
    find_terms("natural origin", role = "constraint", sources = c("smn"), expand_query = FALSE)
  )
  expect_true("https://w3id.org/smn/NaturalOrigin" %in% res_constraint$iri)
})

test_that("an answer that is not the vocabulary is a source that did not answer, and is not cached", {
  # Hub item B-524. An address of smn or gcdfo can answer HTTP 200 with a
  # document that holds none of the vocabulary's terms. It was cached as an
  # index of no terms, and `find_terms()` reported `status = "success"`,
  # `count = 0` and no warning: an ontology gap that is not one. metasalmonpy
  # already refused an empty index.
  queries <- c(smn = "enumeration method", gcdfo = "aerial survey count")
  for (source in names(queries)) {
    answers <- answers_that_are_not(source)
    served <- NULL
    asked <- 0L
    local_mocked_bindings(
      .smn_index_cache = new.env(parent = emptyenv()),
      .gcdfo_index_cache = new.env(parent = emptyenv()),
      # Every address answers with the same file. smn's Turtle modules then
      # parse to nothing, so smn is read from the RDF/XML at its root.
      fetch_salmon_ontology = function(...) {
        asked <<- asked + 1L
        served
      }
    )
    search <- function() {
      warnings <- character()
      result <- withCallingHandlers(
        find_terms(queries[[source]], sources = source, expand_query = FALSE),
        warning = function(cnd) {
          warnings <<- c(warnings, cli::ansi_strip(conditionMessage(cnd)))
          invokeRestart("muffleWarning")
        }
      )
      list(result = result, diagnostics = attr(result, "diagnostics"), warnings = warnings)
    }
    said <- c(
      "only the ontology header" = sprintf("the document that answered declares no term of the %s vocabulary", source),
      "a web page" = sprintf("the document that answered declares no term of the %s vocabulary", source),
      "the other vocabulary" = sprintf("the document that answered is another ontology \\(.*\\), and not the %s vocabulary", source)
    )
    expect_setequal(names(answers$files), names(said))
    for (answer in names(said)) {
      info <- paste(source, answer)
      served <- answers$files[[answer]]
      before <- asked
      first <- search()
      expect_identical(nrow(first$result), 0L, info = info)
      expect_identical(first$diagnostics$status, "error", info = info)
      expect_identical(first$diagnostics$count, 0L, info = info)
      expect_match(first$diagnostics$error, said[[answer]], info = info)
      expect_length(first$warnings, 1L)
      expect_match(first$warnings, "Vocabulary lookup was incomplete", fixed = TRUE, info = info)
      expect_match(first$warnings, "did not answer", fixed = TRUE, info = info)
      expect_match(first$warnings, source, fixed = TRUE, info = info)
      # Nothing was cached: the second search asks the address again.
      after_first <- asked
      expect_gt(after_first, before)
      expect_identical(search()$diagnostics$status, "error", info = info)
      expect_identical(asked - after_first, after_first - before, info = info)
    }
    # The third answer does hold a term that the query names, so it was not
    # refused for want of a match.
    expect_true(any(grepl(answers$restated, readLines(answers$files[["the other vocabulary"]]), fixed = TRUE)))

    # POSITIVE CONTROL: the same addresses with the vocabulary. The term is
    # found with no warning, and the index is cached, so the second search
    # does not ask.
    served <- test_path("fixtures", "shared-vocabularies", paste0(source, ".owl"))
    found <- search()
    expect_identical(found$warnings, character(), info = source)
    expect_identical(found$diagnostics$status, "success", info = source)
    expect_true(answers$restated %in% found$result$iri, info = source)
    after_found <- asked
    expect_identical(search()$diagnostics$status, "success", info = source)
    expect_identical(asked, after_found, info = source)
  }
})

test_that("find_terms does not short-circuit on lexical-poor local count hits", {
  smn_rows <- tibble::tibble(
    label = "Observed rate or abundance",
    iri = "https://w3id.org/smn/ObservedRateOrAbundance",
    source = "smn",
    ontology = "smn",
    role = "property",
    match_type = "definition",
    definition = "Observed count or abundance metric."
  )
  gcdfo_rows <- tibble::tibble(
    label = "Spawner abundance",
    iri = "https://w3id.org/gcdfo/salmon#SpawnerAbundance",
    source = "gcdfo",
    ontology = "gcdfo",
    role = "property",
    match_type = "label_partial",
    definition = "Spawner abundance estimate."
  )
  ols_rows <- tibble::tibble(
    label = "count",
    iri = "http://purl.obolibrary.org/obo/STATO_0000047",
    source = "ols",
    ontology = "stato",
    role = "property",
    match_type = "label_exact",
    definition = "count"
  )

  res <- with_mocked_bindings(
    .search_smn = function(query, role) smn_rows,
    .search_gcdfo = function(query, role) gcdfo_rows,
    .search_ols = function(query, role) ols_rows,
    .search_nvs = function(query, role) .empty_terms(role),
    find_terms("count", role = "property", sources = c("smn", "gcdfo", "ols", "nvs"), expand_query = FALSE)
  )

  expect_true("ols" %in% res$source)
  expect_equal(res$label[[1]], "count")
})

test_that("score_and_rank_terms boosts label overlap with query tokens", {
  df <- tibble::tibble(
    label = c("Spawner count", "Natural killer cell"),
    iri = c("http://example.org/a", "http://example.org/b"),
    source = c("ols", "ols"),
    ontology = c("o1", "o1"),
    role = NA_character_,
    match_type = "",
    definition = ""
  )

  ranked <- metasalmon:::`.score_and_rank_terms`(df, NA_character_, tibble::tibble(), "spawner count")
  expect_equal(ranked$label[[1]], "Spawner count")
})

test_that("score_and_rank_terms treats missing match types as unclassified", {
  df <- tibble::tibble(
    label = c("Unclassified count", "Spawner count"),
    iri = c("http://example.org/unclassified", "http://example.org/exact"),
    source = c("ols", "ols"),
    ontology = c("example", "example"),
    role = c("property", "property"),
    match_type = c(NA_character_, "label_exact"),
    definition = c("A candidate without match metadata.", "A spawner count.")
  )

  expect_no_error({
    ranked <- metasalmon:::`.score_and_rank_terms`(
      df,
      "property",
      metasalmon:::`.iadopt_vocab`(),
      "spawner count"
    )
  })
  expect_equal(ranked$iri[[1]], "http://example.org/exact")
})

test_that("score_and_rank_terms demotes generic entity drift and boosts trusted generic entity matches", {
  vocab <- metasalmon:::`.iadopt_vocab`()

  species_df <- tibble::tibble(
    label = c("Population", "species", "species"),
    iri = c(
      "https://w3id.org/smn/Population",
      "http://purl.obolibrary.org/obo/APOLLO_SV_00000121",
      "http://purl.obolibrary.org/obo/NCBITaxon_species"
    ),
    source = c("smn", "ols", "ols"),
    ontology = c("smn", "apollo_sv", "genepio"),
    role = "entity",
    match_type = c("definition", "class", "class"),
    definition = c(
      "A group of organisms of the same species occupying a defined area that interbreed and share a gene pool.",
      "Species concept.",
      "NCBI taxonomy species rank."
    )
  )

  species_ranked <- metasalmon:::`.score_and_rank_terms`(species_df, "entity", vocab, "species")
  expect_equal(species_ranked$iri[[1]], "http://purl.obolibrary.org/obo/NCBITaxon_species")
  expect_false(identical(species_ranked$iri[[1]], "https://w3id.org/smn/Population"))

  spatial_df <- tibble::tibble(
    label = c("Body shape", "Escapement", "water body"),
    iri = c(
      "https://w3id.org/smn/BodyShape",
      "https://w3id.org/smn/Escapement",
      "http://purl.obolibrary.org/obo/ENVO_00000063"
    ),
    source = c("smn", "smn", "ols"),
    ontology = c("smn", "smn", "envo"),
    role = "entity",
    match_type = c("class", "class", "class"),
    definition = c("Fish body shape.", "Escapement counts.", "A body of water.")
  )

  spatial_ranked <- metasalmon:::`.score_and_rank_terms`(spatial_df, "entity", vocab, "water body")
  expect_equal(spatial_ranked$iri[[1]], "http://purl.obolibrary.org/obo/ENVO_00000063")

  local_exact_df <- tibble::tibble(
    label = c("Conservation Unit", "watershed"),
    iri = c(
      "https://w3id.org/gcdfo/salmon#ConservationUnit",
      "http://purl.obolibrary.org/obo/ENVO_00000292"
    ),
    source = c("gcdfo", "ols"),
    ontology = c("gcdfo", "envo"),
    role = "entity",
    match_type = c("label_exact", "class"),
    definition = c("A group of fish sufficiently isolated from other groups...", "A watershed.")
  )

  local_exact_ranked <- metasalmon:::`.score_and_rank_terms`(local_exact_df, "entity", vocab, "conservation unit")
  expect_equal(local_exact_ranked$iri[[1]], "https://w3id.org/gcdfo/salmon#ConservationUnit")
})

test_that("score_and_rank_terms boosts I-ADOPT vocab matches for role", {
  vocab <- metasalmon:::`.iadopt_vocab`()
  df <- tibble::tibble(
    label = c("Generic unit", "BODC unit", "Another unit"),
    iri = c(
      "http://example.org/unit",
      "http://vocab.nerc.ac.uk/collection/P06/current/UPID/",
      "http://example.org/bodc_units"
    ),
    source = c("ols", "nvs", "ols"),
    ontology = c("generic", "bodc_units", "bodc_units"),
    role = NA_character_,
    match_type = "",
    definition = ""
  )

  ranked <- metasalmon:::`.score_and_rank_terms`(df, "unit", vocab)
  expect_equal(ranked$source[[1]], "nvs")
  expect_match(ranked$iri[[1]], "vocab\\.nerc\\.ac\\.uk")
})

test_that("score_and_rank_terms demotes local salmon drift for physical/environmental queries", {
  vocab <- metasalmon:::`.iadopt_vocab`()

  variable_df <- tibble::tibble(
    label = c("Escapement", "Water temperature"),
    iri = c(
      "https://w3id.org/smn/Escapement",
      "https://vocab.nerc.ac.uk/collection/P01/TEMP01"
    ),
    source = c("smn", "nvs"),
    ontology = c("smn", "P01"),
    role = c("variable", "variable"),
    match_type = c("class", "label_exact"),
    definition = c("Count of salmon returning to spawn.", "Temperature of water body."),
    backend_score = c(3.0, 1.8)
  )

  variable_ranked <- metasalmon:::`.score_and_rank_terms`(variable_df, "variable", vocab, "water temperature")
  expect_equal(variable_ranked$iri[[1]], "https://vocab.nerc.ac.uk/collection/P01/TEMP01")

  entity_df <- tibble::tibble(
    label = c("Body shape", "fresh water body"),
    iri = c(
      "https://w3id.org/smn/BodyShape",
      "http://purl.obolibrary.org/obo/ENVO_01001320"
    ),
    source = c("smn", "ols"),
    ontology = c("smn", "envo"),
    role = c("entity", "entity"),
    match_type = c("class", "class"),
    definition = c("Fish body shape.", "A body of fresh water."),
    backend_score = c(3.0, 1.5)
  )

  entity_ranked <- metasalmon:::`.score_and_rank_terms`(entity_df, "entity", vocab, "freshwater body")
  expect_equal(entity_ranked$iri[[1]], "http://purl.obolibrary.org/obo/ENVO_01001320")

  method_df <- tibble::tibble(
    label = c("Electrofishing Count", "Catch method", "Sampling protocol"),
    iri = c(
      "https://w3id.org/gcdfo/salmon#ElectrofishingCount",
      "https://w3id.org/smn/CatchMethod",
      "https://w3id.org/smn/SamplingProtocol"
    ),
    source = c("gcdfo", "smn", "smn"),
    ontology = c("gcdfo", "smn", "smn"),
    role = c("method", "method", "method"),
    match_type = c("namedindividual", "class", "class"),
    definition = c("Electrofishing count metric.", "Method used to catch fish.", "Protocol used to sample fish."),
    backend_score = c(2.8, 1.6, 1.4)
  )

  method_ranked <- metasalmon:::`.score_and_rank_terms`(method_df, "method", vocab, "catch method")
  expect_true(grepl("method|protocol", tolower(method_ranked$label[[1]])))
  expect_false(grepl("count", tolower(method_ranked$label[[1]])))
})

test_that("score_and_rank_terms is deterministic on ties", {
  df <- tibble::tibble(
    label = c("B label", "A label"),
    iri = c("http://example.org/b", "http://example.org/a"),
    source = c("ols", "ols"),
    ontology = c("obs", "obs"),
    role = NA_character_,
    match_type = "",
    definition = ""
  )

  ranked <- metasalmon:::`.score_and_rank_terms`(df, NA_character_, tibble::tibble())
  expect_equal(ranked$label, c("A label", "B label"))
})

test_that("score_and_rank_terms tolerates role sources missing from role boost map", {
  vocab <- metasalmon:::`.iadopt_vocab`()
  df <- tibble::tibble(
    label = c("Spawner count", "Fallback count"),
    iri = c("https://example.org/spawner-count", "https://example.org/fallback-count"),
    source = c("gbif", "nvs"),
    ontology = c("gbif", "bodc"),
    role = NA_character_,
    match_type = c("label", "label"),
    definition = c("Count of spawners", "Fallback count term")
  )

  expect_no_error({
    ranked <- metasalmon:::`.score_and_rank_terms`(df, "variable", vocab, "spawner count")
    expect_equal(nrow(ranked), 2)
  })
})

# ============================================================================
# Phase 2 Tests: Ontology Preferences by Role
# ============================================================================

test_that("sources_for_role returns appropriate sources for each role", {
  expect_equal(sources_for_role("unit"), c("qudt", "nvs", "ols"))
  expect_equal(sources_for_role("entity"), c("smn", "gcdfo", "gbif", "worms", "bioportal", "ols"))
  expect_equal(
    sources_for_role("property"),
    c("smn", "gcdfo", "qudt", "nvs", "ols", "zooma")
  )
  expect_equal(sources_for_role("method"), c("smn", "gcdfo", "bioportal", "ols", "zooma"))
  expect_equal(sources_for_role("variable"), c("smn", "gcdfo", "nvs", "ols", "zooma"))
  expect_equal(sources_for_role("constraint"), c("smn", "gcdfo", "ols"))
  # sdp-0.3.0: modifiers are reviewed in smn's StatisticalModifierScheme, with
  # I-ADOPT and STATO reachable through OLS. gcdfo has no modifier vocabulary.
  expect_equal(sources_for_role("statistical_modifier"), c("smn", "ols"))
  # Default fallback
  expect_equal(sources_for_role(NA), c("smn", "gcdfo", "ols", "nvs"))
  expect_equal(sources_for_role(""), c("smn", "gcdfo", "ols", "nvs"))
})

test_that("find_terms uses QUDT SPARQL endpoint for units", {
  url_called <- NULL
  bindings <- list(
    list(uri = list(value = "http://qudt.org/vocab/unit/KiloGM"),
         label = list(value = "Kilogram"),
         definition = list(value = "SI unit of mass"))
  )
  fake <- list(results = list(bindings = bindings))

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- url
      fake
    },
    find_terms("kilogram", sources = "qudt")
  )

  expect_match(url_called, "qudt\\.org")
  expect_match(url_called, "sparql")
  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "qudt")
  expect_match(res$iri[[1]], "qudt\\.org")
})

test_that("find_terms searches QUDT quantity kinds for property roles", {
  url_called <- NULL
  fake <- list(results = list(bindings = list(
    list(
      uri = list(
        value = "http://qudt.org/vocab/quantitykind/Count"
      ),
      label = list(value = "Count"),
      definition = list(value = "A dimensionless count quantity.")
    )
  )))

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- utils::URLdecode(url)
      fake
    },
    find_terms(
      "count",
      role = "property",
      sources = "qudt",
      expand_query = FALSE
    )
  )

  expect_match(url_called, "qudt:QuantityKind", fixed = TRUE)
  expect_equal(res$match_type[[1]], "quantity_kind")
  expect_equal(
    res$iri[[1]],
    "http://qudt.org/vocab/quantitykind/Count"
  )
})

test_that("find_terms uses GBIF API for entity taxa", {
  url_called <- NULL
  fake <- list(
    usageKey = 5206141,
    scientificName = "Oncorhynchus kisutch (Walbaum, 1792)",
    canonicalName = "Oncorhynchus kisutch",
    rank = "SPECIES",
    kingdom = "Animalia",
    phylum = "Chordata",
    class = "Actinopterygii",
    order = "Salmoniformes",
    family = "Salmonidae"
  )

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- url
      fake
    },
    find_terms("Oncorhynchus kisutch", sources = "gbif")
  )

  expect_match(url_called, "api\\.gbif\\.org")
  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "gbif")
  expect_match(res$iri[[1]], "gbif\\.org/species")
  expect_match(res$definition[[1]], "Salmonidae")
})

test_that("find_terms uses WoRMS API for marine species", {
  url_called <- NULL
  fake <- data.frame(
    AphiaID = 291984,
    scientificname = "Oncorhynchus kisutch",
    rank = "Species",
    kingdom = "Animalia",
    phylum = "Chordata",
    class = "Actinopteri",
    order = "Salmoniformes",
    family = "Salmonidae",
    stringsAsFactors = FALSE
  )

  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = 30) {
      url_called <<- url
      fake
    },
    find_terms("Oncorhynchus kisutch", sources = "worms")
  )

  expect_match(url_called, "marinespecies\\.org")
  expect_gte(nrow(res), 1)
  expect_equal(res$source[[1]], "worms")
  expect_match(res$iri[[1]], "marinespecies\\.org")
})

test_that("score_and_rank_terms applies role-based ontology preferences", {
  vocab <- metasalmon:::`.iadopt_vocab`()
  df <- tibble::tibble(
    label = c("Generic unit", "QUDT kilogram", "NVS unit"),
    iri = c(
      "http://example.org/unit",
      "http://qudt.org/vocab/unit/KiloGM",
      "http://vocab.nerc.ac.uk/collection/P06/current/UPID/"
    ),
    source = c("ols", "qudt", "nvs"),
    ontology = c("generic", "qudt", "nvs"),
    role = "unit",
    match_type = "",
    definition = ""
  )

  ranked <- metasalmon:::`.score_and_rank_terms`(df, "unit", vocab)
  # QUDT should rank highest for unit role
  expect_equal(ranked$source[[1]], "qudt")
  expect_match(ranked$iri[[1]], "qudt\\.org")
})

test_that("score_and_rank_terms penalizes Wikidata as alignment-only", {
  vocab <- metasalmon:::`.iadopt_vocab`()
  df <- tibble::tibble(
    label = c("Salmon (Wikidata)", "Salmon (OLS)"),
    iri = c(
      "http://www.wikidata.org/entity/Q34134",
      "http://purl.obolibrary.org/obo/NCBITaxon_8030"
    ),
    source = c("ols", "ols"),
    ontology = c("wikidata", "ncbitaxon"),
    role = "entity",
    match_type = "",
    definition = ""
  )

  ranked <- metasalmon:::`.score_and_rank_terms`(df, "entity", vocab)
  # Wikidata should have alignment_only = TRUE
  wikidata_row <- which(grepl("wikidata", ranked$iri))
  expect_true(ranked$alignment_only[[wikidata_row]])
  # Non-Wikidata should rank higher
  expect_false(grepl("wikidata", ranked$iri[[1]]))
})

test_that("role_preferences loads ontology-preferences.csv", {
  prefs <- metasalmon:::`.role_preferences`()
  expect_s3_class(prefs, "tbl_df")
  expect_true("role" %in% names(prefs))
  expect_true("ontology" %in% names(prefs))
  expect_true("priority" %in% names(prefs))
  expect_true("alignment_only" %in% names(prefs))
  # Should have entries for key roles
  expect_true("unit" %in% prefs$role)
  expect_true("entity" %in% prefs$role)
  expect_true("property" %in% prefs$role)
})

test_that("QUDT is preferred for unit role", {
  prefs <- metasalmon:::`.role_preferences`()
  unit_prefs <- dplyr::filter(prefs, role == "unit")
  expect_true(nrow(unit_prefs) > 0)
  # QUDT should have priority 1
  qudt_pref <- dplyr::filter(unit_prefs, ontology == "qudt")
  expect_equal(qudt_pref$priority[[1]], 1)
})

test_that("Entity role preferences include ODO and taxon resolvers", {
  prefs <- metasalmon:::`.role_preferences`()
  entity_prefs <- dplyr::filter(prefs, role == "entity")
  smn_pref <- dplyr::filter(entity_prefs, ontology == "smn")
  expect_true(nrow(smn_pref) > 0)
  expect_equal(smn_pref$priority[[1]], 1)
  gcdfo_pref <- dplyr::filter(entity_prefs, ontology == "gcdfo")
  expect_true(nrow(gcdfo_pref) > 0)
  expect_equal(gcdfo_pref$priority[[1]], 2)
  odo_pref <- dplyr::filter(entity_prefs, ontology == "odo")
  expect_true(nrow(odo_pref) > 0)
  expect_true("gbif" %in% entity_prefs$ontology)
  expect_true("worms" %in% entity_prefs$ontology)
})

# ============================================================================
# Phase 4 Tests: Matching Quality Features
# ============================================================================

test_that("cross-source agreement boosts identical IRIs", {
  # Create mock results with same IRI from different sources
  mock_df <- tibble::tibble(
    label = c("temperature", "temperature", "salinity"),
    iri = c("http://example.org/temp", "http://example.org/temp", "http://example.org/sal"),
    source = c("ols", "nvs", "ols"),
    ontology = c("envo", "p01", "envo"),
    role = NA_character_,
    match_type = c("label", "label", "label"),
    definition = c("def1", "def2", "def3"),
    score = c(1.0, 1.0, 1.0)
  )

  result <- metasalmon:::.apply_cross_source_agreement(mock_df)

  # The IRI that appears in 2 sources should have higher agreement_sources
  temp_rows <- result[result$iri == "http://example.org/temp", ]
  sal_rows <- result[result$iri == "http://example.org/sal", ]

  expect_equal(temp_rows$agreement_sources[[1]], 2L)
  expect_equal(sal_rows$agreement_sources[[1]], 1L)

  # Score boost should be applied for IRI agreement (+0.5 per additional source)
  expect_gt(temp_rows$score[[1]], sal_rows$score[[1]])
})

test_that("cross-source agreement handles label-only matches", {
  # Create mock results with same label but different IRIs
  mock_df <- tibble::tibble(
    label = c("count", "count", "abundance"),
    iri = c("http://a.org/count", "http://b.org/count", "http://a.org/abund"),
    source = c("ols", "nvs", "ols"),
    ontology = c("ont1", "ont2", "ont1"),
    role = NA_character_,
    match_type = c("label", "label", "label"),
    definition = c("def1", "def2", "def3"),
    score = c(1.0, 1.0, 1.0)
  )

  result <- metasalmon:::.apply_cross_source_agreement(mock_df)

  # Both "count" rows should have label agreement = 2
  count_rows <- result[result$label == "count", ]
  expect_equal(count_rows$agreement_sources[[1]], 2L)
})

test_that("query expansion adds role-specific variants for units", {
  # Unit role should expand abbreviations
  expanded <- metasalmon:::.expand_query("kg", "unit")
  expect_true(length(expanded) >= 2)
  expect_true("kg" %in% expanded)
  expect_true("kilogram" %in% expanded)

  # Should add "unit" suffix if not present
  expanded2 <- metasalmon:::.expand_query("meter", "unit")
  expect_true("meter unit" %in% expanded2)
})

test_that("query expansion adds method suffix for method role", {
  expanded <- metasalmon:::.expand_query("visual survey", "method")
  expect_true("visual survey" %in% expanded)
  expect_true("visual survey method" %in% expanded)
})

test_that("query expansion extracts genus for entity role", {
  # Species name should also search genus

  expanded <- metasalmon:::.expand_query("Oncorhynchus kisutch", "entity")
  expect_true("Oncorhynchus kisutch" %in% expanded)
  expect_true("Oncorhynchus" %in% expanded)
})

test_that("query expansion adds hydrometric variants for variable/property roles", {
  level_expanded <- metasalmon:::.expand_query("water level", "variable")
  expect_true("stage height" %in% level_expanded)
  expect_true("gauge height" %in% level_expanded)
  expect_true("surface elevation" %in% level_expanded)

  discharge_expanded <- metasalmon:::.expand_query("water discharge", "variable")
  expect_true("discharge" %in% discharge_expanded)
  expect_true("riverine discharge" %in% discharge_expanded)
  expect_true("streamflow" %in% discharge_expanded)

  property_expanded <- metasalmon:::.expand_query("water discharge", "property")
  expect_true("water discharge measurement" %in% property_expanded)
})

test_that("query expansion returns original when role is NA", {
  expanded <- metasalmon:::.expand_query("salmon", NA)
  expect_equal(expanded, "salmon")
})

test_that("find_terms output includes score and agreement_sources columns", {
  # Test that empty results still have the expected columns
  result <- find_terms("", sources = "ols", expand_query = FALSE)
  expect_true("score" %in% names(result))
  expect_true("agreement_sources" %in% names(result))
})

test_that("score_and_rank_terms adds score and agreement columns", {
  # Create a mock result dataframe that simulates raw search output
  mock_df <- tibble::tibble(
    label = c("temperature", "temperature measurement"),
    iri = c("http://example.org/temp1", "http://example.org/temp2"),
    source = c("ols", "ols"),
    ontology = c("envo", "stato"),
    role = c(NA_character_, NA_character_),
    match_type = c("label", "label"),
    definition = c("def1", "def2"),
    zooma_confidence = c(NA_character_, NA_character_),
    zooma_annotator = c(NA_character_, NA_character_)
  )

  # Load vocab table
  vocab_tbl <- metasalmon:::.iadopt_vocab()

  # Run scoring
  result <- metasalmon:::.score_and_rank_terms(mock_df, NA_character_, vocab_tbl, "temperature")

  expect_true("score" %in% names(result))
  expect_true("agreement_sources" %in% names(result))
  expect_true(all(is.numeric(result$score)))
  expect_true(all(is.integer(result$agreement_sources)))
})

test_that("embedding rerank placeholder works when disabled", {
  mock_df <- tibble::tibble(
    label = "test",
    iri = "http://example.org/test",
    score = 1.0
  )

  # Should return unchanged when not enabled (no embedding_score column added)
  result <- metasalmon:::.apply_embedding_rerank(mock_df, "test query")
  expect_equal(nrow(result), 1)
  # When disabled, no column added
  expect_false("embedding_score" %in% names(result))
})

test_that("embedding_rerank_enabled checks env var", {
  # Default should be FALSE
  old_val <- Sys.getenv("METASALMON_EMBEDDING_RERANK", unset = NA)
  on.exit({
    if (is.na(old_val)) {
      Sys.unsetenv("METASALMON_EMBEDDING_RERANK")
    } else {
      Sys.setenv(METASALMON_EMBEDDING_RERANK = old_val)
    }
  })

  Sys.unsetenv("METASALMON_EMBEDDING_RERANK")
  expect_false(metasalmon:::.embedding_rerank_enabled())

  Sys.setenv(METASALMON_EMBEDDING_RERANK = "1")
  expect_true(metasalmon:::.embedding_rerank_enabled())
})

test_that("expand_query returns original for disabled expansion", {
  # Test the expand_query function directly
  expanded <- metasalmon:::.expand_query("test", NA)
  expect_equal(expanded, "test")
  expect_equal(length(expanded), 1)
})

# ==========================================================================
# Ranking fixture pack for regression safety
# ==========================================================================

.build_fixture_rank_df <- function(case) {
  candidate_df <- dplyr::bind_rows(case$candidates)

  for (col in c("candidate_id", "role_hints", "zooma_confidence", "zooma_annotator", "alignment_only", "agreement_sources")) {
    if (!col %in% names(candidate_df)) {
      candidate_df[[col]] <- switch(
        col,
        candidate_id = as.character(seq_len(nrow(candidate_df))),
        role_hints = NA_character_,
        zooma_confidence = NA_character_,
        zooma_annotator = NA_character_,
        alignment_only = FALSE,
        agreement_sources = as.integer(1L),
        candidate_df[[col]]
      )
    }
  }

  candidate_df$alignment_only <- as.logical(candidate_df$alignment_only)
  candidate_df$agreement_sources <- as.integer(candidate_df$agreement_sources)
  if (!"backend_score" %in% names(candidate_df)) {
    candidate_df$backend_score <- 0
  }
  candidate_df$backend_score <- as.numeric(candidate_df$backend_score)
  candidate_df$zooma_confidence <- as.character(candidate_df$zooma_confidence)
  candidate_df$zooma_annotator <- as.character(candidate_df$zooma_annotator)

  candidate_df
}

.test_expected_top <- function(ranked, expected, case_id) {
  expect_true(nrow(ranked) >= 1, info = paste("empty ranking", case_id))

  top <- ranked[1, , drop = FALSE]
  top_expected <- expected$top

  if (!is.null(top_expected$candidate_id)) {
    expect_equal(
      top$candidate_id[[1]],
      top_expected$candidate_id,
      info = paste("unexpected top candidate", case_id)
    )
  }
  if (!is.null(top_expected$source)) {
    expect_equal(top$source[[1]], top_expected$source, info = paste("unexpected top source", case_id))
  }
  if (!is.null(top_expected$match_type)) {
    expect_equal(top$match_type[[1]], top_expected$match_type, info = paste("unexpected top match type", case_id))
  }
  if (!is.null(top_expected$iri_contains)) {
    expect_true(
      grepl(top_expected$iri_contains, top$iri[[1]], fixed = TRUE),
      info = paste("unexpected top iri", case_id)
    )
  }

  if (!is.null(top_expected$disallow_top_sources)) {
    expect_false(
      top$source[[1]] %in% top_expected$disallow_top_sources,
      info = paste("disallowed top source present", case_id)
    )
  }

  if (!is.null(top_expected$disallow_top_matches)) {
    for (bad in top_expected$disallow_top_matches) {
      expect_false(
        grepl(bad, top$iri[[1]], fixed = TRUE),
        info = paste("disallowed top match present", case_id)
      )
    }
  }
}

.test_expected_order <- function(ranked, expected, case_id) {
  expected_order <- expected$expected_order
  if (is.null(expected_order)) {
    return(invisible(NULL))
  }

  ranked_ids <- ranked$candidate_id
  expect_true(length(ranked_ids) >= length(expected_order))

  for (i in seq_along(expected_order)) {
    expect_equal(
      ranked_ids[[i]],
      expected_order[[i]],
      info = paste("expected order mismatch", case_id, "position", i)
    )
  }
}

test_that("ranking fixtures keep top results deterministic", {
  fixtures <- jsonlite::fromJSON(
    testthat::test_path("fixtures", "semantic-ranking-fixtures.json"),
    simplifyDataFrame = FALSE
  )

  expect_true(length(fixtures) > 0)
  vocab <- metasalmon:::.iadopt_vocab()

  for (case in fixtures) {
    candidate_df <- .build_fixture_rank_df(case)

    ranked <- metasalmon:::.score_and_rank_terms(
      candidate_df,
      case$role,
      vocab,
      case$query
    )

    .test_expected_top(ranked, case$expected, case$case_id)
    .test_expected_order(ranked, case$expected, case$case_id)

    # Ensure deterministic top ordering and score numeric ordering behavior.
    if (!is.null(case$expected$min_margin) && nrow(ranked) > 1) {
      expect_gte(ranked$score[[1]] - ranked$score[[2]], case$expected$min_margin - 1e-8)
    }
  }
})

test_that("text-similarity rerank updates score when enabled", {
  old_enabled <- Sys.getenv("METASALMON_EMBEDDING_RERANK", unset = NA_character_)
  old_weight <- Sys.getenv("METASALMON_EMBEDDING_WEIGHT", unset = NA_character_)
  on.exit({
    if (is.na(old_enabled)) {
      Sys.unsetenv("METASALMON_EMBEDDING_RERANK")
    } else {
      Sys.setenv(METASALMON_EMBEDDING_RERANK = old_enabled)
    }
    if (is.na(old_weight)) {
      Sys.unsetenv("METASALMON_EMBEDDING_WEIGHT")
    } else {
      Sys.setenv(METASALMON_EMBEDDING_WEIGHT = old_weight)
    }
  }, add = TRUE)

  Sys.setenv(METASALMON_EMBEDDING_RERANK = "1", METASALMON_EMBEDDING_WEIGHT = "1.5")

  candidate_df <- tibble::tibble(
    candidate_id = c("salinity", "measurement"),
    label = c("Water salinity", "Random fish measurement"),
    iri = c("https://example.org/temp", "https://example.org/filler"),
    source = c("ols", "ols"),
    ontology = c("envo", "misc"),
    role = c(NA_character_, NA_character_),
    match_type = c("label", "label"),
    definition = c("Concentration of salt in water", "Unrelated fish-related text"),
    backend_score = c(1.0, 1.0),
    alignment_only = c(FALSE, FALSE),
    agreement_sources = c(1L, 1L)
  )
  vocab <- metasalmon:::.iadopt_vocab()

  ranked <- metasalmon:::.score_and_rank_terms(
    candidate_df,
    NA_character_,
    vocab,
    "water salinity"
  )

  expect_true("embedding_score" %in% names(ranked))
  expect_false(is.na(ranked$embedding_score[[1]]))
  expect_equal(ranked$label[[1]], "Water salinity")
})

test_that("embedding rerank only updates top_k candidates", {
  old_enabled <- Sys.getenv("METASALMON_EMBEDDING_RERANK", unset = NA_character_)
  on.exit({
    if (is.na(old_enabled)) {
      Sys.unsetenv("METASALMON_EMBEDDING_RERANK")
    } else {
      Sys.setenv(METASALMON_EMBEDDING_RERANK = old_enabled)
    }
  }, add = TRUE)

  Sys.setenv(METASALMON_EMBEDDING_RERANK = "1")

  n <- 200L
  candidate_df <- tibble::tibble(
    candidate_id = as.character(seq_len(n)),
    label = paste("candidate", seq_len(n)),
    iri = paste0("https://example.org/candidate-", seq_len(n)),
    source = rep(c("ols", "nvs", "gcdfo", "smn"), length.out = n),
    ontology = rep(c("ont1", "ont2", "ont3", "ont4"), length.out = n),
    role = rep(NA_character_, n),
    match_type = rep("label", n),
    definition = rep("This is a synthetic candidate for performance testing", n),
    backend_score = seq(0.1, 2, length.out = n),
    alignment_only = rep(FALSE, n),
    agreement_sources = rep(1L, n)
  )

  candidate_df$score <- candidate_df$backend_score
  res <- metasalmon:::.apply_embedding_rerank(candidate_df, "candidate 57", top_k = 20)

  expect_equal(nrow(res), n)
  expect_equal(sum(!is.na(res$embedding_score)), 20)
})

test_that("text-similarity score helpers are bounded and stable", {
  expect_gte(metasalmon:::.text_similarity_score("water temperature", "Water temperature", ""), 1)
  expect_equal(metasalmon:::.text_similarity_score("water temperature", "Fish", ""), 0)
  expect_true(
    metasalmon:::.text_similarity_score("water temperature", "Water temperature", "") <= 1,
    "similarity score should be normalized to 1"
  )
})

test_that("benchmark helper returns profile-level and per-case ranking metrics", {
  fixture_path <- testthat::test_path("fixtures", "semantic-ranking-fixtures.json")
  bench <- benchmark_term_ranking_fixtures(fixture_path = fixture_path)

  expect_true(is.list(bench))
  expect_true(all(c("summary", "per_case", "profiles") %in% names(bench)))
  expect_equal(class(bench), "metasalmon_ranking_benchmark")
  expect_equal(nrow(bench$summary), 1L)
  expect_gte(nrow(bench$per_case), 1L)
  expect_true(all(c("profile", "top1_accuracy") %in% names(bench$summary)))
  expect_true(all(c("top1_ok", "top_k_ok", "mrr", "top1_position") %in% names(bench$per_case)))
  expect_true(bench$summary$top1_accuracy[1] >= 0.6)
})

test_that("benchmark helper can compare ranking profiles and detect sensitivity", {
  fixture_path <- testthat::test_path("fixtures", "semantic-ranking-fixtures.json")

  profiles <- list(
    baseline = NULL,
    no_smn = list(base_source_weight = c(smn = -100), role_preferences_enabled = TRUE)
  )

  bench <- benchmark_term_ranking_fixtures(
    fixture_path = fixture_path,
    profiles = profiles,
    top_k = 2L
  )

  expect_equal(nrow(bench$summary), 2L)
  expect_setequal(bench$summary$profile, c("baseline", "no_smn"))

  baseline <- bench$summary$top1_accuracy[bench$summary$profile == "baseline"]
  no_smn <- bench$summary$top1_accuracy[bench$summary$profile == "no_smn"]
  expect_true(length(baseline) == 1L)
  expect_true(length(no_smn) == 1L)
  expect_true(no_smn <= baseline)

  no_smn_cases <- subset(bench$per_case, profile == "no_smn")
  expect_true(any(!no_smn_cases$top1_ok))
})

test_that("a resolved term index is reused without refetching or reparsing", {
  # The stamp check used to sit after the fetch and the parse, so every
  # find_terms() call paid 11 conditional GETs and a full reparse before it
  # could discover nothing had changed. The cache was real; it never prevented
  # any work.
  cache <- new.env(parent = emptyenv())
  calls <- 0L
  resolve <- function() {
    calls <<- calls + 1L
    tibble::tibble(iri = "http://example.org/1", label = "x")
  }

  first <- metasalmon:::.ms_cached_term_index(cache, refresh = FALSE, resolve)
  second <- metasalmon:::.ms_cached_term_index(cache, refresh = FALSE, resolve)

  expect_identical(calls, 1L)
  expect_identical(second, first)

  # `refresh = TRUE` is the escape hatch, and it must still re-resolve.
  metasalmon:::.ms_cached_term_index(cache, refresh = TRUE, resolve)
  expect_identical(calls, 2L)
})

test_that(".smn_term_index does not rebuild the module bundle on a second call", {
  if (length(ls(envir = .smn_index_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .smn_index_cache, all.names = TRUE), envir = .smn_index_cache)
  }
  on.exit(
    if (length(ls(envir = .smn_index_cache, all.names = TRUE)) > 0) {
      rm(list = ls(envir = .smn_index_cache, all.names = TRUE), envir = .smn_index_cache)
    },
    add = TRUE
  )

  builds <- 0L
  fake_bundle <- function(cache_dir) {
    builds <<- builds + 1L
    list(index = tibble::tibble(iri = "https://w3id.org/smn/x", label = "x"))
  }

  testthat::with_mocked_bindings(
    {
      metasalmon:::.smn_term_index()
      metasalmon:::.smn_term_index()
    },
    .smn_module_index_bundle = fake_bundle
  )

  expect_identical(builds, 1L)
})

test_that("METASALMON_CACHE is read at call time, not at build time", {
  # As a top-level binding this captured the *build* machine's environment, so
  # an installed package could never have the result cache enabled -- only
  # pkgload::load_all() saw the developer's own setting.
  withr::local_envvar(c(METASALMON_CACHE = "1"))
  expect_true(metasalmon:::.metasalmon_cache_enabled())

  withr::local_envvar(c(METASALMON_CACHE = ""))
  expect_false(metasalmon:::.metasalmon_cache_enabled())
})

test_that("an HTTP failure is not reported as a successful empty search", {
  # A failed lookup used to be indistinguishable from a successful empty one:
  # `.safe_json()` returned NULL for both, callers collapsed NULL into
  # `.empty_terms()`, and the diagnostic said `status = "success", count = 0`.
  # That is the input that drives `request_new_term` escalation, so an outage
  # manufactured ontology gaps.
  res <- with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = NA_real_) {
      metasalmon:::.ms_signal_search_failure(url, "HTTP 503")
      NULL
    },
    suppressWarnings(find_terms("water temperature", sources = "ols", expand_query = FALSE))
  )

  diagnostics <- attr(res, "diagnostics")
  expect_true(all(diagnostics$status == "http_error"))
  expect_false(any(diagnostics$status == "success"))
  expect_match(diagnostics$error[[1]], "HTTP 503")
  expect_equal(nrow(res), 0L)

  # And it warns, so a non-interactive run leaves a trace.
  expect_warning(
    with_mocked_bindings(
      .safe_json = function(url, headers = NULL, timeout_secs = NA_real_) {
        metasalmon:::.ms_signal_search_failure(url, "HTTP 503")
        NULL
      },
      find_terms("water temperature", sources = "ols", expand_query = FALSE)
    ),
    "did not answer"
  )
})

test_that("a degraded lookup is never cached", {
  # Caching an outage's empty result would freeze it for the session, so every
  # later column would inherit the same manufactured gap.
  withr::local_envvar(c(METASALMON_CACHE = "1"))
  if (length(ls(envir = .metasalmon_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache)
  }
  on.exit(
    if (length(ls(envir = .metasalmon_cache, all.names = TRUE)) > 0) {
      rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache)
    },
    add = TRUE
  )

  suppressWarnings(with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = NA_real_) {
      metasalmon:::.ms_signal_search_failure(url, "HTTP 503")
      NULL
    },
    find_terms("water temperature", sources = "ols", expand_query = FALSE)
  ))
  expect_length(ls(envir = .metasalmon_cache, all.names = TRUE), 0L)

  # A clean lookup still caches.
  with_mocked_bindings(
    .search_ols = function(query, role) metasalmon:::.empty_terms(role),
    find_terms("water temperature", sources = "ols", expand_query = FALSE)
  )
  expect_gt(length(ls(envir = .metasalmon_cache, all.names = TRUE)), 0L)
})

test_that("the result cache is keyed by the ranking configuration", {
  # The cache stores the *ranked* result, so a process that searches once and
  # then enables reranking would otherwise get the old ordering back. This was
  # unreachable while METASALMON_CACHE could never be enabled in an installed
  # package; fixing that made it reachable.
  withr::local_envvar(c(METASALMON_CACHE = "1", METASALMON_EMBEDDING_RERANK = "",
                        METASALMON_EMBEDDING_WEIGHT = "1"))
  if (length(ls(envir = .metasalmon_cache, all.names = TRUE)) > 0) {
    rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache)
  }
  on.exit(
    if (length(ls(envir = .metasalmon_cache, all.names = TRUE)) > 0) {
      rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache)
    },
    add = TRUE
  )

  searches <- 0L
  run <- function() {
    with_mocked_bindings(
      .search_ols = function(query, role) {
        searches <<- searches + 1L
        metasalmon:::.empty_terms(role)
      },
      find_terms("water temperature", sources = "ols", expand_query = FALSE)
    )
  }

  run()
  run()
  expect_identical(searches, 1L)

  # Changing a ranking setting must miss the cache, not reuse the old ranking.
  withr::local_envvar(c(METASALMON_EMBEDDING_WEIGHT = "2"))
  run()
  expect_identical(searches, 2L)

  withr::local_envvar(c(METASALMON_EMBEDDING_RERANK = "1"))
  run()
  expect_identical(searches, 3L)
})

test_that("the BioPortal key travels in a header, not the query string", {
  # In the URL it was written into request logs at both ends and printed
  # verbatim by the timeout warning, which quotes the URL.
  withr::local_envvar(c(BIOPORTAL_APIKEY = "SECRET-KEY-VALUE"))
  seen <- NULL
  with_mocked_bindings(
    .safe_json = function(url, headers = NULL, timeout_secs = NA_real_) {
      seen <<- list(url = url, headers = headers)
      NULL
    },
    metasalmon:::.search_bioportal("water temperature", role = "variable")
  )

  expect_false(grepl("SECRET-KEY-VALUE", seen$url, fixed = TRUE))
  expect_false(grepl("apikey=", seen$url, fixed = TRUE))
  expect_identical(unname(seen$headers[["Authorization"]]), "apikey token=SECRET-KEY-VALUE")

  # And a URL that does carry a key is redacted before it is displayed.
  expect_match(
    metasalmon:::.ms_redact_secrets("https://data.bioontology.org/search?q=x&apikey=SECRET"),
    "[REDACTED]",
    fixed = TRUE
  )
})

# A forked `parallel::mclapply()` worker that dies hands back NULL, and one
# whose error escapes `run_source()` hands back a `try-error`. Neither is a
# source result, and `find_terms()` read `$result` from each element without
# checking (backlog #57): the first silently dropped the source, leaving no
# diagnostic row, so an incomplete lookup was cached and read as complete; the
# second aborted the whole search. Both need the fork, so they skip on Windows,
# where `find_terms()` searches serially and there is no worker to fail.
# *Retires when:* `find_terms()` forks on Windows too, or stops forking at all.
worker_failure_search <- function(nvs_search, ...) {
  one_row <- function(src, role) {
    tibble::tibble(
      label = paste(src, "hit"),
      iri = paste0("https://example.org/", src, "/hit"),
      source = src,
      ontology = "demo",
      role = role,
      match_type = "label_exact",
      definition = paste("A", src, "term")
    )
  }
  warnings <- character()
  res <- withCallingHandlers(
    with_mocked_bindings(
      .safe_json = function(...) stop("no network call belongs in this test"),
      .search_ols = function(query, role) one_row("ols", role),
      .search_nvs = nvs_search,
      ...,
      find_terms(
        "spawner abundance",
        role = "variable",
        sources = c("ols", "nvs"),
        expand_query = FALSE
      )
    ),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  list(result = res, warnings = warnings)
}

test_that("a parallel search worker that dies is a source that did not answer", {
  skip_on_os("windows")
  withr::local_envvar(c(METASALMON_TERM_SEARCH_PARALLEL = "true", METASALMON_CACHE = "1"))
  rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache)
  withr::defer(rm(list = ls(envir = .metasalmon_cache, all.names = TRUE), envir = .metasalmon_cache))

  test_process <- Sys.getpid()
  out <- worker_failure_search(function(query, role) {
    # Kill only a forked worker. Run here, in the test process, it would mean
    # the branch under test was never taken, which the assertions below catch.
    if (Sys.getpid() == test_process) {
      stop("the nvs search ran in the test process")
    }
    tools::pskill(Sys.getpid(), tools::SIGKILL)
    Sys.sleep(5)
  })

  diagnostics <- attr(out$result, "diagnostics")
  expect_setequal(diagnostics$source, c("ols", "nvs"))
  nvs <- diagnostics[diagnostics$source == "nvs", , drop = FALSE]
  expect_identical(nvs$status, "error")
  expect_match(nvs$error, "parallel search worker failed", fixed = TRUE)
  expect_identical(.ms_search_failed_sources(diagnostics), "nvs")
  expect_true(any(grepl("did not answer", out$warnings, fixed = TRUE)))
  # The source that answered is kept, and the incomplete lookup is not cached.
  expect_identical(unique(out$result$source), "ols")
  expect_length(ls(envir = .metasalmon_cache, all.names = TRUE), 0L)
})

test_that("an error that escapes a parallel search worker is reported, not dereferenced", {
  skip_on_os("windows")
  withr::local_envvar(c(METASALMON_TERM_SEARCH_PARALLEL = "true", METASALMON_CACHE = ""))

  out <- worker_failure_search(
    function(query, role) stop("nvs exploded"),
    # `run_source()`'s own error handler is the only code between a source and
    # the worker's edge, so failing it is how an error gets past it.
    .ms_is_timeout_error = function(message) stop("the timeout classifier failed")
  )

  diagnostics <- attr(out$result, "diagnostics")
  nvs <- diagnostics[diagnostics$source == "nvs", , drop = FALSE]
  expect_identical(nvs$status, "error")
  expect_match(nvs$error, "parallel search worker failed", fixed = TRUE)
  expect_match(nvs$error, "the timeout classifier failed", fixed = TRUE)
  expect_identical(.ms_search_failed_sources(diagnostics), "nvs")
  expect_true(any(grepl("did not answer", out$warnings, fixed = TRUE)))
  expect_identical(unique(out$result$source), "ols")
})
