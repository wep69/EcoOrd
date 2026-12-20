# EcoOrd 0.6.0.9035

## Subfase 05E

Implementação candidata de `EO_complementary_plot()` para 12 classes, com 37 visualizações específicas por classe (incluindo as duas rotas de dispersão). Preserva funções gráficas legadas, resultados e motores. Adiciona gráficos de frações ajustadas com sinal, I de Moran descritivo, espectros PRC/RLQ/MEM, componentes IndVal, contribuição SIMPER acumulada e coeficientes e resultados por espécie do mvabund. A visualização do quarto canto usa o valor-P armazenado, com destaque pelo valor sem arredondamento e indicação de indisponibilidade. Os painéis distinguem os tipos de estatística.

Tema e decimal são configuráveis. `eo_complementary_data` mantém tabelas de origem e dados de entrada das camadas. Os mapas MEM armazenam a tabela de coordenadas gerada a partir do subconjunto solicitado. Estatísticas produzidas pelas camadas, como quantis Q-Q, posições de jitter e boxplots, não são observações armazenadas. Não há reajuste, teste, permutação ou reamostragem. Nenhum motor ou dependência foi modificado.

A partição preserva frações negativas, que não são convertidas em áreas positivas de diagramas. A curva SIMPER não renormaliza após Top N. IndVal mostra os componentes da associação selecionada, sem teste separado. I de Moran não comprova independência. Os coeficientes do mvabund não incluem intervalos inventados. Referências técnicas: documentação [vegan varpart](https://vegandevs.github.io/vegan/reference/varpart.html) e [ade4 fourthcorner](https://adeverse.github.io/ade4/reference/fourthcorner.html).

## Validação

A matriz de capacidades e o validador acumulado foram atualizados. Nove blocos de testes foram escritos; incluem objetos sintéticos para casos extremos e ajustes de referência. O inventário e a integridade do ZIP são verificáveis sem R. R e Rscript não estão disponíveis. Execução de testthat, compilação da vinheta, inspeção visual, cobertura das rotas opcionais, verificação das fontes, exportação e R CMD check permanecem pendentes no PC local. `scientific-gates-05E.csv` especifica as verificações. Procedimentos aplicados manualmente, sem alegar execução de agentes ou skills personalizados.

Revisão sobre a base 05D revisada: as alterações de hover 3D e respectivos testes foram preservados integralmente. Rótulos de P bruto, ajustado ou armazenado dependem dos metadados disponíveis. A linha de alfa em mvabund é exclusivamente referência visual. A versão candidata anterior da 05E foi aproveitada após revisão do código.
