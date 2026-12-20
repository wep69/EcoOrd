# EcoOrd 0.6.0.9018 | Relatório 03B

## Escopo
Subfase 03B da interpretação científica de CA, DCA, PCoA e NMDS. A API pública e os ajustes de ordenação permanecem; os adaptadores de DCA e NMDS passam a registrar metadados adicionais. O código-fonte foi derivado do ZIP 03A. Nenhuma dependência acrescentada.

## Achados e correções
- DCA: valores históricos de decorana (`eigenvalues`) não são aditivos. São preservados e os novos campos `axiswise_eigenvalues` e `additive_eigenvalues` vêm de `vegan::eigenvals` com `kind` explícito. `EO_table()` conserva a coluna histórica `eigenvalue`, acrescenta a coluna `additive_eigenvalue` e calcula percentuais em relação à inércia total quando as quantidades são verificáveis. Quatro eixos podem não explicar toda a inércia. Broken-stick e Kaiser-Guttman ficam NA na DCA por decisão conservadora, pois o espectro completo não está disponível. Objetos históricos sem valores aditivos precisam ser reajustados; não são recalculados em silêncio. O gráfico scree não usa mais a expectativa de broken-stick para DCA; objetos antigos sem percentuais são recusados. O comprimento é classificado como curto (<3 DP), intermediário (3 a <4 DP) ou longo (>=4 DP) apenas em DCA destendenciada e reescalonada; aproximação, não critério inferencial.
- CA: interpretação da geometria qui-quadrado, critérios de eixos lado a lado e indicação de que `rare_dominant` identifica contribuição elevada, não raridade. Campo histórico e cálculos preservados.
- PCoA: diagnóstico da massa espectral negativa relativa à massa absoluta, antes e depois da correção, constante e erro de reconstrução quando registrado. Não confundir massa espectral negativa com erro relativo de distâncias. Percentuais dos eixos positivos e traço assinado não são equivalentes.
- NMDS: escala global monoMDS stress-1 identificada, classificação heurística em quatro níveis, redução relativa da mediana de estresse e alerta de poucos sítios e não repetição da melhor solução. Triagem separada do ajuste final, sem comparação automática quando opções de ajuste podem alterar a geometria. Não se rotula stress de outros motores como proporção. A regra automática de 3D requer k=3, n>7, estresse final e mediano de k=3 abaixo de 0,10 e queda mediana >=25% frente a k=2, triagem comparável. É heurística, não teste de qualidade. Objetos antigos sem metadados não passam automaticamente. A opção explícita de override existente permanece com aviso. DCA não recebe justificativa automática para 3D. A validação de eixos 3D recusa duplicatas e índices inválidos.
- EO_interpret acrescenta `ordination` para as quatro classes, com tabelas/diagnósticos estruturados, critério de 3D e narrativa bilíngue. Não reajusta, não aplica seleção automática. Para outras classes o campo é NULL.

## Verificação
- 54 exportações, 54 páginas Rd, 36 arquivos testthat, 21 vinhetas.
- 20 arquivos de código, documentação e testes alterados ou criados (antes dos registros desta subfase).
- 8 scripts R novos/alterados passaram por balanceamento lexical simples; não equivale a parse em R.
- Cinco blocos testthat novos, incluindo referência direta a vegan, objetos históricos e casos sintéticos NMDS.
- NAMESPACE, testes existentes, cookbook e referências preservados byte a byte.
- Validador Python executado: source-inventory PASS; R-runtime MISSING; código 2. R CMD check, testes R, exemplos, comparação numérica e renderização não realizados.

## Referências técnicas consultadas
- https://vegandevs.github.io/vegan/reference/decorana.html
- https://vegandevs.github.io/vegan/reference/eigenvals.html
- https://vegandevs.github.io/vegan/reference/screeplot.cca.html
- https://vegandevs.github.io/vegan/reference/monoMDS.html
- https://vegandevs.github.io/vegan/reference/metaMDS.html
- https://vegandevs.github.io/vegan/articles/FAQ-vegan

## Pendências e decisão técnica
A escolha conservadora para DCA e NMDS altera percentuais, rótulos e elegibilidade gráfica, sem alterar o ajuste. Reavaliar saídas congeladas, PDFs e snapshots em ambiente R. A análise de convergência da triagem NMDS ainda não distingue mínimos locais de convergência adequada; a triagem não é validação. As rotas de parâmetros personalizados não são certificadas. A validação local deve incluir os testes novos, verificação da tabela DCA frente ao vegan, scree e figuras 3D, inclusive exemplos históricos. A integração detalhada com relatório geral e métricas restritas permanece para as próximas etapas. Nenhuma publicação efetuada.

Próxima subfase 03C: RDA, dbRDA e CCA, frações condicionada/restrita/residual, R² ajustado e inferência por eixo e termo.
