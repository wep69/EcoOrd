---
title: "EcoOrd: manual técnico e roteiro de uso"
subtitle: "Candidata 0.6.0.9062 | Subfase 10C"
lang: pt-BR
---

**Estado:** documentação de desenvolvimento. O código R, a calibração, a compilação das vinhetas e o R CMD check desta versão não foram executados. Os resultados numéricos do cookbook e do atlas são históricos, não evidências da candidata.

# 1. Escopo e requisitos

EcoOrd organiza análises de comunidades (sítios × espécies), com ordenações exploratórias e restritas, testes, diagnóstico, incerteza e apresentação científica. Os motores principais são `vegan` e `ape`; `glmnet` integra a CCA não linear. A versão mínima declarada de R é 4.1.0, ainda não verificada. As dependências e seus mínimos estão em `DESCRIPTION`; módulos opcionais exigem seus respectivos motores. A PCA convencional está fora do escopo do pacote.

O ZIP contém a árvore-fonte, não um pacote binário para Windows nem um tarball já construído. Após provisionar o R e as dependências, use o roteiro de validação da seção 6. Para consulta em uma instalação aprovada, use `help(package = "EcoOrd")`, `vignette(package = "EcoOrd")` e `EO_capabilities()`. O catálogo HTML desta distribuição serve à árvore-fonte extraída; os caminhos para `man/` e `vignettes/` não são preservados na mesma forma na instalação R.

# 2. Do delineamento à seleção do método

1. Verifique unidades amostrais, esforço de coleta, zeros, espécies raras e correspondência exata entre identificadores de sítios e metadados. Declare a unidade experimental, blocos, conglomerados, tempo e coordenadas em `EO_design_audit()` quando pertinentes.
2. Use `EO_preflight()` para a triagem e `EO_recommend()` para organizar as opções condicionais à pergunta científica. Nenhuma dessas funções certifica a troca de observações ou substitui o conhecimento do delineamento.
3. Escolha transformação, dissimilaridade, modelo e inferência de acordo com a escala das variáveis, a hipótese e a dependência dos dados. Não selecione apenas pelo menor valor de p.

| Pergunta | Interfaces de referência | Cuidado principal |
|:--|:--|:--|
| Estrutura de dissimilaridades | `EO_pcoa`, `EO_nmds` | Inércia negativa; stress e convergência |
| Gradientes de abundância | `EO_ca`, `EO_dca` | Geometria qui-quadrado; comprimento do gradiente |
| Relação com ambiente | `EO_rda`, `EO_cca`, `EO_dbrda` | Transformação, colinearidade, inércia restrita e residual |
| Discriminação de grupos | `EO_cap` | LDA após PCoA; validação interna não é externa |
| Partição e seleção | `EO_varpart`, `EO_forward_sel` | Frações ajustadas e inferência pós-seleção |
| Grupos e dispersão | `EO_test`, `EO_permdisp`, `EO_permanova_diagnostic` | Hipóteses distintas; restrições de permutação |
| Resposta temporal e espaço | `EO_prc`, `EO_dbmem`, `EO_spatial_rda` | Perfis completos; coordenadas cartesianas e dependência |
| Atributos e associações | `EO_rlq`, `EO_fourthcorner`, `EO_indicator`, `EO_simper` | Troca de sítios/espécies; decomposição não implica causalidade |
| Modelos de comunidade | `EO_gllvm`, `EO_mvabund` | Módulos opcionais; esforço e pressupostos do modelo |

CCA não linear é uma interface própria (`EO_cca_nonlinear`); sua comparação global com CCA linear não implica validação para todos os delineamentos. Consulte v11 e v12. CAP não é sinônimo de CCA nem de dbRDA.

# 3. Exemplo mínimo de exploração

O exemplo usa `dune` e `dune.env`, disponibilizados por vegan. Código para execução local; nenhuma saída numérica da candidata é apresentada aqui.

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
stopifnot(identical(rownames(dune), rownames(dune.env)))
EO_preflight(dune)
EO_recommend(dune, goal = "explore", lang = "pt")
fit <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
EO_table(fit)
EO_interpret(fit, lang = "pt")
EO_scree(fit)
EO_plot(fit, group = dune.env$Management)
```

A correção de Lingoes foi escolhida apenas para ilustrar a API, não como escolha universal. Compare alternativas com `EO_sensitivity_compare()` ou `EO_sensitivity_batch()` quando aplicáveis. NMDS deve ser interpretada por stress, não por percentuais de inércia. Em ordenações restritas, identifique o denominador da inércia, a origem dos escores e o escalonamento antes de comparar painéis.

# 4. Inferência e estabilidade

- `EO_permutation_plan()` requer uma declaração de delineamento. Para estruturas dependentes, forneça um controle explícito de `permute::how()` e justificativa de randomização. Não combine plano e estratos separados. Documente permutações admissíveis, efetivas e modo de enumeração ou amostragem. O plano não comprova permutabilidade.
- Não interprete PERMDISP como pré-teste obrigatório de PERMANOVA; diferenças de dispersão podem contribuir para a rejeição de hipóteses baseadas em dissimilaridades, especialmente com grupos desbalanceados.
- Use `EO_bootstrap()` apenas com contexto e esquema coerentes com a unidade de reamostragem. `EO_bootstrap_interval()` aceita percentil, básico, normal corrigido por viés e BCa sob requisitos próprios. Preserve tentativas inválidas como NA e informe contagens efetivas. BCa requer jackknife compatível; não há substituição automática do esquema.
- `EO_axis_alignment()`, `EO_subspace_stability()`, `EO_metric_stability()` e `EO_third_axis_stability()` ajudam a distinguir estabilidade de eixos, subespaços, rankings e direções. Autovalores empatados podem tornar eixos individuais não identificáveis. Os limiares de estabilidade não são testes inferenciais.
- Contribuição relativa, cos², projeção suplementar e associação ambiental não são intercambiáveis. Use `EO_metric_dictionary()`, `EO_contributions()`, `EO_species_projection()` e `EO_environment_importance()` conforme a classe e a base geométrica.

# 5. Tabelas, figuras e relatório

`EO_publication_table()` prepara os valores e metadados editoriais; `EO_export_table()` exporta HTML, LaTeX, DOCX, XLSX e CSV. `EO_export_collection()` organiza coleções. Os formatos preservam os valores de origem dentro das limitações documentadas de cada formato. DOCX e XLSX requerem dependências opcionais. CSV brasileiro usa separador de campos ponto e vírgula e decimal vírgula, sem alterar os dados de origem.

Em figuras, prefira os escores observados, identificação de eixos e escalas, legenda, unidades e texto alternativo. `EO_ordination_2d()` e `EO_constrained_2d()` oferecem visualizações específicas. `EO_ordination_3d()` requer justificativa de três dimensões por padrão; diferencie projeções, regiões de dispersão e regiões de confiança condicionais. Use `EO_save_plot()` para exportação e `EO_plot_alt_text()` para texto alternativo. A apresentação bilíngue e os separadores decimais devem ser conferidos no ambiente final.

`EO_report_bundle()` reúne tabelas, figuras e resultados disponibilizados, incluindo seções de métricas, estabilidade e tabelas preparadas. Use `bootstrap = FALSE` quando não desejar reamostragem automática. Não associe um resultado de teste ou de bootstrap de outro delineamento ao objeto analisado. Confira os artefatos com a vinheta v60 e o checklist editorial.

# 6. Validação local e liberação

Na raiz da árvore-fonte, consulte `inst/validation/VALIDACAO_LOCAL_10B.md` para os comandos completos de PowerShell. O executor `windows_runner_10B.py` exige Python 3.9+ e executáveis R e Rscript da mesma instalação. Use diretório de saída novo e externo à fonte. O modo `--dry-run` apenas planeja. Os perfis static, smoke e full registram resultados por etapa; o perfil estático também precisa de R para concluir sua etapa nativa. Nenhum software é instalado pelo executor.

A fase 08 preparou estudos prospectivos de cobertura, erro tipo I, poder e geometria. A fase 09 consolidou critérios, benchmarks, comparações de referência, revisão editorial e dossiê. A fase 10 prepara a candidata e a execução local. Inspecione `execution.json`, os logs de cada etapa, `dossier/dossier.json` e `dossier/review-template.csv`. A aprovação requer evidências da versão atual e revisão humana, inclusive compatibilidade entre ambientes; não há autorização automática de publicação.

# 7. Documentação e trilhas de estudo

| Trilha | Vinhetas |
|:--|:--|
| Fundamentos e casos aplicados | v00 a v10 |
| Métodos adicionais e interpretação | v11 a v25 |
| Métricas e incerteza | v26 a v32 |
| Figuras e exportação | v33 a v46 |
| Delineamento, alinhamento e estabilidade | v47 a v51 |
| Calibração científica | v52 a v56 |
| Validação, desempenho e liberação | v57 a v64 |

O catálogo de documentação da fonte (`catalogo.html` e `catalogo.csv`) associa cada item ao arquivo correspondente. As vinhetas são fontes R Markdown; não foram compiladas nesta candidata. O atlas, as nove fichas de consulta, o cookbook e o acervo bibliográfico foram preservados como materiais anteriores. A lista bibliográfica canônica está em `inst/references/EcoOrd-References.bib`, com cópia em `vignettes/references.bib`. Os metadados bibliográficos exigem revisão antes da submissão.
