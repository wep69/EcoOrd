test_that("EO_table works for the Phase 3 classes", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo_dbrda <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                       distance = "bray", permutations = 99, seed = 1)
  tab <- EO_table(eo_dbrda)
  expect_equal(nrow(tab),
               length(eo_dbrda$eigenvalues_constrained) +
                 length(eo_dbrda$eigenvalues_unconstrained))
  expect_equal(as.numeric(tab$eigenvalue[1]),
               as.numeric(eo_dbrda$eigenvalues_constrained[1]),
               tolerance = 1e-8)
  eo_rda <- EO_rda(dune, ~ Management + A1, data = dune.env,
                   transform = "hellinger", permutations = 99, seed = 1)
  tab_r <- EO_table(eo_rda)
  expect_equal(as.numeric(tab_r$eigenvalue[1]),
               as.numeric(eo_rda$eigenvalues_constrained[1]),
               tolerance = 1e-8)
  sp_tab <- EO_table(eo_rda, what = "species")
  expect_true(all(c("species", "axis", "ctr", "cos2") %in% names(sp_tab)))
  eo_cap <- EO_cap(dune, grouping = dune.env$Management,
                   distance = "bray", permutations = 99, seed = 1)
  expect_equal(EO_table(eo_cap), eo_cap$accuracy_by_m)
  eo_vp <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
                      permutations = 99, seed = 1)
  expect_equal(EO_table(eo_vp), eo_vp$fractions)
  null <- EO_rda(dune, ~ 1, data = dune.env,
                 transform = "hellinger", permutations = 99, seed = 1)
  eo_fs <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                          permutations = 99, seed = 1, trace = FALSE)
  expect_equal(EO_table(eo_fs), eo_fs$steps)
  expect_error(EO_table(eo_dbrda, what = "species"),
               "not available for dbRDA")
})
