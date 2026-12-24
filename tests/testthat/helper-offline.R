# A listener for the tests that promise "no network request".
#
# A local socket is named as every HTTP(S) proxy, and nothing is ever read on
# it. libcurl sends each request to the proxy its environment names, and base
# R's url() and download.file() read the same variables, so a request by any of
# them lands here whichever client made it. tests/testthat/
# test-review-metadata-offline.R, where this was written for hub item B-175,
# says what was measured and what the listener cannot hear: a raw
# socketConnection(), a DNS lookup, and a client that is given a proxy of its
# own. A test that uses it must show it hearing, with a request that is known
# to be made.
#
# Retires when no test asserts that a call makes no request.

# Name a local socket as every HTTP(S) proxy for the rest of the calling test.
# Returns a function that counts, and drains, the connections that reached it.
local_proxy_listener <- function(env = parent.frame()) {
  # Twenty distinct candidates drawn at once: under a preserved seed, a draw per
  # attempt would return the same port every time.
  candidates <- 49152L + withr::with_preserve_seed(sample.int(16000L, 20L))
  listener <- NULL
  for (port in candidates) {
    listener <- tryCatch(serverSocket(port), error = function(e) NULL)
    if (!is.null(listener)) {
      break
    }
  }
  if (is.null(listener)) {
    stop("could not open a local listening socket on any of 20 ports")
  }
  withr::defer(close(listener), envir = env)

  proxy <- sprintf("http://127.0.0.1:%d", port)
  withr::local_envvar(
    c(
      http_proxy = proxy, HTTP_PROXY = proxy,
      https_proxy = proxy, HTTPS_PROXY = proxy,
      all_proxy = proxy, ALL_PROXY = proxy,
      no_proxy = NA, NO_PROXY = NA
    ),
    .local_envir = env
  )

  function() {
    reached <- 0L
    while (isTRUE(socketSelect(list(listener), timeout = 0))) {
      close(socketAccept(listener))
      reached <- reached + 1L
    }
    reached
  }
}
