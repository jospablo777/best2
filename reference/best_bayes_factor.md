# Bayes factor for an effect

How much more likely the data are if there is an effect, with sizes
spread as `prior` says, than if there is none. A Bayes factor `bf10` of
12 means the data are 12 times more likely under the effect; 1/12 means
they are 12 times more likely under no effect.

## Usage

``` r
best_bayes_factor(
  fit,
  prior = NULL,
  direction = c("two_sided", "better", "worse")
)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with the Student-t, binomial or count family. For conversions the
  effect is the log odds ratio, and for counts the log rate ratio, whose
  priors those models set.

- prior:

  The distribution of effects under the alternative, made with
  [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md),
  [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  or
  [`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md),
  in the units of the difference (the log odds ratio for conversions,
  the log rate ratio for counts). `NULL` (default) uses the effect prior
  given to the fit, or a normal with an SD of one SD of the outcome when
  the fit used the default. Fix it before the data, from the size of
  effects you expect; a prior centred at 0 with a scale near the effects
  that matter is a common choice.

- direction:

  `"two_sided"` (default) for an effect in either direction; `"better"`
  or `"worse"` for an effect only in that direction, as set by `better`
  in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

## Value

A tibble of class `best2_bayes_factor` with one row per contrast:
`contrast`, `direction`, `estimate` and `std_error` (the normal
approximation of the likelihood), `bf10`, `log_bf10`, `log_bf10_mcse`,
`prior_needed` and `prior`. `log_bf10_mcse` is the Monte Carlo SE of the
log Bayes factor (0 when the rows give the estimate). It leaves out one
source:
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
widens the posterior for skewed values only beyond a limit of 10% in the
variance, and near that limit one seed can widen it and another one not.
`prior_needed` is the prior probability that the favoured hypothesis
needs for a posterior one of 95%, and `prior` describes the prior under
the alternative.

## Details

Its use in A/B tests is the stopping rule: with a proper prior fixed
before the data, stopping the first time `bf10` exceeds `1 / alpha`
declares an effect that is not there with probability at most `alpha`,
however often the data are checked (Schultzberg & Frånberg, 2026, sec.
3.2.1). In their simulations with a check after every pair of rows, this
rule kept the false positive rate at 3.9%, where a posterior probability
rule under a flat prior reached 45% (table 2). The guarantee needs a
proper prior: with a very wide one, such as the classic priors of
Kruschke (2013), almost any data favour no effect, the paradox of
Lindley (1957), so they are refused.

The fit's posterior gives the likelihood of the effect under a normal
approximation: a normal prior, the default, is divided out exactly by
subtracting precisions, and other priors by weighting the draws by one
over the prior density. With a prior that you chose, the t model runs
with the default one too, and that run gives the likelihood. In the
other models such a prior can say more than the data or lie far from
them, and then too little is left to divide. The rows give the estimate
and its variance in those fits, or a run with the default prior when
there are covariates.

Conversion rates with uniform priors (`best_priors("independent")` and
rates measured on the same units) have no prior on the log odds ratio.
Their draws are first weighted to follow the default model, so the Bayes
factor is the one of a fit with the default priors.

A Bayes factor is not the probability of an effect. That one also needs
how likely an effect was before the data, so Kruschke (2021, p. 1288)
asks for the prior probability with which the conclusion reaches a
posterior probability of 95%: `prior_needed`. With a Bayes factor of 10
it is 0.655, so an effect that was as likely as not before the data is
still below 95%.

## Formulas

With \\\hat\delta\\ and \\v\\ the estimate and variance of the effect
and \\p_1\\ the prior of `prior`, \$\$\mathrm{BF}\_{10} = \frac{\int
N(\hat\delta \mid \delta, v)\\ p_1(\delta)\\ d\delta}{N(\hat\delta \mid
0, v)}.\$\$ For a normal prior \\N(0, \tau^2)\\ it is \$\$\log
\mathrm{BF}\_{10} = \frac{1}{2}\log\frac{v}{v + \tau^2} +
\frac{\hat\delta^2 \tau^2}{2v(v + \tau^2)}\$\$, the ratio of the two
normal marginal densities of \\\hat\delta\\. A one-sided `direction`
keeps the prior on one side of 0, renormalized.

The draws of the fit have mean \\m\\ and variance \\V\\. When the fit's
prior is \\N(m_0, \tau_0^2)\\, \$\$\frac{1}{v} = \frac{1}{V} -
\frac{1}{\tau_0^2}, \qquad \hat\delta = v \left(\frac{m}{V} -
\frac{m_0}{\tau_0^2}\right).\$\$ With another prior \\p_0\\, draws
\\\delta_s\\ and weights \\w_s \propto 1/p_0(\delta_s)\\ give
\\\hat\delta = \sum_s w_s \delta_s\\ and \\v = \sum_s w_s (\delta_s -
\hat\delta)^2\\. For the t model with a prior that you chose, the draws
are those of the run with the default prior. In the other models, when
such a prior has \\V \ge \tau_0^2 / 2\\, or the division moves the
estimate by more than \\2 \sqrt{V}\\, the rows give both: the difference
of the means for `family = "mean"`, and the log of the ratio of the
total rates for counts. Conversions take the weights below.

For rates \\p_r\\ and \\p_t\\ with uniform priors, \\\beta\\ the mean of
their log odds and \\N(b, 2^2)\\ its default prior, the draws take the
weights \$\$w_s \propto \frac{N(\beta_s \mid b, 2^2)\\ N(\delta_s \mid
0, 1)}{p_r (1 - p_r)\\ p_t (1 - p_t)}\$\$ before \\m\\ and \\V\\ are
taken, since a uniform prior on \\p\\ is the density \\p(1 - p)\\ on its
log odds. Rates of the same units also take \\\sqrt{\theta_1 \theta_2
\theta_3 \theta_4} / u\\, with \\\theta\\ the shares of units by their
two answers and \\u\\ the width of the values that the two rates leave
for the share with both. It gives that share a uniform prior.

Under no effect, \\\mathrm{BF}\_{10}\\ computed as data arrive is a
nonnegative martingale, and Ville's inequality gives \$\$P\left(\sup_n
\mathrm{BF}\_{10,n} \ge 1/\alpha \mid H_0\right) \le \alpha\$\$
(Schultzberg & Frånberg, 2026, sec. 3.2.1, eq. 5; Ville, 1939).
`prior_needed` is \\19 / (19 + B)\\, with \\B\\ the Bayes factor in
favour of the hypothesis that the data favour.

## References

Lindley, D. V. (1957). A statistical paradox. *Biometrika, 44*(1-2),
187-192.
[doi:10.1093/biomet/44.1-2.187](https://doi.org/10.1093/biomet/44.1-2.187)

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
[doi:10.48550/arXiv.2608.12949](https://doi.org/10.48550/arXiv.2608.12949)

Ville, J. (1939). *Étude critique de la notion de collectif*.
Gauthier-Villars.

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
Human Behaviour, 5*, 1282-1291.
[doi:10.1038/s41562-021-01177-7](https://doi.org/10.1038/s41562-021-01177-7)

## See also

Other effects and decisions:
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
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
# Effects of a few IQ points are plausible
best_bayes_factor(fit, prior = prior_normal(0, 5))
#> drug - placebo: BF10 = 1.07 (log BF10 0.07, Monte Carlo SE 0.18)
#>   With effects spread as Normal(0, 5) on the difference, the data are 1.07 times more likely under an effect than under none.
#> To be 95% sure of an effect you had to give it a probability of at least 95%
#>   before the data.
#> 
#> Stopping the first time BF10 exceeds 1 / alpha keeps false positives below alpha under any schedule of looks, if the prior was fixed before the data.
#> 
#> # A tibble: 1 × 9
#>   contrast       direction estimate std_error  bf10 log_bf10 log_bf10_mcse
#>   <chr>          <chr>        <dbl>     <dbl> <dbl>    <dbl>         <dbl>
#> 1 drug - placebo two_sided     1.02     0.459  1.07   0.0682         0.181
#> # ℹ 2 more variables: prior_needed <dbl>, prior <chr>
best_bayes_factor(fit, prior = prior_normal(0, 5), direction = "better")
#> drug - placebo: BF10 = 2.11 (log BF10 0.75, Monte Carlo SE 0.18)
#>   With effects in the better direction spread as Normal(0, 5) on the difference, the data are 2.11 times more likely under an effect than under none.
#> To be 95% sure of an effect you had to give it a probability of at least 90%
#>   before the data.
#> 
#> Stopping the first time BF10 exceeds 1 / alpha keeps false positives below alpha under any schedule of looks, if the prior was fixed before the data.
#> 
#> # A tibble: 1 × 9
#>   contrast       direction estimate std_error  bf10 log_bf10 log_bf10_mcse
#>   <chr>          <chr>        <dbl>     <dbl> <dbl>    <dbl>         <dbl>
#> 1 drug - placebo better        1.02     0.459  2.11    0.748         0.185
#> # ℹ 2 more variables: prior_needed <dbl>, prior <chr>
# }
```
