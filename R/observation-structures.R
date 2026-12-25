# Measure-specific SDP observation structures ----------------------------
#
# A physical row can contain measures at different logical grains. These
# paired metadata tables declare one virtual observation structure per measure:
# dimensions define the logical key, one measure carries the value, and
# attributes qualify the observation without changing its grain. The role
# names are Data Cube-informed, but this CSV profile is not itself an RDF Data
# Cube Data Structure Definition.

.ms_sdp_observation_structures_path <-
  "metadata/structure/observation_structures.csv"
.ms_sdp_observation_components_path <-
  "metadata/structure/observation_components.csv"
.ms_sdp_observation_structures_columns <- c(
  "dataset_id",
  "table_id",
  "observation_structure_id",
  "structure_label",
  "structure_description"
)
.ms_sdp_observation_components_columns <- c(
  "dataset_id",
  "table_id",
  "observation_structure_id",
  "component_order",
  "column_name",
  "component_role",
  "component_relation_iri",
  "required_when_observed"
)
.ms_sosa_used_procedure <- "http://www.w3.org/ns/sosa/usedProcedure"

.ms_sdp_observation_paths <- function(root) {
  list(
    structures = file.path(root, .ms_sdp_observation_structures_path),
    components = file.path(root, .ms_sdp_observation_components_path)
  )
}

.ms_sdp_observation_parse_logical <- function(value, field) {
  if (is.logical(value)) {
    return(value)
  }
  text <- toupper(trimws(as.character(value)))
  parsed <- rep(NA, length(text))
  parsed[text == "TRUE"] <- TRUE
  parsed[text == "FALSE"] <- FALSE
  if (any(is.na(parsed))) {
    .ms_sdp_extension_abort(
      "{.field {field}} must contain only TRUE or FALSE."
    )
  }
  parsed
}

.ms_sdp_observation_parse_order <- function(value) {
  if (!is.atomic(value)) {
    .ms_sdp_extension_abort(
      "{.field component_order} must be an atomic integer vector."
    )
  }
  numeric <- suppressWarnings(as.numeric(as.character(value)))
  if (any(is.na(numeric)) || any(!is.finite(numeric)) ||
      any(numeric < 1) || any(numeric != floor(numeric))) {
    .ms_sdp_extension_abort(
      "{.field component_order} must contain positive whole numbers."
    )
  }
  as.integer(numeric)
}

.ms_sdp_observation_normalize_structures <- function(structures) {
  structures <- .ms_sdp_extension_validate_closed_rows(
    structures,
    .ms_sdp_observation_structures_columns,
    "structures"
  )
  for (column in .ms_sdp_observation_structures_columns) {
    if (!is.atomic(structures[[column]])) {
      .ms_sdp_extension_abort(
        "Observation-structure column {.field {column}} must be atomic."
      )
    }
    structures[[column]] <- as.character(structures[[column]])
  }
  structures |>
    dplyr::arrange(
      .data$dataset_id,
      .data$table_id,
      .data$observation_structure_id,
      .locale = "C"
    )
}

.ms_sdp_observation_normalize_components <- function(components) {
  components <- .ms_sdp_extension_validate_closed_rows(
    components,
    .ms_sdp_observation_components_columns,
    "components"
  )
  character_columns <- setdiff(
    .ms_sdp_observation_components_columns,
    c("component_order", "required_when_observed")
  )
  for (column in character_columns) {
    if (!is.atomic(components[[column]])) {
      .ms_sdp_extension_abort(
        "Observation-component column {.field {column}} must be atomic."
      )
    }
    components[[column]] <- as.character(components[[column]])
  }
  components$component_order <-
    .ms_sdp_observation_parse_order(components$component_order)
  components$required_when_observed <- .ms_sdp_observation_parse_logical(
    components$required_when_observed,
    "required_when_observed"
  )
  components |>
    dplyr::arrange(
      .data$dataset_id,
      .data$table_id,
      .data$observation_structure_id,
      .data$component_order,
      .locale = "C"
    )
}

.ms_sdp_observation_key <- function(rows) {
  paste(
    rows$dataset_id,
    rows$table_id,
    rows$observation_structure_id,
    sep = "\r"
  )
}

.ms_sdp_observation_column_key <- function(rows) {
  paste(rows$dataset_id, rows$table_id, rows$column_name, sep = "\r")
}

.ms_sdp_observation_structure_rows <- function(rows, structure) {
  rows[
    rows$dataset_id == structure$dataset_id[[1]] &
      rows$table_id == structure$table_id[[1]] &
      rows$observation_structure_id == structure$observation_structure_id[[1]],
    ,
    drop = FALSE
  ]
}

.ms_sdp_observation_validate_required_fields <- function(structures,
                                                         components) {
  for (column in .ms_sdp_observation_structures_columns) {
    if (any(.ms_sdp_extension_is_blank(structures[[column]]))) {
      .ms_sdp_extension_abort(
        "Every observation-structure row requires non-empty {.field {column}}."
      )
    }
  }
  required_components <- setdiff(
    .ms_sdp_observation_components_columns,
    "component_relation_iri"
  )
  for (column in required_components) {
    if (any(.ms_sdp_extension_is_blank(components[[column]]))) {
      .ms_sdp_extension_abort(
        "Every observation-component row requires non-empty {.field {column}}."
      )
    }
  }
  valid_identifier <- "^[A-Za-z_][A-Za-z0-9_]*$"
  if (any(!grepl(valid_identifier, structures$observation_structure_id)) ||
      any(!grepl(valid_identifier, components$observation_structure_id))) {
    .ms_sdp_extension_abort(
      "Every {.field observation_structure_id} must match {.val ^[A-Za-z_][A-Za-z0-9_]*$}."
    )
  }
  if (any(!components$component_role %in%
          c("measure", "dimension", "attribute"))) {
    .ms_sdp_extension_abort(
      "{.field component_role} must be measure, dimension, or attribute."
    )
  }
  relation_present <-
    !.ms_sdp_extension_is_blank(components$component_relation_iri)
  if (any(relation_present & !.ms_sdp_extension_is_absolute_iri(
    components$component_relation_iri
  ))) {
    .ms_sdp_extension_abort(
      "Every non-empty {.field component_relation_iri} must be an absolute IRI."
    )
  }
  invisible(TRUE)
}

# The keys the binding rules below rely on. No rule in `sdp.rules.yaml` states
# them, so they are checked for every package rather than dispatched.
.ms_sdp_observation_validate_keys <- function(root, structures, components,
                                              package) {
  dataset_id <- .ms_sdp_extension_dataset_id(root)
  if (any(structures$dataset_id != dataset_id) ||
      any(components$dataset_id != dataset_id)) {
    .ms_sdp_extension_abort(
      "Observation-structure {.field dataset_id} values must match {.file metadata/dataset.csv}."
    )
  }

  structure_keys <- .ms_sdp_observation_key(structures)
  if (anyDuplicated(structure_keys)) {
    .ms_sdp_extension_abort(
      "{.field observation_structure_id} must be unique within each dataset and table."
    )
  }
  table_keys <- paste(
    package$tables$dataset_id,
    package$tables$table_id,
    sep = "\r"
  )
  structure_table_keys <- paste(
    structures$dataset_id,
    structures$table_id,
    sep = "\r"
  )
  unknown_tables <- unique(structure_table_keys[!structure_table_keys %in% table_keys])
  if (length(unknown_tables) > 0L) {
    .ms_sdp_extension_abort(
      "Observation structures reference a table that is not declared in {.file metadata/tables.csv}."
    )
  }

  component_structure_keys <- .ms_sdp_observation_key(components)
  if (any(!component_structure_keys %in% structure_keys)) {
    .ms_sdp_extension_abort(
      "Observation components reference an unknown observation structure."
    )
  }
  empty <- which(!structure_keys %in% component_structure_keys)
  if (length(empty) > 0L) {
    .ms_sdp_extension_abort(
      "Observation structure {.val {structures$observation_structure_id[[empty[[1]]]]}} has no components."
    )
  }
  invisible(TRUE)
}

# --------------------------------------------------------------------------
# The structure stage of the rule dispatch
# --------------------------------------------------------------------------
#
# One function per `sdp.rules.yaml` rule, registered in `.ms_sdp_rule_checks()`
# (`R/schema-helpers.R`). `context` is `list(structures, components, package)`,
# with the keys above already checked. Each aborts on the first violation.

.ms_sdp_observation_each_structure <- function(context, check) {
  for (index in seq_len(nrow(context$structures))) {
    structure <- context$structures[index, , drop = FALSE]
    check(
      structure,
      .ms_sdp_observation_structure_rows(context$components, structure)
    )
  }
  invisible(TRUE)
}

.ms_sdp_observation_bound_dictionary <- function(context, bound) {
  dictionary <- context$package$dictionary
  dictionary[
    match(
      .ms_sdp_observation_column_key(bound),
      .ms_sdp_observation_column_key(dictionary)
    ),
    ,
    drop = FALSE
  ]
}

.ms_sdp_observation_uses_procedure <- function(components) {
  components$component_relation_iri %in% .ms_sosa_used_procedure
}

# one_measure_per_observation_structure
.ms_check_structure_measures <- function(context) {
  measure_bindings <- character()
  .ms_sdp_observation_each_structure(context, function(structure, bound) {
    measure <- bound[bound$component_role == "measure", , drop = FALSE]
    if (nrow(measure) != 1L) {
      .ms_sdp_extension_abort(
        "Each observation structure must have exactly one measure component."
      )
    }
    measure_key <- .ms_sdp_observation_column_key(measure)
    if (measure_key %in% measure_bindings) {
      .ms_sdp_extension_abort(
        "A measurement column can be the measure of at most one observation structure."
      )
    }
    measure_bindings <<- c(measure_bindings, measure_key)
  })

  # Once the optional extension is present it is a complete measure-level
  # structural inventory, not a selective annotation. Partial coverage would
  # leave consumers unable to tell whether an omitted measure shares a table
  # grain or was simply forgotten.
  dictionary <- context$package$dictionary
  measurements <- dictionary[
    dictionary$column_role %in% "measurement",
    ,
    drop = FALSE
  ]
  unbound <- measurements[
    !.ms_sdp_observation_column_key(measurements) %in% measure_bindings,
    ,
    drop = FALSE
  ]
  if (nrow(unbound) > 0L) {
    missing_labels <- paste(unbound$table_id, unbound$column_name, sep = ".")
    .ms_sdp_extension_abort(c(
      "When observation structures are present, every measurement column must be bound as exactly one measure.",
      "x" = "Not bound as a measure: {.field {missing_labels}}."
    ))
  }
  invisible(TRUE)
}

# observation_components_reference_columns
.ms_check_component_columns <- function(context) {
  dictionary_keys <- .ms_sdp_observation_column_key(context$package$dictionary)
  if (any(!.ms_sdp_observation_column_key(context$components) %in% dictionary_keys)) {
    .ms_sdp_extension_abort(
      "Observation components must reference columns in the same declared table."
    )
  }
  .ms_sdp_observation_each_structure(context, function(structure, bound) {
    roles <- .ms_sdp_observation_bound_dictionary(context, bound)$column_role
    if (any(bound$component_role == "measure" & !roles %in% "measurement")) {
      .ms_sdp_extension_abort(
        "Every measure component must bind a {.val measurement} dictionary column."
      )
    }
    used_procedure <- .ms_sdp_observation_uses_procedure(bound)
    if (any(used_procedure & bound$component_role != "attribute")) {
      .ms_sdp_extension_abort(
        "A {.val sosa:usedProcedure} component must have the attribute role."
      )
    }
    if (any(used_procedure & !roles %in% "categorical")) {
      .ms_sdp_extension_abort(
        "A {.val sosa:usedProcedure} component must bind a categorical dictionary column."
      )
    }
  })
}

# observation_component_order
.ms_check_component_order <- function(context) {
  .ms_sdp_observation_each_structure(context, function(structure, bound) {
    if (anyDuplicated(bound$component_order)) {
      .ms_sdp_extension_abort(
        "{.field component_order} must be unique within each observation structure."
      )
    }
    if (!identical(sort(bound$component_order), seq_len(nrow(bound)))) {
      .ms_sdp_extension_abort(
        "{.field component_order} must be contiguous from 1 within each observation structure."
      )
    }
    if (anyDuplicated(bound$column_name)) {
      .ms_sdp_extension_abort(
        "A column can be bound at most once within an observation structure."
      )
    }
  })
}

# Lexical form for an already-typed column.
#
# Since 0.2.0 the structure checks read resources through
# `read_salmon_datapackage()`, which types each column from the dictionary, so
# these normalizers no longer receive raw CSV text. `as.character()` on the
# typed vectors is not the identity: `as.character()` of a POSIXct is
# `"2024-01-31 10:00:00"` — a space, no `T`, no zone — which the ISO-8601
# pattern below can never match, so every datetime-typed observation dimension
# was rejected. Format the temporal classes in the canonical lexical form the
# validators expect instead; character input is untouched, so genuinely
# malformed text still fails its pattern.
#
# This helper is retired when `value_type` stops having temporal and numeric
# members, or when the validators stop comparing typed columns against lexical
# patterns and against the text in `metadata/codes.csv`.
.ms_sdp_observation_typed_character <- function(values) {
  # Year rendered by R/platform-time.R rather than strftime: glibc leaves `%Y`
  # unpadded, and the lexical patterns these strings are matched against below
  # all require exactly four year digits -- so on Linux a valid year-1 date
  # would be rejected as malformed while the same call passed on macOS.
  if (inherits(values, "POSIXt")) {
    text <- .ms_iso_stamp(values, "-%m-%dT%H:%M:%SZ", tz = "UTC")
    text[is.na(values)] <- NA_character_
    return(text)
  }
  if (inherits(values, "Date")) {
    text <- .ms_iso_date(values)
    text[is.na(values)] <- NA_character_
    return(text)
  }
  # A number is rendered as the token `metadata/codes.csv` holds.
  # `as.character()` of the double 100000 is "1e+05", so a `sosa:usedProcedure`
  # column of numbers had its code 100000 reported as unregistered, and an
  # `integer` component holding 100000 failed the integer pattern (hub B-477).
  # `.ms_sdp_observation_number_tokens()` says which text each number gets.
  #
  # `integer64` keeps `as.character()`: only bit64's own method knows what its
  # bits mean, and `as.numeric()` would round it past 2^53.
  if (is.numeric(values) && !inherits(values, "integer64")) {
    # Render each distinct value once, so a long column of few codes costs the
    # same as a short one. `as.numeric()` first: an integer vector gets the
    # same tokens as the doubles of the same value, and names are dropped.
    numbers <- as.numeric(values)
    distinct <- unique(numbers)
    tokens <- .ms_sdp_observation_number_tokens(distinct)
    return(tokens[match(numbers, distinct)])
  }
  as.character(values)
}

# Plain decimal text of finite numbers at `digits` significant digits.
#
# `sprintf()` rounds the binary value correctly and reads neither `OutDec` nor
# `scipen`. "%g" drops trailing zeros and writes an exponent for a number below
# 0.0001 or with more integer digits than `digits`; the exponent is taken away
# here by moving the decimal point in the text, so no arithmetic touches the
# digits. `keep_zeros = TRUE` ("%#g") keeps the trailing zeros: every one of
# the `digits` digits is then written.
#
# One function makes every text that `.ms_sdp_observation_number_tokens()`
# compares, so there two of these texts are equal exactly when they are the
# same decimal number.
.ms_sdp_observation_plain_number <- function(numbers, digits,
                                             keep_zeros = FALSE) {
  flag <- if (isTRUE(keep_zeros)) "#" else ""
  text <- sprintf(paste0("%", flag, ".", digits, "g"), numbers)
  scientific <- grepl("e", text, fixed = TRUE)
  if (!any(scientific)) {
    return(text)
  }
  mantissa <- sub("e.*$", "", text[scientific])
  exponent <- as.integer(sub("^.*e", "", text[scientific]))
  figures <- gsub("[-.]", "", mantissa)
  # "%g" writes a positive exponent only when it is at least `digits`, so all
  # the figures are in the integer part and the rest of it is zeros.
  body <- ifelse(
    exponent < 0L,
    paste0("0.", strrep("0", pmax(-exponent - 1L, 0L)), figures),
    paste0(figures, strrep("0", pmax(exponent - nchar(figures) + 1L, 0L)))
  )
  text[scientific] <- paste0(ifelse(startsWith(mantissa, "-"), "-", ""), body)
  text
}

# The reader of rule 1 in `.ms_sdp_observation_number_tokens()`: the call that
# `.ms_convert_declared_tokens()` makes for a number column. The locale is
# given, so a session default with another decimal mark changes nothing.
.ms_sdp_observation_read_double <- function(text) {
  readr::parse_double(text, locale = readr::locale())
}

# The doubles next to `numbers`, as a matrix with one row for each number.
#
# `log2()` can round up to the next whole number just below a power of two, and
# then `.ms_double_spacing()` is twice the real step. The half steps cover that
# case and the smaller step below a power of two. A candidate that is not a
# double rounds to `numbers` or to a neighbour, so the four columns always hold
# both neighbours and never a double further away than two steps.
.ms_sdp_observation_number_neighbours <- function(numbers) {
  step <- .ms_double_spacing(numbers)
  cbind(numbers - step, numbers - step / 2, numbers + step / 2, numbers + step)
}

# Which doubles get their text of 15 digits or fewer although `read_short` read
# that text as another double.
#
# `owner` is what `read_long` reads from the text of its own 15 digits, and
# `gave` is what `read_short` reads from that text. The answer is `TRUE` when
# both of these hold:
# - `gave` does not have the text as its own 15 digits. `read_short` then did
#   not read all the digits: two texts of 15 digits are at least four doubles
#   apart, so a reader that is a step off still gives a double with the same
#   15 digits. If `gave` has the text, it keeps it by rule 1.
# - No double next to `owner` rounds to the text at 17 digits. Such a double is
#   the correctly rounded double of the text, and `read_long` was one step
#   off. It asks this function about `owner` too, and takes zeros at the end
#   when `owner` does not see it.
#
# `read_long` reads one double from a text, so no second double can pass.
#
# The numbers are compared as "%e" texts, which have one digit before the
# decimal point and all the others after it: two of them are equal exactly
# when the rounded numbers are equal, and two zeros make 15 digits a text of
# 17. The plain texts would say the same, but each one is as long as the
# number is small.
#
# Retire this function when readr reads every digit of a plain number: `gave`
# then has the text as its own 15 digits, and rule 1 decides.
.ms_sdp_observation_owns_unread_text <- function(owner, gave) {
  fifteen <- sprintf("%.14e", owner)
  keeps <- !is.na(gave) & sprintf("%.14e", gave) == fifteen
  beside <- .ms_sdp_observation_number_neighbours(owner)
  # A half step from `owner` can round back to `owner`, which is not beside
  # itself.
  other <- beside != owner
  beside[] <- sprintf("%.16e", as.vector(beside))
  nearer <- rowSums(
    other & beside == sub("e", "00e", fifteen, fixed = TRUE)
  ) > 0
  !keeps & !nearer
}

# One text for each number, to compare a typed data column with the text in
# `metadata/codes.csv`, and to show the number in a message.
#
# Two rules decide the text.
#
# 1. It is the text the data file held. `read_salmon_datapackage()` reads a
#    number column with `readr::parse_double()`, and takes a text of at most 15
#    significant digits below 1e16 without a further check. So the text of 15
#    significant digits is the token when the same reader reads it back as the
#    same double. Base R's `as.numeric()` is the wrong judge here: it reads
#    "0.005754" as the double one step above the one readr gives, so the code
#    0.005754 was shown as 0.0057539999999999996 and reported as unregistered.
#
#    readr keeps only the first 18 digit characters of a plain number, leading
#    zeros included. So it reads a text with more than 17 decimal places as
#    another number, and this has two effects:
#    - A data file that holds such a text gives another number, and the token
#      is the text of that number.
#    - A data file that holds the number with an exponent (0.000993686068803072
#      as "9.93686068803072e-4", which is how readr writes it) gives the right
#      number, but readr does not read its plain text back, so the test above
#      cannot pass. `.ms_sdp_observation_owns_unread_text()` gives the text to
#      the double that `as.numeric()` reads from it. This number had the
#      16 digits 0.0009936860688030721 before, and its code was reported as
#      unregistered.
# 2. Two doubles that differ never get one token. Each kind of text has one
#    owner, and the kinds cannot be confused:
#    - 15 digits or fewer: the double that readr reads from the text, when
#      the text is the 15 digits of that double. If it is not, readr did not
#      read all the digits, and the text goes to the double whose rounding to
#      17 digits is this text. If there is none next to it, the double that
#      `as.numeric()` reads from the text
#      (`.ms_sdp_observation_owns_unread_text()`).
#    - 16 digits: the double whose rounding to 17 digits is this text, which is
#      the correctly rounded double of the text. If there is none next to it,
#      the double that `as.numeric()` reads from the text. The reader accepts
#      a text of more than 15 digits only when it is the shortest text that
#      `as.numeric()` reads back (`.ms_numeric_tokens_lossy()`). So this is the
#      text the data file held when the file held a text of 16 digits. A number
#      can get 16 digits although the file held fewer: the file held it with
#      an exponent, and readr read that text as a double beside the nearest
#      one.
#    - 17 digits: the double that rounds to them. No two doubles round to the
#      same 17 significant digits.
#    - 17 digits with zeros at the end (0.0057540000000000000): a double whose
#      shorter text belongs to another double, because readr or `as.numeric()`
#      does not read that text as the nearest double. No other kind ends in a
#      zero after the decimal point.
#    - 1e16 and more: every such double is a whole number, and the token is
#      its exact value (1e23 is 99999999999999991611392). metasalmonpy gives
#      the same text below 1e28, and keeps 28 significant digits from there.
#      Below 1e16 a token has at most 16 integer digits.
#
# -0 and 0 are equal and are both "0". `NA` and `NaN` have no token.
#
# `read_short` and `read_long` are the two readers of rule 2. They are
# arguments so that a test can give a reader that is wrong, and show that the
# tokens stay distinct: on a platform without `long double`, `as.numeric()`
# can be more than one step from the nearest double.
#
# `.ms_format_number_token()` stays the renderer of every other comparison,
# where both sides go through it. It is not used here, because it asks
# `as.numeric()` at 15 digits too and returns its last text unchecked.
.ms_sdp_observation_number_tokens <- function(
    numbers,
    read_short = .ms_sdp_observation_read_double,
    read_long = as.numeric) {
  plain <- .ms_sdp_observation_plain_number
  tokens <- rep(NA_character_, length(numbers))
  known <- !is.na(numbers)
  tokens[known & numbers == Inf] <- "Inf"
  tokens[known & numbers == -Inf] <- "-Inf"
  tokens[known & numbers == 0] <- "0"
  finite <- is.finite(numbers) & numbers != 0
  whole <- finite & abs(numbers) >= 1e16
  tokens[whole] <- sprintf("%.0f", numbers[whole])
  rows <- which(finite & !whole)
  if (length(rows) == 0L) {
    return(tokens)
  }

  # Rule 1, in one vectorised pass: ordinary data stops here. Every text is a
  # plain decimal, so the reader has nothing to warn about; a warning would be
  # noise from inside a validator all the same.
  value <- numbers[rows]
  short <- plain(value, 15L)
  read_back <- suppressWarnings(read_short(short))
  token <- short
  rest <- which(is.na(read_back) | read_back != value)
  if (length(rest) == 0L) {
    tokens[rows] <- token
    return(tokens)
  }

  # The numbers that need more than 15 digits, or whose 15 digits the reader
  # reads as another double.
  value <- value[rest]
  short <- short[rest]
  read_back <- read_back[rest]
  sixteen <- plain(value, 16L)
  seventeen <- plain(value, 17L)
  base_read <- suppressWarnings(read_long(sixteen))
  # Equal texts are equal numbers, so these two say how many digits the
  # nearest decimal of 16 and of 17 digits really has.
  has_sixteen <- sixteen != short
  exact <- seventeen == sixteen

  # Default: the 17 digits, which no other double shares.
  long <- seventeen

  # 15 digits or fewer, and `read_short` did not read all of them. The text
  # goes to the double that `read_long` reads from it. Without a 16th digit
  # `sixteen` is `short`, and `base_read` is already that double.
  short_read <- base_read
  more <- which(has_sixteen)
  short_read[more] <- suppressWarnings(read_long(short[more]))
  unread <- rep(FALSE, length(value))
  rounded <- which(!is.na(short_read) & short_read == value)
  if (length(rounded) > 0L) {
    unread[rounded] <- .ms_sdp_observation_owns_unread_text(
      value[rounded],
      read_back[rounded]
    )
    long[unread] <- short[unread]
  }

  # 16 digits, and `read_long` reads them back as this double. The text goes
  # to this double unless a neighbour rounds to it at 17 digits: that
  # neighbour is the nearest double, and `read_long` was one step off.
  verified <- which(!unread & has_sixteen & !exact & !is.na(base_read) &
                      base_read == value)
  if (length(verified) > 0L) {
    beside <- .ms_sdp_observation_number_neighbours(value[verified])
    beside[] <- plain(as.vector(beside), 17L)
    owned <- rowSums(beside == sixteen[verified]) > 0
    long[verified[!owned]] <- sixteen[verified[!owned]]
  }

  # The nearest decimal has 16 digits or fewer, so this double is the
  # correctly rounded double of that text. It keeps the text unless the
  # reader of that kind of text gives the text to another double, which then
  # owns it by the rules above. This double then gets all 17 digits.
  nearest <- which(exact & !unread)
  if (length(nearest) > 0L) {
    other <- ifelse(
      has_sixteen[nearest],
      base_read[nearest],
      read_back[nearest]
    )
    taken <- rep(FALSE, length(nearest))
    check <- which(is.finite(other) & other != value[nearest])
    if (length(check) > 0L) {
      at <- nearest[check]
      rival <- other[check]
      wants <- ifelse(
        has_sixteen[at],
        plain(rival, 16L) == sixteen[at],
        plain(rival, 15L) == short[at]
      )
      # A 16 digit rival gives way when it sees this double beside it (the
      # block above). It keeps the text only when it does not see it.
      seen <- rowSums(
        .ms_sdp_observation_number_neighbours(rival) == value[at]
      ) > 0
      taken[check] <- wants & !(has_sixteen[at] & seen)
    }
    # A text of 15 digits or fewer has a second rival: the double that
    # `read_long` reads from it, which has the text when `read_short` did not
    # read all the digits and it does not see this double beside it.
    check <- which(!has_sixteen[nearest] & !taken &
                     is.finite(base_read[nearest]) &
                     base_read[nearest] != value[nearest])
    if (length(check) > 0L) {
      at <- nearest[check]
      rival <- base_read[at]
      taken[check] <- plain(rival, 15L) == short[at] &
        .ms_sdp_observation_owns_unread_text(rival, read_back[at])
    }
    padded <- nearest[taken]
    long[padded] <- plain(value[padded], 17L, keep_zeros = TRUE)
  }

  token[rest] <- long
  tokens[rows] <- token
  tokens
}

# Parse an ISO-8601 instant of the exact shape the validators accept.
#
# `as.POSIXct()` has no ISO-8601 entry in its default format list: given
# `"2024-01-31T10:00:00Z"` it falls through to `"%Y-%m-%d"`, silently returning
# midnight and discarding the time of day. Two distinct instants on one date
# then produce one grain key, so a genuine invariance violation goes unreported
# and a legitimate sub-daily series looks self-contradictory. Parse the
# already-validated shape explicitly and fold the zone offset into UTC.
#
# This helper is retired when base R gains a default ISO-8601 datetime format,
# or when the validators stop round-tripping instants through text.
.ms_sdp_observation_parse_iso_datetime <- function(text) {
  stamp <- substr(text, 1L, 19L)
  zone <- substring(text, 20L)
  parsed <- as.POSIXct(stamp, tz = "UTC", format = "%Y-%m-%dT%H:%M:%S")
  offset <- rep(0, length(text))
  shifted <- which(!is.na(zone) & nzchar(zone) & zone != "Z")
  if (length(shifted) > 0L) {
    direction <- ifelse(substr(zone[shifted], 1L, 1L) == "-", -1, 1)
    hours <- suppressWarnings(as.integer(substr(zone[shifted], 2L, 3L)))
    minutes <- suppressWarnings(as.integer(substr(zone[shifted], 5L, 6L)))
    offset[shifted] <- direction * (hours * 3600 + minutes * 60)
  }
  parsed - offset
}

.ms_sdp_observation_normalize_typed_values <- function(values, value_type,
                                                       column_name) {
  value_type <- tolower(trimws(as.character(value_type[[1]])))
  # A numeric column under a numeric type is already parsed, so its doubles are
  # compared as they are, which is what metasalmonpy does. Text in between
  # would cost one rendering and one parse for each distinct value of a measure
  # column, to arrive at the same doubles.
  numbers <- NULL
  if (value_type %in% c("integer", "number") && is.numeric(values) &&
      !inherits(values, "integer64")) {
    numbers <- as.numeric(values)
    # NaN is missing too, as it already is to `.ms_sdp_extension_is_blank()`,
    # which the callers apply to the column to find the observed rows.
    blank <- is.na(numbers)
    normalized <- rep("", length(numbers))
  } else {
    text <- .ms_sdp_observation_typed_character(values)
    blank <- .ms_sdp_extension_is_blank(text)
    normalized <- text
    normalized[blank] <- ""
  }
  present <- which(!blank)
  if (length(present) == 0L) {
    return(normalized)
  }

  fail_type <- function() {
    .ms_sdp_extension_abort(c(
      "Observation component values do not match their dictionary {.field value_type}.",
      "x" = "Column {.field {column_name}} declares {.val {value_type}}."
    ))
  }
  if (identical(value_type, "integer")) {
    if (is.null(numbers)) {
      valid <- grepl("^[+-]?[0-9]+$", text[present])
      parsed <- suppressWarnings(as.numeric(text[present]))
    } else {
      valid <- TRUE
      parsed <- numbers[present]
    }
    if (any(!valid) || any(!is.finite(parsed)) || any(parsed != floor(parsed))) {
      fail_type()
    }
    normalized[present] <- format(
      parsed,
      scientific = FALSE,
      trim = TRUE,
      digits = 22
    )
  } else if (identical(value_type, "number")) {
    parsed <- if (is.null(numbers)) {
      suppressWarnings(as.numeric(text[present]))
    } else {
      numbers[present]
    }
    if (any(!is.finite(parsed))) {
      fail_type()
    }
    # Numeric equality, not source lexical form, determines grain/invariance.
    normalized[present] <- vapply(parsed, function(value) {
      if (identical(value, 0) || identical(value, -0)) {
        return("0")
      }
      format(value, scientific = FALSE, trim = TRUE, digits = 17)
    }, character(1))
  } else if (identical(value_type, "boolean")) {
    parsed <- toupper(trimws(text[present]))
    if (any(!parsed %in% c("TRUE", "FALSE"))) {
      fail_type()
    }
    normalized[present] <- parsed
  } else if (identical(value_type, "date")) {
    valid <- grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", text[present])
    parsed <- suppressWarnings(as.Date(text[present]))
    if (any(!valid) || any(is.na(parsed))) {
      fail_type()
    }
    # These normalized values are written into the observation-structure CSVs,
    # so an unpadded year is a byte difference between platforms -- and it fails
    # the very `[0-9]{4}` pattern the input was just checked against, so the
    # output of one normalization would not survive a second. See
    # R/platform-time.R.
    normalized[present] <- .ms_iso_date(parsed)
  } else if (identical(value_type, "datetime")) {
    valid <- grepl(
      "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:Z|[+-][0-9]{2}:[0-9]{2})$",
      text[present],
      perl = TRUE
    )
    parsed <- suppressWarnings(
      .ms_sdp_observation_parse_iso_datetime(text[present])
    )
    if (any(!valid) || any(is.na(parsed))) {
      fail_type()
    }
    normalized[present] <- .ms_iso_stamp(
      parsed,
      "-%m-%dT%H:%M:%SZ",
      tz = "UTC"
    )
  } else if (!identical(value_type, "string")) {
    fail_type()
  }
  normalized
}

.ms_sdp_observation_cast_typed_values <- function(values, value_type,
                                                  column_name) {
  normalized <- .ms_sdp_observation_normalize_typed_values(
    values,
    value_type,
    column_name
  )
  blank <- normalized == ""
  value_type <- tolower(trimws(as.character(value_type[[1]])))
  if (identical(value_type, "integer")) {
    parsed <- suppressWarnings(as.numeric(normalized))
    parsed[blank] <- NA_real_
    if (all(
      is.na(parsed) |
        (parsed >= -.Machine$integer.max & parsed <= .Machine$integer.max)
    )) {
      return(as.integer(parsed))
    }
    return(parsed)
  }
  if (identical(value_type, "number")) {
    parsed <- suppressWarnings(as.numeric(normalized))
    parsed[blank] <- NA_real_
    return(parsed)
  }
  if (identical(value_type, "boolean")) {
    parsed <- normalized == "TRUE"
    parsed[blank] <- NA
    return(parsed)
  }
  if (identical(value_type, "date")) {
    parsed <- as.Date(normalized)
    parsed[blank] <- as.Date(NA)
    return(parsed)
  }
  if (identical(value_type, "datetime")) {
    parsed <- .ms_sdp_observation_parse_iso_datetime(normalized)
    parsed[blank] <- as.POSIXct(NA, tz = "UTC")
    return(parsed)
  }
  normalized[blank] <- NA_character_
  normalized
}

.ms_sdp_observation_validate_procedure_codes <- function(
    structure, bound, data, observed_rows, codes) {
  procedure_components <- bound[
    .ms_sdp_observation_uses_procedure(bound), , drop = FALSE
  ]
  for (procedure_index in seq_len(nrow(procedure_components))) {
    column <- procedure_components$column_name[[procedure_index]]
    enumerated <- codes[
      codes$dataset_id == structure$dataset_id[[1]] &
        codes$table_id == structure$table_id[[1]] &
        codes$column_name == column &
        !.ms_sdp_extension_is_blank(codes$code_value),
      ,
      drop = FALSE
    ]
    if (anyDuplicated(as.character(enumerated$code_value))) {
      .ms_sdp_extension_abort(
        "Enumerated {.val sosa:usedProcedure} code values must be unique per column."
      )
    }
    for (code_index in seq_len(nrow(enumerated))) {
      code_value <- as.character(enumerated$code_value[[code_index]])
      method_iri <- as.character(enumerated$term_iri[[code_index]])
      if (.ms_sdp_extension_is_blank(method_iri)) {
        .ms_sdp_extension_abort(c(
          "Every enumerated {.val sosa:usedProcedure} code must resolve through exactly one {.file metadata/codes.csv} row with a {.field term_iri}.",
          "x" = "Column {.field {column}}, code {.val {code_value}}."
        ))
      }
      # sdp-0.3.0: procedures resolve to the shared vocabulary directly, so
      # the check is IRI shape, not membership in a per-package registry.
      if (!.ms_sdp_extension_is_absolute_iri(method_iri)) {
        .ms_sdp_extension_abort(c(
          "An enumerated {.val sosa:usedProcedure} code must resolve to an absolute shared-vocabulary IRI.",
          "x" = "Column {.field {column}}, code {.val {code_value}}, term {.val {method_iri}}."
        ))
      }
    }

    # Typed lexical form, for the same reason the normalizers use it: the
    # column arrives typed from `read_salmon_datapackage()` and is compared
    # against the character text in `metadata/codes.csv`.
    observed_values <- unique(
      .ms_sdp_observation_typed_character(data[[column]][observed_rows])
    )
    observed_values <- observed_values[
      !.ms_sdp_extension_is_blank(observed_values)
    ]
    missing_values <- setdiff(
      observed_values,
      as.character(enumerated$code_value)
    )
    if (length(missing_values) > 0L) {
      .ms_sdp_extension_abort(c(
        "Every observed {.val sosa:usedProcedure} code must resolve through exactly one {.file metadata/codes.csv} row with a registered {.field term_iri}.",
        "x" = "Column {.field {column}}, unregistered code(s) {.val {missing_values}}."
      ))
    }
  }
  invisible(TRUE)
}

.ms_sdp_observation_data <- function(context, structure) {
  table_id <- structure$table_id[[1]]
  data <- context$package$resources[[table_id]]
  if (is.null(data)) {
    .ms_sdp_extension_abort(
      "Could not load data table {.val {table_id}} for observation-structure validation."
    )
  }
  data
}

# The rows in which a structure's measure is observed. Every structure has a
# measure here because `one_measure_per_observation_structure` comes before the
# rules that call this in `sdp.rules.yaml`, and it stops at a structure without
# one. A schema that drops or reorders that rule would fail here instead.
.ms_sdp_observation_observed_rows <- function(bound, data) {
  measure <- bound$column_name[bound$component_role == "measure"][[1]]
  which(!.ms_sdp_extension_is_blank(data[[measure]]))
}

# methods_are_sosa_procedures: the shape of a table-constant procedure, which
# lives in tables.csv$method_iri and points straight at the shared vocabulary.
# Whether the vocabulary agrees is `.ms_check_method_placements()`; this half
# also guards `write_sdp_observation_structures()`, which stays offline.
.ms_check_table_method_shape <- function(context) {
  tables <- context$package$tables
  static_methods <- if ("method_iri" %in% names(tables)) {
    unique(as.character(tables$method_iri))
  } else {
    character()
  }
  static_methods <- static_methods[
    !.ms_sdp_extension_is_blank(static_methods)
  ]
  invalid_static <- static_methods[
    !.ms_sdp_extension_is_absolute_iri(static_methods)
  ]
  if (length(invalid_static) > 0L) {
    .ms_sdp_extension_abort(c(
      "Every table-level {.field method_iri} must be an absolute shared-vocabulary IRI.",
      "x" = "Invalid {.field method_iri}: {.val {invalid_static}}."
    ))
  }
  invisible(TRUE)
}

# row_varying_procedures_use_codes: every code of a bound column has a term.
# Whether each term is a method is `.ms_check_procedure_code_terms()`.
.ms_check_procedure_codes <- function(context) {
  codes <- context$package$codes %||% tibble::tibble(
    dataset_id = character(),
    table_id = character(),
    column_name = character(),
    code_value = character(),
    term_iri = character()
  )
  .ms_sdp_observation_each_structure(context, function(structure, bound) {
    data <- .ms_sdp_observation_data(context, structure)
    .ms_sdp_observation_validate_procedure_codes(
      structure,
      bound,
      data,
      .ms_sdp_observation_observed_rows(bound, data),
      codes
    )
  })
}

# dimensions_define_measure_grain
.ms_check_measure_grain <- function(context) {
  .ms_sdp_observation_each_structure(context, function(structure, bound) {
    if (!any(bound$component_role == "dimension")) {
      .ms_sdp_extension_abort(
        "Each observation structure must have at least one dimension component."
      )
    }
    structural <- bound$component_role %in% c("measure", "dimension")
    if (any(structural & !bound$required_when_observed)) {
      .ms_sdp_extension_abort(
        "Measure and dimension components must set {.field required_when_observed} to TRUE."
      )
    }

    table_id <- structure$table_id[[1]]
    data <- .ms_sdp_observation_data(context, structure)
    observed_rows <- .ms_sdp_observation_observed_rows(bound, data)
    if (length(observed_rows) == 0L) {
      return(invisible(TRUE))
    }

    required <- bound$column_name[bound$required_when_observed]
    for (column in required) {
      missing <- observed_rows[.ms_sdp_extension_is_blank(data[[column]][observed_rows])]
      if (length(missing) > 0L) {
        .ms_sdp_extension_abort(c(
          "A required observation component is empty where its measure is observed.",
          "x" = "Table {.val {table_id}}, structure {.val {structure$observation_structure_id[[1]]}}, column {.field {column}}, data row(s) {.val {missing + 1L}}."
        ))
      }
    }

    bound_dictionary <- .ms_sdp_observation_bound_dictionary(context, bound)
    normalized_components <- lapply(seq_len(nrow(bound)), function(component_index) {
      column <- bound$column_name[[component_index]]
      .ms_sdp_observation_normalize_typed_values(
        data[[column]][observed_rows],
        bound_dictionary$value_type[[component_index]],
        column
      )
    })
    names(normalized_components) <- bound$column_name

    dimensions <- bound$column_name[bound$component_role == "dimension"]
    attributes <- bound$column_name[bound$component_role == "attribute"]
    grain_values <- tibble::as_tibble(normalized_components[dimensions])
    grain_keys <- vapply(seq_len(nrow(grain_values)), function(row) {
      jsonlite::toJSON(
        as.list(grain_values[row, , drop = FALSE]),
        auto_unbox = TRUE,
        null = "null",
        na = "null"
      )
    }, character(1))
    measure <- bound$column_name[bound$component_role == "measure"]
    invariants <- c(measure, attributes)
    for (grain_key in unique(grain_keys)) {
      positions <- which(grain_keys == grain_key)
      normalized <- normalized_components[invariants]
      normalized <- lapply(normalized, function(column) column[positions])
      value_keys <- do.call(paste, c(normalized, sep = "\r"))
      if (length(unique(value_keys)) > 1L) {
        .ms_sdp_extension_abort(c(
          "Repeated observations at one declared dimension grain are not invariant.",
          "x" = "Table {.val {table_id}}, structure {.val {structure$observation_structure_id[[1]]}}, dimension tuple {.val {grain_key}} has conflicting measure or attribute values."
        ))
      }
    }
  })
}

# How `datapackage.json` declares the paired files: the entries both writers
# produce (`write_sdp_observation_structures()` and
# `write_salmon_datapackage()`) and validation requires.
.ms_sdp_observation_descriptor_resources <- function() {
  list(
    .ms_sdp_extension_resource(
      "sdp_observation_structures",
      .ms_sdp_observation_structures_path,
      "SDP observation structures metadata",
      paste(
        "Optional logical observation structures that declare the grain",
        "of individual measures in wide or mixed-grain tables."
      ),
      "observation_structures.schema.json"
    ),
    .ms_sdp_extension_resource(
      "sdp_observation_components",
      .ms_sdp_observation_components_path,
      "SDP observation components metadata",
      paste(
        "Ordered bindings from table columns to the measure, dimensions,",
        "and attributes of a logical observation structure."
      ),
      "observation_components.schema.json"
    )
  )
}

.ms_sdp_observation_descriptor_metadata <- function() {
  list(
    observationStructures = .ms_sdp_observation_structures_path,
    observationComponents = .ms_sdp_observation_components_path
  )
}

.ms_sdp_observation_validate_descriptor <- function(root) {
  descriptor_path <- file.path(root, "datapackage.json")
  if (.ms_sdp_extension_is_symlink(descriptor_path)) {
    .ms_sdp_extension_abort("Refusing symlinked {.file datapackage.json}.")
  }
  if (!file.exists(descriptor_path)) {
    return(invisible(TRUE))
  }
  descriptor <- tryCatch(
    jsonlite::read_json(descriptor_path, simplifyVector = FALSE),
    error = function(error) {
      .ms_sdp_extension_abort(
        "Could not parse {.file datapackage.json}: {conditionMessage(error)}"
      )
    }
  )
  purrr::walk(
    .ms_sdp_observation_descriptor_resources(),
    ~ .ms_sdp_extension_validate_descriptor_resource(descriptor, .x)
  )
  if (!identical(
        descriptor$sdp$metadata$observationStructures %||% NULL,
        .ms_sdp_observation_structures_path
      ) ||
      !identical(
        descriptor$sdp$metadata$observationComponents %||% NULL,
        .ms_sdp_observation_components_path
      )) {
    .ms_sdp_extension_abort(
      "{.file datapackage.json} must declare both paired observation-structure metadata resources."
    )
  }
  invisible(TRUE)
}

.ms_sdp_observation_validate_rows <- function(root, structures, components,
                                               check_descriptor = TRUE) {
  if (nrow(structures) == 0L || nrow(components) == 0L) {
    .ms_sdp_extension_abort(
      "Present observation-structure files must each contain at least one row."
    )
  }
  .ms_sdp_observation_validate_required_fields(structures, components)
  package <- read_salmon_datapackage(root)
  .ms_sdp_observation_validate_keys(root, structures, components, package)
  .ms_run_sdp_rule_checks(
    "structure",
    list(structures = structures, components = components, package = package)
  )
  if (isTRUE(check_descriptor)) {
    .ms_sdp_observation_validate_descriptor(root)
  }
  invisible(TRUE)
}

# observation_structure_files_are_paired
.ms_check_structure_files_paired <- function(context) {
  if (xor(context$present[[1]], context$present[[2]])) {
    .ms_sdp_extension_abort(
      "{.file observation_structures.csv} and {.file observation_components.csv} must be present together."
    )
  }
  invisible(TRUE)
}

.ms_sdp_observation_assert_paired <- function(root, require_present = TRUE) {
  paths <- .ms_sdp_observation_paths(root)
  present <- vapply(paths, file.exists, logical(1))
  symlink <- vapply(paths, .ms_sdp_extension_is_symlink, logical(1))
  if (any(symlink)) {
    .ms_sdp_extension_abort(
      "Refusing symlinked observation-structure metadata files."
    )
  }
  .ms_run_sdp_rule_checks("structure_files", list(present = present))
  if (isTRUE(require_present) && !all(present)) {
    .ms_sdp_extension_abort(
      "The paired observation-structure metadata files are absent."
    )
  }
  invisible(all(present))
}

# Returns the validated structures and components, or NULL when the package has
# none.
.ms_validate_optional_sdp_observation_metadata <- function(path) {
  root <- .ms_sdp_extension_root(path)
  methods_path <- file.path(root, .ms_sdp_methods_path)
  if (file.exists(methods_path) ||
      .ms_sdp_extension_is_symlink(methods_path)) {
    .ms_sdp_extension_abort(c(
      "{.file metadata/methods.csv} is an sdp-0.2.0 registry; sdp-0.3.0 packages must not carry one.",
      "i" = "Run {.fun migrate_sdp_methods} to relocate its content and remove it."
    ))
  }
  structure_paths <- .ms_sdp_observation_paths(root)
  structure_present <- vapply(structure_paths, function(candidate) {
    file.exists(candidate) || .ms_sdp_extension_is_symlink(candidate)
  }, logical(1))
  if (!any(structure_present)) {
    return(invisible(NULL))
  }
  invisible(read_sdp_observation_structures(root, validate = TRUE))
}

#' Write measure-specific SDP observation structures
#'
#' Writes the paired canonical resources under `metadata/structure/`. Each
#' structure has one measure; dimensions define that measure's grain and
#' attributes qualify it. Supplying both row arguments as `NULL` is an explicit
#' no-op. Supplying only one is an error because the files are a pair.
#'
#' @param path Existing Salmon Data Package directory.
#' @param structures `NULL` or a data frame with the exact SDP observation
#'   structures schema.
#' @param components `NULL` or a data frame with the exact SDP observation
#'   components schema.
#' @param overwrite Logical; replace both managed resources when `TRUE`.
#'
#' @return A named character vector containing the two written paths,
#'   invisibly; `NULL` for an explicit no-op.
#' @examples
#' sdp_path <- create_sdp(
#'   data.frame(stock_id = c("A", "B"), total_spawners = c(100, 200)),
#'   path = tempfile("sdp-"), seed_semantics = FALSE,
#'   seed_verbose = FALSE, check_updates = FALSE
#' )
#' structures <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   structure_label = "Spawners by stock",
#'   structure_description = "One count per stock"
#' )
#' components <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   component_order = c(1L, 2L),
#'   column_name = c("stock_id", "total_spawners"),
#'   component_role = c("dimension", "measure"),
#'   component_relation_iri = c(NA, NA),
#'   required_when_observed = c(TRUE, TRUE)
#' )
#' write_sdp_observation_structures(sdp_path, structures, components)
#' unlink(sdp_path, recursive = TRUE)
#' @export
write_sdp_observation_structures <- function(path, structures = NULL,
                                             components = NULL,
                                             overwrite = FALSE) {
  if (is.null(structures) && is.null(components)) {
    return(invisible(NULL))
  }
  if (is.null(structures) || is.null(components)) {
    .ms_sdp_extension_abort(
      "{.arg structures} and {.arg components} must be supplied together."
    )
  }
  root <- .ms_sdp_extension_root(path)
  if (length(overwrite) != 1L || is.na(overwrite)) {
    .ms_sdp_extension_abort("{.arg overwrite} must be TRUE or FALSE.")
  }
  structures <- .ms_sdp_observation_normalize_structures(structures)
  components <- .ms_sdp_observation_normalize_components(components)
  .ms_sdp_observation_validate_rows(
    root,
    structures,
    components,
    check_descriptor = FALSE
  )

  paths <- .ms_sdp_observation_paths(root)
  existing <- vapply(paths, function(path) {
    file.exists(path) || .ms_sdp_extension_is_symlink(path)
  }, logical(1))
  if (any(existing) && !isTRUE(overwrite)) {
    .ms_sdp_extension_abort(
      "Observation-structure output already exists and {.arg overwrite} is FALSE."
    )
  }
  .ms_sdp_extension_assert_safe_directory(
    root,
    "metadata/structure",
    create = TRUE
  )
  if (any(vapply(paths, .ms_sdp_extension_is_symlink, logical(1)))) {
    .ms_sdp_extension_abort(
      "Refusing to overwrite symlinked observation-structure metadata files."
    )
  }

  descriptor_bytes <- .ms_sdp_extension_descriptor_bytes(
    root,
    resources = .ms_sdp_observation_descriptor_resources(),
    metadata = .ms_sdp_observation_descriptor_metadata()
  )
  writes <- list(
    structures = .ms_sdp_extension_csv_bytes(structures),
    components = .ms_sdp_extension_csv_bytes(components)
  )
  names(writes) <- unlist(paths, use.names = FALSE)
  if (!is.null(descriptor_bytes)) {
    descriptor_path <- file.path(root, "datapackage.json")
    writes[[descriptor_path]] <- descriptor_bytes
  }
  .ms_sdp_extension_atomic_write_set(
    writes,
    validate = function() validate_sdp_observation_structures(root)
  )
  invisible(unlist(paths, use.names = TRUE))
}

#' Read measure-specific SDP observation structures
#'
#' @param path Existing Salmon Data Package directory.
#' @param validate Logical; validate package references, logical grain,
#'   procedure bindings, and descriptor inventory when `TRUE`.
#'
#' @return A list with `structures` and `components` tibbles.
#' @examples
#' sdp_path <- create_sdp(
#'   data.frame(stock_id = c("A", "B"), total_spawners = c(100, 200)),
#'   path = tempfile("sdp-"), seed_semantics = FALSE,
#'   seed_verbose = FALSE, check_updates = FALSE
#' )
#' structures <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   structure_label = "Spawners by stock",
#'   structure_description = "One count per stock"
#' )
#' components <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   component_order = c(1L, 2L),
#'   column_name = c("stock_id", "total_spawners"),
#'   component_role = c("dimension", "measure"),
#'   component_relation_iri = c(NA, NA),
#'   required_when_observed = c(TRUE, TRUE)
#' )
#' write_sdp_observation_structures(sdp_path, structures, components)
#' read_sdp_observation_structures(sdp_path)$structures
#' unlink(sdp_path, recursive = TRUE)
#' @export
read_sdp_observation_structures <- function(path, validate = TRUE) {
  root <- .ms_sdp_extension_root(path)
  if (length(validate) != 1L || is.na(validate)) {
    .ms_sdp_extension_abort("{.arg validate} must be TRUE or FALSE.")
  }
  .ms_sdp_observation_assert_paired(root, require_present = TRUE)
  structures <- .ms_sdp_extension_read_csv(
    root,
    .ms_sdp_observation_structures_path,
    .ms_sdp_observation_structures_columns,
    readr::cols(.default = readr::col_character())
  )
  components <- .ms_sdp_extension_read_csv(
    root,
    .ms_sdp_observation_components_path,
    .ms_sdp_observation_components_columns,
    readr::cols(
      .default = readr::col_character(),
      component_order = readr::col_integer(),
      required_when_observed = readr::col_logical()
    )
  )
  structures <- .ms_sdp_observation_normalize_structures(structures)
  components <- .ms_sdp_observation_normalize_components(components)
  if (isTRUE(validate)) {
    .ms_sdp_observation_validate_rows(root, structures, components)
  }
  list(structures = structures, components = components)
}

#' Validate measure-specific SDP observation structures
#'
#' @param path Existing Salmon Data Package directory.
#'
#' @return `TRUE`, invisibly, when the paired resources and all data-level
#'   bindings are valid; otherwise an error.
#' @examples
#' sdp_path <- create_sdp(
#'   data.frame(stock_id = c("A", "B"), total_spawners = c(100, 200)),
#'   path = tempfile("sdp-"), seed_semantics = FALSE,
#'   seed_verbose = FALSE, check_updates = FALSE
#' )
#' structures <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   structure_label = "Spawners by stock",
#'   structure_description = "One count per stock"
#' )
#' components <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   component_order = c(1L, 2L),
#'   column_name = c("stock_id", "total_spawners"),
#'   component_role = c("dimension", "measure"),
#'   component_relation_iri = c(NA, NA),
#'   required_when_observed = c(TRUE, TRUE)
#' )
#' write_sdp_observation_structures(sdp_path, structures, components)
#' validate_sdp_observation_structures(sdp_path)
#' unlink(sdp_path, recursive = TRUE)
#' @export
validate_sdp_observation_structures <- function(path) {
  read_sdp_observation_structures(path, validate = TRUE)
  invisible(TRUE)
}

#' Extract normalized logical observations from an SDP
#'
#' Validates the paired structure metadata, filters rows where each structure's
#' measure is absent, selects components in declared order, and collapses exact
#' repeats at a coarser declared grain. The result remains a list because
#' different structures can have different component columns and data types.
#'
#' @param path Existing Salmon Data Package directory.
#' @param table_id Optional scalar table identifier used to select structures.
#' @param observation_structure_id Optional scalar structure identifier used to
#'   select structures. Supply `table_id` too when the identifier is not unique
#'   across tables.
#'
#' @return A deterministically named list of tibbles, one per selected logical
#'   structure. Names use `table_id::observation_structure_id`.
#' @examples
#' sdp_path <- create_sdp(
#'   data.frame(stock_id = c("A", "B"), total_spawners = c(100, 200)),
#'   path = tempfile("sdp-"), seed_semantics = FALSE,
#'   seed_verbose = FALSE, check_updates = FALSE
#' )
#' structures <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   structure_label = "Spawners by stock",
#'   structure_description = "One count per stock"
#' )
#' components <- data.frame(
#'   dataset_id = "dataset-1", table_id = "table_1",
#'   observation_structure_id = "spawners_by_stock",
#'   component_order = c(1L, 2L),
#'   column_name = c("stock_id", "total_spawners"),
#'   component_role = c("dimension", "measure"),
#'   component_relation_iri = c(NA, NA),
#'   required_when_observed = c(TRUE, TRUE)
#' )
#' write_sdp_observation_structures(sdp_path, structures, components)
#' extract_sdp_observations(sdp_path, table_id = "table_1")
#' unlink(sdp_path, recursive = TRUE)
#' @export
extract_sdp_observations <- function(path, table_id = NULL,
                                     observation_structure_id = NULL) {
  root <- .ms_sdp_extension_root(path)
  metadata <- read_sdp_observation_structures(root, validate = TRUE)
  structures <- metadata$structures

  validate_selector <- function(value, argument) {
    if (is.null(value)) {
      return(NULL)
    }
    if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
      .ms_sdp_extension_abort(
        "{.arg {argument}} must be NULL or one non-empty string."
      )
    }
    as.character(value)
  }
  table_id <- validate_selector(table_id, "table_id")
  observation_structure_id <- validate_selector(
    observation_structure_id,
    "observation_structure_id"
  )
  if (!is.null(table_id)) {
    structures <- structures[structures$table_id == table_id, , drop = FALSE]
  }
  if (!is.null(observation_structure_id)) {
    structures <- structures[
      structures$observation_structure_id == observation_structure_id,
      ,
      drop = FALSE
    ]
  }
  if (nrow(structures) == 0L) {
    .ms_sdp_extension_abort(
      "No observation structure matches the requested selector(s)."
    )
  }

  package <- read_salmon_datapackage(root)
  output <- vector("list", nrow(structures))
  names(output) <- paste(
    structures$table_id,
    structures$observation_structure_id,
    sep = "::"
  )
  for (index in seq_len(nrow(structures))) {
    structure <- structures[index, , drop = FALSE]
    components <- .ms_sdp_observation_structure_rows(
      metadata$components,
      structure
    )
    # `component_order` is integer, so radix is already the default here; the
    # explicit method documents that and satisfies the collation guard.
    components <- components[
      order(components$component_order, method = "radix"), ,
      drop = FALSE
    ]
    measure <- components$column_name[components$component_role == "measure"][[1]]
    dimensions <- components$column_name[components$component_role == "dimension"]
    data <- package$resources[[structure$table_id[[1]]]]
    data <- data[!.ms_sdp_extension_is_blank(data[[measure]]), , drop = FALSE]
    data <- data[, components$column_name, drop = FALSE]
    dictionary_keys <- .ms_sdp_observation_column_key(package$dictionary)
    component_dictionary <- package$dictionary[
      match(.ms_sdp_observation_column_key(components), dictionary_keys),
      ,
      drop = FALSE
    ]
    for (component_index in seq_len(nrow(components))) {
      column <- components$column_name[[component_index]]
      data[[column]] <- .ms_sdp_observation_cast_typed_values(
        data[[column]],
        component_dictionary$value_type[[component_index]],
        column
      )
    }
    data <- dplyr::distinct(data)
    if (length(dimensions) > 0L && nrow(data) > 0L) {
      data <- dplyr::arrange(data, !!!rlang::syms(dimensions), .locale = "C")
    }
    output[[index]] <- tibble::as_tibble(data)
  }
  output
}
