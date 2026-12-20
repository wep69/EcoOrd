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

## Estado (2026-12-20)

| Bloco | Resultado |
|---|---|
| `R CMD check --as-cran` local (Windows 11, R 4.6.2) | **PASS** — 3 NOTEs, 0 ERROR, 0 WARNING |
| testthat (no check oficial) | **377 testes; 2847 passed; 0 failed; 0 error; 0 warning; 0 skipped** |
| win-builder R-release (R 4.6.2, x86_64-w64-mingw32) | **3 NOTEs**, 0 ERROR, 0 WARNING |
| win-builder R-devel | submetido (HTTP 200); **log pendente** (chega por e-mail ao Maintainer) |
| macOS GitHub Actions (arm64 + x86_64, R 4.6.2) | **3 NOTEs**, 0 ERROR, 0 WARNING em ambos |
| `--release-suite` oficial completo (calibração 08A–08E, benchmark, dossier) | **não concluído** — execução local interrompida por decisão do responsável; calibração levada a harness paralelo no Colab |
| Revisão humana dos 12 critérios | **pendente** — `authorization: NONE` |

**Veredito técnico:** os gates técnicos executados passaram, sem ERROR nem
WARNING. **O perfil `--release-suite` oficial NÃO foi concluído** (ficou em
`PENDING_EVIDENCE`, não em `NO_GO`). A autorização de publicação continua
`NONE` e depende de revisão humana.

## Conteúdo

- [`RELATORIO_TECNICO_10E.md`](RELATORIO_TECNICO_10E.md) — relatório
  consolidado: identidade, gates, NOTEs, limitações e pendências.
- [`NOTA_INTERRUPCAO_FULL_15.md`](NOTA_INTERRUPCAO_FULL_15.md) — por que e
  como a execução oficial local `15_oficial_full` foi interrompida.
- [`local/`](local/) — `gates_static.csv`, `gates_smoke.csv`, `primary.log`
  (gates do primary até `check`), `check-00check.log`, `testthat-results.csv`.
- [`winbuilder/`](winbuilder/) — log literal do win-builder R-release (dist5)
  e nota de envio.
- [`macos/`](macos/) — resultado do check macOS (GitHub Actions, dist5).
- [`calibracao/`](calibracao/) — calibração científica complementar
  (08A–08E, M=1000, B=999) executada em harness paralelo no Colab.

## Ressalvas

- Os NOTEs são itens de revisão (incoming feasibility, larguras de `\usage`,
  exemplos > 5 s/10 s), não erros; a versão `0.6.0.9064` é de desenvolvimento
  e uma versão pública exigirá novo número e nova validação.
- O harness paralelo do Colab é evidência científica **complementar**:
  reutiliza as mesmas funções, seeds e controles das calibrações oficiais,
  mas não é o gate `calibration-*-execution` do driver oficial.
- O resultado R-devel do win-builder não foi capturado neste ambiente
  (depende do e-mail ao Maintainer).
