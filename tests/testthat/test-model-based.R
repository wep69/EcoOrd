eo_model_example <- function() {
  set.seed(163)
  x <- matrix(stats::rpois(120, lambda = 4), 30, 4,
              dimnames = list(paste0("s", 1:30), paste0("sp", 1:4)))
  e <- data.frame(treatment = factor(rep(c("Control", "Treatment"), each = 15)), row.names = rownames(x))
  list(x = x, e = e)
}

test_that("model-based contract refuses invalid responses and unverified designs", {
  d <- eo_model_example()
  expect_error(EO_gllvm(d$x), "Declare independent")
  expect_error(EO_gllvm(d$x + 0.5, independent = TRUE, rationale = "test"), "raw integer")
  expect_error(EO_gllvm(d$x, family = "binomial", independent = TRUE, rationale = "test"), "0/1")
  expect_error(EO_mvabund(d$x, d$e[30:1,,drop=FALSE], independent = TRUE, rationale = "test"), "same order")
  expect_error(EO_mvabund(d$x, d$e, B = 2, independent = TRUE, rationale = "test"), "at least 19")
  e <- d$e; e$duplicate <- e$treatment
  expect_error(EO_gllvm(d$x, e, independent = TRUE, rationale = "test"), "rank deficient")
})

test_that("model input retains all-zero sites and does not silently filter", {
  d <- eo_model_example(); d$x[1,] <- 0
  z <- EcoOrd:::eo_model_inputs(d$x, d$e, "poisson", TRUE, "simulated independent rows")
  expect_identical(z$x, d$x)
  expect_equal(z$rank, 2L)
})

test_that("manyglm coefficients agree with independent Poisson GLM fits", {
  skip_if_not_installed("mvabund")
  d <- eo_model_example()
  fit <- EO_mvabund(d$x, d$e, family = "poisson", independent = TRUE,
    rationale = "simulated independent rows", seed = 163)
  tab <- EO_table(fit, "coefficients")
  for (j in seq_len(ncol(d$x))) {
    ref <- stats::glm(d$x[,j] ~ treatment, data = d$e, family = stats::poisson())
    expect_equal(tab$estimate[tab$species == colnames(d$x)[j]], unname(stats::coef(ref)), tolerance = 1e-5)
  }
  expect_equal(nrow(EO_table(fit, "residuals")), length(d$x))
  expect_s3_class(EO_plot_model(fit, "qq"), "ggplot")
  expect_equal(nrow(EO_table(fit, "tests")), 0)
})

test_that("PIT-trap raw p-values are tied to engine evidence", {
  skip_if_not_installed("mvabund")
  d <- eo_model_example()
  fit <- suppressWarnings(EO_mvabund(d$x, d$e, family = "poisson", B = 39,
    independent = TRUE, rationale = "simulated independent rows", seed = 163))
  t <- EO_table(fit, "tests"); sp <- EO_table(fit, "species")
  expect_equal(nrow(t), 1L); expect_equal(nrow(sp), ncol(d$x))
  # A regular simulated Poisson case must pass the candidate runtime gate.
  expect_true(fit$diagnostics$resampling_complete)
  expect_equal(t$p_value, unname(fit$inference$table[2,"Pr(>Dev)"]))
  expect_equal(sp$p_adjusted, stats::p.adjust(sp$p_value, "holm"))
  expect_equal(t$mc_se, sqrt(t$p_value*(1-t$p_value)/39))
})

test_that("descriptive agreement checks identifiers and invariance", {
  set.seed(11)
  a <- matrix(stats::rnorm(30), 15, 2, dimnames = list(paste0("s",1:15), NULL))
  fake <- structure(list(k=2L, site_scores=a, diagnostics=data.frame(engine_converged=TRUE)), class="EO_gllvm")
  b <- a[,2:1,drop=FALSE]*5 + 3
  expect_equal(EO_compare_model_ordination(fake,b)$procrustes_correlation, 1, tolerance=1e-8)
  expect_error(EO_compare_model_ordination(fake,b[15:1,]), "site IDs")
})

test_that("GLLVM latent and diagnostic outputs match the native engine", {
  skip_if_not_installed("gllvm")
  d <- eo_model_example()
  fit <- EO_gllvm(d$x, family="poisson", k=1L, n_init=2L, independent=TRUE,
                  rationale="simulated independent rows", seed=163)
  expect_equal(unname(fit$site_scores), unname(as.matrix(gllvm::getLV(fit$engine, type="residual"))))
  eng_loads <- tryCatch(as.matrix(gllvm::getLoadings(fit$engine)), error=function(e) NULL)
  if (is.null(eng_loads)) {
    ## gllvm 2.0.15 getLoadings() fails for num.lv = 1: diag(scalar) is 0x0.
    th <- as.matrix(fit$engine$params$theta); k <- fit$engine$num.lv
    lv <- (ncol(th)-k+1):ncol(th)
    th[,lv] <- sweep(th[,lv,drop=FALSE],2L,tail(fit$engine$params$sigma.lv,k),`*`)
    eng_loads <- th
  }
  expect_equal(unname(fit$species_scores), unname(eng_loads))
  expect_length(fit$engine_seed, 2)
  expect_equal(nrow(EO_table(fit,"sites")), nrow(d$x))
  expect_equal(nrow(EO_table(fit,"residuals")), length(d$x))
})

test_that("manyglm pilot accepts binary and negative binomial observations", {
  skip_if_not_installed("mvabund")
  d <- eo_model_example()
  set.seed(15)
  yb <- matrix(stats::rbinom(length(d$x), 1, .45), nrow(d$x), ncol(d$x), dimnames=dimnames(d$x))
  yn <- matrix(stats::rnbinom(length(d$x), size=2, mu=5), nrow(d$x), ncol(d$x), dimnames=dimnames(d$x))
  for (fam in c("binomial", "negative.binomial")) {
    y <- if (fam == "binomial") yb else yn
    fit <- EO_mvabund(y, d$e, family=fam, independent=TRUE,
      rationale="Independent simulated plots", seed=15)
    expect_equal(nrow(EO_table(fit,"coefficients")), 2*ncol(y))
    expect_identical(fit$family, fam)
  }
})
