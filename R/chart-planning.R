# Charts of plans and running experiments: the rule at each look, and the
# timeline of the estimate across looks.

#' Plot interim looks and running experiments
#'
#' `autoplot()` of [best_looks()] or of a [best_plan()] draws the rule at
#' each look: the posterior probability a decision needs, on a scale where
#' 95%, 99%, 99.9% and 99.99% are equally spaced. `autoplot()` of a status
#' from [best_monitor()] draws the timeline: the estimate and its 95%
#' interval at each look, against the ROPE, with the action taken. A
#' timeline shows effects that fade or grow with time, which a single look
#' hides (Larsen et al., 2024).
#'
#' @param object A `best2_looks`, `best2_plan` or `best2_status` object.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @name planning-charts
#' @examples
#' autoplot(best_looks(5))
NULL

#' @rdname planning-charts
#' @export
autoplot.best2_looks <- function(object,
                                 style = getOption("best2.style", "modern"),
                                 ...) {
  rlang::check_dots_empty()
  draw_looks(object, resolve_style(style))
}

#' @rdname planning-charts
#' @export
autoplot.best2_plan <- function(object,
                                style = getOption("best2.style", "modern"),
                                ...) {
  rlang::check_dots_empty()
  looks <- object$looks
  if (is.null(looks)) {
    best2_abort(
      c(
        "This plan has one look, so there is no rule to draw across looks.",
        "i" = "Plan looks with {.fn best_looks}?"
      ),
      class = "best2_error_unsupported"
    )
  }
  draw_looks(looks, resolve_style(style))
}

#' @rdname planning-charts
#' @export
autoplot.best2_status <- function(object,
                                  style = getOption("best2.style", "modern"),
                                  ...) {
  rlang::check_dots_empty()
  draw_timeline(object, resolve_style(style))
}

# Probability scale on which 95%, 99%, 99.9% and 99.99% are equally spaced.
rule_scale <- function() {
  ggplot2::scale_y_continuous(
    transform = scales::new_transform(
      "rule",
      transform = function(p) -log10(1 - pmin(p, 1 - 1e-7)),
      inverse = function(x) 1 - 10^(-x)
    ),
    breaks = c(0.9, 0.95, 0.99, 0.999, 0.9999, 0.99999),
    labels = c("90%", "95%", "99%", "99.9%", "99.99%", "99.999%")
  )
}

draw_looks <- function(looks, style) {
  if (identical(attr(looks, "type"), "bayes_factor")) {
    best2_abort(
      c(
        "A Bayes factor plan has one rule at every look, so there is no
         boundary to draw.",
        "i" = "Print the looks or the plan to see the rule."
      ),
      class = "best2_error_unsupported"
    )
  }
  data <- tibble::as_tibble(unclass(looks))
  data$shown <- pmin(data$threshold, 1 - 1e-6)
  alpha <- attr(looks, "alpha")
  sided <- attr(looks, "sided")
  fixed <- if (sided == "two") 1 - alpha / 2 else 1 - alpha
  first <- format_probability(data$threshold[1])
  last <- format_probability(data$threshold[nrow(data)])
  ggplot2::ggplot(data, ggplot2::aes(.data$fraction, .data$shown)) +
    ggplot2::geom_hline(
      yintercept = fixed, linetype = "22",
      color = style$muted
    ) +
    ggplot2::annotate(
      "text",
      x = 0, y = fixed, label = paste0(
        "one look at the end: ", format_probability(fixed)
      ),
      hjust = 0, vjust = 1.5, size = 3.3, color = style$muted
    ) +
    ggplot2::geom_step(
      direction = "vh", color = style$treatment,
      linewidth = 0.9, alpha = 0.5
    ) +
    ggplot2::geom_point(
      shape = 21, size = 3, fill = style$treatment,
      color = style$paper, stroke = 1
    ) +
    rule_scale() +
    ggplot2::scale_x_continuous(
      limits = c(0, 1), labels = function(x) paste0(100 * x, "%")
    ) +
    ggplot2::labs(
      title = paste0(
        "Rules at ", nrow(data), " looks: ", first,
        " at the first, ", last, " at the last"
      ),
      subtitle = wrap_text(paste0(
        "Posterior probability a decision needs at each look (",
        looks_name(attr(looks, "type")), ", ", sided, "-sided, alpha ",
        alpha,
        "). Stricter rules early keep the error rate of the whole ",
        "experiment at alpha."
      )),
      x = "Share of the planned rows",
      y = NULL,
      alt = paste0(
        "Rule at each of ", nrow(data), " looks, from ", first, " to ", last,
        "."
      )
    ) +
    theme_best(style)
}

draw_timeline <- function(status, style) {
  h <- status$history
  h <- h[!is.na(h$median), ]
  if (nrow(h) == 0) {
    best2_abort(
      "No look has an estimate to draw yet.",
      class = "best2_error_unsupported"
    )
  }
  rope <- status$rope
  h$label <- vapply(h$action, action_label, character(1))
  last <- h[nrow(h), ]
  colors <- c(
    continue = style$muted, ship = style$treatment,
    stop_equivalent = style$rope, stop_harm = style$reference,
    stop_undecided = style$ink, retry = style$muted
  )
  ggplot2::ggplot(h, ggplot2::aes(.data$fraction, .data$median)) +
    ggplot2::annotate("rect",
      xmin = -Inf, xmax = Inf, ymin = rope[1],
      ymax = rope[2], fill = style$rope, alpha = 0.18
    ) +
    ggplot2::geom_hline(yintercept = 0, color = style$ink, linewidth = 0.4) +
    ggplot2::geom_line(color = style$muted, linewidth = 0.5) +
    ggplot2::geom_linerange(
      ggplot2::aes(
        ymin = .data$lower, ymax = .data$upper,
        color = .data$action
      ),
      linewidth = 1.4
    ) +
    ggplot2::geom_point(
      ggplot2::aes(fill = .data$action),
      shape = 21, size = 3,
      color = style$paper, stroke = 1
    ) +
    ggplot2::scale_color_manual(values = colors, guide = "none") +
    ggplot2::scale_fill_manual(values = colors, guide = "none") +
    ggplot2::scale_x_continuous(
      limits = c(0, 1), labels = function(x) paste0(100 * x, "%")
    ) +
    ggplot2::labs(
      title = paste0("Look ", last$look, ": ", action_label(last$action)),
      subtitle = wrap_text(paste0(
        "Difference (", status$names$outcome, ") at each look, median and ",
        interval_label(), ". Shaded: the ROPE, ",
        format_limit(rope[1]), " to ",
        format_limit(rope[2]), "."
      )),
      x = "Share of the planned rows",
      y = "Difference",
      alt = paste0(
        "Estimate of the difference at ", nrow(h), " looks. The last look ",
        "gave: ", action_label(last$action), "."
      )
    ) +
    theme_best(style)
}
