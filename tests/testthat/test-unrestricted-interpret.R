test_that("DCA preserves legacy values and uses additive inertia only", {
  data(dune, package = "vegan")
  fit <- EO_dca(dune)
  ref <- vegan::decorana(dune)
  tab <- EO_table(fit)
  expect_equal(tab$eigenvalue, as.numeric(ref$evals))
  expect_equal(tab$additive_eigenvalue, as.numeric(vegan::eigenvals(ref, kind = "additive")))
  expect_equal(tab$pct_inertia, 100 * tab$additive_eigenvalue / fit$total_inertia)
  expect_true(all(is.na(tab$retained_broken_stick)))
  expect_true(all(is.na(tab$retained_kaiser_guttman)))
  z <- EO_interpret(fit, lang = "pt")
  expect_true(z$ordination$gradient$approximate_sd)
  expect_false(z$ordination$dimension3$justified)
  old <- fit; old$additive_eigenvalues <- NULL; old$rescaling <- NULL
  expect_true(all(is.na(EO_table(old)$pct_inertia)))
  expect_equal(EO_interpret(old)$ordination$gradient$category, "unavailable")
  expect_false(EO_interpret(EO_dca(dune, rescaling = 0))$ordination$gradient$approximate_sd)
})

test_that("CA reports criteria without claiming rarity or selecting axes", {
  data(dune, package = "vegan")
  fit <- EO_ca(dune)
  saved <- serialize(fit, NULL)
  z <- EO_interpret(fit, lang = "pt")
  expect_equal(z$ordination$axes, EO_table(fit))
  expect_equal(z$ordination$high_contribution_species, fit$rare_dominant)
  expect_true(any(grepl("não testa raridade", z$cautions, fixed = TRUE)))
  expect_identical(serialize(fit, NULL), saved)
  expect_equal(z$ordination, EO_interpret(fit, lang = "en")$ordination)
})

test_that("PCoA interprets actual spectral geometry before and after correction", {
  data(dune, package = "vegan")
  fit <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  z <- EO_interpret(fit)
  expect_equal(z$ordination$geometry$before, fit$geometry$before)
  expect_equal(z$ordination$geometry$after, fit$geometry$after)
  expect_equal(z$ordination$geometry$reconstruction_max_abs_error,
               fit$correction_effect$reconstruction_max_abs_error)
  expect_gt(z$ordination$geometry$before$negative_fraction_abs, 0)
  expect_equal(z$ordination$geometry$after$negative_fraction_abs, 0)
})

test_that("NMDS stress and 3D eligibility depend on scale and actual dimension", {
  # Synthetic stored diagnostics, not fitted ecological results.
  f <- structure(list(stress = .08, stress1_proportion = TRUE,
    stress_screen_comparable = TRUE, k = 3L, converged = TRUE,
    site_scores = matrix(0, 20, 3), n_best_repeated = 2L,
    stress_table = data.frame(k = 1:3, stress_median = c(.3,.16,.08))), class = "EO_nmds")
  z <- EO_interpret(f)
  expect_equal(z$ordination$stress$category, "low")
  expect_equal(z$ordination$stress$relative_median_reduction_pct, 50)
  expect_true(z$ordination$dimension3$justified)
  f$stress1_proportion <- FALSE
  expect_equal(EO_interpret(f)$ordination$stress$category, "unavailable")
  expect_false(EO_interpret(f)$ordination$dimension3$justified)
  f$stress1_proportion <- TRUE; f$stress_screen_comparable <- FALSE
  expect_true(is.na(EO_interpret(f)$ordination$stress$relative_median_reduction_pct))
  expect_false(EO_interpret(f)$ordination$dimension3$justified)
  f$stress_screen_comparable <- TRUE; f$site_scores <- matrix(0, 7, 3)
  expect_false(EO_interpret(f)$ordination$dimension3$justified)
  f$site_scores <- matrix(0, 20, 3); f$stress <- .13
  expect_false(EO_interpret(f)$ordination$dimension3$justified)
})

test_that("new NMDS objects record the default stress screening contract", {
  data(dune, package = "vegan")
  f <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 3, seed = 42)
  expect_true(f$stress1_proportion)
  expect_true(f$stress_screen_comparable)
  expect_equal(f$n_sites, nrow(dune))
  expect_false(EO_interpret(f)$ordination$dimension3$justified)
  expect_error(EO_plot_3d(f, axes = c(1,1,2)), "distinct positive")
})
