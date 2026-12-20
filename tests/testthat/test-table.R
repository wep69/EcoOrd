test_that("EO_table PCoA: percentages sum to 100 over positive axes", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "none")
  tab <- EO_table(eo)
  expect_equal(nrow(tab), length(eo$eigenvalues))
  pos <- eo$eigenvalues > sqrt(.Machine$double.eps)
  ## Percentages over the positive eigenvalues sum to 100
  expect_equal(sum(tab$pct_inertia[pos]), 100, tolerance = 1e-6)
  ## Broken-stick percentages decrease and sum to 100
  expect_true(all(diff(tab$broken_stick_pct[pos]) < 0))
  expect_equal(sum(tab$broken_stick_pct[pos]), 100, tolerance = 1e-6)
  expect_true(all(is.na(tab$broken_stick_pct[!pos])))
  expect_true(all(tab$pct_inertia[!pos] == 0))
  ## Axis 1 is retained by both criteria on dune
  expect_true(tab$retained_broken_stick[1])
  expect_true(tab$retained_kaiser_guttman[1])
})

test_that("EO_table CA: percentages sum to 100 and criteria behave", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  tab <- EO_table(eo)
  expect_equal(sum(tab$pct_inertia), 100, tolerance = 1e-6)
  expect_equal(sum(tab$broken_stick_pct), 100, tolerance = 1e-6)
  expect_true(all(diff(tab$broken_stick_pct) < 0))
  ## Eigenvalues decrease; retained flags are monotone in the sense that
  ## a retained axis cannot follow a non-retained one under broken-stick
  expect_true(all(diff(as.integer(tab$retained_broken_stick)) <= 0))
  expect_equal(tab$eigenvalue, unname(eo$eigenvalues), tolerance = 1e-8)
})

test_that("EO_table species: contributions per axis sum to 1", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  sp <- EO_table(eo, what = "species")
  expect_equal(nrow(sp), 30 * 2) ## 30 species x 2 axes
  expect_true(all(c("species", "axis", "ctr", "cos2") %in% names(sp)))
  for (ax in unique(sp$axis)) {
    expect_equal(sum(sp$ctr[sp$axis == ax]), 1, tolerance = 1e-8)
  }
  ## DCA species table has the same structure
  eo_dca <- EO_dca(dune)
  sp_dca <- EO_table(eo_dca, what = "species")
  expect_equal(nrow(sp_dca), 30 * 2)
  for (ax in unique(sp_dca$axis)) {
    expect_equal(sum(sp_dca$ctr[sp_dca$axis == ax]), 1, tolerance = 1e-8)
  }
})

test_that("EO_table NMDS returns the stress table", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  tab <- EO_table(eo)
  expect_equal(tab, eo$stress_table)
})

test_that("EO_table rejects unsupported combinations", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "none")
  expect_error(EO_table(eo, what = "species"), "not available for PCoA")
  expect_error(EO_table(list()), "No `EO_table\\(\\)` method")
  expect_error(EO_table(EO_ca(dune), what = "foo"),
               "'arg' should be one of")
})
