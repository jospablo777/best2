# Posterior summaries from BEST 0.5.4 with its default priors. They are stored
# so that the tests do not need JAGS. Requires JAGS, rjags and
# mikemeredith/BEST. Run from the package root.

load("data/smart_drug.rda")
set.seed(20261217)
outliers <- function(n) rnorm(n, 40, 8) + rbinom(n, 1, 0.05) * rnorm(n, 0, 40)

datasets <- list(
  smart_drug = split(smart_drug$iq, smart_drug$group),
  outliers_100 = list(outliers(100), outliers(100) + 3),
  normal_8 = list(rnorm(8, 10, 1), rnorm(8, 11.5, 2)),
  unequal_20_60 = list(rnorm(20, 0, 1), rt(60, 3) * 2 + 1)
)

summarize_best <- function(values) {
  fit <- BEST::BESTmcmc(
    values[[1]],
    values[[2]],
    numSavedSteps = 60000,
    rnd.seed = 1,
    parallel = FALSE,
    verbose = FALSE
  )
  draws <- list(
    difference = fit$mu2 - fit$mu1,
    sigma_reference = fit$sigma1,
    sigma_treatment = fit$sigma2,
    nu = fit$nu
  )
  summary <- draws |>
    purrr::map(\(x) matrix(x, ncol = 3)) |>
    purrr::map(\(x) {
      data.frame(
        mean = mean(x),
        mean_se = posterior::mcse_mean(x),
        q025 = quantile(x, 0.025, names = FALSE),
        q025_se = posterior::mcse_quantile(x, 0.025, names = FALSE),
        q975 = quantile(x, 0.975, names = FALSE),
        q975_se = posterior::mcse_quantile(x, 0.975, names = FALSE)
      )
    }) |>
    purrr::list_rbind(names_to = "variable")
  list(reference = values[[1]], treatment = values[[2]], summary = summary)
}

datasets |>
  purrr::map(summarize_best) |>
  saveRDS("tests/testthat/fixtures/best_reference.rds", version = 2)
