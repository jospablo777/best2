# Chart style

Colours, type and number format of the charts. The first argument is a
preset; named arguments change parts of it. Set a style for one chart
with `autoplot(fit, style = )`, or for the session with
`options(best2.style = best_style("kruschke"))`.

## Usage

``` r
best_style(
  preset = c("modern", "kruschke"),
  mode = c("light", "dark"),
  color_reference = NULL,
  color_treatment = NULL,
  color_rope = NULL,
  background = c("paper", "transparent"),
  base_size = NULL,
  base_family = NULL,
  width = NULL
)
```

## Arguments

- preset:

  `"modern"` or `"kruschke"`, the style of Kruschke (2013).

- mode:

  `"light"` or `"dark"` background, for the modern preset.

- color_reference, color_treatment:

  Colours of the arms, and of the zones that favour each of them.

- color_rope:

  Colour of values too small to matter.

- background:

  `"paper"` (default) fills the chart with the colour of the mode;
  `"transparent"` leaves it empty.

- base_size:

  Base font size in points.

- base_family:

  Font family. `NULL` (the default) takes `getOption("best2.font")` when
  set, or else the first installed of Inter, IBM Plex Sans, Source Sans
  3, Roboto, Avenir Next, Segoe UI, Helvetica Neue, Noto Sans and Arial.
  `""` uses the device's sans-serif font.

  A named family is also registered for the PDF and PostScript devices,
  which draw it with the metrics of Helvetica; on screen and in PNG, SVG
  and Cairo files the font itself is used.

  An SVG file names the font without containing it, so on a computer
  without that font the text falls back to the viewer's default, often
  Times. To share an SVG, choose a font every reader has, such as
  `"Arial"`, or save a PNG.

- width:

  Width the chart will have, in inches, for charts narrower than the 7
  inches the text is laid out for, such as `3.5` for one column of a
  paper or a phone. Titles and subtitles then wrap to that width,
  measured in the chart's font, and `base_size` and the labels shrink
  with it. `NULL` (the default) keeps the layout for 7 inches.

## Value

An object of class `best2_style`.

## Details

The modern preset uses the same colours for the arms in light and dark
mode, so an arm keeps its colour wherever the chart is shown. Both keep
a contrast of at least 3:1 with a white page and with a near-black one
(#0d1117), and stay distinct under simulated protanopia, deuteranopia
and tritanopia (OKLab distance above 26 on both). Text, axes and grid
take their own colours in each mode, since no grey reads well on both.

With `background = "transparent"` the chart has no background of its own
and takes the colour of the page it is placed on. Save it with
`ggplot2::ggsave(bg = "transparent")` to a format with transparency,
such as PNG or SVG, and pick the `mode` that matches the page.

## Quarto pages with two themes

A chart takes its colors when it is made, so a page that changes between
light and dark needs two. With the chunk option
`renderings: [light, dark]` (Quarto 1.7 or later) a chunk gives both, in
that order, and the page shows the one of its theme. The last example
has the loop.

## References

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

## See also

Other charts:
[`autoplot.best2_diagnosis()`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md),
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)

## Examples

``` r
best_style()
#> <best2_style> modern (light)
#>   reference: #e06c2c, treatment: #3b8ae8, too small to matter: #8f8e88
#>   base size: 12
best_style("modern", mode = "dark")
#> <best2_style> modern (dark)
#>   reference: #e06c2c, treatment: #3b8ae8, too small to matter: #8f8e88
#>   base size: 12
best_style("modern", mode = "dark", background = "transparent")
#> <best2_style> modern (dark)
#>   reference: #e06c2c, treatment: #3b8ae8, too small to matter: #8f8e88
#>   base size: 12

# For one column of a paper, saved at 3.5 x 2.5 inches
best_style(width = 3.5)
#> <best2_style> modern (light)
#>   reference: #e06c2c, treatment: #3b8ae8, too small to matter: #8f8e88
#>   base size: 8.485281
best_style(color_treatment = "#6a3fb5", base_size = 14)
#> <best2_style> modern (light)
#>   reference: #e06c2c, treatment: #6a3fb5, too small to matter: #8f8e88
#>   base size: 14

# In a Quarto page with a light and a dark theme, this loop in a chunk with
# the option `#| renderings: [light, dark]` gives each theme its chart. The
# texts follow the colors: "Black line" is "White line" in the dark one.
# \donttest{
fit <- best_fit(smart_drug, iq, group, seed = 1)
for (mode in c("light", "dark")) {
  print(autoplot(fit, style = best_style(mode = mode)))
}


# }
```
