# EcoOrd 0.6.0.9064: executor local para Windows 11

Pré-requisitos e provisionamento explícito de dependências: consulte `VALIDACAO_LOCAL_10A.md` (referência de ambiente, versão histórica). Extraia o ZIP; abra PowerShell na raiz `EcoOrd`. Utilize Python 3.9+ e R/Rscript da mesma instalação. O executor não instala software nem altera o código estatístico.

```powershell
$Rbin = Read-Host 'Diretorio bin do R'
$Deps = Read-Host 'Diretorio de dependencias previamente instaladas'
$Output = Read-Host 'Novo diretorio externo a fonte para resultados'
python inst/validation/windows_runner_10B.py --r-bin "$Rbin" --dependency-lib "$Deps" --profile full --output "$Output" --dry-run
python inst/validation/windows_runner_10B.py --r-bin "$Rbin" --dependency-lib "$Deps" --profile full --output "$Output"
$LASTEXITCODE
```

O perfil padrão é `smoke`. Para diagnóstico inicial, substitua `full` por `static` (a inspeção de fonte ocorre primeiro; a etapa só é concluída se R estiver disponível). O perfil `smoke` inclui referência numérica e artefatos editoriais; `full` realiza estático, smoke e suíte completa em bibliotecas de instalação próprias. O modo `--dry-run` imprime o plano sem criar diretório nem executar R. Remova a opção `--dependency-lib` se desejar descoberta das bibliotecas padrão. Para a comparação entre instalações, acrescente ao perfil completo `--secondary-r-bin "C:\R\outra\bin" --secondary-lib "C:\EcoOrd\deps-secondary"`, ajustando para os caminhos reais. O segundo ambiente deve ter versões efetivamente distintas conforme os critérios do dossiê. Não há instalação de versões históricas pelo executor.

A saída `execution.json` é atualizada a cada etapa. Cada subpasta (`static`, `smoke`, `primary`, `secondary`) preserva o inventário, logs e resultados do validador interno. O dossiê usa somente `primary` e `secondary`, nunca um smoke no lugar do perfil completo. Uma etapa com falha ou bloqueio impede a execução das etapas seguintes; o dossiê ainda é tentado. O código 1 indica falha, 2 indica evidência/revisão pendente e 130 interrupção registrada. O código 0 é reservado ao planejamento `--dry-run`; não indica validação. Em interrupção, confirme que os processos R terminaram antes de iniciar nova tentativa; não há garantia de encerramento de descendentes. Não reutilize diretórios; preserve as evidências e execute em nova saída após corrigir o problema. A opção `--benchmark-timeout` controla apenas cada processo de benchmark, não a duração total da suíte.

Para diagnóstico, consulte `execution.json` (etapas, códigos e critérios não aprovados), logs externos `static.log`, `smoke.log`, `primary.log`, `secondary.log`, e `logs/` de cada execução interna. Consulte também `dossier/dossier.json`, `dossier/evidence.json` e `dossier/review-template.csv`. A comparação e a revisão humana permanecem obrigatórias. Para registrar revisão, use `release_audit_09E.py` conforme a vinheta v61 e novo diretório externo aos resultados. Nenhuma publicação é autorizada automaticamente.
