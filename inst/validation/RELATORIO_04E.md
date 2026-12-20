# EcoOrd 0.6.0.9028 | Subfase 04E

## Escopo

A nova função `EO_metric_plot()` gera seis estilos de gráficos a partir das tabelas explícitas da etapa 04D: lollipop, barras, mapa de calor, acumulado, Pareto e círculo LC. Preserva o sinal e o valor original, com formatação em porcentagem apenas no rótulo. A ordenação e filtragem usam `EO_rank_table()`. As linhas efetivamente exibidas e os critérios permanecem acessíveis por atributos; o gráfico inclui texto alternativo bilíngue e usa o tema de publicação existente. As interfaces históricas não foram substituídas.

## Decisões científicas

- O Pareto exige parcelas relativas não negativas, finitas, com soma unitária por eixo antes de Top N. Não admite filtros adicionais; o acumulado de empates incluídos corresponde ao final do grupo. Uma soma unitária não prova a completude histórica da tabela fornecida pelo usuário.
- O acumulado absoluto ou relativo exige métricas aditivas e não negativas; não altera unidades ou denominadores. O acumulado é referente à entrada, que pode estar incompleta.
- O círculo só admite correlações LC, com dois eixos ponderadamente ortogonais, metadados da matriz de Gram de escores LC e identificadores pareados. Não usa setas nativas de biplot, correlações WA ou medidas causais. Pares indefinidos são omitidos. Tolerância numérica de 1e-7 para ortogonalidade e raio quadrático. Não há filtros de ranking no círculo, para evitar seleção diferente entre os eixos.
- Mapas de calor não imputam células ausentes. Escalas de correlação usam [-1,1]; proporções não negativas limitadas a um usam [0,1]. Outras escalas usam os valores exibidos. Rótulos densos podem exigir figuras maiores.
- `EO_save_plot()` usa o dispositivo SVG Cairo de base R quando disponível e não há dispositivo explícito. Sem Cairo, o comportamento anterior depende do dispositivo SVG disponível. PNG/PDF mantêm o fluxo anterior. Não foi adicionada dependência.

## Verificações

A especificação matemática independente em Python verifica a ortogonalidade ponderada, a desigualdade de Bessel, o acumulado de empates e os valores acumulados absolutos. Isso não testa o código R. Sete blocos testthat foram escritos para verificar dados das camadas, filtros, escalas, restrições do círculo, objetos reais e exportação. O validador portátil verifica inventário e documentação; a etapa R permanece bloqueada pela ausência do runtime. Renderização, inspeção visual, compilação de vinhetas e R CMD check são pendências locais. Nenhuma afirmação de aprovação numérica do pacote é feita.

## Referências de implementação

Documentação do vegan, `plot.cca`: https://vegandevs.github.io/vegan/reference/plot.cca.html (distinção LC/WA e escalas nativas). A ortogonalidade é verificada nos escores efetivos em vez de presumida para todas as classes. Os demais contratos derivam da versão 0.6.0.9027.
