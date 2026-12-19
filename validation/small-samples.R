# Very small samples: the default and the classic priors, Welch and Yuen.
#
# Aims. Find from how many rows per arm the answers of best_fit() hold whatever
#   the size of the effect, and what a small test can say: the result decides the
#   size below which best_fit() prints a message (small_arm in R/defaults.R).
# Data-generating mechanisms. Normal outcomes, 3, 5, 8, 10, 15 and 20 rows per
#   arm, true differences of 0, 0.5, 1, 2 and 4 SD of the reference arm, and a
#   treatment arm with the same SD or with three times that SD.
# Estimand. The difference in means.
# Methods. best_fit() with the default priors and with best_priors("classic"),
#   Welch's t interval and Yuen's interval of 20% trimmed means (1974), on the
#   same data (Morris et al., 2019, p. 2084).
# Performance measures (Morris et al., 2019, Table 6, p. 2086). Bias, empirical
#   SE and root mean squared error of the posterior median or of the estimate;
#   coverage of the 95% interval (the HDI for best_fit()); coverage of the mean
#   of the estimates, which leaves out the bias (p. 2087); mean width; and the
#   SD stated over the empirical SE. An estimate stands out when its 95%
#   interval leaves out zero. `stands_out` is the share of those (the power, or
#   the false positives without a difference), `type_s` the share of them with
#   the wrong sign, and `type_m` their mean size over the true one (Gelman &
#   Carlin, 2014, p. 643).
# Number of experiments. 2,000 per cell: the MCSE of a coverage of 95% is 0.5
#   points and the limits are 2.5 points away (scenario "small_samples" of
#   inference-tolerances.csv, committed before the run). Type S and type M come
#   from the estimates that stand out only, whose number is in `found`.
#
#   Rscript validation/small-samples.R [experiments]
# Results: inst/validation/small-samples.csv
#
# Depends: fit R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 2000)[1])
sampler <- best_sampler(cores = 1)

judge <- function(estimate, lower, upper, sd) {
  c(estimate = estimate, lower = lower, upper = upper, sd = sd)
}

one <- function(i, n, difference, spread) {
  y <- c(stats::rnorm(n), stats::rnorm(n, difference, spread))
  data <- data.frame(g = rep(c("a", "b"), each = n), y = y)
  fit <- function(priors) {
    quiet(best_fit(data, y, g,
      reference = "a", priors = priors, sampler = sampler, seed = i
    ))
  }
  bayes <- function(fit) {
    d <- fit$draws$difference
    hdi <- compute_interval(d, 0.95, "hdi")
    judge(stats::median(d), hdi[1], hdi[2], stats::sd(d))
  }
  first <- fit(best_priors())
  classical <- quiet(best_frequentist(first, data))
  row <- function(method) {
    r <- classical[classical$method == method, ]
    judge(r$estimate, r$lower, r$upper, r$se)
  }
  cbind(
    default = bayes(first), classic = bayes(fit(best_priors("classic"))),
    Welch = row("Welch t"), Yuen = row("Yuen trimmed")
  )
}

summarise <- function(runs, truth) {
  estimate <- runs["estimate", ]
  lower <- runs["lower", ]
  upper <- runs["upper", ]
  found <- lower > 0 | upper < 0
  none <- c(value = NA, mcse = NA)
  some <- truth > 0 && sum(found) > 1
  data.frame(
    measure("bias", bias_mcse(estimate, truth)),
    measure("empirical_se", empirical_se(estimate)),
    measure("rmse", rmse_mcse(estimate, truth)),
    measure("coverage", share_mcse(lower <= truth & truth <= upper)),
    measure(
      "coverage_of_mean", unbiased_coverage(estimate, lower, upper)
    ),
    measure("width", mean_mcse(upper - lower)),
    measure("spread_ratio", spread_ratio(estimate, runs["sd", ])),
    measure("stands_out", share_mcse(found)),
    found = sum(found),
    measure("type_s", if (some) share_mcse(estimate[found] < 0) else none),
    measure("type_m", if (some) {
      mean_mcse(abs(estimate[found]) / truth)
    } else {
      none
    })
  )
}

cells <- expand.grid(
  difference = c(0, 0.5, 1, 2, 4), rows_per_arm = c(3, 5, 8, 10, 15, 20),
  spread = c(1, 3)
)
results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  cell <- cells[j, ]
  runs <- simplify2array(run_experiments(experiments, one, 300 + j,
    n = cell$rows_per_arm, difference = cell$difference, spread = cell$spread
  ))
  rows <- do.call(rbind, lapply(dimnames(runs)[[2]], function(method) {
    data.frame(
      rows_per_arm = cell$rows_per_arm, spread = cell$spread,
      difference = cell$difference, method = method, experiments = experiments,
      summarise(runs[, method, ], cell$difference)
    )
  }))
  message(sprintf(
    "n %2d  spread %d  difference %.1f  coverage %s", cell$rows_per_arm,
    cell$spread, cell$difference,
    paste(rows$method, sprintf("%.3f", rows$coverage), collapse = "  ")
  ))
  rows
}))
utils::write.csv(results, "inst/validation/small-samples.csv",
  row.names = FALSE
)

# References -------------------------------------------------------------------
#
# Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing type S
# (sign) and type M (magnitude) errors. Perspectives on Psychological Science,
# 9(6), 641-651. https://doi.org/10.1177/1745691614551642
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
#
# Yuen, K. K. (1974). The two-sample trimmed t for unequal population variances.
# Biometrika, 61(1), 165-170. https://doi.org/10.1093/biomet/61.1.165
