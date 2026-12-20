# EcoOrd 0.6.0.9049 | Subfase 07E

A partir de 0.6.0.9048, consolidação de `EO_subspace_stability()`,
`EO_sensitivity_batch()`, `EO_third_axis_stability()` e `EO_stability_plot()`.
Reutilização dos diagnósticos pré-rotação da 07B, sem reajuste nem nova
reamostragem. A frequência condicional e o suporte sobre todas as tentativas
são distintos; perda conhecida de posto falha no critério conjunto. Falhas,
não convergência e geometria indisponível não são classificadas como resultados
observados negativos. Quantis são descritivos. Comparações em lote exigem
mesmos sítios e posições dos eixos; falhas são registradas por par. NMDS
exige configuração completa. A referência e a alternativa têm metadados de
método, distância, transformação e correção quando armazenados.

Triagem 3D: limiares configuráveis de similaridade 0,9, ângulo máximo de 20
graus, 99 tentativas avaliáveis, fração avaliável de 80% e suporte de 80% das
tentativas. Combina critério histórico do método e, para PCoA, CA, RDA, CCA,
identificação espectral do terceiro eixo. Os outros métodos recebem somente
avaliação da configuração. Escores e autovalores de referência são verificados
contra estimativas armazenadas; isto não garante identidade dos dados e
configuração de ajuste. Não altera a função de gráficos 3D existente.
Esses limiares são convenções operacionais, não critérios inferenciais
calibrados; nenhum teste de significância ou cobertura populacional é alegado.
Relatório HTML recebe resultados explicitamente fornecidos em
`stability_sections`; não os vincula automaticamente ao ajuste principal.
Gráficos estáticos bilíngues e tabelas com denominadores. Vinheta v51,
documentação Rd e quatro blocos testthat preparados. Exemplos independentes
Python auditam fórmulas, não o código R. A análise dinâmica em R, compilação
real das vinhetas e R CMD check permanecem pendentes no PC local.
