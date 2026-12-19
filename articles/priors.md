# Choosing priors

A Bayesian analysis combines the data with a prior: a statement of which
results were plausible before the data arrived. If you have not used
priors before, this vignette tells you what best2 assumes, when to keep
it, when to change it, and how to check that the choice didn’t decide
the result.

Our short answer: keep the default. It lets the data decide, and the
package’s checks tell you when that is not the case. In our own work we
change it in two situations only: when we have many past experiments on
the same metric, and when a small study needs a stated range of
plausible effects to keep its estimates sane.

``` r

library(best2)
```

## What the default believes

The prior that matters most is the one on the difference between the
arms. The default is a normal distribution centred at no difference,
with the standard deviation of the outcome as its spread. Print the
priors with the outcome’s scale to see what that means in your units:

``` r

baseline <- checkout$minutes_before
print(best_priors(), scale = sd(baseline))
#> Priors: default
#>   difference: 95% of the prior lies between -4.8 and 4.8, centred on no
#>               difference. It counts as about 2 rows per arm of data.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 4.8.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.
```

For checkout times, with an SD of about 2.5 minutes, the default gives
most of its weight to differences within about 5 minutes either way and
makes differences of 10 minutes or more very unlikely. Near zero it is
almost flat: a difference of half a minute is 98% as plausible as none.
Real effects of a checkout page are that small, so the prior barely
moves the estimate:

``` r

autoplot(best_priors(), baseline = baseline, rope = 0.25)
```

![](priors_files/figure-html/unnamed-chunk-3-1.png)

The other priors are on the spread of each arm (a half-normal on the
scale of the outcome) and on `nu`, which says how heavy the tails are.
The prior on `nu` lets the data choose between heavy tails with outliers
and nearly normal data, so a few extreme values don’t drag the estimate.

## Measuring the strength of a prior

The easiest way to judge a prior is to ask how much data it is worth.
best2 reports it as rows per arm: the amount of data that would carry as
much information about the difference as the prior does (Morita et al.,
2008). The default counts as about 2 rows per arm, so a study with a few
hundred rows is decided by its data. A prior worth as many rows as the
study itself is a strong claim and needs a source.

## When to choose something else

[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
lists the sensible options for your situation, says what each one
believes in your units, and marks the one to use:

``` r

guide <- best_prior_guide(
  baseline = baseline, plausible = 1, rope = 0.25, n = 800
)
guide
#> Prior choices for an analysis
#> 
#> ✔ default (recommended)
#>     Difference: 95% of the prior lies between -4.8 and 4.8, centred on no
#>     difference. It counts as about 2 rows per arm of data.
#>     Use for: Almost always. The data decide, and plans keep their error
#>     rates.
#> 
#> - plausible range
#>     Difference: 95% of the prior lies between -0.98 and 0.98, centred on no
#>     difference. It counts as about 48 rows per arm of data.
#>     Use for: Small studies, where the data alone allow wild estimates, when
#>     you can say how large a difference could be.
#> 
#> - skeptical
#>     Difference: 95% of the prior lies between -0.49 and 0.49, centred on no
#>     difference. It counts as about 190 rows per arm of data.
#>     Use for: Readers who want strong evidence before believing a
#>     difference. Fewer false positives.
#>     Mind: Less power: a real difference needs more data to show.
#> 
#> - classic
#>     Difference: implied by flat priors on each arm's center; any
#>     difference, up to thousands of SDs, is about equally likely.
#>     Use for: Reproducing results of the BEST package, or small studies
#>     where large differences are possible: it doesn't pull them toward zero.
#>     Mind: Intervals are wider: 1.3 to 2.1 times the default's at 5-10 rows
#>     per arm in the package's study. It expects data far outside anything
#>     observed.
#> 
#> Why: Nothing here calls for more than the default, which counts as about 2 rows per arm and lets the data decide.
#> 
#> Pass one to best_fit(priors = ) or best_plan(priors = ), for example guide$priors[[1]]. Never centre a prior on the difference you hope for.
```

``` r

autoplot(guide)
```

![](priors_files/figure-html/unnamed-chunk-5-1.png)

The column `worth` holds each option’s rows per arm, and the line after
the options says why the recommended one was chosen.

Take an option from the guide by its position, and pass it to
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
or
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md):

``` r

fit <- best_fit(checkout, minutes, arm, priors = guide$priors[[2]])
```

The cases where another prior helps:

- **Very small studies.** With a handful of rows per arm, the data alone
  allow wild estimates. If you can say how large a difference could
  plausibly be, `plausible =` gives a prior that keeps the estimate in
  that range. The study at the end of this vignette shows how the
  default and the classic priors behave in samples that small.
- **What you expect from earlier work.** State a best guess and how far
  from it a difference would surprise you, in outcome units or as a
  percent of the baseline mean, and
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  finds the prior.
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  takes statements such as “below -1 with probability 10%, below 2 with
  probability 90%” and matches them, as Gronau et al. (2021) do for A/B
  tests. Give the result to the guide as `beliefs =` to see how strong
  it is.

``` r

prior_from_beliefs(guess = 0, surprise = 1)
#> <prior> Normal(0, 0.51)
prior_from_beliefs(
  guess = 2, surprise = 5, unit = "percent",
  baseline_mean = mean(baseline), tails = "heavy"
)
#> <prior> Student-t(df 3, 0.127, 0.0998)
```

- **A track record of past experiments.** Twenty or more earlier tests
  of the same metric say what effects to expect (Deng, 2015).
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  fits their distribution and
  [`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
  turns it into a prior for the next test: the distribution of the
  effect of a new test, with the uncertainty about the past included.
  Its heavy tails pull small, noisy estimates toward the typical effect
  and let a real large effect through (Azevedo et al., 2019). It is also
  robust: 20% of it is the default, so if the new test behaves unlike
  the past ones, the default part takes over and the data decide
  (Schmidli et al., 2014).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  reports how much weight the past kept.
- **Skeptical readers.** A narrow prior centred at no difference demands
  more evidence before a difference shows. It lowers false positives and
  power together.
- **Reproducing `BEST`.** `best_priors("classic")` gives the priors of
  Kruschke (2013).

## What not to do

- **Don’t centre a prior on the difference you hope for.** Plans with
  interim looks assume the data decide. In the package’s study, a prior
  centred at twice the ROPE made a plan ship far more often than planned
  when the true difference sat on the ROPE limit:

``` r

rates <- utils::read.csv(system.file(
  "validation", "plans.csv",
  package = "best2"
))
rates[rates$prior != "skeptical", c("plan", "prior", "target", "ship")]
#>                        plan      prior target       ship
#> 1                  one look    default  0.050 0.03666667
#> 3                  one look optimistic  0.050 0.29666667
#> 4  O'Brien-Fleming, 4 looks    default  0.025 0.02666667
#> 6  O'Brien-Fleming, 4 looks optimistic  0.025 0.17166667
#> 7  Pocock spending, 4 looks    default  0.025 0.02166667
#> 9  Pocock spending, 4 looks optimistic  0.025 0.18000000
#> 10 Pocock constant, 4 looks    default  0.025 0.02166667
#> 12 Pocock constant, 4 looks optimistic  0.025 0.18000000
```

- **Don’t choose the prior after seeing the result.** Fix it with the
  ROPE, before the data.
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  records it, and
  [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  writes it into the methods.
- **Don’t take a narrow prior from intuition alone.** A narrow prior is
  a strong claim. If you can’t point to data behind it, such as past
  experiments or a pilot study, keep the default.

## Check that the prior didn’t decide

Three checks, each one line:

``` r

fit <- best_fit(checkout, minutes, arm,
  rope = 0.25, better = "lower",
  seed = 1
)
```

``` r

best_sensitivity(fit)
#> Power-scaling sensitivity (Kallioinen et al., 2024). Values of 0.05 or more matter.
#> ✔ The data dominate the prior.
#> 
#> # A tibble: 6 × 4
#>   variable           prior likelihood diagnosis    
#>   <chr>              <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.000596     0.0943 data dominate
#> 2 mu_treatment    0.000335     0.0898 data dominate
#> 3 sigma_reference 0.00230      0.0770 data dominate
#> 4 sigma_treatment 0.00263      0.0971 data dominate
#> 5 difference      0.000253     0.0836 data dominate
#> 6 nu              0.00329      0.106  data dominate
```

[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
weakens and strengthens the prior and measures how much the result moves
(Kallioinen et al., 2024). “The data dominate the prior” is what you
want to read. With `method = "refit"` it refits under the other priors
of the guide, so you can report how the estimate would change:

``` r

best_sensitivity(fit, method = "refit", data = checkout)
```

The prior predictive chart draws data sets the priors expect before
seeing any data. Sensible priors expect data on the scale of what you
observed:

``` r

autoplot(fit, type = "prior_predictive")
```

![](priors_files/figure-html/unnamed-chunk-12-1.png)

With a robust prior from past experiments,
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
adds one more line: the weight the past experiments kept after the data.
A weight that collapses means this test disagrees with the past; report
both estimates.

And
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
checks the prior along with the other assumptions; for a plan it warns
when the prior is strong next to the data at the first look, or centred
away from no difference.

## Small samples: default against classic

The package’s study fits normal data with 5 to 10 rows per arm, under
the default and the classic priors. `bias` is the average error of the
estimate, `rmse` its typical size, and `coverage` how often the 95%
interval contains the true difference:

``` r

small <- utils::read.csv(system.file(
  "validation", "small-samples.csv",
  package = "best2"
))
small[, c(
  "rows_per_arm", "difference", "prior", "bias", "rmse",
  "coverage", "width"
)]
#>    rows_per_arm difference   prior         bias      rmse  coverage    width
#> 1             5        0.0 default  0.002214234 0.4513825 0.9733333 2.131990
#> 2             5        0.0 classic  0.002869918 0.6558919 0.9866667 4.561538
#> 3             5        0.5 default -0.172312714 0.5004794 0.9633333 2.173747
#> 4             5        0.5 classic -0.026624738 0.6673136 0.9933333 4.576156
#> 5             5        1.0 default -0.312195880 0.6005304 0.9066667 2.322282
#> 6             5        1.0 classic -0.029218330 0.6794783 0.9900000 4.615345
#> 7             5        2.0 default -0.500748972 0.7669497 0.8500000 2.640361
#> 8             5        2.0 classic -0.046866257 0.6531335 0.9900000 4.509682
#> 9             8        0.0 default -0.007478489 0.4053563 0.9833333 1.807290
#> 10            8        0.0 classic -0.010370429 0.5320382 0.9833333 2.576360
#> 11            8        0.5 default -0.117631806 0.4333554 0.9833333 1.845477
#> 12            8        0.5 classic -0.004803863 0.5323875 0.9900000 2.594276
#> 13            8        1.0 default -0.210907989 0.4797886 0.9366667 1.919093
#> 14            8        1.0 classic -0.003013213 0.5097331 0.9866667 2.598643
#> 15            8        2.0 default -0.310743329 0.5637550 0.9000000 2.113587
#> 16            8        2.0 classic  0.001135093 0.4907365 0.9900000 2.593922
#> 17           10        0.0 default -0.033686557 0.3555859 0.9833333 1.625110
#> 18           10        0.0 classic -0.043174078 0.4445858 0.9833333 2.114146
#> 19           10        0.5 default -0.107355078 0.3894865 0.9700000 1.650855
#> 20           10        0.5 classic -0.013553141 0.4556162 0.9766667 2.115672
#> 21           10        1.0 default -0.183588110 0.4440516 0.9300000 1.696636
#> 22           10        1.0 classic -0.013614270 0.4598045 0.9833333 2.103672
#> 23           10        2.0 default -0.243386234 0.5220789 0.8900000 1.828788
#> 24           10        2.0 classic  0.002151793 0.4740933 0.9700000 2.097765
```

For differences up to 1 SD the default is the more accurate choice:
smaller errors and intervals about half as wide at 5 rows per arm. A
difference of 2 SD is another matter. The default counts as 2 rows per
arm, a fifth of a 10-row arm, and it pulls such a difference toward
zero: 25% too small at 5 rows per arm, 12% at 10, with 95% intervals
that miss it 10-15% of the time. The classic priors stay unbiased there,
with wider intervals.

So: with fewer than about 20 rows per arm, ask whether differences of 2
SD or more are possible. If they are, give the guide your plausible
range or use the classic priors, and compare with
`best_sensitivity(method = "refit")`. `best_assumptions(fit)` warns when
the prior is heavy next to the data. A heavier-tailed default was tested
and didn’t help: the pull comes from the prior’s scale, and heavier
tails don’t reduce it.

Why do the intervals miss the large differences more often? A 95%
credible interval covers the truth 95% of the time on average over the
differences the prior expects. For one fixed difference far from the
prior’s center, its frequentist coverage is lower, and for differences
near the center it is higher; Koenker and Gu (2026, sec. 11.2, Fig.
11.1) show this for a normal prior. With enough data the prior stops
mattering and the two kinds of coverage meet. In small samples, if you
need the frequentist guarantee for every possible difference,
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
gives the classical intervals next to the posterior.

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
https://doi.org/10.1257/pandp.20191003

Deng, A. (2015). Objective Bayesian two sample hypothesis testing for
online controlled experiments. *Proceedings of the 24th International
Conference on World Wide Web Companion*, 923-928.
https://doi.org/10.1145/2740908.2742563

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39. https://doi.org/10.18637/jss.v100.i17

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024).
Detecting and diagnosing prior and likelihood sensitivity with
power-scaling. *Statistics and Computing, 34*, 57.
https://doi.org/10.1007/s11222-023-10366-5

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

Morita, S., Thall, P. F., & Müller, P. (2008). Determining the effective
sample size of a parametric prior. *Biometrics, 64*(2), 595-602.
https://doi.org/10.1111/j.1541-0420.2007.00888.x

Schmidli, H., Gsteiger, S., Roychoudhury, S., O’Hagan, A.,
Spiegelhalter, D., & Neuenschwander, B. (2014). Robust
meta-analytic-predictive priors in clinical trials with historical
control information. *Biometrics, 70*(4), 1023-1032.
https://doi.org/10.1111/biom.12242
