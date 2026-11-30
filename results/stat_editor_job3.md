# Job 3: misclassification sensitivity (comments 4 and 5)

## Grid (see results/etable3_v2.md for the exhibit)

Observed clergy PMR 1.94 (95% CI, 1.87-2.01). p = share of expected COVID-19 deaths contributed by misclassified decedents; k = their COVID-19 PMR. Implied true-clergy PMR = (observed - p x k) / (1 - p); CI endpoints carried through. k = 1.58 is the highest PMR of any other occupation.

| p | k = 0.75 | k = 1.00 | k = 1.25 | k = 1.50 | k = 1.58 (max observed) | k needed for true clergy at the null |
|---|---|---|---|---|---|---|
| 0.05 | 2.00 (1.93-2.08) | 1.99 (1.92-2.06) | 1.98 (1.90-2.05) | 1.96 (1.89-2.04) | 1.96 (1.89-2.03) | 19.80 |
| 0.10 | 2.07 (1.99-2.15) | 2.04 (1.97-2.12) | 2.02 (1.94-2.10) | 1.99 (1.91-2.07) | 1.98 (1.90-2.06) | 10.40 |
| 0.20 | 2.24 (2.15-2.33) | 2.18 (2.09-2.26) | 2.11 (2.03-2.20) | 2.05 (1.96-2.14) | 2.03 (1.94-2.12) | 5.70 |
| 0.30 | 2.45 (2.35-2.55) | 2.34 (2.24-2.45) | 2.24 (2.14-2.34) | 2.13 (2.03-2.23) | 2.09 (1.99-2.20) | 4.13 |
| 0.50 | 3.13 (2.99-3.27) | 2.88 (2.74-3.02) | 2.63 (2.49-2.77) | 2.38 (2.24-2.52) | 2.30 (2.16-2.44) | 2.88 |

## The two definitions of p (20% of clergy decedents misclassified)

| case | stratum distribution of the misclassified | p, decedent scale | p, expected scale | PMR_true at k=1 (formula) | PMR_true at k=1 (simulation) |
|---|---|---|---|---|---|
| A | recorded clergy decedents | 0.20 | 0.2000 | 2.1751 | 2.1756 |
| B | all coded decedents | 0.20 | 0.1803 | 2.1468 | 2.1450 |
| C | community and social services excl. clergy | 0.20 | 0.1827 | 2.1502 | 2.1362 |

Reading: 'p = 1 in 5 decedents' equals p = 0.20 on the expected-death scale
exactly when the misclassified decedents are distributed across the
sex x age x race/ethnicity strata like recorded clergy decedents (case A).
If they are distributed like all coded decedents (case B), 20% of decedents contribute p = 0.180 of expected COVID-19 deaths, and the implied true-clergy PMR at k = 1 is 2.15 instead of 2.18.
Under the community-and-social-services distribution (case C) the same 20% contribute p = 0.183 and imply 2.14.
