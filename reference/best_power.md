# Chance of each decision at a planned size

Simulates the experiment many times, fits each simulated data set, and
counts how often each decision comes out: better, worse, practically
equivalent or undecided (Kruschke & Liddell, 2018). Power is the share
of the decision you hope for; the other shares say how often a repeat of
the experiment would disagree with it. Each share comes with a 95%
highest density interval, because it is itself estimated from `n_sims`
simulations.

## Usage

``` r
best_power(
  n = NULL,
  difference = NULL,
  sd = 1,
  nu = Inf,
  rope = NULL,
  better = c("higher", "lower"),
  family = c("student", "mean", "binomial", "count"),
  rate = NULL,
  dispersion = NULL,
  correlation = NULL,
  fit = NULL,
  plan = NULL,
  n_sims = 200,
  threshold = defaults$decision_threshold,
  priors = best_priors(),
  sampler = best_sampler(),
  seed = 1
)
```

## Arguments

- n:

  Rows per arm. Ignored with `plan`, which sets it.

- difference:

  True difference, treatment minus reference. Several numbers, one per
  treatment, plan a test with more than two arms. Or a design prior,
  such as `prior_normal(0.5, 0.2)`: each simulated test then draws its
  own true difference, and the shares become the assurance, the chance
  of each decision averaged over what is believed about the effect
  before the test (O'Hagan et al., 2005). The design prior describes the
  effect; the analysis prior, `priors`, is the one the fits use, and the
  two need not match.

- sd:

  Scale of the outcome in each arm.

- nu:

  Normality of the outcome; `Inf` simulates normal data.

- rope:

  Region of practical equivalence. With `plan`, the plan's.

- better:

  `"higher"` or `"lower"`.

- family:

  `"student"`, `"mean"` for the means of values of any shape,
  `"binomial"` for conversion rates, or `"count"` for counts of events
  per unit. With a plan, the plan's family.

- rate:

  For conversion rates, the rate of the reference arm; the treatment
  converts at `rate + difference`. For counts, the mean count of the
  reference arm; the treatment's mean is `rate + difference`.

- dispersion:

  For counts, the dispersion `phi` of the negative binomial: the
  variance of a count with mean `m` is `m + m^2 / phi`. `Inf` simulates
  Poisson counts. A pilot fit of the count family (`fit`) holds its own.

- correlation:

  Correlation between the outcome and a covariate measured before the
  test, from 0 up to 1. Each simulated experiment gets such a covariate
  and is analysed adjusted for it, as with CUPED (Deng et al., 2013).
  With `plan`, the plan's covariates and correlation are used.

- fit:

  A
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  of a pilot study to simulate from, in place of `difference`, `sd` and
  `nu`. Fits of the Student-t, mean, binomial and count families; the
  simulated tests are analysed with the family of the pilot. Rates
  measured on the same units are refused, since the simulations draw
  separate arms.

- plan:

  A
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  to run each simulated experiment with.

- n_sims:

  Number of simulated experiments.

- threshold:

  Posterior probability a decision needs, without `plan`.

- priors, sampler:

  As in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- seed:

  Seed of the simulations.

## Value

A tibble of class `best2_power` with one row per decision: `decision`,
`probability` and its interval `lower` and `upper`. With a plan, the
attribute `rows` holds the expected and largest rows per arm. With a
nonzero `difference`, the attribute `errors` holds the Type S error rate
(the share of "better" or "worse" decisions against the sign of the true
difference) and the exaggeration ratio (how many times the true
difference the estimates of the right decisions were), as defined by
Gelman and Carlin (2014). Exaggeration above 1 means the winners of
tests this size overstate their effect; see
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md).

With several treatments, a tibble of class `best2_power_arms` with one
row per treatment and decision: `arm`, `difference`, `decision`,
`probability`, `lower` and `upper`. The attribute `test` is a tibble
with the same columns for the whole test: `picks_best`, `any_better` and
`false_better`.

## Details

Data are simulated from a difference, an SD and a normality `nu`, or,
with `fit`, from the posterior of a pilot study: each simulation draws
the centers, scales and `nu` from it, so the uncertainty of the pilot is
carried into the power. With `plan`, each simulated experiment is run
look by look with
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
and the result includes the expected and the largest number of rows per
arm.

Power belongs before the experiment. Computed afterwards from the
observed difference, it is a function of the p-value alone, \\1 - \beta
= \Phi(z\_{1 - p/2} - z\_{1 - \alpha/2})\\, so it says nothing the
result did not, and in an experiment planned with 3% power a p-value of
0.009 turns into a "post-hoc power" of 74% (Kohavi et al., 2022, sec.
5). A pilot is a different case: its posterior, passed as `fit`, carries
the uncertainty of the effect into the power of the next experiment.

With several treatments the question changes from "will we see it?" to
"will we pick the right one?", so the result adds how often the arm that
looks best is the one that is best, how often some treatment is declared
better, and how often a treatment that does not beat the ROPE is
declared better. The last one grows with the number of treatments: each
has its own chance to be lucky.

The fits are shared out among the cores by background processes of R, or
among the workers of
[`future::plan()`](https://future.futureverse.org/reference/plan.html)
when you set one. `best_sampler(cores = 1)` keeps them in this process.

## Formulas

Without `fit`, each simulated experiment draws \\n\\ rows per arm,
\$\$y\_{\mathrm{ref}} = \sigma\varepsilon, \qquad y\_{\mathrm{trt}} =
\Delta + \sigma\varepsilon, \qquad \varepsilon \sim t\_\nu,\$\$ and with
`fit`, \\(\mu_k, \sigma_k, \nu)\\ come from one posterior draw of the
pilot per experiment (Kruschke & Liddell, 2018, fig. 12, pp. 202-203).
With `correlation` \\\rho\\, the first covariate is \\\rho z_i +
\sqrt{1 - \rho^2}\\ e_i\\, with \\z_i\\ the outcome standardized within
its arm and \\e_i \sim N(0, 1)\\, so adjusting for it removes \\\rho^2\\
of the outcome variance (Deng et al., 2013, sec. 3.2). If \\k\\ of \\S\\
experiments reach a decision, its probability has the posterior
\\\mathrm{Beta}(1 + k, 1 + S - k)\\ under a uniform prior, and the
interval is its 95% HDI (Kruschke, 2013, p. 583). For a true difference
\\\Delta \ne 0\\, let \\D\\ be the experiments that decide "better" or
"worse" and \\D^+\\ those among them that decide in the direction of
\\\Delta\\. Then \$\$\mathrm{Type\\ S} = 1 - \frac{\|D^+\|}{\|D\|},
\qquad \mathrm{Type\\ M} = \frac{1}{\|D^+\|} \sum\_{d \in D^+}
\frac{\|\hat\Delta_d\|}{\|\Delta\|}\$\$ (Gelman & Carlin, 2014, p. 643).

## References

Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
type S (sign) and type M (magnitude) errors. *Perspectives on
Psychological Science, 9*(6), 641-651.
[doi:10.1177/1745691614551642](https://doi.org/10.1177/1745691614551642)

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. In *Proceedings of the Sixth ACM International Conference on Web
Search and Data Mining* (pp. 123-132).
[doi:10.1145/2433396.2433413](https://doi.org/10.1145/2433396.2433413)

O'Hagan, A., Stevens, J. W., & Campbell, M. J. (2005). Assurance in
clinical trial design. *Pharmaceutical Statistics, 4*(3), 187-201.
[doi:10.1002/pst.175](https://doi.org/10.1002/pst.175)

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
[doi:10.1145/3534678.3539160](https://doi.org/10.1145/3534678.3539160)

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Kruschke, J. K., & Liddell, T. M. (2018). The Bayesian New Statistics:
Hypothesis testing, estimation, meta-analysis, and power analysis from a
Bayesian perspective. *Psychonomic Bulletin & Review, 25*(1), 178-206.
[doi:10.3758/s13423-016-1221-4](https://doi.org/10.3758/s13423-016-1221-4)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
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
# 5 simulations keep the example short; use 200 or more for a plan.
best_power(n = 200, difference = 0.5, sd = 1, rope = 0.2, n_sims = 5)
#> Chance of each decision, from 5 simulated experiments
#> 
#>   better       >99%  (95% HDI 61% to >99%)
#>   equivalent    <1%  (95% HDI <1% to 39%)
#>   undecided     <1%  (95% HDI <1% to 39%)
#>   worse         <1%  (95% HDI <1% to 39%)
#> 
#> Among decisive tests: <1% decided against the sign of the true difference (Type S), and the estimates of the right decisions were 1.05 times the true difference (Type M; Gelman & Carlin, 2014).
# }
```
