# Do we get the published answers from published data?
#
# Aims. Repeat four published analyses of real experiments, all in Imbens &
#   Rubin (2015); each one tests another part of the package.
# Data. Job training, an outcome with 31% of zeros (sec. 8.10); television,
#   eight pairs of classes (table 10.1, sec. 10.5); small classes, 16
#   schools with 68 classes (sec. 9.5.2); vitamin A, the effect on those who
#   took what was offered (sec. 23.7). The last three are printed in the
#   book. Those of the first one belong to Dehejia & Wahba (1999) and
#   LaLonde (1986) and are free for non-commercial use with attribution, so
#   the script downloads them from
#   https://users.nber.org/~rdehejia/nswdata2.html and stores only the
#   results.
# Estimand. The one of each published analysis, always a mean.
# Methods. family = "mean", pair = and covariates = of best_fit(), and
#   best_uptake(). One row uses a wrong shape on purpose, the lognormal, and
#   must be far away.
# Performance measures. The posterior mean and SD next to the published
#   estimate and standard error. Nothing is simulated; `best2_mcse` is the
#   Monte Carlo error of the draws.
#
#   Rscript validation/published.R
# Results: inst/validation/published.csv
#
# Depends: fit lognormal R/paired.R R/uptake.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

row <- function(study, what, call, published, published_se, draws) {
  data.frame(
    study = study, effect_of = what, call = call, published = published,
    published_se = published_se, best2 = mean(draws),
    best2_mcse = posterior::mcse_mean(draws), best2_sd = stats::sd(draws)
  )
}

# Job training: earnings of 1978, in thousands of dollars ----------------------

read_arm <- function(name) {
  utils::read.table(paste0(
    "https://users.nber.org/~rdehejia/data/nswre74_", name, ".txt"
  ))
}
men <- rbind(read_arm("control"), read_arm("treated"))
men <- data.frame(
  arm = factor(ifelse(men[[1]] == 1, "training", "control")),
  earnings = men[[10]] / 1000
)
stopifnot(nrow(men) == 445, sum(men$arm == "training") == 185)
means <- best_fit(men, earnings, arm, family = "mean", seed = 1)
hurdle <- quiet(best_fit(men, earnings, arm, family = "hurdle", seed = 1))
stopifnot(nrow(wrong_lognormal_means(hurdle$mean_test)) > 0)

# Television: reading scores of two classes in each of eight schools -----------

reading <- data.frame(
  school = rep(1:8, 2), television = rep(c("no", "yes"), each = 8),
  score = c(
    54.6, 56.5, 75.2, 75.6, 55.3, 59.3, 87.0, 73.7,
    60.6, 55.5, 84.8, 101.9, 70.6, 78.4, 84.2, 108.6
  )
)
television <- best_fit(reading, score, television,
  reference = "no", pair = school, family = "mean", seed = 1
)

# Small classes: mathematics score of each class, by school --------------------

regular <- list(
  c(-0.197, 0.236), c(0.117, 1.190), c(-0.496, 0.225), c(-1.104, -0.956),
  c(-0.126, 0.106), c(-0.597, -0.495), c(0.685, 0.270), c(-0.934, -0.633),
  c(-0.891, -0.856), c(-0.473, -0.807), c(-0.383, 0.313), c(0.474, 0.140),
  c(0.205, 0.296), c(0.742, 0.175), c(-0.434, -0.293), c(0.355, -0.130)
)
small <- list(
  c(0.165, 0.321), c(0.918, -0.202), c(0.341, 0.561, -0.059),
  c(-0.024, -0.450), c(-0.258, -0.083), c(1.151, 0.707), c(0.077, 0.371),
  c(-0.870, -0.496, -0.444, 0.392), c(-0.568, -1.189), c(-0.727, -0.580),
  c(-0.533, 0.458), c(1.001, 0.102, 0.484), c(0.855, 0.509), c(0.618, 0.978),
  c(-0.545, 0.234), c(-0.240, -0.150)
)
classes <- function(size, scores) {
  data.frame(
    size = size, school = paste("school", rep(seq_along(scores), lengths(scores))),
    score = unlist(scores)
  )
}
star <- rbind(classes("regular", regular), classes("small", small))
stratified <- quiet(best_fit(star, score, size,
  reference = "regular", covariates = school, family = "mean", seed = 1
))

# Vitamin A: survival of children, one in five of those offered didn't take it -

children <- data.frame(
  offered = rep(c("no", "yes"), c(11588, 12094)),
  took = rep(c(FALSE, FALSE, TRUE), c(11588, 2419, 9675)),
  survived = rep(
    c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE),
    c(11514, 74, 2385, 34, 9663, 12)
  )
)
vitamin <- best_uptake(children, survived, offered, took, interval = "eti")
takers <- vitamin[vitamin$effect == "takers", ]
z <- stats::qnorm(0.975)

results <- rbind(
  row(
    "LaLonde (1986)", "job training on yearly earnings, thousands of dollars",
    "family = \"mean\"", 1.79, 0.63, means$draws$difference
  ),
  row(
    "LaLonde (1986)", "the same, with the wrong shape",
    "family = \"hurdle\"", 1.79, 0.63, hurdle$draws$difference
  ),
  row(
    "Ball et al. (1973)", "a television program on reading scores",
    "pair = school", 13.4, 4.6, television$draws$difference
  ),
  row(
    "Project STAR", "small classes on mathematics scores",
    "covariates = school", 0.241, 0.092, stratified$draws$difference
  ),
  data.frame(
    study = "Sommer & Zeger (1991)",
    effect_of = "vitamin A on survival, for the children who took it",
    call = "best_uptake()", published = 0.0032, published_se = 0.0012,
    best2 = takers$median, best2_mcse = NA, best2_sd = (takers$upper - takers$lower) / (2 * z)
  )
)
utils::write.csv(results, "inst/validation/published.csv", row.names = FALSE)
print(results[, -2], digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Dehejia, R. H., & Wahba, S. (1999). Causal effects in nonexperimental studies:
# Reevaluating the evaluation of training programs. Journal of the American
# Statistical Association, 94(448), 1053-1062.
# https://doi.org/10.1080/01621459.1999.10473858
#
# Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics,
# social, and biomedical sciences. Cambridge University Press.
# https://doi.org/10.1017/CBO9781139025751
#
# LaLonde, R. J. (1986). Evaluating the econometric evaluations of training
# programs with experimental data. The American Economic Review, 76(4),
# 604-620.
#
# Sommer, A., & Zeger, S. L. (1991). On estimating efficacy from clinical
# trials. Statistics in Medicine, 10(1), 45-52.
# https://doi.org/10.1002/sim.4780100110
