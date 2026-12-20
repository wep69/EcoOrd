# Validação local da interpretação e do relatório

EcoOrd 0.6.0.9023. Execute em diretórios novos, no Windows 11, após preparar R, Python 3.9 ou superior e dependências. Não há instalação automática de dependências.

```powershell
py -3 inst/validation/run_local_validation.py --profile static --output C:\EcoOrd-dev\validation-03G-static
py -3 inst/validation/run_local_validation.py --profile smoke --output C:\EcoOrd-dev\validation-03G-smoke
py -3 inst/validation/run_local_validation.py --profile full --cookbook --output C:\EcoOrd-dev\validation-03G-full
```

Se necessário, acrescente `--r-bin` com a pasta dos executáveis R e Rscript. O perfil smoke agora verifica as seções científicas em português, a orientação fornecida e a contagem de objetos interpretados. O perfil full executa também test-interpret-report.R. Abra os HTMLs produzidos pelo exemplo da vinheta v25; inspecione UTF-8, valores-P brutos e ajustados, procedência de B e EP, truncamento, títulos das fontes, figuras e ausência de referências externas. Execute os exemplos ecológico e agronômico da vinheta, cujos chunks estão explicitamente desativados no build. Confira as divergências entre testes do ajuste inicial e diagnósticos adicionais. Não compare hashes HTML, pois há timestamp e informações de sessão.

O contrato antigo de bootstrap automático com NULL permanece. Para unidades dependentes use FALSE ou objeto pré-calculado com justificativa. As seções complementares não calculam bootstrap nem figuras. Compare as tabelas com EO_interpret e EO_table nos objetos originais, sem exigir igualdade de arredondamento de textos.

Consultar scientific-gates-03G.csv e scientific-gates-02I.csv. A ausência de R bloqueia execução, renderização e check; aprovação estrutural não constitui validação científica.
