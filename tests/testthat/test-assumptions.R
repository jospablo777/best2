test_that("a fit lists its assumptions with a status each", {
  fit <- local_example_fit()
  a <- best_assumptions(fit)
  expect_s3_class(a, "best2_assumptions")
  expect_named(a, c("assumption", "status", "detail", "fix", "see", "source"))
  expect_true(all(a$status %in% c("ok", "warning", "confirm")))
  expect_true(any(grepl("independent", a$assumption)))
  expect_equal(a$status[grepl("converged", a$assumption)], "ok")
  expect_snapshot(print(a[a$status == "confirm", ]))
})

test_that("quantile shape measures match known distributions", {
  q <- function(f) {
    tibble::tibble(prob = seq(0, 1, 0.01), value = f(seq(0, 1, 0.01)))
  }
  expect_equal(quantile_skewness(q(stats::qnorm)), 0)
  expect_equal(quantile_skewness(q(stats::qlnorm)), 0.676, tolerance = 1e-3)
  expect_equal(quantile_tail_ratio(q(stats::qnorm)), 2.44, tolerance = 1e-3)
})

test_that("skewed arms are flagged", {
  fit <- local_example_fit()
  fit$quantiles$value <- stats::qlnorm(fit$quantiles$prob)
  fit$arms$n <- c(500L, 500L)
  a <- best_assumptions(fit)
  expect_equal(a$status[grepl("symmetric", a$assumption)], "warning")
})

test_that("a plan flags a prior that is strong at the first look", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    looks = best_looks(4), sd = 1
  )
  a <- best_assumptions(plan)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "ok")
  narrow <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 40,
    looks = best_looks(4), sd = 1,
    priors = best_priors(effect = prior_normal(0, 0.2))
  )
  a <- best_assumptions(narrow)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "warning")
})

test_that("plans with few rows between looks are flagged", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 12,
    looks = best_looks(4), sd = 1
  )
  a <- best_assumptions(plan)
  expect_equal(a$status[grepl("close to normal", a$assumption)], "warning")
  expect_error(best_assumptions(1), class = "best2_error_bad_argument")
})

test_that("the information fraction follows the harmonic mean of the arms", {
  plan <- list(reference = "a", n = 100)
  expect_equal(information_fraction(c(a = 50, b = 50), plan), 0.5)
  # 25 and 75 rows carry the information of 37.5 rows per arm.
  expect_equal(information_fraction(c(a = 25, b = 75), plan), 0.375)
  expect_equal(information_fraction(c(a = 200, b = 200), plan), 1)
  expect_error(information_fraction(c(b = 10), plan),
    class = "best2_error_group_levels"
  )
})

test_that("assumption rows carry a fix and a pointer", {
  rows <- best2:::new_assumptions(list(
    best2:::assumption_row("A", "ok", "fine"),
    best2:::assumption_row("B", "warning", "bad", fix = "do this", see = "that")
  ))
  expect_named(
    rows,
    c("assumption", "status", "detail", "fix", "see", "source")
  )
  out <- paste(capture.output(print(rows)), collapse = "\n")
  expect_match(out, "1 hold, 1 needs attention, 0 for you to confirm")
  expect_match(out, "What to do: do this")
  expect_match(out, "See: that")
  # The warning is listed before what holds.
  expect_lt(regexpr("B", out), regexpr("A\n", out))
})

test_that("shrinkage checks flag effects that grow with the standard error", {
  withr::local_seed(3)
  se <- stats::runif(80, 0.05, 0.5)
  true <- 2 * se
  data <- data.frame(lift = true + stats::rnorm(80, 0, se), se = se)
  shrunk <- best_shrink(data, lift, se, effects = "nonparametric")
  checks <- best_assumptions(shrunk)
  row <- checks[grepl("standard errors", checks$assumption), ]
  expect_equal(row$status, "warning")
  expect_match(row$fix, "separately")
})

test_that("shrinkage checks describe how much true effects vary", {
  withr::local_seed(4)
  data <- data.frame(lift = stats::rnorm(60, 0, 0.1), se = 0.1)
  shrunk <- best_shrink(data, lift, se, effects = "nonparametric")
  checks <- best_assumptions(shrunk)
  row <- checks[grepl("spread of true effects", checks$assumption), ]
  expect_match(row$detail, "hardly be told apart")
})

test_that("the normal shape check flags skewed effects", {
  withr::local_seed(5)
  true <- stats::rexp(200, 2)
  shrink <- structure(list(
    experiments = tibble::tibble(
      estimate = true + stats::rnorm(200, 0, 0.05), std.error = 0.05
    ),
    distribution = tibble::tibble(median = c(0.5, 0.5, Inf)),
    effects = "normal"
  ), class = "best2_shrink")
  row <- best2:::shrink_shape_row(shrink)
  expect_equal(row$status, "warning")
  expect_null(best2:::shrink_shape_row(
    structure(list(effects = "t"), class = "best2_shrink")
  ))
})

test_that("decisions, power results and priors list their assumptions", {
  fit <- local_example_fit()
  decision <- best_decide(fit, rope = 1)
  expect_s3_class(best_assumptions(decision), "best2_assumptions")
  power <- structure(
    tibble::tibble(
      decision = "better", probability = 0.5, lower = 0.3, upper = 0.7
    ),
    n_sims = 20, class = c("best2_power", "tbl_df", "tbl", "data.frame")
  )
  checks <- best_assumptions(power)
  expect_equal(
    checks$status[grepl("enough simulations", checks$assumption)],
    "warning"
  )
  plain <- best_assumptions(best_priors())
  expect_false(any(grepl("contradicts", plain$assumption)))
  informed <- best_assumptions(best_priors(effect = prior_normal(0.1, 0.05)))
  expect_equal(
    informed$status[grepl("contradicts", informed$assumption)],
    "warning"
  )
  mixed <- best_assumptions(best_priors(
    effect = prior_mixture(prior_normal(0.1, 0.05), weight = 0.8)
  ))
  expect_equal(mixed$status[grepl("contradicts", mixed$assumption)], "ok")
})

test_that("every kind of fit lists its assumptions", {
  skip_on_cran()
  for (kind in c(
    "binomial", "lognormal", "hurdle", "one_group", "covariates",
    "classic"
  )) {
    a <- best_assumptions(local_kind_fit(kind))
    expect_s3_class(a, "best2_assumptions")
    expect_true(all(a$status %in% c("ok", "warning", "confirm")), label = kind)
    expect_true(any(grepl("independent|counts once", a$assumption)),
      label = kind
    )
    expect_output(print(a), "hold")
  }
})

test_that("covariate fits ask to confirm covariates measured before", {
  skip_on_cran()
  a <- best_assumptions(local_kind_fit("covariates"))
  expect_true(any(grepl("before assignment", a$assumption)))
})
