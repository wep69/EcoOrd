# EcoOrd 0.6.0.9011

## Subfase 02D. Curvas de resposta principais

Base: EcoOrd 0.6.0.9010 (02C). Implementação candidata, sem execução em R.

- EO_prc: motor vegan::prc, dados não negativos, transformação explícita (none, log1p, hellinger), referência obrigatória, ordem temporal registrada. Exige pelo menos dois tempos e duas unidades experimentais independentes por tratamento (não observações); perfis completos, tratamento e bloco constantes na unidade. Não exclui linhas nem muda a ordem dos dados.
- Testes optativos, por plano EO_permutation_plan com justificativa, IDs, unidades, tempos e blocos conferidos. Cada permutação preserva os perfis inteiros e a posição temporal. O plano precisa alterar a alocação de tratamento em pelo menos um sorteio. Índices estruturalmente válidos não certificam permutabilidade residual. Blocos restringem permutação, não são covariáveis no ajuste.
- Testes global e do primeiro eixo, via anova do vegan, modelo reduzido, p e EP Monte Carlo aproximado com contagem efetiva verificada. Enumeração completa válida tem EP de amostragem zero. Estatísticas nulas ausentes/não finitas ou falhas impedem emissão de valor-P. Nenhum ajuste conjunto de multiplicidade. Teste global não é teste isolado da interação.
- Tabelas via EO_table: eixos, curvas, pesos, inércia, testes. Pesos quadráticos relativos são descritivos, não cos² nem efeitos inferenciais por espécie. Sinal conjunto de curva e pesos é arbitrário. Escala sites da summary.prc.
- EO_plot_prc: trajetórias categóricas e pesos assinados, seleção top N, texto alternativo, paleta existente, objetos ggplot2 compatíveis em princípio com EO_save_plot. Não contém intervalos de confiança.
- Vinheta v14-prc: pyrifos (vegan) e exemplo agronômico simulado com seis parcelas independentes. Quatro blocos testthat verificam interface e geometria vegan, inferência, rejeição de dados e blocos. Nenhum teste R executado.
- Não foram acrescentadas dependências. API anterior e cookbook histórico preservados. Documentos PDF antigos não recompilados.

## Referências consultadas

Van den Brink PJ, ter Braak CJF (1999). Principal response curves: Analysis of time-dependent multivariate responses of biological community to stress. Environmental Toxicology and Chemistry 18(2), 138-148. https://doi.org/10.1002/etc.5620180207. Metadados conferidos na página editorial https://academic.oup.com/etc/article-abstract/18/2/138/7829948.

Interface e exemplo do motor: https://vegandevs.github.io/vegan/reference/prc.html. Implementação consultada: https://rdrr.io/cran/vegan/src/R/summary.prc.R e https://rdrr.io/cran/vegan/src/R/anova.cca.R. Nenhuma execução externa foi alegada.

## Gate local

Executar o novo test-prc.R junto à suíte e compilar v14-prc.Rmd no perfil full do validador acumulado. Verificar igualdade com vegan, inércia total, referência zero, equivalência de permutações e enumeração em três blocos, texto alternativo e renderização. Investigar diferenças ou avisos antes de certificar. Calibrar erro tipo I em cenários de dependência temporal e variâncias diferentes. A integração com EO_report_bundle, bootstrap por unidades, bandas, comparação de eixos e estruturas incompletas/complexas permanecem pendentes; não utilizar bootstrap de linhas. R e Rscript não disponíveis nesta execução; análise lexical não é parse R.
