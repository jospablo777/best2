test_that("the bar fills from empty to full and keeps its width", {
  withr::local_options(cli.unicode = TRUE, cli.num_colors = 1L)
  expect_equal(nchar(progress_bar(0, 10)), 10)
  expect_equal(progress_bar(1, 10), strrep("\u2588", 10))
  for (share in c(0.013, 0.2, 0.555, 0.999)) {
    expect_equal(nchar(progress_bar(share, 10)), 10)
  }
  # 55 eighths of 80: six full cells and seven eighths of the next one.
  expect_equal(substr(progress_bar(55 / 80, 10), 7, 7), "\u2589")
  withr::local_options(cli.unicode = FALSE)
  expect_equal(progress_bar(0.5, 10), "[=====     ]")
  expect_equal(progress_bar(7, 4), "[====]")
})

test_that("progress never changes a result and can be turned off", {
  f <- function(i, sampler) i^2
  expected <- as.list((1:30)^2)
  seen <- new.env()
  note <- function(done) {
    seen$done <- c(seen$done, length(done))
    "x"
  }
  expect_equal(map_fits(1:30, f, best_sampler()), expected)
  # The note is computed only when there is a console to show it.
  expect_equal(
    map_fits(1:30, f, best_sampler(), label = "a {b}", so_far = note), expected
  )
  expect_null(seen$done)
  withr::with_options(list(cli.dynamic = TRUE), {
    expect_equal(
      map_fits(1:30, f, best_sampler(), label = "a {b}", so_far = note),
      expected
    )
  })
  expect_equal(seen$done, 1:30)
  withr::local_options(best2.progress = FALSE)
  expect_equal(map_fits(1:30, f, best_sampler(), label = "a"), expected)
  # A function may return NULL for an element.
  expect_equal(
    map_fits(1:3, function(i, s) if (i != 2) i, best_sampler()),
    list(1L, NULL, 3L)
  )
})

test_that("in parallel the runs come back in order", {
  skip_on_cran()
  skip_if_not_installed("future.apply")
  old <- future::plan(future::multisession, workers = 2)
  withr::defer(future::plan(old))
  f <- function(i, sampler) c(i, sampler$cores)
  out <- map_fits(1:60, f, best_sampler(), label = "runs")
  expect_equal(vapply(out, `[`, numeric(1), 1), 1:60)
  expect_true(all(vapply(out, `[`, numeric(1), 2) == 1))
})

test_that("nothing is drawn outside a live console", {
  withr::local_options(cli.progress_show_after = 0, cli.dynamic = FALSE)
  f <- function(i, sampler) i
  expect_silent(map_fits(1:5, f, best_sampler(), label = "a"))
  withr::local_options(cli.dynamic = TRUE)
  expect_true(shows_progress())
  shown <- cli::cli_fmt(map_fits(1:5, f, best_sampler(), label = "a"))
  withr::local_options(knitr.in.progress = TRUE)
  expect_false(shows_progress())
})
