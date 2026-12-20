> **Roteiro atual:** [VALIDACAO_LOCAL_10B.md](VALIDACAO_LOCAL_10B.md) (candidata 0.6.0.9063).

> **Guia histórico:** para a candidata 0.6.0.9060, use [VALIDACAO_LOCAL_10A.md](VALIDACAO_LOCAL_10A.md). Não utilize os números de versões ou resultados históricos como evidência atual.

---

**Registro histórico.** Para o candidato 0.6.0.9007, use VALIDACAO_LOCAL_01G.md e o novo validador portátil.
title: "EcoOrd — Guia de validação no Windows 11"
subtitle: "Fase 6C: instalar o R, rodar R CMD check, testes e vinhetas no Windows"
author: "EcoOrd 0.5.0"
date: "2026-12-09"
geometry: "margin=2.5cm"
fontsize: 12pt
---

# 1. Âmbito

Este guia descreve como validar o pacote R **EcoOrd 0.5.0** num computador
com **Windows 11**, do zero até ao relatório de resultados. O objetivo é
reproduzir no Windows o que o executor de validação
(`inst/validation/run_validation.R`, perfil `full`) já faz no Linux:
`R CMD build`, `R CMD check --as-cran`, a suíte completa `testthat`,
as vinhetas e o `EO_report_bundle()` ponta a ponta.

Tudo o que é procedimento Windows está marcado **[executar no Windows]**.
O que já foi verificado em Linux está marcado **[verificado em Linux]**.

**Resultado esperado no Windows:** `R CMD check --as-cran` com
**0 ERROR e 0 WARNING**. Os NOTEs esperados são os mesmos do Linux
(ver §7): submissão nova com URLs ainda não publicadas, Imports
declarados sem uso direto e validação HTML ignorada sem `tidy`.
Qualquer ERROR, WARNING ou NOTE fora desses é um achado e deve ser
registado como tal (§8).

# 2. Programas necessários

Instale, por esta ordem, com o instalador padrão (aceite as opções
predefinidas salvo indicação em contrário):

1. **R 4.6.2 (ou superior)** — <https://cran.r-project.org/bin/windows/base/>.
   Escolha "64-bit". Depois de instalar, confirme no PowerShell:
   `R --version` deve mostrar 4.6.x.
2. **Rtools 4.6** — <https://cran.r-project.org/bin/windows/Rtools/>.
   É obrigatório para instalar pacotes a partir do código-fonte e para
   `R CMD check` compilar o manual. Durante a instalação, marque a opção
   que adiciona o Rtools ao `PATH` do sistema.
3. **RStudio (opcional)** — <https://posit.co/download/rstudio-desktop/>.
   Útil, mas não necessário: todos os comandos deste guia correm no
   PowerShell ou no `Rgui`.
4. **Pandoc 3.7.0.2** — <https://github.com/jgm/pandoc/releases>.
   Necessário para construir as vinhetas (`.Rmd`) e o manual PDF.
   Confirme com `pandoc --version`.
5. **TinyTeX** (para o manual PDF) — dentro do R, corra
   `install.packages("tinytex"); tinytex::install_tinytex()`.
   Alternativa: MiKTeX (<https://miktex.org/>), mas o TinyTeX é o
   mesmo usado na validação Linux e evita divergências.
6. **Git** — <https://git-scm.com/download/win> (só se for clonar o
   repositório; em alternativa, descarregue o `.tar.gz` ou o `.zip`
   do pacote).

**[executar no Windows]** Depois de instalar tudo, feche e reabra o
PowerShell e corra as verificações:

```powershell
R --version
pandoc --version
Rscript -e "cat(R.version.string, '\n')"
```

# 3. Obter o pacote e instalar as dependências

**[executar no Windows]** Copie o tarball validado
`EcoOrd_0.5.0.tar.gz` (ou o diretório-fonte `pkg/`) para uma pasta
curta sem espaços nem acentos, por exemplo `C:\EcoOrd\`. Caminhos com
espaços (`C:\Users\Nome Com Espaço\...`) causam falhas intermitentes
no `R CMD check` e no LaTeX; evite-os.

Instale as dependências a partir do CRAN (é preciso internet):

```powershell
Rscript -e "install.packages(c('vegan','ape','ade4','ggplot2','MASS','permute','testthat','knitr','rmarkdown','roxygen2','pkgload','plotly','htmlwidgets'), repos='https://cloud.r-project.org')"
```

Notas sobre os `Suggests`:

- `adespatial` e `BiodiversityR` são `Suggests` usados por dois
  testes de comparação. No Linux desta VM eles **não instalam**
  (falta a biblioteca de sistema `libudunits2-dev` para o primeiro
  e Tcl/Tk para o segundo), e o check precisa de
  `_R_CHECK_FORCE_SUGGESTS_=false`. **[verificado em Linux]**
- No Windows, os binários do CRAN podem instalar sem esses
  problemas. **Tente instalá-los primeiro:**
  `install.packages(c("adespatial","BiodiversityR"))`.
  Se instalarem, rode o check **sem** a variável de ambiente
  (check completo). Se falharem, rode **com** a variável e
  registe-o no relatório — os dois testes de comparação ficam
  `skipped`, o que é o comportamento documentado, não um defeito.

Confirme as versões instaladas e guarde a saída:

```powershell
Rscript -e "ip <- installed.packages()[, c('Package','Version')]; print(ip[rownames(ip) %in% c('vegan','ape','ade4','ggplot2','testthat','knitr','rmarkdown'), ])" > C:\EcoOrd\check-windows\00-versions.txt
```

# 4. Instalar o pacote a partir do código-fonte

**[executar no Windows]** A partir do diretório-fonte (a pasta que
contém o `DESCRIPTION`):

```powershell
cd C:\EcoOrd\pkg
R CMD INSTALL --library=C:\EcoOrd\Rlib .
```

Se preferir instalar a partir do tarball:

```powershell
R CMD INSTALL --library=C:\EcoOrd\Rlib C:\EcoOrd\EcoOrd_0.5.0.tar.gz
```

Crie a biblioteca `C:\EcoOrd\Rlib` antes, se ela não existir
(`mkdir C:\EcoOrd\Rlib`). O `R CMD INSTALL` deve terminar sem erro.
Se falhar com `files ... missing from 'Collate' field`, o `DESCRIPTION`
está inconsistente — registe o erro exato e pare aqui (é um defeito
bloqueante, não um problema do Windows).

# 5. R CMD build e R CMD check

**[executar no Windows]** Num PowerShell, na pasta `C:\EcoOrd`:

```powershell
mkdir C:\EcoOrd\check-windows
cd C:\EcoOrd\check-windows
R CMD build C:\EcoOrd\pkg
```

Isto gera `EcoOrd_0.5.0.tar.gz`. Registe o SHA-256:

```powershell
Get-FileHash .\EcoOrd_0.5.0.tar.gz -Algorithm SHA256
```

Depois, o check (a etapa principal; demora vários minutos porque
reconstrói as vinhetas e corre os exemplos e os testes):

```powershell
$env:_R_CHECK_FORCE_SUGGESTS_="false"
$env:LC_ALL="C.utf8"
R CMD check --as-cran .\EcoOrd_0.5.0.tar.gz
```

**Notas sobre as variáveis de ambiente:**

- `_R_CHECK_FORCE_SUGGESTS_=false` só é necessária se `adespatial`
  ou `BiodiversityR` não estiverem instalados (ver §3). Se ambos
  instalarem, **não** defina a variável: o check completo é mais
  forte. Registe qual dos dois casos foi usado.
- `LC_ALL=C.utf8` evita um WARNING espúrio de locale no Linux;
  no Windows o locale é gerido de outra forma e a variável é
  inócua — pode defini-la na mesma, para manter o procedimento
  idêntico, ou omiti-la e registar a escolha.

No fim, o `R CMD check` imprime uma linha `Status:`. Copie-a
literalmente para o relatório. O resultado esperado é:

```text
Status: 0 ERROR, 0 WARNING, 3 NOTEs
```

Os 3 NOTEs esperados são os mesmos do Linux (ver §7). Guarde o log
completo: ele fica em `C:\EcoOrd\check-windows\EcoOrd.Rcheck\00check.log`.

Se o check terminar com `Status: 0 ERROR, 0 WARNING, 1 NOTE` ou
outro número de NOTEs, **não** é automaticamente um problema:
compare cada NOTE com a lista do §7 e registe os que sobram.

# 6. Suíte testthat e exemplos

**[executar no Windows]** O `R CMD check` já corre os testes e os
exemplos, mas corra a suíte diretamente para obter a contagem
detalhada (útil se o check falhar antes dos testes):

```powershell
Rscript -e "library(testthat); library(EcoOrd); test_dir('C:\EcoOrd\pkg\tests\testthat', reporter='summary')"
```

Resultado esperado **[verificado em Linux, a confirmar no Windows]**:
cerca de **714 expectativas passadas, 0 falhas, 1 warning, 2 pulados**.
O warning esperado é do motor `decorana` (`test-preflight`:
"residual bigger than tolerance on axis 1") — é do motor, não do
pacote, e não é suprimido. Os 2 pulados são os testes de comparação
com `adespatial` e `BiodiversityR` (só correm se esses pacotes
estiverem instalados). Um warning adicional `timedatectl` pode
aparecer no Linux sem systemd; no Windows não se aplica.

Verifique também os exemplos do `EO_report_bundle()`:

```powershell
Rscript -e "example('EO_report_bundle', package='EcoOrd')"
```

Os três exemplos (ecológico com `dune`, agronómico com RDA do solo
em DBC e diagnóstico com DCA do gradiente simulado) devem correr
sem erro e escrever os três ficheiros HTML em `tempdir()`.

# 7. Os 3 NOTEs esperados (e o que NÃO é esperado)

Estes 3 NOTEs são conhecidos, justificados e iguais no Linux
**[verificado em Linux]**:

1. **CRAN incoming / New submission** — o pacote ainda não foi
   submetido ao CRAN, e as URLs `https://github.com/wep69/EcoOrd`
   e `.../issues` devolvem 404 porque o repositório ainda não
   existe. Desaparece quando o repositório for criado.
2. **Imports declarados e não usados diretamente** — `graphics`,
   `methods` e `permute` são declarados em `Imports` mas não são
   chamados diretamente pelo código (são usados indiretamente
   pelos motores). É um NOTE informativo, não um erro.
3. **Validação HTML ignorada** — o `tidy` (HTML Tidy) não está
   instalado, por isso o check salta a validação HTML do manual.
   Instalar o `tidy` elimina este NOTE.

**Não esperado:** qualquer ERROR ou WARNING; NOTEs sobre ficheiros
em falta, `Collate` incompleto, documentação `.Rd` com problemas
(`checkRd`), exemplos que falham, ou URLs inválidas fora das duas
acima. Cada NOTE fora da lista é um achado: copie o texto exato
do log para o relatório.

# 8. Critérios de aprovação (W-01 a W-08)

| ID | Critério | Como verificar |
|---|---|---|
| W-01 | R 4.6.2+ e Rtools instalados; `R --version` e `pandoc --version` respondem | §2 |
| W-02 | Dependências instaladas; versões registadas em `00-versions.txt` | §3 |
| W-03 | `R CMD INSTALL` do código-fonte termina sem erro | §4 |
| W-04 | `R CMD build` gera `EcoOrd_0.5.0.tar.gz` com SHA-256 registado | §5 |
| W-05 | `R CMD check --as-cran`: 0 ERROR, 0 WARNING; NOTEs só os 3 do §7 | §5, §7 |
| W-06 | testthat: 0 falhas; warnings só o do `decorana`; 2 pulados só se os Suggests faltarem | §6 |
| W-07 | Exemplos de `EO_report_bundle()` correm e escrevem 3 HTML | §6 |
| W-08 | Evidências enviadas no formato do §9, com a linha `Status:` literal | §9 |

A validação Windows é **aprovada** quando W-01 a W-08 passam, ou
quando as falhas são NOTEs explicados no §7. Um ERROR ou WARNING
não explicado reprova a validação até ser corrigido e repetido.

# 9. Formato de envio das evidências

**[executar no Windows]** Envie um `.zip` com:

- `00-versions.txt` — versões dos pacotes instalados (§3).
- `00check.log` — log completo do `R CMD check`
  (`EcoOrd.Rcheck\00check.log`).
- A linha `Status:` copiada literalmente, e o SHA-256 do tarball.
- A saída do `test_dir()` (§6) e do `example('EO_report_bundle')`.
- Uma tabela W-01 a W-08 com PASS/FAIL e, para cada FAIL, o texto
  exato do erro.
- A versão do Windows (`winver`), do R (`R.version.string`) e do
  Rtools, e se `adespatial`/`BiodiversityR` instalaram ou não
  (e, nesse caso, se o check usou `_R_CHECK_FORCE_SUGGESTS_=false`).

Nomeie o ficheiro `EcoOrd-0.5.0-validacao-windows-11-AAAA-MM-DD.zip`
e indique a data da corrida. Guarde também uma cópia local em
`C:\EcoOrd\check-windows\`.

# 10. Diagnóstico de falhas comuns

| Sintoma | Causa provável | Ação |
|---|---|---|
| `R` não é reconhecido no PowerShell | R fora do `PATH` | Reinstale o R marcando "Add to PATH", ou use o caminho completo `C:\Program Files\R\R-4.6.2\bin\R.exe` |
| `R CMD check` falha: `pdflatex not found` | LaTeX ausente | Instale o TinyTeX (§2, passo 5) e repita |
| `R CMD check` falha: vignette não constrói | Pandoc ausente ou velho | Instale o Pandoc 3.7+ (§2, passo 4) |
| `installation of package 'X' had non-zero exit status` | Rtools ausente ou fora do `PATH` | Instale o Rtools 4.6 com a opção de `PATH` (§2, passo 2) |
| `files ... missing from 'Collate' field` | `DESCRIPTION` inconsistente | Defeito bloqueante: registe e pare (§4) |
| Check dá 1 ERROR só por Suggests ausentes | `adespatial`/`BiodiversityR` em falta e a variável não definida | Defina `_R_CHECK_FORCE_SUGGESTS_=false` e repita (§5) |
| `cannot open file '...EcoOrd.Rcheck\00check.log'` | Pasta de check removida | O log está em `EcoOrd.Rcheck\` dentro da pasta de trabalho; não apague antes de copiar |
| Teste falha só no Windows (caminhos) | Caminho com espaços ou acentos | Mova o pacote para `C:\EcoOrd\` (§3) e repita |
| `timedatectl` ou erros de `systemd` | Não se aplica ao Windows | Ignore: é um aviso ambiental do Linux |
| Exemplos lentos (NMDS com muitos inícios) | `nstarts` alto no exemplo | Os exemplos do pacote usam `nstarts` pequeno; se um exemplo demorar mais de 5 minutos, registe o tempo e pare |
| `pandoc` devolve erro de codificação | Ficheiro `.Rmd` com BOM ou acentos mal codificados | Verifique que os `.Rmd` estão em UTF-8 sem BOM; registe o erro exato |

# 11. O que este guia não cobre

- Publicação no CRAN ou no GitHub (fora do âmbito da Fase 6C).
- Validação no macOS ou noutras distribuições Linux (o executor
  cobre o Linux; o macOS fica para trabalho futuro).
- Renderização interativa 3D (`plotly`/WebGL): o Windows valida a
  estrutura do objeto `plotly` e o fallback estático, não o
  renderizador WebGL, tal como no Linux.
- A auditoria visual das figuras (30/30 na Fase 5, feita no Linux):
  se gerar figuras no Windows, compare visualmente uma amostra
  com as figuras de referência em `working/figuras-fase5/depois/`.

# 12. Exemplo de saída esperada

Use estes blocos como referência ao comparar a sua corrida. Os
valores numéricos são os valores congelados de referência, medidos
no Linux **[verificado em Linux]**; no Windows devem ser idênticos
dentro das tolerâncias indicadas, porque os motores (`vegan`, `ape`)
são os mesmos e os dados são os mesmos.

## 12.1 Linha `Status:` do `R CMD check`

```text
Status: 0 ERROR, 0 WARNING, 3 NOTEs
```

Se a sua corrida der `0 ERROR, 0 WARNING, 2 NOTEs` (por exemplo,
porque o `tidy` está instalado e o NOTE da validação HTML
desaparece), registe-o: é melhor do que o esperado, não pior.
Se der `0 ERROR, 0 WARNING, 4 NOTEs`, liste o NOTE extra no
relatório — pode ser um aviso novo do R 4.6.x no Windows.

## 12.2 Valores numéricos de referência (dune, Bray-Curtis, Lingoes)

```text
PCoA axis 1: 29.54% of inertia
PCoA axis 2: 18.23% of inertia
PCoA axis 3:  9.10% of inertia
Broken-stick, axis 3: 10.49%
NMDS stress (k = 2): 0.1183
```

Estes valores vêm de `EO_table()` e são verificados pelo executor
(`smoke-r`). Se divergirem mais de 0,01 pontos percentuais (ou
0,0001 no stress), pare e registe: é uma divergência numérica
real, não um problema de arredondamento.

## 12.3 Resumo esperado do `test_dir()`

```text
[ FAIL 0 | WARN 1 | SKIP 2 | PASS 714 ]
```

O WARN 1 é o aviso do motor `decorana` (§6); os SKIP 2 são os
testes de comparação com `adespatial` e `BiodiversityR` quando
esses pacotes não estão instalados. Se os dois `Suggests`
instalarem no Windows, os SKIP passam a 0 e o PASS sobe
em conformidade — registe qual dos dois casos ocorreu.

## 12.4 `EO_report_bundle()` ponta a ponta

```r
eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
f <- EO_report_bundle(eo, bootstrap = bt, group = dune.env$Management,
                      file = "C:/EcoOrd/relatorio-dune.html",
                      overwrite = TRUE)
file.exists(f)  # TRUE
```

O HTML gerado deve ter mais de 10 KB, conter as secções
"Metadata", "Consolidated table", "Figures", "Bootstrap
uncertainty" e "Reproducibility", e duas figuras embutidas
(`data:image/png;base64,`). Não deve conter referências
externas (`src="http` ou `href="http`) nem os dados brutos,
que só entram com `include.raw = TRUE` e `raw.data`.

## 12.5 Checklist final antes de enviar

- [ ] `00-versions.txt` guardado (§3).
- [ ] `00check.log` copiado (§5).
- [ ] Linha `Status:` literal no relatório (§9).
- [ ] SHA-256 do tarball registado (§5).
- [ ] Tabela W-01 a W-08 preenchida (§8).
- [ ] Caso de `adespatial`/`BiodiversityR` registado (§3).
- [ ] Data da corrida e versões do Windows/R/Rtools indicadas (§9).
