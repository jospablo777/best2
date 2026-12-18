test_that("false positive risk matches Kohavi et al. (2022, table 2)", {
  # Two-sided level 0.05 counting wins only (0.025) and 80% power.
  risk <- best_false_positive_risk(c(0.33, 0.20, 0.15, 0.10, 0.08))
  # The table truncates: 0.0597 is printed as 5.9%.
  table <- c(0.059, 0.111, 0.150, 0.220, 0.264)
  gaps <- abs(risk$false_positive_risk - table)
  expect_true(all(gaps < 0.001))
})

test_that("false positive risk follows Bayes' rule", {
  risk <- best_false_positive_risk(0.25,
    alpha = 0.1, power = 0.6,
    sided = "one"
  )
  expect_equal(risk$false_positive_risk, 0.1 * 0.75 / (0.1 * 0.75 + 0.6 * 0.25))
  # A stricter level lowers the risk.
  expect_lt(
    best_false_positive_risk(0.1, alpha = 0.01)$false_positive_risk,
    best_false_positive_risk(0.1)$false_positive_risk
  )
})

test_that("false positive risk rejects impossible inputs", {
  expect_error(
    best_false_positive_risk(0),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_false_positive_risk(1.2),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_false_positive_risk(NA),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_false_positive_risk(0.1, alpha = 2),
    class = "best2_error_mass"
  )
  expect_error(
    best_false_positive_risk(0.1, power = 0),
    class = "best2_error_mass"
  )
})
