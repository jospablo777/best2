# The functions around best_fit(): each one makes a statistical claim, and
# here the claim meets experiments with a known truth.
#
# Aims. Check the intervals, error rates, stated probabilities and alarms of
#   about 40 functions.
# Data-generating mechanisms. One per claim, described in a comment above
#   it. Claims named `*_detected` and the negative controls use data with a
#   planted problem.
# Estimands. The quantity that each function reports.
# Methods. The function with its defaults, on fits with two chains of 1,000
#   draws after 1,000 of warmup. Vehtari et al. (2021, pp. 671-672) ask for
#   four chains to diagnose one analysis; here thousands of fits are
#   averaged and a bad chain would show as a wrong rate.
# Performance measures. One number per claim, `value`, with its MCSE: the
#   share of intervals that hold the truth, the share of alarms, or the gap
#   between a stated and a real probability. The MCSE of a gap that is the
#   largest of several is that of the one chosen.
# Number of experiments. It depends on the claim: 4,000 where one takes
#   milliseconds (MCSE of 95%: 0.35 points), 1,000 to 2,000 where it needs
#   fits (0.7 to 0.5 points), against limits 2.5 points away (scenario
#   "functions" of inference-tolerances.csv, written before the first run).
#
#   Rscript validation/inference-functions.R [scale] [claims...]
# Results: inst/validation/inference-functions.csv. `scale` multiplies the
# number of experiments (default 1). Naming studies runs only those and
# updates their rows.
#
# Depends: fit binomial count lognormal survival shrink R/aggregate.R R/aa.R
# Depends: R/assumptions.R R/calibrate.R R/check.R R/check-data.R
# Depends: R/check-interaction.R R/check-interference.R R/check-overlap.R
# Depends: R/check-stability.R R/decide.R R/decide-metrics.R R/design.R
# Depends: R/exposure.R R/frequentist.R R/independence.R R/looks.R R/monitor.R
# Depends: R/notes.R R/paired.R R/pairs.R R/plan.R R/power.R R/predict.R
# Depends: R/quantile-effects.R R/rank.R R/ratings.R R/ratio.R R/simulate.R
# Depends: R/mcse.R R/surrogate.R R/switchback.R R/uptake.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

arguments <- commandArgs(trailingOnly = TRUE)
scale <- as.numeric(c(arguments, 1)[1])
cores <- max(1, parallel::detectCores() - 2)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
quick <- best_sampler(chains = 2, iter = 2000, warmup = 1000, cores = 1)

# Runs `one(seed)` for many seeds and binds the named vectors it returns.
repeat_experiments <- function(n, one) {
  do.call(rbind, run_experiments(ceiling(n * scale), one, 2027))
}

# `measured` holds a value and its MCSE.
claim <- function(quantity, measured, experiments) {
  data.frame(
    quantity = quantity, value = measured[[1]], mcse = measured[[2]],
    experiments = experiments
  )
}
# MCSE of a share p of n experiments.
share_of <- function(p, n) c(p, sqrt(p * (1 - p) / n))

# One claim per column: the share of experiments where it held.
shares <- function(runs) {
  do.call(rbind, lapply(colnames(runs), function(name) {
    claim(name, mean_mcse(runs[, name]), nrow(runs))
  }))
}

inside <- function(truth, lower, upper) lower <= truth & truth <= upper

# Largest gap between stated probabilities and frequencies, over five bins
# with the same number of cases.
calibration_gap <- function(stated, happened) {
  bin <- ceiling(5 * rank(stated, ties.method = "first") / length(stated))
  gaps <- vapply(split(stated - happened, bin), mean_mcse, numeric(2))
  abs(gaps[, which.max(abs(gaps[1, ]))])
}

normal_fit <- function(y, arm, ...) {
  quiet(best_fit(
    data.frame(y = y, arm = arm), y, arm,
    reference = "a", sampler = quick, seed = 1, ...
  ))
}
# The gap between two shares of independent simulations.
share_gap <- function(p, n_p, q, n_q) {
  c(abs(p - q), sqrt(p * (1 - p) / n_p + q * (1 - q) / n_q))
}
two_arms <- function(n) rep(c("a", "b"), each = n)

studies <- list(
  # Half of the units take the offer. They start 0.5 higher than the rest, and
  # the treatment adds 0.3.
  uptake = function() {
    shares(repeat_experiments(4000, function(seed) {
      n <- 500
      offer <- rep(0:1, each = n)
      willing <- stats::rbinom(2 * n, 1, 0.5)
      took <- willing * offer
      y <- stats::rnorm(2 * n) + 0.5 * willing + 0.3 * took
      r <- best_uptake(data.frame(offer, took, y), y, offer, took,
        draws = 4000, seed = seed
      )
      c(uptake_coverage = inside(0.3, r$lower[3], r$upper[3]))
    }))
  },
  # 30 pairs whose values correlate 0.7, and a difference of half an SD.
  pair = function() {
    shares(repeat_experiments(1000, function(seed) {
      n <- 30
      shared <- sqrt(0.7) * stats::rnorm(n)
      data <- data.frame(
        id = rep(seq_len(n), 2), arm = two_arms(n),
        y = rep(shared, 2) + sqrt(0.3) * stats::rnorm(2 * n) +
          rep(c(0, 0.5), each = n)
      )
      fit <- quiet(best_fit(data, y, arm,
        reference = "a", pair = id, sampler = quick, seed = seed
      ))
      hdi <- compute_interval(fit$draws$difference, 0.95, "hdi")
      c(pair_coverage = inside(0.5, hdi[1], hdi[2]))
    }))
  },
  # Fifty ratings per arm; the truth is a net share of 8.8 points.
  ratings = function() {
    old <- c(0.10, 0.10, 0.20, 0.35, 0.25)
    new <- c(0.12, 0.06, 0.12, 0.30, 0.40)
    order <- rating_order(t(old), t(new))
    truth <- order$higher - order$lower
    shares(repeat_experiments(4000, function(seed) {
      data <- data.frame(arm = two_arms(50), stars = c(
        sample(1:5, 50, TRUE, old), sample(1:5, 50, TRUE, new)
      ))
      r <- best_ratings(data, stars, arm, draws = 4000, seed = seed)
      c(ratings_coverage = inside(truth, r$lower_limit[1], r$upper_limit[1]))
    }))
  },
  # Four rows per user that have nothing in common but the user.
  clusters = function() {
    shares(repeat_experiments(4000, function(seed) {
      user <- rep(1:400, each = 4)
      y <- stats::rlnorm(1600) * stats::rbinom(1600, 1, 0.05)
      test <- design_effect(y, c("a", "b")[user %% 2 + 1], user)
      c(cluster_false_alarm = test$z > stats::qnorm(0.999))
    }))
  },
  # What best_fit() says about the design. Healthy data have one row per user,
  # groups assigned with a coin and a covariate from before. The others have
  # users with several rows, independent or alike (correlation 0.2), a group
  # that lost 10% of its users, or a covariate that the treatment moved.
  notes = function() {
    shares(repeat_experiments(2000, function(seed) {
      coin <- function(n) sample(c("a", "b"), n, replace = TRUE)
      table <- function(arm, y, ...) {
        data.frame(
          arm = arm, y = y, age = sample(18:90, length(y), replace = TRUE),
          country = sample(1:40, length(y), replace = TRUE), ...
        )
      }
      said <- function(data, ...) {
        fit <- quiet(best_fit(data, y, arm,
          reference = "a", sampler = quick, seed = 1, ...
        ))
        best_notes(fit)$class
      }
      healthy <- table(coin(1000), stats::rnorm(1000), user = 1:1000)
      healthy$before <- 0.5 * healthy$y + stats::rnorm(1000)
      user <- rep(1:400, each = 5)
      arm <- coin(400)[user]
      independent <- table(arm, stats::rnorm(2000), user = user)
      alike <- independent
      alike$y <- sqrt(0.2) * stats::rnorm(400)[user] + sqrt(0.8) * alike$y
      lost <- rep(c("a", "b"), each = 5000)
      lost <- lost[lost == "a" | stats::runif(1e4) > 0.1]
      lost <- table(lost, stats::rnorm(length(lost)))
      moved <- table(two_arms(1000), stats::rnorm(2000))
      moved$during <- 0.5 * moved$y + stats::rnorm(2000) +
        0.3 * (moved$arm == "b")
      # The change brings people back, and nobody is missing.
      back <- data.frame(user = 1:2000, arm = coin(2000))
      back <- back[rep(1:2000, ifelse(back$arm == "a", 2, 3)), ]
      ratio <- best_check_data(back, arm, unit = user)
      c(
        notes_false_alarm = length(said(healthy, covariates = before)) > 0,
        notes_units_false_alarm =
          "best2_warning_repeated_units" %in% said(independent),
        notes_units_detected =
          "best2_warning_repeated_units" %in% said(alike),
        notes_sizes_detected = "best2_message_group_sizes" %in% said(lost),
        notes_covariate_detected =
          "best2_message_covariate_moved" %in%
            said(moved, covariates = during),
        sample_ratio_by_unit_false_alarm =
          ratio$status[ratio$check == "sample_ratio"] == "warning"
      )
    }))
  },
  # Four looks at an effect that doesn't change.
  drift = function() {
    shares(repeat_experiments(4000, function(seed) {
      estimate <- cumsum(stats::rnorm(4, 0.2)) / 1:4
      half <- stats::qnorm(0.975) / sqrt(1:4)
      drift <- look_drift(tibble::tibble(
        median = estimate, lower = estimate - half, upper = estimate + half,
        fraction = 1:4 / 4, arm = NA_character_
      ))
      c(drift_false_alarm = drift$p < 0.01)
    }))
  },
  # Sessions per user differ, and so does each user's chance to buy, so
  # sessions of one user are alike.
  ratio = function() {
    shares(repeat_experiments(4000, function(seed) {
      n <- 1000
      arm <- two_arms(n)
      rate <- ifelse(arm == "a", 0.1, 0.12)
      sessions <- 1 + stats::rpois(2 * n, 4)
      own <- stats::rbeta(2 * n, 10 * rate, 10 * (1 - rate))
      users <- data.frame(
        arm = arm, sessions = sessions,
        orders = stats::rbinom(2 * n, sessions, own)
      )
      r <- quiet(best_ratio(users, orders, sessions, arm))
      c(ratio_coverage = inside(0.02, r$lower, r$upper))
    }))
  },
  # Ten rows per user, with half of the variance between users.
  aggregate = function() {
    shares(repeat_experiments(1000, function(seed) {
      users <- 200
      own <- rep(c(0, 0.2), each = users) + stats::rnorm(2 * users)
      id <- rep(seq_len(2 * users), each = 10)
      visits <- data.frame(
        user = id, arm = two_arms(users)[id],
        y = own[id] + stats::rnorm(length(id))
      )
      per_user <- quiet(best_aggregate(visits, user, arm, y))
      held <- function(y, arm, truth) {
        draws <- normal_fit(y, arm)$draws$difference
        limits <- stats::quantile(draws, c(0.025, 0.975), names = FALSE)
        inside(truth, limits[1], limits[2])
      }
      c(
        aggregate_coverage = held(per_user$y, per_user$arm, 2),
        raw_rows_coverage = held(visits$y, visits$arm, 0.2)
      )
    }))
  },
  # The treatment acts on the long-term outcome only through the surrogates,
  # the case in which the index is valid.
  surrogate = function() {
    shares(repeat_experiments(1000, function(seed) {
      long <- function(w1, w2) {
        1 + 0.5 * w1 + 0.3 * w2 + stats::rnorm(length(w1))
      }
      past <- data.frame(w1 = stats::rnorm(5000), w2 = stats::rnorm(5000))
      past$long <- long(past$w1, past$w2)
      test <- data.frame(arm = two_arms(1000))
      test$w1 <- stats::rnorm(2000, ifelse(test$arm == "a", 0, 0.2))
      test$w2 <- stats::rnorm(2000, ifelse(test$arm == "a", 0, 0.1))
      test <- quiet(best_surrogate_index(past, test, "long", c("w1", "w2")))
      fit <- normal_fit(test$surrogate_index, test$arm)
      limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
      c(surrogate_coverage = inside(0.13, limits[[1]], limits[[2]]))
    }))
  },
  # Deciles of two normal arms with different spreads.
  quantiles = function() {
    runs <- repeat_experiments(1000, function(seed) {
      n <- 400
      data <- data.frame(
        arm = two_arms(n),
        y = c(stats::rnorm(n), stats::rnorm(n, 0.2, 1.4))
      )
      fit <- normal_fit(data$y, data$arm)
      q <- quiet(best_quantile_effects(fit, data))
      truth <- 0.2 + 0.4 * stats::qnorm(q$prob)
      c(
        quantile_model_coverage =
          mean(inside(truth, q$model_lower, q$model_upper)),
        quantile_data_coverage = mean(inside(truth, q$lower, q$upper)),
        quantile_band_coverage =
          all(inside(truth, q$band_lower, q$band_upper))
      )
    })
    shares(runs)
  },
  # The ROPE limit is the true difference, so declaring equivalence is an
  # error.
  frequentist = function() {
    shares(repeat_experiments(1000, function(seed) {
      n <- 200
      data <- data.frame(
        arm = two_arms(n),
        y = c(stats::rnorm(n), stats::rnorm(n, 0.4, 1.3))
      )
      fit <- normal_fit(data$y, data$arm, rope = 0.4)
      f <- quiet(best_frequentist(fit, data))
      held <- inside(0.4, f$lower, f$upper)
      c(
        welch_coverage = held[f$method == "Welch t"],
        yuen_coverage = held[f$method == "Yuen trimmed"],
        tost_error = f$p_equivalence[f$method == "Welch t"] < 0.05
      )
    }))
  },
  predictive_interval = function() {
    shares(repeat_experiments(1500, function(seed) {
      n <- 50
      data <- data.frame(
        arm = two_arms(n),
        y = c(stats::rt(n, 5), 1 + 2 * stats::rt(n, 5))
      )
      fit <- normal_fit(data$y, data$arm)
      drawn <- posterior_predict(fit)[, c(1, n + 1)]
      limits <- apply(drawn, 2, stats::quantile, c(0.025, 0.975))
      new <- c(stats::rt(1, 5), 1 + 2 * stats::rt(1, 5))
      c(
        predictive_interval_coverage =
          mean(inside(new, limits[1, ], limits[2, ]))
      )
    }))
  },
  # Effects drawn from the prior of the fit: stated probabilities must then
  # match frequencies exactly, apart from noise.
  rank = function() {
    runs <- repeat_experiments(1500, function(seed) {
      n <- 300
      arms <- c("a", "b", "c", "d")
      true <- c(0, stats::rnorm(3, 0, 0.12))
      data <- data.frame(
        arm = rep(arms, each = n),
        y = stats::rnorm(4 * n, rep(true, each = n))
      )
      fit <- quiet(best_fit(data, y, arm,
        reference = "a", sampler = quick, seed = 1, rope = 0.02,
        priors = best_priors(effect = prior_normal(0, 0.12))
      ))
      r <- quiet(best_rank(fit, fdr = 0.2))
      r <- r[match(arms, r$arm), ]
      chosen <- which(r$selected)
      false <- if (length(chosen) == 0) 0 else mean(true[chosen] <= 0.02)
      cbind(
        stated = r$p_best, happened = true == max(true), false = false
      )
    })
    rbind(
      claim(
        "rank_calibration", calibration_gap(runs[, 1], runs[, 2]),
        nrow(runs) / 4
      ),
      # The share is the same in the four rows of an experiment.
      claim(
        "rank_false_share", mean_mcse(runs[seq(1, nrow(runs), 4), 3]),
        nrow(runs) / 4
      )
    )
  },
  # Four arms that are versions of one idea: their true centers are normal
  # with an SD close to the standard error of each.
  pairs = function() {
    runs <- repeat_experiments(2000, function(seed) {
      n <- 200
      arms <- c("a", "b", "c", "d")
      true <- stats::rnorm(4, 0, 0.08)
      data <- data.frame(
        arm = rep(arms, each = n),
        y = stats::rnorm(4 * n, rep(true, each = n))
      )
      fit <- quiet(best_fit(data, y, arm,
        reference = "a", sampler = quick, seed = 1
      ))
      plain <- best_pairs(fit)
      pooled <- best_pairs(fit, pool = TRUE, seed = seed)
      truth <- true[match(plain$arm, arms)] - true[match(plain$versus, arms)]
      # The arm that looks best, against the mean of the other three.
      centers <- arm_centers(fit)
      best <- which.max(colMeans(centers))
      lead <- function(x) x[best] - mean(x[-best])
      set.seed(seed)
      pulled <- pool_arms(centers)
      c(
        all(inside(truth, plain$band_lower, plain$band_upper)),
        mean(inside(truth, pooled$lower, pooled$upper)),
        mean((pooled$median - truth)^2), mean((plain$median - truth)^2),
        lead(colMeans(pulled)) - lead(true),
        stats::sd(pulled[, best] - rowMeans(pulled[, -best])),
        lead(colMeans(centers)) - lead(true)
      )
    })
    value <- colMeans(runs)
    cat(
      "  Error of the winner without pooling, in posterior SDs:",
      signif(value[7] / value[6], 2), "\n"
    )
    rbind(
      claim("pairs_band_coverage", mean_mcse(runs[, 1]), nrow(runs)),
      claim("pairs_pooled_coverage", mean_mcse(runs[, 2]), nrow(runs)),
      claim(
        "pairs_pooled_error", ratio_mcse(runs[, 3], runs[, 4]), nrow(runs)
      ),
      claim(
        "pairs_pooled_winner_bias", ratio_mcse(runs[, 5], runs[, 6]),
        nrow(runs)
      )
    )
  },
  predictive_success = function() {
    runs <- repeat_experiments(4000, function(seed) {
      true <- stats::rnorm(1, 0, 0.2)
      y <- function(n) c(stats::rnorm(n), stats::rnorm(n, true))
      first <- y(200)
      more <- y(400)
      prior <- best_priors(effect = prior_normal(0, 0.2))
      now <- normal_fit(first, two_arms(200), rope = 0.05, priors = prior)
      end <- normal_fit(
        c(first, more), c(two_arms(200), two_arms(400)),
        rope = 0.05, priors = prior
      )
      c(
        quiet(best_predictive_success(now, 600))$better,
        mean(end$draws$difference > 0.05) > 0.95
      )
    })
    claim(
      "predictive_success_calibration",
      calibration_gap(runs[, 1], runs[, 2]), nrow(runs)
    )
  },
  power = function() {
    cases <- list(
      student = list(
        scenario = list("normal", n = 250, lift = 0.05, mean = 100, sd = 15),
        call = list(n = 250, difference = 5, sd = 15, rope = 1.5)
      ),
      binomial = list(
        scenario = list("conversion", n = 2000, lift = 0.4, rate = 0.1),
        call = list(
          n = 2000, difference = 0.04, rate = 0.1, rope = 0.01,
          family = "binomial"
        )
      ),
      count = list(
        scenario = list("orders", n = 800, lift = 0.2, mean = 2),
        call = list(
          n = 800, difference = 0.4, rate = 2, dispersion = 1, rope = 0.1,
          family = "count"
        )
      )
    )
    future::plan(future::multicore, workers = cores)
    on.exit(future::plan(future::sequential))
    sims <- ceiling(1000 * scale)
    do.call(rbind, lapply(names(cases), function(name) {
      case <- cases[[name]]
      stated <- quiet(do.call(best_power, c(
        case$call, list(n_sims = sims, sampler = quick, seed = 5)
      )))
      stated <- stated$probability[stated$decision == "better"]
      runs <- repeat_experiments(1000, function(seed) {
        # Far from the seeds of best_power(): close ones gave both sides the
        # same data sets, and a comparison that could not fail.
        data <- do.call(best_simulate, c(case$scenario, seed = 5e5 + seed))
        fit <- quiet(best_fit(data, y, arm,
          sampler = quick, seed = 1, family = case$call$family %||% "student"
        ))
        c(better = mean(fit$draws$difference > case$call$rope) > 0.95)
      })
      claim(
        paste0("power_gap_", name),
        share_gap(stated, sims, mean(runs[, 1]), nrow(runs)), nrow(runs)
      )
    }))
  },
  power_arms = function() {
    future::plan(future::multicore, workers = cores)
    on.exit(future::plan(future::sequential))
    difference <- c(0, 2, 5)
    stated <- quiet(best_power(
      n = 250, difference = difference, sd = 15, rope = 1.5,
      n_sims = ceiling(1000 * scale), sampler = quick, seed = 5
    ))
    runs <- repeat_experiments(1000, function(seed) {
      data <- best_simulate("normal",
        n = 250, lift = difference / 100, arms = c("a", "b", "c", "d"),
        seed = 5e5 + seed
      )
      fit <- quiet(best_fit(data, y, arm, sampler = quick, seed = 1))
      centers <- arm_centers(fit)
      ranks <- max.col(centers, ties.method = "first")
      c(
        colMeans(centers[, -1] - centers[, 1] > 1.5) > 0.95,
        which.max(tabulate(ranks, 4)) == 4
      )
    })
    real <- colMeans(runs)
    test <- attr(stated, "test")
    gaps <- mapply(
      share_gap, stated$probability[stated$decision == "better"], nrow(runs),
      real[1:3], nrow(runs)
    )
    rbind(
      claim(
        "power_gap_arms", gaps[, which.max(gaps[1, ])], nrow(runs)
      ),
      claim("power_gap_best", share_gap(
        test$probability[test$decision == "picks_best"], nrow(runs), real[[4]],
        nrow(runs)
      ), nrow(runs))
    )
  },
  plan_binomial = function() {
    future::plan(future::multicore, workers = cores)
    on.exit(future::plan(future::sequential))
    plan <- quiet(best_plan(y, arm,
      reference = "a", rope = 0.01, n = 8000, family = "binomial",
      looks = best_looks(4), baseline = rep(0:1, c(900, 100)), sampler = quick
    ))
    sims <- ceiling(2000 * scale)
    out <- quiet(best_power(
      difference = 0.01, rate = 0.1, plan = plan, n_sims = sims, seed = 9
    ))
    claim(
      "plan_binomial_false_ship",
      share_of(out$probability[out$decision == "better"], sims), sims
    )
  },
  plan_arms = function() {
    future::plan(future::multicore, workers = cores)
    on.exit(future::plan(future::sequential))
    plan <- quiet(best_plan(y, arm,
      reference = "a", rope = 0.1, n = 400, looks = best_looks(3), sd = 1,
      treatments = 3, baseline = c(-1, 0, 1),
      sampler = best_sampler(cores = 1)
    ))
    sims <- ceiling(1000 * scale)
    out <- quiet(best_power(
      difference = c(0.1, 0.1, 0.1), sd = 1, plan = plan, n_sims = sims,
      seed = 17
    ))
    test <- attr(out, "test")
    claim(
      "plan_arms_false_ship",
      share_of(test$probability[test$decision == "false_better"], sims), sims
    )
  },
  # Two success metrics and one guardrail. A false win: no success metric
  # moves. A false guardrail: the guardrail is exactly at its margin.
  metrics = function() {
    shares(repeat_experiments(1500, function(seed) {
      n <- 300
      arm <- two_arms(n)
      fit <- function(true, rope) {
        normal_fit(c(stats::rnorm(n), stats::rnorm(n, true)), arm, rope = rope)
      }
      role <- c(one = "success", two = "success", three = "guardrail")
      ships <- function(fits) {
        out <- quiet(best_decide_metrics(
          fits, role,
          margin = c(three = 0.2), alpha = 0.05
        ))
        attr(out, "decision") == "ship"
      }
      rope <- 0.1
      c(
        metrics_false_win = ships(list(
          one = fit(rope, rope), two = fit(rope, rope), three = fit(0, 0.2)
        )),
        metrics_false_guardrail = ships(list(
          one = fit(0.6, rope), two = fit(0.6, rope), three = fit(-0.2, 0.2)
        ))
      )
    }))
  },
  calibrate = function() {
    shares(repeat_experiments(1000, function(seed) {
      true <- stats::rnorm(80, 0.1, 0.3)
      past <- data.frame(
        test = as.character(1:80), lift = stats::rnorm(80, true, 0.3), se = 0.3
      )
      shrunk <- quiet(best_shrink(past, lift, se,
        label = test, effects = "nonparametric"
      ))
      again <- sample(80, 50)
      followup <- data.frame(
        test = past$test[again], lift = stats::rnorm(50, true[again], 0.2),
        se = 0.2
      )
      out <- quiet(best_calibrate(
        shrunk, followup, lift, se,
        label = test, level = 0.95
      ))
      rest <- setdiff(1:80, again)
      new <- stats::rnorm(30, true[rest], 0.2)
      row <- match(past$test[rest], out$label)
      c(calibrate_coverage = mean(inside(
        new, out$calibrated_lower[row], out$calibrated_upper[row]
      )))
    }))
  },
  launches = function() {
    runs <- repeat_experiments(1000, function(seed) {
      true <- 0.2 * stats::rt(200, 3)
      past <- data.frame(lift = stats::rnorm(200, true, 0.3), se = 0.3)
      shrunk <- quiet(best_shrink(past, lift, se,
        cost = 0.05, effects = "nonparametric", fdr = 0.1
      ))
      p <- shrunk$experiments$p_above_cost
      sweep <- best_threshold_sweep(shrunk, c(0.5, 0.7, 0.9))
      real <- vapply(sweep$threshold, function(t) {
        if (any(p >= t)) mean(true[p >= t] <= 0.05) else NA_real_
      }, numeric(1))
      launched <- shrunk$experiments$launch
      c(
        sweep$false_launch_rate, real,
        if (any(launched)) mean(true[launched] <= 0.05) else 0
      )
    })
    gap <- vapply(1:3, function(k) {
      difference <- runs[, k] - runs[, k + 3]
      mean_mcse(difference[!is.na(difference)])
    }, numeric(2))
    worst <- which.max(abs(gap[1, ]))
    rbind(
      claim("false_launch_gap", abs(gap[, worst]), nrow(runs)),
      claim("launch_fdr", mean_mcse(runs[, 7]), nrow(runs))
    )
  },
  design = function() {
    set.seed(4)
    gaps <- vapply(c(0.5, 1, 2, 3), function(z) {
      stated <- best_design(difference = z, se = 1)
      estimate <- stats::rnorm(4e6, z)
      found <- abs(estimate) > stats::qnorm(0.975)
      real <- c(
        mean(found), mean(estimate[found] < 0), mean(abs(estimate[found])) / z
      )
      stated <- unlist(stated[c("power", "type_s", "exaggeration")])
      relative_mcse <- c(
        sqrt((1 - real[1]) / real[1] / 4e6),
        sqrt((1 - real[2]) / real[2] / sum(found)),
        stats::sd(abs(estimate[found])) / real[3] / z / sqrt(sum(found))
      )
      # Type S errors under one in a thousand are too rare to compare.
      gap <- ifelse(real > 0.001, abs(stated / real - 1), 0)
      c(gap[which.max(gap)], relative_mcse[which.max(gap)])
    }, numeric(2))
    claim("design_gap", gaps[, which.max(gaps[1, ])], 4e6)
  },
  # Alarms on healthy experiments, and on experiments with a planted problem.
  alarms = function() {
    runs <- repeat_experiments(4000, function(seed) {
      n <- 4000
      data <- data.frame(
        arm = sample(c("a", "b"), n, TRUE),
        other = sample(c("a", "b"), n, TRUE),
        day = sample(10, n, TRUE), trigger = stats::runif(n) < 0.5,
        before = stats::rnorm(n), y = stats::rnorm(n)
      )
      both <- data$arm == "b" & data$other == "b"
      # The interaction has a standard error of 4 / sqrt(n).
      data$mixed <- data$y + 16 / sqrt(n) * both
      data$faded <- data$y + 0.5 * (data$arm == "b") * (11 - data$day) / 10
      uneven <- data.frame(
        arm = sample(c("a", "b"), 1e4, TRUE, c(0.47, 0.53))
      )
      c(
        interaction_false_alarm =
          quiet(best_check_interaction(data, y, arm, other))$p_value < 0.05,
        overlap_false_alarm =
          quiet(best_check_overlap(data, y, arm, other))$interacts,
        stability_false_alarm = any(attr(
          quiet(best_check_stability(data, y, arm, day)), "checks"
        )$status == "warning"),
        data_false_alarm = any(quiet(best_check_data(
          data, arm,
          trigger = trigger, outcome = y, time = day, covariates = before
        ))$status == "warning"),
        interaction_detected =
          quiet(best_check_interaction(data, mixed, arm, other))$p_value < 0.05,
        overlap_detected =
          quiet(best_check_overlap(data, mixed, arm, other))$interacts,
        stability_detected = any(attr(
          quiet(best_check_stability(data, faded, arm, day)), "checks"
        )$status == "warning"),
        data_detected =
          any(quiet(best_check_data(uneven, arm))$status == "warning")
      )
    })
    shares(runs)
  },
  # 15 days of 1,000 users per arm whose days are correlated. The effect is
  # constant, or starts at 1 SD and fades to 0.1 SD with a half-life of a day.
  exposure = function() {
    shares(repeat_experiments(2000, function(seed) {
      n <- 1000
      days <- -3:14
      visits <- expand.grid(user = seq_len(2 * n), day = days)
      visits$arm <- two_arms(n)[visits$user]
      habit <- stats::rnorm(2 * n)
      noise <- habit[visits$user] + stats::rnorm(nrow(visits))
      on <- visits$arm == "b" & visits$day >= 0
      visits$steady <- noise + 0.1 * on
      visits$fading <- noise + on * (0.1 + 0.9 * 0.5^visits$day)
      steady <- best_exposure(visits, steady, arm, user, day)
      fading <- best_exposure(visits, fading, arm, user, day)
      effect <- attr(fading, "effect")
      stays <- effect[effect$period == "lasting", ]
      c(
        exposure_false_alarm = attr(steady, "p_change") < 0.05,
        exposure_before_false_alarm = attr(steady, "p_before") < 0.01,
        exposure_detected = attr(fading, "p_change") < 0.05,
        exposure_settled_coverage = nrow(stays) == 1 &&
          inside(0.1, stays$lower, stays$upper)
      )
    }))
  },
  # Two weeks of one-hour blocks in one market. Waiting times have a daily and a
  # weekly pattern, the level of the market drifts from block to block, and the
  # effect of a switch arrives and leaves with a half-life of five minutes.
  switchback = function() {
    shares(repeat_experiments(1000, function(seed) {
      schedule <- best_switchback("2026-03-02",
        days = 14, hours = 1, seed = seed
      )
      late <- best_switchback("2026-03-02",
        days = 14, hours = 1, washout = 0.5, seed = seed
      )
      events <- 20000
      hours <- sort(stats::runif(events, 0, 336))
      block <- floor(hours) + 1
      on <- schedule$arm == "on"
      # Share of the change present at each moment.
      before <- c(FALSE, on)[block]
      since <- 60 * (hours - floor(hours))
      present <- on[block] + (before - on[block]) * 0.5^(since / 5)
      drift <- as.numeric(stats::arima.sim(
        list(ar = 0.6), 336,
        sd = 0.5
      ))
      pattern <- 2 * sin(2 * pi * hours / 24) + sin(2 * pi * hours / 168)
      trips <- data.frame(
        when = schedule$starts[1] + hours * 3600,
        wait = 10 + pattern + drift[block] + present +
          stats::rnorm(events, 0, 3)
      )
      held <- function(y) {
        fit <- quiet(best_fit(
          data.frame(y = y), y,
          reference = 0, sampler = quick, seed = 1
        ))
        limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
        inside(1, limits[[1]], limits[[2]])
      }
      read <- best_blocks(trips, wait, when, late)
      everything <- best_blocks(trips, wait, when, schedule)
      arm <- on[block]
      welch <- stats::t.test(trips$wait[arm], trips$wait[!arm])$conf.int
      c(
        switchback_coverage = held(read$difference),
        switchback_events_coverage = inside(1, welch[1], welch[2]),
        switchback_no_washout_coverage = held(everything$difference)
      )
    }))
  },
  # Rare conversions: 20 and 30 expected events in 20,000 visits per arm.
  rare = function() {
    runs <- repeat_experiments(2000, function(seed) {
      buyers <- stats::rbinom(2, 20000, c(0.001, 0.0015))
      fit <- quiet(best_fit(
        data.frame(arm = c("a", "b"), buyers = buyers, visits = 20000),
        buyers, arm,
        reference = "a", trials = visits, family = "binomial",
        sampler = quick, seed = 1
      ))
      limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
      c(
        mean(fit$draws$mu_reference) / 0.001 - 1,
        inside(0.0005, limits[[1]], limits[[2]])
      )
    })
    rbind(
      claim("rare_rate_error", mean_mcse(runs[, 1]), nrow(runs)),
      claim("rare_coverage", mean_mcse(runs[, 2]), nrow(runs))
    )
  },
  interference = function() {
    shares(repeat_experiments(1000, function(seed) {
      units <- normal_fit(
        c(stats::rnorm(400), stats::rnorm(400, 0.3)), two_arms(400)
      )
      clusters <- normal_fit(
        c(stats::rnorm(60, 0, 0.4), stats::rnorm(60, 0.3, 0.4)), two_arms(60)
      )
      c(
        interference_false_alarm =
          quiet(best_check_interference(units, clusters))$interference
      )
    }))
  },
  # Data that each family describes, so every warning is a false alarm.
  healthy_fits = function() {
    families <- c(
      normal = "student", skewed = "lognormal", revenue = "hurdle",
      conversion = "binomial", orders = "count"
    )
    rates <- do.call(rbind, lapply(names(families), function(name) {
      runs <- repeat_experiments(600, function(seed) {
        data <- best_simulate(name, n = 1000, lift = 0.05, seed = seed)
        fit <- quiet(best_fit(data, y, arm,
          family = families[[name]], seed = 1,
          sampler = best_sampler(cores = 1)
        ))
        check <- quiet(best_check(fit, data))
        c(
          any(check$status == "warning"),
          any(quiet(best_assumptions(fit))$status == "warning")
        )
      })
      cat("  ", name, signif(colMeans(runs), 2), "\n")
      colMeans(runs)
    }))
    sims <- ceiling(600 * scale)
    rbind(
      claim("check_false_alarm", share_of(max(rates[, 1]), sims), sims),
      claim("assumptions_false_alarm", share_of(max(rates[, 2]), sims), sims)
    )
  },
  aa = function() {
    shares(repeat_experiments(200, function(seed) {
      data <- data.frame(y = stats::rlnorm(2000, 2, 0.5))
      out <- quiet(best_aa(data, y, n_sims = 200, seed = seed))
      c(aa_false_positive = out$false_positive_rate)
    }))
  }
)

path <- "inst/validation/inference-functions.csv"
wanted <- if (length(arguments) > 1) arguments[-1] else names(studies)
limits <- utils::read.csv("inst/validation/inference-tolerances.csv")
limits <- limits[limits$scenario == "functions", ]
results <- if (file.exists(path)) utils::read.csv(path)
if (!"mcse" %in% names(results)) results <- NULL
for (name in wanted) {
  seconds <- system.time(rows <- studies[[name]]())[["elapsed"]]
  row.names(rows) <- NULL
  limit <- limits[match(rows$quantity, limits$quantity), ]
  rows$function_group <- name
  ok <- rows$value >= limit$lower & rows$value <= limit$upper
  cat(sprintf(
    "%-32s %7.4f in [%.4f, %.4f] %s\n", rows$quantity, rows$value,
    limit$lower, limit$upper, ifelse(ok, "", "OUTSIDE")
  ), sep = "")
  cat("  (", name, ", ", round(seconds), " s)\n", sep = "")
  results <- rbind(results[!results$quantity %in% rows$quantity, ], rows)
  results <- results[results$function_group %in% names(studies), ]
  results <- results[order(match(results$function_group, names(studies))), ]
  if (scale >= 1) utils::write.csv(results, path, row.names = FALSE)
}

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and
# duals. Cambridge University Press.
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat
# for assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
