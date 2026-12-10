# Ecological example: stress distribution of the dune NMDS, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  st <- EO_nmds_stress(dune, distance = "bray", k = 2, nstarts = 10, seed = 1)
  st
  st$summary
}

