#' Check a fit
#'
#' Runs the checks that tell whether the fit can be trusted and whether the
#' model describes the data. Each check reports a status (`"ok"`, `"warning"`,
#' `"confirm"` for what only you can judge, or `"skipped"`) and one sentence.
#'
#' * **Convergence.** R-hat below 1.01 and bulk and tail effective sample
#'   sizes of at least 400 for every parameter (Vehtari et al., 2021), and no
#'   divergent transitions.
#' * **Centers and means.** The model estimates the center of each arm. In
#'   skewed data the difference in centers is not the difference in means. The
#'   check flags a gap between the two beyond the uncertainty of both (99%). A
#'   prior of your own on the effect moves the centers too, so it is taken out.
#' * **Sample ratio.** With `allocation` in [best_fit()], a chi-square test of
#'   the arm sizes against the planned shares (Larsen et al., 2024).
#' * **Predictive statistics.** Skewness and the 5% and 95% quantiles of each
#'   arm, and for data with a point mass the share of the most common value,
#'   compared with their distribution in data simulated from the posterior.
#'   The t model does not fit these features directly, so they can reveal what
#'   it misses (Gabry et al., 2019).
#' * **Means and rates of the model.** Lognormal and hurdle fits compute each
#'   mean from the shape of the model, and count fits with `exposure` take one
#'   rate for all the units of an arm. The check compares that mean with the
#'   sample mean, and that rate with the total count over the total exposure
#'   (Hausman, 1978). It warns when they differ by more than 2% at p below
#'   0.01.
#' * **Prior sensitivity.** Power-scaling of the prior and likelihood, with
#'   `priorsense` (Kallioinen et al., 2024). With the default prior, a result
#'   that depends on it is a warning. With a prior of your own it is something
#'   to confirm, since it was given to have a say. Lognormal and hurdle fits
#'   have their prior on the difference of the logs, which is measured too.
#' * **Prior and data.** With a prior of your own on the effect, how often an
#'   estimate would fall as far from the middle of that prior as yours did, if
#'   the prior were right (Box, 1980). Below 1% the two contradict each other
#'   and their compromise describes neither. For [prior_mixture()] the check
#'   gives the weight that the informative part keeps after the data, and warns
#'   when it lost more than half of it (Schmidli et al., 2014).
#' * **Frequentist agreement.** The posterior median and HDI of each
#'   difference against the classical answers to the same question from
#'   [best_frequentist()]. The t model has two: trimmed means, and the t test
#'   (with covariates, the trimmed means of the CUPED-adjusted outcome and the
#'   regression). Means have the t test, or with covariates the regression
#'   with two standard errors, HC2 and one with a spread for each arm.
#'   Conversions have the test of two proportions, counts the t test or, with
#'   exposure, the ratio of sums, and survival the Kaplan-Meier means. The
#'   check warns when our median lies more than 1 standard error outside the
#'   range of the classical estimates, or when our interval is over 1.5 times
#'   as wide, or as narrow, as every classical one. In the package's
#'   simulations (validation/frequentist-agreement.R and
#'   validation/frequentist-agreement-families.R) less than 1% of the fits do
#'   so when the model is right, and a warning points to a prior that
#'   dominates, a model that misses the data, or a sampler problem. Needs
#'   `data`, except for conversions.
#'
#'   A prior of your own on the effect is there to move the answer, and the
#'   classical results don't have it. With one, the check shows and judges the
#'   answer without that prior too, and says when the prior is what sets yours
#'   apart from the classical ones.
#'
#'   Most classical intervals are approximations for many rows. The check
#'   shows both answers without a verdict in three cases: when one of two or
#'   more arms has fewer than 8 rows, or fewer than 5 conversions, units
#'   without one, or events; when lognormal, hurdle or count data are so skewed
#'   that the classical standard error has a relative error above 20%; and when
#'   the units of the counts have very different exposures, which the model and
#'   the ratio of sums weigh in different ways.
#' * With `data`: **influence** of single rows by Pareto-smoothed
#'   leave-one-out (`loo`, up to 5,000 rows per arm; Vehtari et al., 2017,
#'   2024), the **empirical
#'   superiority** with ties counted half (Vargha & Delaney, 2000), and the
#'   **balance** of covariates between arms.
#' * With `data` that have a column of dates: **time**. When one arm starts
#'   after the other has ended, all that changed between the two periods is part
#'   of the difference. Give the column to [best_assumptions()] as `time` to
#'   measure the trend and the dependence.
#' * **Adjustment.** With covariates, whether the adjusted estimate lies inside
#'   the interval without them. Adjustment should make the interval narrower
#'   and not tell another story (Eppo, 2026, gives the same advice). Draw
#'   `autoplot(fit, type = "adjustment")` to see which covariate moved it.
#'
#' Without `data`, the predictive statistics use the up to 500 values per arm
#' stored in the fit. A fit with `prior_only = TRUE` gets the check of the
#' sampler and no other.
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
#' width \eqn{W_F} a classical estimate, its standard error and the width of
#' its interval, and \eqn{W_B} the HDI width (with a prior of your own,
#' \eqn{\tilde\Delta}{med} and \eqn{W_B} are those of the normal approximation
#' of what the data say without it),
#' \deqn{\mathrm{gap} = \frac{\tilde\Delta - \hat\Delta_F}{SE_F}, \qquad
#'   \mathrm{ratio} = \frac{W_B}{W_F},}{gap = (med - est_F) / SE_F,
#'   ratio = W_B / W_F,}
#' with a warning when the gap is above 1 for every classical answer, or below
#' -1 for every one, or the ratio is above 1.5 for every one, or below
#' \eqn{1/1.5}. For lognormal and hurdle fits, with \eqn{\sigma_k^2}{v_k} and
#' \eqn{\kappa_k}{K_k} the variance and the kurtosis of the family in arm
#' \eqn{k}, at the spread of the data, the relative error of Welch's standard
#' error is
#' \deqn{\frac{1}{2} \, \frac{\sqrt{\sum_k (\sigma_k^2/n_k)^2 \,
#'   (\kappa_k - (n_k - 3)/(n_k - 1)) / n_k}}{\sum_k \sigma_k^2/n_k}.}{
#'   sqrt(sum_k (v_k/n_k)^2 (K_k - (n_k - 3)/(n_k - 1)) / n_k) /
#'   (2 sum_k v_k/n_k).}
#' Counts have the same error, with the variance \eqn{v_i = m_i +
#' m_i^2/\phi_k}{v_i = m_i + m_i^2 / phi_k} and the kurtosis
#' \eqn{3 + 6/\phi_k + 1/v_i}{3 + 6 / phi_k + 1 / v_i} of a unit with
#' exposure \eqn{e_i} and mean \eqn{m_i = r_k e_i}{m_i = r_k e_i} at the rate
#' of its arm. The ratio of sums has variance \eqn{V_k = \sum_i v_i /
#' (\sum_i e_i)^2}{V_k = sum_i v_i / (sum_i e_i)^2} and the rate of the model
#' \eqn{U_k = 1 / \sum_i (e_i^2 / v_i)}{U_k = 1 / sum_i (e_i^2 / v_i)}. When
#' the model is right the gap between the two has an SD of
#' \eqn{\sqrt{1 - \sum_k U_k / \sum_k V_k}}{sqrt(1 - sum_k U_k / sum_k V_k)}
#' standard errors (Hausman, 1978), and there is no verdict above a third.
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
#' Hausman, J. A. (1978). Specification tests in econometrics. *Econometrica,
#' 46*(6), 1251-1271. \doi{10.2307/1913827}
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
#' Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A., Spiegelhalter,
#' D., & Neuenschwander, B. (2014). Robust meta-analytic-predictive priors in
#' clinical trials with historical control information. *Biometrics, 70*(4),
#' 1023-1032. \doi{10.1111/biom.12242}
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
    time <- check_time(fit, data)
    data <- fit_data(fit, data)
  } else {
    time <- NULL
  }
  if (fit$prior_only) {
    out <- dplyr::bind_rows(
      check_convergence(fit),
      check_row(
        "data", "skipped",
        paste(c(
          "Prior and data: this fit sampled the prior alone, so there is",
          "nothing else to check.", prior_chart_hint(fit)
        ), collapse = " ")
      )
    )
    return(result_table(out, "best2_check"))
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
      check_exposure_rate(fit),
      if (identical(fit$family, "survival")) check_censoring(fit),
      check_prior_sensitivity(fit),
      check_prior_conflict(fit),
      check_frequentist(fit, data),
      time
    )
    out <- dplyr::bind_rows(rows)
    out <- result_table(out, "best2_check")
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
    check_frequentist(fit, data),
    time
  )
  if (!is.null(data)) {
    rows <- c(rows, list(
      check_influence(fit, data),
      check_superiority(fit, data),
      check_balance(fit, data)
    ))
  }
  out <- dplyr::bind_rows(rows)
  out <- result_table(out, "best2_check")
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
  if (!is_whole(x, some_rows = TRUE)) {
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
        " in the model, ", signif(one$mean, 3), " in the data (",
        format_p(one$p, "p"), ").",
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
      "Skewness of the difference in means: ", format_number(worst, 2),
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
# uncertainty of both estimates. A prior that the user chose moves the centers
# too, and that says nothing about the shape of the data, so it is taken out.
mean_gap <- function(fit, contrast,
                     difference = contrast_draws(fit, contrast)$difference) {
  moments <- arm_moments(fit)[c(1, contrast + 1), ]
  raw <- moments[[2, "mean"]] - moments[[1, "mean"]]
  own <- !is.null(fit$priors$effect)
  centers <- if (own) {
    difference_of_data(fit, difference, contrast)
  } else {
    list(
      estimate = stats::median(difference), variance = stats::var(difference)
    )
  }
  se <- sqrt(centers$variance + sum(moments[, "variance"] / moments[, "n"]))
  list(
    raw = raw, center = centers$estimate,
    outside = abs(raw - centers$estimate) > stats::qnorm(0.995) * se,
    lead = if (own) "Without your prior, the centers" else "The centers"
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
      if (!is.null(fit$priors$effect)) "without your prior ",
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
          "{gap$lead} differ by {format_number(center, digits)} and the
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
      " the planned allocation (", format_p(p, "p"), ").",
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
  primary <- table$variable %in%
    c(fit$contrasts$variable, log_difference_names(fit))
  ancillary <- table$variable[sensitive & !primary]
  flagged <- table$variable[sensitive & primary]
  # An informative prior is there to move the result. That is for the user to
  # defend, and check_prior_conflict() says if the data contradict it.
  own <- !is.null(fit$priors$effect)
  difference <- table[primary, ]
  detail <- if (length(flagged) > 0) {
    paste0(
      "Prior sensitivity: the result depends on the prior for ",
      paste(parameter_text(fit, flagged), collapse = ", "),
      if (!own) paste0(" (", diagnosis_text(difference), ")"), ". ",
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

# What power-scaling says about the rows that depend on the prior. A result
# that moves with the prior and with the likelihood can come from a conflict,
# or from a prior and data that agree and weigh about the same.
diagnosis_text <- function(table) {
  found <- unique(table$diagnosis[table$prior >= 0.05])
  paste(
    sub("prior-data conflict", "possible prior-data conflict", found),
    collapse = "; "
  )
}

# Weight that a mixture prior keeps on its informative part. The posterior
# probability of the informative component is the posterior mean of
# w f1(d) / (w f1(d) + (1 - w) f2(d)) over the draws of the effect d, on the
# scale of the prior. A large drop from the prior weight means the data disagree
# with the source of the prior (Schmidli et al., 2014). With several arms, the
# contrast `k` where it drops the most.
mixture_weights <- function(fit) {
  effect <- fit$priors$effect
  if (is.null(effect) || effect$dist != "mixture") {
    return(NULL)
  }
  prior <- fit_effect_prior(fit)
  odds <- stats::qlogis(prior$weight)
  kept <- vapply(seq_along(contrast_labels(fit)), function(k) {
    d <- effect_draws(fit, k)
    mean(stats::plogis(
      odds + log_prior_density(prior$components[[1]], d) -
        log_prior_density(prior$components[[2]], d)
    ))
  }, numeric(1))
  c(prior = prior$weight, posterior = min(kept), k = which.min(kept))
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
      format_percent(weights[["posterior"]]), " after the data",
      if (nrow(fit$contrasts) > 1) {
        paste0(" for ", contrast_labels(fit)[weights[["k"]]])
      },
      ".",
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

# The rate of each arm of a count fit against its total count over its total
# exposure (exposure_rate_test()).
check_exposure_rate <- function(fit) {
  test <- fit$rate_test
  if (is.null(test)) {
    return(NULL)
  }
  rows <- lapply(seq_len(nrow(test)), function(k) {
    one <- test[k, ]
    bad <- nrow(wrong_exposure_rates(one)) > 0
    check_row(
      "exposure_rate", if (bad) "warning" else "ok",
      paste0(
        "Rate of ", one$arm, ": ", signif(one$model, 3), " in the model and ",
        signif(one$rate, 3), " for its total count over its total exposure ",
        "(", format_p(one$p, "p"), ").",
        if (bad) {
          paste(
            " The rate changes with the exposure, so the difference in rates",
            "can be wrong; best_ratio() compares the totals."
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
          fixed_text(s$sd_ratio, 2), " times the model's (predictive ",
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
        decimal_text(" Pareto k above 0.7 ("),
        if (length(bad) == 1) "row " else "rows ",
        paste(utils::head(bad, 5), collapse = ", "), ")."
      )
    } else {
      decimal_text(
        "Influence: no single row dominates the fit (all Pareto k below 0.7)."
      )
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

# The agreement check --------------------------------------------------------

# Our difference and its interval must lie inside the range of the classical
# answers to the same question, widened by 1 standard error for the estimate
# and by a factor of 1.5 for the width of the interval. The false alarms are
# in validation/frequentist-agreement.R.
agreement_gap <- 1
agreement_ratio <- 1.5

# Most classical intervals are approximations for many rows. Beyond these
# limits the two answers of a healthy fit can lie further apart than that, so
# the check shows them without a verdict: rows in each of two or more arms;
# events in each arm (and units without one, for conversions); the relative
# error of the classical standard error in skewed data; and, for counts with
# exposure, the SD of the gap between the two estimates, in standard errors.
# With one group the t test is exact for normal values, whatever their number.
agreement_rows <- 8
agreement_events <- 5
agreement_error <- 0.2
agreement_apart <- 1 / 3

check_frequentist <- function(fit, data) {
  if (is.null(data) && (fit$family %||% "student") != "binomial") {
    return(check_row(
      "frequentist_agreement", "skipped",
      paste(
        "Frequentist agreement: not checked; give data to best_check() to",
        "compare with classical estimates."
      )
    ))
  }
  # The rows say when an arm is too small for a verdict.
  frequentist <- suppressMessages(
    best_frequentist(fit, data),
    classes = "best2_message_small_yuen"
  )
  bayes <- attr(frequentist, "bayesian")
  rows <- lapply(seq_len(nrow(bayes)), function(k) {
    agreement_row(
      bayes[k, ], agreement_answers(fit, k, data, frequentist),
      agreement_excuse(fit, k, data), answer_without_prior(fit, k)
    )
  })
  dplyr::bind_rows(rows)
}

# The estimate and the 95% interval that the data give without a prior that the
# user chose, or NULL with a default prior.
answer_without_prior <- function(fit, contrast) {
  if (is.null(fit$priors$effect)) {
    return(NULL)
  }
  difference <- contrast_draws(fit, contrast)$difference
  data <- difference_of_data(fit, difference, contrast)
  half <- stats::qnorm(0.975) * sqrt(data$variance)
  list(
    median = data$estimate, lower = data$estimate - half,
    upper = data$estimate + half
  )
}

# The classical answers to the question of one contrast. The regression has two
# standard errors: HC2, where each row has a spread of its own, and one with a
# spread for each arm, as in our model. In small arms the first rests on the
# few rows that are far from the others in the covariates, and it can be half
# or twice the second with nothing wrong
# (validation/frequentist-agreement-families.R).
agreement_answers <- function(fit, contrast, data, frequentist) {
  label <- contrast_labels(fit)[contrast]
  rows <- frequentist[frequentist$contrast == label, ]
  rows <- rows[match(agreement_methods(fit), rows$method), ]
  if (!means_only(fit) || length(fit$names$covariates) == 0) {
    return(rows)
  }
  used <- regression_rows(fit, data, contrast)
  second <- lin_regression(
    used$y, used$treated, used$x, attr(frequentist, "mass"), used$centre,
    interactions = !used$common, arm_spread = TRUE
  )
  dplyr::bind_rows(
    rows, with_tost(second, "with a spread for each arm", label, NULL)
  )
}

# The classical methods that answer the question of a fit. For the t model
# there are two. Trimmed means drop the tails, as its centers do; with few rows
# or many ties their interval changes much from one sample to the next. The t
# test keeps the tails, and outliers widen its interval. Ours is in doubt when
# it is far from both.
agreement_methods <- function(fit) {
  if (!is.null(fit$matched)) {
    return("Paired t")
  }
  adjusted <- length(fit$names$covariates) > 0
  means <- if (adjusted) {
    regression_method(fit)
  } else if (nrow(fit$arms) == 1) {
    one_sample_method(fit)
  } else {
    "Welch t"
  }
  switch(fit$family %||% "student",
    binomial = "Two proportions",
    survival = "Kaplan-Meier RMST",
    count = if (is.null(fit$names$exposure)) means else "Delta method ratio",
    student = if (means_only(fit)) {
      means
    } else if (adjusted) {
      c("Yuen trimmed, CUPED", means)
    } else if (nrow(fit$arms) == 1) {
      c("Trimmed t", means)
    } else {
      c("Yuen trimmed", means)
    },
    means
  )
}

# Why the classical interval can't judge one contrast, or NULL when it can.
agreement_excuse <- function(fit, contrast, data = NULL) {
  if (nrow(fit$arms) == 1) {
    return(NULL)
  }
  arms <- fit$arms[c(1, contrast + 1), ]
  family <- fit$family %||% "student"
  apart <- "the two can be far apart in fits that work"
  if (min(arms$n) < agreement_rows) {
    return(paste(
      "with fewer than", agreement_rows, "rows in an arm", apart
    ))
  }
  few <- paste("with fewer than", agreement_events)
  if (!is.null(fit$matched)) {
    changed <- sum(
      fit$matched$patterns[matched_changes(fit, contrast) != 0]
    )
    if (min(changed, fit$matched$units - changed) < agreement_events) {
      return(paste(
        few, "units that change, or that don't, between the arms", apart
      ))
    }
  } else if (family == "binomial") {
    if (min(arms$successes, arms$n - arms$successes) < agreement_events) {
      return(paste(
        few, "conversions, or units without one, in an arm", apart
      ))
    }
  } else if (family == "count") {
    if (min(arms$events) < agreement_events) {
      return(paste(few, "events in an arm", apart))
    }
    if (any(wrong_exposure_rates(fit$rate_test)$arm %in% arms$name)) {
      return(paste(
        "the rate changes with the exposure, so the rate of the model and the",
        "ratio of sums are two different numbers"
      ))
    }
    noise <- count_noise(fit, contrast, data)
    if (noise$apart > agreement_apart) {
      return(paste(
        "with exposures this different the ratio of sums gives each unit",
        "another weight than the model, and", apart
      ))
    }
    if (noise$error > agreement_error) {
      return(unsteady("counts this uneven", noise$error))
    }
  } else if (family %in% c("lognormal", "hurdle")) {
    error <- welch_error(fit, contrast, data)
    if (error > agreement_error) {
      return(unsteady("data this skewed", error))
    }
  }
  NULL
}

unsteady <- function(place, error) {
  paste(
    "in", place, "the classical standard error changes by",
    if (error < 1) format_percent(error) else "more than its own size",
    "from one sample to the next"
  )
}

# The relative error of the standard error of a difference, half that of its
# square, from the variances of the two estimates and the SDs of the sample
# versions of those variances.
relative_error <- function(variance, sd) {
  sqrt(sum(sd^2)) / sum(variance) / 2
}

# The noise of the classical answers is measured with the shape of the family's
# model and the spread of the data. The spread of the fit would not do: when a
# prior on the effect contradicts the data, the centers move away from the rows
# and the spread grows to reach them, which would silence the check.

#' Relative error of Welch's standard error in lognormal or hurdle data
#'
#' With variance `v`, kurtosis `K` and `n` rows, the variance of a sample
#' variance is `v^2 (K - (n - 3) / (n - 1)) / n`. `v` and `K` are those of a
#' lognormal with a share of zeros.
#' @noRd
welch_error <- function(fit, contrast, data) {
  arm <- vapply(arm_values(fit, contrast, data), function(rows) {
    logs <- log(rows$y[rows$y > 0])
    c(
      n = length(rows$y), positive = length(logs) / length(rows$y),
      center = mean(logs), spread = stats::sd(logs)
    )
  }, numeric(4))
  # Moments about zero, over the power of exp(center).
  moment <- function(k) {
    arm["positive", ] * exp(k^2 * arm["spread", ]^2 / 2)
  }
  mean <- moment(1)
  variance <- moment(2) - mean^2
  fourth <- moment(4) - 4 * mean * moment(3) + 6 * mean^2 * moment(2) -
    3 * mean^4
  kurtosis <- fourth / variance^2
  n <- arm["n", ]
  # The square of the standard error of each arm, over a common scale.
  scale <- exp(arm["center", ] - max(arm["center", ]))
  part <- scale^2 * variance / n
  error <- relative_error(
    part, part * sqrt((kurtosis - (n - 3) / (n - 1)) / n)
  )
  # The fourth moment overflows when the SD of the logs is above 9.
  if (is.na(error)) Inf else error
}

#' How far the classical comparison of counts strays by chance
#'
#' A unit with exposure `e` has a negative binomial count with mean `m = r e`,
#' variance `v = m + m^2 / phi` and kurtosis `3 + 6 / phi + 1 / v`. The ratio
#' of the sums of an arm has variance `sum(v) / sum(e)^2`. The rate of the
#' model has variance `1 / sum(e^2 / v)`, less when the exposures differ,
#' because it gives less weight to the units whose counts vary more. When the
#' model is right, the variance of the difference between the two estimates is
#' the difference between their variances (Hausman, 1978).
#' @returns A list with `error`, the relative error of the classical standard
#'   error, and `apart`, the SD of the gap between the two estimates, in
#'   classical standard errors.
#' @noRd
count_noise <- function(fit, contrast, data) {
  parts <- vapply(arm_values(fit, contrast, data), function(rows) {
    e <- rows$exposure
    n <- length(e)
    m <- sum(rows$y) / sum(e) * e
    phi <- raw_dispersion(rows$y, m)
    v <- m + m^2 / phi
    c(
      ratio = sum(v) / sum(e)^2, rate = 1 / sum(e^2 / v),
      sd = sqrt(sum(v^2 * (2 * n / (n - 1) + 6 / phi) + v)) / sum(e)^2
    )
  }, numeric(3))
  list(
    error = relative_error(parts["ratio", ], parts["sd", ]),
    apart = sqrt(max(0, 1 - sum(parts["rate", ]) / sum(parts["ratio", ])))
  )
}

# The median of the posterior of the dispersion phi of the counts `y` around
# their means `m`, with the prior of the model, on a grid of its logarithm. A
# sample of the rows is enough in large arms.
raw_dispersion <- function(y, m, rows = 2000) {
  used <- unique(round(seq(1, length(y), length.out = min(rows, length(y)))))
  log_phi <- seq(log(0.01), log(1e5), length.out = 150)
  prior <- defaults$count_phi_prior
  density <- vapply(exp(log_phi), function(phi) {
    sum(stats::dnbinom(y[used], mu = m[used], size = phi, log = TRUE)) -
      prior[["shape"]] * log(phi) - prior[["scale"]] / phi
  }, numeric(1))
  density <- exp(density - max(density))
  below <- (cumsum(density) - density / 2) / sum(density)
  exp(stats::approx(below, log_phi, 0.5, ties = "ordered")$y)
}

# The outcome and the exposure (1 without one) of the two arms of a contrast.
arm_values <- function(fit, contrast, data) {
  g <- as.character(data[[fit$names$group]])
  y <- as.numeric(data[[fit$names$outcome]])
  exposure <- if (is.null(fit$names$exposure)) {
    rep(1, length(y))
  } else {
    as.numeric(data[[fit$names$exposure]])
  }
  lapply(fit$arms$name[c(1, contrast + 1)], function(arm) {
    list(y = y[g == arm], exposure = exposure[g == arm])
  })
}

# How far an answer lies from each classical one, in standard errors and in the
# width of the interval, and whether that is beyond the limits for all of them.
agreement_distance <- function(answer, classical) {
  gap <- (answer$median - classical$estimate) / classical$se
  ratio <- (answer$upper - answer$lower) / (classical$upper - classical$lower)
  known <- is.finite(gap) & is.finite(ratio)
  g <- gap[known]
  r <- ratio[known]
  list(
    gap = gap, ratio = ratio, known = known,
    off = any(known) && (
      all(g > agreement_gap) || all(g < -agreement_gap) ||
        all(r > agreement_ratio) || all(r < 1 / agreement_ratio)
    )
  )
}

# One row of the check: the two answers, how far apart they are, and a verdict
# unless there is an excuse. A prior that the user chose is there to move the
# answer, and the classical ones don't have it. So the verdict is about `free`,
# the answer without that prior, and the row says if the prior is what sets ours
# apart. Whether the data contradict the prior is for check_prior_conflict().
agreement_row <- function(bayes, classical, excuse = NULL, free = NULL) {
  answer <- function(x, middle) {
    paste(
      number_text(middle), brackets(number_text(x$lower), number_text(x$upper))
    )
  }
  intro <- paste0(
    "Frequentist agreement (", bayes$contrast, "): Bayesian ",
    answer(bayes, bayes$median), ", ",
    if (!is.null(free)) {
      paste0("without your prior ", answer(free, free$median), ", ")
    }
  )
  others <- paste(
    classical$method,
    vapply(seq_len(nrow(classical)), function(i) {
      answer(classical[i, ], classical$estimate[i])
    }, "")
  )
  distance <- agreement_distance(free %||% bayes, classical)
  known <- distance$known
  if (is.null(excuse) && !any(known)) {
    excuse <- "the classical interval has no width"
  }
  if (!is.null(excuse)) {
    return(check_row(
      "frequentist_agreement", "skipped",
      paste0(
        intro, paste(others, collapse = ", "), ". No verdict: ", excuse, "."
      )
    ))
  }
  gap <- distance$gap[known]
  others[known] <- paste0(
    others[known], " (gap ", format_number(gap, 2),
    " SE, interval width ratio ", format_number(distance$ratio[known], 2), ")"
  )
  them <- if (nrow(classical) > 1) "both" else "it"
  more <- if (distance$off && is.null(free)) {
    paste(
      " Ours is further from", them,
      "than in 99% of the package's simulations where the model fits: the",
      "prior may dominate, the model may miss the data, or the sampler may",
      "have failed. See the prior sensitivity and predictive checks;",
      "best_frequentist() gives the classical results as a fallback."
    )
  } else if (distance$off) {
    paste(
      " Without your prior ours is still further from", them,
      "than in 99% of the package's simulations where the model fits: the",
      "model may miss the data, or the sampler may have failed. See the",
      "predictive checks; best_frequentist() gives the classical results as a",
      "fallback."
    )
  } else if (!is.null(free) && agreement_distance(bayes, classical)$off) {
    paste(
      " Your prior is what sets our answer apart from", paste0(them, ".")
    )
  }
  check_row(
    "frequentist_agreement", if (distance$off) "warning" else "ok",
    paste0(intro, paste(others, collapse = ", "), ".", more),
    value = gap[which.min(abs(gap))]
  )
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
