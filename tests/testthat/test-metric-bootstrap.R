test_that("metric resampling preserves whole sampling units", {
  ids <- paste0("S",1:9)
  u <- rep(c("a","b","c"),c(2,3,4))
  d <- EO_design_audit(ids,u,design="repeated",time=sequence(c(2,3,4)))
  s <- EcoOrd:::eo_metric_boot_design(d,ids)
  set.seed(1)
  for (b in 1:10) {
    i <- EcoOrd:::eo_metric_boot_draw(s,length(ids))
    counts <- tabulate(i,nbins=length(ids))
    expect_true(all(vapply(split(counts,u),function(x) length(unique(x))==1L,logical(1))))
    expect_equal(sum(vapply(split(counts,u),function(x) as.integer(x[1]),integer(1))),3)
  }
  expect_error(EcoOrd:::eo_metric_boot_design(EO_design_audit(ids,u),ids),"Unsupported")
  d <- EO_design_audit(ids,design="blocked",block=u)
  s <- EcoOrd:::eo_metric_boot_design(d,ids)
  i <- EcoOrd:::eo_metric_boot_draw(s,length(ids))
  expect_equal(unname(table(u[i])),unname(table(u)))
  expect_error(EcoOrd:::eo_metric_boot_design(d,rev(ids)),"aligned")
})

test_that("spectral matching preserves eigenaxis order and rejects ties", {
  z <- cbind(a=c(-3,-1,1,3),b=c(1,-1,-1,1))
  r <- list(z=z,eig=c(4,1)); y <- list(z=sweep(z,2,c(-1,1),`*`),eig=c(4,1))
  a <- EcoOrd:::eo_metric_boot_align(r,y,1:4,1:2,.7,.05)
  expect_true(a$ok); expect_equal(a$sign,c(-1,1)); expect_equal(a$similarity,1)
  y$z <- y$z[,2:1]; expect_false(EcoOrd:::eo_metric_boot_align(r,y,1:4,1:2,.7,.05)$ok)
  y$z <- z; y$eig <- c(1,.99)
  expect_false(EcoOrd:::eo_metric_boot_align(r,y,1:4,1:2,.7,.05)$ok)
})

test_that("nonmetric alignment rotates without dilating", {
  z <- cbind(a=c(-3,-1,1,3),b=c(1,-1,-1,1))
  Q <- matrix(c(0,-1,1,0),2)
  y <- sweep(2*z%*%Q,2,c(4,5),`+`)
  a <- EcoOrd:::eo_metric_boot_align(list(z=z),list(z=y),1:4,1:2,.7,.05,TRUE)
  expect_true(a$ok); expect_equal(unname(a$rotated),unname(2*z),tolerance=1e-8)
  expect_equal(crossprod(a$rotation),diag(2),tolerance=1e-8)
})

test_that("metric intervals and ranking counts have distinct denominators", {
  key <- data.frame(id=c("a","b"),axis="CA1",axis_index=1L)
  v <- matrix(c(.2,.4,NA,.6,.8,.6,.5,.4),4)
  rank <- matrix(c(0,0,NA,1,1,1,NA,0),4)
  s <- EcoOrd:::eo_metric_boot_summary(c(.4,.6),key,v,rank,.95,.8,2)
  expect_equal(s$B_valid,c(3,4)); expect_equal(s$rank_valid,c(3,3))
  expect_true(is.na(s$lower[1])); expect_equal(s$lower[2],unname(quantile(v[,2],.025)))
  expect_equal(s$top_frequency,c(1/3,2/3)); expect_false(any(s$rank_threshold_met))
})

test_that("CA bootstrap replays a fixed seed and preserves contribution units", {
  x <- cbind(A=c(30:35,6:11),B=c(6:11,30:35),C=c(10,12,9,11,13,10,9,12,10,13,11,9))
  rownames(x) <- paste0("S",seq_len(nrow(x)))
  f <- EO_ca(x); d <- EO_design_audit(rownames(x))
  b <- EO_metric_bootstrap(f,"contributions","contribution_relative",1,d,B=15,min_count=2,seed=2)
  b2 <- EO_metric_bootstrap(f,"contributions","contribution_relative",1,d,B=15,min_count=2,seed=2)
  expect_equal(b$indices,b2$indices); expect_equal(b$draw_values,b2$draw_values)
  expect_equal(b$B.used+b$B.failed,15); expect_gt(b$B.used,0)
  expect_equal(unname(rowSums(b$draw_values)[b$audit$status=="complete"]),rep(1,sum(b$audit$status=="complete")),tolerance=1e-8)
  p <- EO_metric_bootstrap_plot(b,top_n=2)
  expect_s3_class(p,"ggplot"); expect_true(nzchar(EO_plot_alt_text(p)))
  expect_true(length(ggplot2::ggplot_build(p)$data)>0)
})

test_that("standard constrained refits replay paired predictor columns", {
  x <- cbind(A=20+1:12,B=35-1:12,C=10+c(1,2,3,2,1,2,3,1,2,3,2,1))
  rownames(x) <- paste0("S",1:12)
  d <- data.frame(g=seq_len(12),row.names=rownames(x))
  f <- EO_rda(x,~g,d,transform="none",permutations=19,seed=1)
  b <- EO_metric_bootstrap(f,"environment_associations","lc_correlation",1,
    EO_design_audit(rownames(x)),B=9,min_count=2,seed=1)
  expect_gt(b$B.used,0)
  expect_equal(b$draw_values[is.finite(b$draw_values)],rep(b$summary$estimate,b$B.used),tolerance=1e-8)
})

test_that("distance and correspondence refits recover identity-draw geometry", {
  x <- cbind(A=c(30:35,6:11),B=c(6:11,30:35),C=c(10,12,9,11,13,10,9,12,10,13,11,9))
  rownames(x) <- paste0("S",1:12)
  d <- data.frame(g=c(rep(0,6),rep(1,6)),row.names=rownames(x))
  fits <- list(EO_pcoa(x,distance="euclidean"),
    EO_cca(x,~g,d,permutations=19,seed=1),
    EO_dbrda(x,~g,d,distance="euclidean",permutations=19,seed=1))
  for (f in fits) {
    cls <- class(f)[1L]
    b <- EcoOrd:::eo_metric_boot_refit(f,cls,1:12)
    a <- EcoOrd:::eo_metric_boot_basis(f,cls)
    z <- EcoOrd:::eo_metric_boot_basis(b,cls)
    expect_equal(unname(a$eig),unname(z$eig),tolerance=1e-8)
    expect_equal(abs(unname(cor(a$z[,1],z$z[,1]))),1,tolerance=1e-8)
  }
})
