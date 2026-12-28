# Write up a fit for a paper or a report

Writes the paragraphs a reader needs to judge and repeat the analysis,
following the Bayesian analysis reporting guidelines (Kruschke, 2021):
the data and the question, the model, the priors and why they were
chosen, the software and sampler settings, convergence, the estimate
with its interval, the ROPE and the decision, and the sensitivity to the
prior. The text states facts and leaves the conclusion to the author.

## Usage

``` r
best_report(
  fit,
  decision = NULL,
  sensitivity = NULL,
  check = NULL,
  mass = 0.95,
  plan = NULL
)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- decision:

  The result of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  for `fit`, or `NULL`.

- sensitivity:

  The result of
  [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  for `fit`, or `NULL`.

- check:

  The result of
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  for `fit`, or `NULL`.

- mass:

  Probability mass of the reported intervals.

- plan:

  The plan from
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  the test followed, or `NULL`. With it, the report says when the plan
  was fixed (its time and hash), what it set in advance, whether the
  data reached the planned size, and the error rates of the plan from
  its simulations: the facts a reader needs to see that the analysis was
  not chosen after the data.

## Value

A character vector of class `best2_report`, one named element per
paragraph. It prints as wrapped paragraphs;
[`format()`](https://rdrr.io/r/base/format.html) gives the paragraphs as
plain text, for example for
[`writeLines()`](https://rdrr.io/r/base/writeLines.html).

## Details

The warnings that
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
gave are part of the report (see
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)).

Pass the results of
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
and
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
to include them. Without a decision, the report gives the probability of
each ROPE zone and says that no decision rule was applied, since a
reader left without a stated rule tends to read the favourable tail
(Lohse, 2022).

## References

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
Human Behaviour, 5*, 1282-1291.
[doi:10.1038/s41562-021-01177-7](https://doi.org/10.1038/s41562-021-01177-7)

Lohse, K. (2022). In defense of hypothesis testing: A response to the
joint editorial from the International Society of Physiotherapy Journal
Editors on statistical inference through estimation. *Physical Therapy,
102*, pzac118.
[doi:10.1093/ptj/pzac118](https://doi.org/10.1093/ptj/pzac118)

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
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
best_report(fit, decision = best_decide(fit))
#> The analysis estimated the difference in the center of iq between drug (47
#> rows) and placebo (42 rows).
#> 
#> Each arm was described by a t distribution with its own center and scale; the
#> arms share the normality parameter nu, so heavy tails and outliers do not
#> distort the centers (Kruschke, 2013). The difference in centers is the quantity
#> of interest; the scales and nu are ancillary. The posterior of the centers was
#> given the sandwich covariance of the estimates, which holds for skewed values
#> too (Müller, 2013); the spread of the difference is 1.02 times that of the t
#> model alone. The model is written out in vignette("model", package = "best2").
#> 
#> The priors were weakly informative and scaled to the data (mean 101, SD 4.74):
#> the reference center Normal(101, 4.74), the difference in centers Normal(0,
#> 11.9), each scale half-normal with SD 11.9, nu followed 1 + Exponential(mean
#> 29). They are nearly flat over plausible effects and give little weight to
#> effects beyond five times the spread of the data.
#> 
#> Draws came from Stan 2.39.0 through rstan 2.39.1 in R 4.6.2, with best2 0.4.0:
#> 4 chains of 1,000 draws after 1,000 warm-up iterations (4,000 draws in all),
#> adapt_delta 0.8, seed 1. Every parameter had R-hat at most 1.002 and bulk and
#> tail effective sample sizes of at least 1,929, within the limits of R-hat below
#> 1.01 and 400 (Vehtari et al., 2021). There were no divergent transitions.
#> 
#> Posterior median and 95% highest density interval (HDI) of the difference (in
#> units of iq), drug - placebo: median 1.03 [0.12, 1.90].
#> 
#> The region of practical equivalence (ROPE) was [-2, 2] in units of iq, given to
#> the analysis as the smallest difference that matters. The decision rule picks
#> the zone that holds more than 95% of the posterior. drug and placebo are
#> practically equivalent: the difference is within -2 and 2 (probability 98%).
#> The expected loss, the average amount by which a choice falls short of the
#> better arm, was 0.00 for adopting drug and 1.02 for keeping placebo.
#> 
#> Sensitivity to the prior was not assessed (see best_sensitivity()).
#> 
#> References:
#> Kruschke, J. K. (2013). Bayesian estimation supersedes the t test. Journal of
#> Experimental Psychology: General, 142(2), 573-603.
#> https://doi.org/10.1037/a0029146
#> Müller, U. K. (2013). Risk of Bayesian inference in misspecified models, and
#> the sandwich covariance matrix. Econometrica, 81(5), 1805-1849.
#> https://doi.org/10.3982/ECTA9097
#> Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Buerkner, P.-C. (2021).
#> Rank-normalization, folding, and localization: An improved R-hat for assessing
#> convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
#> https://doi.org/10.1214/20-BA1221
#> 
# }
```
