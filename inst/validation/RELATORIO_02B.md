# EcoOrd 02B

Data: 2026-12-15. Candidato 0.6.0.9009. Base: ZIP 0.6.0.9008 02A.

## Objetivo e escopo

Revisão dirigida (não sistemática) dos dez métodos solicitados. A inspeção de DESCRIPTION, NAMESPACE, R/test.R, R/permutation.R, R/forward_sel.R, R/varpart.R e v10-state-of-the-art.Rmd confirmou que a API atual não exporta os dez novos métodos. Há contratos para matrizes e permutações, mas estes não tornam automaticamente válidos os novos testes. Os motores e as dependências foram preservados nesta subfase. O plano é proposto, não um catálogo de recursos implementados.

## Critérios de priorização

Alta: lacuna inferencial ou aplicação direta a experimentos ecológicos/agronômicos com motores já declarados. Média: valor complementar, com novos contratos de dados, diagnósticos ou dependências. Posterior: alto custo de integração e sobreposição entre motores probabilísticos. Toda recomendação é informativa; nenhuma transformação ou escolha de método é automática. PCA, correlação canônica e discriminante canônica genérica permanecem nos respectivos pacotes irmãos.

## Encaminhamento técnico

A matriz method-roadmap-02B.csv registra finalidade, motor, prioridade, fontes, estimativa em dias-pessoa e critérios de aceitação por método. Os nomes das futuras subfases são decisões de planejamento, não funções já implementadas. A implementação deve ser incremental: 02C dispersão, 02D PRC, 02E dbMEM, 02F RLQ/quarto canto, 02G espécies indicadoras/SIMPER, 02H piloto gllvm e mvabund (se contratos e validação forem viáveis). Hmsc e boral ficam após a consolidação do núcleo. Não se recomenda adicionar Imports novos nesta fase.

### PERMDISP e PERMANOVA

O contrato deve comparar distâncias ao centro intragrupo, não declarar igualdade de centroides. Preservar distância, transformação, sqrt.dist e correção aditiva, quando pertinentes. O teste de dispersão deverá ser uma saída explícita para grupos escolhidos, não um teste de cada termo de uma fórmula multifatorial. Avaliar mediana espacial e centroide, com bias.adjust explícito, grupos pequenos e valores quadráticos negativos que possam ser truncados pelo motor. A permutação de resíduos de dispersão e a permutação da PERMANOVA podem exigir hipóteses distintas mesmo com os mesmos blocos. Não reutilizar cegamente planos entre testes. Não interpretar p > alfa como equivalência. Guardar contagens válidas e distinguir enumeração de Monte Carlo; impedir inferência em caso de falhas não resolvidas.

### PRC e delineamentos

Usar controle explícito e tempo como fator com ordem de apresentação definida. Preservar identidade de parcelas e perfis; permutar tratamentos conforme a casualização das parcelas, não observações isoladas. Para desenhos não suportados, entregar somente descrição ou recusar inferência com explicação. Registrar frações de inércia com denominadores separados e pesos de espécies; não confundir pesos com efeito marginal por espécie.

### dbMEM

Entradas: coordenadas com CRS/unidades declarados ou distância geográfica validada. Não interpretar longitude/latitude em graus como distância métrica euclidiana. Registrar limiar, conectividade, sinal de autocorrelação e autovalores; lidar com coordenadas coincidentes e subespaços degenerados. Seleção e varpart são explícitas; testar dependência residual e não prometer independência por ajuste espacial.

### RLQ e quarto canto

Contrato R (sítios x ambiente), L (sítios x espécies), Q (espécies x atributos). Conferir identidades, tipos de variável, pesos e compatibilidade das análises elementares. Modelo 6 combina testes dos modelos 2 e 4 por máximo dos p-valores, sob hipóteses válidas. Não atribuir EP binomial simples ao máximo: preservar componentes, esquema e denominadores, ou indicar indisponibilidade. Definir família e método de ajuste; permutação dependente exige validação específica.

### Indicadoras e SIMPER

Restringir combinações de grupos de acordo com a pergunta; índice, valor de associação e ajuste por espécie explícitos. Grupos derivados da mesma matriz não sustentam inferência confirmatória sem considerar a seleção. SIMPER descritivo de Bray-Curtis; contribuição média não é efeito causal nem contribuição de eixo. Testes opcionais apenas com contagens e hipótese verificadas.

### Modelos probabilísticos

GLLVM: piloto opcional, família/link/offset, convergência, distribuição residual, sensibilidade dimensional, identificabilidade e incerteza própria; jamais copiar cos²/inércia de CA para fatores latentes. mvabund: inferência complementar, não método de ordenação; guardar método de reamostragem e ajuste. Hmsc/boral: priors, cadeias, ESS/Rhat quando aplicável e predição, sem duplicar motores. Nunca chamar reamostragem bootstrap de permutação nem usar MCSE binomial de p para incerteza MCMC.

## Gates propostos para validação local

| Gate | Evidência exigida |
|---|---|
| B01 | Comparação direta com vegan betadisper/permutest em dados balanceados, heterogêneos, não euclidianos e restritos; contagem efetiva e falhas |
| B02 | PRC com controle e parcelas repetidas, referência vegan, permutações consistentes com casualização e simulação de nulo |
| B03 | dbMEM com coordenadas métricas, distância pré-calculada, subespaços repetidos e ausência do Suggests |
| B04 | RLQ/quarto canto contra ade4, identidades permutadas, pesos e testes combinados e multiplicidade |
| B05 | indicspecies/SIMPER contra motores, grupos definidos e casos de grande variabilidade sem mudança de média |
| B06 | Piloto gllvm/mvabund com famílias coerentes, falhas, resíduos, incerteza específica e ausência de dependência opcional |

Todos os gates B01 a B06 estão pendentes de implementação e execução. O protocolo geral 01G permanece válido para o núcleo.

## Evidências e limites

Oito novos registros de artigos, DOI e título conferidos em fontes editoriais, PubMed ou institucionais; Dray et al. (2006) reconfirmado sem duplicação. BibTeX e RIS sincronizados (40 registros); campos opcionais não conferidos não foram acrescentados. As cinco versões CRAN externas adicionais foram registradas, não instaladas. O artigo gllvm 2.0 é de 12/12/2025; a vinheta do motor sobre ordenação com preditores é datada de 11/09/2026. Não houve busca sistemática exaustiva por toda a produção de 2026. R e Rscript indisponíveis; não houve execução, simulação, instalação ou renderização de vinhetas. PDFs históricos permanecem inalterados. Skills personalizados científicos não disponíveis no catálogo previamente consultado; revisão funcional manual. Sem agentes independentes nem publicação no GitHub.
