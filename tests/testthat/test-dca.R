test_that("EO_dca matches vegan::decorana on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_dca(dune)
  dc <- vegan::decorana(dune)
  expect_s3_class(eo, "EO_dca")
  ## Eigenvalues, tolerance 1e-8
  expect_equal(unname(eo$eigenvalues), unname(dc$evals), tolerance = 1e-8)
  ## Axis lengths: DCA axis 1 of dune is 3.7004 SD
  expect_equal(unname(eo$axis_lengths[1]), 3.7004, tolerance = 1e-4)
  expect_equal(unname(eo$axis_lengths),
               apply(matrix(dc$rproj, nrow = 20), 2,
                     function(z) diff(range(z))),
               tolerance = 1e-8)
  ## Site scores, up to sign
  rp <- matrix(dc$rproj, nrow = 20)
  for (j in 1:4) {
    r <- suppressWarnings(stats::cor(eo$site_scores[, j], rp[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
  expect_equal(eo$n_segments, 26)
  expect_equal(eo$total_inertia, dc$totchi, tolerance = 1e-8)
})

test_that("EO_dca exposes segments, rescaling and iweigh", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo1 <- EO_dca(dune, segments = 10)
  dc1 <- vegan::decorana(dune, mk = 10)
  expect_equal(unname(eo1$eigenvalues), unname(dc1$evals), tolerance = 1e-8)
  expect_equal(eo1$n_segments, 10)
  eo2 <- EO_dca(dune, iweigh = 1)
  dc2 <- vegan::decorana(dune, iweigh = 1)
  expect_equal(unname(eo2$eigenvalues), unname(dc2$evals), tolerance = 1e-8)
  expect_error(EO_dca(dune, segments = 0), "`segments` must be")
  expect_error(EO_dca(dune, iweigh = 2), "`iweigh` must be")
})

test_that("EO_dca recovers a known long gradient", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  eo <- EO_dca(sim$x)
  ## Gradient spans 0 to 10 with tolerance 1.5, so axis 1 is long
  ## (measured 5.13 SD on this setup): well above the 4 SD rule of
  ## thumb for a long gradient, and far above the other axes
  expect_gt(eo$axis_lengths[1], 4)
  expect_lt(eo$axis_lengths[1], 7)
  expect_gt(eo$axis_lengths[1], 2 * eo$axis_lengths[2])
  expect_gt(abs(stats::cor(eo$site_scores[, 1], sim$gradient)), 0.95)
})
