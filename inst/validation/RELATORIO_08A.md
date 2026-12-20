# EcoOrd 0.6.0.9050 | Subfase 08A (escopo retomado)

O plano histórico exato da fase 08 não foi recuperado. Esta subfase foi definida a partir da pendência explícita de calibração por método e delineamento no relatório 07E. Não há alteração no código R de produção nem nova API exportada.

Protocolo local para PCoA euclidiana: autovalores ordenados da covariância populacional de três variáveis lognormais independentes entre colunas; 48 observações, espectros (4,2,1) e (4,4,1), e 12 grupos independentes de quatro observações com correlação latente 0,65. Controle negativo: reamostragem de linhas em dados agrupados. Comparação de intervalos percentil, básico e normal corrigido por viés em mesmas réplicas. O tamanho amostral é constante em todos os sorteios; os autovalores do Gram são divididos por n-1. Registra todas as tentativas externas, sementes, motivos, avisos, refits aceitos e parciais, contagens efetivas, larguras, cobertura condicional, IC binomial da cobertura simulada, MCSE e limites de cobertura considerando resultados não resolvidos. Não há teste automático de aprovação, comparação pareada formal ou alegação de cobertura de escores/eixos individuais. Empates são cenário não regular.

Execução no PC local após instalação da candidata:

```powershell
Rscript inst/validation/calibrate_pcoa_08A.R ../pcoa-calibration 400 499 20261215 0.95
```

Alternativamente, `python inst/validation/run_local_validation.py --pkg . --output ../validacao08A --profile full --calibration-pcoa` integra execução opt-in e revisão manual; sem a opção, a simulação longa não é executada. Para teste rápido, M=2 e B=39 (não adequado para conclusão de cobertura). M=400 e B=499 são valores iniciais, não certificação de precisão; a cobertura nominal 0,95 tem MCSE aproximado de 0,011 com 400 tentativas válidas. Aumentar M e B conforme precisão desejada. A saída em CSV registra tentativas externas progressivamente, mas não oferece retomada automática.

Verificação independente Python: nove verificações de álgebra, momentos, dependência e denominadores. Não constitui teste do código R. R e Rscript não disponíveis. Dois blocos testthat, compilação da vinheta v52, calibração empírica EcoOrd e R CMD check pendentes. Outros métodos, distâncias não euclidianas, grupos desiguais, BCa e dependência espacial não cobertos por este protocolo. Não declarar aprovação científica a partir da execução do script ou de verificações independentes. Não foram empregados agentes independentes nem skills especializados indisponíveis.
