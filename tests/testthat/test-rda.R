test_that("EO_rda matches vegan::rda (Hellinger) on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
               transform = "hellinger", permutations = 99, seed = 1)
  dh <- vegan::decostand(dune, method = "hellinger")
  fit <- vegan::rda(dh ~ Management + A1, data = dune.env)
  expect_s3_class(eo, "EO_rda")
  expect_equal(eo$eigenvalues_constrained, fit$CCA$eig, tolerance = 1e-8)
  expect_equal(eo$eigenvalues_unconstrained, fit$CA$eig, tolerance = 1e-8)
  expect_equal(eo$r_squared, vegan::RsquareAdj(fit)$r.squared,
               tolerance = 1e-8)
  expect_equal(eo$adj_r_squared, vegan::RsquareAdj(fit)$adj.r.squared,
               tolerance = 1e-8)
  expect_equal(eo$r_squared, 0.3856324, tolerance = 1e-6)
  expect_equal(eo$adj_r_squared, 0.221801, tolerance = 1e-6)
  ## Species scores up to sign, tolerance |r| > 1 - 1e-8
  for (j in seq_len(4L)) {
    r1 <- suppressWarnings(stats::cor(
      eo$species_scores1[, j],
      vegan::scores(fit, display = "species", scaling = 1,
                    choices = 1:4)[, j]))
    r2 <- suppressWarnings(stats::cor(
      eo$species_scores2[, j],
      vegan::scores(fit, display = "species", scaling = 2,
                    choices = 1:4)[, j]))
    expect_gt(abs(r1), 1 - 1e-8)
    expect_gt(abs(r2), 1 - 1e-8)
  }
  ## Species-axis correlations (Legendre & Gallagher 2001, eq. 14)
  manual <- suppressWarnings(stats::cor(
    dh, vegan::scores(fit, display = "sites", scaling = 1,
                      choices = 1:4)))
  expect_equal(eo$species_axis_cor, manual, tolerance = 1e-8)
  expect_true(all(abs(eo$species_axis_cor) <= 1, na.rm = TRUE))
  ## Global p reproduces vegan::anova with the same seed
  set.seed(1)
  an <- stats::anova(fit, permutations = 99)
  expect_equal(eo$global_test$p_value, an["Model", "Pr(>F)"])
  expect_equal(sum(eo$terms_table$share_constrained), 1, tolerance = 1e-8)
})

test_that("EO_rda chord transformation equals the chord distance", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
               transform = "chord", permutations = 99, seed = 1)
  ## Euclidean distance on the chord-transformed data is the chord
  ## distance (Legendre & Gallagher 2001).
  d_euclid <- stats::dist(eo$transformed_data, method = "euclidean")
  d_chord <- vegan::vegdist(dune, method = "chord")
  expect_equal(as.vector(d_euclid), as.vector(d_chord), tolerance = 1e-8)
  dh <- vegan::decostand(dune, method = "hellinger")
  expect_false(isTRUE(all.equal(eo$transformed_data, dh)))
  expect_equal(eo$transform, "chord")
})

test_that("EO_rda handles the null model and recovers the gradient", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo0 <- EO_rda(dune, ~ 1, data = dune.env, transform = "hellinger",
                permutations = 99, seed = 1)
  expect_equal(nrow(eo0$terms_table), 0)
  expect_equal(eo0$r_squared, 0)
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  env_g <- data.frame(gradient = sim$gradient)
  eo_g <- EO_rda(sim$x, ~ gradient, data = env_g,
                 transform = "hellinger", permutations = 99, seed = 1)
  expect_gt(abs(stats::cor(eo_g$site_scores1[, 1], sim$gradient)), 0.9)
  expect_lt(eo_g$global_test$p_value, 0.05)
})
