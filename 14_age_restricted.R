#!/usr/bin/env Rscript
# 14_age_restricted.R -- statistical-editor round, Job 2: COVID-19 and
# all-cause standardized rates and rate ratios, clergy vs all other coded
# occupations, restricted to ages 25-59 and 25-64, for 2020-2021, 2022-2024,
# and 2020-2024. Same strata and standardization as the main analysis
# (sex x 5-y age x race/ethnicity; 2000 US standard age weights renormalized
# over the restricted range by the machinery's renormalize-over-cells-present
# step). Intervals by the Job 1 method (death-count interval + ACS replicate
# variance via MOVER). Also reports clergy deaths and person-years in each
# restricted range, beside the existing 25-59 / 25-64 PMRs. Appends
# REVISION_STAT_EDITOR rows; writes results/stat_editor_job2.csv (+ .md).
# Run after 13 (shares its replicate panel cache).

source("stat_editor_lib.R")
H <- rev_harm(); dp <- H$dp; pp <- H$pp
hp <- rev_harm_rep()

RANGES <- list(`25-59` = AGE5_25_59, `25-64` = AGE5_25_64)
PERIODS <- list(`2020-2021` = 2020:2021, `2022-2024` = 2022:2024,
                `2020-2024` = 2020:2024)
MEAS <- c(covid = "covid19", allcause = "all_cause")

tasks <- list()
for (rg in names(RANGES)) for (pd in names(PERIODS)) for (m in names(MEAS))
  for (g in c("clergy", "other_employed"))
    tasks[[paste(rg, pd, m, g, sep = "|")]] <-
      list(fun = "age5", grp = g, measure = MEAS[[m]], years = PERIODS[[pd]],
           age5set = RANGES[[rg]])
rep_out <- run_replicates(tasks, dp, hp)
R <- rep_out$rates; FULL <- rep_out$full

rows <- list(); lines <- list()
for (rg in names(RANGES)) for (pd in names(PERIODS)) for (m in names(MEAS)) {
  ka <- paste(rg, pd, m, "clergy", sep = "|")
  kb <- paste(rg, pd, m, "other_employed", sep = "|")
  a0 <- FULL[[ka]]; b0 <- FULL[[kb]]
  est <- a0$rate / b0$rate
  cur <- rate_ratio(a0, b0)
  theta <- log(R[ka, ] / R[kb, ])
  v_acs <- v_sdr(theta)
  mv <- mover(est, unname(cur[["lower"]]), unname(cur[["upper"]]), v_acs)
  v_death <- a0$var / a0$rate^2 + b0$var / b0$rate^2
  dl <- delta_ci(est, v_death, v_acs)
  py <- sum(pp$pop[pp$grp == "clergy" & pp$year %in% PERIODS[[pd]] &
                     pp$age5 %in% RANGES[[rg]]])
  tag <- sprintf("se_rr_%s_age%s_%s", m, gsub("-", "_", rg), gsub("-", "_", pd))
  rows[[length(rows) + 1L]] <- R6(tag, round(est, 4),
    round(unname(mv[["lower"]]), 4), round(unname(mv[["upper"]]), 4), a0$deaths,
    sprintf("%s rate ratio, ages %s, %s, harmonized standardization with age weights renormalized over the range; MOVER interval incl. ACS replicate variance (v_acs share %.3f); clergy deaths in n, clergy person-years %.0f",
            if (m == "covid") "COVID-19" else "all-cause", rg, pd,
            v_acs / (v_death + v_acs), py),
    "REVISION_STAT_EDITOR")
  lines[[length(lines) + 1L]] <- tibble::tibble(
    range = rg, period = pd, measure = m, rr = est,
    death_lower = unname(cur[["lower"]]), death_upper = unname(cur[["upper"]]),
    new_lower = unname(mv[["lower"]]), new_upper = unname(mv[["upper"]]),
    delta_lower = unname(dl[["lower"]]), delta_upper = unname(dl[["upper"]]),
    v_acs_share = v_acs / (v_death + v_acs),
    clergy_deaths = a0$deaths, clergy_py = py,
    clergy_rate = a0$rate, other_rate = b0$rate)
  log_msg("%s %s %s: RR %.4f (%.4f-%.4f death-only; %.4f-%.4f with ACS); clergy %d deaths, %.0f py",
          rg, pd, m, est, cur[["lower"]], cur[["upper"]],
          mv[["lower"]], mv[["upper"]], a0$deaths, py)
}
tab <- bind_rows(lines)
readr::write_csv(tab, "results/stat_editor_job2.csv")
append_numbers(bind_rows(rows))

# the existing PMRs at the same restricted ages, for the side-by-side
num <- readr::read_csv("numbers.csv", show_col_types = FALSE)
pmr_cmp <- num[num$name %in% c(
  "revision_retire_pmr_clergy_2559_all", "revision_retire_pmr_clergy_2559_exexternal",
  "revision_retire_pmr_clergy_2564_all", "revision_retire_pmr_clergy_2564_exexternal"),
  c("name", "value", "lower", "upper")]
md <- c("# Job 2: rate ratios at ages 25-59 and 25-64", "",
  "| range | period | measure | RR | death-only CI | with ACS (MOVER) | v_acs share | clergy deaths | clergy person-years |",
  "|---|---|---|---|---|---|---|---|---|",
  sprintf("| %s | %s | %s | %.4f | %.4f-%.4f | %.4f-%.4f | %.3f | %d | %s |",
          tab$range, tab$period, tab$measure, tab$rr, tab$death_lower,
          tab$death_upper, tab$new_lower, tab$new_upper, tab$v_acs_share,
          tab$clergy_deaths, format(round(tab$clergy_py), big.mark = ",")),
  "", "## Existing PMRs at the same ages (REVISION_RETIRE, for comparison)", "",
  sprintf("- %s: %.4f (%.4f-%.4f)", pmr_cmp$name, pmr_cmp$value,
          pmr_cmp$lower, pmr_cmp$upper))
writeLines(md, "results/stat_editor_job2.md")
log_msg("wrote results/stat_editor_job2.csv/.md")
