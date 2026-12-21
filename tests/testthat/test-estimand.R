# What each family estimates, and the words its print must and must not have.
test_that("the printed estimand belongs to the family", {
  skip_on_cran()
  set.seed(1)
  n <- 60
  data <- data.frame(
    g = rep(c("a", "b"), each = n), y = stats::rlnorm(2 * n, 1, 0.3),
    x = stats::rnorm(2 * n), hit = stats::rbinom(2 * n, 1, 0.4),
    k = stats::rpois(2 * n, 3)
  )
  fit <- function(...) {
    suppressMessages(suppressWarnings(best_fit(
      data, ...,
      group = g, reference = "a", seed = 1, rope = 0.1
    )))
  }
  fits <- list(
    student = fit(y), mean = fit(y, family = "mean"),
    binomial = fit(hit, family = "binomial"), count = fit(k, family = "count"),
    lognormal = fit(y, family = "lognormal"),
    hurdle = fit(k, family = "hurdle"),
    survival = fit(y, family = "survival", horizon = 4),
    adjusted = fit(y, covariates = x)
  )
  expected <- c(
    student = "difference in centers", mean = "difference in means, whatever",
    binomial = "difference in rates", count = "difference in mean counts",
    lognormal = "difference in means, if the values are lognormal",
    hurdle = "difference in means per row, zeros included",
    survival = "difference in mean time without the event up to 4",
    adjusted = "for the population that the rows come from"
  )
  flat <- function(x) {
    gsub("\\s+", " ", paste(suppressMessages(capture.output(print(x))),
      collapse = " "
    ))
  }
  for (name in names(fits)) {
    one <- fits[[name]]
    expect_match(flat(one), expected[[name]], fixed = TRUE)
    expect_match(
      flat(suppressMessages(best_effects(one))), expected[[name]],
      fixed = TRUE
    )
    expect_match(
      flat(withr::with_options(
        list(best2.peeking = FALSE), suppressMessages(best_decide(one))
      )),
      expected[[name]],
      fixed = TRUE
    )
    expect_match(
      flat(suppressMessages(suppressWarnings(best_pairs(one)))),
      expected[[name]],
      fixed = TRUE
    )
  }
  # A model of centers never says that it compares means.
  expect_no_match(flat(fits$student), "difference in means")
})

test_that("the difference is the quantity that the estimand names", {
  skip_on_cran()
  # Skewed values: the center is below the mean, and each family must give the
  # one it names.
  set.seed(2)
  y <- stats::rlnorm(4000, 0, 1)
  data <- data.frame(g = rep(c("a", "b"), each = 2000), y = y)
  data$y[data$g == "b"] <- 2 * data$y[data$g == "b"]
  difference <- function(...) {
    fit <- suppressMessages(suppressWarnings(
      best_fit(data, y, g, reference = "a", seed = 1, ...)
    ))
    mean(fit$draws$difference)
  }
  means <- diff(tapply(data$y, data$g, mean))[[1]]
  expect_lt(abs(difference(family = "mean") - means), 0.02)
  expect_lt(abs(difference(family = "lognormal") - exp(0.5)), 0.25)
  expect_lt(difference(), 0.8 * means)
})
