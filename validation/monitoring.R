# Looking every day: error rates and sample sizes of the ways to stop a test.
#
# Aims. Measure what happens when a test is read every day with the rule meant
#   for one analysis, when looks are added to a plan, and when a test stops for
#   futility, next to plans that control the error.
# Data-generating mechanisms. Normal outcomes with an SD of 1, 1,000 rows per
#   arm that arrive in equal parts over 20 or 30 days, and a ROPE of 0.1. The
#   true difference is 0, 0.1 (the limit of the ROPE, where shipping is an
#   error) or 0.3.
# Estimand. The decision of the test.
# Methods. `one look`: best_decide() at the end. `every day`: the same rule each
#   day until it decides. `plan, 4 looks`: best_looks(4), O'Brien-Fleming
#   spending (Lan & DeMets, 1983), which is the frequentist group-sequential
#   test on the same boundaries. `plan, every day`: the same spending function
#   read every day, as best_monitor() does when looks are added. `plan and
#   peeks`: the plan, and the 95% rule on the days between its looks. `plan,
#   futility`: the plan, stopped when its predictive probability of success is
#   below 5%. `Bayes factor`: best_looks(type = "bayes_factor") every day, with
#   a prior of SD 0.3. `mSPRT`: the mixture sequential test of Johari et al.
#   (2017, eq. 11) for the same limit with the same SD, every day, two-sided at
#   5%.
#   The posterior of the difference is normal with the sample estimate and its
#   standard error, which is what the models give with these sizes. The row
#   `every day, fits` repeats that strategy with best_fit() and best_decide().
# Performance measures. Share of tests that ship and that stop for any reason
#   before the end, and expected rows per arm.
# Number of experiments. 20,000 per cell: the MCSE of 2.5% is 0.1 points,
#   against a limit of 3.75% (scenario "monitoring" of
#   inference-tolerances.csv). 500 for the strategy with fits (MCSE 2.2
#   points at most).
#
#   Rscript validation/monitoring.R
# Results: inst/validation/monitoring.csv
#
# Depends: fit R/looks.R R/plan.R R/decide.R R/bayes-factor.R R/monitor.R
# Depends: R/mcse.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
rope <- 0.1
rows <- 1000

# Each rule takes the estimates and standard errors of the days, and gives the
# day of the first decision and whether it ships.
first_of <- function(ship, other) {
  day <- which(ship | other)[1]
  if (is.na(day)) c(NA, FALSE) else c(day, ship[day])
}
zones <- function(estimate, se, threshold) {
  list(
    ship = stats::pnorm((estimate - rope) / se) > threshold,
    harm = stats::pnorm((estimate + rope) / se) < 1 - threshold,
    same = stats::pnorm((rope - estimate) / se) -
      stats::pnorm((-rope - estimate) / se) > threshold
  )
}
spending_z <- function(fractions) {
  spent <- spending("obrien-fleming", fractions, 0.025)
  spending_boundaries(fractions, diff(c(0, spent)), "two")
}

strategies <- function(days) {
  fractions <- seq_len(days) / days
  planned <- round(days * (1:4) / 4)
  z4 <- spending_z(planned / days)
  every <- spending_z(fractions)
  last <- function(x) seq_along(x) == length(x)
  # The action of best_monitor() at each look.
  plan <- function(estimate, se, z, at) {
    e <- estimate[at]
    s <- se[at]
    action <- look_action(
      stats::pnorm((e - rope) / s), stats::pnorm((-rope - e) / s),
      stats::pnorm(z), "two", "higher",
      final = last(e), equivalence = TRUE
    )
    out <- first_of(action == "ship", !action %in% c("ship", "continue"))
    c(at[out[1]], out[2])
  }
  list(
    "one look" = function(e, s) {
      c(days, zones(e[days], s[days], 0.95)$ship)
    },
    "every day" = function(e, s) {
      now <- zones(e, s, 0.95)
      first_of(now$ship, now$harm | now$same)
    },
    "plan, 4 looks" = function(e, s) plan(e, s, z4, planned),
    "plan, every day" = function(e, s) plan(e, s, every, seq_len(days)),
    "plan and peeks" = function(e, s) {
      z <- rep(stats::qnorm(0.95), days)
      z[planned] <- z4
      plan(e, s, z, seq_len(days))
    },
    "plan, futility" = function(e, s) {
      out <- plan(e, s, z4, planned)
      early <- planned[-4]
      # Estimate at the end given the present one, under a flat prior.
      spread <- sqrt(s[early]^2 - s[days]^2)
      success <- stats::pnorm(
        (e[early] - rope - z4[4] * s[days]) / spread
      )
      stop <- early[success < 0.05][1]
      if (!is.na(stop) && (is.na(out[1]) || stop < out[1])) c(stop, 0) else out
    },
    "Bayes factor" = function(e, s) {
      bf <- bf_at_limits(e, s^2, 0.3, c(-rope, rope), "higher")
      first_of(bf$ship > log(40), bf$harm > log(40))
    },
    mSPRT = function(e, s) {
      crossed <- log_bf10_normal(e - rope, s^2, 0.3) > log(20)
      first_of(crossed & e > rope, crossed & e < rope)
    }
  )
}

rules <- list("20" = strategies(20), "30" = strategies(30))

one <- function(i, days, difference) {
  n <- round(rows * seq_len(days) / days)
  steps <- diff(c(0, n))
  # The sum of each day, for both arms at once.
  total <- cumsum(stats::rnorm(days, steps * difference, sqrt(2 * steps)))
  estimate <- total / n
  se <- sqrt(2 / n)
  vapply(rules[[as.character(days)]], function(rule) rule(estimate, se), numeric(2))
}

with_fits <- function(i, days, difference) {
  withr::local_options(best2.peeking = FALSE)
  data <- data.frame(
    g = rep(c("a", "b"), rows),
    y = stats::rnorm(2 * rows, rep(c(0, difference), rows))
  )
  for (day in seq_len(days)) {
    fit <- quiet(best_fit(data[seq_len(2 * rows * day / days), ], y, g,
      reference = "a", rope = rope, family = "mean", seed = 1,
      sampler = best_sampler(cores = 1)
    ))
    decision <- quiet(best_decide(fit))$decision
    if (decision != "undecided") break
  }
  c(if (decision == "undecided") NA else day, decision == "better")
}

summarise <- function(runs, days) {
  day <- ifelse(is.na(runs[1, ]), days, runs[1, ])
  data.frame(
    experiments = ncol(runs), measure("ship", share_mcse(runs[2, ])),
    measure("stopped_early", share_mcse(day < days)),
    measure("expected_rows", mean_mcse(rows * day / days))
  )
}
results <- list()
for (days in c(20, 30)) {
  for (difference in c(0, 0.1, 0.3)) {
    runs <- simplify2array(run_experiments(20000, one, 40 + length(results),
      days = days, difference = difference
    ))
    for (name in dimnames(runs)[[2]]) {
      results[[length(results) + 1]] <- data.frame(
        strategy = name, days = days, difference = difference,
        summarise(runs[, name, ], days)
      )
    }
    if (days == 20) {
      runs <- simplify2array(run_experiments(500, with_fits, 60,
        days = days, difference = difference
      ))
      results[[length(results) + 1]] <- data.frame(
        strategy = "every day, fits", days = days, difference = difference,
        summarise(runs, days)
      )
    }
  }
}
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/monitoring.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2017). Peeking at A/B tests:
# Why it matters, and what to do about it. In Proceedings of the 23rd ACM SIGKDD
# International Conference on Knowledge Discovery and Data Mining (pp.
# 1517-1525). https://doi.org/10.1145/3097983.3097992
#
# Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries for
# clinical trials. Biometrika, 70(3), 659-663.
# https://doi.org/10.1093/biomet/70.3.659
