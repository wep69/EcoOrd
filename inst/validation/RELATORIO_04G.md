# Relatório técnico 04G

EcoOrd 0.6.0.9030, versão candidata. Consolidação da Etapa 04.

- O relatório recebe `metric_sections`, `metric_bootstraps` e `metric_bootstrap_top_n` ao final da assinatura existente. Os dados exibidos vêm de `EO_rank_table()` ou do atributo de auditoria de `EO_metric_plot()`. A opção `style="table"` não gera figura. O HTML inclui definições, configurações, advertências e limites de exibição.
- Objetos bootstrap previamente calculados fornecem resumo, auditoria de sorteios e figura. Contagens efetivas são preservadas sem arredondamento. A seção recusa resumos, auditorias, estimativas de referência e denominadores incompatíveis com as matrizes armazenadas. Não é uma validação de cobertura ou procedência estatística.
- `EO_metric_bootstrap_plot()` passa a respeitar a configuração `absolute` do objeto original, inclusive na seleção Top N. A classe de ajuste é registrada nos novos objetos; para objetos anteriores, a ausência é explicitada. Frequências e intervalos originais não são recalculados.
- `EO_capabilities()` incorpora a matriz da Etapa 04 por identidade de classe. O suporte de relatório indica inclusão explícita, não cálculo automático. As 22 classes com EO_table continuam contempladas na matriz.
- Não há novas exportações ou dependências. As métricas de métodos não implementados permanecem indisponíveis. A geração de figuras legadas e o bootstrap histórico padrão do relatório permanecem inalterados. Use `bootstrap=FALSE` para impedir o bootstrap legado.
- As novas seções usam português ou inglês; identificadores, colunas e advertências armazenadas mantêm sua forma original. O relatório não garante que resultados fornecidos provenham do mesmo ajuste. Não exporta matrizes internas ou sorteios completos, mas colunas fornecidas e rótulos podem identificar observações. Figuras HTML são PNG; exportação vetorial é separada.
- Cinco blocos de testes novos foram escritos, não executados em R. Os contratos matemáticos anteriores foram preservados, exceto a regra de seleção do gráfico bootstrap. A auditoria é estrutural e de código-fonte, não validação numérica. As etapas 04A a 04F mantêm seus próprios registros e verificações independentes. A calibração da cobertura permanece pendente.

Consulte `scientific-gates-04G.csv`, `scientific-gates-04F.csv` e `VALIDACAO_LOCAL_04G.md`. A execução em R, o R CMD check, a compilação das vinhetas e a inspeção visual serão feitos localmente. Procedimento científico manual; não se alega execução de skills personalizados ou agentes independentes.
