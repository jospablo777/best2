overlap_data <- function(n, interaction, seed) {
  withr::with_seed(seed, {
    button <- sample(c("old", "new"), n, replace = TRUE)
    price <- sample(c("old", "new"), n, replace = TRUE)
    spend <- 10 + 0.5 * (button == "new") + 0.2 * (price == "new") +
      interaction * (button == "new" & price == "new") +
      stats::rnorm(n, 0, ifelse(price == "new", 4, 2))
    data.frame(
      button = factor(button, c("old", "new")),
      price = factor(price, c("old", "new")), spend = spend
    )
  })
}

test_that("the interaction is the difference of two differences", {
  data <- overlap_data(2000, 0.8, seed = 1)
  o <- best_check_overlap(data, spend, button, price)
  m <- tapply(data$spend, list(data$button, data$price), mean)
  expected <- (m["new", "new"] - m["old", "new"]) -
    (m["new", "old"] - m["old", "old"])
  expect_equal(o$interaction, expected, tolerance = 1e-10)
  expect_equal(o$effect_in_treatment - o$effect_in_reference, expected,
    tolerance = 1e-10
  )
  reference <- stats::lm(spend ~ button * price, data = data)
  expect_equal(o$interaction, unname(stats::coef(reference)[4]),
    tolerance = 1e-10
  )
})

test_that("without an interaction the check rejects at its level", {
  # Assumption: two independent randomizations; the groups have different
  # variances, which HC2 allows.
  rejected <- vapply(1:1000, function(seed) {
    best_check_overlap(overlap_data(400, 0, seed), spend, button, price,
      alpha = 0.05
    )$interacts
  }, logical(1))
  expect_lt(abs(mean(rejected) - 0.05), 3 * sqrt(0.05 * 0.95 / 1000) + 0.01)
})

test_that("a real interaction is found and printed", {
  o <- best_check_overlap(
    overlap_data(8000, 1, seed = 2), spend, button,
    price
  )
  expect_true(o$interacts)
  expect_output(print(o), "The tests interact")
  quiet <- best_check_overlap(
    overlap_data(800, 0, seed = 3), spend, button,
    price
  )
  expect_output(print(quiet), "No evidence")
})

test_that("each test needs two arms with users in every pair", {
  data <- overlap_data(100, 0, seed = 4)
  data$button <- as.character(data$button)
  data$button[1] <- "third"
  expect_error(best_check_overlap(data, spend, button, price),
    class = "best2_error_bad_argument"
  )
  tiny <- overlap_data(100, 0, seed = 5)
  tiny <- tiny[!(tiny$button == "new" & tiny$price == "new"), ]
  expect_error(best_check_overlap(tiny, spend, button, price),
    class = "best2_error_too_few_rows"
  )
})

test_that("the overlap check needs every row in an arm and some spread", {
  d <- data.frame(
    y = stats::rnorm(40),
    a = rep(c("x", "y"), 20),
    b = rep(c("p", "p", "q", "q"), 10)
  )
  na <- d
  na$a[1] <- NA
  expect_error(
    best_check_overlap(na, y, a, b),
    class = "best2_error_missing_values"
  )
  flat <- d
  flat$y <- 1
  expect_error(
    best_check_overlap(flat, y, a, b),
    class = "best2_error_constant_group"
  )
})
