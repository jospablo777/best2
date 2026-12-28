#' Check the assumptions behind a result
#'
#' Lists what a result takes for granted, checks each assumption the data or
#' the object can speak to, and marks the rest for you to confirm. Each row
#' has a status: `"ok"`, `"warning"` (the check found a problem) or
#' `"confirm"` (only you can know, such as how units were assigned). A
#' warning says what to do about it (`fix`) and where to look (`see`): the
#' chart, check or vignette that shows the problem. The print starts with a
#' count of each status and lists the warnings first.
#'
#' * For a fit from [best_fit()]: independent rows, random assignment, a
#'   measured (not ordinal) outcome without large point masses, symmetric
#'   arms with similar tails (the arms share `nu`), covariates measured before
#'   assignment, no interference between arms, convergence and a prior that
#'   the data dominate, with the number of rows that it is worth (Morita et
#'   al., 2008). Give `data` and `cluster` to test whether the rows are
#'   independent, and `data` and `time` when they have an order in time.
#' * For a plan from [best_plan()]: decisions fixed before the data, a fixed
#'   maximum size, estimates close to normal at each look (the boundaries come
#'   from the normal distribution; Pocock, 1977, checked this down to 5 rows
#'   per arm and look), a prior weak next to the data at the first look (so
#'   the posterior probability matches the z statistic the boundaries are set
#'   on), the planned allocation, and several guardrails.
#' * For a status from [best_monitor()]: the checks of that look (arm
#'   shares, drift of the estimate) and the assumptions of its fit. Run it on
#'   the plan for the assumptions of the design.
#' * For a result of [best_shrink()]: independent estimates on one scale,
#'   normal with known standard errors, not shrunk already, experiments that
#'   belong together, true effects that do not depend on the standard errors
#'   (Koenker & Gu, 2026, sec. 6.2), standard errors that are not too large
#'   (Efron, 2010, ch. 6), how much the true effects vary, a
#'   normal-looking ensemble when `effects = "normal"`, and enough
#'   experiments for the chosen distribution.
#' * For a decision from [best_decide()]: a ROPE and costs fixed before the
#'   data, plus the assumptions of its fit.
#' * For a power result from [best_power()]: the guesses it rests on (the
#'   true difference, the spread and the arm sizes) and its Monte Carlo
#'   error.
#' * For priors from [best_priors()]: priors chosen before seeing the
#'   outcome, a scale taken from data that do not include the test, and past
#'   experiments like the new one when the prior comes from them.
#'
#' @param x A fit, plan, status, shrinkage result, decision, power result or
#'   set of priors.
#' @param data For a fit, the data it was fitted to. With it the covariates
#'   are compared between the arms, and `cluster` can be given.
#' @param cluster For a fit, the column of `data` that says which rows belong
#'   together, such as the user, the store or the day. Rows that resemble each
#'   other hold less information than their number says. The variance of the
#'   difference is then compared with that of independent rows, and a warning
#'   says how much wider the interval should be. With fewer than 30 clusters
#'   the row is for you to confirm, because so few seldom show a dependence
#'   (Cameron & Miller, 2015, sec. I).
#' @param time For a fit, the column of `data` with the date, date-time or
#'   number that puts the rows in order. See Rows with an order in time. For a
#'   [best_shrink()] result, the vector described in `...`.
#' @param ... For a [best_shrink()] result, optional vectors with one value
#'   per experiment, in the order given to [best_shrink()], that turn
#'   questions into checks: `shipped` (logical: whether it launched),
#'   `time` (when it ended), `program` (team or product area) and `metric`
#'   (the metric's name). Not used otherwise.
#' @section Rows with an order in time:
#' The months before a change against the months after it are a common
#' comparison, and time can break it in three ways. With `time` each one has
#' its row.
#'
#' * *The arms ran at the same time.* A warning says when one arm ends before
#'   the other starts, or when most rows of one are later. The difference then
#'   holds all that changed between the two periods, and no model can tell it
#'   from the treatment.
#' * *The outcome has no trend of its own.* The slope of the outcome inside the
#'   arms, times the distance between their middles, is the difference that a
#'   trend makes without any treatment. It is given only when the arms are
#'   apart in time, since arms that run together share the trend.
#' * *Rows close in time are no more alike than the rest.* The variance of the
#'   difference with the rows in their order, over that of independent rows,
#'   says how much wider the interval should be. With fewer than 100 moments
#'   the row is for you to confirm, and the widening it gives runs low: a
#'   series of 72 moments with an autocorrelation of 0.6 needs intervals 2
#'   times as wide, and the check says 1.5.
#'
#' The variance is the estimate of Newey and West (1987) over
#' \eqn{1.3\sqrt{T}}{1.3 sqrt(T)} moments (Lazarus et al., 2018, eq. 3), taken
#' to the nearest whole number of seasons for dates. An autocorrelation test
#' would warn of every series with a season. When both arms have whole seasons,
#' the season is the same in both and does no harm to the difference: the
#' interval is wider than it needs to be, and pairs of the same month,
#' `best_fit(pair = )`, make it narrower.
#'
#' [best_placebo()] shows what the three do together, with the comparison
#' repeated at dates where nothing happened.
#' @returns A tibble of class `best2_assumptions` with `assumption`,
#'   `status`, `detail`, `fix`, `see` and `source`.
#' @references
#' Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we trust
#' differences-in-differences estimates? *The Quarterly Journal of Economics,
#' 119*(1), 249-275. \doi{10.1162/003355304772839588}
#'
#' Cameron, A. C., & Miller, D. L. (2015). A practitioner's guide to
#' cluster-robust inference. *Journal of Human Resources, 50*(2), 317-372.
#' \doi{10.3368/jhr.50.2.317}
#'
#' Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
#' metric analytics: A practical guide with novel ideas. *KDD '18*, 233-242.
#' \doi{10.1145/3219819.3219919}
#'
#' Efron, B. (2010). *Large-scale inference: Empirical Bayes methods for
#' estimation, testing, and prediction*. Cambridge University Press.
#' \doi{10.1017/CBO9780511761362}
#'
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Lazarus, E., Lewis, D. J., Stock, J. H., & Watson, M. W. (2018). HAR
#' inference: Recommendations for practice. *Journal of Business & Economic
#' Statistics, 36*(4), 541-559. \doi{10.1080/07350015.2018.1506926}
#'
#' Morita, S., Thall, P. F., & `r "M\u00fcller"`, P. (2008). Determining the
#' effective sample size of a parametric prior. *Biometrics, 64*(2), 595-602.
#' \doi{10.1111/j.1541-0420.2007.00888.x}
#'
#' Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
#' heteroskedasticity and autocorrelation consistent covariance matrix.
#' *Econometrica, 55*(3), 703-708. \doi{10.2307/1913610}
#'
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#'
#' Spotify Engineering (2026). Why Spotify is not using Bayesian A/B
#' testing. <https://engineering.atspotify.com/2026/9/why-spotify-is-not-using-bayesian-a-b-testing/>
#'
#' Pocock, S. J. (1977). Group sequential methods in the design and analysis
#' of clinical trials. *Biometrika, 64*(2), 191-199.
#' \doi{10.1093/biomet/64.2.191}
#' @family checks
#' @export
#' @examples
#' plan <- best_plan(
#'   minutes, arm,
#'   reference = "old", rope = 0.25, n = 800, better = "lower",
#'   looks = best_looks(4), baseline = checkout$minutes_before
#' )
#' best_assumptions(plan)
#' \donttest{
#' # Three sessions per user, analysed as if they were nine hundred users.
#' set.seed(1)
#' users <- data.frame(user = 1:300, page = rep(c("old", "new"), 150))
#' users$taste <- rnorm(300)
#' sessions <- users[rep(1:300, each = 3), ]
#' sessions$minutes <- 10 + sessions$taste + rnorm(900)
#' fit <- best_fit(sessions, minutes, page, reference = "old", seed = 1)
#' best_assumptions(fit, data = sessions, cluster = user)
#' }
best_assumptions <- function(x, ...) {
  UseMethod("best_assumptions")
}

#' @export
best_assumptions.default <- function(x, ...) {
  best2_abort(
    c(
      "{.fn best_assumptions} needs a fit, a plan, a status or a shrinkage
       result, not {.obj_type_friendly {x}}.",
      "i" = "Use the result of {.fn best_fit}, {.fn best_plan},
             {.fn best_monitor} or {.fn best_shrink}."
    ),
    class = "best2_error_bad_argument"
  )
}

assumption_row <- function(assumption, status, detail, source = "",
                           fix = NA_character_, see = NA_character_) {
  tibble::tibble(
    assumption = assumption, status = status, detail = detail,
    fix = fix, see = see, source = source
  )
}

new_assumptions <- function(rows) {
  out <- dplyr::bind_rows(rows)
  out <- result_table(out, "best2_assumptions")
  out
}

#' @export
print.best2_assumptions <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  n_ok <- sum(x$status == "ok")
  n_warn <- sum(x$status == "warning")
  n_confirm <- sum(x$status == "confirm")
  headline <- paste0(
    n_ok, " hold, ", n_warn, " need", if (n_warn == 1) "s" else "",
    " attention, ", n_confirm, " for you to confirm"
  )
  cat(if (n_warn > 0) ui_warn(headline) else ui_good(headline), "\n\n",
    sep = ""
  )
  # Warnings first, then what only the user can confirm, then what holds.
  rank <- match(x$status, c("warning", "confirm", "ok"))
  x_sorted <- x[order(rank, seq_len(nrow(x))), ]
  marks <- ui_status(x_sorted$status)
  width <- getOption("width") - 12
  indent <- function(text) paste0("          ", strwrap(text, width = width))
  for (i in seq_len(nrow(x_sorted))) {
    row <- x_sorted[i, ]
    cat(marks[i], " ", ui_strong(row$assumption), "\n", sep = "")
    cat(ui_muted(indent(row$detail)), sep = "\n")
    if (row$status == "warning" && !is.na(row$fix)) {
      cat(indent(paste("What to do:", row$fix)), sep = "\n")
    }
    if (row$status != "ok" && !is.na(row$see)) {
      cat(ui_muted(indent(paste("See:", row$see))), sep = "\n")
    }
  }
  invisible(x)
}

# Fits -------------------------------------------------------------------------

#' @rdname best_assumptions
#' @export
best_assumptions.best2_fit <- function(x, data = NULL, cluster = NULL,
                                       time = NULL, ...) {
  rlang::check_dots_empty()
  check_result(x)
  rows <- new_assumptions(fit_assumptions(x))
  cluster <- rlang::enquo(cluster)
  time <- rlang::enquo(time)
  by_cluster <- !rlang::quo_is_null(cluster)
  by_time <- !rlang::quo_is_null(time)
  if (is.null(data)) {
    if (by_cluster || by_time) {
      asked <- c("cluster", "time")[c(by_cluster, by_time)]
      best2_abort(
        "{.arg {asked}} {?is a column/are columns} of {.arg data}; give
         {.arg data} too.",
        class = "best2_error_bad_argument"
      )
    }
    return(rows)
  }
  check_fit_data(x, data)
  given <- data
  data <- fit_data(x, data)
  answer <- function(rows, pattern, row) {
    at <- grep(pattern, rows$assumption)
    if (length(at) == 1) rows[at, names(row)] <- row
    rows
  }
  if (by_cluster) {
    if (!is.null(x$matched)) {
      best2_abort(
        c(
          "Paired rates are checked by unit already: every unit is in every
           arm.",
          "i" = "When units come in groups, such as several questions of one
                 user, compare the shares per group with
                 {.code family = \"mean\"} and {.code pair = } the group (see
                 {.code vignette(\"comparing-models\")})."
        ),
        class = "best2_error_unsupported"
      )
    }
    abort_grouped_tries(x, "cluster")
    pattern <- "[Ee]ach unit (appears|counts) once"
    rows <- answer(rows, pattern, assumption_clusters(
      x, data, select_column(data, cluster, "cluster"),
      rows$assumption[grep(pattern, rows$assumption)]
    ))
  }
  if (length(x$names$covariates) > 0) {
    rows <- answer(
      rows, "^Covariates were measured before", assumption_balance(x, data)
    )
  }
  if (by_time) {
    if (!is.null(x$matched)) {
      best2_abort(
        "Paired rates have the same units in every arm, so {.arg time} says
         nothing about them. Compare one share per moment with
         {.code family = \"mean\"}.",
        class = "best2_error_unsupported"
      )
    }
    abort_grouped_tries(x, "time")
    asked <- time_assumptions(
      x, data, given, select_column(given, time, "time")
    )
    rows <- new_assumptions(list(asked, tibble::as_tibble(unclass(rows))))
  }
  rows
}

abort_grouped_tries <- function(fit, arg, call = rlang::caller_env()) {
  if (is.null(fit$names$trials)) {
    return(invisible())
  }
  best2_abort(
    "The fit has one row per arm or group of tries, so it can't be checked by
     {.arg {arg}}. Fit one row per try.",
    class = "best2_error_unsupported", call = call
  )
}

fit_assumptions <- function(fit) {
  if (!is.null(fit$matched)) {
    return(matched_assumptions(fit))
  }
  if (identical(fit$family, "binomial")) {
    return(binomial_assumptions(fit))
  }
  if ((fit$family %||% "student") %in% c("lognormal", "hurdle")) {
    return(skewed_assumptions(fit))
  }
  if (identical(fit$family, "count")) {
    return(count_assumptions(fit))
  }
  if (identical(fit$family, "survival")) {
    return(survival_assumptions(fit))
  }
  arms <- fit$arms
  rows <- list(
    assumption_row(
      "Rows are independent: each unit appears once.",
      "confirm",
      paste(
        "Repeated measurements of one unit, or units counted in both arms,",
        "make the intervals too narrow. Fit one row per unit, such as a mean",
        "per user."
      )
    )
  )
  if (nrow(arms) > 1) {
    rows <- c(rows, list(assumption_allocation(fit)))
  }
  rows <- c(rows, if (means_only(fit)) {
    list(assumption_normal_means(fit))
  } else {
    list(
      assumption_metric(fit),
      assumption_point_mass(fit),
      assumption_symmetry(fit)
    )
  })
  if (nrow(arms) > 1) {
    rows <- c(rows, list(
      if (!means_only(fit)) assumption_tails(fit),
      assumption_row(
        "The arms may differ in spread.",
        "ok",
        paste(
          "The model has a scale for each arm, so unequal spread is part of",
          "the model."
        ),
        "Kruschke (2013)"
      )
    ))
  }
  if (length(fit$names$covariates) > 0) {
    rows <- c(rows, list(
      assumption_row(
        "Covariates were measured before assignment.",
        "confirm",
        paste(
          "A covariate the treatment can change biases the adjusted",
          "difference. best_check(fit, data) compares the arms on each",
          "covariate."
        ),
        "Lin (2013)"
      ),
      assumption_row(
        "In each arm, the outcome changes linearly with the covariates.",
        "confirm",
        paste(
          if (isTRUE(fit$covariates$common)) {
            "The"
          } else {
            "With one slope per arm the"
          },
          "adjusted difference stays valid when the relation is not linear,",
          "but the gain in precision shrinks."
        ),
        "Lin (2013)"
      ),
      if (isTRUE(fit$covariates$common)) {
        assumption_row(
          "The covariates act alike in every arm.",
          "confirm",
          paste(
            "With fewer than", defaults$rows_per_covariate, "rows per",
            "covariate in an arm the arms share one set of slopes. If the",
            "treatment changes a slope, the shared one can lose precision",
            "against no adjustment when more than three quarters of the rows",
            "are in one arm (Lin, 2013, p. 304, remark v)."
          ),
          "Lin (2013)",
          fix = "Collect more rows per arm, or use fewer covariates."
        )
      }
    ))
  }
  if (nrow(arms) > 1) {
    rows <- c(rows, list(assumption_row(
      "Units in one arm don't change the outcomes of the other arm.",
      "confirm",
      paste(
        "Shared resources, markets or social contact between arms bias the",
        "difference (interference)."
      ),
      "Larsen et al. (2024)"
    )))
  }
  c(rows, list(
    assumption_convergence(fit), assumption_prior_weight(fit),
    assumption_prior(fit)
  ))
}

# A prior's worth in rows per arm against the smallest arm. A normal prior
# with an SD of 1 SD of the outcome is worth 2 rows: with 5 to 20 rows per arm
# its 95% interval held a difference of 2 SD in 87% to 93% of the studies
# (validation/default-prior.R). The default is worth a third of a row.
#
# In the other families the rows are worth what the data say of the effect on
# the scale of its prior, and only a prior that the user chose is judged.
assumption_prior_weight <- function(fit) {
  if (fit$priors$preset == "classic" || nrow(fit$arms) == 1) {
    return(NULL)
  }
  prior <- fit_effect_prior(fit)
  n <- min(fit$arms$n)
  student <- identical(fit$family %||% "student", "student")
  if (student) {
    worth <- prior_rows(prior, fit$scaling$scale)
  } else if (is.null(fit$priors$effect)) {
    return(NULL)
  } else {
    variance <- vapply(seq_len(nrow(fit$contrasts)), function(k) {
      effect_of_data(fit, k, prior)$variance
    }, numeric(1))
    worth <- n * max(variance) * prior_rows(prior, 1) / 2
  }
  heavy <- worth > 0.1 * n
  if (heavy && !is.null(fit$priors$effect)) {
    # It was given to have a say, which is for the user to defend.
    return(assumption_row(
      "The prior on the difference is light next to the data.",
      "confirm",
      paste0(
        "Your prior counts as ", format_rows(worth), " against ",
        count_text(n), " in the smallest arm, so it has a large say in the ",
        "result. Say where it comes from, and show the result with the ",
        "default prior too."
      ),
      if (student) "validation/default-prior.R" else "Morita et al. (2008)",
      see = paste(
        "best_sensitivity(fit, method = \"refit\", data = ) and",
        "best_prior_guide()"
      )
    ))
  }
  assumption_row(
    "The prior on the difference is light next to the data.",
    if (heavy) "warning" else "ok",
    paste0(
      "The prior counts as ", format_rows(worth), " against ",
      count_text(n), " in the smallest arm.",
      if (heavy) " It can pull a large difference toward its center",
      if (heavy && student) {
        paste(
          ": in the package's study, a prior worth 2 rows missed a difference",
          "of 2 SD in 13.5% of the studies with 5 rows per arm"
        )
      },
      if (heavy) "."
    ),
    if (student) "validation/default-prior.R" else "Morita et al. (2008)",
    fix = paste0(
      "If differences that large are possible, compare the result with the ",
      "default prior", if (student) " or best_priors(\"classic\")", "."
    ),
    see = paste(
      "best_sensitivity(fit, method = \"refit\", data = ) and",
      "best_prior_guide()"
    )
  )
}

assumption_allocation <- function(fit) {
  if (is.null(fit$allocation)) {
    return(assumption_row(
      "Units were assigned to the arms at random, in the planned shares.",
      "confirm",
      paste(
        "Give the planned shares as best_fit(allocation = ) to test the arm",
        "sizes against them."
      ),
      "Larsen et al. (2024)"
    ))
  }
  bad <- fit$srm_p < defaults$srm_p
  assumption_row(
    "Units were assigned to the arms at random, in the planned shares.",
    if (bad) "warning" else "ok",
    paste0(
      "Arm sizes against the planned shares: p = ", signif(fit$srm_p, 2), ".",
      if (bad) " The assignment is suspect." else ""
    ),
    "Larsen et al. (2024)",
    fix = paste(
      "Don't read the effect until the cause is found: check the assignment",
      "code, filters that drop units after assignment, and bot traffic."
    ),
    see = "best_check(fit)"
  )
}

# What the checks below need of the raw values of an arm, from its profile. A
# fit with covariates and many rows stores the adjusted outcome, where nothing
# repeats, so it carries these numbers with it.
repeated_values <- function(profile) {
  few <- profile$n_distinct <= defaults$ordinal_max_levels
  list(
    n_distinct = profile$n_distinct,
    values = if (few) unique(profile$sorted),
    share = profile$top_count / profile$n,
    stands_out = stands_out(profile$top_count, neighbor_counts(profile))
  )
}

# Distinct values per arm, from the points: exact unless the arm was binned.
distinct_values <- function(fit) {
  raw <- fit$covariates$raw
  if (!is.null(raw)) {
    return(vapply(raw, `[[`, numeric(1), "n_distinct"))
  }
  vapply(fit$arms$name, function(a) {
    if (identical(fit$compression[[a]], "bins")) {
      return(Inf)
    }
    length(unique(fit$points$value[fit$points$arm == a]))
  }, numeric(1))
}

assumption_metric <- function(fit) {
  k <- max(distinct_values(fit))
  raw <- fit$covariates$raw
  values <- if (is.null(raw)) {
    fit$points$value
  } else {
    unlist(lapply(raw, `[[`, "values"))
  }
  ordinal <- k <= defaults$ordinal_max_levels &&
    looks_ordinal(unique(values), sum(fit$arms$n))
  assumption_row(
    "The outcome is a measurement, not an ordinal rating.",
    if (ordinal) "warning" else "ok",
    if (ordinal) {
      paste0(
        "The outcome takes ", k, " distinct values. Metric models can ",
        "misstate effects on ordinal data, even their sign."
      )
    } else {
      "The outcome takes many values, or values that are no rating scale."
    },
    "Liddell & Kruschke (2018)",
    fix = "Compare ratings with best_ratings(), which uses only their order.",
    see = "vignette(\"skewed-outcomes\")"
  )
}

assumption_point_mass <- function(fit) {
  masses <- fit$covariates$raw %||% lapply(fit$arms$name, function(a) {
    p <- fit$points[fit$points$arm == a, ]
    exact <- p$ss == 0
    if (!any(exact)) {
      return(list(share = 0, stands_out = FALSE))
    }
    # Small arms keep one point per row, so equal values are added up here,
    # in the order of the values.
    count <- rowsum(p$weight[exact], p$value[exact], reorder = TRUE)[, 1]
    top <- which.max(count)
    near <- count[setdiff(c(top - 1, top + 1), c(0, length(count) + 1))]
    list(
      share = max(count) / sum(p$weight),
      stands_out = max(count) >= 5 &&
        (any(!exact) || stands_out(max(count), near))
    )
  })
  shares <- vapply(masses, `[[`, numeric(1), "share")
  names(shares) <- fit$arms$name
  out <- vapply(masses, `[[`, logical(1), "stands_out")
  worst <- max(shares)
  many_values <- min(distinct_values(fit)) > defaults$ordinal_max_levels
  mass <- many_values && any(out & shares > defaults$point_mass_share)
  assumption_row(
    "No single value holds a large share of an arm.",
    if (mass) "warning" else "ok",
    paste0(
      "The most common value holds ", format_share(worst), " of ",
      names(shares)[which.max(shares)], ".",
      if (mass) " The t model puts no mass on single values." else ""
    ),
    "Saeilynoja et al. (2025)",
    fix = paste(
      "To compare means use family = \"mean\". Otherwise analyse the common",
      "value and the other values separately."
    ),
    see = "vignette(\"skewed-outcomes\")"
  )
}

# Quantile skewness over the middle 90% (0 for symmetric distributions,
# 0.68 for a lognormal with sdlog 1), from the stored percentiles.
quantile_skewness <- function(q) {
  at <- function(p) q$value[abs(q$prob - p) < 1e-9]
  (at(0.95) + at(0.05) - 2 * at(0.5)) / (at(0.95) - at(0.05))
}

# Spread of the tails against the spread of the middle: 2.44 for the normal,
# larger for heavier tails.
quantile_tail_ratio <- function(q) {
  at <- function(p) q$value[abs(q$prob - p) < 1e-9]
  (at(0.95) - at(0.05)) / (at(0.75) - at(0.25))
}

# Conversions, counts and revenue with covariates: the normal model holds for
# the means, whatever the shape of the outcome, so the shape is not checked.
assumption_normal_means <- function(fit) {
  statement <-
    "The arms are large enough for their means to be close to normal."
  skewness <- fit$mean_skewness
  if (length(skewness) > 0 && !anyNA(skewness)) {
    worst <- skewness[which.max(abs(skewness))]
    bad <- abs(worst) > mean_skewness_limit
    return(assumption_row(
      statement,
      if (bad) "warning" else "ok",
      paste0(
        "The standardized difference in means has a skewness of ",
        format_number(worst, 2), " (0 when normal, at most ",
        mean_skewness_limit, "). It is 0 with arms of equal size, whatever ",
        "the shape of the values, and grows when one arm is small and the ",
        "values have a long tail."
      ),
      "Lin (2013)",
      fix = paste(
        "Collect more rows in the small arm, or assign the arms in equal",
        "shares."
      ),
      see = "best_aa() on past data of the metric"
    ))
  }
  assumption_row(
    statement,
    "confirm",
    paste0(
      "The smallest arm has ", count_text(min(fit$arms$n)),
      " rows. The difference in means is valid for any outcome in large ",
      "tests; rare events and long tails need more rows. best_aa() on past ",
      "data shows how often a test of this size finds a false difference."
    ),
    "Lin (2013)"
  )
}

assumption_symmetry <- function(fit) {
  # With covariates the stored quantiles are those of the adjusted outcome, so
  # this judges the residuals.
  statement <- if (length(fit$names$covariates) > 0) {
    "Each arm is symmetric around its center after the adjustment."
  } else {
    "Each arm is symmetric around its center."
  }
  if (is.null(fit$quantiles)) {
    return(assumption_row(
      statement,
      "confirm", "The fit holds no quantiles to check."
    ))
  }
  skew <- vapply(fit$arms$name, function(a) {
    quantile_skewness(fit$quantiles[fit$quantiles$arm == a, ])
  }, numeric(1))
  small <- fit$arms$n < 50
  if (all(small)) {
    return(assumption_row(
      statement,
      "confirm",
      "Fewer than 50 rows per arm: too few to judge the shape.",
      "Kruschke (2013)"
    ))
  }
  worst <- which.max(ifelse(small, 0, abs(skew)))
  skewed <- abs(skew[worst]) > 0.25
  assumption_row(
    statement,
    if (skewed) "warning" else "ok",
    paste0(
      "The largest quantile skewness (0 when symmetric) is ",
      format_number(skew[[worst]], 2), ", in ", names(skew)[worst], ".",
      if (skewed) " The center is then not the mean." else ""
    ),
    "Rousselet et al. (2017)",
    fix = paste(
      "If the decision rests on means or totals, refit with family = \"mean\".",
      "Otherwise",
      "report the difference in centers as the difference of typical values."
    ),
    see = paste0(
      "autoplot(fit, type = \"", shape_chart(fit), "\", data = ) and ",
      "vignette(\"skewed-outcomes\")"
    )
  )
}

# The shift chart compares raw outcomes, so a fit with covariates uses the
# predictive chart of the adjusted outcome.
shape_chart <- function(fit) {
  if (length(fit$names$covariates) > 0) "predictive" else "shift"
}

assumption_tails <- function(fit) {
  if (is.null(fit$quantiles) || any(fit$arms$n < 100)) {
    return(assumption_row(
      "The arms have tails of similar weight (they share nu).",
      "confirm",
      "Fewer than 100 rows in an arm: too few to compare the tails.",
      "Kruschke (2013)"
    ))
  }
  ratio <- vapply(fit$arms$name, function(a) {
    quantile_tail_ratio(fit$quantiles[fit$quantiles$arm == a, ])
  }, numeric(1))
  spread <- max(ratio) / min(ratio)
  differ <- spread > 1.5
  assumption_row(
    "The arms have tails of similar weight (they share nu).",
    if (differ) "warning" else "ok",
    paste0(
      decimal_text("Tail-to-middle spread ratios (2.4 for normal data): "),
      paste0(names(ratio), " ", fixed_text(ratio, 1), collapse = list_mark()),
      ".",
      if (differ) " One nu describes neither arm well." else ""
    ),
    "Kruschke (2013)",
    fix = paste(
      "The centers stay valid. Be careful with effect sizes in SD units and",
      "with claims about the tails; look at where the arms differ first."
    ),
    see = paste0(
      "autoplot(fit, type = \"predictive\", data = )",
      if (shape_chart(fit) == "shift") {
        " and autoplot(fit, type = \"shift\", data = )"
      }
    )
  )
}

assumption_convergence <- function(fit) {
  converged <- isTRUE(fit$diagnostics$converged)
  assumption_row(
    "The sampler converged.",
    if (converged) "ok" else "warning",
    decimal_text(if (converged) {
      "R-hat below 1.01 and bulk and tail ESS of at least 400."
    } else {
      "Some parameters have R-hat of 1.01 or more, or too few effective draws."
    }),
    "Vehtari et al. (2021)",
    fix = paste(refit_advice(fit, mark = ""), "before reading the result."),
    see = "best_check(fit)"
  )
}

assumption_prior <- function(fit) {
  if (!requireNamespace("priorsense", quietly = TRUE)) {
    return(assumption_row(
      "The data, not the prior, decide the difference.",
      "confirm",
      "Install priorsense to measure it, or run best_sensitivity(fit,
       method = \"refit\", data = ).",
      "Kallioinen et al. (2024)"
    ))
  }
  check <- suppressMessages(check_prior_sensitivity(fit))
  assumption_row(
    "The data, not the prior, decide the difference.",
    if (check$status == "warning") {
      "warning"
    } else if (check$status == "ok") {
      "ok"
    } else {
      "confirm"
    },
    capitalize(sub("^Prior sensitivity: ", "", check$detail)),
    "Kallioinen et al. (2024)",
    fix = paste(
      "Report how the result moves with the prior, and collect more data if",
      "the decision changes."
    ),
    see = "best_sensitivity(fit)"
  )
}

# Plans ------------------------------------------------------------------------

#' @export
best_assumptions.best2_plan <- function(x, ...) {
  rlang::check_dots_empty()
  new_assumptions(plan_assumptions(x))
}

plan_assumptions <- function(plan) {
  rule <- plan$rule
  first_rows <- floor(plan$n * rule$fraction[1])
  step_rows <- min(diff(c(0, floor(plan$n * rule$fraction))))
  rows <- list(
    assumption_row(
      "The plan, the ROPE and the rules were fixed before the data.",
      "confirm",
      paste0(
        "Plan created ", plan$created, ". Changing them after seeing results",
        " voids the error rates."
      ),
      "Kruschke (2018)"
    ),
    assumption_row(
      "The largest number of rows is fixed.",
      "ok",
      paste0(
        count_text(plan$n), " rows per arm. Looks may move or ",
        "be skipped; extending the experiment beyond this size raises the ",
        "error rate."
      ),
      "Lan & DeMets (1983)"
    ),
    assumption_row(
      "The estimate at each look is close to normal.",
      if (step_rows < 5) "warning" else "ok",
      paste0(
        "The rules come from the normal distribution. Pocock checked them ",
        "with unknown variance down to 5 rows per arm between looks; this ",
        "plan adds at least ", step_rows, ". Heavy tails need more rows; ",
        "validation/plans.R measures the error rates of the t model."
      ),
      "Pocock (1977)",
      fix = "Use fewer looks or a larger n, so each look adds more rows.",
      see = "best_looks() and best_power(plan = )"
    ),
    assumption_plan_prior(plan, first_rows),
    assumption_row(
      "The scale of the priors does not move with the data.",
      if (is.null(plan$scaling)) "confirm" else "ok",
      if (is.null(plan$scaling)) {
        paste(
          "Set at the first look and kept. A baseline from before the",
          "experiment fixes it in the plan."
        )
      } else {
        "Fixed in the plan from the baseline."
      },
      "de Heide & Gruenwald (2021)",
      see = "best_plan(baseline = )"
    ),
    assumption_row(
      "Arms keep their planned shares at every look.",
      if (is.null(plan$allocation)) "confirm" else "ok",
      if (is.null(plan$allocation)) {
        "No allocation in the plan, so looks don't test the arm sizes."
      } else {
        "Each look tests the arm sizes before reading the effect."
      },
      "Larsen et al. (2024)",
      see = "best_plan(allocation = )"
    ),
    assumption_row(
      paste(
        "Every row adds the same information: the outcome's spread and the",
        "effect stay the same over the experiment."
      ),
      "confirm",
      paste(
        "Novelty or learning effects change the effect with time. From the",
        "second look on, the status tests it."
      ),
      "Larsen et al. (2024)"
    )
  )
  if (length(plan$guardrails) > 1) {
    rows <- c(rows, list(assumption_row(
      "Several guardrails are checked at every look.",
      "warning",
      paste0(
        length(plan$guardrails), " guardrails each use the rule of the look,",
        " so the chance that one of them stops a harmless experiment is ",
        "larger than for one metric."
      ),
      "Larsen et al. (2024)",
      fix = paste(
        "Keep the guardrails that matter most, or give each a larger harm",
        "margin."
      ),
      see = "best_guardrail() and best_power(plan = )"
    )))
  }
  rows
}

# The rules equate the posterior probability with Phi(z), which holds when
# the prior is weak next to the standard error of the estimate.
assumption_plan_prior <- function(plan, first_rows) {
  if (is.null(plan$sd)) {
    return(assumption_row(
      "The prior is weak next to the data at the first look.",
      "confirm",
      "Give the plan a baseline or an sd to check it.",
      "Lan & DeMets (1983)"
    ))
  }
  sd <- plan$scaling$scale %||% plan$sd
  # Conversions and counts have their prior on the log odds or the log rate
  # ratio.
  logged <- (plan$family %||% "student") %in% c("binomial", "count")
  spread <- if (logged) 1 else default_spread(sd)
  effect <- if (plan$priors$preset == "classic") {
    NULL
  } else {
    resolve_prior(plan$priors$effect %||% prior_normal(0, spread), sd, spread)
  }
  prior_sd <- if (is.null(effect)) {
    Inf
  } else {
    diff(prior_quantile(effect, c(0.025, 0.975))) / (2 * stats::qnorm(0.975))
  }
  se <- plan_sd(plan) * sqrt(2 / max(first_rows, 2))
  if (identical(plan$family, "binomial")) {
    # A rate with SD sqrt(p (1 - p)): the log odds move 1 / (p (1 - p)) as
    # much.
    se <- se / plan$sd^2
  } else if (identical(plan$family, "count")) {
    center <- plan$priors$center$mean
    se <- if (is.null(center)) NA_real_ else se / exp(center)
  }
  ratio <- if (is.na(se)) 0 else se / prior_sd
  centre <- if (is.null(effect)) 0 else prior_centre(effect)
  if (centre != 0) {
    return(assumption_row(
      "The prior on the difference is centred at no difference.",
      "warning",
      paste0(
        "This prior is centred at ", signif(centre, 2), ". The rules assume ",
        "the data decide; in the package's study a prior centred at twice ",
        "the ROPE raised false positives from 2.5% to 17% (5% to 30% with ",
        "one look)."
      ),
      "validation/plans.R",
      fix = paste(
        "Centre the prior on the difference at 0, or measure the error",
        "rates of this plan before using it."
      ),
      see = "best_power(plan = ) and best_prior_guide()"
    ))
  }
  assumption_row(
    "The prior is weak next to the data at the first look.",
    if (ratio > 0.3) "warning" else "ok",
    paste0(
      "Standard error at the first look: ", signif(se, 2), "; prior SD of ",
      "the difference: ", signif(prior_sd, 2), ". The rules treat the ",
      "posterior probability as the z statistic's; that holds when the ",
      "first is well below the second.",
      ""
    ),
    "Lan & DeMets (1983)",
    fix = "Move the first look later, or widen the prior on the difference.",
    see = "best_looks() and best_priors()"
  )
}

# Statuses ---------------------------------------------------------------------

#' @export
best_assumptions.best2_status <- function(x, ...) {
  rlang::check_dots_empty()
  rows <- list()
  if (!is.na(x$srm_p %||% NA_real_)) {
    bad <- x$srm_p < defaults$srm_p
    rows <- c(rows, list(assumption_row(
      "Arms have their planned shares at this look.",
      if (bad) "warning" else "ok",
      paste0(
        "Arm sizes against the planned shares: p = ",
        signif(x$srm_p, 2), "."
      ),
      "Larsen et al. (2024)",
      fix = paste(
        "Pause the reading of results and find the cause: the assignment",
        "code, filters that drop units after assignment, or bots."
      ),
      see = "best_check(status$fit)"
    )))
  }
  drift <- look_drift(x$history)
  if (!is.null(drift)) {
    bad <- drift$p < 0.01
    rows <- c(rows, list(assumption_row(
      "The effect is the same over the test.",
      if (bad) "warning" else "ok",
      paste0(
        describe_drift(drift), ". The slope over the ", drift$looks,
        " looks has ", format_p(drift$p, "p"), "."
      ),
      "Larsen et al. (2024)",
      fix = paste(
        "Novelty or learning effects may be fading or growing; let the test",
        "run to its planned size before deciding."
      ),
      see = "autoplot(status)"
    )))
  }
  if (!is.null(x$fit)) {
    rows <- c(rows, fit_assumptions(x$fit))
  }
  new_assumptions(rows)
}

# Shrinkage --------------------------------------------------------------------

#' @export
best_assumptions.best2_shrink <- function(x, ...,
                                          shipped = NULL,
                                          time = NULL,
                                          program = NULL,
                                          metric = NULL) {
  rlang::check_dots_empty()
  j <- nrow(x$experiments)
  for (arg in c("shipped", "time", "program", "metric")) {
    value <- get(arg)
    if (!is.null(value) && length(value) != j) {
      best2_abort(
        "{.arg {arg}} must have one value per experiment ({j}).",
        class = "best2_error_bad_argument"
      )
    }
  }
  new_assumptions(list(
    assumption_row(
      "The experiments are independent.",
      "confirm",
      "Experiments that share users or run at the same time are not.",
      "Azevedo et al. (2019)"
    ),
    assumption_row(
      paste(
        "Each estimate is normal around its true effect, with a known",
        "standard error."
      ),
      "confirm",
      "This holds for estimates from large experiments.",
      "Azevedo et al. (2019)"
    ),
    assumption_row(
      "The estimates were not shrunk before.",
      "confirm",
      paste(
        "Estimates from fits with informative priors are already pulled",
        "toward a value; shrinking them again pulls twice."
      ),
      "Azevedo et al. (2019)"
    ),
    assumption_row(
      "All estimates are on one scale: the same metric and units.",
      "confirm",
      "Mixing absolute and relative effects breaks the distribution.",
      "Azevedo et al. (2019)"
    ),
    assumption_row(
      "The experiments belong together.",
      "confirm",
      paste(
        "Shrinkage pulls each estimate toward the others, so the experiments",
        "should be the same kind of change, on the same kind of users, on",
        "one metric. Mixing pricing tests with design tests, or a metric",
        "that rarely moves with one that moves easily, pulls each toward the",
        "wrong value; in Spotify's simulations a prior pooled this way did",
        "worse than no prior."
      ),
      "Koenker & Gu (2026, sec. 3.1.3); Spotify Engineering (2026)",
      fix = "Shrink each metric and each kind of experiment separately.",
      see = "autoplot(shrink, type = \"population\")"
    ),
    assumption_row(
      "The experiments include those that did not ship.",
      "confirm",
      paste(
        "An archive of launched experiments only holds winners, whose",
        "estimates are too large; the fitted distribution then expects",
        "effects that are too large."
      ),
      "Spotify Engineering (2026)",
      fix = "Take every finished experiment, launched or not."
    ),
    assumption_row(
      "The experiments are recent enough to resemble the next ones.",
      "confirm",
      paste(
        "Effects change as a product matures, often shrinking with",
        "diminishing returns; a prior from an older period can be too",
        "optimistic. Calibrated empirical Bayes priors can need more than",
        "200 representative experiments."
      ),
      "Spotify Engineering (2026)",
      fix = "Use a recent window of experiments, and refit as new ones finish."
    ),
    shrink_corpus_row(j),
    shrink_selection_row(x),
    if (!is.null(shipped)) shrink_shipped_row(shipped),
    if (!is.null(program)) shrink_program_row(x, program),
    if (!is.null(time)) shrink_drift_row(x, time),
    if (!is.null(metric)) shrink_metric_row(metric),
    shrink_error_row(x),
    shrink_independence_row(x),
    shrink_variation_row(x),
    shrink_shape_row(x),
    shrink_size_row(x, j),
    shrink_convergence_row(x)
  ))
}

# Normal distribution of effects fitted by maximum likelihood: x_i is
# N(m, v + se_i^2). For a given v the best m is the precision-weighted
# mean, so the likelihood is profiled over v alone.
normal_ml <- function(x, se) {
  profile <- function(v) {
    w <- 1 / (v + se^2)
    m <- sum(w * x) / sum(w)
    list(
      m = m, v = v, se_m = sqrt(1 / sum(w)),
      loglik = sum(stats::dnorm(x, m, sqrt(v + se^2), log = TRUE))
    )
  }
  upper <- max(stats::var(x), max(se^2)) * 10 + 1e-12
  best <- stats::optimize(
    function(v) -profile(v)$loglik, c(0, upper),
    tol = 1e-10 * upper
  )$minimum
  profile(best)
}

# Spotify's simulations found empirical Bayes priors poorly calibrated on
# small corpora; calibrated priors can need more than 200 representative
# experiments (Spotify Engineering, 2026).
shrink_corpus_row <- function(j) {
  status <- if (j < 50) "warning" else "ok"
  assumption_row(
    "The corpus is large enough for a calibrated prior.",
    status,
    paste0(
      j, " experiments.",
      if (j < 50) {
        paste(
          " With fewer than 50 the distribution of effects is mostly",
          "guessed; read the shrunk estimates as rough."
        )
      } else if (j < 200) {
        " Calibration can need more than 200 representative experiments."
      } else {
        ""
      }
    ),
    "Spotify Engineering (2026)",
    fix = "Add every finished experiment on the metric as it ends."
  )
}

# A corpus of significant results only has too many large |z|. Under the
# fitted normal distribution of effects, x_i is N(m, v + se_i^2), so the
# expected share of |x_i / se_i| > 1.96 is known; an observed share more
# than 3 binomial standard errors above it points to selection.
shrink_selection_row <- function(x) {
  e <- x$experiments
  fit <- normal_ml(e$estimate, e$std.error)
  total <- sqrt(fit$v + e$std.error^2)
  cut <- 1.96 * e$std.error
  expected <- mean(
    stats::pnorm((-cut - fit$m) / total) +
      stats::pnorm((cut - fit$m) / total, lower.tail = FALSE)
  )
  # A small test reaches 1.96 standard errors by chance more often, so its
  # t statistic is judged by its own degrees of freedom.
  noise <- experiment_noise(e)
  observed <- mean(abs(e$estimate) / noise$se > stats::qt(0.975, noise$df))
  se <- sqrt(expected * (1 - expected) / nrow(e))
  selected <- observed > expected + 3 * se
  assumption_row(
    "The corpus was not filtered on significance.",
    if (selected) "warning" else "ok",
    paste0(
      format_percent(observed), " of the estimates are significant at 5%; ",
      "the fitted distribution expects ", format_percent(expected), ".",
      if (selected) {
        paste(
          " An archive of significant results expects effects that are too",
          "large, and the shrinkage then pulls too little."
        )
      } else {
        ""
      }
    ),
    "Schultzberg & Fr\u00e5nberg (2026)",
    fix = "Include every finished experiment, significant or not."
  )
}

shrink_shipped_row <- function(shipped) {
  shipped <- as.logical(shipped)
  share <- mean(shipped, na.rm = TRUE)
  assumption_row(
    "The corpus holds experiments that did not ship.",
    if (share > 0.9) "warning" else "ok",
    paste0(
      format_share(share), " of the experiments shipped.",
      if (share > 0.9) {
        paste(
          " Winners only: their estimates are too large, and a prior fitted",
          "on them expects effects that are too large."
        )
      } else {
        ""
      }
    ),
    "Schultzberg & Fr\u00e5nberg (2026)",
    fix = "Take every finished experiment, launched or not."
  )
}

# Separate normal distributions per program against one pooled
# distribution: a likelihood ratio test with 2 (G - 1) degrees of freedom.
shrink_program_row <- function(x, program) {
  e <- x$experiments
  groups <- split(seq_len(nrow(e)), as.character(program))
  sizes <- lengths(groups)
  if (length(groups) < 2 || any(sizes < 3)) {
    return(assumption_row(
      "One distribution of effects fits every program.",
      "confirm",
      "Each program needs 3 or more experiments to compare.",
      "Schultzberg & Fr\u00e5nberg (2026)"
    ))
  }
  pooled <- normal_ml(e$estimate, e$std.error)$loglik
  separate <- sum(vapply(groups, function(rows) {
    normal_ml(e$estimate[rows], e$std.error[rows])$loglik
  }, numeric(1)))
  statistic <- 2 * (separate - pooled)
  p <- stats::pchisq(statistic, 2 * (length(groups) - 1), lower.tail = FALSE)
  differ <- p < 0.01
  assumption_row(
    "One distribution of effects fits every program.",
    if (differ) "warning" else "ok",
    paste0(
      "Likelihood ratio of a distribution per program (", length(groups),
      ") against one: ", format_p(p, "p"), ".",
      if (differ) {
        paste(
          " The programs differ; one prior pulls each toward the wrong",
          "value."
        )
      } else {
        ""
      }
    ),
    "Schultzberg & Fr\u00e5nberg (2026)",
    fix = "Shrink each program separately."
  )
}

# Earlier and later halves by time: the means of their fitted
# distributions, compared in standard errors.
shrink_drift_row <- function(x, time) {
  e <- x$experiments
  order <- order(time)
  half <- floor(nrow(e) / 2)
  if (half < 5) {
    return(assumption_row(
      "Effects have not drifted over time.",
      "confirm",
      "Each half needs 5 or more experiments to compare.",
      "Spotify Engineering (2026)"
    ))
  }
  early <- order[seq_len(half)]
  late <- order[-seq_len(half)]
  a <- normal_ml(e$estimate[early], e$std.error[early])
  b <- normal_ml(e$estimate[late], e$std.error[late])
  z <- (b$m - a$m) / sqrt(a$se_m^2 + b$se_m^2)
  p <- 2 * stats::pnorm(-abs(z))
  drifted <- p < 0.01
  assumption_row(
    "Effects have not drifted over time.",
    if (drifted) "warning" else "ok",
    paste0(
      "Mean effect of the earlier half ", signif(a$m, 3), ", of the later ",
      "half ", signif(b$m, 3), " (", format_p(p, "p"), ").",
      if (drifted) {
        " A prior from the whole period misjudges the next experiments."
      } else {
        ""
      }
    ),
    "Spotify Engineering (2026)",
    fix = "Use a recent window of experiments, and refit as new ones finish."
  )
}

shrink_metric_row <- function(metric) {
  kinds <- unique(as.character(metric))
  assumption_row(
    "Every estimate is on one metric.",
    if (length(kinds) > 1) "warning" else "ok",
    if (length(kinds) > 1) {
      paste0(
        length(kinds), " metrics are mixed: ",
        paste(utils::head(kinds, 5), collapse = ", "),
        ". Effects on different metrics have different distributions."
      )
    } else {
      paste0("All on ", kinds, ".")
    },
    "Schultzberg & Fr\u00e5nberg (2026)",
    fix = "Shrink each metric separately."
  )
}

# Effects that grow with the standard error break the shrinkage rule: small
# experiments would then be pulled toward the effects of large ones. Koenker
# & Gu (2026, sec. 6.2) suggest checking the dependence of the estimates on
# their standard errors; Kendall's tau is used here because it needs no
# assumption about the shape of either.
shrink_independence_row <- function(x) {
  e <- x$experiments
  title <- "True effects do not depend on the standard errors."
  if (nrow(e) < 10 || length(unique(e$std.error)) < 3) {
    return(assumption_row(
      title, "confirm",
      "Too few experiments, or too few distinct standard errors, to check.",
      "Koenker & Gu (2026, sec. 6.2)"
    ))
  }
  test <- suppressWarnings(
    stats::cor.test(e$estimate, e$std.error, method = "kendall")
  )
  related <- test$p.value < 0.05
  assumption_row(
    title,
    if (related) "warning" else "ok",
    paste0(
      "Kendall's tau between estimates and standard errors: ",
      format_number(test$estimate[[1]], 2), " (",
      format_p(test$p.value, "p"), ").",
      if (related) {
        paste(
          " Experiments with noisier estimates have systematically",
          if (test$estimate > 0) "larger" else "smaller",
          "estimates, so the shrinkage mixes two kinds of experiment."
        )
      } else {
        ""
      }
    ),
    "Koenker & Gu (2026, secs. 6.2 and 7.1)",
    fix = paste(
      "Shrink small and large experiments separately, or find out why they",
      "differ (smaller tests on riskier ideas, for example)."
    ),
    see = "autoplot(shrink, type = \"forest\")"
  )
}

# Estimates vary at least as much as their noise: the differences between
# true effects can only add to it. So a sum of squared z values in the low
# tail of its chi-square distribution says that the standard errors are too
# large, as Efron (2010, ch. 6) looks at the width of the central z values to
# see whether their null distribution is right.
shrink_error_row <- function(x) {
  e <- x$experiments
  noise <- experiment_noise(e)
  w <- 1 / noise$se^2
  center <- sum(w * e$estimate) / sum(w)
  q <- sum(w * (e$estimate - center)^2)
  p <- stats::pchisq(q, nrow(e) - 1)
  large <- p < 0.01
  assumption_row(
    "The noise of the estimates is not overstated.",
    if (large) "warning" else "ok",
    paste0(
      "The estimates vary ", fixed_text(q / (nrow(e) - 1), 2),
      " times as much as their standard errors alone would make them (1 or ",
      "more when the errors are right).",
      if (large) {
        paste(
          " Less than noise is not possible, so the standard errors are too",
          "large and every estimate is pulled too far."
        )
      } else {
        ""
      }
    ),
    "Efron (2010, ch. 6)",
    fix = paste(
      "Check that the column holds the standard error of each difference and",
      "not the SD of the outcome, and that it comes from the same analysis as",
      "the estimate, such as CUPED for both."
    )
  )
}

# The share of the spread of the estimates that comes from differences
# between true effects, by the method of moments: (var(x) - mean(se^2)) /
# var(x), floored at 0. When it is near 0 the experiments can't be told
# apart and every estimate is pulled close to the common mean (Koenker & Gu,
# 2026, sec. 11.1).
shrink_variation_row <- function(x) {
  e <- x$experiments
  total <- stats::var(e$estimate)
  share <- if (total > 0) max(0, (total - mean(e$std.error^2)) / total) else 0
  assumption_row(
    "The spread of true effects is learned from the experiments.",
    "ok",
    paste0(
      format_percent(share), " of the spread of the raw estimates comes ",
      "from differences between true effects; the rest is noise. ",
      if (share < 0.2) {
        paste(
          "The experiments can hardly be told apart, so each estimate is",
          "pulled close to the common mean."
        )
      } else if (share > 0.8) {
        "The true effects differ a lot, so the estimates move little."
      } else {
        "Each estimate moves part of the way toward the others."
      }
    ),
    "Koenker & Gu (2026, sec. 11.1)"
  )
}

# Under a normal distribution of effects, (x - location) /
# sqrt(scale^2 + se^2) is standard normal.
shrink_shape_row <- function(x) {
  if (!identical(x$effects, "normal")) {
    return(NULL)
  }
  e <- x$experiments
  d <- x$distribution
  z <- (e$estimate - d$median[1]) / sqrt(d$median[2]^2 + e$std.error^2)
  if (length(z) < 8 || length(z) > 5000) {
    return(NULL)
  }
  test <- stats::shapiro.test(z)
  odd <- test$p.value < 0.05
  assumption_row(
    "The true effects follow a normal distribution.",
    if (odd) "warning" else "ok",
    paste0(
      "Shapiro-Wilk test of the standardized estimates: ",
      format_p(test$p.value, "p"), ".",
      if (odd) {
        paste(
          " A normal distribution pulls every estimate by the same share",
          "and can misjudge the large ones."
        )
      } else {
        ""
      }
    ),
    "Koenker & Gu (2026, ch. 4)",
    fix = paste(
      "Refit with effects = \"t\", or with effects = \"nonparametric\" when",
      "there are 50 or more experiments."
    ),
    see = "autoplot(shrink, type = \"population\")"
  )
}

shrink_size_row <- function(x, j) {
  if (identical(x$effects, "nonparametric")) {
    few <- j < 50
    return(assumption_row(
      "There are enough experiments to fit a distribution of any shape.",
      if (few) "warning" else "ok",
      paste0(
        j, " experiments.",
        if (few) {
          paste(
            " The nonparametric fit learns the shape from the experiments",
            "alone, and fewer than 50 say little about it."
          )
        } else {
          ""
        }
      ),
      "Koenker & Gu (2026, ch. 4)",
      fix = "Use effects = \"t\", the default, until there are 50."
    ))
  }
  few <- j < 20 && x$effects == "t"
  assumption_row(
    "There are enough experiments to fit the tails.",
    if (few) "warning" else "ok",
    paste0(
      j, " experiments.",
      if (few) " With fewer than 20, nu is mostly set by its prior." else ""
    ),
    "Azevedo et al. (2019)",
    fix = paste(
      "Read the largest shrunken estimates as rough, and compare them with",
      "effects = \"normal\"."
    ),
    see = "autoplot(shrink, type = \"compare\", other = )"
  )
}

shrink_convergence_row <- function(x) {
  if (identical(x$effects, "nonparametric")) {
    return(assumption_row(
      "The nonparametric fit reached its maximum.",
      if (isTRUE(x$converged)) "ok" else "warning",
      paste0(
        "Largest Gateaux derivative ", signif(x$certificate, 2),
        "; at the maximum it is at most 0."
      ),
      "Koenker & Gu (2026, p. 230)",
      fix = paste(
        "Check the data for standard errors that are far smaller than the",
        "rest, or use effects = \"t\"."
      ),
      see = "autoplot(shrink, type = \"certificate\")"
    ))
  }
  assumption_row(
    "The sampler converged.",
    if (isTRUE(x$converged)) "ok" else "warning",
    if (isTRUE(x$converged)) {
      decimal_text(
        "R-hat below 1.01 and bulk ESS of at least 400 for the distribution."
      )
    } else {
      "R-hat or the bulk ESS of the distribution missed its limit."
    },
    "Vehtari et al. (2021)",
    fix = paste0(shrink_advice(x$sampler, x$effects, mark = ""), ".")
  )
}

# Decisions --------------------------------------------------------------------

#' @export
best_assumptions.best2_decision <- function(x, ...) {
  rlang::check_dots_empty()
  new_assumptions(list(
    assumption_row(
      "The ROPE and the costs were fixed before the data.",
      "confirm",
      paste(
        "A ROPE chosen after seeing the result can make any difference look",
        "large or negligible."
      ),
      "Kruschke (2018)",
      see = "best_rope()"
    ),
    assumption_row(
      "The evidence a decision needs matches the stakes.",
      "confirm",
      paste(
        evidence_asked(x),
        "When a wrong launch costs k times as much as a missed one, the",
        "probability to ask for is k / (1 + k)."
      ),
      "Koenker & Gu (2026, sec. 7.1)",
      see = "best_decide(threshold = )"
    ),
    assumption_row(
      "The model behind the decision holds.",
      "confirm",
      "A decision is only as sound as its fit.",
      "",
      see = "best_assumptions(fit)"
    )
  ))
}

# What the rule of a decision asks before it names a zone.
evidence_asked <- function(decision) {
  if (identical(decision$rule[1], "hdi_rope")) {
    return(paste0(
      "A decision needs the whole ",
      format_level(attr(decision, "mass") %||% 0.95),
      " HDI on one side of the ROPE, or inside it."
    ))
  }
  threshold <- unique(
    attr(decision, "threshold") %||% defaults$decision_threshold
  )
  if (length(threshold) == 1) {
    return(paste0(
      "Each decision needs a posterior probability of more than ",
      format_level(threshold), "."
    ))
  }
  paste0(
    "To say that the arms differ, the decision needs a posterior probability ",
    "of more than ", format_level(threshold[1]), ", and to say that they are ",
    "equivalent, more than ", format_level(threshold[2]), "."
  )
}

# Power ------------------------------------------------------------------------

#' @export
best_assumptions.best2_power <- function(x, ...) {
  rlang::check_dots_empty()
  n_sims <- attr(x, "n_sims") %||% NA_real_
  width <- max(x$upper - x$lower)
  noisy <- is.finite(width) && width > 0.1
  new_assumptions(list(
    assumption_row(
      "The simulated difference and spread are close to the real ones.",
      "confirm",
      paste(
        "Power is computed for the difference and the spread you gave. Both",
        "are guesses; a smaller true difference or a larger spread lowers",
        "the power."
      ),
      "Kruschke & Liddell (2018)",
      see = "best_power() over a range of differences"
    ),
    assumption_row(
      "The simulated data look like the real outcome.",
      "confirm",
      paste(
        "The simulations draw normal outcomes for the default family and",
        "binary outcomes for conversions. Skewed or heavy-tailed outcomes",
        "need more rows than the simulation says."
      ),
      "Kruschke & Liddell (2018)"
    ),
    assumption_row(
      "There are enough simulations.",
      if (noisy) "warning" else "ok",
      paste0(
        n_sims, " simulations; the widest 95% HDI of a probability is ",
        format_percent(width), " wide."
      ),
      "Kruschke & Liddell (2018)",
      fix = "Rerun with a larger n_sims.",
      see = "best_power(n_sims = )"
    )
  ))
}

# Priors -----------------------------------------------------------------------

#' @export
best_assumptions.best2_priors <- function(x, ...) {
  rlang::check_dots_empty()
  effect <- x$effect
  informative <- !is.null(effect)
  robust <- informative && identical(effect$dist, "mixture")
  rows <- list(
    assumption_row(
      "The priors were chosen before seeing the outcome of the test.",
      "confirm",
      paste(
        "A prior picked to agree with the data counts the data twice and",
        "makes the result look more certain than it is."
      ),
      "",
      see = "best_prior_guide()"
    ),
    assumption_row(
      "The scale of the priors comes from data outside the test.",
      if (is.null(x$center) && !informative) "ok" else "confirm",
      paste(
        "The default priors are set in units of the outcome's spread. Take",
        "that spread from data before the test (best_plan(baseline = )) or",
        "from the test as a whole, never from one arm."
      ),
      ""
    )
  )
  if (informative) {
    rows <- c(rows, list(
      assumption_row(
        "Past experiments are like the new one.",
        "confirm",
        paste(
          "A prior from past experiments assumes the new test is one more of",
          "the same kind: same metric, same kind of change, same users."
        ),
        "Koenker & Gu (2026, sec. 3.1.3)",
        see = "best_assumptions(shrink)"
      ),
      assumption_row(
        "A new test that contradicts the past can still speak for itself.",
        if (robust) "ok" else "warning",
        if (robust) {
          paste(
            "The prior keeps a weakly informative component, so data far",
            "from the past move the result."
          )
        } else {
          paste(
            "The prior on the difference has no weakly informative",
            "component, so a test unlike the past is pulled toward it."
          )
        },
        "Schmidli et al. (2014)",
        fix = paste(
          "Mix the prior with the default: prior_mixture(prior, weight =",
          "0.8), or as_prior(shrink, robust = 0.2)."
        ),
        see = "best_check(fit) (prior conflict)"
      )
    ))
  }
  new_assumptions(rows)
}


# Rates measured on the same units: no assignment to check, and the units, not
# the rows, must be independent.
matched_assumptions <- function(fit) {
  patterns <- fit$matched$patterns
  k <- nrow(fit$arms)
  pattern <- seq_along(patterns) - 1
  bit <- function(j) bitwAnd(pattern, 2^(j - 1)) > 0
  discordant <- vapply(seq_len(k - 1), function(j) {
    sum(patterns[bit(j + 1) != bit(1)])
  }, numeric(1))
  few <- min(discordant) < few_discordant
  units <- fit$matched$units
  list(
    assumption_row(
      "Units are independent of each other.",
      "confirm",
      paste(
        "Several items of one user, or near copies of one item, make the",
        "intervals too narrow. Compare the shares per user with",
        "family = \"mean\" and pair = user."
      ),
      see = "vignette(\"comparing-models\"), section 4"
    ),
    assumption_row(
      "The units are a fair sample of those the comparison is about.",
      "confirm",
      paste(
        "The result holds for units like these. A test set unlike",
        "production, or one used to choose among versions, speaks for",
        "itself only."
      ),
      see = "vignette(\"comparing-models\"), sections 3 and 7"
    ),
    assumption_row(
      "Every arm sees every unit in the same conditions.",
      "confirm",
      paste(
        "One arm must not have seen the units before, such as a model",
        "trained on part of the test set."
      )
    ),
    assumption_row(
      "Enough units separate the arms.",
      if (few) "warning" else "ok",
      paste0(
        "Units on which the arms differ: ",
        paste(commas(discordant), collapse = ", "), ".",
        if (few) {
          paste0(
            " Fewer than ", few_discordant, ": the interval leans on the",
            " prior and is wider than these units alone would make it."
          )
        } else {
          ""
        }
      ),
      "validation/matched-rates.R",
      fix = "More units, or units on which the arms disagree more often."
    ),
    assumption_row(
      "The prior weighs little next to the data.",
      if (units >= 20) "ok" else "confirm",
      paste0(
        "The prior counts as 2 units against ", count_text(units),
        "."
      ),
      see = "best_sensitivity(fit, method = \"refit\")"
    )
  )
}

binomial_assumptions <- function(fit) {
  list(
    assumption_row(
      paste(
        "Each unit counts once: conversions are counted per unit, not per",
        "visit or event."
      ),
      "confirm",
      paste(
        "Units that convert several times, or that appear in both arms,",
        "make the intervals too narrow."
      )
    ),
    assumption_allocation(fit),
    assumption_row(
      "The conversion rate of each arm is steady over the experiment.",
      "confirm",
      paste(
        "The model has one rate per arm. Novelty, weekdays or campaigns",
        "change rates over time; best_monitor() shows the estimate at each",
        "look."
      ),
      "Larsen et al. (2024)"
    ),
    assumption_row(
      "Units in one arm don't change the outcomes of the other arm.",
      "confirm",
      paste(
        "Shared resources, markets or social contact between arms bias the",
        "difference (interference)."
      ),
      "Larsen et al. (2024)"
    ),
    assumption_convergence(fit),
    assumption_prior_weight(fit),
    assumption_prior(fit)
  )
}

# Count fits: one row per unit, and counts as variable and as often zero as
# the negative binomial says, which the interval widths rest on.
count_assumptions <- function(fit) {
  shape <- count_shape(fit)
  if (is.null(shape)) {
    dispersion <- assumption_row(
      "Counts vary as the negative binomial says: variance m (1 + m / phi).",
      "confirm",
      "Not checked for fits with exposure, whose units differ in mean."
    )
    zeros <- NULL
  } else {
    off <- function(p) p < 0.005 | p > 0.995
    wide <- off(shape$dispersion_p)
    dispersion <- assumption_row(
      "Counts vary as the negative binomial says: variance m (1 + m / phi).",
      if (any(wide)) "warning" else "ok",
      paste0(
        "Observed SD over model SD: ",
        paste0(shape$arm, " ", fixed_text(shape$sd_ratio, 2),
          collapse = list_mark()
        ), " (predictive ",
        paste(vapply(shape$dispersion_p, format_p, character(1), label = "p"),
          collapse = list_mark()
        ), ").",
        if (any(wide)) {
          paste(
            " Where an arm varies more than the model allows, its interval",
            "already uses the observed variance; where it varies less, its",
            "interval is wider than needed."
          )
        } else {
          ""
        }
      ),
      "Gelman, Meng & Stern (1996)",
      fix = paste(
        "The difference in means stays valid. Look for a few very heavy",
        "units, such as bots or resellers, and compare the interval with",
        "best_frequentist()."
      ),
      see = "best_check(fit)"
    )
    many <- any(shape$zeros_p < 0.005)
    few <- any(shape$zeros_low_p < 0.005)
    zeros <- assumption_row(
      "Zeros are as common as the negative binomial predicts.",
      if (many || few) "warning" else "ok",
      paste0(
        "Share of zeros observed against predicted: ",
        paste0(
          shape$arm, " ", format_share(shape$zeros_observed), " vs ",
          format_percent(shape$zeros_expected),
          collapse = ", "
        ), ".",
        if (many) {
          paste(
            " More zeros than the model allows suggest two kinds of units,",
            "such as users who never buy."
          )
        },
        if (few) {
          paste(
            " Fewer zeros than the model allows suggest that the units without",
            "any event are missing from the data."
          )
        }
      ),
      "Gelman, Meng & Stern (1996)",
      fix = paste(
        "The difference in means stays valid. Leave superiority and overlap",
        "out of the report, since they rest on the shape."
      ),
      see = "best_check(fit)"
    )
  }
  list(
    assumption_row(
      "Rows are independent: each unit appears once.",
      "confirm",
      paste(
        "Count events per unit, such as orders per user over the test.",
        "Rows per event or per visit make the intervals too narrow."
      )
    ),
    assumption_allocation(fit),
    assumption_exposure_rate(fit),
    dispersion,
    zeros,
    assumption_row(
      "Units in one arm don't change the outcomes of the other arm.",
      "confirm",
      paste(
        "Shared resources, markets or social contact between arms bias the",
        "difference (interference)."
      ),
      "Larsen et al. (2024)"
    ),
    assumption_convergence(fit),
    assumption_prior_weight(fit),
    assumption_prior(fit)
  )
}

# Survival fits: time zero at assignment, censoring unrelated to the
# outcome, units followed until the horizon, and a horizon fixed before the
# data.
survival_assumptions <- function(fit) {
  censoring <- check_censoring(fit)
  # At the last event before the horizon each arm knows as many units as it
  # still follows, plus the prior.
  followed <- vapply(fit$curve$arms, \(arm) arm$risk[length(arm$risk)], 0)
  prior <- defaults$survival_weight
  weight <- prior / (prior + min(followed))
  list(
    assumption_row(
      "Time starts at assignment and each unit appears once.",
      "confirm",
      paste(
        "Times must run from the moment a unit entered its arm. Units that",
        "enter, leave and return need one row per unit, such as the first",
        "churn."
      )
    ),
    assumption_allocation(fit),
    assumption_row(
      "Censoring is unrelated to the outcome.",
      censoring$status,
      paste(
        censoring$detail,
        "Units still waiting when the data were taken are censored; units",
        "removed for reasons tied to the event (support tickets, refunds)",
        "are not, and bias the comparison."
      ),
      "Royston & Parmar (2013)",
      fix = paste(
        "Find out why one arm loses units sooner: late entry, a tracking",
        "fault, or people who leave because of the treatment. If leaving is",
        "part of the effect, count it as the event."
      ),
      see = "autoplot(fit, type = \"survival\")"
    ),
    assumption_row(
      "Enough units are followed until the horizon.",
      if (weight > 0.05) "warning" else "ok",
      paste0(
        "At the last event before the horizon the arms still followed ",
        paste0(count_text(round(followed)), " (", fit$arms$name, ")",
          collapse = ", "
        ),
        " units. The prior counts as half a unit, ", format_percent(weight),
        " of what the model knows there", if (nrow(fit$arms) > 1) {
          " in the smallest arm"
        }, "."
      ),
      fix = paste(
        "Wait until more units reach the horizon, or choose a shorter horizon",
        "before looking at the curves again."
      )
    ),
    assumption_row(
      "The horizon was fixed before looking at the data.",
      "confirm",
      paste(
        "The restricted mean depends on the horizon; a horizon chosen after",
        "seeing the curves can make any gap look large."
      )
    ),
    assumption_row(
      "Units in one arm don't change the outcomes of the other arm.",
      "confirm",
      paste(
        "Shared resources, markets or social contact between arms bias the",
        "difference (interference)."
      ),
      "Larsen et al. (2024)"
    ),
    assumption_convergence(fit),
    assumption_prior(fit)
  )
}

# The means of a lognormal fit against those of the data.
assumption_lognormal_mean <- function(fit) {
  if (is.null(fit$mean_test)) {
    return(NULL)
  }
  assumption_gap(
    "The lognormal shape gives the right means.",
    fit$mean_test, wrong_lognormal_means(fit$mean_test),
    function(arm) {
      paste0(
        "The mean of ", arm$arm, " is ", signif(arm$model, 3),
        " in the model and ", signif(arm$mean, 3), " in the data"
      )
    },
    fix = "Refit with family = \"mean\", which needs no shape."
  )
}

# The rates of a count fit with exposure against the totals of the data.
assumption_exposure_rate <- function(fit) {
  if (is.null(fit$rate_test)) {
    return(NULL)
  }
  assumption_gap(
    "The rate is the same at every exposure.",
    fit$rate_test, wrong_exposure_rates(fit$rate_test),
    function(arm) {
      paste0(
        "The rate of ", arm$arm, " is ", signif(arm$model, 3),
        " in the model and ", signif(arm$rate, 3),
        " for its total count over its total exposure"
      )
    },
    fix = "Compare the totals with best_ratio()."
  )
}

# The arm where a number of the model and the same number of the data differ
# most: among the arms of `wrong` when there are any, or else among all.
assumption_gap <- function(claim, test, wrong, text, fix) {
  bad <- nrow(wrong) > 0
  if (bad) test <- wrong
  worst <- test[which.max(abs(log(test$ratio))), ]
  assumption_row(
    claim, if (bad) "warning" else "ok",
    paste0(
      text(worst), ", ",
      if (bad) {
        "which chance doesn't explain"
      } else if (worst$p < 0.01) {
        "a gap too small to matter"
      } else {
        "a gap that chance explains"
      },
      " (", format_p(worst$p, "p"), ")."
    ),
    "Hausman (1978)",
    fix = fix, see = "vignette(\"skewed-outcomes\")"
  )
}

# Lognormal and hurdle fits: the log of the positive values should be close
# to normal in each arm. The stored quantiles are on the log scale.
skewed_assumptions <- function(fit) {
  log_shape <- if (is.null(fit$quantiles)) {
    assumption_row(
      "The log of the positive values is close to normal in each arm.",
      "confirm", "The fit holds no quantiles to check."
    )
  } else {
    arms <- unique(fit$quantiles$arm)
    skew <- vapply(arms, function(a) {
      quantile_skewness(fit$quantiles[fit$quantiles$arm == a, ])
    }, numeric(1))
    tails <- vapply(arms, function(a) {
      quantile_tail_ratio(fit$quantiles[fit$quantiles$arm == a, ])
    }, numeric(1))
    bad <- any(abs(skew) > 0.25) || any(tails > 3.2)
    assumption_row(
      "The log of the positive values is close to normal in each arm.",
      if (bad) "warning" else "ok",
      paste0(
        "On the log scale, quantile skewness is at most ",
        fixed_text(max(abs(skew)), 2), " (0 when normal) and the tail ",
        "ratio at most ", fixed_text(max(tails), 1),
        decimal_text(" (2.4 when normal)."),
        if (bad) {
          paste(
            " The means rest on the lognormal shape; with heavier tails a",
            "few large values drive them."
          )
        } else {
          ""
        }
      ),
      fix = paste(
        "For the means, refit with family = \"mean\" and compare. For typical",
        "values, report the ratio of medians (ratio_medians in the draws)."
      ),
      see = "best_frequentist(fit, data)"
    )
  }
  spread <- if (length(fit$names$covariates) > 0) {
    assumption_row(
      "The spread of the log outcome is the same at every covariate value.",
      "confirm",
      paste(
        "Each arm's mean averages exp(mu + x b + sigma^2 / 2) over the units",
        "with one sigma. If the spread grows with a covariate, the means come",
        "out low: 3% to 4% in validation/lognormal-spread.R, where the log SD",
        "rose by 0.4 per SD of the covariate. Plot the residuals of log(y) on",
        "each covariate, or compare with the fit without covariates."
      )
    )
  }
  list(
    assumption_row(
      "Rows are independent: each unit appears once.",
      "confirm",
      paste(
        "Repeated measurements of one unit make the intervals too narrow.",
        "Fit one row per unit, such as total spend per user."
      )
    ),
    assumption_allocation(fit),
    assumption_lognormal_mean(fit),
    log_shape,
    spread,
    assumption_row(
      "Units in one arm don't change the outcomes of the other arm.",
      "confirm",
      paste(
        "Shared resources, markets or social contact between arms bias the",
        "difference (interference)."
      ),
      "Larsen et al. (2024)"
    ),
    assumption_convergence(fit),
    assumption_prior_weight(fit),
    assumption_prior(fit)
  )
}
