order_data <- function(n = 1500, rates = c(1.2, 1.32), size = 0.8,
                       zeros = 0) {
  withr::with_seed(7, {
    shop <- data.frame(
      arm = factor(rep(c("control", "new"), each = n),
        levels = c("control", "new")
      )
    )
    mu <- rates[as.integer(shop$arm)]
    shop$orders <- stats::rnbinom(2 * n, mu = mu, size = size)
    shop$orders[stats::runif(2 * n) < zeros] <- 0
    shop$days <- sample(1:14, 2 * n, replace = TRUE)
    shop$errors <- stats::rnbinom(2 * n, mu = 0.1 * shop$days, size = 2)
    shop$pre <- stats::rnbinom(2 * n, mu = 2, size = 1)
    shop
  })
}

count_fit_cache <- new.env()

local_count_fit <- function() {
  if (is.null(count_fit_cache$fit)) {
    count_fit_cache$fit <- best_fit(order_data(), orders, arm,
      family = "count", rope = 0.05, seed = 1
    )
  }
  count_fit_cache$fit
}

test_that("the count family compares mean counts", {
  skip_on_cran()
  shop <- order_data()
  fit <- local_count_fit()
  expect_equal(fit$family, "count")
  expect_true(fit$diagnostics$converged)
  # With one rate per arm the posterior mean of the rate sits at the arm
  # mean: the negative binomial score for the log rate is zero there.
  means <- tapply(shop$orders, shop$arm, mean)
  expect_equal(stats::median(fit$draws$mu_reference), means[["control"]],
    tolerance = 0.01
  )
  expect_equal(stats::median(fit$draws$mu_treatment), means[["new"]],
    tolerance = 0.01
  )
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  expect_true(limits[1] < 0.12 && 0.12 < limits[2])
  expect_equal(
    fit$draws$rate_ratio,
    fit$draws$mu_treatment / fit$draws$mu_reference
  )
  # The dispersion is recovered: size 0.8 in both arms.
  expect_equal(stats::median(fit$draws$phi_reference), 0.8, tolerance = 0.15)
  expect_equal(fit$arms$events, as.numeric(tapply(shop$orders, shop$arm, sum)))
})

test_that("the count likelihood matches dnbinom row by row", {
  skip_on_cran()
  shop <- order_data(400)
  fit <- best_fit(shop, errors, arm,
    family = "count", exposure = days,
    seed = 2
  )
  draws <- fit$draws
  for (i in c(1, 500, 2000)) {
    mean <- ifelse(shop$arm == "control",
      draws$mu_reference[i], draws$mu_treatment[i]
    ) * shop$days
    size <- ifelse(shop$arm == "control",
      draws$phi_reference[i], draws$phi_treatment[i]
    )
    expected <- sum(stats::dnbinom(shop$errors,
      size = size, mu = mean,
      log = TRUE
    ))
    expect_equal(draws$log_lik[i], expected, tolerance = 1e-6)
  }
  # log_lik() with the data gives the same total for each draw.
  pointwise <- log_lik(fit, shop, ndraws = 5)
  expect_equal(dim(pointwise), c(5, nrow(shop)))
  rows <- round(seq(1, posterior::ndraws(draws), length.out = 5))
  expect_equal(rowSums(pointwise), draws$log_lik[rows], tolerance = 1e-6)
})

test_that("the negative binomial cumulants match simulation", {
  m <- 1.7
  phi <- 0.9
  y <- withr::with_seed(3, stats::rnbinom(2e6, mu = m, size = phi))
  q <- m / (m + phi)
  k2 <- m + m^2 / phi
  k4 <- phi * q * (1 + 4 * q + q^2) / (1 - q)^4
  centred <- y - mean(y)
  expect_equal(stats::var(y), k2, tolerance = 0.01)
  # Fourth cumulant: fourth central moment minus three squared variances.
  expect_equal(mean(centred^4) - 3 * stats::var(y)^2, k4, tolerance = 0.05)
})

test_that("superiority and overlap of two count arms match simulation", {
  x <- list(
    difference = rep(0.4, 3), mu_reference = rep(1.2, 3),
    mu_treatment = rep(1.6, 3), phi_reference = rep(0.8, 3),
    phi_treatment = rep(2, 3)
  )
  exact <- compare_counts(x)
  withr::with_seed(4, {
    a <- stats::rnbinom(1e6, mu = 1.2, size = 0.8)
    b <- stats::rnbinom(1e6, mu = 1.6, size = 2)
  })
  simulated <- mean(b > a) + 0.5 * mean(b == a)
  expect_equal(exact$superiority[1], simulated, tolerance = 0.005)
  support <- 0:200
  overlap <- sum(pmin(
    stats::dnbinom(support, mu = 1.2, size = 0.8),
    stats::dnbinom(support, mu = 1.6, size = 2)
  ))
  expect_equal(exact$overlap[1], overlap, tolerance = 1e-8)
})

test_that("count fits report effects, checks and assumptions", {
  skip_on_cran()
  shop <- order_data()
  fit <- local_count_fit()
  effects <- best_effects(fit)
  wanted <- c("rate_ratio", "superiority", "overlap")
  expect_true(all(wanted %in% effects$metric))
  expect_false("odds_ratio" %in% effects$metric)
  checks <- best_check(fit, shop)
  expect_true(all(c("count_dispersion", "count_zeros") %in% checks$check))
  expect_true(all(checks$status[checks$check %in% c(
    "count_dispersion", "count_zeros"
  )] == "ok"))
  frequentist <- checks[checks$check == "frequentist_agreement", ]
  expect_equal(frequentist$status, "ok")
  assumptions <- best_assumptions(fit)
  expect_true(any(grepl("negative binomial", assumptions$assumption)))
  footer <- format_footer(fit)
  expect_match(footer, "1,873 events in 1,500 rows (1.25 per unit)",
    fixed = TRUE
  )
  expect_match(footer, "Negative binomial model", fixed = TRUE)
  report <- format(best_report(fit))
  expect_true(any(grepl("negative binomial", report)))
  expect_true(any(grepl("Simpson et al. \\(2017\\)", report)))
})

test_that("extra zeros are flagged by the shape checks", {
  skip_on_cran()
  shop <- order_data(n = 3000, rates = c(4, 4), size = 3, zeros = 0.4)
  fit <- best_fit(shop, orders, arm, family = "count", seed = 1)
  checks <- best_check(fit)
  flagged <- checks$status[checks$check %in% c(
    "count_zeros", "count_dispersion"
  )]
  expect_true(any(flagged == "warning"))
})

test_that("the Bayes factor of counts is on the log rate ratio", {
  skip_on_cran()
  fit <- local_count_fit()
  bf <- best_bayes_factor(fit)
  expect_equal(attr(bf, "scale"), "log rate ratio")
  expect_equal(bf$estimate, mean(log(fit$draws$rate_ratio)), tolerance = 0.05)
  expect_true(is.finite(bf$log_bf10))
})

test_that("exposure gives rates per unit of exposure", {
  skip_on_cran()
  shop <- order_data(800)
  fit <- best_fit(shop, errors, arm,
    family = "count", exposure = days,
    seed = 1
  )
  limits <- stats::quantile(fit$draws$mu_reference, c(0.005, 0.995))
  expect_true(limits[1] < 0.1 && 0.1 < limits[2])
  classical <- best_frequentist(fit, shop)
  expect_true("Delta method ratio" %in% classical$method)
  expect_error(posterior_epred(fit), class = "best2_error_bad_argument")
  expected <- posterior_epred(fit, shop[1:3, ], ndraws = 4)
  expect_equal(
    expected[, 1],
    fit$draws$mu_reference[round(seq(1, 4000, length.out = 4))] *
      shop$days[1]
  )
  yrep <- posterior_predict(fit, shop[1:3, ], ndraws = 4)
  expect_equal(dim(yrep), c(4, 3))
  expect_true(all(yrep == round(yrep) & yrep >= 0))
  checks <- best_check(fit)
  expect_equal(checks$status[checks$check == "count_shape"], "skipped")
})

test_that("counts with covariates use the linear adjustment", {
  skip_on_cran()
  shop <- order_data(600)
  expect_message(
    fit <- best_fit(shop, orders, arm,
      family = "count", covariates = pre,
      seed = 1
    ),
    class = "best2_message_linear_count"
  )
  expect_equal(fit$family %||% "student", "student")
  expect_equal(fit$names$covariates, "pre")
  expect_error(
    best_fit(shop, errors, arm,
      family = "count", covariates = pre,
      exposure = days
    ),
    class = "best2_error_unsupported"
  )
})

test_that("three count arms index the rate ratios", {
  skip_on_cran()
  shop <- order_data(300)
  shop$arm <- factor(rep(c("a", "b", "c"), length.out = nrow(shop)))
  fit <- best_fit(shop, orders, arm, family = "count", seed = 1)
  variables <- posterior::variables(fit$draws)
  wanted <- c("rate_ratio[1]", "rate_ratio[2]", "phi[3]")
  expect_true(all(wanted %in% variables))
  expect_equal(nrow(best_effects(fit, metrics = "rate_ratio")), 2)
})

test_that("count inputs are checked", {
  shop <- order_data(50)
  bad <- shop
  bad$orders[1] <- -1
  expect_error(best_fit(bad, orders, arm, family = "count"),
    class = "best2_error_outcome_type"
  )
  bad$orders[1] <- 0.5
  expect_error(best_fit(bad, orders, arm, family = "count"),
    class = "best2_error_outcome_type"
  )
  bad$orders <- 0
  expect_error(best_fit(bad, orders, arm, family = "count"),
    class = "best2_error_outcome_type"
  )
  bad$orders <- shop$orders > 0
  expect_error(best_fit(bad, orders, arm, family = "count"),
    class = "best2_error_outcome_type"
  )
  bad <- shop
  bad$days[2] <- 0
  expect_error(best_fit(bad, errors, arm, family = "count", exposure = days),
    class = "best2_error_bad_argument"
  )
  expect_error(best_fit(shop, orders, arm, exposure = days),
    class = "best2_error_bad_argument"
  )
  expect_error(best_fit(shop, orders, family = "count"),
    class = "best2_error_unsupported"
  )
  expect_error(
    best_fit(shop, orders, arm,
      family = "count",
      priors = best_priors("classic")
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("count fits sample the prior alone", {
  skip_on_cran()
  fit <- best_fit(order_data(100), orders, arm,
    family = "count", prior_only = TRUE, seed = 1
  )
  # The prior on the log rate ratio is Normal(0, 1).
  expect_equal(stats::sd(log(fit$draws$rate_ratio)), 1, tolerance = 0.1)
})

test_that("refits for sensitivity keep the family's own priors", {
  fit <- new_test_fit()
  fit$family <- "binomial"
  alternatives <- default_alternatives(fit, data.frame(y = c(0, 1)))
  expect_false(any(grepl("classic", names(alternatives))))
  expect_true("independent Beta(1, 1)" %in% names(alternatives))
  fit$family <- "count"
  alternatives <- default_alternatives(fit, data.frame(y = 1:3))
  expect_equal(alternatives[[3]]$effect$sd, 2)
})

test_that("best_sql() aggregates counts by value", {
  query <- best_sql("events", "orders", "arm", family = "count")
  expect_match(query, "GROUP BY \"arm\", \"orders\"", fixed = TRUE)
})

test_that("power for counts simulates negative binomial arms", {
  skip_on_cran()
  power <- best_power(
    n = 1500, difference = 0.3, rate = 1.2, dispersion = 0.8,
    rope = 0.05, family = "count", n_sims = 20, seed = 3
  )
  expect_s3_class(power, "best2_power")
  better <- power$probability[power$decision == "better"]
  expect_gt(better, 0.7)
  pilot <- local_count_fit()
  from_pilot <- best_power(
    n = 200, fit = pilot, rope = 0.05, n_sims = 5, seed = 3
  )
  expect_equal(sum(from_pilot$probability), 1)
  expect_error(
    best_power(n = 100, difference = 0.1, rope = 0.05, family = "count"),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_power(
      n = 100, difference = 0.1, rate = 1, rope = 0.05,
      family = "count"
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("count simulations give the planned means and variance", {
  simulate <- count_simulator(1.2, 0.3, 0.8, seed = 1)
  data <- simulate(1, 50000)
  means <- tapply(data$y, data$g, mean)
  expect_equal(as.numeric(means), c(1.2, 1.5), tolerance = 0.03)
  reference <- data$y[data$g == "reference"]
  expect_equal(stats::var(reference), 1.2 + 1.2^2 / 0.8, tolerance = 0.05)
  poisson <- count_simulator(2, 0, Inf, seed = 1)(1, 50000)
  expect_equal(stats::var(poisson$y), 2, tolerance = 0.05)
})

test_that("a count plan fixes the prior from the baseline and monitors", {
  skip_on_cran()
  shop <- order_data(600)
  baseline <- withr::with_seed(9, stats::rnbinom(2000, mu = 1.2, size = 0.8))
  plan <- best_plan(orders, arm,
    reference = "control", rope = 0.05, n = 600,
    family = "count", baseline = baseline
  )
  expect_equal(plan$sd, stats::sd(baseline))
  expect_equal(plan$priors$center$mean, log(mean(baseline)))
  expect_false(is.null(plan$operating))
  printed <- cli::ansi_strip(utils::capture.output(print(plan)))
  expect_true(any(grepl("log rate ratio", printed, fixed = TRUE)))
  status <- suppressMessages(best_monitor(plan, shop))
  expect_equal(status$fit$family, "count")
  expect_true(status$action %in% c(
    "ship", "stop_harm", "stop_equivalent", "stop_undecided", "retry"
  ))
})

test_that("plans accept covariates for conversions and counts", {
  plan <- best_plan(converted, arm,
    reference = "a", rope = 0.01, n = 1000,
    family = "binomial", covariates = "before", sd = 0.3
  )
  expect_equal(plan$covariates, "before")
})

test_that("counts with many structural zeros say that they run wide", {
  skip_on_cran()
  data <- withr::with_seed(2, data.frame(
    g = rep(c("a", "b"), each = 600),
    y = stats::rpois(1200, 5) * stats::rbinom(1200, 1, 0.5)
  ))
  expect_message(
    wide <- best_fit(data, y, g, reference = "a", family = "count", seed = 1),
    class = "best2_message_count_too_wide"
  )
  means <- best_fit(data, y, g, reference = "a", family = "mean", seed = 1)
  ratio <- stats::sd(wide$draws$difference) / stats::sd(means$draws$difference)
  # The message gives the size of the excess.
  expect_equal(ratio, 1 / sqrt(mean(wide$variance_ratio)), tolerance = 0.1)
  usual <- withr::with_seed(3, data.frame(
    g = rep(c("a", "b"), each = 600), y = stats::rnbinom(1200, mu = 2, size = 1)
  ))
  expect_no_message(
    best_fit(usual, y, g, reference = "a", family = "count", seed = 1),
    class = "best2_message_count_too_wide"
  )
})

# Until 0.3.2 every arm without zeros got a warning, and the text always spoke
# of more zeros than the model allows (issue 29).
test_that("the zeros of counts are judged on both sides", {
  shape_of <- function(zeros, mean = 28, phi = 5, n = 27) {
    fit <- new_test_fit(difference = 1, mu = mean, n_draws = 400)
    fit$family <- "count"
    fit$draws$phi_reference <- phi
    fit$draws$phi_treatment <- phi
    fit$arms$n <- c(n, n)
    fit$arms$zeros <- c(zeros, zeros)
    fit$arms$variance <- rep(mean + mean^2 / phi, 2)
    fit
  }
  zeros <- function(fit) {
    rows <- check_count_shape(fit)
    rows[rows$check == "count_zeros", ]
  }
  none <- shape_of(zeros = 0)
  expect_equal(zeros(none)$status, c("ok", "ok"))
  expect_match(zeros(none)$detail[1], "0% observed, <1% predicted")
  row <- function(fit) {
    # The draws made by hand have no prior to weigh.
    local_mocked_bindings(assumption_prior = function(fit) NULL)
    rows <- dplyr::bind_rows(count_assumptions(fit))
    rows[grepl("Zeros are as common", rows$assumption), ]
  }
  expect_equal(row(none)$status, "ok")

  # Half of the units of a mean of 1 should have none.
  missing <- shape_of(zeros = 0, mean = 1, n = 200)
  expect_equal(zeros(missing)$status, c("warning", "warning"))
  expect_match(row(missing)$detail, "Fewer zeros.*missing from the data")
  expect_no_match(row(missing)$detail, "More zeros")
  extra <- shape_of(zeros = 150, mean = 5, n = 200)
  expect_equal(zeros(extra)$status, c("warning", "warning"))
  expect_match(row(extra)$detail, "More zeros.*two kinds of units")
  expect_no_match(row(extra)$detail, "Fewer zeros")
})

# Until 0.3.2 nothing told that the rate of the model was another number than
# the total count over the total exposure (issue 36).
test_that("a rate that changes with the exposure is told", {
  skip_on_cran()
  # Claims and holders of 64 groups of insured drivers, from MASS::Insurance
  # (Venables & Ripley, 2002). The largest groups have the lowest rates.
  insured <- data.frame(
    engine = rep(rep(c("small", "large"), each = 8), 4),
    claims = c(
      38, 35, 20, 156, 63, 84, 89, 400, 19, 52, 74, 233, 4, 18, 19, 77,
      22, 19, 22, 87, 25, 51, 49, 290, 14, 46, 39, 143, 4, 15, 12, 53,
      5, 11, 10, 67, 10, 24, 37, 187, 8, 19, 24, 101, 3, 2, 8, 37,
      2, 5, 4, 36, 7, 10, 22, 102, 5, 7, 16, 63, 0, 6, 8, 33
    ),
    holders = c(
      197, 264, 246, 1680, 284, 536, 696, 3582, 133, 286, 355, 1640, 24, 71,
      99, 452, 85, 139, 151, 931, 149, 313, 419, 2443, 66, 175, 221, 1110, 9,
      48, 72, 322, 35, 73, 89, 648, 53, 155, 240, 1635, 24, 78, 121, 692, 7,
      29, 43, 245, 20, 33, 40, 316, 31, 81, 122, 724, 18, 39, 68, 344, 3, 16,
      25, 114
    )
  )
  expect_warning(
    fit <- best_fit(insured, claims, engine,
      reference = "small", family = "count", exposure = holders, seed = 1
    ),
    class = "best2_warning_exposure_rate"
  )
  totals <- rowsum(insured[c("claims", "holders")], insured$engine)
  totals <- totals[c("small", "large"), ]
  expect_equal(fit$rate_test$rate, totals$claims / totals$holders)
  expect_equal(
    fit$rate_test$model,
    c(mean(fit$draws$mu_reference), mean(fit$draws$mu_treatment)),
    tolerance = 0.02
  )
  expect_true(all(fit$rate_test$ratio > 1.1))
  note <- best_notes(fit)$message
  expect_match(note, "0.19[0-9]* in the model and 0.167 for the total of")
  expect_match(note, "best_ratio(data, claims, holders, engine)", fixed = TRUE)

  checks <- best_check(fit, insured)
  rows <- checks[checks$check == "exposure_rate", ]
  expect_equal(rows$arm, c("small", "large"))
  expect_equal(rows$status, c("ok", "warning"))
  expect_match(rows$detail[2], "best_ratio\\(\\) compares the totals")
  expect_match(
    checks$detail[checks$check == "frequentist_agreement"],
    "No verdict: the rate changes with the exposure"
  )
  rows <- best_assumptions(fit)
  row <- rows[grepl("same at every exposure", rows$assumption), ]
  expect_equal(row$status, "warning")
  expect_match(row$detail, "large is 0.19.* chance doesn't explain")

  # The arm that chance explains has the wider gap: the text is about the
  # other one.
  fit$rate_test$ratio <- c(1.4, 1.1)
  expect_match(assumption_exposure_rate(fit)$detail, "^The rate of large")
  fit$mean_test <- data.frame(
    arm = c("a", "b"), mean = 1, model = c(1.4, 1.1), ratio = c(1.4, 1.1),
    p = c(0.3, 0.0001)
  )
  expect_match(assumption_lognormal_mean(fit)$detail, "^The mean of b")
})

# Counts of `n` units with sessions that differ much, at `rate` events per
# session that falls as sessions^-fall, or with one heavy user in ten.
session_points <- function(n, fall = 0, heavy = FALSE) {
  sessions <- ceiling(stats::rlnorm(n, 1.5, 1))
  rate <- 0.5 * (sessions / mean(sessions))^-fall
  if (heavy) rate <- rate * ifelse(stats::runif(n) < 0.1, 15, 1) / 2.4
  size <- if (heavy) 1.5 else 0.5
  count_points(
    rep(1L, n), stats::rnbinom(n, mu = rate * sessions, size = size),
    log(sessions)
  )
}

test_that("the rate of the model weighs units by exposure and dispersion", {
  points <- withr::with_seed(1, session_points(50))
  e <- exp(points$log_exposure)
  total <- sum(points$w * points$y) / sum(points$w * e)
  # Poisson counts give the total, and a huge dispersion the mean of the
  # units' own rates.
  expect_equal(count_rate(points, 0), total)
  own <- stats::weighted.mean(points$y / e, points$w)
  expect_equal(count_rate(points, 1e9), own, tolerance = 1e-6)
  # The maximum of the likelihood, by a general search.
  likelihood <- function(log_rate, over) {
    mean <- exp(log_rate) * e
    sum(points$w * stats::dnbinom(points$y, 1 / over, mu = mean, log = TRUE))
  }
  for (over in c(0.1, 2)) {
    found <- stats::optimize(likelihood, log(total) + c(-3, 3),
      over = over, maximum = TRUE, tol = 1e-8
    )
    expect_equal(count_rate(points, over), exp(found$maximum),
      tolerance = 1e-5
    )
  }
  expect_equal(exposure_rate_test(points, 0, "a")$p, 1)
  # Equal exposures give the total whatever the dispersion.
  points$log_exposure <- log(3)
  expect_equal(
    count_rate(points, 2),
    sum(points$w * points$y) / (3 * sum(points$w))
  )
  expect_null(exposure_rate_test(points, 2, "a"))
})

test_that("the test of the rate and the exposure is right at its level", {
  share <- function(fall) {
    mean(withr::with_seed(5, replicate(1000, {
      test <- exposure_rate_test(session_points(300, fall), 2, "a")
      nrow(wrong_exposure_rates(test)) > 0
    })))
  }
  # Three standard errors above the level of 1%.
  expect_lt(share(0), 0.01 + 3 * sqrt(0.01 * 0.99 / 1000))
  expect_gt(share(0.5), 0.9)
  fit <- local_count_fit()
  expect_null(fit$rate_test)
  expect_false("exposure_rate" %in% best_check(fit)$check)
})

test_that("heavy users with uneven sessions widen the interval enough", {
  # The interval of the log rate, exp(+-1.96 / sqrt(information)), widened by
  # the ratio of the sandwich variance to the one of the model. With the
  # ratio of the plain sums of squares these data give 84% (issue 36).
  covered <- function(points) {
    e <- exp(points$log_exposure)
    total <- sum(points$w * points$y) / sum(points$w * e)
    over <- 1 / raw_dispersion(
      rep(points$y, points$w), rep(total * e, points$w)
    )
    m <- count_rate(points, over) * e
    information <- sum(points$w * m / (1 + m * over))
    widen <- sqrt(max(1, count_variance_ratio(points, over)))
    abs(log(count_rate(points, over) / 0.5)) <
      1.96 * widen / sqrt(information)
  }
  share <- mean(withr::with_seed(9, replicate(
    400, covered(session_points(200, heavy = TRUE))
  )))
  expect_gt(share, 0.9)
})

test_that("counts that vary more than the model leave a prior its width", {
  skip_on_cran()
  # One user in ten has fifteen times the events of the others.
  data <- withr::with_seed(5, {
    heavy <- stats::runif(400) < 0.1
    data.frame(
      g = rep(c("a", "b"), each = 200),
      y = stats::rnbinom(400, mu = ifelse(heavy, 7.5, 0.5), size = 0.7)
    )
  })
  effect <- function(...) {
    fit <- suppressMessages(best_fit(data, y, g,
      reference = "a", family = "count", seed = 1, ...
    ))
    expect_gt(max(fit$variance_ratio), 1.2)
    log(as.numeric(fit$draws$rate_ratio))
  }
  own <- function(sd) effect(priors = best_priors(effect = prior_normal(0, sd)))
  # Until 0.3.2 the draws were widened after the prior had made them narrow,
  # and they came out wider than the prior.
  expect_lt(stats::sd(own(0.05)), 0.052)
  # Precisions add up: the default prior has one of 1.
  free <- effect()
  data_alone <- 1 / stats::var(free) - 1
  expect_equal(
    1 / stats::var(own(0.2)), data_alone + 1 / 0.2^2,
    tolerance = 0.1
  )
})
