extends SceneTree
# Fotos do robô sentado no chão: o cochilo da Espera e o sentar pelo botão, de lado e rente ao chão, no lugar
# onde o usuário viu o robô flutuar (perto da fogueira da base) e num chão plano. Imprime a altura da peça mais
# baixa do corpo em relação ao chão.
# Uso: godot --path . -s tools/fotos_cochilo.gd -- --teste-vale <pasta>/
# Com o save de verdade (o robô e o lugar da última partida): godot --path . -s tools/fotos_cochilo.gd -- --save-real <pasta>/
var m: Node
var a: Armadura
var pasta := ""
var cam: Camera3D
var real := false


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


## A peça mais baixa do corpo (como o ArmaduraVisual mede) e o chão debaixo do robô por um raio.
func _medir(rotulo: String) -> void:
	var v: ArmaduraVisual = a.visual
	var baixo := INF
	var baixo_nome := ""
	var bacia := INF  # a peça mais baixa fora das pernas (a bacia, o tronco): onde ele senta
	var bacia_nome := ""
	for i in v._malhas.size():
		if not is_instance_valid(v._malhas[i]):
			continue
		var gt: Transform3D = v._malhas[i].global_transform
		for p: Vector3 in v._pontos[i]:
			var y := (gt * p).y
			if y < baixo:
				baixo = y
				baixo_nome = String(v._malhas[i].name)
			if not v._perna[i] and y < bacia:
				bacia = y
				bacia_nome = String(v._malhas[i].name)
	print("    mais baixa: %s; fora das pernas: %s a %.3f do chão" % [baixo_nome, bacia_nome, bacia - a.global_position.y])
	var raio := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.5, 0), a.global_position + Vector3(0, -3, 0))
	raio.exclude = [a.get_rid()]
	var r := a.get_world_3d().direct_space_state.intersect_ray(raio)
	var chao: float = (r["position"] as Vector3).y if r else NAN
	print("%s: pés %.3f, chão (raio) %.3f, chão (ilha) %.3f, peça mais baixa %.3f (%.3f acima dos pés), levanta %.3f, senta %.2f, colidiu com %s" % [
		rotulo, a.global_position.y, chao, m.ilha.altura(a.global_position.x, a.global_position.z), baixo, baixo - a.global_position.y,
		v._levanta, v._senta, (r["collider"] as Node).name if r else "-"])


## O chão debaixo de um ponto (raio de cima para baixo, sem o robô).
func _chao_em(p: Vector3) -> float:
	var raio := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 2.0, p.z), Vector3(p.x, p.y - 4.0, p.z))
	raio.exclude = [a.get_rid()]
	var r := a.get_world_3d().direct_space_state.intersect_ray(raio)
	return (r["position"] as Vector3).y if r else m.ilha.altura(p.x, p.z)


## Com o robô sentado: a bacia e as pernas contra o chão que está de fato debaixo delas (não o plano dos pés).
func _medir_terreno(rotulo: String) -> void:
	var v: ArmaduraVisual = a.visual
	var vao_bacia := INF
	var vao_perna := INF
	var fura := INF  # o quanto a peça mais enterrada entra no chão (negativo)
	for i in v._malhas.size():
		if not is_instance_valid(v._malhas[i]):
			continue
		var gt: Transform3D = v._malhas[i].global_transform
		for p: Vector3 in v._pontos[i]:
			var g := gt * p
			var vao := g.y - _chao_em(g)
			fura = minf(fura, vao)
			if v._perna[i]:
				vao_perna = minf(vao_perna, vao)
			else:
				vao_bacia = minf(vao_bacia, vao)
	print("%s: bacia a %.3f do chão debaixo dela, pernas a %.3f, peça mais funda %.3f (levanta %.3f)" % [rotulo, vao_bacia, vao_perna, fura, v._levanta])


func _de_lado(dist := 4.0, alto := 0.55, lado := 1.0) -> void:
	var b := a.visual.global_transform.basis
	var dir := (b.x * lado).normalized()
	dir.y = 0.0
	cam.fov = 40.0
	cam.global_position = a.global_position + dir.normalized() * dist + Vector3(0, alto, 0)
	cam.look_at(a.global_position + Vector3(0, 0.45, 0))
	cam.make_current()


func _cochilar(nome: String) -> void:
	var e: Espera = a.visual.espera
	e.parado = Espera.COCHILO_EM
	await _esp(240)
	_medir(nome + " sentado")
	_de_lado()
	await _foto(nome + "_a_sentado_lado")
	_de_lado(4.0, 0.55, -1.0)
	await _foto(nome + "_b_sentado_outro_lado")
	await _esp(420)
	_medir(nome + " dormindo")
	_de_lado()
	await _foto(nome + "_c_dormindo_lado")


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/cochilo/"
	DirAccess.make_dir_recursive_absolute(pasta)
	real = "--save-real" in OS.get_cmdline_user_args()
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
	Espera.ligada = true
	# o capim esconde o robô sentado: some nas fotos
	for c in m.find_children("*", "CapimVivo", true, false):
		c.visible = false
	# as máquinas ligadas perto não deixam a espera tocar: todas paradas
	for n in m.get_tree().get_nodes_in_group("maquinas"):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	# 1. onde o usuário estava (o save do PC): perto da fogueira da base
	if not real:
		a.teleportar(Vector3(10.595, 20.4, 49.534), Armadura.Estado.CHAO)
	await _esp(90)
	print("robô em ", a.global_position, " giro ", a.visual.rotation.y, " melhorias ", Melhorias.instaladas)
	_medir("base de pé")
	await _cochilar("c1_base")
	_medir_terreno("base, como ficou")
	# de cima e de lado, por cima do capim
	for k in 3:
		var b := a.visual.global_transform.basis
		var dir := (b.x if k == 0 else (-b.x if k == 1 else -b.z)).normalized()
		cam.global_position = a.global_position + dir * 3.0 + Vector3(0, 1.3, 0)
		cam.look_at(a.global_position + Vector3(0, 0.35, 0))
		cam.make_current()
		await _foto("c1_base_d_de_cima_%d" % k)
	if real:
		quit()
		return
	# girando sentado no lugar do usuário: o chão debaixo da bacia muda com a direção
	for k in 8:
		a.visual.rotation.y = k * TAU / 8.0
		await _esp(90)
		_medir_terreno("base, virado %d°" % (k * 45))
	a.recomecar()
	await _esp(30)
	# 2. um chão plano da clareira
	var p := BaseVale.t_base * Vector3(4.0, 0, -16.0)
	a.teleportar(Vector3(p.x, m.ilha.altura(p.x, p.z) + 0.4, p.z), Armadura.Estado.CHAO)
	await _esp(90)
	_medir("clareira de pé")
	await _cochilar("c2_clareira")
	for k in 8:
		a.visual.rotation.y = k * TAU / 8.0
		await _esp(90)
		_medir_terreno("clareira, virado %d°" % (k * 45))
	quit()
