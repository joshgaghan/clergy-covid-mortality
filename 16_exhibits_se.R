#!/usr/bin/env Rscript
# 16_exhibits_se.R -- statistical-editor round, Job 5: Table 1 regenerated
# with the survey-aware (MOVER) intervals, keeping the manuscript's row
# labels; written as results/table1_v2.md beside the revision-v1 exhibit
# (results/table1_OI.md, untouched). eTable 3's replacement is written by
# 15_misclass.R (results/etable3_v2.md). eTables 1 and 2 and Figures 1-2
# show PMRs and bootstrap ranks only -- no ACS denominator -- so they are
# unchanged; the figure check below confirms no figure input moved.
# Run after 13-15.

source("stat_editor_lib.R")

j1 <- readr::read_csv("results/stat_editor_job1.csv", show_col_types = FALSE)
g1 <- function(id) { r <- j1[j1$id == id, ]; stopifnot(nrow(r) == 1); r }

ROWS <- tibble::tribble(
  ~base,                   ~label,
  "allcause",              "All causes",
  "drug",                  "Drug poisoning",
  "alcohol",               "Alcohol-induced causes",
  "suicide",               "Suicide",
  "covid_underlying",      "COVID-19, 2020-2024",
  "covid_2020_2021",       "COVID-19, 2020-2021",
  "covid_2022_2024",       "COVID-19, 2022-2024",
  "covid_age_25_44",       "COVID-19, ages 25-44 y",
  "covid_age_45_54",       "COVID-19, ages 45-54 y",
  "covid_age_55_64",       "COVID-19, ages 55-64 y",
  "covid_age_65_74",       "COVID-19, ages 65-74 y",
  "obesity_covid_cert",    "Obesity mentioned, COVID-19 certificates",
  "obesity_noncovid_cert", "Obesity mentioned, other certificates")

lines <- character(0)
for (i in seq_len(nrow(ROWS))) {
  b <- ROWS$base[i]
  sfx <- if (b == "covid_age_25_44") "" else "_harm"
  rc <- g1(sprintf("se_rate_clergy_%s%s", b, sfx))
  ro <- g1(sprintf("se_rate_other_%s%s", b, sfx))
  rr <- g1(sprintf("se_rr_%s%s", b, sfx))
  lines <- c(lines, sprintf("| %s | %d | %.2f (%.2f-%.2f) | %.2f (%.2f-%.2f) | %.2f (%.2f-%.2f) |",
    ROWS$label[i], rc$deaths,
    rc$point, rc$new_lower, rc$new_upper,
    ro$point, ro$new_lower, ro$new_upper,
    rr$point, rr$new_lower, rr$new_upper))
}
md <- c(paste("# Table 1. Standardized Mortality Rates and Rate Ratios Among US Clergy",
    "vs Adults in Other Occupations Aged 25-74 Years, United States, 2020-2024"),
  "",
  "95% CIs by the Fay-Feuer method, widened for sampling variance in the",
  "survey denominators (MOVER combination with ACS replicate-weight SDR",
  "variance); point estimates unchanged from revision-v1.",
  "Counts are the race-known clergy deaths entering the rates.",
  "",
  "| Cause | Clergy deaths, No. | Clergy rate per 100,000 (95% CI) | Other occupations, rate per 100,000 (95% CI) | Rate ratio (95% CI) |",
  "|---|---|---|---|---|",
  lines)
writeLines(md, "results/table1_v2.md")
log_msg("wrote results/table1_v2.md (%d rows)", nrow(ROWS))

# figure check: Figures 1-2 draw PMRs only; confirm their data inputs are
# untouched by this round (figure2_points.csv identical to revision-v1).
chk <- system("git diff --quiet revision-v1 -- results/figure2_points.csv results/pmr_benchmark.csv", ignore.stderr = TRUE)
if (!identical(chk, 0L)) stop_hard("figure inputs differ from revision-v1")
log_msg("figure inputs identical to revision-v1 (PMR-only; figures unchanged)")
