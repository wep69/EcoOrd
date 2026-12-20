test_that("partial RDA and CCA inertia closes and denominators are distinct", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  for (f in list(EO_rda(dune, ~ Management + Condition(A1), dune.env, permutations=19, seed=2),
                 EO_cca(dune, ~ Management + Condition(A1), dune.env, permutations=19, seed=2))) {
    z <- EO_interpret(f, lang="pt")$ordination
    expect_equal(sum(z$inertia$inertia), f$fit$tot.chi, tolerance=1e-8)
    expect_equal(z$inertia$inertia[1], f$fit$pCCA$tot.chi)
    expect_equal(z$r2_total, f$fit$CCA$tot.chi/f$fit$tot.chi)
    expect_equal(z$r2_after_conditioning, f$fit$CCA$tot.chi/(f$fit$tot.chi-f$fit$pCCA$tot.chi))
    expect_equal(EO_table(f,"inertia"), z$inertia)
    expect_equal(sum(z$axes$pct_constrained),100,tolerance=1e-7)
    expect_equal(z$axes$eigenvalue,as.numeric(f$fit$CCA$eig))
  }
})

test_that("explicit tests use vegan marginal and axis hypotheses and preserve the fit", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  f <- EO_rda(dune, ~ Management + A1, dune.env, permutations=19, seed=2)
  plan <- EO_permutation_plan(EO_design_audit(rownames(f$x)),19,seed=4)
  z <- EO_constrained_diagnostics(f,plan,seed=5)
  expect_identical(z$fit, f$fit)
  expect_identical(z$terms_table,f$terms_table)
  a <- stats::anova(f$fit,by="margin",permutations=plan$indices)
  t <- z$constrained_diagnostics$tests$marginal_terms
  expect_equal(t$p_value,as.numeric(a[t$hypothesis,"Pr(>F)"]))
  expect_equal(t$p_adjusted,stats::p.adjust(t$p_value,"holm"))
  expect_true(all(c("global","sequential_terms","marginal_terms","axes") %in% names(z$constrained_diagnostics$tests)))
  expect_equal(EO_table(z,"inference"),EO_interpret(z)$tests)
  expect_identical(EO_constrained_diagnostics(z),z)
})

test_that("CCA adjusted R2 is an explicitly requested engine estimate", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  f <- EO_cca(dune, ~ Management + Condition(A1), dune.env, permutations=19, seed=1)
  expect_true(is.na(f$adj_r_squared))
  plan <- EO_permutation_plan(EO_design_audit(rownames(f$x)),19,seed=4)
  z <- EO_constrained_diagnostics(f,plan,seed=5)
  ref <- vegan::RsquareAdj(f$fit, permutations=plan$indices)
  expect_equal(z$adj_r_squared,ref$adj.r.squared)
  expect_true(is.na(z$constrained_diagnostics$r2_permutations_effective))
  expect_equal(z$constrained_diagnostics$r2_adjustment,"vegan_permutation")
})

test_that("indefinite dbRDA suppresses constrained retention and 3D", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  f <- suppressWarnings(EO_dbrda(dune, ~ Management + A1, dune.env, correction="none", permutations=19, seed=2))
  z <- EO_interpret(f)$ordination
  expect_true(all(is.na(z$axes$broken_stick_pct)))
  expect_false(z$dimension3$justified)
  expect_gt(z$spectrum$n_negative,0)
})
