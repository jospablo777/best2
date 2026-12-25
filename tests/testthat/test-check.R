test_that("best_check() returns one row per check with a status", {
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit())
  expect_s3_class(checks, "best2_check")
  expect_named(checks, c("check", "arm", "status", "value", "detail"))
  expect_true(all(checks$status %in% c("ok", "warning", "skipped")))
  expect_true("convergence" %in% checks$check)
  expect_equal(checks$status[checks$check == "convergence"], "ok")
})

test_that("checks that need the data are added when data are given", {
  skip_if_not_installed("loo")
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit(), data = smart_drug)
  expect_true(all(c("influence", "superiority", "balance") %in% checks$check))
  expect_equal(checks$status[checks$check == "balance"], "skipped")
})

test_that("whole-number data are replicated on their grid", {
  expect_equal(data_grid(c(1, 2, 10)), 1)
  expect_equal(data_grid(c(1.5, 2.25)), 0.01)
  expect_true(is.na(data_grid(c(pi, exp(1)))))
})

test_that("the most common value of integer data is reproduced", {
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit())
  top <- checks[checks$check == "predictive_top_share", ]
  expect_equal(nrow(top), 2)
  expect_true(all(top$status == "ok"))
})

test_that("skewed data trigger the centers and means warning", {
  fit <- new_test_fit(difference = 0, n_draws = 200)
  fit$points <- tibble::tibble(
    arm = rep(c("a", "b"), each = 3),
    value = c(1, 2, 3, 1, 2, 30),
    weight = 100,
    ss = 0
  )
  expect_warning(check_centers(fit, NULL), class = "best2_warning_skew")
})

test_that("the print method counts the checks that need attention", {
  checks <- structure(
    tibble::tibble(
      check = c("a", "b"), arm = NA_character_,
      status = c("ok", "warning"), value = NA_real_,
      detail = c("First.", "Second.")
    ),
    class = c("best2_check", "tbl_df", "tbl", "data.frame")
  )
  expect_snapshot(print(checks))
})

test_that("checks of the other families run the checks that apply", {
  skip_on_cran()
  for (kind in c("binomial", "lognormal", "hurdle")) {
    fit <- local_kind_fit(kind)
    check <- suppressMessages(suppressWarnings(best_check(fit)))
    expect_s3_class(check, "best2_check")
    expect_true(any(grepl("onverge", check$check)), label = kind)
    expect_false(any(grepl("redictive", check$check)), label = kind)
  }
})

test_that("the frequentist agreement check passes when the model fits", {
  fit <- local_example_fit()
  check <- suppressMessages(suppressWarnings(best_check(fit, smart_drug)))
  row <- check[check$check == "frequentist_agreement", ]
  expect_equal(row$status, "ok")
  expect_match(row$detail, "Yuen trimmed")
})

test_that("the agreement check is skipped without data", {
  fit <- local_example_fit()
  row <- check_frequentist(fit, NULL)
  expect_equal(row$status, "skipped")
})

# Until 0.3.2 the check warned about nearly every narrow prior, right or wrong,
# and asked whether the sampler had failed (issue 51).
test_that("the agreement check leaves out a prior that the user chose", {
  skip_on_cran()
  withr::local_seed(3)
  d <- data.frame(
    g = rep(c("a", "b"), each = 15),
    y = c(stats::rnorm(15), stats::rnorm(15, 2))
  )
  wrong_prior <- best_priors(effect = prior_normal(-1, 0.05))
  fit <- suppressMessages(suppressWarnings(
    best_fit(d, y, g, reference = "a", priors = wrong_prior, seed = 1)
  ))
  row <- check_frequentist(fit, d)
  expect_equal(row$status, "ok")
  expect_match(row$detail, "Bayesian -0.9", fixed = TRUE)
  expect_match(row$detail, "without your prior ", fixed = TRUE)
  expect_match(row$detail, "Your prior is what sets our answer apart from both")
  # The gap is that of the answer without the prior.
  free <- answer_without_prior(fit, 1)
  welch <- best_frequentist(fit, d)[1, ]
  expect_lt(abs(free$median - welch$estimate) / welch$se, 0.5)
  expect_lt(abs(row$value), 0.5)
  # The data contradict this prior, and another check says so.
  expect_equal(check_prior_conflict(fit)$status, "warning")
  expect_null(answer_without_prior(local_example_fit(), 1))
})

test_that("a model that misses the data is found under a chosen prior too", {
  row <- function(free, own = c(1, 0.5, 1.5)) {
    answer <- function(x) list(median = x[1], lower = x[2], upper = x[3])
    agreement_row(
      c(list(contrast = "b - a"), answer(own)),
      data.frame(
        method = c("One", "Two"), estimate = c(2, 2.2), se = 0.5,
        lower = c(1, 1.2), upper = c(3, 3.2)
      ),
      free = answer(free)
    )
  }
  # The answer without the prior agrees, with it and without it.
  apart <- row(c(2.1, 1.1, 3.1))
  expect_equal(apart$status, "ok")
  expect_match(apart$detail, "Your prior is what sets")
  close <- row(c(2.1, 1.1, 3.1), own = c(2, 1.1, 2.9))
  expect_equal(close$status, "ok")
  expect_no_match(close$detail, "Your prior is")
  # It doesn't, so the prior is not the reason.
  off <- row(c(4, 3, 5))
  expect_equal(off$status, "warning")
  expect_match(off$detail, "Without your prior ours is still further")
  expect_no_match(off$detail, "the prior may dominate")
})

# Until 0.3.2 the difference in centers kept the pull of a chosen prior, and
# symmetric values got "the outcome is skewed: use family = \"mean\"", also in a
# fit with that family (issue 50).
test_that("the pull of a chosen prior is not taken for skewness", {
  skip_on_cran()
  chickens <- droplevels(subset(chickwts, feed %in% c("horsebean", "casein")))
  fit <- function(...) {
    suppressMessages(suppressWarnings(best_fit(
      chickens, weight, feed,
      reference = "horsebean", seed = 1, ...,
      priors = best_priors(effect = prior_normal(-100, 5))
    )))
  }
  means <- tapply(chickens$weight, chickens$feed, mean)
  raw <- means[["casein"]] - means[["horsebean"]]
  for (one in list(fit(), fit(family = "mean"))) {
    expect_lt(stats::median(one$draws$difference), 0)
    gap <- mean_gap(one, 1)
    expect_equal(gap$raw, raw)
    expect_lt(abs(gap$center - raw), 10)
    expect_no_warning(row <- check_centers(one, NULL))
    expect_equal(row$status, "ok")
    expect_match(row$detail, "difference in centers without your prior 16")
  }
  expect_no_warning(best_impact(fit(), reach = 10))
  # Skewed values keep the warning, which says what it compares.
  skewed <- withr::with_seed(2, data.frame(
    arm = rep(c("a", "b"), each = 800),
    y = c(stats::rlnorm(800, 0, 1.2), stats::rlnorm(800, 0.1, 1.5))
  ))
  long <- suppressMessages(suppressWarnings(best_fit(
    skewed, y, arm,
    reference = "a", seed = 1,
    sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000),
    priors = best_priors(effect = prior_normal(0, 0.1))
  )))
  expect_warning(check_centers(long, NULL), "Without your prior, the centers",
    class = "best2_warning_skew"
  )
  expect_warning(best_impact(long, reach = 10), "Without your prior",
    class = "best2_warning_skew"
  )
})

# Until 0.3.2 the checks compared a fit of the prior alone with the data, and
# blamed the rows (issue 52).
test_that("a fit of the prior alone gets the check of its sampler only", {
  skip_on_cran()
  fit <- local_extra_fit("prior_only")
  expect_no_warning(check <- best_check(fit, fit_cache[["data_prior_only"]]))
  expect_equal(check$check, c("convergence", "data"))
  expect_equal(check$status[2], "skipped")
  expect_match(check$detail[2], "sampled the prior alone")
  expect_match(check$detail[2], "prior_predictive")
  rates <- fit
  rates$family <- "binomial"
  expect_no_match(best_check(rates)$detail[2], "prior_predictive")
})

test_that("the label of a conflict is left to the check of the conflict", {
  skip_if_not_installed("priorsense")
  table <- tibble::tibble(
    variable = c("difference", "nu"), prior = c(0.2, 0.3),
    likelihood = c(0.3, 0.01),
    diagnosis = c("prior-data conflict", "weak data: the prior dominates")
  )
  local_mocked_bindings(powerscale_table = function(fit) table)
  fit <- local_example_fit()
  default <- check_prior_sensitivity(fit)
  expect_equal(default$status, "warning")
  expect_match(default$detail, "the difference (possible prior-data conflict)",
    fixed = TRUE
  )
  fit$priors <- best_priors(effect = prior_normal(0, 1))
  own <- check_prior_sensitivity(fit)
  expect_equal(own$status, "confirm")
  expect_match(own$detail, "the difference. The prior is yours", fixed = TRUE)
  expect_no_match(own$detail, "conflict")
})

test_that("checks with data report the balance of each covariate", {
  skip_on_cran()
  fit <- local_kind_fit("covariates")
  data <- fit_cache[["data_covariates"]]
  checks <- best_check(fit, data = data)
  balance <- checks[checks$check == "balance", ]
  expect_true(nrow(balance) >= 1)
  expect_true(all(balance$status %in% c("ok", "warning")))
})

test_that("an extreme row under a normal model is flagged as influential", {
  skip_on_cran()
  skip_if_not_installed("loo")
  data <- withr::with_seed(15, data.frame(
    g = rep(c("a", "b"), each = 40),
    y = c(stats::rnorm(40), stats::rnorm(39), 25)
  ))
  normal <- best_priors(nu = prior_fixed(Inf))
  fit <- suppressMessages(suppressWarnings(
    best_fit(data, y, g, reference = "a", priors = normal, seed = 1)
  ))
  expect_warning(
    row <- check_influence(fit, data),
    "Row 80 \\(value 25\\)",
    class = "best2_warning_influential"
  )
  expect_equal(row$status, "warning")
  # "1 rows have Pareto k" until 0.3.2 (issue 25).
  expect_match(row$detail, "1 row has Pareto k above 0.7 (row 80)",
    fixed = TRUE
  )
})

test_that("influence is skipped above 5,000 rows per arm", {
  skip_on_cran()
  skip_if_not_installed("loo")
  big <- withr::with_seed(16, data.frame(
    g = rep(c("a", "b"), each = 5001),
    y = round(stats::rnorm(10002), 1)
  ))
  fit <- suppressMessages(suppressWarnings(
    best_fit(big, y, g, reference = "a", seed = 1)
  ))
  expect_message(row <- check_influence(fit, big),
    class = "best2_message_loo_skipped"
  )
  expect_equal(row$status, "skipped")
})

test_that("the check of the prior is Box's, and knows whose prior it is", {
  skip_on_cran()
  data <- withr::with_seed(8, data.frame(
    g = rep(c("a", "b"), each = 100), y = stats::rnorm(200)
  ))
  fit_with <- function(mean, sd) {
    best_fit(data, y, g,
      reference = "a", seed = 1, sampler = best_sampler(cores = 1),
      priors = best_priors(effect = prior_normal(mean, sd))
    )
  }
  fit <- fit_with(0, 0.3)
  likelihood <- likelihood_from_draws(
    fit$draws$difference, prior_normal(0, 0.3)
  )
  z <- likelihood$estimate / sqrt(likelihood$variance + 0.3^2)
  # The check reads the run without the prior, so the two numbers come from
  # different draws. Between 60 seeds their difference had an SD of 0.01.
  box <- -stats::qnorm(prior_conflict(fit)$p / 2)
  expect_lt(abs(box - abs(z)), 0.05)
  expect_equal(check_prior_conflict(fit)$status, "ok")
  expect_warning(
    far <- fit_with(2, 0.3),
    class = "best2_warning_prior_conflict"
  )
  expect_equal(check_prior_conflict(far)$status, "warning")
  skip_if_not_installed("priorsense")
  # A strong prior of the user is a matter to defend; it isn't an alarm.
  expect_equal(check_prior_sensitivity(far)$status, "confirm")
  # Nothing to contradict in the default prior.
  default <- best_fit(data, y, g,
    reference = "a", seed = 1, sampler = best_sampler(cores = 1)
  )
  expect_null(check_prior_conflict(default))
})

test_that("the print counts the checks that need attention", {
  rows <- function(status) {
    result_table(
      tibble::tibble(check = "a", status = status, detail = "d", value = 1),
      "best2_check"
    )
  }
  expect_output(print(rows("ok")), "No problems found")
  expect_output(print(rows(c("warning", "warning"))), "2 checks need")
  expect_output(print(rows("ok")[, "status"]), "A tibble: 1 x 1")
})

test_that("each check of a fit can fail", {
  fit <- local_example_fit()
  fit$mean_skewness <- c(placebo = 0.1, drug = 5)
  expect_equal(check_mean_skewness(fit)$status, "warning")
  fit$mean_skewness <- NULL
  expect_null(check_mean_skewness(fit))
  stuck <- local_example_fit()
  stuck$diagnostics$converged <- FALSE
  stuck$diagnostics$failed <- data.frame(variable = "nu")
  stuck$diagnostics$divergences <- 4
  rows <- check_convergence(stuck)
  expect_true(all(rows$status == "warning"))
  expect_match(rows$detail[2], "4 divergent transitions")
  shares <- local_example_fit()
  shares$allocation <- c(0.5, 0.5)
  shares$srm_p <- 1e-8
  expect_equal(check_sample_ratio(shares)$status, "warning")
  shares$srm_p <- 0.5
  expect_equal(check_sample_ratio(shares)$status, "ok")
})

test_that("the predictive check needs data and samples long arms", {
  long <- local_extra_fit("binned")
  # A fit made with keep_sample = FALSE holds no rows.
  bare <- long
  bare["sample"] <- list(NULL)
  expect_equal(check_predictive(bare, NULL)$status, "skipped")
  gaussian <- local_extra_fit("gaussian_two")
  expect_s3_class(
    check_predictive(long, fit_data(long, fit_cache$data_binned),
      max_rows = 200
    ),
    "tbl_df"
  )
  expect_s3_class(
    check_predictive(gaussian, fit_data(gaussian, fit_cache$data_gaussian_two)),
    "tbl_df"
  )
})

test_that("prior sensitivity reports a failed estimate and a chosen prior", {
  skip_if_not_installed("priorsense")
  fit <- local_example_fit()
  local_mocked_bindings(powerscale_table = function(fit) NULL)
  expect_equal(check_prior_sensitivity(fit)$status, "skipped")
  local_mocked_bindings(powerscale_table = function(fit) {
    tibble::tibble(
      variable = "difference", prior = 0.2, likelihood = 0.1,
      diagnosis = "prior-data conflict"
    )
  })
  expect_equal(check_prior_sensitivity(fit)$status, "warning")
  mine <- fit
  mine$priors <- best_priors(effect = prior_normal(0, 1))
  expect_equal(check_prior_sensitivity(mine)$status, "confirm")
})

test_that("a fit without covariate means has no parts to show", {
  expect_equal(nrow(adjustment_parts(local_example_fit(), 1)), 0)
})

# Until 0.3.2 the observed superiority was compared with the posterior of the
# parameter, which is never 0 or 1, so arms far apart got a warning (issue 29).
test_that("arms that don't overlap are no failure of the model", {
  withr::local_seed(3)
  n <- 1000
  around <- function(difference) {
    fit <- new_test_fit(
      difference = stats::rnorm(n, difference, 0.15), n_draws = n,
      sigma = c(1, 1), mu = stats::rnorm(n, 0, 0.1)
    )
    fit$names <- list(outcome = "y", group = "g", covariates = character())
    fit
  }
  data <- function(difference, rows = 40) {
    data.frame(
      g = rep(c("a", "b"), each = rows),
      y = c(stats::rnorm(rows), stats::rnorm(rows, difference))
    )
  }
  apart <- check_superiority(around(6), data(6))
  expect_equal(apart$status, "ok")
  expect_match(apart$detail, "observed 1 (ties counted half), model >0.999",
    fixed = TRUE
  )
  expect_equal(check_superiority(around(-6), data(-6))$status, "ok")
  expect_equal(check_superiority(around(0.5), data(0.5))$status, "ok")
  # The model says 1 SD and the data say 0.
  expect_equal(check_superiority(around(1), data(0, 400))$status, "warning")
})

test_that("predictive statistics that tie in every sample are no failure", {
  # On a grid of 1 with an SD of 0.1, all the samples have the same quantiles.
  fit <- new_test_fit(
    difference = 0, sigma = c(0.1, 0.1), mu = 5, n_draws = 200
  )
  data <- data.frame(g = rep(c("a", "b"), each = 30), y = 5)
  rows <- check_predictive(fit, data)
  quantiles <- rows[rows$check == "predictive_q05", ]
  expect_equal(quantiles$status, c("ok", "ok"))
  expect_match(quantiles$detail[1], "100% of simulated data sets are as large")
})

# The agreement check until 0.3.2 raised false alarms in up to 67% of the
# healthy fits with few rows (issue 30).
agreement_of <- function(gap, ratio, excuse = NULL) {
  # Two classical answers, 0 give or take 1 and 2 give or take 1, for a median
  # `gap` and an interval `ratio` times as wide as theirs.
  classical <- tibble::tibble(
    method = c("Yuen trimmed", "Welch t"), estimate = c(0, 2), se = 1,
    lower = estimate - 2, upper = estimate + 2
  )
  bayes <- tibble::tibble(
    contrast = "b - a", median = gap, lower = gap - 2 * ratio,
    upper = gap + 2 * ratio
  )
  agreement_row(bayes, classical, excuse)
}

test_that("ours has to be far from every classical answer for a warning", {
  expect_equal(agreement_of(1, 1)$status, "ok")
  expect_equal(agreement_of(-0.9, 1)$status, "ok")
  expect_equal(agreement_of(2.9, 1)$status, "ok")
  below <- agreement_of(-1.1, 1)
  expect_equal(below$status, "warning")
  expect_equal(below$value, -1.1)
  expect_equal(agreement_of(3.1, 1)$value, 1.1)
  expect_equal(agreement_of(3.1, 1)$status, "warning")
  expect_equal(agreement_of(1, 1.4)$status, "ok")
  expect_equal(agreement_of(1, 1.6)$status, "warning")
  expect_equal(agreement_of(1, 0.7)$status, "ok")
  wrong <- agreement_of(1, 0.6)
  expect_equal(wrong$status, "warning")
  expect_match(wrong$detail, "Ours is further from both than in 99%")
  expect_match(
    wrong$detail,
    paste(
      "Yuen trimmed 0 [-2, 2] (gap 1.00 SE, interval width ratio 0.60),",
      "Welch t 2 [0, 4] (gap -1.00 SE, interval width ratio 0.60)."
    ),
    fixed = TRUE
  )
  # A gap that rounds to zero has no sign; it was "-0.00" until 0.3.2.
  expect_match(agreement_of(-0.001, 1)$detail, "0 [-2, 2] (gap 0.00 SE",
    fixed = TRUE
  )
  excused <- agreement_of(9, 9, "with fewer than 8 rows in an arm")
  expect_equal(excused$status, "skipped")
  expect_match(excused$detail, "No verdict: with fewer than 8 rows in an arm.")
  expect_no_match(excused$detail, "gap")
})

test_that("a classical interval without width gives no verdict", {
  # 0 of 40 against 0 of 40 has a Wald interval of 0 to 0.
  classical <- tibble::tibble(
    method = "Two proportions", estimate = 0, se = 0, lower = 0, upper = 0
  )
  bayes <- tibble::tibble(
    contrast = "b - a", median = 0.001, lower = -0.05, upper = 0.05
  )
  row <- agreement_row(bayes, classical)
  expect_equal(row$status, "skipped")
  expect_match(row$detail, "the classical interval has no width")
})

test_that("small samples get both answers without a verdict", {
  fit <- new_test_fit()
  with_arms <- function(family = "student", ...) {
    fit$family <- family
    for (name in ...names()) fit$arms[[name]] <- ...elt(match(name, ...names()))
    agreement_excuse(fit, 1)
  }
  expect_null(with_arms(n = c(8, 100)))
  expect_match(with_arms(n = c(7, 100)), "fewer than 8 rows in an arm")
  expect_null(with_arms("binomial", n = c(50, 50), successes = c(5, 45)))
  expect_match(
    with_arms("binomial", n = c(50, 50), successes = c(4, 20)),
    "fewer than 5 conversions, or units without one, in an arm"
  )
  expect_match(
    with_arms("binomial", n = c(50, 50), successes = c(20, 46)),
    "fewer than 5 conversions, or units without one, in an arm"
  )
  expect_match(
    with_arms("count", n = c(50, 50), events = c(4, 90)), "fewer than 5 events"
  )
  expect_null(with_arms("survival", n = c(20, 20)))
  # The t test is exact with one group of normal values.
  fit$arms <- fit$arms[1, ]
  fit$arms$n <- 3
  expect_null(agreement_excuse(fit, 1))
})

test_that("few units that change between the arms give no verdict", {
  fit <- new_test_fit()
  # Patterns 00, 10, 01 and 11 of the two arms.
  matched <- function(...) {
    fit$matched <- list(patterns = c(...), units = sum(...))
    fit$arms$n <- rep(sum(...), 2)
    agreement_excuse(fit, 1)
  }
  expect_null(matched(20, 3, 2, 20))
  expect_match(matched(20, 3, 1, 20), "fewer than 5 units that change")
  expect_match(matched(2, 10, 10, 2), "fewer than 5 units that change")
})

test_that("skewed data get a verdict when Welch's standard error is steady", {
  fit <- new_test_fit()
  fit$family <- "lognormal"
  # Values whose logs have these means and SDs.
  sample_of <- function(center, spread, n, zeros = 0) {
    logs <- drop(scale(stats::qnorm(stats::ppoints(n - zeros))))
    c(rep(0, zeros), exp(center + spread * logs))
  }
  two <- function(...) {
    values <- list(...)
    data.frame(g = rep(c("a", "b"), lengths(values)), y = unlist(values))
  }
  # The formula against simulated samples, where the errors are small.
  withr::local_seed(2)
  n <- c(2000, 1000)
  errors <- function(keep = 1) {
    replicate(1500, {
      a <- stats::rlnorm(n[1], 3, 0.5) * (stats::runif(n[1]) < keep)
      b <- stats::rlnorm(n[2], 3.5, 0.4) * (stats::runif(n[2]) < keep)
      welch_two(a, b, 0.95)$se
    })
  }
  se <- errors()
  all_positive <- two(sample_of(3, 0.5, n[1]), sample_of(3.5, 0.4, n[2]))
  expect_equal(welch_error(fit, 1, all_positive), stats::sd(se) / mean(se),
    tolerance = 0.08
  )
  se <- errors(0.6)
  some_zeros <- two(
    sample_of(3, 0.5, n[1], 800), sample_of(3.5, 0.4, n[2], 400)
  )
  expect_equal(welch_error(fit, 1, some_zeros), stats::sd(se) / mean(se),
    tolerance = 0.08
  )
  excuse <- function(spread, n) {
    agreement_excuse(
      fit, 1, two(sample_of(3, spread, n), sample_of(3.5, spread, n))
    )
  }
  expect_null(excuse(0.6, 100))
  expect_match(
    excuse(0.6, 20),
    "in data this skewed the classical standard error changes by [0-9]+% from"
  )
  expect_match(
    excuse(2, 20), "changes by more than its own size from one sample to the"
  )
  expect_match(excuse(12, 20), "changes by more than its own size")
})

test_that("a wrong prior doesn't silence the check in skewed data", {
  skip_on_cran()
  # The prior says that the values fall to a third. The fit moves the center of
  # the second arm away from its rows, and widens the spread to reach them.
  data <- withr::with_seed(12, data.frame(
    g = rep(c("a", "b"), each = 20),
    y = stats::rlnorm(40, rep(c(3, 3.1), each = 20), 0.3)
  ))
  fit <- suppressWarnings(best_fit(data, y, g,
    reference = "a", family = "lognormal", seed = 1,
    priors = best_priors(effect = prior_normal(-1, 0.1)),
    sampler = best_sampler(cores = 1)
  ))
  expect_gt(
    stats::median(fit$draws$log_sigma_treatment),
    2 * stats::sd(log(data$y[data$g == "b"]))
  )
  row <- check_frequentist(fit, data)
  expect_equal(row$status, "ok")
  expect_match(row$detail, "Your prior is what sets our answer apart from it")
})

# Until 0.3.2 up to 15% of the healthy fits of uneven counts, and 4% to 10% of
# those of counts with exposure, got a warning with 8 to 10 rows (issue 35).
test_that("counts get a verdict when neither answer strays by chance", {
  fit <- new_test_fit()
  fit$family <- "count"
  fit$names$exposure <- "days"
  # Counts at exactly these rates per day.
  units <- function(days, rate = c(1, 1)) {
    data <- data.frame(g = rep(c("a", "b"), lengths(days)), days = unlist(days))
    data$y <- data$days * rep(rate, lengths(days))
    data
  }
  # The formulas against simulated samples.
  withr::local_seed(5)
  days <- list(rep(1:10, 60), rep(c(1, 4, 28), 100))
  rate <- c(0.5, 0.7)
  phi <- c(1, 2)
  runs <- replicate(1500, {
    parts <- vapply(1:2, function(k) {
      e <- days[[k]]
      y <- stats::rnbinom(length(e), mu = rate[k] * e, size = phi[k])
      sums <- ratio_parts(y, e)
      # The estimate of highest likelihood when phi is known.
      best <- sums$ratio
      for (i in 1:30) {
        weight <- 1 / (1 + best * e / phi[k])
        best <- sum(weight * y) / sum(weight * e)
      }
      c(sums$variance, best - sums$ratio)
    }, numeric(2))
    se <- sqrt(sum(parts[1, ]))
    c(se = se, gap = diff(parts[2, ]) / se)
  })
  local_mocked_bindings(raw_dispersion = function(y, m) {
    if (length(y) == 600) phi[1] else phi[2]
  })
  noise <- count_noise(fit, 1, units(days, rate))
  # Four Monte Carlo standard errors of an SD from 1,500 samples are 7%.
  expect_equal(noise$error, stats::sd(runs["se", ]) / mean(runs["se", ]),
    tolerance = 0.08
  )
  expect_equal(noise$apart, stats::sd(runs["gap", ]), tolerance = 0.08)

  excuse <- function(n, dispersion, days = 1) {
    local_mocked_bindings(raw_dispersion = function(y, m) dispersion)
    fit$arms$events <- c(100, 100)
    data <- units(list(rep_len(days, n), rep(1, n)), c(2, 2))
    agreement_excuse(fit, 1, data)
  }
  expect_null(excuse(50, 2))
  expect_match(
    excuse(12, 0.5), "in counts this uneven the classical standard error"
  )
  expect_match(
    excuse(200, 2, c(1, 1, 1, 60)),
    "with exposures this different the ratio of sums gives each unit another"
  )
  # Without exposure each row weighs the same in both answers.
  fit$names$exposure <- NULL
  expect_equal(count_noise(fit, 1, units(days, rate))$apart, 0)
})

test_that("the dispersion of counts comes from their distance to the rate", {
  withr::local_seed(9)
  # 2,000 of 40,000 rows are enough: the SD of the estimate is 0.04.
  y <- stats::rnbinom(40000, mu = 3, size = 1)
  expect_equal(raw_dispersion(y, rep(3, 40000)), 1, tolerance = 0.16)
  # The posterior of a small arm, integrated in another way.
  y <- c(0, 2, 1, 7, 0, 3, 12, 1)
  m <- rep(mean(y), 8)
  prior <- defaults$count_phi_prior
  density <- function(log_phi) {
    vapply(exp(log_phi), function(phi) {
      likelihood <- sum(stats::dnbinom(y, mu = m, size = phi, log = TRUE))
      shape <- prior[["shape"]] * log(phi) + prior[["scale"]] / phi
      exp(likelihood - shape + 20)
    }, numeric(1))
  }
  below <- function(limit) stats::integrate(density, log(0.01), limit)$value
  middle <- log(raw_dispersion(y, m))
  expect_equal(below(middle) / below(log(1e5)), 0.5, tolerance = 0.01)
})

test_that("claims of insured drivers get no false alarm", {
  skip_on_cran()
  # Claims and holders of 16 groups of drivers under 25 and 16 over 35, from
  # MASS::Insurance (Venables & Ripley, 2002). The check called the two answers
  # a disagreement. The group with 3,582 holders weighs 21% in the ratio of
  # sums and 7% in the model.
  claims <- data.frame(
    age = rep(c("under 25", "over 35"), each = 16),
    claims = c(
      38, 63, 19, 4, 22, 25, 14, 4, 5, 10, 8, 3, 2, 7, 5, 0,
      156, 400, 233, 77, 87, 290, 143, 53, 67, 187, 101, 37, 36, 102, 63, 33
    ),
    holders = c(
      197, 284, 133, 24, 85, 149, 66, 9, 35, 53, 24, 7, 20, 31, 18, 3,
      1680, 3582, 1640, 452, 931, 2443, 1110, 322, 648, 1635, 692, 245, 316,
      724, 344, 114
    )
  )
  fit <- best_fit(claims, claims, age,
    reference = "under 25", family = "count", exposure = holders, seed = 1,
    sampler = best_sampler(cores = 1)
  )
  row <- check_frequentist(fit, claims)
  expect_equal(row$status, "skipped")
  expect_match(row$detail, "No verdict: with exposures this different")
})

test_that("means with covariates are compared with two standard errors", {
  skip_on_cran()
  # Healthy data where the HC2 interval is 1.6 times as wide as ours: a few
  # rows far from the others in the covariate decide it. Until 0.3.2 the check
  # called it a disagreement (issue 35).
  data <- withr::with_seed(61010000, {
    data <- data.frame(g = rep(c("a", "b"), c(15, 45)), x = stats::rnorm(60))
    data$y <- 0.3 * (data$g == "b") + data$x + stats::rnorm(60)
    data
  })
  fit <- best_fit(data, y, g,
    reference = "a", covariates = x, family = "mean", seed = 1,
    sampler = best_sampler(cores = 1)
  )
  row <- check_frequentist(fit, data)
  expect_equal(row$status, "ok")
  expect_match(row$detail, "(HC2) 0.252 [-1.08, 1.58] (gap", fixed = TRUE)
  expect_match(row$detail, "width ratio 0.6[0-9]\\), with a spread for each")
  answers <- agreement_answers(fit, 1, data, best_frequentist(fit, data))
  used <- regression_rows(fit, data, 1)
  own <- lin_regression(used$y, used$treated, used$x, 0.95, arm_spread = TRUE)
  expect_equal(answers$lower[2], own$lower)
  expect_equal(answers$estimate[1], answers$estimate[2])
})

test_that("each family is compared with answers to its own question", {
  methods <- function(family = "student", arms = 2, ...) {
    fit <- new_test_fit()
    fit$family <- family
    fit$arms <- fit$arms[seq_len(arms), ]
    fit <- utils::modifyList(fit, list(...))
    agreement_methods(fit)
  }
  expect_equal(methods(), c("Yuen trimmed", "Welch t"))
  expect_equal(methods(arms = 1), c("Trimmed t", "One-sample t"))
  expect_equal(methods(arms = 1, pair = "id"), c("Trimmed t", "Paired t"))
  expect_equal(methods(means_only = TRUE), "Welch t")
  expect_equal(
    methods(names = list(covariates = "x")),
    c("Yuen trimmed, CUPED", "Lin regression (HC2)")
  )
  expect_equal(methods("binomial"), "Two proportions")
  expect_equal(methods("lognormal"), "Welch t")
  expect_equal(methods("count"), "Welch t")
  expect_equal(
    methods("count", names = list(exposure = "days")), "Delta method ratio"
  )
  expect_equal(methods("survival"), "Kaplan-Meier RMST")
})

test_that("the sleep data of Student agree with his test", {
  skip_on_cran()
  fit <- suppressMessages(suppressWarnings(best_fit(
    sleep, extra, group,
    reference = "1", pair = ID, seed = 1
  )))
  row <- check_frequentist(fit, sleep)
  expect_equal(row$status, "ok")
  expect_match(row$detail, "Trimmed t 1.33 .*, Paired t 1.58 ")
})
