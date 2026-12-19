visits <- function(n = 400, days = -3:10, fade = 0, stays = 1, seed = 5) {
  withr::with_seed(seed, {
    d <- expand.grid(user = seq_len(2 * n), day = days)
    d$arm <- ifelse(d$user %% 2 == 0, "new", "old")
    d$arm <- factor(d$arm, levels = c("old", "new"))
    habit <- stats::rnorm(2 * n, 20, 3)
    effect <- stays + fade * exp(-d$day / 1.5)
    d$minutes <- habit[d$user] + stats::rnorm(nrow(d), 0, 2) +
      ifelse(d$arm == "new" & d$day >= 0, effect, 0)
    d
  })
}

test_that("each day is the difference of the same units", {
  d <- visits()
  out <- best_exposure(d, minutes, arm, user, day)
  expect_equal(out$day, -3:10)
  on_day <- d[d$day == 4, ]
  welch <- stats::t.test(
    on_day$minutes[on_day$arm == "new"], on_day$minutes[on_day$arm == "old"]
  )
  row <- out[out$day == 4, ]
  expect_equal(row$estimate, -diff(unname(welch$estimate)))
  expect_equal(row$std_error, unname(welch$stderr))
})

test_that("the effect of a span is that of each unit's mean", {
  d <- visits(fade = 6)
  out <- best_exposure(d, minutes, arm, user, day)
  effect <- attr(out, "effect")
  settled <- effect[effect$period == "settled", ]
  expect_gt(settled$from, 0)
  expect_equal(attr(out, "settles"), settled$from)
  span <- d[d$day >= settled$from, ]
  means <- stats::aggregate(minutes ~ user + arm, span, mean)
  welch <- stats::t.test(
    means$minutes[means$arm == "new"], means$minutes[means$arm == "old"]
  )
  expect_equal(settled$estimate, -diff(unname(welch$estimate)))
  expect_equal(settled$std_error, unname(welch$stderr))
  expect_lt(abs(settled$estimate - 1), 4 * settled$std_error)
  first <- effect[effect$period == "first days", ]
  expect_gt(first$estimate, settled$estimate)
})

test_that("a constant effect settles on the first day", {
  out <- best_exposure(visits(), minutes, arm, user, day)
  expect_equal(attr(out, "settles"), 0)
  expect_equal(attr(out, "effect")$period, c(
    "whole window", "settled", "lasting"
  ))
  expect_output(print(out), "same from the first day on")
})

test_that("an effect that keeps moving does not settle", {
  d <- visits(n = 2000)
  d$minutes <- d$minutes + (d$arm == "new") * pmax(d$day, 0)
  out <- best_exposure(d, minutes, arm, user, day)
  expect_true(is.na(attr(out, "settles")))
  expect_output(print(out), "still moving")
  # A straight line is not a first impression that fades.
  expect_false("lasting" %in% attr(out, "effect")$period)
  expect_output(print(out), "no estimate of what stays")
  expect_match(autoplot(out)$labels$title, "still moving")
})

test_that("a slope is tested with the correlation of the days", {
  withr::local_seed(6)
  covariance <- 0.01 * (0.5 + 0.5 * diag(8))
  estimate <- 0.2 + 0.03 * (1:8) + drop(
    t(chol(covariance)) %*% stats::rnorm(8)
  )
  # The same test from nlme-style generalized least squares by hand.
  root <- solve(t(chol(covariance)))
  fit <- stats::lm(root %*% estimate ~ 0 + root %*% cbind(1, 1:8))
  coefficient <- stats::coef(fit)[[2]]
  spread <- solve(crossprod(root %*% cbind(1, 1:8)))[2, 2]
  expect_equal(
    slope_p(estimate, covariance, 1:8),
    2 * stats::pnorm(-abs(coefficient) / sqrt(spread))
  )
  expect_equal(slope_p(estimate, covariance, 1:2), 1)
})

test_that("differences before the exposure and leavers are noticed", {
  d <- visits()
  expect_gt(attr(best_exposure(d, minutes, arm, user, day), "p_before"), 0.01)
  biased <- d
  biased$minutes <- d$minutes + 2 * (d$arm == "new")
  out <- best_exposure(biased, minutes, arm, user, day)
  expect_lt(attr(out, "p_before"), 0.001)
  expect_output(print(out), "already differed")
  # A third of the new arm leaves on day 5.
  gone <- d$arm == "new" & d$user %% 3 == 0 & d$day >= 5
  out <- best_exposure(d[!gone, ], minutes, arm, user, day, window = 10)
  expect_lt(attr(out, "p_complete"), 0.001)
  expect_output(print(out), "may make units leave")
})

test_that("dates count from each unit's first date", {
  d <- visits(n = 200, days = 0:6)
  start <- as.Date("2026-03-01") + d$user %% 5
  d$date <- start + d$day
  by_date <- best_exposure(d, minutes, arm, user, date, window = 6)
  by_day <- best_exposure(d, minutes, arm, user, day, window = 6)
  expect_equal(by_date$estimate, by_day$estimate)
  expect_equal(by_date$day, 0:6)
})

test_that("the reference sets the sign", {
  d <- visits(n = 200)
  one <- best_exposure(d, minutes, arm, user, day)
  other <- best_exposure(d, minutes, arm, user, day, reference = "new")
  expect_equal(other$estimate, -one$estimate)
  expect_equal(attr(other, "arms"), c("new", "old"))
  expect_error(
    best_exposure(d, minutes, arm, user, day, reference = "x"),
    class = "best2_error_reference_unknown"
  )
})

test_that("best_exposure() explains wrong input", {
  d <- visits(n = 100)
  bad <- "best2_error_bad_argument"
  expect_error(
    best_exposure(rbind(d, d[1, ]), minutes, arm, user, day),
    "more than one row",
    class = bad
  )
  three <- d
  three$arm <- rep(c("a", "b", "c"), length.out = nrow(d))
  expect_error(best_exposure(three, minutes, arm, user, day), class = bad)
  crossed <- d
  crossed$arm[1] <- "new"
  expect_error(
    best_exposure(crossed, minutes, arm, user, day), "in both arms",
    class = bad
  )
  d$half <- d$day + 0.5
  expect_error(best_exposure(d, minutes, arm, user, half), class = bad)
  expect_error(
    best_exposure(d, minutes, arm, user, day, window = 1),
    class = "best2_error_too_few_rows"
  )
  expect_error(
    best_exposure(d[d$user <= 40, ], minutes, arm, user, day),
    class = "best2_error_too_few_rows"
  )
})

test_that("the chart marks what stays and the days before", {
  out <- best_exposure(visits(fade = 6), minutes, arm, user, day)
  plot <- autoplot(out)
  expect_match(plot$labels$title, "^What stays of the effect")
  expect_match(plot$labels$subtitle, "Grey: days before")
  expect_no_error(ggplot2::ggplot_build(plot))
})

test_that("a day without activity does not break the analysis", {
  d <- visits(n = 200)
  d$minutes[d$day == 2] <- 0
  out <- best_exposure(d, minutes, arm, user, day)
  expect_false(anyNA(out$std_error))
  expect_gt(out$std_error[out$day == 2], 0)
  d$minutes <- 1
  expect_error(best_exposure(d, minutes, arm, user, day),
    class = "best2_error_constant_group"
  )
})

test_that("the lasting effect is the posterior of the fading model", {
  days <- 0:14
  covariance <- (0.5 + 0.5 * diag(15)) * 0.004
  estimate <- 0.1 + 0.9 * 0.5^(days / 2)
  stays <- lasting_effect(estimate, covariance, days)
  # Data without noise give back the truth and the half-life.
  expect_equal(stays$effect$estimate, 0.1, tolerance = 0.1)
  expect_equal(stays$half_life, 2, tolerance = 0.2)
  expect_equal(stays$curve$median[1], 1, tolerance = 0.05)
  # Without novelty it is the least squares mean of the days.
  flat <- lasting_effect(rep(0.2, 15), covariance, days)
  expect_equal(flat$effect$estimate, 0.2, tolerance = 0.02)
  spread <- sqrt(1 / sum(solve(covariance)))
  expect_gt(flat$effect$std_error, spread * 0.97)
  expect_lt(flat$effect$std_error, spread * 1.25)
  expect_null(lasting_effect(estimate[1:2], covariance[1:2, 1:2], days[1:2]))
})

test_that("the lasting effect holds the truth when the fading is slow", {
  study <- utils::read.csv(
    system.file("validation", "exposure.csv", package = "best2")
  )
  expect_gt(min(study$lasting), 0.925)
  expect_lt(max(study$lasting), 0.98)
  # The days that look settled do not, which is why the model is there.
  expect_lt(min(study$settled), 0.5)
})
