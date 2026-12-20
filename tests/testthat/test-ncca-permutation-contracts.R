test_that("corrected NCCA fixed-budget null counts ties and avoids zero", {
  loop <- EcoOrd:::eo_ncca_perm_loop
  a <- loop(1, function(i) 0, 19L, .001, 1L, 5L)
  expect_equal(a$p_value, 1/20)
  expect_equal(a$nperm_done, 19L)
  expect_equal(a$nperm_failed, 0L)
  expect_false(a$early_stop)
  expect_equal(a$mc_se, sqrt(.05*.95/19))
  b <- loop(1, function(i) 1, 19L, .001, 1L, 5L)
  expect_equal(b$p_value, 1)
  expect_equal(b$count, 19L)
})

test_that("NCCA invalid draws withhold inference and are audited", {
  loop <- EcoOrd:::eo_ncca_perm_loop
  expect_warning(a <- loop(1, function(i) Inf, 3L, .001, 1L, 5L), "withheld")
  expect_equal(a$nperm_failed, 3L)
  expect_true(is.na(a$p_value) && is.na(a$mc_se))
  expect_warning(b <- loop(1, function(i) stop("failed fit"), 3L, .001, 1L, 5L), "withheld")
  expect_match(b$errors[1], "failed fit")
  expect_warning(c <- loop(Inf, function(i) 1, 3L, .001, 1L, 5L), "withheld")
  expect_true(is.na(c$p_value))
})

test_that("NCCA historical zero frequency is separated from calibrated output", {
  a <- EcoOrd:::eo_ncca_perm_loop(1, function(i) 0, 19L, .001, 1L, 5L, "legacy")
  expect_equal(a$legacy_frequency, 0)
  expect_equal(a$legacy_mc_se, 0)
  expect_true(is.na(a$p_value) && is.na(a$mc_se))
  expect_true(a$early_stop)
  expect_error(EcoOrd:::eo_ncca_nperm(3.5), "positive integer")
})

test_that("NCCA audited exact plans use effective count and site order", {
  ids <- paste0("S", 1:6)
  block <- rep(1:3, each = 2)
  plan <- EO_permutation_plan(EO_design_audit(ids, design = "blocked", block = block),
    99, control = permute::how(blocks = factor(block)), seed = 2,
    rationale = "Within-block randomization")
  a <- EcoOrd:::eo_ncca_perm_loop(1, function(i) 0, plan, .001, 1L, 6L, ids = ids)
  expect_equal(a$p_value, 1/8)
  expect_equal(a$mc_se, 0)
  expect_identical(a$mode, "exact")
  expect_equal(a$nperm_done, 7L)
  expect_error(EcoOrd:::eo_ncca_perm_loop(1, function(i) 0, plan, .001, 1L, 6L,
    ids = rev(ids)), "site IDs")
})

test_that("identity refit reproduces the observed statistic with frozen CV folds", {
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  fit <- EO_cca_nonlinear(sim$x, ~ x1+x2, env, nperm = 0, seed = 1)
  cp <- EcoOrd:::eo_ncca_null_fit(fit$x, as.matrix(env), fit)
  expect_false(cp$no_selection)
  expect_equal(cp$var_explained, fit$var_explained, tolerance = 1e-10)
  expect_equal(cp$var_total, fit$tot_variance, tolerance = 1e-10)
  cp0 <- EcoOrd:::eo_ncca_core(fit$x, as.matrix(env), fit$functions, 1e-14,
    fit$lambda_choice, fit$nfolds, folds = fit$cv_folds, null_refit = TRUE, strict = TRUE)
  expect_true(cp0$no_selection)
  expect_equal(cp0$var_explained, 0)
})
