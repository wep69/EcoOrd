# Validação editorial local da Etapa 06

No Windows 11, extraia o ZIP e execute em uma pasta externa ao pacote:

```powershell
python EcoOrd/inst/validation/run_local_validation.py --pkg EcoOrd --output validacao_06G --profile full
```

Instale previamente R e as dependências de DESCRIPTION, incluindo officer, flextable e openxlsx. Use `--r-bin` se necessário. O driver não instala dependências. Confira todos os testes ignorados, avisos e NOTEs. Execute as vinhetas v40 a v46.

Gere uma coleção com os cinco formatos, usando uma tabela com valores-P pequenos, R² ajustado negativo, limites de intervalos, identificadores com zeros iniciais, símbolos e caracteres especiais. Verifique os checksums MD5, as dimensões e a preservação dos objetos de origem. No CSV, importe com tipos explícitos e padrão decimal correspondente. No XLSX, confira as abas Dados, Apresentacao, Dicionario, Metadados, Linhas e Ocorrencias, tipos de célula e ausência de fórmulas geradas. No DOCX, confira células editáveis, expoentes, margens e repetição de cabeçalhos. No LaTeX, compile com LuaLaTeX ou XeLaTeX e confira numeração, símbolos e paginação. No HTML, confira texto literal, navegação e ausência de scripts injetados. Não confunda a concordância editorial com a validade da inferência. Registre resultados em scientific-gates-06G.csv antes da liberação.
