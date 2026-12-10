# Ecological example: dune meadow vegetation, Hellinger
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
                transform = "hellinger", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}

