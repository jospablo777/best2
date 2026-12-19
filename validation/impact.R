# Does the total that best_impact() gives for a program of launches arrive?
#
# Aims. Check the total effect of the launches of a program and its interval
#   against the true total.
# Data-generating mechanisms. Programs of 60 tests with normal noise and
#   standard errors between 0.15 and 0.45. True effects from three
#   distributions: normal with SD 0.2; 0.2 times a t with 3 degrees of
#   freedom (tails; Azevedo et al., 2019, p. 44, find fat tails at Bing);
#   and sparse, where 80% of the changes do nothing and the rest are normal
#   around 0.3 with SD 0.2.
# Estimand. The sum of the true effects of the launched tests.
# Methods. best_shrink() with effects = "t" and "nonparametric"; it launches
#   the tests whose shrunken estimate is above zero, and best_impact() adds
#   them up.
# Performance measures. Mean error of the total and coverage of its 95%
#   interval.
# Tolerances. Fixed before the first run: a mean error under 5% of the mean
#   raw total, and coverage of 92% to 98%. In that run (1,000 programs) the
#   nonparametric fit broke both, with errors of 6% to 12% of the raw total
#   and coverage of 83% to 84%, since its fit left out the uncertainty of
#   the distribution. best_impact() has replayed the program since then (see
#   ?best_impact). The t fit broke the first one for `sparse`, with 9%, and
#   still does; its help page says so.
# Number of experiments. 1,000 programs per cell: the MCSE of a coverage of
#   95% is 0.7 points.
#
#   Rscript validation/impact.R
# Results: inst/validation/impact.csv
#
# Depends: fit shrink R/impact.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

effects <- list(
  normal = function(n) stats::rnorm(n, 0, 0.2),
  tails = function(n) 0.2 * stats::rt(n, 3),
  sparse = function(n) {
    ifelse(stats::runif(n) < 0.8, 0, stats::rnorm(n, 0.3, 0.2))
  }
)
tests <- 60
programs <- 1000

one <- function(seed, draw, model) {
  true <- draw(tests)
  se <- stats::runif(tests, 0.15, 0.45)
  past <- data.frame(lift = stats::rnorm(tests, true, se), se = se)
  shrunk <- suppressMessages(suppressWarnings(best_shrink(
    past, lift, se,
    effects = model, seed = seed,
    sampler = best_sampler(
      chains = 2, iter = 1500, warmup = 500, cores = 1, adapt_delta = 0.95
    )
  )))
  launched <- shrunk$experiments$launch
  if (!any(launched)) {
    return(c(NA, NA, NA, NA, NA))
  }
  impact <- best_impact(shrunk, interval = "eti")
  total <- impact$summary[1, ]
  truth <- sum(true[launched])
  c(
    truth, mean(impact$draws$total), impact$raw_total,
    total$lower <= truth && truth <= total$upper, total$upper - total$lower
  )
}

settings <- expand.grid(
  effects = names(effects), model = c("t", "nonparametric"),
  stringsAsFactors = FALSE
)
rows <- lapply(seq_len(nrow(settings)), function(i) {
  runs <- do.call(rbind, run_experiments(
    programs, one, 4000 + i,
    draw = effects[[settings$effects[i]]], model = settings$model[i]
  ))
  runs <- runs[!is.na(runs[, 1]), ]
  data.frame(
    settings[i, ],
    programs = nrow(runs), true_total = mean(runs[, 1]),
    estimated = mean(runs[, 2]), raw = mean(runs[, 3]),
    measure("error", bias_mcse(runs[, 2], runs[, 1])),
    measure("coverage", share_mcse(runs[, 4])),
    measure("width", mean_mcse(runs[, 5]))
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/impact.csv", row.names = FALSE)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
# Empirical Bayes estimation of treatment effects with many A/B tests: An
# overview. AEA Papers and Proceedings, 109, 43-47.
# https://doi.org/10.1257/pandp.20191003
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
