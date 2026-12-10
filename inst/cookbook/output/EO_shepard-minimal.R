# Ecological example: Shepard diagram of the NMDS of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  EO_shepard(eo)
}

