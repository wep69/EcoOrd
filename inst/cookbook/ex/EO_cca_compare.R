### Name: EO_cca_compare
### Title: Difference test between the nonlinear and the linear CCA
### Aliases: EO_cca_compare summary.EO_cca_compare print.EO_cca_compare

### ** Examples

# Ecological example: spruce forest floor vegetation (varespec),
# NCCA vs linear CCA on soil pH, humus depth and bare soil
# (varechem); on this data the NCCA does not beat the linear
# CCA, and the test says so -- that is the point of the test
if (requireNamespace("vegan", quietly = TRUE)) {
  data(varespec, package = "vegan")
  data(varechem, package = "vegan")
  eo_l <- EO_cca(varespec, ~ pH + Humdepth + Baresoil,
                 data = varechem, permutations = 99, seed = 1)
  eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
                            data = varechem, lambda = "min",
                            nperm = 19, seed = 1)
  cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
  cmp
  cmp$ncca
}

# Agronomic example: weed community against moisture and fertiliser
# (simulated with a fixed seed, nonlinear responses)
sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
env_ag <- data.frame(moisture = sim$env$x1,
                     fertiliser = sim$env$x2)
eo_l <- EO_cca(sim$x, ~ moisture + fertiliser, data = env_ag,
               permutations = 99, seed = 1)
eo_nl <- EO_cca_nonlinear(sim$x, ~ moisture + fertiliser,
                          data = env_ag, nperm = 19, seed = 1)
cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
cmp$recommendation

# Diagnostic example: community simulated with known nonlinear
# responses; the NCCA must beat the linear CCA here
sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
eo_l <- EO_cca(sim$x, ~ x1 + x2, data = env_d,
               permutations = 99, seed = 1)
eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d,
                          nperm = 19, seed = 1)
cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
cmp$F
cmp$p_value




