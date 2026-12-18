# priors print their parameters

    Code
      best_priors()
    Output
      <best2_priors> default
        effect: Normal(0, pooled SD of the outcome)
        nu:     1 + Exponential(mean 29)

---

    Code
      best_priors(effect = prior_normal(0, 2), nu = prior_gamma())
    Output
      <best2_priors> default
        effect: Normal(0, 2) in outcome units
        nu:     Gamma(2, 0.1), above 1

