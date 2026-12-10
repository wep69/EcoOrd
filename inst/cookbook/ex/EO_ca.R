### Name: EO_ca
### Title: Correspondence analysis (CA)
### Aliases: EO_ca summary.EO_ca print.EO_ca

### ** Examples

# Ecological example: dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  summary(eo)
  EO_table(eo)
  EO_table(eo, what = "species")
}

# Agronomic example: weed flora under three management systems (DIC),
# simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_weed <- EO_ca(x_weed)
eo_weed$rare_dominant[[1]]

# Diagnostic example: community simulated along a known gradient;
# the first CA axis should recover the gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_ca(sim$x)
cor(eo_g$site_scores1[, 1], sim$gradient)




