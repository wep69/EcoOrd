test_that("explicit metric report sections use displayed original rows", {
  d <- data.frame(id=c("a","b","c"),axis_index=1L,axis="CA1",
    contribution_relative=c(.4,.4,.2),cos2=c(.8,.7,.3))
  attr(d,"caution") <- "<script> & example"
  f <- function(...) stop("Unexpected rendering failure")
  h <- EcoOrd:::eo_report_metric_section(list(table=d,metric="contribution_relative",
    style="table",top_n=1),"<label>","pt",200L,4L,7,5,150,f)
  expect_true(grepl("2 de 3",h,fixed=TRUE))
  expect_true(grepl("0,8",h,fixed=TRUE))
  expect_true(grepl("&lt;label&gt;",h,fixed=TRUE))
  expect_true(grepl("&lt;script&gt; &amp; example",h,fixed=TRUE))
  expect_false(grepl("<script>",h,fixed=TRUE))
  expect_false(grepl("<img",h,fixed=TRUE))
  expect_equal(sum(d$contribution_relative),1)
})

test_that("bootstrap report counts are exact and inconsistent audits are rejected", {
  d <- data.frame(B_valid=123456L,B_attempted=123457L,rank_valid=123455L)
  h <- EcoOrd:::eo_report_table_html(d,digits=2L,lang="pt")
  expect_true(all(vapply(as.character(unlist(d)),function(x) grepl(x,h,fixed=TRUE),logical(1))))
  bad <- structure(list(summary=data.frame(),audit=data.frame()),class="EO_metric_bootstrap")
  expect_error(EcoOrd:::eo_report_metric_boot_section(bad,"bad",NULL,"en",200L,4L,7,5,150,function(...) NULL),"Inconsistent")
})

test_that("bootstrap plot cutoff uses original signed or magnitude rule", {
  s <- data.frame(id=c("a","b","c"),axis="Axis1",axis_index=1L,
    estimate=c(-.9,.7,.3),lower=c(-.95,.6,.2),upper=c(-.8,.8,.4),
    B_valid=10L,B_attempted=10L,interval_available=TRUE)
  b <- structure(list(summary=s,metric="correlation",absolute=FALSE),class="EO_metric_bootstrap")
  p <- EO_metric_bootstrap_plot(b,top_n=1)
  expect_identical(attr(p,"eo_metric_data")$id,"b")
  b$absolute <- TRUE
  p <- EO_metric_bootstrap_plot(b,top_n=1)
  expect_identical(attr(p,"eo_metric_data")$id,"a")
  expect_equal(attr(p,"eo_metric_data")$estimate,-.9)
})

test_that("metric report includes supplied figures and bootstrap without modifying results", {
  x <- cbind(A=c(30:35,6:11),B=c(6:11,30:35),C=c(10,12,9,11,13,10,9,12,10,13,11,9))
  rownames(x) <- paste0("S",seq_len(nrow(x)))
  f <- EO_ca(x)
  d <- EO_table(f,"contributions",entity="species",axes=1)
  b <- EO_metric_bootstrap(f,"contributions","contribution_relative",1,EO_design_audit(rownames(x)),B=9,min_count=2,seed=2)
  original <- serialize(list(f,d,b),NULL)
  set.seed(20); rng <- .Random.seed
  out <- EO_report_bundle(f,bootstrap=FALSE,lang="pt",file=tempfile(fileext=".html"),
    metric_sections=list("<metric>"=list(table=d,metric="contribution_relative",style="pareto",top_n=2)),
    metric_bootstraps=list(b),metric_bootstrap_top_n=2)
  h <- paste(readLines(out,warn=FALSE,encoding="UTF-8"),collapse="\n")
  expect_identical(serialize(list(f,d,b),NULL),original)
  expect_identical(.Random.seed,rng)
  expect_identical(attr(out,"n.metric.sections"),1L)
  expect_identical(attr(out,"n.metric.bootstraps"),1L)
  expect_true(grepl("&lt;metric&gt;",h,fixed=TRUE))
  expect_true(grepl("Resumo bootstrap armazenado",h,fixed=TRUE))
  expect_true(grepl("Linhas da figura bootstrap",h,fixed=TRUE))
  expect_true(grepl("rank_valid",h,fixed=TRUE))
  bad <- b; bad$summary$top_frequency[1] <- if (is.na(b$summary$top_frequency[1]) || b$summary$top_frequency[1]!=0) 0 else 1
  expect_error(EcoOrd:::eo_report_metric_boot_section(bad,"bad",NULL,"en",200L,4L,7,5,150,function(...) NULL),"denominators")
  expect_true(grepl("data:image/png;base64,",h,fixed=TRUE))
  expect_false(any(grepl("Metric section|Metric bootstrap",attr(out,"failures"))))
  expect_error(EO_report_bundle(f,bootstrap=FALSE,metric_sections=list(list(table=d,metric="cos2",permutations=999)),file=tempfile()),"metric_sections")
})

test_that("capability inventory distinguishes explicit metrics from unsupported metrics", {
  d <- EO_capabilities()
  expect_equal(d$metric_report[d$class=="EO_ca"],"explicit_supplied_results")
  expect_equal(d$metric_report[d$class=="EO_rlq"],"not_implemented")
  expect_equal(d$metric_bootstrap[d$class=="EO_cap"],"not_implemented")
  expect_true(grepl("species_projection",d$metric_table_views[d$class=="EO_pcoa"],fixed=TRUE))
})
