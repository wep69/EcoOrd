# Ecological example: species contributions of the CA of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  EO_contrib_plot(eo)
}

