args <- commandArgs(TRUE)
library(EcoOrd)
expected <- read.dcf(file.path(args[1], "DESCRIPTION"))[1,"Version"]
stopifnot(as.character(utils::packageVersion("EcoOrd")) == expected)
print(sessionInfo())
caps <- EO_capabilities()
utils::write.csv(caps, paste0("method-capabilities-", args[2], ".csv"), row.names = FALSE)
registered <- getNamespaceInfo(asNamespace("EcoOrd"), "S3methods")
stopifnot(setequal(caps$class, setdiff(registered[registered[,1L] == "EO_table", 2L], "default")),
          all(caps$metric_report[caps$class %in% c("EO_ca","EO_rda","EO_pcoa")] == "explicit_supplied_results"),
          all(caps$metric_report[caps$class %in% c("EO_rlq","EO_gllvm")] == "not_implemented"))
if (args[2] == "full") stopifnot(all(caps$engines_installed))
if (args[2] == "full") {
  library(testthat)
  testthat::local_edition(3)
  res <- as.data.frame(testthat::test_dir(file.path(args[1], "tests", "testthat"), reporter="summary", stop_on_failure=FALSE))
  print(res[, intersect(c("file","test","failed","error","warning","skipped","passed"), names(res)), drop=FALSE])
  utils::write.csv(res[, setdiff(names(res), "result"), drop=FALSE], "testthat-results.csv", row.names=FALSE)
  stopifnot(nrow(res)>0, sum(res$failed)==0, !any(res$error), sum(res$warning)==0)
  cat("Skipped test blocks (review separately):", sum(res$skipped), "\n")
} else {
  data(dune, package="vegan"); data(dune.env, package="vegan")
  stopifnot(sum(caps$complementary_views != "none") == 12L)
  disp <- EO_permdisp(dune, dune.env$Management, permutations=19, seed=1)
  dp <- EO_complementary_plot(disp, lang="pt")
  stopifnot(identical(attr(dp,"eo_complementary_data")$source,disp$sites),
            length(ggplot2::ggplot_build(dp)$data)>0, nzchar(EO_plot_alt_text(dp)))
  eo <- EO_pcoa(dune, distance="bray", correction="lingoes")
  tab <- EO_table(eo)
  pub <- EO_publication_table(eo,lang="pt",digits=3)
  pc <- EO_publication_catalog("pt")
  stopifnot(!anyDuplicated(pc[c("class","view")]),all(caps$class %in% pc$class))
  stopifnot(identical(pub$data,tab),identical(names(pub$display),names(tab)),
    identical(pub$settings$decimal_mark,","),
    grepl("e-09",EO_publication_table(data.frame(p_raw=1e-9),digits=3)$display$p_raw,fixed=TRUE))
  hf <- EO_export_table(pub,tempfile(fileext=".html"))
  tf <- EO_export_table(pub,tempfile(fileext=".tex"))
  stopifnot(any(grepl("<caption>",readLines(hf,encoding="UTF-8"),fixed=TRUE)),
    any(grepl("\\endfirsthead",readLines(tf,encoding="UTF-8"),fixed=TRUE)),
    identical(pub$data,tab))
  unlink(c(hf,tf))
  collection_dir <- tempfile("eo-collection-")
  collection <- EO_export_collection(list(pub),collection_dir,formats=c("html","latex","csv"))
  stopifnot(nrow(collection$manifest)==5L,
    identical(unname(tools::md5sum(file.path(collection_dir,collection$manifest$file))),collection$manifest$md5),
    all(caps$publication_report=="explicit_prepared_table"))
  tex <- readLines(file.path(collection_dir,"table-001.tex"),encoding="UTF-8")
  stopifnot(any(grepl("\\caption*{Table 1.",tex,fixed=TRUE)))
  stale <- EO_publication_table(data.frame(p_raw=.05))
  stale$data$p_raw[1] <- .5
  stopifnot(inherits(try(EO_export_table(stale,tempfile(fileext=".html")),silent=TRUE),"try-error"))
  unlink(collection_dir,recursive=TRUE)
  if (requireNamespace("officer",quietly=TRUE) && requireNamespace("flextable",quietly=TRUE) &&
      utils::packageVersion("officer") >= "0.6.8" && utils::packageVersion("flextable") >= "0.9.8") {
    wf <- EO_export_table(pub,tempfile(fileext=".docx"),docx_options=list(orientation="landscape"))
    stopifnot("word/document.xml" %in% utils::unzip(wf,list=TRUE)$Name,identical(pub$data,tab))
    unlink(wf)
  } else cat("DOCX smoke not run: optional engines unavailable or too old\n")
  cf <- EO_export_table(pub,tempfile(fileext=".csv"),csv_options=list(locale="br"))
  cr <- utils::read.csv2(cf,check.names=FALSE,stringsAsFactors=FALSE)
  stopifnot(identical(names(cr),names(tab)),nrow(cr)==nrow(tab))
  unlink(cf)
  if (requireNamespace("openxlsx",quietly=TRUE) && utils::packageVersion("openxlsx") >= "4.2.5") {
    xf <- EO_export_table(pub,tempfile(fileext=".xlsx"))
    stopifnot(identical(openxlsx::getSheetNames(xf),c("Dados","Apresentacao","Dicionario","Metadados","Linhas","Ocorrencias")))
    unlink(xf)
  } else cat("XLSX smoke not run: optional openxlsx unavailable or too old\n")
  stopifnot(sum(caps$diagnostic_views != "none") == 7L)
  dg <- EO_diagnostic_plot(eo,"scree",max_axes=3,lang="pt")
  stopifnot(identical(attr(dg,"eo_diagnostic_data")$source,tab),
            length(ggplot2::ggplot_build(dg)$data)>0)
  ss <- EO_sensitivity_compare(eo,list(same=eo))
  stopifnot(abs(ss$summary$similarity-1)<1e-8,ss$summary$unit_norm_ss<1e-8)
  ip <- EO_interpret(eo, lang="pt")
  ie <- EO_interpret(eo, lang="en")
  stopifnot(identical(ip$metrics$value, ie$metrics$value), !identical(ip$text, ie$text))
  pos <- eo$eigenvalues > sqrt(.Machine$double.eps)
  rank <- sum(pos)
  stopifnot(abs(sum(tab$pct_inertia)-100)<1e-7, rank>0,
            isTRUE(all.equal(tab$broken_stick_pct[pos], 100*vapply(seq_len(rank), function(j) sum(1/seq.int(j, rank))/rank, numeric(1)), tolerance=1e-8)),
            isTRUE(all.equal(as.numeric(stats::dist(eo$site_scores)), sqrt(as.numeric(vegan::vegdist(dune,"bray"))^2+2*eo$correction_constant), tolerance=1e-6)))
  gp_pt <- EO_plot(eo, display="sites", decimal_mark=",")
  stopifnot(grepl("29,5%", gp_pt$labels$x,fixed=TRUE),
    is.expression(EO_plot_math("p_adjusted",.012,",")),
    identical(EO_plot_number(.125,",",percent=TRUE),"12,5%"),
    length(ggplot2::ggplot_build(gp_pt)$data)>0)
  g2 <- EO_ordination_2d(eo, group=dune.env$Management, species="supplementary",
                          centroid=TRUE, region="hull", lang="pt")
  stopifnot(nrow(attr(g2,"eo_2d_data")$sites)==nrow(dune),
            nrow(attr(g2,"eo_2d_data")$species)==ncol(dune),
            length(ggplot2::ggplot_build(g2)$data)>0)
  sp <- EO_species_projection(eo, axes=1:2, lang="pt")
  stopifnot(nrow(sp$species)==ncol(dune), nrow(sp$axis)==2*ncol(dune),
            all(sp$species$r2_selected <= sp$species$r2_full + 1e-8, na.rm=TRUE))
  mt <- EO_table(eo, "species_projection", axes=1:2)
  ranked <- EO_rank_table(mt, "correlation_squared", top_n=2, ties="first")
  stopifnot(nrow(ranked)==4L, all(is.na(ranked$cumulative_input)),
            all(ranked$rank_eligible<=2), nrow(EO_metric_dictionary("pt"))==29L)
  gp <- EO_metric_plot(mt, "correlation_squared", top_n=2, ties="first")
  stopifnot(inherits(gp,"ggplot"), identical(attr(gp,"eo_metric_data"),ranked),
            length(ggplot2::ggplot_build(gp)$data)>0, nzchar(EO_plot_alt_text(gp)))
  xb <- cbind(A=c(30:35,6:11),B=c(6:11,30:35),C=c(10,12,9,11,13,10,9,12,10,13,11,9))
  rownames(xb) <- paste0("S",seq_len(nrow(xb)))
  mb <- EO_metric_bootstrap(EO_ca(xb),"contributions","contribution_relative",1,
    EO_design_audit(rownames(xb)),B=9,min_count=2,seed=2)
  stopifnot(mb$B.used>0L,mb$B.used+mb$B.failed==9L,
    all(mb$summary$B_valid<=9L),all(mb$summary$rank_valid<=mb$summary$B_valid))
  mp <- EO_metric_bootstrap_plot(mb,top_n=3)
  stopifnot(inherits(mp,"ggplot"),length(ggplot2::ggplot_build(mp)$data)>0,
    nzchar(EO_plot_alt_text(mp)))
  nm <- EO_nmds(dune, distance="bray", k=2, nstarts=5, seed=1)
  stopifnot(is.finite(nm$stress), nm$stress>=0)
  cc <- EO_cca(dune, ~ Management + A1, data=dune.env, permutations=19, seed=1)
  orig <- EO_publication_table(cc,"fit_global",lang="pt")
  stopifnot(identical(orig$data,cc$global_test),identical(orig$source$metadata$origin,"original_fit"))
  ref <- vegan::cca(dune ~ Management + A1, data=dune.env)
  stopifnot(isTRUE(all.equal(cc$constrained_inertia/cc$total_inertia, ref$CCA$tot.chi/ref$tot.chi, tolerance=1e-8)))
  cg <- EO_constrained_2d(cc,site_scores="both",scaling=2,lang="pt")
  ca <- attr(cg,"eo_constrained_2d_data")
  stopifnot(nrow(ca$sites)==2*nrow(dune),nrow(ca$paired)==nrow(dune),
            isTRUE(all.equal(ca$inference$p,cc$global_test$p_value)),
            length(ggplot2::ggplot_build(cg)$data)>0)
  p3 <- suppressWarnings(EO_ordination_3d(eo, require_justification=FALSE))
  a3 <- attr(p3,"eo_3d_data")
  stopifnot(nrow(a3$sites)==nrow(dune), nrow(attr(p3,"eo_3d_projection_data")$sites)==3*nrow(dune),
    length(ggplot2::ggplot_build(p3)$data)>0, nzchar(EO_plot_alt_text(p3)))
  panel <- EO_plot_panel(list(Ordination=g2,Diagnostic=dg),ncol=2,lang="pt")
  stopifnot(identical(panel$plots[[1]],g2),nrow(panel$layout)==2L,
            nzchar(EO_plot_alt_text(panel)))
  panel_file <- file.path(tempdir(),"eo-smoke-panel.pdf")
  EO_save_plot(panel,panel_file,width=8,height=4)
  stopifnot(file.info(panel_file)$size>0)
  xa <- cbind(c(-1,-1,1,1),c(-1,1,-1,1))
  aa <- EO_axis_alignment(xa,xa[,2:1],reference_eigenvalues=c(3,1),replicate_eigenvalues=c(3,1))
  stopifnot(all(aa$correspondence$swapped),!any(aa$correspondence$ordered_eligible),aa$geometry$max_angle_deg<1e-5)
  bt <- EO_bootstrap(eo, context="sites", B=19, seed=1)
  stopifnot(bt$B.used>0L, bt$B.used<=19L, nrow(bt$audit)==19L,
            bt$B.used+bt$B.failed==19L)
  dbt <- EO_bootstrap(eo, B=9, axes=1, seed=1,
    design=EO_design_audit(rownames(eo$site_scores)))
  stopifnot(dbt$sampling_scheme=="iid", nrow(dbt$audit)==9L,
            dbt$B.used+dbt$B.failed==9L)
  joint <- EO_subspace_stability(bt,min_count=2,min_valid=0)
  batch <- EO_sensitivity_batch(list(Bray=eo,Jaccard=EO_pcoa(dune,distance="jaccard",correction="lingoes")))
  stopifnot(nrow(joint$draws)==19L,all(joint$frequencies$B_attempted==19L),batch$summary$status=="ok",
    length(ggplot2::ggplot_build(EO_stability_plot(joint))$data)>0)
  rec <- EO_recommend(dune, goal="explore", lang="pt")
  f <- EO_report_bundle(eo, bootstrap=bt, group=dune.env$Management, file=file.path(tempdir(),"eo-smoke-report.html"), overwrite=TRUE,
    lang="pt", recommendation=rec, supplementary=list(cc),
    metric_sections=list(list(table=mt,metric="correlation_squared",top_n=2,ties="first")),
    metric_bootstraps=list(mb),metric_bootstrap_top_n=3,
    figure_sections=list(Painel=panel),figure_audit=TRUE,stability_sections=list(Geometry=joint,Sensitivity=batch))
  html <- paste(readLines(f, warn=FALSE, encoding="UTF-8"), collapse="\n")
  stopifnot(file.exists(f), grepl("data:image/png;base64,", html, fixed=TRUE),
    grepl("Leitura científica dos resultados armazenados", html, fixed=TRUE),
    grepl("Orientação metodológica fornecida pelo usuário", html, fixed=TRUE),
    identical(attr(f,"n.interpreted"),2L),
    identical(attr(f,"n.metric.sections"),1L),identical(attr(f,"n.metric.bootstraps"),1L),
    identical(attr(f,"n.figure.sections"),1L),identical(attr(f,"n.stability.sections"),2L),
    grepl("Estabilidade conjunta das ordenações",html,fixed=TRUE),grepl("Composição dos painéis",html,fixed=TRUE),
    grepl("Linhas da exibição da métrica",html,fixed=TRUE),
    grepl("Auditoria dos sorteios",html,fixed=TRUE))
  cat("SMOKE-R-OK\n")
}
