# Permutation contracts and local validation 01C

Run after installing the candidate and its dependencies, or from the source root with pkgload and testthat.

```r
pkgload::load_all(".")
testthat::test_file("tests/testthat/test-permutation-contracts.R")
testthat::test_local(".")
```

Then run the existing `inst/validation/run_validation.R` according to its instructions and `R CMD build` / `R CMD check --as-cran` on the built archive. Keep the actual logs. Historical cookbook outputs are unchanged and are not new evidence. Compare all numerical changes, particularly tables with additional count columns, before updating frozen evidence.

## Acceptance criteria

1. For three exchangeable pairs, the admissible index space includes 8 arrangements; the plan excludes the observed arrangement and enumerates exactly 7. P-values match vegan using the same index matrix; verified exact tests have Monte Carlo error zero.
2. A dependent design rejects a missing rationale or missing restriction. Declared blocks are not crossed. Plans reject different analysis site order and conflicting strata.
3. A sampled plan is reproducible for a fixed seed. Random duplicates are counted, not silently removed. Observed index rows are excluded and counted.
4. Global, axis and term tests use the returned null distribution, with NA for unverified counts. envfit reports generated counts, not valid counts per variable; the plug-in uncertainty is conditional on usable draws.
5. Legacy numeric requests preserve their original engine calls and random-number sequence. Exactness is not certified without an explicit plan.
6. Validate restrictions separately for the actual randomization hypothesis; no automatic certification of exchangeability or of whole-unit permutations. CAP and nonlinear CCA remain outside this implementation.

## Example with paired blocks

```r
ids <- paste0("S", 1:6)
block <- factor(rep(1:3, each = 2))
x <- matrix(c(1, 5, 2, 8, 4, 9, 8, 1, 6, 2, 5, 3), 6,
            dimnames = list(ids, c("A", "B")))
dat <- data.frame(group = factor(rep(c("A", "B"), 3)), row.names = ids)
audit <- EO_design_audit(ids, design = "blocked", block = block)
plan <- EO_permutation_plan(audit, 99, permute::how(blocks = block),
  seed = 1, rationale = "Paired randomization under the treatment null")
res <- EO_test("permanova", formula = x ~ group, data = dat, permutations = plan)
res$table
res$permutation_mode
```

The data above are a constructed regression case, not field observations. The expected counts are combinatorial and not an executed R result. In an actual RCBD the model should reflect the design and the appropriate treatment contrast, not just the permutation restriction.

## Technical references consulted

- vegan, Permutation tests: https://vegandevs.github.io/vegan/reference/permutations.html
- vegan, anova.cca: https://vegandevs.github.io/vegan/reference/anova.cca.html
- vegan, anova.ccabyterm implementation (axis and term tests): https://rdrr.io/cran/vegan/src/R/anova.ccabyterm.R
- vegan, vectorfit implementation (validn is not returned): https://rdrr.io/cran/vegan/src/R/vectorfit.R
- permute, shuffleSet: https://rdrr.io/cran/permute/man/shuffleSet.html
