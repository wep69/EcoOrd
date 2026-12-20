# Relatório 02A | Auditoria das referências

EcoOrd 0.6.0.9008, 15/12/2026.

- 28 registros históricos examinados; 27 correspondências título/DOI, uma confirmação ISBN/editora sem nova resolução do DOI. Oito correspondências históricas dependem de índices secundários; os demais campos bibliográficos não foram todos auditados exaustivamente.
- Quatro referências adicionadas: Anderson (2006), Phipson e Smyth (2010), ter Braak (1986), Anderson e Walsh (2013).
- 32 registros em BibTeX e RIS, chaves e DOIs coerentes; bibliografia da vinheta idêntica à central. Autoria coletiva de Jiang et al. recuperada e sufixo de Gauch corrigido.
- 12 versões de pacotes observadas nas páginas CRAN; não são evidência de instalação. BiodiversityR declara GPL-3. Comparações detalhadas de métodos recentes ficam para 02B.
- Vinheta v10 revisada para não confundir evidência histórica e candidata, PCA com CCA ou CAP com dbRDA; associação não implica causalidade; diagnóstico de dispersão não foi implementado nesta fase.
- Código R, testes, NAMESPACE e cookbook preservados byte a byte. Nenhuma execução R, compilação de vinhetas ou atualização dos PDFs históricos. Crossref indisponível, fontes externas registradas na matriz. O estado de compatibilidade de versões mínimas continua aberto.

## Próxima subfase 02B

Revisão metodológica de PERMDISP, PRC, MEM/dbMEM, RLQ/quarto canto, SIMPER, espécies indicadoras e ordenação baseada em modelos; priorização de adaptadores e critérios de aceitação.
