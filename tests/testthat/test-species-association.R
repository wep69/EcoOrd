eo_test_species_fixture <- function() {
  x <- matrix(c(8,1,2, 6,2,3, 1,8,4, 2,7,2, 6,1,7, 7,2,8), 6, 3, byrow = TRUE,
              dimnames = list(paste0("s",1:6), c("sp1","sp2","sp3")))
  list(x=x, g=factor(rep(c("A_a","B","C"),each=2)))
}

test_that("SIMPER decomposes Bray-Curtis and retains complete family", {
  d <- eo_test_species_fixture(); x <- d$x; g <- d$g
  f <- EO_simper(x,g)
  z <- EO_table(f)
  expect_equal(nrow(z),9L)
  expect_equal(f$family_size,9L)
  expect_true(all(is.na(z$p_value)))
  expect_equal(as.numeric(tapply(z$percent,z$pair_id,sum)),rep(100,3))
  dist <- as.matrix(vegan::vegdist(x,"bray"))
  p <- EO_table(f,"pairs")
  for (i in seq_len(nrow(p))) expect_equal(p$overall[i],mean(dist[g==p$group_a[i],g==p$group_b[i]]))
  expect_s3_class(EO_plot_species_association(f,"heatmap"),"ggplot")
  expect_s3_class(EO_plot_species_association(f,"lollipop"),"ggplot")
  expect_s3_class(EO_plot_species_association(f,"bar"),"ggplot")
})

test_that("SIMPER inference uses supplied draws and family adjustment", {
  d <- eo_test_species_fixture()
  plan <- EO_permutation_plan(EO_design_audit(rownames(d$x)), 19, seed=42)
  f <- EO_simper(d$x,d$g,permutations=plan,exchangeable=TRUE,rationale="Simulated independent units")
  z <- EO_table(f)
  expect_true(any(is.finite(z$p_value)))
  expect_true(all(z$p_value[!is.na(z$p_value)] >= 1/(plan$n_generated+1)))
  expect_equal(z$p_adjusted,stats::p.adjust(z$p_value,"holm",n=nrow(z)))
  expect_true(all(z$nperm[!is.na(z$p_value)]==plan$n_generated))
  ref <- vegan::simper(d$x,sprintf("G%08d",as.integer(d$g)),permutations=plan$indices)
  expect_equal(f$engine,ref)
})

test_that("IndVal matches engine, components and maximum search", {
  skip_if_not_installed("indicspecies")
  d <- eo_test_species_fixture()
  plan <- EO_permutation_plan(EO_design_audit(rownames(d$x)),19,seed=42)
  f <- EO_indicator(d$x,d$g,max_order=2,permutations=plan,exchangeable=TRUE,rationale="Simulated independent units")
  z <- EO_table(f)
  expect_equal(z$indval,z$specificity*z$fidelity)
  expect_equal(z$indval,z$sqrt_indval^2,tolerance=1e-8)
  expect_equal(nrow(EO_table(f,"patterns")),18L)
  ref <- indicspecies::multipatt(d$x,sprintf("G%08d",as.integer(d$g)),func="IndVal.g",max.order=2L,control=NULL,permutations=plan$indices)
  expect_equal(z$p_value,as.numeric(ref$sign$p.value))
  expect_equal(z$p_adjusted,stats::p.adjust(z$p_value,"holm",n=nrow(z)))
  expect_s3_class(EO_plot_species_association(f,"heatmap"),"ggplot")
})

test_that("inference refuses unjustified and uninformative permutations", {
  d <- eo_test_species_fixture()
  expect_error(EO_simper(d$x,d$g,permutations=19),"exchangeable")
  plan <- EO_permutation_plan(EO_design_audit(rownames(d$x),design="blocked",block=d$g),19,
                              control=permute::how(blocks=d$g),rationale="Within group",seed=1)
  expect_error(EO_simper(d$x,d$g,permutations=plan,exchangeable=TRUE,rationale="Test"),"changes group")
  expect_error(EO_simper(d$x[6:1,],d$g,permutations=plan,exchangeable=TRUE,rationale="Test"),"IDs")
  expect_error(EO_simper(d$x,c(1,2,2,2,2,2)),"two sites")
  x <- matrix(1,6,3)
  z <- EO_table(EO_simper(x,d$g))
  expect_true(all(is.na(z$percent)))
  expect_true(all(is.na(z$p_value)))
})

test_that("exact enumeration includes ties in a hand-checkable case", {
  x <- matrix(c(9,1,8,2,1,9,2,8),4,2,byrow=TRUE,
              dimnames=list(paste0("s",1:4),c("a","b")))
  g <- rep(c("A","B"),each=2)
  plan <- EO_permutation_plan(EO_design_audit(rownames(x)),999,seed=1)
  expect_equal(plan$n_generated,23L)
  expect_identical(plan$mode,"exact")
  s <- EO_simper(x,g,permutations=plan,exchangeable=TRUE,rationale="Four independent simulated units")
  ref <- vegan::simper(x,g,permutations=plan$indices)
  expect_equal(EO_table(s)$average,rep(.35,2))
  ## The engine counts only permutations exceeding the observed statistic
  ## (ties excluded), so the wrapper must reproduce it exactly rather than a
  ## historical hard-coded p-value.
  expect_equal(EO_table(s)$p_value,unname(ref$A_B$p))
  expect_equal(EO_table(s)$mc_se,c(0,0))
  if (requireNamespace("indicspecies",quietly=TRUE)) {
    i <- EO_indicator(x,g,permutations=plan,exchangeable=TRUE,rationale="Four independent simulated units")
    expect_equal(EO_table(i)$indval,rep(.85,2))
    expect_equal(EO_table(i)$p_value,rep(1/3,2))
    expect_equal(EO_table(i)$mc_se,c(0,0))
  }
})
