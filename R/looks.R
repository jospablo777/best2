#' Boundaries for interim looks
#'
#' Looking at a running experiment and stopping when the result looks good
#' raises the rate of false positives: a two-sided 95% rule checked at 5
#' equally spaced looks gives 14.2%, by the same integration that sets the
#' boundaries here. A group sequential plan spends the error rate across the
#' looks, so the rule at each look is stricter and the rate over the whole
#' experiment stays at `alpha` (Pocock, 1977).
#'
#' The spending function (Lan & DeMets, 1983) fixes how much of `alpha` is
#' spent by each fraction of the planned sample. Because it depends on the
#' fraction alone, looks may be added, skipped or moved, as long as the
#' maximum sample size stays fixed:
#'
#' * `"obrien-fleming"` spends almost nothing early, so an experiment rarely
#'   stops at the first looks and the last look is close to a fixed design.
#' * `"pocock"` spends evenly, so early stops are more likely and the final
#'   rule is stricter.
#' * `"linear"` spends in proportion to the sample.
#' * `"constant"` is Pocock's original design: the same rule at every look.
#'   The looks must be equally spaced and happen as planned.
#' * `"bayes_factor"` ships when the Bayes factor of an effect beyond the
#'   ROPE limit on the better side, against an effect exactly at that limit,
#'   passes `1 / alpha` (`2 / alpha` for two-sided plans, `alpha / 2` on
#'   each side), and stops for harm on the same rule on the worse side.
#'   With the effect on the limit, the Bayes factor is a nonnegative
#'   martingale, so by Ville's inequality a false ship has probability below
#'   the level however often and whenever the data are checked: looks need
#'   no schedule, and more can be added (Schultzberg & `r "Fr\u00e5nberg"`,
#'   2026, sec. 3.2.1). In their simulations against no effect, with a
#'   check after every pair of rows, Bayes factor stopping gave 3.9% false
#'   positives at `alpha` = 0.05 (table 2). `prior` is the half-normal
#'   distribution of the excess beyond the limit under the alternative,
#'   fixed before the data; by default its SD is twice the upper ROPE
#'   limit. Practical equivalence is judged at the last look only.
#'
#' The rule at each look is returned as a z boundary and as the posterior
#' probability a decision must exceed, `threshold` = Phi(z). With a flat prior
#' the posterior probability that the effect is above a value is Phi of the z
#' statistic, so the two rules coincide.
#'
#' @section Formulas:
#' With \eqn{t \in (0, 1]}{t in (0, 1]} the fraction of the planned sample
#' and \eqn{\alpha}{alpha} the rate per side, the cumulative error spent is
#' \deqn{\alpha^*(t) = 2 - 2\Phi\!\left(z_{1-\alpha/2}/\sqrt{t}\right),
#'   \quad \alpha^*(t) = \alpha \log\{1 + (e - 1)t\}, \quad \alpha^*(t) =
#'   \alpha t}{alpha*(t) = 2 - 2 Phi(z_(1 - alpha/2) / sqrt(t)),
#'   alpha*(t) = alpha log(1 + (e - 1) t),  alpha*(t) = alpha t}
#' for `"obrien-fleming"`, `"pocock"` and `"linear"` (Lan & DeMets, 1983,
#' sec. 3, p. 661). Under no effect the z statistics at the looks behave as
#' \eqn{Z_k = B(t_k)/\sqrt{t_k}}{Z_k = B(t_k) / sqrt(t_k)}, with \eqn{B} a
#' standard Brownian motion. The boundary \eqn{z_k} solves
#' \deqn{P(Z_1 < z_1, \ldots, Z_{k-1} < z_{k-1}, Z_k \ge z_k) =
#'   \alpha^*(t_k) - \alpha^*(t_{k-1}),}{P(Z_1 < z_1, ..., Z_(k-1) <
#'   z_(k-1), Z_k >= z_k) = alpha*(t_k) - alpha*(t_(k-1)),}
#' computed by numerical integration over the earlier looks (Lan & DeMets,
#' 1983, sec. 2). `"constant"` uses one \eqn{z} at every look, chosen so the
#' total is \eqn{\alpha}{alpha} (Pocock, 1977). The posterior rule is
#' `threshold` \eqn{= \Phi(z_k)}{= Phi(z_k)}: with a flat prior and a normal
#' likelihood, \eqn{P(\Delta > 0 \mid y) = \Phi(\hat\Delta / SE)}{P(Delta >
#' 0 | y) = Phi(estimate / SE)}.
#'
#' @param n_looks Number of looks, the last one at the full sample.
#' @param timing Fractions of the full sample at each look, increasing and
#'   ending at 1. `NULL` spaces `n_looks` looks equally.
#' @param type Spending function: `"obrien-fleming"`, `"pocock"`, `"linear"`
#'   or `"constant"`.
#' @param alpha Rate of false positives over the whole experiment.
#' @param sided `"two"` stops for a difference in either direction, with
#'   `alpha / 2` on each side; `"one"` stops only in the direction of
#'   `better`, with all of `alpha` on that side.
#' @param prior For `type = "bayes_factor"`, the distribution of effects
#'   under the alternative, a normal prior from [prior_normal()] centred at
#'   0, in outcome units. `NULL` lets [best_plan()] set it from the ROPE.
#' @returns A tibble of class `best2_looks` with one row per look: `look`,
#'   `fraction`, `z`, `threshold`, `alpha_spent` (cumulative, per side) and
#'   `alpha_look` (spent at that look, per side). For `"bayes_factor"`,
#'   `z` and the spent columns are `NA` and `bayes_factor` holds the
#'   Bayes factor a stop needs.
#' @references
#' Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries for
#' clinical trials. *Biometrika, 70*(3), 659-663.
#' \doi{10.1093/biomet/70.3.659}
#'
#' Pocock, S. J. (1977). Group sequential methods in the design and analysis
#' of clinical trials. *Biometrika, 64*(2), 191-199.
#' \doi{10.1093/biomet/64.2.191}
#'
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#' @family planning
#' @export
#' @examples
#' best_looks(5)
#' best_looks(timing = c(0.25, 0.5, 1), type = "pocock", sided = "one")
#'
#' # Check as often as you like: a Bayes factor rule
#' best_looks(10, type = "bayes_factor", prior = prior_normal(0, 0.5))
best_looks <- function(n_looks = 5,
                       timing = NULL,
                       type = c(
                         "obrien-fleming", "pocock", "linear",
                         "constant", "bayes_factor"
                       ),
                       alpha = 0.05,
                       sided = c("two", "one"),
                       prior = NULL) {
  type <- rlang::arg_match(type)
  sided <- rlang::arg_match(sided)
  check_mass(1 - alpha, "1 - alpha")
  timing <- check_timing(n_looks, timing)
  if (type == "bayes_factor") {
    return(bayes_factor_looks(timing, alpha, sided, prior))
  }
  if (type == "constant" && !is.null(attr(timing, "given"))) {
    spacing <- diff(c(0, timing))
    if (max(spacing) - min(spacing) > 1e-8) {
      best2_abort(
        c(
          "Pocock's constant boundary needs equally spaced looks.",
          "i" = "Use a spending function, such as {.code type = \"pocock\"},
                 for looks at other times?"
        ),
        class = "best2_error_bad_argument"
      )
    }
  }
  side_alpha <- if (sided == "two") alpha / 2 else alpha
  z <- if (type == "constant") {
    rep(constant_boundary(length(timing), side_alpha, sided), length(timing))
  } else {
    spent <- spending(type, timing, side_alpha)
    spending_boundaries(timing, diff(c(0, spent)), sided)
  }
  crossing <- crossing_probabilities(z, timing, sided, drift = 0)
  out <- tibble::tibble(
    look = seq_along(timing),
    fraction = as.numeric(timing),
    z = z,
    threshold = stats::pnorm(z),
    alpha_spent = cumsum(crossing),
    alpha_look = crossing
  )
  result_table(
    structure(out,
      type = type, alpha = alpha, sided = sided
    ),
    "best2_looks"
  )
}

#' @export
print.best2_looks <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  type <- attr(x, "type")
  sided <- attr(x, "sided")
  name <- looks_name(type)
  cat(ui_strong(paste0(
    nrow(x), " looks, ", name, ", ", sided, "-sided, alpha ",
    format(attr(x, "alpha"))
  )), "\n\n", sep = "")
  if (identical(type, "bayes_factor")) {
    prior <- attr(x, "prior")
    cat(
      "  Ship when the Bayes factor of an effect beyond the ROPE limit ",
      "against one at the limit passes ", format(x$bayes_factor[1]),
      ", at any of the ", nrow(x), " looks or more.\n",
      "  Excess beyond the limit under the alternative: half of ",
      if (is.null(prior)) {
        "set by best_plan() from the ROPE"
      } else {
        format(prior)
      }, ".\n",
      sep = ""
    )
    cat(ui_muted(paste(
      "\nFalse positives stay below alpha however often the data are",
      "checked (Ville's inequality).\n"
    )))
    return(invisible(x))
  }
  shown <- data.frame(
    look = x$look,
    fraction = format(round(x$fraction, 3)),
    rule = paste0("P > ", format_threshold(x$threshold)),
    z = fixed_text(x$z, 2),
    `alpha spent` = signif(x$alpha_spent, 2),
    check.names = FALSE
  )
  print(shown, row.names = FALSE)
  cat(ui_muted(paste(
    "\nStop at a look when the posterior probability of the decision passes",
    "the rule.\n"
  )))
  invisible(x)
}

looks_name <- function(type) {
  switch(type,
    `obrien-fleming` = "O'Brien-Fleming spending",
    pocock = "Pocock spending",
    linear = "linear spending",
    constant = "Pocock's constant boundary",
    bayes_factor = "Bayes factor"
  )
}

bayes_factor_looks <- function(timing, alpha, sided, prior,
                               call = rlang::caller_env()) {
  if (!is.null(prior)) {
    check_bf_prior(prior, call = call)
  }
  side_alpha <- if (sided == "two") alpha / 2 else alpha
  out <- tibble::tibble(
    look = seq_along(timing),
    fraction = as.numeric(timing),
    z = NA_real_,
    threshold = defaults$decision_threshold,
    alpha_spent = NA_real_,
    alpha_look = NA_real_,
    bayes_factor = 1 / side_alpha
  )
  result_table(
    structure(out,
      type = "bayes_factor", alpha = alpha, sided = sided, prior = prior
    ),
    "best2_looks"
  )
}

check_bf_prior <- function(prior, call = rlang::caller_env()) {
  ok <- inherits(prior, "best2_prior") && identical(prior$dist, "normal") &&
    isTRUE(prior$mean == 0) && isTRUE(prior$sd > 0)
  if (!ok) {
    best2_abort(
      c(
        "{.arg prior} must be a normal prior centred at 0.",
        "i" = "For example {.code prior_normal(0, 0.5)}, with an SD near the
               effects you hope to find?"
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

format_threshold <- function(p) {
  out <- fixed_text(p, 4)
  out[p > 0.99995] <- decimal_text("0.9999+")
  out
}

# Validation -------------------------------------------------------------------

check_timing <- function(n_looks, timing, call = rlang::caller_env()) {
  if (is.null(timing)) {
    check_count(n_looks, "n_looks")
    if (n_looks > 50) {
      best2_abort(
        "{.arg n_looks} must be at most 50.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
    return(seq_len(n_looks) / n_looks)
  }
  ok <- is.numeric(timing) && length(timing) >= 1 && !anyNA(timing) &&
    all(timing > 0) && all(diff(timing) > 0) &&
    abs(timing[length(timing)] - 1) < 1e-8
  if (!ok) {
    best2_abort(
      c(
        "{.arg timing} must be increasing fractions of the full sample, ending
         at 1.",
        "i" = "For looks at 1,000, 2,000 and 4,000 users of 4,000, use
               {.code timing = c(0.25, 0.5, 1)}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  structure(timing, given = TRUE)
}

# Spending functions (Lan & DeMets, 1983, pp. 660-662) -------------------------

spending <- function(type, t, alpha) {
  switch(type,
    `obrien-fleming` = {
      2 - 2 * stats::pnorm(stats::qnorm(1 - alpha / 2) / sqrt(t))
    },
    pocock = alpha * log(1 + (exp(1) - 1) * t),
    linear = alpha * t
  )
}

# Numerical integration -------------------------------------------------------
#
# Z_k, the z statistic at information fraction t_k, has Z_k sqrt(t_k) =
# Z_{k-1} sqrt(t_{k-1}) + N(0, t_k - t_{k-1}). The sub-density of Z_k over the
# paths that have not crossed is carried on a grid with Simpson weights
# (Jennison & Turnbull, 2000, ch. 19), and the boundary at each look solves
# for the probability to spend there.

grid_points <- 401
grid_limit <- 9

simpson <- function(lower, upper, m = grid_points) {
  z <- seq(lower, upper, length.out = m)
  h <- (upper - lower) / (m - 1)
  w <- rep(c(2, 4), length.out = m)
  w[c(1, m)] <- 1
  list(z = z, w = w * h / 3)
}

# Continuation region below the boundary c (and above -c for two sides).
continuation <- function(c, sided) {
  upper <- min(c, grid_limit)
  lower <- if (sided == "two") -upper else -grid_limit
  simpson(lower, upper)
}

# Probability of crossing at a look with boundary c, given the sub-density
# `f` on the grid `g` of the previous look, for drift theta (the expected z
# statistic at the full sample).
cross_at <- function(c, f, g, t_prev, t, sided, drift) {
  step <- sqrt(t - t_prev)
  mean <- (g$z * sqrt(t_prev) + drift * (t - t_prev)) / step
  upper <- stats::pnorm(c * sqrt(t) / step - mean, lower.tail = FALSE)
  out <- sum(g$w * f * upper)
  if (sided == "two") {
    out <- out + sum(g$w * f * stats::pnorm(-c * sqrt(t) / step - mean))
  }
  out
}

# Sub-density on the new continuation region.
advance <- function(f, g, g_new, t_prev, t, drift) {
  step <- sqrt(t - t_prev)
  scale <- sqrt(t) / step
  x <- outer(g_new$z * sqrt(t), g$z * sqrt(t_prev) + drift * (t - t_prev), "-")
  density <- stats::dnorm(x / step) * scale
  as.vector(density %*% (g$w * f))
}

first_crossing <- function(c, drift, t, sided) {
  mean <- drift * sqrt(t)
  out <- stats::pnorm(c - mean, lower.tail = FALSE)
  if (sided == "two") {
    out <- out + stats::pnorm(-c - mean)
  }
  out
}

first_density <- function(g, drift, t) {
  stats::dnorm(g$z - drift * sqrt(t))
}

# Boundaries that spend `increments` at the looks, under no effect.
spending_boundaries <- function(t, increments, sided) {
  k <- length(t)
  z <- numeric(k)
  per_look <- if (sided == "two") 2 * increments else increments
  f <- NULL
  g <- NULL
  for (i in seq_len(k)) {
    target <- per_look[i]
    crossing <- if (i == 1) {
      function(c) first_crossing(c, 0, t[1], sided)
    } else {
      function(c) cross_at(c, f, g, t[i - 1], t[i], sided, 0)
    }
    z[i] <- if (target <= 1e-14) {
      Inf
    } else {
      stats::uniroot(function(c) crossing(c) - target,
        c(0, 40),
        tol = 1e-10
      )$root
    }
    g_new <- continuation(z[i], sided)
    f <- if (i == 1) {
      first_density(g_new, 0, t[1])
    } else {
      advance(f, g, g_new, t[i - 1], t[i], 0)
    }
    g <- g_new
  }
  z
}

# Probability of first crossing at each look, for boundaries z and drift.
crossing_probabilities <- function(z, t, sided, drift = 0) {
  k <- length(t)
  out <- numeric(k)
  f <- NULL
  g <- NULL
  for (i in seq_len(k)) {
    out[i] <- if (i == 1) {
      first_crossing(z[1], drift, t[1], sided)
    } else {
      cross_at(z[i], f, g, t[i - 1], t[i], sided, drift)
    }
    g_new <- continuation(z[i], sided)
    f <- if (i == 1) {
      first_density(g_new, drift, t[1])
    } else {
      advance(f, g, g_new, t[i - 1], t[i], drift)
    }
    g <- g_new
  }
  if (sided == "two") out / 2 else out
}

# Pocock's constant: the same z at every look, with total crossing equal to
# alpha (per side).
constant_boundary <- function(k, alpha, sided) {
  t <- seq_len(k) / k
  total <- function(c) {
    sum(crossing_probabilities(rep(c, k), t, sided, drift = 0))
  }
  stats::uniroot(function(c) total(c) - alpha, c(1, 6), tol = 1e-10)$root
}

# References ----------------------------------------------------------------
#
# Jennison, C., & Turnbull, B. W. (2000). Group sequential methods with
# applications to clinical trials. Chapman & Hall/CRC.
# https://doi.org/10.1201/9780367805326
