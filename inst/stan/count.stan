// Negative binomial model for counts in K arms, such as orders or errors per
// user. Row i of arm k has mean m_i = e_i * exp(eta_k), with exposure e_i,
// and variance m_i * (1 + m_i / phi_k), Stan's neg_binomial_2. The log rates
// are eta_k = alpha + psi_k - mean(psi) with psi_1 = 0, so psi_k is the log
// rate ratio of arm k against the reference and alpha the mean log rate, the
// structure Gronau et al. (2021) give the log odds in binomial.stan.
//
// Rows with the same arm, count and exposure are merged into one point of
// weight w, so the cost grows with the number of distinct counts and not
// with the rows.
//
// Covariates are left out on purpose. Under a mean model that does not hold,
// the negative binomial score weights residuals by 1 / (1 + m / phi), so
// means averaged over the covariates drift from the arm means; best_fit()
// adjusts counts with the linear model instead (Lin, 2013).
//
// The sampler works on eta and log(1 / sqrt(phi)), each relative to an
// estimate from the data and its standard error, so the posterior has about
// unit scale and warmup is short.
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
  // Terms of the log pmf that depend on the count and phi only,
  // log Gamma(y + phi) - log Gamma(phi) - log y!, written as
  // -log(y + phi) - log B(phi, y + 1), which stays accurate for large phi,
  // where the model is close to Poisson. They are summed over a table of
  // the distinct counts of each arm, so the special functions are evaluated
  // once per distinct count and not once per row.
  real count_terms(vector y, vector n, vector phi) {
    return dot_product(n, -log(y + phi) - lbeta(phi, y + 1));
  }
  // The terms of one arm that involve the mean of each row,
  // y log m - (y + phi) log(m + phi) + phi log phi, with wy = w .* y.
  real mean_terms(vector wy, vector w, vector log_mean, real phi) {
    real log_phi = log(phi);
    vector[num_elements(w)] log_total = log_mean
                                        + log1p_exp(log_phi - log_mean);
    return dot_product(wy, log_mean - log_total)
           - phi * dot_product(w, log_total)
           + phi * log_phi * sum(w);
  }
  // Log likelihood of all rows given the parameters.
  real rows_log_lik(vector table_y, vector table_n, array[] int table_arm,
                    vector wy, vector w, vector log_exposure, vector eta,
                    vector phi, array[] int start, array[] int end) {
    real out = count_terms(table_y, table_n, phi[table_arm]);
    for (k in 1:num_elements(eta)) {
      out += mean_terms(wy[start[k]:end[k]], w[start[k]:end[k]],
                        log_exposure[start[k]:end[k]] + eta[k], phi[k]);
    }
    return out;
  }
}
data {
  int<lower=2> K;
  int<lower=1> N;
  vector<lower=0>[N] y;
  vector<lower=0>[N] w;
  vector[N] log_exposure;
  // The points are sorted by arm; arm k holds points start[k] to end[k].
  array[K] int<lower=1, upper=N> start;
  array[K] int<lower=1, upper=N> end;
  // Distinct counts of each arm and how many units have them.
  int<lower=1> T;
  vector<lower=0>[T] table_y;
  vector<lower=0>[T] table_n;
  array[T] int<lower=1, upper=K> table_arm;
  real center_mean;
  real<lower=0> center_sd;
  int<lower=1, upper=2> effect_components;
  vector[2] effect_mean;
  vector<lower=0>[2] effect_sd;
  vector<lower=0>[2] effect_df;
  real<lower=0, upper=1> effect_weight;
  real<lower=0> phi_shape;            // inverse gamma prior on phi
  real<lower=0> phi_scale;
  int<lower=0, upper=1> prior_only;
  vector[K] eta_hat;
  vector<lower=0>[K] eta_step;
  vector[K] log_kappa_hat;
  vector<lower=0>[K] log_kappa_step;
}
transformed data {
  vector[N] wy = w .* y;
}
parameters {
  vector[K] eta_raw;
  vector[K] log_kappa_raw;
}
transformed parameters {
  vector[K] eta = eta_hat + eta_step .* eta_raw;
  vector[K] phi = exp(-2 * (log_kappa_hat + log_kappa_step .* log_kappa_raw));
  real alpha = mean(eta);
  vector[K - 1] psi_free = eta[2:K] - eta[1];
  // Log prior density, for power-scaling sensitivity.
  real lprior = normal_lpdf(alpha | center_mean, center_sd)
                + effect_lpdf(psi_free | effect_components, effect_mean,
                              effect_sd, effect_df, effect_weight)
                + inv_gamma_lpdf(phi | phi_shape, phi_scale);
}
model {
  // eta is a linear map of (alpha, psi_free) and of eta_raw, so their
  // Jacobians are constant. phi = exp(-2 log kappa) adds log(phi) each.
  target += lprior + sum(log(phi));
  if (!prior_only) {
    target += rows_log_lik(table_y, table_n, table_arm, wy, w, log_exposure,
                           eta, phi, start, end);
  }
}
generated quantities {
  // Mean count per unit of exposure in each arm.
  vector[K] rate = exp(eta);
  real log_lik = rows_log_lik(table_y, table_n, table_arm, wy, w,
                              log_exposure, eta, phi, start, end);
}
