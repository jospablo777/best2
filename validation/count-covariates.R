# Counts with a covariate whose effect on the mean is linear, not
# log-linear. Part 1: one large test of 200,000 users per arm, where a
# negative binomial regression averaged over the covariate (MASS::glm.nb) is
# set against a Poisson regression averaged the same way and against the arm
# means. Part 2: coverage of the 95% interval of the difference from
# best_fit(family = "count", covariates = ), the linear adjustment, in 200
# tests of 1,500 users per arm, with its width over the unadjusted interval.
#
#   Rscript validation/count-covariates.R
# Results: inst/validation/count-covariates.csv
#
# Depends: fit count

pkgload::load_all(quiet = TRUE, debug = FALSE)

simulate <- function(n) {
  arm <- rep(c("old", "new"), each = n)
  pre <- stats::rnbinom(2 * n, mu = 2, size = 1)
  mu <- ifelse(arm == "new", 1.1, 1) * 1.2 * (1 + pre) / 3
  data.frame(arm, pre, orders = stats::rnbinom(2 * n, mu = mu, size = 1.5))
}

set.seed(3)
large <- simulate(200000)
truth <- 0.1 * 1.2 * mean(1 + large$pre) / 3
averaged <- function(model) {
  vapply(c("old", "new"), function(a) {
    rows <- large[large$arm == a, ]
    fit <- if (model == "negative binomial") {
      MASS::glm.nb(orders ~ pre, data = rows)
    } else {
      stats::glm(orders ~ pre, family = stats::poisson(), data = rows)
    }
    mean(stats::predict(fit, newdata = large, type = "response"))
  }, numeric(1))
}
arm_means <- tapply(large$orders, large$arm, mean)[c("old", "new")]
part1 <- do.call(rbind, lapply(
  c("negative binomial", "Poisson"),
  function(model) {
    means <- averaged(model)
    data.frame(
      check = paste("averaged", model, "regression"),
      old = means[["old"]], new = means[["new"]],
      difference = means[["new"]] - means[["old"]],
      relative_to_arm_means = mean(means / arm_means) - 1
    )
  }
))
part1 <- rbind(part1, data.frame(
  check = "arm means", old = arm_means[["old"]], new = arm_means[["new"]],
  difference = diff(arm_means), relative_to_arm_means = 0
))
part1$truth <- truth

quiet <- function(expr) suppressMessages(suppressWarnings(expr))
one <- function(rep) {
  set.seed(5000 + rep)
  data <- simulate(1500)
  # The true difference for this population of users.
  population <- 0.1 * 1.2 * mean(1 + data$pre) / 3
  adjusted <- quiet(best_fit(data, orders, arm,
    reference = "old", family = "count", covariates = pre, seed = rep
  ))
  plain <- quiet(best_fit(data, orders, arm,
    reference = "old", family = "count", seed = rep
  ))
  a <- stats::quantile(adjusted$draws$difference, c(0.025, 0.975))
  p <- stats::quantile(plain$draws$difference, c(0.025, 0.975))
  data.frame(
    covered = a[1] <= population && population <= a[2],
    plain_covered = p[1] <= population && population <= p[2],
    width_ratio = unname(diff(a) / diff(p))
  )
}
part2 <- do.call(rbind, lapply(1:200, one))
summary <- rbind(
  data.frame(
    check = part1$check, value = part1$relative_to_arm_means,
    detail = sprintf(
      "difference %.4f, truth %.4f", part1$difference, part1$truth
    )
  ),
  data.frame(
    check = c(
      "coverage, linear adjustment", "coverage, without covariates",
      "median width ratio"
    ),
    value = c(
      mean(part2$covered), mean(part2$plain_covered),
      stats::median(part2$width_ratio)
    ),
    detail = sprintf("200 tests, MC SE %.3f", sqrt(0.95 * 0.05 / 200))
  )
)
utils::write.csv(summary, "inst/validation/count-covariates.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE)
