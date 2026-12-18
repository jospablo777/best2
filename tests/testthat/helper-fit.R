fit_cache <- new.env()

# One short fit, shared by the tests that do not depend on sampling accuracy.
local_example_fit <- function() {
  if (is.null(fit_cache$fit)) {
    fit_cache$fit <- suppressMessages(suppressWarnings(
      best_fit(
        smart_drug, iq, group,
        rope = 2,
        # 2,000 draws keep bulk and tail ESS above 400 on every platform.
        sampler = best_sampler(chains = 2, iter = 2000, warmup = 1000),
        seed = 1
      ),
      classes = "best2_warning_convergence"
    ))
  }
  fit_cache$fit
}

# A fit whose draws are known, for comparisons with closed forms.
new_test_fit <- function(difference = 1, sigma = c(1, 1), nu = Inf, mu = 10,
                         n_draws = 100, rope = NULL, better = "higher") {
  difference <- rep_len(difference, n_draws)
  mu <- rep_len(mu, n_draws)
  draws <- posterior::draws_df(
    mu_reference = mu,
    mu_treatment = mu + difference,
    sigma_reference = rep_len(sigma[1], n_draws),
    sigma_treatment = rep_len(sigma[2], n_draws),
    difference = difference,
    nu = rep_len(nu, n_draws)
  )
  structure(
    list(
      schema = fit_schema,
      draws = draws,
      arms = tibble::tibble(
        arm = 1:2, name = c("a", "b"), n = c(50L, 50L),
        role = c("reference", "treatment")
      ),
      contrasts = tibble::tibble(
        variable = "difference", treatment = "b", reference = "a"
      ),
      names = list(outcome = "y", group = "g", covariates = character()),
      rope = rope,
      better = better,
      priors = best_priors(),
      prior_only = FALSE,
      diagnostics = list(converged = TRUE)
    ),
    class = "best2_fit"
  )
}

# Difference from a row of the BEST fixture, in combined Monte Carlo standard
# errors.
compute_z_scores <- function(draws, expected) {
  quantile_z <- function(prob, value, se) {
    estimate <- stats::quantile(draws, prob, names = FALSE)
    (estimate - value) / sqrt(se^2 + posterior::mcse_quantile(draws, prob)^2)
  }
  mean_se <- sqrt(expected$mean_se^2 + posterior::mcse_mean(draws)^2)
  c(
    mean = (mean(draws) - expected$mean) / mean_se,
    q025 = quantile_z(0.025, expected$q025, expected$q025_se),
    q975 = quantile_z(0.975, expected$q975, expected$q975_se)
  )
}

# Gaps between the fit and the BEST fixture for the mean and the 2.5% and
# 97.5% quantiles.
compute_gaps <- function(draws, expected) {
  c(
    mean = mean(draws) - expected$mean,
    q025 = stats::quantile(draws, 0.025, names = FALSE) - expected$q025,
    q975 = stats::quantile(draws, 0.975, names = FALSE) - expected$q975
  )
}

extract_median <- function(fit, metric) {
  effects <- best_effects(fit) |>
    suppressMessages(classes = "best2_message_infinite_sd")
  effects$median[effects$metric == metric]
}

expect_input_error <- function(object) {
  expect_error(object, class = "best2_error_input")
}

# Profiles of one arm, for the data checks.
profiles_of <- function(y) {
  arm_profiles(y, rep(1L, length(y)), tibble::tibble(arm = 1L, name = "a"))
}

# The example fit with draws built from quantile functions, so chart snapshots
# depend on the chart code alone and not on the sampler, the compiler or the
# platform.
local_snapshot_fit <- function() {
  if (is.null(fit_cache$snapshot)) {
    fit <- local_example_fit()
    n <- 2000
    z <- function(seed) {
      withr::with_seed(seed, stats::qnorm(stats::ppoints(n))[sample.int(n)])
    }
    mu_reference <- 100.4 + 0.3 * z(1)
    difference <- 1 + 0.45 * z(2)
    fit$draws <- posterior::draws_df(
      mu_reference = mu_reference,
      mu_treatment = mu_reference + difference,
      sigma_reference = 1.1 * exp(0.12 * z(3)),
      sigma_treatment = 2.1 * exp(0.12 * z(4)),
      difference = difference,
      nu = 1 + 2 * exp(0.35 * z(5))
    )
    fit_cache$snapshot <- fit
  }
  fit_cache$snapshot
}
