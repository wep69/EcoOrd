### Name: EO_plot_alt_text
### Title: Retrieve the alt text of an EcoOrd plot
### Aliases: EO_plot_alt_text

### ** Examples

# Ecological example: alt text of a PCoA plot of the dune vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  EO_plot_alt_text(p)
}

# Agronomic example: alt text survives adding a layer with `+`
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
p_soil <- EO_plot(eo_soil) + ggplot2::ggtitle("Soil microbiota (DBC)")
EO_plot_alt_text(p_soil)

# Diagnostic example: a plot not made by EcoOrd carries no alt text
p_plain <- ggplot2::ggplot(data.frame(x = 1:3, y = 1:3),
                           ggplot2::aes(x, y)) + ggplot2::geom_point()
EO_plot_alt_text(p_plain)




