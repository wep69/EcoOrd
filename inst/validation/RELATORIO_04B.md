# EcoOrd 04B | Projeções suplementares de espécies

Versão candidata 0.6.0.9025. Base: 0.6.0.9024 (04A).

## Implementação

- `EO_species_projection()` para PCoA, NMDS, dbRDA e CAP de grupos. Matrizes originais armazenadas ou matriz externa explicitamente identificada. Identidades de sítios verificadas por conjunto, reordenação por nome registrada. Espécies constantes e ausentes recebem NA nas métricas indefinidas. Centroides ponderados não expandidos por `vegan::wascores`, correlação de Pearson, fração direcional do centroide e R²/ R² ajustado por QR, separadamente para eixos selecionados e base completa. A raridade e o baixo ajuste apenas geram flags.
- Para dbRDA, coordenadas LC principais positivas da função `EO_contributions()`. Para NMDS, coordenadas armazenadas. Para CAP, escores discriminantes, sem atribuição de inércia às espécies.
- `EO_contributions()` estendida à CCA não linear, usando LC e coordenadas principais das espécies com massas da SVD ajustada. Campos e métodos legados preservados.
- Documentação Rd e roxygen, exemplos bilíngues ecológico e agronômico simulado, cinco blocos de testes e smoke check. Matriz de capacidades de contribuição atualizada em novo arquivo 04B, mantendo o histórico 04A.

## Fundamentação e limitações

A documentação do vegan distingue escores suplementares de escores intrínsecos (https://vegandevs.github.io/vegan/reference/sppscores.html) e descreve médias ponderadas (https://search.r-project.org/CRAN/refmans/vegan/help/wascores.html). As médias usam a matriz declarada, não necessariamente a transformação utilizada na distância. R² é descritivo, condicionado ao ajuste de ordenação, sem inferência por espécie ou validação fora da amostra. Não se interpreta a fração direcional do centroide como cos² intrínseco, nem a soma de correlações quadráticas em eixos não ortogonais como R². Na base saturada, R² ajustado é indefinido. O R² da projeção dbRDA não é regressão parcial por espécie. CAP permanece separado da CCA; contribuição intrínseca CAP ainda não implementada. NMDS não recebe contribuição de inércia. O denominador do índice direcional usa a base completa. A interpretação depende da escala dos escores. A reordenação por identidade e o limiar padrão de raridade de 5% foram decisões de implementação explícitas. Nenhum dado é removido, transformado ou reajustado.

## Validação efetiva

Python: a média ponderada matricial coincide com a soma direta; QR e regressão por mínimos quadrados concordam com erro absoluto 1,11e-16. R² conjunto 0,7980553477935677 e soma dos quadrados das correlações 1,2939601008942905 no exemplo não ortogonal. Esses resultados verificam a matemática de referência, não a implementação em R. O validador estrutural retornou PASS para 58 exportações, 22 classes EO_table, 58 páginas Rd, exemplos e cópias bibliográficas; R-runtime MISSING, código 2. Testes R e R CMD check não executados. Bibliografia e cookbook históricos e testes anteriores preservados byte a byte. A compilação da vinheta e a execução das referências de vegan são pendentes.

## Próxima subfase 04C

Variáveis ambientais: coeficientes canônicos, correlações de estrutura, vetores de biplot e efeitos marginais/condicionais. Filtros e tabelas integradas, gráficos, bootstrap e relatório serão desenvolvidos em subfases seguintes. Não houve publicação remota. Skills personalizados não estavam disponíveis no catálogo consultado anteriormente, de modo que o fluxo equivalente foi aplicado manualmente.
