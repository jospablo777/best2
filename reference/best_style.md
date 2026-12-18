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
  base_size = NULL,
  base_family = NULL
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

## Value

An object of class `best2_style`.

## Details

The modern colours of treatment and reference keep a contrast of at
least 3:1 with the background and stay distinct under simulated
protanopia, deuteranopia and tritanopia, on light and dark backgrounds.

## See also

Other charts:
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)

## Examples

``` r
best_style()
#> <best2_style> modern (light)
#>   reference: #d9601a, treatment: #257de0, too small to matter: #8f8e88
#>   base size: 12
best_style("modern", mode = "dark")
#> <best2_style> modern (dark)
#>   reference: #e8743a, treatment: #4a97f0, too small to matter: #8f8e88
#>   base size: 12
best_style(color_treatment = "#6a3fb5", base_size = 14)
#> <best2_style> modern (light)
#>   reference: #d9601a, treatment: #6a3fb5, too small to matter: #8f8e88
#>   base size: 14
```
