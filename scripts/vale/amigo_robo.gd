class_name AmigoRobo
extends Node3D
## Um robô achado que passou a morar na base (2026-11-23, doc §144). Ninguém mais veste o corpo dele: o jeito
## dele virou um conjunto da aba Corpo (Corpo.ACHADOS), e ele vive a rotina dele.
##  - **o antigo** (robo_v1): de dia cuida da horta, senta num banco da fogueira ou fica na beira da laje
##    olhando o campo; de noite sobe com os jatos no telheiro e fica sentado na beira, olhando o céu (era o que
##    ele ia fazer no Observatório). De manhã desce.
##  - **o mergulhador** (robo_v3): mora na água mais perto da base. Fica sentado na margem com os pés de pato
##    na água, balançando as pernas, e de vez em quando entra e nada um pouco em roda (de dia).
## Os de 2026-11-28 (doc §170; acordam cada um de um jeito, AmigosNovos):
##  - **o foguista**: cuida da fogueira com a pá (de noite saem faíscas a cada cutucada), senta nos bancos ou
##    fica na beira do chão batido. De noite fica a noite toda cuidando do fogo.
##  - **o marujo**: pesca sentado na margem do riacho, ao sul da base (a linha vai da ponta da vara até a boia
##    e de vez em quando um peixe pula); às vezes senta num banco da fogueira.
##  - **o jardineiro**: rega o canteiro de plantar (com ele a horta cresce no dobro do passo, `Horta.rega`) e
##    cuida do canteiro de flores que ele plantou na frente da horta, com a flor da gruta num vaso.
##  - **o sanfoneiro**: toca sentado no toco perto da fogueira (a música vem dele), senta nos bancos ou fica na
##    beira do chão batido.
## **A festa** (com o sanfoneiro em casa, do anoitecer às 23h30, sem chuva): todos vão para a fogueira. O antigo
## e o mergulhador sentam nos bancos, o foguista cutuca o fogo, o sanfoneiro toca no toco e o marujo e o
## jardineiro dançam no tempo da música (`batida`). Depois, o antigo sobe no telhado, o mergulhador volta para
## a água e os outros cochilam nos bancos (o foguista fica cuidando do fogo).
## Todos acenam quando o robô chega perto depois de ter ido longe. São colegas: com eles na mira o tiro não
## sai (Tiro) e o scanner os conhece. Não têm colisão.
## Quem cria passa `tipo`, `armadura` e `mapa`.

const MODELOS := {"antigo": "res://assets/vale/robo_v1.glb", "mergulhador": "res://assets/vale/robo_v3.glb",
	"foguista": "res://assets/vale/amigos/foguista.glb", "marujo": "res://assets/vale/amigos/marujo.glb",
	"jardineiro": "res://assets/vale/amigos/jardineiro.glb", "sanfoneiro": "res://assets/vale/amigos/sanfoneiro.glb"}
const NOVOS := ["foguista", "marujo", "jardineiro", "sanfoneiro"]
## O que cada um dos novos faz de dia (sorteado; o que se repete sai mais vezes).
const DE_DIA := {"foguista": ["fogo", "fogo", "banco", "campo"], "marujo": ["pesca", "pesca", "pesca", "banco"],
	"jardineiro": ["rega", "rega", "flores"], "sanfoneiro": ["toco", "toco", "banco", "campo"]}
const ANDA := 0.95  # m/s
const NADA := 0.6
const TETO_CLARO := 0.8  # o canal mais claro de uma cor dos amigos (sRGB), para o sol não estourar o branco
const ACENO := 2.6  # segundos acenando
const PERTO := 9.0  # chegando a essa distância depois de ter estado longe, ele acena
const LONGE := 26.0
const SALTO := 1.4  # segundos do pulo de jato até o telhado (e de volta)
const TELHADO := Vector3(-2.6, 0.0, 0.72)  # no lugar da base: onde a bacia dele apoia, na beira do telheiro
const AFUNDA := 0.68  # nadando, os pés ficam esse tanto abaixo da lâmina (os ombros na linha da água)
const FESTA_FIM := 23.5  # a festa vai do anoitecer (`noite()`) até aqui
const BATIDA := 0.5  # segundos por tempo da valsinha da sanfona ("sanfona_loop", tools/sons_amigos.py)
const FOGO_L := Vector2(6.6, -9.2)  # a fogueira, no lugar da base (BaseLar._fogueira)
const TOCO_ALTO := 0.26
const PESCA := Vector3(0.3, 0.0, -15.15)  # a margem do riacho mais perto da base (Clareira.RIACHO), no mundo
const PESCA_FRENTE := Vector3(0.196, 0.0, -0.981)
const JUNTAS := ["raiz", "tronco", "cabeca", "quadrilE", "quadrilD", "joelhoE", "joelhoD", "tornozeloE", "tornozeloD",
	"ombroE", "ombroD", "cotoveloE", "cotoveloD", "punhoE", "punhoD"]
const SANF_VERM := Color(0.62, 0.06, 0.06)
const SANF_PEROLA := Color(0.85, 0.82, 0.74)
const SANF_PRETO := Color(0.03, 0.03, 0.035)
const SANF_BRANCO := Color(0.8, 0.8, 0.78)
const SENTADOS := ["banco", "cochilo"]

## O tempo da música da sanfona agora (em tempos de `BATIDA`), ou -1 sem música (os que dançam seguem).
static var batida := -1.0

var tipo := "antigo"
var armadura: Armadura
var mapa: Ilha
var estado := ""
var acenos := 0  # testes
var lugares := {}  # nome -> [pos dos pés (ou da bacia, sentado), para onde olha (, de onde chega)]
var nivel_agua := -INF  # o mergulhador: a altura da água onde ele mora
var roda: Array[Vector3] = []  # o mergulhador: a volta que ele dá nadando
var peixes := 0  # testes: peixes que pularam na pesca
var _cena: Node3D
var _j := {}
var _rest := {}  # a rotação de repouso de cada junta (os novos vêm com os braços um pouco abertos)
var _raiz_y := 0.42
var _pos := Vector3.ZERO
var _yaw := 0.0
var _vel := 0.0
var _fase := 0.0
var _t := 0.0
var _relogio := 0.0
var _alvo := Vector3.ZERO
var _depois := ""
var _aceno := 0.0
var _longe := true
var _susto := 0.0
var _chamas: Array[MeshInstance3D] = []
var _rng := RandomNumberGenerator.new()
var _salto_de := Vector3.ZERO
var _salto_ate := Vector3.ZERO
var _roda_i := 0
var _ultimo := ""
var _banco_p := Vector3.INF  # o assento do banco (de `Armadura.assentos`) que o antigo prefere
var _assento := Vector3.INF  # o assento que ele tomou (ou para onde vai)
var _lugar_assento: Array = []  # [pos do modelo, frente, de onde chega] desse assento
var _festa := false  # está na festa (ou indo para ela)
var _de_noite := false  # está no que faz de noite
var _novo := false
var _mao := {}  # "pa" | "vara" | "regador" -> Array[MeshInstance3D]: o que ele segura na mão direita
var _costas: Array[MeshInstance3D] = []  # a pá ou a vara presas nas costas
var _sanf_pe: Array[MeshInstance3D] = []  # a sanfona fechada no peito (em pé)
var _sanfona: Node3D  # a sanfona aberta entre as mãos, tocando (feita aqui)
var _sanf_pecas := {}
var _musica: AudioStreamPlayer3D
var _fogueira: Fogueira
var _faiscas: CPUParticles3D
var _jab := 0.0
var _gotas: CPUParticles3D
var _rega_i := 0
var _linha: MeshInstance3D
var _boia: MeshInstance3D
var _peixe: Node3D
var _peixe_t := -1.0
var _peixe_prox := 25.0
var _de_fora: Array[Node3D] = []  # o que ele trouxe para a base (o toco, o balde, as flores): some com ele
var _ponta: Node3D  # a ponta da vara (de onde sai a linha) ou o bico do regador (de onde saem as gotas)


func _ready() -> void:
	_novo = tipo in NOVOS
	_rng.seed = {"antigo": 4242, "mergulhador": 7171, "foguista": 3131, "marujo": 5353, "jardineiro": 6464, "sanfoneiro": 8686}.get(tipo, 99)
	add_to_group("amigos")
	set_meta("meio_altura", 0.6)
	_cena = (load(MODELOS[tipo]) as PackedScene).instantiate() as Node3D
	add_child(_cena)
	for n: String in JUNTAS:
		_j[n] = _cena.find_child(n, true, false)
		_rest[n] = (_j[n] as Node3D).rotation if _j[n] else Vector3.ZERO
	if _j["raiz"]:
		_raiz_y = (_j["raiz"] as Node3D).position.y
	if _novo:
		_chamas = pintar(_cena)
		_achar_objetos()
	else:
		_pintar()
	_achar_lugares()
	if _novo:
		_montar_coisas()
		var comeca: String = {"foguista": "campo", "marujo": "pesca", "jardineiro": "flores", "sanfoneiro": "campo"}[tipo]
		var l: Array = lugares[comeca]
		_pos = l[0]
		_yaw = _yaw_de(l[1])
		_parar(comeca)
		_t = _rng.randf_range(4.0, 12.0)
	elif tipo == "antigo":
		_pos = (lugares["campo"] as Array)[0]
		_yaw = _yaw_de((lugares["campo"] as Array)[1])
		_parar("campo")
	else:
		_pos = (lugares["beira"] as Array)[0]
		_yaw = _yaw_de((lugares["beira"] as Array)[1])
		_parar("beira")
	_aplicar()


func _exit_tree() -> void:
	for n in _de_fora:
		if is_instance_valid(n):
			n.queue_free()
	if tipo == "jardineiro":
		Horta.rega = 0.0
	if tipo == "sanfoneiro":
		batida = -1.0


## As placas no estilo do vale (como o robô do jogador), a chama dos jatos acesa só no pulo e o núcleo morno.
func _pintar() -> void:
	var chama := StandardMaterial3D.new()
	chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chama.albedo_color = Color(1.0, 0.62, 0.3, 0.8)
	chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	chama.cull_mode = BaseMaterial3D.CULL_DISABLED
	var calor := StandardMaterial3D.new()
	calor.albedo_color = Color(0.05, 0.03, 0.02)
	calor.emission_enabled = true
	calor.emission = Color(1.0, 0.42, 0.1)
	calor.emission_energy_multiplier = 0.5
	var cores := {}
	for mi: MeshInstance3D in _cena.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name).to_lower()
		if nome.begins_with("lamina"):
			mi.visible = false
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			if m.resource_name == "chama" or nome.begins_with("chama"):
				mi.set_surface_override_material(s, chama)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if not _chamas.has(mi):
					_chamas.append(mi)
				mi.visible = false
			elif m.resource_name == "calor":
				mi.set_surface_override_material(s, calor)
			elif ArmaduraVisual.toon and m is StandardMaterial3D and ArmaduraVisual._da_familia(m.resource_name):
				var c := (m as StandardMaterial3D).albedo_color
				if not cores.has(c.to_html()):
					var mt := ShaderMaterial.new()
					mt.shader = load("res://scripts/shaders/vale_solido.gdshader")
					mt.set_shader_parameter("cor", c)
					mt.set_shader_parameter("brilho_borda", 0.18)
					cores[c.to_html()] = mt
				mi.set_surface_override_material(s, cores[c.to_html()])


## Os modelos de 2026-11-28 (tools/vale/amigos.py): toda peça opaca e sem luz própria vira cor sólida no estilo
## do vale; a chama dos jatos fica escondida (devolvida, para acender no pulo), o núcleo fica morno e a lâmina
## some. Também usado pelo AmigosNovos nos robôs ainda dormindo. Devolve as chamas.
static func pintar(cena: Node, borda := 0.18) -> Array[MeshInstance3D]:
	var chamas: Array[MeshInstance3D] = []
	var chama := StandardMaterial3D.new()
	chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chama.albedo_color = Color(1.0, 0.62, 0.3, 0.8)
	chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	chama.cull_mode = BaseMaterial3D.CULL_DISABLED
	var calor := StandardMaterial3D.new()
	calor.albedo_color = Color(0.05, 0.03, 0.02)
	calor.emission_enabled = true
	calor.emission = Color(1.0, 0.42, 0.1)
	calor.emission_energy_multiplier = 0.5
	var cores := {}
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name).to_lower()
		if nome.begins_with("lamina"):
			mi.visible = false
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m == null:
				continue
			if m.resource_name == "chama" or nome.begins_with("chama"):
				mi.set_surface_override_material(s, chama)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if not chamas.has(mi):
					chamas.append(mi)
				mi.visible = false
			elif m.resource_name == "calor":
				mi.set_surface_override_material(s, calor)
			elif not m.emission_enabled and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
				var c := m.albedo_color
				# teto do claro: branco e palha virados para o sol passavam do limite do brilho e viravam um
				# clarão (o quepe do marujo, o chapéu do jardineiro, o cachorro)
				var mx := maxf(c.r, maxf(c.g, c.b))
				if mx > TETO_CLARO:
					c = Color(c.r * TETO_CLARO / mx, c.g * TETO_CLARO / mx, c.b * TETO_CLARO / mx, c.a)
				var chave := c.to_html()
				if not cores.has(chave):
					cores[chave] = cor_solida(c, borda)
				mi.set_surface_override_material(s, cores[chave])
	return chamas


static func cor_solida(c: Color, borda := 0.18) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = load("res://scripts/shaders/vale_solido.gdshader")
	mt.set_shader_parameter("cor", c)
	mt.set_shader_parameter("brilho_borda", borda)
	return mt


## O que os novos seguram na mão (a pá, a vara, o regador: só aparece quando usam), o que levam nas costas e a
## sanfona do peito.
func _achar_objetos() -> void:
	_ponta = _cena.find_child("ponta_vara" if tipo == "marujo" else "bico_regador", true, false) as Node3D
	for mi: MeshInstance3D in _cena.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name)
		for par: Array in [["mao_pa", "pa"], ["mao_vara", "vara"], ["mao_carretel", "vara"], ["mao_regador", "regador"]]:
			if nome.begins_with(par[0]):
				if not _mao.has(par[1]):
					_mao[par[1]] = []
				(_mao[par[1]] as Array).append(mi)
				mi.visible = false
		if nome.begins_with("pa_") or nome == "vara" or nome.begins_with("vara_") or nome.begins_with("carretel"):
			_costas.append(mi)
		if tipo == "sanfoneiro":
			for p: String in ["sanfona", "tecla", "botao", "fole", "correia"]:
				if nome.begins_with(p):
					_sanf_pe.append(mi)


# ------------------------------------------------------------------ os lugares

## O chão num ponto, com a laje da base por cima do terreno (como os robozinhos).
func _chao(x: float, z: float) -> float:
	var y := mapa.altura(x, z)
	var l: Vector3 = BaseVale.t_base.affine_inverse() * Vector3(x, y, z)
	if l.z > -5.2 and l.z < 7.2 and absf(l.x + 1.0) < 10.4:
		y = maxf(y, BaseVale.t_base.origin.y + 0.1)
		if Vector2(l.x, l.z).length() < 2.9:
			y = maxf(y, BaseVale.t_base.origin.y + 0.19)  # o estrado redondo de nascer
	return y


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, _chao(p.x, p.z), p.z)


static func _yaw_de(frente: Vector3) -> float:
	return atan2(frente.x, frente.z)


## Um ponto do lugar da base (x e z locais) no chão do mundo.
func _da_base(x: float, z: float) -> Vector3:
	return _no_chao(BaseVale.t_base * Vector3(x, 0, z))


func _achar_lugares() -> void:
	var tb := BaseVale.t_base
	var fora := (tb.basis * Vector3(0, 0, -1)).normalized()  # da base para o campo
	if tipo == "antigo":
		# na ponta do chão batido, olhando o campo
		lugares["campo"] = [_no_chao(tb * Vector3(-3.0, 0, -9.6)), fora]
		# à frente do canteiro de plantar (o de trás da horta, BaseLar._horta), cuidando das sementes achadas
		if BaseLar.horta.is_finite():
			lugares["horta"] = [_no_chao(tb * Vector3(-8.4, 0, -6.2)), fora]
		if BaseLar.fogueira.is_finite():
			# o banco da fogueira mais virado para o campo (ele gosta de olhar longe)
			var melhor := -INF
			for a: Array in Armadura.assentos:
				var p: Vector3 = a[0]
				if p.distance_to(BaseLar.fogueira) < 3.5 and (a[1] as Vector3).dot(fora) > melhor:
					melhor = (a[1] as Vector3).dot(fora)
					lugares["banco"] = [p - Vector3(0, _raiz_y - 0.045, 0), a[1], a[2]]
					_banco_p = p
		# o telhado: a bacia na beira da frente do telheiro; o pulo sai do chão à frente dela
		var beira: Vector3 = tb * Vector3(TELHADO.x, BaseLar.teto_y(TELHADO.z) + 0.075, TELHADO.z)
		lugares["telhado"] = [beira - Vector3(0, _raiz_y - 0.045, 0), fora]
		lugares["telhado_chao"] = [_no_chao(tb * Vector3(TELHADO.x, 0, -1.4)), fora]
	elif tipo == "mergulhador":
		_achar_agua()
		# de pé no campo da fogueira, na festa sem banco vago
		lugares["campo"] = [_da_base(FOGO_L.x - 2.3, FOGO_L.y - 2.6), fora]
	else:
		_lugares_novos(fora)


## Os lugares dos de 2026-11-28, em volta da fogueira (FOGO_L, no lugar da base: os bancos ficam dos lados e
## atrás, o lado do campo é livre) e da horta.
func _lugares_novos(fora: Vector3) -> void:
	var tb := BaseVale.t_base
	var fogo := BaseLar.fogueira if BaseLar.fogueira.is_finite() else _da_base(FOGO_L.x, FOGO_L.y)
	var ao_fogo := func(angulo: float, raio: float) -> Vector3:
		return _da_base(FOGO_L.x + cos(angulo) * raio, FOGO_L.y + sin(angulo) * raio)
	var olhando := func(de: Vector3, para: Vector3) -> Vector3:
		var d := para - de
		d.y = 0.0
		return d.normalized() if d.length() > 0.01 else fora
	match tipo:
		"foguista":
			# de pé na beira das pedras, do lado do campo à esquerda de quem olha da base, cutucando o fogo
			var p: Vector3 = ao_fogo.call(-PI * 0.5 - 0.7, 1.12)
			lugares["fogo"] = [p, olhando.call(p, fogo)]
			lugares["campo"] = [_da_base(1.2, -10.6), fora]
		"sanfoneiro":
			# no toco, do lado do campo à direita, virado para a roda e para quem chega do campo
			var p: Vector3 = ao_fogo.call(-PI * 0.5 + 0.85, 2.35)
			var f: Vector3 = (olhando.call(p, fogo) as Vector3).lerp(fora, 0.35).normalized()
			lugares["toco"] = [p, f, _no_chao(p + f * 0.45)]
			lugares["campo"] = [_da_base(3.6, -11.2), fora.rotated(Vector3.UP, -0.4)]
		"marujo":
			var p := _no_chao(PESCA)
			lugares["pesca"] = [p, PESCA_FRENTE]
			# dançando na festa: no campo à frente da fogueira, de frente para o jardineiro e um pouco para o fogo
			var d: Vector3 = _da_base(FOGO_L.x - 0.95, FOGO_L.y - 3.0)
			var para_j: Vector3 = olhando.call(d, _da_base(FOGO_L.x + 0.95, FOGO_L.y - 3.2))
			lugares["danca"] = [d, para_j.lerp(olhando.call(d, fogo), 0.3).normalized()]
		"jardineiro":
			var d: Vector3 = _da_base(FOGO_L.x + 0.95, FOGO_L.y - 3.2)
			var para_m: Vector3 = olhando.call(d, _da_base(FOGO_L.x - 0.95, FOGO_L.y - 3.0))
			lugares["danca"] = [d, para_m.lerp(olhando.call(d, fogo), 0.3).normalized()]
			# agachado na frente do canteiro de flores (que ele plantou na frente da horta)
			lugares["flores"] = [_da_base(-8.4, -11.75), fora]
	# de pé no chão batido, quando não há banco vago
	if not lugares.has("campo"):
		lugares["campo"] = [_da_base(-0.6 if tipo == "marujo" else 2.4, -10.9), fora]


## O ponto de regar `i` (0 a 3): atrás de uma cova do canteiro de plantar (do lado da base), de frente para ela.
## As covas do meio ficam com o antigo (o lugar "horta" dele).
func _ponto_rega(i: int) -> Array:
	var covas := [0, 2, 6, 8]
	var tb := BaseVale.t_base
	var fora := (tb.basis * Vector3(0, 0, -1)).normalized()
	if BaseLar.horta_vagas.size() < 9:
		return [_da_base(-8.4 + (i - 1.5) * 1.2, -6.2), fora]
	var v: Vector3 = BaseLar.horta_vagas[covas[i % 4]]
	return [_no_chao(v - fora * 0.95), fora]


## A água mais perto da base (o mergulhador mora ali): o ponto na areia seca da beira do lado da base onde ele
## senta, de frente para a água com os pés de pato dentro (a prainha sem capim, Clareira.CLAROS, deixa ver ele
## de lá), e uma volta de nado onde a água é funda o bastante.
func _achar_agua() -> void:
	var b := BaseVale.t_base.origin
	var w_pt := Vector3.INF
	# no vale é a lagoa da clareira (do lado da base ela tem uma prainha sem capim, Clareira.CLAROS); em outro
	# mapa, a água funda mais perto
	var lagoa := Vector3(Clareira.LAGOA.x, 0, Clareira.LAGOA.y)
	var na_lagoa := mapa.agua(lagoa.x, lagoa.z) - mapa.altura(lagoa.x, lagoa.z) > 1.2 and Vector2(lagoa.x - b.x, lagoa.z - b.z).length() < 150.0
	if na_lagoa:
		w_pt = Vector3(lagoa.x, mapa.agua(lagoa.x, lagoa.z), lagoa.z)
	for r in range(8, 400 if not na_lagoa else 0, 2):
		var fundo := 1.2
		for k in 90:
			var a := k * TAU / 90.0
			var x := b.x + cos(a) * r
			var z := b.z + sin(a) * r
			var w := mapa.agua(x, z)
			var f := w - mapa.altura(x, z)
			if f > fundo:
				fundo = f
				w_pt = Vector3(x, w, z)
		if w_pt.is_finite():
			break
	if not w_pt.is_finite():
		lugares["beira"] = [_no_chao(b + Vector3(3, 0, -6)), Vector3(0, 0, -1)]
		return
	nivel_agua = w_pt.y
	var para_base := Vector3(b.x - w_pt.x, 0, b.z - w_pt.z).normalized()
	var p := w_pt
	for i in 60:
		p += para_base * 0.25
		if mapa.agua(p.x, p.z) < mapa.altura(p.x, p.z) + 0.02:
			break
	# da linha da água um pouco para fora, onde a areia já está seca: ele senta ali de frente para a água, com
	# as pernas descendo a rampa e os pés de pato dentro (sentado no raso de frente para a base, a rampa subia
	# na frente dele e as pernas e o corpo ficavam enfiados na areia, só a cabeça de fora)
	var seco := p
	for i in 20:
		if mapa.altura(seco.x, seco.z) >= nivel_agua + 0.05:
			break
		seco += para_base * 0.05
	lugares["beira"] = [Vector3(seco.x, mapa.altura(seco.x, seco.z), seco.z), -para_base]
	lugares["entrada"] = [Vector3(w_pt.x, nivel_agua - AFUNDA, w_pt.z), -para_base]
	# a volta de nado: em roda, onde der fundo em todos os pontos (na lagoa, do lado dele)
	var centro := w_pt + para_base * 3.0 if na_lagoa else w_pt - para_base * 2.6
	for raio: float in [2.4, 1.8, 1.2]:
		var pts: Array[Vector3] = []
		for k in 10:
			var a := k * TAU / 10.0
			var q := centro + Vector3(cos(a), 0, sin(a)) * raio
			if mapa.agua(q.x, q.z) - mapa.altura(q.x, q.z) < 0.9:
				pts.clear()
				break
			pts.append(Vector3(q.x, nivel_agua - AFUNDA, q.z))
		if not pts.is_empty():
			roda = pts
			lugares["entrada"] = [pts[0], -para_base]
			break


# ------------------------------------------------------------------ as coisas que os novos trazem

func _mat(c: Color) -> ShaderMaterial:
	return cor_solida(c)


func _peca(pai: Node3D, malha: Mesh, cor: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat(cor)
	mi.position = pos
	pai.add_child(mi)
	return mi


func _cilindro(r_cima: float, r_baixo: float, alto: float, lados := 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_cima
	c.bottom_radius = r_baixo
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	return c


func _caixa(tam: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	return b


func _bola(r: float, achata := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * achata
	s.radial_segments = 10
	s.rings = 5
	return s


## O toco do sanfoneiro, o balde e a linha do marujo, as faíscas do foguista, o regador e as flores do
## jardineiro. Ficam no mundo (filhos do vale), fora do robô.
func _montar_coisas() -> void:
	var mundo := get_parent() as Node3D
	match tipo:
		"foguista":
			_faiscas = CPUParticles3D.new()
			_faiscas.emitting = false
			_faiscas.one_shot = true
			_faiscas.amount = 16
			_faiscas.lifetime = 1.1
			_faiscas.explosiveness = 0.85
			_faiscas.direction = Vector3.UP
			_faiscas.spread = 32.0
			_faiscas.initial_velocity_min = 1.4
			_faiscas.initial_velocity_max = 3.2
			_faiscas.gravity = Vector3(0, -1.2, 0)
			_faiscas.scale_amount_min = 0.5
			_faiscas.scale_amount_max = 1.0
			var faisca := _bola(0.022)
			var mf := StandardMaterial3D.new()
			mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mf.albedo_color = Color(1.0, 0.62, 0.18)
			faisca.material = mf
			_faiscas.mesh = faisca
			mundo.add_child.call_deferred(_faiscas)
			_de_fora.append(_faiscas)
			if BaseLar.fogueira.is_finite():
				_faiscas.position = BaseLar.fogueira + Vector3(0, 0.35, 0)
		"sanfoneiro":
			var toco := Node3D.new()
			toco.name = "TocoDoSanfoneiro"
			var l: Array = lugares["toco"]
			toco.position = l[0]
			_peca(toco, _cilindro(0.19, 0.23, TOCO_ALTO, 14), Color(0.33, 0.21, 0.12), Vector3(0, TOCO_ALTO * 0.5, 0))
			_peca(toco, _cilindro(0.175, 0.175, 0.012, 14), Color(0.62, 0.47, 0.3), Vector3(0, TOCO_ALTO + 0.004, 0))
			mundo.add_child.call_deferred(toco)
			_de_fora.append(toco)
			_montar_sanfona()
		"marujo":
			var l: Array = lugares["pesca"]
			var p: Vector3 = l[0]
			var f: Vector3 = l[1]
			var lado := Vector3(f.z, 0, -f.x)
			var balde := Node3D.new()
			balde.name = "BaldeDoMarujo"
			balde.position = _no_chao(p - lado * 0.5 + f * 0.05)
			_peca(balde, _cilindro(0.11, 0.09, 0.2, 14), Color(0.45, 0.47, 0.5), Vector3(0, 0.1, 0))
			_peca(balde, _cilindro(0.095, 0.095, 0.01, 14), Color(0.12, 0.3, 0.38), Vector3(0, 0.17, 0))
			mundo.add_child.call_deferred(balde)
			_de_fora.append(balde)
			_linha = MeshInstance3D.new()
			_linha.mesh = _cilindro(0.0035, 0.0035, 1.0, 4)
			_linha.material_override = _mat(Color(0.9, 0.9, 0.88))
			_linha.top_level = true
			_linha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_linha)
			_boia = MeshInstance3D.new()
			_boia.mesh = _bola(0.035)
			_boia.material_override = _mat(Color(0.85, 0.12, 0.1))
			_boia.top_level = true
			add_child(_boia)
			_peixe = Node3D.new()
			_peixe.top_level = true
			var corpo := _peca(_peixe, _bola(0.05, 1.0), Color(0.62, 0.66, 0.7))
			corpo.scale = Vector3(0.45, 0.7, 1.6)
			var rabo := _peca(_peixe, _caixa(Vector3(0.01, 0.07, 0.05)), Color(0.85, 0.55, 0.25), Vector3(0, 0, -0.09))
			rabo.rotation.x = 0.3
			_peixe.visible = false
			add_child(_peixe)
		"jardineiro":
			Horta.rega = 1.0
			_gotas = CPUParticles3D.new()
			_gotas.emitting = false
			_gotas.amount = 40
			_gotas.lifetime = 0.55
			_gotas.direction = Vector3.DOWN
			_gotas.spread = 12.0
			_gotas.initial_velocity_min = 0.3
			_gotas.initial_velocity_max = 0.7
			_gotas.gravity = Vector3(0, -9.0, 0)
			_gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			_gotas.emission_sphere_radius = 0.02
			var gota := _bola(0.012, 1.6)
			var mg := StandardMaterial3D.new()
			mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mg.albedo_color = Color(0.7, 0.88, 1.0)
			gota.material = mg
			_gotas.mesh = gota
			_gotas.top_level = true
			add_child(_gotas)
			_canteiro_de_flores(mundo)


## O canteiro de flores que o jardineiro plantou na frente da horta (nove flores de cores alegres) e, no canto,
## o vaso com a flor azul da gruta, que brilha um pouco de noite.
func _canteiro_de_flores(mundo: Node3D) -> void:
	var raiz := Node3D.new()
	raiz.name = "FloresDoJardineiro"
	mundo.add_child.call_deferred(raiz)
	_de_fora.append(raiz)
	var cores := [Color(1.0, 0.5, 0.3), Color(1.0, 0.85, 0.2), Color(0.9, 0.4, 0.8), Color(1.0, 0.95, 0.95), Color(0.95, 0.3, 0.35)]
	var caule := _cilindro(0.008, 0.01, 1.0, 5)
	var folha := _bola(0.035, 0.35)
	var flor := _bola(0.055, 0.6)
	var miolo := _bola(0.022, 0.8)
	for i in 9:
		var p := _da_base(-10.4 + i * 0.5, -12.45 + 0.08 * sin(i * 2.3))
		var alto := 0.24 + 0.08 * absf(sin(i * 1.7))
		var f := Node3D.new()
		f.position = p
		f.rotation.y = i * 1.3
		raiz.add_child(f)
		var c := _peca(f, caule, Color(0.28, 0.5, 0.2), Vector3(0, alto * 0.5, 0))
		c.scale = Vector3(1, alto, 1)
		for s: float in [-1.0, 1.0]:
			var fo := _peca(f, folha, Color(0.3, 0.56, 0.22), Vector3(s * 0.035, alto * 0.35, 0))
			fo.rotation.z = s * 0.5
		var cab := _peca(f, flor, cores[i % cores.size()], Vector3(0, alto, 0))
		cab.rotation.x = 0.35
		_peca(f, miolo, Color(1.0, 0.8, 0.25), Vector3(0, alto + 0.022, 0.012))
	# o vaso da flor da gruta, no canto do canteiro do lado da fogueira
	var vaso := Node3D.new()
	vaso.position = _da_base(-5.75, -12.3)
	raiz.add_child(vaso)
	_peca(vaso, _cilindro(0.075, 0.055, 0.12, 14), Color(0.25, 0.42, 0.75), Vector3(0, 0.06, 0))
	_peca(vaso, _cilindro(0.068, 0.068, 0.01, 14), Color(0.18, 0.12, 0.07), Vector3(0, 0.115, 0))
	var hc := _peca(vaso, caule, Color(0.28, 0.5, 0.2), Vector3(0, 0.18, 0))
	hc.scale = Vector3(1, 0.13, 1)
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.4, 0.7, 1.0)
	azul.emission_enabled = true
	azul.emission = Color(0.35, 0.65, 1.0)
	azul.emission_energy_multiplier = 0.8
	for k in 5:
		var a := k * TAU / 5.0
		var pe := MeshInstance3D.new()
		pe.mesh = _bola(0.026, 0.4)
		pe.material_override = azul
		pe.position = Vector3(cos(a) * 0.028, 0.255, sin(a) * 0.028)
		pe.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		vaso.add_child(pe)


## A sanfona aberta, de peças soltas: o teclado (na mão direita), os baixos (na esquerda) e as dobras do fole no
## meio, postas em `_sanfona_nas_maos` a cada quadro entre as duas mãos.
func _montar_sanfona() -> void:
	_sanfona = Node3D.new()
	_sanfona.name = "SanfonaAberta"
	_sanfona.top_level = true
	_sanfona.visible = false
	add_child(_sanfona)
	for lado: String in ["teclado", "baixos"]:
		var caixa := Node3D.new()
		_sanfona.add_child(caixa)
		_peca(caixa, _caixa(Vector3(0.07, 0.22, 0.09)), SANF_VERM)
		if lado == "teclado":
			for k in 7:
				_peca(caixa, _caixa(Vector3(0.05, 0.02, 0.008)), SANF_PEROLA, Vector3(0, -0.08 + k * 0.026, 0.048))
		else:
			for k in 4:
				for j in 2:
					var b := _peca(caixa, _cilindro(0.008, 0.008, 0.01, 8), SANF_PEROLA, Vector3(-0.012 + j * 0.024, -0.06 + k * 0.04, 0.048))
					b.rotation.x = PI * 0.5
		_sanf_pecas[lado] = caixa
	var dobras: Array[MeshInstance3D] = []
	for k in 7:
		dobras.append(_peca(_sanfona, _caixa(Vector3(1, 0.2, 0.085)), SANF_PRETO if k % 2 == 0 else SANF_BRANCO))
	_sanf_pecas["fole"] = dobras


# ------------------------------------------------------------------ a rotina

static func noite() -> bool:
	return Tablet.hora >= 19.3 or Tablet.hora < 5.6


## Hora da festa na fogueira: o sanfoneiro em casa, do anoitecer às 23h30, sem chuva (a fogueira acesa).
static func festa_agora(arvore: SceneTree) -> bool:
	if Tablet.hora < 19.3 or Tablet.hora >= FESTA_FIM or not BaseLar.fogueira.is_finite():
		return false
	if CicloDia.atual and CicloDia.atual.chuva >= Fogueira.CHUVA_APAGA:
		return false
	for n in arvore.get_nodes_in_group("amigos"):
		if n is AmigoRobo and (n as AmigoRobo).tipo == "sanfoneiro":
			return true
	return false


## Fica fazendo `o_que` ali por um tempo.
func _parar(o_que: String) -> void:
	estado = o_que
	_vel = 0.0
	_ultimo = o_que
	match o_que:
		"telhado":
			_t = 9999.0
		"nadando":
			_t = _rng.randf_range(22.0, 34.0)
		_:
			_t = _rng.randf_range(24.0, 48.0)


func _andar_para(p: Vector3, depois: String) -> void:
	_alvo = p
	_depois = depois
	estado = "andando"


## Vai para o lugar `o_que` (pelo ponto de chegada dele, se tiver).
func _ir(o_que: String) -> void:
	if not lugares.has(o_que):
		o_que = "campo"
	var l: Array = lugares[o_que]
	_andar_para(l[2] if l.size() > 2 else l[0], o_que)


## O robô do jogador está sentado no assento do banco que o antigo usa?
func _banco_do_jogador() -> bool:
	return armadura != null and _banco_p.is_finite() and armadura.assento_atual().distance_to(_banco_p) < 0.35


## Algum robô achado está sentado no assento `p` de `Armadura.assentos`? (o jogador não senta em cima dele)
static func assento_tomado(arvore: SceneTree, p: Vector3) -> bool:
	for n in arvore.get_nodes_in_group("amigos"):
		var a := n as AmigoRobo
		if a != null and a.estado in SENTADOS and a._assento.is_finite() and a._assento.distance_to(p) < 0.35:
			return true
	return false


## Um amigo do tipo `t` está no canteiro de plantar ou indo para ele? O antigo cuida das covas do meio e o
## jardineiro rega as das pontas andando ao longo do canteiro, por onde o antigo fica agachado: os dois ali juntos
## se trombavam, então um só vai para lá quando o outro não está.
func horta_ocupada(t: String) -> bool:
	for n in get_tree().get_nodes_in_group("amigos"):
		var o := n as AmigoRobo
		if o == null or o == self or o.tipo != t:
			continue
		var o_que := o._depois if o.estado == "andando" else o.estado
		if o_que in ["horta", "rega"]:
			return true
	return false


## Um assento vago dos bancos da fogueira (nem o do robô do jogador, nem o de um robozinho, nem o que outro amigo
## tomou ou para onde vai). Com `preferido`, esse se estiver vago. [] se não houver.
func _assento_vago(preferido := Vector3.INF) -> Array:
	var vagos: Array = []
	for a: Array in Armadura.assentos:
		var p: Vector3 = a[0]
		if not BaseLar.fogueira.is_finite() or p.distance_to(BaseLar.fogueira) > 3.5:
			continue
		if armadura and armadura.assento_atual().distance_to(p) < 0.35:
			continue
		if MiniRobos.lugar_ocupado(p):
			continue
		var tomado := false
		for n in get_tree().get_nodes_in_group("amigos"):
			var o := n as AmigoRobo
			if o != null and o != self and o._assento.is_finite() and o._assento.distance_to(p) < 0.35:
				tomado = true
				break
		if not tomado:
			vagos.append(a)
	if vagos.is_empty():
		return []
	if preferido.is_finite():
		for a: Array in vagos:
			if (a[0] as Vector3).distance_to(preferido) < 0.35:
				return a
	return vagos[_rng.randi() % vagos.size()]


## Vai sentar num banco vago da fogueira (`o_que` é "banco" ou "cochilo"); sem banco vago, fica de pé no campo.
func _ir_assento(o_que: String, preferido := Vector3.INF) -> void:
	var a := _assento_vago(preferido)
	if a.is_empty():
		_assento = Vector3.INF
		_lugar_assento = []
		_ir("campo")
		return
	_assento = a[0]
	_lugar_assento = [(a[0] as Vector3) - Vector3(0, _raiz_y - 0.045, 0), a[1], a[2]]
	_andar_para(a[2], o_que)


## Chegou ao assento: senta, se o robô do jogador não tiver sentado ali enquanto ele vinha.
func _sentar(o_que: String) -> bool:
	if _lugar_assento.is_empty() or (armadura and armadura.assento_atual().distance_to(_assento) < 0.35):
		_assento = Vector3.INF
		_lugar_assento = []
		return false
	_pos = _lugar_assento[0]
	_yaw = _yaw_de(_lugar_assento[1])
	_parar(o_que)
	return true


## Levanta do assento (para a frente dele) e o deixa vago.
func _levantar() -> void:
	if estado in SENTADOS and _lugar_assento.size() > 2:
		_pos = _lugar_assento[2]
	_assento = Vector3.INF
	_lugar_assento = []


## O que o antigo faz agora: na festa, o banco dele; de noite o telhado; de dia uma das três coisas, sem
## repetir a última.
func _proximo_antigo() -> void:
	_festa = festa_agora(get_tree())
	if _festa:
		_ir_assento("banco", _banco_p)
		return
	if noite():
		_andar_para((lugares["telhado_chao"] as Array)[0], "pulo_sobe")
		return
	var opcoes: Array = []
	for o: String in ["horta", "campo", "banco"]:
		if lugares.has(o) and o != _ultimo and not (o == "banco" and _banco_do_jogador()) \
				and not (o == "horta" and horta_ocupada("jardineiro")):
			opcoes.append(o)
	if opcoes.is_empty():
		opcoes.append("campo")
	var o_que: String = opcoes[_rng.randi() % opcoes.size()]
	if o_que == "banco":
		_ir_assento("banco", _banco_p)
	else:
		_andar_para((lugares[o_que] as Array)[0], o_que)


## O que um dos novos faz agora: a festa, a noite ou uma das coisas do dia dele (sem repetir a última).
func _proximo_novo() -> void:
	_festa = festa_agora(get_tree())
	_de_noite = noite()
	if _festa:
		match tipo:
			"foguista": _ir("fogo")
			"sanfoneiro": _ir("toco")
			_: _ir("danca")
		return
	if _de_noite:
		if tipo == "foguista":
			_ir("fogo")  # cuida do fogo a noite toda
		else:
			_ir_assento("cochilo")
		return
	var opcoes: Array = DE_DIA[tipo]
	var o: String = opcoes[_rng.randi() % opcoes.size()]
	if o == _ultimo:
		o = opcoes[_rng.randi() % opcoes.size()]
	if o == "rega" and horta_ocupada("antigo"):
		o = "flores"  # o antigo está nas covas: cuida das flores e rega depois
	match o:
		"banco":
			_ir_assento("banco")
		"rega":
			_rega_i = 0
			_andar_para((_ponto_rega(0) as Array)[0], "rega")
		_:
			_ir(o)


func _process(delta: float) -> void:
	if armadura == null or get_tree().paused:
		return
	_relogio += delta
	var d := armadura.global_position.distance_to(global_position)
	if d > LONGE:
		_longe = true
	elif _longe and d < PERTO and not armadura.em_pane:
		_longe = false
		_aceno = ACENO
		acenos += 1
	_aceno = maxf(0.0, _aceno - delta)
	_susto = maxf(0.0, _susto - delta)
	_t -= delta
	if tipo == "antigo":
		_rotina_antigo(delta)
	elif tipo == "mergulhador":
		_rotina_mergulhador(delta)
	else:
		_rotina_novo(delta)
	_aplicar()
	if _novo:
		_coisas_da_rotina(delta)


func _rotina_antigo(delta: float) -> void:
	match estado:
		"andando":
			if _aceno <= 0.0 and _passo(delta, ANDA):
				match _depois:
					"banco":
						if not _sentar("banco"):
							# o robô do jogador sentou ali enquanto ele vinha: vai para outro canto
							_ultimo = "banco"
							_proximo_antigo()
					"pulo_sobe":
						_salto_de = _pos
						_salto_ate = (lugares["telhado"] as Array)[0]
						_yaw = _yaw_de((lugares["telhado"] as Array)[1])
						estado = "pulo_sobe"
						_t = SALTO
					_:
						_yaw = _yaw_de((lugares[_depois] as Array)[1])
						_parar(_depois)
		"pulo_sobe", "pulo_desce":
			var f := clampf(1.0 - _t / SALTO, 0.0, 1.0)
			var g := smoothstep(0.0, 1.0, f)
			_pos = _salto_de.lerp(_salto_ate, g) + Vector3(0, sin(f * PI) * 1.1, 0)
			if _t <= 0.0:
				_pos = _salto_ate
				if estado == "pulo_sobe":
					_parar("telhado")
				else:
					_parar("campo")
					_t = 2.0
		"telhado":
			if not noite() or festa_agora(get_tree()):
				_salto_de = _pos
				_salto_ate = (lugares["telhado_chao"] as Array)[0]
				estado = "pulo_desce"
				_t = SALTO
		_:
			var festa := festa_agora(get_tree())
			if festa != _festa or (not festa and noite()) or (not _festa and _t <= 0.0):
				_levantar()
				_proximo_antigo()


func _rotina_mergulhador(delta: float) -> void:
	var festa := festa_agora(get_tree())
	if festa != _festa and estado != "andando":
		_festa = festa
		if festa:
			if estado == "nadando":
				_andar_para((lugares["beira"] as Array)[0], "beira")  # sai da água primeiro
				_festa = false
			else:
				_ir_assento("banco")
		else:
			_levantar()
			_andar_para((lugares["beira"] as Array)[0], "beira")
		return
	match estado:
		"beira":
			if _t <= 0.0:
				if roda.is_empty() or noite():
					_parar("beira")
				else:
					_pos = _no_chao(_pos)
					_andar_para((lugares["entrada"] as Array)[0], "nadar")
		"andando":
			if _aceno <= 0.0 and _passo(delta, ANDA * 0.8 if _na_agua() else ANDA):
				if _depois == "nadar":
					_roda_i = 0
					_parar("nadando")
				elif _depois == "banco":
					if not _sentar("banco"):
						_ir_assento("banco")
				elif _depois == "campo":
					_parar("campo")
				else:
					_pos = (lugares["beira"] as Array)[0]
					_yaw = _yaw_de((lugares["beira"] as Array)[1])
					_parar("beira")
		"nadando":
			if _t <= 0.0:
				_andar_para((lugares["beira"] as Array)[0], "beira")
			elif _aceno <= 0.0:
				_alvo = roda[_roda_i]
				if _passo(delta, NADA):
					_roda_i = (_roda_i + 1) % roda.size()


func _rotina_novo(delta: float) -> void:
	var festa := festa_agora(get_tree())
	match estado:
		"andando":
			if _aceno <= 0.0 and _passo(delta, ANDA):
				_chegou()
		"rega":
			if festa or noite():
				_proximo_novo()
			elif _t <= 0.0:
				_rega_i += 1
				if _rega_i >= 4:
					_proximo_novo()
				else:
					_andar_para((_ponto_rega(_rega_i) as Array)[0], "rega")
		_:
			if festa != _festa or noite() != _de_noite or (not _festa and not _de_noite and _t <= 0.0):
				_levantar()
				_proximo_novo()


func _chegou() -> void:
	match _depois:
		"banco", "cochilo":
			if not _sentar(_depois):
				_ultimo = _depois
				_proximo_novo()
		"rega":
			_yaw = _yaw_de((_ponto_rega(_rega_i) as Array)[1])
			_parar("rega")
			_t = _rng.randf_range(4.5, 6.5)
		_:
			var l: Array = lugares[_depois]
			_pos = l[0]
			_yaw = _yaw_de(l[1])
			_parar(_depois)


## Os pés dele estão na água funda (nadando)?
func _na_agua() -> bool:
	return nivel_agua > -INF and _pos.y < nivel_agua - AFUNDA + 0.1


## Um passo para o alvo. Devolve true ao chegar.
func _passo(delta: float, rapidez: float) -> bool:
	var para := Vector3(_alvo.x - _pos.x, 0, _alvo.z - _pos.z)
	var dist := para.length()
	if dist < 0.12:
		_vel = 0.0
		return true
	_vel = move_toward(_vel, rapidez, delta * 2.5)
	var dir := para / dist
	_yaw = lerp_angle(_yaw, _yaw_de(dir), 1.0 - exp(-6.0 * delta))
	_pos += dir * minf(dist, _vel * delta)
	var chao := _chao(_pos.x, _pos.z)
	if nivel_agua > -INF and tipo == "mergulhador":
		_pos.y = maxf(chao, nivel_agua - AFUNDA)  # entra andando até boiar
	else:
		_pos.y = chao
	return false


# ------------------------------------------------------------------ as poses

func _g(nome: String, x: float, y := 0.0, z := 0.0) -> void:
	var no := _j.get(nome) as Node3D
	if no:
		no.rotation = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))


## Dobra o pulso para a frente (`graus` > 0 aponta o que a mão segura para baixo). O punho fica dentro da luva,
## que vem girada 90° em y: o eixo dele que dobra para a frente é o z (com sinal trocado na mão direita).
func _pulso(lado: String, graus: float) -> void:
	var no := _j.get("punho" + lado) as Node3D
	if no:
		no.rotation = Vector3(0, 0, deg_to_rad(-graus if lado == "D" else graus))


func _aplicar() -> void:
	for n: String in JUNTAS:
		var no := _j[n] as Node3D
		if no:
			no.rotation = _rest[n] if (_novo or n.begins_with("punho")) else Vector3.ZERO
	var raiz := _j["raiz"] as Node3D
	if raiz:
		raiz.position.y = _raiz_y
	var t := _relogio
	var jato := false
	# para acenar ele levanta da horta e vira para quem chegou (sentado, só vira a cabeça)
	var pose := estado
	if _aceno > 0.0 and estado in ["horta", "flores", "rega", "fogo"]:
		pose = "de_pe"
	match pose:
		"andando":
			if _na_agua():
				_pose_nado(t)
			else:
				_pose_passo()
		"horta", "flores":
			# agachado cuidando dos canteiros
			_g("quadrilE", -55, 0, 4)
			_g("quadrilD", -55, 0, -4)
			_g("joelhoE", 85)
			_g("joelhoD", 85)
			if raiz:
				raiz.position.y = _raiz_y - 0.13
			_g("tronco", 28 + sin(t * 0.9) * 3.0)
			_g("cabeca", 18)
			_g("ombroE", -58 + sin(t * 3.1) * 14.0, 0, 8)
			_g("ombroD", -52 + sin(t * 2.6 + 1.3) * 14.0, 0, -8)
			_g("cotoveloE", -35)
			_g("cotoveloD", -35)
		"de_pe":
			_g("tronco", sin(t * 1.5) * 1.5)
		"campo":
			# de pé na ponta do chão batido, olhando o campo, com as mãos para trás
			_g("tronco", sin(t * 1.5) * 1.5)
			_g("cabeca", -6 + sin(t * 0.37) * 4.0, sin(t * 0.21) * 22.0)
			_g("ombroE", 16, 0, -6)
			_g("ombroD", 16, 0, 6)
			_g("cotoveloE", -28)
			_g("cotoveloD", -28)
		"banco":
			_pose_cadeira()
			_g("ombroE", -28, 0, -6)
			_g("ombroD", -28, 0, 6)
			_g("cotoveloE", -42)
			_g("cotoveloD", -42)
			_g("cabeca", 8 + sin(t * 0.3) * 4.0, sin(t * 0.17) * 18.0)
			if _festa:
				# na festa: a cabeça no tempo da música e as pernas balançando
				var b := batida if batida >= 0.0 else t / BATIDA
				_g("cabeca", 4 + absf(sin(b * PI)) * 6.0, sin(b * PI / 3.0) * 10.0)
				_g("joelhoE", 80 + sin(b * PI) * 10.0)
				_g("joelhoD", 80 - sin(b * PI) * 10.0)
		"cochilo":
			# cochilando no banco: a cabeça caída, as mãos no colo, respirando devagar
			_pose_cadeira()
			_g("tronco", 10 + sin(t * 0.8) * 2.0)
			_g("cabeca", 30 + sin(t * 0.8 + 0.6) * 3.0, 0, 8)
			_g("ombroE", -26, 0, -4)
			_g("ombroD", -26, 0, 4)
			_g("cotoveloE", -44)
			_g("cotoveloD", -44)
		"telhado":
			# na beira do telheiro, apoiado nas mãos para trás, olhando o céu; as pernas balançam devagar
			_pose_cadeira()
			_g("joelhoE", 84 + sin(t * 0.9) * 7.0)
			_g("joelhoD", 84 + sin(t * 0.9 + PI) * 7.0)
			_g("tronco", -12)
			_g("cabeca", -32 + sin(t * 0.23) * 5.0, sin(t * 0.13) * 20.0)
			_g("ombroE", 42, 0, 10)
			_g("ombroD", 42, 0, -10)
		"pulo_sobe", "pulo_desce":
			jato = true
			_g("quadrilE", -24)
			_g("quadrilD", -18)
			_g("joelhoE", 34)
			_g("joelhoD", 26)
			_g("ombroE", -10, 0, 32)
			_g("ombroD", -10, 0, -32)
		"beira":
			# sentado na areia seca da beira, de frente para a água: as pernas descem a rampa e os pés de pato
			# balançam dentro d'água, devagar; apoiado nas mãos para trás
			if raiz:
				raiz.position.y = _raiz_y - 0.28
			_g("quadrilE", -64 + sin(t * 1.6) * 9.0, 0, 5)
			_g("quadrilD", -64 + sin(t * 1.6 + PI) * 9.0, 0, -5)
			_g("joelhoE", 22 + sin(t * 1.6 + 0.6) * 8.0)
			_g("joelhoD", 22 + sin(t * 1.6 + PI + 0.6) * 8.0)
			_g("tronco", -6)
			_g("cabeca", 10 + sin(t * 0.4) * 4.0, sin(t * 0.19) * 24.0)
			_g("ombroE", 34, 0, 12)
			_g("ombroD", 34, 0, -12)
		"nadando":
			_pose_nado(t)
		"fogo":
			_pose_fogo(t, raiz)
		"pesca":
			_pose_pesca(t, raiz)
		"rega":
			_g("tronco", 10)
			_g("cabeca", 22 + sin(t * 0.7) * 3.0)
			_g("ombroD", -16 + sin(t * 1.3) * 3.0, 0, -10)
			_g("cotoveloD", -6)
			_pulso("D", 62)
			_g("ombroE", 6, 0, 8)
			_g("cotoveloE", -20)
		"toco":
			_pose_toco(t, raiz)
		"danca":
			_pose_danca(t, raiz)
		_:
			pass
	for c in _chamas:
		c.visible = jato
	_acenar(t)
	if _susto > 0.0 and _j["cabeca"]:
		(_j["cabeca"] as Node3D).rotation.y = sin(_susto * 22.0) * 0.4  # "não, não"
	global_position = _pos
	rotation.y = _yaw


## O foguista cutucando o fogo com a pá, de joelhos um pouco dobrados: o tronco e o braço vão e voltam.
func _pose_fogo(t: float, raiz: Node3D) -> void:
	var j := sin(t * 2.4)
	_g("tronco", 22 + j * 6.0)
	_g("cabeca", 12)
	_g("quadrilE", -14, 0, 4)
	_g("quadrilD", -22, 0, -4)
	_g("joelhoE", 24)
	_g("joelhoD", 30)
	if raiz:
		raiz.position.y = _raiz_y - 0.03
	_g("ombroD", -18 + j * 10.0, 0, -6)
	_g("cotoveloD", -16 - j * 6.0)
	_pulso("D", 28)
	_g("ombroE", -34 + j * 6.0, 0, 14)
	_g("cotoveloE", -62)


## O marujo sentado no chão da margem, as pernas para a frente, segurando a vara; quando um peixe pula ele
## levanta a vara.
func _pose_pesca(t: float, raiz: Node3D) -> void:
	if raiz:
		raiz.position.y = _raiz_y - 0.28
	_g("quadrilE", -84, 0, 6)
	_g("quadrilD", -84, 0, -6)
	_g("joelhoE", 10)
	_g("joelhoD", 12)
	_g("tronco", 6 + sin(t * 0.5) * 2.0)
	_g("cabeca", 12 + sin(t * 0.31) * 3.0, sin(t * 0.2) * 12.0)
	var puxa := 0.0
	if _peixe_t >= 0.0:
		puxa = sin(clampf(_peixe_t / 1.6, 0.0, 1.0) * PI)
	_g("ombroD", -22 - puxa * 16.0, 0, -10)
	_g("cotoveloD", -26)
	_pulso("D", 58 - puxa * 22.0)
	_g("ombroE", -32, 0, 10)
	_g("cotoveloE", -48)


## O sanfoneiro sentado no toco, tocando: as mãos abrem e fecham o fole uma vez a cada compasso, a cabeça vai no
## tempo e o pé direito bate.
func _pose_toco(t: float, raiz: Node3D) -> void:
	var b := batida if batida >= 0.0 else t / BATIDA
	var fole := sin(b * PI / 3.0)  # abre num compasso (três tempos) e fecha no outro
	if raiz:
		raiz.position.y = TOCO_ALTO + 0.03 + absf(sin(b * PI)) * 0.006
	_g("quadrilE", -88, 0, 8)
	_g("quadrilD", -88, 0, -8)
	_g("joelhoE", 88)
	_g("joelhoD", 88 - maxf(0.0, sin(b * PI)) * 12.0)
	_g("tronco", 4, sin(b * PI / 3.0) * 4.0, 0)
	_g("cabeca", -8 + absf(sin(b * PI)) * 5.0, -12 + sin(b * PI / 3.0) * 6.0, 0)
	_g("ombroE", -46, -30 + fole * 10.0, 0)
	_g("cotoveloE", -62, 20, 0)
	_g("ombroD", -46, 30 - fole * 10.0, 0)
	_g("cotoveloD", -62, -20, 0)


## Dançando no tempo da sanfona: balança de um lado para o outro a cada compasso, com o braço do lado alto e a
## perna do outro, e dá um pulinho em cada tempo.
func _pose_danca(t: float, raiz: Node3D) -> void:
	var b := batida if batida >= 0.0 else t / BATIDA
	var s := sin(b * PI / 1.5)  # vai e volta em dois compassos
	var pulo := absf(sin(b * PI))
	var um := 1.0 if tipo == "marujo" else -1.0  # os dois dançam espelhados
	s *= um
	if raiz:
		raiz.position.y = _raiz_y + pulo * 0.035
	_g("tronco", 0, s * 14.0, s * 8.0)
	_g("cabeca", -6, -s * 10.0, s * 6.0)
	_g("ombroE", -20, 0, 100 + s * 35.0)
	_g("ombroD", -20, 0, -100 + s * 35.0)
	_g("cotoveloE", -40)
	_g("cotoveloD", -40)
	var alta := "E" if s > 0.0 else "D"
	_g("quadril" + alta, -35 * absf(s))
	_g("joelho" + alta, 55 * absf(s))


func _pose_passo() -> void:
	_fase += get_process_delta_time() * (4.0 + _vel * 4.5)
	var amp := clampf(_vel / 1.4, 0.0, 1.0) * 0.5
	var s := sin(_fase)
	for par: Array in [["E", 1.0], ["D", -1.0]]:
		var lado: String = par[0]
		var sinal: float = par[1]
		var q := _j["quadril" + lado] as Node3D
		if q:
			q.rotation.x = -s * amp * sinal
		var jo := _j["joelho" + lado] as Node3D
		if jo:
			jo.rotation.x = maxf(0.0, s * sinal) * amp * 0.9
		var o := _j["ombro" + lado] as Node3D
		if o:
			o.rotation.x = s * amp * sinal * 0.8
	var raiz := _j["raiz"] as Node3D
	if raiz:
		raiz.position.y = _raiz_y + absf(s) * amp * 0.03


## Sentado de cadeira: coxas na horizontal e canelas pendendo (a bacia apoia onde ele foi posto).
func _pose_cadeira() -> void:
	_g("quadrilE", -88, 0, 3)
	_g("quadrilD", -88, 0, -3)
	_g("joelhoE", 86)
	_g("joelhoD", 86)


## Nadando em pé, com os ombros na linha da água: as pernas batem e os braços abrem e fecham.
func _pose_nado(t: float) -> void:
	_g("tronco", 14)
	_g("cabeca", -10)
	_g("quadrilE", -20 + sin(t * 4.2) * 24.0)
	_g("quadrilD", -20 + sin(t * 4.2 + PI) * 24.0)
	_g("joelhoE", 22 + maxf(0.0, sin(t * 4.2)) * 20.0)
	_g("joelhoD", 22 + maxf(0.0, sin(t * 4.2 + PI)) * 20.0)
	var bra := sin(t * 2.4) * 26.0
	_g("ombroE", -38 + bra * 0.4, 0, 46 + bra)
	_g("ombroD", -38 + bra * 0.4, 0, -46 - bra)
	_g("cotoveloE", -24)
	_g("cotoveloD", -24)


## O que ele segura agora na mão direita ("" se nada).
func _na_mao() -> String:
	match estado:
		"fogo": return "pa"
		"pesca": return "vara"
		"rega": return "regador"
	if estado == "andando" and _depois == "rega" and _rega_i > 0:
		return "regador"
	return ""


## O aceno: vira para o robô (sentado, só a cabeça) e balança um braço no alto (o esquerdo, se a mão direita
## está ocupada).
func _acenar(t: float) -> void:
	if _aceno <= 0.0 or armadura == null:
		return
	var f := minf(1.0, minf(ACENO - _aceno, _aceno) * 4.0)  # entra e sai suave
	var para := armadura.global_position - _pos
	var quer := atan2(para.x, para.z)
	var sentado := estado in ["banco", "telhado", "beira", "cochilo", "pesca", "toco"]
	if sentado:
		var cab := _j["cabeca"] as Node3D
		if cab:
			cab.rotation.y = lerpf(cab.rotation.y, clampf(wrapf(quer - _yaw, -PI, PI), -1.0, 1.0), f)
	elif not estado.begins_with("pulo") and estado != "danca":
		_yaw = lerp_angle(_yaw, quer, 1.0 - exp(-8.0 * get_process_delta_time()))
	if estado == "toco":
		return  # tocando, só olha
	var lado := "E" if _na_mao() != "" else "D"
	var s := 1.0 if lado == "E" else -1.0
	var o := _j["ombro" + lado] as Node3D
	if o:
		# z negativo abre o braço direito para fora (o esquerdo abre com z positivo)
		o.rotation = o.rotation.lerp(Vector3(deg_to_rad(-20.0), 0, s * deg_to_rad(135.0 + sin(t * 9.0) * 22.0)), f)
	var c := _j["cotovelo" + lado] as Node3D
	if c:
		c.rotation = c.rotation.lerp(Vector3(deg_to_rad(-25.0), 0, 0), f)


# ------------------------------------------------------------------ o que acompanha cada rotina

## A pá, a vara e o regador na mão (e não nas costas), a sanfona aberta, a música, as faíscas, as gotas, a
## linha de pesca e o peixe.
func _coisas_da_rotina(delta: float) -> void:
	var mao := _na_mao()
	for k: String in _mao:
		for mi: MeshInstance3D in _mao[k]:
			mi.visible = k == mao
	for mi in _costas:
		mi.visible = mao == ""
	match tipo:
		"foguista":
			var j := sin(_relogio * 2.4)
			if estado == "fogo" and j < -0.9 and _jab >= -0.9 and _fogo_aceso() and is_instance_valid(_faiscas):
				_faiscas.restart()
			_jab = j
		"sanfoneiro":
			var tocando := estado == "toco"
			for mi in _sanf_pe:
				mi.visible = not tocando
			if _sanfona:
				_sanfona.visible = tocando
				if tocando:
					_sanfona_nas_maos()
			if tocando and _musica == null:
				_musica = Som.laco3d(self, "sanfona_loop", -3.0 if _festa else -9.0, 5.0, 38.0 if _festa else 26.0)
				_musica.position = Vector3(0, 0.6, 0)
			elif not tocando and _musica:
				_musica.queue_free()
				_musica = null
			if _musica:
				_musica.volume_db = move_toward(_musica.volume_db, -3.0 if _festa else -9.0, delta * 3.0)
				batida = _musica.get_playback_position() / BATIDA
			else:
				batida = -1.0
		"jardineiro":
			if _gotas:
				var rega := estado == "rega" and _aceno <= 0.0
				_gotas.emitting = rega
				if _ponta:
					_gotas.global_position = _ponta.global_position
		"marujo":
			_pesca(delta)


func _fogo_aceso() -> bool:
	if _fogueira == null or not is_instance_valid(_fogueira):
		_fogueira = get_tree().root.find_child("Fogueira", true, false) as Fogueira
	return _fogueira != null and _fogueira.forca > 0.3


## A linha da ponta da vara até a boia, na água à frente dele; de vez em quando um peixe pula perto da boia.
func _pesca(delta: float) -> void:
	var pescando := estado == "pesca"
	_linha.visible = pescando
	_boia.visible = pescando
	if not pescando:
		_peixe.visible = false
		_peixe_t = -1.0
		return
	var ponta := _ponta.global_position if _ponta else global_position + Vector3(0, 1.2, 0)
	var f: Vector3 = (lugares["pesca"] as Array)[1]
	var b := _pos + f * 2.5
	var agua := mapa.agua(b.x, b.z)
	b.y = (agua if agua > -INF else Clareira.NIVEL) + 0.01 + sin(_relogio * 1.7) * 0.01
	_boia.global_position = b
	var d := b - ponta
	var comp := d.length()
	if comp > 0.01:
		var eixo := d / comp
		var lado := eixo.cross(Vector3.FORWARD if absf(eixo.z) < 0.9 else Vector3.RIGHT).normalized()
		_linha.global_transform = Transform3D(Basis(lado, eixo, lado.cross(eixo)) * Basis.from_scale(Vector3(1, comp, 1)), ponta + d * 0.5)
	# o peixe
	if _peixe_t < 0.0:
		_peixe_prox -= delta
		if _peixe_prox <= 0.0 and _aceno <= 0.0:
			_peixe_t = 0.0
			peixes += 1
			_peixe.visible = true
			Som.toque3d(self, "agua_estouro_1", b, -16.0, 4.0, 24.0)
	else:
		_peixe_t += delta
		var k := _peixe_t / 1.0
		if k >= 1.0:
			_peixe.visible = false
			if _peixe_t > 1.6:
				_peixe_t = -1.0
				_peixe_prox = _rng.randf_range(25.0, 55.0)
			if _peixe_t - delta < 1.0:
				Som.toque3d(self, "agua_estouro_2", b + f * 0.6, -18.0, 4.0, 24.0)
		else:
			var lado := Vector3(f.z, 0, -f.x)
			var de := b + lado * 0.35
			var ate := b + f * 0.6 - lado * 0.1
			var p := de.lerp(ate, k) + Vector3(0, sin(k * PI) * 0.55, 0)
			var dir := (ate - de).normalized() + Vector3(0, cos(k * PI) * 1.6, 0)
			_peixe.global_position = p
			if dir.length() > 0.01:
				_peixe.look_at(p + dir, Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT)
				_peixe.rotate_object_local(Vector3.UP, PI)


## Põe a sanfona aberta entre as duas mãos: o teclado na direita, os baixos na esquerda e as dobras do fole no
## meio, com a barriga para a frente; quanto mais as mãos se afastam, mais o fole abre.
func _sanfona_nas_maos() -> void:
	var pe := _pega("E")
	var pd := _pega("D")
	var de_lado := pe - pd
	var largura := de_lado.length()
	if largura < 0.01:
		return
	var eixo := de_lado / largura
	var cima := (Vector3.UP - eixo * eixo.dot(Vector3.UP)).normalized()
	var base := Basis(eixo, cima, eixo.cross(cima))  # o lado esquerdo (+x) cruzado com o alto dá a frente (+z)
	(_sanf_pecas["teclado"] as Node3D).global_transform = Transform3D(base, pd + eixo * 0.035)
	(_sanf_pecas["baixos"] as Node3D).global_transform = Transform3D(base, pe - eixo * 0.035)
	var dobras: Array = _sanf_pecas["fole"]
	var vao := maxf(0.02, largura - 0.07)
	var abre := clampf((largura - 0.18) / 0.22, 0.0, 1.0)
	for k in dobras.size():
		var f := (k + 0.5) / dobras.size()
		var p := (pd + eixo * 0.035).lerp(pe - eixo * 0.035, f) + base.z * sin(f * PI) * 0.04 * (0.3 + abre)
		var grossa := k % 2 == 0
		var w := vao / dobras.size() * (1.15 if grossa else 0.6)
		(dobras[k] as MeshInstance3D).global_transform = Transform3D(base * Basis.from_scale(Vector3(w, 1, 1)), p)


## O ponto da mão onde um cabo passa (entre o punho e os nós dos dedos), um pouco para fora e para a frente.
func _pega(lado: String) -> Vector3:
	var punho := _cena.find_child("punho" + lado, true, false) as Node3D
	var dedos := _cena.find_child("dedos" + lado, true, false) as Node3D
	if punho == null or dedos == null:
		return global_position + Vector3(0, 0.5, 0)
	var g := punho.global_position.lerp(dedos.global_position, 0.6)
	var s := 1.0 if lado == "E" else -1.0
	return g + global_basis * Vector3(s * 0.03, 0.02, 0.04)


## Com ele na mira o tiro não sai (Tiro); ele balança a cabeça.
func levou_mira() -> void:
	if _susto <= 0.0:
		_susto = 1.0
		Som.toque3d(self, Som.variacao("drone", 6), global_position + Vector3(0, 0.9, 0), -9.0, 5.0, 30.0)


## O que o scanner mostra dele.
func ficha() -> Dictionary:
	match tipo:
		"antigo":
			return {"nome": "Robô antigo", "tipo": "robô · amigo",
				"linhas": ["O robô de antes. Mora na base.", "De noite sobe no telhado para olhar o céu.", "O jeito dele está na aba Corpo."]}
		"foguista":
			return {"nome": "Foguista", "tipo": "robô · amigo",
				"linhas": ["Cuidava da fornalha do Comboio da Neve.", "Agora cuida da fogueira da base.", "O jeito dele está na aba Corpo."]}
		"marujo":
			return {"nome": "Marujo", "tipo": "robô · amigo",
				"linhas": ["Guardava o porão do navio.", "Pesca no riacho ao sul da base.", "O jeito dele está na aba Corpo."]}
		"jardineiro":
			return {"nome": "Jardineiro", "tipo": "robô · amigo",
				"linhas": ["Plantava no frio da Boca do Degelo.", "Com ele a horta cresce mais rápido.", "O jeito dele está na aba Corpo."]}
		"sanfoneiro":
			return {"nome": "Sanfoneiro", "tipo": "robô · amigo",
				"linhas": ["Tocava nas festas da vila.", "De noite tem festa na fogueira da base.", "O jeito dele está na aba Corpo."]}
	return {"nome": "Mergulhador", "tipo": "robô · amigo",
		"linhas": ["Segurou a comporta da Represa.", "Agora mora na água perto da base.", "O jeito dele está na aba Corpo."]}
