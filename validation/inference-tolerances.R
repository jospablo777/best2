# Tolerances of the inference tests, written before any of the studies ran.
# Change one only with a reason that does not come from a result, and say so
# in the commit. `scenario` "all" holds unless a row names the scenario.
#
#   Rscript validation/inference-tolerances.R
# Results: inst/validation/inference-tolerances.csv

row <- function(quantity, scenario, lower, upper, why) {
  data.frame(quantity, scenario, lower, upper, why)
}

tolerances <- rbind(
  row(
    "coverage", "all", 0.925, 0.975,
    paste(
      "Bradley's (1978) liberal criterion: an error rate of 5% may lie",
      "between 2.5% and 7.5%."
    )
  ),
  row(
    "miss_low", "all", 0.0125, 0.0375,
    paste(
      "Each side of a 95% interval should miss in 2.5% of the tests; the same",
      "criterion, half to one and a half times the rate."
    )
  ),
  row(
    "miss_high", "all", 0.0125, 0.0375,
    "As on the other side."
  ),
  row(
    "false_ship", "all", 0, 0.075,
    paste(
      "With the true effect on the limit of the ROPE, shipping is an error and",
      "the 95% rule allows 5%. An upper limit only: shipping less is safe."
    )
  ),
  row(
    "bias_ratio", "all", -0.1, 0.1,
    paste(
      "Bias over the spread of the estimates. At 0.1 a 95% normal interval",
      "still covers 94.9%, so the bias cannot be noticed."
    )
  ),
  row(
    "spread_ratio", "all", 0.9, 1.1,
    paste(
      "Posterior SD over the real spread of the estimates. At 0.9 an interval",
      "meant to cover 95% covers 92.2%, the edge of the first criterion."
    )
  ),
  row(
    "converged", "all", 0.99, 1,
    "The sampler must work without help in at least 99 of 100 tests."
  ),
  row(
    "bias_ratio", "small", -0.3, 0.1,
    paste(
      "With 15 rows per arm the prior pulls a difference of 0.5 SD toward",
      "zero by design; about -0.18 is expected."
    )
  ),
  row(
    "spread_ratio", "small", 0.9, 1.3,
    paste(
      "The same pull makes the estimates vary less than the posterior says;",
      "a wider interval is the safe side."
    )
  ),
  row(
    "coverage", "small", 0.925, 1,
    "Covering too often is the safe side of the same pull."
  ),
  row(
    "miss_low", "small", 0, 0.05,
    paste(
      "Upper limit only; the true difference is positive, so intervals pulled",
      "toward zero miss more often below it."
    )
  ),
  row(
    "miss_high", "small", 0, 0.0375,
    "Upper limit only, for the same reason."
  ),
  row(
    "coverage", "wrong_model", 0, 0.5,
    paste(
      "Negative control: the Student-t center is not the mean of revenue, so",
      "this must fail. If it passed, the tests could not detect an error."
    )
  )
)

utils::write.csv(
  tolerances, "inst/validation/inference-tolerances.csv",
  row.names = FALSE
)
print(tolerances[, 1:4], row.names = FALSE)
