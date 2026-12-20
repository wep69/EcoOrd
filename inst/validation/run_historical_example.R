args <- commandArgs(TRUE)
library(EcoOrd)
cat("Historical example source, candidate version:", as.character(utils::packageVersion("EcoOrd")), "\n")
source(args[1], echo=TRUE, print.eval=TRUE)
