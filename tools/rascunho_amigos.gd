extends SceneTree
# Rascunho dos amigos novos no jogo (2026-11-28): fotos para o usuário aprovar antes de implementar.
# Os modelos novos vêm do Blender (tools/vale/amigos_rascunho.py e cachorro_rascunho.py, com EXPORTAR e POSE) e
# são lidos aqui direto do disco (GLTFDocument), sem entrar no projeto.
#   --retratos <pasta>/            um retrato de cada amigo em PNG transparente (para montar o mural)
#   --festa <pasta>/               a festa na fogueira da base, de noite, com todos e fogos no céu
#   --mural <pasta>/ <textura.png> [--outro-lado|--no-quadro] o mural dos amigos na parede atrás do sofá
# godot --path . -s tools/rascunho_amigos.gd -- --teste-vale --festa <pasta>/
var m: Node
var a: Armadura
var cam: Camera3D
var pasta := ""
var glb_dir := ""
var _mats := {}
const PAPEL := Color(0.93, 0.88, 0.78)


func _initialize() -> void:
	_rodar()


func _quadros(n: int) -> void:
	for i in n:
		await process_frame


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var modo := ""
	var textura := ""
	for i in args.size():
		if args[i] in ["--retratos", "--festa", "--mural"]:
			modo = args[i]
			pasta = args[i + 1] if i + 1 < args.size() else "/tmp/rascunho_amigos/"
			if modo == "--mural" and i + 2 < args.size():
				textura = args[i + 2]
	DirAccess.make_dir_recursive_absolute(pasta)
	glb_dir = ProjectSettings.globalize_path("res://tools/capturas/amigos/rascunho/glb/")
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
		await process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	if m.pausa.visible:
		m.pausa.call("_continuar")
	paused = false
	await _quadros(30)
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	a.recomecar()
	m.ciclo.chovendo = false
	m.ciclo.chuva = 0.0
	m.ciclo.parado = true
	await _quadros(20)
	for c in m.get_children():
		if c is CanvasLayer:
			c.visible = false
	cam = Camera3D.new()
	root.add_child(cam)
	cam.current = true
	if modo == "--retratos":
		await _retratos()
	elif modo == "--festa":
		await _festa()
	elif modo == "--mural":
		await _mural(textura)
	print("pronto")
	quit()


# ---------------------------------------------------------------- os modelos

func _glb(nome: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	var err := doc.append_from_file(glb_dir + nome + ".glb", st)
	if err != OK:
		push_error("não leu " + nome)
		return Node3D.new()
	var cena := doc.generate_scene(st) as Node3D
	_pintar(cena, false)
	return cena


func _cor_solida(c: Color, borda := 0.18) -> ShaderMaterial:
	var chave := c.to_html() + str(borda)
	if not _mats.has(chave):
		var mt := ShaderMaterial.new()
		mt.shader = load("res://scripts/shaders/vale_solido.gdshader")
		mt.set_shader_parameter("cor", c)
		mt.set_shader_parameter("brilho_borda", borda)
		_mats[chave] = mt
	return _mats[chave]


## As placas no estilo do vale (como o AmigoRobo), as chamas e a lâmina escondidas, o que brilha e o que é
## transparente ficam como vieram.
func _pintar(cena: Node, chamas: bool, detalhe := Color(0, 0, 0, 0)) -> void:
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var nome := String(mi.name).to_lower()
		if nome.begins_with("lamina") or ((nome.begins_with("chama") or nome.begins_with("c_chama")) and not chamas):
			mi.visible = false
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if mat == null or mat.emission_enabled or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var c := mat.albedo_color
			if detalhe.a > 0.0 and mat.resource_name == "detalhe":
				c = detalhe
			mi.set_surface_override_material(s, _cor_solida(c))


func _junta(cena: Node, nome: String) -> Node3D:
	return cena.find_child(nome, true, false) as Node3D


func _g(cena: Node, nome: String, x: float, y := 0.0, z := 0.0) -> void:
	var no := _junta(cena, nome)
	if no:
		no.rotation = Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))


func _robo_res(caminho: String, detalhe := Color(0, 0, 0, 0)) -> Node3D:
	var cena := (load(caminho) as PackedScene).instantiate() as Node3D
	_pintar(cena, false, detalhe)
	return cena


func _sentado(cena: Node) -> void:
	_g(cena, "quadrilE", -88, 0, 3)
	_g(cena, "quadrilD", -88, 0, -3)
	_g(cena, "joelhoE", 86)
	_g(cena, "joelhoD", 86)


func _dancando(cena: Node, k: int) -> void:
	var s := 1.0 if k % 2 == 0 else -1.0
	_g(cena, "ombroE", -20, 0, 130 + s * 20)
	_g(cena, "ombroD", -20, 0, -130 + s * 20)
	_g(cena, "cotoveloE", -30)
	_g(cena, "cotoveloD", -30)
	_g(cena, "quadrilE" if s > 0 else "quadrilD", -45)
	_g(cena, "joelhoE" if s > 0 else "joelhoD", 60)
	_g(cena, "tronco", 0, s * 12, s * 8)


func _por(no: Node3D, onde: Vector3, olha: Vector3) -> void:
	m.add_child(no)
	var d := olha - onde
	d.y = 0.0
	no.global_position = onde
	no.rotation.y = atan2(d.x, d.z)  # os robôs olham para +Z


func _chao(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 6.0)
	q.exclude = [a.get_rid()]
	var r := a.get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if r else m.ilha.altura(p.x, p.z)


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, _chao(p), p.z)


func _foto(nome: String, recorte := Rect2i()) -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if recorte.size.x > 0:
		img = img.get_region(recorte)
	img.save_jpg(pasta + nome + ".jpg", 0.92)
	print("foto ", nome)
	return img


func _olhar(de: Vector3, para: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = de
	cam.look_at(para, Vector3.UP)


# ---------------------------------------------------------------- a base

## A fogueira, o lado aberto (para o campo) e a direita de quem olha do campo para a fogueira.
func _roda() -> Array:
	var f := BaseLar.fogueira
	var media := Vector3.ZERO
	var bancos: Array = []
	for s: Array in Armadura.assentos:
		var p: Vector3 = s[0]
		if Vector2(p.x - f.x, p.z - f.z).length() < 3.5:
			bancos.append(s)
			media += Vector3(p.x - f.x, 0, p.z - f.z)
	var aberto := -media.normalized()
	var direita := aberto.cross(Vector3.UP).normalized()
	return [f, aberto, direita, bancos]


func _festa() -> void:
	m.ciclo.hora = 21.3
	await _quadros(30)
	var roda := _roda()
	var f: Vector3 = roda[0]
	var ab: Vector3 = roda[1]
	var dr: Vector3 = roda[2]
	var bancos: Array = roda[3]
	print("bancos na roda: ", bancos.size())
	# os assentos mais de trás, mais à esquerda e mais à direita de quem olha do campo
	var tras: Array = bancos[0]
	var esq: Array = bancos[0]
	var dir: Array = bancos[0]
	for s: Array in bancos:
		var rel: Vector3 = (s[0] as Vector3) - f
		if rel.dot(ab) < ((tras[0] as Vector3) - f).dot(ab):
			tras = s
		if rel.dot(dr) > ((dir[0] as Vector3) - f).dot(dr):
			dir = s
		if rel.dot(dr) < ((esq[0] as Vector3) - f).dot(dr):
			esq = s
	# (dr aponta para a esquerda de quem olha do campo) o nosso robô senta no banco da direita, o antigo no de
	# trás, o mergulhador no da esquerda
	a.teleportar(esq[2], Armadura.Estado.CHAO)
	await _quadros(5)
	a._sentar_em(esq)
	for i in 90:
		await physics_frame
	var antigo := _robo_res("res://assets/vale/robo_v1.glb")
	_sentado(antigo)
	_por(antigo, (tras[0] as Vector3) - Vector3(0, 0.42, 0) + (tras[1] as Vector3) * 0.02, (tras[0] as Vector3) + (tras[1] as Vector3))
	var merg := _robo_res("res://assets/vale/robo_v3.glb")
	_sentado(merg)
	_g(merg, "cabeca", 0, 18)
	_por(merg, (dir[0] as Vector3) - Vector3(0, 0.42, 0), (dir[0] as Vector3) + (dir[1] as Vector3))
	# o foguista atrás da fogueira, cutucando com a pá
	var lado_fog := (-ab * 0.55 + dr * 0.8).normalized()
	var fog := _glb("foguista_festa")
	_por(fog, _no_chao(f + lado_fog * 0.95), f)
	# o sanfoneiro no toco, na frente e à direita, virado para a roda e para quem chega
	var p_sanf := f + ab * 1.35 + dr * 1.3
	var sanf := _glb("sanfoneiro_festa")
	_por(sanf, _no_chao(p_sanf), p_sanf + ((f - p_sanf).normalized() + ab * 1.1).normalized())
	# o marujo e o jardineiro dançando
	var p_mar := f + ab * 2.0 - dr * 1.05
	var mar := _glb("marujo_festa")
	_por(mar, _no_chao(p_mar), p_mar + ab + dr * 0.4)
	var p_jar := f + ab * 2.25 + dr * 0.25
	var jar := _glb("jardineiro_festa")
	_por(jar, _no_chao(p_jar), p_jar + ab - dr * 0.5)
	# os cinco pequenos numa roda, à esquerda
	var centro_minis := f + ab * 2.85 + dr * 2.05
	for k in MiniRobos.CORES.size():
		var mini := _robo_res("res://assets/vale/robo_v2.glb", MiniRobos.CORES[k])
		mini.scale = Vector3.ONE * 0.42
		_dancando(mini, k)
		var ang := TAU * k / MiniRobos.CORES.size()
		var pm := centro_minis + Vector3(cos(ang), 0, sin(ang)) * 0.62
		_por(mini, _no_chao(pm), centro_minis)
	# o cachorro sentado no chão, do lado do nosso robô
	var cao := _glb("cachorro_sentado")
	var p_cao := (esq[0] as Vector3) + ab * 1.15 + dr * 0.25
	_por(cao, _no_chao(p_cao), f)
	# a raposa amiga deitada perto do banco do antigo
	var raposa := BichoVisual.criar("fox", 0.55, null)
	m.add_child(raposa)
	raposa.global_position = _no_chao((tras[0] as Vector3) + ab * 0.75 + dr * 1.25)
	raposa.look_at(raposa.global_position + (raposa.global_position - f), Vector3.UP)
	# fogos no céu, atrás da base
	var cores := [Color(1.0, 0.35, 0.3), Color(1.0, 0.85, 0.25), Color(0.4, 0.85, 1.0), Color(0.75, 0.45, 1.0), Color(0.5, 1.0, 0.5)]
	for k in 5:
		var c: Vector3 = f - ab * (26.0 + k * 3.0) + dr * (-18.0 + k * 9.0) + Vector3.UP * (15.0 + (k % 3) * 4.0)
		_fogo(c, cores[k], 4.0 + (k % 2) * 1.5)
	await _quadros(20)
	var olho := f + ab * 7.6 + Vector3.UP * 2.7 - dr * 0.6
	_olhar(olho, f + Vector3.UP * 0.75 + ab * 0.6, 52.0)
	await _foto("festa_perto")
	_olhar(f + ab * 12.0 + Vector3.UP * 1.6 + dr * 1.5, f + Vector3.UP * 5.0 - ab * 4.0, 62.0)
	await _foto("festa_ceu")
	_olhar(f - ab * 0.6 - dr * 3.9 + Vector3.UP * 1.9, f + ab * 1.5 + dr * 1.0 + Vector3.UP * 0.55, 54.0)
	await _foto("festa_roda")


## Um fogo de artifício aberto: pontos acesos numa casca, com um rastro curto para dentro, e uma luz.
func _fogo(c: Vector3, cor: Color, raio: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 3.0
	var bola := SphereMesh.new()
	bola.radius = 0.16
	bola.height = 0.32
	bola.radial_segments = 6
	bola.rings = 3
	var risco := BoxMesh.new()
	risco.size = Vector3(0.05, 0.05, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 7.0 + c.z)
	for i in 70:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var p := c + d * raio * rng.randf_range(0.85, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = bola
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(mi)
		mi.global_position = p
		var r := MeshInstance3D.new()
		r.mesh = risco
		r.material_override = mat
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_child(r)
		r.global_position = p - d * 0.55
		r.look_at(p + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 2.0
	luz.omni_range = 30.0
	m.add_child(luz)
	luz.global_position = c


# ---------------------------------------------------------------- os retratos (para o mural)

func _retratos() -> void:
	m.ciclo.hora = 10.0
	await _quadros(30)
	# um mundo só para os retratos, de fundo transparente: o recorte e a sombra saem no PIL
	var vp := SubViewport.new()
	vp.size = Vector2i(1400, 1400)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var we := root.find_children("*", "WorldEnvironment", true, false)
	var env: Environment = (we[0] as WorldEnvironment).environment.duplicate() if not we.is_empty() else Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.fog_enabled = false
	env.volumetric_fog_enabled = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.ambient_light_energy = 0.2
	env.glow_enabled = false
	var c := Camera3D.new()
	c.environment = env
	c.fov = 30.0
	vp.add_child(c)
	c.current = true
	var sol := DirectionalLight3D.new()
	sol.light_energy = 0.58
	sol.light_color = Color(1.0, 0.95, 0.86)
	vp.add_child(sol)
	sol.look_at_from_position(Vector3.ZERO, Vector3(0.45, -0.75, -0.55), Vector3.UP)
	var luz2 := DirectionalLight3D.new()
	luz2.light_energy = 0.18
	luz2.light_color = Color(0.75, 0.82, 1.0)
	vp.add_child(luz2)
	luz2.look_at_from_position(Vector3.ZERO, Vector3(-0.6, -0.2, 0.4), Vector3.UP)
	var lista := [
		["antigo", func() -> Node3D: return _robo_res("res://assets/vale/robo_v1.glb")],
		["mergulhador", func() -> Node3D: return _robo_res("res://assets/vale/robo_v3.glb")],
		["pequenos", func() -> Node3D: return _pequenos()],
		["raposa", func() -> Node3D: return BichoVisual.criar("fox", 0.55, null)],
		["ave", func() -> Node3D: return _ave()],
		["cachorro", func() -> Node3D: return _glb("cachorro_sentado")],
		["foguista", func() -> Node3D: return _glb("foguista_pe")],
		["marujo", func() -> Node3D: return _glb("marujo_pe")],
		["jardineiro", func() -> Node3D: return _glb("jardineiro_pe")],
		["sanfoneiro", func() -> Node3D: return _glb("sanfoneiro_pe")],
	]
	for item: Array in lista:
		var nome: String = item[0]
		var no: Node3D = (item[1] as Callable).call()
		vp.add_child(no)
		no.position = Vector3.ZERO
		# os robôs olham para +Z, onde fica a câmera, um pouco de lado
		no.rotation.y = 0.35 if nome != "ave" else PI * 0.5 + 0.25
		if nome == "raposa":
			no.rotation.y += PI
		await _quadros(4)
		var caixa := _caixa(no)
		var meio := caixa.get_center()
		var tam := maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z))
		# folgado de propósito: o PIL recorta pelo transparente (o osso animado da ave não cabe no AABB)
		var dist := tam * 2.6 + 0.4
		c.look_at_from_position(meio + Vector3(0, tam * 0.18, dist), meio, Vector3.UP)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png(pasta + "retrato_" + nome + ".png")
		print("foto retrato_", nome)
		no.queue_free()
		await _quadros(2)


func _caixa(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeiro := true
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible:
			continue
		var b := mi.global_transform * mi.get_aabb()
		caixa = b if primeiro else caixa.merge(b)
		primeiro = false
	return caixa


func _pequenos() -> Node3D:
	var grupo := Node3D.new()
	for k in MiniRobos.CORES.size():
		var mini := _robo_res("res://assets/vale/robo_v2.glb", MiniRobos.CORES[k])
		mini.scale = Vector3.ONE * 0.42
		grupo.add_child(mini)
		mini.position = Vector3((k - 2) * 0.34, 0, -absf(k - 2) * 0.12)
		_g(mini, "ombroE" if k % 2 == 0 else "ombroD", -20, 0, 130 if k % 2 == 0 else -130)
	return grupo


func _ave() -> Node3D:
	var modelo := (load(NinhoAve.AVE_MODELO) as PackedScene).instantiate() as Node3D
	var larg := 0.0
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var cx := mi.get_aabb()
		larg = maxf(larg, maxf(cx.size.x, maxf(cx.size.y, cx.size.z)))
	if larg > 0.001:
		modelo.scale = Vector3.ONE * (2.0 / larg)
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if mat:
				mi.set_surface_override_material(s, _cor_solida(NinhoAve.CORES_AVE.get(String(mat.resource_name), mat.albedo_color), 0.15))
	var ap := modelo.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		var anim := ap[0] as AnimationPlayer
		var nomes := anim.get_animation_list()
		for n in nomes:
			if String(n).to_lower().contains("fly"):
				anim.play(n)
				anim.seek(0.35, true)
				anim.pause()
				break
	return modelo


# ---------------------------------------------------------------- o mural

func _mural(textura: String) -> void:
	m.ciclo.hora = 16.5
	await _quadros(30)
	var quadro := root.find_child("Quadro_pictureframe_large_B", true, false) as Node3D
	if quadro == null:
		push_error("sem o quadro grande da parede")
		return
	var c0 := quadro.global_position
	var para_sala := BaseLar.sofa - c0
	para_sala.y = 0.0
	para_sala = para_sala.normalized()
	var direita := Vector3.UP.cross(para_sala).normalized()
	var lado := 1.0
	var escala := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg == "--outro-lado":
			lado = -1.0
		elif arg == "--no-quadro":
			lado = 0.0
	var centro := c0 + direita * lado * 2.75 - Vector3.UP * 0.25 + para_sala * 0.04
	if lado == 0.0:
		# no lugar do quadro grande, em cima do sofá: some com os quadros que ficariam por baixo
		escala = 0.85
		centro = c0 + para_sala * 0.04
		for q: Node in root.find_children("Quadro_*", "Node3D", true, false):
			var dq := (q as Node3D).global_position - centro
			if absf(dq.dot(para_sala)) < 0.6 and absf(dq.dot(direita)) < 1.15 * escala + 0.5 and absf(dq.y) < 0.72 * escala + 0.25:
				(q as Node3D).visible = false
				print("escondeu ", q.name)
	var placa := Node3D.new()
	m.add_child(placa)
	placa.scale = Vector3.ONE * escala
	placa.global_position = centro
	placa.look_at(centro + para_sala, Vector3.UP)
	placa.rotate_object_local(Vector3.UP, PI)  # a frente do quadro (+Z) para a sala
	var moldura := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.3, 1.45, 0.06)
	moldura.mesh = bm
	moldura.material_override = _cor_solida(Color(0.36, 0.22, 0.12))
	placa.add_child(moldura)
	var tela := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.16, 1.31)
	tela.mesh = qm
	var mt := StandardMaterial3D.new()
	var img := Image.load_from_file(textura)
	mt.albedo_texture = ImageTexture.create_from_image(img)
	mt.roughness = 0.9
	tela.material_override = mt
	placa.add_child(tela)
	tela.position = Vector3(0, 0, 0.035)
	a.teleportar(_no_chao(centro + para_sala * 12.0) + Vector3.UP * 0.1, Armadura.Estado.CHAO)
	await _quadros(40)
	_olhar(centro + para_sala * 2.9 + Vector3.UP * 0.1, centro, 42.0)
	await _foto("mural_perto")
	_olhar(centro + para_sala * 5.5 - direita * lado * 1.8 + Vector3.UP * 0.5, centro - direita * lado * 1.4 - Vector3.UP * 0.3, 55.0)
	await _foto("mural_parede")
