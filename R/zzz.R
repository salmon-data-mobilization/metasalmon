# Generated helper declarations for R CMD check (non-user-facing).
if (getRversion() >= "2.15.1") {
  utils::globalVariables(c(
    "column_name",
    "dataset_id",
    "notes",
    "suggested_parent_iri",
    "term_definition",
    "term_label",
    "term_type"
  ))
}

# Install only concrete defaults that the caller has not already supplied.
.onLoad <- function(libname, pkgname) {
  .ms_initialize_configuration()
}

# Remind the user that releases are frequent. No network call is made here:
# check_for_updates() runs only when the user calls it.
.onAttach <- function(libname, pkgname) {
  packageStartupMessage(.ms_startup_message(libname, pkgname))
}

.ms_startup_message <- function(libname, pkgname) {
  # The version of the namespace that is loaded, which is also right under
  # pkgload::load_all(), where no installed copy is on the library path.
  version <- unname(getNamespaceVersion(pkgname))
  paste0(
    pkgname, " ", version, "\n",
    "This package changes often. Run check_for_updates() to see if there is a newer release."
  )
}
