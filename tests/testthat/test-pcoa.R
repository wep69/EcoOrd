test_that("EO_pcoa matches ape::pcoa (no correction) on dune", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("ape")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  eo <- EO_pcoa(d, correction = "none")
  pc <- ape::pcoa(d)
  expect_s3_class(eo, "EO_pcoa")
  ## Eigenvalues, tolerance 1e-8
  expect_equal(eo$eigenvalues, pc$values$Eigenvalues, tolerance = 1e-8)
  ## Site scores up to sign: |r| > 1 - 1e-8 per axis
  k <- ncol(eo$site_scores)
  for (j in seq_len(k)) {
    r <- suppressWarnings(stats::cor(eo$site_scores[, j], pc$vectors[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
  expect_equal(eo$n_negative_before, 5)
  expect_equal(length(eo$negative_eigenvalues), 5)
  expect_null(eo$correction_effect)
})

test_that("EO_pcoa matches vegan::wcmdscale (no correction) on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  eo <- EO_pcoa(d, correction = "none")
  wc <- vegan::wcmdscale(d, eig = TRUE)
  expect_equal(eo$eigenvalues[eo$eigenvalues != 0], wc$eig,
               tolerance = 1e-8)
  for (j in seq_len(min(5L, ncol(eo$site_scores)))) {
    r <- suppressWarnings(stats::cor(eo$site_scores[, j], wc$points[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
})

test_that("EO_pcoa Lingoes matches ape::pcoa corrected values and wcmdscale", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("ape")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  eo <- EO_pcoa(d, correction = "lingoes")
  pc <- ape::pcoa(d, correction = "lingoes")
  ## Corrected eigenvalues from ape (Corr_eig), tolerance 1e-8
  expect_equal(eo$eigenvalues, pc$values$Corr_eig, tolerance = 1e-8)
  ## Corrected scores from ape (vectors.cor), up to sign
  k <- min(ncol(eo$site_scores), ncol(pc$vectors.cor))
  for (j in seq_len(k)) {
    r <- suppressWarnings(stats::cor(eo$site_scores[, j], pc$vectors.cor[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
  ## Lingoes constant: -min(uncorrected eigenvalue)
  expect_equal(eo$correction_constant, -min(eo$eigenvalues_uncorrected),
               tolerance = 1e-8)
  ## Cross-check against vegan::wcmdscale(add = "lingoes")
  wc <- vegan::wcmdscale(d, eig = TRUE, add = "lingoes")
  expect_equal(eo$eigenvalues[eo$eigenvalues != 0], wc$eig,
               tolerance = 1e-8)
  ## Correction effect: Lingoes preserves eigenvectors, so the absolute
  ## per-axis correlations are (numerically) 1; the score changes are
  ## pure rescaling, not rotation. The Procrustes correlation is below
  ## 1 because the axes are rescaled by different factors.
  expect_equal(abs(eo$correction_effect$per_axis$cor),
               rep(1, nrow(eo$correction_effect$per_axis)),
               tolerance = 1e-8)
  expect_lt(eo$correction_effect$procrustes_correlation, 1)
  expect_gt(eo$correction_effect$procrustes_correlation, 0.5)
  expect_equal(nrow(eo$correction_effect$per_axis),
               min(ncol(pc$vectors), ncol(pc$vectors.cor)))
})

test_that("EO_pcoa Cailliez warns and matches ape::pcoa corrected values", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("ape")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  expect_warning(
    eo <- EO_pcoa(d, correction = "cailliez"),
    "Cailliez correction is not recommended"
  )
  pc <- ape::pcoa(d, correction = "cailliez")
  expect_equal(eo$eigenvalues, pc$values$Corr_eig, tolerance = 1e-8)
  k <- min(ncol(eo$site_scores), ncol(pc$vectors.cor))
  for (j in seq_len(k)) {
    r <- suppressWarnings(stats::cor(eo$site_scores[, j], pc$vectors.cor[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
  ## Cross-check against vegan::wcmdscale(add = "cailliez"): the two
  ## engines agree to numerical precision on dune
  wc <- vegan::wcmdscale(d, eig = TRUE, add = "cailliez")
  expect_equal(eo$eigenvalues[eo$eigenvalues != 0], wc$eig,
               tolerance = 1e-8)
  r1 <- suppressWarnings(stats::cor(eo$site_scores[, 1], wc$points[, 1]))
  expect_gt(abs(r1), 1 - 1e-8)
  ## Cailliez changes eigenvectors, so at least one per-axis correlation
  ## is below 1
  expect_lt(min(abs(eo$correction_effect$per_axis$cor)), 1 - 1e-8)
  expect_lt(eo$correction_effect$procrustes_correlation, 1)
})

test_that("EO_pcoa accepts a community matrix with distance", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo1 <- EO_pcoa(dune, distance = "bray", correction = "none")
  eo2 <- EO_pcoa(vegan::vegdist(dune, "bray"), correction = "none")
  expect_equal(eo1$eigenvalues, eo2$eigenvalues, tolerance = 1e-8)
})

test_that("EO_pcoa rejects invalid input", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  m <- as.matrix(d)
  m[1, 2] <- m[1, 2] + 0.5
  expect_error(EO_pcoa(m, correction = "none"), "not symmetric")
  m <- as.matrix(d)
  diag(m) <- 1
  expect_error(EO_pcoa(m, correction = "none"), "diagonal")
  m <- as.matrix(d)
  m[1, 2] <- NA
  expect_error(EO_pcoa(m, correction = "none"), "missing")
  expect_error(EO_pcoa(dune, correction = "none"),
               "community matrix with `distance`")
  expect_error(EO_pcoa(d, correction = "foo"), "'arg' should be one of")
})
