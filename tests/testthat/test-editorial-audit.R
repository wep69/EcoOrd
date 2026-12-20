test_that("stale displays and missing counts are rejected before writing", {
  t <- EO_publication_table(data.frame(id=c("001","002"), p_raw=c(1e-9,.02), r2=c(-.02,NA)),lang="pt")
  f <- tempfile(fileext=".html"); on.exit(unlink(f))
  EO_export_table(t,f); original <- tools::md5sum(f)
  bad <- t; bad$data$p_raw[1] <- .9
  expect_error(EO_export_table(bad,f,overwrite=TRUE),"Stale editorial display")
  expect_identical(tools::md5sum(f),original)
  bad <- t; bad$display$r2[1] <- "0,0200"
  expect_error(EO_export_table(bad,f,overwrite=TRUE),"Stale editorial display")
  bad <- t; bad$schema$missing[1] <- 1
  expect_error(EO_export_table(bad,f,overwrite=TRUE),"Stale missing-value counts")
  expect_identical(tools::md5sum(f),original)
})

test_that("collection captions do not display two numbers in longtable", {
  t <- EO_publication_table(data.frame(x=1),title="Resultados",lang="pt")
  d <- tempfile(); on.exit(unlink(d,recursive=TRUE))
  EO_export_collection(list(t,t),d,formats="latex",lang="pt")
  s <- readLines(file.path(d,"table-002.tex"),encoding="UTF-8")
  expect_true(any(grepl("\\caption*{Tabela 2. Resultados}",s,fixed=TRUE)))
  expect_false(any(grepl("\\caption{Tabela 2.",s,fixed=TRUE)))
  expect_null(t$settings$collection_number)
})

test_that("CSV rejects hidden format characters before formula prefixes", {
  f <- tempfile(fileext=".csv"); on.exit(unlink(f))
  for (x in c("\ufeff=1+1","\u200b+2"," \u2060@text")) {
    t <- EO_publication_table(data.frame(id=x))
    expect_error(EO_export_table(t,f),"formula-like")
    expect_false(file.exists(f))
  }
})

test_that("all five formats consume one prepared table without mutating it", {
  skip_if_not_installed("officer",minimum_version="0.6.8")
  skip_if_not_installed("flextable",minimum_version="0.9.8")
  skip_if_not_installed("openxlsx",minimum_version="4.2.5")
  d <- data.frame(id=c("001","Ação & B"),p_raw=c(1e-9,.045),r2=c(.2,-.01),lower=c(.1,-.1),upper=c(.4,.05))
  t <- EO_publication_table(d,lang="pt",digits=3,title="Resultados")
  before <- serialize(t,NULL)
  out <- tempfile(); on.exit(unlink(out,recursive=TRUE))
  z <- EO_export_collection(list(t),out,formats=c("html","latex","docx","xlsx","csv"),lang="pt",csv_options=list(locale="br"))
  expect_equal(nrow(z$manifest),7L)
  expect_identical(unname(tools::md5sum(file.path(out,z$manifest$file))),z$manifest$md5)
  expect_identical(serialize(t,NULL),before)
  csv <- utils::read.csv2(file.path(out,"table-001.csv"),check.names=FALSE,colClasses=c("character",rep("numeric",4)))
  expect_identical(csv$id,d$id); expect_equal(csv[-1],d[-1],tolerance=1e-14)
  x <- openxlsx::read.xlsx(file.path(out,"table-001.xlsx"),sheet="Dados",check.names=FALSE)
  expect_identical(x$id,d$id); expect_equal(x[-1],d[-1],tolerance=1e-12)
  expect_true("word/document.xml" %in% utils::unzip(file.path(out,"table-001.docx"),list=TRUE)$Name)
  h <- paste(readLines(file.path(out,"table-001.html"),encoding="UTF-8"),collapse="\n")
  expect_match(h,t$display$p_raw[1],fixed=TRUE)
})
