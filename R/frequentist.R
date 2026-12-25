#' Frequentist results next to the Bayesian ones
#'
#' Computes classical tests and confidence intervals for the same comparison
#' as a fit, to show beside the posterior: as a diagnostic, since with weak
#' priors and enough data both approaches give close answers and a large gap
#' points to a problem (a prior that dominates, outliers that move the
#' means, a sampler that did not converge), and as a fallback when the
#' Bayesian fit can't be trusted.
#'
#' Read them as a second view of the same data, not as independent
#' confirmation, and decide with the rule fixed before the test. Choosing
#' whichever answer looks better after seeing both raises the rate of false
#' positives.
#'
#' For each contrast the result has:
#'
#' * Welch's t test of the difference in means (Welch, 1947).
#' * Yuen's test of the difference in 20% trimmed means (Yuen, 1974), the
#'   closest classical match to the centers of best2's t model, which
#'   down-weight the tails.
#' * With one group, or the differences of pairs, Student's t test and the
#'   trimmed t test of one sample (Tukey & McLaughlin, 1963).
#' * With a ROPE, the p-value of two one-sided tests (TOST) that the
#'   difference lies inside it (Schuirmann, 1987; Lakens, 2017). TOST at
#'   level alpha concludes equivalence exactly when the 1 - 2 alpha
#'   confidence interval lies inside the ROPE: with alpha = 0.05, the 90%
#'   interval (Schuirmann, 1987, p. 661).
#' * With a ROPE, a classical decision on the same terms as [best_decide()]:
#'   `"better"` or `"worse"` when a one-sided test rejects that the
#'   difference is inside the ROPE or beyond it in the other direction, at
#'   level alpha = 1 - `mass` (a test against a bound, Lakens, 2017, p. 2),
#'   `"equivalent"` when TOST rejects at that level, and `"undecided"`
#'   otherwise. The Bayesian decision of [best_decide()] is shown next to
#'   it. With alpha = 0.05 the two rules ask for about the same evidence
#'   (Campbell & Gustafson, 2024).
#'
#' @section Formulas:
#' For arms \eqn{r} (reference) and \eqn{t} (treatment) with \eqn{n_j}
#' rows, means \eqn{\bar y_j} and variances \eqn{s_j^2}, Welch's test uses
#' \deqn{\hat\Delta = \bar y_t - \bar y_r, \quad SE = \sqrt{s_t^2/n_t +
#'   s_r^2/n_r},}{Delta = mean_t - mean_r, SE = sqrt(s_t^2/n_t +
#'   s_r^2/n_r),}
#' \deqn{df = \frac{(s_t^2/n_t + s_r^2/n_r)^2}{(s_t^2/n_t)^2/(n_t - 1) +
#'   (s_r^2/n_r)^2/(n_r - 1)}}{df = (s_t^2/n_t + s_r^2/n_r)^2 /
#'   ((s_t^2/n_t)^2/(n_t - 1) + (s_r^2/n_r)^2/(n_r - 1))}
#' (Welch, 1947; Lakens, 2017, eqs. 3-4). Yuen's test trims
#' \eqn{g_j = \lfloor \gamma n_j \rfloor}{g_j = floor(trim n_j)} values
#' from each end, keeping \eqn{h_j = n_j - 2 g_j}; with
#' \eqn{s_{wj}^2}{s_wj^2} the winsorized variance,
#' \deqn{d_j = \frac{(n_j - 1)\, s_{wj}^2}{h_j (h_j - 1)}, \quad
#'   SE = \sqrt{d_t + d_r}, \quad df = \frac{(d_t + d_r)^2}{d_t^2/(h_t - 1)
#'   + d_r^2/(h_r - 1)}}{d_j = (n_j - 1) s_wj^2 / (h_j (h_j - 1)), SE =
#'   sqrt(d_t + d_r), df = (d_t + d_r)^2 / (d_t^2/(h_t - 1) + d_r^2/(h_r -
#'   1))}
#' and \eqn{\Delta} the difference of trimmed means (Yuen, 1974, sec. 3).
#' For a ROPE \eqn{[L, U]}, TOST computes
#' \eqn{t_L = (\hat\Delta - L)/SE}{t_L = (Delta - L)/SE} and
#' \eqn{t_U = (\hat\Delta - U)/SE}{t_U = (Delta - U)/SE} and reports
#' \eqn{\max(P(T_{df} > t_L), P(T_{df} < t_U))}{max(P(T > t_L), P(T <
#' t_U))}, with \eqn{T} a t variable with \eqn{df} degrees of freedom
#' (Schuirmann, 1987, p. 660). Conversions use
#' \eqn{\hat p_j = x_j/n_j}{p_j = x_j/n_j} and
#' \eqn{SE = \sqrt{\sum_j \hat p_j (1 - \hat p_j)/n_j}}{SE = sqrt(sum of
#' p_j (1 - p_j)/n_j)} for the interval and the pooled proportion for the
#' test of no difference. The CUPED outcome is
#' \eqn{y_i - \hat\beta_j^\top (x_i - \bar x)}{y_i - b_j'(x_i - mean(x))},
#' with \eqn{\bar x}{mean(x)} the mean over all arms of the fit and
#' \eqn{\hat\beta_j}{b_j} the least-squares slopes within arm \eqn{j} of
#' row \eqn{i}. The difference of its arm means is the interacted estimate
#' of Lin (2013, sec. 4.2), which is asymptotically at least as precise as
#' the unadjusted difference. One pooled slope (Deng et al., 2013) can be
#' less precise than no adjustment, which requires more than three quarters
#' of the rows in one arm or a covariate tied to the treatment effect (Lin,
#' 2013, sec. 4.2, remark v). With more than two arms the centre is the mean
#' over all arms; the mean of the two compared arms loses precision and its
#' usual variance is too small (Zhang et al., 2026, sec. 6).
#'
#' The regression has design matrix \eqn{X}, leverages \eqn{h_i} and
#' \eqn{a_i} the weight of row \eqn{i} in the coefficient of the treatment.
#' With residuals \eqn{e_i} and \eqn{w_i = a_i^2 / (1 - h_i)}{w_i = a_i^2 /
#' (1 - h_i)},
#' \deqn{SE = \sqrt{\sum_i w_i e_i^2}, \quad df = \frac{(\sum_i
#'   a_i^2)^2}{\sum_i \sum_j w_i w_j M_{ij}^2}, \quad M = I - X (X^\top
#'   X)^{-1} X^\top}{SE = sqrt(sum_i w_i e_i^2), df = (sum_i a_i^2)^2 /
#'   (sum_ij w_i w_j M_ij^2), M = I - X (X'X)^-1 X'}
#' (MacKinnon & White, 1985; Bell & McCaffrey, 2002; Pustejovsky & Tipton,
#' 2018, eq. 11). With no covariates that is Welch's test, with the degrees
#' of freedom of equal variances.
#'
#' Yuen's t approximation is not adequate for very small samples, such as 5
#' rows (Yuen, 1974, p. 167, citing Yuen & Dixon, 1973); with fewer than 10
#' rows in an arm a message says so.
#'
#' For conversions (`family = "binomial"`) it is the difference of two
#' proportions with a Wald interval and the chi-squared test, and for rates
#' measured on the same units (`pair`) the paired t test of the units'
#' differences. For the lognormal and hurdle families, and for counts, it is
#' Welch's test of the means. Counts with `exposure` are the difference
#' between two ratios of sums, the events of each arm over its exposure, with
#' the variance of the delta method (Deng et al., 2018, eq. 6; its formula is
#' in [best_ratio()]) and Welch's degrees of freedom. Survival is the
#' difference between two Kaplan-Meier restricted means (Royston & Parmar,
#' 2013), with jackknife standard errors.
#'
#' With covariates there are two. The regression of Lin (2013), with a slope
#' for each arm, HC2 robust standard errors and the degrees of freedom of Bell
#' and McCaffrey (2002), which are few when one arm is small, gives the
#' difference in means. Yuen's test on the outcome adjusted as in CUPED (Deng
#' et al., 2013) gives the difference in centers that the t model estimates;
#' its standard error adds the error of the estimated slopes, which CUPED
#' leaves out and which matters in small arms. When the fit's arms share the
#' slopes (fewer than 10 rows per covariate in an arm), both use one slope
#' fitted within the arms, and the regression is named "Regression, shared
#' slopes (HC2)".
#'
#' Compare like with like: the t model estimates centers, as Yuen's test
#' does, while Welch's test and Lin's regression estimate means. In skewed
#' data the two kinds of estimate differ for a reason that has nothing to do
#' with Bayesian or classical methods; see `vignette("skewed-outcomes")`.
#'
#' @param fit An object returned by [best_fit()].
#' @param data The data the fit was made from. Not needed for conversions,
#'   whose counts the fit keeps.
#' @param rope Region of practical equivalence for the TOST p-value.
#'   Defaults to the fit's.
#' @param trim Share trimmed from each tail for Yuen's test. Default 0.2.
#' @param mass Confidence level of the intervals. Default 0.95.
#' @returns A tibble of class `best2_frequentist` with one row per contrast
#'   and method: `contrast`, `method`, `estimate`, `lower`, `upper`,
#'   `p_value` (against no difference), `p_equivalence` (TOST against the
#'   ROPE, `NA` without one) and `decision` (`NA` without a ROPE). The
#'   posterior median, HDI and decision of the fit are in the attribute
#'   `bayesian`.
#' @references
#' Bell, R. M., & McCaffrey, D. F. (2002). Bias reduction in standard errors
#' for linear regression with multi-stage samples. *Survey Methodology,
#' 28*(2), 169-181.
#'
#' Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
#' frequentist equivalence tests can all be reverse engineered, almost
#' exactly, from one another. *Psychological Methods, 29*(3), 613-623.
#' \doi{10.1037/met0000507}
#'
#' Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
#' metric analytics: A practical guide with novel ideas. In *Proceedings of
#' the 24th ACM SIGKDD International Conference on Knowledge Discovery &
#' Data Mining* (pp. 233-242). \doi{10.1145/3219819.3219919}
#'
#' Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
#' sensitivity of online controlled experiments by utilizing pre-experiment
#' data. In *Proceedings of the Sixth ACM International Conference on Web
#' Search and Data Mining* (pp. 123-132). \doi{10.1145/2433396.2433413}
#'
#' Lakens, D. (2017). Equivalence tests: A practical primer for t tests,
#' correlations, and meta-analyses. *Social Psychological and Personality
#' Science, 8*(4), 355-362. \doi{10.1177/1948550617697177}
#'
#' MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
#' covariance matrix estimators with improved finite sample properties.
#' *Journal of Econometrics, 29*(3), 305-325.
#' \doi{10.1016/0304-4076(85)90158-7}
#'
#' Lin, W. (2013). Agnostic notes on regression adjustments to experimental
#' data: Reexamining Freedman's critique. *The Annals of Applied Statistics,
#' 7*(1), 295-318. \doi{10.1214/12-AOAS583}
#'
#' Pustejovsky, J. E., & Tipton, E. (2018). Small-sample methods for
#' cluster-robust variance estimation and hypothesis testing in fixed effects
#' models. *Journal of Business & Economic Statistics, 36*(4), 672-683.
#' \doi{10.1080/07350015.2016.1247004}
#'
#' Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An
#' alternative to the hazard ratio for the design and analysis of randomized
#' trials with a time-to-event outcome. *BMC Medical Research Methodology,
#' 13*, 152. \doi{10.1186/1471-2288-13-152}
#'
#' Schuirmann, D. J. (1987). A comparison of the two one-sided tests
#' procedure and the power approach for assessing the equivalence of average
#' bioavailability. *Journal of Pharmacokinetics and Biopharmaceutics,
#' 15*(6), 657-680. \doi{10.1007/BF01068419}
#'
#' Tukey, J. W., & McLaughlin, D. H. (1963). Less vulnerable confidence and
#' significance procedures for location based on a single sample:
#' Trimming/Winsorization 1. *`r "Sankhy\u0101"`, Series A, 25*, 331-352.
#'
#' Welch, B. L. (1947). The generalization of "Student's" problem when
#' several different population variances are involved. *Biometrika,
#' 34*(1-2), 28-35. \doi{10.1093/biomet/34.1-2.28}
#'
#' Yuen, K. K. (1974). The two-sample trimmed t for unequal population
#' variances. *Biometrika, 61*(1), 165-170. \doi{10.1093/biomet/61.1.165}
#'
#' Zhang, Y., Wan, B., Qin, Y., Ma, J., & Guo, Y. (2026). Ensuring
#' trustworthy online A/B testing: Addressing five key questions on CUPED.
#' *arXiv*. \doi{10.48550/arXiv.2606.18750}
#'
#' Yuen, K. K., & Dixon, W. J. (1973). The approximate behaviour and
#' performance of the two-sample trimmed t. *Biometrika, 60*(2), 369-374.
#' \doi{10.2307/2334550}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' best_frequentist(fit, smart_drug)
#' }
best_frequentist <- function(fit, data = NULL, rope = fit$rope, trim = 0.2,
                             mass = 0.95) {
  check_result(fit)
  check_mass(mass)
  check_number(trim, "trim", min = 0)
  if (trim >= 0.5) {
    best2_abort(
      "{.arg trim} must be below 0.5.",
      class = "best2_error_bad_argument"
    )
  }
  rope <- check_rope(rope)
  family <- fit$family %||% "student"
  if (family != "binomial") {
    if (is.null(data)) {
      best2_abort(
        c(
          "{.fn best_frequentist} needs the data the fit was made from.",
          "i" = "Pass it as {.arg data}; only conversion fits keep their
                 counts."
        ),
        class = "best2_error_bad_argument"
      )
    }
    check_fit_data(fit, data)
    data <- fit_data(fit, data)
  }
  labels <- contrast_labels(fit)
  if (family != "binomial" && min(fit$arms$n) < 10) {
    best2_inform(
      c(
        "An arm has fewer than 10 rows.",
        "i" = "Yuen's t approximation is not adequate for samples this small
               (Yuen, 1974, p. 167)."
      ),
      class = "best2_message_small_yuen"
    )
  }
  alpha <- 1 - mass
  rows <- lapply(seq_along(labels), function(k) {
    frequentist_contrast(fit, data, k, labels[k], rope, trim, mass, family)
  })
  out <- dplyr::bind_rows(rows)
  out$decision <- classical_decision(out, rope, alpha, fit$better)
  bayes_decision <- if (is.null(rope)) {
    rep(NA_character_, length(labels))
  } else {
    withr::with_options(
      list(best2.peeking = FALSE),
      suppressMessages(best_decide(fit, rope = rope))$decision
    )
  }
  attr(out, "bayesian") <- dplyr::bind_rows(lapply(seq_along(labels), \(k) {
    difference <- contrast_draws(fit, k)$difference
    limits <- posterior_interval(difference, mass)
    tibble::tibble(
      contrast = labels[k], median = stats::median(difference),
      lower = limits[1], upper = limits[2], decision = bayes_decision[k]
    )
  }))
  attr(out, "mass") <- mass
  attr(out, "estimand") <- estimand_of(fit)
  out <- result_table(out, "best2_frequentist")
  out
}

#' @export
print.best2_frequentist <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  bayes <- attr(x, "bayesian")
  mass <- attr(x, "mass") %||% 0.95
  cat(ui_strong("Frequentist results next to the Bayesian ones"), "\n",
    ui_muted(paste(
      "A second view of the same data, not independent confirmation."
    )), "\n",
    sep = ""
  )
  if (!is.null(attr(x, "estimand", exact = TRUE))) {
    cat_wrapped(ui_muted(paste0(
      "The Bayesian row estimates ", attr(x, "estimand", exact = TRUE), "."
    )))
  }
  cat("\n")
  for (label in unique(x$contrast)) {
    cat(label, "\n", sep = "")
    b <- bayes[bayes$contrast == label, ]
    rows <- x[x$contrast == label, ]
    # One number of decimals for all rows, from the narrowest interval.
    digits <- width_digits(c(b$upper - b$lower, rows$upper - rows$lower) / 2)
    interval <- function(row) {
      brackets(
        format_number(row$lower, digits), format_number(row$upper, digits)
      )
    }
    cat(sprintf(
      "  %-30s %9s  %s%s\n", paste("Bayesian,", interval_label(mass)),
      format_number(b$median, digits), interval(b),
      if (is.na(b$decision)) "" else paste0("  decision: ", b$decision)
    ))
    for (i in seq_len(nrow(rows))) {
      r <- rows[i, ]
      cat(sprintf(
        "  %-30s %9s  %s  %s%s\n",
        paste0(r$method, ", ", format_level(mass), " CI"),
        format_number(r$estimate, digits), interval(r),
        format_p(r$p_value, "p"),
        if (is.na(r$p_equivalence)) {
          ""
        } else {
          paste0(
            ", ", format_p(r$p_equivalence, "TOST p"),
            "  decision: ", r$decision
          )
        }
      ))
    }
    cat("\n")
  }
  if (any(!is.na(x$p_equivalence))) {
    cat(ui_muted(paste0(
      "TOST p below ", format(1 - mass), " means the ",
      format_level(1 - 2 * (1 - mass)), " CI lies inside the ROPE ",
      "(Schuirmann, 1987).\n"
    )))
  }
  invisible(x)
}

format_p <- function(p, label) {
  if (is.na(p)) {
    return(paste(label, "= NA"))
  }
  if (p < 0.001) {
    paste(label, decimal_text("< 0.001"))
  } else {
    paste(label, "=", format(signif(p, 2)))
  }
}

#' Classical results for one contrast
#' @noRd
frequentist_contrast <- function(fit, data, k, label, rope, trim, mass,
                                 family) {
  arms <- fit$arms
  if (!is.null(fit$matched)) {
    return(matched_proportion_test(fit, k, label, rope, mass))
  }
  if (family == "binomial") {
    return(proportion_test(arms, k, label, rope, mass))
  }
  y <- data[[fit$names$outcome]]
  if (nrow(arms) == 1) {
    reference <- fit$arms$reference_value[1] %||% 0
    return(dplyr::bind_rows(
      with_tost(
        student_one(y, reference, mass), one_sample_method(fit), label, rope
      ),
      if (!means_only(fit)) {
        with_tost(
          trimmed_one(y, reference, trim, mass), "Trimmed t", label, rope
        )
      }
    ))
  }
  g <- as.character(data[[fit$names$group]])
  reference <- arms$name[1]
  treatment <- arms$name[k + 1]
  x <- y[g == reference]
  z <- y[g == treatment]
  exposure <- fit$names$exposure
  if (family == "survival") {
    # Kaplan-Meier restricted mean of each arm with a grouped jackknife
    # standard error (Royston & Parmar, 2013).
    observed <- check_event(data, fit$names$event)
    keep_r <- g == reference
    keep_t <- g == treatment
    r <- km_rmst_jackknife(y[keep_r], observed[keep_r], fit$horizon)
    t <- km_rmst_jackknife(y[keep_t], observed[keep_t], fit$horizon)
    result <- t_summary(
      t$estimate - r$estimate, sqrt(r$se^2 + t$se^2),
      Inf, mass
    )
    return(with_tost(result, "Kaplan-Meier RMST", label, rope))
  }
  if (family == "count" && !is.null(exposure)) {
    # Counts per unit of exposure are a ratio of sums: the delta method
    # (Deng et al., 2018, eq. 6).
    e <- data[[exposure]]
    r <- ratio_parts(x, e[g == reference])
    t <- ratio_parts(z, e[g == treatment])
    result <- welch_summary(
      t$ratio - r$ratio, c(r$variance, t$variance), c(r$units, t$units), mass
    )
    return(with_tost(result, "Delta method ratio", label, rope))
  }
  covariates <- fit$names$covariates
  rows <- list(
    with_tost(welch_two(x, z, mass), "Welch t", label, rope)
  )
  # Trimmed means estimate the center, not the mean.
  if (family == "student" && !means_only(fit)) {
    rows <- c(rows, list(
      with_tost(yuen_two(x, z, trim, mass), "Yuen trimmed", label, rope)
    ))
  }
  if (length(covariates) > 0) {
    used <- regression_rows(fit, data, k)
    lin <- lin_regression(used$y, used$treated, used$x, mass, used$centre,
      interactions = !used$common
    )
    rows <- c(rows, list(with_tost(lin, regression_method(fit), label, rope)))
    if (!means_only(fit)) {
      treated <- used$treated
      adjusted <- cuped_outcome(used$y, used$x, treated, used$centre,
        common = used$common
      )
      cuped <- yuen_two(adjusted[!treated], adjusted[treated], trim, mass)
      # Yuen's error of the adjusted outcome takes the slopes as known; add
      # their error, which matters in small arms.
      slope_variance <- attr(adjusted, "slope_variance")
      if (is.finite(slope_variance)) {
        cuped <- t_summary(
          cuped$estimate, sqrt(cuped$se^2 + slope_variance), cuped$df, mass
        )
      }
      rows <- c(rows, list(
        with_tost(cuped, "Yuen trimmed, CUPED", label, rope)
      ))
    }
  }
  dplyr::bind_rows(rows)
}

# What the classical comparisons with covariates take from the two arms of a
# contrast. Covariates are centred at their mean over all arms, as in the t
# model: with more than two arms the mean of the two compared arms loses
# precision and the usual variance understates the error (Zhang et al., 2026,
# sec. 6, theorems 6.1 and 6.2). When the fit's arms share the slopes, so do
# the classical estimates.
regression_rows <- function(fit, data, k) {
  x <- suppressMessages(
    build_covariates(data, fit$names$covariates, fit$covariates)
  )
  x <- x[, fit$covariates$names %||% colnames(x), drop = FALSE]
  g <- as.character(data[[fit$names$group]])
  keep <- g %in% fit$arms$name[c(1, k + 1)]
  list(
    y = data[[fit$names$outcome]][keep],
    treated = g[keep] == fit$arms$name[k + 1],
    x = x[keep, , drop = FALSE],
    centre = colMeans(x[g %in% fit$arms$name, , drop = FALSE]),
    common = isTRUE(fit$covariates$common)
  )
}

#' Add the method, the contrast and the TOST p-value to a test result
#'
#' Two one-sided t tests of the difference against the lower and upper ROPE
#' limits, H01: difference <= lower and H02: difference >= upper; the TOST
#' p-value is the larger of the two one-sided p-values (Schuirmann, 1987,
#' p. 660; Lakens, 2017, eq. 3 for Welch's version).
#' @noRd
with_tost <- function(result, method, label, rope) {
  p_equivalence <- NA_real_
  if (!is.null(rope)) {
    p_lower <- stats::pt((result$estimate - rope[1]) / result$se, result$df,
      lower.tail = FALSE
    )
    p_upper <- stats::pt((result$estimate - rope[2]) / result$se, result$df)
    p_equivalence <- max(p_lower, p_upper)
  }
  tibble::tibble(
    contrast = label, method = method, estimate = result$estimate,
    lower = result$lower, upper = result$upper, p_value = result$p_value,
    p_equivalence = p_equivalence, se = result$se, df = result$df
  )
}

#' Interval and two-sided p-value from an estimate, its SE and its df
#' @noRd
t_summary <- function(estimate, se, df, mass) {
  q <- stats::qt((1 + mass) / 2, df)
  list(
    estimate = estimate, se = se, df = df,
    lower = estimate - q * se, upper = estimate + q * se,
    p_value = 2 * stats::pt(-abs(estimate / se), df)
  )
}

# Welch (1947): unpooled standard error and the Welch-Satterthwaite degrees
# of freedom (Lakens, 2017, eq. 4), from the variances of the two estimates
# and their numbers of rows.
welch_summary <- function(difference, variance, n, mass) {
  df <- sum(variance)^2 / sum(variance^2 / (n - 1))
  t_summary(difference, sqrt(sum(variance)), df, mass)
}

welch_two <- function(x, z, mass) {
  n <- c(length(x), length(z))
  variance <- c(stats::var(x), stats::var(z)) / n
  welch_summary(mean(z) - mean(x), variance, n, mass)
}

# Student's t test of one sample, or of the differences of pairs.
student_one <- function(y, reference, mass) {
  t_summary(
    mean(y) - reference, stats::sd(y) / sqrt(length(y)),
    length(y) - 1, mass
  )
}

#' Trimmed mean and the squared standard error of Yuen (1974, sec. 3,
#' pp. 166-167): g = floor(trim n) values are trimmed from each end, h =
#' n - 2g remain, and the squared standard error is the winsorized sum of
#' squared deviations over h (h - 1), written here as (n - 1) times the
#' winsorized variance over h (h - 1). The degrees of freedom of yuen_two()
#' are Yuen's Welch-type approximation.
#' @noRd
trimmed_parts <- function(y, trim) {
  n <- length(y)
  g <- floor(trim * n)
  sorted <- sort(y)
  winsorized <- pmin(pmax(sorted, sorted[g + 1]), sorted[n - g])
  h <- n - 2 * g
  list(
    mean = mean(sorted[(g + 1):(n - g)]),
    d = (n - 1) * stats::var(winsorized) / (h * (h - 1)),
    h = h
  )
}

yuen_two <- function(x, z, trim, mass) {
  a <- trimmed_parts(x, trim)
  b <- trimmed_parts(z, trim)
  df <- (a$d + b$d)^2 / (a$d^2 / (a$h - 1) + b$d^2 / (b$h - 1))
  t_summary(b$mean - a$mean, sqrt(a$d + b$d), df, mass)
}

# The trimmed t test of one sample (Tukey & McLaughlin, 1963), with the same
# trimmed mean and winsorized variance as Yuen's test of two.
trimmed_one <- function(y, reference, trim, mass) {
  a <- trimmed_parts(y, trim)
  t_summary(a$mean - reference, sqrt(a$d), a$h - 1, mass)
}

#' Difference of two proportions: Wald interval and the chi-squared test
#' without continuity correction
#' @noRd
proportion_test <- function(arms, k, label, rope, mass) {
  s <- arms$successes[c(1, k + 1)]
  n <- arms$n[c(1, k + 1)]
  p <- s / n
  estimate <- p[2] - p[1]
  se <- sqrt(sum(p * (1 - p) / n))
  q <- stats::qnorm((1 + mass) / 2)
  pooled <- sum(s) / sum(n)
  z <- estimate / sqrt(pooled * (1 - pooled) * sum(1 / n))
  result <- list(
    estimate = estimate, se = se, df = Inf,
    lower = estimate - q * se, upper = estimate + q * se,
    p_value = 2 * stats::pnorm(-abs(z))
  )
  with_tost(result, "Two proportions", label, rope)
}

# The difference that each pattern of a unit's 0/1 values gives, -1, 0 or 1.
matched_changes <- function(fit, k) {
  pattern <- seq_along(fit$matched$patterns) - 1
  bit <- function(j) as.numeric(bitwAnd(pattern, 2^(j - 1)) > 0)
  bit(k + 1) - bit(1)
}

#' Rates measured on the same units: the paired t test of the differences of
#' each unit's 0/1 values, -1, 0 or 1, from the counts of the patterns
#' @noRd
matched_proportion_test <- function(fit, k, label, rope, mass) {
  counts <- fit$matched$patterns
  d <- matched_changes(fit, k)
  n <- sum(counts)
  estimate <- sum(counts * d) / n
  variance <- sum(counts * (d - estimate)^2) / (n - 1)
  se <- sqrt(variance / n)
  df <- n - 1
  if (se == 0) {
    # No unit separates the arms: nothing to test.
    return(tibble::tibble(
      contrast = label, method = "Paired t", estimate = estimate,
      lower = estimate, upper = estimate, p_value = NA_real_,
      p_equivalence = NA_real_, se = 0, df = df
    ))
  }
  q <- stats::qt((1 + mass) / 2, df)
  result <- list(
    estimate = estimate, se = se, df = df,
    lower = estimate - q * se, upper = estimate + q * se,
    p_value = 2 * stats::pt(-abs(estimate / se), df)
  )
  with_tost(result, "Paired t", label, rope)
}

#' Regression of Lin (2013): the outcome on the treatment, the covariates
#' centred at `centre` and their interactions, with HC2 standard errors.
#' `centre` defaults to the mean of the rows given; with more than two arms
#' pass the mean over all arms. `interactions = FALSE` leaves the
#' interactions out, for one slope shared by the arms; the sandwich standard
#' error is consistent or asymptotically conservative either way (Lin, 2013,
#' p. 296 and theorem 2, p. 306).
#'
#' The degrees of freedom are those of Bell and McCaffrey (2002), a
#' Satterthwaite approximation for errors of one variance (Pustejovsky &
#' Tipton, 2018, eq. 11, with one row per cluster). With no covariates they
#' are Welch's for equal variances, so a small arm gives few of them however
#' large the other one is.
#'
#' `arm_spread = TRUE` has one variance of the residuals for each arm in place
#' of one for each row, as the model of best_fit() does, with the degrees of
#' freedom of Welch. With no covariates it is Welch's test.
#' @noRd
lin_regression <- function(y, treated, covariates, mass,
                           centre = colMeans(covariates),
                           interactions = TRUE, arm_spread = FALSE) {
  centred <- sweep(covariates, 2, centre)
  design <- cbind(1, treated, centred, if (interactions) treated * centred)
  fit <- stats::lm.fit(design, y)
  bread <- solve(crossprod(design))
  hat <- rowSums((design %*% bread) * design)
  # The square of the weight of each row in the coefficient of the treatment.
  square <- drop(design %*% bread[, 2])^2
  if (arm_spread) {
    arm <- rowsum(cbind(fit$residuals^2, 1 - hat, square), treated)
    return(welch_summary(
      unname(fit$coefficients[2]), arm[, 1] / arm[, 2] * arm[, 3],
      arm[, 2] + 1, mass
    ))
  }
  # The HC2 variance is the sum of weight times the squared residuals.
  weight <- square / (1 - hat)
  # The sum over all pairs of rows i, j of weight_i weight_j M_ij^2, with
  # M = I - H, from matrices of the size of the coefficients.
  product <- crossprod(design * sqrt(weight)) %*% bread
  pairs <- sum(weight^2 * (1 - 2 * hat)) + sum(product * t(product))
  t_summary(
    unname(fit$coefficients[2]), sqrt(sum(weight * fit$residuals^2)),
    sum(weight * (1 - hat))^2 / pairs, mass
  )
}

#' Outcome adjusted for covariates as in CUPED, with the slopes of each arm
#'
#' Subtracts the least-squares fit of the outcome on the covariates, centred
#' at `centre` (by default their mean over the rows given; with more than two
#' arms, the mean over all arms), using the slopes estimated within the
#' row's arm. The difference of the adjusted arm means equals the coefficient of
#' the interacted regression of Lin (2013, sec. 4.2). A pooled slope (Deng
#' et al., 2013) can lose precision against no adjustment when arms are
#' unequal and the treatment changes the slope (Lin, 2013, sec. 4.2, remark
#' v); Nubank reported this in simulations with a 90/10 split (Nubank
#' Experimentation Platform team, 2025, lesson 1). An arm with too
#' few rows for its own slopes uses the pooled ones. CUPED takes the slopes
#' as known; the variance their error adds to the difference of the
#' adjusted means is returned in the attribute `slope_variance`.
#'
#' Nubank Experimentation Platform team (2025, November 25). 3 lessons from
#' implementing controlled-experiment using pre-experiment data (CUPED) at
#' Nubank. *Building Nubank*. <https://building.nubank.com/3-lessons-from-
#' implementing-controlled-experiment-using-pre-experiment-data-cuped-at-
#' nubank/>
#' @param treated Logical vector, `TRUE` for the treatment arm; `NULL` uses
#'   one pooled slope for all rows.
#' @param common `TRUE` for one slope shared by the arms, fitted within the
#'   arms (an intercept per arm), as `best_fit()` does with few rows per
#'   covariate.
#' @noRd
cuped_outcome <- function(y, covariates, treated = NULL,
                          centre = colMeans(covariates), common = FALSE) {
  centred <- sweep(covariates, 2, centre)
  # Least-squares slopes of `columns` and their covariance.
  slopes_of <- function(design, y, columns) {
    fit <- stats::lm.fit(design, y)
    residual_df <- max(1, nrow(design) - fit$rank)
    inverse <- tryCatch(solve(crossprod(design)), error = function(e) NULL)
    covariance <- if (is.null(inverse)) {
      matrix(NA_real_, length(columns), length(columns))
    } else {
      sum(fit$residuals^2) / residual_df * inverse[columns, columns]
    }
    list(slopes = fit$coefficients[columns], covariance = covariance)
  }
  # The adjusted mean of a group of rows is its mean minus
  # slopes' (its covariate mean - centre); the error of the slopes adds
  # (that gap)' V (that gap) to the variance of the difference.
  added <- function(gap, covariance) drop(t(gap) %*% covariance %*% gap)
  p <- ncol(centred)
  if (common && !is.null(treated)) {
    shared <- slopes_of(cbind(1, treated, centred), y, 2 + seq_len(p))
    adjusted <- y - drop(centred %*% shared$slopes)
    gap <- colMeans(centred[treated, , drop = FALSE]) -
      colMeans(centred[!treated, , drop = FALSE])
    attr(adjusted, "slope_variance") <- added(gap, shared$covariance)
    return(adjusted)
  }
  pooled <- slopes_of(cbind(1, centred), y, 1 + seq_len(p))
  if (is.null(treated)) {
    return(y - drop(centred %*% pooled$slopes))
  }
  adjusted <- y
  extra <- 0
  for (arm in c(FALSE, TRUE)) {
    rows <- treated == arm
    used <- pooled
    if (sum(rows) > p + 1) {
      own <- slopes_of(
        cbind(1, centred[rows, , drop = FALSE]), y[rows], 1 + seq_len(p)
      )
      if (!anyNA(own$slopes)) {
        used <- own
      }
    }
    adjusted[rows] <- y[rows] -
      drop(centred[rows, , drop = FALSE] %*% used$slopes)
    extra <- extra +
      added(colMeans(centred[rows, , drop = FALSE]), used$covariance)
  }
  attr(adjusted, "slope_variance") <- extra
  adjusted
}

# The name of the regression row: Lin's interacted regression, or the one
# with slopes shared by the arms when the fit shares them.
regression_method <- function(fit) {
  if (isTRUE(fit$covariates$common)) {
    "Regression, shared slopes (HC2)"
  } else {
    "Lin regression (HC2)"
  }
}

# The name of the t test of one group, or of the differences of pairs.
one_sample_method <- function(fit) {
  if (is_paired(fit)) "Paired t" else "One-sample t"
}

#' Classical decision on the terms of best_decide()
#'
#' One-sided tests against the ROPE limits decide "better" or "worse" (the
#' difference lies beyond a limit), TOST decides "equivalent" (inside both
#' limits), each at level alpha; tests against a bound and TOST are
#' described by Lakens (2017, p. 2). The direction of "better" comes from
#' the fit.
#' @noRd
classical_decision <- function(rows, rope, alpha, better) {
  if (is.null(rope)) {
    return(rep(NA_character_, nrow(rows)))
  }
  above <- stats::pt((rows$estimate - rope[2]) / rows$se, rows$df,
    lower.tail = FALSE
  ) < alpha
  below <- stats::pt((rows$estimate - rope[1]) / rows$se, rows$df) < alpha
  equivalent <- rows$p_equivalence < alpha
  higher_is_better <- !identical(better, "lower")
  ifelse(above, if (higher_is_better) "better" else "worse",
    ifelse(below, if (higher_is_better) "worse" else "better",
      ifelse(equivalent, "equivalent", "undecided")
    )
  )
}
