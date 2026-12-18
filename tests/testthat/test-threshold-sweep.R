sweep_shrink <- function() {
  past <- withr::with_seed(1, data.frame(
    lift = 0.2 * stats::rt(80, 3) + stats::rnorm(80, 0, 0.3), se = 0.3
  ))
  best_shrink(past, lift, se, cost = 0.05, effects = "nonparametric")
}

test_that("the sweep counts launches, gain and false launches", {
  shrunk <- sweep_shrink()
  sweep <- best_threshold_sweep(shrunk, thresholds = c(0.5, 0.8, 0.95))
  e <- shrunk$experiments
  at <- function(t) e$p_above_cost >= t
  expect_equal(sweep$launches, c(sum(at(0.5)), sum(at(0.8)), sum(at(0.95))))
  expect_equal(sweep$gain[1], sum(e$mean[at(0.5)] - 0.05))
  expect_true(all(diff(sweep$launches) <= 0))
  # Stricter bars launch fewer duds.
  rates <- sweep$false_launch_rate[!is.na(sweep$false_launch_rate)]
  expect_true(all(diff(rates) <= 1e-12))
  expect_equal(attr(sweep, "best"), sweep$threshold[which.max(sweep$gain)])
})

test_that("raw estimates promise more than the shrunken ones", {
  sweep <- best_threshold_sweep(sweep_shrink())
  launched <- sweep$launches > 0
  expect_true(all(sweep$raw_gain[launched] >= sweep$gain[launched]))
  expect_output(print(sweep), "largest expected gain")
  plot <- autoplot(sweep)
  expect_s3_class(plot, "ggplot")
})

test_that("the sweep needs a shrinkage result and probabilities", {
  expect_error(best_threshold_sweep(list()), class = "best2_error_bad_argument")
  expect_error(best_threshold_sweep(sweep_shrink(), thresholds = 2),
    class = "best2_error_bad_argument"
  )
})
