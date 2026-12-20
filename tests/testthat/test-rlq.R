rlq_fixture <- function() {
  set.seed(632)
  L <- matrix(sample(1:20, 60, replace = TRUE), 10, 6,
              dimnames = list(paste0("S", 1:10), paste0("Sp", 1:6)))
  R <- data.frame(moisture = seq_len(10), pH = rnorm(10), row.names = rownames(L))
  Q <- data.frame(height = rnorm(6), type = factor(rep(c("A", "B"), each = 3)), row.names = colnames(L))
  list(R = R, L = L, Q = Q)
}

test_that("RLQ respects identity, weights and engine spectrum", {
  skip_if_not_installed("ade4")
  d <- rlq_fixture()
  expect_error(EO_rlq(d$R[10:1, ], d$L, d$Q), "match L")
  expect_error(EO_rlq(d$R, d$L, d$Q[6:1, ]), "match L")
  bad <- d$Q; bad$height <- 1
  expect_error(EO_rlq(d$R, d$L, bad), "nonconstant")
  f <- EO_rlq(d$R, d$L, d$Q)
  dl <- ade4::dudi.coa(as.data.frame(d$L), scannf = FALSE, nf = 2)
  dr <- ade4::dudi.hillsmith(d$R, row.w = dl$lw, scannf = FALSE, nf = 2)
  dq <- ade4::dudi.hillsmith(d$Q, row.w = dl$cw, scannf = FALSE, nf = 2)
  ref <- ade4::rlq(dr, dl, dq, scannf = FALSE, nf = 2)
  expect_equal(EO_table(f)$eigenvalue, ref$eig)
  expect_equal(sum(EO_table(f)$pct_coinertia), 100)
  expect_equal(f$duality$R$lw, dl$lw)
  expect_equal(f$duality$Q$lw, dl$cw)
  expect_identical(EO_table(f, "sites")$id, rownames(d$L))
  expect_s3_class(EO_plot_rlq(f), "ggplot")
  expect_error(EO_plot_rlq(f, axes = c(1, 1)), "distinct")
})

test_that("fourth-corner model 6 agrees with ade4 and reports both denominators", {
  skip_if_not_installed("ade4")
  d <- rlq_fixture()
  expect_error(EO_fourthcorner(d$R, d$L, d$Q), "exchangeability")
  f <- EO_fourthcorner(d$R, d$L, d$Q, 39, TRUE, "Simulated independent units", seed = 34)
  set.seed(34)
  ref <- ade4::fourthcorner2(d$R, as.data.frame(d$L), d$Q, modeltype = 6, nrepet = 39, p.adjust.method.G = "none")
  a <- EO_table(f)
  expect_equal(a$p_value, as.numeric(ref$tabG$pvalue))
  expect_equal(a$p_value, pmax(a$p_model2, a$p_model4))
  expect_equal(a$p_adjusted, p.adjust(a$p_value, "holm"))
  expect_true(all(a$B_model2 == 39 & a$B_model4 == 39))
  expect_true(all(is.finite(a$mcse) & a$p_value >= 1/40))
  expect_equal(EO_table(f, "global")$p_value, as.numeric(ref$trRLQ$pvalue))
  expect_equal(EO_table(f, "global")$statistic, sum(EO_table(EO_rlq(d$R, d$L, d$Q))$eigenvalue), tolerance = 1e-7)
  expect_s3_class(EO_plot_fourthcorner(f), "ggplot")
  expect_equal(EO_table(EO_fourthcorner(d$R, d$L, d$Q, 39, TRUE, "Simulated units", adjust = "BY", seed = 34))$p_adjusted, p.adjust(a$p_value, "BY"))
})

test_that("MCSE of maximum is computed from its distribution", {
  B <- 19L; p <- .3; q <- .7
  x <- 0:B
  w <- outer(dbinom(x, B, p), dbinom(x, B, q))
  z <- outer(x, x, pmax); z <- (z + 1)/(B + 1)
  expect_equal(EcoOrd:::eo_fc_max_se(p,q,B), sqrt(sum(w * (z - sum(w*z))^2)))
  bad <- list(obs = 1, pvalue = .5, rep = B-1, sim = c(rep(1, B-1), NA_real_))
  expect_true(is.na(EcoOrd:::eo_fc_component(bad, B)$p))
})
