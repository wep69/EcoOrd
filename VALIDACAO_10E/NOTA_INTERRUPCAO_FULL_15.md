# Nota de interrupção — execução `15_oficial_full` (dist5)

Data: 2026-12-19, ~14:26 (America/Sao_Paulo).

## Motivo

O ambiente/aplicação foi reiniciado e atualizado ("Code Mode catalog updated")
enquanto o `primary` rodava a calibração PCoA (`calibrate_pcoa_08A.R`).
Os processos ligados ao shell em segundo plano foram encerrados
(`execution.json` permaneceu `IN_PROGRESS`; `candidate.json` idem).
Não é falha da candidata: `static` PASS, `smoke` PASS e `primary` já havia
passado `testthat`, `build`, `tarball-sha256` (`9c8ec1f8…`) e `check`
(`Status: 3 NOTEs`).

## Estado parcial preservado em `15_oficial_full/`

- calibration-pcoa-08A iniciada (arquivo `attempts.csv` parcial);
- nenhum processo R remanescente após o reinício.

## Consequência

Nenhuma evidência parcial é reaproveitada. Nova execução integral
(`16_oficial_full`) foi iniciada em processo **desacoplado** do shell
(Tarefa Agendada do Windows) para não ser derrubada em reinícios do harness.
