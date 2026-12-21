# Is the comparison of means safe for data of this shape?
#
# Two ways to get means wrong, found with data of known shape
# (validation/stress.R and validation/mean-shape.R):
#
# 1. A lognormal model puts each mean at exp(mu + sigma^2 / 2). When the logs
#    are not normal, that number is not the mean of the data: for amounts with
#    many tiny values (a gamma distribution with shape 1/2) it came out three
#    to four times too high, with intervals ten times too wide.
#    lognormal_mean_test() compares the two.
#
# 2. The normal model of family = "mean" relies on the central limit theorem.
#    With arms of equal size the skewness of the two means cancels in their
#    difference, and 50 rows per arm are enough for very skewed values. With
#    unequal arms it does not cancel: in a rollout to 10% of the users the
#    small arm looks worse too often. mean_skewness() measures it.

# A specification test in the sense of Hausman (1978): under the lognormal
# model both exp(mu + sigma^2 / 2) and the sample mean estimate the mean, and
# without it only the second does. Their log ratio has a distribution that
# depends on the model only through sigma and the number of rows, so its null
# distribution is simulated with the fitted sigma. `fitted` holds the fitted
# log values, which differ between rows only with covariates. Arms with more
# than `cap` rows are tested on a random part of them.
#
# With few rows and a long tail that ratio varies so much that it hides other
# shapes: it found 4% of samples of 100 rows from a Weibull with shape 0.3,
# whose lognormal mean is wrong by orders of magnitude. The test of Shapiro and
# Wilk (1965) on the logs finds 86% of them. The p-value is the smaller of the
# two, doubled for taking two chances (Bonferroni): 81% found, and under 1% of
# alarms for lognormal data at the 1% level.
lognormal_gap <- function(y, fitted = rep(0, length(y)), cap = 10000,
                          reps = 399) {
  if (length(y) > cap) {
    rows <- sample.int(length(y), cap)
    y <- y[rows]
    fitted <- fitted[rows]
  }
  n <- length(y)
  log_mean <- function(x) {
    top <- max(x)
    top + log(mean(exp(x - top)))
  }
  base <- log_mean(fitted)
  gap <- function(residual) {
    center <- mean(residual)
    log_mean(fitted + residual) - base - center -
      mean((residual - center)^2) / 2
  }
  residual <- log(y) - fitted
  sigma <- sqrt(mean((residual - mean(residual))^2))
  observed <- gap(residual)
  null <- vapply(seq_len(reps), function(i) {
    gap(stats::rnorm(n, 0, sigma))
  }, numeric(1))
  tail <- min(sum(null <= observed), sum(null >= observed))
  of_mean <- min(1, 2 * (1 + tail) / (reps + 1))
  list(
    ratio = exp(-observed), p = min(1, 2 * min(of_mean, normal_p(residual)))
  )
}

# The test of Shapiro and Wilk takes 3 to 5,000 values that are not all equal.
normal_p <- function(x) {
  if (length(x) < 3 || diff(range(x)) == 0) {
    return(1)
  }
  if (length(x) > 5000) x <- x[sample.int(length(x), 5000)]
  stats::shapiro.test(x)$p.value
}

# One row per arm: the mean of the data, the mean the lognormal model gives,
# their ratio and the p-value of the test.
lognormal_mean_test <- function(log_fit, data, outcome, group) {
  arm <- as.character(data[[group]])
  y <- data[[outcome]]
  info <- log_fit$covariates
  adjusted <- length(info$names %||% character()) > 0
  fitted <- rep(0, length(y))
  if (adjusted) {
    logged <- data
    logged[[outcome]] <- log(y)
    fitted <- log(y) - adjusted_values(log_fit, logged)$value
  }
  rows <- lapply(log_fit$arms$name, function(a) {
    own <- arm == a
    test <- with_package_seed(7, lognormal_gap(y[own], fitted[own]))
    tibble::tibble(
      arm = a, n = sum(own), mean = mean(y[own]),
      model = mean(y[own]) * test$ratio, ratio = test$ratio, p = test$p
    )
  })
  dplyr::bind_rows(rows)
}

# Arms whose lognormal mean is off by more than 2% and by more than chance.
wrong_lognormal_means <- function(test) {
  test[test$p < 0.01 & abs(test$ratio - 1) > 0.02, ]
}

warn_lognormal_mean <- function(test, values = "its data") {
  wrong <- wrong_lognormal_means(test)
  if (nrow(wrong) == 0) {
    return(invisible())
  }
  worst <- wrong[which.max(abs(log(wrong$ratio))), ]
  best2_warn(
    c(
      "The lognormal model doesn't fit {.val {worst$arm}}: it puts the mean of
       {values} at {signif(worst$model, 3)}, and that mean is
       {signif(worst$mean, 3)}.",
      "x" = "The difference in means of this fit can be wrong.",
      "i" = "Refit with {.code family = \"mean\"}, which compares the means
             whatever the shape of the data."
    ),
    class = "best2_warning_lognormal_mean"
  )
}

# Skewness of the standardized difference in means of each contrast, taking
# the arms to share the shape of the pooled residuals: 0 with arms of equal
# size. The share of false alarms on the side of the small arm grows with it;
# above 0.2 it passed 7.5% instead of 5% in validation/mean-shape.R.
mean_skewness_limit <- 0.2

mean_skewness <- function(values, arm, names) {
  index <- match(arm, names)
  pieces <- split(values, factor(index, levels = seq_along(names)))
  z <- unlist(lapply(pieces, function(v) (v - mean(v)) / stats::sd(v)))
  shape <- mean(z^3)
  n <- lengths(pieces)
  if (length(n) == 1) {
    return(stats::setNames(shape / sqrt(n), names))
  }
  out <- shape * (1 / n[-1]^2 - 1 / n[1]^2) / (1 / n[-1] + 1 / n[1])^1.5
  stats::setNames(out, names[-1])
}

warn_mean_skewness <- function(skewness, one_group = FALSE) {
  worst <- skewness[which.max(abs(skewness))]
  known <- length(worst) > 0 && !is.na(worst)
  if (!known || abs(worst) <= mean_skewness_limit) {
    return(invisible())
  }
  best2_warn(
    if (one_group) {
      c(
        "The values are too skewed for the interval of their mean with this
         many rows.",
        "i" = "The interval misses the mean too often. Collect more rows, or
               use {.code family = \"student\"} to study the center."
      )
    } else {
      c(
        "The arms have different sizes and the values are very skewed, so
         the mean of the small arm looks too low more often than it should
         when the values have a long right tail.",
        "i" = "Don't trust a close call on {.val {names(worst)}}: collect more
               rows in the small arm. With arms of equal size this problem
               goes away."
      )
    },
    class = "best2_warning_mean_skewness"
  )
}

# Share of the sum of squares of each arm that its largest value holds. When one
# value holds most of it, that value sets both the difference and its standard
# error, the t statistic stays near 1, and almost no difference is seen
# (validation/zeros.R). A treatment that multiplies the values also spreads
# them, so the skewness of the two means no longer cancels and the interval
# falls short of a large effect too often (validation/mean-tail.R).
# mean_skewness() does not see that case: with such tails the skewness of a
# sample is too noisy, and a version with the spread of each arm rang in 30% of
# the tests without an effect and found 45% of those with one.
tail_share <- function(values, arm, names) {
  pieces <- split(values, factor(match(arm, names), levels = seq_along(names)))
  out <- vapply(pieces, function(v) {
    away <- (v - mean(v))^2
    if (sum(away) > 0) max(away) / sum(away) else 0
  }, numeric(1))
  stats::setNames(out, names)
}

inform_long_tail <- function(share) {
  worst <- share[which.max(share)]
  if (length(worst) == 0 || worst < defaults$long_tail) {
    return(invisible())
  }
  best2_inform(
    c(
      "One value holds {format_percent(worst)} of the spread of
       {.val {names(worst)}}, so it decides much of this comparison of means.",
      "i" = "With a tail this long a real change is easily missed, and a large
             one looks smaller than it is. Cap the values at a limit fixed
             before the test, and try the capped metric with {.fn best_aa}.",
      "i" = "{.code family = \"lognormal\"} or {.code family = \"hurdle\"} see
             more, if the positive values are lognormal. They warn when they
             are not."
    ),
    class = "best2_message_long_tail"
  )
}

# References -------------------------------------------------------------------
#
# Hausman, J. A. (1978). Specification tests in econometrics. Econometrica,
# 46(6), 1251-1271. https://doi.org/10.2307/1913827
#
# Shapiro, S. S., & Wilk, M. B. (1965). An analysis of variance test for
# normality (complete samples). Biometrika, 52(3-4), 591-611.
# https://doi.org/10.1093/biomet/52.3-4.591
