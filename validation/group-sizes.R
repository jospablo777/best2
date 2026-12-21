# The check of the group sizes (sample ratio mismatch).
#
# Aims. Measure the false alarms of the check at srm_p = 0.001, its power for
#   small losses, and what happens when it is read at every look.
# Data-generating mechanisms. Units assigned with a fair coin, 1,000 to 1,000,000
#   of them, where one arm loses 0%, 1%, 2%, 5% or 10% of its units. For the
#   looks, the same units arrive in 20 equal parts.
# Estimand. Whether the assignment is broken.
# Methods. srm_test(), the chi-square test that best_fit(allocation = ),
#   best_check_data() and best_monitor() use, once at the end and at each of the
#   20 looks (an alarm at any of them counts).
# Performance measures. Share of alarms, with the share that one chi-square test
#   has in theory.
# Number of experiments. 100,000 per cell for the single test, for an MCSE of
#   0.01 points at 0.1%, and 20,000 with looks (0.02 points), against the limits
#   of the scenario "group_sizes" of inference-tolerances.csv.
#
#   Rscript validation/group-sizes.R
# Results: inst/validation/group-sizes.csv
#
# Depends: R/defaults.R R/validate.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

alarm <- function(a, b) {
  statistic <- (a - b)^2 / (a + b)
  statistic > stats::qchisq(defaults$srm_p, 1, lower.tail = FALSE)
}
# The same decision as the function of the package, which takes one test.
check <- vapply(1:200, function(i) {
  set.seed(i)
  n <- stats::rbinom(2, 1000, c(0.5, 0.45))
  alarm(n[1], n[2]) == (srm_test(n, c(0.5, 0.5)) < defaults$srm_p)
}, logical(1))
stopifnot(check)

set.seed(150)
cells <- expand.grid(lost = c(0, 0.01, 0.02, 0.05, 0.1), units = 10^(3:6))
results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  units <- cells$units[j]
  keep <- 1 - cells$lost[j]
  once <- local({
    b <- stats::rbinom(1e5, units, 0.5)
    alarm(units - b, stats::rbinom(1e5, b, keep))
  })
  looks <- local({
    part <- matrix(stats::rbinom(20 * 20000, units / 20, 0.5), 20)
    left <- matrix(stats::rbinom(length(part), part, keep), 20)
    a <- apply(units / 20 - part, 2, cumsum)
    b <- apply(left, 2, cumsum)
    colSums(alarm(a, b)) > 0
  })
  gap <- (1 - keep)^2 * units / 2 / (1 + keep)
  data.frame(
    units = units, lost = cells$lost[j],
    measure("once", share_mcse(once)),
    theory = stats::pchisq(stats::qchisq(defaults$srm_p, 1, lower.tail = FALSE),
      1,
      ncp = gap, lower.tail = FALSE
    ),
    measure("twenty_looks", share_mcse(looks))
  )
}))
utils::write.csv(results, "inst/validation/group-sizes.csv", row.names = FALSE)
print(results, digits = 3, row.names = FALSE)
