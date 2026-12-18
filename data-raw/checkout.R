# Simulated A/B test of a new checkout page.
#
# 800 users per arm. `minutes` is the time to complete checkout, which is
# right-skewed with a few very slow sessions. `minutes_before` is each user's
# checkout time in the week before the test, a pre-period covariate. The new
# page cuts the typical time by about 0.4 minutes.

set.seed(2026)
n <- 800
baseline <- rlnorm(2 * n, meanlog = log(6), sdlog = 0.35)
arm <- factor(rep(c("old", "new"), each = n), levels = c("old", "new"))
effect <- ifelse(arm == "new", -0.4, 0)
slow <- runif(2 * n) < 0.02
minutes <- baseline + effect + rnorm(2 * n, 0, 0.8) + slow * rexp(2 * n, 1 / 15)
minutes_before <- baseline + rnorm(2 * n, 0, 0.8)

checkout <- tibble::tibble(
  arm = arm,
  minutes = round(pmax(minutes, 0.5), 2),
  minutes_before = round(pmax(minutes_before, 0.5), 2)
)
usethis::use_data(checkout, overwrite = TRUE)
