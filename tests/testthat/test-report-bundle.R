test_that("EO_report_bundle writes a self-contained HTML with tables and figures", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  f <- file.path(tempdir(), "eo-report-test-pcoa.html")
  if (file.exists(f)) unlink(f)
  out <- EO_report_bundle(eo, bootstrap = bt, group = dune.env$Management,
                          file = f)
  expect_s3_class(out, "EO_report_bundle")
  expect_identical(normalizePath(paste0(out), winslash = "/"), normalizePath(f, winslash = "/"))
  expect_true(file.exists(f))
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  ## Size and required sections.
  expect_true(file.info(f)$size > 10000)
  for (sec in c("Metadata", "Method, dissimilarity and corrections",
                "Consolidated table", "Figures", "Bootstrap uncertainty",
                "Permutation tests", "Raw data", "Computational failures",
                "Reproducibility")) {
    expect_true(grepl(sec, html, fixed = TRUE), info = sec)
  }
  ## Two embedded PNG figures (ordination + scree), no external references.
  expect_true(length(gregexpr("data:image/png;base64,", html, fixed = TRUE)[[1L]]) >= 2L)
  expect_false(grepl("src=\"http", html, fixed = TRUE))
  expect_false(grepl("href=\"http", html, fixed = TRUE))
  ## Numbers agree with EO_table(): first eigenvalue of the dune PCoA.
  tab <- EO_table(eo)
  expect_true(grepl(formatC(tab$eigenvalue[1L], format = "g", digits = 4L),
                    html, fixed = TRUE))
  expect_true(grepl("29.54", html, fixed = TRUE))
  ## Bootstrap metadata recorded.
  expect_identical(attr(out, "B.used"), bt$B.used)
  expect_true(grepl("B used: 19", html, fixed = TRUE))
  expect_true(grepl(as.character(utils::packageVersion("EcoOrd")),
                    html, fixed = TRUE))
  expect_identical(attr(out, "package.version"),
                   as.character(utils::packageVersion("EcoOrd")))
})

test_that("raw data are excluded by default and embedded only with opt-in", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  marker <- data.frame(site = "MARKER_RAW_12345", value = 987654)
  f1 <- file.path(tempdir(), "eo-report-test-noraw.html")
  if (file.exists(f1)) unlink(f1)
  EO_report_bundle(eo, bootstrap = FALSE, file = f1, overwrite = TRUE)
  html1 <- paste(readLines(f1, warn = FALSE), collapse = "\n")
  expect_false(grepl("MARKER_RAW_12345", html1, fixed = TRUE))
  expect_true(grepl("Raw data are not included", html1, fixed = TRUE))
  ## Opt-in embeds the marker and records the dimensions.
  f2 <- file.path(tempdir(), "eo-report-test-raw.html")
  if (file.exists(f2)) unlink(f2)
  EO_report_bundle(eo, bootstrap = FALSE, file = f2, overwrite = TRUE,
                   include.raw = TRUE, raw.data = marker)
  html2 <- paste(readLines(f2, warn = FALSE), collapse = "\n")
  expect_true(grepl("MARKER_RAW_12345", html2, fixed = TRUE))
  expect_true(grepl("1 rows x 2 columns", html2, fixed = TRUE))
  ## Opt-in without raw.data is an error.
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE,
                     file = file.path(tempdir(), "eo-report-test-rawerr.html"),
                     include.raw = TRUE),
    "raw.data"
  )
})

test_that("overwrite protection works", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  f <- file.path(tempdir(), "eo-report-test-overwrite.html")
  if (file.exists(f)) unlink(f)
  EO_report_bundle(eo, bootstrap = FALSE, file = f)
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE, file = f),
    "already exists"
  )
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE, file = f, overwrite = FALSE),
    "overwrite = TRUE"
  )
  expect_no_error(EO_report_bundle(eo, bootstrap = FALSE, file = f,
                                   overwrite = TRUE))
})

test_that("invalid inputs are refused with informative errors", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  expect_error(EO_report_bundle(list(a = 1)), "EO_pcoa")
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE, B = 0,
                     file = file.path(tempdir(), "eo-report-test-b.html")),
    "`B` must be a positive integer"
  )
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE, level = 1.5,
                     file = file.path(tempdir(), "eo-report-test-l.html")),
    "`level` must be between 0 and 1"
  )
  expect_error(
    EO_report_bundle(eo, bootstrap = FALSE,
                     file = file.path(tempdir(), "no-such-dir", "x.html")),
    "does not exist"
  )
  expect_error(
    EO_report_bundle(eo, test = list(a = 1), bootstrap = FALSE,
                     file = file.path(tempdir(), "eo-report-test-t.html")),
    "EO_test"
  )
})

test_that("fixed seed reproduces the bootstrap numbers and RNG state is preserved", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  set.seed(42)
  seed_before <- get(".Random.seed", envir = .GlobalEnv)
  f1 <- file.path(tempdir(), "eo-report-test-seed1.html")
  f2 <- file.path(tempdir(), "eo-report-test-seed2.html")
  if (file.exists(f1)) unlink(f1)
  if (file.exists(f2)) unlink(f2)
  EO_report_bundle(eo, B = 19, seed = 7, file = f1, overwrite = TRUE)
  EO_report_bundle(eo, B = 19, seed = 7, file = f2, overwrite = TRUE)
  expect_identical(get(".Random.seed", envir = .GlobalEnv), seed_before)
  grab_ci <- function(f) {
    html <- paste(readLines(f, warn = FALSE), collapse = "\n")
    m <- regmatches(html, regexec("Bootstrap intervals for the eigenvalues</caption>(.*?)</table>",
                                  html))[[1L]]
    if (length(m) < 2L) "" else m[2L]
  }
  expect_true(nzchar(grab_ci(f1)))
  expect_identical(grab_ci(f1), grab_ci(f2))
})

test_that("supplied EO_bootstrap is reused and bootstrap = FALSE skips it", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  f <- file.path(tempdir(), "eo-report-test-reuse.html")
  if (file.exists(f)) unlink(f)
  out <- EO_report_bundle(eo, bootstrap = bt, file = f, overwrite = TRUE)
  expect_identical(attr(out, "B.used"), 19L)
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("B used: 19", html, fixed = TRUE))
  f2 <- file.path(tempdir(), "eo-report-test-noboot.html")
  if (file.exists(f2)) unlink(f2)
  out2 <- EO_report_bundle(eo, bootstrap = FALSE, file = f2, overwrite = TRUE)
  expect_true(is.na(attr(out2, "B.used")))
  html2 <- paste(readLines(f2, warn = FALSE), collapse = "\n")
  expect_true(grepl("Bootstrap skipped", html2, fixed = TRUE))
})

test_that("EO_test, EO_envfit and EO_preflight sections are included", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  tst <- EO_test("permanova", x = dune, grouping = dune.env$Management,
                 permutations = 99, seed = 1)
  ef <- EO_envfit(eo, env = dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  pf <- EO_preflight(dune)
  f <- file.path(tempdir(), "eo-report-test-sections.html")
  if (file.exists(f)) unlink(f)
  EO_report_bundle(eo, test = tst, envfit = ef, preflight = pf,
                   bootstrap = FALSE, file = f, overwrite = TRUE)
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("permanova", html, fixed = TRUE))
  expect_true(grepl("Monte Carlo SE", html, fixed = TRUE))
  expect_true(grepl("Environmental fit", html, fixed = TRUE))
  expect_true(grepl("Pre-flight diagnostic", html, fixed = TRUE))
  expect_true(grepl("DCA axis 1 length", html, fixed = TRUE))
})

test_that("NMDS report works and the missing scree is recorded, not fatal", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  f <- file.path(tempdir(), "eo-report-test-nmds.html")
  if (file.exists(f)) unlink(f)
  out <- EO_report_bundle(eo, bootstrap = FALSE, file = f, overwrite = TRUE)
  expect_true(file.exists(f))
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("Stress = 0.1183", html, fixed = TRUE))
  expect_true(grepl("Scree plot not available", html, fixed = TRUE))
  expect_true(length(attr(out, "failures")) >= 1L)
  expect_true(any(grepl("EO_scree", attr(out, "failures"), fixed = TRUE)))
})

test_that("CAP report works without bootstrap support", {
  skip_if_not_installed("vegan")
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management, distance = "bray",
               permutations = 99, seed = 1)
  f <- file.path(tempdir(), "eo-report-test-cap.html")
  if (file.exists(f)) unlink(f)
  out <- EO_report_bundle(eo, bootstrap = NULL, file = f, overwrite = TRUE)
  expect_true(file.exists(f))
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("No bootstrap support", html, fixed = TRUE))
  expect_true(is.na(attr(out, "B.used")))
})

test_that("internal base64 encoder and HTML escape are correct", {
  expect_identical(EcoOrd:::eo_report_b64(charToRaw("Man")), "TWFu")
  expect_identical(EcoOrd:::eo_report_b64(charToRaw("Ma")), "TWE=")
  expect_identical(EcoOrd:::eo_report_b64(charToRaw("M")), "TQ==")
  expect_identical(EcoOrd:::eo_report_b64(raw(0)), "")
  expect_identical(EcoOrd:::eo_report_escape("<a & \"b\">"),
                   "&lt;a &amp; &quot;b&quot;&gt;")
})
