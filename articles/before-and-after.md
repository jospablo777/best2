# Before and after a change

Something changed on a date: a law, a price, a new version of a page. We
have the months before and the months after, and we want to know if the
change did something. It’s one of the most common comparisons, and one
of the easiest to get wrong, because many other things change with time
too.

In this article we use a real case. In Great Britain seat belts became
compulsory on 31 January 1983 for the driver and the passenger in the
front of a car ([Statutory Instruments 1982](#ref-law1983), reg. 4). The
passengers in the back had no obligation, and they will be very useful
to us. R has the monthly counts of people killed or seriously injured
from 1969 to 1984, in the table `Seatbelts` ([Harvey and Durbin
1986](#ref-harvey1986)).

``` r

library(best2)

roads <- data.frame(
  month = seq(as.Date("1969-01-01"), by = "month", length.out = 192),
  front = as.numeric(Seatbelts[, "front"]),
  rear = as.numeric(Seatbelts[, "rear"]),
  distance = as.numeric(Seatbelts[, "kms"])
)
law_date <- as.Date("1983-02-01")
roads$law <- ifelse(roads$month < law_date, "before", "after")
```

## The usual comparison

We take the twelve months before the law and the twelve months after it,
and compare the passengers of the front seat:

``` r

two_years <- subset(roads, month >= "1982-02-01" & month < "1984-02-01")

fit <- best_fit(
  two_years, front, law,
  reference = "before", better = "lower", seed = 1
)
#> By `month`, every row of after comes after those of before. All that changed
#> between the two periods is part of the difference.
#> ℹ `best_assumptions(fit, data, time = month)` measures the trend and the
#>   dependence, and `best_placebo()` repeats the comparison at earlier dates.
fit
#> front: after minus before
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -234  95% HDI [-315, -146]
#> 
#>   after lower with probability >99%
#> 
#> before: 12 rows, after: 12 rows. Student-t model, default priors. Another seed
#> would move the limits by about 3.4.
#> 
#> Few rows: an estimate that stands out here is often larger than the truth. Read
#>   the whole interval.
#> 1 note about this fit: best_notes(fit)
```

A clear fall. We also get a message: the table has a column of dates,
and one group comes entirely after the other.

## What the comparison leaves out

The model takes the rows as independent, and the two groups as alike in
everything but the law. It doesn’t use the dates. If we give the column
of dates to
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
it checks three things that can go wrong with time:

``` r

best_assumptions(fit, two_years, time = month)
```

| Assumption | Status | What the data say |
|:---|:---|:---|
| The arms ran at the same time. | warning | By month, before runs from 1982-02-01 to 1983-01-01 and after from 1983-02-01 to 1984-01-01. All that changed between the two periods is part of the difference, and no model can tell it from the treatment. |
| The outcome has no trend of its own. | confirm | Inside the arms the outcome has no clear trend with month. One too small to see could give a difference between -274 and 210 (95% CI). The fit says -234. |
| Rows close in time are no more alike than the rest. | confirm | 24 values of month. With the rows in their order, the variance of the difference is 1.9 times that of independent rows. Chance explains that, but fewer than 100 often miss a dependence that matters. |

1.  **Both groups at the same time.** Here they aren’t, and no model can
    repair it. If the winter of 1983 was mild, or the cars were better,
    that is inside our difference too.
2.  **No trend.** If the outcome was already going down, the second
    period would be lower without any law.
3.  **Rows that don’t resemble their neighbours.** A bad month is often
    followed by another bad month. Then twelve months say less than
    twelve independent rows, and the interval should be wider ([Bertrand
    et al. 2004](#ref-bertrand2004)).

With 24 months there is little to see. When a row says “confirm”, the
data can’t settle it, and we need to know the case.

> **Note**
>
> A season alone does no harm when each side has whole years, because
> both sides have the same winters. An autocorrelation test would warn
> about it anyway. For that reason best2 measures how much the order of
> the rows changes the variance of the difference. It uses the estimate
> of Newey and West ([1987](#ref-newey1987)), over the span that Lazarus
> et al. ([2018](#ref-lazarus2018)) recommend, taken to whole seasons.

## Try the same comparison where nothing happened

This is the idea that we like the most, because it’s simple. We repeat
the comparison at earlier dates, when there was no law. If a difference
shows up there too, the law isn’t needed to explain ours. Bertrand et
al. ([2004](#ref-bertrand2004)) did this with invented laws on real
wages, and found “effects” significant at the 5% level for up to 45% of
them.

``` r

belts <- best_placebo(
  roads, front, month, "1983-02-01",
  window = 12, better = "lower", seed = 1
)
belts
#> front: the 12 values of month from 1983-02-01 on, minus the 12 before
#> 
#>   At that date: -234  95% HDI [-315, -146]
#>   At 18 earlier dates: medians from -151 to 73.9
#> 
#> ✔ The 95% HDI leaves out zero in 1 of the 18 earlier dates.
#>   0 of the 18 earlier differences are as far from zero as the real one.
#>   Neighbouring dates share rows. Without sharing, 7 comparisons would fit in
#>   the time before 1983-02-01.
#> 
#> # A tibble: 19 × 8
#>    date       placebo n_before n_after  median  lower  upper leaves_out_zero
#>    <date>     <lgl>      <int>   <int>   <dbl>  <dbl>  <dbl> <lgl>          
#>  1 1970-06-01 TRUE          12      12   43.8   -62.0  156.  FALSE          
#>  2 1971-02-01 TRUE          12      12  -32.1  -142.    74.6 FALSE          
#>  3 1971-10-01 TRUE          12      12  -11.7  -121.    94.6 FALSE          
#>  4 1972-06-01 TRUE          12      12   18.9   -85.6  122.  FALSE          
#>  5 1973-02-01 TRUE          12      12  -26.6  -142.    83.0 FALSE          
#>  6 1973-10-01 TRUE          12      12 -151.   -273.   -38.7 TRUE           
#>  7 1974-06-01 TRUE          12      12  -68.0  -218.    68.8 FALSE          
#>  8 1975-02-01 TRUE          12      12  -83.8  -191.    24.4 FALSE          
#>  9 1975-10-01 TRUE          12      12  -41.6  -130.    55.5 FALSE          
#> 10 1976-06-01 TRUE          12      12  -27.5  -121.    60.6 FALSE          
#> 11 1977-02-01 TRUE          12      12   45.9   -65.9  145.  FALSE          
#> 12 1977-10-01 TRUE          12      12   73.9   -21.6  176.  FALSE          
#> 13 1978-06-01 TRUE          12      12   20.9   -70.7  114.  FALSE          
#> 14 1979-02-01 TRUE          12      12  -30.3  -127.    71.0 FALSE          
#> 15 1979-10-01 TRUE          12      12  -29.7  -127.    70.1 FALSE          
#> 16 1980-06-01 TRUE          12      12    3.58  -84.8   97.5 FALSE          
#> 17 1981-02-01 TRUE          12      12   -3.87  -79.4   83.8 FALSE          
#> 18 1981-10-01 TRUE          12      12  -11.8   -96.5   76.9 FALSE          
#> 19 1983-02-01 FALSE         12      12 -234.   -315.  -146.  TRUE
```

``` r

autoplot(belts)
```

![Differences in front-seat casualties at 18 earlier dates and at the
date of the law, with 95% HDI. The one of the law is far below all the
others](before-and-after_files/figure-html/unnamed-chunk-6-1.png)

Each line is one comparison of twelve months against the twelve before.
In grey we have the 18 dates where nothing happened, and the 95% HDI
leaves out zero in 1 of them. In color we have the law: -234 people per
month, farther from zero than any of the others.

That’s better evidence than the first interval. But something else could
have happened that same winter.

## A group that didn’t have the change

The rear seats help us with that. They had the same roads, the same
weather and the same cars, and no law. So we can ask if the front seats
fell *more than the rear seats*.

The two counts have different sizes, so we compare their changes in
percent. Each calendar month gives one change per seat, and we pair them
by month:

``` r

before <- subset(two_years, law == "before")
after <- subset(two_years, law == "after")
changes <- data.frame(
  calendar = rep(format(before$month, "%m"), 2),
  seat = rep(c("front", "rear"), each = 12),
  change = 100 * c(after$front / before$front, after$rear / before$rear) - 100
)

against_rear <- best_fit(
  changes, change, seat,
  reference = "rear", pair = calendar, better = "lower", seed = 1
)
against_rear
#> change: front minus rear, within pairs
#> Estimates the mean difference within pairs, as the center of the differences.
#> 
#>   -28.4  95% HDI [-34.4, -22.4]
#> 
#>   The two values of a pair correlate 0.73: the pairs are worth 2.6 times as many rows in two separate groups.
#> 
#>   front lower with probability >99%
#> 
#> 12 pairs. Student-t model of the differences, default priors. Another seed
#> would move the limits by about 0.27.
#> 
#> Few rows: an estimate that stands out here is often larger than the truth. Read
#>   the whole interval.
```

The casualties of the front seats fell 28 points more than those of the
rear seats. Whatever changed equally for both is no longer in the
number. Another cause would have to start in the same months and protect
the front seats alone.

## When the answer is wrong

Now a question where we don’t expect the law to matter. Did people drive
more because of it?

``` r

longer <- subset(roads, month >= "1981-03-01")
driving <- best_fit(longer, distance, law, reference = "before", seed = 1)
driving
#> distance: after minus before
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   1,259  95% HDI [268, 2,337]
#> 
#>   after higher with probability >99%
#> 
#> before: 23 rows, after: 23 rows. Student-t model, default priors. Another seed
#> would move the limits by about 35.
#> 
#> 1 note about this fit: best_notes(fit)
```

The interval leaves out zero, and we could write a headline with it. But
the distance was already growing before the law:

    #> Inside the arms the outcome rises with month. That pace alone, from the
    #> middle of one arm to the middle of the other, gives a difference of 2,170
    #> (95% CI [1,270, 3,060]). The fit says 1,260.

``` r

distance <- best_placebo(
  roads, distance, month, "1983-02-01",
  window = 23, seed = 1
)
```

``` r

autoplot(distance)
```

![Differences in the distance driven at 17 earlier dates and at the date
of the law, with 95% HDI. The one of the law is among the
others](before-and-after_files/figure-html/unnamed-chunk-13-1.png)

The difference at the law is one more among the others. The sums of the
model are right, but the comparison doesn’t answer our question.

## What we recommend

- Look for a group that didn’t have the change, over the same dates.
  It’s worth more than any correction.
- Take whole years on each side, or whole weeks with daily data, so both
  sides have the same season.
- Run
  [`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md)
  before you believe your own result, and show its chart next to it.
- Give the column of dates to `best_assumptions(time = )`, and read
  “confirm” as “we can’t tell yet”.
- If the change is still in your hands, assign it at random, or by turns
  in time with
  [`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md).

There are also models that describe the trend and the season. Harvey and
Durbin ([1986](#ref-harvey1986)) studied this law with one of them.
best2 compares groups and doesn’t replace them.

## References

Bertrand, Marianne, Esther Duflo, and Sendhil Mullainathan. 2004. ‘How
Much Should We Trust Differences-in-Differences Estimates?’ *The
Quarterly Journal of Economics* 119 (1): 249–75.
<https://doi.org/10.1162/003355304772839588>.

Harvey, Andrew C., and James Durbin. 1986. ‘The Effects of Seat Belt
Legislation on British Road Casualties: A Case Study in Structural Time
Series Modelling’. *Journal of the Royal Statistical Society: Series A*
149 (3): 187–227. <https://doi.org/10.2307/2981553>.

Lazarus, Eben, Daniel J. Lewis, James H. Stock, and Mark W. Watson.
2018. ‘HAR Inference: Recommendations for Practice’. *Journal of
Business & Economic Statistics* 36 (4): 541–59.
<https://doi.org/10.1080/07350015.2018.1506926>.

Newey, Whitney K., and Kenneth D. West. 1987. ‘A Simple, Positive
Semi-Definite, Heteroskedasticity and Autocorrelation Consistent
Covariance Matrix’. *Econometrica* 55 (3): 703–8.
<https://doi.org/10.2307/1913610>.

Statutory Instruments. 1982. *The Motor Vehicles (Wearing of Seat Belts)
Regulations 1982*.
<https://www.legislation.gov.uk/uksi/1982/1203/contents/made>.
