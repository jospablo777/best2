#' Choose priors with guidance
#'
#' A prior says what you believe about the result before seeing the data. In
#' best2 the prior that matters most is the one on the difference between the
#' arms. The default is weakly informative: it treats every plausible
#' difference almost alike and only rules out differences many times the
#' spread of the outcome, so the data decide. Most analyses should keep it.
#'
#' `best_prior_guide()` lists the sensible choices for your situation, says
#' what each one believes in the units of your outcome, when to use it, and
#' what it costs, and marks the recommended one:
#'
#' * **default**: weakly informative, scaled to the outcome. Recommended for
#'   almost every analysis and for every plan with error rates.
#' * **plausible range**: from the largest difference you consider
#'   plausible. Helps small studies, where the data alone allow wild
#'   estimates.
#' * **your beliefs**: a prior elicited from what you expect, with
#'   [prior_from_beliefs()] or [prior_from_quantiles()].
#' * **past experiments**: the distribution of true effects fitted by
#'   [best_shrink()] to earlier tests of the same metric, as the predictive
#'   distribution of a new effect, mixed with 20% of the default so that a
#'   test unlike the past is judged by its own data (Azevedo et al., 2019;
#'   Schmidli et al., 2014). Gives the most accurate estimates when there are
#'   20 or more such tests.
#'
#' Each option says how many rows per arm of data it counts as, by matching
#' the curvature of its log density (Morita et al., 2008). The default counts
#' as a third of a row: the data decide from the start.
#' * **skeptical**: centred at no difference and narrow, for readers who want
#'   strong evidence first. Fewer false positives, less power.
#' * **classic**: the broad priors of Kruschke (2013), to reproduce `BEST`.
#'
#' A prior centred on the difference you hope for is never suggested. In the
#' package's study of plans with interim looks, a prior centred at twice the
#' ROPE raised false positives from the planned 2.5% to 17%, and from 5% to
#' 30% with one look (`validation/plans.R`).
#'
#' @section Formulas:
#' A prior \eqn{p(\delta)}{p(delta)} on the difference counts as
#' \deqn{n_{\mathrm{prior}} = 2\sigma^2 \left(-\frac{d^2}{d\delta^2} \log
#'   p(\delta)\right)_{\delta = \hat\delta}}{n_prior = 2 sigma^2 times
#'   minus the second derivative of log p(delta) at its mode}
#' rows per arm, with \eqn{\hat\delta}{the mode} the mode of the prior and
#' \eqn{\sigma}{sigma} the outcome SD: the curvature of the log prior
#' matched to the information \eqn{n/(2\sigma^2)}{n / (2 sigma^2)} that a
#' difference of means with \eqn{n} rows per arm carries (Morita et al.,
#' 2008). For a normal prior with SD \eqn{\tau}{tau} it is
#' \eqn{2\sigma^2/\tau^2}{2 sigma^2 / tau^2}, so the default
#' (\eqn{\tau = 2.5\sigma}{tau = 2.5 sigma}) counts as a third of a row. The
#' mean of one group, or of the differences of pairs, has the information
#' \eqn{n/\sigma^2}{n / sigma^2}, and there the prior counts as half as many
#' rows. The prior from past experiments is the mixture
#' \deqn{p(\delta) = 0.8\, g(\delta) + 0.2\, N(\delta \mid 0,
#'   2.5\sigma),}{p(delta) = 0.8 g(delta) + 0.2 N(delta | 0, 2.5 sigma),}
#' with \eqn{g} the predictive distribution of a new effect from
#' [best_shrink()] (Schmidli et al., 2014).
#'
#' @param baseline Outcome values from before the study, for the scale of the
#'   priors. Or give `sd`.
#' @param sd Standard deviation of the outcome.
#' @param plausible The largest difference you consider plausible, in
#'   outcome units, as one positive number.
#' @param beliefs A prior you elicited with [prior_from_beliefs()] or
#'   [prior_from_quantiles()], to compare with the others.
#' @param past Earlier experiments on the same metric, in the units of the
#'   difference: a [best_shrink()] result, or a data frame with columns
#'   `estimate` and `std.error`.
#' @param rope The region of practical equivalence, for the skeptical prior
#'   and for the charts.
#' @param n Planned rows per arm, to judge whether a prior is strong next to
#'   the data.
#' @param goal `"estimate"` for an analysis, or `"plan"` for a test with
#'   error rates (see [best_plan()]).
#' @returns A tibble of class `best2_prior_guide` with one row per option:
#'   `option`, `priors` (a list of [best_priors()] objects), `recommended`,
#'   `believes` (what the prior says about the difference), `use_when` and
#'   `caution`. `autoplot()` draws the options together.
#' @references
#' Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
#' Empirical Bayes estimation of treatment effects with many A/B tests: An
#' overview. *AEA Papers and Proceedings, 109*, 43-47.
#' \doi{10.1257/pandp.20191003}
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' Morita, S., Thall, P. F., & `r "M\u00fcller"`, P. (2008). Determining the
#' effective sample size of a parametric prior. *Biometrics, 64*(2),
#' 595-602. \doi{10.1111/j.1541-0420.2007.00888.x}
#'
#' Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A., Spiegelhalter,
#' D., & Neuenschwander, B. (2014). Robust meta-analytic-predictive priors in
#' clinical trials with historical control information. *Biometrics, 70*(4),
#' 1023-1032. \doi{10.1111/biom.12242}
#' @family priors
#' @export
#' @examples
#' guide <- best_prior_guide(
#'   baseline = checkout$minutes_before, plausible = 1, rope = 0.25, n = 800
#' )
#' guide
#' autoplot(guide)
#'
#' # Use an option
#' priors <- guide$priors[[which(guide$recommended)]]
best_prior_guide <- function(baseline = NULL,
                             sd = NULL,
                             plausible = NULL,
                             beliefs = NULL,
                             past = NULL,
                             rope = NULL,
                             n = NULL,
                             goal = c("estimate", "plan")) {
  goal <- rlang::arg_match(goal)
  if (inherits(baseline, "best2_fit")) {
    best2_abort(
      c(
        "{.arg baseline} must be the outcome measured before the test, not a
         fit.",
        "i" = "{.fn best_prior_guide} helps to choose priors before fitting.
               For the priors of a fit see {.fn best_sensitivity} and
               {.code autoplot(fit, type = \"prior_predictive\")}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(baseline)) {
    check_outcome(baseline, "baseline")
    sd <- stats::sd(as.numeric(baseline))
  }
  if (!is.null(sd)) check_number(sd, "sd", min = 0)
  if (!is.null(plausible)) check_number(plausible, "plausible", min = 0)
  if (!is.null(beliefs)) check_effect_prior(beliefs, "default")
  if (!is.null(n)) check_count(n, "n")
  rope <- check_rope(rope)
  if (!is.null(past) && !inherits(past, "best2_shrink")) {
    check_data_frame(past)
    past <- best_shrink(
      past, !!rlang::sym("estimate"), !!rlang::sym("std.error")
    )
  }
  unit <- function(x) if (is.null(sd)) paste(signif(x, 2), "SD") else x

  options <- list()
  small <- !is.null(n) && n < defaults$small_arm
  options$default <- list(
    priors = best_priors(),
    use_when = paste(
      "Almost always. The data decide, and plans keep their error rates."
    ),
    caution = if (small) {
      paste(
        "With fewer than", defaults$small_arm, "rows per arm the answer",
        "leans on it, and the simulated tests don't reach that size. Give",
        "plausible = if you can say how large the difference could be."
      )
    } else {
      ""
    }
  )
  if (!is.null(plausible)) {
    options$`plausible range` <- list(
      priors = best_priors(effect = prior_normal(0, plausible / 2)),
      use_when = paste(
        "Small studies, where the data alone allow wild estimates, when you",
        "can say how large a difference could be."
      ),
      caution = if (goal == "plan") {
        "Changes the error rates of a plan; measure them with best_power()."
      } else {
        ""
      }
    )
  }
  if (!is.null(beliefs)) {
    options$`your beliefs` <- list(
      priors = best_priors(effect = beliefs),
      use_when = paste(
        "You can state what you expect from earlier work, before seeing",
        "these data."
      ),
      caution = paste0(
        if (!is.null(sd) && prior_rows(beliefs, sd) > (n %||% Inf) / 2) {
          "It counts as more than half the planned data; check its source. "
        } else {
          ""
        },
        if (goal == "plan") {
          "Changes the error rates of a plan; measure them with best_power()."
        } else {
          ""
        }
      )
    )
  }
  if (!is.null(past)) {
    j <- nrow(past$experiments)
    options$`past experiments` <- list(
      priors = best_priors(effect = as_prior(past)),
      use_when = paste0(
        "Estimates for a new test of a metric with a track record (",
        j, " past tests here; 20 or more give a reliable distribution)."
      ),
      caution = paste0(
        if (j < 20) "Few past tests: the tails are uncertain. " else "",
        if (goal == "plan") {
          "Changes the error rates of a plan; measure them with best_power()."
        } else {
          ""
        }
      )
    )
  }
  skeptical_sd <- if (!is.null(rope)) {
    max(abs(rope))
  } else if (!is.null(sd)) {
    sd / 4
  }
  if (!is.null(skeptical_sd)) {
    options$skeptical <- list(
      priors = best_priors(effect = prior_normal(0, skeptical_sd)),
      use_when = paste(
        "Readers who want strong evidence before believing a difference.",
        "Fewer false positives."
      ),
      caution = "Less power: a real difference needs more data to show."
    )
  }
  options$classic <- list(
    priors = best_priors("classic"),
    use_when = paste(
      "Reproducing results of the BEST package, or small studies where",
      "large differences are possible: it doesn't pull them toward zero."
    ),
    caution = decimal_text(paste(
      "Intervals are wider: 1.3 to 1.8 times the default's with 5 rows per",
      "arm in the package's study, and up to 1.2 times with 10. It expects",
      "data far outside anything observed."
    ))
  )

  rows <- lapply(names(options), function(name) {
    o <- options[[name]]
    tibble::tibble(
      option = name,
      priors = list(o$priors),
      recommended = FALSE,
      believes = describe_effect(o$priors, sd, unit),
      use_when = o$use_when,
      caution = o$caution
    )
  })
  out <- dplyr::bind_rows(rows)
  choice <- recommend_option(goal, past, plausible, beliefs, n)
  out$recommended <- out$option == choice$option
  out$worth <- vapply(out$priors, function(p) {
    prior_rows(effect_prior(p, sd), sd)
  }, numeric(1))
  attr(out, "why") <- choice$why
  attr(out, "sd") <- sd
  attr(out, "rope") <- rope
  attr(out, "goal") <- goal
  out <- result_table(out, "best2_prior_guide")
  out
}

# The recommended option and why. The default, except for estimates with a
# track record of 20 or more experiments, or from small arms with a stated
# range or beliefs. Plans keep the default so their error rates hold.
recommend_option <- function(goal, past, plausible, beliefs, n) {
  if (goal == "plan") {
    return(list(option = "default", why = paste(
      "A plan's error rates hold when the data decide, and the default",
      "counts as less than one row per arm."
    )))
  }
  if (!is.null(past) && nrow(past$experiments) >= 20) {
    return(list(option = "past experiments", why = paste0(
      nrow(past$experiments), " past tests describe the effects to expect: ",
      "estimates borrow from them and stay robust if this test differs."
    )))
  }
  small <- !is.null(n) && n < 30
  if (small && !is.null(beliefs)) {
    return(list(option = "your beliefs", why = paste(
      "With fewer than 30 rows per arm the data alone allow wild",
      "estimates; your stated beliefs keep them plausible."
    )))
  }
  if (small && !is.null(plausible)) {
    return(list(option = "plausible range", why = paste(
      "With fewer than 30 rows per arm the data alone allow wild",
      "estimates; the plausible range keeps them in check."
    )))
  }
  list(option = "default", why = paste(
    "Nothing here calls for more than the default, which counts as less",
    "than one row per arm and lets the data decide."
  ))
}

#' @export
print.best2_prior_guide <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  cat(ui_strong(paste0(
    "Prior choices for ", if (attr(x, "goal") == "plan") {
      "a plan"
    } else {
      "an analysis"
    }
  )), "\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    head <- if (x$recommended[i]) {
      ui_good(ui_strong(paste(
        cli::symbol$tick, x$option[i],
        "(recommended)"
      )))
    } else {
      paste(ui_muted("-"), ui_strong(x$option[i]))
    }
    cat(head, "\n", sep = "")
    cat(paste0("    ", strwrap(x$believes[i], width = 72)), sep = "\n")
    use <- strwrap(paste("Use for:", x$use_when[i]), width = 72)
    cat(paste0("    ", ui_muted(use)), sep = "\n")
    if (nzchar(x$caution[i])) {
      mind <- strwrap(paste("Mind:", x$caution[i]), width = 72)
      cat(paste0("    ", ui_warn(mind)), sep = "\n")
    }
    cat("\n")
  }
  cat(ui_good(paste("Why:", attr(x, "why"))), "\n\n", sep = "")
  cat(ui_muted(paste(
    "Pass one to best_fit(priors = ) or best_plan(priors = ), for example",
    "guide$priors[[1]]. Never centre a prior on the difference you hope",
    "for.\n"
  )))
  invisible(x)
}

# Descriptions -----------------------------------------------------------------

# The prior on the difference as a distribution in outcome units, or in SD
# units when the scale is unknown (sd = NULL gives units of 1 SD).
effect_prior <- function(priors, sd) {
  if (priors$preset == "classic") {
    return(NULL)
  }
  resolve_prior(priors$effect %||% prior_normal(0, default_spread(sd)), sd)
}

prior_centre <- function(prior) {
  p <- prior_parts(prior)
  sum(p$weights * vapply(p$parts, function(c) c$mean, numeric(1)))
}

# `per_arm` is FALSE for one group, or the differences of pairs. The mean of n
# rows has half the variance of a difference of two such means, so the prior is
# worth half as many rows.
describe_effect <- function(priors, sd, unit, per_arm = TRUE) {
  prior <- effect_prior(priors, sd)
  if (is.null(prior)) {
    return(paste(
      "Difference: implied by flat priors on each arm's center; any",
      "difference, up to thousands of SDs, is about equally likely."
    ))
  }
  limits <- prior_quantile(prior, c(0.025, 0.975))
  shown <- function(x) {
    if (is.null(sd) && is.null(priors$effect)) unit(x) else signif(x, 2)
  }
  centre <- prior_centre(prior)
  centred <- if (abs(centre) < 1e-12) {
    "no difference"
  } else {
    paste("a difference of", shown(centre))
  }
  # A prior in outcome units can be weighed against data only when the
  # outcome's SD is known.
  worth <- if (is.null(sd) && !is.null(priors$effect)) {
    " Give the outcome's SD to see how many rows of data it counts as."
  } else {
    rows <- prior_rows(prior, sd) / if (per_arm) 1 else 2
    paste0(" It counts as ", format_rows(rows, per_arm), " of data.")
  }
  paste0(
    "Difference: 95% of the prior lies between ", shown(limits[1]), " and ",
    shown(limits[2]), ", centred on ", centred, ".", worth,
    switch(prior$dist,
      student_t = paste(
        " Heavy tails let a large difference through when the data show",
        "one."
      ),
      mixture = paste0(
        " ", format_percent(prior$weight), " of it is informative; if the ",
        "data disagree, the rest, the default, lets them decide."
      ),
      ""
    )
  )
}

format_rows <- function(rows, per_arm = TRUE) {
  place <- if (per_arm) " per arm"
  if (rows < 1) {
    return(paste0("less than 1 row", place))
  }
  paste0("about ", count_text(signif(rows, 2)), " rows", place)
}

describe_priors <- function(priors, scale = NULL) {
  unit <- function(x) {
    if (is.null(scale)) paste(signif(x, 2), "SD") else signif(x * scale, 2)
  }
  out <- c(difference = sub(
    "^Difference: ", "",
    describe_effect(priors, scale, unit)
  ))
  out[["scales"]] <- if (priors$preset == "classic") {
    "each arm's spread is uniform from 1/1000 to 1000 SDs of the outcome."
  } else {
    paste0(
      "each arm's spread is half-normal; 95% of it lies below ",
      unit(defaults$sigma_scale * stats::qnorm(0.975)), "."
    )
  }
  nu <- priors$nu
  out[["normality"]] <- switch(nu$dist,
    fixed = if (is.infinite(nu$value)) {
      "nu is infinite: the arms are normal, with no allowance for outliers."
    } else {
      paste0("nu is fixed at ", format(nu$value), ".")
    },
    exponential = {
      below <- stats::pexp(max(10 - nu$lower, 0), 1 / nu$mean)
      above <- stats::pexp(max(30 - nu$lower, 0), 1 / nu$mean,
        lower.tail = FALSE
      )
      paste0(
        "nu, from heavy tails to normal, follows ", format(nu), ": ",
        format_percent(below), " of the prior on clear outliers (nu below ",
        "10), ", format_percent(above), " on nearly normal data (above 30)."
      )
    },
    gamma = paste0("nu follows ", format(nu), ".")
  )
  out
}

# Priors from past experiments -------------------------------------------------

#' Turn results into a prior
#'
#' `as_prior()` of a [best_shrink()] result gives the distribution of true
#' effects across past experiments as a prior on the difference of a new
#' one: a Student-t with the fitted location, scale and degrees of freedom,
#' or a normal when the effects were fitted as normal. The estimates of the
#' past experiments must be differences in the same units as the new
#' outcome. The fitted values are posterior medians; their uncertainty is
#' not carried over.
#'
#' @param x A result of [best_shrink()].
#' @param ... Not used.
#' @returns A prior for `best_priors(effect = )`.
#' @references
#' Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A., Spiegelhalter,
#' D., & Neuenschwander, B. (2014). Robust meta-analytic-predictive priors in
#' clinical trials with historical control information. *Biometrics, 70*(4),
#' 1023-1032. \doi{10.1111/biom.12242}
#' @family priors
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' past <- data.frame(
#'   estimate = 0.2 * rt(30, 2) + rnorm(30, 0, 0.2),
#'   std.error = 0.2
#' )
#' shrunk <- best_shrink(past, estimate, std.error)
#' best_priors(effect = as_prior(shrunk))
#' }
as_prior <- function(x, ...) {
  UseMethod("as_prior")
}

#' @export
as_prior.default <- function(x, ...) {
  best2_abort(
    "{.fn as_prior} needs a result of {.fn best_shrink}.",
    class = "best2_error_bad_argument"
  )
}

#' @rdname as_prior
#' @param robust Weight of the weakly informative default in the prior,
#'   from 0 to 1. With 0.2, a new test that contradicts the past is judged
#'   mostly by its own data (Schmidli et al., 2014).
#' @export
as_prior.best2_shrink <- function(x, robust = 0.2, ...) {
  rlang::check_dots_empty()
  ok <- is.numeric(robust) && length(robust) == 1 && !is.na(robust) &&
    robust >= 0 && robust < 1
  if (!ok) {
    best2_abort(
      c(
        "{.arg robust} must be a number from 0 up to, but not including, 1.",
        "i" = "0.2 keeps a fifth of the default in the prior; 0 keeps none."
      ),
      class = "best2_error_bad_argument"
    )
  }
  # The predictive distribution of the effect of a new experiment, drawn
  # over the posterior of the distribution of effects, so the uncertainty of
  # its location, scale and nu is carried into the prior.
  new <- new_effects(x)
  # The nonparametric fit is a handful of points, which a t can't describe.
  # Among priors with a given mean and variance the normal is the least
  # favourable, so its Bayes rule is the safest one when only the mean and
  # spread of past effects are trusted (Koenker & Gu, 2026, sec. 3.2).
  informative <- if (x$effects %in% c("normal", "nonparametric")) {
    prior_normal(mean(new), stats::sd(new))
  } else {
    fit_student_t(new)
  }
  if (robust == 0) {
    return(informative)
  }
  prior_mixture(informative, weight = 1 - robust)
}

# Maximum likelihood Student-t for draws, with df of at least 1.
fit_student_t <- function(x) {
  negative_log_lik <- function(theta) {
    z <- (x - theta[1]) / exp(theta[2])
    log_density <- stats::dt(z, 1 + exp(theta[3]), log = TRUE) - theta[2]
    -sum(log_density)
  }
  start <- c(stats::median(x), log(stats::mad(x)), log(3))
  best <- stats::optim(start, negative_log_lik,
    method = "Nelder-Mead",
    control = list(maxit = 2000)
  )$par
  prior_student_t(best[1], exp(best[2]), df = 1 + exp(best[3]))
}

# Charts -----------------------------------------------------------------------

#' Plot priors
#'
#' Draws what the prior on the difference believes, in the units of the
#' outcome when the scale is known: the density, the middle 95%, and the
#' ROPE. `autoplot()` of a [best_prior_guide()] draws its options together,
#' with the recommended one in bold.
#'
#' @param object A [best_priors()] or [best_prior_guide()] object.
#' @param baseline,sd Outcome values from before the study, or the outcome
#'   SD, for the units. Without them the axis is in SDs of the outcome.
#' @param rope The ROPE to shade.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family priors
#' @name prior-charts
#' @examples
#' autoplot(best_priors(), baseline = checkout$minutes_before, rope = 0.25)
NULL

#' @rdname prior-charts
#' @export
autoplot.best2_priors <- function(object,
                                  baseline = NULL,
                                  sd = NULL,
                                  rope = NULL,
                                  style = getOption("best2.style", "modern"),
                                  ...) {
  rlang::check_dots_empty()
  if (!is.null(baseline)) sd <- stats::sd(as.numeric(baseline))
  draw_prior_options(
    list(default = object),
    recommended = "default", sd = sd,
    rope = check_rope(rope), style = resolve_style(style)
  )
}

#' @rdname prior-charts
#' @export
autoplot.best2_prior_guide <- function(object,
                                       style = getOption(
                                         "best2.style",
                                         "modern"
                                       ),
                                       ...) {
  rlang::check_dots_empty()
  priors <- stats::setNames(object$priors, object$option)
  draw_prior_options(
    priors,
    recommended = object$option[object$recommended],
    sd = attr(object, "sd"), rope = attr(object, "rope"),
    style = resolve_style(style)
  )
}

draw_prior_options <- function(priors, recommended, sd, rope, style) {
  priors <- priors[!vapply(
    priors, function(p) p$preset == "classic",
    logical(1)
  )]
  span <- max(vapply(names(priors), function(name) {
    max(abs(prior_quantile(
      effect_prior(priors[[name]], sd),
      c(0.005, 0.995)
    )))
  }, numeric(1)))
  grid <- seq(-span, span, length.out = 600)
  data <- dplyr::bind_rows(lapply(names(priors), function(name) {
    prior <- effect_prior(priors[[name]], sd)
    tibble::tibble(
      option = name, x = grid,
      density = prior_density(prior, grid)
    )
  }))
  data$option <- factor(data$option, levels = names(priors))
  data$main <- data$option == recommended
  # Up to six options; purple and teal extend the style's colours.
  palette <- c(
    style$treatment, style$reference, style$ink, "#7B5EA7", "#1B9E8F",
    style$muted
  )
  colors <- stats::setNames(palette[seq_along(priors)], names(priors))
  unit <- if (is.null(sd)) {
    "Difference, in SDs of the outcome"
  } else {
    "Difference, in outcome units"
  }
  main <- effect_prior(priors[[recommended]], sd)
  limits <- prior_quantile(main, c(0.025, 0.975))
  plot <- ggplot2::ggplot(data, ggplot2::aes(.data$x, .data$density))
  if (!is.null(rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = rope[1], xmax = rope[2], ymin = -Inf, ymax = Inf,
      fill = style$rope, alpha = 0.18
    )
  }
  plot +
    ggplot2::geom_vline(xintercept = 0, color = style$ink, linewidth = 0.4) +
    ggplot2::geom_line(
      ggplot2::aes(color = .data$option, linewidth = .data$main)
    ) +
    ggplot2::scale_linewidth_manual(
      values = c(`TRUE` = 1.4, `FALSE` = 0.6),
      guide = "none"
    ) +
    ggplot2::scale_color_manual(values = colors, name = NULL) +
    ggplot2::labs(
      title = paste0(
        "The ", recommended, " prior: 95% of differences between ",
        signif(limits[1], 2), " and ", signif(limits[2], 2)
      ),
      subtitle = wrap_text(paste0(
        "What each prior believes about the difference before the data.",
        if (!is.null(rope)) " Shaded: the ROPE." else "",
        " A flat curve over the plausible range lets the data decide."
      )),
      x = unit,
      y = NULL,
      alt = paste0(
        "Prior densities of the difference for ", length(priors),
        " options; the ", recommended, " prior puts 95% between ",
        signif(limits[1], 2), " and ", signif(limits[2], 2), "."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      axis.text.y = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_blank(),
      legend.position = if (length(priors) > 1) "top" else "none",
      legend.justification = "left"
    )
}

# References ----------------------------------------------------------------
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
