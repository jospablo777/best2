# Progress of long runs. One bar for every function that runs many fits or
# simulations: what it is doing, how far it is, the time left and, where it
# makes sense, the answer so far. It shows only in a live console and only
# after two seconds, so scripts, reports and quick runs stay clean. Turn it off
# with options(best2.progress = FALSE).

# A console where a line can be drawn again, and not a report being knitted.
shows_progress <- function() {
  isTRUE(getOption("best2.progress", TRUE)) && cli::is_dynamic_tty() &&
    !isTRUE(getOption("knitr.in.progress"))
}

# Starts a bar and returns a function that moves it: tick(n, note) adds `n`
# steps and changes the text at the end. The bar goes away when `envir`, the
# function that asked for it, ends.
start_progress <- function(total, label, envir = parent.frame()) {
  quiet <- function(n = 1, note = NULL) invisible()
  if (!shows_progress() || total < 2) {
    return(quiet)
  }
  state <- new.env(parent = emptyenv())
  state$done <- 0
  state$said <- ""
  # What is left of the line after the label, the share, the note and the time.
  width <- max(8, min(24, cli::console_width() - nchar(label) - 46))
  # The text is drawn by cli in `envir`, where these variables are not visible,
  # so the label goes into the format and the rest into `extra`.
  id <- cli::cli_progress_bar(
    total = total, clear = TRUE, .envir = envir,
    extra = list(bar = progress_bar(0, width), note = state$said),
    format = paste0(
      "{cli::col_cyan(cli::pb_spin)} ", gsub("([{}])", "\\1\\1", label),
      " {cli::pb_extra$bar} {cli::pb_percent}",
      "{cli::col_grey(cli::pb_extra$note)}",
      "{cli::col_grey(if (nzchar(cli::pb_eta)) ",
      "paste0(' | ', cli::pb_eta, ' left') else '')}"
    )
  )
  function(n = 1, note = NULL) {
    state$done <- state$done + n
    if (!is.null(note)) state$said <- paste0(" | ", note)
    cli::cli_progress_update(
      inc = n, id = id, .envir = envir,
      extra = list(
        bar = progress_bar(state$done / total, width), note = state$said
      )
    )
    invisible()
  }
}

# A bar of `width` cells that fills by eighths of a cell, or with plain signs
# in terminals without those characters.
progress_bar <- function(share, width = 24) {
  share <- min(max(share, 0), 1)
  if (!cli::is_utf8_output()) {
    full <- round(share * width)
    return(paste0("[", strrep("=", full), strrep(" ", width - full), "]"))
  }
  eighths <- round(share * width * 8)
  full <- eighths %/% 8
  part <- eighths %% 8
  # The left blocks of one to seven eighths.
  tip <- if (part > 0) intToUtf8(0x2590 - part) else ""
  filled <- paste0(strrep("\u2588", full), tip)
  rest <- strrep("\u00b7", width - full - (part > 0))
  paste0(cli::col_blue(filled), cli::col_grey(rest))
}

# A line that stays while one long step runs, such as a fit with many points,
# and goes away when the function that asked for it ends.
say_working <- function(text, envir = parent.frame()) {
  if (shows_progress()) {
    cli::cli_progress_message(
      paste0(
        "{cli::col_cyan(cli::symbol$bullet)} ",
        gsub("([{}])", "\\1\\1", text)
      ),
      .envir = envir
    )
  }
  invisible()
}
