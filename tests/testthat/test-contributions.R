test_that("weighted geometry uses complete basis and handles origin", {
  z <- matrix(c(-2, 2, 0, 0, -1, 1), 3, 2,
              dimnames = list(letters[1:3], c("A", "B")))
  w <- rep(1/3, 3)
  a <- EcoOrd:::eo_contribution_geometry(z, w, NULL, NULL, "test", "sites")
  b <- EcoOrd:::eo_contribution_geometry(z, w, 1, NULL, "test", "sites")
  expect_equal(b$cos2, a$cos2[a$axis_index == 1])
  expect_equal(as.numeric(tapply(a$contribution_relative, a$axis, sum)), c(1, 1))
  expect_true(all(is.na(a$contribution_absolute)))
  expect_error(EcoOrd:::eo_contribution_geometry(z, w, c(1,1), NULL, "test", "sites"), "axes")
  expect_true(is.na(EcoOrd:::eo_contribution_geometry(matrix(0, 1, 1, dimnames=list("a","A")), 1, NULL, NULL, "test", "sites")$cos2))
})

test_that("CA contributions reconstruct the chi-square SVD", {
  x <- matrix(c(5,1,2,3,4,2,1,3,6,2,1,4), 4, 3,
              dimnames=list(paste0("s",1:4), paste0("sp",1:3)))
  f <- EO_ca(x)
  p <- x/sum(x); r <- rowSums(p); c <- colSums(p)
  sv <- svd((p-outer(r,c))/sqrt(outer(r,c)))
  a <- EO_contributions(f,"species")
  k <- length(f$eigenvalues)
  expect_equal(matrix(a$contribution_relative,nrow=ncol(x)), sv$v[,seq_len(k),drop=FALSE]^2, tolerance=1e-7)
  expect_equal(as.numeric(tapply(a$contribution_absolute,a$axis_index,sum)), as.numeric(f$eigenvalues), tolerance=1e-7)
  q <- sweep(sv$v[,seq_len(k),drop=FALSE]^2,2,sv$d[seq_len(k)]^2,`*`)
  expect_equal(matrix(a$cos2,nrow=ncol(x)), q/rowSums(q), tolerance=1e-7)
})

test_that("PCoA contribution ratios are invariant to distance units", {
  x <- matrix(c(0,0,1,0,0,2,2,3,4,1), 5, 2, byrow=TRUE,
              dimnames=list(letters[1:5],NULL))
  f <- EO_pcoa(stats::dist(x)); g <- EO_pcoa(stats::dist(10*x))
  a <- EO_contributions(f); b <- EO_contributions(g)
  expect_equal(a$contribution_relative,b$contribution_relative,tolerance=1e-7)
  expect_equal(a$cos2,b$cos2,tolerance=1e-7)
  expect_equal(b$contribution_absolute,100*a$contribution_absolute,tolerance=1e-6)
  expect_error(EO_contributions(f,"species"),"not intrinsic")
})

test_that("constrained LC contribution reconstructs fitted inertia", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  for (f in list(EO_rda(dune, ~ A1 + Management, data=dune.env, permutations=19),
                 EO_cca(dune, ~ A1 + Management, data=dune.env, permutations=19))) {
    for (e in c("sites","species")) {
      a <- EO_contributions(f,e)
      expect_equal(as.numeric(tapply(a$contribution_absolute,a$axis_index,sum)), as.numeric(f$eigenvalues_constrained),tolerance=1e-7)
      expect_equal(as.numeric(tapply(a$contribution_relative,a$axis_index,sum)), rep(1,length(f$eigenvalues_constrained)),tolerance=1e-7)
    }
  }
})

test_that("unsupported methods do not receive invented inertia", {
  expect_error(EO_contributions(structure(list(),class="EO_nmds")),"No inertia")
})

test_that("dbRDA uses real constrained site axes only", {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  f <- EO_dbrda(dune, ~ A1 + Management, data=dune.env, permutations=19)
  a <- EO_contributions(f)
  expect_true(all(a$axis_inertia > 0))
  expect_equal(as.numeric(tapply(a$contribution_absolute,a$axis_index,sum)),
               as.numeric(f$eigenvalues_constrained[f$eigenvalues_constrained>0]), tolerance=1e-7)
  expect_error(EO_contributions(f,"species"),"not intrinsic")
})

test_that("DCA is explicitly descriptive", {
  data(dune, package="vegan")
  a <- EO_contributions(EO_dca(dune), "sites")
  expect_true(all(a$metric_kind == "descriptive"))
  expect_true(all(is.na(a$contribution_absolute)))
})
