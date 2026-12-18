# data must be an ungrouped data frame in memory

    Code
      best_fit(grouped, y, g)
    Condition
      Error in `best_fit()`:
      ! `data` must not be grouped.
      i It is grouped by `g`.
      i Fit one model per group with `dplyr::group_modify()`, or remove the groups with `dplyr::ungroup()`?

# columns must exist

    Code
      best_fit(two_arms(), z, g)
    Condition
      Error in `best_fit()`:
      ! Column `z` doesn't exist.
      i Columns in `data`: `y`, `g`, and `x`.

# the outcome must be numeric and complete

    Code
      best_fit(d, y, g, reference = "a")
    Condition
      Error in `best_fit()`:
      ! `y` has 1 missing value.
      i Remove them with `tidyr::drop_na(data, y)`, or impute them first.

# arms are checked

    Code
      best_fit(d, y, g)
    Condition
      Error in `best_fit()`:
      ! `reference` is required because `g` is a <character> column.
      i Use `reference = "a"` or `reference = "b"`.

# the ROPE is one positive number or two increasing numbers

    Code
      check_rope(c(2, 1))
    Condition
      Error:
      ! `rope` must be one positive number or two increasing numbers, in outcome units.
      x You supplied 2 and 1.
      i Use `rope = 0.5` for differences between -0.5 and 0.5.

# sampler settings are checked

    Code
      best_sampler()
    Output
      <best2_sampler> default
        4 chains of 1000 draws after 1000 warmup (4,000 draws), cores: auto
        adapt_delta: 0.8
        exact points per arm: up to 500

