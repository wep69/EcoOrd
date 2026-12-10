### Name: EO_plot_3d
### Title: Interactive 3D ordination plot (justified only)
### Aliases: EO_plot_3d

### ** Examples

# Ecological example: interactive 3D PCoA of the dune vegetation --
# axis 3 carries 9.1% of the inertia, so the 3D plot is justified
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot_3d(eo, group = dune.env$Management)
}

# Agronomic example: static fallback of the 3D PCoA of the soil
# microbiota (DBC) -- axis 3 carries 12.4% of the inertia
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
system <- rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
EO_plot_3d(eo_soil, group = system, interactive = FALSE)

# Diagnostic example: dbRDA of the dune vegetation -- axis 3 carries
# only 4.3% of the inertia and is not retained by broken-stick, so
# the 3D plot is NOT justified; with `require_justification = FALSE`
# it warns and draws anyway
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo_db <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                    distance = "bray")
  EO_plot_3d(eo_db, require_justification = FALSE, interactive = FALSE)
}




