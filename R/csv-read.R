# The one reader of a CSV file of a package (B-651, B-663).
#
# readr 2.2.0 with vroom 1.7.1 reads a plain file right. For other files it is
# wrong, and it says nothing or gives a warning that names no file and no row
# (measured 2026-12-31):
#
#   - A row with more cells than the header: the surplus text is joined to the
#     last cell, so `A,5,` gives `5,`.
#   - A quote that does not close: the rest of the file is one cell.
#   - A quote in a value in quotes that is not written twice, or text after
#     the quote that closes a value: rows are joined or lost. `"x" y"` in two
#     rows was one row, and the row between them was gone.
#   - A quote after spaces or tabs: it opens no value, so `A, "x, y"` had
#     three cells.
#   - A NUL byte: the rest of the cell is lost.
#   - A first line with a quote in the middle of a cell: R can end. vroom finds
#     the end of the first line with one rule and splits its cells with
#     another (`find_next_newline()` and `index_region()` in
#     `delimited_index.cc`), and the two do not agree for such a line.
#   - A file with no line end at its end, and a packed file: they are read
#     through a connection in blocks, and that path can lose the last line.
#   - A file with old Mac line ends: it is read in blocks too, and it loses a
#     short row at the end of a block. A line feed in such a file stays in a
#     cell.
#   - A packed file that is cut short: the text up to the cut is all that is
#     read.
#   - Several threads: a thread can start at a carriage return in a cell with
#     no quotes, and then rows are wrong with nothing reported.
#
# So this reader says which quotes open and close a value, by one rule
# (`.ms_csv_quotes()`), and it stops for a file that the rule has no cells
# for. readr gets only what it reads by that rule: one thread, and a first
# line whose quotes, if it has them, are around whole cells. A plain file
# (`.ms_csv_is_plain()`) goes to readr as its path. The bytes of each other
# file go to a temporary file under a first line of our own
# (`.ms_csv_under_header()`), so that the header of the file is a row of data
# for readr, with each quote where vroom opens a value and with line feeds
# for the line ends of an old Mac (`.ms_csv_text_for_readr()`).
#
# `damage` says what a file gets whose rows do not fit its header:
#
#   "stop":            stop for a quote that the rule has no cell for, for a
#                      NUL byte and for a value with no column. metasalmonpy
#                      stops too. Also stop for a pack that is cut short.
#   "leave_out_extra": the same, but a value with no column is left out with a
#                      warning that names its row.
#   "allow":           no stop and no message. For a caller that asks only what
#                      is in a file that it is about to replace.
#
# Cells with no column that are all blank are left out, and one warning of
# class `metasalmon_extra_cells` names the file and the rows: a spreadsheet
# writes such cells, and so does a comma in a value with no quotes, before
# cells that are blank. With `blank_extra` "stop" they stop the read, for
# the EML export, which compares each cell of the file. A row with fewer
# cells than the header has missing values, and one warning of class
# `metasalmon_short_rows` names the rows.
#
# All of this can go when readr stops by itself for such files, reads the last
# line of every file, and reads the header by the rule of the data rows.
.ms_read_csv <- function(file,
                         na = .ms_csv_na_token(),
                         trim_ws = TRUE,
                         name_repair = "unique",
                         valid_utf8 = FALSE,
                         damage = c("stop", "leave_out_extra", "allow"),
                         blank_extra = c("leave_out", "stop")) {
  damage <- match.arg(damage)
  blank_extra <- match.arg(blank_extra)
  # Every read of this function: text only, one thread, and the names as the
  # file has them. readr's warning that it found problems names no file, so it
  # is not shown: the problems are read below, and each one gets a message.
  read <- function(input, ..., na_text = na) {
    suppressWarnings(
      readr::read_csv(
        input,
        col_types = readr::cols(.default = readr::col_character()),
        na = na_text,
        trim_ws = trim_ws,
        name_repair = "minimal",
        show_col_types = FALSE,
        progress = FALSE,
        lazy = FALSE,
        num_threads = 1,
        ...
      ),
      classes = "vroom_parse_issue"
    )
  }
  unpacked <- .ms_csv_bytes(file)
  bytes <- unpacked$bytes
  if (damage != "allow") {
    .ms_abort_csv_cut_pack(file, unpacked)
    .ms_abort_csv_nul(file, bytes)
  }
  # The text of the file, and which of its quotes open and close a value.
  text <- .ms_csv_text(bytes)
  quotes <- .ms_csv_quotes(text$bytes, trim_ws)
  if (damage != "allow") {
    .ms_abort_csv_quotes(file, bytes, quotes$damage, above = text$above)
  }
  # readr gets the path of a plain file, and of a file with no bytes to look
  # at: an empty one, one in a pack that only readr opens, and one that is too
  # long for one vector.
  from_path <- length(bytes) == 0L ||
    (!unpacked$packed && !text$lines_above && .ms_csv_is_plain(text$bytes, quotes))
  if (from_path) {
    rows <- read(file)
    found <- .ms_csv_problems(rows, header_row = 1L)
  }
  # `extra` is the cells of each row that have no column. The read of a path
  # does not have them: readr joined their text to the last value, and says
  # which rows are too long. Such a file is read again under our own line.
  extra <- list()
  if (length(bytes) > 0L && (!from_path || any(found$cells > ncol(rows), na.rm = TRUE))) {
    # What the read of the path found: the cells of the header and of the
    # widest row, and the number of rows. Its table goes before the file is
    # read again, so that R holds one table at a time.
    known <- if (from_path) {
      list(width = ncol(rows), widest = max(found$cells, na.rm = TRUE), rows = nrow(rows))
    }
    rows <- NULL
    under <- .ms_csv_under_header(
      text$bytes, quotes, read, known,
      trim_ws = trim_ws, na = na, widen = blank_extra == "leave_out"
    )
    rows <- under$rows
    extra <- under$extra
    found <- under$found
  } else if (!trim_ws && .ms_csv_has_crlf(bytes)) {
    # A read with no trim of white space has the carriage return of a CRLF
    # line end in the last cell of a row with too few cells.
    short <- found$kind == "cells" & found$cells > 0L & found$cells < ncol(rows)
    rows <- .ms_csv_drop_line_end(as.list(rows), found$row[short], found$cells[short], na)
  }
  if (damage != "allow") {
    .ms_abort_csv_nul(file, found = found)
    .ms_abort_csv_quotes(file, found = found)
    .ms_csv_extra_cells(file, rows, extra, found, stop = damage == "stop", trim_ws = trim_ws)
    .ms_warn_csv_short_rows(file, rows, found)
  }
  .ms_warn_csv_other_problems(file, found)
  if (isTRUE(valid_utf8)) {
    # The bytes say fast that all of the file is UTF-8. Where they do not, the
    # names and the cells say where the text is. The names are still those of
    # the file: readr and tibble cannot repair a name that is not valid UTF-8.
    is_utf8 <- if (is.null(bytes)) NA else stringi::stri_enc_isutf8(list(bytes))
    if (!isTRUE(is_utf8)) {
      .ms_abort_invalid_utf8_file(rows, file)
      # No name and no cell has the bytes, so they are in a part of the file
      # that was left out. Not for "allow", which comes here with a NUL byte:
      # stringi says of that byte that it is not UTF-8, and it is.
      if (isFALSE(is_utf8) && damage != "allow") {
        .ms_abort_invalid_utf8_bytes(file)
      }
    }
  }
  # The names last, with the message of readr for a name that changes.
  columns <- stats::setNames(lapply(seq_along(rows), function(at) rows[[at]]), names(rows))
  tibble::as_tibble(columns, .name_repair = name_repair)
}

# The bytes of the CSV file at `file` as readr reads them, so without the
# pack of a file that readr unpacks: `bytes`, and whether the file is `packed`.
#
# readr knows a packed file by its first bytes and then by its extension (read
# in vroom 1.7.1, `connection_or_filepath()` and `detect_compression()`), so a
# gzip file with the name `plain.csv` is unpacked. `gzfile()` of base R reads
# gzip, bzip2 and xz, and a file with none of them as it is.
#
# `bytes` is NULL where the bytes are not known here: a file that is too long
# for one vector, a pack that readr opens with the package archive, and a
# pack that base R cannot open or read, which is `failed`. The caller then
# gives readr the path.
#
# readr reads the first file of a ZIP file, and says so where the pack has
# more than one (`zipfile()` of vroom). So does this, with the same text.
.ms_csv_bytes <- function(file) {
  unknown <- list(bytes = NULL, packed = TRUE)
  size <- file.size(file)
  if (is.na(size) || size > .Machine$integer.max || dir.exists(file)) {
    return(unknown)
  }
  # The extensions that vroom gives to the package archive, in any case.
  archive_name <- paste0(
    "\\.(z|zst|lzma|7z|cpio|iso|mtree|warc|jar|",
    "tar|tgz|taz|tbz|tbz2|tz2|tlz|txz|tzo|tz)$"
  )
  if (grepl(archive_name, file, ignore.case = TRUE, useBytes = TRUE)) {
    return(unknown)
  }
  start <- readBin(file, "raw", 6L)
  starts_with <- function(...) {
    mark <- as.raw(c(...))
    length(start) >= length(mark) && all(start[seq_along(mark)] == mark)
  }
  # gzip, bzip2, xz, and the three ways that a ZIP file starts.
  pack <- if (starts_with(0x1f, 0x8b) || starts_with(0x42, 0x5a, 0x68) ||
      starts_with(0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00)) {
    "gz"
  } else if (starts_with(0x50, 0x4b, 0x03, 0x04) || starts_with(0x50, 0x4b, 0x05, 0x06) ||
      starts_with(0x50, 0x4b, 0x07, 0x08)) {
    "zip"
  } else {
    sub("^(bz2|xz)$", "gz", tolower(tools::file_ext(file)))
  }
  if (!pack %in% c("gz", "zip")) {
    return(list(bytes = readBin(file, "raw", size), packed = FALSE))
  }
  tryCatch(
    {
      inside <- if (pack == "zip") utils::unzip(file, list = TRUE)$Name
      connection <- if (pack == "gz") gzfile(file, open = "rb") else unz(file, inside[[1L]], open = "rb")
      on.exit(close(connection))
      # The length is not known before the end, so the bytes come in blocks.
      blocks <- list()
      repeat {
        block <- readBin(connection, "raw", 2^24)
        if (length(block) == 0L) {
          break
        }
        blocks[[length(blocks) + 1L]] <- block
        if (sum(lengths(blocks)) > .Machine$integer.max) {
          return(unknown)
        }
      }
      bytes <- unlist(blocks, use.names = FALSE) %||% raw()
      # Not for a first file with no bytes, such as a folder: readr gets the
      # path of that pack, and says it.
      if (length(inside) > 1L && length(bytes) > 0L) {
        cli::cli_inform("Multiple files in zip: reading '{inside[[1L]]}'")
      }
      list(bytes = bytes, packed = TRUE)
    },
    # A pack that base R cannot open or read: readr says what is wrong with
    # it, where it is not one that is cut short (`.ms_abort_csv_cut_pack()`).
    error = function(error) c(unknown, failed = TRUE)
  )
}

# The CSV text of `bytes`, the bytes of a file: `bytes` without a UTF-8 byte
# order mark at the start and without the blank lines above the header, which
# readr skips. Under our own first line the mark would be in the second line,
# and the blank lines would be rows. `above` is the number of bytes that are
# left out, and `lines_above` says whether a line is. A file with no text has
# no bytes.
.ms_csv_text <- function(bytes) {
  from <- if (length(bytes) >= 3L && identical(bytes[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) 4L else 1L
  text_at <- grepRaw("[^ \t\r\n]", bytes %||% raw(), offset = from)
  if (length(text_at) == 0L) {
    return(list(bytes = raw(), above = 0L, lines_above = FALSE))
  }
  breaks <- grepRaw("[\r\n]", bytes[seq_len(text_at - 1L)], all = TRUE)
  from <- max(from, breaks + 1L)
  # A copy of the bytes only where a part of them is left out.
  text <- if (from > 1L) bytes[from:length(bytes)] else bytes
  list(bytes = text, above = from - 1L, lines_above = length(breaks) > 0L)
}

# Which quotes of the CSV text `bytes` open and close a cell. This is the one
# rule of the reader for quotes, and metasalmonpy has the same one:
#
#   - A cell is in quotes where its first byte is a quote, and with `trim_ws`
#     also where only spaces and tabs are before that quote. In such a cell
#     two quotes are one quote of the value, and a single quote closes the
#     cell: after it only spaces and tabs come before the comma, the line
#     break or the end of the file.
#   - A quote in any other cell is text, such as the inch mark of `5" pipe`.
#   - A carriage return with no line feed after it is a line break only in a
#     file whose first line ends with one (an old Mac). Else it is text. One
#     that is directly before CRLF is a part of that line end in each file.
#
# The answer has `damage`, which is NULL, or the `reason` and the place `at`
# of the first quote that the rule has no cell for: "inner" for a quote in a
# cell in quotes that is not written twice and has text after it, and "open"
# for a quote that opens a cell that no quote closes. The rest of the answer
# is then as far as that quote. It has `edges`, the places of the quotes that
# open and close a cell, in turn; `quote` and `blank`, the place of each
# quote that opens a cell after spaces or tabs, and of the first of those;
# `text`, the place of the first quote that is text, or NA; `line_end`, the
# place of the first line break that is not in quotes, or NA; `old_mac`,
# whether that break is a carriage return with no line feed; and the places
# of the `returns` and the line `feeds` of the text.
#
# The rule looks at runs of quotes with nothing between them. A run of an odd
# number opens or closes a cell. A run of an even number does not: in a cell
# it is quotes of the value, and at the start of a cell it is a whole cell.
# Where the odd runs open and close in turn, each at an edge of a cell, no
# loop is needed. Only a file where that fails, such as one with an inch
# mark, goes through its runs one at a time.
.ms_csv_quotes <- function(bytes, trim_ws) {
  last <- length(bytes)
  comma <- as.raw(0x2c)
  feed <- as.raw(0x0a)
  carriage <- as.raw(0x0d)
  # The byte at each place of `at`. A place before the first byte or after
  # the last one is an edge of a cell, as a comma is.
  padded <- c(comma, bytes, comma, comma)
  byte <- function(at) padded[at + 1L]
  # Each place of `at`, or the first place past the spaces and tabs that it
  # is in, in the direction `step`. They are looked for only where a place is
  # in them, and as runs, so that a long run costs no more than a short one.
  blank <- NULL
  past_blank <- function(at, step) {
    found <- byte(at)
    in_run <- which(found == as.raw(0x20) | found == as.raw(0x09))
    if (length(in_run) > 0L) {
      blank <<- blank %||% sort(c(grepRaw(" ", bytes, fixed = TRUE, all = TRUE), grepRaw("\t", bytes, fixed = TRUE, all = TRUE)))
      apart <- diff(blank) != 1L
      run <- findInterval(at[in_run], blank[c(TRUE, apart)])
      at[in_run] <- if (step < 0L) blank[c(TRUE, apart)][run] - 1L else blank[c(apart, TRUE)][run] + 1L
    }
    at
  }
  # The first and the last quote of each run, and whether the run is odd.
  quotes <- grepRaw("\"", bytes, fixed = TRUE, all = TRUE)
  first <- quotes[byte(quotes - 1L) != as.raw(0x22)]
  final <- quotes[byte(quotes + 1L) != as.raw(0x22)]
  odd <- (final - first) %% 2L == 0L
  # What is before the runs `runs`, and what is after them: whether that is
  # an `edge` of a cell, or a `bare` carriage return, with no line feed after
  # it, which is an edge of a cell only in a file with old Mac line ends. A
  # carriage return directly before CRLF is not `bare`: the three are one
  # line end, in each file (`.ms_csv_text_for_readr()`). The first one of a
  # longer run before a line feed still is, so the reader stops for CR CR CR
  # LF after a cell in quotes, in a file that is no old Mac.
  # `before` is the place before each run and its spaces and tabs.
  left_of <- function(runs) {
    before <- if (trim_ws) past_blank(first[runs] - 1L, -1L) else first[runs] - 1L
    kind <- byte(before)
    list(before = before, edge = kind == comma | kind == feed, bare = kind == carriage)
  }
  right_of <- function(runs) {
    after <- past_blank(final[runs] + 1L, 1L)
    kind <- byte(after)
    bare <- kind == carriage
    bare[bare] <- byte(after[bare] + 1L) != feed &
      !(byte(after[bare] + 1L) == carriage & byte(after[bare] + 2L) == feed)
    list(edge = kind == comma | kind == feed | (kind == carriage & !bare), bare = bare)
  }
  # The runs that open and close a cell, in a file with old Mac line ends or
  # in another one.
  cells <- function(old_mac) {
    edge <- function(side) if (old_mac) side$edge | side$bare else side$edge
    # The fast way, which looks only at what is before a run that opens a
    # cell and after one that closes a cell. `whole` is the even runs that
    # are not in a cell.
    turns <- which(odd)
    whole <- if (length(turns) == length(odd)) integer() else which(!odd & cumsum(odd) %% 2L == 0L)
    opens <- c(turns[rep_len(c(TRUE, FALSE), length(turns))], whole)
    closes <- c(turns[rep_len(c(FALSE, TRUE), length(turns))], whole)
    left <- left_of(opens)
    right <- right_of(closes)
    before <- left$before
    damage <- NULL
    text <- NA_integer_
    if (length(turns) %% 2L == 1L || !all(edge(left)) || !all(edge(right))) {
      # One run at a time. `role` is 1 for a run that opens a cell, 2 for one
      # that closes a cell and 3 for a whole cell. `open` is the run that
      # opened the cell that the loop is in, and `bad` is the run with the
      # quote that no cell has, or 0.
      left <- left_of(seq_along(odd))
      right <- right_of(seq_along(odd))
      starts <- edge(left)
      ends <- edge(right)
      role <- integer(length(odd))
      open <- bad <- 0L
      for (run in seq_along(odd)) {
        opening <- open == 0L && starts[[run]]
        if (opening) {
          role[[run]] <- 1L
          open <- run
        }
        # An odd number of quotes after the one that opens a cell is quotes
        # of the value, and then one that closes the cell.
        if (open > 0L && odd[[run]] != opening) {
          if (!ends[[run]]) {
            bad <- run
            break
          }
          role[[run]] <- role[[run]] + 2L
          open <- 0L
        } else if (open == 0L && is.na(text)) {
          text <- first[[run]]
        }
      }
      damage <- if (bad > 0L) {
        list(reason = "inner", at = final[[bad]])
      } else if (open > 0L) {
        list(reason = "open", at = first[[open]])
      }
      opens <- which(role %in% c(1L, 3L))
      closes <- which(role >= 2L)
      before <- left$before[opens]
    }
    moved <- before + 1L < first[opens]
    list(
      damage = damage, edges = sort(c(first[opens], final[closes])), quote = first[opens][moved],
      blank = before[moved] + 1L, text = text, bare = any(left$bare) || any(right$bare)
    )
  }
  # The place of the first line break that is not in a cell in quotes.
  returns <- grepRaw("\r", bytes, fixed = TRUE, all = TRUE)
  feeds <- grepRaw("\n", bytes, fixed = TRUE, all = TRUE)
  first_line_end <- function(edges) {
    first_outside <- function(at) at[findInterval(at, edges) %% 2L == 0L][1L]
    sort(c(first_outside(returns), first_outside(feeds)))[1L]
  }
  # Up to the first line break, each carriage return that is not in quotes is
  # a line break, so the cells of an old Mac file say where that break is.
  # Only a file that is none, and has a quote beside a carriage return with
  # no line feed, is then looked at again.
  found <- cells(old_mac = TRUE)
  line_end <- first_line_end(found$edges)
  old_mac <- !is.na(line_end) && bytes[[line_end]] == carriage &&
    (line_end == last || bytes[[line_end + 1L]] != feed)
  if (!old_mac && found$bare) {
    found <- cells(old_mac = FALSE)
    line_end <- first_line_end(found$edges)
  }
  c(
    found[c("damage", "edges", "quote", "blank", "text")],
    list(line_end = line_end, old_mac = old_mac, returns = returns, feeds = feeds)
  )
}

# Whether readr reads the CSV text `bytes` right from the path of its file.
# `quotes` is the answer of `.ms_csv_quotes()` for it. Such a text has no NUL
# byte and a line feed at its end, and its first line ends with a line feed,
# or a carriage return and a line feed. That line has two names or more, and
# each quote in it opens or closes a name, or is in a name in quotes. No
# quote of the text is one that the rule has no cell for, or opens a cell
# after spaces or tabs: only the read under our own line moves such a quote
# to where vroom opens a cell. Nor has the text a carriage return directly
# before CRLF: only that read leaves it out, and a read of the path with no
# trim has it as text of the last value of its row.
#
# A first line with one name is not plain, because an empty line below it is
# a row with a missing value (B-540), and readr skips empty lines of a path.
# Nor is a text whose second line has more commas that are not in quotes than
# its first: its rows are probably wider than its header, as with a comma at
# the end of each row.
# readr has a problem for each such row of a path, a million of them take
# seconds, and the read under our own line has none.
.ms_csv_is_plain <- function(bytes, quotes) {
  last <- length(bytes)
  end <- quotes$line_end
  if (last == 0L || bytes[[last]] != as.raw(0x0a) || is.na(end) || quotes$old_mac ||
      !is.null(quotes$damage) || length(quotes$quote) > 0L || isTRUE(quotes$text < end) ||
      end != grepRaw("[\r\n]", bytes) || length(grepRaw(as.raw(0x00), bytes, fixed = TRUE)) > 0L ||
      length(grepRaw("\r\r\n", bytes, fixed = TRUE)) > 0L) {
    return(FALSE)
  }
  # The commas of the line from the place `from` that are not in quotes.
  commas <- function(from) {
    line <- grepRaw("[^\r\n]*", bytes, offset = from, value = TRUE)
    at <- from - 1L + which(line == as.raw(0x2c))
    sum(findInterval(at, quotes$edges) %% 2L == 0L)
  }
  names <- commas(1L)
  names > 0L && commas(end + 1L + (bytes[[end]] == as.raw(0x0d))) <= names
}

# Read the CSV text `bytes` (`.ms_csv_text()`) under a first line of our own,
# `x,x,x`, with as many cells as the widest row. `quotes` is the answer of
# `.ms_csv_quotes()` for the text, `read` is the read of `.ms_read_csv()`, and
# `trim_ws` and `na` are its arguments. `known` is what a read of the path
# found, where there was one: the cells of the header (`width`) and of the
# widest row (`widest`), and the number of `rows`. Without `widen`, the first
# line has the cells of the header, and the answer has no `extra`.
#
# The answer has `rows`, the columns of the header as a list with the names
# of the file; `extra`, the cells of each row after those columns, as a list
# of columns; and `found`, the problems of readr (`.ms_csv_problems()`).
#
# readr says how many cells a row has, in its problems. A width that is too
# small costs one more read, and then no row is wider than the first line.
.ms_csv_under_header <- function(bytes, quotes, read, known = NULL, trim_ws = TRUE, na = character(), widen = TRUE) {
  if (length(bytes) == 0L) {
    # No text, so no header and no row.
    return(list(rows = list(), extra = list(), found = .ms_csv_problems(NULL)))
  }
  text <- .ms_csv_text_for_readr(bytes, quotes)
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  # `.ms_write_bytes()` stops where the disk is full: a file that is cut short
  # there would be read as a file with fewer rows.
  copy <- if (length(text$drop) > 0L) text$bytes[-text$drop] else text$bytes
  write <- function(width) {
    first_line <- charToRaw(paste0(strrep("x,", width - 1L), "x\n"))
    .ms_write_bytes(c(first_line, copy, text$end), path)
  }
  # The header is the first record. It is read by itself at its own width,
  # and no text is a missing value in it or in the rows: a column with the
  # name `NA` keeps its name, and a cell with no column and the text `NA` is a
  # value. The first width is a guess from the commas of the first line, and
  # readr says the true one.
  width <- known$width %||% (sum(grepRaw("^[^\r\n]*", text$bytes, value = TRUE) == as.raw(0x2c)) + 1L)
  repeat {
    write(width)
    header <- read(path, n_max = 1L, na_text = character())
    cells <- .ms_csv_problems(header, header_row = 2L)$cells
    cells <- c(cells[!is.na(cells)], width)[[1L]]
    if (cells == width) {
      break
    }
    width <- cells
  }
  names <- vapply(header, function(name) as.character(name)[1L], character(1), USE.NAMES = FALSE)
  names[is.na(names)] <- ""
  # A read under a line of `width` cells holds that many cells for each row. A
  # file whose rows all have their cells has a byte for each cell, so a read
  # that needs more cells than twice the bytes of the file is one where a few
  # rows are much wider than the others: one row of 8,000 cells in 20,000 rows
  # took 1.2 GB and then stopped with `std::bad_alloc`. That read is not made.
  # The rows are then read at the width of the header, the caller gets no
  # `extra`, and it stops for the row that is too long.
  # Nor is it made without `widen`, for a caller that stops for each such row.
  affordable <- function(cells, rows) widen && as.numeric(cells) * rows <= 2 * length(bytes) + 1e6
  # The rows are read at the width of the widest row that is known, which
  # without a read of the path is the first row: each row of a file with a
  # comma at the end of each row is then as wide as our line. readr has a
  # problem for each row that is not, and a million of them take seconds.
  # A count that is not more than `width` can be that of an empty line.
  widest <- known$widest %||% {
    first <- .ms_csv_problems(read(path, n_max = 2L, na_text = character()), header_row = 2L)
    max(width, first$cells[first$row == 1L], na.rm = TRUE)
  }
  # Before the first read, the lines of the text are the most rows it can have.
  rows <- known$rows %||% text$lines
  # A blank line is a row in a table with one column, and no row in another.
  repeat {
    if (widest > width && affordable(widest, rows)) {
      width <- widest
      write(width)
    }
    records <- read(path, na_text = character(), skip_empty_rows = length(names) > 1L)
    found <- .ms_csv_problems(records, header_row = 2L)
    rows <- nrow(records)
    widest <- max(width, found$cells, na.rm = TRUE)
    if (widest == width || !affordable(widest, rows)) {
      break
    }
  }
  # In a table with one column, readr gives the problem of an empty line the
  # number of the row above it. Each line below the first is a row there, so
  # the cells of a row are counted in the text: its commas that are not in
  # quotes, and one more.
  if (length(names) == 1L) {
    outside <- function(byte) {
      at <- grepRaw(byte, text$bytes, fixed = TRUE, all = TRUE)
      at[findInterval(at, quotes$edges) %% 2L == 0L]
    }
    cells <- tabulate(findInterval(outside(","), outside("\n")), rows - 1L) + 1L
    found <- found[c(which(found$kind != "cells"), rep(NA, sum(cells != width))), ]
    counted <- is.na(found$kind)
    found[counted, c("row", "kind", "cells")] <- list(which(cells != width), "cells", cells[cells != width])
  }
  columns <- lapply(seq_len(width), function(at) records[[at]])
  # The header is record 1, and row 0 of `found`.
  if (!trim_ws && .ms_csv_has_crlf(bytes)) {
    short <- found$kind == "cells" & found$cells > 0L & found$cells < width
    columns <- .ms_csv_drop_line_end(columns, found$row[short] + 1L, found$cells[short], character())
  }
  columns <- lapply(columns, function(values) values[-1L])
  in_header <- seq_along(names)
  # The texts of `na` are missing values in the columns of the header, as
  # readr has them.
  in_columns <- lapply(columns[in_header], function(values) {
    values[values %in% na] <- NA
    values
  })
  # No `extra` where a row is wider than the read: its last cell there is not
  # one cell of the file.
  extra <- if (widest == width) columns[-in_header] else list()
  list(rows = stats::setNames(in_columns, names), extra = extra, found = found)
}

# The CSV text `bytes` as the temporary copy of `.ms_csv_under_header()` has
# it, so that vroom reads the cells that the rule of `.ms_csv_quotes()` has,
# whose answer is `quotes`: the `bytes`, the places `drop` of those that the
# copy leaves out, the `end` that goes after them, and `lines`, the number of
# the line breaks and one more. The bytes keep their places, so that those of
# `quotes` are still true for them.
#
#   - Each carriage return that is a line break of an old Mac becomes a line
#     feed, so the line end of the copy is always a line feed. vroom reads a
#     file with the line ends of an old Mac through a connection, in parts of
#     131,071 bytes, and loses a short row that ends at the end of a part. A
#     blank line is also a row for it there, and a line feed stays in a cell.
#   - A carriage return directly before CRLF is left out, in each file: the
#     three are one line end, as Python on Windows writes it to a file that it
#     did not open with `newline = ""`. As a line feed it made an empty line
#     after each row, which is a row of missing values in a table with one
#     column. As it is, it would be text of the last value in a read with no
#     trim. A file can have it after some rows only, such as one that was
#     written in two parts. So is each one of a longer run of them that ends
#     with a line feed, such as CR CR CR LF.
#   - A quote that opens a cell after spaces and tabs goes before them: vroom
#     opens a cell in quotes only at its first byte. It trims them in the
#     cell, as it does with those after the quote that closes a cell.
#   - A last line with no line end gets one: readr can lose such a line.
.ms_csv_text_for_readr <- function(bytes, quotes) {
  last <- length(bytes)
  # The carriage returns that are not in quotes and have no line feed
  # directly after them.
  alone <- quotes$returns[bytes[pmin(quotes$returns + 1L, last)] != as.raw(0x0a)]
  alone <- alone[findInterval(alone, quotes$edges) %% 2L == 0L]
  # Whether each of them is in a run of carriage returns that ends with a
  # line feed: as many bytes that are no carriage return are then before it
  # as before that line feed.
  before_feed <- (alone - findInterval(alone, quotes$returns)) %in%
    (quotes$feeds - 1L - findInterval(quotes$feeds, quotes$returns))
  drop <- alone[before_feed]
  if (quotes$old_mac) {
    bytes[alone[!before_feed]] <- as.raw(0x0a)
  }
  if (length(quotes$quote) > 0L) {
    # Each space and tab goes one place to the right, and the quote is first.
    blank <- sequence(quotes$quote - quotes$blank, from = quotes$blank)
    bytes[blank + 1L] <- bytes[blank]
    bytes[quotes$blank] <- as.raw(0x22)
  }
  lines <- length(quotes$returns) + length(quotes$feeds) + 1L
  list(bytes = bytes, drop = drop, end = if (bytes[[last]] != as.raw(0x0a)) as.raw(0x0a), lines = lines)
}

# Whether `bytes` has a line end of a carriage return and a line feed.
.ms_csv_has_crlf <- function(bytes) {
  length(grepRaw("\r\n", bytes %||% raw(), fixed = TRUE)) > 0L
}

# Take the carriage return of a line end off the last cell of each row that
# has fewer cells than the first line of a read with no trim of white space.
# `columns` is the columns of that read, and row `at` of them has `cells`
# cells. A cell that is then one of the texts `na` is a missing value.
#
# vroom takes the carriage return of a line end of CRLF off the last cell of
# a row only where that cell is in the last column that it reads. So the last
# value of a short row was `x\r`, and so was that of each other row of a file
# where one row has a blank cell after its last column, which is read again
# with one more column.
#
# The cells do not say where a carriage return was in the file. So this also
# takes one that is text: the last byte of a value in quotes, at the end of a
# short row that ends with a line feed alone, in a file where another row
# ends with CRLF.
.ms_csv_drop_line_end <- function(columns, at, cells, na) {
  for (column in unique(cells)) {
    rows <- at[cells == column]
    values <- columns[[column]][rows]
    ends <- !is.na(values) & endsWith(values, "\r")
    # `sub()` marks text with a byte that is not ASCII as bytes, and the cells
    # keep the mark that readr gave them.
    marked <- Encoding(values)
    values[ends] <- sub("\r$", "", values[ends], useBytes = TRUE)
    Encoding(values) <- marked
    values[ends & values %in% na] <- NA
    columns[[column]][rows] <- values
  }
  columns
}

# The problems that readr found in `rows`, one row for each. This is the one
# place that reads the text of readr: `expected` "2 columns" and `actual` "3
# columns" for a row with another number of cells than the first line,
# `expected` "closing quote" for a quote that does not close, and `actual`
# "embedded null" for a NUL byte. A problem with another text has the kind
# "other", and the caller shows it, so that a new kind is never hidden.
#
# `row` is the row of the table: 0 for the header and 1 for the first row
# below it. readr counts the first line of what it read as row 1, and
# `header_row` is the row of the header in that count.
.ms_csv_problems <- function(rows, header_row = 1L) {
  found <- if (is.null(rows)) NULL else readr::problems(rows)
  expected <- as.character(found$expected)
  actual <- as.character(found$actual)
  counts <- grepl("^[0-9]+ columns$", expected) & grepl("^[0-9]+ columns$", actual)
  kind <- rep("other", length(actual))
  kind[counts] <- "cells"
  kind[expected == "closing quote"] <- "open quote"
  kind[actual == "embedded null"] <- "nul"
  cells <- rep(NA_integer_, length(actual))
  cells[counts] <- as.integer(sub(" columns$", "", actual[counts]))
  data.frame(
    row = as.integer(found$row) - header_row, kind = kind, cells = cells,
    expected = expected, actual = actual, stringsAsFactors = FALSE
  )
}

# How a message names row `row` of a table, 0 for its header.
.ms_csv_row_name <- function(row) {
  if (row == 0L) "The header" else paste("Row", format(row, scientific = FALSE), "below the header")
}

# How a message names the line of the file that has the byte at the place
# `at` of its `bytes`. Each carriage return before CRLF is a part of that line
# end (`.ms_csv_text_for_readr()`).
.ms_csv_line_name <- function(bytes, at) {
  paste("Line", length(grepRaw("\r+\n|\r|\n", bytes[seq_len(at - 1L)], all = TRUE)) + 1L, "of the file")
}

# The first five of the row numbers `rows`, as a message lists them.
.ms_csv_row_numbers <- function(rows) {
  paste0(paste(utils::head(rows, 5L), collapse = ", "), if (length(rows) > 5L) ", and more")
}

# Stop for a packed file that is cut short, such as a download that did not
# end: base R gives the text up to the cut, or no text, and no error.
# `unpacked` is the answer of `.ms_csv_bytes()` for the file at `file`. The
# last bytes of a pack say that it is whole:
#
#   gzip:  the CRC-32 and the length of the text of its last member, four
#          bytes each. The length alone let about one cut in 100 of a large
#          file pass. NUL bytes can come after them, as `tar` fills a block
#          with them, and up to eight NUL bytes at the end can be their own.
#   bzip2: a mark of 48 bits, then a sum of 32 bits and up to 7 bits of fill.
#   xz:    the two bytes `YZ`.
#
# Base R stops for a gzip file that is cut in its last eight bytes (`failed`),
# after it gave all of the text. No text is known here then, and each length
# is more than none.
#
# Text that starts with `BZh`, as bzip2 does, is no pack: base R gives its
# bytes as they are. readr stops by itself for a ZIP file that is cut.
.ms_abort_csv_cut_pack <- function(file, unpacked) {
  text <- unpacked$bytes %||% raw()
  if (!unpacked$packed || (is.null(unpacked$bytes) && is.null(unpacked$failed))) {
    return(invisible(NULL))
  }
  size <- file.size(file)
  pack <- file(file, open = "rb")
  on.exit(close(pack))
  start <- readBin(pack, "raw", 6L)
  seek(pack, max(size - 2^20, 0))
  end <- readBin(pack, "raw", 2^20)
  starts_with <- function(mark) identical(start[seq_along(mark)], as.raw(mark))
  # The bits of `bytes`, the first bit of each byte first.
  bits <- function(bytes) rev(rawToBits(rev(bytes)))
  # Whether the eight bytes before the last `fill` bytes of the pack are the
  # sum and the length of the end of the text. `digest()` can leave out a
  # zero at the start of a sum.
  is_gzip_end <- function(fill) {
    if (size - fill < 18 || fill + 8L > length(end)) {
      return(FALSE)
    }
    sums <- end[length(end) - fill - 7:0]
    long <- sum(as.numeric(sums[5:8]) * 256^(0:3))
    sum_of <- function(bytes) {
      sum <- digest::digest(bytes, algo = "crc32", serialize = FALSE)
      paste0(strrep("0", 8L - nchar(sum)), sum)
    }
    long <= length(text) &&
      sum_of(if (long < length(text)) utils::tail(text, long) else text) == paste(rev(as.character(sums[1:4])), collapse = "")
  }
  cut <- if (starts_with(c(0x1f, 0x8b))) {
    nul <- length(end) - max(which(end != as.raw(0x00)), 0L)
    !any(vapply(max(nul - 8L, 0L):nul, is_gzip_end, logical(1)))
  } else if (starts_with(c(0x42, 0x5a, 0x68)) && !identical(text[1:3], start[1:3])) {
    mark <- bits(as.raw(c(0x17, 0x72, 0x45, 0x38, 0x50, 0x90)))
    last <- bits(utils::tail(end, 11L))
    !any(vapply(1:8, function(at) identical(last[at + 1:48], mark), logical(1)))
  } else {
    starts_with(c(0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00)) && !identical(utils::tail(end, 2L), charToRaw("YZ"))
  }
  if (!cut) {
    return(invisible(NULL))
  }
  cli::cli_abort(
    c(
      "{.file {file}} has packed content that is cut short, damaged or followed by other bytes, so it cannot be read: rows of it could be lost.",
      "i" = "Copy or download the whole file again, or unpack it and pack it again, then try again."
    ),
    class = "metasalmon_damaged_csv",
    reason = "packed content that is cut short, damaged or followed by other bytes"
  )
}

# Stop for a NUL byte: readr leaves out the text of a value after it. The
# byte is in `bytes`, the bytes of the file at `file`, or it is one of the
# problems `found` of a file whose bytes were not looked at. A file in UTF-16
# has one in each ASCII character, and Windows PowerShell 5 writes UTF-16.
.ms_abort_csv_nul <- function(file, bytes = NULL, found = NULL) {
  at <- grepRaw(as.raw(0x00), bytes %||% raw(), fixed = TRUE)
  row <- found$row[found$kind == "nul"]
  if (length(at) + length(row) == 0L) {
    return(invisible(NULL))
  }
  place <- if (length(at) > 0L) {
    .ms_csv_line_name(bytes, at)
  } else {
    .ms_csv_row_name(row[[1L]])
  }
  utf16 <- identical(bytes[1:2], as.raw(c(0xff, 0xfe))) || identical(bytes[1:2], as.raw(c(0xfe, 0xff)))
  cli::cli_abort(
    c(
      "{.file {file}} has a NUL byte, so it cannot be read: the text after it in its value would be lost.",
      "x" = "{place} has the first NUL byte.",
      "i" = if (utf16) {
        "The file starts with the byte order mark of UTF-16, which is what Windows PowerShell 5 writes. Save the file as UTF-8, then try again."
      } else {
        "A file in UTF-16 has such bytes. Save the file as UTF-8, or take the NUL bytes out, then try again."
      }
    ),
    class = "metasalmon_damaged_csv",
    reason = if (utf16) "text in UTF-16" else "a NUL byte"
  )
}

# Stop for a quote that the rule has no cell for. `damage` is that of
# `.ms_csv_quotes()` for the text of `bytes`, the bytes of the file, which
# starts after `above` of them. Without it, the quote is one of the problems
# `found` of a file whose bytes were not looked at: the rest of the file
# after a quote that does not close is one value for readr, so the value is
# in the last row, or in the header.
.ms_abort_csv_quotes <- function(file, bytes = NULL, damage = NULL, above = 0L, found = NULL) {
  row <- found$row[found$kind == "open quote"]
  if (is.null(damage) && length(row) == 0L) {
    return(invisible(NULL))
  }
  place <- if (is.null(damage)) .ms_csv_row_name(row[[1L]]) else .ms_csv_line_name(bytes, above + damage$at)
  inner <- identical(damage$reason, "inner")
  cli::cli_abort(
    c(
      if (inner) {
        "{.file {file}} has a value in double quotes with a quote that is not written twice, so it cannot be read: no rule says where that value ends."
      } else {
        "{.file {file}} has a double quote that does not close, so it cannot be read: the rest of the file after that quote would be one value."
      },
      "x" = if (inner) {
        "{place} has that quote. It is in a value in quotes, and text is after it in the value. Or an earlier quote does not close, and this one is the first that shows it."
      } else if (is.null(damage)) {
        "{place} has that value. It is the last one that the reader finds, and the quote can be in an earlier line of the file."
      } else {
        "{place} has that quote. It opens a value, and no quote after it closes the value."
      },
      "i" = "Put a value that has a double quote in double quotes, and write each quote inside it twice, then try again."
    ),
    class = "metasalmon_damaged_csv",
    reason = if (inner) "a value in quotes with a quote that is not written twice" else "a double quote that does not close"
  )
}

# The cells of a row that have no column, because the row has more cells
# than the header. A value stops the read, or it is left out with a warning
# where `stop` is FALSE. Blank ones are left out, and one warning names their
# rows: a comma in a value with no quotes makes such a row too, where its
# last cells are blank, and then each value after the comma is in the wrong
# column. `trim_ws` is that of the read.
#
# Without `extra`, the rows were read at the width of the header, and readr
# joined the text of those cells to the last column. Then a row that is too
# long stops the read in each case, because its last value is not known.
.ms_csv_extra_cells <- function(file, rows, extra, found, stop, trim_ws) {
  columns <- length(rows)
  counted <- found[found$kind == "cells" & found$row > 0L, ]
  blank <- integer()
  if (length(extra) > 0L) {
    at <- which(Reduce(`|`, lapply(extra, function(cells) !.ms_blank_text(cells))))
    # readr has a problem for each row that is not as wide as the first
    # line, so a row with none is that wide.
    blank <- setdiff(seq_along(extra[[1L]]), c(at, counted$row[counted$cells <= columns]))
  } else {
    at <- counted$row[counted$cells > columns]
    stop <- TRUE
  }
  if (length(at) > 0L) {
    row <- at[[1L]]
    place <- .ms_csv_row_name(row)
    cells <- c(counted$cells[counted$row == row], columns + length(extra))[[1L]]
    value <- if (length(extra) > 0L) {
      after <- vapply(extra, function(cells) cells[[row]], character(1))
      .ms_shown_part(after[!.ms_blank_text(after)][[1L]])
    }
    # A read with no trim keeps a cell as vroom has it, and vroom opens a
    # value in quotes only at its first byte. So a quote after a space or a
    # tab is text there, and each comma of its value made a cell.
    in_row <- vapply(c(rows, extra), function(cells) cells[[row]], character(1))
    unopened <- if (!trim_ws && any(grepl("^[ \t]+\"", in_row))) {
      "{place} has a double quote after a space or a tab. This read keeps white space, so that quote opens no value. Take the white space before the quote out."
    }
    if (stop) {
      cli::cli_abort(
        c(
          "{.file {file}} has a row with more cells than the header, so it cannot be read: its values could be in the wrong columns.",
          "x" = if (is.null(value)) {
            "{place} has {cells} cells, and the header has {columns}."
          } else {
            "{place} has {cells} cells, the header has {columns}, and the value {.val {value}} has no column."
          },
          "i" = "Put a value that has a comma in double quotes, or give each value a column in the header, then try again.",
          "i" = if (is.null(value)) "A comma at the end of a row makes a cell too. Where no value is after it, take it out.",
          "i" = unopened
        ),
        class = "metasalmon_damaged_csv",
        reason = "a row with more cells than the header"
      )
    }
    numbers <- .ms_csv_row_numbers(at)
    cli::cli_warn(
      c(
        "{.file {file}} has {length(at)} row{?s} with more cells than the header, and the values with no column are left out.",
        "x" = "{place} has {cells} cells, the header has {columns}, and the value {.val {value}} has no column.",
        "i" = "The numbers of the rows, counted from the first row below the header: {numbers}.",
        "i" = "A value before them can be in the wrong column. Put a value that has a comma in double quotes.",
        "i" = unopened
      ),
      class = "metasalmon_extra_cells"
    )
  }
  if (length(blank) > 0L) {
    numbers <- .ms_csv_row_numbers(blank)
    cli::cli_warn(
      c(
        "{.file {file}} has {length(blank)} row{?s} with more cells than the header. The cells with no column are blank, and they are left out.",
        "i" = "The header has {columns} cell{?s}. The numbers of the rows, counted from the first row below the header: {numbers}.",
        "i" = "Where a value of such a row has a comma and no double quotes, the values after it are in the wrong columns: put that value in double quotes. Else take the commas at the end of the row out."
      ),
      class = "metasalmon_extra_cells"
    )
  }
}

# One warning for the rows with fewer cells than the header. Their missing
# cells are missing values, which is right for a file whose writer left out
# the commas at the end of a row.
.ms_warn_csv_short_rows <- function(file, rows, found) {
  short <- found$row[found$kind == "cells" & found$row > 0L & found$cells < length(rows)]
  if (length(short) == 0L) {
    return(invisible(NULL))
  }
  numbers <- .ms_csv_row_numbers(short)
  columns <- length(rows)
  cli::cli_warn(
    c(
      "{.file {file}} has {length(short)} row{?s} with fewer cells than the header. The cells that are not there are read as missing values.",
      "i" = "The header has {columns} cells. The numbers of the rows, counted from the first row below the header: {numbers}."
    ),
    class = "metasalmon_short_rows"
  )
}

# A problem of readr that this reader has no rule for, with the text of readr.
.ms_warn_csv_other_problems <- function(file, found) {
  other <- found[found$kind == "other", ]
  if (nrow(other) == 0L) {
    return(invisible(NULL))
  }
  place <- .ms_csv_row_name(other$row[[1L]])
  expected <- other$expected[[1L]]
  actual <- other$actual[[1L]]
  cli::cli_warn(
    c(
      "{.file {file}} has {nrow(other)} problem{?s} that readr reports and this reader has no rule for.",
      "x" = "{place}: readr expected {.val {expected}} and found {.val {actual}}."
    ),
    class = "metasalmon_csv_problem"
  )
}

# Why the reader of a package stops for the CSV file at `file`, as the words
# that a message puts after "has". NULL where it reads the file.
#
# A rewrite asks this before it removes or replaces a data file, and before it
# takes a row of `tables.csv` for one that the reader read (B-588, B-652): no
# caller has the rows of a file that the reader stops for, so a rewrite that
# removed it would lose them. The answer comes from the read itself, so it is
# true for each reason that the reader has.
.ms_reader_refusal <- function(file) {
  tryCatch(
    {
      suppressWarnings(suppressMessages(.ms_read_csv(file, valid_utf8 = TRUE)))
      NULL
    },
    metasalmon_damaged_csv = function(error) error$reason,
    metasalmon_invalid_utf8 = function(error) "text that is not UTF-8",
    # Each other stop, such as for a file that cannot be opened.
    error = function(error) "content that the reader could not read"
  )
}

# Whether the reasons `reasons` of `.ms_reader_refusal()` are all about the
# encoding of a file. The repair of such a file is to save it as UTF-8.
.ms_refusal_is_encoding <- function(reasons) {
  all(reasons %in% c("text that is not UTF-8", "text in UTF-16"))
}
