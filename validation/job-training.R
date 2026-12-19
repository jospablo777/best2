# A published analysis of real data. The National Supported Work program gave
# job training to people chosen at random, and Imbens & Rubin (2015, sec.
# 8.10, table 8.6) estimate its effect on the earnings of 1978, in thousands
# of dollars. 31% of the 445 men earned nothing, so the means are compared with
# family = "mean" and with family = "hurdle", next to the published numbers.
#
# The data belong to Dehejia & Wahba (1999) and LaLonde (1986) and are free for
# non-commercial use with attribution, so the script downloads them from
# https://users.nber.org/~rdehejia/nswdata2.html and stores only the results.
#
#   Rscript validation/job-training.R
# Results: inst/validation/job-training.csv

pkgload::load_all(quiet = TRUE, debug = FALSE)

read_arm <- function(name) {
  utils::read.table(paste0(
    "https://users.nber.org/~rdehejia/data/nswre74_", name, ".txt"
  ))
}
men <- rbind(read_arm("control"), read_arm("treated"))
names(men) <- c(
  "treated", "age", "education", "black", "hispanic", "married", "no_degree",
  "earnings_1974", "earnings_1975", "earnings_1978"
)
men$arm <- factor(
  ifelse(men$treated == 1, "training", "control"), c("control", "training")
)
men$earnings <- men$earnings_1978 / 1000
stopifnot(nrow(men) == 445, sum(men$treated) == 185)

summary_of <- function(analysis, fit) {
  d <- fit$draws$difference
  data.frame(analysis = analysis, effect = mean(d), sd = stats::sd(d))
}
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
results <- rbind(
  data.frame(
    analysis = c(
      "Published: difference in means (Neyman)",
      "Published: normal model",
      "Published: two-part lognormal model with covariates"
    ),
    effect = c(1.79, 1.79, 1.57), sd = c(0.63, 0.63, 0.74)
  ),
  summary_of(
    "best2: family = \"mean\"",
    best_fit(men, earnings, arm, family = "mean", seed = 1)
  ),
  summary_of(
    "best2: family = \"hurdle\"",
    quiet(best_fit(men, earnings, arm, family = "hurdle", seed = 1))
  )
)
hurdle <- quiet(best_fit(men, earnings, arm, family = "hurdle", seed = 1))
print(hurdle$mean_test)
stopifnot(nrow(wrong_lognormal_means(hurdle$mean_test)) > 0)
utils::write.csv(results, "inst/validation/job-training.csv", row.names = FALSE)
print(results, digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Dehejia, R. H., & Wahba, S. (1999). Causal effects in nonexperimental studies:
# Reevaluating the evaluation of training programs. Journal of the American
# Statistical Association, 94(448), 1053-1062.
# https://doi.org/10.1080/01621459.1999.10473858
#
# Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics,
# social, and biomedical sciences. Cambridge University Press.
# https://doi.org/10.1017/CBO9781139025751
#
# LaLonde, R. J. (1986). Evaluating the econometric evaluations of training
# programs with experimental data. The American Economic Review, 76(4),
# 604-620.
