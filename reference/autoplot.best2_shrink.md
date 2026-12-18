# Plot shrunken estimates

`"forest"` lists the experiments, sorted by their shrunken estimate,
with the raw estimate and its 95% interval next to the shrunken one. Raw
estimates far from the typical effect move most when they are noisy.
`"shrinkage"` plots the shrunken estimate against the raw one: points
below the diagonal on the right are winners whose raw estimate was
partly luck. The dashed line marks the cost of a launch.

## Usage

``` r
# S3 method for class 'best2_shrink'
autoplot(
  object,
  type = c("forest", "shrinkage"),
  style = getOption("best2.style", "modern"),
  ...
)
```

## Arguments

- object:

  A result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- type:

  `"forest"` or `"shrinkage"`.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## See also

Other charts:
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
