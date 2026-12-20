# Resultado do check macOS (GitHub Actions) — candidata dist5

Data: 2026-12-19. Run: https://github.com/wep69/EcoOrd-macos-check/actions/runs/50516259631
(commit `508786f`, repo temporário `wep69/EcoOrd-macos-check`).

Tarball verificado: `EcoOrd_0.6.0.9064.tar.gz`, 2.965.828 bytes,
SHA-256 `9c8ec1f8c6e1c80240d5749432ed2f0c26a8d17e6f214a6581a7750b905921c1`
(= tarball oficial do `15_oficial_full`).
Candidata: `07_nova_candidata/dist5` (SHA-256 `b28b2eb3…`), com a correção 16
(probe runtime do Cairo/SVG).

| Runner | R / plataforma | Status | exit |
|---|---|---|---|
| macos-15 (arm64) | R 4.6.2, aarch64-apple-darwin23 | **3 NOTEs** (0 ERROR, 0 WARNING) | 0 |
| macos-15-intel (x86_64) | R 4.6.2, x86_64-apple-darwin20 | **3 NOTEs** (0 ERROR, 0 WARNING) | 0 |

NOTEs (iguais às do Windows/win-builder):
1. CRAN incoming feasibility (New submission, versão 0.6.0.9064 com componente
   grande, URLs CRAN não canônicas em inst/doc, etc.);
2. Rd line widths (`\usage` > 90 caracteres em EO_ordination_3d.Rd e EO_table.Rd);
3. Examples > 10 s (EO_cca_compare, EO_cca_nonlinear).

Passos-chave: `checking examples ... OK`, `--run-donttest ... OK`,
`checking tests ... OK` (testthat, sem falhas), `re-building of vignette
outputs ... OK`.

Artefatos: `artifacts-dist5/check-arm64/` e `artifacts-dist5/check-x86_64/`
(`00check.log`, `check-output.txt`, `check-exit.txt`).
Para comparação, o log da rodada dist4 (1 ERROR/3 NOTEs) está em
`artifacts-run2/` (causa: `capabilities("cairo")` sem XQuartz → correção 16).
