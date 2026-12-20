# Relatório técnico 05D

Versão 0.6.0.9034, candidata de desenvolvimento. Base: ZIP 0.6.0.9033 da subfase 05C.

## Entregas

A função EO_ordination_3d() compartilha coordenadas auditáveis entre as três projeções ortogonais estáticas e a visualização Plotly. CA, DCA, PCoA, NMDS, RDA, dbRDA, CCA, CCA não linear e CAP têm rotas explícitas. A base restrita utiliza eixos reais positivos e escores LC ou WA, com escala declarada. Vetores ambientais recebem um multiplicador positivo comum. Espécies suplementares usam médias ponderadas na base exibida. Os rankings alteram os rótulos, sem remover pontos. CAP não recebe percentuais de inércia; NMDS não recebe percentuais de variância. Magnitudes sem sinal da NCCA não são vetores. Os objetos anteriores e o gráfico legado são preservados. O argumento hover_metrics permite exibir contribuições relativas e cos² por eixo nas bases admissíveis, preservando os denominadores e registrando indisponibilidades. Escores WA e espécies suplementares não recebem métricas intrínsecas.

O critério dimensional anterior é aplicado aos três primeiros eixos; outros subconjuntos exigem solicitação exploratória explícita. Não é permitido representar uma base de posto inferior a três. No Plotly, aspectmode=data e câmera ortográfica são as opções padrão de geometria; perspectiva é opcional. O gráfico estático utiliza três projeções com escala fixa e proporção 1:1. EO_save_plot() permite PDF/SVG/PNG das projeções e HTML interativo, sujeito à disponibilidade dos dispositivos locais.

Regiões de dispersão e confiança dos centroides têm multiplicadores distintos. As regiões de confiança exigem auditoria de unidades independentes, normalidade multivariada e mapa fixo. Não incorporam a incerteza do ajuste de ordenação. O widget desenha três círculos principais sobre o elipsoide; as projeções usam a submatriz de covariância e o multiplicador 3D. Envoltórias convexas são estritamente planas; a superfície convexa 3D não foi implementada. Nenhuma comparação entre regiões é teste de tratamentos.

## Verificação e limitações

O script Python verificou de forma independente as identidades quadráticas (não a implementação R): erro máximo de 6,22e-15 na dispersão e 2,78e-16 na confiança, considerando as projeções. Sete blocos testthat foram escritos. O validador estrutural aprovou 72 exportações e 72 páginas Rd; R/Rscript ausentes (saída 2). R CMD check, renderização Plotly/ggplot2, exportações, compilação de vinhetas e verificações de todas as rotas por método permanecem pendentes no Windows 11 local. Os procedimentos científicos foram realizados manualmente; não se alega uso de skills personalizados ou agentes independentes. Nenhuma dependência nova.
