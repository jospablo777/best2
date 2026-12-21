# Console styles. Every print method uses the same meanings: green for a
# result that is good or done, amber for a warning, red for harm, an error or
# an unfavourable result, blue for something the user must confirm, grey for
# details. Colour is never the only carrier: a symbol and a word say the same
# thing, so the output reads the same without colour, as in logs, in
# terminals without colour and for colour-blind readers. cli turns colour off
# where it isn't supported and falls back to ASCII symbols.

amber <- function(x) {
  cli::make_ansi_style("#B35C00")(x)
}

ui_good <- function(x) cli::col_green(x)
ui_bad <- function(x) cli::col_red(x)
ui_warn <- function(x) amber(x)
ui_confirm <- function(x) cli::col_blue(x)
ui_muted <- function(x) cli::col_grey(x)
ui_strong <- function(x) cli::style_bold(x)

# Mark for a status, padded to one width.
ui_status <- function(status) {
  vapply(status, function(s) {
    mark <- switch(s,
      ok = ui_good(paste(cli::symbol$tick, "ok     ")),
      warning = ui_warn(paste("!", "warn   ")),
      confirm = ui_confirm(paste("?", "confirm")),
      skipped = ui_muted(paste("-", "skipped")),
      harm = ui_bad(paste(cli::symbol$cross, "harm   ")),
      s
    )
    mark
  }, character(1), USE.NAMES = FALSE)
}

# Long sentences broken at the width of the console, with the next lines under
# the text of the first.
cat_wrapped <- function(text, indent = 0, exdent = indent) {
  lines <- cli::ansi_strwrap(text,
    width = cli::console_width(), indent = indent, exdent = exdent
  )
  cat(lines, sep = "\n")
}

# Text coloured by whether it favours the treatment, goes against it, or is
# neither (inside the ROPE, undecided).
ui_direction <- function(x, direction) {
  switch(direction,
    favour = ui_good(x),
    against = ui_bad(x),
    neutral = ui_muted(x),
    x
  )
}

# Coloured action of a running experiment.
ui_action <- function(action) {
  label <- action_label(action)
  switch(action,
    ship = ui_good(ui_strong(paste(cli::symbol$tick, label))),
    stop_equivalent = ui_good(paste(cli::symbol$tick, label)),
    stop_harm = ui_bad(ui_strong(paste(cli::symbol$cross, label))),
    stop_srm = ui_bad(ui_strong(paste(cli::symbol$cross, label))),
    stop_undecided = ui_warn(paste("!", label)),
    retry = ui_warn(paste("!", label)),
    continue = ui_confirm(paste(cli::symbol$arrow_right, label)),
    label
  )
}
