# Plot the ratings of each arm

The share of each rating in each arm, with its credible interval, so you
can see where the answers moved: from the middle to the top, or to both
ends.

## Usage

``` r
# S3 method for class 'best2_ratings'
autoplot(object, style = getOption("best2.style", "modern"), ...)
```

## Arguments

- object:

  A result of
  [`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md).

- style:

  `"modern"`, `"dark"`, `"kruschke"` or a
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Must be empty.

## Value

A `ggplot`.

## See also

Other charts:
[`autoplot.best2_diagnosis()`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md),
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
