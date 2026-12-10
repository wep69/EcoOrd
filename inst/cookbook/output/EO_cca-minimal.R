# Ecological example: dune meadow vegetation, CCA constrained by
# management and thickness of the A1 horizon
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  eo
  EO_table(eo)
  EO_cca_species(eo)
}

