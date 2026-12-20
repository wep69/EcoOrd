test_that("EO_cap on dune: m chosen by LOO accuracy, known values", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("ape")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
               distance = "bray", permutations = 99, seed = 1)
  expect_s3_class(eo, "EO_cap")
  ## LOO accuracy profile measured on dune (Lingoes PCoA)
  expect_equal(eo$accuracy_by_m$accuracy,
               c(0.4, 0.6, 0.6, 0.5, 0.5, 0.6, 0.6, 0.6, 0.8, 0.7))
  expect_equal(eo$m, 9)
  expect_equal(eo$loo_accuracy, 0.8)
  expect_equal(sum(eo$confusion), 20)
  expect_equal(sum(diag(eo$confusion)), 16)
  expect_equal(eo$tests$p_value[1],
               (1 + sum(eo$permutation_null$loo_accuracy >= eo$loo_accuracy)) / 100)
  expect_equal(eo$tests$mc_se[1],
               sqrt(eo$tests$p_value[1] * (1 - eo$tests$p_value[1]) / 99))
  expect_true(is.na(eo$manova_pillai_p))
  ## Canonical correlations from the LDA singular values
  ld <- MASS::lda(eo$pcoa$site_scores[, seq_len(eo$m)],
                  grouping = dune.env$Management)
  root <- ld$svd^2 * (nlevels(dune.env$Management) - 1) /
    (nrow(dune) - nlevels(dune.env$Management))
  expect_equal(eo$canonical_correlations,
               sqrt(root / (1 + root)), tolerance = 1e-8)
  expect_equal(eo$trace_statistic,
               sum(eo$canonical_correlations^2), tolerance = 1e-8)
  expect_true(grepl("NOT dbRDA", eo$method_note))
})

test_that("EO_cap (correction = 'none') matches the cmdscale + lda pipeline", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("ape")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
               distance = "bray", correction = "none",
               permutations = 99, seed = 1)
  ## Independent pipeline: stats::cmdscale() PCoA + MASS::lda() CV,
  ## as in BiodiversityR::CAPdiscrim().
  pts <- suppressWarnings(
    stats::cmdscale(vegan::vegdist(dune), k = 19, eig = TRUE)$points)
  acc <- vapply(seq_len(10), function(m) {
    ld <- MASS::lda(pts[, seq_len(m), drop = FALSE],
                    grouping = dune.env$Management, CV = TRUE, tol = 1e-25)
    mean(ld$class == dune.env$Management)
  }, numeric(1))
  expect_equal(eo$accuracy_by_m$accuracy, acc)
  expect_equal(eo$m, which.max(acc))
  expect_equal(eo$loo_accuracy, max(acc))
})

test_that("EO_cap matches BiodiversityR::CAPdiscrim when available", {
  skip_if_not_installed("BiodiversityR")
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
               distance = "bray", correction = "none",
               permutations = 99, seed = 1)
  cap <- suppressWarnings(suppressMessages(BiodiversityR::CAPdiscrim(
    dune ~ Management, data = dune.env, dist = "bray",
    mmax = 10, permutations = 0)))
  ## Same m-selection rule (smallest m with maximum LOO success) and
  ## the same PCoA engine family (cmdscale, add = FALSE).
  expect_equal(eo$m, cap$m)
  expect_equal(eo$loo_percent, cap$percent)
})

test_that("EO_cap recovers well-separated groups (factorial truth)", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
  eo <- EO_cap(sim$x, grouping = sim$env$group, distance = "bray",
               permutations = 99, seed = 1)
  expect_equal(eo$m, 2)
  expect_equal(eo$loo_accuracy, 1)
  expect_equal(sum(diag(eo$confusion)), 24)
  expect_lt(eo$tests$p_value[1], 0.05)
})

test_that("EO_cap with a fixed m and invalid grouping", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
  eo <- EO_cap(sim$x, grouping = sim$env$group, distance = "bray",
               m = 2, permutations = 99, seed = 1)
  expect_equal(eo$m, 2)
  expect_equal(eo$loo_accuracy, 1)
  expect_error(EO_cap(sim$x, grouping = rep("a", 24), distance = "bray"),
               "at least two levels")
  expect_error(EO_cap(sim$x, grouping = sim$env$group[1:10],
                       distance = "bray"),
               "one entry per site")
})
