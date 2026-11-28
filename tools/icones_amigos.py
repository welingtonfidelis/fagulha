"""Os ícones que flutuam em cima de cada amigo ainda não achado (2026-11-28, doc §170): a dica do que fazer, sem
texto (quem joga tem 4 anos). Um selo redondo creme com borda escura e o desenho no meio.

Uso (da pasta do projeto):  /usr/bin/python3 tools/icones_amigos.py
Saída: assets/vale/amigos/icones/<nome>.png (256 x 256, fundo transparente):
  chama    esquentar a fornalha (o foguista)        caixote  quebrar os caixotes (o marujo)
  floco    quebrar o gelo (o jardineiro)            sino     tocar os sinos (o sanfoneiro)
  pata     pegar o cachorro (o pega-pega)
"""
import math
import os
from PIL import Image, ImageDraw

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SAIDA = os.path.join(RAIZ, "assets", "vale", "amigos", "icones")
K = 4
S = 256 * K
CREME = (250, 244, 228, 255)
TINTA = (58, 42, 32, 255)


def selo():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = 10 * K
    d.ellipse((m, m, S - m, S - m), fill=TINTA)
    m2 = 22 * K
    d.ellipse((m2, m2, S - m2, S - m2), fill=CREME)
    return img, d


def _bezier(a, b, ctrl, n=24):
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * ctrl[0] + t ** 2 * b[0],
             (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * ctrl[1] + t ** 2 * b[1]) for t in (k / n for k in range(n + 1))]


def _gota_de_fogo(c, cy, r, alto):
    """Uma chama: a barriga redonda embaixo e a ponta torta em cima."""
    pts = [(c + math.cos(a) * r, cy + math.sin(a) * r) for a in (math.radians(d) for d in range(180, -1, -6))]
    pts = list(reversed(pts))  # da direita, por baixo, até a esquerda
    pts = [(c + math.cos(math.radians(d)) * r, cy + math.sin(math.radians(d)) * r) for d in range(0, 181, 6)]
    ponta = (c + r * 0.25, cy - alto)
    esq = _bezier((c - r, cy), ponta, (c - r * 1.05, cy - alto * 0.55))
    dir_ = _bezier(ponta, (c + r, cy), (c + r * 0.55, cy - alto * 0.35))
    return pts + esq + dir_


def chama(d, c):
    d.polygon(_gota_de_fogo(c, c + 0.1 * S, 0.19 * S, 0.47 * S), fill=(235, 90, 40, 255), outline=TINTA, width=6 * K)
    d.polygon(_gota_de_fogo(c, c + 0.15 * S, 0.1 * S, 0.24 * S), fill=(255, 205, 70, 255))


def caixote(d, c):
    a = 0.27 * S
    d.rectangle((c - a, c - a, c + a, c + a), fill=(196, 140, 78, 255), outline=TINTA, width=7 * K)
    for y in (c - a * 0.33, c + a * 0.33):
        d.line((c - a, y, c + a, y), fill=TINTA, width=5 * K)
    d.line((c - a, c - a, c + a, c + a), fill=TINTA, width=5 * K)


def floco(d, c):
    r = 0.3 * S
    w = 9 * K
    cor = (70, 150, 220, 255)
    for k in range(3):
        a = math.radians(90 + k * 60)
        dx, dy = math.cos(a) * r, math.sin(a) * r
        d.line((c - dx, c - dy, c + dx, c + dy), fill=cor, width=w)
    for k in range(6):
        a = math.radians(90 + k * 60)
        px, py = c + math.cos(a) * r * 0.62, c + math.sin(a) * r * 0.62
        for t in (-1, 1):
            b = a + t * math.radians(45)
            q = r * 0.3
            d.line((px, py, px + math.cos(b) * q, py + math.sin(b) * q), fill=cor, width=w - 2 * K)
        ex, ey = c + math.cos(a) * r, c + math.sin(a) * r
        d.ellipse((ex - w * 0.6, ey - w * 0.6, ex + w * 0.6, ey + w * 0.6), fill=cor)


def sino(d, c):
    cor = (240, 190, 50, 255)
    pts = []
    for k in range(41):
        t = k / 40
        y = c - 0.24 * S + t * 0.44 * S
        r = 0.1 * S + (t ** 1.8) * 0.17 * S
        pts.append((c + r, y))
    pts += [(2 * c - x, y) for x, y in reversed(pts)]
    d.polygon(pts, fill=cor, outline=TINTA, width=6 * K)
    d.rectangle((c - 0.28 * S, c + 0.19 * S, c + 0.28 * S, c + 0.235 * S), fill=cor, outline=TINTA, width=5 * K)
    d.ellipse((c - 0.05 * S, c + 0.21 * S, c + 0.05 * S, c + 0.31 * S), fill=TINTA)
    d.ellipse((c - 0.04 * S, c - 0.31 * S, c + 0.04 * S, c - 0.23 * S), outline=TINTA, width=5 * K)
    for s in (-1, 1):  # as ondinhas do som, dos dois lados
        for k, r in enumerate((0.07, 0.12)):
            cx, cy = c + s * 0.22 * S, c - 0.02 * S
            ini, fim = (-45, 45) if s > 0 else (135, 225)
            d.arc((cx - r * S, cy - r * S, cx + r * S, cy + r * S), ini, fim, fill=TINTA, width=5 * K)


def pata(d, c):
    cor = (90, 120, 220, 255)
    d.ellipse((c - 0.15 * S, c - 0.02 * S, c + 0.15 * S, c + 0.24 * S), fill=cor, outline=TINTA, width=5 * K)
    for dx, dy in ((-0.21, -0.09), (-0.08, -0.22), (0.08, -0.22), (0.21, -0.09)):
        x, y = c + dx * S, c + dy * S
        d.ellipse((x - 0.065 * S, y - 0.075 * S, x + 0.065 * S, y + 0.075 * S), fill=cor, outline=TINTA, width=5 * K)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for nome, f in (("chama", chama), ("caixote", caixote), ("floco", floco), ("sino", sino), ("pata", pata)):
        img, d = selo()
        f(d, S / 2)
        img.resize((256, 256), Image.LANCZOS).save(os.path.join(SAIDA, nome + ".png"), optimize=True)
    print("ícones em", SAIDA)


main()
