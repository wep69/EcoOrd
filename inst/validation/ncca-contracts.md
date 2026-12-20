# NCCA inferential contracts 01E

Development version 0.6.0.9005. Run after installing the source in R:

```r
library(EcoOrd)
testthat::test_local(filter = "ncca-permutation-contracts|cca_nonlinear")
```

Check identity refit and fixed folds, exact block enumeration, ties, no selection, failures and both modes. For inference calibration, simulate independent exchangeable community rows with unequal row totals and unrelated environmental variables; run the corrected algorithm with 999 draws and independently generated seeds. Record refusal at the observed screening separately from fitting errors. Count observed refusals as non-rejections for unconditional procedure size; report conditional rejection among accepted fits separately, not as calibrated conditional size. Repeat under linear association and genuine nonlinear association; Eq. 15 cannot be used as a conditional test of nonlinearity. Repeat using restricted plans matched to the simulated randomization. Report binomial confidence intervals for rejection proportions, failure frequencies, elapsed times and package versions. Do not reuse historical cookbook frequencies or claim calibration until these runs have been executed. Test performance with unequal row masses and sparse species. Inspect CV warnings and small folds. For repeated or spatial samples, declare exchangeability explicitly; the stored CV folds are not independent predictive validation. Do not assume dependent CV is implemented.

Expected theoretical minima with 19, 99 and 999 draws are 0.05, 0.01 and 0.001. Approximate Monte Carlo SE uses the corrected p-value and actual draw count, and is zero for exhaustive admissible enumeration. Legacy frequency and SE may be zero or affected by stopping and are not calibrated; no valid p-value is returned in legacy mode. A null draw without selected terms has a zero statistic by explicit convention, not a fitted NCCA. Numeric failures suppress the corrected p-value. This candidate does not solve conditional nonlinear inference or selective inference conditional on screening success.
