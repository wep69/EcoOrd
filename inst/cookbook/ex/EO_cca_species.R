### Name: EO_cca_species
### Title: Species optima and tolerances of a CCA
### Aliases: EO_cca_species

### ** Examples

# Ecological example: optima and tolerances of the dune species
# on the management CCA axes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  sp <- EO_cca_species(eo)
  sp[sp$axis == "CCA1", ][order(-sp$tolerance[sp$axis == "CCA1"]), ][1:3, ]
}

# Agronomic example: optima of the weed flora on the partial-CCA
# axis (month partialled out)
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
env_weed <- data.frame(
  Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                            each = 4)),
  Month = factor(rep(c("Jan", "Fev", "Mar", "Abr"), 3)))
eo_weed <- EO_cca(x_weed, ~ Management + Condition(Month),
                  data = env_weed, permutations = 99, seed = 1)
EO_cca_species(eo_weed)

# Diagnostic example: optima of the community simulated along a
# known gradient; the CCA1 optima should recover the known optima
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
env_g <- data.frame(gradient = sim$gradient)
eo_g <- EO_cca(sim$x, ~ gradient, data = env_g,
                permutations = 99, seed = 1)
sp_g <- EO_cca_species(eo_g)
cor(sp_g$optimum[sp_g$axis == "CCA1"], sim$optima)
sp_g$tolerance[sp_g$axis == "CCA1"]




