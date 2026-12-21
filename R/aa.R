#' Simulated A/A tests on your own data
#'
#' Before an A/B test, check that the metric behaves when there is no
#' effect. `best_aa()` splits historical data (or the control arm of a past
#' test) into two random arms many times, runs the test on each split, and
#' checks what must hold when the arms are the same: tests come out
#' significant at the rate `alpha`, and p-values are spread evenly between 0
#' and 1. A metric that fails is a metric whose A/B results can't be
#' trusted as they are. Microsoft found 10% to 15% of metrics failing such
#' checks in a typical product (Mitchell et al., 2020), and Twitch runs them
#' before experiments on skewed metrics (Sherman & Singh, 2021).
#'
#' All the splits use the same rows. Given those rows the splits are
#' independent, so the binomial and the uniformity tests are valid for one
#' question: does Welch's test keep its level when *these* rows are assigned at
#' random? They say nothing about other samples of the same metric. With light
#' tails that makes no difference: over 120 data sets of each kind, the rates
#' differed by what independent tests would give. With a long tail the rate
#' depends on the few largest values of the sample, and it differed by three to
#' four times as much (`validation/zeros.R`). There, repeat the check on data of
#' another period.
#'
#' The data themselves explain most failures, and `best_aa()` names the
#' cause it finds:
#'
#' * One value holds most of the spread. Whichever arm it falls in, the
#'   difference and its standard error both come from that value, so the t
#'   statistic is near 1 in size and the p-values gather near
#'   \eqn{2(1 - \Phi(1)) = 0.32}{2(1 - Phi(1)) = 0.32}: tests never fire,
#'   and real effects are hidden.
#' * Two values hold most of the spread: the p-values form two clusters.
#' * Rare events: few rows differ from the most common value, so the
#'   p-values take few distinct values.
#'
#' Capping extreme values, a log scale, or the Student-t model of
#' [best_fit()], which gives outliers little weight, are the usual fixes;
#' run `best_aa()` again on the changed metric. Cap at a percentile of all
#' rows together, fixed before the test, never within each arm: removing
#' outliers arm by arm gave false positive rates up to 43% (`r "Andr\u00e9"`,
#' 2022, cited by Kohavi et al., 2022, sec. 6). `method = "model"` runs
#' best2's own fit and [best_decide()] on each split, which checks the rate
#' of false decisions of the rule you will use.
#'
#' @section Formulas:
#' Each split assigns `round(split * n)` rows, chosen at random, to arm B.
#' With arm means \eqn{\bar y_A, \bar y_B}{ybar_A, ybar_B}, variances
#' \eqn{s_A^2, s_B^2}{s_A^2, s_B^2} and sizes \eqn{n_A, n_B}, Welch's
#' statistic is \eqn{t = (\bar y_B - \bar y_A)/\sqrt{s_A^2/n_A +
#' s_B^2/n_B}}{t = (ybar_B - ybar_A) / sqrt(s_A^2/n_A + s_B^2/n_B)}
#' (Welch, 1947). Under no effect the p-values are uniform: the
#' Kolmogorov-Smirnov test compares them with the uniform distribution, and
#' with \eqn{k} of \eqn{S} splits significant, the false positive rate has
#' posterior \eqn{\mathrm{Beta}(1 + k, 1 + S - k)}{Beta(1 + k, 1 + S - k)}
#' under a uniform prior, reported with its 95% HDI, and a binomial test
#' against `alpha`. The share of the spread held by the largest values is
#' \eqn{\max_i (y_i - \bar y)^2 / \sum_i (y_i - \bar y)^2}{max of (y_i -
#' ybar)^2 over the sum of (y_i - ybar)^2}; when it nears 1, the value
#' \eqn{v} dominates both the difference, about \eqn{\pm v/n_{arm}}{+/- v /
#' n_arm}, and its standard error, about \eqn{|v|/n_{arm}}{|v| / n_arm}, so
#' \eqn{|t| \approx 1}{|t| near 1}.
#'
#' @param data A data frame with one row per unit, from before the test.
#' @param outcome Numeric column with the metric.
#' @param n_sims Number of random splits. Default 200 (Mitchell et al.,
#'   2020).
#' @param split Share of rows in the second arm. Default 0.5.
#' @param alpha Significance level of the classical test. Default 0.05.
#' @param method `"welch"` (default) runs Welch's t test on each split, in
#'   a fraction of a second for most data. `"model"` also fits best2's
#'   Student-t model and applies [best_decide()] with `rope`, which takes a
#'   second or more per split; the fits are shared out among the cores.
#' @param rope Region of practical equivalence for `method = "model"`.
#' @param seed Integer seed for the splits.
#' @returns An object of class `best2_aa`: a list with `sims` (a tibble
#'   with one row per split: `estimate`, `p_value`, and with `method =
#'   "model"` the `decision` and `p_higher`), `false_positive_rate`, its
#'   `interval` (95% HDI), `binomial_p` (against `alpha`), `uniformity_p`
#'   (Kolmogorov-Smirnov), `causes` (a tibble of the causes found) and the
#'   settings. `autoplot()` draws the p-values against the uniform.
#' @references
#' Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21). p-Values for
#' your p-values: Validating metric trustworthiness by simulated A/A tests.
#' *Microsoft Research blog, Experimentation Platform*.
#' <https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>
#'
#' `r "Andr\u00e9"`, Q. (2022). Outlier exclusion procedures must be blind to
#' the researcher's hypothesis. *Journal of Experimental Psychology:
#' General, 151*(1), 213-223. \doi{10.1037/xge0001069}
#'
#' Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
#' busters: Common misunderstandings in online controlled experiments. In
#' *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and
#' Data Mining* (pp. 3168-3177). \doi{10.1145/3534678.3539160}
#'
#' Sherman, J., & Singh, J. (2021, November 4). Simulated bootstrapped A/A
#' tests. *Twitch blog*.
#' <https://blog.twitch.tv/en/2021/11/04/simulated-bootstrapped-aa-tests-1/>
#'
#' Welch, B. L. (1947). The generalization of "Student's" problem when
#' several different population variances are involved. *Biometrika,
#' 34*(1-2), 28-35. \doi{10.1093/biomet/34.1-2.28}
#' @family checks
#' @export
#' @examples
#' # Minutes to check out, before the test
#' aa <- best_aa(checkout, minutes_before, n_sims = 100, seed = 1)
#' aa
#' autoplot(aa)
#'
#' # One extreme value: tests never fire
#' spiky <- data.frame(y = c(stats::rnorm(999), 500))
#' best_aa(spiky, y, n_sims = 100, seed = 1)
best_aa <- function(data,
                    outcome,
                    n_sims = 200,
                    split = 0.5,
                    alpha = 0.05,
                    method = c("welch", "model"),
                    rope = NULL,
                    seed = NULL) {
  check_data_frame(data)
  method <- rlang::arg_match(method)
  outcome <- names(tidyselect::eval_select(
    rlang::enquo(outcome), data,
    allow_rename = FALSE
  ))
  if (length(outcome) != 1) {
    best2_abort(
      "{.arg outcome} must select one column.",
      class = "best2_error_bad_argument"
    )
  }
  y <- data[[outcome]]
  check_outcome(y, outcome)
  y <- as.numeric(y)
  check_count(n_sims, "n_sims")
  check_mass(split, "split")
  check_mass(alpha, "alpha")
  seed <- check_seed(seed)
  n <- length(y)
  n_b <- round(split * n)
  if (n_b < 2 || n - n_b < 2) {
    best2_abort(
      "Each arm needs at least 2 rows; {.arg data} has {n}.",
      class = "best2_error_too_few_rows"
    )
  }
  if (stats::sd(y) == 0) {
    best2_abort(
      c(
        "{.var {outcome}} is constant, so there is nothing to test.",
        "i" = "Every split gives a difference of exactly 0."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (method == "model") {
    rope <- check_rope(rope)
    if (is.null(rope)) {
      best2_abort(
        "{.code method = \"model\"} needs a {.arg rope} for the decisions.",
        class = "best2_error_no_rope"
      )
    }
  }
  sims <- with_package_seed(seed, welch_splits(y, n_b, n_sims))
  if (method == "model") {
    splits <- with_package_seed(seed, lapply(seq_len(n_sims), function(i) {
      sample.int(n, n_b)
    }))
    sims <- dplyr::bind_cols(sims, model_splits(y, splits, rope, seed))
  }
  significant <- sum(sims$p_value < alpha)
  out <- list(
    sims = sims,
    outcome = outcome,
    n = n,
    split = split,
    alpha = alpha,
    method = method,
    rope = rope,
    false_positive_rate = significant / n_sims,
    interval = beta_hdi(1 + significant, 1 + n_sims - significant),
    binomial_p = stats::binom.test(significant, n_sims, alpha)$p.value,
    uniformity_p = suppressWarnings(
      stats::ks.test(sims$p_value, "punif")$p.value
    ),
    causes = aa_causes(y)
  )
  class(out) <- "best2_aa"
  out
}

# Welch's test on every split from running sums, so a split costs one pass
# over the rows of arm B. Each split is drawn, used and dropped: keeping 200
# of them takes 400 MB with a million rows.
welch_splits <- function(y, n_b, n_sims) {
  # Centred first: sums of squares of values far from zero lose precision.
  y <- y - mean(y)
  n <- length(y)
  total <- sum(y)
  total_sq <- sum(y^2)
  n_a <- n - n_b
  tick <- start_progress(n_sims, "Splitting the data into A/A tests")
  rows <- lapply(seq_len(n_sims), function(i) {
    tick()
    b <- sample.int(n, n_b)
    sum_b <- sum(y[b])
    sq_b <- sum(y[b]^2)
    mean_b <- sum_b / n_b
    mean_a <- (total - sum_b) / n_a
    var_b <- (sq_b - n_b * mean_b^2) / (n_b - 1)
    var_a <- (total_sq - sq_b - n_a * mean_a^2) / (n_a - 1)
    se2 <- pmax(var_a, 0) / n_a + pmax(var_b, 0) / n_b
    estimate <- mean_b - mean_a
    if (se2 <= 0) {
      return(c(estimate, 1))
    }
    df <- se2^2 / ((var_a / n_a)^2 / (n_a - 1) + (var_b / n_b)^2 / (n_b - 1))
    t <- estimate / sqrt(se2)
    c(estimate, 2 * stats::pt(-abs(t), df))
  })
  values <- do.call(rbind, rows)
  tibble::tibble(
    sim = seq_len(n_sims),
    estimate = values[, 1],
    p_value = values[, 2]
  )
}

# best2's fit and decision on every split.
model_splits <- function(y, splits, rope, seed) {
  n <- length(y)
  fit_one <- function(i, sampler) {
    group <- rep("A", n)
    group[splits[[i]]] <- "B"
    data <- data.frame(y = y, g = factor(group, levels = c("A", "B")))
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, !!rlang::sym("y"), !!rlang::sym("g"),
      rope = rope, sampler = sampler, seed = seed + i
    )))
    decision <- withr::with_options(
      list(best2.peeking = FALSE),
      suppressMessages(best_decide(fit))
    )
    c(
      decision = decision$decision,
      p_higher = mean(fit$draws$difference > 0)
    )
  }
  values <- map_fits(seq_along(splits), fit_one, best_sampler(),
    label = "Fitting simulated A/A tests"
  )
  tibble::tibble(
    decision = vapply(values, `[[`, character(1), "decision"),
    p_higher = as.numeric(vapply(values, `[[`, character(1), "p_higher"))
  )
}

#' Causes of a failing A/A check found in the data
#' @noRd
aa_causes <- function(y) {
  deviation <- (y - mean(y))^2
  total <- sum(deviation)
  first <- which.max(deviation)
  share_1 <- deviation[first] / total
  share_2 <- share_1 + max(deviation[-first]) / total
  runs <- rle(sort(y))
  common <- runs$values[which.max(runs$lengths)]
  differ <- length(y) - max(runs$lengths)
  causes <- list()
  if (share_1 > 0.5) {
    causes$one_value <- paste0(
      "One value holds ", format_percent(share_1), " of the spread, so ",
      "every split's t statistic is near 1 in size and p-values gather ",
      "near 0.32. Cap extreme values or use a log scale."
    )
  } else if (share_2 > 0.5) {
    causes$two_values <- paste0(
      "Two values hold ", format_percent(share_2), " of the spread, so ",
      "the p-values form two clusters. Cap extreme values or use a log ",
      "scale."
    )
  }
  if (differ < 30) {
    causes$rare <- paste0(
      "Only ", differ, " rows differ from the most common value (",
      format(common), "), so the p-values take few distinct values. ",
      "Collect more rows or test a more frequent event."
    )
  }
  tibble::tibble(
    cause = names(causes) %||% character(),
    detail = unlist(causes, use.names = FALSE) %||% character()
  )
}

#' @export
print.best2_aa <- function(x, ...) {
  sims <- nrow(x$sims)
  cat(ui_strong(paste0(
    "Simulated A/A tests of ", x$outcome, ": ", sims, " random splits of ",
    format(x$n, big.mark = ","), " rows"
  )), "\n\n", sep = "")
  expected <- format_percent(x$alpha)
  cat(
    "  Significant at ", x$alpha, ": ",
    format_percent(x$false_positive_rate), " (95% HDI ",
    format_percent(x$interval[1]), " to ", format_percent(x$interval[2]),
    "), expected ", expected, "; binomial test p = ",
    signif(x$binomial_p, 2), "\n",
    sep = ""
  )
  cat(
    "  Uniform p-values (Kolmogorov-Smirnov): p = ",
    signif(x$uniformity_p, 2), "\n",
    sep = ""
  )
  if ("decision" %in% names(x$sims)) {
    decided <- mean(x$sims$decision %in% c("better", "worse"))
    cat(
      "  best_decide() declared a difference in ", format_percent(decided),
      " of the splits\n",
      sep = ""
    )
  }
  fails <- x$binomial_p < 0.01 || x$uniformity_p < 0.01
  cat(ui_muted(
    "  All the splits use these rows; another sample can behave differently."
  ), "\n", sep = "")
  cat("\n")
  if (!fails && nrow(x$causes) == 0) {
    cat(ui_good(paste(
      cli::symbol$tick,
      "The metric behaves as it should when there is no effect."
    )), "\n", sep = "")
  } else {
    if (fails) {
      cat(ui_bad(paste(
        "!", "The metric does not behave as it should when there is no",
        "effect, so A/B results on it can't be trusted as they are."
      )), "\n", sep = "")
    }
    for (detail in x$causes$detail) {
      cat(ui_warn(paste("!", detail)), "\n", sep = "")
    }
  }
  invisible(x)
}

#' @export
autoplot.best2_aa <- function(object,
                              style = getOption("best2.style", "modern"),
                              ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  sims <- object$sims
  bins <- 20
  expected <- nrow(sims) / bins
  ggplot2::ggplot(sims, ggplot2::aes(.data$p_value)) +
    ggplot2::geom_histogram(
      breaks = seq(0, 1, length.out = bins + 1),
      fill = style$treatment, color = style$paper, alpha = 0.85
    ) +
    ggplot2::geom_hline(
      yintercept = expected, linetype = "22", color = style$ink
    ) +
    ggplot2::annotate(
      "text",
      x = 1, y = expected,
      label = "expected count with no effect (uniform p-values)",
      hjust = 1, vjust = -0.6, size = 3.3, color = style$ink
    ) +
    ggplot2::scale_x_continuous(breaks = seq(0, 1, 0.2)) +
    ggplot2::labs(
      title = paste0(
        "Simulated A/A tests of ", object$outcome, ": ",
        format_percent(object$false_positive_rate), " significant at ",
        object$alpha
      ),
      subtitle = wrap_text(paste0(
        "Bars: p-values of Welch's t test in ", nrow(sims),
        " random splits of the same data. With no effect they spread ",
        "evenly; a pile-up shows a metric whose results can't be trusted ",
        "as they are (Kolmogorov-Smirnov p = ",
        signif(object$uniformity_p, 2), ")."
      )),
      x = "p-value",
      y = "Splits",
      alt = paste0(
        "Histogram of p-values from ", nrow(sims),
        " simulated A/A tests against the uniform count."
      )
    ) +
    theme_best(style)
}
