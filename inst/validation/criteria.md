# EcoOrd — Critérios de liberação (Fases 6E/6F, atualizado Fase 7E)

**Registro histórico da versão 0.6.0.** Os estados abaixo não certificam o candidato 0.6.0.9007. Consulte VALIDACAO_LOCAL_01G.md e gates_01G.csv.

Versão canónica: `criteria.csv` (20 critérios). Esta é a versão legível,
com o estado registado após a integração da Fase 6E e a corrida do executor
em perfil full da Fase 6F (resumo em
`working/logs/full-20261209-225611-summary.md`: **21 PASS / 0 FAIL /
0 MISSING / 1 MANUAL**; `R CMD check --as-cran` 0 erros / 0 warnings /
3 NOTEs; testes 714 passados / 0 falhados / 2 warnings / 2 pulados).
O tarball validado da Fase 6 é `release/EcoOrd_0.5.0.tar.gz`, SHA-256
`776e57dab841645b9ca200f9d866f13240fa542e8480fce87d98221a86058b72`.

**Atualização Fase 7E (2026-12-10, API 0.6.0):** o tarball validado é
`release/EcoOrd_0.6.0.tar.gz` (Fase 7C), SHA-256
`848b493c99cf05af3ee3535655e150bba6a86bfbdb2456994f9a28e8542c765c`;
testes 924 passados / 0 falhados / 2 warnings / 2 pulados; check
0 erros / 0 warnings / 4 NOTEs; 91 exemplos em 29.918 s.
Executor 7E: perfis static (**13 PASS / 0 FAIL**) e smoke
(**16 PASS / 0 FAIL**, com os novos spot-checks de CCA) — ver
`working/logs/7E-executor-static.log` e `7E-executor-smoke.log`.
O perfil full e o ZIP consolidado ficam para a consolidação
(DOC-05 PENDING).
**Atualização Fase 7F — consolidação (2026-12-10):** o NOTE de caminho
não portável do infográfico 26 (101 bytes no tarball) foi resolvido por
renomeação para `infografico-26-centroide-e-tolerancia.svg` (70 bytes),
com catálogo, índice, gerador e atlas atualizados; testes 936 passados /
0 falhados / 2 warnings / 2 pulados (Fase 7D); o executor full e o ZIP
0.6.0 são desta consolidação (DOC-05 PASS após verificação do ZIP).


| ID | Critério (resumo) | Estado 6C |
|---|---|---|
| INT-01 | `R CMD build` passa; tarball com SHA-256 registado | **PASS** — build OK, SHA `f1017562…` |
| INT-02 | `R CMD check --as-cran` 0 ERROR / 0 WARNING; NOTEs só os conhecidos (3 fixos + timing variável) | **PASS** — 0/0/4 NOTEs (Fase 7C); timing NOTE agora de `EO_cca_compare` (7.914 s) e `EO_cca_nonlinear` (5.473 s) |
| INT-03 | R parseável; `@export` no NAMESPACE; `.Rd` por export; LICENSE na raiz e fora do tarball; sem `ACCOUNT` | **PASS** — 21 ficheiros R, 30 exports, 31 man (executor 7E static) |
| EST-01 | testthat 0 falhas; warnings só os conhecidos | **PASS** — 936 passed, 0 failed, 2 warnings, 2 skipped (Fase 7D) |
| EST-02 | Valores congelados dune: PCoA 29,54 / 18,23 / 9,10%; broken-stick 10,49%; NMDS stress 0,1183; CCA constrained 0,3687; partial CCA conditional 0,2970 | **PASS** — valores exatos no smoke (7E) |
| BOOT-01 | `EO_bootstrap()` regista B/B.used/B.failed/semente/contexto; reproduzível | **PASS** — B.used 19 reproduzido |
| BOOT-02 | `EO_stability()` sinaliza eixo instável pelo critério documentado | **PASS** — testes passam (ver EST-01) |
| VIS-01 | `EO_plot()` nas 7 classes com alt text; `EO_scree()` = `EO_table()` | **PASS** — testes passam (ver EST-01) |
| VIS-02 | `EO_plot_3d()` só justificado (dune PCoA sim; dbRDA não) | **PASS** — testes passam (ver EST-01) |
| VIS-03 | Auditoria visual 30/30 (Fase 5) | **PASS** — Fase 5, sem alteração |
| DOC-01 | 13 vinhetas constroem | **PASS** — 13 vinhetas no static 7E; rebuild no check fica para o full da consolidação |
| DOC-02 | Manual PDF; checkRd 0 problemas; 91 exemplos executam | **PASS** — manual OK, 91 exemplos em 29.918 s (Fase 7C) |
| DOC-03 | 28 infográficos SVG com atlas | **PASS** — 28 SVG presentes, atlas 28 pp. (Fase 7E) |
| DOC-04 | 9 cheatsheets + Cookbook | **PASS** — 9 cheatsheets (MD + PDF, 17 pp.) em `inst/cheatsheets/` e Cookbook (MD + HTML + `evidence.json` 31/31, 30 tópicos) em `inst/cookbook/`; 23 artefactos cheatsheet/cookbook no pacote (executor 7E static) |
| DOC-05 | ZIP de documentação consolidada, 0 links quebrados | **PASS** — ZIP 0.6.0 construído e verificado na consolidação 7F (extração de teste + `sha256sum -c` com 0 divergências + `unzip -t`; 0 links quebrados) |
| PUB-01 | Autoria/ORCIDs/licença/URL sem placeholder | **PASS** — static |
| PUB-02 | `EO_report_bundle()` autocontido; sem dados brutos por padrão; anti-sobrescrita | **PASS** — 60 expectativas, smoke OK |
| PUB-03 | Validação no Windows 11 | **MANUAL — pendente, guia entregue (9 pp.)** |
| PUB-04 | Versão 0.6.0 consistente; SHA do tarball registado | **PASS** — SHA registado em `FASE7-relatorio.md` e em `release/EcoOrd_0.6.0.tar.gz.sha256` (dado pós-build; precedente Fase 6 §4) |
| PUB-05 | Nenhum número inventado; valores rastreáveis a logs | **PASS** — ver `FASE6C-relatorio.md` |

## Regra de aprovação

- **PASS:** o critério foi executado e cumprido.
- **FAIL:** o critério foi executado e não foi cumprido (defeito real ou
  item pendente conhecido; o detalhe diz qual).
- **MISSING:** dependência ausente — o check não pôde correr; não é
  defeito do pacote por si só.
- **MANUAL:** não automatizável neste ambiente (Windows, inspeção
  visual, decisão humana).
- **ERROR:** falha do próprio executor.

Liberação (GO) exige 0 FAIL e 0 ERROR nos critérios executáveis nesta
fase; itens MANUAL/MISSING ficam listados no resumo e não contam como
passes. Nesta fase (6E/6F/6G): **19 PASS / 0 FAIL / 1 MANUAL (PUB-03,
validação no Windows 11 — guia entregue, execução por fazer)**. O GO
completo da liberação depende apenas da validação Windows, que não é um
defeito do pacote.

**Fase 7E:** executor static 13 PASS / 0 FAIL e smoke 16 PASS / 0 FAIL;
DOC-05 (ZIP 0.6.0) e o perfil full ficam para a consolidação. PUB-03
(Windows 11) continua MANUAL.


## Candidato 0.6.0.9055 (09A)

Os estados históricos acima pertencem exclusivamente às versões indicadas. Para este candidato, ver `scientific-gates-09A.csv` e `RELATORIO_09A.md`. A execução nativa, a calibração, a revisão científica e o R CMD check estão pendentes; não há GO automático.
