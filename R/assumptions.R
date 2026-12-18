#' Check the assumptions behind a result
#'
#' Lists what a result takes for granted, checks each assumption the data or
#' the object can speak to, and marks the rest for you to confirm. Each row
#' has a status: `"ok"`, `"warning"` (the check found a problem) or
#' `"confirm"` (only you can know, such as how units were assigned).
#'
#' * For a fit from [best_fit()]: independent rows, random assignment, a
#'   measured (not ordinal) outcome without large point masses, symmetric
#'   arms with similar tails (the arms share `nu`), covariates measured before
#'   assignment, no interference between arms, convergence and a prior that
#'   the data dominate.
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
#'   normal with known standard errors, not shrunk already, and enough
#'   experiments to fit the tails.
#'
#' @param x A fit, plan, status or shrinkage result.
#' @param ... Not used.
#' @returns A tibble of class `best2_assumptions` with `assumption`,
#'   `status`, `detail` and `source`.
#' @references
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

assumption_row <- function(assumption, status, detail, source = "") {
  tibble::tibble(
    assumption = assumption, status = status, detail = detail,
    source = source
  )
}

new_assumptions <- function(rows) {
  out <- dplyr::bind_rows(rows)
  class(out) <- c("best2_assumptions", class(out))
  out
}

#' @export
print.best2_assumptions <- function(x, ...) {
  marks <- ui_status(x$status)
  for (i in seq_len(nrow(x))) {
    cat(marks[i], " ", ui_strong(x$assumption[i]), "\n", sep = "")
    detail <- strwrap(x$detail[i], width = getOption("width") - 12)
    cat(ui_muted(paste0("          ", detail)), sep = "\n")
  }
  n_warn <- sum(x$status == "warning")
  n_confirm <- sum(x$status == "confirm")
  summary <- paste0(
    n_warn, " warning", if (n_warn == 1) "" else "s", ", ",
    n_confirm, " to confirm."
  )
  cat("\n", if (n_warn > 0) ui_warn(summary) else summary, "\n", sep = "")
  invisible(x)
}

# Fits -------------------------------------------------------------------------

#' @export
best_assumptions.best2_fit <- function(x, ...) {
  rlang::check_dots_empty()
  new_assumptions(fit_assumptions(x))
}

fit_assumptions <- function(fit) {
  if (identical(fit$family, "binomial")) {
    return(binomial_assumptions(fit))
  }
  if ((fit$family %||% "student") %in% c("lognormal", "hurdle")) {
    return(skewed_assumptions(fit))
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
  rows <- c(rows, list(
    assumption_metric(fit),
    assumption_point_mass(fit),
    assumption_symmetry(fit)
  ))
  if (nrow(arms) > 1) {
    rows <- c(rows, list(
      assumption_tails(fit),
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
          "With one slope per arm the adjusted difference stays valid when",
          "the relation is not linear, but the gain in precision shrinks."
        ),
        "Lin (2013)"
      )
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

# A prior's worth in rows per arm against the smallest arm. In the package's
# small-sample study (validation/small-samples.R) the default, worth 2 rows
# per arm, estimated a 2-SD difference 25%, 16% and 12% too small at 5, 8 and
# 10 rows per arm, with 95% intervals covering it 85-90% of the time.
assumption_prior_weight <- function(fit) {
  if (fit$priors$preset == "classic" || nrow(fit$arms) == 1) {
    return(NULL)
  }
  scale <- fit$scaling$scale
  prior <- resolve_prior(fit$priors$effect %||% prior_normal(0, scale), scale)
  worth <- prior_rows(prior, scale)
  n <- min(fit$arms$n)
  heavy <- worth > 0.1 * n
  assumption_row(
    "The prior on the difference is light next to the data.",
    if (heavy) "warning" else "ok",
    paste0(
      "The prior counts as ", format_rows(worth), " against ",
      format(n, big.mark = ","), " in the smallest arm.",
      if (heavy) {
        paste(
          " It can pull a large difference toward zero: in the package's",
          "study, a difference of 2 SD with 5 to 10 rows per arm was",
          "estimated 12-25% too small. If differences that large are",
          "possible, compare best_priors(\"classic\") or a wider prior",
          "with best_sensitivity(method = \"refit\")."
        )
      } else {
        ""
      }
    ),
    "validation/small-samples.R"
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
      if (bad) " The assignment is suspect; find the cause first." else ""
    ),
    "Larsen et al. (2024)"
  )
}

# Distinct values per arm, from the points: exact unless the arm was binned.
distinct_values <- function(fit) {
  vapply(fit$arms$name, function(a) {
    if (identical(fit$compression[[a]], "bins")) {
      return(Inf)
    }
    length(unique(fit$points$value[fit$points$arm == a]))
  }, numeric(1))
}

assumption_metric <- function(fit) {
  k <- max(distinct_values(fit))
  ordinal <- k <= defaults$ordinal_max_levels
  assumption_row(
    "The outcome is a measurement, not an ordinal rating.",
    if (ordinal) "warning" else "ok",
    if (ordinal) {
      paste0(
        "The outcome takes ", k, " distinct values. Metric models can ",
        "misstate effects on ordinal data, even their sign."
      )
    } else {
      "The outcome takes many distinct values."
    },
    "Liddell & Kruschke (2018)"
  )
}

assumption_point_mass <- function(fit) {
  shares <- vapply(fit$arms$name, function(a) {
    p <- fit$points[fit$points$arm == a, ]
    exact <- p$ss == 0
    if (!any(exact)) {
      return(0)
    }
    max(p$weight[exact]) / sum(p$weight)
  }, numeric(1))
  worst <- max(shares)
  many_values <- min(distinct_values(fit)) > defaults$ordinal_max_levels
  mass <- many_values && worst > defaults$point_mass_share
  assumption_row(
    "No single value holds a large share of an arm.",
    if (mass) "warning" else "ok",
    paste0(
      "The most common value holds ", format_percent(worst), " of ",
      names(shares)[which.max(shares)], ".",
      if (mass) {
        paste(
          " The t model puts no mass on single values; consider analysing",
          "that value separately. See vignette(\"skewed-outcomes\")."
        )
      } else {
        ""
      }
    ),
    "Saeilynoja et al. (2025)"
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

assumption_symmetry <- function(fit) {
  if (is.null(fit$quantiles)) {
    return(assumption_row(
      "Each arm is symmetric around its center.",
      "confirm", "The fit holds no quantiles to check."
    ))
  }
  skew <- vapply(fit$arms$name, function(a) {
    quantile_skewness(fit$quantiles[fit$quantiles$arm == a, ])
  }, numeric(1))
  small <- fit$arms$n < 50
  if (all(small)) {
    return(assumption_row(
      "Each arm is symmetric around its center.",
      "confirm",
      "Fewer than 50 rows per arm: too few to judge the shape.",
      "Kruschke (2013)"
    ))
  }
  worst <- which.max(ifelse(small, 0, abs(skew)))
  skewed <- abs(skew[worst]) > 0.25
  if (length(fit$names$covariates) > 0) {
    return(assumption_row(
      "The residuals of each arm are symmetric around the regression line.",
      "confirm",
      paste0(
        "With covariates the model assumes symmetric residuals. The raw ",
        "outcome has quantile skewness up to ", sprintf("%.2f", skew[worst]),
        ", which the covariates may explain; this check can't see the ",
        "residuals."
      ),
      "Kruschke (2013)"
    ))
  }
  assumption_row(
    "Each arm is symmetric around its center.",
    if (skewed) "warning" else "ok",
    paste0(
      "Quantile skewness (0 when symmetric) is at most ",
      sprintf("%.2f", skew[worst]), ", in ", names(skew)[worst], ".",
      if (skewed) {
        paste(
          " The center is then not the mean, and the shift chart shows",
          "where the arms differ. See vignette(\"skewed-outcomes\")."
        )
      } else {
        ""
      }
    ),
    "Rousselet et al. (2017)"
  )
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
  differ <- spread > 1.5 && length(fit$names$covariates) == 0
  assumption_row(
    "The arms have tails of similar weight (they share nu).",
    if (differ) "warning" else "ok",
    paste0(
      "Tail-to-middle spread ratios (2.4 for normal data): ",
      paste0(names(ratio), " ", sprintf("%.1f", ratio), collapse = ", "),
      ".",
      if (differ) {
        paste(
          " One nu describes neither arm well; the centers stay valid, but",
          "check the predictive chart and the shift chart."
        )
      } else {
        ""
      }
    ),
    "Kruschke (2013)"
  )
}

assumption_convergence <- function(fit) {
  converged <- isTRUE(fit$diagnostics$converged)
  assumption_row(
    "The sampler converged.",
    if (converged) "ok" else "warning",
    if (converged) {
      "R-hat below 1.01 and bulk and tail ESS of at least 400."
    } else {
      "Refit with best_sampler(\"precise\") before reading the result."
    },
    "Vehtari et al. (2021)"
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
    "Kallioinen et al. (2024)"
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
        format(plan$n, big.mark = ","), " rows per arm. Looks may move or ",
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
      "Pocock (1977)"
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
      "de Heide & Gruenwald (2021)"
    ),
    assumption_row(
      "Arms keep their planned shares at every look.",
      if (is.null(plan$allocation)) "confirm" else "ok",
      if (is.null(plan$allocation)) {
        "No allocation in the plan, so looks don't test the arm sizes."
      } else {
        "Each look tests the arm sizes before reading the effect."
      },
      "Larsen et al. (2024)"
    ),
    assumption_row(
      paste(
        "Every row adds the same information: the outcome's spread and the",
        "effect stay the same over the experiment."
      ),
      "confirm",
      paste(
        "Novelty or learning effects change the effect with time. The",
        "status warns when estimates drift across looks."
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
      "Larsen et al. (2024)"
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
  effect <- if (plan$priors$preset == "classic") {
    NULL
  } else {
    resolve_prior(plan$priors$effect %||% prior_normal(0, sd), sd)
  }
  prior_sd <- if (is.null(effect)) {
    Inf
  } else {
    diff(prior_quantile(effect, c(0.025, 0.975))) / (2 * stats::qnorm(0.975))
  }
  se <- plan$sd * sqrt(2 / max(first_rows, 2))
  ratio <- se / prior_sd
  centre <- if (is.null(effect)) 0 else prior_centre(effect)
  if (centre != 0) {
    return(assumption_row(
      "The prior on the difference is centred at no difference.",
      "warning",
      paste0(
        "This prior is centred at ", signif(centre, 2), ". The rules assume ",
        "the data decide; in the package's study a prior centred at twice ",
        "the ROPE raised false positives from 2.5% to 17% (5% to 30% with ",
        "one look). Centre it at 0, or measure the error rates with ",
        "best_power()."
      ),
      "validation/plans.R"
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
      if (ratio > 0.3) " Move the first look later or widen the prior." else ""
    ),
    "Lan & DeMets (1983)"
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
      paste0("p = ", signif(x$srm_p, 2), "."),
      "Larsen et al. (2024)"
    )))
  }
  h <- x$history[!is.na(x$history$median), ]
  if (nrow(h) >= 3) {
    steps <- diff(utils::tail(h$median, 3))
    drift <- all(steps > 0) || all(steps < 0)
    rows <- c(rows, list(assumption_row(
      "The effect is stable across looks.",
      if (drift) "warning" else "ok",
      if (drift) {
        "The estimate moved in one direction over the last three looks."
      } else {
        "No steady drift over the last three looks."
      },
      "Larsen et al. (2024)"
    )))
  }
  if (!is.null(x$fit)) {
    rows <- c(rows, fit_assumptions(x$fit))
  }
  new_assumptions(rows)
}

# Shrinkage --------------------------------------------------------------------

#' @export
best_assumptions.best2_shrink <- function(x, ...) {
  rlang::check_dots_empty()
  j <- nrow(x$experiments)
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
    shrink_size_row(x, j),
    shrink_convergence_row(x)
  ))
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
            "alone; with fewer than 50 use effects = \"t\"."
          )
        } else {
          ""
        }
      ),
      "Koenker & Gu (2026, ch. 4)"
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
    "Azevedo et al. (2019)"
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
      "Koenker & Gu (2026, p. 230)"
    ))
  }
  assumption_row(
    "The sampler converged.",
    if (isTRUE(x$converged)) "ok" else "warning",
    if (isTRUE(x$converged)) {
      "R-hat below 1.01 and bulk ESS of at least 400 for the distribution."
    } else {
      "Refit with a larger adapt_delta and more draws."
    },
    "Vehtari et al. (2021)"
  )
}

capitalize <- function(x) {
  paste0(toupper(substr(x, 1, 1)), substr(x, 2, nchar(x)))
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
    assumption_prior(fit)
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
        sprintf("%.2f", max(abs(skew))), " (0 when normal) and the tail ",
        "ratio at most ", sprintf("%.1f", max(tails)), " (2.4 when normal).",
        if (bad) {
          paste(
            " The means rest on the lognormal shape; with heavier tails a",
            "few large values drive them. Report the ratio of medians",
            "(ratio_medians) as well."
          )
        } else {
          ""
        }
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
    log_shape,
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
