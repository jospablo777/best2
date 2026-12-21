test_that("ROPE candidates explain their origin and size", {
  baseline <- withr::with_seed(1, stats::rnorm(500, 10, 2))
  candidates <- best_rope(baseline, cost = 0.5, margin = 0.02, n = 400)
  expect_s3_class(candidates, "best2_rope_candidates")
  expect_equal(candidates$source, c("cost", "margin", "fallback"))
  expect_equal(candidates$upper[1], 0.5)
  expect_equal(candidates$lower, -candidates$upper)
  s <- stats::sd(baseline)
  expect_equal(candidates$n_needed[1], ceiling(2 * (1.959964 * s / 0.5)^2))
  expect_error(best_rope(), class = "best2_error_bad_argument")
})

test_that("a plan stores its rules, scale and hash", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    looks = best_looks(3), sd = 1
  )
  expect_s3_class(plan, "best2_plan")
  expect_equal(plan$rule$fraction, c(1, 2, 3) / 3)
  expect_equal(plan$outcome, "y")
  expect_true(nzchar(plan$hash))
  same <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    looks = best_looks(3), sd = 1
  )
  expect_equal(plan$hash, same$hash)
  expect_error(best_plan(y, g, reference = "a", rope = NULL, n = 400),
    class = "best2_error_bad_argument"
  )
})

test_that("operating characteristics match the boundaries", {
  # At a difference on the ROPE limit the chance to ship is the alpha
  # spent on that side; 20,000 paths give a Monte Carlo SE of about 0.001.
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    looks = best_looks(4), sd = 1
  )
  o <- plan$operating
  expect_equal(o$ship[o$difference == 0.2], 0.025, tolerance = 0.005 / 0.025)
  expect_equal(o$harm[o$difference == -0.2], 0.025, tolerance = 0.005 / 0.025)
  expect_lt(o$ship[o$difference == 0], 0.001)
  total <- o$ship + o$harm + o$equivalent + o$undecided
  expect_equal(total, rep(1, nrow(o)))
})

test_that("the plan follows better = lower", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    better = "lower", sd = 1
  )
  o <- plan$operating
  expect_gt(o$ship[o$difference == -0.4], 0.5)
  expect_lt(o$ship[o$difference == 0.4], 0.001)
})

test_that("a plan with covariates counts the CUPED gain in its SD", {
  # Adjusting for a covariate with correlation rho leaves
  # sqrt(1 - rho^2) of the SD (Deng et al., 2013).
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 2,
    covariates = "minutes_before", correlation = 0.6
  )
  expect_equal(plan_sd(plan), 2 * 0.8)
  plain <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 2
  )
  ship <- function(p) {
    o <- p$operating
    o$ship[which.max(o$difference)]
  }
  expect_gt(ship(plan), ship(plain))
  expect_output(print(plan), "cuts the SD to 80%")
})

test_that("plan covariates are checked", {
  expect_error(
    best_plan(minutes, arm,
      reference = "old", rope = 0.25, n = 800, sd = 2,
      correlation = 0.5
    ),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_plan(minutes, arm,
      reference = "old", rope = 0.25, n = 800, sd = 2,
      covariates = "minutes_before", correlation = 1
    ),
    class = "best2_error_bad_argument"
  )
  # Families outside the plan's choices keep refusing covariates.
  expect_error(
    check_plan_covariates("before", NULL, "lognormal"),
    class = "best2_error_bad_argument"
  )
})

test_that("monitoring adjusts each look for the planned covariates", {
  skip_on_cran()
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    baseline = checkout$minutes_before, covariates = "minutes_before"
  )
  status <- suppressMessages(best_monitor(plan, checkout))
  expect_equal(status$fit$names$covariates, "minutes_before")
})

test_that("a plan fixes the cap from numbers or best_metric()", {
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 1, cap = 30
  )
  expect_equal(plan$cap, c(NA, 30))
  expect_output(print(plan), "capped above at 30")
  tail <- withr::with_seed(1, stats::rlnorm(100, 3, 1.5))
  metric <- best_metric(data.frame(y = c(rep(0, 900), tail)), y, seed = 1)
  from_metric <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 1, cap = metric
  )
  expect_equal(from_metric$cap[2], metric$upper[metric$recommended])
  expect_error(
    best_plan(minutes, arm,
      reference = "old", rope = 0.25, n = 800,
      cap = c(5, 1)
    ),
    class = "best2_error_bad_argument"
  )
  expect_equal(apply_cap(c(-10, 0, 10), c(-1, 5)), c(-1, 0, 5))
})

test_that("ROPE candidates print whether the plan can decide equivalence", {
  baseline <- withr::with_seed(1, stats::rnorm(500, 10, 2))
  big <- best_rope(baseline, cost = 0.5, n = 10000)
  expect_output(print(big), "the plan has 10,000")
  small <- best_rope(baseline, cost = 0.5, n = 20)
  expect_output(print(small), "only a difference beyond the ROPE")
  none <- best_rope(baseline, cost = 0.5)
  expect_output(print(none), "Deciding equivalence needs at least")
})

test_that("a plan prints its guardrails and a conversion prior", {
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 1,
    guardrails = list(best_guardrail(errors, harm = 0.1))
  )
  expect_output(print(plan), "Guardrails: errors")
  conversion <- best_plan(converted, arm,
    reference = "old", rope = 0.01, n = 5000, family = "binomial",
    baseline = rep(c(0, 1), c(950, 50))
  )
  expect_output(print(conversion), "log odds ratio")
  expect_error(
    best_plan(minutes, arm,
      reference = "old", rope = 0.25, n = 800,
      covariates = 3, correlation = 0.5
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("a conversion plan asks for a baseline of zeros and ones", {
  expect_error(
    best_plan(y, arm,
      reference = "a", rope = 0.01, n = 100, family = "binomial",
      baseline = c(1000, 10000)
    ),
    "0 or 1",
    class = "best2_error_bad_argument"
  )
})

test_that("plans check their pieces", {
  expect_error(best_rope(margin = 0.1), class = "best2_error_bad_argument")
  candidates <- best_rope(baseline = 0.1, cost = 0.01)
  if (nrow(candidates) > 1) {
    expect_error(
      best_plan(y, g, reference = "a", rope = candidates, n = 100),
      class = "best2_error_bad_argument"
    )
  }
  expect_error(
    best_plan(y, g, reference = "a", rope = 1, n = 100, looks = 4),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_plan(y, g,
      reference = "a", rope = 1, n = 100, guardrails = list(1)
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("past experiments give a ROPE candidate", {
  withr::local_seed(1)
  past <- data.frame(
    estimate = stats::rnorm(30, 0, 0.1), std.error = 0.05
  )
  candidates <- suppressWarnings(best_rope(past = past))
  expect_true("past" %in% candidates$source)
})

test_that("plans print their origin, covariates and cap", {
  candidates <- best_rope(baseline = smart_drug$iq, cost = 1)
  plan <- best_plan(y, g,
    reference = "a", rope = candidates[1, ], n = 100, sd = 5,
    covariates = "x", cap = c(NA, 120)
  )
  out <- capture.output(print(plan))
  expect_match(out, "no correlation given", all = FALSE)
  expect_match(out, "capped", all = FALSE)
  lower <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 200, sd = 1, better = "lower",
    looks = best_looks(3)
  )
  expect_s3_class(lower, "best2_plan")
})
