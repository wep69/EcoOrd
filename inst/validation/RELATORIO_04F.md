# EcoOrd 0.6.0.9029 | Subfase 04F

## Escopo e implementação

Duas novas interfaces: `EO_metric_bootstrap()` e `EO_metric_bootstrap_plot()`. Os motores vegan e ape continuam responsáveis pelo ajuste; as métricas são recalculadas pelas interfaces existentes. Não foram alteradas as funções históricas de bootstrap, os ajustes originais, o NAMESPACE anterior ou as dependências. Foram acrescentadas duas exportações. Não há novos testes de permutação nos reajustes.

Cobertura candidata: contribuições absolutas, relativas, coordenadas e cos² das espécies em CA, RDA e CCA; projeções suplementares e R² selecionado (inclusive ajustado) em PCoA, NMDS e dbRDA; associações LC/WA e parciais em RDA, CCA e dbRDA. Intervalos por sítio, CAP, DCA, CCA não linear e modelos latentes não têm contrato nesta subfase. A base completa deve manter seu posto para cos² e frações direcionais; isto pode impedir intervalos na PCoA com reposição.

## Reamostragem e alinhamento

O usuário declara o delineamento com `EO_design_audit()`. Sorteios de pares por linhas independentes, dentro de blocos fixos com linhas independentes, ou por grupos inteiros independentes (incluindo medidas repetidas). Grupos inteiros não são decompostos em linhas independentes. Delineamentos espaciais, cruzados e combinações de blocos com grupos requerem outra estratégia. O desenho não certifica independência, e o bootstrap de pares não substitui o teste de randomização nem o bootstrap residual de desenho fixo.

Os eixos espectrais preservam a ordem e os autovalores: o sinal é corrigido pela correlação com o eixo correspondente. A rotação Procrustes é apenas diagnóstica, sem misturar eixos de inércias distintas. Correspondências fracas ou ambíguas, perda de eixos e autovalores próximos são rejeitados. No NMDS há alinhamento ortogonal da configuração completa, sem dilatação e condicionado à orientação de referência; a melhor solução precisa ser repetida. Os limites padrão de similaridade (0,7) e distância relativa de autovalores (0,05) são heurísticos configuráveis, não testes calibrados. Reajustes com fórmulas simples verificam posto, colunas reconstruídas e codificação dos contrastes.

## Incerteza e rastreabilidade

Intervalos percentis marginais condicionais às réplicas válidas; padrão B=999, cobertura-alvo 95%, pelo menos 20 valores finitos e 80% das tentativas. Não são simultâneos nem calibrados após seleção. A frequência Top N usa denominador separado, exigindo todos os competidores finitos da referência em cada réplica. Empates exatos incluídos. Falhas não são substituídas. Há registro de índices, avisos, causas, similaridade e métricas por tentativa. Os pontos do gráfico são os valores originais e os intervalos ausentes não são representados como zeros. `EO_save_plot()` é a rota de exportação.

## Verificação

A verificação matemática independente em Python examinou 1.000 sorteios por esquema, preservação integral dos grupos e tamanhos fixos dos blocos, alinhamento sem dilatação e denominadores de valores/rankings distintos. Foram escritos sete blocos testthat, com verificações de desenho, sinais, rotação, denominadores, repetibilidade, reajuste restrito e recuperação da geometria com sorteio identidade. O validador local recebe uma verificação de fumaça adicional. R não foi encontrado; nenhum teste R, renderização, cobertura empírica, compilação de vinheta ou R CMD check foi executado. Os skills científicos personalizados não constavam do catálogo consultado; os procedimentos foram aplicados manualmente. Validação de desempenho e de cobertura deve ocorrer no PC local, com atenção à seleção das réplicas válidas, raridade e poucos grupos independentes.

## Fontes de implementação

- Documentação vegan, Procrustes Rotation of Two Configurations and PROTEST: https://vegandevs.github.io/vegan/reference/procrustes.html
- Documentação vegan, Result Object from Constrained Ordination: https://vegandevs.github.io/vegan/reference/cca.object.html
- R Journal, Bootstrapping Clustered Data in R using lmeresampler: https://journal.r-project.org/articles/RJ-2023-015/
