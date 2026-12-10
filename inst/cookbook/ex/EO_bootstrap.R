### Name: EO_bootstrap
### Title: Bootstrap uncertainty for ordinations
### Aliases: EO_bootstrap print.EO_bootstrap

### ** Examples

# Ecological example: PCoA of the dune meadow vegetation,
# sites bootstrap, percentile intervals
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  bt
  bt$ci_eigenvalues
  bt$ci_scores[bt$ci_scores$axis == 1, ][1:3, ]
}

# Agronomic example: RDA of soil microbiota (DBC), species
# bootstrap with BCa intervals
sim <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
  Block = factor(rep(1:4, 3)))
eo_soil <- EO_rda(sim, ~ System + Block, data = env_soil,
                   transform = "chord", permutations = 99, seed = 1)
bt_soil <- EO_bootstrap(eo_soil, context = "species", B = 19,
                        type = "bca", seed = 1)
bt_soil$ci_eigenvalues

# Diagnostic example: community simulated along a known gradient;
# strata bootstrap (sites resampled within gradient terciles),
# so environments are never mixed
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
strata_g <- cut(sim$gradient, breaks = 3, labels = c("Low", "Mid", "High"))
bt_g <- EO_bootstrap(eo_g, context = "strata", B = 19,
                     strata = strata_g, seed = 1)
bt_g$procrustes




