# Do the rows of one user, store or day resemble each other? Every family
# takes the rows as independent. When each cluster brings several rows that are
# alike, the data hold less information than the number of rows says and every
# interval is too narrow.

# Variance of the difference in means with the rows grouped in clusters over
# the variance with independent rows (the design effect; Kish, 1965, and Deng
# et al., 2018, for the users of a test). With u_i the deviation of row i from
# the mean of its arm, s_i = 1 / n for the treatment and -1 / n for the
# reference, and U_c the sum of s_i u_i in cluster c,
#
#   effect = sum_c U_c^2 / sum_i (s_i u_i)^2.
#
# A cluster with rows in both arms, such as a day, can make it smaller than 1.
# With independent rows the numerator minus the denominator has mean zero and
# variance 2 sum_c sum_{i != j} v_i v_j, with v_i = s_i^2 sigma_k^2, so their
# ratio is a z statistic.
design_effect <- function(y, arm, cluster) {
  arms <- unique(arm)
  signed <- numeric(length(y))
  variance <- numeric(length(y))
  for (a in arms) {
    own <- arm == a
    n <- sum(own)
    sign <- if (a == arms[1]) -1 else 1
    u <- (y[own] - mean(y[own])) * sqrt(n / max(1, n - 1))
    signed[own] <- sign * u / n
    variance[own] <- mean(u^2) / n^2
  }
  by_cluster <- rowsum(
    cbind(signed, signed^2, variance, variance^2, 1), cluster,
    reorder = FALSE
  )
  excess <- sum(by_cluster[, 1]^2) - sum(by_cluster[, 2])
  noise <- sqrt(2 * sum(by_cluster[, 3]^2 - by_cluster[, 4]))
  list(
    effect = sum(by_cluster[, 1]^2) / sum(by_cluster[, 2]),
    z = if (noise > 0) excess / noise else 0,
    clusters = nrow(by_cluster), rows = length(y),
    repeated = any(by_cluster[, 5] > 1)
  )
}

# The row of best_assumptions() about independent rows, answered with the
# data. With more than two arms the worst comparison counts.
assumption_clusters <- function(fit, data, cluster, statement) {
  id <- data[[cluster]]
  if (anyNA(id)) {
    best2_abort(
      "{.var {cluster}} has {sum(is.na(id))} missing value{?s}.",
      class = "best2_error_missing_values"
    )
  }
  rows <- outcome_and_arm(fit, data)
  y <- rows$y
  arm <- rows$arm
  others <- if (nrow(fit$arms) == 1) fit$arms$name else fit$arms$name[-1]
  tests <- lapply(others, function(a) {
    keep <- arm %in% c(fit$arms$name[1], a)
    design_effect(y[keep], arm[keep], id[keep])
  })
  worst <- tests[[which.max(vapply(tests, `[[`, numeric(1), "z"))]]
  bad <- worst$z > stats::qnorm(0.999) && worst$effect > 1
  few <- worst$repeated && worst$clusters < defaults$few_clusters
  # A paired design: most clusters have one row in each arm.
  counts <- table(match(id, unique(id)), arm)
  shared <- ncol(counts) > 1 && max(counts) == 1 &&
    mean(rowSums(counts) > 1) > 0.5
  wider <- sqrt(worst$effect)
  text <- if (!worst$repeated) {
    paste0("Each ", cluster, " has one row.")
  } else {
    paste0(
      count_text(worst$rows), " rows of ",
      count_text(worst$clusters), " values of ", cluster,
      ". The variance of the difference is ", signif(worst$effect, 2),
      " times that of independent rows.",
      if (bad) {
        paste0(
          " Rows of the same ", cluster, " are alike, so the interval should ",
          "be ", signif(wider, 2), " times as wide."
        )
      } else if (few) {
        paste0(
          " Chance explains that, but ", worst$clusters, " values of ", cluster,
          " are too few to find a dependence that matters."
        )
      } else {
        " Chance explains that, so the rows can be taken as independent."
      },
      if (bad && few) {
        paste0(
          " With only ", worst$clusters, " values of ", cluster,
          " even this is a rough guess."
        )
      }
    )
  }
  if (shared) {
    return(assumption_row(
      statement, "warning",
      paste0(
        "Each ", cluster, " has one row in each arm, so this is a paired ",
        "design analysed as separate units. The variance of the difference ",
        "within pairs is ", signif(worst$effect, 2), " times the one this ",
        "fit takes."
      ),
      "Imbens & Rubin (2015, ch. 10)",
      fix = paste0(
        "Compare within each ", cluster, ": best_fit(pair = ", cluster, ")."
      ),
      see = "?best_fit, argument pair"
    ))
  }
  assumption_row(
    statement, if (bad) "warning" else if (few) "confirm" else "ok", text,
    if (few && !bad) "Cameron & Miller (2015)" else "Deng et al. (2018)",
    fix = paste0(
      "Fit one row per ", cluster, ". best_aggregate(data, ", cluster, ", ",
      fit$names$group %||% "group", ", ", fit$names$outcome,
      ") adds the rows up, and best_ratio() compares a ratio such as ",
      "revenue per session."
    ),
    see = "best_check_data(data, group, unit = )"
  )
}

# The row about the covariates, answered by comparing the arms on them.
assumption_balance <- function(fit, data) {
  balance <- check_balance(fit, data)
  bad <- balance$status == "warning"
  assumption_row(
    "Covariates were measured before assignment.",
    if (any(bad)) "warning" else "ok",
    if (any(bad)) {
      paste0(
        "The arms differ in ", paste(balance$arm[bad], collapse = ", "),
        " by more than chance explains. A covariate that the treatment can ",
        "change biases the adjusted difference."
      )
    } else {
      paste(
        "The arms are alike in every covariate, as random assignment gives.",
        "Make sure that they were measured before it all the same: a change",
        "too small to see can also bias the difference."
      )
    },
    "Lin (2013)",
    fix = "Use values from before the test, or leave the covariate out.",
    see = "best_check(fit, data)"
  )
}

# References -------------------------------------------------------------------
#
# Cameron, A. C., & Miller, D. L. (2015). A practitioner's guide to
# cluster-robust inference. Journal of Human Resources, 50(2), 317-372.
# https://doi.org/10.3368/jhr.50.2.317
#
# Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in metric
# analytics: A practical guide with novel ideas. KDD '18, 233-242.
# https://doi.org/10.1145/3219819.3219919
#
# Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics,
# social, and biomedical sciences. Cambridge University Press.
# https://doi.org/10.1017/CBO9781139025751
#
# Kish, L. (1965). Survey sampling. Wiley.
