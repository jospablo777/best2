#' Simulate an experiment whose answer is known
#'
#' With real data nobody knows the true effect, so nobody can say whether an
#' analysis found it. `best_simulate()` draws an experiment from a known
#' distribution and returns the data together with the truth. Use it to learn
#' how an analysis behaves before you trust it with your own data, to try a
#' plan, or to check a whole pipeline from end to end. The inference tests of
#' best2 use the same scenarios (`vignette("inference-tests")`).
#'
#' @section Scenarios:
#' Each scenario is a distribution that has been used to describe that kind of
#' outcome. The defaults are round numbers of a plausible size and not
#' estimates from any data set; change them with `...`.
#'
#' * `"normal"`: bell-shaped measurements, such as test scores. `mean` 100,
#'   `sd` 15. Real measurements are seldom this tidy: of 440 large sets of
#'   scores none was normal (Micceri, 1989).
#' * `"heavy_tails"`: a t distribution, where extreme values are more common
#'   than in a normal. `mean` 100, `scale` 15, `df` 3.
#' * `"outliers"`: most values are normal, and a share `outliers` (0.1) comes
#'   from a normal `spread` (5) times as wide: a contaminated normal.
#'   `mean` 10, `sd` 2.
#' * `"skewed"`: lognormal values, such as times and amounts, the result of
#'   many small effects that multiply (Limpert et al., 2001). `mean` 20,
#'   `log_sd` 0.8.
#' * `"revenue"`: most visitors spend nothing and the rest a lognormal amount.
#'   `buyers` 0.1 is the share who buy, `basket` 50 their mean, `log_sd` 0.8
#'   its spread. The lift comes from the basket, or from the share of buyers
#'   with `through = "buyers"`.
#' * `"conversion"`: each unit converts or not. `rate` 0.1.
#' * `"orders"`: counts from a negative binomial, where each unit has its own
#'   rate and the rates follow a gamma distribution (Greenwood & Yule, 1920),
#'   the model that Ehrenberg (1959) used for purchases. `mean` 2 and
#'   `dispersion` 1; the variance is `mean + mean^2 / dispersion`.
#' * `"retention"`: time until a unit leaves, from a Weibull distribution
#'   (Weibull, 1951), seen only while the unit is followed. `mean` 40 and
#'   `shape` 0.8, below 1 when the risk of leaving falls with time. Units
#'   join during the test, so each one is followed for between `follow[1]` and
#'   `follow[2]` days, 10 and 60. The truth is the mean time up to
#'   `horizon`, 30.
#' * `"before_after"`: a normal outcome and the same measure before the test,
#'   with correlation `correlation` 0.7, to try covariate adjustment. `mean`
#'   100, `sd` 15.
#'
#' @section The truth:
#' `attr(data, "truth")` is a tibble with one row per arm: its size `n`, the
#' true `mean` and `sd` of the outcome, and the true `difference` and `lift`
#' of that mean against the first arm. In the symmetric scenarios the mean is
#' also the center that the Student-t model estimates. `lift` multiplies the
#' mean of the arm, so `lift = 0` is an A/A test. In `"retention"` it
#' multiplies the mean time without censoring, and `mean`, `difference` and
#' `lift` in the truth are those of the time up to the horizon.
#'
#' @param scenario One of the names above.
#' @param n Units per arm: one number, or one per arm.
#' @param lift True relative change of the mean: one number, or one per
#'   treatment. 0.05 is 5% more than the first arm.
#' @param arms Names of the arms, the reference first. Two or more.
#' @param seed Seed of the draws. `NULL` uses the current random state.
#' @param ... Settings of the scenario, by name, as listed above.
#' @returns A tibble with a factor `arm`, the outcome `y` (`time` and `event`
#'   for `"retention"`), the covariate `before` for `"before_after"`, and the
#'   attribute `truth`.
#' @references
#' Ehrenberg, A. S. C. (1959). The pattern of consumer purchases. *Applied
#' Statistics, 8*(1), 26-41. \doi{10.2307/2985810}
#'
#' Greenwood, M., & Yule, G. U. (1920). An inquiry into the nature of
#' frequency distributions representative of multiple happenings. *Journal of
#' the Royal Statistical Society, 83*(2), 255-279. \doi{10.2307/2341080}
#'
#' Limpert, E., Stahel, W. A., & Abbt, M. (2001). Log-normal distributions
#' across the sciences: Keys and clues. *BioScience, 51*(5), 341-352.
#' \doi{10.1641/0006-3568(2001)051[0341:LNDATS]2.0.CO;2}
#'
#' Micceri, T. (1989). The unicorn, the normal curve, and other improbable
#' creatures. *Psychological Bulletin, 105*(1), 156-166.
#' \doi{10.1037/0033-2909.105.1.156}
#'
#' Weibull, W. (1951). A statistical distribution function of wide
#' applicability. *Journal of Applied Mechanics, 18*(3), 293-297.
#' \doi{10.1115/1.4010337}
#' @family planning
#' @export
#' @examples
#' visits <- best_simulate("revenue", n = 2000, lift = 0.1, seed = 1)
#' visits
#' attr(visits, "truth")
#'
#' # Four arms, one of them worse.
#' four <- best_simulate("conversion",
#'   n = 5000, lift = c(0.05, 0.1, -0.05), rate = 0.2,
#'   arms = c("old", "red", "green", "blue"), seed = 1
#' )
#' attr(four, "truth")
best_simulate <- function(scenario = names(simulation_scenarios),
                          n = 1000,
                          lift = 0,
                          arms = c("control", "treatment"),
                          seed = NULL,
                          ...) {
  scenario <- rlang::arg_match0(scenario[1], names(simulation_scenarios))
  source <- simulation_scenarios[[scenario]]
  settings <- scenario_settings(scenario, source$settings, rlang::list2(...))
  named <- is.character(arms) && length(arms) >= 2 && !anyNA(arms) &&
    !anyDuplicated(arms)
  if (!named) {
    best2_abort(
      "{.arg arms} must hold two or more different names, the reference
       first.",
      class = "best2_error_bad_argument"
    )
  }
  k <- length(arms)
  sizes <- is.numeric(n) && length(n) %in% c(1, k) && !anyNA(n) &&
    all(n >= 2 & n == round(n))
  if (!sizes) {
    best2_abort(
      "{.arg n} must be one whole number of at least 2, or one per arm.",
      class = "best2_error_bad_argument"
    )
  }
  lifts <- is.numeric(lift) && length(lift) %in% c(1, k - 1) &&
    !anyNA(lift) && all(lift > -1 & is.finite(lift))
  if (!lifts) {
    best2_abort(
      "{.arg lift} must be one number above -1, or one per treatment
       ({k - 1}).",
      class = "best2_error_bad_argument"
    )
  }
  n <- rep_len(n, k)
  lift <- c(0, rep_len(lift, k - 1))
  draw <- function() {
    lapply(seq_len(k), function(j) source$draw(n[j], lift[j], settings))
  }
  values <- if (is.null(seed)) draw() else with_package_seed(seed, draw())
  out <- tibble::tibble(
    arm = factor(rep(arms, n), levels = arms),
    dplyr::bind_rows(values)
  )
  moments <- vapply(
    lift, function(l) source$moments(l, settings), c(mean = 0, sd = 0)
  )
  mean <- moments["mean", ]
  attr(out, "truth") <- tibble::tibble(
    arm = arms, n = n, mean = mean, sd = moments["sd", ],
    difference = mean - mean[1], lift = mean / mean[1] - 1
  )
  out
}

# Each scenario: its settings, the draws of one arm whose mean is multiplied
# by 1 + lift, and the true mean and SD of that arm.
simulation_scenarios <- list(
  normal = list(
    settings = list(mean = 100, sd = 15),
    draw = function(n, lift, s) {
      list(y = stats::rnorm(n, s$mean * (1 + lift), s$sd))
    },
    moments = function(lift, s) c(mean = s$mean * (1 + lift), sd = s$sd)
  ),
  heavy_tails = list(
    settings = list(mean = 100, scale = 15, df = 3),
    draw = function(n, lift, s) {
      list(y = s$mean * (1 + lift) + s$scale * stats::rt(n, s$df))
    },
    moments = function(lift, s) {
      c(
        mean = s$mean * (1 + lift),
        sd = if (s$df > 2) s$scale * sqrt(s$df / (s$df - 2)) else Inf
      )
    }
  ),
  outliers = list(
    settings = list(mean = 10, sd = 2, outliers = 0.1, spread = 5),
    draw = function(n, lift, s) {
      wide <- stats::runif(n) < s$outliers
      list(y = stats::rnorm(
        n, s$mean * (1 + lift), s$sd * ifelse(wide, s$spread, 1)
      ))
    },
    moments = function(lift, s) {
      c(
        mean = s$mean * (1 + lift),
        sd = s$sd * sqrt(1 + s$outliers * (s$spread^2 - 1))
      )
    }
  ),
  skewed = list(
    settings = list(mean = 20, log_sd = 0.8),
    draw = function(n, lift, s) {
      list(y = draw_lognormal(n, s$mean * (1 + lift), s$log_sd))
    },
    moments = function(lift, s) {
      m <- s$mean * (1 + lift)
      c(mean = m, sd = m * sqrt(expm1(s$log_sd^2)))
    }
  ),
  revenue = list(
    settings = list(
      buyers = 0.1, basket = 50, log_sd = 0.8, through = "basket"
    ),
    draw = function(n, lift, s) {
      a <- revenue_arm(lift, s)
      buys <- stats::runif(n) < a$buyers
      list(y = ifelse(buys, draw_lognormal(n, a$basket, s$log_sd), 0))
    },
    moments = function(lift, s) {
      a <- revenue_arm(lift, s)
      square <- a$buyers * a$basket^2 * exp(s$log_sd^2)
      m <- a$buyers * a$basket
      c(mean = m, sd = sqrt(square - m^2))
    }
  ),
  conversion = list(
    settings = list(rate = 0.1),
    draw = function(n, lift, s) {
      list(y = stats::rbinom(n, 1, conversion_rate(lift, s)))
    },
    moments = function(lift, s) {
      p <- conversion_rate(lift, s)
      c(mean = p, sd = sqrt(p * (1 - p)))
    }
  ),
  orders = list(
    settings = list(mean = 2, dispersion = 1),
    draw = function(n, lift, s) {
      list(y = stats::rnbinom(
        n,
        mu = s$mean * (1 + lift), size = s$dispersion
      ))
    },
    moments = function(lift, s) {
      m <- s$mean * (1 + lift)
      c(mean = m, sd = sqrt(m + m^2 / s$dispersion))
    }
  ),
  retention = list(
    settings = list(mean = 40, shape = 0.8, follow = c(10, 60), horizon = 30),
    draw = function(n, lift, s) {
      leaves <- stats::rweibull(n, s$shape, weibull_scale(lift, s))
      followed <- stats::runif(n, s$follow[1], s$follow[2])
      list(
        time = pmin(leaves, followed), event = as.integer(leaves <= followed)
      )
    },
    moments = function(lift, s) {
      stays <- function(t) {
        stats::pweibull(t, s$shape, weibull_scale(lift, s), lower.tail = FALSE)
      }
      # Mean and mean square of min(T, horizon).
      m <- stats::integrate(stays, 0, s$horizon, rel.tol = 1e-9)$value
      square <- stats::integrate(
        function(t) 2 * t * stays(t), 0, s$horizon,
        rel.tol = 1e-9
      )$value
      c(mean = m, sd = sqrt(square - m^2))
    }
  ),
  before_after = list(
    settings = list(mean = 100, sd = 15, correlation = 0.7),
    draw = function(n, lift, s) {
      before <- stats::rnorm(n)
      own <- stats::rnorm(n)
      z <- s$correlation * before + sqrt(1 - s$correlation^2) * own
      list(
        y = s$mean * (1 + lift) + s$sd * z,
        before = s$mean + s$sd * before
      )
    },
    moments = function(lift, s) c(mean = s$mean * (1 + lift), sd = s$sd)
  )
)

# Lognormal values with a given mean: the log mean is log(mean) - sd^2 / 2.
draw_lognormal <- function(n, mean, log_sd) {
  stats::rlnorm(n, log(mean) - log_sd^2 / 2, log_sd)
}

revenue_arm <- function(lift, s) {
  buyers <- s$buyers * if (s$through == "buyers") 1 + lift else 1
  check_rate(buyers, "buyers")
  list(
    buyers = buyers,
    basket = s$basket * if (s$through == "basket") 1 + lift else 1
  )
}

conversion_rate <- function(lift, s) {
  rate <- s$rate * (1 + lift)
  check_rate(rate, "rate")
  rate
}

weibull_scale <- function(lift, s) {
  s$mean * (1 + lift) / gamma(1 + 1 / s$shape)
}

check_rate <- function(rate, name) {
  if (rate >= 1) {
    best2_abort(
      "The lift takes {.arg {name}} to {signif(rate, 3)}; a share must stay
       below 1.",
      class = "best2_error_bad_argument",
      call = quote(best_simulate())
    )
  }
}

scenario_settings <- function(scenario, defaults, given,
                              call = rlang::caller_env()) {
  unknown <- setdiff(rlang::names2(given), names(defaults))
  if (length(unknown) > 0) {
    best2_abort(
      c(
        "Unknown {cli::qty(unknown)}setting{?s} {.arg {unknown}} for
         {.val {scenario}}.",
        "i" = "Its settings are {.arg {names(defaults)}}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  settings <- utils::modifyList(defaults, given)
  for (name in setdiff(names(settings), c("through", "follow"))) {
    below_one <- name %in% c("buyers", "rate", "outliers", "correlation")
    value <- settings[[name]]
    ok <- is.numeric(value) && length(value) == 1 && is.finite(value) &&
      value > 0 && (!below_one || value < 1)
    if (!ok) {
      best2_abort(
        "{.arg {name}} must be a positive number{if (below_one) ' below 1'}.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
  }
  if (scenario == "revenue") {
    settings$through <- rlang::arg_match0(
      settings$through, c("basket", "buyers"),
      arg_nm = "through", error_call = call
    )
  }
  if (scenario == "retention") {
    follow <- settings$follow
    ok <- is.numeric(follow) && length(follow) == 2 && !anyNA(follow) &&
      follow[1] >= 0 && follow[1] < follow[2]
    if (!ok) {
      best2_abort(
        "{.arg follow} must be two increasing numbers of days.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
  }
  settings
}
