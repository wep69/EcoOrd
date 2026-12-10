# EcoOrd — Critérios de liberação (Fase 6E/6F)

Versão canónica: `criteria.csv` (20 critérios). Esta é a versão legível,
com o estado registado após a integração da Fase 6E e a corrida do executor
em perfil full da Fase 6F (resumo em
`working/logs/full-20261209-225611-summary.md`: **21 PASS / 0 FAIL /
0 MISSING / 1 MANUAL**; `R CMD check --as-cran` 0 erros / 0 warnings /
3 NOTEs; testes 714 passados / 0 falhados / 2 warnings / 2 pulados).
O tarball validado desta fase é `release/EcoOrd_0.5.0.tar.gz`, SHA-256
`776e57dab841645b9ca200f9d866f13240fa542e8480fce87d98221a86058b72`
(registado após o build, como na Fase 6C — a cópia de `criteria.md`
dentro do tarball antecede o registo do SHA e remete para o
`FASE6-relatorio.md` e o resumo do executor).

| ID | Critério (resumo) | Estado 6C |
|---|---|---|
| INT-01 | `R CMD build` passa; tarball com SHA-256 registado | **PASS** — build OK, SHA `f1017562…` |
| INT-02 | `R CMD check --as-cran` 0 ERROR / 0 WARNING; NOTEs só os conhecidos (3 fixos + timing variável) | **PASS** — 0/0/3 NOTEs |
| INT-03 | R parseável; `@export` no NAMESPACE; `.Rd` por export; LICENSE na raiz e fora do tarball; sem `ACCOUNT` | **PASS** — 19 ficheiros R, 26 exports, 27 man |
| EST-01 | testthat 0 falhas; warnings só os conhecidos | **PASS** — 714 passed, 0 failed, 2 warnings, 2 skipped |
| EST-02 | Valores congelados dune: PCoA 29,54 / 18,23 / 9,10%; broken-stick 10,49%; NMDS stress 0,1183 | **PASS** — valores exatos no smoke |
| BOOT-01 | `EO_bootstrap()` regista B/B.used/B.failed/semente/contexto; reproduzível | **PASS** — B.used 19 reproduzido |
| BOOT-02 | `EO_stability()` sinaliza eixo instável pelo critério documentado | **PASS** — testes passam (ver EST-01) |
| VIS-01 | `EO_plot()` nas 7 classes com alt text; `EO_scree()` = `EO_table()` | **PASS** — testes passam (ver EST-01) |
| VIS-02 | `EO_plot_3d()` só justificado (dune PCoA sim; dbRDA não) | **PASS** — testes passam (ver EST-01) |
| VIS-03 | Auditoria visual 30/30 (Fase 5) | **PASS** — Fase 5, sem alteração |
| DOC-01 | 11 vinhetas constroem | **PASS** — 11 vinhetas, rebuild OK no check |
| DOC-02 | Manual PDF; checkRd 0 problemas; 78 exemplos executam | **PASS** — manual OK, 78 exemplos em 24 s |
| DOC-03 | 24 infográficos SVG com atlas | **PASS** — 24 SVG presentes |
| DOC-04 | 8 cheatsheets + Cookbook | **PASS** — 8 cheatsheets (MD + PDF) em `inst/cheatsheets/` e Cookbook (MD + HTML + `evidence.json` 27/27) em `inst/cookbook/`; 21 artefactos cheatsheet/cookbook no pacote |
| DOC-05 | ZIP de documentação consolidada, 0 links quebrados | **PASS** — `working/docs-consolidada/EcoOrd-documentacao-consolidada-0.5.0.zip`, índice `ABRIR_PRIMEIRO.html` com 0 links quebrados, verificado por extração de teste + `sha256sum -c` (0 divergências) + `unzip -t`; SHA-256 do ZIP no `MANIFESTO-SHA256.txt` e no `FASE6-relatorio.md` |
| PUB-01 | Autoria/ORCIDs/licença/URL sem placeholder | **PASS** — static |
| PUB-02 | `EO_report_bundle()` autocontido; sem dados brutos por padrão; anti-sobrescrita | **PASS** — 60 expectativas, smoke OK |
| PUB-03 | Validação no Windows 11 | **MANUAL — pendente, guia entregue (9 pp.)** |
| PUB-04 | Versão 0.5.0 consistente; SHA do tarball registado | **PASS** — SHA `f1017562…` |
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
