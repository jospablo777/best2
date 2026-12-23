#' Estimate the bias that more rows don't remove
#'
#' Two arms that get the same treatment should differ only by chance. In
#' practice their difference also has a part that comes from the assignment, the
#' logging or the analysis, and that part has the same size with a thousand rows
#' as with a million. `best_bias()` measures it from tests whose true effect is
#' known to be zero, and `best_decide(bias = )` adds it to the uncertainty, so
#' the interval of a large test can't shrink below it.
#'
#' Use the results of A/A tests that ran through the same system as the A/B
#' tests, in the units of the difference to decide. `best_aa()` can't replace
#' them: it splits one data set at random, and a random split has no such bias.
#'
#' Tests that ran twice work too (`repeated = TRUE`). Give the difference
#' between the estimates of the two runs and the standard error of that difference. The
#' true effect cancels, and the bias of each run stays.
#'
#' Epidemiology uses the same idea to calibrate observational studies with
#' negative controls, exposures that are known to have no effect (Schuemie et
#' al., 2014, 2018).
#'
#' @section Formulas:
#' Each test \eqn{i} has an estimate \eqn{x_i} with standard error \eqn{s_i}:
#' \deqn{x_i \sim N(0,\; s_i^2 + \tau^2),}{x_i ~ N(0, s_i^2 + tau^2),}
#' where \eqn{\tau}{tau} is the SD of the bias. Its prior is uniform, which
#' Gelman (2006, sec. 7) recommends with 5 or more groups; with few tests it
#' leans towards more bias. With `repeated = TRUE` the variance is \eqn{s_i^2 +
#' 2 \tau^2}{s_i^2 + 2 tau^2}. The bias is centred at 0, so an offset that every
#' test shares counts as bias too.
#'
#' @param data A data frame with one row per test.
#' @param estimate,std_error Columns with the difference between the arms and
#'   its standard error.
#' @param repeated `FALSE` (default) for A/A tests. `TRUE` when each row
#'   compares two runs of the same test.
#' @returns An object of class `best2_bias`: the posterior draws of the SD of
#'   the bias (`sd`), its median and 95% interval, the number of tests, and
#'   `floor`, half the width of the narrowest 95% interval that a test can
#'   reach with any number of rows.
#' @references
#' Gelman, A. (2006). Prior distributions for variance parameters in
#' hierarchical models (comment on article by Browne and Draper). *Bayesian
#' Analysis, 1*(3), 515-534. \doi{10.1214/06-BA117A}
#'
#' Schuemie, M. J., Ryan, P. B., DuMouchel, W., Suchard, M. A., & Madigan, D.
#' (2014). Interpreting observational studies: Why empirical calibration is
#' needed to correct p-values. *Statistics in Medicine, 33*(2), 209-218.
#' \doi{10.1002/sim.5925}
#'
#' Schuemie, M. J., Hripcsak, G., Ryan, P. B., Madigan, D., & Suchard, M. A.
#' (2018). Empirical confidence interval calibration for population-level effect
#' estimation studies in observational healthcare data. *Proceedings of the
#' National Academy of Sciences, 115*(11), 2571-2577.
#' \doi{10.1073/pnas.1708282114}
#' @family effects and decisions
#' @export
#' @examples
#' past <- data.frame(
#'   difference = c(0.4, -0.9, 0.1, 1.2, -0.3, 0.8, -1.1, 0.2),
#'   se = c(0.3, 0.4, 0.3, 0.5, 0.3, 0.4, 0.4, 0.3)
#' )
#' bias <- best_bias(past, difference, se)
#' bias
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 0.5, seed = 1)
#' best_decide(fit, bias = bias)
#' }
best_bias <- function(data, estimate, std_error, repeated = FALSE) {
  check_data_frame(data)
  if (!rlang::is_bool(repeated)) {
    best2_abort(
      "{.arg repeated} must be {.code TRUE} or {.code FALSE}.",
      class = "best2_error_bad_argument"
    )
  }
  estimate_name <- select_column(data, rlang::enquo(estimate), "estimate")
  se_name <- select_column(data, rlang::enquo(std_error), "std_error")
  x <- data[[estimate_name]]
  se <- data[[se_name]]
  check_outcome(x, estimate_name)
  check_outcome(se, se_name)
  if (any(se <= 0)) {
    best2_abort(
      "Every standard error in {.var {se_name}} must be positive.",
      class = "best2_error_bad_argument"
    )
  }
  if (length(x) < defaults$bias_tests) {
    best2_abort(
      c(
        "{.fn best_bias} needs at least {defaults$bias_tests} tests; there
         {cli::qty(length(x))}{?is/are} {length(x)}.",
        "i" = "Fewer can't tell the bias from the noise of the tests.",
        "i" = "With a value from elsewhere, give its SD to
               {.code best_decide(bias = )}."
      ),
      class = "best2_error_too_few_rows"
    )
  }
  if (repeated) {
    x <- x / sqrt(2)
    se <- se / sqrt(2)
  }
  sd <- bias_draws(x, se)
  structure(
    list(
      sd = sd,
      median = stats::median(sd),
      interval = unname(stats::quantile(sd, c(0.025, 0.975))),
      floor = bias_floor(sd),
      n = length(x),
      repeated = repeated
    ),
    class = "best2_bias"
  )
}

# Draws of the SD of the bias from its posterior on a grid. With a uniform prior
# the posterior falls as sd^-K, so 20 times the spread of the estimates leaves
# out nothing that matters with 5 tests or more.
bias_draws <- function(x, se, n_draws = 4000) {
  top <- 20 * max(sqrt(mean(x^2)), min(se))
  grid <- seq(0, 1, length.out = 4001)^2 * top
  log_density <- vapply(grid, function(sd) {
    sum(stats::dnorm(x, 0, sqrt(se^2 + sd^2), log = TRUE))
  }, numeric(1))
  density <- exp(log_density - max(log_density))
  height <- (utils::head(density, -1) + utils::tail(density, -1)) / 2
  steps <- diff(grid) * height
  share <- c(0, cumsum(steps)) / sum(steps)
  # Even quantiles: the same data give the same draws.
  keep <- !duplicated(share)
  stats::approx(share[keep], grid[keep], stats::ppoints(n_draws), rule = 2)$y
}

# Half the width of the central 95% interval of a bias N(0, sd^2), averaged
# over the draws of its SD.
bias_floor <- function(sd) {
  outside <- function(limit) mean(2 * stats::pnorm(-limit / sd)) - 0.05
  if (max(sd) == 0) {
    return(0)
  }
  stats::uniroot(outside, c(0, 40 * max(sd)), tol = 1e-8 * max(sd))$root
}

# The SDs given to best_decide(bias = ), from a number or from best_bias().
check_bias <- function(bias, call = rlang::caller_env()) {
  if (is.null(bias)) {
    return(NULL)
  }
  if (inherits(bias, "best2_bias")) {
    return(bias$sd)
  }
  ok <- is.numeric(bias) && length(bias) == 1 && is.finite(bias) && bias >= 0
  if (!ok) {
    best2_abort(
      c(
        "{.arg bias} must be the result of {.fn best_bias} or one number of at
         least 0.",
        "i" = "The number is the SD of the bias, in outcome units."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  as.numeric(bias)
}

# Draws of the difference with a bias added to each one. The seed is fixed, so
# the same fit gives the same decision, and changes with the contrast.
add_bias <- function(difference, sd, contrast = 1L) {
  if (is.null(sd)) {
    return(difference)
  }
  n <- length(difference)
  noise <- with_package_seed(contrast, {
    sample(rep_len(sd, n)) * stats::rnorm(n)
  })
  difference + noise
}

#' @export
print.best2_bias <- function(x, ...) {
  number <- function(v) format(signif(v, 3), trim = TRUE)
  cat_wrapped(paste0(
    "Bias that more rows don't remove: SD ", number(x$median),
    ", 95% equal-tailed interval [", number(x$interval[1]), ", ",
    number(x$interval[2]), "]"
  ))
  cat_wrapped(paste0(
    "From ", x$n, if (x$repeated) {
      " tests that ran twice."
    } else {
      " tests with no true effect."
    }
  ))
  cat_wrapped(paste0(
    "The narrowest 95% interval of a test is \u00b1", number(x$floor),
    ", with any number of rows. Give this result to best_decide(bias = )."
  ))
  invisible(x)
}
