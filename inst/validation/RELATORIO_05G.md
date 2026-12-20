# EcoOrd 0.6.0.9037

## Subfase 05G

A versão deriva integralmente do ZIP 0.6.0.9036_05F. Acrescenta a interface EO_plot_panel(), composição estática de figuras existentes, sem modificar os objetos nem recalcular estatísticas. A numeração externa é independente de legendas e coordenadas. A exportação utiliza a interface ggplot2::ggsave e um método grid.draw registrado. grid integra a distribuição padrão do R; nenhuma biblioteca externa foi adicionada.

EO_report_bundle() recebe figure_sections e figure_audit. O relatório incorpora somente imagens estáticas PNG; widgets Plotly são exportados separadamente como HTML. A auditoria inclui apenas tabelas de exibição armazenadas e selecionadas explicitamente, não reconstrói camadas nem certifica identidade com o ajuste principal. Os rótulos podem identificar observações. EO_capabilities() descreve a rota de figuras fornecidas para classes com interfaces gráficas declaradas.

A conferência do inventário, aliases, exemplos, matrizes de capacidades e bibliografia passou. Foram conferidos sete scripts R alterados ou novos por balanceamento lexical, que não equivale ao parse de R. Todos os testes anteriores, cookbook e referências foram preservados. A versão possui 76 exportações, 76 arquivos Rd, 55 arquivos testthat e 40 vinhetas. Quatro novos blocos de teste foram escritos.

## Pendências

R e Rscript não estão disponíveis. O validador estático retorna PASS para source-inventory, MISSING para R-runtime e código 2. R CMD check, testes, construção dos painéis, dispositivos, inspeção visual, expressões matemáticas e compilação das vinhetas permanecem pendentes. A composição não compartilha escalas nem unifica legendas. A revisão de acessibilidade perceptual, fontes incorporadas e recortes deve ser feita na saída real. A rota PDF/SVG conserva elementos vetoriais quando o dispositivo os suporta, mas não converte camadas raster em vetores.

Referência técnica da interface de exportação: https://ggplot2.tidyverse.org/reference/ggsave.html
