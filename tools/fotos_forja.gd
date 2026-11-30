extends SceneTree
# Fotos das forjas da Fundição (as máquinas na cabeça das esteiras): o túnel do corpo e o vão da máquina de
# janela, e o robô andando para dentro deles (antes a colisão era uma caixa inteira e ele batia na boca).
# Uso: godot --path . -s tools/fotos_forja.gd -- --teste-vale <pasta>/
var m: Node
var a: Armadura
var pasta := ""
var cam: Camera3D


func _initialize() -> void:
	_rodar()


func _esp(n: int) -> void:
	for i in n:
		await physics_frame


func _foto(nome: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	print("foto ", nome)


func _livre(de: Vector3, para: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = de
	cam.look_at(para)
	cam.make_current()


## Põe o robô em `de`, vira a câmera para `rumo` e segura o "frente" por `seg` segundos.
func _andar(de: Vector3, rumo: Vector3, seg: float) -> Vector3:
	a.teleportar(de, Armadura.Estado.CHAO)
	await _esp(20)
	m.camera.yaw = atan2(-rumo.x, -rumo.z)
	await _esp(4)
	Input.action_press("frente")
	await _esp(int(seg * 60.0))
	Input.action_release("frente")
	await _esp(20)
	return a.global_position


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/forja/"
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
	m.ciclo.hora = 10.0
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	cam = Camera3D.new()
	m.add_child(cam)
	a.recomecar()
	Melhorias.energia = 100.0
	await _esp(30)
	# a forja do meio da parede oeste: o túnel do corpo corre de norte a sul (z), a máquina de janela fica ao sul
	# e o vão dela corre de leste a oeste (x)
	var p := Fundicao.aqui(-Fundicao.MX + 12.0, 0, 0)
	var chao := p.y + 0.4
	_livre(p + Vector3(3.0, 3.0, -13.0), p + Vector3(0, 1.4, 0), 55.0)
	await _foto("f01_tunel_norte")
	_livre(p + Vector3(9.0, 2.6, 12.0), p + Vector3(-0.5, 1.0, 4.5), 55.0)
	await _foto("f02_janela_leste")
	_livre(p + Vector3(-9.0, 2.6, 9.0), p + Vector3(-0.5, 1.0, 3.0), 55.0)
	await _foto("f03_janela_oeste")
	# andando para dentro do túnel pelo norte
	var fim := await _andar(Vector3(p.x + 0.5, chao, p.z - 8.0), Vector3(0, 0, 1), 4.0)
	print("túnel pelo norte: de z %.1f até z %.2f (meio da forja em z %.1f), y %.2f acima do piso" % [p.z - 8.0, fim.z, p.z, fim.y - p.y])
	_livre(p + Vector3(1.5, 2.2, -9.0), fim + Vector3(0, 0.6, 0), 50.0)
	await _foto("f04_andou_para_o_tunel")
	m.camera.cam.make_current()
	await _esp(30)
	await _foto("f05_tunel_pela_camera_do_jogo")
	# e voltando para fora pelo mesmo lado
	fim = await _andar(fim + Vector3(0, 0.05, 0), Vector3(0, 0, -1), 3.0)
	print("saindo do túnel: até z %.2f" % fim.z)
	# andando para dentro do vão da máquina de janela pelo leste
	var meio_janela := p + Vector3(-0.5, 0, 5.0)
	fim = await _andar(Vector3(p.x + 7.0, chao, meio_janela.z), Vector3(-1, 0, 0), 2.0)
	print("janela pelo leste: de x %.1f até x %.2f (meio da janela em x %.1f), y %.2f acima do piso" % [p.x + 7.0, fim.x, meio_janela.x, fim.y - p.y])
	_livre(meio_janela + Vector3(8.0, 1.8, 1.5), fim + Vector3(0, 0.6, 0), 50.0)
	await _foto("f06_andou_para_a_janela")
	m.camera.cam.make_current()
	await _esp(30)
	await _foto("f07_janela_pela_camera_do_jogo")
	fim = await _andar(fim + Vector3(0, 0.05, 0), Vector3(-1, 0, 0), 2.5)
	print("atravessando a janela: até x %.2f (a ponta oeste dela em x %.1f)" % [fim.x, meio_janela.x - 1.6])
	_livre(meio_janela + Vector3(-7.0, 1.8, 2.0), fim + Vector3(0, 0.6, 0), 50.0)
	await _foto("f08_atravessou_a_janela")
	quit()
