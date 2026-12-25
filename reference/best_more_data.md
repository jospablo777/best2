# Is it worth collecting more data?

An undecided test invites one more week. `best_more_data()` puts a
number on it: what a decision today is expected to cost, how much of
that cost more rows would remove, and, given how many units the decision
will reach, the number of extra rows that earns the most.

## Usage

``` r
best_more_data(
  fit,
  reach = NULL,
  cost = 0,
  cost_per_row = 0,
  rows = NULL,
  contrast = 1
)
```

## Arguments

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with two or more arms.

- reach:

  Units still to come that the decision affects, such as the visitors of
  the next year, counting those of the extra rows. Without it only the
  value per unit is computed.

- cost:

  Smallest gain per unit that pays for the change, in outcome units. The
  default 0 ships any gain, however small.

- cost_per_row:

  Cost of collecting one more row, in outcome units.

- rows:

  Extra rows to evaluate, over both arms. By default, from a tenth of
  the rows so far up to ten times as many, or past the best number if
  that is larger, and never more than `reach`.

- contrast:

  Which treatment to compare with the reference, for fits with more than
  two arms.

## Value

A tibble of class `best2_more_data` with one row per number of extra
`rows`: `value`, the expected regret they remove per unit;
`regret_left`, what remains; `p_change`, the probability that they
change the decision; and with `reach`, `net_gain`, the total gain over
deciding now. The attributes `decision` (`"ship"` or `"keep"`), `regret`
(of deciding now, per unit) and `best_rows` (the extra rows with the
largest net gain, 0 when deciding now earns the most) hold the summary
that the print shows.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the curve.

## Details

Deciding now means taking the side with the larger expected gain. If
that side is wrong, each unit that gets it loses the difference;
averaged over the posterior, that loss is the *expected regret*. More
rows can change the decision, which lowers the regret. The expected drop
is the *value of the extra data* (expected value of sample information;
Raiffa & Schlaifer, 1961). Datadog reports both numbers for one more
week of a test (Datadog, 2026); here you get the whole curve, because
the value can stay near zero for a few rows and rise later.

Rows are not free. While the test runs, part of the traffic stays on the
worse side, and fewer units are left to enjoy the decision. With
`reach`, the net gain counts both, as in the test and roll of Feit and
Berman (2019), who show that the test that earns the most is often much
smaller than the one a hypothesis test asks for, above all when the
outcome is noisy or the population is small.

Use it to plan the next step, once, or to choose the size of a
follow-up. It has no error guarantee: asking every morning and stopping
when more data look useless is peeking. In the simulations of
Schultzberg and Frånberg (2026, table 2), stopping on a small expected
loss declared half of the useless changes winners. To look many times
use
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md).

The value rests on the prior of the fit, more than an estimate does. A
vague prior takes large effects for likely and expects to learn more
than it will. In `validation/more-data.R`, with true effects whose SD is
0.2 SDs of the outcome, a fit whose prior matched that spread kept its
promise, and the default prior promised about 1.4 times the value that
arrived. Fit with a prior from past tests
([`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
and
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md))
before you act on a small net gain; with the default prior, read the
value as an upper estimate.

The calculation assumes that the effect stays the same after the test,
that new rows look like the ones you have, and that the posterior of the
difference is close to normal.

## Formulas

Let \\a\\ be the posterior mean of the gain, the difference in the
better direction minus `cost`, and \\v\\ its variance. Deciding now
earns \\\max(a, 0)\\ per unit. The rows so far, \\N\\, give the
difference a standard error \\s\\ without the prior, so \\M\\ more rows
give an independent estimate with variance \\s_f^2 = s^2 N / M\\. Before
seeing them, the new posterior mean is normal around \\a\\ with standard
deviation \$\$\omega = \frac{v}{\sqrt{v + s_f^2}},\$\$ and the value of
the extra rows, per unit, is \$\$\mathrm{EVSI}(M) =
\omega\\\phi(\|a\|/\omega) - \|a\|\\\Phi(-\|a\|/\omega). \$\$ With
\\\omega = \sqrt{v}\\ this is the expected regret of deciding now, the
most that any amount of data can add. The decision changes with
probability \\\Phi(-\|a\|/\omega)\\.

With \\R\\ units still to come (`reach`), a share \\q\\ of the extra
rows in the treatment and `cost_per_row` \\k\\, the net gain over
deciding now is \$\$(R - M)\\(\max(a, 0) + \mathrm{EVSI}(M)) + M q a - R
\max(a, 0) - k M.\$\$ Before any data, with equal arms and no costs, its
maximum is equation (10) of Feit and Berman (2019).

## References

Datadog. (2026). *Expected regret and EVSI*. Datadog documentation.
Retrieved December 18, 2026, from
<https://docs.datadoghq.com/experiments/statistics/expected_regret_and_evsi/>

Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B
tests. *Marketing Science, 38*(6), 1038-1058.
[doi:10.1287/mksc.2019.1194](https://doi.org/10.1287/mksc.2019.1194)

Raiffa, H., & Schlaifer, R. (1961). *Applied statistical decision
theory*. Harvard University.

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
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# \donttest{
first_days <- checkout[c(1:40, 801:840), ]
fit <- best_fit(first_days, minutes, arm, better = "lower", seed = 1)
#> The values are skewed, so the t model alone is too sure about the centers. The
#> interval of "new" was widened by 13%, to the spread the data support (Müller,
#> 2013).
#> ℹ For means or totals, use `family = "mean"`.
# 20,000 checkouts are expected while this page is in use.
more <- best_more_data(fit, reach = 20000)
more
#> Today: ship new
#>   expected regret 0.13 minutes per unit, the most that more data can save
#>   85 more rows would save 0.0655 of it and change the decision with probability 23%
#>   for 20,000 units, 719 more rows earn the most: 2,130 minutes in total over deciding now
#>   With the default prior this is an upper estimate; a prior from past tests is sharper.
#>   A guide for one decision. To look again and again, use best_plan().
#> 
#> # A tibble: 41 × 5
#>     rows   value regret_left p_change net_gain
#>    <dbl>   <dbl>       <dbl>    <dbl>    <dbl>
#>  1     8 0.00313      0.127    0.0376     61.1
#>  2     9 0.00414      0.126    0.0458     81.2
#>  3    11 0.00638      0.123    0.0615    125. 
#>  4    13 0.00877      0.121    0.0757    173. 
#>  5    15 0.0112       0.119    0.0886    222. 
#>  6    18 0.0149       0.115    0.105     295. 
#>  7    21 0.0186       0.111    0.120     367. 
#>  8    24 0.0221       0.108    0.132     436. 
#>  9    28 0.0265       0.103    0.146     523. 
#> 10    33 0.0316       0.0983   0.161     625. 
#> # ℹ 31 more rows
autoplot(more)

# }
```
