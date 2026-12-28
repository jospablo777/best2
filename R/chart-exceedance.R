# Exceedance: probability that the metric is above each value, with points
# at the comparison value and at the upper ROPE limit.

compute_exceedance <- function(ctx) {
  sorted <- sort(ctx$value)
  inner <- stats::quantile(sorted, c(0.001, 0.999), names = FALSE)
  view <- effect_view(ctx, inner + c(-0.1, 0.1) * diff(inner))
  x <- seq(view$limits[1], view$limits[2], length.out = 400)
  # The probability on the side that favours the treatment: above each value
  # when higher is better, below it when lower is better.
  lower <- ctx$better == "lower"
  side <- function(v) {
    below <- findInterval(v, sorted, left.open = TRUE) / length(sorted)
    if (lower) below else 1 - findInterval(v, sorted) / length(sorted)
  }
  limit <- if (lower) ctx$rope[1] else ctx$rope[2]
  marks <- unique(c(ctx$comparison, limit))
  marks <- marks[marks >= view$limits[1] & marks <= view$limits[2]]
  list(
    line = tibble::tibble(x = x, y = side(x)),
    marks = tibble::tibble(x = marks, y = side(marks)),
    view = view,
    word = if (lower) "below" else "above"
  )
}

# The text of each mark. Two marks at the same height, such as two that pass
# 99%, share the text of the first one: side by side they cover each other.
exceedance_texts <- function(marks, word) {
  percent <- format_percent(marks$y)
  value <- format_limit(marks$x)
  text <- paste(percent, word, value)
  same <- nrow(marks) == 2 && percent[1] == percent[2] &&
    abs(diff(marks$y)) < 0.01
  if (!same) {
    return(text)
  }
  first <- which.min(marks$x)
  text[first] <- paste(
    percent[1], word, paste(value[order(marks$x)], collapse = " and ")
  )
  text[-first] <- ""
  text
}

# Where the label of each mark goes. A falling curve leaves room at its upper
# right, so labels sit to the right of their point, above it, or below it
# where the line is flat near 100%. A rising curve leaves room at its upper
# left and its lower right: the left mark takes the first and the right mark
# the second, unless the text would not fit there. `width` is the width of
# the figure in inches.
exceedance_labels <- function(marks, rising, limits, width = chart_width) {
  span <- diff(limits)
  marks <- marks[order(marks$x), ]
  if (!rising) {
    marks$hjust <- ifelse(marks$x > limits[2] - 0.3 * span, 1.1, -0.1)
    marks$vjust <- ifelse(marks$y > 0.9, 1.6, -0.6)
    # Two marks at similar heights: the right one is lower, so its label is
    # the lower one when both hang below the line, and they swap when both
    # sit above it.
    if (nrow(marks) == 2 && abs(diff(marks$y)) < 0.12) {
      marks$vjust <- if (any(marks$y > 0.9)) c(1.6, 3.2) else c(-2.2, -0.6)
    }
    return(marks)
  }
  # About 0.075 inches per character, in a panel 0.6 inches narrower than the
  # figure. Labels that don't fit beside their point in one line take two.
  share <- function(label) {
    lines <- strsplit(label, "\n", fixed = TRUE)
    longest <- vapply(lines, function(l) max(nchar(l)), numeric(1))
    longest * 0.075 / (width - 0.6)
  }
  left <- if (nrow(marks) == 2) c(TRUE, FALSE) else FALSE
  room <- ifelse(left, marks$x - limits[1], limits[2] - marks$x) / span
  tight <- room < share(marks$label)
  marks$label[tight] <- sub(" ", "\n", marks$label[tight], fixed = TRUE)
  left <- ifelse(room < share(marks$label), !left, left)
  marks$hjust <- ifelse(left, 1.12, -0.1)
  marks$vjust <- ifelse(left, 0.4, 1.4)
  if (nrow(marks) == 2 && left[1] == left[2]) {
    marks$vjust[2] <- 3.4
  }
  marks
}

# Moves the labels that meet the curve, the border of the panel or each other.
# A label that is free stays where exceedance_labels() put it. The size of the
# device is unknown here, so a place counts as free when it is so in panels up
# to 1.3 times as wide and twice as high as the expected one, in inches.
clear_labels <- function(marks, line, limits, comparison, width,
                         height = 1.7) {
  places <- expand.grid(
    hjust = c(-0.1, 1.1, 0.5), vjust = c(-0.6, 1.6, -1.6, 2.6, -2.8, 3.8)
  )
  panels <- expand.grid(w = c(1, 1.3) * width - 0.6, h = c(1, 2) * height)
  span <- diff(limits)
  # The axes go 5% beyond their limits.
  across <- function(x) (x - limits[1] + 0.05 * span) / (1.1 * span)
  up <- function(y) (y + 0.0525) / 1.155
  taken <- list()
  # Problems of a label in one panel. The line of no difference counts little.
  problems <- function(label, i, hjust, vjust, w, h) {
    lines <- strsplit(label, "\n", fixed = TRUE)[[1]]
    wide <- 0.07 * max(nchar(lines))
    high <- 0.15 * length(lines)
    left <- across(marks$x[i]) * w - hjust * wide
    bottom <- up(marks$y[i]) * h - vjust * high
    meets <- function(x, y) {
      beside <- x > left - 0.03 & x < left + wide + 0.03
      any(beside & y > bottom - 0.02 & y < bottom + high + 0.02)
    }
    covers <- function(b) {
      left < b[2] && b[1] < left + wide && bottom < b[4] && b[3] < bottom + high
    }
    zero <- across(comparison) * w
    list(
      count = meets(across(line$x) * w, up(line$y) * h) +
        meets(across(marks$x[-i]) * w, up(marks$y[-i]) * h) +
        (left < 0 || left + wide > w || bottom < 0 || bottom + high > h) +
        any(vapply(taken, function(b) covers(b[[paste(w, h)]]), logical(1))) +
        0.1 * (zero > left && zero < left + wide),
      box = c(left, left + wide, bottom, bottom + high)
    )
  }
  for (i in seq_len(nrow(marks))) {
    one_line <- sub("\n", " ", marks$label[i], fixed = TRUE)
    options <- rbind(
      data.frame(marks[i, c("label", "hjust", "vjust")]),
      data.frame(label = one_line, places),
      data.frame(label = sub(" ", "\n", one_line, fixed = TRUE), places)
    )
    found <- lapply(seq_len(nrow(options)), function(o) {
      lapply(seq_len(nrow(panels)), function(p) {
        problems(
          options$label[o], i, options$hjust[o], options$vjust[o],
          panels$w[p], panels$h[p]
        )
      })
    })
    counts <- vapply(found, function(f) {
      sum(vapply(f, `[[`, numeric(1), "count"))
    }, numeric(1))
    best <- if (counts[1] < 1) 1 else which.min(counts)
    marks[i, c("label", "hjust", "vjust")] <- options[best, ]
    taken[[i]] <- stats::setNames(
      lapply(found[[best]], `[[`, "box"), paste(panels$w, panels$h)
    )
  }
  marks
}

draw_exceedance <- function(ctx) {
  data <- compute_exceedance(ctx)
  style <- ctx$style
  if (style$preset == "kruschke") {
    line_color <- "skyblue4"
  } else {
    line_color <- style$treatment
  }
  marks <- data$marks
  marks$label <- exceedance_texts(marks, data$word)
  width <- ctx$figure_width %||% style$width %||% chart_width
  marks <- exceedance_labels(
    marks,
    rising = data$word == "below", limits = data$view$limits, width = width
  )
  marks <- clear_labels(
    marks, data$line, data$view$limits, ctx$comparison, width,
    height = ctx$panel_height %||% 1.7
  )
  plot <- ggplot2::ggplot(data$line, ggplot2::aes(.data$x, .data$y))
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = ctx$rope[1], xmax = ctx$rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot <- plot +
    ggplot2::geom_vline(
      xintercept = ctx$comparison, color = style$ink,
      linewidth = 0.4
    ) +
    ggplot2::geom_line(color = line_color, linewidth = 1.1) +
    ggplot2::geom_point(
      data = marks, shape = 21, size = 3, fill = line_color,
      color = style$paper, stroke = 1
    ) +
    ggplot2::geom_text(
      data = marks,
      ggplot2::aes(
        label = .data$label, vjust = .data$vjust,
        hjust = .data$hjust
      ),
      size = 3.5, color = style$ink, lineheight = 0.95
    ) +
    ggplot2::scale_y_continuous(
      breaks = seq(0, 1, 0.25), labels = function(v) paste0(100 * v, "%"),
      limits = c(0, 1.05)
    ) +
    ggplot2::coord_cartesian(xlim = data$view$limits) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = paste(
        "Probability that the difference is", data$word,
        "each value"
      ),
      subtitle = wrap_text(paste0(
        chart_title(ctx), ". Read the line at the ",
        "smallest difference that matters. ", reference_marks(ctx)
      )),
      x = ctx$axis_label,
      y = NULL,
      alt = alt_text(ctx, "Exceedance curve of the posterior")
    )
  if (style$preset == "kruschke") {
    plot + theme_kruschke(style) +
      ggplot2::theme(
        axis.text.y = ggplot2::element_text(),
        axis.line.y = ggplot2::element_line()
      )
  } else {
    plot + theme_best(style)
  }
}
