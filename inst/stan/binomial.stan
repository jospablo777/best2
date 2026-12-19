// Conversion rates of K arms (Gronau et al., 2021, Eq. 1, extended to K
// arms). The log odds of arm k are beta + psi[k] - mean(psi), with psi[1] = 0
// for the reference arm, so psi[k] is the log odds ratio of arm k against the
// reference and beta the mean log odds of the arms. For two arms this is
// beta - psi / 2 and beta + psi / 2: the priors make the rates dependent.
//
// The data are the successes and trials of each arm, sufficient statistics
// for the binomial likelihood, so the cost does not grow with the rows.
functions {
  real component_lpdf(real x, real m, real s, real df) {
    if (is_inf(df)) {
      return normal_lpdf(x | m, s);
    }
    return student_t_lpdf(x | df, m, s);
  }
  real effect_lpdf(vector x, int components, vector m, vector s, vector df,
                   real w) {
    real out = 0;
    for (i in 1:num_elements(x)) {
      real first = component_lpdf(x[i] | m[1], s[1], df[1]);
      if (components == 1) {
        out += first;
      } else {
        out += log_mix(w, first, component_lpdf(x[i] | m[2], s[2], df[2]));
      }
    }
    return out;
  }
}
data {
  int<lower=2> K;
  array[K] int<lower=0> successes;
  array[K] int<lower=0> trials;
  real beta_mean;
  real<lower=0> beta_sd;
  int<lower=1, upper=2> effect_components;
  vector[2] effect_mean;
  vector<lower=0>[2] effect_sd;
  vector<lower=0>[2] effect_df;
  real<lower=0, upper=1> effect_weight;
  int<lower=0, upper=1> prior_only;
}
parameters {
  real beta;
  vector[K - 1] psi_free;
}
transformed parameters {
  vector[K] psi = append_row(0, psi_free);
  vector[K] log_odds = beta + psi - mean(psi);
  // Log prior density, for power-scaling sensitivity.
  real lprior = normal_lpdf(beta | beta_mean, beta_sd)
                + effect_lpdf(psi_free | effect_components, effect_mean,
                              effect_sd, effect_df, effect_weight);
}
model {
  target += lprior;
  if (!prior_only) {
    target += binomial_logit_lpmf(successes | trials, log_odds);
  }
}
generated quantities {
  vector[K] p = inv_logit(log_odds);
  real log_lik = binomial_logit_lpmf(successes | trials, log_odds);
}

// References ---------------------------------------------------------------
//
// Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
// Bayesian inference for the A/B test. Journal of Statistical Software,
// 100(17), 1-39. https://doi.org/10.18637/jss.v100.i17
