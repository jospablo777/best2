#' Chart style
#'
#' Colours, type and number format of the charts. The first argument is a
#' preset; named arguments change parts of it. Set a style for one chart with
#' `autoplot(fit, style = )`, or for the session with
#' `options(best2.style = best_style("kruschke"))`.
#'
#' The modern colours of treatment and reference keep a contrast of at least
#' 3:1 with the background and stay distinct under simulated protanopia,
#' deuteranopia and tritanopia, on light and dark backgrounds.
#'
#' @param preset `"modern"` or `"kruschke"`, the style of Kruschke (2013).
#' @param mode `"light"` or `"dark"` background, for the modern preset.
#' @param color_reference,color_treatment Colours of the arms, and of the zones
#'   that favour each of them.
#' @param color_rope Colour of values too small to matter.
#' @param base_size Base font size in points.
#' @param base_family Font family. `""` uses the system sans-serif font.
#' @returns An object of class `best2_style`.
#' @family charts
#' @export
#' @examples
#' best_style()
#' best_style("modern", mode = "dark")
#' best_style(color_treatment = "#6a3fb5", base_size = 14)
best_style <- function(preset = c("modern", "kruschke"),
                       mode = c("light", "dark"),
                       color_reference = NULL,
                       color_treatment = NULL,
                       color_rope = NULL,
                       base_size = NULL,
                       base_family = "") {
  preset <- rlang::arg_match(preset)
  mode <- rlang::arg_match(mode)
  tokens <- style_tokens(preset, mode)
  tokens$reference <- color_reference %||% tokens$reference
  tokens$treatment <- color_treatment %||% tokens$treatment
  tokens$rope <- color_rope %||% tokens$rope
  tokens$base_size <- base_size %||% tokens$base_size
  tokens$base_family <- base_family
  for (name in c("reference", "treatment", "rope")) {
    check_color(tokens[[name]], paste0("color_", name))
  }
  check_number(tokens$base_size, "base_size", min = 0)
  structure(
    c(list(preset = preset, mode = mode), tokens),
    class = "best2_style"
  )
}

# Colour tokens of the two style presets.
style_tokens <- function(preset, mode) {
  if (preset == "kruschke") {
    return(list(
      reference = "skyblue", treatment = "skyblue", rope = "darkred",
      band = "#ffffff", ink = "#000000", muted = "#333333",
      paper = "#ffffff", grid = NA, base_size = 11
    ))
  }
  if (mode == "dark") {
    return(list(
      reference = "#e8743a", treatment = "#4a97f0", rope = "#8f8e88",
      band = "#2c2c2a", ink = "#f2f1ed", muted = "#b4b3ad",
      paper = "#1a1a19", grid = "#2a2a28", base_size = 12
    ))
  }
  list(
    reference = "#d9601a", treatment = "#257de0", rope = "#8f8e88",
    band = "#e9e8e4", ink = "#1f1f1f", muted = "#6b6b68",
    paper = "#ffffff", grid = "#efeeea", base_size = 12
  )
}

check_color <- function(x, name, call = rlang::caller_env()) {
  ok <- is.character(x) && length(x) == 1 &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
  if (!ok) {
    best2_abort(
      "{.arg {name}} must be one colour, a name or a hex code like
       {.val #257de0}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

#' @export
print.best2_style <- function(x, ...) {
  cat("<best2_style> ", x$preset, if (x$preset == "modern") {
    paste0(" (", x$mode, ")")
  }, "\n", sep = "")
  cat("  reference: ", x$reference, ", treatment: ", x$treatment,
    ", too small to matter: ", x$rope, "\n",
    sep = ""
  )
  cat("  base size: ", x$base_size, "\n", sep = "")
  invisible(x)
}

# A style from a preset name, a style object or the session option.
resolve_style <- function(style, call = rlang::caller_env()) {
  if (inherits(style, "best2_style")) {
    return(style)
  }
  is_preset <- is.character(style) && length(style) == 1 &&
    style %in% c("modern", "kruschke")
  if (is_preset) {
    return(best_style(style))
  }
  best2_abort(
    c(
      "{.arg style} must be {.val modern}, {.val kruschke} or made with
       {.fn best_style}.",
      "x" = "You supplied {.obj_type_friendly {style}}."
    ),
    class = "best2_error_bad_argument",
    call = call
  )
}

theme_best <- function(style) {
  ggplot2::theme_minimal(
    base_size = style$base_size,
    base_family = style$base_family
  ) +
    ggplot2::theme(
      text = ggplot2::element_text(color = style$ink),
      axis.text = ggplot2::element_text(color = style$muted),
      axis.title = ggplot2::element_text(
        color = style$muted,
        size = ggplot2::rel(0.9)
      ),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(
        color = style$grid,
        linewidth = 0.4
      ),
      plot.title = ggplot2::element_text(
        face = "bold",
        size = ggplot2::rel(1.1)
      ),
      plot.subtitle = ggplot2::element_text(
        color = style$muted,
        size = ggplot2::rel(0.95)
      ),
      plot.caption = ggplot2::element_text(
        color = style$muted,
        size = ggplot2::rel(0.8),
        hjust = 0
      ),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.background = ggplot2::element_rect(
        fill = style$paper,
        color = NA
      ),
      panel.background = ggplot2::element_rect(
        fill = style$paper,
        color = NA
      ),
      plot.margin = ggplot2::margin(12, 14, 8, 12),
      legend.position = "none"
    )
}

theme_kruschke <- function(style) {
  ggplot2::theme_classic(
    base_size = style$base_size,
    base_family = style$base_family
  ) +
    ggplot2::theme(
      axis.line.y = ggplot2::element_blank(),
      axis.text.y = ggplot2::element_blank(),
      axis.ticks.y = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(
        face = "bold", hjust = 0.5,
        size = ggplot2::rel(1)
      ),
      plot.margin = ggplot2::margin(8, 12, 6, 12)
    )
}
