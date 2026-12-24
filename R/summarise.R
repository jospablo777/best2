#' One row per contrast for dashboards and pipelines
#'
#' An analysis that runs every day, or feeds a dashboard, needs its result
#' as data, not as printed text. `best_summarise()` flattens a fit, and
#' optionally its decision, into one row per contrast with the numbers a
#' report or a monitoring job reads: sizes, the estimate and its interval,
#' the lift, the probabilities of each ROPE zone, the decision, the sample
#' ratio check, convergence, and what is needed to repeat the fit (seed and
#' package version). `format = "json"` returns the same as JSON text, through
#' the `jsonlite` package.
#'
#' @param fit A fit from [best_fit()].
#' @param decision Optional result of [best_decide()] for `fit`.
#' @param format `"tibble"` (default) or `"json"`.
#' @param mass Probability of the interval. Default 0.95.
#' @returns A tibble with one row per contrast, or a character string of
#'   JSON with one object per contrast. With one group compared with a value
#'   `n_reference` is `NA`, since no rows stand behind the value.
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm,
#'   rope = 0.25, better = "lower", seed = 1
#' )
#' best_summarise(fit, decision = best_decide(fit))
#' }
best_summarise <- function(fit, decision = NULL, format = c("tibble", "json"),
                           mass = 0.95) {
  check_result(fit)
  check_class(decision, "best2_decision", "best_decide")
  format <- rlang::arg_match(format)
  check_mass(mass)
  labels <- contrast_labels(fit)
  one_group <- nrow(fit$arms) == 1 && !is_paired(fit)
  rows <- lapply(seq_along(labels), function(k) {
    draws <- contrast_draws(fit, k)
    difference <- draws$difference
    interval <- posterior_interval(difference, mass)
    lift <- suppressMessages(metric_table$lift_pct$compute(draws))
    lift <- if (anyNA(lift)) NA_real_ else stats::median(lift)
    rope <- fit$rope
    zones <- if (is.null(rope)) {
      c(NA_real_, NA_real_, NA_real_)
    } else {
      c(
        mean(difference < rope[1]),
        mean(difference >= rope[1] & difference <= rope[2]),
        mean(difference > rope[2])
      )
    }
    tibble::tibble(
      outcome = fit$names$outcome,
      contrast = labels[k],
      family = fit$family %||% "student",
      # Arms measured on the same units: pairs of rows, or paired rates.
      paired = is_paired(fit) || !is.null(fit$matched),
      n_reference = if (one_group) NA_integer_ else fit$arms$n[1],
      n_treatment = fit$arms$n[min(k + 1, nrow(fit$arms))],
      median = stats::median(difference),
      lower = interval[1],
      upper = interval[2],
      interval = interval_type(),
      mass = mass,
      lift_pct = lift,
      rope_lower = rope[1] %||% NA_real_,
      rope_upper = rope[2] %||% NA_real_,
      p_lower = zones[1],
      p_inside = zones[2],
      p_higher = zones[3],
      decision = if (is.null(decision)) NA_character_ else decision$decision[k],
      srm_p = fit$srm_p %||% NA_real_,
      converged = isTRUE(fit$diagnostics$converged),
      seed = fit$seed %||% NA_integer_,
      best2 = fit$version$best2 %||% NA_character_
    )
  })
  out <- dplyr::bind_rows(rows)
  if (format == "json") {
    rlang::check_installed("jsonlite", reason = "to write JSON")
    json <- jsonlite::toJSON(out,
      dataframe = "rows", na = "null", digits = NA, auto_unbox = TRUE
    )
    return(as.character(json))
  }
  out
}
