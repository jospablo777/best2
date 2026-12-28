# Metric table.
#
# Each metric turns the draws of one contrast into draws of the metric. A new
# metric is one entry here and one test. Functions return NA when the metric
# is undefined for the posterior, with the reason in `undefined`.

metric_table <- list(
  difference = list(
    label = "Difference",
    unit = "outcome",
    one_group = TRUE,
    compute = function(x) x$difference
  ),
  lift_pct = list(
    label = "Lift (%)",
    unit = "percent",
    one_group = TRUE,
    compute = function(x) {
      base <- if (isTRUE(x$paired)) x$pair_base else x$mu_reference
      if (is.null(base)) {
        return(undefined(paste(
          "a paired fit describes the differences, and this one has no mean of",
          "the reference: it has fewer than 4 pairs, sampled the prior alone,",
          "or comes from a version before 0.4.0"
        )))
      }
      if (mean(base <= 0) > 0.01) {
        return(undefined("the reference center is not clearly above zero"))
      }
      # A center close to zero next to the spread makes the ratio swing:
      # a small change in the denominator moves the lift by many points.
      spread <- if (isTRUE(x$paired)) {
        x$pair_spread
      } else if (!is.null(x$sigma_reference)) {
        stats::median(pooled_scale(x))
      }
      small <- !is.null(spread) && stats::median(base) < 0.05 * spread
      if (small) {
        best2_inform(
          c(
            "The reference center is below 5% of the spread of the outcome,
             so the lift in percent is large and unstable.",
            "i" = "Read the difference in outcome units instead."
          ),
          class = "best2_message_small_reference"
        )
      }
      100 * x$difference / base
    }
  ),
  d_scale = list(
    label = "Effect size (by scale)",
    unit = "standardized",
    one_group = TRUE,
    compute = function(x) x$difference / pooled_scale(x)
  ),
  d_sd = list(
    label = "Effect size (by SD)",
    unit = "standardized",
    one_group = TRUE,
    compute = function(x) {
      share <- mean(x$nu <= 2)
      if (share > 0.01) {
        return(undefined(paste0(
          round(100 * share), "% of the draws have nu of 2 or less, where the ",
          "standard deviation is infinite"
        ), class = "best2_message_infinite_sd", instead = paste(
          "{.field superiority} doesn't need the SD. {.field d_scale} has a",
          "value too, but it isn't comparable to Cohen's d."
        )))
      }
      # sd = sigma * sqrt(nu / (nu - 2)); nu is shared by the arms.
      factor <- ifelse(is.infinite(x$nu), 1, sqrt(pmax(0, 1 - 2 / x$nu)))
      x$difference / pooled_scale(x) * factor
    }
  ),
  scale_ratio = list(
    label = "Ratio of scales",
    unit = "ratio",
    one_group = FALSE,
    compute = function(x) x$sigma_treatment / x$sigma_reference
  ),
  superiority = list(
    label = "Probability of superiority",
    unit = "probability",
    one_group = TRUE,
    compute = function(x) {
      if (identical(x$family, "binomial")) {
        # P(Y_t > Y_r) + P(Y_t = Y_r) / 2 for two Bernoulli outcomes.
        p <- x$mu_treatment
        q <- x$mu_reference
        return(p * (1 - q) + 0.5 * (p * q + (1 - p) * (1 - q)))
      }
      if (x$family %in% c("lognormal", "hurdle")) {
        # For lognormal values P(Y_t > Y_r) is that of their normal logs.
        positive <- stats::pnorm(
          (x$log_mu_treatment - x$log_mu_reference) /
            sqrt(x$log_sigma_treatment^2 + x$log_sigma_reference^2)
        )
        if (x$family == "lognormal") {
          return(positive)
        }
        # Hurdle: both positive, only the treatment positive, or a tie at
        # zero counted half.
        p <- x$rate_treatment
        q <- x$rate_reference
        return(p * q * positive + p * (1 - q) + 0.5 * (1 - p) * (1 - q))
      }
      if (identical(x$family, "count")) {
        return(compare_counts(x)$superiority)
      }
      if (identical(x$family, "survival")) {
        return(undefined("times are cut at the horizon, so many units tie
                          there; compare survival at the horizon instead"))
      }
      compare_groups(x)$superiority
    }
  ),
  overlap = list(
    label = "Overlap",
    unit = "probability",
    one_group = FALSE,
    compute = function(x) {
      if (identical(x$family, "binomial")) {
        p <- x$mu_treatment
        q <- x$mu_reference
        return(pmin(p, q) + pmin(1 - p, 1 - q))
      }
      if (identical(x$family, "hurdle")) {
        return(undefined("the overlap of two hurdle distributions has no
                          simple form"))
      }
      if (identical(x$family, "count")) {
        return(compare_counts(x)$overlap)
      }
      if (identical(x$family, "survival")) {
        return(undefined("times cut at the horizon have no simple overlap"))
      }
      if (identical(x$family, "lognormal")) {
        # Overlap does not change under the log transform.
        logged <- x
        logged$mu_reference <- x$log_mu_reference
        logged$mu_treatment <- x$log_mu_treatment
        logged$sigma_reference <- x$log_sigma_reference
        logged$sigma_treatment <- x$log_sigma_treatment
        logged$difference <- x$log_mu_treatment - x$log_mu_reference
        return(compare_groups(logged)$overlap)
      }
      compare_groups(x)$overlap
    }
  ),
  odds_ratio = list(
    label = "Odds ratio",
    unit = "ratio",
    one_group = FALSE,
    families = "binomial",
    compute = function(x) {
      p <- x$mu_treatment
      q <- x$mu_reference
      (p / (1 - p)) / (q / (1 - q))
    }
  ),
  survival_difference = list(
    label = "Survival at the horizon (difference)",
    unit = "probability",
    one_group = FALSE,
    families = "survival",
    compute = function(x) x$survival_treatment - x$survival_reference
  ),
  rate_ratio = list(
    label = "Rate ratio",
    unit = "ratio",
    one_group = FALSE,
    families = "count",
    compute = function(x) x$mu_treatment / x$mu_reference
  )
)

# Metrics that apply to a fit: all but those tied to another family. A fit
# that compares means with a normal model, such as conversions with
# covariates, says nothing about two random values.
metrics_for <- function(fit) {
  family <- fit$family %||% "student"
  metrics <- names(metric_table)[vapply(metric_table, function(m) {
    is.null(m$families) || family %in% m$families
  }, logical(1))]
  if (means_only(fit)) setdiff(metrics, value_metrics) else metrics
}

value_metrics <- c("superiority", "overlap")

undefined <- function(reason, class = NULL, instead = NULL) {
  structure(
    NA_real_,
    reason = reason, message_class = class, instead = instead
  )
}

# Draws of one contrast: the difference and the parameters of both arms. For a
# one-group fit the reference is the comparison value, without a scale.
contrast_draws <- function(fit, contrast = 1) {
  draws <- fit$draws
  arms <- fit$arms
  if (nrow(arms) == 1) {
    return(list(
      family = fit$family %||% "student",
      difference = draws$difference,
      mu_reference = rep(arms$reference_value, posterior::ndraws(draws)),
      mu_treatment = draws$mu,
      sigma_reference = NULL,
      sigma_treatment = draws$sigma,
      nu = draws$nu,
      paired = is_paired(fit),
      pair_base = fit$pair[["base"]],
      pair_spread = fit$pair$sd_base
    ))
  }
  names <- variable_names(nrow(arms))
  family <- fit$family %||% "student"
  log_part <- function(prefix, j) draws[[paste0(prefix, names$mu[j])]]
  log_scale <- function(j) draws[[paste0("log_", names$sigma[j])]]
  rate <- function(j) {
    draws[[if (nrow(arms) == 2) {
      sub("^mu", "rate", names$mu[j])
    } else {
      paste0("rate[", j, "]")
    }]]
  }
  skewed <- family %in% c("lognormal", "hurdle")
  list(
    family = family,
    log_mu_reference = if (skewed) log_part("log_", 1),
    log_mu_treatment = if (skewed) log_part("log_", contrast + 1),
    log_sigma_reference = if (skewed) log_scale(1),
    log_sigma_treatment = if (skewed) log_scale(contrast + 1),
    rate_reference = if (family == "hurdle") rate(1),
    rate_treatment = if (family == "hurdle") rate(contrast + 1),
    survival_reference = if (family == "survival") {
      draws[[paste0("survival", names$suffix[1])]]
    },
    survival_treatment = if (family == "survival") {
      draws[[paste0("survival", names$suffix[contrast + 1])]]
    },
    phi_reference = if (family == "count") {
      draws[[paste0("phi", names$suffix[1])]]
    },
    phi_treatment = if (family == "count") {
      draws[[paste0("phi", names$suffix[contrast + 1])]]
    },
    difference = draws[[names$difference[contrast]]],
    mu_reference = draws[[names$mu[1]]],
    mu_treatment = draws[[names$mu[contrast + 1]]],
    sigma_reference = draws[[names$sigma[1]]],
    sigma_treatment = draws[[names$sigma[contrast + 1]]],
    nu = draws$nu
  )
}

pooled_scale <- function(x) {
  if (is.null(x$sigma_reference)) {
    return(x$sigma_treatment)
  }
  sqrt((x$sigma_reference^2 + x$sigma_treatment^2) / 2)
}

# Probability that a random treatment value exceeds a random reference value
# (McGraw & Wong, 1992), and the area shared by the two fitted densities.
# Integrated over a fixed grid of quantiles of the treatment distribution for
# thinned draws. The grid error is below 2e-4 (validation in the literature
# notes). With one group, superiority is the share of values above the
# comparison value.
compare_groups <- function(x, n_grid = defaults$superiority_grid,
                           max_draws = defaults$superiority_draws) {
  n_draws <- length(x$difference)
  rows <- unique(round(seq(1, n_draws, length.out = min(max_draws, n_draws))))
  nu <- x$nu[rows]
  sigma_treatment <- x$sigma_treatment[rows]
  if (is.null(x$sigma_reference)) {
    z <- (x$mu_reference[rows] - x$mu_treatment[rows]) / sigma_treatment
    return(list(superiority = 1 - stats::pt(z, nu), overlap = NA_real_))
  }
  sigma_reference <- x$sigma_reference[rows]
  probs <- (seq_len(n_grid) - 0.5) / n_grid
  z_treatment <- matrix(
    stats::qt(rep(probs, each = length(rows)), nu),
    nrow = length(rows)
  )
  z_reference <- (x$difference[rows] + sigma_treatment * z_treatment) /
    sigma_reference
  log_density_ratio <- stats::dt(z_reference, nu, log = TRUE) -
    stats::dt(z_treatment, nu, log = TRUE) +
    log(sigma_treatment) - log(sigma_reference)
  list(
    superiority = rowMeans(stats::pt(z_reference, nu)),
    overlap = rowMeans(pmin(exp(log_density_ratio), 1))
  )
}

# P(Y_t > Y_r) + P(Y_t = Y_r) / 2 and the overlap sum_y min(p_t(y), p_r(y))
# of two negative binomial arms, summed over counts up to the 1 - 1e-9
# quantile of either arm, on up to `max_draws` draws.
compare_counts <- function(x, max_draws = defaults$superiority_draws) {
  n_draws <- length(x$difference)
  rows <- unique(round(seq(1, n_draws, length.out = min(max_draws, n_draws))))
  out <- vapply(rows, function(i) {
    m <- c(x$mu_reference[i], x$mu_treatment[i])
    phi <- c(x$phi_reference[i], x$phi_treatment[i])
    top <- max(stats::qnbinom(1 - 1e-9, size = phi, mu = m))
    support <- 0:top
    p_reference <- stats::dnbinom(support, size = phi[1], mu = m[1])
    p_treatment <- stats::dnbinom(support, size = phi[2], mu = m[2])
    below_treatment <- cumsum(p_treatment)
    c(
      superiority = sum(p_reference * (1 - below_treatment)) +
        0.5 * sum(p_reference * p_treatment),
      overlap = sum(pmin(p_reference, p_treatment))
    )
  }, numeric(2))
  list(superiority = out[1, ], overlap = out[2, ])
}

# Labels of the contrasts, as "treatment - reference".
contrast_labels <- function(fit) {
  paste(fit$contrasts$treatment, "-", fit$contrasts$reference)
}

# References ----------------------------------------------------------------
#
# McGraw, K. O., & Wong, S. P. (1992). A common language effect size
# statistic. Psychological Bulletin, 111(2), 361-365.
# https://doi.org/10.1037/0033-2909.111.2.361
