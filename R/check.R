#' Check a fit
#'
#' Runs the checks that tell whether the fit can be trusted and whether the
#' model describes the data. Each check reports a status (`"ok"`, `"warning"`
#' or `"skipped"`) and one sentence.
#'
#' * **Convergence.** R-hat below 1.01 and bulk and tail effective sample
#'   sizes of at least 400 for every parameter (Vehtari et al., 2021), and no
#'   divergent transitions.
#' * **Centers and means.** The model estimates the center of each arm. In
#'   skewed data the difference in centers is not the difference in means. The
#'   check flags a gap between the two beyond the uncertainty of both (99%).
#' * **Sample ratio.** With `allocation` in [best_fit()], a chi-square test of
#'   the arm sizes against the planned shares (Larsen et al., 2024).
#' * **Predictive statistics.** Skewness and the 5% and 95% quantiles of each
#'   arm, and for data with a point mass the share of the most common value,
#'   compared with their distribution in data simulated from the posterior.
#'   The t model does not fit these features directly, so they can reveal what
#'   it misses (Gabry et al., 2019).
#' * **Prior sensitivity.** Power-scaling of the prior and likelihood, with
#'   `priorsense` (Kallioinen et al., 2024). With the default prior, a result
#'   that depends on it is a warning. With a prior of your own it is something
#'   to confirm, since it was given to have a say.
#' * **Prior and data.** With a prior of your own on the effect, how often an
#'   estimate would fall as far from the middle of that prior as yours did, if
#'   the prior were right (Box, 1980). Below 1% the two contradict each other
#'   and their compromise describes neither.
#' * **Frequentist agreement.** The posterior median and HDI of each
#'   difference against the matching classical estimate and confidence
#'   interval from [best_frequentist()]: Yuen's trimmed means for the t
#'   model (on the CUPED-adjusted outcome with covariates), Welch's means for
#'   the lognormal
#'   and hurdle families and two proportions for conversions. With weak
#'   priors and a model that fits, the two stay within 1 standard error of
#'   the classical estimate and the interval widths within a factor of 1.5;
#'   in the package's simulations (validation/frequentist-agreement.R) 99% of
#'   fits stayed within 0.71 standard errors, and 99% had widths 0.76 to 1.45
#'   times the classical ones. A larger gap points to a prior that dominates,
#'   a model that misses the data, or a sampler problem. Needs `data`, except
#'   for conversions.
#' * With `data`: **influence** of single rows by Pareto-smoothed
#'   leave-one-out (`loo`, up to 5,000 rows per arm; Vehtari et al., 2017,
#'   2024), the **empirical
#'   superiority** with ties counted half (Vargha & Delaney, 2000), and the
#'   **balance** of covariates between arms.
#' * **Adjustment.** With covariates, whether the adjusted estimate lies inside
#'   the interval without them. Adjustment should make the interval narrower
#'   and not tell another story (Eppo, 2026, gives the same advice). Draw
#'   `autoplot(fit, type = "adjustment")` to see which covariate moved it.
#'
#' Without `data`, the predictive statistics use the up to 500 values per arm
#' stored in the fit.
#'
#' @section Formulas:
#' Write \eqn{\Delta}{Delta} for the difference and \eqn{\bar y_k}{ybar_k},
#' \eqn{s_k^2}{s_k^2} and \eqn{n_k} for the mean, variance and size of arm
#' \eqn{k}.
#'
#' Centers and means: with \eqn{\tilde\Delta}{med} the posterior median of
#' the difference in centers and \eqn{\bar y_2 - \bar y_1}{ybar_2 - ybar_1}
#' the difference in raw means, the check warns when
#' \deqn{|(\bar y_2 - \bar y_1) - \tilde\Delta| > z_{0.995}
#'   \sqrt{\mathrm{Var}(\Delta \mid y) + s_1^2/n_1 + s_2^2/n_2}.}{
#'   |ybar_2 - ybar_1 - med| > z_0.995 sqrt(Var(Delta | y) + s_1^2/n_1 +
#'   s_2^2/n_2).}
#'
#' Sample ratio: with planned shares \eqn{\pi_k}{pi_k} and \eqn{N = \sum_k
#' n_k}{N = sum of n_k}, Pearson's statistic \eqn{\sum_k (n_k - N\pi_k)^2 /
#' (N\pi_k)}{sum_k (n_k - N pi_k)^2 / (N pi_k)} on \eqn{K - 1} degrees of
#' freedom, with a warning below p = 0.001.
#'
#' Predictive statistics: for a statistic \eqn{T} and 200 data sets
#' \eqn{y^{\mathrm{rep}}}{y_rep} simulated from posterior draws, \eqn{p =
#' P(T(y^{\mathrm{rep}}) \ge T(y))}{p = P(T(y_rep) >= T(y))}; a warning
#' when it, or the probability of a value as small or smaller, is below 0.01
#' (Gabry et al., 2019).
#'
#' Frequentist agreement: with \eqn{\hat\Delta_F}{est_F}, \eqn{SE_F} and
#' width \eqn{W_F} the classical estimate, standard error and interval
#' width, and \eqn{W_B} the HDI width,
#' \deqn{\mathrm{gap} = \frac{\tilde\Delta - \hat\Delta_F}{SE_F}, \qquad
#'   \mathrm{ratio} = \frac{W_B}{W_F},}{gap = (med - est_F) / SE_F,
#'   ratio = W_B / W_F,}
#' with a warning when \eqn{|\mathrm{gap}| > 1}{|gap| > 1} or the ratio is
#' outside \eqn{[1/1.5, 1.5]}.
#'
#' Empirical superiority: \eqn{A = P(Y_2 > Y_1) + \frac{1}{2} P(Y_2 =
#' Y_1)}{A = P(Y_2 > Y_1) + P(Y_2 = Y_1) / 2} over all pairs of rows from
#' the two arms (Vargha & Delaney, 2000), against the same number in 200
#' simulated data sets of up to 2,000 rows per arm, with the limits of the
#' predictive statistics.
#'
#' @param fit An object returned by [best_fit()].
#' @param data The data used to fit, for the checks that need every row.
#' @returns A tibble of class `best2_check` with columns `check`, `arm`,
#'   `status`, `value` and `detail`.
#' @references
#' Box, G. E. P. (1980). Sampling and Bayes' inference in scientific modelling
#' and robustness. *Journal of the Royal Statistical Society: Series A,
#' 143*(4), 383-430. \doi{10.2307/2982063}
#'
#' Eppo. (2026). *CUPED++*. Eppo documentation. Retrieved December 19, 2026,
#' from <https://docs.geteppo.com/statistics/cuped/>
#'
#' Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A. (2019).
#' Visualization in Bayesian workflow. *Journal of the Royal Statistical
#' Society: Series A, 182*(2), 389-402. \doi{10.1111/rssa.12378}
#'
#' Kallioinen, N., Paananen, T., `r "B\u00fcrkner"`, P.-C., & Vehtari, A.
#' (2024).
#' Detecting and diagnosing prior and likelihood sensitivity with
#' power-scaling. *Statistics and Computing, 34*, 57.
#' \doi{10.1007/s11222-023-10366-5}
#'
#' Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., & Stevens,
#' N. T. (2024). Statistical challenges in online controlled experiments: A
#' review of A/B testing methodology. *The American Statistician, 78*(2),
#' 135-149. \doi{10.1080/00031305.2023.2257237}
#'
#' Vargha, A., & Delaney, H. D. (2000). A critique and improvement of the CL
#' common language effect size statistics of McGraw and Wong. *Journal of
#' Educational and Behavioral Statistics, 25*(2), 101-132.
#' \doi{10.3102/10769986025002101}
#'
#' Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., &
#' `r "B\u00fcrkner"`, P.-C. (2021). Rank-normalization, folding, and
#' localization: An improved R-hat for assessing convergence of MCMC (with
#' discussion). *Bayesian Analysis, 16*(2), 667-718. \doi{10.1214/20-BA1221}
#'
#' Vehtari, A., Gelman, A., & Gabry, J. (2017). Practical Bayesian model
#' evaluation using leave-one-out cross-validation and WAIC. *Statistics and
#' Computing, 27*(5), 1413-1432. \doi{10.1007/s11222-016-9696-4}
#'
#' Vehtari, A., Simpson, D., Gelman, A., Yao, Y., & Gabry, J. (2024). Pareto
#' smoothed importance sampling. *Journal of Machine Learning Research,
#' 25*(72), 1-58.
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm, rope = 0.25, seed = 1)
#' best_check(fit)
#' best_check(fit, data = checkout)
#' }
best_check <- function(fit, data = NULL) {
  check_fit(fit)
  if (!is.null(data)) {
    check_fit_data(fit, data)
    data <- fit_data(fit, data)
  }
  derived <- c("binomial", "lognormal", "hurdle", "count", "survival")
  if ((fit$family %||% "student") %in% derived) {
    # Convergence, assignment and prior; counts add the shape checks their
    # intervals rest on.
    rows <- list(
      check_convergence(fit),
      check_sample_ratio(fit),
      check_lognormal_mean(fit),
      if (identical(fit$family, "count")) check_count_shape(fit),
      if (identical(fit$family, "survival")) check_censoring(fit),
      check_prior_sensitivity(fit),
      check_prior_conflict(fit),
      check_frequentist(fit, data)
    )
    out <- dplyr::bind_rows(rows)
    class(out) <- c("best2_check", class(out))
    return(out)
  }
  rows <- list(
    check_convergence(fit),
    check_centers(fit, data),
    check_sample_ratio(fit),
    if (means_only(fit)) check_mean_skewness(fit),
    check_predictive(fit, data),
    check_prior_sensitivity(fit),
    check_prior_conflict(fit),
    check_adjustment(fit),
    check_frequentist(fit, data)
  )
  if (!is.null(data)) {
    rows <- c(rows, list(
      check_influence(fit, data),
      check_superiority(fit, data),
      check_balance(fit, data)
    ))
  }
  out <- dplyr::bind_rows(rows)
  class(out) <- c("best2_check", class(out))
  out
}

check_row <- function(check, status, detail, value = NA_real_,
                      arm = NA_character_) {
  tibble::tibble(
    check = check, arm = arm, status = status, value = value,
    detail = detail
  )
}

#' @export
print.best2_check <- function(x, ...) {
  if (!all(c("status", "detail") %in% names(x))) {
    return(NextMethod())
  }
  # The details are wrapped after the mark and its word.
  for (i in seq_len(nrow(x))) {
    mark <- paste0(ui_status(x$status[i]), " ")
    width <- max(40, cli::console_width() - cli::ansi_nchar(mark))
    lines <- cli::ansi_strwrap(x$detail[i], width = width)
    rest <- strrep(" ", cli::ansi_nchar(mark))
    cat(paste0(c(mark, rep(rest, length(lines) - 1)), lines), sep = "\n")
  }
  n_warn <- sum(x$status == "warning")
  cat("\n", if (n_warn == 0) {
    ui_good(paste(cli::symbol$tick, "No problems found."))
  } else if (n_warn == 1) {
    ui_warn("! 1 check needs attention.")
  } else {
    ui_warn(paste0("! ", n_warn, " checks need attention."))
  }, "\n", sep = "")
  invisible(x)
}

# Shape of the outcome behind the means ----------------------------------------

check_lognormal_mean <- function(fit) {
  test <- fit$mean_test
  if (is.null(test)) {
    return(NULL)
  }
  rows <- lapply(seq_len(nrow(test)), function(k) {
    one <- test[k, ]
    bad <- nrow(wrong_lognormal_means(one)) > 0
    check_row(
      "lognormal_mean", if (bad) "warning" else "ok",
      paste0(
        "Lognormal mean of ", one$arm, ": ", signif(one$model, 3),
        " in the model, ", signif(one$mean, 3), " in the data (p = ",
        signif(one$p, 2), ").",
        if (bad) {
          paste(
            " The shape doesn't fit, so the difference in means can be",
            "wrong; refit with family = \"mean\"."
          )
        } else {
          ""
        }
      ),
      value = one$ratio, arm = one$arm
    )
  })
  dplyr::bind_rows(rows)
}

check_mean_skewness <- function(fit) {
  skewness <- fit$mean_skewness
  if (length(skewness) == 0 || anyNA(skewness)) {
    return(NULL)
  }
  worst <- skewness[which.max(abs(skewness))]
  bad <- abs(worst) > mean_skewness_limit
  check_row(
    "mean_skewness", if (bad) "warning" else "ok",
    paste0(
      "Skewness of the difference in means: ", sprintf("%.2f", worst),
      if (bad) {
        paste0(
          ", above ", mean_skewness_limit, ". The small arm is too small for ",
          "values with so long a tail; its mean looks too low too often."
        )
      } else {
        ", small enough for a normal approximation."
      }
    ),
    value = worst
  )
}

# Convergence ------------------------------------------------------------------

check_convergence <- function(fit) {
  d <- fit$diagnostics
  table <- d$table
  converged <- isTRUE(d$converged)
  detail <- if (converged) {
    paste0(
      "Sampler converged: R-hat at most ", round(max(table$rhat), 3),
      ", smallest effective sample size ",
      round(min(table$ess_bulk, table$ess_tail)), "."
    )
  } else {
    paste0(
      "Sampler did not converge for ",
      paste(d$failed$variable, collapse = ", "), ". ",
      refit_advice(fit, mark = ""), "."
    )
  }
  rows <- list(check_row(
    "convergence", if (converged) "ok" else "warning",
    detail, max(table$rhat)
  ))
  if (isTRUE(d$divergences > 0)) {
    rows[[2]] <- check_row(
      "divergences", "warning",
      paste0(
        d$divergences, " divergent ", plural(d$divergences, "transition"),
        ". ", refit_advice(fit, "divergences", mark = ""), "."
      ),
      d$divergences
    )
  }
  dplyr::bind_rows(rows)
}

# Centers and means ------------------------------------------------------------

# The raw mean and variance of each arm are exact from the weighted points:
# the variance adds the sums of squares within the points.
arm_moments <- function(fit) {
  points <- fit$points
  out <- lapply(fit$arms$name, function(a) {
    p <- points[points$arm == a, ]
    n <- sum(p$weight)
    mean <- sum(p$weight * p$value) / n
    variance <- (sum(p$weight * (p$value - mean)^2) + sum(p$ss)) / (n - 1)
    c(mean = mean, variance = variance, n = n)
  })
  do.call(rbind, out)
}

# Difference of the raw means next to the difference of the centers. The raw
# means are noisy under heavy tails, so the gap is judged against the
# uncertainty of both estimates.
mean_gap <- function(fit, contrast,
                     difference = contrast_draws(fit, contrast)$difference) {
  moments <- arm_moments(fit)[c(1, contrast + 1), ]
  raw <- moments[[2, "mean"]] - moments[[1, "mean"]]
  center <- stats::median(difference)
  se <- sqrt(
    stats::var(difference) + sum(moments[, "variance"] / moments[, "n"])
  )
  list(
    raw = raw, center = center,
    outside = abs(raw - center) > stats::qnorm(0.995) * se
  )
}

check_centers <- function(fit, data) {
  if (nrow(fit$arms) == 1 || length(fit$names$covariates) > 0) {
    return(check_row(
      "centers_and_means", "skipped",
      paste(
        "Centers and means: compared only for two or more arms without",
        "covariates."
      )
    ))
  }
  rows <- lapply(seq_len(nrow(fit$contrasts)), function(k) {
    difference <- contrast_draws(fit, k)$difference
    limits <- stats::quantile(difference, c(0.005, 0.995), names = FALSE)
    gap <- mean_gap(fit, k, difference)
    raw <- gap$raw
    center <- gap$center
    outside <- gap$outside
    label <- contrast_labels(fit)[k]
    digits <- choose_digits(difference, limits)
    detail <- paste0(
      "Centers and means (", label, "): difference in centers ",
      format_number(center, digits),
      ", difference in raw means ", format_number(raw, digits), ".",
      if (outside) {
        paste(
          " They disagree: the outcome is skewed, so the center is not the",
          "mean. For means use family = \"mean\"; see",
          "vignette(\"skewed-outcomes\")."
        )
      } else {
        ""
      }
    )
    if (outside) {
      best2_warn(
        c(
          "The centers differ by {format_number(center, digits)} and the
           means by {format_number(raw, digits)}.",
          "i" = "{.var {fit$names$outcome}} is skewed, so the difference in
                 centers is not the difference in means.",
          "i" = "For the means use {.code family = \"mean\"}; see
                 {.code vignette(\"skewed-outcomes\")}."
        ),
        class = "best2_warning_skew"
      )
    }
    check_row(
      "centers_and_means", if (outside) "warning" else "ok", detail,
      raw, label
    )
  })
  dplyr::bind_rows(rows)
}

# Sample ratio -----------------------------------------------------------------

check_sample_ratio <- function(fit) {
  if (is.null(fit$allocation)) {
    return(check_row(
      "sample_ratio", "skipped",
      paste(
        "Sample ratio: not checked; give allocation to best_fit() to check",
        "the assignment."
      )
    ))
  }
  p <- fit$srm_p
  bad <- p < defaults$srm_p
  check_row(
    "sample_ratio", if (bad) "warning" else "ok",
    paste0(
      "Sample ratio: arm sizes ",
      if (bad) "don't match" else "match",
      " the planned allocation (p = ", signif(p, 2), ").",
      if (bad) " A broken assignment can bias every estimate." else ""
    ),
    p
  )
}

# Predictive statistics --------------------------------------------------------

skewness <- function(x) {
  m <- mean(x)
  s <- sqrt(mean((x - m)^2))
  if (s == 0) 0 else mean((x - m)^3) / s^3
}

# The step of the grid the values lie on (1 for whole numbers, 0.1 for one
# decimal), or NA when they lie on none of up to three decimals.
data_grid <- function(y) {
  for (d in 0:3) {
    scaled <- y * 10^d
    if (all(abs(scaled - round(scaled)) < 1e-8)) {
      return(10^-d)
    }
  }
  NA_real_
}

top_share <- function(x) {
  distinct <- unique(x)
  max(tabulate(match(x, distinct), nbins = length(distinct))) / length(x)
}

predictive_statistics <- list(
  skewness = list(label = "skewness", f = skewness),
  q05 = list(
    label = "5% quantile",
    f = function(x) stats::quantile(x, 0.05, names = FALSE)
  ),
  q95 = list(
    label = "95% quantile",
    f = function(x) stats::quantile(x, 0.95, names = FALSE)
  ),
  top_share = list(label = "share of the most common value", f = top_share)
)

check_predictive <- function(fit, data, n_replications = 200,
                             max_rows = 2000) {
  arms <- fit$arms
  observed <- observed_values(fit, data)
  if (is.null(observed)) {
    return(check_row(
      "predictive", "skipped",
      "Predictive statistics: no data stored; pass data."
    ))
  }
  if (means_only(fit)) {
    return(check_row(
      "predictive", "skipped",
      paste(
        "Predictive statistics: this fit compares means with a normal model,",
        "which doesn't describe single values."
      )
    ))
  }
  adjusted <- if (length(fit$names$covariates) > 0) " after adjustment" else ""
  draws <- fit$draws
  rows_draws <- round(seq(1, posterior::ndraws(draws),
    length.out = n_replications
  ))
  out <- list()
  for (k in seq_len(nrow(arms))) {
    y <- observed$value[observed$arm == arms$name[k]]
    if (length(y) > max_rows) {
      y <- with_package_seed(3, sample(y, max_rows))
    }
    grid <- data_grid(y)
    statistics <- predictive_statistics
    # The share of the most common value checks for a point mass, so it runs
    # only on data with one (Saeilynoja et al., 2025, p. 10) and flags only a
    # mass the model can't produce.
    if (is.na(grid) || top_share(y) < defaults$point_mass_share) {
      statistics$top_share <- NULL
    }
    replicated <- with_package_seed(4, {
      replicate_arm(fit, k, rows_draws, length(y), grid)
    })
    for (stat in names(statistics)) {
      f <- statistics[[stat]]$f
      t_obs <- f(y)
      t_rep <- vapply(replicated, f, numeric(1))
      # Ties count on both sides: in data on a grid every simulated set can
      # give the same value as the sample.
      p <- mean(t_rep >= t_obs)
      low <- mean(t_rep <= t_obs)
      extreme <- p < 0.01 || (low < 0.01 && stat != "top_share")
      out[[length(out) + 1]] <- check_row(
        paste0("predictive_", stat),
        if (extreme) "warning" else "ok",
        paste0(
          "Predictive ", statistics[[stat]]$label, " of ",
          arms$name[k], adjusted, ": observed ", signif(t_obs, 3), ", ",
          format_share(p), " of simulated data sets are as large or larger.",
          if (extreme) " The model does not reproduce it." else ""
        ),
        p, arms$name[k]
      )
    }
  }
  dplyr::bind_rows(out)
}

# One simulated sample of an arm for each of the draws in `rows`, on the grid of
# the data. For the t and normal models.
replicate_arm <- function(fit, k, rows, n, grid = NA_real_) {
  mu <- sample_centers(fit, k)[rows]
  sigma <- fit$draws[[variable_names(nrow(fit$arms))$sigma[k]]][rows]
  nu <- fit$draws$nu[rows]
  lapply(seq_along(rows), function(i) {
    noise <- if (is.infinite(nu[i])) stats::rnorm(n) else stats::rt(n, nu[i])
    draw <- mu[i] + sigma[i] * noise
    if (is.na(grid)) draw else round(draw / grid) * grid
  })
}

# The data the model describes, per arm: the outcome, or the outcome adjusted
# to the average covariates. Without `data`, the sample the fit keeps.
observed_values <- function(fit, data) {
  if (!is.null(data)) {
    if (length(fit$names$covariates) > 0) {
      return(adjusted_values(fit, data))
    }
    if (nrow(fit$arms) == 1) {
      return(tibble::tibble(
        arm = fit$arms$name,
        value = data[[fit$names$outcome]]
      ))
    }
    return(tibble::tibble(
      arm = as.character(data[[fit$names$group]]),
      value = data[[fit$names$outcome]]
    ))
  }
  fit$sample
}

# Prior sensitivity ------------------------------------------------------------

check_prior_sensitivity <- function(fit) {
  if (!requireNamespace("priorsense", quietly = TRUE)) {
    return(check_row(
      "prior_sensitivity", "skipped",
      "Prior sensitivity: install priorsense to check it."
    ))
  }
  table <- powerscale_table(fit)
  if (is.null(table)) {
    return(check_row(
      "prior_sensitivity", "skipped",
      "Prior sensitivity: the power-scaling estimate failed."
    ))
  }
  sensitive <- table$prior >= 0.05
  primary <- table$variable %in% fit$contrasts$variable
  ancillary <- table$variable[sensitive & !primary]
  flagged <- table$variable[sensitive & primary]
  # An informative prior is there to move the result. That is for the user to
  # defend, and check_prior_conflict() says if the data contradict it.
  own <- !is.null(fit$priors$effect)
  difference <- table[primary, ]
  detail <- if (length(flagged) > 0) {
    paste0(
      "Prior sensitivity: the result depends on the prior for ",
      paste(parameter_text(fit, flagged), collapse = ", "), " (",
      paste(unique(table$diagnosis[sensitive & primary]), collapse = "; "),
      "). ",
      if (own) "The prior is yours: say where it comes from. ",
      "See best_sensitivity()."
    )
  } else if (length(ancillary) > 0) {
    paste0(
      "Prior sensitivity: the data dominate the prior for the difference; ",
      "the prior matters for ",
      paste(parameter_text(fit, ancillary), collapse = ", "), ", which ",
      if (length(ancillary) == 1) "is" else "are", " ancillary."
    )
  } else {
    "Prior sensitivity: the data dominate the prior for every parameter."
  }
  check_row(
    "prior_sensitivity",
    if (length(flagged) == 0) "ok" else if (own) "confirm" else "warning",
    detail, max(difference$prior, na.rm = TRUE)
  )
}

# Weight that a mixture prior keeps on its informative part. The posterior
# probability of the informative component is the posterior mean of
# w f1(d) / (w f1(d) + (1 - w) f2(d)) over the draws of the difference d. A
# large drop from the prior weight means the data disagree with the source
# of the prior (Schmidli et al., 2014).
mixture_weights <- function(fit) {
  effect <- fit$priors$effect
  if (is.null(effect) || effect$dist != "mixture") {
    return(NULL)
  }
  prior <- fit_effect_prior(fit)
  d <- contrast_draws(fit, 1)$difference
  first <- prior$weight * prior_density(prior$components[[1]], d)
  second <- (1 - prior$weight) * prior_density(prior$components[[2]], d)
  c(prior = prior$weight, posterior = mean(first / (first + second)))
}

# Do the data contradict the prior that the user gave? See R/prior-conflict.R.
# A mixture prior gives way by itself, and says so with its weights.
check_prior_conflict <- function(fit) {
  weights <- mixture_weights(fit)
  conflict <- prior_conflict(fit)
  if (!is.null(conflict)) {
    p <- conflict$p
    wrong <- p < defaults$prior_conflict_p
    return(check_row(
      "prior_conflict", if (wrong) "warning" else "ok",
      paste0(
        "Prior and data: an estimate this far from your prior has ",
        "probability ", prior_conflict_text(p), " if the prior is right.",
        if (wrong) {
          paste(
            " One of the two is wrong, and the result is a compromise",
            "between them. Find out which one, and report the fit with the",
            "default prior too."
          )
        }
      ),
      p
    ))
  }
  if (is.null(weights)) {
    return(NULL)
  }
  conflict <- weights[["posterior"]] < weights[["prior"]] / 2
  check_row(
    "prior_conflict", if (conflict) "warning" else "ok",
    paste0(
      "Prior and data: the informative part of the prior had weight ",
      format_percent(weights[["prior"]]), " and keeps ",
      format_percent(weights[["posterior"]]), " after the data.",
      if (conflict) {
        paste(
          " The data disagree with the source of the prior; the default",
          "part now carries the estimate. Report both."
        )
      } else {
        " The data agree with the source of the prior."
      }
    ),
    weights[["posterior"]]
  )
}

# Censoring before the horizon in each arm. Censoring must be unrelated to
# the outcome. The share censored differs between arms whenever survival
# does (an arm whose units stay longer has more of them still waiting), so
# the arms are compared by their censoring hazards instead: within each
# piece of the window, the pooled censoring rate times an arm's time at risk
# gives its expected censorings, and sum (O - E)^2 / E across arms is
# chi-square with arms - 1 degrees of freedom. Flagged at the sample ratio
# level (defaults$srm_p).
check_censoring <- function(fit) {
  arms <- fit$arms
  pieces <- fit$pieces
  share <- arms$censored / arms$n
  rate <- colSums(pieces$censored) / pmax(colSums(pieces$exposure), 1e-12)
  observed <- rowSums(pieces$censored)
  expected <- drop(pieces$exposure %*% rate)
  p <- if (sum(observed) == 0 || any(expected <= 0)) {
    1
  } else {
    stats::pchisq(sum((observed - expected)^2 / expected), nrow(arms) - 1,
      lower.tail = FALSE
    )
  }
  bad <- p < defaults$srm_p
  check_row(
    "censoring", if (bad) "warning" else "ok",
    paste0(
      "Censored before the horizon: ",
      paste0(arms$name, " ", format_share(share), collapse = ", "),
      "; censoring hazards compared piece by piece (",
      format_p(p, "chi-square p"), ").",
      if (bad) {
        paste(
          " The arms lose units to censoring at different rates; if the",
          "reason is tied to the outcome, the comparison is biased."
        )
      } else {
        ""
      }
    ),
    p
  )
}

# Dispersion and zeros of each arm of a count fit against the negative
# binomial (count_shape()).
check_count_shape <- function(fit) {
  shape <- count_shape(fit)
  if (is.null(shape)) {
    return(check_row(
      "count_shape", "skipped",
      "Count shape: not checked for fits with exposure."
    ))
  }
  rows <- lapply(seq_len(nrow(shape)), function(k) {
    s <- shape[k, ]
    dispersion <- s$dispersion_p < 0.005 || s$dispersion_p > 0.995
    zeros_p <- min(s$zeros_p, s$zeros_low_p)
    zeros <- zeros_p < 0.005
    dplyr::bind_rows(
      check_row(
        "count_dispersion", if (dispersion) "warning" else "ok",
        paste0(
          "Dispersion (", s$arm, "): observed SD is ",
          sprintf("%.2f", s$sd_ratio), " times the model's (predictive ",
          format_p(s$dispersion_p, "p"), ").",
          if (dispersion) {
            paste(
              " The interval rests on the model's variance; see",
              "best_frequentist()."
            )
          } else {
            ""
          }
        ),
        s$dispersion_p,
        arm = s$arm
      ),
      check_row(
        "count_zeros", if (zeros) "warning" else "ok",
        paste0(
          "Zeros (", s$arm, "): ", format_share(s$zeros_observed),
          " observed, ", format_percent(s$zeros_expected), " predicted",
          " (predictive ", format_p(zeros_p, "p"), ")."
        ),
        zeros_p,
        arm = s$arm
      )
    )
  })
  dplyr::bind_rows(rows)
}

# Data-based checks ------------------------------------------------------------

check_influence <- function(fit, data) {
  if (!requireNamespace("loo", quietly = TRUE)) {
    return(check_row(
      "influence", "skipped",
      "Influence: install loo to check it."
    ))
  }
  if (any(fit$arms$n > 5000)) {
    best2_inform(
      c(
        "Skipped the influence check: an arm has more than 5,000 rows.",
        "i" = "Run {.code loo::loo(log_lik(fit, data))} on a sample of rows?"
      ),
      class = "best2_message_loo_skipped"
    )
    return(check_row(
      "influence", "skipped",
      "Influence: skipped above 5,000 rows per arm."
    ))
  }
  ll <- log_lik(fit, newdata = data, ndraws = 1000)
  chains <- posterior::nchains(fit$draws)
  r_eff <- tryCatch(
    loo::relative_eff(exp(ll), chain_id = rep(seq_len(chains),
      each = nrow(ll) / chains
    )),
    error = function(e) NULL
  )
  psis <- suppressWarnings(loo::loo(ll, r_eff = r_eff, cores = loo_cores()))
  k_hat <- loo::pareto_k_values(psis)
  bad <- which(k_hat > 0.7)
  outcome <- data[[fit$names$outcome]]
  if (length(bad) > 0) {
    shown <- utils::head(bad[order(-k_hat[bad])], 5)
    best2_warn(
      c(
        "{length(bad)} row{?s} ha{?s/ve} a strong influence on the fit.",
        "x" = "{cli::qty(length(shown))}Row{?s} {shown}
               ({cli::qty(length(shown))}value{?s}
               {signif(outcome[shown], 4)}).",
        "i" = "Check {cli::qty(length(shown))}{?this value/these values} of
               {.var {fit$names$outcome}}?"
      ),
      class = "best2_warning_influential"
    )
  }
  check_row(
    "influence", if (length(bad) > 0) "warning" else "ok",
    if (length(bad) > 0) {
      paste0(
        "Influence: ", length(bad), " ",
        if (length(bad) == 1) "row has" else "rows have",
        " Pareto k above 0.7 (", if (length(bad) == 1) "row " else "rows ",
        paste(utils::head(bad, 5), collapse = ", "), ")."
      )
    } else {
      "Influence: no single row dominates the fit (all Pareto k below 0.7)."
    },
    max(k_hat)
  )
}

# Empirical A = P(X > Y) + 0.5 P(X = Y) from ranks (Vargha & Delaney, 2000,
# eq. 14), O(N log N).
empirical_superiority <- function(x, y) {
  r <- rank(c(x, y))
  m <- length(x)
  (sum(r[seq_len(m)]) / m - (m + 1) / 2) / length(y)
}

check_superiority <- function(fit, data, n_replications = 200,
                              max_rows = 2000) {
  if (nrow(fit$arms) != 2) {
    return(check_row(
      "superiority", "skipped",
      "Empirical superiority: computed for two arms."
    ))
  }
  if (means_only(fit)) {
    return(check_row(
      "superiority", "skipped",
      "Superiority: not part of a fit that compares means."
    ))
  }
  values <- observed_values(fit, data)
  a <- values$value[values$arm == fit$arms$name[2]]
  b <- values$value[values$arm == fit$arms$name[1]]
  observed <- empirical_superiority(a, b)
  model <- compare_groups(contrast_draws(fit, 1))$superiority
  # The same number in simulated data sets: when the arms hardly overlap, no
  # pair of a sample may cross, though the superiority itself is never 0 or 1.
  rows <- round(seq(1, posterior::ndraws(fit$draws),
    length.out = n_replications
  ))
  replicated <- with_package_seed(5, mapply(
    empirical_superiority,
    replicate_arm(fit, 2, rows, min(length(a), max_rows), data_grid(a)),
    replicate_arm(fit, 1, rows, min(length(b), max_rows), data_grid(b))
  ))
  outside <- mean(replicated >= observed) < 0.01 ||
    mean(replicated <= observed) < 0.01
  check_row(
    "superiority", if (outside) "warning" else "ok",
    paste0(
      "Superiority: observed ",
      if (observed %in% c(0, 1)) observed else format_unit(observed),
      " (ties counted half), model ", format_unit(stats::median(model)), ".",
      if (outside) " The model misstates how much the arms overlap." else ""
    ),
    observed
  )
}

check_balance <- function(fit, data) {
  covariates <- fit$names$covariates
  if (length(covariates) == 0 || nrow(fit$arms) < 2) {
    return(check_row(
      "balance", "skipped",
      "Balance: no covariates to compare."
    ))
  }
  group <- as.character(data[[fit$names$group]])
  x <- suppressMessages(covariates_for(fit, data))
  rows <- lapply(colnames(x), function(cov) {
    ref <- x[group == fit$arms$name[1], cov]
    trt <- x[group != fit$arms$name[1], cov]
    smd <- (mean(trt) - mean(ref)) /
      sqrt((stats::var(trt) + stats::var(ref)) / 2)
    # Random assignment leaves differences too, larger in small samples, so
    # the limit is a test at the level of best_check_data().
    z <- (mean(trt) - mean(ref)) / sqrt(
      stats::var(trt) / length(trt) + stats::var(ref) / length(ref)
    )
    bad <- ncol(x) * 2 * stats::pnorm(-abs(z)) < defaults$srm_p
    check_row(
      "balance", if (bad) "warning" else "ok",
      paste0(
        "Balance of ", cov, ": standardized difference between arms ",
        round(smd, 3), ".",
        if (bad) {
          paste(
            " Chance doesn't explain it. Check that it was measured before",
            "assignment."
          )
        } else {
          ""
        }
      ),
      smd, cov
    )
  })
  dplyr::bind_rows(rows)
}

# An adjusted estimate outside the interval without covariates. Adjustment
# narrows the interval and moves the estimate a little; a move this large
# needs arms that already differed, or a covariate that the test changed.
check_adjustment <- function(fit) {
  if (is.null(fit$unadjusted)) {
    return(NULL)
  }
  rows <- lapply(seq_along(fit$unadjusted), function(k) {
    raw <- fit$unadjusted[[k]]
    limits <- posterior_interval(raw)
    adjusted <- stats::median(contrast_draws(fit, k)$difference)
    outside <- adjusted < limits[1] || adjusted > limits[2]
    parts <- adjustment_parts(fit, k)
    largest <- parts$covariate[which.max(abs(parts$change))]
    check_row(
      "adjustment", if (outside) "warning" else "ok",
      paste0(
        "Adjustment (", contrast_labels(fit)[k], "): ", number_text(adjusted),
        " with covariates, ", number_text(stats::median(raw)), " ",
        brackets(number_text(limits[1]), number_text(limits[2])), " without.",
        if (outside) {
          paste0(
            " The adjusted estimate lies outside the raw interval",
            if (length(largest) == 1) paste0(", mostly because of ", largest),
            ". Check the assignment, and that the covariates were measured ",
            "before it."
          )
        }
      ),
      adjusted - stats::median(raw), contrast_labels(fit)[k]
    )
  })
  dplyr::bind_rows(rows)
}

# What each covariate takes from or adds to the raw difference. With a slope
# per arm and covariates centred over all arms, the adjusted difference is the
# raw one minus b_t (m_t - m) - b_r (m_r - m) for each covariate, with m_t,
# m_r and m its means in the arms and over all of them.
adjustment_parts <- function(fit, contrast) {
  info <- fit$covariates
  if (is.null(info$arm_means)) {
    return(tibble::tibble(covariate = character(), change = numeric()))
  }
  slopes <- covariate_slopes(fit)
  away <- sweep(info$arm_means, 2, info$mean)
  pull <- slopes * away
  tibble::tibble(
    covariate = info$names, change = unname(pull[1, ] - pull[contrast + 1, ])
  )
}

# Thresholds of the agreement check, set beyond the 99th percentiles in
# validation/frequentist-agreement.R: |gap| up to 0.71 classical SE and
# interval width ratios from 0.76 to 1.45 (0.5% and 99.5%) when the model fits.
agreement_gap <- 1
agreement_ratio <- c(1 / 1.5, 1.5)

check_frequentist <- function(fit, data) {
  family <- fit$family %||% "student"
  if (is.null(data) && family != "binomial") {
    return(check_row(
      "frequentist_agreement", "skipped",
      paste(
        "Frequentist agreement: not checked; give data to best_check() to",
        "compare with classical estimates."
      )
    ))
  }
  frequentist <- best_frequentist(fit, data)
  bayes <- attr(frequentist, "bayesian")
  method <- if (!is.null(fit$matched)) {
    "Paired t"
  } else if (family == "binomial") {
    "Two proportions"
  } else if (family == "survival") {
    "Kaplan-Meier RMST"
  } else if (family == "count" && !is.null(fit$names$exposure)) {
    "Delta method ratio"
  } else if (family %in% c("lognormal", "hurdle", "count")) {
    "Welch t"
  } else if (means_only(fit)) {
    if (length(fit$names$covariates) > 0) {
      regression_method(fit)
    } else {
      "Welch t"
    }
  } else if (length(fit$names$covariates) > 0) {
    "Yuen trimmed, CUPED"
  } else {
    "Yuen trimmed"
  }
  rows <- lapply(seq_len(nrow(bayes)), function(k) {
    b <- bayes[k, ]
    matches <- frequentist$contrast == b$contrast &
      frequentist$method == method
    f <- frequentist[matches, ]
    gap <- (b$median - f$estimate) / f$se
    ratio <- (b$upper - b$lower) / (f$upper - f$lower)
    off <- abs(gap) > agreement_gap || ratio < agreement_ratio[1] ||
      ratio > agreement_ratio[2]
    detail <- paste0(
      "Frequentist agreement (", b$contrast, "): Bayesian ",
      number_text(b$median), " ",
      brackets(number_text(b$lower), number_text(b$upper)), ", ", method, " ",
      number_text(f$estimate), " ",
      brackets(number_text(f$lower), number_text(f$upper)), "; gap ",
      sprintf("%.2f", gap), " SE, interval width ratio ",
      sprintf("%.2f", ratio), ".",
      if (off) {
        paste(
          " They disagree more than in 99% of the package's simulations",
          "where the model fits: the prior may dominate, the model may miss",
          "the data, or the sampler may have failed. See the prior",
          "sensitivity and predictive checks; best_frequentist() gives the",
          "classical results as a fallback."
        )
      } else {
        ""
      }
    )
    check_row(
      "frequentist_agreement", if (off) "warning" else "ok", detail,
      value = gap
    )
  })
  dplyr::bind_rows(rows)
}

# References ----------------------------------------------------------------
#
# Box, G. E. P. (1980). Sampling and Bayes' inference in scientific modelling
# and robustness. Journal of the Royal Statistical Society: Series A, 143(4),
# 383-430. https://doi.org/10.2307/2982063
#
# Evans, M., & Moshonov, H. (2006). Checking for prior-data conflict. Bayesian
# Analysis, 1(4), 893-914. https://doi.org/10.1214/06-BA129
#
# Saeilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
# Recommendations for visual predictive checks in Bayesian workflow. Journal
# of Visualization and Interaction. https://doi.org/10.54337/jovi.v1i1.11478
#
# Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A., Spiegelhalter,
# D., & Neuenschwander, B. (2014). Robust meta-analytic-predictive priors in
# clinical trials with historical control information. Biometrics, 70(4),
# 1023-1032. https://doi.org/10.1111/biom.12242
