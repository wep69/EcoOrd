# Subfase 02G | Espécies indicadoras e SIMPER

Versão candidata 0.6.0.9014, derivada do ZIP 0.6.0.9013. R e Rscript indisponíveis; não houve execução dos motores, testes testthat, renderização de vinhetas ou R CMD check. Nenhum resultado histórico do cookbook foi recalculado.

## Implementação

- EO_indicator delega IndVal e IndVal.g a indicspecies::multipatt, com melhor combinação reavaliada em cada permutação. A tabela distingue A, B, A*B e sqrt(A*B), prevalência e associação selecionada. A tabela patterns é descritiva. O padrão é somente grupos isolados; combinações até k-1 são permitidas por escolha explícita. O grupo universal é excluído para que o teste não se confunda com uma associação a todos os sítios.
- EO_simper delega Bray-Curtis a vegan::simper. A tabela contém contribuições absolutas e percentuais, acumuladas, desvio-padrão, razão média/DP, médias por grupo e total. O padrão é descritivo. Inferência por rótulos exige justificativa; contribuições não equivalem a efeitos de tratamento ou testes de médias. Pares com total zero têm percentuais indefinidos; razões não finitas têm inferência suprimida conservadoramente, mantendo o resultado do motor na estrutura engine. Não há seleção automática.
- Ambos validam margens, grupos, ordem dos sítios em planos explícitos e ao menos uma permutação que altere a associação de rótulos. O plano não certifica permutabilidade; esquemas de perfis, blocos ou dependência devem ser justificados pelo usuário. A família de multiplicidade inclui todas as espécies (IndVal) ou todas as espécies por pares (SIMPER), mesmo quando alguns testes são indisponíveis. Holm padrão, BH e BY opcionais, none explicitamente disponível. EP Monte Carlo bruto aproximado pelo contrato existente, não para p ajustado. As fontes dos motores consultadas usam a contagem de linhas fornecida e a correção (b+1)/(B+1), mas não retornam estatísticas de todas as réplicas para auditoria independente. SIMPER verifica o atributo de contagem retornado; indicspecies usa a contagem fornecida. Zero MC em enumeração completa é condicional à validade do plano e das réplicas, não prova de validade inferencial.
- EO_plot_species_association gera barras, pirulitos e mapas de calor, com texto alternativo. Top N apenas na visualização; não redefine a família. Limites conservadores de 10 milhões de células para combinações ou pares, sem alocação automática de matrizes maiores.
- indicspecies em Suggests, sem nova dependência obrigatória nem versão mínima arbitrária. Preservados motores, demais funções, testes e cookbook anteriores. Documentação Rd escrita manualmente em concordância com as assinaturas e blocos roxygen2; regeneração em R pendente.

## Fontes conferidas

- De Cáceres e Legendre (2009), Ecology, DOI 10.1890/08-1823.1, https://pubmed.ncbi.nlm.nih.gov/20120823/.
- De Cáceres, Legendre e Moretti (2010), Oikos, DOI 10.1111/j.1600-0706.2010.18334.x, https://nsojournals.onlinelibrary.wiley.com/doi/10.1111/j.1600-0706.2010.18334.x.
- Clarke (1993), Australian Journal of Ecology, DOI 10.1111/j.1442-9993.1993.tb00438.x, https://onlinelibrary.wiley.com/doi/10.1111/j.1442-9993.1993.tb00438.x.
- Warton, Wright e Wang (2012), Methods in Ecology and Evolution, DOI 10.1111/j.2041-210X.2011.00127.x, https://besjournals.onlinelibrary.wiley.com/doi/10.1111/j.2041-210X.2011.00127.x.
- Interfaces e código consultados: https://emf-creaf.github.io/indicspecies/reference/multipatt.html, https://rdrr.io/cran/indicspecies/src/R/multipatt.R, https://vegandevs.github.io/vegan/reference/simper.html, https://rdrr.io/cran/vegan/src/R/simper.R. A correspondência da versão instalada e os detalhes numéricos devem ser verificados no PC local.

## Evidência independente

O script verificar_species_02G.py foi executado com aritmética racional exata. Matriz de quatro sítios e duas espécies: (9,1), (8,2), (1,9), (2,8); grupos A,A,B,B. Enumeradas 24 permutações incluindo a identidade. Cada espécie tem contribuição SIMPER de 7/20 e IndVal de 17/20. Oito permutações são tão extremas quanto a observada para cada estatística e espécie, portanto p=1/3; MC=0 em enumeração completa. A referência não executa EcoOrd nem os motores R. Resultado em verificacao_species_02G.json.

## Validação local

Executar o perfil full do validador acumulado, com indicspecies instalado. Conferir especificamente tests/testthat/test-species-association.R: comparação com vegan e indicspecies, soma percentual, p ajustado, identificadores, degenerescência, enumeração completa com empates e gráficos. Confirmar versão instalada, renderização e visualização das figuras. As réplicas nulas não são retornadas pelos motores, portanto uma auditoria por réplica e calibração do erro tipo I são pendências. Bootstrap, intervalos, testes de efeitos de tratamento por espécie, casos dependentes complexos, integração com relatório geral e PDFs recompilados permanecem pendentes.
