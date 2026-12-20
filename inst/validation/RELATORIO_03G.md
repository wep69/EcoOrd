# Subfase 03G | Integração e revisão científica

Versão candidata 0.6.0.9023, baseada em 0.6.0.9022. Integra EO_interpret e EO_recommend ao relatório HTML existente. Nenhum motor de ajuste, permutação ou bootstrap foi alterado.

## Alterações

- EO_report_bundle aceita argumentos finais lang, recommendation, supplementary, alpha, digits e max_rows. As chamadas posicionais anteriores permanecem válidas. As nove classes primárias continuam as mesmas. Teste e envfit fornecidos e objetos complementares recebem seções separadas de interpretação. O relatório não confere automaticamente a correspondência entre objetos ou hipóteses.
- Orientação é fornecida explicitamente por EO_recommend e preserva seu idioma; não gera ajuste. Métricas e testes da interpretação aparecem como tabelas separadas e texto escapado. Contagens de reamostragem não são arredondadas na tabela científica. A exibição é limitada e não modifica os objetos originais.
- Corrigida a omissão de testes do ajuste principal quando um teste auxiliar era informado. Testes originais e diagnósticos adicionais são identificados como fontes distintas. Frequências de CCA não linear de modo histórico ou não verificável são excluídas da interpretação inferencial; comparação armazenada em modo verificável é apresentada separadamente.
- Falhas de interpretação e orientação são registradas sem impedir a montagem das demais seções; falhas de renderização de gráficos devolvidas pelo renderizador são registradas. Escrita em UTF-8. Mantidos opt-in para dados brutos e proteção contra sobrescrita.
- EO_capabilities recebe coluna scientific_report. O suporte complementar não equivale a suporte de relatório primário, tabelas nativas ou figuras completas.
- Acrescentados quatro blocos de regressão, vinheta v25, critérios científicos e extensão do smoke local.

## Decisões e limites

O idioma controla as seções novas, não traduz integralmente o relatório, figuras ou colunas legadas. A orientação preserva o idioma escolhido originalmente. A geração automática de bootstrap do objeto principal quando NULL foi preservada por compatibilidade; use FALSE para evitar reamostragem. Para dependência não presuma bootstrap de sítios. A seção complementar não executa novos testes, ajustes, figuras ou bootstrap. Dados derivados podem conter identificadores mesmo sem matriz bruta. O relatório não substitui os objetos originais e não é certificado de permutabilidade. Os documentos congelados e a bibliografia foram preservados. A execução R, a revisão visual e as simulações científicas continuam pendentes. Skills personalizados não estão disponíveis nesta execução; procedimento manual. Não foram executados agentes independentes.

## Validação

Consultar validacao_estatica_03G.json para a execução real do inventário e contagens. Os testes R foram escritos, não executados. O código de saída 2 indica ausência de R. A Etapa 04 tratará métricas de contribuição e qualidade de representação.
