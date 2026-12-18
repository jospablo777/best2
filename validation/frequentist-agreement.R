# How far the Bayesian difference and Yuen's trimmed-mean difference fall
# apart when the model fits, to set the thresholds of the agreement check in
# best_check(). Normal and t(3) data, 20 to 1,000 rows per arm, true
# difference 0.3 SD, 50 data sets each, default priors and sampler.
#
#   Rscript validation/frequentist-agreement.R
# Results: validation/results/frequentist-agreement.csv

devtools::load_all(quiet = TRUE)
settings <- expand.grid(
  n = c(20, 50, 200, 1000), data = c("normal", "t3"),
  rep = 1:50, stringsAsFactors = FALSE
)
rows <- lapply(seq_len(nrow(settings)), function(i) {
  s <- settings[i, ]
  set.seed(i)
  draw <- function(n) {
    if (s$data == "normal") stats::rnorm(n) else stats::rt(n, 3)
  }
  d <- data.frame(
    g = rep(c("a", "b"), each = s$n),
    y = c(draw(s$n), 0.3 + draw(s$n))
  )
  fit <- suppressMessages(suppressWarnings(
    best_fit(d, y, g, reference = "a", seed = i)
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
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(results, "validation/results/frequentist-agreement.csv",
  row.names = FALSE
)
summary <- stats::aggregate(
  cbind(abs_gap_99 = abs(gap), ratio_01 = width_ratio, ratio_99 = width_ratio) ~
    n + data,
  results,
  function(v) v
)
for (key in split(results, list(results$n, results$data))) {
  cat(sprintf(
    "%-6s n=%4d  |gap| 99%%: %.2f  max %.2f   width ratio 1%%-99%%: %.2f-%.2f\n",
    key$data[1], key$n[1], stats::quantile(abs(key$gap), 0.99),
    max(abs(key$gap)), stats::quantile(key$width_ratio, 0.01),
    stats::quantile(key$width_ratio, 0.99)
  ))
}
