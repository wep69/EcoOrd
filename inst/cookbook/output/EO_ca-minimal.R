# Ecological example: dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  summary(eo)
  EO_table(eo)
  EO_table(eo, what = "species")
}

