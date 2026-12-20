test_that("static projections preserve the same three-dimensional coordinates", {
  data(dune,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  p <- suppressWarnings(EO_ordination_3d(f,species="supplementary",labels="species",max_labels=3,require_justification=FALSE))
  a <- attr(p,"eo_3d_data"); b <- attr(p,"eo_3d_projection_data")
  expect_equal(unname(as.matrix(a$sites[,c("x","y","z")])),unname(f$site_scores[,1:3]))
  expect_equal(nrow(b$sites),3*nrow(dune)); expect_equal(nrow(a$labels),3)
  expect_equal(unname(as.matrix(a$species[,c("x","y","z")])),unname(sweep(crossprod(as.matrix(dune),as.matrix(a$sites[,c("x","y","z")])),1,colSums(dune),`/`)))
  expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  expect_error(EO_ordination_3d(f,axes=c(3,2,1)),"increasing")
  expect_error(EO_ordination_3d(f,axes=c(1,2,4)),class="EO_plot3d_not_justified")
})

test_that("linear constrained geometry uses native LC and WA scaling", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_cca(dune,~ A1+Management,dune.env,permutations=19,seed=1)
  for(basis in c("lc","wa")) {
    a <- attr(suppressWarnings(EO_ordination_3d(f,site_scores=basis,scaling=2,arrow_multiplier=2,require_justification=FALSE)),"eo_3d_data")
    expect_equal(unname(as.matrix(a$sites[,c("x","y","z")])),unname(vegan::scores(f$fit,display=basis,choices=1:3,scaling=2)))
    expect_equal(a$arrows[,c("x","y","z")],2*a$arrows_raw[,c("x","y","z")])
  }
})

test_that("ellipsoid wire and conditional Hotelling multiplier are correct", {
  z <- matrix(c(1,2,3,4,5,6, 1,3,2,6,5,4, 3,1,4,2,6,5),6,3)
  for(kind in c("dispersion","confidence")) {
    r <- EcoOrd:::eo_3d_region(z,.95,kind)
    expect_identical(r$status,"drawn")
    m <- sweep(as.matrix(r$wire[,c("x","y","z")]),2,r$center,`-`)
    expect_equal(unname(rowSums((m %*% solve(r$covariance))*m)),rep(r$multiplier,nrow(m)),tolerance=1e-8)
  }
  expect_equal(EcoOrd:::eo_3d_region(z,.95,"confidence")$multiplier,3*5/(6*3)*qf(.95,3,3))
  expect_identical(EcoOrd:::eo_3d_region(cbind(z[,1],z[,1],z[,1]),.95,"dispersion")$status,"singular_covariance")
})

test_that("confidence requires a matching independent design; hull is planar", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  expect_error(suppressWarnings(EO_ordination_3d(f,group=dune.env$Management,region="confidence",require_justification=FALSE)),"independent-unit")
  p <- suppressWarnings(EO_ordination_3d(f,group=dune.env$Management,region="hull",require_justification=FALSE))
  expect_equal(nrow(attr(p,"eo_3d_projection_data")$region_audit),3*length(unique(dune.env$Management)))
  expect_error(EO_ordination_3d(f,region="hull",output="interactive"),"planar projections")
})

test_that("widget requests data aspect and orthographic projection", {
  skip_if_not_installed("plotly")
  data(dune,package="vegan"); f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  p <- suppressWarnings(EO_ordination_3d(f,output="interactive",require_justification=FALSE))
  expect_s3_class(p,"plotly")
  b <- plotly::plotly_build(p)
  expect_identical(b$x$layout$scene$aspectmode,"data")
  expect_identical(b$x$layout$scene$camera$projection$type,"orthographic")
  expect_true(nzchar(EO_plot_alt_text(p)))
})

test_that("static projection PDF and PNG exports retain accessible sidecars", {
  data(dune,package="vegan"); f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  p <- suppressWarnings(EO_ordination_3d(f,require_justification=FALSE))
  for(ext in c("pdf","png")) {
    file <- tempfile(fileext=paste0(".",ext))
    EO_save_plot(p,file,width=12,height=4,dpi=96)
    expect_true(file.exists(file)); expect_gt(file.info(file)$size,0)
    expect_true(file.exists(paste0(tools::file_path_sans_ext(file),".alt.txt")))
  }
})


test_that("hover metrics preserve original denominators and exclude supplementary species", {
  data(dune,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  p <- suppressWarnings(EO_ordination_3d(f,species="supplementary",hover_metrics=TRUE,require_justification=FALSE))
  a <- attr(p,"eo_3d_data")
  expect_identical(unname(a$hover_status),c("available","not_applicable"))
  ref <- EO_contributions(f,"sites",axes=1:3)
  expect_equal(a$hover_metrics$sites$contribution_relative,ref$contribution_relative)
  expect_equal(a$hover_metrics$sites$cos2,ref$cos2)
  expect_null(a$hover_metrics$species)
  if(requireNamespace("plotly",quietly=TRUE)) {
    w <- suppressWarnings(EO_ordination_3d(f,output="interactive",hover_metrics=TRUE,require_justification=FALSE))
    b <- plotly::plotly_build(w)
    expect_true(any(grepl("relative contribution",unlist(lapply(b$x$data,`[[`,"hovertext")),fixed=TRUE)))
  }
})
