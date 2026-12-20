test_that("EO_preflight reports known quantities on a known matrix", {
  skip_if_not_installed("vegan")
  x <- matrix(c(
    5, 0, 0, 0,
    0, 4, 0, 0,
    3, 3, 0, 0,
    0, 0, 6, 0,
    0, 0, 0, 7,
    2, 2, 2, 2
  ), nrow = 6, byrow = TRUE,
  dimnames = list(paste0("S", 1:6), paste0("Sp", 1:4)))
  ## decorana reports a known convergence warning on this short gradient.
  expect_warning(pf <- EO_preflight(x), "residual bigger than tolerance")
  expect_s3_class(pf, "EO_preflight")
  expect_equal(pf$n_sites, 6)
  expect_equal(pf$n_species, 4)
  ## 24 entries, 14 zeros -> 58.333...%
  expect_equal(pf$pct_zeros, 100 * 14 / 24)
  ## Species per site: 1, 1, 2, 1, 1, 4
  expect_equal(unname(pf$species_per_site[["min"]]), 1)
  expect_equal(unname(pf$species_per_site[["median"]]), 1)
  expect_equal(unname(pf$species_per_site[["max"]]), 4)
  ## Rare species: occur in < 5% of 6 sites, i.e. < 0.3 sites: none
  expect_equal(pf$n_rare, 0)
  ## Gradient length is finite and positive
  expect_true(is.finite(pf$gradient_length))
  expect_gt(pf$gradient_length, 0)
  ## Bray-Curtis PCoA of this matrix: number of negative eigenvalues
  expect_true(is.finite(pf$n_negative_bray) || is.na(pf$n_negative_bray))
  expect_true(nzchar(pf$recommendation))
})

test_that("EO_preflight counts rare species correctly", {
  skip_if_not_installed("vegan")
  set.seed(7)
  x <- matrix(rpois(20 * 10, lambda = 2), nrow = 20, ncol = 10)
  colnames(x) <- paste0("Sp", 1:10)
  ## Force species 10 to occur in exactly 1 site: zero it out in the
  ## first 20 rows and add a 21st site where it occurs. 1 of 21 sites
  ## is 4.76% < 5%, so it is rare.
  x[, 10] <- 0
  x <- rbind(x, rep(0, 10))
  x[21, 10] <- 3
  rownames(x) <- paste0("S", 1:21)
  pf <- EO_preflight(x)
  ## Sp10 occurs in 1 of 21 sites = 4.76% < 5% -> rare
  expect_true("Sp10" %in% pf$rare_species)
  expect_gte(pf$n_rare, 1)
})

test_that("EO_preflight on dune matches direct computation", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  pf <- EO_preflight(dune)
  expect_equal(pf$n_sites, 20)
  expect_equal(pf$n_species, 30)
  expect_equal(pf$pct_zeros, 100 * mean(dune == 0))
  ## Gradient length: DCA axis 1 of dune is about 3.7 SD
  expect_equal(pf$gradient_length,
               diff(range(matrix(vegan::decorana(dune)$rproj, nrow = 20)[, 1])),
               tolerance = 1e-8)
  ## 5 negative eigenvalues for Bray-Curtis PCoA of dune
  expect_equal(pf$n_negative_bray, 5)
  expect_match(pf$recommendation, "Bray-Curtis")
})

test_that("EO_preflight rejects invalid input", {
  expect_error(EO_preflight(matrix(c(1, NA, 2, 3, 4, 5), nrow = 3)), "missing")
  expect_error(EO_preflight(matrix(c(1, -1, 2, 3, 4, 5), nrow = 3)),
               "negative")
  expect_error(EO_preflight(matrix(1:4, nrow = 2)), "at least 3 sites")
})

test_that("print.EO_preflight runs", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  pf <- EO_preflight(dune)
  expect_output(print(pf), "pre-flight")
})
