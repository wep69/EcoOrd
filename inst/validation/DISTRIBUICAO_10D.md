# EcoOrd 0.6.0.9063 | distribuição da candidata

O ZIP da árvore-fonte não é um binário Windows, não é um tar.gz gerado por R CMD build e não representa aprovação para CRAN. A validação nativa permanece pendente. A documentação técnica da 10C é preservada com sua identificação original; não houve mudança na API estatística.

O kit externo contém o ZIP, `manifest.json` (SHA-256 e tamanho do ZIP e de cada arquivo), este guia, `distribution_10D.py` e `SHA256SUMS.txt`. Extraia o kit em diretório novo. Compare primeiro o SHA-256 do ZIP e do manifesto com os valores divulgados por um canal confiável independente. Em PowerShell:

```powershell
Get-FileHash .\EcoOrd_0.6.0.9063_10D.zip -Algorithm SHA256
Get-FileHash .\manifest.json -Algorithm SHA256
py -3 -B .\distribution_10D.py verify --archive .\EcoOrd_0.6.0.9063_10D.zip --manifest .\manifest.json
```

O manifesto não contém seu próprio hash. Os hashes detectam alterações em relação a uma referência confiável, mas não são assinatura digital nem prova de autoria. Não execute um verificador recebido de fonte não confiável. O comando não extrai ou executa código R.

Após PASS, extraia o ZIP fonte em diretório novo, por exemplo `fonte`, e verifique a árvore extraída antes de executar qualquer script:

```powershell
Expand-Archive -LiteralPath .\EcoOrd_0.6.0.9063_10D.zip -DestinationPath .\fonte
py -3 -B .\distribution_10D.py verify --archive .\EcoOrd_0.6.0.9063_10D.zip --manifest .\manifest.json --source .\fonte\EcoOrd
py -3 -B .\fonte\EcoOrd\inst\validation\windows_runner_10B.py --pkg .\fonte\EcoOrd --output .\validacao --profile full --dry-run
```

Use diretórios de saída novos fora da fonte. Para execução real, consulte `VALIDACAO_LOCAL_10B.md`, configure R e suas bibliotecas e remova `--dry-run`. A publicação não é automatizada. Após validação e revisão humana, o artefato R deve ser gerado pelo R CMD build e conferido com R CMD check; registre seu hash separadamente, sem reutilizar o hash do ZIP.

Para reproduzir o ZIP da fonte intacta:

```powershell
py -3 -B .\distribution_10D.py build --source .\fonte\EcoOrd --output .\reproducao
```

A ordem, data dos membros, permissões e nível de compressão são fixos. A igualdade binária é testada no mesmo ambiente Python/zlib; versões distintas de compressor podem gerar bytes diferentes. O manifesto verifica a lista integral de arquivos regulares, não diretórios vazios ou permissões locais. A árvore extraída deve estar limpa; arquivos adicionais, inclusive caches Python, invalidam a verificação. Use `-B` para evitar caches. Não há assinatura digital nem verificação nativa de junctions/reparse points em Windows nesta etapa. O verificador destina-se ao arquivo de distribuição de confiança, não a ZIPs arbitrários de grande porte.
