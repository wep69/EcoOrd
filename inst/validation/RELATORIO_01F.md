# Subfase 01F | Geometria das ordenações

**Versão candidata 0.6.0.9006.** Base: pacote 0.6.0.9005 da subfase 01E.

## Achados e correções

1. Alta: a raiz de 1 menos o resíduo bruto de Procrustes não é uma correlação normalizada. A função interna usa o motor vegan em modo simétrico, com pré-escala numérica e proteção para dispersão nula. O resíduo bruto do alinhamento é mantido em `ss` para compatibilidade, em unidades de escores ao quadrado.
2. Alta: `Yrot` é centrado; o centro dos sítios de referência amostrados é restaurado. A rotação não identificável por posto deficiente é recusada. Reflexões permanecem permitidas. A concordância após reescala não mede preservação das distâncias originais nem garante estabilidade dos eixos individualmente.
3. Média: `EO_stability` usa resíduo normalizado 1-r² por eixo; uma estimativa ausente não representa estabilidade. A coluna antiga `procrustes_ss_mean` muda de significado, documentado. Objetos históricos devem ser refeitos.
4. Alta: PCoA não depende mais da constante arredondada da nota do motor ape. Lingoes usa o menor autovalor bruto; Cailliez recupera a constante das diferenças entre distâncias completas corrigidas e originais. A reconstrução de todas as distâncias é conferida com tolerância compatível com a truncagem de autovalores do motor. Correção malsucedida gera erro em vez de devolver uma geometria incorreta. Registra a correção efetivamente aplicada, a massa negativa absoluta e a fração negativa antes e após.
5. Média: a tabela PCoA apresenta a mesma porcentagem dos escores reais do objeto; broken-stick e Kaiser-Guttman são heurísticas calculadas apenas sobre o espectro positivo. Autovalores não positivos permanecem na tabela, sem expectativa broken-stick. A tolerância absoluta de ape não foi substituída.
6. Alta: dbRDA registra espectros ajustados por partição, autovalores imaginários, constante efetiva e raiz quadrada das dissimilaridades. A interpretação de inércia é assinada; critérios de retenção e justificativa de 3D por inércia são suspensos para espectro indefinido. Os rótulos das dimensões reais não incluem autovalores negativos; corrige-se também a fonte da matriz do mapa de calor da dbRDA.
7. Alta: refits de bootstrap e seleção direta de objetos EcoOrd dbRDA preservam `sqrt.dist`. Bootstrap de resíduos com geometria não euclidiana não corrigida ou com `sqrt.dist=TRUE` é recusado, até que haja validação de procedimento apropriado. Outras opções arbitrárias de `...` ainda exigem auditoria. Não foi criado novo método de ordenação.

## Verificação independente executada em Python

Em duas configurações fixadas, a expressão antiga produziu 0, enquanto a concordância normalizada foi 0,9552896081361301; após transformação de escala, 0,9552896081361261. A restauração do centro em um exemplo com observação repetida e reflexão apresentou erro máximo absoluto de 3,55e-15. Em quatro sítios com dissimilaridades não euclidianas, a correção de Lingoes produziu autovalor mínimo de aproximadamente -5,07e-17 e erro máximo de reconstrução de 4,44e-16. São verificações de identidades em Python, não execução do código R. O script e o JSON estão em `inst/validation`.

## Controle de qualidade e limitações

Seis novos blocos testthat cobrem concordância simétrica, centroides, posto, reconstrução de Lingoes e Cailliez, degenerescência, dimensões reais da dbRDA e preservação de raiz quadrada nos refits. Testes históricos afetados foram atualizados. Não se removeu nenhuma exportação. A semântica de algumas saídas foi corrigida deliberadamente; não se espera identidade numérica com resultados antigos. R e Rscript não estão disponíveis. Testes R, calibração de intervalos, R CMD check, checagens cruzadas com os motores nas versões mínimas declaradas, renderização e atualização de PDFs estão pendentes. Resultados do cookbook de 0.6.0 permanecem congelados, não revalidados.

A próxima subfase proposta é 01G, consolidação da auditoria inicial, revisão de dependências, limites remanescentes e validador acumulado, antes da pesquisa da etapa 02. Consulte `geometry-contracts.md` para o protocolo local.
