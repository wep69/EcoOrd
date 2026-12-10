#!/usr/bin/env python3
"""Gera os 28 infograficos SVG do EcoOrd 0.6.0 (subfase 6B, Fase 6; 25-28 na Fase 7E).

Regra central: numeros SOMENTE de resultados ja registrados/congelados
(FASE5-relatorio.md, valores confirmados pelo coordenador). Apenas 4
infograficos sao quantitativos (07, 08, 12, 20); todo o resto e diagrama
conceitual e esta marcado como ESQUEMATICO no infografico e no catalogo.

Uso:  python3 generate_infographics.py
Saidas (relativas a inst/infographics/):
  svg/INFOGRAFICO-NN-titulo.svg   (28 arquivos)
  catalogo-infograficos.csv
  indice.html
  atlas-infograficos.pdf          (28 paginas A4, uma por infografico)
"""
import csv
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from svgkit import Doc, OI, INK, MUTED, RULE, CW, MARGIN, W, H, wrap  # noqa: E402
import diagrams as dg  # noqa: E402

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG_DIR = os.path.join(BASE, "svg")

THEMES = {
    # nome, cor do tema (faixa/chip), cor do texto do chip,
    # cor de texto sobre branco (escurecida quando o tema claro tem pouco
    # contraste: laranja, roxo-avermelhado, azul-ceu e amarelo)
    "A": ("Fundamentos", OI["blue"], "#FFFFFF", OI["blue"]),
    "B": ("PCoA e correcoes", OI["vermillion"], "#FFFFFF", OI["vermillion"]),
    "C": ("NMDS e CA/DCA", OI["bluish_green"], "#FFFFFF", OI["bluish_green"]),
    "D": ("Metodos restritos", OI["orange"], "#000000", "#8A6100"),
    "E": ("RDA e particao de variacao", OI["reddish_purple"], "#000000",
          "#9C4A78"),
    "F": ("Incerteza e bootstrap", OI["sky_blue"], "#000000", "#1F6E9E"),
    "G": ("Graficos de publicacao", OI["black"], "#FFFFFF", OI["black"]),
    "H": ("Interpretacao e relato", OI["yellow"], "#000000", "#7A6E00"),
    "I": ("CCA", OI["reddish_purple"], "#000000", "#9C4A78"),
}

# fontes dos numeros quantitativos (citadas nos infograficos e no catalogo)
SRC_PCOA = ("FASE5-relatorio.md \u00a72.2 (valores confirmados pelo "
            "coordenador a partir do pacote instalado): PCoA dune "
            "(Bray-Curtis, Lingoes), eixos 1\u20133 = 29,54 / 18,23 / 9,10% "
            "de inercia; broken-stick do eixo 3 = 10,49%.")
SRC_NMDS = ("FASE5-relatorio.md \u00a72.2: NMDS dune (k = 2), stress = "
            "0,1183; diagrama de Shepard R\u00b2 = 0,986 = 1 - stress\u00b2.")
SRC_VAR = ("FASE5-relatorio.md \u00a72.2: CA dune, autovalor do eixo 1 = "
           "0,5360, inercia total = 2,1153; dbRDA dune, R\u00b2 = 0,3742, "
           "R\u00b2 ajustado = 0,2073, p = 0,002 (permutacao).")
SRC_VAL = ("FASE5-relatorio.md \u00a72.2 e Fase 4 (cobertura simulada): "
           "bootstrap, cobertura 1,000 em 100/100 intervalos, em PCoA e "
           "em RDA (IC percentil, nivel 0,95); CAP dune, m = 9, acerto "
           "leave-one-out = 80%.")
SRC_CCA = ("FASE7A-relatorio.md \u00a74.1 e FASE7E (log 7E-probe-values.log): "
           "CCA dune ~ Management + A1 (99 permutacoes, seed 1): inercia total "
           "2,1153, restrita 0,7798 (36,9%), residual 1,3355; autovalores "
           "0,3187 / 0,2372 / 0,1322 / 0,0917; teste global F = 2,1896, p = 0,01.")
SRC_CCA_OPT = ("FASE7E (logs 7E-probe-values.log e 7E-probe2.log): "
               "EO_cca_species() na CCA dune (99 permutacoes, seed 1): Airaprae "
               "otimo CCA1 -1,2238, tolerancia 0,3878, N2 = 1,92, abundancia 5 em "
               "2 sitios; Achimill otimo 0,2363, tolerancia 0,4897, N2 = 6,10, "
               "abundancia 16 em 7 sitios.")
SRC_CCA_PART = ("FASE7A-relatorio.md \u00a74.2 e FASE7E (log 7E-probe-values.log): "
                "CCA parcial dune ~ Management + Condition(Moisture) (99 permutacoes, "
                "seed 1): condicional 0,6283 (29,7%), restrita 0,3741 (17,7%), "
                "residual 1,1129; autovalores 0,2278 / 0,0849 / 0,0614; "
                "teste global F = 1,4565, p = 0,02.")
SRC_NCCA = ("FASE7C-relatorio.md \u00a74.1/4.3 e FASE7E (log 7E-probe-values.log): "
            "eo_sim_nonlinear (seed 20261210), NCCA 72,3% vs LCCA 46,8% da "
            "variancia de Y*, teste eq. 14 F = 2,6159, p = 0,0000, diferenca "
            "F = 0,9218, p = 0,0000; varespec (lambda = \"min\", nperm = 19): "
            "NCCA 18,9% vs LCCA 21,1%, diferenca F = -0,0279, p = 0,3158.")

INFOS = [
    dict(num=1, theme="A", title="A tabela sitios x especies e o duplo-zero",
         subtitle="Zeros em comum nao sao semelhanca \u2014 e o ponto de partida da ecologia numerica",
         diagram=dg.d_double_zero,
         fundamento=[
             "Tabelas de comunidade tem muitos zeros: a maioria das especies "
             "esta ausente na maioria dos sitios. Dois sitios que partilham "
             "a ausencia de uma especie nao sao semelhantes por isso.",
             "E o problema do duplo-zero (Legendre & Legendre 2012, cap. 7): "
             "a medida de associacao precisa ignorar 0 + 0, ou a ordenacao "
             "agrupa sitios pelo que eles nao tem."],
         leitura=[
             "Conte zeros antes de escolher a distancia: eles dominam a tabela.",
             "Distancias como Bray-Curtis e Jaccard ignoram o duplo-zero.",
             "A distancia euclidiana bruta nao ignora \u2014 evite-a em dados de comunidade."],
         funcoes=["EO_preflight()", "EO_pcoa()", "EO_nmds()"],
         cuidado="Se a sua distancia trata 0 + 0 como semelhanca, os grupos formados podem ser artefato da ausencia.",
         vignettes=["v00", "v01"],
         ver_tambem=[2, 13]),
    dict(num=2, theme="A", title="Distancias ecologicas: por que nao euclidiana",
         subtitle="A geometria da distancia decide o que a ordenacao pode ver",
         diagram=dg.d_distances,
         fundamento=[
             "A ordenacao preserva distancias: escolher a distancia e escolher "
             "o que conta como parecido. A euclidiana mede linha reta no "
             "espaco das especies e pesa o duplo-zero.",
             "Bray-Curtis compara abundancias relativas e ignora 0 + 0; "
             "Jaccard trabalha so com presenca/ausencia. Cada uma responde "
             "uma pergunta diferente sobre a mesma tabela."],
         leitura=[
             "Declare a distancia junto com o metodo: ela faz parte do resultado.",
             "Abundancia importa? Bray-Curtis. So presenca? Jaccard.",
             "Mudar a distancia pode mudar a ordenacao \u2014 compare com criterio."],
         funcoes=["EO_pcoa()", "EO_nmds()", "EO_dbrda()"],
         cuidado=None,
         vignettes=["v01"],
         ver_tambem=[1, 4]),
    dict(num=3, theme="A", title="Pre-voo: EO_preflight() antes de ordenar",
         subtitle="Cinco checagens rapidas que evitam uma ordenacao sem sentido",
         diagram=dg.d_preflight,
         fundamento=[
             "EO_preflight() verifica a tabela antes de qualquer ordenacao: "
             "proporcao de zeros, especies raras, comprimento do gradiente, "
             "simetria da distancia e autovalores negativos esperados.",
             "O gradiente decide entre metodos lineares e unimodais (CA/DCA); "
             "as demais checagens antecipam problemas de distancia e de "
             "correcao."],
         leitura=[
             "Rode o preflight antes do EO_pcoa() ou do EO_ca().",
             "Status \u201creview\u201d e um aviso para investigar, nao um erro.",
             "Guarde a saida do preflight junto com a ordenacao."],
         funcoes=["EO_preflight()"],
         cuidado="Ordenar sem preflight e aceitar o primeiro grafico sem saber se a distancia e o gradiente permitem.",
         vignettes=["v00"],
         ver_tambem=[4, 9]),
    dict(num=4, theme="B", title="PCoA: a geometria da dupla centragem",
         subtitle="Qualquer dissimilaridade vira coordenadas num espaco euclidiano",
         diagram=dg.d_pcoa_geometry,
         fundamento=[
             "A PCoA parte da matriz de dissimilaridade, eleva ao quadrado, "
             "aplica a dupla centragem e extrai autovalores e autovetores: "
             "os eixos sao as direcoes de maior variacao preservada.",
             "Aceita qualquer distancia ecologica \u2014 Bray-Curtis, Jaccard, "
             "Hellinger \u2014 sem impor a geometria euclidiana aos dados "
             "originais."],
         leitura=[
             "Os eixos sao ordenados por inercia: o eixo 1 explica mais.",
             "Escores de sitios sao as coordenadas; especies entram como suplementares.",
             "Compare sempre com o broken-stick antes de reter eixos."],
         funcoes=["EO_pcoa()", "EO_table()", "EO_scree()"],
         cuidado=None,
         vignettes=["v01"],
         ver_tambem=[5, 7]),
    dict(num=5, theme="B", title="Autovalores negativos e as correcoes Lingoes/Cailliez",
         subtitle="Quando a distancia nao e euclidiana, parte da inercia e imaginaria",
         diagram=dg.d_negative_eigen,
         fundamento=[
             "Distancias nao euclidianas (como Bray-Curtis) podem gerar "
             "autovalores negativos na PCoA: eixos imaginarios, sem "
             "interpretacao geometrica e sem escores reais.",
             "As correcoes de Lingoes e de Cailliez somam uma constante a "
             "dissimilaridade para tornar todos os autovalores nao negativos. "
             "EO_pcoa() relata quantos eixos eram imaginarios e o que a "
             "correcao mudou nos escores."],
         leitura=[
             "Verifique o relatorio de correcao em EO_table().",
             "Lingoes e o padrao; Cailliez e a alternativa quando Lingoes nao basta.",
             "Sem correcao, os eixos negativos sao descartados em silencio por muitos programas."],
         funcoes=["EO_pcoa(correction = ...)", "EO_table()"],
         cuidado="Nunca interprete um eixo de autovalor negativo como gradiente: ele nao existe no espaco real.",
         vignettes=["v01"],
         ver_tambem=[4, 7]),
    dict(num=6, theme="B", title="Especies suplementares: a correlacao especie-eixo",
         subtitle="A seta tem unidade: correlacao, nao abundancia",
         diagram=dg.d_species_supp,
         fundamento=[
             "Na PCoA nao ha escores de especies: elas entram como variaveis "
             "suplementares, pela correlacao entre a abundancia da especie e "
             "o escore dos sitios em cada eixo (biplot de Legendre & "
             "Gallagher 2001).",
             "A escala da seta e documentada: direcao indica com que eixo a "
             "especie se associa; comprimento indica a forca da associacao."],
         leitura=[
             "Leia a seta como correlacao, nunca como abundancia.",
             "Especies com correlacao alta com o eixo 1 definem o gradiente.",
             "A contribuicao de cada especie a inercia esta em EO_table()."],
         funcoes=["EO_table(what = \"species\")", "EO_biplot()"],
         cuidado=None,
         vignettes=["v01"],
         ver_tambem=[19, 22]),
    dict(num=7, theme="C", title="Scree da PCoA dune: 29,54 / 18,23 / 9,10%",
         subtitle="Os tres primeiros eixos e o criterio de broken-stick",
         diagram=dg.d_scree_pcoa,
         fundamento=[
             "Na PCoA dune (Bray-Curtis, correcao Lingoes), os tres primeiros "
             "eixos concentram 29,54%, 18,23% e 9,10% da inercia.",
             "O broken-stick do eixo 3 e 10,49%: os eixos 1 e 2 estao acima "
             "dele e sao retidos; o eixo 3 esta abaixo, mas o grafico 3D "
             "segue justificado (infografico 21)."],
         leitura=[
             "Barras acima da linha tracejada: eixos retidos por broken-stick.",
             "O scree mostra a queda da inercia; o broken-stick, o que seria esperado ao acaso.",
             "Reter eixos demais e sobreinterpretar ruido."],
         funcoes=["EO_scree()", "EO_table()", "EO_pcoa()"],
         cuidado="Broken-stick e um criterio, nao uma prova: combine com a interpretacao ecologica dos eixos.",
         tipo="quantitativo", fonte=SRC_PCOA,
         vignettes=["v01", "v02"],
         ver_tambem=[5, 21]),
    dict(num=8, theme="C", title="NMDS: stress 0,1183 e Shepard com R2 0,986",
         subtitle="Preservar a ordem das dissimilaridades, nao as magnitudes",
         diagram=dg.d_nmds_stress,
         fundamento=[
             "O NMDS posiciona os sitios para que a ordem das distancias na "
             "ordenacao reproduza a ordem das dissimilaridades originais. "
             "O stress mede o desajuste: no NMDS dune (k = 2), stress = "
             "0,1183.",
             "O diagrama de Shepard confronta dissimilaridade e distancia de "
             "ordenacao com a monotona dhat: R2 = 0,986 = 1 - stress2."],
         leitura=[
             "Stress perto de zero e bom; acima de 0,20, desconfie.",
             "Rode varios inicios aleatorios: o NMDS pode cair em minimo local.",
             "Escolha k por stress e interpretabilidade, nao so por stress."],
         funcoes=["EO_nmds()", "EO_shepard()", "EO_nmds_stress()"],
         cuidado="NMDS nao tem autovalores nem % de inercia: nao relate eixos como se fossem de PCoA.",
         tipo="quantitativo", fonte=SRC_NMDS,
         vignettes=["v02"],
         ver_tambem=[21]),
    dict(num=9, theme="C", title="CA e o efeito de arco; DCA remove a tendencia",
         subtitle="Gradiente longo dobra a CA \u2014 e a DCA endireita",
         diagram=dg.d_arch,
         fundamento=[
             "Na CA, gradientes longos produzem o efeito de arco: o eixo 2 "
             "vira uma funcao quadratica do eixo 1, um artefato geometrico, "
             "nao um segundo gradiente ecologico.",
             "A DCA (Hill & Gauch 1980) remove a tendencia por segmentos: "
             "recentra o eixo 2 dentro de cada faixa do eixo 1, desfazendo "
             "o arco."],
         leitura=[
             "Arco no grafico CA = suspeita de gradiente longo, nao de dois gradientes.",
             "Use DCA quando o arco dominar a CA.",
             "Confira o comprimento do gradiente no preflight antes de escolher."],
         funcoes=["EO_ca()", "EO_dca()", "EO_preflight()"],
         cuidado="Nao interprete o eixo 2 de uma CA com arco como gradiente independente.",
         vignettes=["v03"],
         ver_tambem=[3, 12]),
    dict(num=10, theme="D", title="dbRDA: distancia + ambiente na mesma analise",
         subtitle="Testar o ambiente com a distancia ecologicamente correta",
         diagram=dg.d_dbrda,
         fundamento=[
             "A dbRDA (Legendre & Anderson 1999) faz a regressao dos escores "
             "de PCoA sobre as variaveis ambientais: a comunidade entra "
             "pela dissimilaridade escolhida, e o ambiente, pelas "
             "variaveis medidas.",
             "A inercia se divide em restrita (explicada pelo ambiente) e "
             "residual. O teste e por permutacao."],
         leitura=[
             "A distancia da dbRDA e a mesma da PCoA: declare-a.",
             "O R2 ajustado, nao o R2 bruto, e o numero a relatar.",
             "Eixos restritos sao combinacoes do ambiente; os demais, residuo."],
         funcoes=["EO_dbrda()", "EO_table()", "EO_test()"],
         cuidado=None,
         vignettes=["v04"],
         ver_tambem=[12, 15]),
    dict(num=11, theme="D", title="CAP: discriminar grupos no espaco de PCoA",
         subtitle="Grupos pre-definidos, separados por discriminante linear",
         diagram=dg.d_cap,
         fundamento=[
             "A CAP de Anderson & Willis (2003) faz PCoA e depois analise "
             "discriminante linear sobre os eixos retidos: encontra a "
             "direcao que melhor separa os grupos pre-definidos.",
             "Nao e o capscale() do vegan: a CAP do EcoOrd e a original, "
             "implementada no pacote porque o unico motor no CRAN dependia "
             "de interface grafica."],
         leitura=[
             "Os grupos precisam ser definidos antes, nao depois de ver a ordenacao.",
             "O numero de eixos retidos (m) regula o ajuste: m grande demais sobreajusta.",
             "Valide com leave-one-out, nao com o acerto no proprio ajuste."],
         funcoes=["EO_cap()", "EO_table()"],
         cuidado="CAP com grupos definidos a posteriori e circular: a separacao vira artefato.",
         vignettes=["v04"],
         ver_tambem=[20]),
    dict(num=12, theme="D", title="Variancia explicada: CA e dbRDA dune",
         subtitle="Autovalor 0,5360 de 2,1153; R2 0,3742 e R2 ajustado 0,2073",
         diagram=dg.d_variance_explained,
         fundamento=[
             "Na CA dune, o autovalor do eixo 1 e 0,5360 e a inercia total e "
             "2,1153: o primeiro eixo concentra a maior parte da estrutura.",
             "Na dbRDA dune, o ambiente explica R2 = 0,3742 da variacao, "
             "R2 ajustado = 0,2073, com p = 0,002 por permutacao."],
         leitura=[
             "Relate o R2 ajustado: o bruto cresce com cada preditor adicionado.",
             "p = 0,002 diz que o ambiente explica alem do acaso, nao quanto explica.",
             "Inercia total e a referencia: sem ela, o autovalor nao diz nada."],
         funcoes=["EO_table()", "EO_dbrda()", "EO_ca()"],
         cuidado="R2 alto com p pequeno nao prova causalidade: o ambiente pode ser proxy de outra coisa.",
         tipo="quantitativo", fonte=SRC_VAR,
         vignettes=["v03", "v04"],
         ver_tambem=[10, 14]),
    dict(num=13, theme="E", title="RDA com transformacao de Hellinger",
         subtitle="Transformar a tabela para a RDA nao sofrer o duplo-zero",
         diagram=dg.d_rda_hellinger,
         fundamento=[
             "A RDA e linear e euclidiana: aplicada a contagens brutas, sofre "
             "o duplo-zero. A transformacao de Hellinger (raiz da proporcao "
             "por sitio) resolve isso antes da regressao.",
             "Legendre & Gallagher (2001): a distancia euclidiana sobre dados "
             "transformados por Hellinger e ecologicamente defensavel."],
         leitura=[
             "Transforme antes, nao depois: a RDA ve so os dados transformados.",
             "O triplot mostra sitios, especies e setas ambientais juntos.",
             "Sem transformacao, especies raras e zeros dominam a RDA."],
         funcoes=["EO_rda(transform = \"hellinger\")", "EO_biplot()"],
         cuidado=None,
         vignettes=["v05"],
         ver_tambem=[1, 2]),
    dict(num=14, theme="E", title="Particao de variacao: fracoes puras e compartilhadas",
         subtitle="Quanto explica o ambiente, o espaco, o tempo \u2014 e quanto eles partilham",
         diagram=dg.d_varpart,
         fundamento=[
             "A particao de variacao (Borcard et al. 1992; Peres-Neto et al. "
             "2006) divide a variacao explicada entre conjuntos de "
             "preditores: fracoes puras de cada conjunto e fracoes "
             "compartilhadas entre eles.",
             "A fracao compartilhada nao pode ser atribuida a um so conjunto: "
             "ambiente e espaco, por exemplo, costumam covariar."],
         leitura=[
             "Leia as fracoes puras para atribuir; a compartilhada e conjunta.",
             "Fracoes negativas acontecem: sao ruido, nao variacao negativa.",
             "Use o R2 ajustado em cada fracao, nao o bruto."],
         funcoes=["EO_varpart()", "EO_rda()", "EO_dbrda()"],
         cuidado="Nao some fracoes puras e compartilhadas como se fossem independentes.",
         vignettes=["v06"],
         ver_tambem=[12, 15]),
    dict(num=15, theme="E", title="Testes: PERMANOVA, ANOSIM e Mantel",
         subtitle="Tres perguntas diferentes \u2014 escolha a sua antes de testar",
         diagram=dg.d_tests,
         fundamento=[
             "PERMANOVA pergunta se os centroides dos grupos diferem; ANOSIM "
             "compara ranks de dissimilaridade dentro e entre grupos; o "
             "teste de Mantel correlaciona duas matrizes de distancia.",
             "Os tres usam permutacao: nenhum supoe normalidade multivariada."],
         leitura=[
             "Grupos diferem em posicao? PERMANOVA. Em dispersao tambem? Confira a dispersao.",
             "Duas matrizes se associam? Mantel \u2014 com cuidado com autocorrelacao espacial.",
             "Relate permutacoes e o erro de Monte Carlo do p-valor."],
         funcoes=["EO_test()", "EO_envfit()"],
         cuidado="PERMANOVA significativa com dispersoes diferentes pode ser dispersao, nao posicao.",
         vignettes=["v04", "v05"],
         ver_tambem=[10, 16]),
    dict(num=16, theme="F", title="Os cinco contextos de bootstrap",
         subtitle="Sitios, especies, blocos, residuos e o nulo de permutacao",
         diagram=dg.d_bootstrap_contexts,
         fundamento=[
             "EO_bootstrap() re-amostra em cinco contextos: sitios (linhas), "
             "especies (colunas), blocos/estratos (dentro do estrato, sem "
             "misturar ambientes), residuos do modelo restrito e bootstrap "
             "parametrico sob o nulo de permutacao.",
             "Cada contexto tem sua unidade de re-amostragem, mede uma coisa "
             "e NAO mede as outras: o contexto faz parte do resultado."],
         leitura=[
             "Incerteza dos escores? Contexto de sitios.",
             "Incerteza das contribuicoes? Contexto de especies.",
             "Dados com blocos? Re-amostre dentro do estrato."],
         funcoes=["EO_bootstrap(context = ...)", "EO_stability()"],
         cuidado="Bootstrap de sitios em dados com blocos mistura ambientes e subestima a incerteza.",
         vignettes=["v07"],
         ver_tambem=[17, 18]),
    dict(num=17, theme="F", title="Estabilidade Procrustes entre replicas",
         subtitle="Alinhar antes de comparar: rotacao nao e instabilidade",
         diagram=dg.d_procrustes,
         fundamento=[
             "Replicas bootstrap podem vir rotacionadas ou refletidas: antes "
             "de comparar com a referencia, EO_stability() alinha cada "
             "replica por Procrustes (rotacao, reflexao e escala).",
             "So depois do alinhamento a distancia de Procrustes mede a "
             "instabilidade real da ordenacao."],
         leitura=[
             "Eixos instaveis sao sinalizados, nao escondidos.",
             "Compare a estabilidade por eixo: o eixo 1 costuma ser estavel, os ultimos nem tanto.",
             "Sinais trocados entre replicas sao rotacao, nao erro."],
         funcoes=["EO_stability()", "EO_bootstrap()"],
         cuidado=None,
         vignettes=["v07"],
         ver_tambem=[16, 18]),
    dict(num=18, theme="F", title="Elipses de confianca bootstrap nos escores",
         subtitle="A incerteza desenhada sobre a ordenacao",
         diagram=dg.d_ellipses,
         fundamento=[
             "As elipses de EO_plot() vem da covariancia dos escores alinhados "
             "entre as replicas bootstrap, com o quantil qui-quadrado do "
             "nivel escolhido e 2 graus de liberdade.",
             "Elipse grande significa escore incerto; elipses sobrepostas "
             "significam grupos que o bootstrap nao separa."],
         leitura=[
             "Leia a elipse, nao so o ponto: o ponto e a estimativa, a elipse e a duvida.",
             "Poucas replicas (B pequeno) dao elipses instaveis.",
             "Elipses honestamente grandes sao informacao, nao defeito da figura."],
         funcoes=["EO_plot()", "EO_bootstrap()"],
         cuidado="Elipse desenhada sem bootstrap por tras e decoracao: exija a origem.",
         vignettes=["v07"],
         ver_tambem=[16, 19]),
    dict(num=19, theme="G", title="EO_plot(): sitios, especies e vetores ambientais",
         subtitle="Uma figura de publicacao em tres camadas legiveis",
         diagram=dg.d_eoplot,
         fundamento=[
             "EO_plot() desenha a ordenacao em ggplot2 editavel: sitios com "
             "cor e forma por grupo, especies seletivas (no maximo 10, por "
             "contribuicao) e vetores ambientais com escala documentada.",
             "A paleta e a Okabe-Ito, segura para daltonismo; o tema fixa "
             "tamanhos para 300 dpi, 600 dpi, PDF e SVG."],
         leitura=[
             "Vetores ambientais so aparecem com p ajustado < 0,05 por padrao.",
             "A maior seta tem 60% do menor alcance do grafico: a escala e fixa.",
             "Eixos trazem a % de inercia; NMDS traz o stress no caption."],
         funcoes=["EO_plot()", "EO_biplot()", "EO_save_plot()"],
         cuidado=None,
         vignettes=["v00", "v08"],
         ver_tambem=[6, 20]),
    dict(num=20, theme="G", title="Validacao: cobertura 1,000 e CAP com 80%",
         subtitle="Intervalos que cobrem e grupos que se acertam",
         diagram=dg.d_validation_quant,
         fundamento=[
             "Na validacao por simulacao, a cobertura dos intervalos bootstrap "
             "foi 1,000 em 100 de 100 intervalos, em PCoA e em RDA: "
             "conservadora, acima do nominal 0,95. So o IC percentil foi "
             "simulado.",
             "Na CAP dune, com m = 9 eixos PCoA retidos, o acerto "
             "leave-one-out foi 80%."],
         leitura=[
             "Cobertura acima do nominal e conservadora: intervalos largos, nao errados.",
             "Leave-one-out valida a CAP; o acerto no proprio ajuste nao valida nada.",
             "BCa e outros contextos de bootstrap nao foram simulados: nao afirme a cobertura deles."],
         funcoes=["EO_bootstrap()", "EO_cap()", "EO_stability()"],
         cuidado="Cobertura 1,000 em 100 replicas nao e garantia para outros dados: e o resultado desta simulacao.",
         tipo="quantitativo", fonte=SRC_VAL,
         vignettes=["v04", "v07"],
         ver_tambem=[11, 16]),
    dict(num=21, theme="G", title="3D justificado: quando o terceiro eixo vale a pena",
         subtitle="Nada de 3D decorativo \u2014 so com criterio registrado",
         diagram=dg.d_3d_justified,
         fundamento=[
             "EO_plot_3d() so desenha o terceiro eixo quando ele carrega "
             "informacao: metodos de autovalores usam a inercia do eixo 3 e "
             "o broken-stick; NMDS compara o stress em k = 3 com k = 2.",
             "Sem justificativa, a funcao recusa com erro claro (ou aviso, "
             "com require_justification = FALSE). O grafico interativo usa "
             "plotly, com fallback estatico em ggplot2."],
         leitura=[
             "Pergunte sempre: o que o eixo 3 acrescenta ao 1 e ao 2?",
             "O fallback estatico usa o tamanho do ponto para o eixo 3.",
             "3D sem criterio esconde mais do que mostra."],
         funcoes=["EO_plot_3d()", "EO_scree()"],
         cuidado="Um 3D bonito de um eixo sem informacao e pior que um 2D honesto.",
         vignettes=["v01", "v02"],
         ver_tambem=[7, 8]),
    dict(num=22, theme="H", title="Contribuicoes e qualidade de representacao",
         subtitle="Quem faz o eixo \u2014 e quem so passa por ele",
         diagram=dg.d_contrib_cos2,
         fundamento=[
             "A contribuicao (ctr) mede quanto cada especie pesa na inercia "
             "de um eixo; a qualidade de representacao (cos2) mede o quanto "
             "da especie aquele eixo representa.",
             "Uma especie pode dominar um eixo (ctr alto) e ainda assim estar "
             "mal representada nele (cos2 baixo) \u2014 ou o contrario."],
         leitura=[
             "Leia ctr e cos2 juntos, por eixo.",
             "Especies raras podem dominar eixos na CA: identifique-as antes de interpretar.",
             "EO_contrib_plot() mostra as maiores contribuicoes por eixo."],
         funcoes=["EO_contrib_plot()", "EO_table(what = \"species\")"],
         cuidado=None,
         vignettes=["v03", "v08"],
         ver_tambem=[6, 19]),
    dict(num=23, theme="H", title="Selecao progressiva com duplo criterio de parada",
         subtitle="Entrar variavel por variavel, parar antes de inflar o R2",
         diagram=dg.d_forward_sel,
         fundamento=[
             "A selecao progressiva (Blanchet et al. 2008) adiciona variaveis "
             "ambientais uma a uma, pelo maior ganho, e para pelo duplo "
             "criterio: quando o ganho deixa de ser significativo ou o R2 "
             "ajustado para de crescer.",
             "Sem o segundo criterio, o R2 ajustado infla com variaveis "
             "espurias."],
         leitura=[
             "Declare o criterio de parada antes de selecionar.",
             "Variaveis selecionadas nao sao necessariamente causais.",
             "Confira a particao de variacao depois da selecao."],
         funcoes=["EO_forward_sel()", "EO_varpart()"],
         cuidado="Selecao progressiva sem duplo criterio e pesca de variaveis com nome bonito.",
         vignettes=["v05"],
         ver_tambem=[14, 15]),
    dict(num=24, theme="H", title="Checklist de relato de uma ordenacao",
         subtitle="O que o leitor precisa para reproduzir e julgar",
         diagram=dg.d_checklist,
         fundamento=[
             "Uma ordenacao bem relatada declara metodo, distancia ou "
             "transformacao, correcao de autovalores, autovalores com % de "
             "inercia e broken-stick, contexto do bootstrap com B e semente, "
             "testes com permutacoes e erro de Monte Carlo.",
             "A figura vai com alt text e a tabela textual (EO_table) como "
             "versao acessivel. EO_report_bundle() junta tudo num HTML "
             "autocontido."],
         leitura=[
             "Confira o checklist antes de enviar a figura.",
             "Sem a distancia, a ordenacao nao e reproduzivel.",
             "Guarde o diagnostico junto com a particao."],
         funcoes=["EO_report_bundle()", "EO_table()", "EO_plot_alt_text()"],
         cuidado=None,
         vignettes=["v00", "v08"],
         ver_tambem=[3, 19]),
    dict(num=25, theme="I", title="CCA: a geometria da correspondencia canonica",
         subtitle="Gradientes sinteticos que maximizam a separacao de nichos",
         diagram=dg.d_cca_geometry,
         fundamento=[
             "A CCA extrai gradientes sinteticos --- combinacoes lineares das "
             "variaveis ambientais --- que maximizam a separacao de nichos "
             "entre as especies, medida como a variancia ponderada dos "
             "centroides das especies (ter Braak & Verdonschot 1995).",
             "O autovalor do eixo e a separacao de nichos alcancada; acima "
             "de 0,30 o gradiente e forte (regra pratica). A inercia se "
             "decompoe em total, condicional, restrita e residual."],
         leitura=[
             "Leia a particao antes dos eixos: quanto da inercia total e restrita?",
             "CCA1 forte (> 0,30) e um gradiente forte; os demais eixos sao mais fracos.",
             "O teste global de permutacao vem com erro de Monte Carlo e semente."],
         funcoes=["EO_cca()", "EO_table(what = \"eigenvalues\")", "EO_plot()"],
         cuidado="A parte restrita nao e a historia toda: o residual costuma ser a maior parte da inercia.",
         vignettes=["v11"],
         ver_tambem=[9, 26, 27],
         tipo="quantitativo", fonte=SRC_CCA),
    dict(num=26, theme="I", title="Centroide e tolerancia: o otimo e a amplitude de nicho",
         fname="infografico-26-centroide-e-tolerancia.svg",  # 7F: nome curto em minusculas; o nome gerado pelo slug tinha 101 bytes no tarball (> 100) e gerava NOTE de caminho nao portavel
         subtitle="Cada especie tem um otimo e uma tolerancia em cada eixo",
         diagram=dg.d_centroid_tolerance,
         fundamento=[
             "O centroide (media ponderada) de uma especie estima seu otimo "
             "ambiental quando a resposta e simetrica; o desvio padrao "
             "ponderado estima sua tolerancia, a amplitude de nicho.",
             "Otimos e tolerancias estao em unidades de escore do eixo, nao "
             "nas unidades da variavel ambiental --- e uma tolerancia zero "
             "de uma unica ocorrencia nao e informacao sobre o nicho."],
         leitura=[
             "Compare otimos com tolerancias: um otimo extremo com N2 baixo e fragil.",
             "Especies raras podem dominar eixos: confira o sinalizador antes de interpretar.",
             "EO_cca_species() devolve otimo, tolerancia, N2, abundancia e ocorrencia."],
         funcoes=["EO_cca_species()", "EO_table(what = \"optima\")"],
         cuidado="Nunca relate um otimo como valor da variavel ambiental: ele esta em unidades de escore.",
         vignettes=["v11"],
         ver_tambem=[25, 22],
         tipo="quantitativo", fonte=SRC_CCA_OPT),
    dict(num=27, theme="I", title="CCA parcial: parcializar o incomodo antes de explicar",
         subtitle="Condition() tira a covariable; o resto e o efeito de interesse",
         diagram=dg.d_partial_cca,
         fundamento=[
             "Na CCA parcial cada gradiente sintetico deve ser nao "
             "correlacionado com as covariables --- o mesmo mecanismo dos "
             "eixos subsequentes. Ela isola o efeito de interesse (por "
             "exemplo, nutrientes) do ruido (por exemplo, sazonalidade).",
             "A decomposicao ganha uma parte condicional: o que foi "
             "parcializado sai antes da parte restrita ser ajustada."],
         leitura=[
             "Reporte a parte condicional junto com a restrita e a residual.",
             "Se a parte restrita cai muito ao parcializar, parte do efeito era a covariable.",
             "Parcializar um bloco de categorias incomodas (Greenacre) libera os demais eixos."],
         funcoes=["EO_cca()", "EO_forward_sel()"],
         cuidado="Sem a parte condicional, uma CCA parcial e uninterpreavel; e a parcial nao corrige correlacao alta entre covariable e variavel de interesse.",
         vignettes=["v11"],
         ver_tambem=[25, 14],
         tipo="quantitativo", fonte=SRC_CCA_PART),
    dict(num=28, theme="I", title="NCCA: a CCA nao linear e o teste de diferenca",
         subtitle="Cinco funcoes, triagem, LASSO --- e so o teste eq. 15 recomenda",
         diagram=dg.d_ncca,
         fundamento=[
             "A CCA linear ainda supoe relacao linear apos a transformacao "
             "qui-quadrado. A NCCA (Zhou et al. 2023) expande as variaveis "
             "com cinco funcoes nao lineares, tria por correlacao, seleciona "
             "por LASSO por especie e funde interacoes.",
             "O teste eq. 14 testa o ajuste da NCCA --- e rejeita tambem em "
             "dados lineares. So o teste de diferenca (eq. 15) decide entre "
             "NCCA e CCA linear."],
         leitura=[
             "Compare sempre as duas variancias explicadas, NCCA e linear.",
             "Se nenhum termo passa na triagem, a funcao recusa --- nunca cai em silencio para a linear.",
             "Reporte funcoes, alfa, lambda e a estrategia de biplot (1 ou 2)."],
         funcoes=["EO_cca_nonlinear()", "EO_cca_compare()", "EO_table(what = \"terms\")"],
         cuidado="Um teste eq. 14 significativo nao e recomendacao de usar a NCCA: em dados lineares ele tambem rejeita em 50 de 50.",
         vignettes=["v12"],
         ver_tambem=[25, 23],
         tipo="quantitativo", fonte=SRC_NCCA),
]


def slug(title):
    keep = []
    for ch in title.lower():
        if ch.isalnum():
            keep.append(ch)
        elif ch in " -":
            keep.append("-" if ch == " " else "")
    s = "".join(keep)
    while "--" in s:
        s = s.replace("--", "-")
    return s.strip("-") or "infografico"


def render(info):
    d = Doc()
    theme_name, theme_color, theme_fg, theme_text = THEMES[info["theme"]]
    tipo = info.get("tipo", "esquematico")
    d.rect(0, 0, W, 10, fill=theme_color)
    y = 52
    d.rect(MARGIN, y - 26, 250, 40, fill=theme_color, r=8)
    d.text(MARGIN + 125, y + 2, f"INFOGRAFICO {info['num']:02d} / 28", size=20,
           weight="bold", fill=theme_fg, anchor="middle")
    d.text(W - MARGIN, y + 2, theme_name, size=20, weight="bold",
           fill=theme_text, anchor="end")
    y += 30
    title_lines = wrap(info["title"], 36, CW)
    for ln in title_lines[:2]:
        d.text(MARGIN, y + 40, ln, size=36, weight="bold")
        y += 46
    y += 6
    d.text(MARGIN, y + 24, info["subtitle"], size=21, fill=MUTED,
           style="italic")
    y += 24 + 18
    d.line(MARGIN, y, W - MARGIN, y, stroke=theme_color, sw=3)
    y += 30
    y += d.section(MARGIN, y, "FUNDAMENTO", theme_text)
    for p in info["fundamento"]:
        y += d.para(MARGIN, y, p, size=20, max_w=CW)
        y += 10
    y += 14
    dh = info["diagram"](d, MARGIN, y, CW)
    y += dh + 22
    y += d.section(MARGIN, y, "COMO LER", theme_text)
    y += d.bullets(MARGIN, y, info["leitura"], size=20,
                   bullet_color=theme_color)
    y += 16
    y += d.section(MARGIN, y, "FUNCOES RELACIONADAS", theme_text)
    xx = MARGIN
    for fn in info["funcoes"]:
        tw = 24 + len(fn) * 11.5
        if xx + tw > W - MARGIN:
            xx = MARGIN
            y += 52
        d.rect(xx, y - 26, tw, 40, fill="#EAF3FA", stroke=theme_color, sw=1.5,
               r=8)
        d.text(xx + tw / 2, y + 2, fn, size=19, weight="bold", fill=INK,
               anchor="middle")
        xx += tw + 14
    y += 34
    if info.get("ver_tambem"):
        refs = ", ".join(f"{n:02d}" for n in info["ver_tambem"])
        d.text(MARGIN, y + 8, f"Ver tambem: infografico(s) {refs}.", size=18,
               fill=MUTED, style="italic")
        y += 34
    if info.get("cuidado"):
        lines = wrap(info["cuidado"], 19, CW - 220)
        box_h = max(92, 34 + len(lines) * 26 + 12)
        d.rect(MARGIN, y, CW, box_h, fill="#FFF2CC", stroke=OI["orange"],
               sw=1.5, r=8)
        d.text(MARGIN + 24, y + 34, "CUIDADO", size=19, weight="bold",
               fill=OI["vermillion"])
        for i, ln in enumerate(lines):
            d.text(MARGIN + 170, y + 34 + i * 26, ln, size=19)
        y += box_h + 18
    fy = H - 132
    d.line(MARGIN, fy, W - MARGIN, fy, stroke=RULE, sw=1.5)
    fy += 34
    if tipo == "quantitativo":
        d.rect(MARGIN, fy - 24, 210, 38, fill=OI["orange"], r=8)
        d.text(MARGIN + 105, fy + 3, "QUANTITATIVO", size=19, weight="bold",
               fill="#000000", anchor="middle")
        d.text(MARGIN + 226, fy + 3, "Numeros de resultados registrados; "
               "ver fonte abaixo.", size=18, fill=MUTED)
    else:
        d.rect(MARGIN, fy - 24, 210, 38, fill="#E8E8E8", r=8)
        d.text(MARGIN + 105, fy + 3, "ESQUEMATICO", size=19, weight="bold",
               fill=INK, anchor="middle")
        d.text(MARGIN + 226, fy + 3, "Diagrama conceitual; sem numeros de "
               "resultados.", size=18, fill=MUTED)
    fy += 34
    if info.get("fonte"):
        fy += d.para(MARGIN, fy, "Fonte: " + info["fonte"], size=16,
                     max_w=CW, leading=22, fill=MUTED)
    fy += 6
    vig = ", ".join(info["vignettes"])
    d.text(MARGIN, fy, f"EcoOrd 0.6.0  \u00b7  inst/infographics  "
           f"\u00b7  Vinheta(s): {vig}", size=16, fill=MUTED)
    if y > H - 150:
        print(f"AVISO: infografico {info['num']:02d} estourou o layout "
              f"(conteudo ate y={y})", file=sys.stderr)
    return d.svg(), slug(info["title"])


def main():
    os.makedirs(SVG_DIR, exist_ok=True)
    names = []
    for info in INFOS:
        svg, sl = render(info)
        fname = info.get("fname") or f"INFOGRAFICO-{info['num']:02d}-{sl}.svg"
        with open(os.path.join(SVG_DIR, fname), "w", encoding="utf-8") as f:
            f.write(svg)
        names.append(fname)
        print(f"{info['num']:02d} {fname}")
    with open(os.path.join(BASE, "catalogo-infograficos.csv"), "w",
              newline="", encoding="utf-8") as f:
        wr = csv.writer(f)
        wr.writerow(["numero", "tema", "titulo", "tipo",
                     "fonte_do_numero", "funcoes_relacionadas",
                     "vinhetas_vinculadas", "arquivo_svg"])
        for info, fname in zip(INFOS, names):
            theme_name = THEMES[info["theme"]][0]
            wr.writerow([
                info["num"], theme_name, info["title"],
                info.get("tipo", "esquematico"),
                info.get("fonte", ""),
                "; ".join(info["funcoes"]),
                "; ".join(info["vignettes"]),
                f"svg/{fname}",
            ])
    rows = []
    for info, fname in zip(INFOS, names):
        theme_name, tc, _, _ = THEMES[info["theme"]]
        tipo = info.get("tipo", "esquematico")
        badge = ("QUANTITATIVO" if tipo == "quantitativo"
                 else "ESQUEMATICO")
        rows.append(
            f'<div class="card"><a href="svg/{fname}">'
            f'<img src="svg/{fname}" alt="Infografico {info["num"]:02d}: '
            f'{info["title"]}"></a>'
            f'<div class="body"><span class="chip" style="background:{tc}">'
            f'{info["num"]:02d}</span> '
            f'<span class="theme">{theme_name}</span> '
            f'<span class="badge">{badge}</span>'
            f'<h2><a href="svg/{fname}">{info["title"]}</a></h2>'
            f'<p>{info["subtitle"]}</p>'
            f'<p class="meta">Funcoes: {", ".join(info["funcoes"])}<br>'
            f'Vinheta(s): {", ".join(info["vignettes"])}</p>'
            + (f'<p class="src">Fonte: {info["fonte"]}</p>'
               if info.get("fonte") else "") +
            '</div></div>')
    html_doc = f"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<title>Infograficos \u2014 EcoOrd 0.6.0</title>
<style>
body {{ font-family: DejaVu Sans, sans-serif; margin: 0 auto; max-width: 1100px;
  padding: 24px; color: #1a1a1a; }}
h1 {{ font-size: 28px; }} p.lead {{ color: #555; }}
.card {{ display: flex; gap: 20px; border: 1px solid #ccc; border-radius: 10px;
  padding: 16px; margin: 18px 0; }}
.card img {{ width: 220px; border: 1px solid #ddd; border-radius: 6px; }}
.chip {{ color: #fff; font-weight: bold; padding: 2px 8px; border-radius: 6px; }}
.theme {{ font-weight: bold; }} .badge {{ background: #eee; padding: 2px 8px;
  border-radius: 6px; font-size: 13px; }}
h2 {{ font-size: 20px; margin: 8px 0 4px; }} h2 a {{ color: #0072B2; }}
.meta {{ font-size: 14px; color: #555; }} .src {{ font-size: 13px; color: #555; }}
</style>
</head>
<body>
<h1>Infograficos \u2014 EcoOrd 0.6.0</h1>
<p class="lead">28 infograficos SVG editaveis (24 da subfase 6B, Fase 6, mais 25--28 da Fase 7E, CCA). Diagramas
conceituais estao marcados como ESQUEMATICO; os 8 quantitativos usam somente
numeros ja registrados (FASE5-relatorio.md, FASE7A-relatorio.md, FASE7C-relatorio.md e logs 7E, valores confirmados pelo
coordenador) e citam a fonte no proprio infografico e no catalogo
(<a href="catalogo-infograficos.csv">catalogo-infograficos.csv</a>). Atlas em
PDF: <a href="atlas-infograficos.pdf">atlas-infograficos.pdf</a> (28 paginas
A4, uma por infografico).</p>
{''.join(rows)}
<p class="meta">Gerado por scripts/generate_infographics.py \u00b7
EcoOrd 0.6.0 \u00b7 2026-12-10</p>
</body>
</html>
"""
    with open(os.path.join(BASE, "indice.html"), "w", encoding="utf-8") as f:
        f.write(html_doc)
    print("catalogo + indice OK")
    return names


if __name__ == "__main__":
    main()
