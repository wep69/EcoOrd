# Ecological example: dune meadow vegetation (gradient ~3.7 SD)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_dca(dune)
  eo
  EO_table(eo)
}

