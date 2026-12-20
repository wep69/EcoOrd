test_that("EO_plot returns a ggplot with axis percentages and alt text", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  expect_s3_class(p, "ggplot")
  expect_identical(p$labels$x, "PCoA 1 (29.5%)")
  expect_identical(p$labels$y, "PCoA 2 (18.2%)")
  alt <- EO_plot_alt_text(p)
  expect_true(is.character(alt) && nchar(alt) > 50)
  expect_true(grepl("29.5%", alt))
  expect_true(grepl("BF, HF, NM, SF", alt))
  ## Alt text survives adding a layer with `+`.
  expect_identical(EO_plot_alt_text(p + ggplot2::ggtitle("t")), alt)
  ## Groups keep the Okabe-Ito colours in order.
  built <- ggplot2::ggplot_build(p)
  cols <- unique(built$data[[length(built$data)]]$colour)
  expect_true("#0072B2" %in% cols)
})

test_that("EO_plot works for all seven ordination classes", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  objs <- list(
    pcoa = EO_pcoa(dune, distance = "bray", correction = "lingoes"),
    nmds = EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1),
    ca = EO_ca(dune),
    dca = EO_dca(dune),
    dbrda = EO_dbrda(dune, ~ Management + A1, data = dune.env,
                     distance = "bray"),
    cap = EO_cap(dune, grouping = dune.env$Management, distance = "bray",
                 permutations = 99, seed = 1),
    rda = EO_rda(dune, ~ Management + A1, data = dune.env)
  )
  for (nm in names(objs)) {
    p <- EO_plot(objs[[nm]], group = dune.env$Management)
    expect_s3_class(p, "ggplot")
    expect_true(!is.null(EO_plot_alt_text(p)))
  }
  ## NMDS axes carry no inertia; the stress is in the caption.
  pn <- EO_plot(objs$nmds)
  expect_identical(pn$labels$x, "NMDS 1")
  expect_true(grepl("Stress = 0.1183", pn$labels$caption))
  ## CAP axes carry shares of the squared canonical correlations.
  pc <- EO_plot(objs$cap)
  expect_true(grepl("of squared canonical correlations", pc$labels$x))
  ## dbRDA axes beyond the two stored scores come from the fit.
  p_db34 <- EO_plot(objs$dbrda, axes = c(3, 4))
  expect_s3_class(p_db34, "ggplot")
})

test_that("EO_plot draws species selectively and warns only when asked alone", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo_ca <- EO_ca(dune)
  p <- EO_plot(eo_ca, display = c("sites", "species"))
  alt <- EO_plot_alt_text(p)
  expect_true(grepl("Labelled species:", alt))
  labs <- regmatches(alt, regexpr("Labelled species: [^.]+", alt))
  n_lab <- length(strsplit(sub("Labelled species: ", "", labs), ", ")[[1]])
  expect_lte(n_lab, 10)
  ## PCoA has no species scores: default (sites + species) stays quiet
  ## and says so in the alt text; species alone warns.
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  expect_no_warning(EO_plot(eo))
  expect_true(grepl("Species are not drawn",
                    EO_plot_alt_text(EO_plot(eo))))
  expect_warning(EO_plot(eo, display = "species"), "no species scores")
})

test_that("EO_plot draws envfit arrows and bootstrap ellipses", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  p <- EO_plot(eo, envfit = ef)
  expect_true(grepl("A1 \\(R2 = 0.384\\)", EO_plot_alt_text(p)))
  ## Only the significant arrow is drawn (Moisture is a factor here and
  ## goes to the centroids, not the vectors).
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  p2 <- EO_plot(eo, bootstrap = bt)
  expect_true(grepl("Bootstrap confidence ellipses \\(level 0.95, 19 replicates used\\)",
                    EO_plot_alt_text(p2)))
  ## Ellipse polygons: one group per site with at least 10 finite draws
  ## (one site appears in too few replicates and is skipped).
  built <- ggplot2::ggplot_build(p2)
  poly <- built$data[[1]]
  n_kept <- sum(bt$ci_scores$n_used[bt$ci_scores$axis == 1] >= 10)
  expect_equal(length(unique(poly$group)), n_kept)
  expect_equal(nrow(poly), 60 * n_kept)
})

test_that("EO_plot_alt_text returns NULL for a plot without alt text", {
  p <- ggplot2::ggplot(data.frame(x = 1:3, y = 1:3),
                       ggplot2::aes(x, y)) + ggplot2::geom_point()
  expect_null(EO_plot_alt_text(p))
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  expect_true(is.list(EO_plot_alt_text(list(EO_plot(eo), EO_plot(eo)))))
})

test_that("EO_save_plot writes the figure and the .alt.txt sidecar", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  f <- file.path(tempdir(), "eo-test-plot.png")
  alt_f <- sub("\\.png$", ".alt.txt", f)
  if (file.exists(alt_f)) file.remove(alt_f)
  out <- EO_save_plot(p, f, dpi = 300)
  expect_identical(out, f)
  expect_true(file.exists(f))
  expect_true(file.exists(alt_f))
  expect_identical(readLines(alt_f), EO_plot_alt_text(p))
  ## alt.text = FALSE writes no sidecar.
  f2 <- file.path(tempdir(), "eo-test-plot2.png")
  alt_f2 <- sub("\\.png$", ".alt.txt", f2)
  if (file.exists(alt_f2)) file.remove(alt_f2)
  EO_save_plot(p, f2, dpi = 300, alt.text = FALSE)
  expect_false(file.exists(alt_f2))
  ## A plot without alt text writes no sidecar either.
  plain <- ggplot2::ggplot(data.frame(x = 1:3, y = 1:3),
                           ggplot2::aes(x, y)) + ggplot2::geom_point()
  f3 <- file.path(tempdir(), "eo-test-plain.png")
  alt_f3 <- sub("\\.png$", ".alt.txt", f3)
  if (file.exists(alt_f3)) file.remove(alt_f3)
  EO_save_plot(plain, f3, dpi = 300)
  expect_false(file.exists(alt_f3))
})

test_that("EO_scree matches EO_table numerically", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  tab <- EO_table(eo)
  p <- EO_scree(eo)
  expect_s3_class(p, "ggplot")
  built <- ggplot2::ggplot_build(p)
  bars <- built$data[[1]]
  expect_equal(bars$y, tab$pct_inertia[seq_len(10)])
  line <- built$data[[2]]
  expect_equal(line$y, tab$broken_stick_pct[seq_len(10)])
  expect_true(grepl("PCoA1, PCoA2", EO_plot_alt_text(p)))
  expect_error(EO_scree(EO_nmds(dune, distance = "bray", k = 2,
                                 nstarts = 5, seed = 1)),
               "needs eigenvalues")
})

test_that("EO_shepard plots the Shepard data with R2 = 1 - stress^2", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  p <- EO_shepard(eo)
  expect_s3_class(p, "ggplot")
  built <- ggplot2::ggplot_build(p)
  pts <- built$data[[1]]
  expect_equal(nrow(pts), nrow(eo$shepard))
  expect_true(grepl("non-metric R", p$labels$subtitle))
  expect_true(grepl("0.986", EO_plot_alt_text(p)))
  expect_error(EO_shepard(EO_pcoa(dune, distance = "bray")),
               "EO_nmds")
})

test_that("EO_biplot draws species and envfit arrows (triplot)", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  p <- EO_biplot(eo, group = dune.env$Management, envfit = ef)
  expect_s3_class(p, "ggplot")
  alt <- EO_plot_alt_text(p)
  expect_true(grepl("Labelled species:", alt))
  expect_true(grepl("A1 \\(R2 = 0.418\\)", alt))
  ## dbRDA without envfit uses its stored biplot scores.
  edb <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray")
  p2 <- EO_biplot(edb, group = dune.env$Management)
  expect_true(grepl("biplot arrows", EO_plot_alt_text(p2)))
})

test_that("EO_dist_heatmap orders by the first axis and reports the range", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_dist_heatmap(eo)
  expect_s3_class(p, "ggplot")
  built <- ggplot2::ggplot_build(p)
  tiles <- built$data[[1]]
  expect_equal(nrow(tiles), 20 * 20)
  alt <- EO_plot_alt_text(p)
  expect_true(grepl("ordered by the first-axis site scores", alt))
  expect_true(grepl("ranges from 0 to 1", alt))
  ## Group ordering works and a bare dist object clusters.
  p2 <- EO_dist_heatmap(eo, group = dune.env$Management)
  expect_true(grepl("ordered by group", EO_plot_alt_text(p2)))
  p3 <- EO_dist_heatmap(vegan::vegdist(dune, "bray"))
  expect_true(grepl("hierarchical clustering", EO_plot_alt_text(p3)))
})

test_that("EO_contrib_plot shows the top species per axis from EO_table", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  tab <- EO_table(eo, what = "species", axes = 1:2)
  p <- EO_contrib_plot(eo, top_n = 5)
  expect_s3_class(p, "ggplot")
  built <- ggplot2::ggplot_build(p)
  bars <- built$data[[1]]
  expect_equal(nrow(bars), 10)
  ## Bars are sorted within each facet (largest at the top after
  ## coord_flip, i.e. contributions non-decreasing in factor order).
  d <- p$data
  for (ax in unique(d$axis)) {
    sub <- d[d$axis == ax, , drop = FALSE]
    expect_true(all(diff(sub$ctr[order(sub$key)]) >= 0))
  }
  top1 <- tab[tab$axis == "CA1", ]
  top1 <- top1[order(top1$ctr, decreasing = TRUE), ][1, ]
  expect_true(grepl(top1$species, EO_plot_alt_text(p)))
  expect_error(EO_contrib_plot(EO_pcoa(dune, distance = "bray")),
               "no species contributions")
})

test_that("EO_plot facets by a grouping vector", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management, facet = dune.env$Management)
  expect_s3_class(p, "ggplot")
  expect_true(grepl("Faceted by", EO_plot_alt_text(p)))
  expect_error(EO_plot(eo, group = 1:3), "length 3")
})
