# Relatório técnico — EcoOrd 0.6.0.9064 (candidata dist5)

> **Nota (20/12 02:10):** relatório escrito em 19/12 ~21:00, antes do
> desfecho. A execução 15 foi encerrada (ver `NOTA_INTERRUPCAO_FULL_15.md`);
> houve a execução 16 (`NOTA_INTERRUPCAO_FULL_16.md`, interrompida em 08A a
> 41,6%) e uma tentativa de calibração complementar no Colab (parcial). Para
> o estado final e o veredito, ver `RELATORIO_FINAL_VALIDACAO_10E.md`.

Data: 19–20/12/2026 (America/Sao_Paulo). Ambiente primário: Windows 11
(build 26300), R 4.6.2, x86_64-w64-mingw32, Python 3.14.10.
Autorização de publicação: **NONE**.

Este relatório consolida a validação técnica da candidata dist5. A parte de
calibração científica (08A–08E) foi executada em harness paralelo no Colab e
está descrita em [`calibracao/`](calibracao/). O perfil `--release-suite`
oficial (driver `candidate_10E.py`) não foi concluído (ver §5).

## 1. Identidade e integridade

| Item | Valor |
|---|---|
| Candidata | `dist5` — árvore-fonte `fonte5/EcoOrd` (728 arquivos) |
| ZIP `EcoOrd_0.6.0.9064_10E.zip` | 2.679.959 bytes; SHA-256 `b28b2eb33fe977f45e3095323821fee598b2d90d7bbcafcd17a6a6f778386c3d` |
| Manifesto `manifest.json` | SHA-256 `e17fafec2ac7da8f4f7a24aa02aab7fc8dcf9355e85249e1ecd71ff97b5fa4e2` |
| Tarball oficial (`R CMD build`) | `EcoOrd_0.6.0.9064.tar.gz`, 2.965.828 bytes, SHA-256 `9c8ec1f8c6e1c80240d5749432ed2f0c26a8d17e6f214a6581a7750b905921c1` |
| `source-inventory` | PASS — 87 exports, 22 classes de tabela, 84 páginas Rd, registro de métricas, exemplos e bibliografia |
| `candidate.json` `source_before` | PASS (`source_checked: true`) |

O mesmo tarball `9c8ec1f8…5921c1` foi usado no win-builder, no check macOS e
no check local. A árvore de origem não foi alterada durante a validação.

## 2. Execução oficial local `15_oficial_full`

Comando: `candidate_10E.py run … --profile full` (driver
`windows_runner_10B.py` → `run_local_validation.py --release-suite`), iniciado
em 2026-12-19 14:11. O `execution.json` registra `static` e `smoke` PASS e
`primary` RUNNING; a execução foi interrompida às 21:05 durante
`calibration-pcoa-08A` (24.435 de 36.000 linhas, ~67,9%) por decisão do
responsável, para levar a calibração ao Colab (ver
[`NOTA_INTERRUPCAO_FULL_15.md`](NOTA_INTERRUPCAO_FULL_15.md)).
`secondary` e `dossier` não foram executados.

### 2.1 `static` — 7/7 PASS

`source-inventory`, `editorial-09D-source`, `documentation-10C-source`,
`preflight-10A-source`, `runtime-pair-10A`, `runtime`, `static-R`
(`local/gates_static.csv`). Duração total ≈ 6 s.

### 2.2 `smoke` — 14 PASS + 3 MANUAL

`BASE` (source-inventory, editorial-09D-source, documentation-10C-source,
preflight-10A-source, runtime-pair-10A, runtime, static-R, dependencies,
install, installed-smoke, reference-09C-execution, reference-09C-audit) +
`editorial-09D-execution`, `editorial-09D-artifact-audit`
(`local/gates_smoke.csv`; 14 PASS + 3 MANUAL; 41,6 s).

### 2.3 `primary` — gates concluídos antes da interrupção

| Gate | Status | Detalhe |
|---|---|---|
| source-inventory | PASS | 87 exports; 22 classes; 84 Rd |
| editorial-09D-source | PASS | `logs/editorial-09D-source.log` |
| documentation-10C-source | PASS | idem |
| preflight-10A-source | PASS | idem |
| runtime-pair-10A | PASS | R e Rscript com mesma identidade |
| runtime | PASS | `sessionInfo()` registrado |
| static-R | PASS | `logs/static-R.log` |
| dependencies | PASS | `dependencies-10A.csv` |
| install | PASS | instalação em biblioteca própria |
| installed-smoke | PASS | `check_candidate.R … smoke` |
| **testthat** | **PASS** | 377 testes; **2847 passed, 0 failed, 0 error, 0 warning, 0 skipped** (`local/testthat-results.csv`) |
| build | PASS | `R CMD build` → tarball oficial |
| tarball-sha256 | PASS | `9c8ec1f8…5921c1` |
| **check** | **PASS** | `R CMD check --as-cran`: **3 NOTEs, 0 ERROR, 0 WARNING** (`local/check-00check.log`) |
| testthat-skip-review | MANUAL | revisão de skips (0 skips observados) |
| notes-review | MANUAL | revisão dos 3 NOTEs |

Registro literal dos gates: `local/primary.log`.

### 2.4 `R CMD check --as-cran` — os 3 NOTEs

1. **CRAN incoming feasibility** — `New submission`; `Version contains large
   components (0.6.0.9064)`; duas URLs CRAN não canônicas em `inst/doc`
   (`vegan` em `v59-reference-validation.html`; `gllvm` em
   `v10-state-of-the-art.html`).
2. **Rd line widths** — `\usage` > 90 caracteres em `EO_ordination_3d.Rd` e
   `EO_table.Rd` (linhas serão truncadas no manual PDF).
3. **Examples > 5 s (local)** — `EO_cca_compare` 10,61 s; `EO_cca_nonlinear`
   7,27 s. (No win-builder, o limiar é 10 s: 22,64 s e 15,14 s.)

O check também passou em `examples with --run-donttest`, testes (testthat),
`re-building of vignette outputs`, manuais PDF e HTML. Não houve ERROR nem
WARNING; nenhum skip em testthat.

### 2.5 O que não foi executado no driver oficial

- `calibration-pcoa-08A` — interrompida em 67,9% (24.435/36.000 linhas);
  `attempts.csv` parcial preservado, **não é evidência válida**.
- `calibration-{constrained,permutation,dispersion,geometry}` (08B–08E)
- `scientific-integrity-09A`, `benchmark-09B` (full), `reference-09C` (full),
  `editorial-09D` (full), `cookbook-*`, `secondary`, `dossier`.

## 3. Evidências externas (mesmo tarball)

| Plataforma | Resultado | Arquivo |
|---|---|---|
| win-builder R-release (R 4.6.2, x86_64-w64-mingw32) | **3 NOTEs, 0 ERROR, 0 WARNING** (testes, exemplos, vinhetas e manuais OK) | [`winbuilder/check-winbuilder-R-release-dist5.txt`](winbuilder/check-winbuilder-R-release-dist5.txt) |
| win-builder R-devel (R 4.7.0) | submetido (HTTP 200); **log pendente** (chega por e-mail ao Maintainer) | [`winbuilder/ENVIO_WINBUILDER_dist5.md`](winbuilder/ENVIO_WINBUILDER_dist5.md) |
| macOS GitHub Actions — `macos-15` arm64 | **3 NOTEs, 0 ERROR, 0 WARNING** | [`macos/RESULTADO_MACOS_dist5.md`](macos/RESULTADO_MACOS_dist5.md) |
| macOS GitHub Actions — `macos-15-intel` x86_64 | **3 NOTEs, 0 ERROR, 0 WARNING** | idem |

Run macOS (dist5): https://github.com/wep69/EcoOrd-macos-check/actions/runs/50516259631
(repo temporário). Os NOTEs do win-builder/macOS são os mesmos três do check
local (com incoming feasibility listando também possíveis erros de grafia em
DESCRIPTION).

### 3.1 Pré-checagem do ambiente secundário (não é o estágio oficial)

`run_local_validation.py --profile smoke --reference-check` com
`libs-secundaria` (sem editorial): **12 PASS + 2 MANUAL**, exit 0. Versões
distintas em relação ao primário: `permute` 0.9-10 (vs 0.10-1) e `ggplot2`
4.0.0 (vs 4.0.5); demais versões requeridas iguais. Isto antecipa que o
estágio `secondary` deverá satisfazer `cross-environment`, mas o estágio
oficial não chegou a rodar.

## 4. Calibração científica complementar (Colab)

Executada em harness paralelo no Google Colab (A100, 12 vCPU, Linux, R 4.6.2,
mesmas versões de vegan/ape/permute/glmnet/ggplot2/MASS e mesmos seeds),
porque a calibração oficial em série levaria ~2 dias no PC. Resultados e
auditoria: [`calibracao/`](calibracao/). É evidência **complementar**: não
substitui os gates `calibration-*-execution` do driver oficial.

## 5. Veredito e pendências

- **Técnico:** PASS — sem ERROR/WARNING; 3 NOTEs documentados; testthat
  2847/2847; build e tarball íntegros; win-builder R-release e macOS (arm64 +
  x86_64) com 3 NOTEs.
- **Perfil `--release-suite` oficial:** **NÃO CONCLUÍDO** —
  `execution.json`/`candidate.json` permanecem `IN_PROGRESS` (interrupção
  externa; `INTERRUPTED` só é gravado em KeyboardInterrupt). Estado de
  evidência: `PENDING_EVIDENCE`; **não é `NO_GO`**. `authorization: NONE`.
- **Pendente:** (i) log R-devel do win-builder; (ii) revisão humana dos 12
  critérios (`release-review-09E.csv`; nenhum `review-template.csv` foi
  emitido, pois o `dossier` não rodou); (iii) versão pública exige novo
  número e nova validação; (iv) R mínimo 4.1.0 e versões mínimas diretas
  continuam não validados; (v) auditoria visual completa.
