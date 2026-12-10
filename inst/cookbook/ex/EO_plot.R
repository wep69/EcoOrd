### Name: EO_plot
### Title: Ordination plot (2D)
### Aliases: EO_plot

### ** Examples

# Ecological example: PCoA of the dune meadow vegetation, sites
# coloured by management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot(eo, group = dune.env$Management)
}

# Agronomic example: RDA triplot of the soil microbiota (DBC),
# sites by cropping system, species, and environmental arrows
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  system = rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4),
  block = factor(rep(1:4, 3)))
eo_rda <- EO_rda(x_soil, ~ system + block, data = env_soil)
ef_soil <- EO_envfit(eo_rda, env_soil["system"], permutations = 99, seed = 1)
EO_plot(eo_rda, group = env_soil$system, envfit = ef_soil)

# Diagnostic example: PCoA of the community simulated along a known
# gradient, with bootstrap confidence ellipses (B = 19)
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
bt_g <- EO_bootstrap(eo_g, context = "sites", B = 19, seed = 1)
EO_plot(eo_g, bootstrap = bt_g)




