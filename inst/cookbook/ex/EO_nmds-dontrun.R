# Heavier run: 50 random starts on the dune data (too slow for the
# routine check, so it is not executed by R CMD check)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo_big <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 50, seed = 1)
  eo_big$stress_table
}
