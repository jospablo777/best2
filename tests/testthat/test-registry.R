registry_fit <- function(mean, sd = 0.1) {
  seed <- round(1000 * mean) + 7
  draws <- withr::with_seed(seed, stats::rnorm(4000, mean, sd))
  fit <- new_test_fit(difference = draws, n_draws = 4000, rope = c(-0.1, 0.1))
  fit$srm_p <- 0.4
  fit$priors <- best_priors("classic")
  fit
}

test_that("tests are appended and read back with filters", {
  path <- withr::local_tempfile(fileext = ".csv")
  best_registry_add(path, registry_fit(0.2), "a", "revenue", program = "web")
  best_registry_add(path, registry_fit(-0.1), "b", "revenue", program = "app")
  best_registry_add(path, registry_fit(0.05), "c", "clicks")
  all <- best_registry_read(path)
  expect_equal(nrow(all), 3)
  expect_equal(all$experiment, c("a", "b", "c"))
  expect_equal(all$estimate, c(0.2, -0.1, 0.05), tolerance = 0.02)
  expect_equal(all$std_error, rep(0.1, 3), tolerance = 0.05)
  expect_equal(nrow(best_registry_read(path, metric = "revenue")), 2)
  expect_equal(best_registry_read(path, program = "app")$experiment, "b")
})

test_that("the registry stores the decision and feeds shrinkage", {
  path <- withr::local_tempfile(fileext = ".csv")
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  for (i in 1:8) {
    fit <- registry_fit(0.05 * i)
    fit$names$outcome <- paste0("y", i)
    best_registry_add(path, fit, paste("test", i), "revenue",
      decision = best_decide(fit)
    )
  }
  past <- best_registry_read(path)
  expect_true(all(past$decision %in% c("better", "equivalent", "undecided")))
  shrunk <- best_shrink(past, estimate, std_error,
    effects = "nonparametric"
  )
  expect_s3_class(shrunk, "best2_shrink")
})

test_that("the registry divides out an informative prior", {
  fit <- registry_fit(0.3, 0.05)
  fit$priors <- best_priors(effect = prior_normal(0, 0.1))
  fit$scaling <- list(center = 0, scale = 1)
  path <- withr::local_tempfile(fileext = ".csv")
  row <- best_registry_add(path, fit, "pulled", "revenue")
  # Posterior N(0.3, 0.05^2) under prior N(0, 0.1^2): precisions 400 - 100
  # give a likelihood N(0.4, 1/300).
  expect_equal(row$estimate, 0.4, tolerance = 0.02)
  expect_equal(row$std_error, sqrt(1 / 300), tolerance = 0.02)
})

test_that("the registry checks its arguments", {
  fit <- registry_fit(0.1)
  expect_error(best_registry_add(1, fit, "a", "m"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_registry_add(tempfile(), fit, "", "m"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_registry_read(tempfile()),
    class = "best2_error_bad_argument"
  )
})

test_that("the registry stores the quality score", {
  path <- withr::local_tempfile(fileext = ".csv")
  plan <- suppressMessages(best_plan(y, g,
    reference = "a", rope = 0.1, n = 50, sd = 1
  ))
  quality <- best_quality(plan)
  best_registry_add(path, registry_fit(0.2), "a", "revenue",
    quality = quality
  )
  best_registry_add(path, registry_fit(0.1), "b", "revenue")
  past <- best_registry_read(path)
  expect_equal(past$quality, c(attr(quality, "score"), NA))
  expect_error(
    best_registry_add(path, registry_fit(0.1), "c", "revenue", quality = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("the default priors of the other families stay in the estimate", {
  path <- withr::local_tempfile(fileext = ".csv")
  fit <- registry_fit(0.2)
  fit$priors <- best_priors()
  fit$family <- "lognormal"
  fit$scaling <- list(center = 0, scale = 0.01)
  best_registry_add(path, fit, "a", "spend")
  # A Normal(0, 0.01) prior divided out would move the estimate far away.
  expect_equal(best_registry_read(path)$estimate, 0.2, tolerance = 0.02)
})

test_that("a registry from an older version keeps its columns in place", {
  path <- withr::local_tempfile(fileext = ".csv")
  fit <- local_example_fit()
  best_registry_add(path, fit, experiment = "007", metric = "iq")
  # The same file as a version without two of the columns wrote it.
  old <- utils::read.csv(path, colClasses = "character")
  old <- old[setdiff(names(old), c("quality", "srm_p"))]
  utils::write.csv(old, path, row.names = FALSE)
  best_registry_add(path, fit, experiment = "second", metric = "iq")
  out <- best_registry_read(path)
  expect_equal(out$experiment, c("007", "second"))
  expect_equal(out$estimate[1], out$estimate[2])
  expect_true(all(c("quality", "srm_p") %in% names(out)))
  expect_equal(out$version[1], out$version[2])
  best_registry_add(path, fit, experiment = "third", metric = "iq")
  expect_equal(best_registry_read(path)$n_reference, rep(42L, 3))
  expect_length(list.files(dirname(path), "^registry"), 0)
})

test_that("a decimal comma leaves the numbers of a registry readable", {
  withr::local_options(OutDec = ",")
  path <- withr::local_tempfile(fileext = ".csv")
  fit <- local_example_fit()
  best_registry_add(path, fit, experiment = "first", metric = "iq")
  # The same file as a version without one of the columns wrote it.
  old <- utils::read.csv(path, colClasses = "character")
  old$quality <- NULL
  utils::write.csv(old, path, row.names = FALSE)
  best_registry_add(path, fit, experiment = "second", metric = "iq")
  best_registry_add(path, fit, experiment = "third", metric = "iq")
  out <- best_registry_read(path)
  expect_type(out$estimate, "double")
  expect_equal(out$estimate, rep(out$estimate[1], 3))
  expect_equal(out$std_error, rep(out$std_error[1], 3))
  expect_equal(getOption("OutDec"), ",")
})

test_that("a file that is not a registry is left alone", {
  path <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("a,b", "1,2"), path)
  bad <- "best2_error_bad_argument"
  expect_error(
    best_registry_add(path, local_example_fit(), "a", "b"),
    "not a registry",
    class = bad
  )
  expect_equal(readLines(path), c("a,b", "1,2"))
  expect_error(
    best_registry_add("/no/such/dir/x.csv", local_example_fit(), "a", "b"),
    "doesn't exist",
    class = bad
  )
})

test_that("a prior chosen for a fit doesn't reach the registry", {
  skip_on_cran()
  data <- withr::with_seed(6, {
    n <- 400
    g <- rep(c("a", "b"), each = n)
    spend <- stats::rlnorm(2 * n, ifelse(g == "b", 3.2, 3), 0.8)
    past <- stats::rnorm(2 * n)
    data.frame(
      g, spend, past,
      bought = stats::rbinom(2 * n, 1, ifelse(g == "b", 0.36, 0.3)),
      orders = stats::rnbinom(2 * n, mu = ifelse(g == "b", 2.4, 2), size = 1),
      revenue = spend * stats::rbinom(2 * n, 1, 0.5),
      time = past + stats::rnorm(2 * n, ifelse(g == "b", 0.2, 0))
    )
  })
  quick <- best_sampler(chains = 2, iter = 2000, warmup = 500)
  stored <- function(effect, ...) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, ...,
      group = g, reference = "a", seed = 1, sampler = quick,
      priors = best_priors(effect = effect)
    )))
    path <- withr::local_tempfile(fileext = ".csv")
    best_registry_add(path, fit, "one", "metric")
    best_registry_read(path)
  }
  # Priors that say 4 to 20 times as much as the data.
  compare <- function(sd, ...) {
    alone <- stored(NULL, ...)
    pulled <- stored(prior_normal(0, sd), ...)
    gap <- (pulled$estimate - alone$estimate) / alone$std_error
    expect_lt(abs(gap), 0.5)
    expect_equal(pulled$std_error, alone$std_error, tolerance = 0.2)
  }
  compare(0.05, outcome = bought, family = "binomial")
  compare(0.03, outcome = orders, family = "count")
  compare(0.02, outcome = spend, family = "lognormal")
  compare(0.02, outcome = revenue, family = "hurdle")
  compare(0.02, outcome = time)
  compare(0.02, outcome = time, covariates = past)
})
