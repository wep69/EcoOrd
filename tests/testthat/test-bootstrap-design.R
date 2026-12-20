test_that("whole-unit draws retain all observations in original unit order", {
  ids <- paste0("S", 1:12)
  unit <- rep(letters[1:4], c(2,3,3,4))
  d <- EO_design_audit(ids, unit, design="repeated", time=sequence(c(2,3,3,4)))
  s <- EcoOrd:::eo_metric_boot_design(d, ids)
  expect_identical(s$type, "whole_cluster")
  set.seed(10)
  draws <- replicate(50, EcoOrd:::eo_metric_boot_draw(s, 12), simplify=FALSE)
  expect_gt(length(unique(lengths(draws))), 1)
  for (idx in draws) {
    count <- tabulate(idx, nbins=12)
    expect_true(all(vapply(split(count,unit), function(v) length(unique(v))==1, logical(1))))
    expect_equal(sum(vapply(split(count,unit), function(v) v[1L], integer(1))),4)
    # Reconstruct consecutive whole-unit copies from their first row.
    groups <- split(seq_along(ids),unit)
    j <- 1L
    while (j <= length(idx)) {
      g <- groups[[unit[idx[j]]]]
      expect_identical(idx[j:(j+length(g)-1L)], g)
      j <- j+length(g)
    }
  }
})

test_that("fixed blocks preserve counts; incompatible dependence is refused", {
  ids <- paste0("S",1:12); blocks <- rep(1:3,each=4)
  d <- EO_design_audit(ids, design="blocked", block=blocks)
  s <- EcoOrd:::eo_metric_boot_design(d, ids)
  for (i in 1:10) expect_equal(as.integer(table(blocks[EcoOrd:::eo_metric_boot_draw(s,12)])),rep(4L,3))
  bad <- EO_design_audit(ids, rep(1:6,each=2), design="independent")
  expect_error(EcoOrd:::eo_metric_boot_design(bad,ids),"Unsupported")
  spatial <- EO_design_audit(ids, design="spatial", coordinates=cbind(1:12,12:1))
  expect_error(EcoOrd:::eo_metric_boot_design(spatial,ids),"nonspatial")
  expect_error(EcoOrd:::eo_metric_boot_design(d,rev(ids)),"aligned")
})

test_that("ordination bootstrap shares the design and audits every draw", {
  data(dune, package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  unit <- rep(letters[1:6],c(2,3,3,4,4,4))
  d <- EO_design_audit(rownames(dune),unit,design="repeated",time=sequence(c(2,3,3,4,4,4)))
  set.seed(72); old <- .Random.seed
  a <- EO_bootstrap(f,B=39,axes=1,seed=5,design=d)
  expect_identical(.Random.seed,old)
  b <- EO_bootstrap(f,B=39,axes=1,seed=5,design=d)
  expect_identical(a$draw_indices,b$draw_indices)
  expect_identical(a$audit,b$audit)
  expect_identical(a$indices,a$draw_indices[a$audit$status!="failed"])
  expect_equal(nrow(a$audit),39)
  expect_equal(a$B.used+a$B.failed,39)
  expect_equal(a$ci_eigenvalues$n_used,sum(is.finite(a$boot_eigenvalues[,1])))
  expect_equal(a$resampling_summary$valid_fraction,a$B.used/39)
  expect_error(EO_bootstrap(f,B=9,axes=1,design=d,type="bca"),"jackknife")
  expect_error(EO_bootstrap(f,B=9,design=d,context="strata"),"Explicit design")
})

test_that("species indices remain aligned after failed draws", {
  x <- cbind(A=c(1,5,3,7,2,9), B=c(9,4,6,2,8,1), C=c(3,2,7,4,6,5))
  rownames(x) <- paste0("S",1:6)
  f <- EO_ca(x)
  b <- EO_bootstrap(f,context="species",axes=1,B=99,seed=7)
  expect_gt(b$B.failed,0)
  expect_identical(unname(b$species_indices),do.call(rbind,b$draw_indices[b$audit$status!="failed"]))
  expect_equal(b$audit$successful_replica[b$audit$status!="failed"],seq_len(b$B.used))
  expect_true(all(nzchar(b$audit$reason[b$audit$status=="failed"])))
})

test_that("simulation precision uses attempted draws and seeded RNG can be restored", {
  a <- data.frame(status=c(rep("valid",7),"partial",rep("failed",2)),converged=rep(NA,10))
  s <- EcoOrd:::eo_boot_sampling_summary(a,.95)
  expect_equal(s$B.used,8)
  expect_equal(s$valid_fraction_mcse,sqrt(.8*.2/10))
  expect_equal(s$nominal_tail_expected_count,.2)
  set.seed(15); old <- .Random.seed
  restore <- EcoOrd:::eo_boot_rng_restore(); set.seed(99); restore()
  expect_identical(.Random.seed,old)
})
