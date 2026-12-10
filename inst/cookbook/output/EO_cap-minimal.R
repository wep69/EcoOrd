# Ecological example: dune meadow vegetation, groups = Management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
                distance = "bray", permutations = 99, seed = 1)
  eo
  eo$accuracy_by_m
}

