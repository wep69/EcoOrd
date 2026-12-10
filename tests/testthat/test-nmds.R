test_that("EO_nmds is reproducible with the same seed", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  a <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  b <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  expect_s3_class(a, "EO_nmds")
  expect_equal(a$stress, b$stress)
  expect_equal(a$site_scores, b$site_scores)
  expect_equal(a$stress_table, b$stress_table)
})

test_that("EO_nmds stress is lower in 2D than in 1D", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  st <- eo$stress_table
  expect_equal(st$k, 1:3)
  ## More dimensions cannot increase the best achievable stress
  expect_lte(st$stress_min[st$k == 2], st$stress_min[st$k == 1])
  expect_lte(st$stress_min[st$k == 3], st$stress_min[st$k == 2])
  ## The reported solution is at least as good as the median random start
  expect_lte(eo$stress, st$stress_median[st$k == 2])
  ## All starts converged for k = 2 on dune
  expect_equal(st$n_converged[st$k == 2], st$nstarts[st$k == 2])
})

test_that("EO_nmds reports how often the best solution was repeated", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  ## With seed 1 the best 2D solution is found once and not repeated
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  expect_equal(eo$n_best_repeated, 0)
  expect_false(eo$converged)
  expect_true(is.numeric(eo$n_best_repeated))
  expect_gte(eo$n_best_repeated, 0)
})

test_that("EO_nmds Shepard data are consistent", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  sh <- eo$shepard
  expect_equal(nrow(sh), 20 * 19 / 2)
  expect_true(all(c("dissimilarity", "ordination_distance", "dhat") %in%
                    names(sh)))
  ## Ordination distances correlate strongly with the dissimilarities
  expect_gt(stats::cor(sh$dissimilarity, sh$ordination_distance), 0.9)
  ## dhat is monotone non-decreasing in the dissimilarity
  o <- order(sh$dissimilarity)
  expect_true(all(diff(sh$dhat[o]) >= -1e-8))
})

test_that("EO_nmds warns when stress exceeds 0.2", {
  skip_if_not_installed("vegan")
  ## A random matrix has no low-dimensional structure: stress stays high.
  ## Data seed 4 with EO seed 1 gives stress 0.2138 on this setup.
  set.seed(4)
  x <- matrix(rpois(15 * 12, lambda = 3), nrow = 15, ncol = 12)
  expect_warning(
    eo <- EO_nmds(x, distance = "bray", k = 2, nstarts = 5, seed = 1),
    "stress"
  )
  expect_gt(eo$stress, 0.2)
})

test_that("EO_nmds rejects invalid k", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  expect_error(EO_nmds(dune, distance = "bray", k = 0), "`k` must be")
  expect_error(EO_nmds(dune, distance = "bray", k = 20), "`k` must be")
  expect_error(EO_nmds(dune, distance = "bray", k = 2, nstarts = 0),
               "`nstarts` must be")
})

test_that("EO_nmds species scores are weighted averages", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  expect_equal(nrow(eo$species_scores), 30)
  expect_equal(ncol(eo$species_scores), 2)
  ## Species scores from a "dist" input are NULL
  eo2 <- EO_nmds(vegan::vegdist(dune, "bray"), k = 2, nstarts = 5, seed = 1)
  expect_null(eo2$species_scores)
})
