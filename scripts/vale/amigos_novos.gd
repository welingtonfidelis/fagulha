class_name AmigosNovos
extends Node3D
## Os quatro robôs de 2026-11-28 (doc §170) dormindo cada um no seu lugar da terra nova, e o que acorda cada um.
## Nenhum pede texto para entender: um ícone flutua em cima de cada um com a dica (a chama, o caixote, o floco,
## o sino), e qualquer arma serve.
##  - **o foguista** (Comboio da Neve): congelado, sentado ao lado da fornalha de reserva, na frente da
##    locomotiva (a cabine da KayKit é maciça). A fornalha esquenta com o robô perto dela de jatos ligados, com
##    tiros, golpes de espada ou o mergulho; cheia, o fogo pega, a chaminé solta fumaça e a neve dele derrete.
##  - **o marujo** (navio encalhado): na areia, depois do contêiner azul (a lembrança do Faísca mora no porão, e
##    as coisas para achar ficam a 50 m umas das outras), debaixo de quatro caixotes, com uma mão de fora
##    acenando. Cada caixote quebra com um acerto; sem caixote em cima, ele levanta.
##  - **o jardineiro** (Boca do Degelo): num bloco de gelo no salão, segurando o vaso da flor da gruta. Cada
##    acerto racha o gelo; no sexto o bloco se parte.
##  - **o sanfoneiro** (vilarejo): dormindo num banco da rua de trás da praça (a 50 m da porta da oficina, onde
##    mora uma lembrança), com a sanfona no colo. Três sinos coloridos em postes nas portas das casas de perto:
##    tocar cada um (agir perto, ou um tiro nele) faz ele mexer a cabeça; com os três, ele acorda.
## Acordado, ele se espreguiça, levanta, acena, e a lembrança dele abre (`RoboAntigo.achar_robo`). Quem já foi
## achado não aparece (a fornalha fica acesa; o banco e os sinos ficam na vila).
## Quem cria passa `armadura`, `hud`, `robos` (o RoboAntigo) e `mapa`.

const ICONES := "res://assets/vale/amigos/icones/%s.png"
const GELO_ACERTOS := 6
const CALOR_JATO := 0.24  # por segundo, com o robô perto da fornalha de jatos ligados
const CALOR_TIRO := 0.13
const PERTO_FORNALHA := 4.5
const PERTO_SINO := 2.4
const ACORDA := 1.3  # segundos levantando
const ACENA := 1.8
const GELADO := Color(0.82, 0.9, 1.0)
const GELO_COR := Color(0.8, 0.92, 1.0, 0.52)
const MADEIRA := Color(0.5, 0.36, 0.2)
const MADEIRA_ESCURA := Color(0.33, 0.21, 0.12)
const FERRO := Color(0.24, 0.25, 0.27)
const CORES_SINO := [Color(0.88, 0.22, 0.18), Color(0.98, 0.78, 0.2), Color(0.26, 0.48, 0.9)]
## O banco do sanfoneiro e os postes dos sinos, no desenho da vila (tools/arte/vilarejo_vila1.py: x, y do Blender
## em volta do meio da praça; `Vilarejo.no_mundo`): o banco a 150° e 30 m, virado para a praça; um sino na porta
## de cada uma das casas de perto (c, g e d; a d tem muro na frente, o poste fica fora dele).
const BANCO_VILA := Vector2(-25.98, 15.0)
## O marujo, a partir do meio do navio: uns 3,7 m depois da ponta leste do contêiner azul, na areia (54 m do
## lugar da lembrança do Faísca, no porão).
const MARUJO_DO_NAVIO := Vector2(50.8, -2.6)
const POSTES_VILA := [Vector2(-13.95, 14.95), Vector2(-37.31, 13.58), Vector2(-21.98, -2.31)]

## Testes e fotos.
var calor := 0.0  # a fornalha do foguista, de 0 a 1
var caixotes_quebrados := 0
var gelo_acertos := 0
var sinos_tocados: Array[bool] = [false, false, false]
var acesa := false

var armadura: Armadura
var hud: Hud
var robos: RoboAntigo
var mapa: Vale
var lugares := {}  # k -> o nó do lugar (o robô dormindo fica em robos.estatuas[k])
var _cenas := {}  # k -> o modelo do robô dormindo
var _sono := {}  # k -> pose dormindo {junta: graus}
var _acordando := {}  # k -> segundos desde que começou a acordar
var _icones := {}  # k -> Sprite3D
var _mats_gelados := {}  # k -> [[ShaderMaterial, cor de verdade]]
var _neve: Array[Node3D] = []  # a neve em cima do foguista
var _fornalha: Node3D
var _porta_brilho: StandardMaterial3D
var _fogo_fornalha: Node3D
var _fumaca: CPUParticles3D
var _luz_fornalha: OmniLight3D
var _caixotes: Array = []
var _bloco: Alvo
var _alvo_fornalha: Alvo
var _vaso: Node3D
var _olhos := {}  # k -> [[MeshInstance3D, superfície]] dos olhos apagados enquanto dorme
var _acorda_pose := {}  # k -> a pose em que ele termina de acordar (sem ela, de pé)
var _bloco_mat: StandardMaterial3D
var _rachas: Node3D
var _sinos: Array[Node3D] = []
var _alvos_sino: Array[Alvo] = []
var _sino_giro: Array[float] = [0.0, 0.0, 0.0]
var _sino_vel: Array[float] = [0.0, 0.0, 0.0]
var _mexe := 0.0  # o sanfoneiro mexe a cabeça quando um sino toca
var _zs: Array[Label3D] = []
var _z_t := 0.0
var _dica_minha := ""
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func _ready() -> void:
	_rng.seed = 2811
	# o capim não cobre o banco e os sinos da vila (o chão batido, como nos pátios dos acampamentos); antes de
	# o capim nascer por perto
	if Vilarejo.montado:
		var b := Vilarejo.no_mundo([BANCO_VILA.x, BANCO_VILA.y, 0.0])
		CapimVivo.batidos.append(Vector3(b.x, b.z, 3.2))
		for v: Vector2 in POSTES_VILA:
			var q := Vilarejo.no_mundo([v.x, v.y, 0.0])
			CapimVivo.batidos.append(Vector3(q.x, q.z, 1.8))
	for i in 3:
		await get_tree().physics_frame
	if mapa == null or robos == null:
		return
	if MarcosTerraNova.comboio.is_finite():
		_foguista()
	if Naufragio.centro.is_finite():
		_marujo()
	if BocaDegelo.existe:
		_jardineiro()
	if Vilarejo.montado:
		_sanfoneiro()


# ---------------------------------------------------------------- comum

func _achado(k: int) -> bool:
	return robos.achados[k]


func _mat(c: Color) -> ShaderMaterial:
	return AmigoRobo.cor_solida(c)


func _malha(pai: Node3D, malha: Mesh, cor: Color, pos := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat(cor)
	mi.position = pos
	mi.rotation_degrees = giro
	pai.add_child(mi)
	return mi


func _cil(r1: float, r2: float, h: float, lados := 14) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r2
	c.height = h
	c.radial_segments = lados
	c.rings = 1
	return c


func _cx(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


func _bola() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


func _esfera(pai: Node3D, r: Vector3, cor: Color, pos: Vector3) -> MeshInstance3D:
	var mi := _malha(pai, _bola(), cor, pos)
	mi.scale = r
	return mi


## O lugar `k` no mundo, virado para `frente` (o +z do lugar).
func _lugar(k: int, onde: Vector3, frente: Vector3) -> Node3D:
	var no := Node3D.new()
	no.name = "Lugar_" + RoboAntigo.TIPOS[k]
	add_child(no)
	no.global_position = onde
	no.rotation.y = atan2(frente.x, frente.z)
	lugares[k] = no
	return no


## O robô `k` dormindo no lugar (filho de `pai`, na posição local `pos`), na pose `pose` ({junta: graus}).
func _robo(k: int, pai: Node3D, pos: Vector3, giro_y: float, pose: Dictionary, raiz_y: float) -> Node3D:
	var e := Node3D.new()
	e.name = "Dormindo_" + RoboAntigo.TIPOS[k]
	pai.add_child(e)
	e.position = pos
	e.rotation.y = giro_y
	var cena := (load(RoboAntigo.ROBOS[k][1]) as PackedScene).instantiate() as Node3D
	e.add_child(cena)
	AmigoRobo.pintar(cena)
	for mi: MeshInstance3D in cena.find_children("mao_*", "MeshInstance3D", true, false):
		mi.visible = false  # a pá, a vara e o regador da mão só aparecem na base, quando ele usa
	# dormindo, os olhos e o que brilha ficam apagados
	var escuro := StandardMaterial3D.new()
	escuro.albedo_color = Color(0.06, 0.07, 0.08)
	var apagados: Array = []
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m and m.emission_enabled and mi.get_surface_override_material(s) == null:
				mi.set_surface_override_material(s, escuro)
				apagados.append([mi, s])
	_olhos[k] = apagados
	var p := pose.duplicate()
	if not is_nan(raiz_y):
		p["_raiz"] = raiz_y
	_sono[k] = p
	_cenas[k] = cena
	_posar(cena, p, {}, 0.0)
	robos.estatuas[k] = e
	return e


## A pose `de` misturada com a `para` (`f` de 0 a 1; junta que falta em `para` volta ao repouso do modelo).
func _posar(cena: Node3D, de: Dictionary, para: Dictionary, f: float) -> void:
	var raiz := cena.find_child("raiz", true, false) as Node3D
	if raiz:
		if not raiz.has_meta("repouso_y"):
			raiz.set_meta("repouso_y", raiz.position.y)
		var em_pe := float(raiz.get_meta("repouso_y"))
		raiz.position.y = lerpf(float(de.get("_raiz", em_pe)), float(para.get("_raiz", em_pe)), f)
	var juntas := {}
	for nome: String in de:
		juntas[nome] = true
	for nome: String in para:
		juntas[nome] = true
	for nome: String in juntas:
		if nome.begins_with("_"):
			continue
		var no := cena.find_child(nome, true, false) as Node3D
		if no == null:
			continue
		if not no.has_meta("repouso"):
			no.set_meta("repouso", no.rotation)
		var rep: Vector3 = no.get_meta("repouso")
		var a: Vector3 = _graus(de[nome]) if de.has(nome) else rep
		var b: Vector3 = _graus(para[nome]) if para.has(nome) else rep
		no.rotation = Vector3(lerp_angle(a.x, b.x, f), lerp_angle(a.y, b.y, f), lerp_angle(a.z, b.z, f))


static func _graus(g: Vector3) -> Vector3:
	return Vector3(deg_to_rad(g.x), deg_to_rad(g.y), deg_to_rad(g.z))


## O ícone da dica, flutuando em cima.
func _icone(k: int, pai: Node3D, pos: Vector3, nome: String) -> void:
	var s := Sprite3D.new()
	s.texture = load(ICONES % nome)
	s.pixel_size = 0.0028
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.position = pos
	s.set_meta("alto", pos.y)
	pai.add_child(s)
	_icones[k] = s


## As cores do robô `k` puxadas para o gelo (`quanto` 0 a 1).
func _gelar(k: int, quanto: float) -> void:
	if not _mats_gelados.has(k):
		var lista: Array = []
		var vistos := {}
		for mi: MeshInstance3D in (_cenas[k] as Node3D).find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(s) as ShaderMaterial
				if m and not vistos.has(m):
					vistos[m] = true
					lista.append([m, m.get_shader_parameter("cor")])
		_mats_gelados[k] = lista
	for par: Array in _mats_gelados[k]:
		(par[0] as ShaderMaterial).set_shader_parameter("cor", (par[1] as Color).lerp(GELADO, quanto))


## Começa a acordar o robô `k` (levanta, acena e a lembrança abre).
func _acordar(k: int) -> void:
	if _acordando.has(k) or _achado(k):
		return
	_acordando[k] = 0.0
	if _icones.has(k):
		(_icones[k] as Node3D).visible = false


## Acordando: levanta (ou, com `_acorda_pose`, vai para ela) e depois acena com a direita; aí a lembrança abre.
func _passo_acordar(k: int, delta: float) -> void:
	var t: float = float(_acordando[k]) + delta
	_acordando[k] = t
	var cena: Node3D = _cenas[k]
	var levanta := smoothstep(0.0, ACORDA, t)
	_posar(cena, _sono[k], _acorda_pose.get(k, {}), levanta)
	if levanta > 0.3 and _olhos.has(k):
		for par: Array in _olhos[k]:
			if is_instance_valid(par[0]):
				(par[0] as MeshInstance3D).set_surface_override_material(int(par[1]), null)
		_olhos.erase(k)
		Som.toque3d(self, "festa", cena.global_position + Vector3(0, 1, 0), -4.0, 10.0, 80.0)
	if k == 2:
		for n in _neve:
			n.visible = levanta < 0.5
		_gelar(2, 0.55 * (1.0 - levanta))
	if k == 4 and _vaso:
		_vaso.global_position = (_pega(cena, "E") + _pega(cena, "D")) * 0.5
	if t > ACORDA and not _acorda_pose.has(k):
		var a := clampf((t - ACORDA) * 4.0, 0.0, 1.0)
		var o := cena.find_child("ombroD", true, false) as Node3D
		if o:
			o.rotation = o.rotation.lerp(Vector3(deg_to_rad(-20.0), 0, deg_to_rad(-135.0 - sin(t * 9.0) * 22.0)), a)
		var c := cena.find_child("cotoveloD", true, false) as Node3D
		if c:
			c.rotation = c.rotation.lerp(Vector3(deg_to_rad(-25.0), 0, 0), a)
	if t > ACORDA + ACENA:
		_acordando.erase(k)
		robos.achar_robo(k)


# ---------------------------------------------------------------- o foguista

func _foguista() -> void:
	var rumo := MarcosTerraNova.COMBOIO_RUMO
	var frente := Vector3(sin(rumo), 0.0, cos(rumo))
	var lado := Vector3(frente.z, 0.0, -frente.x)
	var loco := Vector3(MarcosTerraNova.COMBOIO.x, 0, MarcosTerraNova.COMBOIO.y) + frente * float(MarcosTerraNova.COMBOIO_CARROS[0][1])
	var p := loco + frente * 13.0 + lado * 1.5  # fora da sombra da locomotiva
	p.y = mapa.altura(p.x, p.z)
	var no := _lugar(2, p, frente)
	# a fornalha de reserva: a caldeira deitada de lado, a boca da fornalha virada para a frente, a chaminé
	_fornalha = Node3D.new()
	_fornalha.name = "FornalhaDeReserva"
	no.add_child(_fornalha)
	_fornalha.position = Vector3(-0.85, 0, -0.35)
	var cald := _malha(_fornalha, _cil(0.42, 0.42, 1.25, 20), FERRO, Vector3(0, 0.66, -0.25), Vector3(0, 0, 90))
	cald.name = "Caldeira"
	for x: float in [-0.45, 0.45]:
		_malha(_fornalha, _cx(Vector3(0.12, 0.3, 0.62)), FERRO.darkened(0.3), Vector3(x, 0.15, -0.25))
		_malha(_fornalha, _cil(0.44, 0.44, 0.05, 20), Color(0.55, 0.4, 0.2), Vector3(x, 0.66, -0.25), Vector3(0, 0, 90))
	_malha(_fornalha, _cx(Vector3(0.72, 0.56, 0.16)), FERRO.darkened(0.15), Vector3(0, 0.52, 0.2))
	_porta_brilho = StandardMaterial3D.new()
	_porta_brilho.albedo_color = Color(0.05, 0.04, 0.035)
	_porta_brilho.emission_enabled = true
	_porta_brilho.emission = Color(1.0, 0.42, 0.1)
	_porta_brilho.emission_energy_multiplier = 0.0
	var boca := MeshInstance3D.new()
	boca.mesh = _cil(0.15, 0.15, 0.03, 20)
	boca.material_override = _porta_brilho
	boca.position = Vector3(0, 0.5, 0.285)
	boca.rotation_degrees = Vector3(90, 0, 0)
	_fornalha.add_child(boca)
	_malha(_fornalha, _cil(0.15, 0.15, 0.025, 20), Color(0.03, 0.03, 0.035), Vector3(0.2, 0.42, 0.33), Vector3(90, 0, 60))  # a porta aberta
	_malha(_fornalha, _cil(0.09, 0.1, 1.0, 12), FERRO, Vector3(0.38, 1.4, -0.25))
	_malha(_fornalha, _cil(0.14, 0.09, 0.14, 12), FERRO.darkened(0.2), Vector3(0.38, 1.95, -0.25))
	var neve_c := _esfera(_fornalha, Vector3(0.42, 0.06, 0.66), Color(0.93, 0.95, 0.98), Vector3(0, 1.08, -0.25))
	neve_c.name = "NeveDaCaldeira"
	# o fogo lá dentro (aparece quando pega), a luz e a fumaça
	_fogo_fornalha = Node3D.new()
	_fornalha.add_child(_fogo_fornalha)
	_fogo_fornalha.position = Vector3(0, 0.42, 0.34)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	fm.albedo_texture = load("res://assets/fx/kenney/flame_04.png") if ResourceLoader.exists("res://assets/fx/kenney/flame_04.png") else null
	fm.albedo_color = Color(1.0, 0.6, 0.2)
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.36)
	var chama := MeshInstance3D.new()
	chama.mesh = q
	chama.material_override = fm
	chama.position = Vector3(0, 0.12, 0)
	_fogo_fornalha.add_child(chama)
	_fogo_fornalha.visible = false
	_luz_fornalha = OmniLight3D.new()
	_luz_fornalha.light_color = Color(1.0, 0.55, 0.22)
	_luz_fornalha.omni_range = 4.5
	_luz_fornalha.light_energy = 0.0
	_luz_fornalha.position = Vector3(0, 0.6, 0.9)
	_fornalha.add_child(_luz_fornalha)
	_fumaca = CPUParticles3D.new()
	_fumaca.emitting = false
	_fumaca.amount = 26
	_fumaca.lifetime = 4.0
	_fumaca.direction = Vector3.UP
	_fumaca.spread = 12.0
	_fumaca.initial_velocity_min = 0.6
	_fumaca.initial_velocity_max = 1.1
	_fumaca.gravity = Vector3(0.25, 0.15, 0)
	_fumaca.scale_amount_min = 0.6
	_fumaca.scale_amount_max = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(1, 1.6))
	_fumaca.scale_amount_curve = curva
	var bola := SphereMesh.new()
	bola.radius = 0.14
	bola.height = 0.28
	bola.radial_segments = 8
	bola.rings = 4
	var mf := StandardMaterial3D.new()
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.albedo_color = Color(0.42, 0.42, 0.44, 0.45)
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bola.material = mf
	_fumaca.mesh = bola
	_fumaca.position = Vector3(0.38, 2.05, -0.25)
	_fornalha.add_child(_fumaca)
	# o alvo dos tiros: a caldeira inteira (e colide com o robô)
	_alvo_fornalha = Alvo.new()
	_alvo_fornalha.raio = 0.75
	_alvo_fornalha.meio = Vector3(0, 0.62, -0.1)
	_alvo_fornalha.set_meta("meio_altura", 0.62)
	_alvo_fornalha.set_meta("ficha", {"nome": "Fornalha de reserva", "tipo": "máquina · fria",
		"linhas": ["Um robô dorme congelado do lado.", "Esquenta com os jatos ligados perto.", "Tiros e golpes também esquentam."]})
	_fornalha.add_child(_alvo_fornalha)
	_alvo_fornalha.corpo(Vector3(1.3, 1.1, 1.05), Vector3(0, 0.55, -0.1), 3)
	_alvo_fornalha.acertou.connect(func(_p: Vector3, forte: bool) -> void: _esquentar(0.35 if forte else CALOR_TIRO))
	if _achado(2):
		_acender()
		return
	# ele: sentado no chão ao lado da boca da fornalha, encolhido de frio, com neve na cabeça e nos ombros
	var pose := {"tronco": Vector3(14, 0, 0), "cabeca": Vector3(30, 8, 0), "quadrilE": Vector3(-84, 0, 6), "quadrilD": Vector3(-84, 0, -6),
		"joelhoE": Vector3(8, 0, 0), "joelhoD": Vector3(8, 0, 0), "ombroE": Vector3(-28, 0, 8), "ombroD": Vector3(-28, 0, -8),
		"cotoveloE": Vector3(-34, 0, 0), "cotoveloD": Vector3(-34, 0, 0)}
	var e := _robo(2, no, Vector3(0.05, 0, 0.12), -0.35, pose, 0.14)
	var cena: Node3D = _cenas[2]
	var cab := cena.find_child("cabeca", true, false) as Node3D
	if cab:
		_neve.append(_esfera(cab, Vector3(0.15, 0.035, 0.15), Color(0.95, 0.97, 1.0), Vector3(0, 0.515, -0.015)))
		for k in 5:
			var pg := _malha(cab, _cil(0.0, 0.01, 0.06, 6), Color(0.8, 0.92, 1.0), Vector3(-0.06 + k * 0.03, 0.07, 0.205))
			_neve.append(pg)
	for lado_n: String in ["E", "D"]:
		var om := cena.find_child("ombro" + lado_n, true, false) as Node3D
		if om:
			_neve.append(_esfera(om, Vector3(0.07, 0.03, 0.07), Color(0.95, 0.97, 1.0), Vector3(0.04 if lado_n == "E" else -0.04, 0.075, 0)))
	_gelar(2, 0.55)
	_icone(2, no, Vector3(-0.6, 2.6, -0.2), "chama")
	e.set_meta("frio", true)


## A fornalha esquenta um tanto (`quanto` da cheia); cheia, o fogo pega.
func _esquentar(quanto: float) -> void:
	if acesa:
		return
	calor = minf(1.0, calor + quanto)
	if _porta_brilho:
		_porta_brilho.emission_energy_multiplier = calor * 1.6
	if calor >= 1.0:
		_acender()
		Som.toque3d(self, "fornalha", _fornalha.global_position + Vector3(0, 0.6, 0), 0.0, 8.0, 60.0)
		Som.toque3d(self, "apito", _fornalha.global_position + Vector3(0, 4, -10), -2.0, 30.0, 400.0)
		_acordar(2)


func _acender() -> void:
	acesa = true
	calor = 1.0
	_alvo_fornalha.ativo = false
	_alvo_fornalha.set_meta("ficha", {"nome": "Fornalha de reserva", "tipo": "máquina · acesa", "linhas": ["Aceso de novo, depois de muito tempo."]})
	_porta_brilho.emission_energy_multiplier = 2.4
	_fogo_fornalha.visible = true
	_luz_fornalha.light_energy = 1.0
	_fumaca.emitting = true
	var neve := _fornalha.find_child("NeveDaCaldeira", false, false) as Node3D
	if neve:
		neve.visible = false


# ---------------------------------------------------------------- o marujo

func _marujo() -> void:
	if _achado(3):
		return
	# depois da ponta leste do contêiner azul, na areia (o porão fica com a lembrança do Faísca)
	var c := Naufragio.centro
	var p := Vector3(c.x + MARUJO_DO_NAVIO.x, 0, c.z + MARUJO_DO_NAVIO.y)
	p.y = mapa.altura(p.x, p.z)
	var para_navio := Vector3(c.x - p.x, 0, c.z - p.z).normalized()
	var no := _lugar(3, p, para_navio.rotated(Vector3.UP, 0.6))
	# ele: caído sentado para trás, debaixo dos caixotes, com o braço esquerdo para fora acenando
	var pose := {"tronco": Vector3(-26, 0, 0), "cabeca": Vector3(-10, -14, 0), "quadrilE": Vector3(-84, 0, 6), "quadrilD": Vector3(-84, 0, -6),
		"joelhoE": Vector3(8, 0, 0), "joelhoD": Vector3(8, 0, 0), "ombroE": Vector3(-150, 40, 0), "ombroD": Vector3(-28, 0, -8),
		"cotoveloE": Vector3(-30, 0, 0), "cotoveloD": Vector3(-34, 0, 0), "luvaE": Vector3(0, 60, 0)}
	_robo(3, no, Vector3.ZERO, 0.0, pose, 0.14)
	# os caixotes (no lugar dele: +z para a frente dele)
	for d: Array in [[Vector3(0, 0.2, 0.35), Vector3(0.6, 0.4, 0.45), Vector3(0, 8, 0)],
			[Vector3(-0.32, 0.58, 0.2), Vector3(0.42, 0.36, 0.38), Vector3(0, -14, -14)],
			[Vector3(-0.45, 0.25, -0.15), Vector3(0.5, 0.5, 0.5), Vector3(0, 30, 0)],
			[Vector3(0.55, 0.22, -0.35), Vector3(0.44, 0.44, 0.44), Vector3(0, -20, 0)]]:
		var cx := _caixote(no, d[0], d[1], d[2])
		_caixotes.append(cx)
	_icone(3, no, Vector3(0, 2.3, 0), "caixote")


func _caixote(pai: Node3D, pos: Vector3, tam: Vector3, giro: Vector3) -> Node3D:
	var cx := Alvo.new()
	cx.name = "Caixote"
	pai.add_child(cx)
	cx.position = pos
	cx.rotation_degrees = giro
	cx.raio = maxf(tam.x, maxf(tam.y, tam.z)) * 0.62
	cx.set_meta("meio_altura", 0.0)
	cx.set_meta("ficha", {"nome": "Caixote", "tipo": "carga do navio", "linhas": ["Tem um robô preso embaixo.", "Quebra com um acerto."]})
	_malha(cx, _cx(tam), MADEIRA)
	for dy: float in [-0.33, 0.33]:
		_malha(cx, _cx(Vector3(tam.x + 0.012, 0.03, tam.z + 0.012)), MADEIRA_ESCURA, Vector3(0, dy * tam.y, 0))
	_malha(cx, _cx(Vector3(0.03, tam.y * 0.9, tam.z + 0.014)), MADEIRA_ESCURA, Vector3(tam.x * 0.36, 0, 0))
	cx.corpo(tam, Vector3.ZERO, 3)
	cx.set_meta("tam", tam)
	cx.acertou.connect(func(_p: Vector3, _forte: bool) -> void: _quebrar_caixote(cx))
	return cx


func _quebrar_caixote(cx: Alvo) -> void:
	if not cx.ativo:
		return
	cx.ativo = false
	cx.visible = false
	cx.tirar_corpo()
	caixotes_quebrados += 1
	var onde := cx.global_position
	Som.toque3d(self, "caixote_%d" % (1 + caixotes_quebrados % 2), onde, -2.0, 8.0, 70.0)
	_lascas(onde, cx.get_meta("tam") as Vector3, MADEIRA, 7)
	var restam := 0
	for c: Alvo in _caixotes:
		if c.ativo:
			restam += 1
	if restam == 0:
		_acordar(3)


## Pedaços voando do que quebrou (tábuas ou lascas de gelo), que caem e somem.
func _lascas(onde: Vector3, tam: Vector3, cor: Color, n: int, gelo := false) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		var s := Vector3(_rng.randf_range(0.25, 0.6) * tam.x, 0.03, 0.06) if not gelo else Vector3.ONE * _rng.randf_range(0.08, 0.2)
		mi.mesh = _cx(s)
		if gelo:
			mi.material_override = _bloco_mat
		else:
			mi.material_override = _mat(cor)
		add_child(mi)
		mi.global_position = onde + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, 0.3), _rng.randf_range(-0.2, 0.2))
		var para := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(0.8, 1.6), _rng.randf_range(-1, 1)) * _rng.randf_range(0.8, 1.6)
		var chao := mapa.altura(mi.global_position.x, mi.global_position.z)
		if gelo:
			var pt := BocaDegelo.piso_teto(onde.x, onde.z, onde.y)
			if is_finite(pt.x):
				chao = pt.x
		var fim := mi.global_position + Vector3(para.x, 0, para.z)
		fim.y = chao + 0.03
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "global_position:x", fim.x, 0.7)
		tw.tween_property(mi, "global_position:z", fim.z, 0.7)
		tw.tween_property(mi, "global_position:y", mi.global_position.y + para.y * 0.45, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mi, "rotation", Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), 0.7)
		tw.chain().tween_property(mi, "global_position:y", fim.y, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_interval(2.5)
		tw.chain().tween_property(mi, "scale", Vector3.ONE * 0.01, 0.5)
		tw.chain().tween_callback(mi.queue_free)


# ---------------------------------------------------------------- o jardineiro

func _jardineiro() -> void:
	if _achado(4):
		return
	var x := BocaDegelo.salao.x + 4.0
	var z := BocaDegelo.salao.z - 5.0
	var pt := BocaDegelo.piso_teto(x, z, BocaDegelo.salao.y)
	if not is_finite(pt.x):
		return
	var no := _lugar(4, Vector3(x, pt.x, z), Vector3(0, 0, 1))  # de frente para quem chega da boca
	var pose := {"ombroE": Vector3(-40, -22, 0), "ombroD": Vector3(-40, 22, 0), "cotoveloE": Vector3(-70, 0, 0), "cotoveloD": Vector3(-70, 0, 0),
		"cabeca": Vector3(22, 0, 0)}
	_robo(4, no, Vector3.ZERO, 0.0, pose, NAN)
	# acordado, ele ergue o vaso e olha a flor
	_acorda_pose[4] = {"ombroE": Vector3(-78, -24, 0), "ombroD": Vector3(-78, 24, 0), "cotoveloE": Vector3(-62, 0, 0), "cotoveloD": Vector3(-62, 0, 0),
		"cabeca": Vector3(-6, 0, 0)}
	# o vaso com a flor azul, entre as duas mãos
	var cena: Node3D = _cenas[4]
	var meio := (_pega(cena, "E") + _pega(cena, "D")) * 0.5
	var vaso := Node3D.new()
	vaso.name = "VasoDaFlor"
	(robos.estatuas[4] as Node3D).add_child(vaso)
	_vaso = vaso
	vaso.global_position = meio
	_malha(vaso, _cil(0.06, 0.045, 0.08), Color(0.25, 0.42, 0.75), Vector3(0, -0.02, 0))
	_malha(vaso, _cil(0.006, 0.006, 0.1, 5), Color(0.28, 0.5, 0.2), Vector3(0, 0.07, 0))
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.4, 0.7, 1.0)
	azul.emission_enabled = true
	azul.emission = Color(0.35, 0.65, 1.0)
	azul.emission_energy_multiplier = 0.45  # mais forte, o brilho cobria o rosto dele
	for k in 5:
		var a := k * TAU / 5.0
		var pe := MeshInstance3D.new()
		pe.mesh = _bola()
		pe.scale = Vector3(0.025, 0.01, 0.025)
		pe.material_override = azul
		pe.position = Vector3(cos(a) * 0.03, 0.13 + sin(a) * 0.0, sin(a) * 0.03)
		vaso.add_child(pe)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.45, 0.7, 1.0)
	luz.light_energy = 0.2
	luz.omni_range = 1.6
	luz.position = Vector3(0, 0.2, 0.1)
	vaso.add_child(luz)
	# o bloco de gelo em volta, com pingentes na beira de cima
	_bloco = Alvo.new()
	_bloco.name = "BlocoDeGelo"
	no.add_child(_bloco)
	_bloco.position = Vector3(0, 0.62, -0.02)
	_bloco.rotation_degrees = Vector3(0, 6, 0)
	_bloco_mat = StandardMaterial3D.new()
	_bloco_mat.albedo_color = GELO_COR
	_bloco_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bloco_mat.roughness = 0.12
	_bloco_mat.metallic = 0.1
	_bloco_mat.rim_enabled = true
	_bloco_mat.rim = 0.9
	_bloco_mat.rim_tint = 0.2
	_bloco_mat.emission_enabled = true
	_bloco_mat.emission = Color(0.3, 0.5, 0.7)
	_bloco_mat.emission_energy_multiplier = 0.2
	var caixa := MeshInstance3D.new()
	caixa.mesh = _cx(Vector3(0.8, 1.34, 0.7))
	caixa.material_override = _bloco_mat
	caixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bloco.add_child(caixa)
	for k in 6:
		var pg := MeshInstance3D.new()
		pg.mesh = _cil(0.03, 0.0, 0.18, 6)
		pg.material_override = _bloco_mat
		pg.position = Vector3(-0.3 + k * 0.12, 0.58 - 0.09, 0.36)
		_bloco.add_child(pg)
	# as arestas brancas do bloco (na gruta azul, sem elas o gelo some)
	var aresta := StandardMaterial3D.new()
	aresta.albedo_color = Color(0.95, 0.98, 1.0, 0.75)
	aresta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aresta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mt := Vector3(0.8, 1.34, 0.7) * 0.5
	for eixo in 3:
		var outros := [0, 1, 2]
		outros.erase(eixo)
		for a: float in [-1.0, 1.0]:
			for b: float in [-1.0, 1.0]:
				var tam := Vector3.ONE * 0.022
				tam[eixo] = mt[eixo] * 2.0
				var pos := Vector3.ZERO
				pos[outros[0]] = a * mt[outros[0]]
				pos[outros[1]] = b * mt[outros[1]]
				var e := MeshInstance3D.new()
				e.mesh = _cx(tam)
				e.material_override = aresta
				e.position = pos
				e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_bloco.add_child(e)
	_rachas = Node3D.new()
	_bloco.add_child(_rachas)
	_bloco.raio = 0.78
	_bloco.set_meta("meio_altura", 0.0)
	_bloco.set_meta("ficha", {"nome": "Bloco de gelo", "tipo": "gelo antigo", "linhas": ["Tem um robô dentro, com uma flor.", "Racha a cada acerto."]})
	_bloco.corpo(Vector3(0.8, 1.34, 0.7), Vector3.ZERO, 3)
	_bloco.acertou.connect(func(p: Vector3, forte: bool) -> void: _rachar(p, 2 if forte else 1))
	_icone(4, no, Vector3(0, 2.1, 0), "floco")


## O ponto da mão onde se segura (entre o punho e os nós dos dedos).
func _pega(cena: Node3D, lado: String) -> Vector3:
	var punho := cena.find_child("punho" + lado, true, false) as Node3D
	var dedos := cena.find_child("dedos" + lado, true, false) as Node3D
	if punho == null or dedos == null:
		return cena.global_position + Vector3(0, 0.5, 0.2)
	return punho.global_position.lerp(dedos.global_position, 0.6)


## Um acerto no gelo: mais uma rachadura branca (e o gelo vai ficando mais branco); no sexto, ele se parte.
func _rachar(_p: Vector3, vezes: int) -> void:
	if not _bloco.ativo:
		return
	for v in vezes:
		gelo_acertos += 1
		var face := _rng.randi() % 3
		var r := MeshInstance3D.new()
		r.mesh = _cx(Vector3(_rng.randf_range(0.25, 0.55), 0.012, 0.004))
		var mr := StandardMaterial3D.new()
		mr.albedo_color = Color(0.96, 0.98, 1.0)
		mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r.material_override = mr
		var ang := _rng.randf_range(-1.2, 1.2)
		match face:
			0:
				r.position = Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.5, 0.5), 0.352)
				r.rotation = Vector3(0, 0, ang)
			1:
				r.position = Vector3(0.402, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.2, 0.2))
				r.rotation = Vector3(ang, PI * 0.5, 0)
			_:
				r.position = Vector3(-0.402, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.2, 0.2))
				r.rotation = Vector3(ang, PI * 0.5, 0)
		_rachas.add_child(r)
	var f := clampf(float(gelo_acertos) / GELO_ACERTOS, 0.0, 1.0)
	_bloco_mat.albedo_color = GELO_COR.lerp(Color(0.92, 0.96, 1.0, 0.7), f)
	Som.toque3d(self, "gelo_racha_%d" % (1 + gelo_acertos % 3), _bloco.global_position, -2.0, 8.0, 60.0)
	if gelo_acertos >= GELO_ACERTOS:
		_bloco.ativo = false
		_bloco.tirar_corpo()
		_bloco.visible = false
		Som.toque3d(self, "gelo_quebra", _bloco.global_position, 2.0, 10.0, 80.0)
		_lascas(_bloco.global_position, Vector3(0.8, 1.34, 0.7), Color.WHITE, 14, true)
		_acordar(4)


# ---------------------------------------------------------------- o sanfoneiro

func _sanfoneiro() -> void:
	var praca := Vilarejo.no_mundo([0.0, 0.0, 0.0])
	var b := Vilarejo.no_mundo([BANCO_VILA.x, BANCO_VILA.y, 0.0])
	b.y = mapa.altura(b.x, b.z)
	var no := _lugar(5, b, Vector3(praca.x - b.x, 0, praca.z - b.z).normalized())
	# o banco de ripas, do tamanho dos robôs (como no rascunho)
	var banco := Node3D.new()
	banco.name = "BancoDoSanfoneiro"
	no.add_child(banco)
	_malha(banco, _cx(Vector3(1.2, 0.06, 0.42)), MADEIRA, Vector3(0, 0.2, -0.05))
	_malha(banco, _cx(Vector3(1.2, 0.3, 0.05)), MADEIRA, Vector3(0, 0.48, -0.27), Vector3(-8, 0, 0))
	for x: float in [-0.5, 0.5]:
		_malha(banco, _cx(Vector3(0.06, 0.18, 0.4)), FERRO, Vector3(x, 0.09, -0.05))
		_malha(banco, _cx(Vector3(0.05, 0.36, 0.05)), FERRO, Vector3(x, 0.42, -0.28))
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.2, 0.26, 0.42)
	cs.shape = bx
	cs.position = Vector3(0, 0.13, -0.05)
	corpo.add_child(cs)
	banco.add_child(corpo)
	var seca := Color(0.55, 0.3, 0.08)
	for k in 5:
		var fp := Vector3(_rng.randf_range(-0.7, 0.7), 0.012, _rng.randf_range(0.0, 0.7))
		var folha := _esfera(banco, Vector3(0.04, 0.006, 0.025), seca.lerp(Color(0.7, 0.45, 0.12), _rng.randf()), fp)
		folha.rotation.y = _rng.randf() * TAU
	# os sinos, um no poste da porta de cada casa de perto
	for i in 3:
		_sino(i, Vilarejo.no_mundo([POSTES_VILA[i].x, POSTES_VILA[i].y, 0.0]), praca)
	if _achado(5):
		return
	var pose := {"tronco": Vector3(16, 0, 0), "cabeca": Vector3(32, 10, 0), "quadrilE": Vector3(-90, 0, 4), "quadrilD": Vector3(-90, 0, -4),
		"joelhoE": Vector3(88, 0, 0), "joelhoD": Vector3(88, 0, 0), "ombroE": Vector3(-24, -6, 0), "ombroD": Vector3(-24, 6, 0),
		"cotoveloE": Vector3(-40, 0, 0), "cotoveloD": Vector3(-40, 0, 0)}
	_robo(5, no, Vector3(0.15, 0, 0.0), 0.0, pose, 0.27)
	var cena: Node3D = _cenas[5]
	var cab := cena.find_child("cabeca", true, false) as Node3D
	if cab:
		for fp: Vector3 in [Vector3(0.1, 0.5, 0.05), Vector3(-0.08, 0.47, -0.06)]:
			var folha := _esfera(cab, Vector3(0.04, 0.006, 0.025), seca, fp)
			folha.rotation.y = fp.x * 9.0
	var om := cena.find_child("ombroE", true, false) as Node3D
	if om:
		_esfera(om, Vector3(0.04, 0.006, 0.025), seca, Vector3(0.03, 0.075, 0))
	_icone(5, no, Vector3(0.15, 2.0, 0), "sino")
	for i in 3:
		var z := Label3D.new()
		z.text = "z"
		z.font_size = 96
		z.pixel_size = 0.004
		z.outline_size = 18
		z.modulate = Color(0.95, 0.95, 1.0, 0.0)
		z.outline_modulate = Color(0.2, 0.2, 0.3, 0.0)
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		no.add_child(z)
		_zs.append(z)


## O sino `i`: um poste de madeira na porta da casa, com um braço e o sino pendurado (vermelho, amarelo ou azul).
func _sino(i: int, pe: Vector3, praca: Vector3) -> void:
	pe.y = mapa.altura(pe.x, pe.z)
	var poste := Node3D.new()
	poste.name = "PosteDoSino%d" % i
	add_child(poste)
	poste.global_position = pe
	var para := Vector3(praca.x - pe.x, 0, praca.z - pe.z).normalized()
	poste.rotation.y = atan2(para.x, para.z)
	_malha(poste, _cx(Vector3(0.1, 2.4, 0.1)), MADEIRA_ESCURA, Vector3(0, 1.2, 0))
	_malha(poste, _cx(Vector3(0.06, 0.06, 0.62)), MADEIRA_ESCURA, Vector3(0, 2.32, 0.28))
	_malha(poste, _cx(Vector3(0.05, 0.05, 0.36)), MADEIRA_ESCURA, Vector3(0, 2.18, 0.12), Vector3(45, 0, 0))
	var eixo := Node3D.new()  # o sino balança em volta daqui
	poste.add_child(eixo)
	eixo.position = Vector3(0, 2.29, 0.52)
	var cor: Color = CORES_SINO[i]
	_malha(eixo, _cil(0.02, 0.02, 0.06, 6), FERRO, Vector3(0, -0.03, 0))
	_malha(eixo, _cil(0.07, 0.17, 0.26, 18), cor, Vector3(0, -0.19, 0))
	_malha(eixo, _cil(0.175, 0.175, 0.03, 18), cor.darkened(0.25), Vector3(0, -0.315, 0))
	_esfera(eixo, Vector3(0.045, 0.045, 0.045), FERRO, Vector3(0, -0.34, 0))
	var alvo := Alvo.new()
	alvo.raio = 0.3
	alvo.meio = Vector3(0, -0.2, 0)
	alvo.trava = not _achado(5)
	alvo.set_meta("meio_altura", -0.2)
	alvo.set_meta("ficha", {"nome": "Sino", "tipo": "da vila", "linhas": ["O robô do banco dorme pesado.", "Tocar os três sinos acorda ele."]})
	eixo.add_child(alvo)
	alvo.corpo(Vector3(0.34, 0.32, 0.34), Vector3(0, -0.19, 0), 2)
	alvo.acertou.connect(func(_p: Vector3, _forte: bool) -> void: tocar_sino(i))
	_sinos.append(eixo)
	_alvos_sino.append(alvo)


## Toca o sino `i` (agir perto dele, ou um tiro): balança, soa, e o sanfoneiro mexe; com os três, ele acorda.
func tocar_sino(i: int) -> void:
	if i < 0 or i >= _sinos.size():
		return
	_sino_vel[i] = 4.5
	Som.toque3d(self, "sino_%d" % (i + 1), _sinos[i].global_position, 0.0, 14.0, 160.0)
	if _achado(5) or _acordando.has(5):
		return
	if not sinos_tocados[i]:
		sinos_tocados[i] = true
		_alvos_sino[i].trava = false
		_mexe = 1.0
		if not sinos_tocados.has(false):
			_acordar(5)


# ---------------------------------------------------------------- a cada quadro

func _process(delta: float) -> void:
	if armadura == null or get_tree().paused:
		return
	_t += delta
	var p := armadura.global_position
	# os ícones balançam e só aparecem de perto o bastante
	for k: int in _icones:
		var s := _icones[k] as Sprite3D
		if not is_instance_valid(s) or _achado(k) or _acordando.has(k):
			continue
		s.visible = s.global_position.distance_to(p) < 140.0
		s.position.y = float(s.get_meta("alto")) + sin(_t * 2.0 + k) * 0.08
	for k: int in _acordando.keys():
		_passo_acordar(k, delta)
	# a fornalha: o calor dos jatos de perto, e ela esfria devagar
	if _fornalha and not acesa and not _achado(2):
		var d := p.distance_to(_fornalha.global_position + Vector3(0, 0.6, 0))
		if d < PERTO_FORNALHA and armadura.motor_ligado():
			_esquentar(CALOR_JATO * delta)
		else:
			calor = maxf(0.0, calor - delta * 0.03)
			if _porta_brilho:
				_porta_brilho.emission_energy_multiplier = calor * 1.6
	if acesa and _luz_fornalha:
		_luz_fornalha.light_energy = 0.9 + 0.2 * sin(_t * 9.0) * sin(_t * 5.3)
	# os sinos balançam e param
	for i in _sinos.size():
		_sino_vel[i] -= (_sino_giro[i] * 26.0 + _sino_vel[i] * 1.6) * delta
		_sino_giro[i] += _sino_vel[i] * delta
		_sinos[i].rotation.x = _sino_giro[i] * 0.35
	_sanfoneiro_dormindo(delta)
	_marujo_acenando()
	_convite()


## Os "z" subindo do sanfoneiro, e a cabeça que levanta quando um sino toca.
func _sanfoneiro_dormindo(delta: float) -> void:
	if not _cenas.has(5) or _achado(5) or _acordando.has(5):
		for z in _zs:
			z.visible = false
		return
	_z_t += delta
	for i in _zs.size():
		var f := fmod(_z_t / 3.6 + i / 3.0, 1.0)
		var z := _zs[i]
		z.position = Vector3(0.25 + f * 0.25, 1.0 + f * 0.7, 0.1)
		var a := sin(f * PI) * (1.0 - _mexe)
		z.modulate.a = a
		z.outline_modulate.a = a * 0.6
		z.font_size = int(70 + f * 50)
	var cab := (_cenas[5] as Node3D).find_child("cabeca", true, false) as Node3D
	if cab:
		_mexe = maxf(0.0, _mexe - delta * 0.7)
		var levanta := sin(minf(1.0, _mexe) * PI)
		cab.rotation = Vector3(deg_to_rad(32.0 - levanta * 30.0), deg_to_rad(10.0 - levanta * 25.0), 0)


## O marujo, embaixo dos caixotes, acena devagar com a mão de fora.
func _marujo_acenando() -> void:
	if not _cenas.has(3) or _achado(3) or _acordando.has(3):
		return
	var cena: Node3D = _cenas[3]
	var c := cena.find_child("cotoveloE", true, false) as Node3D
	if c:
		c.rotation.x = deg_to_rad(-30.0 + sin(_t * 2.4) * 28.0)
	var l := cena.find_child("luvaE", true, false) as Node3D
	if l:
		l.rotation.y = deg_to_rad(60.0 + sin(_t * 2.4 + 0.6) * 20.0)


## Perto de um sino: o convite do botão de agir.
func _convite() -> void:
	var convite := ""
	var alvo := -1
	if not armadura.em_pane and not armadura.travado:
		for i in _sinos.size():
			var d := armadura.global_position.distance_to(_sinos[i].global_position - Vector3(0, 0.3, 0))
			if d < PERTO_SINO:
				convite = "{agir}  tocar o sino"
				alvo = i
	if hud:
		if convite != "":
			hud.dica = convite
			_dica_minha = convite
		elif _dica_minha != "" and hud.dica == _dica_minha:
			hud.dica = ""
			_dica_minha = ""
	if alvo >= 0 and Input.is_action_just_pressed("agir") and not armadura.escaneando and not armadura.contemplando:
		tocar_sino(alvo)


# ---------------------------------------------------------------- o alvo dos tiros

## O que se quebra, se racha, se esquenta ou se toca com as armas: responde às mesmas chamadas das máquinas
## (grupo "maquinas": tiro, estouro, espada, mergulho), mas sempre conta como desligado (as dicas, as esperas e a
## instalação de peças não o veem como máquina ligada).
class Alvo extends Node3D:
	signal acertou(ponto: Vector3, forte: bool)

	var desligada := true
	var ativo := true
	var trava := true  # a mira trava nele (os sinos já tocados e a fornalha acesa não)
	var raio := 0.6
	var meio := Vector3.ZERO
	var _corpo: StaticBody3D

	func _ready() -> void:
		add_to_group("maquinas")

	## A forma que o tiro acerta (camada 2) e, com `camadas` 3, em que o robô também esbarra.
	func corpo(tam: Vector3, pos: Vector3, camadas: int) -> void:
		_corpo = StaticBody3D.new()
		_corpo.collision_layer = camadas
		_corpo.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = tam
		cs.shape = bx
		cs.position = pos
		_corpo.add_child(cs)
		add_child(_corpo)

	func tirar_corpo() -> void:
		if _corpo:
			_corpo.queue_free()
			_corpo = null

	func centro() -> Vector3:
		return global_transform * meio

	func raio_acerto() -> float:
		return raio

	func ponto_de_trava() -> Vector3:
		return centro() if ativo and trava and is_visible_in_tree() else Vector3.INF

	func levar_tiro(ponto: Vector3, _dano := 1.0, area := 0.0) -> void:
		if ativo and is_visible_in_tree() and ponto.distance_to(centro()) <= raio + 0.35 + area:
			acertou.emit(ponto, area > 0.0)

	func levar_impacto(ponto: Vector3) -> void:
		if ativo and is_visible_in_tree() and ponto.distance_to(centro()) < 5.0:
			acertou.emit(ponto, true)

	func avancar_tempo(_seg: float) -> void:
		pass
