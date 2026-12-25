# Helper expectations for validation helpers tests
library(metasalmon)
options(metasalmon.sdp_schema_source = "vendored")

# Rebuild `datapackage.json` after a test edits the metadata CSVs by hand, the
# way the documentation tells a user to: read the package and write it back.
# Strict validation refuses a descriptor that disagrees with the CSVs (hub item
# B-48).
rewrite_edited_package <- function(path) {
  package <- read_salmon_datapackage(path)
  suppressMessages(suppressWarnings(write_salmon_datapackage(
    package$resources, package$dataset, package$tables, package$dictionary,
    codes = package$codes, path = path, overwrite = TRUE
  )))
  invisible(path)
}
