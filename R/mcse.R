# Monte Carlo errors: how far another run of the sampler could leave a number.
#
# Those of the posterior package (Vehtari et al., 2021) take the draws as they
# are. With skewed values the t model stretches its draws by a factor that comes
# from the same draws, whose noise adds to theirs (stretch_noise()).
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C. (2021).
# Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221

# Of the mean of `x` over the draws, with the chains apart. Zero when `x` never
# changes.
chain_mcse <- function(fit, x) {
  chains <- posterior::nchains(fit$draws)
  mcse <- posterior::mcse_mean(matrix(as.numeric(x), ncol = chains))
  if (is.finite(mcse)) mcse else 0
}

#' Of the probability of a zone
#'
#' @param difference Draws of the difference of contrast `k`, which may hold the
#'   noise of a bias.
#' @param inside Says which values are in the zone.
#' @noRd
zone_mcse <- function(fit, k, difference, inside) {
  error <- chain_mcse(fit, inside(difference))
  noise <- fit$stretch_noise[k] %||% 0
  if (noise == 0) {
    return(error)
  }
  # How the probability moves with the SD of the draws.
  middle <- mean(difference)
  share <- function(width) {
    mean(inside(middle + width * (difference - middle)))
  }
  slope <- (share(1.05) - share(0.95)) / 0.1
  sqrt(error^2 + (slope * noise / (2 * stats::var(difference)))^2)
}

# Of the mean and of the variance of the draws. Weighted draws are independent
# of each other. `noise` is the part of the stretch in that of the variance.
moments_mcse <- function(draws, seen, weights = NULL, noise = NULL) {
  if (is.null(weights)) {
    of_variance <- 2 * sqrt(seen$variance) * posterior::mcse_sd(draws)
    return(c(
      posterior::mcse_mean(draws), sqrt(of_variance^2 + (noise %||% 0)^2)
    ))
  }
  weights <- weights / sum(weights)
  squares <- (draws - seen$mean)^2
  sqrt(c(
    sum(weights^2 * squares), sum(weights^2 * (squares - seen$variance)^2)
  ))
}

# Of `f(m, v)`, from the errors of the mean and the variance of the draws, which
# pass through numerical derivatives (the delta method).
delta_mcse <- function(f, m, v, error) {
  by_mean <- (f(m + error[1], v) - f(m - error[1], v)) / 2
  by_variance <- (f(m, v + error[2]) - f(m, v - error[2])) / 2
  sqrt(by_mean^2 + by_variance^2)
}
