#' Sampler settings
#'
#' Settings for the Hamiltonian Monte Carlo sampler of Stan, kept apart from
#' the arguments of [best_fit()] that define the question.
#'
#' @param preset `"default"` runs 4 chains of 1,000 draws after 1,000 warmup
#'   iterations. `"precise"` runs 4 chains of 10,000 draws, for stable limits
#'   of highest-density intervals and for decisions close to their threshold.
#' @param chains Number of chains. At least 4 are recommended, because several
#'   chains reveal convergence problems that one chain hides (Vehtari et al.,
#'   2021).
#' @param iter Iterations per chain, including warmup.
#' @param warmup Warmup iterations per chain.
#' @param cores Number of chains run in parallel. `"auto"` runs them in
#'   parallel when the data are large enough to gain from it: on macOS and
#'   Linux workers start in milliseconds, so chains run in parallel above about
#'   100 points; on Windows starting workers takes seconds, so only fits with
#'   many points use them. A number sets the cores directly.
#' @param adapt_delta Target acceptance rate of the sampler. Raise it, for
#'   example to 0.99, when the fit reports divergent transitions.
#' @param max_points Largest number of distinct points per arm kept exactly.
#'   Larger arms are reduced to weighted bins (see Details of [best_fit()]).
#'   `Inf` keeps every row.
#' @param keep_sample If `TRUE`, keep up to 500 values per arm for the charts
#'   that draw observations. These are raw data (adjusted for the covariates
#'   when there are any); set `FALSE` to drop them.
#' @param keep_stanfit If `TRUE`, keep the `stanfit` object. Its parameters
#'   are on the standardized scale.
#' @returns An object of class `best2_sampler`.
#' @references
#' Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & `r "B\u00fcrkner"`,
#' P.-C.
#' (2021). Rank-normalization, folding, and localization: An improved R-hat
#' for assessing convergence of MCMC. *Bayesian Analysis, 16*(2), 667-718.
#' \doi{10.1214/20-BA1221}
#' @family fitting
#' @export
#' @examples
#' best_sampler()
#' best_sampler("precise")
#' best_sampler(adapt_delta = 0.99)
best_sampler <- function(preset = c("default", "precise"),
                         chains = 4,
                         iter = NULL,
                         warmup = NULL,
                         cores = "auto",
                         adapt_delta = 0.8,
                         max_points = defaults$max_distinct_exact,
                         keep_sample = TRUE,
                         keep_stanfit = FALSE) {
  preset <- rlang::arg_match(preset)
  warmup <- warmup %||% 1000
  iter <- iter %||% (warmup + if (preset == "precise") 10000 else 1000)
  check_count(chains, "chains")
  check_count(iter, "iter")
  check_count(warmup, "warmup", min = 0)
  if (!identical(cores, "auto")) {
    check_count(cores, "cores")
  }
  if (warmup >= iter) {
    best2_abort(
      c(
        "{.arg warmup} must be smaller than {.arg iter}.",
        "x" = "{.arg warmup} is {warmup} and {.arg iter} is {iter}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  is_rate <- is.numeric(adapt_delta) && length(adapt_delta) == 1 &&
    !is.na(adapt_delta) && adapt_delta > 0 && adapt_delta < 1
  if (!is_rate) {
    best2_abort(
      "{.arg adapt_delta} must be a number between 0 and 1.",
      class = "best2_error_bad_argument"
    )
  }
  is_size <- is.numeric(max_points) && length(max_points) == 1 &&
    !is.na(max_points) && max_points >= 10
  if (!is_size) {
    best2_abort(
      "{.arg max_points} must be a number of at least 10, or {.code Inf}.",
      class = "best2_error_bad_argument"
    )
  }
  structure(
    list(
      preset = preset,
      chains = as.integer(chains),
      iter = as.integer(iter),
      warmup = as.integer(warmup),
      cores = if (identical(cores, "auto")) "auto" else as.integer(cores),
      adapt_delta = adapt_delta,
      max_points = max_points,
      keep_sample = isTRUE(keep_sample),
      keep_stanfit = isTRUE(keep_stanfit)
    ),
    class = "best2_sampler"
  )
}

#' @export
print.best2_sampler <- function(x, ...) {
  draws <- x$chains * (x$iter - x$warmup)
  cat("<best2_sampler> ", x$preset, "\n", sep = "")
  cat(
    "  ", x$chains, " chains of ", x$iter - x$warmup, " draws after ",
    x$warmup, " warmup (", format(draws, big.mark = ","), " draws), ",
    "cores: ", x$cores, "\n",
    sep = ""
  )
  cat("  adapt_delta: ", x$adapt_delta, "\n", sep = "")
  cat("  exact points per arm: up to ", format(x$max_points), "\n", sep = "")
  invisible(x)
}

check_count <- function(x, name, min = 1, call = rlang::caller_env()) {
  ok <- is.numeric(x) && length(x) == 1 && !is.na(x) && x == round(x) &&
    x >= min
  if (!ok) {
    best2_abort(
      "{.arg {name}} must be a whole number of at least {min}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

# Cores for a fit. Forked workers (macOS, Linux) start in milliseconds;
# socket workers (Windows) take seconds, so they pay off only for long fits.
resolve_cores <- function(sampler, n_points) {
  if (!identical(sampler$cores, "auto")) {
    return(min(sampler$cores, sampler$chains))
  }
  available <- parallel::detectCores(logical = FALSE)
  if (is.na(available) || available < 2) {
    return(1L)
  }
  # CRAN checks allow at most two cores.
  if (nzchar(Sys.getenv("_R_CHECK_LIMIT_CORES_"))) {
    available <- min(available, 2L)
  }
  threshold <- if (.Platform$OS.type == "windows") 20000 else 100
  if (n_points < threshold) {
    return(1L)
  }
  as.integer(min(sampler$chains, available))
}

# Cores for loo's importance sampling: forked workers where the platform has
# them, at most 4, and at most 2 under CRAN checks.
loo_cores <- function() {
  available <- parallel::detectCores(logical = FALSE)
  if (is.na(available) || .Platform$OS.type == "windows") {
    return(1L)
  }
  limit <- if (nzchar(Sys.getenv("_R_CHECK_LIMIT_CORES_"))) 2L else 4L
  as.integer(max(1L, min(available, limit)))
}

# Runs f(x_i, sampler) over x, in parallel with future.apply when the user's
# future::plan() has more than one worker. Each fit then samples its chains
# on one core: parallel chains inside forked workers can deadlock, and the
# workers already use the cores. Results don't depend on the mode, because
# callers set the seed of every fit.
#
# With `label` a bar shows the progress, and `so_far`, a function of the
# results at hand, can say what they show. In parallel the runs go out in
# batches, so the bar moves after each one.
map_fits <- function(x, f, sampler, label = NULL, so_far = NULL) {
  parallel <- requireNamespace("future.apply", quietly = TRUE) &&
    requireNamespace("future", quietly = TRUE) &&
    future::nbrOfWorkers() > 1
  tick <- if (is.null(label)) {
    function(...) invisible()
  } else {
    start_progress(length(x), label)
  }
  out <- vector("list", length(x))
  note <- function(done) if (!is.null(so_far)) so_far(out[seq_len(done)])
  if (!parallel) {
    for (i in seq_along(x)) {
      value <- f(x[[i]], sampler)
      if (!is.null(value)) out[[i]] <- value
      tick(1, note(i))
    }
    return(out)
  }
  sampler$cores <- 1
  size <- if (is.null(label)) {
    length(x)
  } else {
    max(4 * future::nbrOfWorkers(), ceiling(length(x) / 25))
  }
  for (batch in split(seq_along(x), ceiling(seq_along(x) / size))) {
    out[batch] <- future.apply::future_lapply(
      x[batch], f, sampler,
      future.seed = TRUE
    )
    tick(length(batch), note(max(batch)))
  }
  out
}
