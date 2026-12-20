# Consolidation 02I

The candidate contains 44 unique BibTeX keys and 44 RIS records. The DOI fields agree between formats, and the vignette bibliography is byte-identical to the central BibTeX file. This is a structural comparison of previously audited records, not new external DOI verification. The unresolved historical book DOI and metadata limitations from 02A remain. No historical PDF has been regenerated.

# Update 02F (2026-12-15)

Two additional title, author and DOI records confirmed in PubMed. Total 42 bibliographic records; historical book DOI remains unresolved.

- Dray, Stéphane and Legendre, Pierre (2008). Testing the species traits-environment relationships: the fourth-corner problem revisited. Ecology 89, 3400-3412. https://doi.org/10.1890/08-0349.1. Source: https://pubmed.ncbi.nlm.nih.gov/19137946/
- ter Braak, Cajo J. F. and Cormont, Anouk and Dray, Stéphane (2012). Improved testing of species traits-environment relationships in the fourth-corner problem. Ecology 93, 1525-1526. https://doi.org/10.1890/12-0126.1. Source: https://pubmed.ncbi.nlm.nih.gov/22919899/

# Update 02B (2026-12-15)

Eight additional article DOI/title pairs were checked against publisher, PubMed or institutional records. The existing Dray et al. (2006) record was reconfirmed, not duplicated. See `doi-audit-02B.csv` for sources and `cran-versions-02B.csv` for five additional observed CRAN versions. Metadata checking is not a full-text systematic review. Bibliographic totals are now 40 records. The historic unresolved book DOI and other 02A limitations remain. PDF reference materials have not been regenerated.

## Added articles

- Van den Brink, Paul J.; ter Braak, Cajo J. F. (1999). Principal response curves: Analysis of time-dependent multivariate responses of biological community to stress. *Environmental Toxicology and Chemistry*. https://doi.org/10.1002/etc.5620180207. Source: https://academic.oup.com/etc/article-abstract/18/2/138/7829948
- Dray, S.; Choler, P.; Dolédec, S.; Peres-Neto, P. R.; Thuiller, W.; Pavoine, S.; ter Braak, C. J. F. (2014). Combining the fourth-corner and the RLQ methods for assessing trait responses to environmental variation. *Ecology*. https://doi.org/10.1890/13-0196.1. Source: https://esajournals.onlinelibrary.wiley.com/doi/10.1890/13-0196.1
- De Cáceres, Miquel; Legendre, Pierre (2009). Associations between species and groups of sites: indices and statistical inference. *Ecology*. https://doi.org/10.1890/08-1823.1. Source: https://esajournals.onlinelibrary.wiley.com/doi/10.1890/08-1823.1
- Warton, D. I.; Wright, S. T.; Wang, Y. (2012). Distance-based multivariate analyses confound location and dispersion effects. *Methods in Ecology and Evolution*. https://doi.org/10.1111/j.2041-210X.2011.00127.x. Source: https://besjournals.onlinelibrary.wiley.com/doi/10.1111/j.2041-210X.2011.00127.x
- Korhonen, Pekka; Hui, Francis K. C.; Niku, Jenni; Taskinen, Sara; van der Veen, Bert (2025). gllvm 2.0: fast fitting of advanced ordination methods and joint species distribution models. *PeerJ*. https://doi.org/10.7717/peerj.20338. Source: https://pubmed.ncbi.nlm.nih.gov/41403760/
- Wang, Y.; Naumann, U.; Wright, S. T.; Warton, D. I. (2012). mvabund: an R package for model-based analysis of multivariate abundance data. *Methods in Ecology and Evolution*. https://doi.org/10.1111/j.2041-210X.2012.00190.x. Source: https://besjournals.onlinelibrary.wiley.com/doi/10.1111/j.2041-210X.2012.00190.x
- Tikhonov, Gleb; Opedal, Øystein H.; Abrego, Nerea; Lehikoinen, Aleksi; de Jonge, Melinda M. J.; Oksanen, Jari; Ovaskainen, Otso (2020). Joint species distribution modelling with the R-package Hmsc. *Methods in Ecology and Evolution*. https://doi.org/10.1111/2041-210X.13345. Source: https://researchportal.helsinki.fi/en/publications/joint-species-distribution-modelling-with-the-r-package-hmsc/
- Hui, Francis K. C. (2016). boral: Bayesian Ordination and Regression Analysis of Multivariate Abundance Data in R. *Methods in Ecology and Evolution*. https://doi.org/10.1111/2041-210X.12514. Source: https://besjournals.onlinelibrary.wiley.com/doi/10.1111/2041-210X.12514

# EcoOrd | Auditoria bibliográfica 02A

Data: 2026-12-15. Versão 0.6.0.9008.

O inventário histórico contém 28 registros. Nesta fase, 27 tiveram correspondência entre título e DOI em fontes externas (19 registros com fonte editorial, institucional ou bibliográfica primária e 8 em índices secundários); o livro Numerical Ecology foi reconfirmado pelo ISBN e pela editora, mas o DOI do livro não pôde ser resolvido novamente. A API Crossref não estava acessível neste ambiente. Os quatro registros adicionais foram confrontados com PubMed ou a editora. A correspondência título/DOI não equivale a uma revisão integral do texto ou confirmação exaustiva de todos os campos.

A matriz `doi-audit-02A.csv` identifica as fontes e limitações por registro; `cran-versions-02A.csv` registra as versões observadas. O BibTeX das vinhetas foi sincronizado com o central, com 32 chaves únicas; RIS contém os mesmos DOIs. O registro anterior abaixo permanece histórico, inclusive suas pendências e caminhos de logs não disponíveis no ZIP. O PDF de referências permanece histórico e não foi recompilado.

## Registro histórico preservado (não representa nova execução)

# EcoOrd — Verificação de DOIs (Fases 6D e 7E)

Verificação de todos os DOIs do pacote contra o Crossref (`api.crossref.org`) em 2026-12-09 (Fase 6D, 24 DOIs) e 2026-12-10 (Fase 7E, 4 DOIs). Registros brutos: `../doi-verification.json`, `../doi-verification-2.json`, `../doi-verification-3.json` (6D) e `working/logs/7E-doi-verification.json` (7E). Companheiro de referências: `EcoOrd-References.md` (+ `.bib` e `.ris`).

## 1. Status por DOI

| # | Referência | DOI | Status | Conferência (Crossref) |
|---|---|---|---|---|
| 1 | Legendre & Legendre (2012, livro) | `10.1016/C2010-0-66470-4` | verified-via-isbn | Numerical Ecology (None) |
| 2 | Legendre & Gallagher (2001) | `10.1007/s004420100716` | verified | Ecologically meaningful transformations for ordination  (2001), v. 129, p. 271-280 |
| 3 | Legendre & Anderson (1999) | `10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2` | verified | DISTANCE-BASED REDUNDANCY ANALYSIS: TESTING MULTISPECIE (1999), v. 69, p. 1-24 |
| 4 | Anderson & Willis (2003) | `10.1890/0012-9658(2003)084[0511:CAOPCA]2.0.CO;2` | verified | CANONICAL ANALYSIS OF PRINCIPAL COORDINATES: A USEFUL M (2003), v. 84, p. 511-525 |
| 5 | Anderson (2001) | `10.1111/j.1442-9993.2001.01070.pp.x` | verified | A new method for non‐parametric multivariate analysis o (2001), v. 26, p. 32-46 |
| 6 | McArdle & Anderson (2001) | `10.1890/0012-9658(2001)082[0290:FMMTCD]2.0.CO;2` | verified | FITTING MULTIVARIATE MODELS TO COMMUNITY DATA: A COMMEN (2001), v. 82, p. 290-297 |
| 7 | Borcard et al. (1992) | `10.2307/1940179` | verified | Partialling out the Spatial Component of Ecological Var (1992), v. 73, p. 1045-1055 |
| 8 | Peres-Neto et al. (2006) | `10.1890/0012-9658(2006)87[2614:VPOSDM]2.0.CO;2` | verified | VARIATION PARTITIONING OF SPECIES DATA MATRICES: ESTIMA (2006), v. 87, p. 2614-2625 |
| 9 | Blanchet et al. (2008) | `10.1890/07-0986.1` | verified | FORWARD SELECTION OF EXPLANATORY VARIABLES (2008), v. 89, p. 2623-2632 |
| 10 | Dray et al. (2006) | `10.1016/j.ecolmodel.2006.02.015` | verified | Spatial modelling: a comprehensive framework for princi (2006), v. 196, p. 483-493 |
| 11 | Legendre et al. (2005) | `10.1890/05-0549` | verified | ANALYZING BETA DIVERSITY: PARTITIONING THE SPATIAL VARI (2005), v. 75, p. 435-450 |
| 12 | Gower (1966) | `10.1093/biomet/53.3-4.325` | verified | Some distance properties of latent root and vector meth (1966), v. 53, p. 325-338 |
| 13 | Gower & Legendre (1986) | `10.1007/BF01896809` | verified | Metric and Euclidean properties of dissimilarity coeffi (None), v. 3, p. 5-48 |
| 14 | Kruskal (1964a) | `10.1007/BF02289565` | verified | Multidimensional Scaling by Optimizing Goodness of Fit  (1964), v. 29, p. 1-27 |
| 15 | Kruskal (1964b) | `10.1007/BF02289694` | verified | Nonmetric Multidimensional Scaling: A Numerical Method (1964), v. 29, p. 115-129 |
| 16 | Hill & Gauch (1980) | `10.1007/BF00048870` | verified | Detrended correspondence analysis: An improved ordinati (1980), v. 42, p. 47-58 |
| 17 | Lingoes (1971) | `10.1007/BF02291398` | verified | Some Boundary Conditions for a Monotone Analysis of Sym (1971), v. 36, p. 195-203 |
| 18 | Cailliez (1983) | `10.1007/BF02294026` | verified | The Analytical Solution of the Additive Constant Proble (1983), v. 48, p. 305-308 |
| 19 | Frontier (1976) | `10.1016/0022-0981(76)90076-9` | verified | Étude de la décroissance des valeurs propres dans une a (1976), v. 25, p. 67-75 |
| 20 | Borcard et al. (2018, livro) | `10.1007/978-3-319-71404-2` | verified | Numerical Ecology with R (2018) |
| 21 | Efron & Tibshirani (1993, livro) | `10.1007/978-1-4899-4541-9` | verified | An Introduction to the Bootstrap ([[1993]]) |
| 22 | vegan 2.7-8 (CRAN DOI) | `10.32614/CRAN.package.vegan` | verified | vegan: Community Ecology Package (2001) |
| 23 | Paradis & Schliep (2019, ape 5.0) | `10.1093/bioinformatics/bty633` | verified | ape 5.0: an environment for modern phylogenetics and ev (2018), v. 35, p. 526-528 |
| 24 | Dray & Dufour (2007, ade4) | `10.18637/jss.v022.i04` | verified | The
                    <b>ade4</b>
                    (2007), v. 22 |
| 25 | ter Braak & Verdonschot (1995) | `10.1007/BF00877430` | verified | Canonical correspondence analysis and related multivariate methods in aquatic ecology (1995), v. 57, p. 255-289 |
| 26 | Zhou et al. (2023) | `10.1038/s41598-023-34515-y` | verified | Nonlinear canonical correspondence analysis and its application (2023), v. 13, art. 7518 |
| 27 | Jiang et al. (2023) | `10.1371/journal.pgen.1010517` | verified | Canonical correlation analysis for multi-omics: Application to cross-cohort analysis (2023), v. 19, e1010517 |
| 28 | Greenacre (2009) | `10.2139/ssrn.1435256` | verified | Canonical Correspondence Analysis in Social Science Research (2009), posted-content (SSRN) |

Total: 28 DOIs verificados, 0 falhas. (Os dois DOIs antigos e errados não entram na contagem: ver §2.)

## 2. Correções (antes / depois + fonte da verificação)

As duas correções foram feitas na Fase 2; esta fase as **re-verificou** consultando os DOIs antigo e novo no Crossref.

### Lingoes (1971)

- **Antes (Fase 1):** `10.1007/BF02291319`
- **Depois (Fase 2, confirmado aqui):** `10.1007/BF02291398`
- **Fonte:** Crossref `api.crossref.org/works/10.1007/BF02291398` → “Some Boundary Conditions for a Monotone Analysis of Symmetric Matrices”, James C. Lingoes, *Psychometrika* 36, 195–203, 1971. O DOI antigo resolve para Mandrioli (1992), “Dear Colleague”, *Aerobiologia* 8: 4 — outro artigo.

### Cailliez (1983)

- **Antes (Fase 1):** `10.1007/BF02294050`
- **Depois (Fase 2, confirmado aqui):** `10.1007/BF02294026`
- **Fonte:** Crossref `api.crossref.org/works/10.1007/BF02294026` → “The Analytical Solution of the Additive Constant Problem”, Francis Cailliez, *Psychometrika* 48, 305–308, 1983. O DOI antigo resolve para van den Wollenberg (1977), “Redundancy Analysis an Alternative for Canonical Correlation Analysis”, *Psychometrika* 42: 207–219 — outro artigo.

## 3. DOIs verificados pela primeira vez nesta fase

- **Gower & Legendre (1986):** `10.1007/BF01896809` — consulta bibliográfica no Crossref e fetch direto do DOI: “Metric and Euclidean properties of dissimilarity coefficients”, *Journal of Classification* 3: 5–48, 1986.
- **Legendre & Legendre (2012, livro):** `10.1016/C2010-0-66470-4` — filtro por ISBN `isbn:9780444538680` no Crossref; o tipo é registrado como edited-book, mas o ISBN confere. Os capítulos têm DOIs com o prefixo `10.1016/B978-0-444-53868-0`.
- **Efron & Tibshirani (1993):** `10.1007/978-1-4899-4541-9` — registro Crossref: título, ano 1993, e lista de ISBNs inclui o ISBN original Chapman & Hall 978-0-412-04231-7.

### Fase 7E (2026-12-10, CCA)

- **ter Braak & Verdonschot (1995):** `10.1007/BF00877430` — “Canonical correspondence analysis and related multivariate methods in aquatic ecology”, *Aquatic Sciences* 57(3), 255–289, 1995.
- **Zhou et al. (2023):** `10.1038/s41598-023-34515-y` — “Nonlinear canonical correspondence analysis and its application”, *Scientific Reports* 13, 7518, 2023.
- **Jiang et al. (2023):** `10.1371/journal.pgen.1010517` — “Canonical correlation analysis for multi-omics: Application to cross-cohort analysis”, *PLOS Genetics* 19(5), e1010517, 2023. Registro Crossref com 27 autores.
- **Greenacre (2009):** `10.2139/ssrn.1435256` — “Canonical Correspondence Analysis in Social Science Research”, tipo posted-content (SSRN), ano 2009 no Crossref. Fetch direto de `doi.org/10.2139/ssrn.1435256` falhou em 2026-12-10 (curl 000); o registro Crossref é a fonte autoritativa.

## 4. Pendências

- Sincronizar os DOIs corrigidos/verificados em `pkg/vignettes/references.bib` (Lingoes, Cailliez e Gower & Legendre estão sem DOI nesse arquivo).
- Licenças de BiodiversityR e codep (pendência da Fase 1 §12) continuam sem verificação — nenhum dos dois é dependência do pacote.
- O EcoOrd ainda não tem DOI próprio (repositório GitHub inexistente; NOTE do CRAN incoming).


## Conferência incremental em 14/12/2026

Os 28 registros acima são evidência histórica, não foram todos reverificados nesta etapa. Novas referências conferidas em fontes públicas:

* Anderson, M. J. (2006). Distance-based tests for homogeneity of multivariate dispersions. Biometrics 62, 245-253. https://doi.org/10.1111/j.1541-0420.2005.00440.x. Fonte: https://pubmed.ncbi.nlm.nih.gov/16542252/
* Phipson, B.; Smyth, G. K. (2010). Permutation P-values should never be zero: calculating exact P-values when permutations are randomly drawn. Statistical Applications in Genetics and Molecular Biology 9, Article 39. https://doi.org/10.2202/1544-6115.1585. Fonte: https://pubmed.ncbi.nlm.nih.gov/21044043/
* vegan, documentação de Procrustes e PROTEST: https://vegandevs.github.io/vegan/reference/procrustes.html
* vegan, extração de resultados permutacionais: https://vegandevs.github.io/vegan/reference/permustats.html

A existência das versões declaradas de vegan 2.7-8, ape 5.8-1, glmnet 5.2, BiodiversityR 2.18-1, adespatial 0.3-30 e ade4 1.7-24 foi confirmada nas respectivas páginas CRAN. A necessidade das versões mínimas ainda requer testes em ambientes com dependências antigas.

### Incremental verification 01E

- Zhou L, Liu Z, Liu F, Peng J, Zhou T (2023). Nonlinear canonical correspondence analysis and its application. Scientific Reports 13, 7518. https://doi.org/10.1038/s41598-023-34515-y. Publisher article checked for equations 14 and 15.
- Phipson B, Smyth GK (2010). Permutation P-values should never be zero: calculating exact P-values when permutations are randomly drawn. Statistical Applications in Genetics and Molecular Biology 9, Article 39. https://doi.org/10.2202/1544-6115.1585. PubMed PMID 21044043 checked.

## Incremental verification 02G

- De Cáceres, Legendre and Moretti (2010). Improving indicator species analysis by combining groups of sites. Oikos 119, 1674-1684. https://doi.org/10.1111/j.1600-0706.2010.18334.x (publisher record).
- Clarke, K. R. (1993). Non-parametric multivariate analyses of changes in community structure. Australian Journal of Ecology 18, 117-143. https://doi.org/10.1111/j.1442-9993.1993.tb00438.x (publisher record).
- De Cáceres and Legendre (2009) and Warton et al. (2012), already in BibTeX and RIS, reconfirmed via PubMed and publisher respectively.
- Engine documentation: https://emf-creaf.github.io/indicspecies/reference/multipatt.html and https://vegandevs.github.io/vegan/reference/simper.html. Source snapshots inspected at https://rdrr.io/cran/indicspecies/src/R/multipatt.R and https://rdrr.io/cran/vegan/src/R/simper.R; installed-version behavior awaits local validation.
