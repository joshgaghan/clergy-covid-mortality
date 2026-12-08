# Changes from `revision-v1` to `revision-v2` (statistical-editor round)

`revision-v2` adds the statistical editor's requested analyses (scripts
13-16 and stat_editor_lib.R) on top of `revision-v1`. No point estimate
changed; every revision-v1 value still reproduces.

1. **Survey-aware intervals.** Every rate and rate-ratio interval that uses
   an ACS denominator now folds in ACS sampling variance: the 80 successive
   difference replication (SDR) weight sets are run through the full
   estimation path (standardization weights recomputed per replicate), the
   log-scale SDR variance is combined with the existing death-count
   interval by MOVER (Zou & Donner 2008), and the 57 new rows carry the
   REVISION_STAT_EDITOR tag while the superseded rows gain a
   `superseded_by` column (13_survey_ci.R). Two intervals that had
   excluded 1 now include it: the COVID-19 rate ratio at ages 25-44
   (1.36; 95% CI, 1.00-1.84) and the all-cause rate ratio for 2020-2021
   (0.91; 95% CI, 0.82-1.01). A delta-method check agrees with MOVER
   within 0.00001 on every rate-ratio limit.

2. **Age-restricted rate ratios.** Standardized rate ratios recomputed at
   ages 25-59 and 25-64 (standard weights renormalized over each range),
   for COVID-19 and all causes, in 2020-2021, 2022-2024, and 2020-2024
   (14_age_restricted.R). The 2020-2021 COVID-19 ratios are larger than
   the 25-74 estimate (2.48 and 2.54 vs 2.05), addressing the
   former-worker (retired-denominator) concern.

3. **Misclassification grid.** eTable 3 replaced by a two-parameter grid:
   p (share of expected COVID-19 deaths contributed by misclassified
   decedents) x k (their COVID-19 PMR), with CI endpoints carried through
   and the required-k-at-the-null column; plus the two-definitions check
   (20% of decedents correspond to p = 0.180-0.183 of expected deaths
   under reference distributions; direct simulation gives 2.14-2.15 vs
   2.18 from the formula at k = 1) (15_misclass.R).

4. **Exhibits.** results/table1_v2.md and results/etable3_v2.md carry the
   revision-2 document labels and the MOVER intervals (16_exhibits_se.R);
   table1_OI.md and the revision-v1 rows are untouched. Figures 1-2 are
   PMR-only and byte-identical to revision-v1.

# Changes from `submission-v1` to the revision

`submission-v1` reproduces the Research Letter as submitted. This branch
reproduces the revised manuscript ("COVID-19 Mortality Among US Clergy,
2020-2024", Original Investigation) and its supplement. Nothing at
`submission-v1` was rewritten; the revision adds scripts 03-12, verify.R,
a package lockfile (renv.lock), three parsed fields, and the rows and
exhibits they produce.

## Corrections to submitted estimates

1. **Cause-restricted benchmarks: strata corrected.** The submitted
   sensitivity estimates excluding external causes (1.95; 95% CI, 1.88-2.02;
   rank 1) and additionally excluding tobacco-related and alcohol-induced
   causes (1.75; 95% CI, 1.69-1.82; rank 2) had been standardized for sex
   and 5-year age only, although the supplement described the benchmark's
   full strata. Recomputed under sex x 5-year age x race and ethnicity (the
   strata of every other estimate): 1.86 (95% CI, 1.79-1.92; rank 1 of 449)
   and 1.69 (95% CI, 1.63-1.76; rank 1 of 449). For the occupation
   previously ranked first in the most restrictive comparison (graders and
   sorters of agricultural products), its ratio fell from 1.84 (95% CI,
   1.44-2.31) to 1.28 (95% CI, 1.00-1.62), rank 20 of 449, once comparisons
   are made within race and ethnicity - a much smaller excess, not none
   (1.29; 95% CI, 1.01-1.62 in the all-cause benchmark). The submitted rows remain in numbers.csv (letter
   block) and reproduce at `submission-v1`; the corrected rows carry the
   REVISION_STRATA tag. Reported in the response letter.

2. **Within-group race and ethnicity ratios: standardized within group.**
   The within-group ratios in the submission's numbers.csv (letter block:
   Hispanic 1.83; non-Hispanic Black 1.80; non-Hispanic White 2.42; the
   non-Hispanic other value, 1.72, was computed the same way during the
   revision) are crude within-group share ratios: no sex or age
   stratification, which clergy's older age structure inflates. They stand
   behind the Research Letter's statement that the elevation was present
   within every racial and ethnic group; the Research Letter itself printed
   no values. The revision reports each
   group's ratio as the race-specific component of the pooled benchmark
   (sex x 5-year age within the group, the group's own reference
   composition): Hispanic 1.68 (1.55-1.82); non-Hispanic Black 1.73
   (1.59-1.87); non-Hispanic White 2.25 (2.14-2.36); non-Hispanic other
   1.56 (1.34-1.81). The four expected counts, plus the stratum of unknown
   race or ethnicity, sum to the pooled benchmark's expected count, and the
   components pool to exactly the published 1.94; verify.R enforces this
   identity for Figure 2B. Every interval continues to exclude 1,
   non-Hispanic White remains the largest, and no conclusion changes. The
   crude rows remain in the letter block of numbers.csv and reproduce at
   `submission-v1`. Reported in the response letter.

## Additions

- **Parse (01_data.R, layouts/)**: three NVSS fields (education_2003,
  education_flag, ind_code4) and the ACS SCHL variable, for the education
  calibration (eMethods 8) and the industry analysis (eMethods 12). The
  2020 NCHS control-total canary is unchanged and still passes.
- **03_coverage.R**: blank-occupation shares on both bases; the analytic
  population; the within-2021 period floors; the clergy workforce share in
  the 2020 nonreporting jurisdictions (eMethods 1).
- **04_benchmarks.R**: the corrected cause-restricted benchmarks; the
  2022-2024 benchmark and its restrictions; the within-group components
  (eMethods 5; eTable 2's strict-benchmark columns).
- **05_rank_bootstrap.R**: the rank bootstrap, CI-overlap set, and lowest
  drawn ranks (eMethods 6; seed 20261106).
- **06_misclassification.R**: the mixture bound, its inversion, and the
  direct simulation (eMethods 7; eTable 3).
- **07_education.R**: the education calibration - attenuation log odds
  ratios, the age-band table, the eFigure, and the two disclosed earlier
  specifications (the superseded linear fit's rows carry SUPERSEDED_EDU;
  the abandoned logit fit is printed, not stored) (eMethods 8).
- **08_age_retirement.R**: the 25-84 extension, the age-window benchmarks
  with their bootstraps, and the late-retirement index (eMethods 9;
  eTable 2).
- **09_rates.R**: year-specific COVID-19 rate ratios; the same-period
  all-cause rate ratio and the denominator bound (eMethods 11); period and
  per-year non-COVID rate ratios; the 25-44 rate ratio; COVID-anywhere
  rates and both conditional obesity mention ratios (eMethods 13).
- **10_exhibits.R**: Table 1 (Original Investigation version; counts are
  the race-known deaths entering the rates) and eTables 1-3, every cell
  guarded.
- **11_figures.R**: the revised Figure 1 (color key, no in-panel text) and
  Figure 2 (four-benchmark strips; clergy-only forest with the stratified
  race components).
- **12_coauthor.R** (added 2026-11-16): the coauthor's pre-submission
  checks - the sex-and-5-year-age-only benchmarks (reproducing the
  submitted 1.95 and 1.75 and recording clergy's rank among occupations
  with >=100 COVID-19 deaths), the graders-and-sorters full-strata ratios,
  the butcher-occupation and animal-slaughtering-industry ratios under
  both cause restrictions with death-composition shares, community and
  social services men 25-64 in 2021, the within-2021 period-by-age splits,
  and the 2021-only region composition ratio (REVISION_COAUTHOR rows;
  full-precision memo in results/coauthor_checks_memo.md). The same script
  restored the eMethods 12 industry row (REVISION_IND) that the first port
  of the branch had omitted. These checks are archival; they are not
  reported in the manuscript or supplement.
- **renv.lock** (added 2026-11-18): the package lockfile for the versions
  the acceptance runs used; the README's package pins match it.
- **verify.R**: recomputes everything and fails beyond 1e-8 against the
  committed numbers.csv; enforces the Figure 2 same-strata checks.
- **decisions.md**: the archival pipeline's dated decision log for the
  revision, copied in (includes the pre-registered stop rule for the
  age-window benchmarks, the education-check sequence, and the 2022-2024
  PMR decision).
- **02_analysis.R**: one compatibility change only - its Section 13
  verification now filters numbers.csv to the letter block (empty context),
  since the file also carries the revision rows.

## numbers.csv

The letter block (108 rows, empty context) is unchanged and still verified
row-by-row by 02_analysis.R. The revision rows carry context tags
(REVISION_C2, REVISION_C3, REVISION_STRATA, REVISION_EDU, SUPERSEDED_EDU,
REVISION_RANK, REVISION_RACE4, REVISION_AGECAP, REVISION_POP,
REVISION_RETIRE, REVISION_AUDIT, REVISION_COAUTHOR, REVISION_IND) naming
the analysis family; verify.R checks all of them.
