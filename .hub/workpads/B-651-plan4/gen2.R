# gen2.R: files with known cells, as grids. Not the generator of the earlier
# review (rv-read/s1/gen.R): that one is random, this one is a set of grids
# where one thing changes at a time.
#
# A cell is list(raw, v, exact): `raw` is its text in the file, `v` its value,
# `exact` whether a read with no trim has `v` (FALSE where white space is
# beside a quote: there the text of vroom is the rule, and only main is the
# reference).

esc <- function(v) paste0("\"", gsub("\"", "\"\"", v, fixed = TRUE), "\"")
cell <- function(v, style = "b") {
  raw <- switch(style,
    b = v, q = esc(v), sq = paste0(" ", esc(v)), tq = paste0("\t", esc(v)),
    ssq = paste0("  ", esc(v)), qs = paste0(esc(v), " "), sqs = paste0(" ", esc(v), " "),
    stop("style")
  )
  list(raw = raw, v = v, exact = style %in% c("b", "q"), style = style)
}
tokc <- function(r, c) cell(paste0(letters[c], r))
trim <- function(x) gsub("^[ \t\r]+|[ \t\r]+$", "", x)

# The special cells of grid A: name, value, style, and where it may stand.
kinds <- list(
  list("tok", "zz9", "b"), list("num", "007", "b"), list("empty", "", "b"), list("qempty", "", "q"),
  list("NA", "NA", "b"), list("qNA", "NA", "q"), list("inner_space", "x y", "b"),
  list("lead_space", " lead", "b"), list("trail_space", "trail ", "b"), list("tab_lead", "\tt", "b"),
  list("only_space", " ", "b"), list("q_only_space", " ", "q"),
  list("q_lead_space", " in", "q"), list("q_trail_space", "in ", "q"),
  list("comma", "p, q", "q"), list("comma_only", ",", "q"), list("quote_in", "say \"hi\"", "q"),
  list("quote_only", "\"", "q"), list("quote_end", "end\"", "q"), list("quote_start", "\"start", "q"),
  list("two_quotes", "a\"\"b", "q"), list("lf", "l1\nl2", "q"), list("crlf", "l1\r\nl2", "q"),
  list("cr", "m\rn", "q"), list("lf_only", "\n", "q"), list("comma_quote", "a\",\"b", "q"),
  list("quote_comma_space", "a\", \"b", "q"), list("space_quote", "a \"b\" c", "q"),
  list("utf8", "sau\u00f3n \u9bad", "b"), list("q_plain", "plain", "q"),
  list("sq_plain", "plain", "sq"), list("tq_plain", "plain", "tq"), list("ssq_comma", "p, q", "ssq"),
  list("sq_comma", "p, q", "sq"), list("qs_plain", "plain", "qs"), list("sqs_comma", "p, q", "sqs"),
  list("sq_lf", "l1\nl2", "sq"), list("sq_quote", "say \"hi\"", "sq"), list("sq_empty", "", "sq"),
  list("bare_cr", "x\ry", "b"), list("midquote", "5\" pipe", "b"), list("bare_quote_pair", "a\"b\"c", "b")
)
names(kinds) <- vapply(kinds, function(k) k[[1]], "")

eols <- c(lf = "\n", crlf = "\r\n", cr = "\r")
# Mixed: the line end of the header, and that of the rows.
mixed <- list(crlf_lf = c("\r\n", "\n"), lf_crlf = c("\n", "\r\n"), cr_lf = c("\r", "\n"), cr_crlf = c("\r", "\r\n"))

# Put the lines of a table together. `rows` is a list of rows, each a list of
# cells, the first one the header. `eol` is one line end or c(header, rows).
# `extra_lines` inserts text lines: list(after = k, text = "") after line k.
assemble <- function(rows, eol, final, bom = FALSE, blank_after = integer()) {
  lines <- vapply(rows, function(r) paste(vapply(r, function(c) c$raw, ""), collapse = ","), "")
  ends <- if (length(eol) == 1L) rep(eol, length(lines)) else c(eol[[1]], rep(eol[[2]], length(lines) - 1L))
  # A blank line after line k has the line end of line k.
  n <- length(lines)
  after <- ends
  if (!final) after[[n]] <- ""
  blank <- ifelse(seq_len(n) %in% blank_after, ends, "")
  bytes <- charToRaw(enc2utf8(paste0(lines, after, blank, collapse = "")))
  if (bom) c(as.raw(c(0xef, 0xbb, 0xbf)), bytes) else bytes
}

# Write `bytes` packed as `pack` says; the name of the file.
write_packed <- function(bytes, dir, stem, pack) {
  ext <- switch(pack, none = ".csv", gz = ".csv.gz", bz2 = ".csv.bz2", xz = ".csv.xz", zip = ".csv.zip", gzplain = ".csv", stop("pack"))
  f <- file.path(dir, paste0(stem, ext))
  unlink(f)
  if (pack == "none") {
    writeBin(bytes, f)
  } else if (pack == "zip") {
    inner <- file.path(dir, paste0(stem, "-inner.csv"))
    writeBin(bytes, inner)
    z <- file.path(dir, paste0(stem, "-z.zip")); unlink(z)
    system2("zip", c("-q", "-X", "-j", shQuote(z), shQuote(inner)))
    file.rename(z, f); unlink(inner)
  } else {
    con <- switch(pack, gz = , gzplain = gzfile(f, "wb"), bz2 = bzfile(f, "wb"), xz = xzfile(f, "wb"))
    writeBin(bytes, con); close(con)
  }
  f
}

# The truth of a table: names and columns for a read with trim (`trim_ws`
# TRUE) and the texts `na`, or with no trim. NULL where the truth is not
# known by a rule of mine.
truth_of <- function(rows, trim_ws, na, one_col_drop_last = FALSE) {
  if (!trim_ws && !all(vapply(unlist(rows, recursive = FALSE), function(c) c$exact, NA))) return(NULL)
  value <- function(c) if (trim_ws) trim(c$v) else c$v
  names <- vapply(rows[[1]], value, "")
  body <- rows[-1]
  if (one_col_drop_last && length(body) > 0L) body <- body[-length(body)]
  nc <- length(names)
  cols <- lapply(seq_len(nc), function(j) {
    v <- vapply(body, function(r) if (j <= length(r)) value(r[[j]]) else NA_character_, "")
    v[v %in% na] <- NA
    v
  })
  list(names = names, cols = cols, n = length(body))
}

# ---- Grid A: one special cell in a table of plain cells. -------------------
gridA <- local({
  g <- expand.grid(
    kind = names(kinds), pos = c("h1", "h2", "h3", "r1c1", "r1c2", "r1c3", "r2c1", "r2c2", "r2c3", "r3c1", "r3c2", "r3c3"),
    eol = c(names(eols), names(mixed)), final = c(TRUE, FALSE), bom = c(FALSE, TRUE), nc = c(3L, 1L),
    stringsAsFactors = FALSE
  )
  # One column: only the first cell of a row.
  g <- g[g$nc == 3L | g$pos %in% c("h1", "r1c1", "r2c1", "r3c1"), ]
  # A carriage return with no quotes is a line end in a file with old Mac line ends.
  g <- g[!(g$kind == "bare_cr" & g$eol %in% c("cr", "cr_lf", "cr_crlf")), ]
  # One column: a header that is blank is a blank line above the header.
  g <- g[!(g$nc == 1L & g$pos == "h1" & g$kind %in% c("empty", "only_space")), ]
  rownames(g) <- NULL
  g
})
packs <- c("gz", "zip", "bz2", "xz", "gzplain")

genA <- function(i, packed = FALSE) {
  p <- gridA[i, ]
  k <- kinds[[p$kind]]
  nc <- p$nc
  rows <- lapply(0:3, function(r) lapply(seq_len(nc), function(c) if (r == 0L) cell(paste0("n", c)) else tokc(r, c)))
  r <- if (substr(p$pos, 1, 1) == "h") 1L else as.integer(substr(p$pos, 2, 2)) + 1L
  c <- as.integer(substr(p$pos, nchar(p$pos), nchar(p$pos)))
  rows[[r]][[c]] <- cell(k[[2]], k[[3]])
  eol <- if (p$eol %in% names(eols)) eols[[p$eol]] else mixed[[p$eol]]
  bytes <- assemble(rows, eol, p$final, p$bom)
  # One column, an empty line as the last line and no line end after it: no row.
  drop <- nc == 1L && r == 4L && !p$final && k[[3]] == "b" && k[[2]] == ""
  list(bytes = bytes, rows = rows, drop = drop, pack = if (packed) packs[[(i %% length(packs)) + 1L]] else "none",
       tag = paste(unlist(p), collapse = "|"), group = "A")
}

# ---- Grid B: sizes. ---------------------------------------------------------
sizes <- sort(unique(c(outer(c(65536L, 131071L, 131072L), 1:3), outer(c(65536L, 131071L, 131072L), 1:3) - 1L,
                       outer(c(65536L, 131071L, 131072L), 1:3) + 1L)))
gridB <- local({
  g <- expand.grid(
    size = sizes, pad = c("h1", "hlast", "r1c1", "r1last", "r2mid", "rlast_first", "rlast_last", "rows"),
    eol = names(eols), final = c(TRUE, FALSE), variant = c("plain", "qheader", "short_last", "one_col", "gz"),
    stringsAsFactors = FALSE
  )
  g <- g[!(g$variant == "one_col" & g$pad %in% c("hlast", "r1last", "r2mid", "rlast_last")), ]
  rownames(g) <- NULL
  g
})

genB <- function(i) {
  p <- gridB[i, ]
  nc <- if (p$variant == "one_col") 1L else 3L
  eol <- eols[[p$eol]]
  target <- p$size
  mk <- function(nr) {
    rows <- lapply(0:nr, function(r) lapply(seq_len(nc), function(c) if (r == 0L) cell(paste0("n", c)) else tokc(r, c)))
    if (p$variant == "qheader") rows[[1]][[1]] <- cell("n, 1", "q")
    if (p$variant == "short_last") rows[[nr + 1L]] <- rows[[nr + 1L]][1:2]
    rows
  }
  if (p$pad == "rows") {
    # Many rows of the same length, and the last cell of the last row fills up.
    one <- nc * 7L + (nc - 1L) + nchar(eol)
    nr <- max(3L, (target %/% one) - 2L)
    rows <- lapply(0:nr, function(r) lapply(seq_len(nc), function(c) if (r == 0L) cell(paste0("n", c)) else cell(sprintf("%s%06d", letters[c], r))))
    if (p$variant == "qheader") rows[[1]][[1]] <- cell("n, 1", "q")
    if (p$variant == "short_last") rows[[nr + 1L]] <- rows[[nr + 1L]][1:2]
    at <- c(nr + 1L, length(rows[[nr + 1L]]))
  } else {
    nr <- 3L
    rows <- mk(nr)
    at <- switch(p$pad,
      h1 = c(1L, 1L), hlast = c(1L, nc), r1c1 = c(2L, 1L), r1last = c(2L, nc), r2mid = c(3L, 2L),
      rlast_first = c(nr + 1L, 1L), rlast_last = c(nr + 1L, length(rows[[nr + 1L]]))
    )
  }
  now <- length(assemble(rows, eol, p$final))
  need <- target - now
  if (need < 0L) stop("size too small for grid B ", i)
  old <- rows[[at[1]]][[at[2]]]
  rows[[at[1]]][[at[2]]] <- if (old$style == "q") cell(paste0(old$v, strrep("y", need)), "q") else cell(paste0(old$v, strrep("y", need)))
  bytes <- assemble(rows, eol, p$final)
  stopifnot(length(bytes) == target)
  list(bytes = bytes, rows = rows, drop = FALSE, pack = if (p$variant == "gz") "gz" else "none",
       tag = paste(unlist(p), collapse = "|"), group = "B", short = if (p$variant == "short_last") length(rows) - 1L else integer())
}

# ---- Grid C: the length of the header line. --------------------------------
header_sizes <- c(1L, 2L, 3L, 4L, 100L, 4095L, 4096L, 65534L, 65535L, 65536L, 65537L, 70005L, 131070L, 131071L, 131072L, 131073L, 200000L)
gridC <- local({
  g <- expand.grid(
    hsize = header_sizes, shape = c("one_name", "long_first", "long_last", "many_cols", "quoted_comma", "quoted_break", "quoted_last", "empty_names"),
    eol = c(names(eols), "lf_crlf", "crlf_lf"), final = c(TRUE, FALSE), nr = c(0L, 1L, 3L), stringsAsFactors = FALSE
  )
  # The shortest header of each shape.
  least <- c(one_name = 1L, long_first = 3L, long_last = 3L, many_cols = 3L, quoted_comma = 8L, quoted_break = 8L, quoted_last = 8L, empty_names = 1L)
  g <- g[g$hsize >= least[g$shape], ]
  g <- g[!(g$shape == "empty_names" & g$hsize > 100L), ]
  rownames(g) <- NULL
  g
})

genC <- function(i) {
  p <- gridC[i, ]
  n <- p$hsize
  header <- switch(p$shape,
    one_name = list(cell(strrep("h", n))),
    long_first = list(cell(strrep("h", n - 2L)), cell("b")),
    long_last = list(cell("a"), cell(strrep("h", n - 2L))),
    many_cols = {
      # Names of `w` bytes and a comma, and the last name fills up.
      w <- if (n <= 4096L) 1L else 39L
      k <- max(1L, n %/% (w + 1L))
      names <- if (w == 1L) rep("c", k) else sprintf("c%038d", seq_len(k))
      names[[k]] <- strrep("z", n - (w + 1L) * (k - 1L))
      lapply(names, cell)
    },
    quoted_comma = list(cell(paste0("a, ", strrep("h", n - 7L)), "q"), cell("b")),
    quoted_break = list(cell(paste0("a\n", strrep("h", n - 6L)), "q"), cell("b")),
    quoted_last = list(cell("a"), cell(paste0("b, ", strrep("h", n - 7L)), "q")),
    empty_names = lapply(seq_len(n + 1L), function(j) cell(""))
  )
  stopifnot(nchar(paste(vapply(header, function(c) c$raw, ""), collapse = ","), "bytes") == n)
  nc <- length(header)
  rows <- c(list(header), lapply(seq_len(p$nr), function(r) lapply(seq_len(nc), function(c) cell(paste0("v", r, "_", c)))))
  eol <- if (p$eol %in% names(eols)) eols[[p$eol]] else mixed[[p$eol]]
  list(bytes = assemble(rows, eol, p$final), rows = rows, drop = FALSE, pack = "none",
       tag = paste(unlist(p), collapse = "|"), group = "C")
}

# ---- Grid D: rows that do not fit the header. -------------------------------
gridD <- local({
  g <- expand.grid(
    damage = c("short1", "short_to_1", "long_blank", "long_2blank", "long_space", "long_qempty", "long_value", "long_blank_value",
               "long_value_blank", "long_NA", "long_many"),
    where = c("r1", "r3", "r5", "all", "r2r4", "r2to5"), nc = c(1L, 2L, 4L), eol = names(eols), final = c(TRUE, FALSE),
    variant = c("plain", "bom", "gz", "qheader", "blank_before", "break_before", "crlf_in_cell"),
    stringsAsFactors = FALSE
  )
  g <- g[!(g$nc == 1L & g$damage %in% c("short1", "short_to_1")), ]
  g <- g[!(g$nc == 2L & g$damage == "short_to_1"), ]
  rownames(g) <- NULL
  g
})

genD <- function(i) {
  p <- gridD[i, ]
  nc <- p$nc; nr <- 6L
  rows <- lapply(0:nr, function(r) lapply(seq_len(nc), function(c) if (r == 0L) cell(paste0("n", c)) else tokc(r, c)))
  if (p$variant == "qheader") rows[[1]][[1]] <- cell("n, 1", "q")
  # A cell with a line break in quotes in row 1, so that a row is not a line.
  if (p$variant == "break_before") rows[[2]][[1]] <- cell("two\nlines", "q")
  if (p$variant == "crlf_in_cell") rows[[2]][[1]] <- cell("two\r\nlines", "q")
  hit <- switch(p$where, r1 = 1L, r3 = 3L, r5 = 5L, all = 1:6, r2r4 = c(2L, 4L), r2to5 = 2:5)
  if (p$variant %in% c("break_before", "crlf_in_cell")) hit <- setdiff(hit, 1L)
  if (length(hit) == 0L) hit <- 2L
  extra <- switch(p$damage,
    long_blank = list(cell("")), long_2blank = list(cell(""), cell("")), long_space = list(cell(" ")),
    long_qempty = list(cell("", "q")), long_value = list(cell("9")), long_blank_value = list(cell(""), cell("8")),
    long_value_blank = list(cell("7"), cell("")), long_NA = list(cell("NA")), long_many = lapply(1:40, function(j) cell("")),
    NULL
  )
  for (r in hit) {
    if (p$damage == "short1") rows[[r + 1L]] <- rows[[r + 1L]][-nc]
    else if (p$damage == "short_to_1") rows[[r + 1L]] <- rows[[r + 1L]][1L]
    else rows[[r + 1L]] <- c(rows[[r + 1L]], extra)
  }
  eol <- eols[[p$eol]]
  blank_after <- if (p$variant == "blank_before") c(1L, 2L) else integer()
  bytes <- assemble(rows, eol, p$final, bom = p$variant == "bom", blank_after = blank_after)
  # A table with one column: a blank line is a row.
  blank_rows <- if (p$variant == "blank_before" && nc == 1L) c(0L, 1L) else integer()
  list(bytes = bytes, rows = rows, drop = FALSE, pack = if (p$variant == "gz") "gz" else "none",
       tag = paste(unlist(p), collapse = "|"), group = "D", hit = hit, damage = p$damage, nc = nc,
       blank_rows = blank_rows)
}

# ---- Grid E: a quote that does not close, and a NUL byte. -------------------
gridE <- local({
  g <- expand.grid(
    damage = c("open_quote", "open_quote_mid", "nul", "nul_in_quotes", "utf16le", "utf16be"),
    where = c("h1", "hlast", "r1c1", "r1last", "r3c2", "r5c1", "r5last"), nc = c(1L, 3L), eol = names(eols), final = c(TRUE, FALSE),
    variant = c("plain", "bom", "gz", "blank_before", "break_before"), stringsAsFactors = FALSE
  )
  g <- g[!(g$nc == 1L & g$where %in% c("hlast", "r1last", "r3c2", "r5last")), ]
  g <- g[!(g$damage %in% c("utf16le", "utf16be") & (g$where != "h1" | g$variant != "plain")), ]
  rownames(g) <- NULL
  g
})

genE <- function(i) {
  p <- gridE[i, ]
  nc <- p$nc; nr <- 5L
  rows <- lapply(0:nr, function(r) lapply(seq_len(nc), function(c) if (r == 0L) cell(paste0("n", c)) else tokc(r, c)))
  if (p$variant == "break_before") rows[[2]][[nc]] <- cell("two\nlines", "q")
  at <- switch(p$where, h1 = c(1L, 1L), hlast = c(1L, nc), r1c1 = c(2L, 1L), r1last = c(2L, nc), r3c2 = c(4L, 2L), r5c1 = c(6L, 1L), r5last = c(6L, nc))
  if (p$variant == "break_before" && at[1] == 2L) at[1] <- 3L
  old <- rows[[at[1]]][[at[2]]]$v
  raw <- switch(p$damage,
    open_quote = paste0("\"", old), open_quote_mid = paste0("\"", old, "\"\"x"), nul = paste0(old, "\001", "z"),
    nul_in_quotes = paste0("\"", old, "\001", "z\""), old
  )
  rows[[at[1]]][[at[2]]] <- list(raw = raw, v = old, exact = TRUE, style = "x")
  eol <- eols[[p$eol]]
  blank_after <- if (p$variant == "blank_before") 1L else integer()
  bytes <- assemble(rows, eol, p$final, bom = p$variant == "bom", blank_after = blank_after)
  # \001 stands for the NUL byte, which R text cannot hold.
  bytes[bytes == as.raw(0x01)] <- as.raw(0x00)
  if (p$damage %in% c("utf16le", "utf16be")) {
    text <- rawToChar(bytes)
    bytes <- iconv(text, "UTF-8", if (p$damage == "utf16le") "UTF-16LE" else "UTF-16BE", toRaw = TRUE)[[1]]
    bytes <- c(as.raw(if (p$damage == "utf16le") c(0xff, 0xfe) else c(0xfe, 0xff)), bytes)
  }
  # The line of the file with the damaged cell, counted from 1.
  line <- at[1] + (p$variant == "blank_before" && at[1] > 1L) + (p$variant == "break_before" && at[1] > 2L)
  # The row of the table, 0 for the header. One column: the blank line is a row.
  row <- at[1] - 1L + (p$variant == "blank_before" && nc == 1L && at[1] > 1L)
  list(bytes = bytes, rows = rows, drop = FALSE, pack = if (p$variant == "gz") "gz" else "none",
       tag = paste(unlist(p), collapse = "|"), group = "E", damage = p$damage, line = line, row = row, nc = nc)
}

grids <- list(A = list(n = nrow(gridA), gen = genA), P = list(n = nrow(gridA), gen = function(i) genA(i, packed = TRUE)),
              B = list(n = nrow(gridB), gen = genB), C = list(n = nrow(gridC), gen = genC),
              D = list(n = nrow(gridD), gen = genD), E = list(n = nrow(gridE), gen = genE))

# ---- F: random tables for the search of part 5. ----------------------------
# Cells from a small alphabet of the bytes that the conversions of the
# temporary copy look at: quote, comma, space, tab, CR, LF.
genF <- function(i) {
  set.seed(i)
  pick <- function(x, p = NULL) x[[sample.int(length(x), 1L, prob = p)]]
  nc <- pick(c(1L, 2L, 2L, 3L, 4L)); nr <- pick(c(0L, 1L, 2L, 3L, 6L))
  eol_name <- pick(c("lf", "crlf", "cr", "cr", "cr", "lf_crlf", "crlf_lf", "cr_lf", "cr_crlf"), c(3, 3, 3, 3, 3, 1, 1, 1, 1))
  eol <- if (eol_name %in% names(eols)) eols[[eol_name]] else mixed[[eol_name]]
  spacey <- sample.int(3L, 1L) == 1L
  alphabet <- c("a", "b", "1", " ", "\t", ",", "\"", "\r", "\n", "\r\n", "x y", "NA")
  weights <- c(6, 4, 4, 3, 1, 3, 3, 2, 2, 1, 1, 1)
  value <- function() {
    k <- pick(0:5, c(2, 4, 4, 3, 2, 1))
    paste(sample(alphabet, k, TRUE, weights), collapse = "")
  }
  one <- function(header = FALSE, first_of_one_col = FALSE) {
    v <- value()
    # A name of a table with one column is not blank: that would be a blank line.
    if (header && nc == 1L && !grepl("[^ \t\r\n]", v)) v <- paste0("h", v)
    must <- grepl("[,\"\r\n]", v)
    quoted <- must || sample.int(4L, 1L) == 1L
    style <- if (!quoted) "b" else if (spacey) pick(c("q", "sq", "tq", "ssq", "qs", "sqs"), c(3, 3, 1, 1, 1, 1)) else "q"
    cell(v, style)
  }
  rows <- c(list(lapply(seq_len(nc), function(j) one(TRUE))), lapply(seq_len(nr), function(r) lapply(seq_len(nc), function(j) one())))
  final <- sample.int(3L, 1L) != 1L
  bom <- sample.int(8L, 1L) == 1L
  # Blank lines: above the header, and between rows of a table with more columns.
  above <- pick(c(0L, 0L, 0L, 1L, 2L))
  blank_after <- if (nc > 1L && nr > 0L && sample.int(5L, 1L) == 1L) sample(seq_len(nr), 1L) else integer()
  bytes <- assemble(rows, eol, final, bom = FALSE, blank_after = blank_after)
  lead <- if (above > 0L) charToRaw(strrep(if (length(eol) == 1L) eol else eol[[1]], above)) else raw()
  bytes <- c(if (bom) as.raw(c(0xef, 0xbb, 0xbf)), lead, bytes)
  # One column: a blank cell with no quotes as the last line, with no line end: no row.
  last <- rows[[length(rows)]][[1]]
  drop <- nc == 1L && nr > 0L && !final && last$style == "b" && last$raw == ""
  list(bytes = bytes, rows = rows, drop = drop, pack = "none", group = "F",
       tag = paste(nc, nr, eol_name, spacey, final, bom, above, length(blank_after), sep = "|"))
}
grids$F <- list(n = .Machine$integer.max, gen = genF)
