# Thresholds and constants used across the package, with their sources.
# Functions read them from here so that a change is one line.

defaults <- list(
  # Convergence (Vehtari et al., 2021, pp. 671-672)
  rhat_max = 1.01,
  ess_min = 400,

  # Decisions: ROPE-only rule at 95% (Schwaferts & Augustin, 2020, sec. 3.3)
  decision_threshold = 0.95,
  # A decision probability within this many Monte Carlo standard errors of
  # its threshold is reported as unstable.
  decision_mcse_band = 2,

  # Weighted points (R/compress.R). The accuracy study of
  # validation/compression.R sets these values.
  max_rows_exact = 1000,
  max_distinct_exact = 500,
  n_bins = 200,

  # Data checks
  # A value holding more than this share of a group is a point mass
  # (Saeilynoja et al., 2025, p. 10).
  point_mass_share = 0.02,
  # Outcomes with 2 to this many distinct integers look ordinal
  # (Liddell & Kruschke, 2018).
  ordinal_max_levels = 11,
  # Share of tied pairs across groups that triggers the ties message.
  tie_share = 0.2,
  # Rows per covariate in an arm below which adjustment is unreliable
  # (Lin, 2013, p. 301).
  rows_per_covariate = 10,
  # P-value below which group sizes are reported as a sample ratio mismatch.
  srm_p = 0.001,

  # Counts (R/family-count.R): the inverse gamma prior on the dispersion
  # phi, which approximates the penalized complexity prior with lambda = 1
  # (Simpson et al., 2017; Stan Development Team, Prior Choice
  # Recommendations, section "Prior for the shape parameter in
  # negative-binomial distribution").
  count_phi_prior = c(shape = 0.4, scale = 0.3),

  # Arms beyond which pooling is recommended
  many_arms = 20,

  # Expected fitting time above which a message is shown, in seconds
  time_message = 5,

  # Probability of superiority and overlap: quantile grid and thinning.
  superiority_grid = 200,
  superiority_draws = 1000
)
