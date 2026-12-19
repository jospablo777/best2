# Changelog

## best2 0.0.0.9000

### Documentation

- The README and
  [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
  introduce best2 as a way to compare any groups without p-values, with
  an example from a study next to the A/B test.
- The site has a dark mode. The charts of its home page follow the theme
  of the site; they used to follow the theme of the computer, with pale
  text on a white page.
- best2 has a logo: a drinking cap with one bottle per group, whose
  tubes meet in the posterior of their difference.
- `validation/compare-best.R` compares 16 runs of `best2` with 16 runs
  of `BEST` 0.5.4 on four data sets. The largest of the 48 gaps between
  their posteriors is 2% of a posterior standard deviation, within Monte
  Carlo error. The reference of the tests used to be one run of `BEST`.
- `citation("best2")` gives the package and Kruschke (2013).
- The vignettes and the README are Quarto documents (`.qmd`), built with
  the `quarto` vignette engine.
- Every method is attributed to the study it comes from. The README
  names the work behind each function and lists the full references;
  every help page that cites a work lists it under References; and each
  source file whose comments cite a work ends with its full reference.
  New attributions include the highest density interval from sorted
  draws (Chen & Shao, 1999), the bootstrap (Efron, 1979), the sup-t band
  (Montiel Olea & Plagborg-Møller, 2019), Pareto-smoothed leave-one-out
  (Vehtari et al., 2017, 2024), Kendall’s tau (Kendall, 1938) and the
  trimmed t of Yuen and Dixon (1973).

### Fitting

- Fixed: charts of fits with covariates drew the raw outcome against a
  model of the adjusted outcome, so a good fit looked far too narrow.
  The `"predictive"`, `"groups"`, `"estimation"`, `"prior_predictive"`
  and Kruschke-style charts now draw the adjusted outcome and say so on
  the axis.
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compares the adjusted outcome too, and runs its predictive statistics
  on fits with covariates, which it used to skip;
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  judges symmetry and tails after the adjustment.

- The labels of the exceedance chart no longer overlap when lower is
  better, also in the narrow panel of the overview, and dots shrink with
  the width given to
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- Fixed: the captions of dark charts called the white reference line
  black.

- The predictive chart keeps its axis on the central data and states how
  many dots lie beyond it, so one extreme value no longer squeezes the
  rest into a few columns.

- Conversions, counts and revenue with covariates compare means with a
  normal model. These fits no longer report `superiority` and `overlap`,
  draw charts of single values, or warn about the shape of the outcome,
  since that model describes the means only.

- Fixed: predictions of lognormal and hurdle fits came from a normal
  distribution, with negative values and no zeros.
  [`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html),
  [`posterior_epred()`](https://mc-stan.org/rstantools/reference/posterior_epred.html)
  and
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
  now use each family’s own distribution, with the covariate slopes on
  the log scale, so `bayesplot` and `loo` read these fits correctly.

- `best_fit(family = "survival")` compares the time until an event, such
  as churn or a first purchase, when some units are still waiting (right
  censoring): a piecewise constant hazard in each arm with an exact
  gamma posterior, compared by the restricted mean survival time up to a
  `horizon` and by survival at the horizon (Royston & Parmar, 2013).
  Hazard ratios are left out: under heterogeneity they drift over time
  even for a constant effect (Koenker & Gu, 2026, p. 144).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  adds a comparison of the arms’ censoring hazards and a Kaplan-Meier
  restricted mean; `autoplot(type = "survival")` draws the curves;
  [`vignette("retention")`](https://jospablo777.github.io/best2/articles/retention.md)
  walks through an example.

- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  says when the posterior draws are exact; it used to describe a sampler
  run for conversions with independent priors too.

- `best_fit(family = "count")` compares mean counts per unit, such as
  orders or errors per user, with a negative binomial model: each arm
  has its own rate and dispersion, so counts may vary more than a
  Poisson model allows. `exposure` gives rates per session or per day.
  Rows are merged by distinct count, so a million rows per arm fit in
  under a second. The draws hold `rate_ratio`;
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compares the dispersion and the share of zeros of each arm with the
  model, and
  [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  works on the log rate ratio. When an arm’s counts vary more than the
  negative binomial allows, such as with a few heavy users, its interval
  uses the observed variance (the sandwich variance; Müller, 2013): in
  `validation/count-family.R` that took a mixture with heavy users from
  83% to 96% coverage. With covariates, counts take the linear
  adjustment CUPED uses, which holds whatever their distribution (Lin,
  2013): a negative binomial regression averaged over the covariates
  drifts from the arm means when its mean model is wrong.

- `best_fit(family = "hurdle", covariates = )` fits revenue per visit
  with the linear adjustment, as for conversions and counts; it used to
  refuse covariates.

- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  asks lognormal fits with covariates to confirm that the spread of the
  log outcome does not change with the covariates; when it grows, the
  means come out 3% to 4% low in `validation/lognormal-spread.R`.

- [`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md)
  scores an experiment at its design, execution and decision from the
  plan, the fit and the decision: a plan fixed before the data, power
  for effects twice the ROPE limit, false ships, the arm sizes,
  convergence, a ROPE unchanged since the plan, and decisions taken once
  or at planned looks. `best_registry_add(quality = )` stores the score,
  so a program can follow its quality over time. A low-power alert at
  one week of runtime raised the share of well-powered tests by 10
  points at Booking.com (Mueller, 2024).

- [`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md)
  reads a price test: the share who buy at each tested price, the profit
  per visitor after a unit cost, the probability that each price earns
  the most and the profit given up by choosing it. The share who buy is
  made to fall with the price (Dunson & Neelon, 2003), which lowers its
  error in small tests (`validation/price-tests.R`), and the result says
  how much an untested price between two others could earn at most
  (Koenker & Gu, 2026, sec. 10.1.1).
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the demand curve and the profit.

- Every assumption of
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  that can fail now says what to do about it; nine did not. The row on
  the spread of counts still said that intervals rest on the model’s
  variance, though they use the observed one where it is larger.

- Fixed: the 95% intervals of `best_shrink(effects = "nonparametric")`
  were too narrow when true effects vary smoothly. They held 80% to 87%
  of the true effects, because the kernel that smooths the fitted points
  was too narrow. The intervals now come from the smooth estimate of
  Efron (2016) and hold 94.7% to 100% across six shapes of effects
  (`validation/shrink-intervals.R`). Shrunken estimates, probabilities
  and launches do not change.

- `best_shrink(df = )` takes the degrees of freedom of each standard
  error. A small test can look precise by luck; its estimate now gets
  the t likelihood that allows for it (Koenker & Gu, 2026, sec. 6.3).
  `pool_se = TRUE` also lets tests of the same outcome share information
  on its spread (Smyth, 2004). With 3 rows per arm the squared error of
  the shrunken estimates was 34% above that of a fit that knows the true
  standard errors; `df` brought it to 10% and pooling to less than 1%
  (`validation/small-tests.R`).

- [`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md)
  checks the predictions of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  against follow-up measurements, such as holdbacks after launch, and
  widens or narrows every predictive interval so the follow-ups fall
  inside at the stated level: split-sample conformal calibration
  (Koenker & Gu, 2026, sec. 11.6; Romano et al., 2019). It repairs
  intervals made too narrow by standard errors that are too small, and
  leaves good ones almost as they are.

- [`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md)
  checks whether a concurrent test changes this test’s effect: the
  effect in each arm of the other test, Cochran’s Q across them,
  Benjamini-Hochberg across outcomes, a separate flag for significant
  effects in opposite directions, and a test that the two assignments
  are independent. Microsoft found such interactions in 1 of 50,000
  pairs of tests and metrics in one product and none in three others
  (Jeng, 2023).

- Fixed:
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  divided the log-scale effect prior of lognormal and hurdle fits out of
  a difference in outcome units. Only the Student-t prior sits on the
  difference, so only it is divided out.

- Fixed: `best_sensitivity(method = "refit")` tried the classic priors
  on conversion fits, which refuse them, and refitted lognormal and
  hurdle fits as Student-t fits. Each family now gets alternatives on
  its own scale.

- [`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)
  predicts a long-term outcome from short-term ones learned on
  historical data, so a test can estimate an effect on, for example, a
  year of revenue from its first weeks (Athey et al., 2019); the help
  states the two assumptions this rests on.

- [`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md)
  writes the query that aggregates a table in the database to counts per
  arm and value (or successes and trials for conversions), so only
  counts reach R; `best_fit(weights = )` fits them.

- `best_fit(weights = )` takes a column of counts, for tables aggregated
  by value in a database: each row stands for that many units.

- Fixed: chains that never moved passed the convergence check, because
  their R-hat can’t be computed and was left out. A parameter that stays
  constant (other than a fixed `nu`) now fails the check.

- Fixed: with covariates in the model, the sampler was scaled by the raw
  spread of each arm; a covariate that explains most of the outcome left
  it slow or stuck. It is now scaled by the residual spread, and a
  covariate that predicts the outcome exactly is an error that says so.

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

- Lognormal fits take covariates: the slopes are on the log scale, and
  each arm’s mean is averaged over the covariates of all units, so the
  difference stays a difference in means over the test’s population.
- Conversions take covariates:
  `best_fit(family = "binomial", covariates = )` fits a normal model of
  the 0/1 outcome with a slope per arm, the linear adjustment CUPED
  applies to conversion metrics, which estimates the difference in
  proportions in large tests (Lin, 2013).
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

- [`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
  ranks the arms of a test with several arms: the probability that each
  is the best, its expected rank (Laird & Louis, 1989), the probability
  that it is within the ROPE of the best, and a heatmap of the pairwise
  probabilities. With `fdr` or `capacity`, it selects the arms that beat
  the reference by more than the ROPE under a false discovery rate and a
  limit on how many (Koenker & Gu, 2026, prop. 7.4).
- [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  compares ratio metrics, such as revenue per session, from one row per
  randomized unit with the unit’s sums, with the delta-method variance
  of Deng et al. (2018, eq. 6), the relative lift, and a decision by the
  ROPE rule.
- [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  gives the difference between the arms at each decile, from the data
  (Harrell-Davis deciles, pointwise intervals and a simultaneous sup-t
  band) and as the t model implies, and flags deciles where the two
  disagree (Rousselet et al., 2017).
- `best_estimate(fit, overstate = )` gives one number to plan with when
  overstating the benefit costs more than understating it: the posterior
  quantile at 1 / (1 + overstate) on the side of the benefit (Koenker &
  Gu, 2026, sec. 2.1.1).
- `best_decide(cost_ratio = )` states how many times worse a wrong
  decision is than no decision, and sets the threshold to k / (1 + k)
  (Koenker & Gu, 2026, sec. 7.1); `cost_ratio = 19` is the default
  threshold of 0.95.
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

- [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  checks whether two tests running on the same users interact: the
  change in one test’s effect between the arms of the other, with HC2
  standard errors (MacKinnon & White, 1985).
- [`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
  tests for interference between units by comparing the estimate of a
  half randomized by unit with that of a half randomized by cluster, the
  design of Saveski et al. (2017).
- [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
  turns event data into one row per randomized unit, with each outcome
  summed and the rows counted, ready for
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  or, as numerator and denominator, for
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md);
  a unit found in two arms is an error.
- `best_report(plan = )` adds a paragraph on the plan the test followed:
  when it was fixed and its hash, the ROPE, the size and the looks,
  whether the data reached the planned size, and the plan’s simulated
  rates of shipping at the ROPE limit and at twice the limit.
- [`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
  estimates the difference in each day or week of a test and checks that
  the periods agree (Cochran’s Q and I^2), that the difference does not
  drift (Kendall’s tau), and that the two halves match; a fading effect
  points to novelty.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the periods.
- [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  runs the checks that come before any analysis: the sample ratio over
  all arms with observed and expected counts, by segment and by day with
  Benjamini-Hochberg adjustment (Fabijan et al., 2019), units found in
  more than one arm or with repeated rows, and the balance of covariates
  measured before assignment. With `trigger`, it checks that the share
  of units reaching the changed part of the product is the same in every
  arm, and the sample ratio among the triggered units.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  of a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result tests the corpus from the data: its size, whether it was
  filtered on significance (the share of significant estimates against
  what the fitted distribution expects), and, given `shipped`,
  `program`, `time` or `metric`, whether it holds winners only, pools
  programs that differ, has drifted, or mixes metrics. Each of these can
  keep an empirical Bayes prior from being calibrated (Schultzberg &
  Frånberg, 2026).
- [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
  tries the usual fixes of a heavy-tailed metric on historical data
  (caps at the 99.9th, 99th and 95th percentiles of all rows, and a log
  scale), checks each with simulated A/A tests, reports the rows each
  needs for the same relative lift and how far it moves the mean, and
  recommends the least aggressive version that passes, with the cap to
  fix in the plan. On revenue with 90% zeros, the cap at the 99.9th
  percentile passed where the raw metric failed and needed a third of
  the rows. With `n`, each version also gets its minimum detectable
  effect at that size (Kohavi et al., 2022, eq. 1).
- The monitoring timeline draws nested 50%, 80% and 95% intervals at
  each look, with the same thickness legend as the effect chart, and
  writes the action of each look above it (Koenker & Gu, 2026, sec. 6.4,
  fan plots).
- At an interim look,
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  says how the test is likely to end at the planned size, and points out
  when a decision is unlikely, where stopping for futility adds no false
  positives.
- [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  and
  [`best_registry_read()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  keep every test’s result in a CSV file, one row per contrast, with the
  estimate and standard error freed of the fit’s prior, ready for
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).
  Keeping the nulls and the losers too is what makes a prior from past
  tests honest.
- `autoplot(shrink, type = "compare", other = )` plots the shrunken
  estimates of two fits of the same experiments against each other, to
  see where the choice of distribution changes the answer (Koenker & Gu,
  2026, Fig. 4.6).
- [`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)
  shows, for a set of past tests fitted by
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
  how the launch bar trades the number of launches and their expected
  total gain against the share expected to be false (Koenker & Gu, 2026,
  pp. 119-121), with a chart in two panels.
- `best_power(difference = prior_normal(...))` takes a design prior for
  the true difference: each simulated test draws its own, and the shares
  are the assurance, the chance of each decision averaged over what is
  believed about the effect (O’Hagan et al., 2005). The design prior is
  separate from the analysis prior of the fits.
- [`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
  gives the probability that the analysis at the planned size will
  decide better, worse, equivalent or nothing, from an interim fit: the
  predictive probability of success of Zaidi et al. (2025), in closed
  form under their normal model. A low chance of any decision supports
  stopping for futility.
- `best_plan(cap = )` fixes the limits the outcome is capped at, as
  numbers or from
  [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md);
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  caps every row at each look and the baseline is capped the same way.
- [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  runs simulated A/A tests on historical data: random splits of the same
  rows, checked for a false positive rate at `alpha` and uniform
  p-values, and names the cause of a failure it finds in the data (one
  or two dominant values, rare events), as Microsoft and Twitch do
  before experiments (Mitchell et al., 2020; Sherman & Singh, 2021).
  `method = "model"` applies best2’s own fit and decision to each split.
- [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  lays classical results next to the posterior: Welch’s and Yuen’s
  tests, two one-sided tests against the ROPE, two proportions for
  conversions, Lin’s regression and Yuen’s test on the CUPED-adjusted
  outcome with covariates, and the one-sample versions. The CUPED
  outcome uses each arm’s own slopes, as the t model does, because one
  pooled slope can be less precise than no adjustment when the arms
  differ in size (Lin, 2013, sec. 4.2). With more than two arms,
  covariates are centred at their mean over all arms; centring at the
  mean of the two compared arms gave 26% false positives at the 5% level
  in a simulation with unequal slopes (Zhang et al., 2026, sec. 6). The
  print says what each row estimates: centers (Bayesian, Yuen) or means
  (Welch, Lin). Read them as a second view of the same data, and as a
  fallback when the Bayesian fit can’t be trusted. Each test matches its
  reference implementation (t.test(), prop.test(), WRS2::yuen()).
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  adds a frequentist agreement check: a gap of more than 1 standard
  error, or an interval width ratio outside 0.67 to 1.5, points to a
  prior that dominates, a model that misses the data or a sampler
  problem. The limits lie beyond the 99th percentiles of the package’s
  simulations.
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

- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  returns `"invalid"` when the arm sizes failed the sample ratio check,
  since a broken assignment biases every estimate (Fabijan et al.,
  2019); `ignore_srm = TRUE` overrides it once the cause is known.
- `best_decide(planned_n = )` warns when the smaller arm holds less than
  90% of the planned size: an early look under a rule meant for one
  analysis.
- `best_decide(history = )` takes a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result from past tests and adds `p_as_large`, the share of the effects
  past tests predict that are at least as large as this one; below 1%
  the print asks to check the implementation, the logging and the sample
  ratio before acting (Kohavi et al., 2022, sec. 3).
- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  warns when the same experiment was decided before with fewer rows in
  the session: deciding again as data arrive is peeking, and a
  flat-prior rule P(B \> A) \> 0.95 checked after every pair of rows
  declared 45% of changes with no effect as wins (Schultzberg &
  Frånberg, 2026, table 2). The print says whether the error rates of a
  single analysis still hold. `options(best2.peeking = FALSE)` turns the
  check off.
- With covariates, the print of a fit says what they bought: the share
  of the outcome variance they explain, the variance of the difference
  against no adjustment, and the effective traffic multiplier (Deng et
  al., 2013; Lin, 2013). When adjustment moves the estimate by more than
  its SD, a line says why.
  [`glance()`](https://generics.r-lib.org/reference/glance.html) gains
  `variance_ratio`.
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  says when the reference center is below 5% of the spread, where the
  lift in percent swings with small changes.
- `best_looks(type = "bayes_factor")` plans looks at any time: it ships
  when the Bayes factor of an effect beyond the ROPE limit against one
  exactly at the limit passes 1 / alpha per side, and stops for harm by
  the same rule on the other side, so false ships at the limit stay
  below alpha / 2 however often the data are checked (Ville’s
  inequality). In the checkout example it shipped 0.5% of tests at the
  ROPE limit and 22% at twice the limit, against 2.5% and 51% for
  O’Brien-Fleming with ten looks: the guarantee costs power.
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  reports both Bayes factors.
- [`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
  decides from several metrics with the rule of Schultzberg, Ankargren
  and Frånberg (2024): ship when a success metric is better by more than
  its ROPE, with the success metrics sharing `alpha`, and every
  guardrail is no worse than its margin, at `alpha` without correction.
  The print gives the power to plan each metric for,
  `1 - beta / (G + 1)` with G guardrails, so the decision keeps its
  power.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws each metric’s interval against its limit, turned so that right
  is better.
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  gives the Bayes factor of an effect against no effect, with a proper
  prior on the effect: stopping the first time it exceeds 1 / alpha
  keeps false positives below alpha under any schedule of looks (Ville’s
  inequality; Schultzberg & Frånberg, 2026, sec. 3.2.1). The likelihood
  comes from the fit’s draws with its prior divided out; classic priors
  are refused (Lindley, 1957).
- [`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md)
  gives the probability that a significant win is a false positive, from
  the level, the power and the share of ideas that work (Kohavi et al.,
  2022): about 22% at a success rate of 10%.
- [`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md)
  gives the power, the Type S error rate and the exaggeration ratio of a
  test for a plausible true difference (Gelman & Carlin, 2014), and
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  reports both errors from its simulations: how often decisive tests
  point the wrong way and how much the estimates of winners overstate
  the true difference.
- CUPED in planning: `best_plan(covariates = , correlation = )` fixes
  the covariates every look adjusts for and counts the gain in the
  operating characteristics, an SD reduced by sqrt(1 - correlation^2)
  (Deng et al., 2013).
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  adjusts each look for the planned covariates.
  `best_power(correlation = )` simulates a covariate with that
  correlation and analyses each experiment adjusted for it.
- Shrinkage: `best_shrink(effects = "nonparametric")` fits the
  distribution of true effects without assuming its shape (Kiefer &
  Wolfowitz, 1956; Koenker & Gu, 2026), `fdr =` launches the longest
  list within a target share of false launches, the print reports the
  estimated share of false launches, and
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  adds the `"curve"` and `"population"` charts. The print shows the
  expected total gain of the launch list, from the shrunken estimates,
  next to the larger total the raw estimates claim.
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  asks to confirm that the experiments include those that did not ship
  and are recent, and that one metric is pooled at a time.
  `robust_intervals = TRUE` adds the robust empirical Bayes confidence
  intervals of Armstrong, Kolesar and Plagborg-Moller (2022), which keep
  95% average coverage for any distribution of effects with the
  estimated spread; their critical values match the ebci package.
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

- `best_style(width = 3.5)` fits a chart to one column of a paper or a
  phone: titles and subtitles wrap to the width, measured in the chart’s
  font, and the text shrinks with it. At 3.5 inches the default layout
  cuts titles off.
- Fixed: the label of your ROPE in `autoplot(type = "rope")` was cut off
  when the ROPE lay near the right edge of the chart.
- [`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
  flattens a fit and its decision into one row per contrast, or JSON,
  for dashboards and scheduled jobs.
- Fits report the 95% highest density interval (HDI) of Kruschke (2013)
  by default, and every print, chart title and legend names it (“95%
  HDI”). `options(best2.interval = "eti")` switches to equal-tailed
  intervals, named “95% ETI”.
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  follows the option.
- The effect chart draws 50%, 80% and 95% intervals as bars of
  decreasing thickness and the median as a dot, with a legend under the
  chart that names each one.
- The arms keep one pair of colours in light and dark mode, checked for
  contrast and colour blindness on white and near-black pages.
  `best_style(background = "transparent")` draws charts without a
  background, for pages of any colour. The README shows each chart in
  the version that matches the reader’s light or dark theme.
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
