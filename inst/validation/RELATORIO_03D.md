# EcoOrd 0.6.0.9020

## Subfase 03D

Base: EcoOrd 0.6.0.9019, ZIP 03C. A implementação é candidata e não altera os motores de cálculo. EO_test registra o argumento by. EO_interpret recupera os testes por termo da PERMANOVA da tabela nativa, excluindo as linhas Residual e Total, e apresenta o R² por hipótese sem fabricar estatística global. R² marginal não é aditivo. No diagnóstico integrado, o limiar de interpretação é recalculado a partir dos valores-P armazenados, sem refazer testes.

O campo inference contém correlações canônicas, quadrados e frações do traço CAP, perfil dimensional, matriz de confusão, acurácia por grupo e Pillai paramétrico separado. O diagnóstico da CCA não linear distingue ajuste, incremento sobre o modelo linear e contagens solicitadas, geradas, válidas e falhas. Frequências históricas permanecem fora da inferência. O erro Monte Carlo é lido dos resultados originais; não é erro de efeito. O indicador de proximidade de alfa (até um EP Monte Carlo) é uma advertência descritiva, não intervalo nem critério de seleção. Envfit mantém famílias separadas e contagens condicionais. Seleção direta mantém testes de etapas como exploratórios. ANOSIM, Mantel e Mantel parcial têm advertências específicas. O plano de permutação, quando armazenado, fornece metadados do delineamento sem certificar a permutabilidade.

## Fundamentação

Documentação oficial vegan, adonis2 e demais testes: https://cran.rstudio.org/web/packages/vegan/refman/vegan.html

Anderson MJ, Walsh DCI (2013). PERMANOVA, ANOSIM, and the Mantel test in the face of heterogeneous dispersions: What null hypothesis are you testing? https://doi.org/10.1890/12-2010.1

## Validação e limitações

Cinco blocos testthat novos, incluindo comparação com tabela nativa de adonis2 e objetos sintéticos para contratos de interpretação. Não executados. Validador estrutural executado com perfil static; inventário aprovado e R-runtime MISSING, saída 2. Não houve R CMD check, validação científica ou compilação de vinhetas. Os exemplos Rmd são fontes com eval=FALSE. O campo inference é adicional; não modifica campos anteriores. A mudança na leitura das contagens NCCA deixa contagens históricas não verificáveis indisponíveis. Não se estima ajuste de multiplicidade novo na interpretação. A geometria, os testes, o bootstrap e o relatório geral não foram recalculados. A informação de delineamento de objetos antigos pode ser ausente; não é inferida a partir de rótulos. Validação local necessária, inclusive modelos com termos não estimáveis, esquemas dependentes e casos de inferência indisponível. Skills científicos personalizados indisponíveis conforme auditoria anterior; procedimentos manuais de revisão de código e documentação.
