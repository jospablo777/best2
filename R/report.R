#' Write up a fit for a paper or a report
#'
#' Writes the paragraphs a reader needs to judge and repeat the analysis,
#' following the Bayesian analysis reporting guidelines (Kruschke, 2021): the
#' data and the question, the model, the priors and why they were chosen, the
#' software and sampler settings, convergence, the estimate with its interval,
#' the ROPE and the decision, and the sensitivity to the prior. The text states
#' facts and leaves the conclusion to the author.
#'
#' The warnings that [best_fit()] gave are part of the report (see
#' [best_notes()]).
#'
#' Pass the results of [best_decide()], [best_sensitivity()] and [best_check()]
#' to include them. Without a decision, the report gives the probability of
#' each ROPE zone and says that no decision rule was applied, since a reader
#' left without a stated rule tends to read the favourable tail (Lohse, 2022).
#'
#' @param fit An object returned by [best_fit()].
#' @param decision The result of [best_decide()] for `fit`, or `NULL`.
#' @param sensitivity The result of [best_sensitivity()] for `fit`, or `NULL`.
#' @param check The result of [best_check()] for `fit`, or `NULL`.
#' @param plan The plan from [best_plan()] the test followed, or `NULL`.
#'   With it, the report says when the plan was fixed (its time and hash),
#'   what it set in advance, whether the data reached the planned size, and
#'   the error rates of the plan from its simulations: the facts a reader
#'   needs to see that the analysis was not chosen after the data.
#' @param mass Probability mass of the reported intervals.
#' @returns A character vector of class `best2_report`, one named element per
#'   paragraph. It prints as wrapped paragraphs; `format()` gives the
#'   paragraphs as plain text, for example for [writeLines()].
#' @references
#' Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
#' Human Behaviour, 5*, 1282-1291. \doi{10.1038/s41562-021-01177-7}
#'
#' Lohse, K. (2022). In defense of hypothesis testing: A response to the
#' joint editorial from the International Society of Physiotherapy Journal
#' Editors on statistical inference through estimation. *Physical Therapy,
#' 102*, pzac118. \doi{10.1093/ptj/pzac118}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' best_report(fit, decision = best_decide(fit))
#' }
best_report <- function(fit, decision = NULL, sensitivity = NULL,
                        check = NULL, mass = 0.95, plan = NULL) {
  check_fit(fit)
  check_mass(mass)
  check_class(decision, "best2_decision", "best_decide")
  check_class(sensitivity, "best2_sensitivity", "best_sensitivity")
  check_class(check, "best2_check", "best_check")
  check_class(plan, "best2_plan", "best_plan")
  cited <- new.env()
  cite <- function(key) assign(key, TRUE, envir = cited)
  paragraphs <- c(
    data = report_data(fit, cite),
    plan = report_plan(fit, plan, cite),
    model = report_model(fit, cite),
    priors = paste0(
      if (fit$prior_only) "The fit sampled the prior alone, without the data. ",
      report_priors(fit, cite)
    ),
    computation = report_computation(fit, cite),
    results = report_results(fit, mass),
    decision = report_decision(fit, decision, cite),
    sensitivity = report_sensitivity(sensitivity, cite, fit),
    check = report_check(check),
    warnings = report_warnings(fit)
  )
  if (fit$prior_only) {
    drawn <- c("results", "decision")
    paragraphs[drawn] <- gsub("Posterior", "Prior", paragraphs[drawn])
  }
  paragraphs <- paragraphs[nzchar(paragraphs)]
  keys <- intersect(names(report_references), ls(cited))
  paragraphs <- c(
    paragraphs,
    references = paste(
      c("References:", sort(unname(report_references[keys]))),
      collapse = "\n"
    )
  )
  structure(paragraphs, class = "best2_report")
}

check_class <- function(x, class, maker, call = rlang::caller_env()) {
  if (!is.null(x) && !inherits(x, class)) {
    arg <- rlang::caller_arg(x)
    best2_abort(
      "{.arg {arg}} must be the result of {.fn {maker}}, not
       {.obj_type_friendly {x}}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

#' @export
format.best2_report <- function(x, width = getOption("width"), ...) {
  vapply(unclass(x), function(p) {
    lines <- strsplit(p, "\n", fixed = TRUE)[[1]]
    paste(unlist(lapply(lines, function(l) {
      strwrap(l, width = width, exdent = if (startsWith(l, "- ")) 2 else 0)
    })), collapse = "\n")
  }, character(1))
}

#' @export
print.best2_report <- function(x, ...) {
  cat(format(x, ...), sep = "\n\n")
  cat("\n")
  invisible(x)
}

# Paragraphs -------------------------------------------------------------------

report_data <- function(fit, cite) {
  arms <- fit$arms
  outcome <- fit$names$outcome
  if (identical(fit$family, "survival")) {
    horizon <- format(signif(fit$horizon, 4))
    counts <- paste0(
      arms$name, " (", commas(arms$events),
      " events in ", commas(arms$n), " units, ",
      commas(arms$censored),
      " censored before ", horizon, ")"
    )
    return(paste0(
      "The analysis estimated the difference in the restricted mean of ",
      outcome, ", the mean time without the event up to ", horizon,
      ", between ", paste(counts[-1], collapse = ", "),
      " and the reference ", counts[1], "."
    ))
  }
  if (identical(fit$family, "binomial")) {
    counts <- paste0(
      arms$name, " (", commas(arms$successes), " of ", commas(arms$n), ")"
    )
    return(paste0(
      "The analysis estimated the difference in the rate of ", outcome,
      " between ", paste(counts[-1], collapse = ", "), " and the reference ",
      counts[1], ". Differences are proportions: ", 0.01, " is one percentage ",
      "point."
    ))
  }
  if (identical(fit$family, "count")) {
    per <- if (is.null(fit$names$exposure)) {
      "per unit"
    } else {
      paste("per unit of", fit$names$exposure)
    }
    counts <- paste0(
      arms$name, " (", commas(arms$events), " events in ", commas(arms$n),
      " rows)"
    )
    return(paste0(
      "The analysis estimated the difference in the mean count of ",
      outcome, " ", per, " between ", paste(counts[-1], collapse = ", "),
      " and the reference ", counts[1], "."
    ))
  }
  rows <- function(k) {
    paste0(arms$name[k], " (", count_text(arms$n[k]), " rows)")
  }
  what <- center_name(fit)
  text <- if (is_paired(fit)) {
    cite("imbens_rubin")
    paste0(
      "The analysis estimated the ", what, " of the differences in ", outcome,
      " between ", fit$pair$treatment, " and ", fit$pair$reference,
      " within ", count_text(arms$n), " pairs (", fit$pair$column,
      "; Imbens & Rubin, 2015, ch. 10)",
      if (fit$pair$dropped > 0) {
        paste0("; ", fit$pair$dropped, " incomplete pairs were left out")
      }, "."
    )
  } else if (nrow(arms) == 1) {
    paste0(
      "The analysis estimated the difference between the ", what, " of ",
      outcome, " (", count_text(arms$n), " rows) and the value ",
      format(arms$reference_value), "."
    )
  } else if (nrow(arms) == 2) {
    paste0(
      "The analysis estimated the difference in the ", what, " of ", outcome,
      " between ", rows(2), " and ", rows(1), "."
    )
  } else {
    paste0(
      "The analysis estimated the difference in the ", what, " of ", outcome,
      " between each of ", nrow(arms) - 1, " arms and the reference arm ",
      rows(1), ": ", paste(vapply(2:nrow(arms), rows, ""), collapse = ", "),
      "."
    )
  }
  covariates <- fit$names$covariates
  if (length(covariates) > 0) {
    cite("lin")
    two_stage <- identical(fit$covariates$method, "two_stage")
    text <- paste0(
      text, " The estimate is adjusted for ",
      paste(covariates, collapse = ", "),
      if (isTRUE(fit$covariates$common)) {
        paste0(
          ", with one set of slopes shared by the arms, because an arm had ",
          "fewer than ", defaults$rows_per_covariate, " rows per covariate, ",
          "and the covariates centred at their pooled mean"
        )
      } else {
        paste0(
          ", with a separate slope in each arm and the covariates centred at",
          " their pooled mean (Lin, 2013)"
        )
      },
      if (two_stage) {
        "; the slopes were estimated by least squares before sampling"
      } else {
        ""
      },
      "."
    )
  }
  text
}

report_model <- function(fit, cite) {
  if (identical(fit$family, "survival")) {
    cite("royston_parmar")
    return(paste0(
      "The survival curve of each arm was estimated without assuming a ",
      "shape, from the share of the units at risk that had the event at ",
      "each event time, with units still waiting at the end of their ",
      "follow-up treated as censored. The restricted mean survival time, ",
      "the area under each arm's survival curve up to the horizon, and its ",
      "difference between arms are the quantities of interest (Royston & ",
      "Parmar, 2013); survival at the horizon is reported with them."
    ))
  }
  if (identical(fit$family, "count")) {
    cite("gronau")
    text <- paste(
      "The counts of each arm were modelled as negative binomial, with the",
      "arm's own rate and dispersion, so the counts may vary more than a",
      "Poisson model allows. The log rate of each arm is the mean log rate",
      "of the arms plus its log rate ratio against the reference, the",
      "structure Gronau et al. (2021) give the log odds of conversions. The",
      "difference in mean counts is the quantity of interest; the rate",
      "ratio is reported with it."
    )
    if (any(fit$variance_ratio > 1.1)) {
      cite("muller")
      text <- paste0(
        text, " Where the counts vary more than this model allows, the ",
        "intervals use the observed variance (M\u00fcller, 2013)."
      )
    }
    return(text)
  }
  if (identical(fit$family, "lognormal")) {
    return(paste(
      "The log of the outcome was modelled as normal in each arm, with its",
      "own center and scale; the mean of each arm, exp(mu + sigma^2 / 2), and",
      "the difference in means, in outcome units, are the quantities of",
      "interest. The ratio of medians, exp of the difference of the log",
      "centers, is reported with them."
    ))
  }
  if (identical(fit$family, "hurdle")) {
    cite("gronau")
    return(paste(
      "The outcome was modelled in two parts: the share of rows above zero,",
      "with the logistic model of Gronau et al. (2021), and the positive",
      "values, with a normal model on their log. The mean of each arm is",
      "the share above zero times the mean of the positive values; the",
      "difference in these means per row is the quantity of interest."
    ))
  }
  if (identical(fit$family, "binomial")) {
    if (!is.null(fit$matched)) {
      cite("gelman_bda")
      return(paste0(
        "Every arm was measured on the same ", commas(fit$matched$units),
        " units (", fit$matched$column, "), so the 0/1 values of a unit ",
        "form one pattern and the counts of the patterns are multinomial. ",
        "A Dirichlet prior on the patterns gives exact draws from the ",
        "posterior (Gelman et al., 2013, sec. 3.4), and the rate of each arm ",
        "is the sum of the patterns in which it has a 1, so the difference ",
        "keeps the pairing of the units."
      ))
    }
    if (fit$priors$preset == "independent") {
      return(paste(
        "The conversions of each arm were modelled as binomial with an",
        "independent rate; the draws come from the exact Beta posteriors."
      ))
    }
    cite("gronau")
    return(paste(
      "The conversions of each arm were modelled as binomial. The log odds",
      "of each arm are the mean log odds of the arms plus its log odds ratio",
      "against the reference, which makes the rates dependent a priori",
      "(Gronau et al., 2021). The difference in rates is the quantity of",
      "interest."
    ))
  }
  one_group <- nrow(fit$arms) == 1
  if (means_only(fit)) {
    cite("lin")
    return(paste0(
      if (one_group) "The mean was " else "The means of the arms were ",
      "compared with a normal model, with ",
      if (one_group) "its" else "each arm's", " own scale. The model is used ",
      "for the means and not for the single values: its estimate is the ",
      "sample mean and its uncertainty the standard error of the mean, which ",
      "in large samples holds for any distribution of the outcome (Lin, ",
      "2013)."
    ))
  }
  cite("kruschke2013")
  gaussian <- fit$priors$nu$dist == "fixed" && is.infinite(fit$priors$nu$value)
  text <- if (gaussian && one_group) {
    paste(
      "The values were described by a normal distribution with a center and",
      "a scale."
    )
  } else if (gaussian) {
    paste(
      "Each arm was described by a normal distribution with its own center",
      "and scale."
    )
  } else if (one_group) {
    paste(
      "The values were described by a t distribution with a center, a scale",
      "and a normality parameter nu, so heavy tails and outliers do not",
      "distort the center (Kruschke, 2013)."
    )
  } else {
    paste(
      "Each arm was described by a t distribution with its own center and",
      "scale; the arms share the normality parameter nu, so heavy tails and",
      "outliers do not distort the centers (Kruschke, 2013)."
    )
  }
  text <- paste(
    text,
    if (is_paired(fit)) {
      paste(
        "The center of the differences is the quantity of interest; the scale",
        "and nu are ancillary."
      )
    } else if (nrow(fit$arms) == 1) {
      paste(
        "The difference between the center and the comparison value is the",
        "quantity of interest; the scale and nu are ancillary."
      )
    } else {
      paste(
        "The difference in centers is the quantity of interest; the scales",
        "and nu are ancillary."
      )
    }
  )
  if (!is.null(fit$stretch)) {
    cite("muller")
    # Below the limit of the message of best_fit() the spread hardly changes,
    # and the values need not be skewed.
    wide <- max(fit$stretch) > defaults$stretch_told
    text <- paste0(
      text, if (wide) {
        paste(
          " The values are skewed, which makes this model too sure about",
          "the centers, so "
        )
      },
      if (is.null(fit$priors$effect)) {
        paste0(
          if (wide) "their posterior" else " The posterior of the centers",
          " was given the sandwich covariance of the estimates",
          if (!wide) ", which holds for skewed values too",
          " (M\u00fcller, 2013); "
        )
      } else {
        paste0(
          if (wide) "they have" else " The centers have",
          " an additional normal error, which gives the data the sandwich ",
          "covariance of the estimates",
          if (!wide) " and holds for skewed values too",
          " (M\u00fcller, 2013); without the prior on the effect, "
        )
      },
      if (length(fit$stretch) == 1) {
        paste0(
          "the spread of the difference is ", fixed_text(fit$stretch, 2),
          " times that of the t model alone."
        )
      } else {
        paste0(
          "the spread of the differences is up to ",
          fixed_text(max(fit$stretch), 2),
          " times that of the t model alone."
        )
      }
    )
  }
  methods <- unique(fit$compression)
  n_rows <- sum(fit$arms$n)
  n_points <- nrow(fit$points)
  if (any(methods != "rows")) {
    text <- paste0(
      text, " The likelihood used ", count_text(n_points),
      " weighted points in place of ", count_text(n_rows),
      " rows: ",
      if ("bins" %in% methods) {
        paste(
          "values that repeat are exact, and the values in each bin enter",
          "through a second-order expansion around the bin mean. The",
          "package's compression study compares such fits with fits on every",
          "row."
        )
      } else {
        paste(
          "each distinct value enters once with its count, so the likelihood",
          "is exact."
        )
      }
    )
  }
  paste(
    text,
    "The model is written out in vignette(\"model\", package = \"best2\")."
  )
}

# Lognormal fits, and the values above zero of hurdle fits: the model is normal
# on the scale of the logs, and so are its priors.
report_log_priors <- function(fit, cite) {
  priors <- fit$priors
  hurdle <- identical(fit$family, "hurdle")
  center <- signif(fit$scaling$center, 3)
  scale <- signif(fit$scaling$scale, 3)
  values <- if (hurdle) "values above zero" else "data"
  scaled <- paste0(
    "scaled to the logs of the ", values, " (mean ", center, ", SD ", scale, ")"
  )
  text <- if (priors$preset == "classic") {
    cite("kruschke2013")
    paste0(
      "The priors were the broad priors of Kruschke (2013), ", scaled,
      ": each mean of the logs Normal(", center, list_mark(),
      signif(1000 * scale, 3),
      ") and each SD of the logs uniform from ", signif(scale / 1000, 3),
      " to ", signif(1000 * scale, 3), "."
    )
  } else {
    effect <- fit_effect_prior(fit)
    limits <- exp(prior_quantile(effect, c(0.025, 0.975)))
    chosen <- !is.null(priors$effect)
    paste0(
      "The priors were ", if (!chosen) "weakly informative and ", scaled,
      ": the mean of the logs in the reference Normal(", center, list_mark(),
      scale,
      "), the difference in the means of the logs ", format(effect),
      if (chosen) ", chosen by the analyst", ", and each SD of the logs ",
      "half-normal with SD ",
      signif(defaults$sigma_scale * fit$scaling$scale, 3),
      if (length(fit$names$covariates) > 0) {
        paste(
          ", with each slope Normal(0, 1) in SDs of the logs per SD of the",
          "covariate"
        )
      },
      "; 95% of the prior ratios of medians lie between ",
      signif(limits[1], 2), " and ", signif(limits[2], 2), "."
    )
  }
  if (!hurdle) {
    return(text)
  }
  # The share above zero is a conversion, with the priors of that model.
  rate <- report_priors(fit$parts$rate, cite)
  paste0(
    "For the share of values above zero, t", substring(rate, 2), " ", text
  )
}

report_priors <- function(fit, cite) {
  priors <- fit$priors
  if (identical(fit$family, "survival")) {
    cite("hjort")
    return(paste0(
      "Each arm's survival curve had a beta process prior (Hjort, 1990) ",
      "centred at the pooled curve of all arms and worth half a unit."
    ))
  }
  if (identical(fit$family, "count")) {
    cite("simpson2017")
    effect <- fit_effect_prior(fit)
    limits <- exp(prior_quantile(effect, c(0.025, 0.975)))
    pooled <- sum(fit$arms$events) / sum(fit$arms$exposure)
    center <- priors$center %||% prior_normal(log(pooled), 2)
    return(paste0(
      "The mean log rate had prior ", format(center),
      if (is.null(priors$center)) " (centred at the pooled rate)" else "",
      ", each log rate ratio ", format(effect),
      if (!is.null(priors$effect)) ", chosen by the analyst",
      "; 95% of the prior rate ratios lie between ", signif(limits[1], 2),
      " and ",
      signif(limits[2], 2), ". Each dispersion had the inverse gamma ",
      "prior (", 0.4, list_mark(), 0.3, "), close to the penalized ",
      "complexity prior of ",
      "Simpson et al. (2017)."
    ))
  }
  if (identical(fit$family, "binomial")) {
    if (!is.null(fit$matched)) {
      return(paste(
        "Each pattern had a prior weight of 2^-(K - 1) for K arms, two units",
        "in all, so the rate of each arm had a uniform Beta(1, 1) prior."
      ))
    }
    if (priors$preset == "independent") {
      return("Each rate had a uniform Beta(1, 1) prior.")
    }
    center <- binomial_center(fit$arms, priors)
    effect <- fit_effect_prior(fit)
    limits <- exp(prior_quantile(effect, c(0.025, 0.975)))
    return(paste0(
      "The mean log odds had prior ", format(center),
      if (is.null(priors$center)) " (centred at the pooled rate)",
      " and each log odds ratio ", format(effect),
      if (is.null(priors$effect)) {
        ", the default of Gronau et al. (2021, p. 7)"
      } else {
        ", chosen by the analyst"
      }, "; 95% of the prior odds ratios lie between ",
      signif(limits[1], 2), " and ", signif(limits[2], 2), "."
    ))
  }
  if ((fit$family %||% "student") %in% c("lognormal", "hurdle")) {
    return(report_log_priors(fit, cite))
  }
  center <- signif(fit$scaling$center, 3)
  scale <- signif(fit$scaling$scale, 3)
  nu <- if (priors$nu$dist == "fixed") {
    paste0("nu was fixed at ", format(priors$nu$value))
  } else {
    paste0("nu followed ", format(priors$nu))
  }
  if (priors$preset == "classic") {
    cite("kruschke2013")
    return(paste0(
      "The priors were the broad priors of Kruschke (2013), scaled to the ",
      "data (mean ", center, ", SD ", scale, "): each center Normal(",
      center, list_mark(), signif(1000 * scale, 3),
      "), each scale uniform from ",
      signif(scale / 1000, 3), " to ", signif(1000 * scale, 3), ", and ", nu,
      ". They are nearly flat over any plausible value, so the data ",
      "determine the estimates."
    ))
  }
  effect <- fit_effect_prior(fit)
  effect_text <- format(effect)
  what <- if (means_only(fit)) "mean" else "center"
  first <- if (is_paired(fit)) {
    paste0("the ", what, " of the differences ", effect_text)
  } else if (nrow(fit$arms) == 1) {
    paste0(
      "the ", what, " minus the comparison value ", effect_text
    )
  } else {
    paste0(
      "the reference ", what, " Normal(", center, list_mark(), scale, "), the ",
      "difference in ", what, "s ", effect_text
    )
  }
  chosen <- !is.null(priors$effect)
  paste0(
    if (chosen) {
      "The priors were scaled to the data (mean "
    } else {
      "The priors were weakly informative and scaled to the data (mean "
    },
    center, ", SD ", scale, "): ", first, ", ",
    if (nrow(fit$arms) == 1) "the scale" else "each scale",
    " half-normal with SD ",
    signif(defaults$sigma_scale * fit$scaling$scale, 3),
    if (!means_only(fit)) paste0(", ", nu),
    if (length(fit$names$covariates) > 0) {
      paste(
        ", and each slope Normal(0, 1) in SDs of the outcome per SD of the",
        "covariate"
      )
    } else {
      ""
    },
    if (chosen) {
      paste0(
        ". The prior on the difference was chosen by the analyst; ",
        sub("^Difference: 95%", "95%", describe_effect(
          priors, fit$scaling$scale, identity,
          per_arm = nrow(fit$arms) > 1
        ))
      )
    } else {
      paste0(
        ". They are nearly flat over plausible effects and give little ",
        "weight to effects beyond five times the spread of the data."
      )
    }
  )
}

report_computation <- function(fit, cite) {
  v <- fit$version
  s <- fit$sampler
  d <- fit$diagnostics
  table <- d$table
  draws <- s$chains * (s$iter - s$warmup)
  independent <- identical(fit$family, "binomial") &&
    identical(fit$priors$preset, "independent")
  exact <- identical(fit$family, "survival") || independent
  if (exact) {
    return(paste0(
      "The ", count_text(draws), " draws are exact draws from ",
      "the posterior, which has a closed form, so no sampler was run ",
      "(best2 ", v$best2, " in R ", v$r, ", seed ", fit$seed, ")."
    ))
  }
  cite("vehtari")
  text <- paste0(
    "Draws came from Stan ", v$stan, " through rstan ", v$rstan, " in R ",
    v$r, ", with best2 ", v$best2, ": ", s$chains, " chains of ",
    count_text(s$iter - s$warmup), " draws after ",
    count_text(s$warmup), " warm-up iterations (",
    count_text(draws), " draws in all), adapt_delta ",
    d$adapt_delta %||% s$adapt_delta, ", seed ", fit$seed, ". "
  )
  if (isTRUE(d$converged)) {
    text <- paste0(
      text, "Every parameter had R-hat at most ",
      fixed_text(max(table$rhat), 3),
      " and bulk and tail effective sample sizes of at least ",
      count_text(round(min(table$ess_bulk, table$ess_tail))),
      ", within the limits of R-hat below ", defaults$rhat_max,
      " and ", defaults$ess_min, " (Vehtari et al., 2021)."
    )
  } else {
    text <- paste0(
      text, "The sampler did not converge for ",
      paste(d$failed$variable, collapse = ", "),
      " (limits: R-hat below ", defaults$rhat_max, ", effective sample size ",
      "at least ", defaults$ess_min, "; Vehtari et al., 2021), so the ",
      "estimates below are not reliable."
    )
  }
  divergences <- d$divergences %||% 0
  paste0(
    text, " ",
    if (divergences == 0) {
      "There were no divergent transitions."
    } else {
      paste0("There were ", divergences, " divergent transitions.")
    }
  )
}

report_results <- function(fit, mass) {
  percent <- format_level(mass)
  effects <- best_effects(fit, mass = mass, metrics = "difference")
  units <- paste0(" (in units of ", fit$names$outcome, ")")
  lines <- vapply(seq_len(nrow(fit$contrasts)), function(k) {
    difference <- contrast_draws(fit, k)$difference
    is_row <- effects$metric == "difference" &
      effects$contrast == contrast_labels(fit)[k]
    row <- effects[is_row, ]
    digits <- choose_digits(difference, c(row$lower, row$upper))
    text <- paste0(
      contrast_report_label(fit, k), ": median ",
      format_number(row$median, digits), " ", brackets(
        format_number(row$lower, digits), format_number(row$upper, digits)
      ), "."
    )
    if (!is.null(fit$unadjusted)) {
      u <- fit$unadjusted[[k]]
      limits <- posterior_interval(u, mass)
      text <- paste0(
        text, " Without the covariates: median ",
        format_number(stats::median(u), digits), " ", brackets(
          format_number(limits[1], digits), format_number(limits[2], digits)
        ), "."
      )
    }
    text
  }, character(1))
  if (length(lines) == 1) {
    paste0(
      "Posterior median and ", percent, " ", interval_label(long = TRUE),
      " of the difference", units, ", ", lines
    )
  } else {
    paste0(
      "Posterior median and ", percent, " ", interval_label(long = TRUE),
      " of each difference", units, ":\n",
      paste0("- ", lines, collapse = "\n")
    )
  }
}

contrast_report_label <- function(fit, k) {
  if (nrow(fit$arms) == 1 && !is_paired(fit)) {
    paste(fit$arms$name, "-", format(fit$arms$reference_value))
  } else {
    contrast_labels(fit)[k]
  }
}

report_decision <- function(fit, decision, cite) {
  rope <- if (is.null(decision)) {
    fit$rope
  } else {
    c(decision$rope_lower[1], decision$rope_upper[1])
  }
  if (is.null(rope)) {
    return(paste(
      "No region of practical equivalence (ROPE) was set, so no decision",
      "is reported."
    ))
  }
  rope_text <- paste0(
    "The region of practical equivalence (ROPE) was ",
    brackets(format_limit(rope[1]), format_limit(rope[2])), " in units of ",
    fit$names$outcome, ", given to the analysis as the smallest difference ",
    "that matters."
  )
  if (is.null(decision)) {
    best2_inform(
      c(
        "No decision rule was applied; the report gives the zone
         probabilities only.",
        "i" = "Run {.fn best_decide} first?"
      ),
      class = "best2_message_no_decision"
    )
    probabilities <- vapply(seq_len(nrow(fit$contrasts)), function(k) {
      d <- contrast_draws(fit, k)$difference
      paste0(
        contrast_report_label(fit, k), ": below ",
        format_percent(mean(d < rope[1])), ", inside ",
        format_percent(mean(d >= rope[1] & d <= rope[2])), ", above ",
        format_percent(mean(d > rope[2]))
      )
    }, character(1))
    return(paste0(
      rope_text, " Posterior probability of the difference falling below, ",
      "inside and above the ROPE: ", paste(probabilities, collapse = "; "),
      ". No decision rule was applied."
    ))
  }
  rule <- decision$rule[1]
  threshold <- unique(
    attr(decision, "threshold") %||% defaults$decision_threshold
  )
  rule_text <- if (rule == "rope" && length(threshold) == 1) {
    paste0(
      "The decision rule picks the zone that holds more than ",
      format_level(threshold), " of the posterior."
    )
  } else if (rule == "rope") {
    paste0(
      "The decision rule picks a difference when more than ",
      format_level(threshold[1]), " of the posterior lies on one side of the ",
      "ROPE, and equivalence when more than ", format_level(threshold[2]),
      " lies inside it."
    )
  } else {
    cite("kruschke2018")
    paste0(
      "The decision rule compares the ",
      format_level(attr(decision, "mass") %||% 0.95),
      " highest density interval with the ROPE (Kruschke, 2018)."
    )
  }
  statements <- paste(decision$statement, collapse = " ")
  loss <- paste0(
    "The expected loss, the average amount by which a choice falls short ",
    "of the better arm, was ",
    paste(vapply(seq_len(nrow(decision)), function(k) {
      paste0(
        format_number(decision$loss_treatment[k], 2), " for adopting ",
        fit$contrasts$treatment[k], " and ",
        format_number(decision$loss_reference[k], 2), " for keeping ",
        fit$contrasts$reference[k]
      )
    }, character(1)), collapse = "; "),
    "."
  )
  if (nrow(fit$arms) == 1 && !is_paired(fit)) {
    loss <- ""
  }
  value <- if ("action" %in% names(decision)) {
    paste0(
      "With a cost of ", format_number(attr(decision, "cost"), 2),
      " per row, the action with the larger expected value was ",
      paste(ifelse(decision$action == "act", "to adopt", "not to adopt"),
        fit$contrasts$treatment,
        collapse = " and "
      ), "."
    )
  }
  floor <- if (!is.null(attr(decision, "bias"))) {
    paste0(
      "The uncertainty of the decision includes a bias that more rows don't ",
      "remove, with a 95% interval of \u00b1",
      format_number(attr(decision, "bias"), 2), "."
    )
  }
  paste(c(rope_text, rule_text, statements, loss, value, floor), collapse = " ")
}

report_sensitivity <- function(sensitivity, cite, fit) {
  if (is.null(sensitivity)) {
    return(paste(
      "Sensitivity to the prior was not assessed (see",
      "best_sensitivity())."
    ))
  }
  if (identical(attr(sensitivity, "method"), "powerscale")) {
    cite("kallioinen")
    flagged <- sensitivity$variable[sensitivity$prior >= 0.05]
    return(paste0(
      "Power-scaling the prior and the likelihood (Kallioinen et al., 2024) ",
      "gave a prior sensitivity of at most ",
      fixed_text(max(sensitivity$prior), 3), " and a likelihood ",
      "sensitivity of at least ", fixed_text(min(sensitivity$likelihood), 3),
      if (length(flagged) == 0) {
        "; the data dominate the prior for every parameter."
      } else {
        paste0(
          "; the prior matters for ",
          paste(parameter_text(fit, flagged), collapse = ", "),
          if (is.null(fit$priors$effect)) {
            paste0(" (", diagnosis_text(sensitivity), ")")
          },
          "."
        )
      }
    ))
  }
  rows <- vapply(seq_len(nrow(sensitivity)), function(i) {
    r <- sensitivity[i, ]
    paste0(
      r$prior, ": median ", number_text(r$median), " ",
      brackets(number_text(r$lower), number_text(r$upper)),
      if (is.na(r$p_inside)) {
        ""
      } else {
        paste0(", ", format_percent(r$p_inside), " inside the ROPE")
      },
      if (isTRUE(r$converged)) "" else " (did not converge)"
    )
  }, character(1))
  paste0(
    "The analysis was repeated under other priors; the difference was:\n",
    paste0("- ", rows, collapse = "\n")
  )
}

# What best_fit() warned about, so the reader of the report knows it too.
report_warnings <- function(fit) {
  notes <- fit$notes
  notes <- notes[notes$type == "warning", ]
  if (is.null(notes) || nrow(notes) == 0) {
    return("")
  }
  # Without the advice, which is for whoever runs the analysis.
  said <- vapply(strsplit(notes$message, "\n", fixed = TRUE), function(lines) {
    lines <- lines[!grepl("^(\u2139|i) ", lines)]
    paste(sub("^(\u2716|x) ", "", lines), collapse = " ")
  }, character(1))
  paste0(
    "best_fit() gave ", if (length(said) == 1) "a warning" else "warnings",
    " about these data:\n", paste0("- ", said, collapse = "\n")
  )
}

report_check <- function(check) {
  if (is.null(check)) {
    return("")
  }
  ran <- check[check$status != "skipped", ]
  # What only the analyst can confirm is part of the report too.
  listed <- c(warning = "Flagged", confirm = "To confirm")
  found <- lapply(names(listed), function(status) {
    details <- ran$detail[ran$status == status]
    if (length(details) > 0) {
      c(paste0(listed[[status]], ":"), paste0("- ", details))
    }
  })
  paste(c(
    paste0(
      "Model checks (best_check()): ", sum(ran$status == "ok"), " of ",
      nrow(ran), " passed."
    ),
    unlist(found)
  ), collapse = "\n")
}

report_plan <- function(fit, plan, cite) {
  if (is.null(plan)) {
    return("")
  }
  rule <- plan$rule
  looks <- if (nrow(rule) == 1) {
    paste0(
      "one analysis at the end, deciding at a posterior probability above ",
      format(rule$threshold)
    )
  } else if (identical(attr(plan$looks, "type"), "bayes_factor")) {
    cite("schultzberg2026")
    paste0(
      "looks at any time, stopping when the Bayes factor against the ROPE ",
      "limit passed ", format(rule$bayes_factor[1]),
      " (Schultzberg & Fr\u00e5nberg, 2026)"
    )
  } else {
    cite("lan_demets")
    paste0(
      nrow(rule), " looks with ", looks_name(attr(plan$looks, "type")),
      " at alpha ", attr(plan$looks, "alpha"), " (Lan & DeMets, 1983)"
    )
  }
  reached <- min(fit$arms$n)
  size <- if (reached >= plan$n) {
    paste0(
      "The data reached the planned ", count_text(plan$n),
      " rows per arm."
    )
  } else {
    paste0(
      "The data hold ", count_text(reached), " rows in the ",
      "smaller arm of the planned ", count_text(plan$n), "."
    )
  }
  operating <- plan$operating
  rates <- if (!is.null(operating)) {
    limit <- if (plan$better == "higher") plan$rope[2] else plan$rope[1]
    near <- function(x) operating[abs(operating$difference - x) < 1e-12, ]
    one <- function(p) paste0(fixed_text(100 * p, 1), "%")
    paste0(
      " In 20,000 simulated tests under the plan, a true difference on the ",
      "ROPE limit was shipped in ", one(near(limit)$ship), " of tests, and ",
      "one of twice the limit in ", one(near(2 * limit)$ship), "."
    )
  } else {
    ""
  }
  paste0(
    "The analysis followed a plan fixed on ", plan$created, " (plan ",
    substr(plan$hash, 1, 8), "): a region of practical equivalence from ",
    format_limit(plan$rope[1]), " to ", format_limit(plan$rope[2]),
    if (!is.null(plan$origin)) paste0(" (", plan$origin, ")"), ", ",
    count_text(plan$n), " rows per arm, and ", looks,
    if (!is.null(plan$cap)) ", with the outcome capped as planned", ". ",
    size, rates
  )
}

report_references <- c(
  hjort = paste0(
    "Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta ",
    "processes in models for life history data. The Annals of Statistics, ",
    "18(3), 1259-1294. https://doi.org/10.1214/aos/1176347749"
  ),
  imbens_rubin = paste0(
    "Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics, ",
    "social, and biomedical sciences. Cambridge University Press. ",
    "https://doi.org/10.1017/CBO9781139025751"
  ),
  muller = paste0(
    "M\u00fcller, U. K. (2013). Risk of Bayesian inference in misspecified ",
    "models, and the sandwich covariance matrix. Econometrica, 81(5), ",
    "1805-1849. https://doi.org/10.3982/ECTA9097"
  ),
  royston_parmar = paste0(
    "Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: ",
    "An alternative to the hazard ratio for the design and analysis of ",
    "randomized trials with a time-to-event outcome. BMC Medical Research ",
    "Methodology, 13, 152. https://doi.org/10.1186/1471-2288-13-152"
  ),
  lan_demets = paste0(
    "Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries ",
    "for clinical trials. Biometrika, 70(3), 659-663. ",
    "https://doi.org/10.1093/biomet/70.3.659"
  ),
  schultzberg2026 = paste0(
    "Schultzberg, M., & Fr\u00e5nberg, M. (2026). Bayesian inference ",
    "procedures for A/B testing: An overview. arXiv. ",
    "https://doi.org/10.48550/arXiv.2608.12949"
  ),
  simpson2017 = paste0(
    "Simpson, D., Rue, H., Riebler, A., Martins, T. G., & S\u00f8rbye, S. H. ",
    "(2017). Penalising model component complexity: A principled, ",
    "practical approach to constructing priors. Statistical Science, ",
    "32(1), 1-28. https://doi.org/10.1214/16-STS576"
  ),
  gelman_bda = paste0(
    "Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., & ",
    "Rubin, D. B. (2013). Bayesian data analysis (3rd ed.). CRC Press."
  ),
  gronau = paste0(
    "Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed ",
    "Bayesian inference for the A/B test. Journal of Statistical Software, ",
    "100(17), 1-39. https://doi.org/10.18637/jss.v100.i17"
  ),
  kallioinen = paste0(
    "Kallioinen, N., Paananen, T., Buerkner, P.-C., & Vehtari, A. ",
    "(2024). Detecting and diagnosing prior and likelihood ",
    "sensitivity with power-scaling. Statistics and Computing, 34, ",
    "57. https://doi.org/10.1007/s11222-023-10366-5"
  ),
  kruschke2013 = paste0(
    "Kruschke, J. K. (2013). Bayesian estimation supersedes the t ",
    "test. Journal of Experimental Psychology: General, 142(2), ",
    "573-603. https://doi.org/10.1037/a0029146"
  ),
  kruschke2018 = paste0(
    "Kruschke, J. K. (2018). Rejecting or accepting parameter values ",
    "in Bayesian estimation. Advances in Methods and Practices in ",
    "Psychological Science, 1(2), 270-280. ",
    "https://doi.org/10.1177/2515245918771304"
  ),
  lin = paste0(
    "Lin, W. (2013). Agnostic notes on regression adjustments to ",
    "experimental data: Reexamining Freedman's critique. The Annals ",
    "of Applied Statistics, 7(1), 295-318. ",
    "https://doi.org/10.1214/12-AOAS583"
  ),
  vehtari = paste0(
    "Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & ",
    "Buerkner, P.-C. (2021). Rank-normalization, folding, and ",
    "localization: An improved R-hat for assessing convergence of ",
    "MCMC. Bayesian Analysis, 16(2), 667-718. ",
    "https://doi.org/10.1214/20-BA1221"
  )
)
