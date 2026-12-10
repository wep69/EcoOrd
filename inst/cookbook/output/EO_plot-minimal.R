# Ecological example: PCoA of the dune meadow vegetation, sites
# coloured by management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot(eo, group = dune.env$Management)
}

