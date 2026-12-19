# The prior on the spread of the arms in best_pairs(pool = TRUE). With few
# arms the data say little about that spread, so the prior matters. Five
# priors are compared for 3, 4 and 8 arms whose true centers are normal with
# an SD from 0 to 4 standard errors. The posterior is computed on a grid.
#
#   flat        flat on the SD of the arms (Gelman, 2006)
#   shrinkage   uniform on the share that the arms are pulled (Daniels, 1999)
#   half_cauchy, half_cauchy_wide   scales of 1 and 2.5 standard errors
#   half_normal scale of 2 standard errors
#
# Coverage is that of the 95% interval of the winner's lead over the mean of
# the others, the hardest case, since the winner was chosen by the same data.
# `error` is the mean squared error of all the arms over that of no pooling,
# and `luck_left` the share of the winner's luck that stays (negative when the
# pull goes too far).
#
#   Rscript validation/pooling.R
# Results: inst/validation/pooling.csv
#
# Depends: R/pairs.R

tau <- c(0, exp(seq(log(1e-2), log(200), length.out = 300)))
width <- (c(diff(tau), 0) + c(0, diff(tau))) / 2
priors <- list(
  flat = function(t) rep(0, length(t)),
  shrinkage = function(t) log(2 * t) - 2 * log(1 + t^2),
  half_cauchy = function(t) stats::dcauchy(t, 0, 1, log = TRUE),
  half_cauchy_wide = function(t) stats::dcauchy(t, 0, 2.5, log = TRUE),
  half_normal = function(t) stats::dnorm(t, 0, 2, log = TRUE)
)

# Each arm has a standard error of 1.
one <- function(arms, spread) {
  true <- stats::rnorm(arms, 0, spread)
  y <- stats::rnorm(arms, true)
  mean_y <- mean(y)
  squares <- sum((y - mean_y)^2)
  log_lik <- -(arms - 1) / 2 * log(1 + tau^2) - squares / (2 * (1 + tau^2))
  pull <- 1 / (1 + tau^2)
  best <- which.max(y)
  lead <- function(x) x[best] - mean(x[-best])
  contrast <- 1 + 1 / (arms - 1)
  vapply(priors, function(prior) {
    log_p <- log_lik + prior(tau) + log(width)
    p <- exp(log_p - max(log_p))
    p <- p / sum(p)
    keep <- sum(p * (1 - pull))
    estimate <- mean_y + keep * (y - mean_y)
    # Given tau the lead is normal; its variance has no part from the mean,
    # which the contrast cancels.
    between <- sum(p * (1 - pull)^2) - keep^2
    sd <- sqrt(keep * contrast + between * lead(y)^2)
    c(
      covered = abs(lead(estimate) - lead(true)) < stats::qnorm(0.975) * sd,
      error = sum((estimate - true)^2), raw = sum((y - true)^2),
      left = lead(estimate) - lead(true), luck = lead(y) - lead(true)
    )
  }, numeric(5))
}

set.seed(8)
rows <- list()
for (arms in c(3, 4, 8)) {
  for (spread in c(0, 0.5, 1, 2, 4)) {
    runs <- replicate(10000, one(arms, spread))
    means <- apply(runs, 1:2, mean)
    rows[[length(rows) + 1]] <- data.frame(
      arms = arms, true_spread = spread, prior = names(priors),
      coverage = means["covered", ],
      error = means["error", ] / means["raw", ],
      luck_left = means["left", ] / means["luck", ]
    )
  }
}
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/pooling.csv", row.names = FALSE)
worst <- do.call(rbind, lapply(split(summary, summary$prior), function(d) {
  data.frame(
    prior = d$prior[1], least_coverage = min(d$coverage),
    largest_error = max(d$error), most_luck = max(d$luck_left),
    least_luck = min(d$luck_left)
  )
}))
print(worst, row.names = FALSE, digits = 3)
