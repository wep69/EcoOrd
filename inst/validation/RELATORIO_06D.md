# Relatório técnico 06D

EcoOrd 0.6.0.9041. Base: ZIP 0.6.0.9040 da subfase 06C.

## Implementação

- `EO_export_table()` aceita extensão `.docx` ou formato explícito `docx`. O novo argumento `docx_options` é acrescentado ao final da assinatura, preservando chamadas anteriores. HTML e LaTeX não precisam das dependências Word.
- `officer` >= 0.6.8 e `flextable` >= 0.9.8 são dependências opcionais declaradas em Suggests. O backend valida sua disponibilidade e versão, cria células editáveis, cabeçalhos repetidos, tema booktabs, alinhamento numérico, fontes configuráveis e notas literais. A notação científica das colunas numéricas recebe sobrescritos editáveis, preservando a mantissa e o separador decimal. Identificadores textuais não são convertidos.
- Documentos novos usam A4, margens de uma polegada, retrato ou paisagem. Com template DOCX, o conteúdo existente é mantido e a tabela é acrescentada ao final; orientação explícita é recusada para evitar alterações de layout. Estilos de parágrafo opcionais devem existir. O template não pode ser o destino. A numeração é um rótulo explícito e não um campo SEQ. A formatação das células é própria do exportador, não uma cópia do estilo tabular institucional.
- A largura é limitada pela página menos as margens laterais; tabelas excessivamente largas são rejeitadas com orientação de seleção explícita de colunas ou paisagem. Tabelas vazias recebem mensagem editorial. Os dados originais não são alterados nem truncados. Não há novos ajustes, testes ou reamostragem.
- Cinco blocos novos de testes, documentação Rd atualizada, vinheta bilíngue e verificação opcional no smoke local. O perfil full exige as dependências de Suggests e revisão dos skips.

## Validação e limites

O validador estrutural executado retornou source-inventory PASS e R-runtime MISSING (saída 2). R e Rscript estão ausentes. Os testes de exportação, incluindo inspeção OOXML, tabela com 200 linhas, orientação, template, caracteres especiais e preservação de dados, foram escritos, mas não executados. Nenhum DOCX produzido pelo pacote foi renderizado neste ambiente. A inspeção visual e a validação de fontes, paginação, estilo, sobrescritos e layout em Microsoft Word ou LibreOffice ficam para o PC local. Templates complexos com múltiplas colunas, recuos e seções especiais precisam de verificação individual. A numeração sequencial automática não foi implementada. O arquivo DOCX é editorial e não uma serialização dos números com precisão integral. Procedimentos manuais; skills científicos personalizados não executados.

## Referências técnicas

- https://davidgohel.github.io/officer/reference/read_docx.html
- https://davidgohel.github.io/officer/reference/docx_dim.html
- https://davidgohel.github.io/flextable/reference/set_table_properties.html
- https://davidgohel.github.io/flextable/reference/theme_booktabs.html
- https://davidgohel.github.io/flextable/reference/as_sup.html
