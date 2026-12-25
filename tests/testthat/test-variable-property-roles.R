# A measurement column's `term_iri` is the whole quantity and its `property_iri`
# is only the characteristic measured, so one IRI never fills both slots (Q9 in
# knowledge/questions.md, ruled 2026-12-23; hub item B-119).
#
# Both ontologies already say which is which, and these tests hold the package
# to it: a whole quantity descends from IAO's "measurement datum", and a
# characteristic does not. The gcdfo excerpt keeps the statements of the file
# published on 2026-12-23, after gcdfo pull request 95. Four status metrics there
# use a whole quantity as their `iadoptProperty`, and Brett ruled the same day
# that they keep it, so those four classes are properties too. A fifth still
# names gcdfo:SpawnerAbundance, which Q9 rules out (B-460).

gcdfo_excerpt <- function() {
  datum <- "http://purl.obolibrary.org/obo/IAO_0000109"
  g <- "https://w3id.org/gcdfo/salmon#"
  s <- "https://w3id.org/smn/"
  owl_class <- function(iri, label, parents = character(), definition = "") {
    subclass_of <- sprintf("<rdfs:subClassOf rdf:resource=\"%s\"/>", parents)
    paste0(
      "<owl:Class rdf:about=\"", iri, "\"><rdfs:label>", label, "</rdfs:label>",
      paste(subclass_of, collapse = ""),
      "<obo:IAO_0000115>", definition, "</obo:IAO_0000115></owl:Class>"
    )
  }
  metric <- function(id, label, property, definition = "") {
    paste0(
      "<owl:NamedIndividual rdf:about=\"", g, id, "\"><skos:prefLabel>", label, "</skos:prefLabel>",
      "<iadoptEntity rdf:resource=\"", g, "ConservationUnit\"/>",
      "<iadoptProperty rdf:resource=\"", property, "\"/>",
      "<obo:IAO_0000115>", definition, "</obo:IAO_0000115></owl:NamedIndividual>"
    )
  }
  xml2::read_xml(paste0(
    "<rdf:RDF xmlns=\"", g, "\" xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\"",
    " xmlns:rdfs=\"http://www.w3.org/2000/01/rdf-schema#\" xmlns:owl=\"http://www.w3.org/2002/07/owl#\"",
    " xmlns:skos=\"http://www.w3.org/2004/02/skos/core#\" xmlns:obo=\"http://purl.obolibrary.org/obo/\">",
    owl_class(datum, "measurement datum"),
    owl_class(paste0(s, "ObservedRateOrAbundance"), "Observed rate or abundance", datum),
    owl_class(paste0(s, "ExploitationRate"), "Exploitation rate", datum),
    owl_class(paste0(g, "SpawnerAbundance"), "Spawner abundance", paste0(s, "ObservedRateOrAbundance"),
              "The abundance (count) of adult salmon that reach spawning grounds."),
    owl_class(paste0(g, "SpawnerAbundanceTrend"), "Spawner abundance trend", paste0(s, "ObservedRateOrAbundance"),
              "A trend metric computed from spawner abundance over time using a defined trend method (e.g., slope over a specified window)."),
    owl_class(paste0(g, "SpawnerAbundanceChange"), "Spawner abundance change", paste0(s, "ObservedRateOrAbundance"),
              "A change metric (delta or percent change, as defined by the workflow) computed from spawner abundance values over time; in rapid-status workflows, percent change is quantified as a linear change in log-transformed abundance over the most recent three generations."),
    owl_class(paste0(g, "SpawnerAbundancePercentile"), "Spawner abundance percentile",
              paste0(s, "ObservedRateOrAbundance"), "The percentile rank of a spawner abundance value (annual or period-specific) against a defined historical reference distribution."),
    owl_class(paste0(g, "RelativeSpawnerAbundance"), "Relative spawner abundance",
              paste0(s, "ObservedRateOrAbundance"), "Spawner abundance expressed as a relative (dimensionless) abundance metric to a defined reference (commonly benchmarks), for within-series comparison; in rapid-status workflows, relative abundance is computed using the current generational average (geometric mean) divided by CU-specific lower and/or upper benchmarks."),
    owl_class(paste0(g, "RelativeSpawnerAbundanceTrend"), "Relative spawner abundance trend",
              paste0(g, "SpawnerAbundanceTrend"), "A trend computed from relative spawner abundance."),
    owl_class(paste0(g, "ObservedExploitationRate"), "Observed exploitation rate",
              c(paste0(s, "ExploitationRate"), paste0(s, "ObservedRateOrAbundance")),
              "An empirically estimated exploitation rate."),
    owl_class(paste0(g, "ConfidenceCategory"), "Confidence category", character(),
              "The level of confidence in a spawner abundance estimate."),
    owl_class(paste0(g, "WSPBiologicalStatusZone"), "WSP biological status zone", character(),
              "The biological status of a unit."),
    "<owl:ObjectProperty rdf:about=\"", g, "hasTargetOrLimitExploitationRate\">",
    "<rdfs:label>has target or limit exploitation rate</rdfs:label></owl:ObjectProperty>",
    metric("GenerationalAverageAbundance", "Generational average abundance", paste0(s, "Abundance")),
    metric("ProbabilityDeclineBelowLowerBenchmarkMetric", "Probability of decline below lower benchmark metric",
           paste0(g, "SpawnerAbundance")),
    metric("LongTermTrendMetric", "Long-term trend metric", paste0(g, "SpawnerAbundanceTrend"),
           "A long-term trend metric comparing the current generational average (geometric mean) spawner abundance to the long-term average (geometric mean) spawner abundance for an assessed time series."),
    metric("PercentChangeMetric", "Percent change metric", paste0(g, "SpawnerAbundanceChange"),
           "A short-term trend metric quantifying the percent (linear) change in spawner abundance over the most recent three generations."),
    metric("AbundancePercentileMetric", "Abundance percentile metric", paste0(g, "SpawnerAbundancePercentile"),
           "An abundance percentile metric giving the percentile rank of the current generational average spawner abundance relative to a historical reference distribution."),
    metric("BenchmarkRatioMetric", "Benchmark ratio metric", paste0(g, "RelativeSpawnerAbundance")),
    metric("AbsoluteAbundanceMetricStatus", "Absolute abundance metric status", paste0(g, "WSPBiologicalStatusZone")),
    "</rdf:RDF>"
  ))
}

gcdfo_index <- function() {
  .parse_salmon_rdfxml(gcdfo_excerpt(), iri_pattern = "^https?://w3id\\.org/gcdfo/salmon(#|$)")
}

smn_index <- function() {
  path <- withr::local_tempfile(fileext = ".ttl")
  writeLines(c(
    "@prefix smn: <https://w3id.org/smn/> .",
    "@prefix iao: <http://purl.obolibrary.org/obo/IAO_> .",
    "@prefix owl: <http://www.w3.org/2002/07/owl#> .",
    "@prefix rdfs: <http://www.w3.org/2000/01/rdf-schema#> .",
    "",
    "smn:Abundance a owl:Class ;", "  rdfs:label \"Abundance\"@en ;",
    "  rdfs:comment \"Use units, statistical modifiers, measurement context, and procedures to distinguish absolute counts, relative indices, estimates, expansions, and other representations.\"@en ;",
    "  rdfs:subClassOf smn:Characteristic .",
    "",
    "smn:ObservedRateOrAbundance a owl:Class ;", "  rdfs:label \"Observed rate or abundance\"@en ;",
    "  rdfs:subClassOf iao:0000109 .",
    "",
    "smn:CatchAbundance a owl:Class ;", "  rdfs:label \"Catch abundance\"@en ;",
    "  rdfs:subClassOf smn:ObservedRateOrAbundance .",
    "",
    "smn:catchYear a owl:DatatypeProperty ;", "  rdfs:label \"catch year\"@en .",
    "",
    "smn:forkLength a owl:Class ;", "  rdfs:label \"Fork length\"@en ;",
    "  rdfs:subClassOf smn:FishLength ."
  ), path)
  .parse_smn_ttl_modules(stats::setNames(path, "https://w3id.org/smn/modules/03-assessment-benchmarks"))
}

# The four classes the status metrics keep as their properties.
status_metric_properties <- c(
  "spawner abundance trend" = "gcdfo:SpawnerAbundanceTrend",
  "spawner abundance change" = "gcdfo:SpawnerAbundanceChange",
  "spawner abundance percentile" = "gcdfo:SpawnerAbundancePercentile",
  "relative spawner abundance" = "gcdfo:RelativeSpawnerAbundance"
)

search_iris <- function(query, role, sources) {
  local_mocked_bindings(
    .gcdfo_term_index = function(refresh = FALSE) gcdfo_index(),
    .smn_term_index = function(refresh = FALSE) smn_index()
  )
  res <- find_terms(query, role = role, sources = sources)
  sub("^https://w3id.org/smn/", "smn:", sub("^https://w3id.org/gcdfo/salmon#", "gcdfo:", res$iri))
}

test_that("a whole measured quantity in gcdfo is found as the variable and never as the property", {
  variable <- search_iris("spawner abundance", "variable", "gcdfo")
  property <- search_iris("spawner abundance", "property", "gcdfo")

  whole_quantities <- c("gcdfo:SpawnerAbundance", "gcdfo:RelativeSpawnerAbundanceTrend")
  expect_equal(variable[[1]], "gcdfo:SpawnerAbundance")
  expect_true(all(c(whole_quantities, status_metric_properties) %in% variable))
  # However many steps below the datum it sits, and for gcdfo:SpawnerAbundance
  # although a status metric names it as an `iadoptProperty`.
  expect_equal(intersect(property, whole_quantities), character())
})

test_that("the four classes the status metrics keep as properties can be a property", {
  index <- gcdfo_index()
  for (query in names(status_metric_properties)) {
    iri <- status_metric_properties[[query]]
    expect_true(iri %in% search_iris(query, "property", "gcdfo"), info = query)

    row <- index[index$iri == sub("^gcdfo:", "https://w3id.org/gcdfo/salmon#", iri), ]
    expect_equal(row$role_hints, "variable|property", info = query)
    for (role in c("variable", "property")) {
      expect_equal(nrow(.ms_validate_semantic_role_type(role, row)), 0L, info = paste(query, role))
    }
  }
})

test_that("those four do not take the property slot of a measurement column", {
  # Their labels hold the whole phrase "spawner abundance", so on their label
  # match they would outrank smn:Abundance for a spawner count, and each would
  # lead both slots for its own name. Q9: one IRI never fills both. Second place
  # matters too, because a shortlist of three is what a reviewer sees.
  both <- c("smn", "gcdfo")
  for (query in c("spawner abundance", "spawner count", "mean spawner count trend")) {
    expect_equal(search_iris(query, "property", both)[[1]], "smn:Abundance", info = query)
  }
  for (query in names(status_metric_properties)) {
    property <- search_iris(query, "property", both)
    expect_equal(property[1:2], c("smn:Abundance", status_metric_properties[[query]]), info = query)
    expect_equal(search_iris(query, "variable", both)[[1]], status_metric_properties[[query]], info = query)
  }
})

test_that("a status metric's own words lead with the property the metric keeps", {
  # These words do not ask for a count of fish, so smn:Abundance is not the
  # answer: the class that Brett ruled is the metric's property leads.
  metrics <- list(
    "trend" = c("gcdfo:LongTermTrendMetric", "gcdfo:SpawnerAbundanceTrend"),
    "percent change" = c("gcdfo:PercentChangeMetric", "gcdfo:SpawnerAbundanceChange"),
    "percent change metric" = c("gcdfo:PercentChangeMetric", "gcdfo:SpawnerAbundanceChange"),
    "percentile" = c("gcdfo:AbundancePercentileMetric", "gcdfo:SpawnerAbundancePercentile")
  )
  both <- c("smn", "gcdfo")
  for (query in names(metrics)) {
    expect_equal(search_iris(query, "variable", both)[[1]], metrics[[query]][[1]], info = query)
    expect_equal(search_iris(query, "property", both)[[1]], metrics[[query]][[2]], info = query)
  }
})

test_that("gcdfo's role hints name a whole measured quantity a variable", {
  index <- gcdfo_index()
  hints <- stats::setNames(index$role_hints, sub("^.*#", "", index$iri))

  expect_equal(hints[["SpawnerAbundance"]], "variable")
  expect_equal(hints[["RelativeSpawnerAbundanceTrend"]], "variable")
  # A term that is not a datum keeps the role gcdfo gives it.
  expect_equal(hints[["WSPBiologicalStatusZone"]], "property")
  expect_equal(hints[["LongTermTrendMetric"]], "variable")
  # And a term gcdfo gives no role still has none.
  expect_equal(hints[["ConfidenceCategory"]], "")

  # The role-type validator reads those hints. It refused the ruled term_iri
  # and accepted the same IRI as the property.
  spawners <- index[index$iri == "https://w3id.org/gcdfo/salmon#SpawnerAbundance", ]
  expect_equal(nrow(.ms_validate_semantic_role_type("variable", spawners)), 0L)
  expect_equal(.ms_validate_semantic_role_type("property", spawners)$code, "SEM_ROLE_TYPE_MISMATCH")
})

test_that("the property search keeps the terms that can be a property", {
  # The risk in this change is dropping a useful candidate without a word, so
  # what stays is pinned beside what goes: a term gcdfo types as a property,
  # and an untyped term that only the word match finds.
  expect_true("gcdfo:WSPBiologicalStatusZone" %in% search_iris("biological status", "property", "gcdfo"))
  expect_true("gcdfo:ConfidenceCategory" %in% search_iris("confidence", "property", "gcdfo"))
  expect_true("smn:Abundance" %in% search_iris("abundance", "property", "smn"))
  expect_equal(search_iris("fork length", "property", "smn")[[1]], "smn:forkLength")
})

test_that("smn's whole quantities are not properties either", {
  expect_equal(search_iris("catch abundance", "variable", "smn")[[1]], "smn:CatchAbundance")
  property <- search_iris("catch abundance", "property", "smn")
  expect_equal(property[[1]], "smn:Abundance")
  expect_false(any(c("smn:CatchAbundance", "smn:ObservedRateOrAbundance") %in% property))
})

test_that("smn read from the file at its root has the roles that its modules give", {
  # Hub item B-527. When the Turtle modules cannot be read, smn is read from
  # the RDF/XML at its root. `.parse_salmon_rdfxml()` read it, which takes a
  # role from the class tree and from gcdfo's I-ADOPT statements, and smn's
  # file has few of either: a length measurement had no role, so only the
  # property search found it. The statements are those of smn 0.0.5.
  s <- "https://w3id.org/smn/"
  owl_class <- function(id, label, parent) {
    sprintf(
      "<owl:Class rdf:about=\"%s%s\"><rdfs:subClassOf rdf:resource=\"%s\"/><rdfs:label xml:lang=\"en\">%s</rdfs:label></owl:Class>",
      s, id, parent, label
    )
  }
  root <- withr::local_tempfile(fileext = ".owl")
  writeLines(c(
    "<?xml version=\"1.0\"?>",
    "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\"",
    " xmlns:rdfs=\"http://www.w3.org/2000/01/rdf-schema#\" xmlns:owl=\"http://www.w3.org/2002/07/owl#\">",
    "<owl:Ontology rdf:about=\"https://w3id.org/smn\"/>",
    owl_class("Abundance", "Abundance", paste0(s, "Characteristic")),
    owl_class("ObservedRateOrAbundance", "Observed rate or abundance", "http://purl.obolibrary.org/obo/IAO_0000109"),
    owl_class("CatchAbundance", "Catch abundance", paste0(s, "ObservedRateOrAbundance")),
    owl_class("FishLength", "Fish length", paste0(s, "MorphologicalCharacteristic")),
    owl_class("FishLengthMeasurementType", "Fish length measurement type", paste0(s, "Measurement")),
    owl_class("TotalLengthMeasurement", "Total length measurement", paste0(s, "FishLengthMeasurementType")),
    "</rdf:RDF>"
  ), root)
  local_mocked_bindings(
    .smn_index_cache = new.env(parent = emptyenv()),
    # Every address answers with the root file. The Turtle modules then parse
    # to nothing, so smn is read from its RDF/XML.
    fetch_salmon_ontology = function(...) root
  )

  index <- .smn_term_index()
  expect_identical(index, .smn_release_index(xml2::read_xml(root)))
  hints <- stats::setNames(index$role_hints, sub(s, "", index$iri, fixed = TRUE))
  expect_equal(hints[["TotalLengthMeasurement"]], "variable|property")
  expect_equal(hints[["CatchAbundance"]], "variable")
  expect_equal(hints[["FishLength"]], "property")

  # What the help of `find_terms()` says of smn, on this path too.
  found <- function(query, role) {
    sub(s, "smn:", find_terms(query, role = role, sources = "smn", expand_query = FALSE)$iri, fixed = TRUE)
  }
  for (role in c("variable", "property")) {
    expect_equal(found("total length measurement", role)[[1]], "smn:TotalLengthMeasurement", info = role)
  }
  expect_equal(found("catch abundance", "variable")[[1]], "smn:CatchAbundance")
  expect_equal(found("catch abundance", "property")[[1]], "smn:Abundance")
  expect_false(any(c("smn:CatchAbundance", "smn:ObservedRateOrAbundance") %in% found("catch abundance", "property")))

  # The release reader reads the `smn/` form of an IRI, the only form that a
  # published smn file has. A file with terms in the `smn#` form only is no
  # index, and nothing is cached (hub item B-524).
  writeLines(gsub("https://w3id.org/smn/", "https://w3id.org/smn#", readLines(root), fixed = TRUE), root)
  cache <- new.env(parent = emptyenv())
  local_mocked_bindings(.smn_index_cache = cache)
  expect_error(.smn_term_index(), "holds no term that the smn reader reads", fixed = TRUE)
  expect_length(ls(cache, all.names = TRUE), 0L)
})

test_that("removing the whole quantities does not leave an ontology relation on top", {
  # The role-type validator refuses an OWL property in every slot. While the
  # whole quantities were in the list these sat below them.
  expect_false("gcdfo:hasTargetOrLimitExploitationRate" %in%
    search_iris("exploitation rate", "property", "gcdfo"))
  expect_false("smn:catchYear" %in% search_iris("catch", "property", "smn"))
})

test_that("a spawner count takes the two IRIs of the Q9 ruling, one in each slot", {
  both <- c("smn", "gcdfo")
  expect_equal(search_iris("spawner abundance", "variable", both)[[1]], "gcdfo:SpawnerAbundance")
  expect_equal(search_iris("spawner abundance", "property", both)[[1]], "smn:Abundance")
})
