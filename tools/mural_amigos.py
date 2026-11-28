"""O mural dos amigos da base (2026-11-28): o quadro de cortiça e as polaroides, em peças para o jogo.

Uso (da pasta do projeto):  /usr/bin/python3 tools/mural_amigos.py
Lê os retratos de tools/arte/retratos_amigos/ (feitos com tools/rascunho_amigos.gd --retratos, fundo transparente)
e grava em assets/vale/amigos/mural/:
  quadro.jpg              a cortiça com o título e a fita das 10 bolinhas vazias
  <amigo>_sim.png         a polaroide de quem já mora na base: o retrato e um coração (girada, com tachinha e sombra)
  <amigo>_nao.png         a de quem falta: a sombra com um "?" e o desenho do lugar onde ele está
  ponto_<k>.png           a bolinha cheia de cada um (na cor dele)
  mural.json              onde fica cada peça no quadro (em pixels do quadro.jpg)
O MuralAmigos monta o quadro na parede e troca a polaroide de cada um quando ele chega.
"""
import json
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
P = os.path.join(RAIZ, "tools", "arte", "retratos_amigos") + "/"
SAIDA = os.path.join(RAIZ, "assets", "vale", "amigos", "mural") + "/"
K = 2  # desenha em dobro e reduz no fim
W, H = 2048 * K, 1242 * K
random.seed(7)

TINTA = (58, 42, 32)
PAPEL = (247, 243, 233)
SOMBRA = (52, 40, 34)

# nome, cor do fundo da foto, cor da tachinha, ícone do lugar (para quem falta)
AMIGOS = [
    ("antigo", (196, 214, 226), (220, 70, 60), "estrela"),
    ("mergulhador", (176, 222, 226), (250, 196, 40), "gota"),
    ("pequenos", (200, 228, 196), (90, 170, 230), "casinha"),
    ("raposa", (214, 226, 180), (240, 130, 40), "pata"),
    ("ave", (190, 216, 240), (120, 200, 90), "pena"),
    ("cachorro", (240, 214, 186), (90, 120, 220), "osso"),
    ("foguista", (206, 206, 204), (200, 60, 50), "trem"),
    ("marujo", (206, 206, 204), (40, 70, 160), "navio"),
    ("jardineiro", (206, 206, 204), (110, 170, 60), "floco"),
    ("sanfoneiro", (206, 206, 204), (150, 80, 190), "nota"),
]
COR_PONTO = [(150, 160, 170), (240, 200, 40), (110, 190, 120), (230, 120, 40), (120, 80, 50),
             (200, 140, 60), (170, 50, 35), (40, 60, 130), (80, 120, 50), (110, 60, 150)]
FONTE = "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf"


def cortica():
    img = Image.new("RGB", (W, H), (190, 142, 92))
    d = ImageDraw.Draw(img)
    for _ in range(26000):
        x, y = random.randrange(W), random.randrange(H)
        r = random.choice((2, 3, 3, 4, 5, 6)) * K // 2 + 1
        t = random.randint(-34, 26)
        c = (190 + t, 142 + t * 0.85, 92 + t * 0.6)
        d.ellipse((x - r, y - r, x + r, y + r), fill=tuple(int(v) for v in c))
    img = img.filter(ImageFilter.GaussianBlur(1.2 * K))
    # cantos um pouco mais escuros
    vin = Image.new("L", (W, H), 0)
    dv = ImageDraw.Draw(vin)
    dv.rectangle((0, 0, W, H), fill=70)
    dv.rounded_rectangle((60 * K, 60 * K, W - 60 * K, H - 60 * K), radius=200 * K, fill=0)
    vin = vin.filter(ImageFilter.GaussianBlur(120 * K))
    img = Image.composite(Image.new("RGB", (W, H), (110, 72, 42)), img, vin)
    return img


def recorte(nome):
    im = Image.open(P + "%s.png" % nome).convert("RGBA")
    return im


def icone(d, tipo, cx, cy, s):
    """Desenho simples do lugar, em tinta, de tamanho s (altura)."""
    w = max(2, int(s * 0.07))
    if tipo == "trem":
        x0, y0 = cx - s * 0.62, cy - s * 0.1
        d.rounded_rectangle((x0, y0, x0 + s * 0.8, y0 + s * 0.42), radius=s * 0.06, fill=TINTA)  # caldeira
        d.rectangle((x0 + s * 0.8, y0 - s * 0.3, x0 + s * 1.2, y0 + s * 0.42), fill=TINTA)  # cabine
        d.rectangle((x0 + s * 0.74, y0 - s * 0.38, x0 + s * 1.26, y0 - s * 0.3), fill=TINTA)  # teto
        d.rectangle((x0 + s * 0.12, y0 - s * 0.34, x0 + s * 0.28, y0), fill=TINTA)  # chaminé
        for k, (dx, dy, r) in enumerate(((0.16, -0.5, 0.09), (0.0, -0.66, 0.12), (-0.2, -0.78, 0.15))):
            d.ellipse((x0 + s * (0.2 + dx) - s * r, y0 + s * dy - s * r, x0 + s * (0.2 + dx) + s * r, y0 + s * dy + s * r),
                      outline=TINTA, width=w)
        for dx in (0.18, 0.5, 1.0):
            r = s * 0.14
            d.ellipse((x0 + s * dx - r, y0 + s * 0.48 - r, x0 + s * dx + r, y0 + s * 0.48 + r), fill=PAPEL, outline=TINTA, width=w)
        d.polygon([(x0, y0 + s * 0.42), (x0 - s * 0.16, y0 + s * 0.56), (x0, y0 + s * 0.56)], fill=TINTA)
    elif tipo == "navio":
        d.polygon([(cx - s * 0.7, cy + s * 0.12), (cx + s * 0.7, cy + s * 0.12), (cx + s * 0.48, cy + s * 0.46),
                   (cx - s * 0.5, cy + s * 0.46)], fill=TINTA)
        d.line((cx, cy + s * 0.12, cx, cy - s * 0.62), fill=TINTA, width=w)
        d.polygon([(cx + s * 0.05, cy - s * 0.55), (cx + s * 0.5, cy + s * 0.04), (cx + s * 0.05, cy + s * 0.04)], fill=TINTA)
        d.polygon([(cx - s * 0.05, cy - s * 0.42), (cx - s * 0.4, cy + s * 0.04), (cx - s * 0.05, cy + s * 0.04)], fill=TINTA)
        d.polygon([(cx, cy - s * 0.62), (cx - s * 0.22, cy - s * 0.55), (cx, cy - s * 0.48)], fill=TINTA)
        for k in range(3):  # ondas
            xx = cx - s * 0.75 + k * s * 0.5
            d.arc((xx, cy + s * 0.46, xx + s * 0.5, cy + s * 0.66), 180, 360, fill=TINTA, width=w)
    elif tipo == "floco":
        r = s * 0.56
        for k in range(3):
            a = math.radians(90 + k * 60)
            dx, dy = math.cos(a) * r, math.sin(a) * r
            d.line((cx - dx, cy - dy, cx + dx, cy + dy), fill=TINTA, width=w + 1)
        for k in range(6):
            a = math.radians(90 + k * 60)
            for f in (0.55, 0.8):
                px, py = cx + math.cos(a) * r * f, cy + math.sin(a) * r * f
                for t in (-1, 1):
                    b = a + t * math.radians(45)
                    q = r * (0.28 if f < 0.7 else 0.18)
                    d.line((px, py, px + math.cos(b) * q, py + math.sin(b) * q), fill=TINTA, width=w)
    elif tipo == "nota":
        for dx in (-0.32, 0.3):
            ex, ey = cx + s * dx, cy + s * 0.36
            d.ellipse((ex - s * 0.2, ey - s * 0.14, ex + s * 0.2, ey + s * 0.14), fill=TINTA)
            d.line((ex + s * 0.17, ey, ex + s * 0.17, cy - s * 0.5), fill=TINTA, width=w + 1)
        d.polygon([(cx - s * 0.15 - w / 2, cy - s * 0.5), (cx + s * 0.47 + w / 2, cy - s * 0.58),
                   (cx + s * 0.47 + w / 2, cy - s * 0.42), (cx - s * 0.15 - w / 2, cy - s * 0.34)], fill=TINTA)


def coracao(d, cx, cy, s, cor):
    r = s * 0.27
    d.ellipse((cx - s * 0.5, cy - s * 0.42, cx - s * 0.5 + 2 * r, cy - s * 0.42 + 2 * r), fill=cor)
    d.ellipse((cx + s * 0.5 - 2 * r, cy - s * 0.42, cx + s * 0.5, cy - s * 0.42 + 2 * r), fill=cor)
    d.polygon([(cx - s * 0.48, cy - s * 0.08), (cx + s * 0.48, cy - s * 0.08), (cx, cy + s * 0.46)], fill=cor)


def polaroide(nome, achado, fundo, icone_lugar):
    pw, foto, faixa, borda = 340 * K, 304 * K, 82 * K, 18 * K
    ph = borda + foto + faixa
    pol = Image.new("RGBA", (pw, ph), PAPEL + (255,))
    d = ImageDraw.Draw(pol)
    fx, fy = borda, borda
    # fundo da foto: um degradê do céu para um chão mais claro
    for y in range(foto):
        t = y / foto
        c = tuple(int(fundo[i] * (1.0 - 0.18 * t) + 255 * 0.08 * t) for i in range(3))
        d.line((fx, fy + y, fx + foto, fy + y), fill=c)
    fig = recorte(nome)
    voa = nome == "ave"
    caixa = foto * (0.84 if not voa else 0.9)
    k = min(caixa / fig.width, caixa / fig.height)
    fig = fig.resize((max(1, int(fig.width * k)), max(1, int(fig.height * k))), Image.LANCZOS)
    gx = fx + (foto - fig.width) // 2
    gy = fy + (foto - fig.height) // 2 if voa else fy + foto - fig.height - int(foto * 0.06)
    if not voa:  # sombrinha no chão
        sh = Image.new("L", (foto, foto), 0)
        ImageDraw.Draw(sh).ellipse((foto / 2 - fig.width * 0.42, foto * 0.9, foto / 2 + fig.width * 0.42, foto * 0.97), fill=90)
        sh = sh.filter(ImageFilter.GaussianBlur(5 * K))
        pol.paste(Image.new("RGB", (foto, foto), (40, 30, 24)), (fx, fy), sh)
    if achado:
        pol.alpha_composite(fig, (gx, gy))
    else:
        mascara = fig.getchannel("A")
        preto = Image.new("RGBA", fig.size, SOMBRA + (255,))
        preto.putalpha(mascara)
        pol.alpha_composite(preto, (gx, gy))
        # um ponto de interrogação branco no peito
        fq = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf", 70 * K)
        d.text((fx + foto / 2, gy + fig.height * 0.47), "?", font=fq, fill=(236, 230, 214), anchor="mm")
    # faixa de baixo: coração para quem já mora na base, o lugar para quem falta
    cy = borda + foto + faixa / 2
    if achado:
        coracao(d, pw / 2, cy, 46 * K, (214, 60, 70))
    else:
        icone_extra(d, icone_lugar, pw / 2, cy, 50 * K)
    d.rectangle((fx, fy, fx + foto - 1, fy + foto - 1), outline=(210, 204, 192), width=K)
    return pol


def tachinha(base, cx, cy, cor):
    d = ImageDraw.Draw(base)
    r = 17 * K
    sh = Image.new("L", base.size, 0)
    ImageDraw.Draw(sh).ellipse((cx - r + 5 * K, cy - r + 7 * K, cx + r + 5 * K, cy + r + 7 * K), fill=120)
    sh = sh.filter(ImageFilter.GaussianBlur(4 * K))
    base.paste((30, 20, 14), (0, 0), sh)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=cor)
    esc = tuple(int(v * 0.72) for v in cor)
    d.ellipse((cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6), fill=esc)
    d.ellipse((cx - r * 0.55, cy - r * 0.7, cx - r * 0.1, cy - r * 0.25), fill=(255, 255, 255))




def icone_extra(d, tipo, cx, cy, s):
    """Os lugares de quem já estava no jogo antes (só aparecem se faltar algum deles)."""
    w = max(2, int(s * 0.07))
    if tipo == "estrela":
        pts = []
        for k in range(10):
            r = s * (0.55 if k % 2 == 0 else 0.24)
            a = math.radians(-90 + k * 36)
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        d.polygon(pts, fill=TINTA)
    elif tipo == "gota":
        d.ellipse((cx - s * 0.32, cy - s * 0.05, cx + s * 0.32, cy + s * 0.55), fill=TINTA)
        d.polygon([(cx - s * 0.3, cy + s * 0.16), (cx, cy - s * 0.55), (cx + s * 0.3, cy + s * 0.16)], fill=TINTA)
    elif tipo == "casinha":
        d.polygon([(cx - s * 0.55, cy), (cx, cy - s * 0.5), (cx + s * 0.55, cy)], fill=TINTA)
        d.rectangle((cx - s * 0.4, cy, cx + s * 0.4, cy + s * 0.5), fill=TINTA)
    elif tipo == "pata":
        d.ellipse((cx - s * 0.3, cy, cx + s * 0.3, cy + s * 0.5), fill=TINTA)
        for dx, dy in ((-0.42, -0.1), (-0.15, -0.36), (0.15, -0.36), (0.42, -0.1)):
            d.ellipse((cx + s * dx - s * 0.13, cy + s * dy - s * 0.15, cx + s * dx + s * 0.13, cy + s * dy + s * 0.15), fill=TINTA)
    elif tipo == "pena":
        d.ellipse((cx - s * 0.22, cy - s * 0.55, cx + s * 0.22, cy + s * 0.35), fill=TINTA)
        d.line((cx, cy - s * 0.5, cx, cy + s * 0.6), fill=PAPEL, width=w)
    elif tipo == "osso":
        d.rectangle((cx - s * 0.4, cy - s * 0.09, cx + s * 0.4, cy + s * 0.09), fill=TINTA)
        for dx in (-0.45, 0.45):
            for dy in (-0.13, 0.13):
                d.ellipse((cx + s * dx - s * 0.14, cy + s * dy - s * 0.14, cx + s * dx + s * 0.14, cy + s * dy + s * 0.14), fill=TINTA)
    else:
        icone(d, tipo, cx, cy, s)


def recortar(img, margem):
    """Corta na caixa do que não é transparente, com uma margem (para a sombra)."""
    x0, y0, x1, y1 = img.getchannel("A").getbbox()
    return img.crop((max(0, x0 - margem), max(0, y0 - margem), min(img.width, x1 + margem), min(img.height, y1 + margem))), (max(0, x0 - margem), max(0, y0 - margem))


def main():
    os.makedirs(SAIDA, exist_ok=True)
    img = cortica().convert("RGBA")
    ft = ImageFont.truetype(FONTE, 70 * K)
    tira = Image.new("RGBA", (560 * K, 112 * K), PAPEL + (255,))
    ImageDraw.Draw(tira).text((280 * K, 58 * K), "AMIGOS", font=ft, fill=TINTA, anchor="mm")
    tira = tira.rotate(-1.5, resample=Image.BICUBIC, expand=True)
    sx, sy = (W - tira.width) // 2, 26 * K
    sombra = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sombra.paste((20, 12, 8, 110), (sx + 8 * K, sy + 10 * K, sx + tira.width + 8 * K, sy + tira.height + 10 * K))
    sombra = sombra.filter(ImageFilter.GaussianBlur(8 * K))
    img.alpha_composite(sombra)
    img.alpha_composite(tira, (sx, sy))
    tachinha(img, sx + 40 * K, sy + 40 * K, (220, 70, 60))
    tachinha(img, sx + tira.width - 40 * K, sy + 40 * K, (60, 120, 200))
    # a fita das bolinhas embaixo (vazias; o jogo põe as cheias por cima)
    by = 1150 * K
    r = 24 * K
    passo = 74 * K
    x0 = W // 2 - passo * 4.5
    fita = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(fita).rounded_rectangle((x0 - 60 * K, by - 46 * K, x0 + passo * 9 + 60 * K, by + 46 * K), radius=46 * K,
                                           fill=PAPEL + (235,))
    img.alpha_composite(fita)
    d = ImageDraw.Draw(img)
    pontos = []
    for k in range(10):
        cx = x0 + passo * k
        d.ellipse((cx - r, by - r, cx + r, by + r), outline=(150, 140, 126), width=4 * K)
        pontos.append({"cx": cx / K, "cy": by / K, "r": r / K})
        bola = Image.new("RGBA", (64 * K, 64 * K), (0, 0, 0, 0))
        ImageDraw.Draw(bola).ellipse((4 * K, 4 * K, 60 * K, 60 * K), fill=COR_PONTO[k], outline=TINTA, width=6 * K)
        bola.resize((64, 64), Image.LANCZOS).save(SAIDA + "ponto_%d.png" % k, optimize=True)
    # as polaroides, 2 fileiras de 5, cada uma nas duas versões, no mesmo ângulo e lugar
    pw, ph = 340 * K, (18 + 304 + 82) * K
    gap = (W - 5 * pw) // 6
    linhas_y = (168 * K, 636 * K)
    pecas = []
    for i, (nome, fundo, cor_tacha, lugar) in enumerate(AMIGOS):
        col, lin = i % 5, i // 5
        ang = random.uniform(-4.5, 4.5)
        x = gap + col * (pw + gap) + pw // 2 + random.randint(-14, 14) * K
        y = linhas_y[lin] + ph // 2 + random.randint(-10, 10) * K
        caixa_comum = None
        for achado in (True, False):
            if achado:
                pol = polaroide(nome, True, fundo, lugar)
            else:
                pol = polaroide(nome, False, fundo, lugar)
            rot = pol.rotate(ang, resample=Image.BICUBIC, expand=True)
            camada = Image.new("RGBA", img.size, (0, 0, 0, 0))
            px, py = x - rot.width // 2, y - rot.height // 2
            sombra = Image.new("RGBA", img.size, (0, 0, 0, 0))
            sombra.paste((20, 12, 8, 120), (px + 9 * K, py + 12 * K), rot.getchannel("A"))
            sombra = sombra.filter(ImageFilter.GaussianBlur(9 * K))
            camada.alpha_composite(sombra)
            camada.alpha_composite(rot, (px, py))
            tachinha(camada, x + int(math.sin(math.radians(ang)) * ph * 0.46), py + 22 * K, cor_tacha)
            if caixa_comum is None:
                bb = camada.getchannel("A").getbbox()
                m = 6 * K
                caixa_comum = (max(0, bb[0] - m), max(0, bb[1] - m), min(W, bb[2] + m), min(H, bb[3] + m))
            peca = camada.crop(caixa_comum)
            peca = peca.resize((peca.width // K, peca.height // K), Image.LANCZOS)
            peca.save(SAIDA + "%s_%s.png" % (nome, "sim" if achado else "nao"), optimize=True)
        c = caixa_comum
        pecas.append({"nome": nome, "x": c[0] / K, "y": c[1] / K, "w": (c[2] - c[0]) / K, "h": (c[3] - c[1]) / K})
    img = img.convert("RGB").resize((W // K, H // K), Image.LANCZOS)
    img.save(SAIDA + "quadro.jpg", quality=90)
    with open(SAIDA + "mural.json", "w") as f:
        json.dump({"tam": [W // K, H // K], "polaroides": pecas, "pontos": pontos}, f, indent=1)
    print("mural:", len(pecas), "polaroides em", SAIDA)


main()
