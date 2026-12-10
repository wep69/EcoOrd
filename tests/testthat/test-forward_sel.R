test_that("EO_forward_sel on dune RDA selects Management and Moisture", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                 transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                       permutations = 99, seed = 1, trace = FALSE)
  expect_s3_class(eo, "EO_forward_sel")
  expect_equal(eo$selected, c("Management", "Moisture"))
  expect_equal(eo$stop_reason, "p_exceeds_alpha")
  expect_equal(eo$engine, "rda")
  ## Global adjusted R2 matches the full model
  dh <- vegan::decostand(dune, method = "hellinger")
  full <- vegan::rda(dh ~ Management + A1 + Moisture, data = dune.env)
  expect_equal(eo$global_r2adj,
               vegan::RsquareAdj(full)$adj.r.squared, tolerance = 1e-8)
  expect_equal(eo$global_r2adj, 0.33735, tolerance = 1e-4)
  ## Steps: adjusted R2 non-decreasing, MC errors correct
  expect_true(all(diff(eo$steps$r2adj) >= 0))
  expect_equal(eo$steps$mc_se,
               sqrt(eo$steps$p_value * (1 - eo$steps$p_value) / 99))
  expect_s3_class(eo$final_model, "EO_rda")
  expect_equal(eo$final_model$terms_table$term,
               c("Management", "Moisture"))
})

test_that("EO_forward_sel agrees with vegan::ordiR2step on the dune set", {
  skip_if_not_installed("vegan")
  ## ordiR2step() refits via update(), which evaluates the stored
  ## call in the calling environment, so vegan must be attached here.
  suppressMessages(library(vegan))
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                 transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                       permutations = 99, seed = 1, trace = FALSE)
  dh <- vegan::decostand(dune, method = "hellinger")
  r0 <- vegan::rda(dh ~ 1, data = dune.env)
  scope <- vegan::rda(dh ~ Management + A1 + Moisture, data = dune.env)
  set.seed(1)
  st <- vegan::ordiR2step(r0, scope = stats::formula(scope),
                          permutations = 99, trace = FALSE)
  st_terms <- attr(stats::terms(stats::formula(st)), "term.labels")
  ## Same selected set (order may differ: different permutation draws)
  expect_equal(sort(eo$selected), sort(st_terms))
})

test_that("EO_forward_sel on dune dbRDA selects the same set", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_dbrda(dune, ~ 1, data = dune.env, distance = "bray",
                   permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                       permutations = 99, seed = 1, trace = FALSE)
  expect_equal(sort(eo$selected), c("Management", "Moisture"))
  expect_equal(eo$engine, "dbrda")
  expect_s3_class(eo$final_model, "EO_dbrda")
})

test_that("EO_forward_sel recovers the factorial truth, ignoring noise", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
  null <- EO_rda(sim$x, ~ 1, data = sim$env,
                 transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Irrigation + Fertiliser + N1 + N2,
                       permutations = 99, seed = 1, trace = FALSE)
  expect_equal(eo$selected, c("Irrigation", "Fertiliser"))
  expect_false(any(c("N1", "N2") %in% eo$selected))
  expect_equal(eo$stop_reason, "p_exceeds_alpha")
})

test_that("EO_forward_sel agrees with adespatial::forward.sel when available", {
  skip_if_not_installed("adespatial")
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                 transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                       permutations = 99, seed = 1, trace = FALSE)
  ## adespatial::forward.sel needs quantitative X: dummy-code the
  ## factors. The double criterion is mimicked with adjR2thresh set
  ## to the global adjusted R2.
  Y <- vegan::decostand(dune, method = "hellinger")
  X <- stats::model.matrix(~ Management + A1 + Moisture - 1,
                           data = dune.env)
  set.seed(1)
  fs <- suppressMessages(adespatial::forward.sel(
    Y, X, adjR2thresh = eo$global_r2adj, nperm = 99, alpha = 0.05,
    verbose = FALSE))
  selected_cols <- fs$variables
  ## No A1 column may be selected; at least one Management and one
  ## Moisture column must be selected.
  expect_false(any(grepl("^A1$", selected_cols)))
  expect_true(any(grepl("^Management", selected_cols)))
  expect_true(any(grepl("^Moisture", selected_cols)))
})

test_that("EO_forward_sel validates its arguments", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                 transform = "hellinger", permutations = 99, seed = 1)
  expect_error(EO_forward_sel(null, ~ 1, permutations = 99),
               "adds nothing")
  expect_error(EO_forward_sel(null, ~ Management, alpha = 1.5,
                              permutations = 99),
               "between 0 and 1")
  expect_error(EO_forward_sel(dune, ~ Management, permutations = 99),
               "must be an `EO_rda")
})
