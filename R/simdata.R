## Internal simulated data for the examples ------------------------------
## All three helpers are deterministic: every example that uses them sets
## its own fixed seed (recorded in the example code) and the truth of the
## simulation (design and species optima) is documented here. No real
## data are invented: these are simulation designs, not observations.

#' Simulated weed community under three management systems (DIC)
#'
#' Completely randomised design: 3 management systems x 4 replicates =
#' 12 sites, 10 weed species. Mean abundances differ by management:
#' species W01-W03 are favoured by conventional tillage, W04-W06 by
#' no-tillage, W07-W08 by the organic system, and W09-W10 are
#' generalists present everywhere. Counts are Poisson draws.
#'
#' @param seed Seed for the random number generator.
#' @return A 12 x 10 matrix of counts (sites x species) with row names
#'   coding management and replicate.
#' @keywords internal
#' @noRd
eo_sim_weed_dic <- function(seed = 20261209) {
  set.seed(seed)
  management <- rep(c("Convencional", "Plantio_direto", "Organico"), each = 4L)
  sp <- paste0("W", sprintf("%02d", 1:10))
  mu <- matrix(1.5, nrow = 12L, ncol = 10L,
               dimnames = list(paste0(management, "_R", rep(1:4, 3L)), sp))
  mu[management == "Convencional", 1:3] <- 9
  mu[management == "Plantio_direto", 4:6] <- 9
  mu[management == "Organico", 7:8] <- 9
  mu[, 9:10] <- 5
  x <- matrix(stats::rpois(length(mu), lambda = as.vector(mu)),
              nrow = 12L, ncol = 10L, dimnames = dimnames(mu))
  x
}

#' Simulated soil microbiota under three cropping systems (DBC)
#'
#' Randomised complete block design: 3 cropping systems x 4 blocks =
#' 12 sites, 12 microbial taxa. Mean abundances differ by system
#' (taxa M01-M04 favoured by the soybean-maize rotation, M05-M08 by
#' pasture, M09-M10 by native forest, M11-M12 generalists) with a
#' multiplicative block effect (blocks differ in overall fertility).
#' Counts are Poisson draws.
#'
#' @param seed Seed for the random number generator.
#' @return A 12 x 12 matrix of counts (sites x taxa) with row names
#'   coding system and block.
#' @keywords internal
#' @noRd
eo_sim_soil_dbc <- function(seed = 20261210) {
  set.seed(seed)
  system <- rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4L)
  block <- rep(1:4, 3L)
  tx <- paste0("M", sprintf("%02d", 1:12))
  mu <- matrix(2, nrow = 12L, ncol = 12L,
               dimnames = list(paste0(system, "_B", block), tx))
  mu[system == "Soja_milho", 1:4] <- 10
  mu[system == "Pastagem", 5:8] <- 10
  mu[system == "Mata_nativa", 9:10] <- 10
  mu[, 11:12] <- 6
  mu <- mu * rep(c(1.3, 1.0, 0.8, 0.6), 3L)
  x <- matrix(stats::rpois(length(mu), lambda = as.vector(mu)),
              nrow = 12L, ncol = 12L, dimnames = dimnames(mu))
  x
}

#' Simulated community along a known gradient
#'
#' Sites are placed along a gradient (default 0 to 10) and each species
#' has a known Gaussian response curve with a known optimum and a
#' common tolerance: abundance peaks at the optimum and declines with
#' distance from it. Counts are Poisson draws around the expected
#' abundance. The truth (gradient positions and species optima) is
#' returned together with the matrix, so examples and tests can check
#' whether an ordination axis recovers the gradient.
#'
#' @param seed Seed for the random number generator.
#' @param n_sites Number of sites.
#' @param n_species Number of species.
#' @param gradient_range Range of the gradient.
#' @param tolerance Common tolerance (standard deviation) of the Gaussian
#'   response curves.
#' @param peak Peak expected abundance at the optimum.
#' @return A list with `x` (sites x species count matrix), `gradient`
#'   (gradient position of each site) and `optima` (optimum of each
#'   species).
#' @keywords internal
#' @noRd
eo_sim_gradient <- function(seed = 20261211, n_sites = 25L, n_species = 12L,
                            gradient_range = c(0, 10), tolerance = 1.5,
                            peak = 25) {
  set.seed(seed)
  gradient <- seq(gradient_range[1L], gradient_range[2L], length.out = n_sites)
  optima <- seq(gradient_range[1L] + 0.5, gradient_range[2L] - 0.5,
                length.out = n_species)
  mu <- outer(gradient, optima, function(g, o) {
    peak * exp(-((g - o)^2) / (2 * tolerance^2))
  })
  x <- matrix(stats::rpois(length(mu), lambda = as.vector(mu)),
              nrow = n_sites, ncol = n_species,
              dimnames = list(paste0("Site", seq_len(n_sites)),
                              paste0("Sp", sprintf("%02d", seq_len(n_species)))))
  list(x = x, gradient = gradient, optima = optima)
}

#' Simulated community under a 2 x 2 factorial design (known truth)
#'
#' Two crossed factors, irrigation (Irrigated/Dry) and fertilisation
#' (Fertilised/Unfertilised), each with 6 replicates = 24 sites, 12
#' species. The truth is documented: species S01-S03 respond to
#' irrigation, S04-S06 to fertilisation, S07-S09 only to the
#' Irrigated x Fertilised combination (interaction), and S10-S12 are
#' generalists. The returned environment data frame also carries two
#' pure-noise variables (`N1`, `N2`, standard normal draws) that no
#' species responds to, so a variable-selection method should select
#' the two factors (and, for the interaction, the combined grouping)
#' and ignore the noise.
#'
#' @param seed Seed for the random number generator.
#' @return A list with `x` (24 x 12 count matrix), `env` (data frame
#'   with `Irrigation`, `Fertiliser`, `group` (the four combinations)
#'   and the noise variables `N1`, `N2`) and `truth` (character
#'   description of the simulated effects).
#' @keywords internal
#' @noRd
eo_sim_factorial <- function(seed = 20261212) {
  set.seed(seed)
  irrigation <- rep(c("Irrigated", "Dry"), each = 12L)
  fertiliser <- rep(rep(c("Fertilised", "Unfertilised"), each = 6L), 2L)
  sp <- paste0("S", sprintf("%02d", 1:12))
  mu <- matrix(1.5, nrow = 24L, ncol = 12L,
               dimnames = list(paste0(irrigation, "_", fertiliser, "_R",
                                      rep(1:6, 4L)), sp))
  mu[irrigation == "Irrigated", 1:3] <- 9
  mu[fertiliser == "Fertilised", 4:6] <- 9
  mu[irrigation == "Irrigated" & fertiliser == "Fertilised", 7:9] <- 9
  mu[, 10:12] <- 5
  x <- matrix(stats::rpois(length(mu), lambda = as.vector(mu)),
              nrow = 24L, ncol = 12L, dimnames = dimnames(mu))
  env <- data.frame(
    Irrigation = factor(irrigation, levels = c("Dry", "Irrigated")),
    Fertiliser = factor(fertiliser, levels = c("Unfertilised", "Fertilised")),
    group = factor(paste(irrigation, fertiliser, sep = "_")),
    N1 = stats::rnorm(24L),
    N2 = stats::rnorm(24L)
  )
  rownames(env) <- rownames(x)
  list(
    x = x, env = env,
    truth = paste(
      "S01-S03 respond to Irrigation; S04-S06 to Fertiliser;",
      "S07-S09 to the Irrigated x Fertilised interaction;",
      "S10-S12 generalists; N1 and N2 are pure noise.")
  )
}

#' Simulated community with known nonlinear responses
#'
#' Twenty-eight sites with two numeric environmental variables
#' (`x1` in [0, 3], `x2` in [0, 2]) and eight species whose mean
#' abundances are known nonlinear functions of them: Sp01 sinusoidal
#' in `x1`, Sp02 quadratic in `x1`, Sp03 logarithmic in `x1`, Sp04
#' Gaussian with an optimum at `x1 = 1.5`, Sp05 square-root in `x1`,
#' Sp06 linear in `x2`, Sp07 an `x1 * x2` interaction, and Sp08 a
#' generalist. Counts are Poisson draws. The truth (the response
#' form of each species) is returned together with the matrix, so
#' examples and tests can check whether the nonlinear CCA recovers
#' the nonlinear structure and beats the linear CCA on it.
#'
#' @param seed Seed for the random number generator.
#' @return A list with `x` (28 x 8 count matrix), `env` (data frame
#'   with `x1` and `x2`) and `truth` (data frame with `species` and
#'   `form`).
#' @keywords internal
#' @noRd
eo_sim_nonlinear <- function(seed = 20261210) {
  set.seed(seed)
  n <- 28L
  x1 <- sort(stats::runif(n, 0, 3))
  x2 <- stats::runif(n, 0, 2)
  sp <- paste0("Sp", sprintf("%02d", 1:8))
  mu <- matrix(NA_real_, nrow = n, ncol = 8L,
               dimnames = list(paste0("Site", seq_len(n)), sp))
  mu[, 1L] <- 1 + 20 * sin(x1)
  mu[, 2L] <- 1 + 14 * x1^2 / 9
  mu[, 3L] <- 1 + 14 * log(x1 + 1) / log(4)
  mu[, 4L] <- 25 * exp(-((x1 - 1.5)^2) / (2 * 0.6^2)) + 1
  mu[, 5L] <- 1 + 16 * sqrt(x1 + 1) / 2
  mu[, 6L] <- 1 + 12 * x2
  mu[, 7L] <- 1 + 18 * x1 * x2 / 6
  mu[, 8L] <- 6
  x <- matrix(stats::rpois(length(mu), lambda = as.vector(mu)),
              nrow = n, ncol = 8L, dimnames = dimnames(mu))
  env <- data.frame(x1 = x1, x2 = x2)
  rownames(env) <- rownames(x)
  truth <- data.frame(
    species = sp,
    form = c("sin(x1)", "x1^2", "log(x1+1)", "Gaussian optimum at x1 = 1.5",
             "sqrt(x1+1)", "linear in x2", "x1 * x2 interaction",
             "generalist (constant)"),
    stringsAsFactors = FALSE)
  list(x = x, env = env, truth = truth)
}

#' Simulated community for variation partitioning (known truth)
#'
#' Thirty sites along a gradient (0 to 10) with 12 species with known
#' Gaussian optima on the gradient, as in `eo_sim_gradient()`. The
#' environment carries the gradient itself (`gradient`, continuous)
#' and a three-level factor (`Zone`) defined by gradient terciles with
#' a few sites shuffled to a neighbouring zone, so `Zone` shares most
#' of its explanatory power with the gradient but is not identical to
#' it. The truth is therefore: the shared fraction dominates, and
#' both pure fractions are modest (each table alone explains little
#' once the other is conditioned on).
#'
#' @param seed Seed for the random number generator.
#' @return A list with `x` (30 x 12 count matrix), `env` (data frame
#'   with `gradient` and `Zone`), `gradient` and `optima`.
#' @keywords internal
#' @noRd
eo_sim_varpart <- function(seed = 20261213) {
  set.seed(seed)
  base <- eo_sim_gradient(seed = seed, n_sites = 30L, n_species = 12L)
  zone <- cut(base$gradient, breaks = c(-0.1, 10 / 3, 20 / 3, 10.1),
              labels = c("Low", "Mid", "High"))
  ## Shuffle a few sites to a neighbouring zone so Zone is not a
  ## deterministic function of the gradient.
  shuffle <- sample.int(30L, 4L)
  lv <- levels(zone)
  zone[shuffle] <- factor(
    lv[pmin(3L, pmax(1L, as.integer(zone[shuffle]) +
                       sample(c(-1L, 1L), 4L, replace = TRUE)))],
    levels = lv)
  env <- data.frame(gradient = base$gradient, Zone = zone)
  rownames(env) <- rownames(base$x)
  list(x = base$x, env = env, gradient = base$gradient,
       optima = base$optima)
}
