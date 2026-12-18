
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
