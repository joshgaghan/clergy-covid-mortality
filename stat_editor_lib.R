# stat_editor_lib.R -- shared machinery for the statistical-editor round
# (scripts 13-17). Sources revision_lib.R (and through it the verbatim letter
# machinery of 02_analysis.R), then adds:
#   * a replicate-aware population panel: harm_pop_panel rebuilt carrying the
#     80 ACS replicate weights PWGTP1-80 alongside PWGTP, cell for cell;
#   * successive difference replication (SDR) variance on the log scale,
#     v_acs = (4/80) * sum_r (theta_r - theta_0)^2, the formula eMethods 4
#     already uses for the workforce total;
#   * the MOVER combination of the existing death-count interval with v_acs
#     (Zou & Donner, Stat Med 2008), which reduces exactly to the current
#     interval when v_acs = 0, and the plain delta-method check;
#   * an age5-restricted variant of harm_asr for the ages 25-59 / 25-64
#     sensitivity rates (Job 2), with the standard age weights renormalized
#     over the restricted range by the machinery's existing
#     renormalize-over-cells-present step.
#
# # DECISIONS (dated)
# 2026-11-30  The 2020 denominator is the mean of the 2019 and 2021 ACS
#             (ACS_FOR, unchanged): replicate r of the 2020 denominator is
#             the mean of 2019 replicate r and 2021 replicate r. The years
#             are independent samples, so SDR across the paired replicate
#             means gives the variance of the mean. The 2020 1-year PUMS is
#             not used anywhere in the pipeline because its weights are
#             experimental (the pandemic disrupted ACS collection).
# 2026-11-30  Replicate rates are computed by swapping the panel's pop
#             column for the replicate column and calling the UNCHANGED
#             harm_asr / harm_asr_bands / harm_asr_age5, with the
#             standardization weights recomputed from the replicate panel
#             (harm_weights, unchanged) -- the weights are ACS composition,
#             so they vary by replicate, and computing each log rate ratio
#             directly on a replicate captures the covariance between the
#             two groups' denominators and the shared weights.
# 2026-11-30  The MOVER half-widths use 1.96^2 * v_acs with the literal 1.96
#             of the memo (not qnorm(.975) = 1.959964); the difference is
#             < 1e-4 of a half-width everywhere.

source("revision_lib.R")

REPS <- sprintf("PWGTP%d", 1:80)

# harm_pop_panel, carrying PWGTP and the 80 replicate weights through the
# identical filters and aggregation (mirrors harm_pop_panel line for line;
# the only change is the across() over the 81 weight columns).
harm_pop_panel_rep <- function() {
  banner("stat editor: replicate person-years by group x sex x 5-y age x race/ethnicity")
  parts <- list()
  for (y in YEARS) {
    excl <- non_participating()[[as.character(y)]]
    for (src in ACS_FOR[[as.character(y)]]) {
      a <- read_parquet(PATHS$interim(sprintf("acs_%d.parquet", src)),
        col_select = c("state", "age", "sex", "occ_code4", "ESR",
                       "employed_civilian", "RAC1P", "HISP", "PWGTP",
                       all_of(REPS)))
      a <- a[a$age >= 25 & a$age <= 74, ]
      if (length(excl)) a <- a[!a$state %in% excl, ]
      a$occ_analysis <- harmonise_occ(a$occ_code4, "2018")$analysis
      a <- a[denominator_rule(a, "occp"), ]
      a$grp <- assign_group(a$occ_analysis)
      a <- a[a$grp %in% c("clergy", "other_employed"), ]
      a$age5 <- age5_of(a$age)
      a$age10 <- as.character(band_of(a$age))
      a$raceeth <- acs_race_eth(a$HISP, a$RAC1P)
      parts[[length(parts) + 1L]] <- a |>
        group_by(grp, sex, age5, age10, raceeth) |>
        summarise(across(c("PWGTP", all_of(REPS)), \(x) sum(as.numeric(x))),
                  .groups = "drop") |>
        mutate(year = y, src = src)
      rm(a); gc(verbose = FALSE)
    }
  }
  bind_rows(parts) |>
    group_by(year, grp, sex, age5, age10, raceeth) |>
    summarise(across(c("PWGTP", all_of(REPS)), mean), .groups = "drop") |>
    rename(pop = PWGTP)
}

rev_harm_rep <- local({
  memo <- NULL
  function() {
    if (!is.null(memo)) return(memo)
    hp <- CACHE("harm_pop_panel_rep", harm_pop_panel_rep)
    # guard: the full-sample column must reproduce the shipped panel exactly
    pp <- rev_harm()$pp
    chk <- pp |>
      left_join(hp |> select(year, grp, sex, age5, age10, raceeth, pop_rep = pop),
                by = c("year", "grp", "sex", "age5", "age10", "raceeth"))
    if (any(is.na(chk$pop_rep)) || max(abs(chk$pop - chk$pop_rep)) > 1e-6)
      stop_hard("replicate panel's full-sample column does not reproduce harm_pop_panel")
    memo <<- hp
    memo
  }
})

# panel with the pop column swapped for replicate r (r = 0 is the full sample)
rep_panel <- function(hp, r) {
  if (r == 0L) return(hp |> select(year, grp, sex, age5, age10, raceeth, pop))
  hp |>
    select(year, grp, sex, age5, age10, raceeth, pop = all_of(sprintf("PWGTP%d", r)))
}

# age5-restricted variant of harm_asr (mirrors harm_asr; the subset is a set
# of 5-year labels, "[25,30)" ... "[70,75)"). The standard age weights are
# renormalized over the restricted range by the existing
# wn <- w / sum(w) step, which renormalizes over the cells present.
harm_asr_age5 <- function(deaths, pop, W, grp_name, measure, years = YEARS,
                          age5set) {
  d <- deaths[deaths$grp == grp_name & deaths$year %in% years &
                deaths$age5 %in% age5set, ]
  p <- pop[pop$grp == grp_name & pop$year %in% years & pop$age5 %in% age5set, ]
  dd <- d |> group_by(age5, sex, raceeth) |>
    summarise(deaths = sum(.data[[measure]]), .groups = "drop")
  pp2 <- p |> group_by(age5, sex, raceeth) |>
    summarise(pop = sum(pop), .groups = "drop")
  cells <- pp2 |> left_join(dd, by = c("age5", "sex", "raceeth")) |>
    mutate(deaths = coalesce(deaths, 0)) |>
    inner_join(W, by = c("age5", "sex", "raceeth")) |>
    filter(pop > 0, w > 0)
  wn <- cells$w / sum(cells$w)
  new_asr(rate = sum(wn * cells$deaths / cells$pop) * PER,
          var = sum(wn^2 * cells$deaths / cells$pop^2) * PER^2,
          wmax = max(wn / cells$pop) * PER,
          deaths = as.integer(sum(cells$deaths)), pop = sum(cells$pop))
}

AGE5_25_59 <- c("[25,30)", "[30,35)", "[35,40)", "[40,45)", "[45,50)",
                "[50,55)", "[55,60)")
AGE5_25_64 <- c(AGE5_25_59, "[60,65)")

# SDR variance on the log scale from the replicate values (theta[1] is the
# full-sample value, theta[2..81] the replicates)
v_sdr <- function(theta) {
  stopifnot(length(theta) == 81L, all(is.finite(theta)))
  (4 / 80) * sum((theta[-1] - theta[1])^2)
}

# MOVER combination (Zou & Donner 2008): current limits (lo, hi) around
# point est, all on the natural scale; v_acs on the log scale. Reduces to
# (lo, hi) exactly at v_acs = 0.
mover <- function(est, lo, hi, v_acs) {
  c(lower = exp(log(est) - sqrt((log(est) - log(lo))^2 + 1.96^2 * v_acs)),
    upper = exp(log(est) + sqrt((log(hi) - log(est))^2 + 1.96^2 * v_acs)))
}

# plain delta-method check: normal on the log scale, death variance from the
# standardized-rate formula (asr$var / rate^2 per group), plus v_acs
delta_ci <- function(est, v_death_log, v_acs) {
  half <- 1.96 * sqrt(v_death_log + v_acs)
  c(lower = est * exp(-half), upper = est * exp(half))
}

# Run every asr task against the full-sample panel (r = 0) and all 80
# replicate panels. A task is list(fun = "harm"|"bands"|"age5", grp, measure,
# years, age10 | bands | age5set). Returns list(rates = matrix tasks x 81,
# full = list of full-sample asr objects). The standardization weights are
# recomputed from each replicate panel (they are ACS composition).
run_replicates <- function(tasks, dp, hp) {
  rates <- matrix(NA_real_, nrow = length(tasks), ncol = 81L,
                  dimnames = list(names(tasks), NULL))
  full <- vector("list", length(tasks)); names(full) <- names(tasks)
  for (r in 0:80) {
    ppr <- rep_panel(hp, r)
    Wr <- harm_weights(ppr)
    for (i in seq_along(tasks)) {
      t <- tasks[[i]]
      a <- switch(t$fun,
        harm  = harm_asr(dp, ppr, Wr, t$grp, t$measure,
                         if (is.null(t$years)) YEARS else t$years, t$age10),
        bands = harm_asr_bands(dp, ppr, Wr, t$grp, t$bands, t$measure),
        age5  = harm_asr_age5(dp, ppr, Wr, t$grp, t$measure,
                              if (is.null(t$years)) YEARS else t$years, t$age5set),
        stop("unknown task fun"))
      rates[i, r + 1L] <- a$rate
      if (r == 0L) full[[i]] <- a
    }
    if (r %% 20 == 0) log_msg("  replicate %d/80 done", r)
  }
  list(rates = rates, full = full)
}

# decimals the stored value was rounded to (from its printed representation)
stored_decimals <- function(v) {
  s <- sub("0+$", "", sub(".*\\.", "", format(v, scientific = FALSE, trim = TRUE)))
  if (!grepl("\\.", format(v, scientific = FALSE))) 0L else nchar(s)
}

# guard: a full-precision recomputation must reproduce the stored value at
# the stored rounding (tolerance 0.51 of the last stored digit)
guard_stored <- function(what, full, stored) {
  tol <- 0.51 * 10^(-stored_decimals(stored))
  if (!is.finite(full) || abs(full - stored) > tol)
    stop_hard("POINT ESTIMATE MOVED: %s recomputes to %.6f vs stored %s", what, full, stored)
}

# idempotent superseded_by marking: map is a named character vector,
# old row name -> new row name. Adds the column on first use; never touches
# any other field.
mark_superseded <- function(map) {
  num <- readr::read_csv("numbers.csv", show_col_types = FALSE)
  if (!"superseded_by" %in% names(num)) num$superseded_by <- NA_character_
  miss <- setdiff(names(map), num$name)
  if (length(miss)) stop_hard("mark_superseded: rows not found: %s", paste(miss, collapse = ", "))
  num$superseded_by[match(names(map), num$name)] <- unname(map)
  readr::write_csv(num, "numbers.csv")
  log_msg("marked %d rows superseded_by their REVISION_STAT_EDITOR successors", length(map))
}
