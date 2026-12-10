### Name: EO_cap
### Title: Canonical analysis of principal coordinates (CAP)
### Aliases: EO_cap print.EO_cap

### ** Examples

# Ecological example: dune meadow vegetation, groups = Management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
                distance = "bray", permutations = 99, seed = 1)
  eo
  eo$accuracy_by_m
}

# Agronomic example: weed flora under three management systems
# (DIC), simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                        each = 4))
eo_weed <- EO_cap(x_weed, grouping = grp_weed, distance = "bray",
                   permutations = 99, seed = 1)
eo_weed$confusion

# Diagnostic example: 2 x 2 factorial with known effects; the four
# combinations are well separated, so classification should be high
sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
eo_f <- EO_cap(sim$x, grouping = sim$env$group, distance = "bray",
                permutations = 99, seed = 1)
eo_f$m
eo_f$loo_accuracy




