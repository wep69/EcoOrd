# Subfase 03A. Interpretação científica bilíngue

Versão candidata 0.6.0.9017. Base: ZIP 0.6.0.9016 da subfase 02I. Nenhum motor numérico anterior foi alterado. A API ganhou EO_interpret, com 25 contratos de interpretação (22 classes da matriz de capacidades mais EO_test, EO_envfit e EO_cca_compare). A função usa métricas e testes armazenados, preserva valores numéricos, separa valores-P brutos e ajustados, apresenta EP Monte Carlo apenas na escala bruta e identifica a procedência da contagem. A comparação com alpha é nominal, não uma nova decisão. Identificadores de hipóteses e códigos estáveis não são traduzidos. O idioma padrão é o armazenado ou inglês. O limite max_rows restringe apenas a narrativa.

## Decisões e limitações

* Não calcular R² ajustado para CCA a partir de uma proporção de inércia; o adaptador atual não o armazena. A etapa 03C deverá tratar o estimando e a reprodutibilidade da estimação.
* EO_varpart usa o número solicitado na versão de origem; a nova interpretação sinaliza essa origem e omite EP não verificável. O motor subjacente ainda requer correção. EO_envfit informa contagem gerada, não válida por variável; o EP é condicional. IndVal, SIMPER e PIT-trap também possuem limitações de auditoria próprias. Os testes de quarto canto preservam as contagens por componente, não uma contagem agregada artificial.
* Não reestimar testes, não selecionar eixos, não inferir causalidade, não atribuir inércia clássica a NMDS ou GLLVM. A classificação detalhada de stress, retenção de eixos, gradientes, inércia parcial, guia de decisão, bootstrap e relatório integrado ficam para subfases posteriores. O resumo de métricas é inicial, não exaustivo. O objeto original permanece fonte das tabelas completas.
* Exemplos e cinco blocos de testes preparados, não executados. R e Rscript ausentes. Não houve validação sintática em R, execução de testthat, R CMD check, calibração, nem renderização das vinhetas/PDFs. Não houve publicação ou alteração em GitHub. Skills científicos personalizados não disponíveis na auditoria inicial; procedimentos realizados diretamente sobre a fonte.

## Validação local

Executar inst/validation/run_local_validation.py com --profile full e diretório de saída novo. O perfil smoke incorpora comparação das métricas nos dois idiomas. Revisar todos os testes de test-interpret.R, inclusive os fixtures sintéticos e o exemplo real dune. Ampliar comparação de todas as classes com ajustes efetivos durante a etapa final; cobertura do registro de textos não equivale à execução das 25 rotas.
