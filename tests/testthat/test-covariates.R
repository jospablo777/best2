# `extra`: visits that the new arm made on top, before the test.
shop <- function(n = 300, seed = 3, extra = 0.4) {
  withr::with_seed(seed, {
    arm <- rep(c("old", "new"), each = n)
    d <- data.frame(arm = factor(arm, levels = c("old", "new")))
    d$visits <- stats::rpois(2 * n, 8) + stats::rbinom(2 * n, 1, extra) *
      (arm == "new")
    d$device <- sample(
      c("phone", "desktop", "tablet"), 2 * n, TRUE, c(0.6, 0.3, 0.1)
    )
    d$spent <- 20 + 1.5 * d$visits + (arm == "new") +
      c(phone = 0, desktop = 4, tablet = 2)[d$device] +
      stats::rnorm(2 * n, 0, 3)
    d
  })
}

fit_shop <- function(data = shop(), covariates = c("visits", "device"), ...) {
  suppressMessages(suppressWarnings(best_fit(
    data, spent, arm,
    covariates = tidyselect::all_of(covariates), seed = 1,
    sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000), ...
  )))
}

test_that("a category becomes one column per level except the most common", {
  d <- shop()
  x <- build_covariates(d, c("visits", "device"))
  expect_equal(colnames(x), c("visits", "device_desktop", "device_tablet"))
  expect_equal(x[, "device_tablet"], as.numeric(d$device == "tablet"),
    ignore_attr = TRUE
  )
  expect_equal(attr(x, "levels"), list(device = c("desktop", "tablet")))
  d$device[1:3] <- NA
  expect_true("device_missing" %in% colnames(build_covariates(d, "device")))
})

test_that("a fit with categories agrees with least squares", {
  d <- shop()
  fit <- fit_shop(d)
  x <- scale(stats::model.matrix(~ visits + device, d)[, -1], scale = FALSE)
  treated <- d$arm == "new"
  ols <- stats::lm(d$spent ~ treated * x)
  estimate <- stats::coef(summary(ols))["treatedTRUE", ]
  difference <- fit$draws$difference
  expect_lt(
    abs(mean(difference) - estimate[["Estimate"]]),
    0.3 * estimate[["Std. Error"]]
  )
  expect_equal(stats::sd(difference), estimate[["Std. Error"]],
    tolerance = 0.15
  )
})

test_that("names with spaces work in every step", {
  d <- shop()
  names(d)[2] <- "visits before"
  fit <- fit_shop(d, c("visits before", "device"))
  same <- fit_shop()
  expect_equal(mean(fit$draws$difference), mean(same$draws$difference),
    tolerance = 0.02
  )
  expect_equal(dim(posterior_epred(fit, d[1:4, ])), c(2000, 4))
  expect_s3_class(suppressWarnings(best_check(fit, d)), "best2_check")
})

test_that("new rows take the categories and means of the fit", {
  d <- shop()
  d$visits[c(2, 9)] <- NA
  fit <- fit_shop(d, missing_covariate = "indicator")
  new <- data.frame(
    arm = "old", visits = c(NA, 30), device = c("tablet", "phone")
  )
  together <- suppressMessages(posterior_epred(fit, new))
  alone <- suppressMessages(posterior_epred(fit, new[1, ]))
  expect_false(anyNA(alone))
  expect_equal(together[, 1], alone[, 1])
})

test_that("covariates that can't be used are explained", {
  d <- shop()
  d$id <- paste0("user", seq_len(nrow(d)))
  d$one <- "same"
  d$day <- as.Date("2026-01-01")
  bad <- "best2_error_covariate"
  expect_error(best_fit(d, spent, arm, covariates = id), "600 categories",
    class = bad
  )
  expect_error(best_fit(d, spent, arm, covariates = one), class = bad)
  expect_error(best_fit(d, spent, arm, covariates = day), "days since",
    class = bad
  )
})

test_that("the parts of the adjustment add up to the move", {
  d <- shop()
  fit <- fit_shop(d)
  parts <- adjustment_parts(fit, 1)
  expect_equal(parts$covariate, fit$covariates$names)
  # With a normal model the identity is exact; the t model weighs the tails.
  means <- tapply(d$spent, d$arm, mean)
  adjusted <- means[["new"]] - means[["old"]] + sum(parts$change)
  expect_equal(adjusted, mean(fit$draws$difference), tolerance = 0.05)
  # The new arm had more visits, which the adjustment takes away.
  expect_lt(parts$change[parts$covariate == "visits"], 0)
  # The same for large data, where the slopes come from least squares.
  large <- shop(n = 1200)
  fit <- fit_shop(large)
  expect_equal(fit$covariates$method, "two_stage")
  means <- tapply(large$spent, large$arm, mean)
  adjusted <- means[["new"]] - means[["old"]] +
    sum(adjustment_parts(fit, 1)$change)
  expect_equal(adjusted, mean(fit$draws$difference), tolerance = 0.05)
})

test_that("an adjustment that tells another story gets a warning", {
  d <- shop(extra = 0)
  fit <- fit_shop(d)
  row <- check_adjustment(fit)
  expect_equal(row$status, "ok")
  # A covariate that the treatment itself moved takes the effect away.
  d$clicks <- d$spent + stats::rnorm(nrow(d), 0, 0.5) +
    4 * (d$arm == "new")
  fit <- fit_shop(d, "clicks")
  row <- check_adjustment(fit)
  expect_equal(row$status, "warning")
  expect_match(row$detail, "mostly because of clicks")
  expect_null(check_adjustment(local_example_fit()))
})

test_that("the adjustment chart goes from the raw to the adjusted estimate", {
  fit <- fit_shop()
  context <- chart_context(fit, "difference", NULL, 1, resolve_style("modern"))
  data <- compute_adjustment(context)
  last <- data$parts$to[nrow(data$parts)]
  expect_equal(last, stats::median(fit$draws$difference), tolerance = 0.05)
  expect_equal(data$points$median[1], stats::median(fit$unadjusted[[1]]))
  plot <- autoplot(fit, "adjustment")
  expect_match(plot$labels$title, "Adjustment moves the estimate")
  expect_no_error(ggplot2::ggplot_build(plot))
  expect_error(
    autoplot(local_example_fit(), "adjustment"),
    class = "best2_error_unsupported"
  )
})

# Two arms of `n` units with slopes of 0 and 2 on one covariate. The effect on
# the population is 0; on the units of the test it is twice their mean of x.
different_slopes <- function(n) {
  x <- stats::rnorm(2 * n)
  g <- rep(c("a", "b"), each = n)
  data.frame(g, x, y = ifelse(g == "a", 0, 2) * x + stats::rnorm(2 * n))
}

test_that("the adjusted effect is the one on the population", {
  skip_on_cran()
  for (n in c(200, 1500)) {
    data <- withr::with_seed(3, different_slopes(n))
    fit <- suppressMessages(suppressWarnings(
      best_fit(data, y, g, reference = "a", covariates = x, seed = 1)
    ))
    # Residual variance of each arm and 2^2 times the variance of the mean of
    # x over the 2 n units (Lin, 2013, p. 307).
    theory <- sqrt(2 / n + 4 / (2 * n))
    expect_equal(stats::sd(fit$draws$difference), theory, tolerance = 0.06)
    expect_equal(
      fit$draws$mu_treatment - fit$draws$mu_reference, fit$draws$difference
    )
  }
})

test_that("the population adds nothing when the slopes are equal", {
  skip_on_cran()
  data <- withr::with_seed(4, {
    x <- stats::rnorm(400)
    data.frame(g = rep(c("a", "b"), 200), x, y = x + stats::rnorm(400))
  })
  fit <- suppressMessages(suppressWarnings(
    best_fit(data, y, g, reference = "a", covariates = x, seed = 1)
  ))
  expect_equal(stats::sd(fit$draws$difference), 0.1, tolerance = 0.06)
})

test_that("predictions for a row use its own covariates", {
  skip_on_cran()
  data <- withr::with_seed(5, different_slopes(100))
  fit <- suppressMessages(suppressWarnings(
    best_fit(data, y, g, reference = "a", covariates = x, seed = 1)
  ))
  at_means <- fit
  at_means$draws$mu_reference <- sample_centers(fit, 1)
  at_means$draws$mu_treatment <- sample_centers(fit, 2)
  at_means$covariates$shift <- NULL
  expect_equal(posterior_epred(fit, data), posterior_epred(at_means, data))
  expect_equal(log_lik(fit, data), log_lik(at_means, data))
})

test_that("a prior of the user acts on the effect in the population", {
  skip_on_cran()
  # The slopes are 0 and 2, so half of the variance of the difference comes
  # from the sampling of x. That half used to enter after the prior, and the
  # posterior was up to nine times wider than a narrow prior.
  for (n in c(200, 1500)) {
    data <- withr::with_seed(3, different_slopes(n))
    fit_with <- function(priors) {
      suppressMessages(suppressWarnings(best_fit(
        data, y, g,
        reference = "a", covariates = x, seed = 1, priors = priors
      )))
    }
    rows <- 2 / n + 4 / (2 * n)
    estimate <- mean(fit_with(best_priors())$draws$difference)
    for (width in c(0.1, 1) * sqrt(rows)) {
      fit <- fit_with(best_priors(effect = prior_normal(0, width)))
      precision <- 1 / width^2 + 1 / rows
      expect_equal(
        stats::sd(fit$draws$difference) * sqrt(precision), 1,
        tolerance = 0.06
      )
      # In posterior SDs, where a mean of the draws has an error of 0.02.
      gap <- mean(fit$draws$difference) - estimate / rows / precision
      expect_lt(abs(gap) * sqrt(precision), 0.1)
      expect_equal(
        fit$draws$mu_treatment - fit$draws$mu_reference, fit$draws$difference
      )
    }
    # The mean of the treated arm keeps the part that comes from x.
    expect_equal(
      stats::sd(fit$draws$mu_treatment) / stats::sd(sample_centers(fit, 2)),
      sqrt((1 / n + 4 / (2 * n)) * n),
      tolerance = 0.25
    )
  }
})

test_that("predictions of a fit with a prior use the covariates of the row", {
  skip_on_cran()
  data <- withr::with_seed(5, different_slopes(100))
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", covariates = x, seed = 1,
    priors = best_priors(effect = prior_normal(0, 0.05))
  )))
  at_means <- fit
  at_means$draws$mu_reference <- sample_centers(fit, 1)
  at_means$draws$mu_treatment <- sample_centers(fit, 2)
  at_means$covariates$moved <- NULL
  expect_equal(posterior_epred(fit, data), posterior_epred(at_means, data))
  expect_equal(log_lik(fit, data), log_lik(at_means, data))
})

test_that("the default prior typed by hand gives the same predictions", {
  skip_on_cran()
  # With skewed values the moves of the centers in the model hold two errors,
  # and the predictions take only the one of the covariates out. Fits of many
  # rows have the errors of the slopes in them too.
  for (n in c(150, 1100)) {
    data <- withr::with_seed(5, {
      x <- stats::rnorm(2 * n)
      g <- rep(c("a", "b"), each = n)
      data.frame(g, x, y = (g == "b") * x + stats::rgamma(2 * n, 0.5))
    })
    fit <- function(effect) {
      suppressMessages(suppressWarnings(best_fit(
        data, y, g,
        reference = "a", covariates = x, seed = 1,
        priors = best_priors(effect = effect)
      )))
    }
    free <- fit(NULL)
    expect_gt(free$stretch, 1.1)
    prior <- fit_effect_prior(free)
    typed <- fit(prior_normal(prior$mean, prior$sd))
    new <- data.frame(g = rep(c("a", "b"), each = 3), x = c(-2, 0, 3))
    a <- posterior_epred(free, new)
    b <- posterior_epred(typed, new)
    spread <- apply(a, 2, stats::sd)
    expect_equal(apply(b, 2, stats::sd) / spread, rep(1, 6), tolerance = 0.08)
    expect_lt(max(abs(colMeans(a) - colMeans(b)) / spread), 0.15)
    joint <- function(fit) {
      stats::cor(fit$draws$mu_treatment, fit$draws$b_x_treatment)
    }
    expect_lt(abs(joint(typed) - joint(free)), 0.1)
  }
})

test_that("the population shift has the covariance of a sample mean", {
  s <- matrix(c(4, 1, 1, 1), 2, dimnames = list(NULL, c("p", "q")))
  shift <- population_shift(s, 50, 1000)
  expect_equal(colMeans(shift), c(p = 0, q = 0))
  expect_equal(stats::cov(shift), s / 50, ignore_attr = TRUE)
  # A covariate that repeats another one leaves a covariance of rank 1.
  repeated <- matrix(1, 2, 2)
  expect_equal(
    stats::cov(population_shift(repeated, 10, 500)), repeated / 10,
    ignore_attr = TRUE
  )
})

test_that("arms with few rows per covariate share their slopes", {
  skip_on_cran()
  withr::local_seed(8)
  n <- 16
  x <- matrix(stats::rnorm(2 * n * 4), 2 * n, 4)
  d <- data.frame(
    g = rep(c("a", "b"), each = n), y = drop(x %*% rep(0.5, 4)) + 1,
    x
  )
  d$y <- d$y + stats::rnorm(2 * n)
  warnings <- character()
  fit <- withCallingHandlers(
    suppressMessages(best_fit(d, y, g,
      reference = "a", covariates = starts_with("X"), seed = 1,
      sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
    )),
    warning = function(w) {
      warnings <<- c(warnings, class(w)[1])
      invokeRestart("muffleWarning")
    }
  )
  expect_true("best2_warning_few_rows_per_covariate" %in% warnings)
  expect_true(fit$covariates$common)
  expect_equal(fit$draws$b_X1_reference, fit$draws$b_X1_treatment)
  text <- paste(format(suppressMessages(best_report(fit))), collapse = " ")
  expect_match(gsub("\\\\s+", " ", text), "shared by the arms")
})
