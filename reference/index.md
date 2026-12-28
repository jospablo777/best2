# Package index

## Fit

Estimate the difference between groups.

- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  : Estimate the difference between groups
- [`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md)
  : SQL that brings only counts out of the database
- [`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)
  : Predict a long-term outcome from short-term ones
- [`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md)
  : Sampler settings
- [`print(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md)
  [`summary(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md)
  [`tidy(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md)
  [`glance(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md)
  [`as_draws_df(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md)
  : Summaries of a fit
- [`posterior_predict(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md)
  [`posterior_epred(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md)
  [`log_lik(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md)
  [`prior_summary(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md)
  : Predictions and pointwise log likelihood

## Read the result

The size of the effect, the decision, and the questions that come next.

- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  : Size of the effect
- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  : Decide whether the difference matters
- [`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md)
  : Estimate the bias that more rows don't remove
- [`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
  : Decide from several metrics at once
- [`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md)
  : One number to plan with
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  : Bayes factor for an effect
- [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  : Where in the distribution the treatment acts
- [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  : Compare a ratio metric between arms
- [`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)
  : The effect on the people who took the treatment
- [`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md)
  : Compare ratings
- [`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md)
  : Choose a price from a price test
- [`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
  : Rank the arms of a test with several arms
- [`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
  : Compare every arm with every other arm
- [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  : Frequentist results next to the Bayesian ones
- [`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
  : One row per contrast for dashboards and pipelines

## Before the test

Check the metric, choose the ROPE and plan the test.

- [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  : Simulated A/A tests on your own data
- [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
  : Make a metric trustworthy and sensitive before the test
- [`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
  : Candidate regions of practical equivalence
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  : Plan an experiment before it starts
- [`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
  : Boundaries for interim looks
- [`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md)
  : Guardrail metrics
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  : Chance of each decision at a planned size
- [`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md)
  : How a test of this size can mislead
- [`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md)
  : Simulate an experiment whose answer is known
- [`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md)
  [`best_blocks()`](https://jospablo777.github.io/best2/reference/best_switchback.md)
  : Plan and read a switchback experiment
- [`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md)
  : Chance that a significant win is a false positive

## During the test

Check the data and follow the plan look by look.

- [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  : Check the data before reading any effect
- [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
  : One row per unit from event data
- [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  : Look at a running experiment
- [`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
  : Chance that the test ends with each decision
- [`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
  : Is it worth collecting more data?

## Checks and reports

Whether the fit can be trusted and what it assumes.

- [`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
  : Read the warnings of a fit again
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  : Check a fit
- [`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md)
  : Did the sampler do its job?
- [`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
  : Check that the effect is stable over the test
- [`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md)
  : Repeat a before-and-after comparison at earlier dates
- [`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
  : The effect by days since the first exposure
- [`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
  : Test for interference between units
- [`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md)
  : Check whether a concurrent test changes this test's effect
- [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  : Check whether two concurrent tests interact
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  : Check the assumptions behind a result
- [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  : Sensitivity of the result to the priors
- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  : Write up a fit for a paper or a report
- [`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md)
  : Score the quality of an experiment

## Many tests

Learn what effects to expect from past experiments.

- [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  : Shrink the estimates of many experiments
- [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
  : What a test, or a year of tests, brings in total
- [`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md)
  : Calibrate predicted effects with follow-up measurements
- [`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)
  : How strict should the launch bar be?
- [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  [`best_registry_read()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  : Keep a record of every test
- [`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
  : Turn results into a prior

## Priors

- [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  :

  Priors for
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)

- [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
  : Choose priors with guidance

- [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  [`prior_exponential()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  [`prior_gamma()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  [`prior_fixed()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  : Prior distributions

- [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  : Priors from what you believe

- [`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)
  : Robust mixture priors

## Charts

- [`autoplot(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md)
  [`plot(`*`<best2_fit>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md)
  : Plot a fit
- [`autoplot(`*`<best2_shrink>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_shrink.md)
  : Plot shrunken estimates
- [`autoplot(`*`<best2_impact>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_impact.md)
  : Plot the impact of one test or of a program
- [`autoplot(`*`<best2_pairs>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_pairs.md)
  : Plot every pair of arms
- [`autoplot(`*`<best2_ratings>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_ratings.md)
  : Plot the ratings of each arm
- [`autoplot(`*`<best2_exposure>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_exposure.md)
  : Plot the effect by days since the first exposure
- [`autoplot(`*`<best2_switchback>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_switchback.md)
  : Plot the schedule of a switchback experiment
- [`autoplot(`*`<best2_diagnosis>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_diagnosis.md)
  : Plot the chains of a fit
- [`autoplot(`*`<best2_placebo>`*`)`](https://jospablo777.github.io/best2/reference/autoplot.best2_placebo.md)
  : Plot a comparison repeated at earlier dates
- [`autoplot(`*`<best2_looks>`*`)`](https://jospablo777.github.io/best2/reference/planning-charts.md)
  [`autoplot(`*`<best2_plan>`*`)`](https://jospablo777.github.io/best2/reference/planning-charts.md)
  [`autoplot(`*`<best2_status>`*`)`](https://jospablo777.github.io/best2/reference/planning-charts.md)
  : Plot interim looks and running experiments
- [`autoplot(`*`<best2_priors>`*`)`](https://jospablo777.github.io/best2/reference/prior-charts.md)
  [`autoplot(`*`<best2_prior_guide>`*`)`](https://jospablo777.github.io/best2/reference/prior-charts.md)
  : Plot priors
- [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md)
  : Chart style

## Data

- [`checkout`](https://jospablo777.github.io/best2/reference/checkout.md)
  : Checkout times in an A/B test
- [`smart_drug`](https://jospablo777.github.io/best2/reference/smart_drug.md)
  : Smart drug example
- [`palmer_penguins`](https://jospablo777.github.io/best2/reference/palmer_penguins.md)
  : Palmer penguins with their nests
