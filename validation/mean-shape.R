# Two warnings about means, tested on data of known shape (R/mean-shape.R).
#
# 1. lognormal: how often lognormal_gap() says that the lognormal mean is wrong,
#    for data that are lognormal (false alarms, wanted 1%) and for data that
#    are not, with the size of the error of the mean it is there to catch.
# 2. skewness: how often a difference in means is called at the 5% level on
#    each side when the two arms have the same distribution, with arms of
#    equal and unequal size, and how often mean_skewness() passes its limit.
#    The normal model of family = "mean" gives Welch's interval in samples of
#    these sizes, so Welch's statistic stands in for thousands of fits; the
#    cells "mean ..." of validation/stress.R repeat part of it with fits.
#
#   Rscript validation/mean-shape.R [experiments]
# Results: inst/validation/mean-shape.csv
#
# Depends: R/defaults.R R/mean-shape.R R/family-lognormal.R

pkgload::load_all(quiet = TRUE, debug = FALSE)

experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 4000)[1])
cores <- max(1, parallel::detectCores() - 2)

positive <- list(
  "lognormal, log SD 0.5" = function(n) stats::rlnorm(n, 0, 0.5),
  "lognormal, log SD 1" = function(n) stats::rlnorm(n, 0, 1),
  "lognormal, log SD 2" = function(n) stats::rlnorm(n, 0, 2),
  "gamma, shape 0.5" = function(n) stats::rgamma(n, 0.5),
  "gamma, shape 2" = function(n) stats::rgamma(n, 2),
  "Weibull, shape 0.7" = function(n) stats::rweibull(n, 0.7),
  "two kinds of buyers" = function(n) {
    stats::rlnorm(n, 0, 0.5) * ifelse(stats::runif(n) < 0.1, 6, 1)
  }
)
purchases <- function(n, sd) stats::rlnorm(n, 0, sd) * stats::rbinom(n, 1, 0.05)
any_shape <- c(positive[c(1, 2, 4)], list(
  "normal" = function(n) stats::rnorm(n),
  "conversions, 2%" = function(n) stats::rbinom(n, 1, 0.02),
  "revenue, 5% buy, log SD 1" = function(n) purchases(n, 1),
  "revenue, 5% buy, log SD 1.5" = function(n) purchases(n, 1.5)
))

# Every experiment sets its own seed, so the results don't depend on the number
# of cores.
run <- function(one, reps) {
  do.call(rbind, parallel::mclapply(seq_len(reps), function(i) {
    set.seed(i)
    one()
  }, mc.cores = cores))
}

rows <- list()
for (shape in names(positive)) {
  for (n in c(30, 100, 1000)) {
    out <- run(function() {
      test <- lognormal_gap(positive[[shape]](n))
      bad <- test$p < 0.01 && abs(test$ratio - 1) > 0.02
      c(test$ratio, bad)
    }, experiments %/% 4)
    rows[[length(rows) + 1]] <- data.frame(
      study = "lognormal", shape = shape, n_reference = n, n_treatment = n,
      mean_ratio = stats::median(out[, 1]), too_high = NA, too_low = NA,
      warned = mean(out[, 2])
    )
  }
}
sizes <- list(
  c(50, 50), c(500, 500), c(500, 50), c(1000, 500), c(5000, 500),
  c(45000, 5000)
)
for (shape in names(any_shape)) {
  for (n in sizes) {
    out <- run(function() {
      x <- any_shape[[shape]](n[1])
      y <- any_shape[[shape]](n[2])
      if (stats::sd(x) == 0 || stats::sd(y) == 0) {
        return(c(NA, NA, NA))
      }
      z <- (mean(y) - mean(x)) /
        sqrt(stats::var(x) / n[1] + stats::var(y) / n[2])
      skewness <- mean_skewness(c(x, y), rep(c("a", "b"), n), c("a", "b"))
      c(
        z > stats::qnorm(0.95), z < stats::qnorm(0.05),
        abs(skewness) > mean_skewness_limit
      )
    }, experiments)
    rows[[length(rows) + 1]] <- data.frame(
      study = "skewness", shape = shape, n_reference = n[1],
      n_treatment = n[2], mean_ratio = NA,
      too_high = mean(out[, 1], na.rm = TRUE),
      too_low = mean(out[, 2], na.rm = TRUE),
      warned = mean(out[, 3], na.rm = TRUE)
    )
  }
}
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/mean-shape.csv", row.names = FALSE)
print(results, digits = 2)
