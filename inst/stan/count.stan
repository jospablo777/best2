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
// The sampler works on eta relative to an estimate from the data and its
// standard error, and on the overdispersion 1 / phi through a softplus,
// 1 / phi = s log(1 + exp(z)), with s the standard error of 1 / phi near
// Poisson, sqrt(2 / (n m^2)). Near Poisson the likelihood of 1 / phi is
// close to a half normal of that scale, and the prior gives z an
// exponential tail; a log map instead met a wall there that made the
// sampler diverge.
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
  // log Gamma(y + phi) - log Gamma(phi) - log y!, summed over a table of
  // the distinct counts of each arm, so the special functions are evaluated
  // once per distinct count and not once per row. Up to `big` they are
  // written as -log(y + phi) - log B(phi, y + 1). Beyond it, close to
  // Poisson, the gradient of that form subtracts two digammas near log(phi)
  // and its rounding grows with phi, so the exact sum
  // sum_{j < y} log(phi + j) is expanded in 1 / phi:
  // y log(phi) + y (y - 1) / (2 phi) - (y - 1) y (2 y - 1) / (12 phi^2),
  // whose next term, about y^4 / (12 phi^3), is below 1e-9 there.
  real count_terms(vector y, vector n, vector log_factorial, vector phi,
                   real big) {
    real out = 0;
    for (t in 1:num_elements(y)) {
      if (phi[t] > big) {
        out += n[t] * (y[t] * log(phi[t]) + y[t] * (y[t] - 1) / (2 * phi[t])
                       - (y[t] - 1) * y[t] * (2 * y[t] - 1)
                         / (12 * square(phi[t]))
                       - log_factorial[t]);
      } else {
        out += n[t] * (-log(y[t] + phi[t]) - lbeta(phi[t], y[t] + 1));
      }
    }
    return out;
  }
  // The terms of one arm that involve the mean of each row,
  // y log m - (y + phi) log(m + phi) + phi log phi, with wy = w .* y. They
  // are written as -y log(1 + phi / m) - phi log(1 + m / phi): grouping
  // them as phi log(m + phi) - phi log phi subtracts two numbers that grow
  // with phi, and near Poisson (phi in the millions) the rounding left the
  // sampler with a noisy gradient.
  real mean_terms(vector wy, vector w, vector log_mean, real phi) {
    real log_phi = log(phi);
    return -dot_product(wy, log1p_exp(log_phi - log_mean))
           - phi * dot_product(w, log1p_exp(log_mean - log_phi));
  }
  // Log likelihood of all rows given the parameters.
  real rows_log_lik(vector table_y, vector table_n, array[] int table_arm,
                    vector log_factorial, real big, vector wy, vector w,
                    vector log_exposure, vector eta, vector phi,
                    array[] int start, array[] int end) {
    real out = count_terms(table_y, table_n, log_factorial, phi[table_arm],
                           big);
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
  // Under a prior on the effect much narrower than the rows, log rates sampled
  // one by one lie on a ridge. For the arms with tied = 1 the parameter is the
  // log rate ratio to the reference, in steps of gap_step from gap_hat.
  array[K] int<lower=0, upper=1> tied;
  vector[K] gap_hat;
  vector<lower=0>[K] gap_step;
  vector<lower=0>[K] over_scale;
}
transformed data {
  vector[N] wy = w .* y;
  vector[T] log_factorial = lgamma(table_y + 1);
  real big = fmax(1e6, 100 * square(1 + max(table_y)));
}
parameters {
  vector[K] eta_raw;
  vector[K] over_raw;
}
transformed parameters {
  vector[K] eta = eta_hat + eta_step .* eta_raw;
  for (k in 1:K) {
    if (tied[k]) {
      eta[k] = eta[1] + gap_hat[k] + gap_step[k] * eta_raw[k];
    }
  }
  vector[K] overdispersion = over_scale .* log1p_exp(over_raw);
  vector[K] phi = inv(overdispersion);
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
  // Jacobians are constant. phi = 1 / (s softplus(z)) adds
  // log |dphi / dz| = -2 log(1 / phi) + log(inv_logit(z)) + log(s).
  target += lprior + sum(-2 * log(overdispersion) + log_inv_logit(over_raw));
  if (!prior_only) {
    target += rows_log_lik(table_y, table_n, table_arm, log_factorial, big,
                           wy, w, log_exposure, eta, phi, start, end);
  }
}
generated quantities {
  // Mean count per unit of exposure in each arm.
  vector[K] rate = exp(eta);
  real log_lik = rows_log_lik(table_y, table_n, table_arm, log_factorial,
                              big, wy, w, log_exposure, eta, phi, start,
                              end);
}

// References ---------------------------------------------------------------
//
// Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
// Bayesian inference for the A/B test. Journal of Statistical Software,
// 100(17), 1-39. https://doi.org/10.18637/jss.v100.i17
//
// Lin, W. (2013). Agnostic notes on regression adjustments to experimental
// data: Reexamining Freedman's critique. The Annals of Applied Statistics,
// 7(1), 295-318. https://doi.org/10.1214/12-AOAS583
