# Ecological example: alt text of a PCoA plot of the dune vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  EO_plot_alt_text(p)
}

