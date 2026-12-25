metric_fit <- function(draws, rope = c(-0.1, 0.1), better = "higher",
                       srm_p = NA) {
  fit <- new_test_fit(
    difference = draws, n_draws = length(draws), rope = rope,
    better = better
  )
  fit$srm_p <- srm_p
  fit
}

test_that("the rule ships on one success metric with guardrails held", {
  withr::local_seed(1)
  fits <- list(
    revenue = metric_fit(stats::rnorm(4000, 0.5, 0.1)),
    clicks = metric_fit(stats::rnorm(4000, 0, 0.1)),
    crashes = metric_fit(stats::rnorm(4000, 0, 0.02), better = "lower")
  )
  role <- c(revenue = "success", clicks = "success", crashes = "guardrail")
  decision <- best_decide_metrics(fits, role)
  expect_equal(attr(decision, "decision"), "ship")
  # Bonferroni over the two success metrics; guardrails at alpha.
  expect_equal(decision$threshold, c(0.975, 0.975, 0.95))
  expect_equal(attr(decision, "power_per_metric"), 1 - 0.2 / 2)
  expect_output(print(decision), "Ship")
})

test_that("a failing guardrail blocks the ship and is named", {
  withr::local_seed(2)
  fits <- list(
    revenue = metric_fit(stats::rnorm(4000, 0.5, 0.1)),
    crashes = metric_fit(stats::rnorm(4000, 0.2, 0.1), better = "lower")
  )
  decision <- best_decide_metrics(fits,
    role = c(revenue = "success", crashes = "guardrail")
  )
  expect_equal(attr(decision, "decision"), "don't ship")
  expect_output(print(decision), "guardrail crashes")
  # A wider margin lets it pass.
  wide <- best_decide_metrics(fits,
    role = c(revenue = "success", crashes = "guardrail"),
    margin = c(crashes = 0.6)
  )
  expect_equal(attr(wide, "decision"), "ship")
})

test_that("a failed sample ratio check makes the decision invalid", {
  withr::local_seed(3)
  fits <- list(
    revenue = metric_fit(stats::rnorm(4000, 0.5, 0.1), srm_p = 1e-8)
  )
  decision <- best_decide_metrics(fits, role = c(revenue = "success"))
  expect_equal(attr(decision, "decision"), "invalid")
})

test_that("under no effect the rule ships at most alpha of the time", {
  # Assumptions of prop. 3.1 of Schultzberg et al. (2024): with a flat
  # prior the posterior of each difference is normal around its estimate,
  # here two success metrics on the ROPE limit and correlated estimates.
  withr::local_seed(4)
  ships <- replicate(2000, {
    z <- stats::rnorm(1)
    estimates <- c(0.1, 0.1) + 0.05 * c(z, 0.6 * z + 0.8 * stats::rnorm(1))
    fits <- list(
      a = metric_fit(stats::rnorm(400, estimates[1], 0.05)),
      b = metric_fit(stats::rnorm(400, estimates[2], 0.05))
    )
    attr(
      best_decide_metrics(fits, c(a = "success", b = "success")),
      "decision"
    ) == "ship"
  })
  mcse <- sqrt(0.05 * 0.95 / 2000)
  expect_lt(mean(ships), 0.05 + 3 * mcse)
})

test_that("best_decide_metrics() rejects incomplete input", {
  fit <- metric_fit(stats::rnorm(100))
  expect_error(best_decide_metrics(list(fit), c(a = "success")),
    class = "best2_error_bad_argument"
  )
  expect_error(best_decide_metrics(list(a = fit), c(a = "other")),
    class = "best2_error_bad_argument"
  )
  expect_error(best_decide_metrics(list(a = fit), c(a = "guardrail")),
    class = "best2_error_bad_argument"
  )
  no_rope <- metric_fit(stats::rnorm(100), rope = NULL)
  expect_error(best_decide_metrics(list(a = no_rope), c(a = "success")),
    class = "best2_error_no_rope"
  )
})

test_that("the decision chart draws one row per metric", {
  withr::local_seed(9)
  fits <- list(
    revenue = metric_fit(stats::rnorm(2000, 0.5, 0.1)),
    crashes = metric_fit(stats::rnorm(2000, 0, 0.02), better = "lower")
  )
  decision <- best_decide_metrics(fits,
    role = c(revenue = "success", crashes = "guardrail")
  )
  expect_true(all(decision$lower <= decision$median))
  expect_equal(decision$limit, c(0.1, -0.1))
  plot <- autoplot(decision)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$title, "2 metrics: ship")
})

test_that("metrics where lower is better and blocked decisions", {
  withr::local_seed(2)
  fits <- list(
    time = metric_fit(stats::rnorm(4000, -0.5, 0.1), better = "lower"),
    errors = metric_fit(stats::rnorm(4000, 0, 0.02), better = "lower")
  )
  role <- c(time = "success", errors = "guardrail")
  expect_equal(attr(best_decide_metrics(fits, role), "decision"), "ship")
  flat <- list(
    time = metric_fit(stats::rnorm(4000, 0, 0.01)),
    errors = metric_fit(stats::rnorm(4000, 0, 0.02))
  )
  out <- best_decide_metrics(flat, c(time = "success", errors = "guardrail"))
  expect_output(print(out), "Don't ship")
  broken <- fits
  broken$time$srm_p <- 1e-9
  out <- best_decide_metrics(broken, role)
  expect_equal(attr(out, "decision"), "invalid")
  expect_output(print(out), "nvalid")
})

# "with probability 95%, needs 95%" next to a cross, until 0.3.2 (issue 25).
test_that("a probability just below its threshold shows that it is below", {
  gain <- function(p) {
    withr::with_seed(1, sample(rep(c(1, -1), round(2000 * c(p, 1 - p)))))
  }
  fits <- list(sales = metric_fit(gain(0.9465)), errors = metric_fit(gain(1)))
  out <- best_decide_metrics(
    fits, c(sales = "success", errors = "guardrail")
  )
  printed <- paste(cli::ansi_strip(utils::capture.output(print(out))),
    collapse = " "
  )
  expect_match(printed, "94.65%, needs 95%|94.7%, needs 95%|94.6%, needs 95%")
})
