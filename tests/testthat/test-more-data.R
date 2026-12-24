test_that("the value of data reproduces the example of Datadog", {
  # Datadog (2026): control 10%, treatment 10.3%, 10,000 subjects each, normal
  # prior with SD 0.05 on the relative lift. Regret 0.00625; another 10,000
  # subjects after 20,000 are worth 0.00104.
  se <- 0.0433
  v <- 1 / (1 / se^2 + 1 / 0.05^2)
  state <- list(
    gain = v * 0.03 / se^2, variance = v, row_variance = se^2 * 20000,
    share = 0.5
  )
  expect_equal(value_at_spread(state$gain, sqrt(v)), 0.00625, tolerance = 0.01)
  expect_equal(value_of_rows(state, 10000)$value, 0.00104, tolerance = 0.01)
})

test_that("before any data the best size is that of Feit and Berman", {
  # Their equation (10), with response SD s and SD sigma of each mean.
  for (case in list(c(1000, 1, 0.1), c(1e5, 0.2, 0.03), c(1e6, 90, 5))) {
    reach <- case[1]
    s <- case[2]
    sigma <- case[3]
    r <- (s / sigma)^2
    per_arm <- sqrt(reach / 4 * r + (3 / 4 * r)^2) - 3 / 4 * r
    state <- list(
      gain = 0, variance = 2 * sigma^2,
      # n rows per arm give the variance 2 s^2 / n, that is 4 s^2 / (2 n).
      row_variance = 4 * s^2, share = 0.5
    )
    expect_equal(best_extra_rows(state, reach, 0), 2 * per_arm,
      tolerance = 0.005
    )
  }
})

test_that("the formulas agree with simulation", {
  withr::local_seed(31)
  state <- list(gain = 0.3, variance = 0.25, row_variance = 40, share = 0.4)
  rows <- 200
  reach <- 5000
  true <- stats::rnorm(4e5, state$gain, sqrt(state$variance))
  new <- stats::rnorm(4e5, true, sqrt(state$row_variance / rows))
  weight <- state$variance / (state$variance + state$row_variance / rows)
  later <- state$gain + weight * (new - state$gain)
  value <- mean(ifelse(later > 0, true, 0)) - state$gain
  expect_equal(value_of_rows(state, rows)$value, value, tolerance = 0.03)
  expect_equal(value_of_rows(state, rows)$p_change, mean(later < 0),
    tolerance = 0.01
  )
  after <- (reach - rows) * mean(ifelse(later > 0, true, 0))
  during <- rows * 0.4 * mean(true)
  total <- after + during - reach * state$gain - 2 * rows
  expect_equal(net_gain(state, rows, reach, 2), total, tolerance = 0.03)
})

test_that("more data never lose value and never beat perfect knowledge", {
  fit <- local_example_fit()
  out <- best_more_data(fit, rows = c(10, 100, 1000, 1e5, 1e9))
  expect_true(all(diff(out$value) >= 0))
  expect_true(all(out$value <= attr(out, "regret") + 1e-12))
  expect_equal(out$value[5], attr(out, "regret"), tolerance = 1e-3)
  expect_equal(out$regret_left, attr(out, "regret") - out$value)
  expect_null(attr(out, "best_rows"))
})

test_that("the direction, the cost and the reach change the answer", {
  fit <- local_example_fit()
  expect_equal(attr(best_more_data(fit), "decision"), "ship")
  expect_equal(attr(best_more_data(fit, cost = 50), "decision"), "keep")
  lower <- fit
  lower$better <- "lower"
  expect_equal(attr(best_more_data(lower), "decision"), "keep")
  # A decision that reaches few units is not worth a longer test.
  few <- best_more_data(fit, reach = 20)
  many <- best_more_data(fit, reach = 1e6)
  expect_lt(attr(few, "best_rows"), attr(many, "best_rows"))
  expect_equal(
    attr(best_more_data(fit, reach = 1e4, cost_per_row = 1e6), "best_rows"), 0
  )
})

test_that("bad arguments are refused", {
  fit <- local_example_fit()
  bad <- function(...) {
    expect_error(best_more_data(fit, ...), class = "best2_error_bad_argument")
  }
  bad(cost_per_row = 1)
  bad(cost_per_row = -1, reach = 10)
  bad(rows = 0)
  bad(rows = 100, reach = 50)
  bad(contrast = 2)
})

test_that("results print and draw", {
  fit <- local_example_fit()
  for (out in list(best_more_data(fit), best_more_data(fit, reach = 5000))) {
    printed <- paste(cli::ansi_strip(utils::capture.output(print(out))),
      collapse = " "
    )
    expect_match(printed, "expected regret")
    expect_match(printed, "best_plan", fixed = TRUE)
    plot <- autoplot(out)
    expect_no_warning(ggplot2::ggplot_build(plot))
    expect_true(nzchar(ggplot2::get_alt_text(plot)))
  }
})

test_that("the print says that a default prior overstates the value", {
  skip_on_cran()
  printed <- function(priors) {
    fit <- suppressMessages(best_fit(smart_drug, iq, group,
      priors = priors, seed = 1
    ))
    paste(utils::capture.output(print(best_more_data(fit))), collapse = " ")
  }
  expect_match(printed(best_priors()), "upper estimate")
  expect_no_match(
    printed(best_priors(effect = prior_normal(0, 1))), "upper estimate"
  )
})

test_that("best_more_data() needs two arms", {
  expect_error(
    best_more_data(local_kind_fit("one_group")),
    class = "best2_error_unsupported"
  )
})

test_that("the value of more data prints and draws either way", {
  fit <- local_example_fit()
  for (reach in c(100, 1e6)) {
    value <- best_more_data(fit, reach = reach, cost_per_row = 0.01)
    expect_output(print(value), "Today")
    expect_no_error(ggplot2::ggplot_build(autoplot(value)))
  }
})

# Regrets such as 9.58e-10, until 0.3.2 (issue 25).
test_that("a regret of almost nothing is said in words", {
  withr::local_seed(1)
  sure <- new_test_fit(rnorm(4000, 10, 0.5), n_draws = 4000)
  printed <- cli::ansi_strip(utils::capture.output(print(best_more_data(sure))))
  expect_match(printed[2], "below 0.1% of the posterior SD", fixed = TRUE)
  expect_no_match(printed[2:4], "e-[0-9]")
  open <- new_test_fit(rnorm(4000, 0.3, 0.5), n_draws = 4000)
  printed <- cli::ansi_strip(utils::capture.output(print(best_more_data(open))))
  expect_match(printed[2], "the most that more data can save", fixed = TRUE)
})

test_that("the noise of a new row is that of the rows, whatever the prior", {
  skip_on_cran()
  rates <- data.frame(g = c("a", "b"), hits = c(60, 72), n = 200)
  value <- function(effect) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      rates, hits, g,
      reference = "a", trials = n, family = "binomial", seed = 1,
      priors = best_priors(effect = effect)
    )))
    out <- best_more_data(fit, rows = 1000)
    difference <- fit$draws$difference
    p <- rates$hits / rates$n
    state <- list(
      gain = mean(difference), variance = stats::var(difference),
      row_variance = sum(p * (1 - p) / rates$n) * 400, share = 0.5
    )
    c(out$value, value_of_rows(state, 1000)$value)
  }
  # A prior three times as informative as the 400 rows.
  with_prior <- value(prior_normal(0, 0.12))
  expect_equal(with_prior[1] / with_prior[2], 1, tolerance = 0.1)
})
