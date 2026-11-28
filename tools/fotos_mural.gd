extends SceneTree
# Fotos do mural dos amigos (doc §170): vazio (as silhuetas com a pista do lugar), revelando as fotos com o robô
# perto, completo, a parede com o desenho do Faísca ao lado e os fogos da festa com os dez amigos.
# Uso: godot --path . -s tools/fotos_mural.gd -- --teste-vale <pasta>/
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


func _fechar() -> void:
	await _esp(3)
	m.memorias.fechar()
	paused = false
	await _esp(3)


func _rodar() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			pasta = x
	if pasta == "":
		pasta = "/tmp/mural/"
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
	m.ciclo.hora = 15.0
	m.ciclo.parado = true
	a = m.armadura
	if m.memorias:
		m.memorias.fechar()
	cam = Camera3D.new()
	m.add_child(cam)
	a.recomecar()
	await _esp(40)
	var mu: MuralAmigos = m.mural
	var pl := mu.placa
	print("placa ", pl.global_position if pl else Vector3.INF)
	var fr := pl.global_transform.basis.z.normalized()
	var dir := pl.global_transform.basis.x.normalized()
	BaseLar.mostrar_desenho()
	# o robô longe do mural (nada se revela)
	a.teleportar(BaseVale.t_base * Vector3(6.0, 0.6, -20.0), Armadura.Estado.CHAO)
	await _esp(30)
	_livre(pl.global_position + fr * 2.5, pl.global_position, 40.0)
	await _foto("u1_mural_vazio")
	_livre(pl.global_position + fr * 4.6 + dir * 1.6 + Vector3(0, -0.2, 0), pl.global_position - dir * 0.3 + Vector3(0, -0.5, 0), 55.0)
	await _foto("u2_parede_com_desenho")
	# três amigos achados; o robô chega perto
	var ra: RoboAntigo = m.robo_antigo
	ra.achar_robo(0)
	await _fechar()
	ra.achar_robo(2)
	await _fechar()
	m.cachorro._virar_amigo()
	await _fechar()
	var perto := pl.global_position + fr * 3.0
	a.teleportar(Vector3(perto.x, BaseVale.t_base.origin.y + 0.5, perto.z), Armadura.Estado.CHAO)
	_livre(pl.global_position + fr * 2.5, pl.global_position, 40.0)
	for i in 120:
		await process_frame
		if mu.vistos.size() >= 1:
			break
	await _esp(8)
	await _foto("u3_revelando")
	await _esp(240)
	await _foto("u4_tres_amigos")
	# os dez
	for k in range(1, 6):
		if not ra.achados[k]:
			ra.achar_robo(k)
			await _fechar()
	if m.minis:
		m.minis.achados = true
	if m.raposa_amiga:
		m.raposa_amiga._amiga = true
	if m.ninho:
		m.ninho.achada = true
	await _esp(60 * 10)
	print("vistos ", mu.vistos)
	_livre(pl.global_position + fr * 2.5, pl.global_position, 40.0)
	await _foto("u5_mural_completo")
	# a festa com fogos
	m.ciclo.hora = 21.0
	a.teleportar(BaseVale.t_base * Vector3(6.0, 0.6, -30.0), Armadura.Estado.CHAO)
	await _esp(300)
	var tb := BaseVale.t_base
	_livre(tb * Vector3(6.0, 3.0, -34.0), tb * Vector3(6.0, 12.0, -8.0), 62.0)
	for i in 3:
		mu.soltar_fogo()
		await _esp(18)
	await _esp(60)
	await _foto("u6_fogos")
	await _esp(30)
	await _foto("u7_fogos_depois")
	print("fogos ", mu.fogos)
	quit()
