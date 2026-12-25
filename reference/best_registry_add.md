# Keep a record of every test

A program learns from its past tests only if it keeps all of them: the
winners, the nulls, the losers and the invalid ones. An archive of
launched changes holds winners only, and a prior fitted on it expects
effects that are too large (Schultzberg & Frånberg, 2026).
`best_registry_add()` appends a test's result to a CSV file, one row per
contrast, and `best_registry_read()` reads them back, ready for
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
for `best_decide(history = )` and for
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md).

## Usage

``` r
best_registry_add(
  path,
  fit,
  experiment,
  metric,
  program = NA_character_,
  decision = NULL,
  date = Sys.Date(),
  quality = NULL
)

best_registry_read(path, metric = NULL, program = NULL)
```

## Arguments

- path:

  Path of the CSV file. It is created with a header if it does not
  exist.

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- experiment:

  Name or identifier of the test.

- metric:

  Name of the metric; tests are shrunk metric by metric. In
  `best_registry_read()`, optional metric names to keep.

- program:

  Optional team or product area. In `best_registry_read()`, optional
  programs to keep.

- decision:

  Optional result of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  for `fit`.

- date:

  Date the test ended. Default today.

- quality:

  Optional result of
  [`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md)
  for the test; its score is stored, so the quality of a program can be
  followed over time.

## Value

`best_registry_add()` returns the rows written, invisibly.
`best_registry_read()` returns a tibble with `experiment`, `metric`,
`program`, `date`, `contrast`, `estimate`, `std_error`, `n_reference`,
`n_treatment`, `decision`, `rope_lower`, `rope_upper`, `srm_p`,
`family`, `version` and `quality`.

## Details

Each row stores the estimate and its standard error with the fit's prior
divided out, the normal approximation of the likelihood that
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
uses, because
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
expects estimates that no prior has pulled yet. A prior that you chose
comes out in every family. The default priors of conversions and counts
stay in, since they pull a log odds ratio by 2% with 100 conversions per
arm. A CSV file can be kept under version control and read by any tool.

## References

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
[doi:10.48550/arXiv.2608.12949](https://doi.org/10.48550/arXiv.2608.12949)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# \donttest{
path <- tempfile(fileext = ".csv")
fit <- best_fit(checkout, minutes, arm, rope = 0.25, seed = 1)
best_registry_add(path, fit, experiment = "new checkout", metric = "minutes")
best_registry_read(path)
#> # A tibble: 1 × 16
#>   experiment   metric  program date      contrast estimate std_error n_reference
#>   <chr>        <chr>   <chr>   <chr>     <chr>       <dbl>     <dbl>       <int>
#> 1 new checkout minutes NA      2026-12-… new - o…   -0.430     0.116         800
#> # ℹ 8 more variables: n_treatment <int>, decision <lgl>, rope_lower <dbl>,
#> #   rope_upper <dbl>, srm_p <lgl>, family <chr>, version <chr>, quality <lgl>
unlink(path)
# }
```
