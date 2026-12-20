# EcoOrd 0.6.0.9004

## Subfase 01D. Correção do CAP de grupos

Base: ZIP 0.6.0.9003 (01C). API pública preservada; nenhuma exportação nova. CAP é distinto de dbRDA, correspondência canônica e correlação canônica. O artigo de Anderson e Willis também descreve CAP para associação contínua, mas EO_cap mantém apenas a variante de grupos.

### Achados e decisões

1. Alta: com m fixo, o nulo da classificação maximizava a acurácia sobre todas as dimensões. Agora usa exclusivamente m fixo. Com m selecionado, classificação e traço usam a dimensão selecionada em cada permutação, pelo mesmo critério e desempate do observado.
2. Alta: os quadrados dos valores singulares de MASS::lda (método moment) são razões de quadrados médios. Para obter raízes H/E é necessário multiplicá-los por (G-1)/(n-G). A transformação anterior estava incorreta. O código agora calcula correlações canônicas por valores singulares do produto das bases ortonormais de coordenadas centradas e indicadores de grupos. A soma de seus quadrados equivale ao traço de Pillai. Mantém MASS para escores e classificação. O denominador de inércia de PCoA usa somente autovalores positivos, sem cancelamento pelos negativos.
3. Alta: limite dimensional n-G-1, controle de posto dentro dos grupos e nas dobras LOO pela alavancagem da matriz de resíduos. Tolerância numérica sqrt(eps); rejeição de dimensões inválidas e registro do motivo. Empate de posterior resolvido pelo primeiro nível do fator. Esses critérios podem alterar resultados históricos e precisam de validação em R.
4. Alta: plano explícito de permutação aceito; a ordem dos sítios é verificada. Para permutações numéricas, o mecanismo original de sorteio de índices é mantido. O denominador é o total gerado quando todas as estatísticas são válidas; se alguma falhar, o teste correspondente é NA, não se conta falha como não excedência e não se condiciona a inferência ao sucesso. Enumeração completa válida tem erro Monte Carlo zero; amostragem usa aproximação binomial com p corrigido. A planificação não certifica permutabilidade científica.
5. Alta: p paramétrico de Pillai é suprimido se m foi selecionado ou há um plano explícito. Para m fixo e permutações numéricas, só é interpretável sob os pressupostos clássicos. LOO é condicional à PCoA e seleção dimensional de dados completos; não é validação preditiva externa, nem validação aninhada.
6. Média: campos de auditoria adicionados, ambas as incertezas exibidas no print e relatório, histórico do cookbook preservado. Novos testes e critérios locais documentados; manuais Rd ajustados manualmente junto de roxygen, regeneração pendente.

## Evidência independente

O exemplo em Python com 20 observações simuladas, quatro grupos e três coordenadas confirma traço por bases ortonormais = 0.9505439954664913; traço de Pillai por matrizes = 0.9505439954664912; raízes H/E corrigidas = 0.9505439954664916. A fórmula antiga com raízes de MASS sem correção resulta em 1.4968460976113442. Diferença entre os dois cálculos corretos = 1.11e-16. Não é execução de R nem evidência de calibração inferencial. O script reproduzível acompanha o relatório.

## Referências consultadas

* Anderson e Willis (2003), DOI 10.1890/0012-9658(2003)084[0511:CAOPCA]2.0.CO;2. Artigo original consultado via Wiley (resumo e metadados).
* MASS, código de lda.default, https://rdrr.io/cran/MASS/src/R/lda.R (fatores de normalização e posterior LOO).
* BiodiversityR, documentação de CAPdiscrim, https://search.r-project.org/CRAN/refmans/BiodiversityR/help/CAPdiscrim.html (escopo de CAP de grupos).

## Limitações

R e Rscript indisponíveis. Nenhum teste R, R CMD check, exemplo ou vignette foi executado. Não se garante reprodução dos resultados antigos; há mudanças intencionais na inferência, correlações, tolerância e variância. As dependências e as versões mínimas não foram reavaliadas nesta subfase. O ajuste PCoA global e calibração sob hipótese nula, bootstrap CAP e validação preditiva aninhada permanecem pendentes. Os resultados congelados 0.6.0 não representam a nova versão. Próxima subfase proposta: 01E, inferência da correspondência canônica não linear.
