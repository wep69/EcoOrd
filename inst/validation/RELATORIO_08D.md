# EcoOrd 0.6.0.9053 | Subfase 08D

Protocolo prospectivo de calibração conjunta PERMANOVA/PERMDISP em coordenadas gaussianas euclidianas independentes, com três dimensões, deslocamento 0 ou 1 e razão de desvios-padrão 1 ou 2. Três alocações (18,18), (24,12), (12,24); quatro combinações centroide/mediana e ajuste de viés. 48 células conjuntas, 96 marginais. A PERMANOVA repetida por configuração é uma verificação de integração, não evidência independente. A hipótese de dispersão diz respeito às distâncias médias ao centro, não à igualdade de toda a covariância. Com dispersões distintas, a rejeição da PERMANOVA não é classificada como erro tipo I específico de localização. Não se emprega PERMDISP como pré-teste.

Referências: documentação e fonte do vegan, https://vegandevs.github.io/vegan/reference/betadisper.html e https://raw.githubusercontent.com/vegandevs/vegan/master/R/permutest.betadisper.R ; Anderson (2006), https://doi.org/10.1111/j.1541-0420.2005.00440.x. Referência independente de F e permutação dos resíduos; no caso da mediana, a geometria é fornecida pelo motor e não validada independentemente. Conferir versão instalada. Registro incremental, sem retomada automática; intervalos binomiais e limites sobre tentativas não resolvidas, sem limiar automático de aprovação.

```powershell
Rscript inst/validation/calibrate_dispersion_08D.R ../calibration08D 400 499 20261217 0.05
python inst/validation/run_local_validation.py --pkg . --output ../validacao08D --profile full --calibration-dispersion
```

Triagem M=2, B=39; padrão M=400, B=499 (19.200 pares de testes). Comparações pareadas descritivas. Não abrange dependência, distâncias não euclidianas, contagens, anisotropia ou outros padrões de heterogeneidade. Código de produção e API preservados. R indisponível, teste nativo, calibração, compilação e R CMD check pendentes. Não foram usados agentes independentes ou skills especializados indisponíveis.

Próxima subfase proposta: 08E, calibração de distâncias não euclidianas e sensibilidade às correções de autovalores negativos.
