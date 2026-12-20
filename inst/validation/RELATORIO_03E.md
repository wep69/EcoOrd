# Relatório técnico da subfase 03E

EcoOrd 0.6.0.9021. Candidato de desenvolvimento, baseado no ZIP 0.6.0.9020 da subfase 03D.

## Implementação

- A interface EO_interpret conserva sua assinatura e os componentes anteriores; adiciona `complementary` com tabelas e metadados armazenados, sem refazer ajustes ou testes.
- PRC: proporções restrita e total do eixo exibido, referência, transformação, curvas, pesos, unidades por tratamento e falhas dos testes. Inferência global não é teste isolado da interação temporal.
- dbMEM: espectro, I de Moran descritivo, limiar, unidades e quase empates.
- RDA espacial: frações assinadas, modelos combinados, MEM selecionados, graus de liberdade e contagem de espécies com redução estrita do I residual absoluto, somente em pares finitos. Não se interpreta redução como independência.
- RLQ: coinércia dos eixos retidos, painéis de escores originais; não atribui significância a escores.
- Quarto canto: tabela de pares, teste global, método de ajuste, modelo 6; estatísticas não negativas não dão direção.
- IndVal: especificidade, fidelidade, índice original, padrões e família de multiplicidade.
- SIMPER: dissimilaridades por par, contribuições originais, percentuais indefinidos preservados; não são testes de médias por espécie.
- GLLVM e mvabund: família, avisos, diagnósticos e resíduos armazenados; escores latentes e coeficientes específicos do método. Convergência do motor não é certificação da Hessiana. PIT-trap não é permutação simples. Corrigido identificador `hypothesis` na tabela global mvabund.
- Textos gerados em português e inglês, números formatados pelo mecanismo existente, identificadores de tabela estáveis. Nenhum novo motor, dependência ou função pública.

## Testes e limites

Seis novos blocos de teste testthat, cinco com objetos sintéticos e um com ajuste PRC real a ser executado localmente. Os objetos sintéticos são exclusivamente fixtures de testes, não resultados empíricos. Verificações estáticas: inventário, documentação, preservação de arquivos, integridade ZIP e balanceamento lexical. R e Rscript ausentes; testes, análise sintática R, build, R CMD check e renderização pendentes. Não foram recalculados os resultados históricos, as referências nem os PDFs. Nenhuma alteração de motor ou de hipótese estatística. A nova lista pode aumentar a memória usada na serialização de interpretações que incluem tabelas grandes. Os textos não fazem diagnóstico inferencial novo nem avaliação quantitativa de QQ, Hessiana ou dispersão condicional. Integração com relatório geral permanece pendente. A etapa seguinte é 03F, guia de decisão metodológica, seguida de 03G, integração e revisão científica.
