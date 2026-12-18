test_that("status marks carry a word as well as a colour", {
  withr::local_options(cli.num_colors = 1)
  marks <- ui_status(c("ok", "warning", "confirm", "skipped"))
  expect_match(marks[1], "ok")
  expect_match(marks[2], "warn")
  expect_match(marks[3], "confirm")
  expect_match(marks[4], "skipped")
  expect_equal(length(unique(nchar(marks))), 1)
})

test_that("actions are labelled", {
  withr::local_options(cli.num_colors = 1)
  expect_match(ui_action("ship"), "ship")
  expect_match(ui_action("stop_harm"), "harm")
})
