# Does the agreement check of best_check() stay quiet when the t model is right,
# and ring when a prior dominates?
#
# Aims. Measure the false alarms of the check by size, and from which size on
#   its verdict means something. Up to version 0.3.1 the check compared our
#   answer with the trimmed means alone, at any size.
# Data-generating mechanisms. Normal and t(3) data with a true difference of
#   0.3: two equal arms, two arms where the second has 10 times the rows of the
#   first, and one group. The smallest arm has 3 to 1,000 rows. The normal data
#   of two equal arms are also fitted with a wrong prior of the user, an effect
#   of -1 give or take 0.1.
# Target. The verdict of the check.
# Methods. best_fit() with defaults, against the trimmed means and the t test on
#   the same data.
# Performance measures. `alarms`, the share of healthy fits with the warning;
#   `detected`, the share with it when the prior is wrong; `verdicts`, the share
#   of fits with a verdict; `beyond`, the share outside the limits whatever the
#   size, which shows why small arms get no verdict; the median and the 99%
#   quantile of the gap to the nearest classical estimate, in standard errors.
# Number of experiments. 400 per cell: a share of 1% has an MCSE of 0.5 points.
#
#   Rscript validation/frequentist-agreement.R
# Results: inst/validation/frequentist-agreement.csv, one row per cell.
#
# Depends: fit R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)
wrong <- best_priors(effect = prior_normal(-1, 0.1))

# The verdict of the check, and what its limits alone would say.
judge <- function(fit, data) {
  row <- check_frequentist(fit, data)
  classical <- quiet(best_frequentist(fit, data))
  bare <- agreement_row(
    attr(classical, "bayesian"),
    classical[match(agreement_methods(fit), classical$method), ]
  )
  data.frame(
    verdict = row$status != "skipped", warned = row$status == "warning",
    beyond = bare$status == "warning", gap = abs(bare$value)
  )
}

one <- function(i) {
  s <- settings[i, ]
  draw <- function(n) {
    if (s$data == "normal") stats::rnorm(n) else stats::rt(n, 3)
  }
  if (s$design == "one group") {
    data <- data.frame(y = 0.3 + draw(s$n))
    fit <- quiet(best_fit(data, y, reference = 0, seed = i, sampler = sampler))
  } else {
    other <- if (s$design == "unequal arms") 10 * s$n else s$n
    data <- data.frame(
      g = rep(c("a", "b"), c(s$n, other)), y = c(draw(s$n), 0.3 + draw(other))
    )
    priors <- if (s$design == "wrong prior") wrong else best_priors()
    fit <- quiet(best_fit(data, y, g,
      reference = "a", priors = priors, seed = i, sampler = sampler
    ))
  }
  cbind(s, judge(fit, data))
}

sizes <- c(3, 4, 5, 6, 8, 10, 15, 20, 50, 200, 1000)
cells <- rbind(
  expand.grid(
    n = sizes, data = c("normal", "t3"),
    design = c("equal arms", "unequal arms", "one group"),
    stringsAsFactors = FALSE
  ),
  expand.grid(
    n = sizes, data = "normal", design = "wrong prior",
    stringsAsFactors = FALSE
  )
)
settings <- cells[rep(seq_len(nrow(cells)), 400), ]
runs <- do.call(rbind, run_experiments(nrow(settings), one, 51))

results <- do.call(rbind, lapply(
  split(runs, runs[c("n", "data", "design")], drop = TRUE),
  function(x) {
    share <- share_mcse(x$warned)
    healthy <- x$design[1] != "wrong prior"
    data.frame(
      design = x$design[1], data = x$data[1], n = x$n[1],
      experiments = nrow(x), verdicts = mean(x$verdict),
      alarms = if (healthy) share[["value"]] else NA,
      detected = if (healthy) NA else share[["value"]],
      mcse = share[["mcse"]], beyond = mean(x$beyond),
      gap_median = stats::median(x$gap, na.rm = TRUE),
      gap_99 = stats::quantile(x$gap, 0.99, na.rm = TRUE, names = FALSE)
    )
  }
))
utils::write.csv(results, "inst/validation/frequentist-agreement.csv",
  row.names = FALSE
)
print(results, row.names = FALSE, digits = 2)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
