# Ecological example: dune meadow vegetation, Management vs A1
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
                    permutations = 99, seed = 1)
  eo
  eo$tests
}

