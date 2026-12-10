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

