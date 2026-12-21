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

# Small fits of each kind of model, built once per session, for the tests of
# their branches in reports, checks, prints and charts.
local_kind_fit <- function(kind) {
  key <- paste0("kind_", kind)
  if (is.null(fit_cache[[key]])) {
    quick <- best_sampler(chains = 2, iter = 1000, warmup = 500)
    quiet <- function(expr) suppressMessages(suppressWarnings(expr))
    withr::local_seed(7)
    spend <- data.frame(
      arm = rep(c("old", "new"), each = 300),
      y = c(stats::rlnorm(300, 3, 0.8), stats::rlnorm(300, 3.1, 0.8))
    )
    zeros <- spend
    zeros$y[stats::runif(600) < 0.6] <- 0
    fit_cache[[paste0("data_", kind)]] <- switch(kind,
      lognormal = spend,
      hurdle = zeros,
      one_group = data.frame(y = stats::rnorm(40, 0.3)),
      covariates = checkout[c(1:200, 801:1000), ],
      classic = smart_drug,
      NULL
    )
    fit_cache[[key]] <- quiet(switch(kind,
      binomial = best_fit(
        data.frame(
          arm = rep(c("old", "new"), each = 400),
          bought = c(stats::runif(400) < 0.2, stats::runif(400) < 0.25)
        ),
        bought, arm,
        reference = "old", family = "binomial", rope = 0.01,
        seed = 1,
        sampler = quick
      ),
      lognormal = best_fit(spend, y, arm,
        reference = "old", family = "lognormal", rope = 1,
        seed = 1, sampler = quick
      ),
      hurdle = best_fit(zeros, y, arm,
        reference = "old", family = "hurdle", rope = 1, seed = 1,
        sampler = quick
      ),
      one_group = best_fit(fit_cache[[paste0("data_", kind)]], y,
        reference = 0, rope = 0.1, seed = 1, sampler = quick
      ),
      covariates = best_fit(checkout[c(1:200, 801:1000), ], minutes, arm,
        covariates = minutes_before, rope = 0.25, better = "lower",
        seed = 1, sampler = quick
      ),
      classic = best_fit(smart_drug, iq, group,
        priors = best_priors("classic"), rope = 2, seed = 1,
        sampler = quick
      )
    ))
  }
  fit_cache[[key]]
}

# Writes a chart snapshot whose text names the fonts of the package, then
# the generic family. vdiffr names the font "sans", which SVG viewers don't
# know, so they show the chart in Times when someone opens it to approve it.
write_chart_svg <- function(plot, file, title = "") {
  vdiffr::write_svg(plot, file, title)
  # Quoted, because a name with a digit on its own ("Source Sans 3") makes
  # the whole list invalid otherwise.
  fonts <- paste0(
    paste0("\"", modern_fonts, "\"", collapse = ", "), ", sans-serif"
  )
  svg <- readLines(file, encoding = "UTF-8")
  svg <- gsub("font-family: sans;", paste0("font-family: ", fonts, ";"), svg,
    fixed = TRUE
  )
  writeLines(svg, file, useBytes = TRUE)
}

# Fits of the less common kinds, built once per session, for the branches of
# reports, prints, charts and checks that the usual fits never reach.
local_extra_fit <- function(kind) {
  key <- paste0("extra_", kind)
  if (is.null(fit_cache[[key]])) {
    quick <- best_sampler(chains = 2, iter = 1000, warmup = 500)
    quiet <- function(expr) suppressMessages(suppressWarnings(expr))
    withr::local_seed(11)
    two <- data.frame(
      g = rep(c("a", "b"), each = 60),
      y = c(stats::rnorm(60), stats::rnorm(60, 0.5))
    )
    fit_cache[[paste0("data_", kind)]] <- switch(kind,
      three = palmer_penguins[!is.na(palmer_penguins$body_mass), ],
      exposure = data.frame(
        g = rep(c("a", "b"), each = 150),
        days = stats::runif(300, 1, 10)
      ),
      paired = data.frame(
        id = c(1:30, 1:29),
        g = rep(c("a", "b"), c(30, 29)),
        y = c(stats::rnorm(30), stats::rnorm(29, 0.4))
      ),
      # Above 1,000 rows an arm with many values becomes bins.
      binned = data.frame(
        g = rep(c("a", "b"), each = 1500),
        y = stats::rnorm(3000)
      ),
      two
    )
    data <- fit_cache[[paste0("data_", kind)]]
    if (kind == "exposure") {
      data$y <- stats::rpois(300, 0.5 * data$days)
      fit_cache[[paste0("data_", kind)]] <- data
    }
    rates <- data.frame(
      g = rep(c("a", "b"), each = 300),
      y = c(stats::runif(300) < 0.2, stats::runif(300) < 0.3)
    )
    fit_cache[[key]] <- quiet(switch(kind,
      three = best_fit(data, body_mass, species,
        rope = 100, seed = 1, sampler = quick
      ),
      exposure = best_fit(data, y, g,
        reference = "a", exposure = days, family = "count", rope = 0.1,
        seed = 1, sampler = quick
      ),
      mean_one = best_fit(data[data$g == "b", ], y,
        reference = 0, family = "mean", rope = 0.1, seed = 1, sampler = quick
      ),
      mean_two = best_fit(data, y, g,
        reference = "a", family = "mean", rope = 0.1, seed = 1,
        sampler = quick
      ),
      gaussian_one = best_fit(data[data$g == "b", ], y,
        reference = 0, rope = 0.1, seed = 1, sampler = quick,
        priors = best_priors(nu = prior_fixed(Inf))
      ),
      gaussian_two = best_fit(data, y, g,
        reference = "a", rope = 0.1, seed = 1, sampler = quick,
        priors = best_priors(nu = prior_fixed(Inf))
      ),
      prior_only = best_fit(data, y, g,
        reference = "a", rope = 0.1, seed = 1, sampler = quick,
        prior_only = TRUE
      ),
      chosen = best_fit(data, y, g,
        reference = "a", rope = 0.1, seed = 1, sampler = quick,
        priors = best_priors(effect = prior_normal(0, 0.5))
      ),
      rates_independent = best_fit(rates, y, g,
        reference = "a", family = "binomial", rope = 0.01, seed = 1,
        priors = best_priors("independent")
      ),
      rates_chosen = best_fit(rates, y, g,
        reference = "a", family = "binomial", rope = 0.01, seed = 1,
        sampler = quick, priors = best_priors(effect = prior_normal(0, 0.5))
      ),
      paired = best_fit(data, y, g,
        reference = "a", pair = id, rope = 0.1, seed = 1, sampler = quick
      ),
      binned = best_fit(data, y, g,
        reference = "a", rope = 0.1, seed = 1,
        sampler = best_sampler(
          chains = 2, iter = 1000, warmup = 500,
          max_points = 50
        )
      )
    ))
  }
  fit_cache[[key]]
}
