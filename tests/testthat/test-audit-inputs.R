test_that("shared validators reject non-finite input", {
  x <- matrix(1:6, nrow = 3)
  x[1, 1] <- Inf
  expect_error(EcoOrd:::eo_validate_community(x), "non-finite")
  d <- stats::dist(matrix(1:6, nrow = 3))
  d[1] <- Inf
  expect_error(EcoOrd:::eo_as_dist(d), "non-finite")
  d <- matrix(c(0, Inf, 1, Inf, 0, 2, 1, 2, 0), 3, 3)
  expect_error(EcoOrd:::eo_as_dist(d), "non-finite")
})

test_that("permutation count is a positive integer, not rounded", {
  for (n in list(1.9, Inf, NA_real_, 0, -1, "9", c(1, 2), 2^31)) {
    expect_error(EcoOrd:::eo_validate_permutations(n), "positive integer")
  }
  expect_identical(EcoOrd:::eo_validate_permutations(99), 99L)
})
