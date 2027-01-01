# The one reader of a CSV file of a package (B-651, B-663).
#
# readr 2.2.0 with vroom 1.7.1 reads a plain file right. For other files it is
# wrong, and it says nothing or gives a warning that names no file and no row
# (measured 2026-12-31):
#
#   - A row with more cells than the header: the surplus text is joined to the
#     last cell, so `A,5,` gives `5,`.
#   - A quote that does not close: the rest of the file is one cell.
#   - A NUL byte: the rest of the cell is lost.
#   - A first line with a quote in the middle of a cell: R can end. vroom finds
#     the end of the first line with one rule and splits its cells with
#     another (`find_next_newline()` and `index_region()` in
#     `delimited_index.cc`), and the two do not agree for such a line.
#   - A file with no line end at its end, and a packed file: they are read
#     through a connection in blocks, and that path can lose the last line.
#   - A packed file that is cut short: the text up to the cut is all that is
#     read.
#   - Several threads: a thread can start at a carriage return in a cell with
#     no quotes, and then rows are wrong with nothing reported.
#
# So readr gets only what it reads right: one thread, and a first line whose
# quotes, if it has them, are around whole cells. A plain file
# (`.ms_csv_is_plain()`) goes to readr as its path. The bytes of each other
# file go to a temporary file under a first line of our own
# (`.ms_csv_under_header()`), so that the header of the file is a row of data
# for readr, and only data rows are read by the rule that is right.
#
# `damage` says what a file gets whose rows do not fit its header:
#
#   "stop":            stop for a quote that does not close, for a NUL byte and
#                      for a value with no column. metasalmonpy stops too. Also
#                      stop for a pack that is cut short.
#   "leave_out_extra": the same, but a value with no column is left out with a
#                      warning that names its row.
#   "allow":           no stop and no message. For a caller that asks only what
#                      is in a file that it is about to replace.
#
# Cells with no column that are all blank are left out with no message: a
# spreadsheet writes them. With `blank_extra` "stop" they stop the read too,
# for the EML export, which compares each cell of the file. A row with fewer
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
  # readr gets the path of a plain file, and of a file with no bytes to look
  # at: an empty one, one in a pack that only readr opens, and one that is too
  # long for one vector.
  from_path <- length(bytes) == 0L || (!unpacked$packed && .ms_csv_is_plain(bytes))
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
    under <- .ms_csv_under_header(bytes, read, known, trim_ws = trim_ws, na = na, widen = blank_extra == "leave_out")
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
    .ms_abort_csv_open_quote(file, found)
    .ms_csv_extra_cells(file, rows, extra, found, stop = damage == "stop")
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

# Whether readr reads the file with these bytes right from its path: no NUL
# byte, a line feed at the end, and a first line that is a plain list of two
# or more cells with a line feed, or a carriage return and a line feed, after
# it. A cell of that list has no quote, or it is in quotes and each quote
# inside is there twice.
#
# A file with a quote after a space or a tab is not plain: such a quote can
# open a cell, and only the read under our own line moves it to where vroom
# opens one (`.ms_csv_moved_quotes()`). From its path, `a,b\n5, "x\ny,z"\n`
# had two rows and no message.
#
# A first line with one cell is not plain, because an empty line below it is a
# row with a missing value (B-540), and readr skips empty lines of a path.
#
# A file whose second line has more commas than its first is not plain
# either: its rows are probably wider than its header, as with a comma at the
# end of each row. readr has a problem for each such row of a path, a million
# of them take seconds, and the read under our own line has none.
.ms_csv_is_plain <- function(bytes) {
  has <- function(text) length(grepRaw(text, bytes, fixed = TRUE)) > 0L
  if (bytes[[length(bytes)]] != as.raw(0x0a) || has(as.raw(0x00)) || has(" \"") || has("\t\"")) {
    return(FALSE)
  }
  first_line <- grepRaw("^[^\r\n]*", bytes, value = TRUE)
  # The line end is there: the last byte of the file is a line feed.
  line_end <- bytes[length(first_line) + 1:2]
  crlf <- identical(line_end, as.raw(c(0x0d, 0x0a)))
  second_line <- grepRaw("[^\r\n]*", bytes, offset = length(first_line) + 2L + crlf, value = TRUE)
  commas <- function(line) sum(line == as.raw(0x2c))
  cell <- "([^\",]*|\"([^\"]|\"\")*\")"
  cells <- paste0("^", cell, "(,", cell, ")+$")
  length(grepRaw(cells, first_line)) > 0L && (line_end[[1L]] == as.raw(0x0a) || crlf) &&
    commas(second_line) <= commas(first_line)
}

# Read the CSV text of `bytes` under a first line of our own, `x,x,x`, with
# as many cells as the widest row. `read` is the read of `.ms_read_csv()`, and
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
.ms_csv_under_header <- function(bytes, read, known = NULL, trim_ws = TRUE, na = character(), widen = TRUE) {
  # readr drops a UTF-8 byte order mark at the start of a file, and the mark
  # would now be in the second line. It also skips the blank lines above the
  # header, which here would be rows of a table with one column.
  from <- if (length(bytes) >= 3L && identical(bytes[1:3], as.raw(c(0xef, 0xbb, 0xbf)))) 4L else 1L
  text_at <- grepRaw("[^ \t\r\n]", bytes, offset = from)
  if (length(text_at) == 0L) {
    # No text, so no header and no row.
    return(list(rows = list(), extra = list(), found = .ms_csv_problems(NULL)))
  }
  above <- grepRaw("[\r\n]", bytes[seq_len(text_at - 1L)], all = TRUE)
  from <- max(from, above + 1L)
  # A copy of the bytes only where a part of them is left out.
  if (from > 1L) {
    bytes <- bytes[from:length(bytes)]
  }
  text <- .ms_csv_text_for_readr(bytes, trim_ws)
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path))
  # `.ms_write_bytes()` stops where the disk is full: a file that is cut short
  # there would be read as a file with fewer rows.
  write <- function(width) {
    first_line <- charToRaw(paste(rep("x", width), collapse = ","))
    .ms_write_bytes(c(first_line, text$line_end, text$bytes, text$end), path)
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
  columns <- lapply(seq_len(width), function(at) records[[at]])
  # The header is record 1, and row 0 of `found`.
  if (!trim_ws && text$line_end == as.raw(0x0a) && .ms_csv_has_crlf(bytes)) {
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

# The text of a CSV file as the temporary copy of `.ms_csv_under_header()`
# has it, so that vroom reads each row of it by one rule: `bytes`, the
# `line_end` of the first line above it, `end`, the bytes after it, and
# `lines`, the number of its line breaks and one more.
#
# vroom takes the line end of a file from its first line, which is ours. So
# ours ends as the header of the file does: with a carriage return where the
# first line break that is not in quotes is one with no line feed after it
# (an old Mac). vroom toggles at each quote to find that break, and so does
# this, in all of the file: a first line can be longer than any part of it. A
# quote in the middle of a name is no quote for the cells and hides the break
# from that rule, so a file with a carriage return and no line feed, or with
# one line feed as its last byte, also has it.
#
# Where each quote is around a whole cell (`.ms_csv_moved_quotes()`), the
# quotes say which bytes are in a cell, and two things are changed:
#
#   - Spaces and tabs before a quote that opens a cell: vroom opens a cell in
#     quotes only at its first byte, so `A, "x, y"` had three cells. The quote
#     goes before them, and vroom trims them in the cell, as it does with
#     those after the quote that closes a cell. A read with no trim
#     (`trim_ws` FALSE) has no such quote: see `.ms_csv_moved_quotes()`.
#   - Old Mac line ends: each carriage return that is not in quotes and has no
#     line feed after it becomes a line feed. vroom reads a file with those
#     line ends through a connection, in parts of 131,071 bytes, and loses a
#     short row that ends at the end of a part. A blank line is also a row for
#     it there, which it is not in a file with line feeds.
#
# Where a quote is not around a whole cell, such as the inch mark of
# `5" pipe`, the bytes stay as they are. A file with old Mac line ends then
# gets one line feed after its last carriage return: vroom then reads the
# file as a whole, and that line feed is an empty line and no row.
#
# One such file is changed: it has line feeds too, so its line ends are of
# more than one kind. vroom with the line end of an old Mac leaves each line
# feed in a cell, and `n1\r5" pipe\r\na2\r\n` had the row `\na2`. Where the
# quotes that open or close a cell for vroom (`.ms_csv_cell_quotes()`) do so
# in turn, they say which carriage returns are line ends, and those become
# line feeds. A line feed in a value in quotes stays in its value.
.ms_csv_text_for_readr <- function(bytes, trim_ws) {
  last <- length(bytes)
  quotes <- grepRaw("\"", bytes, fixed = TRUE, all = TRUE)
  returns <- grepRaw("\r", bytes, fixed = TRUE, all = TRUE)
  feeds <- grepRaw("\n", bytes, fixed = TRUE, all = TRUE)
  outside <- function(at) at[findInterval(at, quotes) %% 2L == 0L]
  first_return <- outside(returns)[1L]
  one_feed_at_end <- identical(feeds, last)
  old_mac <- (!is.na(first_return) && !isTRUE(outside(feeds)[1L] <= first_return + 1L)) ||
    (length(returns) > 0L && (length(feeds) == 0L || one_feed_at_end))
  moved <- .ms_csv_moved_quotes(bytes, quotes, trim_ws)
  if (length(moved$quote) > 0L) {
    # Each space and tab goes one place to the right, and the quote is first.
    blank <- sequence(moved$quote - moved$blank, from = moved$blank)
    bytes[blank + 1L] <- bytes[blank]
    bytes[moved$blank] <- as.raw(0x22)
  }
  # The quotes that say which carriage returns are line ends: all of them
  # where each is around a whole cell. Else, in a file that also has line
  # feeds, those that open or close a cell for vroom.
  cell_quotes <- if (!is.null(moved)) {
    quotes
  } else if (old_mac && length(feeds) > 0L && !one_feed_at_end) {
    .ms_csv_cell_quotes(bytes, quotes)
  }
  if (old_mac && !is.null(cell_quotes)) {
    alone <- returns[bytes[pmin(returns + 1L, last)] != as.raw(0x0a)]
    bytes[alone[findInterval(alone, cell_quotes) %% 2L == 0L]] <- as.raw(0x0a)
    old_mac <- FALSE
  } else if (old_mac && one_feed_at_end) {
    # That one line feed is no line of the file.
    length(bytes) <- last - 1L
  }
  line_end <- as.raw(if (old_mac) 0x0d else 0x0a)
  # A last line with no line end gets one: readr can lose such a line.
  end <- c(if (bytes[[length(bytes)]] != line_end) line_end, if (old_mac) as.raw(0x0a))
  list(bytes = bytes, line_end = line_end, end = end, lines = length(returns) + length(feeds) + 1L)
}

# Whether each quote of `bytes`, at the places `quotes`, is around a whole
# cell: a quote that opens a cell is after a comma, a line break or the start
# of the file, and one that closes a cell is before a comma, a line break or
# the end, each with or without spaces and tabs between. Two quotes with
# nothing between them are a quote in the cell. Python reads such a file by
# the same rule (`skipinitialspace`), so metasalmonpy has the same cells.
#
# A read with no trim of white space (`trim_ws` FALSE) keeps the text of a
# cell as vroom has it, and for vroom a quote after a space is text: the
# token of `, "x"` is ` "x"`, as on main. So there a quote that opens a cell
# has no space or tab before it, and no quote is moved.
#
# NULL where a quote is not, or where the last one does not close. Else the
# quotes that open a cell after spaces or tabs: the place of each `quote`, and
# of the first such `blank` before it.
#
# The spaces and tabs are looked at as runs, so that a long run of them costs
# no more than a short one.
.ms_csv_moved_quotes <- function(bytes, quotes, trim_ws) {
  if (length(quotes) %% 2L == 1L) {
    return(NULL)
  }
  if (length(quotes) == 0L) {
    return(list(quote = integer(), blank = integer()))
  }
  last <- length(bytes)
  opening <- quotes[c(TRUE, FALSE)]
  closing <- quotes[c(FALSE, TRUE)]
  blank <- sort(c(grepRaw(" ", bytes, fixed = TRUE, all = TRUE), grepRaw("\t", bytes, fixed = TRUE, all = TRUE)))
  starts <- blank[c(TRUE, diff(blank) != 1L)]
  ends <- blank[c(diff(blank) != 1L, TRUE)]
  # The first place from `at` in the direction `step` that is past the run of
  # spaces and tabs that `at` is in, or `at` where it is in none.
  past_blank <- function(at, step) {
    run <- findInterval(at, starts)
    inside <- run > 0L
    inside[inside] <- at[inside] <= ends[run[inside]]
    at[inside] <- if (step < 0L) starts[run[inside]] - 1L else ends[run[inside]] + 1L
    at
  }
  # Whether the byte at each place of `at` is the edge of a cell. A place
  # before the first byte or after the last one is an edge. So is a quote at
  # the place `beside`, which is the one next to the quote that is judged.
  is_edge <- function(at, beside) {
    in_file <- at >= 1L & at <= last
    found <- rep(as.raw(0x2c), length(at))
    found[in_file] <- bytes[at[in_file]]
    found %in% as.raw(c(0x2c, 0x0d, 0x0a)) | (at == beside & found == as.raw(0x22))
  }
  before <- if (trim_ws) past_blank(opening - 1L, -1L) else opening - 1L
  after <- past_blank(closing + 1L, 1L)
  if (!all(is_edge(before, opening - 1L)) || !all(is_edge(after, closing + 1L))) {
    return(NULL)
  }
  moved <- before < opening - 1L
  list(quote = opening[moved], blank = before[moved] + 1L)
}

# The quotes of `bytes`, at the places `quotes`, that open or close a cell for
# vroom: one that opens is the first byte of a cell, and one that closes is
# before a comma, a line break or the end, with or without spaces and tabs
# between. Two quotes with nothing between them close and open. Each other
# quote, such as the inch mark of `5" pipe`, is text. NULL where those quotes
# do not open and close in turn.
.ms_csv_cell_quotes <- function(bytes, quotes) {
  pair <- diff(quotes) == 1L
  opens <- quotes == 1L | bytes[pmax(quotes - 1L, 1L)] %in% as.raw(c(0x2c, 0x0d, 0x0a)) | c(FALSE, pair)
  closes <- quotes %in% grepRaw("\"[ \t]*([,\r\n]|$)", bytes, all = TRUE) | c(pair, FALSE)
  cell <- opens | closes
  turn <- seq_len(sum(cell)) %% 2L == 1L
  if (sum(cell) %% 2L == 1L || !all(opens[cell][turn]) || !all(closes[cell][!turn])) {
    return(NULL)
  }
  quotes[cell]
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

# The first five of the row numbers `rows`, as a message lists them.
.ms_csv_row_numbers <- function(rows) {
  paste0(paste(utils::head(rows, 5L), collapse = ", "), if (length(rows) > 5L) ", and more")
}

# Stop for a packed file that is cut short, such as a download that did not
# end: base R gives the text up to the cut, or no text, and no error.
# `unpacked` is the answer of `.ms_csv_bytes()` for the file at `file`. The
# last bytes of a pack say that it is whole:
#
#   gzip:  four bytes with the length of the text of its last member. A file
#          that is cut has other bytes there, and a number that is more than
#          all of the text is no such length.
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
  text <- unpacked$bytes
  if (!unpacked$packed || (is.null(text) && is.null(unpacked$failed))) {
    return(invisible(NULL))
  }
  size <- file.size(file)
  pack <- file(file, open = "rb")
  on.exit(close(pack))
  start <- readBin(pack, "raw", 6L)
  seek(pack, max(size - 11, 0))
  end <- readBin(pack, "raw", 11L)
  starts_with <- function(mark) identical(start[seq_along(mark)], as.raw(mark))
  # The bits of `bytes`, the first bit of each byte first.
  bits <- function(bytes) rev(rawToBits(rev(bytes)))
  cut <- if (starts_with(c(0x1f, 0x8b))) {
    size < 18 || sum(as.numeric(end[8:11]) * 256^(0:3)) > length(text)
  } else if (starts_with(c(0x42, 0x5a, 0x68)) && !identical(text[1:3], start[1:3])) {
    mark <- bits(as.raw(c(0x17, 0x72, 0x45, 0x38, 0x50, 0x90)))
    !any(vapply(1:8, function(at) identical(bits(end)[at + 1:48], mark), logical(1)))
  } else {
    starts_with(c(0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00)) && !identical(end[10:11], charToRaw("YZ"))
  }
  if (!cut) {
    return(invisible(NULL))
  }
  cli::cli_abort(
    c(
      "{.file {file}} has packed content that is cut short, so it cannot be read: the rows after the cut would be lost.",
      "i" = "Copy or download the whole file again, then try again."
    ),
    class = "metasalmon_damaged_csv",
    reason = "packed content that is cut short"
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
    paste("Line", length(grepRaw("\r\n|\r|\n", bytes[seq_len(at - 1L)], all = TRUE)) + 1L, "of the file")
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

# Stop for a quote that does not close. The rest of the file after such a
# quote is one value, so the value is in the last row, or in the header.
.ms_abort_csv_open_quote <- function(file, found) {
  open <- found$row[found$kind == "open quote"]
  if (length(open) == 0L) {
    return(invisible(NULL))
  }
  place <- .ms_csv_row_name(open[[1L]])
  cli::cli_abort(
    c(
      "{.file {file}} has a double quote that does not close, so it cannot be read: the rest of the file after that quote would be one value.",
      "x" = "{place} has that value. It is the last one that the reader finds, and the quote can be in an earlier line of the file.",
      "i" = "Put a value that has a double quote in double quotes, and write each quote inside it twice, then try again."
    ),
    class = "metasalmon_damaged_csv",
    reason = "a double quote that does not close"
  )
}

# The cells of a row that have no column, because the row has more cells
# than the header. Blank ones are left out with no message. A value stops the
# read, or it is left out with a warning where `stop` is FALSE.
#
# Without `extra`, the rows were read at the width of the header, and readr
# joined the text of those cells to the last column. Then a row that is too
# long stops the read in each case, because its last value is not known.
.ms_csv_extra_cells <- function(file, rows, extra, found, stop) {
  columns <- length(rows)
  counted <- found[found$kind == "cells" & found$row > 0L, ]
  if (length(extra) > 0L) {
    has_value <- Reduce(`|`, lapply(extra, function(cells) !.ms_blank_text(cells)))
    at <- which(has_value)
  } else {
    at <- counted$row[counted$cells > columns]
    stop <- TRUE
  }
  if (length(at) == 0L) {
    return(invisible(NULL))
  }
  row <- at[[1L]]
  place <- .ms_csv_row_name(row)
  # readr has a problem for each row that is not as wide as the first line,
  # so a row with none is that wide. A count that is not more than the header
  # is that of an empty line below the row, in a file with one column: readr
  # gives the problem of such a line the number of the row above it.
  cells <- c(counted$cells[counted$row == row & counted$cells > columns], columns + length(extra))[[1L]]
  value <- if (length(extra) > 0L) {
    after <- vapply(extra, function(cells) cells[[row]], character(1))
    .ms_shown_part(after[!.ms_blank_text(after)][[1L]])
  }
  # vroom opens a value in quotes only at its first byte. So a quote after a
  # space or a tab is text for a read with no trim, and in a file where
  # another quote is not around a whole value (`.ms_csv_moved_quotes()`). Each
  # comma of that value then made a cell, and the first or the last of those
  # cells has the one quote at its start or at its end.
  in_row <- vapply(c(rows, extra), function(cells) cells[[row]], character(1))
  unopened <- if (any(grepl("^[ \t]*\"[^\"]*$|^[^\"]*\"[ \t]*$", in_row))) {
    "{place} has a double quote that is not the start or the end of a value in quotes. If the file has a space or a tab before that quote, take the white space out: the quote then opens a value."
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
