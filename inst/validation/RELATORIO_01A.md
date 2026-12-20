# EcoOrd 0.6.0 | Auditoria inicial 01A

Data 14/12/2026. Fonte ZIP SHA-256 333cc483f948683514a55d847a95c65256334493f8bd579fa5bec4f1c30829ef. Commit informado no ZIP 4ce6df78c8d7e49cbddafee4d551108fc499904c. 257 arquivos, 3.325.731 bytes descompactados, 21 R, 31 Rd, 30 exports, 21 arquivos testthat, 137 chamadas textuais test_that, 13 Rmd. Os 31 exemplos completos em inst/cookbook/ex conferem com os hashes do evidence.json. Nenhuma das 30 saídas minimal confere com o hash do log integral declarado, o que não demonstra adulteração (escopo diferente); não foi possível reproduzir. Um exemplo adicional EO_nmds-dontrun não tem saída minimal. R e Rscript não encontrados no PATH, portanto nenhuma execução R, check, build ou teste nesta sessão. O registro de 31 passes é histórico. Não há certificação.

## Fluxo recuperado e comparação

Contexto recuperado de conversas anteriores, sem acesso integral ao chat privado indicado: 14 gates (escopo, concorrentes, arquitetura, API, implementação, validação estatística, testes, vinhetas, estado da arte, dependências, manual, runtime, reprodutibilidade, auditoria final). O builder integral e skills Scientific Package Builder, Text Humanizer, Statistical Analysis Orchestrator e Academic Document Toolkit não estavam no catálogo consultado. Aplicação manual por divisão funcional, não agentes independentes. Lacunas do fluxo anterior: execução local pendente, distinção entre evidência congelada e reprodução, calibração, compatibilidade de versões e auditoria de desenho.

GitHub consultado diretamente por conector (DESCRIPTION, NAMESPACE, README, não leitura integral dos irmãos): CCAflow 0.2.0, pcaLab 0.9.6, canonDiscrim 0.9.0. Todos compartilham o e-mail do EcoOrd; manter. CCAflow: cca_prepare, cca_audit, cca_fit, cca_diagnose, cca_infer, cca_bootstrap, cca_validate, cca_table, cca_plot, cca_export, cca_report; separa associação ajustada, inferência, estabilidade e generalização; coeficientes de estrutura e redundância. pcaLab: pca_data, pca_design, pca_fit, pca_ncomp, pca_variable_metrics, pca_boot_variable_metrics, pca_plot_3d, pca_plot_3d_static, pca_export_figure, pca_export_table, pca_report; separa unidade experimental e nível analítico. canonDiscrim: cda, cda_diagnose, cda_structure_table, cda_importance, cda_bootstrap, cda_bootstrap_importance, cda_plot_he3d, cda_export_figure, cda_report_bundle; separa geometria e classificação. Não foi confirmada a assinatura detalhada de cada função ou texto interno. Links: https://github.com/wep69/CCAflow, https://github.com/wep69/pcaLab, https://github.com/wep69/canonDiscrim. Não duplicar PCA, correlação canônica nem discriminante canônica. CAP é PCoA seguida de LDA.

## Diagnóstico

A matriz lacunas é a fonte operacional (21 itens, com prioridade). Principais pontos: NCCA zero p e parada antecipada; CAP seleção assimétrica; Procrustes não normalizado; permutações efetivas; desenho e IDs; consistência da geometria. O teste histórico de NCCA com 19 permutações exige p<0.05, incompatível com p mínimo 0.05 sob correção +1; atualizar o desenho do teste, não forçar significância. Não alterar silenciosamente estimandos. O bootstrap de sítios dentro do estrato não é bootstrap de blocos. Os 28 DOIs prévios não foram integralmente reverificados.

## Dependências e distribuição

CRAN consultado para vegan 2.7-8, ape 5.8-1, glmnet 5.2, BiodiversityR 2.18-1, adespatial 0.3-30, ade4 1.7-24; todas existem. ggplot2, plotly e htmlwidgets mínimos ainda não verificados individualmente. Não demonstrado que mínimos sejam necessários; glmnet compilado com C++17 e usado apenas na NCCA. Evitar novos Imports sem justificativa. Preservar R >= 4.1.0 por ora. inst contém 2.357.210 bytes; PDFs totalizam 1.490.210 bytes. O tamanho deve ser medido novamente em R CMD build e na instalação. Não excluir atlas ou cheatsheets automaticamente.

## Plano e esforço relativo

| Fase | Subfases propostas | Esforço estimado em dias técnicos (não prazo de entrega) | Critério |
|---|---|---:|---|
| 01 | A inventário, B API/identidade, C inferência, D geometria, E validator | 4-6 | baseline, contratos, testes |
| 02 | A fontes DOI, B comparadores, C métodos, D escopo | 3-5 | referências e decisões verificadas |
| 03 | A interpretação, B guia, C idiomas | 3-5 | textos condicionais por método |
| 04 | A estimandos, B suplementares, C ambiente, D rankings | 5-8 | definições e invariantes |
| 05 | A 2D, B painéis, C 3D, D acessibilidade, E exportação | 6-9 | critérios e testes visuais |
| 06 | A tabelas, B notas, C exportações | 3-5 | formatos verificáveis |
| 07 | A planos, B alinhamento, C estimandos, D IC, E paralelismo | 7-12 | cobertura e falhas |
| 08 | A escala, B sensibilidade, C multiplicidade | 4-6 | memória e estimandos |
| 09 | A harmonização, B exemplos, C vignettes, D cheatsheet | 4-7 | interoperabilidade sem duplicação |
| 10 | A simulações, B benchmarks, C documentação, D Windows, E auditoria | 6-10 | runtime sem erros e warnings, gates científicos |

Métodos candidatos para pesquisa seguinte: PERMDISP (prioritário, Anderson 2006), PRC, MEM (adespatial), RLQ/quarto canto, indicadores (indicspecies), SIMPER (descritivo, não causal), gllvm/boral/HMSC/mvabund (adaptadores opcionais ou guia comparativo, não forçar dependência). Validação da versão atual dos comparadores e DOIs adicionais ainda pendente. Não declarar gllvm/HMSC/mvabund implementados.

## Entrega desta subfase

Candidato 0.6.0.9001 com correções conservadoras de entrada e README, testes novos não executados, API/NAMESPACE preservados, evidências históricas mantidas, duas referências incrementais conferidas. O patch é local, não foi enviado ao GitHub. Exemplos novos integrados, figuras, contribuições e novos bootstrap ainda não implementados. Próxima subfase 01B deve consolidar contratos de dados, IDs e permutabilidade antes de alterar os motores inferenciais. O validador local incluído chama o executor original em perfil full; não substitui avaliação de cobertura ou reprodução integral.
