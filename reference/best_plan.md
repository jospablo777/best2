# Plan an experiment before it starts

Fixes in advance everything that decides the result: the outcome and the
arms, the ROPE and where it came from, the planned size, the looks and
their rules, the guardrails, the priors and the scale they are set on,
and the seed. Decisions fixed before the data keep their error rates
(Kruschke, 2018), and
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
applies the plan at each look.

## Usage

``` r
best_plan(
  outcome,
  group,
  reference,
  rope,
  n,
  better = c("higher", "lower"),
  family = c("student", "mean", "binomial", "count"),
  looks = NULL,
  threshold = defaults$decision_threshold,
  baseline = NULL,
  sd = NULL,
  covariates = NULL,
  correlation = NULL,
  allocation = NULL,
  guardrails = NULL,
  priors = best_priors(),
  sampler = best_sampler(),
  seed = 1,
  cap = NULL,
  treatments = 1
)
```

## Arguments

- outcome, group:

  Names of the outcome and group columns.

- reference:

  The reference arm.

- rope:

  Region of practical equivalence: one positive number or two limits, in
  outcome units. A
  [`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
  row also records its origin.

- n:

  Planned rows per arm at the last look.

- better:

  `"higher"` or `"lower"`: which direction is an improvement.

- family:

  `"student"`, `"mean"` for the means of values of any shape, such as
  revenue, `"binomial"` for conversion rates, or `"count"` for counts of
  events per unit, as in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  For conversion rates, `baseline` holds 0/1 outcomes from before the
  experiment and the ROPE is in proportions. For counts, `baseline`
  holds counts from before the experiment: their SD sets the operating
  characteristics, and their mean fixes the centre of the prior on the
  log rate for every look.

- looks:

  Interim looks from
  [`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md).
  `NULL` plans one look at the end, with rule `threshold`.

- threshold:

  Posterior probability a decision needs in a plan without interim
  looks.

- baseline:

  Outcome values from before the experiment. Their mean and SD fix the
  scale of the priors for every look, and the SD sets the operating
  characteristics.

- sd:

  Outcome SD, when `baseline` is not available.

- covariates:

  Names of columns measured before assignment, such as the outcome in
  the weeks before the test, to adjust every look for, as in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  (CUPED). They are fixed in the plan, since covariates chosen after
  seeing the data can bias the result.

- correlation:

  Expected correlation between the outcome and the covariates, from 0 up
  to 1, for example the correlation between two past weeks of the
  outcome for the same users. Adjustment shrinks the SD of the outcome
  by `sqrt(1 - correlation^2)` (Deng et al., 2013), and the operating
  characteristics use that SD. `NULL` (default) counts no gain.

- allocation:

  Planned share of each arm, for the sample ratio check.

- guardrails:

  Metrics that must not get worse, from
  [`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md).

- priors, sampler:

  As in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- seed:

  Seed for every fit of the plan.

- cap:

  Limits fixed before the test that every value of the outcome is capped
  at in each look: one number (the upper limit), two numbers (lower and
  upper, `NA` for none), or the result of
  [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
  whose recommended version is used. `baseline` is capped the same way.
  Fixed in the plan, the cap can't be chosen after seeing the result,
  which raised false positives to 43% when done arm by arm (André,
  2022).

- treatments:

  Number of treatments compared with the reference. With more than one,
  the error rate of the plan is split evenly among them, so the chance
  that any useless treatment ships stays at that rate.

## Value

An object of class `best2_plan`.

## Details

The plan reports its operating characteristics: for differences of 0, at
each ROPE limit and at twice the upper limit, the probability that the
experiment ships, stops for harm, stops as equivalent or ends undecided,
and the expected rows per arm. They come from 20,000 simulated
experiments under the normal approximation, so they need the outcome SD,
from `baseline` or `sd`.

At each look the actions are:

- ship: the treatment is better by more than the ROPE, with posterior
  probability above the rule of the look;

- stop for harm (two-sided plans): worse by more than the ROPE;

- stop as equivalent: above the lower limit and below the upper one,
  each with probability above the rule (two one-sided rules);

- undecided: the last look decided nothing.

## Formulas

With outcome SD \\\sigma\\, correlation \\\rho\\ with the covariates (0
without them) and \\n_k\\ rows per arm at look \\k\\, the plan uses
\$\$\sigma\_{\mathrm{adj}} = \sigma\sqrt{1 - \rho^2}, \qquad SE_k =
\sigma\_{\mathrm{adj}}\sqrt{2/n_k}\$\$ (Deng et al., 2013, sec. 3.2).
For a true difference \\\Delta\\ each simulated experiment draws the
estimates at the looks as running means of independent increments, so
they are correlated as in one experiment: \$\$\hat\Delta_k = \Delta +
\sigma\_{\mathrm{adj}}\sqrt{2}\\ \frac{S_k}{n_k}, \qquad S_k - S\_{k-1}
\sim N(0, n_k - n\_{k-1}).\$\$ With the ROPE \\\[L, U\]\\ the
probabilities at each look are those of a normal posterior under a flat
prior, \$\$P(\Delta \> U \mid y) = \Phi\\\left(\frac{\hat\Delta_k -
U}{SE_k} \right), \qquad P(\Delta \< L \mid y) = \Phi\\\left(\frac{L -
\hat\Delta_k}{SE_k}\right),\$\$ and the actions above compare them with
the threshold of the look. The operating characteristics are the shares
of 20,000 experiments ending in each action, and the expected rows per
arm is the mean of \\n_k\\ at the look where each stopped.

## References

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. In *Proceedings of the Sixth ACM International Conference on Web
Search and Data Mining* (pp. 123-132).
[doi:10.1145/2433396.2433413](https://doi.org/10.1145/2433396.2433413)

André, Q. (2022). Outlier exclusion procedures must be blind to the
researcher's hypothesis. *Journal of Experimental Psychology: General,
151*(1), 213-223.
[doi:10.1037/xge0001069](https://doi.org/10.1037/xge0001069)

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280.
[doi:10.1177/2515245918771304](https://doi.org/10.1177/2515245918771304)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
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
plan <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(4), baseline = checkout$minutes_before
)
plan
#> Plan for minutes: arm against old
#>   ROPE: -0.25 to 0.25 (lower is better)
#>   Rows per arm at the last look: 800
#>   4 looks (O'Brien-Fleming spending, two-sided, alpha 0.05): rules 0.9999+, 0.9985, 0.9908, 0.9780
#>   Prior on the difference: 95% of the prior lies between -12 and 12, centred on no difference. It counts as less than 1 row per arm of data.
#>   Seed 1, plan ae8293b3
#> 
#> What the plan does, from 20,000 simulated experiments:
#>  difference  ship  harm equivalent undecided rows per arm
#>        -0.5 52.2%  0.0%       0.0%     47.8%          731
#>       -0.25  2.9%  0.0%       0.2%     96.9%          798
#>           0  0.0%  0.0%       1.7%     98.3%          800
#>        0.25  0.0%  2.6%       0.2%     97.1%          798
#>         0.5  0.0% 52.3%       0.0%     47.7%          732
#> 
#> best_assumptions(plan) lists what the plan assumes; best_power(plan = plan) checks it with the plan's model.
#> 
```
