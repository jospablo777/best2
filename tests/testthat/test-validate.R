# Input checks run before sampling, so these tests are fast. Each error has a
# class test and a snapshot of its message.

two_arms <- function(n = 10) {
  withr::with_seed(1, tibble::tibble(
    y = rnorm(2 * n),
    g = rep(c("a", "b"), each = n),
    x = rnorm(2 * n)
  ))
}

test_that("data must be an ungrouped data frame in memory", {
  expect_error(best_fit(1:3, y, g), class = "best2_error_not_data_frame")
  grouped <- dplyr::group_by(two_arms(), g)
  expect_error(best_fit(grouped, y, g), class = "best2_error_grouped_data")
  expect_snapshot(best_fit(grouped, y, g), error = TRUE)
})

test_that("columns must exist", {
  expect_error(best_fit(two_arms(), z, g), class = "best2_error_missing_column")
  expect_snapshot(best_fit(two_arms(), z, g), error = TRUE)
})

test_that("misspelt arguments are caught", {
  expect_error(best_fit(two_arms(), y, g, referense = "a"))
})

test_that("the outcome must be numeric and complete", {
  d <- two_arms()
  d$t <- letters[seq_len(nrow(d))]
  expect_error(best_fit(d, t, g, reference = "a"),
    class = "best2_error_outcome_type"
  )
  # 0/1 and logical outcomes point to the binomial family.
  d$l <- d$y > 0
  expect_error(best_fit(d, l, g, reference = "a"),
    class = "best2_error_binary_outcome"
  )
  d$b <- as.numeric(d$l)
  expect_error(best_fit(d, b, g, reference = "a"),
    class = "best2_error_binary_outcome"
  )
  d$y[3] <- NA
  expect_error(best_fit(d, y, g, reference = "a"),
    class = "best2_error_missing_values"
  )
  expect_snapshot(best_fit(d, y, g, reference = "a"), error = TRUE)
  d$y[3] <- Inf
  expect_error(best_fit(d, y, g, reference = "a"),
    class = "best2_error_infinite_values"
  )
})

test_that("arms are checked", {
  d <- two_arms()
  expect_error(best_fit(d, y, g), class = "best2_error_reference_required")
  expect_snapshot(best_fit(d, y, g), error = TRUE)
  expect_error(best_fit(d, y, g, reference = "c"),
    class = "best2_error_reference_unknown"
  )
  d$g <- "a"
  expect_error(best_fit(d, y, g, reference = "a"),
    class = "best2_error_group_levels"
  )
  d <- two_arms()
  d$g[2:10] <- "b"
  expect_error(best_fit(d, y, g, reference = "a"),
    class = "best2_error_too_few_rows"
  )
  d <- two_arms()
  d$y[d$g == "b"] <- 4
  expect_error(best_fit(d, y, g, reference = "a"),
    class = "best2_error_constant_group"
  )
})

test_that("factor and logical groups have a default reference", {
  expect_equal(
    code_arms(
      factor(c("x", "y", "x", "y"), levels = c("y", "x")), "g", NULL
    )$arms$name,
    c("y", "x")
  )
  expect_equal(
    code_arms(c(TRUE, FALSE, TRUE, FALSE), "g", NULL)$arms$name,
    c("FALSE", "TRUE")
  )
})

test_that("the ROPE is one positive number or two increasing numbers", {
  expect_equal(check_rope(0.5), c(-0.5, 0.5))
  expect_equal(check_rope(c(-1, 2)), c(-1, 2))
  expect_null(check_rope(NULL))
  expect_error(check_rope(-1), class = "best2_error_rope_shape")
  expect_error(check_rope(c(2, 1)), class = "best2_error_rope_shape")
  expect_snapshot(check_rope(c(2, 1)), error = TRUE)
})

test_that("allocation must sum to one", {
  arms <- tibble::tibble(arm = 1:2, name = c("a", "b"), n = c(10, 10))
  expect_equal(check_allocation(0.3, arms), c(0.7, 0.3))
  expect_error(check_allocation(c(0.5, 0.6), arms),
    class = "best2_error_bad_argument"
  )
})

test_that("covariates are checked", {
  d <- two_arms()
  d$x[2] <- NA
  expect_error(best_fit(d, y, g, reference = "a", covariates = x),
    class = "best2_error_missing_values"
  )
  d$x <- 1
  expect_error(best_fit(d, y, g, reference = "a", covariates = x),
    class = "best2_error_covariate"
  )
})

test_that("few rows for many covariates are warned about", {
  arms <- data.frame(name = c("a", "b"), n = c(50, 20))
  expect_no_warning(check_rows_per_covariate(arms, 2))
  expect_warning(check_rows_per_covariate(arms, 3),
    class = "best2_warning_few_rows_per_covariate"
  )
})

test_that("missing covariates can use an indicator", {
  d <- tibble::tibble(x = c(1, NA, 3, 4))
  expect_message(m <- build_covariates(d, "x"),
    class = "best2_message_missing_covariate"
  )
  expect_equal(colnames(m), c("x", "x_missing"))
  expect_equal(m[, "x"], c(1, 8 / 3, 3, 4))
  expect_equal(m[, "x_missing"], c(0, 1, 0, 0))
})

test_that("ordinal outcomes are flagged", {
  expect_warning(check_ordinal(rep(c(1, 2, 3, 2, 5), 2), "y"),
    class = "best2_warning_ordinal"
  )
  expect_no_warning(check_ordinal(rep(c(1.5, 2, 3), 4), "y"))
  expect_no_warning(check_ordinal(1:50, "y"))
})

test_that("only what could be a rating looks ordinal", {
  ratings <- list(
    stars = 1:5, promoters = 0:10, agreement = -3:3, two = c(0, 1),
    pain = c(0, 25, 50, 75, 100), tens = seq(0, 100, by = 10)
  )
  for (values in ratings) {
    expect_true(looks_ordinal(values, 40))
  }
  measurements <- list(
    weights = c(3900, 4200, 4450, 4700, 4750, 5000), ages = 20:29,
    temperatures = 15:24, amounts = c(0, 100, 200, 500), halves = c(1.5, 2, 3)
  )
  for (values in measurements) {
    expect_false(looks_ordinal(values, 1000))
  }
  # A handful of rows has few values of anything.
  expect_false(looks_ordinal(1:5, 9))
  expect_true(looks_ordinal(1:5, 10))
  expect_false(looks_ordinal(3, 100))
})

test_that("best_fit() and best_assumptions() agree on what is a rating", {
  skip_on_cran()
  quick <- best_sampler(chains = 2, iter = 2000, warmup = 500, cores = 1)
  # Ten penguins, in grams (Gorman, Williams & Fraser, 2014).
  weights <- data.frame(
    y = c(5000, 4750, 5950, 4950, 5050, 4200, 4450, 5000, 4750, 4700)
  )
  expect_no_warning(
    fit <- best_fit(weights, y, seed = 1, sampler = quick),
    class = "best2_warning_ordinal"
  )
  expect_equal(assumption_metric(fit)$status, "ok")
  stars <- data.frame(y = rep(1:5, 8))
  expect_warning(
    fit <- best_fit(stars, y, seed = 1, sampler = quick),
    class = "best2_warning_ordinal"
  )
  expect_equal(assumption_metric(fit)$status, "warning")
})

test_that("a value that holds a large share of an arm is found", {
  found <- function(...) {
    y <- list(...)
    names <- letters[seq_along(y)]
    masses <- check_point_mass(
      lapply(y, \(v) profiles_of(v)[[1]]),
      tibble::tibble(arm = seq_along(y), name = names)
    )
    vapply(masses, \(m) paste(m$name, if (m$large) "large"), "")
  }
  with_zeros <- function(zeros) {
    c(rep(0, zeros), seq(1, 100, length.out = 100 - zeros))
  }
  expect_equal(found(with_zeros(10)), "a ")
  # From a quarter of the rows on it can move the center.
  expect_equal(found(with_zeros(40)), "a large")
  # A small one in the first arm used to hide a large one in the second.
  expect_equal(found(with_zeros(10), with_zeros(40)), c("a ", "b large"))
  expect_length(found(seq(0, 1, length.out = 100)), 0)
  # Inside the range it takes a quarter of the rows.
  middle <- seq(1, 100, length.out = 100)
  expect_length(found(replace(middle, 40:59, 50.5)), 0)
  expect_equal(found(replace(middle, 36:65, 50.5)), "a large")
  # A wide step repeats every value, and the most common one is no exception.
  steps <- rep(-6:6, c(1, 1, 2, 5, 12, 20, 26, 20, 11, 5, 2, 1, 1))
  expect_length(found(steps), 0)
})

test_that("a mass the t model can't describe stops the fit", {
  arms <- tibble::tibble(arm = 1, name = "a")
  y <- c(rep(0, 50), seq(1, 100, length.out = 50))
  expect_error(check_point_mass(profiles_of(y), arms),
    class = "best2_error_point_mass"
  )
  # A higher lower limit for nu moves the limit up.
  expect_length(check_point_mass(profiles_of(y), arms, nu_lower = 2.5), 1)
  expect_equal(degenerate_share(1), 0.45)
  expect_equal(degenerate_share(Inf), 0.9)
})

test_that("the error names every arm with too many equal values", {
  arms <- tibble::tibble(arm = 1:3, name = c("Ushuaia", "Buenos {Aires}", "c"))
  dry <- function(zeros) c(rep(0, zeros), seq(1, 50, length.out = 100 - zeros))
  mixed <- c(rep(7, 60), seq(1, 50, length.out = 40))
  message_for <- function(...) {
    error <- expect_error(
      check_point_mass(lapply(list(...), \(y) profiles_of(y)[[1]]), arms),
      class = "best2_error_point_mass"
    )
    unwrap_message(conditionMessage(error))
  }
  expect_match(
    message_for(dry(58), dry(75), dry(10)),
    fixed = TRUE,
    "58% of \"Ushuaia\" and 75% of \"Buenos {Aires}\" is the single value 0;"
  )
  expect_match(
    message_for(dry(10), dry(75), dry(10)),
    fixed = TRUE,
    "75% of \"Buenos {Aires}\" is the single value 0; the t model"
  )
  expect_match(
    message_for(dry(58), dry(10), mixed),
    fixed = TRUE,
    "is the single value 0 and 60% of \"c\" is the single value 7;"
  )
  many <- lapply(seq(50, 90, by = 10), \(zeros) profiles_of(dry(zeros))[[1]])
  expect_equal(
    name_masses(many, letters[1:5]),
    paste(
      "90% of \"e\", 80% of \"d\", 70% of \"c\" and 2 more groups is the",
      "single value 0"
    )
  )
})

test_that("tie share is computed from frequencies", {
  a <- c(1, 1, 2, 3)
  b <- c(1, 2, 2, 4)
  expect_equal(tie_share_sorted(sort(a), sort(b)), mean(outer(a, b, "==")))
})

test_that("a sample ratio mismatch is detected (Larsen et al., 2024)", {
  expect_equal(signif(srm_test(c(5000, 5300), c(0.5, 0.5)), 2), 0.0031)
  expect_equal(signif(srm_test(c(5000, 5050), c(0.5, 0.5)), 3), 0.618)
  arms <- tibble::tibble(arm = 1:2, name = c("a", "b"), n = c(5000, 5600))
  expect_warning(check_srm(arms, c(0.5, 0.5)), class = "best2_warning_srm")
})

test_that("sampler settings are checked", {
  expect_error(best_sampler(chains = 0), class = "best2_error_bad_argument")
  expect_error(best_sampler(iter = 100, warmup = 200),
    class = "best2_error_bad_argument"
  )
  expect_equal(best_sampler("precise")$iter, 11000L)
  expect_snapshot(best_sampler())
})

test_that("priors are checked", {
  expect_error(best_priors(nu = prior_exponential(lower = 0.5)),
    class = "best2_error_nu_limit"
  )
  expect_error(best_priors("classic", effect = prior_normal(0, 1)),
    class = "best2_error_bad_argument"
  )
})

test_that("profiles hold what the checks need", {
  y <- c(5, 1, 3, 3, 3, 9)
  p <- profiles_of(y)[[1]]
  expect_equal(p$sorted, sort(y))
  expect_equal(p$n_distinct, 4)
  expect_equal(p$top_value, 3)
  expect_equal(p$top_count, 3)
  expect_equal(p$median, stats::median(y))
  expect_equal(p$mad, stats::mad(y))
  arms <- tibble::tibble(arm = 1, name = "a")
  quantiles <- arm_quantiles(profiles_of(y), arms)
  expect_equal(quantiles$value, stats::quantile(y, seq(0, 1, 0.01),
    names = FALSE
  ))
})

test_that("ties are counted only when both arms can reach the threshold", {
  arms <- tibble::tibble(arm = 1:2, name = c("a", "b"))
  few <- c(rep(1:3, 40))
  profiles <- arm_profiles(c(few, few), rep(1:2, each = 120), arms)
  expect_message(check_ties(profiles), class = "best2_message_ties")
  smooth <- arm_profiles(
    c(few, seq(0.5, 99, length.out = 120)),
    rep(1:2, each = 120), arms
  )
  expect_silent(check_ties(smooth))
})

test_that("data that is not the data of the fit is refused", {
  fit <- local_example_fit()
  missing <- "best2_error_missing_column"
  bad <- "best2_error_bad_argument"
  expect_error(best_check(fit, data.frame(a = 1)), class = missing)
  expect_error(best_frequentist(fit, data.frame(a = 1)), class = missing)
  expect_error(best_quantile_effects(fit, data.frame(a = 1)), class = missing)
  expect_error(best_check(fit, smart_drug[-1, ]), "not the data of the fit",
    class = bad
  )
})

test_that("allocation names must be the arms", {
  data <- data.frame(g = rep(c("a", "b"), 10), y = seq_len(20))
  expect_error(
    best_fit(data, y, g, reference = "a", allocation = c(z = 0.5, w = 0.5)),
    "must be the arms",
    class = "best2_error_bad_argument"
  )
})

test_that("an arm without positive values is named by the hurdle family", {
  data <- data.frame(
    g = rep(c("a", "b"), each = 20), y = c(rep(0, 20), 1:20)
  )
  expect_error(
    suppressWarnings(
      best_fit(data, y, g, reference = "a", family = "hurdle")
    ),
    "no value above zero",
    class = "best2_error_group_levels"
  )
})

test_that("the family for many zeros depends on the tail", {
  withr::local_seed(1)
  profiles <- function(positive) {
    y <- c(rep(0, 3000), positive, rep(0, 3000), rev(positive) * 1.1)
    arms <- data.frame(arm = 1:2, name = c("a", "b"))
    arm_profiles(y, rep(1:2, each = length(y) / 2), arms)
  }
  short <- stats::rlnorm(400, 3, 0.5)
  long <- stats::rlnorm(400, 3, 2.5)
  expect_equal(family_with_zeros(profiles(short)), "mean")
  expect_equal(family_with_zeros(profiles(long)), "hurdle")
  # A long tail that is not lognormal: most buyers alike and a few giants.
  giants <- c(stats::rlnorm(395, 3, 0.2), 20000 * 1:5)
  expect_equal(family_with_zeros(profiles(giants)), "mean")
  # Too few values to say what they look like.
  expect_equal(family_with_zeros(profiles(stats::rlnorm(50, 3, 2.5))), "mean")
})

test_that("the error about many zeros carries the family to use", {
  withr::local_seed(2)
  data <- data.frame(
    g = rep(c("a", "b"), each = 1000),
    y = stats::rbinom(2000, 1, 0.1) * stats::rlnorm(2000, 3, 0.5)
  )
  problem <- tryCatch(
    best_fit(data, y, g, reference = "a", seed = 1),
    best2_error_point_mass = identity
  )
  expect_equal(problem$family, "mean")
  expect_match(conditionMessage(problem), "family = \"mean\"", fixed = TRUE)
})

test_that("a value that repeats pulls the center by about its share", {
  # The reason of defaults$large_mass_share, on the most likely center of the t
  # model for the quantiles of three shapes with a mass at zero.
  center <- function(x, w) {
    loss <- function(p) {
      nu <- exp(p[3]) + 1
      -sum(w * (stats::dt((x - p[1]) / exp(p[2]), nu, log = TRUE) - p[2]))
    }
    starts <- list(c(0, 0, log(10)), c(sum(w * x), 0, log(10)))
    fits <- lapply(starts, stats::optim, loss,
      control = list(maxit = 5000, reltol = 1e-12)
    )
    losses <- vapply(fits, `[[`, 0, "value")
    fits[[which.min(losses)]]$par[1]
  }
  q <- stats::ppoints(1000)
  shapes <- list(
    stats::qnorm(q, 3), stats::qlnorm(q, 1, 0.6), stats::qgamma(q, 2)
  )
  share <- defaults$large_mass_share
  moved <- vapply(shapes, function(x) {
    own <- center(x, rep(1 / 1000, 1000))
    with_mass <- center(c(0, x), c(share, rep((1 - share) / 1000, 1000)))
    1 - with_mass / own
  }, numeric(1))
  expect_equal(moved, rep(share, 3), tolerance = 0.12)
})

test_that("inputs are checked before any work", {
  lazy <- structure(list(), class = c("tbl_lazy", "list"))
  expect_error(best_fit(lazy, y, g), class = "best2_error_lazy_table")
  d <- data.frame(y = stats::rnorm(10), g = c("a", "b"), z = 1, ok = TRUE)
  expect_error(
    best_fit(d, c(y, z), g, reference = "a"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_metric(d, ok), class = "best2_error_outcome_type")
  gap <- d
  gap$g[1] <- NA
  expect_error(
    best_fit(gap, y, g, reference = "a"),
    class = "best2_error_missing_values"
  )
  expect_error(
    best_fit(d, y, g, reference = "a", covariates = y),
    class = "best2_error_covariate"
  )
  far <- d
  far$z[1] <- Inf
  expect_error(
    best_fit(far, y, g, reference = "a", covariates = z),
    class = "best2_error_covariate"
  )
})

test_that("named shares are matched to the arms", {
  skip_on_cran()
  quick <- best_sampler(chains = 1, iter = 400, warmup = 200)
  fit <- suppressMessages(suppressWarnings(
    best_fit(smart_drug, iq, group,
      allocation = c(drug = 0.5, placebo = 0.5), seed = 1, sampler = quick
    )
  ))
  expect_equal(unname(fit$allocation), c(0.5, 0.5))
})

test_that("a point mass gets advice for its kind of outcome", {
  rating <- list(n_distinct = 4, sorted = c(1, 2, 3, 4), top_value = 3)
  expect_match(point_mass_hint(rating, 3), "best_ratings", all = FALSE)
  zeros <- list(n_distinct = 50, sorted = c(0, 0.5, 3), top_value = 0)
  expect_match(
    point_mass_hint(zeros, 0, family = "hurdle"),
    "hurdle",
    all = FALSE
  )
})

test_that("empty data and collinear covariates are refused", {
  expect_error(
    best_fit(smart_drug[0, ], iq, group),
    class = "best2_error_too_few_rows"
  )
  d <- data.frame(
    g = rep(c("a", "b"), each = 20), y = stats::rnorm(40),
    x = stats::rnorm(40)
  )
  d$x2 <- 2 * d$x + 1
  expect_error(
    best_fit(d, y, g, reference = "a", covariates = c(x, x2)),
    "x2",
    class = "best2_error_covariate"
  )
})

test_that("the cap of the ESS is not a warning of best2", {
  out <- quiet_capped_ess({
    warning("The ESS has been capped to avoid unstable estimates.")
    1
  })
  expect_equal(out, 1)
  expect_warning(quiet_capped_ess(warning("other")), "other")
})
