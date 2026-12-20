# EcoOrd 0.6.0.9022

## Subfase 03F. Guia de decisão metodológica

Base: ZIP 0.6.0.9021, subfase 03E. Nova função EO_recommend, independente dos ajustes. Onze objetivos científicos, cinco declarações de tipo de dado (incluindo auto), três alternativas de dissimilaridade, diagnóstico de identidade, vazios, raridade, constantes, esforço amostral, gradiente fornecido e desenho. A função não ajusta, calcula distâncias, transforma, seleciona, instala pacotes ou utiliza RNG. As recomendações são condicionais e a disponibilidade do motor é apenas presença na biblioteca. A ACP e a discriminante clássica são encaminhadas aos pacotes irmãos; correlação canônica permanece no CCAflow. O guia não verifica todos os requisitos de cada motor, nem certifica inferência. O estado conditional é uma possibilidade para revisão, não autorização para ajuste. Dados de atributos devem ser declarados mesmo se não negativos; detecção automática é exclusivamente numérica. A checagem de perfis PRC é preliminar, não substitui o contrato completo do motor. O diagnóstico preflight anterior teve textos tornados condicionais, sem alteração dos cálculos.

## Referências consultadas

Legendre P, Gallagher ED (2001). Ecologically meaningful transformations for ordination of species data. Oecologia 129:271-280. DOI https://doi.org/10.1007/s004420100716. Metadados conferidos no PubMed https://pubmed.ncbi.nlm.nih.gov/28547606/.

Documentação vegan: https://vegandevs.github.io/vegan/reference/vegdist.html e https://vegandevs.github.io/vegan/reference/adonis.html. As alternativas Hellinger, Bray-Curtis e Jaccard binário não são equivalentes e dependem da pergunta. PERMDISP e PERMANOVA testam hipóteses distintas.

## Validação

O validador estrutural Python foi executado. R e Rscript não foram encontrados (saída 2). Quatro blocos de testes R foram escritos, ainda não executados. Nenhum resultado de R CMD check ou teste estatístico novo é apresentado. As vinhetas não foram compiladas. Não houve novas dependências; a documentação externa de motores não substitui verificação local de compatibilidade.

## Próxima subfase

03G. Integração da interpretação e do guia ao relatório, revisão científica e validação acumulada.
