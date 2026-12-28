#' Choose a price from a price test
#'
#' In a price test each visitor sees one price, assigned at random, and buys
#' or not. `best_price()` estimates the share who buy at each price (the
#' demand curve), the profit per visitor it implies, and which of the tested
#' prices earns the most, with the profit you would give up by choosing each
#' one.
#'
#' A visitor buys when the price is at or below what the product is worth to
#' them, so the share who buy can only fall as the price rises (Koenker & Gu,
#' 2026, sec. 10.1.1). Separate estimates of each price ignore this, and noise
#' can make a higher price look more popular than a lower one. The draws of
#' the shares are therefore made to fall with the price by isotonic regression
#' (Dunson & Neelon, 2003), so neighbouring prices share information.
#' If the data clearly contradict this, a message says so: check the
#' assignment, or whether the price works as a signal of quality, and use
#' `monotone = FALSE`.
#'
#' A test says what happens at the tested prices. Between two of them, the
#' share who buy lies between the shares at both, and nothing more is known
#' without assuming a shape for the curve. The attribute `between` gives the
#' most that a price in each gap could earn, which shows where a further
#' price is worth testing.
#'
#' Profit per visitor counts this purchase only. A price also changes refunds,
#' repeat purchases and how people see the product, which a short test doesn't
#' show.
#'
#' @section Formulas:
#' Price \eqn{v_k} was shown to \eqn{n_k} visitors and \eqn{s_k} bought. With
#' uniform priors the shares have the posteriors
#' \deqn{p_k \mid s_k \sim \mathrm{Beta}(1 + s_k,\; 1 + n_k - s_k).}{p_k |
#'   s_k ~ Beta(1 + s_k, 1 + n_k - s_k).}
#' Each joint draw is replaced by the closest non-increasing sequence, with
#' weights \eqn{n_k}:
#' \deqn{D_k = \min_{i \le k} \max_{j \ge k} \frac{\sum_{l=i}^{j} n_l
#'   p_l}{\sum_{l=i}^{j} n_l}.}{D_k = min over i <= k of max over j >= k of
#'   sum(n_l p_l) / sum(n_l), l from i to j.}
#' With unit cost \eqn{c}, the profit per visitor is \eqn{\pi_k = (v_k - c)
#' D_k}{pi_k = (v_k - c) D_k}, the expected loss of price \eqn{k} is
#' \eqn{E[\max_j \pi_j - \pi_k]}{E[max_j pi_j - pi_k]}, and a price between
#' \eqn{v_k} and \eqn{v_{k+1}}{v_(k+1)} earns less than \eqn{(v_{k+1} - c)
#' D_k}{(v_(k+1) - c) D_k}.
#'
#' @param data A data frame with one row per visitor, or one row per price
#'   with `visitors`.
#' @param price Column with the price each visitor saw.
#' @param bought Column that says whether the visitor bought (0/1 or logical),
#'   or the number of buyers when `visitors` is given.
#' @param visitors Optional column with the number of visitors of each row.
#' @param unit_cost Cost of each sale, in the units of the price. With the
#'   default 0 the profit is the revenue.
#' @param rope Smallest profit per visitor that matters, a positive number.
#'   Adds `p_near_best`, the probability that a price is within `rope` of the
#'   best one.
#' @param monotone `TRUE` (default) makes the share who buy fall with the
#'   price. `FALSE` estimates each price on its own.
#' @param interval `"hdi"` for 95% highest density intervals or `"eti"` for
#'   equal-tailed ones. The default comes from `getOption("best2.interval")`,
#'   which is `"hdi"` unless set.
#' @param draws Number of posterior draws.
#' @param seed Seed of the draws.
#' @returns A tibble of class `best2_price` with one row per price, from the
#'   lowest: `price`, `visitors`, `buyers`; the share who buy, `demand`, and
#'   the `profit` per visitor, each with its posterior median and 95%
#'   credible interval (`_lower`, `_upper`); `p_best`, the probability
#'   that the price earns the most; `expected_loss`, the profit per visitor
#'   given up on average by choosing it; and `p_near_best` with `rope`. The
#'   attribute `best` is the price with the smallest expected loss, and
#'   `between` a tibble with the most a price in each gap could earn.
#'   `autoplot()` draws the demand curve and the profit.
#' @references
#' Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
#' order-constrained parameters in generalized linear models. *Biometrics,
#' 59*(2), 286-295. \doi{10.1111/1541-0420.00035}
#'
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#' @family effects and decisions
#' @export
#' @examples
#' test <- data.frame(
#'   price = c(9, 12, 15, 19),
#'   visitors = c(1500, 1500, 1500, 1500),
#'   buyers = c(141, 124, 96, 63)
#' )
#' prices <- best_price(test, price, buyers,
#'   visitors = visitors, unit_cost = 3, rope = 0.05
#' )
#' prices
#' autoplot(prices)
best_price <- function(data,
                       price,
                       bought,
                       visitors = NULL,
                       unit_cost = 0,
                       rope = NULL,
                       monotone = TRUE,
                       interval = interval_type(),
                       draws = 4000,
                       seed = 1) {
  check_data_frame(data)
  check_number(unit_cost, "unit_cost")
  if (!is.null(rope)) check_number(rope, "rope", min = 0)
  if (!rlang::is_bool(monotone)) {
    best2_abort(
      "{.arg monotone} must be {.code TRUE} or {.code FALSE}.",
      class = "best2_error_bad_argument"
    )
  }
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  check_count(draws, "draws")
  seed <- check_seed(seed)
  counts <- price_counts(
    data,
    select_column(data, rlang::enquo(price), "price"),
    select_column(data, rlang::enquo(bought), "bought"),
    if (!rlang::quo_is_null(rlang::enquo(visitors))) {
      select_column(data, rlang::enquo(visitors), "visitors")
    }
  )
  k <- nrow(counts)
  shares <- with_package_seed(seed, vapply(seq_len(k), function(j) {
    stats::rbeta(
      draws, 1 + counts$buyers[j], 1 + counts$visitors[j] - counts$buyers[j]
    )
  }, numeric(draws)))
  shares <- matrix(shares, ncol = k)
  if (monotone) {
    check_demand_falls(shares, counts$price)
    shares <- falling_draws(shares, counts$visitors)
  }
  earned <- sweep(shares, 2, counts$price - unit_cost, "*")
  top <- do.call(pmax, as.data.frame(earned))
  # The isotonic step can tie the shares of two prices, but their profits
  # still differ, because the prices do.
  winner <- max.col(earned, ties.method = "first")
  middle <- function(x) apply(x, 2, stats::median)
  limits <- function(x) apply(x, 2, compute_interval, 0.95, interval)
  demand_limits <- limits(shares)
  earned_limits <- limits(earned)
  out <- tibble::tibble(
    price = counts$price,
    visitors = counts$visitors,
    buyers = counts$buyers,
    demand = middle(shares),
    demand_lower = demand_limits[1, ],
    demand_upper = demand_limits[2, ],
    profit = middle(earned),
    profit_lower = earned_limits[1, ],
    profit_upper = earned_limits[2, ],
    p_best = tabulate(winner, k) / draws,
    expected_loss = colMeans(top - earned)
  )
  if (!is.null(rope)) {
    out$p_near_best <- colMeans(top - earned <= rope)
  }
  attr(out, "best") <- out$price[which.min(out$expected_loss)]
  attr(out, "between") <- if (monotone) {
    price_gaps(shares, counts$price, unit_cost)
  }
  attr(out, "unit_cost") <- unit_cost
  attr(out, "rope") <- rope
  attr(out, "monotone") <- monotone
  attr(out, "interval") <- interval
  out <- result_table(out, "best2_price")
  out
}

# Visitors and buyers of each price, from the lowest.
price_counts <- function(data, price, bought, visitors,
                         call = rlang::caller_env()) {
  v <- data[[price]]
  check_outcome(v, price, call = call)
  if (any(v < 0)) {
    best2_abort(
      "Prices in {.var {price}} must be zero or more.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  y <- data[[bought]]
  y <- if (is.logical(y)) as.numeric(y) else y
  check_outcome(y, bought, call = call)
  n <- if (is.null(visitors)) rep(1, length(y)) else data[[visitors]]
  if (!is.null(visitors)) {
    check_outcome(n, visitors, call = call)
  }
  ok <- all(y >= 0 & y <= n & y == round(y) & n == round(n))
  if (!ok) {
    best2_abort(
      c(
        if (is.null(visitors)) {
          "{.var {bought}} must hold 0/1 or logical values."
        } else {
          "{.var {bought}} must hold whole numbers between 0 and
           {.var {visitors}}."
        },
        "i" = "With one row per price, give the visitors as
               {.arg visitors}."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  # A price that nobody saw says nothing.
  v <- v[n > 0]
  y <- y[n > 0]
  n <- n[n > 0]
  prices <- sort(unique(v))
  if (length(prices) < 2) {
    best2_abort(
      "A price test needs at least two prices; {.var {price}} has one.",
      class = "best2_error_group_levels",
      call = call
    )
  }
  if (length(prices) > 50) {
    best2_abort(
      c(
        "{.var {price}} has {length(prices)} different prices.",
        "i" = "{.fn best_price} estimates each price shown to a group of
               visitors. Group the prices into at most 50 levels?"
      ),
      class = "best2_error_group_levels",
      call = call
    )
  }
  index <- match(v, prices)
  list2DF(list(
    price = prices,
    visitors = as.numeric(tapply(n, index, sum)),
    buyers = as.numeric(tapply(y, index, sum))
  ))
}

#' Non-increasing version of each draw
#'
#' Weighted isotonic regression by the min-max formula (Dunson & Neelon,
#' 2003), over all draws at once: column k is the smallest over i <= k of the
#' largest over j >= k of the weighted mean of columns i to j.
#' @noRd
falling_draws <- function(x, weights) {
  k <- ncol(x)
  sums <- cbind(0, t(apply(sweep(x, 2, weights, "*"), 1, cumsum)))
  totals <- c(0, cumsum(weights))
  block <- function(i, j) {
    (sums[, j + 1] - sums[, i]) / (totals[j + 1] - totals[i])
  }
  out <- matrix(Inf, nrow(x), k)
  for (i in seq_len(k)) {
    # Largest mean of the blocks that start at i and end at j or later, built
    # from the last column back.
    largest <- rep(-Inf, nrow(x))
    for (j in rev(seq(i, k))) {
      largest <- pmax(largest, block(i, j))
      out[, j] <- pmin(out[, j], largest)
    }
  }
  out
}

# Warns the user when a higher price clearly sold to a larger share. The
# level is split over the pairs of prices (Bonferroni).
check_demand_falls <- function(shares, prices) {
  k <- ncol(shares)
  pairs <- utils::combn(k, 2)
  rises <- apply(pairs, 2, function(p) mean(shares[, p[2]] > shares[, p[1]]))
  if (max(rises) <= 1 - 0.01 / ncol(pairs)) {
    return(invisible())
  }
  worst <- prices[pairs[, which.max(rises)]]
  best2_inform(
    c(
      "A larger share bought at {format_limit(worst[2])} than at
       {format_limit(worst[1])}, more than chance explains.",
      "i" = "Check that the prices were assigned at random. If buyers read
             the price as a sign of quality, use
             {.code monotone = FALSE}."
    ),
    class = "best2_message_demand_rises"
  )
}

# The share who buy at a price between two tested ones is at most the share at
# the lower one, so the profit is below (higher price - cost) times it.
price_gaps <- function(shares, prices, unit_cost) {
  k <- length(prices)
  most <- vapply(seq_len(k - 1), function(j) {
    stats::quantile((prices[j + 1] - unit_cost) * shares[, j],
      c(0.5, 0.975),
      names = FALSE
    )
  }, numeric(2))
  tibble::tibble(
    from = prices[-k], to = prices[-1],
    profit_at_most = most[1, ], profit_at_most_upper = most[2, ]
  )
}

#' @export
print.best2_price <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  best <- attr(x, "best")
  cost <- attr(x, "unit_cost")
  earns <- if (cost == 0) "revenue" else "profit"
  row <- x[x$price == best, ]
  number <- function(v) format_limit(signif(v, 3))
  cat(ui_strong(paste0(
    "Best tested price: ", format_limit(best), " (", earns, " ",
    number(row$profit), " per visitor, ",
    interval_label(interval = attr(x, "interval")), " ",
    number(row$profit_lower), " to ", number(row$profit_upper), ")"
  )), "\n", sep = "")
  cat(
    "  earns the most with probability ", format_percent(row$p_best),
    "; choosing it gives up ", number(row$expected_loss),
    " per visitor on average\n",
    sep = ""
  )
  near <- x[["p_near_best"]]
  if (!is.null(near)) {
    close <- x$price[near >= 0.95]
    cat(
      "  within ", format_limit(attr(x, "rope")),
      " of the best with 95% probability: ",
      if (length(close) == 0) "none yet" else toString(format_limit(close)),
      "\n",
      sep = ""
    )
  }
  gaps <- attr(x, "between")
  if (!is.null(gaps)) {
    top <- gaps[which.max(gaps$profit_at_most), ]
    cat(ui_muted(paste0(
      "  an untested price between ", format_limit(top$from), " and ",
      format_limit(top$to), " could earn at most ",
      number(top$profit_at_most), " per visitor"
    )), "\n", sep = "")
  }
  cat("\n")
  print(tibble::as_tibble(unclass_tibble(x)), ...)
  invisible(x)
}

#' @export
autoplot.best2_price <- function(object,
                                 style = getOption("best2.style", "modern"),
                                 ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  cost <- attr(object, "unit_cost")
  earns <- if (cost == 0) "Revenue" else "Profit"
  best <- attr(object, "best")
  data <- unclass_tibble(object)
  data$chosen <- data$price == best
  points <- function(value, lower, upper) {
    list(
      ggplot2::geom_linerange(
        ggplot2::aes(
          ymin = .data[[lower]], ymax = .data[[upper]],
          color = .data$chosen
        ),
        linewidth = 1
      ),
      ggplot2::geom_point(
        ggplot2::aes(y = .data[[value]], fill = .data$chosen),
        shape = 21, size = 3, color = style$paper, stroke = 0.6
      ),
      ggplot2::scale_color_manual(
        values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
        guide = "none"
      ),
      ggplot2::scale_fill_manual(
        values = c(`TRUE` = style$treatment, `FALSE` = style$ink),
        guide = "none"
      ),
      ggplot2::scale_x_continuous(
        breaks = data$price, labels = format_limit(data$price)
      )
    )
  }
  k <- nrow(data)
  boxes <- tibble::tibble(
    xmin = data$price[-k], xmax = data$price[-1],
    ymin = data$demand[-1], ymax = data$demand[-k]
  )
  demand <- ggplot2::ggplot(data, ggplot2::aes(x = .data$price))
  if (isTRUE(attr(object, "monotone"))) {
    demand <- demand + ggplot2::geom_rect(
      data = boxes,
      ggplot2::aes(
        xmin = .data$xmin, xmax = .data$xmax,
        ymin = .data$ymin, ymax = .data$ymax
      ),
      fill = style$band, inherit.aes = FALSE
    )
  }
  demand <- demand + points("demand", "demand_lower", "demand_upper") +
    ggplot2::scale_y_continuous(
      labels = scales::label_percent(),
      limits = c(0, NA)
    ) +
    ggplot2::labs(x = NULL, y = "Visitors who buy") +
    theme_look(style)
  profit <- ggplot2::ggplot(data, ggplot2::aes(x = .data$price)) +
    points("profit", "profit_lower", "profit_upper") +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(x = "Price", y = paste(earns, "per visitor")) +
    theme_look(style)
  row <- object[object$price == best, ]
  text <- wrap_labels(list(
    title = paste0(
      "A price of ", format_limit(best), " earns the most with probability ",
      format_percent(row$p_best)
    ),
    subtitle = wrap_text(paste0(
      "Points: posterior medians at each tested price. Lines: ",
      interval_label(interval = attr(object, "interval")),
      ". Blue: the price with the smallest expected loss.",
      if (isTRUE(attr(object, "monotone"))) {
        paste(
          " Grey boxes: where demand can lie between two tested prices, at",
          "the medians."
        )
      }
    ))
  ), style)
  patchwork::wrap_plots(demand, profit, ncol = 1) +
    patchwork::plot_annotation(
      title = text$title, subtitle = text$subtitle,
      theme = theme_look(style)
    ) &
    ggplot2::labs(alt = paste0(
      "Share of visitors who buy and ", tolower(earns), " per visitor at ", k,
      " tested prices. ", text$title, "."
    ))
}

# References ----------------------------------------------------------------
#
# Dunson, D. B., & Neelon, B. (2003). Bayesian inference on order-constrained
# parameters in generalized linear models. Biometrics, 59(2), 286-295.
# https://doi.org/10.1111/1541-0420.00035
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
