past_tests <- function(n = 30) {
  withr::with_seed(8, {
    true <- 0.3 * stats::rt(n, 3)
    data.frame(
      id = paste0("t", seq_len(n)), true = true, se = 0.3,
      lift = stats::rnorm(n, true, 0.3),
      day = as.Date("2026-12-31") - 7 * seq_len(n)
    )
  })
}

shrunk_tests <- function(effects = "nonparametric") {
  best_shrink(past_tests(), lift, se, label = id, effects = effects)
}

test_that("the total of one test is the difference times the reach", {
  fit <- local_example_fit()
  difference <- contrast_draws(fit)$difference
  out <- best_impact(fit, reach = 5000, persistence = 0.5)
  expect_equal(out$draws$total, 2500 * difference)
  expect_equal(out$summary$median, stats::median(2500 * difference))
  expect_equal(out$summary$p_positive, mean(difference > 0))
  limits <- posterior_interval(2500 * difference)
  expect_equal(c(out$summary$lower, out$summary$upper), limits)
})

test_that("the net value turns a saving into a gain", {
  fit <- local_example_fit()
  difference <- contrast_draws(fit)$difference
  fit$better <- "lower"
  out <- best_impact(fit, reach = 1000, value = 2, cost = 300)
  expect_equal(out$draws$net, -2000 * difference - 300)
  fit$better <- "higher"
  out <- best_impact(fit, reach = 1000, value = 2, cost = 300)
  expect_equal(out$draws$net, 2000 * difference - 300)
})

test_that("a lift of 10% in a part that brings 20% lifts the whole by 2%", {
  fit <- new_test_fit(difference = 1, mu = 10)
  local_mocked_bindings(uses_centers = function(fit) FALSE)
  out <- best_impact(fit, coverage = 0.2)
  expect_equal(out$summary$quantity, "global_lift_pct")
  expect_equal(out$summary$median, 2)
  expect_equal(out$summary$upper - out$summary$lower, 0, tolerance = 1e-8)
})

test_that("a range of persistence widens the total around its middle", {
  fit <- local_example_fit()
  sure <- best_impact(fit, reach = 100, persistence = 0.75)
  range <- best_impact(fit, reach = 100, persistence = c(0.5, 1))
  expect_equal(mean(range$draws$total), mean(sure$draws$total),
    tolerance = 0.03
  )
  expect_gt(stats::var(range$draws$total), stats::var(sure$draws$total))
  again <- best_impact(fit, reach = 100, persistence = c(0.5, 1))
  expect_identical(range$draws, again$draws)
})

test_that("a skewed outcome gets a warning, since a total needs means", {
  withr::local_seed(2)
  data <- data.frame(
    arm = rep(c("a", "b"), each = 800),
    y = c(stats::rlnorm(800, 0, 1.2), stats::rlnorm(800, 0.1, 1.5))
  )
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    reference = "a", seed = 1,
    sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000)
  )))
  expect_warning(
    out <- best_impact(fit, reach = 1000),
    class = "best2_warning_skew"
  )
  means <- tapply(data$y, data$arm, mean)
  expect_equal(out$raw_total, 1000 * (means[["b"]] - means[["a"]]))
})

test_that("a program adds the shrunken effects of its launches", {
  shrunk <- suppressWarnings(shrunk_tests("t"))
  e <- shrunk$experiments
  out <- best_impact(shrunk)
  expect_equal(mean(out$draws$total), sum(e$mean[e$launch]), tolerance = 0.05)
  expect_equal(mean(out$draws$avoided), -sum(e$mean[!e$launch]),
    tolerance = 0.05
  )
  expect_equal(out$raw_total, sum(e$estimate[e$launch]))
  expect_gt(out$raw_total, out$summary$median[1])
  expect_null(out$optimism)
})

test_that("a nonparametric program takes away the optimism of its launches", {
  shrunk <- shrunk_tests()
  e <- shrunk$experiments
  out <- best_impact(shrunk, reach = 10)
  expect_gt(out$optimism, 0)
  expect_equal(
    mean(out$draws$total) + out$optimism, 10 * sum(e$mean[e$launch])
  )
  expect_identical(out$draws, best_impact(shrunk, reach = 10)$draws)
  # With launches chosen by hand the rule is unknown, so nothing is taken.
  hand <- best_impact(shrunk, launched = rev(e$launch))
  expect_null(hand$optimism)
  expect_equal(mean(hand$draws$total), sum(e$mean[rev(e$launch)]))
})

test_that("reach, coverage and launches of a program are per test", {
  shrunk <- shrunk_tests()
  e <- shrunk$experiments
  reach <- seq_len(30) * 10
  launched <- rep(c(TRUE, FALSE), 15)
  out <- best_impact(shrunk, reach = reach, launched = launched)
  expect_equal(out$raw_total, sum((e$estimate * reach)[launched]))
  expect_equal(out$launches, 15)
  half <- best_impact(shrunk, coverage = 0.5, launched = launched, seed = 2)
  whole <- best_impact(shrunk, launched = launched, seed = 2)
  expect_equal(half$draws$total, 0.5 * whole$draws$total)
  every <- best_impact(shrunk, launched = rep(TRUE, 30))
  expect_equal(every$summary$quantity, "total")
})

test_that("the curve over time follows the dates and ends at the total", {
  shrunk <- shrunk_tests()
  day <- past_tests()$day
  out <- best_impact(shrunk, date = day)
  line <- out$timeline
  expect_false(is.unsorted(line$date))
  expect_equal(line$label, rev(shrunk$experiments$label[
    shrunk$experiments$launch
  ]))
  last <- nrow(line)
  expect_equal(line$median[last], out$summary$median[1])
  expect_equal(line$upper[last], out$summary$upper[1])
  expect_equal(line$raw[last], out$raw_total)
})

test_that("best_impact() explains wrong input", {
  fit <- local_example_fit()
  shrunk <- shrunk_tests()
  bad <- "best2_error_bad_argument"
  expect_error(best_impact(1), class = "best2_error_bad_fit")
  expect_error(best_impact(fit), class = bad)
  expect_error(best_impact(fit, reach = -1), class = bad)
  expect_error(best_impact(fit, coverage = 2), class = bad)
  expect_error(best_impact(fit, coverage = 0.2, cost = 5), class = bad)
  expect_error(best_impact(fit, reach = 10, contrast = 4), class = bad)
  expect_error(best_impact(fit, reach = 10, persistence = c(1, 0)), class = bad)
  expect_error(best_impact(shrunk, reach = 1, coverage = 1), class = bad)
  expect_error(best_impact(shrunk, reach = c(1, 2)), class = bad)
  expect_error(best_impact(shrunk, launched = TRUE), class = bad)
  expect_error(best_impact(shrunk, launched = rep(FALSE, 30)), class = bad)
  expect_error(best_impact(shrunk, date = "2026-01-01"), class = bad)
  shrunk$npmle$smooth_mass <- NULL
  expect_error(best_impact(shrunk), class = "best2_error_unsupported")
})

test_that("the print names the interval and the assumptions", {
  fit <- local_example_fit()
  out <- best_impact(fit,
    reach = 2e5, coverage = 0.2, value = 2, cost = 10, persistence = c(0.5, 1)
  )
  text <- cli::ansi_strip(capture.output(print(out)))
  expect_match(text, "95% HDI", all = FALSE)
  expect_match(text, "200,000 units", all = FALSE)
  expect_match(text, "pays off with probability", all = FALSE)
  expect_match(text, "between 50% and 100% of the effect lasts", all = FALSE)
  text <- cli::ansi_strip(capture.output(print(best_impact(shrunk_tests()))))
  expect_match(text, "winner's curse", all = FALSE)
  expect_match(text, "holdback", all = FALSE)
})

test_that("the charts draw the numbers of the object", {
  fit <- local_example_fit()
  out <- best_impact(fit, reach = 1000, cost = 5)
  plot <- autoplot(out)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$title, "pays off")
  expect_no_error(ggplot2::ggplot_build(autoplot(out, "total")))
  expect_error(autoplot(out, "global_lift_pct"))
  program <- best_impact(shrunk_tests(), date = past_tests()$day)
  built <- ggplot2::ggplot_build(autoplot(program))
  expect_equal(built$data[[4]]$y, program$timeline$median)
  band <- step_band(data.frame(x = 1:3, lower = 1:3, upper = 4:6))
  expect_equal(band$x, c(1, 2, 2, 3, 3))
  expect_equal(band$lower, c(1, 1, 2, 2, 3))
})

test_that("best_impact() needs two arms", {
  expect_error(
    best_impact(local_kind_fit("one_group")),
    class = "best2_error_unsupported"
  )
})

test_that("impact prints and draws its other cases", {
  fit <- local_example_fit()
  for (cost in c(0, 1e6)) {
    out <- best_impact(fit, reach = 1000, value = 2, cost = cost)
    expect_output(print(out), "net value")
  }
  total <- best_impact(fit, reach = 1000, persistence = 0.5)
  expect_output(print(total), "of the effect lasts")
  lower <- fit
  lower$better <- "lower"
  out <- best_impact(lower, reach = 1000)
  expect_no_error(ggplot2::ggplot_build(autoplot(out)))
  lift <- best_impact(fit, coverage = 0.2)
  expect_no_error(
    ggplot2::ggplot_build(autoplot(lift, quantity = "global_lift_pct"))
  )
})

test_that("a program's impact draws by date and with coverage", {
  shrunk <- suppressWarnings(shrunk_tests("t"))
  dates <- as.Date("2026-01-01") + seq_len(nrow(shrunk$experiments))
  dated <- best_impact(shrunk, date = dates, coverage = 0.1)
  expect_no_error(ggplot2::ggplot_build(autoplot(dated)))
  fdr <- suppressWarnings(shrunk_tests())
  expect_s3_class(best_impact(fdr, reach = 10), "best2_impact")
})
