# Ecological example: PCoA and CA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo_pcoa <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_table(eo_pcoa)
  eo_ca <- EO_ca(dune)
  EO_table(eo_ca)
  EO_table(eo_ca, what = "species")
}

