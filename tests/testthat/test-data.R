test_that("the penguins come in nests of two", {
  expect_equal(nrow(palmer_penguins), 344)
  expect_true(all(table(palmer_penguins$nest) == 2))
  expect_equal(sum(is.na(palmer_penguins$sex)), 11)
  expect_equal(sum(is.na(palmer_penguins$body_mass)), 2)
  # Every nest with both birds sexed holds a female and a male.
  sexed <- palmer_penguins[!is.na(palmer_penguins$sex), ]
  pairs <- tapply(as.character(sexed$sex), sexed$nest, function(x) {
    paste(sort(x), collapse = " ")
  })
  expect_setequal(pairs[lengths(strsplit(pairs, " ")) == 2], "female male")
})

test_that("the penguins match those of base R", {
  skip_if(getRversion() < "4.5.0")
  base <- get("penguins", envir = asNamespace("datasets"))
  expect_equal(
    as.data.frame(palmer_penguins[names(base)]),
    base,
    ignore_attr = TRUE
  )
})
