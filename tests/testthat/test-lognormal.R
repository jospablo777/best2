spend_data <- function(n = 3000) {
  withr::with_seed(42, {
    visits <- data.frame(
      page = factor(rep(c("old", "new"), each = n), levels = c("old", "new")),
      spend = 0
    )
    bought <- c(stats::runif(n) < 0.30, stats::runif(n) < 0.33)
    old <- bought & visits$page == "old"
    new <- bought & visits$page == "new"
    visits$spend[old] <- stats::rlnorm(sum(old), 3.6, 0.9)
    visits$spend[new] <- stats::rlnorm(sum(new), 3.55, 1.05)
    visits
  })
}

test_that("the lognormal family compares means of positive outcomes", {
  skip_on_cran()
  buyers <- spend_data()
  buyers <- buyers[buyers$spend > 0, ]
  fit <- best_fit(buyers, spend, page, family = "lognormal", seed = 1)
  expect_equal(fit$family, "lognormal")
  # True means exp(mu + sigma^2 / 2): 54.9 and 60.4, difference 5.54.
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  expect_true(limits[1] < 5.54 && 5.54 < limits[2])
  # Exact superiority of lognormal arms: Phi(-0.05 / sqrt(0.81 + 1.1025)).
  effects <- best_effects(fit)
  superiority <- effects$median[effects$metric == "superiority"]
  expected <- stats::pnorm(-0.05 / sqrt(1.9125))
  expect_equal(superiority, expected, tolerance = 0.02)
  overlap <- effects$median[effects$metric == "overlap"]
  expect_gt(overlap, 0.7)
  expect_true("ratio_medians" %in% posterior::variables(fit$draws))
})

test_that("zeros point from the lognormal to the hurdle family", {
  expect_error(
    best_fit(spend_data(200), spend, page, family = "lognormal"),
    class = "best2_error_outcome_type"
  )
})

test_that("the hurdle family compares means per row", {
  skip_on_cran()
  visits <- spend_data()
  fit <- best_fit(visits, spend, page, family = "hurdle", seed = 1)
  expect_equal(fit$family, "hurdle")
  # True means per visitor: 0.30 * 54.9 and 0.33 * 60.4, difference 3.48.
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  expect_true(limits[1] < 3.48 && 3.48 < limits[2])
  expect_equal(
    fit$draws$mu_treatment,
    fit$draws$rate_treatment * fit$draws$positive_mu_treatment
  )
  expect_equal(fit$arms$positives, c(
    sum(visits$spend[1:3000] > 0),
    sum(visits$spend[3001:6000] > 0)
  ))
  expect_error(autoplot(fit, type = "groups"),
    class = "best2_error_unsupported"
  )
})

test_that("conversions with a covariate are adjusted linearly", {
  skip_on_cran()
  withr::local_seed(14)
  n <- 4000
  arm <- rep(c("old", "new"), each = n / 2)
  before <- stats::rbinom(n, 1, 0.3)
  # Converting before the test makes converting again far more likely.
  p <- 0.05 + 0.4 * before + 0.03 * (arm == "new")
  data <- data.frame(arm, before, converted = stats::rbinom(n, 1, p))
  expect_message(
    adjusted <- best_fit(data, converted, arm,
      reference = "old", family = "binomial", covariates = before, seed = 1
    ),
    class = "best2_message_linear_probability"
  )
  plain <- best_fit(data, converted, arm,
    reference = "old", family = "binomial", seed = 1
  )
  expect_equal(stats::median(adjusted$draws$difference), 0.03,
    tolerance = 0.5
  )
  width <- function(fit) {
    diff(stats::quantile(fit$draws$difference, c(0.025, 0.975)))
  }
  expect_lt(width(adjusted), width(plain))
  data$converted[1] <- 2
  expect_error(
    best_fit(data, converted, arm,
      reference = "old", family = "binomial", covariates = before
    ),
    class = "best2_error_outcome_type"
  )
})
