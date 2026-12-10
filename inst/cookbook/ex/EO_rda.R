### Name: EO_rda
### Title: Redundancy analysis (RDA) on transformed community data
### Aliases: EO_rda print.EO_rda

### ** Examples

# Ecological example: dune meadow vegetation, Hellinger
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
                transform = "hellinger", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}

# Agronomic example: soil microbiota under three cropping systems
# (DBC), simulated with a fixed seed; chord transformation
sim <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
  Block = factor(rep(1:4, 3)))
eo_soil <- EO_rda(sim, ~ System + Block, data = env_soil,
                   transform = "chord", permutations = 99, seed = 1)
eo_soil$terms_table

# Diagnostic example: community simulated along a known gradient;
# the first RDA axis should recover the gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
env_g <- data.frame(gradient = sim$gradient)
eo_g <- EO_rda(sim$x, ~ gradient, data = env_g,
                transform = "hellinger", permutations = 99, seed = 1)
cor(eo_g$site_scores1[, 1], sim$gradient)
eo_g$species_axis_cor[1:3, 1]




