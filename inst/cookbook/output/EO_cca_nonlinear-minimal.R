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

