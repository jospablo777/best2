# Simulation-based calibration of the models and of their sampler.
#
# Aims. Check that the draws come from the posterior of the model as it is
#   written: Stan code, reparameterizations, sampler and the functions that draw
#   without a chain. It says nothing about data that the model does not describe
#   or about the default priors, whose scale comes from the data; those are the
#   subject of validation/inference.R, stress.R and population.R.
# Data-generating mechanisms. Parameters drawn from the prior and data drawn
#   from the model, with the constants that scale the prior fixed. Student-t with
#   5, 20 and 200 rows per arm, without and with one covariate, and the normal
#   model on the log scale (lognormal), the hurdle, binomial, count and survival
#   families with 20. Covariates with the other families are analysed with the
#   normal linear model of the design "lognormal, covariate". Priors on the
#   effect chosen by the user have designs of their own, with 20 rows: a prior
#   several times narrower than what the rows say, which the model samples in
#   other parameters; a mixture of two; and priors that meet centers with an
#   error that the likelihood leaves out (left_out_errors()), where the rows
#   come from centers displaced by that error ("errors"). When a family cannot
#   be fitted to the data (an arm without two positive values, counts without
#   events) the true values and the data are drawn again, which keeps the ranks
#   uniform because the rule looks at the data only.
# Target. For the exact posterior the rank of the true value among L draws is
#   uniform on 0 to L (Talts et al., 2018, theorem 1, p. 5).
# Methods. The raw draws of each model with the default sampler. The stretch that
#   rescale_draws() gives to the centers when the data do not fit the model
#   changes the draws on purpose, so the difference after it is in a row of its
#   own, outside the tests.
# Test quantities. Every parameter, and the quantities that a user reads: the
#   difference, the effect size, the log ratio of the scales; with the log
#   likelihood, the log prior and the log likelihood of the rows of one arm,
#   which reveal errors that no parameter shows (Modrak et al., 2025, sec. 6.1,
#   p. 483, and case studies 2 and 4, pp. 474-476).
# Thinning. Algorithm 2 of Talts et al. (2018, p. 9): the draws kept are no more
#   than half of the smallest effective sample size, taken over 19 quantiles of
#   each quantity and its bulk and tail, and the sampler runs again with twice
#   the draws when there are not enough. L = 127, so the 128 ranks split in equal
#   bins (Talts et al., 2018, p. 6). A fit that is still short after 16,000
#   steps keeps its ranks and is counted in `capped`; a few of them in 1,000
#   move the ECDF by a few tenths of a point, inside its band of 4.5. In the
#   run of 2026-12-22 one fit in the design "Student-t, 5 rows, covariate"
#   stayed at an ESS of 9: one arm had a scale 640 times smaller than the other,
#   and the posterior had a second mode where the t model sets one of its 5 rows
#   aside. best_fit() says on such data that the chains disagree.
# Performance measures. The gamma statistic of the ECDF of the ranks (Modrak et
#   al., 2025, eq. 7, p. 473; Sailynoja et al., 2022, eq. 13), its p-value from
#   uniform samples, and that p-value with the correction of Holm (1979) within
#   each design, which needs no assumption on the dependence between quantities.
#   A design passes when no corrected p-value is below 0.05. The chi-square test
#   over 16 bins is kept to compare with earlier versions; Talts et al. (2018,
#   p. 15) find it weak.
# Repetition. With 18 correct designs at 5%, one or more fall below in up to 60%
#   of the runs (1 - 0.95^18). A design below 0.05 is simulated again with ten
#   times as many experiments and other seeds, and the repetition decides: a
#   correct design fails both in 0.25% of the runs, and the larger size finds
#   smaller errors. The controls are not repeated.
# Negative controls. "wrong prior": the true values come from priors twice as
#   wide as the fitted ones. "ignored rows": the model does not see the last
#   quarter of the rows of one arm. Both must fail.
# Number of experiments. 1,000 per design, with 127 draws each: about as many as
#   draws, as Modrak et al. (2025, p. 484) advise. The 95% simultaneous band for
#   the ECDF is then 4.5 points wide to each side at its widest.
#
#   Rscript validation/sbc.R [experiments]
# Results: inst/validation/sbc.csv, one row per design and quantity,
# inst/validation/sbc-repeat.csv, the same for the designs that were repeated, and
# inst/validation/sbc-ecdf.csv, the ECDF of the ranks at 32 points.
#
# Depends: fit binomial count lognormal survival R/chart-pit.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 1000)[1])
n_ranks <- 127

# Priors on the effect chosen by the user --------------------------------------

# Their draws and their density are written here again, so an error of the
# package in either one shows.
normal_effect <- function(sd) {
  force(sd)
  list(
    prior = prior_normal(0, sd), draw = function() stats::rnorm(1, 0, sd),
    log_density = function(x) stats::dnorm(x, 0, sd, log = TRUE)
  )
}
mixture_effect <- function(mean, sd, weight) {
  force(list(mean, sd, weight))
  list(
    prior = prior_mixture(prior_normal(mean, sd), weight, prior_normal(0, 1)),
    draw = function() {
      if (stats::runif(1) < weight) {
        stats::rnorm(1, mean, sd)
      } else {
        stats::rnorm(1)
      }
    },
    log_density = function(x) {
      log(weight * stats::dnorm(x, mean, sd) + (1 - weight) * stats::dnorm(x))
    }
  )
}
# Log density of the errors of the centers, up to a constant.
log_errors <- function(moves, covariance) {
  -0.5 * rowSums((moves %*% solve(covariance)) * moves)
}

# Student-t and normal models --------------------------------------------------

# With `widen` the true values come from priors that many times as wide as those
# of the model. `effect` is a prior on the effect, and `errors` the covariance
# of the errors of the two centers that the rows leave out. The rows see the
# center of an arm without its error, and the difference has both errors in it.
student <- function(n, covariate = FALSE, gaussian = FALSE, widen = 1,
                    ignore = 0, effect = NULL, errors = NULL) {
  force(list(n, covariate, gaussian, widen, ignore, effect, errors))
  priors <- if (gaussian) {
    best_priors(nu = prior_fixed(Inf))
  } else {
    best_priors(effect = effect$prior)
  }
  # Below defaults$rows_per_covariate rows per covariate the arms share one
  # slope, so the truth has one; run() checks that best_fit() agrees.
  common <- covariate && n < defaults$rows_per_covariate
  draw_truth <- function() {
    c(
      list(
        mu_reference = stats::rnorm(1, 0, widen),
        difference = if (is.null(effect)) {
          stats::rnorm(1, 0, widen * defaults$effect_scale)
        } else {
          effect$draw()
        },
        sigma_reference = abs(stats::rnorm(1, 0, widen * defaults$sigma_scale)),
        sigma_treatment = abs(stats::rnorm(1, 0, widen * defaults$sigma_scale)),
        nu = if (gaussian) Inf else 1 + stats::rexp(1, 1 / (widen * 29))
      ),
      if (common) {
        slope <- stats::rnorm(1, 0, widen)
        list(b_reference = slope, b_treatment = slope)
      } else if (covariate) {
        list(
          b_reference = stats::rnorm(1, 0, widen),
          b_treatment = stats::rnorm(1, 0, widen)
        )
      },
      if (!is.null(errors)) {
        moves <- drop(t(chol(errors)) %*% stats::rnorm(2))
        list(move_reference = moves[1], move_treatment = moves[2])
      }
    )
  }
  # The center of the second arm that the rows see.
  center_treatment <- function(p) {
    center <- p$mu_reference + p$difference
    if (is.null(errors)) {
      return(center)
    }
    center + p$move_reference - p$move_treatment
  }
  noise <- function(nu) if (gaussian) stats::rnorm(n) else stats::rt(n, nu)
  draw_data <- function(p) {
    # The slopes belong to a covariate with mean 0 and SD 1 in the sample.
    x <- as.numeric(scale(stats::rnorm(2 * n)))
    slope <- if (covariate) c(p$b_reference, p$b_treatment) else c(0, 0)
    data.frame(
      g = rep(c("a", "b"), each = n), x = x,
      y = c(
        p$mu_reference + slope[1] * x[1:n] + p$sigma_reference * noise(p$nu),
        center_treatment(p) + slope[2] * x[n + 1:n] +
          p$sigma_treatment * noise(p$nu)
      )
    )
  }
  run <- function(data, sampler, seed) {
    seen <- data[seq_len(nrow(data) - ignore), ]
    prepared <- quiet(prepare_data(
      seen, "y", "g", "a", if (covariate) "x" else character(), "error", NULL,
      500,
      scaling = list(center = 0, scale = 1), nu_lower = nu_lower_limit(priors)
    ))
    stopifnot(isTRUE(prepared$covariates$common) == common)
    if (!is.null(errors)) {
      # Known here. best_fit() estimates them, from the covariates or from
      # skewed values, and each design uses one of the two ways.
      if (covariate) {
        prepared$covariates$population <- errors
      } else {
        prepared$extra <- errors
      }
    }
    stan_data <- as_stan_data(prepared, priors, FALSE)
    stanfit <- run_sampler(stan_data, sampler, seed)
    raw <- posterior::as_draws_df(as.array(stanfit))
    draws <- list(
      mu_reference = raw[["mu[1]"]], difference = raw[["delta[1]"]],
      sigma_reference = raw[["sigma[1]"]], sigma_treatment = raw[["sigma[2]"]],
      nu = if (gaussian) rep(Inf, nrow(raw)) else raw$nu
    )
    if (covariate) {
      draws$b_reference <- raw[["beta[1,1]"]]
      draws$b_treatment <- raw[[if (common) "beta[1,1]" else "beta[2,1]"]]
    }
    if (!is.null(errors)) {
      draws$move_reference <- raw[["move[1]"]]
      draws$move_treatment <- raw[["move[2]"]]
    }
    if (!covariate && !gaussian && is.null(effect)) {
      draws$reported <- quiet(
        rescale_draws(stanfit, prepared, priors, stan_data)
      )$difference
    }
    draws$stan_log_prior <- raw$lprior
    draws$stan_log_lik <- raw$log_lik
    draws
  }
  # One value per row of `p`, a data frame of parameters.
  quantities <- function(p, data) {
    row_density <- function(i) {
      treated <- data$g[i] == "b"
      sigma <- if (treated) p$sigma_treatment else p$sigma_reference
      center <- if (treated) center_treatment(p) else p$mu_reference
      if (covariate) {
        center <- center + data$x[i] *
          (if (treated) p$b_treatment else p$b_reference)
      }
      z <- (data$y[i] - center) / sigma
      (if (gaussian) stats::dnorm(z, log = TRUE) else log_t(z, p$nu)) -
        log(sigma)
    }
    each <- vapply(seq_len(nrow(data)), row_density, numeric(nrow(p)))
    each <- matrix(each, nrow(p))
    of_errors <- if (is.null(errors)) {
      0
    } else {
      log_errors(cbind(p$move_reference, p$move_treatment), errors)
    }
    of_effect <- effect %||% normal_effect(defaults$effect_scale)
    log_prior <- stats::dnorm(p$mu_reference, log = TRUE) +
      of_effect$log_density(p$difference) +
      stats::dnorm(p$sigma_reference, 0, defaults$sigma_scale, log = TRUE) +
      stats::dnorm(p$sigma_treatment, 0, defaults$sigma_scale, log = TRUE) +
      2 * log(2)
    if (!gaussian) {
      log_prior <- log_prior + stats::dexp(p$nu - 1, 1 / 29, log = TRUE)
    }
    if (common) {
      log_prior <- log_prior + stats::dnorm(p$b_reference, log = TRUE)
    } else if (covariate) {
      log_prior <- log_prior + stats::dnorm(p$b_reference, log = TRUE) +
        stats::dnorm(p$b_treatment, log = TRUE)
    }
    out <- data.frame(
      effect_size = p$difference /
        sqrt((p$sigma_reference^2 + p$sigma_treatment^2) / 2),
      log_scale_ratio = log(p$sigma_treatment / p$sigma_reference),
      log_likelihood = rowSums(each) + of_errors, log_prior = log_prior,
      log_likelihood_treatment = rowSums(each[, data$g == "b", drop = FALSE])
    )
    if (gaussian) {
      # What family = "lognormal" reports.
      means <- function(center, sigma) exp(center + sigma^2 / 2)
      out$difference_in_means <-
        means(p$mu_reference + p$difference, p$sigma_treatment) -
        means(p$mu_reference, p$sigma_reference)
    }
    out
  }
  list(
    truth = draw_truth, data = draw_data, run = run, quantities = quantities,
    checked = ignore == 0
  )
}
log_t <- function(z, nu) {
  lgamma((nu + 1) / 2) - lgamma(nu / 2) - 0.5 * log(nu * pi) -
    (nu + 1) / 2 * log1p(z^2 / nu)
}

# One group against the value 0. The prior on the effect is that on its center,
# with the error in it.
one_group_model <- function(n, effect, error) {
  force(list(n, effect, error))
  priors <- best_priors(effect = effect$prior)
  list(
    truth = function() {
      list(
        center = effect$draw(),
        sigma = abs(stats::rnorm(1, 0, defaults$sigma_scale)),
        nu = 1 + stats::rexp(1, 1 / 29), move = stats::rnorm(1, 0, sqrt(error))
      )
    },
    data = function(p) {
      data.frame(y = p$center - p$move + p$sigma * stats::rt(n, p$nu))
    },
    run = function(data, sampler, seed) {
      prepared <- quiet(prepare_data(
        data, "y", NULL, 0, character(), "error", NULL, 500,
        scaling = list(center = 0, scale = 1), nu_lower = nu_lower_limit(priors)
      ))
      prepared$extra <- matrix(error)
      raw <- posterior::as_draws_df(as.array(
        run_sampler(as_stan_data(prepared, priors, FALSE), sampler, seed)
      ))
      list(
        center = raw[["mu[1]"]] + raw[["move[1]"]], sigma = raw[["sigma[1]"]],
        nu = raw$nu, move = raw[["move[1]"]], stan_log_prior = raw$lprior,
        stan_log_lik = raw$log_lik
      )
    },
    quantities = function(p, data) {
      each <- vapply(data$y, function(y) {
        log_t((y - p$center + p$move) / p$sigma, p$nu) - log(p$sigma)
      }, numeric(nrow(p)))
      data.frame(
        effect_size = p$center / p$sigma,
        log_likelihood = rowSums(matrix(each, nrow(p))) +
          log_errors(matrix(p$move), matrix(error)),
        log_prior = effect$log_density(p$center) +
          stats::dnorm(p$sigma, 0, defaults$sigma_scale, log = TRUE) + log(2) +
          stats::dexp(p$nu - 1, 1 / 29, log = TRUE)
      )
    },
    checked = TRUE
  )
}

# Conversions ------------------------------------------------------------------

binomial_model <- function(n) {
  force(n)
  center <- prior_normal(-1, 1)
  list(
    truth = function() {
      list(
        mean_log_odds = stats::rnorm(1, -1, 1),
        log_odds_ratio = stats::rnorm(1)
      )
    },
    data = function(p) {
      rate <- stats::plogis(p$mean_log_odds + c(-1, 1) * p$log_odds_ratio / 2)
      stats::rbinom(2, n, rate)
    },
    run = function(data, sampler, seed) {
      arms <- data.frame(name = c("a", "b"), successes = data, n = n)
      stan_data <- binomial_stan_data(arms, best_priors(center = center), FALSE)
      draws <- binomial_draws(run_binomial(stan_data, sampler, seed), 2)
      logit <- stats::qlogis(cbind(draws$mu_reference, draws$mu_treatment))
      list(
        mean_log_odds = rowMeans(logit), log_odds_ratio = draws$log_odds_ratio,
        stan_log_prior = draws$lprior, stan_log_lik = draws$log_lik
      )
    },
    quantities = function(p, data) {
      a <- stats::plogis(p$mean_log_odds - p$log_odds_ratio / 2)
      b <- stats::plogis(p$mean_log_odds + p$log_odds_ratio / 2)
      treated <- stats::dbinom(data[2], n, b, log = TRUE)
      data.frame(
        rate_reference = a, rate_treatment = b, difference = b - a,
        log_likelihood = stats::dbinom(data[1], n, a, log = TRUE) + treated,
        log_prior = stats::dnorm(p$mean_log_odds, -1, 1, log = TRUE) +
          stats::dnorm(p$log_odds_ratio, log = TRUE),
        log_likelihood_treatment = treated
      )
    },
    checked = TRUE
  )
}

# Revenue with zeros: the share of buyers and the log of what they spend.
hurdle_model <- function(n) {
  share <- binomial_model(n)
  size <- student(n, gaussian = TRUE)
  list(
    truth = function() c(share$truth(), size$truth()),
    data = function(p) {
      buyers <- share$data(p)
      if (any(buyers < 2)) {
        return(NULL)
      }
      values <- function(k, center, sigma) {
        center + sigma * stats::rnorm(buyers[k])
      }
      list(buyers = buyers, sizes = data.frame(
        g = rep(c("a", "b"), buyers), x = 0,
        y = c(
          values(1, p$mu_reference, p$sigma_reference),
          values(2, p$mu_reference + p$difference, p$sigma_treatment)
        )
      ))
    },
    run = function(data, sampler, seed) {
      one <- share$run(data$buyers, sampler, seed)
      two <- size$run(data$sizes, sampler, seed)
      for (name in c("stan_log_prior", "stan_log_lik")) {
        two[[name]] <- one[[name]] + two[[name]]
        one[[name]] <- NULL
      }
      c(one, two)
    },
    quantities = function(p, data) {
      one <- share$quantities(p, data$buyers)
      two <- size$quantities(p, data$sizes)
      a <- one$rate_reference * exp(p$mu_reference + p$sigma_reference^2 / 2)
      b <- one$rate_treatment *
        exp(p$mu_reference + p$difference + p$sigma_treatment^2 / 2)
      data.frame(
        mean_reference = a, difference_in_means = b - a,
        log_likelihood = one$log_likelihood + two$log_likelihood,
        log_prior = one$log_prior + two$log_prior,
        log_likelihood_treatment =
          one$log_likelihood_treatment + two$log_likelihood_treatment
      )
    },
    checked = TRUE
  )
}

# Counts -----------------------------------------------------------------------

count_model <- function(n, effect = NULL) {
  force(list(n, effect))
  shape <- defaults$count_phi_prior[["shape"]]
  scale <- defaults$count_phi_prior[["scale"]]
  priors <- best_priors(effect = effect$prior, center = prior_normal(1, 1))
  of_effect <- effect %||% normal_effect(1)
  list(
    truth = function() {
      list(
        mean_log_rate = stats::rnorm(1, 1, 1),
        log_rate_ratio = of_effect$draw(),
        overdispersion_reference = stats::rgamma(1, shape, scale),
        overdispersion_treatment = stats::rgamma(1, shape, scale)
      )
    },
    data = function(p) {
      rate <- exp(p$mean_log_rate + c(-1, 1) * p$log_rate_ratio / 2)
      over <- c(p$overdispersion_reference, p$overdispersion_treatment)
      y <- stats::rnbinom(
        2 * n,
        mu = rep(rate, each = n), size = 1 / rep(over, each = n)
      )
      # check_counts() refuses data without events.
      if (sum(y) > 0) y
    },
    run = function(data, sampler, seed) {
      index <- rep(1:2, each = n)
      points <- count_points(index, data, rep(0, 2 * n))
      arms <- data.frame(
        n = n, events = c(sum(data[1:n]), sum(data[n + 1:n])), exposure = n
      )
      stanfit <- run_count(
        count_stan_data(points, arms, priors, FALSE), sampler, seed
      )
      raw <- posterior::as_draws_df(as.array(stanfit))
      list(
        mean_log_rate = (raw[["eta[1]"]] + raw[["eta[2]"]]) / 2,
        log_rate_ratio = raw[["eta[2]"]] - raw[["eta[1]"]],
        overdispersion_reference = 1 / raw[["phi[1]"]],
        overdispersion_treatment = 1 / raw[["phi[2]"]],
        stan_log_prior = raw$lprior, stan_log_lik = raw$log_lik
      )
    },
    quantities = function(p, data) {
      rates <- cbind(
        exp(p$mean_log_rate - p$log_rate_ratio / 2),
        exp(p$mean_log_rate + p$log_rate_ratio / 2)
      )
      phi <- 1 / cbind(p$overdispersion_reference, p$overdispersion_treatment)
      arm <- function(k) {
        rowSums(matrix(vapply(data[(k - 1) * n + 1:n], function(y) {
          stats::dnbinom(y, mu = rates[, k], size = phi[, k], log = TRUE)
        }, numeric(nrow(p))), nrow(p)))
      }
      gamma_prior <- function(x) {
        shape * log(scale) - lgamma(shape) - (shape + 1) * log(x) - scale / x
      }
      data.frame(
        difference = rates[, 2] - rates[, 1],
        log_likelihood = arm(1) + arm(2),
        log_prior = stats::dnorm(p$mean_log_rate, 1, 1, log = TRUE) +
          of_effect$log_density(p$log_rate_ratio) +
          rowSums(gamma_prior(phi)),
        log_likelihood_treatment = arm(2)
      )
    },
    checked = TRUE
  )
}

# Survival ---------------------------------------------------------------------

# The beta process needs a curve to center its prior, which best_fit() takes
# from the pooled data. Here the curve is fixed: the same chance p of an event at
# each of five times, with the weight of half a unit that the package uses.
survival_model_check <- function(n, p = 0.2, steps = 5) {
  force(list(n, p, steps))
  weight <- defaults$survival_weight
  named <- function(m, arm) {
    stats::setNames(as.list(m), paste0("hazard_", arm, seq_len(steps)))
  }
  hazards <- function(p, arm) {
    as.matrix(p[paste0("hazard_", arm, seq_len(steps))])
  }
  list(
    truth = function() {
      draw <- function() stats::rbeta(steps, weight * p, weight * (1 - p))
      c(named(draw(), "reference"), named(draw(), "treatment"))
    },
    data = function(q) {
      one <- function(arm) {
        risk <- events <- numeric(steps)
        left <- n
        for (j in seq_len(steps)) {
          risk[j] <- left
          events[j] <- stats::rbinom(1, left, q[[paste0("hazard_", arm, j)]])
          left <- left - events[j]
        }
        data.frame(events, risk, prior = p, area = 0, moment = 0)
      }
      list(one("reference"), one("treatment"))
    },
    run = function(data, sampler, seed) {
      curve <- list(arms = data, tail = list(from = steps), horizon = steps)
      draws <- survival_draws(curve, sampler, seed, FALSE)
      columns <- function(k, arm) {
        step <- draws[[k]]$step
        stats::setNames(
          lapply(seq_len(steps), function(j) step[, j]),
          paste0("hazard_", arm, seq_len(steps))
        )
      }
      c(columns(1, "reference"), columns(2, "treatment"))
    },
    quantities = function(q, data) {
      curves <- lapply(c("reference", "treatment"), function(arm) {
        h <- hazards(q, arm)
        left <- 1 - h
        for (j in seq_len(steps)[-1]) left[, j] <- left[, j - 1] * (1 - h[, j])
        left
      })
      # Area under a curve that falls at the end of each unit of time.
      area <- function(s) 1 + rowSums(s[, -steps, drop = FALSE])
      log_lik <- function(k, arm) {
        step_density(
          hazards(q, arm), data[[k]]$events, data[[k]]$risk - data[[k]]$events
        )
      }
      data.frame(
        difference = area(curves[[2]]) - area(curves[[1]]),
        survival_difference = curves[[2]][, steps] - curves[[1]][, steps],
        log_likelihood = log_lik(1, "reference") + log_lik(2, "treatment"),
        log_likelihood_treatment = log_lik(2, "treatment")
      )
    },
    checked = FALSE
  )
}

# The errors of the two centers, about as large as the standard errors that 20
# rows leave when sigma is 1.5, and correlated as those of the covariates are.
errors <- matrix(c(0.09, 0.04, 0.04, 0.16), 2)

# The position of a design sets its seeds, so new ones go last.
designs <- list(
  "Student-t, 5 rows" = student(5),
  "Student-t, 20 rows" = student(20),
  "Student-t, 200 rows" = student(200),
  "Student-t, 5 rows, covariate" = student(5, covariate = TRUE),
  "Student-t, 20 rows, covariate" = student(20, covariate = TRUE),
  "Student-t, 200 rows, covariate" = student(200, covariate = TRUE),
  "lognormal, 20 rows" = student(20, gaussian = TRUE),
  "lognormal, 20 rows, covariate" =
    student(20, covariate = TRUE, gaussian = TRUE),
  "hurdle, 20 rows" = hurdle_model(20),
  "binomial, 20 rows" = binomial_model(20),
  "count, 20 rows" = count_model(20),
  "survival, 20 rows" = survival_model_check(20),
  "control: wrong prior" = student(20, widen = 2),
  "control: ignored rows" = student(20, ignore = 5),
  "Student-t, 20 rows, narrow prior" = student(20, effect = normal_effect(0.1)),
  "Student-t, 20 rows, mixture prior" =
    student(20, effect = mixture_effect(0.5, 0.05, weight = 0.5)),
  "Student-t, 20 rows, narrow prior and errors" =
    student(20, effect = normal_effect(0.1), errors = errors),
  "Student-t, 20 rows, covariate and errors" = student(
    20,
    covariate = TRUE, effect = normal_effect(0.5), errors = errors
  ),
  "one group, 20 rows, narrow prior and error" =
    one_group_model(20, normal_effect(0.1), error = 0.09),
  "count, 20 rows, narrow prior" = count_model(20, normal_effect(0.1))
)

# Runs -------------------------------------------------------------------------

# Smallest effective sample size over 19 quantiles (Talts et al., 2018, p. 9),
# the bulk and the tail (Sailynoja et al., 2022, appendix A, p. 20).
smallest_ess <- function(draws, chains) {
  each <- vapply(draws, function(x) {
    if (!all(is.finite(x)) || stats::sd(x) == 0) {
      return(Inf)
    }
    x <- matrix(x, ncol = chains)
    min(
      posterior::ess_quantile(x, (1:19) / 20), posterior::ess_bulk(x),
      posterior::ess_tail(x)
    )
  }, numeric(1))
  min(each)
}

one <- function(seed, design) {
  repeat {
    truth <- design$truth()
    data <- design$data(truth)
    if (!is.null(data)) break
  }
  iter <- 2000
  repeat {
    sampler <- best_sampler(iter = iter, warmup = 1000, cores = 1)
    draws <- design$run(data, sampler, seed)
    ess <- smallest_ess(draws, sampler$chains)
    if (ess >= 2 * n_ranks || iter >= 16000) break
    iter <- 1000 + 2 * (iter - 1000)
  }
  kept <- round(seq(1, length(draws[[1]]), length.out = n_ranks))
  draws <- as.data.frame(lapply(draws, function(x) x[kept]))
  parameters <- names(truth)
  true <- as.data.frame(truth)
  derived <- design$quantities(draws[parameters], data)
  if (design$checked) {
    # The densities written here are those that Stan samples, up to a constant.
    gap <- function(a, b) diff(range(a - b))
    stopifnot(
      gap(derived$log_prior, draws$stan_log_prior) < 1e-6,
      gap(derived$log_likelihood, draws$stan_log_lik) < 1e-5
    )
  }
  mine <- cbind(draws[parameters], derived)
  true <- cbind(true, design$quantities(true, data))
  if (!is.null(draws$reported)) {
    mine$reported <- draws$reported
    true$reported <- true$difference
  }
  # Ties are broken at random (Modrak et al., 2025, sec. 1.2, p. 463).
  ranks <- vapply(names(mine), function(v) {
    below <- sum(mine[[v]] < true[[v]])
    below + sample.int(sum(mine[[v]] == true[[v]]) + 1, 1) - 1
  }, numeric(1))
  ranks <- ranks[vapply(mine, function(x) all(is.finite(x)), logical(1))]
  c(ranks, .ess = ess, .capped = ess < 2 * n_ranks)
}

# The gamma statistic -----------------------------------------------------------

at <- seq_len(n_ranks) / (n_ranks + 1)
# Smallest two-sided binomial probability of the ECDF at the 127 points
# (Sailynoja et al., 2022, eq. 13). `counts` holds the values up to each point.
gamma_of <- function(counts, n) {
  2 * min(
    stats::pbinom(counts, n, at), 1 - stats::pbinom(counts - 1, n, at)
  )
}
counts_of <- function(ranks) cumsum(tabulate(ranks + 1, n_ranks + 1))[-128]
# The statistic when the ranks of n experiments are uniform.
uniform_gammas <- function(n) {
  set.seed(22)
  replicate(20000, gamma_of(counts_of(
    sample.int(n_ranks + 1, n, replace = TRUE) - 1
  ), n))
}

simulate <- function(name, experiments, seed) {
  started <- Sys.time()
  runs <- do.call(rbind, run_experiments(
    experiments, one, seed,
    design = designs[[name]]
  ))
  n <- nrow(runs)
  uniform <- uniform_gammas(n)
  quantities <- setdiff(colnames(runs), c(".ess", ".capped"))
  table <- do.call(rbind, lapply(quantities, function(q) {
    counts <- counts_of(runs[, q])
    gamma <- gamma_of(counts, n)
    bins <- tabulate(runs[, q] %/% 8 + 1, 16)
    data.frame(
      design = name, quantity = q, experiments = n, gamma = gamma,
      p_value = mean(uniform <= gamma * (1 + 1e-9)), p_holm = NA,
      chisq_p = stats::chisq.test(bins)$p.value,
      largest_gap = max(abs(counts / n - at)), gap_mcse = sqrt(0.25 / n),
      smallest_ess = min(runs[, ".ess"]), capped = sum(runs[, ".capped"])
    )
  }))
  # The difference after the stretch is no draw of the model: no test.
  tested <- table$quantity != "reported"
  table$p_holm[tested] <- stats::p.adjust(table$p_value[tested], "holm")
  message(sprintf(
    "%-32s smallest p %.4f, after Holm %.4f (%.0f s)", name,
    min(table$p_value[tested]), min(table$p_holm, na.rm = TRUE),
    as.numeric(Sys.time() - started, units = "secs")
  ))
  curves <- do.call(rbind, lapply(quantities, function(q) {
    data.frame(
      design = name, quantity = q,
      t(stats::setNames(counts_of(runs[, q])[shown], paste0("at_", shown)))
    )
  }))
  list(table = table, curves = curves)
}

shown <- seq(4, 124, by = 4)
first <- lapply(seq_along(designs), function(j) {
  simulate(names(designs)[j], experiments, 100 + j)
})
table <- do.call(rbind, lapply(first, `[[`, "table"))
utils::write.csv(table, "inst/validation/sbc.csv", row.names = FALSE)

lowest <- tapply(table$p_holm, table$design, min, na.rm = TRUE)
again <- names(lowest)[lowest < 0.05 & !grepl("^control", names(lowest))]
repeated <- lapply(again, function(name) {
  simulate(name, 10 * experiments, 7000 + match(name, names(designs)))$table
})
utils::write.csv(
  if (length(repeated) > 0) do.call(rbind, repeated) else table[0, ],
  "inst/validation/sbc-repeat.csv",
  row.names = FALSE
)

band <- pit_band(experiments, shown / (n_ranks + 1), n_sims = 10000)
limits <- function(side, name) {
  data.frame(
    design = "band", quantity = name,
    t(stats::setNames(
      round(experiments * (side + shown / (n_ranks + 1))), paste0("at_", shown)
    ))
  )
}
utils::write.csv(
  rbind(
    do.call(rbind, lapply(first, `[[`, "curves")), limits(band$lower, "lower"),
    limits(band$upper, "upper")
  ),
  "inst/validation/sbc-ecdf.csv",
  row.names = FALSE
)

# References -------------------------------------------------------------------
#
# Holm, S. (1979). A simple sequentially rejective multiple test procedure.
# Scandinavian Journal of Statistics, 6(2), 65-70.
#
# Modrak, M., Moon, A. H., Kim, S., Burkner, P., Huurre, N., Faltejskova, K.,
# Gelman, A., & Vehtari, A. (2025). Simulation-based calibration checking for
# Bayesian computation: The choice of test quantities shapes sensitivity.
# Bayesian Analysis, 20(2), 461-488. https://doi.org/10.1214/23-BA1404
#
# Sailynoja, T., Burkner, P.-C., & Vehtari, A. (2022). Graphical test for
# discrete uniformity and its applications in goodness-of-fit evaluation and
# multiple sample comparison. Statistics and Computing, 32, 32.
# https://doi.org/10.1007/s11222-022-10090-6
#
# Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A. (2018).
# Validating Bayesian inference algorithms with simulation-based calibration.
# arXiv. https://doi.org/10.48550/arXiv.1804.06788
