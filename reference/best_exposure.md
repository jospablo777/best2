# The effect by days since the first exposure

People react to a change because it is a change. Some are curious and
click everything for a week (novelty); some miss the old page and do
worse until they learn the new one (aversion, or primacy). Both fade,
and a test that averages the first days with the rest reports neither
the first impression nor what stays (Hohnhold et al., 2015; Sadeghi et
al., 2022). `best_exposure()` lines up every unit at its own first day,
shows the difference on each day since then, finds the day from which it
no longer seems to move, and estimates the effect that will stay. Monzo
followed a new home screen this way: the time of a session rose 11% by
day 2 and settled by day 14 (Bryant, 2024).

## Usage

``` r
best_exposure(data, outcome, group, unit, day, reference = NULL, window = NULL)
```

## Arguments

- data:

  A data frame with one row per unit and day.

- outcome:

  Numeric column with the outcome of that day.

- group:

  Column with the arm. Two arms.

- unit:

  Column that identifies the unit, such as a user.

- day:

  Days since the unit's first exposure, a whole number: 0 is the day it
  first met the change, or would have met it in the reference arm, and
  negative days come before. Or a date, and then each unit's first date
  is its day 0.

- reference:

  The reference arm. Default, the first level or the first value in
  sorted order.

- window:

  Last day to show. Default, the last day that at least half of the
  units reached.

## Value

A tibble of class `best2_exposure` with one row per `day`: `estimate`,
`std_error`, `lower` and `upper` (95%). The attribute `effect` is a
tibble with the average effect over the `"whole window"`, the
`"first days"` before it settled, the days once it `"settled"`, and the
`"lasting"` effect with its 95% credible interval; `half_life` the
median number of days in which the first impression halves; `curve` the
fitted effect on each day; `settles` is the day, or `NA` if the effect
was still moving at the end; `p_change` the p-value for a constant
effect; `p_before` for no difference before the exposure; and
`p_complete` for equal shares of complete units.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the days.

## Details

The effect that stays is the number to take to a decision. A plateau in
the chart can be a slow slope: in our simulations of two weeks with a
novelty that halves every five days, the average of the days that looked
settled held the true lasting effect in 13% of the tests. So the
function models the fading and lets it be as slow as the data allow. The
interval is then wider when the novelty may not be over, which is the
sign to run longer.

[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
reads the calendar: weekends, a campaign, an outage. `best_exposure()`
reads the age of each unit in the test. A test where people join every
day mixes the two, so look at both.

Only units seen on every day of the window are used, so each day
compares the same people. Otherwise a day would differ from the next one
because other units are in it. If the change makes people leave, the
units that stay are no longer comparable between the arms: the function
compares the share of complete units in the arms and warns when they
differ.

Days before the exposure, with negative numbers, are a test of the
comparison itself. Nothing had changed yet, so the difference must be
near zero. Staged rollouts often fail here, since the first units to
receive a new version are the most active ones (Weber, 2017).

## Formulas

With \\y\_{id}\\ the outcome of unit \\i\\ on day \\d\\, the vector of
daily differences \\\hat\delta\\ has covariance \\V = S_t / n_t + S_r /
n_r\\, with \\S\\ the covariance matrix of the days within each arm,
since the days of one unit are correlated. From day \\s\\ to the last,
the differences agree when \$\$Q_s = (\hat\delta_s - \bar\delta_s
1)^\top V_s^{-1} (\hat\delta_s - \bar\delta_s 1) \sim \chi^2\_{m -
1},\$\$ with \\m\\ the number of days and \\\bar\delta_s\\ their
generalized least squares mean. The effect settles on the first day
whose \\Q_s\\ has a p-value above 0.05 and from which the differences
have no slope (generalized least squares, p above 0.2). The `"settled"`
row is the difference between the arms of each unit's mean over those
days, at least three. It describes the days, and it does not count the
uncertainty about the settling day.

The lasting effect comes from the model \$\$\hat\delta \sim N(\lambda +
\alpha\\ 2^{-d/h}, V),\$\$ where \\\lambda\\ is what stays and
\\\alpha\\ a first impression, for good or for bad, that halves every
\\h\\ days. Hohnhold et al. (2015) and Sadeghi et al. (2022) describe
user learning with a decay like this one. \\\lambda\\ has a flat prior,
\\\alpha\\ a normal prior around 0 and \\h\\ goes from half a day to
half of the window. The width of the prior on \\\alpha\\, zero included,
and \\h\\ are averaged over a grid with the weights that the data give
them, so the posterior is computed without a sampler.

## How far to trust it

The 95% interval of the lasting effect held the truth in 94% to 96% of
the tests in simulations of 15 days with novelties that halved every 1,
2, 3 and 5 days, and without novelty (`validation/exposure.R`). It can't
see a change that has not begun to fade, or one that comes later. When
the days don't follow the model (chi-square test at 1%), such as an
effect that keeps growing, no lasting effect is given.

## References

Bryant, K. (2024, April 26). How we measured change aversion with our
new home screen. *Monzo blog*.
<https://monzo.com/blog/how-we-measured-change-aversion-with-our-new-home-screen>

Hohnhold, H., O'Brien, D., & Tang, D. (2015). Focusing on the long-term:
It's good for users and business. In *Proceedings of the 21th ACM SIGKDD
International Conference on Knowledge Discovery and Data Mining* (pp.
1849-1858).
[doi:10.1145/2783258.2788583](https://doi.org/10.1145/2783258.2788583)

Sadeghi, S., Gupta, S., Gramatovici, S., Lu, J., Ai, H., & Zhang, R.
(2022). Novelty and primacy: A long-term estimator for online
experiments. *Technometrics, 64*(4), 524-534.
[doi:10.1080/00401706.2022.2124309](https://doi.org/10.1080/00401706.2022.2124309)

Weber, B. (2017, January 16). A/B testing using staged rollouts. *Game
Developer*.
<https://www.gamedeveloper.com/business/a-b-testing-using-staged-rollouts>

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
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
set.seed(1)
visits <- expand.grid(user = 1:600, day = -3:13)
visits$arm <- ifelse(visits$user %% 2 == 0, "new", "old")
habit <- rnorm(600, 20, 4)
curiosity <- ifelse(visits$day < 0, 0, 1 + 4 * exp(-visits$day / 2))
visits$minutes <- habit[visits$user] + rnorm(nrow(visits), 0, 4) +
  ifelse(visits$arm == "new", curiosity, 0)
exposure <- best_exposure(visits, minutes, arm, user, day, reference = "old")
exposure
#> minutes: new minus old by days since the first exposure
#> The effect moved at first and settled on day 5.
#> 
#>   whole window days 0 to 13: 2.11, 95% CI [1.45, 2.77]
#>   first days   days 0 to 4: 3.16, 95% CI [2.45, 3.86]
#>   settled      days 5 to 13: 1.53, 95% CI [0.851, 2.2]
#>   what stays  : 1.47, 95% HDI [0.73, 2.16]; the first impression halves every 2.0 days
#>   Before the exposure the arms looked alike (p = 0.16).
#>   Seen on every day: 100% of old and 100% of new
autoplot(exposure)
```
