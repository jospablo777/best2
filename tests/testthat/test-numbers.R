test_that("numbers in text follow the decimal mark of the session", {
  expect_equal(brackets("-0.4", "3.4"), "[-0.4, 3.4]")
  expect_equal(commas(c(5, 12345)), c("5", "12,345"))
  expect_equal(number_text(1234.5678), "1230")
  expect_equal(number_text(0.012345, 2), "0.012")
  withr::local_options(OutDec = ",")
  expect_equal(brackets("-0,4", "3,4"), "[-0,4; 3,4]")
  expect_no_warning(sizes <- commas(c(5, 12345)))
  expect_equal(sizes, c("5", "12 345"))
  expect_equal(number_text(0.012345, 2), "0,012")
  # Four digits stay together (BIPM, 2019, sec. 5.4.4).
  expect_equal(format_number(1234.5, 1), "1234,5")
  expect_equal(format_number(12345.6, 1), "12 345,6")
  expect_equal(format_limit(1500), "1500")
})

test_that("a decimal comma leaves no warning and one reading", {
  skip_on_cran()
  withr::local_options(OutDec = ",")
  fit <- local_example_fit()
  text <- expect_no_warning(c(
    utils::capture.output(print(fit)),
    utils::capture.output(print(suppressMessages(best_decide(fit)))),
    utils::capture.output(print(best_effects(fit))),
    utils::capture.output(print(best_looks(4))),
    suppressMessages(best_report(fit)),
    autoplot(fit)$labels$title
  ))
  text <- paste(text, collapse = "\n")
  # "[-0,4, 3,4]": a comma after a number, inside brackets.
  expect_no_match(text, "\\[-?[0-9]+(,[0-9]+)?, ")
  expect_match(text, "\\[-?[0-9]+(,[0-9]+)?; ")
  # "1,000 draws".
  expect_no_match(text, "[0-9],[0-9]{3} draws")
})

# Levels, probabilities next to their limits and counted shares. Until 0.3.2
# all of them went to whole percents (issue 25).

test_that("a level is written as it was given", {
  expect_equal(
    format_level(c(0.95, 0.975, 0.995, 0.999, 0.9999, 0.05, 0.001)),
    c("95%", "97.5%", "99.5%", "99.9%", "99.99%", "5%", "0.1%")
  )
  expect_equal(format_level(c(1 / 3, 2 / 3, 10 / 11)), c(
    "33.3%", "66.7%", "90.91%"
  ))
  expect_equal(interval_label(0.975, "hdi"), "97.5% HDI")
  expect_equal(interval_label(0.995, "eti"), "99.5% ETI")
  withr::local_options(OutDec = ",")
  expect_equal(format_level(0.975), "97,5%")
})

test_that("a probability falls on its side of the limit next to it", {
  expect_equal(format_beside(0.946, 0.95), "94.6%")
  expect_equal(format_beside(0.94996, 0.95), "94.996%")
  expect_equal(format_beside(c(0.95, 0.017, 0.93), 0.95), c("95%", "2%", "93%"))
  expect_equal(format_beside(0.796, 0.8), "79.6%")
  # Beyond 1% and 99%, "<1%" is of no use when the limit is there too.
  expect_equal(format_beside(c(0.9967, 0.004), 0.995), c("99.7%", "<1%"))
  expect_equal(format_beside(c(0.0004, 0.0009), 0.001), c("<0.1%", "0.09%"))
  # On a grid, the text never contradicts the comparison.
  p <- seq(0.001, 0.999, by = 0.0007)
  for (limit in c(0.05, 0.8, 0.9, 0.95, 0.975, 10 / 11)) {
    text <- format_beside(p, limit)
    exact <- !grepl("[<>]", text)
    shown <- as.numeric(sub("%", "", text[exact], fixed = TRUE)) / 100
    expect_equal(sign(round(shown - limit, 9)), sign(p[exact] - limit))
  }
})

test_that("shares that were counted can be 0% and 100%", {
  expect_equal(
    format_share(c(0, 0.004, 0.5, 0.998, 1)),
    c("0%", "<1%", "50%", ">99%", "100%")
  )
  expect_equal(format_share(c(0, 0.046, 1), 0.05), c("0%", "4.6%", "100%"))
})

test_that("a probability on the scale from 0 to 1 never reaches the ends", {
  expect_equal(
    format_unit(c(9.3e-40, 0.0893, 0.5, 0.99996, 1)),
    c("<0.001", "0.0893", "0.5", ">0.999", ">0.999")
  )
})
