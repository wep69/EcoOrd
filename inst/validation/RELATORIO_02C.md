# Subfase 02C | Dispersão multivariada

Versão candidata 0.6.0.9010. Base: 0.6.0.9009 (02B).

## Entrega

- `EO_permdisp()` e despacho `EO_test("permdisp", ...)`: distância comunitária ou objeto dist, mediana espacial ou centroide, correção de viés opcional, raiz quadrada e Lingoes/Cailliez explícitos. Usa vegan::betadisper e vegan::permutest, sem reimplementar os motores.
- `EO_permanova_diagnostic()`: PERMANOVA de um fator com a mesma matriz de distância e opções geométricas. Usa os mesmos índices admissíveis, não presume que a permutabilidade seja válida para ambas as hipóteses. Sem decisão de preteste e sem ajuste conjunto de valores-P.
- `EO_table()` extrai testes, distâncias observadas e resumos por grupo. Na saída conjunta, `what="joint"` é o padrão, e `what="test"` retorna o teste de dispersão. A tabela conjunta inclui R² da PERMANOVA, não uma medida equivalente do PERMDISP.
- `EO_plot_dispersion()` apresenta observações e boxplots, rótulos e texto alternativo em português ou inglês. Integração com EO_save_plot e com EO_report_bundle (argumento test). O relatório mostra aviso quando a PERMANOVA é fornecida isoladamente.
- Planos explícitos e contagem real de permutações. Enumeração completa tem EP Monte Carlo zero, condicional ao esquema. Na amostragem, EP binomial aproximado. Falha ou degeneração da dispersão implica NA inferencial, não valor-P zero. Avisos do motor são registrados e permanecem visíveis.
- Quatro blocos novos de testes e vinheta v13 com exemplos ecológico e agronômico simulado. NAMESPACE anterior preservado.

## Fontes consultadas

- https://vegandevs.github.io/vegan/reference/betadisper.html
- https://vegandevs.github.io/vegan/reference/permutest.betadisper.html
- https://github.com/vegandevs/vegan/blob/master/R/permutest.betadisper.R (interface e campos tab, statistic e perm; ramo master, não execução da versão mínima)
- Anderson (2006), https://doi.org/10.1111/j.1541-0420.2005.00440.x
- Anderson e Walsh (2013), https://doi.org/10.1890/12-2010.1

## Aceitação local pendente

Executar testthat integral, comparar distâncias e valores-P com vegan usando a mesma matriz de índices; verificar enumeração restrita, grupos unitários, casos degenerados, geometria corrigida, relatório e renderização da vinheta. Simular separadamente diferenças de localização, dispersão, ambas e nenhuma, com tamanhos balanceados e desbalanceados; avaliar erro tipo I e poder sob delineamentos apropriados. Conferir contagens efetivas e erros Monte Carlo. R e Rscript não disponíveis aqui. Não há resultados numéricos novos produzidos pelo pacote.

## Limites

Um fator de agrupamento apenas, sem ajuste de covariáveis, comparações par a par ou bootstrap de dispersão. Restrição por blocos não equivale a ajuste de um modelo de dispersão por blocos. Validade do esquema de resíduos deve ser justificada. Geometria, avisos e tamanhos de grupo devem ser inspecionados. Sem dependências novas. PDFs e cookbook histórico não recompilados. Os títulos dos novos documentos e da vinheta não usam dois pontos. Os skills científicos personalizados não estavam disponíveis no catálogo consultado na etapa inicial; procedimentos equivalentes manuais.
