# EcoOrd 0.6.0.9013 | Subfase 02F

Base: 0.6.0.9012 (02E). Data: 2026-12-15.

## Implementação

EO_rlq delega CA, Hill-Smith e RLQ a ade4; usa massas de L em R e Q. Identificadores explícitos devem coincidir na ordem. A transformação para presença-ausência é opcional e registrada. São recusadas variáveis constantes, valores ausentes, níveis vazios e fatores ordenados; nenhuma exclusão ou recodificação automática. Tabelas de coinércia, sítios, espécies e coordenadas de ambiente e atributos. Painéis separados para não misturar escalas. Não há nova ACP independente.

EO_fourthcorner delega a fourthcorner2 os modelos 2 e 4 separadamente, armazena as distribuições nulas e combina pelo máximo dos p-valores (modelo 6, ter Braak et al. 2012). Teste global da coinércia e família de todos os pares de variáveis originais. Holm padrão, BH, BY e none opcionais. Contagens efetivas e conferência da cauda superior com empates e correção +1. Falhas ou discrepâncias suprimem inferência por par. O EP Monte Carlo é aproximado: para cada componente, sqrt(B*p*(1-p))/(B+1), usando p corrigido como estimativa plug-in; para o máximo, SD da distribuição do máximo de duas binomiais independentes, transformado por (k+1)/(B+1). Não é EP amostral, nem EP de p ajustado. O ajuste de multiplicidade é aplicado após a combinação, com a família completa preservada. Os limites de 19 a 99999 permutações e 5 milhões de células são conservadores para controlar memória e custo.

Permutabilidade de sítios e espécies requer declaração e justificativa. Não se certifica a validade do desenho. Não há plano de permutação restrita, inferência espacial/filogenética, testes por nível de fator, sinal de associação, bootstrap, biplot sobreposto nem integração com EO_report_bundle nesta versão. Gráficos mostram painéis de coordenadas e mapa de calor de p ajustado, com estatística em texto e facetas por tipo. O exemplo ecológico é descritivo; o agronômico é simulado.

## Evidências e gates

- Fontes: https://adeverse.github.io/ade4/reference/rlq.html ; https://adeverse.github.io/ade4/reference/fourthcorner.html ; https://rdrr.io/cran/ade4/src/R/fourthcorner2.R ; https://pubmed.ncbi.nlm.nih.gov/22919899/ ; https://pubmed.ncbi.nlm.nih.gov/19137946/ .
- R/Rscript ausentes: nenhuma instalação, teste testthat, compilação de vinheta ou R CMD check executado. Três blocos de testes foram escritos: comparação RLQ, comparação modelo 6 e teste de MCSE/falha. A verificação independente em Python testa apenas a identidade da distribuição do máximo, não a rotina R.
- Validação local: execute testthat para test-rlq.R e a suíte completa, construa a vinheta v16, compare a coinércia global com sum(eig), confira p-values contra ade4 1.7-24, simule erro tipo I sob os dois componentes do nulo e examine a adequação da aproximação MCSE. Inspecione plots e exportações. Não tratar a candidata como release validada.
- Sem dependências novas; ade4 permanece em Suggests. Cookbook e PDFs históricos preservados e não recalculados. Skills científicos personalizados não disponíveis no catálogo previamente consultado; procedimento manual.
