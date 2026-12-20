# Validação da candidata EcoOrd 0.6.0.9064 (dist5)

Evidências da validação técnica e científica da candidata de desenvolvimento
`0.6.0.9064` (árvore-fonte `dist5`, correção 16 — probe runtime Cairo/SVG).
Pasta informativa: **não faz parte do tarball validado** (o tarball foi
construído a partir da árvore-fonte de 728 arquivos, antes desta pasta).

- Tarball validado: `EcoOrd_0.6.0.9064.tar.gz`, 2.965.828 bytes,
  SHA-256 `9c8ec1f8c6e1c80240d5749432ed2f0c26a8d17e6f214a6581a7750b905921c1`.
- ZIP da distribuição (dist5): 2.679.959 bytes,
  SHA-256 `b28b2eb33fe977f45e3095323821fee598b2d90d7bbcafcd17a6a6f778386c3d`.
- Manifesto: SHA-256 `e17fafec2ac7da8f4f7a24aa02aab7fc8dcf9355e85249e1ecd71ff97b5fa4e2`.

## Estado final (20/12/2026, 02:10 — encerrado a pedido do responsável)

| Bloco | Resultado |
|---|---|
| `R CMD check --as-cran` local (Windows 11, R 4.6.2) | **PASS** — 3 NOTEs, 0 ERROR, 0 WARNING |
| testthat (no check oficial) | **377 testes; 2847 passed; 0 failed; 0 error; 0 warning; 0 skipped** |
| win-builder R-release (R 4.6.2, x86_64-w64-mingw32) | **3 NOTEs**, 0 ERROR, 0 WARNING |
| win-builder R-devel | submetido (HTTP 200); **log pendente** (e-mail ao Maintainer) |
| macOS GitHub Actions (arm64 + x86_64, R 4.6.2) | **3 NOTEs**, 0 ERROR, 0 WARNING em ambos |
| Perfil oficial `--release-suite` (15 e 16) | **NÃO CONCLUÍDO** — interrompido em 08A (67,9% e 41,6%); **PENDING_EVIDENCE** |
| Calibração complementar no Colab (harness externo) | **parcial, encerrada** — 08A 24/120 blocos (10.800 linhas); não é gate |
| Revisão humana dos 12 critérios / autorização | **pendente** — `authorization: NONE`; dossiê não gerado |

**Veredito:** validação **técnica PASS** (sem ERROR/WARNING; 3 NOTEs
documentados). O perfil `--release-suite` oficial **não foi concluído**
(`PENDING_EVIDENCE`, não `NO_GO`); a revisão científica/humana continua
pendente e a autorização é `NONE`.

## Conteúdo

- [`RELATORIO_FINAL_VALIDACAO_10E.md`](RELATORIO_FINAL_VALIDACAO_10E.md) —
  relatório final consolidado (veredito, evidências, pendências, retomada).
- [`RELATORIO_TECNICO_10E.md`](RELATORIO_TECNICO_10E.md) — relatório técnico
  da execução 15 (escrito em 19/12 ~21:00; ver nota no topo).
- [`NOTA_INTERRUPCAO_FULL_15.md`](NOTA_INTERRUPCAO_FULL_15.md) — interrupção
  da execução oficial 15 (08A, 67,9%).
- [`NOTA_INTERRUPCAO_FULL_16.md`](NOTA_INTERRUPCAO_FULL_16.md) — interrupção
  da execução oficial 16 (08A, 41,6%).
- [`local/`](local/) — `gates_static.csv`, `gates_smoke.csv`, `primary.log`,
  `check-00check.log`, `testthat-results.csv` (execução 15).
- [`winbuilder/`](winbuilder/) — log literal do win-builder R-release (dist5)
  e nota de envio.
- [`macos/`](macos/) — resultado do check macOS (GitHub Actions, dist5).
- [`calibracao/`](calibracao/) — tentativa de calibração científica
  complementar no Colab (parcial; cronologia e lições).
- [`parciais/`](parciais/) — resultados parciais guardados (08A nas execuções
  15, 16 e Colab; 08B local), harness e manifesto **para retomada futura** —
  **não são evidência de gate**.

## Ressalvas

- Os NOTEs são itens de revisão (incoming feasibility, larguras de `\usage`,
  exemplos > 5 s/10 s), não erros; a versão `0.6.0.9064` é de desenvolvimento
  e uma versão pública exigirá novo número e nova validação.
- O harness paralelo do Colab é evidência científica **complementar**:
  reutiliza as mesmas funções, seeds e controles das calibrações oficiais,
  mas não é o gate `calibration-*-execution` do driver oficial; e a
  tentativa foi encerrada parcialmente.
- O resultado R-devel do win-builder não foi capturado neste ambiente
  (depende do e-mail ao Maintainer).
- Validação de R mínimo 4.1.0, versões mínimas diretas e auditoria visual
  completa: não realizadas.
