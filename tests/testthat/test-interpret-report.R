test_that("report integrates separate fitted results and explicitly supplied guidance", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  f <- EO_rda(dune, ~ Management + A1, dune.env, permutations=19, seed=1)
  a <- EO_test("permanova", x=dune, grouping=dune.env$Management, permutations=19, seed=2)
  rec <- EO_recommend(dune, goal="environment", environment=dune.env, lang="pt")
  # Caller text must be escaped, never inserted as active HTML.
  rec$cautions <- c(rec$cautions,"<script>test & escape</script>")
  set.seed(15); before <- .Random.seed; f_before <- f
  out <- EO_report_bundle(f, test=a, bootstrap=FALSE, recommendation=rec,
    lang="pt", supplementary=list(a), file=tempfile(fileext=".html"))
  html <- paste(readLines(out, warn=FALSE, encoding="UTF-8"), collapse="\n")
  ## Byte comparison of a captured copy: the test environment itself changes
  ## (new bindings) and is part of the serialization of environments.
  expect_identical(serialize(f,NULL),serialize(f_before,NULL))
  expect_identical(.Random.seed,before)
  expect_identical(attr(out,"n.interpreted"),3L)
  expect_identical(attr(out,"interpretation.lang"),"pt")
  expect_true(grepl("Análise principal (EO_rda)",html,fixed=TRUE))
  expect_true(grepl("Teste fornecido (EO_test)",html,fixed=TRUE))
  expect_true(grepl("Análise complementar 1 (EO_test)",html,fixed=TRUE))
  expect_true(grepl("Original global permutation test stored at fit time",html,fixed=TRUE))
  expect_true(grepl("Orientação metodológica fornecida pelo usuário",html,fixed=TRUE))
  expect_true(grepl("&lt;script&gt;test &amp; escape&lt;/script&gt;",html,fixed=TRUE))
  expect_false(grepl("<script>test",html,fixed=TRUE))
  expect_true(grepl("Bootstrap skipped",html,fixed=TRUE))
  expect_true(grepl("count_basis",html,fixed=TRUE))
})

test_that("scientific HTML uses native interpretation values and exact displayed counts", {
  x <- structure(list(test="anosim", statistic=c(R=.25), p_value=.01234,
    mc_se=.00123, nperm=123456L),class="EO_test")
  z <- EO_interpret(x,lang="pt",digits=5)
  h <- EcoOrd:::eo_report_scientific_html(x,"Teste","pt",.05,5L,200L)
  expect_equal(z$tests$p_raw,.01234)
  expect_true(grepl("0,01234",h,fixed=TRUE))
  expect_true(grepl("123456",h,fixed=TRUE))
  expect_true(grepl("p_adjusted",h,fixed=TRUE))
  expect_true(grepl("mc_se",h,fixed=TRUE))
  expect_false(grepl("<script",h,fixed=TRUE))
  tab <- data.frame(x=1:3)
  expect_true(grepl("Tabela limitada às primeiras 2 linhas",EcoOrd:::eo_report_table_html(tab,max_rows=2,lang="pt"),fixed=TRUE))
})

test_that("supplementary methods use interpretation only and record failures", {
  data(dune, package="vegan")
  f <- EO_ca(dune)
  prc <- structure(list(axis=2L, reference="Control", transform="log1p",
    axes=data.frame(axis=1:2,pct_constrained=c(70,30),pct_total=c(35,15)),
    curves=data.frame(coefficient=c(0,-1,2)), species=data.frame(weight=c(-1,1)),
    tests=data.frame(test="global",p_value=NA_real_,mode="not_requested")),class="EO_prc")
  bad <- structure(list(fractions=data.frame(fraction="a", adj_r_squared=0), moran="invalid"),class="EO_spatial_rda")
  o <- EO_report_bundle(f,bootstrap=FALSE,supplementary=list(prc,bad),file=tempfile(fileext=".html"))
  h <- paste(readLines(o,warn=FALSE,encoding="UTF-8"),collapse="\n")
  expect_true(grepl("Supplementary analysis 1 (EO_prc)",h,fixed=TRUE))
  expect_true(grepl("not_requested",h,fixed=TRUE))
  expect_true(any(grepl("EO_interpret Supplementary analysis 2",attr(o,"failures"),fixed=TRUE)))
  expect_identical(attr(o,"n.interpreted"),2L)
  expect_error(EO_report_bundle(f,bootstrap=FALSE,supplementary=list(list()),file=tempfile()),"supplementary")
  expect_error(EO_report_bundle(f,bootstrap=FALSE,recommendation=list(),file=tempfile()),"recommendation")
  expect_error(EO_report_bundle(f,bootstrap=FALSE,alpha=0,file=tempfile()),"alpha")
})

test_that("historical nonlinear frequencies without verified mode are excluded", {
  f <- structure(list(var_explained=2,tot_variance=4,
    perm_test=list(p_value=.04,mc_se=.01,nperm_done=99L)),class="EO_cca_nonlinear")
  z <- EO_interpret(f,lang="pt")
  expect_equal(nrow(z$tests),0L)
  expect_true(any(grepl("não verificável",z$cautions,fixed=TRUE)))
  f$perm_test$mode <- "monte_carlo"; f$perm_test$nperm_valid <- 99L
  f$comparison <- list(mode="monte_carlo",p_value=.06,mc_se=.02,nperm_valid=199L)
  z <- EO_interpret(f)
  expect_equal(z$tests$family,c("global_null","global_null_comparison"))
  expect_equal(z$tests$p_raw,c(.04,.06))
  expect_equal(z$tests$n_resamples,c(99,199))
})
