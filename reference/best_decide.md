# Decide whether the difference matters

Compares each treatment with the reference against the region of
practical equivalence (ROPE), the differences too small to matter.

## Usage

``` r
best_decide(
  fit,
  rope = fit$rope,
  rule = c("rope", "hdi_rope"),
  threshold = defaults$decision_threshold,
  mass = 0.95,
  cost_ratio = NULL,
  ignore_srm = FALSE,
  history = NULL,
  planned_n = NULL,
  cost = NULL,
  bias = NULL
)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- rope:

  Region of practical equivalence in outcome units, one positive number
  or two limits. Defaults to the ROPE given to
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  Set it before looking at the results.

- rule:

  `"rope"` or `"hdi_rope"`, described above.

- threshold:

  Probability a zone must exceed for a decision with `rule = "rope"`.

- mass:

  Probability of the highest density interval with `rule = "hdi_rope"`.

- cost_ratio:

  Optional. How many times worse a wrong decision is than no decision, a
  number of at least 1. It sets `threshold` to
  `cost_ratio / (1 + cost_ratio)`; give one or the other. Two numbers
  set apart the cost of a wrong difference and that of a wrong
  equivalence.

- ignore_srm:

  If `FALSE` (default), a fit whose arm sizes failed the sample ratio
  check (`allocation` in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  p below 0.001) gets the decision `"invalid"`. A broken assignment
  biases every estimate, so the cause comes first (Fabijan et al.,
  2019). Set `TRUE` only once the cause is known and harmless.

- history:

  Optional result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  from past tests of the same metric, in the units of the difference.
  The decision then gains `p_as_large`, the share of the effects of new
  tests, as the past ones predict them, at least as large as this
  estimate; below 1% the print asks to check the implementation, the
  logging and the sample ratio before acting, since surprising results
  need stronger evidence (Kohavi et al., 2022, sec. 3).

- planned_n:

  Optional planned rows per arm. When the smaller arm holds less than
  90% of it, the decision warns that this is an early look, where a rule
  meant for one analysis at the planned size has no error rate
  (Schultzberg & Frånberg, 2026).

- cost:

  Optional. The smallest gain per row that pays for the change, in
  outcome units, as in
  [`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
  and
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).
  The decision then gains `net_gain`, `action` and `expected_regret`.

- bias:

  Optional. The bias that more rows don't remove: the result of
  [`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
  or its SD in outcome units. Every probability, interval and loss of
  the decision then includes it.

## Value

A tibble of class `best2_decision` with one row per contrast: the ROPE,
the probability below, inside and above it, the decision (`"better"`,
`"worse"`, `"equivalent"`, `"undecided"` or `"invalid"`, from the side
of the treatment, using `better` from
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)),
a sentence stating it, the expected loss of choosing each arm in outcome
units, `skeptical`, the decision under a skeptical prior, `skeptical_p`,
the p-value of the data under that prior, the limits of the highest
density interval of the difference (`lower`, `upper`), `rope_distance`
and `at_edge`. With `cost`, also the expected gain less the cost
(`net_gain`), the `action` with the larger expected value (`"act"` or
`"keep"`), `expected_regret`, what that action is expected to lose
against the best one, per row, and `break_even`, `TRUE` when the whole
interval of the net gain lies within a tenth of the ROPE's width of
zero. The attribute `looks` counts earlier decisions on the same
experiment with fewer rows in this session.

## Details

Two rules are available:

- `"rope"` (default) decides when more than `threshold` of the posterior
  lies in one zone: below the ROPE, inside it, or above it. With a
  threshold of 0.95 it acts only when the same action has the smaller
  expected loss for every ratio of the costs of the two errors between
  1/19 and 19, and withholds the decision otherwise (Schwaferts &
  Augustin, 2020, section 3.3, where the zones are inside and outside
  the ROPE; best2 applies the rule to each of the three zones). The
  probabilities do not depend on the scale of the effect (Etz et al.,
  2024).

- `"hdi_rope"` is the rule of Kruschke (2018): decide when the highest
  density interval with probability `mass` lies entirely in one zone.
  Its answer can change with the scale on which the interval is
  computed.

`cost_ratio` states the stakes directly: how many times worse a wrong
decision is than no decision. A decision then needs a posterior
probability of `cost_ratio / (1 + cost_ratio)`, the Bayes rule for two
actions with those costs (Koenker & Gu, 2026, sec. 7.1, p. 119). The
default threshold of 0.95 is `cost_ratio = 19`. Schwaferts and Augustin
(2020, p. 16) criticize that number as arbitrary and ask for the range
of cost ratios of the real decision. Two ratios give it:
`cost_ratio = c(19, 4)` asks 95% to say that the treatment differs and
80% to say that it is equivalent (their eqs. 11 and 12).

The column `skeptical` gives the decision of a reader whose prior on the
difference is normal around 0 with the limit of the ROPE as its SD, the
skeptical prior of
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md).
When a treatment is better or worse under the prior of the fit and this
reader would not decide so, the print says it: the conclusion then rests
on the prior, and Kruschke (2021, p. 1288) asks to report it. The
skeptical posterior is computed from the normal approximation of the
likelihood of the difference, with `rule = "rope"`. A prior that you
chose for the fit has no part in it.

With a small ROPE that prior is narrow, and the data can contradict it.
The column `skeptical_p` is the prior predictive p-value of Box (1980):
how often an estimate would fall as far from 0 as yours if the skeptical
prior were right. Held (2019, sec. 3) judges a skeptical prior with it.
Below 0.01 the print says that the data contradict that reader's prior.

Neither rule controls the false positive rate when the data are checked
repeatedly; use a plan from
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
for that. Deciding again each time new data arrive, and stopping at the
first decision, is peeking: a posterior probability keeps its meaning
under such stopping only when the prior is the true distribution of
effects (Deng, Lu & Chen, 2016), and with the default or other
convenient priors the guarantee breaks down (de Heide & Grunwald, 2021).
The plans of
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
fix the looks and their rules in advance and have measured error rates.

The expected losses are reported to compare the arms, not to stop on:
stopping as soon as the expected loss of shipping is small ships changes
with no effect about half the time under a flat prior, which is a good
rule only if a launch with no effect costs nothing (Spotify Engineering,
2026). In the simulations of Schultzberg and Frånberg (2026, table 2),
with a check after every pair of rows up to 5,000 per arm and no effect,
a flat-prior rule P(B \> A) \> 0.95 declared B the winner 45% of the
time and expected-loss stopping 50%; stopping on a Bayes factor with a
proper prior kept the rate at 3.9%. A call of `best_decide()` on an
experiment decided before with fewer rows warns about it.

## Large samples

With enough rows the posterior sits on one side of every limit, and
three questions are left.

How far from the limit is the effect? `rope_distance` is the distance
between the interval and the nearer limit of the ROPE, in widths of the
ROPE, and 0 when the interval crosses a limit. `at_edge` marks a
decision whose whole interval lies within a tenth of a width of one
limit, on either side. The rule is sure of it, and the effect is still
about as large as the smallest one that you said matters.

Does it pay? With `cost`, the smallest gain per row that pays for the
change, the decision gains the action with the larger expected value:
act when the expected gain is larger than the cost. Each effect counts
for its size, so an effect on the limit has no jump: either action gives
nearly the same, and the print says it. This rule has no error rate.
With a cost of 0 and no effect it acts half the time, so set the cost of
the launch and its upkeep. It gains more than the rule of the ROPE when
the prior is that of the real effects
([`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
takes it from past tests). The default prior is almost flat, and with
small tests it acts on luck: in `validation/expected-value.R`, with 100
rows per arm, it gained less than the rule of the ROPE. The print warns
when that can matter.

Is the estimate itself right? More rows reduce the sampling error and
leave the bias of the assignment, the logging and the analysis as it was
(Schuemie et al., 2018). `bias` adds it to the uncertainty of the
difference.

The probabilities are summaries of the posterior under a stated rule,
not evidence that an effect is exactly zero (Rouder et al., 2018).

## Formulas

Write \\\Delta\\ for the difference (treatment minus reference) and
\\\[L, U\]\\ for the ROPE. From the posterior draws,
\$\$p\_{\mathrm{lower}} = P(\Delta \< L \mid y), \quad
p\_{\mathrm{inside}} = P(L \le \Delta \le U \mid y), \quad
p\_{\mathrm{higher}} = P(\Delta \> U \mid y).\$\$ The `"rope"` rule
decides for the zone whose probability exceeds `threshold` (Schwaferts &
Augustin, 2020). With `cost_ratio` \\k\\, `threshold` is \\k/(1 + k)\\,
where acting wrongly costs \\k\\ and waiting costs 1 (Koenker & Gu,
2026, sec. 7.1, p. 119). The `"hdi_rope"` rule decides when the HDI of
mass `mass` lies inside one zone (Kruschke, 2018). When higher is
better, the expected losses are \$\$\mathrm{loss}\_{\mathrm{treatment}}
= E\[\max(0, -\Delta) \mid y\], \quad
\mathrm{loss}\_{\mathrm{reference}} = E\[\max(0, \Delta) \mid y\],\$\$
the expected shortfall of choosing each arm, in outcome units; the signs
swap when lower is better.

## References

Box, G. E. P. (1980). Sampling and Bayes' inference in scientific
modelling and robustness. *Journal of the Royal Statistical Society:
Series A, 143*(4), 383-430.
[doi:10.2307/2982063](https://doi.org/10.2307/2982063)

Held, L. (2019). The assessment of intrinsic credibility and a new
argument for p \< 0.005. *Royal Society Open Science, 6*(3), 181534.
[doi:10.1098/rsos.181534](https://doi.org/10.1098/rsos.181534)

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280.
[doi:10.1177/2515245918771304](https://doi.org/10.1177/2515245918771304)

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
Human Behaviour, 5*, 1282-1291.
[doi:10.1038/s41562-021-01177-7](https://doi.org/10.1038/s41562-021-01177-7)

Spotify Engineering (2026). Why Spotify is not using Bayesian A/B
testing.
<https://engineering.atspotify.com/2026/9/why-spotify-is-not-using-bayesian-a-b-testing/>

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
[doi:10.1145/3534678.3539160](https://doi.org/10.1145/3534678.3539160)

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
[doi:10.48550/arXiv.2608.12949](https://doi.org/10.48550/arXiv.2608.12949)

Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L.,
& Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online
controlled experiments: A taxonomy and rules of thumb for practitioners.
In *Proceedings of the 25th ACM SIGKDD International Conference on
Knowledge Discovery & Data Mining* (pp. 2156-2164).
[doi:10.1145/3292500.3330722](https://doi.org/10.1145/3292500.3330722)

Schuemie, M. J., Hripcsak, G., Ryan, P. B., Madigan, D., & Suchard, M.
A. (2018). Empirical confidence interval calibration for
population-level effect estimation studies in observational healthcare
data. *Proceedings of the National Academy of Sciences, 115*(11),
2571-2577.
[doi:10.1073/pnas.1708282114](https://doi.org/10.1073/pnas.1708282114)

Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions
of practical equivalence (ROPE): Foundations* (Technical Report No.
235). Department of Statistics, LMU Munich.
<https://epub.ub.uni-muenchen.de/74222/>

de Heide, R., & Grunwald, P. D. (2021). Why optional stopping can be a
problem for Bayesians. *Psychonomic Bulletin & Review, 28*(3), 795-812.
[doi:10.3758/s13423-020-01803-x](https://doi.org/10.3758/s13423-020-01803-x)

Deng, A., Lu, J., & Chen, S. (2016). Continuous monitoring of A/B tests
without pain: Optional stopping in Bayesian testing. In *2016 IEEE
International Conference on Data Science and Advanced Analytics* (pp.
243-252).
[doi:10.1109/DSAA.2016.33](https://doi.org/10.1109/DSAA.2016.33)

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Rouder, J. N., Haaf, J. M., & Vandekerckhove, J. (2018). Bayesian
inference for psychology, part IV: Parameter estimation and Bayes
factors. *Psychonomic Bulletin & Review, 25*(1), 102-113.
[doi:10.3758/s13423-017-1420-7](https://doi.org/10.3758/s13423-017-1420-7)

Etz, A., Chávez de la Peña, A. F., Baroja, L., Medriano, K., &
Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
incoherent but we can fix it. *Psychological Methods*.
[doi:10.1037/met0000660](https://doi.org/10.1037/met0000660)

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
best_decide(fit)
#> = drug and placebo are practically equivalent: the difference is within -2 and
#>   2 (probability 98%).
#> The 95% HDI is 0.024 ROPE widths inside the limit (drug - placebo).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope          -2          2       0    0.983   0.0168 equivale…
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
best_decide(fit, rope = 0.5)
#> For drug - placebo, practical equivalence can't be shown with this much data.
#> ℹ The 95% HDI is wider than the ROPE. It would need about 146 rows per arm at
#>   this spread; there are 42 and 47.
#> ! Undecided: no zone holds more than 95% (below <1%, inside 13%, above 87%).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope        -0.5        0.5 0.00075    0.126    0.873 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
# A wrong launch costs 4 times as much as waiting: threshold 0.8.
best_decide(fit, cost_ratio = 4)
#> = drug and placebo are practically equivalent: the difference is within -2 and
#>   2 (probability 98%).
#> The 95% HDI is 0.024 ROPE widths inside the limit (drug - placebo).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope          -2          2       0    0.983   0.0168 equivale…
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
# The drug pays for itself from a gain of 0.8 points per person.
best_decide(fit, cost = 0.8)
#> = drug and placebo are practically equivalent: the difference is within -2 and
#>   2 (probability 98%).
#> The 95% HDI is 0.024 ROPE widths inside the limit (drug - placebo).
#> Expected value (drug - placebo): act. The expected gain is 1.02 per row and the
#>   cost 0.8; this choice is expected to lose 0.0927 against the best one.
#> ! The default prior expects large effects, so with few rows this rule acts on
#>   luck (drug - placebo). Take the prior from past tests: best_shrink() and
#>   as_prior().
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 20
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope          -2          2       0    0.983   0.0168 equivale…
#> # ℹ 12 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>, net_gain <dbl>, action <chr>,
#> #   expected_regret <dbl>, break_even <lgl>
# }
```
