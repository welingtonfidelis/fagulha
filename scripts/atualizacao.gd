extends Node
## A atualização pelo próprio jogo (doc §171). É o primeiro autoload (nome `Atualizacao`).
##
## Cada release do GitHub traz o jogo inteiro (as bases, uma por sistema) e, para quem já tem uma build inteira
## de antes, pacotes pequenos (.pck) só com o que mudou: um por sistema e por base, listados no
## `atualizacao.json` da release, que vai assinado (`atualizacao.json.sig`) com a chave do autor.
## - Ao abrir, antes de qualquer outro script do jogo carregar, este nó aplica o pacote baixado da última vez,
##   se a assinatura e o sha256 ainda batem e se ele foi feito para esta build e este motor.
## - Com o jogo aberto, pergunta ao GitHub qual é a release mais nova. Se ela tem pacote para esta build, baixa e
##   guarda para a próxima vez que o jogo abrir; se não tem (motor novo, mudança no project.godot), avisa que é
##   preciso baixar o jogo inteiro.
## Este script não usa nenhuma classe do jogo: o que ele carregasse antes do pacote ficaria na versão velha até
## fechar o jogo. Pelo mesmo motivo ele mesmo não se atualiza por pacote (mudar este arquivo pede build inteira;
## o tools/publicar_atualizacao.py confere).
## Só procura no jogo exportado; com o ajuste "Procurar atualizações" desligado, não usa a internet.

signal mudou  # o estado mudou (a pausa e a abertura redesenham)

const API := "https://api.github.com/repos/welingtonfidelis/fagulha/releases/latest"
const PAGINA := "github.com/welingtonfidelis/fagulha/releases"
const PASTA := "user://atualizacao/"
const MANIFESTO := "atualizacao.json"
const ESPERA := 8.0  # s depois de abrir antes de procurar (o mundo monta primeiro)
const TEMPO_BOM := 15.0  # s rodando com o pacote para ele contar como bom
const TENTATIVAS := 2  # aberturas com o pacote que não chegaram aos TEMPO_BOM: na seguinte ele é descartado
const LIMITE_PACOTE := 512 * 1024 * 1024
const CHAVE_PUBLICA := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEApuzjwljGykR8/SB5xPeJ
ITFAAXbqlrRrwpC4KYgQtStHprX1W1SH3sjEnw6uSuyBgbPcVZZNC+paPhT4Af40
+daR2nh9NOnrC+l3NKYfCsnBtYPW5YYFa9Rb5/jzrFxqQlD98UKLShMLkaNP8LX6
FqrrBRPBNQiX7mbS/PPVVVA3Q6r3lFj265jQVdWzm7lSac45tNmYXEbSgsjgvqjW
s2G6ziTMCIODfCBAfQNJp9VH0zISY4Vt4Iu2MDtF9asP5SjPRxTHf8YWgdF95tbR
CciAxTbfaDp0zeLtHAmzYgN9phUyfV3LAbbBaKeUpeguvP7LSlN2+ehzmKU+WceK
VKLfd47BDz47blb/f1TftxJN0iUfUGEX460hnSoVW8mHl8+DMYLXY24EC1h0J/52
o/1x0H3aspLUKsYX9vTPwEabc+HEiT2oggggibKJd0Gc/AKN2kX+2zvbGz4J8es9
jbb2laQwQr7dZv3UB0T1ePSONSseDgDUW2axCwVppXpNAgMBAAE=
-----END PUBLIC KEY-----
"""

var base := "0.0.0"  # a versão da build inteira (o executável); é a do project.godot
var versao := "0.0.0"  # a do que está rodando: a da base ou a do pacote aplicado
var aplicado := ""  # a versão do pacote aplicado nesta abertura ("" rodando só a base)
var recem_aplicado := false  # o pacote entrou pela primeira vez nesta abertura (a abertura diz "Atualizado")
## parado (não procura neste jogo: rodando pelo projeto), desligado (ajuste), procurando, em_dia, baixando,
## pronta (baixada: entra ao abrir de novo), inteira (saiu, mas pede o jogo inteiro), sem_rede, falhou
var estado := "parado"
var nova := ""  # a versão achada no GitHub
var erro := ""
var progresso_fixo := -1.0  # fotos: a barra do download parada neste ponto
var _http: HTTPRequest
var _api := API
var _teste := false  # --atualizacao-teste=<url>: procura num servidor local (só 127.0.0.1 ou localhost)
## --atualizacao-diagnostico[=res://x.gd]: espera a procura acabar, imprime o estado numa linha "DIAG {…}" e fecha
## o jogo. Com o script, junta o que o `diagnostico()` dele devolve (o tools/teste_atualizacao.py põe um no pacote).
var _diagnostico := ""
var _vai_procurar := false


func _init() -> void:
	base = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	versao = base
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--atualizacao-teste="):
			var u := a.substr("--atualizacao-teste=".length())
			if u.begins_with("http://127.0.0.1:") or u.begins_with("http://localhost:"):
				_api = u
				_teste = true
		elif a.begins_with("--atualizacao-diagnostico"):
			_diagnostico = a.substr(a.find("=") + 1) if "=" in a else "-"
	if OS.has_feature("template"):
		_aplicar_guardada()


func _ready() -> void:
	# a abertura e a pausa param a árvore; o download segue
	process_mode = Node.PROCESS_MODE_ALWAYS
	if aplicado != "":
		get_tree().create_timer(TEMPO_BOM, true, false, true).timeout.connect(_gravar_texto.bind(PASTA + "tentativas.txt", "0"))
	if _diagnostico != "":
		_diagnosticar.call_deferred()
	if not (OS.has_feature("template") or _teste):
		return
	if not ajuste_ligado():
		estado = "desligado"
		return
	_vai_procurar = true
	get_tree().create_timer(1.0 if _teste else ESPERA, true, false, true).timeout.connect(procurar)


func _diagnosticar() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and (estado in ["procurando", "baixando"] or (estado == "parado" and _vai_procurar)):
		await get_tree().process_frame
	var info := {"estado": estado, "versao": versao, "base": base, "aplicado": aplicado, "recem": recem_aplicado, "nova": nova, "erro": erro}
	if _diagnostico.begins_with("res://") and ResourceLoader.exists(_diagnostico):
		var sc: Script = load(_diagnostico)
		if sc and sc.get_script_method_list().any(func(mt: Dictionary) -> bool: return mt["name"] == "diagnostico"):
			info.merge(sc.call("diagnostico"))
	if aplicado != "":
		_gravar_texto(PASTA + "tentativas.txt", "0")  # chegou até aqui: o pacote roda
	print("DIAG ", JSON.stringify(info))
	get_tree().quit()


# ------------------------------------------------------------------ o que as telas leem

## Uma frase do estado para os ajustes e a abertura ("" quando não há o que dizer).
func frase() -> String:
	match estado:
		"desligado":
			return "Não procura atualizações."
		"procurando":
			return "Procurando atualização…"
		"em_dia":
			return "Esta é a versão mais nova."
		"baixando":
			return "Baixando a %s… %d%%" % [nova, roundi(progresso() * 100.0)]
		"pronta":
			return "A %s entra na próxima vez que abrir o jogo." % nova
		"inteira":
			return "A %s saiu, mas pede o jogo inteiro: baixe no GitHub." % nova
		"sem_rede":
			return "Sem internet agora: procura de novo na próxima vez."
		"falhou":
			return "Não deu para baixar a atualização: tenta de novo na próxima vez."
	return ""


## 0 a 1 do download em curso.
func progresso() -> float:
	if progresso_fixo >= 0.0:
		return progresso_fixo
	if _http == null or estado != "baixando" or _http.get_body_size() <= 0:
		return 0.0
	return clampf(float(_http.get_downloaded_bytes()) / float(_http.get_body_size()), 0.0, 1.0)


## O ajuste "Procurar atualizações" mudou na pausa.
func ajuste_mudou(ligado: bool) -> void:
	if not (OS.has_feature("template") or _teste):
		return
	if ligado:
		if estado in ["desligado", "sem_rede", "falhou", "parado"]:
			estado = "parado"
			procurar()
		return
	var pedido := _http
	if estado != "pronta":
		_mudar("desligado")
	if pedido:
		# o cancel_request não avisa ninguém: o procurar() que espera o pedido acorda com uma falha e vê o estado novo
		pedido.cancel_request()
		pedido.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedStringArray(), PackedByteArray())


static func ajuste_ligado() -> bool:
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://fagulha.json")) if FileAccess.file_exists("user://fagulha.json") else null
	if j is Dictionary and j.get("ajustes") is Dictionary:
		return bool((j["ajustes"] as Dictionary).get("atualizar", true))
	return true


static func plataforma() -> String:
	match OS.get_name():
		"Windows":
			return "windows"
		"macOS":
			return "macos"
		"Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD":
			return "linux"
	return OS.get_name().to_lower()


static func motor() -> String:
	var v := Engine.get_version_info()
	return "%d.%d.%d.%s" % [v["major"], v["minor"], v["patch"], v["status"]]


## A chave do pacote desta build no manifesto: sistema e versão da base ("linux/1.2.0").
func chave() -> String:
	return plataforma() + "/" + base


## `a` é uma versão mais nova que `b` ("1.10.0" > "1.9.3").
static func maior(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	for i in 3:
		var x := pa[i].to_int() if i < pa.size() else 0
		var y := pb[i].to_int() if i < pb.size() else 0
		if x != y:
			return x > y
	return false


# ------------------------------------------------------------------ manifesto e assinatura

static func conferir(dados: PackedByteArray, assinatura: PackedByteArray) -> bool:
	if dados.is_empty() or assinatura.is_empty():
		return false
	var k := CryptoKey.new()
	if k.load_from_string(CHAVE_PUBLICA, true) != OK:
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(dados)
	return Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), assinatura, k)


## O manifesto, se a assinatura confere e ele é deste jogo e deste motor; vazio se não.
## {"jogo": "fagulha", "versao": "1.2.1", "motor": "4.7.2.stable",
##  "pacotes": {"linux/1.2.0": {"arquivo": "fagulha-1.2.1-linux-sobre-1.2.0.pck", "sha256": "…", "tamanho": 123}}}
static func ler_manifesto(dados: PackedByteArray, assinatura: PackedByteArray) -> Dictionary:
	if not conferir(dados, assinatura):
		return {}
	var j = JSON.parse_string(dados.get_string_from_utf8())
	if not (j is Dictionary) or j.get("jogo") != "fagulha" or not (j.get("versao") is String) or not (j.get("pacotes") is Dictionary):
		return {}
	if j.get("motor") != motor():
		return {}
	return j


## O pacote desta build no manifesto, conferido o nome do arquivo (sem pasta); vazio se não tem.
func pacote(m: Dictionary) -> Dictionary:
	var p = (m.get("pacotes", {}) as Dictionary).get(chave())
	if not (p is Dictionary) or not (p.get("arquivo") is String) or not (p.get("sha256") is String):
		return {}
	var arq := String(p["arquivo"])
	if not arq.ends_with(".pck") or not arq.is_valid_filename() or ".." in arq or arq == "baixando.pck":
		return {}
	return p


# ------------------------------------------------------------------ aplicar o que foi baixado

func _aplicar_guardada() -> void:
	var dados := FileAccess.get_file_as_bytes(PASTA + "pronta.json") if FileAccess.file_exists(PASTA + "pronta.json") else PackedByteArray()
	if dados.is_empty():
		_limpar("")
		return
	var sig := FileAccess.get_file_as_bytes(PASTA + "pronta.json.sig") if FileAccess.file_exists(PASTA + "pronta.json.sig") else PackedByteArray()
	var m := ler_manifesto(dados, sig)
	var p := pacote(m)
	var tentou := _ler_texto(PASTA + "tentativas.txt").to_int()
	var arq := PASTA + String(p.get("arquivo", ""))
	var motivo := ""
	if m.is_empty() or p.is_empty():
		motivo = "manifesto não confere com esta build"
	elif not maior(String(m["versao"]), base):
		motivo = "a build já é a %s" % base
	elif tentou >= TENTATIVAS:
		motivo = "o jogo não chegou a rodar com ele %d vezes" % tentou
	elif not FileAccess.file_exists(arq) or FileAccess.get_sha256(arq) != String(p["sha256"]):
		motivo = "o arquivo não confere"
	elif not ProjectSettings.load_resource_pack(arq, true):
		motivo = "o Godot não abriu o pacote"
	if motivo != "":
		print("atualizacao: pacote guardado descartado (", motivo, ")")
		if tentou >= TENTATIVAS and not m.is_empty():
			# não baixa esta de novo: fica o aviso de baixar o jogo inteiro
			_gravar_texto(PASTA + "recusada.txt", String(m["versao"]))
		for f in ["pronta.json", "pronta.json.sig", "tentativas.txt"]:
			DirAccess.remove_absolute(PASTA + f)
		_limpar("")
		return
	_gravar_texto(PASTA + "tentativas.txt", str(tentou + 1))
	versao = String(m["versao"])
	aplicado = versao
	recem_aplicado = _ler_texto(PASTA + "aplicado.txt") != versao
	if recem_aplicado:
		_gravar_texto(PASTA + "aplicado.txt", versao)
	_limpar(String(p["arquivo"]))
	print("atualizacao: rodando a ", versao, " sobre a base ", base)


## Apaga os pacotes velhos e os downloads pela metade (fica só `manter`).
func _limpar(manter: String) -> void:
	var d := DirAccess.open(PASTA)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".pck") and f != manter:
			d.remove(f)


# ------------------------------------------------------------------ procurar e baixar

func procurar() -> void:
	_vai_procurar = false
	if estado in ["procurando", "baixando", "pronta"] or not ajuste_ligado():
		return
	erro = ""
	_mudar("procurando")
	var r := await _pedir(_api, 1 << 20, "", true)
	if estado != "procurando":
		return
	if r.is_empty():
		_mudar("sem_rede")
		return
	var j = JSON.parse_string((r[1] as PackedByteArray).get_string_from_utf8())
	if not (j is Dictionary) or not (j.get("tag_name") is String):
		_falhar("resposta do GitHub sem a versão")
		return
	var tag := String(j["tag_name"]).trim_prefix("v")
	if not maior(tag, versao):
		_mudar("em_dia")
		return
	nova = tag
	var anexos := {}
	for a in j.get("assets", []):
		if a is Dictionary and a.get("name") is String and a.get("browser_download_url") is String:
			anexos[a["name"]] = a["browser_download_url"]
	if not (anexos.has(MANIFESTO) and anexos.has(MANIFESTO + ".sig")):
		_mudar("inteira")
		return
	var rm := await _pedir(anexos[MANIFESTO], 256 * 1024)
	var rs: Array = []
	if not rm.is_empty() and estado == "procurando":
		rs = await _pedir(anexos[MANIFESTO + ".sig"], 64 * 1024)
	if estado != "procurando":
		return
	if rm.is_empty() or rs.is_empty():
		_mudar("sem_rede")
		return
	var m := ler_manifesto(rm[1], rs[1])
	if m.is_empty():
		if conferir(rm[1], rs[1]):
			_mudar("inteira")  # assinado, mas de outro motor
		else:
			_falhar("a assinatura do manifesto não confere")
		return
	var p := pacote(m)
	nova = String(m["versao"])
	if p.is_empty() or not anexos.has(p["arquivo"]) or not maior(nova, versao) or nova == _ler_texto(PASTA + "recusada.txt"):
		_mudar("inteira" if maior(nova, versao) else "em_dia")
		return
	_mudar("baixando")
	DirAccess.make_dir_recursive_absolute(PASTA)
	var tmp := PASTA + "baixando.pck"
	var rd := await _pedir(anexos[p["arquivo"]], LIMITE_PACOTE, tmp)
	if estado != "baixando":
		DirAccess.remove_absolute(tmp)
		return
	if rd.is_empty() or not FileAccess.file_exists(tmp) or FileAccess.get_sha256(tmp) != String(p["sha256"]):
		DirAccess.remove_absolute(tmp)
		_falhar("o pacote baixado não confere")
		return
	var final := PASTA + String(p["arquivo"])
	if final != PASTA + aplicado and FileAccess.file_exists(final):
		DirAccess.remove_absolute(final)
	if DirAccess.rename_absolute(tmp, final) != OK:
		_falhar("não guardou o pacote")
		return
	# a assinatura antes do manifesto: se o jogo fechar no meio, os dois não conferem e são descartados
	_gravar_bytes(PASTA + "pronta.json.sig", rs[1])
	_gravar_bytes(PASTA + "pronta.json", rm[1])
	_gravar_texto(PASTA + "tentativas.txt", "0")
	_mudar("pronta")


## Pede `url` e devolve [código, corpo] (com `arquivo`, o corpo vai para lá); vazio se falhou.
func _pedir(url: String, limite: int, arquivo := "", api := false) -> Array:
	var ok_url := url.begins_with("https://") or (_teste and (url.begins_with("http://127.0.0.1:") or url.begins_with("http://localhost:")))
	if not ok_url:
		erro = "endereço recusado: " + url
		return []
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 20.0 if arquivo == "" else 900.0
	_http.body_size_limit = limite
	_http.download_file = arquivo
	add_child(_http)
	var cab := PackedStringArray(["User-Agent: Fagulha/%s" % versao])
	if api:
		cab.append("Accept: application/vnd.github+json")
	if _http.request(url, cab) != OK:
		_http.queue_free()
		_http = null
		return []
	var r: Array = await _http.request_completed
	if _http:
		_http.queue_free()
		_http = null
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS or int(r[1]) != 200:
		erro = "pedido %s: resultado %d, código %d" % [url.get_file(), int(r[0]), int(r[1])]
		return []
	return [int(r[1]), r[3]]


func _falhar(motivo: String) -> void:
	erro = motivo
	_mudar("falhou")


func _mudar(e: String) -> void:
	estado = e
	print("atualizacao: ", e, " (rodando ", versao, ", base ", base, (", nova " + nova) if nova != "" else "", (", " + erro) if erro != "" else "", ")")
	mudou.emit()


static func _ler_texto(caminho: String) -> String:
	return FileAccess.get_file_as_string(caminho).strip_edges() if FileAccess.file_exists(caminho) else ""


static func _gravar_texto(caminho: String, t: String) -> void:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f:
		f.store_string(t)


static func _gravar_bytes(caminho: String, b: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f:
		f.store_buffer(b)
