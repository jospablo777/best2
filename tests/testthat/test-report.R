# Every item of the Bayesian analysis reporting guidelines (Kruschke, 2021)
# that best2 can fill must appear in the text.
test_that("the report covers the reporting guidelines", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit))
  text <- paste(report, collapse = " ")
  expect_s3_class(report, "best2_report")
  items <- c(
    "iq", "drug", "placebo", # data and question
    "t distribution", "nu", "ancillary", # likelihood and parameters
    "priors", "Normal", "half-normal", # priors
    "Stan", "rstan", "best2", "seed 1", # software and seed
    "R-hat", "effective sample", "divergent", # diagnostics
    "median", "highest density", "95%", # summary type and mass
    "ROPE", "-2", "2", # region of practical equivalence
    "Sensitivity", "References"
  )
  for (item in items) {
    expect_true(grepl(item, text, fixed = TRUE), label = item)
  }
})

test_that("a report without a decision says so", {
  fit <- local_example_fit()
  expect_message(best_report(fit), class = "best2_message_no_decision")
  report <- suppressMessages(best_report(fit))
  expect_match(report[["decision"]], "No decision rule was applied")
  expect_match(report[["decision"]], "below")
})

test_that("a decision, its rule and its loss enter the report", {
  fit <- local_example_fit()
  report <- best_report(fit, decision = best_decide(fit))
  expect_match(report[["decision"]], "95% of the posterior")
  expect_match(report[["decision"]], "expected loss")
})

test_that("the report refuses objects of the wrong kind", {
  fit <- local_example_fit()
  expect_error(best_report(fit, decision = "better"),
    class = "best2_error_bad_argument"
  )
})

test_that("the report prints as wrapped paragraphs", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit))
  lines <- strsplit(
    paste(format(report, width = 60), collapse = "\n"),
    "\n"
  )[[1]]
  expect_true(all(nchar(lines) <= 60 | grepl("https://", lines)))
})

test_that("every kind of fit gets a report that describes its model", {
  skip_on_cran()
  expected <- list(
    binomial = "binomial",
    lognormal = "log of the outcome",
    hurdle = "two parts",
    one_group = "",
    covariates = "",
    classic = ""
  )
  for (kind in names(expected)) {
    fit <- local_kind_fit(kind)
    report <- suppressMessages(best_report(fit))
    expect_s3_class(report, "best2_report")
    sections <- c("data", "model", "priors", "results")
    expect_true(all(sections %in% names(report)), label = kind)
    if (nzchar(expected[[kind]])) {
      expect_match(report[["model"]], expected[[kind]], label = kind)
    }
    expect_match(report[["references"]], "References:")
    expect_output(print(report))
  }
})

test_that("a conversion report cites Gronau et al. and states the prior", {
  skip_on_cran()
  report <- suppressMessages(best_report(local_kind_fit("binomial")))
  expect_match(report[["references"]], "Gronau")
  expect_match(report[["priors"]], "odds ratio")
})

test_that("sensitivity and checks enter the report", {
  skip_on_cran()
  fit <- local_example_fit()
  sensitivity <- suppressMessages(best_sensitivity(fit))
  check <- suppressMessages(suppressWarnings(best_check(fit)))
  report <- suppressMessages(best_report(fit,
    sensitivity = sensitivity,
    check = check
  ))
  expect_true(all(c("sensitivity", "check") %in% names(report)))
  expect_error(best_report(fit, sensitivity = "no"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_report(fit, check = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("the report states the interval it reports", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit, mass = 0.9))
  expect_match(report[["results"]], "90%")
})

test_that("the report states the plan the test followed", {
  skip_on_cran()
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    looks = best_looks(4), baseline = checkout$minutes_before
  )
  fit <- best_fit(checkout, minutes, arm,
    reference = "old", rope = 0.25, better = "lower", seed = 1
  )
  report <- best_report(fit, plan = plan)
  expect_match(report[["plan"]], substr(plan$hash, 1, 8))
  expect_match(report[["plan"]], "reached the planned 800 rows per arm")
  expect_match(report[["plan"]], "O'Brien-Fleming")
  expect_match(report[["references"]], "Lan, K. K. G.")
  expect_error(best_report(fit, plan = list()),
    class = "best2_error_bad_argument"
  )
})

test_that("the report writes either kind of sensitivity result", {
  skip_on_cran()
  fit <- local_example_fit()
  refit <- structure(
    tibble::tibble(
      prior = c("default", "skeptical"), median = c(1, 0.9),
      lower = c(0, -0.1), upper = c(2, 1.9), p_inside = c(0.1, NA),
      converged = c(TRUE, FALSE)
    ),
    method = "refit",
    class = c("best2_sensitivity", "tbl_df", "tbl", "data.frame")
  )
  text <- suppressMessages(best_report(fit, sensitivity = refit))
  expect_match(text[["sensitivity"]], "repeated under other priors")
  expect_match(text[["sensitivity"]], "did not converge")
  scaled <- structure(
    tibble::tibble(
      variable = c("difference", "nu"), prior = c(0.01, 0.2),
      likelihood = c(0.2, 0.1), diagnosis = c("", "prior-data conflict")
    ),
    method = "powerscale",
    class = c("best2_sensitivity", "tbl_df", "tbl", "data.frame")
  )
  text <- suppressMessages(best_report(fit, sensitivity = scaled))
  expect_match(text[["sensitivity"]], "the prior matters for nu")
})

test_that("the report says when the likelihood used weighted points", {
  skip_on_cran()
  big <- withr::with_seed(5, data.frame(
    g = rep(c("a", "b"), each = 3000),
    y = round(c(stats::rnorm(3000, 10), stats::rnorm(3000, 10.2)), 1)
  ))
  fit <- suppressMessages(suppressWarnings(
    best_fit(big, y, g, reference = "a", seed = 1)
  ))
  text <- suppressMessages(best_report(fit))
  expect_match(text[["model"]], "weighted points")
})

test_that("the report names the interval, the quantity and the widening", {
  skip_on_cran()
  data <- withr::with_seed(1, data.frame(
    g = rep(c("a", "b"), each = 300), y = stats::rgamma(600, 0.5)
  ))
  write <- function(fit) {
    text <- suppressMessages(format(best_report(fit)))
    gsub("\\s+", " ", paste(text, collapse = " "))
  }
  skewed <- suppressMessages(best_fit(data, y, g, reference = "a", seed = 1))
  text <- write(skewed)
  expect_match(text, "95% highest density interval (HDI)", fixed = TRUE)
  expect_match(text, "sandwich covariance", fixed = TRUE)
  expect_match(text, "The values are skewed", fixed = TRUE)
  # The covariance is there with a stretch of 1.00 too, which shows no skewness.
  calm <- skewed
  calm$stretch[] <- 1.004
  expect_match(write(calm), "holds for skewed values too", fixed = TRUE)
  expect_match(write(calm), "is 1.00 times that of", fixed = TRUE)
  expect_no_match(write(calm), "The values are skewed", fixed = TRUE)
  calm$priors$effect <- prior_normal(0, 1)
  expect_match(write(calm), "The centers have an additional normal error",
    fixed = TRUE
  )
  expect_no_match(write(calm), "The values are skewed", fixed = TRUE)
  effects <- best_effects(skewed, metrics = "difference")
  expect_match(text, paste0("[", format_number(effects$lower, 3)),
    fixed = TRUE
  )
  withr::with_options(list(best2.interval = "eti"), {
    expect_match(write(skewed), "equal-tailed interval (ETI)", fixed = TRUE)
  })
  means <- best_fit(data, y, g, reference = "a", family = "mean", seed = 1)
  text <- write(means)
  expect_match(text, "difference in the mean of y", fixed = TRUE)
  expect_no_match(text, "center", fixed = TRUE)
  expect_no_match(text, "nu was fixed", fixed = TRUE)
})

report_text <- function(...) {
  text <- paste(format(suppressMessages(best_report(...))), collapse = " ")
  gsub("\\s+", " ", text)
}

test_that("reports describe every kind of model in words", {
  skip_on_cran()
  expect_match(report_text(local_extra_fit("exposure")), "per unit of days")
  expect_match(
    report_text(local_extra_fit("paired")),
    "1 incomplete pairs were left out"
  )
  three <- report_text(local_extra_fit("three"))
  expect_match(three, "between each of 2 arms and the reference arm")
  expect_match(three, "Posterior median and 95%")
  expect_match(report_text(local_extra_fit("mean_one")), "The mean was")
  expect_match(
    report_text(local_extra_fit("mean_two")),
    "The means of the arms were"
  )
  expect_match(
    report_text(local_extra_fit("gaussian_one")),
    "described by a normal distribution with a center"
  )
  expect_match(
    report_text(local_extra_fit("gaussian_two")),
    "normal distribution with its own center"
  )
  expect_match(
    report_text(local_extra_fit("prior_only")),
    "sampled the prior alone"
  )
  expect_match(
    report_text(local_extra_fit("chosen")),
    "chosen by the analyst"
  )
  independent <- report_text(local_extra_fit("rates_independent"))
  expect_match(independent, "exact Beta posteriors")
  expect_match(independent, "uniform Beta\\(1, 1\\) prior")
  expect_match(
    report_text(local_extra_fit("rates_chosen")),
    "chosen by the analyst"
  )
  expect_match(
    report_text(local_extra_fit("exposure")),
    "centred at the pooled rate"
  )
  expect_match(report_text(local_extra_fit("binned")), "values in each bin")
})

test_that("reports say when the sampler failed or diverged", {
  fit <- local_example_fit()
  fit$diagnostics$converged <- FALSE
  fit$diagnostics$failed <- data.frame(variable = "nu")
  fit$diagnostics$divergences <- 3
  text <- report_text(fit)
  expect_match(text, "did not converge for nu")
  expect_match(text, "There were 3 divergent transitions")
})

test_that("reports name the rule, the warnings and the flagged checks", {
  fit <- local_example_fit()
  rule <- report_text(fit, decision = best_decide(fit, rule = "hdi_rope"))
  expect_match(rule, "Kruschke, 2018")
  warned <- fit
  warned$notes <- tibble::tibble(
    type = "warning", class = "best2_warning_skew",
    message = "x The arms are skewed.\ni A hint."
  )
  expect_match(report_text(warned), "best_fit\\(\\) gave a warning")
  checks <- suppressMessages(best_check(fit, data = smart_drug))
  checks$status[1] <- "warning"
  expect_match(report_text(fit, check = checks), "Flagged")
  one <- local_kind_fit("one_group")
  expect_no_error(report_text(one, decision = best_decide(one)))
})

test_that("reports state plans with one look, a Bayes factor or a cap", {
  fit <- local_example_fit()
  one_look <- best_plan(iq, group,
    reference = "placebo", rope = 2, n = 200, sd = 5
  )
  expect_match(report_text(fit, plan = one_look), "one analysis at the end")
  expect_match(report_text(fit, plan = one_look), "rows in the smaller arm")
  factor <- best_plan(iq, group,
    reference = "placebo", rope = 2, n = 200, sd = 5,
    looks = best_looks(4, type = "bayes_factor")
  )
  expect_match(report_text(fit, plan = factor), "Bayes factor")
  candidates <- best_rope(baseline = smart_drug$iq, cost = 1)
  chosen <- best_plan(iq, group,
    reference = "placebo", rope = candidates[1, ], n = 40, sd = 5
  )
  expect_match(report_text(fit, plan = chosen), "region of practical")
})

test_that("the report tells the cost and the bias of the decision", {
  fit <- local_example_fit()
  decision <- suppressMessages(
    best_decide(fit, rope = 1, cost = 0.1, bias = 0.05)
  )
  text <- suppressMessages(best_report(fit, decision = decision))
  text <- gsub("\\s+", " ", paste(unlist(text), collapse = " "))
  expect_match(text, "larger expected value")
  expect_match(text, "a bias that more rows don't remove")
})

# Issue 25: levels to whole percents and counts padded to the same width.
test_that("the report writes levels as given and counts without padding", {
  fit <- local_kind_fit("binomial")
  fit$arms$successes <- c(5L, 120L)
  text <- suppressMessages(best_report(
    fit,
    decision = best_decide(fit, rope = 0.2, threshold = 0.975), mass = 0.975
  ))
  expect_match(text[["data"]], "old (5 of 400)", fixed = TRUE)
  whole <- paste(unlist(text), collapse = " ")
  expect_match(whole, "holds more than 97.5% of the posterior", fixed = TRUE)
  expect_match(whole, "Posterior median and 97.5% highest", fixed = TRUE)
  expect_no_match(whole, "98%", fixed = TRUE)
})

test_that("parameters are named by their arms", {
  two <- local_example_fit()
  expect_equal(
    parameter_text(two, c("sigma_treatment", "difference", "nu")),
    c("sigma of drug", "the difference", "nu")
  )
  three <- local_extra_fit("three")
  labels <- contrast_labels(three)
  expect_equal(
    parameter_text(three, c("mu[1]", "difference[3]")),
    c(paste("mu of", three$arms$name[1]), paste("the difference", labels[2]))
  )
  one <- local_kind_fit("one_group")
  expect_equal(parameter_text(one, c("mu", "sigma")), c("mu", "sigma"))
})

# Until 0.3.2 these reports spoke of centers, of the mean of the logs as that of
# the data, and of a nu that the model doesn't have (issue 32).
test_that("the reports of lognormal and hurdle fits describe their model", {
  skip_on_cran()
  for (kind in c("lognormal", "hurdle")) {
    fit <- local_kind_fit(kind)
    report <- suppressMessages(best_report(fit))
    data <- report[["data"]]
    expect_match(data, "the difference in the mean of", label = kind)
    priors <- report[["priors"]]
    expect_match(priors, "scaled to the logs of the ", label = kind)
    expect_match(priors, "the difference in the means of the logs Normal\\(0, ")
    expect_no_match(priors, "\\bnu\\b|center")
    limits <- exp(prior_quantile(fit_effect_prior(fit), c(0.025, 0.975)))
    expect_match(priors, paste(
      "95% of the prior ratios of medians lie between", signif(limits[1], 2),
      "and", signif(limits[2], 2)
    ), fixed = TRUE)
  }
  expect_match(priors, "For the share of values above zero, the mean log odds")
  expect_match(priors, "logs of the values above zero", fixed = TRUE)

  fit <- local_kind_fit("lognormal")
  fit$priors <- best_priors(effect = prior_normal(0, 0.3))
  chosen <- suppressMessages(best_report(fit))[["priors"]]
  expect_match(chosen, "Normal(0, 0.3), chosen by the analyst", fixed = TRUE)
  expect_match(chosen, "lie between 0.56 and 1.8", fixed = TRUE)
  fit$priors <- best_priors("classic")
  classic <- suppressMessages(best_report(fit))
  expect_match(classic[["priors"]], "broad priors of Kruschke")
  expect_no_match(classic[["priors"]], "\\bnu\\b")
})

# Until 0.3.2 the report gave the threshold of a difference alone (issue 55).
test_that("the report states both thresholds of the rule", {
  fit <- local_example_fit()
  text <- function(...) report_text(fit, decision = best_decide(fit, ...))
  expect_match(text(), "picks the zone that holds more than 95% of the")
  two <- text(threshold = c(0.975, 0.9))
  expect_match(two, "a difference when more than 97.5% of the posterior lies")
  expect_match(two, "equivalence when more than 90% lies inside it")
})

test_that("the report lists what the analyst has to confirm", {
  check <- structure(
    tibble::tibble(
      check = c("a", "b", "c", "d"), arm = NA_character_, value = NA_real_,
      status = c("ok", "warning", "confirm", "skipped"),
      detail = c("One.", "Two.", "Three.", "Four.")
    ),
    class = c("best2_check", "tbl_df", "tbl", "data.frame")
  )
  expect_equal(report_check(check), paste(c(
    "Model checks (best_check()): 1 of 3 passed.",
    "Flagged:", "- Two.", "To confirm:", "- Three."
  ), collapse = "\n"))
  expect_equal(
    report_check(check[1, ]), "Model checks (best_check()): 1 of 1 passed."
  )
})

test_that("the report of counts says who chose the prior", {
  skip_on_cran()
  fit <- local_extra_fit("exposure")
  expect_no_match(report_text(fit), "chosen by the analyst")
  fit$priors <- best_priors(effect = prior_normal(0, 0.2))
  expect_match(
    report_text(fit), "log rate ratio Normal(0, 0.2), chosen by the analyst",
    fixed = TRUE
  )
})

# Until 0.3.2 the prior of one group, or of pairs, counted twice (issue 54).
test_that("the prior of one group is weighed against rows, without arms", {
  one <- local_kind_fit("one_group")
  one$scaling$scale <- 2
  one$priors <- best_priors(effect = prior_normal(1, 0.5))
  # The mean of n rows has variance 4 / n, and this prior 0.25.
  expect_match(report_text(one), "It counts as about 16 rows of data.",
    fixed = TRUE
  )
  two <- local_example_fit()
  two$scaling$scale <- 2
  two$priors <- one$priors
  expect_match(report_text(two), "about 32 rows per arm of data.", fixed = TRUE)
})
