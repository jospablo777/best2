#' Priors from what you believe
#'
#' Two ways to turn beliefs about the difference into a prior, in the units
#' of the outcome or as a percent of the baseline mean:
#'
#' * `prior_from_beliefs()` asks for a best guess and the size of a
#'   difference from it that would surprise you. With `probability = 0.95`,
#'   the prior puts 95% of its weight within that distance of the guess.
#' * `prior_from_quantiles()` takes values and the probability that the
#'   difference lies below each, and finds the prior that matches them best
#'   by least squares, as Gronau et al. (2021) do for the A/B test. Two or
#'   more statements are needed, for example "a difference below -1 has
#'   probability 10%, below 2 has probability 90%".
#'
#' `tails = "heavy"` gives a Student-t with 3 degrees of freedom: you are
#' fairly sure of the range, but a larger difference would not be
#' impossible. Prefer it when unsure.
#'
#' A prior centred away from no difference makes plans with error rates ship
#' more often than planned; [best_assumptions()] warns about it.
#'
#' @section Formulas:
#' With guess \eqn{g}, surprise \eqn{d} and probability \eqn{q},
#' `prior_from_beliefs()` returns
#' \deqn{N\!\left(g, \frac{d}{z_{(1+q)/2}}\right) \quad \mathrm{or} \quad
#'   t_3\!\left(g, \frac{d}{t_{3,(1+q)/2}}\right),}{N(g, d / z_((1 + q)/2))
#'   or t_3(g, d / t_(3, (1 + q)/2)),}
#' with \eqn{z_p} and \eqn{t_{3,p}}{t_(3, p)} the \eqn{p} quantiles of the
#' standard normal and of the t with 3 degrees of freedom, so the prior has
#' probability \eqn{q} within \eqn{g \pm d}{g +/- d}. For values \eqn{v_j}
#' with probabilities \eqn{q_j}, `prior_from_quantiles()` finds
#' \deqn{(\hat m, \hat s) = \arg\min_{m, s} \sum_j \left(F\!\left(\frac{v_j -
#'   m}{s}\right) - q_j\right)^2,}{(m, s) = argmin over m, s of sum_j
#'   (F((v_j - m) / s) - q_j)^2,}
#' with \eqn{F} the normal or \eqn{t_3}{t_3} distribution function (Gronau
#' et al., 2021). With `unit = "percent"`, values are first multiplied by
#' `abs(baseline_mean) / 100`.
#'
#' @param guess Best guess of the difference.
#' @param surprise Distance from the guess beyond which a difference would
#'   surprise you.
#' @param probability Probability within `guess` plus or minus `surprise`.
#' @param values,probabilities Values of the difference and the probability
#'   that the difference is below each.
#' @param tails `"normal"` or `"heavy"` (Student-t with 3 degrees of
#'   freedom).
#' @param unit `"outcome"` for outcome units, or `"percent"` for percent of
#'   `baseline_mean`.
#' @param baseline_mean Mean of the outcome, needed for `unit = "percent"`.
#' @returns A prior for `best_priors(effect = )`.
#' @references
#' Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
#' Bayesian inference for the A/B test. *Journal of Statistical Software,
#' 100*(17), 1-39. \doi{10.18637/jss.v100.i17}
#'
#' Mikkola, P., Martin, O. A., Chandramouli, S., Hartmann, M., Abril Pla, O.,
#' Thomas, O., Pesonen, H., Corander, J., Vehtari, A., Kaski, S., Buerkner,
#' P.-C., & Klami, A. (2024). Prior knowledge elicitation: The past, present,
#' and future. *Bayesian Analysis, 19*(4), 1129-1161.
#' \doi{10.1214/23-BA1381}
#' @family priors
#' @export
#' @examples
#' # "Probably no change; a change of more than 1 minute would surprise us."
#' prior_from_beliefs(guess = 0, surprise = 1)
#'
#' # "Our guess is a lift of 2%; beyond 2% +/- 5% would surprise us."
#' prior_from_beliefs(2, 5, unit = "percent", baseline_mean = 40)
#'
#' prior_from_quantiles(c(-1, 2), c(0.1, 0.9))
prior_from_beliefs <- function(guess = 0,
                               surprise,
                               probability = 0.95,
                               tails = c("normal", "heavy"),
                               unit = c("outcome", "percent"),
                               baseline_mean = NULL) {
  tails <- rlang::arg_match(tails)
  check_number(guess, "guess")
  check_number(surprise, "surprise", min = 0)
  check_mass(probability, "probability")
  factor <- unit_factor(rlang::arg_match(unit), baseline_mean)
  guess <- guess * factor
  surprise <- surprise * factor
  if (tails == "heavy") {
    scale <- surprise / stats::qt((1 + probability) / 2, 3)
    return(prior_student_t(guess, scale, df = 3))
  }
  prior_normal(guess, surprise / stats::qnorm((1 + probability) / 2))
}

#' @rdname prior_from_beliefs
#' @export
prior_from_quantiles <- function(values,
                                 probabilities,
                                 tails = c("normal", "heavy"),
                                 unit = c("outcome", "percent"),
                                 baseline_mean = NULL) {
  tails <- rlang::arg_match(tails)
  ok <- is.numeric(values) && is.numeric(probabilities) &&
    length(values) == length(probabilities) && length(values) >= 2 &&
    !anyNA(values) && all(probabilities > 0 & probabilities < 1) &&
    all(diff(values[order(values)]) > 0) &&
    all(diff(probabilities[order(values)]) > 0)
  if (!ok) {
    best2_abort(
      c(
        "{.arg values} and {.arg probabilities} must be two or more
         matching statements that increase together.",
        "i" = "For example {.code values = c(-1, 2)} with
               {.code probabilities = c(0.1, 0.9)}: below -1 with
               probability 10%, below 2 with probability 90%."
      ),
      class = "best2_error_bad_argument"
    )
  }
  values <- values * unit_factor(rlang::arg_match(unit), baseline_mean)
  df <- if (tails == "heavy") 3 else Inf
  cdf <- function(x, m, s) {
    if (is.infinite(df)) stats::pnorm(x, m, s) else stats::pt((x - m) / s, df)
  }
  loss <- function(theta) {
    sum((cdf(values, theta[1], exp(theta[2])) - probabilities)^2)
  }
  start <- c(stats::median(values), log(diff(range(values)) / 2))
  best <- stats::optim(start, loss,
    method = "Nelder-Mead",
    control = list(reltol = 1e-12, maxit = 2000)
  )$par
  if (is.infinite(df)) {
    prior_normal(best[1], exp(best[2]))
  } else {
    prior_student_t(best[1], exp(best[2]), df = df)
  }
}

unit_factor <- function(unit, baseline_mean, call = rlang::caller_env()) {
  if (unit == "outcome") {
    return(1)
  }
  if (is.null(baseline_mean)) {
    best2_abort(
      "{.code unit = \"percent\"} needs {.arg baseline_mean}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  check_number(baseline_mean, "baseline_mean")
  abs(baseline_mean) / 100
}

#' Robust mixture priors
#'
#' Mixes an informative prior, such as one from past experiments, with the
#' weakly informative default. When the new data agree with the informative
#' part, it does most of the work; when they contradict it, the default part
#' takes over and the data decide. This is the robust meta-analytic-predictive
#' prior used to borrow from historical studies (Schmidli et al., 2014).
#' [as_prior()] builds one from a [best_shrink()] result.
#'
#' @param informative A prior from [prior_normal()], [prior_student_t()] or
#'   [prior_from_beliefs()].
#' @param weight Weight of the informative part, from 0 to 1.
#' @param robust The other part. `NULL` uses the default prior of the model:
#'   for measured outcomes, a normal centred at no difference with 2.5 times
#'   the SD of the outcome.
#' @returns A prior for `best_priors(effect = )`.
#' @references
#' Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A., Spiegelhalter,
#' D., & Neuenschwander, B. (2014). Robust meta-analytic-predictive priors in
#' clinical trials with historical control information. *Biometrics, 70*(4),
#' 1023-1032. \doi{10.1111/biom.12242}
#' @family priors
#' @export
#' @examples
#' prior_mixture(prior_student_t(0.1, 0.2, df = 4), weight = 0.8)
prior_mixture <- function(informative, weight = 0.8, robust = NULL) {
  check_component(informative, "informative")
  if (!is.null(robust)) check_component(robust, "robust")
  check_number(weight, "weight", min = 0)
  if (weight > 1) {
    best2_abort("{.arg weight} must be at most 1.",
      class = "best2_error_bad_argument"
    )
  }
  new_prior(
    "mixture",
    components = list(informative, robust %||% new_prior("normal", mean = 0)),
    weight = weight
  )
}

check_component <- function(prior, arg, call = rlang::caller_env()) {
  ok <- inherits(prior, "best2_prior") &&
    prior$dist %in% c("normal", "student_t")
  if (!ok) {
    best2_abort(
      "{.arg {arg}} must be a normal or Student-t prior.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

# Distribution functions of effect priors -----------------------------------
#
# SD of the default prior on a difference, from the SD of the outcome (1 when
# it is unknown, giving SD units). The SD over two arms grows with the
# difference between them, which lets a large one through. One group has no
# such term, so its distance to the reference is added in the same way:
# otherwise a group at 100 compared with 0 is pulled toward 0.
default_spread <- function(sd, distance = 0) {
  defaults$effect_scale * sqrt((sd %||% 1)^2 + distance^2)
}

# The prior on the difference that a fit used, in outcome units; NULL for the
# flat classic priors.
fit_effect_prior <- function(fit) {
  if (identical(fit$priors$preset, "classic")) {
    return(NULL)
  }
  if ((fit$family %||% "student") %in% c("binomial", "count")) {
    return(resolve_prior(fit$priors$effect %||% prior_normal(0, 1), 1, 1))
  }
  distance <- if (nrow(fit$arms) == 1) {
    fit$scaling$center - fit$arms$reference_value
  } else {
    0
  }
  spread <- default_spread(fit$scaling$scale, distance)
  resolve_prior(
    fit$priors$effect %||% prior_normal(0, spread), fit$scaling$scale, spread
  )
}

# A prior in outcome units; components of a mixture without an SD take the
# `default` one.

resolve_prior <- function(prior, sd, default = default_spread(sd)) {
  fill <- function(p) {
    p$sd <- p$sd %||% default
    p$mean <- p$mean %||% 0
    p
  }
  if (prior$dist == "mixture") {
    prior$components <- lapply(prior$components, fill)
    return(prior)
  }
  fill(prior)
}

prior_parts <- function(prior) {
  if (prior$dist == "mixture") {
    list(parts = prior$components, weights = c(
      prior$weight,
      1 - prior$weight
    ))
  } else {
    list(parts = list(prior), weights = 1)
  }
}

prior_density <- function(prior, x) {
  exp(log_prior_density(prior, x))
}

# The density itself is 0 beyond 38 SDs of a normal prior, and weights that
# divide by it are undefined there.
log_prior_density <- function(prior, x) {
  p <- prior_parts(prior)
  logs <- lapply(seq_along(p$parts), function(i) {
    part <- p$parts[[i]]
    density <- if (part$dist == "student_t") {
      stats::dt((x - part$mean) / part$sd, part$df, log = TRUE) - log(part$sd)
    } else {
      stats::dnorm(x, part$mean, part$sd, log = TRUE)
    }
    log(p$weights[i]) + density
  })
  if (length(logs) == 1) {
    return(logs[[1]])
  }
  top <- pmax(logs[[1]], logs[[2]])
  gap <- abs(logs[[1]] - logs[[2]])
  ifelse(is.finite(top), top + log1p(exp(-gap)), top)
}

prior_cdf <- function(prior, x) {
  p <- prior_parts(prior)
  out <- 0
  for (i in seq_along(p$parts)) {
    c <- p$parts[[i]]
    f <- if (c$dist == "student_t") {
      stats::pt((x - c$mean) / c$sd, c$df)
    } else {
      stats::pnorm(x, c$mean, c$sd)
    }
    out <- out + p$weights[i] * f
  }
  out
}

prior_quantile <- function(prior, p) {
  if (prior$dist == "student_t") {
    return(prior$mean + prior$sd * stats::qt(p, prior$df))
  }
  if (prior$dist == "normal") {
    return(stats::qnorm(p, prior$mean, prior$sd))
  }
  spread <- max(vapply(prior$components, function(c) {
    abs(c$mean) + 100 * c$sd
  }, numeric(1)))
  vapply(p, function(pi) {
    stats::uniroot(function(x) prior_cdf(prior, x) - pi,
      c(-spread, spread),
      tol = 1e-10
    )$root
  }, numeric(1))
}

# Rows per arm of data that carry as much information as the prior: the
# curvature of the log prior at its mode, against the information of a
# difference of means with n rows per arm, n / (2 sd^2) (Morita et al.,
# 2008, define the effective sample size by matching curvature).
prior_rows <- function(prior, sd) {
  if (is.null(prior)) {
    return(0)
  }
  prior <- resolve_prior(prior, sd)
  log_density <- function(x) log_prior_density(prior, x)
  centre <- if (prior$dist == "mixture") {
    stats::optimize(
      function(x) -log_density(x),
      prior_quantile(prior, c(0.01, 0.99))
    )$minimum
  } else {
    prior$mean
  }
  h <- 1e-3 * (sd %||% 1)
  second <- log_density(centre + h) - 2 * log_density(centre) +
    log_density(centre - h)
  curvature <- -second / h^2
  2 * (sd %||% 1)^2 * curvature
}
