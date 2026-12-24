#' Chance of each decision at a planned size
#'
#' Simulates the experiment many times, fits each simulated data set, and
#' counts how often each decision comes out: better, worse, practically
#' equivalent or undecided (Kruschke & Liddell, 2018). Power is the share of
#' the decision you hope for; the other shares say how often a repeat of the
#' experiment would disagree with it. Each share comes with a 95% highest
#' density interval, because it is itself estimated from `n_sims`
#' simulations.
#'
#' Data are simulated from a difference, an SD and a normality `nu`, or, with
#' `fit`, from the posterior of a pilot study: each simulation draws the
#' centers, scales and `nu` from it, so the uncertainty of the pilot is
#' carried into the power. With `plan`, each simulated experiment is run look
#' by look with [best_monitor()], and the result includes the expected and
#' the largest number of rows per arm.
#'
#' Power belongs before the experiment. Computed afterwards from the
#' observed difference, it is a function of the p-value alone, \eqn{1 -
#' \beta = \Phi(z_{1 - p/2} - z_{1 - \alpha/2})}{1 - beta = Phi(z_(1 -
#' p/2) - z_(1 - alpha/2))}, so it says nothing the result did not, and in
#' an experiment planned with 3% power a p-value of 0.009 turns into a
#' "post-hoc power" of 74% (Kohavi et al., 2022, sec. 5). A pilot is a
#' different case: its posterior, passed as `fit`, carries the uncertainty
#' of the effect into the power of the next experiment.
#'
#' With several treatments the question changes from "will we see it?" to
#' "will we pick the right one?", so the result adds how often the arm that
#' looks best is the one that is best, how often some treatment is declared
#' better, and how often a treatment that does not beat the ROPE is declared
#' better. The last one grows with the number of treatments: each has its own
#' chance to be lucky.
#'
#' The fits are shared out among the cores by background processes of R, or
#' among the workers of `future::plan()` when you set one. `best_sampler(cores =
#' 1)` keeps them in this process.
#'
#' @section Formulas:
#' Without `fit`, each simulated experiment draws \eqn{n} rows per arm,
#' \deqn{y_{\mathrm{ref}} = \sigma\varepsilon, \qquad y_{\mathrm{trt}} =
#'   \Delta + \sigma\varepsilon, \qquad \varepsilon \sim t_\nu,}{y_ref =
#'   sigma e,  y_trt = Delta + sigma e,  e ~ t(nu),}
#' and with `fit`, \eqn{(\mu_k, \sigma_k, \nu)}{(mu_k, sigma_k, nu)} come
#' from one posterior draw of the pilot per experiment (Kruschke & Liddell,
#' 2018, fig. 12, pp. 202-203). With `correlation` \eqn{\rho}{rho}, the
#' first covariate is \eqn{\rho z_i + \sqrt{1 - \rho^2}\, e_i}{rho z_i +
#' sqrt(1 - rho^2) e_i}, with \eqn{z_i} the outcome standardized within its
#' arm and \eqn{e_i \sim N(0, 1)}{e_i ~ N(0, 1)}, so adjusting for it removes
#' \eqn{\rho^2}{rho^2} of the outcome variance (Deng et al., 2013, sec.
#' 3.2). If \eqn{k} of \eqn{S} experiments reach a decision, its probability
#' has the posterior \eqn{\mathrm{Beta}(1 + k, 1 + S - k)}{Beta(1 + k, 1 +
#' S - k)} under a uniform prior, and the interval is its 95% HDI (Kruschke,
#' 2013, p. 583). For a true difference \eqn{\Delta \ne 0}{Delta != 0}, let
#' \eqn{D} be the experiments that decide "better" or "worse" and
#' \eqn{D^+}{D+} those among them that decide in the direction of
#' \eqn{\Delta}{Delta}. Then
#' \deqn{\mathrm{Type\ S} = 1 - \frac{|D^+|}{|D|}, \qquad \mathrm{Type\ M}
#'   = \frac{1}{|D^+|} \sum_{d \in D^+} \frac{|\hat\Delta_d|}{|\Delta|}}{
#'   Type S = 1 - |D+| / |D|,  Type M = mean over D+ of |estimate_d| /
#'   |Delta|}
#' (Gelman & Carlin, 2014, p. 643).
#'
#' @param n Rows per arm. Ignored with `plan`, which sets it.
#' @param difference True difference, treatment minus reference. Several
#'   numbers, one per treatment, plan a test with more than two arms. Or a
#'   design prior, such as `prior_normal(0.5, 0.2)`: each simulated
#'   test then draws its own true difference, and the shares become the
#'   assurance, the chance of each decision averaged over what is believed
#'   about the effect before the test (O'Hagan et al., 2005). The design
#'   prior describes the effect; the analysis prior, `priors`, is the one
#'   the fits use, and the two need not match.
#' @param sd Scale of the outcome in each arm.
#' @param nu Normality of the outcome; `Inf` simulates normal data.
#' @param rope Region of practical equivalence. With `plan`, the plan's.
#' @param better `"higher"` or `"lower"`.
#' @param family `"student"`, `"mean"` for the means of values of any shape,
#'   `"binomial"` for conversion rates, or `"count"` for counts of events per
#'   unit. With a plan, the plan's family.
#' @param rate For conversion rates, the rate of the reference arm; the
#'   treatment converts at `rate + difference`. For counts, the mean count
#'   of the reference arm; the treatment's mean is `rate + difference`.
#' @param dispersion For counts, the dispersion `phi` of the negative
#'   binomial: the variance of a count with mean `m` is `m + m^2 / phi`.
#'   `Inf` simulates Poisson counts. A pilot fit of the count family
#'   (`fit`) holds its own.
#' @param correlation Correlation between the outcome and a covariate
#'   measured before the test, from 0 up to 1. Each simulated experiment gets
#'   such a covariate and is analysed adjusted for it, as with CUPED (Deng et
#'   al., 2013). With `plan`, the plan's covariates and correlation are used.
#' @param fit A [best_fit()] of a pilot study to simulate from, in place of
#'   `difference`, `sd` and `nu`. Fits of the Student-t, mean, binomial and
#'   count families; the simulated tests are analysed with the family of the
#'   pilot. Rates measured on the same units are refused, since the
#'   simulations draw separate arms.
#' @param plan A [best_plan()] to run each simulated experiment with.
#' @param n_sims Number of simulated experiments.
#' @param threshold Posterior probability a decision needs, without `plan`.
#' @param priors,sampler As in [best_fit()].
#' @param seed Seed of the simulations.
#' @returns A tibble of class `best2_power` with one row per decision:
#'   `decision`, `probability` and its interval `lower` and `upper`. With a
#'   plan, the attribute `rows` holds the expected and largest rows per arm.
#'   With a nonzero `difference`, the attribute `errors` holds the Type S
#'   error rate (the share of "better" or "worse" decisions against the sign
#'   of the true difference) and the exaggeration ratio (how many times the
#'   true difference the estimates of the right decisions were), as defined
#'   by Gelman and Carlin (2014). Exaggeration above 1 means the winners of
#'   tests this size overstate their effect; see [best_design()].
#'
#'   With several treatments, a tibble of class `best2_power_arms` with one
#'   row per treatment and decision: `arm`, `difference`, `decision`,
#'   `probability`, `lower` and `upper`. The attribute `test` is a tibble
#'   with the same columns for the whole test: `picks_best`, `any_better` and
#'   `false_better`.
#' @references
#' Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
#' type S (sign) and type M (magnitude) errors. *Perspectives on
#' Psychological Science, 9*(6), 641-651. \doi{10.1177/1745691614551642}
#'
#' Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
#' sensitivity of online controlled experiments by utilizing pre-experiment
#' data. In *Proceedings of the Sixth ACM International Conference on Web
#' Search and Data Mining* (pp. 123-132). \doi{10.1145/2433396.2433413}
#'
#' O'Hagan, A., Stevens, J. W., & Campbell, M. J. (2005). Assurance in
#' clinical trial design. *Pharmaceutical Statistics, 4*(3), 187-201.
#' \doi{10.1002/pst.175}
#'
#' Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
#' busters: Common misunderstandings in online controlled experiments. In
#' *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and
#' Data Mining* (pp. 3168-3177). \doi{10.1145/3534678.3539160}
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' Kruschke, J. K., & Liddell, T. M. (2018). The Bayesian New Statistics:
#' Hypothesis testing, estimation, meta-analysis, and power analysis from a
#' Bayesian perspective. *Psychonomic Bulletin & Review, 25*(1), 178-206.
#' \doi{10.3758/s13423-016-1221-4}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' # 5 simulations keep the example short; use 200 or more for a plan.
#' best_power(n = 200, difference = 0.5, sd = 1, rope = 0.2, n_sims = 5)
#' }
best_power <- function(n = NULL,
                       difference = NULL,
                       sd = 1,
                       nu = Inf,
                       rope = NULL,
                       better = c("higher", "lower"),
                       family = c("student", "mean", "binomial", "count"),
                       rate = NULL,
                       dispersion = NULL,
                       correlation = NULL,
                       fit = NULL,
                       plan = NULL,
                       n_sims = 200,
                       threshold = defaults$decision_threshold,
                       priors = best_priors(),
                       sampler = best_sampler(),
                       seed = 1) {
  better <- rlang::arg_match(better)
  family <- rlang::arg_match(family)
  check_count(n_sims, "n_sims")
  seed <- check_seed(seed)
  if (!is.null(plan)) {
    check_plan(plan)
    n <- plan$n
    rope <- plan$rope
    better <- plan$better
    family <- plan$family %||% "student"
    covariates <- plan$covariates
    correlation <- plan$correlation %||% 0
  } else {
    check_plan_covariates(
      if (is.null(correlation)) NULL else "z", correlation, family
    )
    covariates <- if (is.null(correlation)) NULL else "z"
    check_count(n, "n")
    rope <- check_rope(rope)
    if (is.null(rope)) {
      best2_abort(
        c(
          "{.fn best_power} needs a {.arg rope}.",
          "i" = "Power is the chance of a decision, and the decisions are
                 set by the ROPE. {.fn best_rope} suggests candidates."
        ),
        class = "best2_error_bad_argument"
      )
    }
  }
  if (is.numeric(difference) && length(difference) > 1) {
    if (!is.null(fit) || !is.null(covariates)) {
      best2_abort(
        c(
          "Several treatments can't be combined with {.arg fit} or
           covariates.",
          "i" = "Give {.arg n} and {.arg rope}, or a {.arg plan}, and one
                 {.arg difference} per treatment."
        ),
        class = "best2_error_unsupported"
      )
    }
    if (!is.null(plan) && length(difference) != (plan$treatments %||% 1)) {
      best2_abort(
        "The plan has {plan$treatments %||% 1} treatment{?s} and
         {.arg difference} has {length(difference)} numbers.",
        class = "best2_error_bad_argument"
      )
    }
    inform_power_time(n_sims, plan, sampler$cores)
    return(power_arms(
      n, difference, sd, nu, rope, better, family, rate, dispersion, n_sims,
      threshold, priors, plan$sampler %||% sampler, seed, plan
    ))
  }
  if ((plan$treatments %||% 1) > 1) {
    best2_abort(
      c(
        "The plan has {plan$treatments} treatments.",
        "i" = "Give one {.arg difference} for each, such as
               {.code difference = c(0, 0.2)}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(fit)) {
    check_fit(fit)
    if (nrow(fit$arms) != 2) {
      # The call, not the frame: check_two_arms() takes the function's name
      # from it.
      check_two_arms(fit, call = rlang::current_call())
    }
    if (!is.null(fit$matched)) {
      best2_abort(
        c(
          "{.fn best_power} simulates separate arms, and this fit has the arms
           on the same units.",
          "i" = "{.fn best_predictive_success} says how likely a decision is
                 with more units."
        ),
        class = "best2_error_unsupported"
      )
    }
    fit_family <- fit$family %||% "student"
    if (fit_family %in% c("lognormal", "hurdle", "survival")) {
      best2_abort(
        c(
          "{.fn best_power} simulates from fits of the Student-t, mean,
           binomial and count families.",
          "i" = "For the {fit_family} family give {.arg difference} and the
                 other guesses directly, or use {.fn best_predictive_success}."
        ),
        class = "best2_error_unsupported"
      )
    }
    # Simulated tests are analysed with the family of the fit.
    family <- switch(fit_family,
      count = "count",
      binomial = "binomial",
      if (means_only(fit)) "mean" else family
    )
  } else {
    if (is.null(difference)) {
      best2_abort(
        "{.fn best_power} needs {.arg difference}, or a pilot {.arg fit}.",
        class = "best2_error_bad_argument"
      )
    }
    if (inherits(difference, "best2_prior")) {
      supported <- difference$dist %in% c("normal", "student_t") &&
        family %in% c("student", "mean")
      if (!supported) {
        best2_abort(
          "A design prior for {.arg difference} must be normal or
           Student-t, with the Student-t family.",
          class = "best2_error_bad_argument"
        )
      }
      design <- resolve_prior(difference, sd)
      # A stream apart from the outcome's, so the drawn effect is
      # independent of the simulated noise.
      difference <- function(i) {
        u <- with_package_seed(seed + i + 7919, stats::runif(1))
        prior_quantile(design, u)
      }
    } else {
      check_number(difference, "difference")
    }
    if (family != "count") {
      check_number(sd, "sd", min = 0)
      check_number(nu, "nu", min = 1, allow_infinite = TRUE)
    }
  }
  if (family == "count") {
    simulate <- if (is.null(fit)) {
      valid <- is.numeric(rate) && length(rate) == 1 && !is.na(rate) &&
        rate > 0 && rate + difference > 0
      if (!isTRUE(valid)) {
        best2_abort(
          c(
            "Counts need {.arg rate}, the mean count of the reference arm,
             with {.arg rate} and {.code rate + difference} above 0.",
            "i" = "For example {.code rate = 1.2, difference = 0.1,
                   dispersion = 0.8}."
          ),
          class = "best2_error_bad_argument"
        )
      }
      check_number(dispersion, "dispersion", min = 0, allow_infinite = TRUE)
      count_simulator(rate, difference, dispersion, seed)
    } else {
      count_fit_simulator(fit, seed)
    }
  } else if (family == "binomial" && !is.null(fit)) {
    simulate <- binomial_fit_simulator(fit, seed)
  } else if (family == "binomial") {
    valid_rate <- is.numeric(rate) && length(rate) == 1 &&
      rate > 0 && rate < 1 &&
      rate + difference > 0 && rate + difference < 1
    if (!isTRUE(valid_rate)) {
      best2_abort(
        c(
          "Conversion rates need {.arg rate}, the reference rate, with
           {.arg rate} and {.code rate + difference} between 0 and 1.",
          "i" = "For example {.code rate = 0.05, difference = 0.005}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    simulate <- binomial_simulator(rate, difference, seed)
  } else {
    simulate <- simulator(fit, difference, sd, nu, seed)
  }
  one <- function(i, sampler) {
    data <- simulate(i, n)
    if (!is.null(covariates)) {
      # A stream apart from the one that drew the outcome, so the noise of
      # the covariate is independent of the outcome's.
      data <- add_covariates(data, covariates, correlation, seed + i + 104729)
    }
    run_simulated(
      data, i, plan, rope, better, threshold, priors, sampler,
      seed, family, covariates
    )
  }
  base <- if (is.null(plan)) sampler else plan$sampler
  inform_power_time(n_sims, plan, base$cores)
  results <- map_fits(seq_len(n_sims), one, base,
    label = "Simulating tests", so_far = share_better
  )
  decisions <- vapply(results, `[[`, character(1), "decision")
  out <- summarise_power(decisions, results, plan, n)
  if (is.null(fit) && family != "binomial" && !is.function(difference)) {
    attr(out, "errors") <- decision_errors(
      decisions, results, difference, better
    )
  }
  out
}

share_better <- function(done) {
  decisions <- vapply(done, `[[`, character(1), "decision")
  paste("better", format_percent(mean(decisions == "better")))
}

# Conversions from a fit: each simulated test takes the rates of one draw of
# its posterior.
binomial_fit_simulator <- function(fit, seed) {
  draws <- fit$draws
  function(i, n) {
    with_package_seed(seed + i, {
      d <- sample.int(posterior::ndraws(draws), 1)
      data.frame(
        g = rep(c("reference", "treatment"), each = n),
        y = c(
          stats::rbinom(n, 1, draws$mu_reference[d]),
          stats::rbinom(n, 1, draws$mu_treatment[d])
        )
      )
    })
  }
}

# Conversions: 0/1 outcomes at the reference rate and at rate + difference.
binomial_simulator <- function(rate, difference, seed) {
  function(i, n) {
    with_package_seed(seed + i, {
      data.frame(
        g = rep(c("reference", "treatment"), each = n),
        y = c(stats::rbinom(n, 1, rate), stats::rbinom(n, 1, rate + difference))
      )
    })
  }
}

# Counts: negative binomial arms with means rate and rate + difference and
# dispersion phi (Poisson when phi is infinite).
count_simulator <- function(rate, difference, dispersion, seed) {
  draw <- function(n, m) {
    if (is.infinite(dispersion)) {
      stats::rpois(n, m)
    } else {
      stats::rnbinom(n, mu = m, size = dispersion)
    }
  }
  function(i, n) {
    with_package_seed(seed + i, {
      data.frame(
        g = rep(c("reference", "treatment"), each = n),
        y = c(draw(n, rate), draw(n, rate + difference))
      )
    })
  }
}

# Counts from a pilot fit of the count family: each simulated experiment
# takes the rates and dispersions of one posterior draw.
count_fit_simulator <- function(fit, seed) {
  draws <- fit$draws
  function(i, n) {
    with_package_seed(seed + i, {
      d <- sample.int(posterior::ndraws(draws), 1)
      data.frame(
        g = rep(c("reference", "treatment"), each = n),
        y = c(
          stats::rnbinom(n,
            mu = draws$mu_reference[d], size = draws$phi_reference[d]
          ),
          stats::rnbinom(n,
            mu = draws$mu_treatment[d], size = draws$phi_treatment[d]
          )
        )
      )
    })
  }
}

# A function of the simulation index and n that returns a data frame with
# columns g ("reference", "treatment") and y.
simulator <- function(fit, difference, sd, nu, seed) {
  if (is.null(fit)) {
    return(function(i, n) {
      with_package_seed(seed + i, {
        noise <- function() {
          if (is.infinite(nu)) stats::rnorm(n) else stats::rt(n, nu)
        }
        d <- if (is.function(difference)) difference(i) else difference
        data.frame(
          g = rep(c("reference", "treatment"), each = n),
          y = c(sd * noise(), d + sd * noise())
        )
      })
    })
  }
  draws <- fit$draws
  function(i, n) {
    with_package_seed(seed + i, {
      d <- sample.int(posterior::ndraws(draws), 1)
      nu_d <- draws$nu[d]
      noise <- function() {
        if (is.infinite(nu_d)) stats::rnorm(n) else stats::rt(n, nu_d)
      }
      data.frame(
        g = rep(c("reference", "treatment"), each = n),
        y = c(
          draws$mu_reference[d] + draws$sigma_reference[d] * noise(),
          draws$mu_treatment[d] + draws$sigma_treatment[d] * noise()
        )
      )
    })
  }
}

run_simulated <- function(data, i, plan, rope, better, threshold, priors,
                          sampler, seed, family = "student",
                          covariates = NULL) {
  quiet <- function(expr) suppressMessages(suppressWarnings(expr))
  if (is.null(plan)) {
    fit <- quiet(best_fit(data, !!rlang::sym("y"), !!rlang::sym("g"),
      covariates = if (is.null(covariates)) {
        NULL
      } else {
        tidyselect::all_of(covariates)
      },
      reference = "reference", rope = rope, family = family,
      better = better, priors = priors,
      sampler = sampler, seed = seed + i
    ))
    decision <- withr::with_options(
      list(best2.peeking = FALSE),
      quiet(best_decide(fit, threshold = threshold))$decision
    )
    return(list(
      decision = decision, rows = plan_rows(data),
      estimate = stats::median(fit$draws$difference)
    ))
  }
  status <- run_looks(as_simulation_plan(plan, sampler), data)
  decision <- switch(status$action,
    ship = "better",
    stop_harm = "worse",
    stop_equivalent = "equivalent",
    "undecided"
  )
  list(
    decision = decision, rows = min(status$n),
    estimate = status$estimate[["median"]]
  )
}

plan_rows <- function(data) {
  nrow(data) / 2
}

inform_power_time <- function(n_sims, plan, sampler_cores = "auto") {
  fits <- n_sims * (if (is.null(plan)) 1 else nrow(plan$rule))
  seconds <- fits * 0.4
  if (seconds <= defaults$time_message) {
    return(invisible())
  }
  cores <- if (uses_future()) future::nbrOfWorkers() else many_fits_cores()
  if (!identical(sampler_cores, "auto")) cores <- 1
  seconds <- max(1, seconds / cores)
  duration <- if (seconds < 90) {
    paste(round(seconds), "seconds")
  } else {
    paste(ceiling(seconds / 60), "minutes")
  }
  best2_inform(
    "Running up to {count_text(fits)} fits on {cores} core{?s}:
     about {duration}.",
    class = "best2_message_time"
  )
}

summarise_power <- function(decisions, results, plan, n) {
  levels <- c("better", "equivalent", "undecided", "worse")
  k <- vapply(levels, function(l) sum(decisions == l), numeric(1))
  total <- length(decisions)
  out <- tibble::tibble(
    decision = levels,
    probability = k / total,
    lower = NA_real_,
    upper = NA_real_
  )
  for (i in seq_along(k)) {
    interval <- beta_hdi(1 + k[[i]], 1 + total - k[[i]])
    out$lower[i] <- interval[1]
    out$upper[i] <- interval[2]
  }
  if (!is.null(plan)) {
    rows <- vapply(results, `[[`, numeric(1), "rows")
    attr(out, "rows") <- c(
      expected = mean(rows), largest = max(rows),
      planned = n
    )
  }
  attr(out, "n_sims") <- total
  out <- result_table(out, "best2_power")
  out
}

# 95% highest density interval of a Beta distribution: with a uniform prior
# on power, its posterior is Beta (Kruschke, 2013, p. 583). With no or all
# successes it starts at 0 or ends at 1.
beta_hdi <- function(a, b, mass = 0.95) {
  if (a <= 1) {
    return(c(0, stats::qbeta(mass, a, b)))
  }
  if (b <= 1) {
    return(c(stats::qbeta(1 - mass, a, b), 1))
  }
  width <- function(p) {
    stats::qbeta(p + mass, a, b) - stats::qbeta(p, a, b)
  }
  p <- stats::optimize(width, c(0, 1 - mass), tol = 1e-10)$minimum
  c(stats::qbeta(p, a, b), stats::qbeta(p + mass, a, b))
}

#' @export
print.best2_power <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  cat(ui_strong(paste0(
    "Chance of each decision, from ", attr(x, "n_sims", exact = TRUE),
    " simulated experiments"
  )), "\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    line <- sprintf(
      "  %-11s %5s  %s",
      x$decision[i], format_percent(x$probability[i]),
      ui_muted(paste0(
        "(95% HDI ", format_percent(x$lower[i]), " to ",
        format_percent(x$upper[i]), ")"
      ))
    )
    colour <- switch(x$decision[i],
      better = ui_good,
      worse = ui_bad,
      undecided = ui_warn,
      identity
    )
    cat(colour(line), "\n", sep = "")
  }
  errors <- attr(x, "errors", exact = TRUE)
  if (!is.null(errors) && !is.na(errors$exaggeration)) {
    cat("\nAmong decisive tests: ", format_percent(errors$type_s),
      " decided against the sign of the true difference (Type S), and ",
      "the estimates of the right decisions were ",
      sprintf("%.2f", errors$exaggeration), " times the true difference ",
      "(Type M; Gelman & Carlin, 2014).\n",
      sep = ""
    )
  }
  rows <- attr(x, "rows", exact = TRUE)
  if (!is.null(rows)) {
    expected <- count_text(round(rows[["expected"]]))
    largest <- count_text(rows[["largest"]])
    planned <- count_text(rows[["planned"]])
    cat("\nRows per arm: ", expected, " expected, ", largest, " at most, of ",
      planned, " planned.\n",
      sep = ""
    )
  }
  invisible(x)
}

#' Covariates measured before a simulated test
#'
#' The first covariate has correlation `correlation` with the outcome in each
#' arm: rho times the standardized outcome plus sqrt(1 - rho^2) times
#' independent noise, like the outcome of the same units in the weeks before
#' the test. Adjusting for it removes rho^2 of the outcome's variance (Deng
#' et al., 2013). Further covariates are independent noise.
#' @noRd
add_covariates <- function(data, names, correlation, seed) {
  with_package_seed(seed, {
    for (j in seq_along(names)) {
      noise <- stats::rnorm(nrow(data))
      if (j == 1 && correlation > 0) {
        standard <- stats::ave(data$y, data$g, FUN = function(v) {
          (v - mean(v)) / stats::sd(v)
        })
        noise <- correlation * standard + sqrt(1 - correlation^2) * noise
      }
      data[[names[j]]] <- noise
    }
  })
  data
}

#' Type S and Type M errors of the simulated decisions
#'
#' Gelman and Carlin (2014, p. 643) define, for estimates that reach a
#' decision, the share whose sign is opposite to the true difference (Type
#' S) and the mean of |estimate| / |true difference| (the exaggeration
#' ratio, Type M). Here "decisive" means a "better" or "worse" decision,
#' and the exaggeration is taken over the decisions in the direction of the
#' true difference. Both are undefined for a true difference of 0.
#' @noRd
decision_errors <- function(decisions, results, difference, better) {
  if (is.null(difference) || difference == 0) {
    return(NULL)
  }
  estimates <- vapply(results, function(r) r$estimate %||% NA_real_, 1)
  higher <- !identical(better, "lower")
  says_higher <- (decisions == "better") == higher
  decisive <- decisions %in% c("better", "worse")
  wrong <- decisive & (says_higher != (difference > 0))
  right <- decisive & !wrong
  list(
    type_s = if (any(decisive)) mean(wrong[decisive]) else NA_real_,
    exaggeration = if (any(right)) {
      mean(abs(estimates[right])) / abs(difference)
    } else {
      NA_real_
    }
  )
}

# Several treatments -----------------------------------------------------------

power_arms <- function(n, difference, sd, nu, rope, better, family, rate,
                       dispersion, n_sims, threshold, priors, sampler, seed,
                       plan = NULL, call = rlang::caller_env()) {
  if (anyNA(difference) || any(is.infinite(difference))) {
    best2_abort(
      "{.arg difference} must hold one finite number per treatment.",
      class = "best2_error_bad_argument", call = call
    )
  }
  truth <- c(0, difference)
  k <- length(truth)
  arms <- c("reference", paste("treatment", seq_along(difference)))
  draw_arm <- arm_sampler(family, rate, truth, sd, nu, dispersion, call)
  oriented <- if (better == "lower") -truth else truth
  one <- function(i, sampler) {
    data <- with_package_seed(seed + i, data.frame(
      g = factor(rep(arms, each = n), levels = arms),
      y = unlist(lapply(truth, function(d) draw_arm(n, d)))
    ))
    quiet <- function(expr) suppressMessages(suppressWarnings(expr))
    if (!is.null(plan)) {
      return(run_arms_plan(data, plan, sampler, arms))
    }
    fit <- quiet(best_fit(data, !!rlang::sym("y"), !!rlang::sym("g"),
      reference = "reference", rope = rope, family = family,
      better = better, priors = priors, sampler = sampler, seed = seed + i
    ))
    decision <- withr::with_options(
      list(best2.peeking = FALSE),
      quiet(best_decide(fit, threshold = threshold))$decision
    )
    list(decision = decision, best = which.max(best_arm(fit)$p_best))
  }
  results <- map_fits(seq_len(n_sims), one, sampler,
    label = paste0("Simulating tests, ", k - 1, " treatments"),
    so_far = function(done) {
      right <- vapply(done, function(r) {
        oriented[r$best] == max(oriented)
      }, logical(1))
      paste("best picked", format_percent(mean(right)))
    }
  )
  decisions <- vapply(
    results, `[[`, character(k - 1), "decision"
  )
  decisions <- matrix(decisions, nrow = k - 1)
  rows <- lapply(seq_len(k - 1), function(j) {
    tibble::tibble(
      arm = arms[j + 1], difference = difference[j],
      summarise_shares(decisions[j, ], c(
        "better", "equivalent", "undecided", "worse"
      ))
    )
  })
  out <- dplyr::bind_rows(rows)
  limit <- if (better == "lower") -rope[1] else rope[2]
  chosen <- vapply(results, `[[`, numeric(1), "best")
  wins <- decisions == "better"
  duds <- oriented[-1] <= limit
  attr(out, "test") <- dplyr::bind_rows(
    share_row("picks_best", oriented[chosen] == max(oriented)),
    share_row("any_better", colSums(wins) > 0),
    share_row("false_better", colSums(wins[duds, , drop = FALSE]) > 0)
  )
  attr(out, "n_sims") <- n_sims
  if (!is.null(plan)) {
    rows <- vapply(results, `[[`, numeric(1), "rows")
    attr(out, "rows") <- c(
      expected = mean(rows), largest = max(rows), planned = n
    )
  }
  out <- result_table(out, "best2_power_arms")
  out
}

# A simulated experiment with several treatments, look by look. Only the
# treatment that ships counts as declared better. When none ships, the arm
# that leads at the end is the one picked.
run_arms_plan <- function(data, plan, sampler, arms) {
  status <- run_looks(as_simulation_plan(plan, sampler), data)
  decision <- c(
    ship = "undecided", stop_harm = "worse", stop_equivalent = "equivalent"
  )[status$arms$action]
  decision[is.na(decision)] <- "undecided"
  if (status$action == "ship") {
    decision[status$arms$arm == status$arm] <- "better"
  }
  best <- if (status$action == "ship") {
    match(status$arm, arms)
  } else {
    which.max(best_arm(status$fit)$p_best)
  }
  list(decision = unname(decision), best = best, rows = min(status$n))
}

as_simulation_plan <- function(plan, sampler) {
  plan$outcome <- "y"
  plan$group <- "g"
  plan$reference <- "reference"
  plan$guardrails <- NULL
  plan$allocation <- NULL
  plan$hash <- "simulation"
  plan$sampler <- sampler
  plan
}

# Follows a plan through its looks on data with the arms one after another.
# A look that can't be trusted is repeated once with more draws.
run_looks <- function(plan, data) {
  quiet <- function(expr) suppressMessages(suppressWarnings(expr))
  k <- (plan$treatments %||% 1) + 1
  per_arm <- nrow(data) / k
  status <- NULL
  for (fraction in plan$rule$fraction) {
    n <- ceiling(fraction * per_arm)
    rows <- rep((seq_len(k) - 1) * per_arm, each = n) + rep(seq_len(n), k)
    status <- quiet(best_monitor(plan, data[rows, ], status))
    if (!status$action %in% c("continue", "retry")) break
  }
  status
}

# A function that draws n outcomes of an arm whose true difference from the
# reference is `d`.
arm_sampler <- function(family, rate, truth, sd, nu, dispersion, call) {
  if (family %in% c("student", "mean")) {
    check_number(sd, "sd", min = 0, call = call)
    check_number(nu, "nu", min = 1, allow_infinite = TRUE, call = call)
    return(function(n, d) {
      d + sd * if (is.infinite(nu)) stats::rnorm(n) else stats::rt(n, nu)
    })
  }
  top <- if (family == "binomial") 1 else Inf
  valid <- is.numeric(rate) && length(rate) == 1 && !is.na(rate) &&
    all(rate + truth > 0) && all(rate + truth < top)
  if (!valid) {
    best2_abort(
      c(
        "{.arg rate} must be the {if (top == 1) 'conversion rate' else 'mean
         count'} of the reference arm.",
        "i" = "{.arg rate} plus every {.arg difference} must stay above 0
               {if (top == 1) 'and below 1'}."
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  if (family == "binomial") {
    return(function(n, d) stats::rbinom(n, 1, rate + d))
  }
  check_number(
    dispersion, "dispersion",
    min = 0, allow_infinite = TRUE, call = call
  )
  function(n, d) {
    if (is.infinite(dispersion)) {
      stats::rpois(n, rate + d)
    } else {
      stats::rnbinom(n, mu = rate + d, size = dispersion)
    }
  }
}

# Share of each outcome with the HDI of its Beta posterior.
summarise_shares <- function(values, levels) {
  dplyr::bind_rows(lapply(levels, function(l) {
    share_row(l, values == l)
  }))
}

share_row <- function(name, happened) {
  hits <- sum(happened)
  limits <- beta_hdi(1 + hits, 1 + length(happened) - hits)
  tibble::tibble(
    decision = name, probability = hits / length(happened),
    lower = limits[1], upper = limits[2]
  )
}

#' @export
print.best2_power_arms <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  cat(ui_strong(paste0(
    "Chance of each decision with ", length(unique(x$arm)),
    " treatments, from ", attr(x, "n_sims"), " simulated experiments"
  )), "\n\n", sep = "")
  share <- function(row) {
    paste0(
      format_percent(row$probability), " ", ui_muted(paste0(
        "(95% HDI ", format_percent(row$lower), " to ",
        format_percent(row$upper), ")"
      ))
    )
  }
  for (arm in unique(x$arm)) {
    rows <- x[x$arm == arm, ]
    cat("  ", arm, ", true difference ", format_limit(rows$difference[1]),
      ": better ", share(rows[rows$decision == "better", ]), "\n",
      sep = ""
    )
  }
  test <- attr(x, "test")
  row <- function(name) test[test$decision == name, ]
  cat("\n",
    ui_good(paste0(
      "  picks the best arm: ", share(row("picks_best"))
    )), "\n",
    "  declares some treatment better: ", share(row("any_better")), "\n",
    sep = ""
  )
  cat(ui_warn(paste0(
    "  declares better one that does not beat the ROPE: ",
    share(row("false_better"))
  )), "\n", sep = "")
  rows <- attr(x, "rows", exact = TRUE)
  if (!is.null(rows)) {
    rows <- commas(round(rows))
    cat("\nRows per arm: ", rows[["expected"]], " expected, ",
      rows[["largest"]], " at most, of ", rows[["planned"]], " planned.\n",
      sep = ""
    )
  }
  invisible(x)
}
