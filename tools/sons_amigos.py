"""Sons dos amigos novos (2026-11-28), feitos por síntese (só a biblioteca padrão do Python 3).

Uso (da pasta do projeto):  python3 tools/sons_amigos.py
Saída: assets/sons/<nome>.wav (mono, 44,1 kHz, 16 bits, pico em -3 dB):
  latido_1..3        o cachorrinho de lata: "au" curto, de robô pequeno
  coracao            o plim do pega-pega (cada toque no cachorro)
  sino_1..3          os três sinos do vilarejo (dó, mi, sol)
  sanfona_loop       a sanfona do sanfoneiro, uma valsinha de 12 s que fecha em laço
  apito              o apito do Comboio da Neve, quando o foguista acorda
  fornalha           o fogo da fornalha pegando
  gelo_racha_1..3    o bloco do jardineiro rachando
  gelo_quebra        o bloco se partindo
  caixote_1..2       um caixote do porão quebrando
  fogos_sobe         o assobio do foguete subindo
  fogos_1..2         o estouro com os estalinhos
  festa              a musiquinha da foto nova no mural
A música é nossa (feita aqui), nada copiado.
"""

import math
import os
import random
import struct
import wave

SR = 44100
PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
TAU = 2.0 * math.pi


def n(seg):
    return int(round(SR * seg))


def vazio(seg):
    return [0.0] * n(seg)


def somar(dest, src, em=0.0, ganho=1.0):
    i0 = n(em)
    if i0 + len(src) > len(dest):
        dest.extend([0.0] * (i0 + len(src) - len(dest)))
    for i, x in enumerate(src):
        dest[i0 + i] += x * ganho
    return dest


def passa_baixa(sinal, corte):
    rc = 1.0 / (TAU * corte)
    a = (1.0 / SR) / (rc + 1.0 / SR)
    y = 0.0
    out = []
    for x in sinal:
        y += a * (x - y)
        out.append(y)
    return out


def passa_alta(sinal, corte):
    lp = passa_baixa(sinal, corte)
    return [x - y for x, y in zip(sinal, lp)]


def ressoa(sinal, freq, q=8.0):
    """Passa-banda de dois polos (ressonância em `freq`)."""
    w = TAU * freq / SR
    alfa = math.sin(w) / (2 * q)
    b0, b2 = alfa, -alfa
    a0, a1, a2 = 1 + alfa, -2 * math.cos(w), 1 - alfa
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in sinal:
        y = (b0 * x + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return out


def ruido(seg, semente):
    r = random.Random(semente)
    return [r.uniform(-1, 1) for _ in range(n(seg))]


def envelope(sinal, ataque, queda):
    """Ataque linear e queda exponencial (`queda` = tempo até cair a 1/e)."""
    out = []
    for i, x in enumerate(sinal):
        t = i / SR
        e = min(1.0, t / ataque) if ataque > 0 else 1.0
        out.append(x * e * math.exp(-max(0.0, t - ataque) / queda))
    return out


def fade(sinal, ent=0.005, sai=0.02):
    m = len(sinal)
    out = list(sinal)
    for i in range(min(n(ent), m)):
        out[i] *= i / max(1, n(ent))
    for i in range(min(n(sai), m)):
        out[m - 1 - i] *= i / max(1, n(sai))
    return out


def gravar(nome, sinal, pico_db=-3.0):
    pico = max(1e-9, max(abs(x) for x in sinal))
    alvo = 10 ** (pico_db / 20.0)
    k = alvo / pico
    caminho = os.path.join(PASTA, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x * k)) * 32767)) for x in sinal))
    print("%-16s %5.2f s" % (nome, len(sinal) / SR))


# --- o cachorrinho -------------------------------------------------------------

def au(f0, f1, dur, semente):
    """Um "au": voz de lata com o tom caindo, um chiado no começo e a boca (ressonância) abrindo e fechando."""
    m = n(dur)
    fase = 0.0
    r = random.Random(semente)
    s = []
    for i in range(m):
        t = i / m
        f = f0 + (f1 - f0) * (t ** 0.6)
        fase += TAU * f / SR
        onda = (2 * ((fase / TAU) % 1.0) - 1) * 0.6 + math.sin(fase) * 0.4  # serra + seno: lata
        onda += r.uniform(-1, 1) * 0.25 * max(0.0, 1 - t * 4)
        s.append(onda)
    boca = [a * 0.6 + b * 0.8 for a, b in zip(ressoa(s, 1300, 3), ressoa(s, 2600, 4))]
    return fade(envelope(boca, 0.008, dur * 0.45), 0.003, 0.03)


def latidos():
    gravar("latido_1", somar(somar(vazio(0.36), au(920, 520, 0.12, 1)), au(980, 540, 0.12, 2), 0.17))
    gravar("latido_2", au(1050, 560, 0.15, 3) + vazio(0.05))
    gravar("latido_3", somar(somar(somar(vazio(0.5), au(880, 500, 0.1, 4)), au(960, 520, 0.1, 5), 0.14), au(1020, 560, 0.12, 6), 0.28))


def coracao():
    s = vazio(0.7)
    for f, em in ((1046.5, 0.0), (1568.0, 0.09)):
        nota = [math.sin(TAU * f * i / SR) + 0.3 * math.sin(TAU * 2 * f * i / SR) for i in range(n(0.6))]
        somar(s, envelope(nota, 0.004, 0.16), em)
    gravar("coracao", s)


# --- sinos, sanfona e festa ------------------------------------------------------

def sino(f, dur=2.6):
    parciais = ((1.0, 1.0, 1.0), (2.0, 0.6, 0.7), (2.76, 0.45, 0.5), (5.4, 0.25, 0.3), (8.93, 0.12, 0.18))
    s = []
    for i in range(n(dur)):
        t = i / SR
        x = 0.0
        for mult, amp, q in parciais:
            x += amp * math.sin(TAU * f * mult * t) * math.exp(-t / (dur * 0.35 * q))
        s.append(x)
    golpe = envelope(ruido(0.02, int(f)), 0.0005, 0.004)
    return somar(fade(s, 0.001, 0.2), golpe, 0, 0.4)


def sinos():
    for k, f in enumerate((523.25, 659.25, 783.99), 1):
        gravar("sino_%d" % k, sino(f))


NOTAS = {"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "A4": 440.0, "B4": 493.88,
         "C5": 523.25, "D5": 587.33, "E5": 659.25, "F5": 698.46, "G5": 783.99, "A5": 880.0,
         "C3": 130.81, "E3": 164.81, "F3": 174.61, "G3": 196.0, "A3": 220.0, "B3": 246.94, "D3": 146.83}


def palheta(f, dur, vol=1.0):
    """Voz de sanfona: duas palhetas quase iguais (o batimento dá o tremido) com um pouco de pulso estreito."""
    m = n(dur)
    out = []
    f2 = f * 1.006
    for i in range(m):
        t = i / SR
        a = (t * f) % 1.0
        b = (t * f2) % 1.0
        x = (1.0 if a < 0.32 else -0.45) * 0.5 + (2 * b - 1) * 0.5
        out.append(x * vol)
    out = passa_baixa(passa_baixa(out, 2600), 3400)
    ataque = min(0.03, dur * 0.2)
    return [x * min(1.0, (i / SR) / ataque) * min(1.0, (m - i) / max(1, n(0.04))) for i, x in enumerate(out)]


def sanfona():
    # valsinha em dó, 3/4 a 120 por minuto (meio segundo por tempo), oito compassos de 1,5 s
    tempo = 0.5
    melodia = [  # (nota, tempos)
        ("E5", 1), ("G5", 1), ("E5", 1), ("D5", 2), ("C5", 1), ("D5", 1), ("E5", 1), ("F5", 1), ("E5", 3),
        ("D5", 1), ("F5", 1), ("D5", 1), ("C5", 2), ("B4", 1), ("C5", 1), ("D5", 1), ("E5", 1), ("C5", 3),
    ]
    baixos = [("C3", "E4", "G4"), ("C3", "E4", "G4"), ("G3", "B4", "D5"), ("C3", "E4", "G4"),
              ("G3", "B4", "D5"), ("F3", "A4", "C5"), ("G3", "B4", "D5"), ("C3", "E4", "G4")]
    total = tempo * 3 * len(baixos)
    s = vazio(total + 0.6)
    t = 0.0
    for nome, tempos in melodia:
        somar(s, palheta(NOTAS[nome], tempos * tempo * 0.95, 0.55), t)
        t += tempos * tempo
    for k, (b, c1, c2) in enumerate(baixos):
        t0 = k * 3 * tempo
        somar(s, palheta(NOTAS[b], tempo * 0.8, 0.5), t0)  # o "pum" do baixo no primeiro tempo
        for tt in (1, 2):  # o "pá pá" do acorde
            for c in (c1, c2):
                somar(s, palheta(NOTAS[c] * 0.5, tempo * 0.45, 0.22), t0 + tt * tempo)
    # o laço: o que passou do fim volta somado ao começo
    m = n(total)
    for i in range(len(s) - m):
        s[i] += s[m + i]
    gravar("sanfona_loop", s[:m], -4.0)


def festa():
    s = vazio(1.6)
    for k, (nome, em) in enumerate((("C5", 0.0), ("E5", 0.1), ("G5", 0.2), ("C5", 0.32))):
        f = NOTAS[nome] * (2.0 if k == 3 else 1.0)
        somar(s, sino(f, 1.2), em, 0.8 if k < 3 else 1.0)
    gravar("festa", s)


# --- o trem, o gelo, os caixotes e os fogos -----------------------------------------

def apito():
    dur = 1.6
    s = []
    for i in range(n(dur)):
        t = i / SR
        e = min(1.0, t / 0.08) * min(1.0, (dur - t) / 0.3)
        x = sum(math.sin(TAU * f * t * (1 + 0.004 * math.sin(TAU * 5 * t))) for f in (440.0, 554.4, 659.3)) / 3
        s.append(x * e)
    sopro = [x * 0.3 for x in passa_alta(ruido(dur, 9), 1500)]
    gravar("apito", [a + b * min(1.0, i / n(0.1)) * min(1.0, (len(s) - i) / n(0.3)) for i, (a, b) in enumerate(zip(s, sopro))])


def fornalha():
    dur = 2.4
    r = ruido(dur, 11)
    out = []
    y = 0.0
    for i, x in enumerate(r):
        t = i / SR
        c = 200 + 2200 * min(1.0, t / 0.7) * math.exp(-max(0, t - 0.7) / 1.2)
        rc = 1.0 / (TAU * c)
        a = (1.0 / SR) / (rc + 1.0 / SR)
        y += a * (x - y)
        out.append(y * min(1.0, t / 0.25) * min(1.0, (dur - t) / 0.8))
    ronco = [math.sin(TAU * 55 * i / SR) * 0.3 * min(1.0, i / n(0.4)) * min(1.0, (n(dur) - i) / n(0.8)) for i in range(n(dur))]
    gravar("fornalha", [a + b for a, b in zip(out, ronco)])


def gelo(semente, forte=False):
    dur = 0.9 if forte else 0.45
    s = vazio(dur)
    r = random.Random(semente)
    estalos = 9 if forte else 4
    for k in range(estalos):
        em = (r.uniform(0, 0.35) if forte else r.uniform(0, 0.12))
        clique = envelope(ruido(0.05, semente * 10 + k), 0.0003, 0.006)
        somar(s, passa_alta(clique, 1800), em, r.uniform(0.5, 1.0))
        tine = [math.sin(TAU * r.uniform(2500, 5200) * i / SR) for i in range(n(0.3))]
        somar(s, envelope(tine, 0.001, 0.05 if not forte else 0.09), em, 0.25)
    if forte:
        somar(s, envelope(passa_baixa(ruido(0.6, semente), 900), 0.002, 0.12), 0, 0.8)
    return s


def gelos():
    for k in (1, 2, 3):
        gravar("gelo_racha_%d" % k, gelo(20 + k))
    gravar("gelo_quebra", gelo(31, True))


def caixote(semente):
    s = vazio(0.7)
    somar(s, envelope(passa_baixa(ruido(0.5, semente), 1400), 0.001, 0.07))
    pum = [math.sin(TAU * 110 * i / SR * (1 - 0.3 * i / n(0.3))) for i in range(n(0.3))]
    somar(s, envelope(pum, 0.001, 0.06), 0, 0.9)
    r = random.Random(semente)
    for k in range(5):
        somar(s, envelope(ressoa(ruido(0.12, semente + k), r.uniform(400, 900), 6), 0.001, 0.03), r.uniform(0.02, 0.2), 0.6)
    gravar("caixote_%d" % (semente - 40), s)


def fogos():
    dur = 1.0
    s = []
    fase = 0.0
    for i in range(n(dur)):
        t = i / SR
        f = 900 + 1700 * t / dur
        fase += TAU * f / SR
        s.append(math.sin(fase) * 0.5 * min(1.0, t / 0.05) * min(1.0, (dur - t) / 0.1))
    chiado = passa_alta(ruido(dur, 51), 3000)
    gravar("fogos_sobe", [a + b * 0.15 for a, b in zip(s, chiado)])
    for k in (1, 2):
        e = vazio(2.4)
        somar(e, envelope(passa_baixa(passa_baixa(ruido(1.5, 60 + k), 380), 600), 0.003, 0.35))
        r = random.Random(70 + k)
        for j in range(40):
            em = 0.25 + r.uniform(0, 1.6)
            somar(e, envelope(passa_alta(ruido(0.03, 80 + j + k * 50), 2500), 0.0003, 0.004), em, r.uniform(0.15, 0.45))
        gravar("fogos_%d" % k, e)


if __name__ == "__main__":
    latidos()
    coracao()
    sinos()
    sanfona()
    festa()
    apito()
    fornalha()
    gelos()
    caixote(41)
    caixote(42)
    fogos()
