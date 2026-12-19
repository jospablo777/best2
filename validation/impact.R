# Does the total that best_impact() gives for a program of launches arrive?
# A program runs 60 tests whose true effects are drawn from a known
# distribution, each estimated with normal noise. best_shrink() launches the
# tests whose shrunken estimate is above zero and best_impact() adds them up.
# The true total is known, so each run gives an error and says whether the
# 95% interval held the truth. Three distributions of true effects, with
# standard errors between 0.15 and 0.45:
#
#   normal   normal with SD 0.2
#   tails    0.2 times a t with 3 degrees of freedom, the shape found for
#            experiments at Bing (Azevedo et al., 2019, p. 44, fat tails)
#   sparse   80% of the changes do nothing, the rest are normal around 0.3
#            with SD 0.2
#
# The tolerances were fixed before the first run: the mean error must be under
# 5% of the mean raw total, and the interval must hold the truth in 92% to 98%
# of the programs. In that run (1,000 programs) the nonparametric fit broke
# both: errors of 6% to 12% of the raw total and intervals that held the truth
# in 83% to 84%, since its fit left out the uncertainty of the distribution.
# best_impact() has replayed the program since then (see ?best_impact). The t
# fit broke the first one for `sparse`, with 9%, and still does: its help page
# says so.
#
#   Rscript validation/impact.R
# Results: inst/validation/impact.csv
#
# Depends: fit shrink R/impact.R

pkgload::load_all(quiet = TRUE, debug = FALSE)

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
  set.seed(seed)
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

cores <- max(1, parallel::detectCores() - 2)
settings <- expand.grid(
  effects = names(effects), model = c("t", "nonparametric"),
  stringsAsFactors = FALSE
)
rows <- lapply(seq_len(nrow(settings)), function(i) {
  runs <- do.call(rbind, parallel::mclapply(
    seq_len(programs), one,
    draw = effects[[settings$effects[i]]], model = settings$model[i],
    mc.cores = cores
  ))
  runs <- runs[!is.na(runs[, 1]), ]
  error <- runs[, 2] - runs[, 1]
  data.frame(
    settings[i, ],
    programs = nrow(runs), true_total = mean(runs[, 1]),
    estimated = mean(runs[, 2]), raw = mean(runs[, 3]),
    error = mean(error), error_se = stats::sd(error) / sqrt(nrow(runs)),
    coverage = mean(runs[, 4]), width = mean(runs[, 5])
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/impact.csv", row.names = FALSE)
print(summary, row.names = FALSE, digits = 3)
