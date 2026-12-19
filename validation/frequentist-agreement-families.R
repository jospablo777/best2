# The agreement check of best_check() for the other families: how far the
# Bayesian difference and its classical counterpart fall apart when the
# model fits. Lognormal data with the lognormal family (Welch's means),
# conversions with the binomial family (two proportions) and normal data
# with a covariate (Lin's regression). 30 data sets each.
#
#   Rscript validation/frequentist-agreement-families.R
# Results: inst/validation/frequentist-agreement-families.csv
#
# Depends: fit binomial lognormal R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
one <- function(kind, n, rep) {
  set.seed(1000 * rep + n)
  g <- rep(c("a", "b"), each = n)
  if (kind == "lognormal") {
    d <- data.frame(g = g, y = c(rlnorm(n, 3, 0.8), rlnorm(n, 3.1, 0.8)))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", family = "lognormal",
      seed = rep
    ))
  } else if (kind == "binomial") {
    d <- data.frame(g = g, y = c(runif(n) < 0.10, runif(n) < 0.12))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", family = "binomial",
      seed = rep
    ))
  } else {
    x <- rnorm(2 * n)
    d <- data.frame(g = g, x = x, y = 0.3 * (g == "b") + x + rnorm(2 * n))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", covariates = x,
      seed = rep
    ))
  }
  row <- check_frequentist(fit, d)
  data.frame(
    kind = kind, n = n, rep = rep, gap = row$value,
    status = row$status
  )
}
settings <- expand.grid(
  kind = c("lognormal", "binomial", "covariates"),
  n = c(200, 2000), rep = 1:30, stringsAsFactors = FALSE
)
results <- do.call(rbind, Map(one, settings$kind, settings$n, settings$rep))
utils::write.csv(results, "inst/validation/frequentist-agreement-families.csv",
  row.names = FALSE
)
for (key in split(results, list(results$kind, results$n))) {
  cat(sprintf(
    "%-10s n=%4d  |gap| 99%%: %.2f  max %.2f  warnings: %d of %d\n",
    key$kind[1], key$n[1], stats::quantile(abs(key$gap), 0.99),
    max(abs(key$gap)), sum(key$status == "warning"), nrow(key)
  ))
}
