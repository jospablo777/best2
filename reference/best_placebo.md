# Repeat a before-and-after comparison at earlier dates

Did the sales rise because of what happened on that date, or would any
two periods of this series differ as much? `best_placebo()` repeats the
same comparison, with the same model, at earlier dates where nothing
happened. If it finds differences there too, its interval doesn't
describe this series, and the difference at the date of interest can't
be read as the effect of what happened that day.

## Usage

``` r
best_placebo(
  data,
  outcome,
  time,
  date,
  window = NULL,
  placebos = 20,
  by = NULL,
  ...,
  seed = NULL
)
```

## Arguments

- data:

  A data frame with one row per unit or moment. It must reach further
  back than the comparison.

- outcome:

  The numeric outcome column.

- time:

  The column with the date, date-time or number of each row.

- date:

  When the change happened: the rows from this moment on are `after`. A
  date can be given as text, such as `"2020-01-01"`.

- window:

  How many moments (different values of `time`) to compare on each side:
  one number, or two for before and after. The default takes as many as
  there are after `date`, up to a third of those before it, in whole
  years when the dates allow it. Whole years or weeks keep the season
  the same on both sides.

- placebos:

  Largest number of earlier dates, spread over the time that there is.

- by:

  Moments between one placebo and the next. The default follows from
  `placebos`. With monthly data `by = 12` puts them all in the same
  month of the year.

- ...:

  Arguments of
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  for every comparison, such as `family`, `priors`, `rope`, `better`,
  `covariates` or `sampler`.

- seed:

  Seed of the fits, recorded in the result.

## Value

A tibble of class `best2_placebo` with one row per comparison, the real
one last: `date`, `placebo` (`FALSE` for the real one), `n_before`,
`n_after`, `median`, the limits `lower` and `upper` of the 95% interval,
and `leaves_out_zero`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the intervals by date.

## Details

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
takes the rows as independent and the two groups as alike in everything
but the treatment. Months in order break both: the outcome may have a
trend, and each month resembles the one before. Bertrand et al. (2004)
invented laws at random dates, in wage data, and found "effects"
significant at the 5% level for up to 45% of them. They propose to read
the estimate of the real law against the estimates of the invented ones,
which is what the print and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
show.

All the rows of the placebo comparisons are from before `date`, so what
happened then is in none of them. Choose a stretch without another event
of its own.

A placebo at one date shares most of its rows with the next one, so 20
placebos are far fewer than 20 separate tries. The print says how many
comparisons would fit without sharing rows. With one or two, a clean
result says little.

A placebo doesn't repair the comparison. When it fails, compare with a
series that did not have the change, over the same time.

## References

Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we
trust differences-in-differences estimates? *The Quarterly Journal of
Economics, 119*(1), 249-275.
[doi:10.1162/003355304772839588](https://doi.org/10.1162/003355304772839588)

Harvey, A. C., & Durbin, J. (1986). The effects of seat belt legislation
on British road casualties: A case study in structural time series
modelling. *Journal of the Royal Statistical Society: Series A, 149*(3),
187-227. [doi:10.2307/2981553](https://doi.org/10.2307/2981553)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
[`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md),
[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md),
[`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md),
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md),
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
# Front-seat passengers killed or seriously injured in Great Britain, by
# month. Seat belts became compulsory for them on 31 January 1983 (Harvey &
# Durbin, 1986).
roads <- data.frame(
  month = seq(as.Date("1969-01-01"), by = "month", length.out = 192),
  front = as.numeric(Seatbelts[, "front"])
)
tried <- best_placebo(roads, front, month, "1983-02-01",
  window = 12, by = 12, better = "lower", seed = 1
)
tried
#> front: the 12 values of month from 1983-02-01 on, minus the 12 before
#> 
#>   At that date: -234  95% HDI [-315, -146]
#>   At 13 earlier dates: medians from -113 to 86.4
#> 
#> ✔ The 95% HDI leaves out zero in 0 of the 13 earlier dates.
#>   0 of the 13 earlier differences are as far from zero as the real one.
#>   Neighbouring dates share rows. Without sharing, 7 comparisons would fit in
#>   the time before 1983-02-01.
#> 
#> # A tibble: 14 × 8
#>    date       placebo n_before n_after  median  lower   upper leaves_out_zero
#>    <date>     <lgl>      <int>   <int>   <dbl>  <dbl>   <dbl> <lgl>          
#>  1 1970-02-01 TRUE          12      12   86.4   -26.1  204.   FALSE          
#>  2 1971-02-01 TRUE          12      12  -32.1  -142.    74.6  FALSE          
#>  3 1972-02-01 TRUE          12      12   12.9   -89.8  110.   FALSE          
#>  4 1973-02-01 TRUE          12      12  -26.6  -142.    83.0  FALSE          
#>  5 1974-02-01 TRUE          12      12 -113.   -236.     3.18 FALSE          
#>  6 1975-02-01 TRUE          12      12  -83.8  -191.    24.4  FALSE          
#>  7 1976-02-01 TRUE          12      12  -21.1  -118.    58.1  FALSE          
#>  8 1977-02-01 TRUE          12      12   45.9   -65.9  145.   FALSE          
#>  9 1978-02-01 TRUE          12      12   38.5   -82.4  138.   FALSE          
#> 10 1979-02-01 TRUE          12      12  -30.3  -127.    71.0  FALSE          
#> 11 1980-02-01 TRUE          12      12  -29.1  -117.    64.8  FALSE          
#> 12 1981-02-01 TRUE          12      12   -3.87  -79.4   83.8  FALSE          
#> 13 1982-02-01 TRUE          12      12   12.5   -78.1  104.   FALSE          
#> 14 1983-02-01 FALSE         12      12 -234.   -315.  -146.   TRUE           
autoplot(tried)

# }
```
