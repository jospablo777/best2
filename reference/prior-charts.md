# Plot priors

Draws what the prior on the difference believes, in the units of the
outcome when the scale is known: the density, the middle 95%, and the
ROPE.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of
a
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
draws its options together, with the recommended one in bold.

## Usage

``` r
# S3 method for class 'best2_priors'
autoplot(
  object,
  baseline = NULL,
  sd = NULL,
  rope = NULL,
  style = getOption("best2.style", "modern"),
  ...
)

# S3 method for class 'best2_prior_guide'
autoplot(object, style = getOption("best2.style", "modern"), ...)
```

## Arguments

- object:

  A
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  or
  [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
  object.

- baseline, sd:

  Outcome values from before the study, or the outcome SD, for the
  units. Without them the axis is in SDs of the outcome.

- rope:

  The ROPE to shade.

- style:

  A preset name or an object from
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- ...:

  Not used.

## Value

A `ggplot` object.

## See also

Other priors:
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md),
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md),
[`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md),
[`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)

## Examples

``` r
autoplot(best_priors(), baseline = checkout$minutes_before, rope = 0.25)
```
