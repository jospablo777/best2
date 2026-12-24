star_reviews <- function(n = 400, seed = 1) {
  withr::with_seed(seed, data.frame(
    arm = rep(c("old", "new"), each = n),
    stars = c(
      sample(1:5, n, TRUE, c(0.10, 0.10, 0.20, 0.35, 0.25)),
      sample(1:5, n, TRUE, c(0.12, 0.06, 0.12, 0.30, 0.40))
    )
  ))
}

test_that("the net share is that of Mann and Whitney", {
  data <- star_reviews()
  out <- best_ratings(data, stars, arm, reference = "old")
  u <- stats::wilcox.test(
    data$stars[data$arm == "new"], data$stars[data$arm == "old"],
    exact = FALSE
  )$statistic
  net <- out[out$effect == "net", ]
  expect_equal(net$median, unname(2 * u / 400^2 - 1), tolerance = 0.03)
  higher <- out$median[out$effect == "higher"]
  lower <- out$median[out$effect == "lower"]
  expect_equal(higher - lower, net$median, tolerance = 0.02)
})

test_that("only the order of the ratings counts", {
  data <- star_reviews()
  stretched <- data
  stretched$stars <- c(1, 2, 10, 50, 99)[data$stars]
  named <- data
  named$stars <- factor(letters[data$stars], letters[1:5])
  one <- best_ratings(data, stars, arm, reference = "old")
  for (other in list(stretched, named)) {
    two <- best_ratings(other, stars, arm, reference = "old")
    expect_equal(two$median, one$median)
  }
})

test_that("the order of two sets of shares is counted right", {
  order <- rating_order(t(c(0.5, 0.5, 0)), t(c(0.2, 0.3, 0.5)))
  expect_equal(order$higher, 0.3 * 0.5 + 0.5 * 1)
  expect_equal(order$lower, 0.5 * 0.2)
})

test_that("the interval of the net share holds the truth", {
  skip_on_cran()
  old <- c(0.10, 0.10, 0.20, 0.35, 0.25)
  new <- c(0.12, 0.06, 0.12, 0.30, 0.40)
  order <- rating_order(t(old), t(new))
  truth <- order$higher - order$lower
  held <- vapply(1:400, function(i) {
    out <- best_ratings(star_reviews(60, i), stars, arm,
      reference = "old", draws = 2000
    )
    out$lower_limit[1] <= truth && truth <= out$upper_limit[1]
  }, logical(1))
  expect_gt(mean(held), 0.91)
})

test_that("ratings print, plot and refuse what they can't compare", {
  data <- star_reviews()
  out <- best_ratings(data, stars, arm, reference = "old", top = 4)
  expect_output(print(out), "ratings of 4 or more")
  expect_output(print(out), "95% HDI")
  plot <- autoplot(out)
  expect_s3_class(plot, "ggplot")
  expect_no_error(ggplot2::ggplot_build(plot))
  expect_error(best_ratings(data, stars, arm, top = 1),
    class = "best2_error_bad_argument"
  )
  data$minutes <- stats::rnorm(800)
  expect_error(best_ratings(data, minutes, arm),
    class = "best2_error_outcome_type"
  )
  data$minutes <- 1:800
  expect_error(best_ratings(data, minutes, arm),
    class = "best2_error_outcome_type"
  )
  data$arm[1:100] <- "other"
  many <- best_ratings(data, stars, arm, reference = "old")
  expect_equal(length(unique(many$contrast)), 2)
  expect_no_error(ggplot2::ggplot_build(autoplot(many)))
})

test_that("ratings need values and more than one of them", {
  d <- data.frame(r = c(1, 2, 3, 4), g = c("a", "a", "b", "b"))
  gap <- d
  gap$r[1] <- NA
  expect_error(best_ratings(gap, r, g), class = "best2_error_missing_values")
  same <- d
  same$r <- 3
  expect_error(best_ratings(same, r, g), class = "best2_error_outcome_type")
})

test_that("a difference of zero points has no sign", {
  expect_equal(signed_points(c(-0.004, 0, 0.004)), c("0", "0", "0"))
  expect_equal(signed_points(c(-0.05, 0.104)), c("-5", "+10"))
})
