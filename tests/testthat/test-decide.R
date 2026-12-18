constructed_fit <- function(p_lower, p_inside, p_higher, n = 1000,
                            better = "higher") {
  difference <- c(
    rep(-1, round(n * p_lower)),
    rep(0, round(n * p_inside)),
    rep(1, round(n * p_higher))
  )
  # Shuffled, so the draws are not autocorrelated.
  difference <- withr::with_seed(1, sample(difference))
  new_test_fit(
    difference = difference, n_draws = length(difference),
    rope = c(-0.5, 0.5), better = better
  )
}

test_that("zone probabilities are exact on constructed draws", {
  decision <- best_decide(constructed_fit(0.1, 0.3, 0.6))
  expect_equal(decision$p_lower, 0.1)
  expect_equal(decision$p_inside, 0.3)
  expect_equal(decision$p_higher, 0.6)
  expect_equal(decision$decision, "undecided")
})

test_that("the ROPE-only rule decides above the threshold", {
  expect_equal(best_decide(constructed_fit(0, 0.03, 0.97))$decision, "better")
  expect_equal(
    best_decide(constructed_fit(0.01, 0.98, 0.01))$decision,
    "equivalent"
  )
  expect_equal(best_decide(constructed_fit(0.97, 0.03, 0))$decision, "worse")
  expect_equal(
    best_decide(constructed_fit(0, 0.03, 0.97, better = "lower"))$decision,
    "worse"
  )
})

test_that("the threshold of 0.95 is exact (Schwaferts & Augustin, 2020)", {
  at <- best_decide(constructed_fit(0, 0.05, 0.95, n = 2000))
  expect_equal(at$decision, "undecided")
  above <- best_decide(constructed_fit(0, 0.049, 0.951, n = 2000))
  expect_equal(above$decision, "better")
})

test_that("the HDI rule decides when the interval is inside a zone", {
  withr::local_seed(1)
  fit <- new_test_fit(
    difference = rnorm(4000, 2, 0.3), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_equal(best_decide(fit, rule = "hdi_rope")$decision, "better")
  fit <- new_test_fit(
    difference = rnorm(4000, 0, 0.1), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_equal(best_decide(fit, rule = "hdi_rope")$decision, "equivalent")
})

test_that("a ROPE is required", {
  fit <- new_test_fit()
  expect_error(best_decide(fit), class = "best2_error_no_rope")
  expect_snapshot(best_decide(fit), error = TRUE)
})

test_that("decisions within Monte Carlo error are reported as unstable", {
  withr::local_seed(2)
  # P(higher) near 0.95 with draws that are autocorrelated within chains.
  difference <- ifelse(runif(4000) < 0.951, 1, 0)
  fit <- new_test_fit(
    difference = difference, n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_message(best_decide(fit), class = "best2_message_decision_unstable")
})

test_that("unreachable equivalence is explained (Linde et al., 2023)", {
  withr::local_seed(3)
  fit <- new_test_fit(
    difference = rnorm(4000, 0, 1), n_draws = 4000,
    rope = c(-0.1, 0.1)
  )
  expect_message(d <- best_decide(fit),
    class = "best2_message_equivalence_unreachable"
  )
  expect_equal(d$decision, "undecided")
})

test_that("the statement states the decision in words", {
  decision <- best_decide(constructed_fit(0, 0.03, 0.97))
  expect_equal(
    decision$statement,
    "b is higher than a by more than 0.5 (probability 97%)."
  )
  expect_output(print(decision), "b is higher than a")
})

test_that("cost_ratio sets the threshold to k / (1 + k)", {
  # Koenker & Gu (2026, sec. 7.1): act when the posterior probability is at
  # least k / (1 + k).
  fit <- local_example_fit()
  expect_equal(
    best_decide(fit, rope = 1, cost_ratio = 19),
    best_decide(fit, rope = 1, threshold = 0.95)
  )
  expect_equal(
    attr(best_decide(fit, rope = 1, cost_ratio = 4), "threshold"),
    0.8
  )
  expect_error(best_decide(fit, rope = 1, cost_ratio = 0.5),
    class = "best2_error_bad_argument"
  )
  expect_error(best_decide(fit, rope = 1, threshold = 0.9, cost_ratio = 4),
    class = "best2_error_bad_argument"
  )
})

test_that("decisions work for every kind of fit", {
  skip_on_cran()
  for (kind in c(
    "binomial", "lognormal", "hurdle", "one_group", "covariates",
    "classic"
  )) {
    d <- suppressMessages(best_decide(local_kind_fit(kind)))
    expect_s3_class(d, "best2_decision")
    outcomes <- c("better", "worse", "equivalent", "undecided")
    expect_true(d$decision[1] %in% outcomes, label = kind)
    expect_equal(d$p_lower + d$p_inside + d$p_higher, 1, tolerance = 1e-8)
  }
})
