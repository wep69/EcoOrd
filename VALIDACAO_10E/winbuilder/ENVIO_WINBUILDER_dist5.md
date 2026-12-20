# Reenvio ao win-builder — candidata dist5 (correção SVG/macOS)

Data: 2026-12-19, ~14:20 (America/Sao_Paulo).

- Tarball: `EcoOrd_0.6.0.9064.tar.gz` (gerado no `15_oficial_full`, build oficial),
  2.965.828 bytes, SHA-256
  `9c8ec1f8c6e1c80240d5749432ed2f0c26a8d17e6f214a6581a7750b905921c1`.
- Candidata: `07_nova_candidata/dist5`, SHA-256
  `b28b2eb33fe977f45e3095323821fee598b2d90d7bbcafcd17a6a6f778386c3d`
  (manifesto `e17fafec…`), com a correção 16 (probe runtime do Cairo/SVG).
- Envios: R-devel e R-release (HTTP 200; arquivo listado no FTP em
  `R-devel/` e `R-release/`).
- Evidências: `resposta_devel_dist5.html`, `resposta_release_dist5.html`,
  `envio_devel_dist5.txt`, `envio_release_dist5.txt`.
- O envio anterior (dist4, `5bc6a8d7…`) teve como resultado R-release
  3 NOTEs (log em `check-winbuilder-R-release.txt`) e R-devel 3 NOTEs
  (informado pelo responsável). Aquela candidata foi substituída pela dist5
  por causa do defeito de portabilidade macOS (ver `../14_macos_gha/`).
- **Resultado dist5 (R-release), recebido em 2026-12-19 17:25:40 UTC:
  `Status: 3 NOTEs` (0 ERROR, 0 WARNING)** — log literal em
  `check-winbuilder-R-release-dist5.txt` (testes, exemplos, vinhetas e
  manuais OK; NOTEs: incoming feasibility, Rd line widths, exemplos > 10 s).
  R-devel: aguardando a mensagem (não capturada neste ambiente).
