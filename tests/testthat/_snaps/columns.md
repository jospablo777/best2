# a calculation is refused with the line that adds the column

    Code
      best_fit(d, log(after), arm)
    Condition
      Error in `best_fit()`:
      ! `outcome` must be a column of `data`, and `log(after)` is a calculation.
      i Add it to the data first, with `dplyr::mutate(data, log_after = log(after))`?

# a quotient is no longer read as its numerator

    Code
      best_fit(d, after / before, arm)
    Condition
      Error in `best_fit()`:
      ! `outcome` must be a column of `data`, and `after / before` is a calculation.
      i Add it to the data first, with `dplyr::mutate(data, after_before = after / before)`?

# a formula is refused with the arguments to give

    Code
      best_fit(d, after ~ arm)
    Condition
      Error in `best_fit()`:
      ! `outcome` must be a column of `data`, and `after ~ arm` is a formula.
      i Give the outcome and the group as two arguments, `after` and `arm`?

# a column written as data$y is asked for by its name

    Code
      best_fit(d, d$after, d$arm)
    Condition
      Error in `best_fit()`:
      ! `outcome` must be a column of `data`, by its name.
      i Write `after` in place of `d$after`?

