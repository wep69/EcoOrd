### Name: EO_nmds
### Title: Non-metric multidimensional scaling (NMDS)
### Aliases: EO_nmds print.EO_nmds

### ** Examples

# Ecological example: dune meadow vegetation, Bray-Curtis, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  eo
  EO_table(eo)
}

# Agronomic example: weed flora under three management systems (DIC),
# simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
eo_weed$stress

# Diagnostic example: community simulated along a known gradient;
# the first NMDS axis should recover the gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
cor(eo_g$site_scores[, 1], sim$gradient)
