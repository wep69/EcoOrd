# Ecological example: optima and tolerances of the dune species
# on the management CCA axes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  sp <- EO_cca_species(eo)
  sp[sp$axis == "CCA1", ][order(-sp$tolerance[sp$axis == "CCA1"]), ][1:3, ]
}

