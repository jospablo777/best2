test_that("small arms keep every row", {
  y <- c(3, 1, 2)
  points <- compress_arm(y)
  expect_equal(attr(points, "method"), "rows")
  expect_equal(points$value, y)
  expect_equal(points$weight, c(1, 1, 1))
  expect_equal(points$ss, c(0, 0, 0))
})

test_that("arms with few distinct values are compressed exactly", {
  withr::local_seed(1)
  y <- sample(1:7, 5000, replace = TRUE)
  points <- compress_arm(y)
  expect_equal(attr(points, "method"), "distinct")
  expect_equal(sum(points$weight), 5000)
  expect_equal(points$value, 1:7)
  for (nu in c(1.5, 4, 30, Inf)) {
    expect_equal(
      loglik_points(points, 3.2, 1.7, nu),
      loglik_rows(y, 3.2, 1.7, nu),
      tolerance = 1e-10
    )
  }
})

test_that("bins are exact for the normal likelihood", {
  withr::local_seed(2)
  y <- rexp(20000)
  points <- compress_arm(y)
  expect_equal(attr(points, "method"), "bins")
  expect_lte(nrow(points), defaults$n_bins)
  expect_equal(sum(points$weight), 20000)
  expect_equal(sum(points$weight * points$value), sum(y))
  expect_equal(
    loglik_points(points, 1, 0.8, Inf),
    loglik_rows(y, 1, 0.8, Inf),
    tolerance = 1e-10
  )
})

test_that("bins approximate the t likelihood closely", {
  withr::local_seed(3)
  y <- 2 + 1.5 * rt(20000, df = 3)
  points <- compress_arm(y)
  for (nu in c(1.5, 3, 10)) {
    for (center in c(1.5, 2, 2.5)) {
      exact <- loglik_rows(y, center, 1.5, nu)
      approx <- loglik_points(points, center, 1.5, nu)
      # The error must be small next to the curvature of the log likelihood,
      # whose scale is about one unit per observation near the mode.
      expect_lt(abs(approx - exact), 1, label = paste("nu", nu))
    }
  }
})

test_that("compression keeps the differences of the log likelihood", {
  withr::local_seed(4)
  y <- rlnorm(50000, 0, 1)
  points <- compress_arm(y)
  centers <- seq(0.8, 1.4, by = 0.1)
  exact <- vapply(centers, function(m) loglik_rows(y, m, 1, 4), numeric(1))
  approx <- vapply(
    centers, function(m) loglik_points(points, m, 1, 4),
    numeric(1)
  )
  # The posterior depends on differences between parameter values.
  expect_equal(diff(approx), diff(exact), tolerance = 1e-3)
})

test_that("an arm with a constant majority still bins", {
  y <- c(rep(0, 6000), seq(1, 100, length.out = 4000))
  points <- compress_arm(y)
  expect_equal(sum(points$weight), 10000)
  expect_true(all(is.finite(points$value)))
})

test_that("compressing from a profile matches compressing the raw values", {
  withr::local_seed(5)
  for (y in list(rt(30000, 3), sample(1:40, 30000, replace = TRUE))) {
    p <- profiles_of(y)[[1]]
    from_profile <- compress_arm(
      p$sorted,
      sorted = TRUE, n_distinct = p$n_distinct, ends = p$ends,
      center = p$median, spread = p$mad
    )
    expect_equal(from_profile, compress_arm(y))
  }
})

test_that("bins keep every row and the sums of the arm", {
  withr::local_seed(6)
  y <- c(rlnorm(40000), rep(0, 500))
  points <- compress_arm(y)
  expect_equal(sum(points$weight), length(y))
  expect_equal(sum(points$weight * points$value), sum(y))
  total_ss <- sum(points$ss) + sum(points$weight * (points$value - mean(y))^2)
  expect_equal(total_ss, sum((y - mean(y))^2))
})
