#' Plot a fit
#'
#' Draws one of the charts of a fit. Every chart states its result in the
#' title, carries alternative text for screen readers, and returns a `ggplot`
#' object (or a `patchwork` object for composed charts) that can be changed
#' with the usual `ggplot2` layers, scales and themes.
#'
#' @section Charts:
#' | `type` | Question it answers |
#' |---|---|
#' | `"effect"` | Size of the difference, its uncertainty, how much matters |
#' | `"dots"` | The same, as 20 equally likely outcomes (Kay et al., 2016) |
#' | `"exceedance"` | Probability that the difference exceeds any value |
#' | `"estimation"` | Data and difference on one scale (Ho et al., 2019) |
#' | `"groups"` | How much the two populations overlap |
#' | `"predictive"` | Fit of the model to the data |
#' | `"centers"` | How each arm did on its own: its center, mean or rate |
#' | `"arms"` | Every treatment against the reference, in one chart |
#' | `"adjustment"` | What each covariate did to the estimate |
#' | `"rope"` | How the answer depends on the width of the ROPE |
#' | `"overview"` | One figure to share: effect, groups and exceedance |
#' | `"prior_predictive"` | Data the priors expect before seeing any |
#' | `"shift"` | Difference at each decile of the outcome, against the model |
#' | `"pit"` | Calibration of the model's predictions (needs `data`) |
#'
#' With three or more arms, `"centers"`, `"arms"`, `"groups"`, `"estimation"`
#' and `"overview"` show all of them at once; `"estimation"` is then the
#' shared-control plot of Ho et al. (2019). The other charts compare one
#' treatment with the reference, chosen with `contrast`. [best_pairs()] draws
#' every pair of arms.
#'
#' The prior predictive chart draws data sets from the priors alone, on the
#' axis of the observed data (Gabry et al., 2019). The shift chart compares
#' the arms at each decile, so a difference in shape that the t model can't
#' represent shows as points outside the model's band (Rousselet et al.,
#' 2017). The PIT chart tests whether the observed values fall where the
#' leave-one-out predictions put them (`r "S\u00e4ilynoja"` et al., 2025). To
#' see how the result depends on the priors, draw `autoplot()` of a
#' [best_sensitivity()] refit.
#'
#' With covariates, the charts that show the data draw the adjusted outcome:
#' each value minus the effect of its covariates' distance from their
#' average. That is the outcome the model describes, and the axis says so.
#' `"adjustment"` goes from the raw difference to the adjusted one in one step
#' per covariate. The steps come from the slopes of the full model, so their
#' order does not matter (Gelbach, 2016).
#'
#' Quantile dotplots with 20 dots gave the most precise probability readings
#' of the designs tested by Kay et al. (2016). Readers tend to judge effect
#' size from the distance between distributions (Kale et al., 2021), so every
#' chart states its probabilities in words.
#'
#' @param object,x An object returned by [best_fit()].
#' @param type The chart, from the table in the Charts section.
#' @param metric For `"effect"`, `"dots"` and `"exceedance"`: `"difference"`,
#'   `"lift_pct"`, `"d_scale"`, `"d_sd"`, `"scale_ratio"` or `"superiority"`;
#'   `"odds_ratio"` for conversions and `"rate_ratio"` for counts.
#'   The ROPE of the fit applies only to `"difference"`; for other metrics give
#'   `rope` in the units of that metric.
#' @param rope Region of practical equivalence, one positive number or two
#'   limits. Defaults to the ROPE of the fit for the difference.
#' @param dots Number of dots in `"dots"`: 20, 50 or 100.
#' @param contrast Which treatment to compare with the reference, for fits with
#'   more than two arms.
#' @param style A preset name or an object from [best_style()].
#' @param data The data used to fit. Needed by `"pit"`; used by `"shift"` for
#'   Harrell-Davis deciles and by `"prior_predictive"` for the observed row.
#'   Without it, these charts use the quantiles and values stored in the fit.
#' @param ... Passed from `plot()` to `autoplot()`.
#' @returns A `ggplot` or `patchwork` object.
#' @references
#' Kay, M., Kola, T., Hullman, J. R., & Munson, S. A. (2016). When (ish) is my
#' bus? *CHI '16*, 5092-5103. \doi{10.1145/2858036.2858558}
#'
#' Kale, A., Kay, M., & Hullman, J. (2021). Visual reasoning strategies for
#' effect size judgments and decisions. *IEEE Transactions on Visualization and
#' Computer Graphics, 27*(2), 272-282. \doi{10.1109/TVCG.2020.3030335}
#'
#' Ho, J., Tumkaya, T., Aryal, S., Choi, H., & Claridge-Chang, A. (2019).
#' Moving beyond P values: data analysis with estimation graphics. *Nature
#' Methods, 16*, 565-566. \doi{10.1038/s41592-019-0470-3}
#'
#' Gelbach, J. B. (2016). When do covariates matter? And which ones, and how
#' much? *Journal of Labor Economics, 34*(2), 509-543. \doi{10.1086/683668}
#'
#' Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A. (2019).
#' Visualization in Bayesian workflow. *Journal of the Royal Statistical
#' Society: Series A, 182*(2), 389-402. \doi{10.1111/rssa.12378}
#'
#' Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
#' differences in means: Robust graphical methods to compare two groups in
#' neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
#' \doi{10.1111/ejn.13610}
#'
#' `r "S\u00e4ilynoja"`, T., Johnson, A. R., Martin, O. A., & Vehtari, A.
#' (2025).
#' Recommendations for visual predictive checks in Bayesian workflow.
#' *Journal of Visualization and Interaction*. \doi{10.54337/jovi.v1i1.11478}
#' @family charts
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' autoplot(fit)
#' autoplot(fit, type = "dots")
#' autoplot(fit, type = "groups")
#' }
autoplot.best2_fit <- function(object,
                               type = "effect",
                               metric = "difference",
                               rope = NULL,
                               dots = 20,
                               contrast = 1,
                               style = getOption("best2.style", "modern"),
                               data = NULL,
                               ...) {
  check_fit(object)
  if (!is.null(data)) {
    check_data_frame(data)
    data <- fit_data(object, data)
  }
  rlang::check_dots_empty()
  style <- resolve_style(style)
  type <- rlang::arg_match(type, names(chart_table))
  chart <- chart_table[[type]]
  if (!style$preset %in% chart$styles) {
    supported <- names(chart_table)[vapply(
      chart_table, function(c) style$preset %in% c$styles, logical(1)
    )]
    best2_abort(
      c(
        "Chart {.val {type}} has no {.val {style$preset}} style.",
        "i" = "Charts with this style: {.val {supported}}."
      ),
      class = "best2_error_unsupported"
    )
  }
  family <- object$family %||% "student"
  # The overview of Kruschke (2013) shows the parameters of his model.
  kruschke_overview <- type == "overview" && style$preset == "kruschke"
  his_model <- nrow(object$arms) == 2 && family == "student" &&
    !means_only(object)
  if (kruschke_overview && !his_model) {
    best2_abort(
      c(
        "Chart {.val {type}} in the {.val kruschke} style is for the
         Student-t model with two arms.",
        "i" = "Draw it with {.code style = \"modern\"}?"
      ),
      class = "best2_error_unsupported"
    )
  }
  if (!family %in% (chart$families %||% all_families)) {
    usable <- names(chart_table)[vapply(chart_table, function(c) {
      family %in% (c$families %||% all_families)
    }, logical(1))]
    best2_abort(
      c(
        "Chart {.val {type}} is not available for {.code family =
         \"{family}\"}.",
        "i" = "Charts for this family: {.val {usable}}."
      ),
      class = "best2_error_unsupported"
    )
  }
  if (means_only(object) && type %in% value_charts) {
    best2_abort(
      c(
        "Chart {.val {type}} compares single values with the model, and this
         fit compares means with a normal model.",
        "i" = "Draw {.val {c('effect', 'rope', 'dots', 'exceedance')}} for
               the difference in means."
      ),
      class = "best2_error_unsupported"
    )
  }
  if (!metric %in% intersect(chart$metrics, metrics_for(object))) {
    best2_abort(
      c(
        "Chart {.val {type}} doesn't support metric {.val {metric}}.",
        "i" = "Supported metrics: {.val {chart$metrics}}."
      ),
      class = "best2_error_unsupported"
    )
  }
  n_arms <- nrow(object$arms)
  if (!n_arms %in% chart$arms) {
    needed <- if (length(chart$arms) == 1) {
      paste(chart$arms, "arms")
    } else {
      paste("at least", min(chart$arms), "arms")
    }
    best2_abort(
      c(
        "Chart {.val {type}} needs a fit with {needed}.",
        "x" = if (n_arms == 1) {
          "This fit has one group compared with a value."
        } else {
          "This fit has {n_arms} arms."
        }
      ),
      class = "best2_error_unsupported"
    )
  }
  if (!dots %in% c(20, 50, 100)) {
    best2_abort(
      c(
        "{.arg dots} must be 20, 50 or 100.",
        "x" = "You supplied {dots}.",
        "i" = "20 dots give the most precise reading (Kay et al., 2016)."
      ),
      class = "best2_error_bad_dots"
    )
  }
  n_contrasts <- nrow(object$contrasts)
  if (!contrast %in% seq_len(n_contrasts)) {
    best2_abort(
      "{.arg contrast} must be a number from 1 to {n_contrasts}.",
      class = "best2_error_bad_argument"
    )
  }
  context <- chart_context(object, metric, rope, contrast, style)
  context$dots <- dots
  context$data <- data
  plot <- chart$draw(context)
  finish_chart(plot, context)
}

#' @export
ggplot2::autoplot

#' @rdname autoplot.best2_fit
#' @export
plot.best2_fit <- function(x, ...) {
  print(autoplot.best2_fit(x, ...))
  invisible(x)
}

# Chart table: draw function, styles, metrics and arm counts of each chart ---

effect_metrics <- c(
  "difference", "lift_pct", "d_scale", "d_sd", "scale_ratio", "superiority",
  "odds_ratio", "rate_ratio", "survival_difference"
)

chart_table <- list(
  effect = list(
    draw = function(ctx) {
      if (ctx$style$preset == "kruschke") {
        draw_kruschke_effect(ctx)
      } else {
        draw_effect(ctx)
      }
    },
    styles = c("modern", "kruschke"), metrics = effect_metrics, arms = 1:20
  ),
  dots = list(
    draw = function(ctx) draw_dots(ctx),
    styles = "modern", metrics = effect_metrics, arms = 1:20
  ),
  exceedance = list(
    draw = function(ctx) draw_exceedance(ctx),
    styles = c("modern", "kruschke"), metrics = effect_metrics, arms = 1:20
  ),
  estimation = list(
    draw = function(ctx) {
      if (nrow(ctx$fit$arms) == 2) {
        draw_estimation(ctx)
      } else {
        draw_shared_control(ctx)
      }
    },
    styles = "modern", metrics = "difference", arms = 2:20,
    families = "student"
  ),
  groups = list(
    draw = function(ctx) {
      if (nrow(ctx$fit$arms) == 2) draw_groups(ctx) else draw_groups_rows(ctx)
    },
    styles = "modern", metrics = "difference", arms = 2:20,
    families = "student"
  ),
  centers = list(
    draw = function(ctx) draw_centers(ctx),
    styles = "modern", metrics = "difference", arms = 2:20
  ),
  arms = list(
    draw = function(ctx) draw_arms(ctx),
    styles = "modern", metrics = "difference", arms = 2:20
  ),
  predictive = list(
    draw = function(ctx) {
      if (ctx$style$preset == "kruschke") {
        draw_kruschke_predictive(ctx)
      } else {
        draw_predictive(ctx)
      }
    },
    styles = c("modern", "kruschke"), metrics = "difference", arms = 1:20,
    families = "student"
  ),
  adjustment = list(
    draw = function(ctx) draw_adjustment(ctx),
    styles = "modern", metrics = "difference", arms = 2:20
  ),
  rope = list(
    draw = function(ctx) draw_rope(ctx),
    styles = "modern", metrics = "difference", arms = 1:20
  ),
  overview = list(
    draw = function(ctx) {
      if (nrow(ctx$fit$arms) > 2) {
        draw_overview_arms(ctx)
      } else if (ctx$style$preset == "kruschke") {
        draw_kruschke_overview(ctx)
      } else {
        draw_overview(ctx)
      }
    },
    styles = c("modern", "kruschke"), metrics = "difference", arms = 2:20
  ),
  prior_predictive = list(
    draw = function(ctx) draw_prior_predictive(ctx),
    styles = "modern", metrics = "difference", arms = 1:20,
    families = "student"
  ),
  shift = list(
    draw = function(ctx) draw_shift(ctx),
    styles = "modern", metrics = "difference", arms = 2:20,
    families = "student"
  ),
  survival = list(
    draw = function(ctx) draw_survival(ctx),
    styles = "modern", metrics = "difference", arms = 2:20,
    families = "survival"
  ),
  pit = list(
    draw = function(ctx) draw_pit(ctx),
    styles = "modern", metrics = "difference", arms = 1:20,
    families = "student"
  )
)

# Charts of single values against the fitted distribution.
value_charts <- c(
  "groups", "predictive", "prior_predictive", "shift", "pit"
)

# Names the chart of what the priors expect, for the fits that have it.
prior_chart_hint <- function(fit) {
  if (!identical(fit$family %||% "student", "student") || means_only(fit)) {
    return(NULL)
  }
  "autoplot(fit, type = \"prior_predictive\") draws what the priors expect."
}

all_families <- c(
  "student", "binomial", "lognormal", "hurdle", "count", "survival"
)

# Context shared by the charts -------------------------------------------------

chart_context <- function(fit, metric, rope, contrast, style) {
  x <- contrast_draws(fit, contrast)
  value <- metric_table[[metric]]$compute(x)
  if (anyNA(value)) {
    reason <- capitalize(attr(value, "reason") %||% "the draws are missing")
    best2_abort(
      c(
        "Can't draw {.field {metric}}: it is undefined for this fit.",
        "i" = "{reason}.",
        "i" = attr(value, "instead")
      ),
      class = "best2_error_unsupported"
    )
  }
  rope <- if (is.null(rope)) {
    if (metric == "difference") fit$rope else NULL
  } else {
    check_rope(rope)
  }
  arms <- fit$arms
  # A paired fit has one group of differences and reads as two arms.
  one_group <- nrow(arms) == 1 && !is_paired(fit)
  treatment <- fit$contrasts$treatment[contrast]
  reference <- fit$contrasts$reference[contrast]
  comparison <- if (metric %in% c("scale_ratio", "odds_ratio", "rate_ratio")) {
    1
  } else if (metric == "superiority") {
    0.5
  } else {
    0
  }
  limits <- posterior_interval(value)
  digits <- choose_digits(value, limits)
  list(
    fit = fit,
    draws = x,
    value = value,
    metric = metric,
    rope = rope,
    comparison = comparison,
    contrast = contrast,
    one_group = one_group,
    treatment = if (one_group) "center" else treatment,
    reference = reference,
    outcome = fit$names$outcome,
    better = fit$better,
    style = style,
    digits = digits,
    limits = limits,
    median = stats::median(value),
    axis_label = axis_label(fit, metric, treatment, reference, one_group)
  )
}

axis_label <- function(fit, metric, treatment, reference, one_group) {
  outcome <- fit$names$outcome
  versus <- if (one_group) {
    paste0("(", center_name(fit), " minus ", reference, ")")
  } else {
    paste0("(", treatment, " minus ", reference, ")")
  }
  switch(metric,
    difference = paste("Difference in", outcome, versus),
    lift_pct = paste("Lift of", outcome, "in %", versus),
    d_scale = paste("Effect size by scale", versus),
    d_sd = paste("Effect size by SD", versus),
    scale_ratio = paste0("Ratio of scales (", treatment, " / ", reference, ")"),
    odds_ratio = paste0("Odds ratio (", treatment, " / ", reference, ")"),
    rate_ratio = paste0("Rate ratio (", treatment, " / ", reference, ")"),
    survival_difference = paste0(
      "Difference in survival at the horizon (", treatment, " minus ",
      reference, ")"
    ),
    superiority = if (one_group) {
      paste("Share of values above", reference)
    } else {
      paste0("P(", treatment, " value > ", reference, " value)")
    }
  )
}

# Title: the result and its uncertainty in one line.
chart_title <- function(ctx) {
  number <- function(v) format_number(v, ctx$digits)
  subject <- if (ctx$one_group) {
    paste0(ctx$outcome, " ", center_name(ctx$fit), " minus ", ctx$reference)
  } else {
    paste0(ctx$treatment, " minus ", ctx$reference)
  }
  what <- switch(ctx$metric,
    difference = subject,
    lift_pct = paste0("Lift of ", ctx$treatment, " over ", ctx$reference),
    d_scale = paste0("Effect size by scale, ", subject),
    d_sd = paste0("Effect size by SD, ", subject),
    scale_ratio = paste0(
      "Ratio of scales, ", ctx$treatment, " / ",
      ctx$reference
    ),
    superiority = paste0("Probability of superiority of ", ctx$treatment),
    odds_ratio = paste0(
      "Odds ratio, ", ctx$treatment, " / ", ctx$reference
    ),
    rate_ratio = paste0(
      "Rate ratio, ", ctx$treatment, " / ", ctx$reference
    ),
    survival_difference = paste0("Survival at the horizon, ", subject)
  )
  unit <- if (ctx$metric == "lift_pct") "%" else ""
  paste0(
    what, ": ", number(ctx$median), unit,
    if (decimal_comma()) "; " else ", ", interval_label(), " ",
    number(ctx$limits[1]), unit, " to ", number(ctx$limits[2]), unit
  )
}

# Zones relative to the ROPE (or to the comparison value without a ROPE).
# Colours follow `better`, so the treatment colour always marks values that
# favour the treatment.
zone_of <- function(v, ctx) {
  rope <- ctx$rope %||% rep(ctx$comparison, 2)
  ifelse(v > rope[2], "higher", ifelse(v < rope[1], "lower", "inside"))
}

zone_colors <- function(ctx) {
  favour <- if (ctx$better == "higher") {
    c(higher = ctx$style$treatment, lower = ctx$style$reference)
  } else {
    c(higher = ctx$style$reference, lower = ctx$style$treatment)
  }
  c(favour, inside = ctx$style$rope)
}

zone_probabilities <- function(ctx) {
  zones <- zone_of(ctx$value, ctx)
  c(
    lower = mean(zones == "lower"),
    inside = mean(zones == "inside"),
    higher = mean(zones == "higher")
  )
}

zone_text <- function(ctx, zone, short = FALSE) {
  rope <- ctx$rope
  if (is.null(rope)) {
    return(switch(zone,
      higher = paste("above", format_limit(ctx$comparison)),
      lower = paste("below", format_limit(ctx$comparison)),
      inside = ""
    ))
  }
  if (short) {
    # Labels inside a narrow panel; the subtitle explains the band.
    return(switch(zone,
      inside = "too small",
      higher = paste("above", format_limit(rope[2])),
      lower = paste("below", format_limit(rope[1]))
    ))
  }
  switch(zone,
    inside = "too small to matter",
    higher = paste("higher by more than", format_limit(rope[2])),
    lower = paste("lower by more than", format_limit(-rope[1]))
  )
}

chart_subtitle <- function(ctx) {
  p <- zone_probabilities(ctx)
  if (is.null(ctx$rope)) {
    side <- if (ctx$better == "higher") "higher" else "lower"
    return(paste0(
      tools::toTitleCase(ctx$treatment), " ", side, " with probability ",
      format_percent(p[[side]])
    ))
  }
  wrap_text(paste0(
    "Too small to matter: ", format_percent(p[["inside"]]),
    ". Higher by more than ", format_limit(ctx$rope[2]), ": ",
    format_percent(p[["higher"]]), ". Lower by more than ",
    format_limit(-ctx$rope[1]), ": ", format_percent(p[["lower"]]), "."
  ))
}

# The axis covers zero and the ROPE, unless the density would then take less
# than 20% of the width; then it covers the density, and a label at the edge
# says where zero is.
effect_view <- function(ctx, density_range) {
  marks <- c(ctx$comparison, ctx$rope)
  full <- range(density_range, marks)
  if (diff(density_range) / diff(full) >= 0.2) {
    return(list(limits = full, arrow = NULL))
  }
  side <- if (ctx$comparison < density_range[1]) "left" else "right"
  list(
    limits = density_range,
    arrow = paste0(format_limit(ctx$comparison), " is to the ", side)
  )
}

alt_text <- function(ctx, kind) {
  p <- zone_probabilities(ctx)
  rope_text <- if (is.null(ctx$rope)) {
    ""
  } else {
    paste0(
      " The region of practical equivalence is ", format_limit(ctx$rope[1]),
      " to ", format_limit(ctx$rope[2]), ". Probability inside it: ",
      format_percent(p[["inside"]]), ", above it: ",
      format_percent(p[["higher"]]), ", below it: ",
      format_percent(p[["lower"]]), "."
    )
  }
  paste0(kind, ". ", chart_title(ctx), ".", rope_text)
}

finish_chart <- function(plot, ctx) {
  caption <- paste(c(
    if (!isTRUE(ctx$fit$diagnostics$converged)) {
      "Convergence checks failed: refit before reading this chart."
    },
    if (ctx$fit$prior_only) {
      "The fit sampled the prior alone, without the data."
    }
  ), collapse = " ")
  if (nzchar(caption)) {
    if (inherits(plot, "patchwork")) {
      plot <- plot + patchwork::plot_annotation(caption = caption)
    } else {
      plot <- plot + ggplot2::labs(caption = caption)
      plot$labels <- wrap_labels(plot$labels, ctx$style)
    }
  }
  plot
}

# Wraps titles and subtitles so they fit a chart about 7 inches wide.
wrap_text <- function(x, width = 90) {
  paste(strwrap(x, width = width), collapse = "\n")
}

# Name of the outcome on an axis. With covariates the charts show the outcome
# each unit would have at the average covariates.
outcome_label <- function(fit) {
  outcome <- fit$names$outcome
  if (length(fit$names$covariates) > 0) {
    paste0(outcome, ", adjusted")
  } else {
    outcome
  }
}

# Sentence for the subtitle of a chart that shows the adjusted outcome.
adjusted_sentence <- function(fit) {
  covariates <- fit$names$covariates
  if (length(covariates) == 0) {
    return(NULL)
  }
  named <- if (length(covariates) <= 3) {
    cli::format_inline("{covariates}")
  } else {
    paste(length(covariates), "covariates")
  }
  paste0(" Values are adjusted to the average of ", named, ".")
}

# Wraps arm names at spaces, then shortens with an ellipsis.
short_name <- function(x, width = 15) {
  wrapped <- vapply(x, function(s) {
    paste(strwrap(s, width = width), collapse = "\n")
  }, character(1))
  too_long <- nchar(x) > 2 * width
  wrapped[too_long] <- paste0(substr(x[too_long], 1, width - 1), "\u2026")
  unname(wrapped)
}

#' Words for the reference marks of a chart of the difference
#'
#' Names the vertical line at the comparison value and the grey ROPE band,
#' so every mark of the chart is explained in its subtitle.
#' @noRd
reference_marks <- function(ctx,
                            line = paste(ink_name(ctx$style), "line"),
                            band = "grey band") {
  what <- if (ctx$one_group) {
    paste("no difference from", ctx$reference)
  } else {
    "no difference"
  }
  text <- paste0(line, ": ", what, " (", format(ctx$comparison), ").")
  if (!is.null(ctx$rope)) {
    text <- paste0(
      text, " ", capitalize(band), ": too small to matter (the ROPE, ",
      format_limit(ctx$rope[1]), " to ", format_limit(ctx$rope[2]), ")."
    )
  }
  text
}
