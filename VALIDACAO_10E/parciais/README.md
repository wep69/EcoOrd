# Resultados parciais — calibração 08A–08E (NÃO são evidência de gate)

Guardados em 20/12/2026 no encerramento da validação da candidata dist5.
A auditoria oficial (`scientific_review_09A.py --M 1000 --B 999`) exige
M=1.000 outers por célula e o inventário completo de 384 endpoints; nenhum
destes arquivos, isolado ou combinado, satisfaz esse critério. Servem para
referência e retomada futura.

Configuração comum: M=1000, B=999; seeds/nível: 08A `20261215`/0,95;
08B `20261216`/0,95; 08C `20261216`/0,05; 08D `20261217`/0,05;
08E `20261218`/0,05 (as mesmas dos scripts oficiais em
`inst/validation/calibrate_*.R`). R 4.6.2.

## Conteúdo

| Arquivo | Origem | Conteúdo | Linhas de dados |
|---|---|---|---:|
| `15_oficial_full_08A_attempts.csv.gz` | `15_oficial_full` (oficial, 19/12 14:26–21:05) | 08A: `iid_separated` 9.000; `iid_tied` 9.000; `clustered_separated` 3.222 (`cluster`) + 3.222 (`row_iid_negative_control`) = 358 outers completos | 24.444 |
| `16_oficial_full_08A_attempts.csv.gz` | `16_oficial_full` (oficial, 19/12 21:26–20/12 02:10) | 08A: `iid_separated` 9.000 (1.000 outers); `iid_tied` 5.985 (665 outers); `clustered` não iniciado | 14.985 |
| `colab_L4_v3_08A_parts.tar.gz` | harness paralelo Colab (L4, 12 vCPU; 20/12 04:31–05:10 UTC) | 24 partes `parts/part_02001_02025.csv` … `part_02576_02600.csv` → 08A `clustered_separated` i=2001..2600 (450 linhas cada; ambos os schemes) | 10.800 |
| `local_08B_parts.tar.gz` | harness paralelo local (7 workers; 19/12 21:20–22:10) | 7 partes `part_01001_01020.csv` … `part_01121_01140.csv` → 08B `clustered` i=1001..1140 (1.080 linhas cada) + `progress_snapshot.json` | 7.560 |
| `harness.tar.gz` | harness paralelo externo | `harness/worker.R`, `merge.R`, `orchestrator.py` | — |
| `tools.tar.gz` | utilitários locais | `sincronizar.py`, `colab_http.py`, `baixar_auditar.py` | — |
| `15_execution_snapshot.json`, `16_execution_snapshot.json` | `run/execution.json` das execuções oficiais no encerramento | `IN_PROGRESS` | — |
| `progress_snapshot_colab.json` | `progress.json` do orquestrador Colab (L4 v3) | 24/580 tarefas; 08A 24/120 | — |
| `progress_snapshot_local_08B.json` | `progress.json` do orquestrador local 08B no encerramento | 7/100 | — |
| `manifest.csv` | — | sha256, bytes, linhas e detalhe de cada arquivo | — |

### Contagens por célula (para conferência)

- **15 (08A):** `iid_separated`/`iid` outers 1..1000 (9 linhas cada);
  `iid_tied`/`iid` 1..1000; `clustered_separated`/`cluster` e
  `/row_iid_negative_control` 1..358. Todas as linhas com 21 campos; nenhuma
  linha truncada.
- **16 (08A):** `iid_separated`/`iid` 1..1000; `iid_tied`/`iid` 1..665.
- **Colab (08A):** `clustered_separated`/`cluster` e
  `/row_iid_negative_control` outers 1..600 (i=2001..2600).
  Casos de grupo ambiental ausente (`table(group)` com zero) falham rápido
  por desenho (`Missing environmental group`./`Missing positive reference
  eigenvalues.`); Isso é registrado em `status`/`reason`.
- **Local 08B:** `clustered`/`cluster` e `/row_iid_negative_control`
  i=1001..1140 (outers 1..140; 1080 linhas por bloco).

## Como retomar (harness paralelo no Colab)

1. Criar runtime (L4/A100, 12 vCPU), instalar dependências:
   `apt-get install -y r-cran-vegan r-cran-permute r-cran-ape r-cran-glmnet`
   (r2u; versões 2.7-8, 0.10-1, 5.8-1, 5.2), descompactar o ZIP dist5 e
   `R CMD INSTALL EcoOrd`.
2. Subir `harness.tar.gz` → `/content/ecoord_calib/harness/` e o ZIP →
   `/content/ecoord_calib/EcoOrd_dist5.zip`.
3. Extrair `colab_L4_v3_08A_parts.tar.gz` em
   `/content/ecoord_calib/out/calibration-pcoa-08A/parts/`.
   Opcional: extrair `local_08B_parts.tar.gz` em
   `out/calibration-constrained-08B/parts/` (mistura Windows/Linux; as
   diferenças numéricas são de última casa — decida se aceita).
4. `python3 -u harness/orchestrator.py --root /content/ecoord_calib
   --harness .../harness --out .../out --workers 12 --only 08A,08C,08D,08E`
   — o orquestrador **pula partes existentes** e funde (`merge.R`) ao
   completar cada estudo. Depois `--only 08B` (ou tudo de uma vez).
5. Sincronizar com `sincronizar.py` (baixa `parts/*.csv`, `progress.json`,
   arquivos finais) a cada ~10 min — protege contra perda do runtime (já
   ocorreu: ver `../calibracao/README.md`).
6. Ao final: `python3 inst/validation/scientific_review_09A.py <out>
   <review_out> --M 1000 --B 999` (auditoria de integridade; não é
   aprovação). Os gates `calibration-*-execution` do driver oficial
   continuam sendo necessários para o dossiê `--release-suite`.

## Limitações

- Os dados do Colab são de plataforma diferente (Linux) da execução oficial
  (Windows); mesmas funções e seeds, diferenças numéricas de última casa.
- A execução `16_oficial_full` e a `15_oficial_full` não concluíram o
  `--release-suite`; o dossiê (`release_audit_09E.py`) não foi gerado e
  `authorization` permanece `NONE`.
- A tentativa anterior no Colab (A100) perdeu 08A 116/120 + 08B 5/100 por
  desaparecimento do runtime sem sincronização; por isso os parciais aqui
  são apenas os que estavam baixados/sincronizados.
