# Four arms with known draws: each center is normal around `center`.
known_arms <- function(center = c(10, 10, 11, 13), sd = 0.5, n = 4000) {
  k <- length(center)
  draws <- withr::with_seed(4, vapply(center, function(m) {
    stats::rnorm(n, m, sd)
  }, numeric(n)))
  names <- variable_names(k)
  columns <- c(
    stats::setNames(as.list(as.data.frame(draws)), names$mu),
    stats::setNames(rep(list(rep(1, n)), k), names$sigma),
    stats::setNames(
      as.list(as.data.frame(draws[, -1, drop = FALSE] - draws[, 1])),
      if (k == 2) "difference" else paste0("difference[", 2:k, "]")
    ),
    list(nu = rep(Inf, n))
  )
  structure(
    list(
      schema = fit_schema, draws = do.call(posterior::draws_df, columns),
      arms = tibble::tibble(
        arm = seq_len(k), name = letters[seq_len(k)], n = 50L,
        role = c("reference", rep("treatment", k - 1))
      ),
      names = list(outcome = "y", group = "g", covariates = character()),
      rope = NULL, better = "higher", priors = best_priors(),
      prior_only = FALSE, diagnostics = list(converged = TRUE)
    ),
    class = "best2_fit"
  )
}

test_that("every pair appears once with the difference of its arms", {
  fit <- known_arms()
  out <- best_pairs(fit)
  expect_equal(nrow(out), 6)
  expect_equal(paste(out$arm, out$versus), c(
    "b a", "c a", "d a", "c b", "d b", "d c"
  ))
  centers <- arm_centers(fit)
  row <- out[out$arm == "d" & out$versus == "b", ]
  d <- centers[, "d"] - centers[, "b"]
  expect_equal(row$median, stats::median(d))
  expect_equal(c(row$lower, row$upper), posterior_interval(d))
  expect_equal(row$p_higher, mean(d > 0))
  expect_false("decision" %in% names(out))
})

test_that("pairs with the reference agree with best_effects()", {
  fit <- known_arms()
  out <- best_pairs(fit)
  fit$contrasts <- tibble::tibble(
    variable = paste0("difference[", 2:4, "]"), treatment = letters[2:4],
    reference = "a"
  )
  for (k in 1:3) {
    row <- out[out$arm == letters[k + 1] & out$versus == "a", ]
    centers <- arm_centers(fit)
    expect_equal(row$median, stats::median(centers[, k + 1] - centers[, 1]))
  }
})

test_that("the band holds all the pairs at once and contains the intervals", {
  fit <- known_arms()
  out <- best_pairs(fit, interval = "eti")
  centers <- arm_centers(fit)
  index <- utils::combn(4, 2)
  d <- centers[, index[2, ]] - centers[, index[1, ]]
  inside <- t(d) >= out$band_lower & t(d) <= out$band_upper
  expect_equal(mean(apply(inside, 2, all)), 0.95, tolerance = 0.002)
  expect_true(all(out$band_lower < out$lower & out$band_upper > out$upper))
})

test_that("decisions follow the ROPE and the direction that is better", {
  fit <- known_arms()
  row <- function(out) out$decision[out$arm == "d" & out$versus == "a"]
  expect_equal(row(best_pairs(fit, rope = 1)), "better")
  fit$better <- "lower"
  expect_equal(row(best_pairs(fit, rope = 1)), "worse")
  same <- best_pairs(known_arms(c(10, 10), sd = 0.05), rope = 1)
  expect_equal(same$decision, "equivalent")
  out <- best_pairs(fit, rope = 1)
  expect_equal(out$p_below + out$p_inside + out$p_above, rep(1, 6))
})

test_that("pooling gives the posterior of its formulas", {
  y <- c(0, 0.4, 1, 2.2, 0.9)
  s <- c(0.5, 0.4, 0.6, 0.5, 0.3)
  n <- 2e5
  centers <- withr::with_seed(1, vapply(1:5, function(j) {
    z <- stats::rnorm(n)
    y[j] + s[j] * (z - mean(z)) / stats::sd(z)
  }, numeric(n)))
  pooled <- withr::with_seed(2, pool_arms(centers))
  # The same posterior by brute force on a grid of mu and tau.
  grid <- expand.grid(
    mu = seq(-30, 32, length.out = 1241), tau = (1:600 - 0.5) / 20
  )
  tau2 <- grid$tau^2
  log_weight <- 0
  for (j in 1:5) {
    log_weight <- log_weight +
      stats::dnorm(y[j], grid$mu, sqrt(s[j]^2 + tau2), log = TRUE)
  }
  weight <- exp(log_weight - max(log_weight))
  weight <- weight / sum(weight)
  exact <- vapply(1:5, function(j) {
    toward <- s[j]^2 / (s[j]^2 + tau2)
    sum(weight * (toward * grid$mu + (1 - toward) * y[j]))
  }, numeric(1))
  expect_equal(unname(colMeans(pooled)), exact, tolerance = 0.01)
})

test_that("pooling pulls like arms together and leaves clear winners", {
  alike <- best_pairs(known_arms(c(10, 10.2, 9.9, 10.1)), pool = TRUE)
  apart <- best_pairs(known_arms(c(10, 20, 30, 40)), pool = TRUE)
  expect_gt(attr(alike, "pulled"), 0.3)
  expect_lt(attr(apart, "pulled"), 0.02)
  expect_identical(
    alike, best_pairs(known_arms(c(10, 10.2, 9.9, 10.1)), pool = TRUE)
  )
})

test_that("best_pairs() explains wrong input, prints and draws", {
  fit <- known_arms()
  bad <- "best2_error_bad_argument"
  expect_error(best_pairs(known_arms(c(1, 2)), pool = TRUE), class = bad)
  expect_error(best_pairs(fit, pool = NA), class = bad)
  expect_error(best_pairs(fit, threshold = 2), class = "best2_error_mass")
  out <- best_pairs(fit, rope = 1, pool = TRUE)
  text <- cli::ansi_strip(capture.output(print(out)))
  expect_match(text[1], "6 pairs by y")
  expect_match(text, "95% HDI", all = FALSE)
  expect_match(text, "when all are judged at once", all = FALSE)
  expect_match(text, "of the way to their common mean", all = FALSE)
  plot <- autoplot(out)
  expect_match(plot$labels$title, "of 6 pairs differ")
  expect_no_error(ggplot2::ggplot_build(plot))
})

test_that("each row of pairs has the decimals of the print of the fit", {
  # Half-widths near 120: no decimals, as in "33 [-83, 150]".
  fit <- known_arms(center = c(3700, 3733, 5076), sd = 60)
  text <- cli::ansi_strip(capture.output(print(best_pairs(fit))))
  rows <- grep(" - ", text, value = TRUE)
  expect_length(rows, 3)
  expect_no_match(rows, "[0-9]\\.[0-9]")
  expect_match(rows, "1,3[0-9]{2}  \\[", all = FALSE)
})

test_that("best_pairs() needs two arms", {
  expect_error(
    best_pairs(local_kind_fit("one_group")),
    class = "best2_error_unsupported"
  )
})
