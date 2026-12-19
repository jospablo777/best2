four_arms <- function() {
  if (is.null(fit_cache$four_arms)) {
    data <- best_simulate("normal",
      n = 100, lift = c(0, 0.1, 0.2), seed = 3,
      arms = c("grey", "red", "green", "blue")
    )
    fit_cache$four_arms <- suppressMessages(suppressWarnings(best_fit(
      data, y, arm,
      rope = 1, seed = 1,
      sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000)
    )))
  }
  fit_cache$four_arms
}

test_that("the best arm and its probability agree with best_rank()", {
  fit <- four_arms()
  rank <- best_rank(fit)
  best <- best_arm(fit)
  expect_equal(best$arm, "blue")
  expect_equal(best$p_best, rank$p_best[match(fit$arms$name, rank$arm)],
    ignore_attr = TRUE
  )
  fit$better <- "lower"
  expect_false(best_arm(fit)$arm == "blue")
})

test_that("charts of many arms draw every arm", {
  fit <- four_arms()
  plot <- autoplot(fit, "arms")
  expect_match(plot$labels$title, "blue is the best")
  expect_match(plot$labels$subtitle, "95% highest\\s+density interval")
  built <- ggplot2::ggplot_build(plot)
  medians <- sort(built$data[[5]]$x)
  centers <- arm_centers(fit)
  expect_equal(
    medians,
    sort(unname(apply(centers[, -1] - centers[, 1], 2, stats::median)))
  )
  groups <- autoplot(fit, "groups")
  expect_setequal(groups$data$arm, fit$arms$name)
  expect_s3_class(autoplot(fit, "estimation"), "patchwork")
  expect_s3_class(autoplot(fit, "overview"), "patchwork")
  expect_no_error(
    patchwork::patchworkGrob(autoplot(fit, "overview"))
  )
})

test_that("two arms keep their charts and can draw the arms chart", {
  fit <- local_example_fit()
  expect_match(autoplot(fit, "groups")$labels$title, "A random")
  expect_s3_class(autoplot(fit, "arms"), "ggplot")
})

test_that("conversions with many arms have an overview", {
  data <- best_simulate("conversion",
    n = 500, lift = c(0.5, 1), arms = c("a", "b", "c"), seed = 1
  )
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    family = "binomial", seed = 1,
    sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000)
  )))
  expect_no_error(patchwork::patchworkGrob(autoplot(fit, "overview")))
  expect_error(autoplot(fit, "groups"), class = "best2_error_unsupported")
  expect_error(
    autoplot(fit, "overview", style = "kruschke"),
    class = "best2_error_unsupported"
  )
})

test_that("every family has a chart of its arms and an overview", {
  fit <- local_example_fit()
  plot <- autoplot(fit, "centers")
  centers <- arm_centers(fit)
  built <- ggplot2::ggplot_build(plot)
  expect_equal(
    sort(built$data[[4]]$x),
    sort(unname(apply(centers, 2, stats::median)))
  )
  expect_match(plot$labels$title, "^Center of each arm")
  data <- best_simulate("conversion", n = 400, lift = 0.5, seed = 2)
  rates <- suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    family = "binomial", seed = 1,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )))
  expect_match(autoplot(rates, "centers")$labels$title, "^Rate of each arm.*%")
  expect_no_error(patchwork::patchworkGrob(autoplot(rates, "overview")))
})
