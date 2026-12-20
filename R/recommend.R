#' Conditional method guidance without fitting
#'
#' @param x Numeric sites by variables matrix or data frame.
#' @param goal Scientific question; see Details.
#' @param data_type Declared measurement type. Auto describes numerical patterns,
#'   not the measurement process; declare traits explicitly.
#' @param environment Optional site by predictor data frame or matrix.
#' @param grouping Optional group label per site.
#' @param design Optional result of EO_design_audit in the same site order.
#' @param gradient_length Optional first DCA gradient length in SD units, from
#'   a suitable detrended and rescaled solution. Never estimated here.
#' @param traits Optional species by trait table, with matching row names.
#' @param equal_effort Logical or NA (unknown); declaration, not a test.
#' @param lang Language of guidance.
#' @return List of observed data profile, candidate methods, distance options,
#'   design guidance, cautions and next actions. No fit, selection or changes.
#' @details The goal can be explore, environment, groups, discrimination,
#'   temporal, spatial, traits, indicator, decomposition, latent or community.
#'   Candidate status is conditional or blocked, not a certification. A short
#'   DCA gradient is not proof of a linear response. The function does not
#'   calculate distances, transform data, load optional engines or use RNG.
#' @examples
#' data(dune, package = "vegan")
#' EO_recommend(dune, goal = "explore", lang = "pt")$methods
#' @export
EO_recommend <- function(x, goal = c("explore", "environment", "groups",
    "discrimination", "temporal", "spatial", "traits", "indicator",
    "decomposition", "latent", "community"),
    data_type = c("auto", "count", "binary", "abundance", "traits"),
    environment = NULL, grouping = NULL, design = NULL,
    gradient_length = NULL, traits = NULL, equal_effort = NA,
    lang = c("en", "pt")) {
  goal <- match.arg(goal); data_type <- match.arg(data_type); lang <- match.arg(lang)
  tr <- function(en, pt) if (lang == "pt") pt else en
  if (is.data.frame(x)) x <- as.matrix(x)
  if (!is.matrix(x) || !is.numeric(x) || nrow(x) < 3L || ncol(x) < 2L || any(!is.finite(x)))
    stop("x must be a finite numeric matrix with at least 3 rows and 2 columns.", call. = FALSE)
  n <- nrow(x); p <- ncol(x)
  eo_validate_ids(rownames(x), "site IDs", n); eo_validate_ids(colnames(x), "variable IDs", p)
  if (!is.logical(equal_effort) || length(equal_effort) != 1L) stop("Invalid equal_effort.", call. = FALSE)
  if (!is.null(gradient_length) && (!is.numeric(gradient_length) || length(gradient_length) != 1L ||
       !is.finite(gradient_length) || gradient_length < 0)) stop("Invalid gradient_length.", call. = FALSE)
  binary <- all(x %in% c(0, 1)); nonnegative <- all(x >= 0)
  integer <- nonnegative && all(x == floor(x))
  inferred <- if (!nonnegative) "traits" else if (binary) "binary" else if (integer) "count" else "abundance"
  type <- if (data_type == "auto") inferred else data_type
  if ((type == "count" && !integer) || (type == "binary" && !binary) || (type == "abundance" && !nonnegative))
    stop("Declared data_type conflicts with observed values.", call. = FALSE)
  comm <- type != "traits"
  empty_sites <- if (comm) sum(rowSums(x) == 0) else NA_integer_
  empty_species <- if (comm) sum(colSums(x) == 0) else NA_integer_
  constant <- sum(vapply(seq_len(p), function(j) all(x[, j] == x[1L,j]), logical(1)))
  identical_sites <- all(vapply(seq_len(p), function(j) all(x[,j] == x[1L,j]), logical(1)))
  caution <- tr("Guidance only; no transformations, corrections, selections or fits have been applied.",
                "Somente orienta\u00e7\u00e3o; nenhuma transforma\u00e7\u00e3o, corre\u00e7\u00e3o, sele\u00e7\u00e3o ou ajuste foi aplicado.")
  if (data_type == "auto") caution <- c(caution, tr("Numeric patterns do not identify the measurement process; confirm the data type.", "Padr\u00f5es num\u00e9ricos n\u00e3o identificam o processo de mensura\u00e7\u00e3o; confirme o tipo de dado."))
  if (comm && (empty_sites + empty_species > 0)) caution <- c(caution, tr("Empty rows or columns require an explicit ecological decision; nothing was removed.", "Linhas ou colunas vazias exigem decis\u00e3o ecol\u00f3gica expl\u00edcita; nada foi removido."))
  if (constant > 0) caution <- c(caution, tr("Constant variables may impair some methods; inspect them before fitting.", "Vari\u00e1veis constantes podem comprometer alguns m\u00e9todos; examine-as antes do ajuste."))
  if (identical_sites) caution <- c(caution, tr("All sites have identical profiles; there is no observed between-site structure.", "Todos os s\u00edtios t\u00eam perfis id\u00eanticos; n\u00e3o h\u00e1 estrutura observada entre s\u00edtios."))
  if (!is.null(environment)) {
    if (!(is.data.frame(environment) || is.matrix(environment)) || nrow(environment) != n || ncol(environment) < 1L || anyNA(environment)) stop("Invalid environment table.", call. = FALSE)
    eo_check_site_order(rownames(x), rownames(environment), n, "environment")
    env <- as.data.frame(environment)
    if (any(vapply(env, function(v) !(is.numeric(v) || is.factor(v) || is.character(v) || is.logical(v)) || (is.numeric(v) && any(!is.finite(v))), logical(1)))) stop("Invalid environmental predictors.", call. = FALSE)
  }
  g <- if (is.null(grouping)) NULL else eo_validate_site_factor(grouping, n, rownames(x), "grouping", 2L)
  if (!is.null(traits)) {
    if (!(is.matrix(traits) || is.data.frame(traits)) || nrow(traits) != p || ncol(traits) < 1L || anyNA(traits)) stop("Invalid trait table.", call. = FALSE)
    if (is.null(colnames(x)) || is.null(rownames(traits)) || !identical(colnames(x), rownames(traits))) stop("Trait row IDs must match species column IDs in order.", call. = FALSE)
    eo_validate_ids(rownames(traits), "trait species IDs", p)
  }
  design_status <- "unknown"
  if (!is.null(design)) {
    if (!is.list(design) || !is.data.frame(design$identity) || !all(c("site_id", "unit_id", "block") %in% names(design$identity)) || nrow(design$identity) != n ||
        length(design$design) != 1L || !design$design %in% c("independent", "blocked", "clustered", "repeated", "spatial")) stop("Use a matching EO_design_audit result.", call. = FALSE)
    if (is.null(rownames(x)) || !identical(as.character(design$identity$site_id), rownames(x))) stop("Design site IDs must match x row names in order.", call. = FALSE)
    eo_validate_ids(design$identity$site_id, "design site IDs", n)
    if (anyNA(design$identity$unit_id) || any(!nzchar(as.character(design$identity$unit_id)))) stop("Invalid design unit IDs.", call. = FALSE)
    design_status <- if (design$design == "independent" && anyDuplicated(design$identity$unit_id) == 0L && all(is.na(design$identity$block)) && is.null(design$time) && is.null(design$coordinates)) "independent_declared" else "dependent_or_restricted"
  }
  if (design_status != "independent_declared") caution <- c(caution, tr("Do not assume unrestricted row permutations or row bootstrap; establish independent units and the hypothesis-specific scheme.", "N\u00e3o presuma permuta\u00e7\u00e3o ou bootstrap irrestrito de linhas; estabele\u00e7a unidades independentes e o esquema espec\u00edfico da hip\u00f3tese."))
  grad <- if (is.null(gradient_length)) "unknown" else if (gradient_length < 3) "short" else if (gradient_length < 4) "intermediate" else "long"
  if (comm && grad != "unknown") {
    caution <- c(caution, tr("DCA length thresholds are heuristic; response shape and distance geometry still require scientific justification.", "Os limiares da DCA s\u00e3o heur\u00edsticos; a forma da resposta e a geometria da dist\u00e2ncia ainda exigem justificativa cient\u00edfica."))
    caution <- c(caution, switch(grad,
      short = tr("Short gradient: consider linear responses on a justified transformed scale; assess alternatives.", "Gradiente curto: considere respostas lineares em escala transformada justificada; avalie alternativas."),
      intermediate = tr("Intermediate gradient: compare linear and unimodal descriptions.", "Gradiente intermedi\u00e1rio: compare descri\u00e7\u00f5es lineares e unimodais."),
      long = tr("Long gradient: consider unimodal descriptions if ecologically justified; do not exclude transformed RDA automatically.", "Gradiente longo: considere descri\u00e7\u00f5es unimodais se ecologicamente justificadas; n\u00e3o exclua RDA transformada automaticamente.")))
  }
  rare <- if (comm) sum(colMeans(x > 0) < 0.05) else NA_integer_
  if (comm && rare > 0L) caution <- c(caution, tr("Species occurring in fewer than 5% of sites may influence chi-square axes; review without silent deletion.", "Esp\u00e9cies em menos de 5% dos s\u00edtios podem influenciar eixos qui-quadrado; examine sem exclus\u00e3o silenciosa."))
  rows <- list()
  add <- function(method, engine, ready, en, pt, need_en = "", need_pt = "") {
    installed <- all(vapply(strsplit(engine, ",", fixed = TRUE)[[1L]], function(pkg) nzchar(system.file(package = pkg)), logical(1)))
    rows[[length(rows)+1L]] <<- data.frame(method = method, engine = engine,
      status = if (ready && installed) "conditional" else "blocked",
      engine_installed = installed, reason = tr(en, pt),
      requirements = paste(c(if (!ready) tr(need_en, need_pt), if (!installed) tr("Required package not installed.", "Pacote necess\u00e1rio n\u00e3o instalado.")), collapse = " "), stringsAsFactors = FALSE)
  }
  ok <- comm && empty_sites == 0L && empty_species == 0L && !identical_sites
  clean_en <- "Resolve empty or identical profiles and confirm community data."
  clean_pt <- "Resolva perfis vazios ou id\u00eanticos e confirme dados comunit\u00e1rios."
  env_ok <- ok && !is.null(environment)
  group_ok <- ok && !is.null(g)
  repeated_ok <- ok && !is.null(design) && design$design == "repeated" && !is.null(design$time) && anyDuplicated(design$identity$unit_id) > 0L && !is.null(g)
  spatial_ok <- ok && !is.null(design) && !is.null(design$coordinates) && anyDuplicated(design$identity$unit_id) == 0L && anyDuplicated(as.data.frame(design$coordinates)) == 0L
  if (repeated_ok) {
    unit <- design$identity$unit_id; tt <- design$time
    repeated_ok <- length(tt) == n && !anyNA(tt) && length(unique(tt)) >= 2L &&
      all(table(unit, tt) == 1L) && all(vapply(split(g, unit), function(z) length(unique(z)) == 1L, logical(1))) &&
      all(table(g[!duplicated(unit)]) >= 2L)
    if (!repeated_ok) caution <- c(caution, tr("PRC requires complete profiles and at least two units per treatment, with treatment constant within unit.", "PRC exige perfis completos e pelo menos duas unidades por tratamento, com tratamento constante dentro da unidade."))
  }
  model_ok <- comm && !identical_sites && constant == 0L && type %in% c("count", "binary") && isTRUE(equal_effort) && design_status == "independent_declared"
  if (!comm) {
    if (goal == "explore") add("pcaLab::pca_fit", "pcaLab", !identical_sites, "Continuous trait covariance or correlation; PCA is outside EcoOrd.", "Covari\u00e2ncia ou correla\u00e7\u00e3o de atributos cont\u00ednuos; ACP est\u00e1 fora do EcoOrd.", clean_en, clean_pt) else if (goal == "discrimination") add("canonDiscrim::cda", "canonDiscrim", !is.null(g) && !identical_sites, "Classical discrimination of quantitative traits, distinct from CAP.", "Discrimina\u00e7\u00e3o cl\u00e1ssica de atributos quantitativos, distinta de CAP.", "Supply groups and nonconstant profiles.", "Forne\u00e7a grupos e perfis n\u00e3o constantes.") else caution <- c(caution, tr("The selected goal for a trait response is outside this community-data guide; consult a design-specific multivariate model.", "O objetivo selecionado para resposta de atributos est\u00e1 fora deste guia comunit\u00e1rio; consulte um modelo multivariado espec\u00edfico do delineamento."))
  } else if (goal == "explore") {
    add("EO_pcoa", "ape,vegan", ok, "Represent a selected dissimilarity in metric coordinates; inspect negative eigenvalues.", "Representar uma dissimilaridade em coordenadas m\u00e9tricas; examine autovalores negativos.", clean_en, clean_pt)
    add("EO_nmds", "vegan", ok, "Rank-order dissimilarities; inspect stress and repeated solutions.", "Ordenar dissimilaridades por postos; examine estresse e solu\u00e7\u00f5es repetidas.", clean_en, clean_pt)
    add("EO_ca", "vegan", ok, "Chi-square profile geometry; inspect rare species and arch effects.", "Geometria qui-quadrado de perfis; examine esp\u00e9cies raras e efeito arco.", clean_en, clean_pt)
    add("EO_dca", "vegan", ok, "Detrended gradient description; assess ecological meaning.", "Descri\u00e7\u00e3o do gradiente destendenciado; avalie o significado ecol\u00f3gico.", clean_en, clean_pt)
  } else if (goal == "environment") {
    add("EO_rda", "vegan", env_ok, "Linear fit on a justified response scale, e.g. Hellinger.", "Ajuste linear em escala de resposta justificada, por exemplo Hellinger.", "Supply clean community and environmental predictors.", "Forne\u00e7a comunidade adequada e preditores ambientais.")
    add("EO_dbrda", "vegan", env_ok, "Constrained analysis of a justified dissimilarity.", "An\u00e1lise restrita de dissimilaridade justificada.", "Supply clean community and environmental predictors.", "Forne\u00e7a comunidade adequada e preditores ambientais.")
    add("EO_cca", "vegan", env_ok, "Chi-square geometry with environmental constraints; assess unimodal response rationale.", "Geometria qui-quadrado com restri\u00e7\u00f5es ambientais; avalie a justificativa de respostas unimodais.", "Supply clean community and environmental predictors.", "Forne\u00e7a comunidade adequada e preditores ambientais.")
  } else if (goal == "groups") {
    add("EO_permanova_diagnostic", "vegan,permute", group_ok && all(table(g) >= 2L), "One-factor PERMANOVA and PERMDISP test different hypotheses; neither is a pretest for the other.", "PERMANOVA de um fator e PERMDISP testam hip\u00f3teses distintas; nenhum \u00e9 preteste do outro.", "Supply groups with at least two sites each and clean profiles.", "Forne\u00e7a grupos com pelo menos dois s\u00edtios e perfis adequados.")
    add("EO_test", "vegan,permute", group_ok, "PERMANOVA for an explicit hypothesis and valid design; inspect dispersion separately.", "PERMANOVA para hip\u00f3tese expl\u00edcita e delineamento v\u00e1lido; examine dispers\u00e3o separadamente.", "Supply groups and clean profiles.", "Forne\u00e7a grupos e perfis adequados.")
  } else if (goal == "discrimination") add("EO_cap", "ape,MASS,vegan", group_ok && all(table(g) >= 2L), "Canonical principal coordinates; internal classification is not external prediction.", "Coordenadas principais can\u00f4nicas; classifica\u00e7\u00e3o interna n\u00e3o \u00e9 predi\u00e7\u00e3o externa.", "Supply groups with replication and clean profiles.", "Forne\u00e7a grupos com repeti\u00e7\u00e3o e perfis adequados.") else if (goal == "temporal") add("EO_prc", "vegan,permute", repeated_ok, "Reference-treatment trajectories; confirm complete profiles and whole-unit randomization.", "Trajet\u00f3rias em rela\u00e7\u00e3o ao controle; confirme perfis completos e casualiza\u00e7\u00e3o de unidades inteiras.", "Declare repeated units, time and treatment groups.", "Declare unidades repetidas, tempo e grupos de tratamento.") else if (goal == "spatial") {
    add("EO_dbmem", "adespatial", spatial_ok, "Spatial eigenfunctions from Cartesian coordinates; declare units.", "Autovetores espaciais de coordenadas cartesianas; declare unidades.", "Supply unique coordinates and one row per unit in design audit.", "Forne\u00e7a coordenadas \u00fanicas e uma linha por unidade na auditoria.")
    add("EO_spatial_rda", "adespatial,vegan", spatial_ok && env_ok, "Partition environmental and spatial structure; explicitly select MEMs.", "Particionar estrutura ambiental e espacial; selecione MEMs explicitamente.", "Supply coordinates and environmental predictors.", "Forne\u00e7a coordenadas e preditores ambientais.")
  } else if (goal == "traits") {
    add("EO_rlq", "ade4", env_ok && !is.null(traits), "Weighted co-inertia of environment and functional traits.", "Coin\u00e9rcia ponderada de ambiente e atributos funcionais.", "Supply aligned environment, community and trait tables.", "Forne\u00e7a tabelas alinhadas de ambiente, comunidade e atributos.")
    add("EO_fourthcorner", "ade4", env_ok && !is.null(traits), "Association tests require separate site and species exchangeability assumptions.", "Testes de associa\u00e7\u00e3o exigem hip\u00f3teses de permutabilidade de s\u00edtios e esp\u00e9cies.", "Supply aligned environment, community and trait tables.", "Forne\u00e7a tabelas alinhadas de ambiente, comunidade e atributos.")
  } else if (goal == "indicator") add("EO_indicator", "indicspecies,permute", group_ok, "Specificity and fidelity; define combinations and multiplicity family.", "Especificidade e fidelidade; defina combina\u00e7\u00f5es e fam\u00edlia de multiplicidade.", "Supply groups and clean profiles.", "Forne\u00e7a grupos e perfis adequados.") else if (goal == "decomposition") add("EO_simper", "vegan,permute", group_ok, "Descriptive Bray-Curtis contributions; not differential abundance.", "Contribui\u00e7\u00f5es descritivas de Bray-Curtis; n\u00e3o s\u00e3o abund\u00e2ncia diferencial.", "Supply groups and clean profiles.", "Forne\u00e7a grupos e perfis adequados.") else if (goal == "latent") add("EO_gllvm", "gllvm", model_ok, "Latent count or binary model; inspect fit, distribution and convergence.", "Modelo latente de contagem ou bin\u00e1rio; examine ajuste, distribui\u00e7\u00e3o e converg\u00eancia.", "Pilot requires declared independent units, equal effort and count or binary data.", "Piloto exige unidades independentes declaradas, esfor\u00e7o igual e contagem ou dados bin\u00e1rios.") else if (goal == "community") add("EO_mvabund", "mvabund", model_ok && env_ok, "Community GLM inference, not ordination; PIT-trap requires its own assumptions.", "Infer\u00eancia GLM comunit\u00e1ria, n\u00e3o ordena\u00e7\u00e3o; PIT-trap exige pressupostos pr\u00f3prios.", "Pilot requires count or binary data, predictors, independent units and equal effort.", "Piloto exige contagem ou dados bin\u00e1rios, preditores, unidades independentes e esfor\u00e7o igual.")
  methods <- if (length(rows)) do.call(rbind, rows) else data.frame(method=character(), engine=character(), status=character(), engine_installed=logical(), reason=character(), requirements=character())
  distances <- if (comm) data.frame(distance = c("bray", "jaccard", "euclidean"), transformation = c("none", "binary", "hellinger"),
    rationale = tr(c("Abundance differences; inspect negative PCoA axes.", "Occurrence question; explicit presence/absence coding.", "Relative abundance geometry; transform explicitly before Euclidean distance."), c("Diferen\u00e7as de abund\u00e2ncia; examine eixos negativos da PCoA.", "Pergunta de ocorr\u00eancia; codifica\u00e7\u00e3o presen\u00e7a/aus\u00eancia expl\u00edcita.", "Geometria de abund\u00e2ncia relativa; transforme explicitamente antes da dist\u00e2ncia euclidiana.")), stringsAsFactors=FALSE) else data.frame(distance=character(), transformation=character(), rationale=character())
  if (comm && isFALSE(equal_effort)) caution <- c(caution, tr("Unequal effort: assess sampling effort before selecting a distance or model; Hellinger is not an effort offset.", "Esfor\u00e7o desigual: avalie o esfor\u00e7o antes de escolher dist\u00e2ncia ou modelo; Hellinger n\u00e3o \u00e9 um offset de esfor\u00e7o."))
  structure(list(goal=goal, lang=lang, profile=list(n_sites=n, n_variables=p, data_type=type, declared_type=data_type,
    pct_zeros=100*mean(x==0), empty_sites=empty_sites, empty_species=empty_species, constant_variables=constant, rare_species_count=rare,
    identical_profiles=identical_sites, gradient_length=if (is.null(gradient_length)) NA_real_ else gradient_length,
    gradient_class=grad, equal_effort=equal_effort), methods=methods, distances=distances,
    design_status=design_status, inference_certified=FALSE, cautions=caution,
    next_steps=tr(c("Confirm measurement scale and scientific question.", "Audit experimental units and design; justify resampling.", "Choose a candidate and explicitly request its fit; inspect diagnostics and sensitivity."), c("Confirme escala de mensura\u00e7\u00e3o e pergunta cient\u00edfica.", "Audite unidades experimentais e delineamento; justifique reamostragem.", "Escolha um candidato e solicite explicitamente o ajuste; examine diagn\u00f3sticos e sensibilidade."))), class="EO_recommend")
}
