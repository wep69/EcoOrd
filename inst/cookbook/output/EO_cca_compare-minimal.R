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

