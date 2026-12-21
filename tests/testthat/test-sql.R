test_that("the query counts values per arm", {
  sql <- best_sql("events", "minutes", "arm", digits = 1)
  expect_match(sql, 'ROUND\\("minutes", 1\\) AS "minutes"')
  expect_match(sql, "COUNT\\(\\*\\) AS n")
  expect_match(sql, 'GROUP BY "arm", ROUND\\("minutes", 1\\)')
  raw <- best_sql("events", "minutes", "arm")
  expect_match(raw, 'GROUP BY "arm", "minutes"')
  filtered <- best_sql("events", "minutes", "arm", where = "day > 3")
  expect_match(filtered, "WHERE day > 3")
})

test_that("the conversion query sums successes and trials", {
  sql <- best_sql("events", "converted", "arm", family = "binomial")
  expect_match(sql, 'SUM\\("converted"\\) AS successes')
  expect_match(sql, "COUNT\\(\\*\\) AS trials")
})

test_that("names are quoted and checked", {
  expect_match(best_sql('my "t"', "y", "g"), '"my ""t"""')
  expect_error(best_sql("", "y", "g"), class = "best2_error_bad_argument")
  expect_error(best_sql("t", "y", "g", digits = -1),
    class = "best2_error_bad_argument"
  )
})

test_that("tables can live in a schema", {
  expect_match(
    best_sql(c("sales", "orders"), "y", "arm"), 'FROM "sales"."orders"',
    fixed = TRUE
  )
  expect_match(best_sql("a.b", "y", "arm"), 'FROM "a.b"', fixed = TRUE)
  expect_error(best_sql(letters[1:4], "y", "arm"),
    class = "best2_error_bad_argument"
  )
})

test_that("outcome and group are one name each", {
  expect_error(
    best_sql("t", c("a", "b"), "g"),
    class = "best2_error_bad_argument"
  )
})
