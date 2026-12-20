test_that("EO_cca matches vegan::cca on dune", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  cc <- vegan::cca(dune ~ Management + A1, data = dune.env)
  expect_s3_class(eo, "EO_cca")
  ## Eigenvalues, tolerance 1e-8
  expect_equal(unname(eo$eigenvalues_constrained),
               unname(cc$CCA$eig), tolerance = 1e-8)
  expect_equal(unname(eo$eigenvalues_unconstrained),
               unname(cc$CA$eig), tolerance = 1e-8)
  ## Inertia partition
  expect_equal(eo$total_inertia, cc$tot.chi, tolerance = 1e-8)
  expect_equal(eo$constrained_inertia, cc$CCA$tot.chi, tolerance = 1e-8)
  expect_equal(eo$residual_inertia, cc$CA$tot.chi, tolerance = 1e-8)
  expect_equal(eo$conditional_inertia, 0)
  expect_equal(eo$constrained_share, 0.7797779 / 2.115264, tolerance = 1e-6)
  ## First constrained eigenvalue above the 0.30 strong-gradient rule
  expect_equal(unname(eo$eigenvalues_constrained[1]), 0.318749, tolerance = 1e-6)
  expect_equal(eo$strong_axes, "CCA1")
  ## Site and species scores (scaling 1 and 2), up to sign
  for (j in 1:2) {
    for (sc in 1:2) {
      r1 <- suppressWarnings(stats::cor(
        eo[[paste0("site_scores", sc)]][, j],
        vegan::scores(cc, display = "sites", scaling = sc,
                      choices = j)))
      r2 <- suppressWarnings(stats::cor(
        eo[[paste0("species_scores", sc)]][, j],
        vegan::scores(cc, display = "species", scaling = sc,
                      choices = j)))
      expect_gt(abs(r1), 1 - 1e-8)
      expect_gt(abs(r2), 1 - 1e-8)
    }
  }
  ## Weights
  expect_equal(unname(eo$row_weights), unname(cc$rowsum), tolerance = 1e-8)
  expect_equal(unname(eo$col_weights), unname(cc$colsum), tolerance = 1e-8)
  ## Global test agrees with anova.cca (same seed)
  set.seed(1)
  an <- stats::anova(cc, permutations = 99)
  expect_equal(eo$global_test$p_value, an["Model", "Pr(>F)"])
  expect_equal(eo$global_test$F, an["Model", "F"], tolerance = 1e-8)
  ## By-axis and by-term tables have the right rows
  expect_equal(eo$axis_tests$axis, c("CCA1", "CCA2", "CCA3", "CCA4"))
  expect_equal(eo$terms_table$term, c("Management", "A1"))
  ## MC standard errors
  expect_equal(eo$global_test$mc_se,
               sqrt(eo$global_test$p_value *
                      (1 - eo$global_test$p_value) / 99))
})

test_that("EO_cca partial matches vegan::cca with Condition()", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + Condition(Moisture), data = dune.env,
               permutations = 99, seed = 1)
  cc <- vegan::cca(dune ~ Management + Condition(Moisture), data = dune.env)
  ## Values of the proposal (section 3.1): total 2.1153, conditional
  ## 0.6283, constrained 0.3741, eigenvalues 0.2278 / 0.0849 / 0.0614
  expect_equal(eo$total_inertia, 2.115264, tolerance = 1e-6)
  expect_equal(eo$conditional_inertia, 0.6283092, tolerance = 1e-6)
  expect_equal(eo$constrained_inertia, 0.3740661, tolerance = 1e-6)
  expect_equal(unname(eo$eigenvalues_constrained),
               c(0.2277522, 0.08489193, 0.06142197), tolerance = 1e-6)
  expect_equal(unname(eo$eigenvalues_constrained),
               unname(cc$CCA$eig), tolerance = 1e-8)
  expect_equal(eo$conditional_share, 0.6283092 / 2.115264, tolerance = 1e-6)
  expect_equal(eo$condition_terms, "Condition(Moisture)")
  expect_equal(eo$terms, "Management")
  ## Scores up to sign
  for (j in 1:2) {
    r1 <- suppressWarnings(stats::cor(
      eo$site_scores1[, j],
      vegan::scores(cc, display = "sites", scaling = 1, choices = j)))
    expect_gt(abs(r1), 1 - 1e-8)
  }
})

test_that("EO_cca contributions sum to 1 per axis and cos2 sums to 1 per entity", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  expect_equal(unname(colSums(eo$species_ctr)),
               rep(1, ncol(eo$species_ctr)), tolerance = 1e-8)
  expect_equal(unname(colSums(eo$site_ctr)),
               rep(1, ncol(eo$site_ctr)), tolerance = 1e-8)
  expect_equal(unname(colSums(eo$env_ctr)),
               rep(1, ncol(eo$env_ctr)), tolerance = 1e-8)
  expect_equal(unname(rowSums(eo$species_cos2)),
               rep(1, nrow(eo$species_cos2)), tolerance = 1e-8)
  expect_equal(unname(rowSums(eo$site_cos2)),
               rep(1, nrow(eo$site_cos2)), tolerance = 1e-8)
})

test_that("EO_cca flags rare species that dominate axes (same criterion as EO_ca)", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  for (j in seq_along(eo$rare_dominant)) {
    for (sp in eo$rare_dominant[[j]]) {
      expect_gt(eo$species_ctr[sp, j], 2 / ncol(dune))
    }
  }
  expect_true("Airaprae" %in% eo$rare_dominant[["CCA1"]])
})

test_that("EO_cca canonical coefficients, intra-set and species-environment correlations", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + Condition(Moisture), data = dune.env,
               permutations = 99, seed = 1)
  cc <- vegan::cca(dune ~ Management + Condition(Moisture), data = dune.env)
  ## Canonical coefficients: vegan::coef.cca(norm = TRUE), conditioning
  ## columns dropped
  coef_all <- vegan::scores(cc, display = "reg", scaling = 2, choices = 1:3)
  expect_equal(unname(eo$canonical_coefficients),
               unname(coef_all[rownames(coef_all) %in%
                                 rownames(eo$canonical_coefficients), , drop = FALSE]),
               tolerance = 1e-8)
  expect_false(any(grepl("Moisture", rownames(eo$canonical_coefficients))))
  ## Biplot scores (scaling 2) match vegan
  expect_equal(unname(eo$biplot_scores),
               unname(vegan::scores(cc, display = "bp", scaling = 2,
                                    choices = 1:3)),
               tolerance = 1e-8)
  ## Species-environment correlation = cor(WA, LC) per axis
  wa <- vegan::scores(cc, display = "sites", scaling = 1, choices = 1:3)
  lc <- vegan::scores(cc, display = "lc", scaling = 1, choices = 1:3)
  expect_equal(unname(eo$species_env_cor),
               c(cor(wa[, 1], lc[, 1]), cor(wa[, 2], lc[, 2]),
                 cor(wa[, 3], lc[, 3])),
               tolerance = 1e-8)
  expect_equal(unname(eo$species_env_cor[1]), 0.8799741, tolerance = 1e-6)
  ## Intra-set correlation of A1 with the LC scores (numeric
  ## constraining variable; the partial model above has none, so its
  ## intra-set table is empty)
  expect_equal(nrow(eo$intraset_cor), 0L)
  eo2 <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  cc2 <- vegan::cca(dune ~ Management + A1, data = dune.env)
  lc2 <- vegan::scores(cc2, display = "lc", scaling = 1, choices = 1:4)
  expect_equal(unname(eo2$intraset_cor["A1", "CCA1"]),
               cor(dune.env$A1, lc2[, 1]), tolerance = 1e-8)
})

test_that("EO_cca_species recovers known optima on the simulated gradient", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  env_g <- data.frame(gradient = sim$gradient)
  eo_g <- EO_cca(sim$x, ~ gradient, data = env_g,
                 permutations = 99, seed = 1)
  expect_gt(abs(cor(eo_g$site_scores1[, 1], sim$gradient)), 0.9)
  sp_g <- EO_cca_species(eo_g)
  expect_equal(nrow(sp_g), ncol(sim$x))
  expect_gt(cor(sp_g$optimum, sim$optima), 0.9)
  expect_true(all(is.finite(sp_g$tolerance) & sp_g$tolerance > 0))
  expect_true(all(sp_g$N2 > 1 & sp_g$N2 <= nrow(sim$x)))
  expect_equal(sp_g$total_abundance, unname(colSums(sim$x)))
  expect_equal(EO_cca_species(eo_g, axes = 1)$axis, rep("CCA1", ncol(sim$x)))
})

test_that("EO_cca stores what the nonlinear-CCA difference test needs", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  ## Chi-square transformed response matches vegan::decostand()
  ## (decostand attributes ignored: the stored matrix carries them,
  ## the data-frame conversion does not)
  expect_equal(unname(as.matrix(eo$y_chi)),
               unname(as.matrix(vegan::decostand(dune, "chi.square"))),
               tolerance = 1e-8, ignore_attr = TRUE)
  ## Fitted values preserve the observed margins (chi-square metric)
  expect_equal(unname(rowSums(eo$fitted_values)), unname(rowSums(dune)),
               tolerance = 1e-8)
  expect_equal(unname(colSums(eo$fitted_values)), unname(colSums(dune)),
               tolerance = 1e-8)
  expect_true(all(is.finite(eo$fitted_chi)))
  expect_equal(dim(eo$fitted_chi), dim(dune))
  ## Axis table carries the variance explained
  expect_equal(eo$axis_table$pct_constrained[1], 40.8769, tolerance = 1e-3)
})

test_that("Greenacre stacked tables: single categorical restriction", {
  skip_if_not_installed("vegan")
  ## (a) Ecological analogue: CCA of dune restricted to Management
  ## equals the CA of the table aggregated by Management (the tables
  ## stacked side by side, one block per level).
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  cc_m <- vegan::cca(dune ~ Management, data = dune.env)
  agg <- aggregate(dune, by = list(Management = dune.env$Management),
                   FUN = sum)
  rownames(agg) <- agg$Management
  agg$Management <- NULL
  ca_agg <- vegan::cca(as.matrix(agg))
  expect_equal(unname(cc_m$CCA$eig[1]), unname(ca_agg$CA$eig[1]),
               tolerance = 1e-8)
  eo_m <- EO_cca(dune, ~ Management, data = dune.env,
                 permutations = 99, seed = 1)
  expect_equal(unname(eo_m$eigenvalues_constrained[1]),
               unname(ca_agg$CA$eig[1]), tolerance = 1e-8)
  ## (b) Survey analogue (Greenacre): CCA of an indicator matrix
  ## restricted to one categorical variable equals the CA of the
  ## group-aggregated indicator table; with a single question it
  ## equals the CA of the cross-tabulation itself.
  set.seed(1)
  n <- 60
  grp <- factor(sample(c("G1", "G2"), n, replace = TRUE))
  ans1 <- factor(sample(c("a", "b", "c"), n, replace = TRUE,
                        prob = c(.5, .3, .2)))
  I1 <- model.matrix(~ ans1 - 1)
  colnames(I1) <- c("a", "b", "c")
  f1 <- vegan::cca(I1 ~ grp, data = data.frame(grp = grp))
  expect_equal(unname(f1$CCA$eig),
               unname(vegan::cca(table(grp, ans1))$CA$eig[1]),
               tolerance = 1e-8)
})

test_that("EO_forward_sel for CCA records marginal and conditional effects", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null_cca <- EO_cca(dune, ~ 1, data = dune.env,
                     permutations = 99, seed = 1)
  expect_equal(length(null_cca$eigenvalues_constrained), 0L)
  fs <- EO_forward_sel(null_cca, ~ Management + A1 + Moisture,
                       permutations = 99, seed = 1, trace = FALSE)
  expect_s3_class(fs, "EO_forward_sel")
  expect_equal(fs$engine, "cca")
  ## With seed = 1 the selection is deterministic (re-run is identical,
  ## see the Phase 7A report): Management is selected, and at step 2
  ## A1 has p = 0.07, above alpha, so the run stops on the p-value
  ## criterion. A1 was borderline in the earlier RNG stream, which is
  ## why the seed is set before the global fit (see EO_forward_sel()).
  expect_equal(fs$selected, "Management")
  expect_equal(fs$stop_reason, "p_exceeds_alpha")
  expect_equal(fs$global_r2adj, 0.2816719, tolerance = 1e-6)
  expect_equal(fs$global_r2, 0.5385459, tolerance = 1e-6)
  ## Marginal effects match direct single-variable CCAs
  expect_equal(fs$steps$marginal_eigenvalue[fs$steps$variable == "Management"],
               sum(vegan::cca(dune ~ Management, data = dune.env)$CCA$eig),
               tolerance = 1e-8)
  expect_equal(sum(vegan::cca(dune ~ A1, data = dune.env)$CCA$eig),
               0.2247602, tolerance = 1e-6)
  expect_equal(fs$steps$marginal_eigenvalue[fs$steps$variable == "Management"],
               0.6038381, tolerance = 1e-6)
  ## Conditional ("extra fit") of step 1 equals the marginal (nothing
  ## selected yet)
  expect_equal(fs$steps$conditional_eigenvalue[1],
               fs$steps$marginal_eigenvalue[1], tolerance = 1e-8)
  ## Miller (1990) warning is stored and printed
  expect_true(grepl("Miller 1990", fs$type1_warning))
  expect_output(print(fs), "Miller 1990")
  ## Final model is an EO_cca with the selected terms
  expect_s3_class(fs$final_model, "EO_cca")
  expect_equal(fs$final_model$terms, "Management")
  ## EO_table() of the forward selection returns the steps
  expect_equal(EO_table(fs)$variable, fs$steps$variable)
})

test_that("EO_forward_sel for partial CCA keeps Condition() in every model", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null_pc <- EO_cca(dune, ~ Condition(Moisture), data = dune.env,
                    permutations = 99, seed = 1)
  fs <- EO_forward_sel(null_pc, ~ Management + A1,
                       permutations = 99, seed = 1, trace = FALSE)
  expect_equal(fs$selected, c("Management", "A1"))
  expect_equal(fs$stop_reason, "all_selected")
  expect_equal(fs$final_model$condition_terms, "Condition(Moisture)")
  expect_equal(fs$final_model$terms, c("Management", "A1"))
  ## Marginal effects match direct partial single-variable CCAs
  expect_equal(fs$steps$marginal_eigenvalue,
               c(0.3740661, 0.1154264), tolerance = 1e-6)
  expect_equal(fs$steps$conditional_eigenvalue[2], 0.1367914,
               tolerance = 1e-6)
})

test_that("EO_cca guards refuse invalid inputs", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  expect_error(EO_cca(dune, Management ~ A1, data = dune.env),
               "right-hand-side only")
  expect_error(EO_cca(-dune, ~ Management, data = dune.env),
               "negative")
  x_empty <- dune
  x_empty[, 1] <- 0
  expect_error(EO_cca(x_empty, ~ Management, data = dune.env),
               "zero total abundance")
  x_na <- dune
  x_na[1, 1] <- NA
  expect_error(EO_cca(x_na, ~ Management, data = dune.env),
               "missing values")
  expect_error(EO_cca(dune, ~ Management, data = dune.env[1:5, ]),
               "rows")
  expect_error(EO_cca_species(list()), "EO_cca")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  expect_error(EO_cca_species(eo, axes = 99), "constrained axes")
  expect_error(EO_table(eo, what = "optima", axes = 99),
               NA) # axes out of range give an empty optima table, no error
  expect_equal(nrow(EO_table(eo, what = "optima", axes = 99)), 0)
})

test_that("EO_table for EO_cca returns eigenvalues, species and optima", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + Condition(Moisture), data = dune.env,
               permutations = 99, seed = 1)
  tab <- EO_table(eo)
  expect_equal(tab$axis[1:3], c("CCA1", "CCA2", "CCA3"))
  expect_equal(tab$eigenvalue[1], 0.2277522, tolerance = 1e-6)
  expect_true(grepl("conditional", attr(tab, "note")))
  sp_tab <- EO_table(eo, what = "species")
  expect_true(all(c("species", "axis", "ctr", "cos2") %in% names(sp_tab)))
  expect_equal(nrow(sp_tab), ncol(dune) * 2)
  opt_tab <- EO_table(eo, what = "optima")
  expect_true(all(c("species", "axis", "optimum", "tolerance", "N2") %in%
                    names(opt_tab)))
  expect_equal(nrow(opt_tab), ncol(dune) * 2)
})

test_that("EO_plot, EO_biplot, EO_contrib_plot and EO_scree accept EO_cca", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  p <- EO_plot(eo, group = dune.env$Management)
  expect_s3_class(p, "ggplot")
  expect_true(grepl("canonical correspondence analysis",
                    EO_plot_alt_text(p)))
  expect_true(grepl("biplot arrows", EO_plot_alt_text(p)))
  p2 <- EO_plot(eo, scaling = 2)
  expect_s3_class(p2, "ggplot")
  pb <- EO_biplot(eo, group = dune.env$Management)
  expect_s3_class(pb, "ggplot")
  cp <- EO_contrib_plot(eo)
  expect_s3_class(cp, "ggplot")
  sc <- EO_scree(eo)
  expect_s3_class(sc, "ggplot")
  if (isTRUE(EcoOrd:::eo_justify_3d(eo)$justified)) {
    expect_s3_class(EO_plot_3d(eo, interactive = FALSE), "ggplot")
  } else {
    expect_warning(p3 <- EO_plot_3d(eo, interactive = FALSE, require_justification = FALSE), class = "EO_plot3d_not_justified")
    expect_s3_class(p3, "ggplot")
  }
})

test_that("EO_bootstrap and EO_stability accept EO_cca; residuals refused", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  expect_s3_class(bt, "EO_bootstrap")
  expect_equal(bt$B.used, 19)
  expect_equal(bt$ci_eigenvalues$estimate, unname(eo$eigenvalues_constrained),
               tolerance = 1e-8)
  bt_sp <- EO_bootstrap(eo, context = "species", B = 19, seed = 1)
  expect_equal(bt_sp$B.used, 19)
  ## Phase 7D: strata context (sites resampled within Management levels).
  bt_st <- EO_bootstrap(eo, context = "strata", B = 19,
                        strata = dune.env$Management, seed = 1)
  expect_s3_class(bt_st, "EO_bootstrap")
  expect_equal(bt_st$B.used, 19)
  expect_equal(bt_st$ci_eigenvalues$estimate,
               unname(eo$eigenvalues_constrained), tolerance = 1e-8)
  expect_error(
    EO_bootstrap(eo, context = "residuals", B = 5),
    "no residuals in the chi-square")
  st <- EO_stability(eo, context = "sites", B = 19, seed = 1)
  expect_s3_class(st, "EO_stability")
  expect_equal(nrow(st$per_axis), 4)
  ## Phase 7D: stability from a strata bootstrap.
  st_st <- EO_stability(bt_st)
  expect_s3_class(st_st, "EO_stability")
  expect_equal(nrow(st_st$per_axis), 4)
  expect_equal(st_st$context, "strata")
})

test_that("EO_report_bundle accepts EO_cca", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f), add = TRUE)
  rb <- EO_report_bundle(eo, bootstrap = FALSE, file = f)
  expect_s3_class(rb, "EO_report_bundle")
  expect_true(file.exists(f))
  expect_gt(file.info(f)$size, 10000)
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("canonical correspondence analysis", html))
})

test_that("EO_preflight signals a long gradient suggesting CCA", {
  skip_if_not_installed("vegan")
  sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
  pf <- EO_preflight(sim$x)
  expect_gt(pf$gradient_length, 4)
  expect_true(grepl("CCA", pf$recommendation))
  expect_true(grepl("EO_cca", pf$recommendation))
})

test_that("EO_envfit works on an EO_cca object", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
               permutations = 99, seed = 1)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  expect_s3_class(ef, "EO_envfit")
  expect_true("A1" %in% ef$vectors$variable)
})
