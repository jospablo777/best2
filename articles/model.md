# The model and its validation

This vignette writes out the model that
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
samples, the approximations it uses for large data, and the studies that
check them.
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
points here for the formal specification. The Stan program is
`system.file("stan", "student.stan", package = "best2")`.

``` r

library(best2)
```

## Likelihood

Each arm *k* has a center $`\mu_k`$ and a scale $`\sigma_k`$. All arms
share the normality parameter $`\nu`$. For row *i* in arm *k*,

``` math
y_i \sim t_\nu\!\left(\mu_k + x_i^\top \beta_k,\ \sigma_k\right),
```

where $`x_i`$ holds the covariates, centred at their mean over all arms,
and $`\beta_k`$ is a slope vector for each arm (Lin, 2013). Without
covariates the second term is absent. Arm 1 is the reference, and the
quantities of interest are the differences $`\delta_k = \mu_k - \mu_1`$.
The scales and $`\nu`$ are ancillary.

The t distribution with small $`\nu`$ gives outliers little weight, so
the centers follow the bulk of the data (Kruschke, 2013). As $`\nu`$
grows the model becomes the normal model, and
`best_priors(nu = prior_fixed(Inf))` fixes it there. The center is the
location of a symmetric distribution, and in skewed data it differs from
the mean.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
compares the difference in centers with the difference in raw means;
[`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
covers that case.

Skewed data bring a second problem, and it took us a while to see it.
The estimate of the center is fine, but the model is too sure about it,
because it measures its own uncertainty as if the data came from a t
distribution. With 300 rows per arm from a very skewed distribution (a
gamma with shape 1/2), the 95% interval held the truth in 82% of our
tests. So after sampling,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
compares the covariance of the draws, $`H^{-1}`$, with the one that the
rows support, $`H^{-1} J H^{-1}`$, where $`J = \sum_i s_i s_i^\top`$
adds up the scores of the rows at the posterior median. This is the
sandwich covariance, and Müller (2013) shows that a posterior with it
gives better decisions when the model is wrong. Where it is wider, the
draws of the centers are stretched around their mean to match it, and a
message tells you by how much. They are never narrowed. With normal and
t data the two agree, and nothing changes.

`family = "mean"` is the same model with $`\nu = \infty`$. Its centers
are the means of the arms, and its uncertainty about them,
$`\sigma_k / \sqrt{n_k}`$, is right for any distribution once there are
enough rows.

With one group (`best_fit(data, outcome, reference = value)`), the model
has one center and one scale, and the quantity of interest is
$`\mu - \text{value}`$.

## Priors

The outcome is standardized before sampling with its mean $`m`$ and
standard deviation $`s`$ over all arms. The default priors, in outcome
units, are

``` math
\mu_1 \sim N(m, s), \quad \delta_k \sim N(0, 2.5 s), \quad
\sigma_k \sim N^+(0, s), \quad \nu - 1 \sim \text{Exponential}(1/29),
```

with $`\beta_k \sim N(0, 1)`$ in standard deviations of the outcome per
standard deviation of the covariate. The prior on $`\nu`$ is the one of
Kruschke (2013). The prior on the difference is placed on $`\delta_k`$
directly, so it can be set from what is known about effects with
`best_priors(effect = prior_normal(0, 2))`. With one group, the center’s
prior is centred on the comparison value $`c`$ and its width is
$`2.5 \sqrt{s^2 + (m - c)^2}`$, so that a distant comparison value does
not pull the estimate.

`best_priors("classic")` reproduces the priors of Kruschke (2013): each
center $`N(m, 1000 s)`$ and each scale uniform between $`s/1000`$ and
$`1000 s`$. They are flat over any plausible value. The prior predictive
chart shows what each set of priors expects before seeing data (Gabry et
al., 2019):

``` r

fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
autoplot(fit, type = "prior_predictive")
```

![](model_files/figure-html/unnamed-chunk-2-1.png)

``` r

classic <- best_fit(
  smart_drug, iq, group,
  rope = 2, seed = 1, priors = best_priors("classic")
)
autoplot(classic, type = "prior_predictive")
```

![](model_files/figure-html/unnamed-chunk-3-1.png)

The classic priors put most simulated values hundreds of points from any
IQ score. With these data the two sets give the same estimate, and
power-scaling finds that the data dominate the default priors:

``` r

best_sensitivity(fit)
#> Power-scaling sensitivity (Kallioinen et al., 2024). Values of 0.05 or more matter.
#> ✔ The data dominate the prior.
#> 
#> # A tibble: 6 × 4
#>   variable          prior likelihood diagnosis    
#>   <chr>             <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.00117     0.0955 data dominate
#> 2 mu_treatment    0.00110     0.0921 data dominate
#> 3 sigma_reference 0.00435     0.162  data dominate
#> 4 sigma_treatment 0.00937     0.160  data dominate
#> 5 difference      0.00124     0.0890 data dominate
#> 6 nu              0.00971     0.222  data dominate
```

## Parameterization

Sampling works on unit-scale parameters measured from robust estimates
of each arm. With $`\hat m_k`$ the median, $`\hat s_k`$ the median
absolute deviation and $`n_k`$ the size of arm *k*,

``` math
\mu_k = \hat m_k + \frac{\hat s_k}{\sqrt{n_k}}\, \tilde\mu_k, \qquad
\sigma_k = \hat s_k \exp\!\left(\frac{\tilde\sigma_k}{\sqrt{2 n_k}}\right).
```

The steps $`\hat s_k/\sqrt{n_k}`$ and $`1/\sqrt{2n_k}`$ are the
approximate posterior standard deviations of the center and the log
scale, so $`\tilde\mu_k`$ and $`\tilde\sigma_k`$ have posterior standard
deviations near 1 whatever the size of the data. The target includes the
Jacobian $`\sum_k \log \sigma_k`$ of the map to $`\log \sigma_k`$. With
`prior_only = TRUE` both steps are 1.

## Weighted points

The likelihood of a large arm is computed from a few hundred points.
Each point *j* has a value $`\bar y_j`$, a count $`w_j`$ and a sum of
squares $`S_j`$ of the rows it holds around $`\bar y_j`$. Arms are
summarized in three ways:

1.  Up to 1,000 rows, every row is a point.
2.  Above that, an arm with at most 500 distinct values keeps each value
    with its count, and the likelihood is exact.
3.  Otherwise the rows go into 200 bins of equal width on
    $`\operatorname{asinh}((y - \hat m)/\hat s)`$, narrow near the
    median and wide in the tails, where the log density changes slowly.

For a bin, the log density is expanded to second order around the bin
mean. With $`z_j = (\bar y_j - \mu)/\sigma`$ and
$`q_j = 1 + z_j^2/\nu`$,

``` math
\sum_{i \in j} \log t_\nu(y_i) \approx
w_j \log t_\nu(\bar y_j) - \frac{(\nu + 1)\, S_j}{2 \nu \sigma^2} \cdot \frac{2 - q_j}{q_j^2}.
```

The first-order term vanishes because the deviations sum to zero within
a bin. For the normal model the expansion is exact.
`best_sampler(max_points = Inf)` turns compression off. Covariates are
kept exact up to 1,000 rows per arm. Beyond that, the slopes are
estimated by least squares, and the residualized outcome is compressed.

## Sampling and convergence

The default sampler runs 4 chains of 1,000 draws after 1,000 warm-up
iterations. A fit converges when, for every parameter, the
rank-normalized $`\hat R`$ is below 1.01 and the bulk and tail effective
sample sizes are at least 400 (Vehtari et al., 2021). Printed numbers
keep two significant digits of the half-width of the interval and never
more digits than the Monte Carlo standard error supports.

## Where the model does not apply

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
refuses or flags data the t model can’t describe:

- When one value holds a share $`m/n`$ of an arm, the likelihood grows
  like $`\sigma^{\nu(n - m) - m}`$ as $`\sigma \to 0`$. It has no
  maximum once $`m/n > \nu/(1 + \nu)`$, which is 50% for the smallest
  $`\nu`$ the default prior allows.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  stops at 90% of that share (45% by default), and reports smaller
  masses at the edge of the range (Säilynoja et al., 2025).
- Outcomes with 11 or fewer distinct values get a warning, since metric
  models can misstate effects on ordinal data, even their sign (Liddell
  & Kruschke, 2018).
- Many tied values between the arms get a message, because the
  probability of superiority computed by the model counts no ties.
- The arms must come from random assignment. When groups are formed by a
  cutoff on a noisy measurement before the test (for example, “users who
  spent little last month get the coupon”), part of the difference
  afterwards is regression to the mean, and adjusting for that
  measurement as a covariate does not remove it (Robbins & Zhang, 1989;
  Koenker & Gu, 2026, sec. 4.6).
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  can’t detect this from the data;
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  asks you to confirm the assignment.

## Counts

`family = "count"` has its own Stan program, `count.stan`. For row *i*
of arm *k* with exposure $`e_i`$ (1 when none is given),

``` math
y_i \sim \text{NegBinomial}(m_i, \phi_k), \qquad m_i = e_i\, e^{\eta_k}, \qquad
\operatorname{Var}(y_i) = m_i\left(1 + \frac{m_i}{\phi_k}\right).
```

The log rates are $`\eta_k = \alpha + \psi_k - \bar\psi`$ with
$`\psi_1 = 0`$, so $`\psi_k`$ is the log rate ratio of arm *k* against
the reference and $`\alpha`$ the mean log rate, as the log odds are
built for conversions (Gronau et al., 2021). The priors are
$`\alpha \sim N(\log \bar y, 2)`$, with $`\bar y`$ the pooled count per
unit of exposure, $`\psi_k \sim N(0, 1)`$, and
$`\phi_k \sim \text{InvGamma}(0.4, 0.3)`$, which approximates the
penalized complexity prior on the dispersion (Simpson et al., 2017) as
the Stan prior choice recommendations give it. `best_priors(effect = )`
replaces the prior on $`\psi_k`$ and `best_priors(center = )` the one on
$`\alpha`$.

Rows with the same arm, count and exposure merge into one point with a
weight. The log likelihood splits into terms that depend only on the
count and $`\phi_k`$,
$`\log\Gamma(y + \phi) - \log\Gamma(\phi) - \log y!`$, summed once per
distinct count of each arm, and terms that involve the mean,
$`y \log m - (y + \phi)\log(m + \phi) + \phi \log \phi`$, summed over
points. The first are written as
$`-\log(y + \phi) - \log B(\phi, y + 1)`$, and, once $`\phi`$ passes
$`\max(10^6, 100(1 + \max y)^2)`$, as the expansion
$`y \log\phi + y(y-1)/(2\phi) - (y-1)y(2y-1)/(12\phi^2)`$ of the exact
sum $`\sum_{j<y}\log(\phi + j)`$; the second are written as
$`-y\log(1 + \phi/m) - \phi\log(1 + m/\phi)`$. Both choices keep the
gradient accurate near Poisson, where $`\phi`$ runs into the millions
and the plain forms subtract large numbers.

Sampling works on $`\eta_k`$, measured from the log of the arm’s rate in
steps of its quasi-Poisson standard error, and on the overdispersion
$`1/\phi_k = s_k \log(1 + e^{z_k})`$, with
$`s_k = \sqrt{2/\sum_i m_i^2}`$ the standard error of $`1/\phi`$ near
Poisson. With a log map of $`\phi`$ and the plain forms above, most fits
to Poisson data had divergent transitions; with this map and the forms
above, 40 such fits had none.

With one rate per arm, the score of $`\eta_k`$ is zero where
$`e^{\eta_k}`$ equals the arm’s count per unit of exposure, so the
posterior of each rate is centred on the arm’s raw rate whatever the
shape of the counts. The shape sets the width:
$`\operatorname{Var}(\bar y) = m(1 + m/\phi)/n`$. When the counts vary
more than that, for example with a few heavy users, the interval is too
narrow, so the draws of each arm’s log rate are widened around their
mean by $`\sqrt{\max(1, r_k)}`$, with
$`r_k = \sum_i (y_i - \hat r e_i)^2 / \sum_i (\hat r e_i + (\hat r e_i)^2 \bar\alpha_k)`$
the ratio of the observed to the model variance and $`\bar\alpha_k`$ the
posterior mean of $`1/\phi_k`$. For one rate this is the sandwich
variance of the mean (Müller, 2013). The interval is never narrowed, so
counts with fewer large values than the model expects (many structural
zeros) keep a conservative interval.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
compares each arm’s sample variance with the model’s, using the normal
approximation to the sample variance with mean
$`\kappa_2 = m + m^2/\phi`$ and variance $`(\kappa_4 + 2\kappa_2^2)/n`$,
and its number of zeros with
$`\text{Binomial}(n, (\phi/(m + \phi))^\phi)`$, both averaged over the
posterior (Gelman et al., 1996).

Covariates are not part of this model. A negative binomial regression
averaged over the covariates matches the arm means only when its mean
model holds, because its score weights residuals by
$`1/(1 + m_i/\phi)`$; a Poisson regression would match them, but ignores
the extra spread. Counts with covariates are fitted with the linear
model of the previous sections with $`\nu = \infty`$, whose difference
estimates the difference in mean counts for any distribution of the
counts (Lin, 2013).

## Times to an event

`family = "survival"` needs no sampler and assumes no shape for the
survival curve. Times beyond the horizon $`h`$ are censored at it. The
curve of arm $`k`$ falls only at the event times $`t_j`$ of the test,
each time by a share $`h_{kj}`$ of what is left:

``` math
S_k(t) = \prod_{t_j \le t} (1 - h_{kj}).
```

With $`n_{kj}`$ units at risk and $`d_{kj}`$ events at $`t_j`$, the
likelihood is
$`\prod_j h_{kj}^{d_{kj}} (1 - h_{kj})^{n_{kj} - d_{kj}}`$. A beta
process prior (Hjort, 1990) centred at the pooled shares $`\bar h_j`$ of
all arms and worth $`c`$ units gives the posterior

``` math
h_{kj} \sim \text{Beta}\big(c\,\bar h_j + d_{kj},\; c\,(1 - \bar h_j) + n_{kj} - d_{kj}\big),
```

drawn exactly. We use $`c = 1/2`$: the prior counts as half a unit that
behaves like the average of the test. Without it we would have the
Bayesian bootstrap for censored data (Lo, 1993), and the posterior is
centred at the Kaplan-Meier curve.

Each draw gives the restricted mean $`\mu_k = \int_0^h S_k(t)\,dt`$, the
area under the curve up to the horizon (Royston & Parmar, 2013), the SD
of $`\min(T, h)`$ from $`E[\min(T, h)^2] = 2\int_0^h t\,S_k(t)\,dt`$,
and survival at the horizon. With more than 100 event times, neighbors
are joined in 100 groups with about the same number of events. The fall
of the arm over a group gets the beta posterior, with the number at risk
that keeps its mean, and inside the group the curve follows the shape of
the arm’s Kaplan-Meier curve, so nothing is lost in the area.

The first versions of best2 used a hazard that stayed constant over at
most 20 pieces of the window, a common choice. Our own tests showed its
problem: when the hazard rises over time, the curve inside each piece
has the wrong shape, the error doesn’t shrink with more users, and the
interval does. With a steep rise and 5,000 units per arm, the 95%
interval held the truth in 27% of the tests.

If no unit of an arm was followed up to the horizon, the end of the
curve isn’t in the data.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns you, and goes on with a constant hazard, that of the last quarter
of the events. Take that part as a guess.

The difference of restricted means is the quantity of interest; hazard
ratios are not reported, because under heterogeneity between units the
population hazard is $`\alpha(t)/(1 + \delta A(t))`$ for gamma frailty
with variance $`\delta`$ (Koenker & Gu, 2026, p. 144), so a constant
effect on every unit’s hazard shows a population hazard ratio that
drifts toward 1.

The classical comparison in
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
and
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
is the Kaplan-Meier restricted mean with a grouped jackknife standard
error. The censoring check compares, piece by piece, the number of units
censored in each arm with the number expected from its time at risk at
the pooled censoring rate.

## Validation

The studies live in `validation/` in the source repository. Summaries
ship with the package.

``` r

validation <- function(name) {
  utils::read.csv(system.file("validation", paste0(name, ".csv"),
    package = "best2"
  ))
}
```

**Compression.** Every scenario is fitted twice, with all rows and with
weighted points, on the same data. The table gives the largest
difference in the mean and the 2.5% and 97.5% quantiles of the
difference, the two scales and $`\nu`$, in posterior standard deviations
of the full fit. A comparison passes below 5% of a posterior SD, or
within 3.66 combined Monte Carlo standard errors, the Bonferroni limit
for the 384 comparisons of the study.

``` r

compression <- validation("compression")
compression[, c(
  "shape", "nu", "ratio", "n", "points", "worst_relative",
  "failed", "comparisons", "time_compressed", "time_full"
)]
#>    shape   nu ratio     n points worst_relative failed comparisons
#> 1      t  1.2     1  2000    275     0.07314646      0          12
#> 2      t  2.0     1  2000    291     0.05627355      0          12
#> 3      t  4.0     1  2000    338     0.07915535      0          12
#> 4      t 30.0     1  2000    365     0.10754865      0          12
#> 5      t  1.2     3  2000    276     0.12531557      0          12
#> 6      t  2.0     3  2000    272     0.08604432      0          12
#> 7      t  4.0     3  2000    316     0.07159920      0          12
#> 8      t 30.0     3  2000    367     0.04151037      0          12
#> 9      t  1.2    10  2000    236     0.08363073      0          12
#> 10     t  2.0    10  2000    275     0.06079863      0          12
#> 11     t  4.0    10  2000    303     0.08583319      0          12
#> 12     t 30.0    10  2000    362     0.14442044      0          12
#> 13     t  1.2     1 10000    293     0.04290124      0          12
#> 14     t  2.0     1 10000    332     0.09625251      0          12
#> 15     t  4.0     1 10000    335     0.08818844      0          12
#> 16     t 30.0     1 10000    380     0.07478518      0          12
#> 17     t  1.2     3 10000    311     0.08040845      0          12
#> 18     t  2.0     3 10000    311     0.04861101      0          12
#> 19     t  4.0     3 10000    319     0.05314910      0          12
#> 20     t 30.0     3 10000    381     0.08380949      0          12
#> 21     t  1.2    10 10000    300     0.10450234      0          12
#> 22     t  2.0    10 10000    312     0.07862087      0          12
#> 23     t  4.0    10 10000    358     0.05344871      0          12
#> 24     t 30.0    10 10000    391     0.14177795      0          12
#>    time_compressed time_full
#> 1        0.9819329  2.479937
#> 2        1.0208211  2.546186
#> 3        1.1725140  2.544698
#> 4        1.0588369  2.006886
#> 5        0.8920941  2.428706
#> 6        0.9526889  2.572148
#> 7        1.0788651  2.656765
#> 8        1.1094429  2.324132
#> 9        0.9395921  2.301121
#> 10       0.9384360  2.519825
#> 11       1.1161580  2.640793
#> 12       1.1471682  2.298072
#> 13       0.9978759 11.130000
#> 14       1.3460000 14.760211
#> 15       1.3150520 14.818915
#> 16       1.2691112 11.636630
#> 17       0.9761088 11.464370
#> 18       1.2732120 14.548101
#> 19       1.3020921 13.930133
#> 20       1.2164700 12.315612
#> 21       1.0928190 10.898360
#> 22       1.2306039 14.116970
#> 23       1.4215379 14.365579
#> 24       1.2567611 10.326049
```

**Simulation-based calibration** (Talts et al., 2018). In each of 500
simulations, parameters are drawn from the prior, two arms of 50 rows
are simulated from them, and the rank of each true value among 99
thinned draws is recorded. Ranks are uniform when the model code and the
sampler recover the posterior. With 50 rows every row is a point, so
this study checks the model and the compression study checks the
approximation. The table gives the chi-square test of uniformity over 10
bins for each quantity.

``` r

validation("sbc")
#>          variable chisq    p_value min_bin max_bin
#> 1      difference 15.64 0.07479067      35      60
#> 2    mu_reference 18.28 0.03206055      33      65
#> 3              nu  7.80 0.55442044      40      62
#> 4 sigma_reference 12.92 0.16625972      37      62
#> 5 sigma_treatment  4.56 0.87085594      44      60
```

**Covariates under unequal allocation.** The population of Lin (2013,
p. 304) is randomized many times. The table gives the standard
deviation, times 1,000, of the estimates across randomizations, for the
unadjusted model, the model with a slope per arm, and least squares with
one common slope or with interactions, and the coverage of the 95%
intervals for the finite-population effect. Per-arm slopes match least
squares with interactions, and a common slope loses precision when three
quarters of the units are treated.

``` r

validation("covariates")
#>   p_treated sd_unadjusted sd_adjusted sd_ols_common sd_ols_interact
#> 1      0.50      52.80905    47.55864      47.82146        47.56406
#> 2      0.75      93.88138    83.26134     181.87107        83.51695
#>   coverage_unadjusted coverage_adjusted
#> 1                   1                 1
#> 2                   1                 1
```

**Decision guards.** `validation/decision-guards.R` checks the
safeguards added from the industry literature. With no effect and a look
after every pair of rows up to 1,000 per arm, a flat-prior rule P(B \>
A) \> 0.95 declares a winner in about 40% of tests, while stopping on a
Bayes factor above 10 stays under its 5% bound (Schultzberg & Frånberg,
2026, report 45% and 3.9% up to 5,000 pairs).
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md)
reproduces table 2 of Kohavi et al. (2022). With three arms, centring
the classical covariate adjustment on the two compared arms gives about
26% false positives where the mean over all arms gives 2.5% (Zhang et
al., 2026, sec. 6). Bayes factors from fitted draws stay within 0.15 on
the log scale of the closed form applied to Welch’s estimate.

``` r

validation("decision-guards")
#>                      check                                          setting
#> 1        optional stopping flat prior, P(B > A) > 0.95, every pair to 1,000
#> 2        optional stopping           Bayes factor > 10, normal prior SD 0.2
#> 3      false positive risk                                success rate 0.33
#> 4      false positive risk                                 success rate 0.2
#> 5      false positive risk                                success rate 0.15
#> 6      false positive risk                                 success rate 0.1
#> 7      false positive risk                                success rate 0.08
#> 8          three-arm CUPED          false positives, centre of the two arms
#> 9          three-arm CUPED              false positives, centre of all arms
#> 10         three-arm CUPED           SD of estimate, centre of the two arms
#> 11         three-arm CUPED               SD of estimate, centre of all arms
#> 12 Bayes factor from a fit                                       data set 1
#> 13 Bayes factor from a fit                                       data set 2
#> 14 Bayes factor from a fit                                       data set 3
#> 15 Bayes factor from a fit                                       data set 4
#> 16 Bayes factor from a fit                                       data set 5
#> 17 Bayes factor from a fit                                       data set 6
#> 18 Bayes factor from a fit                                       data set 7
#> 19 Bayes factor from a fit                                       data set 8
#> 20 Bayes factor from a fit                                       data set 9
#> 21 Bayes factor from a fit                                      data set 10
#> 22 Bayes factor from a fit                                      data set 11
#> 23 Bayes factor from a fit                                      data set 12
#> 24 Bayes factor from a fit                                      data set 13
#> 25 Bayes factor from a fit                                      data set 14
#> 26 Bayes factor from a fit                                      data set 15
#> 27 Bayes factor from a fit                                      data set 16
#> 28 Bayes factor from a fit                                      data set 17
#> 29 Bayes factor from a fit                                      data set 18
#> 30 Bayes factor from a fit                                      data set 19
#> 31 Bayes factor from a fit                                      data set 20
#>           value        mcse                           reference
#> 1   0.407000000 0.010985240      0.453 to 5,000 pairs (table 2)
#> 2   0.036000000 0.004165573         0.039 (table 2); bound 0.05
#> 3   0.059661621          NA                               0.059
#> 4   0.111111111          NA                               0.111
#> 5   0.150442478          NA                                0.15
#> 6   0.219512195          NA                                0.22
#> 7   0.264367816          NA                               0.264
#> 8   0.255500000 0.009752429              inflated (theorem 6.2)
#> 9   0.025000000 0.003491060                        at most 0.05
#> 10  0.053382826          NA                                <NA>
#> 11  0.026740959          NA                                <NA>
#> 12 -0.024215831          NA log BF10 minus closed form on Welch
#> 13 -0.036870952          NA log BF10 minus closed form on Welch
#> 14  0.035344869          NA log BF10 minus closed form on Welch
#> 15  0.014565678          NA log BF10 minus closed form on Welch
#> 16 -0.038830243          NA log BF10 minus closed form on Welch
#> 17 -0.037409834          NA log BF10 minus closed form on Welch
#> 18  0.082190930          NA log BF10 minus closed form on Welch
#> 19  0.015082591          NA log BF10 minus closed form on Welch
#> 20 -0.016812976          NA log BF10 minus closed form on Welch
#> 21 -0.018482194          NA log BF10 minus closed form on Welch
#> 22 -0.060214932          NA log BF10 minus closed form on Welch
#> 23 -0.004733623          NA log BF10 minus closed form on Welch
#> 24  0.053238819          NA log BF10 minus closed form on Welch
#> 25  0.004354274          NA log BF10 minus closed form on Welch
#> 26  0.012566291          NA log BF10 minus closed form on Welch
#> 27 -0.003174994          NA log BF10 minus closed form on Welch
#> 28 -0.058232417          NA log BF10 minus closed form on Welch
#> 29 -0.145145707          NA log BF10 minus closed form on Welch
#> 30  0.003980418          NA log BF10 minus closed form on Welch
#> 31  0.007777515          NA log BF10 minus closed form on Welch
```

**Simulated A/A tests.**
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
on the package data and on revenue with a heavy tail, before and after
capping at the 99.9th percentile; 1,000 random splits each.

``` r

validation("aa-examples")
#>                                       data  rows false_positive_rate
#> 1                  checkout$minutes_before  1600               0.048
#> 2                            smart_drug$iq    89               0.059
#> 3       revenue, 90% zeros, lognormal tail 10000               0.017
#> 4 same revenue capped at 99.9th percentile 10000               0.048
#>     binomial_p uniformity_p     causes
#> 1 8.278299e-01 5.534297e-02           
#> 2 1.911981e-01 1.516168e-02 two_values
#> 3 6.081246e-08 1.528623e-10  one_value
#> 4 8.278299e-01 4.664387e-01
```

**Covariates for conversions.** With no difference and a strong
pre-period covariate, the 95% interval of the linear adjustment for
conversions covers zero at its level, and it is narrower than the
unadjusted one.

``` r

validation("conversion-cuped")
#>   tests coverage      mc_se median_width_ratio
#> 1   200    0.955 0.01541104          0.8775546
```

**Covariates for lognormal outcomes.** The same check for spend with a
covariate on the log scale: 100 tests of 600 buyers per arm with no
difference.

``` r

validation("lognormal-covariates")
#>   tests coverage      mc_se median_width_ratio
#> 1   100     0.93 0.02179449          0.6817597
```

When the spread of the log outcome grows with the covariate, the
lognormal model with one log scale per arm puts each mean 3% to 4% low,
at 50,000 buyers per arm;
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
asks you to confirm that the spread does not change with the covariates.

``` r

validation("lognormal-spread")
#>   arm true_mean sample_mean fitted_mean relative_error
#> 1 old  2.602686    2.628166    2.516748    -0.03301910
#> 2 new  2.862955    2.845037    2.756869    -0.03705463
```

**Counts.** 200 tests per scenario of the count family: negative
binomial data with 30 and 2,000 units per arm, Poisson data, counts with
40% extra zeros, a mixture where one unit in ten has fifteen times the
mean, and counts over an exposure. The table gives the coverage of the
95% interval of the difference in means, the coverage of the Welch
interval (the delta method with exposure), the width of the Bayesian
interval over the classical one, how often the shape checks of
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
warned, and how often an arm’s interval was widened by more than 10% of
its variance. Before the widening the mixture covered 83%; it now covers
at its level. Extra zeros make the model overstate the variance, so that
interval is conservative.

``` r

validation("count-family")
#>        scenario tests coverage classical_coverage      mc_se median_width_ratio
#> 1      nb_small   200    0.955              0.945 0.01541104          1.0755301
#> 2      nb_large   200    0.945              0.940 0.01541104          1.0067695
#> 3       poisson   200    0.955              0.955 0.01541104          1.0124851
#> 4   extra_zeros   200    0.990              0.930 0.01541104          1.2087160
#> 5 heavy_mixture   200    0.960              0.965 0.01541104          1.0063434
#> 6      exposure   200    0.970              0.970 0.01541104          0.9976414
#>   flagged widened converged median_seconds
#> 1   0.000   0.135         1      0.2286630
#> 2   0.000   0.000         1      0.3397475
#> 3   0.005   0.000         1      0.2625203
#> 4   0.050   0.000         1      0.3034436
#> 5   1.000   1.000         1      0.6477336
#> 6   0.000   0.010         1      0.5009630
```

**Covariates for counts and for revenue with zeros.** With a mean that
grows linearly with past orders, a negative binomial regression averaged
over the covariate overstates the arm means by 13%, while the averaged
Poisson regression and the arm means agree; the linear adjustment that
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
uses covers at its level with intervals about 0.86 times as wide. For
revenue per visitor with zeros, where past revenue correlates about 0.49
with revenue, the linear adjustment covers at its level with intervals
0.87 times as wide as the unadjusted linear model, close to
$`\sqrt{1 - 0.49^2}`$, and 0.90 times as wide as the hurdle model.

``` r

validation("count-covariates")
#>                                   check         value
#> 1 averaged negative binomial regression  1.302635e-01
#> 2           averaged Poisson regression -3.804515e-07
#> 3                             arm means  0.000000e+00
#> 4           coverage, linear adjustment  9.400000e-01
#> 5          coverage, without covariates  9.300000e-01
#> 6                    median width ratio  8.582194e-01
#>                            detail
#> 1 difference 0.1400, truth 0.1201
#> 2 difference 0.1186, truth 0.1201
#> 3 difference 0.1188, truth 0.1201
#> 4          200 tests, MC SE 0.015
#> 5          200 tests, MC SE 0.015
#> 6          200 tests, MC SE 0.015
validation("hurdle-covariates")
#>   tests coverage      mc_se median_correlation width_vs_linear width_vs_hurdle
#> 1   200    0.955 0.01541104          0.4887114       0.8675662       0.8962657
```

**Times to an event.** 200 tests per scenario, with units that join at
different times and a horizon of 30: exponential times with and without
a difference, a rising hazard, gamma frailty under a constant effect on
every unit, 100 units per arm, and heavy censoring. The table gives the
coverage of the 95% intervals of the difference in restricted means and
in survival at the horizon, the coverage of the Kaplan-Meier interval on
the same data, the width of the Bayesian interval over it, and how often
the censoring check warned although both arms were censored alike.
Coverage lies between 92.5% and 96%, within two Monte Carlo standard
errors of 95%, and moves with that of the Kaplan-Meier interval, since
both use the same simulated data.

``` r

validation("survival-family")
#>          scenario tests coverage survival_coverage km_coverage       mc_se
#> 1     exponential  1000    0.948             0.959       0.951 0.006892024
#> 2   no_difference  1000    0.948             0.951       0.948 0.006892024
#> 3   rising_hazard  1000    0.947             0.960       0.949 0.006892024
#> 4    steep_hazard  1000    0.953             0.956       0.952 0.006892024
#> 5         frailty  1000    0.952             0.954       0.953 0.006892024
#> 6           small  1000    0.960             0.956       0.961 0.006892024
#> 7 heavy_censoring  1000    0.955             0.953       0.957 0.006892024
#>   median_width_ratio censoring_flags converged median_seconds
#> 1          0.9972297           0.000         1      0.1156799
#> 2          1.0003385           0.001         1      0.1177371
#> 3          0.9964397           0.001         1      0.1220535
#> 4          0.9990943           0.000         1      0.1237135
#> 5          0.9981626           0.001         1      0.1956015
#> 6          0.9845614           0.002         1      0.2748270
#> 7          0.9956481           0.001         1      0.2574685
```

**Shrinkage across experiments.** The table gives the share of true
effects inside the 95% intervals of
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
for six shapes of the distribution of effects, and the width of the
intervals over that of the raw ones. The nonparametric fit estimates the
effects from a discrete distribution and takes its intervals from a
smooth one (Efron, 2016). Coverage is within one point of 95% or above
it for every shape, and the intervals are conservative when many effects
are exactly equal.

``` r

validation("shrink-intervals")
#>         shape experiments       effects sets  coverage        mc_se
#> 1      normal          60 nonparametric  200 0.9571667 1.903265e-03
#> 2          t3          60 nonparametric  200 0.9525833 1.834504e-03
#> 3       gamma          60 nonparametric  200 0.9637500 1.634691e-03
#> 4  two_points          60 nonparametric  200 0.9755000 1.507982e-03
#> 5       spike          60 nonparametric  200 0.9703333 1.408675e-03
#> 6        zero          60 nonparametric  200 0.9972500 4.981470e-04
#> 7      normal         400 nonparametric  200 0.9469375 9.650679e-04
#> 8          t3         400 nonparametric  200 0.9529250 8.369059e-04
#> 9       gamma         400 nonparametric  200 0.9589000 7.636200e-04
#> 10 two_points         400 nonparametric  200 0.9837000 5.769766e-04
#> 11      spike         400 nonparametric  200 0.9705125 6.036680e-04
#> 12       zero         400 nonparametric  200 0.9996500 6.399592e-05
#> 13     normal          60             t   50 0.9413333 5.699186e-03
#> 14         t3          60             t   50 0.9476667 3.984380e-03
#> 15      gamma          60             t   50 0.9516667 4.885306e-03
#> 16 two_points          60             t   50 0.9486667 4.805515e-03
#> 17      spike          60             t   50 0.9746667 2.866651e-03
#> 18       zero          60             t   50 1.0000000 0.000000e+00
#>    width_vs_raw
#> 1     0.7092665
#> 2     0.7297623
#> 3     0.6887734
#> 4     0.7615980
#> 5     0.6621453
#> 6     0.5569138
#> 7     0.6366999
#> 8     0.6953009
#> 9     0.6159618
#> 10    0.6834663
#> 11    0.6259422
#> 12    0.4017640
#> 13    0.6308254
#> 14    0.6930502
#> 15    0.6208862
#> 16    0.7715346
#> 17    0.5637880
#> 18    0.3052610
```

**Small tests.** Each data set has 400 tests of 3 to 30 rows per arm,
and the fits differ in how they treat the standard errors: as known,
with the t likelihood of their degrees of freedom (`df`), or pooled over
the tests (`pool_se`; Smyth, 2004). `relative_error` is the mean squared
error over that of a fit given the true standard errors, and
`beats_known` the share of data sets where the error is below that of
the first fit. With 3 rows per arm, taking the standard errors as known
costs 34% more error; with 30 the choice no longer matters.

``` r

validation("small-tests")
#>    rows_per_arm standard_errors relative_error coverage beats_known
#> 1             3           known      1.3420971 0.912375        0.00
#> 2             3               t      1.0975397 0.954275        1.00
#> 3             3          pooled      1.0000157 0.948025        1.00
#> 4             3           truth      1.0000000 0.947550        1.00
#> 5             5           known      1.0884158 0.929050        0.00
#> 6             5               t      1.0346023 0.942125        0.96
#> 7             5          pooled      0.9995418 0.941725        0.95
#> 8             5           truth      1.0000000 0.941750        0.95
#> 9            10           known      1.0269142 0.936125        0.00
#> 10           10               t      1.0193369 0.944050        0.72
#> 11           10          pooled      1.0008208 0.945775        0.87
#> 12           10           truth      1.0000000 0.945750        0.87
#> 13           30           known      1.0015904 0.945375        0.00
#> 14           30               t      1.0009389 0.948625        0.62
#> 15           30          pooled      0.9999459 0.949200        0.59
#> 16           30           truth      1.0000000 0.949300        0.55
```

**Price tests.** 2,000 simulated tests per size, with five prices and a
known demand curve. Making the share who buy fall with the price (Dunson
& Neelon, 2003) keeps the coverage of the 95% intervals. With 300
visitors per price it lowers the squared error of the shares by 27% and
the profit given up by the chosen price from 6.3% to 5.2% of the best
profit.

``` r

validation("price-tests")
#>   visitors estimate coverage relative_error profit_given_up
#> 1      300  falling   0.9480      0.7263779      0.05200938
#> 2      300 separate   0.9425      1.0000000      0.06298309
#> 3     1000  falling   0.9519      0.8947770      0.03203148
#> 4     1000 separate   0.9512      1.0000000      0.03783866
#> 5     5000  falling   0.9441      0.9968689      0.01205487
#> 6     5000 separate   0.9426      1.0000000      0.01219833
```

**The value of more data.** 4,000 simulated tests per row. A test of 60
rows per arm is fitted,
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
promises what 120 more rows per arm are worth, the rows arrive, and the
test is fitted again. `promised` and `realised` are the average gain per
unit in SDs of the outcome, and `p_change` and `changed` the promised
and real share of decisions that change. The true differences have an SD
of 0.2 (0.1 in the last row). With a prior that matches the real effects
the promise holds, also for heavy-tailed data; with a prior that is too
wide it is too high, since such a prior expects large effects that don’t
exist.

``` r

validation("more-data")
#>          setting     regret   promised   realised  realised_se  p_change
#> 1 matching_prior 0.02143216 0.01191839 0.01118020 0.0005043824 0.1896759
#> 2  default_prior 0.02333488 0.01600606 0.01124001 0.0005058980 0.1650808
#> 3    heavy_tails 0.02651054 0.01369434 0.01239793 0.0009139449 0.2076858
#> 4 prior_too_wide 0.02586931 0.01491948 0.00850703 0.0003105245 0.2328910
#>   changed          z
#> 1  0.1875  -1.463544
#> 2  0.1870  -9.420964
#> 3  0.2000  -1.418470
#> 4  0.2695 -20.650392
```

## References

Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
order-constrained parameters in generalized linear models. *Biometrics,
59*(2), 286-295. https://doi.org/10.1111/1541-0420.00035

Efron, B. (2016). Empirical Bayes deconvolution estimates. *Biometrika,
103*(1), 1-20. https://doi.org/10.1093/biomet/asv068

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A.
(2019). Visualization in Bayesian workflow. *Journal of the Royal
Statistical Society: Series A, 182*(2), 389-402.
https://doi.org/10.1111/rssa.12378

Gelman, A., Meng, X.-L., & Stern, H. (1996). Posterior predictive
assessment of model fitness via realized discrepancies. *Statistica
Sinica, 6*(4), 733-807.

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39. https://doi.org/10.18637/jss.v100.i17

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
processes in models for life history data. *The Annals of Statistics,
18*(3), 1259-1294. https://doi.org/10.1214/aos/1176347749

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
https://doi.org/10.1145/3534678.3539160

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with
metric models: What could possibly go wrong? *Journal of Experimental
Social Psychology, 79*, 328-348.
https://doi.org/10.1016/j.jesp.2018.08.009

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman’s critique. *The Annals of Applied
Statistics, 7*(1), 295-318. https://doi.org/10.1214/12-AOAS583

Lo, A. Y. (1993). A Bayesian bootstrap for censored data. *The Annals of
Statistics, 21*(1), 100-123. https://doi.org/10.1214/aos/1176349017

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
https://doi.org/10.3982/ECTA9097

Robbins, H., & Zhang, C.-H. (1989). Estimating the superiority of a drug
to a placebo when all and only those patients at risk are treated with
the drug. *Proceedings of the National Academy of Sciences, 86*,
3003-3005.

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152. https://doi.org/10.1186/1471-2288-13-152

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
https://doi.org/10.48550/arXiv.2608.12949

Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sørbye, S. H.
(2017). Penalising model component complexity: A principled, practical
approach to constructing priors. *Statistical Science, 32*(1), 1-28.
https://doi.org/10.1214/16-STS576

Smyth, G. K. (2004). Linear models and empirical Bayes methods for
assessing differential expression in microarray experiments.
*Statistical Applications in Genetics and Molecular Biology, 3*(1),
1-25. https://doi.org/10.2202/1544-6115.1027

Stan Development Team. Prior choice recommendations, section “Prior for
the shape parameter in negative-binomial distribution”.
https://github.com/stan-dev/stan/wiki/Prior-Choice-Recommendations

Säilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
Recommendations for visual predictive checks in Bayesian workflow.
*Journal of Visualization and Interaction*.
https://doi.org/10.54337/jovi.v1i1.11478

Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A.
(2018). *Validating Bayesian inference algorithms with simulation-based
calibration*. arXiv. https://arxiv.org/abs/1804.06788

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC. *Bayesian Analysis, 16*(2), 667-718.
https://doi.org/10.1214/20-BA1221

Zhang, Y., Wan, B., Qin, Y., Ma, J., & Guo, Y. (2026). Ensuring
trustworthy online A/B testing: Addressing five key questions on CUPED.
*arXiv*. https://doi.org/10.48550/arXiv.2606.18750
