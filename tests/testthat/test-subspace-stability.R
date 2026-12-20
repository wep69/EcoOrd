# Synthetic attempted audit with failed, partial, rank-deficient and nonconverged draws.
eo_joint_fixture <- function() {
  structure(list(B=6L,context="sites",ci_scores=data.frame(axis=1:3),
    audit=data.frame(draw=1:6,status=c("valid","partial","valid","failed","nonconverged","valid"),
      converged=c(NA,NA,NA,NA,FALSE,NA),successful_replica=c(1,2,3,NA,4,5)),
    subspace_diagnostics=data.frame(draw=c(1,2,3,5,6),full_selected_rank=c(TRUE,TRUE,FALSE,TRUE,TRUE),
      rank_reference=3,rank_replicate=c(3,3,2,3,3),max_angle_deg=c(5,30,5,2,NA),
      projection_distance=c(.1,.8,1,.03,NA),similarity=c(.98,.96,NA,.999,.99))),class="EO_bootstrap")
}
test_that("joint support preserves attempted and conditional denominators", {
  b <- eo_joint_fixture()
  s <- EO_subspace_stability(b,min_count=2,min_valid=0)
  expect_equal(s$draws$joint_pass,c(TRUE,FALSE,FALSE,NA,NA,NA))
  expect_equal(s$summary$n_valid,rep(2,3))
  expect_equal(s$frequencies$n_evaluable,c(4,3))
  expect_equal(s$frequencies$n_pass,c(3,1))
  expect_equal(s$frequencies$attempted_support,c(.5,1/6))
  expect_equal(s$frequencies$conditional_frequency,c(.75,1/3))
  expect_true(all(is.na(EO_subspace_stability(b,min_count=3,min_valid=0)$summary$median)))
  b$context <- "null"; expect_error(EO_subspace_stability(b),"non-null")
})
test_that("batch is invariant to row order and records mismatched sites", {
  data(dune,package="vegan",envir=environment())
  a <- EO_pcoa(dune,distance="bray",correction="lingoes")
  b <- a; b$distance_method <- "jaccard"
  x <- a$site_scores; j <- rev(seq_len(nrow(x)))
  b$site_scores <- x[j,,drop=FALSE]
  b$site_scores[,1:2] <- b$site_scores[,1:2] %*% matrix(c(0,1,-1,0),2)
  c <- a; rownames(c$site_scores)[1] <- "other"
  z <- EO_sensitivity_batch(list(a=a,b=b,c=c))
  expect_equal(z$summary$status,c("ok","failed","failed"))
  expect_equal(z$summary$similarity[1],1,tolerance=1e-8)
  expect_lt(z$summary$max_angle_deg[1],1e-5)
  expect_equal(z$summary$reference_distance_method[1],"bray")
  expect_s3_class(EO_stability_plot(z),"ggplot")
})
test_that("third-axis screen separates identification and geometry", {
  data(dune,package="vegan",envir=environment())
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  x <- EcoOrd:::eo_boot_ref_scores(f); skip_if(ncol(x)<3)
  b <- eo_joint_fixture(); b$method <- "bootstrap (sites) of EO_pcoa"
  b$ci_scores <- data.frame(site=rep(rownames(x),each=3),axis=rep(1:3,nrow(x)),estimate=as.vector(t(x[,1:3])))
  b$ci_eigenvalues <- data.frame(axis=1:3,estimate=EcoOrd:::eo_boot_ref_eigenvalues(f)[1:3])
  b$axis_correspondence <- data.frame(draw=c(1,2,3,5,6),axis=3L,ordered_eligible=c(TRUE,TRUE,FALSE,TRUE,TRUE))
  z <- EO_third_axis_stability(f,b,min_count=1,min_valid=0,min_support=.5)
  expect_equal(z$decision$n_pass,1)
  expect_false(z$decision$supported_3d)
  b$ci_scores$estimate[1] <- b$ci_scores$estimate[1]+1
  expect_error(EO_third_axis_stability(f,b),"scores do not match")
})
test_that("stored stability section renders with explicit denominators", {
  s <- EO_subspace_stability(eo_joint_fixture(),min_count=1,min_valid=0)
  h <- EcoOrd:::eo_report_stability_html(s,"Joint <audit>","en",200L,4L,4,3,72)
  expect_match(h,"Joint &lt;audit&gt;",fixed=TRUE)
  expect_match(h,"B_attempted",fixed=TRUE)
  expect_match(h,"attempted_support",fixed=TRUE)
})
