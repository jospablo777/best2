test_that("a cluster column without gaps is needed", {
  d <- smart_drug
  d$who <- seq_len(nrow(d))
  d$who[3] <- NA
  expect_error(
    best_assumptions(local_example_fit(), data = d, cluster = who),
    class = "best2_error_missing_values"
  )
})

test_that("clusters are checked for every kind of fit", {
  skip_on_cran()
  counts <- local_extra_fit("exposure")
  data <- fit_cache$data_exposure
  data$who <- rep(1:150, 2)
  expect_s3_class(
    best_assumptions(counts, data = data, cluster = who),
    "best2_assumptions"
  )
  one <- local_kind_fit("one_group")
  data <- fit_cache$data_one_group
  data$who <- rep(1:8, 5)
  rows <- best_assumptions(one, data = data, cluster = who)
  expect_match(
    rows$detail[grepl("independent", rows$assumption)],
    "values of who"
  )
  adjusted <- local_kind_fit("covariates")
  data <- fit_cache$data_covariates
  data$who <- seq_len(nrow(data))
  rows <- best_assumptions(adjusted, data = data, cluster = who)
  expect_match(
    rows$detail[grepl("independent", rows$assumption)],
    "has one row"
  )
})
