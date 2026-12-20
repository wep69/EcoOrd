test_that("linear triplot extracts common native scaling and preserves LC/WA identity", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  for (f in list(EO_rda(dune,~A1+Management,dune.env,permutations=19,seed=1),
                 EO_cca(dune,~A1+Management,dune.env,permutations=19,seed=1))) {
    for (sc in c(1,2)) {
      p <- EO_constrained_2d(f,site_scores="both",scaling=sc,arrow_multiplier=2,lang="pt")
      a <- attr(p,"eo_constrained_2d_data")
      for (kind in c("LC","WA")) {
        ref <- vegan::scores(f$fit,display=tolower(kind),choices=1:2,scaling=sc)
        # vegan attaches a 'const' attribute used for scaling; compare values only.
        expect_equal(unname(as.matrix(a$sites[a$sites$entity==kind,c("x","y")])),unname(ref),
          ignore_attr=TRUE)
      }
      expect_equal(nrow(a$paired),nrow(dune)); expect_equal(a$arrows$x,2*a$arrows$raw_x)
      expect_equal(a$arrows$y,2*a$arrows$raw_y)
      expect_equal(unname(a$axis_pct),unname(100*f$eigenvalues_constrained[1:2]/f$fit$tot.chi))
      expect_equal(a$inference$p,f$global_test$p_value)
      expect_true(is.expression(p$labels$subtitle)); expect_gt(length(ggplot2::ggplot_build(p)$data),0)
    }
  }
})

test_that("dbRDA supplementary centroids use exactly the plotted basis", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_dbrda(dune,~A1+Management,dune.env,permutations=19,seed=1)
  p <- EO_constrained_2d(f,species="supplementary",site_scores="lc",scaling=2)
  a <- attr(p,"eo_constrained_2d_data")
  ref <- crossprod(as.matrix(dune),as.matrix(a$sites[,c("x","y")]))/colSums(dune)
  expect_equal(unname(as.matrix(a$species[,c("x","y")])),unname(ref))
  expect_error(EO_constrained_2d(f,species="native"),"Native species unavailable")
  expect_error(EO_constrained_2d(f,species="supplementary",site_scores="both"),"single site basis")
  expect_error(EO_constrained_2d(f,species="supplementary",x=dune[nrow(dune):1,]),"exact site order")
})

test_that("partial model and ranking retain denominator and site points", {
  data(dune,package="vegan"); data(dune.env,package="vegan")
  f <- EO_cca(dune,~A1+Management+Condition(Moisture),dune.env,permutations=19,seed=1)
  a <- attr(EO_constrained_2d(f,env_top_n=1,env_metric="lc_cos2",max_labels=2,label_metric="cos2"),"eo_constrained_2d_data")
  expect_lte(nrow(a$arrows),1); expect_lte(nrow(a$labels),2)
  expect_equal(nrow(a$sites),nrow(dune)); expect_equal(nrow(a$species),ncol(dune))
  expect_true(any(grepl("Partial model",a$cautions,fixed=TRUE)))
  expect_error(EO_constrained_2d(f,axes=c(1,100)),"not available")
})

test_that("nonlinear strategy 2 is audited without arrows and legacy p is suppressed", {
  y <- matrix(c(2,-1,0,1,-2,3),3,2,dimnames=list(letters[1:3],c("sp1","sp2")))
  a <- EcoOrd:::eo_ncca_axes(y,y,c(.2,.3,.5),c(.4,.6))
  bp <- matrix(c(.5,.3,.2,.7),2,2,dimnames=list(c("u","v"),names(a$eigenvalues)))
  f <- structure(c(a,list(env_scores1=bp,env_scores2=bp,biplot_strategy="strategy2",tot_variance=sum(y^2),var_explained=sum(y^2),permutation_mode="legacy",perm_test=list(mode="legacy",p_value=.01))),class="EO_cca_nonlinear")
  z <- attr(EO_constrained_2d(f,site_scores="both",scaling=2),"eo_constrained_2d_data")
  expect_equal(nrow(z$arrows),0); expect_equal(nrow(z$unsigned_magnitudes),2); expect_true(is.na(z$inference$p))
  expect_equal(unname(as.matrix(z$sites[z$sites$entity=="LC",c("x","y")])),unname(sweep(a$lc_scores1,2,sqrt(a$eigenvalues),`/`)))
  f$biplot_strategy <- "strategy1"; f$env_scores2[1,1] <- -.5
  z <- attr(EO_constrained_2d(f),"eo_constrained_2d_data")
  expect_equal(z$arrows$raw_x[1],-.5)
})

test_that("CAP uses canonical scores and trace inference rather than inertia", {
  z <- matrix(c(-2,-1,1,2,0,1,-1,2),4,2,dimnames=list(letters[1:4],c("LD1","LD2")))
  f <- structure(list(canonical_scores=z,canonical_correlations=c(.8,.4),trace_statistic=.8,loo_accuracy=.75,tests=data.frame(statistic=c("loo_accuracy","trace"),p_value=c(.1,.05),mc_se=c(.02,.01),nperm=c(99,99))),class="EO_cap")
  p <- EO_constrained_2d(f); a <- attr(p,"eo_constrained_2d_data")
  expect_equal(unname(as.matrix(a$sites[,c("x","y")])),unname(z)); expect_true(all(is.na(a$axis_pct)))
  expect_true(is.na(a$inference$r2)); expect_equal(a$inference$p,.05); expect_equal(a$inference$mc_se,.01)
  expect_error(EO_constrained_2d(f,site_scores="lc"),"CAP requires")
  expect_error(EO_constrained_2d(f,environment="native"),"no native")
})
