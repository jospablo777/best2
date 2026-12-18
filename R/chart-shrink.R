# Charts of shrinkage across experiments (Azevedo et al., 2019, Fig. 1).

#' Plot shrunken estimates
#'
#' `"forest"` lists the experiments, sorted by their shrunken estimate, with
#' the raw estimate and its 95% interval next to the shrunken one. Raw
#' estimates far from the typical effect move most when they are noisy.
#' `"shrinkage"` plots the shrunken estimate against the raw one: points
#' below the diagonal on the right are winners whose raw estimate was partly
#' luck. The dashed line marks the cost of a launch.
#'
#' @param object A result of [best_shrink()].
#' @param type `"forest"` or `"shrinkage"`.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_shrink <- function(object,
                                  type = c("forest", "shrinkage"),
                                  style = getOption("best2.style", "modern"),
                                  ...) {
  rlang::check_dots_empty()
  type <- rlang::arg_match(type)
  style <- resolve_style(style)
  if (type == "forest") {
    draw_forest(object, style)
  } else {
    draw_shrinkage(object, style)
  }
}

draw_forest <- function(shrink, style) {
  e <- shrink$experiments
  e <- e[order(e$mean), ]
  e$label <- factor(e$label, levels = e$label)
  z <- stats::qnorm(0.975)
  n_launch <- sum(e$launch)
  ggplot2::ggplot(e, ggplot2::aes(y = .data$label)) +
    ggplot2::geom_vline(xintercept = shrink$cost, linetype = "22",
                        color = style$muted) +
    ggplot2::geom_linerange(
      ggplot2::aes(xmin = .data$estimate - z * .data$std.error,
                   xmax = .data$estimate + z * .data$std.error),
      color = style$muted, linewidth = 0.4,
      position = ggplot2::position_nudge(y = 0.2)
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$estimate), shape = 1,
                        size = 1.6, color = style$muted,
                        position = ggplot2::position_nudge(y = 0.2)) +
    ggplot2::geom_linerange(
      ggplot2::aes(xmin = .data$lower, xmax = .data$upper,
                   color = .data$launch),
      linewidth = 1
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$mean, fill = .data$launch),
                        shape = 21, size = 2.2, color = style$paper) +
    ggplot2::scale_color_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::scale_fill_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::labs(
      title = paste0(n_launch, " of ", nrow(e),
                     " experiments clear the launch cost"),
      subtitle = wrap_text(paste0(
        "Shrunken estimate and 95% interval (solid; coloured when it ",
        "clears the cost of ", format_limit(shrink$cost), ") with the raw ",
        "estimate and its interval above it (grey)."
      )),
      x = "Effect",
      y = NULL,
      alt = paste0(
        "Raw and shrunken estimates of ", nrow(e), " experiments; ",
        n_launch, " clear the launch cost of ", format_limit(shrink$cost),
        "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      axis.text.y = if (nrow(e) > 40) {
        ggplot2::element_blank()
      } else {
        ggplot2::element_text(color = style$muted)
      }
    )
}

draw_shrinkage <- function(shrink, style) {
  e <- shrink$experiments
  d <- shrink$distribution
  limits <- range(e$estimate, e$mean)
  ggplot2::ggplot(e, ggplot2::aes(.data$estimate, .data$mean)) +
    ggplot2::geom_abline(slope = 1, intercept = 0, color = style$muted,
                         linetype = "22") +
    ggplot2::geom_hline(yintercept = shrink$cost, color = style$muted,
                        linewidth = 0.4) +
    ggplot2::geom_hline(yintercept = d$median[1], color = style$rope,
                        linewidth = 0.8) +
    ggplot2::geom_point(ggplot2::aes(fill = .data$launch), shape = 21,
                        size = 2.4, color = style$paper, stroke = 0.6) +
    ggplot2::scale_fill_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::coord_cartesian(xlim = limits, ylim = limits) +
    ggplot2::labs(
      title = "Raw estimates pulled toward the typical effect",
      subtitle = wrap_text(paste0(
        "Shrunken against raw estimate. Dashed: no shrinkage. Thick line: ",
        "the typical effect, ", signif(d$median[1], 2), ". Thin line: the ",
        "launch cost, ", format_limit(shrink$cost), "."
      )),
      x = "Raw estimate",
      y = "Shrunken estimate",
      alt = paste0(
        "Shrunken against raw estimates of ", nrow(e), " experiments."
      )
    ) +
    theme_best(style)
}
