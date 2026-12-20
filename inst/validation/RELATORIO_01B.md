# EcoOrd 0.6.0.9002

## Subfase 01B. Identidade e delineamento

Base: ZIP 0.6.0.9001, sem remoção de arquivos do pacote ou de funções exportadas. Nova função EO_design_audit, documentada com Rd e exemplos. A API anterior continua disponível; entradas com identificadores explicitamente incompatíveis passam a ser recusadas.

### Achados e correções

- Alta: eo_validate_env verificava dimensão e NA, mas não identidade ou valores infinitos. Acrescentada validação de nomes e correspondência para RDA, CCA, CCA não linear, dbRDA, varpart e envfit. A ordem nunca é modificada automaticamente. IDs sequenciais ou Site1...SiteN podem ser posicionais; quando ambos os vetores contêm o mesmo conjunto em ordem diferente há erro. Sem identificadores informativos não se pode verificar a identidade.
- Alta: EO_test permitia encaminhar vetores de grupos ou estratos sem contrato comum. Checagens de tamanho, valores ausentes, nomes e disponibilidade de ao menos uma permutação não identidade dentro dos estratos. Mantel exige dimensões iguais e checa ordem dos rótulos; a variante parcial checa os três pares. Fórmula PERMANOVA com resposta simples e data fornecido recebe checagem prévia; expressões de resposta complexas continuam sob responsabilidade do motor e usuário. Grupos do CAP também validados.
- Alta: sample(members, length(members), replace=TRUE) pode amostrar 1:members quando members é um único inteiro positivo em R. Alterado para indexação por sample.int(length(members), ...). Estrato unitário permanece na amostra. Refits internos de CCA não linear recebem identificadores únicos de posições replicadas, sem mudar os índices sorteados.
- Média: dados comunitários e distâncias agora rejeitam nomes duplicados, vazios ou ausentes quando fornecidos; objeto dist precisa ter tamanho coerente com o vetor triangular.

### Delineamento e limitações

EO_design_audit distingue unidade experimental e observação, identifica unidades repetidas, aceita blocos, tempo ou coordenadas, retorna contagens e advertências. Não altera modelos nem fornece garantia de permutabilidade. A indicação unrestricted_rows_candidate não constitui certificação. Para blocos, verificar a randomização e a hipótese. Para parcelas subdivididas, medidas repetidas, conglomerados e dependência espacial, permutar linhas livremente ou reamostrar sítios dentro do bloco pode gerar pseudorrepetição. O bootstrap de estratos existente não é bootstrap de blocos inteiros. CAP e ordenações restritas ainda não possuem novo contrato inferencial dependente integrado; isso exige esquema específico, propagação a cada motor, e calibração. Nenhuma análise dependente foi validada.

### Exemplo diagnóstico

```r
library(EcoOrd)
EO_design_audit(paste0("S", 1:6), rep(1:3, each=2),
                design="repeated", time=rep(1:2, 3))
```

Exemplo escrito, não executado em R. O caso declara seis observações pertencentes a três unidades, não seis unidades independentes.

### Validação

Comparação estática de arquivos e exports; testes testthat novos para identidade, dimensões, grupos, delineamentos e singleton do bootstrap. R e Rscript indisponíveis, não houve parse por R, execução de testes, validação numérica, recompilação de vinhetas ou R CMD check. Cookbook histórico preservado e não reproduzido. Próxima etapa: contratos inferenciais e controle de permutações, incluindo número efetivo de permutações e restrições por hipótese. Não tratar este snapshot como release.
