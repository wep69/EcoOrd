# EcoOrd 0.6.0.9064 | validação final da candidata (10E)

**Estado inicial: PENDING_EVIDENCE.** A implementação foi encerrada, mas a validação nativa, a revisão humana e a publicação não foram realizadas. Este ZIP é a árvore-fonte, não um pacote binário nem o tar.gz produzido por R CMD build. O mínimo declarado de R 4.1.0 permanece não validado. O manual e os resultados históricos continuam identificados pelas versões de origem.

## 1. Preparar o PC Windows 11

Use Python 3.9+, R estável suportado, Rtools correspondente quando necessário, Pandoc, TeX e bibliotecas R provisionadas conforme `VALIDACAO_LOCAL_10A.md`. Não instale dependências automaticamente por este executor. Prepare um segundo ambiente com versões efetivamente distintas das dependências relevantes; a comparação não demonstra por si só compatibilidade com o mínimo declarado. Escolha caminhos curtos, locais e fora de pastas sincronizadas. Preserve a fonte intacta e utilize uma saída nova por tentativa.

Extraia o kit externo para uma pasta nova. Abra PowerShell nessa pasta. Compare os hashes do ZIP e do manifesto com os divulgados em um canal confiável, antes de executar os scripts. Os hashes não são assinatura digital.

```powershell
Get-FileHash .\EcoOrd_0.6.0.9064_10E.zip -Algorithm SHA256
Get-FileHash .\manifest.json -Algorithm SHA256
py -3 -B .\distribution_10D.py verify --archive .\EcoOrd_0.6.0.9064_10E.zip --manifest .\manifest.json
if ($LASTEXITCODE -ne 0) { throw 'Falha de integridade' }
Expand-Archive -LiteralPath .\EcoOrd_0.6.0.9064_10E.zip -DestinationPath .\fonte
```

Não reutilize `fonte` se já existir. Os scripts a seguir verificam a árvore completa antes de executar qualquer código R. O executor não instala software nem publica. Use somente arquivos confiáveis; o manifesto não autentica a origem.

## 2. Planejar e executar

```powershell
$Rbin = Read-Host 'Pasta bin do R primario'
$Deps = Read-Host 'Biblioteca primaria de dependencias'
$R2 = Read-Host 'Pasta bin do R secundario'
$Deps2 = Read-Host 'Biblioteca secundaria de dependencias'
$Output = Read-Host 'Novo diretorio absoluto de resultados'
$Common = @('--archive', '.\EcoOrd_0.6.0.9064_10E.zip', '--manifest', '.\manifest.json', '--source', '.\fonte\EcoOrd')
$Run = @('--output', $Output, '--profile', 'full', '--r-bin', $Rbin, '--dependency-lib', $Deps, '--secondary-r-bin', $R2, '--secondary-lib', $Deps2)
py -3 -B .\candidate_10E.py run @Common @Run --dry-run
if ($LASTEXITCODE -ne 0) { throw 'Plano invalido' }
py -3 -B .\candidate_10E.py run @Common @Run
$LASTEXITCODE
```

O `--dry-run` não cria a saída nem executa R. Para diagnóstico isolado, execute `run` com `--profile static` ou `--profile smoke`, sem argumentos secundários e com nova saída. O perfil completo inclui static, smoke, primary (release-suite) e secondary (referências numéricas). A ausência do secundário mantém o dossiê pendente. O código 2 é esperado quando faltam evidências ou revisão; não significa aprovação. Código 1 indica falha, 130 indica interrupção quando registrada, 0 no planejamento significa apenas plano válido. A opção `--benchmark-timeout` restringe cada benchmark, não a suíte inteira. Após interrupção, confirme manualmente que todos os processos R terminaram.

## 3. Examinar evidências

Consulte `$Output\candidate.json` e `run\execution.json`. Os logs externos e internos, a calibração (384 endpoints), os benchmarks (141 tentativas), a equivalência numérica, os exemplos, os artefatos e `run\primary\build` devem ser preservados. Não use logs históricos ou smoke como substitutos de full. Revise todos os NOTEs do R CMD check, warnings, skips, convergência, falhas de reamostragem, resultados de cobertura e poder, restrições de permutação, os 20 itens editoriais e a matriz de dependências. Não altere arquivos de evidência para obter aprovação. Uma correção de fonte exige nova candidata e nova validação.

## 4. Registrar revisão

Somente com `PENDING_REVIEW` em `candidate.json`, copie `run\dossier\review-template.csv` para um novo arquivo externo. Preencha os 12 critérios sem alterar identificadores, textos ou selo. Use status ACCEPT ou REJECT, nome do revisor, data ISO, justificativa e caminhos existentes em `run\dossier\evidence.json` separados por ponto e vírgula. PENDING mantém a revisão incompleta. O selo vincula o formulário às evidências originais. Preserve os arquivos exatamente como produzidos.

```powershell
$Review = Read-Host 'Caminho do CSV preenchido'
$ReviewOut = Read-Host 'Novo diretorio absoluto para auditoria da revisao'
py -3 -B .\candidate_10E.py review @Common --run "$Output" --review "$Review" --output "$ReviewOut"
$LASTEXITCODE
```

O resultado `REVIEW_RECORDED_NOT_RELEASED` (código 0 nesta operação) registra a revisão, **não** concede autorização. O auditor recalcula as evidências e rejeita um selo diferente. `NO_GO` exige investigação; `PENDING_EVIDENCE`/`PENDING_REVIEW` exigem completar evidências ou revisão. Não publique automaticamente. Cabe aos responsáveis confirmar o tar.gz exato e seu SHA-256, direitos/licenças, metadados, compatibilidade declarada, critérios científicos e política do destino (CRAN/GitHub). Uma eventual versão pública com novo número precisa ser reconstruída e validada novamente; não renomeie o tar.gz de desenvolvimento para simular uma versão pública.

## 5. Limitações

O verificador controla arquivos regulares e seus hashes, não autoria, assinatura digital ou todos os tipos de reparse points do Windows. Não há limite global de duração ou garantia de encerrar processos descendentes. Não há instalação, envio, publicação ou autorização automática. A revisão humana é necessária mesmo com todos os testes computacionais aprovados. Os critérios de triagem científica são propostas e não substituem análise metodológica. A validação da versão mínima, plataformas adicionais e auditoria visual devem ser documentadas no PC local.
