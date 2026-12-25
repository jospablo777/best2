test_that("the sample ratio test matches chisq.test()", {
  data <- data.frame(arm = rep(c("a", "b"), times = c(10000, 10400)))
  checks <- best_check_data(data, arm)
  reference <- stats::chisq.test(c(10000, 10400), p = c(0.5, 0.5))
  expect_equal(checks$value[1], reference$p.value, tolerance = 1e-12)
  expect_equal(unname(reference$statistic), 7.84, tolerance = 1e-3)
  counts <- attr(checks, "counts")
  expect_equal(counts$expected, c(10200, 10200))
  # p = 0.0051 is above the 0.001 alarm.
  expect_equal(checks$status[1], "ok")
})

test_that("planned shares are respected and a mismatch is flagged", {
  data <- data.frame(arm = rep(c("a", "b"), times = c(9000, 1000)))
  expect_equal(
    best_check_data(data, arm, allocation = c(0.9, 0.1))$status[1],
    "ok"
  )
  checks <- best_check_data(data, arm)
  expect_equal(checks$status[1], "warning")
  expect_match(checks$detail[1], "more rows than planned")
  expect_match(checks$detail[1], "p < 0.001")
  expect_output(print(checks), "find the cause")
})

test_that("under a correct assignment the test rejects at its level", {
  # Assumption: arms assigned independently with the planned shares, so the
  # p-values are close to uniform; rejections at 1% stay within 3 Monte
  # Carlo standard errors of 1%.
  withr::local_seed(10)
  p <- replicate(4000, {
    counts <- stats::rmultinom(1, 3000, c(0.5, 0.3, 0.2))[, 1]
    srm_test(counts, c(0.5, 0.3, 0.2))
  })
  mcse <- sqrt(0.01 * 0.99 / 4000)
  expect_lt(abs(mean(p < 0.01) - 0.01), 3 * mcse)
})

test_that("a mismatch in one segment is found", {
  withr::local_seed(11)
  n <- 20000
  segment <- rep(paste0("s", 1:10), length.out = n)
  arm <- ifelse(stats::runif(n) < 0.5, "a", "b")
  # In segment s3, a third of arm b's rows are lost.
  lost <- segment == "s3" & arm == "b" & stats::runif(n) < 0.33
  data <- data.frame(arm = arm, segment = segment)[!lost, ]
  checks <- best_check_data(data, arm, segments = segment)
  table <- attr(checks, "segments")
  flagged <- table$segment[table$p_adjusted < 0.001]
  expect_equal(flagged, "s3")
  expect_match(checks$detail[checks$check == "sample_ratio_segments"], "s3")
})

test_that("units in two arms and repeated rows are found", {
  data <- data.frame(
    user = c(1:100, 3, 7, 7),
    arm = c(rep(c("a", "b"), 50), "b", "a", "a")
  )
  checks <- best_check_data(data, arm, unit = user)
  crossing <- checks[checks$check == "units_in_one_arm", ]
  expect_equal(crossing$status, "warning")
  expect_match(crossing$detail, "1 user value is in more than one arm")
  repeated <- checks[checks$check == "one_row_per_unit", ]
  expect_equal(repeated$status, "warning")
  clean <- best_check_data(data[1:100, ], arm, unit = user)
  expect_true(all(clean$status == "ok"))
})

test_that("covariate imbalance beyond chance is flagged", {
  withr::local_seed(12)
  n <- 4000
  arm <- rep(c("a", "b"), each = n / 2)
  before <- stats::rnorm(n) + 0.3 * (arm == "b")
  data <- data.frame(arm = arm, before = before, noise = stats::rnorm(n))
  checks <- best_check_data(data, arm, covariates = c(before, noise))
  balance <- checks[checks$check == "balance", ]
  expect_equal(balance$status, "warning")
  expect_match(balance$detail, "before")
  ok <- best_check_data(data, arm, covariates = noise)
  expect_equal(ok$status[ok$check == "balance"], "ok")
})

test_that("time periods split the sample ratio test by day", {
  day <- as.POSIXct("2026-01-01", tz = "UTC") + c(rep(0, 400), rep(86400, 400))
  arm <- c(rep(c("a", "b"), c(300, 100)), rep(c("a", "b"), 200))
  checks <- best_check_data(data.frame(arm, day), arm, time = day)
  table <- attr(checks, "segments")
  expect_equal(nrow(table), 2)
  expect_equal(table$segment[table$p_adjusted < 0.001], "2026-01-01")
})

test_that("best_check_data() rejects data it can't check", {
  expect_error(
    best_check_data(data.frame(arm = rep("a", 10)), arm),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_check_data(data.frame(arm = c("a", NA)), arm),
    class = "best2_error_missing_values"
  )
  expect_error(
    best_check_data(data.frame(arm = c("a", "b")), arm, allocation = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("a trigger that the treatment changes is flagged", {
  withr::local_seed(13)
  n <- 20000
  arm <- rep(c("a", "b"), each = n / 2)
  fair <- stats::runif(n) < 0.3
  checks <- best_check_data(data.frame(arm, fair), arm, trigger = fair)
  expect_true(all(checks$status == "ok"))
  # The treatment makes more units reach the trigger.
  skewed <- stats::runif(n) < ifelse(arm == "b", 0.35, 0.3)
  checks <- best_check_data(data.frame(arm, skewed), arm, trigger = skewed)
  expect_equal(checks$status[checks$check == "trigger_rate"], "warning")
  expect_equal(
    checks$status[checks$check == "sample_ratio_triggered"], "warning"
  )
  expect_error(
    best_check_data(data.frame(arm, x = 1), arm, trigger = x),
    class = "best2_error_bad_argument"
  )
})

triggered_test <- function(seed, leak = 0, n = 4000) {
  withr::with_seed(seed, {
    arm <- rep(c("old", "new"), each = n)
    triggered <- stats::runif(2 * n) < 0.3
    new <- arm == "new"
    data.frame(
      arm = arm, triggered = triggered,
      spend = stats::rgamma(2 * n, 2) + 0.3 * (new & triggered) +
        leak * (new & !triggered)
    )
  })
}

test_that("an effect among users who never saw the change is flagged", {
  status <- function(data) {
    out <- best_check_data(data, arm, trigger = triggered, outcome = spend)
    out$status[out$check == "untriggered_effect"]
  }
  expect_equal(status(triggered_test(1)), "ok")
  expect_equal(status(triggered_test(1, leak = 0.2)), "warning")
  # Level 1% when nothing is wrong, effect among the triggered included.
  flagged <- vapply(1:400, function(seed) {
    status(triggered_test(seed, n = 300)) == "warning"
  }, logical(1))
  expect_lte(mean(flagged), 0.03)
})

test_that("the comparison of untriggered units handles odd data", {
  data <- triggered_test(2, n = 100)
  expect_error(best_check_data(data, arm, outcome = spend),
    class = "best2_error_bad_argument"
  )
  data$spend[!data$triggered] <- 0
  out <- best_check_data(data, arm, trigger = triggered, outcome = spend)
  expect_equal(out$status[out$check == "untriggered_effect"], "ok")
  data$spend[!data$triggered & data$arm == "new"] <- 5
  out <- best_check_data(data, arm, trigger = triggered, outcome = spend)
  expect_equal(out$status[out$check == "untriggered_effect"], "warning")
  three <- rbind(data, transform(data[data$arm == "old", ], arm = "third"))
  out <- best_check_data(three, arm, trigger = triggered, outcome = spend)
  expect_equal(out$status[out$check == "untriggered_effect"], "warning")
})

test_that("the names of allocation decide which arm gets each share", {
  data <- data.frame(arm = rep(c("new", "old"), c(100, 900)))
  right <- best_check_data(data, arm, allocation = c(old = 0.9, new = 0.1))
  expect_equal(right$status[1], "ok")
  wrong <- best_check_data(data, arm, allocation = c(old = 0.1, new = 0.9))
  expect_equal(wrong$status[1], "warning")
  expect_error(
    best_check_data(data, arm, allocation = c(a = 0.5, b = 0.5)),
    "must be the arms",
    class = "best2_error_bad_argument"
  )
})

test_that("rows without a unit are counted", {
  data <- data.frame(
    arm = rep(c("a", "b"), 50), user = c(NA, NA, 3:99, 99)
  )
  out <- best_check_data(data, arm, unit = user)
  expect_equal(out$value[out$check == "units_known"], 2)
  expect_equal(out$status[out$check == "units_in_one_arm"], "warning")
  clean <- best_check_data(data[3:98, ], arm, unit = user)
  expect_false("units_known" %in% clean$check)
})

test_that("the sample ratio counts units, not rows", {
  # The same number of users, and the change brings them back twice as often.
  users <- data.frame(user = 1:2000, arm = rep(c("A", "B"), 1000))
  visits <- users[rep(1:2000, ifelse(users$arm == "A", 2, 4)), ]
  visits$device <- rep(c("phone", "desktop"), length.out = nrow(visits))
  by_row <- best_check_data(visits, arm)
  expect_equal(by_row$status[by_row$check == "sample_ratio"], "warning")
  by_user <- best_check_data(visits, arm, unit = user, segments = device)
  ratio <- by_user[grepl("sample_ratio", by_user$check), ]
  expect_equal(ratio$status, c("ok", "ok"))
  expect_equal(attr(by_user, "counts")$observed, c(1000, 1000))
  expect_match(ratio$detail[1], "by user")

  # Users that the log of one arm lost.
  lost <- visits[!(visits$arm == "B" & visits$user %% 10 == 0), ]
  check <- best_check_data(lost, arm, unit = user)
  expect_equal(check$status[check$check == "sample_ratio"], "warning")
  expect_match(check$detail[check$check == "sample_ratio"], "values of user")
})

test_that("a unit is triggered when any of its rows is", {
  visits <- data.frame(
    user = rep(1:400, each = 2), arm = rep(c("A", "B"), each = 400),
    seen = rep(c(FALSE, TRUE), 400)
  )
  check <- best_check_data(visits, arm, unit = user, trigger = seen)
  expect_match(check$detail[check$check == "trigger_rate"], "A 100%, B 100%")
})

test_that("a column argument selects one column", {
  d <- data.frame(g = c("a", "b"), u = 1:2, v = 1:2)
  expect_error(
    best_check_data(d, g, unit = c(u, v)),
    class = "best2_error_bad_argument"
  )
})

test_that("data checks take factors, dates and small segments", {
  withr::local_seed(12)
  n <- 2000
  data <- data.frame(
    arm = factor(sample(c("a", "b"), n, replace = TRUE)),
    day = as.Date("2026-01-01") + sample(0:13, n, replace = TRUE),
    segment = sample(c(paste0("s", 1:5), "rare"), n,
      replace = TRUE, prob = c(rep(0.198, 5), 0.01)
    ),
    bought = stats::runif(n) < 0.2,
    reached = stats::runif(n) < 0.5
  )
  checks <- best_check_data(data, arm,
    time = day, segments = segment, trigger = reached, outcome = bought
  )
  expect_s3_class(checks, "best2_data_check")
  expect_true("sample_ratio_segments" %in% checks$check)
})

test_that("data checks print their verdict", {
  data <- data.frame(
    user = c(1:100, 3, 7, NA),
    arm = c(rep(c("a", "b"), 50), "b", "a", "a")
  )
  bad <- best_check_data(data, arm, unit = user)
  expect_output(print(bad), "check")
  good <- best_check_data(data[1:100, ], arm)
  expect_output(print(good), "pass the checks")
})
