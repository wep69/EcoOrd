### Name: EO_report_bundle
### Title: Self-contained HTML report bundle for an ordination
### Aliases: EO_report_bundle

### ** Examples

# Ecological example: PCoA of the dune meadow vegetation, with a
# small bootstrap (B = 19) so the example stays fast
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  f <- EO_report_bundle(eo, bootstrap = bt,
                        group = dune.env$Management,
                        file = file.path(tempdir(), "eo-report-pcoa.html"),
                        overwrite = TRUE)
  file.exists(f)
}

# Agronomic example: RDA of the soil microbiota (DBC), with the
# permutation test and the environmental fit included
x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
env_soil <- data.frame(
  System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
  Block = factor(rep(1:4, 3))
)
eo_rda <- EO_rda(x_soil, ~ System + Block, data = env_soil)
tst <- EO_test("permanova", x = x_soil,
               grouping = env_soil$System, permutations = 99, seed = 1)
f <- EO_report_bundle(eo_rda, test = tst, bootstrap = FALSE,
                      file = file.path(tempdir(), "eo-report-rda.html"),
                      overwrite = TRUE)
file.exists(f)

# Diagnostic example: DCA of the community simulated along a known
# gradient, without bootstrap, showing the overwrite protection
sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
eo_dca <- EO_dca(sim$x)
f <- EO_report_bundle(eo_dca, bootstrap = FALSE,
                      file = file.path(tempdir(), "eo-report-dca.html"),
                      overwrite = TRUE)
try(EO_report_bundle(eo_dca, bootstrap = FALSE, file = f))




