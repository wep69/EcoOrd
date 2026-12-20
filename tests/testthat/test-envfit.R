test_that("EO_envfit on a vegan object matches vegan::envfit", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  fit <- vegan::dbrda(dune ~ Management + A1, data = dune.env,
                      distance = "bray")
  env <- dune.env[, c("A1", "Moisture", "Management")]
  eo <- EO_envfit(fit, env, permutations = 99, seed = 1)
  set.seed(1)
  ef <- vegan::envfit(fit, env, permutations = 99)
  expect_s3_class(eo, "EO_envfit")
  expect_equal(eo$vectors$r2, as.numeric(ef$vectors$r), tolerance = 1e-8)
  expect_equal(eo$vectors$p_value, as.numeric(ef$vectors$pvals))
  expect_equal(eo$factors$r2, as.numeric(ef$factors$r), tolerance = 1e-8)
  expect_equal(eo$factors$p_value, as.numeric(ef$factors$pvals))
  expect_equal(eo$vectors$p_adj,
               stats::p.adjust(eo$vectors$p_value, method = "holm"))
  expect_equal(eo$factors$p_adj,
               stats::p.adjust(eo$factors$p_value, method = "holm"))
  expect_equal(eo$vectors$mc_se,
               sqrt(eo$vectors$p_value * (1 - eo$vectors$p_value) / 99))
  ## Known values on dune (dbRDA without correction)
  expect_equal(eo$vectors$r2[eo$vectors$variable == "A1"],
               0.4165922, tolerance = 1e-6)
})

test_that("EO_envfit on an EcoOrd object matches envfit on its scores", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  ## Bray-Curtis is semimetric; the documented negative-eigenvalue warning is expected.
  expect_warning(eo_dbrda <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                       distance = "bray", correction = "none",
                       permutations = 99, seed = 1), "negative eigenvalues")
  env <- dune.env[, c("A1", "Management")]
  eo <- EO_envfit(eo_dbrda, env, permutations = 99, seed = 1)
  set.seed(1)
  ef <- vegan::envfit(eo_dbrda$site_scores[, 1:2], env, permutations = 99)
  expect_equal(eo$vectors$r2, as.numeric(ef$vectors$r), tolerance = 1e-8)
  expect_equal(eo$vectors$p_value, as.numeric(ef$vectors$pvals))
  expect_equal(eo$factors$r2, as.numeric(ef$factors$r), tolerance = 1e-8)
})

test_that("EO_envfit p.adjust.method = 'none' disables adjustment", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  fit <- vegan::dbrda(dune ~ Management + A1, data = dune.env,
                      distance = "bray")
  eo <- EO_envfit(fit, dune.env[, c("A1", "Moisture", "Management")],
                  permutations = 99, seed = 1, p.adjust.method = "none")
  expect_equal(eo$factors$p_adj, eo$factors$p_value)
  expect_equal(eo$p.adjust.method, "none")
})

test_that("EO_envfit recovers the known gradient", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  eo_ca <- EO_ca(sim$x)
  env_g <- data.frame(gradient = sim$gradient)
  ef <- EO_envfit(eo_ca, env_g, permutations = 99, seed = 1)
  expect_gt(ef$vectors$r2, 0.8)
  expect_lt(ef$vectors$p_value, 0.05)
})

test_that("EO_envfit validates env dimensions", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo_pcoa <- EO_pcoa(dune, distance = "bray", correction = "none")
  expect_error(EO_envfit(eo_pcoa, data.frame(A1 = 1:5)),
               "rows but the ordination has")
})
