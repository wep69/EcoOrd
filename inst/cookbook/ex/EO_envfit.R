### Name: EO_envfit
### Title: Fit environmental vectors and factors onto an ordination
### Aliases: EO_envfit print.EO_envfit

### ** Examples

# Ecological example: fit the dune environment onto a dbRDA
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture", "Management")],
                   permutations = 99, seed = 1)
  ef$vectors
  ef$factors
}

# Agronomic example: fit management onto a PCoA of the weed flora
# (DIC), simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                        each = 4))
eo_weed <- EO_pcoa(x_weed, distance = "bray", correction = "lingoes")
env_weed <- data.frame(Management = grp_weed,
                       N1 = c(0.5, -0.3, 1.2, 0.1, -0.8, 0.4,
                              0.9, -1.1, 0.2, 0.7, -0.5, 0.3))
ef_weed <- EO_envfit(eo_weed, env_weed, permutations = 99, seed = 1)
ef_weed$vectors

# Diagnostic example: fit the known gradient onto the CA of the
# community simulated along it; the gradient should fit strongly
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_g <- EO_ca(sim$x)
env_g <- data.frame(gradient = sim$gradient)
ef_g <- EO_envfit(eo_g, env_g, permutations = 99, seed = 1)
ef_g$vectors




