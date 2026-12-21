test_that("each split's Welch test matches t.test()", {
  withr::local_seed(1)
  y <- stats::rexp(300) + 1000
  sims <- withr::with_seed(8, welch_splits(y, 100, 5))
  splits <- withr::with_seed(8, lapply(1:5, function(i) sample.int(300, 100)))
  for (i in seq_along(splits)) {
    b <- splits[[i]]
    reference <- stats::t.test(y[b], y[-b])
    expect_equal(sims$p_value[i], reference$p.value, tolerance = 1e-8)
    expect_equal(
      sims$estimate[i],
      unname(reference$estimate[1] - reference$estimate[2]),
      tolerance = 1e-8
    )
  }
})

test_that("with well-behaved data the false positive rate is alpha", {
  # Assumption: rows are exchangeable, so every split is an A/A test and
  # p-values are uniform. 4 Monte Carlo standard errors around 0.05.
  withr::local_seed(2)
  data <- data.frame(y = stats::rnorm(2000, 10, 3))
  aa <- best_aa(data, y, n_sims = 1000, seed = 3)
  mcse <- sqrt(0.05 * 0.95 / 1000)
  expect_lt(abs(aa$false_positive_rate - 0.05), 4 * mcse)
  expect_gt(aa$uniformity_p, 0.001)
  expect_equal(nrow(aa$causes), 0)
  expect_true(aa$interval[1] < 0.05 && aa$interval[2] > 0.05)
  expect_output(print(aa), "behaves as it should")
})

test_that("one dominant value piles p-values near 2(1 - Phi(1))", {
  withr::local_seed(4)
  data <- data.frame(y = c(stats::rnorm(999), 1e4))
  aa <- best_aa(data, y, n_sims = 200, seed = 5)
  expect_equal(stats::median(aa$sims$p_value), 2 * stats::pnorm(-1),
    tolerance = 0.02
  )
  expect_equal(aa$false_positive_rate, 0)
  expect_lt(aa$binomial_p, 0.01)
  expect_equal(aa$causes$cause, "one_value")
  expect_output(print(aa), "can't be trusted")
})

test_that("two dominant values and rare events are named", {
  withr::local_seed(6)
  two <- data.frame(y = c(stats::rnorm(998), 1e4, -1e4))
  two_causes <- best_aa(two, y, n_sims = 50, seed = 1)$causes$cause
  expect_equal(two_causes, "two_values")
  rare <- data.frame(y = c(rep(0, 1985), rep(1, 15)))
  expect_true("rare" %in% best_aa(rare, y, n_sims = 50, seed = 1)$causes$cause)
})

test_that("splits are reproducible and leave the user's seed alone", {
  data <- data.frame(y = stats::rnorm(100))
  withr::local_seed(7)
  before <- stats::runif(1)
  withr::local_seed(7)
  first <- best_aa(data, y, n_sims = 20, seed = 9)
  after <- stats::runif(1)
  expect_equal(before, after)
  expect_equal(first$sims, best_aa(data, y, n_sims = 20, seed = 9)$sims)
})

test_that("best_aa() rejects data it can't test", {
  expect_error(
    best_aa(data.frame(y = rep(1, 50)), y),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_aa(data.frame(y = 1:3), y, split = 0.5),
    class = "best2_error_too_few_rows"
  )
  expect_error(
    best_aa(data.frame(y = stats::rnorm(50)), y, method = "model"),
    class = "best2_error_no_rope"
  )
  expect_error(best_aa(data.frame(y = 1:50), y, alpha = 2),
    class = "best2_error_mass"
  )
})

test_that("the A/A chart draws the p-values", {
  aa <- best_aa(data.frame(y = stats::rnorm(200)), y, n_sims = 40, seed = 1)
  plot <- autoplot(aa)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$title, "Simulated A/A tests")
})

test_that("the model method applies best_decide() to each split", {
  skip_on_cran()
  withr::local_seed(8)
  data <- data.frame(y = stats::rnorm(300))
  aa <- best_aa(data, y, n_sims = 3, method = "model", rope = 0.2, seed = 2)
  verdicts <- c("better", "worse", "equivalent", "undecided")
  expect_true(all(aa$sims$decision %in% verdicts))
  expect_true(all(aa$sims$p_higher >= 0 & aa$sims$p_higher <= 1))
  expect_output(print(aa), "best_decide\\(\\) declared")
})

test_that("the most common value is found whatever its digits", {
  # 0.1 + 0.2 is not the number that its text, 0.3, stands for.
  y <- c(rep(0.1 + 0.2, 95), 1:5)
  causes <- aa_causes(y)
  expect_match(causes$detail[causes$cause == "rare"], "Only 5 rows")
})

test_that("best_aa() wants one outcome column", {
  d <- data.frame(a = stats::rnorm(20), b = stats::rnorm(20))
  expect_error(best_aa(d, c(a, b)), class = "best2_error_bad_argument")
})
