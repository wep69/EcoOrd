# Subfase 05A | arquitetura gráfica científica

Versão candidata 0.6.0.9031, derivada integralmente da 0.6.0.9030.

## Escopo

Cinco funções públicas: EO_plot_theme, EO_plot_palette, EO_plot_number, EO_plot_math e EO_plot_profile. Os temas existentes de ordenação e métricas utilizam o novo tema central. A paleta de grupos preserva as oito cores Okabe-Ito e seus símbolos; a alternativa para mais grupos tem advertência. As rampas sequencial e divergente são opções explícitas, não substituições automáticas de escalas. O bootstrap de métricas utiliza o tema central e rótulos numéricos conforme o idioma. Os gráficos EO_plot, EO_biplot, EO_shepard e EO_plot_3d recebem o argumento nomeado decimal_mark após `...`, preservando os argumentos posicionais. As unidades numéricas armazenadas não mudam. As expressões plotmath utilizam valores fornecidos explicitamente, não fazem testes e distinguem R², R² ajustado, p bruto, p ajustado, stress e EP Monte Carlo. O perfil de exportação é uma lista compatível com EO_save_plot. Sidecars são escritos em UTF-8.

## Correções científicas

O CAP informa parcelas da soma das correlações canônicas quadráticas, não variância discriminante. A PCoA identifica a base positiva do denominador; a dbRDA identifica a inércia total com sinal e os eixos reais positivos. O diagrama Shepard não informa 1 - stress² quando os metadados não confirmam stress-1 global em escala de proporção. A representação visual de R² e p por plotmath é optativa. Nenhum motor estatístico ou critério 3D foi modificado.

## Limitações e validação

A centralização inicial não traduz todas as legendas legadas nem modifica automaticamente gráficos complementares; eles podem receber EO_plot_theme explicitamente. As fontes disponíveis, o contraste perceptual, a renderização plotmath, os dispositivos de exportação e a formatação de hover do Plotly exigem inspeção local. PDF/SVG preservam elementos vetoriais, mas não transformam camadas raster em vetores; a incorporação de fontes depende do dispositivo. Os testes R foram escritos, não executados. A validação de inventário não é análise sintática R nem validação científica. A biblioteca R permanece indisponível. Não houve novas dependências. Os skills personalizados não foram invocados; aplicou-se revisão manual.

Documentação oficial consultada: https://ggplot2.tidyverse.org/reference/scale_continuous.html e https://plotly.com/r/reference/layout/.
