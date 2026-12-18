# best2 0.0.0.9000

## Fitting

* `best_fit()` fits the Student-t model of Kruschke (2013) to two or more arms.
  The effect is treatment minus reference, in outcome units.
* Large data are reduced to weighted points: 10^6 rows per arm fit in about
  two seconds, and the fit object stays under 1 MB. Each arm is sorted once,
  and the data checks, robust estimates, stored quantiles and compression read
  that copy.
* `best_fit()` refuses an arm where one value holds 45% of the rows or more
  (90% of nu / (1 + nu) for the smallest nu of the prior). There the t
  likelihood has no maximum and the scale collapses onto that value.
* Covariates get one slope per arm, centred at the mean over all arms (Lin,
  2013). Above 1,000 rows per arm the slopes are estimated first by least
  squares (Deng et al., 2013). `missing_covariate = "indicator"` keeps rows with
  missing covariate values.
* New arguments `rope`, `better` and `allocation` (sample ratio mismatch
  check). `seed = NULL` stores the drawn seed in the fit.
* `best_sampler()` holds the sampler settings. `cores = "auto"` runs chains in
  parallel when the data are large enough to gain from it.
* Convergence is checked with rank-normalized R-hat below 1.01 and bulk and
  tail effective sample sizes of at least 400 (Vehtari et al., 2021). Warnings
  name the quantity that failed and the fix.
* Input errors are raised before sampling, with a class for each problem.
  Checks report ordinal outcomes, point masses at the edge of the range, ties
  and sample ratio mismatch.

## Reading a fit

* `print()` shows the estimate, its interval and the probabilities inside and
  outside the ROPE. Printed digits follow the interval and the Monte Carlo
  error.
* `tidy()` and `glance()` use broom column names and add R-hat and effective
  sample sizes.
* `posterior_predict()`, `posterior_epred()`, `log_lik()` and
  `prior_summary()` methods work with `bayesplot` and `loo`.
* `best_priors()` sets the default or classic priors, a prior on the effect in
  outcome units, and the prior on the degrees of freedom.
* `best_effects()` and `best_decide()` summarize the effect.
* `autoplot()` draws the effect, a quantile dotplot, exceedance probabilities
  and the fitted groups.

## Checks and reporting

* `best_check()` runs the convergence, centers-and-means, sample ratio,
  predictive statistics, prior sensitivity, influence (Pareto k), empirical
  superiority and covariate balance checks, each with a status and a
  sentence.
* `best_sensitivity()` measures prior and likelihood sensitivity by
  power-scaling (`priorsense`), or refits under other priors in parallel with
  `future.apply`. `autoplot()` of a refit draws the difference under each
  prior.
* `best_report()` writes the paragraphs the Bayesian analysis reporting
  guidelines ask for, with the decision, the sensitivity and the checks when
  given, and the references it cites.
* New charts: `"prior_predictive"` (data the priors expect), `"shift"`
  (difference at each decile against the model) and `"pit"` (LOO-PIT ECDF with
  simultaneous bands).
* Charts use the first installed of Inter, IBM Plex Sans, Source Sans 3,
  Roboto, Avenir Next, Segoe UI, Helvetica Neue, Noto Sans and Arial, or the
  family in `options(best2.font = )`. The family is registered for the PDF and
  PostScript devices, so `ggsave()` works with every device.
* New vignettes: `vignette("model")`, `vignette("skewed-outcomes")` and
  `vignette("migrating-from-best")`. Validation summaries ship in
  `inst/validation/`.
