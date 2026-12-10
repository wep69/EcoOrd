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

