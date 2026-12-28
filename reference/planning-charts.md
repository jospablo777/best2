# Plot interim looks and running experiments

[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
or of a
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
draws the rule at each look: the posterior probability a decision needs,
on a scale where 95%, 99%, 99.9% and 99.99% are equally spaced.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of
a status from
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
draws the timeline: the estimate and its 95% interval at each look,
against the ROPE, with the action taken. A timeline shows effects that
fade or grow with time, which a single look hides (Larsen et al., 2024).

## Usage

``` r
# S3 method for class 'best2_looks'
autoplot(object, style = getOption("best2.style", "modern"), ...)

# S3 method for class 'best2_plan'
autoplot(object, style = getOption("best2.style", "modern"), ...)

# S3 method for class 'best2_status'
autoplot(object, style = getOption("best2.style", "modern"), ...)
```

## Arguments

- object:

  A `best2_looks`, `best2_plan` or `best2_status` object.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## References

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
[doi:10.1080/00031305.2023.2257237](https://doi.org/10.1080/00031305.2023.2257237)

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
[`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md)

## Examples

``` r
autoplot(best_looks(5))
```
