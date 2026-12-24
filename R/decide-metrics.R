#' Decide from several metrics at once
#'
#' Most tests look at more than one metric: some should improve (success
#' metrics), others must not get worse (guardrails). `best_decide_metrics()`
#' applies the decision rule of Schultzberg, Ankargren and
#' `r "Fr\u00e5nberg"` (2024), used at Spotify: ship when at least one
#' success metric is better by more than its ROPE and every guardrail is no
#' worse than its margin.
#'
#' The rule fixes which errors need correcting. A false ship needs a false
#' win on some success metric, so the success metrics share the error rate
#' `alpha` (Bonferroni over the S success metrics). A guardrail can only
#' block a ship, never cause one, so guardrails need no correction for
#' false positives. Their risk runs the other way: five independent
#' guardrails each powered at 80% all pass together in \eqn{0.8^5}{0.8^5}
#' = 33% of tests (Schultzberg et al., 2024, sec. 3.4). Planned for power
#' `1 - beta /
#' (G + 1)` on every success and guardrail metric, the rule keeps its
#' power at `1 - beta` (prop. 3.1); the print gives that number for the
#' plan.
#'
#' Each condition is a posterior probability from the metric's own fit.
#' With weak priors these match the one-sided tests of the paper
#' (Campbell & Gustafson, 2024), so the error rates carry over. A fit that
#' failed its sample ratio check makes the decision `"invalid"`.
#'
#' @section Formulas:
#' With \eqn{S} success metrics, ROPE limits \eqn{U_s} on their better
#' side, \eqn{G} guardrails with margins \eqn{M_g} on their worse side, and
#' \eqn{\Delta}{Delta} oriented so that positive is better, success metric
#' \eqn{s} wins when \eqn{P(\Delta_s > U_s \mid y) \ge 1 - \alpha/S}{P(Delta_s
#' > U_s | y) >= 1 - alpha / S}, and guardrail \eqn{g} passes when
#' \eqn{P(\Delta_g > -M_g \mid y) \ge 1 - \alpha}{P(Delta_g > -M_g | y) >= 1
#' - alpha}. The decision ships when some success metric wins and every
#' guardrail passes. Each metric planned for power
#' \deqn{1 - \frac{\beta}{G + 1}}{1 - beta / (G + 1)}
#' gives the decision power of at least \eqn{1 - \beta}{1 - beta} by the
#' union bound (Schultzberg et al., 2024, prop. 3.1).
#'
#' @param fits A named list of fits from [best_fit()], one per metric, on
#'   the same experiment.
#' @param role A named character vector giving each metric's role:
#'   `"success"` or `"guardrail"`. At least one success metric is needed.
#' @param margin Named numeric: for each guardrail, how much worse it may
#'   get, a positive number in its outcome units. Defaults to the width of
#'   the side of its ROPE that is worse.
#' @param alpha False ship rate of the decision. Default 0.05.
#' @param beta False negative rate the plan aims for, used to report the
#'   power each metric needs. Default 0.2.
#' @returns A tibble of class `best2_metric_decision` with one row per
#'   metric: `metric`, `role`, `condition`, the posterior `median` and
#'   interval (`lower`, `upper`) of the difference oriented so that positive
#'   is better, the `limit` it is tested against, `probability`,
#'   `threshold` and `passes`. `autoplot()` draws one row per metric. The
#'   attribute `decision` is `"ship"`, `"don't ship"` or `"invalid"`, and
#'   `power_per_metric` is the power to plan each metric for.
#' @references
#' Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
#' frequentist equivalence tests can all be reverse engineered, almost
#' exactly, from one another. *Psychological Methods, 29*(3), 613-623.
#' \doi{10.1037/met0000507}
#'
#' Schultzberg, M., Ankargren, S., & `r "Fr\u00e5nberg"`, M. (2024).
#' Risk-aware product decisions in A/B tests with multiple metrics.
#' *arXiv*. \doi{10.48550/arXiv.2402.11609}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' visits <- data.frame(
#'   arm = rep(c("old", "new"), each = 400),
#'   minutes = c(rnorm(400, 10, 2), rnorm(400, 9.4, 2)),
#'   errors = c(rnorm(400, 1, 0.5), rnorm(400, 1, 0.5))
#' )
#' fits <- list(
#'   minutes = best_fit(visits, minutes, arm,
#'     reference = "old",
#'     rope = 0.2, better = "lower", seed = 1
#'   ),
#'   errors = best_fit(visits, errors, arm,
#'     reference = "old",
#'     rope = 0.1, better = "lower", seed = 1
#'   )
#' )
#' role <- c(minutes = "success", errors = "guardrail")
#' best_decide_metrics(fits, role)
#' }
best_decide_metrics <- function(fits,
                                role,
                                margin = NULL,
                                alpha = 0.05,
                                beta = 0.2) {
  ok <- is.list(fits) && length(fits) >= 1 && !is.null(names(fits)) &&
    all(nzchar(names(fits))) &&
    all(vapply(fits, inherits, logical(1), "best2_fit"))
  if (!ok) {
    best2_abort(
      "{.arg fits} must be a named list of fits from {.fn best_fit}.",
      class = "best2_error_bad_argument"
    )
  }
  metrics <- names(fits)
  ok <- is.character(role) && setequal(names(role), metrics) &&
    all(role %in% c("success", "guardrail"))
  if (!ok) {
    best2_abort(
      c(
        "{.arg role} must name every metric as {.val success} or
         {.val guardrail}.",
        "i" = "For example {.code role = c(revenue = \"success\",
               crashes = \"guardrail\")}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  role <- role[metrics]
  n_success <- sum(role == "success")
  n_guard <- sum(role == "guardrail")
  if (n_success == 0) {
    best2_abort(
      "At least one metric must be a success metric.",
      class = "best2_error_bad_argument"
    )
  }
  check_mass(alpha, "alpha")
  check_mass(beta, "beta")
  rows <- lapply(metrics, function(m) {
    fit <- fits[[m]]
    difference <- contrast_draws(fit, 1)$difference
    sign <- if (fit$better == "higher") 1 else -1
    better <- sign * difference
    rope <- fit$rope
    if (role[[m]] == "success") {
      if (is.null(rope)) {
        best2_abort(
          "Success metric {.val {m}} needs a ROPE in its fit.",
          class = "best2_error_no_rope"
        )
      }
      limit <- if (sign > 0) rope[2] else -rope[1]
      probability <- mean(better > limit)
      line <- limit
      threshold <- 1 - alpha / n_success
      condition <- paste0("better by more than ", format_limit(limit))
    } else {
      allowed <- margin[[m]] %||% if (!is.null(rope)) {
        if (sign > 0) -rope[1] else rope[2]
      }
      if (is.null(allowed) || !is.numeric(allowed) || allowed < 0) {
        best2_abort(
          "Guardrail {.val {m}} needs a {.arg margin} or a ROPE in its fit.",
          class = "best2_error_bad_argument"
        )
      }
      probability <- mean(better > -allowed)
      threshold <- 1 - alpha
      line <- -allowed
      condition <- paste0("no worse than ", format_limit(allowed))
    }
    interval <- posterior_interval(better)
    tibble::tibble(
      metric = m,
      role = role[[m]],
      condition = condition,
      median = stats::median(better),
      lower = interval[1],
      upper = interval[2],
      limit = line,
      probability = probability,
      threshold = threshold,
      passes = probability >= threshold,
      srm_failed = srm_failed(fit)
    )
  })
  out <- dplyr::bind_rows(rows)
  wins <- any(out$passes[out$role == "success"])
  held <- all(out$passes[out$role == "guardrail"])
  decision <- if (any(out$srm_failed)) {
    "invalid"
  } else if (wins && held) {
    "ship"
  } else {
    "don't ship"
  }
  out$srm_failed <- NULL
  attr(out, "decision") <- decision
  attr(out, "power_per_metric") <- 1 - beta / (n_guard + 1)
  attr(out, "alpha") <- alpha
  out <- result_table(out, "best2_metric_decision")
  out
}

#' @export
print.best2_metric_decision <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  decision <- attr(x, "decision")
  headline <- switch(decision,
    ship = paste(
      cli::symbol$tick,
      "Ship: a success metric won and no guardrail failed."
    ),
    `don't ship` = paste("!", "Don't ship:", blocking_reason(x)),
    invalid = paste(
      "!", "Invalid: a metric's arm sizes don't match the planned",
      "allocation, so no effect can be trusted."
    )
  )
  shown <- if (decision == "ship") ui_good(headline) else ui_bad(headline)
  cat(shown, "\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    mark <- if (x$passes[i]) {
      ui_good(cli::symbol$tick)
    } else {
      ui_bad(cli::symbol$cross)
    }
    cat(
      "  ", mark, " ", x$metric[i], " (", x$role[i], "): ",
      x$condition[i], " with probability ",
      format_beside(x$probability[i], x$threshold[i]), ", needs ",
      format_level(x$threshold[i]), "\n",
      sep = ""
    )
  }
  cat(ui_muted(paste0(
    "\nPlan each metric for ", format_level(attr(x, "power_per_metric")),
    " power so the decision keeps its power (Schultzberg et al., 2024)."
  )), "\n", sep = "")
  invisible(x)
}

blocking_reason <- function(x) {
  failed_guards <- x$metric[x$role == "guardrail" & !x$passes]
  if (length(failed_guards) > 0) {
    return(paste0(
      "guardrail ", paste(failed_guards, collapse = ", "),
      " may have got worse than allowed."
    ))
  }
  "no success metric is better by more than its ROPE."
}

#' @export
autoplot.best2_metric_decision <- function(object,
                                           style = getOption(
                                             "best2.style", "modern"
                                           ),
                                           ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- tibble::as_tibble(unclass(object))
  data$result <- ifelse(data$passes, "passes", "fails")
  # The role and the result are written next to each metric, so they don't
  # rest on colour alone.
  labels <- paste0(data$metric, "\n", data$role, ": ", data$result)
  data$metric <- factor(labels, levels = rev(labels))
  decision <- attr(object, "decision")
  ggplot2::ggplot(data, ggplot2::aes(y = .data$metric)) +
    ggplot2::geom_vline(xintercept = 0, color = style$muted, linewidth = 0.4) +
    ggplot2::geom_linerange(
      ggplot2::aes(
        xmin = .data$lower, xmax = .data$upper,
        color = .data$result
      ),
      linewidth = 1.2
    ) +
    ggplot2::geom_point(
      ggplot2::aes(x = .data$median, color = .data$result),
      shape = 21, size = 2.8, fill = style$paper, stroke = 1
    ) +
    ggplot2::geom_point(
      ggplot2::aes(x = .data$limit),
      shape = "|", size = 6, color = style$ink
    ) +
    ggplot2::scale_color_manual(
      values = c(passes = style$treatment, fails = style$reference),
      name = NULL
    ) +
    ggplot2::labs(
      title = paste0("Decision from ", nrow(data), " metrics: ", decision),
      subtitle = wrap_text(paste0(
        "Each row: the difference in that metric, turned so that right is ",
        "better, with its median (circle) and ", interval_label(),
        " (bar). Tick: the limit it is tested against, the ROPE for ",
        "success metrics and the margin for guardrails."
      )),
      x = "Difference, right is better (each metric in its own units)",
      y = NULL,
      alt = paste0(
        "Intervals of ", nrow(data), " metrics against their limits; ",
        "decision: ", decision, "."
      )
    ) +
    theme_best(style)
}
