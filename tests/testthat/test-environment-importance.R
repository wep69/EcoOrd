test_that("weighted association kernel matches direct weighted correlations", {
  x <- cbind(x=c(1,2,5,7), constant=rep(1,4))
  y <- cbind(a=c(2,4,1,3), b=c(1,3,5,8))
  w <- c(.1,.2,.3,.4)
  center <- function(m) sweep(sweep(m,2,colSums(sweep(m,1,w,`*`)),`-`),1,sqrt(w),`*`)
  a <- EcoOrd:::eo_environment_cor(center(x),center(y))
  ref <- stats::cov.wt(cbind(x[,1],y),wt=w,cor=TRUE)$cor[1,2:3]
  expect_equal(as.numeric(a[1,]),as.numeric(ref),tolerance=1e-12)
  expect_true(all(is.na(a[2,])))
  expect_equal(EcoOrd:::eo_environment_cor(center(x)*10,center(y)/2),a,tolerance=1e-12)
})

test_that("environmental metrics preserve native scores and separate geometry from effects", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_rda(dune,~ A1 + Management,dune.env,permutations=19,seed=1)
  set.seed(7); old <- .Random.seed
  z <- EO_environment_importance(f)
  expect_identical(.Random.seed,old)
  expect_null(z$marginal)
  expect_equal(z$marginal_source,"not_requested")
  expect_true(all(is.na(z$associations$contribution_absolute)))
  expect_equal(z$associations$lc_cos2,z$associations$lc_correlation^2)
  expect_equal(as.numeric(tapply(z$associations$relative_lc_squared,z$associations$axis_index,sum,na.rm=TRUE)),rep(1,length(z$geometry$axes)))
  expect_equal(z$sequential$p_value,f$terms_table$p_value)
  expect_equal(EO_environment_importance(f,axes=1)$associations,z$associations[z$associations$axis_index==1,])
})

test_that("CCA uses row masses and partial models remove conditions", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_cca(dune,~ Management + Condition(A1),dune.env,permutations=19,seed=1)
  z <- EO_environment_importance(f)
  expect_equal(z$geometry$weights,as.numeric(f$row_weights)/sum(f$row_weights))
  expect_true(z$geometry$partial)
  expect_true(length(z$geometry$condition_columns)>0)
  expect_true(any(is.finite(z$associations$partial_lc_correlation)))
  expect_true(all(abs(z$associations$partial_lc_correlation[is.finite(z$associations$partial_lc_correlation)])<=1))
})

test_that("marginal test is explicit, adjusted and compatible with a fixed plan", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_rda(dune,~ Management + A1,dune.env,permutations=19,seed=1)
  plan <- EO_permutation_plan(EO_design_audit(rownames(f$x)),19,seed=4)
  z <- EO_environment_importance(f,permutations=plan,adjust="BH",seed=2)
  ref <- stats::anova(f$fit,by="margin",permutations=plan$indices)
  expect_equal(z$marginal$p_value,as.numeric(ref[z$marginal$hypothesis,"Pr(>F)"]))
  expect_equal(z$marginal$p_adjusted,stats::p.adjust(z$marginal$p_value,"BH"))
  expect_equal(z$marginal$share_total,z$marginal$sumsq/f$fit$tot.chi)
  expect_identical(z$permutation_plan,plan)
  expect_error(EO_environment_importance(f,axes=0),"axes")
})

test_that("dbRDA returns only positive constrained axes", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_dbrda(dune,~ Management + A1,dune.env,correction="lingoes",permutations=19,seed=1)
  z <- EO_environment_importance(f)
  expect_equal(length(z$geometry$axes),sum(f$eigenvalues_constrained>0))
  expect_true(all(is.na(z$associations$contribution_absolute)))
})
