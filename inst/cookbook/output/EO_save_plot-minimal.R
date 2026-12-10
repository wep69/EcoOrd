# Ecological example: save a PCoA plot of the dune vegetation as PNG
# at 300 dpi, with the .alt.txt sidecar
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  f <- file.path(tempdir(), "dune-pcoa.png")
  EO_save_plot(p, f, dpi = 300)
  file.exists(f)
  file.exists(sub("\\.png$", ".alt.txt", f))
}

