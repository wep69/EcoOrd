test_that("symmetric Procrustes concordance is invariant to units and order", {
  X <- cbind(c(-2, 0, 1, 4, 6), c(1, 3, -1, 2, 0))
  Y <- X + cbind(c(1, -1, 0, 0, 1), c(0, 2, -1, 0, -1))
  f <- EcoOrd:::eo_procrustes_cor
  r <- f(X, Y)
  expect_true(r > 0 && r < 1)
  expect_equal(r, f(Y, X), tolerance = 1e-10)
  expect_equal(r, f(100 * X, sweep(Y / 100, 2, c(50, 20), "+")),
               tolerance = 1e-10)
  expect_equal(r, sqrt(max(0, 1 - vegan::procrustes(X, Y, symmetric = TRUE)$ss)),
               tolerance = 1e-10)
  expect_true(is.na(f(X, matrix(1, nrow(X), ncol(X)))))
})

test_that("bootstrap alignment restores the sampled reference centroid", {
  X <- cbind(c(-2, 0, 1, 4, 6), c(1, 3, -1, 2, 0))
  rows <- c(1, 2, 2, 4, 5)
  target <- X[rows, , drop = FALSE]
  Q <- matrix(c(0, 1, 1, 0), 2)
  Y <- sweep(3 * target %*% Q, 2, c(40, -20), "+")
  a <- EcoOrd:::eo_align_procrustes(X, Y, rows, 1:2)
  expect_false(a$failed)
  expect_equal(unname(a$aligned), unname(target), tolerance = 1e-10)
  expect_equal(a$correlation, 1, tolerance = 1e-10)
  expect_equal(a$ss, 0, tolerance = 1e-10)
  bad <- cbind(Y[, 1], Y[, 1])
  expect_true(EcoOrd:::eo_align_procrustes(X, bad, rows, 1:2)$failed)
})

test_that("PCoA correction reconstructs all distances and reports spectrum", {
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, "bray")
  raw <- EO_pcoa(d)
  ling <- EO_pcoa(d, correction = "lingoes")
  cai <- suppressWarnings(EO_pcoa(d, correction = "cailliez"))
  expect_gt(raw$geometry$before$negative_fraction_abs, 0)
  expect_equal(ling$geometry$after$n_negative, 0L)
  expect_equal(cai$geometry$after$n_negative, 0L)
  expect_identical(ling$correction_applied, "lingoes")
  expect_identical(cai$correction_applied, "cailliez")
  expect_equal(as.numeric(stats::dist(ling$site_scores)),
               sqrt(as.numeric(d)^2 + 2 * ling$correction_constant), tolerance = 1e-6)
  expect_equal(as.numeric(stats::dist(cai$site_scores)),
               as.numeric(d) + cai$correction_constant, tolerance = 1e-6)
  tab <- EO_table(raw)
  expect_equal(tab$pct_inertia, raw$pct_inertia)
  expect_true(all(is.na(tab$broken_stick_pct[tab$eigenvalue <= 0])))
})

test_that("PCoA does not invent a correction for Euclidean or zero distances", {
  X <- cbind(1:5, c(2, 5, 3, 1, 4))
  e <- EO_pcoa(stats::dist(X), correction = "lingoes")
  expect_identical(e$correction_applied, "none")
  expect_equal(e$correction_constant, 0)
  expect_error(EO_pcoa(stats::dist(matrix(0, 4, 2))), "nonzero dissimilarities")
})

test_that("dbRDA marks imaginary axes and does not justify 3D by signed shares", {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  f <- suppressWarnings(EO_dbrda(dune, ~ Management + A1, data = dune.env,
                                 correction = "none", permutations = 19, seed = 4))
  expect_gt(f$geometry$fitted$n_negative, 0)
  expect_true(all(is.na(EO_table(f)$broken_stick_pct)))
  expect_false(EcoOrd:::eo_justify_3d(f)$justified)
  expect_error(EO_bootstrap(f, context = "residuals", B = 19), "Euclidean coordinates")
  expect_s3_class(EO_dist_heatmap(f), "ggplot")
})

test_that("dbRDA refits keep square-root distance settings", {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  f <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                correction = "lingoes", sqrt.dist = TRUE, permutations = 19, seed = 4)
  expect_true(f$sqrt_distance)
  refit <- EcoOrd:::eo_refit(f, data_new = f$data, dist_new = f$Y)
  expect_equal(refit$eigenvalues, as.numeric(f$eigenvalues_constrained), tolerance = 1e-8)
  expect_error(EO_bootstrap(f, context = "residuals", B = 19), "sqrt.dist")
})
