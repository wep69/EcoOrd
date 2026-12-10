# Ecological example: RDA triplot of the dune vegetation (Hellinger)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  EO_biplot(eo, group = dune.env$Management, envfit = ef)
}

