extends SceneTree
# Fotos da doc §174: a página dos ajustes com a linha "Tela cheia" (ligada e desligada) e a mata vista de três
# pontos, para comparar o desenho antes e depois de juntar as peças dos modelos (malha_unica).
# Uso: godot --path . -s tools/fotos_tela.gd -- --teste-vale <pasta>/ [--so-mata]
var m: Node
var pasta := ""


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


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/tela/"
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
	# ---- a mata de três pontos, com a câmera solta e o vento parado no mesmo instante
	m.hud.visible = false
	var livre := Camera3D.new()
	m.add_child(livre)
	livre.fov = 70.0
	livre.far = 4000.0
	livre.make_current()
	var v: Vale = m.ilha
	var pontos := [["m1_mata_no_chao", Vector3(140, 1.6, -600), Vector3(100, 3, -640)],
		["m2_sobre_a_mata", Vector3(60, 60, -420), Vector3(200, 0, -700)],
		["m3_campo_e_mata", Vector3(-20, 1.6, 20), Vector3(30, 2, -20)]]
	for pt: Array in pontos:
		var de: Vector3 = pt[1]
		var para: Vector3 = pt[2]
		if de.y < 20.0:
			de.y += v.altura(de.x, de.z)
			para.y += v.altura(para.x, para.z)
		m.armadura.teleportar(Vector3(de.x, v.altura(de.x, de.z) + 0.4, de.z), Armadura.Estado.CHAO)
		livre.global_position = de
		livre.look_at(para)
		await _esp(90)
		await _foto(pt[0])
	if "--so-mata" in OS.get_cmdline_user_args():
		quit()
		return
	livre.queue_free()
	m.hud.visible = true
	# ---- os ajustes, na linha da tela cheia
	var pz: Pausa = m.pausa
	pz._abrir()
	pz._abrir_ajustes()
	await _esp(4)
	pz._botao_tela.grab_focus()
	Guardado.por_ajuste("tela_cheia", true)
	pz._escrever_ajustes()
	await _foto("t1_ajustes_tela_cheia")
	Guardado.por_ajuste("tela_cheia", false)
	pz._escrever_ajustes()
	await _foto("t2_ajustes_janela")
	quit()
