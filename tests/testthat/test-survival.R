retention_data <- function(n = 2000, means = c(32, 40), follow = c(10, 60),
                           seed = 3) {
  withr::with_seed(seed, {
    users <- data.frame(
      arm = factor(rep(c("old", "new"), each = n), levels = c("old", "new"))
    )
    churn <- stats::rexp(2 * n, rate = 1 / means[as.integer(users$arm)])
    followed <- stats::runif(2 * n, follow[1], follow[2])
    users$days <- pmin(churn, followed)
    users$churned <- churn <= followed
    users
  })
}

# Restricted mean of an exponential time with mean m up to h.
exponential_rmst <- function(m, h) m * (1 - exp(-h / m))

survival_fit_cache <- new.env()

local_survival_fit <- function() {
  if (is.null(survival_fit_cache$fit)) {
    survival_fit_cache$fit <- best_fit(retention_data(), days, arm,
      family = "survival", event = churned, horizon = 30, rope = 0.5,
      seed = 1
    )
  }
  survival_fit_cache$fit
}

# A small test with tied times, censoring and an arm without late events.
small_times <- data.frame(
  time = c(2, 3, 3, 5, 8, 9, 12, 1, 4, 4, 6, 10, 12, 12),
  event = c(1, 1, 0, 1, 0, 1, 0, 0, 1, 1, 0, 1, 0, 0) == 1,
  arm = rep(1:2, each = 7)
)

test_that("the steps follow the Kaplan-Meier curve of each arm", {
  with(small_times, {
    curve <- survival_model(time, event, arm, 12, 2)
    expect_equal(curve$end, c(2, 3, 4, 5, 9, 10))
    for (k in 1:2) {
      steps <- curve$arms[[k]]
      exact <- list(step = matrix(steps$share, 1), tail = NA)
      expect_equal(
        survival_summaries(exact, curve, k)$rmst,
        km_rmst(time[arm == k], event[arm == k], 12)
      )
    }
  })
})

test_that("restricted means and second moments match integration", {
  data <- withr::with_seed(2, data.frame(
    time = pmin(stats::rweibull(900, 2, 20), stats::runif(900, 5, 40), 30),
    arm = rep(1:2, 450)
  ))
  data$event <- withr::with_seed(3, stats::runif(900) < 0.8) & data$time < 30
  for (groups in c(1000, 60)) {
    curve <- survival_model(data$time, data$event, data$arm, 30, 2,
      groups = groups
    )
    expect_equal(curve$grouped, groups == 60)
    own <- data$arm == 1
    steps <- curve$arms[[1]]
    draws <- list(step = matrix(steps$share, 1), tail = NA)
    summaries <- survival_summaries(draws, curve, 1)
    # The steps at their posterior mode give back the Kaplan-Meier curve,
    # whose area and second moment are sums over its steps.
    times <- sort(unique(data$time[own & data$event]))
    left <- c(1, cumprod(1 - vapply(times, function(t) {
      sum(data$time[own] == t & data$event[own]) / sum(data$time[own] >= t)
    }, numeric(1))))
    edges <- c(0, times, 30)
    area <- sum(left * diff(edges))
    moment <- sum(left * diff(edges^2))
    expect_equal(summaries$rmst, area, tolerance = 1e-10)
    expect_equal(summaries$sd, sqrt(moment - area^2), tolerance = 1e-10)
    expect_equal(summaries$survival, left[length(left)], tolerance = 1e-10)
  }
})

test_that("the draws are those of the beta process", {
  with(small_times, {
    curve <- survival_model(time, event, arm, 12, 2)
    sampler <- best_sampler(iter = 11000, warmup = 1000, chains = 4)
    steps <- survival_draws(curve, sampler, seed = 1, prior_only = FALSE)
    # At time 3 arm 1 has 6 units at risk and 1 event; pooled, 12 and 1.
    share <- 1 / 12
    expect_equal(mean(steps[[1]]$step[, 2]), (share / 2 + 1) / (1 / 2 + 6),
      tolerance = 0.01
    )
    prior <- survival_draws(curve, sampler, seed = 1, prior_only = TRUE)
    expect_equal(mean(prior[[1]]$step[, 2]), share, tolerance = 0.05)
  })
})

test_that("a hazard that rises does not bias the restricted mean", {
  skip_on_cran()
  # Weibull times with shape 4: with a constant hazard over 20 pieces the
  # arm means were 5 standard errors too high at this size.
  n <- 5000
  data <- withr::with_seed(6, data.frame(
    arm = rep(c("a", "b"), each = n),
    time = c(stats::rweibull(n, 4, 40), stats::rweibull(n, 4, 46))
  ))
  fit <- best_fit(data, time, arm,
    reference = "a", family = "survival", horizon = 30, seed = 1
  )
  truth <- vapply(c(40, 46), function(scale) {
    stats::integrate(function(t) exp(-(t / scale)^4), 0, 30)$value
  }, numeric(1))
  for (j in 1:2) {
    draws <- fit$draws[[c("mu_reference", "mu_treatment")[j]]]
    expect_lt(abs(mean(draws) - truth[j]) / stats::sd(draws), 3)
    # The posterior mean is the mean of the restricted times: no censoring.
    restricted <- pmin(data$time[data$arm == c("a", "b")[j]], 30)
    expect_equal(mean(draws), mean(restricted),
      tolerance = 0.2 * stats::sd(draws) / mean(restricted)
    )
    expect_equal(
      stats::sd(draws), stats::sd(restricted) / sqrt(n),
      tolerance = 0.05
    )
  }
})

test_that("a horizon past the last unit seen gives a warning", {
  users <- retention_data(n = 200, follow = c(5, 20))
  expect_warning(
    fit <- best_fit(users, days, arm,
      family = "survival", event = churned, horizon = 30, seed = 1
    ),
    class = "best2_warning_horizon"
  )
  expect_true(all(fit$draws$mu_reference < 30))
  expect_no_warning(best_fit(users, days, arm,
    family = "survival", event = churned, horizon = 15, seed = 1
  ))
})

test_that("the Kaplan-Meier restricted mean is the mean without censoring", {
  time <- withr::with_seed(1, stats::rexp(500, 1 / 20))
  expect_equal(km_rmst(time, rep(TRUE, 500), 30), mean(pmin(time, 30)))
})

test_that("the survival family recovers restricted means", {
  skip_on_cran()
  fit <- local_survival_fit()
  expect_equal(fit$family, "survival")
  expect_true(fit$diagnostics$converged)
  truth <- exponential_rmst(40, 30) - exponential_rmst(32, 30)
  limits <- stats::quantile(fit$draws$difference, c(0.005, 0.995))
  expect_true(limits[1] < truth && truth < limits[2])
  expect_equal(stats::median(fit$draws$survival_reference), exp(-30 / 32),
    tolerance = 0.05
  )
  expect_equal(
    fit$draws$survival_difference,
    fit$draws$survival_treatment - fit$draws$survival_reference
  )
  users <- retention_data()
  checks <- best_check(fit, users)
  expect_equal(checks$status[checks$check == "frequentist_agreement"], "ok")
  expect_equal(checks$status[checks$check == "censoring"], "ok")
  classical <- best_frequentist(fit, users)
  expect_true("Kaplan-Meier RMST" %in% classical$method)
})

test_that("log_lik() of the data matches the stored draws", {
  skip_on_cran()
  fit <- local_survival_fit()
  users <- retention_data()
  pointwise <- log_lik(fit, users)
  kept <- unique(round(seq(1, posterior::ndraws(fit$draws), length.out = 1000)))
  expect_equal(rowSums(pointwise), fit$draws$log_lik[kept], tolerance = 1e-8)
})

test_that("predictions are times cut at the horizon", {
  skip_on_cran()
  fit <- local_survival_fit()
  users <- retention_data()[c(1, 2, 2001), ]
  yrep <- withr::with_seed(2, posterior_predict(fit, users, ndraws = 400))
  expect_equal(dim(yrep), c(400, 3))
  expect_true(all(yrep >= 0 & yrep <= 30))
  # The mean of simulated restricted times is the restricted mean.
  expect_equal(mean(yrep[, 1]), stats::median(fit$draws$mu_reference),
    tolerance = 0.05
  )
  expected <- posterior_epred(fit, users, ndraws = 10)
  expect_equal(expected[, 1], expected[, 2])
})

test_that("censoring that differs between arms is flagged", {
  skip_on_cran()
  users <- retention_data(n = 1500)
  new <- users$arm == "new"
  # Half of the new arm's units are lost early, whatever their churn.
  lost <- new & withr::with_seed(4, stats::runif(nrow(users))) < 0.5
  users$days[lost] <- pmin(users$days[lost], 5)
  users$churned[lost] <- FALSE
  fit <- best_fit(users, days, arm,
    family = "survival", event = churned, horizon = 30, seed = 1
  )
  checks <- best_check(fit)
  expect_equal(checks$status[checks$check == "censoring"], "warning")
})

test_that("survival fits report effects, charts and their limits", {
  skip_on_cran()
  fit <- local_survival_fit()
  effects <- best_effects(fit)
  expect_true("survival_difference" %in% effects$metric)
  expect_true(is.na(effects$median[effects$metric == "superiority"]))
  expect_s3_class(autoplot(fit, type = "survival"), "ggplot")
  expect_s3_class(autoplot(fit, metric = "survival_difference"), "ggplot")
  expect_error(best_bayes_factor(fit), class = "best2_error_bad_argument")
  expect_error(
    best_sensitivity(fit, retention_data(), method = "refit"),
    class = "best2_error_unsupported"
  )
  report <- gsub("\n", " ", format(best_report(fit)))
  expect_true(any(grepl("Royston & Parmar", report, fixed = TRUE)))
  expect_true(any(grepl("exact draws", report, fixed = TRUE)))
  footer <- format_footer(fit)
  expect_match(footer, "Survival curves of any shape", fixed = TRUE)
  assumptions <- best_assumptions(fit)
  expect_true(any(grepl("Censoring", assumptions$assumption)))
})

test_that("three arms index survival at the horizon", {
  skip_on_cran()
  users <- retention_data(n = 600)
  users$arm <- factor(rep(c("a", "b", "c"), length.out = nrow(users)))
  fit <- best_fit(users, days, arm,
    family = "survival", event = churned, horizon = 30, seed = 1
  )
  wanted <- c("survival[3]", "survival_difference[2]", "difference[2]")
  expect_true(all(wanted %in% posterior::variables(fit$draws)))
})

test_that("survival inputs are checked", {
  users <- retention_data(n = 50)
  expect_error(
    best_fit(users, days, arm, family = "survival", event = churned),
    class = "best2_error_bad_argument"
  )
  bad <- users
  bad$days[1] <- -1
  expect_error(
    best_fit(bad, days, arm,
      family = "survival", event = churned, horizon = 30
    ),
    class = "best2_error_outcome_type"
  )
  bad <- users
  bad$churned <- 2
  expect_error(
    best_fit(bad, days, arm,
      family = "survival", event = churned, horizon = 30
    ),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_fit(users, days, arm,
      family = "survival", event = churned, horizon = 0.001
    ),
    class = "best2_error_outcome_type"
  )
  users$before <- seq_len(nrow(users))
  expect_error(
    best_fit(users, days, arm,
      family = "survival", event = churned, horizon = 30,
      covariates = before
    ),
    class = "best2_error_unsupported"
  )
  expect_error(best_fit(users, days, arm, horizon = 30),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_fit(users, days, arm,
      family = "survival", horizon = 30,
      priors = best_priors(effect = prior_normal(0, 1))
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("end labels of survival curves keep their distance and order", {
  expect_equal(spread_labels(c(0.39, 0.51), 0.05), c(0.39, 0.51))
  close <- spread_labels(c(0.46, 0.45), 0.1)
  expect_equal(abs(diff(close)), 0.1)
  expect_gt(close[1], close[2])
  expect_equal(diff(spread_labels(c(0.5, 0.5), 0.1)), 0.1)
})

test_that("reports of exact draws cite only what their text cites", {
  skip_on_cran()
  report <- format(best_report(local_survival_fit()))
  expect_false(any(grepl("Vehtari", report, fixed = TRUE)))
  expect_true(any(grepl("(Hjort, 1990)", report, fixed = TRUE)))
})

test_that("labels of the curves never touch and keep their order", {
  expect_equal(spread_labels(c(0.2, 0.8), 0.1), c(0.2, 0.8))
  expect_equal(spread_labels(c(0.5, 0.5), 0.1), c(0.45, 0.55))
  y <- c(0.52, 0.9, 0.5, 0.51)
  out <- spread_labels(y, 0.1)
  expect_equal(order(out), order(y))
  expect_true(all(diff(sort(out)) >= 0.1 - 1e-9))
  expect_equal(mean(out[-2]), mean(y[-2]))
  expect_equal(out[2], 0.9)
})

test_that("the survival chart draws more than two arms", {
  data <- best_simulate("retention",
    n = 300, lift = c(0, 0.3), arms = c("a", "b", "c"), seed = 2
  )
  fit <- suppressMessages(best_fit(data, time, arm,
    family = "survival", event = event, horizon = 30, seed = 1
  ))
  plot <- autoplot(fit, "survival", contrast = 2)
  expect_match(plot$labels$subtitle, "In grey")
  built <- ggplot2::ggplot_build(plot)
  expect_length(unique(built$data[[2]]$group), 3)
  expect_length(unique(built$data[[1]]$group), 2)
  expect_no_error(ggplot2::ggplot_build(autoplot(fit, "arms")))
})

# Until 0.3.2 the row counted the events in pieces of a hazard that the model
# lost in version 0.1.0 (issue 32).
test_that("the assumptions of a survival fit look at the end of the curves", {
  withr::local_seed(12)
  n <- 100
  time <- stats::rexp(2 * n, 0.05)
  data <- data.frame(
    arm = rep(c("a", "b"), each = n), days = pmin(time, 60), left = time < 60
  )
  row_at <- function(horizon) {
    fit <- best_fit(data, days, arm,
      reference = "a", family = "survival", event = left, horizon = horizon,
      seed = 1
    )
    rows <- best_assumptions(fit)
    expect_false(any(grepl("hazard", rows$assumption)))
    rows[grepl("followed until the horizon", rows$assumption), ]
  }
  followed <- function(horizon) {
    last <- max(data$days[data$left & data$days <= horizon])
    tapply(data$days >= last, data$arm, sum)
  }
  early <- row_at(20)
  expect_equal(early$status, "ok")
  units <- followed(20)
  expect_match(early$detail, paste0(
    "still followed ", units[["a"]], " (a), ", units[["b"]], " (b) units"
  ), fixed = TRUE)
  late <- row_at(60)
  units <- followed(60)
  expect_lt(min(units), 10)
  expect_equal(late$status, "warning")
  expect_match(late$detail, paste0(
    "half a unit, ", format_percent(0.5 / (0.5 + min(units)))
  ), fixed = TRUE)
})

test_that("prior_summary() offers no other prior, since there is none", {
  hint <- "best_prior_guide() has other choices"
  other <- capture_output(print(prior_summary(local_example_fit())))
  expect_match(other, hint, fixed = TRUE)
  shown <- capture_output(print(prior_summary(local_survival_fit())))
  expect_match(shown, "beta process")
  expect_no_match(shown, hint, fixed = TRUE)
})
