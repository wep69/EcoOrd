# EcoOrd 0.6.0.9019

## Subfase 03C

A partir do ZIP 0.6.0.9018, foi criada a interface explícita `EO_constrained_diagnostics()`. O ajuste original e as tabelas históricas permanecem intactos. A interface acrescenta testes globais, sequenciais, marginais e por eixo usando `stats::anova()` sobre o motor vegan; ajuste Holm, BH ou BY por família, com possibilidade de não ajustar. A chamada com NULL não executa nova inferência. Se o objeto já possui um plano, deve-se fornecer um plano explícito para novos testes. A permutabilidade permanece uma hipótese científica, inclusive para os resíduos dos modelos parciais.

A interpretação usa as parcelas condicionada, restrita e residual do objeto vegan, informa o erro de fechamento, R² em relação à inércia total e à inércia remanescente após condicionamento, postos, graus de liberdade e VIF. Os valores negativos não são truncados. A CCA passa a armazenar o R² bruto e permite solicitar o R² ajustado por `vegan::RsquareAdj()`; a contagem efetiva e erro computacional dessa estimativa não são expostos pelo motor. Não foram introduzidos novos testes automáticos nas rotinas de ajuste existentes. O erro padrão Monte Carlo dos testes fica indisponível quando a distribuição nula não é verificável ou contém valores não finitos. Ajustes de multiplicidade não recebem EP bruto como se fosse seu próprio EP.

As novas vistas de `EO_table()` são `inertia`, `constrained_axes`, `vif` e `inference`. A tabela de autovalores legada mantém sua estrutura, mas omite critérios mistos quando há condicionamento. Os critérios da nova tabela se restringem a espectro restrito positivo completo. A justificativa 3D exige três eixos restritos reais, ausência de autovalores negativos relevantes no espectro observado e terceira dimensão exibida com pelo menos 5% da inércia total ou acima do broken-stick restrito. Isso modifica o gate anterior; os dois testes históricos de figuras afetados foram atualizados. A opção de sobreposição explícita com advertência permanece.

## Fontes consultadas

- vegan, documentação de anova.cca: https://vegandevs.github.io/vegan/reference/anova.cca.html
- vegan, implementação de RsquareAdj: https://rdrr.io/cran/vegan/src/R/RsquareAdj.R

## Validação e limitações

O validador estrutural executado retornou código 2: source-inventory PASS, R-runtime MISSING. Novos testes de regressão foram escritos, mas nenhum foi executado em R. O balanceamento lexical não é análise sintática R. As referências e cookbook congelados permanecem históricos; não foram recompilados os documentos PDF. Verificar localmente todas as rotas, particularmente permutações por eixo, contagem de réplicas, CCA parcial, modelos saturados, figuras 3D e VIF. A implementação não constitui calibração científica nem comprovação de prontidão CRAN. Os limiares VIF > 10 e graus de liberdade residuais <= 5 são advertências heurísticas, não regras de exclusão. Não há integração completa com o relatório geral nesta subfase.

Próxima subfase 03D: interpretação CAP, CCA não linear e inferência multivariada, com distinção de hipóteses, multiplicidade e capacidade preditiva.
