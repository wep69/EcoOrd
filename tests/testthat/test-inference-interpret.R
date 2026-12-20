test_that("PERMANOVA term tests retain their native hypotheses and R2", {
  data(dune, package="vegan")
  data(dune.env, package="vegan")
  f <- EO_test("permanova", formula=dune ~ Management + A1,
               data=dune.env, by="margin", permutations=19, seed=1)
  z <- EO_interpret(f, lang="pt")
  tab <- f$table[!rownames(f$table) %in% c("Residual","Total"),,drop=FALSE]
  expect_equal(z$tests$hypothesis, rownames(tab))
  expect_equal(z$tests$p_raw, as.numeric(tab[["Pr(>F)"]]))
  expect_equal(z$metrics$value[grepl("permanova_r2_",z$metrics$metric)], tab$R2)
  expect_true(any(grepl("R² marginais",z$cautions,fixed=TRUE)))
})

test_that("joint interpretation recomputes threshold reading without changing tests", {
  f <- structure(list(test="permanova",p_value=.04,dispersion=list(p_value=.2),
    joint_table=data.frame(test=c("PERMANOVA","PERMDISP"),p_value=c(.04,.2),mc_se=c(.01,.02),nperm=c(999,999))),
    class=c("EO_permanova_diagnostic","EO_test"))
  pt <- EO_interpret(f,lang="pt",alpha=.05)
  en <- EO_interpret(f,lang="en",alpha=.01)
  expect_equal(pt$inference$joint_state,"detected_not_detected")
  expect_equal(en$inference$joint_state,"not_detected_not_detected")
  expect_equal(pt$tests,en$tests)
  f$dispersion$p_value <- NA_real_
  expect_equal(EO_interpret(f)$inference$joint_state,"unavailable")
})

test_that("CAP correlation squared and parametric p are separate", {
  f <- structure(list(m=2L,loo_percent=75,canonical_correlations=c(.8,.3),
    trace_statistic=.73,variance_explained_m=80,dimension_selection="fixed",
    manova_pillai_p=.02,tests=data.frame(statistic="trace",p_value=.04,mc_se=.01,nperm=99)),class="EO_cap")
  z <- EO_interpret(f)
  expect_equal(sum(z$inference$axes$squared_correlation),.73)
  expect_equal(sum(z$inference$axes$trace_share),1)
  expect_equal(z$inference$parametric_pillai_p,.02)
  expect_equal(nrow(z$tests),1L)
  expect_true(z$inference$mc_near_threshold[1])
})

test_that("nonlinear comparison distinguishes fit difference and valid draws", {
  f <- structure(list(var_total=10,var_ncca=5,var_lcca=3,mode="monte_carlo",
    p_value=NA_real_,mc_se=NA_real_,nperm_done=99L,nperm_valid=98L,nperm_failed=1L),class="EO_cca_compare")
  z <- EO_interpret(f,lang="pt")
  expect_equal(z$inference$increment_share_total,.2)
  expect_equal(z$tests$n_resamples,98)
  expect_true(is.na(z$tests$p_raw))
  expect_equal(z$inference$permutation$failed,1)
})

test_that("envfit and selection retain descriptive evidence and scope", {
  f <- structure(list(vectors=data.frame(variable="pH",r2=.6,p_value=.04,p_adj=.08,mc_se=.02,nperm=99),choices=1:2,p.adjust.method="holm"),class="EO_envfit")
  z <- EO_interpret(f)
  expect_equal(z$inference$vectors$r2,.6)
  expect_equal(z$tests$p_adjusted,.08)
  expect_equal(z$tests$count_basis,"generated_only")
  expect_true(z$inference$mc_near_threshold)
})
