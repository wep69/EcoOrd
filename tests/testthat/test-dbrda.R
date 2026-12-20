test_that("EO_dbrda matches vegan::dbrda (no correction) on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  ## Bray-Curtis is semimetric; the documented negative-eigenvalue warning is expected.
  expect_warning(eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                 distance = "bray", correction = "none",
                 permutations = 99, seed = 1), "negative eigenvalues")
  fit <- vegan::dbrda(dune ~ Management + A1, data = dune.env,
                      distance = "bray")
  expect_s3_class(eo, "EO_dbrda")
  expect_equal(eo$eigenvalues_constrained, fit$CCA$eig, tolerance = 1e-8)
  expect_equal(eo$eigenvalues_unconstrained, fit$CA$eig, tolerance = 1e-8)
  expect_equal(eo$total_inertia, fit$tot.chi, tolerance = 1e-8)
  expect_equal(eo$r_squared, vegan::RsquareAdj(fit)$r.squared,
               tolerance = 1e-8)
  expect_equal(eo$adj_r_squared, vegan::RsquareAdj(fit)$adj.r.squared,
               tolerance = 1e-8)
  ## Site scores up to sign, tolerance |r| > 1 - 1e-8
  for (j in seq_len(min(4L, ncol(eo$site_scores)))) {
    r <- suppressWarnings(stats::cor(
      eo$site_scores[, j],
      vegan::scores(fit, display = "sites")[, j]))
    expect_gt(abs(r), 1 - 1e-8)
  }
  ## No correction: known values on dune
  expect_equal(eo$r_squared, 0.4441664, tolerance = 1e-6)
  expect_equal(eo$adj_r_squared, 0.2959441, tolerance = 1e-6)
  ## Predictor shares sum to 1
  expect_equal(sum(eo$terms_table$share_constrained), 1, tolerance = 1e-8)
  ## Global p reproduces vegan::anova with the same seed
  set.seed(1)
  an <- stats::anova(fit, permutations = 99)
  expect_equal(eo$global_test$p_value, an["Model", "Pr(>F)"])
  expect_equal(eo$global_test$F, an["Model", "F"], tolerance = 1e-8)
  expect_equal(eo$global_test$mc_se,
               sqrt(eo$global_test$p_value *
                      (1 - eo$global_test$p_value) / 99))
  expect_null(eo$species_scores)
})

test_that("EO_dbrda Lingoes matches vegan::dbrda(add = 'lingoes')", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                 distance = "bray", correction = "lingoes",
                 permutations = 99, seed = 1)
  fit <- vegan::dbrda(dune ~ Management + A1, data = dune.env,
                      distance = "bray", add = "lingoes")
  expect_equal(eo$eigenvalues_constrained, fit$CCA$eig, tolerance = 1e-8)
  expect_equal(eo$r_squared, 0.3741679, tolerance = 1e-6)
  expect_equal(eo$adj_r_squared, 0.2073, tolerance = 1e-4)
})

test_that("EO_dbrda Cailliez raises the structured warning", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  expect_warning(
    eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                   distance = "bray", correction = "cailliez",
                   permutations = 99, seed = 1),
    "Cailliez correction is not recommended"
  )
  expect_s3_class(eo, "EO_dbrda")
})

test_that("EO_dbrda handles the null model and rejects bad input", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo0 <- EO_dbrda(dune, ~ 1, data = dune.env, distance = "bray",
                  permutations = 99, seed = 1)
  expect_equal(nrow(eo0$terms_table), 0)
  expect_equal(eo0$r_squared, 0)
  expect_error(EO_dbrda(dune, dune ~ Management, data = dune.env,
                         distance = "bray"),
               "right-hand-side only")
  expect_error(EO_dbrda(dune, ~ Management, data = dune.env[1:5, ],
                         distance = "bray"),
               "rows but the community data have")
})

test_that("EO_dbrda recovers known factorial effects", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
  eo <- EO_dbrda(sim$x, ~ Irrigation * Fertiliser, data = sim$env,
                 distance = "bray", permutations = 99, seed = 1)
  expect_lt(eo$global_test$p_value, 0.05)
  expect_gt(eo$r_squared, 0.3)
  expect_equal(nrow(eo$terms_table), 3)
})
