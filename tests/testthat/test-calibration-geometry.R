calibration_08e_env <- function() {
  e <- new.env(parent=globalenv())
  sys.source(system.file('validation','calibrate_geometry_08E.R',package='EcoOrd',mustWork=TRUE),envir=e)
  e
}
test_that('reference geometry separates euclidification from square-root sensitivity', {
  e <- calibration_08e_env()
  d <- as.dist(matrix(c(0,1,2,1,1,0,1,2,2,1,0,1,1,2,1,0),4,4))
  raw <- e$eo08e_geometry(d,'raw'); l <- e$eo08e_geometry(d,'lingoes'); c <- e$eo08e_geometry(d,'cailliez')
  expect_equal(raw$negative,1L); expect_equal(l$constant,1)
  expect_equal(c$constant,sqrt(2),tolerance=1e-7)
  expect_equal(l$negative,0L); expect_equal(c$negative,0L)
  expect_equal(e$eo08e_geometry(d,'sqrt')$negative,0L)
  bad <- as.dist(matrix(c(0,1,9,1,0,1,9,1,0),3,3))
  expect_gt(e$eo08e_geometry(bad,'sqrt')$negative,0)
})
test_that('community distances and native endpoints agree with references', {
  e <- calibration_08e_env(); set.seed(815)
  s <- e$eo08e_generate(1,'balanced'); p <- EO_permutation_plan(EO_design_audit(rownames(s$z)),39L,seed=816L)
  for(method in c('bray','jaccard')) {
    d <- e$eo08e_distance(s$z,method)
    expect_equal(as.numeric(d),as.numeric(vegan::vegdist(s$z,method=method,binary=method=='jaccard')))
    for(mode in c('raw','sqrt','lingoes','cailliez')) {
      a <- e$eo08e_one(d,s$g,p,mode,.05)
      expect_true(a$reference_ok,info=a$reason); expect_true(a$pcoa_ok,info=a$reason)
      expect_true(a$permanova_ok,info=a$reason); expect_true(a$permdisp_ok,info=a$reason); expect_true(a$dbrda_ok,info=a$reason)
    }
  }
})
test_that('missing plans stay unresolved without losing geometric checks', {
  e <- calibration_08e_env(); set.seed(817); s <- e$eo08e_generate(0,'balanced')
  a <- e$eo08e_one(e$eo08e_distance(s$z,'bray'),s$g,NULL,'lingoes',.05)
  a$allocation <- 'balanced'; a$shift <- 0; a$distance <- 'bray'
  t <- e$eo08e_summary(a,.05)
  expect_true(a$reference_ok); expect_equal(t$unresolved,rep(1L,3)); expect_equal(t$all_attempt_upper,rep(1,3)); expect_equal(t$all_attempt_lower,rep(0,3))
})
