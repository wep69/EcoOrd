calibration_08c_env <- function() {
  e <- new.env(parent=globalenv())
  sys.source(system.file('validation','calibrate_permutation_08C.R',package='EcoOrd',mustWork=TRUE),envir=e)
  e
}

test_that('generated profiles and plans respect the declared randomization unit', {
  e <- calibration_08c_env(); set.seed(808)
  for(scenario in c('independent','blocked','clustered')) {
    s <- e$eo08c_generate(scenario,.05)
    expect_true(all(s$x>0)); expect_equal(unname(rowSums(s$x)),rep(1,nrow(s$x)))
    expect_equal(as.integer(table(s$data$group)),rep(nrow(s$x)/2,2))
    scheme <- switch(scenario,independent='iid',blocked='blocked',clustered='cluster')
    p <- e$eo08c_plan(s,39L,20L,scheme)
    expect_true(p$n_generated>0); expect_identical(p$site_id,rownames(s$x))
    if(scenario=='blocked') expect_true(all(apply(p$indices,1,function(i) all(s$block[i]==s$block))))
    if(scenario=='clustered') expect_true(all(apply(p$indices,1,function(i) all(vapply(split(s$unit[i],s$unit),function(z) length(unique(z))==1L,logical(1))))))
  }
})

test_that('five native wrapper statistics and p-values match independent references', {
  e <- calibration_08c_env(); set.seed(91); s <- e$eo08c_generate('independent',.025)
  p <- e$eo08c_plan(s,39L,21L,'iid')
  for(m in c('PERMANOVA','ANOSIM','RDA','CCA','dbRDA')) {
    a <- e$eo08c_one(s,p,m,21L,.05)
    expect_true(a$reference_ok,info=paste(m,a$reason))
    expect_identical(a$status,'ok',info=paste(m,a$reason))
  }
  # Failed plans must not disappear from the outer denominator.
  a <- e$eo08c_one(s,NULL,'RDA',1L,.05,'deliberate failure')
  expect_identical(a$status,'failed'); expect_true(is.na(a$rejected))
  a$scenario <- 'independent'; a$scheme <- 'iid'; a$effect <- 0
  t <- e$eo08c_summary(a,.05)
  expect_equal(t$attempts,1); expect_equal(t$unresolved,1)
  expect_equal(t$all_attempt_lower,0); expect_equal(t$all_attempt_upper,1)
})

test_that('whole-plot and blocked plans agree with native PERMANOVA', {
  e <- calibration_08c_env(); set.seed(92)
  for(scenario in c('blocked','clustered')) {
    s <- e$eo08c_generate(scenario,0)
    p <- e$eo08c_plan(s,39L,22L,if(scenario=='blocked') 'blocked' else 'cluster')
    a <- e$eo08c_one(s,p,'PERMANOVA',22L,.05)
    expect_identical(a$status,'ok',info=a$reason)
  }
})
