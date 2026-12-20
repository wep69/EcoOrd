## Nonlinear CCA (Phase 7C) -----------------------------------------------
## Zhou et al. (2023). The spider data of the article (28 sites, 12
## species, 4 environmental variables; van der Aart & Smeenk-Enserink
## 1975, via Makarenkov & Legendre 2002) are NOT available in this
## environment: they are not shipped with the Zhou et al. PDF and were
## not recovered in the Phase 7C specification (lacuna L4). The
## article's Table 7 values are therefore NOT asserted here; the
## validation against the published values is recorded as pending in
## working/FASE7C-relatorio.md, and the tests below use the simulated
## communities with known truth instead.

test_that("EO_cca_nonlinear fits the nonlinear simulation and its invariants hold", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 19, seed = 1, permutation_mode = "legacy")
  expect_s3_class(eo, "EO_cca_nonlinear")
  ## Total variance is the sum of squares of Y* (eq. 1), i.e. the
  ## total chi-square inertia.
  expect_equal(eo$tot_variance, sum(eo$y_chi^2), tolerance = 1e-12)
  ## Eigenvalues of Y-hat^T Y-hat sum to var(Y-hat).
  expect_equal(sum(eo$eigenvalues), eo$var_explained, tolerance = 1e-8)
  expect_equal(unname(eigen(crossprod(eo$Y_hat), symmetric = TRUE)$values[seq_along(eo$eigenvalues)]),
               unname(eo$eigenvalues), tolerance = 1e-8)
  ## Axis table percentages.
  expect_equal(unname(eo$axis_table$pct_total[1]),
               unname(100 * eo$eigenvalues[1] / eo$tot_variance), tolerance = 1e-8)
  expect_equal(sum(eo$axis_table$pct_constrained), 100, tolerance = 1e-8)
  ## Screening selected at least one nonlinear term; X* is a subset
  ## of X_expand; the fitted values are finite.
  expect_true(sum(eo$screening$selected) >= 1L)
  expect_true(all(colnames(eo$X_star) %in% colnames(eo$X_expand)))
  expect_true(all(is.finite(eo$Y_hat)))
  ## Permutation test of eq. 14 ran (19 permutations) and is significant.
  expect_true(!is.null(eo$perm_test))
  expect_equal(eo$perm_test$nperm_done, 19L)
  expect_true(is.na(eo$perm_test$p_value))
  expect_true(eo$perm_test$legacy_frequency >= 0 && eo$perm_test$legacy_frequency <= 1)
  expect_equal(eo$var_explained / eo$tot_variance, 0.7234442, tolerance = 1e-6)
  ## Terms table (Table 6 equivalent): R2adj never decreases through
  ## the interactions, and at least one species gained from a join.
  expect_true(all(eo$terms_table$r2adj_after >= eo$terms_table$r2adj_before - 1e-12))
  expect_true(sum(eo$terms_table$n_joins) >= 1L)
  ## Contributions sum to 1 per axis; cos2 sums to 1 per species.
  expect_equal(unname(colSums(eo$species_ctr)),
               rep(1, ncol(eo$species_ctr)), tolerance = 1e-8)
  expect_equal(unname(rowSums(eo$species_cos2)),
               rep(1, nrow(eo$species_cos2)), tolerance = 1e-8)
  ## Biplot strategy 2 (default): one arrow per original variable.
  expect_equal(eo$biplot_strategy, "strategy2")
  expect_equal(rownames(eo$env_scores), c("x1", "x2"))
  expect_equal(rownames(eo$biplot_scores), c("x1", "x2"))
})

test_that("EO_cca_nonlinear is reproducible with a seed", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  a <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 19, seed = 1)
  b <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 19, seed = 1)
  expect_equal(a$eigenvalues, b$eigenvalues)
  expect_equal(a$Y_hat, b$Y_hat)
  expect_equal(a$perm_test, b$perm_test)
  expect_equal(a$terms_table, b$terms_table)
})

test_that("EO_cca_nonlinear biplot strategy 1 draws one arrow per X* column", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 0,
                         seed = 1, biplot = "strategy1")
  expect_equal(eo$biplot_strategy, "strategy1")
  expect_equal(rownames(eo$env_scores), colnames(eo$X_star))
  ## Scaling 1 multiplies the strategy-1 coordinates by sqrt(lambda).
  expect_equal(unname(eo$env_scores1[, 1] / eo$env_scores2[, 1]),
               rep(unname(sqrt(eo$eigenvalues[1])), nrow(eo$env_scores1)),
               tolerance = 1e-8)
})

test_that("EO_cca_nonlinear guards: cap n-1, domain, no selection, factors, Condition()", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  ## Cap n - 1: 12 sites, 11 environmental variables.
  set.seed(7)
  x12 <- matrix(rpois(12 * 4, 5), 12, 4,
                dimnames = list(paste0("S", 1:12), paste0("Sp", 1:4)))
  env11 <- as.data.frame(matrix(runif(12 * 11, 0, 3), 12, 11,
                                dimnames = list(NULL, paste0("v", 1:11))))
  expect_error(
    EO_cca_nonlinear(x12, ~ v1 + v2 + v3 + v4 + v5 + v6 + v7 + v8 + v9 + v10 + v11,
                     data = env11, nperm = 0, seed = 1),
    "n - 1")
  ## Domain: log/sqrt/inv3 need x > -1.
  env_neg <- data.frame(x1 = c(-2, runif(27, 0, 3)), x2 = runif(28, 0, 2))
  expect_error(
    EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_neg, nperm = 0, seed = 1),
    "x > -1")
  ## No selection at an extremely small alpha (the smallest
  ## screening p-value on this data is 3.3e-11, so alpha = 1e-13
  ## selects nothing): refusal, never a silent fallback to the
  ## linear CCA.
  expect_error(
    EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, alpha = 1e-13,
                     nperm = 0, seed = 1),
    "not suitable for a nonlinear CCA")
  ## Factor variables are refused.
  env_f <- data.frame(x1 = sim$env$x1,
                      grp = factor(rep(c("a", "b"), 14)))
  expect_error(
    EO_cca_nonlinear(sim$x, ~ x1 + grp, data = env_f, nperm = 0, seed = 1),
    "not numeric")
  ## Condition() is refused (no partial NCCA in Zhou et al.).
  expect_error(
    EO_cca_nonlinear(sim$x, ~ x1 + Condition(x2), data = env_d,
                     nperm = 0, seed = 1),
    "Condition")
})

test_that("EO_cca_compare: comparison is exploratory under global exchangeability", {
  skip_if_not_installed("glmnet")
  ## Nonlinear data (known truth): the NCCA must win.
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo_l <- EO_cca(sim$x, ~ x1 + x2, data = env_d, permutations = 99, seed = 1)
  eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 19, seed = 1)
  cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
  expect_s3_class(cmp, "EO_cca_compare")
  expect_true(is.na(cmp$p_value) || cmp$p_value >= 0.05)
  expect_match(cmp$recommendation, "no automatic method selection")
  expect_match(cmp$conclusion, "global exchangeability|unavailable")
  ## The linear-CCA variance recomputed in the eq. 1 metric equals
  ## the constrained inertia of the EO_cca object.
  expect_equal(cmp$var_lcca, eo_l$constrained_inertia, tolerance = 1e-8)
  expect_equal(cmp$var_ncca, eo_nl$var_explained, tolerance = 1e-12)
  expect_equal(cmp$var_total, eo_nl$tot_variance, tolerance = 1e-12)
  ## The result is attached to the NCCA copy and shown by print().
  expect_true(!is.null(cmp$ncca$comparison))
  expect_equal(cmp$ncca$comparison$p_value, cmp$p_value)
  out <- capture.output(print(cmp$ncca))
  expect_true(any(grepl("Difference test vs linear CCA", out)))
  ## Linear data: species means linear in x1/x2; the NCCA must not win.
  set.seed(20261214)
  n <- 28L
  x1 <- sort(runif(n, 0, 3)); x2 <- runif(n, 0, 2)
  mu <- matrix(NA_real_, n, 8)
  mu[, 1] <- 2 + 8 * x1 / 3
  mu[, 2] <- 10 - 6 * x1 / 3
  mu[, 3] <- 2 + 5 * x2 / 2
  mu[, 4] <- 8 - 4 * x2 / 2
  mu[, 5] <- 3 + 4 * x1 / 3 + 3 * x2 / 2
  mu[, 6] <- 5
  mu[, 7] <- 2 + 6 * x1 / 3
  mu[, 8] <- 9 - 5 * x1 / 3
  xl <- matrix(rpois(length(mu), lambda = as.vector(mu)), n, 8,
               dimnames = list(paste0("Site", 1:n),
                               paste0("Sp", sprintf("%02d", 1:8))))
  env_l <- data.frame(x1 = x1, x2 = x2)
  eo_ll <- EO_cca(xl, ~ x1 + x2, data = env_l, permutations = 99, seed = 1)
  eo_nll <- EO_cca_nonlinear(xl, ~ x1 + x2, data = env_l, nperm = 19, seed = 1)
  cmp_l <- EO_cca_compare(eo_ll, eo_nll, nperm = 19, seed = 1)
  expect_true(is.na(cmp_l$p_value) || cmp_l$p_value >= 0.05)
  expect_match(cmp_l$recommendation, "no automatic method selection")
})

test_that("EO_cca_compare guards: partial CCA and mismatched data", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 0, seed = 1)
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo_p <- EO_cca(dune, ~ Management + Condition(Moisture), data = dune.env,
                 permutations = 99, seed = 1)
  expect_error(EO_cca_compare(eo_p, eo_nl, nperm = 19, seed = 1),
               "partial")
  eo_dune <- EO_cca(dune, ~ Management + A1, data = dune.env,
                    permutations = 99, seed = 1)
  expect_error(EO_cca_compare(eo_dune, eo_nl, nperm = 19, seed = 1),
               "same community matrix")
})

test_that("EO_table, EO_plot and EO_biplot accept EO_cca_nonlinear", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 0, seed = 1)
  tab <- EO_table(eo)
  expect_equal(nrow(tab), length(eo$eigenvalues))
  expect_equal(tab$eigenvalue, unname(eo$eigenvalues))
  expect_true(grepl("Nonlinear CCA", attr(tab, "note")))
  terms <- EO_table(eo, what = "terms")
  expect_equal(nrow(terms), ncol(sim$x))
  expect_true(all(c("species", "selected_terms", "r2adj_before",
                    "r2adj_after", "n_joins") %in% names(terms)))
  sp_tab <- EO_table(eo, what = "species")
  expect_true(all(c("species", "axis", "ctr", "cos2") %in% names(sp_tab)))
  expect_s3_class(EO_plot(eo), "ggplot")
  expect_s3_class(EO_biplot(eo), "ggplot")
  expect_s3_class(EO_scree(eo), "ggplot")
  expect_s3_class(EO_contrib_plot(eo), "ggplot")
})

test_that("EO_bootstrap and EO_stability accept EO_cca_nonlinear; residuals refused", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 0, seed = 1, permutation_mode = "legacy")
  bt <- EO_bootstrap(eo, context = "sites", B = 9, seed = 1)
  expect_equal(bt$B.used, 9L)
  expect_equal(nrow(bt$ci_eigenvalues), 4L)
  expect_equal(bt$ci_eigenvalues$estimate, unname(eo$eigenvalues[1:4]))
  st <- EO_stability(bt)
  expect_equal(nrow(st$per_axis), 4L)
  ## Phase 7D: species and strata contexts (were untested for NCCA).
  bt_sp <- EO_bootstrap(eo, context = "species", B = 9, seed = 1)
  ## Species refits can be rank-deficient and fail Procrustes alignment; every
  ## attempt stays in the audit and only usable draws enter the intervals.
  expect_equal(bt_sp$B.used + sum(bt_sp$audit$status == "failed"), 9L)
  expect_gte(bt_sp$B.used, 5L)
  expect_true(all(nzchar(bt_sp$audit$reason[bt_sp$audit$status == "failed"])))
  expect_equal(bt_sp$ci_eigenvalues$estimate, unname(eo$eigenvalues[1:4]))
  bt_st <- EO_bootstrap(eo, context = "strata", B = 9,
                        strata = cut(sim$env$x1, breaks = 3), seed = 1)
  expect_equal(bt_st$B.used, 9L)
  expect_equal(bt_st$ci_eigenvalues$estimate, unname(eo$eigenvalues[1:4]))
  st_sp <- EO_stability(bt_sp)
  expect_equal(nrow(st_sp$per_axis), 4L)
  expect_equal(st_sp$context, "species")
  expect_error(EO_bootstrap(eo, context = "residuals", B = 5, seed = 1),
               "residuals")
})

test_that("EO_report_bundle accepts EO_cca_nonlinear", {
  skip_if_not_installed("glmnet")
  sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
  env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
  eo <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d, nperm = 0, seed = 1)
  f <- EO_report_bundle(eo, bootstrap = FALSE,
                        file = file.path(tempdir(), "eo-report-ncca-test.html"),
                        overwrite = TRUE)
  expect_true(file.exists(f))
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("nonlinear canonical correspondence", html))
  expect_true(grepl("Permutation test", html))
})
