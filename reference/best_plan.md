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
  family = c("student", "binomial"),
  looks = NULL,
  threshold = defaults$decision_threshold,
  baseline = NULL,
  sd = NULL,
  allocation = NULL,
  guardrails = NULL,
  priors = best_priors(),
  sampler = best_sampler(),
  seed = 1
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

  `"student"` or `"binomial"` for conversion rates, as in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  For conversion rates, `baseline` holds 0/1 outcomes from before the
  experiment and the ROPE is in proportions.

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

## See also

Other planning:
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)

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
#>   Prior on the difference: 95% of the prior lies between -4.8 and 4.8, centred on no difference. It counts as about 2 rows per arm of data.
#>   Seed 1, plan 86229ad4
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
