# Data list and initial values for inst/stan/student.stan. Only this file and
# fit.R know that the sampler is Stan.

as_stan_data <- function(prepared, priors, prior_only) {
  points <- prepared$points
  scale <- prepared$scaling$scale
  normal <- identical(priors$nu$value, Inf)
  x <- prepared$covariates$x
  if (normal && ncol(x) == 0) {
    points <- one_point_per_arm(points)
    x <- matrix(0, length(points$value), 0)
  }
  c(
    list(
      K = nrow(prepared$arms),
      N = length(points$value),
      y = as.array(points$value),
      w = as.array(points$weight),
      ss = as.array(points$ss),
      arm = as.array(points$arm),
      weighted = as.integer(any(points$weight != 1) || any(points$ss != 0)),
      P = ncol(x),
      X = x,
      prior_only = as.integer(prior_only),
      m_hat = as.array(prepared$robust$center),
      s_hat = as.array(prepared$robust$scale),
      n_arm = as.array(prepared$arms$n)
    ),
    as_stan_priors(priors, scale, prepared)
  )
}

# The mean, the count and the sum of squares of an arm hold all that the normal
# likelihood needs, so one point per arm gives the same posterior as its rows.
one_point_per_arm <- function(points) {
  arm <- points$arm
  weight <- rowsum(points$weight, arm)[, 1]
  value <- rowsum(points$weight * points$value, arm)[, 1] / weight
  away <- points$value - value[arm]
  list(
    arm = seq_along(weight), value = unname(value), weight = unname(weight),
    ss = unname(rowsum(points$ss + points$weight * away^2, arm)[, 1])
  )
}

# Priors on the standardized outcome. The default prior on each difference is
# Normal(0, 2.5 SD) in outcome units, which is Normal(0, 2.5) here.
as_stan_priors <- function(priors, scale, prepared = NULL) {
  nu <- priors$nu
  # One group: the prior on the center is the effect prior shifted to the
  # comparison value, so the null value is plausible a priori.
  arms <- prepared$arms
  one_group <- !is.null(arms) && nrow(arms) == 1
  shift <- if (one_group) {
    (arms$reference_value - prepared$scaling$center) / scale
  } else {
    0
  }
  spread <- default_spread(scale, shift * scale)
  effect <- priors$effect %||% prior_normal(0, spread)
  components <- effect_components(effect, scale, spread)
  is_gaussian <- nu$dist == "fixed" && is.infinite(nu$value)
  list(
    classic = as.integer(priors$preset == "classic"),
    prior_mu_mean = 0,
    prior_mu_sd = 1,
    effect_components = length(components),
    effect_mean = pad_components(components, "mean") / scale + shift,
    effect_sd = pad_components(components, "sd") / scale,
    effect_df = pad_components(components, "df"),
    effect_weight = effect$weight %||% 1,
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

# The components of the prior on the effect, in outcome units, each with a
# mean, an SD and degrees of freedom (Inf for normal). A component of a
# mixture without an SD takes `default`.
effect_components <- function(effect, scale, default) {
  one <- function(p) {
    list(
      mean = p$mean %||% 0,
      sd = p$sd %||% default,
      df = if (identical(p$dist, "student_t")) p$df else Inf
    )
  }
  if (identical(effect$dist, "mixture")) {
    return(lapply(effect$components, one))
  }
  list(one(effect))
}

# Stan takes two slots; a single component fills both.
pad_components <- function(components, field) {
  values <- vapply(components, function(c) c[[field]], numeric(1))
  values[c(1, length(values))]
}

create_inits <- function(stan_data) {
  # The chains start at the estimate of sigma. The classic priors start sigma
  # at 0.001 SDs, and two nearly equal values in a group of three give an
  # estimate below that.
  lowest <- if (stan_data$classic == 1) {
    (log(0.001) - log(stan_data$s_hat)) * sqrt(2 * stan_data$n_arm) + 0.1
  } else {
    rep(-Inf, stan_data$K)
  }
  list(
    mu_raw = array(rep(0, stan_data$K)),
    sigma_raw = array(pmax(0, as.vector(lowest))),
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
