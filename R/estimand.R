# What the number called `difference` estimates, in one sentence. Every print of
# an effect says it, since a difference in centers read as a difference in means
# is the most likely misuse of the package.
estimand_of <- function(fit) {
  family <- fit$family %||% "student"
  adjusted <- length(fit$names$covariates) > 0
  what <- if (means_only(fit)) {
    "means, whatever the shape of the values"
  } else {
    switch(family,
      student = paste(
        "centers, the location of a Student-t distribution, which are the",
        "means only if the values are symmetric"
      ),
      binomial = "rates",
      count = paste0(
        "mean counts per unit",
        if (!is.null(fit$names$exposure)) " of exposure"
      ),
      lognormal = "means, if the values are lognormal",
      hurdle = paste(
        "means per row, zeros included, if the values above zero are lognormal"
      ),
      survival = paste(
        "mean time without the event up to", format(signif(fit$horizon, 4))
      )
    )
  }
  if (is_paired(fit)) {
    return(paste0(
      "the mean difference within pairs",
      if (!means_only(fit)) ", as the center of the differences"
    ))
  }
  if (nrow(fit$arms) == 1) {
    return(paste0(
      "the ", center_name(fit), " minus ", format(fit$arms$reference_value)
    ))
  }
  paste0(
    "the difference in ", what,
    if (adjusted) {
      ", at equal covariates, for the population that the rows come from"
    }
  )
}

# Muted, under a title.
cat_estimand <- function(x) {
  what <- if (inherits(x, "best2_fit")) {
    estimand_of(x)
  } else {
    attr(x, "estimand", exact = TRUE)
  }
  if (!is.null(what)) {
    cat_wrapped(ui_muted(paste0("Estimates ", what, ".")))
  }
}
