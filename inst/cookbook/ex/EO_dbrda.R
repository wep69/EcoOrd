### Name: EO_dbrda
### Title: Distance-based redundancy analysis (dbRDA)
### Aliases: EO_dbrda print.EO_dbrda

### ** Examples

# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}

# Agronomic example: weed flora under three management systems
# (DIC), simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
env_weed <- data.frame(
  Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                            each = 4)))
eo_weed <- EO_dbrda(x_weed, ~ Management, data = env_weed,
                     distance = "bray", permutations = 99, seed = 1)
eo_weed$terms_table

# Diagnostic example: 2 x 2 factorial with known effects; the
# interaction grouping should be recovered
sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
eo_f <- EO_dbrda(sim$x, ~ Irrigation * Fertiliser, data = sim$env,
                  distance = "bray", permutations = 99, seed = 1)
eo_f$global_test
eo_f$r_squared




