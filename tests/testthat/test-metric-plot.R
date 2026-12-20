test_that("metric plot uses ranked rows and retains signed values", {
  d <- data.frame(id=c("a","b","c","d"),axis_index=1,axis="Axis1",
    correlation=c(-.9,.7,NA,.3),prevalence=c(.5,.5,.5,.02))
  p <- EO_metric_plot(d,"correlation",top_n=2,absolute=TRUE,lang="pt")
  z <- EO_rank_table(d,"correlation",top_n=2,absolute=TRUE,lang="pt")
  expect_s3_class(p,"ggplot")
  expect_identical(attr(p,"eo_metric_data"),z)
  expect_equal(p$data$value,c(-.9,.7))
  expect_true(grepl("magnitude",EO_plot_alt_text(p)))
  expect_equal(ggplot2::ggplot_build(p)$data[[2]]$x,c(-.9,.7))
  expect_error(EO_metric_plot(d,"correlation",min_prevalence=1),"No finite")
})

test_that("Pareto requires normalized unfiltered input and preserves cumulative ties", {
  d <- data.frame(id=rep(c("a","b","c"),2),axis_index=rep(1:2,each=3),
    axis=rep(c("CA1","CA2"),each=3),contribution_relative=c(.4,.4,.2,.5,.3,.2),cos2=.8)
  p <- EO_metric_plot(d,"contribution_relative",style="pareto",top_n=1)
  expect_equal(p$data$value,c(.4,.4,.5))
  expect_equal(p$data$cumulative,c(.8,.8,.5))
  expect_equal(ggplot2::ggplot_build(p)$data[[1]]$y,c(.4,.4,.5))
  expect_error(EO_metric_plot(d[-1,],"contribution_relative",style="pareto"),"summing to one")
  expect_error(EO_metric_plot(d,"contribution_relative",style="pareto",min_cos2=.5),"without display filters")
  expect_error(EO_metric_plot(d,"cos2",style="pareto"),"relative shares")
})

test_that("heatmaps display actual finite cells without filling gaps", {
  d <- data.frame(id=c("a","b","a","b"),axis_index=rep(1:2,each=2),
    cos2=c(.7,NA,.2,.9))
  p <- EO_metric_plot(d,"cos2",style="heatmap",top_n=1)
  expect_equal(nrow(p$data),2)
  expect_equal(p$data$value,c(.7,.9))
  expect_equal(nrow(ggplot2::ggplot_build(p)$data[[1]]),2)
  expect_error(EO_metric_plot(d[,c("id","cos2")][1:2,],"cos2",style="heatmap"),"axis column")
})

test_that("LC circle requires certified weighted orthogonal axes and matched pairs", {
  d <- data.frame(variable=rep(c("a","b"),2),axis_index=rep(1:2,each=2),
    axis=rep(c("LC1","LC2"),each=2),lc_correlation=c(.6,-.4,.8,.2))
  expect_error(EO_metric_plot(d,"lc_correlation",style="circle"),"verified LC geometry")
  attr(d,"metric_metadata") <- list(geometry=list(axes=c("LC1","LC2"),lc_correlation_gram=diag(2)))
  p <- EO_metric_plot(d,"lc_correlation",style="circle")
  expect_equal(attr(p,"eo_circle_data")$x,c(.6,-.4))
  expect_equal(attr(p,"eo_circle_data")$y,c(.8,.2))
  expect_true(length(ggplot2::ggplot_build(p)$data)>0)
  expect_error(EO_metric_plot(d,"lc_correlation",style="circle",top_n=1),"without rank filters")
  bad <- d; attr(bad,"metric_metadata")$geometry$lc_correlation_gram[1,2] <- .3
  expect_error(EO_metric_plot(bad,"lc_correlation",style="circle"),"not verified weighted orthogonal")
  d$lc_correlation[1] <- .9
  expect_error(EO_metric_plot(d,"lc_correlation",style="circle"),"Invalid paired")
})

test_that("real metric views feed figures and LC orthogonality is recorded", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_ca(dune)
  d <- EO_table(f,"contributions",entity="species",axes=1:2)
  p <- EO_metric_plot(d,"contribution_relative",style="bar",top_n=3)
  expect_equal(attr(p,"eo_metric_data")$contribution_relative,p$data$value)
  g <- EO_rda(dune,~ A1+Management,dune.env,permutations=19,seed=1)
  e <- EO_table(g,"environment_associations",axes=1:2)
  gram <- attr(e,"metric_metadata")$geometry$lc_correlation_gram
  expect_equal(unname(gram[1:2,1:2]),diag(2),tolerance=1e-7)
  expect_s3_class(EO_metric_plot(e,"lc_correlation",style="circle"),"ggplot")
})

test_that("PNG PDF and Cairo SVG exports retain alternative text sidecars", {
  d <- data.frame(id=c("a","b"),cos2=c(.3,.7))
  p <- EO_metric_plot(d,"cos2",lang="pt")
  for (ext in c("png","pdf",if (EcoOrd:::eo_svg_device_ok()) "svg")) {
    f <- tempfile(fileext=paste0(".",ext))
    EO_save_plot(p,f,width=4,height=3,dpi=150)
    side <- paste0(tools::file_path_sans_ext(f),".alt.txt")
    expect_true(file.exists(f) && file.info(f)$size>0)
    expect_true(file.exists(side))
    expect_equal(readLines(side,warn=FALSE),EO_plot_alt_text(p))
    unlink(c(f,side))
  }
})


test_that("absolute cumulative curves retain units and input totals", {
  d <- data.frame(id=c("a","b","c"),axis_index=1,contribution_absolute=c(2,3,1))
  p <- EO_metric_plot(d,"contribution_absolute",style="cumulative",top_n=2)
  expect_equal(p$data$cumulative,c(3,5))
  expect_equal(attr(p,"eo_metric_data")$contribution_absolute,c(3,2))
  expect_error(EO_metric_plot(d,"contribution_absolute",style="pareto"),"relative shares")
})
