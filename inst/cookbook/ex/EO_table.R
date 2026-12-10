### Name: EO_table
### Title: Consolidated interpretation table
### Aliases: EO_table EO_table.default EO_table.EO_pcoa EO_table.EO_ca
###   EO_table.EO_dca EO_table.EO_dbrda EO_table.EO_rda EO_table.EO_cca
###   EO_table.EO_cca_nonlinear EO_table.EO_cap EO_table.EO_varpart
###   EO_table.EO_forward_sel EO_table.EO_nmds

### ** Examples

# Ecological example: PCoA and CA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo_pcoa <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_table(eo_pcoa)
  eo_ca <- EO_ca(dune)
  EO_table(eo_ca)
  EO_table(eo_ca, what = "species")
}

# Agronomic example: NMDS stress table for the weed flora (DIC),
# simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
eo_nmds <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
EO_table(eo_nmds)

# Diagnostic example: DCA table for the community simulated along a
# known gradient
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_dca <- EO_dca(sim$x)
EO_table(eo_dca)




