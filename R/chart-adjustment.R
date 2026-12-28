# Adjustment: from the raw difference to the adjusted one, one step per
# covariate. Adding covariates one at a time makes each step depend on the
# order; here every step uses the slopes of the full model, so the order does
# not matter (Gelbach, 2016).

compute_adjustment <- function(ctx) {
  fit <- ctx$fit
  raw <- fit$unadjusted[[ctx$contrast]]
  parts <- adjustment_parts(fit, ctx$contrast)
  parts <- parts[order(abs(parts$change), decreasing = TRUE), ]
  if (nrow(parts) > 8) {
    rest <- parts[-(1:7), ]
    parts <- dplyr::bind_rows(parts[1:7, ], tibble::tibble(
      covariate = paste(nrow(rest), "others"), change = sum(rest$change)
    ))
  }
  start <- stats::median(raw)
  # Raw and adjusted models weigh the tails in their own way, so the steps
  # leave a small remainder.
  left <- ctx$median - start - sum(parts$change)
  if (abs(left) > 0.02 * diff(ctx$limits)) {
    parts <- dplyr::bind_rows(
      parts, tibble::tibble(covariate = "weight of outliers", change = left)
    )
  }
  ends <- start + cumsum(parts$change)
  parts$from <- c(start, utils::head(ends, -1))
  parts$to <- ends
  parts$row <- nrow(parts) + 1 - seq_len(nrow(parts))
  limits <- posterior_interval(raw)
  points <- tibble::tibble(
    label = c("Without covariates", "With covariates"),
    row = c(nrow(parts) + 1, 0), median = c(start, ctx$median),
    lower = c(limits[1], ctx$limits[1]), upper = c(limits[2], ctx$limits[2])
  )
  list(parts = parts, points = points)
}

draw_adjustment <- function(ctx) {
  fit <- ctx$fit
  if (is.null(fit$unadjusted) || is.null(fit$covariates$arm_means)) {
    best2_abort(
      c(
        "Chart {.val adjustment} needs a fit with covariates on the scale of
         the outcome.",
        "i" = if (length(fit$names$covariates) == 0) {
          "Give {.arg covariates} to {.fn best_fit}."
        } else {
          "The {fit$family} model adjusts on the log scale, where the steps
           don't add up to a difference in means."
        }
      ),
      class = "best2_error_unsupported"
    )
  }
  data <- compute_adjustment(ctx)
  style <- ctx$style
  parts <- data$parts
  points <- data$points
  narrower <- 1 - diff(ctx$limits) / (points$upper[1] - points$lower[1])
  favour <- if (identical(ctx$better, "lower")) {
    parts$change < 0
  } else {
    parts$change > 0
  }
  parts$label <- format_signed(parts$change, ctx$digits)
  edge <- pmax(parts$from, parts$to)
  span <- diff(range(points$lower, points$upper, 0))
  title <- paste0(
    "Adjustment moves the estimate from ",
    format_number(points$median[1], ctx$digits), " to ",
    format_number(points$median[2], ctx$digits)
  )
  plot <- ggplot2::ggplot(parts)
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate("rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot +
    ggplot2::geom_vline(
      xintercept = 0, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_rect(
      ggplot2::aes(
        xmin = pmin(.data$from, .data$to), xmax = pmax(.data$from, .data$to),
        ymin = .data$row - 0.28, ymax = .data$row + 0.28
      ),
      fill = ifelse(favour, style$treatment, style$reference)
    ) +
    # A thread from the end of each step to the next one.
    ggplot2::geom_segment(
      ggplot2::aes(
        x = .data$to, xend = .data$to, y = .data$row - 0.28,
        yend = .data$row - 0.72
      ),
      color = style$muted, linewidth = 0.4
    ) +
    ggplot2::geom_text(
      ggplot2::aes(edge + 0.015 * span, .data$row, label = .data$label),
      hjust = 0, size = 3.5, color = style$ink
    ) +
    ggplot2::geom_segment(
      data = points,
      ggplot2::aes(
        x = .data$lower, xend = .data$upper, y = .data$row, yend = .data$row
      ),
      color = style$ink, linewidth = 1.1
    ) +
    ggplot2::geom_point(
      data = points, ggplot2::aes(.data$median, .data$row),
      shape = 21, size = 3.2, stroke = 1, fill = style$paper,
      color = style$ink
    ) +
    ggplot2::scale_y_continuous(
      breaks = c(points$row, parts$row),
      labels = c(points$label, parts$covariate)
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Bars: what each covariate adds to or takes from the difference ",
        "because the arms were not equal in it. Circles: median without and ",
        "with covariates; line: 95% ", interval_label(long = TRUE), ", ",
        if (narrower > 0) {
          paste0(format_percent(narrower), " narrower after the adjustment.")
        } else {
          "no narrower after the adjustment."
        }
      )),
      x = paste0("Difference in ", ctx$outcome), y = NULL,
      alt = paste0(title, ", in ", nrow(parts), " steps.")
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_text(color = style$ink)
    )
}

format_signed <- function(x, digits) {
  paste0(ifelse(x > 0, "+", ""), format_number(x, digits))
}

# References ----------------------------------------------------------------
#
# Gelbach, J. B. (2016). When do covariates matter? And which ones, and how
# much? Journal of Labor Economics, 34(2), 509-543.
# https://doi.org/10.1086/683668
