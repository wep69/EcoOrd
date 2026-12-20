# Model-based pilot acceptance contract

This document specifies pending runtime checks for EcoOrd 0.6.0.9015. The pilot was written against the documented CRAN interfaces of gllvm 2.0.15 and mvabund 4.2.8. Neither package was installed or executed here. R and Rscript are absent. Do not publish as validated until all gates have been independently checked.

| Gate | Acceptance criterion | Status |
|---|---|---|
| MB01 | Installation with neither optional engine and clear missing-package errors | Pending R |
| MB02 | Poisson manyglm coefficients agree with individual glm fits (tolerance 1e-5) | Pending R |
| MB03 | Binomial (Bernoulli) and negative binomial fits, finite fitted values and diagnostics | Pending R |
| MB04 | mvabund native nested global test and species statistics match adapter; verify actual n.bootsdone and bootStat conventions, inclusive observed draw if applicable, before accepting MCSE | Pending R |
| MB05 | GLLVM Poisson, NB and Bernoulli with VA and LA where engine permits, native score and loading equality, fixed start seeds, no silent changes of requested method | Pending R |
| MB06 | Nonconverged or warned fits flagged; gradient, Hessian, separation and sensitivity to starts reviewed; no inferential certification | Pending R |
| MB07 | Null simulation across families with independent rows, nominal alpha 0.05; type I error and simulation MCSE reported, at least 1000 simulated datasets for final calibration | Pending R |
| MB08 | Diagnostic plot rendering, finite-value omissions reported and native object serialization/reloading checked | Pending R |
| MB09 | Full testthat, vignette compilation, R CMD check and optional-dependency skip review | Pending R |

Run `inst/validation/run_local_validation.py --help` and follow the existing local guide. Test `tests/testthat/test-model-based.R` after loading the installed candidate. The full profile checks all Suggests, so install gllvm and mvabund explicitly on the validation PC if available. Record installed versions and warnings. No exact permutation plan is used by PIT-trap. The reported MCSE is a conditional plug-in approximation, not a confidence interval or proof of independent draws. No P-value is emitted by the adapter when its conservative evidence gate fails, but the native result remains available for audit. The gate's exact compatibility with the engine's draw-count conventions must be verified on the PC before relaxing it.

Model scope: one independent site per row, equal effort, raw counts or binary data, all predictors additive, no offsets, no random effects, no spatial/temporal dependence, no automatic family or dimensionality selection. Manyglm does not create ordination axes. GLLVM only returns residual latent axes, not constrained latent axes. Classical configuration comparison is descriptive; fixed-effect-adjusted latent scores and raw classical scores are different targets. No automatic recommendation follows. Native model-specific inference, predictive validation, confidence intervals, bootstrap alignment and reports remain future work.

Sources consulted (2026-12-15):
- https://cran.r-project.org/web/packages/gllvm/index.html
- https://cran.stat.unipd.it/web/packages/gllvm/refman/gllvm.html
- https://rdrr.io/cran/gllvm/f/vignettes/vignette10.Rmd
- https://cran.r-project.org/web/packages/mvabund/index.html
- https://rdrr.io/cran/mvabund/man/anova.manyglm.html
- https://rdrr.io/cran/mvabund/src/R/anova.manyglm.R
- https://rdrr.io/cran/mvabund/man/residuals.manyglm.html
