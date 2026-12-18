# Data list and initial values for inst/stan/student.stan. Only this file and
# fit.R know that the sampler is Stan.

as_stan_data <- function(prepared, priors, prior_only) {
  points <- prepared$points
  scale <- prepared$scaling$scale
  c(
    list(
      K = nrow(prepared$arms),
      N = nrow(points),
      y = as.array(points$value),
      w = as.array(points$weight),
      ss = as.array(points$ss),
      arm = as.array(points$arm),
      weighted = as.integer(any(points$weight != 1) || any(points$ss != 0)),
      P = ncol(prepared$covariates$x),
      X = prepared$covariates$x,
      prior_only = as.integer(prior_only),
      m_hat = as.array(prepared$robust$center),
      s_hat = as.array(prepared$robust$scale),
      n_arm = as.array(prepared$arms$n)
    ),
    as_stan_priors(priors, scale, prepared)
  )
}

# Priors on the standardized outcome. The default prior on each difference is
# Normal(0, pooled SD) in outcome units, which is Normal(0, 1) here.
as_stan_priors <- function(priors, scale, prepared = NULL) {
  nu <- priors$nu
  effect <- priors$effect %||% prior_normal(0, scale)
  # One group: the prior on the center is the effect prior shifted to the
  # comparison value, so the null value is plausible a priori.
  arms <- prepared$arms
  one_group <- !is.null(arms) && nrow(arms) == 1
  mu_mean <- if (one_group) {
    (arms$reference_value + effect$mean - prepared$scaling$center) / scale
  } else {
    0
  }
  mu_sd <- if (one_group) effect$sd / scale else 1
  is_gaussian <- nu$dist == "fixed" && is.infinite(nu$value)
  list(
    classic = as.integer(priors$preset == "classic"),
    prior_mu_mean = mu_mean,
    prior_mu_sd = mu_sd,
    prior_delta_mean = effect$mean / scale,
    prior_delta_sd = effect$sd / scale,
    prior_sigma_sd = 1,
    prior_beta_sd = 1,
    nu_type = switch(nu$dist,
      fixed = 0L,
      exponential = 1L,
      gamma = 2L
    ),
    nu_lower = nu$lower %||% 1,
    nu_shape = nu$shape %||% 1,
    nu_rate = nu$rate %||% (1 / (nu$mean %||% 1)),
    nu_value = if (is_gaussian) 1 else nu$value %||% 1,
    gaussian = as.integer(is_gaussian)
  )
}

create_inits <- function(stan_data) {
  list(
    mu_raw = array(rep(0, stan_data$K)),
    sigma_raw = array(rep(0, stan_data$K)),
    nu_free = array(rep(stan_data$nu_lower + 5, stan_data$nu_type > 0)),
    beta = matrix(0, stan_data$K, stan_data$P)
  )
}

# Runs the sampler. rstan's own warnings about divergences, R-hat and ESS are
# replaced by the package's diagnostics, which name the quantity and the fix.
run_sampler <- function(stan_data, sampler, seed) {
  stanfit <- withCallingHandlers(
    rstan::sampling(
      stanmodels$student,
      data = stan_data,
      chains = sampler$chains,
      iter = sampler$iter,
      warmup = sampler$warmup,
      cores = resolve_cores(sampler, stan_data$N),
      seed = seed,
      init = function() create_inits(stan_data),
      # The unit-scale parameters and the copy of the reference center are
      # not read back; leaving them out saves about 30% of the memory rstan
      # allocates for the draws.
      pars = c("mu_raw", "sigma_raw", "nu_free", "mu_ref"),
      include = FALSE,
      control = list(adapt_delta = sampler$adapt_delta),
      refresh = 0,
      show_messages = FALSE
    ),
    warning = function(cnd) {
      message <- conditionMessage(cnd)
      if (grepl(
        paste(
          "divergent|Bulk Effective|Tail Effective|R-hat|pairs\\(\\)",
          "maximum treedepth|BFMI",
          sep = "|"
        ),
        message
      )) {
        rlang::cnd_muffle(cnd)
      }
    }
  )
  if (stanfit@mode != 0L) {
    best2_abort(
      c(
        "The sampler failed to start.",
        "i" = "This is a bug in best2. Please report it with the data that
               caused it at {.url https://github.com/jospablo777/best2/issues}."
      ),
      class = "best2_error_bad_fit"
    )
  }
  stanfit
}
