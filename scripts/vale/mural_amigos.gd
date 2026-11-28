class_name MuralAmigos
extends Node3D
## O mural dos amigos (2026-11-28, doc §170; o filho do usuário chama de "amigos" os robôs achados que vão para
## a base). Um quadro de cortiça no lugar do quadro grande em cima do sofá, com uma foto para cada um dos dez:
## o antigo, o mergulhador, os pequenos, a raposa, a ave, o cachorrinho e os quatro robôs da terra nova. Quem
## ainda não foi achado é uma silhueta com a figura do lugar onde mora (a pista, sem texto); quem foi achado
## ganha a foto colorida quando o robô chega perto do mural: um brilho, o som de festa e um pontinho aceso na
## fita de baixo. Com os dez, toda noite de festa na fogueira tem fogos de artifício.
## A arte é de tools/mural_amigos.py (o quadro, as fotos, os pontos e o mural.json com os lugares em pixels).
## Quem cria passa `armadura`, `hud`, `robos`, `minis`, `ninho`, `raposa` e `cachorro` (os que existirem).

const PASTA := "res://assets/vale/amigos/mural/"
const ORDEM := ["antigo", "mergulhador", "pequenos", "raposa", "ave", "cachorro", "foguista", "marujo", "jardineiro", "sanfoneiro"]
const ESCALA := 0.85
const MOLDURA := Vector3(2.3, 1.45, 0.06)
const TELA := Vector2(2.16, 1.31)
const PERTO := 7.5  # o robô a essa distância do mural: as fotos novas aparecem
const ENTRE := 1.3  # segundos entre uma foto nova e a próxima
const CORES_FOGOS := [Color(1.0, 0.35, 0.3), Color(1.0, 0.8, 0.25), Color(0.4, 0.75, 1.0), Color(0.6, 1.0, 0.45), Color(1.0, 0.5, 0.9)]

signal completou

## Testes e fotos.
var vistos: Array = []  # os que já estão com a foto no mural (o save guarda em "mural")
var fogos := 0

var armadura: Armadura
var hud: Hud
var robos: RoboAntigo
var minis: MiniRobos
var ninho: NinhoAve
var raposa: RaposaAmiga
var cachorro: CachorroVoador
var placa: Node3D

var _fotos := {}  # nome -> MeshInstance3D
var _pontos: Array[MeshInstance3D] = []
var _fila: Array = []
var _fila_t := 0.0
var _olha_t := 0.0
var _fogo_t := 4.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1010
	if Guardado.ativo:
		var g = Guardado.progresso("mural")
		if g is Array:
			vistos = (g as Array).duplicate()
	for i in 6:
		await get_tree().physics_frame
	_montar()


## O amigo `nome` já foi achado no jogo?
func achado(nome: String) -> bool:
	match nome:
		"antigo", "mergulhador", "foguista", "marujo", "jardineiro", "sanfoneiro":
			return robos != null and robos.achados[RoboAntigo.TIPOS.find(nome)]
		"pequenos":
			return minis != null and minis.achados
		"raposa":
			return raposa != null and raposa._amiga
		"ave":
			return ninho != null and ninho.achada
		"cachorro":
			return cachorro != null and cachorro.amigo
	return false


func _montar() -> void:
	var quadro := get_tree().root.find_child("Quadro_pictureframe_large_B", true, false) as Node3D
	if quadro == null or not BaseLar.sofa.is_finite():
		return
	var c0 := quadro.global_position
	var para_sala := BaseLar.sofa - c0
	para_sala.y = 0.0
	para_sala = para_sala.normalized()
	var direita := Vector3.UP.cross(para_sala).normalized()
	var centro := c0 + para_sala * 0.04
	# no lugar do quadro grande: somem os quadros que ficariam por baixo
	for q: Node in get_tree().root.find_children("Quadro_*", "Node3D", true, false):
		var dq := (q as Node3D).global_position - centro
		if absf(dq.dot(para_sala)) < 0.6 and absf(dq.dot(direita)) < 1.15 * ESCALA + 0.5 and absf(dq.y) < 0.72 * ESCALA + 0.25:
			(q as Node3D).visible = false
	# o desenho das crianças do Faísca ficava embaixo do quadro grande: vai para o lado do mural
	if is_instance_valid(BaseLar.desenho):
		var d := BaseLar.desenho
		var lado := (d.global_position - centro).dot(direita)
		d.global_position += direita * ((MOLDURA.x * 0.5 * ESCALA + 0.3) * (1.0 if lado >= 0.0 else -1.0) - lado * 0.0) + Vector3.UP * 0.35
	placa = Node3D.new()
	placa.name = "MuralDosAmigos"
	add_child(placa)
	placa.global_position = centro
	placa.look_at(centro + para_sala, Vector3.UP)
	placa.rotate_object_local(Vector3.UP, PI)  # a frente do quadro (+Z) para a sala
	placa.scale = Vector3.ONE * ESCALA
	var moldura := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = MOLDURA
	moldura.mesh = bm
	moldura.material_override = AmigoRobo.cor_solida(Color(0.36, 0.22, 0.12), 0.1)
	placa.add_child(moldura)
	var tela := _quad(PASTA + "quadro.jpg", TELA, Vector3(0, 0, 0.032), false)
	placa.add_child(tela)
	var dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "mural.json"))
	if not dados is Dictionary:
		return
	var tam: Array = dados["tam"]
	var px := Vector2(float(tam[0]), float(tam[1]))
	var i := 0
	for f: Dictionary in dados["polaroides"]:
		var nome := String(f["nome"])
		var r := Rect2(float(f["x"]), float(f["y"]), float(f["w"]), float(f["h"]))
		var meio := r.get_center()
		var pos := Vector3((meio.x / px.x - 0.5) * TELA.x, (0.5 - meio.y / px.y) * TELA.y, 0.036 + i * 0.0006)
		var visto := vistos.has(nome)
		var mi := _quad(PASTA + nome + ("_sim" if visto else "_nao") + ".png", Vector2(r.size.x / px.x * TELA.x, r.size.y / px.y * TELA.y), pos, true)
		mi.name = "Foto_" + nome
		placa.add_child(mi)
		_fotos[nome] = mi
		i += 1
	var k := 0
	for p: Dictionary in dados["pontos"]:
		var c := Vector2(float(p["cx"]), float(p["cy"]))
		var lado := float(p["r"]) * 2.6 / px.x * TELA.x
		var mi := _quad(PASTA + "ponto_%d.png" % k, Vector2(lado, lado), Vector3((c.x / px.x - 0.5) * TELA.x, (0.5 - c.y / px.y) * TELA.y, 0.034), true)
		mi.visible = k < vistos.size()
		placa.add_child(mi)
		_pontos.append(mi)
		k += 1


func _quad(textura: String, tam: Vector2, pos: Vector3, recorte: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load(textura)
	mt.roughness = 0.9
	if recorte:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mt
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(delta: float) -> void:
	if armadura == null or placa == null or get_tree().paused:
		return
	# o robô perto do mural: entram na fila os achados que ainda não têm foto
	_olha_t -= delta
	if _olha_t <= 0.0:
		_olha_t = 0.5
		var d := armadura.global_position - placa.global_position
		if Vector2(d.x, d.z).length() < PERTO and absf(d.y) < 4.0:
			for nome: String in ORDEM:
				if achado(nome) and not vistos.has(nome) and not _fila.has(nome):
					_fila.append(nome)
	if not _fila.is_empty():
		_fila_t -= delta
		if _fila_t <= 0.0:
			_fila_t = ENTRE
			mostrar(_fila.pop_front())
	_os_fogos(delta)


## A foto de `nome` aparece no mural: brilho, um pulinho da foto, o som de festa e mais um ponto aceso.
func mostrar(nome: String) -> void:
	if vistos.has(nome) or not _fotos.has(nome):
		return
	vistos.append(nome)
	if Guardado.ativo:
		Guardado.por_progresso("mural", vistos)
	var mi := _fotos[nome] as MeshInstance3D
	(mi.material_override as StandardMaterial3D).albedo_texture = load(PASTA + nome + "_sim.png")
	mi.scale = Vector3.ONE * 1.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# o brilho: um quadro branco por cima que some
	var brilho := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = (mi.mesh as QuadMesh).size * 1.15
	brilho.mesh = q
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mb.albedo_color = Color(1.0, 0.95, 0.8, 0.9)
	brilho.material_override = mb
	brilho.position = mi.position + Vector3(0, 0, 0.01)
	placa.add_child(brilho)
	var tb := brilho.create_tween()
	tb.tween_property(mb, "albedo_color:a", 0.0, 0.9)
	tb.tween_callback(brilho.queue_free)
	var n := vistos.size()
	if n - 1 < _pontos.size():
		_pontos[n - 1].visible = true
	Som.toque3d(self, "festa", placa.global_position, -3.0, 6.0, 40.0)
	if n == ORDEM.size():
		completou.emit()
		if hud:
			hud.avisar("Os dez amigos!", "nas noites de festa na fogueira tem fogos")


# ---------------------------------------------------------------- os fogos

## Com os dez amigos no mural, na festa da fogueira (o anoitecer até 23h30), um foguete de vez em quando.
func _os_fogos(delta: float) -> void:
	if vistos.size() < ORDEM.size() or not BaseLar.fogueira.is_finite():
		return
	if not AmigoRobo.festa_agora(get_tree()):
		return
	if armadura.global_position.distance_to(BaseLar.fogueira) > 160.0:
		return
	_fogo_t -= delta
	if _fogo_t <= 0.0:
		_fogo_t = _rng.randf_range(4.0, 8.0)
		soltar_fogo()


## Um foguete sobe do campo da base, deixando rastro, e estoura no alto numa bola de cor.
func soltar_fogo() -> void:
	fogos += 1
	var tb := BaseVale.t_base
	var de := tb * Vector3(_rng.randf_range(2.0, 11.0), 0.0, _rng.randf_range(-16.0, -12.0))
	de.y = BaseLar.fogueira.y
	var ate := de + Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(20.0, 27.0), _rng.randf_range(-3.0, 3.0))
	var cor: Color = CORES_FOGOS[_rng.randi() % CORES_FOGOS.size()]
	var foguete := MeshInstance3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.09
	bola.height = 0.18
	bola.radial_segments = 6
	bola.rings = 3
	foguete.mesh = bola
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.albedo_color = Color(1.0, 0.9, 0.7)
	foguete.material_override = mf
	foguete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foguete)
	foguete.global_position = de
	var rastro := _faiscas(Color(1.0, 0.75, 0.4), 40, 0.7, 0.6, 0.03)
	foguete.add_child(rastro)
	rastro.emitting = true
	Som.toque3d(self, "fogos_sobe", de, -6.0, 20.0, 260.0)
	var tw := foguete.create_tween()
	tw.tween_property(foguete, "global_position", ate, 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: _estourar(ate, cor))
	tw.tween_callback(foguete.queue_free)


func _estourar(onde: Vector3, cor: Color) -> void:
	var p := _faiscas(cor, 110, 1.9, 0.0, 0.17)
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -3.0, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	add_child(p)
	p.global_position = onde
	p.emitting = true
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 2.5
	luz.omni_range = 40.0
	add_child(luz)
	luz.global_position = onde
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 0.0, 1.2)
	tw.tween_interval(1.4)
	tw.tween_callback(luz.queue_free)
	tw.tween_callback(p.queue_free)
	Som.toque3d(self, "fogos_%d" % (1 + _rng.randi() % 2), onde, 0.0, 40.0, 400.0)


## Faíscas que brilham e somem (o rastro do foguete e o estouro).
func _faiscas(cor: Color, n: int, vida: float, vel: float, tam: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = n
	p.lifetime = vida
	p.local_coords = false
	p.direction = Vector3.DOWN
	p.spread = 25.0
	p.initial_velocity_min = vel * 0.5
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, -1.0, 0)
	var bola := SphereMesh.new()
	bola.radius = tam
	bola.height = tam * 2.0
	bola.radial_segments = 4
	bola.rings = 2
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bola.material = m
	p.mesh = bola
	var g := Gradient.new()
	var clara := cor.lightened(0.45)
	g.set_color(0, Color(clara.r, clara.g, clara.b, 1.0))
	g.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	g.add_point(0.55, Color(cor.r, cor.g, cor.b, 1.0))
	p.color_ramp = g
	return p
