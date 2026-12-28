# Conditions raised by the package.
#
# Every condition has a specific class, used in tests, and a broad class that
# users can catch. The table below is the single list of specific classes;
# `test-conditions.R` checks that every class raised in R/ appears in it.

condition_classes <- c(
  # Input errors, raised before sampling
  best2_error_not_data_frame = "best2_error_input",
  best2_error_grouped_data = "best2_error_input",
  best2_error_lazy_table = "best2_error_input",
  best2_error_missing_column = "best2_error_input",
  best2_error_outcome_type = "best2_error_input",
  best2_error_missing_values = "best2_error_input",
  best2_error_infinite_values = "best2_error_input",
  best2_error_group_levels = "best2_error_input",
  best2_error_reference_required = "best2_error_input",
  best2_error_reference_unknown = "best2_error_input",
  best2_error_too_few_rows = "best2_error_input",
  best2_error_constant_group = "best2_error_input",
  best2_error_point_mass = "best2_error_input",
  best2_error_binary_outcome = "best2_error_input",
  best2_error_exact_covariate = "best2_error_input",
  best2_error_rope_shape = "best2_error_input",
  best2_error_mass = "best2_error_input",
  best2_error_nu_limit = "best2_error_input",
  best2_error_bad_argument = "best2_error_input",
  best2_error_covariate = "best2_error_input",
  best2_error_bad_fit = "best2_error_input",
  best2_error_worker = "best2_error_input",
  best2_error_old_fit = "best2_error_input",
  best2_error_prior_only = "best2_error_input",
  best2_error_two_arms_only = "best2_error_input",
  best2_error_no_rope = "best2_error_input",
  best2_error_bad_dots = "best2_error_input",
  best2_error_unsupported = "best2_error_unsupported",
  # Warnings about the data
  best2_warning_ordinal = "best2_warning_data",
  best2_warning_srm = "best2_warning_data",
  best2_warning_large_mass = "best2_warning_data",
  best2_warning_only_winners = "best2_warning_data",
  best2_message_few_tests = "best2_message_info",
  best2_warning_repeated_units = "best2_warning_data",
  best2_message_group_sizes = "best2_message_info",
  best2_message_arms_apart = "best2_message_info",
  best2_message_covariate_moved = "best2_message_info",
  best2_warning_peeking = "best2_warning_data",
  best2_warning_early_look = "best2_warning_data",
  best2_warning_weak_surrogate = "best2_warning_data",
  best2_message_denominator_moved = "best2_message_info",
  best2_message_empty_blocks = "best2_message_info",
  best2_message_demand_rises = "best2_message_info",
  best2_message_robust_known_se = "best2_message_info",
  best2_message_small_reference = "best2_message_info",
  best2_message_linear_probability = "best2_message_info",
  best2_message_linear_count = "best2_message_info",
  best2_message_centers_widened = "best2_message_info",
  best2_message_small_arm = "best2_message_info",
  best2_message_lognormal_rows = "best2_message_info",
  best2_message_long_tail = "best2_message_info",
  best2_message_pairs_dropped = "best2_message_info",
  best2_message_few_discordant = "best2_message_info",
  best2_message_count_too_wide = "best2_message_info",
  best2_message_count_widened = "best2_message_info",
  best2_message_linear_hurdle = "best2_message_info",
  best2_warning_few_rows_per_covariate = "best2_warning_data",
  best2_warning_covariate_no_overlap = "best2_warning_data",
  best2_warning_skew = "best2_warning_data",
  best2_warning_influential = "best2_warning_data",
  best2_warning_horizon = "best2_warning_data",
  best2_warning_lognormal_mean = "best2_warning_data",
  best2_warning_exposure_rate = "best2_warning_data",
  best2_warning_mean_skewness = "best2_warning_data",
  best2_warning_prior_sensitive = "best2_warning_data",
  best2_warning_prior_conflict = "best2_warning_data",
  # Warnings about the sampler
  best2_warning_not_converged = "best2_warning_convergence",
  best2_warning_divergences = "best2_warning_convergence",
  # Messages
  best2_message_point_mass = "best2_message_info",
  best2_message_ties = "best2_message_info",
  best2_message_missing_covariate = "best2_message_info",
  best2_message_time = "best2_message_info",
  best2_message_many_arms = "best2_message_info",
  best2_message_two_stage = "best2_message_info",
  best2_message_infinite_sd = "best2_message_info",
  best2_message_loo_skipped = "best2_message_info",
  best2_message_lower_bound = "best2_message_info",
  best2_message_shift_small_n = "best2_message_info",
  best2_message_powerscale_uniform = "best2_message_info",
  best2_message_powerscale_unreliable = "best2_message_info",
  best2_message_small_yuen = "best2_message_info",
  best2_message_equivalence_unreachable = "best2_message_info",
  best2_message_decision_unstable = "best2_message_info",
  best2_message_no_decision = "best2_message_info",
  best2_message_scaling_first_look = "best2_message_info",
  best2_message_monitor_time = "best2_message_info",
  best2_error_unplanned_look = "best2_error_input",
  best2_error_no_new_data = "best2_error_input",
  best2_error_plan_mismatch = "best2_error_input",
  best2_warning_trend = "best2_warning_data"
)

condition_class <- function(class) {
  parent <- condition_classes[class]
  if (is.na(parent)) {
    cli::cli_abort("Unknown condition class {.val {class}}.", .internal = TRUE)
  }
  c(class, unname(parent))
}

best2_abort <- function(message, class, ..., call = rlang::caller_env(),
                        .envir = rlang::caller_env()) {
  cli::cli_abort(
    message,
    class = condition_class(class),
    ...,
    call = call,
    .envir = .envir
  )
}

best2_warn <- function(message, class, ..., .envir = rlang::caller_env()) {
  cli::cli_warn(message, class = condition_class(class), ..., .envir = .envir)
}

# Messages can be silenced with options(best2.quiet = TRUE). Warnings and
# errors cannot. A fit keeps the silenced ones too (R/notes.R), so they are
# signalled for it without a word on the console.
best2_inform <- function(message, class, ..., .envir = rlang::caller_env()) {
  if (isTRUE(getOption("best2.quiet", FALSE))) {
    if (keeping_notes()) {
      # Not a message for the rest of the world: only its own classes.
      signalCondition(structure(
        list(message = cli::format_message(message, .envir = .envir)),
        class = c(condition_class(class), "condition")
      ))
    }
    return(invisible())
  }
  cli::cli_inform(message, class = condition_class(class), ..., .envir = .envir)
}
