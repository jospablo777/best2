# Plot the chains of a fit

- `"rank"` (default): the draws of all the chains are ranked together,
  and each panel counts where the ranks of one chain fall. Chains that
  sample the same posterior give flat bars inside the band. Vehtari et
  al. (2021) recommend it over trace plots, where problems hide in the
  ink.

- `"ecdf"`: the same ranks without bins: for each chain, the share of
  its draws up to each rank minus the share expected from chains that
  agree. The band holds the lines of all the chains, at every rank, in
  95% of the cases where they agree (Säilynoja et al., 2022, sec. 3).
  The draws are first thinned to the number that the chains are worth,
  since the band is for independent draws (sec. 4.2).

- `"trace"`: the values of each chain in the order they were drawn. They
  should look like one fuzzy caterpillar.

- `"autocorrelation"`: how much a draw remembers of the one before. It
  should fall to zero in a few steps.

- `"ess"`: the effective sample size as draws accumulate. It should grow
  in a straight line; one that bends down says that more draws won't
  help.

## Usage

``` r
# S3 method for class 'best2_diagnosis'
autoplot(
  object,
  type = c("rank", "ecdf", "trace", "autocorrelation", "ess"),
  variable = NULL,
  style = getOption("best2.style", "modern"),
  ...
)
```

## Arguments

- object:

  A result of
  [`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md).

- type:

  `"rank"`, `"ecdf"`, `"trace"`, `"autocorrelation"` or `"ess"`.

- variable:

  Which parameter to draw. Default, the difference.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## References

Säilynoja, T., Bürkner, P.-C., & Vehtari, A. (2022). Graphical test for
discrete uniformity and its applications in goodness-of-fit evaluation
and multiple sample comparison. *Statistics and Computing, 32*, 32.
[doi:10.1007/s11222-022-10090-6](https://doi.org/10.1007/s11222-022-10090-6)

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC (with discussion). *Bayesian Analysis,
16*(2), 667-718.
[doi:10.1214/20-BA1221](https://doi.org/10.1214/20-BA1221)

## See also

Other charts:
[`autoplot.best2_exposure()`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md),
[`autoplot.best2_fit()`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md),
[`autoplot.best2_impact()`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md),
[`autoplot.best2_pairs()`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md),
[`autoplot.best2_placebo()`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md),
[`autoplot.best2_ratings()`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md),
[`autoplot.best2_shrink()`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md),
[`autoplot.best2_switchback()`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md),
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md),
[`planning-charts`](https://jospablo777.github.io/best2/reference/planning-charts.md)
