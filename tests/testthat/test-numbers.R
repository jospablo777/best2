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
  expect_equal(format_number(1234.5, 1), "1 234,5")
})

test_that("a decimal comma leaves no warning and no interval with two readings", {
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
