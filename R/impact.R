#' What a test, or a year of tests, brings in total
#'
#' A test reports a difference per unit. The people who decide ask for the
#' total: how many minutes saved, how much revenue, what share of the whole
#' business. `best_impact()` answers for one test, from a [best_fit()], and
#' for a program of launches, from a [best_shrink()], and carries the
#' uncertainty of the effect into the answer.
#'
#' *One test.* With `reach`, the units that will meet the change, the total is
#' the difference per unit times `reach`. With `coverage`, the share of the
#' metric's total that comes from the units in the test, the global lift is
#' the relative lift of the test times `coverage`: a checkout that lifts its
#' own revenue by 10% and brings 20% of all the revenue lifts the whole by 2%
#' (Datadog, 2026; Ye, 2025). Coverage is a share of the metric and not of
#' the users, and it holds for metrics that add up over units. Ratio metrics,
#' such as revenue per session, do not dilute this way (Deng & Hu, 2015);
#' compute those on everyone with [best_ratio()].
#'
#' A total is a sum, so it needs means. The default Student-t model estimates
#' the center of each arm, which is the mean only when the outcome is
#' symmetric. With skewed outcomes, such as revenue, `best_impact()` warns
#' when the two disagree; fit those with `family = "mean"`.
#'
#' *A program of launches.* Adding up the raw estimates of the winners gives
#' too much, since the winners were partly lucky. `best_impact()` adds up the
#' shrunken effects of the launched tests and shows the raw sum next to it.
#' With `date` it adds them up over time, and `autoplot()` draws the two
#' curves. The tests that were not launched are reported on their own line,
#' as what the program avoided. That number takes for granted that every one
#' of them would have shipped without a test, which is seldom true (Stotz et
#' al., 2026), so it is never added to the gain.
#'
#' Shrinking removes most of the winner's curse and not all of it: the tests
#' are launched because their shrunken effects came out high, with a
#' distribution of effects that was itself estimated from them. With
#' `effects = "nonparametric"`, `best_impact()` replays the whole program 200
#' times from the fitted distribution, with the same launch rule, and takes
#' away the optimism that it finds. This takes a few seconds, and needs the
#' launches to be those of the rule. A `"t"` or `"normal"` fit carries the
#' uncertainty of the distribution and gives intervals that hold the truth,
#' and its total still runs high when most changes do nothing: by 20% in our
#' simulations (`vignette("inference-tests")`). With 50 tests or more, prefer
#' the nonparametric fit for this question.
#'
#' Three assumptions do most of the work, and no data of the test can check
#' them. The effect lasts (`persistence`), the units to come are like the
#' units of the test, and the effects of several launches add up. The only
#' direct check is a holdback: a group that gets none of the changes.
#'
#' @section Formulas:
#' With \eqn{\Delta} the difference per unit, \eqn{R} the reach, \eqn{h} the
#' persistence, \eqn{v} the value of one outcome unit and \eqn{C} the cost,
#' \deqn{\mathrm{total} = h R \Delta, \quad
#'   \mathrm{net} = \pm v h R \Delta - C, \quad
#'   \mathrm{global\ lift} = h\, q\, \Delta / \mu_r,}{total = h R Delta,
#'   net = +/- v h R Delta - C, global lift = h q Delta / mu_r,}
#' where the sign is negative when lower is better, \eqn{\mu_r} is the mean of
#' the reference and \eqn{q} the coverage: the metric's total over the units
#' in the test, divided by its total over everyone, both without the change.
#' The formulas are applied to every posterior draw. For a program with
#' launched set \eqn{L} and effects \eqn{\theta_j}{theta_j},
#' \deqn{\mathrm{total} = h \sum_{j \in L} R_j \theta_j, \quad
#'   \mathrm{avoided} = -h \sum_{j \notin L} R_j \theta_j.}{total = h sum over
#'   L of R_j theta_j, avoided = -h sum over the rest of R_j theta_j.}
#'
#' @param x A fit from [best_fit()] with two or more arms, or the result of
#'   [best_shrink()].
#' @param reach Units that the change reaches over the period you care about,
#'   such as the visitors of one year. For a program, one number or one per
#'   test, in the order of `x$experiments`.
#' @param coverage Share of the metric's total that comes from the units in
#'   the test, between 0 and 1. For a program whose estimates are relative
#'   lifts, give `coverage` in place of `reach`, one number or one per test,
#'   to get the lift of the whole business.
#' @param persistence Average share of the effect that lasts over the period:
#'   one number, or two for a range within which every value is equally
#'   likely. The default 1 keeps the whole effect.
#' @param value Worth of one unit of the outcome, such as the cost of one
#'   minute.
#' @param cost One-time cost of the change, in the units of `value`.
#' @param contrast Which treatment to compare with the reference, for fits
#'   with more than two arms.
#' @param launched Which tests shipped: `TRUE` or `FALSE` per test. Default,
#'   the launch rule of [best_shrink()].
#' @param date Optional launch date of each test, for the curve over time.
#' @param mass,interval As in [best_effects()].
#' @param seed Seed for the draws of `persistence` and for the replays of
#'   nonparametric shrinkage fits.
#' @param ... Not used.
#' @returns An object of class `best2_impact`: a tibble `summary` with one row
#'   per `quantity`, its `median` and interval `lower` and `upper`, and
#'   `p_positive`, the probability that it is above zero; the posterior
#'   `draws` of each quantity; `raw_total`, the total that the raw estimates
#'   promise; and for a program a tibble `timeline` with the sum after each
#'   launch. `autoplot()` draws the posterior of one test or the curve of a
#'   program.
#' @references
#' Datadog. (2026). *Global lift* and *Cumulative impact*. Datadog
#' documentation. Retrieved December 18, 2026, from
#' <https://docs.datadoghq.com/experiments/statistics/global_lift/> and
#' <https://docs.datadoghq.com/experiments/concepts/cumulative_impact/>
#'
#' Deng, A., & Hu, V. (2015). Diluted treatment effect estimation for trigger
#' analysis in online controlled experiments. In *Proceedings of the Eighth
#' ACM International Conference on Web Search and Data Mining* (pp. 349-358).
#' \doi{10.1145/2684822.2685307}
#'
#' Laird, N. M., & Louis, T. A. (1987). Empirical Bayes confidence intervals
#' based on bootstrap samples. *Journal of the American Statistical
#' Association, 82*(399), 739-750. \doi{10.1080/01621459.1987.10478490}
#'
#' Stotz, N., `r "M\u00fcller"`, M. J. I., Alvarez, A., Anderson, K., Filev,
#' R., Gregory, D., Haydon, M., et al. (2026). *Top challenges in online
#' experimentation: Insights from the 2026 Booking.com Experimentation
#' Conference*.
#'
#' Ye, J. (2025, June 20). Measuring commercial impact at scale at Canva.
#' *Canva Engineering Blog*.
#' <https://www.canva.dev/blog/engineering/measuring-commerical-impact-at-scale/>
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm, better = "lower", seed = 1)
#' # 200,000 checkouts a year, a minute of waiting costs 0.10 dollars, the
#' # change costs 5,000, and between half and all of the effect will last.
#' impact <- best_impact(fit,
#'   reach = 200000, value = 0.1, cost = 5000, persistence = c(0.5, 1)
#' )
#' impact
#' autoplot(impact)
#'
#' set.seed(1)
#' true <- 0.2 * rt(40, 3)
#' past <- data.frame(
#'   id = 1:40, lift = true + rnorm(40, 0, 0.3), se = 0.3,
#'   day = as.Date("2026-01-05") + 7 * (1:40)
#' )
#' shrunk <- best_shrink(past, lift, se, label = id)
#' year <- best_impact(shrunk, date = past$day)
#' year
#' autoplot(year)
#' }
best_impact <- function(x, ...) {
  UseMethod("best_impact")
}

#' @export
best_impact.default <- function(x, ...) {
  best2_abort(
    "{.arg x} must come from {.fn best_fit} or {.fn best_shrink}, not be
     {.obj_type_friendly {x}}.",
    class = "best2_error_bad_fit"
  )
}

#' @rdname best_impact
#' @export
best_impact.best2_fit <- function(x,
                                  reach = NULL,
                                  coverage = NULL,
                                  persistence = 1,
                                  value = 1,
                                  cost = 0,
                                  contrast = 1,
                                  mass = 0.95,
                                  interval = interval_type(),
                                  seed = 1,
                                  ...) {
  rlang::check_dots_empty()
  check_result(x)
  arms <- x$arms
  if (nrow(arms) < 2) {
    best2_abort(
      "{.fn best_impact} needs two or more arms.",
      class = "best2_error_unsupported"
    )
  }
  if (!contrast %in% seq_len(nrow(arms) - 1)) {
    best2_abort(
      "{.arg contrast} must be a number from 1 to {nrow(arms) - 1}.",
      class = "best2_error_bad_argument"
    )
  }
  if (is.null(reach) && is.null(coverage)) {
    best2_abort(
      c(
        "Give {.arg reach}, {.arg coverage} or both.",
        "i" = "{.arg reach} is the number of units the change will meet;
               {.arg coverage} the share of the metric's total that comes from
               the units in the test."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(reach)) check_multiplier(reach, "reach", 1)
  if (!is.null(coverage)) check_multiplier(coverage, "coverage", 1, max = 1)
  check_number(value, "value")
  check_number(cost, "cost")
  if (is.null(reach) && (value != 1 || cost != 0)) {
    best2_abort(
      "{.arg value} and {.arg cost} need {.arg reach}.",
      class = "best2_error_bad_argument"
    )
  }
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  effect <- contrast_draws(x, contrast)
  lasting <- persistence_draws(persistence, length(effect$difference), seed)
  sign <- if (identical(x$better, "lower")) -1 else 1
  raw <- if (uses_centers(x)) {
    gap <- mean_gap(x, contrast, effect$difference)
    if (gap$outside) {
      best2_warn(
        c(
          "A total is a sum, so it needs the difference in means, and this fit
           estimates the difference in centers.",
          "x" = "{gap$lead} differ by {signif(gap$center, 3)} and the raw
                 means by {signif(gap$raw, 3)}: {.var {x$names$outcome}} is
                 skewed.",
          "i" = "Refit with {.code family = \"mean\"}? See
                 {.code vignette(\"skewed-outcomes\")}."
        ),
        class = "best2_warning_skew"
      )
    }
    gap$raw
  }
  draws <- list()
  if (!is.null(reach)) {
    draws$total <- lasting * reach * effect$difference
    if (value != 1 || cost != 0) {
      draws$net <- sign * value * draws$total - cost
    }
  }
  if (!is.null(coverage)) {
    lift <- metric_table$lift_pct$compute(effect)
    report_undefined(lift, "lift_pct")
    draws$global_lift_pct <- lasting * coverage * as.numeric(lift)
  }
  new_impact(draws, mass, interval,
    kind = "test", outcome = x$names$outcome, better = x$better,
    treatment = arms$name[contrast + 1], reference = arms$name[1],
    reach = reach, coverage = coverage, persistence = persistence,
    value = value, cost = cost,
    raw_total = if (!is.null(raw) && !is.null(reach)) {
      raw * reach * mean(persistence)
    }
  )
}

# Three digits, never in scientific notation: totals are read by everyone.
big_number <- function(v) {
  format(signif(v, 3),
    big.mark = thousands_mark(v), scientific = FALSE, trim = TRUE,
    drop0trailing = TRUE
  )
}

# The Student-t model estimates centers; the other families estimate means.
# With covariates the raw means are not the adjusted ones, so there is nothing
# to compare.
uses_centers <- function(fit) {
  (fit$family %||% "student") == "student" && !means_only(fit) &&
    length(fit$names$covariates) == 0
}

#' @rdname best_impact
#' @export
best_impact.best2_shrink <- function(x,
                                     reach = NULL,
                                     coverage = NULL,
                                     persistence = 1,
                                     launched = NULL,
                                     date = NULL,
                                     mass = 0.95,
                                     interval = interval_type(),
                                     seed = 1,
                                     ...) {
  rlang::check_dots_empty()
  experiments <- x$experiments
  count <- nrow(experiments)
  if (!is.null(reach) && !is.null(coverage)) {
    best2_abort(
      c(
        "Give {.arg reach} or {.arg coverage}, not both.",
        "i" = "{.arg reach} is for effects per unit, {.arg coverage} for
               relative lifts."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(reach)) check_multiplier(reach, "reach", c(1, count))
  if (!is.null(coverage)) {
    check_multiplier(coverage, "coverage", c(1, count), max = 1)
  }
  weight <- rep_len(reach %||% coverage %||% 1, count)
  launched <- launched %||% experiments$launch
  if (!is.logical(launched) || length(launched) != count || anyNA(launched)) {
    best2_abort(
      "{.arg launched} must hold {.code TRUE} or {.code FALSE} for each of the
       {count} tests.",
      class = "best2_error_bad_argument"
    )
  }
  if (!any(launched)) {
    best2_abort(
      "No test was launched, so there is no impact to add up.",
      class = "best2_error_bad_argument"
    )
  }
  check_dates(date, count)
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))

  effects <- program_draws(x, launched, seed)
  lucky <- attr(effects, "optimism")
  effects <- effects * persistence_draws(persistence, nrow(effects), seed)
  effects <- sweep(effects, 2, weight, `*`)
  raw <- experiments$estimate * weight * mean(persistence)
  order_launch <- which(launched)
  if (!is.null(date)) {
    order_launch <- order_launch[order(date[order_launch])]
  }
  running <- effects[, order_launch, drop = FALSE]
  for (j in seq_along(order_launch)[-1]) {
    running[, j] <- running[, j] + running[, j - 1]
  }
  draws <- list(total = running[, ncol(running)])
  if (!all(launched)) {
    draws$avoided <- -rowSums(effects[, !launched, drop = FALSE])
  }
  limits <- apply(
    running, 2, compute_interval,
    mass = mass, interval = interval
  )
  timeline <- tibble::tibble(
    launch = seq_along(order_launch),
    label = experiments$label[order_launch],
    median = apply(running, 2, stats::median),
    lower = limits[1, ],
    upper = limits[2, ],
    raw = cumsum(raw[order_launch])
  )
  if (!is.null(date)) {
    timeline <- tibble::add_column(timeline,
      date = date[order_launch], .after = "launch"
    )
  }
  new_impact(draws, mass, interval,
    kind = "program", timeline = timeline, raw_total = sum(raw[launched]),
    tests = count, launches = sum(launched), reach = reach,
    optimism = if (!is.null(lucky) && length(unique(weight)) == 1) {
      lucky * weight[1] * mean(persistence)
    },
    coverage = coverage, persistence = persistence
  )
}

new_impact <- function(draws, mass, interval, ...) {
  rows <- lapply(names(draws), function(name) {
    d <- draws[[name]]
    limits <- if (anyNA(d)) {
      c(NA_real_, NA_real_)
    } else {
      compute_interval(d, mass, interval)
    }
    tibble::tibble(
      quantity = name,
      median = stats::median(d),
      lower = limits[[1]],
      upper = limits[[2]],
      p_positive = mean(d > 0)
    )
  })
  structure(
    list(
      summary = dplyr::bind_rows(rows), draws = draws, mass = mass,
      interval = interval, ...
    ),
    class = "best2_impact"
  )
}

# Draws of the true effects of a program, one column per experiment.
#
# A Stan fit keeps draws that carry the uncertainty about the distribution of
# effects. A nonparametric fit is a point estimate of that distribution, so
# the program is replayed with a parametric bootstrap (Laird & Louis, 1987):
# new true effects from the smooth fit, new estimates, a new fit. Each replay
# gives two things. Its fit, applied to the real estimates, gives a draw that
# carries the uncertainty of the fit. And its launches, whose true effects are
# known there, show by how much the shrunken effects of the selected tests
# still exceed the truth; that optimism is taken away from the draws.
# In validation/impact.R the correction cuts the error of the total from 13-29%
# to 1-5% of the truth and takes its interval from 84% to its level.
program_draws <- function(shrink, launched, seed, replays = 200L) {
  if (!is.null(shrink$effect_draws)) {
    return(shrink$effect_draws)
  }
  e <- shrink$experiments
  fit <- shrink$npmle
  if (is.null(fit$smooth_mass)) {
    best2_abort(
      c(
        "This {.fn best_shrink} result was saved by an older version of best2
         and can't be added up.",
        "i" = "Run {.fn best_shrink} again?"
      ),
      class = "best2_error_unsupported"
    )
  }
  se <- e[["pooled_se"]] %||% e$std.error
  df <- e[["df"]] %||% rep(Inf, nrow(e))
  n <- nrow(e)
  # The launch rule is known only when the launches follow it.
  by_rule <- identical(launched, e$launch)
  each <- 5L
  replay <- function() {
    true <- sample(fit$grid, n, TRUE, fit$smooth_mass)
    x <- true + se * stats::rt(n, df)
    again <- npmle_fit(x, se, df, grid_size = 100L)
    posterior <- npmle_posterior(again, x, se, df)
    mean <- drop(posterior %*% again$grid)
    smooth <- smooth_prior(again, x, se, df)
    launch <- if (is.null(shrink$fdr)) {
      mean > shrink$cost
    } else {
      over <- again$grid > shrink$cost
      above <- pmin(
        rowSums(posterior[, over, drop = FALSE]),
        rowSums(npmle_posterior(smooth, x, se, df)[, over, drop = FALSE])
      )
      launch_rule(mean, above, shrink$cost, shrink$fdr)
    }
    real <- npmle_posterior(smooth, e$estimate, se, df)
    draws <- vapply(seq_len(n), function(j) {
      again$grid[sample.int(100L, each, TRUE, real[j, ])]
    }, numeric(each))
    list(
      draws = draws,
      launched = sum((mean - true)[launch]),
      other = sum((mean - true)[!launch])
    )
  }
  tick <- start_progress(replays, "Replaying the program")
  runs <- with_package_seed(seed, lapply(seq_len(replays), function(i) {
    tick()
    replay()
  }))
  draws <- do.call(rbind, lapply(runs, `[[`, "draws"))
  optimism <- c(
    launched = mean(vapply(runs, `[[`, numeric(1), "launched")),
    other = mean(vapply(runs, `[[`, numeric(1), "other"))
  )
  if (!by_rule) optimism[] <- 0
  # Noisier tests owe more to luck, so they carry more of the correction.
  share <- function(set) if (any(set)) se * set / sum(se[set]) else 0 * se
  center <- e$mean - optimism[["launched"]] * share(launched) -
    optimism[["other"]] * share(!launched)
  draws <- sweep(draws, 2, center - colMeans(draws), `+`)
  attr(draws, "optimism") <- if (by_rule) optimism[["launched"]]
  draws
}

persistence_draws <- function(persistence, n, seed,
                              call = rlang::caller_env()) {
  ok <- is.numeric(persistence) && length(persistence) %in% 1:2 &&
    all(is.finite(persistence)) && all(persistence >= 0) &&
    !is.unsorted(persistence)
  if (!ok) {
    best2_abort(
      c(
        "{.arg persistence} must be one number, or a lower and an upper limit,
         of at least 0.",
        "i" = "{.code persistence = c(0.5, 1)} says that between half and all
               of the effect lasts."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (length(persistence) == 1) {
    return(rep(persistence, n))
  }
  withr::with_seed(
    seed, stats::runif(n, persistence[1], persistence[2])
  )
}

check_multiplier <- function(x, name, sizes, max = Inf,
                             call = rlang::caller_env()) {
  ok <- is.numeric(x) && length(x) %in% sizes && all(is.finite(x)) &&
    all(x > 0) && all(x <= max)
  if (!ok) {
    size <- if (length(sizes) == 1) {
      "one number"
    } else {
      "one number, or one per test,"
    }
    range <- if (is.finite(max)) "above 0 and up to 1" else "above 0"
    best2_abort(
      "{.arg {name}} must be {size} {range}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

check_dates <- function(date, count, call = rlang::caller_env()) {
  if (is.null(date)) {
    return(invisible())
  }
  ok <- (inherits(date, "Date") || inherits(date, "POSIXct")) &&
    length(date) == count && !anyNA(date)
  if (!ok) {
    best2_abort(
      "{.arg date} must hold one date per test; turn text into dates with
       {.fn as.Date}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

#' @export
print.best2_impact <- function(x, ...) {
  s <- x$summary
  name <- interval_label(x$mass, x$interval)
  number <- big_number
  line <- function(row, unit = "") {
    paste0(
      number(row$median), unit, ", ", name, " ",
      brackets(number(row$lower), number(row$upper)), unit
    )
  }
  row <- function(quantity) s[s$quantity == quantity, ]
  if (x$kind == "program") {
    print_program_impact(x, row, line, number)
    return(invisible(x))
  }
  lower <- identical(x$better, "lower")
  cat(ui_strong(paste0(
    "Impact of ", x$treatment, " against ", x$reference
  )), "\n", sep = "")
  if ("total" %in% s$quantity) {
    cat("  ", x$outcome, " over ", number(x$reach), " units: ",
      line(row("total")), "\n",
      sep = ""
    )
    if (!is.null(x$raw_total)) {
      cat(ui_muted(paste0(
        "  from the centers of the arms; the raw means, which outliers can ",
        "move, give ", number(x$raw_total),
        ". For a total of means refit with family = \"mean\"."
      )), "\n", sep = "")
    }
  }
  if ("net" %in% s$quantity) {
    net <- row("net")
    text <- paste0(
      "  net value", if (x$cost != 0) paste(" after a cost of", number(x$cost)),
      ": ", line(net), "; it pays off with probability ",
      format_percent(net$p_positive)
    )
    direction <- if (net$lower > 0) {
      "favour"
    } else if (net$upper < 0) {
      "against"
    } else {
      "neutral"
    }
    cat(ui_direction(text, direction), "\n", sep = "")
  } else if ("total" %in% s$quantity) {
    p <- row("total")$p_positive
    cat("  probability that it is ", if (lower) "a saving" else "a gain", ": ",
      format_percent(if (lower) 1 - p else p), "\n",
      sep = ""
    )
  }
  if ("global_lift_pct" %in% s$quantity) {
    cat("  change in all the ", x$outcome, ", with ",
      signif(100 * x$coverage, 3), "%",
      " coming from units like these: ",
      line(row("global_lift_pct"), "%"), "\n",
      sep = ""
    )
  }
  cat(ui_muted(persistence_note(x$persistence)), "\n", sep = "")
  invisible(x)
}

print_program_impact <- function(x, row, line, number) {
  total <- row("total")
  cat(ui_strong(paste0(
    "Impact of ", x$launches, " launches out of ", x$tests, " tests"
  )), "\n", sep = "")
  cat("  total: ", line(total), "\n", sep = "")
  cat(ui_warn(paste0(
    "  the raw estimates add up to ", number(x$raw_total),
    if (total$median > 0 && x$raw_total > total$median) {
      paste0(
        ", ", format(signif(x$raw_total / total$median, 2)),
        " times as much: the winner's curse"
      )
    }
  )), "\n", sep = "")
  if ("avoided" %in% x$summary$quantity) {
    cat("  avoided, if every other test had shipped: ", line(row("avoided")),
      "\n",
      sep = ""
    )
  }
  cat(ui_muted(paste0(
    persistence_note(x$persistence),
    " The effects of the launches are taken to add up; only a holdback can ",
    "check that."
  )), "\n", sep = "")
}

persistence_note <- function(persistence) {
  percent <- paste0(signif(100 * persistence, 3), "%")
  if (length(persistence) == 2) {
    return(paste0(
      "  Assumes that between ", percent[1], " and ", percent[2],
      " of the effect lasts."
    ))
  }
  if (persistence == 1) {
    "  Assumes that the whole effect lasts (see `persistence`)."
  } else {
    paste0("  Assumes that ", percent, " of the effect lasts.")
  }
}

#' Plot the impact of one test or of a program
#'
#' For one test, `autoplot()` draws the posterior of the total, or of the net
#' value when there is a `value` or a `cost`, with the part that loses shaded
#' apart. For a program it draws the sum of the shrunken effects after each
#' launch, with its interval, and the sum of the raw estimates (dashed). The
#' gap between the two lines is the winner's curse.
#'
#' @param object A result of [best_impact()].
#' @param quantity For one test, which quantity to draw. Default `"net"` if
#'   there is one, then `"total"`, then `"global_lift_pct"`.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_impact <- function(object,
                                  quantity = NULL,
                                  style = getOption("best2.style", "modern"),
                                  ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  if (object$kind == "program") {
    return(draw_program_impact(object, style))
  }
  available <- intersect(
    c("net", "total", "global_lift_pct"), names(object$draws)
  )
  quantity <- rlang::arg_match0(quantity %||% available[1], available)
  draw_test_impact(object, quantity, style)
}

draw_test_impact <- function(object, quantity, style) {
  draws <- object$draws[[quantity]]
  if (anyNA(draws)) {
    best2_abort(
      "The global lift is {.code NA} for this fit, so there is nothing to
       draw.",
      class = "best2_error_unsupported"
    )
  }
  row <- object$summary[object$summary$quantity == quantity, ]
  number <- big_number
  flip <- quantity != "net" && identical(object$better, "lower")
  density <- stats::density(draws, n = 1024)
  data <- tibble::tibble(x = density$x, y = density$y / max(density$y))
  good <- if (flip) data$x <= 0 else data$x >= 0
  p_good <- if (flip) 1 - row$p_positive else row$p_positive
  label <- switch(quantity,
    net = "Net value",
    total = paste0("Total ", object$outcome),
    global_lift_pct = paste0("Change in all the ", object$outcome, ", %")
  )
  title <- switch(quantity,
    net = paste0("It pays off with probability ", format_percent(p_good)),
    total = paste0(
      "Better in total with probability ", format_percent(p_good)
    ),
    global_lift_pct = paste0(
      number(row$median), "% of the whole"
    )
  )
  name <- paste0(
    format_level(object$mass), " ",
    interval_label(object$mass, object$interval, long = TRUE)
  )
  ggplot2::ggplot(data, ggplot2::aes(.data$x, .data$y)) +
    ggplot2::geom_area(
      data = data[good, ], fill = style$treatment, alpha = 0.85
    ) +
    ggplot2::geom_area(
      data = data[!good, ], fill = style$reference, alpha = 0.6
    ) +
    ggplot2::geom_vline(
      xintercept = 0, linetype = "22", color = style$muted
    ) +
    ggplot2::annotate("segment",
      x = row$lower, xend = row$upper, y = -0.05, yend = -0.05,
      linewidth = 1.6, color = style$ink
    ) +
    ggplot2::annotate("point",
      x = row$median, y = -0.05, shape = 21, size = 3, fill = style$paper,
      color = style$ink, stroke = 1
    ) +
    ggplot2::scale_x_continuous(
      labels = function(v) commas(v)
    ) +
    ggplot2::scale_y_continuous(breaks = NULL) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Posterior of the ", tolower(substr(label, 1, 1)), substring(label, 2),
        ". ", ink_name(style), " line: ", name, "; circle: median. Dashed: ",
        "no change. The area where it loses is drawn in the other color."
      )),
      x = label, y = NULL,
      alt = paste0(
        title, ". Posterior with median ", number(row$median), " and ", name,
        " from ", number(row$lower), " to ", number(row$upper), "."
      )
    ) +
    theme_best(style)
}

# The band holds its value until the next launch, like the lines.
step_band <- function(data) {
  n <- nrow(data)
  from <- rep(seq_len(n), each = 2)[-2 * n]
  data.frame(
    x = data$x[rep(seq_len(n), each = 2)[-1]],
    lower = data$lower[from], upper = data$upper[from]
  )
}

draw_program_impact <- function(object, style) {
  data <- object$timeline
  dated <- "date" %in% names(data)
  data$x <- if (dated) data$date else data$launch
  number <- big_number
  last <- data[nrow(data), ]
  name <- paste0(
    format_level(object$mass), " ",
    interval_label(object$mass, object$interval, long = TRUE)
  )
  title <- paste0(
    last$launch, " launches add up to ", number(last$median),
    ", not ", number(last$raw)
  )
  if (last$raw <= last$median) {
    title <- paste0(last$launch, " launches add up to ", number(last$median))
  }
  ends <- tibble::tibble(
    x = last$x, y = c(last$median, last$raw),
    label = c("shrunken", "raw"), ink = c(style$ink, style$muted)
  )
  ggplot2::ggplot(data, ggplot2::aes(.data$x)) +
    ggplot2::geom_hline(
      yintercept = 0, color = style$muted, linewidth = 0.4
    ) +
    ggplot2::geom_ribbon(
      data = step_band(data),
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      fill = style$treatment, alpha = 0.22
    ) +
    ggplot2::geom_step(
      ggplot2::aes(y = .data$raw),
      color = style$muted, linetype = "22", linewidth = 0.8
    ) +
    ggplot2::geom_step(
      ggplot2::aes(y = .data$median),
      color = style$treatment, linewidth = 1.2
    ) +
    ggplot2::geom_text(
      data = ends, ggplot2::aes(y = .data$y, label = .data$label),
      color = ends$ink, hjust = -0.12, size = 3.4
    ) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::coord_cartesian(clip = "off") +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Line: sum of the shrunken effects after each launch. Band: ", name,
        ". Dashed: sum of the raw estimates, too high because winners were ",
        "partly lucky."
      )),
      x = if (dated) "Launch date" else "Launches",
      y = if (is.null(object$coverage)) {
        "Total effect"
      } else {
        "Lift of the whole business"
      },
      alt = paste0(
        title, ". Cumulative sum of the shrunken effects of ", last$launch,
        " launches, below the sum of the raw estimates."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      plot.margin = ggplot2::margin(8, 56, 8, 8)
    )
}

# References ----------------------------------------------------------------
#
# Laird, N. M., & Louis, T. A. (1987). Empirical Bayes confidence intervals
# based on bootstrap samples. Journal of the American Statistical Association,
# 82(399), 739-750. https://doi.org/10.1080/01621459.1987.10478490
#
# Deng, A., & Hu, V. (2015). Diluted treatment effect estimation for trigger
# analysis in online controlled experiments. In Proceedings of WSDM 2015 (pp.
# 349-358). https://doi.org/10.1145/2684822.2685307
