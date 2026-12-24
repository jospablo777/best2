# Fits of many rows take the slopes from least squares. Until 0.3.2 they left
# out the error of the slopes, and with groups that differ in the covariate the
# intervals were too narrow.

quick <- best_sampler(chains = 2, iter = 1500, warmup = 500, cores = 1)

# Two groups of `n` rows whose covariates have means `gap` SDs apart.
apart <- function(n, gap, p = 1, seed = 1) {
  withr::with_seed(seed, {
    g <- rep(c("a", "b"), each = n)
    x <- matrix(stats::rnorm(2 * n * p), 2 * n) + gap * (g == "b")
    colnames(x) <- paste0("x", seq_len(p))
    data.frame(g, x, y = rowSums(x) / 2 + stats::rnorm(2 * n))
  })
}

# Difference at the common mean of the covariates, from a line per group, with
# the sampling of the covariates (Lin, 2013, p. 307).
two_lines <- function(data) {
  names <- grep("^x", names(data), value = TRUE)
  data[names] <- scale(data[names], scale = FALSE)
  lines <- lapply(split(data, data$g), function(d) {
    stats::lm(stats::reformulate(names, "y"), d)
  })
  gap <- stats::coef(lines[[2]]) - stats::coef(lines[[1]])
  variance <- sum(vapply(lines, function(l) stats::vcov(l)[1, 1], 1)) +
    drop(gap[-1] %*% stats::cov(data[names]) %*% gap[-1]) / nrow(data)
  c(estimate = gap[[1]], se = sqrt(variance))
}

test_that("the covariance of the slopes is the one of least squares", {
  data <- apart(80, 1, p = 2)
  x <- as.matrix(data[c("x1", "x2")])
  index <- match(data$g, c("a", "b"))
  arms <- list(arm = 1:2)
  lines <- lapply(1:2, function(k) {
    stats::lm(data$y[index == k] ~ x[index == k, ])
  })
  slopes <- t(vapply(lines, function(l) stats::coef(l)[-1], numeric(2)))
  residual <- data$y - rowSums(x * slopes[index, ])
  found <- slope_covariance(residual, x, index, arms)
  for (k in 1:2) {
    expect_equal(
      found[[k]], stats::vcov(lines[[k]])[-1, -1],
      ignore_attr = TRUE
    )
  }
  # One set of slopes for the two arms.
  both <- stats::lm(data$y ~ data$g + x)
  residual <- data$y - drop(x %*% stats::coef(both)[3:4])
  shared <- slope_covariance(residual, x, index, arms, common = TRUE)
  expect_length(shared, 1)
  expect_equal(shared[[1]], stats::vcov(both)[3:4, 3:4],
    tolerance = 0.03, ignore_attr = TRUE
  )
  # A covariate that repeats another one, or that doesn't vary in an arm.
  expect_equal(inverse_squares(cbind(1:3 - 2, 1:3 - 2)), diag(c(0.5, 0)))
  expect_equal(inverse_squares(matrix(0, 3, 2)), matrix(0, 2, 2))
})

test_that("large fits count the error of the slopes", {
  skip_on_cran()
  for (gap in c(0, 1, 2)) {
    data <- apart(1100, gap)
    fit <- function(effect = NULL) {
      suppressMessages(best_fit(data, y, g,
        reference = "a", covariates = x1, seed = 1, family = "mean",
        sampler = quick, priors = best_priors(effect = effect)
      ))
    }
    right <- two_lines(data)
    free <- fit()
    expect_equal(free$covariates$method, "two_stage")
    expect_equal(stats::sd(free$draws$difference), right[["se"]],
      tolerance = 0.06
    )
    expect_lt(
      abs(mean(free$draws$difference) - right[["estimate"]]),
      0.1 * right[["se"]]
    )
    expect_equal(
      free$draws$mu_treatment - free$draws$mu_reference, free$draws$difference
    )
    # A prior of the user acts on the whole error, and comes out of it.
    own <- fit(prior_normal(0, right[["se"]]))
    expect_equal(stats::sd(own$draws$difference), right[["se"]] / sqrt(2),
      tolerance = 0.06
    )
    rows <- effects_of_rows(own)
    expect_equal(sqrt(rows$covariance[1]), right[["se"]], tolerance = 0.03)
    expect_equal(rows$estimate, right[["estimate"]], tolerance = 1e-6)
  }
})

test_that("the slopes of a large fit are draws, as those of the others", {
  skip_on_cran()
  data <- apart(1100, 1)
  for (effect in list(NULL, prior_normal(0, 0.03))) {
    fit <- function(points) {
      suppressMessages(best_fit(data, y, g,
        reference = "a", covariates = x1, seed = 1, family = "mean",
        sampler = best_sampler(cores = 1, max_points = points),
        priors = best_priors(effect = effect)
      ))
    }
    large <- fit(100)
    every <- fit(Inf)
    expect_equal(every$covariates$method, "model")
    # A row at the mean of its group and others far from it.
    new <- data.frame(g = rep(c("a", "b"), each = 3), x1 = c(-2, 0, 3))
    spread <- function(fit) apply(posterior_epred(fit, new), 2, stats::sd)
    expect_equal(spread(large), spread(every), tolerance = 0.06)
    middle <- function(fit) colMeans(posterior_epred(fit, new))
    expect_lt(max(abs(middle(large) - middle(every)) / spread(every)), 0.15)
    joint <- function(fit) {
      stats::cor(fit$draws$mu_treatment, fit$draws$b_x1_treatment)
    }
    expect_equal(joint(large), joint(every), tolerance = 0.2)
  }
  # Fits saved by versions before 0.3.2 have no draws of the slopes.
  old <- large
  old$draws <- old$draws[!grepl("^b_", names(old$draws))]
  expect_equal(unique(arm_slopes(old, 2)[, 1]), covariate_slopes(large)[2, 1])
  expect_equal(dim(posterior_epred(old, new)), dim(posterior_epred(large, new)))
})

test_that("arms that share their slopes share the error too", {
  skip_on_cran()
  # The second group has 15 rows for two covariates.
  data <- apart(1100, 1, p = 2)
  data <- data[c(1:1100, 1101:1115), ]
  fit <- function(points) {
    sampler <- best_sampler(cores = 1, max_points = points)
    suppressMessages(suppressWarnings(best_fit(
      data, y, g,
      reference = "a", covariates = c(x1, x2), seed = 1, family = "mean",
      sampler = sampler
    )))
  }
  large <- fit(100)
  expect_true(large$covariates$common)
  expect_length(large$covariates$slope_errors, 1)
  expect_equal(large$draws$b_x1_reference, large$draws$b_x1_treatment)
  expect_equal(
    stats::sd(large$draws$difference), stats::sd(fit(Inf)$draws$difference),
    tolerance = 0.06
  )
})

test_that("the price of diamonds keeps the error of its adjustment", {
  skip_on_cran()
  # Those of ideal cut weigh a third less than those of fair cut. The SD of the
  # difference in price at the same weight was 47 until 0.3.2.
  stones <- as.data.frame(ggplot2::diamonds)
  stones <- stones[stones$cut %in% c("Fair", "Ideal"), ]
  data <- data.frame(
    g = ifelse(stones$cut == "Fair", "a", "b"), x1 = stones$carat,
    y = stones$price
  )
  right <- two_lines(data)
  expect_equal(right[["se"]], 54.7, tolerance = 0.02)
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", covariates = x1, seed = 1, family = "mean",
    sampler = quick
  )))
  expect_equal(stats::sd(fit$draws$difference), right[["se"]],
    tolerance = 0.05
  )
})
