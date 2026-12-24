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

test_that("the rows give the stretch of the draws", {
  skip_on_cran()
  data <- skewed_arms(400)
  data$with_x <- data$y + 0.5 * data$x
  data$z <- rep(c("c", "a", "b", "b"), 200)
  narrow <- best_priors(effect = prior_normal(0, 1))
  pairs <- list(
    covariate = list(
      quote(with_x), quote(g),
      reference = "a", covariates = quote(x)
    ),
    three = list(quote(y), quote(z), reference = "a"),
    one = list(quote(y), reference = 0)
  )
  for (name in names(pairs)) {
    fit <- function(...) {
      suppressMessages(do.call(
        best_fit, c(list(data), pairs[[name]], list(seed = 1, ...))
      ))
    }
    expect_equal(
      fit(priors = narrow)$stretch, fit()$stretch,
      tolerance = 0.07, label = name
    )
  }
})
