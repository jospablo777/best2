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
#' over the prior density. With a prior that you chose, the t model runs with
#' the default one too, and that run gives the likelihood. In the other models
#' such a prior can say more than the data or lie far from them, and then too
#' little is left to divide. The rows give the estimate and its variance in
#' those fits, or a run with the default prior when there are covariates.
#'
#' Conversion rates with uniform priors (`best_priors("independent")` and rates
#' measured on the same units) have no prior on the log odds ratio. Their draws
#' are first weighted to follow the default model, so the Bayes factor is the
#' one of a fit with the default priors.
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
#'
#' The draws of the fit have mean \eqn{m} and variance \eqn{V}. When the
#' fit's prior is \eqn{N(m_0, \tau_0^2)}{N(m0, tau0^2)},
#' \deqn{\frac{1}{v} = \frac{1}{V} - \frac{1}{\tau_0^2}, \qquad \hat\delta =
#'   v \left(\frac{m}{V} - \frac{m_0}{\tau_0^2}\right).}{1 / v = 1 / V - 1 /
#'   tau0^2,  d = v (m / V - m0 / tau0^2).}
#' With another prior \eqn{p_0}{p0}, draws \eqn{\delta_s}{delta_s} and
#' weights \eqn{w_s \propto 1/p_0(\delta_s)}{w_s proportional to 1 /
#' p0(delta_s)} give \eqn{\hat\delta = \sum_s w_s \delta_s}{d = sum of w_s
#' delta_s} and \eqn{v = \sum_s w_s (\delta_s - \hat\delta)^2}{v = sum of w_s
#' (delta_s - d)^2}. For the t model with a prior that you chose, the draws are
#' those of the run with the default prior. In the other models, when such a
#' prior has \eqn{V \ge \tau_0^2 / 2}{V >= tau0^2 / 2}, or the division moves
#' the estimate by more than \eqn{2 \sqrt{V}}{2 sqrt(V)}, the rows give both:
#' the difference of the means for `family = "mean"`, and the log of the ratio
#' of the total rates for counts. Conversions take the weights below.
#'
#' For rates \eqn{p_r} and \eqn{p_t} with uniform priors, \eqn{\beta}{beta}
#' the mean of their log odds and \eqn{N(b, 2^2)}{N(b, 2^2)} its default prior,
#' the draws take the weights
#' \deqn{w_s \propto \frac{N(\beta_s \mid b, 2^2)\, N(\delta_s \mid 0,
#'   1)}{p_r (1 - p_r)\, p_t (1 - p_t)}}{w_s proportional to N(beta_s | b, 2^2)
#'   N(delta_s | 0, 1) / (p_r (1 - p_r) p_t (1 - p_t))}
#' before \eqn{m} and \eqn{V} are taken, since a uniform prior on \eqn{p} is
#' the density \eqn{p(1 - p)} on its log odds. Rates of the same units also
#' take \eqn{\sqrt{\theta_1 \theta_2 \theta_3 \theta_4} / u}{sqrt(theta_1
#' theta_2 theta_3 theta_4) / u}, with \eqn{\theta}{theta} the shares of units
#' by their two answers and \eqn{u} the width of the values that the two rates
#' leave for the share with both. It gives that share a uniform prior.
#'
#' Under no effect,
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
#'   `log_bf10_mcse`, the Monte Carlo SE of the log Bayes factor (0 when the
#'   rows give the estimate), `prior_needed`, the prior probability that the
#'   favoured hypothesis needs for a posterior one of 95%, and `prior`, a
#'   description of the prior under the alternative.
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
  check_result(fit)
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
    likelihood <- effect_likelihood(fit, k, fitted_prior)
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
      log_bf10_mcse = log_bf_mcse(likelihood, alternative, side),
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
    noise <- x$log_bf10_mcse[i]
    cat(ui_strong(paste0(
      x$contrast[i], ": BF10 = ", format_ratio(bf)
    )), ui_muted(paste0(
      " (log BF10 ", format_number(x$log_bf10[i], 2),
      if (isTRUE(noise == 0)) {
        ", from the rows)"
      } else {
        paste0(", Monte Carlo SE ", signif(noise, 2), ")")
      }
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
# rate ratio, the difference in the means of the logs or the difference.
effect_draws <- function(fit, k) {
  log_center <- function(arm) {
    fit$draws[[paste0("log_", variable_names(nrow(fit$arms))$mu[arm])]]
  }
  switch(fit$family %||% "student",
    binomial = fit$draws[[log_odds_name(nrow(fit$arms), k)]],
    count = log(fit$draws[[rate_ratio_name(nrow(fit$arms), k)]]),
    lognormal = ,
    hurdle = log_center(k + 1) - log_center(1),
    contrast_draws(fit, k)$difference
  )
}

#' What the data say of an effect, for its Bayes factor
#'
#' effect_of_data(), except for conversions whose prior can't be divided out:
#' their counts give exact draws, which hold for an arm without conversions
#' too.
#' @returns The list of effect_of_data(), with the `weights` of its draws.
#' @noRd
effect_likelihood <- function(fit, k, prior) {
  if (!identical(fit$priors$preset, "independent")) {
    data <- effect_of_data(fit, k, prior)
    if (!is.null(data$draws) || !identical(fit$family, "binomial")) {
      data$variance <- normal_variance(data$variance, data$df)
      return(data)
    }
  }
  effect <- weighted_log_odds(fit, k)
  prior <- resolve_prior(prior_normal(0, 1), 1)
  c(
    likelihood_from_draws(effect$draws, prior, effect$weights),
    effect, list(prior = prior)
  )
}

#' Log odds ratio of two rates from the counts, as the default model sees it
#'
#' For fits whose prior can't be divided out: `best_priors("independent")` and
#' rates of the same units have uniform priors of the rates, and none on the log
#' odds ratio. Exact draws under uniform priors take weights that replace these
#' with the priors of the default model (Gronau et al., 2021), so their moments
#' are those of the default fit. Dividing the draws by the density that uniform
#' rates give to the log odds ratio is the other way: with 20 rows per arm it
#' misses the log Bayes factor of the default model by 0.22 (root mean square),
#' against 0.04 for the weights.
#'
#' Rates of the same units come from the shares of units by their two answers,
#' with half a unit of prior in each, as in the fit.
#' @returns A list with `draws` and `weights`.
#' @noRd
weighted_log_odds <- function(fit, k) {
  log_weight <- 0
  n <- posterior::ndraws(fit$draws)
  if (is.null(fit$matched)) {
    arms <- fit$arms[c(1, k + 1), ]
    rates <- with_package_seed(fit$seed, lapply(1:2, function(j) {
      hits <- arms$successes[j]
      stats::rbeta(n, 1 + hits, 1 + arms$n[j] - hits)
    }))
    r <- rates[[1]]
    t <- rates[[2]]
  } else {
    shares <- answer_shares(fit, k, n)
    r <- shares[, 2] + shares[, 4]
    t <- shares[, 3] + shares[, 4]
    room <- pmin(r, t) - pmax(0, r + t - 1)
    log_weight <- rowSums(log(shares)) / 2 - log(room)
  }
  r <- stats::qlogis(r)
  t <- stats::qlogis(t)
  center <- binomial_center(fit$arms, fit$priors)
  log_weight <- log_weight +
    stats::dnorm((r + t) / 2, center$mean, center$sd, log = TRUE) +
    stats::dnorm(t - r, 0, 1, log = TRUE) -
    stats::dlogis(r, log = TRUE) - stats::dlogis(t, log = TRUE)
  list(draws = t - r, weights = exp(log_weight - max(log_weight)))
}

# Draws of the shares of units by their answers in the reference and in arm
# k + 1: neither, the reference only, the treatment only, both.
answer_shares <- function(fit, k, n) {
  pattern <- seq_along(fit$matched$patterns) - 1
  one <- function(j) bitwAnd(pattern, 2^(j - 1)) > 0
  cell <- factor(1 + one(1) + 2 * one(k + 1), 1:4)
  units <- as.vector(rowsum(fit$matched$patterns, cell))
  parts <- with_package_seed(fit$seed, matrix(
    stats::rgamma(4 * n, rep(units + 0.5, each = n)), n
  ))
  parts / rowSums(parts)
}

draws_moments <- function(draws, weights = NULL) {
  if (is.null(weights)) {
    return(list(mean = mean(draws), variance = stats::var(draws)))
  }
  weights <- weights / sum(weights)
  center <- sum(weights * draws)
  list(mean = center, variance = sum(weights * (draws - center)^2))
}

# MCSEs of the mean and the variance (Vehtari et al., 2021). Weighted draws are
# independent of each other.
moments_mcse <- function(draws, seen, weights = NULL) {
  if (is.null(weights)) {
    return(c(
      posterior::mcse_mean(draws),
      2 * sqrt(seen$variance) * posterior::mcse_sd(draws)
    ))
  }
  weights <- weights / sum(weights)
  squares <- (draws - seen$mean)^2
  sqrt(c(
    sum(weights^2 * squares), sum(weights^2 * (squares - seen$variance)^2)
  ))
}

# Monte Carlo SE of the log Bayes factor. It depends on the draws through
# their mean and variance, whose MCSEs pass through numerical derivatives (the
# delta method). With a normal prior on the difference this is the computation
# of likelihood_from_draws(); with another prior it is that of the posterior
# moments, and the importance weights add an error it does not count. `data` is
# the result of effect_likelihood(). The rows give an estimate without noise,
# and a run with the default prior one whose prior is out already.
log_bf_mcse <- function(data, alternative, side) {
  if (!is.null(data$draws)) {
    seen <- draws_moments(data$draws, data$weights)
    error <- moments_mcse(data$draws, seen, data$weights)
  } else if (!is.null(data$error)) {
    seen <- list(mean = data$estimate, variance = data$variance)
    error <- data$error
  } else {
    return(0)
  }
  fitted_prior <- data$prior
  m <- seen$mean
  v <- seen$variance
  m_se <- error[1]
  v_se <- error[2]
  if (!is.finite(m_se) || !is.finite(v_se) || m_se <= 0 || v_se <= 0) {
    return(NA_real_)
  }
  normal <- !is.null(fitted_prior) && identical(fitted_prior$dist, "normal")
  f <- function(m, v) {
    data <- if (normal) {
      divide_normal(m, v, fitted_prior)
    } else {
      list(estimate = m, variance = v)
    }
    log_bf10(data$estimate, data$variance, alternative, side = side)
  }
  d_m <- (f(m + m_se, v) - f(m - m_se, v)) / 2
  d_v <- (f(m, v + v_se) - f(m, v - v_se)) / 2
  sqrt(d_m^2 + d_v^2)
}

#' Normal approximation of the likelihood from posterior draws
#'
#' A normal prior is divided out in closed form from the posterior mean and
#' variance: this stays accurate when the prior is as narrow as the posterior,
#' where weights would rest on a few draws and an arm without conversions gave
#' a log Bayes factor of 420,004. Other priors are divided out by weighting
#' each draw by one over the prior density, so the weighted draws follow the
#' likelihood. With no fitted prior (the classic, nearly flat priors) the draws
#' are used as they are. `weights` makes the draws follow the posterior under a
#' normal `fitted_prior` when they were taken under another prior.
#' @noRd
likelihood_from_draws <- function(draws, fitted_prior, weights = NULL) {
  if (!is.null(fitted_prior) && identical(fitted_prior$dist, "normal")) {
    seen <- draws_moments(draws, weights)
    return(divide_normal(seen$mean, seen$variance, fitted_prior))
  }
  weights <- if (is.null(fitted_prior)) {
    rep(1, length(draws))
  } else {
    log_w <- -log_prior_density(fitted_prior, draws)
    exp(log_w - max(log_w))
  }
  seen <- draws_moments(draws, weights)
  list(estimate = seen$mean, variance = seen$variance)
}

# The estimate and variance of the data from a posterior mean `m` and variance
# `v` under a normal prior: precisions subtract. When the data say next to
# nothing the posterior is as wide as the prior, and the noise of the draws can
# make it wider. The data then count for a hundredth of the prior, about the
# noise of the variance of 4,000 draws.
divide_normal <- function(m, v, prior) {
  precision <- max(1 / v - 1 / prior$sd^2, 0.01 / prior$sd^2)
  list(
    estimate = (m / v - prior$mean / prior$sd^2) / precision,
    variance = 1 / precision
  )
}

# How much half the variance of the logs changes when their centers move from
# the draws `from` to the draws `to`: a mean of lognormal values is
# exp(mu + sigma^2 / 2). A prior far from the rows holds the centers away from
# them, and the variance grows to reach the rows. Given the center, it is
# proportional to the sum of the squares around it.
spread_moves <- function(fit, k, from, to) {
  if (!isTRUE(fit$family %in% c("lognormal", "hurdle"))) {
    return(0)
  }
  arms <- c(1, k + 1)
  rows <- row_centers(fit)[arms, ]
  squares <- function(mu) {
    t((t(mu) - rows$estimate)^2 + rows$variance * rows$df)
  }
  names <- paste0("log_", variable_names(nrow(fit$arms))$sigma[arms])
  sigma <- cbind(fit$draws[[names[1]]], fit$draws[[names[2]]])
  sigma^2 / 2 * (squares(to) / squares(from) - 1)
}

#' The difference that the data give, without the prior of the fit
#'
#' Normal approximation of the likelihood of the difference in outcome units,
#' for the calculations that bring a prior of their own or none. The prior of
#' the t model is on the difference and is divided out. In the other families
#' it is on the log odds ratio, the log rate ratio or the difference in the
#' means of the logs. A prior that the user chose comes out there
#' (effects_of_data()), and the difference is computed again from draws of the
#' effect, of the reference and of the spread of the logs without it.
#'
#' The default priors of those families stay in. They pull a log odds ratio by
#' 2% with 100 conversions per arm.
#' @param difference Draws of the difference of contrast `k`, which may hold
#'   the noise of a bias.
#' @returns A list with `estimate` and `variance`.
#' @noRd
difference_of_data <- function(fit, difference, k) {
  chosen <- !is.null(fit$priors$effect)
  if (!chosen && !identical(fit$family %||% "student", "student")) {
    return(likelihood_from_draws(hold_tails(difference, fit), NULL))
  }
  prior <- fit_effect_prior(fit)
  if (!chosen) {
    return(likelihood_from_draws(difference, prior))
  }
  noise <- difference - contrast_draws(fit, k)$difference
  free <- fit$without_prior
  if (!is.null(free)) {
    return(list(
      estimate = free$difference[k] + mean(noise),
      variance = free$difference_variance[k] + stats::var(noise)
    ))
  }
  if (identical(fit$family %||% "student", "student")) {
    data <- effect_of_data(fit, k, prior)
    return(list(
      estimate = data$estimate + mean(noise),
      variance = normal_variance(data$variance, data$df) + stats::var(noise)
    ))
  }
  # The effect and the center of the reference on the scale of the prior.
  data <- effects_of_data(fit, prior)
  pair <- c(k, nrow(fit$arms))
  old <- effects_draws(fit)[, pair]
  covariance <- normal_variance(data$covariance[pair, pair], data$df[k])
  new <- move_draws(old, data$estimate[pair], covariance)
  from <- cbind(old[, 2], old[, 2] + old[, 1])
  to <- cbind(new[, 2], new[, 2] + new[, 1])
  centers <- if (identical(fit$family, "binomial")) {
    stats::plogis(to)
  } else {
    # A center is proportional to the exponential of its log center.
    names <- variable_names(nrow(fit$arms))$mu[c(1, k + 1)]
    cbind(fit$draws[[names[1]]], fit$draws[[names[2]]]) *
      exp(to - from + spread_moves(fit, k, from, to))
  }
  difference <- centers[, 2] - centers[, 1] + noise
  likelihood_from_draws(hold_tails(difference, fit), NULL)
}

# Bounds the draws of a difference between means of lognormal values, before
# their mean and variance. Such a mean is exp(mu + sigma^2 / 2), and few rows
# leave room for a large sigma: a few draws then decide, and the posterior has
# no variance to estimate. With 10 rows per arm the SD of the draws was 11 times
# the one that their 95% interval has, in the middle one of 60 fits, and up to
# 3,000 times. Draws count as far as 5 of these SDs from the median, which gave
# 0.9 to 1.1 of them. From 50 rows on it bounds 1 in 1,000 draws or fewer.
hold_tails <- function(draws, fit) {
  if (!isTRUE(fit$family %in% c("lognormal", "hurdle"))) {
    return(draws)
  }
  limits <- stats::quantile(draws, c(0.025, 0.5, 0.975), names = FALSE)
  far <- 5 * (limits[3] - limits[1]) / (2 * stats::qnorm(0.975))
  pmin(pmax(draws, limits[2] - far), limits[2] + far)
}

# The error of an estimate from few rows is a t. The normal one that stands for
# it takes its variance, as the posterior of the model does.
normal_variance <- function(variance, df) {
  variance / (1 - 2 / pmax(df, 3))
}

# Draws of two quantities with another mean and covariance, by a linear map
# that keeps their place among the draws of the other parameters. The first
# may hardly vary, as an effect under a narrow prior.
move_draws <- function(draws, estimate, covariance) {
  unit <- function(x) (x - mean(x)) / stats::sd(x)
  first <- unit(draws[, 1])
  second <- unit(draws[, 2])
  second <- unit(second - first * stats::cov(first, second))
  sweep(cbind(first, second) %*% chol(covariance), 2, estimate, "+")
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
  log_prior <- log_prior_density(prior, grid)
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
