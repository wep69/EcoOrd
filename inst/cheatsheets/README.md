# EcoOrd cheatsheets — index

Eight thematic cheatsheets for EcoOrd 0.5.0 (working copy, 2026-12-09;
the validated tarball is 0.4.0 — see `working/FASE6D-relatorio.md`).
Each cheatsheet is delivered as a Markdown source (the source *is*
the accessible alternative) and a compiled PDF (~1–2 pages, two
columns). Build: `./build-cheatsheets.sh` (pandoc 3.7.0.2 + TinyTeX
xelatex, custom template `latex-template.tex`).

| # | File | Theme | Functions covered |
|---|---|---|---|
| 01 | `cheatsheet-01-pcoa.md` / `.pdf` | PCoA | `EO_pcoa()`, `EO_table()`, `EO_scree()` |
| 02 | `cheatsheet-02-nmds.md` / `.pdf` | NMDS | `EO_nmds()`, `EO_nmds_stress()`, `EO_shepard()` |
| 03 | `cheatsheet-03-ca-dca.md` / `.pdf` | CA / DCA | `EO_ca()`, `EO_dca()`, `EO_table()`, `EO_contrib_plot()` |
| 04 | `cheatsheet-04-dbrda-cap.md` / `.pdf` | dbRDA / CAP | `EO_dbrda()`, `EO_cap()`, `EO_test()` |
| 05 | `cheatsheet-05-rda.md` / `.pdf` | RDA | `EO_rda()`, `EO_envfit()`, `EO_forward_sel()` |
| 06 | `cheatsheet-06-varpart.md` / `.pdf` | Variation partitioning | `EO_varpart()` |
| 07 | `cheatsheet-07-bootstrap.md` / `.pdf` | Bootstrap / uncertainty | `EO_bootstrap()`, `EO_stability()` |
| 08 | `cheatsheet-08-graficos-3d.md` / `.pdf` | Graphics and 3D | `EO_plot()`, `EO_biplot()`, `EO_scree()`, `EO_shepard()`, `EO_dist_heatmap()`, `EO_contrib_plot()`, `EO_plot_3d()`, `EO_plot_alt_text()`, `EO_save_plot()`, `EO_report_bundle()` |

`EO_preflight()` is introduced in cheatsheet 01 (run it before any
ordination) and used in 02/03; `EO_table()` is the textual version of
every figure and is covered in 01, 03 and 07. All 26 exported
functions appear in at least one cheatsheet.

Every number in the cheatsheets is an executed value (dune meadow
`vegan::dune` examples, R 4.6.2): the evidence is
`../cookbook/evidence.json` (full Rd examples) and
`../cookbook/cookbook-meta.json` (minimal examples), and the frozen
values are also recorded in the Fase 2–5 reports. No value was
invented.

Visual inspection: every PDF was compiled and every page rendered
and inspected (0 overfull boxes in the LaTeX logs; 7 sheets of
2 pages, sheet 06 of 1 page).
