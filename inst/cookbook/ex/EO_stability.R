### Name: EO_stability
### Title: Stability of an ordination across bootstrap replicates
### Aliases: EO_stability print.EO_stability

### ** Examples

# Ecological example: stability of the PCoA of dune, sites bootstrap
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  st <- EO_stability(eo, context = "sites", B = 19, seed = 1)
  st
  st$per_axis
}

# Agronomic example: stability of the NMDS of weed flora (DIC)
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
st_weed <- EO_stability(eo_weed, context = "sites", B = 19, seed = 1)
st_weed$per_axis

# Diagnostic example: stability of the CA of the known gradient;
# the first axis should be stable (strong gradient)
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_ca(sim$x)
st_g <- EO_stability(eo_g, context = "sites", B = 19, seed = 1)
st_g$per_axis$unstable




