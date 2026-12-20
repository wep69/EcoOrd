test_that("negative adjusted fractions and spatial diagnostic NAs are retained", {
  f <- structure(list(fractions=data.frame(Adj.R.squared=c(.3,-.1,.2,.6),Testable=c(TRUE,TRUE,FALSE,FALSE),row.names=letters[1:4])),class="EO_varpart")
  p <- EO_complementary_plot(f,lang="pt")
  a <- attr(p,"eo_complementary_data")
  expect_identical(a$source,f$fractions)
  expect_equal(a$plot_data$value,f$fractions$Adj.R.squared)
  expect_equal(sum(a$plot_data$value),1)
  expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  f <- structure(list(moran=data.frame(species=c("s1","s2"), observed_I=c(.4,NA),
    environment_residual_I=c(.2,.3),joint_residual_I=c(-.2,NA))),class="EO_spatial_rda")
  a <- attr(EO_complementary_plot(f,"moran"),"eo_complementary_data")
  expect_equal(a$plot_data$value,c(.4,NA,.2,.3,-.2,NA))
})

test_that("fourth corner keeps statistic types, unavailable cells and unrounded decisions", {
  f <- structure(list(tests=data.frame(environment=c("x","y","z"),trait="t",
    statistic_type=c("r_squared","correlation_ratio","chi_squared_over_total"),
    statistic=c(.22,.31,.8),p_adjusted=c(.04999,.05001,.01),status=c("ok","ok","invalid"))),class="EO_fourthcorner")
  p <- EO_complementary_plot(f,lang="pt")
  d <- attr(p,"eo_complementary_data")$plot_data
  expect_equal(d$mark,c("*","","?"))
  expect_equal(d$display_p,c(.04999,.05001,NA))
  expect_equal(d$strength,c(.22,.31,NA))
  expect_match(d$label[1],"0,22",fixed=TRUE)
  expect_equal(nrow(ggplot2::ggplot_build(p)$layout$layout),3)
})

test_that("SIMPER cumulative uses original within-pair denominators", {
  t <- data.frame(species=rep(c("a","b","c"),2),pair_id=rep(1:2,each=3),pair=rep(c("A / B","A / C"),each=3),
    rank=rep(1:3,2),percent=c(40,35,25,60,25,15),cumulative_percent=c(40,75,100,60,85,100))
  f <- structure(list(table=t),class="EO_simper")
  p <- EO_complementary_plot(f,"cumulative",top_n=2)
  a <- attr(p,"eo_complementary_data")
  expect_identical(a$source,t)
  expect_equal(a$plot_data$cumulative_percent,c(40,75,60,85))
  expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  expect_error(EO_complementary_plot(f,"fractions"))
})

test_that("indicator components retain values and no new tests occur", {
  t <- data.frame(species=c("b","a"),pattern=c("A","B"),specificity=c(.8,.5),fidelity=c(.5,.8),indval=c(.4,.4))
  f <- structure(list(table=t),class="EO_indicator")
  p <- EO_complementary_plot(f,top_n=1)
  d <- attr(p,"eo_complementary_data")$plot_data
  expect_equal(as.character(d$species),rep("a",3))
  expect_equal(d$value,c(.5,.8,.4))
  expect_gt(length(ggplot2::ggplot_build(p)$data),0)
})

test_that("model plots retain residual scales and signed point estimates", {
  t <- data.frame(site=letters[1:4],species="s1",residual=c(-1,0,1,NA),fitted=c(1,2,3,4),fitted_scale="link")
  f <- structure(list(residuals=t),class="EO_gllvm")
  p <- EO_complementary_plot(f,"residuals")
  a <- attr(p,"eo_complementary_data")
  expect_identical(a$source,t)
  expect_equal(a$omitted_nonfinite_residual_rows,1L)
  expect_equal(a$plot_data$residual,c(-1,0,1))
  expect_match(a$note,"link",fixed=TRUE)
  g <- structure(list(coefficients=data.frame(term=c("a","b"),species="s1",estimate=c(-2,3)),species=data.frame()),class="EO_mvabund")
  d <- attr(EO_complementary_plot(g,"coefficients"),"eo_complementary_data")$plot_data
  expect_equal(d$value,c(-2,3))
  expect_error(EO_complementary_plot(g,"species_p"),"No stored results")
})

test_that("PERMDISP source coordinates and exports remain auditable", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_permdisp(dune,dune.env$Management,permutations=19,seed=1)
  set.seed(123); seed <- .Random.seed
  p <- EO_complementary_plot(f,lang="pt")
  expect_identical(.Random.seed,seed)
  expect_identical(attr(p,"eo_complementary_data")$source,f$sites)
  expect_true(nzchar(EO_plot_alt_text(p)))
  expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  for(ext in c("pdf","png")) {
    file <- tempfile(fileext=paste0(".",ext))
    EO_save_plot(p,file,width=5,height=4,dpi=150)
    expect_true(file.info(file)$size>0)
    expect_true(file.exists(paste0(tools::file_path_sans_ext(file),".alt.txt")))
  }
})

test_that("PRC and dbMEM spectra use named denominators and no selected MEM", {
  f <- structure(list(axes=data.frame(axis=1:2,pct_constrained=c(70,30),pct_total=c(35,15))),class="EO_prc")
  expect_equal(attr(EO_complementary_plot(f,"axes"),"eo_complementary_data")$plot_data$value,c(70,30))
  m <- structure(list(spectrum=data.frame(mem=c("MEM1","MEM2"),eigenvalue=c(2,-1),moran_I=c(.5,-.2))),class="EO_dbmem")
  expect_equal(attr(EO_complementary_plot(m,"spectrum"),"eo_complementary_data")$plot_data$value,c(2,-1))
  expect_error(EO_complementary_plot(m,"map"),"explicit MEM")
  r <- structure(list(axes=data.frame(axis=1:2,pct_coinertia=c(70,30),retained=c(TRUE,FALSE))),class="EO_rlq")
  expect_equal(attr(EO_complementary_plot(r),"eo_complementary_data")$plot_data$value,c(70,30))
})

test_that("stored PRC, SIMPER and variation partition fit routes build", {
  set.seed(2026)
  u <- rep(1:6,each=3); tt <- rep(1:3,6); tr <- rep(rep(c("C","T"),each=3),each=3)
  x <- matrix(rpois(90,12)+1,18,5,dimnames=list(paste0("p",1:18),paste0("sp",1:5)))
  x[tr=="T" & tt>1,1:2] <- x[tr=="T" & tt>1,1:2]+10
  f <- EO_prc(x,tr,tt,u,"C",transform="log1p")
  for(v in c("curves","species","inertia","axes")) {
    p <- EO_complementary_plot(f,v,lang="pt"); expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  }
  s <- EO_simper(x,tr)
  for(v in c("cumulative","bar","lollipop","heatmap")) {
    p <- EO_complementary_plot(s,v); expect_gt(length(ggplot2::ggplot_build(p)$data),0)
  }
  e <- data.frame(treatment=factor(tr),soil=runif(nrow(x)),row.names=rownames(x))
  z <- EO_varpart(vegan::decostand(x,"hellinger"),~treatment,~soil,data=e,permutations=19,seed=2)
  expect_identical(attr(EO_complementary_plot(z),"eo_complementary_data")$source,z$fractions)
})


test_that("p-value labels identify absent multiplicity adjustment", {
  f <- structure(list(tests=data.frame(environment="x",trait="t",
    statistic_type="r_squared",statistic=.22,p_adjusted=.04,status="ok",
    adjustment="none")),class="EO_fourthcorner")
  p <- EO_complementary_plot(f,lang="pt")
  expect_identical(p$labels$fill,"P bruto")
  f$tests$adjustment <- "holm"
  expect_identical(EO_complementary_plot(f)$labels$fill,"Adjusted p")
  g <- structure(list(species=data.frame(species=c("a","b"),p_adjusted=c(.02,.08)),
    adjust="none"),class="EO_mvabund")
  q <- EO_complementary_plot(g,"species_p",alpha=.03)
  expect_identical(q$labels$x,"Unadjusted p")
  expect_equal(attr(q,"eo_complementary_data")$plot_data$value,c(.02,.08))
  expect_true(any(vapply(ggplot2::ggplot_build(q)$data,function(d)
    "xintercept" %in% names(d) && any(d$xintercept==.03),logical(1))))
})
