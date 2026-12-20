# Nota de interrupção — execução `16_oficial_full` (dist5)

Data: 2026-12-20, 02:10 (America/Sao_Paulo).
Candidata: `dist5` (ZIP SHA-256 `b28b2eb3…386c3d`; fonte de 728 arquivos).
Tarball desta execução: `1aa50772…c24a60d` (2.965.828 bytes).

## Origem

Execução oficial nova, disparada pela tarefa agendada
`EcoOrd_Validacao_16_full` (criada pelo responsável; `run_16_full.cmd` em
`01_kit_externo/`), iniciada em 19/12 21:06:14 (America/Sao_Paulo) após a
interrupção da `15_oficial_full`. Mesma fonte dist5, mesmos argumentos do
perfil `full` (`--release-suite`, libs primária/secundária).

## Estado preservado em `16_oficial_full/run/`

- `static`: **PASS** (7/7 gates).
- `smoke`: **PASS** (14 PASS + 3 MANUAL).
- `primary`: PASS em source-inventory, editorial-09D-source,
  documentation-10C-source, preflight-10A-source, runtime-pair-10A, runtime,
  static-R, dependencies, install, installed-smoke, testthat (377 testes;
  2.847 passed; 0 failed; 0 error; 0 warning; 0 skipped), build,
  tarball-sha256 (`1aa50772…c24a60d`) e check (`R CMD check --as-cran`:
  **3 NOTEs, 0 ERROR, 0 WARNING**).
- Em andamento: `calibration-pcoa-08A` (M=1000, B=999, seed 20261215) —
  **14.985 de 36.000 linhas (41,6%)**:
  - `iid_separated` 9.000 linhas (1.000 outers completos);
  - `iid_tied` 5.985 linhas (665 outers completos);
  - `clustered_separated` não iniciado.
- Não executados: 08B–08E, scientific-integrity-09A, benchmark-09B (full),
  reference-09C (full), editorial-09D (full), cookbook, secondary, dossier.
- `execution.json` / `candidate.json`: permanecem `IN_PROGRESS`
  (interrupção externa).

## Encerramento

- Decisão do responsável (20/12 02:10): encerrar os testes longos, publicar
  o estado no GitHub e guardar os parciais.
- Tarefa agendada `EcoOrd_Validacao_16_full` **desabilitada**
  (`Disable-ScheduledTask`; estado `Disabled`), o que também impede o
  disparo das 23:59.
- Árvore de processos encerrada com `taskkill /PID 13132 /T /F` às 02:10:26
  (cmd `run_16_full.cmd` → candidate_10E.py → windows_runner_10B.py →
  run_local_validation.py → Rscript 18088). Verificado: nenhum Rscript/
  python remanescente. O log de console não recebeu a linha `EXIT=` porque o
  `cmd.exe` foi encerrado junto.

## Consequência

- `16_oficial_full` **não emite veredito** (nem GO nem NO_GO).
- Os gates técnicos executados passaram (mesmos resultados da 15).
- Parciais guardados em [`parciais/`](parciais/): 14.985 linhas de 08A
  (`16_oficial_full_08A_attempts.csv.gz`). **Não são evidência de gate**
  (auditoria exige M=1000 por célula); servem para referência/retomada.
