#' Prior distributions
#'
#' Constructors used inside [best_priors()].
#'
#' @param mean,sd Mean and standard deviation.
#' @param shape,rate Parameters of the gamma distribution.
#' @param lower Lower limit of the parameter. For `prior_exponential()`, the
#'   distribution starts at this value, so its mean is `lower + mean`. For
#'   `prior_gamma()`, the distribution is truncated at this value.
#' @param value Constant value. `Inf` requests a normal likelihood when used
#'   for `nu`.
#' @returns An object of class `best2_prior`.
#' @name prior_distributions
#' @examples
#' prior_normal(0, 2)
#' prior_exponential(mean = 29, lower = 1)
NULL

new_prior <- function(dist, ...) {
  structure(list(dist = dist, ...), class = "best2_prior")
}

#' @rdname prior_distributions
#' @export
prior_normal <- function(mean = 0, sd = 1) {
  check_number(mean, "mean")
  check_number(sd, "sd", min = 0)
  new_prior("normal", mean = mean, sd = sd)
}

#' @rdname prior_distributions
#' @export
prior_exponential <- function(mean = 29, lower = 1) {
  check_number(mean, "mean", min = 0)
  check_number(lower, "lower")
  new_prior("exponential", mean = mean, lower = lower)
}

#' @rdname prior_distributions
#' @export
prior_gamma <- function(shape = 2, rate = 0.1, lower = 1) {
  check_number(shape, "shape", min = 0)
  check_number(rate, "rate", min = 0)
  check_number(lower, "lower")
  new_prior("gamma", shape = shape, rate = rate, lower = lower)
}

#' @rdname prior_distributions
#' @export
prior_fixed <- function(value) {
  check_number(value, "value", allow_infinite = TRUE)
  new_prior("fixed", value = value)
}

#' @export
format.best2_prior <- function(x, ...) {
  switch(x$dist,
    normal = sprintf("Normal(%s, %s)", format(x$mean), format(x$sd)),
    exponential = sprintf(
      "%s + Exponential(mean %s)",
      format(x$lower), format(x$mean)
    ),
    gamma = sprintf(
      "Gamma(%s, %s), above %s",
      format(x$shape), format(x$rate), format(x$lower)
    ),
    fixed = sprintf("fixed at %s", format(x$value))
  )
}

#' @export
print.best2_prior <- function(x, ...) {
  cat("<prior> ", format(x), "\n", sep = "")
  invisible(x)
}

#' Priors for `best_fit()`
#'
#' @param preset `"default"` uses weakly informative priors on the standardized
#'   outcome. `"classic"` uses the priors of Kruschke (2013), the ones the
#'   `BEST` package applied with `priors = NULL`.
#' @param effect Prior on the difference between treatment and reference, in
#'   outcome units, made with [prior_normal()]. `NULL` uses a normal prior with
#'   mean 0 and the pooled standard deviation of the outcome. It cannot be
#'   combined with the classic preset.
#' @param nu Prior on the degrees of freedom of the t distribution, made with
#'   [prior_exponential()], [prior_gamma()] or [prior_fixed()]. Limits below 1
#'   are rejected because the mean of the t distribution does not exist there.
#' @returns An object of class `best2_priors`.
#' @references
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' `r "Ju\u00e1rez"`, M. A., & Steel, M. F. J. (2010). Model-based clustering of
#' non-Gaussian panel data based on skew-*t* distributions. *Journal of Business
#' & Economic Statistics, 28*(1), 52-66. \doi{10.1198/jbes.2009.07145}
#' @export
#' @examples
#' best_priors()
#' best_priors("classic")
#'
#' # Effects beyond 4 units are unlikely
#' best_priors(effect = prior_normal(0, 2))
#'
#' # Standard deviation always finite
#' best_priors(nu = prior_exponential(mean = 27.5, lower = 2.5))
best_priors <- function(preset = c("default", "classic"), effect = NULL,
                        nu = prior_exponential(mean = 29, lower = 1)) {
  preset <- rlang::arg_match(preset)
  check_effect_prior(effect, preset)
  check_nu_prior(nu)
  structure(
    list(preset = preset, effect = effect, nu = nu),
    class = "best2_priors"
  )
}

check_effect_prior <- function(effect, preset, call = rlang::caller_env()) {
  if (is.null(effect)) {
    return(invisible())
  }
  if (!inherits(effect, "best2_prior") || effect$dist != "normal") {
    best2_abort(
      "{.arg effect} must be created with {.fn prior_normal}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (preset == "classic") {
    best2_abort(
      c(
        "{.arg effect} can't be set with the classic preset.",
        "i" = "The classic priors of Kruschke (2013) are set on each mean."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

check_nu_prior <- function(nu, call = rlang::caller_env()) {
  if (!inherits(nu, "best2_prior") || nu$dist == "normal") {
    best2_abort(
      c(
        "{.arg nu} has the wrong type of prior.",
        "i" = "Use {.fn prior_exponential}, {.fn prior_gamma} or
               {.fn prior_fixed}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  is_fixed <- nu$dist == "fixed"
  limit <- if (is_fixed) nu$value else nu$lower
  if (limit < 1 || (is_fixed && limit == 1)) {
    best2_abort(
      c(
        "The lower limit of {.arg nu} must be above 1.",
        "x" = "You supplied {limit}.",
        "i" = "The mean of a t distribution doesn't exist for nu of 1 or less."
      ),
      class = "best2_error_nu_limit",
      call = call
    )
  }
}

#' @export
print.best2_priors <- function(x, ...) {
  effect <- if (x$preset == "classic") {
    "implied by wide priors on both means"
  } else if (is.null(x$effect)) {
    "Normal(0, pooled SD of the outcome)"
  } else {
    paste(format(x$effect), "in outcome units")
  }
  cat("<best2_priors> ", x$preset, "\n", sep = "")
  cat("  effect: ", effect, "\n", sep = "")
  cat("  nu:     ", format(x$nu), "\n", sep = "")
  invisible(x)
}

# The smallest nu the prior allows.
nu_lower_limit <- function(priors) {
  nu <- priors$nu
  if (nu$dist == "fixed") nu$value else nu$lower
}
