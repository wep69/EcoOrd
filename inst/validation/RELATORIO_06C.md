# Relatório técnico 06C

EcoOrd 0.6.0.9040. Base: ZIP 0.6.0.9039 da subfase 06B.

## Implementações

- `EO_export_table()` escreve a apresentação de um objeto `EO_publication_table` em HTML ou LaTeX UTF-8, com seleção pelo sufixo ou formato explícito compatível.
- HTML independente ou fragmento, título, cabeçalhos de coluna, unidades, alinhamento numérico, rolagem horizontal e notas. O conteúdo literal é escapado, inclusive os títulos e atributos de acessibilidade. Para inserir fragmentos em documentos HTML estritamente conformes, transfira o bloco de estilo ao cabeçalho do documento receptor.
- LaTeX independente ou fragmento, regras `booktabs`, `longtable` com repetição de cabeçalhos ou `tabular` para tabelas curtas. Notação científica numérica em potência de dez, símbolos selecionados em modo matemático e escape dos caracteres especiais. O separador decimal e a mantissa de exibição são preservados. Quebras de linha e tabulações de texto tornam-se espaços no LaTeX.
- Dados e metadados do objeto permanecem inalterados; sem novos testes, reamostragem, truncamento ou conversão para porcentagem. Tabelas sem linhas recebem mensagem explícita; tabelas sem colunas são rejeitadas. Não há sobrescrita por padrão.
- Cinco blocos de testes R, documentação Rd, vinheta bilíngue e teste de integração no validador local. Sem dependências R novas.

## Verificação e limites

O inventário estrutural passou com 79 exportações, 79 páginas Rd e 22 classes tabulares. R e Rscript ausentes; código de saída 2. A compilação de um modelo LaTeX independente, com 200 linhas hipotéticas, caracteres especiais e potência de dez, foi executada duas vezes com LuaLaTeX e gerou cinco páginas sem mensagens de caracteres ausentes ou caixas overfull na segunda compilação. Esse modelo não foi produzido pela função R e não comprova sua execução. Os testes de R, parse, R CMD check, exportação efetiva e inspeção visual permanecem pendentes. A compilação de arquivos reais requer LuaLaTeX ou XeLaTeX, fontes compatíveis e pacotes LaTeX. Tabelas largas podem exigir paisagem ou seleção de colunas; `longtable` divide páginas, não colunas. HTML e LaTeX são formatos de apresentação, não serialização exata dos dados numéricos. A integração automática com relatório e demais formatos fica para as subfases subsequentes. Procedimentos manuais, sem execução de skills científicos personalizados.
