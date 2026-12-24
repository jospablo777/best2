quick <- best_sampler(chains = 2, iter = 1500, warmup = 500, cores = 1)

test_that("the probability of the estimate is exact far from the prior", {
  # In the units of the outcome, as the checks read it.
  fit_prior <- function(prior) resolve_prior(prior, 1)
  normal <- fit_prior(prior_normal(0, 0.5))
  for (far in c(0, 0.3, 1, 3, 6)) {
    for (se in c(0.01, 0.5, 5)) {
      expect_equal(
        prior_tail(normal, far, se), 2 * stats::pnorm(-far / sqrt(0.25 + se^2)),
        tolerance = 1e-4
      )
    }
  }
  # Without an error it is the tail of the prior.
  heavy <- fit_prior(prior_student_t(0, 0.5, df = 3))
  expect_equal(prior_tail(heavy, 2, 0), 2 * stats::pt(-4, 3))
  # A prior and an error with heavy tails, against simulation.
  draws <- withr::with_seed(1, {
    0.5 * stats::rt(4e5, 3) + 0.7 * stats::rt(4e5, 4)
  })
  expect_equal(
    prior_tail(heavy, 2, 0.7, df = 4), mean(abs(draws) > 2),
    tolerance = 0.03
  )
  expect_equal(prior_conflict_text(1e-151), "less than 0.0001")
  expect_equal(prior_conflict_text(0.0234), "0.023")
})

test_that("the rows give the center of Yuen and its variance", {
  y <- withr::with_seed(2, stats::rt(23, 2))
  points <- tibble::tibble(value = y, weight = 1, ss = 0)
  center <- trimmed_center(points, 0.2)
  expect_equal(center$estimate, mean(y, trim = 0.2))
  cut <- floor(0.2 * 23)
  sorted <- sort(y)
  held <- pmin(pmax(y, sorted[cut + 1]), sorted[23 - cut])
  left <- 23 - 2 * cut
  expect_equal(
    center$variance, 22 * stats::var(held) / (left * (left - 1))
  )
  expect_equal(center$df, left - 1)
  # Without trimming, the mean and its squared standard error.
  plain <- trimmed_center(points, 0)
  expect_equal(plain$estimate, mean(y))
  expect_equal(plain$variance, stats::var(y) / 23)
  # Repeated values are one row with a weight.
  repeated <- tibble::tibble(value = c(1, 2, 5), weight = c(4, 3, 3), ss = 0)
  every <- rep(c(1, 2, 5), c(4, 3, 3))
  expect_equal(
    trimmed_center(repeated, 0.2),
    trimmed_center(tibble::tibble(value = every, weight = 1, ss = 0), 0.2)
  )
})

test_that("a prior that ignores the data is found however narrow it is", {
  skip_on_cran()
  # Ten penguins of 4.9 kg, in grams (Gorman, Williams & Fraser, 2014). With a
  # narrow prior the posterior repeats it, and the check used to say "ok".
  weights <- data.frame(
    y = c(5000, 4750, 5950, 4950, 5050, 4200, 4450, 5000, 4750, 4700)
  )
  for (sd in c(1, 50, 462, 1000)) {
    expect_warning(
      fit <- suppressWarnings(
        best_fit(weights, y,
          seed = 1, sampler = quick,
          priors = best_priors(effect = prior_normal(0, sd))
        ),
        classes = "best2_warning_convergence"
      ),
      "contradict each other",
      class = "best2_warning_prior_conflict"
    )
    expect_equal(check_prior_conflict(fit)$status, "warning")
  }
  expect_true("best2_warning_prior_conflict" %in% fit$notes$class)
  # A prior that has room for the data, and the default one.
  expect_no_warning(best_fit(weights, y,
    seed = 1, sampler = quick,
    priors = best_priors(effect = prior_normal(0, 5000))
  ))
  expect_no_warning(fit <- best_fit(weights, y, seed = 1, sampler = quick))
  expect_null(prior_conflict(fit))
})

test_that("the conflict is found in every family and design", {
  skip_on_cran()
  data <- withr::with_seed(3, {
    n <- 60
    d <- data.frame(
      id = rep(seq_len(n), 2), g = rep(c("a", "b"), each = n),
      x = stats::rnorm(2 * n)
    )
    d$y <- 3 * d$x + 4 * (d$g == "b") + stats::rnorm(2 * n)
    d$rate <- stats::rbinom(2 * n, 1, ifelse(d$g == "b", 0.8, 0.2))
    d$count <- stats::rpois(2 * n, ifelse(d$g == "b", 9, 3))
    d
  })
  narrow <- best_priors(effect = prior_normal(0, 0.05))
  conflicts <- function(...) {
    fit <- NULL
    expect_warning(
      fit <- suppressMessages(best_fit(data, ...,
        reference = "a", seed = 1, sampler = quick, priors = narrow
      )),
      class = "best2_warning_prior_conflict"
    )
    unname(prior_conflict(fit)$data$estimate)
  }
  sample <- function(column) unname(tapply(data[[column]], data$g, mean))
  expect_equal(conflicts(y, g, family = "mean"), 4, tolerance = 0.3)
  expect_equal(conflicts(y, g, covariates = x), 4, tolerance = 0.15)
  expect_equal(conflicts(y, g, pair = id), 4, tolerance = 0.3)
  expect_equal(
    conflicts(rate, g, family = "binomial"),
    diff(stats::qlogis(sample("rate"))),
    tolerance = 0.05
  )
  expect_equal(
    conflicts(count, g, family = "count"), diff(log(sample("count"))),
    tolerance = 0.02
  )
})

test_that("a prior that is right rings in few fits", {
  skip_on_cran()
  # validation/prior-conflict.R measures the rate; here, that it isn't high.
  rings <- withr::with_seed(4, vapply(1:60, function(i) {
    sd <- 10^stats::runif(1, -1.5, 0.5)
    y <- c(stats::rnorm(8), stats::rnorm(8, stats::rnorm(1, 0, sd)))
    fit <- list(
      arms = tibble::tibble(name = c("a", "b"), n = 8),
      points = tibble::tibble(
        arm = rep(c("a", "b"), each = 8), value = y, weight = 1, ss = 0
      ),
      priors = best_priors(effect = prior_normal(0, sd))
    )
    rows <- effect_of_rows(fit, 1)
    prior_tail(
      prior_normal(0, sd), abs(rows$estimate), sqrt(rows$variance), rows$df
    ) < 0.01
  }, logical(1)))
  expect_lte(sum(rings), 4)
})
