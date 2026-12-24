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
    unname(prior_conflict(fit)$estimate)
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

test_that("the rows count the sampling of the covariates", {
  skip_on_cran()
  # Slopes of 0 and 2: the effect in the population has twice the variance of
  # the one at the sample mean of x (Lin, 2013, p. 307). With more than 1,000
  # rows the slopes come before the model.
  n <- 1100
  data <- withr::with_seed(7, {
    x <- stats::rnorm(2 * n)
    g <- rep(c("a", "b"), each = n)
    data.frame(g, x, y = (g == "b") * 2 * x + stats::rnorm(2 * n))
  })
  fit <- suppressMessages(best_fit(data, y, g,
    reference = "a", covariates = x, seed = 1, family = "mean"
  ))
  # From least squares: a line per arm, and the slopes at the variance of x.
  lines <- lapply(split(data, data$g), function(d) stats::lm(y ~ x, d))
  spread <- vapply(lines, stats::sigma, numeric(1))
  slopes <- vapply(lines, function(l) stats::coef(l)[["x"]], numeric(1))
  expect_equal(
    effects_of_rows(fit)$covariance[1],
    sum(spread^2 / n) + diff(slopes)^2 * stats::var(data$x) / (2 * n),
    tolerance = 0.02, ignore_attr = TRUE
  )
})

test_that("a prior that is right rings in few fits", {
  skip_on_cran()
  # validation/prior-conflict.R measures the rate; here, that it isn't high for
  # the trimmed means, which fits of the t model saved before 0.3.2 need.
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
    rows <- effects_of_rows(fit)
    prior_tail(
      prior_normal(0, sd), abs(rows$estimate), sqrt(rows$covariance[1]), rows$df
    ) < 0.01
  }, logical(1)))
  expect_lte(sum(rings), 4)
})

test_that("covariates of many rows are taken out once", {
  skip_on_cran()
  # More than 1,000 rows per arm, and arms that differ in the covariate by
  # chance. The prior is right; until 0.3.2 the fit said that it contradicts
  # the data, which "say -0.03".
  data <- withr::with_seed(3, {
    n <- 1500
    x <- stats::rnorm(2 * n, rep(c(0, 0.1), each = n))
    g <- rep(c("a", "b"), each = n)
    data.frame(
      g, x,
      y = 0.9 * x + 0.02 * (g == "b") +
        stats::rnorm(2 * n, 0, 0.4)
    )
  })
  fit <- function(effect) {
    best_fit(data, y, g,
      reference = "a", covariates = x, seed = 1, sampler = quick,
      priors = best_priors(effect = effect)
    )
  }
  squares <- stats::lm(y ~ g * scale(x), data)
  right <- summary(squares)$coefficients["gb", 1:2]
  own <- suppressMessages(fit(prior_normal(0.02, 0.004)))
  expect_false("best2_warning_prior_conflict" %in% own$notes$class)
  for (without in list(effects_of_data(own), effects_of_rows(own))) {
    expect_lt(abs(without$estimate - right[1]), 0.5 * right[2])
    expect_equal(sqrt(without$covariance[1]), right[[2]], tolerance = 0.15)
  }
  expect_warning(
    suppressMessages(fit(prior_normal(0.3, 0.004))),
    class = "best2_warning_prior_conflict"
  )
})

test_that("a prior on the logs is compared with the logs", {
  skip_on_cran()
  data <- withr::with_seed(5, {
    n <- 300
    y <- stats::rlnorm(2 * n, rep(c(3, 3.5), each = n))
    data.frame(
      g = rep(c("a", "b"), each = n), y,
      revenue = y * stats::rbinom(2 * n, 1, 0.5)
    )
  })
  narrow <- best_priors(effect = prior_normal(0, 0.03))
  right <- best_priors(effect = prior_normal(0.5, 0.03))
  fit <- function(priors, ...) {
    best_fit(data, ...,
      group = g, reference = "a", seed = 1, sampler = quick, priors = priors
    )
  }
  expect_warning(
    spend <- suppressMessages(fit(narrow, outcome = y, family = "lognormal")),
    "difference of the logs",
    class = "best2_warning_prior_conflict"
  )
  check <- suppressWarnings(best_check(spend))
  expect_equal(check$status[check$check == "prior_conflict"], "warning")
  expect_warning(
    suppressMessages(fit(narrow, outcome = revenue, family = "hurdle")),
    class = "best2_warning_prior_conflict"
  )
  agrees <- suppressMessages(fit(right, outcome = y, family = "lognormal"))
  expect_false("best2_warning_prior_conflict" %in% agrees$notes$class)
})

test_that("a mixture is weighed on the scale of its prior", {
  skip_on_cran()
  # The history says that such changes do next to nothing, and the data say
  # 0.44 in log odds. Until 0.3.2 the check read the difference in rates,
  # 0.05, and the history kept 98% of the weight.
  history <- best_priors(effect = prior_mixture(
    prior_normal(0, 0.05), prior_normal(0, 1),
    weight = 0.8
  ))
  rates <- data.frame(
    g = c("a", "b", "c"), hits = c(400, 400, 600), n = 4000
  )
  fit <- suppressMessages(best_fit(rates, hits, g,
    reference = "a", trials = n, family = "binomial", seed = 1,
    priors = history
  ))
  weights <- mixture_weights(fit)
  expect_lt(weights[["posterior"]], 0.01)
  expect_equal(weights[["k"]], 2)
  row <- check_prior_conflict(fit)
  expect_equal(row$status, "warning")
  expect_match(row$detail, "keeps <1% after the data for c - a")
})

test_that("the priors of the other arms come out too", {
  skip_on_cran()
  # The chickens fed with sunflower seeds weigh 5 g more than those fed with
  # casein. With the six feeds in one fit version 0.3.1 took 84 g for the data,
  # because the prior of the other feeds had moved the reference.
  feeds <- suppressWarnings(best_fit(chickwts, weight, feed,
    reference = "casein", seed = 1, sampler = quick,
    priors = best_priors(effect = prior_normal(0, 30))
  ))
  k <- match("sunflower", feeds$contrasts$treatment)
  data <- effect_of_data(feeds, k, fit_effect_prior(feeds))
  means <- tapply(chickwts$weight, chickwts$feed, mean)
  gap <- means[["sunflower"]] - means[["casein"]]
  expect_lt(abs(data$estimate - gap), 0.6 * sqrt(data$variance))

  # A prior wide enough to be divided out, whose middle is 3 standard errors
  # away. Taking out only the prior of each contrast left half of one.
  arms <- withr::with_seed(8, data.frame(
    g = rep(letters[1:5], each = 100), y = stats::rnorm(500)
  ))
  se <- sqrt(2 / 100)
  fit <- function(...) {
    suppressMessages(best_fit(arms, y, g,
      reference = "a", seed = 1, family = "mean", ...
    ))
  }
  own <- fit(priors = best_priors(effect = prior_normal(3 * se, 2.5 * se)))
  without <- effects_of_data(own)
  expect_false(without$rows)
  free <- fit()
  expect_equal(
    without$estimate, colMeans(effects_draws(free)),
    tolerance = 0.15 * se / max(abs(without$estimate))
  )
  expect_equal(
    unname(sqrt(diag(without$covariance))),
    apply(effects_draws(free), 2, stats::sd),
    tolerance = 0.06
  )
})

test_that("few rows can contradict a prior", {
  skip_on_cran()
  # The trimmed means kept 3 of every 5 rows, and with so few degrees of freedom
  # hardly any prior looked far. The check now reads the fit without the prior.
  conflict <- function(...) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      ...,
      seed = 1, sampler = quick
    )))
    expect_true("best2_warning_prior_conflict" %in% fit$notes$class)
    prior_conflict(fit)
  }
  # A mean of 1 with a standard error of 0.1.
  five <- data.frame(y = c(0.65, 0.85, 1.05, 1.2, 1.25))
  one <- conflict(five, y,
    reference = 0, priors = best_priors(effect = prior_normal(0, 0.05))
  )
  expect_lt(abs(one$estimate - 1), 0.05)
  # Cars with 5 gears do 3 miles per gallon less than those with 4. Somebody
  # expects 17 more.
  cars <- datasets::mtcars
  cars <- data.frame(
    miles = cars$mpg, gears = paste(cars$gear, "gears")
  )[cars$gear > 3, ]
  two <- conflict(cars, miles, gears,
    reference = "4 gears", priors = best_priors(effect = prior_normal(17, 2))
  )
  expect_lt(two$estimate, 0)
})

test_that("a fit with two peaks is sent to its prior", {
  skip_on_cran()
  # Gas used in one house before and after the insulation of its walls, by the
  # temperature outside: 56 weeks (MASS::whiteside).
  weeks <- data.frame(
    gas = c(
      7.2, 6.9, 6.4, 6.0, 5.8, 5.8, 5.6, 4.7, 5.8, 5.2, 4.9, 4.9, 4.3, 4.4,
      4.5, 4.6, 3.7, 3.9, 4.2, 4.0, 3.9, 3.5, 4.0, 3.6, 3.1, 2.6,
      4.8, 4.6, 4.7, 4.0, 4.2, 4.2, 4.1, 4.0, 3.5, 3.2, 3.9, 3.5, 3.7, 3.5,
      3.5, 3.7, 3.5, 3.4, 3.7, 4.0, 3.6, 3.7, 2.8, 3.0, 2.8, 2.6, 2.7, 2.8,
      1.3, 1.5
    ),
    temperature = c(
      -0.8, -0.7, 0.4, 2.5, 2.9, 3.2, 3.6, 3.9, 4.2, 4.3, 5.4, 6.0, 6.0, 6.0,
      6.2, 6.3, 6.9, 7.0, 7.4, 7.5, 7.5, 7.6, 8.0, 8.5, 9.1, 10.2,
      -0.7, 0.8, 1.0, 1.4, 1.5, 1.6, 2.3, 2.5, 2.5, 3.1, 3.9, 4.0, 4.0, 4.2,
      4.3, 4.6, 4.7, 4.9, 4.9, 4.9, 5.0, 5.3, 6.2, 7.1, 7.2, 7.5, 8.0, 8.7,
      8.8, 9.7
    ),
    walls = rep(c("before", "after"), c(26, 30))
  )
  # The four chains fall in different peaks with about half of the seeds: 196 of
  # 360. The warning about the prior comes with all of them.
  for (seed in 1:12) {
    fit <- suppressWarnings(best_fit(weeks, gas, walls,
      reference = "before", covariates = temperature, seed = seed,
      priors = best_priors(effect = prior_normal(0, 0.01))
    ))
    notes <- best_notes(fit)
    expect_true("best2_warning_prior_conflict" %in% notes$class)
    peaks <- notes$message[notes$class == "best2_warning_not_converged"]
    if (length(peaks) > 0) {
      break
    }
  }
  expect_length(peaks, 1)
  expect_match(peaks, "conflict between your prior and the data")
})

# Ozone in New York in May and in July, adjusted for the temperature, which was
# 18 degrees higher in July.
ozone <- function() {
  days <- datasets::airquality
  days <- days[days$Month %in% c(5, 7) & !is.na(days$Ozone), ]
  data.frame(
    ozone = days$Ozone, month = ifelse(days$Month == 5, "May", "July"),
    temperature = days$Temp
  )
}

test_that("with covariates a second fit says what the data do", {
  skip_on_cran()
  fit <- function(effect, ...) {
    suppressMessages(suppressWarnings(best_fit(
      ozone(), ozone, month,
      reference = "May", covariates = temperature, seed = 1, sampler = quick,
      priors = best_priors(effect = effect), ...
    )))
  }
  for (family in c("student", "lognormal")) {
    free <- fit(NULL, family = family)
    expect_null(free$without_prior)
    middle <- mean(effect_draws(free, 1))
    se <- stats::sd(effect_draws(free, 1))
    # The slope followed the center: with the rows adjusted by the slope of
    # this fit, the data "said" another 7 standard errors.
    own <- fit(prior_normal(middle + 10 * se, 0.5 * se), family = family)
    expect_false(is.null(own$without_prior))
    data <- effect_of_data(own, 1, fit_effect_prior(own))
    right <- effect_of_data(free, 1, fit_effect_prior(free))
    expect_equal(data$estimate, right$estimate)
    expect_equal(normal_variance(data$variance, data$df), right$variance)
    said <- function(fit) {
      difference_of_data(fit, contrast_draws(fit, 1)$difference, 1)
    }
    expect_equal(said(own), said(free), tolerance = 1e-8)
    expect_lt(prior_conflict(own)$p, 1e-6)
    # A prior with room for the data comes out of the draws. The t model runs
    # without it in any case.
    wide <- fit(prior_normal(middle, 3 * se), family = family)
    expect_equal(is.null(wide$without_prior), family == "lognormal")
  }
  # Fits of older versions don't have it: each contrast leaves out its prior.
  own$without_prior <- NULL
  expect_false(effects_of_data(own)$rows)
})

test_that("the second fit has the rows and the error of the first", {
  skip_on_cran()
  days <- ozone()
  days$ozone <- round(days$ozone, -1)
  days$temperature <- round(days$temperature / 5) * 5
  table <- dplyr::count(days, ozone, month, temperature, name = "times")
  fit <- function(data, ...) {
    suppressMessages(suppressWarnings(best_fit(
      data, ozone, month, ...,
      reference = "May", covariates = temperature, seed = 1, sampler = quick,
      priors = best_priors(effect = prior_normal(0, 0.1)), family = "mean"
    )))
  }
  rows <- fit(days[order(days$ozone, days$month, days$temperature), ])
  sums <- fit(dplyr::arrange(table, ozone, month, temperature), weights = times)
  expect_equal(
    sums$without_prior$estimate, rows$without_prior$estimate,
    tolerance = 0.05
  )
  bf <- best_bayes_factor(rows, prior = prior_normal(0, 30))
  expect_gt(bf$log_bf10_mcse, 0)
  expect_lt(bf$log_bf10_mcse, 0.2)
})
