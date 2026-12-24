#' Rank the arms of a test with several arms
#'
#' With three or more arms the question is often which one to ship, not
#' how each differs from the reference. `best_rank()` reads the posterior of
#' every arm's center together and gives, for each arm, the probability
#' that it is the best, its expected rank, and the probability that it is
#' within the ROPE of the best arm: when several arms are close, any of
#' them may be shipped, and the last column says which. The pairwise
#' probabilities, that each arm beats each other, are in the attribute
#' `pairwise`, and `autoplot()` draws them.
#'
#' Ranks summarise the joint posterior, so they account for the
#' uncertainty of every arm at once, which separate comparisons with the
#' reference do not. The expected rank is the posterior mean of each
#' arm's rank (Laird & Louis, 1989).
#'
#' @section Formulas:
#' With \eqn{\mu_k^{(s)}}{mu_k^(s)} the center of arm \eqn{k} in draw
#' \eqn{s}, oriented so that larger is better, and \eqn{r_k^{(s)}}{r_k^(s)}
#' its rank in that draw (1 for the best),
#' \deqn{P(\text{best}_k) = \frac{1}{S}\sum_s 1[r_k^{(s)} = 1], \qquad
#'   E[r_k] = \frac{1}{S}\sum_s r_k^{(s)},}{P(best_k) = mean over draws of
#'   1[r_k = 1],  E[r_k] = mean over draws of r_k,}
#' and with the ROPE width \eqn{w} on the better side,
#' \eqn{P(\max_j \mu_j - \mu_k \le w)}{P(max_j mu_j - mu_k <= w)} is the
#' probability that arm \eqn{k} is within the ROPE of the best.
#'
#' @param fit A fit from [best_fit()] with two or more arms.
#' @param rope ROPE in outcome units; its limit on the better side sets how
#'   close to the best an arm must be. Defaults to the fit's.
#' @param fdr Optional target for the share of selected arms that don't beat
#'   the reference by more than the ROPE. Arms are taken in decreasing order
#'   of that probability while the estimated false share of the selection
#'   stays at or below `fdr` (Koenker & Gu, 2026, prop. 7.4).
#' @param capacity Optional largest number of arms that can be selected,
#'   such as the number of variants a team can maintain.
#' @returns A tibble of class `best2_rank` with one row per arm: `arm`,
#'   `median` (center), `p_best`, `expected_rank`, `p_near_best` and
#'   `p_beats_reference` (`NA` without a ROPE), and with `fdr` or
#'   `capacity`, `selected`; sorted by expected rank. The attribute
#'   `pairwise` is the matrix of probabilities that the arm of the row beats
#'   the arm of the column.
#' @references
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Laird, N. M., & Louis, T. A. (1989). Empirical Bayes ranking methods.
#' *Journal of Educational Statistics, 14*(1), 29-46.
#' \doi{10.3102/10769986014001029}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' layouts <- data.frame(
#'   layout = rep(c("A", "B", "C", "D"), each = 300),
#'   minutes = rnorm(1200, rep(c(10, 9.6, 9.5, 10.2), each = 300), 2)
#' )
#' fit <- best_fit(layouts, minutes, layout,
#'   reference = "A", rope = 0.2, better = "lower", seed = 1
#' )
#' ranks <- best_rank(fit)
#' ranks
#' autoplot(ranks)
#' }
best_rank <- function(fit, rope = fit$rope, fdr = NULL, capacity = NULL) {
  check_result(fit)
  arms <- fit$arms
  if (nrow(arms) < 2) {
    best2_abort(
      "{.fn best_rank} needs two or more arms.",
      class = "best2_error_unsupported"
    )
  }
  rope <- check_rope(rope)
  names <- variable_names(nrow(arms))
  centers <- vapply(
    names$mu, function(v) fit$draws[[v]],
    numeric(posterior::ndraws(fit$draws))
  )
  if (is.null(dim(centers))) {
    centers <- matrix(centers, nrow = 1)
  }
  colnames(centers) <- arms$name
  sign <- if (fit$better == "higher") 1 else -1
  oriented <- sign * centers
  ranks <- t(apply(-oriented, 1, rank, ties.method = "average"))
  near <- if (is.null(rope)) {
    rep(NA_real_, nrow(arms))
  } else {
    width <- if (sign > 0) rope[2] else -rope[1]
    best <- apply(oriented, 1, max)
    colMeans((best - oriented) <= width)
  }
  k <- nrow(arms)
  pairwise <- matrix(NA_real_, k, k, dimnames = list(arms$name, arms$name))
  for (i in seq_len(k)) {
    for (j in seq_len(k)) {
      if (i != j) pairwise[i, j] <- mean(oriented[, i] > oriented[, j])
    }
  }
  beats <- if (is.null(rope)) {
    rep(NA_real_, k)
  } else {
    width <- if (sign > 0) rope[2] else -rope[1]
    gain <- oriented[, -1, drop = FALSE] - oriented[, 1]
    c(NA_real_, colMeans(gain > width))
  }
  out <- tibble::tibble(
    arm = arms$name,
    median = apply(centers, 2, stats::median),
    p_best = colMeans(ranks == 1),
    expected_rank = colMeans(ranks),
    p_near_best = near,
    p_beats_reference = beats
  )
  if (!is.null(fdr) || !is.null(capacity)) {
    out$selected <- select_arms(beats, fdr, capacity, rope)
  }
  order <- order(out$expected_rank)
  out <- out[order, ]
  attr(out, "pairwise") <- pairwise[order, order]
  attr(out, "outcome") <- fit$names$outcome
  attr(out, "better") <- fit$better
  attr(out, "matched") <- !is.null(fit$matched)
  out <- result_table(out, "best2_rank")
  out
}

#' @export
print.best2_rank <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  cat(ui_strong(paste0(
    "Arms ranked by ", attr(x, "outcome"), " (", attr(x, "better"),
    " is better)"
  )), "\n\n", sep = "")
  width <- max(nchar(x$arm))
  for (i in seq_len(nrow(x))) {
    near <- if (is.na(x$p_near_best[i])) {
      ""
    } else {
      paste0(", within the ROPE of the best ", format_percent(x$p_near_best[i]))
    }
    cat(
      "  ", formatC(x$arm[i], width = -width), "  ",
      progress_bar(x$p_best[i], 20), " best ",
      formatC(format_percent(x$p_best[i]), width = 4),
      ui_muted(paste0(
        ", expected rank ", sprintf("%.1f", x$expected_rank[i]), near
      )), "\n",
      sep = ""
    )
  }
  top <- which.max(x$p_best)
  hints <- c(
    if (x$p_best[top] < 0.95) {
      paste0(
        "No arm is clearly the best: ", x$arm[top], " leads with ",
        format_percent(x$p_best[top]), "."
      )
    },
    # The leader was picked by the same data that measured it.
    if (nrow(x) > 2 && isTRUE(attr(x, "matched"))) {
      paste(
        "Part of a lead is luck, more so with many arms: test the leader again",
        "on units that played no part in choosing it."
      )
    } else if (nrow(x) > 2) {
      paste(
        "Part of a lead is luck, more so with many arms:",
        "best_pairs(fit, pool = TRUE) takes some of it away."
      )
    }
  )
  if (length(hints) > 0) {
    cat("\n")
    cat_wrapped(ui_muted(hints), exdent = 2)
  }
  invisible(x)
}

#' @export
autoplot.best2_rank <- function(object,
                                style = getOption("best2.style", "modern"),
                                ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  pairwise <- attr(object, "pairwise")
  arms <- rownames(pairwise)
  data <- expand.grid(row = arms, column = arms, stringsAsFactors = FALSE)
  data$p <- pairwise[cbind(data$row, data$column)]
  data <- data[!is.na(data$p), ]
  data$row <- factor(data$row, levels = rev(arms))
  data$column <- factor(data$column, levels = arms)
  data$label <- format_percent(data$p)
  ggplot2::ggplot(data, ggplot2::aes(.data$column, .data$row)) +
    ggplot2::geom_tile(ggplot2::aes(fill = .data$p),
      color = style$paper, linewidth = 2
    ) +
    ggplot2::geom_text(ggplot2::aes(label = .data$label),
      color = style$ink, size = 3.6
    ) +
    ggplot2::scale_fill_gradient2(
      low = style$reference, mid = style$paper, high = style$treatment,
      midpoint = 0.5, limits = c(0, 1), name = "P(row beats column)"
    ) +
    ggplot2::labs(
      title = paste0("Which arm beats which, by ", attr(object, "outcome")),
      subtitle = wrap_text(paste0(
        "Each cell: posterior probability that the arm of the row is better ",
        "than the arm of the column (", attr(object, "better"),
        " is better). Arms are sorted by expected rank, best first."
      )),
      x = NULL,
      y = NULL,
      alt = paste0(
        "Pairwise probabilities that each of ", length(arms),
        " arms beats each other."
      )
    ) +
    theme_best(style)
}

#' Arms selected in decreasing order of the probability of beating the
#' reference, while the estimated false share stays at or below fdr and the
#' count within capacity (Koenker & Gu, 2026, prop. 7.4).
#' @noRd
select_arms <- function(p, fdr, capacity, rope, call = rlang::caller_env()) {
  if (is.null(rope)) {
    best2_abort(
      "Selecting arms needs a ROPE.",
      class = "best2_error_no_rope",
      call = call
    )
  }
  if (!is.null(fdr)) check_fdr(fdr, call = call)
  if (!is.null(capacity)) check_count(capacity, "capacity")
  candidates <- which(!is.na(p))
  ordered <- candidates[order(p[candidates], decreasing = TRUE)]
  running <- cumsum(1 - p[ordered]) / seq_along(ordered)
  size <- if (is.null(fdr)) length(ordered) else sum(running <= fdr)
  size <- min(size, capacity %||% size)
  selected <- rep(FALSE, length(p))
  selected[ordered[seq_len(size)]] <- TRUE
  selected
}
