# Subfase 04C

Versão candidata 0.6.0.9026, derivada de EcoOrd 0.6.0.9025 (04B).

## Entregas

- EO_environment_importance para RDA, dbRDA e CCA. A interface usa model.matrix, scores e os diagnósticos já existentes do vegan. Os escores nativos são preservados com escala zero e rótulos do motor. Correlações LC e WA ponderadas, cos² angular, parcelas quadráticas relativas por eixo e correlações parciais após remoção das condições são medidas descritivas. A contribuição absoluta de inércia dos preditores não é definida e recebe NA.
- Efeitos sequenciais armazenados e marginais armazenados ou solicitados explicitamente, com frações de inércia, valores-P, ajuste Holm/BH/BY opcional e EP Monte Carlo quando verificável. Não há nova inferência por padrão. O plano de permutação explícito deve respeitar o delineamento; não há certificação automática.
- Cinco blocos testthat, página de ajuda, vinheta com exemplos ecológico e agronômico simulado, matriz atualizada de aplicabilidade e script independente de verificação matemática.

## Verificações efetivas

Python: correlação ponderada 0,7462492069119364, erro frente à covariância ponderada 1,11e-16. Correlação parcial por projeção 0,5190272268302809, erro frente à fórmula analítica 1,11e-16. Erro de ortogonalidade residual 1,35e-16. Esses resultados verificam identidades no exemplo, não a execução da função R.

Validador estrutural: 59 exportações, 22 classes de tabela, 59 páginas Rd, exemplos e bibliografia sincronizada. R e Rscript não encontrados, retorno 2. Testes R e R CMD check pendentes.

## Decisões e limitações

As medidas ambientais são sensíveis à codificação de contrastes. Colunas do modelo e termos inferenciais não são a mesma unidade. A geometria de dbRDA considera somente eixos positivos, mas frações de inércia dos termos usam o total assinado do ajuste. Escores nativos podem incluir coeficientes das condições. A recuperação de matrizes do modelo depende da compatibilidade do motor instalado. A inferência marginal segue a hierarquia de termos do vegan. Não foi criada uma medida de importância preditiva por permutação, que exigiria uma função de perda, validação fora da amostra e um esquema de permutação defensável. Envfit suplementar, CCA não linear e outras classes não recebem o contrato ambiental desta subfase. EO_table, figuras, bootstrap e relatório integrado serão tratados em subfases posteriores. Os campos legados foram preservados. Não houve compilação dos PDFs ou vinhetas. Skills personalizados indisponíveis, procedimento manual equivalente aplicado.

## Documentação externa consultada

- https://vegandevs.github.io/vegan/reference/plot.cca.html
- https://vegandevs.github.io/vegan/reference/cca.object.html
- https://vegandevs.github.io/vegan/reference/goodness.cca.html
