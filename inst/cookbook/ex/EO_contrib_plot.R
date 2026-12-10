### Name: EO_contrib_plot
### Title: Contributions of species to the axes
### Aliases: EO_contrib_plot

### ** Examples

# Ecological example: species contributions of the CA of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  EO_contrib_plot(eo)
}

# Agronomic example: species contributions of the DCA of the weed
# flora (DIC)
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_weed <- EO_dca(x_weed)
EO_contrib_plot(eo_weed)

# Diagnostic example: species contributions of the RDA of the
# community simulated along a known gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
env_g <- data.frame(gradient = sim$gradient)
eo_g <- EO_rda(sim$x, ~ gradient, data = env_g)
EO_contrib_plot(eo_g)




