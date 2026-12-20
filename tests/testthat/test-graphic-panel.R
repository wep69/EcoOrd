test_that("panel preserves plots and deterministic layout", {
  p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt,mpg))+ggplot2::geom_point()+ggplot2::coord_equal()
  attr(p,"eo_alt_text") <- "A < B"
  a <- EO_plot_panel(list(A=p,B=p,C=p), ncol=2,lang="pt")
  expect_identical(a$plots[[1]],p)
  expect_equal(a$layout$row,c(1,1,2))
  expect_equal(a$layout$column,c(1,2,1))
  expect_identical(a$layout$tag,c("(1)","(2)","(3)"))
  expect_match(EO_plot_alt_text(a),"A < B",fixed=TRUE)
  expect_error(EO_plot_panel(list(p,p),tags=c("A","A")),"unique")
  expect_error(EO_plot_panel(list(p),ncol=0),"positive")
  expect_error(EO_plot_panel(list(structure(list(),class="plotly"))),"static")
  expect_identical(EO_plot_panel(list(p),tags=FALSE)$layout$tag,"")
})

test_that("panels use the target device and export static formats", {
  p <- ggplot2::ggplot(mtcars,ggplot2::aes(wt,mpg))+ggplot2::geom_point()
  a <- EO_plot_panel(list(p,p))
  f <- tempfile(fileext=".pdf")
  on.exit(unlink(c(f, paste0(tools::file_path_sans_ext(f),".alt.txt"))))
  EO_save_plot(a,f,width=7,height=4)
  expect_true(file.info(f)$size>0)
  expect_true(file.exists(paste0(tools::file_path_sans_ext(f),".alt.txt")))
  expect_error(EO_save_plot(a,tempfile(fileext=".html")),"Panel export")
})

test_that("raster and SVG panels are supported when devices exist", {
  skip_if_not(capabilities("png"))
  p <- ggplot2::ggplot(mtcars,ggplot2::aes(wt,mpg))+ggplot2::geom_point()
  a <- EO_plot_panel(list(p,p))
  ## capabilities("cairo") is compile-time only; on macOS without XQuartz the
  ## svg() device fails at run time, so probe the device itself.
  for (ext in c("png","tiff",if (EcoOrd:::eo_svg_device_ok()) "svg")) {
    if (ext=="tiff" && !capabilities("tiff")) next
    f <- tempfile(fileext=paste0(".",ext))
    EO_save_plot(a,f,width=6,height=3,dpi=100,alt.text=FALSE)
    expect_true(file.info(f)$size>0)
    unlink(f)
  }
})

test_that("report integrates supplied static figures and opt-in audit", {
  skip_if_not(capabilities("png"))
  data(dune,package="vegan",envir=environment())
  fit <- EO_pcoa(dune, distance="bray", correction="lingoes")
  p <- EO_diagnostic_plot(fit,"scree",lang="pt")
  a <- EO_plot_panel(list(Scree=p),lang="pt")
  expect_identical(EcoOrd:::eo_figure_audit(a$plots[[1]])$eo_diagnostic_data.plot_data,
                   attr(p,"eo_diagnostic_data")$plot_data)
  f <- EO_report_bundle(fit,bootstrap=FALSE,file=tempfile(fileext=".html"),lang="pt",
     figure_sections=list("<Fig>"=a),figure_audit=TRUE,width=5,height=4,dpi=72)
  h <- paste(readLines(f,encoding="UTF-8",warn=FALSE),collapse="\n")
  expect_identical(attr(f,"n.figure.sections"),1L)
  expect_match(h,"Figura fornecida 1. &lt;Fig&gt;",fixed=TRUE)
  expect_match(h,"eo_diagnostic_data.plot_data",fixed=TRUE)
  expect_match(h,"Composição dos painéis",fixed=TRUE)
  g <- EO_report_bundle(fit,bootstrap=FALSE,file=tempfile(fileext=".html"),figure_sections=list(p),dpi=72)
  expect_false(grepl("eo_diagnostic_data.plot_data",paste(readLines(g,warn=FALSE),collapse=""),fixed=TRUE))
  expect_error(EO_report_bundle(fit,figure_sections=list(structure(list(),class="plotly"))),"static")
  unlink(c(as.character(f),as.character(g)))
})
