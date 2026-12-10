### Name: EO_dist_heatmap
### Title: Ordered heatmap of a dissimilarity matrix
### Aliases: EO_dist_heatmap

### ** Examples

# Ecological example: Bray-Curtis heatmap of the dune vegetation,
# ordered by the first PCoA axis
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_dist_heatmap(eo)
}

# Agronomic example: heatmap of the soil microbiota (DBC), ordered by
# cropping system and then by the first PCoA axis
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
system <- rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
EO_dist_heatmap(eo_soil, group = system)

# Diagnostic example: heatmap of the community simulated along a known
# gradient, from the NMDS dissimilarity
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
EO_dist_heatmap(eo_g)




