# Validação gráfica local da Etapa 05

No Windows 11, extraia o ZIP em uma pasta e execute com Python 3.9 ou posterior, R e Rscript disponíveis no PATH. Use uma pasta de saída nova, externa ao pacote.

```powershell
python EcoOrd/inst/validation/run_local_validation.py --pkg EcoOrd --output validacao_05G --profile full
```

Se R não estiver no PATH, informe --r-bin com o diretório bin da instalação local. Instale previamente as dependências declaradas em DESCRIPTION. O driver não instala dependências.

Além da revisão das saídas do driver e dos testes ignorados, execute os exemplos das vinhetas v33 a v39. Confira cada família de gráficos, idiomas, tamanho das fontes, símbolos matemáticos, proporções dos eixos, regiões de confiança, dados armazenados, legenda e contraste. Compare as coordenadas e métricas com as tabelas originais. Inspecione PNG e TIFF a 600 dpi, dimensões em pixels e metadados de resolução, PDF e SVG para vetores e fontes, e HTML Plotly em navegador sem conexão. Use um dispositivo Cairo quando necessário e disponível. A inspeção deve abranger os casos de falha e as advertências, não apenas exemplos favoráveis. O arquivo scientific-gates-05G.csv registra as verificações pendentes. Não liberar a versão enquanto houver falhas ou validação científica relevante pendente.
