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
#' @references
#' Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., & Stevens,
#' N. T. (2024). Statistical challenges in online controlled experiments: A
#' review of A/B testing methodology. *The American Statistician, 78*(2),
#' 135-149. \doi{10.1080/00031305.2023.2257237}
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
    labels = c("90%", "95%", "99%", "99.9%", "99.99%", "99.999%"),
    # Room under the lowest rule for the label of a single look.
    expand = ggplot2::expansion(c(0.12, 0.05))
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

# One row per look and mass, for nested intervals. Statuses saved before
# the 50% and 80% intervals were kept have the 95% one only.
timeline_bands <- function(h) {
  masses <- list(
    `0.5` = c("lower50", "upper50"),
    `0.8` = c("lower80", "upper80"), `0.95` = c("lower", "upper")
  )
  rows <- lapply(names(masses), function(m) {
    cols <- masses[[m]]
    if (!all(cols %in% names(h))) {
      return(NULL)
    }
    out <- data.frame(
      fraction = h$fraction, action = h$action,
      lower = h[[cols[1]]], upper = h[[cols[2]]], mass = m
    )
    out[!is.na(out$lower), ]
  })
  out <- do.call(rbind, rows)
  out$mass <- factor(out$mass, levels = c("0.5", "0.8", "0.95"))
  out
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
      data = timeline_bands(h),
      ggplot2::aes(
        x = .data$fraction, ymin = .data$lower, ymax = .data$upper,
        color = .data$action, linewidth = .data$mass
      ),
      inherit.aes = FALSE
    ) +
    ggplot2::scale_linewidth_manual(
      name = if (interval_type() == "hdi") {
        "Highest density intervals (HDI):"
      } else {
        "Equal-tailed intervals (ETI):"
      },
      values = c(`0.5` = 4.2, `0.8` = 2.2, `0.95` = 0.8),
      labels = c(`0.5` = "50%", `0.8` = "80%", `0.95` = "95%"),
      guide = ggplot2::guide_legend(override.aes = list(color = style$ink))
    ) +
    ggplot2::geom_point(
      ggplot2::aes(fill = .data$action),
      shape = 21, size = 3,
      color = style$paper, stroke = 1
    ) +
    # The action of each look in words, so it doesn't rest on colour.
    ggplot2::geom_text(
      ggplot2::aes(y = .data$upper, label = .data$label),
      vjust = -0.7, size = 3, color = style$muted
    ) +
    ggplot2::scale_color_manual(values = colors, guide = "none") +
    ggplot2::scale_fill_manual(values = colors, guide = "none") +
    ggplot2::scale_x_continuous(
      limits = c(0, 1), labels = function(x) paste0(100 * x, "%")
    ) +
    ggplot2::labs(
      title = paste0("Look ", last$look, ": ", action_label(last$action)),
      subtitle = wrap_text(paste0(
        "Difference (", status$names$outcome, ") at each look: median ",
        "(circle) and nested 50%, 80% and 95% intervals, thicker for the ",
        "inner ones, coloured by the action taken. Shaded: the ROPE, ",
        format_limit(rope[1]), " to ",
        format_limit(rope[2]), ".",
        if (!is.null(status$arms)) {
          paste0(" At each look, the leading treatment; now ", status$arm, ".")
        }
      )),
      x = "Share of the planned rows",
      y = "Difference",
      alt = paste0(
        "Estimate of the difference at ", nrow(h), " looks. The last look ",
        "gave: ", action_label(last$action), "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      legend.position = "bottom",
      legend.justification = "left",
      legend.title = ggplot2::element_text(
        color = style$muted, size = ggplot2::rel(0.85)
      ),
      legend.text = ggplot2::element_text(
        color = style$muted, size = ggplot2::rel(0.85)
      ),
      legend.key.width = ggplot2::unit(22, "pt"),
      legend.margin = ggplot2::margin(0, 0, 0, 0)
    )
}
