### Name: EO_pcoa
### Title: Principal coordinates analysis (PCoA)
### Aliases: EO_pcoa print.EO_pcoa

### ** Examples

# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  eo
  EO_table(eo)
}

# Agronomic example: soil microbiota under three cropping systems
# (DBC), simulated with a fixed seed
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
eo_soil$correction_effect$procrustes_correlation

# Diagnostic example: community simulated along a known gradient;
# the first PCoA axis should recover the gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
cor(eo_g$site_scores[, 1], sim$gradient)




