#' Compare a ratio metric between arms
#'
#' Many A/B metrics are ratios of two sums over the units that were
#' randomized: revenue per session or clicks per impression, when the unit
#' is the user and each user has many sessions or impressions. The ratio is
#' not an average over independent rows, so the usual standard error is
#' wrong; the delta method gives the right one from the per-unit sums
#' (Deng et al., 2018, sec. 3.2). `best_ratio()` takes one row per
#' randomized unit, with the numerator and the denominator summed for that
#' unit, and reports each arm's ratio, the difference and the relative lift,
#' with the probability of each ROPE zone and a decision by the rule of
#' [best_decide()].
#'
#' The posterior is the normal one the delta method implies under a flat
#' prior, so the interval is also the classical confidence interval. Use it
#' for large tests, where the approximation is accurate (Deng et al., 2018,
#' table 1); for small ones, aggregate to a per-unit ratio and use
#' [best_fit()].
#'
#' A ratio can move because its denominator did: if the new page brings more
#' sessions and the extra ones are short, clicks per session fall while every
#' user clicks as much as before. Machmouchi and Gupta (2021) advise testing
#' the denominator as a metric of its own. `best_ratio()` does it with Welch's
#' test and says so when the denominators differ at p below 0.01; read the
#' numerator per unit then.
#'
#' @section Formulas:
#' With \eqn{K} units in an arm, numerator sums \eqn{S_i} and denominator
#' sums \eqn{N_i}, the ratio is \eqn{R = \bar S / \bar N}{R = mean(S) /
#' mean(N)} and
#' \deqn{\mathrm{Var}(R) \approx \frac{1}{K \bar N^2}\left(s_S^2 - 2R\,
#'   s_{SN} + R^2 s_N^2\right),}{Var(R) = (s_S^2 - 2 R s_SN + R^2 s_N^2) /
#'   (K mean(N)^2),}
#' with \eqn{s_S^2}{s_S^2}, \eqn{s_N^2}{s_N^2} and \eqn{s_{SN}}{s_SN} the
#' sample variances and covariance of the sums (Deng et al., 2018, eq. 6).
#' The difference \eqn{\Delta = R_t - R_r}{Delta = R_t - R_r} has variance
#' \eqn{\mathrm{Var}(R_t) + \mathrm{Var}(R_r)}{Var(R_t) + Var(R_r)}, and
#' the relative lift \eqn{R_t / R_r - 1}{R_t / R_r - 1} has, on the log
#' scale, variance \eqn{\mathrm{Var}(R_t)/R_t^2 +
#' \mathrm{Var}(R_r)/R_r^2}{Var(R_t) / R_t^2 + Var(R_r) / R_r^2}.
#'
#' @param data A data frame with one row per randomized unit.
#' @param numerator,denominator Numeric columns with each unit's sums, such
#'   as revenue and sessions.
#' @param group Column with the arm of each row.
#' @param reference The reference arm; by default the first level, or the
#'   first value in sorted order.
#' @param rope Region of practical equivalence for the difference of the
#'   ratios, one positive number or two limits.
#' @param better `"higher"` or `"lower"`.
#' @param threshold Probability a ROPE zone must exceed for a decision.
#' @param mass Probability of the reported intervals.
#' @returns A tibble of class `best2_ratio` with one row per treatment:
#'   `contrast`, `reference_ratio`, `treatment_ratio`, `difference`,
#'   `lower`, `upper`, `lift` (relative, with `lift_lower` and
#'   `lift_upper`), the ROPE zone probabilities, `decision` and
#'   `denominator_p`, the p-value of the comparison of the denominators.
#' @references
#' Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
#' metric analytics: A practical guide with novel ideas. In *Proceedings of
#' the 24th ACM SIGKDD International Conference on Knowledge Discovery &
#' Data Mining* (pp. 233-242). \doi{10.1145/3219819.3219919}
#'
#' Machmouchi, W., & Gupta, S. (2021). *Patterns of trustworthy
#' experimentation: Post-experiment stage*. Microsoft Experimentation
#' Platform.
#' <https://www.microsoft.com/en-us/research/articles/patterns-of-trustworthy-experimentation-post-experiment-stage/>
#' @family effects and decisions
#' @export
#' @examples
#' set.seed(1)
#' users <- data.frame(
#'   arm = rep(c("old", "new"), each = 2000),
#'   sessions = rpois(4000, 5) + 1
#' )
#' users$revenue <- rgamma(4000, shape = users$sessions, rate = 1) *
#'   ifelse(users$arm == "new", 1.05, 1)
#' best_ratio(users, revenue, sessions, arm, reference = "old", rope = 0.02)
best_ratio <- function(data,
                       numerator,
                       denominator,
                       group,
                       reference = NULL,
                       rope = NULL,
                       better = c("higher", "lower"),
                       threshold = defaults$decision_threshold,
                       mass = 0.95) {
  check_data_frame(data)
  better <- rlang::arg_match(better)
  numerator <- one_column(data, rlang::enquo(numerator), "numerator")
  denominator <- one_column(data, rlang::enquo(denominator), "denominator")
  group <- one_column(data, rlang::enquo(group), "group")
  s <- data[[numerator]]
  n <- data[[denominator]]
  check_outcome(s, numerator)
  check_outcome(n, denominator)
  if (any(n < 0)) {
    best2_abort(
      "{.var {denominator}} must be zero or more.",
      class = "best2_error_bad_argument"
    )
  }
  rope <- check_rope(rope)
  check_mass(threshold, "threshold")
  check_mass(mass)
  g <- data[[group]]
  if (anyNA(g)) {
    best2_abort(
      "{.var {group}} has {sum(is.na(g))} missing arm{?s}.",
      class = "best2_error_missing_values"
    )
  }
  arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
  arms <- as.character(arms)
  g <- as.character(g)
  reference <- reference %||% arms[1]
  if (!reference %in% arms) {
    best2_abort(
      "{.arg reference} must be one of the arms: {.val {arms}}.",
      class = "best2_error_bad_argument"
    )
  }
  arms <- c(reference, setdiff(arms, reference))
  stats_of <- function(arm) {
    rows <- g == arm
    if (sum(rows) < 2 || mean(n[rows]) == 0) {
      best2_abort(
        "Arm {.val {arm}} needs 2 or more units with a positive
         {.var {denominator}}.",
        class = "best2_error_too_few_rows"
      )
    }
    ratio_parts(s[rows], n[rows])
  }
  parts <- lapply(arms, stats_of)
  z <- stats::qnorm((1 + mass) / 2)
  r <- parts[[1]]
  rows <- lapply(seq_along(arms)[-1], function(k) {
    t <- parts[[k]]
    difference <- t$ratio - r$ratio
    se <- sqrt(t$variance + r$variance)
    log_lift <- log(t$ratio / r$ratio)
    se_log <- sqrt(t$variance / t$ratio^2 + r$variance / r$ratio^2)
    zones <- if (is.null(rope)) {
      c(lower = NA_real_, inside = NA_real_, higher = NA_real_)
    } else {
      lower <- stats::pnorm((rope[1] - difference) / se)
      higher <- stats::pnorm((difference - rope[2]) / se)
      c(lower = lower, inside = 1 - lower - higher, higher = higher)
    }
    decision <- if (is.null(rope)) {
      NA_character_
    } else {
      zone <- names(zones)[zones > threshold]
      if (length(zone) != 1) {
        "undecided"
      } else {
        switch(zone,
          inside = "equivalent",
          higher = if (better == "higher") "better" else "worse",
          lower = if (better == "higher") "worse" else "better"
        )
      }
    }
    tibble::tibble(
      contrast = paste(arms[k], "-", arms[1]),
      reference_ratio = r$ratio,
      treatment_ratio = t$ratio,
      difference = difference,
      lower = difference - z * se,
      upper = difference + z * se,
      lift = exp(log_lift) - 1,
      lift_lower = exp(log_lift - z * se_log) - 1,
      lift_upper = exp(log_lift + z * se_log) - 1,
      p_lower = zones[["lower"]],
      p_inside = zones[["inside"]],
      p_higher = zones[["higher"]],
      decision = decision,
      denominator_p = welch_p(n[g == arms[1]], n[g == arms[k]])
    )
  })
  out <- dplyr::bind_rows(rows)
  # The delta method treats each ratio as the mean of (s - ratio n) / mean(n),
  # which is normal only in samples large enough for its skewness.
  linear <- numeric(length(s))
  for (k in seq_along(arms)) {
    own <- g == arms[k]
    linear[own] <- (s[own] - parts[[k]]$ratio * n[own]) / mean(n[own])
  }
  warn_mean_skewness(mean_skewness(linear, g, arms))
  moved <- out$contrast[out$denominator_p < 0.01]
  if (length(moved) > 0) {
    best2_inform(
      c(
        "{.var {denominator}} per unit differs between the arms in
         {.val {moved}}, so the ratio can move on its own.",
        "i" = "Compare {.var {numerator}} per unit with {.fn best_fit} before
               you read the ratio."
      ),
      class = "best2_message_denominator_moved"
    )
  }
  attr(out, "names_used") <- c(numerator, denominator)
  attr(out, "mass") <- mass
  attr(out, "rope") <- rope
  out <- result_table(out, "best2_ratio")
  out
}

# p-value of Welch's test, 1 when both samples are constant and equal.
welch_p <- function(x, y) {
  if (stats::var(x) == 0 && stats::var(y) == 0) {
    return(as.numeric(mean(x) == mean(y)))
  }
  stats::t.test(x, y)$p.value
}

#' Ratio of sums and its delta-method variance (Deng et al., 2018, eq. 6)
#' @noRd
ratio_parts <- function(s, n) {
  k <- length(s)
  ratio <- mean(s) / mean(n)
  spread <- stats::var(s) - 2 * ratio * stats::cov(s, n) +
    ratio^2 * stats::var(n)
  variance <- spread / (k * mean(n)^2)
  list(ratio = ratio, variance = max(variance, 0), units = k)
}

#' @export
print.best2_ratio <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  names_used <- attr(x, "names_used")
  mass <- attr(x, "mass")
  cat(ui_strong(paste0(
    names_used[1], " per ", names_used[2], ", by the delta method"
  )), "\n\n", sep = "")
  signed <- function(share) {
    paste0(fixed_text(100 * share, 1, sign = TRUE), "%")
  }
  for (i in seq_len(nrow(x))) {
    cat(
      "  ", x$contrast[i], ": ", signif(x$treatment_ratio[i], 4), " against ",
      signif(x$reference_ratio[i], 4), ", difference ",
      number_text(x$difference[i]), " ",
      brackets(number_text(x$lower[i]), number_text(x$upper[i])), ", lift ",
      signed(x$lift[i]), " ",
      brackets(signed(x$lift_lower[i]), signed(x$lift_upper[i])),
      if (!is.na(x$decision[i])) paste0("; ", x$decision[i]), "\n",
      sep = ""
    )
  }
  cat(ui_muted(paste0(
    "\nIntervals: ", format_level(mass), " under a flat prior, equal to the ",
    "confidence intervals of the delta method."
  )), "\n", sep = "")
  invisible(x)
}
