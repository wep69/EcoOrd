test_that("PRC reads retained axis and both inertia denominators without refitting", {
  f <- structure(list(axis=2L, reference="Control", transform="log1p",
    axes=data.frame(axis=1:2,pct_constrained=c(70,30),pct_total=c(35,15)),
    curves=data.frame(coefficient=c(0,-1,2)), species=data.frame(weight=c(-1,1)),
    tests=data.frame(test="global",p_value=NA_real_,mode="not_requested")), class="EO_prc")
  old <- serialize(f,NULL); pt <- EO_interpret(f,lang="pt"); en <- EO_interpret(f,lang="en")
  expect_identical(serialize(f,NULL),old)
  expect_identical(pt$complementary,en$complementary)
  expect_true(any(grepl("30% / 15%", pt$text, fixed=TRUE)))
  expect_equal(pt$tests$status,"not_requested")
})

test_that("spatial diagnostics retain signed fractions and compare only finite pairs", {
  f <- structure(list(fractions=data.frame(fraction=c("pure_environment","pure_space","shared","residual"),adj_r_squared=c(.2,.3,-.1,.6)),
    moran=data.frame(environment_residual_I=c(.4,-.4,NA),joint_residual_I=c(-.1,.5,.1)), selected="MEM1",residual_df=9L),class="EO_spatial_rda")
  z <- EO_interpret(f,lang="pt")$complementary
  expect_equal(z$negative_fractions,1)
  expect_equal(z$reduced_absolute_I,1)
  expect_equal(z$comparable_species,2)
  expect_equal(z$fractions$adj_r_squared[3],-.1)
  m <- structure(list(basis=matrix(1,3,2),threshold=2,units="m",spectrum=data.frame(moran_I=c(-.2,.4),near_tie=c(TRUE,FALSE))),class="EO_dbmem")
  expect_equal(EO_interpret(m)$complementary$moran_range,c(-.2,.4))
  expect_equal(EO_interpret(m)$complementary$near_tied,1)
})

test_that("RLQ and fourth corner retain distinct statistics and test families", {
  a <- structure(list(axes=data.frame(pct_coinertia=c(70,20,10),retained=c(TRUE,TRUE,FALSE))),class="EO_rlq")
  z <- EO_interpret(a,lang="en")
  expect_true(any(grepl("90%",z$text,fixed=TRUE)))
  expect_equal(nrow(z$tests),0)
  t <- data.frame(environment="pH",trait="height",statistic_type="r_squared",statistic=.3,p_model2=.01,p_model4=.04,B_model2=99,B_model4=99,mcse_model2=.01,mcse_model4=.02,p_value=.04,mcse=.02,p_adjusted=.04,adjustment="holm",status="ok")
  f <- structure(list(tests=t,global=NULL,modeltype=6L),class="EO_fourthcorner")
  z <- EO_interpret(f)
  expect_equal(z$tests$p_raw,c(.01,.04,.04))
  expect_equal(z$complementary$n_pairs,1L)
  expect_equal(z$complementary$adjustment,"holm")
})

test_that("species association summaries preserve IndVal and undefined SIMPER percentages", {
  t <- data.frame(species="sp1",specificity=.5,fidelity=.8,indval=.4,p_value=.03,p_adjusted=.06,mc_se=.01,nperm=99)
  f <- structure(list(table=t,func="IndVal.g",adjust="holm",family_size=1L),class="EO_indicator")
  z <- EO_interpret(f)
  expect_equal(z$complementary$species$indval,.4)
  expect_equal(z$tests$p_adjusted,.06)
  s <- structure(list(table=data.frame(species="sp1",pair="A / B",percent=NA_real_),pairs=data.frame(overall=0)),class="EO_simper")
  expect_true(is.na(EO_interpret(s)$complementary$species$percent))
})

test_that("model diagnostics do not fabricate convergence or global hypothesis labels", {
  f <- structure(list(family="poisson",diagnostics=data.frame(B_requested=99,B_completed=99,resampling_complete=FALSE,nonfinite_residuals=1,warnings=1),tests=data.frame(hypothesis="all predictors vs intercept",p_value=NA_real_,B_completed=99),species=data.frame(),adjust="holm"),class="EO_mvabund")
  z <- EO_interpret(f,lang="en")
  expect_equal(z$tests$hypothesis,"all predictors vs intercept")
  expect_true(is.na(z$tests$p_raw))
  expect_false(z$complementary$diagnostics$resampling_complete)
  expect_true(any(grepl("not established",z$text,fixed=TRUE)))
  expect_false(any(grepl("inertia|eigenvalue",z$metrics$metric)))
})

test_that("actual PRC fit supplies native tables to interpretation", {
  set.seed(42)
  u <- rep(1:6,each=3); tt <- rep(1:3,6)
  g <- rep(rep(c("Control","Treatment"),each=3),each=3)
  x <- matrix(stats::rpois(90,10)+1L,18,5,dimnames=list(paste0("P",1:18),paste0("sp",1:5)))
  f <- EO_prc(x,g,tt,u,reference="Control")
  z <- EO_interpret(f,lang="pt")
  expect_equal(z$complementary$axes,EO_table(f,"axes"))
  expect_equal(z$complementary$species,EO_table(f,"species"))
})
