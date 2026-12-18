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
  plan <- best_plan(y, g, reference = "a", rope = 0.2, n = 400,
                    looks = best_looks(3), sd = 1)
  expect_s3_class(plan, "best2_plan")
  expect_equal(plan$rule$fraction, c(1, 2, 3) / 3)
  expect_equal(plan$outcome, "y")
  expect_true(nzchar(plan$hash))
  same <- best_plan(y, g, reference = "a", rope = 0.2, n = 400,
                    looks = best_looks(3), sd = 1)
  expect_equal(plan$hash, same$hash)
  expect_error(best_plan(y, g, reference = "a", rope = NULL, n = 400),
               class = "best2_error_bad_argument")
})

test_that("operating characteristics match the boundaries", {
  # At a difference on the ROPE limit the chance to ship is the alpha
  # spent on that side; 20,000 paths give a Monte Carlo SE of about 0.001.
  plan <- best_plan(y, g, reference = "a", rope = 0.2, n = 400,
                    looks = best_looks(4), sd = 1)
  o <- plan$operating
  expect_equal(o$ship[o$difference == 0.2], 0.025, tolerance = 0.005 / 0.025)
  expect_equal(o$harm[o$difference == -0.2], 0.025, tolerance = 0.005 / 0.025)
  expect_lt(o$ship[o$difference == 0], 0.001)
  expect_true(all(abs(o$ship + o$harm + o$equivalent + o$undecided - 1) <
                    1e-12))
})

test_that("the plan follows better = lower", {
  plan <- best_plan(y, g, reference = "a", rope = 0.2, n = 400,
                    better = "lower", sd = 1)
  o <- plan$operating
  expect_gt(o$ship[o$difference == -0.4], 0.5)
  expect_lt(o$ship[o$difference == 0.4], 0.001)
})
