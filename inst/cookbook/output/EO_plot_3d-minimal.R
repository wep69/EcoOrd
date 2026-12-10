# Ecological example: interactive 3D PCoA of the dune vegetation --
# axis 3 carries 9.1% of the inertia, so the 3D plot is justified
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot_3d(eo, group = dune.env$Management)
}

