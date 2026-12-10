test_that("EO_stability flags no unstable axis for a strong gradient (PCoA)", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  eo <- EO_pcoa(sim$x, distance = "bray", correction = "none")
  st <- EO_stability(eo, context = "sites", B = 29, seed = 1)
  expect_s3_class(st, "EO_stability")
  expect_equal(nrow(st$per_axis), 4L)
  expect_true(all(c("axis", "eigenvalue", "procrustes_ss_mean",
                    "procrustes_ss_min", "procrustes_ss_max",
                    "cor_mean", "cor_min", "cor_max",
                    "n_replicates", "n_axis_flagged", "unstable") %in%
                    names(st$per_axis)))
  ## Axis 1 recovers a strong gradient: very stable.
  expect_false(st$per_axis$unstable[1])
  expect_gt(st$per_axis$cor_mean[1], 0.9)
  expect_lt(st$per_axis$procrustes_ss_mean[1], 0.1)
})

test_that("EO_stability works from an EO_bootstrap object and from NMDS", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  nm <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  bt <- EO_bootstrap(nm, context = "sites", B = 19, seed = 1)
  st <- EO_stability(bt)
  expect_equal(st$B.used, 19L)
  expect_equal(st$context, "sites")
  expect_equal(nrow(st$per_axis), 2L)
  expect_true(all(st$per_axis$cor_mean >= 0 &
                    st$per_axis$cor_mean <= 1))
  expect_true(all(st$per_axis$procrustes_ss_mean >= 0))
  ## And directly from the ordination object (runs the bootstrap).
  st2 <- EO_stability(nm, context = "sites", B = 19, seed = 1)
  expect_equal(st2$per_axis, st$per_axis)
})

test_that("EO_stability thresholds are honoured", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  st_strict <- EO_stability(bt, cor_threshold = 0.999,
                            ss_threshold = 0.001)
  st_loose <- EO_stability(bt, cor_threshold = 0.5, ss_threshold = 10)
  expect_gte(sum(st_strict$per_axis$unstable),
             sum(st_loose$per_axis$unstable))
  expect_equal(st_loose$overall$n_unstable, 0L)
  expect_error(EO_stability(bt, cor_threshold = 1.5), "between 0 and 1")
})

test_that("EO_nmds_stress returns the stress distribution over starts", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  st <- EO_nmds_stress(dune, distance = "bray", k = 2, nstarts = 10,
                       seed = 1)
  expect_s3_class(st, "EO_nmds_stress")
  expect_equal(length(st$stresses), 10L)
  expect_true(all(st$stresses > 0 & st$stresses < 1, na.rm = TRUE))
  s <- st$summary
  expect_equal(s$k, 2L)
  expect_equal(s$nstarts, 10L)
  expect_lte(s$stress_min, s$stress_median)
  expect_lte(s$stress_median, s$stress_max)
  expect_lte(s$stress_q25, s$stress_q75)
  expect_equal(s$n_converged, 10L)
  ## Minimum stress matches the reported NMDS solution.
  expect_equal(s$stress_min, 0.1183186, tolerance = 1e-4)
})

test_that("EO_nmds_stress works on simulated agronomic and gradient data", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
  st <- EO_nmds_stress(x_weed, distance = "bray", k = 2, nstarts = 10,
                       seed = 1)
  expect_true(st$summary$stress_median < 0.2)
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  st_g <- EO_nmds_stress(sim$x, distance = "bray", k = 2, nstarts = 10,
                         seed = 1)
  expect_true(st_g$summary$stress_min < 0.15)
  expect_error(EO_nmds_stress(dune, distance = "bray", k = 0),
               "`k` must be")
})
