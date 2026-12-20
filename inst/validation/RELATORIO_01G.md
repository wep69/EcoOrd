# Relatório 01G da auditoria consolidada

Versão base 0.6.0.9006; candidato 0.6.0.9007. A inspeção foi feita sobre o ZIP da subfase 01F. R e Rscript ausentes. O driver Python foi compilado e executado até a detecção do ambiente, com saída 2 e registro MISSING. Nenhuma execução de R foi realizada.

## Dependências

As 10 restrições numéricas de versão para pacotes externos existentes no DESCRIPTION foram confirmadas em páginas e arquivos CRAN (ver dependency-audit-01G.csv). Existência não demonstra necessidade nem compatibilidade conjunta. A versão mínima de R foi mantida em 4.1.0; a matriz de versões segue pendente. A presença de linewidth em ggplot2 é uma motivação concreta para 3.4.0. Retiradas as declarações diretas de graphics e methods, sem referências explícitas no código R; acrescentado tools, usado por EO_save_plot. A classificação continua sujeita ao check de dependências. permute é usado diretamente. glmnet é necessário apenas ao motor NCCA, mas permanece em Imports enquanto a conversão a Suggests não puder ser validada em exemplos, testes, bootstrap e vinhetas. ade4, BiodiversityR e adespatial permanecem opcionais e servem às comparações numéricas. Não foi medida a árvore transitiva instalada. E-mail mantido; a comparação anterior dos DESCRIPTION dos irmãos registrou o mesmo endereço.

## Tamanho e documentação

ZIP 01F: 1,841,157 bytes. Conteúdo descompactado: 3,422,218 bytes. inst/: 2,383,929 bytes. PDFs: 1,490,210 bytes (43.5% do conteúdo). Atlas: 863,923 bytes. O tamanho não justifica remover o atlas agora; manter os ativos originais e considerar separar material didático no release, após build real. CRAN recomenda documentação de tamanho mínimo e até 5 MB; o tamanho do ZIP não equivale ao tarball ou ao pacote instalado. Fonte: https://cran.r-project.org/web/packages/policies.html. Corrigida contagem de 28 SVG no README, títulos das 13 vinhetas sem dois pontos quando havia o separador, e cabeçalho de versão. PDFs anteriores não foram recompilados.

## Consolidação das lacunas

A01 NCCA, A02 CAP, A03 Procrustes, A04/A05 permutações, A07 entradas, A08 espectro, A09 IDs, A10 geometria e A16 estabilidade possuem correções candidatas das fases anteriores. Nenhuma está certificada por R. A06 pseudorrepetição e A09 multiplicidade ainda têm partes em aberto; A11 contribuições, A12 PERMDISP, A15 bootstrap, A19 referências e A21 harmonização continuam pendentes. A13 dependências revisada; A14 reprodução histórica pendente; A17 contagem corrigida; A18 distribuição a reavaliar; A20 textos inferenciais a revisar integralmente. A matriz original é preservada separadamente, pois contém estados do diagnóstico inicial.

## Validador

Novo driver Python portátil, sub-processos sem shell, diretórios novos, biblioteca de instalação própria, check com Suggests exigidos, relatório CSV/JSON, hashes do tarball, logs de testes, replay opcional dos 31 exemplos históricos. Smoke usa identidades de geometria, broken-stick por posto positivo e comparação CCA com vegan em vez de números congelados obsoletos. O teste de estresse NMDS é apenas de sanidade, não de equivalência. A reprodução histórica completa e a calibração permanecem pendentes. A execução do perfil full antigo foi explicitamente redirecionada para o novo procedimento, que requer Python. O código estatístico e NAMESPACE não foram alterados nesta subfase.

## Próxima fase

02A. Revisão das referências históricas, identificação de duplicatas e confirmação de DOI, metadados e documentação dos motores. Depois 02B, estudo de PERMDISP/PERMANOVA e métodos de interpretação de dispersão. Os resultados do check local devem ser revistos na etapa 10.
