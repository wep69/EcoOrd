test_that("EO_test permanova matches vegan::adonis2 on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("permanova", formula = dune ~ Management,
                data = dune.env, permutations = 99, seed = 1)
  set.seed(1)
  ad <- vegan::adonis2(dune ~ Management, data = dune.env,
                       permutations = 99, method = "bray")
  expect_s3_class(eo, "EO_test")
  expect_equal(eo$statistic[["F"]], ad["Model", "F"], tolerance = 1e-8)
  expect_equal(eo$p_value, ad["Model", "Pr(>F)"])
  expect_equal(eo$p_value, 0.01)
  expect_equal(eo$mc_se, sqrt(0.01 * 0.99 / 99))
  expect_equal(eo$table["Model", "R2"], ad["Model", "R2"], tolerance = 1e-8)
  ## Grouping interface gives the same result
  eo2 <- EO_test("permanova", x = dune, grouping = dune.env$Management,
                 permutations = 99, seed = 1)
  expect_equal(eo2$statistic[["F"]], eo$statistic[["F"]], tolerance = 1e-8)
  expect_equal(eo2$p_value, eo$p_value)
})

test_that("EO_test permanova by='terms' reports per-term p-values", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("permanova", formula = dune ~ Management + A1,
                data = dune.env, by = "terms",
                permutations = 99, seed = 1)
  expect_true(all(c("Management", "A1") %in% rownames(eo$table)))
  expect_true(all(eo$table[c("Management", "A1"), "Pr(>F)"] >= 0 &
                    eo$table[c("Management", "A1"), "Pr(>F)"] <= 1))
  expect_true(is.na(eo$p_value))
})

test_that("EO_test anosim matches vegan::anosim on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("anosim", x = dune, grouping = dune.env$Management,
                permutations = 99, seed = 1)
  set.seed(1)
  an <- vegan::anosim(dune, dune.env$Management, permutations = 99,
                      distance = "bray")
  expect_equal(eo$statistic[["R"]], an$statistic, tolerance = 1e-8)
  expect_equal(eo$statistic[["R"]], 0.2578706, tolerance = 1e-6)
  expect_equal(eo$p_value, an$signif)
  expect_equal(eo$perm, an$perm)
  expect_equal(eo$mc_se, sqrt(eo$p_value * (1 - eo$p_value) / 99))
})

test_that("EO_test mantel and partial mantel match vegan::mantel", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("mantel", x = vegan::vegdist(dune),
                y = stats::dist(dune.env$A1),
                permutations = 99, seed = 1)
  set.seed(1)
  mt <- vegan::mantel(vegan::vegdist(dune), stats::dist(dune.env$A1),
                      permutations = 99)
  expect_equal(eo$statistic[["r"]], mt$statistic, tolerance = 1e-8)
  expect_equal(eo$statistic[["r"]], 0.2378622, tolerance = 1e-6)
  expect_equal(eo$p_value, mt$signif)
  eo_p <- EO_test("mantel_partial", x = vegan::vegdist(dune),
                  y = stats::dist(dune.env$A1),
                  z = stats::dist(as.numeric(dune.env$Moisture)),
                  permutations = 99, seed = 1)
  set.seed(1)
  mp <- vegan::mantel.partial(vegan::vegdist(dune),
                              stats::dist(dune.env$A1),
                              stats::dist(as.numeric(dune.env$Moisture)),
                              permutations = 99)
  expect_equal(eo_p$statistic[["r"]], mp$statistic, tolerance = 1e-8)
  expect_equal(eo_p$p_value, mp$signif)
})

test_that("EO_test recovers known factorial differences", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
  eo <- EO_test("permanova", x = sim$x, grouping = sim$env$group,
                permutations = 99, seed = 1)
  expect_lt(eo$p_value, 0.05)
  eo_a <- EO_test("anosim", x = sim$x, grouping = sim$env$group,
                  permutations = 99, seed = 1)
  expect_gt(eo_a$statistic[["R"]], 0.5)
  expect_lt(eo_a$p_value, 0.05)
})

test_that("EO_test validates its arguments", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  expect_error(EO_test("permanova", permutations = 99),
               "needs `formula`")
  expect_error(EO_test("anosim", x = dune, permutations = 99),
               "needs `x` and `grouping`")
  expect_error(EO_test("mantel", x = vegan::vegdist(dune),
                       permutations = 99),
               "need `x` and `y`")
  expect_error(EO_test("mantel_partial", x = vegan::vegdist(dune),
                       y = stats::dist(dune.env$A1), permutations = 99),
               "needs `z`")
  expect_error(EO_test("foo", x = dune), "'arg' should be one of")
})
