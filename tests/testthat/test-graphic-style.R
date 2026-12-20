test_that("central themes and palettes preserve publication defaults", {
  before <- ggplot2::theme_get()
  expect_equal(EO_plot_theme(),EcoOrd:::eo_theme_publication())
  expect_identical(ggplot2::theme_get(),before)
  expect_identical(EO_plot_palette(8)$colours,EcoOrd:::eo_okabe_ito())
  expect_identical(EO_plot_palette(4)$shapes,EcoOrd:::eo_shapes(4))
  expect_warning(p <- EO_plot_palette(9),"More than 8 groups")
  expect_true(p$fallback)
  expect_length(p$colours,9)
  expect_identical(EO_plot_palette(1,"diverging")$colours,"#F2F2F2")
  expect_error(EO_plot_palette(-1),"integer")
  expect_error(EO_plot_theme(base_size=0),"positive")
})

test_that("locale labels and math leave numeric inputs and options unchanged", {
  x <- c(a=.1234,b=1e-9,c=NA_real_,d=-.5)
  original <- x; old <- getOption("OutDec")
  expect_identical(EO_plot_number(x,",")[[1]],"0,1234")
  expect_identical(EO_plot_number(x,".")[[1]],"0.1234")
  expect_identical(EO_plot_number(.125,",",percent=TRUE),"12,5%")
  expect_true(is.na(EO_plot_number(x)[3]))
  expect_false(EO_plot_number(1e-9)=="0")
  expect_identical(x,original); expect_identical(getOption("OutDec"),old)
  e <- EO_plot_math("r2",.825,",")
  expect_true(is.expression(e))
  expect_true(grepl("0,825",deparse(e[[1]]),fixed=TRUE))
  expect_false(identical(EO_plot_math("p",.01),EO_plot_math("p_adjusted",.01)))
  expect_error(EO_plot_math("p",1.1),"between")
  expect_equal(length(EO_plot_number(numeric())),0)
})

test_that("ordination decimal formatting does not change coordinates", {
  data(dune,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  p <- EO_plot(f,display="sites")
  q <- EO_plot(f,display="sites",decimal_mark=",")
  expect_identical(p$data,q$data)
  expect_true(grepl("29,5%",q$labels$x,fixed=TRUE))
  expect_identical(q$scales$get_scales("x")$labels(.125),"0,125")
  expect_equal(ggplot2::ggplot_build(p)$data,ggplot2::ggplot_build(q)$data)
  expect_true(grepl("positive eigenvalue sum",EO_plot_alt_text(q),fixed=TRUE))
})

test_that("Shepard does not claim nonmetric R2 for unverified stress", {
  sh <- data.frame(dissimilarity=c(.1,.2,.3),ordination_distance=c(.11,.21,.28),dhat=c(.1,.2,.3))
  f <- structure(list(shepard=sh,k=2,stress=.1,stress1_proportion=FALSE),class="EO_nmds")
  expect_true(grepl("unavailable",EO_plot_alt_text(EO_shepard(f)),fixed=TRUE))
  f$stress1_proportion <- TRUE
  expect_true(grepl("0,990",EO_shepard(f,decimal_mark=",")$labels$subtitle,fixed=TRUE))
})

test_that("export profiles and plotmath produce files with expected signatures", {
  expect_equal(EO_plot_profile("single",units="mm")$width,88.9)
  expect_error(EO_plot_profile(dpi=0),"positive")
  p <- ggplot2::ggplot(mtcars,ggplot2::aes(wt,mpg))+ggplot2::geom_point()+
    EO_plot_theme()+ggplot2::labs(subtitle=EO_plot_math("r2",.825,","),alt="Representa\u00e7\u00e3o")
  attr(p,"eo_alt_text") <- "Representa\u00e7\u00e3o"
  d <- tempfile("eo-style-"); dir.create(d); on.exit(unlink(d,recursive=TRUE),add=TRUE)
  f <- file.path(d,"plot.pdf")
  do.call(EO_save_plot,c(list(plot=p,filename=f),EO_plot_profile("single")))
  expect_identical(rawToChar(readBin(f,"raw",n=4)),"%PDF")
  expect_identical(readLines(file.path(d,"plot.alt.txt"),encoding="UTF-8"),"Representa\u00e7\u00e3o")
  if (capabilities("png")) {
    f <- file.path(d,"plot.png")
    do.call(EO_save_plot,c(list(plot=p,filename=f),EO_plot_profile("single",dpi=300)))
    con <- file(f,"rb"); seek(con,16); wh <- readBin(con,"integer",n=2,size=4,endian="big");close(con)
    expect_equal(wh,c(1050L,900L))
  }
  if (EcoOrd:::eo_svg_device_ok()) {
    f <- file.path(d,"plot.svg"); EO_save_plot(p,f)
    expect_true(any(grepl("<svg",readLines(f,warn=FALSE),fixed=TRUE)))
  }
})
