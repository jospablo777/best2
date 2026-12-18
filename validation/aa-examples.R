# best_aa() on the package data and on revenue with a heavy tail, before
# and after capping at the 99.9th percentile. 1,000 splits each.
#
#   Rscript validation/aa-examples.R
# Results: validation/results/aa-examples.csv

devtools::load_all(quiet = TRUE)
set.seed(1)
revenue <- c(rep(0, 9000), stats::rlnorm(1000, 3, 1.5))
cases <- list(
  "checkout$minutes_before" = data.frame(y = checkout$minutes_before),
  "smart_drug$iq" = data.frame(y = smart_drug$iq),
  "revenue, 90% zeros, lognormal tail" = data.frame(y = revenue),
  "same revenue capped at 99.9th percentile" = data.frame(
    y = pmin(revenue, stats::quantile(revenue, 0.999))
  )
)
rows <- lapply(names(cases), function(name) {
  aa <- best_aa(cases[[name]], y, n_sims = 1000, seed = 1)
  data.frame(
    data = name, rows = aa$n, false_positive_rate = aa$false_positive_rate,
    binomial_p = aa$binomial_p, uniformity_p = aa$uniformity_p,
    causes = paste(aa$causes$cause, collapse = ", ")
  )
})
out <- do.call(rbind, rows)
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(out, "validation/results/aa-examples.csv", row.names = FALSE)
print(out, row.names = FALSE)
