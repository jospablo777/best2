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
#'   100 points; in other consoles background sessions open at the first long
#'   fit and stay for the next ones. A number sets the cores directly.
#' @param adapt_delta Target acceptance rate of the sampler. A fit with
#'   divergent transitions is sampled again with 0.99 by itself; raise it, for
#'   example to 0.999, when they are still there.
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
#' best_sampler(adapt_delta = 0.999)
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
    x$warmup, " warmup (", count_text(draws), " draws), ",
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

# What to try after a problem of the sampler, by what the fit used already, so
# that nobody gets the same advice again after following it. Of 37 small data
# sets whose chains did not agree, 40,000 draws settled 33. Of the other four, a
# higher adapt_delta settled three, and a fit without the covariate all of them
# (issue 26).

#' The next sampler to try, as code, or `NULL` when the fit used the last one
#' @noRd
next_sampler <- function(fit, problem = "chains") {
  used <- fit$sampler
  careful <- max(used$adapt_delta, fit$diagnostics$adapt_delta, 0) >= 0.999
  long <- took_many_draws(used)
  if (careful && (long || problem == "divergences")) {
    return(NULL)
  }
  precise <- if (long || problem == "chains") "\"precise\""
  delta <- if (careful || long || problem == "divergences") {
    "adapt_delta = 0.999"
  }
  paste0("best_sampler(", paste(c(precise, delta), collapse = ", "), ")")
}

took_many_draws <- function(sampler) {
  draws <- sampler$iter - sampler$warmup
  isTRUE(draws >= 1e4) || isTRUE(sampler$chains * draws >= 4e4)
}

#' The advice in words, without its final mark
#' @noRd
refit_advice <- function(fit, problem = "chains", mark = "`") {
  conflict <- if (!isTRUE(fit$prior_only)) prior_conflict(fit)
  if (!is.null(conflict) && conflict$p < defaults$prior_conflict_p) {
    # A prior that keeps two groups together against their data leaves a peak
    # for each group that can give way, and a longer run doesn't join them.
    return("Settle the conflict between your prior and the data")
  }
  code <- next_sampler(fit, problem)
  if (!is.null(code)) {
    return(paste0("Refit with ", mark, "sampler = ", code, mark))
  }
  has_nu <- !all(is.infinite(fit$draws$nu))
  paste0(
    if (problem == "chains") {
      "A longer run does not settle this fit, so "
    } else {
      "A higher `adapt_delta` does not settle this fit, so "
    },
    if (length(fit$names$covariates) > 0) {
      "leave out the covariates"
    } else if (has_nu) {
      paste0(
        "use the normal model, ", mark, "priors = best_priors(nu = ",
        "prior_fixed(Inf))", mark
      )
    } else {
      "collect more rows"
    }
  )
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

# Runs f(x_i, sampler) over x. The first run is timed here; when the rest would
# take more than a few seconds they are shared out among the cores
# (R/workers.R), or among the workers of future::plan() when the user set some.
# Each fit then samples its chains on one core, since the fits already use the
# others. Results don't depend on the mode, because callers set the seed of
# every fit.
#
# With `label` a bar shows the progress, and `so_far`, a function of the
# results at hand, can say what they show.
map_fits <- function(x, f, sampler, label = NULL, so_far = NULL) {
  tick <- if (is.null(label)) {
    function(...) invisible()
  } else {
    start_progress(length(x), label)
  }
  note <- function(out) {
    out <- Filter(Negate(is.null), out)
    if (!is.null(so_far) && length(out) > 0) so_far(out)
  }
  single <- sampler
  single$cores <- 1
  if (uses_future()) {
    out <- map_with_future(x, f, single, tick, note, batches = !is.null(label))
    return(out)
  }
  first <- system.time(head <- list(f(x[[1]], single)))[["elapsed"]]
  tick(1, note(head))
  if (length(x) == 1) {
    return(head)
  }
  cores <- if (!identical(sampler$cores, "auto")) {
    sampler$cores
  } else if (first * (length(x) - 1) < 4) {
    1
  } else {
    many_fits_cores()
  }
  state <- new.env(parent = emptyenv())
  state$moved <- 0
  rest <- run_jobs(x[-1], function(i) f(i, single), cores, function(done, out) {
    tick(done - state$moved, note(c(head, out)))
    state$moved <- done
  })
  c(head, rest)
}

# One core stays free for the rest of the computer.
many_fits_cores <- function() {
  max(1, min(available_cores() - 1, 8))
}

uses_future <- function() {
  requireNamespace("future.apply", quietly = TRUE) &&
    requireNamespace("future", quietly = TRUE) &&
    future::nbrOfWorkers() > 1
}

# The runs go out in batches, so the bar moves after each one.
map_with_future <- function(x, f, sampler, tick, note, batches) {
  out <- vector("list", length(x))
  size <- if (batches) {
    max(4 * future::nbrOfWorkers(), ceiling(length(x) / 25))
  } else {
    length(x)
  }
  for (batch in split(seq_along(x), ceiling(seq_along(x) / size))) {
    out[batch] <- future.apply::future_lapply(
      x[batch], f, sampler,
      future.seed = TRUE
    )
    tick(length(batch), note(out))
  }
  out
}
