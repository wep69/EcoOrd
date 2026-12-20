test_that("basic and corrected normal intervals agree with their definitions", {
  x <- seq(1,5,length.out=200)
  p <- EO_bootstrap_interval(2,x)$summary
  b <- EO_bootstrap_interval(2,x,type="basic")$summary
  z <- EO_bootstrap_interval(2,x,type="normal")$summary
  expect_equal(c(b$lower,b$upper),4-c(p$upper,p$lower))
  expect_equal(mean(c(z$lower,z$upper)),1)
  expect_equal(z$bias,1)
})
test_that("attempt denominators and unresolved Monte Carlo tails are explicit", {
  b <- EO_bootstrap_interval(2,c(1:20,rep(NA_real_,5)),min_count=20)
  expect_equal(b$summary$n_used,20)
  expect_equal(b$summary$valid_fraction,.8)
  expect_true(any(!b$quantile_mc$bounded))
  expect_equal(EO_bootstrap_interval(2,c(1:20,rep(NA_real_,6)))$summary$status,"insufficient_draws")
})
test_that("BCa requires complete compatible deletion statistics", {
  x <- seq(-2,2,length.out=200)
  expect_error(EO_bootstrap_interval(0,x,type="bca"),"deletion units")
  b <- EO_bootstrap_interval(0,x,type="bca",jackknife=c(-1,0,1),unit_ids=letters[1:3],scheme="iid")
  expect_equal(b$summary$status,"ok")
  expect_equal(b$summary$acceleration,0)
  expect_equal(b$summary$lower,unname(quantile(x,.025)))
  bad <- EO_bootstrap_interval(0,x,type="bca",jackknife=c(-1,NA,1),unit_ids=letters[1:3],scheme="iid")
  expect_true(is.na(bad$summary$lower))
  expect_false(EcoOrd:::eo_boot_ci_one(0,x,jack=c(-1,NA,1,2))$bca_ok)
})
test_that("Bonferroni counts the full declared family and checks names", {
  x <- cbind(a=seq(-1,1,length.out=100),b=seq(-2,2,length.out=100))
  z <- EO_bootstrap_interval(c(a=0,b=0),x,family="bonferroni")
  expect_equal(z$settings$marginal_level,.975)
  expect_equal(z$summary$p_lower,rep(.0125,2))
  expect_error(EO_bootstrap_interval(c(b=0,a=0),x),"names")
})
test_that("new EO_bootstrap interval choices use stored accepted draws", {
  data(dune,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  b <- EO_bootstrap(f,B=29,axes=1,seed=2026,type="basic")
  expect_equal(b$ci_eigenvalues$lower,2*b$ci_eigenvalues$estimate-b$ci_eigenvalues$upper_percentile)
  expect_equal(b$ci_eigenvalues$upper,2*b$ci_eigenvalues$estimate-b$ci_eigenvalues$lower_percentile)
})
