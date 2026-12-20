# Relatório final de validação — EcoOrd 0.6.0.9064 (candidata dist5)

Encerramento: 2026-12-20, 02:10 (America/Sao_Paulo).

**Decisão do responsável:** encerrar os testes longos (não são passo obrigatório),
publicar o estado no GitHub e guardar os resultados parciais para o futuro.
As execuções longas em andamento (`16_oficial_full` e o harness do Colab)
foram interrompidas nesse horário; a tarefa agendada
`EcoOrd_Validacao_16_full` foi **desabilitada**.

## 1. Veredito

| Bloco | Resultado |
|---|---|
| Validação técnica (`R CMD check --as-cran`, testthat, build, instalação, smoke) | **PASS** — 3 NOTEs, 0 ERROR, 0 WARNING; testthat 2.847/2.847 |
| win-builder R-release (R 4.6.2, x86_64-w64-mingw32) | **3 NOTEs**, 0 ERROR, 0 WARNING |
| win-builder R-devel | submetido; log não capturado (e-mail ao Maintainer) |
| macOS GitHub Actions (arm64 + x86_64, R 4.6.2) | **3 NOTEs**, 0 ERROR, 0 WARNING em ambos |
| Perfil oficial `--release-suite` (calibração 08A–08E, benchmark, reference, editorial, cookbook, secondary, dossier) | **NÃO CONCLUÍDO** — interrompido em 08A; parcial; **PENDING_EVIDENCE** (não é NO_GO) |
| Revisão humana dos 12 critérios / autorização | **pendente** — `authorization: NONE`; `review-template.csv` não emitido (dossiê não rodou) |

**Conclusão:** a candidata dist5 está **tecnicamente validada** (sem ERROR nem
WARNING; NOTEs documentados). A validação científica prospectiva (08A–08E) e
os demais gates do `--release-suite` **não foram concluídos**; nenhum veredito
de aprovação científica é declarado. Não há `NO_GO`: o estado é
`PENDING_EVIDENCE`.

## 2. Identidade (verificada)

| Item | Valor |
|---|---|
| Candidata | `dist5` — fonte `fonte5/EcoOrd`, 728 arquivos |
| ZIP `EcoOrd_0.6.0.9064_10E.zip` | 2.679.959 bytes; SHA-256 `b28b2eb3…386c3d` |
| Manifesto | SHA-256 `e17fafec…fa4e2` |
| Tarball oficial (15_oficial_full) | 2.965.828 bytes; SHA-256 `9c8ec1f8…5921c1` = enviado ao win-builder e ao macOS |
| Tarball da execução 16 | 2.965.828 bytes; SHA-256 `1aa50772…c24a60d` — difere do `9c8ec1f8…` apenas em 3 arquivos de metadados de build (`DESCRIPTION` `Packaged:` e duas vinhetas HTML); 915/915 arquivos do tarball idênticos, exceto esses 3; fonte de 728 arquivos idêntica |
| `source-inventory` | PASS — 87 exports, 22 classes de tabela, 84 páginas Rd |

## 3. O que foi executado e passou

### 3.1 `15_oficial_full` (19/12 14:11 → 21:05; interrompida em 08A a 67,9%)

- `static`: PASS (7/7 gates).
- `smoke`: PASS (14 PASS + 3 MANUAL; inclui reference-09C e editorial-09D).
- `primary`: PASS em source-inventory, editorial-09D-source,
  documentation-10C-source, preflight-10A-source, runtime-pair-10A, runtime,
  static-R, dependencies, install, installed-smoke, **testthat (377 testes;
  2.847 passed; 0 failed; 0 error; 0 warning; 0 skipped)**, build,
  tarball-sha256 e **check (`R CMD check --as-cran`: Status 3 NOTEs; 0 ERROR;
  0 WARNING)**.
- Interrompida durante `calibration-pcoa-08A`: 24.444 linhas de 36.000
  (67,9%) — ver [`NOTA_INTERRUPCAO_FULL_15.md`](NOTA_INTERRUPCAO_FULL_15.md).
- `secondary`, `dossier`: não executados.

### 3.2 `16_oficial_full` (19/12 21:06 → 20/12 02:10; interrompida em 08A a 41,6%)

Execução oficial nova, disparada pela tarefa agendada
`EcoOrd_Validacao_16_full` (mesma fonte dist5), após a interrupção da 15.

- `static`: PASS; `smoke`: PASS (14 PASS + 3 MANUAL).
- `primary`: PASS nos mesmos gates até `check` (testthat 377/2.847/0; build;
  check 3 NOTEs; 0 ERROR; 0 WARNING).
- Interrompida durante `calibration-pcoa-08A`: **14.985 linhas de 36.000
  (41,6%)** — ver [`NOTA_INTERRUPCAO_FULL_16.md`](NOTA_INTERRUPCAO_FULL_16.md).
- `secondary`, `dossier`: não executados.

### 3.3 Evidências externas (tarball `9c8ec1f8…`)

- **win-builder R-release**: Status 3 NOTEs (0 ERROR, 0 WARNING) —
  [`winbuilder/check-winbuilder-R-release-dist5.txt`](winbuilder/check-winbuilder-R-release-dist5.txt).
- **win-builder R-devel**: submetido (HTTP 200); **log pendente** (chega por
  e-mail ao Maintainer).
- **macOS GitHub Actions** (`macos-15` arm64 e `macos-15-intel` x86_64):
  3 NOTEs, 0 ERROR, 0 WARNING em ambos —
  [`macos/RESULTADO_MACOS_dist5.md`](macos/RESULTADO_MACOS_dist5.md).

### 3.4 Os 3 NOTEs (idênticos no local, win-builder e macOS)

1. CRAN incoming feasibility — `New submission`; `Version contains large
   components (0.6.0.9064)`; duas URLs CRAN não canônicas em `inst/doc`.
2. `Rd line widths` — `\usage` > 90 caracteres em `EO_ordination_3d.Rd` e
   `EO_table.Rd`.
3. `Examples > 5 s` (local) / `> 10 s` (win-builder) — `EO_cca_compare`
   (10,6 s local; 22,6 s win-builder) e `EO_cca_nonlinear` (7,3 s; 15,1 s).

Não houve ERROR nem WARNING; testthat sem skips. `--run-donttest`, rebuild
de vinhetas, manuais PDF/HTML: OK.

### 3.5 Pré-checagem do ambiente secundário (não é o estágio oficial)

`run_local_validation.py --profile smoke --reference-check` com
`libs-secundaria`: 12 PASS + 2 MANUAL. Versões distintas em relação ao
primário: `permute` 0.9-10 (vs 0.10-1) e `ggplot2` 4.0.0 (vs 4.0.5).

## 4. O que NÃO foi concluído

- `calibration-pcoa-08A` (67,9% na 15; 41,6% na 16) e
  `calibration-{constrained,permutation,dispersion,geometry}` (08B–08E):
  nenhuma das cinco calibrações foi concluída.
- Tentativa de calibração complementar no Colab (harness paralelo externo):
  **parcial** — ver [`calibracao/README.md`](calibracao/README.md).
  - Runtime A100 (00:08–03:58 UTC): 08A 116/120 blocos + 08B 5/100 blocos;
    **perdidos** quando o runtime desapareceu (sem download incremental na
    época).
  - Runtime L4 (04:00–04:28 UTC): perdido antes de qualquer conclusão.
  - Runtime L4 (04:28–05:10 UTC): 08A 24/120 blocos (10.800 linhas), **baixados
    e preservados**; runtime encerrado pelo responsável.
  - A auditoria `scientific_review_09A.py` **não foi executada** (inventário
    incompleto: 384 endpoints exigidos).
- `scientific-integrity-09A`, `benchmark-09B` (full, 141 tentativas),
  `reference-09C` (full), `editorial-09D` (full), `cookbook-*`, `secondary`
  (estágio oficial), `dossier` (`release_audit_09E.py`, `evidence.json`,
  `review-template.csv`): não executados.
- Validação de R mínimo 4.1.0 e versões mínimas diretas; auditoria visual
  completa.

## 5. Resultados parciais guardados

Pasta [`parciais/`](parciais/) — **não são evidência de gate** (auditoria exige
M=1000 por célula); servem para retomada e referência futura.

| Arquivo | Conteúdo | Linhas |
|---|---|---|
| `15_oficial_full_08A_attempts.csv.gz` | 08A da execução 15 (iid_separated 9.000; iid_tied 9.000; clustered 3.222+3.222 = 358 outers completos) | 24.444 |
| `16_oficial_full_08A_attempts.csv.gz` | 08A da execução 16 (iid_separated 9.000; iid_tied 5.985 = 665 outers) | 14.985 |
| `colab_L4_v3_08A_parts.tar.gz` | 24 partes de 08A do Colab (clustered i=2001..2600, 450 linhas cada) | 10.800 |
| `local_08B_parts.tar.gz` | 7 partes de 08B (clustered i=1001..1140, 1.080 linhas cada) do harness local | 7.560 |
| `harness.tar.gz` / `tools.tar.gz` | harness paralelo (worker/merge/orchestrator) e utilitários de sincronização | — |
| `*_execution_snapshot.json`, `progress_snapshot_*.json` | estado das execuções no encerramento | — |
| `manifest.csv` | sha256 e bytes de cada arquivo | — |

Diagnósticos (não evidência): pilotos M=1 de 08B–08E e benchmark smoke
20/20 em `17_colab_calib/` (local, fora do repositório), e
`16_pilotos_tempo/` (local).

## 6. Como retomar (quando houver tempo)

1. **Caminho oficial:** nova execução do kit (`candidate_10E.py run --profile
   full --output <novo_diretorio>`) — o driver não retoma; a estimativa é
   ~2,5–3 dias em 1 núcleo (08A ~8 h; 08B 26–35 h; 08C 4,5–8 h; 08D 7–10 h;
   08E 10–14 h; benchmark ~1–2 h). Os parciais acima **não** substituem gates.
2. **Harness paralelo no Colab** (evidência complementar): subir `harness/` e
   o ZIP dist5 ao runtime, instalar via `r2py`/r2u
   (`r-cran-vegan r-cran-permute r-cran-ape r-cran-glmnet`), reinstalar EcoOrd
   (`R CMD INSTALL`), copiar as partes de `colab_L4_v3_08A_parts.tar.gz` para
   `out/calibration-pcoa-08A/parts/` (o orquestrador pula o que existe),
   iniciar `orchestrator.py --only 08A,08C,08D,08E --workers 12`, sincronizar
   (`sincronizar.py`) a cada ~10 min; depois `--only 08B`; por fim
   `scientific_review_09A.py <out> <review_out> --M 1000 --B 999`.
   O harness usa as mesmas funções/seeds das calibrações oficiais, mas é
   **externo** (não produz os gates `calibration-*-execution`).
3. Após 08A–08E: benchmark, reference, editorial, cookbook, secondary e
   dossier; revisão humana dos 12 critérios; versão pública exige novo
   número e nova validação.

## 7. Pendências

- Log R-devel do win-builder (e-mail ao Maintainer).
- Concluir a calibração científica e o `--release-suite` (quando desejado).
- Revisão humana dos 12 critérios (`authorization: NONE`).
- Versão pública: novo número; R mínimo 4.1.0 não validado.
