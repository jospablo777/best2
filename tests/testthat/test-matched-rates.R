answers_of <- function(a, b, ...) {
  n <- length(a)
  data.frame(
    item = rep(seq_len(n), 2),
    model = factor(rep(c("old", "new"), each = n), c("old", "new")),
    right = c(a, b), ...
  )
}

test_that("paired rates have the posterior of the Dirichlet of the patterns", {
  # 100 units: 60 right in both, 15 only new, 5 only old, 20 in neither.
  a <- c(rep(1, 60), rep(0, 15), rep(1, 5), rep(0, 20))
  b <- c(rep(1, 60), rep(1, 15), rep(0, 5), rep(0, 20))
  fit <- best_fit(answers_of(a, b), right, model,
    pair = item, family = "binomial", seed = 1
  )
  d <- fit$draws$difference
  # Each pattern has prior weight 1/2: the difference has mean
  # (15 - 5) / (100 + 2).
  expect_lt(abs(mean(d) - 10 / 102), 4 * posterior::mcse_mean(d))
  expect_equal(fit$arms$successes, c(65, 75))
  expect_equal(fit$matched$units, 100)
  expect_s3_class(best_decide(fit, rope = 0.02), "best2_decision")
})

test_that("pairing narrows the interval when the arms agree", {
  withr::local_seed(2)
  z <- stats::rnorm(500)
  a <- as.numeric(z + stats::rnorm(500, 0, 0.3) > -0.5)
  b <- as.numeric(z + stats::rnorm(500, 0, 0.3) > -0.6)
  paired <- best_fit(answers_of(a, b), right, model,
    pair = item, family = "binomial", seed = 1
  )
  apart <- best_fit(answers_of(a, b), right, model,
    family = "binomial", priors = best_priors("independent"), seed = 1
  )
  width <- function(fit) diff(posterior_interval(fit$draws$difference))
  expect_lt(width(paired), 0.8 * width(apart))
})

test_that("few units that differ are told", {
  a <- c(rep(1, 45), 0, rep(0, 4))
  b <- c(rep(1, 45), 1, rep(0, 4))
  expect_message(
    best_fit(answers_of(a, b), right, model,
      pair = item, family = "binomial", seed = 1
    ),
    class = "best2_message_few_discordant"
  )
})

test_that("three arms on the same units", {
  withr::local_seed(3)
  n <- 300
  z <- stats::rnorm(n)
  d <- data.frame(
    item = rep(seq_len(n), 3),
    model = factor(rep(c("a", "b", "c"), each = n), c("a", "b", "c")),
    right = as.numeric(rep(z, 3) + stats::rnorm(3 * n, 0, 0.5) > 0)
  )
  fit <- suppressMessages(
    best_fit(d, right, model, pair = item, family = "binomial", seed = 1)
  )
  expect_equal(nrow(fit$arms), 3)
  expect_equal(nrow(best_pairs(fit)), 3)
})

test_that("paired rates check their input", {
  a <- rep(c(1, 0), 10)
  data <- answers_of(a, rev(a))
  fit <- function(data, ...) {
    best_fit(data, right, model, pair = item, family = "binomial", ...)
  }
  odd <- data
  odd$right[1] <- 2
  expect_error(fit(odd), class = "best2_error_outcome_type")
  gap <- data
  gap$item[1] <- NA
  expect_error(fit(gap), class = "best2_error_missing_values")
  twice <- data
  twice$item[2] <- 1
  expect_error(fit(twice), class = "best2_error_bad_argument")
  expect_error(
    fit(data, priors = best_priors(effect = prior_normal(0, 1))),
    class = "best2_error_unsupported"
  )
  many <- data.frame(
    item = rep(1:5, 11), model = rep(letters[1:11], each = 5),
    right = rep(c(0, 1, 1, 0, 1), 11)
  )
  expect_error(
    best_fit(many, right, model,
      pair = item, family = "binomial", reference = "a"
    ),
    class = "best2_error_unsupported"
  )
  lost <- data[-1, ]
  expect_message(fit(lost), class = "best2_message_pairs_dropped")
  prior <- suppressMessages(fit(data, prior_only = TRUE))
  expect_equal(mean(prior$draws$difference), 0, tolerance = 0.02)
})

test_that("paired rates print and report their pairing", {
  a <- rep(c(1, 0, 1, 1), 25)
  b <- rep(c(1, 1, 0, 1), 25)
  fit <- suppressMessages(best_fit(answers_of(a, b), right, model,
    pair = item, family = "binomial", seed = 1
  ))
  expect_output(print(fit), "Paired by item")
  text <- paste(format(suppressMessages(best_report(fit))), collapse = " ")
  expect_match(gsub("\\s+", " ", text), "same 100 units")
})

test_that("pooling refuses arms measured on the same units", {
  withr::local_seed(4)
  n <- 200
  z <- stats::rnorm(n)
  d <- data.frame(
    item = rep(seq_len(n), 3),
    model = factor(rep(c("a", "b", "c"), each = n), c("a", "b", "c")),
    right = as.numeric(rep(z, 3) + stats::rnorm(3 * n, 0, 0.5) > 0)
  )
  fit <- suppressMessages(
    best_fit(d, right, model, pair = item, family = "binomial", seed = 1)
  )
  expect_error(best_pairs(fit, pool = TRUE), class = "best2_error_unsupported")
  expect_s3_class(best_rank(fit), "best2_rank")
})

test_that("the rank of paired arms points to a fresh test, not to pooling", {
  withr::local_seed(5)
  n <- 200
  z <- stats::rnorm(n)
  d <- data.frame(
    item = rep(seq_len(n), 3),
    model = factor(rep(c("a", "b", "c"), each = n), c("a", "b", "c")),
    right = as.numeric(rep(z, 3) + stats::rnorm(3 * n, 0, 0.5) > 0)
  )
  fit <- suppressMessages(
    best_fit(d, right, model, pair = item, family = "binomial", seed = 1)
  )
  out <- capture.output(print(best_rank(fit)))
  expect_no_match(paste(out, collapse = " "), "pool = TRUE")
})

test_that("sensitivity of paired rates changes the weight of the prior", {
  a <- rep(c(1, 0, 1, 1, 0), 40)
  b <- rep(c(1, 1, 0, 1, 1), 40)
  fit <- suppressMessages(best_fit(answers_of(a, b), right, model,
    pair = item, family = "binomial", rope = 0.02, seed = 1
  ))
  out <- best_sensitivity(fit, method = "refit")
  expect_equal(nrow(out), 3)
  expect_match(out$prior[1], "default")
  # The default row is the fit itself.
  expect_equal(out$median[1], stats::median(fit$draws$difference))
  expect_error(
    best_sensitivity(fit,
      method = "refit", priors = list(x = best_priors())
    ),
    class = "best2_error_unsupported"
  )
})

test_that("the classical result of paired rates is the paired t test", {
  withr::local_seed(6)
  n <- 1000
  z <- stats::rnorm(n)
  a <- as.numeric(z + stats::rnorm(n, 0, 0.5) > 0)
  b <- as.numeric(z + stats::rnorm(n, 0, 0.5) > -0.08)
  data <- answers_of(a, b)
  fit <- suppressMessages(best_fit(data, right, model,
    pair = item, family = "binomial", rope = 0.02, seed = 1
  ))
  out <- best_frequentist(fit)
  t <- stats::t.test(b, a, paired = TRUE)
  expect_equal(out$method, "Paired t")
  expect_equal(out$estimate, unname(t$estimate))
  expect_equal(c(out$lower, out$upper), as.numeric(t$conf.int))
  expect_equal(out$p_value, t$p.value)
  # The paired t and the Dirichlet agree, so the check doesn't ring.
  checks <- best_check(fit, data)
  expect_equal(checks$status[grepl("^frequentist", checks$check)], "ok")
})

test_that("paired rates list their own assumptions", {
  a <- c(rep(1, 45), 0, rep(0, 4))
  b <- c(rep(1, 45), 1, rep(0, 4))
  data <- answers_of(a, b)
  fit <- suppressMessages(best_fit(data, right, model,
    pair = item, family = "binomial", seed = 1
  ))
  rows <- best_assumptions(fit)
  expect_equal(
    rows$status[rows$assumption == "Enough units separate the arms."],
    "warning"
  )
  expect_false(any(grepl("assigned to the arms", rows$assumption)))
  expect_error(
    best_assumptions(fit, data = data, cluster = item),
    class = "best2_error_unsupported"
  )
})
