test_that("the constant boundary reproduces Pocock (1977, Table 1)", {
  masses <- vapply(c(2, 3, 4, 5, 10, 20), function(k) {
    2 * best_looks(k, type = "constant", alpha = 0.05)$threshold[1] - 1
  }, numeric(1))
  expect_equal(masses, c(0.9706, 0.9779, 0.9818, 0.9842, 0.9894, 0.9925),
    tolerance = 1e-4
  )
  at_01 <- vapply(c(2, 20), function(k) {
    2 * best_looks(k, type = "constant", alpha = 0.01)$threshold[1] - 1
  }, numeric(1))
  expect_equal(at_01, c(0.9944, 0.9987), tolerance = 1e-4)
})

test_that("spending boundaries reproduce Lan and DeMets (1983, Table 1)", {
  boundaries <- function(type, alpha) {
    best_looks(5, type = type, alpha = alpha, sided = "one")$z
  }
  # Printed to two decimals. The first O'Brien-Fleming boundary at 0.025 is
  # printed as 4.90; its closed form, qnorm(1 - spending(0.2)), is 4.88.
  expect_equal(boundaries("obrien-fleming", 0.025),
    c(4.90, 3.35, 2.68, 2.29, 2.03),
    tolerance = 0.025,
    ignore_attr = TRUE
  )
  expect_equal(boundaries("obrien-fleming", 0.05),
    c(4.23, 2.89, 2.30, 1.96, 1.74),
    tolerance = 0.01
  )
  expect_equal(boundaries("pocock", 0.025),
    c(2.44, 2.43, 2.41, 2.40, 2.39),
    tolerance = 0.01
  )
  expect_equal(boundaries("pocock", 0.05),
    c(2.18, 2.14, 2.11, 2.09, 2.07),
    tolerance = 0.01
  )
  expect_equal(boundaries("linear", 0.05),
    c(2.33, 2.22, 2.12, 2.03, 1.96),
    tolerance = 0.01
  )
  constant <- best_looks(5, type = "constant", alpha = 0.05, sided = "one")
  expect_equal(constant$z[1], 2.12, tolerance = 0.01)
})

test_that("the boundaries spend exactly alpha", {
  looks <- best_looks(timing = c(0.3, 0.55, 1), type = "pocock")
  expect_equal(looks$alpha_spent[3], 0.025, tolerance = 1e-6)
  obf <- best_looks(timing = c(0.3, 0.55, 1), type = "obrien-fleming")
  expect_equal(obf$alpha_spent[3], 0.025, tolerance = 1e-6)
  expect_true(all(diff(obf$threshold) < 0))
})

test_that("looks are checked", {
  expect_error(best_looks(timing = c(0.5, 0.4, 1)),
    class = "best2_error_bad_argument"
  )
  expect_error(best_looks(timing = c(0.5, 0.9)),
    class = "best2_error_bad_argument"
  )
  expect_error(best_looks(timing = c(0.2, 0.7, 1), type = "constant"),
    class = "best2_error_bad_argument"
  )
  expect_snapshot(print(best_looks(3)))
})

test_that("Bayes factor looks carry their rule and prior", {
  looks <- best_looks(4, type = "bayes_factor", prior = prior_normal(0, 0.5))
  expect_s3_class(looks, "best2_looks")
  expect_equal(looks$bayes_factor, rep(40, 4))
  expect_equal(
    best_looks(3, type = "bayes_factor", sided = "one")$bayes_factor,
    rep(20, 3)
  )
  expect_equal(attr(looks, "prior")$sd, 0.5)
  expect_output(print(looks), "passes 40")
  expect_error(autoplot(looks), class = "best2_error_unsupported")
  expect_error(
    best_looks(3, type = "bayes_factor", prior = prior_normal(1, 1)),
    class = "best2_error_bad_argument"
  )
})

test_that("a Bayes factor plan keeps false positives below alpha", {
  # Ville's inequality: under no effect, stopping when BF10 passes
  # 2 / alpha on either side keeps false positives below alpha for any
  # number of looks. Simulated by the plan's operating characteristics.
  plan <- best_plan(
    "y", "g",
    reference = "a", rope = 0.1, n = 2000, sd = 1,
    looks = best_looks(20, type = "bayes_factor"), seed = 1
  )
  # The worst case for a false ship is a true difference on the ROPE limit:
  # Ville's bound gives alpha / 2 = 0.025 per side.
  mcse <- sqrt(0.025 * 0.975 / 20000)
  at_limit <- plan$operating[plan$operating$difference == 0.1, ]
  expect_lt(at_limit$ship, 0.025 + 3 * mcse)
  harm_limit <- plan$operating[plan$operating$difference == -0.1, ]
  expect_lt(harm_limit$harm, 0.025 + 3 * mcse)
  null <- plan$operating[plan$operating$difference == 0, ]
  expect_lt(null$ship + null$harm, 0.05)
  expect_equal(attr(plan$looks, "prior")$sd, 0.2)
  expect_output(print(plan), "Bayes factor looks")
  big <- plan$operating[plan$operating$difference == 0.2, ]
  expect_gt(big$ship, 0.5)
})

test_that("at most 50 looks", {
  expect_error(best_looks(51), class = "best2_error_bad_argument")
})

test_that("looks print their type and prior", {
  expect_output(print(best_looks(3, type = "pocock")), "Pocock")
  factor <- best_looks(3, type = "bayes_factor", prior = prior_normal(0, 1))
  expect_output(print(factor), "Normal")
})
