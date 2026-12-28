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
with 2.5 times the standard deviation of the outcome as its spread.
Print the priors with the outcome’s scale to see what that means in your
units:

``` r

baseline <- checkout$minutes_before
print(best_priors(), scale = sd(baseline))
#> Priors: default
#>   difference: 95% of the prior lies between -12 and 12, centred on no
#>               difference. It counts as less than 1 row per arm of data.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 12.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.
```

For checkout times, with an SD of about 2.5 minutes, the default gives
most of its weight to differences within about 12 minutes either way.
That is far more than any page can do, and it is on purpose. Between no
difference and one of half a minute it is flat for all practical
matters, so it doesn’t move the estimate:

``` r

autoplot(best_priors(), baseline = baseline, rope = 0.25)
```

![Prior densities of the difference for 1 options; the default prior
puts 95% between -12 and
12.](priors_files/figure-html/unnamed-chunk-3-1.png)

The other priors are on the spread of each arm (a half-normal on the
scale of the outcome) and on `nu`, which says how heavy the tails are.
The prior on `nu` lets the data choose between heavy tails with outliers
and nearly normal data, so a few extreme values don’t drag the estimate.

## Measuring the strength of a prior

The easiest way to judge a prior is to ask how much data it is worth.
best2 reports it as rows per arm: the amount of data that would carry as
much information about the difference as the prior does (Morita et al.,
2008). The default counts as a third of a row per arm, so even a small
study is decided by its data. A prior worth as many rows as the study
itself is a strong claim and needs a source.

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
#>     Difference: 95% of the prior lies between -12 and 12, centred on no
#>     difference. It counts as less than 1 row per arm of data.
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
#>     Mind: Intervals are wider: 1.3 to 1.8 times the default's with 5 rows
#>     per arm in the package's study, and up to 1.2 times with 10. It expects
#>     data far outside anything observed.
#> 
#> Why: Nothing here calls for more than the default, which counts as less than one row per arm and lets the data decide.
#> 
#> Pass one to best_fit(priors = ) or best_plan(priors = ), for example guide$priors[[1]]. Never centre a prior on the difference you hope for.
```

``` r

autoplot(guide)
```

![Prior densities of the difference for 3 options; the default prior
puts 95% between -12 and
12.](priors_files/figure-html/unnamed-chunk-5-1.png)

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
  that range. The study at the end of this vignette shows what the
  default does in samples that small.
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
#>                        plan      prior target   ship
#> 1                  one look    default  0.050 0.0420
#> 3                  one look optimistic  0.050 0.2975
#> 4  O'Brien-Fleming, 4 looks    default  0.025 0.0225
#> 6  O'Brien-Fleming, 4 looks optimistic  0.025 0.1745
#> 7  Pocock spending, 4 looks    default  0.025 0.0215
#> 9  Pocock spending, 4 looks optimistic  0.025 0.1740
#> 10 Pocock constant, 4 looks    default  0.025 0.0215
#> 12 Pocock constant, 4 looks optimistic  0.025 0.1780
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
#>   variable            prior likelihood diagnosis    
#>   <chr>               <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.0000909     0.0855 data dominate
#> 2 mu_treatment    0.000285      0.0975 data dominate
#> 3 sigma_reference 0.000918      0.0863 data dominate
#> 4 sigma_treatment 0.000894      0.0867 data dominate
#> 5 difference      0.000189      0.0879 data dominate
#> 6 nu              0.00181       0.0987 data dominate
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

![Observed values of minutes and ten data sets simulated from the
priors. \<1% of simulated values lie beyond 10 times the observed
range.](priors_files/figure-html/unnamed-chunk-12-1.png)

A prior of your own can also be plainly wrong, and the usual reason is
the units. Ten Gentoo penguins of Palmer Station weigh about 4,900 grams
(Gorman et al., 2014). Here we write a prior for them as if a difference
of 50 were a lot:

``` r

gentoo <- data.frame(
  grams = c(5000, 4750, 5950, 4950, 5050, 4200, 4450, 5000, 4750, 4700)
)
wrong <- best_fit(gentoo, grams,
  seed = 1, priors = best_priors(effect = prior_normal(0, 50))
)
#> Warning: Your prior and the data contradict each other.
#> ✖ For grams - 0 the prior expects 0, give or take 50. The data alone say 4860.
#> ✖ An estimate that far has probability less than 0.0001 if the prior is right.
#>   The result is a compromise that neither of them supports.
#> ℹ Fit without `effect` in `best_priors()` to see what the data say, and look
#>   for the mistake: the units of the prior are a common one.
wrong
#> grams: center minus 0
#> Estimates the center minus 0.
#> 
#>   10  95% HDI [-97, 103]
#> 
#>   Center above 0 with probability 58%
#> 
#> 10 rows. Student-t model, your own priors. Another seed would move the limits
#> by about 5.5.
#> 
#> ! 1 warning about this fit: best_notes(fit)
```

The model says that a penguin weighs 10 grams. It doesn’t know the
spread of the weights, so it prefers a spread of thousands of grams to
an average that the prior forbids. So
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
runs the model with the default prior too, compares yours with that
answer, and warns (Box, 1980). In our simulations the warning comes in
0.8% of the fits whose prior is right, and from 20 rows per group on in
at least 100% of those whose prior is far away, however narrow it is.

`best_check(fit, data)` also puts the answer without your prior next to
the classical results, so your readers can see how much of the result
comes from the prior.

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

## How wide must a default be?

A default prior works for people who will never read this page, so it
has to be right in silence. We learned this the hard way. The first
versions of best2 used a narrower one, with a spread of 1 SD. It looked
sensible, since few experiments move anything by a whole SD, and it made
small studies more precise. Then we tested it against the truth: we drew
thousands of studies of every size, with true differences from none to
huge, and counted how often the 95% interval held them.

``` r

library(ggplot2)
study <- utils::read.csv(system.file(
  "validation", "default-prior.csv",
  package = "best2"
))
two <- study[
  study$prior %in% c("sd_1", "sd_2.5") & study$rows_per_arm <= 20,
]
two$prior <- ifelse(two$prior == "sd_1", "1 SD wide", "2.5 SDs wide")
two$size <- factor(
  paste(two$rows_per_arm, "rows per arm"),
  paste(c(5, 10, 20), "rows per arm")
)
ggplot(two, aes(factor(difference), coverage, color = prior, group = prior)) +
  geom_hline(yintercept = 0.95, linetype = "22") +
  geom_line(linewidth = 1) +
  geom_point(size = 2) +
  facet_wrap(~size) +
  scale_color_manual(values = c("#E06C2C", "#2F7FE6"), name = NULL) +
  scale_y_continuous(labels = function(x) paste0(100 * x, "%")) +
  labs(
    x = "True difference, in SDs", y = NULL,
    title = "How often the 95% interval holds the truth"
  ) +
  theme_minimal() +
  theme(legend.position = "bottom", panel.grid.minor = element_blank())
```

![Coverage of the 95% interval by true difference for two
priors](priors_files/figure-html/unnamed-chunk-15-1.png)

When the true difference was large, the narrow prior pulled the estimate
toward zero, and the interval missed the truth in up to 14% of the
studies instead of 5%. With 2.5 SDs, the width that rstanarm uses for
its coefficients ([Gabry & Goodrich,
2026](https://mc-stan.org/rstanarm/articles/priors.html)), the worst
case over all the sizes and differences is 6.6%. Heavier tails were not
the answer: a Student-t of the same width as the narrow prior failed
almost as much.

The wide default has a price, and it is small. With 5 rows per arm and
no real difference, its estimates are about a quarter less precise. If
you have so few data and you know how large a difference can be, say it
with `plausible =` in the guide, and you get that precision back with a
reason behind it. From 50 rows per arm on nobody will notice which of
the two was used.

With one group there was a second trap. The prior sits around the
reference, so a group with values near 100 compared with a reference of
0 was pulled toward 0, and 10 values around 102 came out as 50. Now the
distance to the reference counts in the width of the prior, and the
answer doesn’t depend on how far the reference is.

Why would an interval that is right 95% of the time miss some
differences more often? Because the 95% of a credible interval is an
average over the differences that the prior expects. For one fixed
difference far from its center the coverage is lower, and near the
center it is higher; Koenker and Gu (2026, sec. 11.2, Fig. 11.1) show it
for a normal prior. A wide prior makes the two kinds of coverage meet,
also in small samples.
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
gives the classical intervals next to the posterior for those who want
to compare.

## References

Box, G. E. P. (1980). Sampling and Bayes’ inference in scientific
modelling and robustness. *Journal of the Royal Statistical Society:
Series A, 143*(4), 383-430. https://doi.org/10.2307/2982063

Gabry, J., & Goodrich, B. (2026). *Prior distributions for rstanarm
models*. https://mc-stan.org/rstanarm/articles/priors.html

Gorman, K. B., Williams, T. D., & Fraser, W. R. (2014). Ecological
sexual dimorphism and environmental variability within a community of
Antarctic penguins (genus *Pygoscelis*). *PLoS ONE, 9*(3), e90081.
https://doi.org/10.1371/journal.pone.0090081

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
