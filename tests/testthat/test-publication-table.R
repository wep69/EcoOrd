test_that("publication display preserves source data, identifiers and locale", {
  d <- data.frame(id=c("001","002"), r2=c(.123456,-.987654),
    pct_inertia=c(32.5,67.5), flag=c(TRUE,FALSE), row.names=c("a","b"))
  attr(d,"provenance") <- list(method="example")
  before <- options("OutDec","digits","scipen")
  pt <- EO_publication_table(d,lang="pt",digits=3)
  en <- EO_publication_table(d,lang="en",digits=3)
  expect_identical(pt$data,d)
  expect_identical(en$data,d)
  expect_identical(rownames(pt$display),rownames(d))
  expect_identical(pt$display$id,d$id)
  expect_identical(pt$display$r2,c("0,123","-0,988"))
  expect_identical(en$display$r2,c("0.123","-0.988"))
  expect_identical(pt$display$pct_inertia,c("32,500","67,500"))
  expect_identical(pt$display$flag,c("Sim","Não"))
  expect_identical(pt$source$attributes$provenance,attr(d,"provenance"))
  expect_identical(options("OutDec","digits","scipen"),before)
})

test_that("tiny probabilities and signed fractions are not rounded to zero", {
  d <- data.frame(p_raw=c(1e-9,0,NA,NaN,Inf,-Inf),
    p_adjusted=c(2e-9,0,NA,NaN,Inf,-Inf),mc_se=c(1e-8,0,NA,NaN,Inf,-Inf),
    adj_r2=c(-1e-8,0,NA,NaN,Inf,-Inf),nperm=c(999,999,NA,NA,NA,NA))
  z <- EO_publication_table(d,lang="pt",digits=3)
  expect_match(z$display$p_raw[1],"e-09",fixed=TRUE)
  expect_match(z$display$adj_r2[1],"^-.*e-08$")
  expect_identical(z$display$p_raw[2:6],c("0,000","NA","NaN","Inf","-Inf"))
  expect_identical(z$display$nperm[1],"999")
  expect_equal(z$schema$role[match(c("p_raw","p_adjusted","mc_se"),z$schema$key)],
               c("p_raw","p_adjustment_field","mcse"))
  expect_identical(z$data,d)
  expect_true(any(grepl("multiplicidade",z$notes,fixed=TRUE)))
})

test_that("editorial overrides, notation and unsupported types are explicit", {
  d <- data.frame(unknown=c(.1,2),x=c(1.23,4.56),check.names=FALSE)
  z <- EO_publication_table(d,headers=c(unknown="Identificação"),units=c(x="g"),
    notation="scientific",digits=3,decimal_mark=",",title="A < B",notes="Literal & note")
  expect_identical(z$schema$header,c("Identificação","x"))
  expect_identical(z$schema$unit,c("","g"))
  expect_identical(z$title,"A < B")
  expect_true("Literal & note" %in% z$notes)
  expect_match(z$display$x[1],"1,23e+00",fixed=TRUE)
  expect_error(EO_publication_table(d,headers=c(no="bad")),"existing columns")
  expect_error(EO_publication_table(d,table_args=list(permutations=999)),"new tests")
  expect_error(EO_publication_table(data.frame(x=I(list(1:3)))),"List and matrix")
  expect_error(EO_publication_table(d,digits=0),"digits")
  empty <- data.frame(x=numeric(),id=character())
  expect_identical(EO_publication_table(empty)$data,empty)
  expect_equal(dim(EO_publication_table(empty)$display),c(0L,2L))
  no_cols <- data.frame(row.names=c("a","b"))
  expect_identical(dim(EO_publication_table(no_cols)$display),c(2L,0L))
})

test_that("fitted and interpreted results keep exact table data", {
  data(dune,package="vegan")
  f <- EO_ca(dune)
  z <- EO_publication_table(f,lang="pt")
  expect_identical(z$data,EO_table(f))
  expect_error(EO_publication_table(f,"eigen"),"exact available view")
  fake <- structure(list(accuracy_by_m=data.frame(m=1:2,accuracy=c(.6,.7))),class="EO_cap")
  expect_identical(EO_publication_table(fake,"accuracy_by_m")$data,fake$accuracy_by_m)
  expect_error(EO_publication_table(fake,"species"),"exact available view")
  t <- EO_table(f,"contributions",entity="species",axes=1:2,lang="pt")
  q <- EO_publication_table(f,"contributions",table_args=list(entity="species",axes=1:2),lang="pt")
  expect_identical(q$data,t)
  i <- EO_interpret(f,lang="pt")
  expect_identical(EO_publication_table(i,"metrics",lang="pt")$data,i$metrics)
  expect_identical(EO_publication_table(f,"interpretation_tests",lang="pt")$data,i$tests)
  expect_error(EO_publication_table(f,"contributions",table_args=list(permutations=19)),"new tests")
})

test_that("bootstrap metadata and interval bounds remain unchanged", {
  # A minimal stored-object fixture, not an executed bootstrap.
  d <- data.frame(id=c("a","b"),estimate=c(.4,.6),lower=c(.1,NA),upper=c(.7,NA),
    B_valid=c(950L,100L),B_attempted=999L,interval_available=c(TRUE,FALSE))
  bt <- structure(list(summary=d,conf=.95,B=999L,metric="contribution_relative",
    cautions="Conditional intervals"),class="EO_metric_bootstrap")
  z <- EO_publication_table(bt,lang="pt")
  expect_identical(z$data,d)
  expect_identical(z$source$metadata$conf,.95)
  expect_identical(z$display$B_valid,c("950","100"))
  expect_true("Conditional intervals" %in% z$notes)
  expect_identical(z$schema$role[z$schema$key=="lower"],"bound")
})
