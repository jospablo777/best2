# Extracted from test-plan.R:3

# test -------------------------------------------------------------------------
baseline <- withr::with_seed(1, stats::rnorm(500, 10, 2))
candidates <- best_rope(baseline, cost = 0.5, margin = 0.02, n = 400)
