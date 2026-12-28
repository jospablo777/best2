#' Summaries of a fit
#'
#' `print()` shows the estimate, its interval and the probabilities that
#' matter for a decision. `tidy()` returns one row per parameter, `glance()`
#' one row per fit, and `as_draws_df()` the posterior draws in outcome units,
#' ready for `posterior`, `bayesplot`, `tidybayes` and `ggdist`. `summary()`
#' calls [best_effects()].
#'
#' With covariates, `print()` adds what they bought: the share of the
#' outcome variance they explain, the variance of the difference relative to
#' no adjustment, and the effective traffic multiplier, its inverse, the
#' number of times more rows the test would need without them (Deng et al.,
#' 2013; Lin, 2013). When adjustment moves the estimate by more than its
#' posterior SD, a line says why. `glance()` returns the variance ratio as
#' `variance_ratio`.
#'
#' Printed digits follow the width of the interval and never go below the
#' Monte Carlo standard error of the median. The limits of an interval move more
#' than its median from one seed to another. The print says by how much, so
#' you know which digits to quote, and `best_sampler("precise")` halves it.
#'
#' @param x,object An object returned by [best_fit()].
#' @param conf.level Probability covered by the equal-tailed interval.
#' @param ... Passed from `summary()` to [best_effects()]. Unused in the other
#'   methods.
#' @returns A tibble. `as_draws_df()` returns a `draws_df`, and `print()`
#'   returns its input invisibly.
#' @references
#' Lin, W. (2013). Agnostic notes on regression adjustments to experimental
#' data: Reexamining Freedman's critique. *The Annals of Applied Statistics,
#' 7*(1), 295-318. \doi{10.1214/12-AOAS583}
#' @name best2_fit-methods
#' @family fitting
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' fit
#' tidy(fit)
#' glance(fit)
#' }
NULL

#' @rdname best2_fit-methods
#' @export
print.best2_fit <- function(x, ...) {
  arms <- x$arms
  if (nrow(arms) > 2) {
    print_many_arms(x)
    return(invisible(x))
  }
  cat(ui_strong(format_header(x)), "\n", sep = "")
  cat_estimand(x)
  cat("\n")
  if (!x$diagnostics$converged) {
    cli::cat_line(ui_warn(paste0(
      "  ! The sampler did not converge. ", refit_advice(x),
      " before reading these numbers.\n"
    )))
  }
  shown <- display_scale(x)
  difference <- x$draws$difference * shown$multiplier
  limits <- posterior_interval(difference)
  digits <- choose_digits(difference, limits)
  cat(
    "  ", ui_strong(paste0(
      format_number(stats::median(difference), digits), shown$unit
    )),
    "  ", interval_label(), " ", brackets(
      format_number(limits[1], digits), format_number(limits[2], digits)
    ), "\n\n",
    sep = ""
  )
  if (!is.null(x$unadjusted)) {
    u <- x$unadjusted[[1]] * shown$multiplier
    u_limits <- posterior_interval(u)
    cat(
      "  Without covariates: ", format_number(stats::median(u), digits),
      " ", brackets(
        format_number(u_limits[1], digits), format_number(u_limits[2], digits)
      ), "\n",
      sep = ""
    )
    cat(format_adjustment(x, difference, u), "\n", sep = "")
  }
  if (is_paired(x) && is.finite(x$pair$correlation)) {
    cat(ui_muted(format_pairs(x)), "\n\n", sep = "")
  }
  cat(format_probabilities(x, x$draws$difference, digits), sep = "\n")
  cat("\n")
  cat_wrapped(ui_muted(paste0(format_footer(x), format_limit_error(x))))
  cat_hints(x)
  invisible(x)
}

# How far another seed would leave the limits, so that nobody quotes digits that
# are noise.
format_limit_error <- function(x) {
  error <- limit_error(x)
  if (is.null(error)) {
    return("")
  }
  shown <- display_scale(x)
  paste0(
    " Another seed would move the limits by about ",
    format_limit(signif(error$size * shown$multiplier, 2)), shown$unit, "."
  )
}

# The precision bought by the covariates, computed from each arm's own slopes.
# Where the arms don't overlap a slope comes from the prior, and the number
# would claim a gain the fit doesn't have.
no_overlap_gain <- function(x) {
  classes <- x$notes$class
  if ("best2_warning_covariate_no_overlap" %in% classes) {
    return(NULL)
  }
  x$covariates$gain
}

# What the covariates did: the precision they bought, and, when the
# adjusted estimate moved by more than its posterior SD, why it moved.
# Nubank found that teams need this explanation to trust CUPED (Nubank
# Experimentation Platform team, 2025, lesson 3).
format_adjustment <- function(x, difference, unadjusted) {
  gain <- no_overlap_gain(x)
  lines <- character()
  if (!is.null(gain)) {
    lines <- c(lines, ui_muted(paste0(
      "  Covariates explain ", format_percent(mean(gain$r2)),
      " of the outcome variance: the difference has ",
      format_ratio_percent(gain$variance_ratio[1]),
      " of its unadjusted variance, ",
      "worth ", fixed_text(gain$multiplier[1], 2), " times the rows."
    )))
  }
  moved <- abs(stats::median(difference) - stats::median(unadjusted))
  if (moved > stats::sd(difference)) {
    lines <- c(lines, ui_muted(paste0(
      "  The adjusted estimate differs from the unadjusted one by more ",
      "than its SD: adjustment removes differences the arms had before ",
      "the test, so the adjusted value is the one to read."
    )))
  }
  paste0(c(lines, ""), collapse = "\n")
}

format_header <- function(x) {
  arms <- x$arms
  header <- if (is_paired(x)) {
    paste0(
      x$names$outcome, ": ", x$pair$treatment, " minus ", x$pair$reference,
      ", within pairs"
    )
  } else if (nrow(arms) == 1) {
    paste0(
      x$names$outcome, ": ", center_name(x), " minus ",
      format(arms$reference_value)
    )
  } else if (nrow(arms) == 2) {
    paste0(x$names$outcome, ": ", arms$name[2], " minus ", arms$name[1])
  } else {
    paste0(
      x$names$outcome, ": ", nrow(arms), " arms against ", arms$name[1],
      " (reference)"
    )
  }
  if (x$prior_only) {
    header <- paste0(header, ", prior only")
  }
  if (length(x$names$covariates) > 0) {
    header <- paste0(
      header, ", adjusted for ", paste(x$names$covariates, collapse = ", "),
      if (isTRUE(x$covariates$common)) " (slopes shared by the arms)"
    )
  }
  header
}

format_probabilities <- function(x, difference, digits) {
  arms <- x$arms
  word <- if (x$better == "higher") "higher" else "lower"
  p_better <- if (x$better == "higher") {
    mean(difference > 0)
  } else {
    mean(difference < 0)
  }
  lines <- if (is_paired(x)) {
    paste0(
      "  ", x$pair$treatment, " ", word, " with probability ",
      format_percent(p_better)
    )
  } else if (nrow(arms) == 1) {
    side <- if (x$better == "higher") "above" else "below"
    paste0(
      "  ", capitalize(center_name(x)), " ", side, " ",
      format(arms$reference_value),
      " with probability ", format_percent(p_better)
    )
  } else {
    paste0(
      "  ", arms$name[2], " ", word, " with probability ",
      format_percent(p_better)
    )
  }
  rope <- x$rope
  if (!is.null(rope)) {
    inside <- mean(difference >= rope[1] & difference <= rope[2])
    above <- mean(difference > rope[2])
    below <- mean(difference < rope[1])
    shown <- display_scale(x)
    limit <- function(v) paste0(format_limit(v * shown$multiplier))
    region <- if (isTRUE(all.equal(-rope[1], rope[2]))) {
      paste0("+/-", limit(rope[2]), shown$unit)
    } else {
      paste0(brackets(limit(rope[1]), limit(rope[2])), shown$unit)
    }
    zones <- c(
      paste0(
        "  Inside ", region, " (too small to matter): ",
        format_percent(inside)
      ),
      paste0(
        "  Higher by more than ", limit(rope[2]), shown$unit, ": ",
        format_percent(above)
      ),
      paste0(
        "  Lower by more than ", limit(-rope[1]), shown$unit, ": ",
        format_percent(below)
      )
    )
    # Colour each zone by what it means for the treatment; the most probable
    # zone in bold.
    meaning <- c(
      "neutral",
      if (x$better == "higher") "favour" else "against",
      if (x$better == "higher") "against" else "favour"
    )
    top <- which.max(c(inside, above, below))
    zones <- vapply(seq_along(zones), function(i) {
      z <- ui_direction(zones[i], meaning[i])
      if (i == top) ui_strong(z) else z
    }, character(1))
    lines <- c(lines, zones)
  }
  lines
}

format_footer <- function(x) {
  arms <- x$arms
  if (identical(x$family, "binomial")) {
    sizes <- paste0(
      arms$name, ": ", commas(arms$successes), " of ",
      commas(arms$n), " (",
      fixed_text(100 * arms$successes / arms$n, 1), "%)",
      collapse = ", "
    )
    model <- if (!is.null(x$matched)) {
      paste0(
        "Paired by ", x$matched$column, ": the same ",
        commas(x$matched$units), " units in every arm, uniform priors"
      )
    } else if (x$priors$preset == "independent") {
      "Independent Beta priors"
    } else {
      paste("Logistic model (Gronau et al., 2021),", priors_label(x$priors))
    }
    return(paste0(sizes, ". ", model, "."))
  }
  if (identical(x$family, "hurdle")) {
    sizes <- paste0(
      arms$name, ": ", commas(arms$n), " rows, ",
      commas(arms$positives), " above zero",
      collapse = "; "
    )
    return(paste0(
      sizes, ". Hurdle model, ", priors_label(x$priors), ": share above zero ",
      "times the lognormal mean of the positive values; means per row compared."
    ))
  }
  if (identical(x$family, "survival")) {
    horizon <- format(signif(x$horizon, 4))
    sizes <- paste0(
      arms$name, ": ", commas(arms$events),
      " events in ", commas(arms$n),
      " units by ", horizon,
      collapse = ", "
    )
    return(paste0(
      sizes, ". Survival curves of any shape; mean time without the event ",
      "up to ", horizon, " compared."
    ))
  }
  if (identical(x$family, "count")) {
    per <- if (is.null(x$names$exposure)) "per unit" else "per unit of exposure"
    sizes <- paste0(
      arms$name, ": ", commas(arms$events), " events in ",
      commas(arms$n), " rows (",
      signif(arms$events / arms$exposure, 3), " ", per, ")",
      collapse = ", "
    )
    return(paste0(
      sizes, ". Negative binomial model, ", priors_label(x$priors),
      "; mean counts ", per, " compared."
    ))
  }
  if (identical(x$family, "lognormal")) {
    sizes <- paste0(arms$name, ": ", commas(arms$n), " rows",
      collapse = ", "
    )
    return(paste0(
      sizes, ". Lognormal model, ", priors_label(x$priors), "; means compared."
    ))
  }
  sizes <- if (is_paired(x)) {
    paste0(commas(arms$n), " pairs")
  } else if (nrow(arms) == 1) {
    paste0(commas(arms$n), " rows")
  } else {
    paste0(arms$name, ": ", commas(arms$n), " rows",
      collapse = ", "
    )
  }
  model <- if (is.infinite(x$priors$nu$value %||% 1)) "Normal" else "Student-t"
  paste0(
    sizes, ". ", model, " model",
    if (is_paired(x)) " of the differences", ", ", priors_label(x$priors),
    if (means_only(x)) "; means compared", "."
  )
}

priors_label <- function(priors) {
  own <- !is.null(priors$effect) || !is.null(priors$center)
  paste(if (own) "your own" else priors$preset, "priors")
}

# Conversion rates show differences in percentage points.
display_scale <- function(x) {
  if (identical(x$family, "binomial")) {
    list(multiplier = 100, unit = " points")
  } else {
    list(multiplier = 1, unit = "")
  }
}

print_many_arms <- function(x) {
  arms <- x$arms
  cat_wrapped(format_header(x))
  cat_estimand(x)
  cat("\n")
  if (!x$diagnostics$converged) {
    cli::cat_line(ui_warn(paste0(
      "! The sampler did not converge. ", refit_advice(x),
      " before reading these numbers.\n"
    )))
  }
  shown <- display_scale(x)
  # The probability is the one of the side that favours the treatment.
  lower <- x$better == "lower"
  rows <- lapply(seq_len(nrow(arms) - 1), function(i) {
    draws <- x$draws[[x$contrasts$variable[i]]] * shown$multiplier
    limits <- posterior_interval(draws)
    digits <- choose_digits(draws, limits)
    data.frame(
      arm = arms$name[i + 1],
      difference = format_number(stats::median(draws), digits),
      interval = brackets(
        format_number(limits[1], digits), format_number(limits[2], digits)
      ),
      p_better = format_percent(mean(if (lower) draws < 0 else draws > 0))
    )
  })
  table <- do.call(rbind, rows)
  names(table) <- c(
    "arm", paste0("difference", if (nzchar(shown$unit)) " (points)"),
    interval_label(),
    paste0("P(", if (lower) "lower" else "higher", " than ", arms$name[1], ")")
  )
  print(table, row.names = FALSE, right = FALSE)
  cat("\n")
  cat_wrapped(format_footer(x))
  cat_hints(x)
}

# Digits: two significant digits of the half-width of the interval, and no
# digit below the Monte Carlo standard error of the median (Vehtari et al.,
# 2021).
choose_digits <- function(draws, limits) {
  half_width <- diff(limits) / 2
  digits <- width_digits(half_width)
  if (!is.finite(half_width) || half_width <= 0) {
    return(digits)
  }
  mcse <- tryCatch(posterior::mcse_median(draws), error = function(e) NA)
  if (is.finite(mcse) && mcse > 0) {
    digits <- min(digits, max(0, -floor(log10(mcse))))
  }
  digits
}

# Two significant digits of the half-width of an interval, as decimals.
width_digits <- function(half_width) {
  half_width <- half_width[is.finite(half_width) & half_width > 0]
  if (length(half_width) == 0) {
    return(2)
  }
  max(0, 1 - floor(log10(min(half_width))))
}

format_number <- function(x, digits) {
  # A value that rounds to zero is written 0, not -0.
  x[!is.na(x) & abs(x) < 0.5 * 10^-digits] <- 0
  formatC(x, format = "f", digits = digits, big.mark = thousands_mark(x))
}

# ROPE limits are printed as the user gave them: 100,000 and not 1e+05.
format_limit <- function(x) {
  vapply(x, function(v) {
    format(
      signif(v, 6),
      drop0trailing = TRUE, big.mark = thousands_mark(v),
      scientific = if (isTRUE(abs(v) >= 1000 && abs(v) < 1e15)) FALSE else NA
    )
  }, character(1))
}

# A ratio that can pass 100%, such as a variance after adjustment that the
# degrees of freedom of the slopes made larger than before.
format_ratio_percent <- function(p) {
  if (p > 0.99) paste0(round(100 * p), "%") else format_percent(p)
}

#' @rdname best2_fit-methods
#' @export
summary.best2_fit <- function(object, ...) {
  best_effects(object, ...)
}

#' @export
generics::tidy

#' @rdname best2_fit-methods
#' @export
tidy.best2_fit <- function(x, conf.level = 0.95, ...) { # nolint
  check_mass(conf.level, "conf.level")
  probs <- c((1 - conf.level) / 2, (1 + conf.level) / 2)
  variables <- setdiff(posterior::variables(x$draws), c("lprior", "log_lik"))
  summary <- quiet_capped_ess(
    x$draws |>
      posterior::subset_draws(variable = variables) |>
      posterior::summarise_draws(
        estimate = stats::median,
        std.error = stats::sd,
        ~ stats::quantile(.x, probs, names = FALSE),
        "rhat", "ess_bulk", "ess_tail"
      )
  )
  tibble::tibble(
    term = summary$variable,
    estimate = summary$estimate,
    std.error = summary$std.error,
    conf.low = summary[[4]],
    conf.high = summary[[5]],
    rhat = summary$rhat,
    ess_bulk = summary$ess_bulk,
    ess_tail = summary$ess_tail
  )
}

#' @export
generics::glance

#' @rdname best2_fit-methods
#' @export
glance.best2_fit <- function(x, ...) {
  diagnostics <- x$diagnostics
  table <- diagnostics$table
  tibble::tibble(
    nobs = sum(x$arms$n),
    n_arms = nrow(x$arms),
    n_points = nrow(x$points) %||% NA_integer_,
    n_draws = posterior::ndraws(x$draws),
    rhat_max = max(table$rhat),
    ess_min = min(table$ess_bulk, table$ess_tail),
    divergences = diagnostics$divergences,
    seconds = diagnostics$seconds,
    converged = diagnostics$converged,
    variance_ratio = no_overlap_gain(x)$variance_ratio[1] %||% NA_real_
  )
}

#' @export
posterior::as_draws_df

#' @rdname best2_fit-methods
#' @export
as_draws_df.best2_fit <- function(x, ...) {
  x$draws
}
