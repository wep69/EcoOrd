### Name: EO_scree
### Title: Scree plot with the broken-stick criterion
### Aliases: EO_scree

### ** Examples

# Ecological example: scree plot of the PCoA of the dune vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_scree(eo)
}

# Agronomic example: scree plot of the PCoA of the soil microbiota
# (DBC)
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
EO_scree(eo_soil)

# Diagnostic example: scree plot of the CA of the community simulated
# along a known gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_ca(sim$x)
EO_scree(eo_g)




