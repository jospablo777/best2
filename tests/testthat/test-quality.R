quality_plan <- function(n = 40, sd = 20, rope = 2, ...) {
  suppressMessages(best_plan(iq, group,
    reference = "placebo", rope = rope, n = n, sd = sd, ...
  ))
}

test_that("a plan alone scores the design", {
  plan <- quality_plan()
  quality <- best_quality(plan)
  expect_s3_class(quality, "best2_quality")
  expect_equal(unique(quality$stage), "design")
  expect_equal(
    quality$status[quality$check == "A plan was fixed before the data"],
    "ok"
  )
  # sd 20 against a ROPE of 2 with 40 rows: far too little power.
  expect_equal(
    quality$status[quality$check == "Power for effects that matter"],
    "warning"
  )
  expect_equal(
    quality$status[quality$check == "Guardrail metrics named"],
    "confirm"
  )
  expect_lt(attr(quality, "score"), 1)
  printed <- cli::ansi_strip(utils::capture.output(print(quality)))
  expect_match(printed[1], "Quality score", fixed = TRUE)
  expect_true(any(grepl("Design", printed, fixed = TRUE)))
})

test_that("a well-powered plan passes the power check", {
  plan <- quality_plan(n = 2000, sd = 1, rope = 0.2)
  quality <- best_quality(plan)
  expect_equal(
    quality$status[quality$check == "Power for effects that matter"],
    "ok"
  )
  expect_equal(
    quality$status[quality$check == "False ships with no effect"],
    "ok"
  )
})

test_that("plan, fit and decision are scored together", {
  skip_on_cran()
  fit <- local_example_fit()
  plan <- quality_plan(n = 40)
  decision <- suppressWarnings(best_decide(fit))
  quality <- best_quality(plan, fit, decision)
  expect_setequal(unique(quality$stage), c("design", "execution", "decision"))
  expect_equal(
    quality$status[quality$check == "The fit follows the plan"],
    "ok"
  )
  expect_equal(
    quality$status[quality$check == "Planned size reached"],
    "ok"
  )
  expect_equal(
    quality$status[quality$check == "The decision used the planned rule"],
    "ok"
  )
  # A ROPE changed after the plan is flagged.
  other <- quality_plan(n = 40, rope = 3)
  changed <- best_quality(other, fit, decision)
  expect_equal(
    changed$status[changed$check == "The fit follows the plan"],
    "warning"
  )
  expect_equal(
    changed$status[changed$check == "The decision used the planned rule"],
    "warning"
  )
})

test_that("repeated decisions without planned looks are flagged", {
  fit <- new_test_fit(rope = c(-1, 1))
  decision <- suppressWarnings(best_decide(fit))
  attr(decision, "looks") <- 2L
  quality <- best_quality(decision = decision)
  expect_equal(
    quality$status[quality$check == "Decided once, or at planned looks"],
    "warning"
  )
  expect_equal(
    quality$status[quality$check == "A plan was fixed before the data"],
    "warning"
  )
})

test_that("best_quality() checks its inputs", {
  expect_error(best_quality(), class = "best2_error_bad_argument")
  expect_error(best_quality(plan = 1), class = "best2_error_bad_argument")
  expect_error(best_quality(quality_plan(), power = 2),
    class = "best2_error_bad_argument"
  )
})

status_of_check <- function(quality, check) {
  quality$status[quality$check == check]
}

test_that("quality scores plans with looks, guardrails and no sd", {
  no_sd <- suppressMessages(best_plan(iq, group,
    reference = "placebo", rope = 2, n = 40
  ))
  expect_s3_class(best_quality(no_sd), "best2_quality")
  guarded <- quality_plan(
    n = 400, sd = 2, looks = best_looks(3),
    guardrails = list(best_guardrail("errors", harm = 0.1))
  )
  quality <- best_quality(guarded)
  expect_equal(status_of_check(quality, "Guardrail metrics named"), "ok")
})

test_that("quality judges the execution of a fit against its plan", {
  plan <- quality_plan(n = 400, sd = 2)
  fit <- local_example_fit()
  quality <- best_quality(plan, fit)
  expect_equal(status_of_check(quality, "Planned size reached"), "confirm")
  stuck <- fit
  stuck$diagnostics$converged <- FALSE
  stuck$allocation <- c(0.5, 0.5)
  stuck$srm_p <- 1e-8
  quality <- best_quality(plan, stuck)
  expect_equal(status_of_check(quality, "The sampler converged"), "warning")
  other <- fit
  other$names$outcome <- "score"
  expect_s3_class(best_quality(plan, other), "best2_quality")
})

test_that("the power is shown on its side of the limit, and 100% is 100%", {
  plan <- quality_plan()
  target <- which.min(abs(plan$operating$difference - 4))
  plan$operating$ship[target] <- 0.796
  quality <- best_quality(plan)
  detail <- quality$detail[quality$check == "Power for effects that matter"]
  expect_match(detail, "probability 79.6%, below 80%", fixed = TRUE)
  quality$status[quality$status == "warning"] <- "ok"
  attr(quality, "score") <- 1
  printed <- cli::ansi_strip(utils::capture.output(print(quality)))
  expect_match(printed[1], "Quality score 100%", fixed = TRUE)
})
