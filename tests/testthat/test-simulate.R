test_that("the truth of every scenario matches a large sample", {
  for (scenario in names(simulation_scenarios)) {
    data <- best_simulate(scenario, n = 2e5, lift = 0.2, seed = 5)
    truth <- attr(data, "truth")
    y <- if (scenario == "retention") {
      # Units followed past the horizon show min(T, horizon) without censoring.
      long <- best_simulate(scenario,
        n = 2e5, lift = 0.2, seed = 5, follow = c(30, 31)
      )
      pmin(long$time, 30)
    } else {
      data$y
    }
    means <- as.vector(tapply(y, data$arm, mean))
    se <- truth$sd / sqrt(truth$n)
    expect_true(all(abs(means - truth$mean) < 4 * se), label = scenario)
    if (!scenario %in% c("heavy_tails", "retention")) {
      spread <- as.vector(tapply(y, data$arm, stats::sd))
      expect_equal(spread, truth$sd, tolerance = 0.05, label = scenario)
      expect_equal(truth$lift, c(0, 0.2), label = scenario)
    }
    expect_equal(truth$difference, truth$mean - truth$mean[1])
  }
})

test_that("arms, sizes and lifts can differ", {
  data <- best_simulate("orders",
    n = c(10, 20, 30), lift = c(0.5, -0.5), mean = 4,
    arms = c("a", "b", "c"), seed = 1
  )
  expect_equal(as.vector(table(data$arm)), c(10, 20, 30))
  expect_equal(levels(data$arm), c("a", "b", "c"))
  expect_equal(attr(data, "truth")$mean, c(4, 6, 2))
})

test_that("a seed repeats the data and leaves the random state alone", {
  withr::local_seed(3)
  before <- .Random.seed
  a <- best_simulate("skewed", n = 5, seed = 9)
  expect_identical(.Random.seed, before)
  expect_identical(a, best_simulate("skewed", n = 5, seed = 9))
  expect_false(identical(a, best_simulate("skewed", n = 5)))
})

test_that("the lift of revenue comes from the basket or from the buyers", {
  basket <- best_simulate("revenue", n = 1e5, lift = 0.5, seed = 2)
  buyers <- best_simulate("revenue",
    n = 1e5, lift = 0.5, through = "buyers", seed = 2
  )
  share <- function(d) as.vector(tapply(d$y > 0, d$arm, mean))
  expect_equal(share(basket), c(0.1, 0.1), tolerance = 0.03)
  expect_equal(share(buyers), c(0.1, 0.15), tolerance = 0.03)
  expect_equal(attr(basket, "truth")$mean, attr(buyers, "truth")$mean)
})

test_that("best_simulate() explains wrong input", {
  bad <- "best2_error_bad_argument"
  expect_error(best_simulate("normal", arms = "a"), class = bad)
  expect_error(best_simulate("normal", n = 1.5), class = bad)
  expect_error(best_simulate("normal", lift = -1), class = bad)
  expect_error(best_simulate("normal", lift = c(1, 2)), class = bad)
  expect_error(best_simulate("normal", rate = 0.1), class = bad)
  expect_error(best_simulate("normal", sd = -1), class = bad)
  expect_error(best_simulate("conversion", rate = 2), class = bad)
  expect_error(best_simulate("conversion", rate = 0.9, lift = 1), class = bad)
  expect_error(best_simulate("retention", follow = c(5, 1)), class = bad)
  expect_error(best_simulate("revenue", through = "luck"))
  expect_error(best_simulate("nonsense"))
})
