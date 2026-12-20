# Relatório técnico 06G

Versão 0.6.0.9044. Base cumulativa 0.6.0.9043, subfase 06F. Revisão editorial dos exportadores HTML, LaTeX, DOCX, XLSX e CSV, sem alteração dos motores estatísticos.

Correções: validação das strings editoriais contra o formatador e das contagens de ausências antes da exportação; separador de milhares desabilitado explicitamente; proteção adicional de prefixos CSV precedidos por caracteres Unicode de formatação; legendas literais de coleções em longtable com caption* para não duplicar a numeração visível. O contador interno pode avançar. Datas e instantes não são reformatados pelo auditor, por dependência de fuso. Uma alteração que produza a mesma string arredondada não é detectável por este critério. A conferência não valida inferência nem prova autenticidade.

Quatro blocos de testes novos, incluindo coleção com os cinco formatos e recuperação numérica. A compilação independente LuaLaTeX (duas execuções) confirmou a legenda única Tabela 2. Resultados, R² e a notação científica; não executou o exportador R. R e Rscript ausentes: testes, R CMD check, exportações reais, inspeção visual e calibração continuam pendentes. Validador estrutural executado com saída 2 por ausência de R. Consulte VALIDACAO_LOCAL_06G.md e scientific-gates-06G.csv. Procedimentos aplicados manualmente, sem execução dos skills científicos personalizados.
