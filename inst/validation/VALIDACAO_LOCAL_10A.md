# EcoOrd 0.6.0.9060: preparação do Windows 11

Este roteiro substitui, para a candidata atual, as instruções antigas do guia Windows 11 (Markdown e PDF). Não é um relatório de execução nativa. A versão de desenvolvimento não foi publicada. R mínimo declarado: 4.1.0, ainda sem matriz mínima validada. A versão escolhida para validação primária deve ser uma versão estável suportada, com dependências disponíveis e ferramentas correspondentes. A compatibilidade com R 4.1 e dependências mínimas não é garantida por seus requisitos diretos isolados.

## 1. Preparar ambiente

Instale R para Windows em https://cran.r-project.org/bin/windows/base/ e, se necessário para compilação de dependências, o Rtools correspondente em https://cran.r-project.org/bin/windows/Rtools/. Não suponha uma versão fixa de Rtools. Use Python 3.9 ou superior. Instale Pandoc e uma distribuição TeX para vinhetas e manual (consulte https://cran.r-project.org/doc/manuals/R-exts.html). Verifique as ferramentas na sessão R real: o Rtools pode configurar PATH somente para R CMD. Use diretórios curtos, sem nomes reservados, e extraia o ZIP para uma pasta local, não execute dentro do ZIP. Evite caminhos de rede e pastas sincronizadas durante o check.

Abra PowerShell, adapte os caminhos e selecione o diretório que contém R.exe e Rscript.exe (por exemplo, dentro de `bin` de sua instalação). Não copie literalmente um caminho de exemplo que não exista.

```powershell
Set-Location C:\EcoOrd\EcoOrd
$Rbin = Read-Host 'Pasta bin com R.exe e Rscript.exe'
& (Join-Path $Rbin 'Rscript.exe') --vanilla -e 'print(R.version.string); print(.libPaths())'
python --version
```

## 2. Dependências

Em uma sessão R da instalação escolhida, provisionar bibliotecas separadas quando possível. O comando abaixo, executado em R na raiz da fonte, instala diretamente os pacotes declarados; dependências transitivas fortes são resolvidas pelo instalador. Não é um lockfile nem garante compatibilidade com versões históricas. Para a matriz mínima, resolver as versões explicitamente em bibliotecas separadas e usar CRAN Archive quando necessário. Não baixar código não confiável.

```r
lib <- "C:/EcoOrd/deps-primary"
dir.create(lib, recursive = TRUE, showWarnings = FALSE)
d <- read.dcf("DESCRIPTION")
fields <- intersect(c("Depends", "Imports", "LinkingTo", "Suggests"), colnames(d))
entries <- trimws(unlist(strsplit(paste(d[1, fields], collapse = ","), ",", fixed = TRUE)))
packages <- unique(sub("[[:space:](].*$", "", entries))
packages <- setdiff(packages, c("R", rownames(installed.packages(priority = "base"))))
install.packages(packages, lib = lib, repos = "https://cloud.r-project.org", dependencies = NA)
```

A instalação acima é ação local explícita, não executada pelo validador. Para cada combinação, guardar os pacotes efetivamente selecionados; o validador registra versões, caminhos, bibliotecas visíveis, requisitos, status de carga e ferramentas. Ausência de Suggests é tolerada no perfil smoke, exceto testthat; full exige todos. Ausência de Pandoc impede full. A detecção PATH não comprova compilação.

## 3. Executar

```powershell
python inst/validation/run_local_validation.py --r-bin "$Rbin" --profile static --output C:\EcoOrd\static-9060
python inst/validation/run_local_validation.py --r-bin "$Rbin" --dependency-lib C:\EcoOrd\deps-primary --profile smoke --reference-check --output C:\EcoOrd\smoke-9060
python inst/validation/run_local_validation.py --r-bin "$Rbin" --dependency-lib C:\EcoOrd\deps-primary --release-suite --output C:\EcoOrd\primary-9060
```

Cada saída deve ser nova e externa à fonte. Perfil full inclui build e check com `--as-cran`, sem mascarar Suggests ausentes. A opção `--dependency-lib` pode repetir-se; o validador usa biblioteca de instalação própria e as bibliotecas escolhidas mais a biblioteca base/recomendada do R. Sem a opção, recupera as bibliotecas padrão. Não é isolamento de sistema; registre outras configurações ambientais. O validador não instala dependências nem publica. A suíte completa pode ser computacionalmente custosa. Não confundir sucesso estrutural com aprovação de resultados.

## 4. Matriz e revisão

Execute em outro ambiente provisionado, mantendo os mesmos arquivos-fonte; use outro R ou versões de dependências, perfil smoke e `--reference-check`. Compare também o mínimo declarado e as versões mínimas diretas, Windows 11 e, quando disponível, outra plataforma. Incompatibilidades transitivas devem ser documentadas, não ocultadas reduzindo mínimos ou alterando o fonte sem revisão. Guarde `preflight-10A.json`, `dependencies-10A.csv`, `installed-packages-10A.csv`, logs e tarball. Revise todos os NOTEs, skips, divergências, convergência e artefatos. Use `release_audit_09E.py` conforme v61. A autorização de publicação é separada.

Fontes oficiais consultadas: CRAN Repository Policy, https://cran.r-project.org/web/packages/policies.html; Writing R Extensions, https://cran.r-project.org/doc/manuals/R-exts.html; Rtools, https://cran.r-project.org/bin/windows/Rtools/; metadados CRAN de vegan, ape, glmnet e ggplot2. Não foi verificada a resolução completa da árvore transitiva nem a existência dos URLs do repositório do EcoOrd.
