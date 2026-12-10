test_that("EO_varpart matches vegan::varpart (2 tables) on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
                   permutations = 99, seed = 1)
  vp <- vegan::varpart(dune, ~ Management, ~ A1, data = dune.env)
  expect_s3_class(eo, "EO_varpart")
  ## vegan names the column "Adj.R.square" for three tables;
  ## EO_varpart() normalises it to "Adj.R.squared".
  expect_equal(eo$fractions$Adj.R.squared,
               vp$part$indfract$Adj.R.square, tolerance = 1e-8)
  expect_equal(eo$combined$Adj.R.squared,
               vp$part$fract$Adj.R.squared, tolerance = 1e-8)
  expect_equal(eo$combined$R.squared,
               vp$part$fract$R.squared, tolerance = 1e-8)
  ## Known fractions on dune (adjusted R2)
  expect_equal(eo$fractions$Adj.R.squared[1], 0.19295586, tolerance = 1e-6)
  expect_equal(eo$fractions$Adj.R.squared[2], 0.01409756, tolerance = 1e-6)
  expect_equal(eo$fractions$Adj.R.squared[3], 0.03216823, tolerance = 1e-6)
  ## Pure fractions are tested, shared and residual are not
  expect_true(all(eo$tests$testable[1:2]))
  expect_false(any(eo$tests$testable[3:4]))
  expect_true(all(is.na(eo$tests$p_value[3:4])))
  expect_true(all(eo$tests$p_value[1:2] >= 0 &
                    eo$tests$p_value[1:2] <= 1))
  expect_equal(eo$tests$mc_se[1],
               sqrt(eo$tests$p_value[1] * (1 - eo$tests$p_value[1]) / 99))
  ## Pure fraction [a] is significant on dune, [b] is not
  expect_lt(eo$tests$p_value[1], 0.05)
  expect_gt(eo$tests$p_value[2], 0.05)
})

test_that("EO_varpart fractions sum to 1 (3 tables) and tests run", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_varpart(dune, ~ Management, ~ A1, ~ Moisture,
                   data = dune.env, permutations = 99, seed = 1)
  vp <- vegan::varpart(dune, ~ Management, ~ A1, ~ Moisture,
                       data = dune.env)
  ## vegan names the column "Adj.R.square" for three tables;
  ## EO_varpart() normalises it to "Adj.R.squared".
  expect_equal(eo$fractions$Adj.R.squared,
               vp$part$indfract$Adj.R.square, tolerance = 1e-8)
  ## Individual fractions (including the residual) sum to 1
  expect_equal(sum(eo$fractions$Adj.R.squared), 1, tolerance = 1e-8)
  expect_equal(sum(eo$tests$testable), 3)
  expect_true(all(eo$tests$p_value[eo$tests$testable] >= 0 &
                    eo$tests$p_value[eo$tests$testable] <= 1))
})

test_that("EO_varpart diagnostic: shared fraction dominates", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_varpart(seed = 20261213)
  eo <- EO_varpart(sim$x, ~ gradient, ~ Zone, data = sim$env,
                   permutations = 99, seed = 1)
  ## Zone is defined by gradient terciles: the shared fraction [c]
  ## is larger than either pure fraction.
  expect_gt(eo$fractions$Adj.R.squared[3],
            eo$fractions$Adj.R.squared[1])
  expect_gt(eo$fractions$Adj.R.squared[3],
            eo$fractions$Adj.R.squared[2])
  expect_equal(sum(eo$fractions$Adj.R.squared), 1, tolerance = 1e-8)
})

test_that("EO_varpart rejects 1 or 5 tables", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  expect_error(EO_varpart(dune, ~ Management, data = dune.env),
               "2 to 4 explanatory tables")
  expect_error(EO_varpart(dune, ~ Management, ~ A1, ~ Moisture,
                           ~ Manure, ~ Use, data = dune.env),
               "2 to 4 explanatory tables")
})
