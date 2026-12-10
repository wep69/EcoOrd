# EcoOrd — Verificação de DOIs (Fase 6D)

Verificação de todos os DOIs do pacote contra o Crossref (`api.crossref.org`) em 2026-12-09. Registros brutos: `../doi-verification.json`, `../doi-verification-2.json`, `../doi-verification-3.json`. Companheiro de referências: `EcoOrd-References.md` (+ `.bib` e `.ris`).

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

Total: 24 DOIs verificados, 0 falhas. (Os dois DOIs antigos e errados não entram na contagem: ver §2.)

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

## 4. Pendências

- Sincronizar os DOIs corrigidos/verificados em `pkg/vignettes/references.bib` (Lingoes, Cailliez e Gower & Legendre estão sem DOI nesse arquivo).
- Licenças de BiodiversityR e codep (pendência da Fase 1 §12) continuam sem verificação — nenhum dos dois é dependência do pacote.
- O EcoOrd ainda não tem DOI próprio (repositório GitHub inexistente; NOTE do CRAN incoming).
