# Plot the effect by days since the first exposure

Each point is the difference between the arms on one day since the
units' first exposure, with its 95% confidence interval. The colored
curve and its band are the fitted effect, a first impression that fades,
and the dashed line the effect that stays. Days before the exposure are
drawn in grey and must lie around zero.

## Usage

``` r
# S3 method for class 'best2_exposure'
autoplot(object, style = getOption("best2.style", "modern"), ...)
```

## Arguments

- object:

  A result of
  [`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md).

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
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
