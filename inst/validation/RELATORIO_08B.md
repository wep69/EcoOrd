# EcoOrd 0.6.0.9051 | Subfase 08B

Continuação do escopo proposto na 08A. Protocolo de calibração prospectiva para CA, CCA, RDA Hellinger e dbRDA euclidiana, com população finita de seis perfis positivos, quatro espécies e três grupos ambientais. Alvos independentes por álgebra de momentos, com três autovalores CA e dois para cada método restrito. A dbRDA de pequenas distâncias usa soma de quadrados; divide-se por n-1 para o alvo de covariância, com verificação da escala e identidade amostral. Referência técnica: https://github.com/vegandevs/vegan/blob/master/R/dbrda.R (consulta 2026-12-15; conferir versão local) e https://vegandevs.github.io/vegan/reference/dbrda.html.

Desenhos: 48 sítios independentes; 12 clusters independentes de quatro sítios, grupo compartilhado, sinais independentes dentro do cluster; reamostragem por linhas como controle negativo. Intervalos percentil, básico e normal corrigido por viés nas mesmas réplicas. Registro de todas as tentativas externas, sementes, falhas, avisos, contagens e larguras; cobertura condicional, erro Monte Carlo, limites binomiais e limites de cobertura considerando falhas. Não há limiar automático de aceitação, nem inferência de cobertura de eixos individuais. Os p-valores incidentais dos ajustes de referência não são avaliados. A CA inclui toda a inércia, CCA/RDA/dbRDA somente a restrita; não comparar magnitudes entre escalas como se fossem um único alvo.

Execução local após instalar a candidata:

```powershell
Rscript inst/validation/calibrate_constrained_08B.R ../calibration08B 400 499 20261216 0.95
python inst/validation/run_local_validation.py --pkg . --output ../validacao08B --profile full --calibration-constrained
```

Para triagem rápida, usar M=2 e B=39 na chamada direta; não interpretar cobertura com esse tamanho. O protocolo completo tem 12 combinações método/desenho/esquema, 81 estratos de saída por tentativa, até 2.395.200 réplicas internas para M=400 e B=499. O tempo de execução dependerá da máquina. Não oferece retomada automática, mas preserva tentativas escritas. Sem alteração na API ou código R de produção. As 12 verificações algébricas independentes Python passaram; R indisponível, portanto testes nativos, cobertura EcoOrd, compilação e R CMD check não realizados. Não há calibração para totais de linha variáveis, zeros estruturais, grupos desiguais, restrições parciais, distâncias não euclidianas, BCa, dependência espacial/temporal ou tamanho de testes de permutação. Skills especializados e agentes independentes não empregados. Próxima 08C proposta: calibração dos testes por permutação sob nulidade e alternativas controladas, distinguindo delineamentos.
