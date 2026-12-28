# Checkout times in an A/B test

Simulated data from an A/B test of a new checkout page, with 800 users
in each arm. Checkout times are right-skewed and include a few very slow
sessions, as real timing data do.

## Usage

``` r
checkout
```

## Format

A tibble with 1,600 rows and 3 columns:

- arm:

  Factor with levels `old` (reference) and `new`.

- minutes:

  Time to complete checkout, in minutes.

- minutes_before:

  The same user's checkout time in the week before the test, a covariate
  measured before assignment.

## Source

Simulated; the script is `data-raw/checkout.R` in the source repository.
The new page shortens the typical time by about 0.4 minutes.

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm, rope = 0.25, better = "lower")
fit
#> minutes: new minus old
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -0.43  95% HDI [-0.66, -0.20]
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 6%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 94%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.012.
# }
```
