#!/usr/bin/env python3
"""Prova da atualização pelo próprio jogo de ponta a ponta, no Mac (doc §171).

    /usr/bin/python3 tools/teste_atualizacao.py <pasta_temporária> [--github]

1. Exporta a build de Mac do projeto como está (a base, na versão do project.godot).
2. Faz uma cópia rasa do projeto (clone do APFS, sem tools/, docs/ e build/), muda nela uma constante
   (AmigoRobo.TETO_CLARO) e põe uma classe nova (MarcaPatch), e exporta dela o pacote sobre a base.
3. Monta uma "release" falsa num servidor local (127.0.0.1): latest.json no formato da API do GitHub,
   o atualizacao.json assinado com a chave de verdade e o pacote.
4. Roda a base (sem janela, com um script de diagnóstico) e confere, nesta ordem:
   - baixa: o jogo acha a versão nova, baixa, confere e fica "pronta";
   - aplicado: ao abrir de novo, roda a versão nova, com a constante e a classe novas;
   - jogo: abre o jogo inteiro com o pacote, sem erro de script;
   - estragado: um byte trocado no pacote guardado faz o jogo descartá-lo e voltar à base;
   - assinatura: um manifesto mexido depois de assinado é recusado;
   - github (com --github): sem o servidor local, pergunta ao GitHub de verdade e fica em dia.
Apaga a pasta atualizacao/ do jogo no fim (o save não é tocado).
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "godot")
CHAVE = Path.home() / ".config/fagulha/atualizacao.key"
PORTA = 8765
USUARIO = Path.home() / "Library/Application Support/Godot/app_userdata/Fagulha- Em Busca do Sossego"  # a Godot troca o ":" por "-"
DADOS = USUARIO / "atualizacao"


MARCA = '''class_name MarcaPatch
extends RefCounted
## Só existe no pacote do teste da atualização (tools/teste_atualizacao.py). O jogo, aberto com
## --atualizacao-diagnostico=res://scripts/marca_patch.gd, junta o que este diagnostico() devolve.


static func ok() -> String:
	return "patch novo"


static func diagnostico() -> Dictionary:
	var classe := false
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == "MarcaPatch":
			classe = true
	var g := GDScript.new()
	g.source_code = "extends RefCounted\nstatic func f() -> String:\n\treturn MarcaPatch.ok()\n"
	var compila: bool = g.reload() == OK and g.call("f") == "patch novo"
	return {"teto": AmigoRobo.TETO_CLARO, "classe": classe, "compila": compila}
'''


def rodar(cmd, **kw):
    print("  $", " ".join(str(c) for c in cmd), flush=True)
    return subprocess.run(cmd, text=True, capture_output=True, **kw)


def sha256(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def exe_mac(app):
    """O executável do .app (a Godot dá a ele o nome do projeto, "Fagulha- Em Busca do Sossego")."""
    return next((app / "Contents/MacOS").iterdir())


def pck_mac(app):
    return next(p for p in (app / "Contents/Resources").iterdir() if p.suffix == ".pck")


def diag(app, pasta, fase, extra=()):
    exe = exe_mac(app)
    args = [str(exe), "--headless", "--", "--atualizacao-diagnostico=res://scripts/marca_patch.gd", *extra]
    r = rodar(args, timeout=600)
    linhas = [l for l in r.stdout.splitlines() if l.startswith("DIAG ")]
    for l in r.stdout.splitlines() + r.stderr.splitlines():
        if "atualizacao:" in l or "ERROR" in l:
            print("    |", l)
    if not linhas:
        print(r.stdout[-3000:], r.stderr[-3000:])
        sys.exit(f"o diagnóstico da fase {fase} não respondeu")
    info = json.loads(linhas[-1][5:])
    print("   ", info, flush=True)
    return info


def checar(cond, texto):
    print(("  OK  " if cond else "  FALHOU  ") + texto, flush=True)
    if not cond:
        sys.exit(1)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    pasta = Path(sys.argv[1]).resolve()
    github = "--github" in sys.argv
    if pasta.exists():
        shutil.rmtree(pasta)
    pasta.mkdir(parents=True)
    base_v = re.search(r'^config/version="([^"]+)"', (RAIZ / "project.godot").read_text(), re.M).group(1)
    nova_v = base_v.rsplit(".", 1)[0] + "." + str(int(base_v.rsplit(".", 1)[1]) + 1)
    motor = ".".join(rodar([GODOT, "--version"]).stdout.strip().split(".")[:4])
    print(f"base {base_v}, pacote {nova_v}, motor {motor}")

    print("1. a base (build de Mac)")
    app = pasta / "base" / "Fagulha.app"
    app.parent.mkdir()
    r = rodar([GODOT, "--headless", "--path", str(RAIZ), "--export-release", "macOS", str(app)], timeout=1200)
    checar((app / "Contents/Resources").exists() and any(p.suffix == ".pck" for p in (app / "Contents/Resources").iterdir()), "build de Mac exportada")

    print("2. a cópia mudada e o pacote")
    proj = pasta / "proj"
    proj.mkdir()
    for item in RAIZ.iterdir():
        if item.name in ("tools", "docs", "build", ".git"):
            continue
        rodar(["cp", "-cR", str(item), str(proj / item.name)])
    ar = proj / "scripts/vale/amigo_robo.gd"
    texto = ar.read_text()
    checar("const TETO_CLARO := 0.8" in texto, "a constante está onde o teste espera")
    ar.write_text(texto.replace("const TETO_CLARO := 0.8", "const TETO_CLARO := 0.75"))
    (proj / "scripts/marca_patch.gd").write_text(MARCA)
    rodar([GODOT, "--headless", "--path", str(proj), "--import"], timeout=900)
    srv = pasta / "srv"
    srv.mkdir()
    nome = f"fagulha-{nova_v}-macos-sobre-{base_v}.pck"
    r = rodar([GODOT, "--headless", "--path", str(proj), "--export-patch", "macOS", str(srv / nome),
               "--patches", str(pck_mac(app))], timeout=900)
    checar((srv / nome).exists(), f"pacote exportado ({(srv / nome).stat().st_size / 1024:.0f} KB)" if (srv / nome).exists() else "pacote exportado")
    manifesto = {"jogo": "fagulha", "versao": nova_v, "motor": motor,
                 "pacotes": {f"macos/{base_v}": {"arquivo": nome, "sha256": sha256(srv / nome), "tamanho": (srv / nome).stat().st_size}}}
    (srv / "atualizacao.json").write_text(json.dumps(manifesto, indent=1, sort_keys=True) + "\n")
    r = rodar([GODOT, "--headless", "--path", str(RAIZ), "-s", "tools/chave_atualizacao.gd", "--", "--assinar", str(srv / "atualizacao.json"), str(CHAVE)])
    checar((srv / "atualizacao.json.sig").exists(), "manifesto assinado")
    url = f"http://127.0.0.1:{PORTA}"
    latest = {"tag_name": f"v{nova_v}", "html_url": f"https://github.com/welingtonfidelis/fagulha/releases/tag/v{nova_v}",
              "assets": [{"name": n, "browser_download_url": f"{url}/{n}"} for n in (nome, "atualizacao.json", "atualizacao.json.sig")]}
    (srv / "latest.json").write_text(json.dumps(latest))

    print("3. o servidor local")
    servidor = subprocess.Popen([sys.executable, "-m", "http.server", str(PORTA), "--bind", "127.0.0.1", "--directory", str(srv)],
                                stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.0)
    teste = [f"--atualizacao-teste={url}/latest.json"]
    save = USUARIO / "fagulha.json"
    save_antes = save.read_bytes() if save.exists() else None
    try:
        shutil.rmtree(DADOS, ignore_errors=True)
        print("4a. baixa")
        i = diag(app, pasta, "baixar", teste)
        checar(i["estado"] == "pronta" and i["nova"] == nova_v and i["versao"] == base_v, "achou, baixou e guardou o pacote")
        checar((DADOS / nome).exists() and (DADOS / "pronta.json").exists(), "o pacote e o manifesto estão na pasta do jogo")
        checar("teto" not in i, "nesta abertura ainda roda a base (sem o script do pacote)")

        print("4b. aplicado")
        i = diag(app, pasta, "aplicado", teste)
        checar(i["versao"] == nova_v and i["aplicado"] == nova_v and i["recem"], "abriu na versão nova")
        checar(abs(float(i["teto"]) - 0.75) < 1e-6, "a constante mudada veio do pacote")
        checar(i["classe"] and i.get("compila"), "a classe nova existe e compila")
        checar(i["estado"] == "em_dia", "e o GitHub falso diz que está em dia")
        i = diag(app, pasta, "aplicado", teste)
        checar(i["versao"] == nova_v and not i["recem"], "na terceira abertura continua, sem o aviso de atualizado")

        print("4c. o jogo inteiro com o pacote")
        r = rodar([str(exe_mac(app)), "--headless", "--quit-after", "1500"], timeout=600)
        erros = [l for l in (r.stdout + r.stderr).splitlines() if "SCRIPT ERROR" in l or "Parse Error" in l or "Compile Error" in l]
        for l in erros[:10]:
            print("    |", l)
        checar(not erros, f"abriu e rodou 1500 quadros sem erro de script (saída {r.returncode})")

        print("4d. pacote estragado")
        b = bytearray((DADOS / nome).read_bytes())
        b[len(b) // 2] ^= 0xFF
        (DADOS / nome).write_bytes(bytes(b))
        i = diag(app, pasta, "estragado", ["--atualizacao-teste=http://127.0.0.1:9/sem-servidor"])
        checar(i["estado"] == "sem_rede", "sem o servidor, fica sem rede")
        checar(i["versao"] == base_v and i["aplicado"] == "" and not (DADOS / nome).exists(), "descartou o pacote e rodou a base")

        print("4e. assinatura que não confere")
        shutil.rmtree(DADOS, ignore_errors=True)
        m = (srv / "atualizacao.json").read_text().replace(manifesto["pacotes"][f"macos/{base_v}"]["sha256"], "0" * 64)
        (srv / "atualizacao.json").write_text(m)
        i = diag(app, pasta, "assinatura", teste)
        checar(i["estado"] == "falhou" and "assinatura" in i["erro"] and not (DADOS / nome).exists(), "recusou o manifesto mexido")
    finally:
        servidor.terminate()
        if save_antes is not None:
            save.write_bytes(save_antes)  # o jogo aberto não deve mexer no save, mas fica como estava

    if github:
        print("4f. o GitHub de verdade")
        shutil.rmtree(DADOS, ignore_errors=True)
        i = diag(app, pasta, "github")
        checar(i["estado"] in ("em_dia", "inteira", "pronta"), f"perguntou ao GitHub: {i['estado']}")
    shutil.rmtree(DADOS, ignore_errors=True)
    print("\nATUALIZAÇÃO OK")


if __name__ == "__main__":
    main()
