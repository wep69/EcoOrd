### Name: EO_cca
### Title: Canonical correspondence analysis (CCA), linear and partial
### Aliases: EO_cca summary.EO_cca print.EO_cca

### ** Examples

# Ecological example: dune meadow vegetation, CCA constrained by
# management and thickness of the A1 horizon
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  eo
  EO_table(eo)
  EO_cca_species(eo)
}

# Agronomic example: weed flora under three management systems (DIC),
# partial CCA with month as the nuisance covariable (simulated with
# a fixed seed); the conditional inertia is the part partialled out
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
env_weed <- data.frame(
  Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                            each = 4)),
  Month = factor(rep(c("Jan", "Fev", "Mar", "Abr"), 3)))
eo_weed <- EO_cca(x_weed, ~ Management + Condition(Month),
                  data = env_weed, permutations = 99, seed = 1)
eo_weed$conditional_inertia
eo_weed$constrained_inertia

# Diagnostic example: community simulated along a known gradient
# with known species optima; the first CCA axis should recover the
# gradient and the optima should recover the truth
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
env_g <- data.frame(gradient = sim$gradient)
eo_g <- EO_cca(sim$x, ~ gradient, data = env_g,
                permutations = 99, seed = 1)
cor(eo_g$site_scores1[, 1], sim$gradient)
sp_g <- EO_cca_species(eo_g)
cor(sp_g$optimum[sp_g$axis == "CCA1"], sim$optima)




