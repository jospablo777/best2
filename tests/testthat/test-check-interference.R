test_that("the interference test compares the two estimates", {
  unit_fit <- new_test_fit(
    difference = withr::with_seed(1, stats::rnorm(4000, 0.4, 0.1)),
    n_draws = 4000
  )
  same <- new_test_fit(
    difference = withr::with_seed(2, stats::rnorm(4000, 0.45, 0.2)),
    n_draws = 4000
  )
  agree <- best_check_interference(unit_fit, same)
  expect_false(agree$interference)
  expect_equal(agree$z, agree$gap / sqrt(0.1^2 + 0.2^2), tolerance = 0.05)
  expect_output(print(agree), "no evidence of interference")
  spill <- new_test_fit(
    difference = withr::with_seed(3, stats::rnorm(4000, 1.2, 0.1)),
    n_draws = 4000
  )
  disagree <- best_check_interference(unit_fit, spill)
  expect_true(disagree$interference)
  expect_output(print(disagree), "units affect each other")
})

test_that("without interference the test rejects at its level", {
  # Assumption: both designs estimate the same effect with normal
  # posteriors; the gap is then N(0, v_u + v_c).
  withr::local_seed(4)
  rejected <- replicate(1000, {
    u <- new_test_fit(
      difference = stats::rnorm(400, stats::rnorm(1, 0.3, 0.1), 0.1),
      n_draws = 400
    )
    c <- new_test_fit(
      difference = stats::rnorm(400, stats::rnorm(1, 0.3, 0.2), 0.2),
      n_draws = 400
    )
    best_check_interference(u, c)$interference
  })
  expect_lt(abs(mean(rejected) - 0.05), 3 * sqrt(0.05 * 0.95 / 1000) + 0.01)
})

test_that("both fits of the interference check compare two arms", {
  one <- local_kind_fit("one_group")
  expect_error(
    best_check_interference(one, local_example_fit()),
    class = "best2_error_unsupported"
  )
})
