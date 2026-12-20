test_that("CAP trace equals independent Pillai trace and corrected MASS roots", {
  set.seed(42)
  X <- matrix(rnorm(60), 20, 3)
  g <- factor(rep(1:4, each = 5))
  X[, 1] <- X[, 1] + as.integer(g)
  f <- EO_cap(stats::dist(X), g, m = 2, m_max = 3, permutations = 19, seed = 3)
  Z <- f$pcoa$site_scores[, 1:2, drop = FALSE]
  pillai <- summary(stats::manova(Z ~ g), test = "Pillai")$stats["g", "Pillai"]
  expect_equal(f$trace_statistic, unname(pillai), tolerance = 1e-8)
  expect_true(all(f$permutation_null$m == 2))
  expect_equal(f$dimension_selection, "fixed")
  expect_true(is.finite(f$manova_pillai_p))
  expect_error(EO_cap(stats::dist(X), g, m = 1.5), "integer")
  expect_error(EO_cap(stats::dist(X), g, m_max = NA_real_), "integer")
})

test_that("CAP selected m is recomputed for both null statistics", {
  set.seed(31)
  X <- matrix(rnorm(48), 12, 4, dimnames = list(paste0("s", 1:12), NULL))
  g <- factor(rep(c("a", "b"), 6))
  audit <- EO_design_audit(site_id = rownames(X), design = "independent")
  plan <- EO_permutation_plan(audit, permutations = 11, seed = 7)
  f <- EO_cap(stats::dist(X), g, m_max = 3, permutations = plan)
  Z <- f$pcoa$site_scores
  for (i in seq_len(nrow(plan$indices))) {
    gp <- g[plan$indices[i, ]]
    acc <- vapply(1:3, function(k) EcoOrd:::eo_cap_candidate(Z[, seq_len(k), drop = FALSE], gp)$accuracy, numeric(1))
    k <- which.max(acc)
    expect_equal(f$permutation_null$m[i], k)
    expect_equal(f$permutation_null$loo_accuracy[i], acc[k])
    if (k == 1L) {
      expected <- summary(stats::lm(Z[, 1] ~ gp))$r.squared
    } else {
      expected <- summary(stats::manova(Z[, seq_len(k), drop = FALSE] ~ gp), test = "Pillai")$stats["gp", "Pillai"]
    }
    expect_equal(f$permutation_null$trace[i], unname(expected), tolerance = 1e-8)
  }
  expect_true(is.na(f$manova_pillai_p))
  expect_error(EO_cap(stats::dist(X[12:1, ]), g, m = 1, permutations = plan), "same order")
})

test_that("CAP exact and incomplete permutation outputs are distinct", {
  exact <- EcoOrd:::eo_cap_test("trace", 0.5, c(0.1, 0.5, 0.9), "exact")
  expect_equal(exact$p_value, 0.75)
  expect_equal(exact$mc_se, 0)
  bad <- EcoOrd:::eo_cap_test("trace", 0.5, c(0.1, NA, 0.9), "exact")
  expect_true(is.na(bad$p_value))
  expect_true(is.na(bad$mc_se))
  expect_equal(bad$n_failed, 1)
  expect_equal(bad$nperm, 2)
  expect_equal(bad$mode, "incomplete")
})

test_that("CAP rejects rank deficient training folds", {
  g <- factor(rep(c("a", "b"), each = 3))
  X <- cbind(c(0, 0, 1, 2, 2, 2), c(1, 1, 1, 3, 4, 5))
  expect_true(is.na(EcoOrd:::eo_cap_candidate(X, g)$accuracy))
})

test_that("CAP respects a complete blocked permutation plan", {
  X <- matrix(c(0, 1, 2.4, 4.1, 7, 11), ncol = 1,
              dimnames = list(paste0("s", 1:6), NULL))
  g <- factor(rep(c("a", "b"), 3))
  block <- factor(rep(1:3, each = 2))
  audit <- EO_design_audit(rownames(X), design = "blocked", block = block)
  plan <- EO_permutation_plan(audit, permutations = 99,
    control = permute::how(blocks = block), rationale = "within block exchange", seed = 9)
  f <- EO_cap(stats::dist(X), g, m = 1, permutations = plan)
  expect_equal(f$tests$nperm, rep(7L, 2))
  expect_equal(f$tests$mode, rep("exact", 2))
  expect_equal(f$tests$mc_se, c(0, 0))
  expect_true(all(f$permutation_null$m == 1L))
  expect_true(is.na(f$manova_pillai_p))
})
