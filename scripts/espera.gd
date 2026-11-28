class_name Espera
extends RefCounted
## As animações de espera do robô (2026-11-28, pedido do usuário; doc §169). Parado no chão sem mexer em nada,
## depois de uns segundos ele se distrai sozinho, uma coisa de cada vez, sorteada sem repetir a anterior:
## - **arma:** ergue o braço, a arma do punho sai e ele gira o pulso, olhando de um lado e do outro; no fim
##   assopra o cano e guarda. Sem arma no punho, olha a mão e abre e fecha os dedos.
## - **olhar:** olha para um lado, para o outro, para o céu e para o chão; com um bicho a menos de `CURIOSO`
##   metros, no meio para e olha para ele (e com bicho perto esta sai mais vezes no sorteio).
## - **jato_pe:** levanta o pé esquerdo, olha e o jato dá umas baforadas; a última sai forte demais e ele dá um
##   pulinho de susto.
## - **espreguicar:** braços para cima, tronco para trás e na ponta dos pés.
## - **sacudir:** saiu da água há pouco ou a chuva acabou: sacode o corpo como um cachorro e solta gotas.
## - **frio:** no frio da montanha, esfrega as mãos e sopra nelas.
## - **chuva:** na chuva, estende a mão aberta, olha o céu e depois a mão, e sacode a água.
## - **rabo:** com um conjunto que tem rabo, olha para trás e dá duas voltas atrás dele, e fica tonto.
## - **cochilo:** parado mais de um minuto, senta no chão, pesca e dorme; qualquer botão acorda com um sustinho.
## Qualquer botão de jogo corta na hora (mexer só a câmera não corta). Só no chão, fora da pane, sem levar golpe
## há pouco e longe das máquinas ligadas.
## Quem desenha é o `ArmaduraVisual`: no começo do quadro chama `passo`, depois da pose de pé soma `aplicar` e no
## fim chama `depois` (o jato de um pé só e as partículas). Os ângulos seguem o referencial do modelo (o
## cabeçalho do ArmaduraVisual explica os sinais).

## Ligada no jogo (rascunho aprovado pelo usuário em 2026-11-28); o `Main` desliga nos testes e nas fotos, e a
## bateria do vale liga num ponto só.
static var ligada := true
static var forcada := ""  # o rascunho toca esta, do começo, sem sorteio e sem olhar os botões

const COMECA := 8.0  # segundos parado até a primeira
const PAUSA_MIN := 5.0  # entre uma e outra
const PAUSA_MAX := 12.0
const COCHILO_EM := 60.0
const PERIGO := 45.0  # m: máquina ligada mais perto que isso e ele não se distrai
const CURIOSO := 25.0  # m: um bicho mais perto que isso vira o alvo do `olhar`
const MOLHADO := 40.0  # s depois de sair da água (ou da chuva acabar) em que ainda pode se sacudir
const DURA := {"arma": 6.6, "olhar": 7.0, "jato_pe": 6.4, "espreguicar": 4.8, "sacudir": 3.4, "frio": 6.4,
	"chuva": 6.8, "cochilo": 1.0e9, "rabo": 6.4}
const ACOES := ["frente", "tras", "esquerda", "direita", "pular", "voar", "soltar", "atirar", "mirar", "pairar",
	"golpe", "espada", "correr", "agir", "sentar", "granada", "roda", "luz", "marcar", "scanner"]
const PERNA := 1.23  # comprimento da perna em portes (coxa e canela iguais), para o corpo descer ao dobrar

var atual := ""
var t := 0.0  # segundos desde que a atual começou
var parado := 0.0
var molhado := 0.0
var alvo := Vector3.INF  # algo curioso por perto (um bicho): o `olhar` para nele
var _alvo_no: Node3D = null  # o bicho do `alvo`, que se mexe
var tocadas := 0  # testes
var _espera := COMECA
var _ultima := ""
var _feito := {}
var _rng := RandomNumberGenerator.new()
var _perigo := false
var _perigo_t := 0.0
var _acordando := 0.0

# o que vai para o visual, zerado a cada quadro
var soma := {}  # junta -> Vector3 em graus, somado à pose de pé ("_bob": x em portes, o corpo sobe)
var fixa := {}  # junta -> Vector3 em graus, no lugar da pose calculada
var bob := 0.0
var giro := 0.0  # rad: o corpo inteiro gira no lugar (correndo atrás do rabo)
var arma := -1.0  # 0 a 1, a arma do punho direito saindo (-1: a do jogo)
var luva := 0.0  # rad de torção a mais na luva direita (girar o pulso)
var reta := false  # a luva direita destorcida, como na mira
var dedos := -1.0  # 0 aberta a 1 fechada, a mão direita (-1: a do jogo)
var olhar := ""  # a expressão dos olhos ("" a do jogo)
var olhos := 1.0  # o quanto os olhos abrem (0 fechados)
var senta := false
var rabo := 0.0  # 0 a 1: o rabo balança mais rápido e mais largo
var chama_pe := 0.0  # o jato do pé esquerdo (0 apagado; 1,6 a baforada forte)
var vel_juntas := 0.0  # as juntas seguem a pose mais depressa (sacudir, susto)
var gotas := false

var _chamas_pe: Array[MeshInstance3D] = []
var _mat_pe: StandardMaterial3D
var _fumacas: Array[CPUParticles3D] = []  # duas, uma de cada vez (o reinício apaga a baforada anterior)
var _vez := 0
var _gotas: CPUParticles3D
var _zs: Array = []  # [Label3D, idade]
var _mira := Vector3.ZERO  # a cabeça mirando algo, já suavizada (graus)
var _mira_de := ""  # a animação dona da mira
var _dt := 1.0 / 60.0


func _init() -> void:
	_rng.randomize()


func _zerar() -> void:
	soma = {}
	fixa = {}
	bob = 0.0
	giro = 0.0
	arma = -1.0
	luva = 0.0
	reta = false
	dedos = -1.0
	olhar = ""
	olhos = 1.0
	senta = false
	rabo = 0.0
	chama_pe = 0.0
	vel_juntas = 0.0
	gotas = false


## Dormindo sentado (o jogo acorda antes de ler os botões: assim o pulo levanta em vez de pular).
func dormindo() -> bool:
	return atual == "cochilo" and t > 1.5


## Algum botão de jogo apertado neste quadro (a `Armadura` acorda o cochilo com ele e não faz mais nada).
static func botao_agora() -> bool:
	for acao: String in ACOES:
		if InputMap.has_action(acao) and Input.is_action_just_pressed(acao):
			return true
	return false


## O bicho mais perto, a menos de `CURIOSO` metros (o grupo "bichos" tem um nó por bicho), ou null.
func _bicho_perto(a) -> Node3D:
	var melhor: Node3D = null
	var md := CURIOSO * CURIOSO
	for n in a.get_tree().get_nodes_in_group("bichos"):
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			var d := (n as Node3D).global_position.distance_squared_to(a.global_position)
			if d < md:
				md = d
				melhor = n
	return melhor


## Acorda do cochilo com um sustinho e levanta pelo caminho de sempre (`Armadura.erguendo`).
func acordar(a) -> void:
	atual = ""
	parado = 0.0
	_espera = COMECA
	_acordando = 0.9
	if a is Armadura and a.estado == Armadura.Estado.CHAO:
		a.erguendo = Ajustes.ERGUER_TEMPO


func passo(delta: float, a, v: ArmaduraVisual) -> void:
	_zerar()
	if not (a is Armadura):
		return
	if a.estado == Armadura.Estado.NADO or a.na_agua or Armadura.chuva > 0.4:
		molhado = MOLHADO
	else:
		molhado = maxf(0.0, molhado - delta)
	if _acordando > 0.0:
		_acordando = maxf(0.0, _acordando - delta)
		olhar = "susto"
	if forcada != "":
		if atual != forcada:
			_comecar(forcada)
		else:
			t += delta
		_tocar(delta, a, v)
		return
	if not ligada:
		atual = ""
		return
	_perigo_t -= delta
	if _perigo_t <= 0.0:
		_perigo_t = 0.5
		_perigo = _maquina_perto(a)
	if not _quieto(a):
		if dormindo():
			acordar(a)
		atual = ""
		parado = 0.0
		_espera = COMECA
		return
	parado += delta
	if atual != "":
		t += delta
		if t >= float(DURA[atual]):
			_ultima = atual
			atual = ""
			_espera = parado + _rng.randf_range(PAUSA_MIN, PAUSA_MAX)
	if atual == "" and parado >= COCHILO_EM:
		_comecar("cochilo")
	elif atual == "" and parado >= _espera:
		var n := _sortear(a, v)
		if n != "":
			_comecar(n)
	if atual != "":
		_tocar(delta, a, v)


func _comecar(nome: String) -> void:
	atual = nome
	t = 0.0
	_feito = {}
	tocadas += 1


func _quieto(a) -> bool:
	if a.estado != Armadura.Estado.CHAO or a.em_pane or a.travado or a.escaneando or a.no_assento or a.postura != 0:
		return false
	if a.erguendo > 0.0 or a.mirando_agora() or a.atirando > 0.0 or a.atirando_e > 0.0 or a.lancando > 0.0:
		return false
	if a.espada_t > 0.0 or a.esquivando > 0.0 or a._desde_golpe < 8.0 or a.graca_pane > 0.0 or _perigo:
		return false
	if Vector2(a.velocity.x, a.velocity.z).length() > 0.3:
		return false
	for acao: String in ACOES:
		if InputMap.has_action(acao) and Input.is_action_pressed(acao):
			return false
	return true


func _maquina_perto(a) -> bool:
	var p: Vector3 = a.global_position
	for grupo: String in ["vigias", "maquinas"]:
		for n in a.get_tree().get_nodes_in_group(grupo):
			if n is Node3D and n.get("desligada") != true and (n as Node3D).global_position.distance_squared_to(p) < PERIGO * PERIGO:
				return true
	return false


func _sortear(a, v: ArmaduraVisual) -> String:
	var op := {"arma": 1.0, "olhar": 1.2, "espreguicar": 0.8}
	_alvo_no = _bicho_perto(a)
	if _alvo_no:
		op["olhar"] = 3.0
	if not a.jato_cortado and not a.superaquecido:
		op["jato_pe"] = 1.0
	if molhado > 0.0 and Armadura.chuva < 0.4:
		op["sacudir"] = 3.0
	if a.frio > 0.35:
		op["frio"] = 3.0
	if Armadura.chuva > 0.4:
		op["chuva"] = 3.0
	if not v._rabo.is_empty():
		op["rabo"] = 1.5
	if op.size() > 1:
		op.erase(_ultima)
	var total := 0.0
	for k in op:
		total += float(op[k])
	var r := _rng.randf() * total
	for k in op:
		r -= float(op[k])
		if r <= 0.0:
			return k
	return op.keys()[0]


func _tocar(delta: float, a, v: ArmaduraVisual) -> void:
	_dt = delta
	# o bicho anda: o alvo acompanha (a meia altura dele); fora do `olhar`, ou se ele sumiu, não há alvo
	if atual == "olhar" and is_instance_valid(_alvo_no) and _alvo_no.is_inside_tree():
		alvo = _alvo_no.global_position + Vector3.UP * float(_alvo_no.get_meta("meio_altura", 0.4))
	elif forcada == "":
		alvo = Vector3.INF
	if _mira_de != atual:
		_mira_de = atual
		_mira = Vector3.ZERO
	match atual:
		"arma":
			_arma(delta, v)
		"olhar":
			_olhar(v)
		"jato_pe":
			_jato_pe(v)
		"espreguicar":
			_espreguicar()
		"sacudir":
			_sacudir()
		"frio":
			_frio(v)
		"chuva":
			_chuva(v)
		"cochilo":
			_cochilo(v)
		"rabo":
			_rabo(v)


# ------------------------------------------------------------------ ferramentas das poses

## A pose entre chaves: `ch` é [[tempo, {junta: Vector3 em graus}], ...]; de uma chave à seguinte ela passa macia
## (para e sai devagar em cada chave). Uma junta que falta numa chave vale zero ali.
static func _chaves(ch: Array, x: float) -> Dictionary:
	if x <= float(ch[0][0]):
		return (ch[0][1] as Dictionary).duplicate()
	for i in ch.size() - 1:
		var t0: float = ch[i][0]
		var t1: float = ch[i + 1][0]
		if x < t1:
			var u := smoothstep(t0, t1, x)
			var p0: Dictionary = ch[i][1]
			var p1: Dictionary = ch[i + 1][1]
			var r := {}
			for k in p0:
				r[k] = (p0[k] as Vector3).lerp(p1.get(k, Vector3.ZERO), u)
			for k in p1:
				if not r.has(k):
					r[k] = Vector3.ZERO.lerp(p1[k], u)
			return r
	return (ch[-1][1] as Dictionary).duplicate()


## 1 entre `de` e `ate`, subindo e descendo em `rampa` segundos.
static func _janela(x: float, de: float, ate: float, rampa: float) -> float:
	return smoothstep(de, de + rampa, x) * (1.0 - smoothstep(ate - rampa, ate, x))


## Um pulso macio em torno de `meio`, com `largura` segundos de cada lado.
static func _pulso(x: float, meio: float, largura: float) -> float:
	var u := clampf(1.0 - absf(x - meio) / largura, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _somar(d: Dictionary) -> void:
	for k in d:
		soma[k] = soma.get(k, Vector3.ZERO) + (d[k] as Vector3)


func _mais(junta: String, g: Vector3) -> void:
	soma[junta] = soma.get(junta, Vector3.ZERO) + g


## Na primeira vez que o tempo passa de `quando` (para soltar uma fumaça uma vez só).
func _uma_vez(nome: String, quando: float) -> bool:
	if t >= quando and not _feito.has(nome):
		_feito[nome] = true
		return true
	return false


## Quanto a cabeça gira (graus: x para baixo, y para a esquerda) para olhar `ponto`, descontando o que o tronco
## já girou.
func _mirar(v: ArmaduraVisual, ponto: Vector3) -> Vector3:
	var cab := v.j.get("cabeca") as Node3D
	if cab == null or v.modelo == null:
		return Vector3.ZERO
	# de onde ele olha: o meio dos olhos (a junta da cabeça fica no pescoço, bem abaixo deles). A cabeça virando
	# muda o ponto de onde ela mira; sem a suavização lá embaixo isso realimentava e a cabeça tremia (2026-11-28)
	var olho := cab.global_position + Vector3.UP * 0.35 * Armadura.porte
	if v._olho_nos.get("E") is Node3D and v._olho_nos.get("D") is Node3D:
		olho = ((v._olho_nos["E"] as Node3D).global_position + (v._olho_nos["D"] as Node3D).global_position) * 0.5
	var l := v.modelo.global_basis.orthonormalized().inverse() * (ponto - olho)
	var tr: Vector3 = soma.get("tronco", Vector3.ZERO)
	var plano := Vector2(l.x, l.z).length()
	# quase reto para baixo, o lado para onde virar fica instável: a guinada some aos poucos
	var firme := smoothstep(0.12, 0.45, plano / maxf(l.length(), 0.001))
	var guinada := (rad_to_deg(atan2(l.x, l.z)) - tr.y) * firme
	var baixo := rad_to_deg(atan2(-l.y, plano)) - tr.x
	var cru := Vector3(clampf(baixo, -55.0, 60.0), clampf(guinada, -75.0, 75.0), 0.0)
	_mira = _mira.lerp(cru, 1.0 - exp(-9.0 * _dt))
	return _mira


func _no(v: ArmaduraVisual, nome: String) -> Node3D:
	return v.j.get(nome) as Node3D


## A frente do robô no mundo (o visual olha para -Z).
static func _frente(v: ArmaduraVisual) -> Vector3:
	var f := -v.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


# ------------------------------------------------------------------ as animações

func _arma(delta: float, v: ArmaduraVisual) -> void:
	var dados: Dictionary = v.armas_punho.get("D", {})
	var tem: bool = not dados.is_empty() and is_instance_valid(dados.get("arma"))
	# o braço sobe pela frente até acima do ombro e o antebraço fica de pé: a arma aparece ao lado do rosto, de
	# perfil para quem olha (no peito a cabeça grande tampava tudo)
	var ergue := {"ombroD": Vector3(-105, 0, -14), "cotoveloD": Vector3(-50, 0, 0), "tronco": Vector3(-3, -6, 0),
		"ombroE": Vector3(0, 0, 4)}
	var perto := {"ombroD": Vector3(-100, 16, -6), "cotoveloD": Vector3(-78, 0, 0), "tronco": Vector3(0, -4, 0),
		"ombroE": Vector3(0, 0, 4)}
	_somar(_chaves([[0.0, {}], [0.9, ergue], [4.9, ergue], [5.35, perto], [5.75, perto], [6.1, ergue], [6.6, {}]], t))
	# o pulso gira devagar para um lado e para o outro, e o braço acompanha
	var gira := _janela(t, 1.5, 4.8, 0.4) * sin((t - 1.5) / 3.3 * TAU)
	luva = 0.85 * gira
	_mais("ombroD", Vector3(0, 10.0 * gira, 0))
	var mao: Vector3
	if tem:
		arma = smoothstep(0.7, 1.5, t) * (1.0 - smoothstep(5.85, 6.35, t))
		reta = arma > 0.2
		var boca := dados.get("boca") as Node3D
		var corpo_arma := (dados["arma"] as Node3D).global_position
		mao = corpo_arma.lerp(boca.global_position, 0.5) if boca else corpo_arma
		# a rajada: os seis canos dão uma girada
		if dados.get("giro") is Node3D:
			(dados["giro"] as Node3D).rotation.y += delta * 20.0 * _janela(t, 2.0, 3.2, 0.3)
		if _uma_vez("sopro", 5.45):
			_soprar(v, mao, Vector3.UP * 0.5 + _frente(v) * 0.2, 0.45)
	else:
		dedos = 0.5 - 0.5 * cos(clampf((t - 1.6) / 1.4, 0.0, 2.0) * TAU)  # fecha e abre, duas vezes
		mao = _no(v, "punhoD").global_position if _no(v, "punhoD") else v.global_position
	_mais("cabeca", _mirar(v, mao) * _janela(t, 0.3, 6.3, 0.6))
	if t > 1.4 and t < 4.9:
		olhar = "foco"
	if t > 5.3 and t < 5.8:
		olhos = 0.45


func _olhar(v: ArmaduraVisual) -> void:
	var esq := {"cabeca": Vector3(-4, 58, 0), "tronco": Vector3(0, 18, 0)}
	var dir := {"cabeca": Vector3(2, -62, 0), "tronco": Vector3(0, -20, 0)}
	var ceu := {"cabeca": Vector3(-34, -16, 0), "tronco": Vector3(-6, -6, 0)}
	_somar(_chaves([[0.0, {}], [1.1, esq], [2.2, esq], [3.3, dir], [4.2, dir], [5.0, ceu], [5.6, ceu],
		[6.3, {"cabeca": Vector3(8, 8, 0)}], [7.0, {}]], t))
	if alvo != Vector3.INF:
		# um bicho perto: no meio ele para e olha para ele
		var w := _janela(t, 2.6, 4.6, 0.5)
		soma["cabeca"] = (soma.get("cabeca", Vector3.ZERO) as Vector3).lerp(_mirar(v, alvo), w)
	if t > 3.4 and t < 4.2:
		olhar = "foco"
	if (t > 4.3 and t < 4.42) or (t > 4.55 and t < 4.67):
		olhos = 0.08  # piscadinha dupla


func _jato_pe(v: ArmaduraVisual) -> void:
	var ergue := {"quadrilE": Vector3(-58, 0, 6), "joelhoE": Vector3(84, 0, 0), "tornozeloE": Vector3(-12, 0, 0),
		"quadrilD": Vector3(-6, 0, 0), "joelhoD": Vector3(10, 0, 0), "tornozeloD": Vector3(-4, 0, 0),
		"tronco": Vector3(16, 12, 0), "raiz": Vector3(0, 0, -3), "cabeca": Vector3(46, 14, 0),
		"ombroE": Vector3(-10, 0, 30), "ombroD": Vector3(-10, 0, -30),
		"cotoveloE": Vector3(-18, 0, 0), "cotoveloD": Vector3(-18, 0, 0)}
	var susto := {"quadrilE": Vector3(-84, 0, 8), "joelhoE": Vector3(60, 0, 0), "tornozeloE": Vector3(10, 0, 0),
		"quadrilD": Vector3(-30, 0, -4), "joelhoD": Vector3(50, 0, 0), "tornozeloD": Vector3(-10, 0, 0),
		"tronco": Vector3(-8, 0, 0), "cabeca": Vector3(-12, 0, 0),
		"ombroE": Vector3(-40, 0, 72), "ombroD": Vector3(-40, 0, -72),
		"cotoveloE": Vector3(-30, 0, 0), "cotoveloD": Vector3(-30, 0, 0)}
	var pousa := {"quadrilE": Vector3(-24, 0, 4), "joelhoE": Vector3(40, 0, 0), "tornozeloE": Vector3(-16, 0, 0),
		"quadrilD": Vector3(-24, 0, -4), "joelhoD": Vector3(40, 0, 0), "tornozeloD": Vector3(-16, 0, 0),
		"tronco": Vector3(14, 0, 0), "cabeca": Vector3(30, 10, 0), "ombroE": Vector3(-10, 0, 34), "ombroD": Vector3(-10, 0, -34)}
	_somar(_chaves([[0.0, {}], [0.9, ergue], [3.5, ergue], [3.65, susto], [4.05, susto], [4.25, pousa],
		[4.7, pousa], [5.6, {}], [6.4, {}]], t))
	# o pé balança um pouco, como quem confere
	_mais("tornozeloE", Vector3(16.0 * sin(TAU * 4.0 * (t - 2.75)) * _janela(t, 2.75, 3.3, 0.1), 0, 0))
	# a cabeça olha o pé pela pose, não pela mira: o tornozelo fica atrás da linha dos olhos e a mira virava a
	# cabeça de lado (e tremia, 2026-11-28); aqui o pé está sempre no mesmo lugar
	var pe_no := _no(v, "tornozeloE")
	var pe := pe_no.global_position if pe_no else v.global_position
	for p: float in [1.2, 1.85, 2.5]:
		chama_pe = maxf(chama_pe, 0.85 * _pulso(t, p, 0.2))
	chama_pe = maxf(chama_pe, 1.6 * _janela(t, 3.5, 3.95, 0.05))
	if t > 3.6 and t < 4.2:
		var u := (t - 3.6) / 0.6
		bob = 0.34 * 4.0 * u * (1.0 - u)  # o pulinho do susto
	if t > 3.55 and t < 4.7:
		olhar = "susto"
		vel_juntas = 40.0
	if _uma_vez("fumaca", 3.55):
		_soprar(v, pe + Vector3.DOWN * 0.12 * Armadura.porte, Vector3.DOWN * 0.4, 0.9)


func _espreguicar() -> void:
	var cima := {"ombroE": Vector3(-166, 0, 14), "ombroD": Vector3(-166, 0, -14),
		"cotoveloE": Vector3(4, 0, 0), "cotoveloD": Vector3(4, 0, 0),
		"tronco": Vector3(-12, 0, 0), "raiz": Vector3(-3, 0, 0), "cabeca": Vector3(-26, 0, 0),
		"tornozeloE": Vector3(16, 0, 0), "tornozeloD": Vector3(16, 0, 0), "_bob": Vector3(0.05, 0, 0)}
	var cima_e := cima.duplicate()
	cima_e["tronco"] = Vector3(-10, 0, 9)
	var cima_d := cima.duplicate()
	cima_d["tronco"] = Vector3(-10, 0, -9)
	var abre := {"ombroE": Vector3(-8, 0, 84), "ombroD": Vector3(-8, 0, -84), "cotoveloE": Vector3(4, 0, 0),
		"cotoveloD": Vector3(4, 0, 0), "cabeca": Vector3(-6, 0, 0)}
	_somar(_chaves([[0.0, {}], [1.1, cima], [1.6, cima_e], [2.1, cima_d], [2.5, cima], [3.4, abre], [4.1, {}],
		[4.8, {}]], t))
	_mais("tronco", Vector3(0, 0, 1.2 * sin(t * TAU * 9.0) * _janela(t, 1.0, 2.5, 0.2)))
	olhos = lerpf(1.0, 0.15, _janela(t, 0.8, 2.7, 0.3))


func _sacudir() -> void:
	var firme := {"quadrilE": Vector3(-14, 0, 3), "quadrilD": Vector3(-14, 0, -3), "joelhoE": Vector3(24, 0, 0),
		"joelhoD": Vector3(24, 0, 0), "tornozeloE": Vector3(-10, 0, 0), "tornozeloD": Vector3(-10, 0, 0),
		"ombroE": Vector3(0, 0, 20), "ombroD": Vector3(0, 0, -20), "cotoveloE": Vector3(-16, 0, 0),
		"cotoveloD": Vector3(-16, 0, 0), "tronco": Vector3(8, 0, 0)}
	_somar(_chaves([[0.0, {}], [0.35, firme], [2.7, firme], [3.4, {}]], t))
	var w := _janela(t, 0.3, 2.6, 0.3)
	var f := t * TAU * 5.5
	_mais("tronco", Vector3(0, 30.0 * w * sin(f), 0))
	_mais("raiz", Vector3(0, -10.0 * w * sin(f), 0))
	_mais("cabeca", Vector3(0, 24.0 * w * sin(f - 0.9) + 22.0 * sin(TAU * 7.0 * (t - 2.6)) * _janela(t, 2.6, 3.1, 0.08), 0))
	_mais("ombroE", Vector3(0, 0, 14.0 * w * sin(f + 1.2)))
	_mais("ombroD", Vector3(0, 0, -14.0 * w * sin(f + 1.2)))
	_mais("cotoveloE", Vector3(-12.0 * w * sin(f + 2.0), 0, 0))
	_mais("cotoveloD", Vector3(-12.0 * w * sin(f + 2.0), 0, 0))
	if t < 3.1:
		vel_juntas = 55.0
	olhos = lerpf(1.0, 0.2, _janela(t, 0.3, 3.1, 0.15))
	gotas = t > 0.45 and t < 2.5


func _frio(v: ArmaduraVisual) -> void:
	var maos := {"ombroE": Vector3(-62, -48, 0), "ombroD": Vector3(-62, 48, 0), "cotoveloE": Vector3(-60, 0, 0),
		"cotoveloD": Vector3(-60, 0, 0), "tronco": Vector3(10, 0, 0), "cabeca": Vector3(14, 0, 0),
		"quadrilE": Vector3(0, 0, -2), "quadrilD": Vector3(0, 0, 2)}
	var boca := {"ombroE": Vector3(-78, -40, 0), "ombroD": Vector3(-78, 40, 0), "cotoveloE": Vector3(-96, 0, 0),
		"cotoveloD": Vector3(-96, 0, 0), "tronco": Vector3(8, 0, 0), "cabeca": Vector3(10, 0, 0)}
	_somar(_chaves([[0.0, {}], [0.8, maos], [3.0, maos], [3.5, boca], [4.8, boca], [5.2, maos], [5.7, maos],
		[6.4, {}]], t))
	# esfrega: uma mão sobe enquanto a outra desce
	var w := _janela(t, 0.8, 3.0, 0.2) + _janela(t, 5.2, 5.75, 0.1)
	var f := TAU * 4.5 * t
	_mais("ombroE", Vector3(6.0 * w * sin(f), 0, 0))
	_mais("ombroD", Vector3(6.0 * w * sin(f + PI), 0, 0))
	# e treme
	_mais("tronco", Vector3(0, 0, 1.6 * sin(TAU * 13.0 * t) * _janela(t, 0.5, 6.0, 0.3)))
	if w > 0.05:
		vel_juntas = 40.0
	olhos = lerpf(1.0, 0.55, _janela(t, 0.4, 6.2, 0.4))
	var cab := _no(v, "cabeca")
	if cab:
		var de := cab.global_position + _frente(v) * 0.16 * Armadura.porte
		for quando: float in [3.65, 4.35]:
			if _uma_vez("sopro%.2f" % quando, quando):
				_mais("tronco", Vector3(4, 0, 0))
				_soprar(v, de, _frente(v) * 0.6 + Vector3.DOWN * 0.35, 0.5)


func _chuva(v: ArmaduraVisual) -> void:
	var mao := {"ombroD": Vector3(-72, -14, -6), "cotoveloD": Vector3(-12, 0, 0), "tronco": Vector3(-4, -6, 0)}
	_somar(_chaves([[0.0, {}], [1.0, mao], [5.4, mao], [6.2, {}], [6.8, {}]], t))
	var ceu := _janela(t, 0.9, 3.0, 0.4)
	_mais("cabeca", Vector3(-40, -6, 0) * ceu)
	var punho := _no(v, "punhoD")
	if punho:
		_mais("cabeca", _mirar(v, punho.global_position) * _janela(t, 2.9, 5.7, 0.4))
	# a mão vira com a palma para cima, sente as gotas e depois sacode a água
	luva = -PI * 0.5 * _janela(t, 0.6, 5.6, 0.5) + 0.45 * sin(TAU * 6.0 * (t - 4.6)) * _janela(t, 4.6, 5.3, 0.08)
	dedos = 0.0
	_mais("cotoveloD", Vector3(7.0 * (_pulso(t, 3.5, 0.12) + _pulso(t, 4.0, 0.12)), 0, 0))
	if (t > 1.5 and t < 1.62) or (t > 2.1 and t < 2.22):
		olhos = 0.1  # pingo no olho
	if t > 4.5 and t < 5.4:
		vel_juntas = 40.0


func _cochilo(v: ArmaduraVisual) -> void:
	senta = true
	var cab := Vector3.ZERO
	if t < 2.2:
		olhos = lerpf(1.0, 0.5, smoothstep(0.8, 2.2, t))
	elif t < 4.0:
		cab.x = 28.0 * smoothstep(2.2, 4.0, t)  # pescando
		olhos = lerpf(0.5, 0.1, smoothstep(2.2, 4.0, t))
	elif t < 4.25:
		cab.x = lerpf(28.0, -6.0, smoothstep(4.0, 4.2, t))  # acorda num tranco
		olhos = 1.0
		vel_juntas = 40.0
	elif t < 5.2:
		cab.x = lerpf(-6.0, 0.0, smoothstep(4.25, 5.2, t))
		olhos = lerpf(1.0, 0.6, smoothstep(4.25, 5.2, t))
	elif t < 8.0:
		cab.x = 30.0 * smoothstep(5.2, 8.0, t)
		olhos = lerpf(0.6, 0.0, smoothstep(5.2, 7.6, t))
	else:
		cab = Vector3(30.0 + 2.0 * sin(0.9 * t), 0.0, 10.0 * smoothstep(8.0, 9.5, t))
		olhos = 0.0
		_mais("tronco", Vector3(3.0 * sin(TAU * 0.22 * t), 0, 0))
		var n := "z%d" % int((t - 8.0) / 2.4)
		if not _feito.has(n):
			_feito[n] = true
			_soltar_z(v)
	fixa["cabeca"] = Vector3(cab.x - 4.0, cab.y, cab.z)


func _rabo(v: ArmaduraVisual) -> void:
	if v._rabo.is_empty():
		return
	rabo = _janela(t, 0.0, 5.6, 0.3)
	var olha := {"tronco": Vector3(6, 34, 0), "cabeca": Vector3(14, 62, 0), "raiz": Vector3(0, 8, 0)}
	_somar(_chaves([[0.0, {}], [0.9, olha], [4.5, olha], [5.2, {}], [6.4, {}]], t))
	var u := smoothstep(0.9, 4.6, t)
	giro = 2.0 * TAU * u * u * (3.0 - 2.0 * u)
	# passinhos enquanto gira
	var s := _janela(t, 1.0, 4.5, 0.3)
	var f := TAU * 2.8 * t
	_mais("quadrilE", Vector3(-24.0 * s * maxf(0.0, sin(f)), 0, 0))
	_mais("joelhoE", Vector3(44.0 * s * maxf(0.0, sin(f)), 0, 0))
	_mais("quadrilD", Vector3(-24.0 * s * maxf(0.0, sin(f + PI)), 0, 0))
	_mais("joelhoD", Vector3(44.0 * s * maxf(0.0, sin(f + PI)), 0, 0))
	_mais("tronco", Vector3(0, 0, -6.0 * s))
	bob = 0.03 * s * absf(sin(f))
	# e fica tonto
	var tonto := _janela(t, 4.6, 6.2, 0.3)
	if tonto > 0.1:
		olhar = "tonto"
	_mais("cabeca", Vector3(0, 0, 10.0 * sin(TAU * 1.2 * t) * tonto))
	_mais("tronco", Vector3(0, 0, 4.0 * sin(TAU * 1.2 * t + 1.0) * tonto))


# ------------------------------------------------------------------ no visual

## Soma a pose da animação à de pé (o ArmaduraVisual chama depois de montar a pose); devolve quanto o corpo sobe.
## Dobrando os joelhos o corpo desce o que a perna de apoio encurtou, para os pés não saírem do chão.
func aplicar(v: ArmaduraVisual) -> float:
	if soma.is_empty() and fixa.is_empty():
		return bob * Armadura.porte
	var sobe := bob
	if soma.has("_bob"):
		sobe += (soma["_bob"] as Vector3).x
	var desce := minf(_desce("E"), _desce("D"))
	for k in soma:
		if v._alvos.has(k):
			var g: Vector3 = soma[k]
			v._alvos[k] += Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z))
	for k in fixa:
		if v._alvos.has(k):
			var g: Vector3 = fixa[k]
			v._alvos[k] = Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z))
	return (sobe - desce) * Armadura.porte


func _desce(lado: String) -> float:
	var q := deg_to_rad((soma.get("quadril" + lado, Vector3.ZERO) as Vector3).x)
	var k := deg_to_rad((soma.get("joelho" + lado, Vector3.ZERO) as Vector3).x)
	return PERNA * 0.5 * (2.0 - cos(q) - cos(q + k))


## O fim do quadro, depois das chamas do visual: o jato de um pé só, as gotas e os zês do cochilo.
func depois(v: ArmaduraVisual, delta: float) -> void:
	if chama_pe > 0.03 and _chamas_pe.is_empty():
		for c in v.chamas:
			if c is MeshInstance3D and String(c.name).begins_with("chama_pe") and _debaixo_de(c, v, "tornozeloE"):
				_chamas_pe.append(c)
		_mat_pe = v.mat_chama.duplicate()
	for c in _chamas_pe:
		if not is_instance_valid(c):
			continue
		if chama_pe > 0.03:
			c.visible = true
			if c.material_override != _mat_pe:
				c.material_override = _mat_pe
		elif c.material_override == _mat_pe:
			c.material_override = null
	if _mat_pe:
		var cor := v.mat_chama.albedo_color
		_mat_pe.albedo_color = Color(cor.r, cor.g, cor.b, clampf(chama_pe * 0.6 + randf_range(-0.06, 0.06), 0.0, 1.0))
	if gotas or _gotas != null:
		_as_gotas(v)
	for i in range(_zs.size() - 1, -1, -1):
		var z: Label3D = _zs[i][0]
		var idade: float = _zs[i][1] + delta
		_zs[i][1] = idade
		if not is_instance_valid(z) or idade > 2.4 or atual != "cochilo":
			if is_instance_valid(z):
				z.queue_free()
			_zs.remove_at(i)
			continue
		z.global_position += Vector3(0.12 * sin(idade * 3.0), 0.2, 0.0) * delta * Armadura.porte
		z.scale = Vector3.ONE * lerpf(0.6, 1.3, idade / 2.4)
		z.modulate.a = 1.0 - smoothstep(1.4, 2.4, idade)


static func _debaixo_de(n: Node, v: Node, nome: String) -> bool:
	var p := n.get_parent()
	while p != null and p != v:
		if String(p.name).begins_with(nome):
			return true
		p = p.get_parent()
	return false


## Uma baforada de fumaça branca em `onde`, indo para `dir` (o sopro no cano, nas mãos, a fumaça do jato).
func _soprar(v: ArmaduraVisual, onde: Vector3, dir: Vector3, tamanho: float) -> void:
	if _fumacas.is_empty():
		for i in 2:
			var f := CPUParticles3D.new()
			f.name = "EsperaFumaca%d" % i
			f.top_level = true
			f.one_shot = true
			f.emitting = false
			f.amount = 6
			f.lifetime = 1.0
			f.explosiveness = 0.85
			f.local_coords = false
			f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			f.spread = 30.0
			f.gravity = Vector3(0.0, 0.15, 0.0)
			f.damping_min = 0.8
			f.damping_max = 1.4
			var cresce := Curve.new()
			cresce.add_point(Vector2(0.0, 0.45))
			cresce.add_point(Vector2(1.0, 1.6))
			f.scale_amount_curve = cresce
			var rampa := Gradient.new()
			rampa.set_color(0, Color(1.0, 1.0, 1.0, 0.55))
			rampa.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
			f.color_ramp = rampa
			f.mesh = _quad("res://assets/fx/kenney/smoke_04.png")
			v.add_child(f)
			_fumacas.append(f)
	var fu := _fumacas[_vez % _fumacas.size()]
	_vez += 1
	var pt := Armadura.porte * tamanho
	fu.emission_sphere_radius = 0.05 * pt
	fu.scale_amount_min = 0.14 * pt
	fu.scale_amount_max = 0.24 * pt
	fu.initial_velocity_min = dir.length() * 0.8
	fu.initial_velocity_max = dir.length() * 1.4
	fu.direction = dir.normalized() if dir.length() > 0.001 else Vector3.UP
	fu.global_transform = Transform3D(Basis.IDENTITY, onde)
	fu.restart()


func _as_gotas(v: ArmaduraVisual) -> void:
	if _gotas == null:
		_gotas = CPUParticles3D.new()
		_gotas.name = "EsperaGotas"
		_gotas.top_level = true
		_gotas.amount = 90
		_gotas.lifetime = 0.8
		_gotas.local_coords = false
		_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_gotas.direction = Vector3(0.0, 0.35, 0.0)
		_gotas.spread = 90.0
		_gotas.flatness = 0.6
		_gotas.initial_velocity_min = 2.2
		_gotas.initial_velocity_max = 3.8
		_gotas.gravity = Vector3(0.0, -9.8, 0.0)
		var rampa := Gradient.new()
		rampa.set_color(0, Color(0.72, 0.88, 1.0, 1.0))
		rampa.set_color(1, Color(0.6, 0.82, 1.0, 0.0))
		_gotas.color_ramp = rampa
		# a gota já nasce do tamanho dela (com a escala das partículas o quadro saía de um metro)
		var gota := _quad("")
		gota.size = Vector2(0.075, 0.075) * Armadura.porte
		(gota.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_gotas.mesh = gota
		v.add_child(_gotas)
	var pt := Armadura.porte
	_gotas.emission_sphere_radius = 0.28 * pt
	_gotas.scale_amount_min = 0.7
	_gotas.scale_amount_max = 1.2
	var tr := _no(v, "tronco")
	var meio := tr.global_position if tr else v.global_position + Vector3.UP * pt
	_gotas.global_transform = Transform3D(Basis.IDENTITY, meio)
	_gotas.emitting = gotas


static func _quad(textura: String) -> QuadMesh:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if textura != "" and ResourceLoader.exists(textura):
		mat.albedo_texture = load(textura)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	quad.material = mat
	return quad


## Um Z sobe da cabeça, balançando, e some (o cochilo).
func _soltar_z(v: ArmaduraVisual) -> void:
	var cab := _no(v, "cabeca")
	if cab == null:
		return
	var z := Label3D.new()
	z.text = "Z" if _rng.randf() < 0.6 else "z"
	z.font_size = 72
	z.outline_size = 14
	z.pixel_size = 0.004 * Armadura.porte
	z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	z.modulate = Color(1.0, 1.0, 1.0)
	z.outline_modulate = Color(0.16, 0.2, 0.3)
	z.no_depth_test = false
	z.top_level = true
	v.add_child(z)
	# nasce acima da cabeça (a junta fica no pescoço, e a cabeça grande escondia o Z)
	var olho := cab.global_position + Vector3.UP * 0.35 * Armadura.porte
	if v._olho_nos.get("E") is Node3D and v._olho_nos.get("D") is Node3D:
		olho = ((v._olho_nos["E"] as Node3D).global_position + (v._olho_nos["D"] as Node3D).global_position) * 0.5
	z.global_position = olho + (Vector3.UP * 0.75 - v.global_basis.x * 0.3) * Armadura.porte
	_zs.append([z, 0.0])
