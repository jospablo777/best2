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
      if (mean(x$mu_reference <= 0) > 0.01) {
        return(undefined("the reference center is not clearly above zero"))
      }
      100 * x$difference / x$mu_reference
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
        ), class = "best2_message_infinite_sd"))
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
    compute = function(x) compare_groups(x)$superiority
  ),
  overlap = list(
    label = "Overlap",
    unit = "probability",
    one_group = FALSE,
    compute = function(x) compare_groups(x)$overlap
  )
)

undefined <- function(reason, class = NULL) {
  structure(NA_real_, reason = reason, message_class = class)
}

# Draws of one contrast: the difference and the parameters of both arms. For a
# one-group fit the reference is the comparison value, without a scale.
contrast_draws <- function(fit, contrast = 1) {
  draws <- fit$draws
  arms <- fit$arms
  if (nrow(arms) == 1) {
    return(list(
      difference = draws$difference,
      mu_reference = rep(arms$reference_value, posterior::ndraws(draws)),
      mu_treatment = draws$mu,
      sigma_reference = NULL,
      sigma_treatment = draws$sigma,
      nu = draws$nu
    ))
  }
  names <- variable_names(nrow(arms))
  list(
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

# Labels of the contrasts, as "treatment - reference".
contrast_labels <- function(fit) {
  paste(fit$contrasts$treatment, "-", fit$contrasts$reference)
}
