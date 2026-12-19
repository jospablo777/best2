// Distribution of true effects across experiments (Azevedo et al., 2019).
//
// Each experiment j reports an estimate with standard error se[j]. The true
// effects follow location + scale * t_nu, written as a scale mixture of
// normals so the sampler sees a non-centred normal: effect = location +
// scale * z / sqrt(w), z ~ N(0, 1), w ~ Gamma(nu / 2, nu / 2). With
// `gaussian`, w is fixed at 1 and the effects are normal.
//
// Estimates and standard errors arrive divided by the SD of the estimates.
data {
  int<lower=1> J;
  vector[J] estimate;
  vector<lower=0>[J] se;
  int<lower=0, upper=1> gaussian;
}
parameters {
  real location;
  real<lower=0> scale;
  real<lower=1> nu;
  vector[J] z;
  vector<lower=0>[J] w;
}
transformed parameters {
  vector[J] effect;
  if (gaussian) {
    effect = location + scale * z;
  } else {
    effect = location + scale * z ./ sqrt(w);
  }
}
model {
  location ~ normal(0, 1);
  scale ~ normal(0, 1);
  nu ~ gamma(2, 0.1);
  z ~ std_normal();
  w ~ gamma(nu / 2, nu / 2);
  estimate ~ normal(effect, se);
}

// References ---------------------------------------------------------------
//
// Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
// Empirical Bayes estimation of treatment effects with many A/B tests: An
// overview. AEA Papers and Proceedings, 109, 43-47.
// https://doi.org/10.1257/pandp.20191003
