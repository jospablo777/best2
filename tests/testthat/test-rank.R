rank_fit <- function(means, sd = 0.05, better = "higher", rope = c(-0.1, 0.1)) {
  k <- length(means)
  mu <- withr::with_seed(1, lapply(means, function(m) {
    stats::rnorm(4000, m, sd)
  }))
  draws <- c(
    stats::setNames(mu, paste0("mu[", seq_len(k), "]")),
    stats::setNames(
      rep(list(rep(1, 4000)), k), paste0("sigma[", seq_len(k), "]")
    ),
    stats::setNames(
      lapply(mu[-1], function(x) x - mu[[1]]),
      paste0("difference[", seq_len(k)[-1], "]")
    ),
    list(nu = rep(30, 4000))
  )
  fit <- new_test_fit(n_draws = 4000, rope = rope, better = better)
  fit$draws <- do.call(posterior::draws_df, draws)
  fit$arms <- tibble::tibble(
    arm = seq_len(k), name = LETTERS[seq_len(k)], n = rep(100L, k)
  )
  fit
}

test_that("ranks follow the centers and respect the direction", {
  fit <- rank_fit(c(0, 0.5, 0.2))
  r <- best_rank(fit)
  expect_equal(r$arm, c("B", "C", "A"))
  expect_gt(r$p_best[1], 0.99)
  expect_equal(unname(r$expected_rank), c(1, 2, 3), tolerance = 0.01)
  lower <- best_rank(rank_fit(c(0, 0.5, 0.2), better = "lower"))
  expect_equal(lower$arm, c("A", "C", "B"))
  pairwise <- attr(r, "pairwise")
  expect_equal(pairwise["B", "A"] + pairwise["A", "B"], 1)
  expect_output(print(r), "Arms ranked")
  expect_s3_class(autoplot(r), "ggplot")
})

test_that("the print says that a part of the lead is luck", {
  # The winner's curse of the best arm: validation/multiplicity.R.
  expect_output(print(best_rank(rank_fit(c(0, 0.5, 0.2)))), "lead is luck")
})

test_that("close arms share the chance of being near the best", {
  r <- best_rank(rank_fit(c(0.50, 0.48, 0.10), sd = 0.03))
  near <- stats::setNames(r$p_near_best, r$arm)
  expect_gt(near[["A"]], 0.95)
  expect_gt(near[["B"]], 0.95)
  expect_lt(near[["C"]], 0.01)
  # Probabilities of being best add up to one.
  expect_equal(sum(r$p_best), 1)
})

test_that("ranking needs two arms", {
  skip_on_cran()
  expect_error(best_rank(local_kind_fit("one_group")),
    class = "best2_error_unsupported"
  )
})

test_that("arms are selected under a false discovery rate and a capacity", {
  fit <- rank_fit(c(0, 0.5, 0.45, 0.12, 0.3), sd = 0.03)
  r <- best_rank(fit, fdr = 0.05)
  selected <- r$arm[r$selected]
  expect_setequal(selected, c("B", "C", "E"))
  capped <- best_rank(fit, fdr = 0.05, capacity = 2)
  expect_setequal(capped$arm[capped$selected], c("B", "C"))
  expect_true(is.na(r$p_beats_reference[r$arm == "A"]))
  no_rope <- rank_fit(c(0, 0.5, 0.2), rope = NULL)
  expect_error(best_rank(no_rope, fdr = 0.1), class = "best2_error_no_rope")
})

test_that("ranks of three arms print, with a false discovery rate", {
  three <- local_extra_fit("three")
  ranked <- best_rank(three, fdr = 0.1)
  expect_output(print(ranked), "best")
  close <- local_extra_fit("three")
  close$draws$`mu[3]` <- close$draws$`mu[2]`
  expect_output(print(best_rank(close)), "best")
})
