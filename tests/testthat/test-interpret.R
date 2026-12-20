test_that("interpretation is bilingual and does not modify numerical results", {
  data(dune, package = "vegan")
  fit <- EO_ca(dune)
  copy <- serialize(fit, NULL)
  pt <- EO_interpret(fit, lang = "pt")
  en <- EO_interpret(fit, lang = "en")
  expect_identical(serialize(fit, NULL), copy)
  expect_s3_class(pt, "EO_interpretation")
  expect_equal(pt$metrics$value, en$metrics$value)
  expect_equal(pt$metrics$value[1L], EO_table(fit)$eigenvalue[1L])
  expect_false(identical(pt$text, en$text))
  expect_equal(nrow(pt$tests), 0L)
})

test_that("raw and adjusted values and conditional precision are not conflated", {
  fit <- structure(list(vectors = data.frame(variable = c("pH", "N"),
    p_value = c(.01, .02), p_adj = c(.02, .02), mc_se = c(.009, .014),
    nperm = c(99, 99)), factors = NULL), class = "EO_envfit")
  z <- EO_interpret(fit, lang = "pt", max_rows = 1)
  expect_equal(z$tests$p_raw, c(.01,.02))
  expect_equal(z$tests$p_adjusted, c(.02,.02))
  expect_true(all(z$tests$status == "conditional_precision"))
  expect_true(any(grepl("Narrativa limitada", z$cautions, fixed=TRUE)))
  expect_equal(nrow(z$tests), 2L)
})

test_that("unknown denominators and legacy frequencies are not treated as exact", {
  v <- structure(list(fractions = data.frame(Adj.R.squared = -.1),
    tests = data.frame(fraction = "a", p_value = .04, mc_se = .01, nperm = 999)), class="EO_varpart")
  z <- EO_interpret(v)
  expect_equal(z$metrics$value, -.1)
  expect_true(is.na(z$tests$mc_se))
  expect_equal(z$tests$count_basis, "requested_only")
  a <- structure(list(var_explained=2, tot_variance=4,
    perm_test=list(mode="legacy", p_value=0, mc_se=0, nperm_done=99)), class="EO_cca_nonlinear")
  expect_equal(nrow(EO_interpret(a)$tests), 0L)
  t <- structure(list(test="mantel", statistic=c(r=.1), p_value=0, mc_se=0, nperm=99), class="EO_test")
  expect_true(is.na(EO_interpret(t)$tests$p_raw))
})

test_that("NMDS and latent models do not acquire inertia metrics", {
  nm <- structure(list(stress=.13,k=2L,n_best_repeated=3L), class="EO_nmds")
  expect_false(any(grepl("inertia|eigenvalue", EO_interpret(nm)$metrics$metric)))
  gl <- structure(list(k=2L, diagnostics=data.frame(max_abs_gradient=.01,engine_converged=FALSE),lang="pt"),class="EO_gllvm")
  z <- EO_interpret(gl)
  expect_equal(z$lang,"pt")
  expect_true(any(grepl("não confirmada",z$cautions,fixed=TRUE)))
  expect_false(any(grepl("inertia|eigenvalue",z$metrics$metric)))
  expect_error(EO_interpret(gl, alpha=1), "alpha")
  expect_error(EO_interpret(gl, digits=2.5), "digits")
  expect_error(EO_interpret(list()), "contract")
})

test_that("every registered table class has bilingual interpretation text", {
  caps <- EO_capabilities()
  for (cl in c(caps$class, "EO_envfit", "EO_test", "EO_cca_compare")) {
    expect_type(EcoOrd:::eo_interpret_notes(cl, "en"), "character")
    expect_type(EcoOrd:::eo_interpret_notes(cl, "pt"), "character")
  }
})
