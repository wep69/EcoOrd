prc_fixture <- function() {
  set.seed(2026)
  u <- rep(1:6, each = 3)
  tt <- rep(c(0, 7, 21), 6)
  tr <- rep(rep(c("treated", "control"), each = 3), each = 3)
  x <- matrix(stats::rpois(18 * 5, 12), 18, 5,
              dimnames = list(paste0("s", 1:18), paste0("sp", 1:5)))
  x[tr == "treated" & tt > 0, 1:2] <- x[tr == "treated" & tt > 0, 1:2] + 15
  list(x = x, tr = tr, tt = tt, u = u)
}

test_that("PRC extracts the vegan geometry and explicit reference", {
  d <- prc_fixture()
  z <- EO_prc(d$x, d$tr, d$tt, d$u, "control", transform = "log1p")
  y <- log1p(d$x); tr <- stats::relevel(factor(d$tr), "control"); tt <- factor(d$tt)
  ref <- vegan::prc(y, tr, tt)
  rs <- summary(ref, axis = 1, scaling = "sites")
  expect_equal(z$axes$eigenvalue, as.numeric(vegan::eigenvals(ref, model = "constrained")))
  expect_equal(abs(z$curves$coefficient[z$curves$treatment == "treated"]), abs(as.numeric(stats::coef(rs))))
  expect_equal(abs(z$species$weight), abs(as.numeric(rs$sp)))
  expect_true(all(z$curves$coefficient[z$curves$treatment == "control"] == 0))
  expect_equal(sum(z$inertia$pct_total), 100, tolerance = 1e-8)
  expect_equal(sum(z$species$squared_weight_pct), 100)
  expect_identical(levels(z$curves$time), c("0", "7", "21"))
  expect_true(all(is.na(z$tests$p_value)))
  expect_match(EO_plot_alt_text(EO_plot_prc(z, lang = "pt")), "Curvas")
  expect_silent(ggplot2::ggplot_build(EO_plot_prc(z, "species")))
})

test_that("whole-profile plans match direct vegan inference", {
  d <- prc_fixture()
  audit <- EO_design_audit(rownames(d$x), d$u, design = "repeated", time = d$tt)
  plan <- EO_permutation_plan(audit, 39, control = permute::how(
    plots = permute::Plots(strata = factor(d$u), type = "free"),
    within = permute::Within(type = "none")), seed = 1,
    rationale = "Simulated completely randomized units; exchange entire profiles")
  z <- EO_prc(d$x, d$tr, d$tt, d$u, "control", permutations = plan)
  a <- stats::anova(z$engine, permutations = plan$indices, model = "reduced", parallel = 1)
  f <- stats::anova(z$engine, permutations = plan$indices, model = "reduced", first = TRUE, parallel = 1)
  expect_equal(z$tests$p_value, c(a[1, "Pr(>F)"], f[1, "Pr(>F)"]))
  expect_equal(z$tests$nperm, rep(nrow(plan$indices), 2))
  expect_equal(z$tests$mc_se, sqrt(z$tests$p_value*(1-z$tests$p_value)/z$tests$nperm))
  bad <- plan; bad$indices[1, 1:2] <- bad$indices[1, 2:1]
  expect_error(EO_prc(d$x, d$tr, d$tt, d$u, "control", permutations = bad), "whole profiles")
})

test_that("PRC refuses incomplete or ambiguous data and row-wise permutations", {
  d <- prc_fixture(); i <- -1L
  expect_error(EO_prc(d$x[i, ], d$tr[i], d$tt[i], d$u[i], "control"), "complete profiles")
  expect_error(EO_prc(d$x, d$tr, as.character(d$tt), d$u, "control"), "chronological")
  expect_error(EO_prc(d$x, d$tr, d$tt, d$u, "missing"), "reference")
  expect_error(EO_prc(d$x, d$tr, d$tt, d$u, "control", permutations = 99), "explicit")
  tr <- d$tr; tr[1] <- "control"
  expect_error(EO_prc(d$x, tr, d$tt, d$u, "control"), "constant")
  expect_error(EO_prc(d$x, d$tr, d$tt, d$u, "control", axis = 100), "axis")
})

test_that("declared blocks cannot be crossed", {
  d <- prc_fixture(); b <- rep(rep(1:3, 2), each = 3)
  audit <- EO_design_audit(rownames(d$x), d$u, "repeated", block = b, time = d$tt)
  plan <- EO_permutation_plan(audit, 99, control = permute::how(blocks = factor(b),
    plots = permute::Plots(strata = factor(d$u), type = "free"), within = permute::Within(type = "none")),
    seed = 2, rationale = "Simulated paired randomized units")
  z <- EO_prc(d$x, d$tr, d$tt, d$u, "control", block = b, permutations = plan)
  expect_equal(plan$n_generated, 7)
  expect_equal(z$tests$mc_se, c(0, 0))
  bad <- plan; bad$indices[1, ] <- c(4:6, 1:3, 7:18)
  expect_error(EO_prc(d$x, d$tr, d$tt, d$u, "control", block = b, permutations = bad), "blocks")
})
