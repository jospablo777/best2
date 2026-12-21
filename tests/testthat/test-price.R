price_test <- function(...) {
  data.frame(
    price = c(9, 12, 15, 19), visitors = rep(1500, 4),
    buyers = c(141, 124, 96, 63), ...
  )
}

test_that("the falling draws are the weighted isotonic regression", {
  withr::local_seed(1)
  # Equal weights: stats::isoreg() on the reversed order.
  x <- matrix(stats::runif(50 * 6), 50)
  fall <- falling_draws(x, rep(1, 6))
  for (i in 1:50) {
    expect_equal(fall[i, ], rev(stats::isoreg(rev(x[i, ]))$yf))
  }
  # Unequal weights: the same as repeating each value.
  weights <- c(3, 1, 4, 2)
  y <- matrix(stats::runif(20 * 4), 20)
  fall <- falling_draws(y, weights)
  for (i in 1:20) {
    long <- stats::isoreg(rev(rep(y[i, ], weights)))$yf
    expect_equal(fall[i, ], rev(long)[cumsum(weights)])
  }
  # Draws that fall already are kept.
  falling <- matrix(c(0.9, 0.5, 0.1), 1)
  expect_equal(falling_draws(falling, 1:3), falling)
})

test_that("without the constraint the shares are the exact Beta posteriors", {
  out <- best_price(price_test(), price, buyers,
    visitors = visitors, monotone = FALSE, draws = 40000, interval = "eti"
  )
  expect_equal(out$demand, stats::qbeta(0.5, 1 + out$buyers, 1501 - out$buyers),
    tolerance = 0.005
  )
  expect_equal(
    out$demand_lower,
    stats::qbeta(0.025, 1 + out$buyers, 1501 - out$buyers),
    tolerance = 0.01
  )
  # P(price 2 earns more than price 1), by integration, with two prices.
  two <- best_price(price_test()[1:2, ], price, buyers,
    visitors = visitors, monotone = FALSE, draws = 40000
  )
  wins <- stats::integrate(function(p) {
    stats::dbeta(p, 125, 1377) * stats::pbeta(12 * p / 9, 142, 1360)
  }, 0, 1, rel.tol = 1e-8, subdivisions = 500L)$value
  expect_equal(two$p_best[2], wins, tolerance = 0.01)
})

test_that("profit, loss and the gaps follow their definitions", {
  out <- best_price(price_test(), price, buyers,
    visitors = visitors, unit_cost = 3, rope = 0.05
  )
  expect_equal(out$profit, (out$price - 3) * out$demand, tolerance = 1e-8)
  expect_equal(sum(out$p_best), 1)
  expect_equal(attr(out, "best"), out$price[which.max(out$p_best)])
  expect_true(all(out$expected_loss >= 0))
  expect_true(all(out$p_near_best >= out$p_best))
  gaps <- attr(out, "between")
  expect_equal(gaps$profit_at_most, (gaps$to - 3) * out$demand[1:3],
    tolerance = 1e-8
  )
  expect_true(all(diff(out$demand) <= 0))
})

test_that("rows per visitor and rows per price give the same result", {
  wide <- price_test()
  long <- data.frame(
    price = rep(wide$price, wide$visitors),
    bought = unlist(lapply(wide$buyers, function(b) {
      rep(c(TRUE, FALSE), c(b, 1500 - b))
    }))
  )
  long <- withr::with_seed(2, long[sample(nrow(long)), ])
  expect_equal(
    best_price(long, price, bought),
    best_price(wide, price, buyers, visitors = visitors)
  )
})

test_that("demand that clearly rises with the price is reported", {
  rising <- price_test()
  rising$buyers <- c(60, 100, 140, 180)
  expect_message(
    best_price(rising, price, buyers, visitors = visitors),
    class = "best2_message_demand_rises"
  )
  expect_no_message(
    best_price(rising, price, buyers, visitors = visitors, monotone = FALSE)
  )
  expect_no_message(
    best_price(price_test(), price, buyers, visitors = visitors)
  )
})

test_that("flat demand is seldom reported as rising", {
  # The level is 1% over all pairs of prices.
  flagged <- vapply(1:200, function(seed) {
    data <- price_test()
    data$buyers <- withr::with_seed(seed, stats::rbinom(4, 1500, 0.08))
    flag <- FALSE
    withCallingHandlers(
      best_price(data, price, buyers, visitors = visitors, draws = 2000),
      best2_message_demand_rises = function(m) {
        flag <<- TRUE
        invokeRestart("muffleMessage")
      }
    )
    flag
  }, logical(1))
  expect_lte(mean(flagged), 0.04)
})

test_that("bad price data are refused", {
  data <- price_test()
  expect_error(best_price(data[1, ], price, buyers, visitors = visitors),
    class = "best2_error_group_levels"
  )
  expect_error(best_price(data, price, buyers),
    class = "best2_error_outcome_type"
  )
  data$buyers[1] <- 2000
  expect_error(best_price(data, price, buyers, visitors = visitors),
    class = "best2_error_outcome_type"
  )
  many <- data.frame(price = 1:60, bought = rep(0:1, 30))
  expect_error(best_price(many, price, bought),
    class = "best2_error_group_levels"
  )
})

test_that("price results print and draw", {
  out <- best_price(price_test(), price, buyers,
    visitors = visitors, unit_cost = 3, rope = 0.05
  )
  printed <- paste(cli::ansi_strip(utils::capture.output(print(out))),
    collapse = " "
  )
  expect_match(printed, "Best tested price: 15", fixed = TRUE)
  expect_match(printed, "could earn at most", fixed = TRUE)
  expect_match(printed, "95% HDI", fixed = TRUE)
  plot <- autoplot(out)
  expect_s3_class(plot, "patchwork")
  expect_no_warning(patchwork::patchworkGrob(plot))
  free <- best_price(price_test(), price, buyers,
    visitors = visitors, monotone = FALSE
  )
  expect_null(attr(free, "between"))
  expect_no_warning(patchwork::patchworkGrob(autoplot(free)))
})

test_that("a price that nobody saw is left out", {
  data <- data.frame(p = 1:3, v = c(100, 0, 80), b = c(20, 0, 9))
  out <- best_price(data, p, b, visitors = v)
  expect_equal(out$price, c(1, 3))
  expect_false(anyNA(out$demand))
  expect_error(best_price(data[1:2, ], p, b, visitors = v),
    class = "best2_error_group_levels"
  )
})

test_that("best_price() checks monotone and the prices", {
  expect_error(
    best_price(price_test(), price, buyers, visitors = visitors, monotone = 1),
    class = "best2_error_bad_argument"
  )
  negative <- price_test()
  negative$price[1] <- -1
  expect_error(
    best_price(negative, price, buyers, visitors = visitors),
    class = "best2_error_bad_argument"
  )
})
