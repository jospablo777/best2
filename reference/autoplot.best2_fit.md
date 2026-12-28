# Plot a fit

Draws one of the charts of a fit. Every chart states its result in the
title, carries alternative text for screen readers, and returns a
`ggplot` object (or a `patchwork` object for composed charts) that can
be changed with the usual `ggplot2` layers, scales and themes.

## Usage

``` r
# S3 method for class 'best2_fit'
autoplot(
  object,
  type = "effect",
  metric = "difference",
  rope = NULL,
  dots = 20,
  contrast = 1,
  style = getOption("best2.style", "modern"),
  data = NULL,
  ...
)

# S3 method for class 'best2_fit'
plot(x, ...)
```

## Arguments

- object, x:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- type:

  The chart, from the table in the Charts section.

- metric:

  For `"effect"`, `"dots"` and `"exceedance"`: `"difference"`,
  `"lift_pct"`, `"d_scale"`, `"d_sd"`, `"scale_ratio"` or
  `"superiority"`; `"odds_ratio"` for conversions and `"rate_ratio"` for
  counts. The ROPE of the fit applies only to `"difference"`; for other
  metrics give `rope` in the units of that metric.

- rope:

  Region of practical equivalence, one positive number or two limits.
  Defaults to the ROPE of the fit for the difference.

- dots:

  Number of dots in `"dots"`: 20, 50 or 100.

- contrast:

  Which treatment to compare with the reference, for fits with more than
  two arms.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- data:

  The data used to fit. Needed by `"pit"`; used by `"shift"` for
  Harrell-Davis deciles and by `"prior_predictive"` for the observed
  row. Without it, these charts use the quantiles and values stored in
  the fit.

- ...:

  Passed from [`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  to
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html).

## Value

A `ggplot` or `patchwork` object.

## Charts

|  |  |
|----|----|
| `type` | Question it answers |
| `"effect"` | Size of the difference, its uncertainty, how much matters |
| `"dots"` | The same, as 20 equally likely outcomes (Kay et al., 2016) |
| `"exceedance"` | Probability that the difference exceeds any value |
| `"estimation"` | Data and difference on one scale (Ho et al., 2019) |
| `"groups"` | How much the two populations overlap |
| `"predictive"` | Fit of the model to the data |
| `"centers"` | How each arm did on its own: its center, mean or rate |
| `"arms"` | Every treatment against the reference, in one chart |
| `"adjustment"` | What each covariate did to the estimate |
| `"rope"` | How the answer depends on the width of the ROPE |
| `"overview"` | One figure to share: effect, groups and exceedance |
| `"prior_predictive"` | Data the priors expect before seeing any |
| `"shift"` | Difference at each decile of the outcome, against the model |
| `"pit"` | Calibration of the model's predictions (needs `data`) |

With three or more arms, `"centers"`, `"arms"`, `"groups"`,
`"estimation"` and `"overview"` show all of them at once; `"estimation"`
is then the shared-control plot of Ho et al. (2019). The other charts
compare one treatment with the reference, chosen with `contrast`.
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
draws every pair of arms.

The prior predictive chart draws data sets from the priors alone, on the
axis of the observed data (Gabry et al., 2019). The shift chart compares
the arms at each decile, so a difference in shape that the t model can't
represent shows as points outside the model's band (Rousselet et al.,
2017). The PIT chart tests whether the observed values fall where the
leave-one-out predictions put them (Säilynoja et al., 2025). To see how
the result depends on the priors, draw
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of
a
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
refit.

With covariates, the charts that show the data draw the adjusted
outcome: each value minus the effect of its covariates' distance from
their average. That is the outcome the model describes, and the axis
says so. `"adjustment"` goes from the raw difference to the adjusted one
in one step per covariate. The steps come from the slopes of the full
model, so their order does not matter (Gelbach, 2016).

Quantile dotplots with 20 dots gave the most precise probability
readings of the designs tested by Kay et al. (2016). Readers tend to
judge effect size from the distance between distributions (Kale et al.,
2021), so every chart states its probabilities in words.

## References

Kay, M., Kola, T., Hullman, J. R., & Munson, S. A. (2016). When (ish) is
my bus? *CHI '16*, 5092-5103.
[doi:10.1145/2858036.2858558](https://doi.org/10.1145/2858036.2858558)

Kale, A., Kay, M., & Hullman, J. (2021). Visual reasoning strategies for
effect size judgments and decisions. *IEEE Transactions on Visualization
and Computer Graphics, 27*(2), 272-282.
[doi:10.1109/TVCG.2020.3030335](https://doi.org/10.1109/TVCG.2020.3030335)

Ho, J., Tumkaya, T., Aryal, S., Choi, H., & Claridge-Chang, A. (2019).
Moving beyond P values: data analysis with estimation graphics. *Nature
Methods, 16*, 565-566.
[doi:10.1038/s41592-019-0470-3](https://doi.org/10.1038/s41592-019-0470-3)

Gelbach, J. B. (2016). When do covariates matter? And which ones, and
how much? *Journal of Labor Economics, 34*(2), 509-543.
[doi:10.1086/683668](https://doi.org/10.1086/683668)

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A.
(2019). Visualization in Bayesian workflow. *Journal of the Royal
Statistical Society: Series A, 182*(2), 389-402.
[doi:10.1111/rssa.12378](https://doi.org/10.1111/rssa.12378)

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
differences in means: Robust graphical methods to compare two groups in
neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
[doi:10.1111/ejn.13610](https://doi.org/10.1111/ejn.13610)

Säilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
Recommendations for visual predictive checks in Bayesian workflow.
*Journal of Visualization and Interaction*.
[doi:10.54337/jovi.v1i1.11478](https://doi.org/10.54337/jovi.v1i1.11478)

## See also

Other charts:
[`autoplot.best2_diagnosis()`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md),
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
autoplot(fit)

autoplot(fit, type = "dots")

autoplot(fit, type = "groups")

# }
```
