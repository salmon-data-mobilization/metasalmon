#!/usr/bin/env bash
# Install R and the packages that metasalmon needs, in a Claude Code cloud
# container.
#
# Nothing in this repository runs this script, and `.claude` is git-ignored
# here, so there is no committed session hook. The setup script of the cloud
# environment runs it when a container is built, from the directory that holds
# the checkouts:
#
#   if [ -d metasalmon ]; then
#     CLAUDE_CODE_REMOTE=true bash metasalmon/scripts/install_deps.sh
#   fi
#
# It does nothing unless CLAUDE_CODE_REMOTE is "true", so that running it on a
# laptop by accident installs nothing. It is safe to run twice.
#
# Retires when: cloud containers come with R, or the project's environment
# installs R some other way.

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  echo "Skipping dependency installation (not in a cloud container)"
  exit 0
fi

# The package root, wherever the script is called from.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

echo "Installing R and dependencies for metasalmon..."

# System packages: R, the libraries that the R packages link to, qpdf for the
# package check, and `locales` for the two test files that need en_US.UTF-8.
# `apt-get update` comes first: without it apt finds no candidate for
# r-base-core.
SYSTEM_PACKAGES=(
  ca-certificates r-base-core r-base-dev locales qpdf
  libcurl4-openssl-dev libssl-dev libxml2-dev libfontconfig1-dev
  libharfbuzz-dev libfribidi-dev libfreetype-dev libpng-dev libtiff-dev
  libjpeg-dev libpoppler-cpp-dev libgit2-dev libuv1-dev
)
MISSING_PACKAGES=()
for pkg in "${SYSTEM_PACKAGES[@]}"; do
  if ! dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
    MISSING_PACKAGES+=("$pkg")
  fi
done
# pandoc builds the vignettes. A container can have one that apt did not
# install, so ask the command itself and not the package list.
if ! pandoc --version > /dev/null 2>&1; then
  MISSING_PACKAGES+=(pandoc)
fi
if [ "${#MISSING_PACKAGES[@]}" -gt 0 ]; then
  echo "Installing system packages: ${MISSING_PACKAGES[*]}"
  apt-get update -qq
  apt-get install -y -qq --no-install-recommends "${MISSING_PACKAGES[@]}"
fi

if ! locale -a | grep -qi '^en_US\.utf-\?8$'; then
  locale-gen en_US.UTF-8
fi

# R packages. The default repository serves binaries for this Ubuntu release,
# which takes minutes where building from source takes much longer. R has to
# name itself in the user agent for the binaries to be served.
# A release with no code name gets CRAN itself, which builds from source.
. /etc/os-release
DEFAULT_REPO="https://cloud.r-project.org"
if [ -n "${VERSION_CODENAME:-}" ]; then
  DEFAULT_REPO="https://packagemanager.posit.co/cran/__linux__/${VERSION_CODENAME}/latest"
fi
REPO="${METASALMON_CRAN_REPO:-$DEFAULT_REPO}"
case "$REPO" in
  https://*) ;;
  *)
    echo "METASALMON_CRAN_REPO must use https://"
    exit 1
    ;;
esac

echo "Installing R packages from ${REPO}..."
METASALMON_CRAN_REPO="$REPO" Rscript -e '
  options(
    repos = c(CRAN = Sys.getenv("METASALMON_CRAN_REPO")),
    HTTPUserAgent = sprintf(
      "R/%s R (%s)", getRversion(),
      paste(getRversion(), R.version[["platform"]], R.version[["arch"]], R.version[["os"]])
    ),
    timeout = max(600, getOption("timeout")),
    Ncpus = max(1L, parallel::detectCores())
  )

  # What a development session uses, then everything DESCRIPTION names.
  # codetools is here because r-base-core comes without the recommended
  # packages, DESCRIPTION does not name it, and one test of
  # test-semantic-review-packet.R walks the call graph with it.
  bootstrap <- c("remotes", "devtools", "rcmdcheck", "roxygen2", "testthat", "codetools")
  missing <- bootstrap[!vapply(bootstrap, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing) > 0) {
    install.packages(missing, quiet = TRUE)
  }
  remotes::install_deps(dependencies = TRUE, upgrade = "never", quiet = TRUE)

  # A package that did not install fails the script here, by name, and not in
  # the first test that needs it.
  deps <- remotes::local_package_deps(dependencies = TRUE)
  absent <- deps[!vapply(deps, requireNamespace, logical(1), quietly = TRUE)]
  if (length(absent) > 0) {
    stop("R packages not installed: ", paste(absent, collapse = ", "))
  }
  cat("R packages installed successfully\n")
'

echo "R setup complete!"
