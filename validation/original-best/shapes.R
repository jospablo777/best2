# The data of the comparison with the original BEST, drawn the same way inside
# and outside its container: two groups whose centers differ by 0.1. The last
# ones repeat values, as large samples of real data do. In "zeros_60" 60% of the
# rows are zero and the rest of group b is 20% larger, so the means differ by
# 0.13 and both centers sit on the zeros.
draw_groups <- function(shape, n, seed) {
  set.seed(seed)
  one <- switch(shape,
    normal = function() stats::rnorm(n),
    t4 = function() stats::rt(n, 4),
    skewed = function() stats::rgamma(n, 0.5),
    # As revenue: the mean, where the chains of BEST start, is 7.4 and the
    # center near 0.6.
    long_tail = function() stats::rlnorm(n, 0, 2),
    outliers = function() {
      stats::rnorm(n) * ifelse(stats::runif(n) < 0.01, 50, 1)
    },
    # Prices in steps of 0.1, with a SD of 0.7.
    rounded = function() round(stats::rgamma(n, 0.5), 1),
    zeros_30 = function() (stats::runif(n) > 0.3) * stats::rlnorm(n),
    zeros_45 = function() (stats::runif(n) > 0.45) * stats::rlnorm(n),
    zeros_60 = function() (stats::runif(n) > 0.6) * stats::rlnorm(n)
  )
  a <- one()
  if (startsWith(shape, "zeros")) {
    return(list(a = a, b = 1.2 * one()))
  }
  list(a = a, b = one() + 0.1)
}
