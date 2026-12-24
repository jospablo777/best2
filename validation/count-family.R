# Intervals of counts for data that the negative binomial describes and for
# data that it does not.
#
# Aims. Check the intervals of family = "count" when the shape is right and
#   when it is wrong, and that best_check() notices the second case.
# Data-generating mechanisms. Seven scenarios, two arms each: negative
#   binomial with 30 and with 2,000 units per arm, Poisson (500), 40% of
#   extra zeros (1,000), one unit in ten with fifteen times the mean
#   (1,000), and counts over 1 to 14 days of exposure (800 and 10).
# Estimand. The difference in mean counts, or in events per day with
#   exposure.
# Methods. best_fit() with defaults; the Welch interval, or the delta method
#   with exposure, on the same data.
# Performance measures. Coverage of both 95% intervals, median of the ratio
#   of their widths, share of fits where the shape checks warn, and share
#   where the interval was widened by more than 10% of its variance.
# Number of experiments. 1,000 per scenario: the MCSE of a coverage of 95%
#   is 0.7 points, a third of the distance to the limit of 92.5% of
#   inference-tolerances.csv.
#
#   Rscript validation/count-family.R
# Results: inst/validation/count-family.csv, one row per scenario.
#
# Depends: fit count R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# Each scenario draws the counts of one arm with mean `m` and returns them;
# `truth` is the difference in means of the arms.
scenarios <- list(
  nb_small = list(
    n = 30, m = c(1.5, 1.5), truth = 0,
    draw = function(n, m) stats::rnbinom(n, mu = m, size = 0.8)
  ),
  nb_large = list(
    n = 2000, m = c(1.2, 1.32), truth = 0.12,
    draw = function(n, m) stats::rnbinom(n, mu = m, size = 0.8)
  ),
  poisson = list(
    n = 500, m = c(3, 3.3), truth = 0.3,
    draw = function(n, m) stats::rpois(n, m)
  ),
  # 40% of units never buy; the rest are negative binomial with mean m.
  extra_zeros = list(
    n = 1000, m = c(4, 4.4), truth = 0.6 * 0.4,
    draw = function(n, m) {
      stats::rnbinom(n, mu = m, size = 3) * (stats::runif(n) > 0.4)
    }
  ),
  # 10% heavy users with fifteen times the mean of the others.
  heavy_mixture = list(
    n = 1000, m = c(1, 1.1), truth = 0.1 * (0.9 + 0.1 * 15),
    draw = function(n, m) {
      heavy <- stats::runif(n) < 0.1
      stats::rnbinom(n, mu = m * ifelse(heavy, 15, 1), size = 1.5)
    }
  ),
  exposure = list(
    n = 800, m = c(0.1, 0.11), truth = 0.01, exposure = TRUE,
    draw = function(n, m) NULL
  ),
  exposure_small = list(
    n = 10, m = c(0.5, 0.55), truth = 0.05, exposure = TRUE,
    draw = function(n, m) NULL
  )
)

sampler <- best_sampler(cores = 1)

one <- function(rep, name) {
  s <- scenarios[[name]]
  arm <- rep(c("control", "new"), each = s$n)
  if (isTRUE(s$exposure)) {
    days <- sample(1:14, 2 * s$n, replace = TRUE)
    rate <- ifelse(arm == "control", s$m[1], s$m[2])
    y <- stats::rnbinom(2 * s$n, mu = rate * days, size = 2)
    data <- data.frame(arm, y, days)
    started <- Sys.time()
    fit <- quiet(best_fit(data, y, arm,
      reference = "control", family = "count", exposure = days, seed = rep,
      sampler = sampler
    ))
  } else {
    y <- c(s$draw(s$n, s$m[1]), s$draw(s$n, s$m[2]))
    data <- data.frame(arm, y)
    started <- Sys.time()
    fit <- quiet(best_fit(data, y, arm,
      reference = "control", family = "count", seed = rep, sampler = sampler
    ))
  }
  seconds <- as.numeric(Sys.time() - started, units = "secs")
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  classical <- quiet(best_frequentist(fit, data))
  classical <- classical[classical$method %in% c(
    "Welch t", "Delta method ratio"
  ), ]
  checks <- quiet(best_check(fit))
  widened <- any(fit$variance_ratio > 1.1)
  shape <- checks$status[checks$check %in% c("count_dispersion", "count_zeros")]
  data.frame(
    scenario = name, rep = rep,
    covered = limits[1] <= s$truth && s$truth <= limits[2],
    classical_covered = classical$lower <= s$truth &&
      s$truth <= classical$upper,
    width_ratio = unname(diff(limits)) / (classical$upper - classical$lower),
    flagged = any(shape == "warning"),
    widened = widened,
    converged = isTRUE(fit$diagnostics$converged),
    seconds = seconds
  )
}

results <- do.call(rbind, lapply(seq_along(scenarios), function(j) {
  do.call(rbind, run_experiments(
    1000, one, 9000 + j,
    name = names(scenarios)[j]
  ))
}))
summary <- do.call(rbind, lapply(split(results, results$scenario), function(r) {
  data.frame(
    scenario = r$scenario[1],
    tests = nrow(r),
    measure("coverage", share_mcse(r$covered)),
    measure("classical_coverage", share_mcse(r$classical_covered)),
    measure("median_width_ratio", quantile_mcse(r$width_ratio)),
    measure("flagged", share_mcse(r$flagged)),
    measure("widened", share_mcse(r$widened)),
    measure("converged", share_mcse(r$converged)),
    median_seconds = stats::median(r$seconds)
  )
}))
summary <- summary[match(names(scenarios), summary$scenario), ]
utils::write.csv(summary, "inst/validation/count-family.csv", row.names = FALSE)
print(summary, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
