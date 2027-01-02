# SSSOM mapping-set support -------------------------------------------------
#
# A Salmon Data Package may carry reviewed vocabulary alignments, but those
# alignments are not another representation of its variable decompositions.
# This module therefore implements a deliberately small, strict SSSOM 1.1
# profile: approved mapping sets go in; no mappings are inferred from semantic
# suggestions, dictionary literals, or component columns.

.ms_sssom_version <- "1.1"
.ms_sssom_manifest_version <- "1.0"

.ms_sssom_required_metadata <- c(
  "sssom_version",
  "mapping_set_id",
  "mapping_set_version",
  "license",
  "subject_source",
  "subject_source_version",
  "object_source",
  "object_source_version"
)

# The order of the MappingSet class's slots in the SSSOM schema, which is the
# order of the "Slots" table the canonical SSSOM/TSV format writes them in, so
# `curie_map` is second. Source: `classes: mapping set: slots:` in
# https://github.com/mapping-commons/sssom/blob/667d3c579d92ad2e1a480503625eeef1e6af8e6d/src/sssom_schema/schema/sssom_schema.yaml
# (`mappings` and `extension_definitions` are left out: the first is the TSV
# table, and this profile supports no extension slots). Hub B-350.
.ms_sssom_metadata_order <- c(
  "sssom_version",
  "curie_map",
  "mapping_set_id",
  "mapping_set_version",
  "mapping_set_source",
  "mapping_set_title",
  "mapping_set_description",
  "mapping_set_confidence",
  "creator_id",
  "creator_label",
  "license",
  "subject_type",
  "subject_source",
  "subject_source_version",
  "object_type",
  "object_source",
  "object_source_version",
  "predicate_type",
  "mapping_provider",
  "cardinality_scope",
  "mapping_tool",
  "mapping_tool_id",
  "mapping_tool_version",
  "mapping_date",
  "publication_date",
  "subject_match_field",
  "object_match_field",
  "subject_preprocessing",
  "object_preprocessing",
  "similarity_measure",
  "curation_rule",
  "curation_rule_text",
  "see_also",
  "issue_tracker",
  "other",
  "comment"
)

# The MappingSet slots the same schema marks `multivalued`. In memory each holds
# one string with its values joined by `|`, the encoding the reader gives a
# YAML sequence; the canonical writer turns it back into a block sequence.
.ms_sssom_multivalued_metadata <- c(
  "mapping_set_source",
  "creator_id",
  "creator_label",
  "cardinality_scope",
  "subject_match_field",
  "object_match_field",
  "subject_preprocessing",
  "object_preprocessing",
  "curation_rule",
  "curation_rule_text",
  "see_also"
)

# The Mapping slots whose schema range is `double`. The canonical format writes
# a floating point value "with up to three digits as needed after the decimal
# point, rounding the last digit to the nearest neighbour (rounding up if both
# neighbours are equidistant)".
.ms_sssom_double_columns <- c("confidence", "reviewer_agreement", "similarity_score")

# These are the mapping slots in the SSSOM 1.1 model. Rejecting unknown table
# columns is intentional: an extension field called, for example,
# `component_id` must not turn a mapping table into an undocumented
# decomposition table.
.ms_sssom_mapping_columns <- c(
  "record_id",
  "subject_id",
  "subject_label",
  "subject_category",
  "predicate_id",
  "predicate_label",
  "predicate_modifier",
  "object_id",
  "object_label",
  "object_category",
  "mapping_justification",
  "author_id",
  "author_label",
  "reviewer_id",
  "reviewer_label",
  "creator_id",
  "creator_label",
  "license",
  "subject_type",
  "subject_source",
  "subject_source_version",
  "object_type",
  "object_source",
  "object_source_version",
  "predicate_type",
  "mapping_provider",
  "mapping_source",
  "mapping_cardinality",
  "cardinality_scope",
  "mapping_tool",
  "mapping_tool_id",
  "mapping_tool_version",
  "mapping_date",
  "publication_date",
  "review_date",
  "confidence",
  "reviewer_agreement",
  "curation_rule",
  "curation_rule_text",
  "subject_match_field",
  "object_match_field",
  "match_string",
  "subject_preprocessing",
  "object_preprocessing",
  "similarity_score",
  "similarity_measure",
  "see_also",
  "issue_tracker_item",
  "other",
  "comment"
)

.ms_sssom_column_order <- c(
  "record_id",
  "subject_id",
  "subject_label",
  "subject_category",
  "predicate_id",
  "predicate_label",
  "predicate_modifier",
  "object_id",
  "object_label",
  "object_category",
  "mapping_justification",
  setdiff(
    .ms_sssom_mapping_columns,
    c(
      "record_id", "subject_id", "subject_label", "subject_category",
      "predicate_id", "predicate_label", "predicate_modifier", "object_id",
      "object_label", "object_category", "mapping_justification"
    )
  )
)

.ms_sssom_required_columns <- c(
  "subject_id",
  "predicate_id",
  "object_id",
  "mapping_justification"
)

.ms_sssom_justifications <- paste0(
  "semapv:",
  c(
    "AgentBasedMatching",
    "MappingReview",
    "ManualMappingCuration",
    "LogicalReasoning",
    "LexicalMatching",
    "CompositeMatching",
    "UnspecifiedMatching",
    "SemanticSimilarityThresholdMatching",
    "LexicalSimilarityThresholdMatching",
    "MappingChaining",
    "MappingInversion",
    "StructuralMatching",
    "InstanceBasedMatching",
    "BackgroundKnowledgeBasedMatching"
  )
)

.ms_sssom_cardinalities <- c("1:1", "1:n", "n:1", "n:n", "1:0", "0:1", "0:0")

# The SSSOM built-in prefixes, copied in order from the table in the
# specification's IRI prefixes section
# (https://mapping-commons.github.io/sssom/1.0/spec-intro/#iri-prefixes; the
# 1.1 draft at https://mapping-commons.github.io/sssom/dev/spec-intro/ has the
# same table). The model's Identifiers section says what they allow: "By
# exception, prefix names listed in the table found in the IRI prefixes section
# are considered 'built-in'. As such, they MAY be omitted from the curie_map. If
# they are not omitted, they MUST point to the same IRI prefixes as in the
# aforementioned table." So a set may use these without declaring them, and may
# not declare them with any other expansion. Every other prefix still has to be
# declared: SSSOM/TSV parsers "MUST reject a file with undeclared, non-built-in
# prefix names". The prefixes block of the SSSOM LinkML schema is a different
# list and is not this one: read on its master branch on 2026-09-24, it has
# `dcterms`, `pav` and `prov`, and not `owl`. Hub B-233.
.ms_sssom_builtin_prefixes <- c(
  owl = "http://www.w3.org/2002/07/owl#",
  rdf = "http://www.w3.org/1999/02/22-rdf-syntax-ns#",
  rdfs = "http://www.w3.org/2000/01/rdf-schema#",
  semapv = "https://w3id.org/semapv/vocab/",
  skos = "http://www.w3.org/2004/02/skos/core#",
  sssom = "https://w3id.org/sssom/",
  xsd = "http://www.w3.org/2001/XMLSchema#",
  linkml = "https://w3id.org/linkml/"
)

.ms_sssom_abort <- function(message, ..., .envir = parent.frame()) {
  cli::cli_abort(message, ..., .envir = .envir)
}

.ms_sssom_scalar <- function(value, name) {
  if (is.null(value) || length(value) != 1L || is.na(value[[1]])) {
    .ms_sssom_abort(
      "SSSOM metadata field {.field {name}} must contain one non-empty value."
    )
  }
  value <- trimws(as.character(value[[1]]))
  if (!nzchar(value)) {
    .ms_sssom_abort(
      "SSSOM metadata field {.field {name}} must contain one non-empty value."
    )
  }
  value
}

.ms_sssom_read_bytes <- function(path, label = "SSSOM mapping set") {
  if (!file.exists(path) || dir.exists(path)) {
    .ms_sssom_abort("{label} does not exist at {.file {path}}.")
  }

  size <- file.info(path)$size
  bytes <- readBin(path, what = "raw", n = size)
  if (length(bytes) == 0L) {
    .ms_sssom_abort("{label} at {.file {path}} is empty.")
  }
  if (length(bytes) >= 3L && identical(
    bytes[seq_len(3L)],
    as.raw(c(0xef, 0xbb, 0xbf))
  )) {
    .ms_sssom_abort("{label} at {.file {path}} must not contain a UTF-8 BOM.")
  }
  if (any(bytes == as.raw(0x0d))) {
    .ms_sssom_abort(
      "{label} at {.file {path}} must use LF line endings without carriage returns."
    )
  }
  if (any(bytes == as.raw(0x00))) {
    .ms_sssom_abort("{label} at {.file {path}} contains a NUL byte.")
  }
  if (!identical(bytes[[length(bytes)]], as.raw(0x0a))) {
    .ms_sssom_abort("{label} at {.file {path}} must end with an LF newline.")
  }

  text <- rawToChar(bytes)
  if (!isTRUE(base::validUTF8(text))) {
    .ms_sssom_abort("{label} at {.file {path}} is not valid UTF-8.")
  }
  # `rawToChar()` marks the text as native. Under LC_CTYPE=C that makes every
  # regex below match it byte by byte, so a multibyte character can neither be
  # matched as one nor kept apart from a bracket range of other bytes (hub
  # B-432). The bytes were just checked to be UTF-8, so say so.
  Encoding(text) <- "UTF-8"
  list(bytes = bytes, text = text)
}

.ms_sssom_split_tabs <- function(line) {
  # Appending a sentinel keeps a final empty TSV field, which base::strsplit()
  # otherwise drops.
  sentinel <- "\u001f"
  parts <- strsplit(paste0(line, sentinel), "\t", fixed = TRUE)[[1]]
  parts[[length(parts)]] <- sub(
    paste0(sentinel, "$"),
    "",
    parts[[length(parts)]]
  )
  parts
}

.ms_sssom_metadata_has_yaml_tag <- function(yaml_text) {
  # Retires when the YAML parser offers a native reject-explicit-tags mode
  # covering local, standard and verbatim tags while the public controls below
  # keep passing without this probe.
  if (!grepl("!", yaml_text, fixed = TRUE)) {
    return(FALSE)
  }

  # Give every possible tag token a private name in a disposable copy, then
  # let libyaml decide which names are actual node properties. Changing only
  # suffix characters or handle bangs leaves quotes and flow delimiters in
  # place; ordinary exclamation text cannot shift the parse boundaries.
  # Registering handlers for the private names also avoids built-in handlers
  # such as `str`, which run on implicit values that have no explicit tag.
  probe_lines <- strsplit(yaml_text, "\n", fixed = TRUE)[[1]]
  # A directive can rebind the primary `!` handle, so omit it only from the
  # disposable parse. The normal read below still sees the original bytes.
  probe_lines[grepl("^%TAG[[:space:]]", probe_lines)] <- ""
  probe <- paste(probe_lines, collapse = "\n")
  tag_token <- "!<[^>]*>|!+[^[:space:]\\[\\]{},\"\\\\]+|!"
  token_at_bang <- paste0("(?=(", tag_token, "))")
  locations <- gregexpr(token_at_bang, probe, perl = TRUE)[[1]]
  if (identical(locations[[1]], -1L)) {
    return(FALSE)
  }
  token_starts <- attr(locations, "capture.start")[, 1L]
  token_lengths <- attr(locations, "capture.length")[, 1L]
  chars <- strsplit(probe, "", fixed = TRUE)[[1]]
  for (candidate_id in seq_along(locations)) {
    position <- locations[[candidate_id]]
    if (chars[[position]] != "!") {
      next
    }
    token <- substr(
      probe,
      token_starts[[candidate_id]],
      token_starts[[candidate_id]] + token_lengths[[candidate_id]] - 1L
    )
    if (startsWith(token, "!<") && endsWith(token, ">") && nchar(token) > 3L) {
      chars[[position + 2L]] <- "x"
    } else if (grepl("!", substring(token, 2L), fixed = TRUE)) {
      # Convert a standard or custom handle to a local tag. Internal `!`
      # bytes in a literal are harmless and will never call the handler.
      bangs <- which(strsplit(token, "", fixed = TRUE)[[1]] == "!")[-1L]
      chars[position + bangs - 1L] <- "x"
    } else if (nchar(token) > 1L &&
               grepl("^[A-Za-z0-9]", substring(token, 2L))) {
      chars[[position + 1L]] <- "x"
    } else if (nchar(token) == 1L) {
      # A bare `!` is itself an explicit non-specific tag at node position.
      chars[[position]] <- "!x"
    }
  }
  probe <- paste(chars, collapse = "")
  private_locations <- gregexpr(token_at_bang, probe, perl = TRUE)[[1]]
  private_starts <- attr(private_locations, "capture.start")[, 1L]
  private_lengths <- attr(private_locations, "capture.length")[, 1L]
  private_names <- vapply(seq_along(private_locations), function(candidate_id) {
    token <- substr(
      probe,
      private_starts[[candidate_id]],
      private_starts[[candidate_id]] + private_lengths[[candidate_id]] - 1L
    )
    if (startsWith(token, "!<") && endsWith(token, ">")) {
      substring(token, 3L, nchar(token) - 1L)
    } else {
      substring(token, 2L)
    }
  }, character(1), USE.NAMES = FALSE)
  # libyaml percent-decodes tag suffixes before handing their names to R.
  # The handler keys must use those decoded names, including a verbatim URI.
  private_names <- utils::URLdecode(private_names)

  found <- FALSE
  handler <- function(value) {
    found <<- TRUE
    value
  }
  handlers <- stats::setNames(
    rep(list(handler), length(unique(private_names))),
    unique(private_names)
  )
  suppressWarnings(tryCatch(
    yaml::yaml.load(probe, handlers = handlers, eval.expr = FALSE),
    error = function(e) NULL
  ))
  found
}

# Every slot of the metadata block is text, and the block is written back, so
# a plain scalar has to come out of the reader as the characters its author
# typed: `mapping_set_version: 1.10` is version "1.10", and read as a number it
# was written back as 1.1 (hub B-475). These are the implicit types the `yaml`
# package converts to something other than their source text, in 2.2.0
# (DESCRIPTION's floor, read in its `r_parse.c`) and in 2.3.12 (measured). A
# handler receives the source text, so the identity function keeps it. A map
# key is a scalar too, so a prefix named `no` or `y` keeps its name.
#
# yaml decides the type from the start of a plain scalar when a character
# outside ASCII follows, so `No\u00ebl Dupont` is a `bool#no` and came back as
# FALSE. The handler receives the whole text, so such a value is kept too.
#
# `null` has its own handler, `.ms_sssom_yaml_null()`. `str`, the sexagesimal
# types and the timestamps are absent because yaml already returns their text.
# MAINTENANCE: add a type here when yaml starts to convert it; the reader test
# "plain scalars in SSSOM metadata keep their source text" fails when it does.
.ms_sssom_yaml_text_types <- c(
  "int", "int#hex", "int#oct", "int#na",
  "float#fix", "float#exp", "float#inf", "float#neginf", "float#nan", "float#na",
  "bool#yes", "bool#no", "bool#na",
  "str#na"
)

# The handler for yaml's `null` type. `~`, `null`, `Null`, `NULL` and an empty
# value are "no value", as before. They are marked and not returned as `NULL`,
# because a map key goes through this handler too: yaml takes the text of a
# marked key as its name, so a prefix named `null` keeps its name, where
# `NULL` gave an empty name and an R warning. Any other text that yaml calls
# null is a `null` word with a character outside ASCII after it
# (`~\u00e9tude`, `null\u00e9`), and is the text its author typed.
.ms_sssom_yaml_null <- function(text) {
  if (text %in% c("~", "null", "Null", "NULL", "")) {
    return(structure(text, class = "ms_sssom_yaml_null"))
  }
  text
}

# The text values of one metadata slot, as a character vector: one value for a
# scalar, one for each item of a list, none for "no value".
#
# The `seq` handler in `.ms_sssom_parse_metadata()` keeps a list as an R list,
# so each item still has the class of its type here. Two types need it:
# - "no value" (`.ms_sssom_yaml_null()`) is dropped, also as an item of a list.
# - yaml reads the plain scalar `<<` as its merge key, returns the text
#   "_yaml.merge_" for it, and accepts no handler for that type. It is turned
#   back into `<<`.
#   LEFT OPEN: yaml gives the same answer for `<<` with a character outside
#   ASCII after it (`<<\u00e9`), so the rest of that value is lost and it is
#   read as `<<`. Only quotes keep it, and the writer does not quote it:
#   `.ms_sssom_yaml_nonstring_patterns` has `^<<$` alone, and metasalmonpy
#   must write the same bytes. So a set with such a value does not read back
#   here as it was written. Retires when both writers quote a value that
#   starts with `<<`.
.ms_sssom_yaml_slot_values <- function(value) {
  rapply(
    list(value),
    function(item) {
      if (inherits(item, "ms_sssom_yaml_null")) {
        return(NULL)
      }
      if (inherits(item, "_yaml.merge_")) {
        return("<<")
      }
      as.character(item)
    },
    how = "unlist"
  )
}

# The first YAML map in the value of one metadata slot, described for the
# message of the caller, or `NULL` when the value holds no map. A slot other
# than `curie_map` holds text only, but YAML reads unquoted text with `: ` in
# it, or with `:` at its end, as a name and a value: `- DFO: Pacific Region`
# is a map with the name `DFO`. `.ms_sssom_yaml_slot_values()` then kept the
# value and lost the name with no message (hub item B-629), so the caller
# stops on a name found here.
#
# With `seq = identity` yaml returns a list as an unnamed R list and a map as
# a named one, so a non-empty list with names is a map, whatever its names
# and its values are. The search goes into each item in the order of the
# file, at any depth. An empty map (`{}`) has no name to report and is left
# to the "one non-empty value" check.
#
# The search is a loop with its own stack and does not call itself: a list
# nested some thousands deep is then read as before, where one R call for
# each level stopped with the base R error "node stack overflow". `lists`
# holds the list that is open at each depth, with the value in a list of one
# item at depth 1, and `at` holds the place of the next item to look at in
# each of them.
.ms_sssom_yaml_slot_map_name <- function(value) {
  lists <- list(list(value))
  at <- 1L
  depth <- 1L
  while (depth > 0L) {
    node <- lists[[depth]]
    index <- at[[depth]]
    # Each item of this list was looked at: go on in the list around it.
    if (index > length(node)) {
      depth <- depth - 1L
      next
    }
    at[[depth]] <- index + 1L
    item <- node[[index]]
    # A scalar, also one marked as "no value", is not a list and holds no
    # map. An empty list or map holds nothing.
    if (!is.list(item) || length(item) == 0L) {
      next
    }
    if (!is.null(names(item))) {
      return(.ms_sssom_yaml_map_name_report(item))
    }
    # A list without names: its items come next, before the items after it.
    depth <- depth + 1L
    lists[[depth]] <- item
    at[[depth]] <- 1L
  }
  NULL
}

# What the message says about one map in a text slot: `name`, the first name
# of the map, `example`, the quoted text that the author most likely meant,
# and `no_value`, whether nothing follows that name.
#
# The name is text from the file of another person and can be of any length
# and hold any character. So it is cut to `limit` characters, with `...` in
# place of the rest, and the example is made from the cut name. The example
# is quoted as the writer of this package quotes a value (the JSON string,
# which escapes each character below U+0020), and DEL and the C1 control
# characters (U+007F to U+009F) are escaped here in the same way, because a
# terminal obeys them and cli shows the example as it is.
#
# LEFT OPEN: the example is a guess, because YAML does not keep the text of
# the file. A name with "no value" after it is most often text with a colon
# at its end (`Smith:`), but `{Ann, Bob}`, `? Ann`, `{a:b}` and `Smith: ~`
# give the same map, so the caller gives that example as a condition. For a
# name that is itself a map or a list (`? {a: b}`) yaml gives a name made
# from its content. The read stops correctly in each of these forms.
.ms_sssom_yaml_map_name_report <- function(map, limit = 60L) {
  name <- names(map)[[1]]
  shown <- name
  if (nchar(name, type = "chars") > limit) {
    shown <- paste0(substr(name, 1L, limit), "...")
  }
  no_value <- inherits(map[[1]], "ms_sssom_yaml_null")
  example <- .ms_sssom_json_scalar(paste0(shown, if (no_value) ":" else ": ..."))
  for (code in 0x7f:0x9f) {
    example <- gsub(intToUtf8(code), sprintf("\\u%04x", code), example, fixed = TRUE)
  }
  list(name = shown, example = example, no_value = no_value)
}

.ms_sssom_parse_metadata <- function(comment_lines, path) {
  yaml_lines <- sub("^# ?", "", comment_lines)
  yaml_text <- paste(yaml_lines, collapse = "\n")
  if (.ms_sssom_metadata_has_yaml_tag(yaml_text)) {
    .ms_sssom_abort(
      "Embedded SSSOM metadata in {.file {path}} is not valid YAML: explicit YAML tags are not supported."
    )
  }
  text_handlers <- stats::setNames(
    rep(list(identity), length(.ms_sssom_yaml_text_types)),
    .ms_sssom_yaml_text_types
  )
  # `seq = identity` stops yaml from turning a list of scalars into one
  # character vector, which would drop the class of each item
  # (`.ms_sssom_yaml_slot_values()` reads it).
  handlers <- c(
    text_handlers,
    list(null = .ms_sssom_yaml_null, seq = identity)
  )
  metadata <- tryCatch(
    # Never evaluate `!expr`: this block is collaborator-authored and reached
    # by routine validation, and yaml's default follows `getOption("yaml.eval.expr")`
    # (Codex security review of #111).
    yaml::yaml.load(yaml_text, eval.expr = FALSE, handlers = handlers),
    error = function(error) {
      .ms_sssom_abort(
        "Embedded SSSOM metadata in {.file {path}} is not valid YAML: {conditionMessage(error)}"
      )
    }
  )
  if (!is.list(metadata) || is.null(names(metadata))) {
    .ms_sssom_abort(
      "Embedded SSSOM metadata in {.file {path}} must be a named YAML mapping."
    )
  }

  .ms_sssom_check_metadata_fields(names(metadata), path)

  for (name in setdiff(names(metadata), "curie_map")) {
    # A map in a text slot is refused before its values are read, because
    # reading them drops the name. `map$name` and `map$example` are text from
    # the file: they reach cli as interpolated values of a literal template,
    # never as a template, so braces in them are shown and not evaluated.
    map <- .ms_sssom_yaml_slot_map_name(metadata[[name]])
    if (!is.null(map)) {
      .ms_sssom_abort(c(
        "SSSOM metadata field {.field {name}} in {.file {path}} holds text only, but YAML read {.val {map$name}} as the name of a value.",
        "i" = "YAML reads text that has a colon and a space in it, or a colon at its end, as a name and a value.",
        # With no value after the name, YAML does not say which text the
        # file had, so the example is given as a condition.
        "i" = if (map$no_value) {
          "Put the whole text of the entry in quotes. If it was this name with a colon at its end, write {.code {map$example}}."
        } else {
          "Put the text in quotes, for example {.code {map$example}}."
        }
      ))
    }
    values <- .ms_sssom_yaml_slot_values(metadata[[name]])
    # Multivalued SSSOM/TSV metadata uses the same vertical-bar encoding as
    # propagated multivalued cells. A slot with no value at all, such as a
    # list whose only item is `~`, is refused as an empty value.
    value <- if (length(values) > 0L) paste(values, collapse = "|")
    metadata[[name]] <- .ms_sssom_scalar(value, name)
  }

  # A canonical writer leaves out every built-in and every unused prefix, so a
  # set that uses only built-in prefixes is written with no curie_map at all.
  # The slot is optional in the SSSOM model; an absent one is an empty map.
  # "No value" for the whole map is an absent map, and "no value" for one
  # prefix is an absent prefix, as before `.ms_sssom_yaml_null()` marked them.
  no_value <- function(value) inherits(value, "ms_sssom_yaml_null")
  if (is.null(metadata$curie_map) || no_value(metadata$curie_map)) {
    metadata["curie_map"] <- list(stats::setNames(list(), character()))
    return(metadata)
  }
  curie_map <- metadata$curie_map
  if (is.list(curie_map)) {
    curie_map <- curie_map[!vapply(curie_map, no_value, logical(1))]
  }
  metadata$curie_map <- .ms_sssom_curie_map(curie_map)
  metadata
}

# The fields of a metadata block: none that this profile does not support, and
# every required one. Shared by the file parser and the check of a set in
# memory, so a field means the same in both. `path` names the set.
.ms_sssom_check_metadata_fields <- function(fields, path) {
  unknown <- setdiff(fields, .ms_sssom_metadata_order)
  if (length(unknown) > 0L) {
    .ms_sssom_abort(
      "Embedded metadata in {.file {path}} contains unsupported SSSOM fields: {.field {unknown}}."
    )
  }

  missing <- setdiff(.ms_sssom_required_metadata, fields)
  if (length(missing) > 0L) {
    .ms_sssom_abort(
      "Embedded metadata in {.file {path}} is missing required fields: {.field {missing}}."
    )
  }
}

# A `curie_map` with one expansion for each prefix, as a list sorted by prefix
# name. Shared by the file parser and the check of a set in memory.
.ms_sssom_curie_map <- function(curie_map) {
  if (!is.list(curie_map) && !is.atomic(curie_map)) {
    .ms_sssom_abort("SSSOM metadata {.field curie_map} must be a prefix mapping.")
  }
  curie_map <- unlist(curie_map, use.names = TRUE)
  if (length(curie_map) == 0L || is.null(names(curie_map)) ||
      any(!nzchar(names(curie_map)))) {
    .ms_sssom_abort("SSSOM metadata {.field curie_map} must not be empty.")
  }
  if (anyDuplicated(names(curie_map))) {
    .ms_sssom_abort("SSSOM metadata {.field curie_map} contains duplicate prefixes.")
  }
  if (any(!grepl("^[A-Za-z_][A-Za-z0-9._-]*$", names(curie_map)))) {
    .ms_sssom_abort("SSSOM metadata {.field curie_map} contains an invalid prefix name.")
  }
  curie_map <- vapply(
    curie_map,
    function(value) trimws(as.character(value[[1]])),
    character(1)
  )
  if (any(!vapply(curie_map, .ms_sssom_is_absolute_uri, logical(1)))) {
    .ms_sssom_abort(
      "Every SSSOM {.field curie_map} expansion must be an absolute URI."
    )
  }
  as.list(curie_map[order(names(curie_map), method = "radix")])
}

# The SSSOM/TSV Quoting section: "SSSOM/TSV parsers MUST strip any enclosing
# double quotes and escaping double quotes". A cell is decoded only when it is
# a well-formed quoted value, opening and closing with `"` and with every inner
# `"` doubled. Anything else is kept byte for byte, so a cell an earlier writer
# of this package emitted with a bare `"` inside it reads as it always did.
# Quoted tabs and line breaks are not supported: the table is split on them
# first, and validation refuses them in a cell. Hub B-350.
.ms_sssom_unquote_cell <- function(value) {
  quoted <- !is.na(value) & nchar(value) >= 2L &
    startsWith(value, "\"") & endsWith(value, "\"")
  inner <- substr(value[quoted], 2L, nchar(value[quoted]) - 1L)
  well_formed <- !grepl("\"", gsub("\"\"", "", inner, fixed = TRUE), fixed = TRUE)
  decoded <- value[quoted]
  decoded[well_formed] <- gsub("\"\"", "\"", inner[well_formed], fixed = TRUE)
  value[quoted] <- decoded
  value
}

# The same for the columns of a mapping table.
.ms_sssom_check_table_columns <- function(header, path) {
  unknown <- setdiff(header, .ms_sssom_mapping_columns)
  if (length(unknown) > 0L) {
    .ms_sssom_abort(c(
      "SSSOM mapping table in {.file {path}} contains unsupported columns: {.field {unknown}}.",
      "i" = "Variable decomposition fields such as {.field component_id} belong in SDP semantic artifacts, not SSSOM."
    ))
  }
  missing <- setdiff(.ms_sssom_required_columns, header)
  if (length(missing) > 0L) {
    .ms_sssom_abort(
      "SSSOM mapping table in {.file {path}} is missing required columns: {.field {missing}}."
    )
  }
}

.ms_sssom_parse_table <- function(lines, header_index, path) {
  header <- .ms_sssom_split_tabs(lines[[header_index]])
  if (length(header) < 2L) {
    .ms_sssom_abort(
      "SSSOM mapping table in {.file {path}} must be tab-delimited."
    )
  }
  if (any(!nzchar(header)) || anyDuplicated(header)) {
    .ms_sssom_abort(
      "SSSOM mapping table in {.file {path}} has blank or duplicate column names."
    )
  }
  .ms_sssom_check_table_columns(header, path)

  data_lines <- if (header_index == length(lines)) {
    character()
  } else {
    lines[seq.int(header_index + 1L, length(lines))]
  }
  if (length(data_lines) > 0L && any(!nzchar(data_lines))) {
    .ms_sssom_abort("SSSOM mapping table in {.file {path}} contains a blank row.")
  }
  if (length(data_lines) > 0L && any(startsWith(data_lines, "#"))) {
    .ms_sssom_abort(
      "SSSOM comments are only allowed in embedded metadata before the TSV header."
    )
  }

  if (length(data_lines) == 0L) {
    mappings <- stats::setNames(
      replicate(length(header), character(), simplify = FALSE),
      header
    )
    return(tibble::as_tibble(mappings))
  }

  rows <- lapply(data_lines, .ms_sssom_split_tabs)
  widths <- vapply(rows, length, integer(1))
  if (any(widths != length(header))) {
    .ms_sssom_abort(
      "Every row in the SSSOM mapping table at {.file {path}} must contain {length(header) - 1L} tab delimiters."
    )
  }
  matrix <- matrix(
    .ms_sssom_unquote_cell(unlist(rows, use.names = FALSE)),
    nrow = length(rows),
    byrow = TRUE,
    dimnames = list(NULL, header)
  )
  tibble::as_tibble(as.data.frame(matrix, stringsAsFactors = FALSE))
}

.ms_sssom_is_absolute_uri <- function(value) {
  # Shared predicate, not a local regex: `R/iri-predicates.R` owns the shape and
  # the engine choice. Behaviour here is unchanged -- it already ran under TRE.
  length(value) == 1L &&
    !is.na(value) &&
    .ms_absolute_iri_shape(value)
}

.ms_sssom_is_unambiguous_uri <- function(value) {
  # A colon alone is ambiguous between an RFC 3986 scheme and a CURIE prefix.
  # Treat network URLs and these common non-hierarchical URI schemes as URIs;
  # all other `prefix:reference` values must use a prefix curie_map declares or
  # an SSSOM built-in one. Vectorized over `value`.
  grepl(paste0("^[A-Za-z][A-Za-z0-9+.-]*://[^", .ms_iri_space_class, "]+$"), value) |
    grepl(paste0("^(urn|mailto|doi|tag|data):[^", .ms_iri_space_class, "]+$"), value)
}

# The shape of a compact CURIE: a prefix name, a colon and a reference with no
# whitespace. Vectorized over `value`. One definition, so that the check of a
# reference and its expansion cannot disagree about what a CURIE is.
.ms_sssom_is_curie_shape <- function(value) {
  grepl(paste0("^[A-Za-z_][A-Za-z0-9._-]*:[^", .ms_iri_space_class, "]+$"), value)
}

.ms_sssom_validate_reference <- function(value, curie_map, field, row = NULL) {
  where <- if (is.null(row)) "" else paste0(" in row ", row)
  # The class comes from `R/iri-predicates.R`, so this rejects the same
  # non-ASCII whitespace as the shared predicate in a C or a UTF-8 locale.
  if (!nzchar(value) || grepl(paste0("[", .ms_iri_space_class, "]"), value)) {
    .ms_sssom_abort(
      "SSSOM {.field {field}}{where} must be an absolute URI or compact CURIE."
    )
  }
  if (.ms_sssom_is_unambiguous_uri(value)) {
    return(invisible(TRUE))
  }
  if (!.ms_sssom_is_curie_shape(value)) {
    .ms_sssom_abort(
      "SSSOM {.field {field}}{where} must be an absolute URI or compact CURIE."
    )
  }
  prefix <- sub(":.*$", "", value)
  if (!prefix %in% c(names(curie_map), names(.ms_sssom_builtin_prefixes))) {
    .ms_sssom_abort(
      "SSSOM {.field {field}}{where} uses unknown CURIE prefix {.val {prefix}}."
    )
  }
  invisible(TRUE)
}

# The address that each of `values` stands for in a mapping set with this
# `curie_map` (hub item B-554). One row for each value, in the order given:
#
#   address    the value itself where it is an address, the address that the
#              set gives a CURIE, or NA where the set gives it none
#   prefix     the prefix of a CURIE that was expanded, or NA
#   expansion  the address that the set gives that prefix, or NA
#
# What is an address and what is a CURIE is decided as
# `.ms_sssom_validate_reference()` decides it: a value for which
# `.ms_sssom_is_unambiguous_uri()` is TRUE is never expanded, so `urn:x` stays
# an address in a set that declares a prefix `urn`. A prefix that the set does
# not declare has its built-in address. A prefix is looked up by its whole
# name, with `match()`: `$` and `[[` with `exact = FALSE` also answer for the
# start of a name. Expansion is the declared address and then the rest of the
# value, with nothing changed in either.
.ms_sssom_expand_references <- function(values, curie_map) {
  values <- as.character(values)
  # `match()` returns the first place of a name, so a prefix that the set
  # declares is read from the set.
  prefixes <- c(unlist(curie_map), .ms_sssom_builtin_prefixes)
  is_address <- .ms_sssom_is_unambiguous_uri(values)
  prefix <- sub(":.*$", "", values)
  at <- match(prefix, names(prefixes))
  expanded <- !is_address & !is.na(at) & .ms_sssom_is_curie_shape(values)
  expansion <- as.character(prefixes)[at]
  tibble::tibble(
    address = dplyr::case_when(
      is_address ~ values,
      expanded ~ paste0(expansion, substring(values, nchar(prefix) + 2L))
    ),
    prefix = dplyr::if_else(expanded, prefix, NA_character_),
    expansion = dplyr::if_else(expanded, expansion, NA_character_)
  )
}

# A curie_map may declare a built-in prefix only with its built-in expansion.
# Checked entry by entry rather than by name, so a second entry for the same
# prefix in an in-memory set cannot hide behind a correct first one; the file
# parser already refuses duplicate prefixes. Values are trimmed as the file
# parser trims them.
.ms_sssom_validate_builtin_prefixes <- function(curie_map, path) {
  declared <- names(curie_map)
  for (index in which(declared %in% names(.ms_sssom_builtin_prefixes))) {
    prefix <- declared[[index]]
    value <- curie_map[[index]]
    expansion <- if (length(value) == 1L && !is.na(value)) {
      trimws(as.character(value))
    } else {
      NA_character_
    }
    expected <- .ms_sssom_builtin_prefixes[[prefix]]
    if (!identical(expansion, expected)) {
      .ms_sssom_abort(c(
        "SSSOM {.field curie_map} in {.file {path}} redefines built-in prefix {.val {prefix}} as {.val {expansion}}.",
        "i" = "The SSSOM specification fixes {.val {prefix}} to {.val {expected}}; declare it with that expansion or leave it out."
      ))
    }
  }
  invisible(TRUE)
}

.ms_sssom_validate_metadata <- function(metadata, path) {
  if (!identical(metadata$sssom_version, .ms_sssom_version)) {
    .ms_sssom_abort(
      "SSSOM metadata in {.file {path}} must declare {.field sssom_version}: {.val 1.1}."
    )
  }
  for (field in c("mapping_set_id", "license")) {
    if (!.ms_sssom_is_absolute_uri(metadata[[field]])) {
      .ms_sssom_abort(
        "SSSOM metadata {.field {field}} in {.file {path}} must be an absolute URI."
      )
    }
  }
  # The curie_map itself is checked before any CURIE is looked up in it.
  .ms_sssom_validate_builtin_prefixes(metadata$curie_map, path)
  for (field in c("subject_source", "object_source")) {
    .ms_sssom_validate_reference(
      metadata[[field]],
      metadata$curie_map,
      field
    )
  }
  for (field in intersect(c("subject_type", "object_type"), names(metadata))) {
    if (grepl("literal", metadata[[field]], ignore.case = TRUE)) {
      .ms_sssom_abort(
        "SSSOM {.field {field}} cannot declare a raw literal assignment in this SDP profile."
      )
    }
  }
  if (!is.null(metadata$predicate_type)) {
    .ms_sssom_validate_predicate_type(metadata$predicate_type)
  }
  invisible(TRUE)
}

# SSSOM 1.1's entity_type_enum, excluding the two values whose descriptions
# explicitly forbid use in predicate_type: rdfs literal and composed entity
# expression. Source snapshot, checked 2026-10-01:
# https://github.com/mapping-commons/sssom/blob/667d3c579d92ad2e1a480503625eeef1e6af8e6d/src/sssom_schema/schema/sssom_schema.yaml
# Update this set when this profile adopts a schema with a changed enum.
.ms_sssom_predicate_types <- c(
  "owl class", "owl object property", "owl data property",
  "owl annotation property", "owl named individual", "skos concept",
  "rdfs resource", "rdfs class", "rdfs datatype", "rdf property"
)

.ms_sssom_validate_predicate_type <- function(value, row = NULL) {
  # Optional empty slots remain empty; a supplied value must name the enum.
  if (!is.na(value) && nzchar(value) && !value %in% .ms_sssom_predicate_types) {
    where <- if (is.null(row)) "" else paste0(" in row ", row)
    .ms_sssom_abort(
      "SSSOM predicate_type{where} must be an allowed SSSOM entity_type_enum value."
    )
  }
  invisible(TRUE)
}

# SSSOM 1.1's predicate_modifier_enum: `Not`, which negates the predicate
# ("subject_id is not a predicate_id match to object_id"), is its only
# permissible value. Same schema snapshot as the predicate types above. A `Not`
# row records a reviewed non-match: it is never a positive mapping. Hub B-450.
.ms_sssom_predicate_modifiers <- "Not"

# TRUE for each row whose predicate_modifier negates it. A missing column or a
# missing value is no modifier, as for the other optional slots. Every value of
# the enum negates, so membership is the test.
.ms_sssom_negated_rows <- function(mappings) {
  if (!"predicate_modifier" %in% names(mappings)) {
    return(rep(FALSE, nrow(mappings)))
  }
  modifier <- mappings$predicate_modifier
  !is.na(modifier) & modifier %in% .ms_sssom_predicate_modifiers
}

.ms_sssom_validate_predicate_modifier <- function(mappings) {
  if (!"predicate_modifier" %in% names(mappings)) {
    return(invisible(TRUE))
  }
  modifier <- mappings$predicate_modifier
  invalid <- which(!is.na(modifier) & nzchar(modifier) &
    !modifier %in% .ms_sssom_predicate_modifiers)
  if (length(invalid) > 0L) {
    row <- invalid[[1]]
    .ms_sssom_abort(
      "SSSOM predicate_modifier in row {row} must be empty or {.val Not}, the only value of the SSSOM predicate_modifier_enum."
    )
  }
  invisible(TRUE)
}

.ms_sssom_validate_negated_gaps <- function(mappings) {
  # "The meaning of the NOT predicate modifier in a mapping that refers to
  # `sssom:NoTermFound` is unspecified" (spec-model.md, "Representing unmapped
  # entities", at 667d3c5), so this strict profile refuses it.
  negated_gap <- which(.ms_sssom_negated_rows(mappings) &
    (mappings$subject_id == "sssom:NoTermFound" |
      mappings$object_id == "sssom:NoTermFound"))
  if (length(negated_gap) > 0L) {
    row <- negated_gap[[1]]
    .ms_sssom_abort(
      "SSSOM predicate_modifier {.val Not} in row {row} cannot negate a {.val sssom:NoTermFound} mapping; the SSSOM specification leaves that meaning unspecified."
    )
  }
  invisible(TRUE)
}

.ms_sssom_reference_columns <- c(
  "record_id",
  "subject_id",
  "predicate_id",
  "object_id",
  "mapping_justification",
  "author_id",
  "reviewer_id",
  "creator_id",
  "license",
  "subject_source",
  "object_source",
  "mapping_provider",
  "mapping_source",
  "mapping_tool_id",
  "curation_rule",
  "subject_match_field",
  "object_match_field",
  "see_also",
  "issue_tracker_item"
)

.ms_sssom_validate_mappings <- function(mappings, metadata, path) {
  for (field in .ms_sssom_required_columns) {
    blank <- is.na(mappings[[field]]) | !nzchar(trimws(mappings[[field]]))
    if (any(blank)) {
      .ms_sssom_abort(
        "SSSOM required column {.field {field}} contains a blank value in {.file {path}}."
      )
    }
  }

  for (field in intersect(c("subject_type", "object_type"), names(mappings))) {
    literal <- !is.na(mappings[[field]]) &
      grepl("literal", mappings[[field]], ignore.case = TRUE)
    if (any(literal)) {
      .ms_sssom_abort(
        "SSSOM {.field {field}} cannot declare raw literal assignments in this SDP profile."
      )
    }
  }

  if ("predicate_type" %in% names(mappings)) {
    for (row in seq_len(nrow(mappings))) {
      .ms_sssom_validate_predicate_type(mappings$predicate_type[[row]], row)
    }
  }
  .ms_sssom_validate_predicate_modifier(mappings)

  # Tabs and newlines are structural in embedded TSV. The parser has already
  # split tabs, while this catches other controls before deterministic writing.
  for (field in names(mappings)) {
    values <- mappings[[field]]
    if (any(grepl("[\t\r\n]", values))) {
      .ms_sssom_abort(
        "SSSOM column {.field {field}} contains a forbidden control character."
      )
    }
  }

  for (field in intersect(.ms_sssom_reference_columns, names(mappings))) {
    values <- mappings[[field]]
    for (row in which(!is.na(values) & nzchar(values))) {
      for (value in strsplit(values[[row]], "|", fixed = TRUE)[[1]]) {
        .ms_sssom_validate_reference(
          value,
          metadata$curie_map,
          field,
          row
        )
      }
    }
  }

  misplaced_no_term <- vapply(
    setdiff(names(mappings), c("subject_id", "object_id")),
    function(field) {
      any(vapply(
        mappings[[field]],
        function(value) {
          if (is.na(value) || !nzchar(value)) {
            return(FALSE)
          }
          "sssom:NoTermFound" %in%
            strsplit(value, "|", fixed = TRUE)[[1]]
        },
        logical(1)
      ))
    },
    logical(1)
  )
  if (any(misplaced_no_term)) {
    .ms_sssom_abort(
      "{.val sssom:NoTermFound} is only valid in {.field subject_id} or {.field object_id}."
    )
  }
  .ms_sssom_validate_negated_gaps(mappings)

  invalid_justification <- !mappings$mapping_justification %in%
    .ms_sssom_justifications
  if (any(invalid_justification)) {
    .ms_sssom_abort(
      "SSSOM {.field mapping_justification} must use a SSSOM 1.1 SEMAPV justification."
    )
  }

  if ("mapping_cardinality" %in% names(mappings)) {
    present <- nzchar(mappings$mapping_cardinality)
    if (any(present & !mappings$mapping_cardinality %in% .ms_sssom_cardinalities)) {
      .ms_sssom_abort("SSSOM {.field mapping_cardinality} contains an invalid value.")
    }
  } else {
    mappings$mapping_cardinality <- ""
  }

  subject_gap <- mappings$subject_id == "sssom:NoTermFound"
  object_gap <- mappings$object_id == "sssom:NoTermFound"
  expected_cardinality <- rep(NA_character_, nrow(mappings))
  expected_cardinality[!subject_gap & object_gap] <- "1:0"
  expected_cardinality[subject_gap & !object_gap] <- "0:1"
  expected_cardinality[subject_gap & object_gap] <- "0:0"
  gaps <- subject_gap | object_gap
  if (any(gaps & mappings$mapping_cardinality != expected_cardinality)) {
    .ms_sssom_abort(
      "Mappings using {.val sssom:NoTermFound} must use the corresponding {.field mapping_cardinality} value (including {.val 1:0} for an object gap)."
    )
  }
  if (any(!gaps & mappings$mapping_cardinality %in% c("1:0", "0:1", "0:0"))) {
    .ms_sssom_abort(
      "SSSOM zero-cardinality mappings must use {.val sssom:NoTermFound}."
    )
  }
  if (any(object_gap) && !nzchar(metadata$object_source)) {
    .ms_sssom_abort(
      "A {.val sssom:NoTermFound} object requires {.field object_source}."
    )
  }
  if (any(subject_gap) && !nzchar(metadata$subject_source)) {
    .ms_sssom_abort(
      "A {.val sssom:NoTermFound} subject requires {.field subject_source}."
    )
  }

  # Metadata source and version values propagate to every row. A row-level
  # source override, however, needs its own version because the mapping-set
  # version cannot describe a different vocabulary release.
  effective_object_source <- rep(metadata$object_source, nrow(mappings))
  effective_object_version <- rep(
    metadata$object_source_version,
    nrow(mappings)
  )
  if ("object_source" %in% names(mappings)) {
    row_source <- mappings$object_source
    overrides <- !is.na(row_source) & nzchar(row_source)
    effective_object_source[overrides] <- row_source[overrides]
    changed_source <- overrides & row_source != metadata$object_source
    effective_object_version[changed_source] <- ""
  }
  if ("object_source_version" %in% names(mappings)) {
    row_version <- mappings$object_source_version
    overrides <- !is.na(row_version) & nzchar(row_version)
    effective_object_version[overrides] <- row_version[overrides]
  }
  if (any(object_gap &
      (!nzchar(effective_object_source) | !nzchar(effective_object_version)))) {
    .ms_sssom_abort(
      "A {.val sssom:NoTermFound} object requires an effective {.field object_source} and {.field object_source_version}."
    )
  }

  # A 1:0 row asserts that the subject has no term in the target source. It is
  # contradictory to carry a positive mapping for that subject and target
  # source in the same mapping set, even when the two rows use different SKOS
  # predicates. A negated row is not a positive mapping: "A is not a match to
  # B" agrees with "A has no term in B's source" (hub B-450).
  negated <- .ms_sssom_negated_rows(mappings)
  positive <- !object_gap & !negated
  scope_key <- paste(
    mappings$subject_id,
    effective_object_source,
    effective_object_version,
    sep = "\u001f"
  )
  if (length(intersect(scope_key[object_gap], scope_key[positive])) > 0L) {
    .ms_sssom_abort(
      "A subject/object-source scope cannot contain both a positive mapping and {.val sssom:NoTermFound}; the records contradict each other."
    )
  }

  # A mapping is a "subject-predicate-object-predicate modifier quadruple" (the
  # SSSOM schema's `derived_from` description), so the same quadruple twice is
  # a duplicate, and one subject/predicate/object both asserted and negated is
  # a contradiction rather than a duplicate (hub B-450).
  triple <- paste(
    mappings$subject_id,
    mappings$predicate_id,
    mappings$object_id,
    sep = "\u001f"
  )
  if (anyDuplicated(paste(triple, negated, sep = "\u001f"))) {
    .ms_sssom_abort(
      "SSSOM mapping set at {.file {path}} contains a duplicate subject/predicate/object mapping."
    )
  }
  if (length(intersect(triple[negated], triple[!negated])) > 0L) {
    .ms_sssom_abort(
      "SSSOM mapping set at {.file {path}} both asserts and negates one subject/predicate/object mapping; the records contradict each other."
    )
  }
  invisible(TRUE)
}

.ms_sssom_validate_mapping_set <- function(
    mapping_set,
    path = mapping_set$path %||% "<in-memory mapping set>") {
  .ms_sssom_validate_metadata(mapping_set$metadata, path)
  .ms_sssom_validate_mappings(
    mapping_set$mappings,
    mapping_set$metadata,
    path
  )
  invisible(TRUE)
}

#' Read a reviewed SSSOM mapping set
#'
#' Reads the SSSOM 1.1 embedded-TSV serialization used by Salmon Data
#' Packages. The reader enforces UTF-8 without a byte-order mark, LF line
#' endings, tab delimiters, declared CURIE prefixes, and the package's
#' alignment-only profile. In particular, decomposition fields and raw literal
#' assignments are refused because they belong in separate SDP semantic
#' artifacts.
#'
#' CURIE prefixes in identifier/reference fields must be declared in `curie_map`
#' except the SSSOM
#' built-in prefixes (`owl`, `rdf`, `rdfs`, `semapv`, `skos`, `sssom`, `xsd`
#' and `linkml`), which the SSSOM specification lets a file omit, so a canonical
#' SSSOM/TSV file that leaves them out is read. A `curie_map` that does declare
#' a built-in prefix must give it the expansion the specification fixes for it
#' (for example `http://www.w3.org/2004/02/skos/core#` for `skos`); any other
#' expansion is refused.
#'
#' `predicate_type` uses SSSOM's entity-type enum, excluding the values the
#' specification forbids for predicates. `subject_category`, `object_category`
#' and `similarity_measure` are text, so their values need no CURIE declaration.
#'
#' `predicate_modifier` is empty or `Not`, the one value of SSSOM's
#' `predicate_modifier_enum`. A `Not` row records a reviewed non-match: the
#' subject is not a `predicate_id` match to the object. It is never read as an
#' alignment, so it may sit beside a `sssom:NoTermFound` row for the same
#' subject and object source. `Not` cannot negate a `sssom:NoTermFound` row,
#' whose meaning the specification leaves unspecified, and a set may not both
#' assert and negate one subject, predicate and object.
#'
#' @param path Path to one `.sssom.tsv` file.
#' @param validate Logical; validate metadata, CURIEs, mappings, and no-match
#'   cardinalities after parsing. The byte and table structure is always
#'   checked.
#'
#' @return A `metasalmon_sssom_mapping_set` list containing `metadata`, a
#'   `mappings` tibble, and the normalized source `path`.
#' @examples
#' # Illustrative mapping only; curate real assertions before publication.
#' mapping_file <- tempfile(fileext = ".sssom.tsv")
#' writeLines(c(
#'   '#sssom_version: "1.1"',
#'   "#curie_map:",
#'   "#  exa: https://example.org/ontology-a/",
#'   "#  exb: https://example.org/ontology-b/",
#'   "#mapping_set_id: https://example.org/mappings/demo",
#'   "#mapping_set_version: 1",
#'   "#license: https://creativecommons.org/licenses/by/4.0/",
#'   "#subject_source: https://example.org/ontology-a/",
#'   "#subject_source_version: 1",
#'   "#object_source: https://example.org/ontology-b/",
#'   "#object_source_version: 1",
#'   paste("subject_id", "subject_label", "predicate_id", "object_id",
#'         "object_label", "mapping_justification", sep = "\t"),
#'   paste("exa:spawner-count", "Spawner count", "skos:exactMatch",
#'         "exb:spawner-count", "Spawner count",
#'         "semapv:ManualMappingCuration", sep = "\t")
#' ), mapping_file, useBytes = TRUE)
#' mapping_set <- read_sssom_mapping_set(mapping_file)
#' mapping_set$metadata$mapping_set_id
#' unlink(mapping_file)
#' @export
read_sssom_mapping_set <- function(path, validate = TRUE) {
  if (length(path) != 1L || is.na(path) || !nzchar(path)) {
    .ms_sssom_abort("{.arg path} must name one SSSOM mapping-set file.")
  }
  if (length(validate) != 1L || is.na(validate)) {
    .ms_sssom_abort("{.arg validate} must be TRUE or FALSE.")
  }
  path <- normalizePath(path, winslash = "/", mustWork = TRUE)
  source <- .ms_sssom_read_bytes(path)
  # The byte validator already requires the terminal LF. Remove that one
  # structural character before splitting so a one-row table cannot be
  # mistaken for a two-row table by base::strsplit()'s trailing-empty rules.
  body <- substr(source$text, 1L, nchar(source$text, type = "chars") - 1L)
  lines <- strsplit(body, "\n", fixed = TRUE)[[1]]

  non_comment <- which(nzchar(lines) & !startsWith(lines, "#"))
  if (length(non_comment) == 0L) {
    .ms_sssom_abort("SSSOM file {.file {path}} does not contain a TSV header.")
  }
  header_index <- non_comment[[1]]
  if (header_index == 1L) {
    .ms_sssom_abort(
      "SSSOM file {.file {path}} must begin with embedded YAML metadata comments."
    )
  }
  metadata_region <- lines[seq_len(header_index - 1L)]
  if (any(nzchar(metadata_region) & !startsWith(metadata_region, "#"))) {
    .ms_sssom_abort(
      "SSSOM embedded metadata in {.file {path}} must use comment-prefixed YAML lines."
    )
  }
  comment_lines <- metadata_region[nzchar(metadata_region)]
  metadata <- .ms_sssom_parse_metadata(comment_lines, path)
  mappings <- .ms_sssom_parse_table(lines, header_index, path)

  result <- structure(
    list(
      metadata = metadata,
      mappings = mappings,
      path = path
    ),
    class = c("metasalmon_sssom_mapping_set", "list")
  )
  if (isTRUE(validate)) {
    .ms_sssom_validate_mapping_set(result)
  }
  result
}

# The name of a set in memory in a message. A fault of such a set is a fault
# of the object, so the file it was read from is named only as its source.
.ms_sssom_set_label <- function(mapping_set) {
  if (isTRUE(nzchar(mapping_set$path, keepNA = TRUE))) {
    return(paste0("<mapping set in memory, read from ", mapping_set$path, ">"))
  }
  "<in-memory mapping set>"
}

# A list that only holds values, and has no text of its own as a class has.
# A list class joins the four names below when `as.character()` gives no text of
# its own for it, so that its elements are the values. A list of another class is
# written as the text that `as.character()` gives.
.ms_sssom_is_plain_list <- function(value) {
  is.list(value) && all(class(value) %in% c("list", "AsIs", "vctrs_list_of", "vctrs_vctr"))
}

# Whether a value in memory is a number that gets the one text of a number.
#
# A plain number (`.ms_is_plain_number()`), also with a class that has no text
# of its own. `I(100000)` is such a number: the test was for a double with no
# class, so `as.character()` made its text, which is "1e+05", and "0,5" for
# `I(0.5)` under `options(OutDec = ",")` (hub B-591).
#
# A class with a text of its own keeps that text, as a person and a version
# do: `as.hexmode(255L)` is "ff". An `integer64` is no plain number, so the
# method of bit64 gives each of its digits.
.ms_sssom_is_number <- function(value) {
  if (!.ms_is_plain_number(value) || isS4(value)) {
    return(FALSE)
  }
  own_text <- vapply(class(value), function(class) {
    !is.null(utils::getS3method("as.character", class, optional = TRUE))
  }, logical(1))
  !any(own_text)
}

# The text of a value that a person put in a set in memory, one element for
# each value. Each header field, expansion of `curie_map`, column and cell of
# a list column is captured here, so they all follow one rule. `kind` and
# `name` say in a message what the value belongs to. A missing value is
# dropped, or kept where `keep_na` is `TRUE`, as a column needs.
.ms_sssom_in_memory_values <- function(value, kind, name, keep_na = FALSE) {
  # A plain list is its values.
  if (.ms_sssom_is_plain_list(value)) {
    items <- lapply(value, .ms_sssom_in_memory_values, kind = kind, name = name)
    return(as.character(unlist(items, use.names = FALSE)))
  }
  values <- if (!is.data.frame(value) && !is.function(value) && !is.language(value)) {
    tryCatch(
      if (.ms_sssom_is_number(value)) {
        # A number has its one text: 100000 and not 1e+05.
        .ms_format_number_token(value)
      } else {
        # Text stays as it is. A date, a time, a factor and each class that has
        # text of its own (a person, a version) give that text.
        .ms_canonical_character(value)
      },
      error = function(error) NULL
    )
  }
  if (!is.character(values) || length(values) != length(value)) {
    .ms_sssom_abort("SSSOM {kind} {.field {name}} must hold text, numbers or dates.")
  }
  # Text with no mark is in the encoding of the session, and `enc2utf8()`
  # converts it: `read.csv()` gives such text in a latin1 or CP1252 session.
  # A C locale has no encoding of its own. There `enc2utf8()` changes a byte of
  # text with no mark into the text `<e9>`, and the check would not see it, so
  # the text is UTF-8, as the reader takes the text of a file, and gets that
  # mark first. Text marked latin1 then gives the same bytes in each locale,
  # and text that is not UTF-8 stops with its place. The test is of the name:
  # an ASCII locale with another name still gives the text `<e9>`.
  values <- as.vector(values)
  if (Sys.getlocale("LC_CTYPE") %in% c("C", "POSIX")) {
    Encoding(values[Encoding(values) == "unknown"]) <- "UTF-8"
  }
  values <- enc2utf8(values)
  if (!all(validUTF8(values))) {
    .ms_sssom_abort("SSSOM {kind} {.field {name}} holds text that is not valid UTF-8.")
  }
  if (keep_na) values else values[!is.na(values)]
}

# The metadata of a set in memory, with each field as the one string the file
# parser gives: its values joined by `|`. `path` names the set in a message.
.ms_sssom_in_memory_metadata <- function(metadata, path) {
  # A data frame with one row is the list of its values.
  if (is.data.frame(metadata)) {
    metadata <- as.list(metadata)
  }
  fields <- names(metadata)
  if (!is.list(metadata) || is.null(fields) || anyNA(fields) ||
      any(!nzchar(fields)) || anyDuplicated(fields)) {
    .ms_sssom_abort("SSSOM metadata of {.file {path}} must be a named list that has each field once.")
  }
  # A field set to `NULL` is a field that is not there.
  metadata <- metadata[!vapply(metadata, is.null, logical(1))]
  .ms_sssom_check_metadata_fields(names(metadata), path)

  for (name in setdiff(names(metadata), "curie_map")) {
    values <- .ms_sssom_in_memory_values(metadata[[name]], "metadata field", name)
    # A second value has no place in the file, so it is not dropped silently.
    if (length(values) > 1L && !name %in% .ms_sssom_multivalued_metadata) {
      .ms_sssom_abort(c(
        "SSSOM metadata field {.field {name}} takes one value, but {.file {path}} gives it {length(values)}.",
        "i" = "SSSOM allows several values in these fields only: {.field {(.ms_sssom_multivalued_metadata)}}."
      ))
    }
    # Joined as the file parser joins them, which refuses a field with no value.
    value <- if (length(values) > 0L) paste(values, collapse = "|")
    metadata[[name]] <- .ms_sssom_scalar(value, name)
  }

  curie_map <- metadata[["curie_map"]]
  if (!is.null(curie_map) && !is.list(curie_map) && !is.atomic(curie_map)) {
    # Not a map at all. The shared check says so.
    .ms_sssom_curie_map(curie_map)
  }
  expansions <- lapply(seq_along(curie_map), function(index) {
    .ms_sssom_in_memory_values(curie_map[[index]], "metadata field", "curie_map")
  })
  names(expansions) <- names(curie_map)
  # A prefix with no expansion is a prefix that is not there, as `ex: ~` is in
  # a file. A map with no prefix left is the empty map that the reader gives.
  expansions <- expansions[lengths(expansions) > 0L]
  several <- names(expansions)[lengths(expansions) > 1L]
  if (length(several) > 0L) {
    .ms_sssom_abort("SSSOM {.field curie_map} of {.file {path}} must give one expansion for each prefix; it does not for {.val {several}}.")
  }
  metadata["curie_map"] <- list(if (length(expansions) > 0L) {
    .ms_sssom_curie_map(expansions)
  } else {
    stats::setNames(list(), character())
  })
  metadata
}

# The mapping table of a set in memory, with each column as text, as the reader
# gives it. Each column is rendered here once, and the validation, the sort and
# the written bytes all read that text. `path` names the set in a message.
.ms_sssom_in_memory_mappings <- function(mappings, path) {
  mappings <- tibble::as_tibble(mappings)
  .ms_sssom_check_table_columns(names(mappings), path)
  for (name in names(mappings)) {
    column <- mappings[[name]]
    cells <- if (.ms_sssom_is_plain_list(column)) {
      # A cell is one text in the file, so a cell with several values stops: to
      # write the first one only would lose the others.
      cells <- lapply(column, .ms_sssom_in_memory_values, kind = "mapping column", name = name)
      rows <- which(lengths(cells) > 1L)
      if (length(rows) > 0L) {
        .ms_sssom_abort("SSSOM mapping column {.field {name}} of {.file {path}} holds more than one value in {cli::qty(length(rows))}row{?s} {rows}; a cell takes one text value.")
      }
      # A cell with no value is a missing value, as in any other column.
      cells[lengths(cells) == 0L] <- NA_character_
      as.character(unlist(cells, use.names = FALSE))
    } else if (!is.data.frame(column)) {
      .ms_sssom_in_memory_values(column, "mapping column", name, keep_na = TRUE)
    }
    # A data frame or a matrix with several columns has no one text for a row.
    if (is.null(cells) || length(cells) != nrow(mappings)) {
      .ms_sssom_abort("SSSOM mapping column {.field {name}} of {.file {path}} must be a vector with one value for each row.")
    }
    mappings[[name]] <- cells
  }
  mappings
}

.ms_sssom_normalize_in_memory <- function(mapping_set) {
  if (!is.list(mapping_set) ||
      !all(c("metadata", "mappings") %in% names(mapping_set))) {
    .ms_sssom_abort(
      "Each {.arg mapping_sets} entry must be a path or a parsed SSSOM mapping set."
    )
  }
  # A set in memory gets the meaning the reader gives a file.
  label <- .ms_sssom_set_label(mapping_set)
  mapping_set$metadata <- .ms_sssom_in_memory_metadata(mapping_set$metadata, label)
  mapping_set$mappings <- .ms_sssom_in_memory_mappings(mapping_set$mappings, label)
  mapping_set$path <- mapping_set$path %||% NA_character_
  class(mapping_set) <- unique(c("metasalmon_sssom_mapping_set", class(mapping_set)))
  .ms_sssom_validate_mapping_set(mapping_set, label)
  mapping_set
}

.ms_sssom_input_sets <- function(mapping_sets) {
  if (is.character(mapping_sets)) {
    return(lapply(mapping_sets, read_sssom_mapping_set))
  }
  if (inherits(mapping_sets, "metasalmon_sssom_mapping_set") ||
      (is.list(mapping_sets) &&
        all(c("metadata", "mappings") %in% names(mapping_sets)))) {
    return(list(.ms_sssom_normalize_in_memory(mapping_sets)))
  }
  if (is.list(mapping_sets) && length(mapping_sets) > 0L) {
    return(lapply(mapping_sets, function(mapping_set) {
      if (is.character(mapping_set) && length(mapping_set) == 1L) {
        read_sssom_mapping_set(mapping_set)
      } else {
        .ms_sssom_normalize_in_memory(mapping_set)
      }
    }))
  }
  .ms_sssom_abort(
    "{.arg mapping_sets} must be NULL, path(s), or parsed SSSOM mapping set(s)."
  )
}

# Canonical SSSOM/TSV writing (hub B-350) ---------------------------------------
#
# The specification's "Canonical SSSOM/TSV format" section says writers SHOULD
# write it; Brett ruled on 2026-09-25 that both packages do, together, at a
# minor version. Source: `src/docs/spec-formats-tsv.md` in mapping-commons/sssom
# at 667d3c579d92ad2e1a480503625eeef1e6af8e6d. One rule is not applied:
# "MUST condense the slots whenever possible". Condensation is defined in the
# model as the inverse of propagation, the model says the two "MUST NOT be
# dissociated", and this profile supports neither, so there is nothing it can
# condense without also changing what its reader reports a row contains. The
# extension-slot rules do not apply because the profile refuses extension slots.
# metasalmonpy's half is hub B-351, and its writer must produce these bytes.

# A plain scalar is written when, and only when, every YAML reader gives back
# the same string. The metadata block is YAML 1.2, but this package reads it
# with the `yaml` package, a YAML 1.1 reader, and metasalmonpy with PyYAML,
# another, so a value is quoted if EITHER version's implicit types would read
# it as something other than a string. The patterns are spelled out, not
# delegated to a parser, so the Python half can match them byte for byte:
# YAML 1.2 core schema null, bool, int and float; YAML 1.1 null, bool, int
# (binary, octal, decimal with `_` and `,`, hex, sexagesimal), float (PyYAML's
# reading, so `0.0.8` stays a string and `1.1` does not) and merge key. A YAML
# 1.1 timestamp such as `2026-07-31` stays plain: neither the `yaml` package
# nor YAML 1.2 types it, and it is the form the SSSOM examples write.
.ms_sssom_yaml_nonstring_patterns <- c(
  "^(~|null|Null|NULL)$",
  "^(y|Y|yes|Yes|YES|n|N|no|No|NO|true|True|TRUE|false|False|FALSE|on|On|ON|off|Off|OFF)$",
  "^[-+]?[0-9]+$",
  "^0o[0-7]+$",
  "^0x[0-9a-fA-F]+$",
  "^[-+]?(\\.[0-9]+|[0-9]+(\\.[0-9]*)?)([eE][-+]?[0-9]+)?$",
  "^[-+]?\\.(inf|Inf|INF)$",
  "^\\.(nan|NaN|NAN)$",
  "^[-+]?0b[01_]+$",
  "^[-+]?[0-9][0-9_,]*$",
  "^[-+]?0x[0-9a-fA-F_]+$",
  "^[-+]?[0-9][0-9_]*(:[0-5]?[0-9])+(\\.[0-9_]*)?$",
  "^[-+]?([0-9][0-9_]*)?\\.[0-9_]*([eE][-+][0-9]+)?$",
  "^<<$"
)

# Whether `value`, one string, can be written as a YAML plain scalar in block
# context with no change to what a reader gets back. Deliberately conservative
# about syntax: a value starting with any YAML indicator character is quoted,
# although YAML would allow some of them (`-x`) plain.
.ms_sssom_yaml_plain_ok <- function(value) {
  if (!nzchar(value)) {
    return(FALSE)
  }
  # Leading or trailing whitespace would be trimmed; a first character that is
  # a YAML indicator would start another construct.
  if (grepl("^[ \t]|[ \t]$", value) ||
      grepl("^[][{}#&*!|>'\"%@`=?:,-]", value)) {
    return(FALSE)
  }
  # `: ` starts a mapping value, ` #` a comment, and a trailing `:` a key.
  if (grepl(": ", value, fixed = TRUE) || grepl(" #", value, fixed = TRUE) ||
      grepl(":$", value)) {
    return(FALSE)
  }
  # Only characters YAML may carry unescaped in a plain scalar: no control
  # characters (tab included), no DEL, no C1 controls, no byte-order mark and
  # no Unicode line or paragraph separator.
  if (grepl("[\u0001-\u001f\u007f-\u009f\ufeff\u2028\u2029]", value)) {
    return(FALSE)
  }
  !any(vapply(
    .ms_sssom_yaml_nonstring_patterns,
    function(pattern) grepl(pattern, value),
    logical(1)
  ))
}

.ms_sssom_json_scalar <- function(value) {
  as.character(jsonlite::toJSON(
    as.character(value),
    auto_unbox = TRUE,
    pretty = FALSE,
    na = "null"
  ))
}

# One scalar in "plain style whenever possible, otherwise in double-quoted
# style". The double-quoted form is the JSON string, which is valid YAML.
.ms_sssom_yaml_scalar <- function(value) {
  value <- as.character(value)
  if (.ms_sssom_yaml_plain_ok(value)) value else .ms_sssom_json_scalar(value)
}

# The prefixes a set uses: those that begin some value, metadata or cell, once
# each multivalued value is split on `|`.
.ms_sssom_used_prefixes <- function(mapping_set) {
  metadata <- mapping_set$metadata
  values <- unlist(
    metadata[setdiff(names(metadata), "curie_map")],
    use.names = FALSE
  )
  values <- c(
    as.character(values),
    unlist(lapply(mapping_set$mappings, as.character), use.names = FALSE)
  )
  values <- values[!is.na(values) & nzchar(values)]
  values <- unlist(strsplit(values, "|", fixed = TRUE), use.names = FALSE)
  matched <- regmatches(values, regexpr("^[A-Za-z_][A-Za-z0-9._-]*(?=:)", values, perl = TRUE))
  unique(matched)
}

# "with up to three digits as needed after the decimal point, rounding the last
# digit to the nearest neighbour (rounding up if both neighbours are
# equidistant)". Done on the decimal digits rather than on a double, so 0.0005
# rounds up as written and not by its binary value. A cell that is not a plain
# decimal number is left as it is: this profile does not type these columns.
.ms_sssom_canonical_double <- function(value) {
  out <- value
  decimal <- !is.na(value) & grepl("^[0-9]+(\\.[0-9]+)?$", value)
  for (index in which(decimal)) {
    parts <- strsplit(value[[index]], ".", fixed = TRUE)[[1]]
    whole <- parts[[1]]
    fraction <- if (length(parts) == 2L) parts[[2]] else ""
    if (nchar(fraction) > 3L) {
      round_up <- substr(fraction, 4L, 4L) >= "5"
      fraction <- substr(fraction, 1L, 3L)
      if (round_up) {
        digits <- as.integer(strsplit(paste0(whole, fraction), "")[[1]])
        position <- length(digits)
        repeat {
          if (position == 0L) {
            digits <- c(1L, digits)
            break
          }
          if (digits[[position]] < 9L) {
            digits[[position]] <- digits[[position]] + 1L
            break
          }
          digits[[position]] <- 0L
          position <- position - 1L
        }
        joined <- paste(digits, collapse = "")
        whole <- substr(joined, 1L, nchar(joined) - 3L)
        fraction <- substr(joined, nchar(joined) - 2L, nchar(joined))
      }
    }
    fraction <- sub("0+$", "", fraction)
    whole <- sub("^0+(?=[0-9])", "", whole, perl = TRUE)
    out[[index]] <- if (nzchar(fraction)) paste0(whole, ".", fraction) else whole
  }
  out
}

# RFC 4180 quoting as the SSSOM/TSV Quoting section adapts it: quote only a
# value that must be quoted. Tabs and line breaks never reach here, because
# validation refuses them in a cell, so the one trigger is a double quote.
.ms_sssom_quote_cell <- function(value) {
  needs <- grepl("\"", value, fixed = TRUE)
  value[needs] <- paste0("\"", gsub("\"", "\"\"", value[needs], fixed = TRUE), "\"")
  value
}

.ms_sssom_canonical_bytes <- function(mapping_set) {
  metadata <- mapping_set$metadata
  # No built-in prefix and no unused prefix, sorted by name.
  curie_map <- metadata$curie_map
  keep <- !names(curie_map) %in% names(.ms_sssom_builtin_prefixes) &
    names(curie_map) %in% .ms_sssom_used_prefixes(mapping_set)
  curie_map <- curie_map[keep]
  curie_map <- curie_map[order(names(curie_map), method = "radix")]

  metadata_lines <- character()
  for (field in .ms_sssom_metadata_order) {
    if (identical(field, "curie_map")) {
      if (length(curie_map) == 0L) {
        next
      }
      metadata_lines <- c(metadata_lines, "#curie_map:")
      for (prefix in names(curie_map)) {
        metadata_lines <- c(
          metadata_lines,
          paste0(
            "#  ",
            .ms_sssom_yaml_scalar(prefix),
            ": ",
            .ms_sssom_yaml_scalar(curie_map[[prefix]])
          )
        )
      }
      next
    }
    if (!field %in% names(metadata)) {
      next
    }
    if (field %in% .ms_sssom_multivalued_metadata) {
      items <- strsplit(as.character(metadata[[field]]), "|", fixed = TRUE)[[1]]
      metadata_lines <- c(
        metadata_lines,
        paste0("#", field, ":"),
        paste0("#  - ", vapply(items, .ms_sssom_yaml_scalar, character(1), USE.NAMES = FALSE))
      )
    } else {
      metadata_lines <- c(
        metadata_lines,
        paste0("#", field, ": ", .ms_sssom_yaml_scalar(metadata[[field]]))
      )
    }
  }

  columns <- .ms_sssom_column_order[.ms_sssom_column_order %in%
    names(mapping_set$mappings)]
  mappings <- mapping_set$mappings[, columns, drop = FALSE]

  # ONE rendering, read by BOTH the sort key and the emitted bytes. Before this,
  # the key came from `as.character()` and the bytes from `as.matrix()` inside
  # `apply()` -- which renders through `format()`, vector-wise -- so row order
  # and row content could disagree about the same cell, and a numeric cell's
  # notation depended on the other rows in its column. `mapping_date`,
  # `publication_date` and `review_date` are declared SSSOM columns, so a
  # `Date`-typed mapping table hit it directly (backlog #93 item 3).
  # `.ms_canonical_character()` states which renderer each type gets and why;
  # this function's only job is to call it exactly once per column. Mirrors
  # metasalmonpy's `sssom._canonical_bytes()`, whose `cells` dict is built once
  # and indexed by both the sort key and the row writer.
  #
  # `unname()` before each `do.call()`: the list carries column names, and a
  # column named `method`, `sep` or `collapse` would otherwise be matched to
  # `order()`'s or `paste()`'s formal of that name instead of being sorted or
  # pasted. No SSSOM 1.1 slot is named any of those today, which is why nothing
  # has gone wrong; stripping the names means it cannot start to when the model
  # grows a slot that is.
  #
  # One deliberate difference from the `apply()` this replaces: a table with
  # rows and NO columns produced that many empty lines and now produces none.
  # `.ms_sssom_required_columns` makes it unreachable through validation, and
  # neither output is meaningful, so this records the change rather than
  # reproducing it.
  #
  # Canonical SSSOM/TSV (hub B-350) sorts "in lexicographical order on all their
  # slots, in the order the slots appear in the Slots table", which is the
  # column order here. The key is the value as written before quoting, with a
  # missing value as the empty string it is written as, so a row with no value
  # sorts before one with a value (this used to sort it last). A `double` slot
  # is rounded before it is sorted, so the key is still the written value.
  cells <- lapply(mappings, .ms_canonical_character)
  for (column in intersect(names(cells), .ms_sssom_double_columns)) {
    cells[[column]] <- .ms_sssom_canonical_double(cells[[column]])
  }
  cells <- lapply(cells, function(column) ifelse(is.na(column), "", column))
  # "If none of the mappings in a set has a value for a given slot, that slot
  # SHOULD be skipped" (the specification's Mappings block section, hub B-452),
  # so an empty column cannot change the bytes. Read off `cells`, the text the
  # rows are written from, never off the raw cells: a value is empty exactly
  # when it is written as nothing. A set with no rows therefore keeps the
  # required columns alone. The sort does not depend on this, because a column
  # that is empty in every row cannot order two rows.
  filled <- vapply(cells, function(column) any(nzchar(column)), logical(1))
  cells <- cells[names(cells) %in% .ms_sssom_required_columns | filled]
  columns <- names(cells)
  if (nrow(mappings) > 0L) {
    ordering <- do.call(
      order,
      c(unname(cells), list(method = "radix"))
    )
    cells <- lapply(cells, function(column) column[ordering])
  }
  table_lines <- paste(columns, collapse = "\t")
  if (nrow(mappings) > 0L && length(columns) > 0L) {
    fields <- lapply(cells, .ms_sssom_quote_cell)
    row_lines <- do.call(paste, c(unname(fields), list(sep = "\t")))
    table_lines <- c(table_lines, row_lines)
  }
  charToRaw(enc2utf8(paste0(
    paste(c(metadata_lines, table_lines), collapse = "\n"),
    "\n"
  )))
}

.ms_sssom_safe_filename <- function(mapping_set) {
  source_path <- mapping_set$path
  if (length(source_path) == 1L && !is.na(source_path) && nzchar(source_path)) {
    candidate <- basename(source_path)
    if (grepl("^[A-Za-z0-9][A-Za-z0-9._-]*\\.sssom\\.tsv$", candidate)) {
      return(candidate)
    }
  }

  id <- mapping_set$metadata$mapping_set_id
  candidate <- sub("^.*[/#]", "", id)
  candidate <- gsub("[^A-Za-z0-9._-]+", "-", candidate)
  candidate <- gsub("^-+|-+$", "", candidate)
  if (!nzchar(candidate)) {
    candidate <- paste0(
      "mapping-set-",
      substr(digest::digest(id, algo = "sha256", serialize = FALSE), 1L, 12L)
    )
  }
  paste0(candidate, ".sssom.tsv")
}

.ms_sssom_atomic_write <- function(bytes, path) {
  temporary <- tempfile(
    pattern = paste0(".", basename(path), "-"),
    tmpdir = dirname(path)
  )
  on.exit(unlink(temporary), add = TRUE)
  .ms_write_bytes(bytes, temporary)
  if (!file.rename(temporary, path)) {
    .ms_sssom_abort("Could not atomically write {.file {path}}.")
  }
  invisible(path)
}

.ms_sssom_manifest_bytes <- function(entries) {
  package_version <- tryCatch(
    as.character(utils::packageVersion("metasalmon")),
    error = function(...) "development"
  )
  manifest <- list(
    schema_version = .ms_sssom_manifest_version,
    sssom_version = .ms_sssom_version,
    mapping_sets = unname(entries),
    provenance = list(
      generated_by = "metasalmon::write_sdp_sssom",
      metasalmon_version = package_version,
      specification = "https://mapping-commons.github.io/sssom/1.1/"
    )
  )
  json <- jsonlite::toJSON(
    manifest,
    auto_unbox = TRUE,
    pretty = TRUE,
    null = "null",
    na = "null",
    digits = NA
  )
  charToRaw(enc2utf8(paste0(json, "\n")))
}

# One entry of the manifest, for a set that a call writes and for one that it
# keeps: the same fields in the same order.
.ms_sssom_manifest_entry <- function(path, bytes, mapping_set) {
  metadata <- mapping_set$metadata
  list(
    path = path,
    sha256 = digest::digest(bytes, algo = "sha256", serialize = FALSE),
    row_count = as.integer(nrow(mapping_set$mappings)),
    mapping_set_id = metadata$mapping_set_id,
    mapping_set_version = metadata$mapping_set_version,
    license = metadata$license,
    subject_source = metadata$subject_source,
    subject_source_version = metadata$subject_source_version,
    object_source = metadata$object_source,
    object_source_version = metadata$object_source_version
  )
}

.ms_sssom_assert_contained <- function(root, candidate, label) {
  root <- normalizePath(root, winslash = "/", mustWork = TRUE)
  candidate <- normalizePath(candidate, winslash = "/", mustWork = TRUE)
  if (!identical(candidate, root) &&
      !startsWith(candidate, paste0(root, "/"))) {
    .ms_sssom_abort("{label} resolves outside the SDP root and is unsafe.")
  }
  invisible(candidate)
}

#' Write reviewed SSSOM mapping sets into a Salmon Data Package
#'
#' Writes explicitly supplied SSSOM 1.1 mapping sets under
#' `metadata/semantic/` and records their paths, hashes, row counts, source
#' versions, licenses, and writer provenance in
#' `metadata/semantic/mapping-sets.json`. Bytes and manifest ordering are
#' deterministic, and each mapping set is written in the canonical SSSOM/TSV
#' format, except that slots are not condensed. An optional mapping column that
#' no row fills is left out, so the same mappings have the same bytes and hash
#' whether or not the input carried the column. This function does not turn
#' semantic suggestions or variable decompositions into mappings;
#' `mapping_sets = NULL` is therefore a no-op.
#'
#' A package can hold several mapping sets, and `mapping-sets.json` lists each
#' of them. With `overwrite = TRUE`, a mapping set that this file lists and
#' that the call does not write again stays in the list, and its file is not
#' changed. One message names the mapping sets that stay. A mapping set of the
#' call replaces the one that has the same `mapping_set_id`. Where its source
#' file has another name than before, the mapping set gets a new file, and its
#' old file stays in `metadata/semantic/` with no entry in
#' `mapping-sets.json`. You can delete that file. To take a mapping set out of
#' a package, delete its file and `mapping-sets.json`, then write each mapping
#' set that stays. That call needs `overwrite = TRUE`, because the files of
#' those mapping sets are there. The call stops and changes no file where
#' `mapping-sets.json` cannot be read, and where the file of a mapping set
#' that stays is missing or is not the file that `mapping-sets.json` records.
#'
#' @param path Existing Salmon Data Package directory.
#' @param mapping_sets `NULL`, one or more paths to reviewed `.sssom.tsv`
#'   files, or parsed objects returned by [read_sssom_mapping_set()]. In a
#'   parsed object that you change or build in memory, a `metadata` field that
#'   SSSOM gives several values, such as `creator_label`, may hold a vector or
#'   a list, and each other field except `curie_map` holds one value. A
#'   missing value (`NA`) is left out, as is a prefix of `curie_map` that has
#'   no expansion. A field that has no other value stops the call, as does a
#'   second value in a field that takes one. A number, a date or a factor is
#'   written as its text. The new files are read back from a temporary copy
#'   before a file of the package is changed.
#' @param overwrite Logical; replace files managed by this writer when `TRUE`.
#'   The mapping sets that the call does not write stay in the package.
#'
#' @return The manifest path, invisibly, or `NULL` when `mapping_sets` is
#'   `NULL`.
#' @examples
#' # Supply a reviewed SSSOM file. This temporary set illustrates the format.
#' mapping_file <- tempfile(fileext = ".sssom.tsv")
#' writeLines(c(
#'   '#sssom_version: "1.1"',
#'   "#curie_map:",
#'   "#  exa: https://example.org/ontology-a/",
#'   "#  exb: https://example.org/ontology-b/",
#'   "#mapping_set_id: https://example.org/mappings/demo",
#'   "#mapping_set_version: 1",
#'   "#license: https://creativecommons.org/licenses/by/4.0/",
#'   "#subject_source: https://example.org/ontology-a/",
#'   "#subject_source_version: 1",
#'   "#object_source: https://example.org/ontology-b/",
#'   "#object_source_version: 1",
#'   paste("subject_id", "subject_label", "predicate_id", "object_id",
#'         "object_label", "mapping_justification", sep = "\t"),
#'   paste("exa:spawner-count", "Spawner count", "skos:exactMatch",
#'         "exb:spawner-count", "Spawner count",
#'         "semapv:ManualMappingCuration", sep = "\t")
#' ), mapping_file, useBytes = TRUE)
#' sdp_path <- tempfile("sdp-")
#' dir.create(sdp_path)
#' write_sdp_sssom(sdp_path, mapping_file)
#' validate_sdp_sssom(sdp_path)
#' unlink(c(mapping_file, sdp_path), recursive = TRUE)
#' @export
write_sdp_sssom <- function(path, mapping_sets = NULL, overwrite = FALSE) {
  if (is.null(mapping_sets)) {
    return(invisible(NULL))
  }
  if (length(path) != 1L || is.na(path) || !dir.exists(path)) {
    .ms_sssom_abort("{.arg path} must be an existing SDP directory.")
  }
  if (length(overwrite) != 1L || is.na(overwrite)) {
    .ms_sssom_abort("{.arg overwrite} must be TRUE or FALSE.")
  }
  root <- normalizePath(path, winslash = "/", mustWork = TRUE)
  sets <- .ms_sssom_input_sets(mapping_sets)
  if (length(sets) == 0L) {
    return(invisible(NULL))
  }

  ids <- vapply(
    sets,
    function(mapping_set) mapping_set$metadata$mapping_set_id,
    character(1)
  )
  if (anyDuplicated(ids)) {
    .ms_sssom_abort("{.arg mapping_sets} contains duplicate mapping_set_id values.")
  }
  sets <- sets[order(ids, method = "radix")]
  ids <- sort(ids, method = "radix")

  filenames <- vapply(sets, .ms_sssom_safe_filename, character(1))
  if (anyDuplicated(filenames)) {
    .ms_sssom_abort(
      "{.arg mapping_sets} resolves to duplicate output filenames; use distinct safe source filenames."
    )
  }
  # Two names that differ only in case are one file on a disk that ignores
  # case, so they are one name here on every system. `.ms_ascii_lower()` and
  # not `tolower()`, which follows the locale: in a Turkish locale it does not
  # map "I" to "i", and the two names would stay two.
  folded <- .ms_ascii_lower(filenames)
  same_file <- duplicated(folded) | duplicated(folded, fromLast = TRUE)
  if (any(same_file)) {
    .ms_sssom_abort(c(
      "{.arg mapping_sets} resolves to duplicate output filenames; use distinct safe source filenames.",
      "x" = "The file names {.file {filenames[same_file]}} differ only in case, and a disk that ignores case has one file for them."
    ))
  }
  if (any(!grepl(
    "^[A-Za-z0-9][A-Za-z0-9._-]*\\.sssom\\.tsv$",
    filenames
  ))) {
    .ms_sssom_abort("A generated SSSOM output filename is unsafe.")
  }

  bytes <- lapply(sets, .ms_sssom_canonical_bytes)
  entries <- lapply(seq_along(sets), function(index) {
    .ms_sssom_manifest_entry(
      paste0("metadata/semantic/", filenames[[index]]),
      bytes[[index]],
      sets[[index]]
    )
  })

  semantic_directory <- file.path(root, "metadata", "semantic")
  manifest_path <- file.path(semantic_directory, "mapping-sets.json")
  output_paths <- file.path(semantic_directory, filenames)
  managed_paths <- c(output_paths, manifest_path)
  existing <- managed_paths[file.exists(managed_paths)]
  if (length(existing) > 0L && !isTRUE(overwrite)) {
    .ms_sssom_abort(c(
      "SSSOM output already exists and {.arg overwrite} is FALSE.",
      "i" = "Existing: {.file {existing}}."
    ))
  }
  symlinks <- existing[nzchar(Sys.readlink(existing))]
  if (length(symlinks) > 0L) {
    .ms_sssom_abort("Refusing to overwrite SSSOM symlinks: {.file {symlinks}}.")
  }

  # The stops below show this function as their call, and not a handler.
  call <- environment()
  # A set that the manifest lists and that this call does not write stays in
  # the manifest (hub B-589). The manifest is the only list of the sets of a
  # package, so a set that leaves it is read by nothing.
  kept <- list()
  if (file.exists(manifest_path)) {
    kept <- .ms_sssom_kept_entries(root, manifest_path, ids, entries, call)
  }
  kept_ids <- vapply(kept, `[[`, character(1), "mapping_set_id")
  kept_paths <- vapply(kept, `[[`, character(1), "path")
  entries <- c(entries, kept)
  entries <- entries[order(c(ids, kept_ids), method = "radix")]
  manifest_bytes <- .ms_sssom_manifest_bytes(entries)

  # The check comes before the change: the same bytes go into a temporary
  # package first, and are read back there as they will be read here. The
  # files of the sets that stay are copied there, so the check reads the whole
  # manifest.
  stage <- tempfile("sssom-stage-")
  on.exit(unlink(stage, recursive = TRUE), add = TRUE)
  dir.create(file.path(stage, "metadata", "semantic"), recursive = TRUE)
  stage <- normalizePath(stage, winslash = "/", mustWork = TRUE)
  staged_paths <- file.path(stage, "metadata", "semantic", basename(managed_paths))
  Map(.ms_sssom_atomic_write, c(bytes, list(manifest_bytes)), staged_paths)
  file.copy(file.path(root, kept_paths), file.path(stage, kept_paths))
  tryCatch(
    validate_sdp_sssom(stage),
    error = function(error) {
      # cli makes the text of a message when it is read, so the width is set
      # here: with no line break, a path with a space stays in one piece.
      reason <- rlang::with_options(cli.condition_width = Inf, conditionMessage(error))
      # The message names the place that the file would have in the package.
      reason <- gsub(stage, root, reason, fixed = TRUE)
      .ms_sssom_abort(c(
        "The SSSOM mapping sets cannot be written, and no file was changed.",
        "x" = "{reason}"
      ), call = call)
    }
  )

  dir.create(semantic_directory, recursive = TRUE, showWarnings = FALSE)
  .ms_sssom_assert_contained(root, semantic_directory, "SSSOM output directory")
  for (index in seq_along(output_paths)) {
    .ms_sssom_atomic_write(bytes[[index]], output_paths[[index]])
  }
  .ms_sssom_atomic_write(manifest_bytes, manifest_path)

  # Read back the exact artifacts rather than trusting an in-memory plan.
  validate_sdp_sssom(root)
  if (length(kept_ids) > 0L) {
    cli::cli_inform(c(
      "i" = paste(
        "{.file {manifest_path}} still lists {length(kept_ids)} mapping set{?s}",
        "that this call did not write, and {?its file was/their files were}",
        "not changed: {.val {kept_ids}}."
      ),
      " " = paste(
        "To take a mapping set out of the package, delete its file and",
        "{.file mapping-sets.json}, then write each mapping set that stays."
      )
    ))
  }
  invisible(manifest_path)
}

# The entries of the manifest of a package for the sets that a call does not
# write, each made again from its file. `ids` and `entries` are those of the
# sets that the call writes. The call stops, before a file is changed, where
# it cannot tell which sets the manifest lists, and where the file of a set
# that stays is not the file that the manifest records.
.ms_sssom_kept_entries <- function(root, manifest_path, ids, entries, call) {
  stop_unchanged <- function(problem, remedy) {
    .ms_sssom_abort(c(
      "The SSSOM mapping sets cannot be written, and no file was changed.",
      "x" = "{problem}",
      "i" = "{remedy}"
    ), call = call)
  }
  # cli makes the text of a message when it is read, so the width is set here:
  # with no line break, a path with a space stays in one piece.
  reason_of <- function(error) {
    rlang::with_options(cli.condition_width = Inf, conditionMessage(error))
  }
  shown <- paste0("'", manifest_path, "'")
  take_out <- paste0(
    "To take a mapping set out of the package, delete ", shown,
    " and the file of the set, and write each mapping set that stays."
  )
  cannot_read <- paste(
    "The call keeps each mapping set of that file that it does not write, so",
    "it must read the file. Repair it, or delete it and write each mapping set",
    "of the package in one call."
  )

  manifest <- tryCatch(
    .ms_sssom_read_manifest(root),
    error = function(error) {
      stop_unchanged(paste0(shown, " cannot be read. ", reason_of(error)), cannot_read)
    }
  )

  # A JSON object is a list with names here, and it is no list of entries.
  if (!is.list(manifest$mapping_sets) || !is.null(names(manifest$mapping_sets))) {
    stop_unchanged(
      paste0(shown, " cannot be read. Its mapping_sets is not a list of entries."),
      cannot_read
    )
  }

  kept <- list()
  # Where the call writes each new set, with each link resolved. The folder is
  # there, because the manifest is in it. A new file that is a link stopped
  # the call before this.
  new_paths <- vapply(entries, `[[`, character(1), "path")
  new_files <- file.path(
    normalizePath(dirname(manifest_path), winslash = "/", mustWork = TRUE),
    basename(new_paths)
  )
  for (index in seq_along(manifest$mapping_sets)) {
    entry <- manifest$mapping_sets[[index]]
    id <- if (is.list(entry)) entry$mapping_set_id else NULL
    if (!is.character(id) || length(id) != 1L || is.na(id) || !nzchar(id)) {
      stop_unchanged(
        paste0(
          "Entry ", index, " of ", shown, " has no mapping_set_id, so the ",
          "call cannot tell if it writes that mapping set."
        ),
        paste(
          "Give the entry its mapping_set_id, or delete the manifest and",
          "write each mapping set of the package in one call."
        )
      )
    }
    if (id %in% ids) {
      next
    }
    checked <- tryCatch(
      .ms_sssom_validate_manifest_entry(root, entry, index),
      error = function(error) {
        stop_unchanged(
          paste0(
            "Entry ", index, " of ", shown, " is the mapping set ", id,
            ", which this call does not write and so must keep. ",
            reason_of(error)
          ),
          if (.ms_sssom_kept_file_is_refused(root, entry)) {
            # The file is the one that the manifest records, so a copy of it
            # and a second write of it are refused too.
            paste(
              "Correct that mapping set and write it with this function, or",
              "take it out.", take_out
            )
          } else {
            paste(
              "Put the file back as the manifest records it, or write that",
              "mapping set in the same call.", take_out
            )
          }
        )
      }
    )
    # The file of a set that stays must not be a file that the call writes.
    # The comparison is of the resolved paths, because the file can be a link
    # to another file of the package, and without case, because a disk that
    # ignores case has one file for two names that differ only in case. The
    # stage cannot find this: it is another folder, on a disk with its own rule.
    # `.ms_ascii_lower()` folds the same way in every locale.
    kept_file <- file.path(root, entry$path)
    resolved <- normalizePath(kept_file, winslash = "/", mustWork = TRUE)
    taken <- .ms_ascii_lower(new_files) == .ms_ascii_lower(resolved)
    if (any(taken)) {
      new_file <- new_files[taken][[1]]
      how <- if (identical(new_paths[taken][[1]], entry$path)) {
        ""
      } else if (identical(new_file, resolved)) {
        paste0(" '", kept_file, "' is a link to '", resolved, "'.")
      } else {
        paste0(
          " The names '", basename(resolved), "' and '", basename(new_file),
          "' differ only in case, and a disk that ignores case has one file",
          " for them."
        )
      }
      stop_unchanged(
        paste0(
          "'", kept_file, "' has the mapping set ", id,
          ", which this call does not write, and the call would write the ",
          "mapping set ", ids[taken][[1]], " to the same file.", how
        ),
        paste(
          if (nzchar(how)) {
            "Give the new mapping set from a source file with another name."
          } else {
            paste(
              "Give the new mapping set from a source file with another name,",
              "or write the two mapping sets in one call."
            )
          },
          take_out
        )
      )
    }
    kept[[length(kept) + 1L]] <- .ms_sssom_manifest_entry(
      entry$path,
      checked$bytes,
      checked$mapping_set
    )
  }
  kept
}

# TRUE where the file of an entry is the file that the manifest records, by
# its hash, and the reader refuses it. Then the fault is in the content of the
# set, and not in a file that is missing or changed.
.ms_sssom_kept_file_is_refused <- function(root, entry) {
  if (!is.list(entry) || !.ms_sssom_manifest_safe_path(entry$path)) {
    return(FALSE)
  }
  mapping_path <- file.path(root, entry$path)
  if (!file.exists(mapping_path) || dir.exists(mapping_path)) {
    return(FALSE)
  }
  recorded <- identical(
    digest::digest(file = mapping_path, algo = "sha256"),
    entry$sha256
  )
  recorded && inherits(try(read_sssom_mapping_set(mapping_path), silent = TRUE), "try-error")
}

.ms_sssom_manifest_safe_path <- function(value) {
  length(value) == 1L &&
    !is.na(value) &&
    grepl(
      "^metadata/semantic/[A-Za-z0-9][A-Za-z0-9._-]*\\.sssom\\.tsv$",
      value
    ) &&
    !grepl("(^|/)\\.\\.?(/|$)|\\\\", value)
}

# The manifest of a package as parsed JSON, after the checks that tell if this
# package can read it: it is JSON, and it has the fields and the versions that
# this package knows. The validator below checks the rest.
.ms_sssom_read_manifest <- function(root) {
  manifest_path <- file.path(root, "metadata", "semantic", "mapping-sets.json")
  source <- .ms_sssom_read_bytes(manifest_path, "SSSOM manifest")
  manifest <- tryCatch(
    jsonlite::fromJSON(source$text, simplifyVector = FALSE),
    error = function(error) {
      .ms_sssom_abort(
        "SSSOM manifest at {.file {manifest_path}} is not valid JSON: {conditionMessage(error)}"
      )
    }
  )
  if (!is.list(manifest) ||
      !all(c(
        "schema_version", "sssom_version", "mapping_sets", "provenance"
      ) %in% names(manifest))) {
    .ms_sssom_abort("SSSOM manifest is missing required top-level fields.")
  }
  if (!identical(manifest$schema_version, .ms_sssom_manifest_version) ||
      !identical(manifest$sssom_version, .ms_sssom_version)) {
    .ms_sssom_abort("SSSOM manifest declares an unsupported schema or SSSOM version.")
  }
  manifest
}

# Checks entry `index` of a manifest against its file, and returns the bytes
# of the file and the set that they hold.
.ms_sssom_validate_manifest_entry <- function(root, entry, index) {
  required <- c(
    "path", "sha256", "row_count", "mapping_set_id",
    "mapping_set_version", "license", "subject_source",
    "subject_source_version", "object_source", "object_source_version"
  )
  if (!is.list(entry) || !all(required %in% names(entry))) {
    .ms_sssom_abort("SSSOM manifest mapping-set entry {index} is incomplete.")
  }
  if (!.ms_sssom_manifest_safe_path(entry$path)) {
    .ms_sssom_abort(
      "SSSOM manifest entry {index} does not use a safe relative mapping-set path."
    )
  }
  mapping_path <- file.path(root, entry$path)
  if (!file.exists(mapping_path) || dir.exists(mapping_path)) {
    .ms_sssom_abort("SSSOM manifest references missing file {.file {mapping_path}}.")
  }
  .ms_sssom_assert_contained(root, mapping_path, "SSSOM mapping-set path")
  file_source <- .ms_sssom_read_bytes(mapping_path)
  actual_sha256 <- digest::digest(
    file_source$bytes,
    algo = "sha256",
    serialize = FALSE
  )
  if (!grepl("^[0-9a-f]{64}$", entry$sha256) ||
      !identical(actual_sha256, entry$sha256)) {
    .ms_sssom_abort(
      "SSSOM mapping set {.file {mapping_path}} does not match its manifest SHA-256 hash."
    )
  }

  mapping_set <- read_sssom_mapping_set(mapping_path)
  if (!is.numeric(entry$row_count) || length(entry$row_count) != 1L ||
      is.na(entry$row_count) || entry$row_count < 0 ||
      entry$row_count != as.integer(entry$row_count) ||
      !identical(as.integer(entry$row_count), nrow(mapping_set$mappings))) {
    .ms_sssom_abort(
      "SSSOM mapping set {.file {mapping_path}} does not match its manifest row count."
    )
  }
  for (field in setdiff(required, c("path", "sha256", "row_count"))) {
    if (!identical(entry[[field]], mapping_set$metadata[[field]])) {
      .ms_sssom_abort(
        "SSSOM manifest field {.field {field}} does not match {.file {mapping_path}}."
      )
    }
  }
  list(bytes = file_source$bytes, mapping_set = mapping_set)
}

.ms_sssom_validate_manifest <- function(root) {
  manifest <- .ms_sssom_read_manifest(root)
  # Either implementation's provenance is complete: the mirror writes
  # byte-identical mapping-set artifacts, and its manifest honestly names
  # metasalmonpy as the generator (parity-deviations register, row 11). The
  # accepted writer set is shared with the decomposition and reproducibility
  # validators -- see `R/provenance.R`.
  version_field <- .ms_manifest_provenance_version_field(
    manifest$provenance,
    "write_sdp_sssom"
  )
  # Presence-only rather than `.ms_manifest_provenance_version_ok()`, which the
  # other two validators use: metasalmonpy's `sssom.py` asks exactly
  # `provenance.get(version_key) is None`, and the two readers of the same
  # artifact must accept the same manifests. See the retirement condition on
  # that predicate in `R/provenance.R`.
  provenance_ok <- !is.na(version_field) &&
    !is.null(manifest$provenance[[version_field]])
  if (!provenance_ok) {
    .ms_sssom_abort("SSSOM manifest provenance is incomplete.")
  }
  if (!is.list(manifest$mapping_sets) || length(manifest$mapping_sets) == 0L) {
    .ms_sssom_abort("SSSOM manifest must contain at least one mapping set.")
  }
  paths <- character(length(manifest$mapping_sets))
  ids <- character(length(manifest$mapping_sets))
  for (index in seq_along(manifest$mapping_sets)) {
    entry <- manifest$mapping_sets[[index]]
    .ms_sssom_validate_manifest_entry(root, entry, index)
    paths[[index]] <- entry$path
    ids[[index]] <- entry$mapping_set_id
  }
  if (anyDuplicated(paths) || anyDuplicated(ids)) {
    .ms_sssom_abort("SSSOM manifest contains duplicate paths or mapping_set_id values.")
  }
  if (!identical(ids, sort(ids, method = "radix"))) {
    .ms_sssom_abort("SSSOM manifest mapping sets must be ordered by mapping_set_id.")
  }
  invisible(TRUE)
}

#' Validate SDP SSSOM artifacts
#'
#' Validates either one SSSOM 1.1 embedded-TSV file or an SDP directory. For an
#' SDP directory, the function validates `metadata/semantic/mapping-sets.json`,
#' safe relative paths, byte hashes, row counts, metadata provenance, and every
#' referenced mapping set.
#'
#' @param path Path to an SDP directory or one `.sssom.tsv` mapping set.
#'
#' @return `TRUE`, invisibly, when validation succeeds; otherwise an error.
#' @examples
#' # Validate a self-contained mapping set before placing it in an SDP.
#' mapping_file <- tempfile(fileext = ".sssom.tsv")
#' writeLines(c(
#'   '#sssom_version: "1.1"',
#'   "#curie_map:",
#'   "#  exa: https://example.org/ontology-a/",
#'   "#  exb: https://example.org/ontology-b/",
#'   "#mapping_set_id: https://example.org/mappings/demo",
#'   "#mapping_set_version: 1",
#'   "#license: https://creativecommons.org/licenses/by/4.0/",
#'   "#subject_source: https://example.org/ontology-a/",
#'   "#subject_source_version: 1",
#'   "#object_source: https://example.org/ontology-b/",
#'   "#object_source_version: 1",
#'   paste("subject_id", "subject_label", "predicate_id", "object_id",
#'         "object_label", "mapping_justification", sep = "\t"),
#'   paste("exa:spawner-count", "Spawner count", "skos:exactMatch",
#'         "exb:spawner-count", "Spawner count",
#'         "semapv:ManualMappingCuration", sep = "\t")
#' ), mapping_file, useBytes = TRUE)
#' validate_sdp_sssom(mapping_file)
#' unlink(mapping_file)
#' @export
validate_sdp_sssom <- function(path) {
  if (length(path) != 1L || is.na(path) || !nzchar(path)) {
    .ms_sssom_abort("{.arg path} must name one SDP directory or SSSOM file.")
  }
  if (dir.exists(path)) {
    root <- normalizePath(path, winslash = "/", mustWork = TRUE)
    .ms_sssom_validate_manifest(root)
  } else {
    read_sssom_mapping_set(path, validate = TRUE)
  }
  invisible(TRUE)
}
