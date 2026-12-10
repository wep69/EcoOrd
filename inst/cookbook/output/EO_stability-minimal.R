# Ecological example: stability of the PCoA of dune, sites bootstrap
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  st <- EO_stability(eo, context = "sites", B = 19, seed = 1)
  st
  st$per_axis
}

