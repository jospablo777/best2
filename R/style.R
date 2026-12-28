#' Chart style
#'
#' Colours, type and number format of the charts. The first argument is a
#' preset; named arguments change parts of it. Set a style for one chart with
#' `autoplot(fit, style = )`, or for the session with
#' `options(best2.style = best_style("kruschke"))`.
#'
#' The modern preset uses the same colours for the arms in light and dark
#' mode, so an arm keeps its colour wherever the chart is shown. Both keep a
#' contrast of at least 3:1 with a white page and with a near-black one
#' (#0d1117), and stay distinct under simulated protanopia, deuteranopia and
#' tritanopia (OKLab distance above 26 on both). Text, axes and grid take
#' their own colours in each mode, since no grey reads well on both.
#'
#' With `background = "transparent"` the chart has no background of its own
#' and takes the colour of the page it is placed on. Save it with
#' `ggplot2::ggsave(bg = "transparent")` to a format with transparency, such
#' as PNG or SVG, and pick the `mode` that matches the page.
#'
#' @param preset `"modern"` or `"kruschke"`, the style of Kruschke (2013).
#' @param mode `"light"` or `"dark"` background, for the modern preset.
#' @param color_reference,color_treatment Colours of the arms, and of the zones
#'   that favour each of them.
#' @param color_rope Colour of values too small to matter.
#' @param background `"paper"` (default) fills the chart with the colour of
#'   the mode; `"transparent"` leaves it empty.
#' @param base_size Base font size in points.
#' @param width Width the chart will have, in inches, for charts narrower
#'   than the 7 inches the text is laid out for, such as `3.5` for one column
#'   of a paper or a phone. Titles and subtitles then wrap to that width,
#'   measured in the chart's font, and `base_size` and the labels shrink
#'   with it. `NULL` (the default) keeps the layout for 7 inches.
#' @param base_family Font family. `NULL` (the default) takes
#'   `getOption("best2.font")` when set, or else the first installed of Inter,
#'   IBM Plex Sans, Source Sans 3, Roboto, Avenir Next, Segoe UI, Helvetica
#'   Neue, Noto Sans and Arial. `""` uses the device's sans-serif font.
#'
#'   A named family is also registered for the PDF and PostScript devices,
#'   which draw it with the metrics of Helvetica; on screen and in PNG, SVG and
#'   Cairo files the font itself is used.
#'
#'   An SVG file names the font without containing it, so on a computer
#'   without that font the text falls back to the viewer's default, often
#'   Times. To share an SVG, choose a font every reader has, such as
#'   `"Arial"`, or save a PNG.
#' @section Quarto pages with two themes:
#' A chart takes its colors when it is made, so a page that changes between
#' light and dark needs two. With the chunk option `renderings: [light, dark]`
#' (Quarto 1.7 or later) a chunk gives both, in that order, and the page shows
#' the one of its theme. The last example has the loop.
#' @returns An object of class `best2_style`.
#' @references
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#' @family charts
#' @export
#' @examples
#' best_style()
#' best_style("modern", mode = "dark")
#' best_style("modern", mode = "dark", background = "transparent")
#'
#' # For one column of a paper, saved at 3.5 x 2.5 inches
#' best_style(width = 3.5)
#' best_style(color_treatment = "#6a3fb5", base_size = 14)
#'
#' # In a Quarto page with a light and a dark theme, this loop in a chunk with
#' # the option `#| renderings: [light, dark]` gives each theme its chart. The
#' # texts follow the colors: "Black line" is "White line" in the dark one.
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, seed = 1)
#' for (mode in c("light", "dark")) {
#'   print(autoplot(fit, style = best_style(mode = mode)))
#' }
#' }
best_style <- function(preset = c("modern", "kruschke"),
                       mode = c("light", "dark"),
                       color_reference = NULL,
                       color_treatment = NULL,
                       color_rope = NULL,
                       background = c("paper", "transparent"),
                       base_size = NULL,
                       base_family = NULL,
                       width = NULL) {
  preset <- rlang::arg_match(preset)
  mode <- rlang::arg_match(mode)
  background <- rlang::arg_match(background)
  tokens <- style_tokens(preset, mode)
  tokens$background <- if (background == "transparent") {
    "transparent"
  } else {
    tokens$paper
  }
  tokens$reference <- color_reference %||% tokens$reference
  tokens$treatment <- color_treatment %||% tokens$treatment
  tokens$rope <- color_rope %||% tokens$rope
  if (!is.null(width)) {
    check_number(width, "width", min = 1)
  }
  # Text shrinks with the square root of the width, which keeps it readable
  # where a proportional size would not be: 8.5 points at 3.5 inches.
  shrink <- min(1, sqrt((width %||% chart_width) / chart_width))
  tokens$text_scale <- shrink
  tokens$width <- width
  tokens$base_size <- base_size %||% (tokens$base_size * shrink)
  tokens$base_family <- resolve_font(base_family)
  for (name in c("reference", "treatment", "rope")) {
    check_color(tokens[[name]], paste0("color_", name))
  }
  check_number(tokens$base_size, "base_size", min = 0)
  structure(
    c(list(preset = preset, mode = mode), tokens),
    class = "best2_style"
  )
}

# Fonts -----------------------------------------------------------------------

# Sans-serif families drawn for screens, in order of preference. Each has
# tabular figures, so numbers in labels line up.
modern_fonts <- c(
  "Inter", "IBM Plex Sans", "Source Sans 3", "Roboto", "Avenir Next",
  "Segoe UI", "Helvetica Neue", "Noto Sans", "Arial"
)

font_cache <- new.env(parent = emptyenv())

resolve_font <- function(family) {
  family <- family %||% getOption("best2.font") %||% default_font()
  if (!is.character(family) || length(family) != 1 || is.na(family)) {
    best2_abort(
      "{.arg base_family} must be one font family name, or {.code \"\"}.",
      class = "best2_error_bad_argument"
    )
  }
  register_font(family)
  family
}

# The first installed family of `modern_fonts`, looked up once per session.
default_font <- function() {
  if (is.null(font_cache$default)) {
    installed <- tryCatch(
      unique(systemfonts::system_fonts()$family),
      error = function(e) character()
    )
    found <- modern_fonts[modern_fonts %in% installed]
    font_cache$default <- if (length(found) > 0) found[[1]] else ""
  }
  font_cache$default
}

# The PDF and PostScript devices only draw families in their own databases,
# and stop with "invalid font type" otherwise. A family is added there with
# the metrics of Helvetica, and to the Windows database on Windows. Families
# already known are left as they are.
register_font <- function(family) {
  if (!nzchar(family) || family %in% names(grDevices::pdfFonts())) {
    return(invisible())
  }
  helvetica <- stats::setNames(grDevices::pdfFonts("Helvetica"), family)
  do.call(grDevices::pdfFonts, helvetica)
  if (!family %in% names(grDevices::postscriptFonts())) {
    do.call(grDevices::postscriptFonts, helvetica)
  }
  # postscript() embeds only the families listed when the device opens.
  fonts <- grDevices::ps.options()$fonts
  if (!family %in% fonts) {
    grDevices::ps.options(fonts = c(fonts, family))
  }
  on_windows <- .Platform$OS.type == "windows"
  if (on_windows && !family %in% names(grDevices::windowsFonts())) {
    windows <- stats::setNames(list(grDevices::windowsFont(family)), family)
    do.call(grDevices::windowsFonts, windows)
  }
  invisible()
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
  # One pair of arm colours for both modes, checked against a white and a
  # near-black (#0d1117) page: contrast of at least 3:1 and OKLab distances
  # above 26 under simulated colour blindness.
  if (mode == "dark") {
    return(list(
      reference = "#e06c2c", treatment = "#3b8ae8", rope = "#8f8e88",
      band = "#262a30", ink = "#f2f1ed", muted = "#b4b3ad",
      paper = "#16181c", grid = "#262a30", base_size = 12
    ))
  }
  list(
    reference = "#e06c2c", treatment = "#3b8ae8", rope = "#8f8e88",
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

# Width, in inches, that the text of the charts is laid out for.
chart_width <- 7

# The theme of the charts. With a width in the style it carries the step that
# wraps the chart's text, so every chart that ends in theme_best() fits.
theme_best <- function(style) {
  if (is.null(style$width)) {
    return(theme_look(style))
  }
  list(
    theme_look(style),
    structure(list(style = style), class = "best2_fit_width")
  )
}

# Name of the ink in captions: dark charts draw it in white.
ink_name <- function(style) {
  if (identical(style$mode, "dark")) "White" else "Black"
}

theme_look <- function(style) {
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
        fill = style$background %||% style$paper,
        color = NA
      ),
      panel.background = ggplot2::element_rect(
        fill = style$background %||% style$paper,
        color = NA
      ),
      plot.margin = ggplot2::margin(12, 14, 8, 12),
      legend.position = "none"
    )
}

#' @importFrom ggplot2 ggplot_add
#' @export
ggplot_add.best2_fit_width <- function(object, plot, ...) {
  fit_to_width(plot, object$style)
}

# Wraps the title, subtitle and caption of a chart to the width set in
# best_style(width = ), and scales the text drawn inside the panel.
fit_to_width <- function(plot, style) {
  if (is.null(style$width)) {
    return(plot)
  }
  plot$labels <- wrap_labels(plot$labels, style)
  # The y title runs along the panel, about a third as long as a narrow
  # chart is wide.
  if (is.character(plot$labels$y)) {
    plot$labels$y <- wrap_to_width(plot$labels$y,
      points = 72 * style$width / 3, size = 0.9 * style$base_size,
      family = style$base_family, weight = "normal"
    )
  }
  plot$layers <- lapply(plot$layers, function(layer) {
    is_text <- inherits(layer$geom, c("GeomText", "GeomLabel"))
    if (is_text && is.numeric(layer$aes_params$size)) {
      layer$aes_params$size <- layer$aes_params$size * style$text_scale
    }
    layer
  })
  plot
}

wrap_labels <- function(labels, style) {
  if (is.null(style$width)) {
    return(labels)
  }
  sizes <- c(title = 1.1, subtitle = 0.95, caption = 0.8)
  for (name in intersect(names(sizes), names(labels))) {
    if (is.character(labels[[name]])) {
      labels[[name]] <- wrap_to_width(
        labels[[name]],
        # The margins of theme_best() take 26 points.
        points = 72 * style$width - 26,
        size = style$base_size * sizes[[name]],
        family = style$base_family,
        weight = if (name == "title") "bold" else "normal"
      )
    }
  }
  labels
}

# Breaks text into lines no wider than `points`, with the width of each word
# measured in the font.
wrap_to_width <- function(text, points, size, family, weight) {
  words <- strsplit(gsub("\\s+", " ", trimws(text)), " ", fixed = TRUE)[[1]]
  measure <- function(x) {
    systemfonts::string_width(x,
      family = family, weight = weight, size = size, res = 72
    )
  }
  widths <- measure(words)
  space <- measure("a a") - measure("aa")
  lines <- character()
  line <- words[1]
  used <- widths[1]
  for (i in seq_along(words)[-1]) {
    if (used + space + widths[i] <= points) {
      line <- paste(line, words[i])
      used <- used + space + widths[i]
    } else {
      lines <- c(lines, line)
      line <- words[i]
      used <- widths[i]
    }
  }
  paste(c(lines, line), collapse = "\n")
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
