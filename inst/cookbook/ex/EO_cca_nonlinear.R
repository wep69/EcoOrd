### Name: EO_cca_nonlinear
### Title: Nonlinear canonical correspondence analysis (NCCA)
### Aliases: EO_cca_nonlinear summary.EO_cca_nonlinear
###   print.EO_cca_nonlinear

### ** Examples

# Ecological example: spruce forest floor vegetation (varespec)
# against soil pH, humus depth and bare soil (varechem) -- few
# permutations so the example stays fast. `lambda = "min"` is
# used here because `lambda.1se` retains almost nothing on this
# sparse 44-species data. (The dune data cannot be used here:
# its environmental variables are factors, and the NCCA needs
# numeric variables.)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(varespec, package = "vegan")
  data(varechem, package = "vegan")
  eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
                            data = varechem, lambda = "min",
                            nperm = 19, seed = 1)
  eo_nl
  EO_table(eo_nl)
  EO_table(eo_nl, what = "terms")
}

# Agronomic example: weed community against soil moisture and
# fertiliser dose (simulated with a fixed seed); the responses
# are nonlinear in moisture, so nonlinear terms are selected
sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
env_ag <- data.frame(moisture = sim$env$x1,
                     fertiliser = sim$env$x2)
eo_ag <- EO_cca_nonlinear(sim$x, ~ moisture + fertiliser,
                          data = env_ag, nperm = 19, seed = 1)
eo_ag$var_explained / eo_ag$tot_variance
eo_ag$terms_table[, c("species", "r2adj_before", "r2adj_after")]

# Diagnostic example: community simulated with known nonlinear
# responses (sinusoidal and quadratic); the NCCA must beat the
# linear CCA in the difference test
sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d,
                          nperm = 19, seed = 1)
eo_l <- EO_cca(sim$x, ~ x1 + x2, data = env_d,
               permutations = 99, seed = 1)
cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
cmp




