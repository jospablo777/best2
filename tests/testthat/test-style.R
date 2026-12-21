test_that("a transparent style leaves the chart background empty", {
  style <- best_style(mode = "dark", background = "transparent")
  expect_equal(style$background, "transparent")
  theme <- theme_best(style)
  expect_equal(theme$plot.background$fill, "transparent")
  expect_equal(theme$panel.background$fill, "transparent")
  expect_equal(best_style()$background, best_style()$paper)
  expect_error(best_style(background = "glass"))
})

test_that("the arms keep their colours in light and dark mode", {
  light <- best_style(mode = "light")
  dark <- best_style(mode = "dark")
  expect_equal(light$reference, dark$reference)
  expect_equal(light$treatment, dark$treatment)
  expect_false(identical(light$ink, dark$ink))
})

test_that("the overview keeps a transparent background", {
  fit <- local_example_fit()
  plot <- autoplot(
    fit,
    type = "overview",
    style = best_style(background = "transparent")
  )
  expect_equal(
    plot$patches$annotation$theme$plot.background$fill,
    "transparent"
  )
})

test_that("text wraps to the width measured in the font", {
  text <- "The difference in minutes is too small to matter for this page"
  wrapped <- wrap_to_width(text,
    points = 120, size = 12, family = "", weight = "normal"
  )
  lines <- strsplit(wrapped, "\n", fixed = TRUE)[[1]]
  expect_gt(length(lines), 1)
  expect_equal(paste(lines, collapse = " "), text)
  widths <- systemfonts::string_width(lines, family = "", size = 12, res = 72)
  expect_lte(max(widths), 122)
  # A word longer than the line stays whole.
  expect_equal(
    wrap_to_width("incomprehensibilities", 20, 12, "", "normal"),
    "incomprehensibilities"
  )
})

test_that("a narrow style wraps and shrinks the text of a chart", {
  fit <- new_test_fit(
    difference = withr::with_seed(1, rnorm(400, 1, 0.5)),
    n_draws = 400, rope = c(-0.5, 0.5)
  )
  default <- autoplot(fit)
  narrow <- autoplot(fit, style = best_style(width = 3.5))
  count_lines <- function(x) lengths(strsplit(x, "\n", fixed = TRUE))
  expect_gt(
    count_lines(narrow$labels$subtitle), count_lines(default$labels$subtitle)
  )
  words <- function(x) gsub("\\s+", " ", x)
  expect_equal(words(narrow$labels$title), words(default$labels$title))
  expect_equal(best_style(width = 3.5)$base_size, 12 * sqrt(0.5))
  expect_equal(best_style(width = 3.5, base_size = 10)$base_size, 10)
  expect_equal(best_style(width = 10)$base_size, best_style()$base_size)
  expect_error(best_style(width = 0.5), class = "best2_error_bad_argument")
})

test_that("colours must be colours", {
  expect_error(
    best_style(color_reference = "not a colour"),
    class = "best2_error_bad_argument"
  )
})

test_that("a style prints, and a width wraps the labels", {
  expect_output(print(best_style()), "base size")
  expect_output(print(best_style("kruschke")), "kruschke")
  narrow <- autoplot(local_snapshot_fit(), style = best_style(width = 3))
  expect_no_error(ggplot2::ggplot_build(narrow))
})
