test_that("chains in one process and one by one give the same draws", {
  data <- data.frame(g = rep(c("a", "b"), each = 10), y = c(1:10, 3:12) / 3)
  prepared <- suppressMessages(prepare_data(
    data, "y", "g", "a", character(), "error", NULL, 500
  ))
  stan_data <- as_stan_data(prepared, best_priors(), FALSE)
  chain <- list(
    model = "student", data = stan_data, iter = 400, warmup = 200, seed = 1,
    adapt_delta = 0.8, pars = "mu_raw", include = FALSE,
    init = rep(list(create_inits(stan_data)), 3)
  )
  together <- one_chain(chain, 1:3)
  apart <- rstan::sflist2stanfit(lapply(1:3, function(k) one_chain(chain, k)))
  expect_identical(as.array(apart), as.array(together))
})

test_that("background sessions give the results in order and stay alive", {
  skip_on_cran()
  skip_if_not_installed("pkgload")
  seen <- numeric()
  out <- run_in_sessions(
    as.list(1:5), function(i) if (i == 4) NULL else i^2, 2,
    function(done, out) seen <<- c(seen, done)
  )
  expect_equal(out, list(1, 4, 9, NULL, 25))
  expect_equal(max(seen), 5)
  first <- vapply(workers$sessions, function(s) s$get_pid(), numeric(1))
  again <- run_in_sessions(
    as.list(1:2), function(i) Sys.getpid(), 2, function(done, out) NULL
  )
  expect_setequal(unlist(again), first)
  close_sessions()
  expect_length(workers$sessions, 0)
})

test_that("an error in a background session reaches the user", {
  skip_on_cran()
  withr::defer(close_sessions())
  fail <- function(i) best2_abort("No good.", class = "best2_error_bad_fit")
  expect_error(
    run_in_sessions(list(1, 2), fail, 2, function(done, out) NULL),
    class = "best2_error_bad_fit"
  )
})

test_that("a session with nothing to say prints nothing", {
  skip_on_cran()
  withr::defer(close_sessions())
  # Positron showed the loading warnings of every worker in the console.
  output <- capture.output(
    run_in_sessions(list(1, 2), function(i) {
      warning("package 'rstan' was built under R version 9.9.9")
      message("hello")
      print(i)
    }, 2, function(done, out) NULL),
    type = "message"
  )
  expect_length(output, 0)
})

test_that("the report of a chain gives its step and its stage", {
  report <- withr::local_tempfile(lines = c(
    "Chain 2: Iteration:    1 / 2000 [  0%]  (Warmup)",
    "Chain 2: Iteration: 1200 / 2000 [ 60%]  (Sampling)"
  ))
  expect_equal(chain_step(report), 1200)
  expect_equal(chain_step("nowhere"), 0)
  sampler <- list(iter = 2000, warmup = 1000)
  expect_equal(chain_stage(c(0, 0), sampler), "starting")
  expect_equal(chain_stage(c(50, 0), sampler), "warming up")
  expect_equal(chain_stage(c(1200, 900), sampler), "warming up, 1 of 2 ready")
  expect_equal(chain_stage(c(1200, 2000), sampler), "sampling, 1 of 2 done")
  expect_equal(chain_stage(c(2000, 2000), sampler), "reading the draws")
})

test_that("the time left waits for a tenth of the work", {
  expect_equal(progress_time(3, 0.02), " | 3s")
  expect_equal(progress_time(30, 0.25), " | 30s, 1m 30s left")
})

test_that("a fit keeps the versions that computed it", {
  skip_on_cran()
  fit <- local_example_fit()
  expect_true(all(c(
    "best2", "rstan", "stan", "r", "stanheaders", "rstan_built_under_r",
    "platform"
  ) %in% names(fit$version)))
  expect_match(fit_versions()$rstan_built_under_r, "^[0-9.]+$")
})

test_that("a copy of the process does not start more work", {
  withr::local_envvar(BEST2_WORKER = "true")
  expect_equal(available_cores(), 1)
  expect_false(shows_progress())
})

test_that("a fit with divergences is sampled again with shorter steps", {
  skip_on_cran()
  # An acceptance target this low makes long steps that diverge.
  withr::local_seed(1)
  data <- data.frame(g = rep(c("a", "b"), each = 4), y = stats::rcauchy(8))
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", seed = 1,
    sampler = best_sampler(adapt_delta = 0.05)
  )))
  expect_equal(fit$diagnostics$adapt_delta, 0.99)
})
