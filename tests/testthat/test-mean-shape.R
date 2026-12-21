skewed_visits <- function(n = c(1000, 1000), seed = 3) {
  withr::with_seed(seed, data.frame(
    arm = factor(rep(c("old", "new"), n), levels = c("old", "new")),
    spend = stats::rgamma(sum(n), 0.5) * rep(c(20, 24), n)
  ))
}

test_that("the mean family estimates the difference in sample means", {
  skip_on_cran()
  data <- skewed_visits()
  fit <- best_fit(data, spend, arm, family = "mean", seed = 1)
  welch <- stats::t.test(
    data$spend[data$arm == "new"], data$spend[data$arm == "old"]
  )
  se <- unname(welch$stderr)
  expect_equal(
    stats::median(fit$draws$difference),
    unname(welch$estimate[1] - welch$estimate[2]),
    tolerance = 0.15 * se
  )
  expect_equal(stats::sd(fit$draws$difference), se, tolerance = 0.05)
  expect_true(means_only(fit))
  expect_true(all(is.infinite(fit$draws$nu)))
  # A chart of single values has nothing to show here.
  expect_error(
    autoplot(fit, type = "predictive", data = data),
    class = "best2_error_unsupported"
  )
  # The classical comparison is about means, not trimmed means.
  classical <- best_frequentist(fit, data)
  expect_false(any(grepl("Yuen", classical$method)))
  checks <- best_check(fit, data)
  expect_equal(
    checks$status[checks$check == "frequentist_agreement"], "ok"
  )
})

test_that("the mean family takes zeros, 0/1 values, covariates, one group", {
  skip_on_cran()
  data <- skewed_visits(c(400, 400))
  data$spend[seq(1, 800, 2)] <- 0
  data$before <- withr::with_seed(5, stats::rnorm(800))
  data$bought <- data$spend > 0
  zeros <- suppressMessages(
    best_fit(data, spend, arm, family = "mean", seed = 1)
  )
  expect_true(zeros$diagnostics$converged)
  bought <- best_fit(data, bought, arm,
    family = "mean", covariates = before, seed = 1
  )
  expect_lt(abs(stats::median(bought$draws$difference)), 0.1)
  one <- best_fit(data, spend, family = "mean", reference = 5, seed = 1)
  expect_equal(
    stats::median(one$draws$mu), mean(data$spend),
    tolerance = 0.02
  )
})

test_that("a lognormal fit of data with another shape warns about its means", {
  skip_on_cran()
  data <- skewed_visits()
  expect_warning(
    fit <- best_fit(data, spend, arm, family = "lognormal", seed = 1),
    class = "best2_warning_lognormal_mean"
  )
  expect_true(all(fit$mean_test$ratio > 2))
  checks <- best_check(fit)
  expect_equal(
    checks$status[checks$check == "lognormal_mean"],
    c("warning", "warning")
  )
  assumptions <- best_assumptions(fit)
  row <- grepl("gives the right means", assumptions$assumption)
  expect_equal(assumptions$status[row], "warning")
  expect_output(print(assumptions), "family = \"mean\"")
  # The hurdle family carries the test of its positive part.
  data$spend[seq(1, 2000, 3)] <- 0
  expect_warning(
    best_fit(data, spend, arm, family = "hurdle", seed = 1),
    class = "best2_warning_lognormal_mean"
  )
})

test_that("lognormal data keep quiet, also with covariates", {
  skip_on_cran()
  data <- withr::with_seed(8, {
    x <- stats::rnorm(1200)
    data.frame(
      arm = rep(c("a", "b"), each = 600), x = x,
      y = exp(1 + 0.8 * x + stats::rnorm(1200, 0, 0.7))
    )
  })
  expect_no_warning(
    fit <- best_fit(data, y, arm,
      reference = "a", family = "lognormal", covariates = x, seed = 1
    )
  )
  expect_true(all(abs(fit$mean_test$ratio - 1) < 0.1))
  prior <- best_fit(data, y, arm,
    reference = "a", family = "lognormal", prior_only = TRUE, seed = 1
  )
  expect_null(prior$mean_test)
})

test_that("the lognormal test holds its level and finds other shapes", {
  alarms <- withr::with_seed(2, vapply(1:200, function(i) {
    lognormal_gap(stats::rlnorm(100), reps = 199)$p < 0.05
  }, logical(1)))
  # Binomial limits around 5% for 200 tests.
  expect_lt(mean(alarms), 0.11)
  found <- withr::with_seed(2, vapply(1:50, function(i) {
    lognormal_gap(stats::rgamma(300, 0.5), reps = 199)$p < 0.05
  }, logical(1)))
  expect_gt(mean(found), 0.9)
})

test_that("skewness matters only with unequal arms", {
  values <- withr::with_seed(4, stats::rlnorm(1100, 0, 1.2))
  equal <- mean_skewness(values, rep(c("a", "b"), each = 550), c("a", "b"))
  expect_equal(unname(equal), 0)
  small <- mean_skewness(values, rep(c("a", "b"), c(1000, 100)), c("a", "b"))
  expect_named(small, "b")
  expect_gt(small, mean_skewness_limit)
  # Checked against its definition with one group.
  z <- (values - mean(values)) / stats::sd(values)
  expect_equal(
    unname(mean_skewness(values, rep("all", 1100), "all")),
    mean(z^3) / sqrt(1100)
  )
  expect_warning(
    warn_mean_skewness(small),
    class = "best2_warning_mean_skewness"
  )
  expect_no_warning(warn_mean_skewness(equal))
})

test_that("the stored study shows what the two warnings are worth", {
  study <- utils::read.csv(
    system.file("validation", "mean-shape.csv", package = "best2")
  )
  lognormal <- study[study$study == "lognormal", ]
  true_shape <- grepl("^lognormal", lognormal$shape)
  expect_true(all(lognormal$warned[true_shape] < 0.02))
  large <- lognormal$n_reference == 1000
  expect_true(all(lognormal$warned[!true_shape & large] > 0.95))
  skewness <- study[study$study == "skewness", ]
  equal <- skewness$n_reference == skewness$n_treatment
  expect_true(all(skewness$too_low[equal] < 0.06))
  expect_true(all(skewness$too_high[equal] < 0.06))
  # Where the error passes 10%, most tests get the warning.
  bad <- pmax(skewness$too_low, skewness$too_high) > 0.1
  expect_true(all(skewness$warned[bad] > 0.9))
})

test_that("a comparison of means says when one value decides it", {
  values <- c(rep(0:9, 10), 1000)
  arm <- rep("a", length(values))
  share <- tail_share(values, arm, "a")
  expect_equal(
    unname(share), (1000 - mean(values))^2 / sum((values - mean(values))^2)
  )
  expect_message(inform_long_tail(share), class = "best2_message_long_tail")
  expect_no_message(inform_long_tail(defaults$long_tail - 0.01))
  skip_on_cran()
  sparse <- best_simulate("revenue",
    n = 20000, lift = 0.6, buyers = 0.01, log_sd = 1.5, seed = 1
  )
  expect_message(
    best_fit(sparse, y, arm, family = "mean", seed = 1),
    class = "best2_message_long_tail"
  )
})

test_that("the stored study supports the limit of the long tail", {
  study <- utils::read.csv(
    system.file("validation", "mean-tail.csv", package = "best2")
  )
  # Without an effect each side misses as it should, or less.
  expect_lt(max(study$miss_low[study$factor == 1]), 0.0375)
  expect_lt(max(study$miss_high[study$factor == 1]), 0.0375)
  # Where one side passes the limit of 3.75%, the message comes in most tests.
  bad <- pmax(study$miss_low, study$miss_high) > 0.0375
  expect_gt(sum(bad), 0)
  expect_gt(min(study$told_20[bad]), 0.85)
  # Ordinary revenue with many buyers stays quiet.
  expect_lt(max(study$told_20[study$log_sd == 0.8 & study$rows == 50000]), 0.05)
})
