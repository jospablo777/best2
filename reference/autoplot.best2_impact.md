# Plot the impact of one test or of a program

For one test,
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the posterior of the total, or of the net value when there is a
`value` or a `cost`, with the part that loses shaded apart. For a
program it draws the sum of the shrunken effects after each launch, with
its interval, and the sum of the raw estimates (dashed). The gap between
the two lines is the winner's curse.

## Usage

``` r
# S3 method for class 'best2_impact'
autoplot(
  object,
  quantity = NULL,
  style = getOption("best2.style", "modern"),
  ...
)
```

## Arguments

- object:

  A result of
  [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md).

- quantity:

  For one test, which quantity to draw. Default `"net"` if there is one,
  then `"total"`, then `"global_lift_pct"`.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## See also

Other charts:
[`autoplot.best2_diagnosis()`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md),
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
