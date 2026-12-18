# Changelog

## best2 0.0.0.9000

### Fitting

- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  fits the Student-t model of Kruschke (2013) to two or more arms. The
  effect is treatment minus reference, in outcome units.
- Large data are reduced to weighted points: 10^6 rows per arm fit in
  about two seconds, and the fit object stays under 1 MB. Each arm is
  sorted once, and the data checks, robust estimates, stored quantiles
  and compression read that copy.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refuses an arm where one value holds 45% of the rows or more (90% of
  nu / (1 + nu) for the smallest nu of the prior). There the t
  likelihood has no maximum and the scale collapses onto that value.
- Covariates get one slope per arm, centred at the mean over all arms
  (Lin, 2013). Above 1,000 rows per arm the slopes are estimated first
  by least squares (Deng et al., 2013).
  `missing_covariate = "indicator"` keeps rows with missing covariate
  values.
- New arguments `rope`, `better` and `allocation` (sample ratio mismatch
  check). `seed = NULL` stores the drawn seed in the fit.
- [`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md)
  holds the sampler settings. `cores = "auto"` runs chains in parallel
  when the data are large enough to gain from it.
- Convergence is checked with rank-normalized R-hat below 1.01 and bulk
  and tail effective sample sizes of at least 400 (Vehtari et al.,
  2021). Warnings name the quantity that failed and the fix.
- Input errors are raised before sampling, with a class for each
  problem. Checks report ordinal outcomes, point masses at the edge of
  the range, ties and sample ratio mismatch.

### Families

- `best_fit(family = "binomial")` compares conversion rates with the
  logistic model of Gronau et al. (2021): with two arms, the log odds
  are their mean minus and plus half the log odds ratio. It accepts 0/1
  or logical rows, or counts with `trials`, and fits on the counts, so
  the time does not grow with the rows. The prior is set on the log odds
  ratio. The Gronau et al. Appendix D example is reproduced to two
  decimals. `preset = "independent"` gives uniform priors on each rate
  and exact beta draws without sampling.
- A 0/1 or logical outcome with the default family is an error that
  points to the binomial family. Effects gain the odds ratio for
  conversions, and superiority and overlap are computed exactly for two
  Bernoulli arms.
- `best_fit(family = "lognormal")` fits a normal model to the log of a
  positive outcome and compares the arm means, exp(mu + sigma^2 / 2), in
  outcome units. The draws keep the log-scale parameters and the ratio
  of medians.
- `best_fit(family = "hurdle")` models outcomes with many zeros, such as
  revenue per visitor, in two parts: the share above zero (binomial)
  times the lognormal mean of the positive values. The draws keep both
  parts.
- An outcome whose point mass is at zero with positive values above it
  now gets a hint to use the hurdle family.
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  and
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  take `family = "binomial"`;
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  simulates conversions from `rate`.
- Checks, assumptions, reports and charts know the families. Charts that
  need the t model (such as `"groups"`, `"predictive"`, `"shift"` and
  `"pit"`) give an error that lists the charts available for the family.

### Reading a fit

- [`print()`](https://rdrr.io/r/base/print.html) shows the estimate, its
  interval and the probabilities inside and outside the ROPE. Printed
  digits follow the interval and the Monte Carlo error.
- [`tidy()`](https://generics.r-lib.org/reference/tidy.html) and
  [`glance()`](https://generics.r-lib.org/reference/glance.html) use
  broom column names and add R-hat and effective sample sizes.
- [`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html),
  [`posterior_epred()`](https://mc-stan.org/rstantools/reference/posterior_epred.html),
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
  and
  [`prior_summary()`](https://mc-stan.org/rstantools/reference/prior_summary.html)
  methods work with `bayesplot` and `loo`.
- [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  sets the default or classic priors, a prior on the effect in outcome
  units, and the prior on the degrees of freedom.
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  and
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  summarize the effect.
- [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the effect, a quantile dotplot, exceedance probabilities and the
  fitted groups.

### Checks and reporting

- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  runs the convergence, centers-and-means, sample ratio, predictive
  statistics, prior sensitivity, influence (Pareto k), empirical
  superiority and covariate balance checks, each with a status and a
  sentence.
- [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  measures prior and likelihood sensitivity by power-scaling
  (`priorsense`), or refits under other priors in parallel with
  `future.apply`.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  of a refit draws the difference under each prior.
- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  writes the paragraphs the Bayesian analysis reporting guidelines ask
  for, with the decision, the sensitivity and the checks when given, and
  the references it cites.
- New charts: `"prior_predictive"` (data the priors expect), `"shift"`
  (difference at each decile against the model) and `"pit"` (LOO-PIT
  ECDF with simultaneous bands).
- Charts use the first installed of Inter, IBM Plex Sans, Source Sans 3,
  Roboto, Avenir Next, Segoe UI, Helvetica Neue, Noto Sans and Arial, or
  the family in `options(best2.font = )`. The family is registered for
  the PDF and PostScript devices, so `ggsave()` works with every device.
- New vignettes:
  [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md),
  [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
  and
  [`vignette("migrating-from-best")`](https://jospablo777.github.io/best2/articles/migrating-from-best.md).
  Validation summaries ship in `inst/validation/`.

### A/B tests

- [`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
  turns costs, margins, past experiments and the baseline spread into
  candidate ROPEs, each with its meaning and the rows per arm needed
  before equivalence can be decided.
- [`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
  computes boundaries for interim looks from O’Brien-Fleming, Pocock or
  linear spending functions (Lan & DeMets, 1983), or Pocock’s constant
  boundary. It reproduces Table 1 of Pocock (1977) to four decimals.
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  fixes the ROPE, size, looks, guardrails
  ([`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md)),
  priors, scale and seed before the data, and reports how often the plan
  ships, stops or ends undecided.
- [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  applies a plan at each look: it tests the arm shares, refits with the
  scale fixed by the plan, and returns an action with an explanation and
  the history of all looks.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the timeline.
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  gives the chance of each decision, from a difference or a pilot fit,
  with or without a plan, with highest density intervals.
- [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  fits a t distribution of true effects across past experiments and
  gives shrunken estimates and a launch rule (Azevedo et al., 2019),
  with forest and shrinkage charts.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  lists the assumptions of a fit, plan, look or shrinkage result, checks
  those the object can show and marks the rest to confirm.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  gains `scaling`, so repeated fits of one experiment keep the scale of
  their priors.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
  follows a test from the ROPE to the decision.

### Priors made plain

- Printing priors says what they believe in words, and in outcome units
  with `print(priors, scale = )`: the range that holds 95% of the prior
  on the difference, the spread of each arm, and the share of the prior
  on heavy tails and on nearly normal data.
- [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
  lists the sensible priors for an analysis or a plan (default,
  plausible range, past experiments, skeptical, classic), with what each
  believes, when to use it and what it costs, and marks the recommended
  one.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws them together;
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  of
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  draws one with the ROPE.
- [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  gives a heavy-tailed prior on the effect.
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  builds a prior from a best guess and a surprise threshold, in outcome
  units or percent, and
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  from stated quantiles (Gronau et al., 2021).
- [`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)
  mixes an informative prior with the default, and
  [`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
  turns a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result into a robust prior for the next test: the predictive
  distribution of a new effect mixed with 20% of the default (Schmidli
  et al., 2014).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  reports how much weight the informative part keeps after the data, and
  warns on conflict.
- Every prior reports how many rows per arm of data it counts as (Morita
  et al., 2008); the default counts as about 2.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  of a plan warns when the prior on the difference is not centred at no
  difference.
- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  says when the analyst chose the prior on the difference.
- [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
  explains priors for readers new to Bayesian methods.

### Output

- Console output uses colour with a symbol and a word for each meaning:
  green for good or done, amber for warnings, red for harm and errors,
  blue for what you must confirm, grey for details. Colour turns off
  where it isn’t supported.
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  and `best_sensitivity(method = "refit")` no longer hang with a
  parallel
  [`future::plan()`](https://future.futureverse.org/reference/plan.html):
  fits in parallel workers sample on one core. Results are the same in
  parallel and in sequence.
- `best_monitor(sampler = )` reruns a look that returned `"retry"` with
  more draws; a retried look is replaced on the same data and kept once
  new rows arrive.
