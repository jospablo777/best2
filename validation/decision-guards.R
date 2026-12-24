# Do the decision guards from the industry literature work?
#
# Aims. Check four claims about decisions: what optional stopping does to a
#   flat-prior rule and to a Bayes factor, the false positive risk, the
#   centring of covariates with three arms, and the Bayes factors of fitted
#   draws.
# Data-generating mechanisms. 1: pairs of normal outcomes without effect, up
#   to 1,000, looked at after every pair (setting A of Schultzberg &
#   Franberg, 2026, scaled down). 2: none. 3: a fixed population of 2,000
#   units in three arms whose covariate has another slope in each (Zhang et
#   al., 2026, sec. 6), assigned at random. 4: normal data with a difference
#   of 0.15 SD.
# Estimands. 1: the share of tests without effect that ever declare a
#   winner. 2: the risk of Kohavi et al. (2022, table 2). 3: the false
#   positives and the empirical SE of the adjusted estimate. 4: the log
#   Bayes factor of the closed form.
# Methods. 1: P(B > A) > 0.95 with a flat prior, and the Bayes factor of
#   best_bayes_factor() above 1 / (2 alpha) = 10. 2:
#   best_false_positive_risk(). 3: lin_regression() centred at the two
#   compared arms and at all the arms. 4: best_bayes_factor() on fits.
# Performance measures. The shares and the empirical SEs with their MCSE,
#   next to the published number in `reference`; for 4, the difference of
#   the log Bayes factors.
# Number of experiments. 4,000 for 1 and 3: the MCSE of a share of 5% is
#   0.35 points. 100 data sets for 4, whose gaps have an SD near 0.05.
#
#   Rscript validation/decision-guards.R
# Results: inst/validation/decision-guards.csv
#
# Depends: fit R/bayes-factor.R R/false-positive-risk.R R/decide.R R/mcse.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
results <- list()
add <- function(check, setting, value, mcse = NA_real_, reference = NA) {
  results[[length(results) + 1]] <<- data.frame(
    check = check, setting = setting, value = value, mcse = mcse,
    reference = as.character(reference)
  )
}

# 1. Optional stopping ---------------------------------------------------------
# Running means of N(0, 1) outcomes in each arm; the estimate after n pairs
# is the difference of means with variance 2 / n.
set.seed(2026)
n_sims <- 4000
n_max <- 1000
looks <- 11:n_max
flat_hits <- bf_hits <- logical(n_sims)
for (s in seq_len(n_sims)) {
  a <- cumsum(stats::rnorm(n_max))
  b <- cumsum(stats::rnorm(n_max))
  n <- looks
  estimate <- (b[n] - a[n]) / n
  variance <- 2 / n
  # Flat prior: P(B > A | y) = Phi(estimate / se).
  flat_hits[s] <- any(stats::pnorm(estimate / sqrt(variance)) > 0.95)
  # Normal prior with SD 0.2 (the effect the test is sized for); stop and
  # declare B at the first crossing of 1 / (2 alpha) = 10 when the
  # estimate is positive.
  log_bf <- log_bf10_normal(estimate, variance, 0.2)
  first <- which(log_bf > log(10))[1]
  bf_hits[s] <- !is.na(first) && estimate[first] > 0
}
se <- function(p) sqrt(p * (1 - p) / n_sims)
add(
  "optional stopping", "flat prior, P(B > A) > 0.95, every pair to 1,000",
  mean(flat_hits), se(mean(flat_hits)), "0.453 to 5,000 pairs (table 2)"
)
add(
  "optional stopping", "Bayes factor > 10, normal prior SD 0.2",
  mean(bf_hits), se(mean(bf_hits)), "0.039 (table 2); bound 0.05"
)

# 2. False positive risk -------------------------------------------------------
table_2 <- c(0.059, 0.111, 0.150, 0.220, 0.264)
risk <- best_false_positive_risk(c(0.33, 0.20, 0.15, 0.10, 0.08))
for (i in seq_len(nrow(risk))) {
  add(
    "false positive risk", paste("success rate", risk$success_rate[i]),
    risk$false_positive_risk[i], NA, table_2[i]
  )
}

# 3. Three-arm CUPED centring ----------------------------------------------------
set.seed(11)
m <- 2000
z <- stats::rnorm(m)
w0 <- z + stats::rnorm(m, 0, 0.5)
w1 <- -z + stats::rnorm(m, 0, 0.5)
w1 <- w1 - mean(w1) + mean(w0)
w2 <- 3 * z + stats::rnorm(m, 0, 0.5)
reps <- replicate(4000, {
  arm <- sample(rep(0:2, times = c(500, 500, 1000)))
  w <- ifelse(arm == 0, w0, ifelse(arm == 1, w1, w2))
  keep <- arm %in% c(0, 1)
  x <- matrix(z[keep])
  treated <- arm[keep] == 1
  local <- lin_regression(w[keep], treated, x, 0.95)
  full <- lin_regression(w[keep], treated, x, 0.95, centre = mean(z))
  c(
    local = local$lower > 0 || local$upper < 0,
    full = full$lower > 0 || full$upper < 0,
    local_estimate = local$estimate, full_estimate = full$estimate
  )
})
p_local <- share_mcse(reps["local", ])
p_full <- share_mcse(reps["full", ])
add(
  "three-arm CUPED", "false positives, centre of the two arms", p_local[[1]],
  p_local[[2]], "inflated (theorem 6.2)"
)
add(
  "three-arm CUPED", "false positives, centre of all arms", p_full[[1]],
  p_full[[2]], "at most 0.05"
)
spread_local <- empirical_se(reps["local_estimate", ])
spread_full <- empirical_se(reps["full_estimate", ])
add(
  "three-arm CUPED", "SD of estimate, centre of the two arms",
  spread_local[[1]], spread_local[[2]]
)
add(
  "three-arm CUPED", "SD of estimate, centre of all arms",
  spread_full[[1]], spread_full[[2]]
)

# 4. Bayes factors of Stan fits ------------------------------------------------
for (rep in 1:100) {
  set.seed(500 + rep)
  n <- 400
  d <- data.frame(
    g = rep(c("a", "b"), each = n),
    y = c(stats::rnorm(n), stats::rnorm(n, 0.15))
  )
  fit <- quiet(best_fit(d, y, g,
    reference = "a", seed = rep,
    priors = best_priors(nu = prior_fixed(Inf))
  ))
  bf <- best_bayes_factor(fit, prior = prior_normal(0, 0.3))
  welch <- stats::t.test(d$y[d$g == "b"], d$y[d$g == "a"])
  se_w <- unname(diff(welch$conf.int) / (2 * stats::qt(0.975, welch$parameter)))
  closed <- log_bf10_normal(
    unname(welch$estimate[1] - welch$estimate[2]), se_w^2, 0.3
  )
  add(
    "Bayes factor from a fit", paste("data set", rep),
    bf$log_bf10 - closed, bf$log_bf10_mcse,
    "log BF10 minus closed form on Welch"
  )
}

out <- do.call(rbind, results)
utils::write.csv(out, "inst/validation/decision-guards.csv",
  row.names = FALSE
)
print(out[out$check != "Bayes factor from a fit", ], row.names = FALSE)
gaps <- out$value[out$check == "Bayes factor from a fit"]
cat(sprintf(
  "\nlog BF10 from fits minus closed form: mean %.3f, max |gap| %.3f\n",
  mean(gaps), max(abs(gaps))
))
