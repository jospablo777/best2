# best2 next to established tools, on the same data.
#
# Aims. Check the Student-t model against an independent implementation, and show
#   where the answers of best2 differ from those of the usual tests and why. The
#   comparison with the original BEST is in validation/compare-best.R.
# Data-generating mechanisms. `same model`: 30 data sets of two Student-t arms
#   (nu = 5, 25 and 40 rows, SDs of 1 and 1.5). `tests`: 500 data sets of each of
#   six kinds: normal with 20 and with 200 rows per arm; heavy tails (Student-t
#   with 3 degrees of freedom, 200 rows); revenue with 80% of zeros (2,000 rows);
#   a covariate of correlation 0.7 (200 rows); and conversions of 10% and 12%
#   (2,000 rows).
# Estimand. `same model`: the posterior of the difference, the scales and nu.
#   `tests`: the difference in means, or in centers for heavy tails, where both
#   are the same.
# Methods. brms (Burkner, 2017) with the likelihood and the priors of best_fit()
#   written by hand. Welch's t-test; for the covariate, the same test on the
#   outcome adjusted with one pooled slope, the usual CUPED (Deng et al., 2013);
#   for conversions, the test of two proportions.
# Performance measures. `same model`: the gap between the posterior means and the
#   ratio of the posterior SDs, in Monte Carlo standard errors and in posterior
#   SDs. `tests`: the mean gap between the estimates in standard errors of the
#   classical one, the ratio of the widths of the 95% intervals, the share of
#   data sets where one interval leaves out zero and the other does not, and the
#   coverage of both.
# Number of experiments. The gaps of `same model` have an SD of 1 if the models
#   agree, so 30 data sets find a mean gap of 0.5. With 500 data sets the MCSE of
#   a coverage is 1 point.
#
#   Rscript validation/tools.R
# Needs brms, which is not a dependency of the package. The variable BRMS_LIB can
# name a library of R that has it.
# Results: inst/validation/tools-model.csv and inst/validation/tools-tests.csv
#
# Depends: fit binomial

.libPaths(c(.libPaths(), Sys.getenv("BRMS_LIB")))
if (!requireNamespace("brms", quietly = TRUE)) {
  stop("This study needs brms: install.packages(\"brms\").")
}
pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# The same model ---------------------------------------------------------------

set.seed(170)
draw <- function() {
  data <- data.frame(g = rep(c("a", "b"), c(25, 40)))
  data$y <- c(stats::rt(25, 5), 0.6 + 1.5 * stats::rt(40, 5))
  # The priors of best_fit() are stated for the standardized outcome.
  data$y <- (data$y - mean(data$y)) / stats::sd(data$y)
  data
}
sets <- lapply(1:30, function(i) draw())
# Normal(0, 1) on the center of the reference, Normal(0, 2.5) on the difference,
# half-normal with scale defaults$sigma_scale on the two scales, whose logs brms
# samples, and 1 plus an exponential with mean 29 on nu.
priors <- c(
  brms::set_prior("normal(0, 1)", class = "b", coef = "ga"),
  brms::set_prior("normal(0, 2.5)", class = "b", coef = "treated"),
  brms::set_prior("", class = "b", dpar = "sigma"),
  brms::set_prior("exponential(1.0 / 29)", class = "nu", lb = 1)
)
half_normal <- brms::stanvar(
  scode = sprintf(
    "target += normal_lpdf(exp(b_sigma) | 0, %s) + sum(b_sigma);",
    defaults$sigma_scale
  ),
  block = "model"
)
shape <- function(data) {
  data$ga <- 1
  data$treated <- as.numeric(data$g == "b")
  data
}
first <- quiet(brms::brm(
  brms::bf(y ~ 0 + ga + treated, sigma ~ 0 + g),
  data = shape(sets[[1]]), family = brms::student(), prior = priors,
  stanvars = half_normal, chains = 4, iter = 3500, warmup = 1000, cores = 1,
  seed = 1, refresh = 0
))
compare <- function(i) {
  theirs <- quiet(stats::update(first,
    newdata = shape(sets[[i]]), seed = i, chains = 4, iter = 3500,
    warmup = 1000, cores = 1, refresh = 0, recompile = FALSE
  ))
  theirs <- posterior::as_draws_df(theirs)
  ours <- quiet(best_fit(sets[[i]], y, g,
    reference = "a", seed = i, scaling = list(center = 0, scale = 1),
    sampler = best_sampler(iter = 3500, warmup = 1000, cores = 1)
  ))$draws
  pairs <- list(
    difference = list(ours$difference, theirs$b_treated),
    sigma_reference = list(ours$sigma_reference, exp(theirs$b_sigma_ga)),
    sigma_treatment = list(ours$sigma_treatment, exp(theirs$b_sigma_gb)),
    nu = list(ours$nu, theirs$nu)
  )
  do.call(rbind, lapply(names(pairs), function(name) {
    a <- matrix(pairs[[name]][[1]], ncol = 4)
    b <- matrix(pairs[[name]][[2]], ncol = 4)
    data.frame(
      data_set = i, quantity = name,
      gap_in_sd = (mean(a) - mean(b)) / stats::sd(b),
      z_mean = (mean(a) - mean(b)) /
        sqrt(posterior::mcse_mean(a)^2 + posterior::mcse_mean(b)^2),
      sd_ratio = stats::sd(a) / stats::sd(b)
    )
  }))
}
each <- do.call(rbind, parallel::mclapply(seq_along(sets), compare,
  mc.cores = max(1, parallel::detectCores() - 2)
))
model <- do.call(rbind, lapply(split(each, each$quantity), function(r) {
  data.frame(
    quantity = r$quantity[1], data_sets = nrow(r),
    measure("gap_in_sd", mean_mcse(r$gap_in_sd)),
    largest_gap_in_sd = max(abs(r$gap_in_sd)),
    measure("z_mean", mean_mcse(r$z_mean)), z_sd = stats::sd(r$z_mean),
    measure("sd_ratio", mean_mcse(r$sd_ratio))
  )
}))
utils::write.csv(model, "inst/validation/tools-model.csv", row.names = FALSE)
print(model, digits = 2, row.names = FALSE)

# The usual tests --------------------------------------------------------------

arms <- function(n, a, b) data.frame(g = rep(c("a", "b"), each = n), y = c(a, b))
money <- function(n, lift) {
  lift * stats::rbinom(n, 1, 0.2) * stats::rlnorm(n, 3, 1)
}
kinds <- list(
  "normal, 20 rows" = list(0.8, function() {
    arms(20, stats::rnorm(20), stats::rnorm(20, 0.8))
  }),
  "normal, 200 rows" = list(0.25, function() {
    arms(200, stats::rnorm(200), stats::rnorm(200, 0.25))
  }),
  "heavy tails, 200 rows" = list(0.3, function() {
    arms(200, stats::rt(200, 3), 0.3 + stats::rt(200, 3))
  }),
  "revenue, 2,000 rows" = list(0.3 * 0.2 * exp(3.5), function() {
    arms(2000, money(2000, 1), money(2000, 1.3))
  }, family = "mean"),
  "covariate, 200 rows" = list(0.2, function() {
    data <- arms(200, stats::rnorm(200), stats::rnorm(200))
    data$x <- 0.7 * data$y + sqrt(0.51) * stats::rnorm(400)
    data$y <- data$y + 0.2 * (data$g == "b")
    data
  }, covariates = quote(x)),
  "conversions, 2,000 rows" = list(0.02, function() {
    arms(2000, stats::rbinom(2000, 1, 0.1), stats::rbinom(2000, 1, 0.12))
  }, family = "binomial")
)
one <- function(i, kind) {
  truth <- kind[[1]]
  data <- kind[[2]]()
  draws <- quiet(do.call(best_fit, c(
    list(data, quote(y), quote(g),
      reference = "a", seed = i, sampler = best_sampler(cores = 1)
    ), kind[-(1:2)]
  )))$draws$difference
  ours <- stats::quantile(draws, c(0.025, 0.975), names = FALSE)
  y <- data$y
  if (!is.null(data$x)) {
    slope <- stats::cov(data$y, data$x) / stats::var(data$x)
    y <- data$y - slope * (data$x - mean(data$x))
  }
  a <- y[data$g == "a"]
  b <- y[data$g == "b"]
  test <- if (identical(kind$family, "binomial")) {
    suppressWarnings(stats::prop.test(c(sum(b), sum(a)), c(length(b), length(a)),
      correct = FALSE
    ))
  } else {
    stats::t.test(b, a)
  }
  theirs <- as.numeric(test$conf.int)
  out <- function(x) x[1] > 0 || x[2] < 0
  c(
    gap = (stats::median(draws) - (mean(b) - mean(a))) / (diff(theirs) / 3.92),
    width = diff(ours) / diff(theirs), disagree = out(ours) != out(theirs),
    best2 = ours[1] <= truth && truth <= ours[2],
    classical = theirs[1] <= truth && truth <= theirs[2]
  )
}
tests <- do.call(rbind, lapply(seq_along(kinds), function(j) {
  runs <- do.call(rbind, run_experiments(500, one, 171 + j, kind = kinds[[j]]))
  data.frame(
    data = names(kinds)[j], data_sets = nrow(runs),
    measure("gap", mean_mcse(runs[, "gap"])),
    gap_sd = stats::sd(runs[, "gap"]),
    measure("width_ratio", mean_mcse(runs[, "width"])),
    measure("disagree", share_mcse(runs[, "disagree"])),
    measure("coverage", share_mcse(runs[, "best2"])),
    measure("classical_coverage", share_mcse(runs[, "classical"]))
  )
}))
utils::write.csv(tests, "inst/validation/tools-tests.csv", row.names = FALSE)
print(tests[, !grepl("_mcse", names(tests))], digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Burkner, P.-C. (2017). brms: An R package for Bayesian multilevel models using
# Stan. Journal of Statistical Software, 80(1), 1-28.
# https://doi.org/10.18637/jss.v080.i01
#
# Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the sensitivity of
# online controlled experiments by utilizing pre-experiment data. In Proceedings
# of the Sixth ACM International Conference on Web Search and Data Mining (pp.
# 123-132). https://doi.org/10.1145/2433396.2433413
