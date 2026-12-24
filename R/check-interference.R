#' Test for interference between units
#'
#' An A/B test assumes that each unit's outcome depends only on its own
#' arm. On a social network or in a marketplace that fails: a user in the
#' treatment changes what users in the reference see, or competes with them
#' for the same items, and the estimate is biased (Imbens & Rubin, 2015,
#' sec. 1.6.1). Saveski et al. (2017) test for it by running the same change
#' twice at once on two random halves of the population: once randomized by
#' unit, and once randomized by cluster, groups of connected units that
#' share an arm, so that spillover stays inside each arm. Without
#' interference both designs estimate the same effect; a gap between them
#' is evidence of interference.
#'
#' `best_check_interference()` takes the two fits, one from each design,
#' and tests the gap between their estimates. Fit the cluster design with
#' one row per cluster (see [best_aggregate()]) and an outcome on the same
#' scale as the unit design, such as the cluster's mean per user.
#'
#' @section Formulas:
#' With posterior means \eqn{\hat\delta_u}{d_u} and \eqn{\hat\delta_c}{d_c}
#' and posterior variances \eqn{v_u} and \eqn{v_c} of the two differences,
#' from independent halves of the population,
#' \deqn{z = \frac{\hat\delta_c - \hat\delta_u}{\sqrt{v_u + v_c}},}{z = (d_c
#'   - d_u) / sqrt(v_u + v_c),}
#' compared with the standard normal (Saveski et al., 2017).
#'
#' @param unit_fit Fit from the half randomized by unit.
#' @param cluster_fit Fit from the half randomized by cluster.
#' @param alpha Level of the test. Default 0.05.
#' @returns A tibble of class `best2_interference` with `unit_estimate`,
#'   `cluster_estimate`, `gap`, `z`, `p_value` and `interference` (`TRUE`
#'   when `p_value` is below `alpha`).
#' @references
#' Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
#' social, and biomedical sciences: An introduction*. Cambridge University
#' Press. \doi{10.1017/CBO9781139025751}
#'
#' Saveski, M., Pouget-Abadie, J., Saint-Jacques, G., Duan, W., Ghosh, S.,
#' Xu, Y., & Airoldi, E. M. (2017). Detecting network effects: Randomizing
#' over randomized experiments. In *Proceedings of the 23rd ACM SIGKDD
#' International Conference on Knowledge Discovery and Data Mining* (pp.
#' 1027-1035). \doi{10.1145/3097983.3098192}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' users <- data.frame(
#'   arm = rep(c("old", "new"), each = 500),
#'   minutes = c(rnorm(500, 10), rnorm(500, 9.6))
#' )
#' # Clusters: spillover inside the treated clusters adds to the effect
#' clusters <- data.frame(
#'   arm = rep(c("old", "new"), each = 100),
#'   minutes = c(rnorm(100, 10, 0.5), rnorm(100, 9.2, 0.5))
#' )
#' unit_fit <- best_fit(users, minutes, arm, reference = "old", seed = 1)
#' cluster_fit <- best_fit(clusters, minutes, arm, reference = "old", seed = 1)
#' best_check_interference(unit_fit, cluster_fit)
#' }
best_check_interference <- function(unit_fit, cluster_fit, alpha = 0.05) {
  check_result(unit_fit)
  check_result(cluster_fit)
  check_mass(alpha, "alpha")
  if (nrow(unit_fit$arms) != 2 || nrow(cluster_fit$arms) != 2) {
    best2_abort(
      "Both fits must compare two arms.",
      class = "best2_error_unsupported"
    )
  }
  u <- contrast_draws(unit_fit, 1)$difference
  c <- contrast_draws(cluster_fit, 1)$difference
  gap <- mean(c) - mean(u)
  se <- sqrt(stats::var(u) + stats::var(c))
  z <- gap / se
  p <- 2 * stats::pnorm(-abs(z))
  out <- tibble::tibble(
    unit_estimate = mean(u),
    cluster_estimate = mean(c),
    gap = gap,
    z = z,
    p_value = p,
    interference = p < alpha
  )
  out <- result_table(out, "best2_interference")
  out
}

#' @export
print.best2_interference <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  line <- paste0(
    "Randomized by unit: ", signif(x$unit_estimate, 3),
    "; by cluster: ", signif(x$cluster_estimate, 3), " (gap ",
    signif(x$gap, 3), ", ", format_p(x$p_value, "p"), ")."
  )
  cat(line, "\n", sep = "")
  if (x$interference) {
    cat(ui_bad(paste(
      "! The designs disagree: units affect each other, so the estimate",
      "randomized by unit is biased. Trust the cluster design."
    )), "\n", sep = "")
  } else {
    cat(ui_good(paste(
      cli::symbol$tick, "The designs agree: no evidence of interference."
    )), "\n", sep = "")
  }
  invisible(x)
}
