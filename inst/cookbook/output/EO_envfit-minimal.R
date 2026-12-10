# Ecological example: fit the dune environment onto a dbRDA
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture", "Management")],
                   permutations = 99, seed = 1)
  ef$vectors
  ef$factors
}

