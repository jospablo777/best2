# priors print their parameters

    Code
      best_priors()
    Output
      Priors: default
        difference: 95% of the prior lies between -4.9 SD and 4.9 SD, centred on no
                    difference. It counts as less than 1 row per arm of data.
        scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
        normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
                    29): 27% of the prior on clear outliers (nu below 10), 37% on
                    nearly normal data (above 30).
        See best_prior_guide() for other choices and autoplot() of the priors for a
        picture.

---

    Code
      best_priors(effect = prior_normal(0, 2), nu = prior_gamma())
    Output
      Priors: default, with your own for the difference and nu
        difference: 95% of the prior lies between -3.9 and 3.9, centred on no
                    difference. Give the outcome's SD to see how many rows of data
                    it counts as.
        scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
        normality:  nu follows Gamma(2, 0.1), above 1.
        See best_prior_guide() for other choices and autoplot() of the priors for a
        picture.

