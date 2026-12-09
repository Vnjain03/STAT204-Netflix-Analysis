# Peer-review feedback incorporated

| Feedback | Revision |
| --- | --- |
| Show counts after cleaning | The R script prints `nrow(netflix)`, `nrow(netflix_clean)`, and `nrow(netflix_global)`. The report explains the 63,924 → 63,900 → 63,900 flow. |
| Do not exclude titles with missing availability from models that do not use availability | The ANOVA and release-time model now explicitly use `netflix_clean` (valid `views` only); the global-availability regression and boxplot use `netflix_global` (valid `views` and availability). |
| Explain *why* the code makes choices | Added comments on skewness/log scale, repeated names, missing dates, period selection, ANOVA interaction, floor sensitivity, and regression checks. |
| Add session information | `sessionInfo()` is executed in the Quarto appendix when rendered locally. |
| Address independence assumptions | Discussion and diagnostics explicitly note repeated title-report records and the limits of ordinary standard errors and p-values. |
| Disclose AI involvement | A separate disclosure is retained in the report and should be reviewed by the student for accuracy. |

**Verification:** The source CSVs contain 24 rows with missing views and 18 with missing global availability. All 18 availability-missing rows also have missing views. Consequently, separate filtering **does not change** the analyzed observation count or previously reported coefficients/F-tests; it makes the modeling intent explicit and prevents unnecessary exclusions if the dataset is changed in the future.

**Not claimed:** This does *not* solve the repeated-observation independence issue, non-normal residuals, or the low-end concentration at 100,000 views. They are still noted as limitations and investigated through diagnostics and sensitivity analysis.
