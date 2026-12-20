# Geometry acceptance protocol 01F

Run in an installed development package with testthat, ape and vegan available.

```r
library(EcoOrd)
testthat::test_file("tests/testthat/test-geometry-contracts.R")
testthat::test_local(".")
```

Verify that raw Procrustes SS changes with scale, but symmetric concordance
is invariant to translation, uniform scaling, rotation, reflection and exchange
of configurations. The raw alignment residual is not a correlation. An
alignment with a rank-deficient cross-product is not uniquely identified and
is counted as failed. The alignment uses the reference rows matched to the
replicate, including repeated site indices. Translation is restored before
interval computation. Within-axis bootstrap stability uses the normalized
residual 1 - r^2. It is descriptive and not an uncertainty estimate for the
individual population eigenvectors; nearly equal eigenvalues require subspace
interpretation. Older serialized bootstrap objects require refitting.

Verify that PCoA corrected coordinates reconstruct Lingoes distances
sqrt(d^2 + 2*c) or Cailliez distances d + c, off-diagonal only. Verify the
reported constant against vegan::wcmdscale and the spectrum against ape::pcoa.
Report negative mass divided by positive inertia plus negative mass; it is a
spectral diagnostic, not a fraction of ordinary explained variance. No method
or correction is applied silently. PCoA still uses the absolute tolerance of
ape; extreme measurement units remain a numerical sensitivity to examine.

For dbRDA compare fitted spectra, actual additive constant and square-root
setting against vegan. Signed inertia shares need not behave as ordinary
variance percentages; broken-stick and Kaiser-Guttman are disabled for
indefinite spectra. Imaginary dimensions cannot be drawn as real coordinates.
Residual resampling in a non-Euclidean space without correction and residual
resampling with square-root distance are refused. Ordinary refits preserve
sqrt.dist; remaining arbitrary engine arguments passed through ... have not
been generalized to all bootstrap/selection paths.

Frozen cookbook, compiled PDFs, calibration and graphical snapshots are
historical and must be regenerated locally. Run the full package validation
and R CMD check before publication. Do not certify the candidate from this
protocol or from static checks alone.

## Engine references consulted

- https://vegandevs.github.io/vegan/reference/procrustes.html
- https://vegandevs.github.io/vegan/reference/dbrda.html
- https://rdrr.io/cran/ape/src/R/pcoa.R
- https://rdrr.io/cran/vegan/src/R/procrustes.R
- https://rdrr.io/cran/vegan/src/R/dbrda.R
