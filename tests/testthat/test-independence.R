test_that("a cluster column without gaps is needed", {
  d <- smart_drug
  d$who <- seq_len(nrow(d))
  d$who[3] <- NA
  expect_error(
    best_assumptions(local_example_fit(), data = d, cluster = who),
    class = "best2_error_missing_values"
  )
})
