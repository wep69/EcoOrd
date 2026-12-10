### Name: EO_save_plot
### Title: Save an EcoOrd plot for publication
### Aliases: EO_save_plot

### ** Examples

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

# Agronomic example: save a soil-microbiota plot as PDF (vector;
# dpi is ignored) with the sidecar
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
f_pdf <- file.path(tempdir(), "soil-pcoa.pdf")
EO_save_plot(EO_plot(eo_soil), f_pdf)
file.exists(f_pdf)

# Diagnostic example: `alt.text = FALSE` writes no sidecar
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
f2 <- file.path(tempdir(), "gradient-pcoa.png")
EO_save_plot(EO_plot(eo_g), f2, dpi = 300, alt.text = FALSE)
file.exists(sub("\\.png$", ".alt.txt", f2))




