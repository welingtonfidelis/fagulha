#!/usr/bin/env python3
# Põe as texturas 3D do mapa em compressão de placa (doc §175). A Godot só faz isso sozinha quando o editor abre o
# material, e este projeto é importado sem o editor: textura nova numa destas pastas entra crua (RGBA, 4 bytes por
# pixel). Rodar de novo depois de pôr textura nova (já adicionada ao git) e reimportar com `godot --headless --path . --import`.
# Opacas: compress/mode=2 (BC7 no PC, ASTC no Mac, com high_quality) e mipmaps. Com recorte pelo alfa (folhas e
# flores da pasta q): comprime, mas fica sem mipmaps, para as copas não afinarem de longe.
# Fora daqui, de propósito: o corpo do robô (sempre de perto), as partículas e as telas do jogo.
# Uso: /usr/bin/python3 tools/comprimir_texturas.py [raiz do projeto]
import os, subprocess, sys
from PIL import Image

Image.MAX_IMAGE_PIXELS = None
raiz = sys.argv[1] if len(sys.argv) > 1 else os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PASTAS = ['vilarejo', 'base', 'q', 'amigos', 'acampamentos', 'ferrugem', 'comboio', 'moveis', 'morcego', 'fundicao', 'lembrancas']
mudou = 0
for d in PASTAS:
    for f in subprocess.check_output(['git', 'ls-files', f'assets/vale/{d}'], cwd=raiz).decode().split():
        if not f.endswith('.import'):
            continue
        caminho = f'{raiz}/{f}'
        t = open(caminho, encoding='utf-8').read()
        if 'importer="texture"' not in t or 'compress/mode=0' not in t:
            continue
        im = Image.open(f'{raiz}/{f[:-7]}')
        recorte = d == 'q' and im.mode in ('RGBA', 'LA', 'P') and im.convert('RGBA').getchannel('A').getextrema()[0] < 255
        t = t.replace('compress/mode=0', 'compress/mode=2')
        t = t.replace('compress/high_quality=false', 'compress/high_quality=true')
        if not recorte:
            t = t.replace('mipmaps/generate=false', 'mipmaps/generate=true')
        open(caminho, 'w', encoding='utf-8').write(t)
        mudou += 1
        print(('recorte ' if recorte else 'opaca   ') + f[:-7])
print('mudou', mudou)
