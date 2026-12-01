extends SceneTree
# Fotos e medidas para a compressão das texturas (doc §175): os lugares que usam as texturas grandes (a base, o
# mural, o vilarejo, a mata e um acampamento), cada um com a memória de textura da placa e o tempo de quadro.
# Uso: godot --path . -s tools/fotos_texturas.gd -- --teste-vale <pasta>/ [--sem-fotos]
var m: Node
var pasta := ""
var livre: Camera3D


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nome: String) -> void:
	await _esp(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)


func _medir(rotulo: String) -> void:
	var vp := root
	await _esp(20)
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	var n := 120
	for q in n:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var total := (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("PERF %-24s quadro %5.2f ms | placa %5.2f ms" % [rotulo, total, gpu / n])


func _olhar(de: Vector3, para: Vector3) -> void:
	var v: Vale = m.ilha
	m.armadura.teleportar(Vector3(de.x, v.altura(de.x, de.z) + 0.4, de.z) + Vector3(0, 0, 3), Armadura.Estado.CHAO)
	livre.global_position = de
	livre.look_at(para)
	await _esp(90)


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	for x in args:
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/texturas/"
	DirAccess.make_dir_recursive_absolute(pasta)
	Main.abertura_vista = true
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	while m.get("pausa") == null or not (m.get("pausa") as Node).is_inside_tree():
		await process_frame
	for c in m.get_children():
		if c.get_script() and String(c.get_script().resource_path).ends_with("testes_vale.gd"):
			c.queue_free()
	await _esp(60)
	m.ciclo.hora = 10.0
	m.hud.visible = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	livre = Camera3D.new()
	m.add_child(livre)
	livre.fov = 70.0
	livre.far = 4000.0
	livre.make_current()
	var v: Vale = m.ilha
	var chao := func(x: float, z: float, alto: float) -> Vector3: return Vector3(x, v.altura(x, z) + alto, z)
	var vila := Vector2(-756.0, -2592.0)
	var acamp := Vector2(-160, 940)
	var pontos: Array = [
		["b1_base_do_campo", chao.call(2, 46, 2.5), chao.call(0, 0, 1.0)],
		["b2_base_faisca", BaseVale.faisca_em + Vector3(3.5, 2.0, 4.0), BaseVale.faisca_em + Vector3(0, 0.4, 0)],
		["b3_base_cilindro", BaseVale.boca_cilindro + Vector3(5.5, 1.2, 4.5), BaseVale.boca_cilindro],
		["v1_vilarejo_praca", chao.call(vila.x, vila.y + 26, 1.7), chao.call(vila.x, vila.y, 3.0)],
		["v2_vilarejo_do_alto", chao.call(vila.x + 45, vila.y + 45, 30.0), chao.call(vila.x, vila.y, 0.0)],
		["m1_mata_no_chao", chao.call(140, -600, 1.6), chao.call(100, -640, 3.0)],
		["a1_acampamento", chao.call(acamp.x + 3, acamp.y - 16, 2.2), chao.call(acamp.x, acamp.y, 0.8)],
	]
	var mural: Node3D = m.mural.placa if m.get("mural") and m.mural and is_instance_valid(m.mural.placa) else null
	if mural:
		var frente := mural.global_basis.z.normalized()
		pontos.insert(3, ["b4_mural", mural.global_position + frente * 2.6 + Vector3(0, -0.1, 0), mural.global_position])
	print("TEXTURAS na placa %.1f MB | vídeo %.1f MB | memória do motor %.1f MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	for pt: Array in pontos:
		await _olhar(pt[1], pt[2])
		if not "--sem-fotos" in args:
			await _foto(pt[0])
		await _medir(pt[0])
	print("TEXTURAS na placa %.1f MB | vídeo %.1f MB | memória do motor %.1f MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	quit()
