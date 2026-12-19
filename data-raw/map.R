# Map of best2 for the README and the site: the questions of a test, from
# before the data to after many tests, with the functions that answer them.
#
#   Rscript data-raw/map.R
# Writes man/figures/map-light.png and man/figures/map-dark.png.

library(ggplot2)

stages <- c(
  "Before the data", "While they arrive", "At the end",
  "After many tests"
)
card <- function(stage, question, functions) {
  data.frame(stage = stage, question = question, functions = functions)
}
cards <- rbind(
  card(1, "Does the metric behave?", "best_aa()  best_metric()"),
  card(1, "What difference matters?", "best_rope()"),
  card(1, "How much data?", "best_power()  best_plan()"),
  card(1, "Would it find the truth?", "best_simulate()"),
  card(2, "Are the data sound?", "best_check_data()"),
  card(2, "What do we do today?", "best_monitor()"),
  card(2, "Is more data worth it?", "best_more_data()"),
  card(2, "Does the effect last?", "best_exposure()"),
  card(3, "How big is the difference?", "best_fit()  best_effects()"),
  card(3, "Do we act on it?", "best_decide()"),
  card(3, "Which group is the best?", "best_pairs()  best_rank()"),
  card(3, "Can we trust the answer?", "best_assumptions()  best_check()"),
  card(4, "What did we learn so far?", "best_registry_add()"),
  card(4, "How lucky were the winners?", "best_shrink()"),
  card(4, "What did it bring in total?", "best_impact()"),
  card(4, "How strict should we be?", "best_threshold_sweep()")
)
cards$row <- stats::ave(cards$stage, cards$stage, FUN = seq_along)
cards$x <- cards$stage
cards$y <- 5 - cards$row

draw_map <- function(mode) {
  style <- best2::best_style(mode = mode, background = "transparent")
  heads <- data.frame(x = 1:4, y = 4.72, label = stages)
  arrow <- grid::arrow(length = grid::unit(5, "pt"), type = "closed")
  ggplot() +
    geom_segment(
      data = data.frame(x = 1:3),
      aes(x = x + 0.4, xend = x + 0.6, y = 4.72, yend = 4.72),
      color = style$muted, arrow = arrow, linewidth = 0.5
    ) +
    geom_text(
      data = heads, aes(x, y, label = label),
      color = style$ink, fontface = "bold", size = 4.6,
      family = style$base_family
    ) +
    geom_tile(
      data = cards, aes(x, y),
      width = 0.93, height = 0.78, fill = style$band, color = NA
    ) +
    # The thread of color marks the step where the question is answered with
    # the model.
    geom_tile(
      data = cards, aes(x - 0.455, y),
      width = 0.02, height = 0.78,
      fill = ifelse(cards$stage == 3, style$reference, style$treatment)
    ) +
    geom_text(
      data = cards, aes(x - 0.42, y + 0.15, label = question),
      hjust = 0, color = style$ink, size = 3.7, family = style$base_family
    ) +
    geom_text(
      data = cards, aes(x - 0.42, y - 0.17, label = functions),
      hjust = 0, color = style$ink, size = 2.9, family = "Menlo"
    ) +
    # What past tests teach becomes the prior and the plan of the next one.
    annotate(
      "segment",
      x = c(4, 4, 1), xend = c(4, 1, 1), y = c(0.55, 0.3, 0.3),
      yend = c(0.3, 0.3, 0.52), color = style$muted, linewidth = 0.5
    ) +
    annotate(
      "segment",
      x = 1, xend = 1, y = 0.42, yend = 0.55, color = style$muted,
      linewidth = 0.5, arrow = arrow
    ) +
    annotate(
      "text",
      x = 2.5, y = 0.12, color = style$muted, size = 3.6,
      label = "as_prior(): past tests teach the next one what to expect",
      family = style$base_family
    ) +
    scale_x_continuous(limits = c(0.5, 4.5), expand = expansion(0)) +
    scale_y_continuous(limits = c(0, 4.95), expand = expansion(0)) +
    theme_void() +
    theme(plot.background = element_rect(fill = "transparent", color = NA))
}

for (mode in c("light", "dark")) {
  ggsave(
    paste0("man/figures/map-", mode, ".png"), draw_map(mode),
    width = 10.4, height = 4.9, dpi = 130, bg = "transparent"
  )
}
