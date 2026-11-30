#!/usr/bin/env Rscript
# 13_survey_ci.R -- statistical-editor round, Job 1: ACS sampling uncertainty
# in every rate and rate-ratio interval, via the 80 replicate weights
# (successive difference replication) combined with the existing death-count
# intervals by MOVER (Zou & Donner 2008). Point estimates are untouched and
# guarded; every current interval is reproduced at full precision before the
# survey variance is added. Appends REVISION_STAT_EDITOR rows (one per
# estimate, same point, new interval), marks the superseded rows, and writes
# results/stat_editor_job1.csv (+ .md). Run after 02-12.
#
# # DECISIONS (dated)
# 2026-11-30  Scope: every ACS-denominator rate and rate ratio printed in the
#             manuscript, Table 1, or the supplement, located from the final
#             number-audit maps, plus the remaining HARM_MAP ratios that are
#             in numbers.csv but not printed (computed for completeness and
#             marked "not printed"). PMRs have no ACS denominator and are
#             out of scope.
# 2026-11-30  New rows keep each old row's point estimate (guarded at the
#             stored rounding) and carry the MOVER interval; the old rows
#             keep their death-only intervals and gain superseded_by = the
#             new row's name, per the memo. numbers.csv gains the
#             superseded_by column (NA elsewhere); no existing value, lower,
#             upper, n, note, or context field is altered.

source("stat_editor_lib.R")
H <- rev_harm(); dp <- H$dp
hp <- rev_harm_rep()

num0 <- readr::read_csv("numbers.csv", show_col_types = FALSE)
stored <- function(nm) {
  r <- num0[num0$name == nm, ]
  if (nrow(r) != 1) stop_hard("row %s not found", nm)
  r
}

## ---- task registry --------------------------------------------------------
tasks <- list()
tkey <- function(fun, grp, measure, years, extra) {
  paste(fun, grp, measure,
        if (is.null(years)) "all" else paste(range(years), collapse = "_"),
        extra, sep = "|")
}
add_task <- function(fun, grp, measure, years = NULL, age10 = NULL,
                     bands = NULL, age5set = NULL) {
  extra <- if (!is.null(age10)) age10 else if (!is.null(bands))
    paste(bands, collapse = "+") else if (!is.null(age5set))
    sprintf("a5x%d", length(age5set)) else ""
  k <- tkey(fun, grp, measure, years, extra)
  if (is.null(tasks[[k]]))
    tasks[[k]] <<- list(fun = fun, grp = grp, measure = measure, years = years,
                        age10 = age10, bands = bands, age5set = age5set)
  k
}

## ---- estimate spec --------------------------------------------------------
# each: new row name, type, clergy/other task keys, old row name(s), where printed
EST <- list(); add_est <- function(...) EST[[length(EST) + 1L]] <<- list(...)

harm_specs <- list(
  rr_allcause          = "Table 1 'All causes'; Results; eMethods 4",
  rr_drug              = "Table 1 'Drug poisoning'",
  rr_alcohol           = "Table 1 'Alcohol-induced causes'",
  rr_suicide           = "Table 1 'Suicide'",
  rr_diabetes_underlying   = "not printed in the revision documents (numbers.csv)",
  rr_obesity_anywhere      = "not printed in the revision documents (numbers.csv)",
  rr_covid_underlying  = "Abstract; Results; Table 1 'COVID-19, 2020-2024'",
  rr_covid_2020_2021   = "Abstract; Results; Table 1 'COVID-19, 2020-2021'",
  rr_covid_2022_2024   = "Results; Table 1 'COVID-19, 2022-2024'",
  rr_covid_age_45_54   = "Results; Table 1 'COVID-19, ages 45-54 y'",
  rr_covid_age_55_64   = "Results; Table 1 'COVID-19, ages 55-64 y'",
  rr_covid_age_65_74   = "Results; Table 1 'COVID-19, ages 65-74 y'",
  rr_obesity_covid_cert    = "Results; Table 1; eMethods 13",
  rr_diabetes_covid_cert   = "not printed in the revision documents (numbers.csv)",
  rr_obesity_noncovid_cert = "Results; Discussion; Table 1; eMethods 13",
  rr_diabetes_noncovid_cert = "not printed in the revision documents (numbers.csv)",
  rr_covid_anywhere    = "eMethods 13"
)
for (nm in names(harm_specs)) {
  sp <- HARM_MAP[[nm]]
  a <- add_task("harm", "clergy", sp$measure, sp$years, sp$age10)
  b <- add_task("harm", "other_employed", sp$measure, sp$years, sp$age10)
  old <- if (nm == "rr_covid_anywhere") "revision_audit_rr_covid_anywhere_harm"
         else paste0(nm, "_harm")
  add_est(id = paste0("se_", sub("^revision_audit_", "", old)), type = "rr",
          a = a, b = b, old = old, loc = harm_specs[[nm]])
}

# Table 1 rate cells (13 rows x clergy, other) + the eMethods 13
# COVID-anywhere rates. Old rate rows exist for nine of the thirteen.
t1_rates <- c("rr_allcause", "rr_drug", "rr_alcohol", "rr_suicide",
              "rr_covid_underlying", "rr_covid_2020_2021", "rr_covid_2022_2024",
              "rr_covid_age_45_54", "rr_covid_age_55_64", "rr_covid_age_65_74",
              "rr_obesity_covid_cert", "rr_obesity_noncovid_cert",
              "rr_covid_anywhere")
has_old_rate <- c("rr_allcause", "rr_drug", "rr_alcohol", "rr_suicide",
                  "rr_covid_underlying", "rr_covid_2020_2021",
                  "rr_covid_2022_2024", "rr_obesity_covid_cert",
                  "rr_obesity_noncovid_cert")
for (nm in t1_rates) {
  sp <- HARM_MAP[[nm]]; base <- sub("^rr_", "", nm)
  for (g in c("clergy", "other")) {
    gg <- if (g == "clergy") "clergy" else "other_employed"
    tk <- add_task("harm", gg, sp$measure, sp$years, sp$age10)
    old <- if (nm %in% has_old_rate) sprintf("rate_%s_%s_harm", g, base)
           else if (nm == "rr_covid_anywhere")
             sprintf("revision_audit_rate_%s_covid_anywhere_harm", g)
           else NA_character_
    add_est(id = sprintf("se_rate_%s_%s_harm", g, base), type = "rate",
            a = tk, b = NA, old = old,
            loc = if (nm == "rr_covid_anywhere") "eMethods 13" else
              sprintf("Table 1 rate cell (%s, %s)", g, base))
  }
}

# 25-44 band ratio and its two Table 1 rate cells
a <- add_task("bands", "clergy", "covid19", bands = c("25-34", "35-44"))
b <- add_task("bands", "other_employed", "covid19", bands = c("25-34", "35-44"))
add_est(id = "se_rr_covid_age_25_44", type = "rr", a = a, b = b,
        old = "revision_pop_rr_covid_age_25_44",
        loc = "Results (1.36; 95% CI, 1.01-1.83); Table 1 'COVID-19, ages 25-44 y'")
add_est(id = "se_rate_clergy_covid_age_25_44", type = "rate", a = a, b = NA,
        old = NA_character_, loc = "Table 1 rate cell (clergy, ages 25-44)")
add_est(id = "se_rate_other_covid_age_25_44", type = "rate", a = b, b = NA,
        old = NA_character_, loc = "Table 1 rate cell (other, ages 25-44)")

# year-specific COVID ratios; period all-cause; per-period/year non-COVID
for (y in c(2020, 2021)) {
  a <- add_task("harm", "clergy", "covid19", y)
  b <- add_task("harm", "other_employed", "covid19", y)
  add_est(id = sprintf("se_rr_covid_%d", y), type = "rr", a = a, b = b,
          old = c(sprintf("rr_covid_%d", y), sprintf("revision_audit_rr_covid_%d", y)),
          loc = sprintf("eMethods 4 (%d)", y))
}
a <- add_task("harm", "clergy", "all_cause", 2020:2021)
b <- add_task("harm", "other_employed", "all_cause", 2020:2021)
add_est(id = "se_rr_allcause_2020_2021", type = "rr", a = a, b = b,
        old = "revision_retire_rr_allcause_2020_2021",
        loc = "Results; eMethods 11 (0.91)")
a <- add_task("harm", "clergy", "all_cause", 2022:2024)
b <- add_task("harm", "other_employed", "all_cause", 2022:2024)
add_est(id = "se_rr_allcause_2022_2024", type = "rr", a = a, b = b,
        old = "revision_audit_rr_allcause_2022_2024",
        loc = "eMethods 5 (0.70)")
for (w in list(list(k = "2020_2021", y = 2020:2021), list(k = "2022_2024", y = 2022:2024),
               list(k = "2020", y = 2020), list(k = "2021", y = 2021),
               list(k = "2022", y = 2022), list(k = "2023", y = 2023),
               list(k = "2024", y = 2024))) {
  a <- add_task("harm", "clergy", "non_covid", w$y)
  b <- add_task("harm", "other_employed", "non_covid", w$y)
  add_est(id = paste0("se_rr_noncovid_", w$k), type = "rr", a = a, b = b,
          old = paste0("revision_audit_rr_noncovid_", w$k),
          loc = "eMethods 11")
}

log_msg("Job 1: %d estimates over %d unique asr tasks x 81 weight sets",
        length(EST), length(tasks))

## ---- replicates -----------------------------------------------------------
rep_out <- run_replicates(tasks, dp, hp)
R <- rep_out$rates; FULL <- rep_out$full

## ---- per-estimate intervals ----------------------------------------------
lines <- list(); rows <- list(); smap <- character(0)
flags_cross <- character(0); flags_disagree <- character(0)
for (e in EST) {
  if (e$type == "rr") {
    a0 <- FULL[[e$a]]; b0 <- FULL[[e$b]]
    est <- a0$rate / b0$rate
    cur <- rate_ratio(a0, b0); curL <- unname(cur[["lower"]]); curU <- unname(cur[["upper"]])
    theta <- log(R[e$a, ] / R[e$b, ])
    v_death <- a0$var / a0$rate^2 + b0$var / b0$rate^2
    n_row <- a0$deaths
  } else {
    a0 <- FULL[[e$a]]
    est <- a0$rate
    cur <- fay_feuer(a0); curL <- unname(cur[["lower"]]); curU <- unname(cur[["upper"]])
    theta <- log(R[e$a, ])
    v_death <- a0$var / a0$rate^2
    n_row <- a0$deaths
  }
  v_acs <- v_sdr(theta)
  mv <- mover(est, curL, curU, v_acs)
  dl <- delta_ci(est, v_death, v_acs)
  # guards: the point estimate and the current interval must reproduce every
  # stored row this estimate supersedes, at each row's stored rounding
  olds <- e$old[!is.na(e$old)]
  for (o in olds) {
    s <- stored(o)
    guard_stored(paste0(o, " value"), est, s$value)
    if (is.finite(s$lower)) guard_stored(paste0(o, " lower"), curL, s$lower)
    if (is.finite(s$upper)) guard_stored(paste0(o, " upper"), curU, s$upper)
  }
  if (e$type == "rr") {
    dis <- max(abs(c(mv[["lower"]] - dl[["lower"]], mv[["upper"]] - dl[["upper"]])))
    if (dis > 0.01) flags_disagree <- c(flags_disagree,
      sprintf("%s: MOVER (%.4f-%.4f) vs delta (%.4f-%.4f), max gap %.4f",
              e$id, mv[["lower"]], mv[["upper"]], dl[["lower"]], dl[["upper"]], dis))
    old_excl <- curL > 1 || curU < 1
    new_excl <- mv[["lower"]] > 1 || mv[["upper"]] < 1
    if (old_excl != new_excl) flags_cross <- c(flags_cross,
      sprintf("%s: old %.4f-%.4f %s 1; new %.4f-%.4f %s 1 (point %.4f)",
              e$id, curL, curU, if (old_excl) "excludes" else "includes",
              mv[["lower"]], mv[["upper"]], if (new_excl) "excludes" else "includes", est))
  }
  dgt <- if (e$type == "rr") 4 else 2
  rows[[length(rows) + 1L]] <- R6(e$id, round(est, dgt),
    round(unname(mv[["lower"]]), dgt), round(unname(mv[["upper"]]), dgt), n_row,
    sprintf("%s with ACS replicate-weight (SDR) uncertainty folded in by MOVER; v_acs share of log-scale variance %.3f; supersedes %s; printed: %s",
            if (e$type == "rr") "rate ratio" else "rate per 100,000",
            v_acs / (v_death + v_acs),
            if (length(olds)) paste(olds, collapse = "+") else "none (new cell)",
            e$loc),
    "REVISION_STAT_EDITOR")
  for (o in olds) smap[o] <- e$id
  lines[[length(lines) + 1L]] <- tibble::tibble(
    id = e$id, type = e$type, point = est,
    old_lower = curL, old_upper = curU,
    new_lower = unname(mv[["lower"]]), new_upper = unname(mv[["upper"]]),
    delta_lower = unname(dl[["lower"]]), delta_upper = unname(dl[["upper"]]),
    v_acs = v_acs, v_acs_share = v_acs / (v_death + v_acs),
    deaths = n_row, supersedes = paste(olds, collapse = "+"), printed_in = e$loc)
}
tab <- bind_rows(lines)
readr::write_csv(tab, "results/stat_editor_job1.csv")

## ---- report + stop rule ---------------------------------------------------
cat("\n== Job 1 flag list: intervals that changed sides of 1 ==\n")
if (length(flags_cross)) writeLines(flags_cross) else cat("none\n")
if (length(flags_disagree)) {
  writeLines(c("== MOVER vs delta-method disagreement > 0.01 ==", flags_disagree))
  stop_hard("stop rule: MOVER and delta-method intervals disagree by more than 0.01 on a rate ratio")
}

append_numbers(bind_rows(rows))
mark_superseded(smap)

md <- c("# Job 1: survey uncertainty in rate and rate-ratio intervals", "",
  sprintf("%d estimates; v_acs by SDR over the 80 ACS replicate weights;", nrow(tab)),
  "intervals combined by MOVER (new = old exactly when v_acs = 0).", "",
  "| estimate | point | old CI | new CI (MOVER) | delta CI | v_acs share |",
  "|---|---|---|---|---|---|",
  sprintf("| %s | %.4f | %.4f-%.4f | %.4f-%.4f | %.4f-%.4f | %.3f |",
          tab$id, tab$point, tab$old_lower, tab$old_upper,
          tab$new_lower, tab$new_upper, tab$delta_lower, tab$delta_upper,
          tab$v_acs_share))
writeLines(md, "results/stat_editor_job1.md")
log_msg("wrote results/stat_editor_job1.csv/.md")
