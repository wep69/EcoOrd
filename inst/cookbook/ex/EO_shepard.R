### Name: EO_shepard
### Title: Shepard diagram of an NMDS solution
### Aliases: EO_shepard

### ** Examples

# Ecological example: Shepard diagram of the NMDS of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  EO_shepard(eo)
}

# Agronomic example: Shepard diagram of the NMDS of the weed flora
# (DIC)
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
EO_shepard(eo_weed)

# Diagnostic example: Shepard diagram of the NMDS of the community
# simulated along a known gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
EO_shepard(eo_g)




