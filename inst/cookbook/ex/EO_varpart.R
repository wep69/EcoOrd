### Name: EO_varpart
### Title: Variation partitioning
### Aliases: EO_varpart print.EO_varpart

### ** Examples

# Ecological example: dune meadow vegetation, Management vs A1
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
                    permutations = 99, seed = 1)
  eo
  eo$tests
}

# Agronomic example: soil microbiota (DBC), cropping system vs
# block, simulated with a fixed seed
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
  Block = factor(rep(1:4, 3)))
eo_soil <- EO_varpart(x_soil, ~ System, ~ Block, data = env_soil,
                       permutations = 99, seed = 1)
eo_soil$fractions

# Diagnostic example: gradient vs Zone, simulated with known truth
# (the shared fraction dominates because Zone is defined by
# gradient terciles)
sim <- EcoOrd:::eo_sim_varpart(seed = 20261213)
eo_v <- EO_varpart(sim$x, ~ gradient, ~ Zone, data = sim$env,
                   permutations = 99, seed = 1)
eo_v$fractions
eo_v$tests




