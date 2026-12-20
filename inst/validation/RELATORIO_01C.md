# EcoOrd 0.6.0.9003 | Subfase 01C

## Objetivo

Centralizar contratos de permutação, registrar a quantidade efetivamente gerada ou verificável e distinguir enumeração completa de amostragem. Base: EcoOrd 0.6.0.9002, sem alterar os motores de ordenação. Nenhuma alteração foi enviada ao GitHub.

## Implementação

- `EO_permutation_plan()` recebe a auditoria de delineamento, a quantidade desejada, um objeto `permute::how()`, uma semente e uma justificativa. Registra a matriz de índices, IDs, quantidade solicitada, gerada, única e possível, exclusões da identidade e modo de geração. A correspondência de IDs é estrita para planos explícitos. O arranjo observado é contado pelo motor, não duplicado na matriz.
- A auditoria de delineamentos dependentes exige um esquema explícito e justificativa. Esquemas de linhas livres são recusados nesse caminho. Para o delineamento declarado em blocos, não se permitem cruzamentos dos blocos. Isso não demonstra intercambialidade para toda hipótese possível nem certifica reamostragem de unidades completas.
- O plano é aceito por `EO_test`, `EO_envfit`, `EO_rda`, `EO_dbrda`, `EO_cca` e `EO_forward_sel` no argumento preexistente `permutations`. O esquema restrito também é encaminhado ao R² ajustado por permutação da seleção direta da CCA quando há um plano explícito. Não se permite combinar plano e `strata` nas interfaces que admitem ambos.
- Nas ANOVAs de ordenação, a contagem é extraída da distribuição nula retornada pelo vegan. Quando há testes por eixo/termo, considera-se a coluna correspondente. Ausência de evidência ou valores faltantes naquela distribuição produzem NA na contagem e no erro Monte Carlo. Para ANOSIM e Mantel, usa-se a distribuição nula retornada.
- As chamadas numéricas originais conservam os argumentos enviados ao motor e sua geração aleatória. Sem plano explícito, a modalidade exata não é certificada; o erro calculado continua uma aproximação plug-in. Para um plano explícito completo, o erro Monte Carlo é zero quando a distribuição nula confirma a contagem.
- `envfit` informa a quantidade gerada, mas não expõe a contagem válida por variável. Sua incerteza amostral é condicional à validade das réplicas; para plano exato, informa NA em vez de supor erro zero sem evidência. A coluna `nperm_basis` torna essa limitação explícita.
- A seleção direta encerra a busca se todos os valores-P candidatos forem inválidos. Não modifica o controle de multiplicidade nesta subfase.

## Exemplo e critério combinatório

Três blocos de dois sítios, permutações livres somente dentro de cada bloco: 2^3 = 8 arranjos incluindo o observado; 7 arranjos não observados. Com enumeração completa, o menor valor-P possível é 1/8 = 0,125, e não 0,001 mesmo quando se solicitam 999 permutações. O erro de Monte Carlo é zero na enumeração completa válida; isso não significa ausência de incerteza amostral. Este exemplo é matemático, não resultado executado em R.

## Evidências e validação

20 arquivos-fonte, documentação e testes criados ou alterados. 32 funções exportadas, sem remoção de exportações anteriores. 24 arquivos testthat, dos quais um novo contém quatro blocos de testes. Conferência estática do balanceamento lexical dos arquivos R alterados aprovada; não equivale ao parser do R. Conteúdo do cookbook histórico idêntico byte a byte à versão anterior. A API numérica foi mantida em inspeção estática. A execução dos testes, regeneração roxygen2, R CMD build, R CMD check, validação do exemplo e avaliação de erro tipo I permanecem pendentes. O arquivo JSON registra as verificações estáticas.

## Limitações e próximos passos

A aproximação sqrt(p(1-p)/B) é mantida por compatibilidade para testes amostrados; não incorpora correção de população finita, não é um intervalo de confiança e não caracteriza a incerteza biológica. A enumeração é reconhecida apenas pelo plano explícito. Não há certificação automática de intercambialidade, nem garantia de adequação para efeitos entre unidades em medidas repetidas. As entradas numéricas legadas não recebem auditoria obrigatória do delineamento. Os planos não foram integrados a CAP e CCA não linear nesta subfase. A validação de seleção direta e de R² ajustado restrito ainda exige R local. A ampliação de testes com falhas parciais, bootstrap dependente, Phipson-Smyth na CCA não linear e correção da seleção de dimensões no CAP são etapas posteriores. Nenhum resultado do cookbook foi recongelado.

## Referências técnicas consultadas

- vegan, Permutation tests: https://vegandevs.github.io/vegan/reference/permutations.html
- vegan, anova.cca: https://vegandevs.github.io/vegan/reference/anova.cca.html
- vegan, anova.ccabyterm: https://rdrr.io/cran/vegan/src/R/anova.ccabyterm.R
- vegan, vectorfit: https://rdrr.io/cran/vegan/src/R/vectorfit.R
- permute, shuffleSet: https://rdrr.io/cran/permute/man/shuffleSet.html

## Próxima subfase 01D

Correção da inferência do CAP de Anderson e Willis: seleção de dimensões sob a hipótese nula, dimensão fixa versus selecionada, posto numérico e falhas nas réplicas. Preservar sua distinção da CCA e da dbRDA. A revisão da CCA não linear seguirá em subfase específica.
