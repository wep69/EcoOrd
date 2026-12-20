metric_stability_fixture <- function(metric="coordinate") {
  ref <- data.frame(id=rep(c("a","b","c"),2),axis=rep(c("1","2"),each=3),axis_index=rep(1:2,each=3))
  ref[[metric]] <- c(3,2,1,1,2,3)
  v <- rbind(c(3,2,1,1,2,3),c(1,2,3,3,2,1),c(3,3,1,1,2,3),c(NA,2,1,1,2,3),rep(NA_real_,6))
  colnames(v) <- EcoOrd:::eo_metric_boot_keys(ref)$key
  structure(list(reference=ref,draw_values=v,B=5,metric=metric,what="contributions",
    axes=1:2,top_n=1,absolute=FALSE,conf=.95,min_count=2,min_valid=.4),class="EO_metric_bootstrap")
}
test_that("complete competitors, ties and attempted denominators are preserved", {
  z <- EO_metric_stability(metric_stability_fixture())
  expect_equal(z$ranking$n,c(rep(3,3),rep(4,3)))
  expect_equal(z$ranking$top_probability[1:3],c(2,1,1)/3)
  expect_equal(z$rank_draws[3,1:3],setNames(c(1,1,3),colnames(z$rank_draws)[1:3]))
  expect_true(all(is.na(z$rank_draws[4,1:3])))
  expect_equal(z$concordance_draws[[1]][1:2,1],c(1,-1))
  expect_equal(z$concordance_draws[[1]][1:2,2],c(1,-1))
  expect_equal(z$intervals$n_used,c(3,4,4,4,4,4))
  expect_equal(z$directions$median[2],0,tolerance=1e-6)
  expect_equal(z$signs$positive,rep(1,6))
})
test_that("constant competitors, magnitude ranks, and nonfinite reference are explicit", {
  b <- metric_stability_fixture(); b$absolute <- TRUE
  b$draw_values[1,1:3] <- c(-3,2,1)
  b$draw_values[2,1:3] <- 2
  z <- EO_metric_stability(b)
  expect_equal(unname(z$rank_draws[1,1:3]),1:3)
  expect_true(all(is.na(z$concordance_draws[[1]][2,])))
  expect_equal(z$signs$negative[1],1/3)
  b$reference$coordinate[3] <- NA_real_
  z <- EO_metric_stability(b,type="basic",family="bonferroni")
  expect_equal(z$settings$family_size,5)
  expect_equal(z$intervals$status[3],"nonfinite_reference")
  expect_equal(z$intervals$n_used[3],0)
  expect_true(all(is.na(z$rank_draws[,3])))
})
test_that("signed directions have explicit zero and orthogonal cases", {
  b <- metric_stability_fixture(); b$reference$coordinate[c(1,4)] <- c(1,0)
  b$draw_values[1:3,c(1,4)] <- rbind(c(0,1),c(-1,0),c(0,0))
  z <- EO_metric_stability(b,zero_tol=1e-8)
  expect_equal(unname(z$angle_draws[1:2,1]),c(90,180))
  expect_true(is.na(z$angle_draws[3,1]))
  expect_equal(z$signs$near_zero[1],2/3)
  b <- metric_stability_fixture("cos2")
  z <- EO_metric_stability(b)
  expect_null(z$signs); expect_null(z$directions)
  expect_error(EO_metric_stability(b,top_n=0),"Invalid")
  colnames(b$draw_values) <- rev(colnames(b$draw_values))
  expect_error(EO_metric_stability(b),"match")
})
