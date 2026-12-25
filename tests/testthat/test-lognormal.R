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

test_that("lognormal fits take covariates and keep the difference in means", {
  skip_on_cran()
  withr::local_seed(17)
  n <- 600
  arm <- rep(c("old", "new"), each = n)
  before <- stats::rnorm(2 * n)
  # log(spend) = 3 + 0.6 before + 0.1 new + noise(0.5): the mean of arm k
  # over the population is exp(3 + 0.1 k + 0.6^2 / 2 + 0.5^2 / 2).
  noise <- stats::rnorm(2 * n, 0, 0.5)
  spend <- exp(3 + 0.6 * before + 0.1 * (arm == "new") + noise)
  data <- data.frame(arm, before, spend)
  truth <- exp(3 + 0.18 + 0.125) * (exp(0.1) - 1)
  adjusted <- suppressMessages(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", covariates = before, seed = 1
  ))
  plain <- suppressMessages(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", seed = 1
  ))
  draws <- adjusted$draws$difference
  expect_lt(abs(stats::median(draws) - truth), 3 * stats::sd(draws))
  width <- function(fit) {
    diff(stats::quantile(fit$draws$difference, c(0.025, 0.975)))
  }
  expect_lt(width(adjusted), width(plain))
  expect_null(adjusted$unadjusted)
})

test_that("lognormal fits keep a prior its width when the slopes differ", {
  skip_on_cran()
  n <- 200
  data <- withr::with_seed(18, {
    arm <- rep(c("old", "new"), each = n)
    before <- stats::rnorm(2 * n)
    slope <- ifelse(arm == "new", 0.9, 0.3)
    data.frame(
      arm, before,
      spend = exp(1 + slope * before + stats::rnorm(2 * n, 0, 0.3))
    )
  })
  fit <- suppressMessages(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", covariates = before, seed = 1,
    priors = best_priors(effect = prior_normal(0, 0.005))
  ))
  # The standard error of the difference of the logs is about 0.04. Before,
  # the sampling of the covariate entered after the prior and this SD was 0.03.
  logs <- log(fit$draws$ratio_medians)
  expect_equal(stats::sd(logs) / 0.005, 1, tolerance = 0.06)
  # The ratio of the means also has the noise of the averages of exp(x b).
  means <- log(fit$draws$mu_treatment / fit$draws$mu_reference)
  expect_gt(stats::cor(logs, means), 0)
  expect_gt(stats::sd(means), stats::sd(logs))
})

test_that("values with zeros and covariates use the linear adjustment", {
  skip_on_cran()
  visits <- spend_data(1500)
  visits$before <- withr::with_seed(3, stats::rnorm(nrow(visits))) +
    log1p(visits$spend)
  expect_message(
    fit <- best_fit(visits, spend, page,
      family = "hurdle", covariates = before, seed = 1
    ),
    class = "best2_message_linear_hurdle"
  )
  expect_true(is.infinite(fit$priors$nu$value))
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  plain <- fit$unadjusted[[1]]
  plain_limits <- stats::quantile(plain, c(0.025, 0.975))
  expect_lt(diff(limits), diff(plain_limits))
  negative <- visits
  negative$spend[1] <- -1
  expect_error(
    best_fit(negative, spend, page, family = "hurdle", covariates = before),
    class = "best2_error_outcome_type"
  )
})

test_that("large lognormal fits with covariates use the two-stage slopes", {
  skip_on_cran()
  withr::local_seed(18)
  n <- 1500
  arm <- rep(c("old", "new"), each = n)
  before <- stats::rnorm(2 * n)
  noise <- stats::rnorm(2 * n, 0, 0.5)
  spend <- exp(3 + 0.6 * before + 0.1 * (arm == "new") + noise)
  data <- data.frame(arm, before, spend)
  truth <- exp(3 + 0.18 + 0.125) * (exp(0.1) - 1)
  fit <- suppressMessages(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", covariates = before, seed = 1
  ))
  expect_equal(fit$covariates$method, "two_stage")
  draws <- fit$draws$difference
  expect_lt(abs(stats::median(draws) - truth), 3 * stats::sd(draws))
})

test_that("few rows are told that they can't give a lognormal mean", {
  skip_on_cran()
  # Pregnanetriol in 6 patients with an adenoma and 5 with a carcinoma
  # (MASS::Cushings, types a and c). Their means are 2.4 and 5.5, and the 95%
  # interval of the difference goes from -19,000 to 1,900.
  steroid <- data.frame(
    y = c(11.7, 1.3, 0.1, 0.04, 1.1, 0.4, 6.4, 7.9, 3.1, 2.5, 7.6),
    g = rep(c("a", "c"), c(6, 5))
  )
  fit <- function(data, ...) {
    best_fit(data, y, g,
      reference = "a", seed = 1,
      sampler = best_sampler(cores = 1), ...
    )
  }
  expect_message(
    few <- fit(steroid, family = "lognormal"),
    class = "best2_message_lognormal_rows"
  )
  # A few draws decided the mean and the SD: -1.8e17, with an error of 1.1e19.
  stored <- difference_of_data(few, few$draws$difference, 1)
  limits <- stats::quantile(few$draws$difference, c(0.025, 0.975))
  expect_equal(
    sqrt(stored$variance), diff(limits)[[1]] / (2 * stats::qnorm(0.975)),
    tolerance = 0.2
  )
  zeros <- rbind(steroid, data.frame(y = 0, g = rep(c("a", "c"), 5)))
  expect_message(
    fit(zeros, family = "hurdle"), "values above zero",
    class = "best2_message_lognormal_rows"
  )
  # Enough rows: no note, and the moments of the draws as they are.
  many <- withr::with_seed(2, data.frame(
    y = stats::rlnorm(400), g = rep(c("a", "c"), each = 200)
  ))
  expect_no_message(
    enough <- fit(many, family = "lognormal"),
    class = "best2_message_lognormal_rows"
  )
  draws <- enough$draws$difference
  stored <- difference_of_data(enough, draws, 1)
  expect_equal(stored$estimate, mean(draws), tolerance = 0.01)
  expect_equal(stored$variance, stats::var(draws), tolerance = 0.01)
})
