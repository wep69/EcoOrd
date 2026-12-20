axis_fixture <- function() cbind(c(-1,-1,1,1,0,0),c(-1,1,-1,1,0,0))

test_that("sign and translation preserve ordered axes without dilation", {
  x <- axis_fixture(); y <- sweep(x %*% diag(c(-2,3)),2,c(5,-2),"+")
  a <- EO_axis_alignment(x,y,reference_eigenvalues=c(4,1),replicate_eigenvalues=c(4,1))
  expect_true(all(a$correspondence$ordered_eligible))
  expect_equal(a$correspondence$sign,c(-1,1))
  expect_equal(unname(a$ordered_scores),x %*% diag(c(2,3)))
  expect_lt(a$geometry$max_angle_deg,1e-5)
})

test_that("swaps and exact ties do not masquerade as eigenaxis stability", {
  x <- axis_fixture()
  a <- EO_axis_alignment(x,x[,2:1],reference_eigenvalues=c(4,1),replicate_eigenvalues=c(4,1))
  expect_true(all(a$correspondence$swapped))
  expect_false(any(a$correspondence$ordered_eligible))
  expect_equal(a$geometry$similarity,1,tolerance=1e-10)
  expect_lt(a$geometry$max_angle_deg,1e-5)
  b <- EO_axis_alignment(x,x,axes=1,reference_eigenvalues=c(2,2),replicate_eigenvalues=c(2,2),gap=0)
  expect_false(b$correspondence$ordered_eligible)
  expect_true(all(is.na(b$ordered_scores)))
  c <- EO_axis_alignment(x,x,axes=1,reference_eigenvalues=c(2,1.95),replicate_eigenvalues=c(2,1.95))
  expect_false(c$correspondence$ordered_eligible)
})

test_that("within-subspace rotation and rank loss are distinguished", {
  x <- axis_fixture(); R <- matrix(c(1,1,-1,1),2)/sqrt(2)
  a <- EO_axis_alignment(x,x%*%R,reference_eigenvalues=c(3,1),replicate_eigenvalues=c(3,1))
  expect_false(any(a$correspondence$unique_match))
  expect_equal(a$geometry$similarity,1,tolerance=1e-10)
  expect_equal(crossprod(a$geometry$rotation),diag(2),tolerance=1e-10)
  b <- EO_axis_alignment(x,x[,1,drop=FALSE])
  expect_true(b$geometry$rank_changed)
  expect_equal(b$geometry$projection_distance,1,tolerance=1e-10)
  expect_null(b$geometry$rotation)
  expect_length(b$geometry$angles_deg,1)
  c <- EO_axis_alignment(x,cbind(x[,1],x[,1]))
  expect_false(c$geometry$full_selected_rank)
  expect_null(c$geometry$rotation)
})

test_that("row matching is explicit and allows repeated sampled rows", {
  x <- axis_fixture(); rownames(x) <- letters[1:6]
  i <- c(3,1,2,3,4,5); y <- x[i,,drop=FALSE]
  expect_error(EO_axis_alignment(x,y),"explicit")
  a <- EO_axis_alignment(x,y,ref_rows=i)
  expect_equal(a$geometry$similarity,1,tolerance=1e-10)
  expect_false(any(a$correspondence$ordered_eligible))
  expect_error(EO_axis_alignment(x,y,ref_rows=c(i[-1],0)),"Invalid")
})

test_that("ordered score policy preserves accepted eigenvalue draws", {
  data(dune,package="vegan")
  f <- EO_pcoa(dune,distance="bray",correction="lingoes")
  a <- EO_bootstrap(f,B=19,axes=1:2,seed=4)
  b <- EO_bootstrap(f,B=19,axes=1:2,seed=4,alignment_policy="ordered_scores",alignment_min_cor=1)
  expect_identical(a$boot_eigenvalues,b$boot_eigenvalues)
  expect_identical(a$draw_indices,b$draw_indices)
  expect_equal(a$B.used,b$B.used)
  expect_true(all(b$ci_scores$n_used<=a$ci_scores$n_used))
  expect_true(all(b$subspace_diagnostics$draw %in% seq_len(19)))
  expect_error(EO_bootstrap(f,B=9,alignment_policy="ordered_scores",type="bca"),"ordered_scores")
})
