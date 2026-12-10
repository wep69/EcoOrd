test_that("EO_ca matches vegan::cca on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  cc <- vegan::cca(dune)
  expect_s3_class(eo, "EO_ca")
  ## Eigenvalues, tolerance 1e-8
  expect_equal(unname(eo$eigenvalues), unname(cc$CA$eig), tolerance = 1e-8)
  expect_equal(eo$total_inertia, cc$tot.chi, tolerance = 1e-8)
  ## Site and species scores (scaling 1), up to sign
  for (j in 1:2) {
    r1 <- suppressWarnings(stats::cor(
      eo$site_scores1[, j],
      vegan::scores(cc, display = "sites", scaling = 1)[, j]))
    r2 <- suppressWarnings(stats::cor(
      eo$species_scores1[, j],
      vegan::scores(cc, display = "species", scaling = 1)[, j]))
    expect_gt(abs(r1), 1 - 1e-8)
    expect_gt(abs(r2), 1 - 1e-8)
  }
  ## Weights
  expect_equal(unname(eo$row_weights), unname(cc$rowsum), tolerance = 1e-8)
  expect_equal(unname(eo$col_weights), unname(cc$colsum), tolerance = 1e-8)
})

test_that("EO_ca contributions sum to 1 per axis and cos2 sums to 1 per entity", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  ## Absolute contributions sum to 1 per axis
  expect_equal(unname(colSums(eo$species_ctr)), rep(1, ncol(eo$species_ctr)),
               tolerance = 1e-8)
  expect_equal(unname(colSums(eo$site_ctr)), rep(1, ncol(eo$site_ctr)),
               tolerance = 1e-8)
  ## cos2 sums to 1 per entity over all axes
  expect_equal(unname(rowSums(eo$species_cos2)), rep(1, nrow(eo$species_cos2)),
               tolerance = 1e-8)
  expect_equal(unname(rowSums(eo$site_cos2)), rep(1, nrow(eo$site_cos2)),
               tolerance = 1e-8)
})

test_that("EO_ca matches ade4::dudi.coa eigenvalues", {
  skip_if_not_installed("ade4")
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  co <- ade4::dudi.coa(dune, scannf = FALSE, nf = 3)
  expect_equal(unname(eo$eigenvalues[1:3]), unname(co$eig[1:3]), tolerance = 1e-8)
})

test_that("EO_ca flags rare species that dominate axes", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  ## Each flagged species really has ctr > 2 * mean on that axis
  for (j in seq_along(eo$rare_dominant)) {
    for (sp in eo$rare_dominant[[j]]) {
      expect_gt(eo$species_ctr[sp, j], 2 / ncol(dune))
    }
  }
  ## At least one axis of dune is dominated by a rare species
  expect_true(any(lengths(eo$rare_dominant) > 0))
})

test_that("EO_ca rejects empty sites and species", {
  x <- matrix(c(1, 0, 2, 0, 0, 0, 3, 1, 2, 0, 1, 1), nrow = 3)
  expect_error(EO_ca(x), "Empty species")
  x2 <- matrix(c(0, 1, 2, 0, 3, 1, 0, 2, 1, 0, 1, 1), nrow = 3)
  expect_error(EO_ca(x2), "Empty site")
})

test_that("summary.EO_ca runs", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  expect_output(summary(eo), "correspondence analysis")
  expect_output(print(eo), "correspondence analysis")
})
