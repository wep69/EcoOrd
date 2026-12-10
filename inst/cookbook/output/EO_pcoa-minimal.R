# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  eo
  EO_table(eo)
}

