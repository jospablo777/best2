# Reading scores of two classes in each of eight schools (Imbens & Rubin, 2015,
# table 10.1): published effect 13.4 with standard error 4.6.
reading <- data.frame(
  school = rep(1:8, 2), television = rep(c("no", "yes"), each = 8),
  score = c(
    54.6, 56.5, 75.2, 75.6, 55.3, 59.3, 87.0, 73.7,
    60.6, 55.5, 84.8, 101.9, 70.6, 78.4, 84.2, 108.6
  )
)

paired_reading <- function(...) {
  best_fit(reading, score, television,
    reference = "no", pair = school, seed = 1, ...
  )
}

test_that("pairs give the published effect", {
  skip_on_cran()
  fit <- paired_reading(family = "mean")
  expect_equal(mean(fit$draws$difference), 13.4, tolerance = 0.04)
  # Eight pairs: with a flat prior the mean of the differences has a t
  # posterior with 7 degrees of freedom and scale 4.6, whose SD is
  # 4.6 * sqrt(7 / 5) (Gelman et al., 2013, sec. 3.2).
  expect_equal(
    stats::sd(fit$draws$difference), 4.6 * sqrt(7 / 5),
    tolerance = 0.1
  )
  expect_equal(fit$pair$pairs, 8)
  wide <- best_fit(reading, score, television,
    reference = "no", family = "mean", seed = 1
  )
  # The variance ratio is that of the two fits.
  expect_equal(
    (stats::sd(fit$draws$difference) / stats::sd(wide$draws$difference))^2,
    fit$pair$variance_ratio,
    tolerance = 0.2
  )
})

test_that("a paired fit reads as two arms everywhere", {
  skip_on_cran()
  fit <- paired_reading(rope = 2)
  expect_output(print(fit), "yes minus no, within pairs")
  expect_output(print(fit), "yes higher with probability")
  expect_equal(unique(best_effects(fit)$contrast), "yes - no")
  expect_match(autoplot(fit)$labels$title, "^yes minus no")
  expect_match(best_decide(fit)$statement, "^yes is higher than no")
  text <- gsub("\n", " ", paste(
    suppressMessages(format(best_report(fit))),
    collapse = " "
  ))
  expect_match(text, "within 8 pairs", fixed = TRUE)
})

test_that("checks of a paired fit take the raw data", {
  skip_on_cran()
  fit <- paired_reading()
  differences <- reading$score[9:16] - reading$score[1:8]
  classical <- suppressMessages(best_frequentist(fit, reading))
  expected <- stats::t.test(differences)
  expect_equal(classical$method, c("Paired t", "Trimmed t"))
  expect_equal(classical$p_value[classical$method == "Paired t"],
    expected$p.value,
    tolerance = 1e-8
  )
  expect_s3_class(suppressMessages(best_check(fit, reading)), "best2_check")
  expect_equal(ncol(log_lik(fit, reading, ndraws = 5)), 8)
  refits <- best_sensitivity(fit, method = "refit", data = reading)
  expect_equal(refits$median, rep(13.1, nrow(refits)), tolerance = 0.1)
})

test_that("incomplete and repeated pairs are handled", {
  skip_on_cran()
  expect_message(
    fit <- best_fit(reading[-1, ], score, television,
      reference = "no", pair = school, seed = 1
    ),
    class = "best2_message_pairs_dropped"
  )
  expect_equal(fit$pair$pairs, 7)
  expect_error(
    best_fit(rbind(reading, reading[1, ]), score, television,
      reference = "no", pair = school
    ),
    class = "best2_error_bad_argument"
  )
  expect_error(best_fit(reading, score, pair = school),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_fit(reading, score, television,
      reference = "no", pair = school, family = "count"
    ),
    class = "best2_error_unsupported"
  )
})

test_that("pairs analysed as separate units are pointed out", {
  skip_on_cran()
  fit <- best_fit(reading, score, television, reference = "no", seed = 1)
  rows <- best_assumptions(fit, data = reading, cluster = school)
  row <- rows[grepl("independent", rows$assumption), ]
  expect_equal(row$status, "warning")
  expect_match(row$fix, "pair = school", fixed = TRUE)
})

test_that("a few rows of decimals are not a rating", {
  skip_on_cran()
  fit <- paired_reading()
  rows <- best_assumptions(fit)
  expect_equal(rows$status[grepl("ordinal", rows$assumption)], "ok")
})

test_that("pairs need an id, two arms and two complete pairs", {
  d <- data.frame(
    id = rep(1:3, 2), g = rep(c("a", "b"), each = 3), y = stats::rnorm(6)
  )
  gap <- d
  gap$id[1] <- NA
  expect_error(
    best_fit(gap, y, g, reference = "a", pair = id),
    class = "best2_error_missing_values"
  )
  three <- data.frame(
    id = rep(1:2, 3), g = rep(c("a", "b", "c"), each = 2), y = 1:6
  )
  expect_error(
    best_fit(three, y, g, reference = "a", pair = id),
    class = "best2_error_unsupported"
  )
  few <- d[c(1, 4, 2, 6), ]
  few$id <- c(1, 1, 2, 3)
  expect_error(
    best_fit(few, y, g, reference = "a", pair = id),
    class = "best2_error_too_few_rows"
  )
})

test_that("pairs take 0/1 outcomes and say when pairing gains nothing", {
  skip_on_cran()
  withr::local_seed(5)
  base <- stats::rnorm(40)
  d <- data.frame(
    id = rep(1:40, 2), g = rep(c("a", "b"), each = 40),
    y = c(base, -base + stats::rnorm(40, 0.3, 0.2))
  )
  quick <- best_sampler(chains = 1, iter = 400, warmup = 200)
  fit <- suppressMessages(suppressWarnings(
    best_fit(d, y, g, reference = "a", pair = id, seed = 1, sampler = quick)
  ))
  expect_output(print(fit), "pairing gained nothing")
  # Differences of 0/1 outcomes take three values, which the t model of the
  # differences can't describe; the error points to paired rates.
  d$won <- d$y > 0
  expect_error(
    best_fit(d, won, g, reference = "a", pair = id),
    "with `pair`",
    class = "best2_error_binary_outcome"
  )
})
