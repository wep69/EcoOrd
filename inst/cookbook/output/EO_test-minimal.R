# Ecological example: PERMANOVA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("permanova", formula = dune ~ Management,
                data = dune.env, permutations = 99, seed = 1)
  eo
  eo$table
}

