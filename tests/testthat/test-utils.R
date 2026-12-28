# Until 0.3.2, choosing columns of a result table ended in an error in 95 of 403
# prints (issue 34).

# Every call of the package's functions that `is_wanted()` accepts.
calls_of_package <- function(is_wanted) {
  found <- list()
  walk <- function(e) {
    if (is.call(e) && is_wanted(e)) {
      found[[length(found) + 1]] <<- e
    }
    if (is.call(e) || is.pairlist(e) || is.expression(e)) {
      for (i in seq_along(e)) {
        if (!identical(e[[i]], quote(expr = ))) walk(e[[i]])
      }
    }
  }
  package <- asNamespace("best2")
  for (name in ls(package, all.names = TRUE)) {
    value <- get(name, package)
    if (is.function(value)) walk(body(value))
  }
  found
}

test_that("every table of results can print without some of its columns", {
  tables <- calls_of_package(\(e) identical(e[[1]], quote(result_table)))
  classes <- unique(vapply(tables, \(e) e[[3]], character(1)))
  expect_gt(length(classes), 30)
  for (class in classes) {
    method <- utils::getS3method("print", class)
    expect_true("is_whole" %in% all.names(body(method)), label = class)
  }
  # No table gets its class in another way.
  by_hand <- calls_of_package(\(e) {
    identical(e[[1]], quote(c)) && length(e) == 3 && is.character(e[[2]]) &&
      startsWith(e[[2]], "best2_") && is.call(e[[3]]) &&
      identical(e[[3]][[1]], quote(class))
  })
  expect_length(by_hand, 0)
})

test_that("a table prints its text only while the text describes it", {
  first_line <- function(x) utils::capture.output(print(x))[1]
  looks <- best_looks(5)
  text <- "5 looks, O'Brien-Fleming spending"
  expect_match(first_line(looks), text)
  expect_match(first_line(looks[5:1, ]), text)
  # Another number of looks is another plan.
  for (changed in list(
    looks[, 1:2], looks[, 1], looks[1:2, ], looks[0, ],
    dplyr::select(looks, z), dplyr::rename(looks, level = threshold),
    dplyr::mutate(looks, extra = 1), dplyr::count(looks, look),
    dplyr::bind_rows(looks, looks)
  )) {
    expect_no_warning(line <- first_line(changed))
    expect_match(line, "A tibble: ")
  }
})

test_that("a table of rows that stand alone keeps its text when filtered", {
  fit <- new_test_fit(rope = 1)
  data <- data.frame(g = rep(c("a", "b"), each = 50), y = 1:100)
  classical <- best_frequentist(fit, data)
  expect_output(print(classical[1, ]), "Welch t")
  expect_output(print(classical[0, ]), "A tibble: 0 x")
  chosen <- classical[, c("method", "estimate")]
  expect_output(print(chosen), "A tibble: 2 x 2.*Yuen trimmed")
  expect_no_warning(utils::capture.output(print(chosen)))
})

test_that("a table saved by an older version prints its text", {
  looks <- best_looks(3)
  attr(looks, "shape") <- NULL
  expect_output(print(looks), "3 looks")
})

test_that("large numbers are written whole", {
  expect_equal(format_limit(1e5), "100,000")
  expect_equal(format_limit(c(-1e5, 2500)), c("-100,000", "2,500"))
  expect_equal(format_limit(0.05), "0.05")
  withr::local_options(OutDec = ",")
  expect_no_match(format_limit(1e5), "e+", fixed = TRUE)
})

test_that("the axes write numbers as the titles do", {
  expect_equal(axis_number(c(0, 1e5, 2e5)), c("0", "100,000", "200,000"))
  expect_equal(axis_number(c(-1, 0, 1)), c("-1", "0", "1"))
  expect_equal(axis_number(c(0, NA, 0.5)), c("0.0", NA, "0.5"))
  expect_equal(axis_number(numeric()), character())
})

test_that("rstan is called by name, so the package loads without it", {
  # webR has no rstan: an import would stop library(best2) there.
  imports <- getNamespaceImports("best2")
  expect_false("rstan" %in% names(imports))
  expect_error(check_rstan(FALSE), class = "best2_error_unsupported")
  expect_no_error(check_rstan(TRUE))
})
