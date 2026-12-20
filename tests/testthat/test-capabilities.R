test_that("capability registry covers registered table classes without loading optional engines", {
  d <- EO_capabilities()
  registered <- getNamespaceInfo(asNamespace("EcoOrd"), "S3methods")
  cls <- registered[registered[, 1L] == "EO_table", 2L]
  expect_setequal(d$class, setdiff(cls, "default"))
  expect_false(anyDuplicated(d$class) > 0L)
  expect_true(all(d$validation == "candidate; runtime and scientific gates pending"))
  expect_true(all(d$report[d$class %in% c("EO_permdisp", "EO_permanova_diagnostic")] == "auxiliary"))
  expect_true(all(d$bootstrap[d$class %in% c("EO_prc", "EO_gllvm", "EO_rlq")] == "no"))
  expect_identical(d$inference[d$class == "EO_mvabund"], "optional PIT-trap")
  expect_true(all(nzchar(d$engine_versions)))
})
