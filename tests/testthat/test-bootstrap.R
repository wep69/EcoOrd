test_that("EO_bootstrap sites context runs and returns the documented structure", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 29, seed = 1)
  expect_s3_class(bt, "EO_bootstrap")
  expect_equal(bt$B, 29L)
  expect_equal(bt$B.used + bt$B.failed, 29L)
  expect_equal(bt$B.used, 29L)
  expect_equal(bt$seed, 1)
  expect_equal(bt$context, "sites")
  expect_true(all(c("axis", "estimate", "boot_se", "lower", "upper",
                    "lower_percentile", "upper_percentile",
                    "lower_normal", "upper_normal",
                    "lower_bca", "upper_bca") %in% names(bt$ci_eigenvalues)))
  expect_equal(nrow(bt$ci_eigenvalues), 4L)
  expect_true(all(bt$ci_eigenvalues$lower <= bt$ci_eigenvalues$estimate))
  expect_true(all(bt$ci_eigenvalues$upper >= bt$ci_eigenvalues$estimate))
  expect_equal(nrow(bt$ci_scores), 20L * 4L)
  expect_true(all(c("site", "axis", "estimate", "boot_se", "n_used",
                    "lower", "upper") %in% names(bt$ci_scores)))
  expect_equal(dim(bt$boot_scores), c(29L, 20L, 4L))
  expect_equal(nrow(bt$procrustes), 29L)
  expect_true(all(bt$procrustes$ss >= 0))
  expect_true(all(bt$procrustes$correlation <= 1 + 1e-8))
  expect_equal(nrow(bt$alignment_flags), 29L * 4L)
  expect_true(all(c("axis", "cor", "flagged", "swapped") %in%
                    names(bt$alignment_flags)))
})

test_that("EO_bootstrap is reproducible with the same seed", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  b1 <- EO_bootstrap(eo, context = "sites", B = 19, seed = 42)
  b2 <- EO_bootstrap(eo, context = "sites", B = 19, seed = 42)
  expect_equal(b1$boot_eigenvalues, b2$boot_eigenvalues)
  expect_equal(b1$ci_eigenvalues, b2$ci_eigenvalues)
})

test_that("EO_bootstrap species context resamples species", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "species", B = 19, seed = 1)
  expect_equal(bt$B.used, 19L)
  expect_equal(dim(bt$species_indices), c(19L, 30L))
  expect_true(all(bt$species_indices >= 1 & bt$species_indices <= 30))
  ## All sites present in every species replicate.
  expect_true(all(bt$ci_scores$n_used == 19L))
})

test_that("EO_bootstrap species context refuses dissimilarity-only fits", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  d <- vegan::vegdist(dune, method = "bray")
  eo <- EO_pcoa(d, correction = "lingoes")
  expect_null(eo$x)
  expect_error(EO_bootstrap(eo, context = "species", B = 9, seed = 1),
               "community matrix")
})

test_that("EO_bootstrap strata context resamples within strata only", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  strata <- rep(c("A", "B"), each = 10)
  bt <- EO_bootstrap(eo, context = "strata", B = 19, strata = strata,
                     seed = 1)
  expect_equal(bt$B.used, 19L)
  ## Every replicate keeps 10 sites from each stratum.
  expect_true(all(rowSums(bt$indices <= 10) == 10))
  expect_true(all(rowSums(bt$indices > 10) == 10))
  expect_error(EO_bootstrap(eo, context = "strata", B = 9, seed = 1),
               "requires the `strata` argument")
})

test_that("EO_bootstrap residuals context works for RDA and dbRDA only", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  rd <- EO_rda(dune, ~ Management + A1, data = dune.env,
               transform = "hellinger", permutations = 99, seed = 1)
  bt <- EO_bootstrap(rd, context = "residuals", B = 19, seed = 1)
  expect_equal(bt$B.used, 19L)
  expect_true(all(is.finite(bt$ci_eigenvalues$estimate)))
  db <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                 distance = "bray", permutations = 99, seed = 1)
  bt2 <- EO_bootstrap(db, context = "residuals", B = 19, seed = 1)
  expect_equal(bt2$B.used, 19L)
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  expect_error(EO_bootstrap(eo, context = "residuals", B = 9, seed = 1),
               "only defined for")
  null_rd <- EO_rda(dune, ~ 1, data = dune.env, transform = "hellinger",
                    permutations = 99, seed = 1)
  expect_error(EO_bootstrap(null_rd, context = "residuals", B = 9, seed = 1),
               "intercept-only")
})

test_that("EO_bootstrap null context returns a null distribution with p_null", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  rd <- EO_rda(dune, ~ Management + A1, data = dune.env,
               transform = "hellinger", permutations = 99, seed = 1)
  bt <- EO_bootstrap(rd, context = "null", B = 29, type = "bca", seed = 1)
  expect_equal(bt$B.used, 29L)
  expect_true("p_null" %in% names(bt$ci_eigenvalues))
  expect_true(all(bt$ci_eigenvalues$p_null >= 0 &
                    bt$ci_eigenvalues$p_null <= 1))
  ## The observed first eigenvalue is far above its null distribution.
  expect_lt(bt$ci_eigenvalues$p_null[1], 0.2)
  expect_true(is.na(bt$ci_eigenvalues$lower_bca[1]))
  expect_match(bt$bca_note, "null")
})

test_that("EO_bootstrap refuses non-ordination objects with a clear error", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  cap <- EO_cap(dune, grouping = dune.env$Management, distance = "bray",
                permutations = 19, seed = 1)
  expect_error(EO_bootstrap(cap, B = 9, seed = 1), "accepts objects")
  pf <- EO_preflight(dune)
  expect_error(EO_bootstrap(pf, B = 9, seed = 1), "accepts objects")
})

test_that("EO_bootstrap works for NMDS, CA and DCA and reports stress", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  nm <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  bt <- EO_bootstrap(nm, context = "sites", B = 19, seed = 1)
  expect_equal(bt$B.used, 19L)
  expect_equal(nrow(bt$ci_eigenvalues), 0L)
  expect_false(is.null(bt$stress_distribution))
  expect_true(bt$stress_distribution$stress_median > 0)
  expect_true(bt$stress_distribution$stress_median < 0.3)
  ca <- EO_ca(dune)
  bt_ca <- EO_bootstrap(ca, context = "sites", B = 19, seed = 1)
  expect_equal(bt_ca$B.used, 19L)
  dc <- EO_dca(dune)
  bt_dc <- suppressWarnings(EO_bootstrap(dc, context = "sites", B = 19,
                                         seed = 1))
  expect_equal(bt_dc$B.used, 19L)
})

test_that("BCa intervals are finite and within plausible bounds", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 99, type = "bca", seed = 1)
  expect_equal(bt$B.used, 99L)
  expect_null(bt$bca_note)
  expect_true(all(is.finite(bt$ci_eigenvalues$lower_bca)))
  expect_true(all(is.finite(bt$ci_eigenvalues$upper_bca)))
  expect_true(all(bt$ci_eigenvalues$lower_bca <=
                    bt$ci_eigenvalues$estimate))
  expect_true(all(bt$ci_eigenvalues$upper_bca >=
                    bt$ci_eigenvalues$estimate))
  ## BCa width within 3x the percentile width (plausibility, not equality).
  w_bca <- bt$ci_eigenvalues$upper_bca - bt$ci_eigenvalues$lower_bca
  w_pct <- bt$ci_eigenvalues$upper_percentile -
    bt$ci_eigenvalues$lower_percentile
  expect_true(all(w_bca <= 3 * w_pct + 1e-8))
  expect_true(all(w_bca >= w_pct / 3 - 1e-8))
  ## BCa bounds stay inside the range of the bootstrap draws (with margin).
  draws <- bt$boot_eigenvalues
  expect_true(all(bt$ci_eigenvalues$lower_bca >=
                    apply(draws, 2, min) - 0.5))
  expect_true(all(bt$ci_eigenvalues$upper_bca <=
                    apply(draws, 2, max) + 0.5))
})

test_that("BCa is skipped with a note when B is too small", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, type = "bca", seed = 1)
  expect_true(all(is.na(bt$ci_eigenvalues$lower_bca)))
  expect_match(bt$bca_note, "99")
})

test_that("Procrustes alignment of identical configurations gives ss ~ 0", {
  skip_if_not_installed("vegan")
  set.seed(1)
  X <- matrix(rnorm(40), 20, 2)
  al <- EcoOrd:::eo_align_procrustes(X, X, seq_len(20), 1:2)
  expect_false(al$failed)
  expect_lt(al$ss, 1e-10)
  expect_gt(al$correlation, 1 - 1e-8)
  ## Reflection (sign flip) is also absorbed: ss ~ 0.
  Y <- X
  Y[, 2] <- -Y[, 2]
  al2 <- EcoOrd:::eo_align_procrustes(X, Y, seq_len(20), 1:2)
  expect_lt(al2$ss, 1e-10)
  ## A noisy configuration has ss well above 0 (Procrustes ss is not
  ## bounded by 1) and a correlation well below 1.
  Y3 <- X + matrix(rnorm(40, sd = 0.5), 20, 2)
  al3 <- EcoOrd:::eo_align_procrustes(X, Y3, seq_len(20), 1:2)
  expect_gt(al3$ss, 0.05)
  expect_lt(al3$correlation, 1)
  expect_equal(al3$correlation, sqrt(max(0, 1 -
    vegan::procrustes(X, Y3, symmetric = TRUE)$ss)), tolerance = 1e-10)
})
