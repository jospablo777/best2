# Vitamin A and child survival: the counts and the estimates of Imbens & Rubin
# (2015, secs. 23.2 and 23.7), from Sommer & Zeger (1991).
children <- data.frame(
  offered = rep(c("no", "yes"), c(11588, 12094)),
  took = rep(c(FALSE, FALSE, TRUE), c(11588, 2419, 9675)),
  survived = rep(
    c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE),
    c(11514, 74, 2385, 34, 9663, 12)
  )
)

test_that("the effect on the takers is the published one", {
  out <- best_uptake(children, survived, offered, took,
    interval = "eti", draws = 40000
  )
  takers <- out[out$effect == "takers", ]
  expect_equal(takers$median, 0.0032, tolerance = 0.02)
  expect_equal(c(takers$lower, takers$upper), c(0.0010, 0.0055),
    tolerance = 0.03
  )
  expect_equal(out$median[out$effect == "uptake"], 0.800, tolerance = 0.001)
  # The comparison that chooses its own groups: 0.0065 in the book.
  expect_equal(attr(out, "naive"), 0.0065, tolerance = 0.02)
  expect_output(print(out), "Don't: they chose")
})

test_that("the interval holds the effect when the takers are different", {
  skip_on_cran()
  one <- function(i) {
    set.seed(i)
    z <- rep(0:1, each = 300)
    type <- sample(c("takes", "never"), 600, TRUE)
    took <- type == "takes" & z == 1
    y <- stats::rnorm(600) + 0.5 * (type == "takes") + 0.3 * took
    out <- best_uptake(data.frame(z, took, y), y, z, took, draws = 2000)
    c(
      out$lower[3] <= 0.3 && 0.3 <= out$upper[3], attr(out, "naive") - 0.3
    )
  }
  runs <- withr::with_preserve_seed(vapply(1:400, one, numeric(2)))
  # Binomial limits around 95% for 400 tests.
  expect_gt(mean(runs[1, ]), 0.91)
  # The comparison by use is far from the truth.
  expect_gt(mean(runs[2, ]), 0.2)
})

test_that("unusable offers are refused", {
  data <- data.frame(z = rep(0:1, each = 100), y = stats::rnorm(200))
  data$took <- rep(c(TRUE, FALSE), 100)
  expect_error(best_uptake(data, y, z, took),
    class = "best2_error_too_few_rows"
  )
  data$took <- data$z == 0
  expect_error(best_uptake(data, y, z, took),
    class = "best2_error_bad_argument"
  )
  data$took <- TRUE
  expect_error(best_uptake(data, y, z, took),
    class = "best2_error_bad_argument"
  )
  data$took <- ifelse(data$z == 1, "yes", "no")
  expect_error(best_uptake(data, y, z, took),
    "for the units that took the treatment",
    class = "best2_error_bad_argument"
  )
})

test_that("each arm needs 10 rows", {
  d <- data.frame(
    y = stats::rnorm(12), g = rep(c("a", "b"), 6), took = c(TRUE, FALSE)
  )
  expect_error(
    best_uptake(d, y, g, took, reference = "a"),
    class = "best2_error_too_few_rows"
  )
})
