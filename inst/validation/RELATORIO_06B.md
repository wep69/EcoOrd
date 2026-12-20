# Relatório técnico 06B

EcoOrd 0.6.0.9039. Base: ZIP 0.6.0.9038 da subfase 06A.

## Implementações

- Catálogo bilíngue de rotas de tabelas por classe e vista, derivado do registro de capacidades. A disponibilidade depende do objeto. A base matricial dbMEM permanece sujeita a conversão explícita.
- Títulos automáticos para resultados de métodos, com preservação de títulos informados pelo usuário e dos dados originais.
- Notas e cabeçalhos contextuais para espectros, retenção, contribuições, projeções, efeitos ambientais, métodos complementares e bootstrap.
- Vistas separadas de testes originais (`fit_global`, `fit_sequential`, `fit_axes`, esta última na CCA) e de diagnósticos adicionais (`diagnostic_global`, `diagnostic_sequential`, `diagnostic_marginal`, `diagnostic_axes`). Não se reconstituem linhas de resíduos, GL ou estatísticas ausentes. A ausência de um resultado armazenado gera erro explícito.
- `fraction_tests` conserva a tabela histórica, com contagem solicitada e EP não certificado identificados nos cabeçalhos e nas notas; `native_test` recupera a tabela nativa de um EO_test quando ela existe. A interpretação consolidada continua disponível.
- Cinco blocos testthat e vinheta bilíngue. Nenhum motor ou dependência alterado.

## Verificação e limites

O inventário do validador estrutural passou. R e Rscript ausentes, código 2. Testes R, parse, instalação, renderização e R CMD check permanecem pendentes. A classificação de campos contextuais não traduz o conteúdo original nem altera a escala. O catálogo não comprova disponibilidade de resultados nem validade científica. Exportadores ficam para 06C a 06E. Procedimentos manuais, sem execução dos skills científicos personalizados.

Referência técnica consultada: documentação de vegan, anova.cca, https://vegandevs.github.io/vegan/reference/anova.cca.html (consultada em 15/12/2026).
