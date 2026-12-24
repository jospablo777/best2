quick_fit <- function(...) {
  best_fit(..., seed = 1, sampler = best_sampler(cores = 1))
}

# 200 users of two groups with about `rows` rows each, whose rows are alike.
user_rows <- function(alike = 1, rows = 4) {
  users <- data.frame(
    user = sprintf("u%03d", 1:200), page = rep(c("old", "new"), 100),
    own = stats::rnorm(200, 0, alike)
  )
  out <- users[rep(1:200, 1 + stats::rpois(200, rows - 1)), ]
  out$spend <- out$own + stats::rnorm(nrow(out))
  out$own <- NULL
  out
}

test_that("a fit keeps its warnings and notes, and the print says so", {
  data <- withr::with_seed(1, user_rows())
  expect_warning(
    fit <- best_fit(data, spend, page, reference = "old", seed = 1),
    class = "best2_warning_repeated_units"
  )
  notes <- best_notes(fit)
  expect_equal(notes$class, "best2_warning_repeated_units")
  expect_match(notes$message, "`user` repeats")
  expect_false(anyNA(notes$do))
  expect_output(print(fit), "1 warning about this fit: best_notes\\(fit\\)")
  expect_output(print(notes), "one row per unit")
  # The call is the one of the user, not the one inside.
  expect_equal(fit$call$outcome, quote(spend))
})

test_that("silenced notes are still in the fit", {
  withr::local_options(best2.quiet = TRUE)
  data <- withr::with_seed(2, data.frame(
    g = rep(c("a", "b"), each = 1000),
    y = stats::rgamma(2000, 0.5) * rep(1:2, each = 1000)
  ))
  expect_no_message(fit <- quick_fit(data, y, g, reference = "a"))
  expect_true("best2_message_centers_widened" %in% best_notes(fit)$class)
  expect_match(
    best_notes(fit)$message, "centers differ by .* and the means by",
    all = FALSE
  )
})

test_that("a clean fit has no notes", {
  fit <- quick_fit(smart_drug, iq, group)
  expect_equal(nrow(best_notes(fit)), 0)
  expect_output(print(best_notes(fit)), "No warnings and no notes")
  # A fit saved by an older version has none either.
  fit$notes <- NULL
  expect_equal(nrow(best_notes(fit)), 0)
})

test_that("every warning and note has its explanation", {
  guide <- best_notes()
  classes <- grep("_(warning|message)_", names(condition_classes), value = TRUE)
  expect_setequal(guide$class, classes)
  expect_equal(anyDuplicated(guide$class), 0)
  expect_false(anyNA(guide))
  expect_equal(guide$type == "warning", grepl("_warning_", guide$class))
  # The help pages and articles it names exist.
  help <- sub("^\\?", "", grep("^\\?", guide$read, value = TRUE))
  expect_true(all(help %in% getNamespaceExports("best2")))
  expect_output(print(guide), "Means:")
})

test_that("repeated users are found by chance, not by the name", {
  arm <- rep(c("a", "b"), each = 500)
  data <- withr::with_seed(3, data.frame(
    arm = arm,
    # The rows of a visitor are in one group; those of a country in both.
    visitor = paste0(arm, rep(1:100, 10)),
    country = sample(1:40, 1000, replace = TRUE),
    row = 1:1000, value = stats::rnorm(1000)
  ))
  expect_equal(find_units(data, arm, "arm")$column, "visitor")
  expect_null(find_units(data[-2], arm, "arm"))
  # A pair of rows of each unit, assigned one by one, is not a unit.
  data$visitor <- rep(1:500, 2)
  expect_null(find_units(data, arm, "arm"))
})

test_that("repeated users whose rows are not alike don't matter", {
  data <- withr::with_seed(4, user_rows(alike = 0))
  expect_no_warning(quick_fit(data, spend, page, reference = "old"))
})

test_that("group sizes that chance doesn't explain are told", {
  sizes <- function(...) data.frame(n = c(...))
  expect_message(
    inform_group_sizes(sizes(50900, 49100), NULL),
    class = "best2_message_group_sizes"
  )
  expect_no_message(inform_group_sizes(sizes(50100, 49900), NULL))
  # A plan was given and checked, or the sizes are far from equal.
  expect_no_message(inform_group_sizes(sizes(50900, 49100), c(0.5, 0.5)))
  expect_no_message(inform_group_sizes(sizes(90000, 10000), NULL))
})

test_that("a covariate that the test moved is told", {
  data <- withr::with_seed(5, data.frame(
    g = rep(c("a", "b"), each = 400), y = stats::rnorm(800)
  ))
  data$after <- data$y + (data$g == "b") + stats::rnorm(800)
  expect_message(
    quick_fit(data, y, g, reference = "a", covariates = after),
    class = "best2_message_covariate_moved"
  )
})

test_that("arms that don't overlap in a covariate are warned about", {
  # Like islands with different species: c lives only in arm b.
  data <- withr::with_seed(5, data.frame(
    g = rep(c("a", "b"), each = 200),
    kind = c(rep(c("x", "y"), 100), rep(c("x", "c"), 100))
  ))
  data$y <- stats::rnorm(400) + 3 * (data$kind == "c")
  suppressMessages(expect_warning(
    fit <- quick_fit(data, y, g, reference = "a", covariates = kind),
    class = "best2_warning_covariate_no_overlap"
  ))
  # No gain from slopes that come from the prior.
  expect_no_match(capture.output(print(fit)), "times the rows")
  expect_true(is.na(glance(fit)$variance_ratio))
  # The rows both arms share overlap.
  shared <- data[data$kind == "x", ]
  shared$z <- stats::rnorm(nrow(shared))
  expect_no_warning(suppressMessages(
    quick_fit(shared, y, g, reference = "a", covariates = z)
  ))
})

test_that("a value that pulls the center away from the rows is a warning", {
  data <- withr::with_seed(6, data.frame(
    g = rep(c("a", "b"), each = 500), y = stats::rnorm(1000, 5, 3)
  ))
  many <- rep(1:10, 100) <= 3
  # Near the center of the others it pulls nothing.
  data$y[many] <- 5
  expect_message(
    expect_no_warning(quick_fit(data, y, g, reference = "a")),
    class = "best2_message_point_mass"
  )
  # And 30 SDs away it is an outlier, which the t model leaves aside.
  data$y[many] <- 100
  expect_no_warning(suppressMessages(quick_fit(data, y, g, reference = "a")))
  data$y[many] <- 8
  warned <- expect_warning(
    quick_fit(data, y, g, reference = "a"),
    class = "best2_warning_large_mass"
  )
  expect_match(conditionMessage(warned), "\"a\" and 30% of \"b\" is the single")
  # The numbers of the message: the interval and the center of the others.
  text <- gsub("\\s+", " ", conditionMessage(warned))
  text <- sub("The difference.*", "", sub(".*HDI", "", text))
  shown <- as.numeric(
    regmatches(text, gregexpr("[0-9]+[.]?[0-9]*", text))[[1]]
  )
  expect_length(shown, 3)
  expect_true(shown[1] > shown[3] && shown[2] > shown[3])
  # Speeds recorded in steps of 10 km/s: 30% of one experiment is 810.
  light <- datasets::morley[datasets::morley$Expt %in% c(1, 5), ]
  expect_no_warning(suppressMessages(
    quick_fit(light, Speed, Expt, reference = "1")
  ))
})

test_that("messages speak of the values that the user gave", {
  data <- withr::with_seed(7, data.frame(
    g = rep(c("a", "b"), each = 40), y = stats::rlnorm(80, 3, 0.6),
    id = rep(1:40, 2)
  ))
  some <- data
  some$y[rep(1:10, 8) <= 3] <- 9.99
  # The lognormal model compares means, and has its own warning about them.
  fit <- suppressMessages(suppressWarnings(
    quick_fit(some, y, g, reference = "a", family = "lognormal")
  ))
  expect_no_match(fit$notes$class, "mass")
  most <- data
  most$y[1:37] <- 9.99
  for (family in c("lognormal", "hurdle")) {
    error <- expect_error(
      quick_fit(most, y, g, reference = "a", family = family),
      class = "best2_error_point_mass"
    )
    expect_match(conditionMessage(error), "is the single value 9.99")
    expect_match(gsub("\\s+", " ", conditionMessage(error)), "lognormal model")
    expect_no_match(conditionMessage(error), "2.30")
  }
  constant <- data
  constant$y[constant$g == "a"] <- 9.99
  error <- expect_error(
    quick_fit(constant, y, g, reference = "a", family = "lognormal"),
    class = "best2_error_constant_group"
  )
  expect_match(conditionMessage(error), "values are 9.99")
  # In pairs the model sees the changes.
  same <- data
  same$y[41:80] <- same$y[1:40] + c(rep(0, 24), 3 + 1:16 / 10)
  error <- expect_error(
    quick_fit(same, y, g, reference = "a", pair = id),
    class = "best2_error_point_mass"
  )
  expect_match(conditionMessage(error), "60% of the changes in \"y\"")
})

test_that("the print says when a clear difference is small or uncertain", {
  data <- withr::with_seed(7, data.frame(
    g = rep(c("a", "b"), each = 1e5), y = stats::rnorm(2e5)
  ))
  data$y <- data$y + 0.03 * (data$g == "b")
  fit <- quick_fit(data, y, g, reference = "a")
  expect_output(print(fit), "A clear difference, and a small one")
  fit <- quick_fit(data, y, g, reference = "a", rope = 0.1)
  expect_no_match(paste(format_hints(fit), collapse = " "), "small one")
  few <- data.frame(g = rep(c("a", "b"), each = 6), y = c(1:6, 11:16) + 0.5)
  fit <- quick_fit(few, y, g, reference = "a")
  expect_output(print(fit), "Few rows")
})

test_that("a record of winners, or a short one, is told", {
  expect_warning(
    warn_record(c(2, 2.5, 3, -2.2, 4, 2.1, 2.3, 2.6, 3.1, 5)),
    class = "best2_warning_only_winners"
  )
  expect_message(warn_record(c(0.1, 1, 2)), class = "best2_message_few_tests")
  expect_no_message(warn_record(withr::with_seed(1, stats::rnorm(40, 0, 2))))
})

test_that("the report has the warnings of the fit", {
  data <- withr::with_seed(1, user_rows())
  fit <- suppressWarnings(
    best_fit(data, spend, page, reference = "old", rope = 0.2, seed = 1)
  )
  report <- suppressMessages(best_report(fit))
  expect_match(report[["warnings"]], "`user` repeats.*times as wide")
  expect_no_match(report[["warnings"]], "best_aggregate")
  fit$notes <- fit$notes[0, ]
  expect_false("warnings" %in% names(suppressMessages(best_report(fit))))
})

test_that("aggregated rows are not taken for units", {
  data <- withr::with_seed(9, data.frame(
    g = rep(c("a", "b"), each = 60), y = stats::rnorm(120),
    id = rep(1:40, 3), n = 1 + stats::rpois(120, 5)
  ))
  data$id <- paste(data$g, data$id %% 20)
  data$y <- data$y + as.integer(factor(data$id))
  expect_no_warning(
    suppressMessages(quick_fit(data, y, g, reference = "a", weights = n))
  )
})

test_that("arms below the sizes of the studies are told", {
  data <- data.frame(
    g = rep(c("a", "b"), each = 3),
    y = c(0.3, -0.8, 1.1, 1.2, 2.5, 0.9)
  )
  expect_message(
    quick_fit(data[-1, ], y, g, reference = "a"), "has 2 rows",
    class = "best2_message_small_arm"
  )
  fit <- quick_fit(data, y, g, reference = "a")
  expect_false("best2_message_small_arm" %in% best_notes(fit)$class)
})

test_that("one group with few rows, or few pairs, is told", {
  y <- c(0.3, -0.8, 1.1)
  expect_message(
    quick_fit(data.frame(y = y[1:2]), y, reference = 0), "only 2 rows",
    class = "best2_message_small_arm"
  )
  fit <- quick_fit(data.frame(y = y), y, reference = 0)
  expect_false("best2_message_small_arm" %in% best_notes(fit)$class)
  pairs <- data.frame(
    id = rep(1:2, 2), g = rep(c("a", "b"), each = 2), y = c(y, 0.5)
  )
  expect_message(
    quick_fit(pairs, y, g, reference = "a", pair = id), "only 2 pairs",
    class = "best2_message_small_arm"
  )
})
