### Name: EO_forward_sel
### Title: Forward selection of explanatory variables (Blanchet double
###   criterion)
### Aliases: EO_forward_sel print.EO_forward_sel

### ** Examples

# Ecological example: forward selection for the dune meadow
# vegetation (Hellinger RDA)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                  transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                        permutations = 99, seed = 1)
  eo
  eo$steps
}

# Agronomic example: 2 x 2 factorial, simulated with a fixed seed;
# the two factors should be selected, the noise variables not
sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
null <- EO_rda(sim$x, ~ 1, data = sim$env,
                transform = "hellinger", permutations = 99, seed = 1)
eo_f <- EO_forward_sel(null,
                        ~ Irrigation + Fertiliser + N1 + N2,
                        permutations = 99, seed = 1)
eo_f$selected

# Diagnostic example: dbRDA forward selection on the weed flora
# (DIC); Management is the only candidate and should be selected
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
env_weed <- data.frame(
  Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                            each = 4)),
  N1 = c(0.4, -0.2, 0.9, -0.7, 0.1, 0.6, -0.3, 1.0,
         -0.5, 0.2, -0.9, 0.8))
null <- EO_dbrda(x_weed, ~ 1, data = env_weed,
                  distance = "bray", permutations = 99, seed = 1)
eo_w <- EO_forward_sel(null, ~ Management + N1,
                        permutations = 99, seed = 1)
eo_w$selected

# CCA example: forward selection for the dune meadow vegetation;
# the steps carry the marginal and conditional eigenvalues
# (ter Braak & Verdonschot 1995, Table 3)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null_cca <- EO_cca(dune, ~ 1, data = dune.env,
                     permutations = 99, seed = 1)
  eo_cca <- EO_forward_sel(null_cca, ~ Management + A1 + Moisture,
                            permutations = 99, seed = 1, trace = FALSE)
  eo_cca$selected
  eo_cca$steps[, c("variable", "p_value",
                    "marginal_eigenvalue", "conditional_eigenvalue")]
}




