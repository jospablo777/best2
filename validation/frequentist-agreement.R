# How far apart are our difference and Yuen's when the model fits?
#
# Aims. Set the thresholds of the agreement check of best_check(), so that
#   it stays quiet when the model fits.
# Data-generating mechanisms. Normal and t(3) data, 20 to 1,000 rows per
#   arm, true difference 0.3 SD.
# Estimand. The difference in centers, which both methods estimate because
#   the data are symmetric.
# Methods. best_fit() with defaults and Yuen's trimmed means on the same
#   data.
# Performance measures. The gap between the estimates in standard errors of
#   Yuen, and the ratio of the widths of the intervals; the 99% quantile of
#   the size of the gap decides the threshold.
# Number of experiments. 400 per cell, 3,200 in all: the share of gaps
#   beyond the 99% quantile has an MCSE of 0.5 points per cell and 0.2 in
#   all.
#
#   Rscript validation/frequentist-agreement.R
# Results: inst/validation/frequentist-agreement.csv, one row per data set.
#
# Depends: fit R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
settings <- expand.grid(
  n = c(20, 50, 200, 1000), data = c("normal", "t3"),
  rep = 1:400, stringsAsFactors = FALSE
)
rows <- run_experiments(nrow(settings), seed = 51, one = function(i) {
  s <- settings[i, ]
  draw <- function(n) {
    if (s$data == "normal") stats::rnorm(n) else stats::rt(n, 3)
  }
  d <- data.frame(
    g = rep(c("a", "b"), each = s$n),
    y = c(draw(s$n), 0.3 + draw(s$n))
  )
  fit <- suppressMessages(suppressWarnings(
    best_fit(d, y, g,
      reference = "a", seed = i, sampler = best_sampler(cores = 1)
    )
  ))
  f <- best_frequentist(fit, d)
  yuen <- f[f$method == "Yuen trimmed", ]
  bayes <- attr(f, "bayesian")
  data.frame(
    n = s$n, data = s$data, rep = s$rep,
    gap = (bayes$median - yuen$estimate) / yuen$se,
    width_ratio = (bayes$upper - bayes$lower) / (yuen$upper - yuen$lower)
  )
})
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/frequentist-agreement.csv",
  row.names = FALSE
)
for (key in split(results, list(results$n, results$data))) {
  cat(sprintf(
    "%-6s n=%4d  |gap| 99%%: %.2f  max %.2f   width ratio 1%%-99%%: %.2f-%.2f\n",
    key$data[1], key$n[1], stats::quantile(abs(key$gap), 0.99),
    max(abs(key$gap)), stats::quantile(key$width_ratio, 0.01),
    stats::quantile(key$width_ratio, 0.99)
  ))
}

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
