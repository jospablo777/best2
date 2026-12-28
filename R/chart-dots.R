# Dots: quantile dotplot of the posterior (Kay et al., 2016). Each dot is an
# equally likely outcome. Bins start at a ROPE limit, so a column never mixes
# zones, and the title counts the dots that favour the treatment.

compute_dots <- function(ctx) {
  n <- ctx$dots
  values <- stats::quantile(ctx$value, (seq_len(n) - 0.5) / n, names = FALSE)
  anchor <- if (is.null(ctx$rope)) ctx$comparison else ctx$rope[2]
  # Bin width: the range split into about 2 * sqrt(n) columns, adjusted so
  # the ROPE width is a whole number of bins and both limits are edges.
  width <- diff(range(values)) / max(6, round(2 * sqrt(n)))
  if (!is.null(ctx$rope) && width > 0) {
    rope_width <- diff(ctx$rope)
    width <- rope_width / max(1, round(rope_width / width))
  }
  if (width <= 0) {
    width <- 1
  }
  bin <- floor((values - anchor) / width)
  dots <- tibble::tibble(
    value = values,
    x = anchor + (bin + 0.5) * width,
    zone = zone_of(anchor + (bin + 0.5) * width, ctx),
    bin = bin
  )
  dots$y <- stats::ave(dots$value, dots$bin, FUN = seq_along) - 0.5
  list(dots = dots, width = width)
}

draw_dots <- function(ctx) {
  data <- compute_dots(ctx)
  dots <- data$dots
  style <- ctx$style
  colors <- zone_colors(ctx)
  n <- ctx$dots
  favour <- if (ctx$better == "higher") "higher" else "lower"
  n_favour <- sum(dots$zone == favour)
  max_height <- max(dots$y) + 0.5
  limits <- range(
    dots$x - data$width, dots$x + data$width, ctx$comparison,
    ctx$rope
  )
  title <- if (n_favour == n) {
    paste0("All ", n, " dots favour ", ctx$treatment)
  } else {
    paste0(
      n_favour, " of ", n, " dots: ", ctx$treatment, " ",
      zone_text(ctx, favour)
    )
  }
  # Dot size from the panel: rows of the tallest column fill about 85% of it.
  # On a narrow chart neighbouring columns limit it too: the panel is the width
  # of the figure less about half an inch, in mm.
  size <- min(9, 60 / max(max_height, 6))
  if (!is.null(style$width)) {
    columns <- diff(limits) / data$width
    size <- min(size, 25.4 * (style$width - 0.5) / columns)
  }
  plot <- ggplot2::ggplot(dots, ggplot2::aes(.data$x, .data$y))
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot +
    ggplot2::geom_vline(
      xintercept = ctx$comparison, color = style$ink,
      linewidth = 0.4
    ) +
    (if (!is.null(ctx$rope)) {
      ggplot2::annotate(
        "text",
        x = ctx$rope[1] + 0.02 * diff(limits),
        y = max(max_height * 1.15, 4) * 0.97,
        label = if (isTRUE(style$width < 5)) {
          "too small\nto matter"
        } else {
          "too small to matter"
        },
        vjust = 1, hjust = 0, size = 3.3, lineheight = 0.95,
        color = style$muted
      )
    }) +
    ggplot2::geom_point(
      ggplot2::aes(fill = .data$zone),
      shape = 21, size = size, color = style$paper, stroke = 0.6
    ) +
    ggplot2::scale_fill_manual(values = colors) +
    ggplot2::scale_y_continuous(
      breaks = NULL, limits = c(0, max(max_height * 1.15, 4)),
      expand = ggplot2::expansion(0)
    ) +
    ggplot2::coord_cartesian(xlim = limits) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Each dot is a ", 100 / n, "% chance. ", chart_title(ctx), ". ",
        reference_marks(ctx)
      )),
      x = ctx$axis_label,
      y = NULL,
      alt = paste0(
        "Quantile dotplot with ", n, " dots. ", title, ". ",
        alt_text(ctx, "Posterior of the difference")
      )
    ) +
    theme_best(style) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
}

# References ----------------------------------------------------------------
#
# Kay, M., Kola, T., Hullman, J. R., & Munson, S. A. (2016). When (ish) is my
# bus? CHI '16, 5092-5103. https://doi.org/10.1145/2858036.2858558
