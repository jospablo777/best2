# Nonparametric maximum likelihood (Kiefer & Wolfowitz, 1956) for the
# distribution of true effects behind estimates x_i ~ N(theta_i, se_i^2),
# theta_i ~ G, with G left free. The method follows Koenker & Gu (2026,
# ch. 4 and sec. 12.2): G is fitted on a fixed grid, the solution is a
# discrete distribution with few atoms, and the posterior of each theta_i
# is G reweighted by the likelihood of its estimate.

#' Fit the NPMLE of the distribution of effects
#'
#' The grid spans the range of the estimates, where every atom of the NPMLE
#' lies. Koenker & Gu (2026, sec. 12.2) find that 300 and 1,000 grid points
#' give indistinguishable solutions, so the grid size is not a tuning
#' parameter.
#'
#' EM converges sublinearly and smears each atom over nearby grid points
#' (Koenker & Gu, 2026, p. 235); Koenker & Mizera (2014, pp. 677-678) found
#' EM, even accelerated with SQUAREM, far slower than interior point methods,
#' which they applied to the dual problem with commercial solvers. best2
#' uses an interior point (log-barrier) method on the primal problem in base
#' R: Newton steps on sum(log f(x_i)) - n sum(w) + mu sum(log w), with the
#' barrier weight mu driven to zero. Without the constraint sum(w) = 1 the
#' maximum still has sum(w) = 1: at the optimum each w_j times the mean of
#' phi_ij / f(x_i) equals w_j, and summing over j gives sum(w) = 1. The
#' result is checked with the
#' certificate of Koenker & Gu (2026, p. 230): the Gateaux derivative
#' D(t) = mean_i(phi_i(t) / f(x_i)) - 1 is at most 0 for every t at the
#' maximum, and 0 at the atoms.
#'
#' @param x,se Estimates and their standard errors.
#' @param df Degrees of freedom of the standard errors: the likelihood is then
#'   a t (Koenker & Gu, 2026, sec. 6.3). `Inf` takes them as known.
#' @param grid_size Number of grid points.
#' @param tol Largest Gateaux derivative accepted as converged.
#' @returns A list with `grid`, `mass`, `log_lik`, `certificate` (the
#'   largest derivative), `iterations` and `converged`.
#' @noRd
npmle_fit <- function(x, se, df = Inf, grid_size = 300L, tol = 1e-6) {
  grid <- seq(min(x), max(x), length.out = grid_size)
  lik <- npmle_likelihood(x, se, grid, df)
  n <- length(x)
  objective <- function(w, mu) {
    f <- drop(lik %*% w)
    if (any(f <= 0) || any(w <= 0)) {
      return(-Inf)
    }
    sum(log(f)) - n * sum(w) + mu * sum(log(w))
  }
  w <- rep(1 / grid_size, grid_size)
  mu <- 1
  iterations <- 0L
  while (mu > 1e-10) {
    for (step in seq_len(100)) {
      iterations <- iterations + 1L
      f <- drop(lik %*% w)
      a <- lik / f
      gradient <- colSums(a) - n + mu / w
      curvature <- crossprod(a)
      diag(curvature) <- diag(curvature) + mu / w^2
      direction <- tryCatch(
        drop(solve(curvature, gradient)),
        error = function(e) gradient / diag(curvature)
      )
      decrement <- sum(gradient * direction)
      # Each barrier level only needs to be solved roughly; the last one,
      # with mu below 1e-8, is solved to full precision.
      if (!is.finite(decrement) || decrement < max(mu, 1e-12)) {
        break
      }
      shrinking <- direction < 0
      size <- if (any(shrinking)) {
        min(1, 0.99 * min(-w[shrinking] / direction[shrinking]))
      } else {
        1
      }
      start <- objective(w, mu)
      sufficient <- function(size) {
        objective(w + size * direction, mu) >= start + 1e-4 * size * decrement
      }
      while (size > 1e-12 && !sufficient(size)) {
        size <- size / 2
      }
      w <- w + size * direction
    }
    mu <- mu / 20
  }
  w <- w / sum(w)
  f <- drop(lik %*% w)
  gap <- max(drop(crossprod(lik, 1 / f)) / n - 1)
  list(
    grid = grid,
    mass = w,
    log_lik = sum(log(f)),
    certificate = gap,
    iterations = iterations,
    converged = gap <= tol
  )
}

#' Likelihood of each estimate at each grid point, rows scaled to a maximum
#' of 1 so that small densities do not underflow; the scaling cancels in the
#' EM step, the certificate and the posterior.
#' @noRd
npmle_likelihood <- function(x, se, grid, df = Inf) {
  exp(npmle_log_likelihood(x, se, grid, df))
}

npmle_log_likelihood <- function(x, se, grid, df = Inf) {
  # One df per row of the matrix; df = Inf is the normal density.
  log_lik <- stats::dt(outer(x, grid, "-") / se, rep_len(df, length(x)),
    log = TRUE
  )
  log_lik - apply(log_lik, 1, max)
}

#' Posterior of each effect on the grid: row i holds P(theta_i = t_j | x_i).
#' @noRd
npmle_posterior <- function(fit, x, se, df = Inf) {
  # On the log scale: an estimate many standard errors away from the grid has
  # a likelihood of 0 at every point, and 0 / 0 is not a probability.
  joint <- npmle_log_likelihood(x, se, fit$grid, df)
  joint <- sweep(joint, 2, log(fit$mass), "+")
  joint <- exp(joint - apply(joint, 1, max))
  joint / rowSums(joint)
}

#' Quantile of a discrete posterior given as a row of probabilities.
#' @noRd
discrete_quantile <- function(posterior, grid, p) {
  apply(posterior, 1, function(row) {
    grid[min(which(cumsum(row) >= p - 1e-12))]
  })
}

#' Gateaux derivative of the NPMLE log-likelihood at each grid point:
#' mean_i(phi_i(t) / f(x_i)) - 1. At the maximum it is at most 0 everywhere
#' and 0 at the points of mass (Koenker & Gu, 2026, p. 230).
#' @noRd
npmle_derivative <- function(fit, x, se, df = Inf) {
  lik <- npmle_likelihood(x, se, fit$grid, df)
  f <- drop(lik %*% fit$mass)
  drop(crossprod(lik, 1 / f)) / length(x) - 1
}

#' Atoms of the NPMLE that hold mass, for printing and charts.
#' @noRd
npmle_atoms <- function(fit, min_mass = 1e-4) {
  keep <- fit$mass >= min_mass
  mass <- fit$mass[keep]
  tibble::tibble(effect = fit$grid[keep], mass = mass / sum(mass))
}

#' Smooth distribution of effects, for intervals
#'
#' Posterior quantiles from the discrete NPMLE can exclude the posterior
#' mean, and collapse when the fitted distribution is a single point
#' (Koenker & Gu, 2026, sec. 11.5). The intervals use the smooth estimate of
#' Efron (2016) instead: the log density of the effects on the grid is a
#' natural cubic spline with five degrees of freedom, fitted by maximum
#' likelihood with a penalty c0 times the length of the coefficients
#' (Koenker & Gu, 2026, secs. 3.3 and 11.3.1). c0 = 1 as in their Table
#' 12.1. The columns of the basis are centred and have length sqrt(m / 50)
#' on a grid of m points, so the penalty does not depend on the grid. In
#' validation/shrink-intervals.R the intervals cover 94.7% or more for
#' normal, t, skewed and lumpy distributions of effects; the NPMLE spread
#' with a narrow kernel covered 80% to 87% of smooth ones.
#' @param fit The NPMLE, for its grid.
#' @returns The fit with the smooth masses in `mass`.
#' @noRd
smooth_prior <- function(fit, x, se, df = Inf, penalty = 1) {
  grid <- fit$grid
  if (diff(range(grid)) == 0) {
    return(fit)
  }
  n <- length(x)
  basis <- splines::ns(grid, df = 5)
  basis <- sweep(basis, 2, colMeans(basis))
  size <- sqrt(colSums(basis^2)) / sqrt(length(grid) / 50)
  basis <- sweep(basis, 2, size, "/")
  lik <- npmle_likelihood(x, se, grid, df)
  mass_of <- function(a) {
    eta <- drop(basis %*% a)
    mass <- exp(eta - max(eta))
    mass / sum(mass)
  }
  # The length of the coefficients has no gradient at zero; the constant
  # rounds that corner off.
  length_of <- function(a) sqrt(sum(a^2) + 1e-6)
  objective <- function(a) {
    -sum(log(drop(lik %*% mass_of(a)))) + penalty * length_of(a)
  }
  gradient <- function(a) {
    mass <- mass_of(a)
    expected <- mass * drop(crossprod(lik, 1 / drop(lik %*% mass)))
    penalty * a / length_of(a) - drop(crossprod(basis, expected - n * mass))
  }
  best <- stats::optim(
    rep(0.01, ncol(basis)), objective, gradient,
    method = "BFGS", control = list(maxit = 1000, reltol = 1e-12)
  )
  fit$mass <- mass_of(best$par)
  fit
}

# References ----------------------------------------------------------------
#
# Efron, B. (2016). Empirical Bayes deconvolution estimates. Biometrika,
# 103(1), 1-20. https://doi.org/10.1093/biomet/asv068
#
# Kiefer, J., & Wolfowitz, J. (1956). Consistency of the maximum likelihood
# estimator in the presence of infinitely many incidental parameters. The
# Annals of Mathematical Statistics, 27(4), 887-906.
# https://doi.org/10.1214/aoms/1177728066
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
