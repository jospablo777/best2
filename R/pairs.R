#' Compare every arm with every other arm
#'
#' [best_effects()] and [best_decide()] compare each treatment with the
#' reference. With three or more arms the question is often another one: is
#' green better than blue? `best_pairs()` gives the difference of every pair,
#' its interval, the probability that it is above zero and, with a ROPE, the
#' decision.
#'
#' Looking at many pairs gives luck more chances. Two things here help, and
#' they answer different worries.
#'
#' * `band_lower` and `band_upper` hold *all* the differences at once with
#'   probability `mass`. Read the band when you go through the list looking
#'   for the pairs that differ, and the interval when you asked about one pair
#'   before the test.
#' * `pool = TRUE` pulls the arms toward their common mean, as much as their
#'   spread suggests. When the arms look alike, the best of them was probably
#'   lucky, and its estimate moves the most. It takes away most of that luck
#'   and not all of it (`vignette("inference-tests")`). Gelman, Hill, and
#'   Yajima (2012)
#'   show that this deals with many comparisons better than making every
#'   interval wider. It suits arms that are versions of the same idea, such as
#'   five colors of a button, and not a list of unrelated treatments with a
#'   control.
#'
#' @section Formulas:
#' With \eqn{\theta_k}{theta_k} the center or mean of arm \eqn{k}, each row
#' summarises the draws of \eqn{\theta_j - \theta_k}{theta_j - theta_k}. The
#' band is \eqn{m \pm c\, s}{m +/- c s}, with \eqn{m} and \eqn{s} the mean and
#' SD of each difference and \eqn{c} the `mass` quantile over the draws of the
#' largest \eqn{|\theta_j - \theta_k - m| / s}{|theta_j - theta_k - m| / s}
#' over the pairs (Montiel Olea & `r "Plagborg-M\u00f8ller"`, 2019).
#'
#' With `pool = TRUE` each arm enters with the mean \eqn{y_k} and SD
#' \eqn{s_k} of its posterior, and
#' \deqn{y_k \sim N(\theta_k, s_k^2), \quad \theta_k \sim N(\mu, \tau^2),
#'   }{y_k ~ N(theta_k, s_k^2), theta_k ~ N(mu, tau^2),}
#' with flat priors on \eqn{\mu}{mu} and on \eqn{\tau}{tau} (Gelman, 2006).
#' The posterior is drawn directly, with \eqn{\tau}{tau} on a grid.
#'
#' @param fit A fit from [best_fit()] with two or more arms.
#' @param rope Region of practical equivalence for every difference, as in
#'   [best_fit()]. Defaults to the fit's.
#' @param pool `TRUE` pulls the arms toward each other; needs three or more.
#'   Give it a fit with the default priors: a prior of yours on the effect
#'   already pulls every arm toward the reference, and the pooling would pull
#'   them again.
#' @param threshold Probability a ROPE zone must exceed for a decision.
#' @param mass,interval As in [best_effects()].
#' @param seed Seed for the draws of `pool = TRUE`.
#' @returns A tibble of class `best2_pairs` with one row per pair: `arm`,
#'   `versus`, the `median` of `arm` minus `versus`, its interval `lower` and
#'   `upper`, the simultaneous `band_lower` and `band_upper`, `p_higher` (the
#'   probability that the difference is above zero), and with a ROPE `p_below`,
#'   `p_inside`, `p_above` and the `decision` about `arm`. `autoplot()` draws
#'   the pairs. With `pool = TRUE` the attribute `pulled` is the median share
#'   of the way that the arms moved to their common mean.
#' @references
#' Gelman, A. (2006). Prior distributions for variance parameters in
#' hierarchical models. *Bayesian Analysis, 1*(3), 515-534.
#' \doi{10.1214/06-BA117A}
#'
#' Gelman, A., Hill, J., & Yajima, M. (2012). Why we (usually) don't have to
#' worry about multiple comparisons. *Journal of Research on Educational
#' Effectiveness, 5*(2), 189-211. \doi{10.1080/19345747.2011.618213}
#'
#' Montiel Olea, J. L., & `r "Plagborg-M\u00f8ller"`, M. (2019). Simultaneous
#' confidence bands: Theory, implementation, and an application to SVARs.
#' *Journal of Applied Econometrics, 34*(1), 1-17. \doi{10.1002/jae.2656}
#' @family effects and decisions
#' @seealso [best_rank()] for the probability that each arm is the best.
#' @export
#' @examples
#' \donttest{
#' colors <- best_simulate("normal",
#'   n = 300, lift = c(0, 0.03, 0.05),
#'   arms = c("grey", "red", "green", "blue"), seed = 1
#' )
#' fit <- best_fit(colors, y, arm, rope = 1, seed = 1)
#' pairs <- best_pairs(fit)
#' pairs
#' autoplot(pairs)
#' best_pairs(fit, pool = TRUE)
#' }
best_pairs <- function(fit,
                       rope = fit$rope,
                       pool = FALSE,
                       threshold = defaults$decision_threshold,
                       mass = 0.95,
                       interval = interval_type(),
                       seed = 1) {
  check_result(fit)
  arms <- fit$arms
  k <- nrow(arms)
  if (k < 2) {
    best2_abort(
      "{.fn best_pairs} needs two or more arms.",
      class = "best2_error_unsupported"
    )
  }
  if (!rlang::is_bool(pool)) {
    best2_abort(
      "{.arg pool} must be {.code TRUE} or {.code FALSE}.",
      class = "best2_error_bad_argument"
    )
  }
  if (pool && !is.null(fit$matched)) {
    best2_abort(
      c(
        "{.code pool = TRUE} treats the arms as independent, and these were
         measured on the same units.",
        "i" = "{.fn best_rank} reads the joint draws and says how sure the
               lead of the best arm is."
      ),
      class = "best2_error_unsupported"
    )
  }
  if (pool && k < 3) {
    best2_abort(
      c(
        "{.code pool = TRUE} needs three or more arms.",
        "i" = "Two arms say nothing about how much arms differ in general."
      ),
      class = "best2_error_bad_argument"
    )
  }
  rope <- check_rope(rope)
  check_mass(threshold, "threshold")
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  centers <- arm_centers(fit)
  pulled <- NULL
  if (pool) {
    raw <- colMeans(centers)
    centers <- with_package_seed(check_seed(seed), pool_arms(centers))
    moved <- 1 - stats::sd(colMeans(centers)) / stats::sd(raw)
    pulled <- max(0, moved)
  }
  index <- utils::combn(k, 2)
  difference <- centers[, index[2, ], drop = FALSE] -
    centers[, index[1, ], drop = FALSE]
  difference <- unname(difference)
  band <- simultaneous_band(difference, mass)
  limits <- apply(
    difference, 2, compute_interval,
    mass = mass, interval = interval
  )
  out <- tibble::tibble(
    arm = arms$name[index[2, ]],
    versus = arms$name[index[1, ]],
    median = apply(difference, 2, stats::median),
    lower = limits[1, ],
    upper = limits[2, ],
    band_lower = band$lower,
    band_upper = band$upper,
    p_higher = colMeans(difference > 0)
  )
  if (!is.null(rope)) {
    out$p_below <- colMeans(difference < rope[1])
    out$p_above <- colMeans(difference > rope[2])
    out$p_inside <- 1 - out$p_below - out$p_above
    out$decision <- pair_decision(out, fit$better, threshold)
    out <- dplyr::relocate(out, "p_inside", .before = "p_above")
  }
  attr(out, "outcome") <- fit$names$outcome
  attr(out, "better") <- fit$better
  attr(out, "rope") <- rope
  attr(out, "mass") <- mass
  attr(out, "interval") <- interval
  attr(out, "pulled") <- pulled
  attr(out, "estimand") <- estimand_of(fit)
  out <- result_table(out, "best2_pairs")
  out
}

# Draws of the center (or mean) of each arm, one column per arm.
arm_centers <- function(fit) {
  names <- variable_names(nrow(fit$arms))
  centers <- vapply(
    names$mu, function(v) as.numeric(fit$draws[[v]]),
    numeric(posterior::ndraws(fit$draws))
  )
  colnames(centers) <- fit$arms$name
  centers
}

simultaneous_band <- function(draws, mass) {
  center <- colMeans(draws)
  spread <- apply(draws, 2, stats::sd)
  deviation <- abs(sweep(draws, 2, center)) / rep(spread, each = nrow(draws))
  width <- stats::quantile(apply(deviation, 1, max), mass, names = FALSE)
  list(lower = center - width * spread, upper = center + width * spread)
}

# Draws of the arms under a common normal distribution whose spread is
# learned from them (see the formulas of best_pairs()).
#
# The prior on that spread matters with few arms. validation/pooling.R compares
# five of them for 3, 4 and 8 arms whose true spread goes from 0 to 4 standard
# errors. Flat on the spread was the only one whose intervals held the truth
# in 94% or more everywhere and whose error was never above that of the raw
# differences. The uniform shrinkage prior of Daniels (1999) pulls harder: it
# does better when the arms are alike, and when they are not it covers 90% and
# its error is up to 8% larger than without pooling.
pool_arms <- function(centers) {
  y <- colMeans(centers)
  variance <- apply(centers, 2, stats::var)
  typical <- 1 / mean(1 / variance)
  # The grid goes from no spread to 1,000 standard errors, with the width of
  # each step as its prior mass.
  tau <- sqrt(typical) * c(0, exp(seq(log(1e-3), log(1e3), length.out = 1000)))
  step <- diff(tau)
  width <- (c(step, 0) + c(0, step)) / 2
  tau2 <- tau^2
  weights <- outer(tau2, variance, function(t, v) 1 / (t + v))
  total <- rowSums(weights)
  location <- drop(weights %*% y) / total
  log_posterior <- log(width) + 0.5 * rowSums(log(weights)) -
    0.5 * log(total) -
    0.5 * rowSums(weights * outer(location, y, `-`)^2)
  n <- nrow(centers)
  row <- sample.int(
    length(tau), n, TRUE, exp(log_posterior - max(log_posterior))
  )
  mu <- stats::rnorm(n, location[row], 1 / sqrt(total[row]))
  out <- vapply(seq_along(y), function(j) {
    toward <- variance[j] / (variance[j] + tau2[row])
    stats::rnorm(
      n, toward * mu + (1 - toward) * y[j],
      sqrt((1 - toward) * variance[j])
    )
  }, numeric(n))
  colnames(out) <- colnames(centers)
  out
}

pair_decision <- function(pairs, better, threshold) {
  favour <- if (better == "lower") pairs$p_below else pairs$p_above
  against <- if (better == "lower") pairs$p_above else pairs$p_below
  dplyr::case_when(
    favour > threshold ~ "better",
    against > threshold ~ "worse",
    pairs$p_inside > threshold ~ "equivalent",
    .default = "undecided"
  )
}

#' @export
print.best2_pairs <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  data <- unclass_tibble(x)
  outcome <- attr(x, "outcome")
  mass <- attr(x, "mass")
  clear <- data$band_lower > 0 | data$band_upper < 0
  cat(ui_strong(paste0(
    nrow(data), if (nrow(data) == 1) " pair" else " pairs", " by ", outcome
  )), "\n", sep = "")
  # Decimals of each row as in the print of the fit.
  digits <- vapply(
    (data$upper - data$lower) / 2, width_digits, numeric(1)
  )
  number <- function(v) mapply(format_number, v, digits)
  pair <- paste(data$arm, "-", data$versus)
  middle <- number(data$median)
  limits <- brackets(number(data$lower), number(data$upper))
  cat(ui_muted(paste0(
    "  median, ", interval_label(mass, attr(x, "interval")),
    " and chance that the first is higher"
  )), "\n", sep = "")
  cat_estimand(x)
  for (i in seq_len(nrow(data))) {
    row <- data[i, ]
    decision <- if ("decision" %in% names(row)) row$decision
    text <- paste0(
      "  ", formatC(pair[i], width = -max(nchar(pair))), "  ",
      formatC(middle[i], width = max(nchar(middle))), "  ",
      formatC(limits[i], width = -max(nchar(limits))), "  ",
      formatC(format_percent(row$p_higher), width = 4),
      if (!is.null(decision)) paste0("  ", decision)
    )
    direction <- switch(decision %||% "none",
      better = "favour",
      worse = "against",
      "neutral"
    )
    cat(if (is.null(decision)) text else ui_direction(text, direction),
      "\n",
      sep = ""
    )
  }
  cat(ui_muted(paste0(
    "  ", sum(clear), " of ", nrow(data),
    if (sum(clear) == 1) " differs" else " differ",
    " from zero when all are judged at once (", format_level(mass),
    " band)."
  )), "\n", sep = "")
  if (!is.null(attr(x, "pulled"))) {
    cat(ui_muted(paste0(
      "  Pooled: the arms moved ", format_percent(attr(x, "pulled")),
      " of the way to their common mean.\n",
      "  The one that looks best keeps a part of its luck."
    )), "\n", sep = "")
  }
  invisible(x)
}

#' Plot every pair of arms
#'
#' One row per pair, sorted by the size of the difference: the median, its
#' interval (thick) and the band that holds all the pairs at once (thin). A
#' thin line that stays clear of zero marks a pair that differs even after
#' looking at all of them.
#'
#' @param object A result of [best_pairs()].
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_pairs <- function(object,
                                 style = getOption("best2.style", "modern"),
                                 ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- unclass_tibble(object)
  outcome <- attr(object, "outcome")
  rope <- attr(object, "rope")
  mass <- attr(object, "mass")
  data$pair <- paste(data$arm, "minus", data$versus)
  data$pair <- factor(data$pair, levels = data$pair[order(data$median)])
  clear <- data$band_lower > 0 | data$band_upper < 0
  data$ink <- ifelse(clear, style$treatment, style$muted)
  title <- paste0(
    sum(clear), " of ", nrow(data),
    if (nrow(data) == 1) " pair differs" else " pairs differ"
  )
  plot <- ggplot2::ggplot(data, ggplot2::aes(.data$median, .data$pair))
  if (!is.null(rope)) {
    plot <- plot + ggplot2::annotate("rect",
      xmin = rope[1], xmax = rope[2], ymin = -Inf, ymax = Inf,
      fill = style$band
    )
  }
  plot +
    ggplot2::geom_vline(
      xintercept = 0, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_segment(
      ggplot2::aes(
        x = .data$band_lower, xend = .data$band_upper, yend = .data$pair
      ),
      color = data$ink, linewidth = 0.7
    ) +
    ggplot2::geom_segment(
      ggplot2::aes(x = .data$lower, xend = .data$upper, yend = .data$pair),
      color = data$ink, linewidth = 2.4
    ) +
    ggplot2::geom_point(
      shape = 21, size = 3.2, stroke = 1, fill = style$paper,
      color = style$ink
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Circle: median of the difference. Thick line: ",
        format_level(mass), " ",
        interval_label(mass, attr(object, "interval"), long = TRUE),
        " of one pair. Thin line: ", format_level(mass), " band for all ",
        "the pairs at once; both in color when the band leaves out zero.",
        if (!is.null(rope)) " Grey band: the ROPE.",
        if (!is.null(attr(object, "pulled"))) {
          " The arms are pulled toward their common mean."
        }
      )),
      x = paste("Difference in", outcome), y = NULL,
      alt = paste0(
        title, ". One row per pair with its interval and simultaneous band."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
}

# References ----------------------------------------------------------------
#
# Daniels, M. J. (1999). A prior for the variance in hierarchical models.
# Canadian Journal of Statistics, 27(3), 567-578.
# https://doi.org/10.2307/3316112
#
# Gelman, A. (2006). Prior distributions for variance parameters in
# hierarchical models. Bayesian Analysis, 1(3), 515-534.
# https://doi.org/10.1214/06-BA117A
#
# Montiel Olea, J. L., & Plagborg-Moller, M. (2019). Simultaneous confidence
# bands: Theory, implementation, and an application to SVARs. Journal of
# Applied Econometrics, 34(1), 1-17. https://doi.org/10.1002/jae.2656
