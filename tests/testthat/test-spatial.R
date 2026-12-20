eo_spatial_fixture <- function() {
  xy <- cbind(x = c(0, 1, 2, 3, 0.2, 1.2, 2.1, 3.3, 0, 1, 2.2, 3.1),
              y = c(0, .1, 0, .2, 1, 1.3, 1.1, 1, 2.2, 2, 2.3, 2.1))
  rownames(xy) <- paste0("S", seq_len(nrow(xy)))
  y <- cbind(sp1 = seq_len(12) + 1, sp2 = rep(c(3, 6, 2), 4), sp3 = 2 + (seq_len(12) %% 5))
  rownames(y) <- rownames(xy)
  e <- cbind(soil = sin(seq_len(12)))
  rownames(e) <- rownames(xy)
  list(xy = xy, y = y, e = e)
}

test_that("spatial identity and geometry are checked before optional engine", {
  d <- eo_spatial_fixture()
  expect_error(EO_dbmem(unname(d$xy), "m"), "row names")
  expect_error(EO_dbmem(d$xy, "degrees"), "Cartesian")
  xy <- d$xy; xy[2, ] <- xy[1, ]
  expect_error(EO_dbmem(xy, "m"), "Duplicate")
  expect_error(EO_dbmem(d$xy, "m", threshold = 0), "positive")
  if (!requireNamespace("adespatial", quietly = TRUE))
    expect_error(EO_dbmem(d$xy, "m"), "optional package")
})

test_that("dbMEM delegates eigenvalues and span to adespatial", {
  skip_if_not_installed("adespatial")
  d <- eo_spatial_fixture()
  z <- EO_dbmem(d$xy, "m", autocor = "all")
  ref <- adespatial::dbmem(d$xy, thresh = z$threshold, MEM.autocor = "all", store.listw = TRUE)
  expect_equal(z$spectrum$eigenvalue, as.numeric(attr(ref, "values")), tolerance = 1e-8)
  expect_equal(unname(tcrossprod(z$basis)), unname(tcrossprod(as.matrix(ref))), tolerance = 1e-7)
  expect_identical(rownames(z$basis), rownames(d$xy))
  expect_equal(z$threshold, adespatial::give.thresh(stats::dist(d$xy)))
  expect_error(EO_dbmem(d$xy, "m", threshold = z$threshold / 2), "disconnected")
  expect_equal(nrow(EO_table(z)), ncol(z$basis))
  # Independent dense calculation of Moran I using the exact engine weights.
  w <- matrix(0, 12, 12)
  for (i in 1:12) w[i, z$weights$neighbours[[i]]] <- z$weights$weights[[i]]
  a <- z$basis[, 1] - mean(z$basis[, 1])
  expect_equal(z$spectrum$moran_I[1], as.numeric(12 / sum(w) * crossprod(a, w %*% a) / sum(a^2)))
  expect_s3_class(EO_plot_mem(z, "MEM1", lang = "pt"), "ggplot")
})

test_that("explicit spatial selection and partial RDA preserve the variance partition", {
  skip_if_not_installed("adespatial")
  d <- eo_spatial_fixture(); z <- EO_dbmem(d$xy, "m", autocor = "all")
  tab <- EO_spatial_screen(d$y, z, "hellinger")
  expect_true(all(diff(tab$r_squared) <= 0))
  expect_false("p_value" %in% names(tab))
  expect_error(EO_spatial_screen(d$y[12:1, ], z), "same order")
  expect_error(EO_spatial_rda(d$y, d$e, z, "missing"), "Select existing")
  expect_error(EO_spatial_rda(d$y, d$e[12:1, , drop = FALSE], z, "MEM1"), "matching")
  expect_error(EO_spatial_rda(d$y, z$basis[, 1, drop = FALSE], z, "MEM1"), "full joint")
  a <- EO_spatial_rda(d$y, d$e, z, "MEM1", "hellinger")
  y <- vegan::decostand(d$y, "hellinger"); s <- z$basis[, 1, drop = FALSE]
  re <- vegan::RsquareAdj(vegan::rda(y, d$e))$adj.r.squared
  rs <- vegan::RsquareAdj(vegan::rda(y, s))$adj.r.squared
  rj <- vegan::RsquareAdj(vegan::rda(y, cbind(d$e, s)))$adj.r.squared
  expect_equal(a$fractions$adj_r_squared, c(rj-rs, rj-re, re+rs-rj, 1-rj), tolerance = 1e-7)
  expect_equal(sum(EO_table(a)$adj_r_squared), 1)
  expect_equal(nrow(EO_table(a, "moran")), ncol(d$y))
  expect_equal(a$residual_df, 9)
  expect_false("p_value" %in% names(a$fractions))
})
