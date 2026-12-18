# Weighted points (vignette("model"), section "Weighted points").
#
# Sampling time grows with the number of rows, because each gradient visits
# every row. An arm is reduced to points that keep a mean, a count and a sum of
# squares, which the Stan model expands to second order. The reduction is
# exact for tied values and for the normal likelihood.

# Reduce one arm. Returns a tibble with `value`, `weight` and `ss`, and an
# attribute `method`: "rows", "distinct" or "bins". `sorted = TRUE` skips the
# sort when the caller already holds the arm in increasing order.
#
# A caller that holds the arm sorted passes `sorted = TRUE`, and may pass what
# it already knows: `n_distinct`, the run `ends` (when there are at most
# `max_distinct` runs), and the median and MAD as `center` and `spread`.
compress_arm <- function(y,
                         max_rows = defaults$max_rows_exact,
                         max_distinct = defaults$max_distinct_exact,
                         n_bins = defaults$n_bins,
                         sorted = FALSE,
                         n_distinct = NULL,
                         ends = NULL,
                         center = NULL,
                         spread = NULL) {
  n <- length(y)
  if (n <= max_rows) {
    return(new_points(y, rep(1, n), rep(0, n), "rows"))
  }
  if (!sorted) {
    y <- sort(y, method = "radix")
  }
  if (is.null(n_distinct) || (n_distinct <= max_distinct && is.null(ends))) {
    ends <- run_ends(y)
    n_distinct <- length(ends)
  }
  if (n_distinct <= max_distinct) {
    return(new_points(
      y[ends], diff(c(0L, ends)), rep(0, length(ends)), "distinct"
    ))
  }
  bin_points(y, n_bins, center, spread)
}

# Last position of each run of equal values in a sorted vector.
run_ends <- function(sorted) {
  c(which(diff(sorted) != 0), length(sorted))
}

sorted_median <- function(sorted) {
  h <- (length(sorted) + 1) / 2
  (sorted[floor(h)] + sorted[ceiling(h)]) / 2
}

# Bins of equal width on asinh((y - median) / MAD), so bins are narrow in the
# centre and wide in the tails, where the log density is flatter. The edges are
# mapped back to the outcome scale, so on sorted values each bin is a slice and
# no vector the size of the arm is created besides the deviations of a bin.
bin_points <- function(sorted, n_bins, center = NULL, spread = NULL) {
  n <- length(sorted)
  center <- center %||% sorted_median(sorted)
  spread <- spread %||% stats::mad(sorted, center = center)
  if (spread <= 0) {
    spread <- stats::IQR(sorted) / 1.349
  }
  if (spread <= 0) {
    spread <- stats::sd(sorted)
  }
  limits <- asinh((sorted[c(1, n)] - center) / spread)
  inner <- seq(limits[1], limits[2], length.out = n_bins + 1)[-c(1, n_bins + 1)]
  cuts <- findInterval(center + spread * sinh(inner), sorted)
  ends <- unique(c(cuts[cuts > 0], n))
  starts <- c(1L, utils::head(ends, -1) + 1L)
  means <- numeric(length(ends))
  ss <- numeric(length(ends))
  for (j in seq_along(ends)) {
    x <- sorted[starts[j]:ends[j]]
    means[j] <- mean(x)
    ss[j] <- sum((x - means[j])^2)
  }
  new_points(means, ends - starts + 1, ss, "bins")
}

# One sorted copy of each arm, read by the data checks, the robust estimates,
# the stored quantiles and the compression, so the rows are sorted once.
arm_profiles <- function(y, index, arms,
                         max_ends = defaults$max_distinct_exact) {
  pieces <- split(y, factor(index, levels = arms$arm))
  lapply(unname(pieces), function(values) {
    sorted <- sort(values, method = "radix")
    ends <- run_ends(sorted)
    counts <- diff(c(0L, ends))
    top <- which.max(counts)
    center <- sorted_median(sorted)
    list(
      sorted = sorted,
      n = length(sorted),
      n_distinct = length(ends),
      top_value = sorted[ends[top]],
      top_count = counts[top],
      median_count = stats::median(counts),
      ends = if (length(ends) <= max_ends) ends,
      median = center,
      mad = stats::mad(sorted, center = center)
    )
  })
}

new_points <- function(value, weight, ss, method) {
  points <- tibble::tibble(value = value, weight = weight, ss = ss)
  attr(points, "method") <- method
  points
}

# Exact log likelihood of the rows and its weighted-point approximation, used
# by the tests and the accuracy study.
loglik_rows <- function(y, center, sigma, nu) {
  if (is.infinite(nu)) {
    return(sum(stats::dnorm(y, center, sigma, log = TRUE)))
  }
  sum(stats::dt((y - center) / sigma, nu, log = TRUE) - log(sigma))
}

loglik_points <- function(points, center, sigma, nu) {
  z <- (points$value - center) / sigma
  if (is.infinite(nu)) {
    return(sum(
      points$weight * (stats::dnorm(z, log = TRUE) - log(sigma)) -
        points$ss / (2 * sigma^2)
    ))
  }
  q <- 1 + z^2 / nu
  sum(
    points$weight * (stats::dt(z, nu, log = TRUE) - log(sigma)) -
      points$ss * (nu + 1) / (2 * nu * sigma^2) * (2 - q) / q^2
  )
}
