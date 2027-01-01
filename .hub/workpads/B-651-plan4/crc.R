# Is a gzip whole: the last eight bytes are the CRC-32 and the length of the last member, whose text is the end of all text.
whole <- function(file) {
  size <- file.size(file); con <- gzfile(file, "rb"); on.exit(close(con)); text <- raw()
  repeat { b <- tryCatch(readBin(con, "raw", 2^24), error = function(e) NULL); if (is.null(b)) return("base R stops"); if (!length(b)) break; text <- c(text, b) }
  end <- tail(readBin(file, "raw", size), 8L); long <- sum(as.numeric(end[5:8]) * 256^(0:3))
  if (long > length(text)) return("cut: length")
  sum32 <- digest::digest(utils::tail(text, long), algo = "crc32", serialize = FALSE)
  if (strtoi(substr(sprintf("%8s", sum32), 1, 4), 16) >= 0 && identical(gsub(" ", "0", sprintf("%8s", sum32)), paste(rev(as.character(end[1:4])), collapse = ""))) "whole" else "cut: sum"
}
set.seed(1); big <- paste0("site,count\n", paste0("S", 1:60000, ",", sample(1e6, 60000), collapse = "\n"), "\n")
pack <- function(...) { f <- tempfile(fileext = ".csv.gz"); unlink(f); for (t in c(...)) { con <- gzfile(f, "ab"); writeBin(charToRaw(t), con); close(con) }; readBin(f, "raw", 1e8) }
put <- function(b) { f <- tempfile(fileext = ".csv.gz"); writeBin(b, f); f }
one <- pack(big); two <- pack(big, "X,1\nY,2\n"); none <- pack("")
for (n in c("one", "two", "none")) cat(n, whole(put(get(n))), "\n")
r <- character(); for (k in 1:400) { b <- if (k %% 2) one else two; r <- c(r, whole(put(b[seq_len(sample(length(b) - 1L, 1))]))) }; print(table(r))
cat("with bytes after the end:", whole(put(c(one, charToRaw("\n")))), whole(put(c(one, raw(512)))), "\n")
t <- charToRaw(strrep(big, 60)); cat(length(t) / 1e6, "MB:", system.time(digest::digest(t, algo = "crc32", serialize = FALSE))[["elapsed"]], "s\n")
