### Name: EO_biplot
### Title: Biplot and triplot
### Aliases: EO_biplot

### ** Examples

# Ecological example: RDA triplot of the dune vegetation (Hellinger)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  EO_biplot(eo, group = dune.env$Management, envfit = ef)
}

# Agronomic example: RDA biplot of the soil microbiota (DBC) without
# environmental arrows
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  system = rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4),
  block = factor(rep(1:4, 3)))
eo_soil <- EO_rda(x_soil, ~ system + block, data = env_soil)
EO_biplot(eo_soil, group = env_soil$system)

# Diagnostic example: CA biplot of the community simulated along a
# known gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_ca(sim$x)
EO_biplot(eo_g)




