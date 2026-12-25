yuen_data <- function() {
  withr::local_seed(1)
  data.frame(
    y = c(stats::rt(40, 3), stats::rt(50, 3) + 1),
    g = rep(c("a", "b"), c(40, 50))
  )
}

test_that("Welch's test matches t.test()", {
  d <- yuen_data()
  x <- d$y[d$g == "a"]
  z <- d$y[d$g == "b"]
  ours <- welch_two(x, z, 0.95)
  ref <- stats::t.test(z, x)
  expect_equal(ours$estimate, unname(ref$estimate[1] - ref$estimate[2]))
  expect_equal(c(ours$lower, ours$upper), as.numeric(ref$conf.int))
  expect_equal(ours$p_value, ref$p.value)
  one <- student_one(z, 1, 0.95)
  ref_one <- stats::t.test(z, mu = 1)
  expect_equal(c(one$lower, one$upper) + 1, as.numeric(ref_one$conf.int))
  expect_equal(one$p_value, ref_one$p.value)
})

# The interval used the normal quantile until 0.3.2, too narrow in small arms.
test_that("a ratio of sums has Welch's degrees of freedom", {
  fit <- new_test_fit()
  fit$family <- "count"
  fit$names$exposure <- "days"
  data <- data.frame(
    g = rep(c("a", "b"), c(6, 9)), days = 1,
    y = c(0, 2, 1, 1, 4, 0, 3, 5, 0, 2, 7, 1, 1, 4, 2)
  )
  ratio <- function(data) {
    frequentist_contrast(fit, data, 1, "b - a", NULL, 0.2, 0.95, "count")
  }
  # One day for each unit makes it Welch's test.
  row <- ratio(data)
  welch <- stats::t.test(data$y[data$g == "b"], data$y[data$g == "a"])
  expect_equal(c(row$lower, row$upper), as.numeric(welch$conf.int))
  expect_equal(row$df, unname(welch$parameter))
  expect_equal(row$p_value, welch$p.value)
  # Two days for each, with the same counts, halve the rate and its error.
  data$days <- 2
  expect_equal(ratio(data)$upper, row$upper / 2)
  expect_equal(ratio(data)$df, row$df)
})

test_that("Yuen's test matches WRS2::yuen()", {
  # WRS2 1.1-7, yuen(y ~ g, data, tr = 0.2) on these data, with the sign of
  # the difference turned to b - a.
  d <- yuen_data()
  ours <- yuen_two(d$y[d$g == "a"], d$y[d$g == "b"], 0.2, 0.95)
  expect_equal(ours$estimate, 0.7137796, tolerance = 1e-6)
  expect_equal(c(ours$lower, ours$upper), c(0.2323193, 1.19524),
    tolerance = 1e-6
  )
  expect_equal(ours$p_value, 0.0044378, tolerance = 1e-4)
  expect_equal(ours$df, 51.95519, tolerance = 1e-6)
})

test_that("with no trimming Yuen's test is Welch's test", {
  d <- yuen_data()
  x <- d$y[d$g == "a"]
  z <- d$y[d$g == "b"]
  expect_equal(yuen_two(x, z, 0, 0.95), welch_two(x, z, 0.95))
})

test_that("the proportion test matches prop.test()", {
  arms <- tibble::tibble(
    name = c("a", "b"), successes = c(30, 45), n = c(200, 210)
  )
  ours <- proportion_test(arms, 1, "b - a", NULL, 0.95)
  ref <- stats::prop.test(c(45, 30), c(210, 200), correct = FALSE)
  expect_equal(ours$p_value, ref$p.value)
  expect_equal(c(ours$lower, ours$upper), as.numeric(ref$conf.int))
})

test_that("Lin's regression estimate matches lm() with interactions", {
  withr::local_seed(2)
  n <- 200
  treated <- rep(c(FALSE, TRUE), each = n / 2)
  x <- stats::rnorm(n)
  y <- 0.5 * treated + x + 0.3 * treated * x + stats::rnorm(n)
  ours <- lin_regression(y, treated, matrix(x), 0.95)
  centred <- x - mean(x)
  ref <- stats::lm(y ~ treated * centred)
  expect_equal(ours$estimate, unname(stats::coef(ref)["treatedTRUE"]))
  expect_gt(ours$se, 0)
})

test_that("the shared-slope regression matches lm() with HC2 errors", {
  withr::local_seed(3)
  n <- 16
  treated <- rep(c(FALSE, TRUE), each = n / 2)
  x <- stats::rnorm(n)
  y <- 0.5 * treated + x + stats::rnorm(n)
  ours <- lin_regression(y, treated, matrix(x), 0.95, interactions = FALSE)
  ref <- stats::lm(y ~ treated + x)
  expect_equal(ours$estimate, unname(stats::coef(ref)["treatedTRUE"]))
  # HC2: squared residuals divided by 1 - hat value (MacKinnon & White, 1985).
  design <- stats::model.matrix(ref)
  bread <- solve(crossprod(design))
  scaled <- stats::residuals(ref) / sqrt(1 - stats::hatvalues(ref))
  meat <- crossprod(design * scaled)
  expect_equal(ours$se, sqrt((bread %*% meat %*% bread)[2, 2]))
  # Bell & McCaffrey (2002): twice the squared mean of the HC2 variance over
  # its variance, for normal errors of one size.
  weight <- drop(design %*% bread[, 2])^2 / (1 - stats::hatvalues(ref))
  maker <- diag(n) - design %*% bread %*% t(design)
  expect_equal(
    ours$df, sum(weight * diag(maker))^2 / sum(outer(weight, weight) * maker^2)
  )
  # The outcome adjusted with the shared slope gives the same difference.
  adjusted <- cuped_outcome(y, matrix(x), treated, common = TRUE)
  expect_equal(
    mean(adjusted[treated]) - mean(adjusted[!treated]),
    ours$estimate
  )
})

test_that("the CUPED variance adds the error of the slopes", {
  # With one shared slope the variance of the adjusted difference is
  # sigma^2 (1 / n_1 + 1 / n_2) plus the gap in covariate means squared
  # times the variance of the slope: the least-squares variance of the
  # treatment coefficient.
  withr::local_seed(8)
  n <- 10
  treated <- rep(c(FALSE, TRUE), each = n)
  x <- stats::rnorm(2 * n, treated * 0.8)
  y <- 0.5 * treated + x + stats::rnorm(2 * n)
  adjusted <- cuped_outcome(y, matrix(x), treated, common = TRUE)
  welch <- welch_two(adjusted[!treated], adjusted[treated], 0.95)
  total <- welch$se^2 + attr(adjusted, "slope_variance")
  ls <- summary(stats::lm(y ~ treated + x))
  expect_gt(attr(adjusted, "slope_variance"), 0)
  expect_equal(total, ls$coefficients[2, 2]^2, tolerance = 0.1)
  # The same with a slope per arm: the arm regressions' variances.
  adjusted <- cuped_outcome(y, matrix(x), treated)
  expect_gt(attr(adjusted, "slope_variance"), 0)
})

test_that("fits whose arms share slopes are compared with shared slopes", {
  skip_on_cran()
  withr::local_seed(4)
  d <- data.frame(g = rep(c("a", "b"), each = 8), x = stats::rnorm(16))
  d$y <- 1 + 0.5 * (d$g == "b") + 0.8 * d$x + stats::rnorm(16)
  fit <- best_fit(d, y, g,
    reference = "a", covariates = x, family = "mean", seed = 1
  ) |>
    suppressMessages() |>
    suppressWarnings()
  rows <- suppressMessages(best_frequentist(fit, data = d))
  expect_true("Regression, shared slopes (HC2)" %in% rows$method)
  expect_false("Lin regression (HC2)" %in% rows$method)
  checks <- suppressMessages(best_check(fit, data = d))
  agreement <- checks[checks$check == "frequentist_agreement", ]
  expect_match(agreement$detail, "Regression, shared slopes \\(HC2\\) ")
  expect_false(anyNA(agreement$value))
})

test_that("TOST finds equivalence only when the interval sits in the ROPE", {
  inside <- list(
    estimate = 0, se = 0.1, df = 100, lower = -0.2, upper = 0.2,
    p_value = 1
  )
  wide <- list(
    estimate = 0, se = 1, df = 100, lower = -2, upper = 2,
    p_value = 1
  )
  expect_lt(with_tost(inside, "m", "c", c(-0.5, 0.5))$p_equivalence, 0.05)
  expect_gt(with_tost(wide, "m", "c", c(-0.5, 0.5))$p_equivalence, 0.05)
  expect_true(is.na(with_tost(wide, "m", "c", NULL)$p_equivalence))
})

test_that("best_frequentist() lays the results next to the posterior", {
  fit <- local_example_fit()
  f <- best_frequentist(fit, smart_drug)
  expect_s3_class(f, "best2_frequentist")
  expect_equal(f$method, c("Welch t", "Yuen trimmed"))
  bayes <- attr(f, "bayesian")
  expect_equal(nrow(bayes), 1)
  expect_output(print(f), "not independent confirmation")
  expect_output(print(f), "95% HDI")
  # All rows share the decimals of the narrowest interval.
  half <- c(bayes$upper - bayes$lower, f$upper - f$lower) / 2
  digits <- max(0, 1 - floor(log10(min(half))))
  text <- grep("(CI|HDI) +-?[0-9]", capture.output(print(f)), value = TRUE)
  estimate <- sub("^.*  +(-?[0-9,.]+)  \\[.*$", "\\1", text)
  decimals <- nchar(sub("^[^.]*\\.?", "", estimate))
  expect_equal(decimals, rep(digits, 3))
  expect_error(best_frequentist(fit), class = "best2_error_bad_argument")
  expect_error(best_frequentist(fit, smart_drug, trim = 0.5),
    class = "best2_error_bad_argument"
  )
})

test_that("every kind of fit gets its frequentist counterpart", {
  skip_on_cran()
  methods <- list(
    binomial = "Two proportions", lognormal = "Welch t",
    # "Welch t" and "Yuen trimmed", the names of tests of two samples, until
    # 0.3.2 (issue 30).
    one_group = c("One-sample t", "Trimmed t"),
    covariates = c(
      "Welch t", "Yuen trimmed", "Lin regression (HC2)",
      "Yuen trimmed, CUPED"
    )
  )
  for (kind in names(methods)) {
    fit <- local_kind_fit(kind)
    data <- fit_cache[[paste0("data_", kind)]]
    f <- best_frequentist(fit, data)
    expect_equal(f$method, methods[[kind]], label = kind)
  }
})

test_that("the CUPED outcome keeps the mean and removes explained variance", {
  # Deng et al. (2013): adjusting for a covariate with correlation rho
  # leaves 1 - rho^2 of the variance.
  withr::local_seed(4)
  x <- stats::rnorm(5000)
  y <- 2 + 0.8 * x + stats::rnorm(5000, 0, 0.6)
  adjusted <- cuped_outcome(y, matrix(x))
  expect_equal(mean(adjusted), mean(y))
  rho <- stats::cor(x, y)
  expect_equal(stats::var(adjusted), (1 - rho^2) * stats::var(y),
    tolerance = 1e-8
  )
})

test_that("the CUPED outcome with arm slopes gives Lin's estimate", {
  # Lin (2013, sec. 4.2): the difference of means adjusted with each arm's
  # slopes, centred at the overall mean, is the coefficient of the treatment
  # in the interacted regression.
  withr::local_seed(5)
  n <- 400
  treated <- seq_len(n) <= 40
  x <- matrix(stats::rnorm(n * 2), ncol = 2)
  y <- 1 + x %*% c(0.5, -0.3) + treated * (0.4 + 1.5 * x[, 1]) +
    stats::rnorm(n)
  y <- drop(y)
  adjusted <- cuped_outcome(y, x, treated)
  lin <- lin_regression(y, treated, x, 0.95)
  expect_equal(
    mean(adjusted[treated]) - mean(adjusted[!treated]),
    lin$estimate,
    tolerance = 1e-10
  )
})

test_that("arm slopes beat a pooled slope with unequal arms", {
  # Lin (2013, sec. 4.2, remark v): with 90% of rows in one arm and a
  # treatment that changes the slope, one pooled slope can be worse than no
  # adjustment, while arm slopes are not.
  withr::local_seed(6)
  runs <- replicate(300, {
    n <- 500
    treated <- seq_len(n) <= 50
    x <- stats::rnorm(n)
    y <- x * ifelse(treated, -2, 1) + stats::rnorm(n, 0, 0.5)
    pooled <- cuped_outcome(y, matrix(x))
    arms <- cuped_outcome(y, matrix(x), treated)
    c(
      raw = mean(y[treated]) - mean(y[!treated]),
      pooled = mean(pooled[treated]) - mean(pooled[!treated]),
      arms = mean(arms[treated]) - mean(arms[!treated])
    )
  })
  spread <- apply(runs, 1, stats::sd)
  expect_lt(spread[["arms"]], spread[["raw"]])
  expect_lt(spread[["arms"]], spread[["pooled"]])
})

test_that("with three arms, covariates are centred over all arms", {
  # Zhang et al. (2026, sec. 6): centring at the mean of the two compared
  # arms, with the usual variance, inflates false positives when the slopes
  # differ. In this population with no effect, local centring gave 26%
  # false positives at the 5% level and the mean over all arms 2.5%.
  withr::local_seed(11)
  m <- 600
  z <- stats::rnorm(m)
  w0 <- z + stats::rnorm(m, 0, 0.5)
  w1 <- -z + stats::rnorm(m, 0, 0.5)
  w1 <- w1 - mean(w1) + mean(w0)
  w2 <- 3 * z + stats::rnorm(m, 0, 0.5)
  rejects <- replicate(300, {
    a <- sample(rep(0:2, times = c(150, 150, 300)))
    w <- ifelse(a == 0, w0, ifelse(a == 1, w1, w2))
    keep <- a %in% c(0, 1)
    full <- lin_regression(
      w[keep], a[keep] == 1, matrix(z[keep]), 0.95,
      centre = mean(z)
    )
    local <- lin_regression(w[keep], a[keep] == 1, matrix(z[keep]), 0.95)
    c(
      full = full$lower > 0 || full$upper < 0,
      local = local$lower > 0 || local$upper < 0
    )
  })
  expect_lt(mean(rejects["full", ]), 0.06)
  expect_gt(mean(rejects["local", ]), 0.12)
})

test_that("the classical contrast passes the mean over all arms", {
  withr::local_seed(12)
  data <- data.frame(
    g = rep(c("a", "b", "c"), times = c(100, 100, 200)),
    x = c(stats::rnorm(200), stats::rnorm(200, 2))
  )
  data$y <- data$x * ifelse(data$g == "b", -1, 1) + stats::rnorm(400)
  fit <- list(
    arms = tibble::tibble(name = c("a", "b", "c")),
    names = list(outcome = "y", group = "g", covariates = "x")
  )
  rows <- frequentist_contrast(fit, data, 1, "b - a", NULL, 0.2, 0.95,
    family = "student"
  )
  keep <- data$g %in% c("a", "b")
  expected <- lin_regression(
    data$y[keep], data$g[keep] == "b", as.matrix(data$x[keep]), 0.95,
    centre = mean(data$x)
  )
  lin <- rows[rows$method == "Lin regression (HC2)", ]
  expect_equal(lin$estimate, expected$estimate)
})

test_that("an arm too small for its own slopes uses the pooled ones", {
  x <- matrix(c(1, 2, 3, 4, 5, 6, 7))
  y <- c(1, 2, 3, 4, 5, 6, 10)
  treated <- c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE)
  expect_equal(
    cuped_outcome(y, x, treated)[7],
    cuped_outcome(y, x)[7]
  )
})

test_that("p-values print with their label", {
  expect_equal(format_p(0.0001, "p"), "p < 0.001")
  expect_equal(format_p(0.0432, "TOST p"), "TOST p = 0.043")
  expect_equal(format_p(NA, "p"), "p = NA")
})

test_that("the classical decision follows the ROPE like best_decide()", {
  rows <- tibble::tibble(
    estimate = c(2, -2, 0, 0.3), se = 0.2, df = 100,
    p_equivalence = c(1, 1, 0.001, 0.4)
  )
  expect_equal(
    classical_decision(rows, c(-0.5, 0.5), 0.05, "higher"),
    c("better", "worse", "equivalent", "undecided")
  )
  expect_equal(
    classical_decision(rows, c(-0.5, 0.5), 0.05, "lower"),
    c("worse", "better", "equivalent", "undecided")
  )
  expect_true(all(is.na(classical_decision(rows, NULL, 0.05, "higher"))))
})

test_that("frequentist results carry both decisions and the TOST note", {
  fit <- local_example_fit()
  f <- best_frequentist(fit, smart_drug)
  outcomes <- c("better", "worse", "equivalent", "undecided")
  expect_true(all(f$decision %in% outcomes))
  expect_true("decision" %in% names(attr(f, "bayesian")))
  expect_output(print(f), "90% CI lies inside the ROPE")
})

test_that("very small arms bring a note about Yuen's approximation", {
  fit <- new_test_fit(rope = 1)
  fit$arms$n <- c(6L, 6L)
  data <- data.frame(g = rep(c("a", "b"), each = 6), y = stats::rnorm(12))
  expect_message(best_frequentist(fit, data),
    class = "best2_message_small_yuen"
  )
})

# Until 0.3.2 the interval of the regression used the residual degrees of
# freedom, and with 10 rows against 100 it covered 92% (issue 33).
test_that("a spread for each arm is that of two regressions apart", {
  withr::local_seed(4)
  treated <- rep(c(FALSE, TRUE), c(9, 30))
  x <- matrix(stats::rnorm(78), 39)
  y <- x[, 1] - x[, 2] + stats::rnorm(39, sd = ifelse(treated, 3, 1))
  ours <- lin_regression(y, treated, x, 0.95, arm_spread = TRUE)
  # The mean of each arm where the covariates have their overall means.
  centred <- data.frame(y, x = I(sweep(x, 2, colMeans(x))))
  middle <- data.frame(x = I(matrix(0, 1, 2)))
  arms <- lapply(c(FALSE, TRUE), function(arm) {
    stats::predict(stats::lm(y ~ x, centred[treated == arm, ]), middle,
      se.fit = TRUE
    )
  })
  variance <- vapply(arms, \(a) a$se.fit^2, numeric(1))
  expect_equal(ours$estimate, unname(arms[[2]]$fit - arms[[1]]$fit))
  expect_equal(ours$se, sqrt(sum(variance)))
  expect_equal(ours$df, sum(variance)^2 / sum(variance^2 / c(6, 27)))
  # Without covariates it is Welch's test.
  none <- lin_regression(y, treated, x[, 0], 0.95, arm_spread = TRUE)
  expect_equal(none, welch_two(y[!treated], y[treated], 0.95))
})

test_that("a small arm leaves the regression few degrees of freedom", {
  withr::local_seed(6)
  n <- c(7, 70)
  treated <- rep(c(FALSE, TRUE), n)
  y <- stats::rnorm(77)
  none <- lin_regression(y, treated, matrix(0, 77, 0), 0.95)
  welch <- welch_two(y[!treated], y[treated], 0.95)
  expect_equal(none$estimate, welch$estimate)
  expect_equal(none$se, welch$se)
  # Welch's degrees of freedom with two equal variances.
  expect_equal(none$df, sum(1 / n)^2 / sum(1 / (n^2 * (n - 1))))
  expect_lt(none$df, 8)

  covered <- replicate(400, {
    x <- matrix(stats::rnorm(77))
    y <- drop(x) + stats::rnorm(77)
    ours <- lin_regression(y, treated, x, 0.95)
    ours$lower < 0 && ours$upper > 0
  })
  # 95% give or take 4 standard errors of 400 intervals.
  expect_gt(mean(covered), 0.95 - 4 * sqrt(0.95 * 0.05 / 400))
})
