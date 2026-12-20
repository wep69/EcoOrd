# EcoOrd 0.6.0.9047 | Subfase 07C

Nova interface EO_bootstrap_interval para estatísticas armazenadas, com intervalos percentis, básicos, normais corrigidos por viés e BCa. O argumento type de EO_bootstrap passa a aceitar basic e normal_bias_corrected; normal histórico permanece inalterado. Os limites adicionais ocupam lower e upper, sem modificar as colunas históricas. Cenários nulos não recebem correção de viés nem intervalo básico. BCa histórico deixa de remover exclusões ausentes e rejeita polos da transformação. O BCa da nova interface exige jackknife completo e identificação de unidades independentes fornecidos pelo usuário; não realiza reajustes nem confirma o delineamento. BCa automático para delineamentos explícitos permanece indisponível. Escores de sítios omitidos no jackknife não recebem BCa quando há exclusões ausentes.

## Precisão e calibração

Quantis tipo 7, contagens efetivas, viés, erro padrão, terceiro momento central padronizado pela DP amostral, erro Monte Carlo do viés e limites binomiais de postos de quantis. Os limites são condicionais à aceitação das réplicas e, no BCa, às probabilidades ajustadas fixas. Infinitos indicam caudas não resolvidas. Bonferroni opera sobre a família completa declarada, sem garantia de cobertura se os intervalos marginais forem mal calibrados. Não há seleção automática nem truncamento dos limites. Para estatísticas de EO_metric_bootstrap, usar todas as linhas de draw_values; para EO_bootstrap, reintroduzir as tentativas ausentes a partir da auditoria antes de chamar a nova interface.

Simulação Python independente (semente 20261215, 600 conjuntos por distribuição, n=30, B=999, cobertura nominal 95%). Coberturas normal/exponencial: percentil 94,33%/91,67%; básico 94,17%/90,17%; normal corrigido 94,50%/91,17%; BCa 94,17%/93,00%. Erros Monte Carlo da cobertura no JSON. Não demonstra superioridade universal nem calibração das ordenações. Verificação binomial de postos para quantil 0,025 com 20, 999 e 2000 réplicas. Referência metodológica: documentação boot.ci, https://search.r-project.org/CRAN/refmans/boot/html/boot.ci.html.

## Validação

Inventário estrutural aprovado; R e Rscript ausentes. Cinco blocos de testes adicionados, não executados. Conferir os testes anteriores de BCa após alteração conservadora da admissibilidade. Nenhuma dependência R nova. Validação final no PC local, incluindo cobertura para cada método e delineamento, e revisão das réplicas inválidas. Procedimentos implementados e revisados manualmente.
