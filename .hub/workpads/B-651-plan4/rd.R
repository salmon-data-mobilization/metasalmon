a <- as.integer(commandArgs(TRUE)); con <- file(sprintf("canon_r.%d", a[1]), "w")
blank <- readLines("canon.blank") == "1"
for (i in seq(a[1], a[3] - 1, by = a[2])) {
  x <- suppressWarnings(readr::read_csv(sprintf("canon/%d.csv", i), col_types = readr::cols(.default = readr::col_character()), na = character(), trim_ws = TRUE, name_repair = "minimal", show_col_types = FALSE, progress = FALSE, lazy = FALSE, num_threads = 1, skip_empty_rows = blank[i + 1]))
  p <- nrow(readr::problems(x))
  writeLines(jsonlite::toJSON(list(n = i, p = p, c = unname(lapply(as.list(x), function(v) { v[is.na(v)] <- ""; I(v) }))), auto_unbox = TRUE), con, useBytes = TRUE)
}
close(con)
