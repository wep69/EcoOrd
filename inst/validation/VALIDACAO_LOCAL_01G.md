# Validação local do candidato EcoOrd 0.6.0.9007

Protocolo preliminar para Windows 11 e Linux. Requer Python 3.9+, R, Rscript e, para o perfil completo, Pandoc, ferramentas de compilação quando necessárias, distribuição LaTeX para o manual e todos os pacotes em DESCRIPTION. Não instala dependências automaticamente e não publica nada. O ambiente de dependências deve ser preparado e versionado no PC. O perfil completo usa `_R_CHECK_FORCE_SUGGESTS_=true`.

## Preparação no Windows

Extraia o ZIP para uma pasta, por exemplo `C:\EcoOrd-dev\EcoOrd`. No PowerShell, ajuste a pasta do R para a instalação real. Em uma sessão R separada, confira `sessionInfo()`, `rmarkdown::pandoc_available()` e as dependências; se desejar instalar dependências, execute `remotes::install_deps("C:/EcoOrd-dev/EcoOrd", dependencies = TRUE, upgrade = "never")` após instalar remotes. Não atualize bibliotecas de produção sem revisão. O requisito R >= 4.1.0 permanece declarado, mas a compatibilidade mínima não foi demonstrada.

```powershell
cd C:\EcoOrd-dev\EcoOrd
py -3 inst/validation/run_local_validation.py --profile full --cookbook --output C:\EcoOrd-dev\validation-01G --r-bin "C:\Program Files\R\R-4.6.2\bin"
```

Use um diretório de saída novo a cada execução, fora da árvore do pacote. O argumento `--r-bin` pode ser omitido se R e Rscript estiverem no PATH. Para uma verificação menor use `--profile static` ou `--profile smoke` e omita `--cookbook`. O executor R anterior continua disponível para `--profile static`; os perfis smoke/full passam ao driver portátil para não aplicar referências numéricas obsoletas ou comandos exclusivos de Unix.

## Evidência e interpretação

- `gates.csv` e `summary.json` registram os resultados; cada processo tem log próprio, incluindo sessionInfo. A biblioteca nova isola a instalação candidata, mas usa as dependências locais, que não constituem uma biblioteca congelada.
- O perfil full exige instalação, regressões, build e check. NOTEs e testes pulados precisam de revisão humana. O check inclui os exemplos e vinhetas atuais. Os 31 arquivos históricos do cookbook, quando solicitados, são executados individualmente e não representam uma reprodução bit a bit nem substituem os exemplos atuais. Não sobrescrever evidence.json nem os PDFs históricos.
- Os códigos de saída são 0 (etapas automatizadas executadas sem falha; revisão ainda necessária), 1 (falha), 2 (bloqueio por pré-requisito). Nenhum estado equivale a autorização automática de publicação. O perfil static não testa a estatística.
- Para testar versões mínimas, preparar biblioteca distinta com as versões declaradas, suas dependências transitivas compatíveis e a versão mínima de R. Repetir em R-release e R-oldrelease. Testar separadamente a ausência de Suggests em biblioteca isolada, usando check sem exigência de Suggests apenas para essa investigação. O perfil completo não desativa essa exigência.
- Calibração de cobertura, erro tipo I, comparação externa e revisão visual serão completadas na etapa 10. A correção do CAP e da NCCA altera os resultados históricos; avaliar estimandos, não apenas hashes. O relatório de 0.6.0 é evidência histórica, não certificação do candidato.
