#' Predictions and pointwise log likelihood
#'
#' Methods for the generics of `rstantools`, so a fit works with `bayesplot`
#' and `loo`. The fit does not keep the raw data, so `log_lik()` needs it, and
#' `posterior_predict()` without `newdata` simulates as many rows per arm as the
#' data had, ordered by arm with the reference first.
#'
#' @param object An object returned by [best_fit()].
#' @param newdata A data frame with the group column, and the covariates or
#'   the exposure column when the fit has them. Required by `log_lik()`.
#'   For counts, predictions are negative binomial draws for each row, at
#'   its exposure.
#' @param ndraws Number of posterior draws to use. `NULL` uses all of them.
#' @param ... Unused.
#' @returns A matrix with one row per draw and one column per row of data.
#'   `prior_summary()` returns the priors of the fit.
#' @family fitting
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, seed = 1)
#' yrep <- posterior_predict(fit, ndraws = 50)
#' dim(yrep)
#' }
#' @name best2_fit-predictions
NULL

#' @importFrom rstantools posterior_predict
#' @export
rstantools::posterior_predict

#' @importFrom rstantools posterior_epred
#' @export
rstantools::posterior_epred

#' @importFrom rstantools log_lik
#' @export
rstantools::log_lik

#' @importFrom rstantools prior_summary
#' @export
rstantools::prior_summary

#' @rdname best2_fit-predictions
#' @export
posterior_predict.best2_fit <- function(object, newdata = NULL, ndraws = NULL,
                                        ...) {
  if (identical(object$family, "count")) {
    parts <- count_row_parameters(object, newdata, ndraws)
    return(matrix(
      stats::rnbinom(length(parts$mean), size = parts$phi, mu = parts$mean),
      nrow(parts$mean), ncol(parts$mean)
    ))
  }
  parts <- row_parameters(object, newdata, ndraws)
  n <- ncol(parts$center)
  if (identical(object$family, "binomial")) {
    # The center of each arm is its conversion rate: 0/1 outcomes.
    return(matrix(
      stats::rbinom(length(parts$center), 1, parts$center),
      nrow(parts$center), n
    ))
  }
  z <- if (all(is.infinite(parts$nu))) {
    matrix(stats::rnorm(length(parts$center)), nrow(parts$center), n)
  } else {
    draws <- stats::rt(length(parts$center), df = parts$nu)
    matrix(draws, nrow(parts$center), n)
  }
  parts$center + parts$sigma * z
}

#' @rdname best2_fit-predictions
#' @export
posterior_epred.best2_fit <- function(object, newdata = NULL, ndraws = NULL,
                                      ...) {
  if (identical(object$family, "count")) {
    return(count_row_parameters(object, newdata, ndraws)$mean)
  }
  row_parameters(object, newdata, ndraws)$center
}

#' @rdname best2_fit-predictions
#' @export
log_lik.best2_fit <- function(object, newdata, ndraws = NULL, ...) {
  if (missing(newdata) || is.null(newdata)) {
    best2_abort(
      c(
        "{.fn log_lik} needs {.arg newdata}.",
        "i" = "The fit doesn't keep the raw data. Pass the data used to fit
               it?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  y <- newdata[[object$names$outcome]]
  if (is.null(y)) {
    best2_abort(
      "{.arg newdata} must have the outcome column
       {.var {object$names$outcome}}.",
      class = "best2_error_missing_column"
    )
  }
  if (identical(object$family, "count")) {
    parts <- count_row_parameters(object, newdata, ndraws)
    y_matrix <- matrix(as.numeric(y), nrow(parts$mean), length(y),
      byrow = TRUE
    )
    return(stats::dnbinom(y_matrix,
      size = parts$phi, mu = parts$mean,
      log = TRUE
    ))
  }
  parts <- row_parameters(object, newdata, ndraws)
  y_matrix <- matrix(as.numeric(y), nrow(parts$center), length(y),
    byrow = TRUE
  )
  if (identical(object$family, "binomial")) {
    return(stats::dbinom(y_matrix, 1, parts$center, log = TRUE))
  }
  z <- (y_matrix - parts$center) / parts$sigma
  standard_log_density(z, parts$nu) - log(parts$sigma)
}

# Log density of the standard t (or normal, for infinite nu) at z, a matrix
# with one row per draw, and nu with one value per draw. Faster than dt() with
# a vector of degrees of freedom: the constants are computed once per draw.
standard_log_density <- function(z, nu) {
  if (all(is.infinite(nu))) {
    return(stats::dnorm(z, log = TRUE))
  }
  constant <- lgamma((nu + 1) / 2) - lgamma(nu / 2) - 0.5 * log(nu * pi)
  constant - (nu + 1) / 2 * log1p(z^2 / nu)
}

#' @rdname best2_fit-predictions
#' @export
prior_summary.best2_fit <- function(object, ...) {
  object$priors
}

# Center, scale and nu for each row of data and each draw. Rows of the
# matrices are draws, columns are data rows.
row_parameters <- function(object, newdata, ndraws) {
  check_fit(object)
  draws <- object$draws
  total <- posterior::ndraws(draws)
  rows <- if (is.null(ndraws)) {
    seq_len(total)
  } else {
    check_count(ndraws, "ndraws")
    round(seq(1, total, length.out = min(ndraws, total)))
  }
  arms <- object$arms
  names <- variable_names(nrow(arms))
  if (is.null(newdata)) {
    if (length(object$names$covariates) > 0) {
      best2_abort(
        "{.arg newdata} is required for a fit with covariates.",
        class = "best2_error_bad_argument"
      )
    }
    index <- rep(arms$arm, arms$n)
    x <- NULL
  } else {
    check_data_frame(newdata)
    group <- newdata[[object$names$group]]
    index <- match(as.character(group), arms$name)
    if (anyNA(index)) {
      best2_abort(
        c(
          "{.arg newdata} has arms the fit doesn't know.",
          "i" = "Known arms: {.val {arms$name}}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    x <- covariates_for(object, newdata)
  }
  size <- as.numeric(length(rows)) * length(index)
  if (size > 1e8) {
    best2_abort(
      c(
        "The prediction matrix would have {format(size, big.mark = ',')}
         cells.",
        "i" = "Use fewer draws with {.arg ndraws}, or fewer rows in
               {.arg newdata}?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  mu <- vapply(names$mu, function(v) draws[[v]][rows], numeric(length(rows)))
  sigma <- vapply(
    names$sigma, function(v) draws[[v]][rows],
    numeric(length(rows))
  )
  mu <- matrix(mu, nrow = length(rows))
  sigma <- matrix(sigma, nrow = length(rows))
  center <- mu[, index, drop = FALSE]
  if (!is.null(x)) {
    center <- center + covariate_effect(object, x, index, rows)
  }
  list(
    center = center,
    sigma = sigma[, index, drop = FALSE],
    nu = draws$nu[rows]
  )
}

covariates_for <- function(object, newdata) {
  names <- object$names$covariates
  if (length(names) == 0) {
    return(NULL)
  }
  missing <- setdiff(names, names(newdata))
  if (length(missing) > 0) {
    best2_abort(
      "{.arg newdata} lacks the covariate{?s} {.var {missing}}.",
      class = "best2_error_missing_column"
    )
  }
  x <- build_covariates(newdata, names)
  info <- object$covariates
  for (name in setdiff(info$names, colnames(x))) {
    x <- cbind(x, stats::setNames(rep(0, nrow(x)), name))
    colnames(x)[ncol(x)] <- name
  }
  x <- x[, info$names, drop = FALSE]
  sweep(x, 2, info$mean)
}

# Covariate contribution in outcome units for each draw and row.
covariate_effect <- function(object, x, index, rows) {
  info <- object$covariates
  arms <- object$arms
  if (info$method == "two_stage") {
    slopes <- matrix(
      info$slopes$slope, nrow(arms), length(info$names)
    )
    effect <- rowSums(x * slopes[index, , drop = FALSE])
    return(matrix(effect, length(rows), length(index), byrow = TRUE))
  }
  suffix <- variable_names(nrow(arms))$suffix
  out <- matrix(0, length(rows), length(index))
  for (p in seq_along(info$names)) {
    for (k in arms$arm) {
      cols <- which(index == k)
      if (length(cols) == 0) next
      b <- object$draws[[paste0("b_", info$names[p], suffix[k])]][rows]
      out[, cols] <- out[, cols] + outer(b, x[cols, p])
    }
  }
  out
}
