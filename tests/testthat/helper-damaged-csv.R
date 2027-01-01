# The kinds of damage that the reader of a CSV file stops for
# (`.ms_read_csv()` in `R/csv-read.R`), for the tests of the functions that
# read a CSV file of a package.
damaged_csv_kinds <- c(
  "a value with no column", "a quote that does not close", "a NUL byte", "text in UTF-16"
)

# Write the file at `file` again with one kind of damage: in its last line,
# or, for UTF-16, in each character.
damage_csv_file <- function(file, kind) {
  lines <- readLines(file, warn = FALSE)
  last <- length(lines)
  bytes <- function(lines) charToRaw(paste0(lines, "\n", collapse = ""))
  damaged <- switch(
    kind,
    "a value with no column" = bytes(c(lines[-last], paste0(lines[[last]], ",9"))),
    "a quote that does not close" = bytes(c(lines[-last], paste0("\"", lines[[last]]))),
    # After the first character of the last line.
    "a NUL byte" = append(bytes(lines), as.raw(0x00), after = length(bytes(lines[-last])) + 1L),
    # As Windows PowerShell 5 writes it.
    "text in UTF-16" = c(as.raw(c(0xff, 0xfe)), as.vector(rbind(bytes(lines), as.raw(0x00))))
  )
  writeBin(damaged, file)
  invisible(file)
}
