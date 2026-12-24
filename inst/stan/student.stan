// Student-t model for K arms. Arm 1 is the reference.
//
// Each point is either one observation (w = 1, ss = 0) or a bin of tied or
// nearby observations summarised by its mean y, count w and sum of squares
// around the mean ss. For a bin, the log likelihood is expanded to second
// order around the bin mean; the expansion is exact for the normal likelihood
// and for tied values.
//
// The outcome arrives standardized with constants fixed before sampling.
functions {
  // Log density of the prior on the effect: one component, or a mixture of
  // two with weight w on the first. A component with infinite df is normal.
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
  // The part of the log density of a t that has no observation in it.
  real t_constant(real nu, real s) {
    return lgamma((nu + 1) / 2) - lgamma(nu / 2) - 0.5 * log(nu * pi())
           - log(s);
  }
  // Log likelihood of the points of one arm, with one scale. `center` is a
  // number, or one value per point with covariates.
  real arm_log_lik(vector y, vector w, vector ss, vector center, real s,
                   real nu, int weighted, int gaussian, real w_total) {
    if (weighted == 0) {
      if (gaussian) {
        return normal_lpdf(y | center, s);
      }
      return student_t_lpdf(y | nu, center, s);
    }
    if (weighted == 2 && !gaussian) {
      // The rows share one weight a. The kernel of a t to the power a,
      // (1 + z^2 / nu)^(-a (nu + 1) / 2), is the kernel of a t with
      // df = a (nu + 1) - 1 and scale s sqrt(nu / df), and the built-in
      // density takes a third of the time of the sums below.
      int n = num_elements(y);
      real a = w_total / n;
      real df = a * (nu + 1) - 1;
      if (df > 0.1) {
        real wider = s * sqrt(nu / df);
        return student_t_lpdf(y | df, center, wider)
               - n * t_constant(df, wider) + w_total * t_constant(nu, s);
      }
    }
    vector[num_elements(y)] z2 = square((y - center) / s);
    if (gaussian) {
      return -w_total * (0.5 * log(2 * pi()) + log(s))
             - 0.5 * dot_product(w, z2) - 0.5 * sum(ss) / square(s);
    }
    vector[num_elements(y)] q = 1 + z2 / nu;
    return w_total * t_constant(nu, s)
           - 0.5 * (nu + 1) * dot_product(w, log(q))
           - (nu + 1) / (2 * nu * square(s))
             * dot_product(ss, (2 - q) ./ square(q));
  }
  // All the arms. The points are sorted by arm, so each arm is a slice with one
  // center, one scale and one vector of slopes, and the gradient has a few terms
  // per arm and not several per point.
  real points_log_lik(vector y, vector w, vector ss, matrix X, vector mu,
                      matrix beta, vector sigma, real nu, int weighted,
                      int gaussian, array[] int start, array[] int end,
                      vector w_arm) {
    real out = 0;
    for (k in 1:num_elements(mu)) {
      int a = start[k];
      int b = end[k];
      vector[b - a + 1] center = rep_vector(mu[k], b - a + 1);
      if (cols(X) > 0) {
        center += X[a:b] * beta[k]';
      }
      out += arm_log_lik(y[a:b], w[a:b], ss[a:b], center, sigma[k], nu,
                         weighted, gaussian, w_arm[k]);
    }
    return out;
  }
}
data {
  int<lower=1> K;
  int<lower=1> N;
  vector[N] y;
  vector<lower=0>[N] w;
  vector<lower=0>[N] ss;
  // The points are sorted by arm; arm k holds points start[k] to end[k].
  array[N] int<lower=1, upper=K> arm;
  array[K] int<lower=1, upper=N> start;
  array[K] int<lower=1, upper=N> end;
  // 0 when every point is one observation, 2 when it is one with the weight
  // of its arm, 1 for bins.
  int<lower=0, upper=2> weighted;
  int<lower=0> P;                     // covariates, centred over all arms
  matrix[N, P] X;
  int<lower=0, upper=1> classic;      // priors of Kruschke (2013)
  real prior_mu_mean;
  real<lower=0> prior_mu_sd;
  // Prior on the effect: the difference, or with one group its center.
  int<lower=1, upper=2> effect_components;
  vector[2] effect_mean;
  vector<lower=0>[2] effect_sd;
  vector<lower=0>[2] effect_df;
  real<lower=0, upper=1> effect_weight;
  real<lower=0> prior_sigma_sd;
  real<lower=0> prior_beta_sd;
  int<lower=0, upper=2> nu_type;      // 0 fixed, 1 shifted exponential, 2 gamma
  real<lower=1> nu_lower;
  real<lower=0> nu_shape;
  real<lower=0> nu_rate;
  real<lower=0> nu_value;
  int<lower=0, upper=1> gaussian;     // normal likelihood
  int<lower=0, upper=1> prior_only;
  // Robust estimates of each arm's center and scale and the arm sizes. The
  // parameters are expressed relative to them, so the posterior has about
  // unit scale and warmup is short however many rows the data have. The step
  // of a center is the current sigma over the root of the rows: with few rows
  // the spread of mu follows sigma, and a fixed step makes a funnel that the
  // sampler crosses slowly.
  //
  // Under a prior on the effect much narrower than the rows, centers sampled
  // one by one lie on a ridge that turns with the sigmas. For the arms with
  // tied = 1 the parameter is the distance to the reference (or, with one
  // group, the center), in steps of gap_step from gap_hat. The prior sets the
  // spread of that distance, so the step is fixed.
  array[K] int<lower=0, upper=1> tied;
  // The covariates are centred at their sample means. With a prior on the
  // effect chosen by the user and slopes that differ between the arms, the
  // effect of that prior is the one at the means of the population. The
  // centers move from the first to the second by move_root times standard
  // normal draws (moves = 1).
  int<lower=0, upper=1> moves;
  matrix[K, K] move_root;
  vector[K] gap_hat;
  vector<lower=0>[K] gap_step;
  vector[K] m_hat;
  vector<lower=0>[K] s_hat;
  vector<lower=0>[K] n_arm;
  matrix[K, P] beta_hat;
  // 1 when the arms share one set of slopes: below
  // defaults$rows_per_covariate rows per covariate in an arm, its own slopes
  // made the interval of the difference too wide (validation/adjustment.R).
  int<lower=0, upper=1> common_slopes;
}
transformed data {
  vector[K] w_arm;
  // Prior-only fits use no rescaling, because the prior is wide.
  vector[K] root_n = sqrt(n_arm);
  vector[K] log_sigma_step = prior_only ? rep_vector(1, K)
                                        : inv_sqrt(2 * n_arm);
  vector[K] raw_lower = classic
                        ? (log(0.001) - log(s_hat)) ./ log_sigma_step
                        : rep_vector(negative_infinity(), K);
  vector[K] raw_upper = classic
                        ? (log(1000) - log(s_hat)) ./ log_sigma_step
                        : rep_vector(positive_infinity(), K);
  for (k in 1:K) {
    w_arm[k] = sum(w[start[k]:end[k]]);
  }
}
parameters {
  vector[K] mu_raw;
  vector<lower=raw_lower, upper=raw_upper>[K] sigma_raw;
  array[nu_type > 0] real<lower=nu_lower> nu_free;
  matrix[common_slopes ? 1 : K, P] beta_raw;
  vector[moves ? K : 0] move_raw;
}
transformed parameters {
  real nu = nu_type > 0 ? nu_free[1] : nu_value;
  vector[K] sigma = s_hat .* exp(log_sigma_step .* sigma_raw);
  vector[K] mu = m_hat + (prior_only ? mu_raw : sigma ./ root_n .* mu_raw);
  vector[K] move = rep_vector(0, K);
  if (moves) {
    move = move_root * move_raw;
  }
  for (k in 1:K) {
    if (tied[k]) {
      mu[k] = (K == 1 ? 0 : mu[1]) + gap_hat[k] + gap_step[k] * mu_raw[k]
              + move[1] - move[k];
    }
  }
  matrix[K, P] beta;
  if (common_slopes) {
    // One step for the shared slopes: the SE of a slope pooled over the arms.
    real step = prior_only ? 1 : inv_sqrt(sum(n_arm ./ square(sigma)));
    beta = rep_matrix(beta_hat[1] + step * beta_raw[1], K);
  } else {
    beta = beta_hat + (prior_only ? beta_raw
                       : diag_pre_multiply(sigma ./ root_n, beta_raw));
  }
  real mu_ref = mu[1];
  vector[K - 1] delta = mu[2:K] - mu[1];
  if (moves) {
    delta += move[2:K] - move[1];
  }
  // Log prior density with constants, for power-scaling sensitivity.
  real lprior = common_slopes ? normal_lpdf(beta[1] | 0, prior_beta_sd)
                              : normal_lpdf(to_vector(beta) | 0, prior_beta_sd);
  if (classic) {
    lprior += normal_lpdf(mu | 0, 1000);
    lprior += uniform_lpdf(sigma | 0.001, 1000);
  } else {
    if (K == 1) {
      lprior += effect_lpdf(rep_vector(mu_ref, 1) | effect_components,
                            effect_mean, effect_sd, effect_df,
                            effect_weight);
    } else {
      lprior += normal_lpdf(mu_ref | prior_mu_mean, prior_mu_sd);
      lprior += effect_lpdf(delta | effect_components, effect_mean,
                            effect_sd, effect_df, effect_weight);
    }
    lprior += normal_lpdf(sigma | 0, prior_sigma_sd) + K * log2();
  }
  if (nu_type == 1) {
    lprior += exponential_lpdf(nu - nu_lower | nu_rate);
  } else if (nu_type == 2) {
    lprior += gamma_lpdf(nu | nu_shape, nu_rate)
              - gamma_lccdf(nu_lower | nu_shape, nu_rate);
  }
}
model {
  // Jacobian of sigma = s_hat * exp(step * sigma_raw), and of mu and the P
  // slopes, whose steps are proportional to sigma; shared slopes have one
  // step for all the arms, and distances to the reference a fixed one.
  target += lprior + (prior_only ? 1 : 2 + (common_slopes ? 0 : P))
                     * sum(log(sigma));
  for (k in 1:K) {
    if (tied[k] && !prior_only) {
      target += -log(sigma[k]);
    }
  }
  if (moves) {
    target += std_normal_lpdf(move_raw);
  }
  if (common_slopes && !prior_only) {
    target += P * log(inv_sqrt(sum(n_arm ./ square(sigma))));
  }
  if (!prior_only) {
    target += points_log_lik(y, w, ss, X, mu, beta, sigma, nu, weighted,
                             gaussian, start, end, w_arm);
  }
}
generated quantities {
  // Total log likelihood, for power-scaling sensitivity.
  real log_lik = points_log_lik(y, w, ss, X, mu, beta, sigma, nu, weighted,
                                gaussian, start, end, w_arm);
}
