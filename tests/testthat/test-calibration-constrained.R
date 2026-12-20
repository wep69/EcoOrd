calibration_08b_env <- function() {
  e <- new.env(parent=globalenv())
  sys.source(system.file('validation','calibrate_constrained_08B.R',package='EcoOrd',mustWork=TRUE),envir=e)
  e
}

test_that('finite population spectra and transformations have independent references', {
  e <- calibration_08b_env(); s <- e$eo08b_support()
  expect_equal(rowSums(s$x),rep(1,6))
  expect_equal(colMeans(s$x),rep(.25,4))
  expect_true(all(s$x>0))
  expect_equal(e$eo08b_spectrum(s$x,s$g,'CA',TRUE),c(4*2*.10^2*2/3,4*2*.035^2*2,4*4*.025^2),tolerance=1e-10)
  expect_equal(e$eo08b_spectrum(s$x,s$g,'CCA',TRUE),c(4*2*.10^2*2/3,4*2*.035^2*2),tolerance=1e-10)
  expect_equal(e$eo08b_spectrum(s$x,s$g,'RDA',TRUE),e$eo08b_spectrum(s$x,s$g,'dbRDA',TRUE))
  expect_error(e$eo08b_spectrum(s$x[1:4,],s$g[1:4],'CCA'), 'absent')
})

test_that('all four native wrappers agree with sample targets and retain attempts', {
  e <- calibration_08b_env()
  # Balanced deterministic sample so smoke is not dependent on an absent group.
  s <- e$eo08b_generate(48L,1L); sup <- e$eo08b_support()
  i <- rep(1:6,8L); s$x[,] <- sup$x[i,]; s$data$group <- factor(sup$g[i],levels=1:3)
  for(m in names(s$truth)) {
    d <- e$eo08b_one(s,m,39L,.95,12L,'iid')
    expect_equal(nrow(d),3L*length(s$truth[[m]]))
    expect_true(all(d$reference_check),info=paste(m,unique(d$reason),collapse='; '))
    expect_true(all(d$status=='ok'),info=paste(m,unique(d$reason),collapse='; '))
    expect_true(all(d$n_used<=39L))
  }
  s$data$group <- factor(rep(1L,48L),levels=1:3)
  d <- e$eo08b_one(s,'CCA',39L,.95,12L,'iid')
  expect_equal(nrow(d),6L); expect_true(all(is.na(d$covered)))
  expect_true(all(d$status=='failed'))
})

test_that('clustered RDA smoke preserves whole-unit draws and denominator', {
  e <- calibration_08b_env(); s <- e$eo08b_generate(12L,4L); sup <- e$eo08b_support()
  g <- rep(rep(1:3,each=4L),each=4L); i <- 2L*g-rep(c(0L,1L),24L)
  s$x[,] <- sup$x[i,]; s$data$group <- factor(g,levels=1:3)
  d <- e$eo08b_one(s,'RDA',39L,.95,17L,'cluster')
  expect_equal(nrow(d),6L)
  expect_true(all(d$reference_check),info=paste(unique(d$reason),collapse='; '))
  expect_true(all(d$status=='ok'),info=paste(unique(d$reason),collapse='; '))
})
