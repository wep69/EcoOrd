# Validação local consolidada do EcoOrd 0.6.0.9016

O protocolo amplia a versão 01G, sem instalar dependências automaticamente. Requer Python 3.9 ou superior e R/Rscript; no perfil completo, todos os Suggests, Pandoc e ferramentas de build conforme a instalação. Preparar biblioteca e versões localmente. Usar diretórios novos.

```powershell
cd C:\EcoOrd-dev\EcoOrd
py -3 inst/validation/run_local_validation.py --profile static --output C:\EcoOrd-dev\validation-02I-static
py -3 inst/validation/run_local_validation.py --profile smoke --output C:\EcoOrd-dev\validation-02I-smoke
py -3 inst/validation/run_local_validation.py --profile full --cookbook --output C:\EcoOrd-dev\validation-02I-full
```

Se R não estiver no PATH, acrescentar `--r-bin "C:\Program Files\R\R-4.6.2\bin"`, ajustando à instalação real. Antes do perfil completo, conferir `sessionInfo()`, `rmarkdown::pandoc_available()` e preparar dependências. O perfil smoke utiliza dependências obrigatórias, o perfil full exige todos os Suggests. As dependências opcionais devem também ser testadas em biblioteca mínima isolada, sem os motores opcionais.

A primeira verificação do inventário Python não exige R, mas o perfil static inclui análise sintática em R. Sem R o resultado final é bloqueado, código 2. O perfil smoke instala uma cópia candidata e executa verificações essenciais; full acrescenta testes, build e check. Os arquivos `method-capabilities-smoke.csv` e `method-capabilities-full.csv` registram versões detectadas. Conferir cada skip e as NOTEs. Os testes novos, inclusive exemplos `donttest`, precisam de execução explícita. Nenhuma etapa autoriza automaticamente a publicação.

Ver `scientific-gates-02I.csv` para as verificações científicas que não são substituídas pelo check. Comparar estimandos e hipóteses, não somente hashes históricos. Os 31 exemplos do cookbook pertencem à versão histórica, e os PDFs não foram recompilados. Os módulos novos ainda precisam de calibração, revisão de figuras e testes específicos de dependência. A Etapa 10 concentrará a validação final.
