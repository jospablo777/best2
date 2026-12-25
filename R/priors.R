#' Prior distributions
#'
#' Constructors used inside [best_priors()]. For the effect, `prior_normal()`
#' says how large the difference is likely to be: about 95% of its weight
#' lies within `mean` plus or minus 2 `sd`. `prior_student_t()` has heavier
#' tails: it pulls small estimates toward `mean` but lets a large difference
#' through when the data show one, as the effects of many A/B tests behave
#' (Azevedo et al., 2019). [best_prior_guide()] suggests values.
#'
#' @section Formulas:
#' The densities, with \eqn{\phi}{phi} the standard normal density and
#' \eqn{\Gamma}{Gamma} the gamma function, are
#' \deqn{\mathrm{normal:}\ \frac{1}{\mathrm{sd}}\,\phi\!\left(\frac{x -
#'   \mathrm{mean}}{\mathrm{sd}}\right), \qquad \mathrm{Student\ t:}\
#'   \frac{\Gamma(\frac{\nu+1}{2})}{\Gamma(\frac{\nu}{2})\sqrt{\nu\pi}\,
#'   \mathrm{scale}} \left(1 + \frac{z^2}{\nu}\right)^{-\frac{\nu+1}{2}},}{
#'   normal: phi((x - mean) / sd) / sd,  Student t: Gamma((nu + 1)/2) /
#'   (Gamma(nu/2) sqrt(nu pi) scale) (1 + z^2/nu)^(-(nu + 1)/2),}
#' with \eqn{z = (x - \mathrm{location})/\mathrm{scale}}{z = (x - location) /
#' scale} and \eqn{\nu}{nu} = `df`;
#' \deqn{\mathrm{exponential:}\ \frac{1}{\mathrm{mean}}
#'   \exp\!\left(-\frac{x - \mathrm{lower}}{\mathrm{mean}}\right),\ x \ge
#'   \mathrm{lower}; \qquad \mathrm{gamma:}\ \frac{f_\Gamma(x)}{1 -
#'   F_\Gamma(\mathrm{lower})},\ x \ge \mathrm{lower},}{exponential:
#'   exp(-(x - lower) / mean) / mean for x >= lower;  gamma: f(x) / (1 -
#'   F(lower)) for x >= lower,}
#' where \eqn{f_\Gamma}{f} and \eqn{F_\Gamma}{F} are the density and
#' distribution function of the gamma with `shape` and `rate`. The default
#' prior on \eqn{\nu}{nu}, `prior_exponential(mean = 29, lower = 1)`, is
#' that of Kruschke (2013, appendix A, p. 597).
#'
#' @param mean,sd Mean and standard deviation.
#' @param location,scale,df Centre, scale and degrees of freedom of a Student-t
#'   distribution. Smaller `df` gives heavier tails; `df = 1` is the Cauchy.
#' @param shape,rate Parameters of the gamma distribution.
#' @param lower Lower limit of the parameter. For `prior_exponential()`, the
#'   distribution starts at this value, so its mean is `lower + mean`. For
#'   `prior_gamma()`, the distribution is truncated at this value.
#' @param value Constant value. `Inf` requests a normal likelihood when used
#'   for `nu`.
#' @returns An object of class `best2_prior`.
#' @name prior_distributions
#' @references
#' Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
#' Empirical Bayes estimation of treatment effects with many A/B tests: An
#' overview. *AEA Papers and Proceedings, 109*, 43-47.
#' \doi{10.1257/pandp.20191003}
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#' @examples
#' prior_normal(0, 2)
#' prior_student_t(0, 0.5, df = 3)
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
prior_student_t <- function(location = 0, scale = 1, df = 3) {
  check_number(location, "location")
  check_number(scale, "scale", min = 0)
  check_number(df, "df", min = 0)
  new_prior("student_t", mean = location, sd = scale, df = df)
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
  number <- function(value) format(signif(value, 3))
  # The parameters of a distribution between parentheses.
  within <- function(name, ...) {
    paste0(name, "(", paste(..., sep = list_mark()), ")")
  }
  switch(x$dist,
    normal = within("Normal", number(x$mean), number(x$sd)),
    student_t = within(
      "Student-t", paste("df", number(x$df)), number(x$mean), number(x$sd)
    ),
    mixture = paste0(
      format_percent(x$weight), " ", format(x$components[[1]]), " + ",
      format_percent(1 - x$weight), " ",
      if (is.null(x$components[[2]]$sd)) {
        "the default"
      } else {
        format(x$components[[2]])
      }
    ),
    exponential = sprintf(
      "%s + Exponential(mean %s)",
      format(x$lower), format(x$mean)
    ),
    gamma = paste0(
      within("Gamma", format(x$shape), format(x$rate)), ", above ",
      format(x$lower)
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
#'   `BEST` package applied with `priors = NULL`. `"independent"`, for
#'   conversion rates (`family = "binomial"`), gives each arm's rate a
#'   Beta(1, 1) prior on its own, with exact draws from the posterior.
#'
#'   For conversion rates the default is the model of Gronau et al. (2021):
#'   the mean log odds of the arms has prior `center` and the log odds ratio
#'   of each arm against the reference has prior `effect`, Normal(0, 1), so the
#'   rates are dependent a priori.
#' @param effect Prior on the difference between treatment and reference, in
#'   outcome units, made with [prior_normal()] or [prior_student_t()], or
#'   taken from past experiments with [as_prior()]. `NULL` uses a normal prior
#'   with mean 0 and 2.5 times the standard deviation of the outcome over all
#'   the arms, wide enough to leave the estimate to the data from 5 rows per
#'   arm on. With one group the distance to the reference is added to that SD.
#'   It cannot be combined with the classic preset.
#' @param center For conversion rates, the prior on the mean log odds of the
#'   arms, made with [prior_normal()]. `NULL` centres it at the pooled rate
#'   with an SD of 2, as for counts. Gronau et al. (2021, p. 7) use
#'   `prior_normal(0, 1)`, centred on a rate of 50%, which pulls rare rates up.
#' @param nu Prior on the degrees of freedom of the t distribution, made with
#'   [prior_exponential()], [prior_gamma()] or [prior_fixed()]. Limits below 1
#'   are rejected because the mean of the t distribution does not exist there.
#' @returns An object of class `best2_priors`.
#' @references
#' Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
#' Bayesian inference for the A/B test. *Journal of Statistical Software,
#' 100*(17), 1-39. \doi{10.18637/jss.v100.i17}
#'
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
best_priors <- function(preset = c("default", "classic", "independent"),
                        effect = NULL,
                        nu = prior_exponential(mean = 29, lower = 1),
                        center = NULL) {
  preset <- rlang::arg_match(preset)
  check_effect_prior(effect, preset)
  check_nu_prior(nu)
  if (!is.null(center)) {
    ok <- inherits(center, "best2_prior") && center$dist == "normal"
    if (!ok || preset != "default") {
      best2_abort(
        c(
          "{.arg center} must be a {.fn prior_normal} with the default
           preset.",
          "i" = "It is the prior on the mean log odds of the arms for
                 conversion rates."
        ),
        class = "best2_error_bad_argument"
      )
    }
  }
  structure(
    list(preset = preset, effect = effect, nu = nu, center = center),
    class = "best2_priors"
  )
}

check_effect_prior <- function(effect, preset, call = rlang::caller_env()) {
  if (is.null(effect)) {
    return(invisible())
  }
  ok <- inherits(effect, "best2_prior") &&
    effect$dist %in% c("normal", "student_t", "mixture")
  if (!ok) {
    best2_abort(
      "{.arg effect} must be created with {.fn prior_normal},
       {.fn prior_student_t} or {.fn prior_mixture}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (preset %in% c("classic", "independent")) {
    best2_abort(
      c(
        "{.arg effect} can't be set with the {preset} preset.",
        "i" = "The {preset} priors are set on each arm, not on the
               difference."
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

# Priors without the text that prior_summary() gives them for its print.
plain_priors <- function(priors) {
  attr(priors, "text") <- NULL
  attr(priors, "hint") <- NULL
  class(priors) <- "best2_priors"
  priors
}

#' @export
print.best2_priors <- function(x, scale = NULL, ...) {
  own <- c(
    if (!is.null(x$effect)) "the difference",
    if (!is.null(x$center)) "the center",
    if (!identical(x$nu, best_priors(x$preset)$nu)) "nu"
  )
  cat(ui_strong(paste0(
    "Priors: ", x$preset,
    if (length(own) > 0) {
      paste0(", with your own for ", cli::ansi_collapse(own))
    }
  )), "\n", sep = "")
  lines <- describe_priors(x, scale)
  for (name in names(lines)) {
    text <- strwrap(lines[[name]], width = getOption("width") - 16)
    cat("  ", ui_muted(sprintf("%-12s", paste0(name, ":"))), text[1], "\n",
      sep = ""
    )
    if (length(text) > 1) {
      cat(paste0(strrep(" ", 14), text[-1]), sep = "\n")
    }
  }
  cat(ui_muted(paste0("  ", strwrap(paste(
    "See best_prior_guide() for other choices and autoplot() of the priors",
    "for a picture."
  ), width = getOption("width") - 2))), sep = "\n")
  invisible(x)
}

# The smallest nu the prior allows.
nu_lower_limit <- function(priors) {
  nu <- priors$nu
  if (nu$dist == "fixed") nu$value else nu$lower
}
