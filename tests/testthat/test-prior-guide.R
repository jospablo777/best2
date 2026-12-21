test_that("the guide recommends the default unless there is a reason", {
  guide <- best_prior_guide(sd = 2, plausible = 1, rope = 0.25, n = 800)
  expect_s3_class(guide, "best2_prior_guide")
  expect_equal(guide$option[guide$recommended], "default")
  expected <- c("default", "plausible range", "skeptical", "classic")
  expect_true(all(expected %in% guide$option))
  expect_true(all(vapply(
    guide$priors, inherits, logical(1),
    "best2_priors"
  )))
  small <- best_prior_guide(sd = 2, plausible = 1, n = 8)
  expect_equal(small$option[small$recommended], "plausible range")
  plan <- best_prior_guide(sd = 2, plausible = 1, n = 8, goal = "plan")
  expect_equal(plan$option[plan$recommended], "default")
})

test_that("descriptions give the prior's 95% range in outcome units", {
  guide <- best_prior_guide(sd = 2, plausible = 1)
  expect_match(guide$believes[guide$option == "default"], "-9.8 and 9.8")
  expect_match(
    guide$believes[guide$option == "plausible range"],
    "-0.98 and 0.98"
  )
  lines <- describe_priors(best_priors())
  expect_match(lines[["difference"]], "SD")
  expect_match(lines[["normality"]], "27%")
})

test_that("Student-t priors are accepted and described", {
  prior <- prior_student_t(0, 0.5, df = 3)
  expect_equal(format(prior), "Student-t(df 3, 0, 0.5)")
  priors <- best_priors(effect = prior)
  expect_match(describe_effect(priors, 1, identity), "Heavy tails")
  expect_equal(prior_quantile(prior, 0.975), 0.5 * stats::qt(0.975, 3))
  expect_error(best_priors(effect = prior_exponential()),
    class = "best2_error_bad_argument"
  )
})

test_that("past experiments become a robust predictive prior", {
  # Hyperparameters fixed at one value: the predictive distribution is then
  # the t distribution itself, and the fit must recover it.
  shrunk <- structure(list(
    hyper = tibble::tibble(location = rep(0.1, 4000), scale = 0.3, nu = 4),
    effects = "t", seed = 1
  ), class = "best2_shrink")
  informative <- as_prior(shrunk, robust = 0)
  expect_equal(informative$dist, "student_t")
  # 4,000 draws give the location a Monte Carlo SE of about 0.006.
  expect_lt(abs(informative$mean - 0.1), 0.03)
  expect_lt(abs(informative$sd - 0.3), 0.03)
  robust <- as_prior(shrunk)
  expect_equal(robust$dist, "mixture")
  expect_equal(robust$weight, 0.8)
  expect_error(as_prior(1), class = "best2_error_bad_argument")
})

test_that("a plan warns about a prior centred away from zero", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400, sd = 1,
    priors = best_priors(effect = prior_normal(0.4, 0.1))
  )
  a <- best_assumptions(plan)
  expect_equal(
    a$status[grepl("centred at no difference", a$assumption)],
    "warning"
  )
})

test_that("the prior charts draw", {
  expect_s3_class(autoplot(best_priors(), sd = 2, rope = 0.5), "ggplot")
  guide <- best_prior_guide(sd = 2, plausible = 1, rope = 0.25)
  expect_s3_class(autoplot(guide), "ggplot")
})

test_that("beliefs and quantiles become priors that match them", {
  p <- prior_from_beliefs(0, 1)
  expect_equal(prior_cdf(p, 1) - prior_cdf(p, -1), 0.95)
  heavy <- prior_from_beliefs(0, 1, tails = "heavy")
  expect_equal(heavy$dist, "student_t")
  expect_equal(prior_cdf(heavy, 1) - prior_cdf(heavy, -1), 0.95)
  percent <- prior_from_beliefs(2, 5, unit = "percent", baseline_mean = 40)
  expect_equal(percent$mean, 0.8)
  q <- prior_from_quantiles(c(-1, 2), c(0.1, 0.9))
  expect_equal(prior_cdf(q, c(-1, 2)), c(0.1, 0.9), tolerance = 1e-4)
  expect_error(prior_from_quantiles(c(2, -1), c(0.1, 0.9)),
    class = "best2_error_bad_argument"
  )
  expect_error(prior_from_beliefs(1, 2, unit = "percent"),
    class = "best2_error_bad_argument"
  )
})

test_that("a prior's worth in rows follows its curvature", {
  # A normal prior with SD tau on a difference of means counts as
  # 2 sd^2 / tau^2 rows per arm; the default (tau = sd) as 2.
  expect_equal(prior_rows(prior_normal(0, 1), 1), 2, tolerance = 1e-4)
  expect_equal(prior_rows(prior_normal(0, 0.5), 2), 32, tolerance = 1e-3)
  t3 <- prior_student_t(0, 1, df = 3)
  expect_equal(prior_rows(t3, 1), 2 * 4 / 3, tolerance = 1e-3)
})

test_that("mixtures combine their parts and fill the default", {
  m <- resolve_prior(prior_mixture(prior_normal(1, 0.1), weight = 0.7), 2)
  expect_equal(m$components[[2]]$sd, 5)
  expect_equal(prior_cdf(m, 1), 0.7 * 0.5 + 0.3 * stats::pnorm(1, 0, 5))
  expect_match(format(prior_mixture(prior_normal(1, 0.1))), "the default")
  expect_error(prior_mixture(prior_exponential()),
    class = "best2_error_bad_argument"
  )
  components <- effect_components(m, 2, 5)
  expect_equal(pad_components(components, "sd"), c(0.1, 5))
})

test_that("a robust prior gives way when the data disagree", {
  skip_on_cran()
  far <- prior_mixture(prior_normal(3, 0.2), weight = 0.8)
  fit <- suppressMessages(best_fit(
    checkout, minutes, arm,
    better = "lower", seed = 1, priors = best_priors(effect = far),
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  ))
  weights <- mixture_weights(fit)
  expect_lt(weights[["posterior"]], 0.1)
  expect_equal(check_prior_conflict(fit)$status, "warning")
  expect_lt(stats::median(fit$draws$difference), 0)
})

test_that("the guide lists beliefs and past tests, and prints them", {
  skip_on_cran()
  past <- withr::with_seed(3, data.frame(
    estimate = stats::rnorm(12, 0, 0.3), std.error = 0.1
  ))
  shrunk <- best_shrink(past, estimate, std.error, effects = "nonparametric")
  beliefs <- prior_normal(0, 0.05)
  guide <- best_prior_guide(
    sd = 1, beliefs = beliefs, past = shrunk, n = 50, goal = "plan"
  )
  expect_true(all(c("your beliefs", "past experiments") %in% guide$option))
  mine <- guide[guide$option == "your beliefs", ]
  expect_match(mine$caution, "more than half the planned data")
  history <- guide[guide$option == "past experiments", ]
  expect_match(history$caution, "Few past tests")
  expect_output(print(guide), "Prior choices for a plan")
  expect_output(print(guide), "Mind:")
})

test_that("the guide reads baselines, past tests and beliefs", {
  withr::local_seed(3)
  past <- data.frame(
    estimate = stats::rnorm(25, 0, 0.1), std.error = 0.05
  )
  guide <- suppressWarnings(best_prior_guide(
    baseline = stats::rnorm(200, 10, 2), past = past, n = 20,
    beliefs = prior_normal(0, 1), goal = "plan"
  ))
  expect_output(print(guide), "a plan")
  few <- suppressWarnings(best_prior_guide(past = past[1:10, ], n = 100))
  expect_output(print(few), "an analysis")
  expect_no_error(ggplot2::ggplot_build(autoplot(guide)))
})

test_that("priors are described in words for every preset and nu", {
  classic <- best_priors("classic")
  expect_match(
    paste(describe_priors(classic), collapse = " "),
    "uniform"
  )
  for (nu in list(prior_fixed(Inf), prior_fixed(5))) {
    text <- describe_priors(best_priors(nu = nu))
    expect_match(paste(text, collapse = " "), "nu is")
  }
})

test_that("a fit given as the baseline points to the fit's prior checks", {
  expect_error(
    best_prior_guide(baseline = local_example_fit()),
    "best_sensitivity",
    class = "best2_error_bad_argument"
  )
})
