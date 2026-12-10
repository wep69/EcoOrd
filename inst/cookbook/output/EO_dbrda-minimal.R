# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}

