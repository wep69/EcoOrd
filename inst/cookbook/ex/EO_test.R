### Name: EO_test
### Title: Permutation tests of community differences (PERMANOVA, ANOSIM,
###   Mantel)
### Aliases: EO_test print.EO_test

### ** Examples

# Ecological example: PERMANOVA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("permanova", formula = dune ~ Management,
                data = dune.env, permutations = 99, seed = 1)
  eo
  eo$table
}

# Agronomic example: ANOSIM of the weed flora under three
# management systems (DIC), simulated with a fixed seed
x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
                        each = 4))
eo_a <- EO_test("anosim", x = x_weed, grouping = grp_weed,
                distance = "bray", permutations = 99, seed = 1)
eo_a$statistic

# Diagnostic example: Mantel test on the 2 x 2 factorial with known
# effects; community dissimilarity against the dissimilarity of the
# grouping (sites of the same combination should be similar)
sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
d_comm <- vegan::vegdist(sim$x, method = "bray")
d_group <- stats::dist(as.numeric(sim$env$group))
eo_m <- EO_test("mantel", x = d_comm, y = d_group,
                permutations = 99, seed = 1)
eo_m$statistic
eo_m$p_value




