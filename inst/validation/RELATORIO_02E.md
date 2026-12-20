# Subfase 02E | Autovetores espaciais e RDA parcial

Versão candidata 0.6.0.9012. Base: 0.6.0.9011 (02D). R e Rscript ausentes. Nenhuma execução de R, testes testthat, vinhetas ou R CMD check foi realizada.

## Escopo e decisões

- EO_dbmem usa adespatial::give.thresh e adespatial::dbmem, mantendo pesos e valores próprios do motor. Coordenadas cartesianas, unidades declaradas, uma localização distinta por sítio, limiar conectado e IDs em ordem. O rótulo de unidade não valida CRS. Distâncias densas têm custo quadrático de memória; não há suporte a coordenadas geográficas brutas, redes desconectadas, observações repetidas ou previsão.
- EO_spatial_screen calcula R² marginal e ajustado por autovetor mediante vegan::rda. Ranking exploratório, não seleção direta inferencial. Não altera o objeto nem escolhe automaticamente preditores. Evitar inferência confirmatória ingênua após seleção pelo próprio desfecho.
- EO_spatial_rda exige escolha explícita dos MEM, ambiente numérico (fatores codificados pelo usuário), posto conjunto completo e graus de liberdade residuais positivos. Utiliza cinco ajustes vegan::rda e vegan::varpart. Frações negativas preservadas. Frações puras podem ser testáveis sob delineamento adequado; compartilhada e residual não são isoladamente testáveis no procedimento ordinário. Não realiza testes de permutação: a hipótese de permutabilidade espacial não decorre do ajuste de MEM.
- I de Moran por espécie antes do ajuste e nos resíduos ambiental e conjunto é descritivo. Não há valores-P, multiplicidade ou erro Monte Carlo a reportar neste módulo. A redução do índice não prova independência. O índice é calculado com os mesmos pesos armazenados pelo motor. Para variáveis constantes, retorna NA.
- EO_plot_mem mostra somente locais observados, sem interpolação. Escala divergente comum, relação de aspecto 1:1, rótulos e texto alternativo em português/inglês. Sinais arbitrários e autovalores empatados podem alterar vetores individuais entre plataformas. Não interpretar a ordem como escala física exata.

## Referências verificadas para esta subfase

Dray, S.; Legendre, P.; Peres-Neto, P. R. (2006). Spatial modelling: a comprehensive framework for principal coordinate analysis of neighbour matrices (PCNM). Ecological Modelling 196, 483-493. https://doi.org/10.1016/j.ecolmodel.2006.02.015 (registro da editora consultado; referência já existente no BibTeX).

Interfaces consultadas:
- https://adeverse.github.io/adespatial/reference/give.thresh.html
- https://rdrr.io/cran/adespatial/src/R/dbmem.R
- https://vegandevs.github.io/vegan/reference/varpart.html
- https://rdrr.io/rforge/vegan/man/mite.html
- https://adeverse.github.io/adespatial/reference/mem.select.html (seleção inferencial não incorporada).

## Validação

Três blocos testthat novos, incluindo rejeição de entradas, comparação de espectro e subespaço com adespatial, Moran I por matriz densa e comparação da partição com diferenças de R² ajustado de vegan. Testes não executados. Script Python independente verifica a identidade do cálculo de Moran com pesos ilustrativos, sem executar o motor R. Conferir os logs estáticos JSON.

## Gates locais

1. Instalar versão candidata e adespatial; executar `testthat::test_local()` e `R CMD check --as-cran` com dependências opcionais.
2. Executar a nova vinheta ecológica e agronômica; conferir os objetos retornados por adespatial e vegan, a ordem das frações [a]-[d] e a exportação gráfica.
3. Repetir em grade regular, coordenadas reescaladas e autovalores empatados; comparar subespaços em vez de sinais individuais. Testar caso sem autovetores positivos.
4. Testar ausência de adespatial, coordenadas duplicadas, limiar inadequado, respostas constantes e preditores colineares. Inspecionar mapas e texto alternativo.
5. Em fase posterior, implementar seleção inferencial e validação espacial por hipótese, com controle de multiplicidade e calibração. Bootstrap, exportação integrada e relatórios gerais também pendentes.

Sem publicação ou certificação de versão. Documentos históricos e cookbook permanecem inalterados. Skills científicos personalizados não disponíveis conforme auditoria inicial; implementação manual. Não foi feito trabalho por agentes independentes.
