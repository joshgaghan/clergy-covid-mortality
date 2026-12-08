#!/usr/bin/env Rscript
# 15_misclass.R -- statistical-editor round, Job 3 (comments 4 and 5): the
# two-parameter misclassification sensitivity analysis. Let p be the share of
# EXPECTED COVID-19 deaths contributed by misclassified decedents and k their
# COVID-19 PMR; the observed clergy mixture gives
#   PMR_obs = (1-p) PMR_true + p k   =>   PMR_true = (PMR_obs - p k)/(1 - p).
# Part 1 computes the grid over p x k (CI endpoints carried through), keeping
# the required-k-at-the-null column; it replaces eTable 3 (etable3_v2).
# Part 2 quantifies the gap between p as an expected-death share and p as a
# decedent share: 20% of clergy decedents misclassified, with the stratum
# distribution of (A) recorded clergy decedents, (B) all coded decedents,
# (C) community-and-social-services decedents other than clergy; for each,
# the expected-scale p and the implied true-clergy PMR at k = 1 from a
# direct simulation through the full estimation procedure (as 06's check).
# Appends REVISION_STAT_EDITOR rows; writes results/stat_editor_job3.md.
# Run after 02.
#
# # DECISIONS (dated)
# 2026-11-30  k = 1.58 is the highest pooled-benchmark PMR of any other
#             occupation (occ 8730, 1.5811); guarded below.
# 2026-11-30  In the reverse simulations the misclassified decedents are
#             removed from the clergy cells only; they are not returned to
#             their (unknown) true occupations, so the reference pool keeps
#             them, exactly as the forward simulation of 06 left displacement
#             out. The reference is >200x the clergy group, so the
#             displacement term is far below the 0.01 tolerance used there.

source("stat_editor_lib.R")

pub <- read_benchmark()
cl <- pub[pub$occ == CLERGY, ]
k_max <- max(pub$pmr[pub$occ != CLERGY])
if (abs(round(k_max, 2) - 1.58) > 1e-9)
  stop_hard("memo premise: highest other-occupation PMR is %.4f, not 1.58", k_max)

## ---- part 1: the p x k grid ----------------------------------------------
PS <- c(0.05, 0.10, 0.20, 0.30, 0.50)
KS <- c(0.75, 1.00, 1.25, 1.50, k_max)
grid <- expand.grid(p = PS, k = KS) |> as_tibble() |>
  mutate(pmr_true = (cl$pmr - p * k) / (1 - p),
         lo_true  = (cl$lo  - p * k) / (1 - p),
         hi_true  = (cl$hi  - p * k) / (1 - p),
         k_label = ifelse(abs(k - k_max) < 1e-9, "1.58 (max observed)", sprintf("%.2f", k)))
required_k <- tibble::tibble(p = PS, required_k = (cl$pmr - (1 - PS)) / PS)
readr::write_csv(grid, "results/stat_editor_job3_grid.csv")

rows <- list()
for (i in seq_len(nrow(grid))) {
  g <- grid[i, ]
  rows[[length(rows) + 1L]] <- R6(
    sprintf("se_misclass_p%02.0f_k%03.0f", 100 * g$p, 100 * g$k),
    round(g$pmr_true, 4), round(g$lo_true, 4), round(g$hi_true, 4),
    note = sprintf("implied true-clergy PMR at misclassified expected-death share p = %.2f and misclassified-decedent PMR k = %s (eTable 3 grid)",
                   g$p, g$k_label),
    context = "REVISION_STAT_EDITOR")
}

# eTable 3, version 2
cell <- function(p, k) {
  g <- grid[abs(grid$p - p) < 1e-9 & abs(grid$k - k) < 1e-9, ]
  sprintf("%.2f (%.2f-%.2f)", g$pmr_true, g$lo_true, g$hi_true)
}
et3 <- c("# eTable 3 (replacement): implied COVID-19 PMR among true clergy",
  "", sprintf("Observed clergy PMR %.2f (95%% CI, %.2f-%.2f). p = share of expected COVID-19 deaths contributed by misclassified decedents; k = their COVID-19 PMR. Implied true-clergy PMR = (observed - p x k) / (1 - p); CI endpoints carried through. k = 1.58 is the highest PMR of any other occupation.",
          cl$pmr, cl$lo, cl$hi), "",
  "| p | k = 0.75 | k = 1.00 | k = 1.25 | k = 1.50 | k = 1.58 (max observed) | k needed for true clergy at the null |",
  "|---|---|---|---|---|---|---|",
  vapply(PS, function(p) sprintf("| %.2f | %s | %s | %s | %s | %s | %.1f |",
    p, cell(p, 0.75), cell(p, 1.00), cell(p, 1.25), cell(p, 1.50),
    cell(p, k_max), required_k$required_k[abs(required_k$p - p) < 1e-9]), ""))
writeLines(et3, "results/etable3_v2.md")

## ---- part 2: decedent-share vs expected-share p ---------------------------
deaths <- rev_pmr_deaths()
strata <- c("sex", "age5", "raceeth")
agg <- deaths |> group_by(across(all_of(c("occ", "lab", strata)))) |>
  summarise(.num = sum(covid_underlying), .den = n(), .groups = "drop")
ref <- agg |> group_by(across(all_of(strata))) |>
  summarise(.p = sum(.num) / sum(.den), .groups = "drop")
cl_tab <- agg[agg$occ == CLERGY, ] |> left_join(ref, by = strata)
N <- sum(cl_tab$.den)
exp_obs <- sum(cl_tab$.den * cl_tab$.p)     # expected COVID deaths, observed clergy

# the three stratum distributions for the 20% misclassified
dist_of <- function(tab) {
  d <- tab |> group_by(across(all_of(strata))) |>
    summarise(n = sum(.den), .groups = "drop") |>
    mutate(f = n / sum(n)) |> left_join(ref, by = strata)
  d
}
css_occs <- unique(deaths$occ[assign_group(deaths$occ) == "community_social_services"])
cases <- list(
  A = dist_of(cl_tab),
  B = dist_of(agg),
  C = dist_of(agg[agg$occ %in% setdiff(css_occs, CLERGY), ]))

sim_lines <- list()
for (cs in names(cases)) {
  d <- cases[[cs]]
  M <- 0.2 * N                               # misclassified decedents
  m_s <- M * d$f                             # by stratum
  p_exp <- sum(m_s * d$.p) / exp_obs         # p on the expected scale
  # direct simulation at k = 1: remove them (with reference COVID
  # proportions) from the clergy cells and re-run the full estimation
  sim <- cl_tab |> select(all_of(c("occ", "lab", strata)), .num, .den) |>
    full_join(d |> select(all_of(strata), f, .p), by = strata) |>
    mutate(occ = CLERGY, lab = cl_tab$lab[1],
           .num = coalesce(.num, 0), .den = coalesce(.den, 0),
           m = M * coalesce(f, 0),
           num_true = .num - m * .p, den_true = .den - m)
  neg_mass <- sum(pmin(sim$den_true, 0)) / M   # share of misclassified that cannot fit
  sim <- sim |> mutate(num_true = pmax(num_true, 0), den_true = pmax(den_true, 0))
  agg_true <- bind_rows(
    agg[agg$occ != CLERGY, ],
    sim |> transmute(occ, lab, sex, age5, raceeth, .num = num_true, .den = den_true))
  pmr_t <- pmr_core(agg_true, strata, min_den = 100, min_obs = SUPPRESS_UNDER)
  sim_pmr <- pmr_t$pmr[pmr_t$occ == CLERGY]
  formula_pmr <- (cl$pmr - p_exp * 1) / (1 - p_exp)
  sim_lines[[cs]] <- tibble::tibble(
    case = cs, p_decedent = 0.2, p_expected = p_exp,
    formula_pmr_true_k1 = formula_pmr, sim_pmr_true_k1 = sim_pmr,
    diff = sim_pmr - formula_pmr, infeasible_mass = -neg_mass)
  rows[[length(rows) + 1L]] <- R6(sprintf("se_misclass_p_expected_case%s", cs),
    round(p_exp, 4),
    note = sprintf("expected-death-scale p when 20%% of clergy decedents are misclassified with the stratum distribution of case %s (A recorded clergy; B all coded decedents; C community and social services excl. clergy)", cs),
    context = "REVISION_STAT_EDITOR")
  rows[[length(rows) + 1L]] <- R6(sprintf("se_misclass_sim_pmr_true_k1_case%s", cs),
    round(sim_pmr, 4),
    note = sprintf("implied true-clergy PMR at k = 1, case %s, from the direct simulation through the full estimation procedure", cs),
    context = "REVISION_STAT_EDITOR")
  log_msg("case %s: p_decedent 0.20 -> p_expected %.4f; PMR_true(k=1) formula %.4f, simulation %.4f (diff %+.4f; infeasible mass %.4f)",
          cs, p_exp, formula_pmr, sim_pmr, sim_pmr - formula_pmr, -neg_mass)
}
sims <- bind_rows(sim_lines)
readr::write_csv(sims, "results/stat_editor_job3_cases.csv")

append_numbers(bind_rows(rows))

md <- c("# Job 3: misclassification sensitivity (comments 4 and 5)", "",
  "## Grid (see results/etable3_v2.md for the exhibit)", "",
  readLines("results/etable3_v2.md")[-(1:2)], "",
  "## The two definitions of p (20% of clergy decedents misclassified)", "",
  "| case | stratum distribution of the misclassified | p, decedent scale | p, expected scale | PMR_true at k=1 (formula) | PMR_true at k=1 (simulation) |",
  "|---|---|---|---|---|---|",
  sprintf("| %s | %s | 0.20 | %.4f | %.4f | %.4f |",
          sims$case,
          c("recorded clergy decedents", "all coded decedents",
            "community and social services excl. clergy"),
          sims$p_expected, sims$formula_pmr_true_k1, sims$sim_pmr_true_k1), "",
  "Reading: 'p = 1 in 5 decedents' equals p = 0.20 on the expected-death scale",
  "exactly when the misclassified decedents are distributed across the",
  "sex x age x race/ethnicity strata like recorded clergy decedents (case A).",
  sprintf("If they are distributed like all coded decedents (case B), 20%% of decedents contribute p = %.3f of expected COVID-19 deaths, and the implied true-clergy PMR at k = 1 is %.2f instead of %.2f.",
          sims$p_expected[sims$case == "B"],
          sims$sim_pmr_true_k1[sims$case == "B"],
          sims$sim_pmr_true_k1[sims$case == "A"]),
  sprintf("Under the community-and-social-services distribution (case C) the same 20%% contribute p = %.3f and imply %.2f.",
          sims$p_expected[sims$case == "C"],
          sims$sim_pmr_true_k1[sims$case == "C"]))
writeLines(md, "results/stat_editor_job3.md")
log_msg("wrote results/stat_editor_job3.md, _grid.csv, _cases.csv, etable3_v2.md")
