# Ecological example: Bray-Curtis heatmap of the dune vegetation,
# ordered by the first PCoA axis
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_dist_heatmap(eo)
}

