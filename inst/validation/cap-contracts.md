# CAP inferential acceptance criteria

Development snapshot 0.6.0.9004. R execution is pending.

* Run `testthat::test_local(filter = "cap")` from the source root and then the complete suite. Check the dune, simulated factorial and optional BiodiversityR comparisons. Historical LOO values are regression targets, not newly measured outcomes.
* Confirm trace against `summary(manova(...), test = "Pillai")` for multiple coordinates and against one-way R-squared for one coordinate. Confirm corrected MASS roots using the factor (G-1)/(n-G).
* Check fixed m and automatic m independently. Both null statistics use the same dimension rule as the observed statistic. The selected dimension for each draw is returned. A failed dimension is not assigned zero accuracy. If all candidates fail for a draw, the affected test is unavailable; do not condition on successful draws.
* Check complete blocked enumeration with six sites, three blocks and two sites per block. Expect seven non-observed index permutations, zero Monte Carlo error for complete valid enumeration, and p-values in multiples of 1/8. This is a theoretical target, not a run result.
* Confirm wrong site order is rejected, and verify rank-deficient training folds, invalid dimensions, both trace and accuracy MC SE, and print and HTML reporting.
* Rebuild vignettes and regenerate CAP cookbook output only after runtime tests. Do not overwrite the frozen 0.6.0 evidence before archiving it.
* Run `R CMD build` and `R CMD check --as-cran` locally. Type I error calibration under independent and restricted designs, near-tied eigenspaces, and external or nested predictive validation are separate scientific gates. No claim of generalization is made from full-data PCoA with LOO classification.

## References consulted

Anderson, M. J., and Willis, T. J. (2003). Canonical analysis of principal coordinates. Ecology 84, 511-525. https://doi.org/10.1890/0012-9658(2003)084%5B0511:CAOPCA%5D2.0.CO;2

MASS source, `lda.default`: https://rdrr.io/cran/MASS/src/R/lda.R

BiodiversityR reference, `CAPdiscrim`: https://search.r-project.org/CRAN/refmans/BiodiversityR/help/CAPdiscrim.html
