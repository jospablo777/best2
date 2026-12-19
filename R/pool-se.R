# Standard errors that are themselves estimates.
#
# A small test estimates its own spread from few rows, so its standard error
# may be far too small by luck. Two remedies, used by best_shrink():
#
# 1. The t likelihood. With normal data and an unknown variance, the estimate
#    minus the true effect over its standard error follows a t distribution
#    with the degrees of freedom of the variance, so the likelihood of the
#    true effect is that t (Koenker & Gu, 2026, sec. 6.3, p. 105, who
#    integrate the variance out of the Gaussian model in the same way).
# 2. Pooled variances. When the outcome has a similar spread in every test,
#    each variance borrows from the others (Smyth, 2004).

# Largest degrees of freedom passed to the t likelihood; beyond it the t and
# the normal agree to more than six digits.
max_df <- 1e6

check_df <- function(df, name, call = rlang::caller_env()) {
  ok <- is.numeric(df) && !anyNA(df) && all(df > 0)
  if (!ok) {
    best2_abort(
      c(
        "{.var {name}} must hold positive degrees of freedom.",
        "i" = "For the difference of two means it is about the total number
               of rows minus 2; use {.code Inf} where the standard error is
               known."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  as.numeric(df)
}

#' Pool the variances behind a set of standard errors
#'
#' Each squared standard error is a design factor times the variance of the
#' outcome. For a difference of two means with equal arms the factor is
#' 4 / N with N = df + 2 rows, and that form is used for every test. The
#' variances get a scaled inverse chi-square prior with d0 degrees of freedom
#' and scale s0^2, estimated from their logs (Smyth, 2004, sec. 6.2): with
#' z = log(s^2) and e = z - digamma(d / 2) + log(d / 2),
#' trigamma(d0 / 2) = mean((e - ebar)^2 G / (G - 1) - trigamma(d / 2)) and
#' s0^2 = exp(ebar + digamma(d0 / 2) - log(d0 / 2)). The pooled variance is
#' (d0 s0^2 + d s^2) / (d0 + d), with d0 + d degrees of freedom. When the
#' variances differ no more than chance allows, d0 is infinite and every test
#' gets the common variance.
#'
#' @returns A list with `se`, `df`, `prior_df` (d0) and `prior_sd` (s0).
#' @noRd
pool_variances <- function(se, df) {
  d <- pmin(df, max_df)
  factor <- 4 / (d + 2)
  s2 <- se^2 / factor
  g <- length(se)
  e <- log(s2) - digamma(d / 2) + log(d / 2)
  excess <- mean((e - mean(e))^2 * g / (g - 1) - trigamma(d / 2))
  if (excess <= 0) {
    prior_df <- Inf
    prior_var <- exp(mean(e))
    pooled <- rep(prior_var, g)
  } else {
    half <- inverse_trigamma(excess)
    prior_df <- 2 * half
    prior_var <- exp(mean(e) + digamma(half) - log(half))
    pooled <- (prior_df * prior_var + d * s2) / (prior_df + d)
  }
  list(
    se = sqrt(pooled * factor), df = df + prior_df,
    prior_df = prior_df, prior_sd = sqrt(prior_var)
  )
}

# Standard errors and degrees of freedom of the experiments of a fit, pooled
# when the fit pooled them.
experiment_noise <- function(experiments) {
  list(
    se = experiments[["pooled_se"]] %||% experiments$std.error,
    df = experiments[["df"]] %||% Inf
  )
}

# trigamma(y) lies between 1 / y + 1 / (2 y^2) and 1 / y + 1 / y^2, which
# brackets the root.
inverse_trigamma <- function(x) {
  upper <- (1 + sqrt(1 + 4 * x)) / (2 * x)
  lower <- (1 + sqrt(1 + 2 * x)) / (2 * x)
  stats::uniroot(
    function(log_y) trigamma(exp(log_y)) - x,
    log(c(lower * 0.99, upper * 1.01)),
    tol = 1e-12
  )$root |> exp()
}

# References ----------------------------------------------------------------
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
#
# Smyth, G. K. (2004). Linear models and empirical Bayes methods for assessing
# differential expression in microarray experiments. Statistical Applications
# in Genetics and Molecular Biology, 3(1), 1-25.
# https://doi.org/10.2202/1544-6115.1027
