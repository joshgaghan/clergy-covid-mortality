# Statistical-editor round: computational checks (Jobs 1-5)

Branch `stat-editor` from `revision-v1`; context tag REVISION_STAT_EDITOR;
no point estimate moved (every one guarded at its stored rounding); scripts
13_survey_ci.R / 14_age_restricted.R / 15_misclass.R / 16_exhibits_se.R;
full method notes in decisions.md (2026-11-30 entry).

## 1. Flag list (Job 1): intervals that changed sides of 1

Two, out of 29 rate ratios and 28 rates:

- **Ages 25-44 COVID-19 rate ratio 1.36** (the one the memo expected):
  1.0063-1.8263 -> **0.9982-1.8412**. The lower limit falls to 0.9982;
  at two decimals it prints 1.00, and the interval formally includes 1.
- **2020-2021 all-cause rate ratio 0.9111**: 0.8866-0.9362 ->
  **0.8231-1.0085**. ACS variance is 92.8% of its log-scale variance:
  with 11,119 clergy deaths the death-count variance is tiny, so the
  clergy denominator dominates, and the eMethods 11 statement that
  clergy all-cause mortality was significantly below other workers in
  2020-2021 no longer holds at the 0.05 level once denominator
  uncertainty is carried. The 2020-2024 all-cause ratio stays below 1
  (0.766, 0.739-0.794), as do the non-COVID ratios in every period and
  every year except the already-cautioned single-year 2022.

No MOVER vs delta-method disagreement reached 0.01 on any rate ratio
(largest gap 9.9e-06); the stop rule did not trip.

## 2. Job 1 table

One line per estimate: point, death-only CI, survey-aware CI (MOVER),
delta-method CI, ACS share of log-scale variance, and where it is printed.
Full precision in results/stat_editor_job1.csv; rendered in
results/stat_editor_job1.md. Headlines: 1.76 -> 1.65-1.87; 2.05 ->
1.80-2.33; 1.06 -> 0.92-1.22; 2.00 -> 1.77-2.27; 2.11 -> 1.75-2.54;
0.77 -> 0.74-0.79; 0.97 (obesity, other certificates) -> 0.87-1.09;
every conclusion stated on these in the manuscript is unchanged.

## 3. Job 2 table (rate ratios at ages 25-59 and 25-64)

| range | period | measure | RR | death-only CI | with ACS | clergy deaths | clergy person-years |
|---|---|---|---|---|---|---|---|
| 25-59 | 2020-2021 | covid | 2.48 | 2.25-2.72 | 2.16-2.84 | 719 |   628,413 |
| 25-59 | 2020-2021 | allcause | 0.94 | 0.88-1.00 | 0.84-1.05 | 2369 |   628,413 |
| 25-59 | 2022-2024 | covid | 1.06 | 0.74-1.52 | 0.73-1.54 | 78 |   945,062 |
| 25-59 | 2022-2024 | allcause | 0.73 | 0.68-0.79 | 0.65-0.82 | 2160 |   945,062 |
| 25-59 | 2020-2024 | covid | 2.24 | 2.04-2.45 | 2.02-2.48 | 797 | 1,573,475 |
| 25-59 | 2020-2024 | allcause | 0.78 | 0.75-0.81 | 0.74-0.83 | 4529 | 1,573,475 |
| 25-64 | 2020-2021 | covid | 2.54 | 2.36-2.74 | 2.22-2.92 | 1264 |   753,126 |
| 25-64 | 2020-2021 | allcause | 0.97 | 0.93-1.02 | 0.87-1.09 | 4195 |   753,126 |
| 25-64 | 2022-2024 | covid | 1.12 | 0.87-1.44 | 0.86-1.46 | 163 | 1,141,188 |
| 25-64 | 2022-2024 | allcause | 0.75 | 0.71-0.79 | 0.69-0.82 | 3997 | 1,141,188 |
| 25-64 | 2020-2024 | covid | 2.24 | 2.08-2.40 | 2.06-2.43 | 1427 | 1,894,314 |
| 25-64 | 2020-2024 | allcause | 0.81 | 0.78-0.83 | 0.77-0.85 | 8192 | 1,894,314 |

The COVID-19 rate ratios are LARGER at working ages than over the full
25-74 range (2020-2021: 2.48 at 25-59 and 2.54 at 25-64, vs 2.05), and
hold with the ACS-widened intervals; the all-cause ratios stay at or
below 1. The corresponding PMRs at the same ages (REVISION_RETIRE rows:
25-59 all-cause-benchmark 2.22, excluding external causes 1.92; 25-64
2.18 and 1.98, all rank 1) sit beside them in
results/stat_editor_job2.md. The former-worker denominator concern does
not generate the excess; it runs the other way.

## 4. Job 3: the grid and the three cases

The p x k grid with CI endpoints and the required-k column is
results/etable3_v2.md (the eTable 3 replacement; k = 1.58 guarded as the
highest other-occupation benchmark PMR, occupation 8730, 1.5811). At the
heaviest contamination shown (p = 0.50, k = 1.58), the implied
true-clergy PMR is 2.30; at p = 0.20, k = 1.58 it is 2.03. The observed
ratio cannot be explained away: for true clergy to sit at the null, the
misclassified decedents would need k = 19.8 at p = 0.05, 5.7 at p = 0.20,
2.9 at p = 0.50 - far above the observed maximum of 1.58.

The two definitions of p (20% of clergy decedents misclassified):

| case | misclassified distributed like | p, expected scale | implied PMR at k=1 (simulation) |
|---|---|---|---|
| A | recorded clergy decedents | 0.2000 | 2.1756 |
| B | all coded decedents | 0.1803 | 2.1450 |
| C | community and social services excl. clergy | 0.1827 | 2.1362 |

One-sentence reading: p = 1 in 5 DECEDENTS equals p = 0.20 on the
expected-death scale exactly when the misclassified share clergy
decedents' stratum distribution (case A); under the other two
distributions the same 20% of decedents contribute p = 0.180-0.183 of
expected deaths, and the implied true-clergy PMR at k = 1 moves by less
than 0.04 (2.18 -> 2.14). The eMethods 7 wording can therefore keep the
decedent reading with a one-line caveat. Simulations track the formula to
<= 0.014 (results/stat_editor_job3_cases.csv; case C clips 5.7% of the
misclassified mass where clergy cells are thinner than the CSS
distribution implies - noted in decisions.md).

## 5. Job 4: geography

The public-use mortality micro files as held contain NO geographic unit
below the nation (NCHS removed state and county from public-use mortality
microdata; the files carry a residence-status flag only). The 1.00 (95%
CI, 0.99-1.00) ratio was computed at CENSUS REGION, composition-only: ACS
clergy vs other-employed person-year shares across the 4 regions x
region-level COVID-19 death shares (CDC WONDER aggregate extract,
2020-2021), with an SDR CI from the same 80 replicate weights; the 1.08
variant stratifies region x 10-y age x sex. No finer unit exists for
occupation-specific decedents in ANY public source - WONDER has geography
without occupation, the micro files occupation without geography - so a
within-region (state or county) decedent-level comparison is not
possible, and the manuscript should state the limit. A state-level
version of the same composition-only bound could be built from a new
WONDER state extract (web UI only; the API refuses state grouping) and
ACS state composition; it would still be composition-only. Author
decision; not executed.

## 6. Confirmations

- No point estimate moved: every rate, rate ratio, and PMR reproduced at
  its stored rounding before any new interval was attached (guards in
  13_survey_ci.R; the replicate panel full-sample column reproduces
  harm_pop_panel exactly).
- Replicate weights present for every ACS year used (2019, 2021-2024,
  80 each); the 2020 denominator remains the 2019/2021 mean, replicate by
  replicate; the experimental-weight 2020 file is used nowhere.
- Figures 1-2 and eTables 1-2 are PMR-only and unchanged
  (figure2_points.csv and pmr_benchmark.csv byte-identical to
  revision-v1).
- verify.R extended to run 13-16 and cover all new rows: see the
  verification banner for the count.
- The final-audit maps gained supersession tables
  (number_audit_superseded.csv, number_audit_superseded_claims.csv in the
  archival repository): 51 superseded rows, 23 printed claims mapped to
  their new intervals.
- Not pushed, not tagged; branch stat-editor awaits your go.

