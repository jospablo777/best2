#' Bayes factor for an effect
#'
#' How much more likely the data are if there is an effect, with sizes
#' spread as `prior` says, than if there is none. A Bayes factor `bf10` of
#' 12 means the data are 12 times more likely under the effect; 1/12 means
#' they are 12 times more likely under no effect.
#'
#' Its use in A/B tests is the stopping rule: with a proper prior fixed
#' before the data, stopping the first time `bf10` exceeds `1 / alpha`
#' declares an effect that is not there with probability at most `alpha`,
#' however often the data are checked (Schultzberg & `r "Fr\u00e5nberg"`,
#' 2026, sec. 3.2.1). In their simulations with a check after every pair of
#' rows, this rule kept the false positive rate at 3.9%, where a posterior
#' probability rule under a flat prior reached 45% (table 2). The guarantee
#' needs a proper prior: with a very wide one, such as the classic priors
#' of Kruschke (2013), almost any data favour no effect, the paradox of
#' Lindley (1957), so they are refused.
#'
#' The fit's posterior gives the likelihood of the effect under a normal
#' approximation: a normal prior, the default, is divided out exactly by
#' subtracting precisions, and other priors by weighting the draws by one
#' over the prior density.
#' A warning says when the fit's prior is so narrow next to the data that
#' the weights are unstable.
#'
#' A Bayes factor is not the probability of an effect. That one also needs how
#' likely an effect was before the data, so Kruschke (2021, p. 1288) asks for
#' the prior probability with which the conclusion reaches a posterior
#' probability of 95%: `prior_needed`. With a Bayes factor of 10 it is 0.655,
#' so an effect that was as likely as not before the data is still below 95%.
#'
#' @section Formulas:
#' With \eqn{\hat\delta}{d} and \eqn{v} the estimate and variance of the
#' effect and \eqn{p_1}{p1} the prior of `prior`,
#' \deqn{\mathrm{BF}_{10} = \frac{\int N(\hat\delta \mid \delta, v)\,
#'   p_1(\delta)\, d\delta}{N(\hat\delta \mid 0, v)}.}{BF10 = integral of
#'   N(d | delta, v) p1(delta) over delta, divided by N(d | 0, v).}
#' For a normal prior \eqn{N(0, \tau^2)}{N(0, tau^2)} it is
#' \deqn{\log \mathrm{BF}_{10} = \frac{1}{2}\log\frac{v}{v + \tau^2} +
#'   \frac{\hat\delta^2 \tau^2}{2v(v + \tau^2)}}{log BF10 = log(v / (v +
#'   tau^2)) / 2 + d^2 tau^2 / (2 v (v + tau^2))},
#' the ratio of the two normal marginal densities of \eqn{\hat\delta}{d}.
#' A one-sided `direction` keeps the prior on one side of 0, renormalized.
#' With posterior draws \eqn{\delta_s}{delta_s} under the fit's prior
#' \eqn{p_0}{p0}, the weights \eqn{w_s \propto 1/p_0(\delta_s)}{w_s
#' proportional to 1 / p0(delta_s)} give \eqn{\hat\delta = \sum_s w_s
#' \delta_s}{d = sum of w_s delta_s} and \eqn{v = \sum_s w_s (\delta_s -
#' \hat\delta)^2}{v = sum of w_s (delta_s - d)^2}. Under no effect,
#' \eqn{\mathrm{BF}_{10}}{BF10} computed as data arrive is a nonnegative
#' martingale, and Ville's inequality gives
#' \deqn{P\left(\sup_n \mathrm{BF}_{10,n} \ge 1/\alpha \mid H_0\right) \le
#'   \alpha}{P(sup over n of BF10_n >= 1 / alpha | H0) <= alpha}
#' (Schultzberg & `r "Fr\u00e5nberg"`, 2026, sec. 3.2.1, eq. 5; Ville,
#' 1939). `prior_needed` is \eqn{19 / (19 + B)}{19 / (19 + B)}, with \eqn{B}
#' the Bayes factor in favour of the hypothesis that the data favour.
#'
#' @param fit An object returned by [best_fit()] with the Student-t,
#'   binomial or count family. For conversions the effect is the log odds
#'   ratio, and for counts the log rate ratio, whose priors those models
#'   set.
#' @param prior The distribution of effects under the alternative, made
#'   with [prior_normal()], [prior_student_t()] or [prior_mixture()], in
#'   the units of the difference (the log odds ratio for conversions, the
#'   log rate ratio for counts).
#'   `NULL` (default) uses the effect prior given to the fit, or a normal with
#'   an SD of one SD of the outcome when the fit used the default. Fix it
#'   before the data, from the size of effects you expect; a prior centred at 0
#'   with a scale near the effects that matter is a common choice.
#' @param direction `"two_sided"` (default) for an effect in either
#'   direction; `"better"` or `"worse"` for an effect only in that
#'   direction, as set by `better` in [best_fit()].
#' @returns A tibble of class `best2_bayes_factor` with one row per
#'   contrast: `contrast`, `direction`, `estimate` and `std_error` (the
#'   normal approximation of the likelihood), `bf10`, `log_bf10` and
#'   `log_bf10_mcse`, the Monte Carlo SE of the log Bayes factor,
#'   `prior_needed`, the prior probability that the favoured hypothesis needs
#'   for a posterior one of 95%, and `prior`, a description of the prior under
#'   the alternative.
#' @references
#' Lindley, D. V. (1957). A statistical paradox. *Biometrika, 44*(1-2),
#' 187-192. \doi{10.1093/biomet/44.1-2.187}
#'
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#'
#' Ville, J. (1939). *`r "\u00c9"`tude critique de la notion de
#' collectif*. Gauthier-Villars.
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
#' Human Behaviour, 5*, 1282-1291. \doi{10.1038/s41562-021-01177-7}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' # Effects of a few IQ points are plausible
#' best_bayes_factor(fit, prior = prior_normal(0, 5))
#' best_bayes_factor(fit, prior = prior_normal(0, 5), direction = "better")
#' }
best_bayes_factor <- function(fit,
                              prior = NULL,
                              direction = c("two_sided", "better", "worse")) {
  check_fit(fit)
  direction <- rlang::arg_match(direction)
  family <- fit$family %||% "student"
  if (family %in% c("lognormal", "hurdle", "survival")) {
    best2_abort(
      c(
        "{.fn best_bayes_factor} needs the Student-t, binomial or count
         family.",
        "i" = "The {family} family fits the difference in means through a
               transformation, so the fit holds no prior on it."
      ),
      class = "best2_error_bad_argument"
    )
  }
  classic <- identical(fit$priors$preset, "classic")
  if (is.null(prior) && classic) {
    best2_abort(
      c(
        "The classic priors can't be the alternative of a Bayes factor.",
        "x" = "They spread the effect over a thousand standard deviations,
               so almost any data favour no effect (Lindley, 1957).",
        "i" = "Give the effects you expect as {.arg prior}, for example
               {.code prior = prior_normal(0, 2)}?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(prior)) {
    check_class(prior, "best2_prior", "prior_normal")
    if (!prior$dist %in% c("normal", "student_t", "mixture")) {
      best2_abort(
        "{.arg prior} must be a normal, Student-t or mixture prior.",
        class = "best2_error_bad_argument"
      )
    }
  }
  # Conversions and counts carry their effect prior on the log odds ratio and
  # the log rate ratio.
  binomial <- family %in% c("binomial", "count")
  fitted_prior <- fit_effect_prior(fit)
  alternative <- if (is.null(prior) && !is.null(fit$priors$effect)) {
    fitted_prior
  } else if (is.null(prior) && !classic) {
    # The default prior of the fit is wide so that it does not touch the
    # estimate. As an alternative hypothesis it would expect huge effects and
    # favour no effect (Lindley, 1957), so one SD is used here.
    prior_normal(0, if (binomial) 1 else fit$scaling$scale)
  } else if (is.null(prior)) {
    NULL
  } else {
    resolve_prior(prior, if (binomial) 1 else fit$scaling$scale)
  }
  side <- switch(direction,
    two_sided = 0,
    better = if (fit$better == "higher") 1 else -1,
    worse = if (fit$better == "higher") -1 else 1
  )
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    draws <- effect_draws(fit, k)
    likelihood <- likelihood_from_draws(draws, fitted_prior)
    log_bf <- log_bf10(likelihood$estimate, likelihood$variance,
      alternative,
      side = side
    )
    tibble::tibble(
      contrast = labels[k],
      direction = direction,
      estimate = likelihood$estimate,
      std_error = sqrt(likelihood$variance),
      bf10 = exp(log_bf),
      log_bf10 = log_bf,
      log_bf10_mcse = log_bf_mcse(draws, fitted_prior, alternative, side),
      # Posterior odds of 19 to 1 for the hypothesis that the data favour
      # (Kruschke, 2021, p. 1288, fig. 2).
      prior_needed = 19 / (19 + exp(abs(log_bf))),
      prior = format(alternative)
    )
  })
  out <- dplyr::bind_rows(rows)
  attr(out, "scale") <- switch(family,
    binomial = "log odds ratio",
    count = "log rate ratio",
    "difference"
  )
  out <- result_table(out, "best2_bayes_factor")
  out
}

#' @export
print.best2_bayes_factor <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  scale <- attr(x, "scale", exact = TRUE) %||% "difference"
  for (i in seq_len(nrow(x))) {
    bf <- x$bf10[i]
    favour <- if (bf >= 1) {
      paste0(
        "the data are ", format_ratio(bf), " times more likely under an ",
        "effect than under none"
      )
    } else {
      paste0(
        "the data are ", format_ratio(1 / bf), " times more likely under ",
        "no effect"
      )
    }
    side <- switch(x$direction[i],
      two_sided = "",
      better = " in the better direction",
      worse = " in the worse direction"
    )
    cat(ui_strong(paste0(
      x$contrast[i], ": BF10 = ", format_ratio(bf)
    )), ui_muted(paste0(
      " (log BF10 ", format_number(x$log_bf10[i], 2),
      ", Monte Carlo SE ", signif(x$log_bf10_mcse[i], 2), ")"
    )), "\n", sep = "")
    cat(
      "  With effects", side, " spread as ", x$prior[i], " on the ",
      scale, ", ", favour, ".\n",
      sep = ""
    )
    if (!is.null(x$prior_needed)) {
      cat_wrapped(paste0(
        "  To be 95% sure of ", if (bf >= 1) "an effect" else "no effect",
        " you had to give it a probability of at least ",
        needed_text(x$prior_needed[i]), " before the data."
      ), exdent = 2)
    }
  }
  cat(ui_muted(paste0(
    "\nStopping the first time BF10 exceeds 1 / alpha keeps false ",
    "positives below alpha under any schedule of looks, if the prior was ",
    "fixed before the data."
  )), "\n\n", sep = "")
  print(tibble::as_tibble(unclass(x)), ...)
  invisible(x)
}

# A lower limit for a probability needs its digits at both ends.
needed_text <- function(p) {
  if (p < 0.01) {
    paste("1 in", format_ratio(signif(1 / p, 2)))
  } else if (p > 0.99) {
    format_level(p)
  } else {
    format_percent(p)
  }
}

# Ratios with three significant digits, written in full below a million.
format_ratio <- function(x) {
  if (!is.finite(x)) {
    return(format(x))
  }
  if (x >= 1e6 || x < 1e-3) {
    return(format(signif(x, 2), scientific = TRUE))
  }
  format(signif(x, 3), big.mark = thousands_mark(x), scientific = FALSE)
}

# Draws of the effect on the scale of its prior: the log odds ratio, the log
# rate ratio or the difference.
effect_draws <- function(fit, k) {
  switch(fit$family %||% "student",
    binomial = fit$draws[[log_odds_name(nrow(fit$arms), k)]],
    count = log(fit$draws[[rate_ratio_name(nrow(fit$arms), k)]]),
    contrast_draws(fit, k)$difference
  )
}

# Monte Carlo SE of the log Bayes factor. It depends on the draws through
# their mean and variance, whose MCSEs (Vehtari et al., 2021) pass through
# numerical derivatives (the delta method). With a normal prior on the
# difference this is the computation of likelihood_from_draws(); with
# another prior it is that of the posterior moments, and the importance
# weights add an error it does not count.
log_bf_mcse <- function(draws, fitted_prior, alternative, side) {
  m <- mean(draws)
  v <- stats::var(draws)
  m_se <- posterior::mcse_mean(draws)
  v_se <- 2 * sqrt(v) * posterior::mcse_sd(draws)
  if (!is.finite(m_se) || !is.finite(v_se) || m_se <= 0 || v_se <= 0) {
    return(NA_real_)
  }
  normal <- !is.null(fitted_prior) && identical(fitted_prior$dist, "normal")
  f <- function(m, v) {
    estimate <- m
    variance <- v
    if (normal && 1 / v > 1 / fitted_prior$sd^2) {
      variance <- 1 / (1 / v - 1 / fitted_prior$sd^2)
      estimate <- variance * (m / v - fitted_prior$mean / fitted_prior$sd^2)
    }
    log_bf10(estimate, variance, alternative, side = side)
  }
  d_m <- (f(m + m_se, v) - f(m - m_se, v)) / 2
  d_v <- (f(m, v + v_se) - f(m, v - v_se)) / 2
  sqrt(d_m^2 + d_v^2)
}

#' Normal approximation of the likelihood from posterior draws
#'
#' A normal prior is divided out in closed form from the posterior mean and
#' variance. Other priors are divided out by weighting each draw by one
#' over the prior density, so the weighted draws follow the likelihood.
#' With no fitted prior (the classic, nearly flat priors) the draws are
#' used as they are.
#' @noRd
likelihood_from_draws <- function(draws, fitted_prior) {
  # A normal prior is divided out exactly: precisions subtract. This stays
  # accurate when the prior is as narrow as the posterior, where importance
  # weights would rest on a few draws.
  if (!is.null(fitted_prior) && identical(fitted_prior$dist, "normal")) {
    m <- mean(draws)
    v <- stats::var(draws)
    precision <- 1 / v - 1 / fitted_prior$sd^2
    if (precision > 0) {
      variance <- 1 / precision
      return(list(
        estimate = variance * (m / v - fitted_prior$mean / fitted_prior$sd^2),
        variance = variance
      ))
    }
  }
  weights <- if (is.null(fitted_prior)) {
    rep(1, length(draws))
  } else {
    log_w <- -log(prior_density(fitted_prior, draws))
    exp(log_w - max(log_w))
  }
  weights <- weights / sum(weights)
  ess <- 1 / sum(weights^2)
  if (ess < 0.1 * length(draws)) {
    best2_warn(
      c(
        "The prior of the fit is narrow next to the data, so the likelihood
         is recovered from {round(ess)} effective draws of
         {length(draws)}.",
        "i" = "Refit with a wider effect prior for a stable Bayes factor."
      ),
      class = "best2_warning_bf_weights"
    )
  }
  estimate <- sum(weights * draws)
  list(
    estimate = estimate,
    variance = sum(weights * (draws - estimate)^2)
  )
}

#' Log Bayes factor of an effect with prior `prior` against no effect,
#' given a normal likelihood with mean `estimate` and variance `variance`.
#' `side` 0 is two-sided; 1 or -1 keeps the prior above or below 0. A
#' normal prior centred at 0 uses the closed form; other priors a grid in
#' log space, which stays finite for large z values.
#' @noRd
log_bf10 <- function(estimate, variance, prior, side = 0) {
  if (prior$dist == "normal" && prior$mean == 0) {
    return(log_bf10_normal(estimate, variance, prior$sd, side))
  }
  sd_lik <- sqrt(variance)
  limits <- prior_quantile(prior, c(1e-7, 1 - 1e-7))
  lower <- min(estimate - 12 * sd_lik, limits[1])
  upper <- max(estimate + 12 * sd_lik, limits[2])
  if (side > 0) lower <- 0
  if (side < 0) upper <- 0
  # The likelihood peak needs points; so does the prior's bulk.
  grid <- sort(unique(c(
    seq(lower, upper, length.out = 4001),
    seq(
      max(lower, estimate - 12 * sd_lik), min(upper, estimate + 12 * sd_lik),
      length.out = 4001
    )
  )))
  log_prior <- log(prior_density(prior, grid))
  if (side != 0) {
    mass <- if (side > 0) 1 - prior_cdf(prior, 0) else prior_cdf(prior, 0)
    log_prior <- log_prior - log(mass)
  }
  # log N(estimate | delta, v) - log N(estimate | 0, v)
  log_ratio <- (2 * estimate * grid - grid^2) / (2 * variance)
  integrand <- log_ratio + log_prior
  top <- max(integrand)
  widths <- diff(grid)
  values <- exp(integrand - top)
  top + log(sum(widths * (values[-1] + values[-length(values)]) / 2))
}

#' Closed form for a normal prior N(0, tau^2), two-sided or one-sided.
#' @noRd
log_bf10_normal <- function(estimate, variance, tau, side = 0) {
  total <- variance + tau^2
  two_sided <- 0.5 * log(variance / total) +
    estimate^2 * tau^2 / (2 * variance * total)
  if (side == 0) {
    return(two_sided)
  }
  # Half-normal prior: twice the two-sided marginal times the posterior
  # probability of the side under the full prior.
  shrunk_mean <- estimate * tau^2 / total
  shrunk_sd <- sqrt(variance * tau^2 / total)
  two_sided + log(2) +
    stats::pnorm(side * shrunk_mean / shrunk_sd, log.p = TRUE)
}

# References -------------------------------------------------------------------
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C. (2021).
# Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
