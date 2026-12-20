# EcoOrd 0.6.0.9046 | Subfase 07B

Implementação aditiva de `EO_axis_alignment()` e auditoria pré-rotação de `EO_bootstrap()`. A correspondência é mutuamente única por correlação absoluta, sem otimização global nem permutação de autovalores. Os ângulos principais utilizam bases ortonormais de matrizes centradas nas linhas correspondentes. A distância entre projetores incorpora perda de dimensão. As multiplicidades amostrais são mantidas.

A política padrão preserva Procrustes histórico. `ordered_scores` aplica sinal e translação ao centróide de referência, sem dilatação, e mascara escores não identificáveis. A seleção dos autovalores aceitos não muda entre políticas. A opção se restringe a eixos positivos de PCoA, CA, RDA e CCA, excluindo BCa e contexto nulo. NMDS, DCA, dbRDA e CCA não linear recebem diagnóstico geométrico, sem certificação espectral. Posto registrado refere-se às linhas e aos eixos selecionados, não ao posto populacional. O bootstrap de métricas registra ângulo máximo e postos e recusa rotação NMDS não identificada.

A CA passa a solicitar todos os eixos no reajuste legado. Os limiares são descritivos. O alinhamento ainda condiciona os intervalos à referência e à aceitação das réplicas; não há garantia de cobertura. A comparação dos ângulos é condicional às linhas sorteadas e não certifica subespaços populacionais. O teste Python verifica fórmulas independentemente, não executa R. R e Rscript indisponíveis. Os testes R, a compilação das vinhetas e R CMD check permanecem pendentes no PC local.

Referências verificadas: documentação vegan de Procrustes (https://vegandevs.github.io/vegan/reference/procrustes.html); documentação SciPy de ângulos principais (https://docs.scipy.org/doc/scipy/reference/generated/scipy.linalg.subspace_angles.html).
