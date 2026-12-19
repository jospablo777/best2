# The default prior on the difference. How wide must it be so that the interval
# holds the truth whatever the truth is, and what does that cost when there is
# no effect? Normal data with an SD of 1, 5 to 200 rows per arm and true
# differences from 0 to 4 SD. Each data set is fitted once with a prior 10 SDs
# wide, and its draws are reweighted to each candidate, so all the priors see
# the same data.
#
#   sd_1, sd_1.5, sd_2, sd_2.5, sd_10   normal with that many SDs
#   t3_1, t3_2                          Student-t with 3 degrees of freedom
#   cauchy_1                            Cauchy
#
# The SD is that of the outcome over both arms. Limits as in
# inference-tolerances.R: 92.5% to 97.5%.
#
# The second part compares one group with a reference 0, 2 or 10 SDs away, with
# the prior around the reference 2.5 SDs wide and with the distance added.
#
#   Rscript validation/default-prior.R
# Results: inst/validation/default-prior.csv and
# inst/validation/default-prior-one-group.csv
#
# Depends: fit

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
cores <- max(1, parallel::detectCores() - 2)
sampler <- best_sampler(iter = 2500, warmup = 500, cores = 1)

priors <- list(
  sd_1 = function(d) stats::dnorm(d),
  sd_1.5 = function(d) stats::dnorm(d, 0, 1.5),
  sd_2 = function(d) stats::dnorm(d, 0, 2),
  sd_2.5 = function(d) stats::dnorm(d, 0, 2.5),
  t3_1 = function(d) stats::dt(d, 3),
  t3_2 = function(d) stats::dt(d / 2, 3),
  cauchy_1 = function(d) stats::dcauchy(d),
  sd_10 = function(d) stats::dnorm(d, 0, 10)
)

judge <- function(draws, truth) {
  limits <- compute_interval(draws, 0.95, "hdi")
  c(
    limits[1] <= truth && truth <= limits[2], stats::median(draws) - truth,
    diff(limits), mean(draws < truth) > 0.95
  )
}

two_arms <- function(seed, n, d) {
  set.seed(seed)
  data <- data.frame(
    g = rep(c("a", "b"), each = n), y = c(stats::rnorm(n), stats::rnorm(n, d))
  )
  scale <- stats::sd(data$y)
  fit <- quiet(best_fit(data, y, g,
    reference = "a", seed = 1, sampler = sampler,
    priors = best_priors(effect = prior_normal(0, 10 * scale))
  ))
  draws <- fit$draws$difference / scale
  base <- stats::dnorm(draws, 0, 10)
  vapply(priors, function(p) {
    judge(scale * sample(draws, 4000, TRUE, p(draws) / base), d)
  }, numeric(4))
}

rows <- list()
for (n in c(5, 10, 20, 50, 200)) {
  for (d in c(0, 0.2, 0.5, 1, 2, 4)) {
    runs <- simplify2array(parallel::mclapply(
      1:1000, two_arms,
      n = n, d = d, mc.cores = cores
    ))
    rows[[length(rows) + 1]] <- data.frame(
      rows_per_arm = n, difference = d, prior = names(priors),
      coverage = rowMeans(runs[1, , ]),
      rmse = sqrt(rowMeans(runs[2, , ]^2)), bias = rowMeans(runs[2, , ]),
      width = rowMeans(runs[3, , ]), wrong_stop = rowMeans(runs[4, , ])
    )
  }
}
summary <- do.call(rbind, rows)
utils::write.csv(
  summary, "inst/validation/default-prior.csv",
  row.names = FALSE
)
worst <- tapply(summary$coverage, summary$prior, min)
print(round(worst[names(priors)], 3))

one_group <- function(seed, n, distance) {
  set.seed(seed)
  data <- data.frame(y = stats::rnorm(n, distance))
  scale <- stats::sd(data$y)
  fit <- function(priors) {
    quiet(best_fit(data, y,
      reference = 0, seed = 1, priors = priors,
      sampler = best_sampler(cores = 1)
    ))$draws$difference
  }
  cbind(
    with_distance = judge(fit(best_priors()), distance),
    without = judge(
      fit(best_priors(effect = prior_normal(0, 2.5 * scale))), distance
    )
  )
}
rows <- list()
for (n in c(5, 10, 50)) {
  for (distance in c(0, 2, 10)) {
    runs <- simplify2array(parallel::mclapply(
      1:1000, one_group,
      n = n, distance = distance, mc.cores = cores
    ))
    rows[[length(rows) + 1]] <- data.frame(
      rows = n, distance = distance, prior = dimnames(runs)[[2]],
      coverage = rowMeans(runs[1, , ]), bias = rowMeans(runs[2, , ]),
      width = rowMeans(runs[3, , ])
    )
  }
}
one <- do.call(rbind, rows)
utils::write.csv(
  one, "inst/validation/default-prior-one-group.csv",
  row.names = FALSE
)
print(one, row.names = FALSE, digits = 3)
