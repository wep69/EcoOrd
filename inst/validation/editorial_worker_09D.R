# Prospective publication fixture. No scientific inference is made from artificial values.
args <- commandArgs(TRUE)
stopifnot(length(args)==3L, args[3] %in% c("smoke","full"))
library(EcoOrd)
stopifnot(as.character(utils::packageVersion("EcoOrd")) == args[2])
out <- args[1]; stopifnot(!file.exists(out), dir.create(out, recursive=TRUE))
full <- args[3]=="full"
formats <- c("html","latex","csv",if(full) c("docx","xlsx"))
if(full) stopifnot(all(vapply(c("officer","flextable","openxlsx"),requireNamespace,logical(1),quietly=TRUE)))
data(dune, package="vegan")
fit <- EO_pcoa(dune, distance="bray", correction="lingoes")
fixture <- data.frame(id=c("001","Ação & B","003"), p_raw=c(1e-9,.045,NA_real_),
                      r2=c(.2,-.01,.125), lower=c(.1,-.1,0), upper=c(.4,.05,.25))
for(lang in c("en","pt")) {
  d <- file.path(out,lang); stopifnot(dir.create(d))
  mark <- if(lang=="pt") "," else "."
  title <- if(lang=="pt") "Exemplo artificial" else "Artificial example"
  note <- if(lang=="pt") "Valores artificiais; sem inferência." else "Artificial values; no inference."
  t <- EO_publication_table(fixture,lang=lang,digits=3,title=title,notes=note)
  model <- EO_publication_table(fit,lang=lang,digits=3)
  tabs <- list(t,model); before <- serialize(tabs,NULL)
  stopifnot(identical(t$data,fixture), identical(model$data,EO_table(fit)))
  dest <- file.path(d,"tables")
  EO_export_collection(tabs,dest,formats=formats,lang=lang,
                       csv_options=list(locale=if(lang=="pt") "br" else "international"))
  p <- EO_ordination_2d(fit,lang=lang,decimal_mark=mark)
  # A separate mathematical formatting fixture, not a statistic of this fitted ordination.
  math <- ggplot2::ggplot(fixture,ggplot2::aes(x=lower,y=upper)) +
    ggplot2::geom_point() + EO_plot_theme() +
    ggplot2::labs(x="Lower",y="Upper",title=title,subtitle=EO_plot_math("r2",.2,mark),alt=note)
  for (nm in c("ordination","math")) {
    z <- if(nm=="ordination") p else math
    for(ext in c("png","pdf")) {
      # Unique stems preserve each format's sidecar.
      EO_save_plot(z,file.path(d,paste0(nm,"-",ext,".",ext)),width=4,height=3,dpi=300)
    }
  }
  report <- EO_report_bundle(fit,bootstrap=FALSE,publication_tables=tabs,
                     file=file.path(d,"report.html"),lang=lang,max_rows=2,figure_sections=list(Ordination=p))
  stopifnot(attr(report,"n.publication.tables")==2L,identical(serialize(tabs,NULL),before))
  saveRDS(list(fit=fit,tables=tabs,fixture=fixture),file.path(d,"objects.rds"))
}
writeLines(c(paste("EcoOrd",args[2]),paste("Profile",args[3]),capture.output(sessionInfo())),file.path(out,"session.txt"),useBytes=TRUE)
