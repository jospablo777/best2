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
#'   For lognormal and hurdle fits, predictions are lognormal values, zero
#'   with the probability the hurdle model gives. For counts, they are
#'   negative binomial draws for each row, at its exposure. For times to an
#'   event, they are times cut at the horizon, `posterior_epred()` gives the
#'   restricted mean of each row's arm, and `log_lik()` reads `event` to tell
#'   events from censored times; all three use the up to 1,000 draws of the
#'   survival curves the fit keeps.
#' @param ndraws Number of posterior draws to use. `NULL` uses all of them.
#' @param ... Unused.
#' @returns A matrix with one row per draw and one column per row of data.
#'   `prior_summary()` returns the priors of the fit, to print or to give to
#'   [best_fit()] again.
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
  if (means_only(object)) {
    best2_abort(
      c(
        "This fit compares means; its normal model doesn't describe single
         values, so it can't predict them.",
        "i" = "{.fn posterior_epred} gives the mean of each row's arm."
      ),
      class = "best2_error_unsupported"
    )
  }
  if (identical(object$family, "survival")) {
    return(survival_predict(object, newdata, ndraws))
  }
  if (isTRUE(object$family %in% c("lognormal", "hurdle"))) {
    parts <- skewed_row_parameters(object, newdata, ndraws)
    size <- length(parts$log_mean)
    positive <- stats::rlnorm(size, parts$log_mean, parts$log_sigma)
    return(matrix(
      positive * stats::rbinom(size, 1, parts$rate),
      nrow(parts$log_mean), ncol(parts$log_mean)
    ))
  }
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
  if (isTRUE(object$family %in% c("lognormal", "hurdle"))) {
    parts <- skewed_row_parameters(object, newdata, ndraws)
    return(parts$rate * exp(parts$log_mean + parts$log_sigma^2 / 2))
  }
  if (identical(object$family, "survival")) {
    parts <- survival_rows(object, newdata, ndraws)
    rmst <- vapply(seq_along(parts$steps), function(k) {
      survival_summaries(parts$steps[[k]], object$curve, k)$rmst
    }, numeric(length(parts$rows)))
    rmst <- matrix(rmst, nrow = length(parts$rows))
    return(rmst[, parts$index, drop = FALSE])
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
  newdata <- fit_data(object, newdata)
  if (identical(object$family, "survival")) {
    return(survival_log_lik(object, newdata, ndraws))
  }
  y <- newdata[[object$names$outcome]]
  if (is.null(y)) {
    best2_abort(
      "{.arg newdata} must have the outcome column
       {.var {object$names$outcome}}.",
      class = "best2_error_missing_column"
    )
  }
  if (isTRUE(object$family %in% c("lognormal", "hurdle"))) {
    parts <- skewed_row_parameters(object, newdata, ndraws)
    y_matrix <- matrix(as.numeric(y), nrow(parts$log_mean), length(y),
      byrow = TRUE
    )
    density <- log(parts$rate) +
      stats::dlnorm(y_matrix, parts$log_mean, parts$log_sigma, log = TRUE)
    zero <- y_matrix == 0
    density[zero] <- log1p(-parts$rate[zero])
    return(density)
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
  priors <- object$priors
  # best_priors() knows neither the family nor the scale of the data, which say
  # what a prior is about and how wide it is.
  attr(priors, "text") <- report_priors(object, cite = function(key) NULL)
  attr(priors, "hint") <- c(
    prior_chart_hint(object),
    # The survival model has no prior to choose.
    if (!identical(object$family, "survival")) {
      "best_prior_guide() has other choices."
    }
  )
  class(priors) <- c("best2_fit_priors", "best2_priors")
  priors
}

#' @export
print.best2_fit_priors <- function(x, ...) {
  own <- !is.null(x$effect) || !is.null(x$center)
  cat(ui_strong(if (own) {
    "Priors of the fit, your own"
  } else {
    paste0("Priors of the fit: ", x$preset)
  }), "\n", sep = "")
  for (text in attr(x, "text")) cat_wrapped(text)
  for (hint in attr(x, "hint")) cat_wrapped(ui_muted(hint))
  invisible(x)
}

# The draws to use, the arm of each row and its centred covariates, for the
# predictions of every family. `total` is the number of draws to choose from.
prediction_rows <- function(object, newdata, ndraws,
                            total = posterior::ndraws(object$draws),
                            call = rlang::caller_env(2)) {
  check_fit(object, call = call)
  rows <- if (is.null(ndraws)) {
    seq_len(total)
  } else {
    check_count(ndraws, "ndraws")
    round(seq(1, total, length.out = min(ndraws, total)))
  }
  arms <- object$arms
  needed <- c(object$names$covariates, object$names$exposure)
  if (is.null(newdata)) {
    if (length(needed) > 0) {
      best2_abort(
        "{.arg newdata} is required for a fit with covariates or exposure.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
    index <- rep(arms$arm, arms$n)
    x <- NULL
  } else {
    check_data_frame(newdata)
    newdata <- fit_data(object, newdata)
    group <- object$names$group
    if (!is.null(group) && !group %in% names(newdata)) {
      best2_abort(
        "{.arg newdata} lacks the column {.var {group}} with the arms.",
        class = "best2_error_missing_column",
        call = call
      )
    }
    # One group has no column of arms: every row belongs to it.
    index <- if (is.null(group)) {
      rep(1L, nrow(newdata))
    } else {
      match(as.character(newdata[[group]]), arms$name)
    }
    if (anyNA(index)) {
      best2_abort(
        c(
          "{.arg newdata} has arms the fit doesn't know.",
          "i" = "Known arms: {.val {arms$name}}."
        ),
        class = "best2_error_bad_argument",
        call = call
      )
    }
    x <- covariates_for(object, newdata)
  }
  size <- as.numeric(length(rows)) * length(index)
  if (size > 1e8) {
    best2_abort(
      c(
        "The prediction matrix would have {count_text(size)}
         cells.",
        "i" = "Use fewer draws with {.arg ndraws}, or fewer rows in
               {.arg newdata}?"
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  list(rows = rows, index = index, x = x)
}

# Draws of one parameter for each row of data: a matrix with one row per
# draw and one column per data row.
row_draws <- function(object, variables, rows, index) {
  values <- vapply(
    variables, function(v) object$draws[[v]][rows], numeric(length(rows))
  )
  matrix(values, nrow = length(rows))[, index, drop = FALSE]
}

# Center, scale and nu for each row of data and each draw. Rows of the
# matrices are draws, columns are data rows.
row_parameters <- function(object, newdata, ndraws) {
  at <- prediction_rows(object, newdata, ndraws)
  names <- variable_names(nrow(object$arms))
  center <- row_draws(object, names$mu, at$rows, at$index)
  if (!is.null(at$x)) {
    center <- center + covariate_effect(object, at$x, at$index, at$rows)
  }
  list(
    center = center,
    sigma = row_draws(object, names$sigma, at$rows, at$index),
    nu = object$draws$nu[at$rows]
  )
}

# Lognormal and hurdle fits: center and scale of the log of the positive
# values, and the share of positive values (1 for the lognormal family).
skewed_row_parameters <- function(object, newdata, ndraws) {
  at <- prediction_rows(object, newdata, ndraws)
  suffix <- variable_names(nrow(object$arms))$suffix
  column <- function(prefix) {
    row_draws(object, paste0(prefix, suffix), at$rows, at$index)
  }
  log_mean <- column("log_mu")
  if (!is.null(at$x)) {
    log_mean <- log_mean + covariate_effect(object, at$x, at$index, at$rows)
  }
  rate <- if (identical(object$family, "hurdle")) {
    column("rate")
  } else {
    array(1, dim(log_mean))
  }
  list(log_mean = log_mean, log_sigma = column("log_sigma"), rate = rate)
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
  info <- object$covariates
  x <- build_covariates(newdata, names, info)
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
  # The centers of the draws are at the population means of the covariates, and
  # `x` is centered at the sample ones.
  moved <- center_moves(object, rows)
  out <- -moved[, index, drop = FALSE]
  for (k in arms$arm) {
    cols <- which(index == k)
    if (length(cols) == 0) next
    out[, cols] <- out[, cols] +
      arm_slopes(object, k, rows) %*% t(x[cols, , drop = FALSE])
  }
  out
}

# Draws of the slopes of arm `k`, one column per covariate. Fits of many rows
# saved by versions before 0.3.2 have the estimates only.
arm_slopes <- function(fit, k, rows = seq_len(posterior::ndraws(fit$draws))) {
  suffix <- variable_names(nrow(fit$arms))$suffix[k]
  columns <- paste0("b_", fit$covariates$names, suffix)
  slopes <- if (all(columns %in% names(fit$draws))) {
    vapply(columns, function(b) fit$draws[[b]][rows], numeric(length(rows)))
  } else {
    rep(covariate_slopes(fit)[k, ], each = length(rows))
  }
  matrix(slopes, length(rows))
}

# How far the draws in `rows` moved the center of each arm from the sample means
# of the covariates to those of the population. With the default priors the fit
# keeps the moves of the covariates (`shift`), and with a prior chosen by the
# user, those of the centers (`moved`).
center_moves <- function(fit, rows = seq_len(posterior::ndraws(fit$draws))) {
  info <- fit$covariates
  if (!is.null(info$moved)) {
    return(info$moved[rows, , drop = FALSE])
  }
  k_arms <- nrow(fit$arms)
  if (is.null(info$shift)) {
    return(matrix(0, length(rows), k_arms))
  }
  shift <- info$shift[rows, , drop = FALSE]
  moves <- vapply(seq_len(k_arms), function(k) {
    rowSums(arm_slopes(fit, k, rows) * shift)
  }, numeric(length(rows)))
  matrix(moves, length(rows))
}
