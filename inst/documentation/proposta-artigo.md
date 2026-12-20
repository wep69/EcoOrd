# Proposta de artigo de software científico

**Título provisório:** EcoOrd: fluxo auditável para ordenação de comunidades, diagnóstico e comunicação da incerteza em R

**Natureza:** proposta editorial, não manuscrito com resultados concluídos. Autoria, periódico e estratégia de submissão a definir pelos responsáveis.

## Questão e contribuição

Como organizar análises de comunidades em um fluxo que preserve o delineamento, a interpretação geométrica e a rastreabilidade de tabelas, figuras e resultados? Descrever EcoOrd como uma camada de integração de motores estabelecidos e de diagnóstico, sem alegar superioridade nem novidade de métodos já publicados.

## Estrutura sugerida

1. Introdução: desafios de escolha de dissimilaridades, inferência por permutação e incerteza de ordenações. Situar o pacote em relação aos motores utilizados, com referências verificadas.
2. Arquitetura e API: triagem, delineamento, ordenações, contribuições e qualidade de representação, permutações, bootstrap, visualizações e exportação.
3. Métodos de avaliação: protocolos 08A–08E; comparar cobertura e tamanho dos testes com seus alvos, poder por cenário, validade dos denominadores e sensibilidade geométrica. Apresentar tolerâncias previamente declaradas e justificar desvios.
4. Equivalência e desempenho: protocolos 09B e 09C, versões e ambientes registrados; indicar medidas de memória gerenciada pelo R separadamente da RAM do processo.
5. Aplicações: conjunto ecológico dune e estudo agronômico simulado, identificando claramente natureza dos dados, unidade experimental e limitações de inferência.
6. Discussão: compatibilidade, dependência de motores, identificação espectral, limitações de esquemas de reamostragem, resultados negativos ou falhas e condições de uso.
7. Disponibilidade e reprodutibilidade: versão validada, checksum, código dos protocolos, resultados brutos, sessão R, licenciamento e dossiê de revisão.

## Resultados necessários antes de redigir conclusões

| Material | Evidência a obter localmente |
|---|---|
| Figura 1 | Fluxo de análise (esquemático, sem dados) |
| Figura 2 | Ordenação e diagnóstico do estudo ecológico |
| Figura 3 | Cobertura bootstrap com incerteza Monte Carlo |
| Figura 4 | Erro tipo I e poder por delineamento |
| Figura 5 | Sensibilidade geométrica e dispersão |
| Figura 6 | Escalabilidade, tempos e memória |
| Tabela 1 | Métodos, motores, pressupostos e limitações |
| Tabela 2 | Equivalência numérica e versões |
| Tabela 3 | Síntese das calibrações, falhas e denominadores |

As figuras e tabelas quantitativas não foram produzidas para a candidata. Utilizar o dossiê atual, não os números históricos do cookbook. A bibliografia fornecida no pacote é ponto de partida para verificação e seleção das referências efetivamente citadas.
