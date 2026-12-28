# Charts of shrinkage across experiments (Azevedo et al., 2019, Fig. 1).

#' Plot shrunken estimates
#'
#' `"forest"` lists the experiments, sorted by their shrunken estimate, with
#' the raw estimate and its 95% confidence interval next to the shrunken
#' one, with its 95% credible interval. Raw
#' estimates far from the typical effect move most when they are noisy.
#' `"shrinkage"` plots the shrunken estimate against the raw one: points
#' below the diagonal on the right are winners whose raw estimate was partly
#' luck. The dashed line marks the cost of a launch.
#'
#' `"curve"` draws the rule itself: the shrunken estimate that a new
#' experiment would get for each raw estimate, at the median standard error
#' of the experiments. A normal distribution of effects gives a straight
#' line that pulls large estimates hard; a t gives a curve that lets large
#' estimates through; the nonparametric fit gives steps toward its points
#' (Koenker & Gu, 2026, Figs. 1.3 and 3.2).
#'
#' `"population"` draws the raw estimates as a histogram with the fitted
#' distribution of true effects on top. The raw estimates are more spread
#' out than the true effects, because each one adds its own noise
#' (Koenker & Gu, 2026, Figs. 4.1 and 9.2).
#'
#' `"certificate"`, for `effects = "nonparametric"`, checks that the fit
#' reached its maximum: the Gateaux derivative of the log-likelihood must stay
#' at or below 0 everywhere and touch 0 at the fitted points (Koenker & Gu,
#' 2026, sec. 12.2, Fig. 12.1).
#'
#' `"compare"` plots the shrunken estimates of `object` against those of
#' `other`, a second fit of the same experiments with another distribution
#' of effects, around the diagonal. Experiments far from it are those where
#' the choice of distribution changes the answer; their labels are shown
#' (Koenker & Gu, 2026, Fig. 4.6, p. 70).
#'
#' @param object A result of [best_shrink()].
#' @param type `"forest"`, `"shrinkage"`, `"curve"`, `"population"`,
#'   `"certificate"` or `"compare"`.
#' @param other For `type = "compare"`, another [best_shrink()] result for
#'   the same experiments.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @references
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#' @family charts
#' @export
autoplot.best2_shrink <- function(object,
                                  type = c(
                                    "forest", "shrinkage", "curve",
                                    "population", "certificate", "compare"
                                  ),
                                  style = getOption("best2.style", "modern"),
                                  other = NULL,
                                  ...) {
  rlang::check_dots_empty()
  type <- rlang::arg_match(type)
  style <- resolve_style(style)
  switch(type,
    forest = draw_forest(object, style),
    shrinkage = draw_shrinkage(object, style),
    curve = draw_shrink_curve(object, style),
    population = draw_population(object, style),
    certificate = draw_certificate(object, style),
    compare = draw_shrink_compare(object, other, style)
  )
}

draw_shrink_compare <- function(object, other, style) {
  check_class(other, "best2_shrink", "best_shrink")
  a <- object$experiments
  b <- other$experiments
  same <- !is.null(other) && nrow(a) == nrow(b) &&
    isTRUE(all.equal(a$estimate, b$estimate))
  if (!same) {
    best2_abort(
      c(
        "{.arg other} must be a {.fn best_shrink} fit of the same
         experiments.",
        "i" = "Fit them again with another {.arg effects}, for example
               {.code effects = \"nonparametric\"}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  data <- tibble::tibble(label = a$label, x = a$mean, y = b$mean)
  data$gap <- abs(data$y - data$x)
  largest <- order(data$gap, decreasing = TRUE)[seq_len(min(5, nrow(data)))]
  shown <- data[largest, ]
  name_of <- function(fit) paste("Shrunken estimate,", fit$effects, "effects")
  ggplot2::ggplot(data, ggplot2::aes(.data$x, .data$y)) +
    ggplot2::geom_abline(
      slope = 1, intercept = 0, color = style$muted,
      linetype = "22"
    ) +
    ggplot2::geom_point(
      shape = 21, size = 2.4, fill = style$treatment, color = style$paper,
      stroke = 0.6
    ) +
    ggplot2::geom_text(
      data = shown, ggplot2::aes(label = .data$label),
      vjust = -0.8, size = 3, color = style$ink, check_overlap = TRUE
    ) +
    ggplot2::coord_equal() +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "Where the choice of distribution changes the answer",
      subtitle = wrap_text(paste0(
        "Each point is an experiment; on the dashed line both fits agree. ",
        "Labelled: the largest gaps."
      ), width = 60),
      x = name_of(object),
      y = name_of(other),
      alt = paste0(
        "Shrunken estimates of ", nrow(data), " experiments under two ",
        "distributions of effects."
      )
    ) +
    theme_best(style)
}

draw_forest <- function(shrink, style) {
  e <- shrink$experiments
  e <- e[order(e$mean), ]
  e$label <- factor(e$label, levels = e$label)
  noise <- experiment_noise(e)
  half <- stats::qt(0.975, noise$df) * noise$se
  e$raw_lower <- e$estimate - half
  e$raw_upper <- e$estimate + half
  n_launch <- sum(e$launch)
  ggplot2::ggplot(e, ggplot2::aes(y = .data$label)) +
    ggplot2::geom_vline(
      xintercept = shrink$cost, linetype = "22",
      color = style$muted
    ) +
    ggplot2::geom_linerange(
      ggplot2::aes(
        xmin = .data$raw_lower, xmax = .data$raw_upper
      ),
      color = style$muted, linewidth = 0.4,
      position = ggplot2::position_nudge(y = 0.2)
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$estimate),
      shape = 1,
      size = 1.6, color = style$muted,
      position = ggplot2::position_nudge(y = 0.2)
    ) +
    ggplot2::geom_linerange(
      ggplot2::aes(
        xmin = .data$lower, xmax = .data$upper,
        color = .data$launch
      ),
      linewidth = 1
    ) +
    ggplot2::geom_point(ggplot2::aes(x = .data$mean, fill = .data$launch),
      shape = 21, size = 2.2, color = style$paper
    ) +
    ggplot2::scale_color_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::scale_fill_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = paste0(
        n_launch, " of ", nrow(e),
        " experiments clear the launch cost"
      ),
      subtitle = wrap_text(paste0(
        "Shrunken estimate and 95% equal-tailed credible interval (solid; ",
        "coloured when ",
        "it clears the cost of ", format_limit(shrink$cost), "), with the ",
        "raw estimate and its 95% confidence interval above it (grey)."
      )),
      x = "Effect",
      y = NULL,
      alt = paste0(
        "Raw and shrunken estimates of ", nrow(e), " experiments; ",
        n_launch, " clear the launch cost of ", format_limit(shrink$cost),
        "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      axis.text.y = if (nrow(e) > 40) {
        ggplot2::element_blank()
      } else {
        ggplot2::element_text(color = style$muted)
      }
    )
}

draw_shrinkage <- function(shrink, style) {
  e <- shrink$experiments
  d <- shrink$distribution
  limits <- range(e$estimate, e$mean)
  ggplot2::ggplot(e, ggplot2::aes(.data$estimate, .data$mean)) +
    ggplot2::geom_abline(
      slope = 1, intercept = 0, color = style$muted,
      linetype = "22"
    ) +
    ggplot2::geom_hline(
      yintercept = shrink$cost, color = style$muted,
      linewidth = 0.4
    ) +
    ggplot2::geom_hline(
      yintercept = d$median[1], color = style$rope,
      linewidth = 0.8
    ) +
    ggplot2::geom_point(ggplot2::aes(fill = .data$launch),
      shape = 21,
      size = 2.4, color = style$paper, stroke = 0.6
    ) +
    ggplot2::scale_fill_manual(
      values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
      guide = "none"
    ) +
    ggplot2::coord_cartesian(xlim = limits, ylim = limits) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "Raw estimates pulled toward the typical effect",
      subtitle = wrap_text(paste0(
        "Shrunken against raw estimate. Dashed: no shrinkage. Thick line: ",
        "the typical effect, ", signif(d$median[1], 2), ". Thin line: the ",
        "launch cost, ", format_limit(shrink$cost), "."
      )),
      x = "Raw estimate",
      y = "Shrunken estimate",
      alt = paste0(
        "Shrunken against raw estimates of ", nrow(e), " experiments."
      )
    ) +
    theme_best(style)
}

#' Shrunken estimate of a new experiment for each raw estimate
#'
#' For the t and normal fits the rule uses the posterior medians of the
#' location, scale and nu; for the nonparametric fit, its points of mass.
#' @noRd
shrink_curve <- function(shrink, x, se, df = Inf) {
  if (identical(shrink$effects, "nonparametric")) {
    p <- shrink$population
    fit <- list(grid = p$effect, mass = p$mass)
    return(drop(npmle_posterior(fit, x, rep(se, length(x)), df) %*% p$effect))
  }
  d <- shrink$distribution
  nu <- if (identical(shrink$effects, "normal")) Inf else d$median[3]
  if (is.infinite(nu) && is.infinite(df)) {
    w <- d$median[2]^2 / (d$median[2]^2 + se^2)
    return(d$median[1] + w * (x - d$median[1]))
  }
  shrink_mean(x, se, d$median[1], d$median[2], nu, df)
}

draw_shrink_curve <- function(shrink, style) {
  e <- shrink$experiments
  noise <- experiment_noise(e)
  se <- stats::median(noise$se)
  df <- stats::median(noise$df)
  limits <- range(e$estimate)
  x <- seq(limits[1], limits[2], length.out = 101)
  curve <- tibble::tibble(estimate = x, mean = shrink_curve(shrink, x, se, df))
  shape <- switch(shrink$effects,
    normal = "a normal",
    t = "a t",
    nonparametric = "a nonparametric"
  )
  ggplot2::ggplot(curve, ggplot2::aes(.data$estimate, .data$mean)) +
    ggplot2::geom_abline(
      slope = 1, intercept = 0, color = style$muted,
      linetype = "22"
    ) +
    ggplot2::geom_hline(
      yintercept = shrink$cost, color = style$muted,
      linewidth = 0.4
    ) +
    ggplot2::geom_rug(
      data = e, ggplot2::aes(x = .data$estimate), inherit.aes = FALSE,
      color = style$muted, alpha = 0.6, length = ggplot2::unit(0.02, "npc")
    ) +
    ggplot2::geom_line(color = style$treatment, linewidth = 1) +
    ggplot2::coord_cartesian(xlim = limits, ylim = limits) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "How the fitted distribution shrinks a new estimate",
      subtitle = wrap_text(paste0(
        "Shrunken estimate for each raw estimate, at a standard error of ",
        signif(se, 2), " (the median of the experiments), under ", shape,
        " distribution of true effects. Dashed: no shrinkage. Thin line: ",
        "the launch cost. Ticks: the experiments' raw estimates."
      )),
      caption = "After Koenker & Gu (2026), Figs. 1.3 and 3.2.",
      x = "Raw estimate",
      y = "Shrunken estimate",
      alt = paste0(
        "Curve of the shrunken estimate against the raw estimate under ",
        shape, " distribution of true effects."
      )
    ) +
    theme_best(style)
}

draw_population <- function(shrink, style) {
  e <- shrink$experiments
  bins <- max(10, min(40, round(sqrt(nrow(e)) * 2)))
  plot <- ggplot2::ggplot(e, ggplot2::aes(.data$estimate)) +
    ggplot2::geom_histogram(
      ggplot2::aes(y = ggplot2::after_stat(density)),
      bins = bins, fill = style$band, color = style$paper
    )
  if (identical(shrink$effects, "nonparametric")) {
    p <- shrink$population
    # Spikes are scaled so the largest reaches the top of the histogram;
    # their heights are proportional to the masses of the points.
    breaks <- seq(min(e$estimate), max(e$estimate), length.out = bins + 1)
    counts <- tabulate(
      findInterval(e$estimate, breaks, rightmost.closed = TRUE),
      nbins = bins
    )
    top <- max(counts) / (nrow(e) * diff(breaks[1:2]))
    p$height <- top * p$mass / max(p$mass)
    plot <- plot +
      ggplot2::geom_segment(
        data = p,
        ggplot2::aes(
          x = .data$effect, xend = .data$effect, y = 0,
          yend = .data$height
        ),
        inherit.aes = FALSE, color = style$treatment, linewidth = 1
      )
    fitted <- paste0(nrow(p), " points of mass (heights proportional to mass)")
    mark <- "Blue spikes"
  } else {
    d <- shrink$distribution
    nu <- if (identical(shrink$effects, "normal")) Inf else d$median[3]
    x <- seq(min(e$estimate), max(e$estimate), length.out = 400)
    z <- (x - d$median[1]) / d$median[2]
    density <- if (is.infinite(nu)) {
      stats::dnorm(z)
    } else {
      stats::dt(z, nu)
    }
    curve <- tibble::tibble(x = x, y = density / d$median[2])
    plot <- plot +
      ggplot2::geom_line(
        data = curve, ggplot2::aes(.data$x, .data$y),
        inherit.aes = FALSE, color = style$treatment, linewidth = 1
      )
    fitted <- paste0("the fitted ", shrink$effects, " density")
    mark <- "Blue line"
  }
  plot +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = "Raw estimates are more spread out than the true effects",
      subtitle = wrap_text(paste0(
        "Grey bars: raw estimates of ", nrow(e), " experiments. ", mark,
        ": the distribution of true effects behind them, ", fitted, ". Each ",
        "raw estimate adds its own noise to a true effect."
      )),
      caption = "After Koenker & Gu (2026), Figs. 4.1 and 9.2.",
      x = "Effect",
      y = "Density",
      alt = paste0(
        "Histogram of ", nrow(e), " raw estimates with the fitted ",
        "distribution of true effects."
      )
    ) +
    theme_best(style)
}

draw_certificate <- function(shrink, style) {
  if (!identical(shrink$effects, "nonparametric")) {
    best2_abort(
      c(
        "The certificate chart is for {.code effects = \"nonparametric\"}.",
        "i" = "A {shrink$effects} fit is checked with
               {.fn best_assumptions} (convergence of the sampler)."
      ),
      class = "best2_error_bad_argument"
    )
  }
  curve <- tibble::tibble(
    effect = shrink$npmle$grid,
    derivative = shrink$npmle$derivative
  )
  points <- shrink$population
  reached <- isTRUE(shrink$converged)
  ggplot2::ggplot(curve, ggplot2::aes(.data$effect, .data$derivative)) +
    ggplot2::geom_hline(yintercept = 0, color = style$muted, linetype = "22") +
    ggplot2::geom_line(color = style$ink, linewidth = 0.8) +
    ggplot2::geom_point(
      data = points,
      ggplot2::aes(x = .data$effect, y = 0),
      shape = 21, size = 2.6, fill = style$treatment, color = style$paper,
      inherit.aes = FALSE
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::labs(
      title = if (reached) {
        "The nonparametric fit reached its maximum"
      } else {
        "The nonparametric fit stopped short of its maximum"
      },
      subtitle = wrap_text(paste0(
        "Line: the Gateaux derivative of the log-likelihood at each possible ",
        "effect. At the maximum it stays at or below 0 (dashed line) and ",
        "touches 0 at the fitted points of mass (dots). Largest value: ",
        signif(shrink$certificate, 2), "."
      )),
      caption = "After Koenker & Gu (2026), Fig. 12.1.",
      x = "Effect",
      y = "Gateaux derivative",
      alt = paste0(
        "Gateaux derivative of the nonparametric fit, largest value ",
        signif(shrink$certificate, 2), "."
      )
    ) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
# Empirical Bayes estimation of treatment effects with many A/B tests: An
# overview. AEA Papers and Proceedings, 109, 43-47.
# https://doi.org/10.1257/pandp.20191003
