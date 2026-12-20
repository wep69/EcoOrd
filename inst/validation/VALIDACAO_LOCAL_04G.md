# Validação local da Etapa 04

Use R e Python instalados no Windows 11. Extraia o ZIP e, a partir do diretório pai de EcoOrd, execute no PowerShell:

```powershell
python EcoOrd/inst/validation/run_local_validation.py --pkg EcoOrd --output EcoOrd_validacao_04G --profile full
```

Se o R não estiver no PATH, passe `--r-bin` apontando para o diretório que contém R.exe e Rscript.exe. O diretório de saída deve ser novo. O driver não instala dependências nem publica o pacote. Revise os logs, os testes ignorados, o resultado de R CMD check e os gates 04F/04G. Execute também o protocolo anterior de validação científica. O teste de fumaça agora inclui tabelas e bootstrap no relatório. Use as vinhetas v26 a v32 para examinar os gráficos, as unidades, o escopo de cos², os denominadores originais, os empates e a auditoria. Compare as figuras com os dados do atributo `eo_metric_data`; nos gráficos bootstrap compare com `summary`. Verifique cobertura condicional por simulação e a frequência de falhas em delineamentos independentes e agrupados antes de usar intervalos para inferência. Não considere o gate estrutural como aprovação estatística.
