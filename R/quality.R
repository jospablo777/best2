#' Score the quality of an experiment
#'
#' Checks an experiment at its three stages from the objects best2 already
#' keeps: the design (the plan), the execution (the fit) and the decision.
#' Each row is `"ok"`, `"warning"` or `"confirm"` (something only you can
#' check), and the score is the share of checkable rows that are ok. Scores
#' stored with each result in a registry track the quality of a whole
#' program of experiments over time.
#'
#' The three stages follow Booking.com, where the quality of the decisions, and
#' not the number of tests, is the main measure of the experimentation platform
#' (Perrin et al., 2021). The score measures how well the process was followed;
#' that a higher score brings better decisions is sensible but not proven.
#' A test of its own process found that telling experimenters their test
#' was underpowered after one week of runtime raised the share of
#' sufficiently powered tests by 10 points (Mueller, 2024, table 1). The
#' power row here gives the same alert before the test starts.
#'
#' @param plan A plan from [best_plan()], or `NULL` when the test had none.
#' @param fit A fit from [best_fit()], or `NULL` before the data.
#' @param decision A decision from [best_decide()], or `NULL` before it.
#' @param power Power below which the design is flagged, for effects of
#'   twice the ROPE limit in the better direction.
#' @returns A tibble of class `best2_quality` with columns `stage`, `check`,
#'   `status` and `detail`, and the score as the attribute `"score"`.
#' @references
#' Mueller, M. J. I. (2024). *Meta-experiments: Improving experimentation
#' through experimentation*. arXiv. \doi{10.48550/arXiv.2406.16629}
#'
#' Perrin, C., Mueller, M., & Vermeer, L. (2021, May 12).
#' [Why we use experimentation quality as the main KPI for our experimentation
#' platform](https://medium.com/booking-product/why-we-use-experimentation-quality-as-the-main-kpi-for-our-experimentation-platform-f4c1ce381b81).
#' *Booking Product blog*.
#' @family checks
#' @export
#' @examples
#' plan <- best_plan(minutes, arm,
#'   reference = "old", rope = 0.25, n = 400,
#'   sd = 1.2
#' )
#' best_quality(plan)
best_quality <- function(plan = NULL, fit = NULL, decision = NULL,
                         power = 0.8) {
  if (!is.null(plan)) check_class(plan, "best2_plan", "best_plan")
  if (!is.null(fit)) check_result(fit)
  if (!is.null(decision)) {
    check_class(decision, "best2_decision", "best_decide")
  }
  if (is.null(plan) && is.null(fit) && is.null(decision)) {
    best2_abort(
      "Give at least one of {.arg plan}, {.arg fit} and {.arg decision}.",
      class = "best2_error_bad_argument"
    )
  }
  ok <- is.numeric(power) && length(power) == 1 && !is.na(power) &&
    power > 0 && power < 1
  if (!ok) {
    best2_abort(
      "{.arg power} must be a number between 0 and 1.",
      class = "best2_error_bad_argument"
    )
  }
  rows <- c(
    quality_design(plan, power),
    if (!is.null(fit)) quality_execution(plan, fit),
    if (!is.null(decision)) quality_decision(plan, decision)
  )
  out <- dplyr::bind_rows(rows)
  checkable <- out$status != "confirm"
  attr(out, "score") <- if (any(checkable)) {
    mean(out$status[checkable] == "ok")
  } else {
    NA_real_
  }
  out <- result_table(out, "best2_quality")
  out
}

quality_row <- function(stage, check, status, detail) {
  tibble::tibble(stage = stage, check = check, status = status, detail = detail)
}

quality_design <- function(plan, power) {
  if (is.null(plan)) {
    return(list(quality_row(
      "design", "A plan was fixed before the data", "warning",
      paste(
        "No plan: nothing shows that the ROPE and the decision rule came",
        "before the results. Write one with best_plan()."
      )
    )))
  }
  rows <- list(quality_row(
    "design", "A plan was fixed before the data", "ok",
    paste0(
      "Plan ", substr(plan$hash, 1, 8), ", created ", plan$created,
      ", with ROPE ", brackets(
        format_number_plain(plan$rope[1]), format_number_plain(plan$rope[2])
      ), " and ", nrow(plan$rule),
      if (nrow(plan$rule) == 1) " look." else " looks."
    )
  ))
  oc <- plan$operating
  if (is.null(oc)) {
    rows <- c(rows, list(quality_row(
      "design", "Power for effects that matter", "confirm",
      "Give sd to best_plan() to compute power and false ships."
    )))
  } else {
    target <- 2 * if (plan$better == "higher") plan$rope[2] else plan$rope[1]
    at_target <- oc[which.min(abs(oc$difference - target)), ]
    null <- oc[which.min(abs(oc$difference)), ]
    rows <- c(rows, list(
      quality_row(
        "design", "Power for effects that matter",
        if (at_target$ship >= power) "ok" else "warning",
        paste0(
          "Ships an effect of ", format_number_plain(target), " (twice the ",
          "ROPE limit) with probability ",
          format_beside(at_target$ship, power),
          if (at_target$ship < power) {
            paste0(
              ", below ", format_level(power), ". Plan more rows, use ",
              "covariates, or accept that a real effect of this size will ",
              "often go undetected."
            )
          } else {
            "."
          }
        )
      ),
      quality_row(
        "design", "False ships with no effect",
        if (null$ship <= 0.05) "ok" else "warning",
        paste0(
          "With no effect the plan ships in ",
          format_beside(null$ship, 0.05), " of tests."
        )
      )
    ))
  }
  rows <- c(rows, list(quality_row(
    "design", "Guardrail metrics named",
    if (length(plan$guardrails) > 0) "ok" else "confirm",
    if (length(plan$guardrails) > 0) {
      paste0(
        "Guardrails: ",
        paste(vapply(plan$guardrails, function(g) g$outcome, ""),
          collapse = ", "
        ), "."
      )
    } else {
      "No guardrails in the plan; confirm that no metric must be protected."
    }
  )))
  rows
}

quality_execution <- function(plan, fit) {
  rows <- list()
  if (!is.null(plan)) {
    same <- identical(fit$names$outcome, plan$outcome) &&
      identical(fit$names$group, plan$group)
    rope_same <- !is.null(fit$rope) &&
      isTRUE(all.equal(as.numeric(fit$rope), as.numeric(plan$rope)))
    rows <- c(rows, list(quality_row(
      "execution", "The fit follows the plan",
      if (same && rope_same) "ok" else "warning",
      if (same && rope_same) {
        "Same outcome, arms and ROPE as the plan."
      } else if (!same) {
        paste0(
          "The plan is for ", plan$outcome, " by ", plan$group,
          "; the fit is for ", fit$names$outcome, " by ",
          fit$names$group %||% "(one group)", "."
        )
      } else {
        paste(
          "The ROPE of the fit differs from the plan's. A ROPE changed",
          "after seeing data voids the error rates."
        )
      }
    )))
    reached <- min(fit$arms$n) >= plan$n
    rows <- c(rows, list(quality_row(
      "execution", "Planned size reached",
      if (reached) "ok" else "confirm",
      paste0(
        "Smallest arm ", count_text(min(fit$arms$n)), " of ",
        count_text(plan$n), " planned rows.",
        if (reached) {
          ""
        } else {
          " Confirm that the test stopped at a planned look (best_monitor())."
        }
      )
    )))
  }
  srm <- if (is.null(fit$allocation) || is.null(fit$srm_p)) {
    quality_row(
      "execution", "Arm sizes match the assignment", "confirm",
      "Give allocation to best_fit() to test the arm sizes."
    )
  } else {
    bad <- fit$srm_p < defaults$srm_p
    quality_row(
      "execution", "Arm sizes match the assignment",
      if (bad) "warning" else "ok",
      paste0(
        "Sample ratio test p = ", signif(fit$srm_p, 2),
        if (bad) ": the assignment is suspect." else "."
      )
    )
  }
  converged <- isTRUE(fit$diagnostics$converged)
  c(rows, list(
    srm,
    quality_row(
      "execution", "The sampler converged",
      if (converged) "ok" else "warning",
      if (converged) {
        decimal_text("R-hat below 1.01 and enough effective draws.")
      } else {
        "Some parameters did not converge; refit before deciding."
      }
    )
  ))
}

quality_decision <- function(plan, decision) {
  looks <- attr(decision, "looks", exact = TRUE) %||% 0L
  planned_looks <- !is.null(plan) && nrow(plan$rule) > 1
  rows <- list(quality_row(
    "decision", "Decided once, or at planned looks",
    if (looks == 0 || planned_looks) "ok" else "warning",
    if (looks == 0) {
      "No earlier decision on fewer rows of this experiment in the session."
    } else if (planned_looks) {
      paste0(
        "Decided ", looks + 1, " times, as the plan's looks allow."
      )
    } else {
      paste0(
        "Decided ", looks + 1, " times on growing data without a plan of",
        " looks, which inflates false positives."
      )
    }
  ))
  if (!is.null(plan)) {
    rope_same <- isTRUE(all.equal(
      c(decision$rope_lower[1], decision$rope_upper[1]),
      as.numeric(plan$rope)
    ))
    threshold <- attr(decision, "threshold", exact = TRUE)
    threshold_same <- is.null(threshold) ||
      isTRUE(all.equal(threshold, plan$threshold))
    rows <- c(rows, list(quality_row(
      "decision", "The decision used the planned rule",
      if (rope_same && threshold_same) "ok" else "warning",
      if (rope_same && threshold_same) {
        "Same ROPE and threshold as the plan."
      } else {
        paste(
          "The ROPE or the threshold of the decision differs from the",
          "plan's."
        )
      }
    )))
  }
  invalid <- any(decision$decision == "invalid")
  c(rows, list(quality_row(
    "decision", "The result can be trusted",
    if (invalid) "warning" else "ok",
    if (invalid) {
      "The decision is invalid: the arm sizes don't match the assignment."
    } else {
      "No sample ratio mismatch voided the decision."
    }
  )))
}

format_number_plain <- function(x) format(signif(x, 3), drop0trailing = TRUE)

#' @export
print.best2_quality <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  score <- attr(x, "score", exact = TRUE)
  checkable <- sum(x$status != "confirm")
  headline <- if (is.na(score)) {
    "Quality: nothing to score yet."
  } else {
    paste0(
      "Quality score ", format_share(score), ": ",
      sum(x$status == "ok"), " of ", checkable, " checks ok, ",
      sum(x$status == "confirm"), " for you to confirm."
    )
  }
  warned <- any(x$status == "warning")
  cat(if (warned) ui_warn(headline) else ui_good(headline), "\n", sep = "")
  width <- getOption("width") - 12
  indent <- function(text) paste0("          ", strwrap(text, width = width))
  for (stage in unique(x$stage)) {
    title <- paste0(toupper(substr(stage, 1, 1)), substring(stage, 2))
    cat("\n", ui_strong(title), "\n", sep = "")
    part <- x[x$stage == stage, ]
    marks <- ui_status(part$status)
    for (i in seq_len(nrow(part))) {
      cat(marks[i], " ", part$check[i], "\n", sep = "")
      cat(ui_muted(indent(part$detail[i])), sep = "\n")
    }
  }
  invisible(x)
}
