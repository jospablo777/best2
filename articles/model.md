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
and $`\beta_k`$ is a slope vector for each arm (Lin, 2013). When an arm
has fewer than 10 rows per covariate, all the arms share one vector
$`\beta`$ and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
says so. Without covariates the second term is absent. Arm 1 is the
reference, and the quantities of interest are the differences
$`\delta_k = \mu_k - \mu_1`$. The scales and $`\nu`$ are ancillary.

With the covariates centred at their sample means $`\bar x`$,
$`\delta_k`$ is the effect on the units of the test. The estimand of
best2 is the effect on the population that the units come from, with and
without covariates. When the slopes differ between arms the two are not
the same, and the variance of the adjusted estimate leaves out the
sampling of $`\bar x`$ (Lin, 2013, p. 307, remark vi). Each draw
therefore takes the population means of the covariates from
$`N(\bar x, S_x / N)`$, where $`S_x`$ is their covariance over the $`N`$
units of all arms, and adds $`\beta_k`$ times their distance from
$`\bar x`$ to $`\mu_k`$. With equal slopes this term cancels in
$`\delta_k`$. A prior of your own on the effect speaks of the population
too, so for those fits the move from $`\bar x`$ to the population is a
parameter of the model, with the covariance $`B S_x B^\top / N`$, where
the rows of $`B`$ are the slopes of the arms. The likelihood takes the
centers at $`\bar x`$, and your prior the difference in the population.
Outliers pull the slopes of least squares, so $`B`$ has the ones of a
first run of the model with the default prior. The normal model and arms
with more than 1,000 rows use least squares.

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

With a prior of your own on the effect, stretching the draws would
stretch your prior too, and a narrow one came out wider than it went in.
Those fits run twice. The first run has the default prior, and its
centers are stretched as above. Let $`E`$ be the covariance that the
stretch adds to them. In the second run each center has an error $`u_k`$
that the rows don’t show, with $`u \sim N(0, E)`$, and your prior acts
on the difference with that error, $`\delta_k + u_k - u_1`$. A narrow
prior keeps its width, and with a wide one the interval is the one that
the rows support. The first run is also what the data say without your
prior, and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns when the two contradict each other.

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
\sigma_k \sim N^+(0, 2.5 s), \quad \nu - 1 \sim \text{Exponential}(1/29),
```

The prior on each scale was $`N^+(0, s)`$ up to version 0.1; with one
group of 5 rows its 95% interval held the truth in as few as 91.7% of
the tests, and with $`N^+(0, 2.5 s)`$ in at least 95.5%
(`validation/one-group.R`). Each slope has the prior
$`\beta_k \sim N(0, 1)`$ in standard deviations of the outcome per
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

![Observed values of iq and ten data sets simulated from the priors.
\<1% of simulated values lie beyond 10 times the observed
range.](model_files/figure-html/unnamed-chunk-3-1.png)

``` r

classic <- best_fit(
  smart_drug, iq, group,
  rope = 2, seed = 1, priors = best_priors("classic")
)
autoplot(classic, type = "prior_predictive")
```

![Observed values of iq and ten data sets simulated from the priors. 98%
of simulated values lie beyond 10 times the observed
range.](model_files/figure-html/unnamed-chunk-4-1.png)

The classic priors put most simulated values hundreds of points from any
IQ score. With these data the two sets give the same estimate, and
power-scaling finds that the data dominate the default priors:

``` r

best_sensitivity(fit)
#> Power-scaling sensitivity (Kallioinen et al., 2024). Values of 0.05 or more matter.
#> ✔ The data dominate the prior.
#> 
#> # A tibble: 6 × 4
#>   variable           prior likelihood diagnosis    
#>   <chr>              <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.00117       0.106 data dominate
#> 2 mu_treatment    0.000642      0.102 data dominate
#> 3 sigma_reference 0.00148       0.177 data dominate
#> 4 sigma_treatment 0.00285       0.184 data dominate
#> 5 difference      0.000970      0.108 data dominate
#> 6 nu              0.00492       0.218 data dominate
```

## Parameterization

Sampling works on unit-scale parameters measured from robust estimates
of each arm. With $`\hat m_k`$ the median, $`\hat s_k`$ the median
absolute deviation and $`n_k`$ the size of arm *k*,

``` math
\sigma_k = \hat s_k \exp\!\left(\frac{\tilde\sigma_k}{\sqrt{2 n_k}}\right), \qquad
\mu_k = \hat m_k + \frac{\sigma_k}{\sqrt{n_k}}\, \tilde\mu_k.
```

The steps $`\sigma_k/\sqrt{n_k}`$ and $`1/\sqrt{2n_k}`$ are the
approximate posterior standard deviations of the center, given the
scale, and of the log scale, so $`\tilde\mu_k`$ and $`\tilde\sigma_k`$
have posterior standard deviations near 1 whatever the size of the data.
The step of the center follows $`\sigma_k`$ because with few rows the
posterior of $`\mu_k`$ is a funnel, narrow where $`\sigma_k`$ is small
and wide where it is large, and a sampler with a fixed step crosses it
slowly. The target includes the Jacobian $`2\sum_k \log \sigma_k`$ of
both maps. The slopes of an arm are sampled around their least-squares
estimates with the same step as its center, and each one adds
$`\log \sigma_k`$ to the Jacobian. With `prior_only = TRUE` the steps
are 1.

A prior on the effect that is much narrower than the standard errors
ties the centers of the arms to each other. In the coordinates above the
posterior is then a thin ridge, where a chain needs hundreds of steps
for each draw and may not converge. Where the posterior SD of
$`\delta_k`$ is below 0.75 of both steps, the one of the arm and the one
of the reference, the sampler takes the distance between the two
centers:

``` math
\mu_k = \mu_1 + \hat\delta_k + h_k\, \tilde\mu_k,
```

with $`\hat\delta_k`$ and $`h_k`$ the mean and SD of the prior times a
normal likelihood centred at $`\hat m_k - \hat m_1`$, computed on a
grid. This map is linear with a constant step, so the arm leaves the
Jacobian. The posterior is the same one, and the log rates of the counts
follow the same rule. With `prior_only = TRUE` there is no likelihood,
and every arm takes its distance when the prior is yours.

## Weighted points

The likelihood of a large arm is computed from a few hundred points.
Each point *j* has a value $`\bar y_j`$, a count $`w_j`$ and a sum of
squares $`S_j`$ of the rows it holds around $`\bar y_j`$. Arms are
summarized in three ways:

1.  Up to 1,000 rows, every row is a point.
2.  Above that, an arm with at most 500 distinct values keeps each value
    with its count, and the likelihood is exact.
3.  Otherwise the rows go into 100 bins of equal width on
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
`best_sampler(max_points = Inf)` turns compression off.

Covariates are kept exact up to 1,000 rows per arm. Beyond that, the
slopes are estimated by least squares, and the adjusted outcome is
compressed. The error $`e_k`$ of those slopes moves the center of arm
$`k`$ by $`-m_k^\top e_k`$, where $`m_k`$ is the distance between the
mean of the covariates in the arm and the one of all the rows. Each draw
of the center gets such a move, with

``` math
e_k \sim N\!\left(0,\; s_k^2 \left(X_k^\top X_k\right)^{-1}\right),
```

$`X_k`$ the covariates of the arm around their mean there and $`s_k^2`$
its residual variance. When the prior on the effect is yours, the model
samples the moves together with the centers. In a randomized test
$`m_k`$ is close to 0 and nothing changes. In groups that nobody
assigned it counts. The ideal diamonds of
[`ggplot2::diamonds`](https://ggplot2.tidyverse.org/reference/diamonds.html)
weigh a third less than the fair ones, and the posterior SD of their
difference in price, adjusted for weight, is 55 dollars with this step
and 47 without it.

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
  masses at the edge of the range (Säilynoja et al., 2025). From a
  quarter of the rows on, it compares the 95% interval of the center
  with the mean of the other rows, trimmed by 20% on each side, and
  warns when that mean falls outside.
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

The score of $`\eta_k`$ is $`\sum_i w_i (y_i - m_i)`$ with the weights
$`w_i = 1/(1 + m_i/\phi_k)`$. When all the units of the arm have the
same exposure the weights are equal, and the posterior of the rate is
centred on the total count over the total exposure, whatever the shape
of the counts. When the exposures differ, the rate lies between that
ratio, which it gives for Poisson counts ($`\phi_k \to \infty`$), and
the mean of the units’ own rates $`y_i/e_i`$ ($`\phi_k \to 0`$).

All of them estimate the same number if the rate is the same at every
exposure. If people with many sessions buy less in each one, they don’t,
and the rate of the model is above the total count over the total
exposure.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
compares the two with a test in the sense of Hausman (1978). Their gap
is $`\sum_i k_i (y_i - \hat r e_i)`$, with $`\hat r`$ the ratio of the
totals and $`k_i = w_i / \sum_j w_j e_j - 1 / \sum_j e_j`$. Its standard
error is the larger of $`\big(\sum_i k_i^2 v_i\big)^{1/2}`$, with
$`v_i = \hat r e_i + (\hat r e_i)^2/\phi_k`$ the variance of the model,
and $`\big(\sum_i k_i^2 (y_i - \hat r e_i)^2\big)^{1/2}`$, from the
data. There is a warning when the gap is above 2% of the rate with p
below 0.01, and
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
compares the totals without this assumption.

The shape sets the width: the variance of $`\eta_k`$ is close to
$`1 / \sum_i w_i m_i`$, which is $`(1/m + 1/\phi_k)/n`$ with equal
exposures. When the counts vary more than that, for example with a few
heavy users, the interval is too narrow, so the draws of each arm’s log
rate are widened around their mean by $`\sqrt{\max(1, r_k)}`$, with

``` math
r_k = \frac{\sum_i w_i^2 (y_i - m_i)^2}{\sum_i w_i m_i}
```

the ratio of the sandwich variance to the one of the model (Müller,
2013), at the rate of highest likelihood and the posterior mean of
$`1/\phi_k`$. With a prior of your own on the effect, the draws would
stretch your prior too, as in the t model. There the rows of the arm
weigh $`1/\max(1, r_k)`$ in the likelihood and the draws stay as they
are, the magnitude adjustment of Ribatet, Cooley, and Davison (2009,
sec. 2.1). The interval is never narrowed, so counts with fewer large
values than the model expects (many structural zeros) keep a
conservative interval.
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

The studies are in `validation/` in the source repository, and their
results travel with the package. The header of each script states its
aims, data, estimand, methods, performance measures and number of
experiments in the order of Morris et al. (2019). A number in
parentheses is the Monte Carlo standard error of the value before it.
[`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.md)
has the tables of every study; this section covers the checks of the
model and its computation.

### Calibration of the computation

Simulation-based calibration checks whether the draws come from the
posterior of the model as it is written (Talts et al., 2018). The
parameters are drawn from the prior, the data from the model given those
parameters, and the rank of each true value among independent draws of
the posterior is recorded. With exact draws every rank is uniform (Talts
et al., 2018, theorem 1).

There are 18 designs: the Student-t model with 5, 20 and 200 rows per
arm, with and without a covariate, the other families with 20 rows, and
priors on the effect chosen by the user. Those are several times
narrower than what the rows say or a mixture of two, and in the designs
with “errors” the centers have an error $`u`$ that the likelihood leaves
out, which [comes from the covariates or from skewed
values](#likelihood). Each one has 1,000 simulated data sets and 127
draws per fit, kept far enough apart to be independent: at most half of
the smallest effective sample size over 19 quantiles, the bulk and the
tail of every quantity (Talts et al., 2018, algorithm 2). The quantities
are the parameters and what a user reads from them, with the log
likelihood and the log prior, which reveal errors that no parameter
shows (Modrák et al., 2025, sec. 6.1).

The lines show the empirical distribution of the ranks minus the uniform
one. Inside the shaded band, 95% of the time, go all the points of a
line whose ranks are uniform (Säilynoja et al., 2022).

![Twenty small charts with lines of rank differences. In eighteen of
them the lines stay inside a grey band around zero or touch its edge. In
the last two, the controls, some lines leave it by far.
](model_files/figure-html/fig-sbc-1.png)

Figure 1: Ranks of the true values among the posterior draws: the
distance of their distribution from the uniform one, one line per
quantity, with the 95% simultaneous band of Säilynoja et al. (2022). The
last two panels are negative controls, models that are wrong on purpose.

The table gives, for each design, the quantity with the smallest p-value
of the gamma statistic (Modrák et al., 2025, eq. 7) and that p-value
after the correction of Holm (1979) for all the quantities of the
design. A design passes when it is above 0.05. One that falls below is
simulated again with ten times as many data sets and other seeds, and
the repetition decides, since 18 correct designs tested at 5% give at
least one false alarm in up to 60% of the runs.

| Design | Quantities | Least uniform | p-value | After Holm | Smallest effective sample | After Holm, repeated | Passes |
|:---|---:|:---|---:|---:|---:|:---|:---|
| Student-t, 5 rows | 10 | nu | 0.0360 | 0.360 | 634 |  | yes |
| Student-t, 20 rows | 10 | sigma treatment | 0.0027 | 0.027 | 905 | 0.24 | yes |
| Student-t, 200 rows | 10 | nu | 0.0650 | 0.650 | 1340 |  | yes |
| Student-t, 5 rows, covariate | 12 | nu | 0.0590 | 0.710 | 9 |  | yes |
| Student-t, 20 rows, covariate | 12 | sigma treatment | 0.0370 | 0.440 | 645 |  | yes |
| Student-t, 200 rows, covariate | 12 | b treatment | 0.0310 | 0.370 | 1093 |  | yes |
| lognormal, 20 rows | 10 | sigma reference | 0.0120 | 0.120 | 1618 |  | yes |
| lognormal, 20 rows, covariate | 12 | sigma treatment | 0.0310 | 0.370 | 1562 |  | yes |
| hurdle, 20 rows | 11 | mean log odds | 0.0390 | 0.430 | 348 |  | yes |
| binomial, 20 rows | 8 | log odds ratio | 0.3700 | 1.000 | 1460 |  | yes |
| count, 20 rows | 8 | log likelihood | 0.2000 | 1.000 | 593 |  | yes |
| survival, 20 rows | 14 | log likelihood | 0.0450 | 0.630 | 2569 |  | yes |
| control: wrong prior | 10 | mu reference | 0.0000 | 0.000 | 990 |  | no |
| control: ignored rows | 10 | log likelihood | 0.0000 | 0.000 | 1104 |  | no |
| Student-t, 20 rows, narrow prior | 10 | effect size | 0.0540 | 0.540 | 905 |  | yes |
| Student-t, 20 rows, mixture prior | 10 | difference | 0.0520 | 0.520 | 255 |  | yes |
| Student-t, 20 rows, narrow prior and errors | 12 | sigma reference | 0.0031 | 0.037 | 1129 | 1 | yes |
| Student-t, 20 rows, covariate and errors | 14 | b treatment | 0.2700 | 1.000 | 809 |  | yes |
| one group, 20 rows, narrow prior and error | 7 | log likelihood | 0.5100 | 1.000 | 877 |  | yes |
| count, 20 rows, narrow prior | 8 | log likelihood treatment | 0.1300 | 1.000 | 708 |  | yes |

The controls must fail. In the first, the true values come from priors
twice as wide as those of the model. In the second, the model does not
see a quarter of the rows of one arm; every parameter has uniform ranks
there, and the log likelihood of the rows finds it.

Calibration has limits. It covers the computation for data that the
model describes, with the constants that scale the prior fixed. It
cannot cover the prior that a user gets, whose scale comes from the
data, since no joint distribution of parameters and data exists then.
Coverage studies do that.

### Coverage with the default prior

In this study the true parameters of each experiment come from one fixed
population, and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
runs with its defaults, so the prior takes its center and its scale from
the same data that it then analyses. The effects of the population have
an SD of 0.2 to 2.5 SDs of the outcome.

| Rows per arm | Prior | Effects of 0.2 SD | Effects of 0.5 SD | Effects of 1 SD | Effects of 2.5 SD |
|---:|---:|---:|---:|---:|---:|
| 3 | classic | 100.0 (0.0) | 100.0 (0.0) | 100.0 (0.0) | 100.0 (0.0) |
| 5 | classic | 99.0 (0.2) | 99.4 (0.2) | 99.5 (0.2) | 99.4 (0.2) |
| 10 | classic | 98.0 (0.3) | 97.2 (0.4) | 98.1 (0.3) | 98.0 (0.3) |
| 20 | classic | 96.5 (0.4) | 96.1 (0.4) | 96.8 (0.4) | 96.7 (0.4) |
| 200 | classic | 94.9 (0.5) | 94.8 (0.5) | 95.3 (0.5) | 95.0 (0.5) |
| 3 | default | 99.6 (0.1) | 99.1 (0.2) | 98.2 (0.3) | 97.7 (0.3) |
| 5 | default | 98.8 (0.2) | 98.8 (0.2) | 98.2 (0.3) | 97.8 (0.3) |
| 10 | default | 98.2 (0.3) | 97.4 (0.4) | 97.9 (0.3) | 97.6 (0.3) |
| 20 | default | 96.8 (0.4) | 96.4 (0.4) | 96.9 (0.4) | 96.3 (0.4) |
| 200 | default | 95.1 (0.5) | 94.9 (0.5) | 95.0 (0.5) | 95.3 (0.5) |
| 3 | population | 94.5 (0.5) | 94.3 (0.5) | 94.5 (0.5) | 96.6 (0.4) |
| 5 | population | 95.0 (0.5) | 95.0 (0.5) | 95.3 (0.5) | 97.3 (0.4) |
| 10 | population | 95.5 (0.5) | 95.2 (0.5) | 95.7 (0.5) | 97.1 (0.4) |
| 20 | population | 94.8 (0.5) | 95.0 (0.5) | 95.4 (0.5) | 96.2 (0.4) |
| 200 | population | 94.5 (0.5) | 93.8 (0.5) | 95.1 (0.5) | 95.2 (0.5) |

Share of 95% intervals that hold the true difference, in percent {.table
.caption-top}

With the default prior the coverage goes from 94.9% to 99.6%. The prior
`population` is the true distribution of the effects; with it the
posterior keeps its promise on average over that population and its
intervals are the narrowest that do. For one fixed true effect no such
promise exists, and
[`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md)
gives the coverage effect by effect.

### Weighted points

Every scenario is fitted twice, with all the rows and with weighted
points, on the same data. `worst_relative` is the largest difference in
the mean and the 2.5% and 97.5% quantiles of the difference, the two
scales and $`\nu`$, in posterior standard deviations of the full fit. A
comparison passes below 5% of a posterior SD, or within 3.66 combined
Monte Carlo standard errors, the Bonferroni limit for the 384
comparisons of the study.

``` r

compression <- validation("compression")
compression[, c(
  "shape", "nu", "ratio", "n", "points", "worst_relative",
  "failed", "comparisons", "time_compressed", "time_full"
)]
#>    shape   nu ratio     n points worst_relative failed comparisons
#> 1      t  1.2     1  2000    154     0.06766958      0          12
#> 2      t  2.0     1  2000    165     0.06418065      0          12
#> 3      t  4.0     1  2000    182     0.07794639      0          12
#> 4      t 30.0     1  2000    192     0.04737251      0          12
#> 5      t  1.2     3  2000    154     0.06763716      0          12
#> 6      t  2.0     3  2000    152     0.09657418      0          12
#> 7      t  4.0     3  2000    171     0.08614878      0          12
#> 8      t 30.0     3  2000    191     0.08892812      0          12
#> 9      t  1.2    10  2000    135     0.06686549      0          12
#> 10     t  2.0    10  2000    154     0.09765859      0          12
#> 11     t  4.0    10  2000    165     0.11841312      0          12
#> 12     t 30.0    10  2000    189     0.04009230      0          12
#> 13     t  1.2     1 10000    162     0.09785201      0          12
#> 14     t  2.0     1 10000    180     0.06420492      0          12
#> 15     t  4.0     1 10000    179     0.07529502      0          12
#> 16     t 30.0     1 10000    196     0.10989441      0          12
#> 17     t  1.2     3 10000    172     0.11870682      0          12
#> 18     t  2.0     3 10000    172     0.08597723      0          12
#> 19     t  4.0     3 10000    168     0.08652538      0          12
#> 20     t 30.0     3 10000    196     0.07834510      0          12
#> 21     t  1.2    10 10000    164     0.05707677      0          12
#> 22     t  2.0    10 10000    169     0.10018509      0          12
#> 23     t  4.0    10 10000    188     0.08174439      0          12
#> 24     t 30.0    10 10000    199     0.03495229      0          12
#>    time_compressed time_full
#> 1        0.7216389  1.673267
#> 2        0.7255399  1.351144
#> 3        0.6862450  1.549666
#> 4        0.5738969  1.180062
#> 5        0.5561299  1.357447
#> 6        0.7580731  1.376917
#> 7        0.6610630  1.534791
#> 8        0.6049032  1.303864
#> 9        0.6954899  1.297172
#> 10       0.5958040  1.541864
#> 11       0.6213698  1.478177
#> 12       0.7453518  1.207620
#> 13       0.5936141  6.041292
#> 14       0.9660430  7.581221
#> 15       0.8063970  7.521536
#> 16       0.6845570  5.550408
#> 17       0.6572411  6.055251
#> 18       0.8197651  7.764449
#> 19       0.7424841  7.682877
#> 20       0.6607001  5.633701
#> 21       0.6078901  5.836256
#> 22       0.7017441  7.693146
#> 23       0.7642441  7.368577
#> 24       0.6995890  5.514564
```

### Covariates

With covariates the difference is the effect on the population that the
units come from. The first table repeats the design of Lin (2013,
p. 304): the standard deviation of the estimates over random
assignments, times 1,000. One slope per arm keeps its precision when
three quarters of the units are treated, and one common slope loses it.

| Share treated | No covariate |      best2 | Common slope | A slope per arm |
|--------------:|-------------:|-----------:|-------------:|----------------:|
|          0.50 |   55.9 (1.3) | 49.5 (1.1) |   49.7 (1.1) |      49.3 (1.1) |
|          0.75 |   94.7 (2.1) | 79.6 (1.8) |  181.9 (4.1) |      79.8 (1.8) |

In `adjustment.R` each family is fitted with and without a covariate.
Coverage with the covariate goes from 93.4% to 97.2% over its 38 cells.
The highest ones come from 2 and 3 rows per covariate in an arm, where
the intervals are wider than needed and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns.

When the spread of the log outcome grows with the covariate, the
lognormal model with one log scale per arm puts each mean 3.7% low at
50,000 buyers per arm;
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
asks to confirm that the spread does not change with the covariates.

### Counts with covariates

With a mean that grows linearly with the covariate, a negative binomial
regression averaged over it misses the difference of the arm means by
13% (200,000 units per arm). The averaged Poisson regression and the arm
means agree.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
therefore adjusts counts with the linear model.

### Other families and functions

[`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.md)
has the coverage of counts and of times to an event for shapes that the
models do not contain, of the shrunken intervals of
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
and the studies of
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
and the decision guards.
[`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)
covers the claims of every function with their limits.

## References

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

Hausman, J. A. (1978). Specification tests in econometrics.
*Econometrica, 46*(6), 1251-1271. https://doi.org/10.2307/1913827

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
processes in models for life history data. *The Annals of Statistics,
18*(3), 1259-1294. https://doi.org/10.1214/aos/1176347749

Holm, S. (1979). A simple sequentially rejective multiple test
procedure. *Scandinavian Journal of Statistics, 6*(2), 65-70.

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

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

Modrák, M., Moon, A. H., Kim, S., Bürkner, P., Huurre, N., Faltejsková,
K., Gelman, A., & Vehtari, A. (2025). Simulation-based calibration
checking for Bayesian computation: The choice of test quantities shapes
sensitivity. *Bayesian Analysis, 20*(2), 461-488.
https://doi.org/10.1214/23-BA1404

Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
studies to evaluate statistical methods. *Statistics in Medicine,
38*(11), 2074-2102. https://doi.org/10.1002/sim.8086

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
https://doi.org/10.3982/ECTA9097

Ribatet, M., Cooley, D., & Davison, A. C. (2009). *Bayesian inference
from composite likelihoods, with an application to spatial extremes*.
arXiv. https://doi.org/10.48550/arXiv.0911.5357

Robbins, H., & Zhang, C.-H. (1989). Estimating the superiority of a drug
to a placebo when all and only those patients at risk are treated with
the drug. *Proceedings of the National Academy of Sciences, 86*,
3003-3005.

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152. https://doi.org/10.1186/1471-2288-13-152

Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sørbye, S. H.
(2017). Penalising model component complexity: A principled, practical
approach to constructing priors. *Statistical Science, 32*(1), 1-28.
https://doi.org/10.1214/16-STS576

Stan Development Team. Prior choice recommendations, section “Prior for
the shape parameter in negative-binomial distribution”.
https://github.com/stan-dev/stan/wiki/Prior-Choice-Recommendations

Säilynoja, T., Bürkner, P.-C., & Vehtari, A. (2022). Graphical test for
discrete uniformity and its applications in goodness-of-fit evaluation
and multiple sample comparison. *Statistics and Computing, 32*, 32.
https://doi.org/10.1007/s11222-022-10090-6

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
