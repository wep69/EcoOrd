test_that("EO_plot_3d is justified for dune PCoA (axis 3: 9.1%)", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("plotly")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot_3d(eo, group = dune.env$Management)
  expect_s3_class(p, "EO_plot_3d")
  expect_s3_class(p, "plotly")
  expect_true(!is.null(EO_plot_alt_text(p)))
  expect_true(grepl("9.1%", EO_plot_alt_text(p)))
  built <- plotly::plotly_build(p)
  expect_equal(length(built$x$data), 4) # one trace per Management level
  expect_equal(built$x$data[[1]]$type, "scatter3d")
  expect_equal(sum(vapply(built$x$data, function(t) length(t$x), integer(1))),
               20)
  just <- attr(p, "eo_justification")
  expect_true(isTRUE(just$justified))
  expect_equal(round(just$pct3, 1), 9.1)
})

test_that("EO_plot_3d refuses an unjustified 3D plot (dune dbRDA)", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  edb <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray")
  ## Axis 3 carries 4.27% of the inertia, below 5%, and is not retained
  ## by broken-stick (10.78%).
  err <- expect_error(EO_plot_3d(edb), "not justified")
  expect_s3_class(err, "EO_plot3d_not_justified")
  expect_true(grepl("4.27%", conditionMessage(err)))
  expect_true(grepl("10.78%", conditionMessage(err)))
  ## With require_justification = FALSE it warns (same class) and draws.
  p <- NULL
  expect_warning(
    p <- EO_plot_3d(edb, require_justification = FALSE, interactive = FALSE),
    class = "EO_plot3d_not_justified")
  expect_s3_class(p, "ggplot")
})

test_that("EO_plot_3d static fallback encodes axis 3 as point size", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot_3d(eo, group = dune.env$Management, interactive = FALSE)
  expect_s3_class(p, "ggplot")
  expect_true(grepl("Static fallback", p$labels$caption))
  expect_true(grepl("point size proportional", EO_plot_alt_text(p)))
  built <- ggplot2::ggplot_build(p)
  pts <- built$data[[1]]
  expect_equal(nrow(pts), 20)
  expect_true(length(unique(pts$size)) > 1)
})

test_that("EO_plot_3d works for NMDS k = 3 and refuses NMDS k = 2", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("plotly")
  data(dune, package = "vegan")
  en3 <- EO_nmds(dune, distance = "bray", k = 3, nstarts = 5, seed = 1)
  p <- EO_plot_3d(en3)
  expect_s3_class(p, "plotly")
  just <- attr(p, "eo_justification")
  expect_true(isTRUE(just$justified))
  expect_lt(just$stress3, 0.10)
  en2 <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  expect_error(EO_plot_3d(en2), "refit with k = 3")
})

test_that("EO_plot_3d saves as HTML with an .alt.txt sidecar", {
  skip_if_not_installed("vegan")
  skip_if_not_installed("plotly")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot_3d(eo)
  f <- file.path(tempdir(), "eo-test-3d.html")
  alt_f <- sub("\\.html$", ".alt.txt", f)
  if (file.exists(alt_f)) file.remove(alt_f)
  EO_save_plot(p, f)
  expect_true(file.exists(f))
  expect_true(file.exists(alt_f))
  expect_identical(readLines(alt_f), EO_plot_alt_text(p))
  expect_error(EO_save_plot(p, file.path(tempdir(), "eo-test-3d.png")),
               "\\.html")
})
