### Name: EO_nmds_stress
### Title: Distribution of NMDS stress over random starts
### Aliases: EO_nmds_stress print.EO_nmds_stress

### ** Examples

# Ecological example: stress distribution of the dune NMDS, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  st <- EO_nmds_stress(dune, distance = "bray", k = 2, nstarts = 10, seed = 1)
  st
  st$summary
}

# Agronomic example: stress distribution of the weed flora (DIC)
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
st_weed <- EO_nmds_stress(x_weed, distance = "bray", k = 2,
                          nstarts = 10, seed = 1)
st_weed$summary

# Diagnostic example: stress distribution along a known gradient;
# stress should be low at k = 2 for a one-dimensional gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
st_g <- EO_nmds_stress(sim$x, distance = "bray", k = 2,
                       nstarts = 10, seed = 1)
st_g$summary




