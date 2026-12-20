test_that("CSV retains original keys and numeric precision in both locales", {
  d <- data.frame(id=c("001","A;B, C","aspas \"e\" ação"),
    r2=c(.12345678901234567,-.0145678901234567,1e-15),p_raw=c(1e-9,.05,.2),
    check.names=FALSE,stringsAsFactors=FALSE)
  t <- EO_publication_table(d,lang="pt",digits=2)
  before <- serialize(t,NULL)
  a <- tempfile(fileext=".csv"); b <- tempfile(fileext=".csv")
  on.exit(unlink(c(a,b)))
  EO_export_table(t,a)
  EO_export_table(t,b,csv_options=list(locale="br",bom=TRUE))
  x <- utils::read.csv(a,check.names=FALSE,colClasses=c("character","numeric","numeric"),fileEncoding="UTF-8")
  y <- utils::read.csv2(b,check.names=FALSE,colClasses=c("character","numeric","numeric"),fileEncoding="UTF-8-BOM")
  expect_identical(x$id,d$id); expect_identical(y$id,d$id)
  expect_equal(x[-1],d[-1],tolerance=1e-15); expect_equal(y[-1],d[-1],tolerance=1e-15)
  expect_identical(readBin(b,"raw",n=3),as.raw(c(239,187,191)))
  expect_identical(serialize(t,NULL),before)
  expect_error(EO_export_table(t,a),"Destination exists")
})

test_that("CSV rejects risky literal prefixes without rewriting input or existing files", {
  f <- tempfile(fileext=".csv"); on.exit(unlink(f))
  for (x in c("=1+1"," +2","-abc","@foo","\ttext","\rtext","\ntext","＝1")) {
    t <- EO_publication_table(data.frame(id=x,r2=-.2))
    expect_error(EO_export_table(t,f),"formula-like")
    expect_false(file.exists(f))
  }
  t <- EO_publication_table(data.frame(id="ok",r2=-.2))
  EO_export_table(t,f); hash <- tools::md5sum(f)
  unsafe <- EO_publication_table(data.frame(id="=1+1"))
  expect_error(EO_export_table(unsafe,f,overwrite=TRUE),"formula-like")
  expect_identical(tools::md5sum(f),hash)
  expect_error(EO_export_table(t,tempfile(fileext=".csv"),csv_options=list(locale="xx")),"locale")
  expect_error(EO_export_table(t,tempfile(fileext=".html"),csv_options=list(bom=TRUE)),"only to CSV")
  expect_error(EO_export_table(t,tempfile(fileext=".xlsx"),standalone=FALSE),"standalone")
})

test_that("CSV represents exceptional numeric values and empty tables", {
  f <- tempfile(fileext=".csv"); on.exit(unlink(f))
  t <- EO_publication_table(data.frame(x=c(NA_real_,NaN,Inf,-Inf,0)))
  EO_export_table(t,f)
  expect_identical(readLines(f),c('"x"',"NA","NaN","Inf","-Inf","0"))
  EO_export_table(EO_publication_table(data.frame(id=character(),x=numeric())),f,overwrite=TRUE)
  expect_identical(readLines(f),'"id","x"')
})

test_that("XLSX keeps numeric cells, editorial text, row IDs and exceptions separate", {
  skip_if_not_installed("openxlsx",minimum_version="4.2.5")
  d <- data.frame(id=c("001","=1+1","Ação","@text","+text"),
    r2=c(.1234567890123,-.04,NA,NaN,Inf),p_raw=c(1e-9,.05,.2,.4,.5),
    row.names=paste0("site-",1:5),stringsAsFactors=FALSE)
  t <- EO_publication_table(d,lang="pt",digits=3,notes="Teste hipotético.")
  before <- serialize(t,NULL)
  f <- tempfile(fileext=".xlsx"); on.exit(unlink(f))
  EO_export_table(t,f)
  expect_identical(openxlsx::getSheetNames(f),c("Dados","Apresentacao","Dicionario","Metadados","Linhas","Ocorrencias"))
  a <- openxlsx::read.xlsx(f,sheet="Dados",check.names=FALSE,skipEmptyRows=FALSE)
  expect_identical(a$id,d$id)
  expect_true(is.numeric(a$r2)); expect_equal(a$r2[1:2],d$r2[1:2],tolerance=1e-12)
  expect_true(all(is.na(a$r2[3:5]))); expect_equal(a$p_raw,d$p_raw,tolerance=1e-12)
  b <- openxlsx::read.xlsx(f,sheet="Apresentacao",check.names=FALSE)
  expect_identical(b[[2]][1],t$display$r2[1])
  e <- openxlsx::read.xlsx(f,sheet="Ocorrencias",na.strings=NULL)
  expect_identical(e$status,c("missing","NaN","Inf"))
  ids <- openxlsx::read.xlsx(f,sheet="Linhas")
  expect_identical(ids$row_id,rownames(d))
  expect_identical(serialize(t,NULL),before)
})

test_that("XLSX contains literal strings rather than formula elements and preserves headers", {
  skip_if_not_installed("openxlsx",minimum_version="4.2.5")
  t <- EO_publication_table(data.frame(id=c("=1+1","001","-text"),r2=c(.2,1e-9,-.3)),notes="=literal")
  f <- tempfile(fileext=".xlsx"); on.exit(unlink(f))
  EO_export_table(t,f)
  files <- utils::unzip(f,list=TRUE)$Name
  xml <- function(n) { con <- unz(f,n,open="rb"); on.exit(close(con)); paste(readLines(con,warn=FALSE,encoding="UTF-8"),collapse="") }
  for (n in grep("^xl/worksheets/sheet[0-9]+[.]xml$",files,value=TRUE))
    expect_false(grepl("<f([ >]|/>)",xml(n)))
  expect_match(xml("xl/worksheets/sheet1.xml"),"autoFilter",fixed=TRUE)
  expect_match(xml("xl/worksheets/sheet1.xml"),"pane",fixed=TRUE)
  expect_match(xml("xl/sharedStrings.xml"),"=1+1",fixed=TRUE)
})


test_that("XLSX records values beyond its numeric range and handles empty tables", {
  skip_if_not_installed("openxlsx",minimum_version="4.2.5")
  d <- data.frame(id=c("small","large"),value=c(1e-310,1e308))
  t <- EO_publication_table(d,notation="scientific")
  f <- tempfile(fileext=".xlsx"); on.exit(unlink(f))
  EO_export_table(t,f)
  e <- openxlsx::read.xlsx(f,sheet="Exceptions",na.strings=NULL)
  expect_identical(e$status,rep("excel_range",2L))
  expect_equal(as.numeric(e$value),d$value,tolerance=1e-14)
  expect_equal(e$row_index,1:2)
  EO_export_table(EO_publication_table(data.frame(id=character(),value=numeric())),f,overwrite=TRUE)
  expect_identical(openxlsx::getSheetNames(f),c("Data","Display","Dictionary","Metadata","Rows","Exceptions"))
})
