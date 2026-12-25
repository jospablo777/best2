skewed_arms <- function(n = 300, seed = 1) {
  withr::with_seed(seed, data.frame(
    g = rep(c("a", "b"), each = n), x = stats::rnorm(2 * n),
    y = stats::rgamma(2 * n, 0.5) + rep(c(0, 0.3), each = n)
  ))
}

test_that("skewed values widen the centers and say so", {
  skip_on_cran()
  data <- skewed_arms()
  expect_message(
    fit <- best_fit(data, y, g, reference = "a", seed = 1),
    class = "best2_message_centers_widened"
  )
  expect_named(fit$stretch, "b")
  expect_gt(fit$stretch, 1.2)
  expect_lt(fit$stretch, 1.7)
  expect_equal(
    fit$draws$difference, fit$draws$mu_treatment - fit$draws$mu_reference
  )
})

test_that("the stretched draws have the spread of repeated studies", {
  skip_on_cran()
  # The spread of the estimate over 60 studies against that of the draws.
  runs <- vapply(1:60, function(i) {
    # Two short chains: some fits ask for more draws of nu, which this test
    # does not read.
    fit <- suppressWarnings(suppressMessages(
      best_fit(skewed_arms(200, 100 + i), y, g,
        reference = "a", seed = i, sampler = best_sampler(chains = 2)
      )
    ))
    c(stats::median(fit$draws$difference), stats::sd(fit$draws$difference))
  }, numeric(2))
  ratio <- mean(runs[2, ]) / stats::sd(runs[1, ])
  # An SD from 60 values has a standard error of 9%.
  expect_gt(ratio, 0.78)
  expect_lt(ratio, 1.3)
})

test_that("symmetric values, the classic priors and prior fits stay as is", {
  skip_on_cran()
  normal <- withr::with_seed(2, data.frame(
    g = rep(c("a", "b"), each = 300), y = stats::rnorm(600)
  ))
  # By chance a fit can pass the limit by a little, without a message.
  expect_no_message(
    fit <- best_fit(normal, y, g, reference = "a", seed = 1),
    class = "best2_message_centers_widened"
  )
  expect_lt(fit$stretch %||% 1, 1.1)
  data <- skewed_arms()
  classic <- best_fit(data, y, g,
    reference = "a", priors = best_priors("classic"), seed = 1
  )
  expect_null(classic$stretch)
  prior <- best_fit(data, y, g, reference = "a", prior_only = TRUE, seed = 1)
  expect_null(prior$stretch)
})

test_that("the log likelihood follows the stretched draws", {
  skip_on_cran()
  data <- skewed_arms(150)
  for (covariate in c(FALSE, TRUE)) {
    fit <- suppressMessages(if (covariate) {
      best_fit(data, y, g, reference = "a", covariates = x, seed = 1)
    } else {
      best_fit(data, y, g, reference = "a", seed = 1)
    })
    expect_false(is.null(fit$stretch))
    rows <- rowSums(log_lik(fit, data))
    # Both hold the same likelihood, on the raw and the standardized scale.
    gap <- rows - fit$draws$log_lik
    expect_lt(diff(range(gap)), 1e-6)
  }
})

test_that("one group and three arms can be stretched", {
  skip_on_cran()
  data <- skewed_arms()
  one <- suppressMessages(best_fit(data, y, reference = 0, seed = 1))
  expect_gt(one$stretch, 1.1)
  expect_equal(one$draws$difference, one$draws$mu)
  data$g <- rep(c("a", "b", "c"), 200)
  three <- suppressMessages(best_fit(data, y, g, reference = "a", seed = 1))
  expect_named(three$stretch, c("b", "c"))
})

test_that("a chosen prior meets skewed values at their real precision", {
  skip_on_cran()
  data <- skewed_arms()
  free <- suppressMessages(best_fit(data, y, g, reference = "a", seed = 1))
  alone <- mean(free$draws$difference)
  spread <- stats::sd(free$draws$difference)
  expect_message(
    own <- best_fit(data, y, g,
      reference = "a", seed = 1,
      priors = best_priors(effect = prior_normal(alone + spread, spread))
    ),
    class = "best2_message_centers_widened"
  )
  # A prior worth as much as the data meets them halfway, with half of the
  # variance. The t model gave these data twice their weight.
  halfway <- (mean(own$draws$difference) - alone) / spread
  expect_gt(halfway, 0.42)
  expect_lt(halfway, 0.58)
  expect_equal(
    stats::sd(own$draws$difference), spread / sqrt(2),
    tolerance = 0.04
  )
  expect_equal(own$stretch, free$stretch, tolerance = 0.05)
  expect_match(
    paste(as.character(best_report(own)), collapse = " "),
    "without the prior on the effect"
  )
})

# Fits of four designs of skewed or outlying values, as functions of the prior.
skewed_designs <- function() {
  data <- skewed_arms(100)
  data$with_x <- data$y + 0.5 * data$x
  data$z <- rep(c("c", "a", "b", "b"), 50)
  # Two treatments of datasets::OrchardSprays, with 8 rows each and one outlier.
  sprays <- datasets::OrchardSprays
  sprays <- sprays[sprays$treatment %in% c("C", "D"), ]
  fit <- function(data, ...) {
    function(effect) {
      suppressMessages(suppressWarnings(best_fit(
        data, ...,
        seed = 1, priors = best_priors(effect = effect)
      )))
    }
  }
  list(
    `eight rows` = fit(sprays, decrease, treatment, reference = "C"),
    covariate = fit(data, with_x, g, reference = "a", covariates = x),
    `three arms` = fit(data, y, z, reference = "a"),
    `one group` = fit(data[1:60, ], y, reference = 0)
  )
}

test_that("the default prior gives the default answer when it is typed", {
  skip_on_cran()
  # Rows that weigh less against a chosen prior leave too little for nu and the
  # scales: with the eight rows the interval was 2.5 times as wide.
  designs <- skewed_designs()
  for (name in names(designs)) {
    free <- designs[[name]](NULL)
    prior <- fit_effect_prior(free)
    typed <- designs[[name]](prior_normal(prior$mean, prior$sd))
    expect_false(is.null(free$stretch))
    expect_equal(typed$stretch, free$stretch)
    for (k in seq_len(ncol(effects_draws(free)))) {
      a <- effects_draws(free)[, k]
      b <- effects_draws(typed)[, k]
      expect_equal(
        diff(posterior_interval(b, interval = "eti")),
        diff(posterior_interval(a, interval = "eti")),
        tolerance = 0.08, label = paste("the width of", name)
      )
      expect_lt(abs(mean(b) - mean(a)) / stats::sd(a), 0.12)
    }
  }
})

test_that("a prior narrower than the data keeps its width", {
  skip_on_cran()
  # The draws were stretched after the prior had acted, up to 1.6 times.
  designs <- skewed_designs()
  for (name in names(designs)) {
    free <- effects_draws(designs[[name]](NULL))[, 1]
    width <- 0.2 * stats::sd(free)
    own <- designs[[name]](prior_normal(mean(free), width))
    expect_equal(
      stats::sd(effects_draws(own)[, 1]) * sqrt(1 + 0.2^2) / width, 1,
      tolerance = 0.06, label = paste("the width of", name)
    )
  }
})

test_that("a chosen prior tells the run without it", {
  skip_on_cran()
  data <- skewed_arms(100)
  expect_warning(
    own <- suppressMessages(best_fit(data, y, g,
      reference = "a", seed = 1,
      priors = best_priors(effect = prior_normal(0, 0.05))
    )),
    class = "best2_warning_prior_conflict"
  )
  free <- suppressMessages(best_fit(data, y, g, reference = "a", seed = 1))
  without <- effect_of_data(own, 1, fit_effect_prior(own))
  right <- effect_of_data(free, 1, fit_effect_prior(free))
  expect_equal(without$estimate, right$estimate)
  expect_equal(normal_variance(without$variance, without$df), right$variance)
  expect_null(free$without_prior)
})

test_that("the bars of progress count the runs of a fit", {
  expect_equal(run_labels("sales", 1), "sales")
  expect_equal(run_labels("sales", 2), c("sales (1 of 2)", "sales (2 of 2)"))
  own <- best_priors(effect = prior_normal(0, 1))
  expect_equal(student_runs(best_priors(), FALSE), 1)
  expect_equal(student_runs(own, FALSE), 2)
  # The prior alone, and the normal model, which has nothing to stretch.
  expect_equal(student_runs(own, TRUE), 1)
  means <- best_priors(effect = prior_normal(0, 1), nu = prior_fixed(Inf))
  expect_equal(student_runs(means, FALSE), 1)
})

test_that("a prior far from a few symmetric rows gives the exact posterior", {
  skip_on_cran()
  # The pull of the prior passed for skewness, and the draws were stretched to
  # twice the SD of the posterior (validation/default-prior.R).
  y <- c(8.9, 9.6, 10, 10.4, 11.1)
  own <- suppressWarnings(best_fit(data.frame(y), y,
    reference = 0, seed = 1,
    priors = best_priors(effect = prior_normal(0, 2.5 * stats::sd(y)))
  ))
  unit <- stats::sd(y)
  at <- expand.grid(
    center = seq(-10, 20, by = 0.05), sigma = exp(seq(-3, 3.5, by = 0.05)),
    nu = 1 + stats::qexp((1:30 - 0.5) / 30, 1 / 29)
  )
  log_p <- stats::dnorm(at$center, 0, 2.5 * unit, log = TRUE) +
    stats::dnorm(at$sigma, 0, defaults$sigma_scale * unit, log = TRUE) -
    4 * log(at$sigma)
  for (value in y) {
    log_p <- log_p +
      stats::dt((value - at$center) / at$sigma, at$nu, log = TRUE)
  }
  p <- exp(log_p - max(log_p))
  p <- p / sum(p)
  center <- sum(p * at$center)
  spread <- sqrt(sum(p * (at$center - center)^2))
  draws <- own$draws$difference
  expect_null(own$stretch)
  expect_lt(abs(mean(draws) - center) / spread, 0.1)
  expect_equal(stats::sd(draws), spread, tolerance = 0.1)
})
