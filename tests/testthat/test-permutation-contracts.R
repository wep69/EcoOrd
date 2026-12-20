test_that("blocked plans enumerate non-observed arrangements", {
  ids <- paste0("S", 1:6)
  block <- rep(1:3, each = 2)
  audit <- EO_design_audit(ids, design = "blocked", block = block)
  expect_error(EO_permutation_plan(audit), "explicit permutation control")
  expect_error(EO_permutation_plan(audit, control = permute::how(),
    rationale = "test"), "Unrestricted")
  ctrl <- permute::how(blocks = factor(block))
  plan <- EO_permutation_plan(audit, 99, ctrl, seed = 1,
    rationale = "Within-block randomized treatment")
  expect_equal(plan$n_possible, 8)
  expect_equal(plan$n_generated, 7)
  expect_equal(plan$n_unique, 7)
  expect_identical(plan$mode, "exact")
  expect_true(all(apply(plan$indices, 1, function(i) all(block[i] == block))))
  expect_false(any(apply(plan$indices, 1, function(i) all(i == 1:6))))
  expect_false(plan$exchangeability_certified)
  expect_error(EcoOrd:::eo_perm_arg(plan, 6, rev(ids)), "same order")
  expect_error(EcoOrd:::eo_perm_arg(plan, 6, ids, block), "not both")
  expect_equal(EcoOrd:::eo_perm_se(.25, 7, plan), 0)
  expect_true(is.na(EcoOrd:::eo_perm_se(.25, NA_integer_, plan)))
})

test_that("explicit plan matches vegan and reports actual count", {
  ids <- paste0("S", 1:6)
  block <- rep(1:3, each = 2)
  x <- matrix(c(1, 5, 2, 8, 4, 9, 8, 1, 6, 2, 5, 3), 6,
              dimnames = list(ids, c("A", "B")))
  dat <- data.frame(group = factor(rep(c("A", "B"), 3)), row.names = ids)
  plan <- EO_permutation_plan(EO_design_audit(ids, design = "blocked", block = block),
    99, permute::how(blocks = factor(block)), seed = 1, rationale = "Paired randomization")
  fit <- EO_test("permanova", formula = x ~ group, data = dat, permutations = plan)
  ref <- vegan::adonis2(x ~ group, data = dat, permutations = plan$indices)
  expect_equal(fit$p_value, ref["Model", "Pr(>F)"])
  expect_equal(fit$nperm, 7L)
  expect_equal(fit$nperm_requested, 99L)
  expect_equal(fit$mc_se, 0)
  expect_identical(fit$permutation_mode, "exact")
  rd <- EO_rda(x, ~ group, dat, permutations = plan)
  expect_equal(rd$global_test$nperm, 7L)
  expect_equal(rd$global_test$mc_se, 0)
  expect_error(EO_test("permanova", formula = x ~ group, data = dat,
    permutations = plan, strata = block), "not both")
})

test_that("null distribution counts are not replaced with requests", {
  tab <- data.frame(F = c(1, 2), row.names = c("a", "b"))
  attr(tab, "F.perm") <- cbind(c(1, 2, 3), c(NA, NA, NA))
  expect_equal(EcoOrd:::eo_anova_nperm(tab, row = "a"), 3L)
  expect_true(is.na(EcoOrd:::eo_anova_nperm(tab, row = "b")))
  expect_true(is.na(EcoOrd:::eo_anova_nperm(data.frame(F = 1))))
  expect_true(is.na(EcoOrd:::eo_null_nperm(c(1, NA))))
  expect_equal(EcoOrd:::eo_perm_se(.2, 3), sqrt(.2 * .8 / 3))
})

test_that("a sampled plan is reproducible and does not certify independence", {
  audit <- EO_design_audit(paste0("S", 1:12))
  a <- EO_permutation_plan(audit, 19, seed = 31)
  b <- EO_permutation_plan(audit, 19, seed = 31)
  expect_identical(a$indices, b$indices)
  expect_identical(a$mode, "monte_carlo")
  expect_false(a$exchangeability_certified)
})
