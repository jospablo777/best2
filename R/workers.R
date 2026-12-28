# Work in other processes, and what they say while they work.
#
# rstan starts new R processes for every fit in consoles that can't fork, such
# as those of Positron, RStudio and Windows. Each start takes seconds and prints
# the warnings of R about the packages it loads. Here the processes are
# background sessions of R (callr) that start once, stay for the next fits and
# print nothing: what they say is read and shown as the stage of the fit.
#
# Scripts fork when the system can, which takes milliseconds.

workers <- new.env(parent = emptyenv())
workers$sessions <- list()
workers$owner <- NULL

# A forked copy of this process has another id and must not start more work.
.onLoad <- function(libname, pkgname) {
  workers$owner <- Sys.getpid()
}

.onUnload <- function(libpath) {
  close_sessions()
}

in_worker <- function() {
  workers$owner != Sys.getpid() ||
    nzchar(Sys.getenv("BEST2_WORKER"))
}

# Positron forbids fork() and RStudio advises against it.
can_fork <- function() {
  .Platform$OS.type == "unix" && !interactive()
}

# Processes to use at most. CRAN checks allow two.
available_cores <- function() {
  cores <- parallel::detectCores(logical = FALSE)
  if (is.na(cores) || in_worker()) {
    return(1L)
  }
  if (nzchar(Sys.getenv("_R_CHECK_LIMIT_CORES_"))) {
    cores <- min(cores, 2L)
  }
  as.integer(cores)
}

# Runs f(job) for each job on `cores` processes and returns the results in the
# order of the jobs. `watch` is called several times a second with the number
# of jobs done and their results. An error in a job stops everything, as it
# would here.
run_jobs <- function(jobs, f, cores, watch = function(done, out) NULL) {
  cores <- min(cores, length(jobs))
  if (cores < 2) {
    out <- vector("list", length(jobs))
    for (i in seq_along(jobs)) {
      value <- f(jobs[[i]])
      if (!is.null(value)) out[[i]] <- value
      watch(i, out)
    }
    return(out)
  }
  if (can_fork()) {
    out <- parallel::mclapply(jobs, f,
      mc.cores = cores, mc.preschedule = length(jobs) > 10 * cores,
      mc.set.seed = FALSE
    )
    failed <- Find(function(x) inherits(x, "try-error"), out)
    if (!is.null(failed)) {
      rlang::cnd_signal(attr(failed, "condition"))
    }
    return(out)
  }
  run_in_sessions(jobs, f, cores, watch)
}

run_in_sessions <- function(jobs, f, cores, watch) {
  sessions <- open_sessions(cores, function() watch(0, NULL))
  # What is left after an interruption is closed: it would go on working.
  busy <- rep(NA_integer_, length(sessions))
  on.exit(close_sessions(sessions[!is.na(busy)]), add = TRUE)
  out <- vector("list", length(jobs))
  sent <- done <- 0
  while (done < length(jobs)) {
    for (s in which(is.na(busy))) {
      if (sent == length(jobs)) break
      sent <- sent + 1
      sessions[[s]]$call(
        function(f, job) f(job),
        args = list(f = f, job = jobs[[sent]])
      )
      busy[s] <- sent
    }
    # Waits up to a tenth of a second for the first of them.
    sessions[[which(!is.na(busy))[1]]]$poll_process(100)
    for (s in which(!is.na(busy))) {
      if (sessions[[s]]$poll_process(0) != "ready") next
      answer <- sessions[[s]]$read()
      # Other codes are messages, which a worker keeps to itself.
      if (is.null(answer) || answer$code != 200) {
        if (!sessions[[s]]$is_alive()) {
          best2_abort(
            c(
              "A background process of R stopped.",
              "i" = "Use {.code sampler = best_sampler(cores = 1)} to work in
                     this one."
            ),
            class = "best2_error_worker"
          )
        }
        next
      }
      if (!is.null(answer$error)) {
        rlang::cnd_signal(answer$error$parent %||% answer$error)
      }
      if (!is.null(answer$result)) out[[busy[s]]] <- answer$result
      busy[s] <- NA
      done <- done + 1
    }
    watch(done, out)
  }
  out
}

# The sessions that are alive and as many new ones as are missing. They start
# together, in about the time of one; `wait` is called while they do.
open_sessions <- function(n, wait = function() NULL) {
  ready <- function(s) {
    while (s$poll_process(100) != "ready") wait()
    s$read()
  }
  alive <- Filter(function(s) {
    s$is_alive() && s$get_state() == "idle"
  }, workers$sessions)
  missing <- n - length(alive)
  if (missing > 0) {
    # A package loaded from its source is loaded the same way there.
    source <- if (is_loaded_from_source()) getNamespaceInfo("best2", "path")
    new <- lapply(seq_len(missing), function(i) {
      callr::r_session$new(
        callr::r_session_options(env = c(
          callr::rcmd_safe_env(),
          BEST2_WORKER = "true"
        )),
        wait = FALSE
      )
    })
    for (s in new) {
      ready(s)
      s$call(function(source) {
        if (is.null(source)) {
          loadNamespace("best2")
        } else {
          load <- getExportedValue("pkgload", "load_all")
          load(source, compile = FALSE, quiet = TRUE, helpers = FALSE)
        }
        NULL
      }, args = list(source = source))
    }
    for (s in new) {
      answer <- ready(s)
      if (!is.null(answer$error)) rlang::cnd_signal(answer$error)
    }
    alive <- c(alive, new)
  }
  workers$sessions <- alive
  alive[seq_len(n)]
}

is_loaded_from_source <- function() {
  exists(".__DEVTOOLS__", asNamespace("best2"), inherits = FALSE)
}

close_sessions <- function(sessions = workers$sessions) {
  for (s in sessions) s$close(grace = 0)
  workers$sessions <- Filter(function(s) s$is_alive(), workers$sessions)
  invisible()
}

# Chains -----------------------------------------------------------------------

# rstan is called by name and never imported, because webR has no rstan and an
# import would stop library(best2) there. What needs no sampling works without
# it.
check_rstan <- function(found = requireNamespace("rstan", quietly = TRUE)) {
  if (!found) {
    best2_abort(
      c(
        "Fitting a model needs the package {.pkg rstan}, which this R doesn't
         have.",
        "i" = "webR, the R that runs in a browser, can't install it. Fit in
               another R; what needs no fit works here, such as
               {.fn best_design} and {.fn best_ratio}."
      ),
      class = "best2_error_unsupported"
    )
  }
}

# Runs a Stan model of the package with the settings of `sampler`. `work` is
# about how many values the likelihood visits; `label` says what is fitted.
# Chains that run one by one or together give the same draws, since each one
# takes its random numbers from the seed and its own number.
#
# Divergent steps mean that a part of the posterior may be missing, and shorter
# steps are the remedy. A fit that has them is sampled again with adapt_delta =
# 0.99 before anybody is warned; both runs have the same target, so the second
# one only explores it better.
sample_stan <- function(model, data, sampler, seed, work, label, pars, include,
                        init = "random") {
  check_rstan()
  fit <- sample_once(
    model, data, sampler, seed, work, label, pars, include, init
  )
  diverged <- fit@mode == 0L && rstan::get_num_divergent(fit) > 0
  if (diverged && sampler$adapt_delta < 0.99) {
    sampler$adapt_delta <- 0.99
    fit <- sample_once(
      model, data, sampler, seed, work, paste(label, "with shorter steps"),
      pars, include, init
    )
  }
  fit
}

sample_once <- function(model, data, sampler, seed, work, label, pars, include,
                        init) {
  chain <- list(
    model = model, data = data, iter = sampler$iter, warmup = sampler$warmup,
    seed = seed, adapt_delta = sampler$adapt_delta, pars = pars,
    include = include, init = init
  )
  seconds <- 4e-7 * work * sampler$iter * sampler$chains
  cores <- chain_cores(sampler, seconds)
  # A quick fit in one call, without the cost of four.
  if (cores == 1 && (seconds < 1 || !shows_progress())) {
    return(one_chain(chain, seq_len(sampler$chains)))
  }
  reports <- replicate(sampler$chains, tempfile("best2-chain-"))
  on.exit(unlink(reports), add = TRUE)
  jobs <- lapply(seq_len(sampler$chains), function(k) {
    c(chain, list(id = k, report = reports[k]))
  })
  move <- follow_chains(reports, sampler, label)
  fits <- run_jobs(jobs, run_reported_chain, cores, move)
  rstan::sflist2stanfit(fits)
}

run_reported_chain <- function(job) {
  if (in_worker()) {
    # rstan writes "Iteration: 400 / 2000 [ 20%] (Warmup)" as it goes.
    sink(job$report)
    on.exit(sink())
  }
  one_chain(
    job, job$id,
    refresh = if (in_worker()) max(1, job$iter %/% 40) else 0
  )
}

one_chain <- function(job, id, refresh = 0) {
  withCallingHandlers(
    rstan::sampling(
      stanmodels[[job$model]],
      data = job$data, chains = length(id), chain_id = id[1],
      iter = job$iter, warmup = job$warmup, cores = 1, seed = job$seed,
      init = if (is.list(job$init)) job$init[id] else job$init,
      pars = job$pars, include = job$include,
      control = list(adapt_delta = job$adapt_delta),
      refresh = refresh, show_messages = FALSE, open_progress = FALSE
    ),
    # The diagnostics of the package replace the warnings of rstan: they name
    # the quantity and the fix.
    warning = function(w) rlang::cnd_muffle(w)
  )
}

# Cores for the chains of a fit that takes about `seconds` on one. Forked
# processes cost milliseconds; background sessions are worth it from the second
# on.
chain_cores <- function(sampler, seconds) {
  if (!identical(sampler$cores, "auto")) {
    return(min(sampler$cores, sampler$chains))
  }
  if (seconds < if (can_fork()) 0.3 else 1.5) {
    return(1L)
  }
  min(sampler$chains, available_cores())
}

# A bar for the chains of one fit, with the stage they are at.
follow_chains <- function(reports, sampler, label) {
  chains <- length(reports)
  total <- chains * sampler$iter
  tick <- start_progress(total, label, envir = parent.frame())
  state <- new.env(parent = emptyenv())
  state$seen <- 0
  function(done, out) {
    at <- vapply(reports, chain_step, numeric(1))
    # Chains that work here write no report.
    if (all(at == 0)) at[seq_len(done)] <- sampler$iter
    now <- min(sum(at), total)
    tick(now - state$seen, chain_stage(at, sampler))
    state$seen <- now
  }
}

chain_stage <- function(at, sampler) {
  if (all(at >= sampler$iter)) {
    return("reading the draws")
  }
  if (all(at == 0)) {
    return("starting")
  }
  warm <- sum(at >= sampler$warmup)
  if (warm == 0) {
    return("warming up")
  }
  if (warm < length(at)) {
    return(paste0("warming up, ", warm, " of ", length(at), " ready"))
  }
  over <- sum(at >= sampler$iter)
  paste0("sampling", if (over > 0) {
    paste0(", ", over, " of ", length(at), " done")
  })
}

# The last iteration in the report of a chain.
chain_step <- function(report) {
  if (!file.exists(report)) {
    return(0)
  }
  lines <- grep("Iteration:", readLines(report, warn = FALSE), value = TRUE)
  if (length(lines) == 0) {
    return(0)
  }
  as.numeric(sub(".*Iteration: *([0-9]+) */.*", "\\1", lines[length(lines)]))
}

# Versions ---------------------------------------------------------------------

# What computed a fit. R warns when a package was built under another version of
# it; that belongs here, where it can be looked up, and not in the console.
fit_versions <- function() {
  version <- function(package) as.character(utils::packageVersion(package))
  built <- function(package) {
    text <- utils::packageDescription(package, fields = "Built")
    sub("^R ([^;]+);.*", "\\1", text)
  }
  list(
    best2 = version("best2"), rstan = version("rstan"),
    stan = rstan::stan_version(),
    r = paste(R.version$major, R.version$minor, sep = "."),
    stanheaders = version("StanHeaders"), rstan_built_under_r = built("rstan"),
    stanheaders_built_under_r = built("StanHeaders"),
    platform = R.version$platform
  )
}
