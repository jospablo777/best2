# Choose priors with guidance

A prior says what you believe about the result before seeing the data.
In best2 the prior that matters most is the one on the difference
between the arms. The default is weakly informative: it treats every
plausible difference almost alike and only rules out differences many
times the spread of the outcome, so the data decide. Most analyses
should keep it.

## Usage

``` r
best_prior_guide(
  baseline = NULL,
  sd = NULL,
  plausible = NULL,
  beliefs = NULL,
  past = NULL,
  rope = NULL,
  n = NULL,
  goal = c("estimate", "plan")
)
```

## Arguments

- baseline:

  Outcome values from before the study, for the scale of the priors. Or
  give `sd`.

- sd:

  Standard deviation of the outcome.

- plausible:

  The largest difference you consider plausible, in outcome units, as
  one positive number.

- beliefs:

  A prior you elicited with
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  or
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md),
  to compare with the others.

- past:

  Earlier experiments on the same metric, in the units of the
  difference: a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result, or a data frame with columns `estimate` and `std.error`.

- rope:

  The region of practical equivalence, for the skeptical prior and for
  the charts.

- n:

  Planned rows per arm, to judge whether a prior is strong next to the
  data.

- goal:

  `"estimate"` for an analysis, or `"plan"` for a test with error rates
  (see
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)).

## Value

A tibble of class `best2_prior_guide` with one row per option: `option`,
`priors` (a list of
[`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
objects), `recommended`, `believes` (what the prior says about the
difference), `use_when` and `caution`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the options together.

## Details

`best_prior_guide()` lists the sensible choices for your situation, says
what each one believes in the units of your outcome, when to use it, and
what it costs, and marks the recommended one:

- **default**: weakly informative, scaled to the outcome. Recommended
  for almost every analysis and for every plan with error rates.

- **plausible range**: from the largest difference you consider
  plausible. Helps small studies, where the data alone allow wild
  estimates.

- **your beliefs**: a prior elicited from what you expect, with
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  or
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md).

- **past experiments**: the distribution of true effects fitted by
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  to earlier tests of the same metric, as the predictive distribution of
  a new effect, mixed with 20% of the default so that a test unlike the
  past is judged by its own data (Azevedo et al., 2019; Schmidli et al.,
  2014). Gives the most accurate estimates when there are 20 or more
  such tests.

Each option says how many rows per arm of data it counts as, by matching
the curvature of its log density (Morita et al., 2008). The default
counts as a third of a row: the data decide from the start.

- **skeptical**: centred at no difference and narrow, for readers who
  want strong evidence first. Fewer false positives, less power.

- **classic**: the broad priors of Kruschke (2013), to reproduce `BEST`.

A prior centred on the difference you hope for is never suggested. In
the package's study of plans with interim looks, a prior centred at
twice the ROPE raised false positives from the planned 2.5% to 17%, and
from 5% to 30% with one look (`validation/plans.R`).

## Formulas

A prior \\p(\delta)\\ on the difference counts as
\$\$n\_{\mathrm{prior}} = 2\sigma^2 \left(-\frac{d^2}{d\delta^2} \log
p(\delta)\right)\_{\delta = \hat\delta}\$\$ rows per arm, with
\\\hat\delta\\ the mode of the prior and \\\sigma\\ the outcome SD: the
curvature of the log prior matched to the information \\n/(2\sigma^2)\\
that a difference of means with \\n\\ rows per arm carries (Morita et
al., 2008). For a normal prior with SD \\\tau\\ it is
\\2\sigma^2/\tau^2\\, so the default (\\\tau = 2.5\sigma\\) counts as a
third of a row. The mean of one group, or of the differences of pairs,
has the information \\n/\sigma^2\\, and there the prior counts as half
as many rows. The prior from past experiments is the mixture
\$\$p(\delta) = 0.8\\ g(\delta) + 0.2\\ N(\delta \mid 0, 2.5\sigma),\$\$
with \\g\\ the predictive distribution of a new effect from
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
(Schmidli et al., 2014).

## References

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
[doi:10.1257/pandp.20191003](https://doi.org/10.1257/pandp.20191003)

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Morita, S., Thall, P. F., & Müller, P. (2008). Determining the effective
sample size of a parametric prior. *Biometrics, 64*(2), 595-602.
[doi:10.1111/j.1541-0420.2007.00888.x](https://doi.org/10.1111/j.1541-0420.2007.00888.x)

Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A.,
Spiegelhalter, D., & Neuenschwander, B. (2014). Robust
meta-analytic-predictive priors in clinical trials with historical
control information. *Biometrics, 70*(4), 1023-1032.
[doi:10.1111/biom.12242](https://doi.org/10.1111/biom.12242)

## See also

Other priors:
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md),
[`prior-charts`](https://jospablo777.github.io/best2/reference/prior-charts.md),
[`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md),
[`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)

## Examples

``` r
guide <- best_prior_guide(
  baseline = checkout$minutes_before, plausible = 1, rope = 0.25, n = 800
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
#> 
autoplot(guide)


# Use an option
priors <- guide$priors[[which(guide$recommended)]]
```
