#!/usr/bin/env python3
"""Monta os pacotes de atualização de uma release (doc §171).

Uso (na pasta do projeto, depois de subir a versão no project.godot e nos presets e de exportar as builds
inteiras da release):

    /usr/bin/python3 tools/publicar_atualizacao.py 1.2.1 [--bases 1.2.0,1.2.1] [--chave ~/.config/fagulha/atualizacao.key]

Para cada base (uma build inteira já publicada, desde a 1.2.0), confere se um pacote serve:
- o motor do Godot é o mesmo da base;
- o project.godot é o mesmo, tirando a linha da versão (ajustes, entradas, autoloads e globais de shader
  só entram com o jogo inteiro);
- o scripts/atualizacao.gd é o mesmo (ele carrega antes do pacote e não se atualiza por ele).
Se serve, exporta um pacote por sistema só com o que mudou (com codificação por diferença), usando como
base o arquivo da release da base (baixado do GitHub para build/bases/<versão>/ na primeira vez).
No fim grava build/atualizacao/<versão>/atualizacao.json, assina com a chave privada e confere a assinatura
com a chave pública do jogo. Não publica nada: mostra o comando do gh.
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PRIMEIRA = "1.2.0"  # a primeira versão com o atualizador
SISTEMAS = [  # preset, nome no manifesto, o arquivo da base (dentro do pacote da release)
    ("Linux", "linux", "Fagulha.x86_64"),
    ("Windows", "windows", "Fagulha.exe"),
    ("macOS", "macos", "Fagulha.app/Contents/Resources/*.pck"),
]
GODOT = os.environ.get("GODOT", "godot")


def num(v):
    return tuple(int(x) for x in re.findall(r"\d+", v)[:3])


def rodar(cmd, **kw):
    print("  $", " ".join(str(c) for c in cmd))
    return subprocess.run(cmd, check=True, text=True, capture_output=True, **kw)


def versao_projeto(texto):
    m = re.search(r'^config/version="([^"]+)"', texto, re.M)
    return m.group(1) if m else ""


def sem_versao(texto):
    return "\n".join(l for l in texto.splitlines() if not l.startswith("config/version="))


def git(*args):
    return subprocess.run(["git", *args], cwd=RAIZ, text=True, capture_output=True)


def motor_godot():
    v = subprocess.run([GODOT, "--version"], text=True, capture_output=True).stdout.strip()
    return ".".join(v.split(".")[:4])


def sha256(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for bloco in iter(lambda: f.read(1 << 20), b""):
            h.update(bloco)
    return h.hexdigest()


def pegar_base(b):
    """A pasta com as três builds inteiras da versão `b` (baixa da release na primeira vez)."""
    pasta = RAIZ / "build" / "bases" / b
    def achar(nome):
        # o .pck do Mac leva o nome do projeto ("Fagulha- Em Busca do Sossego.pck"): o * acha qualquer um
        achados = [p for p in pasta.rglob(Path(nome).name) if p.parent.as_posix().endswith(str(Path(nome).parent)) or Path(nome).parent == Path(".")]
        return achados[0] if achados else None
    if all(achar(n) for _, _, n in SISTEMAS):
        return {s: achar(n) for _, s, n in SISTEMAS}
    pasta.mkdir(parents=True, exist_ok=True)
    print(f"  baixando as builds da v{b} do GitHub para {pasta}")
    rodar(["gh", "release", "download", f"v{b}", "--pattern", f"Fagulha-{b}-*", "--dir", str(pasta), "--clobber"], cwd=RAIZ)
    for arq in pasta.iterdir():
        if arq.name.endswith(".tar.gz"):
            (pasta / arq.name[:-7]).mkdir(exist_ok=True)
            rodar(["tar", "-xzf", str(arq), "-C", str(pasta / arq.name[:-7])])
        elif arq.name.endswith(".zip"):
            rodar(["ditto", "-x", "-k", str(arq), str(pasta / arq.name[:-4])])
    faltam = [n for _, _, n in SISTEMAS if not achar(n)]
    if faltam:
        sys.exit(f"a release v{b} não tem {', '.join(faltam)}")
    return {s: achar(n) for _, s, n in SISTEMAS}


def serve_pelo_git(b, texto_projeto):
    """O que dá para saber só pelo git, antes de baixar a base ("" se pode servir)."""
    if num(b) < num(PRIMEIRA):
        return f"a {b} não tem o atualizador"
    antigo = git("show", f"v{b}:project.godot")
    if antigo.returncode != 0:
        return f"sem a tag v{b}"
    if sem_versao(antigo.stdout) != sem_versao(texto_projeto):
        return "o project.godot mudou desde ela"
    if git("diff", "--quiet", f"v{b}", "--", "scripts/atualizacao.gd").returncode != 0:
        return "o scripts/atualizacao.gd mudou desde ela"
    return ""


def serve(b, texto_projeto, motor, bases_arquivos):
    """Por que a base `b` não serve para pacote ("" se serve)."""
    motivo = serve_pelo_git(b, texto_projeto)
    if motivo:
        return motivo
    macos = bases_arquivos["macos"].parent.parent / "MacOS"
    mac = next(macos.iterdir(), None) if macos.exists() else None
    if mac:
        v = subprocess.run([str(mac), "--version"], text=True, capture_output=True).stdout.strip()
        if ".".join(v.split(".")[:4]) != motor:
            return f"o motor dela é {v}, o daqui é {motor}"
    return ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("versao")
    ap.add_argument("--bases", default="", help="versões separadas por vírgula (sem: as tags desde a 1.2.0)")
    ap.add_argument("--chave", default=str(Path.home() / ".config/fagulha/atualizacao.key"))
    a = ap.parse_args()
    v = a.versao
    texto = (RAIZ / "project.godot").read_text()
    if versao_projeto(texto) != v:
        sys.exit(f"o project.godot diz {versao_projeto(texto)!r}: suba para {v} (e nos presets) antes")
    presets = (RAIZ / "export_presets.cfg").read_text()
    if f'application/short_version="{v}"' not in presets or f'application/file_version="{v}.0"' not in presets:
        sys.exit(f"os presets de Mac e de Windows não estão na {v}")
    if not Path(a.chave).exists():
        sys.exit(f"sem a chave privada em {a.chave}")
    motor = motor_godot()
    if a.bases:
        bases = [b.strip() for b in a.bases.split(",") if b.strip()]
    else:
        tags = [t[1:] for t in git("tag").stdout.split() if re.fullmatch(r"v\d+\.\d+\.\d+", t)]
        bases = sorted((t for t in tags if num(PRIMEIRA) <= num(t) < num(v)), key=num)[-4:]
    saida = RAIZ / "build" / "atualizacao" / v
    saida.mkdir(parents=True, exist_ok=True)
    pacotes = {}
    for b in bases:
        print(f"base {b}:")
        # o que o git já diz vem antes: sem pacote possível, a base (centenas de MB) nem é baixada
        motivo = serve_pelo_git(b, texto)
        if not motivo:
            arquivos = pegar_base(b)
            motivo = serve(b, texto, motor, arquivos)
        if motivo:
            print(f"  sem pacote: {motivo} (quem tem a {b} vai baixar o jogo inteiro)")
            continue
        for preset, sistema, _ in SISTEMAS:
            nome = f"fagulha-{v}-{sistema}-sobre-{b}.pck"
            alvo = saida / nome
            if alvo.exists():
                alvo.unlink()
            rodar([GODOT, "--headless", "--path", str(RAIZ), "--export-patch", preset, str(alvo), "--patches", str(arquivos[sistema])])
            if not alvo.exists():
                sys.exit(f"o export do pacote {nome} não saiu")
            pacotes[f"{sistema}/{b}"] = {"arquivo": nome, "sha256": sha256(alvo), "tamanho": alvo.stat().st_size}
            print(f"  {nome}: {alvo.stat().st_size / 1024 / 1024:.1f} MB")
    manifesto = {"jogo": "fagulha", "versao": v, "motor": motor, "pacotes": pacotes}
    m = saida / "atualizacao.json"
    m.write_text(json.dumps(manifesto, indent=1, sort_keys=True, ensure_ascii=False) + "\n")
    rodar([GODOT, "--headless", "--path", str(RAIZ), "-s", "tools/chave_atualizacao.gd", "--", "--assinar", str(m), a.chave])
    rodar([GODOT, "--headless", "--path", str(RAIZ), "-s", "tools/chave_atualizacao.gd", "--", "--conferir", str(m)])
    print(f"\npronto em {saida}: {len(pacotes)} pacotes, assinatura conferida.")
    if not pacotes:
        print("nenhuma base serve: a release vai só com o jogo inteiro (o manifesto avisa o jogo disso).")
    print("Para publicar, junto das builds inteiras da release:")
    print(f"  gh release upload v{v} {saida}/*")


if __name__ == "__main__":
    main()
