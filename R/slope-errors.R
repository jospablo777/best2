# The error of the slopes in fits of many rows
#
# Those fits take the slopes of the covariates from least squares, and the model
# gets the adjusted outcome. The center of an arm is at the common mean of the
# covariates, so the errors e_k of its slopes move it by -m_k' e_k, where m_k is
# how far the mean of the covariates of the arm lies from the common one. With
# randomized arms m_k is close to 0. In groups that nobody assigned it may not
# be: of 23,161 diamonds, those of ideal cut weigh a third less than those of
# fair cut, and without this error the SD of the adjusted difference in price
# was 47, against 54 with least squares.

#' Covariance of the errors of least squares slopes
#'
#' Each arm has the residual variance of its own rows, as in the model.
#' @param residual The outcome of each row without the effect of its covariates.
#' @returns A list with one matrix per arm, or only one when the arms share the
#'   slopes.
#' @noRd
slope_covariance <- function(residual, x, index, arms, common = FALSE) {
  pieces <- lapply(arms$arm, function(k) {
    own <- index == k
    slopes <- if (common) ncol(x) * mean(own) else ncol(x)
    rest <- residual[own] - mean(residual[own])
    x_own <- x[own, , drop = FALSE]
    list(
      x = sweep(x_own, 2, colMeans(x_own)),
      variance = sum(rest^2) / max(1, sum(own) - 1 - slopes)
    )
  })
  if (!common) {
    return(lapply(pieces, function(a) a$variance * inverse_squares(a$x)))
  }
  inverse <- inverse_squares(do.call(rbind, lapply(pieces, `[[`, "x")))
  squares <- lapply(pieces, function(a) a$variance * crossprod(a$x))
  list(inverse %*% Reduce(`+`, squares) %*% inverse)
}

# (x'x)^-1 of the columns that lm.fit() keeps, and 0 for those that repeat
# others, whose slopes are 0.
inverse_squares <- function(x) {
  parts <- qr(x)
  kept <- seq_len(parts$rank)
  out <- matrix(0, ncol(x), ncol(x))
  if (length(kept) > 0) {
    place <- parts$pivot[kept]
    out[place, place] <- chol2inv(parts$qr[kept, kept, drop = FALSE])
  }
  out
}

# The m_k of the arms, one per row.
arm_distances <- function(covariates) {
  unname(sweep(covariates$arm_means, 2, covariates$mean))
}

# Covariance of the moves of the centers, one row and column per arm.
lean_covariance <- function(covariates) {
  errors <- covariates$slope_errors
  away <- arm_distances(covariates)
  if (length(errors) == 1) {
    return(away %*% errors[[1]] %*% t(away))
  }
  diag(vapply(seq_along(errors), function(k) {
    sum(away[k, ] * (errors[[k]] %*% away[k, ]))
  }, numeric(1)))
}

# The moves that go with draws of the errors, one column per arm.
lean_draws <- function(covariates, errors) {
  away <- arm_distances(covariates)
  vapply(seq_len(nrow(away)), function(k) {
    -drop(errors[[min(k, length(errors))]] %*% away[k, ])
  }, numeric(nrow(errors[[1]])))
}

#' Draws of the errors of the slopes
#'
#' @param moved The moves of the centers, for a fit with a prior on the effect.
#'   Its model samples them, and they join these errors with others, such as
#'   the sampling of the covariates. The errors then follow the moves:
#'   independent draws are corrected by the regression of the errors on the
#'   moves.
#' @param together The covariance of these moves.
#' @returns A list of matrices as those of slope_covariance(), with one row per
#'   draw and one column per covariate.
#' @noRd
slope_error_draws <- function(covariates, draws, moved = NULL,
                              together = NULL) {
  covariances <- covariates$slope_errors
  arms <- seq_along(covariances)
  errors <- lapply(arms, function(k) {
    exact_draws(covariances[[k]], draws, seed = 10 + k)
  })
  if (is.null(moved)) {
    return(errors)
  }
  others <- exact_draws(
    together - lean_covariance(covariates), draws,
    seed = 10
  )
  gap <- moved - others - lean_draws(covariates, errors)
  gap <- gap %*% pseudo_inverse(together)
  away <- arm_distances(covariates)
  lapply(arms, function(k) {
    own <- if (length(arms) == 1) seq_len(nrow(away)) else k
    moves <- gap[, own, drop = FALSE] %*% away[own, , drop = FALSE]
    errors[[k]] - moves %*% covariances[[k]]
  })
}

# Draws of one part of normal moves whose sum is known: the regression of the
# part on the sum, and the variation left around it.
part_of_moves <- function(sum, part, whole) {
  by_sum <- pseudo_inverse(whole) %*% part
  sum %*% by_sum + exact_draws(part - part %*% by_sum, nrow(sum), seed = 8)
}

# Inverse of a covariance in the directions that have some variance.
pseudo_inverse <- function(covariance) {
  parts <- eigen(covariance, symmetric = TRUE)
  real <- parts$values > 1e-10 * max(parts$values)
  vectors <- parts$vectors[, real, drop = FALSE]
  vectors %*% (t(vectors) / parts$values[real])
}

# Draws of the slopes, with the names that they have in the other fits.
slope_draws <- function(covariates, names, errors) {
  k_arms <- length(names$mu)
  out <- list()
  for (j in seq_along(covariates$names)) {
    for (k in seq_len(k_arms)) {
      name <- paste0("b_", covariates$names[j], names$suffix[k])
      out[[name]] <- covariates$slopes$slope[(j - 1) * k_arms + k] +
        errors[[min(k, length(errors))]][, j]
    }
  }
  out
}
