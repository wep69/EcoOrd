#!/usr/bin/env python3
"""Os 24 diagramas dos infograficos do EcoOrd 0.5.0 (subfase 6B, Fase 6).

Cada funcao d_NN(d, x, y, w) desenha dentro de um quadro com borda e
devolve a altura ocupada. Numeros SOMENTE nos 4 infograficos
quantitativos (07, 08, 12, 20), todos congelados da FASE5-relatorio.md.
Os demais diagramas sao esquematicos: valores ilustrativos sao rotulados
como "ilustrativo" ou omitidos.
"""
from svgkit import OI, INK, MUTED, RULE, wrap

BLUE = OI["blue"]
GREEN = OI["bluish_green"]
VERM = OI["vermillion"]
ORANGE = OI["orange"]
PURPLE = OI["reddish_purple"]
SKY = OI["sky_blue"]
YELLOW = OI["yellow"]


def _frame(d, x, y, w, h, title=None):
    d.rect(x, y, w, h, fill="#FFFFFF", stroke=RULE, sw=1.5, r=8)
    if title:
        d.text(x + 16, y + 30, title, size=19, weight="bold", fill=INK)
    return y + (44 if title else 0)


def _box(d, x, y, w, h, label, fill, sub=None, tcol="#FFFFFF", size=19):
    d.rect(x, y, w, h, fill=fill, r=8)
    d.text(x + w / 2, y + h / 2 - (10 if sub else -6), label, size=size,
           weight="bold", fill=tcol, anchor="middle")
    if sub:
        d.text(x + w / 2, y + h / 2 + 18, sub, size=16, fill=tcol,
               anchor="middle")
    return h


def _bar(d, x, y0, w, val, vmax, color, label, vlabel, hmax=190):
    """Barra vertical a partir de y0 (base); devolve nada."""
    h = max(6, hmax * val / vmax)
    d.rect(x, y0 - h, w, h, fill=color, r=4)
    d.text(x + w / 2, y0 - h - 10, vlabel, size=18, weight="bold",
           anchor="middle")
    d.text(x + w / 2, y0 + 26, label, size=17, anchor="middle", fill=MUTED)


# ---------------------------------------------------------------- 01
def d_double_zero(d, x, y, w):
    h = 440
    yy = _frame(d, x, y, w, h, "Tabela sitios x especies (valores ilustrativos)")
    # tabela 4 x 4
    cw, ch = 150, 44
    tx = x + 60
    cols = ["sp1", "sp2", "sp3", "sp4"]
    rows = ["S1", "S2", "S3", "S4"]
    vals = [[5, 0, 0, 2], [4, 0, 0, 3], [0, 0, 0, 0], [0, 6, 1, 0]]
    d.text(tx + 55, yy + 28, "sitio", size=17, fill=MUTED)
    for j, c in enumerate(cols):
        d.text(tx + 150 + j * cw + cw / 2, yy + 28, c, size=18, weight="bold",
               anchor="middle")
    for i, r in enumerate(rows):
        d.text(tx + 55, yy + 72 + i * ch, r, size=18, weight="bold")
        for j, v in enumerate(vals[i]):
            cx = tx + 150 + j * cw
            cy = yy + 44 + i * ch
            if v == 0:
                d.rect(cx, cy, cw - 8, ch - 6, fill="#FDECEA",
                       stroke=VERM, sw=1.5, r=6)
                d.text(cx + (cw - 8) / 2, cy + 28, "0", size=20,
                       weight="bold", fill=VERM, anchor="middle")
            else:
                d.text(cx + cw / 2, cy + 28, str(v), size=20, anchor="middle")
    yy += 44 + 4 * ch + 18
    d.rect(x + 24, yy, w - 48, 62, fill="#FDECEA", stroke=VERM, sw=1.5, r=8)
    d.text(x + 44, yy + 38, "0 + 0 nao e semelhanca: dois sitios sem a especie",
           size=19, weight="bold", fill=VERM)
    yy += 76
    d.rect(x + 24, yy, w - 48, 62, fill="#EAF6F1", stroke=GREEN, sw=1.5, r=8)
    d.text(x + 44, yy + 38, "Presenca conjunta sim: S1 e S2 partilham sp1 e sp4",
           size=19, weight="bold", fill=GREEN)
    return h


# ---------------------------------------------------------------- 02
def d_distances(d, x, y, w):
    h = 350
    yy = _frame(d, x, y, w, h, "Tres leituras de distancia entre dois sitios")
    pw = (w - 48) / 3
    # painel 1: euclidiana
    px = x + 24
    d.text(px + pw / 2, yy + 24, "Euclidiana", size=18, weight="bold",
           anchor="middle", fill=BLUE)
    d.text(px + pw / 2, yy + 48, "linha reta no espaco", size=16,
           anchor="middle", fill=MUTED)
    d.circle(px + 70, yy + 170, 12, BLUE)
    d.circle(px + pw - 70, yy + 90, 12, VERM)
    d.line(px + 70, yy + 170, px + pw - 70, yy + 90, stroke=INK, sw=2,
           dash="6 4")
    d.text(px + pw / 2, yy + 150, "distancia", size=16, anchor="middle")
    d.text(px + pw / 2, yy + 215, "pesa o duplo-zero", size=16,
           anchor="middle", fill=VERM)
    # painel 2: Bray-Curtis
    px = x + 24 + pw
    d.text(px + pw / 2, yy + 24, "Bray-Curtis", size=18, weight="bold",
           anchor="middle", fill=BLUE)
    d.text(px + pw / 2, yy + 48, "diferenca / soma", size=16, anchor="middle",
           fill=MUTED)
    for i, (a, b) in enumerate([(90, 30), (60, 90), (20, 70)]):
        bx = px + 40 + i * 90
        d.rect(bx, yy + 190 - a, 30, a, fill=BLUE, r=3)
        d.rect(bx + 34, yy + 190 - b, 30, b, fill=VERM, r=3)
    d.text(px + pw / 2, yy + 215, "ignora 0 + 0", size=16, anchor="middle",
           fill=GREEN)
    # painel 3: Jaccard
    px = x + 24 + 2 * pw
    d.text(px + pw / 2, yy + 24, "Jaccard", size=18, weight="bold",
           anchor="middle", fill=BLUE)
    d.text(px + pw / 2, yy + 48, "presenca / ausencia", size=16,
           anchor="middle", fill=MUTED)
    d.circle(px + pw / 2 - 40, yy + 140, 55, BLUE, stroke=BLUE)
    d.circle(px + pw / 2 + 40, yy + 140, 55, VERM, stroke=VERM)
    d.text(px + pw / 2, yy + 146, "em comum", size=16, fill="#FFFFFF",
           anchor="middle", weight="bold")
    d.text(px + pw / 2, yy + 215, "so conta presencas", size=16,
           anchor="middle", fill=GREEN)
    return h


# ---------------------------------------------------------------- 03
def d_preflight(d, x, y, w):
    h = 380
    yy = _frame(d, x, y, w, h, "EO_preflight(): cinco checagens antes de ordenar")
    checks = [
        ("Zeros", "proporcao de zeros", GREEN),
        ("Raras", "especies raras", BLUE),
        ("Gradiente", "tamanho do gradiente", PURPLE),
        ("Distancia", "simetria / zeros", ORANGE),
        ("Autovalores", "negativos esperados?", VERM),
    ]
    bw, gap = 190, 22
    total = 5 * bw + 4 * gap
    xx = x + (w - total) / 2
    for label, sub, col in checks:
        _box(d, xx, yy + 20, bw, 96, label, col, sub=sub, size=20)
        xx += bw + gap
    yy += 140
    d.text(x + 24, yy + 30, "Saida: status por checagem (ok / review / stop) e o",
           size=19)
    d.text(x + 24, yy + 62, "metodo recomendado. Recusa cedo o que nao pode ser",
           size=19)
    d.text(x + 24, yy + 94, "ordenado \u2014 antes de gastar tempo no ajuste.",
           size=19)
    d.rect(x + 24, yy + 116, w - 48, 52, fill="#FFF2CC", stroke=ORANGE,
           sw=1.5, r=8)
    d.text(x + 44, yy + 150, "Regra: preflight primeiro, ordenacao depois.",
           size=19, weight="bold")
    return h


# ---------------------------------------------------------------- 04
def d_pcoa_geometry(d, x, y, w):
    h = 460
    yy = _frame(d, x, y, w, h, "Da dissimilaridade aos eixos: dupla centragem")
    steps = [("D", "dissimilaridade", BLUE), ("D2", "ao quadrado", SKY),
             ("G", "dupla centragem", GREEN), ("eixos", "autovalores/vetores",
                                             PURPLE)]
    bw, gap = 220, 40
    xx = x + (w - (4 * bw + 3 * gap)) / 2
    for i, (label, sub, col) in enumerate(steps):
        _box(d, xx, yy + 10, bw, 84, label, col, sub=sub)
        if i < len(steps) - 1:
            d.arrow(xx + bw + 4, yy + 52, xx + bw + gap - 4, yy + 52)
        xx += bw + gap
    yy += 120
    # nuvem de pontos
    ox, oy = x + 120, yy + 200
    d.line(ox, oy, ox + 560, oy, stroke=INK, sw=2)
    d.line(ox, oy, ox, oy - 170, stroke=INK, sw=2)
    d.arrow(ox + 560, oy, ox + 600, oy)
    d.arrow(ox, oy - 170, ox, oy - 200)
    d.text(ox + 600, oy + 6, "PCoA 1", size=18, weight="bold", anchor="end")
    d.text(ox - 12, oy - 200, "PCoA 2", size=18, weight="bold", anchor="end")
    pts = [(120, -40, BLUE), (200, -90, BLUE), (260, -30, GREEN),
           (330, -120, VERM), (420, -70, VERM), (480, -140, PURPLE),
           (300, -60, GREEN), (170, -130, BLUE)]
    for px, py, col in pts:
        d.circle(ox + px, oy + py, 11, col)
    d.text(x + 24, yy + 236, "Cada eixo e uma combinacao dos sitios que preserva,",
           size=18, fill=MUTED)
    d.text(x + 24, yy + 264, "tanto quanto possivel, as dissimilaridades originais.",
           size=18, fill=MUTED)
    return h


# ---------------------------------------------------------------- 05
def d_negative_eigen(d, x, y, w):
    h = 400
    yy = _frame(d, x, y, w, h,
                "Autovalores negativos: a distancia nao e euclidiana")
    # esquerda: antes
    d.text(x + 40, yy + 24, "Antes: autovalores com parte negativa",
           size=18, weight="bold", fill=VERM)
    base = yy + 210
    vals = [0.42, 0.25, 0.10, -0.06, -0.12]
    labels = ["1", "2", "3", "4", "5"]
    for i, v in enumerate(vals):
        bx = x + 60 + i * 95
        col = GREEN if v >= 0 else VERM
        hh = abs(v) * 300
        if v >= 0:
            d.rect(bx, base - hh, 56, hh, fill=col, r=4)
            d.text(bx + 28, base - hh - 10, f"{v:.2f}", size=16,
                   anchor="middle", weight="bold")
        else:
            d.rect(bx, base, 56, hh, fill=col, r=4)
            d.text(bx + 28, base + hh + 22, f"{v:.2f}", size=16,
                   anchor="middle", weight="bold", fill=VERM)
        d.text(bx + 28, base + 72, "eixo " + labels[i], size=16,
               anchor="middle", fill=MUTED)
    d.line(x + 40, base, x + 560, base, stroke=INK, sw=2)
    d.text(x + 40, base + 104, "Eixos imaginarios nao tem", size=17, fill=VERM)
    d.text(x + 40, base + 130, "interpretacao geometrica.", size=17, fill=VERM)
    # direita: depois
    rx = x + w / 2 + 20
    d.text(rx, yy + 24, "Depois: correcao (Lingoes / Cailliez)",
           size=18, weight="bold", fill=GREEN)
    base2 = yy + 210
    vals2 = [0.46, 0.28, 0.12, 0.03, 0.01]
    for i, v in enumerate(vals2):
        bx = rx + 20 + i * 90
        hh = v * 300
        d.rect(bx, base2 - hh, 52, hh, fill=GREEN, r=4)
        d.text(bx + 26, base2 - hh - 10, f"{v:.2f}", size=16, anchor="middle",
               weight="bold")
        d.text(bx + 26, base2 + 72, "eixo " + labels[i], size=16,
               anchor="middle", fill=MUTED)
    d.line(rx, base2, rx + 480, base2, stroke=INK, sw=2)
    d.text(rx, base2 + 104, "Todos >= 0: escores reais.", size=17, fill=GREEN)
    d.text(rx, base2 + 130, "Valores ilustrativos.", size=17, fill=MUTED)
    return h


# ---------------------------------------------------------------- 06
def d_species_supp(d, x, y, w):
    h = 410
    yy = _frame(d, x, y, w, h, "Especies como variaveis suplementares (biplot)")
    ox, oy = x + 180, yy + 160
    d.line(ox - 60, oy, ox + 620, oy, stroke=INK, sw=1.5)
    d.line(ox, oy + 120, ox, oy - 120, stroke=INK, sw=1.5)
    d.text(ox + 620, oy + 30, "Eixo 1", size=17, anchor="end", fill=MUTED)
    d.text(ox - 12, oy - 120, "Eixo 2", size=17, anchor="end", fill=MUTED)
    for px, py in [(120, -40), (200, -90), (260, -30), (330, -120),
                   (420, -70), (480, -140), (300, -60), (170, -130)]:
        d.circle(ox + px, oy + py, 10, BLUE)
    # setas de especies
    for (dx, dy, lab) in [(260, -110, "sp. A"), (380, 60, "sp. B"),
                          (-90, -100, "sp. C")]:
        d.arrow(ox, oy, ox + dx, oy + dy, stroke=VERM, sw=2.5)
        d.text(ox + dx + (14 if dx >= 0 else -14), oy + dy + 6, lab, size=18,
               weight="bold", fill=VERM,
               anchor="start" if dx >= 0 else "end")
    d.text(x + 24, yy + 300, "A seta e a correlacao especie-eixo (escala documentada):",
           size=18)
    d.text(x + 24, yy + 328, "direcao = com que eixo a especie se associa;",
           size=18)
    d.text(x + 24, yy + 356, "comprimento = forca da associacao. Nao e abundancia.",
           size=18)
    return h


# ---------------------------------------------------------------- 07 (QUANT)
def d_scree_pcoa(d, x, y, w):
    h = 460
    yy = _frame(d, x, y, w, h,
                "Scree da PCoA dune (Bray-Curtis, correcao Lingoes)")
    base = yy + 230
    vmax = 35.0
    # linha broken-stick em 10,49
    bs_y = base - 190 * 10.49 / vmax
    d.line(x + 60, bs_y, x + w - 60, bs_y, stroke=VERM, sw=2.5,
           dash="10 6")
    d.text(x + w - 60, bs_y - 12, "broken-stick: 10,49%", size=18,
           weight="bold", fill=VERM, anchor="end")
    vals = [("Eixo 1", 29.54, BLUE), ("Eixo 2", 18.23, GREEN),
            ("Eixo 3", 9.10, SKY)]
    bw = 170
    xx = x + 130
    for label, v, col in vals:
        # rotulo do valor DENTRO da barra (a linha do broken-stick
        # passaria por cima do rotulo do eixo 3 se ficasse acima)
        hh = max(6, 190 * v / vmax)
        d.rect(xx, base - hh, bw, hh, fill=col, r=4)
        d.text(xx + bw / 2, base - hh + 26,
               f"{v:.2f}%".replace(".", ","), size=18, weight="bold",
               fill="#FFFFFF", anchor="middle")
        d.text(xx + bw / 2, base + 26, label, size=17, anchor="middle",
               fill=MUTED)
        xx += bw + 110
    d.line(x + 60, base, x + w - 60, base, stroke=INK, sw=2)
    d.text(x + 60, base + 56, "% de inercia por eixo (EO_table).", size=17,
           fill=MUTED)
    d.text(x + 60, base + 84, "Eixos 1 e 2 acima do broken-stick: retidos.",
           size=18, weight="bold", fill=GREEN)
    d.text(x + 60, base + 112, "Eixo 3 (9,10%) abaixo do broken-stick, mas o",
           size=18)
    d.text(x + 60, base + 140, "3D segue justificado (ver infografico 21).",
           size=18)
    return h


# ---------------------------------------------------------------- 08 (QUANT)
def d_nmds_stress(d, x, y, w):
    h = 420
    yy = _frame(d, x, y, w, h, "NMDS dune (k = 2): stress e diagrama de Shepard")
    # escala de stress
    d.text(x + 40, yy + 24, "Stress = 0,1183", size=22, weight="bold",
           fill=BLUE)
    sx0, sx1 = x + 60, x + w - 60
    sy = yy + 90
    for i, col in enumerate([GREEN, GREEN, "#E69F00", VERM]):
        d.rect(sx0 + i * (sx1 - sx0) / 4, sy, (sx1 - sx0) / 4, 26, fill=col)
    mx = sx0 + (sx1 - sx0) * 0.1183 / 0.30
    d.line(mx, sy - 14, mx, sy + 40, stroke=INK, sw=3)
    d.text(mx, sy + 64, "0,1183", size=18, weight="bold", anchor="middle")
    d.text(sx0, sy + 64, "0", size=16, fill=MUTED)
    d.text(sx1, sy + 64, "0,30", size=16, fill=MUTED, anchor="end")
    d.text(x + 40, yy + 190, "Stress baixo: a ordem das dissimilaridades e bem",
           size=18)
    d.text(x + 40, yy + 218, "preservada em 2 dimensoes.", size=18)
    # Shepard
    d.rect(x + 40, yy + 236, w - 80, 130, fill="#F7F7F7", stroke=RULE, sw=1,
           r=8)
    d.text(x + 60, yy + 268, "Diagrama de Shepard (esquematico): dissimilaridade",
           size=18, weight="bold")
    d.text(x + 60, yy + 296, "x distancia de ordenacao, com a monotona dhat em",
           size=18)
    d.text(x + 60, yy + 324, "degraus. R2 = 0,986 = 1 - stress2.", size=18,
           weight="bold", fill=BLUE)
    d.text(x + 60, yy + 352, "Quanto mais perto de 1, melhor o ajuste nao metrico.",
           size=17, fill=MUTED)
    return h


# ---------------------------------------------------------------- 09
def d_arch(d, x, y, w):
    h = 370
    yy = _frame(d, x, y, w, h, "CA: o arco. DCA: o arco removido")
    # painel CA: arco
    d.text(x + 40, yy + 24, "CA: efeito de arco (gradiente longo)",
           size=18, weight="bold", fill=VERM)
    ox, oy = x + 90, yy + 230
    d.line(ox, oy, ox + 420, oy, stroke=INK, sw=1.5)
    d.line(ox, oy, ox, oy - 150, stroke=INK, sw=1.5)
    import math
    pts = []
    for i in range(21):
        t = i / 20.0
        px = ox + 30 + t * 360
        py = oy - 20 - 110 * math.sin(math.pi * t) * 0.9 - 10 * t
        pts.append((px, py))
    d.polyline(pts, stroke=VERM, sw=2.5)
    for px, py in pts[::3]:
        d.circle(px, py, 9, VERM)
    d.text(x + 40, yy + 270, "O eixo 2 e uma funcao do eixo 1:", size=17,
           fill=VERM)
    d.text(x + 40, yy + 296, "artefato, nao um segundo gradiente.", size=17,
           fill=VERM)
    # painel DCA
    rx = x + w / 2 + 20
    d.text(rx, yy + 24, "DCA: detrending por segmentos",
           size=18, weight="bold", fill=GREEN)
    ox2, oy2 = rx + 50, yy + 230
    d.line(ox2, oy2, ox2 + 420, oy2, stroke=INK, sw=1.5)
    d.line(ox2, oy2, ox2, oy2 - 150, stroke=INK, sw=1.5)
    for i in range(7):
        px = ox2 + 30 + i * 55
        py = oy2 - 30 - (i % 3) * 25
        d.circle(px, py, 9, GREEN)
    d.line(ox2 + 20, oy2 - 60, ox2 + 430, oy2 - 60, stroke=GREEN, sw=2.5,
           dash="8 5")
    d.text(rx, yy + 270, "O eixo 2 e recentrado por segmento:", size=17,
           fill=GREEN)
    d.text(rx, yy + 296, "o arco some; o eixo 2 volta a informar.", size=17,
           fill=GREEN)
    return h


# ---------------------------------------------------------------- 10
def d_dbrda(d, x, y, w):
    h = 420
    yy = _frame(d, x, y, w, h, "dbRDA: a distancia entra na regressao")
    steps = [("Dissimilaridade", "Bray-Curtis etc.", BLUE),
             ("PCoA", "escores dos sitios", SKY),
             ("RDA", "escores ~ ambiente", GREEN),
             ("Teste", "permutacao", PURPLE)]
    bw, gap = 230, 28
    xx = x + (w - (4 * bw + 3 * gap)) / 2
    for i, (label, sub, col) in enumerate(steps):
        _box(d, xx, yy + 10, bw, 84, label, col, sub=sub)
        if i < len(steps) - 1:
            d.arrow(xx + bw + 4, yy + 52, xx + bw + gap - 4, yy + 52)
        xx += bw + gap
    yy += 120
    # barra restrito x nao restrito
    d.text(x + 40, yy + 24, "Inercia particionada (esquematico):", size=18,
           weight="bold")
    bx, by = x + 40, yy + 60
    d.rect(bx, by, 620, 54, fill=GREEN, r=6)
    d.rect(bx + 620, by, 380, 54, fill="#DDDDDD", r=6)
    d.text(bx + 310, by + 34, "restrita (ambiente)", size=18, weight="bold",
           fill="#FFFFFF", anchor="middle")
    d.text(bx + 810, by + 34, "residual", size=18, weight="bold",
           anchor="middle")
    d.text(x + 40, yy + 164, "O R2 mede a fracao restrita; o R2 ajustado corrige",
           size=18)
    d.text(x + 40, yy + 192, "pelo numero de preditores (ver infografico 12).",
           size=18)
    d.text(x + 40, yy + 220, "Sem distancia ecologica, seria uma RDA comum.",
           size=18, fill=MUTED)
    return h


# ---------------------------------------------------------------- 11
def d_cap(d, x, y, w):
    h = 470
    yy = _frame(d, x, y, w, h, "CAP: discriminar grupos no espaco de PCoA")
    ox, oy = x + 180, yy + 190
    d.line(ox - 60, oy, ox + 620, oy, stroke=INK, sw=1.5)
    d.line(ox, oy + 140, ox, oy - 140, stroke=INK, sw=1.5)
    # grupos
    for (cx, cy, col, lab) in [(150, -60, BLUE, "Grupo A"),
                               (380, -10, VERM, "Grupo B"),
                               (520, -90, GREEN, "Grupo C")]:
        d.circle(ox + cx, oy + cy, 62, col, stroke=col)
        # pontos dentro
        for (dx, dy) in [(-25, -15), (10, 20), (25, -25), (-5, 30), (30, 10)]:
            d.circle(ox + cx + dx, oy + cy + dy, 8, "#FFFFFF")
        d.text(ox + cx, oy + cy + 92, lab, size=18, weight="bold", fill=col,
               anchor="middle")
    d.arrow(ox - 40, oy + 110, ox + 620, oy - 120, stroke=PURPLE, sw=3)
    d.text(ox + 470, oy - 150, "eixo discriminante (LDA sobre PCoA)",
           size=17, weight="bold", fill=PURPLE, anchor="middle")
    d.text(x + 24, yy + 330, "CAP = PCoA seguida de analise discriminante linear.",
           size=18)
    d.text(x + 24, yy + 358, "Nao e o capscale() do vegan: aqui a CAP e original,",
           size=18)
    d.text(x + 24, yy + 386, "de Anderson & Willis (2003).", size=18)
    return h


# ---------------------------------------------------------------- 12 (QUANT)
def d_variance_explained(d, x, y, w):
    h = 480
    yy = _frame(d, x, y, w, h, "Variancia explicada: CA dune e dbRDA dune")
    # CA
    d.text(x + 40, yy + 24, "CA dune: autovalor do eixo 1 dentro da inercia total",
           size=19, weight="bold", fill=BLUE)
    bx, by = x + 40, yy + 60
    tot_w = 900
    seg_w = tot_w * 0.5360 / 2.1153
    d.rect(bx, by, tot_w, 54, fill="#DDDDDD", r=6)
    d.rect(bx, by, seg_w, 54, fill=BLUE, r=6)
    d.text(bx + seg_w / 2, by + 34, "eixo 1: 0,5360", size=18, weight="bold",
           fill="#FFFFFF", anchor="middle")
    d.text(bx + seg_w + 20, by + 34, "inercia total: 2,1153", size=18,
           weight="bold")
    d.text(x + 40, yy + 150, "O eixo 1 carrega a maior parte da inercia; os demais",
           size=18)
    d.text(x + 40, yy + 178, "eixos dividem o restante (EO_table).", size=18)
    # dbRDA
    yy2 = yy + 210
    d.text(x + 40, yy2 + 24, "dbRDA dune: R2, R2 ajustado e teste de permutacao",
           size=19, weight="bold", fill=GREEN)
    bx2, by2 = x + 40, yy2 + 60
    d.rect(bx2, by2, 620, 50, fill=GREEN, r=6)
    d.rect(bx2 + 620, by2, 280, 50, fill="#DDDDDD", r=6)
    d.text(bx2 + 310, by2 + 32, "R2 = 0,3742", size=19, weight="bold",
           fill="#FFFFFF", anchor="middle")
    d.text(bx2 + 760, by2 + 32, "R2 aj. = 0,2073", size=19, weight="bold",
           anchor="middle")
    d.text(x + 40, yy2 + 140, "p = 0,002 (permutacao): o ambiente explica a comunidade",
           size=18)
    d.text(x + 40, yy2 + 168, "bem alem do acaso; o R2 ajustado penaliza os",
           size=18)
    d.text(x + 40, yy2 + 196, "preditores e e o numero a relatar.", size=18)
    return h


# ---------------------------------------------------------------- 13
def d_rda_hellinger(d, x, y, w):
    h = 380
    yy = _frame(d, x, y, w, h, "RDA sem o duplo-zero: transformar antes de regredir")
    steps = [("Tabela bruta", "contagens", VERM),
             ("Hellinger", "raiz da proporcao", BLUE),
             ("RDA", "Y transf. ~ ambiente", GREEN)]
    bw, gap = 280, 40
    xx = x + (w - (3 * bw + 2 * gap)) / 2
    for i, (label, sub, col) in enumerate(steps):
        _box(d, xx, yy + 10, bw, 84, label, col, sub=sub)
        if i < len(steps) - 1:
            d.arrow(xx + bw + 4, yy + 52, xx + bw + gap - 4, yy + 52)
        xx += bw + gap
    yy += 120
    d.text(x + 40, yy + 30, "A transformacao de Hellinger da peso menor as especies",
           size=19)
    d.text(x + 40, yy + 62, "abundantes e torna a distancia euclidiana sobre os",
           size=19)
    d.text(x + 40, yy + 94, "dados transformados ecologicamente defensavel.",
           size=19)
    d.rect(x + 40, yy + 120, w - 80, 84, fill="#EAF3FA", stroke=BLUE,
           sw=1.5, r=8)
    d.text(x + 60, yy + 152, "Triplot: sitios + especies + setas ambientais",
           size=19, weight="bold", fill=BLUE)
    d.text(x + 60, yy + 182, "juntos, com escala documentada.",
           size=19, weight="bold", fill=BLUE)
    return h


# ---------------------------------------------------------------- 14
def d_varpart(d, x, y, w):
    h = 450
    yy = _frame(d, x, y, w, h,
                "Particao de variacao: tres conjuntos de preditores")
    cx, cy, r = x + w / 2, yy + 200, 85
    d.circle(cx - 95, cy, r, BLUE, stroke=BLUE)
    d.circle(cx + 95, cy, r, GREEN, stroke=GREEN)
    d.circle(cx, cy - 70, r, PURPLE, stroke=PURPLE)
    d.text(cx - 95, cy + r + 28, "Ambiente [a]", size=18, weight="bold",
           fill=BLUE, anchor="middle")
    d.text(cx + 95, cy + r + 28, "Espaco [b]", size=18, weight="bold",
           fill=GREEN, anchor="middle")
    d.text(cx, cy - 70 - r - 26, "Tempo [c]", size=18, weight="bold",
           fill=PURPLE, anchor="middle")
    d.text(cx, cy - 20, "compartilhada", size=16, fill="#FFFFFF",
           weight="bold", anchor="middle")
    d.text(x + 24, yy + 330, "Cada fracao pura mede o que so aquele conjunto explica;",
           size=18)
    d.text(x + 24, yy + 358, "a parte compartilhada nao pode ser atribuida a um so",
           size=18)
    d.text(x + 24, yy + 386, "conjunto. Fracoes podem ser negativas (ruido).",
           size=18, fill=MUTED)
    return h


# ---------------------------------------------------------------- 15
def d_tests(d, x, y, w):
    h = 400
    yy = _frame(d, x, y, w, h, "Tres testes, tres perguntas diferentes")
    cols = [("PERMANOVA", "Os centroides\n dos grupos diferem?", BLUE),
            ("ANOSIM", "Os ranks dentro\n do grupo sao menores?", GREEN),
            ("Mantel", "Duas matrizes de\n distancia se correlacionam?",
             PURPLE)]
    cw = (w - 48) / 3
    for i, (t, q, col) in enumerate(cols):
        px = x + 24 + i * cw
        d.rect(px + 8, yy + 10, cw - 16, 200, fill="#F7F7F7", stroke=col,
               sw=2, r=8)
        d.text(px + cw / 2, yy + 48, t, size=20, weight="bold", fill=col,
               anchor="middle")
        for j, ln in enumerate(q.split("\n")):
            d.text(px + cw / 2, yy + 92 + j * 28, ln.strip(), size=18,
                   anchor="middle")
        d.text(px + cw / 2, yy + 180, "permutacao", size=16, fill=MUTED,
               anchor="middle")
    yy += 230
    d.text(x + 24, yy + 28, "Todos usam permutacao: nenhum supoe normalidade",
           size=19)
    d.text(x + 24, yy + 58, "multivariada. Relate o numero de permutacoes e o",
           size=19)
    d.text(x + 24, yy + 88, "erro de Monte Carlo do p-valor.", size=19)
    return h


# ---------------------------------------------------------------- 16
def d_bootstrap_contexts(d, x, y, w):
    h = 380
    yy = _frame(d, x, y, w, h,
                "EO_bootstrap(): cinco contextos, cinco unidades de reamostragem")
    ctx = [
        ("Sitios", "re-amostra linhas", "incerteza dos escores", BLUE),
        ("Especies", "re-amostra colunas", "incerteza das contribuicoes", GREEN),
        ("Blocos / estratos", "dentro do estrato", "sem misturar ambientes", ORANGE),
        ("Residuos", "residuos do modelo restrito", "incerteza sob o modelo", PURPLE),
        ("Nulo de permutacao", "parametrico sob H0", "calibracao do teste", VERM),
    ]
    bw = 196
    gap = 16
    xx = x + (w - (5 * bw + 4 * gap)) / 2
    for label, unit, measures, col in ctx:
        d.rect(xx, yy + 10, bw, 190, fill="#F7F7F7", stroke=col, sw=2, r=8)
        d.rect(xx, yy + 10, bw, 44, fill=col, r=8)
        d.text(xx + bw / 2, yy + 40, label, size=16, weight="bold",
               fill="#FFFFFF", anchor="middle")
        ly = yy + 92
        for ln in wrap(unit, 15, bw - 16):
            d.text(xx + bw / 2, ly, ln, size=15, anchor="middle")
            ly += 22
        d.text(xx + bw / 2, ly + 6, "---", size=15, anchor="middle",
               fill=MUTED)
        ly += 34
        for ln in wrap(measures, 15, bw - 16):
            d.text(xx + bw / 2, ly, ln, size=15, anchor="middle")
            ly += 22
        xx += bw + gap
    yy += 220
    d.text(x + 24, yy + 30, "Cada contexto mede uma coisa e NAO mede as outras:",
           size=19, weight="bold")
    d.text(x + 24, yy + 62, "declare o contexto usado e por que ele foi escolhido.",
           size=19)
    d.text(x + 24, yy + 94, "O relatorio registra B.used, B.failed e a semente.",
           size=19, fill=MUTED)
    return h


# ---------------------------------------------------------------- 17
def d_procrustes(d, x, y, w):
    h = 380
    yy = _frame(d, x, y, w, h,
                "Estabilidade: Procrustes entre replicas e a referencia")
    # duas configuracoes
    for k, (ox, lab, col) in enumerate([(x + 120, "Referencia", BLUE),
                                        (x + 620, "Replica bootstrap", GREEN)]):
        oy = yy + 130
        d.text(ox + 130, yy + 20, lab, size=18, weight="bold", fill=col,
               anchor="middle")
        d.line(ox, oy + 60, ox + 260, oy + 60, stroke=RULE, sw=1.5)
        d.line(ox, oy - 60, ox, oy + 60, stroke=RULE, sw=1.5)
        for (px, py) in [(40, -30), (90, 10), (150, -40), (200, 20),
                         (120, 40)]:
            d.circle(ox + px, oy + py, 10, col)
    d.arrow(x + 400, yy + 130, x + 580, yy + 130, stroke=PURPLE, sw=2.5)
    d.text(x + 490, yy + 100, "rotacao +", size=16, fill=PURPLE,
           anchor="middle", weight="bold")
    d.text(x + 490, yy + 122, "escala", size=16, fill=PURPLE,
           anchor="middle", weight="bold")
    yy += 210
    d.text(x + 24, yy + 30, "Depois do alinhamento, a distancia de Procrustes mede",
           size=19)
    d.text(x + 24, yy + 62, "o quanto a replica se afastou da referencia. Eixos",
           size=19)
    d.text(x + 24, yy + 94, "instaveis sao sinalizados, nao escondidos.",
           size=19, weight="bold")
    return h


# ---------------------------------------------------------------- 18
def d_ellipses(d, x, y, w):
    h = 440
    yy = _frame(d, x, y, w, h, "Elipses de confianca bootstrap sobre os escores")
    ox, oy = x + 200, yy + 170
    d.line(ox - 80, oy, ox + 600, oy, stroke=INK, sw=1.5)
    d.line(ox, oy + 130, ox, oy - 130, stroke=INK, sw=1.5)
    d.text(ox + 600, oy + 28, "Eixo 1", size=17, anchor="end", fill=MUTED)
    # elipses como circulos achatados (aproximacao por elipse SVG via path)
    import math
    for (cx, cy, rx, ry, col) in [(150, -50, 110, 70, BLUE),
                                  (400, 30, 130, 80, VERM)]:
        pts = []
        for i in range(41):
            a = 2 * math.pi * i / 40
            pts.append((ox + cx + rx * math.cos(a),
                        oy + cy + ry * math.sin(a)))
        d.polyline(pts, stroke=col, sw=2.5)
        for (dx, dy) in [(-30, -15), (10, 20), (25, -25), (-5, 30), (30, 10),
                         (-45, 25)]:
            d.circle(ox + cx + dx, oy + cy + dy, 9, col)
    d.text(x + 24, yy + 320, "A elipse vem da covariancia dos escores alinhados",
           size=18)
    d.text(x + 24, yy + 348, "entre as replicas (qchisq do nivel, 2 gl). Elipse",
           size=18)
    d.text(x + 24, yy + 376, "grande = escore incerto: honestidade, nao defeito.",
           size=18, weight="bold")
    return h


# ---------------------------------------------------------------- 19
def d_eoplot(d, x, y, w):
    h = 450
    yy = _frame(d, x, y, w, h, "EO_plot(): uma figura, tres camadas")
    ox, oy = x + 200, yy + 180
    d.line(ox - 80, oy, ox + 600, oy, stroke=INK, sw=1.5)
    d.line(ox, oy + 140, ox, oy - 140, stroke=INK, sw=1.5)
    for (px, py, col) in [(120, -40, BLUE), (200, -90, BLUE),
                          (260, -30, GREEN), (330, -120, VERM),
                          (420, -70, VERM), (480, -140, PURPLE),
                          (300, -60, GREEN), (170, -130, BLUE)]:
        d.circle(ox + px, oy + py, 11, col)
    d.arrow(ox, oy, ox + 380, oy - 110, stroke=VERM, sw=3)
    d.text(ox + 395, oy - 115, "A1 (vetor ambiental)", size=17, weight="bold",
           fill=VERM)
    d.text(ox + 260, oy - 150, "sp. A", size=17, weight="bold")
    d.text(ox + 480, oy + 40, "sp. B", size=17, weight="bold")
    d.text(x + 24, yy + 340, "1) Sitios com cor/forma por grupo  2) Especies",
           size=18)
    d.text(x + 24, yy + 368, "seletivas (max. 10)  3) Vetores ambientais com",
           size=18)
    d.text(x + 24, yy + 396, "escala documentada. Paleta Okabe-Ito.",
           size=18, weight="bold")
    return h


# ---------------------------------------------------------------- 20 (QUANT)
def d_validation_quant(d, x, y, w):
    h = 480
    yy = _frame(d, x, y, w, h, "Validacao: cobertura bootstrap e acerto da CAP")
    # cobertura
    d.text(x + 40, yy + 24, "Cobertura dos ICs bootstrap (nivel nominal 0,95)",
           size=19, weight="bold", fill=BLUE)
    base = yy + 230
    vmax = 1.05
    bs_y = base - 150 * 0.95 / vmax
    d.line(x + 60, bs_y, x + w - 60, bs_y, stroke=VERM, sw=2.5,
           dash="10 6")
    d.text(x + 60, bs_y - 12, "nominal 0,95", size=18, weight="bold",
           fill=VERM, anchor="start")
    for i, (label, v) in enumerate([("PCoA", 1.000), ("RDA", 1.000)]):
        bx = x + 200 + i * 320
        _bar(d, bx, base, 150, v, vmax, BLUE, label, "1,000", hmax=150)
    d.text(x + 60, base + 56, "100 de 100 intervalos cobriram o valor simulado,",
           size=18)
    d.text(x + 60, base + 84, "em PCoA e em RDA: cobertura conservadora, acima",
           size=18)
    d.text(x + 60, base + 112, "do nominal. So o IC percentil foi simulado.",
           size=18, fill=MUTED)
    # CAP
    yy2 = yy + 360
    d.rect(x + 40, yy2, w - 80, 84, fill="#EAF3FA", stroke=BLUE, sw=1.5,
           r=8)
    d.text(x + 60, yy2 + 34, "CAP dune: m = 9 eixos PCoA retidos; acerto",
           size=19, weight="bold", fill=BLUE)
    d.text(x + 60, yy2 + 66, "leave-one-out = 80%.", size=19, weight="bold",
           fill=BLUE)
    return h


# ---------------------------------------------------------------- 21
def d_3d_justified(d, x, y, w):
    h = 460
    yy = _frame(d, x, y, w, h, "3D so quando o terceiro eixo carrega informacao")
    # cubo isometrico esquematico
    ox, oy = x + 220, yy + 180
    d.line(ox, oy, ox + 200, oy - 40, stroke=INK, sw=2)
    d.line(ox, oy, ox + 200, oy + 90, stroke=INK, sw=2)
    d.line(ox, oy, ox, oy - 150, stroke=INK, sw=2)
    d.text(ox + 210, oy - 45, "Eixo 1", size=17, weight="bold")
    d.text(ox + 210, oy + 95, "Eixo 2", size=17, weight="bold")
    d.text(ox - 16, oy - 80, "Eixo 3", size=17, weight="bold", anchor="end")
    for (px, py) in [(60, -40), (120, 10), (90, -90), (150, -60),
                     (40, 30), (170, 20)]:
        d.circle(ox + px, oy + py, 10, BLUE)
    # losango de decisao
    cx, cy = x + 800, yy + 110
    d.polyline([(cx, cy - 70), (cx + 130, cy), (cx, cy + 70), (cx - 130, cy),
                (cx, cy - 70)], stroke=PURPLE, sw=2.5)
    d.text(cx, cy - 8, "Eixo 3", size=18, weight="bold", fill=PURPLE,
           anchor="middle")
    d.text(cx, cy + 20, "relevante?", size=18, weight="bold", fill=PURPLE,
           anchor="middle")
    d.text(cx + 150, cy - 40, "sim -> 3D", size=18, weight="bold",
           fill=GREEN)
    d.text(cx + 150, cy + 40, "nao -> 2D", size=18, weight="bold", fill=VERM)
    d.text(x + 24, yy + 300, "Criterio registrado em codigo e no manual: metodos de",
           size=18)
    d.text(x + 24, yy + 328, "autovalores usam inercia do eixo 3 e broken-stick;",
           size=18)
    d.text(x + 24, yy + 356, "NMDS usa o stress em k = 3 contra k = 2. Sem",
           size=18)
    d.text(x + 24, yy + 384, "justificativa, EO_plot_3d() recusa com erro claro.",
           size=18, weight="bold")
    return h


# ---------------------------------------------------------------- 22
def d_contrib_cos2(d, x, y, w):
    h = 370
    yy = _frame(d, x, y, w, h,
                "Contribuicao (ctr) e qualidade de representacao (cos2)")
    # barras horizontais esquematicas
    d.text(x + 40, yy + 24, "Contribuicao ao eixo 1 (esquematico)", size=18,
           weight="bold", fill=BLUE)
    for i, (sp, frac, col) in enumerate([("sp. A", 0.42, BLUE),
                                         ("sp. B", 0.28, GREEN),
                                         ("sp. C", 0.17, ORANGE),
                                         ("sp. D", 0.08, PURPLE)]):
        by = yy + 60 + i * 44
        d.text(x + 40, by + 20, sp, size=18, weight="bold")
        d.rect(x + 140, by, 700 * frac, 28, fill=col, r=4)
        d.text(x + 150 + 700 * frac, by + 20, "ctr", size=16, fill=MUTED)
    yy += 240
    d.rect(x + 24, yy, w - 48, 84, fill="#F7F7F7", stroke=RULE, sw=1.5, r=8)
    d.text(x + 44, yy + 34, "cos2 alto = especie bem representada no eixo;",
           size=18, weight="bold")
    d.text(x + 44, yy + 64, "cos2 baixo = a especie vive noutro eixo. Leia os dois.",
           size=18)
    return h


# ---------------------------------------------------------------- 23
def d_forward_sel(d, x, y, w):
    h = 340
    yy = _frame(d, x, y, w, h,
                "Selecao progressiva: entrar so com duplo criterio")
    steps = [("Nulo", "so o intercepto", RULE),
             ("+ variavel", "maior ganho", BLUE),
             ("Duplo criterio", "p e R2aj", PURPLE),
             ("Parar", "sem ganho", GREEN)]
    bw, gap = 230, 28
    xx = x + (w - (4 * bw + 3 * gap)) / 2
    for i, (label, sub, col) in enumerate(steps):
        _box(d, xx, yy + 10, bw, 84, label, col, sub=sub)
        if i < len(steps) - 1:
            d.arrow(xx + bw + 4, yy + 52, xx + bw + gap - 4, yy + 52)
        xx += bw + gap
    yy += 120
    d.text(x + 40, yy + 30, "O duplo criterio de Blanchet et al. (2008) para a",
           size=19)
    d.text(x + 40, yy + 62, "selecao quando o ganho deixa de ser significativo",
           size=19)
    d.text(x + 40, yy + 94, "OU quando o R2 ajustado para de crescer: sem isso,",
           size=19)
    d.text(x + 40, yy + 126, "o R2 ajustado infla com variaveis espurias.",
           size=19, weight="bold")
    return h


# ---------------------------------------------------------------- 24
def d_checklist(d, x, y, w):
    h = 360
    yy = _frame(d, x, y, w, h, "Checklist de relato de uma ordenacao")
    items = [
        "Metodo e distancia (ou transformacao) declarados",
        "Correcao de autovalores negativos, se aplicada",
        "Autovalores, % de inercia e broken-stick na tabela",
        "Contexto do bootstrap e B, semente e falhas",
        "Testes com permutacoes e erro de Monte Carlo",
        "Figura com alt text e tabela textual (EO_table)",
    ]
    for i, it in enumerate(items):
        by = yy + 10 + i * 46
        d.rect(x + 40, by, 30, 30, fill="#FFFFFF", stroke=GREEN, sw=2.5, r=6)
        d.text(x + 55, by + 23, "X", size=20, weight="bold", fill=GREEN,
               anchor="middle")
        d.text(x + 90, by + 23, it, size=19)
    return h
