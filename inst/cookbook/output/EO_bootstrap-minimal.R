# Ecological example: PCoA of the dune meadow vegetation,
# sites bootstrap, percentile intervals
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  bt
  bt$ci_eigenvalues
  bt$ci_scores[bt$ci_scores$axis == 1, ][1:3, ]
}

