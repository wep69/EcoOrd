# Calibração científica complementar (harness paralelo) — parcial, encerrada

Tentativa de obter a evidência científica 08A–08E (M=1000, B=999) mais rápido
que a execução oficial em série (~2,5–3 dias em 1 núcleo), com um harness
**externo** no Google Colab (12 vCPU), usando as mesmas funções, seeds e
contrastes dos scripts oficiais `inst/validation/calibrate_*.R`.

**Estado: PARCIAL / ENCERRADA em 20/12/2026 02:10 (America/Sao_Paulo), a
pedido do responsável.** Não houve auditoria `scientific_review_09A.py`
(inventário incompleto: ela exige 384 endpoints com 1.000 outers por célula).
Esta evidência é **complementar** e nunca substituiu os gates oficiais
`calibration-*-execution`.

## O que foi feito (cronologia)

| Hora (local) | Fato |
|---|---|
| 19/12 21:19 | Runtime Colab **A100** criado; instalação (R 4.6.2, r2u: vegan 2.7.8, ape 5.8.1, permute 0.10.1, glmnet 5.2, ggplot2 4.0.5), EcoOrd 0.6.0.9064 do ZIP dist5. Smoke M=2 (5 estudos, B=39) validou o harness: os 5 passaram em `scientific_review_09A.py --M 2 --B 39` (PASS_INTEGRITY). |
| 21:19–21:20 | Orquestrador: 08A,08C,08D,08E (580 tarefas, 12 workers). |
| 22:10 | 08B local (7 workers, 7/100 blocos) interrompido a pedido (liberar CPU); 08B reiniciado no Colab às 22:11 (12 workers). |
| 22:11–00:58 | A100: 08A 116/120 blocos (40 clustered + 76 iid) e 08B 5/100 blocos. |
| **00:58** | **Runtime A100 desapareceu** (`list_runtimes` vazio; `get_runtime` → "Requested entity was not found"). Sem download incremental, **perdidos** 08A 116/120 e 08B 5/100. |
| 01:01–01:28 | Runtime **L4** #2: criado e configurado; perdido antes de concluir qualquer bloco. |
| 01:29–02:10 | Runtime **L4** #3: 08A 24/120 blocos (10.800 linhas) concluídos e **sincronizados** para o PC local. |
| 02:10 | Encerramento a pedido do responsável: runtime excluído; parciais preservados. |

- Dependências/versões idênticas às do ambiente primário (mesmo R 4.6.2).
- O harness está em `../parciais/harness.tar.gz`; os dados parciais em
  `../parciais/` (ver `README.md` de `parciais` para contagens e como
  retomar).
- Notas operacionais locais (fora do repositório):
  `06_relatorios/NOTA_08B_LOCAL_INTERROMPIDO.md`,
  `06_relatorios/NOTA_COLAB_RUNTIME_PERDIDO.md`.

## Lições para a retomada

1. **Sincronizar sempre** (`sincronizar.py`, cada ~10 min) — o runtime Colab
   pode desaparecer sem aviso (perdemos ~3h40 de A100 por não sincronizar).
2. O harness é retomável: partes já baixadas podem ser reenviadas para
   `out/<estudo>/parts/`; o orquestrador pula o que existe.
3. O gargalo é o 08B (100 blocos; `clustered` = 6.500–9.500 s/bloco sob 50%
   de CPU; ~3.200–4.800 core-s); 08A ≈ 40 blocos clustered×1.120 core-s +
   80 iid×~600 core-s.
4. Ao final, rodar `scientific_review_09A.py --M 1000 --B 999` — só
   integridade; a revisão científica e os gates oficiais continuam manuais.
