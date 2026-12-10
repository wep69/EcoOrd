### Name: EO_dca
### Title: Detrended correspondence analysis (DCA)
### Aliases: EO_dca print.EO_dca

### ** Examples

# Ecological example: dune meadow vegetation (gradient ~3.7 SD)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_dca(dune)
  eo
  EO_table(eo)
}

# Agronomic example: soil microbiota under three cropping systems
# (DBC), simulated with a fixed seed
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
eo_soil <- EO_dca(x_soil)
eo_soil$axis_lengths

# Diagnostic example: community simulated along a known long gradient
# (0 to 10); the first DCA axis should be long (several SD) and
# should recover the gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_dca(sim$x)
eo_g$axis_lengths[1]
cor(eo_g$site_scores[, 1], sim$gradient)




