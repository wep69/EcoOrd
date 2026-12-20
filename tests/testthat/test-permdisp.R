test_that("dispersion matches vegan on the same explicit permutation indices", {
  set.seed(123)
  x <- matrix(stats::runif(36), 12, 3, dimnames = list(paste0("s", 1:12), NULL))
  d <- stats::dist(x)
  g <- factor(rep(1:3, each = 4))
  plan <- EO_permutation_plan(EO_design_audit(rownames(x)), 39, seed = 8)
  z <- EO_permdisp(d, g, type = "centroid", permutations = plan)
  ref <- vegan::betadisper(d, g, type = "centroid")
  rp <- vegan::permutest(ref, permutations = plan$indices, parallel = 1)
  expect_equal(z$sites$dispersion, unname(ref$distances))
  expect_equal(z$p_value, unname(rp$tab[1, "Pr(>F)"]))
  expect_equal(z$nperm, nrow(plan$indices))
  expect_equal(z$mc_se, sqrt(z$p_value * (1-z$p_value)/z$nperm))
  expect_equal(EO_table(z, "groups")$n, rep(4L, 3))
  expect_s3_class(EO_test("permdisp", d, grouping = g, permutations = plan), "EO_permdisp")
  expect_error(EO_permdisp(stats::dist(x[12:1, ]), g, permutations = plan), "site IDs")
})

test_that("joint tests use the same geometry and retain separate interpretations", {
  set.seed(91)
  x <- matrix(stats::rpois(72, 10), 12, 6, dimnames = list(paste0("s", 1:12), NULL))
  g <- factor(rep(1:3, each = 4))
  z <- EO_permanova_diagnostic(x, g, sqrt.dist = TRUE, add = "lingoes",
    permutations = 39, seed = 2, lang = "pt")
  expect_equal(z$dispersion$permutation_plan$indices, z$permutation_plan$indices)
  expect_equal(EO_table(z)$test, c("PERMANOVA", "PERMDISP"))
  expect_match(paste(z$interpretation, collapse = " "), "preteste")
  ref <- vegan::adonis2(z$dispersion$distance ~ g, permutations = z$permutation_plan$indices,
                        sqrt.dist = TRUE, add = "lingoes")
  expect_equal(z$p_value, unname(ref[1, "Pr(>F)"]))
  expect_equal(z$joint_table$R2[1], unname(ref[1, "R2"]))
  p <- EO_plot_dispersion(z, lang = "pt")
  expect_s3_class(p, "ggplot")
  expect_match(EO_plot_alt_text(p), "Dispersão")
  expect_silent(ggplot2::ggplot_build(p))
})

test_that("singleton and degenerate group dispersion are handled explicitly", {
  x <- matrix(c(0, 2, 4, 6, 8, 10), ncol = 1)
  d <- stats::dist(x)
  expect_error(EO_permdisp(d, c(1, 2, 2, 2, 2, 2)), "at least two")
  expect_error(EO_permdisp(d, rep(1:2, each = 3), alpha = 1), "alpha")
  z <- EO_permdisp(d, rep(1:3, each = 2), type = "centroid", permutations = 19, seed = 2)
  expect_true(z$degenerate)
  expect_true(is.na(z$p_value))
  expect_true(is.na(z$mc_se))
})

test_that("complete blocked enumeration has no Monte Carlo sampling error", {
  x <- matrix(c(0, 3, 2, 8, 6, 9, 5, 1, 4, 7, 2, 10), 6, 2,
    dimnames = list(paste0("s", 1:6), NULL))
  g <- factor(rep(1:2, 3))
  block <- rep(1:3, each = 2)
  plan <- EO_permutation_plan(EO_design_audit(rownames(x), design = "blocked", block = block),
    permutations = 99, control = permute::how(blocks = factor(block)), seed = 1,
    rationale = "Example of restricted enumeration, not exchangeability certification")
  z <- EO_permdisp(stats::dist(x), g, permutations = plan, type = "centroid")
  expect_equal(plan$n_generated, 7)
  expect_equal(z$permutation_mode, "exact")
  expect_equal(z$mc_se, 0)
  expect_false(plan$exchangeability_certified)
})
