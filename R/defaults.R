# Thresholds and constants used across the package, with their sources.
# Functions read them from here so that a change is one line.

defaults <- list(
  # Convergence (Vehtari et al., 2021, pp. 671-672)
  rhat_max = 1.01,
  ess_min = 400,
  # Energy of the chains below which they move too slowly (Betancourt, 2016).
  bfmi_min = 0.3,

  # Decisions: ROPE-only rule at 95% (Schwaferts & Augustin, 2020, sec. 3.3)
  decision_threshold = 0.95,
  # A decision probability within this many Monte Carlo standard errors of
  # its threshold is reported as unstable.
  decision_mcse_band = 2,
  # A decided difference is "at the edge" when its whole interval lies within
  # this share of the width of the ROPE from one limit. With a ROPE of +/-1,
  # effects between 1 and 1.2.
  decision_edge = 0.1,
  # Tests that best_bias() needs: Gelman (2006, sec. 7) advises against the
  # uniform prior on a group SD below 5 groups.
  bias_tests = 5,

  # Weighted points (R/compress.R). With 100 bins the center moves by less than
  # 0.0004 standard errors in nine shapes of up to a million rows; 200 bins cost
  # twice the time. validation/compression.R and large-samples.R check it.
  max_rows_exact = 1000,
  max_distinct_exact = 500,
  n_bins = 100,

  # Data checks
  # A value holding more than this share of a group is a point mass
  # (Saeilynoja et al., 2025, p. 10).
  point_mass_share = 0.02,
  # From this share on, a value a few SDs away can pull the center of the t
  # model by a quarter of the distance between them
  # (tests/testthat/test-validate.R). best_fit() warns when the interval of the
  # center misses the center of the other rows.
  large_mass_share = 0.25,
  # Rows in an arm below which best_fit() says that the answer leans on the
  # prior: the smallest size from which the 95% interval held every difference
  # in at least 92.5% of the tests (validation/small-samples.R). With the prior
  # on the spreads of version 0.1 it was 5, since 3 rows held some differences
  # in 92%; with the default every cell held them in 95% or more from 3 rows,
  # the smallest size of the study. best_fit() takes no fewer than 2.
  small_arm = 3,
  # How many times larger the mean of an arm could be for the spread of its logs
  # alone, from which best_fit() says that a lognormal fit has too few rows. It
  # is 2 for 8 rows whose logs have an SD of 0.7, for 16 with one of 1 and for
  # 43 with 1.5. The interval of the difference is there 1.5 to 2.4 times as
  # wide as the standard error of large samples makes it.
  log_spread_room = 2,
  # Share of an arm's sum of squares in one value from which best_fit()
  # recommends the hurdle family for values with zeros (validation/zeros.R).
  tail_share = 0.1,
  # The same share from which a comparison of means warns of its tail. At 0.1
  # the message came in most tests of ordinary revenue, where the comparison is
  # right; at 0.3 it missed the samples with the largest errors
  # (validation/mean-tail.R).
  long_tail = 0.2,
  # Outcomes with 2 to this many distinct integers look ordinal
  # (Liddell & Kruschke, 2018).
  ordinal_max_levels = 11,
  # Share of tied pairs across groups that triggers the ties message.
  tie_share = 0.2,
  # Rows per covariate in an arm below which best_fit() warns. Lin (2013, p.
  # 301) asks for groups "much larger than the number of covariates" and gives
  # no number; this one is measured in validation/adjustment.R.
  rows_per_covariate = 10,

  # The spread of a difference over that of the t model alone from which
  # best_fit() and the report call the values skewed.
  stretch_told = 1.1,
  # P-value below which group sizes are reported as a sample ratio mismatch.
  srm_p = 0.001,
  # Probability of the estimate under the prior of the user below which the two
  # contradict each other: the check rings in 1% of the fits whose prior is
  # right (validation/prior-conflict.R).
  prior_conflict_p = 0.01,

  # Width of the default prior on a difference, in SDs of the outcome, the
  # default of rstanarm for coefficients (Gabry & Goodrich, 2026). At 1 SD, as
  # in the first versions, the 95% interval held a difference of 2 SD in 87%
  # of the studies with 5 rows per arm and 93% with 20. At 2.5 it holds 93.5%
  # to 98.5% for differences from 0 to 4 SD, with 5 to 200 rows per arm
  # (validation/default-prior.R).
  effect_scale = 2.5,
  # SD of the half-normal prior on the spread of each arm, in SDs of the
  # outcome. At 1 SD, as up to version 0.1, one group of 5 rows held the truth
  # in 92% of the tests and 3 rows in 85% to 87%; at 2.5 in 95.5% to 96% and
  # 93% to 95% (validation/one-group.R, "narrow spread"). The price is width
  # in small arms: with 10 rows per arm the intervals are 5% to 6% wider, and
  # over a population of effects they hold the truth in up to 98% of the tests
  # (validation/population.R).
  sigma_scale = 2.5,
  # The same size for one group, or the differences of some pairs, which have
  # half the rows of a comparison of two arms (validation/one-group.R). With the
  # prior on the spreads of version 0.1 it was 6; with the default, 3 rows held
  # the truth in 93% to 95% of the tests.
  one_group_rows = 3,

  # Counts (R/family-count.R): the inverse gamma prior on the dispersion
  # phi, which approximates the penalized complexity prior with lambda = 1
  # (Simpson et al., 2017; Stan Development Team, Prior Choice
  # Recommendations, section "Prior for the shape parameter in
  # negative-binomial distribution").
  count_phi_prior = c(shape = 0.4, scale = 0.3),

  # Ratings (R/ratings.R): the prior weighs as half a rating with the pooled
  # shares.
  ratings_weight = 0.5,

  # Survival (R/family-survival.R): the prior weighs as half a unit that
  # follows the pooled curve; the checks count events in at most 20 pieces of
  # the window, with about ten events in each.
  survival_weight = 0.5,
  survival_pieces = 20,

  # Arms beyond which pooling is recommended
  many_arms = 20,
  # Values of a cluster below which best_assumptions() can't say that the rows
  # are independent. How many are few goes from less than 20 to less than 50,
  # by the case (Cameron & Miller, 2015, sec. I).
  few_clusters = 30,
  # Moments in time below which it can't say so for the rows in their order. An
  # autocorrelation of 0.6 is found in two thirds of the series of 72 moments
  # and in 95% of those of 144 (validation/time-order.R).
  time_moments = 100,

  # Categories of one covariate; each costs a slope per arm.
  max_levels = 20,

  # Expected fitting time above which a message is shown, in seconds
  time_message = 5,

  # Probability of superiority and overlap: quantile grid and thinning.
  superiority_grid = 200,
  superiority_draws = 1000
)

# References ----------------------------------------------------------------
#
# Betancourt, M. (2016). Diagnosing suboptimal cotangent disintegrations in
# Hamiltonian Monte Carlo. arXiv. https://doi.org/10.48550/arXiv.1604.00695
#
# Cameron, A. C., & Miller, D. L. (2015). A practitioner's guide to
# cluster-robust inference. Journal of Human Resources, 50(2), 317-372.
# https://doi.org/10.3368/jhr.50.2.317
#
# Gabry, J., & Goodrich, B. (2026). Prior distributions for rstanarm models.
# https://mc-stan.org/rstanarm/articles/priors.html
#
# Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with metric
# models: What could possibly go wrong? Journal of Experimental Social
# Psychology, 79, 328-348. https://doi.org/10.1016/j.jesp.2018.08.009
#
# Gelman, A. (2006). Prior distributions for variance parameters in hierarchical
# models. Bayesian Analysis, 1(3), 515-534. https://doi.org/10.1214/06-BA117A
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental
# data: Reexamining Freedman's critique. The Annals of Applied Statistics,
# 7(1), 295-318. https://doi.org/10.1214/12-AOAS583
#
# Saeilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
# Recommendations for visual predictive checks in Bayesian workflow. Journal
# of Visualization and Interaction. https://doi.org/10.54337/jovi.v1i1.11478
#
# Schwaferts, P., & Augustin, T. (2020). Bayesian decisions using regions of
# practical equivalence (ROPE): Foundations (Technical Report No. 235).
# Department of Statistics, LMU Munich.
#
# Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sorbye, S. H. (2017).
# Penalising model component complexity: A principled, practical approach to
# constructing priors. Statistical Science, 32(1), 1-28.
# https://doi.org/10.1214/16-STS576
#
# Stan Development Team. Prior choice recommendations, section "Prior for the
# shape parameter in negative-binomial distribution".
# https://github.com/stan-dev/stan/wiki/Prior-Choice-Recommendations
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Buerkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
