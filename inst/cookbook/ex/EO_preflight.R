### Name: EO_preflight
### Title: Pre-flight diagnostic of a community matrix
### Aliases: EO_preflight print.EO_preflight

### ** Examples

# Ecological example: dune meadow vegetation (vegan::dune)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  EO_preflight(dune)
}

# Agronomic example: weed flora under three management systems (DIC),
# simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
EO_preflight(x_weed)

# Diagnostic example: community simulated along a known long gradient
# (0 to 10); the first DCA axis should be long (several SD) and the
# recommendation should point to DCA
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
pf <- EO_preflight(sim$x)
pf$gradient_length
pf$recommendation




