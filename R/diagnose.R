#' Did the sampler do its job?
#'
#' The posterior of a fit is a set of draws made by a Markov chain. If the
#' chains did not mix, the draws describe the chains and not the posterior, and
#' every number that comes after is wrong in silence. [best_fit()] checks this
#' each time and warns. `best_diagnose()` shows the whole picture: each
#' parameter, the sampler itself, and how much the printed numbers would move
#' with another seed.
#'
#' *Each parameter.*
#'
#' * **R-hat** compares the chains with each other. At 1 they agree. The limit
#'   is 1.01 (Vehtari et al., 2021, p. 671).
#' * **Effective sample size** (ESS) is the number of independent draws that
#'   would be as informative. *Bulk* ESS is about the center of the posterior
#'   and *tail* ESS about its 5% and 95% quantiles, where intervals end. At
#'   least 400 each.
#' * **Monte Carlo error** (MCSE) is how far the posterior mean would move with
#'   another seed, and `mcse_share` the same as a share of the posterior SD.
#'
#' *The sampler.*
#'
#' * **Divergences.** The sampler left its path, usually in a narrow corner of
#'   the posterior, and that corner is missing from the draws (Betancourt,
#'   2018). One is enough to look.
#' * **Treedepth.** Steps that were cut short. They cost time and do not bias.
#' * **E-BFMI**, the energy of the chains. Below 0.3 they move too slowly
#'   through the tails (Betancourt, 2016).
#'
#' Survival fits and `best_priors("independent")` draw from the exact posterior
#' without a chain, so only the Monte Carlo error applies to them.
#'
#' @param fit An object returned by [best_fit()].
#' @param ... Not used.
#' @returns An object of class `best2_diagnosis`: a tibble `parameters` with
#'   `variable`, `rhat`, `ess_bulk`, `ess_tail`, `mcse`, `mcse_share` and
#'   `status`; a tibble `sampler` with `check`, `value`, `status` and `detail`;
#'   and `healthy`, `TRUE` when nothing needs attention. `autoplot()` draws the
#'   chains.
#' @references
#' Betancourt, M. (2016). Diagnosing suboptimal cotangent disintegrations in
#' Hamiltonian Monte Carlo. *arXiv*. \doi{10.48550/arXiv.1604.00695}
#'
#' Betancourt, M. (2018). A conceptual introduction to Hamiltonian Monte Carlo.
#' *arXiv*. \doi{10.48550/arXiv.1701.02434}
#'
#' Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., &
#' `r "B\u00fcrkner"`, P.-C. (2021). Rank-normalization, folding, and
#' localization: An improved R-hat for assessing convergence of MCMC (with
#' discussion). *Bayesian Analysis, 16*(2), 667-718. \doi{10.1214/20-BA1221}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, seed = 1)
#' diagnosis <- best_diagnose(fit)
#' diagnosis
#' autoplot(diagnosis)
#' autoplot(diagnosis, type = "trace")
#' }
best_diagnose <- function(fit, ...) {
  check_fit(fit)
  rlang::check_dots_empty()
  draws <- fit$draws
  skip <- c(".chain", ".iteration", ".draw", "lprior", "log_lik")
  variables <- setdiff(names(draws), skip)
  varies <- vapply(variables, function(v) {
    stats::sd(draws[[v]]) > 0
  }, logical(1))
  exact <- is_exact(fit)
  parameters <- quiet_capped_ess(posterior::summarise_draws(
    posterior::subset_draws(draws, variable = variables[varies %in% TRUE]),
    "rhat", "ess_bulk", "ess_tail",
    mcse = posterior::mcse_mean,
    sd = stats::sd
  ))
  parameters <- tibble::as_tibble(parameters)
  parameters$mcse_share <- parameters$mcse / parameters$sd
  failed <- parameters$rhat >= defaults$rhat_max |
    parameters$ess_bulk < defaults$ess_min |
    parameters$ess_tail < defaults$ess_min
  parameters$status <- ifelse(failed %in% FALSE, "ok", "warning")
  # A parameter that never moved, other than a nu fixed on purpose, means
  # chains that stayed where they started.
  frozen <- setdiff(variables[!varies %in% TRUE], "nu")
  if (length(frozen) > 0) {
    parameters <- dplyr::bind_rows(parameters, tibble::tibble(
      variable = frozen, ess_bulk = 0, ess_tail = 0, status = "warning"
    ))
  }
  parameters$sd <- NULL
  sampler <- sampler_rows(fit, parameters, exact)
  structure(
    list(
      parameters = parameters, sampler = sampler,
      healthy = all(sampler$status == "ok"), exact = exact, fit = fit
    ),
    class = "best2_diagnosis"
  )
}

# Fits whose draws come straight from the posterior, without a chain.
is_exact <- function(fit) {
  beta <- identical(fit$family, "binomial") &&
    identical(fit$priors$preset, "independent")
  beta || identical(fit$family, "survival")
}

sampler_rows <- function(fit, parameters, exact) {
  d <- fit$diagnostics
  total <- posterior::ndraws(fit$draws)
  row <- function(check, value, ok, detail) {
    tibble::tibble(
      check = check, value = value, status = if (ok) "ok" else "warning",
      detail = detail
    )
  }
  difference <- contrast_draws(fit, 1)$difference
  chains <- posterior::nchains(fit$draws)
  error <- interval_error(difference, chains)
  share <- max(error) / diff(posterior_interval(difference))
  precision <- row(
    "precision", share, share < 0.05,
    paste0(
      "With another seed the limits of the ", interval_label(),
      " would move by about ", format_limit(signif(max(error), 2)), ", ",
      format_percent(share), " of its width.",
      if (share >= 0.05 && took_many_draws(fit$sampler)) {
        " Quote it with fewer digits."
      } else if (share >= 0.05) {
        " Use best_sampler(\"precise\") before quoting its digits."
      }
    )
  )
  if (exact) {
    return(dplyr::bind_rows(
      row(
        "exact draws", total, TRUE,
        paste(
          "Drawn straight from the posterior, so there is no chain that could",
          "fail."
        )
      ),
      precision
    ))
  }
  worst <- parameters[which.max(parameters$rhat), ]
  smallest <- pmin(parameters$ess_bulk, parameters$ess_tail)
  least <- parameters[which.min(smallest), ]
  frozen <- is.na(parameters$rhat)
  rhat_ok <- !any(frozen) && worst$rhat < defaults$rhat_max
  ess_ok <- min(smallest) >= defaults$ess_min
  rows <- list(
    row(
      "chains agree", worst$rhat, rhat_ok,
      if (any(frozen)) {
        paste0(
          paste(parameters$variable[frozen], collapse = ", "), " never moved: ",
          "the chains stayed where they started."
        )
      } else {
        paste0(
          "Largest R-hat ", fixed_text(worst$rhat, 3), " (", worst$variable,
          "), limit ", defaults$rhat_max, ".",
          if (!rhat_ok) paste0(" ", refit_advice(fit, mark = ""), ".")
        )
      }
    ),
    row(
      "enough draws", min(smallest), ess_ok,
      paste0(
        "Smallest effective sample size ",
        count_text(round(min(smallest))), " of ",
        count_text(total), " draws (", least$variable, "), limit ",
        defaults$ess_min, ".",
        if (!ess_ok) paste0(" ", refit_advice(fit, mark = ""), ".")
      )
    )
  )
  divergences <- d$divergences %||% 0
  rows <- c(rows, list(row(
    "no divergences", divergences, divergences == 0,
    if (divergences == 0) {
      "The sampler followed every path to its end."
    } else {
      paste0(
        divergences, " of ", count_text(total), " steps diverged, ",
        "so a part of the posterior may be missing. ",
        refit_advice(fit, "divergences", mark = ""), "."
      )
    }
  )))
  depth <- d$max_treedepth %||% 0
  rows <- c(rows, list(row(
    "treedepth", depth, depth < 0.01 * total,
    if (depth < 0.01 * total) {
      "The steps were long enough."
    } else {
      paste0(
        depth, " steps were cut short at the largest treedepth. The answer is ",
        "not biased, but the chains move slowly: run longer."
      )
    }
  )))
  if (!is.null(d$bfmi)) {
    low <- min(d$bfmi)
    rows <- c(rows, list(row(
      "energy", low, low >= defaults$bfmi_min,
      paste0(
        "Smallest E-BFMI ", fixed_text(low, 2), ", limit ",
        defaults$bfmi_min, ".",
        if (low < defaults$bfmi_min) {
          paste(
            " The chains move slowly through the tails; check for extreme",
            "values and run longer."
          )
        }
      )
    )))
  }
  dplyr::bind_rows(c(rows, list(precision)))
}

# Monte Carlo error of the two limits of the interval, by taking as many draws
# as the chains are worth, again and again. The limits of an HDI move 1.4 to
# 2.5 times as much as the quantiles at the same places, because several
# intervals are almost equally narrow. Smoothing the search for the narrowest
# one (as in Liu, Gelman & Zheng, 2015) was tried on six shapes: it helped the
# symmetric ones and did harm to the skewed ones, so the plain HDI stays.
interval_error <- function(draws, chains, times = 100, mass = 0.95,
                           interval = interval_type()) {
  values <- matrix(draws, ncol = chains)
  worth <- min(
    posterior::ess_bulk(values), posterior::ess_tail(values), length(draws),
    na.rm = TRUE
  )
  size <- max(20, round(worth))
  limits <- with_package_seed(3, vapply(seq_len(times), function(i) {
    posterior_interval(sample(draws, size, TRUE), mass, interval)
  }, numeric(2)))
  apply(limits, 1, stats::sd)
}

# The larger error of the two limits of the first difference, in its units and
# as a share of the width of the interval. `NULL` when all the draws are equal.
limit_error <- function(fit, mass = 0.95, interval = interval_type()) {
  difference <- as.numeric(contrast_draws(fit, 1)$difference)
  width <- diff(posterior_interval(difference, mass, interval))
  if (!is.finite(width) || width <= 0) {
    return(NULL)
  }
  error <- max(interval_error(
    difference, posterior::nchains(fit$draws),
    mass = mass, interval = interval
  ))
  list(size = error, share = error / width)
}

#' @export
print.best2_diagnosis <- function(x, ...) {
  fit <- x$fit
  total <- posterior::ndraws(fit$draws)
  chains <- posterior::nchains(fit$draws)
  cat(if (x$healthy) {
    ui_good(ui_strong("The sampler did its job: these draws can be used."))
  } else {
    ui_warn(ui_strong("Look at the sampler before using these draws."))
  }, "\n", sep = "")
  cat(ui_muted(paste0(
    "  ", chains, " chains, ", count_text(total), " draws",
    if (!is.null(fit$diagnostics$seconds)) {
      paste0(", ", format(signif(fit$diagnostics$seconds, 2)), " s")
    }
  )), "\n\n", sep = "")
  marks <- ui_status(x$sampler$status)
  width <- getOption("width") - 12
  for (i in seq_len(nrow(x$sampler))) {
    row <- x$sampler[i, ]
    cat(marks[i], " ", ui_strong(row$check), "\n", sep = "")
    cat(
      ui_muted(paste0("          ", strwrap(row$detail, width = width))),
      sep = "\n"
    )
  }
  p <- x$parameters
  # All the bad ones, and otherwise the ones that people read.
  shown <- p[p$status == "warning" | seq_len(nrow(p)) <= 6, ]
  cat("\n")
  table <- data.frame(
    variable = shown$variable,
    `R-hat` = ifelse(is.na(shown$rhat), "none", fixed_text(shown$rhat, 3)),
    `bulk ESS` = count_text(round(shown$ess_bulk)),
    `tail ESS` = count_text(round(shown$ess_tail)),
    `MC error` = ifelse(is.na(shown$mcse_share), "",
      paste0(format(signif(100 * shown$mcse_share, 2)), "% of SD")
    ),
    check.names = FALSE
  )
  print(table, row.names = FALSE)
  if (nrow(p) > nrow(shown)) {
    cat(ui_muted(paste0(
      "  and ", nrow(p) - nrow(shown), " more without problems\n"
    )))
  }
  invisible(x)
}

#' Plot the chains of a fit
#'
#' * `"rank"` (default): the draws of all the chains are ranked together, and
#'   each panel counts where the ranks of one chain fall. Chains that sample the
#'   same posterior give flat bars inside the band. Vehtari et al. (2021)
#'   recommend it over trace plots, where problems hide in the ink.
#' * `"ecdf"`: the same ranks without bins: for each chain, the share of its
#'   draws up to each rank minus the share expected from chains that agree. The
#'   band holds the lines of all the chains, at every rank, in 95% of the cases
#'   where they agree (`r "S\u00e4ilynoja"` et al., 2022, sec. 3). The draws are
#'   first thinned to the number that the chains are worth, since the band is
#'   for independent draws (sec. 4.2).
#' * `"trace"`: the values of each chain in the order they were drawn. They
#'   should look like one fuzzy caterpillar.
#' * `"autocorrelation"`: how much a draw remembers of the one before. It should
#'   fall to zero in a few steps.
#' * `"ess"`: the effective sample size as draws accumulate. It should grow in a
#'   straight line; one that bends down says that more draws won't help.
#'
#' @param object A result of [best_diagnose()].
#' @param type `"rank"`, `"ecdf"`, `"trace"`, `"autocorrelation"` or `"ess"`.
#' @param variable Which parameter to draw. Default, the difference.
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @references
#' `r "S\u00e4ilynoja"`, T., `r "B\u00fcrkner"`, P.-C., & Vehtari, A. (2022).
#' Graphical test for discrete uniformity and its applications in
#' goodness-of-fit evaluation and multiple sample comparison. *Statistics and
#' Computing, 32*, 32. \doi{10.1007/s11222-022-10090-6}
#'
#' Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., &
#' `r "B\u00fcrkner"`, P.-C. (2021). Rank-normalization, folding, and
#' localization: An improved R-hat for assessing convergence of MCMC (with
#' discussion). *Bayesian Analysis, 16*(2), 667-718. \doi{10.1214/20-BA1221}
#' @family charts
#' @export
autoplot.best2_diagnosis <- function(object,
                                     type = c(
                                       "rank", "ecdf", "trace",
                                       "autocorrelation", "ess"
                                     ),
                                     variable = NULL,
                                     style = getOption("best2.style", "modern"),
                                     ...) {
  rlang::check_dots_empty()
  type <- rlang::arg_match(type)
  style <- resolve_style(style)
  fit <- object$fit
  known <- object$parameters$variable
  variable <- variable %||% variable_names(nrow(fit$arms))$difference[1]
  if (length(variable) != 1 || !variable %in% known) {
    best2_abort(
      "{.arg variable} must be one of {.val {known}}.",
      class = "best2_error_bad_argument"
    )
  }
  chains <- posterior::nchains(fit$draws)
  values <- matrix(as.numeric(fit$draws[[variable]]), ncol = chains)
  row <- object$parameters[object$parameters$variable == variable, ]
  verdict <- if (is.na(row$rhat)) {
    paste0(variable, " never moved")
  } else {
    paste0(
      if (row$rhat < defaults$rhat_max) {
        "The chains agree on "
      } else {
        "The chains disagree on "
      }, variable, ": R-hat ", fixed_text(row$rhat, 3)
    )
  }
  switch(type,
    rank = draw_ranks(values, verdict, style),
    ecdf = draw_rank_ecdf(values, verdict, style),
    trace = draw_trace(values, verdict, variable, style),
    autocorrelation = draw_memory(values, variable, style),
    ess = draw_ess(values, variable, style)
  )
}

draw_ranks <- function(values, verdict, style, bins = 20) {
  chains <- ncol(values)
  per_chain <- nrow(values)
  ranks <- matrix(rank(values, ties.method = "average"), ncol = chains)
  counts <- apply(ranks, 2, function(r) {
    tabulate(pmin(ceiling(r / length(values) * bins), bins), bins)
  })
  expected <- per_chain / bins
  # 99% of the bars of independent chains fall inside.
  band <- stats::qhyper(
    c(0.005, 0.995), length(values) / bins, length(values) * (1 - 1 / bins),
    per_chain
  )
  data <- tibble::tibble(
    chain = rep(paste("Chain", seq_len(chains)), each = bins),
    x = rep(seq_len(bins), chains), count = as.vector(counts)
  )
  data$out <- data$count < band[1] | data$count > band[2]
  ggplot2::ggplot(data, ggplot2::aes(.data$x, .data$count)) +
    ggplot2::annotate("rect",
      xmin = 0.5, xmax = bins + 0.5, ymin = band[1], ymax = band[2],
      fill = style$band
    ) +
    ggplot2::geom_col(
      fill = ifelse(data$out, style$reference, style$treatment), width = 0.9,
      alpha = 0.85
    ) +
    ggplot2::geom_hline(
      yintercept = expected, linetype = "22", color = style$muted
    ) +
    ggplot2::facet_wrap(ggplot2::vars(.data$chain)) +
    ggplot2::scale_x_continuous(breaks = NULL) +
    ggplot2::labs(
      title = verdict,
      subtitle = wrap_text(paste0(
        "Where the draws of each chain rank among all the draws, from lowest ",
        "to highest. Chains that agree give flat bars. Grey band: where 99% ",
        "of ",
        "the bars of independent draws fall; bars outside it change color. ",
        "Effective draws are fewer than draws, so a few outside are normal."
      )),
      x = "Rank, from low to high", y = "Draws",
      alt = paste0(verdict, ". Rank histograms of ", chains, " chains.")
    ) +
    theme_best(style)
}

# The ranks of each chain among all the draws, as the difference of their ECDF
# from the one of chains that agree. Under agreement the draws of one chain up
# to joint rank i are hypergeometric (Saeilynoja et al., 2022, eq. 25). The
# pointwise level is lowered until 95% of simulated sets of chains stay inside
# at every rank (sec. 3.2).
rank_ecdf <- function(values, points = 100, n_sims = 1000, level = 0.95) {
  chains <- ncol(values)
  worth <- min(posterior::ess_bulk(values), posterior::ess_tail(values))
  worth <- max(50, worth)
  step <- max(1, ceiling(length(values) / worth))
  values <- values[seq(1, nrow(values), by = step), , drop = FALSE]
  n <- nrow(values)
  at <- unique(round(seq(1, n * chains - 1, length.out = points)))
  counts <- function(chain) {
    vapply(seq_len(chains), function(k) {
      findInterval(at, which(chain == k))
    }, numeric(length(at)))
  }
  probability <- function(x) {
    p <- stats::phyper(x, n, n * (chains - 1), at)
    q <- stats::phyper(x - 1, n, n * (chains - 1), at, lower.tail = FALSE)
    min(2 * pmin(p, q))
  }
  owner <- rep(seq_len(chains), each = n)
  smallest <- with_package_seed(10, vapply(seq_len(n_sims), function(s) {
    probability(counts(sample(owner)))
  }, numeric(1)))
  gamma <- stats::quantile(smallest, 1 - level, names = FALSE, type = 1)
  observed <- counts(owner[order(as.vector(values))])
  expected <- at / (n * chains)
  lower <- stats::qhyper(gamma / 2, n, n * (chains - 1), at) / n - expected
  upper <- stats::qhyper(1 - gamma / 2, n, n * (chains - 1), at) / n - expected
  tibble::tibble(
    chain = factor(rep(seq_len(chains), each = length(at))),
    at = rep(expected, chains),
    difference = as.vector(observed) / n - rep(expected, chains),
    lower = rep(lower, chains), upper = rep(upper, chains),
    outside = .data$difference < .data$lower | .data$difference > .data$upper
  )
}

draw_rank_ecdf <- function(values, verdict, style) {
  data <- rank_ecdf(values)
  chains <- nlevels(data$chain)
  shades <- grDevices::colorRampPalette(
    c(style$treatment, style$reference)
  )(chains)
  out <- as.character(unique(data$chain[data$outside]))
  where <- if (length(out) == 0) {
    "Every chain stays inside the band."
  } else {
    paste0(
      "Outside the band: chain ", paste(out, collapse = ", "),
      ". A line above zero has too many low draws, and one below zero too ",
      "many high ones."
    )
  }
  ggplot2::ggplot(data, ggplot2::aes(.data$at, .data$difference)) +
    ggplot2::geom_ribbon(
      data = data[data$chain == "1", ],
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper), fill = style$band
    ) +
    ggplot2::geom_hline(yintercept = 0, linetype = "22", color = style$muted) +
    ggplot2::geom_line(ggplot2::aes(color = .data$chain), linewidth = 0.7) +
    ggplot2::scale_color_manual(values = shades, name = "Chain") +
    ggplot2::labs(
      title = verdict,
      subtitle = wrap_text(paste0(
        "Share of each chain's draws up to each rank among all the draws, ",
        "minus the share expected from chains that agree. Grey band: where ",
        "all the lines stay in 95% of the cases with agreement. ", where
      )),
      x = "Rank among all the draws, from low to high",
      y = "Difference in share",
      alt = paste0(
        verdict, ". Rank ECDF differences of ", chains, " chains. ", where
      )
    ) +
    theme_best(style) +
    ggplot2::theme(legend.position = "bottom", legend.justification = "left")
}

draw_trace <- function(values, verdict, variable, style) {
  chains <- ncol(values)
  step <- max(1, floor(nrow(values) / 1000))
  rows <- seq(1, nrow(values), by = step)
  data <- tibble::tibble(
    chain = factor(rep(seq_len(chains), each = length(rows))),
    iteration = rep(rows, chains), value = as.vector(values[rows, ])
  )
  shades <- grDevices::colorRampPalette(
    c(style$treatment, style$reference)
  )(chains)
  ggplot2::ggplot(
    data, ggplot2::aes(.data$iteration, .data$value, color = .data$chain)
  ) +
    ggplot2::geom_line(linewidth = 0.25, alpha = 0.75) +
    ggplot2::scale_color_manual(values = shades, name = "Chain") +
    ggplot2::guides(color = ggplot2::guide_legend(
      override.aes = list(linewidth = 1.2, alpha = 1)
    )) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = verdict,
      subtitle = wrap_text(paste0(
        "The draws of each chain in order. Chains that work look like one ",
        "fuzzy caterpillar; trends, steps or a chain on its own are a ",
        "problem."
      )),
      x = "Draw", y = variable,
      alt = paste0(verdict, ". Trace of ", chains, " chains.")
    ) +
    theme_best(style) +
    ggplot2::theme(legend.position = "bottom", legend.justification = "left")
}

draw_memory <- function(values, variable, style, lags = 25) {
  lags <- min(lags, nrow(values) - 1)
  each <- apply(values, 2, function(v) {
    stats::acf(v, lag.max = lags, plot = FALSE)$acf[, 1, 1]
  })
  data <- tibble::tibble(
    lag = rep(0:lags, ncol(values)), r = as.vector(each),
    chain = rep(seq_len(ncol(values)), each = lags + 1)
  )
  mean <- tibble::tibble(lag = 0:lags, r = rowMeans(each))
  gone <- which(abs(mean$r) < 0.1)[1] - 1
  title <- if (is.na(gone)) {
    paste0("The draws of ", variable, " remember more than ", lags, " steps")
  } else {
    paste0(
      "The draws of ", variable, " forget in ", gone,
      if (gone == 1) " step" else " steps"
    )
  }
  ggplot2::ggplot(data, ggplot2::aes(.data$lag, .data$r)) +
    ggplot2::geom_hline(yintercept = 0, color = style$muted) +
    ggplot2::geom_line(
      ggplot2::aes(group = .data$chain),
      color = style$muted, alpha = 0.5, linewidth = 0.4
    ) +
    ggplot2::geom_line(data = mean, color = style$treatment, linewidth = 1.1) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Correlation between draws that are some steps apart. Grey: each ",
        "chain. Blue: their mean. It should fall to zero in a few steps; the ",
        "slower it falls, the fewer independent draws there are."
      )),
      x = "Steps apart", y = "Correlation",
      alt = paste0(title, ".")
    ) +
    theme_best(style)
}

draw_ess <- function(values, variable, style, points = 15) {
  n <- nrow(values)
  at <- unique(round(seq(max(50, n / points), n, length.out = points)))
  at <- at[at <= n]
  data <- dplyr::bind_rows(lapply(at, function(k) {
    part <- values[seq_len(k), , drop = FALSE]
    tibble::tibble(
      draws = k * ncol(values), kind = c("bulk", "tail"),
      ess = c(posterior::ess_bulk(part), posterior::ess_tail(part))
    )
  }))
  last <- data[data$draws == max(data$draws), ]
  title <- paste0(
    "Effective sample size of ", variable, ": ",
    count_text(round(min(last$ess)))
  )
  ggplot2::ggplot(
    data, ggplot2::aes(.data$draws, .data$ess, color = .data$kind)
  ) +
    ggplot2::geom_hline(
      yintercept = defaults$ess_min, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_line(linewidth = 1) +
    ggplot2::geom_point(size = 1.8) +
    ggplot2::geom_text(
      data = last, ggplot2::aes(label = .data$kind), hjust = -0.2, size = 3.6
    ) +
    ggplot2::scale_color_manual(values = c(
      bulk = style$treatment, tail = style$reference
    ), guide = "none") +
    ggplot2::scale_x_continuous(
      labels = function(v) commas(v),
      expand = ggplot2::expansion(c(0.03, 0.1))
    ) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Independent draws that the chains are worth, as they grow: bulk for ",
        "the center, tail for the ends of the interval. Dashed: the minimum, ",
        defaults$ess_min, ". Both should grow in a straight line."
      )),
      x = "Draws", y = "Effective sample size",
      alt = paste0(title, ".")
    ) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Liu, Y., Gelman, A., & Zheng, T. (2015). Simulation-efficient shortest
# probability intervals. Statistics and Computing, 25(4), 809-819.
# https://doi.org/10.1007/s11222-015-9563-8
#
# Betancourt, M. (2016). Diagnosing suboptimal cotangent disintegrations in
# Hamiltonian Monte Carlo. arXiv. https://doi.org/10.48550/arXiv.1604.00695
#
# Saeilynoja, T., Buerkner, P.-C., & Vehtari, A. (2022). Graphical test for
# discrete uniformity and its applications in goodness-of-fit evaluation and
# multiple sample comparison. Statistics and Computing, 32, 32.
# https://doi.org/10.1007/s11222-022-10090-6
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Buerkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
