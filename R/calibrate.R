#' Calibrate predicted effects with follow-up measurements
#'
#' Shrinkage predicts what each tested change will do after launch, but its
#' intervals rest on the fitted distribution of effects and on the
#' likelihood, and either can be wrong. When some past changes were
#' measured again, for example by a holdback group after launch or by a
#' replication, those measurements check the predictions.
#' `best_calibrate()` compares each follow-up with its predictive interval
#' and widens (or narrows) every interval by the amount that makes the
#' follow-ups fall inside at the stated level: split-sample conformal
#' calibration of empirical Bayes intervals (Koenker & Gu, 2026, sec. 11.6,
#' pp. 222-223; Romano et al., 2019).
#'
#' The guarantee holds in finite samples, whatever the shrinkage model,
#' when the calibrated tests and the new ones are exchangeable: the same
#' kind of change, metric and follow-up, from the same program and period.
#'
#' @section Formulas:
#' For test \eqn{i} with shrunken mean \eqn{m_i}, posterior SD \eqn{s_i}
#' (from its 95% interval) and a follow-up \eqn{y_i} with standard error
#' \eqn{t_i}, the predictive interval at level \eqn{1 - 2\alpha} is
#' \eqn{[q_{i}^{lo}, q_{i}^{hi}] = m_i \mp z_{1-\alpha}\sqrt{s_i^2 +
#' t_i^2}}{[q_lo, q_hi] = m_i -/+ z sqrt(s_i^2 + t_i^2)}. The conformal
#' scores are \eqn{c_i = \max(q_{i}^{lo} - y_i, y_i - q_{i}^{hi})}{c_i =
#' max(q_lo - y_i, y_i - q_hi)}, negative inside the interval, and with
#' \eqn{n} follow-ups \eqn{\hat\kappa}{kappa} is the \eqn{\lceil (n +
#' 1)(1 - 2\alpha) \rceil}{ceiling((n + 1)(1 - 2 alpha))}-th smallest
#' score. Every interval becomes \eqn{[q^{lo} - \hat\kappa, q^{hi} +
#' \hat\kappa]}{[q_lo - kappa, q_hi + kappa]} (Koenker & Gu, 2026, p. 223;
#' Romano et al., 2019).
#'
#' @param shrunk A result of [best_shrink()].
#' @param data A data frame with one row per test that was measured again.
#' @param followup Column with the follow-up estimate of each test, in the
#'   units of the shrunken estimates.
#' @param followup_se Column with the standard error of each follow-up.
#' @param label Column with the labels of the tests, as given to
#'   [best_shrink()].
#' @param level Coverage of the calibrated intervals.
#' @param future_se Standard error of the follow-up of the tests that were
#'   not measured again, for their predictive intervals. Default: the median
#'   of `followup_se`.
#' @returns A tibble of class `best2_calibration` with one row per test of
#'   `shrunk`: `label`, `mean`, the predictive interval `lower` and `upper`
#'   before calibration, `calibrated_lower` and `calibrated_upper`, and the
#'   `followup` where there is one. The attributes hold `kappa`, the level,
#'   and the share of follow-ups inside the intervals before calibration.
#' @references
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Romano, Y., Patterson, E., & `r "Cand\u00e8s"`, E. (2019). Conformalized
#' quantile regression. *Advances in Neural Information Processing Systems,
#' 32*.
#' @family planning
#' @export
#' @examples
#' set.seed(1)
#' true <- rnorm(60, 0.1, 0.3)
#' past <- data.frame(
#'   test = paste("test", 1:60),
#'   lift = true + rnorm(60, 0, 0.3),
#'   se = 0.3
#' )
#' shrunk <- best_shrink(past, lift, se,
#'   label = test,
#'   effects = "nonparametric"
#' )
#' # Holdbacks measured 40 of the changes again after launch.
#' holdback <- data.frame(
#'   test = past$test[1:40],
#'   lift = true[1:40] + rnorm(40, 0, 0.2),
#'   se = 0.2
#' )
#' best_calibrate(shrunk, holdback, lift, se, label = test)
best_calibrate <- function(shrunk, data, followup, followup_se, label,
                           level = 0.9, future_se = NULL) {
  check_class(shrunk, "best2_shrink", "best_shrink")
  check_data_frame(data)
  check_mass(level, "level")
  y_name <- select_column(data, rlang::enquo(followup), "followup")
  se_name <- select_column(data, rlang::enquo(followup_se), "followup_se")
  label_name <- select_column(data, rlang::enquo(label), "label")
  y <- data[[y_name]]
  t <- data[[se_name]]
  check_outcome(y, y_name)
  check_outcome(t, se_name)
  if (any(t < 0)) {
    best2_abort(
      "Every standard error in {.var {se_name}} must be zero or more.",
      class = "best2_error_bad_argument"
    )
  }
  experiments <- shrunk$experiments
  index <- match(as.character(data[[label_name]]), experiments$label)
  if (anyNA(index)) {
    unknown <- as.character(data[[label_name]])[is.na(index)]
    best2_abort(
      c(
        "{length(unknown)} follow-up{?s} match no test of {.arg shrunk}.",
        "x" = "Unknown label{?s}: {.val {utils::head(unknown, 5)}}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (anyDuplicated(index)) {
    best2_abort(
      "Each test can have one follow-up; some labels repeat.",
      class = "best2_error_bad_argument"
    )
  }
  n <- length(index)
  rank <- ceiling((n + 1) * level)
  if (rank > n) {
    best2_abort(
      c(
        "{n} follow-up{?s} can't calibrate intervals at level {level}.",
        "i" = "Calibration at this level needs at least
               {ceiling(level / (1 - level))} follow-ups, so that the
               ({rank}-th) smallest score exists."
      ),
      class = "best2_error_too_few_rows"
    )
  }
  future_se <- future_se %||% stats::median(t)
  ok <- is.numeric(future_se) && length(future_se) == 1 &&
    is.finite(future_se) && future_se >= 0
  if (!ok) {
    best2_abort(
      "{.arg future_se} must be one number of zero or more.",
      class = "best2_error_bad_argument"
    )
  }
  z <- stats::qnorm(1 - (1 - level) / 2)
  sd <- (experiments$upper - experiments$lower) / (2 * stats::qnorm(0.975))
  t_all <- rep(future_se, nrow(experiments))
  t_all[index] <- t
  half <- z * sqrt(sd^2 + t_all^2)
  lower <- experiments$mean - half
  upper <- experiments$mean + half
  scores <- pmax(lower[index] - y, y - upper[index])
  kappa <- sort(scores)[rank]
  followups <- rep(NA_real_, nrow(experiments))
  followups[index] <- y
  out <- tibble::tibble(
    label = experiments$label,
    mean = experiments$mean,
    lower = lower,
    upper = upper,
    calibrated_lower = lower - kappa,
    calibrated_upper = upper + kappa,
    followup = followups
  )
  attr(out, "kappa") <- kappa
  attr(out, "level") <- level
  attr(out, "n_followups") <- n
  attr(out, "coverage_before") <- mean(scores <= 0)
  out <- result_table(out, "best2_calibration")
  out
}

#' @export
print.best2_calibration <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  kappa <- attr(x, "kappa")
  level <- attr(x, "level")
  before <- attr(x, "coverage_before")
  n <- attr(x, "n_followups")
  cat(ui_strong(paste0(
    "Predictive intervals calibrated with ", n, " follow-ups (",
    format_level(level), " level)"
  )), "\n", sep = "")
  held <- format_share(before, level)
  verdict <- if (before < level) {
    paste0(
      "The shrinkage intervals held ", held,
      " of the follow-ups, fewer than ", format_level(level),
      ": each interval is widened by ", signif(kappa, 3), "."
    )
  } else {
    paste0(
      "The shrinkage intervals held ", held,
      " of the follow-ups: each interval ",
      if (kappa < 0) "is narrowed by " else "changes by ",
      signif(abs(kappa), 3), "."
    )
  }
  cat(verdict, "\n", sep = "")
  cat(ui_muted(paste(
    "Coverage holds when the new tests are like the measured ones: the",
    "same kind of change, metric and follow-up (Koenker & Gu, 2026, sec.",
    "11.6)."
  )), "\n\n", sep = "")
  print(tibble::as_tibble(unclass(x))[, c(
    "label", "mean", "calibrated_lower", "calibrated_upper", "followup"
  )], ...)
  invisible(x)
}
