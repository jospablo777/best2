test_that("every class raised in R/ is registered", {
  # Source files are only available when testing from the source tree.
  r_dir <- test_path("..", "..", "R")
  skip_if_not(dir.exists(r_dir))
  code <- unlist(lapply(list.files(r_dir, full.names = TRUE), readLines))
  used <- unique(unlist(regmatches(
    code,
    gregexpr("class = \"best2_(error|warning|message)_[a-z_]+\"", code)
  )))
  used <- sub("class = \"(.*)\"", "\\1", used)
  expect_setequal(setdiff(used, names(condition_classes)), character())
})

test_that("each condition carries its specific and broad class", {
  cnd <- rlang::catch_cnd(
    best2_abort("Problem.", class = "best2_error_rope_shape")
  )
  expect_s3_class(cnd, "best2_error_rope_shape")
  expect_s3_class(cnd, "best2_error_input")
  expect_error(condition_class("best2_error_unknown"))
})

test_that("messages can be silenced, warnings cannot", {
  withr::local_options(best2.quiet = TRUE)
  expect_silent(best2_inform("Hidden.", class = "best2_message_time"))
  expect_warning(
    best2_warn("Shown.", class = "best2_warning_ordinal"),
    class = "best2_warning_data"
  )
})
