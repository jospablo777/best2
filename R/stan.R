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
  # Each arm is a slice of the points, which makes its likelihood cheap.
  order <- order(points$arm)
  k <- seq_len(nrow(prepared$arms))
  arm <- points$arm[order]
  out <- c(
    list(
      K = nrow(prepared$arms),
      N = length(points$value),
      y = as.array(points$value[order]),
      w = as.array(points$weight[order]),
      ss = as.array(points$ss[order]),
      arm = as.array(arm),
      start = as.array(match(k, arm)),
      end = as.array(length(arm) + 1L - match(k, rev(arm))),
      weighted = as.integer(any(points$weight != 1) || any(points$ss != 0)),
      P = ncol(x),
      X = x[order, , drop = FALSE],
      prior_only = as.integer(prior_only),
      m_hat = as.array(prepared$robust$center),
      s_hat = as.array(prepared$robust$scale),
      n_arm = as.array(prepared$arms$n),
      beta_hat = if (prior_only || is.null(prepared$robust$slopes)) {
        matrix(0, nrow(prepared$arms), ncol(x))
      } else {
        prepared$robust$slopes
      },
      common_slopes = as.integer(isTRUE(prepared$covariates$common))
    ),
    as_stan_priors(priors, scale, prepared)
  )
  chosen <- !is.null(priors$effect)
  errors <- if (chosen && !prior_only) left_out_errors(prepared)
  moves <- (errors %||% matrix(0, out$K, out$K)) / scale^2
  out$moves <- as.integer(!is.null(errors))
  out$move_root <- matrix_root(moves)
  c(out, tied_arms(
    out$m_hat, if (prior_only) Inf else out$s_hat / sqrt(out$n_arm),
    if (chosen) stan_effect_prior(out),
    moves = if (out$K == 1) {
      diag(moves)
    } else {
      diag(moves) + moves[1, 1] - 2 * moves[1, ]
    }
  ))
}

# Covariance of the errors of the centers that the likelihood leaves out, in
# units of the outcome squared: the sampling of the covariates and the `extra`
# of sample_student() for skewed values. `NULL` without them.
left_out_errors <- function(prepared) {
  population <- prepared$covariates$population
  if (is.null(prepared$extra)) {
    return(population)
  }
  prepared$extra + (population %||% 0)
}

#' The distances of the arms to the reference, for a prior much narrower than
#' the rows
#'
#' Under such a prior the centers of an arm and of the reference lie on a ridge
#' as wide as the prior and as long as the standard errors of the rows, which
#' the sampler crosses in steps of its width. It then takes the distance as
#' parameter, with the mean and the SD of its posterior as origin and unit.
#' Both come from a sum over a grid, with the center of an arm as normal around
#' its estimate. Where the rows decide the distance, the centers in units of
#' their standard errors sample better: with 5 to 1,000 rows per arm, both took
#' the same time when the SD of the distance was 0.7 to 0.9 times the smaller
#' of the two standard errors.
#' @param center,step The estimate of the center of each arm and its standard
#'   error, on the scale of the sampler. A `step` of `Inf` is for the prior
#'   without data.
#' @param prior The prior on the effect on that scale, or `NULL` to keep the
#'   centers as parameters.
#' @param moves What the errors that the likelihood leaves out add to the
#'   variance of each distance.
#' @returns A list with `tied`, `gap_hat` and `gap_step`, one of each per arm,
#'   for the Stan model.
#' @noRd
tied_arms <- function(center, step, prior, moves = rep(0, length(center))) {
  k <- length(center)
  out <- list(
    tied = as.array(rep(0L, k)), gap_hat = as.array(rep(0, k)),
    gap_step = as.array(rep(1, k))
  )
  if (is.null(prior)) {
    return(out)
  }
  step <- rep_len(step, k)
  parts <- prior_parts(prior)$parts
  narrowest <- min(vapply(parts, `[[`, numeric(1), "sd"))
  at <- seq(-8, 8, by = 0.1)
  by_prior <- unlist(lapply(parts, function(p) p$mean + p$sd * at))
  for (j in min(2, k):k) {
    gap <- if (k == 1) center[1] else center[j] - center[1]
    se <- sqrt(step[j]^2 + moves[j] + if (k == 1) 0 else step[1]^2)
    x <- c(if (is.finite(se)) gap + se * at, by_prior)
    x <- sort(unique(c(x, seq(min(x), max(x), length.out = 500))))
    log_p <- log_prior_density(prior, x)
    if (is.finite(se)) {
      log_p <- log_p + stats::dnorm(x, gap, se, log = TRUE)
    }
    p <- exp(log_p - max(log_p)) * (c(diff(x), 0) + c(0, diff(x)))
    p <- p / sum(p)
    out$gap_hat[j] <- sum(p * x)
    # With the prior hundreds of standard errors from the rows the grid can
    # miss the peak; no component leaves a posterior narrower than this.
    lowest <- 1 / sqrt(1 / narrowest^2 + 1 / se^2)
    out$gap_step[j] <- max(sqrt(sum(p * (x - out$gap_hat[j])^2)), lowest)
    out$tied[j] <- as.integer(out$gap_step[j] < 0.75 * min(step[c(1, j)]))
  }
  out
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
    prior_sigma_sd = defaults$sigma_scale,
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

# The prior on the effect as the sampler has it, on the standardized scale.
stan_effect_prior <- function(stan_data) {
  components <- lapply(seq_len(stan_data$effect_components), function(c) {
    infinite <- is.infinite(stan_data$effect_df[c])
    list(
      dist = if (infinite) "normal" else "student_t",
      mean = stan_data$effect_mean[c], sd = stan_data$effect_sd[c],
      df = stan_data$effect_df[c]
    )
  })
  if (length(components) == 1) {
    return(components[[1]])
  }
  list(
    dist = "mixture", components = components,
    weight = stan_data$effect_weight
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
    beta_raw = matrix(
      0, if (isTRUE(stan_data$common_slopes == 1)) 1 else stan_data$K,
      stan_data$P
    ),
    move_raw = array(rep(0, if (stan_data$moves == 1) stan_data$K else 0))
  )
}

# The unit-scale parameters and the copy of the reference center are not read
# back; leaving them out saves about 30% of the memory that rstan allocates for
# the draws.
run_sampler <- function(stan_data, sampler, seed, label = "the model") {
  stanfit <- sample_stan(
    "student", stan_data, sampler, seed,
    work = stan_data$N, label = paste("Fitting", label),
    pars = c(
      "mu_raw", "sigma_raw", "beta_raw", "nu_free", "mu_ref", "move_raw",
      if (stan_data$moves == 0) "move"
    ),
    include = FALSE,
    init = rep(list(create_inits(stan_data)), sampler$chains)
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
