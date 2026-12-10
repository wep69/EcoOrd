# Ecological example: dune meadow vegetation, Bray-Curtis, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  eo
  EO_table(eo)
}

