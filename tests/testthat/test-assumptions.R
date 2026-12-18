test_that("a fit lists its assumptions with a status each", {
  fit <- local_example_fit()
  a <- best_assumptions(fit)
  expect_s3_class(a, "best2_assumptions")
  expect_named(a, c("assumption", "status", "detail", "source"))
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
  plan <- best_plan(y, g, reference = "a", rope = 0.2, n = 400,
                    looks = best_looks(4), sd = 1)
  a <- best_assumptions(plan)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "ok")
  narrow <- best_plan(y, g, reference = "a", rope = 0.2, n = 40,
                      looks = best_looks(4), sd = 1,
                      priors = best_priors(effect = prior_normal(0, 0.2)))
  a <- best_assumptions(narrow)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "warning")
})

test_that("plans with few rows between looks are flagged", {
  plan <- best_plan(y, g, reference = "a", rope = 0.2, n = 12,
                    looks = best_looks(4), sd = 1)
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
               class = "best2_error_group_levels")
})
