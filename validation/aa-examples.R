# What an A/A test of a good and of a bad metric looks like.
#
# Aims. Give the articles one example of each answer of best_aa(). The error
#   rates over many data sets are measured in validation/zeros.R.
# Data-generating mechanisms. Four data sets: two of the package, 10,000
#   visitors whose revenue has 90% zeros and a lognormal tail (log SD 1.5),
#   and the same revenue capped at its 99.9th percentile. Each is split at
#   random 1,000 times.
# Estimand. The share of splits that a t-test calls at the 5% level, for
#   that data set.
# Methods. best_aa().
# Performance measures. The share of calls with its exact 95% interval over
#   the splits. All the splits reuse the same rows, so the interval is about
#   the splits of this data set and says nothing about other data sets.
# Number of experiments. 1,000 splits: the MCSE at 5% is 0.7 points, against
#   the limits of 2.5% and 7.5% (Bradley, 1978).
#
#   Rscript validation/aa-examples.R
# Results: inst/validation/aa-examples.csv
#
# Depends: fit R/aa.R R/metric.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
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
    false_positive_rate_mcse = sqrt(
      aa$false_positive_rate * (1 - aa$false_positive_rate) / 1000
    ),
    binomial_p = aa$binomial_p, uniformity_p = aa$uniformity_p,
    causes = paste(aa$causes$cause, collapse = ", ")
  )
})
out <- do.call(rbind, rows)
utils::write.csv(out, "inst/validation/aa-examples.csv", row.names = FALSE)
print(out, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
