# Internal contract shared by ordination and metric bootstrap.
# Seeded calls restore the caller's RNG state, including an absent seed.
eo_boot_rng_restore <- function() {
  had <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = .GlobalEnv, inherits = FALSE) else NULL
  function() {
    if (had) assign(".Random.seed", old, envir = .GlobalEnv) else
      if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
        rm(".Random.seed", envir = .GlobalEnv)
    invisible(NULL)
  }
}

# Reuse the constrained replay checks (rank, factor levels, contrast coding).
eo_boot_design_refit <- function(object, cls, idx) {
  f <- eo_metric_boot_refit(object, cls, idx)
  if (cls %in% c("EO_pcoa", "EO_ca"))
    return(list(site_scores = eo_boot_ref_scores(f),
      eigenvalues = eo_boot_ref_eigenvalues(f), stress = NA_real_))
  eig <- f$eigenvalues_constrained
  sc <- if (cls == "EO_dbrda") vegan::scores(f$fit, display = "sites") else
    vegan::scores(f$fit, display = "sites", scaling = 1, choices = seq_along(eig))
  list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig), stress = NA_real_)
}

# Conditional simulation precision for the valid-draw rate, not an SE for
# an estimated quantile endpoint or a confidence interval for coverage.
eo_boot_sampling_summary <- function(audit, level) {
  B <- nrow(audit); used <- sum(audit$status != "failed")
  p <- used / B
  data.frame(B = B, B.used = used, B.failed = B - used,
    B.partial = sum(audit$status == "partial"),
    B.nonconverged = sum(audit$converged %in% FALSE),
    valid_fraction = p, valid_fraction_mcse = sqrt(p * (1-p) / B),
    nominal_tail_probability = (1-level)/2,
    nominal_tail_expected_count = used*(1-level)/2)
}
