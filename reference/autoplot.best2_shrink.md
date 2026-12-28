# Plot shrunken estimates

`"forest"` lists the experiments, sorted by their shrunken estimate,
with the raw estimate and its 95% confidence interval next to the
shrunken one, with its 95% credible interval. Raw estimates far from the
typical effect move most when they are noisy. `"shrinkage"` plots the
shrunken estimate against the raw one: points below the diagonal on the
right are winners whose raw estimate was partly luck. The dashed line
marks the cost of a launch.

## Usage

``` r
# S3 method for class 'best2_shrink'
autoplot(
  object,
  type = c("forest", "shrinkage", "curve", "population", "certificate", "compare"),
  style = getOption("best2.style", "modern"),
  other = NULL,
  ...
)
```

## Arguments

- object:

  A result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- type:

  `"forest"`, `"shrinkage"`, `"curve"`, `"population"`, `"certificate"`
  or `"compare"`.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- other:

  For `type = "compare"`, another
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result for the same experiments.

- ...:

  Not used.

## Value

A `ggplot` object.

## Details

`"curve"` draws the rule itself: the shrunken estimate that a new
experiment would get for each raw estimate, at the median standard error
of the experiments. A normal distribution of effects gives a straight
line that pulls large estimates hard; a t gives a curve that lets large
estimates through; the nonparametric fit gives steps toward its points
(Koenker & Gu, 2026, Figs. 1.3 and 3.2).

`"population"` draws the raw estimates as a histogram with the fitted
distribution of true effects on top. The raw estimates are more spread
out than the true effects, because each one adds its own noise (Koenker
& Gu, 2026, Figs. 4.1 and 9.2).

`"certificate"`, for `effects = "nonparametric"`, checks that the fit
reached its maximum: the Gateaux derivative of the log-likelihood must
stay at or below 0 everywhere and touch 0 at the fitted points (Koenker
& Gu, 2026, sec. 12.2, Fig. 12.1).

`"compare"` plots the shrunken estimates of `object` against those of
`other`, a second fit of the same experiments with another distribution
of effects, around the diagonal. Experiments far from it are those where
the choice of distribution changes the answer; their labels are shown
(Koenker & Gu, 2026, Fig. 4.6, p. 70).

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

## See also

Other charts:
[`autoplot.best2_diagnosis()`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md),
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
