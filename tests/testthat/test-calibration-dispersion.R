calibration_08d_env <- function() {
  e <- new.env(parent=globalenv())
  sys.source(system.file('validation','calibrate_dispersion_08D.R',package='EcoOrd',mustWork=TRUE),envir=e)
  e
}

test_that('dispersion generator and Euclidean centroid calculations respect allocation', {
  e <- calibration_08d_env(); set.seed(804)
  s <- e$eo08d_generate('small_high',0,2)
  expect_equal(as.integer(table(s$g)),c(24L,12L))
  v <- e$eo08d_centroid(s$z,s$g,FALSE)
  z <- s$z; z[s$g=='B',1] <- z[s$g=='B',1]+20
  expect_equal(e$eo08d_centroid(z,s$g,FALSE),v)
  expect_equal(e$eo08d_centroid(s$z,s$g,TRUE),v*sqrt(c(rep(24/23,24),rep(12/11,12))))
})

test_that('native joint tests agree with reference and preserve PERMANOVA across centre choices', {
  e <- calibration_08d_env(); set.seed(805)
  s <- e$eo08d_generate('large_high',1,2)
  p <- EO_permutation_plan(EO_design_audit(rownames(s$z)),39L,seed=101L)
  results <- list(); k <- 0L
  for(t in c('centroid','median')) for(b in c(FALSE,TRUE)) {
    a <- e$eo08d_one(s,p,t,b,.05); k <- k+1L; results[[k]] <- a
    expect_true(a$location_ok,info=a$reason); expect_true(a$dispersion_ok,info=a$reason)
  }
  expect_equal(length(unique(vapply(results,function(x)x$permanova_p,numeric(1)))),1L)
})

test_that('unresolved endpoints remain in denominators and joint states', {
  e <- calibration_08d_env(); set.seed(806); s <- e$eo08d_generate('balanced',0,1)
  a <- e$eo08d_one(s,NULL,'median',TRUE,.05,'test failure')
  a$allocation <- 'balanced'; a$shift <- 0; a$ratio <- 1
  b <- a; b$location_reject <- TRUE; b$dispersion_reject <- FALSE
  t <- e$eo08d_summary(rbind(a,b),.05)
  expect_equal(t$marginal$attempts,c(2L,2L)); expect_equal(t$marginal$unresolved,c(1,1))
  expect_equal(t$marginal$all_attempt_lower,c(.5,0)); expect_equal(t$marginal$all_attempt_upper,c(1,.5))
  expect_equal(t$joint$permanova_only,1); expect_equal(t$joint$unresolved,1)
})
