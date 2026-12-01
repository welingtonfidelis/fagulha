extends SceneTree
# O robô do jogo (o corpo do começo, sem melhorias) de lado, parado e voando, para o desenho dele na tela de
# carregamento (doc §173). Também grava o vulto dele voando num fundo transparente (robo_voando_alfa.png).
# Uso: godot --path . -s tools/fotos_robo_carga.gd -- --teste-vale --basico <pasta>/
var m: Node
var a: Armadura
var pasta := ""
var cam: Camera3D


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await physics_frame


func _de_lado(nome: String, dist: float, giro: float, alto: float) -> void:
	for i in 5:
		var yaw: float = m.camera.yaw
		var hv := Vector2(a.velocity.x, a.velocity.z)
		if hv.length() > 1.0:
			yaw = atan2(-hv.x, -hv.y)
		elif not is_nan(a.visual.yaw_forcado):
			yaw = a.visual.yaw_forcado
		var frente := Vector3(-sin(yaw), 0, -cos(yaw))
		var direita := Vector3(cos(yaw), 0, -sin(yaw))
		var d := (direita * cos(giro) - frente * sin(giro)).normalized()
		var p := a.global_position
		cam.fov = 30.0
		cam.global_position = p + d * dist + Vector3(0, alto, 0)
		cam.look_at(p + Vector3(0, 0.55, 0))
		cam.make_current()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/robo_carga/"
	DirAccess.make_dir_recursive_absolute(pasta)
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
	await _esp(30)
	m.ciclo.hora = 12.0
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	cam = Camera3D.new()
	m.add_child(cam)
	print("vestido: ", Corpo.vestido, " melhorias: ", Melhorias.instaladas)
	var chao := Vector3(4.0, 0.0, 44.0)
	a.teleportar(Vector3(chao.x, m.ilha.altura(chao.x, chao.z) + 0.4, chao.z), Armadura.Estado.CHAO)
	a.visual.yaw_forcado = -PI * 0.5
	await _esp(120)
	await _de_lado("p1_parado_lado", 3.0, 0.0, 0.5)
	await _de_lado("p2_parado_frente", 3.0, -PI * 0.5, 0.5)
	a.visual.yaw_forcado = NAN
	var campo := Vector3(-2908.0, 0.0, -835.0)
	var alto := Vector3(campo.x, m.ilha.altura(campo.x, campo.z) + 30.0, campo.z)
	m.camera.yaw = -PI * 0.5
	a.teleportar(alto, Armadura.Estado.VOO, Vector3(18, 0, 0))
	Input.action_press("frente")
	await _esp(90)
	await _de_lado("p3_voando_lado", 3.2, 0.0, 0.3)
	await _de_lado("p4_voando_lado_tras", 3.2, 0.5, 0.6)
	await _alfa("robo_voando_alfa")
	Input.action_release("frente")
	quit()


## O robô sozinho num fundo transparente: as malhas dele vão para a camada 20, e uma câmera numa SubViewport
## (que divide o mundo com o jogo e por isso tem o mesmo sol) só enxerga essa camada.
func _alfa(nome: String) -> void:
	const CAMADA := 1 << 19
	for g: GeometryInstance3D in a.visual.find_children("*", "GeometryInstance3D", true, false):
		g.layers = CAMADA
	# as chamas dos jatos ficam de fora: a tela de carregamento desenha as dela, tremendo, onde elas saem
	var chamas: Array[Node3D] = []
	chamas.append_array(a.visual.chamas)
	chamas.append_array(a.visual.chamas_pequenas)
	for ch in chamas:
		ch.visible = false
	var mats := [a.visual.mat_chama, a.visual.mat_chama_fraca, a.visual.mat_chama_tiro]
	for mi: MeshInstance3D in a.visual.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override in mats:
			mi.visible = false
		for k in mi.get_surface_override_material_count():
			if mi.get_surface_override_material(k) in mats and mi.get_surface_override_material(k) != null:
				mi.visible = false
	for g: GeometryInstance3D in a.visual.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree():
			var mat: Material = g.material_override
			if mat == null and g is MeshInstance3D and (g as MeshInstance3D).mesh:
				mat = (g as MeshInstance3D).mesh.surface_get_material(0)
			var info := ""
			if mat is StandardMaterial3D:
				info = "%s unshaded=%s" % [(mat as StandardMaterial3D).albedo_color, (mat as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED]
			elif mat is ShaderMaterial:
				info = "shader " + String((mat as ShaderMaterial).shader.resource_path)
			print("GEO ", g.name, " ", info)
	var sv := SubViewport.new()
	sv.size = Vector2i(1400, 700)
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	m.add_child(sv)
	var c := Camera3D.new()
	c.cull_mask = CAMADA
	var amb := Environment.new()
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.9, 0.93, 1.0)
	amb.ambient_light_energy = 0.55
	amb.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	c.environment = amb
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 1.45
	sv.add_child(c)
	# uma luz de frente e de cima, só para o robô
	var luz := DirectionalLight3D.new()
	luz.light_cull_mask = CAMADA
	luz.light_energy = 1.6
	sv.add_child(luz)
	for i in 8:
		var yaw := atan2(-a.velocity.x, -a.velocity.z)
		var direita := Vector3(cos(yaw), 0, -sin(yaw))
		var p := a.global_position + Vector3(0, 0.35, 0)
		c.global_position = p + direita * 6.0
		c.look_at(p)
		luz.global_position = p + direita * 4.0 + Vector3(0, 4.0, 0)
		luz.look_at(p)
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)
	for ch in chamas:
		print("CHAMA ", ch.name, " ", c.unproject_position(ch.global_position))
